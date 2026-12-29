-- What would help most after a battle that was lost: one piece of advice, from what the player really has.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Characters = require(Data.Characters)
local Colors = require(Data.Colors)
local Elements = require(Data.Elements)
local Enemies = require(Data.Enemies)
local Gear = require(Data.Gear)
local Images = require(Data.Images)
local PlayerState = require(script.Parent.PlayerState)

-- The hero who isn't there but has what most of the enemies are weak to, if nobody in the team has any of it. Returns their id, and
-- the enemy they are good against.
local function missing(data, team, enemies)
	local weak = {} -- element -> an enemy
	for _, id in enemies do
		for _, element in Enemies[id].weaknesses do weak[element] = weak[element] or id end
	end
	for _, id in team do
		if weak[Characters[id].element] then return nil end
	end
	local best
	for id in data.Characters do
		if weak[Characters[id].element] and (not best or (data.Levels[id] or 1) > (data.Levels[best] or 1)) then best = id end
	end
	return best, best and weak[Characters[best].element]
end

-- team and enemies: lists of ids, level: that of the enemies. Returns { text, color, and def (of a hero) or image }.
return function(team, enemies, level)
	local data = PlayerState.data
	local hero, enemy = missing(data, team, enemies)
	if hero then
		local def = Characters[hero]
		return { def = def, color = Colors(def).color, text = `Take {def.name} along: {def.element} hits a {Enemies[enemy].name} hardest.` }
	end
	local sum, lowest = 0, team[1]
	for _, id in team do
		local own = data.Levels[id] or 1
		sum += own
		if own < (data.Levels[lowest] or 1) then lowest = id end
	end
	if sum / #team < level - 2 then
		local def = Characters[lowest]
		return { def = def, color = Colors(def).color, text = `These enemies are level {level}, and {def.name} is only level {data.Levels[lowest] or 1}. A little training under Team would help.` }
	end
	for _, id in team do
		for _, slot in Gear.order do
			if Gear.best(data, id, slot) then
				return { image = Images[Gear.slots[slot].icon], color = Gear.colors[3], text = `{Characters[id].name} could wear something better. It is in your bag already: open Team, Equipment.` }
			end
		end
	end
	if #team < 4 then
		return { image = Images.team, color = Elements.Light.color, text = "There is room for one more friend in your team." }
	end
	return { image = Images.power, color = Elements.Ice.color, text = "Save a skill point or two: a heal at the right moment turns a battle around." }
end
