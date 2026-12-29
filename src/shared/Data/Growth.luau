-- Puts a hero together out of a player's data: who they are, their awakenings, their level and what they wear.
local Awakenings = require(script.Parent.Awakenings)
local Characters = require(script.Parent.Characters)
local Gear = require(script.Parent.Gear)
local Levels = require(script.Parent.Levels)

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

return Growth
