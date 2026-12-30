-- Makes an enemy from Shared.Models.Enemies. The pivot is on the ground and the enemy faces along it.
local Colors = require(script.Parent.Data.Colors)
local Enemies = require(script.Parent.Data.Enemies)
local Outline = require(script.Parent.Outline)

local EnemyModels = {}

function EnemyModels.create(enemyId)
	local model = script.Parent.Models.Enemies[Enemies[enemyId].body or enemyId]:Clone()
	model.PrimaryPart = model.Body
	model.Body.Material = Enum.Material.Plaster -- stone and cloth are dull
	Outline(model, Colors(Enemies[enemyId]).color)
	return model
end

return EnemyModels
