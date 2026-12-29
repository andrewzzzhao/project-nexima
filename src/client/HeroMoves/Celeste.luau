-- How Celeste fights: arrows of light, the fall of a dead moon, and the night she turns into. FilmKit explains stage.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Colors = require(Shared.Data.Colors)
local Images = require(Shared.Data.Images)
local Audio = require(script.Parent.Parent.Audio)
local DeadMoon = require(script.Parent.Parent.DeadMoon)
local Drape = require(script.Parent.Parent.Drape)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local ImpactFrames = require(script.Parent.Parent.ImpactFrames)
local Moves = require(script.Parent.Parent.Moves)
local RoseWindow = require(script.Parent.Parent.RoseWindow)
local ScreenFx = require(script.Parent.Parent.ScreenFx)
local Stardust = require(script.Parent.Parent.Stardust)
local Strokes = require(script.Parent.Parent.Strokes)
local UIKit = require(script.Parent.Parent.UIKit)

local Celeste = {}

local up, v3 = Vector3.yAxis, Vector3.new
local WHITE = Color3.new(1, 1, 1)
local NIGHT_TOP, NIGHT_LOW = Color3.fromRGB(38, 28, 104), Color3.fromRGB(132, 58, 142)
local VIOLET, SHADOW, DUST = Color3.fromRGB(170, 90, 220), Color3.fromRGB(38, 20, 58), Color3.fromRGB(214, 204, 240)
local GOLD = Color3.fromRGB(255, 206, 110)
local FAREWELL = "Where my light ends, the night begins." -- what she says before she turns into it
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local random = Random.new()
local near, middle, scatter = FilmKit.near, FilmKit.middle, FilmKit.scatter

local function between(low, high) return random:NextNumber(low, high) end

-- Lets the arrow go, with a flash at the bow and a ring of light that runs ahead of her, so that her face can still be seen.
-- Returns where it starts.
local function release(stage)
	local archer = stage.unit.actor.archer
	local place = archer:release()
	local from = place.Position
	Effects.burst(place * v3(0, 0, -1.2), "star", stage.color, 1, 0.13)
	Effects.burst(from, "sparkle", stage.color, 8, 0.4)
	local ring, labels = Effects.picture(place * CFrame.new(0, 0, -2), 1, Images.ring, stage.color:Lerp(WHITE, 0.3), 3, 0.32)
	Effects.tween(ring, 0.26, { Size = v3(4.6, 4.6, 0.05), CFrame = place * CFrame.new(0, 0, -9) }, STYLE.Quad)
	for _, label in labels do Effects.tween(label, 0.26, { ImageTransparency = 1 }) end
	-- The air that the string throws back at her blows through her hair and her skirt, and brings petals with it
	Drape.gust(stage.unit.actor.model, place.LookVector * -13, 0.6)
	Effects.burst(from + place.LookVector * 2.2 - up * 0.9, "petal", stage.color:Lerp(WHITE, 0.4), 8, 1.6) -- not before her face
	Audio.hush("bow.draw")
	Audio.play("bow.shoot")
	return from
end

-- While she draws: a circle of signs opens in front of the bow, and light gathers in it. When the arrow goes through, it
-- bursts open and flies ahead, away from her face. place: its middle, looking along the arrow. calm: without the light, which is
-- too bright for a night.
local function charge(stage, place, size, seconds, calm)
	local circle, labels = Effects.picture(place, size * 0.2, Images.sigil, stage.color, 2.6, seconds + 0.4)
	Effects.tween(circle, seconds * 0.7, { Size = v3(size, size, 0.05) }, STYLE.Back)
	for i, label in labels do
		label.ImageTransparency = 1
		Effects.tween(label, seconds * 0.4, { ImageTransparency = 0.1 })
		Effects.tween(label, seconds + 0.35, { Rotation = i == 1 and 150 or -150 }, STYLE.Quad, DIRECTION.In)
		task.delay(seconds, Effects.tween, label, 0.25, { ImageTransparency = 1 })
	end
	task.delay(seconds, Effects.tween, circle, 0.3, { Size = v3(size, size, 0.05) * 1.8, CFrame = place * CFrame.new(0, 0, -size * 2.4) }, STYLE.Quad)
	if not calm then Effects.gather(place.Position, stage.color, size, seconds) end
	task.delay(math.max(0, seconds - 0.5), Audio.play, "gather") -- loudest when the arrow goes
end

-- Arrows of light that stay where they have gone in, until burst() turns them into sparks.
local function newArrows(stage)
	local stuck = {}
	local loop = RunService.PreRender:Connect(function()
		for _, one in stuck do
			if one.foe then one.arrow.CFrame = one.place + (one.foe.actor:where("Chest") - one.from) end
		end
	end)
	-- way: where it flies to, foe: the enemy who is hit, if it isn't the ground
	local function shoot(spot, way, seconds, scale, foe)
		Effects.arrow(spot - way * 26, spot, stage.color, seconds, scale)
		task.wait(seconds)
		if not loop.Connected then return end
		local arrow = Effects.lightArrow(stage.color)
		arrow.Size *= scale
		arrow.CFrame = CFrame.lookAlong(spot - way * arrow.Size.Z * 0.3, way)
		arrow.Parent = stage.scene.folder
		table.insert(stuck, { arrow = arrow, place = arrow.CFrame, foe = foe, from = foe and foe.actor:where("Chest") })
	end
	local function burst()
		if not loop.Connected then return end
		loop:Disconnect()
		for _, one in stuck do
			Effects.burst(one.arrow.Position, "sparkle", stage.color, 3, 0.5)
			one.arrow:Destroy()
		end
		if #stuck > 0 then Audio.play("bow.fade") end
	end
	task.delay(5, burst) -- in case the move ends too early
	return shoot, burst
end

-- Where an arrow of a rain flies to: down, and each a little different.
local function falling() return v3(between(-0.36, 0.36), -1, between(-0.5, -0.1)).Unit end

-- The impact frames of a rain: arrows go through everyone, seen from close by.
local function pelted(stage, center)
	return {
		pattern = "rain", from = center + v3(4, 30, 7), struck = stage.foes,
		view = { center + v3(9, 1.6, 13), center + v3(0, 5.2, 0), 56 },
	}
end

---- Starlight Arrow

function Celeste.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	scene:arrive(unit)
	scene:setActive(nil)
	local at = unit.spot.Position
	scene:put(unit, CFrame.lookAt(at, v3(main.ground.X, at.Y, main.ground.Z)))
	local spot = unit.spot

	-- A long step towards the camera while she draws. It stands so far in front of her that there is only sky behind her: the
	-- tree is further to the right
	scene:pan("front", { spot * v3(5.4, 3.7, -5.4), spot * v3(0, 4.1, -0.3), 50 }, { spot * v3(3.7, 4.6, -6.4), spot * v3(0.3, 4.8, -2), 40 }, 0.84, STYLE.Quad)
	scene:alone(unit)
	local hit = unit.actor:play("shot")
	Effects.light(spot * v3(5, 5, -6), WHITE, 0.6, 14, hit + 0.2) -- she turns away from the sun
	task.delay(0.26, Audio.play, "bow.draw")
	task.wait(0.3)
	Effects.burst(spot * v3(0.2, 0.3, 0.4), "puff", DUST, 4, 0.35)
	charge(stage, spot * CFrame.new(0.35, 4.75, -4), 3.2, hit - 0.3)
	task.wait(hit - 0.3)
	local from = release(stage)
	FilmKit.shake(0.25)
	Effects.dustRing(spot * v3(0, 0, -0.5), 4.5, 0.4, 7)
	FilmKit.brace({ main })
	local target = scene:chest(main)
	local way = (target - from).Unit
	local shoot, burst = newArrows(stage)
	Effects.arrow(from, from:Lerp(target, 0.5), stage.color, 0.13, 1.4)
	task.wait(0.12)

	-- It goes into the target from the left, and pushes it over the ground
	scene:cameraClash(main, { v3(13.4, 4.4, 7), v3(0, 5, 3), 46 }, { v3(12.6, 4, 5.4), v3(0, 4.8, 1.4), 42 }, 0.6, STYLE.Quad)
	task.spawn(shoot, target, way, 0.18, 1.4, main)
	Audio.play("bow.pass", 0.9, 1.2)
	task.wait(0.18)
	Audio.play("bow.pierce")
	ImpactFrames.play(stage, target, { pattern = "pierce", looks = { "dark", "bright" }, from = from, struck = { main } })
	main.motion, main.shove = "shoved", 2.4
	stage.land()
	FilmKit.shake(0.6)
	Effects.burst(target, "sparkle", GOLD, 8, 0.5)
	Effects.burst(main.ground + up * 0.3, "puff", DUST, 5, 0.6)
	local seen = (target - workspace.CurrentCamera.CFrame.Position).Unit -- the ring turns to the camera, from its edge it would be a line
	local ring, labels = Effects.picture(CFrame.lookAlong(target - way * 0.6, way + seen), 2, Images.ring, stage.color, 3, 0.4)
	Effects.tween(ring, 0.34, { Size = v3(11, 11, 0.05) }, STYLE.Quint)
	for _, label in labels do Effects.tween(label, 0.34, { ImageTransparency = 1 }) end
	task.delay(0.26, burst)
	task.wait(0.36)
end

---- Arrow Rain

local BETWEEN = { { -4.2, 1.6 }, { 4, 2.2 }, { -11.6, 0.6 }, { 11.4, 1.4 }, { 3.4, 5.4 }, { -5.8, 4.8 }, { 7.6, 4.4 }, { -9, 4.4 } } -- arrows that hit nobody

function Celeste.skill(stage)
	local scene, unit = stage.scene, stage.unit
	local center = middle(stage.foes)
	ScreenFx.nameplate(unit.def, stage.name, 0.38)
	Moves.flourish(stage)

	-- She whirls up into the air, the camera flies ahead of her, and she shoots into the sky. Dusk falls meanwhile, or nobody would
	-- see how her arrows shine
	local spot = unit.spot
	scene:setActive(nil)
	scene:look("front", spot * v3(8.4, 5.4, -3.6), spot * v3(0, 2.9, 0.4), 46)
	scene:alone(unit)
	FilmKit.dusk(stage)
	task.delay(4, FilmKit.daybreak, stage, 0) -- in case the move ends too early
	local hit = unit.actor:play("leap")
	task.wait(0.15)
	scene:look("front", spot * v3(4.4, 17.6, -4.2), spot * v3(0.1, 10.5, 0.1), 40, 0.42, STYLE.Quad) -- from above: there is only the floor behind her
	Effects.shockwave(spot * v3(0, 0.2, 0), stage.color, 14)
	Effects.burst(spot * v3(0, 0.4, 0), "puff", DUST, 7, 0.6)
	Effects.burst(spot * v3(0, 1, 0), "sparkle", stage.color, 16, 0.9)
	Audio.play("leap")
	task.wait(0.2)
	Audio.play("bow.draw", 1.2)
	charge(stage, CFrame.lookAlong(spot * v3(0.3, 13.8, -2.2), spot:VectorToWorldSpace(v3(0, 1.6, -1))), 3.2, hit - 0.35)
	task.wait(hit - 0.35)
	local from = release(stage)
	local above = center + v3(0, 30, 2)
	Effects.arrow(from, from + (above - from).Unit * 40, stage.color, 0.3, 1.5)
	task.wait(0.16)

	-- It opens above them, and the first ones fall between them, while she comes down again in front of the camera
	scene:pan("behind", { spot * v3(7.4, 4.4, 10), center + v3(-1, 10.5, 0), 60 }, { spot * v3(6, 4.8, 8.6), center + v3(-2, 6, 0), 50 }, 0.8, STYLE.Quad)
	Effects.sigil(above - up * 8, stage.color, 30, 0.7)
	Effects.burst(above - up * 8, "star", stage.color, 1, 1.4)
	Audio.play("bow.open")
	FilmKit.brace(stage.foes)
	local shoot, burst = newArrows(stage)
	for i, place in BETWEEN do
		task.delay(0.02 + i * 0.035, function()
			local ground = center + v3(place[1], 0.1, place[2])
			if i % 2 == 0 then Audio.play("bow.pass") end
			shoot(ground, falling(), 0.18, 1.2)
			if i % 2 == 0 then Audio.play("bow.strike", 1, 0.6) end
			Effects.shockwave(ground, stage.color, 3.6, 0.3)
			Effects.burst(ground, "sparkle", stage.color, 3, 0.5)
		end)
	end
	task.delay(0.23, Effects.burst, spot * v3(0, 0.3, 0), "puff", DUST, 5, 0.5) -- she lands
	task.delay(0.23, Audio.play, "land", 1.1, 0.6)
	task.wait(0.44)

	-- Close by: all the others go into somebody, and each is a blow of its own
	local view = pelted(stage, center).view
	scene:pan("behind", { view[1] + v3(1.6, 0.8, 1.8), view[2], view[3] }, view, 0.6, STYLE.Quad)
	local marks = {}
	for _, foe in stage.foes do
		for i = 1, foe == stage.main and 6 or 4 do table.insert(marks, { foe, i }) end
	end
	random:Shuffle(marks)
	for i, place in { v3(3.4, 0.1, 8.4), v3(8, 0.1, 4.2) } do -- and some right before the camera
		task.delay(0.1 + i * 0.12, shoot, center + place, falling(), 0.14, 1.7)
	end
	for i, mark in marks do
		local foe, wide = mark[1], mark[1].height > 8.5 and 2.2 or 1.3
		task.delay(i / #marks * 0.42 - 0.02, function()
			local goal = scene:chest(foe) + v3((mark[2] * 0.618 % 1 * 2 - 1) * wide, (mark[2] * 0.382 % 1) * 4 - 2, 0.2)
			shoot(goal, falling(), 0.12, 1.2, foe)
			foe.actor:jolt(0.4)
			Effects.burst(goal, "sparkle", stage.color, 3, 0.5)
			FilmKit.shake(0.3)
			if i % 2 == 0 then Audio.play("bow.rain") end
		end)
	end
	task.wait(0.56)
	Audio.play("bow.burst")
	ImpactFrames.play(stage, center + up * 4, pelted(stage, center))
	burst()
	Effects.light(center + up * 6, stage.color, 2, 34, 0.7)
	FilmKit.daybreak(stage, 0.4)
	stage.land()
	FilmKit.shake(0.9)
	task.wait(0.42)
end

---- Starfall Requiem

local MOON, MOON_SIZE = v3(4, 31, -84), 58 -- where the dead moon hangs, seen from where she stands, and how big it is
local NEW_MOON = v3(20, 23, 96) -- where there is one again in the end, seen from the gap between the foes
local CAST = v3(-27, 36, 6) -- from where the stars fall that become of it, seen from whom they hit

-- Tiny stars fall on the foes and on the ground around them, over some seconds and more and more of them. Some go out when they
-- hit, the others jump off and stay there.
local function starfall(stage, swarm, center, count, seconds)
	for i = 1, count do
		local foe = i % 5 < 3 and stage.foes[random:NextInteger(1, #stage.foes)]
		local spot = scatter(center, 14)
		if spot.X > center.X + 3 and spot.Z > center.Z + 4 then spot = center * 2 - spot end -- there it would hide everything
		spot += up * 0.4
		if foe then spot = stage.scene:chest(foe) + v3(between(-1.5, 1.5), between(-2.6, 2.2), between(0.4, 1.6)) end
		local from = spot + CAST * between(0.85, 1.15) + v3(between(-5, 5), between(-4, 4), between(-6, 6))
		task.delay((i / count) ^ 0.75 * seconds, function()
			swarm:shoot(from, spot, between(1, 1.9), between(0.42, 0.56), function(star, place, speed)
				if foe then foe.actor:jolt(0.3) end
				if i % 2 == 0 then Effects.burst(place, "sparkle", star.color, 2, foe and 0.45 or 0.3) end
				if i % 5 == 0 then Effects.shockwave(v3(place.X, center.Y + 0.15, place.Z), star.color, 5, 0.35) end
				if i % 4 == 0 then Audio.play("moon.drop") end
				swarm:hop(star, v3(speed.X * 0.06 + between(-7, 5), between(8, 16), between(-4, 6)), center.Y + 0.45, i % 3 > 0)
			end)
		end)
	end
end

-- A star of light with a long upper point shoots up where somebody stands, and gets thin.
local function spire(ground, color, high, seconds)
	local eye = workspace.CurrentCamera.CFrame.Position
	local place = CFrame.lookAt(ground + up * high * 0.2, v3(eye.X, ground.Y + high * 0.2, eye.Z))
	for i, layer in { { color, 0.3, 2.2 }, { WHITE, 0.12, 2.6 } } do
		local part, labels = Effects.picture(place * CFrame.new(0, 0, -0.1 * i), 1, Images.sparkle, layer[1], layer[3], seconds + 0.1)
		Effects.untilCut(part)
		part.Size = v3(high * layer[2], high * 0.2, 0.05)
		Effects.tween(part, seconds * 0.3, { Size = v3(high * layer[2], high, 0.05) }, STYLE.Quint)
		Effects.tween(part, seconds * 0.7, { Size = v3(0.1, high * 1.15, 0.05) }, STYLE.Quad, DIRECTION.In, seconds * 0.3)
		for _, label in labels do Effects.tween(label, seconds * 0.4, { ImageTransparency = 1 }, nil, nil, seconds * 0.6) end
	end
end

-- Where one can look through the row of foes, or past one who is alone: so many studs to the right of their middle.
local function gap(foes, center)
	local row = table.clone(foes)
	table.sort(row, function(a, b) return a.ground.X > b.ground.X end)
	local best, room = row[1].ground.X + row[1].wide / 2 + 2, 1.5 -- a narrower gap would be full of arms
	for i = 2, #row do
		local from, to = row[i].ground.X + row[i].wide / 2, row[i - 1].ground.X - row[i - 1].wide / 2
		if to - from > room then best, room = (from + to) / 2, to - from end
	end
	return best - center.X
end

-- The impact frames of it: little stars with tails go down on everyone, seen from close by.
local function starred(stage, center)
	return {
		pattern = "stars", from = center + CAST, struck = stage.foes, light = 0.45,
		view = { center + v3(9, 1.6, 13), center + v3(0, 5.2, 0), 56 },
	}
end

function Celeste.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	local actor = unit.actor
	local center = middle(stage.foes)
	local through = center + v3(gap(stage.foes, center), 0, 0)
	FilmKit.opening(stage, "vow") -- 1.05 s

	-- She stands in a night high above the clouds, before a moon that has lost its light
	local sky = scene.CENTER + up * 900
	local moonAt, stand = sky + MOON, CFrame.new(sky)
	local moon, swarm
	FilmKit.sweep(stage, function()
		FilmKit.night(stage, sky, NIGHT_TOP, NIGHT_LOW)
		FilmKit.clouds(stage, sky)
		moon, swarm = DeadMoon.new(moonAt, MOON_SIZE, stage.color:Lerp(stage.deep, 0.6), stage.night), Stardust.new(stage.night)
		swarm:prepare(60)
		FilmKit.lamps(stage, stand)
		scene:put(unit, stand)
		actor:rest(0.05)
		Drape.gust(actor.model, v3(-7, 0, 2), 4) -- it is windy up there
		Effects.sigil(sky + up * 0.05, stage.color, 12, 3.6).Parent = stage.night
		actor:play("reach", true)
		scene:pan("behind", { sky + v3(3.2, 2.6, 18), sky + v3(2.8, 20.3, -80), 44 }, { sky + v3(2.2, 2.9, 15.6), sky + v3(3, 20.6, -80), 42 }, 1.05, STYLE.Quad)
	end)
	Audio.play("moon.night")
	task.wait(0.62)

	-- She raises her bow, and little stars gather on the arrow. The cut comes in the middle of it
	local aim = (moonAt - (sky + up * 5)).Unit
	local tip = stand * v3(0.3, 4.7, -0.4) + aim * 2.9
	actor:play("skyDraw", true)
	actor.archer:draw(aim, 1.1)
	Audio.play("bow.draw", 0.8, 1.2)
	task.wait(0.3)
	local eye = stand * v3(3.7, 5.9, -4.6)
	scene:pan("front", { stand * v3(5, 5, -5), stand * v3(0.1, 4.9, -0.9), 45 }, { eye, stand * v3(0.1, 5.1, -0.9), 38 }, 0.66, STYLE.Quad)
	local view = CFrame.lookAt(eye, tip)
	for i = 1, 22 do -- from all around, and none from where the camera is
		local out = view.RightVector * math.cos(i * 2.4) + view.UpVector * math.sin(i * 2.4) + view.LookVector * between(0.1, 0.6)
		task.delay(i * 0.034, function() swarm:shoot(tip + out.Unit * between(3.5, 6), tip, between(0.2, 0.36), 0.34) end)
	end
	local gleam = UIKit.new("PointLight", { Color = stage.color:Lerp(WHITE, 0.7), Brightness = 0.2, Range = 11 }, Effects.makePart(CFrame.new(tip:Lerp(eye, 0.35)), Vector3.one, 1.1)) -- on her face, from what gathers there
	Effects.tween(gleam, 0.6, { Brightness = 1.4 })
	for i = 1, 5 do task.delay(i * 0.14, Audio.play, "moon.star", Audio.tone(i)) end
	task.wait(0.56)

	-- Over her shoulder: the arrow points at the middle of the moon
	eye = tip - aim * 8.6 + v3(1.9, 1.3, 0)
	scene:pan("behind", { eye, moonAt, 51 }, { eye + aim * 0.8, moonAt, 47 }, 0.5, STYLE.Quad)
	charge(stage, CFrame.lookAlong(tip, aim), 3.6, 0.44, true)
	Strokes.glint(tip, stage.color, 1.1, 0.5)
	task.wait(0.44)
	ScreenFx.speedLines(stage.color:Lerp(WHITE, 0.5), 0.3)
	local from = release(stage)
	Audio.play("moon.shot")
	Audio.duck(0.1, 0.8) -- the music holds its breath until the moon has broken
	FilmKit.shake(0.8)
	Effects.shockwave(stand * v3(0, 0.3, 0), stage.color, 26)

	-- And the camera flies after it, until the moon fills the picture
	local hit = moonAt + (from - moonAt).Unit * MOON_SIZE * 0.49
	local way, beside = (hit - from).Unit, v3(3, 2.2, 0)
	Effects.arrow(from, hit, stage.color, 0.42, 2.4)
	scene:look("behind", hit - way * 17 + beside, moonAt, 62, 0.42, STYLE.Quad, DIRECTION.In)
	task.wait(0.42)

	-- It goes in. Cracks run over the whole moon, and it shines once more
	Effects.burst(hit - way, "star", stage.color, 1, 2)
	Effects.burst(hit - way, "sparkle", stage.color, 16, 2.2)
	for i = 0, 2 do
		task.delay(i * 0.2, FilmKit.shake, 0.9 + i * 0.3)
		task.delay(i * 0.2, Audio.play, "moon.crack", 1 - i * 0.08, 0.8 + i * 0.15)
	end
	local far = moonAt + (sky + v3(9, 12, 0) - moonAt).Unit * MOON_SIZE * 1.28
	scene:pan("behind", { hit - way * 17 + beside, moonAt, 62 }, { far, moonAt, 58 }, 0.7, STYLE.Quint)
	moon:crack(hit, 0.65)

	-- It breaks, and every piece of it becomes a tiny star
	Audio.play("moon.break")
	moon:open()
	ImpactFrames.play(stage, moonAt, { pattern = "shatter", from = from, things = { [moon.model] = "others" }, view = { sky + v3(3.2, 5, 14), sky + v3(1.6, 14, -40), 58 } })
	Audio.play("moon.shatter")
	Audio.duck(0.45, 2)
	FilmKit.shake(2)
	local back = sky + v3(-0.6, 4.4, 24)
	scene:pan("behind", { sky + v3(0.6, 5.6, 18), sky + v3(1.5, 24, -60), 64 }, { back, sky + v3(2, 28, -60), 68 }, 1.2, STYLE.Quint)
	local wave, labels = Effects.picture(CFrame.lookAt(moonAt, sky + v3(4, 26, 20)), MOON_SIZE * 0.7, Images.ring, stage.color, 3, 0.8)
	Effects.tween(wave, 0.75, { Size = v3(MOON_SIZE * 4, MOON_SIZE * 4, 0.05) }, STYLE.Quint)
	for _, label in labels do Effects.tween(label, 0.7, { ImageTransparency = 1 }) end
	Effects.burst(moonAt, "sparkle", stage.color, 60, 7)
	local stars = {}
	moon:burst(1.15, function(place, piece)
		table.insert(stars, swarm:hang(place, piece.crumb and between(1.6, 2.8) or between(3.4, 5.4), piece.way * between(2, 6)))
		if piece.crumb then return end
		Effects.burst(place, "star", stage.color, 1, 0.6)
		if #stars % 6 == 0 then Audio.play("moon.star", Audio.tone(#stars // 6 % 10)) end
	end, back, sky + up * 3.6)

	-- She turns around and points, and all of them follow her hand
	local turned = stand * CFrame.new(0, 0, 36) * CFrame.Angles(0, math.pi, 0) -- behind the camera, where nobody sees how she gets there
	eye = turned * v3(1.7, 3.6, -5.6)
	actor:play("decree", true, true)
	scene:put(unit, turned)
	FilmKit.lamps(stage, turned)
	FilmKit.settle()
	scene:pan("behind", { eye, turned * v3(-0.3, 5.7, 0), 54 }, { turned * v3(1.9, 3.3, -6.6), turned * v3(-0.2, 5.6, 0), 57 }, 0.8, STYLE.Quad)
	Drape.gust(actor.model, turned:VectorToWorldSpace(v3(-4, 1, -9)), 1.2) -- what is behind her comes to the front
	task.wait(0.24)
	Audio.play("moon.swarm")
	ScreenFx.speedLines(stage.color:Lerp(WHITE, 0.6), 0.45)
	for i, star in stars do -- past the camera on both sides
		local side = i % 2 == 0 and 1 or -1
		local goal = eye + (eye - star.spot).Unit * 5 + turned.RightVector * side * between(4.5, 11) + up * between(-1, 6)
		task.delay(between(0, 0.22), swarm.send, swarm, star, goal, between(0.34, 0.5), v3(side * between(0, 9), between(-4, 8), 0), 0.16)
	end
	task.wait(0.46)

	-- They fall on the battlefield. The enemies hold their arms over their heads, but not for long
	FilmKit.sweep(stage, function()
		scene:put(unit, unit.home)
		actor:rest(0.05)
		for _, item in stage.night:GetChildren() do
			if item ~= swarm.folder then item:Destroy() end
		end
		FilmKit.night(stage, scene.CENTER, NIGHT_TOP, NIGHT_LOW)
		moon = DeadMoon.new(through + NEW_MOON, 34, stage.color, nil, true) -- for the end

		local glow = Effects.makePart(CFrame.new(center + v3(-8, 21, -9)), Vector3.one) -- what they throw on everyone
		UIKit.new("PointLight", { Color = stage.color:Lerp(WHITE, 0.45), Brightness = 0.6, Range = 48 }, glow)
		glow.Parent = stage.night
		Effects.sigil(center + up * 0.15, stage.color, 36, 1.8)
		scene:pan("behind", { center + v3(14.5, 3, 18), center + v3(-2.4, 9.8, 0), 66 }, { center + v3(12, 4.2, 19.5), center + v3(-0.8, 6.4, 0), 60 }, 1.6, STYLE.Quad)
	end)
	FilmKit.brace(stage.foes)
	starfall(stage, swarm, center, 100, 1.05)
	for i = 1, 4 do
		task.wait(0.3)
		FilmKit.shake(0.3 + i * 0.15)
		Audio.play("moon.beat", Audio.tone(i), 0.6 + i * 0.1)
		if i == 3 then
			task.delay(0.16, Audio.play, "gather", 0.9, 1.3)
			Audio.duck(0.1, 0.4)
		end
		if i > 2 then -- one after another they go down
			local foe = stage.foes[i == 3 and 1 or #stage.foes]
			if foe ~= stage.main then foe.actor:play("reel") end
		end
	end
	task.wait(0.2)

	-- All that lie around them light up at once, and burst
	swarm:flare(0.1)
	task.wait(0.16)
	FilmKit.impact(stage, center, 16, starred(stage, center))
	for _, foe in stage.foes do
		spire(foe.ground, stage.color, 26, 0.8)
		Effects.burst(foe.ground + up * 2, "starlet", stage.color, 18, 1.3)
	end

	-- Quiet: past the backs of those who lie there one sees how she sinks to the ground, and there is a moon in the sky again. The
	-- last star comes down from it into her hand, and then it shines
	task.wait(0.45)
	Audio.duck(0.6, 1)
	local rest = CFrame.new(through + v3(-1.2, 0, 9))
	eye = through + v3(1.3, 3, -10)
	FilmKit.down(stage.foes)
	for _, foe in stage.foes do foe.actor.pace = 0.65 end -- they won't get up as long as one looks at her
	FilmKit.place(stage, rest, "farewell")
	FilmKit.lamps(stage, rest)
	moon.model.Parent = stage.night
	scene:pan("front", { eye + v3(1.2, 0.8, -2), rest * v3(1.4, 5.4, 0), 42 }, { eye + v3(-0.2, 0.4, 1.5), rest * v3(1.1, 4.9, 0), 29 }, 1.5, STYLE.Sine, DIRECTION.InOut)
	local palm = function() return actor.model.RightHand.Position + up * 0.45 end
	local last = swarm:hang(rest * v3(3.4, 9, 1), 0.62, Vector3.zero)
	for i = 1, 18 do -- what is left of the others rises again, on both sides of her
		local side = i % 2 == 0 and 1 or -1
		swarm:drift(through + v3(side * between(3, 13), between(0.4, 4), between(-3, 14)), between(0.3, 0.6), 2.4, between(1.4, 3))
	end
	task.wait()
	swarm:send(last, palm, 0.85, v3(1.2, 0.5, 0), 1, function(star, place)
		Effects.burst(place, "sparkle", stage.color, 9, 0.13)
		Audio.play("moon.last")
		moon:shine(eye, 0.5)
		Effects.light(place + v3(0, 0.6, -1), stage.color:Lerp(WHITE, 0.6), 3, 11, 1.6) -- on her face
		star.step = function() return palm(), 1, 1.3 end
	end)
	task.wait(1.55)
	for _, foe in stage.foes do foe.actor.pace = nil end
end

---- Nightfall

-- Her bow turns into light, from its lower end to its upper one.
local function dissolve(stage, seconds)
	local bow = stage.unit.actor.model.Weapon
	local spark = Effects.makePart(CFrame.new(bow.StringBottom.WorldPosition), v3(0.3, 0.3, 0.3), seconds + 1.4)
	for _, info in { { "sparkle", stage.color, 0.24, 90 }, { "petal", stage.color:Lerp(WHITE, 0.4), 0.3, 46 } } do
		local dust = Effects.emitter(info[1], info[2], info[3])
		dust.Speed, dust.Lifetime, dust.Acceleration = NumberRange.new(0.3, 1.8), NumberRange.new(0.5, 0.9), v3(-1.5, 4, 0)
		dust.Rate, dust.Enabled = info[4], true
		dust.Parent = spark
		task.delay(seconds, function() dust.Enabled = false end)
	end
	Effects.show(bow, false) -- its string
	Audio.play("shade.dissolve")
	task.spawn(Effects.animate, seconds, function(t)
		spark.Position = bow.StringBottom.WorldPosition:Lerp(bow.StringTop.WorldPosition, t)
		bow.LocalTransparencyModifier = math.clamp(t * 1.5 - 0.35, 0, 1)
	end)
end

-- Long tongues of shadow that rise out of the ground and wind around whoever is coming up.
local function coil(ground, seconds)
	for i = 1, 7 do
		local first, wide, high = i * 2 * math.pi / 7, between(6.2, 8.4), between(12, 19)
		local dark = i % 3 ~= 0
		task.delay((i * 3 % 7) * 0.045, Strokes.ribbon, function(s)
			local turn, out = first + s * 3.6, wide * (1 - 0.5 * s ^ 1.5)
			return ground + v3(math.sin(turn) * out, high * s ^ 1.35, math.cos(turn) * out)
		end, dark and SHADOW or VIOLET, dark and 1.1 or 0.5, seconds, { long = 0.5, soft = VIOLET, glow = dark and 0 or 0.4, clear = dark and 0.1 or 0.15 })
	end
end

-- The impact frames of her new body: light bursts from its halo over everyone. wait: how far her arms still are from being
-- wide open, in seconds.
local function unveil(stage, wait, looks)
	local giant = stage.unit.actor
	giant:skip(wait)
	ImpactFrames.play(stage, giant.halo:middle(), { pattern = "rays", looks = looks })
end

function Celeste.special(stage)
	local scene, unit = stage.scene, stage.unit
	local actor = unit.actor
	local night = Colors(unit.def.forms.Nocturne)
	task.delay(0.3, dissolve, stage, 0.6)
	FilmKit.opening(stage, "goodbye", { line = FAREWELL, night = night, view = { { v3(-2.3, -0.4, -4.6), v3(0.5, -0.2, 0), 44 }, { v3(-1.6, -0.2, -4), v3(0.45, -0.16, 0), 38 } } }) -- 1.05 s
	stage.color, stage.deep = night.color, night.deep

	-- A window of glass opens behind her, and its lights go out one after another
	actor:play("curl", true)
	scene:pan("front", { near(stage, 2.6, 2.4, -8.4), near(stage, 0, 3.9, 0), 58 }, { near(stage, 1.2, 4, -7.8), near(stage, 0, 5.1, 0), 54 }, 1.6, STYLE.Quad)
	ScreenFx.mood({ TintColor = Color3.fromRGB(176, 150, 235), Brightness = -0.2, Contrast = 0.2, Saturation = -0.45 }, 1.2)
	Audio.play("shade.window")
	Audio.duck(0, 1.3) -- the music goes out with the lights
	local holder = Effects.makePart(unit.home, Vector3.one, 3)
	local window = RoseWindow.open(CFrame.lookAt(near(stage, 0, 5.2, 1.6), near(stage, 1.2, 3.4, -7)), 9, 0.45, 1.5, holder)
	local heart = scene:chest(unit)
	for i = 1, 8 do
		window:light(1 - i / 8, 0.15)
		Audio.play("shade.light", Audio.tone(8 - i))
		Effects.burst(near(stage, between(-3, 3), between(4, 7.5), 1.2), "shard", VIOLET, 3, 0.4)
		task.wait(0.14)
	end

	-- She becomes a shadow, and the shadow sinks into the ground
	actor.outline.FillColor = SHADOW
	Effects.tween(actor.outline, 0.26, { FillTransparency = 0 })
	Audio.play("shade.sink")
	task.wait(0.32)
	Effects.burst(heart, "glow", VIOLET, 20, 0.9)
	holder:Destroy()
	stage.transform()
	Effects.show(actor.model.Weapon, true) -- she will have her bow again when she comes back, and its string
	actor.model.Weapon.LocalTransparencyModifier = 0
	actor.outline.FillTransparency = 1
	scene:solo(nil)

	-- Behind the team the ground opens. Everybody turns around, and she rises before them
	local giant = unit.actor
	local line = middle(stage.allies)
	local below = giant.anchor.Position
	FilmKit.attend(stage, "gaze")
	giant:emerge(1.5)
	Effects.show(giant.body.things, false) -- her lantern and scales would stand before her
	scene:pan("front", { line + v3(6, 1.5, -9.5), line + v3(0, 3.4, 6), 60 }, { line + v3(4.4, 1.3, -12.5), line + v3(0, 13.4, 6), 68 }, 1.5, STYLE.Quad)
	ScreenFx.mood({ TintColor = Color3.fromRGB(214, 192, 255), Brightness = -0.02, Contrast = 0.1, Saturation = 0 }, 0.3)
	Effects.sigil(below + up * 0.2, VIOLET, 34, 1.8)
	Effects.light(below + up * 6, VIOLET, 4, 50, 1.6) -- it comes out of the ground
	coil(below, 1.05)
	Audio.play("chain.rise")
	for i = 1, 10 do task.delay(0.7 + i * 0.042, Audio.play, "shade.light", Audio.tone(i)) end -- in her halo they come back
	for i = 1, 4 do
		task.wait(0.29)
		FilmKit.shake(0.35 + i * 0.1)
		Audio.play("chain.quake", 1 - i * 0.05, 0.4 + i * 0.15)
	end

	-- Her arms open over everyone
	Audio.play("chain.unveil")
	unveil(stage, 0.3)
	FilmKit.recoil(stage, "gale", 1)
	Effects.shockwave(below + up * 0.3, VIOLET, 60, 0.9)
	Effects.burst(giant.halo:middle() + v3(0, 0, 2), "shard", VIOLET, 30, 2.2, -4)
	FilmKit.shake(1.2)
	task.wait(0.4)
	local head = giant:headPosition()
	ScreenFx.title(giant.def, giant.def.name, 1.05)
	scene:pan("front", { head + v3(-17, -9, -15), head + v3(-0.5, 0.5, 0), 60 }, { head + v3(-4, -7, -21), head + v3(0, 0.5, 0), 55 }, 1.5, STYLE.Quad)
	Effects.burst(head + v3(-7, 3, -10), "shard", VIOLET, 9, 0.9, -2) -- between her and the camera
	task.wait(1.35)
end

---- The same moves with the films off, right after a cut-in. ready: what she does behind it

Celeste.quick = { ready = {} }

-- She raises her bow to the sky above them
function Celeste.quick.ready.ultimate(stage)
	local unit = stage.unit
	unit.actor:play("skyDraw", true)
	unit.actor.archer:draw(middle(stage.foes) + up * 30 - unit.spot * v3(0, 4.7, 0), 0.5)
	Audio.play("bow.draw")
end

function Celeste.quick.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	local center = middle(stage.foes)
	local from, above = release(stage), center + up * 21
	Effects.arrow(from, above, stage.color, 0.16, 1.5)
	task.delay(0.14, Audio.play, "bow.open")
	task.delay(0.3, Audio.play, "gather", 0.9, 1.3)
	task.delay(0.45, unit.actor.rest, unit.actor)
	local spot = unit.spot
	scene:pan("behind", { spot * v3(7.4, 4, 10), center + v3(-1, 9, 0), 58 }, { spot * v3(6, 4.6, 8.6), center + v3(-2, 6, 0), 50 }, 0.8, STYLE.Quad)
	Effects.sigil(above, stage.color, 30, 0.8)
	task.delay(0.14, Effects.burst, above, "star", stage.color, 1, 1.3)
	local swarm = Stardust.new(scene.folder)
	task.delay(3, swarm.destroy, swarm)
	starfall(stage, swarm, center, 60, 0.45)
	task.wait(0.7)
	swarm:flare(0.08)
	task.wait(0.1)
	FilmKit.impact(stage, center, 13, starred(stage, center))
	for _, foe in stage.foes do Effects.burst(foe.ground + up * 2, "starlet", stage.color, 12, 1.2) end
	task.wait(0.4)
end

function Celeste.quick.special(stage)
	local scene, unit = stage.scene, stage.unit
	Effects.burst(scene:chest(unit), "puff", SHADOW, 12, 0.9)
	ScreenFx.flash(SHADOW, 0.35, 0.85)
	stage.transform()
	unit.actor:emerge(0.8)
	scene:cameraAllies()
	Audio.play("chain.rise", 1.2)
	task.wait(0.45)
	Audio.play("chain.unveil")
	unveil(stage, 1, { "dark", "bright" })
	FilmKit.shake(1)
	Effects.shockwave(unit.actor.anchor.Position + up * 0.3, VIOLET, 50, 0.8)
	stage.land()
	task.wait(0.6)
end

return Celeste
