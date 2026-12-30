-- What happens around a guardian and nobody else: how it appears, how its second phase begins, and its end. Each has a module of its
-- own here, with its id, that returns
--
--   named    how many seconds after the beginning its name comes into the picture, and who it is
--   looks    the light of the stage at different times, and starry: whether its sky has stars (see GuardianSky.new)
--   after    what is said about it then, below the name of the second phase
--   prepare  (self): whatever else belongs to its stage, before anybody sees that
--   enter    (self): its entrance
--   change   (self, show): its second phase begins. show() as soon as the name of that is to be seen
--   sink     (self): it has just got the last blow, and plays the act "doomed" until its end (can be missing)
--   die      (self): its end
--
-- The last three wait until it is over. self = { scene, unit, sky, doomed, changed }: whether it has got the last blow, and whether its
-- second phase has begun.
local GuardianSky = require(script.Parent.GuardianSky)

local GuardianScenes = {}

local kinds = {}
for _, module in script:GetChildren() do
	kinds[module.Name] = require(module)
	kinds[module.Name].__index = kinds[module.Name]
end

-- For the battle in which this unit is the guardian.
function GuardianScenes.new(scene, unit)
	local kind = kinds[unit.def.id]
	local self = setmetatable({ scene = scene, unit = unit, sky = GuardianSky.new(scene, unit, kind.looks, kind.starry) }, kind)
	if kind.prepare then self:prepare() end
	return self
end

function GuardianScenes.named(id) return table.unpack(kinds[id].named) end

return GuardianScenes
