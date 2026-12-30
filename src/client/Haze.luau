-- What hangs in the air between the stage and all that is far away: the mist of the day, and the dark veil of a big move. Both are
-- walls of beams, in rings around the stage. As pictures on parts they weren't there in the first frame after a cut, and those out of
-- sight kept their old brightness for a while: each of that was an edge in the mist.
local Skies = require(script.Parent.Skies)
local UIKit = require(script.Parent.UIKit)

local Haze = {}
Haze.__index = Haze

local up, v3 = Vector3.yAxis, Vector3.new
local rgb, BLACK = Color3.fromRGB, Color3.new()

-- The mist. low, high: from where to where. strong: how much of what is behind it hides at its foot
-- It is thin, and bluer and darker than the pale stone of gate and castle: the stage in front of them is the lightest place.
local FAR = { low = -46, high = 36, strong = 0.28, color = rgb(214, 186, 238) }
local RUINS = { low = -12, high = 34, strong = 0.24, color = rgb(112, 100, 198) }
local STAGE = { low = -2, high = 34, strong = 0.24, color = rgb(136, 126, 220) }
local GRASS = { low = -2, high = 6, strong = 0.95, color = rgb(150, 132, 222) } -- what sticks out behind the edge is as blue as all that is far away
local FALL = { { 0, 0 }, { 0.35, 0.22 }, { 0.7, 0.75 }, { 1, 1 } } -- how much of that there is on the way down
local DIM = 0.28 -- how bright the mist still is in the dark

-- The veil: how much it hides at most. There is none in a film, which has a sky of its own (see Ruins)
local NIGHT, VEIL = rgb(17, 10, 54), 0.5
-- The same for a night between the moves (see StageLight:night)
local EVE, SHADE = 0.62, { { 112, 0 }, { 36, 0.5 }, { 18, 0.9 }, { 2, 1 } }

-- What takes colour and contrast out of the ruins while there is a fight (see StageLight:backdrop): all of it up to a height, and nothing
-- higher up, where the stars are
local CALM = { { 112, 0 }, { 36, 0 }, { 20, 1 }, { 2, 1 } }

-- The rings: how far away, the mist in them (from the back to the front) and the heights where one beam ends and the next one begins.
-- What hangs at the edge of the stage is one ring, because see-through things that are equally far away change their order all the time.
local EDGE, TOP = 39.9, 112 -- of the stage: whatever is on it is before the last ring
local RINGS = {
	{ far = 86, mist = { FAR }, heights = { 36, 7.3, -21.4, -46 } },
	{ far = 59, mist = { RUINS }, heights = { 30, 15.3, 0.6, -12 } },
	{ far = EDGE, mist = { STAGE, GRASS }, heights = { TOP, 36, 20, 6, 3.2, 0.4, -2, -26 }, veiled = true },
}
local BEYOND = 64 -- from this far outside one would see the veil itself, so it isn't there

-- Where a value lies on its way through some points
local function along(points, x)
	local last = points[1]
	for _, point in points do
		if (x - point[1]) * (points[#points][1] - points[1][1]) <= 0 then
			return point == last and point[2] or last[2] + (point[2] - last[2]) * (x - last[1]) / (point[1] - last[1])
		end
		last = point
	end
	return last[2]
end

-- How much a mist hides at a height
local function hides(mist, height)
	local down = (mist.high - height) / (mist.high - mist.low)
	return (down < 0 or down > 1) and 0 or mist.strong * along(FALL, down)
end

function Haze.new(parent, center)
	local self = setmetatable({ center = center, day = true, left = 1, calm = 0, calmed = BLACK, looks = {}, walls = {} }, Haze)
	local folder = UIKit.new("Folder", { Name = "Haze" }, parent)
	for i, ring in RINGS do
		local width = 2 * ring.far * math.tan(math.pi / Skies.SIDES)
		Skies.surround(center, ring.far, function(place) table.insert(self.walls, { ring = i, place = place, beams = Skies.pile(folder, place, width, ring.heights) }) end)
	end
	self.lid = Skies.pile(folder, CFrame.lookAt(center + up * TOP, center, Vector3.zAxis), EDGE * 2.1, { EDGE * 1.05, EDGE * -1.05 })[1]
	self:show(0, nil, 0, NIGHT)
	return self
end

-- The colour at a height of a ring, and how clear it is there: one layer after the other, from the back to the front.
function Haze:_mix(ring, height)
	local color, share = NIGHT, 0
	local function lay(tint, more)
		if more == 0 then return end
		share = 1 - (1 - share) * (1 - more)
		color = color:Lerp(tint, more / share)
	end
	local light = 1 - (1 - DIM) * self.level
	for _, mist in self.day and ring.mist or {} do lay(BLACK:Lerp(mist.color, light), hides(mist, height)) end
	if ring.veiled then
		if self.calm > 0 and not self.away and not self.ruins then lay(BLACK:Lerp(self.calmed, light), self.left * self.calm * (1 - self.eve) * along(CALM, height)) end
		lay(self.tone, self.left * self.rests * along(SHADE, height))
		lay(NIGHT, self.veil)
	end
	return color, 1 - share
end

function Haze:_hang(wall)
	for i, beam in wall.beams do
		local look = wall.there and self.looks[wall.ring][i]
		if look then beam.Color, beam.Transparency = look[1], look[2] end
		beam.Enabled = look and true or false
	end
end

-- How dark it is. ruins: whether it is a film with a sky of its own. eve: how much it is a night between the moves (0 to 1),
-- and tone is the colour of that.
function Haze:show(level, ruins, eve, tone)
	self.level, self.ruins, self.veil = level, ruins, (self.away or ruins) and 0 or self.left * level * VEIL
	self.eve, self.tone, self.rests = eve, tone, self.away and 0 or EVE * eve * (1 - level)
	for k, ring in RINGS do
		local looks = {}
		for i = 1, #ring.heights - 1 do
			local top, above = self:_mix(ring, ring.heights[i] - 0.01)
			local foot, below = self:_mix(ring, ring.heights[i + 1] + 0.01)
			if above == 1 then top = foot elseif below == 1 then foot = top end
			looks[i] = (above < 1 or below < 1) and { ColorSequence.new(top, foot), NumberSequence.new(above, below) }
		end
		self.looks[k] = looks
	end
	for _, wall in self.walls do
		if wall.there then self:_hang(wall) end
	end
	local clear = 1 - self.veil
	self.lid.Color, self.lid.Transparency, self.lid.Enabled = ColorSequence.new(NIGHT), NumberSequence.new(clear), clear < 1
end

-- share: how much is left of the veil and of all that calms the ruins
function Haze:thin(share)
	self.left = share
	self:show(self.level, self.ruins, self.eve, self.tone)
end

-- For every frame. Walls between the camera and the stage aren't there.
function Haze:watch(eye)
	local away = ((eye - self.center) * v3(1, 0, 1)).Magnitude > BEYOND
	if away ~= self.away then
		self.away = away
		self:show(self.level, self.ruins, self.eve, self.tone)
	end
	for _, wall in self.walls do
		local there = (eye - wall.place.Position):Dot(wall.place.LookVector) > 0
		if there ~= wall.there then
			wall.there = there
			self:_hang(wall)
		end
	end
end

return Haze
