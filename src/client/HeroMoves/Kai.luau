-- How Kai fights: a big sword, and fire wherever it has been.
local Audio = require(script.Parent.Parent.Audio)
local CameraRig = require(script.Parent.Parent.CameraRig)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local ImpactFrames = require(script.Parent.Parent.ImpactFrames)
local Moves = require(script.Parent.Parent.Moves)
local ScreenFx = require(script.Parent.Parent.ScreenFx)
local Strokes = require(script.Parent.Parent.Strokes)

local Kai = {}

local up, v3, turned = Vector3.yAxis, Vector3.new, CFrame.Angles
local FLAT = v3(1, 0, 1)
local STYLE = Enum.EasingStyle
local WHITE, DUST, SMOKE = Color3.new(1, 1, 1), Color3.fromRGB(236, 206, 206), Color3.fromRGB(96, 44, 66)
local FLAMES = { Color3.fromRGB(204, 36, 20), Color3.fromRGB(255, 115, 26), Color3.fromRGB(255, 209, 89) } -- from the outside in
local EMBERS = { FLAMES[1], FLAMES[2], Color3.fromRGB(255, 150, 50) } -- without the brightest one: for flames that fill the whole picture
local INK = Color3.fromRGB(44, 14, 26)
local STUCK = 0.07 -- seconds that the crescent of Blazing Arc stops in the target
local HASTE = 0.08 -- how much sooner than usual the knees of whoever Ember Slash pushes give in, in seconds
local SEARED = { "LeftUpperArm", "RightUpperArm", "LeftHand", "RightHand" } -- where they burn: one sees their face and their heart

-- A flame that shoots out of the ground and is gone again. lean: how far it leans to the right on the screen, in degrees, late: when
-- it comes, in seconds. Its lower end is round, that stays in the ground.
local function jet(ground, color, lean, wide, long, late, seconds)
	local draw, place = Strokes.new("Flare", "Flare", color, late + seconds + 0.1), nil
	task.spawn(Effects.animate, late + seconds, function(t)
		local time = t * (late + seconds) - late
		if time < 0 then return end
		if not place then
			local eye = (workspace.CurrentCamera.CFrame.Position - ground) * FLAT
			place = CFrame.lookAlong(ground, eye) * turned(0, 0, math.rad(lean)) * turned(math.rad(-90), 0, 0) -- its open end is above
		end
		local shot, gone = 1 - (1 - math.min(1, time / 0.16)) ^ 3, math.clamp((time - 0.2) / (seconds - 0.2), 0, 1)
		local thick = math.max(0.02, wide * shot * (1 - gone ^ 2))
		draw(place * CFrame.new(0, 0, long * (0.5 * gone - 0.22)) * turned(0, 0, time * 7), v3(thick, thick, long / 4 * (0.15 + 0.85 * shot)), gone ^ 2, 1.15)
	end)
end

-- A fire that shoots up from a spot on the ground: two flames side by side, and out of them one large one above the other. lean:
-- how far they lean to the right on the screen, in degrees. wide, tall: in studs. late: when it comes, in seconds.
local function fire(stage, ground, lean, wide, tall, late)
	task.delay(late, function()
		local right = workspace.CurrentCamera.CFrame.RightVector
		local over = up + right * math.tan(math.rad(lean))
		for side = -0.5, 0.5 do Effects.burst(ground + right * side * wide + up * tall * 0.13, "flame", stage.color, 2, tall * 0.07, -2.4) end
		for i = 0, 2 do
			Effects.burst(ground + over * tall * (0.24 + 0.24 * i), "flame", stage.color, 2, tall * (0.11 - 0.02 * i), -2.6)
			task.wait(0.04)
		end
	end)
end

-- One behind an enemy, and the blow pulls it along: there is a smaller flame on its lee side, and a little one on the other.
local function pyre(stage, ground, lean, tall, late)
	local lee = workspace.CurrentCamera.CFrame.RightVector * math.sign(lean)
	fire(stage, ground, lean, 3.6, tall, late)
	task.delay(late + 0.04, Effects.burst, ground + lee * 3.4 + up * tall * 0.2, "flame", stage.color, 2, tall * 0.075, -2.6)
	task.delay(late + 0.07, Effects.burst, ground - lee * 2.8 + up * tall * 0.13, "flame", stage.color, 1, tall * 0.05, -2.6)
end

-- Fire comes out of the ground and opens like a fan: it is highest right behind him, and there is none before him. Only close to the ground
-- it is yellow, and it has two gaps in which one sees the night. His sword is before one of them.
local function fan(stage, spot, tall)
	for i, reach in { 5, 8 } do
		Strokes.wave(spot * v3(0, 0, 0.6 + 1.34 * reach), "Blaze", stage.color, reach, { tall = tall * (0.16 + 0.16 * i), seconds = 0.9 }) -- the flames of the ring lean outwards
	end
	for i = -3, 3 do
		local share, late = 1 - 0.2 * math.abs(i), 0.025 * math.abs(i)
		local foot = spot * (turned(0, math.rad(i * 30), 0) * v3(0, 0, 4.6))
		task.delay(late, Effects.burst, foot + up * tall * 0.13 * share, "flame", stage.color, 2, tall * 0.07 * share, -3)
		if math.abs(i) == 1 then continue end
		for n = 1, 3 do -- so small that they have no white core
			task.delay(late + 0.03 * n, Effects.burst, foot + up * tall * (0.12 + 0.17 * n) * share, "flame", FLAMES[1], 3, 0.49, -3.3)
		end
	end
end

-- A line that burns on the floor, from one place to another: dark stone, and embers in it that go out. It is drawn in the first
-- draws seconds and stays for the others.
local function scar(from, to, wide, draws, seconds)
	local place, long, whole = CFrame.lookAt(from, to), (to - from).Magnitude, draws + seconds
	for i, look in { { INK, Enum.Material.SmoothPlastic, 1 }, { Effects.neon(FLAMES[2]), Enum.Material.Neon, 0.45 } } do
		local part = Effects.makePart(place, v3(wide * look[3], 0.05, 0.1), whole + 0.1)
		part.Color, part.Material, part.Transparency = look[1], look[2], 0
		task.spawn(Effects.animate, whole, function(t)
			local drawn, gone = long * math.min(1, t * whole / draws), math.clamp((t * whole - draws) / seconds, 0, 1)
			part.Size = v3(wide * look[3] * (i == 2 and 1 - 0.7 * gone or 1), 0.05, drawn)
			part.CFrame = place * CFrame.new(0, 0.02 * i, -drawn / 2)
			part.Transparency = math.clamp((gone - 0.7) / 0.3, 0, 1)
		end)
	end
end

-- His blow pushes somebody who reels from it over the ground, so many studs within some seconds, with both feet on it: they plough
-- two furrows, until a knee gives in.
local function plough(stage, unit, far, seconds)
	local scene, foe, from = stage.scene, unit.actor, unit.spot
	local back = from * CFrame.new(0, 0, far / unit.bulk)
	task.spawn(scene.move, scene, unit, back, seconds, 0, STYLE.Quint)
	for side = -1, 1, 2 do
		local foot = v3(side * 0.24 * unit.wide, 0.1, -1.7)
		scar(from * foot, back * foot, 0.5, seconds, 0.9)
		task.spawn(function()
			for _ = 1, 4 do
				Effects.burst(unit.spot * foot + up * 0.3, "puff", DUST, 2, 0.6)
				Effects.burst(unit.spot * foot, "sparkle", stage.color, 3, 0.4)
				task.wait(seconds / 4)
			end
		end)
	end
	foe:skip(HASTE)
end

-- What comes out of whoever is hit by Ember Slash: the flames stand on their shoulders and leave the cut free.
local function scorch(position, info, strength)
	Effects.burst(position + up * 3.2, "flame", info.color, 3, 0.55, -2.4)
	Effects.burst(position, "sparkle", info.color, math.ceil(8 * strength), 0.6)
end

-- Home in one leap. The next picture comes while he is still in the air, and there one sees him land (see acts.stepUp).
local function away(stage, act, cut)
	task.spawn(Moves.home, stage, act, cut, true)
	task.wait(0.43)
end

---- Ember Slash

function Kai.basic(stage)
	local scene, main, foe = stage.scene, stage.main, stage.main.actor
	local ground = main.ground
	local function look(from, at, fov, seconds, style) scene:look("side", ground + from, ground + at, fov, seconds, style) end
	stage.encore = true
	Moves.approach(stage, "basic", 4.2, 0.16, function()
		scene:cameraClash(main, { v3(13, 2.8, 5.6), v3(0, 4.3, 3), 50 }, { v3(12, 2.6, 4.4), v3(0, 4.3, 2.9), 49 }, 0.4)
	end)
	Audio.play("fire.cut")
	Moves.till(stage, 0.2)
	main.unlit, main.thrown = true, main.home * CFrame.new(0, 0, 0.5) -- sparks are enough for this one
	foe.burns = SEARED
	CameraRig.atCut(function() foe.burns = nil end)
	Moves.tap(stage)

	-- While he winds up the camera comes around to his face, and it goes down with the sword
	Moves.till(stage, 0.27)
	look(v3(9.6, 2, 1.6), v3(0, 5.3, 3.3), 52, 0.22, STYLE.Sine)
	Moves.till(stage, 0.44)
	Audio.play("fire.cleave")
	Moves.till(stage, 0.5)
	look(v3(9.8, 2, 2.6), v3(0, 3.8, 2.5), 50, 0.12, STYLE.Quad)
	Moves.till(stage, 0.55)
	local way = v3(0, -0.9, -0.44)
	local cut = CFrame.fromMatrix(scene:chest(main) + v3(2.7, -0.3, 1.5), way, Vector3.xAxis:Cross(way), Vector3.xAxis)
	local stood = main.spot.Position
	Strokes.slit(function() return cut + (main.spot.Position - stood) end, FLAMES[3], 7, 0.32, 0.34, { hang = 0.5, wipe = true })
	stage.sparks = scorch -- or one wouldn't see the cut
	FilmKit.shake(0.3)
	main.thrown, main.tells = main.home * CFrame.new(0, 0, 0.8 / main.bulk), ground + v3(0, 4.8, -3.4) -- the number is above the shoulder when they kneel, and not on the face
	Moves.blow(stage, 0.07, nil, "reel")
	main.tells, stage.sparks = nil, nil
	if stage.last then return end

	-- It pushes the enemy away from him over the ground and down on a knee, while he tears the sword out and turns his back on
	-- them. Only then they go up in flames: their shoulders and arms, and the ground behind them, but not their face
	look(v3(8.6, 2.2, 8.6), v3(-0.4, 3.5, 2.1), 53, 0.3, STYLE.Sine)
	plough(stage, main, 2.4, 0.3)
	Moves.till(stage, 0.76)
	Audio.play("fire.swing")
	Moves.till(stage, 0.86)
	Audio.play("fire.blast", 1.1, 0.8)
	local far = v3(-0.84, 0, -0.54) -- away from the camera
	for i, bone in SEARED do
		task.delay(0.03 * i, function() Effects.burst(foe:where(bone) + up * 0.4, "flame", stage.color, 3, i < 3 and 0.42 or 0.3, -0.6) end)
	end
	fire(stage, main.spot.Position + far * 4.4, 12, 6.5, 9, 0) -- none right behind him: his coat would seem to burn
	Effects.burst(scene:chest(main) + far * 2, "sparkle", stage.color, 12, 0.8)
	Effects.light(ground + v3(1, 1, 5.4) + far, FLAMES[2], 8, 14, 0.5)
	CameraRig.kick = math.max(CameraRig.kick, 0.5)
	Moves.till(stage, 1.14)
	stage.close()
	task.spawn(Moves.home, stage, nil, 0.1, true) -- he leaps out of the picture, and in the next one he is already high up
	Moves.till(stage, 1.65)
end

---- Blazing Arc

-- Where the point of his sword scratches over the ground it burns.
local function furrow(stage, seconds)
	local tip, ended = stage.unit.actor.model.Weapon.Tip, os.clock() + seconds
	while os.clock() < ended do
		local spot = v3(tip.WorldPosition.X, stage.unit.ground.Y, tip.WorldPosition.Z)
		Effects.burst(spot + up * 0.4, "flame", stage.color, 1, 0.2 + 0.08 * math.random())
		Effects.burst(spot, "sparkle", stage.color, 2, 0.3)
		task.wait(0.045)
	end
end

-- With his burning sword he draws a crescent of fire from his right to his left. Its middle is his front foot, its point follows
-- the blade, and it gets wider on the way until it goes through whoever stands there. Where it has been a thin line goes on burning
-- on the floor.
local FOOT = 1.2 -- how far his front foot is before him
local HIGH, RISES = 1.2, 0.2 -- how high its outer edge is, and how much it rises to him, as a share of its reach
local AHEAD = 0.45 -- how far its point is before the blade, so that the blade is where it has already become wide
local STAYS = 0.42 -- how long the line burns, in seconds
local function scythe(stage, reach, seconds)
	local unit, angle = stage.unit, 0
	local weapon, spot, whole = unit.actor.model.Weapon, unit.spot, seconds + STAYS
	local function middle() return spot.Rotation * CFrame.new(0, 0, -FOOT) + unit.actor:below() end
	local wide, core, line = Strokes.new("Arc", "Fire", stage.color, whole + 0.1), Strokes.new("Arc", "Fire", stage.color, whole + 0.1), Strokes.new("Sickle", "Fire", stage.color, whole + 0.1)
	task.spawn(Effects.animate, whole, function(t)
		local time, foot = t * whole, middle()
		local grown, gone = 0.6 + 0.4 * math.min(1, time / 0.15), math.clamp((time - seconds) / 0.16, 0, 1)
		if time < seconds then
			local tip = foot:PointToObjectSpace(weapon.Tip.WorldPosition)
			angle = math.atan2(-tip.X, -tip.Z) + AHEAD
		end
		local size, faint = reach * grown * (1 + 0.2 * gone), 1 - math.min(1, time / 0.05) -- at first its end would still be on his left
		local head = turned(0, angle, 0)
		wide((foot + up * HIGH) * head, v3(size, size * RISES, size), math.max(faint, gone ^ 1.4), 0.5) -- brighter ones have no colour any more
		core((foot + up * (HIGH + 0.15)) * head, v3(size * 0.84, size * RISES, size * 0.84), math.max(faint, 0.2 + 0.8 * gone), 0.6)
		line((foot + up * 0.1) * turned(math.rad(1.2), 0, 0) * head, v3(reach * 0.95, 0.2, reach * 0.95), math.max(faint, math.clamp((time - seconds) / STAYS, 0, 1) ^ 2), 0.7) -- behind him it is under the floor
	end)
end

function Kai.skill(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main

	-- He whirls around, and the fire of his sword closes to a ring
	stage.encore = true
	scene:arrive(unit)
	scene:setActive(nil)
	ScreenFx.nameplate(unit.def, stage.name, 0.38)
	local spot = unit.spot
	scene:pan("front", { spot * v3(-3.2, 4.8, -8.4), spot * v3(0, 3.9, 0), 52 }, { spot * v3(-2.2, 4.6, -7), spot * v3(0.2, 3.9, 0), 49 }, 0.55, STYLE.Quad)
	scene:alone(unit)
	unit.actor:play("whirl", true)
	Audio.play("fire.ring")
	task.wait(0.14)
	Strokes.ring(spot + up * 1.6, "Fire", stage.color, 5.6, { spin = 420, seconds = 0.34 })
	Strokes.wave(spot.Position, "Blaze", stage.color, 6.5, { tall = 1.8, seconds = 0.36 })
	Effects.light(spot * v3(-1.6, 1, -3.2), FLAMES[2], 8, 13, 0.5) -- all fire shines on him
	task.wait(0.32)

	-- He runs at them, and his sword draws a line of fire over the ground
	task.delay(0.12, furrow, stage, 0.46)
	Moves.approach(stage, "skill", 8.5, 0.12, { v3(4.4, 2.9, 6.6), v3(-0.6, 4.1, -6), 56 })
	spot = unit.spot
	Moves.till(stage, 0.17)
	scene:look("behind", spot * v3(4.8, 6.2, 3.8), spot * v3(0.6, 3.7, -5.4), 62, 0.14, STYLE.Quad) -- low enough for the heads of all of them

	-- Then a half circle of fire comes from its point, as wide as the row. One sees from above how it goes through all of them, from
	-- the right to the left: it throws each of them the moment it gets there, and stops in the one in the middle for a blink
	Moves.till(stage, 0.25)
	local foot = spot * CFrame.new(0, 0, -3 - FOOT) -- there at the end of his slide
	local far, row = 0, {}
	for i, target in stage.targets do
		row[i] = target
		far = math.max(far, (target.ground - foot.Position).Magnitude)
	end
	table.sort(row, function(a, b) return a.ground.X > b.ground.X end)
	local reach = math.max(far, 7.5)
	scythe(stage, reach, 0.3)
	for angle = -84, 84, 21 do -- and the ground burns wherever it has been
		local place = (foot * turned(0, math.rad(angle), 0) * CFrame.new(0, 0.8, -reach)).Position
		task.delay(0.15 + math.rad(angle) * 0.1, Effects.burst, place, "flame", stage.color, 1, angle % 2 == 0 and 0.3 or 0.38, -0.6)
	end
	Moves.till(stage, 0.27)
	Audio.play("fire.crescent")
	-- When the sword points at somebody
	local function touch(target)
		local way = foot:PointToObjectSpace(target.ground)
		return 0.13 - math.atan2(way.X, -way.Z) * 0.1
	end
	function stage.reaches(target) return touch(target) + (touch(target) > touch(main) and STUCK or 0) end
	FilmKit.shake(0.4)
	Effects.light(spot * v3(2.4, 1.6, -3.4), FLAMES[2], 8, 13, 0.45)
	for _, target in row do
		task.delay(stage.reaches(target), function()
			fire(stage, target.ground - v3(0, 0, 2.4), -30, 2.4, 6.5, 0)
			Effects.light(target.ground + v3(0.6, 1.4, 1.6), FLAMES[2], 6, 11, 0.35)
			Audio.play("fire.blast", 1.1, 0.7)
			FilmKit.shake(0.5)
		end)
	end
	stage.lingers = false
	stage.land()
	task.wait(touch(main) + 0.03)
	unit.actor:stop(STUCK)
	scene:freeze({}, { main })
	Effects.slow(0.05, STUCK)
	task.wait(STUCK)
	scene:freeze(nil)
	Moves.till(stage, 0.61 + STUCK) -- it has gone through all of them, and one sees the whole half circle burn
	if stage.last then return Moves.linger(stage) end

	-- It carries him around until he has turned his back on them, and then all of it goes up in flames
	scene:pan("behind", { spot * v3(-5, 2.6, 6.6), spot * v3(-1.1, 3.8, -4), 56 }, { spot * v3(-3.4, 3, 4.4), spot * v3(-1.6, 3.9, -4), 54 }, 0.7, STYLE.Quad)
	Audio.play("fire.blaze")
	Effects.light(spot * v3(0.4, 1.4, -4.4), FLAMES[2], 9, 15, 0.8)
	for i, target in row do
		pyre(stage, target.ground - v3(0, 0, 3), -24, 10.5, 0.06 * i)
		task.delay(0.06 * i, function()
			Effects.burst(target.ground + v3(-1.5, 5, -3), "puff", SMOKE, 2, 0.8, -4)
			CameraRig.kick = math.max(CameraRig.kick, 0.4)
		end)
	end
	Moves.till(stage, 1.32)
	stage.close()
	scene:put(unit, spot * CFrame.new(0, 0, -3.2)) -- where the slide has brought him: from there he leaps home, with the next picture
	away(stage, "vault", true)
end

---- Last Ember

function Kai.special(stage)
	local scene, unit = stage.scene, stage.unit
	stage.encore = true
	scene:arrive(unit)
	scene:setActive(nil)
	ScreenFx.nameplate(unit.def, stage.name, 0.38)
	local spot = unit.spot
	local function at(x, y, z) return spot * v3(x, y, z) end

	-- One last ember in his hand
	scene:pan("front", { at(-3, 4.6, -6.6), at(0.4, 3.8, 0), 48 }, { at(-1.9, 4.5, -5), at(0.3, 4, 0), 47 }, 0.56, STYLE.Quad)
	scene:alone(unit)
	unit.actor:play("special") -- if the next turn is his, too, he doesn't go on standing there like this
	stage.began = os.clock()
	Audio.play("fire.gather")
	Moves.till(stage, 0.5)

	-- He drives his sword into the ground and goes down on one knee behind it. What is left of the fire comes to him …
	scene:pan("front", { at(5.2, 2.6, -6.6), at(0, 2.8, -0.8), 48 }, { at(4.2, 2.3, -5.4), at(0, 2.5, -0.8), 44 }, 0.54, STYLE.Quad)
	scene:alone(unit)
	Moves.till(stage, 0.62)
	Audio.play("blade.plant")
	FilmKit.shake(0.35)
	Effects.burst(at(0.1, 0.3, -2.4), "glow", stage.color, 5, 0.3)
	Effects.gather(at(0, 2.4, -1.6), stage.color, 5, 0.36)
	Effects.light(at(0.6, 0.8, -3.4), FLAMES[2], 8, 10, 0.5)
	Moves.till(stage, 1.02)

	-- … until there is enough of it. He tears the sword out of the ground, and there he is again
	scene:look("front", at(2.4, 2.2, -10), at(0.4, 4.4, 0), 58, 0.2, STYLE.Quad)
	Audio.play("fire.blaze")
	fan(stage, spot, 13)
	Effects.shockwave(at(0, 0.2, 0), stage.color, 26, 0.7)
	Effects.light(at(1, 0.8, -3.6), FLAMES[2], 12, 15, 1.1) -- it lights him from below
	FilmKit.shake(0.8)
	unit.tells = at(5.8, 4.6, 0) -- not on the hand with the burning sword
	CameraRig.atCut(function() unit.tells = nil end)
	function stage.reaches() return 0.16 end -- from then on one sees that place
	stage.land()
	Moves.till(stage, 1.3)
	scene:look("front", at(1.7, 2.3, -8.2), at(0.9, 3.9, 0), 54, 0.5, STYLE.Quad)
	for i, high in { 0.8, 2.2, 3.4 } do task.delay(0.08 * i, Effects.gather, at(0, high, 0), FLAMES[2], 3.4 - 0.5 * i, 0.3) end -- it runs up his legs and into his chest
	Moves.till(stage, 1.44)
	Effects.burst(at(0.4, 1.4, 3.4), "sparkle", stage.color, 14, 0.6, -3)
	CameraRig.kick = math.max(CameraRig.kick, 0.35)
	Moves.till(stage, 1.84)
end

---- Comet Breaker

local STRUCK, HELD = 0.56, 0.1 -- when his sword hits it, and how long the two of them stand still then
local OPENS = 0.28 -- how long before that the camera draws back, in seconds
local SKY = v3(0, 30, 26) -- where he waits for it, seen from the enemies
local STONE = { "Boulder", "Magma", 2, 5, 2.5, 1.9 } -- its front looks out of the flames
local STRUCK_STONE = { "Boulder", "Magma", 2, 5, 2.5, 1.9, 0.5 } -- nearby it leaves only small flames behind, large ones would hang beside him

-- High above the enemies a comet comes over his shoulder, and he strikes it down on them like a ball. early: how much of his swing
-- is left out, in seconds. Comes back when it leaves his sword.
local function bat(stage, sky, early)
	local scene, actor, struck = stage.scene, stage.unit.actor, STRUCK - early
	FilmKit.place(stage, sky, "batter")
	actor:skip(early)
	stage.began = actor.acting.began
	-- Close to him while he draws back. The picture opens when the comet comes into it
	scene:pan("front", { sky * v3(-6.2, 3.5, -3.6), sky * v3(0.3, 3.3, 1), 54 }, { sky * v3(-6.4, 3.3, -4.2), sky * v3(0.3, 4.1, 0.7), 54 }, struck - OPENS, STYLE.Quad)
	task.delay(struck - OPENS, scene.look, scene, "front", sky * v3(-9, 3.3, -6.4), sky * v3(0.2, 5.8, -2.1), 56, OPENS - 0.02, STYLE.Quad)
	Effects.light(sky * v3(-7, 6, -7), FLAMES[3], 1.6, 16, 2) -- a brighter one would burn out his face
	task.delay(struck - 0.26, Effects.light, sky * v3(2.6, 8, 2), FLAMES[2], 8, 18, 0.5) -- that of the comet, over his shoulder
	task.delay(struck - 0.4, Audio.play, "fire.comet") -- loudest after 0.4 s
	task.delay(struck - 0.26, FilmKit.brace, stage.foes)

	-- It lies against the blade as long as both stand still, wherever that is in this very moment
	local far, near, way = sky * v3(12, 34, 36), sky * v3(-0.6, 5.8, -5), sky:VectorToWorldSpace(v3(0.12, -0.82, -0.56)).Unit
	local flown, left = 0, nil -- how long the comet has been there, and how long it had been when he hit it
	Strokes.comet(function(time)
		flown = time
		local gone = left and time - left or 0
		if gone < 0.01 then return CFrame.lookAlong(far:Lerp(near, left and 1 or math.min(1, time / struck)), near - far), 1.8 end
		return CFrame.lookAlong(near + way * 280 * gone, way), 1.5 + 5 * gone
	end, EMBERS, 1, STRUCK_STONE)
	Moves.till(stage, STRUCK)
	left = flown
	local weapon = actor.model.Weapon
	near = weapon.Base.WorldPosition:Lerp(weapon.Tip.WorldPosition, 0.7) + way * 1.9
	Audio.play("fire.strike")
	actor:stop(HELD)
	scene:freeze({}, { stage.unit })
	Effects.slow(0.03, HELD)
	Effects.burst(near - way * 1.6, "impact", FLAMES[2], 1, 0.9, -4)
	Effects.burst(near - way * 1.6, "star", WHITE, 1, 0.55)
	Effects.light(near - way * 3, FLAMES[2], 6, 16, 0.4)
	CameraRig.kick = 1
	FilmKit.shake(1.6)
	task.wait(HELD)
	scene:freeze(nil)
end

-- It falls from there to the middle of the enemies and gets huge at the end. Its light grows on their backs and on the floor, and
-- the ground trembles before it is there.
local function fall(stage, sky, ground, seconds)
	local start, goal = sky * v3(0, 4, -3), ground + v3(0, 1, 1)
	local way = (goal - start).Unit
	Strokes.comet(function(time)
		local share = math.min(1, time / seconds)
		local grown = 8 * math.clamp((share - 0.5) / 0.4, 0, 1) -- to the rear: its front comes no sooner
		return CFrame.lookAlong(start:Lerp(goal, 0.2 + 0.8 * share ^ 1.2) - way * grown * 0.8, way), 4 + grown
	end, FLAMES, seconds, STONE)
	for _, foe in stage.foes do
		if not foe.fallen then Effects.veil(foe.actor.outline, FLAMES[2], 0.6, seconds) end -- until it hits them
	end
	for _, place in { v3(-4, 12, -8), v3(6, 11, -7), v3(2, 9, 8) } do
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Parent = FLAMES[2], 34, 0, Effects.makePart(CFrame.new(ground + place), Vector3.one, seconds + 0.1)
		task.spawn(Effects.animate, seconds, function(t) light.Brightness = 4 * t * t end)
	end
	FilmKit.shake(0.5)
	task.delay(seconds - 0.1, FilmKit.shake, 1.4)
	task.wait(seconds - 0.02)
end

-- What a comet does to the ground: a dome of fire bursts, and out of it flames shoot up and to all sides. eye: where the camera is.
local function erupt(ground, eye)
	for i, color in FLAMES do
		local dome = Strokes.new("Flare", "Flare", color, 0.4)
		task.spawn(Effects.animate, 0.3, function(t)
			local open = 1 - (0.7 - 0.7 * math.min(1, t / 0.4)) ^ 3 -- it is already wide when the drawn pictures are over
			local wide = (13 - 2.4 * i) * open
			dome(CFrame.lookAlong(ground + eye * i * 0.5, up, eye), v3(wide, wide, 10 * open), math.clamp((t - 0.45) / 0.55, 0, 1) ^ 1.5, 1.15)
		end)
		jet(ground + eye * (i * 0.5 - 4), color, 0, 5.6 - 1.1 * i, 40 - 4 * i, 0.06, 0.66)
	end
	for i, lean in { -62, 66, -34, 38, -16, 20 } do jet(ground - eye * 4, FLAMES[i % 3 + 1], lean, 2.6 - 0.2 * i, 17 + 2 * i, 0.03 + 0.015 * i, 0.4) end
end

-- A piece of the comet flies through the air, with its tail of fire. No two of them are alike, and at first they are white-hot.
local function hurl(from, to, high, size, seconds)
	local draw, part = Strokes.new("Boulder", "Magma", nil, seconds + 0.1)
	local turn, form = math.random() * 6, size * v3(1.4, 0.55 + 0.25 * math.random(), 0.8 + 0.3 * math.random())
	Strokes.tail(part, Vector3.zero, FLAMES[2], size * 1.8, 0.13)
	task.spawn(Effects.animate, seconds, function(t)
		draw(CFrame.new(from:Lerp(to, t) + up * high * 4 * t * (1 - t)) * turned(turn + 7 * t, turn + 4 * t, 0), form, 0, 1.2 + 3 * (1 - t) ^ 4)
	end)
end

-- The hit
local function crash(stage, sky, ground)
	local scene, foes, view = stage.scene, stage.foes, { ground + v3(8, 3.2, 20), ground + v3(0, 5.5, 0), 60 }
	local eye = v3(8, 0, 20).Unit
	for _, foe in foes do
		if not foe.fallen then Effects.veil(foe.actor.outline, FLAMES[2], 1) end -- the drawn pictures have their own colours
	end
	-- The bright comet runs into the bright picture, and the fire bursts out of the dark one: that is one single flash
	ImpactFrames.play(stage, ground + up * 3, { pattern = "comet", looks = { "bright", "vivid", "dark" }, struck = foes, from = sky.Position, view = view })
	scene:pan("behind", view, { ground + v3(8.6, 3.5, 22), ground + v3(0, 6.4, 0), 62 }, 0.7, STYLE.Quint)
	erupt(ground, eye)
	Strokes.crack(ground, "Magma", nil, 11, 4) -- it doesn't get to where he comes down
	Strokes.wave(ground, "Blaze", stage.color, 15, { tall = 4, seconds = 0.6 })
	Effects.shockwave(ground + up * 0.3, stage.color, 70, 0.7)
	Effects.dustRing(ground, 17, 0.8, 12, DUST)
	Effects.slabs(ground, 8, 8, 2.4, 0.3)
	Effects.light(ground + up * 5, stage.color, 6, 50, 1)
	-- The comet is in pieces at once. They fly ahead of the edge of the fire, so that nothing dark and round is ever before its
	-- light, and most of them past the camera
	for i, to in { v3(19, 0.5, 22), v3(-1, 5, 25), v3(20, 14, 14), v3(-7, 2, 20), v3(-19, 7, 10), v3(-14, 14, -10), v3(5, 17, -9) } do
		local out = (to - eye * to:Dot(eye)).Unit -- where it leaves the picture
		hurl(ground + up * 2 + out * (8.5 + i % 3), ground + to, 3 + i % 3 * 2, 0.8 + 0.25 * (i % 4), 0.38 + 0.05 * i)
	end
	Audio.play("fire.crash")
	FilmKit.shake(2)
	for _, foe in foes do foe.motion, foe.thrown = "lofted", foe.home end
	stage.land()
	for i, foe in foes do -- up into the air, and down on their knees
		scene:loft(foe, scene:chest(foe) + v3((foe.home.Position.X - ground.X) * 0.2, 10, -3), 5 - i % 2, 0.34, Enum.EasingDirection.Out)
	end
end

function Kai.ultimate(stage)
	local scene, unit, foes = stage.scene, stage.unit, stage.foes
	local actor, home, ground = unit.actor, unit.home, FilmKit.middle(foes)
	FilmKit.opening(stage)

	-- He ducks, and all that is left of him are flames
	actor:play("leap", true, true)
	FilmKit.settle()
	scene:pan("front", { home * v3(-3.6, 3.4, -6.4), home * v3(0, 2.6, 0), 52 }, { home * v3(-3.4, 3.4, -6), home * v3(0, 2.7, 0), 52 }, 0.12, STYLE.Quad)
	Effects.gather(home * v3(0, 1.4, 0), stage.color, 5, 0.2)
	Audio.play("fire.gather", 1.2, 0.8)
	task.wait(0.12)
	scene:look("front", home * v3(-2.8, 5.6, -6.8), home * v3(0, 6.6, 0), 58, 0.2, STYLE.Quad) -- it looks up before he is there
	task.wait(0.06)
	Audio.play("fire.jump")
	CameraRig.follow(actor.model.PrimaryPart, 60) -- up to the sky with him
	Effects.fireRing(unit.ground, stage.color, 3.4, 0.5, 0.8)
	Effects.burst(unit.ground + up * 0.5, "puff", DUST, 8, 1)
	Strokes.wave(unit.ground, "Blaze", stage.color, 6, { tall = 2.4, seconds = 0.5 })
	FilmKit.shake(0.7)
	for i = 1, 6 do -- the wind
		local side, far = i % 2 == 0 and 2.4 + i * 0.2 or -2 - i * 0.25, i % 3 - 1.4
		task.delay(0.04 + i * 0.035, function()
			local high = unit.spot.Position.Y - home.Position.Y
			Strokes.slit(function() return home * CFrame.new(side, high + 5.5, far) * turned(0, 0, math.rad(-90)) end, WHITE, 8, 0.1, 0.18)
		end)
	end
	task.spawn(scene.move, scene, unit, home + up * 24, 0.36, 0, STYLE.Sine)
	task.wait(0.25) -- the next picture comes before he has left this one

	local sky = CFrame.new(ground + SKY)
	bat(stage, sky, 0)
	task.wait(0.13)

	-- From the side one sees how far it has to fall: across the whole sky, down on them. From below it would only be a ball
	scene:hide(unit, true)
	scene:pan("side", { ground + v3(-14, 3.6, -16), ground + v3(2, 14, 8), 64 }, { ground + v3(-13, 3.4, -15), ground + v3(2, 9, 6), 62 }, 0.42, STYLE.Quad)
	Audio.play("fire.fall")
	fall(stage, sky, ground, 0.42)
	crash(stage, sky, ground)
	task.wait(0.66)

	-- He comes down before the flames, between two of the enemies, and shoulders his sword
	FilmKit.place(stage, CFrame.new(ground + v3(3.2, 0, 11.6)) * turned(0, math.pi + 0.12, 0), "landing")
	FilmKit.down(foes)
	scene:pan("behind", { ground + v3(1.2, 6.6, 19.4), ground + v3(2.6, 5.8, 9), 56 }, { ground + v3(1.2, 2.2, 19.4), ground + v3(2.6, 3, 9), 56 }, 0.17, STYLE.Linear) -- it falls with him
	task.wait(0.14)
	Effects.light(ground + v3(2.6, 1.2, 8.6), FLAMES[2], 8, 14, 1.4)
	scene:look("behind", ground + v3(2, 2.2, 20.6), ground + v3(2.4, 3.9, 9), 51, 1.2, STYLE.Quad)
	Audio.play("blade.plant", 0.9)
	FilmKit.shake(0.4)
	for i = 1, 5 do
		for side = -1, 1 do Effects.burst(ground + v3(side * (5 + i), 0.5, -3 - i % 2 * 2), "flame", stage.color, 3, 1.7, -3) end
		task.wait(0.23)
	end
end

---- The same with the films off, right after a cut-in. ready: what he does behind it

Kai.quick = { ready = {} }

-- He jumps out of the picture
function Kai.quick.ready.ultimate(stage)
	local unit = stage.unit
	unit.actor:play("leap", true)
	task.delay(0.18, function()
		Audio.play("fire.jump")
		Effects.burst(unit.spot.Position + up * 0.5, "puff", DUST, 8, 1)
		stage.scene:move(unit, unit.spot + up * 26, 0.36, 0, STYLE.Sine)
	end)
end

function Kai.quick.ultimate(stage)
	local ground = FilmKit.middle(stage.foes)
	local sky = CFrame.new(ground + SKY)
	task.delay(0.24, Audio.play, "fire.fall") -- it is there 0.42 s later
	bat(stage, sky, 0.16)
	task.wait(0.04)
	stage.scene:pan("behind", { ground + v3(11.4, 2.2, 15), ground + v3(-2, 14, 4), 66 }, { ground + v3(12.4, 3, 16.2), ground + v3(-0.6, 8, 1), 62 }, 0.26, STYLE.Quad)
	fall(stage, sky * CFrame.new(0, -11, -10), ground, 0.26) -- one doesn't see the first part of its way
	crash(stage, sky, ground)
	if stage.last then return end
	task.wait(0.6)
	FilmKit.home(stage)
end

return Kai
