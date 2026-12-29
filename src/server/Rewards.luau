-- What a won fight brings. Only changes the player's data: no Instances or saving here, so it can be tested on its own.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Cards = require(Data.Cards)
local Gear = require(Data.Gear)
local Levels = require(Data.Levels)
local Stages = require(Data.Stages)
local CardRules = require(script.Parent.CardRules)
local GearRules = require(script.Parent.GearRules)

local Rewards = {}

-- Puts a piece into the player's bag. If it is full, the piece becomes Coins, and this returns how many.
function Rewards.keep(data, piece)
	local count = 0
	for _ in data.Gear do count += 1 end
	if count >= Gear.most then
		local coins = Gear.worth(piece)
		data.Coins += coins
		return coins
	end
	data.LastGear += 1
	data.Gear[tostring(data.LastGear)] = piece
	return nil
end

-- Adds XP. Returns what the bar shows: from and to are levels, start and finish shares of the bar, need the XP of the
-- level it ends in, and gems what the new levels paid.
local function gainXp(data, xp)
	local from, start, gems = data.Level, data.Xp / Levels.xpFor(data.Level), 0
	data.Xp += xp
	while data.Level < Levels.max and data.Xp >= Levels.xpFor(data.Level) do
		data.Xp -= Levels.xpFor(data.Level)
		data.Level += 1
		gems += Levels.gemsFor(data.Level)
	end
	local need = Levels.xpFor(data.Level)
	if data.Level == Levels.max then data.Xp = 0 end
	data.Gems += gems
	local full = data.Level == Levels.max
	return { from = from, to = data.Level, start = from == Levels.max and 1 or start, finish = full and 1 or data.Xp / need, need = need, gems = gems }
end

-- Returns { Coins, Gems }, everything that was gained of them, and the rest: XP, level, what was found, and depth.
function Rewards.win(data, stageId, depth, random)
	local stage, deck = Stages[stageId], Cards.deck(data)
	local info = stage.depths[depth]
	local function more(amount, name) return math.floor(amount * data.Multiplier * (1 + Cards.total(deck, "win", name)) + 1e-6) end
	local coins, xp = more(info.rewards.Coins, "Coins"), more(info.xp, "Xp")
	local first = depth > (data.Depths[stageId] or 0) and info.first or nil
	local gems = info.rewards.Gems + (first or 0)
	data.Coins += coins
	data.Gems += gems

	local drops = { CardRules.drop(data, info, first, random) }
	for _, piece in GearRules.drops(info, stageId, random) do
		local drop = { kind = "Gear", slot = piece.Slot, rarity = piece.Rarity, name = Gear.name(piece), stats = {} }
		for _, amount in Gear.amounts(piece) do
			local stat = Gear.stats[amount[1]]
			table.insert(drop.stats, stat.share and { stat.name, math.round(amount[2] * 1000) / 10, "%" } or { stat.name, amount[2] })
		end
		drop.coins = Rewards.keep(data, piece)
		coins += drop.coins or 0
		table.insert(drops, drop)
	end

	if first then data.Depths[stageId], data.Chosen[stageId] = depth, nil end
	local opened, last = first and depth < #stage.depths and depth + 1 or nil, first and depth == #stage.depths or nil
	local level = gainXp(data, xp)
	return { Coins = coins, Gems = gems + level.gems },
		{ xp = xp, level = level, drops = drops, stage = { name = stage.name, depth = depth, opened = opened, last = last, first = first } }
end

return Rewards
