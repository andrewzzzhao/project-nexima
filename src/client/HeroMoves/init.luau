-- How every hero fights, by their id: { basic, skill, special, ultimate, quick = { ... } }. Forms that heroes turn into are
-- in here too. Each is a function that plays a move from its beginning until the hero is on the way home. It gets
--
-- stage = { scene, screen, unit, main, targets, foes, allies, slot, name, element, color, deep, land, ... }: see BattleController.
-- land() shows the numbers and must be called exactly once, at the moment the move connects.
--
-- quick holds what follows the cut-in when the films are off. Moves and FilmKit are what they are all made of.
local HeroMoves = {}
for _, module in script:GetChildren() do HeroMoves[module.Name] = require(module) end
return HeroMoves
