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
local STYLE = Enum.EasingStyle
local WHITE, DUST, SMOKE = Color3.new(1, 1, 1), Color3.fromRGB(236, 206, 206), Color3.fromRGB(96, 44, 66)
local FLAMES = { Color3.fromRGB(204, 36, 20), Color3.fromRGB(255, 115, 26), Color3.fromRGB(255, 209, 89) } -- from the outside in
local STUCK = 0.07 -- seconds that the crescent of Blazing Arc stops in the target

-- Flames around a place that run outwards, but none between it and the camera.
local function blaze(ground, color, size)
	local eye = (workspace.CurrentCamera.CFrame.Position - ground) * v3(1, 0, 1)
	for ring = 0, 2 do
		task.delay(ring * 0.08, function()
			for i = -4, 4 do
				local out = CFrame.Angles(0, math.rad(180 + i * 30), 0) * eye.Unit
				Effects.burst(ground + out * (2.8 + ring * 1.5) + up * 0.6, "flame", color, 2, size * (1 - ring * 0.18), -3)
			end
		end)
	end
end

---- Ember Slash

function Kai.basic(stage)
	local scene, main = stage.scene, stage.main
	local function look(from, at, fov, seconds, style) scene:look("side", main.ground + from, main.ground + at, fov, seconds, style) end
	stage.encore = true
	Moves.approach(stage, "basic", 4.2, 0.16, function()
		scene:cameraClash(main, { v3(13, 2.8, 5.6), v3(0, 4.3, 3), 50 }, { v3(12, 2.6, 4.4), v3(0, 4.3, 2.9), 49 }, 0.4)
	end)
	Audio.play("fire.cut")
	Moves.till(stage, 0.2)
	Moves.tap(stage)

	-- While he winds up the camera comes around to his face, and it goes down with the sword
	Moves.till(stage, 0.27)
	look(v3(9.6, 1.8, 1.6), v3(0, 5.3, 3.3), 52, 0.22, STYLE.Sine)
	Moves.till(stage, 0.44)
	Audio.play("fire.cleave")
	Moves.till(stage, 0.5)
	look(v3(9.8, 2, 2.6), v3(0, 3.8, 2.5), 50, 0.12, STYLE.Quad)
	Moves.till(stage, 0.55)
	local way = v3(0, -0.9, -0.44)
	local cut, swell = CFrame.fromMatrix(scene:chest(main) + v3(2.7, -0.3, 1.5), way, Vector3.xAxis:Cross(way), Vector3.xAxis), 1
	Strokes.slit(function() return cut end, stage.color, 6, 0.34, 0.6, { hang = 0.72, grow = 0.4, swell = function() return swell end })
	FilmKit.shake(0.3)
	Moves.blow(stage, 0.07)

	-- He tears the sword out, and what glows there bursts into flames
	look(v3(6.8, 2.3, 7.2), v3(-0.2, 4, 2.6), 50, 0.3, STYLE.Sine)
	Moves.till(stage, 0.76)
	Audio.play("fire.swing")
	Moves.till(stage, 0.84)
	swell = 1.7
	Audio.play("fire.blast", 1.1, 0.8)
	Effects.burst(main.ground + v3(0, 1.4, -2.2), "flame", stage.color, 7, 1.3, -4)
	Strokes.wave(main.ground - Vector3.zAxis * 1.6, "Blaze", stage.color, 4.2, { tall = 2.6, seconds = 0.5 }) -- it doesn't reach his own feet
	CameraRig.kick = math.max(CameraRig.kick, 0.4)
	Moves.till(stage, 1.06)
	stage.close()
	Moves.home(stage)
end

---- Blazing Arc

-- Where the point of his sword scratches over the ground it burns.
local function furrow(stage, seconds)
	local tip, ended = stage.unit.actor.model.Weapon.Tip, os.clock() + seconds
	while os.clock() < ended do
		local spot = v3(tip.WorldPosition.X, stage.unit.ground.Y, tip.WorldPosition.Z)
		Strokes.wave(spot, "Blaze", stage.color, 0.8, { tall = 1.1, seconds = 0.4 })
		Effects.burst(spot, "sparkle", stage.color, 2, 0.3)
		task.wait(0.045)
	end
end

-- For one swing the fire makes his sword as long as the way to a row of enemies, so many studs in front of him.
local function lengthen(stage, far, seconds)
	local weapon, ahead, shells = stage.unit.actor.model.Weapon, stage.unit.spot.LookVector, {}
	for i, color in FLAMES do shells[i] = Strokes.new("Flare", "Flare", color, seconds + 0.1) end
	task.spawn(Effects.animate, seconds, function(t)
		local base, tip = weapon.Base.WorldPosition, weapon.Tip.WorldPosition
		local way = (tip - base).Unit
		local grown = math.min(1, t * seconds / 0.06) * (1 - math.clamp((t - 0.72) / 0.28, 0, 1) ^ 2)
		local long = math.max((tip - base).Magnitude, math.min(12.5, far / math.max(0.3, way:Dot(ahead))) * grown)
		local eye = (workspace.CurrentCamera.CFrame.Position - base).Unit
		for i, shell in shells do -- all of them have the same middle, and what is inside is a little nearer to the camera (see Strokes.comet)
			local wide = (0.86 - 0.22 * i) * (0.4 + 0.6 * grown)
			local place = base + way * (0.8 + 0.04 * long * (i - 1)) + eye * 0.1 * i
			shell(CFrame.lookAlong(place, -way) * turned(0, 0, t * seconds * (16 + 7 * i) * (i % 2 == 0 and -1 or 1)), v3(wide, wide, long * (1.06 - 0.1 * i) / 5.2), math.clamp((t - 0.8) / 0.2, 0, 1), 1.15)
		end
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
	scene:pan("front", { spot * v3(-3.4, 1.7, -9.6), spot * v3(0, 3.7, 0), 50 }, { spot * v3(-2.2, 2.3, -7.6), spot * v3(0.2, 3.5, 0), 46 }, 0.55, STYLE.Quad)
	scene:alone(unit)
	unit.actor:play("whirl", true)
	Audio.play("fire.ring")
	task.wait(0.14)
	Strokes.ring(spot + up * 3.4, "Fire", stage.color, 5.6, { spin = 420, seconds = 0.34 })
	Strokes.wave(spot.Position, "Blaze", stage.color, 6.5, { tall = 1.8, seconds = 0.36 })
	task.wait(0.32)

	-- He runs at them, and his sword draws a line of fire over the ground. Then it is as long as the row is wide: it goes through
	-- all of them, from the right to the left. It throws each of them the moment it gets there, and stops in the one in the
	-- middle for a blink
	task.delay(0.12, furrow, stage, 0.46)
	Moves.approach(stage, "skill", 8.5, 0.12, { v3(4.4, 2.9, 6.6), v3(-0.6, 4.1, -6), 56 })
	Moves.till(stage, 0.25)
	lengthen(stage, 6.4, 0.42)
	Moves.till(stage, 0.27)
	Audio.play("fire.crescent")
	local first, last = -math.huge, math.huge
	for _, target in stage.targets do first, last = math.max(first, target.ground.X), math.min(last, target.ground.X) end
	local from, to = main.ground * v3(0, 1, 1) + v3(first + 5, 3.3, 2.6), main.ground * v3(0, 1, 1) + v3(last - 5, 3.3, 2.6)
	local seconds = 0.12 + (first - last) * 0.009
	local function touch(target) return (from.X - target.ground.X) / (from.X - to.X) * seconds end
	function stage.reaches(target) return touch(target) + (touch(target) > touch(main) and STUCK or 0) end
	Strokes.sweep(from, to, Vector3.zAxis, "Fire", stage.color, 3.6, seconds)
	FilmKit.shake(0.4)
	for _, target in stage.targets do
		task.delay(stage.reaches(target), function()
			Effects.burst(target.ground + v3(0, 0.6, -2.4), "flame", stage.color, 5, 0.8, -3)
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
	task.wait(seconds - touch(main) + 0.05) -- it has gone through all of them
	if stage.last then return Moves.linger(stage) end

	-- He has turned away from them already when all of it goes up in flames
	spot = unit.spot
	scene:look("behind", spot * v3(5.6, 2.4, 2.9), spot * v3(-1.5, 4.1, -2.4), 52)
	scene:look("behind", spot * v3(4.9, 2.6, 2.4), spot * v3(-1.3, 4.4, -2.4), 48, 0.55, STYLE.Quad)
	Audio.play("fire.blaze")
	for i, target in stage.targets do
		task.delay(0.06 * i, function()
			Strokes.wave(target.ground - v3(0, 0, 1.4), "Blaze", stage.color, 3.9, { tall = 4, seconds = 0.6 })
			Effects.burst(target.ground + v3(0, 1.8, -2.4), "flame", stage.color, 5, 1.3, -4)
			CameraRig.kick = math.max(CameraRig.kick, 0.4)
		end)
	end
	Moves.till(stage, 1.24)
	stage.close()
	Moves.home(stage)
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
	scene:pan("front", { at(-3, 4.6, -6.6), at(0.4, 4, 0), 42 }, { at(-1.9, 4.5, -5), at(0.3, 4.2, 0), 38 }, 0.6, STYLE.Quad)
	scene:alone(unit)
	unit.actor:play("special", true)
	stage.began = os.clock()
	Audio.play("fire.gather")
	Moves.till(stage, 0.52)

	-- He plants his sword, bows over it, and what is left of the fire comes to him …
	scene:pan("front", { at(3, 1.7, -7.6), at(0, 3, 0), 48 }, { at(1.9, 1.5, -5.6), at(0, 3, 0), 46 }, 0.48, STYLE.Quad)
	scene:alone(unit)
	Moves.till(stage, 0.62)
	Audio.play("blade.plant")
	FilmKit.shake(0.25)
	Effects.burst(at(0.1, 0.3, -1.4), "glow", stage.color, 5, 0.3)
	Effects.gather(at(0, 2.2, -1.2), stage.color, 5, 0.34)
	Moves.till(stage, 1)

	-- … until there is enough of it. He tears the sword out of the ground, and there he is again
	scene:look("front", at(2.4, 1.9, -9.6), at(0.4, 4.2, 0), 56, 0.2, STYLE.Quad)
	Audio.play("fire.blaze")
	blaze(spot.Position, stage.color, 1)
	Effects.shockwave(at(0, 0.2, 0), stage.color, 26, 0.7)
	FilmKit.shake(0.8)
	stage.land()
	Moves.till(stage, 1.26)
	scene:look("front", at(1.2, 1.7, -6.6), at(0.5, 4.2, 0), 52, 0.5, STYLE.Quad)
	Moves.till(stage, 1.42)
	Effects.burst(at(0.4, 1.4, 2.4), "flame", stage.color, 6, 1.2, -3)
	CameraRig.kick = math.max(CameraRig.kick, 0.35)
	Moves.till(stage, 1.76)
end

---- Comet Breaker

local STRUCK = 0.56 -- when his sword hits it
local SKY = v3(0, 30, 26) -- where he waits for it, seen from the enemies

-- High above the enemies a comet comes from behind, and he strikes it down on them like a ball. early: how much of his swing is
-- left out, in seconds. Comes back when it leaves his sword.
local function bat(stage, sky, early)
	local scene, actor, struck = stage.scene, stage.unit.actor, STRUCK - early
	FilmKit.place(stage, sky, "batter")
	actor:skip(early)
	scene:pan("front", { sky * v3(-8, 0.8, -4.4), sky * v3(0.2, 4.8, 1.2), 57 }, { sky * v3(-6.6, 0.2, -5), sky * v3(0.4, 4.7, 0.6), 54 }, struck, STYLE.Quad)
	Effects.light(sky * v3(-7, 6, -7), WHITE, 6, 24, 2)
	local far, near, down = sky * v3(-9.4, 26, 32.4), sky * v3(1.8, 8.6, 2.2), sky * v3(-1, -30, -27)
	task.delay(struck - 0.4, Audio.play, "fire.comet") -- loudest after 0.4 s
	Strokes.comet(function(time)
		local way = time / struck
		if way > 1 then return CFrame.lookAlong(near:Lerp(down, math.max(0, time - struck - 0.05) / 0.24), down - near), 2.8 end
		return CFrame.lookAlong(far:Lerp(near, math.min(1, way * 1.04)), near - far), 2 + 0.8 * way
	end, FLAMES, 1)
	task.delay(struck - 0.26, FilmKit.brace, stage.foes)
	task.wait(struck - 0.02)
	Audio.play("fire.strike")
	actor:stop(0.08)
	Effects.burst(near:Lerp(sky * v3(-9, 0, -5), 0.22), "star", stage.color, 1, 0.9)
	FilmKit.shake(1)
end

-- It falls from there to the middle of the enemies.
local function fall(sky, ground, seconds)
	local start, goal = sky * v3(0, 4, -3), ground + v3(0, 1, 1)
	Strokes.comet(function(time)
		return CFrame.lookAlong(start:Lerp(goal, math.min(1, time / seconds) ^ 1.3), goal - start), 4.4
	end, FLAMES, seconds)
	FilmKit.shake(0.5)
	task.wait(seconds - 0.02)
end

-- The hit
local function crash(stage, sky, ground)
	local foes, view = stage.foes, { ground + v3(13, 3.5, 17), ground + v3(0, 5, 0), 60 }
	ImpactFrames.play(stage, ground + up * 3, { pattern = "comet", struck = foes, from = sky.Position, view = view })
	stage.scene:pan("behind", view, { ground + v3(13.8, 3.8, 18.2), ground + v3(0, 5.2, 0), 60 }, 0.7, STYLE.Quint)
	Strokes.crack(ground, "Magma", nil, 17, 4)
	Strokes.wave(ground, "Blaze", stage.color, 12.5, { tall = 5, seconds = 0.8 })
	Effects.shockwave(ground + up * 0.3, stage.color, 44, 0.8)
	Effects.light(ground + up * 5, stage.color, 4, 36, 1)
	for i = 0, 6 do -- smoke and flames behind them, never in front
		local angle = math.rad(180 + i * 30)
		local spot = ground + v3(math.cos(angle) * 11, 1, math.sin(angle) * 6 - 1)
		Effects.burst(spot, "flame", stage.color, 6, 2, -3)
		if i % 2 == 0 then Effects.burst(spot + v3(0, 1, -2), "puff", SMOKE, 3, 1.5, -4) end
	end
	for i = 1, 7 do -- pieces of the comet
		local angle = i * 2.4
		local out = v3(math.cos(angle), 0, math.sin(angle) * 0.7)
		Strokes.toss("Boulder", "Magma", nil, 0.3 + 0.12 * (i % 4), ground + out * 3 + up, ground + out * (12 + i % 3 * 3), 0.62 + 0.05 * (i % 4), { arc = 5 + i % 3 * 2.4, spin = 2, lean = 40 })
	end
	Audio.play("fire.crash")
	FilmKit.shake(2)
	stage.land()
end

function Kai.ultimate(stage)
	local scene, unit, foes = stage.scene, stage.unit, stage.foes
	local actor, home, ground = unit.actor, unit.home, FilmKit.middle(foes)
	FilmKit.opening(stage)

	-- He ducks, and all that is left of him are flames
	actor:play("leap", true, true)
	FilmKit.settle()
	scene:pan("front", { home * v3(-3.4, 1.8, -6.6), home * v3(0, 2.7, 0), 50 }, { home * v3(-2.6, -0.6, -6), home * v3(0, 4.4, 0), 60 }, 0.56, STYLE.Quad)
	CameraRig.follow(actor.model.PrimaryPart, 32) -- up to the sky with him
	Effects.gather(home * v3(0, 1.4, 0), stage.color, 5, 0.2)
	Audio.play("fire.gather", 1.2, 0.8)
	task.wait(0.18)
	Audio.play("fire.jump")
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
	scene:move(unit, home + up * 24, 0.36, 0, STYLE.Sine)

	local sky = CFrame.new(ground + SKY)
	bat(stage, sky, 0)
	task.wait(0.2)

	-- From the side one sees how far it has to fall: across the whole sky, down on them. From below it would only be a ball
	scene:hide(unit, true)
	scene:pan("side", { ground + v3(36, 7, 11), ground + v3(0, 17, 11), 60 }, { ground + v3(33, 6, 7), ground + v3(0, 14, 7), 58 }, 0.42, STYLE.Quad)
	Audio.play("fire.fall")
	fall(sky, ground, 0.42)
	crash(stage, sky, ground)
	task.wait(0.62)

	-- He comes down before the flames, and shoulders his sword
	FilmKit.down(foes)
	FilmKit.place(stage, CFrame.new(ground + v3(0, 0, 9.5)) * turned(0, math.pi, 0), "landing")
	scene:pan("behind", { ground + v3(-3.9, 1.5, 17.6), ground + v3(0.4, 3, 7), 54 }, { ground + v3(-2.6, 1.9, 18.6), ground + v3(0.4, 3.7, 7), 48 }, 1.3, STYLE.Quad)
	task.wait(0.14)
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
	fall(sky * CFrame.new(0, -11, -10), ground, 0.26) -- one doesn't see the first part of its way
	crash(stage, sky, ground)
	if stage.last then return end
	task.wait(0.6)
	FilmKit.home(stage)
end

return Kai
