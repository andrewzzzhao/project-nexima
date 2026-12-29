--[[
Turns a save from any earlier version into one that this version can use. No Instances or data stores here, so it can be
tested on its own.

What is broken gets a value that works, and what is missing gets the one from the template. Heroes and items that this
version doesn't know stay in the save, because a newer version may have put them there.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Cards = require(Data.Cards)
local Characters = require(Data.Characters)
local Gear = require(Data.Gear)
local Growth = require(Data.Growth)
local Items = require(Data.Items)
local Levels = require(Data.Levels)
local Shop = require(Data.Shop)
local Stages = require(Data.Stages)
local Wishes = require(Data.Wishes)
local CardRules = require(script.Parent.CardRules)
local GearRules = require(script.Parent.GearRules)
local Rewards = require(script.Parent.Rewards)

local SaveRules = { VERSION = 3 }

local MOST = 1e12 -- of any currency
local MOST_WEAPONS = 1000 -- of one kind that are turned into pieces, so a broken number can't stop the server
local MOST_DEPTHS = 1000 -- more than any stage has, because a newer version may have added some
local MAX_TEAM = 4

-- What has to be done with a save of each version to get to the next one. Saves without a number are the first version.
local UPDATES = {
	-- The fountain's weapons were only counted. Now every one is a piece of equipment.
	function(data)
		for id, item in Items do
			if not item.slot then continue end
			for _ = 1, math.min(MOST_WEAPONS, data.Inventory[id] or 0) do Rewards.keep(data, GearRules.fromItem(id, math.random)) end
			data.Inventory[id] = nil
		end
	end,
	-- Guardians didn't leave team cards behind yet. Whoever has beaten one gets the card of the first win.
	function(data)
		for id, stage in Stages do
			for depth, info in stage.depths do
				if info.card and depth <= (data.Depths[id] or 0) then CardRules.drop(data, info, true, math.random) end
			end
		end
	end,
}

---- Checking values

local function isNumber(value) return type(value) == "number" and value == value and math.abs(value) < math.huge end

local function whole(value, low, high)
	return isNumber(value) and math.clamp(math.floor(value), low, high) or low
end

function SaveRules.copy(value)
	if type(value) ~= "table" then return value end
	local result = {}
	for key, item in value do result[key] = SaveRules.copy(item) end
	return result
end

-- Gives everything in the template a value of the right kind. Named values can't share a table with a list, or the data
-- store would refuse the whole save from then on.
local function fillIn(data, template)
	for key, default in template do
		local value = data[key]
		local named = type(default) == "table" and #default == 0
		if type(value) ~= type(default) or type(value) == "number" and not isNumber(value) or named and #value > 0 then
			data[key] = SaveRules.copy(default)
		elseif named then
			fillIn(value, default)
		end
	end
end

-- Keeps only entries of a table that are whole numbers above zero.
local function counted(list, high)
	for key, value in list do
		list[key] = whole(value, 0, high)
		if type(key) ~= "string" or list[key] == 0 then list[key] = nil end
	end
end

local function isPiece(piece)
	if type(piece) ~= "table" or not Gear.slots[piece.Slot] or type(piece.Extra) ~= "table" then return false end
	if not isNumber(piece.Rarity) or not Gear.colors[piece.Rarity] or not table.find(Gear.slots[piece.Slot].main, piece.Main) then return false end
	for place, extra in piece.Extra do
		if type(place) ~= "number" or type(extra) ~= "table" or not Gear.stats[extra[1]] or not isNumber(extra[2]) then return false end
	end
	return true
end

local function checkGear(data)
	for id, piece in data.Gear do
		if type(id) ~= "string" or not isPiece(piece) then
			data.Gear[id] = nil
			continue
		end
		piece.Level = whole(piece.Level, 0, Gear.maxLevel(piece))
		data.LastGear = math.max(data.LastGear, tonumber(id) or 0) -- or a new piece could take the place of an old one
	end
	local taken = {}
	for hero, pieces in data.Worn do
		if type(pieces) ~= "table" then
			data.Worn[hero] = nil
			continue
		end
		for slot, id in pieces do
			local piece = data.Gear[id]
			if not piece or piece.Slot ~= slot or taken[id] then pieces[slot] = nil else taken[id] = true end
		end
	end
end

local function checkDeck(data)
	counted(data.Cards, Cards.maxRank)
	local taken = {}
	for place, id in data.Deck do
		local number = tonumber(place)
		local fits = number and number <= Cards.most and tostring(number) == place and Cards.list[id] and data.Cards[id] and not taken[id]
		if fits then taken[id] = true else data.Deck[place] = nil end
	end
end

local function checkTeam(data)
	local team = {}
	for _, id in data.Team do
		if type(id) == "string" and Characters[id] and data.Characters[id] and not table.find(team, id) and #team < MAX_TEAM then
			table.insert(team, id)
		end
	end
	data.Team = team
end

-- A depth that a player wants to fight in, the way it is saved: nil for the deepest open one, which goes on to the next
-- one with every win.
function SaveRules.choice(data, stageId, depth)
	return isNumber(depth) and depth % 1 == 0 and depth > 0 and depth < Growth.opened(data, stageId) and depth or nil
end

---- The way in

-- Whether this version can use a save. One from a newer version may hold things that would get lost here.
function SaveRules.canOpen(data)
	return type(data) == "table" and isNumber(data.Version or 1) and (data.Version or 1) <= SaveRules.VERSION
end

-- Changes a save so that it fits this version, and returns it.
function SaveRules.open(data, template)
	local version = whole(data.Version, 1, SaveRules.VERSION)
	fillIn(data, template)

	for _, name in { "Coins", "Gems", "Rebirths", "LastGear" } do data[name] = whole(data[name], 0, MOST) end
	data.Multiplier = math.clamp(data.Multiplier, 1, 1000)
	counted(data.Inventory, MOST)
	for id, copies in data.Characters do
		if not isNumber(copies) then data.Characters[id] = 1 end -- a hero is never lost over a broken number
	end
	counted(data.Characters, Wishes.maxCopies)
	for id, copies in template.Characters do data.Characters[id] = data.Characters[id] or copies end
	for _, banner in Wishes.banners do
		local counts = data[banner.counts]
		for _, name in { "Total", "Since5", "Since4" } do counts[name] = whole(counts[name], 0, MOST) end
	end
	counted(data.Depths, MOST_DEPTHS)
	checkDeck(data)
	for from = version, #UPDATES do UPDATES[from](data) end
	data.Version = SaveRules.VERSION

	data.Level = whole(data.Level, 1, Levels.max)
	data.Xp = whole(data.Xp, 0, Levels.xpFor(data.Level) - 1)
	counted(data.Levels, Levels.max)
	for id in Stages do data.Chosen[id] = SaveRules.choice(data, id, data.Chosen[id]) end
	data.Gift.Day = whole(data.Gift.Day, 0, Shop.today()) -- after a day in the future no gift would ever come again
	data.Gift.Count = whole(data.Gift.Count, 0, MOST)
	checkGear(data)
	checkTeam(data)
	counted(data.Showcase, MOST)
	counted(data.Given, MOST)
	if #data.Team == 0 then data.Team = SaveRules.copy(template.Team) end
	return data
end

return SaveRules
