--[[
What the big scenes in battle are made of: ultimates and transformations.

stage = { scene, unit, main, targets, foes, allies, name, color, deep, land, ... } (see BattleController)
land() shows the numbers and must be called exactly once, when the move connects.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Audio = require(script.Parent.Audio)
local Backdrop = require(script.Parent.Backdrop)
local CameraRig = require(script.Parent.CameraRig)
local CharacterModels = require(script.Parent.CharacterModels)
local Effects = require(script.Parent.Effects)
local ImpactFrames = require(script.Parent.ImpactFrames)
local ScreenFx = require(script.Parent.ScreenFx)
local Skies = require(script.Parent.Skies)
local UIKit = require(script.Parent.UIKit)
local World = require(script.Parent.World)

local FilmKit = {}

local up, v3 = Vector3.yAxis, Vector3.new
local WHITE = Color3.new(1, 1, 1)
local random = Random.new()
FilmKit.SLOW, FilmKit.HANGS = 1 / 3, 0.3 -- when the last blow of a battle has landed, time passes so much slower, for so many seconds
FilmKit.WAITS = 0.6 -- seconds from that blow of a whole film until whoever it has struck falls at the latest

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
FilmKit.settle = CharacterModels.settle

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
-- change: what else one must not see before it.
function FilmKit.place(stage, spot, act, change)
	local scene, unit = stage.scene, stage.unit
	FilmKit.aftermath(stage) -- first one sees what the last blow has done
	unit.actor:play(act, true, true)
	FilmKit.settle(function()
		if change then change() end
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

-- Whoever has to fall after a whole film waits for a picture of that (stage.doomed, see BattleController). If there is none, they
-- fall in the one that there is. cut: right after a cut, so that they can stand there struck once more.
function FilmKit.topple(stage, cut)
	for i, id in stage.doomed or {} do
		local foe = stage.scene.units[id]
		if foe.fallen then continue end
		if cut then foe.actor:play("reel", true, true) end
		if i == 1 then Audio.play("battle.fall") end
		stage.scene:fall(id)
		stage.toppled = os.clock()
	end
end

-- How every battle ends, right after the last blow: for a moment one sees only those who go down, from low before them, so that what
-- is left of them rolls towards the lens. Comes back so many seconds after they have begun to fall, or when most of it lies on the
-- ground.
local TUMBLES, VIEW = 0.86, 48
function FilmKit.downfall(stage, seconds)
	local scene, unit = stage.scene, stage.unit
	local screen, first, last, bulk = workspace.CurrentCamera.ViewportSize, math.huge, -math.huge, 1
	for _, foe in stage.foes do first, last, bulk = math.min(first, foe.home.X), math.max(last, foe.home.X), math.max(bulk, foe.bulk) end
	local far = math.clamp((last - first + 14 * bulk) / 2 / (math.tan(math.rad(VIEW / 2)) * screen.X / screen.Y), 12 * bulk, 22 * bulk)
	local middle = v3((first + last) / 2, scene.CENTER.Y, stage.foes[1].home.Z)
	FilmKit.settle(function()
		if not unit.form then scene:hide(unit, true) end
		for _, foe in stage.foes do
			if foe.hidden then scene:hide(foe, false) end
			if (foe.spot.Position - foe.home.Position).Magnitude > 6 then scene:put(foe, foe.home) end
		end
		FilmKit.topple(stage, true)
	end)
	stage.doomed = nil
	scene:pan("behind", { middle + v3(-2.8, 1.3, far + 1.6), middle + v3(0, 3.2 * bulk, 0), VIEW }, { middle + v3(-1.4, 1.6, far), middle + v3(0, 2.6 * bulk, 0), VIEW }, 1.2, Enum.EasingStyle.Quad)
	local gone = stage.toppled and os.clock() - stage.toppled or 0
	task.wait(math.max(0.8, (seconds or TUMBLES) - gone))
end

-- The same after a whole film or in the middle of it, if somebody still has to fall or has only just begun to.
local OVER = 1.3 -- seconds after which there is nothing left to see
function FilmKit.aftermath(stage, seconds)
	if not stage.doomed or #stage.doomed == 0 then return end
	if stage.toppled and os.clock() - stage.toppled > OVER then stage.doomed = nil else FilmKit.downfall(stage, seconds) end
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

-- The sky of a film is a ring of walls around the scene (see Skies).
local SIDES, FAR, WIDE, LOW, HIGH = Skies.SIDES, Skies.FAR, Skies.WIDE, Skies.LOW, Skies.HIGH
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
local function surround(center, each) Skies.surround(center + up * (HIGH + LOW) / 2, FAR, each) end

-- Sunbeams, mist and the haze in the air are as bright as the day. scene.gloom: the sky of a guardian, who leaves nothing of them (see
-- GuardianSky).
local function setDay(scene, on)
	on = on and not scene.gloom
	World.clear(not on)
	for _, item in scene.folder.Arena.Daylight:GetDescendants() do
		if item:IsA("Beam") or item:IsA("SurfaceGui") then item.Enabled = on end
	end
end

-- What the light of the dusk, which is weaker than that of the day, does to the colours.
local function duskMood(color) return { TintColor = WHITE:Lerp(color, 0.08), Brightness = 0, Contrast = 0.05, Saturation = 0.12 } end

-- The dusk of a film: a sky of the hero's own (id), or one in their colours or in others. Unlike a filter over the whole picture, it
-- leaves the effects as bright as they are. The one that is there already makes room for it.
local function hangDusk(stage, colors, id)
	local scene = stage.scene
	local veil = scene.veil
	setDay(scene, false)
	colors = colors or stage
	stage.sky = Skies.new(scene.folder, scene.CENTER, colors.color, colors.deep, id)
	stage.dusk, stage.curtains = stage.sky.walled, stage.sky.beams
	if veil then veil.walled.Parent = nil end
	stage.sky:draw(0, 1, veil and 0 or 0.3)
	scene.light:dark(0, stage.sky.ruins)
end

local function clearSky(stage)
	if stage.sky then stage.sky:destroy() end
	stage.sky, stage.dusk, stage.curtains = nil, nil, nil
end

local function lightDusk(stage, seconds)
	World.dusk(true, seconds)
	ScreenFx.mood(duskMood(stage.color), seconds)
end

-- And the day comes back, while the film is still running.
function FilmKit.dawn(stage, seconds)
	stage.sky:draw(1, 0, seconds)
	stage.scene.light:lift(seconds)
	World.dusk(false, seconds)
	ScreenFx.mood(nil, seconds)
	stage.curtains = nil
end

-- What climbs from the horizon into the dusk when the sun comes up: rows of a height, a colour, and how much it hides the evening.
local MORNING = {
	{ HIGH, Color3.fromRGB(58, 34, 110), 0 }, { FAR * 1.5, Color3.fromRGB(66, 38, 116), 0.4 }, { FAR, Color3.fromRGB(120, 60, 138), 0.7 },
	{ FAR * 0.7, Color3.fromRGB(214, 104, 120), 0.84 }, { FAR * 0.46, Color3.fromRGB(255, 158, 92), 0.88 }, { FAR * 0.26, Color3.fromRGB(255, 200, 104), 0.9 },
	{ FAR * 0.1, Color3.fromRGB(255, 228, 148), 0.92 }, { 0, Color3.fromRGB(255, 244, 204), 0.94 }, { FAR * -0.12, Color3.fromRGB(255, 220, 152), 0.94 }, { LOW, Color3.fromRGB(228, 150, 122), 0.9 },
}
local CLOSER, EDGE, STEPS = 0.94, FAR * 0.7, 18 -- how far away it hangs as a share, how soft its upper edge is while it climbs, and how finely that is drawn

-- The sun comes up in the middle of a film: within some seconds the colours of the morning (or other rows like them) climb up the
-- sky, and everybody stands in warm light. It stays like that for all that follows, until dawn() or ending() bring back the day.
function FilmKit.sunrise(stage, seconds, rows)
	rows = rows or MORNING
	local colors, heights, covers = {}, {}, {}
	for i, row in rows do colors[i] = ColorSequenceKeypoint.new((HIGH - row[1]) / TALL, row[2]) end
	for i = 0, STEPS do
		local height, k = HIGH - TALL * i / STEPS, 1
		while k < #rows - 1 and height < rows[k + 1][1] do k += 1 end
		local share = (rows[k][1] - height) / (rows[k][1] - rows[k + 1][1])
		heights[i], covers[i] = height, rows[k][3] + (rows[k + 1][3] - rows[k][3]) * share
	end
	local function risen(t) -- how clear it is while its edge climbs
		local edge, points = LOW * 0.3 + (HIGH + EDGE - LOW * 0.3) * t, {}
		for i = 0, STEPS do points[i + 1] = NumberSequenceKeypoint.new(i / STEPS, 1 - covers[i] * math.clamp((edge - heights[i]) / EDGE, 0, 1)) end
		return NumberSequence.new(points)
	end
	local beams, done = {}, risen(1)
	surround(stage.scene.CENTER, function(place)
		local part, ends = Effects.makePart(place * CFrame.new(0, 0, -FAR * (1 - CLOSER)), Vector3.one), {}
		for i, y in { TALL / 2, TALL / -2 } do ends[i] = UIKit.new("Attachment", { CFrame = CFrame.fromMatrix(up * y, -up, Vector3.xAxis) }, part) end
		local beam = UIKit.new("Beam", {
			Attachment0 = ends[1], Attachment1 = ends[2], Width0 = WIDE, Width1 = WIDE, Segments = 60, FaceCamera = false, ZOffset = 1,
			Color = ColorSequence.new(colors), Transparency = risen(0), LightInfluence = 0, LightEmission = 0,
		}, part)
		part.Parent = stage.dusk
		table.insert(beams, beam)
		if stage.curtains then stage.curtains[beam] = done end
	end)
	World.dawn(seconds)
	stage.scene.light:lift(seconds)
	ScreenFx.mood({ TintColor = WHITE:Lerp(stage.color, 0.07), Brightness = 0.02, Contrast = 0.07, Saturation = 0.08 }, seconds)
	task.spawn(Effects.animate, seconds, function(t)
		local clear = t < 1 and risen(TweenService:GetValue(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)) or done
		for _, beam in beams do beam.Transparency = clear end
	end)
end

-- The same at the end of a move that isn't a film, because nobody puts things in order after it. Nothing happens if it is day
-- already.
function FilmKit.daybreak(stage, seconds)
	if not stage.dusk then return end
	FilmKit.dawn(stage, seconds)
	setDay(stage.scene, true)
	task.delay(seconds + 0.05, stage.sky.destroy, stage.sky)
	stage.sky, stage.dusk = nil, nil
end

-- The sky between the films, reached within some seconds: that of the day, or a dusk in the colours of a giant who is on the
-- field. It never gets day around the goddess of the night. As long as the last picture of a film stays, so does its sky.
function FilmKit.sky(scene, seconds)
	if scene.film and scene.film.light then return end
	local colors, veil = scene:nightfall(), scene.veil
	if colors and not veil then
		scene.veil = Skies.new(scene.folder, scene.CENTER, colors.color, colors.deep)
		scene.veil:draw(0, 1, seconds)
	elseif veil and not colors then
		scene.veil = nil
		veil:draw(1, 0, seconds)
		task.delay(seconds + 0.05, veil.destroy, veil)
	elseif veil then
		veil.walled.Parent = scene.folder
	end
	setDay(scene, not colors)
	scene.light:lift(seconds)
	World.dusk(colors ~= nil, seconds)
	ScreenFx.rest(colors and duskMood(colors.color) or scene.gloom and scene.gloom.look.mood)
	ScreenFx.mood(nil, seconds)
end

-- Dusk falls for an ultimate.
function FilmKit.dusk(stage)
	stage.scene:leaveFilm()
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

-- Lamps for a hero in the night. place: where they stand, size: how many times as big as a human they are, strength: how much of
-- their usual light they give. They go out together with the night.
function FilmKit.lamps(stage, place, size, strength)
	size = size or 1
	for _, info in LAMPS do
		local part = Effects.makePart(place * CFrame.new(info[1] * size), Vector3.one)
		newLamp(stage, info, strength or 1, size, part)
		part.Parent = stage.night
	end
end

-- Stars all around a place, and the daylight turned down within some seconds. ending() takes it all away.
function FilmKit.night(stage, center, top, bottom, seconds)
	dropLamps(stage)
	World.dim(true, seconds or 0.3)
	setDay(stage.scene, false)
	stage.scene:setEdges(false)
	stage.scene.light:dark(0, stage.sky and stage.sky.ruins or top)
	if stage.sky and stage.sky.plan and center == stage.scene.CENTER then -- the night of a hero who has a sky: its lights and stars stay
		stage.sky:strip()
		stage.dusk, stage.curtains = nil, nil
	else
		clearSky(stage)
	end
	if stage.scene.veil then stage.scene.veil.walled.Parent = nil end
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
-- (the colours of a dusk that falls on the picture behind them, and on the next ones), flash (the colour of the light at the very
-- beginning, which is as strong as it can be then)
local CLOSE = { { v3(-3.3, -0.5, -4.6), v3(0.8, -0.1, 0), 44 }, { v3(-1.9, -0.1, -3.8), v3(0.72, 0, 0), 35 } } -- both are places beside the face
function FilmKit.opening(stage, act, info)
	local scene, unit = stage.scene, stage.unit
	info = info or {}
	CameraRig.atCut(function() -- until then one sees the end of the film before, if there was one
		ScreenFx.bars(true)
		ScreenFx.flash(info.flash or stage.color, 0.3, info.flash and 1 or 0.6)
		hangDusk(stage, info.night, not info.night and unit.def.id)
	end)
	scene:setActive(nil)
	FilmKit.place(stage, unit.home, act or "portrait", function() scene:solo(unit) end)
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

-- What somebody is doing. It is something else as soon as they begin anything new.
local function doing(unit) return unit.actor.token or unit.actor.from end

-- Back to the battle. Call it after every film, also after one that was interrupted by an error. Its last picture stays, with its
-- night, its lamps and its bars, until the camera cuts to the next one: that of the next turn, or the wide one.
function FilmKit.ending(stage)
	local scene, before = stage.scene, {}
	for _, unit in scene:standing("ally") do before[unit] = doing(unit) end
	ScreenFx.cover(nil, 0.2)
	if not stage.last then Audio.duck(1, 1) end

	-- Everybody is in line again and rests, unless they have begun something else already
	local function gather(giants)
		for _, unit in scene:standing("ally") do
			if (unit.form ~= nil) ~= giants then continue end
			scene:put(unit, unit.home)
			scene:hide(unit, false)
			if (unit == stage.unit or stage.attending and stage.attending[unit]) and doing(unit) == before[unit] then unit.actor:rest(0) end
		end
	end
	scene:outro(function()
		if stage.carried then -- the hero leaves the picture before the camera does, but not their lamps
			local stand = Effects.makePart(stage.carried[1].Parent.CFrame, Vector3.one)
			stand.Parent = scene.folder
			for _, lamp in stage.carried do lamp.Parent = stand end
			table.insert(stage.carried, stand)
		end
		gather(false)
	end, function()
		gather(true) -- they have no bones, so they can wait until the cut
		ScreenFx.bars(false)
		dropLamps(stage)
		if stage.night then
			stage.night:Destroy()
			World.dim(false, 0)
		end
		stage.night = nil
		clearSky(stage)
		FilmKit.sky(scene, 0)
		scene:setEdges(true)
	end)
end

-- The short version, for players who switched the films off: a cut-in and then one strong move. ready: what the hero does
-- behind the cut-in.
function FilmKit.quick(stage, move, ready)
	stage.scene:leaveFilm()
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

-- How most of them end: their last picture stays, and behind it the hero is in line again already.
function FilmKit.home(stage)
	local scene, unit = stage.scene, stage.unit
	scene:outro(function()
		scene:hide(unit, false)
		scene:put(unit, unit.home)
		unit.actor:rest(0)
	end)
end

return FilmKit
