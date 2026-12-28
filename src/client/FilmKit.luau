--[[
What the big scenes in battle are made of: ultimates and transformations.

stage = { scene, unit, main, targets, foes, allies, name, color, deep, land, ... } (see BattleController)
land() shows the numbers and must be called exactly once, when the move connects.
]]
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local Effects = require(script.Parent.Effects)
local ImpactFrames = require(script.Parent.ImpactFrames)
local ScreenFx = require(script.Parent.ScreenFx)
local UIKit = require(script.Parent.UIKit)
local World = require(script.Parent.World)

local FilmKit = {}

local up, v3 = Vector3.yAxis, Vector3.new
local WHITE = Color3.new(1, 1, 1)
local random = Random.new()

---- Places

-- A point relative to where the hero stands: x to their right, y up, z behind them.
function FilmKit.near(stage, x, y, z) return stage.unit.home * v3(x, y, z) end

function FilmKit.middle(units)
	local sum = Vector3.zero
	for _, unit in units do sum += unit.ground end
	return sum / #units
end

function FilmKit.scatter(position, spread)
	return position + v3(random:NextNumber(-spread, spread), 0, random:NextNumber(-spread, spread))
end

-- Call it before the camera cuts to somebody who was put somewhere else or took a new pose: the joints of a body follow later
-- than the camera.
function FilmKit.settle()
	task.wait()
	task.wait()
end

---- Moments

function FilmKit.shake(amount) CameraRig.shake = math.max(CameraRig.shake, amount) end

-- The moment everything hits: an impact frame, a flash, waves, light and the numbers. frames: what ImpactFrames.play
-- should show, for heroes who have drawn ones.
function FilmKit.impact(stage, position, size, frames)
	if frames then
		ImpactFrames.play(stage, position + up * 4, frames)
	else
		ScreenFx.impact()
		task.wait(0.1)
	end
	ScreenFx.flash(stage.color:Lerp(WHITE, 0.8), 0.16, 0.4) -- longer, and it would lie over the picture like a veil
	Effects.shockwave(position + up * 0.25, WHITE, size * 2.2, 0.55)
	Effects.shockwave(position + up * 0.35, stage.color, size * 3, 0.8)
	Effects.light(position + up * 5, stage.color, 4, size * 2.5, 0.8)
	Audio.play("boom", 1)
	FilmKit.shake(2)
	stage.land()
end

---- Dusk and night

-- The sky of a film is a ring of walls around the scene.
local SIDES, FAR = 12, 300 -- the number of walls, and how far away they are
local WIDE = 2 * FAR * math.tan(math.pi / SIDES) -- one wall
local LOW, HIGH = -FAR, FAR * 2.7 -- where they end
local TALL = HIGH - LOW

-- The colours of a wall, and how clear it is, from the top down. rows: a height, how much of the lower colour the walls have
-- there, and how much they hide what is behind them.
local function shades(rows, top, bottom)
	local colors, covers = {}, {}
	for i, row in rows do
		local down = (HIGH - row[1]) / TALL
		colors[i] = ColorSequenceKeypoint.new(down, top:Lerp(bottom, row[2]))
		covers[i] = NumberSequenceKeypoint.new(down, 1 - row[3])
	end
	return ColorSequence.new(colors), NumberSequence.new(covers)
end

-- Calls each(place, number) for every wall. Its place is its middle and looks inwards.
local function surround(center, each)
	local middle = center + up * (HIGH + LOW) / 2
	for i = 0, SIDES - 1 do
		local out = CFrame.Angles(0, -2 * math.pi * i / SIDES, 0).LookVector
		each(CFrame.lookAt(middle + out * FAR, middle), i)
	end
end

-- Sunbeams, mist and the haze in the air are as bright as the day.
local haze
local function setDay(stage, on)
	local air = Lighting.Atmosphere
	haze = haze or air.Density
	air.Density = on and haze or 0
	for _, item in stage.scene.folder.Arena.Daylight:GetDescendants() do
		if item:IsA("Beam") or item:IsA("SurfaceGui") then item.Enabled = on end
	end
end

local DUSK = {
	{ HIGH, 0, 0.9 }, { FAR * 1.2, 0, 0.85 }, { FAR * 0.55, 0.05, 0.62 }, { FAR * 0.25, 0.5, 0.5 },
	{ FAR * 0.08, 1, 0.62 }, { FAR * -0.1, 1, 0.62 }, { FAR * -0.4, 0.8, 0.35 }, { LOW, 0.8, 0 },
}
local EVENING = Color3.fromRGB(14, 10, 42)

-- Lets the curtains of the dusk come (from 0 to 1) or go (from 1 to 0).
local function draw(curtains, from, to, seconds)
	task.spawn(Effects.animate, seconds, function(t)
		local there = from + (to - from) * t
		for beam, clear in curtains do
			local points = {}
			for i, point in clear.Keypoints do points[i] = NumberSequenceKeypoint.new(point.Time, 1 - (1 - point.Value) * there) end
			beam.Transparency = NumberSequence.new(points)
		end
	end)
end

-- Dusk falls for an ultimate: the horizon glows in the hero's colour, the sky above gets dark, and its planets and stars
-- shine through. Unlike a filter over the whole picture, this leaves the effects as bright as they are. Its walls are beams:
-- pictures on parts would be missing for one frame after every cut to where nobody has looked before.
function FilmKit.dusk(stage)
	World.dusk(true, 0.3)
	setDay(stage, false)
	ScreenFx.mood({ TintColor = WHITE:Lerp(stage.color, 0.08), Brightness = 0, Contrast = 0.05, Saturation = 0.12 }, 0.3)
	stage.dusk, stage.curtains = UIKit.new("Folder", { Name = "Dusk" }, stage.scene.folder), {}
	local center, top = stage.scene.CENTER, EVENING:Lerp(stage.deep, 0.12)
	local function curtain(place, width, height, colors, clear)
		local part = Effects.makePart(place, Vector3.one)
		local ends = {}
		for i, y in { height / 2, height / -2 } do -- it is as wide as they look up, and runs down from one to the other
			ends[i] = UIKit.new("Attachment", { CFrame = CFrame.fromMatrix(up * y, -up, Vector3.xAxis) }, part)
		end
		local beam = UIKit.new("Beam", {
			Attachment0 = ends[1], Attachment1 = ends[2], Width0 = width, Width1 = width, Segments = 60, FaceCamera = false,
			Color = colors, Transparency = NumberSequence.new(1), LightInfluence = 0, LightEmission = 0,
		}, part)
		stage.curtains[beam] = clear
		part.Parent = stage.dusk
	end
	local colors, clear = shades(DUSK, top, stage.deep:Lerp(stage.color, 0.5))
	surround(center, function(place) curtain(place, WIDE, TALL, colors, clear) end)
	curtain(CFrame.lookAt(center + up * HIGH, center, Vector3.zAxis), FAR * 2.1, FAR * 2.1, ColorSequence.new(top), NumberSequence.new(1 - DUSK[1][3]))
	draw(stage.curtains, 0, 1, 0.3)
end

-- The night has stars. Their picture runs along the walls like one long panorama, twice around, and where it starts again its
-- old end fades out over the new start. Above and below, they fade into plain colour, so there is no edge anywhere.
local PICTURE, OVERLAP = Vector2.new(1024, 576), 124 -- in pixels
local SHARE = (PICTURE.X - OVERLAP) * 2 / SIDES -- how many pixels of the picture's width go on one wall
local STARS_LOW = -FAR * 0.5
local STARS_HIGH = STARS_LOW + PICTURE.Y * WIDE / SHARE
local SKY = {
	{ HIGH, 0, 1 }, { STARS_HIGH, 0, 1 }, { FAR * 1.1, 0, 0.5 }, { FAR * 0.7, 0.1, 0.1 }, { FAR * 0.17, 0.6, 0.25 },
	{ FAR * -0.12, 1, 0.55 }, { FAR * -0.37, 1, 0.92 }, { STARS_LOW, 1, 1 }, { LOW, 1, 1 },
}

-- Two lamps for a hero: a soft one beside the face, and one in their colour from behind that draws a bright edge.
-- { place, seen from the hero, how white it is, brightness, range }. They can't be stronger: middling graphics light a figure
-- from all sides at once, and white clothes would lose all their shades.
local LAMPS = { { v3(4.5, 7, -6.5), 0.8, 0.4, 22 }, { v3(-4.5, 7.5, 5), 0, 0.65, 18 } }

local function newLamp(stage, info, strength, size, parent)
	UIKit.new("PointLight", { Color = stage.color:Lerp(WHITE, info[2]), Brightness = info[3] * strength, Range = math.min(info[4] * size, 60) }, parent)
end

-- Lamps that go with the hero through their film.
local function carryLamps(stage, strength)
	local root = stage.unit.actor.model.PrimaryPart
	stage.carried = {}
	for i, info in LAMPS do
		stage.carried[i] = UIKit.new("Attachment", { Position = root.CFrame:PointToObjectSpace(FilmKit.near(stage, info[1].X, info[1].Y, info[1].Z)) }, root)
		newLamp(stage, info, strength, 1, stage.carried[i])
	end
end

local function dropLamps(stage)
	for _, lamp in stage.carried or {} do lamp:Destroy() end
	stage.carried = nil
end

-- Lamps for a hero in the night. place: where they stand, size: how many times as big as a human they are. They go out
-- together with the night.
function FilmKit.lamps(stage, place, size)
	size = size or 1
	for _, info in LAMPS do
		local part = Effects.makePart(place * CFrame.new(info[1] * size), Vector3.one)
		newLamp(stage, info, 1, size, part)
		part.Parent = stage.night
	end
end

-- Stars all around a place, and the daylight turned down. ending() takes it all away.
function FilmKit.night(stage, center, top, bottom)
	dropLamps(stage)
	World.dim(true, 0.3)
	setDay(stage, false)
	stage.scene:setEdges(false)
	if stage.dusk then stage.dusk:Destroy() end
	stage.dusk = nil
	stage.night = stage.night or UIKit.new("Folder", { Name = "Night" }, stage.scene.folder)
	local function stars(gui, from, pixels)
		return UIKit.image(gui, {
			Image = Images.galaxy, ImageRectOffset = Vector2.new(from, 0), ImageRectSize = Vector2.new(pixels, PICTURE.Y), ScaleType = Enum.ScaleType.Stretch,
			Position = UDim2.fromScale(0, (HIGH - STARS_HIGH) / TALL), Size = UDim2.fromScale(pixels / SHARE, (STARS_HIGH - STARS_LOW) / TALL),
		})
	end
	local colors, covers = shades(SKY, top, bottom)
	surround(center, function(place, i)
		local wall, cover = Effects.wall(place, WIDE + 2, TALL, top, bottom, true)
		cover.UIGradient.Color, cover.UIGradient.Transparency = colors, covers
		local gui, part = cover.Parent, i % (SIDES / 2)
		gui.CanvasSize = Vector2.new(SHARE, SHARE * TALL / WIDE) * 2
		cover.ZIndex = 3
		stars(gui, part * SHARE, SHARE).ZIndex = 1
		if part == 0 then
			local old = stars(gui, PICTURE.X - OVERLAP, OVERLAP)
			old.ZIndex = 2
			UIKit.new("UIGradient", { Transparency = NumberSequence.new(0, 1) }, old)
		end
		for _ = 1, 5 do -- single stars higher up, stretched because the wall is seen from below there
			local height, size = FAR * random:NextNumber(1.2, 2.5), random:NextNumber(4, 11)
			local steep = math.sqrt(1 + (height / FAR) ^ 2)
			UIKit.image(gui, {
				Image = Images.sparkle, ImageTransparency = random:NextNumber(0, 0.5), ScaleType = Enum.ScaleType.Stretch, ZIndex = 4, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(random:NextNumber(0.06, 0.94), (HIGH - height) / TALL), Size = UDim2.fromScale(size * steep / WIDE, size * steep ^ 2 / TALL),
			})
		end
		wall.Parent = stage.night
	end)
	for height, color in { [HIGH] = top, [LOW] = bottom } do
		local spot = center + up * height
		Effects.wall(CFrame.lookAt(spot, center, Vector3.zAxis), FAR * 2.1, FAR * 2.1, color, color, true).Parent = stage.night
	end
end

-- A sea of clouds far below a place in the night, copied from those around the island.
function FilmKit.clouds(stage, place)
	local form = workspace.Map.Distance:FindFirstChild("Cloud")
	if not form then return end
	for i = 1, 20 do
		local angle, far = i * 2.4, 30 + 135 * math.sqrt(i / 20) -- evenly spread, as the seeds of a sunflower are
		local spot = place + v3(math.sin(angle) * far, -17 - far * 0.09 - random:NextNumber(0, 5), math.cos(angle) * far)
		local cloud = Effects.prop(stage.night, form, spot, 15 + far * 0.12, math.deg(angle) * 3, 1.9)
		cloud.CastShadow = false
	end
end

---- Beginnings and endings

-- Every film opens on the hero's face with the name of the move.
function FilmKit.opening(stage, clip)
	local scene, unit = stage.scene, stage.unit
	scene:setActive(nil)
	scene:solo(unit)
	ScreenFx.bars(true)
	ScreenFx.flash(stage.color, 0.3, 0.6)
	ScreenFx.title(unit.def, stage.name, 0.95)
	ScreenFx.speedLines(stage.color:Lerp(WHITE, 0.5), 0.28)
	carryLamps(stage, 0.5) -- at dusk there is still light enough
	-- The face is right of the middle, because the name comes in from the left. Some heroes crouch, others stand tall
	local near, head = FilmKit.near, unit.actor.model.Head
	local face = unit.home:PointToObjectSpace(head.Position)
	local function beside(x, y, z) return unit.home * (face + v3(x, y, z)) end
	scene:pan("front", { beside(-3.3, -0.5, -4.6), beside(0.8, -0.1, 0), 44 }, { beside(-1.9, -0.1, -3.8), beside(0.72, 0, 0), 35 }, 1.1, Enum.EasingStyle.Quint)
	CameraRig.follow(head)
	Effects.sigil(unit.ground + up * 0.15, stage.color, 13, 1)
	Effects.burst(near(stage, 0, 1, 2), "glow", stage.color, 18, 1)
	Effects.light(near(stage, 0, 4, -3), stage.color, 2, 14, 1.1)
	Audio.play("whoosh", 0.5)
	Audio.play("chimes", 0.8)
	if clip then unit.actor:play(clip, true) end
	task.wait(0.55)
	Effects.burst(unit.actor.model.Weapon.Tip.WorldPosition, "star", stage.color, 1, 0.3)
	task.wait(0.5)
end

-- Back to the battle. Call it after every film, also after one that was interrupted by an error.
function FilmKit.ending(stage)
	local scene, unit = stage.scene, stage.unit
	ScreenFx.bars(false)
	ScreenFx.mood(nil, 0.4)
	ScreenFx.cover(nil, 0.2)
	dropLamps(stage)
	if stage.night then
		stage.night:Destroy()
		World.dim(false, 0)
	elseif stage.dusk then
		draw(stage.curtains, 1, 0, 0.4)
		task.delay(0.45, stage.dusk.Destroy, stage.dusk)
		World.dusk(false, 0.4)
	end
	if stage.night or stage.dusk then
		setDay(stage, true)
		stage.scene:setEdges(true)
	end
	stage.night, stage.dusk = nil, nil
	unit.actor:rest()
	scene:solo(nil)
	scene:cameraWide()
	CameraRig.cut()
end

-- The short version, for players who switched the films off: a cut-in and then one strong move. ready: what the hero does
-- behind the cut-in.
function FilmKit.quick(stage, move, ready)
	if ready then ready(stage) end
	ScreenFx.cutIn(stage.unit.def, stage.name, 0.5)
	Audio.play("whoosh", 0.6)
	task.wait(0.55)
	move(stage)
end

return FilmKit
