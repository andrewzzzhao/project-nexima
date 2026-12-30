-- What hangs behind the face of a hero when their film begins: a moving picture of their element instead of the island. It is
-- there until the camera cuts away.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Effects = require(script.Parent.Effects)
local Strokes = require(script.Parent.Strokes)
local UIKit = require(script.Parent.UIKit)

local Backdrop = {}

local v2, v3, turned, rad = Vector2.new, Vector3.new, CFrame.Angles, math.rad
local WHITE, NIGHT = Color3.new(1, 1, 1), Color3.fromRGB(12, 7, 34)
local WIDE, TALL = 48, 27 -- of the wall, in studs
local FAR = 9 -- how far it is behind the face
local LEAN = -21 -- degrees: which way the strokes of the brush go

-- { how high (0 is the upper edge), how thick (both as a share of the wall), which colour (0 dark, 1 the light one), how clear, how
-- far it runs }
local STROKES = {
	{ 0.10, 0.30, 0.15, 0.35, 0.5 }, { 0.86, 0.34, 0.1, 0.3, -0.35 }, { 0.36, 0.15, 0.65, 0.5, 0.8 },
	{ 0.60, 0.22, 0.4, 0.45, -0.6 }, { 0.24, 0.05, 1, 0.35, 1.3 }, { 0.72, 0.045, 1, 0.3, 1.1 }, { 0.50, 0.03, 1, 0.2, 1.6 },
}

-- The dark and the middle colour of the picture. Gold gets a night behind it: it would look like mustard on its own shades.
local GOLDEN = { Color3.fromRGB(34, 22, 92), Color3.fromRGB(150, 72, 132) }

-- What moves in front of the wall. at(x, y, z) is a place in it: to the right in the picture, up, and towards the camera, in studs
-- from its middle. live(seconds, step) calls step(time) in every frame.
local SCENES = {}

-- One of the shapes, for as long as the picture is there
local function shape(name, skin, color, seconds)
	local draw, part = Strokes.new(name, skin, color, seconds)
	Effects.untilCut(part.Parent)
	return draw
end

-- Dust that drifts through the picture
local function dust(at, kind, color, scale, rate, rise)
	local place = Effects.makePart(CFrame.new(at(0, -4, 3)), v3(16, 9, 5), 3)
	local sparks = Effects.emitter(kind, color, scale)
	sparks.Speed, sparks.Drag, sparks.Acceleration = NumberRange.new(0.5, 3), 0.5, v3(0, rise, 0)
	sparks.Lifetime, sparks.Rate, sparks.Enabled = NumberRange.new(0.6, 1.1), rate, true
	sparks.Parent = place
	sparks:Emit(math.floor(rate * 0.6))
	Effects.untilCut(place)
end

function SCENES.Fire(at, color, live, seconds, room)
	for i, wall in { { 0, 7.2, 9.5, 0.5 }, { 1.6, 7, 6.4, -0.8 } } do -- how near, how far around, how high, how it turns
		local flames = shape("Wave", "Blaze", color, seconds)
		live(function(time)
			local high = wall[3] * (1 + 0.08 * math.sin(time * 9 + i * 2)) * math.min(1, 0.55 + time * 2)
			flames(CFrame.new(at(0, -7.2, wall[1] - room)) * turned(0, wall[4] * time + i * 2, 0), v3(wall[2], high, wall[2]), 0.05, 0.75 + 0.35 * (i - 1))
		end)
	end
	local hearth = Effects.makePart(at.turn + at(0, -6.4, 2.2), v3(22, 0.5, 1), 3)
	for _, picture in { Images.flames, Images.flames2 } do
		local fire = Effects.emitter("flame", color, 1.7)
		fire.Texture, fire.EmissionDirection, fire.SpreadAngle = picture, Enum.NormalId.Top, v2(10, 4)
		fire.Speed, fire.Acceleration, fire.Rate, fire.Enabled = NumberRange.new(4, 9), v3(0, 10, 0), 16, true
		fire.Parent = hearth
		if picture == Images.flames then Effects.blaze(fire, color, 1.7, 9) else fire:Emit(9) end
	end
	Effects.untilCut(hearth)
	dust(at, "sparkle", color, 0.32, 46, 16)
end

function SCENES.Ice(at, color, live, seconds)
	for i, flake in { { -7.6, 2.6, 1.5, 3.4, 0.35 }, { 7.4, -0.4, 2, 2.3, -0.5 }, { 3.4, 4.6, 0.8, 1.5, 0.8 }, { -2.6, -2.4, 3.4, 1.2, -0.9 }, { -11.5, -2.4, 1, 1.9, 0.6 } } do
		local crystal = shape("Flake", "Gem", color:Lerp(WHITE, 0.35), seconds)
		live(function(time)
			local spot = at(flake[1] + 0.6 * time, flake[2] - 0.5 * time, flake[3])
			crystal(CFrame.lookAt(spot, spot - at.back) * turned(0.25 * math.sin(time * 2 + i), 0.3 * math.sin(time * 1.4 + i * 2), flake[5] * (time + 1)), flake[4] * math.min(1, 0.6 + time * 3), 0, 0.75)
		end)
	end
	dust(at, "sparkle", color:Lerp(WHITE, 0.5), 0.3, 40, -5)
end

function SCENES.Lightning(at, color, live, seconds)
	for i, bolt in { { 0.04, -8, -5.2 }, { 0.22, 8.5, 6 }, { 0.46, -4.6, -9 }, { 0.62, 5.8, 9.4 } } do
		task.delay(bolt[1], function() Effects.lightning(at(bolt[2], 9, 1), at(bolt[3], -8, 1.4), color, 0.2 + 0.06 * (i % 2)) end)
	end
	dust(at, "sparkle", color, 0.36, 40, 9)
end

function SCENES.Light(at, color, live, seconds)
	for i, star in { { -8, 3.2, 1.2, 1.9 }, { 7.2, 3.8, 0.8, 1.2 }, { -4.2, -2.2, 2.4, 0.8 }, { 8.6, -1.6, 2, 1.5 }, { 2.8, 5.4, 0.6, 0.7 }, { -11.6, -1, 0.8, 1.1 } } do
		local gem = shape("Star", "Gem", color, seconds)
		live(function(time)
			local spot = at(star[1], star[2] + 0.9 * time, star[3])
			gem(CFrame.lookAt(spot, spot - at.back) * turned(0, time * (i % 2 == 0 and 2.6 or -2.2) + i, 0.12 * math.sin(time * 3 + i)), star[4] * math.min(1, 0.5 + time * 3), 0, 0.9)
		end)
	end
	dust(at, "sparkle", color, 0.36, 44, 7)
end

function SCENES.Void(at, color, live, seconds)
	for i, band in { { 15, 20, 20, 0.7 }, { 9, 27, -24, -1.1 } } do -- how wide, how it leans backwards and to the side, how it turns
		local dustBand = shape("Orbit", "Orbit", color, seconds)
		live(function(time)
			dustBand(CFrame.new(at(1.2, 0.4, 0.5)) * at.turn * turned(0, 0, rad(band[3])) * turned(rad(band[2]), 0, 0) * turned(0, band[4] * time + i, 0), band[1] * math.min(1, 0.8 + time), 0.3, 0.3)
		end)
	end
	dust(at, "sparkle", color:Lerp(WHITE, 0.3), 0.34, 40, 4)
end

-- Night falls over the picture from its top down: the wall gets dark, and the strokes of the brush change their colours.
local NIGHTFALL, LATEST = 0.4, 0.42 -- seconds that it takes in one place, and how much later it is at the bottom
local function darken(fill, strokes, night)
	local top, low = night.deep:Lerp(NIGHT, 0.88), night.deep:Lerp(NIGHT, 0.35)
	local cover = UIKit.new("Frame", { Size = UDim2.fromScale(1, 1.5), Position = UDim2.fromScale(0, -1.5), BorderSizePixel = 0, BackgroundColor3 = WHITE, ZIndex = 1 }, fill)
	UIKit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(top, low), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.68, 0), NumberSequenceKeypoint.new(1, 1) }) }, cover)
	UIKit.tween(cover, NIGHTFALL + LATEST, { Position = UDim2.fromScale(0, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	for stroke, info in strokes do
		local dark, light = low:Lerp(top, 0.4), night.color
		local between = dark:Lerp(light, 0.45)
		local color = if info[3] < 0.5 then dark:Lerp(between, info[3] * 2) else between:Lerp(light, info[3] * 2 - 1)
		task.delay(math.clamp(info[1], 0, 1) * LATEST, UIKit.tween, stroke, NIGHTFALL, { ImageColor3 = color })
	end
end

-- face: the head of the hero, eye: where the camera begins. night: the colours of a dusk that falls over the picture. room: how
-- many studs further back flames burn. They stand in a circle that comes as near as half a stud to the back of the head.
function Backdrop.hang(stage, face, eye, seconds, night, room)
	seconds += 0.4
	local way = ((face - eye) * v3(1, 0, 1)).Unit
	local place = CFrame.lookAlong(face + way * FAR, -way)
	local at = setmetatable({ back = way, turn = place.Rotation }, { __call = function(_, x, y, z) return place * v3(-x, y, -z) end })
	local color, gold = stage.color, stage.element == "Light"
	local ground = if gold then GOLDEN[1] else stage.deep:Lerp(NIGHT, 0.2)
	local dark = ground:Lerp(NIGHT, 0.25)
	local between = if gold then GOLDEN[2] else dark:Lerp(color, 0.5)
	local wall, fill = Effects.wall(place, WIDE, TALL, ground:Lerp(NIGHT, 0.85), ground, true)
	fill.Parent.ClipsDescendants = true
	Effects.untilCut(wall)
	local strokes = {}
	for i, info in STROKES do
		local stroke = UIKit.image(fill, {
			Image = Images.band, ImageRectOffset = v2(90, 18), ImageRectSize = v2(790, 218), ScaleType = Enum.ScaleType.Stretch, ZIndex = 1 + i,
			ImageColor3 = if info[3] < 0.5 then dark:Lerp(between, info[3] * 2) else between:Lerp(color, info[3] * 2 - 1), ImageTransparency = info[4],
			AnchorPoint = v2(0.5, 0.5), Position = UDim2.fromScale(0.5 - info[5] * 0.45, info[1] + info[5] * 0.45 * 0.68), Size = UDim2.fromScale(1.25, info[2]), Rotation = LEAN,
		})
		UIKit.tween(stroke, seconds, { Position = UDim2.fromScale(0.5 + info[5] * 0.2, info[1] - info[5] * 0.2 * 0.68) }, Enum.EasingStyle.Quint)
		strokes[stroke] = info
	end
	if night then task.delay(0.14, darken, fill, strokes, night) end
	local function live(step) task.spawn(Effects.animate, seconds, function(t) step(t * seconds) end) end
	SCENES[stage.element](at, color, live, seconds, room or 0)
end

return Backdrop
