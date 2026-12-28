-- How every enemy fights, by their id: { basic, skill }. They get the same stage as HeroMoves, where it is explained.
local EnemyMoves = {}
for _, module in script:GetChildren() do EnemyMoves[module.Name] = require(module) end
return EnemyMoves
