-- A sea of clouds at night, under somebody who stands high above them. It is drawn like in an animated film: every cloud is a heap in
-- flat tones, a light edge on top where the moon shines on it, its own colour under that, and then two that are more and more violet.
-- A tone is a row of balls that shine by themselves, so that one sees nothing of them but their outline. The heaps lie in three
-- rows, and the nearer a row is, the faster it drifts.
local RunService = game:GetService("RunService")

local Effects = require(script.Parent.Effects)

local CloudSea = {}
CloudSea.__index = CloudSea

local up, v3, rgb = Vector3.yAxis, Vector3.new, Color3.fromRGB
local HAZE = rgb(138, 80, 172) -- the colour of the horizon, which those far away take on
-- The tones from the top down: how much nearer to us they lie than the first one, how much lower, and how much wider they are, all
-- of it as shares of the width of the heap
local TONES = { { rgb(244, 216, 250), 0, 0, 1 }, { rgb(184, 154, 234), 0.1, 0.022, 1 }, { rgb(136, 106, 208), 0.2, 0.09, 1.04 }, { rgb(96, 72, 172), 0.3, 0.17, 1.08 } }
local LIT = { rgb(255, 232, 246), rgb(244, 150, 206) } -- the first two of them, while light runs over the clouds
-- The balls of a tone: how far they are from its middle, their radius, and how much lower than its top they end, as shares, too
local HEAP = { { -0.44, 0.1, 0.17 }, { -0.27, 0.15, 0.06 }, { -0.03, 0.215, 0 }, { 0.22, 0.12, 0.04 }, { 0.38, 0.15, 0.1 } }
-- The rows: how far away they are, from which angle to which (0 is ahead, 90 to the right), how many heaps they have, how wide these
-- are, how much higher than the place their tops are, and how much higher than that at both ends of the row, how much haze lies
-- before them, how many studs they drift in a second, and how many of the tones one sees. The last three are behind the place
local ROWS = {
	{ 30, -80, 100, 8, 23, -2.8, 0, 0, 2.6, 4 }, { 62, -72, 104, 10, 37, -2.8, 2, 0.2, 1.3, 3 }, { 118, -70, 96, 11, 60, -1.5, 20, 0.42, 0.5, 2 },
	{ 30, 185, 265, 3, 23, -2.8, 0, 0, 2.6, 4 }, { 62, 180, 270, 4, 37, -2.8, 0, 0.2, 1.3, 3 }, { 118, 175, 275, 4, 60, -1, 9, 0.42, 0.5, 2 },
}
local FLOOR = { { v3(1.5, -0.1, -2.6), 15, 1 }, { v3(-7, -0.9, -1.4), 12, -1 }, { v3(9.5, -1.2, 0), 11, 1 } } -- what one stands on

-- A cloud with its top at crest. out: the way from us to there, across: along the row. info: width, haze, drift, and how many tones
function CloudSea:_heap(crest, out, across, width, haze, speed, tones)
	for k = 1, tones do
		local color, near, low, spread = table.unpack(TONES[k])
		local seen, parts = Effects.neon(color:Lerp(HAZE, haze)), {}
		for i, ball in HEAP do
			local radius = ball[2] * width
			local spot = crest + across * ball[1] * spread * width - out * near * width - up * ((ball[3] + low) * width + radius)
			local part = Effects.makePart(CFrame.new(spot), Vector3.one * 2 * radius)
			part.Shape, part.Material, part.Color, part.Transparency = Enum.PartType.Ball, Enum.Material.Neon, seen, 0
			part.Parent = self.folder
			parts[i] = part
			table.insert(self.parts, part)
			table.insert(self.spots, spot)
			table.insert(self.speeds, speed)
		end
		if LIT[k] then table.insert(self.tones, { parts = parts, color = seen, lit = Effects.neon(LIT[k]:Lerp(HAZE, haze / 2)), far = (crest - self.place).Magnitude }) end
	end
end

-- They are gone together with parent
function CloudSea.new(parent, place)
	local self = setmetatable({ folder = Instance.new("Folder"), place = place, parts = {}, spots = {}, speeds = {}, tones = {} }, CloudSea)
	self.folder.Name = "CloudSea"
	for n, row in ROWS do
		local far, from, to, count, wide, top, rise, haze, speed, tones = table.unpack(row)
		for i = 1, count do
			local along = (i - 0.5 + ((i * 0.618 + n * 0.3) % 1 - 0.5) * 0.35) / count -- 0 to 1
			local angle = math.rad(from + (to - from) * along)
			local out, across = v3(math.sin(angle), 0, -math.cos(angle)), v3(math.cos(angle), 0, math.sin(angle)) * (i % 2 == 0 and 1 or -1)
			local high = top - wide * 0.1 * ((i + n) * 0.618 % 1) + rise * (2 * along - 1) ^ 2
			self:_heap(place + out * far * (0.94 + 0.12 * (i * 0.71 % 1)) + up * high, out, across, wide * (0.84 + 0.36 * ((i * 0.382 + n * 0.2) % 1)), haze, speed, tones)
		end
	end
	for _, info in FLOOR do self:_heap(place + info[1], -Vector3.zAxis, Vector3.xAxis * info[3], info[2], 0, 0, #TONES) end
	self.folder.Parent = parent

	local began, places = os.clock(), table.create(#self.parts)
	local drift
	drift = RunService.PreRender:Connect(function()
		if not self.folder.Parent then return drift:Disconnect() end
		local time = os.clock() - began
		for i, spot in self.spots do places[i] = CFrame.new(spot + Vector3.xAxis * self.speeds[i] * time) end
		workspace:BulkMoveTo(self.parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end)
	return self
end

-- The light of something great that bursts far away runs over them, from the horizon to us, and dies down within some seconds.
function CloudSea:light(seconds)
	local all = seconds + 0.46
	task.spawn(Effects.animate, all, function(t)
		for _, tone in self.tones do
			local since = t * all - 0.3 * math.max(0, 1 - tone.far / ROWS[3][1])
			if since < 0 then continue end
			local gone = math.clamp((since - 0.16) / seconds, 0, 1)
			local color = tone.color:Lerp(tone.lit, math.min(1, since / 0.1) * (1 - gone * gone * (3 - 2 * gone)))
			for _, part in tone.parts do part.Color = color end
		end
	end)
end

return CloudSea
