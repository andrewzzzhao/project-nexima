-- What a player's data means: how strong their heroes are, with their awakenings, level and equipment, and how deep they
-- can go.
local Awakenings = require(script.Parent.Awakenings)
local Characters = require(script.Parent.Characters)
local Gear = require(script.Parent.Gear)
local Levels = require(script.Parent.Levels)
local Stages = require(script.Parent.Stages)

local Growth = {}

-- Healing and shields are partly fixed amounts, and so is the most suffering that Celeste can use. They grow like attack,
-- or they would mean nothing at high levels.
local FIXED = { "flat", "maxAbsorbed" }
local function strengthen(abilities, strength)
	for _, ability in abilities do
		for _, effect in ability.effects do
			for _, key in FIXED do
				if effect[key] then effect[key] = math.round(effect[key] * strength) end
			end
		end
	end
end

-- The hero as they enter a battle, see Awakenings.apply. level and worn ({ slot = piece }) stand in for their own.
function Growth.build(data, id, level, worn)
	level = level or data.Levels[id] or 1
	local def = Awakenings.apply(Characters[id], Awakenings.level(data.Characters[id]))
	def.level, def.stats = level, Levels.heroStats(def.stats, level)

	local strength = Levels.strength(level)
	strengthen(def.abilities, strength)
	for _, form in def.forms or {} do strengthen(form.abilities, strength) end
	if def.start.shield then
		def.start.shield = table.clone(def.start.shield)
		def.start.shield.flat = math.round(def.start.shield.flat * strength)
	end

	for _, piece in worn or Growth.worn(data, id) do
		for _, info in Gear.amounts(piece) do
			local into = Gear.stats[info[1]].share and def.bonus or def.stats
			into[info[1]] = (into[info[1]] or 0) + info[2]
		end
	end
	return def
end

-- What a hero wears: { slot = piece }.
function Growth.worn(data, id)
	local pieces = {}
	for slot, pieceId in data.Worn[id] or {} do pieces[slot] = data.Gear[pieceId] end
	return pieces
end

-- One stat of a hero from Growth.build, with everything that is always added to it.
function Growth.stat(def, stat)
	local bonus = def.bonus[stat] or 0
	if Gear.stats[stat].share then return bonus end
	return math.round(def.stats[stat] * (1 + bonus))
end

-- The heroes that other players see, in their order: those that were chosen, or else the team.
Growth.mostShown = 6
function Growth.showcase(data)
	local list = {}
	for id in data.Showcase do
		if Characters[id] and data.Characters[id] then table.insert(list, id) end
	end
	table.sort(list, function(a, b) return data.Showcase[a] < data.Showcase[b] end)
	return if #list > 0 then list else table.clone(data.Team)
end

-- The deepest depth of a stage that is open.
function Growth.opened(data, stageId)
	return math.min((data.Depths[stageId] or 0) + 1, #Stages[stageId].depths)
end

-- The depth that a player fights in: the one they chose, or the deepest.
function Growth.depth(data, stageId)
	return data.Chosen[stageId] or Growth.opened(data, stageId)
end

return Growth
