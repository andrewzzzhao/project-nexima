-- How every enemy fights, by their id: { basic, skill }. They get the same stage as HeroMoves, where it is explained.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Enemies = require(ReplicatedStorage.Shared.Data.Enemies)

local EnemyMoves = {}
for _, module in script:GetChildren() do EnemyMoves[module.Name] = require(module) end
for id, enemy in Enemies do EnemyMoves[id] = EnemyMoves[id] or EnemyMoves[enemy.body] end -- guardians can have their own
return EnemyMoves
