--[[
How players and heroes grow: what a level costs and what it brings.

Players gain XP with every fight they win. Heroes are raised with Coins, up to a few levels above their player.
Enemies have levels too: Data.Stages says which.
]]
local Levels = { max = 60 }

local AHEAD = 5 -- how many levels heroes can be above their player

-- What levels add to a stat, as a share of what it is at level 1: { the first one, how much more the later ones bring }.
-- Speed always stays the same, so levels don't change who acts first. A team gets stronger in more ways than by its
-- levels (equipment, more heroes, awakenings), so enemies grow faster and faster. That is measured: a usual team can beat
-- enemies of about its own level.
local HERO = { hp = { 0.05, 1 }, attack = { 0.05, 1 }, defense = { 0.02, 1 } }
local ENEMY = { hp = { 0.11, 1.18 }, attack = { 0.085, 1.58 }, defense = { 0.02, 1 } }

local function grown(stats, growth, level)
	local result = {}
	for stat, value in stats do
		local grow = growth[stat]
		result[stat] = grow and math.round(value * (1 + grow[1] * (level - 1) ^ grow[2])) or value
	end
	return result
end

-- XP that brings a player from this level to the next one.
function Levels.xpFor(level) return 60 + 20 * (level - 1) end

-- Gems for reaching a level.
function Levels.gemsFor(level) return level % 10 == 0 and 200 or 40 end

-- The highest level that the heroes of a player can have.
function Levels.heroMax(playerLevel) return math.min(Levels.max, playerLevel + AHEAD) end

-- Coins that bring a hero from one level to another.
function Levels.heroCost(from, to)
	local coins = 0
	for level = from, to - 1 do coins += 5 * math.round((20 + 2.2 * level ^ 1.4) / 5) end
	return coins
end

function Levels.heroStats(stats, level) return grown(stats, HERO, level) end

-- How much stronger a level makes a hero's blows. Fixed amounts of healing and shields grow by the same.
function Levels.strength(level) return 1 + HERO.attack[1] * (level - 1) end

-- An enemy at a level: a copy of their entry in Data.Enemies.
function Levels.enemy(enemy, level)
	local def = table.clone(enemy)
	def.level, def.stats = level, grown(enemy.stats, ENEMY, level)
	return def
end

return Levels
