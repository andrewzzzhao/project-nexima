-- How the Shard Golem fights: slowly, and whatever it does can be felt in the ground.
local Audio = require(script.Parent.Parent.Audio)
local CameraRig = require(script.Parent.Parent.CameraRig)
local Effects = require(script.Parent.Parent.Effects)
local EnemyKit = require(script.Parent.Parent.EnemyKit)
local FilmKit = require(script.Parent.Parent.FilmKit)
local Moves = require(script.Parent.Parent.Moves)
local Strokes = require(script.Parent.Parent.Strokes)
local Body = require(script.Parent.Parent.EnemyActors.ShardGolem)

local Golem = {}

local up, v3 = Vector3.yAxis, Vector3.new
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local STEP, STRIDE, REACH = Body.STEP, 4, 5.9 -- seconds and studs of one heavy step, and how far away from somebody it stands to hit them
local ICE_DUST = Color3.fromRGB(214, 236, 255)
local FORMS = { "Fang", "Fan", "Twins", "Needles", "Stump" } -- shapes of ice. All of them are about 4 studs high and lean forwards
local random = Random.new()

-- Something heavy comes down on the ground: the dust flies, the camera gives way, and it goes through the golem itself.
local function thud(unit, ground, strength)
	local size = unit.actor.size
	Effects.dustRing(ground, (1.8 + 1.3 * strength) * size, (0.3 + 0.12 * strength) * size, math.ceil(5 + 2 * strength), Body.dust)
	FilmKit.shake(0.4 * strength * size)
	CameraRig.dip = math.max(CameraRig.dip, 0.6 * strength * size)
	unit.actor:jolt(-0.3 * strength)
	Audio.play(strength < 1.5 and "stone.step" or "stone.smash", (1.15 - 0.1 * strength) / size ^ 0.4, 0.35 + 0.25 * strength)
end

-- The floor breaks under one of its steps. side: 1 for its right foot, -1 for the left one
local function stamp(unit, side, strength, color)
	local size = unit.actor.size
	local ground = unit.spot * (v3(1.2 * side, 0, -1.7) * size)
	Strokes.crack(ground, "Gem", color, 4.6 * strength * size, 0.9)
	Effects.slabs(ground, 5, 2 * size, 0.7 * size, 0.02)
	thud(unit, ground, strength)
end

-- One heavy leap back to its place, while the picture stays with whoever it has hit. Only if nobody else has the next one, one
-- sees and feels how it lands there.
local function home(stage)
	local scene, unit = stage.scene, stage.unit
	local size, slow = unit.actor.size, unit.actor.slow
	unit.actor:play("back")
	task.wait(0.1 * slow)
	thud(unit, unit.spot.Position, 0.8)
	Audio.play("stone.leap", 1.1, 0.7)
	scene:move(unit, unit.home, 0.36 * slow, 5, STYLE.Linear)
	if EnemyKit.passed(stage) then return end
	thud(unit, unit.home.Position, 2)
	Effects.slabs(unit.home.Position, 7, 3.4 * size, 0.9 * size, 0.04)
end

-- Both sides from behind the team, for blows of a guardian that reach several of them: it towers over the heroes before it.
local function overlook(stage, seconds)
	local center = stage.scene.CENTER
	local x = (stage.main.ground.X - center.X) * 0.7
	local side = x > 1 and -1 or 1
	stage.scene:pan("behind", { center + v3(x + 7.5 * side, 9.4, 37), center + v3(x, 4.6, 12), 46 }, { center + v3(x + 6 * side, 8.4, 34.5), center + v3(x, 4.2, 12), 45 }, seconds, STYLE.Quad)
end

-- Its turn begins with a step towards us that breaks the floor.
function Golem.ready(scene, unit)
	local size, step = unit.actor.size, STEP * unit.actor.slow
	EnemyKit.present(scene, unit, "advance", { v3(4.6, 2.5, 17.4), v3(0.4, 4.9, 2), 52 }, { v3(4.1, 2.1, 16), v3(0.2, 5.3, 3.4), 52 }, step + 0.06)
	Audio.play("stone.grind")
	task.spawn(function()
		scene:move(unit, unit.home * CFrame.new(0, 0, -STRIDE * size), step, 0, STYLE.Quad, DIRECTION.In)
		if scene.poised.unit == unit then stamp(unit, -1, 1, unit.actor.tone) end
	end)
end

---- Crush

local THROUGH = 0.56 -- seconds from the blow of a guardian until it has got through the ground to those beside whom it hits
local RAISED = 5.4 -- how high up its fist meets what they hold over their heads
local times = 0 -- how many there have been: every other one comes with the other hand, and is seen from the other side

-- Ice runs through the ground from its fist to the feet of somebody.
local function fissure(stage, from, goal, seconds)
	local count = 5
	for i = 1, count do
		task.delay(seconds * i / count, function()
			local place = from:Lerp(goal, i / count) + v3(random:NextNumber(-0.4, 0.4), 0, random:NextNumber(-0.4, 0.4))
			local way = (goal - from).Unit
			Strokes.rise(FORMS[i % #FORMS + 1], "Frost", stage.color, CFrame.lookAlong(place, way) * CFrame.Angles(-0.3, 0, 0), (1.9 + 0.45 * i) / 4, 0.4, { grows = 0.07, ends = "break", shine = 0.45 })
			Effects.burst(place + up * 0.3, "puff", ICE_DUST, 1, 0.6)
			Audio.play("stone.row", 1.2 - 0.05 * i, 0.5)
		end)
	end
end

function Golem.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local size, slow = unit.actor.size, unit.actor.slow
	local more, step = size - 1, STEP * slow
	EnemyKit.open(stage, Golem.ready)

	-- The next step comes straight at us
	unit.actor:play("charge", true)
	Audio.play("stone.grind")
	scene:move(unit, unit.home * CFrame.new(0, 0, -2 * STRIDE * size), step, 0, STYLE.Sine, DIRECTION.InOut)
	stamp(unit, 1, 1.25, stage.color)
	task.wait(0.05 * slow)

	-- The one after that is right before them. It turns away and draws its fist back, and they look up at it and hold on to what they
	-- have
	local ground, side = EnemyKit.mark(stage, 6.6), 1
	local spot = CFrame.lookAlong(ground - Vector3.zAxis * REACH * size, Vector3.zAxis)
	times += 1
	if main.form then
		scene:pan("front", { ground + v3(-14, 2.6, -17.5), ground + v3(0.6, 9.6, 0), 62 }, { ground + v3(-12.4, 2.4, -15.8), ground + v3(0.4, 10.4, 0), 61 }, 1.3, STYLE.Quint) -- past its fist, up to her face
		scene:alone(main)
	else
		side = scene:cameraClash(main, { v3(12.8 + 9 * more, 2.6, 0.4 - 3 * more), v3(0, 4.8 + 3.4 * more, -3 * size), 54 }, { v3(11.4 + 8 * more, 2.4, 1.4 - 3 * more), v3(0, 4.3 + 2.8 * more, -2.2 * size), 53 }, 1.3, STYLE.Quint, times % 2 == 0)
	end
	if side < 0 then -- it has walked with the other foot first
		unit.actor:play("chargeLeft", true, true)
		unit.actor:skip(step + 0.05 * slow)
	end
	scene:put(unit, spot * CFrame.new(0, 0, STRIDE * size))
	task.delay(step * 0.7, EnemyKit.guard, { main }, true)
	scene:move(unit, spot, step, 0, STYLE.Sine, DIRECTION.InOut)
	stamp(unit, -side, 1, stage.color)
	unit.actor:play(side > 0 and "basic" or "basicLeft", true)
	Audio.play("stone.grind", 0.9, 0.7)
	task.delay(0.36 * slow, Audio.play, "stone.swing")
	if #stage.targets > 1 then stage.reaches = function(target) return target == main and 0 or THROUGH end end
	task.wait(0.44 * slow)

	-- It comes down on that. The floor breaks under them first, and then it pushes them away
	local contact = main.wound or ground + v3(0, RAISED, -1.4)
	Effects.burst(contact, "sparkle", ICE_DUST, 16, 0.8)
	Effects.burst(contact, "shard", stage.color, 10, 0.8)
	Audio.play("hit.metal", 0.8)
	if not main.form then
		Strokes.crack(main.ground, "Gem", stage.color, 10 * size, 1.3)
		Effects.slabs(main.ground, 8, 3 * size, 1.1 * size, 0.1)
		Effects.shockwave(main.ground + up * 0.2, stage.color, 15 * size, 0.5)
		Effects.dustRing(main.ground, 5.4 * size, 0.55 * size, 9)
	end
	FilmKit.shake(1.1 * size)
	CameraRig.dip = 1
	Moves.blow(stage, 0.12, nil, EnemyKit.driven(main, 3))
	if not main.form and not main.fallen then
		scene:look(scene.sun, workspace.CurrentCamera.CFrame.Position + v3(0, 0.2, 2), main.ground + v3(0, 3.5, -0.4), 46, 1, STYLE.Quad)
		task.delay(EnemyKit.HOLDS, EnemyKit.skid, main, 0.3)
	end
	task.wait(0.22 * slow)
	local fist = unit.actor:where(side > 0 and "RightHand" or "LeftHand") * v3(1, 0, 1) + up * main.ground.Y
	thud(unit, fist, 1.3)
	Effects.burst(fist + up * 0.5, "shard", stage.color, 8, 0.7)
	if stage.reaches then
		task.wait(0.12)
		overlook(stage, 1)
		for _, target in stage.targets do
			if target ~= main then fissure(stage, fist, target.ground - Vector3.zAxis * 1.4, THROUGH - 0.36) end
		end
		task.wait(0.62) -- until it has got to them
	else
		task.wait(0.12)
	end
	task.spawn(home, stage)
	task.wait(0.2)
	scene:cameraBack()
end

---- Shatterquake

local ROWS, ROW_TIME, FIRST, LAST = 5, 0.05, 10.4, 14 -- rows of ice, seconds from one to the next, and where the first and the last one are
local BURSTS = 0.3 -- seconds in which all of it goes to pieces, from the left to the right
local LANDS = 6 -- where it comes down, in studs from the middle of the field

-- Ice breaks out of the ground in a wave that runs from its fists to the heroes: every row is wider and higher than the one
-- before it and leans further over to them. It leaves room before them, whose places are lanes, and runs on between them. In the
-- end it goes to pieces, one after the other from one side of the picture to the other. Returns the seconds until the last row
-- breaks out.
local function quake(stage, lanes)
	local center, size = stage.scene.CENTER, stage.unit.actor.size
	local function crystal(x, z, tall, lean, seconds, form)
		local place = center + v3(x, 0, z)
		local way = v3(x * 0.05 + random:NextNumber(-0.3, 0.3), 0, 1)
		local from = 0.5 - x / 30 -- the picture that comes next sees them from the front: what is on the right goes first there
		Strokes.rise(FORMS[form % #FORMS + 1], "Frost", stage.color, CFrame.lookAlong(place, way.Unit) * CFrame.Angles(-math.rad(lean), 0, 0), tall / 4, seconds + math.clamp(from, 0, 1) * BURSTS, { grows = 0.09, ends = "break", shine = 0.45 })
	end
	local whole = (ROWS - 1) * ROW_TIME
	for row = 1, ROWS do
		local far = (row - 1) / (ROWS - 1)
		task.delay((row - 1) * ROW_TIME, function()
			local wide, left = 2.6 + 8.8 * far, whole - (row - 1) * ROW_TIME + 0.12
			for i = 0, row + 1 do
				local x = (i / (row + 1) * 2 - 1) * wide + random:NextNumber(-0.5, 0.5)
				local tall = (2.4 + 2.6 * far) * random:NextNumber(0.85, 1.15) * size ^ 0.6
				for _, lane in lanes do
					if row == ROWS and math.abs(x - lane) < 1.7 then tall *= 0.55 end
				end
				crystal(x, FIRST + (LAST - FIRST) * far + random:NextNumber(-0.4, 0.4), tall, 2 + 14 * far, left, row * 2 + i)
				if i % 2 == 0 then Effects.burst(center + v3(x, 0.3, FIRST + (LAST - FIRST) * far), "puff", ICE_DUST, 1, 0.6) end
			end
			CameraRig.dip = 0.6
			Audio.play("stone.row", 1.1 - far * 0.3)
		end)
	end
	-- Between two of them, and past those at the ends
	for i = 0, #lanes do
		local x = lanes[i] and lanes[i + 1] and (lanes[i] + lanes[i + 1]) / 2 or lanes[i] and lanes[i] + 3 or lanes[1] - 3
		for k = 1, 2 do
			task.delay(whole + 0.04 * k, crystal, x + random:NextNumber(-0.3, 0.3), LAST + 1.4 * k, 2.6 - 0.5 * k, 18, 0.14 - 0.04 * k, i + k)
		end
	end
	return whole
end

function Golem.skill(stage)
	local scene, unit = stage.scene, stage.unit
	local center, size, slow = scene.CENTER, unit.actor.size, unit.actor.slow
	EnemyKit.open(stage, Golem.ready)

	-- It draws itself up, and the ice in it begins to shine
	local at = unit.spot.Position
	scene:look("behind", at + v3(4 * size, 1.9, 13 * size), at + v3(0.2, 6.6 * size, 0), 60, 0.5 * slow, STYLE.Quad)
	unit.actor:play("gather", true)
	Effects.gather(at + up * 5.4 * size, size > 1 and unit.actor.tone or stage.color, 6 * size, 0.6 * slow)
	Audio.play("stone.gather")
	task.wait(0.6 * slow)

	-- One leap. The camera looks after it, and then the team sees it come down, from behind their backs, or past the first of them if
	-- a giant stands there. They look up and hold on to what they have
	local eye, near, above, below = v3(2.2, 4.6, 29.6), v3(1.4, 4.2, 28), v3(0, 8.4, 4), v3(0, 3.6, 6)
	if scene:_giant() then eye, near, above, below = v3(-19.6, 5, 19), v3(-18, 4.4, 17.8), v3(1, 7.4, 6.6), v3(3.2, 3.3, 10) end
	unit.actor:play("leap", true)
	Audio.play("stone.leap")
	scene:look("behind", at + v3(5 * size, 1.4, 14 * size), at + v3(0.4, 11 * size, 2), 60, 0.22, STYLE.Quad)
	task.wait(0.07 * slow)
	thud(unit, at, 1.2)
	task.delay(0.15 * slow, function()
		scene:pan("behind", { center + eye, center + above, 48 }, { center + near, center + below, 45 }, 0.5 * slow, STYLE.Quad, DIRECTION.In)
		EnemyKit.guard(stage.targets, true)
	end)
	scene:move(unit, CFrame.lookAlong(center + v3(0, 0, LANDS + 2.6 - 2.6 * size), Vector3.zAxis), 0.5 * slow, 5.6, STYLE.Linear)
	unit.actor:play("skill", true)
	task.wait(0.05 * slow)
	local ground = center + v3(0, 0, LANDS + 2.6)
	thud(unit, ground, 2.6)
	CameraRig.dip = 1.45
	Strokes.crack(ground, "Gem", stage.color, 17 * size, 1)
	Effects.dustRing(ground, 10 * size, 0.9, 16)
	Effects.slabs(ground, 10, 4.6 * size, 1.5 * size, 0.1)
	Effects.shockwave(ground + up * 0.2, stage.color, 26, 0.5)
	local lanes = {}
	for i, target in stage.targets do lanes[i] = target.ground.X - center.X end
	table.sort(lanes)
	task.wait(quake(stage, lanes))

	-- What it does to them
	scene:pan("front", { center + v3(-13, 9.6, 4), center + v3(-1.8, 2.4, 18.2), 51 }, { center + v3(-10, 4.6, 5.2), center + v3(-1.3, 3, 18.2), 48 }, 1.15, STYLE.Cubic)
	scene:without(unit) -- its shoulder would hang in the corner of the picture
	FilmKit.shake(1.3)
	Audio.play("stone.quake")
	stage.land()
	task.wait(0.9)
	task.spawn(home, stage)
	task.wait(0.2)
	scene:cameraBack()
end

return Golem
