-- How the Shore Warden fights: like a wall that walks. Every step of his breaks the floor, and after every blow comes the sea.
local Audio = require(script.Parent.Parent.Audio)
local CameraRig = require(script.Parent.Parent.CameraRig)
local Effects = require(script.Parent.Parent.Effects)
local EnemyKit = require(script.Parent.Parent.EnemyKit)
local FilmKit = require(script.Parent.Parent.FilmKit)
local Moves = require(script.Parent.Parent.Moves)
local Strokes = require(script.Parent.Parent.Strokes)
local Surf = require(script.Parent.Parent.Surf)
local Body = require(script.Parent.Parent.EnemyActors.ShoreWarden)

local Warden = {}

local up, v3, rad, rgb = Vector3.yAxis, Vector3.new, math.rad, Color3.fromRGB
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local STEP, STRIDE, REACH = Body.STEP, 4, 5.9 -- seconds and studs of one heavy step, and how far away from somebody he stands to hit them
local SPRAY, STONE, PALE = rgb(214, 236, 255), rgb(86, 76, 92), rgb(146, 130, 134)
local random = Random.new()

-- One of his steps comes down: the floor breaks, water splashes up, and the picture shakes. side: 1 for his right foot, -1 for the left
local function stamp(unit, side, strength)
	local size = unit.actor.size
	local ground = unit.spot * (v3(1.2 * side, 0, -1.7) * size)
	Strokes.crack(ground, "Magma", unit.actor.tone, 4.8 * strength * size, 1.1)
	Effects.slabs(ground, 6, 2.1 * size, 0.75 * size, 0.03)
	Effects.dustRing(ground, (2 + 1.4 * strength) * size, (0.34 + 0.14 * strength) * size, math.ceil(6 + 2 * strength), SPRAY)
	if strength >= 1 then Surf.splash(unit.actor.model.Parent, ground, (0.9 + 0.7 * strength) * size, 0.7) end
	FilmKit.shake(0.55 * strength * size)
	CameraRig.dip = math.max(CameraRig.dip, 0.7 * strength * size)
	unit.actor:jolt(-0.3 * strength)
	Audio.play(strength < 1.5 and "stone.step" or "stone.smash", 0.9 - 0.08 * strength, 0.5 + 0.25 * strength)
	Audio.play("water.touch", 0.6, 0.6)
end

local function home(stage)
	local scene, unit = stage.scene, stage.unit
	local slow = unit.actor.slow
	unit.actor:play("back")
	task.wait(0.1 * slow)
	stamp(unit, 0, 0.8)
	Audio.play("stone.leap", 0.9, 0.7)
	scene:move(unit, unit.home, 0.36 * slow, 5, STYLE.Linear)
	if EnemyKit.passed(stage) then return end
	stamp(unit, 0, 1.6)
end

-- His turn begins with a step towards us that breaks the floor.
function Warden.ready(scene, unit)
	local size, step = unit.actor.size, STEP * unit.actor.slow
	EnemyKit.present(scene, unit, "advance", { v3(5, 2.2, 19.4), v3(0.4, 5.5, 2), 53 }, { v3(4.4, 1.8, 18.4), v3(0.2, 6.2, 3.4), 54 }, step + 0.1)
	Audio.play("stone.grind")
	task.spawn(function()
		scene:move(unit, unit.home * CFrame.new(0, 0, -STRIDE * size), step, 0, STYLE.Quad, DIRECTION.In)
		if scene.poised.unit == unit then stamp(unit, -1, 1) end
	end)
end

---- Harbor Fist

local THROUGH = 0.62 -- seconds from his blow until the water comes up under those beside whom he hits
local RAISED = 5.4 -- how high up his fist meets what they hold over their heads

function Warden.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local actor = unit.actor
	local size, slow, tone = actor.size, actor.slow, actor.tone
	local more, step = size - 1, STEP * slow
	EnemyKit.open(stage, Warden.ready)

	-- The next step comes straight at us, and the camera makes room for all of his crystals
	local from = unit.home.Position
	scene:look("behind", from + v3(5, 1.5, 21.5) * size, from + v3(0.3, 5, 9) * size, 55, step + 0.08 * slow, STYLE.Quad)
	actor:play("charge", true)
	Audio.play("stone.grind")
	scene:move(unit, unit.home * CFrame.new(0, 0, -2 * STRIDE * size), step, 0, STYLE.Sine, DIRECTION.InOut)
	stamp(unit, 1, 1.25)
	task.wait(0.08 * slow)

	-- He is right before them, turns away and draws his fist far back. For a blink everything stands still
	local ground = EnemyKit.mark(stage, 6.6)
	local spot = CFrame.lookAlong(ground - Vector3.zAxis * REACH * size, Vector3.zAxis)
	if main.form then
		scene:pan("side", { ground + v3(23, 6, -13), ground + v3(0, 9.4, -0.6), 54 }, { ground + v3(20.6, 5, -11), ground + v3(0, 10, 0.4), 53 }, 1.4, STYLE.Quint)
		scene:alone(main)
	else
		scene:cameraClash(main, { v3(16.4 + 9 * more, 2.5, 0 - 3 * more), v3(0, 5.2 + 3.4 * more, -3.2 * size), 55 }, { v3(14.6 + 8 * more, 2.3, 1 - 3 * more), v3(0, 4.6 + 2.8 * more, -2.4 * size), 53 }, 1.4, STYLE.Quint)
	end
	scene:put(unit, spot * CFrame.new(0, 0, STRIDE * size))
	task.delay(step * 0.7, EnemyKit.guard, { main }, true)
	scene:move(unit, spot, step, 0, STYLE.Sine, DIRECTION.InOut)
	stamp(unit, -1, 1)
	actor:play("basic", true)
	Audio.play("stone.grind", 0.8, 0.8)
	Effects.gather(actor:where("RightHand"), tone, 5 * size, 0.34 * slow)
	task.delay(0.36 * slow, Audio.play, "stone.swing", 0.85)
	if #stage.targets > 1 then stage.reaches = function(target) return target == main and 0 or THROUGH + 0.04 * math.sign(target.ground.X - main.ground.X) end end
	task.wait(0.44 * slow)

	-- It comes down on what they hold. The floor breaks under them, and it pushes them away
	local contact = main.wound or ground + v3(0, RAISED, -1.4)
	Effects.burst(contact, "sparkle", tone, 18, 0.9)
	Effects.burst(contact, "shard", SPRAY, 10, 0.8)
	Audio.play("hit.metal", 0.7)
	if not main.form then
		Strokes.crack(main.ground, "Magma", tone, 11 * size, 1.5)
		Effects.slabs(main.ground, 9, 3 * size, 1.2 * size, 0.12)
		Effects.shockwave(main.ground + up * 0.2, tone, 16 * size, 0.5)
		Effects.dustRing(main.ground, 5.6 * size, 0.6 * size, 10, SPRAY)
	end
	FilmKit.shake(1.3 * size)
	CameraRig.dip = 1
	local struck = os.clock()
	Moves.blow(stage, 0.13, nil, EnemyKit.driven(main, 3))
	if not main.form and not main.fallen then
		scene:look(scene.sun, workspace.CurrentCamera.CFrame.Position + v3(0, 0, 1.6), main.ground + v3(0, 4.8, -0.8), 54, 0.6, STYLE.Quad)
		task.delay(EnemyKit.HOLDS, EnemyKit.skid, main, 0.3)
	end
	task.wait(0.26 * slow)
	local fist = actor:where("RightHand") * v3(1, 0, 1) + up * main.ground.Y
	Effects.burst(fist + up * 0.5, "shard", tone, 8, 0.7)
	Audio.play("stone.smash", 0.9, 0.7)
	FilmKit.shake(0.7)
	if stage.reaches then
		-- His fist stays in the floor, and what is below it has to come out somewhere
		local center, x = scene.CENTER, (main.ground.X - scene.CENTER.X) * 0.7
		local side = x > 1 and -1 or 1
		scene:pan("behind", { center + v3(x + 8 * side, 9.6, 38), center + v3(x, 5, 12), 48 }, { center + v3(x + 6.6 * side, 8.8, 36), center + v3(x, 4.8, 12), 47 }, 1.1, STYLE.Quad)
		for _, target in stage.targets do
			if target == main then continue end
			EnemyKit.guard({ target })
			local goal, late = target.ground - Vector3.zAxis * 0.8, struck + THROUGH + 0.04 * math.sign(target.ground.X - main.ground.X) - os.clock()
			for i = 1, 4 do
				local place = fist:Lerp(goal, i / 5)
				task.delay(late * i / 5, function()
					Strokes.crack(place, "Magma", tone, 3 + 0.5 * i, 0.9)
					Effects.slabs(place, 3, 1.1, 0.8, 0.02)
					Audio.play("stone.row", 0.9 - 0.05 * i, 0.5)
				end)
			end
			task.delay(late, function()
				Surf.jet(goal, 3.4, 11, 0.8)
				Surf.splash(scene.folder, target.ground, 3.4, 0.9)
				Strokes.crack(goal, "Magma", tone, 7, 1.1)
				Audio.play("wish.splash", 1, 0.8)
				FilmKit.shake(0.8)
			end)
		end
		task.wait(struck + THROUGH + 0.62 - os.clock())
	else
		task.wait(0.35)
	end
	task.spawn(home, stage)
	task.wait(0.22)
	scene:cameraBack()
end

---- Breakwater

local FIRST, LAST, ROWS, ROW_TIME = -7, 13, 5, 0.075 -- where the rows of stones come up, how many there are, and seconds between two

-- Blocks of a breakwater come out of the ground, row after row, each higher than the one before. The last one stands right before the
-- heroes, and what comes behind it goes over their heads. Returns the seconds until all of them stand.
local function breakwater(stage)
	local center, tone = stage.scene.CENTER, stage.unit.actor.tone
	for row = 1, ROWS do
		local far = (row - 1) / (ROWS - 1)
		task.delay((row - 1) * ROW_TIME, function()
			local count, wide = 2 + row, 3 + 9.5 * far
			local z = FIRST + (LAST - FIRST) * far
			for i = 1, count do
				local x = ((i - 0.5) / count * 2 - 1) * wide + random:NextNumber(-0.4, 0.4)
				local tall = (1.6 + 1.9 * far) * random:NextNumber(0.85, 1.15)
				local place = CFrame.new(center + v3(x, -0.2, z + random:NextNumber(-0.5, 0.5))) * CFrame.Angles(rad(8 + 10 * far), random:NextNumber(0, 6), rad(random:NextNumber(-8, 8)))
				Strokes.rise("Boulder", nil, STONE:Lerp(PALE, 0.3 * (i % 3)), place, v3(1.15, 1.5, 1.05) * tall, 1.15 - (row - 1) * ROW_TIME, { grows = 0.09, ends = "sink" })
				if (i + row) % 2 == 0 then Strokes.rise("Fang", "Gem", tone, place * CFrame.new(tall * 0.7, 0, 0.2) * CFrame.Angles(0, 0, rad(-18)), tall * 0.34, 1.05 - (row - 1) * ROW_TIME, { grows = 0.12, ends = "sink", shine = 0.6 }) end
				if i % 2 == 0 then Surf.jet(place.Position, 1.6 + far, 4 + 5 * far, 0.7) end
			end
			CameraRig.dip = 0.7
			FilmKit.shake(0.5 + 0.3 * far)
			Audio.play("stone.row", 0.9 - far * 0.25)
			if row % 2 == 1 then Audio.play("water.plunge", 0.7 + 0.1 * row, 0.7) end
		end)
	end
	return (ROWS - 1) * ROW_TIME
end

-- How all of them are hit, one after the other from the left of the picture to the right.
local function inTurn(stage)
	local first = math.huge
	for _, target in stage.targets do first = math.min(first, target.ground.X) end
	stage.reaches = function(target) return 0.04 * (target.ground.X - first) / 6 end
end

-- The team from the front, while water washes around it. He isn't in this picture: his shoulder would hang in its corner.
local function washed(stage, seconds)
	local scene, center = stage.scene, stage.scene.CENTER
	scene:pan("front", { center + v3(-13.8, 8, 3), center + v3(-1.4, 3, 18), 52 }, { center + v3(-12, 5.8, 2.4), center + v3(-0.8, 3, 18), 50 }, seconds, STYLE.Quad)
	scene:without(stage.unit)
end

function Warden.skill(stage)
	if stage.scene.reign.changed then return Warden.wave(stage) end
	local scene, unit = stage.scene, stage.unit
	local actor, center = unit.actor, scene.CENTER
	local size, slow, tone = actor.size, actor.slow, actor.tone
	EnemyKit.open(stage, Warden.ready)

	-- He draws himself up. The light of his heart goes into both fists
	local at = unit.spot.Position
	scene:look("behind", at + v3(4 * size, 1.9, 14 * size), at + v3(0.2, 6.8 * size, 0), 60, 0.5 * slow, STYLE.Quad)
	actor:play("gather", true)
	Effects.gather(at + up * 5.4 * size, tone, 7 * size, 0.6 * slow)
	Audio.play("stone.gather", 0.85)
	Audio.play("water.rise", 0.7)
	task.wait(0.62 * slow)

	-- They come down, and the old harbor stands up again, all the way to the heroes
	scene:pan("behind", { center + v3(3.2, 3.4, 31), center + v3(0, 6, -2), 54 }, { center + v3(2.2, 3.2, 29), center + v3(0, 5, 0), 54 }, 0.9, STYLE.Quad)
	EnemyKit.guard(stage.targets)
	actor:play("skill", true)
	task.wait(0.06 * slow)
	stamp(unit, 0, 2.4)
	Strokes.crack(unit.ground + v3(0, 0, 3), "Magma", tone, 16, 1.4)
	Effects.shockwave(unit.ground + up * 0.2, tone, 28, 0.6)
	task.wait(0.05)
	task.wait(breakwater(stage))

	-- The sea breaks on it, and over it
	task.wait(0.1)
	washed(stage, 1.1)
	inTurn(stage)
	task.spawn(Surf.breaker, CFrame.lookAlong(center + v3(0, 0, 7), Vector3.zAxis), CFrame.lookAlong(center + v3(0, 0, 11.5), Vector3.zAxis), 32, 7, 0.16)
	task.wait(0.1)
	FilmKit.shake(1.6)
	Audio.play("stone.quake", 0.85)
	Audio.play("wish.splash", 0.6)
	stage.land()
	for _, target in stage.targets do
		if not target.form then Effects.dustRing(target.ground, 3.4, 0.6, 7, SPRAY) end
	end
	task.wait(1)
	task.spawn(home, stage)
	task.wait(0.2)
	scene:cameraBack()
end

---- Drowning Wave

-- After the tide has come in he doesn't need stones any more: he lifts the whole sea over his head, and lets go of it.
function Warden.wave(stage)
	local scene, unit = stage.scene, stage.unit
	local actor, center, sea = unit.actor, scene.CENTER, scene.reign.sea
	local size, slow, tone = actor.size, actor.slow, actor.tone
	EnemyKit.open(stage, Warden.ready)

	-- The water draws back from the stage, and it gets darker behind him
	local at = unit.spot.Position
	scene:look("behind", at + v3(-5 * size, 1.6, 14.5 * size), at + v3(0.4, 6.4 * size, -4), 62, 0.6 * slow, STYLE.Quad)
	actor:play("heave", true)
	sea:tide(-1.6, nil, 0.7)
	Audio.play("water.rise", 0.5)
	Audio.play("stone.gather", 0.7)
	Effects.gather(at + up * 5 * size, tone, 7 * size, 0.6 * slow)
	local high, wide, from, to = 17, 50, -52, 9
	local function line(z) return CFrame.lookAlong(center + Vector3.zAxis * z, Vector3.zAxis) end
	local function when(z) return (0.34 + 1.02 * (z - from) / (to - from)) * slow end -- the seconds until its middle is there
	task.delay(when(from), Surf.breaker, line(from), line(to), wide, high, 1.02 * slow, scene.reign.sky.folder)
	-- It bursts on his back and goes over him. From then on he is somewhere in the water, or his fists and his light would stick out of it
	local stands = at.Z - center.Z
	task.delay(when(stands - 3), function()
		Audio.play("water.plunge", 0.8, 0.8)
		for _, place in { v3(0, 4.6, 3), v3(-2.4, 5.6, 2.4), v3(2.4, 5.6, 2.4), v3(-1.6, 1.4, 3.4), v3(1.6, 1.4, 3.4) } do Effects.burst(at + place * size, "puff", SPRAY, 3, 1.4) end
	end)
	task.delay(when(stands + 0.6), scene.without, scene, unit)
	task.wait(0.62 * slow)
	FilmKit.shake(0.7)

	-- The team sees it come, higher and higher, over him and over everything
	scene:pan("behind", { center + v3(2.6, 2.2, 28.5), center + v3(0, 8, -6), 62 }, { center + v3(1.4, 2, 26.6), center + v3(0, 9.6, 2), 64 }, 0.76 * slow, STYLE.Quad, DIRECTION.In)
	EnemyKit.guard(stage.targets, true)
	Audio.play("wish.dive", 0.7)
	for i = 1, 4 do task.delay(0.15 * i, FilmKit.shake, 0.25 * i) end
	task.wait(0.74 * slow)

	-- And it breaks
	washed(stage, 1.2)
	inTurn(stage)
	FilmKit.shake(2)
	CameraRig.dip = 1.4
	Audio.play("wish.splash", 0.5)
	Audio.play("boom.deep", 0.8)
	stage.land()
	sea:tide(0.14, 24, 1.1)
	for i, target in stage.targets do
		if not target.form then task.delay(0.04 * i, Surf.jet, target.ground - Vector3.zAxis * 1.6, 3, 7, 0.7) end
	end
	task.wait(1.05)
	task.spawn(home, stage)
	task.wait(0.2)
	scene:cameraBack()
end

return Warden
