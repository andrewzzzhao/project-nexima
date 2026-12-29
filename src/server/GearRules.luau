-- Rolls equipment. No Instances or saving here, so the odds can be tested on their own.
-- random: () -> number in [0, 1)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Gear = require(Data.Gear)
local Items = require(Data.Items)

local GearRules = {}

local function pick(list, random)
	return list[math.min(#list, math.floor(random() * #list) + 1)]
end
GearRules.pick = pick

-- A star rating, by how likely each one is.
function GearRules.stars(rarities, random)
	local roll, rarity = random(), 1
	for stars, chance in rarities do
		if chance > 0 then rarity = stars end -- also where rounding leaves a last bit of the roll
		roll -= chance
		if roll < 0 then break end
	end
	return rarity
end

local function luck(random)
	local low, high = Gear.luck[1], Gear.luck[2]
	return math.round((low + (high - low) * random()) * 100) / 100
end

-- One more random stat, another one than those the piece has.
local function addExtra(piece, random)
	local free = {}
	for _, stat in Gear.statOrder do
		local taken = stat == piece.Main
		for _, extra in piece.Extra do taken = taken or extra[1] == stat end
		if not taken then table.insert(free, stat) end
	end
	table.insert(piece.Extra, { pick(free, random), luck(random) })
end

function GearRules.make(slot, rarity, from, random)
	local piece = { Slot = slot, Rarity = rarity, Level = 0, Main = pick(Gear.slots[slot].main, random), Extra = {}, From = from }
	for _ = 1, rarity - 1 do addExtra(piece, random) end
	return piece
end

-- What the fountain gives for one of Data.Items.
function GearRules.fromItem(id, random)
	local item = Items[id]
	return GearRules.make(item.slot, item.rarity, id, random)
end

-- Raises a piece by one level.
function GearRules.raise(piece, random)
	piece.Level += 1
	if piece.Level % Gear.raise ~= 0 then return end
	if #piece.Extra < 1 then return addExtra(piece, random) end
	local extra = pick(piece.Extra, random)
	extra[2] = math.round((extra[2] + luck(random)) * 100) / 100
end

-- What is found after a won fight. depth: an entry of a stage's depths.
function GearRules.drops(depth, stageId, random)
	local least, most = depth.drops[1], depth.drops[2]
	local pieces = {}
	for _ = 1, least + math.min(most - least, math.floor(random() * (most - least + 1))) do
		local rarity = GearRules.stars(depth.rarities, random)
		table.insert(pieces, GearRules.make(pick(Gear.order, random), rarity, stageId, random))
	end
	return pieces
end

return GearRules
