-- How Tolly fights: everything is a drum, the ground most of all.
local Audio = require(script.Parent.Parent.Audio)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local ImpactFrames = require(script.Parent.Parent.ImpactFrames)
local Moves = require(script.Parent.Parent.Moves)
local Strokes = require(script.Parent.Parent.Strokes)

local Tolly = {}

local up, v3 = Vector3.yAxis, Vector3.new
local STYLE = Enum.EasingStyle
local PARTY = { Color3.fromRGB(255, 214, 102), Color3.fromRGB(255, 122, 89), Color3.fromRGB(255, 246, 224), Color3.fromRGB(122, 214, 255) }
local REACH = 4.4 -- studs in front of him where his drum comes down

-- One beat: it runs over the ground in rings, and notes come out of it. size 1 is that of a blow.
local function beat(stage, ground, size)
	Audio.play("drum.beat", 1.25 - size * 0.2, 0.5 + size * 0.35)
	Effects.shockwave(ground + up * 0.2, stage.color, 13 * size, 0.5)
	task.delay(0.07, Effects.shockwave, ground + up * 0.2, PARTY[1], 20 * size, 0.55)
	Strokes.wave(ground, "Blaze", stage.color, 5 * size, { tall = 1.7 * size, seconds = 0.5 })
	Effects.burst(ground + up * 0.6, "firework", stage.color, math.ceil(5 * size), 0.6)
	FilmKit.shake(0.4 * size)
	-- They rise beside whoever stands there, not in front of them
	local across = workspace.CurrentCamera.CFrame.RightVector
	for i = 1, math.ceil(3 * size) do
		local side = (i % 2 * 2 - 1) * (2 + 0.5 * size + 0.5 * (i % 3))
		Strokes.toss("Note", "Gem", PARTY[(i - 1) % #PARTY + 1], 0.8 + 0.14 * (i % 3), ground + up * 0.6 + across * side * 0.4, ground + across * side + up * (3.4 + 1.3 * (i % 3)), 0.6 + 0.08 * i, { facing = true })
	end
end

---- Drum Strike

function Tolly.basic(stage)
	local unit, main = stage.unit, stage.main
	Moves.approach(stage, "basic", 5.4, 0.1, function()
		stage.scene:cameraClash(main, { v3(13.8, 2.6, 5.4), v3(0, 5.9, 3.3), 57 }, { v3(13, 2.3, 4.2), v3(0, 5.8, 2.9), 56 }, 1.1, STYLE.Quint)
	end)
	Audio.play("drum.whirl")
	Moves.till(stage, 0.15)
	Moves.tap(stage)
	Moves.till(stage, 0.42)
	Audio.play("drum.swing")

	-- The drum comes down on their head and stops there for a blink, then he and it go all the way to the ground
	Moves.till(stage, 0.5)
	Audio.play("drum.bonk")
	Effects.shockwave(main.ground + up * (main.height + 0.2), stage.color, 9, 0.3)
	FilmKit.shake(0.5)
	stage.encore = true
	Moves.blow(stage, 0.09, nil, "crushed")
	if stage.last then return end
	task.wait(0.1)
	beat(stage, unit.spot * v3(0, 0, -REACH), 1)
	stage.scene:look("side", main.ground + v3(11, 2.3, 4.4), main.ground + v3(0, 3.9, 2.8), 50, 0.36, STYLE.Quint)
	task.wait(0.24)
	Moves.land(stage, "lands", { v3(-3.2, 2.6, -8.6), v3(1, 3.5, 0), 55 }, { v3(-2.4, 3, -7.4), v3(0.9, 4.1, 0), 50 }, 0.52)
end

---- Rally Beat

-- A beat goes through everybody's knees: a small hop on the spot. The further away they are, the later.
local function hop(stage, high, slow)
	for _, ally in stage.allies do
		if ally == stage.unit or ally.fallen or ally.form then continue end
		task.delay(math.abs(ally.ground.X - stage.unit.ground.X) * slow, function()
			if not ally.moving then stage.scene:move(ally, ally.home, 0.16 + 0.2 * high, high) end
		end)
	end
end

function Tolly.skill(stage)
	local scene, unit = stage.scene, stage.unit
	Moves.join(stage)
	local at = Moves.present(stage, "skill", { v3(-3.4, 3.1, -9.9), v3(0.9, 4.2, 0), 60 }, { v3(-2.7, 3.3, -9), v3(0.9, 3.9, -0.2), 60 }, 1)
	Moves.till(stage, 0.46)
	beat(stage, at(2.1, 0, -REACH + 0.8), 0.6)
	hop(stage, 0.3, 0.006)
	Moves.till(stage, 0.78)
	beat(stage, at(2.1, 0, -REACH + 0.8), 0.7)
	hop(stage, 0.4, 0.006)
	Moves.till(stage, 1.03)

	-- The third one is for everyone: it runs along the row like a wave and throws them up, and they come down ready to fight
	scene:cameraAllies(unit)
	unit.actor:play("rally", true, true)
	task.wait(0.16)
	local middle = at(0, 0, -REACH)
	beat(stage, middle, 1.3)
	stage.answered = true
	hop(stage, 1.2, 0.018)
	for i, ally in stage.targets do
		if ally == unit then continue end
		task.delay(math.abs(ally.ground.X - unit.ground.X) * 0.018, function()
			Strokes.ring(CFrame.new(ally.ground + up * 0.4), "Light", stage.color, 2.7, { spin = 380, tall = 0.2, seconds = 0.6 })
			scene:cheer(ally)
		end)
		Strokes.toss("Note", "Gem", PARTY[i % #PARTY + 1], 1.2, middle + up * 0.6, ally.ground + v3(1.5, 7.6, -0.6), 0.5, { arc = 2, facing = true })
	end
	task.wait(0.2)
	stage.land()

	-- And his fist goes on with it: one, two
	for i = 1, 2 do
		Moves.till(stage, 1.52 + 0.2 * i)
		Audio.play("drum.small", 1 + 0.12 * i, 0.7)
		hop(stage, 0.3, 0.004)
	end
	task.wait(0.2)
end

---- Encore

function Tolly.special(stage)
	local scene, unit = stage.scene, stage.unit
	local side = Moves.join(stage)
	local at = Moves.present(stage, "special", { v3(-1.4, 4.9, -6), v3(0, 4.9, 0), 44 }, { v3(-1.7, 5, -4.4), v3(-0.05, 5.1, 0), 42 }, 0.6)
	Audio.play("drum.ready")
	task.wait(0.54)

	-- They want to hear it again. The camera leaps up with him and falls with him, and with the first note all of them are there
	unit.actor:play("encore", true, true)
	FilmKit.settle()
	stage.began = os.clock()
	scene:look("front", at(-2.6 * side, 2.8, -8), at(0, 4.8, 0), 56)
	scene:alone(unit)
	scene:look("front", at(-2.4 * side, 2.9, -7.5), at(0.1 * side, 8, 0), 58, 0.2, STYLE.Quad)
	Audio.play("drum.leap")
	Moves.till(stage, 0.24)
	scene:look("front", at(-2.6 * side, 2.6, -9.2), at(0.5 * side, 3.3, 0), 56, 0.17, STYLE.Quad)
	Moves.till(stage, 0.42)
	beat(stage, at(0, 0, -REACH), 1.6)
	Moves.till(stage, 0.5)
	local aim = 4.8
	for _, ally in stage.targets do -- someone stands on his other side: he moves to the middle, so that they are in the picture as well
		if unit.home:PointToObjectSpace(ally.home.Position).X * side < -1 then aim = 1.4 end
	end
	scene:pan("front", { at(-3.1 * side, 3.3, -9.2), at((aim - 0.4) * side, 4, 0.5), 54 }, { at(-3.6 * side, 3.7, -10.8), at(aim * side, 4.35, 0.5), 54 }, 0.6, STYLE.Quint)
	stage.answered = true
	hop(stage, 1.2, 0.016)
	for i, ally in stage.targets do
		local above = ally.ground + up * 9
		for k = 0, 1 do -- petals in two sizes come down on them
			local color = PARTY[(i + k) % #PARTY + 1]
			local rain = Effects.makePart(CFrame.new(above + v3(0, k * 0.8, 0)), v3(4.4, 0.4, 3), 2.6)
			local petals = Effects.emitter("petal", color:Lerp(stage.deep, 0.18), 1.1 + k)
			petals.EmissionDirection, petals.SpreadAngle = Enum.NormalId.Bottom, Vector2.new(24, 24)
			petals.Speed, petals.Acceleration, petals.Lifetime = NumberRange.new(5, 8), v3(0, -5, 0), NumberRange.new(0.8, 1.1)
			petals.Rate, petals.Enabled, petals.Parent = 26 - 12 * k, true, rain
			task.delay(0.6, function() petals.Enabled = false end)
		end
		task.delay(0.1 + i * 0.05, Strokes.toss, "Note", "Gem", PARTY[i % #PARTY + 1], 1.2, ally.ground + v3(1.7, 5, -0.6), ally.ground + v3(1.7, 7.8, -0.6), 0.6, { facing = true })
	end
	Moves.till(stage, 0.6)
	stage.land()

	-- The hammer beats time over his head, and nobody can stand still
	for i = 1, 2 do
		Moves.till(stage, 0.7 + 0.24 * i)
		Audio.play("drum.small", 1 + 0.12 * i, 0.8)
		hop(stage, 0.5, 0.004)
		FilmKit.shake(0.25)
	end
	task.wait(0.26)
end

---- Grand Finale

local DRUM = v3(6.2, 5, 6.2) -- the greatest drum of the festival: how far it reaches, and how big it is upwards
local TOP = 0.84 * DRUM.Y -- where he stands on it
local SKY = { { -16, 21, 8 }, { 15, 26, 9 }, { -8, 32, 9 }, { 8, 18, 6 }, { 0, 28, 15 } } -- the fireworks over the enemies: to the right, up, size

-- A rocket goes up and opens.
local function rocket(from, to, color, size, seconds)
	Effects.star(from, to, color, 0.12 * size ^ 0.5, seconds, STYLE.Linear)
	Audio.play("drum.rocket")
	task.delay(seconds, function()
		Strokes.bloom(to, color, size, 1.4, PARTY[3])
		Audio.play("drum.work", 1.3 - size * 0.04, 0.5 + size * 0.04)
	end)
end

-- The drum, where he stands in line. Returns a function that hits it, for the i-th of three times, and its part.
local function newDrum(stage)
	local home, draw, drum = stage.unit.home, Strokes.new("Drum", "Drum", nil, 8)
	local beaten = -9
	task.spawn(Effects.animate, 7.8, function()
		local since = os.clock() - beaten
		local soft = 0.1 * math.exp(-since * 9) * math.cos(since * 40)
		draw(home, DRUM * v3(1 + soft / 2, 1 - soft, 1 + soft / 2), 0, 1 + 2.5 * math.exp(-since * 7))
	end)
	local function hit(i)
		beaten = os.clock()
		Audio.play("drum.beat", 1.25 - i * 0.12, 0.7 + i * 0.12)
		Effects.shockwave(home * v3(0, TOP + 0.3, -2.6), PARTY[i], 8 + 3 * i, 0.4)
		FilmKit.shake(0.3 + i * 0.3)
	end
	return hit, drum
end

-- All of them go off over the enemies. every: seconds from one to the next.
local function salute(stage, every)
	local scene, foes, ground = stage.scene, stage.foes, FilmKit.middle(stage.foes)
	FilmKit.brace(foes)
	scene:pan("behind", { ground + v3(5.4, 2, 16), ground + v3(0, 11.6, -4), 68 }, { ground + v3(4, 2.2, 15), ground + v3(0, 13, -4), 66 }, 0.8, STYLE.Quad)
	for i, spot in SKY do
		rocket(ground + v3(spot[1] * 0.6, 0, -11), ground + v3(spot[1], spot[2], -14), PARTY[i % #PARTY + 1], spot[3], 0.18)
		task.wait(every)
	end
	task.wait(0.14 + every * 2.5)
	local view = { ground + v3(-12.6, 3, 17.4), ground + v3(0, 6.2, -1), 62 }
	ImpactFrames.play(stage, ground + up * 4, { pattern = "blooms", struck = foes, view = view })
	scene:pan("behind", view, { ground + v3(-13.4, 3.2, 18.6), ground + v3(0, 6.2, -1), 62 }, 0.7, STYLE.Quint)
	for i, foe in foes do Strokes.bloom(scene:chest(foe) + v3(0, 5.4, -3.4), PARTY[i % #PARTY + 1], 4.6, 0.9, PARTY[3]) end
	Strokes.bloom(ground + v3(2, 21, -14), PARTY[2], 11, 1.2, PARTY[1])
	Strokes.crack(ground, "Magma", nil, 13, 2)
	Effects.shockwave(ground + up * 0.3, stage.color, 40, 0.7)
	Effects.light(ground + up * 6, stage.color, 4, 36, 0.8)
	Audio.play("drum.finale")
	FilmKit.shake(1.8)
	stage.land()
end

function Tolly.ultimate(stage)
	local scene, home = stage.scene, stage.unit.home
	local function at(x, y, z) return home * v3(x, y, z) end
	FilmKit.opening(stage)

	-- Every blow on the drum sends a rocket up
	local hit, drum = newDrum(stage)
	FilmKit.place(stage, home + up * TOP, "finale")
	stage.began = os.clock()
	-- For the first two one is right beside him, then he goes up, and the camera has to look after him
	scene:pan("front", { at(-4.2, 5.2, -10), at(1.1, 8.1, 0), 57 }, { at(-3.6, 5.4, -9.4), at(1, 8.1, 0), 57 }, 0.5, STYLE.Sine)
	for i, when in { 0.2, 0.46, 1.16 } do
		if i == 3 then
			Moves.till(stage, 0.6)
			scene:look("front", at(-3.4, 6, -9.6), at(0.2, 11.3, 0), 56, 0.28, STYLE.Quad)
			Moves.till(stage, 1)
			scene:look("front", at(-3.4, 4.8, -10.6), at(0.4, 7.7, 0), 57, 0.16, STYLE.Quad)
		end
		Moves.till(stage, when)
		hit(i)
		if i < 3 then
			local side = i * 2 - 3
			rocket(at(-7 * side, 2, 12), at(-14 * side, 20 + i * 3, 26), PARTY[i * 2 - 1], 8 + i, 0.24)
		else
			for side = -1, 1 do rocket(at(side * 5, 2, 9), at(side * 15, 44 - 8 * math.abs(side), 20), PARTY[2 + side], 12, 0.3) end
		end
	end
	task.wait(0.2)
	salute(stage, 0.08)
	task.wait(0.52)

	-- He takes a bow, and jumps when the last rocket opens
	FilmKit.place(stage, home + up * TOP, "bow")
	stage.began = os.clock()
	scene:pan("front", { at(-4.6, TOP + 2.6, -9), at(1.1, TOP + 3.4, 0), 52 }, { at(-3.4, TOP + 2.2, -8.2), at(1, TOP + 4.6, 0), 55 }, 1.4, STYLE.Sine)
	Effects.untilCut(drum.Parent)
	rocket(at(-5, 0, 30), at(-5, 23, 32), PARTY[4], 7, 0.24)
	Moves.till(stage, 0.72)
	rocket(at(25, 0, 18), at(28, 23, 20), PARTY[1], 14, 0.26)
	Moves.till(stage, 1.22)
	hit(1)
	task.wait(0.2)
end

---- The same with the films off, right after a cut-in

Tolly.quick = {}

-- Only the last of the three blows
function Tolly.quick.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	local home = unit.home
	local function at(x, y, z) return home * v3(x, y, z) end
	local hit, drum = newDrum(stage)
	FilmKit.place(stage, home + up * TOP, "finale")
	unit.actor:skip(0.92)
	scene:pan("front", { at(-4.2, 4.4, -11.6), at(0.2, 10.4, 0), 58 }, { at(-3.4, 4.2, -10.8), at(0.2, 5.8, 0), 54 }, 0.3, STYLE.Quad)
	scene:alone(unit)
	Effects.untilCut(drum.Parent)
	task.wait(0.22)
	hit(3)
	for side = -1, 1 do rocket(at(side * 5, 2, 9), at(side * 13, 24 - 5 * math.abs(side), 20), PARTY[2 + side], 9, 0.14) end
	task.wait(0.2)
	salute(stage, 0.03)
	if stage.last then return end
	task.wait(0.5)
	FilmKit.home(stage)
end

return Tolly
