-- The sky of Orion's night, behind whoever stands in it: the pale road of all the stars that nobody can count runs right across it,
-- clouds of violet light hang far behind that, and on its horizon stand kings who are made of stars. When there is a greater one than
-- they are, they bow and lower their swords.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Constellation = require(script.Parent.Constellation)
local Effects = require(script.Parent.Effects)
local Skies = require(script.Parent.Skies)

local KingsNight = {}
KingsNight.__index = KingsNight

local rgb, v3 = Color3.fromRGB, Vector3.new
local LASTS = 20 -- seconds. It goes with the night anyway
-- All studs below are as if there were room up to 300 studs, and everything is made nearer and smaller by this share in the end. It
-- looks the same, but only what hangs at most 200 studs away is always drawn in front of the walls of the sky (see SIGHT in Skies).
local NEAR = 0.66

-- The road of stars: how high it is in the middle of the picture and how far away, how wide and how thick it is, and how much it rises
-- to the right
local ROAD = { high = 7, far = 270, wide = 660, thick = 150, rises = 25 }
-- Its light, from its upper edge to its lower one: where, its colour, and how clear it is
local ACROSS = { { 0, rgb(70, 70, 200), 1 }, { 0.26, rgb(92, 86, 224), 0.88 }, { 0.5, rgb(170, 150, 250), 0.66 }, { 0.74, rgb(130, 64, 196), 0.88 }, { 1, rgb(80, 40, 150), 1 } }
-- What it is made of: rows of how many clouds of stars lie along it, how far off its middle they may be, how wide and how thick they are
-- at least and at most, how clear, and their colours. The last ones are dust, a dark cleft in its middle
local HEAPS = {
	{ 13, 20, { 70, 120 }, { 34, 60 }, 0.8, { rgb(150, 136, 255), rgb(196, 120, 236), rgb(120, 132, 255) } },
	{ 17, 13, { 34, 70 }, { 14, 32 }, 0.56, { rgb(238, 230, 255), rgb(214, 214, 255), rgb(246, 214, 244) } },
	{ 12, 5, { 38, 74 }, { 8, 15 }, 0.42, { rgb(34, 22, 96), rgb(42, 22, 104) } },
}
local REACH = 250 -- studs along it, to each side
-- What hangs in it: a picture, how many degrees to the right, how high and how far away it is, how wide and how high in studs, how much
-- it rises to the right, its colour and how clear it is
local CLOUDS = {
	{ "glow", 0, -4, 290, 620, 74, 0, rgb(120, 84, 236), 0.42 }, -- the last light on the horizon
	{ "glow", 27, 6, 284, 250, 96, 32, rgb(170, 60, 206), 0.52 }, { "glow", 34, 16, 282, 150, 74, -14, rgb(206, 84, 196), 0.62 }, { "puff", 25, 9, 281, 120, 66, 24, rgb(150, 74, 220), 0.86 },
	{ "glow", -26, 13, 284, 240, 104, -18, rgb(60, 72, 226), 0.55 }, { "glow", -35, 6, 282, 150, 80, 26, rgb(130, 56, 210), 0.58 }, { "puff", -29, 11, 281, 130, 70, -12, rgb(84, 88, 236), 0.86 },
	{ "glow", 4, 27, 284, 280, 80, 20, rgb(104, 58, 214), 0.62 },
}
-- Its small stars: how many, how large, and in which part of the road, as a share of how thick it is
local STARS = { { 260, 1, 0.2 }, { 130, 1.5, 0.5 }, { 60, 2.6, 1.4 } }

-- A king. His stars, in shares of how tall he is: how far towards whom he bows to and how high, how large, and what goes along with them.
local AWAY, SINKS = 240, 0.5 -- studs, and seconds
local KING = {
	{ -0.075, 0.86, 0.05, "head" }, { -0.105, 0.985, 0.11, "head" }, { -0.038, 0.905, 0.04, "head" }, { 0, 1.03, 0.15, "head" }, -- his crown
	{ 0.038, 0.905, 0.04, "head" }, { 0.105, 0.985, 0.11, "head" }, { 0.075, 0.86, 0.05, "head" },
	{ 0, 0.735, 0.06, "body" }, { -0.2, 0.665, 0.1, "body" }, { 0.2, 0.665, 0.1, "body" }, { 0, 0.42, 0.08 }, -- chin, shoulders and belt
	{ -0.29, 0.34, 0.05 }, { 0.24, 0.3, 0.05 }, { -0.36, 0, 0.09 }, { -0.03, 0.05, 0.05 }, { 0.3, 0, 0.09 }, -- his cloak
	{ 0.34, 0.5, 0.05, "body" }, { 0.35, 0.68, 0.09, "sword" }, { 0.35, 0.6, 0.03, "sword" }, { 0.35, 1.34, 0.15, "sword" }, { 0.275, 0.77, 0.05, "sword" }, { 0.425, 0.77, 0.05, "sword" },
}
local LINES = {
	{ 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 5 }, { 5, 6 }, { 6, 7 }, { 7, 1 }, { 1, 8 }, { 7, 8 }, { 8, 9 }, { 8, 10 }, { 9, 11 }, { 10, 11 }, { 9, 12 }, { 12, 14 }, { 10, 13 }, { 13, 16 },
	{ 14, 15 }, { 15, 16 }, { 11, 15 }, { 10, 17 }, { 17, 18 }, { 19, 20 }, { 21, 22 },
}
local WAIST, NECK, HAND = v3(0, 0.42, 0), v3(0, 0.735, 0), v3(0.35, 0.68, 0)

local function around(at, pivot, degrees) return pivot + CFrame.Angles(0, 0, math.rad(degrees)) * (at - pivot) end

-- Where one of his stars is after a share of his bow
local function bowed(star, share)
	local at, part = v3(star[1], star[2], 0), star[4]
	if part == "head" then at = around(at, NECK, -24 * share) end
	if part == "sword" then at = around(at, HAND, -134 * share) + v3(0.05, -0.13, 0) * share end
	return part and around(at, WAIST, -11 * share) or at
end

-- parent: what it goes with. place: where one looks from, and to the middle of what one sees of it.
function KingsNight.new(parent, place, color)
	local self = setmetatable({ parent = parent, place = place, color = color, figures = {} }, KingsNight)
	local colors, clear = {}, {}
	for i, row in ACROSS do colors[i], clear[i] = ColorSequenceKeypoint.new(row[1], row[2]), NumberSequenceKeypoint.new(row[1], row[3]) end
	local road = self:_at(0, ROAD.high, ROAD.far) * CFrame.Angles(0, 0, -math.rad(ROAD.rises))
	Skies.curtain(road, ROAD.wide * NEAR, ROAD.thick * NEAR, ColorSequence.new(colors), NumberSequence.new(clear), 40).Parent = parent
	for _, row in CLOUDS do
		local picture, right, high, far, wide, tall, rises, tint, thin = table.unpack(row)
		self:_cloud(picture, self:_at(right, high, far) * CFrame.Angles(0, 0, -math.rad(rises)), wide, tall, tint, thin)
	end
	local random = Random.new(4) -- the same sky every time
	for i, row in HEAPS do
		local count, off, wide, tall, thin, tints = table.unpack(row)
		for k = 1, count do
			local along, across = REACH * (2 * (k - 0.5 + random:NextNumber(-0.4, 0.4)) / count - 1), random:NextNumber(-off, off)
			local spot = road * CFrame.new(along * NEAR, across * NEAR, -2 * i) * CFrame.Angles(0, 0, math.rad(random:NextNumber(-20, 20)))
			self:_cloud("glow", spot, random:NextNumber(wide[1], wide[2]), random:NextNumber(tall[1], tall[2]), tints[k % #tints + 1], thin, i == #HEAPS)
		end
	end
	for _, row in STARS do
		local space, large = Effects.makePart(road * CFrame.new(0, 0, -8), v3(2 * REACH * NEAR, ROAD.thick * row[3] * NEAR, 2)), row[2] * NEAR
		local stars = Effects.emitter("sparkle", rgb(232, 226, 255), 1)
		stars.Speed, stars.RotSpeed, stars.Lifetime, stars.LightEmission = NumberRange.new(0), NumberRange.new(-6, 6), NumberRange.new(LASTS), 0.8
		stars.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, large, large * 0.6), NumberSequenceKeypoint.new(0.5, large * 0.8, large * 0.4), NumberSequenceKeypoint.new(1, large, large * 0.6) })
		stars.Parent = space
		space.Parent = parent
		stars:Emit(row[1])
	end
	return self
end

-- A place in it that looks back: how many degrees to the right, how high and how far away.
function KingsNight:_at(right, high, far)
	local from = self.place.Position
	return CFrame.lookAt((self.place * CFrame.Angles(0, -math.rad(right), 0) * CFrame.Angles(math.rad(high), 0, 0) * CFrame.new(0, 0, -far * NEAR)).Position, from)
end

-- A soft picture that hangs in it. dark: it only hides what is behind it.
function KingsNight:_cloud(picture, place, wide, tall, color, clear, dark)
	local part, beam = Effects.makePart(place, Vector3.one), Instance.new("Beam")
	wide, tall = wide * NEAR, tall * NEAR
	for i, x in { wide / 2, wide / -2 } do
		local edge = Instance.new("Attachment")
		edge.Position, edge.Parent = v3(x, 0, 0), part
		beam["Attachment" .. i - 1], beam["Width" .. i - 1] = edge, tall
	end
	beam.FaceCamera, beam.Segments, beam.LightInfluence, beam.LightEmission = true, 4, 0, dark and 0 or 0.4
	beam.Texture, beam.TextureMode, beam.TextureSpeed = Images[picture], Enum.TextureMode.Stretch, 0
	beam.Color, beam.Transparency, beam.Parent = ColorSequence.new(color), NumberSequence.new(clear), part
	part.Parent = self.parent
end

-- Kings on its horizon, instead of those who were there before. rows: how many degrees to the right each of them stands and how tall
-- he is, in studs. light: how much of their light they have. every: with it their stars come one after the other, so many seconds later.
function KingsNight:kings(rows, light, every)
	for _, king in self.figures do king.figure.holder:Destroy() end
	self.figures = {}
	for i, row in rows do
		local figure, stars, lines = Constellation.new(self.color, LASTS, self:_at(row[1], -2, AWAY), 0.2 * NEAR), {}, {}
		local tall = row[2] * NEAR
		local size = v3(row[1] > 0 and tall or -tall, tall, 0) -- all of them look to the middle
		for k, star in KING do stars[k] = figure:star(bowed(star, 0) * size, star[3] * tall, (every or 0) * k) end
		for k, line in LINES do lines[k] = figure:line(stars[line[1]].at, stars[line[2]].at, (every or 0) * math.max(line[1], line[2])) end
		figure:dim(light, 0, light)
		figure.holder.Parent = self.parent
		self.figures[i] = { figure = figure, stars = stars, lines = lines, size = size }
	end
end

-- They shine, and lower their heads and their swords.
function KingsNight:bow(light)
	for _, king in self.figures do
		king.figure:flare()
		king.figure:dim(light, 0.2, light)
		task.spawn(Effects.animate, SINKS, function(t)
			local share = TweenService:GetValue(t, Enum.EasingStyle.Cubic, Enum.EasingDirection.InOut)
			for k, star in KING do king.stars[k].at = bowed(star, share) * king.size end
			for k, line in LINES do king.lines[k].from, king.lines[k].to = king.stars[line[1]].at, king.stars[line[2]].at end
		end)
	end
end

return KingsNight
