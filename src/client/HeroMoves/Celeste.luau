-- How Celeste fights: arrows of light, the fall of a dead moon, and the night she turns into. FilmKit explains stage.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Images = require(Shared.Data.Images)
local Audio = require(script.Parent.Parent.Audio)
local DeadMoon = require(script.Parent.Parent.DeadMoon)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local ImpactFrames = require(script.Parent.Parent.ImpactFrames)
local Moves = require(script.Parent.Parent.Moves)
local RoseWindow = require(script.Parent.Parent.RoseWindow)
local ScreenFx = require(script.Parent.Parent.ScreenFx)
local Stardust = require(script.Parent.Parent.Stardust)
local UIKit = require(script.Parent.Parent.UIKit)

local Celeste = {}

local up, v3 = Vector3.yAxis, Vector3.new
local WHITE = Color3.new(1, 1, 1)
local NIGHT_TOP, NIGHT_LOW = Color3.fromRGB(38, 28, 104), Color3.fromRGB(132, 58, 142)
local VIOLET, SHADOW, DUST = Color3.fromRGB(170, 90, 220), Color3.fromRGB(38, 20, 58), Color3.fromRGB(214, 204, 240)
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local random = Random.new()
local near, middle, scatter = FilmKit.near, FilmKit.middle, FilmKit.scatter

local function between(low, high) return random:NextNumber(low, high) end

-- Lets the arrow go, with a flash and a ring of light at the bow, small enough that her face can still be seen. Returns where
-- it starts.
local function release(stage)
	local archer = stage.unit.actor.archer
	local place = archer:release()
	local from = place.Position
	Effects.burst(place * v3(0, 0, -1.2), "star", stage.color, 1, 0.13)
	Effects.burst(from, "sparkle", stage.color, 8, 0.4)
	local ring, labels = Effects.picture(place * CFrame.new(0, 0, -0.6), 1, Images.ring, stage.color:Lerp(WHITE, 0.3), 3, 0.4)
	Effects.tween(ring, 0.34, { Size = v3(6, 6, 0.05), CFrame = place * CFrame.new(0, 0, -1.8) }, STYLE.Quint)
	for _, label in labels do Effects.tween(label, 0.34, { ImageTransparency = 1 }) end
	Audio.play("whoosh", 1.5)
	Audio.play("sparkle", 1.7)
	return from
end

-- While she draws: a circle of signs opens in front of the bow, and light gathers in it. When the arrow goes through, it
-- bursts open. place: its middle, looking along the arrow. calm: without the light, which is too bright for a night.
local function charge(stage, place, size, seconds, calm)
	local circle, labels = Effects.picture(place, size * 0.2, Images.sigil, stage.color, 2.6, seconds + 0.4)
	Effects.tween(circle, seconds * 0.7, { Size = v3(size, size, 0.05) }, STYLE.Back)
	for i, label in labels do
		label.ImageTransparency = 1
		Effects.tween(label, seconds * 0.4, { ImageTransparency = 0.1 })
		Effects.tween(label, seconds + 0.35, { Rotation = i == 1 and 150 or -150 }, STYLE.Quad, DIRECTION.In)
		task.delay(seconds, Effects.tween, label, 0.25, { ImageTransparency = 1 })
	end
	task.delay(seconds, Effects.tween, circle, 0.3, { Size = v3(size, size, 0.05) * 1.7 }, STYLE.Quint)
	if not calm then Effects.gather(place.Position, stage.color, size, seconds) end
end

-- Arrows of light falling on the foes and the ground around them, over some seconds. marks: who every third one hits, in turn.
local function rain(stage, center, count, seconds, height, marks)
	local here = stage.unit.spot.Position
	marks = marks or stage.foes
	for i = 1, count do
		local foe = i % 3 == 0 and marks[(i // 3) % #marks + 1]
		local spot = foe and foe.ground + v3(between(-1, 1), 1.5, between(-1, 1)) or scatter(center, 11)
		-- Not on herself, nor between her and the camera, which looks over her right shoulder
		if spot.X > here.X - 5 and spot.Z > here.Z - 5 then spot = center * 2 - spot end
		task.delay(i / count * seconds, function()
			Effects.arrow(spot + v3(between(-4, 4), height, between(4, 9)), spot, stage.color, 0.26, 1.3)
			task.wait(0.26)
			Effects.burst(spot, "sparkle", stage.color, 4, 0.8)
			if i % 2 == 0 then Effects.shockwave(spot + up * 0.15, stage.color, 5, 0.35) end
			if i % 7 == 0 then Audio.play("hit", between(1.5, 1.9)) end
		end)
	end
end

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

	-- A long step towards the camera while she draws
	scene:pan("front", { spot * v3(6.8, 3.4, -4.4), spot * v3(0, 3.7, 0), 50 }, { spot * v3(4.5, 4.5, -5.8), spot * v3(0.2, 4.7, -2), 40 }, 0.6, STYLE.Quad)
	local hit = unit.actor:play("shot")
	task.wait(0.18)
	Effects.burst(spot * v3(0.2, 0.3, 0.4), "puff", DUST, 4, 0.35)
	charge(stage, spot * CFrame.new(0.35, 4.75, -4), 3.2, hit - 0.18)
	task.wait(hit - 0.18)
	local from = release(stage)
	FilmKit.shake(0.25)
	local target = scene:chest(main)
	Effects.arrow(from, target, stage.color, 0.3, 1.4)
	task.wait(0.11)
	scene:cameraStrike(unit, main)
	task.wait(0.19)
	Audio.play("hit", 0.7)
	ImpactFrames.play(stage, target, { pattern = "pierce", looks = { "dark", "bright" }, from = from, struck = { main } })
	stage.land()
	FilmKit.shake(0.5)
	task.wait(0.32)
end

---- Arrow Rain

function Celeste.skill(stage)
	local scene, unit = stage.scene, stage.unit
	local center = middle(stage.foes)
	ScreenFx.nameplate(unit.def, stage.name, 0.38)
	Moves.flourish(stage)

	-- She whirls up into the air, the camera flies ahead of her, and she shoots into the sky
	local spot = unit.spot
	scene:setActive(nil)
	scene:look("front", spot * v3(8.4, 5.6, -5), spot * v3(0, 2.8, 0.7), 48)
	local hit = unit.actor:play("leap")
	task.wait(0.15)
	scene:look("front", spot * v3(7.6, 12.6, -2.9), spot * v3(0, 10.4, 0.4), 52, 0.42, STYLE.Quad)
	Effects.shockwave(spot * v3(0, 0.2, 0), stage.color, 14)
	Effects.burst(spot * v3(0, 0.4, 0), "puff", DUST, 7, 0.6)
	Effects.burst(spot * v3(0, 1, 0), "sparkle", stage.color, 16, 0.9)
	Audio.play("whoosh", 1.1)
	task.wait(0.2)
	charge(stage, CFrame.lookAlong(spot * v3(0.3, 13.8, -2.2), spot:VectorToWorldSpace(v3(0, 1.6, -1))), 3.2, hit - 0.35)
	task.wait(hit - 0.35)
	local from = release(stage)
	local above = center + v3(0, 30, 2)
	Effects.arrow(from, from + (above - from).Unit * 40, stage.color, 0.3, 1.5)
	task.wait(0.16)

	-- It opens above them and falls as a hundred, while she comes down again in front of the camera
	scene:pan("behind", { spot * v3(7.4, 4.4, 10), center + v3(-1, 10.5, 0), 60 }, { spot * v3(6, 4.8, 8.6), center + v3(-2, 6, 0), 50 }, 1, STYLE.Quad)
	Effects.sigil(above - up * 8, stage.color, 30, 0.9)
	Effects.burst(above - up * 8, "star", stage.color, 1, 1.4)
	Audio.play("chimes", 1.4)
	local marks = { stage.main, stage.main }
	for _, foe in stage.foes do table.insert(marks, foe) end
	rain(stage, center, 40, 0.75, 22, marks)
	task.delay(0.23, Effects.burst, spot * v3(0, 0.3, 0), "puff", DUST, 5, 0.5) -- she lands
	task.wait(0.55)
	Audio.play("boom", 1.5)
	ImpactFrames.play(stage, center + up * 4, pelted(stage, center))
	Effects.light(center + up * 6, stage.color, 2, 34, 0.7)
	stage.land()
	FilmKit.shake(0.9)
	task.wait(0.6)
end

---- Starfall Requiem

local MOON, MOON_SIZE = v3(4, 31, -84), 58 -- where the dead moon hangs, seen from where she stands, and how big it is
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
				if i % 2 == 0 then Effects.burst(place, "sparkle", star.color, 2, foe and 0.45 or 0.3) end
				if i % 5 == 0 then Effects.shockwave(v3(place.X, center.Y + 0.15, place.Z), star.color, 5, 0.35) end
				if i % 7 == 0 then Audio.play("hit", between(1.5, 1.9), 0.7) end
				swarm:hop(star, v3(speed.X * 0.06 + between(-7, 5), between(8, 16), between(-4, 6)), center.Y + 0.45, i % 3 > 0)
			end)
		end)
	end
end

-- The impact frames of it: little stars with tails go down on everyone, seen from close by.
local function starred(stage, center)
	return {
		pattern = "stars", from = center + CAST, struck = stage.foes,
		view = { center + v3(9, 1.6, 13), center + v3(0, 5.2, 0), 56 },
	}
end

function Celeste.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	local actor = unit.actor
	local center = middle(stage.foes)
	FilmKit.dusk(stage)
	FilmKit.opening(stage, "vow") -- 1.05 s

	-- She stands in a night high above the clouds, before a moon that has lost its light
	local sky = scene.CENTER + up * 900
	FilmKit.night(stage, sky, NIGHT_TOP, NIGHT_LOW)
	FilmKit.clouds(stage, sky)
	local moonAt = sky + MOON
	local moon, swarm = DeadMoon.new(moonAt, MOON_SIZE, stage.color:Lerp(stage.deep, 0.6), stage.night), Stardust.new(stage.night)
	swarm:prepare(60)
	local stand = CFrame.new(sky)
	FilmKit.lamps(stage, stand)
	scene:put(unit, stand)
	actor:rest()
	Effects.sigil(sky + up * 0.05, stage.color, 12, 3.6).Parent = stage.night
	ScreenFx.flash(WHITE, 0.4, 0.8)
	actor:play("reach", true)
	scene:pan("behind", { sky + v3(3.6, 2.6, 12.5), sky + v3(1.4, 21, -80), 62 }, { sky + v3(2.4, 3.2, 9.2), sky + v3(2, 23, -80), 56 }, 1.15, STYLE.Quad)
	Audio.play("chimes", 0.6)
	task.wait(0.95)

	-- The bow, and little stars that gather on the arrow
	local aim = (moonAt - (sky + up * 5)).Unit
	scene:pan("front", { stand * v3(6.4, 4, -5), stand * v3(0, 4.6, -0.8), 52 }, { stand * v3(5.4, 6.3, -6.4), stand * v3(0.2, 5.2, -1.5), 43 }, 1.15, STYLE.Quad)
	actor:play("skyDraw", true)
	actor.archer:draw(aim, 0.95)
	local tip = stand * v3(0.3, 4.7, -0.4) + aim * 2.9
	task.delay(0.3, charge, stage, CFrame.lookAlong(tip, aim), 3, 0.8, true)
	for i = 1, 16 do -- none of them comes from where the camera is
		local out = CFrame.fromAxisAngle(aim, i * 2.4) * (stand.RightVector * -1 + aim * between(-0.4, 0.8))
		task.delay(0.15 + i * 0.04, function() swarm:shoot(tip + out.Unit * between(4, 7), tip, between(0.2, 0.34), 0.36) end)
	end
	Audio.play("sparkle", 0.8)
	task.wait(1.1)
	ScreenFx.speedLines(stage.color:Lerp(WHITE, 0.5), 0.3)
	local from = release(stage)
	FilmKit.shake(0.8)
	Effects.shockwave(stand * v3(0, 0.3, 0), stage.color, 26)

	-- The camera flies behind the arrow, until the moon fills the picture
	local hit = moonAt + (from - moonAt).Unit * MOON_SIZE * 0.49
	local way, beside = (hit - from).Unit, v3(3, 2.2, 0)
	Effects.arrow(from, hit, stage.color, 0.42, 2.4)
	scene:pan("behind", { from - way * 8 + beside, moonAt, 70 }, { hit - way * 17 + beside, moonAt, 62 }, 0.42, STYLE.Linear)
	task.wait(0.42)

	-- It goes in. Cracks run over the whole moon, and it shines once more
	Effects.burst(hit - way, "star", stage.color, 1, 2)
	Effects.burst(hit - way, "sparkle", stage.color, 16, 2.2)
	ScreenFx.flash(stage.color:Lerp(WHITE, 0.5), 0.3, 0.5)
	Audio.play("ice", 0.7)
	for i = 0, 2 do task.delay(i * 0.2, FilmKit.shake, 0.9 + i * 0.3) end
	local far = moonAt + (sky + v3(9, 12, 0) - moonAt).Unit * MOON_SIZE * 1.28
	scene:pan("behind", { hit - way * 17 + beside, moonAt, 62 }, { far, moonAt, 58 }, 0.7, STYLE.Quint)
	moon:crack(hit, 0.65)

	-- It breaks, and every piece of it becomes a tiny star
	Audio.play("boom", 0.8)
	moon:open()
	ImpactFrames.play(stage, moonAt, { pattern = "shatter", from = from, things = { [moon.model] = "others" }, view = { sky + v3(3.2, 5, 14), sky + v3(1.6, 14, -40), 58 } })
	Audio.play("chimes", 1.2)
	FilmKit.shake(2)
	ScreenFx.flash(WHITE, 0.5, 0.8)
	scene:pan("behind", { sky + v3(0.6, 5.6, 18), sky + v3(1.5, 24, -60), 64 }, { sky + v3(-0.6, 4.4, 24), sky + v3(2, 28, -60), 68 }, 1.2, STYLE.Quint)
	local wave, labels = Effects.picture(CFrame.lookAt(moonAt, sky + v3(4, 26, 20)), MOON_SIZE * 0.7, Images.ring, stage.color, 3, 0.8)
	Effects.tween(wave, 0.75, { Size = v3(MOON_SIZE * 4, MOON_SIZE * 4, 0.05) }, STYLE.Quint)
	for _, label in labels do Effects.tween(label, 0.7, { ImageTransparency = 1 }) end
	Effects.burst(moonAt, "sparkle", stage.color, 60, 7)
	local stars = {}
	moon:burst(1.15, function(place, piece)
		table.insert(stars, swarm:hang(place, piece.crumb and between(1.6, 2.8) or between(3.4, 5.4), piece.way * between(2, 6)))
		if piece.crumb then return end
		Effects.burst(place, "star", stage.color, 1, 0.6)
		if #stars % 6 == 0 then Audio.play("sparkle", 1 + #stars * 0.006, 0.6) end
	end)

	-- She turns around and points, and all of them follow her hand
	local turned = stand * CFrame.new(0, 0, 36) * CFrame.Angles(0, math.pi, 0) -- behind the camera, where nobody sees how she gets there
	local eye = turned * v3(1.5, 4.2, -5)
	actor:play("decree", true, true)
	scene:put(unit, turned)
	FilmKit.lamps(stage, turned)
	FilmKit.settle()
	ScreenFx.flash(stage.color:Lerp(WHITE, 0.6), 0.25, 0.5)
	scene:pan("behind", { eye, turned * v3(-0.4, 5.5, 0), 50 }, { turned * v3(1.8, 3.9, -6.2), turned * v3(-0.4, 5.6, 0), 54 }, 0.8, STYLE.Quad)
	task.wait(0.24)
	Audio.play("whoosh", 0.8)
	ScreenFx.speedLines(stage.color:Lerp(WHITE, 0.6), 0.45)
	for i, star in stars do -- past the camera on both sides
		local side = i % 2 == 0 and 1 or -1
		local goal = eye + (eye - star.spot).Unit * 5 + turned.RightVector * side * between(4.5, 11) + up * between(-1, 6)
		task.delay(between(0, 0.22), swarm.send, swarm, star, goal, between(0.34, 0.5), v3(side * between(0, 9), between(-4, 8), 0), 0.16)
	end
	task.wait(0.54)

	-- They fall on the battlefield
	scene:put(unit, unit.home)
	actor:rest()
	for _, item in stage.night:GetChildren() do
		if item ~= swarm.folder then item:Destroy() end
	end
	FilmKit.night(stage, scene.CENTER, NIGHT_TOP, NIGHT_LOW)
	ScreenFx.flash(WHITE, 0.35, 0.9)
	scene:pan("behind", { center + v3(14.5, 3, 18), center + v3(-2.4, 9.8, 0), 66 }, { center + v3(12, 4.2, 19.5), center + v3(-0.8, 6.4, 0), 60 }, 1.6, STYLE.Quad)
	local glow = Effects.makePart(CFrame.new(center + v3(-8, 21, -9)), Vector3.one) -- what they throw on everyone
	UIKit.new("PointLight", { Color = stage.color:Lerp(WHITE, 0.45), Brightness = 0.6, Range = 48 }, glow)
	glow.Parent = stage.night
	Effects.sigil(center + up * 0.15, stage.color, 36, 1.8)
	Audio.play("whoosh", 0.6)
	starfall(stage, swarm, center, 100, 1.05)
	for i = 1, 4 do
		task.wait(0.3)
		FilmKit.shake(0.3 + i * 0.15)
		for _, foe in stage.foes do foe.actor:play("hurt") end
		Audio.play("sparkle", 0.9 + i * 0.12)
	end
	task.wait(0.3)

	-- All that lie around them light up at once, and burst
	swarm:flare(0.1)
	task.wait(0.16)
	FilmKit.impact(stage, center, 16, starred(stage, center))
	for _, foe in stage.foes do
		Effects.pillar(foe.ground, stage.color, 5, 50, 0.9, 0.5)
		Effects.burst(foe.ground + up * 2, "starlet", stage.color, 18, 1.3)
	end

	-- Quiet: she sinks to the ground, and the last star comes down into her hand
	task.wait(0.45)
	local rest = CFrame.new(center + v3(3, 0, 27)) -- behind the camera again
	actor:play("farewell", true, true)
	scene:put(unit, rest)
	FilmKit.lamps(stage, rest)
	FilmKit.settle()
	scene:pan("front", { rest * v3(2.8, 5.4, -8), rest * v3(-0.2, 5.2, 0), 50 }, { rest * v3(1.6, 4.5, -6), rest * v3(-0.1, 4.9, 0), 44 }, 1.2, STYLE.Quad)
	local last = swarm:hang(rest * v3(2.4, 9, -2.6), 0.62, Vector3.zero)
	for i = 1, 14 do -- none right above her head
		swarm:drift(rest * v3((i % 2 * 2 - 1) * between(1.8, 8), between(4, 10), between(1, 8)), between(0.25, 0.5), 2.4)
	end
	task.wait()
	swarm:send(last, function() return actor.model.RightHand.Position + up * 0.45 end, 0.85, v3(1.2, 0.5, 0), 1, function(star, place)
		Effects.burst(place, "sparkle", stage.color, 9, 0.13)
		Audio.play("sparkle", 1.6)
		star.step = function() return actor.model.RightHand.Position + up * 0.45, 1, 1.3 end
	end)
	task.wait(1.15)
end

---- Nightfall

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
	FilmKit.dusk(stage)
	FilmKit.opening(stage, "vow") -- 1.05 s

	-- A window of glass opens behind her, and its lights go out one after another
	actor:play("curl", true)
	ScreenFx.mood({ TintColor = Color3.fromRGB(176, 150, 235), Brightness = -0.2, Contrast = 0.2, Saturation = -0.45 }, 1.2)
	scene:pan("front", { near(stage, 2.6, 2.4, -8.4), near(stage, 0, 3.9, 0), 58 }, { near(stage, 1.2, 4, -7.8), near(stage, 0, 5.1, 0), 54 }, 1.7, STYLE.Quad)
	Audio.play("chimes", 0.5)
	local holder = Effects.makePart(unit.home, Vector3.one, 1.75)
	local window = RoseWindow.open(CFrame.lookAt(near(stage, 0, 5.2, 1.6), near(stage, 1.2, 3.4, -7)), 9, 0.5, 1.5, holder)
	local bow = actor.model.Weapon
	Effects.show(bow, false) -- its string. It comes back together with the rest of her
	Effects.tween(bow, 0.7, { LocalTransparencyModifier = 1 })
	Effects.burst(bow.Position, "sparkle", stage.color, 26, 0.8)
	local heart = scene:chest(unit)
	for i = 1, 8 do
		window:light(1 - i / 8, 0.15)
		Effects.burst(near(stage, between(-3, 3), between(4, 7.5), 1.2), "shard", VIOLET, 3, 0.4)
		if i % 3 == 1 then Effects.burst(unit.ground + up, "puff", SHADOW, 4, 0.7) end
		task.wait(0.15)
	end

	-- She becomes a shadow, and the shadow sinks into a lantern
	actor.outline.FillColor = SHADOW
	Effects.tween(actor.outline, 0.3, { FillTransparency = 0 })
	Audio.play("whoosh", 0.4)
	task.wait(0.35)
	Effects.burst(heart, "puff", SHADOW, 12, 0.8)
	Effects.burst(heart, "glow", VIOLET, 30, 1.2)
	ScreenFx.flash(SHADOW, 0.4, 0.8)
	stage.transform()
	actor.outline.FillTransparency = 1
	scene:solo(nil)
	local giant = unit.actor
	giant:emerge(1.7)
	FilmKit.shake(0.6)

	-- Behind the team the ground opens, and she rises
	local line = middle(stage.allies)
	local below = giant.anchor.Position
	ScreenFx.mood({ TintColor = Color3.fromRGB(214, 192, 255), Brightness = -0.02, Contrast = 0.1, Saturation = 0 }, 0.7)
	Effects.sigil(below + up * 0.2, VIOLET, 34, 1.8)
	for i = 0, 2 do task.delay(i * 0.25, Effects.burst, below + up, "puff", SHADOW, 12, 1.8) end
	Audio.play("thunder", 0.5)
	scene:pan("front", { line + v3(7, 1.6, -13), line + v3(0, 4, 6), 58 }, { line + v3(5, 1.2, -15), line + v3(0, 13.5, 6), 66 }, 1.6, STYLE.Quad)
	for i = 1, 4 do
		task.wait(0.3)
		FilmKit.shake(0.35 + i * 0.1)
	end

	-- Her arms open over everyone
	Audio.play("boom", 0.7)
	unveil(stage, 0.35)
	ScreenFx.speedLines(VIOLET, 0.4)
	Effects.shockwave(below + up * 0.3, VIOLET, 60, 0.9)
	for i = 1, 12 do Effects.burst(giant.halo:rim(i / 12), "glow", VIOLET, 5, 1.6) end -- none in front of her empty face
	stage.land()
	task.wait(0.25)
	local head = giant:headPosition()
	ScreenFx.title(giant.def, giant.def.name, 1.05)
	scene:pan("front", { head + v3(-5, -8, -23), head + v3(0, 0.5, 0), 60 }, { head + v3(-3, -6, -19), head + v3(0, 1, 0), 55 }, 1.4)
	task.wait(1.35)
end

---- The same moves with the films off, right after a cut-in. ready: what she does behind it

Celeste.quick = { ready = {} }

-- She raises her bow to the sky above them
function Celeste.quick.ready.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	scene:arrive(unit)
	scene:setActive(nil)
	unit.actor:play("skyDraw", true)
	unit.actor.archer:draw(middle(stage.foes) + up * 30 - unit.spot * v3(0, 4.7, 0), 0.5)
end

function Celeste.quick.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	local center = middle(stage.foes)
	local from, above = release(stage), center + up * 21
	Effects.arrow(from, above, stage.color, 0.16, 1.5)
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
	scene:setActive(nil)
	Effects.burst(scene:chest(unit), "puff", SHADOW, 12, 0.9)
	ScreenFx.flash(SHADOW, 0.35, 0.85)
	stage.transform()
	unit.actor:emerge(0.8)
	scene:cameraAllies()
	Audio.play("thunder", 0.6)
	task.wait(0.45)
	Audio.play("boom", 0.8)
	unveil(stage, 1, { "dark", "bright" })
	FilmKit.shake(1)
	Effects.shockwave(unit.actor.anchor.Position + up * 0.3, VIOLET, 50, 0.8)
	stage.land()
	task.wait(0.6)
end

return Celeste
