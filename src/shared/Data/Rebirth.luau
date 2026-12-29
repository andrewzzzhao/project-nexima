--[[
Rebirth: the stars begin anew. Levels, Coins and the way through the areas start over, and equipment becomes materials. In
return every win brings more Coins and XP from then on. Heroes, their awakenings, team cards and Gems stay.
]]
local Gear = require(script.Parent.Gear)
local Items = require(script.Parent.Items)
local Levels = require(script.Parent.Levels)
local Shop = require(script.Parent.Shop)
local Stages = require(script.Parent.Stages)

local Rebirth = {
	gain = 0.5, -- what each one adds to the multiplier of Coins and XP
	gems = 1000, -- a gift
}

local BECOMES = {} -- the material of a piece, by its place
for _, info in Shop.gear do BECOMES[info.slot] = info.material end
local LEFT = 0.5 -- of what the pieces are worth

-- What has to be done before: { { text, done }, … }
function Rebirth.conditions(data)
	local list, highest, limit = {}, 1, Levels.heroMax(data.Level)
	for id, stage in Stages do
		table.insert(list, { text = `Beat the guardian at the end of the {stage.name}`, done = (data.Depths[id] or 0) >= #stage.depths })
	end
	for id in data.Characters do highest = math.max(highest, data.Levels[id] or 1) end
	table.insert(list, { text = `Raise a hero to your limit, level {limit}`, done = highest >= limit })
	return list
end

-- Whether the way through all areas is done, so that players begin to ask what comes next.
function Rebirth.isNear(data)
	for id, stage in Stages do
		if (data.Depths[id] or 0) < #stage.depths then return false end
	end
	return true
end

function Rebirth.isReady(data)
	for _, condition in Rebirth.conditions(data) do
		if not condition.done then return false end
	end
	return true
end

-- What all equipment becomes: { [item id] = how many }
function Rebirth.materials(data)
	local worth, materials = {}, {}
	for _, piece in data.Gear do
		local id = BECOMES[piece.Slot]
		worth[id] = (worth[id] or 0) + Gear.worth(piece) * LEFT
	end
	for id, coins in worth do materials[id] = math.ceil(coins / Items[id].coins) end
	return materials
end

return Rebirth
