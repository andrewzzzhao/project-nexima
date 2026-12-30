-- How Celeste fights: arrows of light, the fall of a dead moon, and the night she turns into. FilmKit explains stage.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Images = require(Shared.Data.Images)
local Audio = require(script.Parent.Parent.Audio)
local Blossoms = require(script.Parent.Parent.Blossoms)
local CameraRig = require(script.Parent.Parent.CameraRig)
local CloudSea = require(script.Parent.Parent.CloudSea)
local DeadMoon = require(script.Parent.Parent.DeadMoon)
local Drape = require(script.Parent.Parent.Drape)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local ImpactFrames = require(script.Parent.Parent.ImpactFrames)
local Moves = require(script.Parent.Parent.Moves)
local Nightfall = require(script.Parent.Parent.Nightfall)
local PaintedFace = require(script.Parent.Parent.PaintedFace)
local ScreenFx = require(script.Parent.Parent.ScreenFx)
local Stardust = require(script.Parent.Parent.Stardust)
local Strokes = require(script.Parent.Parent.Strokes)
local UIKit = require(script.Parent.Parent.UIKit)
local World = require(script.Parent.Parent.World)

local Celeste = {}

local up, v3 = Vector3.yAxis, Vector3.new
local WHITE = Color3.new(1, 1, 1)
local NIGHT_TOP, NIGHT_LOW = Color3.fromRGB(38, 28, 104), Color3.fromRGB(132, 58, 142)
local DUST = Color3.fromRGB(214, 204, 240)
local GOLD = Color3.fromRGB(255, 206, 110)
local SMOKE = { Color3.fromRGB(70, 38, 112), Color3.fromRGB(246, 150, 196) } -- over the ground, and above that
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local random = Random.new()
local middle, scatter = FilmKit.middle, FilmKit.scatter

local function between(low, high) return random:NextNumber(low, high) end

-- Lets the arrow go, with a small flash ahead of the bow and a ring of light that runs before her, so that her face can still be
-- seen. Returns where it starts.
local function release(stage)
	local archer = stage.unit.actor.archer
	local place = archer:release()
	local from = place.Position
	Effects.burst(place * v3(0, 0, -1.6), "star", stage.color, 1, 0.14)
	local ring, labels = Effects.picture(place * CFrame.new(0, 0, -2), 1, Images.ring, stage.color:Lerp(WHITE, 0.3), 3, 0.32)
	Effects.tween(ring, 0.26, { Size = v3(4.6, 4.6, 0.05), CFrame = place * CFrame.new(0, 0, -9) }, STYLE.Quad)
	for _, label in labels do Effects.tween(label, 0.26, { ImageTransparency = 1 }) end
	-- The air that the string throws back at her blows through her hair and her skirt, and the arrow tears petals along
	Drape.gust(stage.unit.actor.model, place.LookVector * -22, 0.9)
	Blossoms.scatter(place, 14, 34, 0.9)
	Audio.hush("bow.draw")
	Audio.play("bow.shoot")
	return from
end

-- While she draws: a circle of signs opens in front of the bow. When the arrow goes through, it bursts open and flies ahead, away
-- from her face. place: its middle, looking along the arrow. calm: without the three sparks that light up on its rim.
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
	for i = 1, calm and 0 or 3 do
		local angle = 0.9 + i * 1.2 -- on the side that is further from her head
		task.delay(seconds * (0.15 + 0.22 * i), Strokes.glint, place * (v3(math.cos(angle), math.sin(angle), 0) * size * 0.47), stage.color, size * 0.26, 0.26)
	end
	task.delay(math.max(0, seconds - 0.5), Audio.play, "gather") -- loudest when the arrow goes
end

-- Arrows of light that stay where they have gone in, until burst() turns them into sparks, or that splinter with leaves = false.
-- recall() lets the ones in the ground fly up again.
local function newArrows(stage)
	local stuck = {}
	local loop = RunService.PreRender:Connect(function()
		for _, one in stuck do
			if one.foe then one.arrow.CFrame = one.place + (one.foe.actor:where("Chest") - one.from) end
		end
	end)
	-- way: where it flies to, foe: the enemy who is hit, if it isn't the ground
	local function shoot(spot, way, seconds, scale, foe, leaves)
		Effects.arrow(spot - way * 26, spot, stage.color, seconds, scale)
		task.wait(seconds)
		if leaves == false or not loop.Connected then return end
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
	-- The rain goes back up: one after another, from the left to the right, they fly to where they came from, each with a note of its
	-- own. wait: seconds until the first one does, apart: until the next one
	local function recall(wait, apart)
		local eye, left = workspace.CurrentCamera.CFrame, {}
		for i = #stuck, 1, -1 do
			if not stuck[i].foe then table.insert(left, table.remove(stuck, i).arrow) end
		end
		local function across(arrow)
			local seen = eye:PointToObjectSpace(arrow.Position)
			return seen.X / -seen.Z
		end
		table.sort(left, function(a, b) return across(a) < across(b) end)
		for i, arrow in left do
			task.delay(wait + (i - 1) * apart, function()
				if i % 2 == 1 then Audio.play("bow.note", Audio.tone(2 + i // 2)) end
				local from, way = arrow.Position, arrow.CFrame.LookVector
				arrow:Destroy()
				Effects.untilCut(Effects.arrow(from, from - way * 46, stage.color, 0.27, 1.4).Parent)
				Effects.burst(from, "sparkle", stage.color, 2, 0.4)
				Effects.burst(from, "petal", stage.color, 2, 0.8)
			end)
		end
	end
	task.delay(5, burst) -- in case the move ends too early
	return shoot, burst, recall
end

-- Where an arrow of a rain flies to: all of them slanting to the same side, and each a little different.
local SLANT = v3(0.34, -1, -0.3)
local function falling() return (SLANT + v3(between(-0.07, 0.07), 0, between(-0.07, 0.07))).Unit end

-- The impact frames of a rain: arrows go through everyone, seen from close by.
local function pelted(stage, center)
	return {
		pattern = "rain", from = center - SLANT * 30, struck = stage.foes,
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
	stage.encore = true
	scene:pan("front", { spot * v3(5.4, 3.7, -5.4), spot * v3(0, 4.1, -0.3), 50 }, { spot * v3(3.7, 4.6, -6.4), spot * v3(0.3, 4.8, -2), 40 }, 0.8, STYLE.Quad)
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
	task.spawn(shoot, target, way, 0.16, 1.4, main)
	Audio.play("bow.pass", 0.9, 1.2)
	task.wait(0.16)
	Audio.play("bow.pierce")
	ImpactFrames.play(stage, target, { pattern = "pierce", looks = { "dark", "bright" }, from = from, struck = { main } })
	main.motion, main.shove, main.unlit = "shoved", 2.4, true -- the impact frames were its flash
	stage.land()
	Effects.spikes(target + way * 1.8, -way, stage.color, 11, 6.5) -- out of its back, where the arrow has gone
	FilmKit.shake(0.6)
	Effects.burst(target, "sparkle", GOLD, 8, 0.5)
	Effects.burst(main.ground + up * 0.3, "puff", DUST, 5, 0.6)
	local seen = (target - workspace.CurrentCamera.CFrame.Position).Unit -- the ring turns to the camera, from its edge it would be a line
	local ring, labels = Effects.picture(CFrame.lookAlong(target - way * 0.6, way + seen), 2, Images.ring, stage.color, 3, 0.4)
	Effects.tween(ring, 0.34, { Size = v3(11, 11, 0.05) }, STYLE.Quint)
	for _, label in labels do Effects.tween(label, 0.34, { ImageTransparency = 1 }) end
	task.delay(0.2, burst)
	task.wait(stage.last and 0.36 or 0.22)
	if stage.last then return end

	-- She lets the bow sink while the wind of the shot settles in her hair and her skirt, and looks at the petal that it has left her
	Drape.gust(unit.actor.model, spot:VectorToWorldSpace(v3(5, 1, 15)), 0.6)
	Blossoms.scatter(spot * CFrame.new(-0.6, 5.2, -2.4) * CFrame.Angles(0, math.pi * 0.8, 0), 9, 5, 1.1)
	scene:pan("behind", { spot * v3(4.7, 4.9, 4.6), spot * v3(-7.7, 3.5, -9.7), 42 }, { spot * v3(4.1, 4.9, 4.1), spot * v3(-7.9, 3.9, -9.9), 37 }, 0.6, STYLE.Quad)
	scene:alone(unit)
	task.wait(0.64)
	scene:cameraBack()
end

---- Arrow Rain

local BETWEEN = { { -4.2, 1.6 }, { 4, 2.2 }, { -11.6, 0.6 }, { 11.4, 1.4 }, { 3.4, 5.4 }, { -5.8, 4.8 }, { 7.6, 4.4 }, { -9, 4.4 }, { 0.4, 3.6 }, { -2.4, 7 }, { 12.6, -2.4 }, { -13, -2 }, { -4.4, -3.4 }, { 4.2, -3.8 } } -- arrows that hit nobody

-- An arrow of the rain that goes into the ground, over a small ring of light. It stays there, but not where it would stand before
-- an enemy in the next picture.
local function strike(stage, shoot, ground, i)
	local way = falling()
	if i % 2 == 0 then Audio.play("bow.pass") end
	shoot(ground, way, 0.15, 1.1, nil, i ~= 5 and i ~= 9)
	if i % 3 == 0 then Audio.play("bow.strike", 1, 0.6) end
	Effects.shockwave(ground, stage.color, 3.4, 0.3)
	Effects.spikes(ground + up * 0.2, way, stage.color, 5, 2.6)
end

function Celeste.skill(stage)
	local scene, unit = stage.scene, stage.unit
	local center = middle(stage.foes)
	ScreenFx.nameplate(unit.def, stage.name, 0.38)
	Moves.flourish(stage)

	-- She whirls up into the air and aims over our heads into the evening sky, seen through the circle of signs. The camera goes up
	-- before her and is never lower than her hem. Dusk falls meanwhile, or nobody would see how her arrows shine
	local spot = unit.spot
	scene:setActive(nil)
	scene:look("front", spot * v3(6, 3.8, -7), spot * v3(0, 3.8, 0), 48)
	scene:alone(unit)
	FilmKit.dusk(stage)
	task.delay(4, FilmKit.daybreak, stage, 0) -- in case there is no cut after it
	local hit = unit.actor:play("leap")
	task.wait(0.1)
	scene:look("front", spot * v3(5.1, 9.6, -6.1), spot * v3(0.1, 10.2, -1.1), 43, 0.4, STYLE.Quad)
	Effects.shockwave(spot * v3(0, 0.2, 0), stage.color, 14)
	Effects.burst(spot * v3(0, 0.4, 0), "puff", DUST, 7, 0.6)
	Audio.play("leap")
	task.wait(0.14)
	Audio.play("bow.draw", 1.2)
	charge(stage, CFrame.lookAlong(spot * v3(0.4, 11, -3.3), spot:VectorToWorldSpace(v3(0, 0.36, -1))), 4.8, hit - 0.24)
	task.wait(hit - 0.24)
	local from = release(stage)
	local above = center + v3(0, 30, 2)
	Effects.arrow(from, from + (above - from).Unit * 40, stage.color, 0.3, 1.5)
	task.wait(0.12)

	-- It opens above them, and the first ones fall, while she comes down again in front of the camera, which sinks with her
	scene:pan("behind", { spot * v3(7.6, 9.2, 10.4), center + v3(-1, 11.5, 0), 60 }, { spot * v3(6.4, 4.8, 9), center + v3(-2, 7, 0), 52 }, 0.55, STYLE.Quad)
	Effects.sigil(above - up * 8, stage.color, 30, 0.8)
	Effects.burst(above - up * 8, "star", stage.color, 1, 1.4)
	Audio.play("bow.open")
	FilmKit.brace(stage.foes)
	local shoot, burst, recall = newArrows(stage)
	for i = 1, #BETWEEN do task.delay((i - 1) / #BETWEEN * 0.6, strike, stage, shoot, center + v3(BETWEEN[i][1], 0.1, BETWEEN[i][2]), i) end
	task.delay(0.23, Effects.burst, spot * v3(0, 0.3, 0), "puff", DUST, 5, 0.5) -- she lands
	task.delay(0.23, Audio.play, "land", 1.1, 0.6)
	task.wait(0.32)

	-- Close by it gets denser and denser. Most of them go into somebody, and each is a blow of its own. Some come down right past
	-- the camera
	local view = pelted(stage, center).view
	scene:pan("behind", { view[1] + v3(1.6, 0.8, 1.8), view[2], view[3] }, view, 0.6, STYLE.Quad)
	for _, foe in stage.foes do scene:cover(scene:chest(foe), 2, 0.62) end -- their outlines would be drawn over the light
	local function pierce(foe, i)
		local wide = foe.height > 8.5 and 2.2 or 1.3
		local goal, way = scene:chest(foe) + v3((i * 0.618 % 1 * 2 - 1) * wide, (i * 0.382 % 1) * 4 - 2, 0.2), falling()
		shoot(goal, way, 0.12, 1.2, foe, i % 2 == 0)
		foe.actor:jolt(0.4)
		if i == 1 then stage.part(foe, 0.09) end -- numbers of later ones would still be there after the cut and hide the large ones
		Effects.spikes(goal, way, stage.color, 4, 2.4)
		FilmKit.shake(0.3)
		if i % 2 == 0 then Audio.play("bow.rain") end
	end
	local marks = {}
	for n, foe in stage.foes do
		task.delay(n * 0.02, pierce, foe, 1) -- first each of them is hit once
		for i = 2, foe == stage.main and 7 or 5 do table.insert(marks, { foe, i }) end
	end
	random:Shuffle(marks)
	for i, mark in marks do task.delay((i / #marks) ^ 0.7 * 0.42 - 0.02, pierce, mark[1], mark[2]) end
	for i = 1, 7 do
		local side = CFrame.lookAt(view[1], view[2]) * v3((i % 2 == 0 and 1 or -1) * between(1.3, 3), between(-0.6, 0.6), -3.4)
		local way = falling()
		task.delay(i * 0.062, Effects.arrow, side - way * 24, side + way * 9, stage.color, 0.15, 1.3)
	end
	task.wait(0.5)
	Audio.play("bow.burst")

	-- And from far away again: her hand sweeps over the field, and as it passes, the arrows in the ground fly back up into the sky. It
	-- stays evening until the next picture, or all this light would be white before a pale one
	scene:pan("behind", { spot * v3(3.7, 5.3, 6.6), center + v3(0, 5.6, 0), 37 }, { spot * v3(3.4, 5.2, 6.6), center + v3(0, 5.3, 0), 36.5 }, 0.8, STYLE.Quad)
	CameraRig.atCut(function() FilmKit.daybreak(stage, 0) end)
	ImpactFrames.play(stage, center + up * 4, pelted(stage, center))
	recall(0.04, 0.034)
	burst()
	Effects.dustRing(center + up * 0.2, 10, 1, 12, SMOKE[1]) -- low, one sees who lies there
	Effects.dustRing(center + up * 0.9, 8.5, 0.7, 8, SMOKE[2])
	stage.numbers = { size = 0.8, wait = 0.06 }
	Effects.light(center + up * 6, stage.color, 2, 34, 0.7)
	for _, foe in stage.foes do foe.unlit = true end -- the impact frames were their flash
	stage.land()
	FilmKit.shake(0.9)
	task.wait(0.5)
end

---- Starfall Requiem

local MOON, MOON_SIZE = v3(4, 31, -84), 58 -- where the dead moon hangs, seen from where she stands, and how big it is
local NEW_MOON = v3(20, 23, 96) -- where there is one again in the end, seen from the gap between the foes
local CAST = v3(-27, 36, 6) -- from where the stars fall that become of it, seen from whom they hit

-- Stars fall on the foes and on the ground around them, over some seconds: more and more of them, and bigger and bigger ones. Some
-- go out when they hit, the others jump off and stay there. biggest: how big the last ones are. Later on only every second one falls,
-- but larger, without sparks of its own, and it hardly jumps: or the picture would flicker right before the great blow.
local function starfall(stage, swarm, center, count, seconds, biggest)
	for i = 1, count do
		local late = i > count * 0.35
		if late and i % 2 == 1 then continue end
		local foe = i % 5 < math.min(3, #stage.foes) and stage.foes[random:NextInteger(1, #stage.foes)] -- one alone would vanish behind all of them
		local spot = scatter(center, 14)
		if spot.X > center.X + 3 and spot.Z > center.Z + 4 then spot = center * 2 - spot end -- there it would hide everything
		spot += up * 0.4
		if foe then spot = stage.scene:chest(foe) + v3(between(-1.5, 1.5), between(-2.6, 2.2), between(0.4, 1.6)) end
		local from = spot + CAST * between(0.85, 1.15) + v3(between(-5, 5), between(-4, 4), between(-6, 6))
		task.delay((i / count) ^ 0.75 * seconds, function()
			local size = between(0.9, 1.6) * (late and 1.2 or 1)
			swarm:shoot(from, spot, size + (biggest / 1.6 - 1) * size * (i / count) ^ 1.5, between(0.42, 0.56), function(star, place, speed)
				if foe then foe.actor:jolt(0.3) end
				if i % 2 == 0 and not late then Effects.burst(place, "sparkle", star.color, 2, foe and 0.45 or 0.3) end
				if i % (late and 20 or 5) == 0 then Effects.shockwave(v3(place.X, center.Y + 0.15, place.Z), star.color, 5, 0.35) end
				if i % 4 == 0 then Audio.play("moon.drop") end
				swarm:hop(star, v3(speed.X * 0.06 + between(-7, 5), between(8, 16), between(-4, 6)) * (late and 0.35 or 1), center.Y + 0.45, i % 3 > 0)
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
		pattern = "stars", looks = { "vivid", "bright" }, from = center + CAST, struck = stage.foes, light = 0.25,
		view = { center + v3(9, 1.6, 13), center + v3(0, 5.2, 0), 56 },
	}
end

function Celeste.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	local actor = unit.actor
	local center = middle(stage.foes)
	local through = center + v3(gap(stage.foes, center), 0, 0)
	-- 1.05 s: a vow, spoken with her eyes shut. She looks up in the middle of it. With all of the light her hair would be white
	CameraRig.atCut(function() World.eclipse(0.5, 0, 1, 0.1) end)
	task.delay(0.12, PaintedFace.speak, actor.model, unit.def.line, 0.84)
	task.delay(0.3, PaintedFace.wake, actor.model)
	FilmKit.opening(stage, "vow", { lit = 0.2 })

	-- She stands in a night high above the clouds, before a moon that has lost its light
	local sky = scene.CENTER + up * 900
	local moonAt, stand = sky + MOON, CFrame.new(sky)
	local moon, swarm, clouds, glow
	FilmKit.sweep(stage, function()
		FilmKit.night(stage, sky, NIGHT_TOP, NIGHT_LOW)
		clouds = CloudSea.new(stage.night, sky)
		moon, swarm = DeadMoon.new(moonAt, MOON_SIZE, stage.color:Lerp(stage.deep, 0.6), stage.night), Stardust.new(stage.night)
		swarm:prepare(60)
		FilmKit.lamps(stage, stand)
		scene:put(unit, stand)
		actor:rest(0.05)
		Drape.gust(actor.model, v3(-7, 0, 2), 4) -- it is windy up there
		Effects.sigil(sky + up * 0.05, stage.color, 12, 3.6).Parent = stage.night
		actor:play("reach", true)
		scene:look("front", stand * v3(5, 5, -5), stand * v3(0.1, 4.9, -0.9), 45) -- the sky on that side gets its stars, too, before one sees it
		FilmKit.settle()
		scene:pan("behind", { sky + v3(3.2, 3.4, 18), sky + v3(2.8, 20.3, -80), 44 }, { sky + v3(2.2, 3.6, 15.6), sky + v3(3, 20.6, -80), 42 }, 1.05, STYLE.Quad)
	end)
	Audio.play("moon.night")
	task.wait(0.55)

	-- She raises her bow, and little stars gather on the arrow. The cut comes in the middle of it
	local aim = (moonAt - (sky + up * 5)).Unit
	local tip = stand * v3(0.3, 4.7, -0.4) + aim * 2.9
	actor:play("skyDraw", true)
	actor.archer:draw(aim, 1.1)
	Audio.play("bow.draw", 0.8, 1.2)
	task.wait(0.37) -- the bow is beside her face then
	local eye = stand * v3(3.7, 5.9, -4.6)
	scene:pan("front", { stand * v3(5, 5, -5), stand * v3(0.1, 4.9, -0.9), 45 }, { eye, stand * v3(0.1, 5.1, -0.9), 38 }, 0.66, STYLE.Quad)
	local view = CFrame.lookAt(eye, tip)
	for i = 1, 22 do -- from all around, and none from where the camera is
		local out = view.RightVector * math.cos(i * 2.4) + view.UpVector * math.sin(i * 2.4) + view.LookVector * between(0.1, 0.6)
		task.delay(i * 0.034, function() swarm:shoot(tip + out.Unit * between(3.5, 6), tip, between(0.2, 0.36), 0.34) end)
	end
	local gleam = UIKit.new("PointLight", { Color = stage.color:Lerp(WHITE, 0.45), Brightness = 0.2, Range = 11 }, Effects.makePart(CFrame.new(tip:Lerp(eye, 0.35)), Vector3.one, 1.1)) -- on her face, from what gathers there
	Effects.tween(gleam, 0.6, { Brightness = 0.6 })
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

	-- It goes in. Cracks of light run from there over the whole moon, past the camera, which falls back before them
	Effects.burst(hit - way, "star", stage.color, 1, 1.4)
	Effects.burst(hit - way, "sparkle", stage.color, 16, 2.2)
	for i = 0, 2 do
		task.delay(i * 0.2, FilmKit.shake, 1.5 + i * 0.3)
		task.delay(i * 0.2, Audio.play, "moon.crack", 1 - i * 0.08, 0.8 + i * 0.15)
	end
	local far = moonAt + (sky + v3(9, 12, 0) - moonAt).Unit * MOON_SIZE * 1.28
	scene:pan("behind", { hit - way * 17 + beside, moonAt, 62 }, { far, moonAt, 58 }, 0.6, STYLE.Quad)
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
	clouds:light(0.7)
	Effects.burst(moonAt, "sparkle", stage.color, 60, 7)
	Effects.burst(moonAt, "puff", SMOKE[2]:Lerp(NIGHT_TOP, 0.3), 14, 3.6)
	local count = 0
	task.delay(0.3, Effects.slow, 0, 0.1) -- for a moment all of it stands still in the air
	moon:burst(0.86, function(place, piece)
		count += 1
		swarm:hang(place, piece.crumb and between(1.6, 2.8) or between(3.4, 5.4), Vector3.zero)
		if piece.crumb then return end
		Effects.burst(place, "star", stage.color, 1, 0.6)
		if count % 9 == 0 then Audio.play("moon.star", Audio.tone(count // 9 % 10)) end
	end, back, sky + up * 3.6)

	-- She turns around and lifts her hand, and the stars rise with it. They stop when it does, and when it falls all of them fly the
	-- way it shows, side by side
	local turned = stand * CFrame.new(0, 0, 36) * CFrame.Angles(0, math.pi, 0) -- behind the camera, where nobody sees how she gets there
	actor:play("decree", true, true)
	FilmKit.settle(function() scene:put(unit, turned) end)
	FilmKit.lamps(stage, turned, 1, 0.8)
	scene:pan("behind", { turned * v3(1.7, 3.8, -6), turned * v3(-0.5, 5.6, 0), 54 }, { turned * v3(1.9, 3.5, -7), turned * v3(-0.9, 5.4, 0), 57 }, 0.84, STYLE.Quad)
	swarm:float(v3(-3, 17, 0))
	Audio.play("gather", 1.1, 0.8)
	task.wait(0.28)
	swarm:stop()
	Audio.duck(0.1, 0.16)
	task.wait(0.12)
	Audio.play("moon.swarm")
	ScreenFx.speedLines(stage.color:Lerp(WHITE, 0.6), 0.35)
	Drape.gust(actor.model, turned:VectorToWorldSpace(v3(-9, 1, -6)), 1.2)
	swarm:stream(v3(0.62, -0.36, 0.7) * 190, 0.4, 0.16)
	for i = 0, 1 do -- their light runs over her face. Only a little of it, or her hair would be white
		task.delay(0.05 + i * 0.19, function()
			local lamp = Effects.makePart(CFrame.new(turned * v3(5, 8.5, -3.5)), Vector3.one, 0.2)
			UIKit.new("PointLight", { Color = stage.color:Lerp(WHITE, 0.25), Brightness = 0.35, Range = 12 }, lamp)
			Effects.tween(lamp, 0.19, { Position = turned * v3(-6, 2.5, -4.5) }, STYLE.Linear)
		end)
	end
	task.wait(0.42)

	-- They fall on the battlefield, more and more of them, and bigger and bigger ones. First one looks up at them from between the
	-- enemies: some rush past the camera
	FilmKit.sweep(stage, function()
		scene:put(unit, unit.home)
		actor:rest(0.05)
		for _, item in stage.night:GetChildren() do
			if item ~= swarm.folder then item:Destroy() end
		end
		FilmKit.night(stage, scene.CENTER, NIGHT_TOP, NIGHT_LOW)
		moon = DeadMoon.new(through + NEW_MOON, 34, stage.color, nil, true) -- for the end

		glow = Effects.makePart(CFrame.new(center + v3(-8, 21, -9)), Vector3.one) -- what they throw on everyone
		UIKit.new("PointLight", { Color = stage.color:Lerp(WHITE, 0.45), Brightness = 0.6, Range = 48 }, glow)
		glow.Parent = stage.night
		Effects.sigil(center + up * 0.15, stage.color, 36, 1.8)
		FilmKit.brace(stage.foes)
		starfall(stage, swarm, center, 160, 1.3, 3)
		eye = through + v3(0.6, 2.6, -6.4)
		local view = CFrame.lookAlong(eye, CAST.Unit)
		for i = 1, 44 do -- the sky is full of them at once, and more and more come
			local off = (view.RightVector * math.cos(i * 2.4) * 1.5 + view.UpVector * math.sin(i * 2.4)) * between(2.2, 4.2)
			local far = i > 18 and 1 or 0.3 + 0.7 * i / 18
			task.delay(math.max(0, i - 18) * 0.017, function()
				swarm:shoot(eye + off * (1 + between(1, 4) * far) + CAST.Unit * 62 * far, eye + off - CAST.Unit * 12, between(1.6, 3.4), 0.05 + 0.28 * far, nil, 0.05)
			end)
		end
		scene:pan("front", { eye, eye + v3(-6, 8.8, 9), 78 }, { eye + v3(-0.3, 0.3, 0.8), eye + v3(-7, 8.6, 9), 71 }, 0.6, STYLE.Quad)
	end)
	FilmKit.shake(0.4)
	Audio.play("moon.beat", Audio.tone(1), 0.7)
	task.wait(0.45)

	-- All three stand in the middle of it
	scene:pan("behind", { center + v3(16.5, 6.5, 21), center + v3(-3.4, 8.6, 0), 62 }, { center + v3(15, 5.6, 19.5), center + v3(-2.2, 7, 0), 58 }, 0.4, STYLE.Quad)
	FilmKit.shake(0.7)
	Audio.play("moon.beat", Audio.tone(2), 0.85)
	task.wait(0.35)

	-- Close by, one of them can't look any longer. All that lie around them light up at once, and burst
	local dazzled = stage.main
	for _, foe in stage.foes do if foe.def.id == "DriftShade" then dazzled = foe end end
	local high = dazzled.height
	dazzled.actor:play("dazzled", true)
	scene:pan("behind", { dazzled.ground + v3(0.5, 0.86, 1.3) * high, dazzled.ground + up * high * 0.74, 44 }, { dazzled.ground + v3(0.44, 0.8, 1.15) * high, dazzled.ground + up * high * 0.76, 41 }, 0.5, STYLE.Quad)
	FilmKit.shake(0.9)
	Audio.play("moon.beat", Audio.tone(3), 1)
	task.delay(0.12, Audio.play, "gather", 0.9, 1.3)
	Audio.duck(0.1, 0.4)
	task.wait(0.3)
	swarm:flare(0) -- they only get brighter, until the white picture
	task.wait(0.14)
	scene:pan("behind", { center + v3(13, 4.6, 19), center + v3(0.4, 6.2, -1.4), 60 }, { center + v3(12, 4.2, 19.5), center + v3(1, 6.4, -1.4), 60 }, 1, STYLE.Quad) -- the sum has its place right of them
	stage.numbers = { size = 0.6, wait = 0.16 } -- one sees them fall
	for _, foe in stage.foes do foe.unlit = true end -- the impact frames were their flash
	FilmKit.impact(stage, center, 16, starred(stage, center))
	for _, foe in stage.foes do
		spire(foe.ground, stage.color, 26, 0.8)
		Effects.burst(foe.ground + up * 2, "starlet", stage.color, 18, 1.3)
	end

	-- Quiet: past the backs of those who lie there one sees how she sinks to the ground, and there is a moon in the sky again. The
	-- last star comes down from it into her hand, and then it shines. It is the moon that gets brighter and not she, so the camera
	-- looks at a point behind her: that way its lamp is weaker
	task.wait(0.4)
	stage.hush()
	swarm:fade(0.13) -- some of them are still in the air, and would be larger than she is in the next picture
	Audio.duck(0.6, 1)
	task.wait(0.15)
	FilmKit.aftermath(stage, 1.3) -- after the last blow of a battle nothing is left of them in the quiet picture
	local rest = CFrame.new(through + v3(-1.2, 0, 9))
	eye = through + v3(0.9, 3.1, -5)
	FilmKit.down(stage.foes)
	for _, foe in stage.foes do foe.actor.pace = 0.65 end -- they won't get up as long as one looks at her
	FilmKit.place(stage, rest, "farewell")
	glow:Destroy()
	FilmKit.lamps(stage, rest, 1, 0.6)
	moon.model.Parent = stage.night
	scene:pan("front", { eye + v3(0.3, 1.5, -1.6), rest * v3(1.44, 6.1, 3.12), 37 }, { eye + v3(-0.2, 0.9, 1.2), rest * v3(1.03, 5.45, 5.76), 27 }, 1.5, STYLE.Sine, DIRECTION.InOut)
	local palm = function() return actor.model.RightHand.Position + up * 0.45 end
	local last = swarm:hang(rest * v3(3.4, 9, 1), 0.62, Vector3.zero)
	for i = 1, 18 do -- what is left of the others rises again, on both sides of her
		local side = i % 2 == 0 and 1 or -1
		swarm:drift(through + v3(side * between(3, 13), between(0.4, 4), between(0, 14)), between(0.3, 0.6), 2.4, between(1.4, 3))
	end
	task.wait()
	swarm:send(last, palm, 0.85, v3(1.2, 0.5, 0), 1, function(star, place)
		Effects.burst(place, "sparkle", stage.color, 9, 0.13)
		Audio.play("moon.last")
		moon:shine(eye, 0.5)
		scene.light:lift(0.5) -- its light falls on the stage again
		Effects.light(place + v3(0, 0.6, -1), stage.color:Lerp(WHITE, 0.3), 1.2, 7, 1.6) -- on her hand and her chin
		star.step = function() return palm(), 1, 1.3 end
	end)
	task.wait(1.55)
	local held = palm() -- her hand goes home before the next picture comes, and only a copy of her stays in this one
	last.step = function() return held, 1, 1.3 end
	for _, foe in stage.foes do foe.actor.pace = nil end
end

Celeste.special = Nightfall.film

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
	starfall(stage, swarm, center, 60, 0.45, 2)
	task.wait(0.7)
	swarm:flare(0.08)
	task.wait(0.1)
	FilmKit.impact(stage, center, 13, starred(stage, center))
	for _, foe in stage.foes do Effects.burst(foe.ground + up * 2, "starlet", stage.color, 12, 1.2) end
	task.wait(0.4)
end

Celeste.quick.special = Nightfall.quick

return Celeste
