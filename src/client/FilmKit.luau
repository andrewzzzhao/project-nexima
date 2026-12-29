--[[
What the big scenes in battle are made of: ultimates and transformations.

stage = { scene, unit, main, targets, foes, allies, name, color, deep, land, ... } (see BattleController)
land() shows the numbers and must be called exactly once, when the move connects.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Audio = require(script.Parent.Audio)
local Backdrop = require(script.Parent.Backdrop)
local CameraRig = require(script.Parent.CameraRig)
local CharacterModels = require(script.Parent.CharacterModels)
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

-- Call it right before the camera cuts to somebody who begins there in a new pose: the joints of a body follow later than the
-- camera. Until the cut, copies of these heroes hold the old pose in the old place, so that nobody is missing in the picture.
-- change: whatever else one must not see, for example how somebody is put somewhere else.
function FilmKit.settle(change)
	local heroes = CharacterModels.standIns()
	for _, hero in heroes do CameraRig.leave(hero.model) end
	local function clear()
		for _, hero in heroes do hero.twin:leave() end
	end
	CameraRig.atCut(clear)
	if change then change() end
	task.wait()
	task.wait()
	for _, hero in heroes do hero:vanish(nil) end
	task.delay(0, clear) -- in case there is no cut
end

-- The next picture comes in behind a star that flies past the lens. change: everything that one must not see happen, with the cut
-- of the camera at its end.
function FilmKit.sweep(stage, change)
	Audio.play("film.sweep")
	ScreenFx.sweep({ stage.deep, stage.color, stage.color:Lerp(WHITE, 0.8) }, function()
		change()
		FilmKit.settle() -- new walls get their pictures one frame later
	end)
end

-- The hero somewhere else, in the first pose of an act. The camera has to cut there right after it: until then nobody sees them.
function FilmKit.place(stage, spot, act)
	local scene, unit = stage.scene, stage.unit
	unit.actor:play(act, true, true)
	FilmKit.settle(function()
		scene:hide(unit, true)
		scene:put(unit, spot)
	end)
	scene:hide(unit, false)
end

---- What the enemies do

-- They see it coming: they look up and raise their arms, one after the other, until something hits them.
function FilmKit.brace(units)
	for i, unit in units do
		task.delay((i - 1) * 0.05, function()
			if not unit.fallen then unit.actor:play("brace", true) end
		end)
	end
end

-- The others of the team turn to where something happens behind them, and look up at it: one sees their backs. How far from the
-- line everyone stands is in studs. It lasts until the film is over.
function FilmKit.attend(stage, act, away)
	stage.attending = stage.attending or {}
	for i, unit in stage.allies do
		if unit == stage.unit or unit.form or unit.fallen then continue end
		stage.attending[unit] = true
		stage.scene:put(unit, unit.home * CFrame.new(0, 0, -(away or 0)) * CFrame.Angles(0, math.pi + 0.18 * (i % 3 - 1), 0))
		unit.actor:play(act, true, true)
	end
end

-- And something pushes them back, away from it, by some studs.
function FilmKit.recoil(stage, act, studs)
	for unit in stage.attending or {} do
		unit.actor:play(act, true)
		task.spawn(stage.scene.move, stage.scene, unit, unit.spot * CFrame.new(0, 0, studs), 0.3, 0, Enum.EasingStyle.Quint)
	end
end

-- Whoever a heavy blow has struck down stays on the ground for another view, 1.2 seconds long.
function FilmKit.down(units)
	for _, unit in units do
		if unit.fallen then continue end
		unit.actor:play("reel")
		unit.actor:skip(0.5)
	end
end

---- Moments

function FilmKit.shake(amount) CameraRig.shake = math.max(CameraRig.shake, amount) end

-- The moment everything hits: an impact frame, waves, light and the numbers. No flash over it all, that would only veil what has
-- happened. frames: what ImpactFrames.play should show, for heroes who have drawn ones. With frames.light there is so much of the
-- usual light.
function FilmKit.impact(stage, position, size, frames)
	if frames then
		ImpactFrames.play(stage, position + up * 4, frames)
	else
		ScreenFx.impact()
		task.wait(0.1)
	end

	Effects.shockwave(position + up * 0.25, WHITE, size * 2.2, 0.55)
	Effects.shockwave(position + up * 0.35, stage.color, size * 3, 0.8)
	Effects.light(position + up * 5, stage.color, 4 * (frames and frames.light or 1), size * 2.5, 0.8)
	Audio.play(stage.last and "battle.last" or "film.impact")
	Audio.duck(stage.last and 0.1 or 0.6, 0.4)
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
local function setDay(scene, on)
	World.clear(not on)
	for _, item in scene.folder.Arena.Daylight:GetDescendants() do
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
	local function set(t)
		local there = from + (to - from) * t
		for beam, clear in curtains do
			local points = {}
			for i, point in clear.Keypoints do points[i] = NumberSequenceKeypoint.new(point.Time, 1 - (1 - point.Value) * there) end
			beam.Transparency = NumberSequence.new(points)
		end
	end
	if seconds > 0 then task.spawn(Effects.animate, seconds, set) else set(1) end
end

-- Hangs up the sky of the dusk: the horizon glows in a hero's colour, the sky above gets dark, and its planets and stars
-- shine through. Unlike a filter over the whole picture, this leaves the effects as bright as they are. Its walls are beams:
-- pictures on parts would be missing for one frame after every cut to where nobody has looked before. Returns the folder it
-- hangs in, and its curtains for draw().
local function newDusk(scene, color, deep)
	local folder, curtains = UIKit.new("Folder", { Name = "Dusk" }, scene.folder), {}
	local center, top = scene.CENTER, EVENING:Lerp(deep, 0.12)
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
		curtains[beam] = clear
		part.Parent = folder
	end
	local colors, clear = shades(DUSK, top, deep:Lerp(color, 0.5))
	surround(center, function(place) curtain(place, WIDE, TALL, colors, clear) end)
	curtain(CFrame.lookAt(center + up * HIGH, center, Vector3.zAxis), FAR * 2.1, FAR * 2.1, ColorSequence.new(top), NumberSequence.new(1 - DUSK[1][3]))
	return folder, curtains
end

-- What its light, which is weaker than that of the day, does to the colours.
local function duskMood(color) return { TintColor = WHITE:Lerp(color, 0.08), Brightness = 0, Contrast = 0.05, Saturation = 0.12 } end

-- The dusk of a film, in the hero's colours or others. The one that is there already makes room for it.
local function hangDusk(stage, colors)
	setDay(stage.scene, false)
	local veil = stage.scene.veil
	colors = colors or stage
	stage.dusk, stage.curtains = newDusk(stage.scene, colors.color, colors.deep)
	if veil then veil.folder.Parent = nil end
	draw(stage.curtains, 0, 1, veil and 0 or 0.3)
end

local function lightDusk(stage, seconds)
	World.dusk(true, seconds)
	ScreenFx.mood(duskMood(stage.color), seconds)
end

-- And the day comes back, while the film is still running.
function FilmKit.dawn(stage, seconds)
	draw(stage.curtains, 1, 0, seconds)
	World.dusk(false, seconds)
	ScreenFx.mood(nil, seconds)
	stage.curtains = nil
end

-- The same at the end of a move that isn't a film, because nobody puts things in order after it. Nothing happens if it is day
-- already.
function FilmKit.daybreak(stage, seconds)
	if not stage.dusk then return end
	FilmKit.dawn(stage, seconds)
	setDay(stage.scene, true)
	task.delay(seconds + 0.05, stage.dusk.Destroy, stage.dusk)
	stage.dusk = nil
end

-- The sky between the films, reached within some seconds: that of the day, or a dusk in the colours of a giant who is on the
-- field. It never gets day around the goddess of the night.
function FilmKit.sky(scene, seconds)
	local colors, veil = scene:nightfall(), scene.veil
	if colors and not veil then
		local folder, curtains = newDusk(scene, colors.color, colors.deep)
		scene.veil = { folder = folder, curtains = curtains }
		draw(curtains, 0, 1, seconds)
	elseif veil and not colors then
		scene.veil = nil
		draw(veil.curtains, 1, 0, seconds)
		task.delay(seconds + 0.05, veil.folder.Destroy, veil.folder)
	elseif veil then
		veil.folder.Parent = scene.folder
	end
	setDay(scene, not colors)
	World.dusk(colors ~= nil, seconds)
	ScreenFx.rest(colors and duskMood(colors.color))
	ScreenFx.mood(nil, seconds)
end

-- Dusk falls for an ultimate.
function FilmKit.dusk(stage)
	hangDusk(stage)
	lightDusk(stage, 0.3)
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

-- Stars all around a place, and the daylight turned down within some seconds. ending() takes it all away.
function FilmKit.night(stage, center, top, bottom, seconds)
	dropLamps(stage)
	World.dim(true, seconds or 0.3)
	setDay(stage.scene, false)
	stage.scene:setEdges(false)
	if stage.dusk then stage.dusk:Destroy() end
	stage.dusk = nil
	if stage.scene.veil then stage.scene.veil.folder.Parent = nil end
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

-- Every film opens on the hero's face with the name of the move, before a moving picture of their element. Takes 1.05 seconds. act:
-- what they do meanwhile; it is their act "portrait" if it is left out. The face is lit by day, and with the next cut it is dusk.
-- info: view (how the camera begins and where it ends, as in CLOSE), line (what they say instead of their usual sentence), night
-- (the colours of a dusk that falls on the picture behind them, and on the next ones)
local CLOSE = { { v3(-3.3, -0.5, -4.6), v3(0.8, -0.1, 0), 44 }, { v3(-1.9, -0.1, -3.8), v3(0.72, 0, 0), 35 } } -- both are places beside the face
function FilmKit.opening(stage, act, info)
	local scene, unit = stage.scene, stage.unit
	info = info or {}
	hangDusk(stage, info.night)
	scene:setActive(nil)
	scene:solo(unit)
	ScreenFx.bars(true)
	ScreenFx.flash(stage.color, 0.3, 0.6)
	FilmKit.place(stage, unit.home, act or "portrait")
	ScreenFx.title(unit.def, stage.name, 0.78, info.line) -- gone before the next picture
	ScreenFx.speedLines(stage.color:Lerp(WHITE, 0.5), 0.28)
	carryLamps(stage, 0.5) -- at dusk there is still light enough
	-- The face is right of the middle, because the name comes in from the left. Some heroes crouch, others stand tall
	local head = unit.actor.model.Head
	local face = unit.home:PointToObjectSpace(head.Position) * v3(0, 1, 0)
	local function beside(view) return { unit.home * (face + view[1]), unit.home * (face + view[2]), view[3] } end
	local view = info.view or CLOSE
	scene:pan("front", beside(view[1]), beside(view[2]), 1.1, Enum.EasingStyle.Quint)
	CameraRig.follow(head)
	CameraRig.atCut(function() if stage.dusk then lightDusk(stage, 0) end end)
	Backdrop.hang(stage, unit.home * face, unit.home * (face + view[1][1] * v3(1, 0, 1)), 1.1, info.night)
	Effects.light(FilmKit.near(stage, 0, 4, -3), stage.color, 2, 14, 1.1)
	Audio.play("film.open")
	Audio.duck(0.35, 0.4)
	task.wait(1.02)
end

-- Back to the battle. Call it after every film, also after one that was interrupted by an error.
function FilmKit.ending(stage)
	local scene, unit = stage.scene, stage.unit
	ScreenFx.bars(false)
	ScreenFx.mood(nil, 0.4)
	ScreenFx.cover(nil, 0.2)
	dropLamps(stage)
	if scene:nightfall() then
		if stage.night then stage.night:Destroy() World.dim(false, 0) end
		if stage.dusk then stage.dusk:Destroy() end
		FilmKit.sky(scene, 0)
	elseif stage.night then
		stage.night:Destroy()
		World.dim(false, 0)
	elseif stage.dusk then
		if stage.curtains then FilmKit.dawn(stage, 0.4) end
		task.delay(0.45, stage.dusk.Destroy, stage.dusk)
	end
	if stage.night or stage.dusk then
		setDay(scene, not scene.veil)
		scene:setEdges(true)
	end
	stage.night, stage.dusk = nil, nil
	for other in stage.attending or {} do other.actor:rest(0.05) end
	unit.actor:rest()
	scene:solo(nil)
	scene:cameraWide()
	CameraRig.cut()
	if not stage.last then Audio.duck(1, 1) end
end

-- The short version, for players who switched the films off: a cut-in and then one strong move. ready: what the hero does
-- behind the cut-in.
function FilmKit.quick(stage, move, ready)
	stage.scene:arrive(stage.unit)
	stage.scene:setActive(nil)
	if ready then ready(stage) end
	ScreenFx.cutIn(stage.unit.def, stage.name, 0.5)
	Audio.play("film.quick")
	Audio.duck(0.6, 0.4)
	task.wait(0.55)
	move(stage)
	if not stage.last then Audio.duck(1, 1) end
end

-- How most of them end: the camera draws back from the enemies, and behind it the hero is in line again already.
function FilmKit.home(stage)
	local scene, unit = stage.scene, stage.unit
	scene:hide(unit, false)
	scene:put(unit, unit.home)
	unit.actor:rest(0)
	scene:cameraWide(0.8)
end

return FilmKit
