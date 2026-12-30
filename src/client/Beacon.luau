-- Two rays of light like those of a lighthouse. Each consists of thin ones inside of wide ones, or it would have edges like a pane.
local Effects = require(script.Parent.Effects)

local WHITE = Color3.new(1, 1, 1)

local Beacon = {}
Beacon.__index = Beacon

-- layers: of each ray. reach, wide: how long and how wide they get, in studs. clear: how much one can see through each layer.
function Beacon.new(parent, tone, layers, reach, wide, clear)
	local part = Effects.makePart(CFrame.identity, Vector3.one)
	part.Parent = parent
	local self = setmetatable({ part = part, rays = {}, reach = reach, clear = clear, shown = 0 }, Beacon)
	for i = 1, 2 do
		for n = 1, layers do
			local far = (n - 1) / layers
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = Instance.new("Attachment", part), Instance.new("Attachment", part)
			beam.FaceCamera, beam.Segments, beam.LightInfluence, beam.LightEmission, beam.ZOffset = true, 12, 0, 1, -1
			beam.Color, beam.Width0, beam.Width1 = ColorSequence.new(tone:Lerp(WHITE, 0.6 * far)), 0.02 * wide * (1 - far), wide * (1 - far) ^ 1.4
			beam.Enabled, beam.Parent = false, part
			table.insert(self.rays, { beam = beam, side = i })
		end
	end
	return self
end

-- where: the light they come from. ways: which way each of the two goes. shown: from 0 to 1. from: where they begin, in studs from the light
function Beacon:draw(where, ways, shown, from)
	self.part.CFrame = CFrame.new(where)
	local changed = math.abs(shown - self.shown) > 0.01 or shown == 0 and self.shown > 0
	if changed then self.shown = shown end
	for _, ray in self.rays do
		local beam, way = ray.beam, ways[ray.side]
		beam.Attachment0.Position, beam.Attachment1.Position = way * from, way * self.reach
		if changed then
			beam.Enabled = shown > 0
			beam.Transparency = NumberSequence.new(1 - (1 - self.clear) * shown, 1)
		end
	end
end

function Beacon:destroy() self.part:Destroy() end

return Beacon
