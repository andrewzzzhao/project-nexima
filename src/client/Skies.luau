-- The skies of the films: a ring of walls around the scene, and before it whatever can be seen in the sky. Every hero brings the
-- one of the place they come from (see WishPlaces). The walls are beams: pictures on parts would be missing for one frame after
-- every cut to where nobody has looked before.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Ambience = require(script.Parent.Ambience)
local Effects = require(script.Parent.Effects)
local Strokes = require(script.Parent.Strokes)
local UIKit = require(script.Parent.UIKit)

local Skies = { SIDES = 12, FAR = 300 } -- the number of walls, and how far away they are
Skies.WIDE = 2 * Skies.FAR * math.tan(math.pi / Skies.SIDES) -- one wall
Skies.LOW, Skies.HIGH = -Skies.FAR, Skies.FAR * 2.7 -- where they end

local FAR, LOW, HIGH = Skies.FAR, Skies.LOW, Skies.HIGH
local rgb, v3, up = Color3.fromRGB, Vector3.new, Vector3.yAxis
local WHITE = Color3.new(1, 1, 1)
local random = Random.new()

---- Walls

-- A wall of colour that looks to where its place looks. colors and clear go from its top to its foot. Returns its part and its beam.
function Skies.curtain(place, width, height, colors, clear, segments)
	local part = Effects.makePart(place, Vector3.one)
	local ends = {}
	for i, y in { height / 2, height / -2 } do -- it is as wide as they look up, and runs down from one to the other
		ends[i] = UIKit.new("Attachment", { CFrame = CFrame.fromMatrix(up * y, -up, Vector3.xAxis) }, part)
	end
	return part, UIKit.new("Beam", {
		Attachment0 = ends[1], Attachment1 = ends[2], Width0 = width, Width1 = width, Segments = segments or 60, FaceCamera = false,
		Color = colors, Transparency = clear, LightInfluence = 0, LightEmission = 0,
	}, part)
end

-- Calls each(place, number) for every wall of a ring, some studs away from a place. Its own place is its middle and looks inwards.
function Skies.surround(center, far, each)
	for i = 0, Skies.SIDES - 1 do
		local out = CFrame.Angles(0, -2 * math.pi * i / Skies.SIDES, 0).LookVector
		each(CFrame.lookAt(center + out * far, center), i)
	end
end

---- What a sky is made of

local Sky = {}
Sky.__index = Sky

-- A place in the sky: how many degrees to the right of what is behind the enemies, how high and how far away.
function Sky:at(angle, height, far) return self.center + CFrame.Angles(0, -math.rad(angle), 0).LookVector * far + up * height end

-- How much of a beam is there: from 0 to 1. whole: how clear it is when all of it is there.
local function show(beam, whole, share)
	local shown = {}
	for i, point in whole.Keypoints do shown[i] = NumberSequenceKeypoint.new(point.Time, 1 - (1 - point.Value) * share) end
	beam.Transparency = NumberSequence.new(shown)
end

-- The whole ring in some colours. rows, from the top down: a height, its colour, and how much it hides of what is behind it.
function Sky:walls(rows)
	local colors, clear, tall = {}, {}, HIGH - LOW
	for i, row in rows do
		local down = (HIGH - row[1]) / tall
		colors[i], clear[i] = ColorSequenceKeypoint.new(down, row[2]), NumberSequenceKeypoint.new(down, 1 - row[3])
	end
	local function hang(place, width, height, shades, whole)
		local part, beam = Skies.curtain(place, width, height, shades, NumberSequence.new(1))
		part.Parent, self.beams[beam] = self.walled, whole
	end
	Skies.surround(self.center + up * (HIGH + LOW) / 2, FAR, function(place)
		hang(place, 2 * FAR * math.tan(math.pi / Skies.SIDES), tall, ColorSequence.new(colors), NumberSequence.new(clear))
	end)
	hang(CFrame.lookAt(self.center + up * HIGH, self.center, Vector3.zAxis), FAR * 2.1, FAR * 2.1, ColorSequence.new(rows[1][2]), NumberSequence.new(clear[1].Value)) -- a lid
end

-- A soft light in it. wide and high are in studs. It blazes at the climax of the film.
function Sky:glow(angle, height, far, wide, high, color, clear)
	local spot = self:at(angle, height, far)
	local part = Effects.makePart(CFrame.lookAt(spot, self.center + up * height), Vector3.one)
	local ends = {}
	for i, x in { wide / -2, wide / 2 } do ends[i] = UIKit.new("Attachment", { Position = v3(x, 0, 0) }, part) end
	local beam = UIKit.new("Beam", {
		Attachment0 = ends[1], Attachment1 = ends[2], Width0 = high, Width1 = high, Segments = 20, FaceCamera = false,
		Texture = Images.glow, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0, Color = ColorSequence.new(color), LightInfluence = 0, LightEmission = 0.5,
	}, part)
	part.Parent = self.folder
	self.beams[beam] = NumberSequence.new(clear)
	table.insert(self.lights, beam)
	return beam
end

-- Something that is in the air all around, all the time: stars that twinkle, embers, snow. With a reach all of it lies on a sphere
-- so far away, or else it fills a box around the stage. more: other properties of its emitter.
function Sky:air(kind, color, scale, rate, more, reach)
	local space = Effects.makePart(CFrame.new(self.center + up * (reach and 0 or 12)), reach and Vector3.one * 2 * reach or v3(84, 26, 76))
	local bits = Effects.emitter(kind, color, scale)
	if reach then bits.Shape, bits.ShapeStyle = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeStyle.Surface end
	bits.Speed, bits.Drag, bits.Acceleration = NumberRange.new(0), 0, Vector3.zero
	for key, value in more do bits[key] = value end
	bits.Rate, bits.Enabled = rate, true
	bits.Parent = space
	space.Parent = self.folder
	bits:Emit(math.ceil(rate * bits.Lifetime.Max * 0.7)) -- as many as there will be
	table.insert(self.bits, bits)
	return bits
end

-- count: how many of them there are. scale: how large they are.
function Sky:stars(count, scale, color)
	local life = 11 -- seconds
	return self:air("sparkle", color or rgb(226, 232, 255), scale, count / life, {
		Lifetime = NumberRange.new(life * 0.6, life), LightEmission = 0.8, RotSpeed = NumberRange.new(-8, 8), Brightness = 2,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.12, 5 * scale, 2.4 * scale), NumberSequenceKeypoint.new(0.5, 3 * scale, 1.2 * scale), NumberSequenceKeypoint.new(0.85, 5 * scale, 2.4 * scale), NumberSequenceKeypoint.new(1, 0) }),
	}, FAR - 12)
end

-- Banks of clouds in flat colours, all around. Each: { how many, how far away, how high, how much that differs, how tall they are, how
-- flat, colour }
function Sky:clouds(rows)
	for row, info in rows do
		for i = 1, info[1] do
			local spot = self:at((i + random:NextNumber(-0.3, 0.3) + row * 0.4) / info[1] * 360, info[3] + random:NextNumber(-1, 1) * info[4], info[2])
			local cloud = Effects.prop(self.folder, "Cloud", spot, info[5] * random:NextNumber(0.8, 1.25), random:NextInteger(0, 3) * 90, info[6])
			cloud.TextureID, cloud.Material, cloud.Color, cloud.CastShadow = "", Enum.Material.Neon, Effects.neon(info[7]), false
			table.insert(self.props, cloud)
			Ambience.sway(cloud, v3(random:NextNumber(-9, 9), 0, random:NextNumber(-9, 9)), 8 + row)
		end
	end
end

-- Lanterns that rise into the night.
function Sky:lanterns(count, color)
	for i = 1, count do
		local far = random:NextNumber(56, 150)
		local lantern = Effects.prop(self.folder, "Lantern", self:at(i * 137.5, random:NextNumber(3, 26) + far * 0.22, far), 2.4 + far * 0.012, i * 50)
		Ambience.glow(lantern, Vector3.zero, 4.6 + far * 0.03, color, 1)
		Ambience.sway(lantern, v3(random:NextNumber(-3, 3), 9, random:NextNumber(-3, 3)), random:NextNumber(7, 11))
		table.insert(self.props, lantern)
	end
end

-- Northern lights: rays side by side along a wavy line, from one angle to another.
function Sky:aurora(from, to, height, low, high)
	local count = 26
	for i = 0, count do
		local wave = math.sin(i * 0.55 + from)
		local tall = height * (0.8 + 0.3 * math.sin(i * 0.93))
		local spot = self:at(from + (to - from) * i / count, 46 + tall / 2 + 13 * wave, 236 + 26 * wave)
		local colors = ColorSequence.new({ ColorSequenceKeypoint.new(0, high), ColorSequenceKeypoint.new(0.55, high:Lerp(low, 0.6)), ColorSequenceKeypoint.new(0.85, low), ColorSequenceKeypoint.new(1, low:Lerp(WHITE, 0.3)) })
		local part, ray = Skies.curtain(CFrame.lookAt(spot, self.center + up * spot.Y - up * self.center.Y), 30, tall, colors, NumberSequence.new(1), 12)
		local strong = math.min(1, 3 * math.min(i, count - i) / count) * (0.62 + 0.3 * math.sin(i * 1.7)) -- both ends fade away
		self.beams[ray] = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 1 - 0.3 * strong), NumberSequenceKeypoint.new(0.84, 1 - strong), NumberSequenceKeypoint.new(0.92, 1 - strong), NumberSequenceKeypoint.new(1, 1) })
		ray.LightEmission = 0.6
		part.Parent = self.folder
		Ambience.breathe(ray, random:NextNumber(1.4, 2.6), { Width0 = 16, Width1 = 21 })
		table.insert(self.lights, ray)
	end
end

-- Calls something again and again, as long as the sky is there: least to most seconds later each time.
function Sky:every(least, most, call)
	task.spawn(function()
		task.wait(least)
		while self.folder.Parent and not self.gone do
			call()
			task.wait(random:NextNumber(least, most))
		end
	end)
end

---- The skies

-- colors: at the top, high, low, and at the horizon. dress(sky): what else there is. peak(sky): what happens at the climax. ruins: the
-- colour of what stands around the stage, as it looks against this sky.
local HEIGHTS = { 405, 165, 56, 3 } -- studs
local PLANS = {
	-- A burning sunset
	Kai = {
		colors = { rgb(18, 10, 50), rgb(102, 30, 82), rgb(224, 86, 62), rgb(255, 194, 108) }, ruins = rgb(46, 14, 48),
		dress = function(sky)
			for _, angle in { -9, 171 } do
				sky:glow(angle, 20, 288, 430, 150, rgb(255, 146, 66), 0.2)
				sky:glow(angle, 9, 286, 170, 54, rgb(255, 230, 170), 0.12)
			end
			sky:clouds({ { 7, 272, 118, 18, 30, 3.8, rgb(80, 26, 76) }, { 9, 262, 64, 14, 15, 5, rgb(158, 48, 72) }, { 10, 250, 24, 8, 8, 6.4, rgb(240, 124, 74) } })
			sky:air("glow", rgb(255, 140, 60), 0.3, 22, { Lifetime = NumberRange.new(1.8, 3.2), Speed = NumberRange.new(0.3, 1), Acceleration = v3(0.8, 1.6, 0) })
		end,
	},
	-- Lanterns rise over still water
	Mira = {
		colors = { rgb(6, 10, 54), rgb(18, 40, 128), rgb(58, 118, 204), rgb(176, 226, 250) }, ruins = rgb(12, 24, 84),
		dress = function(sky)
			sky:stars(150, 0.7)
			sky:glow(0, 4, 288, 480, 70, rgb(190, 234, 255), 0.35)
			sky:lanterns(22, rgb(255, 190, 104))
		end,
	},
	-- Northern lights
	Bram = {
		colors = { rgb(6, 10, 50), rgb(12, 32, 100), rgb(30, 88, 150), rgb(122, 200, 230) }, ruins = rgb(8, 22, 70),
		dress = function(sky)
			sky:stars(130, 0.7)
			sky:aurora(-78, 52, 110, rgb(80, 255, 190), rgb(110, 120, 255))
			sky:aurora(112, 238, 96, rgb(80, 255, 190), rgb(110, 120, 255))
			sky:air("sparkle", rgb(214, 238, 255), 0.2, 26, { Lifetime = NumberRange.new(2.4, 4), Speed = NumberRange.new(0.2, 0.8), Acceleration = v3(-0.3, -1.1, 0) })
		end,
	},
	-- In the middle of a thunderstorm
	Juno = {
		colors = { rgb(10, 6, 30), rgb(38, 22, 84), rgb(98, 62, 172), rgb(172, 128, 236) }, ruins = rgb(24, 14, 58),
		dress = function(sky)
			sky:clouds({ { 9, 272, 58, 9, 38, 3, rgb(74, 50, 138) }, { 9, 240, 92, 10, 36, 3, rgb(46, 32, 96) }, { 8, 205, 128, 10, 34, 3.2, rgb(26, 18, 62) } })
			local sheet = sky:glow(0, 40, 284, 260, 130, rgb(196, 150, 255), 1)
			sky:every(0.55, 1.2, function() -- the clouds light up, and a bolt comes out of them
				local angle = random:NextNumber(-70, 250)
				sheet.Parent.CFrame = CFrame.lookAt(sky:at(angle, 40, 284), sky.center + up * 40)
				task.spawn(Effects.animate, 0.36, function(t) sheet.Transparency = NumberSequence.new(0.35 + 0.65 * t * t) end)
				Effects.strike(sky:at(angle, 120, 238), sky:at(angle + random:NextNumber(-7, 7), 2, 238), rgb(206, 160, 255), 1.5, 9)
			end)
		end,
		peak = function(sky)
			for i = -1, 1 do Effects.strike(sky:at(i * 26 - 4, 130, 220), sky:at(i * 30, 0, 220), rgb(222, 184, 255), 2.4, 11) end
		end,
	},
	-- The night of an eclipse: the only light is far away, all around at the edge of the world
	Sable = {
		colors = { rgb(6, 3, 20), rgb(24, 14, 64), rgb(104, 72, 190), rgb(222, 202, 255) }, ruins = rgb(16, 8, 42),
		dress = function(sky)
			sky:stars(110, 0.6, rgb(206, 190, 255))
			for angle = 0, 270, 90 do sky:glow(angle, 5, 288, 460, 60, rgb(214, 190, 255), 0.3) end
			sky:air("petal", rgb(116, 84, 210), 0.9, 12, { Lifetime = NumberRange.new(2.4, 4), Speed = NumberRange.new(0.4, 1.4), Acceleration = v3(-1.2, -0.5, 0) })
		end,
	},
	-- The night of the festival
	Tolly = {
		colors = { rgb(10, 12, 58), rgb(44, 26, 106), rgb(136, 54, 130), rgb(255, 150, 110) }, ruins = rgb(34, 16, 70),
		dress = function(sky)
			sky:stars(90, 0.6)
			for _, angle in { 0, 180 } do sky:glow(angle, 4, 288, 480, 66, rgb(255, 176, 116), 0.25) end
			sky:lanterns(12, rgb(255, 168, 80))
			local party = { rgb(255, 120, 90), rgb(255, 176, 74), rgb(255, 130, 176), rgb(130, 200, 255), rgb(180, 140, 255) }
			sky:every(0.4, 0.75, function()
				Strokes.bloom(sky:at(random:NextNumber(-60, 60) + random:NextInteger(0, 1) * 180, random:NextNumber(56, 116), 210), party[random:NextInteger(1, #party)], random:NextNumber(40, 62), 1.5, rgb(255, 232, 190))
			end)
		end,
		peak = function(sky)
			for i = -2, 2 do task.delay(math.abs(i) * 0.09, Strokes.bloom, sky:at(i * 21, 92 - 13 * math.abs(i), 200), i % 2 == 0 and rgb(255, 186, 84) or rgb(255, 126, 120), 70, 1.7, rgb(255, 240, 200)) end
		end,
	},
	-- The last hour of a night. With her blow the sun rises (FilmKit.sunrise): the stars go out, and the clouds burn in its light
	Astra = {
		colors = { rgb(8, 12, 60), rgb(34, 32, 118), rgb(150, 78, 150), rgb(255, 184, 128) }, ruins = rgb(30, 22, 88),
		dress = function(sky)
			sky.night = sky:stars(170, 0.8)
			sky:glow(0, 4, 288, 480, 60, rgb(255, 190, 134), 0.3)
			sky:clouds({ { 9, 270, 2, 4, 20, 3.6, rgb(222, 132, 142) }, { 8, 236, -10, 4, 20, 3.6, rgb(108, 74, 158) } })
			sky:air("glow", rgb(255, 222, 150), 0.26, 20, { Lifetime = NumberRange.new(2, 3.4), Speed = NumberRange.new(0.2, 0.8), Acceleration = v3(0.3, 1.2, 0) })
		end,
		peak = function(sky)
			sky.night.TimeScale, sky.night.Enabled = 9, false
			for _, cloud in sky.props do Effects.tween(cloud, 0.4, { Color = Effects.neon(rgb(255, 206, 140)) }, nil, nil, 0.1) end
		end,
	},
	-- Nothing but stars
	Orion = {
		colors = { rgb(4, 4, 26), rgb(14, 10, 62), rgb(50, 32, 122), rgb(126, 92, 214) }, ruins = rgb(12, 8, 46),
		dress = function(sky)
			sky:stars(420, 0.5)
			sky:stars(60, 1.2, rgb(255, 226, 180))
			for _, angle in { 0, 180 } do sky:glow(angle, 2, 288, 480, 56, rgb(150, 110, 255), 0.45) end
		end,
		peak = function(sky)
			for i = 1, 5 do
				task.delay(i * 0.07, function()
					local angle = i * 24 - 76
					Effects.star(sky:at(angle, 150, 230), sky:at(angle + 26, 34, 230), rgb(214, 200, 255), 3.4, 0.6, Enum.EasingStyle.Linear)
				end)
			end
		end,
	},
	-- A quiet night without a moon
	Celeste = {
		colors = { rgb(8, 10, 44), rgb(18, 18, 76), rgb(56, 42, 128), rgb(196, 130, 206) }, ruins = rgb(18, 14, 62),
		dress = function(sky)
			sky:stars(200, 0.7)
			sky:glow(0, 3, 288, 480, 60, rgb(255, 176, 220), 0.45)
		end,
	},
}

-- The dusk of the others: the horizon glows in a colour, the sky above gets dark, and its planets and stars shine through.
local EVENING = rgb(14, 10, 42)
local function dusk(color, deep)
	local top, bottom = EVENING:Lerp(deep, 0.12), deep:Lerp(color, 0.5)
	return {
		{ HIGH, top, 0.9 }, { FAR * 1.2, top, 0.85 }, { FAR * 0.55, top:Lerp(bottom, 0.05), 0.62 }, { FAR * 0.25, top:Lerp(bottom, 0.5), 0.5 },
		{ FAR * 0.08, bottom, 0.62 }, { FAR * -0.1, bottom, 0.62 }, { FAR * -0.4, top:Lerp(bottom, 0.8), 0.35 }, { LOW, top:Lerp(bottom, 0.8), 0 },
	}
end

local function rows(colors)
	local top, high, low, horizon = table.unpack(colors)
	return {
		{ HIGH, top, 1 }, { HEIGHTS[1], top, 0.98 }, { HEIGHTS[2], high, 0.97 }, { HEIGHTS[3], low, 0.97 }, { HEIGHTS[4], horizon, 0.97 },
		{ -40, horizon:Lerp(low, 0.6), 0.97 }, { -130, high, 0.98 }, { LOW, top, 1 },
	}
end

-- Hangs up a sky around a place, first without showing it: that of a hero, if id is somebody who has one, or a dusk in two colours.
-- folder has the walls, and sights what is before them.
function Skies.new(parent, center, color, deep, id)
	local plan = PLANS[id]
	local sky = setmetatable({
		center = center, plan = plan, beams = {}, lights = {}, bits = {}, props = {}, ruins = plan and plan.ruins or EVENING:Lerp(deep, 0.2),
		walled = UIKit.new("Folder", { Name = "Dusk" }, parent), folder = UIKit.new("Folder", { Name = "Sights" }, parent),
	}, Sky)
	sky:walls(plan and rows(plan.colors) or dusk(color, deep))
	if plan then plan.dress(sky) end
	return sky
end

-- It comes (from 0 to 1) or goes (from 1 to 0) within some seconds.
function Sky:draw(from, to, seconds)
	self.gone = to == 0
	local function set(t)
		for beam, whole in self.beams do show(beam, whole, from + (to - from) * t) end
	end
	if to == 0 then
		for _, bits in self.bits do
			bits.Enabled, bits.TimeScale = false, 4
		end
		for _, prop in self.props do
			if seconds > 0 then Effects.tween(prop, seconds, { Transparency = 1 }) else prop.Transparency = 1 end
		end
	end
	if seconds > 0 then task.spawn(Effects.animate, seconds, set) else set(1) end
end

-- The climax of the film: every light in the sky blazes up for a moment.
local BLAZE = 1.3 -- how much brighter they get
function Sky:peak()
	if self.gone or self.peaked or not self.plan then return end
	self.peaked = true
	if self.plan.peak then self.plan.peak(self) end
	task.spawn(Effects.animate, 0.9, function(t)
		for _, beam in self.lights do beam.Brightness = 1 + BLAZE * math.min(t / 0.1, 1) * (1 - t) end
	end)
end

-- Takes away the sky and leaves what is before it, for a night that somebody else hangs up in its place.
function Sky:strip()
	for beam in self.beams do
		if beam:IsDescendantOf(self.walled) then self.beams[beam] = nil end
	end
	self.walled:Destroy()
end

function Sky:destroy()
	self.gone = true
	self.walled:Destroy()
	self.folder:Destroy()
end

return Skies
