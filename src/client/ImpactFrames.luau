--[[
Impact frames: for a blink, right as a blow lands, time stands still and the battle turns into a drawing. Everyone is a flat
shadow on a sheet of colour, and lines burst from the place that is hit.

From back to front, a frame is a sheet that hangs right in front of the camera, the shadows (Highlights shine through
everything) and the screen. Every frame is drawn anew, so the lines jump the way hand-drawn ones do.
]]
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Colors = require(ReplicatedStorage.Shared.Data.Colors)
local Images = require(ReplicatedStorage.Shared.Data.Images)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local Effects = require(script.Parent.Effects)
local ScreenFx = require(script.Parent.ScreenFx)
local UIKit = require(script.Parent.UIKit)

local ImpactFrames = {}

local BEAT = 0.07 -- seconds that a frame stays
local FAR, NEAR = 1.5, 1 -- how far the sheet and what hangs in front of it are from the camera, in studs
local OVER = 1.1 -- how much bigger than the screen it is
local TILTS = { { -4, 0.94 }, { 3, 0.86 }, { -2, 0.78 } } -- of the camera in each frame: degrees, and how much closer it is

local rgb, v2, WHITE = Color3.fromRGB, Vector2.new, Color3.new(1, 1, 1)
local NIGHT = rgb(10, 6, 26)

-- The colours of a frame: the paper and the broad strokes on it, lines, light and what is brightest in it, the shadows of
-- those it is about and of everyone else, and the edge around them.
local LOOKS = {
	Celeste = {
		dark = { paper = rgb(24, 10, 36), stroke = rgb(58, 20, 68), line = WHITE, light = rgb(255, 112, 184), core = WHITE, shadow = WHITE, others = rgb(120, 44, 112), edge = rgb(255, 112, 184) },
		bright = { paper = WHITE, stroke = rgb(255, 216, 233), line = rgb(30, 14, 44), light = rgb(255, 112, 180), core = WHITE, shadow = rgb(30, 14, 44), others = rgb(186, 84, 152), edge = rgb(255, 92, 168) },
		vivid = { paper = rgb(255, 126, 186), stroke = rgb(255, 160, 206), line = WHITE, light = WHITE, core = rgb(255, 126, 186), shadow = rgb(78, 16, 70), others = rgb(190, 66, 138), edge = WHITE },
	},
	Nocturne = {
		dark = { paper = rgb(16, 6, 28), stroke = rgb(54, 14, 66), line = rgb(255, 214, 246), light = rgb(232, 66, 172), core = WHITE, shadow = rgb(255, 214, 246), others = rgb(112, 32, 108), edge = rgb(232, 66, 172) },
		bright = { paper = rgb(246, 234, 255), stroke = rgb(224, 192, 250), line = rgb(40, 12, 62), light = rgb(222, 66, 172), core = WHITE, shadow = rgb(34, 10, 54), others = rgb(150, 90, 190), edge = rgb(222, 66, 172) },
		vivid = { paper = rgb(200, 58, 156), stroke = rgb(222, 94, 182), line = rgb(255, 226, 248), light = rgb(255, 226, 248), core = rgb(200, 58, 156), shadow = rgb(30, 8, 46), others = rgb(130, 26, 112), edge = rgb(255, 226, 248) },
	},
}

-- Whoever isn't in there has them in the two colours of their light.
local function looksOf(def)
	if not LOOKS[def.id] then
		local colors = Colors(def)
		local color, deep = colors.color, colors.deep
		local ink = deep:Lerp(NIGHT, 0.86)
		LOOKS[def.id] = {
			dark = { paper = ink, stroke = deep:Lerp(NIGHT, 0.55), line = WHITE, light = color, core = WHITE, shadow = WHITE, others = deep:Lerp(NIGHT, 0.2), edge = color },
			bright = { paper = WHITE, stroke = color:Lerp(WHITE, 0.7), line = ink, light = color, core = WHITE, shadow = ink, others = color:Lerp(deep, 0.5), edge = color },
			vivid = { paper = color:Lerp(deep, 0.3), stroke = color, line = WHITE, light = WHITE, core = color, shadow = deep:Lerp(NIGHT, 0.75), others = deep:Lerp(NIGHT, 0.15), edge = WHITE },
		}
	end
	return LOOKS[def.id]
end

-- The pictures that everything is drawn with, and the part of them that is used. A spike is one point of the star.
local PICTURES = {
	spike = { Images.star, v2(98, 17), v2(60, 77) },
	crystal = { Images.shard, v2(41, 2), v2(46, 122) },
	brush = { Images.band, v2(90, 18), v2(790, 218) },
	starlet = { Images.star, v2(14, 16), v2(228, 216) },
}

local random = Random.new()
local function between(low, high) return random:NextNumber(low, high) end

---- Drawing. Places and sizes are in heights of the screen, counted from its top left corner.

local sheet, paper -- hang in front of the camera
local back, front -- the layers that lines are drawn on, behind the shadows and in front of them: { gui, page, over, labels, used }
local wide = 1.78 -- how many heights wide the screen is

local function setUp()
	if sheet then return end
	sheet = Effects.makePart(CFrame.new(), Vector3.new(1, 1, 0.05))
	sheet.Name = "ImpactSheet"
	local gui = UIKit.new("SurfaceGui", { Enabled = false, LightInfluence = 0, Brightness = 1, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, sheet)
	paper = UIKit.frame(gui, { Name = "Paper", Size = UDim2.fromScale(1, 1), ZIndex = 0 })
	back = { gui = gui, page = gui, over = OVER, labels = {}, used = 0 }
	local root, screen = UIKit.screen("ImpactFrames", 11) -- right above the battle's interface, and below menus
	screen.ScreenInsets, screen.Enabled = Enum.ScreenInsets.None, false
	front = { gui = screen, page = root, over = 1, labels = {}, used = 0 }
end

local function put(layer, picture, place, width, height, degrees, color, clear)
	layer.used += 1
	local label = layer.labels[layer.used]
	if not label then
		label = UIKit.image(layer.page, { AnchorPoint = v2(0.5, 0.5), ScaleType = Enum.ScaleType.Stretch, ZIndex = layer.used })
		layer.labels[layer.used] = label
	end
	local over = layer.over
	label.Image, label.ImageRectOffset, label.ImageRectSize = table.unpack(PICTURES[picture])
	label.Position = UDim2.fromScale(0.5 + (place.X / wide - 0.5) / over, 0.5 + (place.Y - 0.5) / over)
	label.Size = UDim2.fromScale(width / wide / over, height / over)
	label.Rotation, label.ImageColor3, label.ImageTransparency = degrees, color, clear or 0
end

-- Something long and thin that points from one place to another.
local function draw(layer, picture, from, to, width, color, clear)
	local along = to - from
	put(layer, picture, (from + to) / 2, width, along.Magnitude, math.deg(math.atan2(along.X, -along.Y)), color, clear)
end

local function toward(degrees) return v2(math.cos(math.rad(degrees)), math.sin(math.rad(degrees))) end

-- Lines from the edges of the screen that end some way before a place.
local function focus(layer, at, color, count, gap, thick)
	for i = 1, count do
		local way = toward((i + between(-0.45, 0.45)) / count * 360)
		draw(layer, "spike", at + way * 2.4, at + way * gap * between(0.8, 1.7), (between(0.2, 1) ^ 2 + 0.05) * thick, color)
	end
end

-- A jagged star.
local function star(layer, at, color, count, long, thick)
	local first = between(0, 360)
	for i = 1, count do
		local way = toward(first + (i + between(-0.3, 0.3)) / count * 360)
		draw(layer, "spike", at - way * thick * 0.25, at + way * long * (i % 2 == 0 and between(0.4, 0.6) or between(0.7, 1)), thick, color)
	end
end

-- Splinters that fly away from a place.
local function splinters(layer, at, color, count, near, far)
	for _ = 1, count do
		local way, long = toward(between(0, 360)), between(0.03, 0.1)
		local from = at + way * between(near, far)
		draw(layer, "crystal", from, from + way * long, long * 0.36, color)
	end
end

-- Broad strokes of a brush behind everything, all in one direction.
local function strokes(color, degrees, count)
	local way = toward(degrees)
	local side = v2(-way.Y, way.X)
	for i = 1, count do
		local middle = v2(wide / 2, 0.5) + side * ((i - 0.5) / count - 0.5) * 1.6 + way * between(-0.5, 0.5)
		put(back, "brush", middle, between(1, 2), between(0.06, 0.26), degrees, color)
	end
end

-- Lines side by side, all in one direction. They come in from both ends of the screen.
local function streaks(layer, degrees, color, count, thick)
	local way = toward(degrees)
	local side = v2(-way.Y, way.X)
	for i = 1, count do
		local row = v2(wide / 2, 0.5) + side * ((i - 0.5) / count - 0.5 + between(-0.02, 0.02)) * 2
		local out = i % 3 == 0 and 1.5 or -1.5
		draw(layer, "spike", row + way * out, row + way * between(-0.7, 0.7), (between(0.1, 1) ^ 2 + 0.05) * thick, color)
	end
end

-- An arrow of light that has come from far away, with a brighter one inside it.
local function arrow(layer, tip, way, long, thick, look)
	local head = way * thick * 3.4
	draw(layer, "spike", tip - head * 0.3, tip - head * 0.3 - way * long, thick * 0.62, look.light)
	draw(layer, "crystal", tip - head, tip, thick * 1.3, look.light)
	draw(layer, "spike", tip - head * 0.65, tip - head * 0.65 - way * long, thick * 0.31, look.core)
	draw(layer, "crystal", tip - head * 0.75, tip - head * 0.25, thick * 0.65, look.core)
end

-- A tiny star that has come from far away, with a tail of light.
local function fallen(layer, tip, way, long, size, look)
	draw(layer, "spike", tip, tip - way * long, size * 0.8, look.light)
	draw(layer, "spike", tip, tip - way * long * 0.6, size * 0.36, look.core)
	local turn = between(-30, 30)
	put(layer, "starlet", tip, size * 1.9, size * 1.8, turn, look.light)
	put(layer, "starlet", tip, size * 1.05, size, turn, look.core)
end

-- The spark where a blow lands.
local function spark(at, look, size)
	star(front, at, look.light, 13, size, size * 0.26)
	star(front, at, look.core, 9, size * 0.52, size * 0.2)
end

---- Patterns: what is drawn around the place that is hit

local PATTERNS = {}

-- One shot goes right through the target. way: where it flies, on the screen. length: how far it has come.
function PATTERNS.pierce(at, look, way, length)
	local degrees = math.deg(math.atan2(way.Y, way.X))
	strokes(look.stroke, degrees, 5)
	streaks(back, degrees, look.line, 40, 0.07)
	for _ = 1, 12 do -- bursts out on the far side
		draw(back, "spike", at, at + toward(degrees + between(-42, 42)) * between(0.5, 1.2), between(0.05, 0.16), look.light)
	end
	spark(at, look, 0.27)
	arrow(front, at + way * 0.42, way, length + 0.42, 0.075, look)
	splinters(front, at + way * 0.3, look.line, 12, 0.1, 0.5)
end

-- Many shots fall on everyone. marks: where the units are that are hit.
function PATTERNS.rain(at, look, way, _, marks)
	local degrees = math.deg(math.atan2(way.Y, way.X))
	strokes(look.stroke, degrees, 6)
	streaks(back, degrees, look.line, 44, 0.045)
	for _ = 1, 7 do
		local lean = toward(degrees + between(-5, 5))
		arrow(back, v2(between(0, wide), between(0.3, 0.9)), lean, 1.8, between(0.03, 0.05), look)
	end
	star(back, at, look.light, 26, 0.95, 0.13)
	for _, mark in marks do
		local lean, tip = toward(degrees + between(-4, 4)), mark + v2(between(-0.03, 0.03), between(-0.03, 0.03))
		arrow(front, tip + v2(between(0.06, 0.12) * (random:NextInteger(0, 1) * 2 - 1), between(-0.16, 0.1)), toward(degrees + between(-6, 6)), 2.2, 0.036, look)
		spark(tip, look, 0.17)
		arrow(front, tip + lean * 0.06, lean, 2.2, 0.06, look)
		splinters(front, mark, look.line, 5, 0.1, 0.35)
	end
end

-- Tiny stars fall on everyone, and jump off again. marks: where the units are that are hit.
function PATTERNS.stars(at, look, way, _, marks)
	local degrees = math.deg(math.atan2(way.Y, way.X))
	strokes(look.stroke, degrees, 6)
	streaks(back, degrees, look.line, 40, 0.04)
	for _ = 1, 9 do fallen(back, v2(between(0, wide), between(0.15, 0.95)), toward(degrees + between(-5, 5)), between(0.7, 1.4), between(0.05, 0.1), look) end
	star(back, at, look.light, 26, 0.95, 0.12)
	for _, mark in marks do
		local tip = mark + v2(between(-0.03, 0.03), between(-0.03, 0.03))
		spark(tip, look, 0.17)
		for _ = 1, 3 do fallen(front, mark + v2(between(-0.13, 0.13), between(-0.17, 0.13)), toward(degrees + between(-6, 6)), between(0.8, 1.6), between(0.05, 0.085), look) end
	end
	for _ = 1, 16 do
		local size = between(0.02, 0.055)
		put(front, "starlet", at + toward(between(0, 360)) * between(0.2, 0.8), size, size, between(0, 72), look.line)
	end
end

-- One shot breaks something huge into pieces.
function PATTERNS.shatter(at, look, way, length)
	strokes(look.stroke, between(20, 50), 5)
	focus(back, at, look.line, 34, 0.75, 0.2)
	for _ = 1, 20 do
		draw(back, "spike", at, at + toward(between(0, 360)) * between(0.35, 1), between(0.05, 0.22), look.light)
	end
	splinters(front, at, look.line, 26, 0.2, 0.85)
	spark(at, look, 0.24)
	arrow(front, at + way * 0.07, way, length, 0.06, look)
end

-- A blade goes through everyone, once more in every frame. way: where the first cut goes, on the screen.
local CUTS = { 0, 74, -58 } -- degrees
function PATTERNS.cut(at, look, way, _, marks, step)
	local degrees = math.deg(math.atan2(way.Y, way.X))
	strokes(look.stroke, degrees, 6)
	streaks(back, degrees, look.line, 34, 0.05)
	star(back, at, look.light, 18, 0.8, 0.12)
	for i = 1, step do
		local new = i == step and 1 or 0.6
		for side = -1, 1, 2 do
			local lean = toward(degrees + CUTS[i]) * side
			draw(front, "spike", at, at + lean * 1.9, 0.17 * new, look.light)
			draw(front, "spike", at, at + lean * 1.6, 0.08 * new, look.core)
		end
	end
	for _, mark in marks do splinters(front, mark, look.line, 6, 0.08, 0.4) end
	splinters(front, at, look.light, 12, 0.2, 0.8)
end

-- A jagged bolt of lightning from one place to another.
local function jag(layer, from, to, thick, look)
	local steps, last = 6, from
	local side = v2(from.Y - to.Y, to.X - from.X) * 0.13
	for i = 1, steps do
		local point = i == steps and to or from:Lerp(to, i / steps) + side * (i % 2 == 0 and between(0.3, 1) or between(-1, -0.3))
		local over = (point - last) * 0.12 -- so that there is no gap in the corners
		draw(layer, "crystal", last - over, point + over, thick, look.light)
		draw(layer, "crystal", last, point, thick * 0.45, look.core)
		last = point
	end
end

-- Lightning strikes everyone. marks: where the units are that are hit.
function PATTERNS.bolts(at, look, _, _, marks)
	strokes(look.stroke, between(76, 104), 6)
	focus(back, at, look.line, 30, 0.7, 0.16)
	for _ = 1, 4 do jag(back, v2(between(0, wide), -0.1), v2(between(0, wide), between(0.5, 1.1)), 0.05, look) end
	star(back, at, look.light, 20, 0.85, 0.13)
	for _, mark in marks do
		jag(front, v2(mark.X + between(-0.4, 0.4), -0.15), mark, 0.11, look)
		spark(mark, look, 0.2)
		for _ = 1, 3 do jag(front, mark, mark + toward(between(0, 360)) * between(0.2, 0.36), 0.035, look) end
		splinters(front, mark, look.line, 5, 0.1, 0.4)
	end
end

-- Fireworks go off over everyone. marks: where the units are that are hit.
local function bloom(layer, at, size, look)
	local count, first = 15, between(0, 360)
	for i = 1, count do
		local way, long = toward(first + (i + between(-0.3, 0.3)) / count * 360), size * between(0.62, 1.05)
		draw(layer, "spike", at, at + way * long, size * 0.13, i % 2 == 0 and look.light or look.line)
		put(layer, "starlet", at + way * (long + size * 0.1), size * 0.2, size * 0.19, between(0, 72), i % 2 == 0 and look.light or look.line)
	end
end
function PATTERNS.blooms(at, look, _, _, marks)
	strokes(look.stroke, between(-20, 20), 6)
	focus(back, at, look.line, 26, 0.9, 0.14)
	for _ = 1, 5 do bloom(back, v2(between(0.05, 0.95) * wide, between(0.05, 0.5)), between(0.12, 0.26), look) end
	star(back, at, look.light, 22, 0.8, 0.12)
	for _, mark in marks do
		bloom(front, mark, between(0.24, 0.32), look)
		splinters(front, mark, look.line, 4, 0.15, 0.4)
	end
end

-- Two weights come down from both sides.
function PATTERNS.close(at, look)
	strokes(look.stroke, between(-8, 8), 6)
	for side = -1, 1, 2 do
		for i = 1, 16 do
			local way = toward((i / 16 - 0.5) * 110) * v2(side, 1)
			draw(back, "spike", at + way * 2.6, at + way * between(0.3, 0.6), (between(0.2, 1) ^ 2 + 0.05) * 0.24, look.line)
		end
	end
	star(back, at, look.light, 20, 0.8, 0.13)
	spark(at, look, 0.26)
	splinters(front, at, look.line, 14, 0.15, 0.6)
end

-- Everything rushes into one place.
function PATTERNS.gather(at, look)
	strokes(look.stroke, between(-20, 20), 5)
	focus(back, at, look.line, 46, 0.2, 0.1)
	for _ = 1, 26 do
		local way = toward(between(0, 360))
		local far = between(0.14, 0.8)
		draw(front, "crystal", at + way * far, at + way * far * 0.72, far * 0.07, look.light)
	end
	star(front, at, look.light, 8, 0.12, 0.035)
	star(front, at, look.core, 8, 0.07, 0.03)
end

-- Something huge falls straight into the ground, which breaks open to both sides.
function PATTERNS.drop(at, look)
	strokes(look.stroke, between(84, 96), 6)
	streaks(back, 90, look.line, 44, 0.055)
	star(back, at, look.light, 20, 0.75, 0.12)
	for side = -1, 1, 2 do
		for _ = 1, 10 do draw(back, "spike", at, at + toward(between(-20, 9)) * v2(side, 1) * between(0.5, 1.6), between(0.05, 0.17), look.light) end
	end
	star(front, at, look.light, 13, 0.28, 0.07)
	star(front, at, look.core, 9, 0.15, 0.05)
	for _ = 1, 30 do -- pieces of the ground
		local way, long = toward(between(-165, -15)), between(0.03, 0.11)
		local from = at + way * between(0.12, 0.85)
		draw(front, "crystal", from, from + way * long, long * 0.4, look.line)
	end
end

-- Light streams out from behind something huge.
function PATTERNS.rays(at, look)
	strokes(look.stroke, between(-12, 12), 6)
	for i = 1, 60 do -- uneven on purpose, a few broad rays among many thin ones
		local broad = i % 5 == 0
		draw(back, "spike", at, at + toward(between(0, 360)) * between(0.5, 2), broad and between(0.12, 0.3) or between(0.02, 0.07), broad and look.light or look.line)
	end
	splinters(back, at, look.line, 24, 0.3, 1)
end

-- A comet falls on everyone. It comes closer from frame to frame, and hits in the third. way: where it falls, on the screen.
function PATTERNS.comet(at, look, way, _, _, step)
	local degrees = math.deg(math.atan2(way.Y, way.X))
	local head = at - way * (3 - step) * 0.24
	strokes(look.stroke, degrees, 5)
	focus(back, head, look.line, 36, 0.6, 0.2)
	for i = 1, 18 do -- its tail
		draw(back, "spike", head, head - toward(degrees + between(-14, 14)) * between(0.8, 2.4), between(0.1, 0.3), i % 3 == 0 and look.line or look.light)
	end
	star(back, head, look.light, 22, 0.3 + step * 0.22, 0.13)
	star(front, head, look.light, 15, 0.2 + step * 0.06, 0.09)
	star(front, head, look.core, 12, 0.12 + step * 0.05, 0.06)
	splinters(front, head, look.line, 10 + step * 6, 0.25, 0.9)
end

---- Shadows and time

-- Turns something into a flat shadow, in the colour that a look has under a name. Its own outline takes a break as long as
-- that lasts. What is only outlined in light, like the giant's many arms, stays see-through.
local function addShadow(shadows, thing, color, line)
	local shape = UIKit.new("Highlight", { Adornee = thing, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, FillTransparency = 1, OutlineTransparency = 1 }, sheet)
	table.insert(shadows, { shape = shape, line = line, color = color, ghost = line and line.FillTransparency < 0.9 })
	if line then line.Enabled = false end
end

-- Windows of stained glass have no shadow, they would only be discs. Instead small copies hang in front of the sheet, cut out of
-- paper: the frames in the colour of the lines, and the panes in that of the light. It is dark in the hole behind a head: lines
-- that run together there would make it shine.
local HOLE = 0.58 -- how wide that is, compared with the light in the middle of the window
local function addGlass(copies, window)
	local first = #copies
	window:copy(workspace.CurrentCamera.CFrame, NEAR, sheet, copies)
	for i = #copies, first + 1, -1 do
		local copy = copies[i]
		local skin = copy:FindFirstChildOfClass("SurfaceAppearance")
		if skin then
			skin:Destroy()
			copy.Material = Enum.Material.Neon
		elseif window.model:FindFirstChild("RoseStar") then -- a star hangs before the light in the middle
			copy:Destroy()
			table.remove(copies, i)
		else
			local wide = copy.Size.Y * HOLE
			copy:ClearAllChildren()
			copy.Name, copy.Shape, copy.Material, copy.Transparency = "Hole", Enum.PartType.Cylinder, Enum.Material.Neon, 0
			copy.Size, copy.CFrame = Vector3.new(0.001, wide, wide), copy.CFrame * CFrame.Angles(0, math.pi / 2, 0)
		end
	end
end
local PANES = { RosePane = "light", RoseLeaf = "stroke", RoseStar = "light" }

-- Where a place in the world is on the screen, and whether it lies in front of the camera.
local function project(place)
	local camera = workspace.CurrentCamera
	local spot = camera.CFrame:PointToObjectSpace(place)
	local reach = math.max(-spot.Z, 0.5) * math.tan(math.rad(camera.FieldOfView / 2)) * 2
	return v2(wide / 2 + spot.X / reach, 0.5 - spot.Y / reach), spot.Z < -0.5
end

-- Hangs the sheet in front of the camera. It is solid, or outlines and light from behind it would shine through.
local function hang(color)
	local camera = workspace.CurrentCamera
	local height = 2 * FAR * math.tan(math.rad(camera.FieldOfView / 2)) * OVER
	sheet.Size = Vector3.new(height * wide, height, 0.05)
	sheet.CFrame = camera.CFrame * CFrame.new(0, 0, -FAR) * CFrame.Angles(0, math.pi, 0)
	sheet.Transparency, sheet.Color, paper.BackgroundColor3 = 0, color, color
end

-- Shows impact frames and waits until they are over. at is the place in the world that is hit. options:
-- pattern: what is drawn, see above
-- looks: which frames, three at most. { "dark", "vivid", "bright" } if left out. Keep them getting brighter: that is one single
--   flash, and more than three within a second can make people ill
-- struck: the units that flinch from the blow
-- from: where the blow came from
-- things: what else has a shadow, and its colour. { [part or model] = "light" }
-- lines: places in the world that are joined by a broad line, as pairs
-- window: one of stained glass that is seen behind everyone
-- view: where the camera is meanwhile, { from, at, fov }, if not where it was
function ImpactFrames.play(stage, at, options)
	stage.drawn = true
	Audio.play("film.flash")
	if not ScreenFx.mayFlicker() then
		ScreenFx.flash(stage.color, 0.35, 0.4)
		return
	end
	setUp()
	local scene, looks, struck = stage.scene, looksOf(stage.unit.def), options.struck or {}
	local size = workspace.CurrentCamera.ViewportSize
	wide = size.X / size.Y
	back.gui.CanvasSize = v2(720 * OVER * wide, 720 * OVER)

	local shadows, glass, lights, hidden = {}, {}, {}, {}
	local ok, message = xpcall(function()
		stage.screen.Enabled = false
		CameraRig.hold(0, 1, options.view)
		scene:freeze(struck)
		for _, unit in scene.units do
			if unit.hidden then continue end
			-- A giant is so large that whoever is hit would melt into her
			local color = (unit == stage.unit and not unit.actor.halo or table.find(struck, unit)) and "shadow" or "others"
			local seen
			for _, line in unit.actor.model:GetDescendants() do
				if line:IsA("Highlight") and line.Enabled then
					addShadow(shadows, line.Adornee or line.Parent, color, line)
					seen = true
				end
			end
			if seen and unit.actor.halo then
				addGlass(glass, unit.actor.halo)
				hidden[unit.actor.lantern] = unit.actor.lantern.LocalTransparencyModifier -- it would only be a blot on her robe
			end
		end
		for part in hidden do part.LocalTransparencyModifier = 1 end
		if options.window then addGlass(glass, options.window) end
		for thing, color in options.things or {} do addShadow(shadows, thing, color, thing:FindFirstChildOfClass("Highlight")) end
		for _, light in Lighting:GetChildren() do -- blooming and tinted colours would spoil the drawing
			if light:IsA("PostEffect") and light.Enabled then
				table.insert(lights, light)
				light.Enabled = false
			end
		end

		for step, name in options.looks or { "dark", "vivid", "bright" } do
			local look = looks[name]
			CameraRig.hold(TILTS[step][1], TILTS[step][2], options.view)
			hang(look.paper)
			for _, copy in glass do copy.Color = look[copy.Name == "Hole" and (name == "dark" and "paper" or "shadow") or PANES[copy.Name] or "line"] end
			back.used, front.used = 0, 0
			local spot, way, length, marks = project(at), nil, 3, {}
			if options.from then
				way = (spot - project(at + (options.from - at).Unit * 2)).Unit
				local start, seen = project(options.from)
				if seen then length = (spot - start).Magnitude end
			end
			for i, unit in struck do marks[i] = project(scene:chest(unit)) end
			PATTERNS[options.pattern](spot, look, way, length, marks, step)
			for _, pair in options.lines or {} do
				local from, to = project(pair[1]), project(pair[2])
				local over = (to - from) * 0.1 -- so that there is no gap in the corners
				draw(front, "crystal", from - over, to + over, 0.036, look.light)
				draw(front, "crystal", from, to, 0.016, look.core)
			end
			for _, layer in { back, front } do
				for i = layer.used + 1, #layer.labels do layer.labels[i].ImageTransparency = 1 end -- with Visible, Roblox shows them for one more frame
				layer.gui.Enabled = true
			end
			local passed = task.wait() -- Roblox shows a change of a Highlight one frame before that of anything else
			for _, info in shadows do
				info.shape.FillColor, info.shape.OutlineColor = look[info.color], look.edge
				info.shape.FillTransparency, info.shape.OutlineTransparency = info.ghost and 0.45 or 0, 0
			end
			task.wait(BEAT - passed)
		end
	end, debug.traceback)

	-- Whatever happened, the world comes back
	back.gui.Enabled, front.gui.Enabled, sheet.Transparency = false, false, 1

	task.spawn(function()
		task.wait() -- or the sheet would be there for one more frame, without its shadows
		for _, info in shadows do info.shape.FillTransparency, info.shape.OutlineTransparency, info.shape.Enabled = 1, 1, false end
		task.wait(0.07) -- in one go, and Roblox would show the shadows for two more frames
		for _, info in shadows do
			info.shape:Destroy()
			if info.line then info.line.Enabled = true end
		end
	end)
	for _, copy in glass do copy:Destroy() end
	for part, before in hidden do part.LocalTransparencyModifier = before end
	for _, light in lights do light.Enabled = true end
	stage.screen.Enabled = true
	scene:freeze(nil)
	CameraRig.hold()
	if not ok then warn("Impact frame error: " .. message) end
end

return ImpactFrames
