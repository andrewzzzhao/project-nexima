-- Makes an enemy from Shared.Models.Enemies. The pivot is on the ground and the enemy faces along it.
local Outline = require(script.Parent.Outline)

local EnemyModels = {}

function EnemyModels.create(enemyId)
	local model = script.Parent.Models.Enemies[enemyId]:Clone()
	model.PrimaryPart = model.Body
	Outline(model)
	return model
end

return EnemyModels
