-- How every hero fights, by their id: { basic, skill, special, ultimate, quick = { ... } }. Forms that heroes turn into are
-- in here too. Each is a function that plays a move from its beginning until the hero is on the way home. It gets
--
-- stage = { scene, screen, unit, main, targets, foes, allies, slot, name, element, color, deep, land, ... }: see BattleController.
-- land() shows the numbers and must be called exactly once, at the moment the move connects. If the blow runs through the
-- enemies, stage.reaches = function(target) return seconds end says how much later it gets to each of them. Teammates cheer when
-- something does them good, unless stage.answered says that the move has already shown what they do. The interface comes back
-- with the first picture of the field after land(), or, with stage.encore, after the function returns: for moves that still have something to show. With
-- stage.wordless no words appear for what lasts for some turns: they would hang alone over a film. With stage.pause they come so many
-- seconds later, when one has read the numbers.
-- Before land(), stage.part(target, share) shows a share of the damage, for a blow that isn't the last one: 0.15 is 15 percent.
-- After it, stage.hush() takes the sum of an ultimate off the picture, for a quiet end. With stage.overhead the numbers jump out over
-- the heads of those who are hit, with small signs behind them, so that one sees what happens to them. It can be a table:
-- size = 0.6 makes them so much smaller, and wait = 0.1 lets them come so many seconds later. With stage.beside those of somebody
-- who is healed stand at their side and not over their heads, where something else is to be seen.
--
-- quick holds what follows the cut-in when the films are off. Moves and FilmKit are what they are all made of.
--
-- doubles = { color, color, ... } are flat copies of the figure that Effects.afterimage uses one after the other: as many as can be
-- seen at the same time, from pale to deep for a row behind a dash. With sink = true they sink into the ground at the end.
local HeroMoves = {}
for _, module in script:GetChildren() do HeroMoves[module.Name] = require(module) end
return HeroMoves
