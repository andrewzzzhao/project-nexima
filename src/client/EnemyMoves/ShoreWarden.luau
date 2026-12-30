-- How the Shore Warden fights: like a wall that walks. Every step of his breaks the floor, and after every blow comes the sea.
local Audio = require(script.Parent.Parent.Audio)
local CameraRig = require(script.Parent.Parent.CameraRig)
local Drowned = require(script.Parent.Parent.Drowned)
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
	Surf.crack(ground, 4.8 * strength * size, 1.1)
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

local ENDS = 0.2 -- seconds from the last blow until the picture goes on to the face of whoever he has hit

-- His turn begins with a step towards us that breaks the floor, every other time seen from the other side.
local lead = -1 -- 1: from his left, or -1
function Warden.ready(scene, unit)
	local size, step = unit.actor.size, STEP * unit.actor.slow
	lead = -lead
	EnemyKit.present(scene, unit, "advance", { v3(5 * lead, 2.2, 19.4), v3(0.4 * lead, 5.5, 2), 53 }, { v3(4.4 * lead, 1.8, 18.4), v3(0.2 * lead, 6.2, 3.4), 54 }, step + 0.1)
	Audio.play("stone.grind")
	task.spawn(function()
		scene:move(unit, unit.home * CFrame.new(0, 0, -STRIDE * size), step, 0, STYLE.Quad, DIRECTION.In)
		if scene.poised.unit == unit then stamp(unit, -1, 1) end
	end)
end

---- Harbor Fist

local THROUGH = 0.62 -- seconds from his blow until the water comes up under those beside whom he hits
local RAISED = 5.4 -- how high up it meets what they hold over their heads
local FALLS = 0.2 -- seconds after it until what he hits with is in the floor

-- The next step comes straight at us, and the camera makes room for all of his crystals.
local function approach(stage, act)
	local scene, unit = stage.scene, stage.unit
	local size, slow, from = unit.actor.size, unit.actor.slow, unit.home.Position
	scene:look("behind", from + v3(5 * lead, 1.5, 21.5) * size, from + v3(0.3 * lead, 5, 9) * size, 55, (STEP + 0.08) * slow, STYLE.Quad)
	unit.actor:play(act, true)
	Audio.play("stone.grind")
	scene:move(unit, unit.home * CFrame.new(0, 0, -2 * STRIDE * size), STEP * slow, 0, STYLE.Sine, DIRECTION.InOut)
	stamp(unit, 1, 1.25)
	task.wait(0.08 * slow)
end

-- He is right before them, turns away and draws his fist far back. For a blink everything stands still. Returns when it comes down, and
-- from which side one sees that.
local function fist(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local actor, side = unit.actor, 1
	local size, slow, tone = actor.size, actor.slow, actor.tone
	local more, step = size - 1, STEP * slow
	approach(stage, "charge")
	local ground = EnemyKit.mark(stage, 6.6)
	local spot = CFrame.lookAlong(ground - Vector3.zAxis * REACH * size, Vector3.zAxis)
	if main.form then
		scene:pan("side", { ground + v3(23, 6, -13), ground + v3(0, 9.4, -0.6), 54 }, { ground + v3(20.6, 5, -11), ground + v3(0, 10, 0.4), 53 }, 1.4, STYLE.Quint)
		scene:alone(main)
	else
		side = scene:cameraClash(main, { v3(16.4 + 9 * more, 2.5, 0 - 3 * more), v3(0, 5.2 + 3.4 * more, -3.2 * size), 55 }, { v3(14.6 + 8 * more, 2.3, 1 - 3 * more), v3(0, 4.6 + 2.8 * more, -2.4 * size), 53 }, 1.4, STYLE.Quint)
	end
	scene:put(unit, spot * CFrame.new(0, 0, STRIDE * size))
	task.delay(step * 0.7, EnemyKit.guard, { main }, true)
	scene:move(unit, spot, step, 0, STYLE.Sine, DIRECTION.InOut)
	stamp(unit, -1, 1)
	actor:play("basic", true)
	Audio.play("stone.grind", 0.8, 0.8)
	Effects.gather(actor:where("RightHand"), tone, 5 * size, 0.34 * slow)
	task.delay(0.36 * slow, Audio.play, "stone.swing", 0.85)
	task.wait(0.44 * slow)
	return side
end

-- Or it is his anchor: he pulls it off the floor, swings it around himself once on its chain, and lets it crash down from the other side.
-- One sees that over the shoulder of whoever it is meant for.
local FAR, LUNGE = 9.8, 1.9 -- how far away from them he stands when it hits, and how long the step is that he takes for it
local function anchor(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local actor, ground = unit.actor, main.ground
	local gear, act, size, slow = actor.gear, Body.acts.swing, actor.size, actor.slow
	gear.paid = 1.5
	Audio.play("chain.pull")
	approach(stage, "haul")

	local side = ground.X > scene.CENTER.X and -1 or 1
	local spot = EnemyKit.before(ground, FAR * size, 24, -side)
	local function view(from, fov) return { ground + from, CameraRig.aim(ground + from, ground, fov, 0.5 - 0.22 * side, 0.98), fov } end
	scene:pan("behind", view(v3(4.7 * side, 4.4, 10.4), 60), view(v3(4.2 * side, 3.9, 9.4), 57), 1.3, STYLE.Quad)
	scene:alone(main)
	scene:put(unit, spot * CFrame.new(0, 0, LUNGE * size))
	actor:play("swing", true, true)
	gear.paid, gear.goal = 3.7, ground + up * RAISED + (spot.Position - ground).Unit * 1.4
	EnemyKit.eye(main, spot.Position + up * 7.4 * size)
	Audio.play("swing.huge", 0.8)
	Audio.play("chain.pull", 0.85)
	task.delay(0.12, EnemyKit.guard, { main }, true)
	task.delay(0.24 * slow, Audio.play, "swing.heavy", 0.7)
	task.delay(0.5 * slow, Audio.play, "stone.swing", 0.75)
	task.delay(0.5 * slow, Audio.play, "chain.pull", 1.1)
	task.wait(act.steps * slow)
	task.spawn(function()
		scene:move(unit, spot, (act.hit - act.steps - 0.02) * slow, 0, STYLE.Sine, DIRECTION.In)
		stamp(unit, -1, 1.1)
	end)
	task.wait((act.hit - act.steps) * slow)
	EnemyKit.eye(main, nil)
	return side
end

local times = 0 -- how many there have been
function Warden.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local actor, ground = unit.actor, main.ground
	local size, slow, tone = actor.size, actor.slow, actor.tone
	EnemyKit.open(stage, Warden.ready)
	if #stage.targets > 1 then stage.reaches = function(target) return target == main and 0 or THROUGH + 0.04 * math.sign(target.ground.X - main.ground.X) end end
	times += 1
	local thrown = times % 2 == 0 and not main.form
	local side = (thrown and anchor or fist)(stage)

	-- It comes down on what they hold. The floor breaks under them, and it pushes them away
	local contact = main.wound or ground + v3(0, RAISED, -1.4)
	Effects.burst(contact, "sparkle", tone, 18, 0.9)
	Effects.burst(contact, "shard", SPRAY, 10, 0.8)
	Audio.play("hit.metal", 0.7)
	if not main.form then
		Surf.crack(main.ground, 11 * size, 1.5)
		Effects.slabs(main.ground, 9, 3 * size, 1.2 * size, 0.12)
		Effects.shockwave(main.ground + up * 0.2, tone, 16 * size, 0.5)
		Effects.dustRing(main.ground, 5.6 * size, 0.6 * size, 10, SPRAY)
	end
	FilmKit.shake(1.3 * size)
	CameraRig.dip = 1
	local struck = os.clock()
	Moves.blow(stage, 0.13, nil, EnemyKit.driven(main, 3))
	if not main.form and not main.fallen then
		if not thrown then scene:look(scene.sun, workspace.CurrentCamera.CFrame.Position + v3(0, 0, 1.6), main.ground + v3(0, 4.8, -0.8), 54, 0.6, STYLE.Quad) end
		task.delay(EnemyKit.HOLDS, EnemyKit.skid, main, 0.3)
	end
	task.wait(FALLS * slow)
	local place = (thrown and actor.gear.foot or actor:where("RightHand")) * v3(1, 0, 1) + up * ground.Y
	Effects.burst(place + up * 0.5, "shard", tone, 8, 0.7)
	if thrown then
		Surf.crack(place, 6 * size, 1)
		Effects.slabs(place, 6, 1.8 * size, 0.8 * size, 0.02)
	end
	Audio.play("stone.smash", 0.9, 0.7)
	FilmKit.shake(0.7)
	if stage.reaches then
		-- It stays in the floor, and what is below has to come out somewhere
		local center, x = scene.CENTER, (main.ground.X - scene.CENTER.X) * 0.7
		local way = x > 1 and -1 or 1
		scene:pan("behind", { center + v3(x + 8 * way, 9.6, 38), center + v3(x, 5, 12), 48 }, { center + v3(x + 6.6 * way, 8.8, 36), center + v3(x, 4.8, 12), 47 }, 1.1, STYLE.Quad)
		for _, target in stage.targets do
			if target == main then continue end
			EnemyKit.guard({ target })
			local goal, late = target.ground - Vector3.zAxis * 0.8, struck + THROUGH + 0.04 * math.sign(target.ground.X - main.ground.X) - os.clock()
			for i = 1, 4 do
				local spot = place:Lerp(goal, i / 5)
				task.delay(late * i / 5, function()
					Surf.crack(spot, 3 + 0.5 * i, 0.9)
					Effects.slabs(spot, 3, 1.1, 0.8, 0.02)
					Audio.play("stone.row", 0.9 - 0.05 * i, 0.5)
				end)
			end
			task.delay(late, function()
				Surf.jet(goal, 3.4, 11, 0.8)
				Surf.splash(scene.folder, target.ground, 3.4, 0.9)
				Surf.crack(goal, 7, 1.1)
				Audio.play("wish.splash", 1, 0.8)
				FilmKit.shake(0.8)
			end)
		end
		task.wait(struck + THROUGH + 0.04 + ENDS - os.clock())
	else
		task.wait(0.04)
	end
	if thrown then
		actor.gear.paid = nil -- he pulls it back to him
		Audio.play("chain.pull", 1.2, 0.8)
	end
	EnemyKit.leave(stage, side, home)
end

---- Breakwater

local FIRST, LAST, ROWS, ROW_TIME = -7, 10.4, 5, 0.075 -- where the rows of stones come up, how many there are, and seconds between two
local STANDS = 0.84 -- seconds until the sea has taken all of them again
local SEA = { from = -17, to = 9.6, wide = 70, high = 10, seconds = 0.44 } -- the wave that comes after them

-- Blocks of a breakwater come out of the ground, row after row, each higher than the one before. The last one stands right before the
-- heroes, and what comes behind it goes over their heads.
local function breakwater(stage)
	local center, tone = stage.scene.CENTER, stage.unit.actor.tone
	for row = 1, ROWS do
		local far = (row - 1) / (ROWS - 1)
		task.delay((row - 1) * ROW_TIME, function()
			local count, wide = 2 + row, 3 + 9.5 * far
			local z = FIRST + (LAST - FIRST) * far
			for i = 1, count do
				local x = ((i - 0.5) / count * 2 - 1) * wide + random:NextNumber(-0.4, 0.4)
				local tall = (1.6 + 1.2 * far) * random:NextNumber(0.85, 1.15)
				local place = CFrame.new(center + v3(x, -0.2, z + random:NextNumber(-0.5, 0.5))) * CFrame.Angles(rad(8 + 10 * far), random:NextNumber(0, 6), rad(random:NextNumber(-8, 8)))
				Strokes.rise("Boulder", nil, STONE:Lerp(PALE, 0.3 * (i % 3)), place, v3(1.15, 1.5, 1.05) * tall, STANDS - (row - 1) * ROW_TIME, { grows = 0.09, ends = "sink" })
				if (i + row) % 2 == 0 then Strokes.rise("Fang", "Gem", tone, place * CFrame.new(tall * 0.7, 0, 0.2) * CFrame.Angles(0, 0, rad(-18)), tall * 0.34, STANDS - 0.1 - (row - 1) * ROW_TIME, { grows = 0.12, ends = "sink", shine = 0.6 }) end
				if i % 2 == 0 then Surf.jet(place.Position, 1.6 + far, 4 + 5 * far, 0.7) end
			end
			CameraRig.dip = 0.7
			FilmKit.shake(0.5 + 0.3 * far)
			Audio.play("stone.row", 0.9 - far * 0.25)
			if row % 2 == 1 then Audio.play("water.plunge", 0.7 + 0.1 * row, 0.7) end
		end)
	end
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
	Surf.crack(unit.ground + v3(0, 0, 3), 16, 1.4)
	Effects.shockwave(unit.ground + up * 0.2, tone, 28, 0.6)
	task.wait(0.05)
	breakwater(stage)

	-- The sea comes after them, round and green, bends over the last row and breaks on whoever stands behind it
	task.wait(0.06)
	local function line(z) return CFrame.lookAlong(center + Vector3.zAxis * z, Vector3.zAxis) end
	task.spawn(Surf.breaker, line(SEA.from), line(SEA.to), SEA.wide, SEA.high, SEA.seconds, nil, nil, true)
	task.delay(SEA.seconds * 0.4, Audio.play, "wish.dive", 0.9)
	task.wait(SEA.seconds)
	inTurn(stage)
	FilmKit.shake(1.6)
	CameraRig.dip = 1
	Audio.play("stone.quake", 0.85)
	Audio.play("wish.splash", 0.6)
	stage.land()
	task.wait(0.2)

	-- It runs off between their feet
	washed(stage, 0.6)
	for i, target in stage.targets do
		if target.form then continue end
		Effects.dustRing(target.ground, 3.4, 0.5, 6, SPRAY)
		task.delay(0.03 * i, Surf.jet, target.ground - Vector3.zAxis * 1.4, 2.4, 5, 0.6)
	end
	task.wait(0.4)
	EnemyKit.leave(stage, 1, home)
end

---- Drowning Wave

local CLEARS = 0.14 -- seconds under water until one sees who is hit: no numbers before that

-- After the tide has come in he doesn't need stones any more: he lifts the whole sea over his head, and lets go of it.
function Warden.wave(stage)
	local scene, unit = stage.scene, stage.unit
	local actor, center, sea, light = unit.actor, scene.CENTER, scene.reign.sea, scene.light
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
	local high, wide, from, to = 20, 126, -52, 9 -- both of its ends are outside of the picture, and it hides the gates
	local function line(z) return CFrame.lookAlong(center + Vector3.zAxis * z, Vector3.zAxis) end
	local function when(z) return (0.34 + 1.02 * (z - from) / (to - from)) * slow end -- the seconds until its middle is there
	task.delay(when(from), Surf.breaker, line(from), line(to), wide, high, 1.02 * slow, scene.reign.sky.folder, true)
	task.delay(when(from) - 0.12, light.bare, light, 0.25)
	-- It bursts on his back and goes over him. From then on he is somewhere in the water, or his fists and his light would stick out of it
	local stands = at.Z - center.Z
	task.delay(when(stands - 3), function()
		Audio.play("water.plunge", 0.8, 0.8)
		for _, place in { v3(0, 4.6, 3), v3(-2.4, 5.6, 2.4), v3(2.4, 5.6, 2.4), v3(-1.6, 1.4, 3.4), v3(1.6, 1.4, 3.4) } do Effects.burst(at + place * size, "puff", SPRAY, 3, 1.4) end
	end)
	task.delay(when(stands + 0.6), scene.without, scene, unit)
	task.wait(0.62 * slow)
	FilmKit.shake(0.7)

	-- The team sees it come, higher and higher, over him and over everything. He stands in the gap between two of them
	scene:pan("behind", { center + v3(0.2, 2.2, 28.5), center + v3(0, 8, -6), 62 }, { center + v3(-0.2, 2, 26.6), center + v3(0, 10.4, 2), 64 }, 0.76 * slow, STYLE.Quad, DIRECTION.In)
	EnemyKit.guard(stage.targets, true)
	Audio.play("wish.dive", 0.7)
	for i = 1, 4 do task.delay(0.15 * i, FilmKit.shake, 0.25 * i) end
	task.wait(0.74 * slow)

	-- And it breaks. For a moment they are far below the surface, and it is quiet there
	scene:pan("front", { center + v3(-8.8, 7.4, 2.6), center + v3(-0.9, 4.6, 18), 53 }, { center + v3(-7, 6.8, 4), center + v3(-0.7, 4.9, 18), 51 }, Drowned.LASTS + 0.1, STYLE.Sine)
	scene:without(unit)
	sea:hide(true)
	scene.reign.sky:turn("under", 0)
	light:bare()
	Drowned.show(scene, stage.targets)
	CameraRig.atCut(function()
		sea:hide(false)
		scene.reign.sky:turn("tide", 0)
	end)
	Audio.duck(0.3, 0.1)
	Audio.play("wish.splash", 0.4)
	Audio.play("boom.deep", 0.7)
	task.wait(CLEARS)
	stage.land()
	task.wait(Drowned.LASTS - CLEARS)

	-- Then it is gone, and they come down on the floor again
	washed(stage, 0.7)
	sea:tide(0.14, 24, 0.7)
	Audio.duck(1, 0.5)
	Audio.play("water.plunge", 0.7)
	task.wait(0.13)
	FilmKit.shake(1.3)
	CameraRig.dip = 1
	Audio.play("wish.splash", 0.7)
	for i, target in stage.targets do
		if target.form then continue end
		Surf.splash(scene.folder, target.ground - Vector3.zAxis, 2, 0.6)
		task.delay(0.02 * i, Surf.jet, target.ground - Vector3.zAxis * 1.6, 2.6, 6, 0.6)
	end
	task.wait(0.25)
	task.spawn(home, stage)
	task.wait(0.1)
	scene:cameraBack()
end

return Warden
