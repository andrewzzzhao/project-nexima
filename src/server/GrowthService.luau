-- Raises heroes and their equipment, and changes what they wear. Checks everything that a player asks for.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Characters = require(Data.Characters)
local Gear = require(Data.Gear)
local Items = require(Data.Items)
local Levels = require(Data.Levels)
local BattleService = require(script.Parent.BattleService)
local GearRules = require(script.Parent.GearRules)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)

local GrowthService = {}

local MOST_AT_ONCE = 10 -- levels

local function refuse(message) return { ok = false, message = message } end

-- "Kai/10" becomes "Kai" and 10. Returns nil if it isn't a number of levels that anyone can ask for.
local function readLevels(text)
	local id, levels = string.match(text, "^(%w+)/(%d%d?)$")
	levels = tonumber(levels)
	if not levels or levels < 1 or levels > MOST_AT_ONCE then return nil end
	return id, levels
end

local handlers = {}

-- "Kai/10": ten levels for Kai, or as many as there are left
function handlers.HeroLevel(data, text)
	local id, levels = readLevels(text)
	if not id or not Characters[id] or not data.Characters[id] then return refuse("Unknown hero") end
	local level = data.Levels[id] or 1
	local goal = math.min(Levels.heroMax(data.Level), level + levels)
	if goal <= level then return refuse("Your own level has to rise first") end
	local cost = Levels.heroCost(level, goal)
	if data.Coins < cost then return refuse("Not enough Coins") end
	data.Coins -= cost
	data.Levels[id] = goal
	return { ok = true, from = level, to = goal }
end

-- "17/4": four levels for piece 17
function handlers.GearLevel(data, text)
	local id, levels = readLevels(text)
	local piece = id and data.Gear[id]
	if not piece then return refuse("Unknown piece") end
	local level = piece.Level
	local goal = math.min(Gear.maxLevel(piece), level + levels)
	if goal <= level then return refuse("It can't be raised any further") end
	local cost = Gear.cost(piece, level, goal)
	if data.Coins < cost then return refuse("Not enough Coins") end
	data.Coins -= cost
	for _ = level + 1, goal do GearRules.raise(piece, math.random) end
	return { ok = true, from = level, to = goal }
end

-- "Kai/17": Kai puts on piece 17. Whoever wore it gets what Kai had there.
function handlers.GearWear(data, text)
	local hero, id = string.match(text, "^(%a+)/(%d+)$")
	local piece = id and data.Gear[id]
	if not piece or not Characters[hero] or not data.Characters[hero] then return refuse("Unknown piece") end
	local other = Gear.wearer(data.Worn, id)
	if other == hero then return { ok = true } end
	data.Worn[hero] = data.Worn[hero] or {}
	if other then data.Worn[other][piece.Slot] = data.Worn[hero][piece.Slot] end
	data.Worn[hero][piece.Slot] = id
	return { ok = true }
end

-- "17": whoever wears it takes it off
function handlers.GearOff(data, id)
	local hero = Gear.wearer(data.Worn, id)
	if not hero then return refuse("Nobody wears it") end
	data.Worn[hero][data.Gear[id].Slot] = nil
	return { ok = true }
end

-- "17": one piece. "stars2": everything up to two stars that was never raised. Never what someone wears.
function handlers.Salvage(data, text)
	local stars = tonumber(string.match(text, "^stars([1-4])$"))
	if not stars and not data.Gear[text] then return refuse("Unknown piece") end
	local coins, count = 0, 0
	for id, piece in data.Gear do
		local meant = id == text or stars and piece.Rarity <= stars and piece.Level == 0
		if not meant or Gear.wearer(data.Worn, id) then continue end
		coins += Gear.worth(piece)
		count += 1
		data.Gear[id] = nil
	end
	if count == 0 then return refuse(stars and "Nothing to salvage" or "Take it off first") end
	data.Coins += coins
	return { ok = true, coins = coins, count = count }
end

-- "all": every material from the fountain becomes Coins
function handlers.Materials(data)
	local coins = 0
	for id, amount in data.Inventory do
		if Items[id] and Items[id].coins then
			coins += Items[id].coins * amount
			data.Inventory[id] = nil
		end
	end
	if coins == 0 then return refuse("No materials left") end
	data.Coins += coins
	return { ok = true, coins = coins }
end

function GrowthService.init()
	for itemType, handler in handlers do
		Remotes.onPurchase(itemType, function(player, text)
			local data = PlayerData.get(player)
			if not data then return refuse("Your save is still loading") end
			if BattleService.isBusy(player) then return refuse("Finish the battle first") end
			local result = handler(data, text)
			if result.ok then PlayerData.changed(player) end
			return result
		end)
	end
end

return GrowthService
