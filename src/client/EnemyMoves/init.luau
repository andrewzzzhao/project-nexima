-- How every enemy fights, by their id: { ready, basic, skill }. The moves get the same stage as HeroMoves, where it is explained.
-- ready(scene, unit) is the first picture of a turn of theirs, before anybody knows what they will do.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Enemies = require(ReplicatedStorage.Shared.Data.Enemies)

local EnemyMoves = {}
for _, module in script:GetChildren() do EnemyMoves[module.Name] = require(module) end
for id, enemy in Enemies do -- guardians can have their own
	EnemyMoves[id] = EnemyMoves[id] or EnemyMoves[enemy.body]
	EnemyMoves[id].ready = EnemyMoves[id].ready or EnemyMoves[enemy.body].ready
end
return EnemyMoves
