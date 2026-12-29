-- How the Shard Golem fights. Whatever it does can be felt in the ground.
local Audio = require(script.Parent.Parent.Audio)
local CameraRig = require(script.Parent.Parent.CameraRig)
local Effects = require(script.Parent.Parent.Effects)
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
local function thud(stage, ground, strength)
	local size = stage.unit.actor.size
	Effects.dustRing(ground, (1.8 + 1.3 * strength) * size, (0.3 + 0.12 * strength) * size, math.ceil(5 + 2 * strength), Body.dust)
	FilmKit.shake(0.4 * strength * size)
	CameraRig.dip = math.max(CameraRig.dip, 0.6 * strength * size)
	stage.unit.actor:jolt(-0.3 * strength)
	Audio.play(strength < 1.5 and "stone.step" or "stone.smash", (1.15 - 0.1 * strength) / size ^ 0.4, 0.35 + 0.25 * strength)
end

-- One heavy leap back to its place.
local function home(stage)
	local scene, unit = stage.scene, stage.unit
	local size, slow = unit.actor.size, unit.actor.slow
	unit.actor:play("back")
	scene:cameraWide(0.9)
	task.wait(0.1 * slow)
	thud(stage, unit.spot.Position, 0.8)
	scene:move(unit, unit.home, 0.36 * slow, 5, STYLE.Linear)
	thud(stage, unit.home.Position, 2)
	Effects.slabs(unit.home.Position, 7, 3.4 * size, 0.9 * size, 0.04)
end

-- Both sides from behind the team, for blows of a guardian that reach several of them: it towers over the heroes before it.
local function overlook(stage, seconds)
	local center = stage.scene.CENTER
	local x = (stage.main.ground.X - center.X) * 0.7
	local side = x > 1 and -1 or 1
	stage.scene:pan("behind", { center + v3(x + 7.5 * side, 9.4, 37), center + v3(x, 4.6, 12), 46 }, { center + v3(x + 6 * side, 8.4, 34.5), center + v3(x, 4.2, 12), 45 }, seconds, STYLE.Quad)
end

---- Crush

local THROUGH = 0.56 -- seconds from the blow of a guardian until it has got through the ground to those beside whom it hits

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
	scene:setActive(nil)
	local at, ground = unit.ground, Moves.victim(stage)

	-- Two heavy steps towards us. The cut after them hides the rest of the way
	unit.actor:play("charge", true)
	scene:pan("behind", { at + v3(3.8 * size, 2, 18 * size), at + v3(0.2, 5.4 * size, 0), 50 }, { at + v3(3.6 * size, 1.8, 20.4 * size), at + v3(0.2, 5.6 * size, 8), 50 }, step * 2.2, STYLE.Linear)
	scene:alone(unit)
	Audio.play("stone.grind")
	for i = 1, 2 do
		scene:move(unit, CFrame.new(0, 0, STRIDE * size * i) * unit.home, step, 0.3, STYLE.Sine, DIRECTION.InOut)
		thud(stage, unit.spot * (v3(i == 1 and -1.2 or 1.2, 0, -1.7) * size), 0.8 + 0.2 * i)
	end

	-- The third one is right before them, and its fist comes down on them and goes on into the ground
	Moves.clash(stage, { v3(14.6 + 9 * more, 2.7, -0.6 - 3 * more), v3(0, 4.8 + 3.4 * more, -3.4 * size), 53 }, { v3(12.8 + 8 * more, 2.5, 0.6 - 3 * more), v3(0, 4.1 + 2.8 * more, -2.8 * size), 51 }, 1.1)
	local spot = CFrame.lookAlong(ground - Vector3.zAxis * REACH * size, Vector3.zAxis)
	scene:put(unit, spot * CFrame.new(0, 0, STRIDE * size))
	scene:move(unit, spot, step, 0.3, STYLE.Sine, DIRECTION.InOut)
	thud(stage, spot * (v3(-1.2, 0, -1.5) * size), 1)
	unit.actor:play("basic", true)
	Audio.play("stone.swing")
	if #stage.targets > 1 then stage.reaches = function(target) return target == main and 0 or THROUGH end end
	task.wait(0.2 * slow)
	Moves.blow(stage, 0.1, nil, "stagger")
	task.wait(0.1 * slow)
	local fist = unit.actor:where("RightHand") * v3(1, 0, 1) + up * ground.Y
	thud(stage, fist, 1.8)
	Effects.shockwave(fist + up * 0.2, stage.color, 13 * size, 0.45)
	Effects.burst(fist + up * 0.5, "shard", stage.color, 12, 0.8)
	Effects.slabs(fist, 7, 2.6 * size, 0.9, 0.06)
	if stage.reaches then
		task.wait(0.12)
		overlook(stage, 1)
		for _, target in stage.targets do
			if target ~= main then fissure(stage, fist, target.ground - Vector3.zAxis * 1.4, THROUGH - 0.36) end
		end
		task.wait(0.62) -- until it has got to them
	else
		task.wait(0.42)
	end
	home(stage)
end

---- Shatterquake

local ROWS, ROW_TIME, FIRST, LAST = 5, 0.05, 5.6, 13.4 -- rows of ice, seconds from one to the next, and where the first and the last one are

-- Ice breaks out of the ground in a wave that runs from its fists to the heroes: every row is wider and higher than the one
-- before it and leans further over to them. Soon after, all of it flies to pieces. It leaves room before the heroes, whose
-- places are lanes. Returns the seconds until the last row breaks out.
local function quake(stage, lanes)
	local center, size = stage.scene.CENTER, stage.unit.actor.size
	for row = 1, ROWS do
		local far = (row - 1) / (ROWS - 1)
		task.delay((row - 1) * ROW_TIME, function()
			local wide = 2.2 + 8.4 * far
			for i = 0, row + 1 do
				local x = (i / (row + 1) * 2 - 1) * wide + random:NextNumber(-0.5, 0.5)
				local tall = (2.4 + 2.8 * far) * random:NextNumber(0.85, 1.15) * size ^ 0.6
				for _, lane in lanes do
					if row == ROWS and math.abs(x - lane) < 1.7 then tall *= 0.55 end
				end
				local place = center + v3(x, 0, FIRST + (LAST - FIRST) * far + random:NextNumber(-0.5, 0.5))
				local way = v3(x * 0.05 + random:NextNumber(-0.3, 0.3), 0, 1)
				Strokes.rise(FORMS[(row * 2 + i) % #FORMS + 1], "Frost", stage.color, CFrame.lookAlong(place, way.Unit) * CFrame.Angles(-math.rad(2 + 14 * far), 0, 0), tall / 4, 0.26 + 0.05 * far, { grows = 0.09, ends = "break", shine = 0.45 })
				if i % 2 == 0 then Effects.burst(place + up * 0.3, "puff", ICE_DUST, 1, 0.6) end
			end
			CameraRig.dip = 0.6
			Audio.play("stone.row", 1.1 - far * 0.3)
		end)
	end
	return (ROWS - 1) * ROW_TIME
end

function Golem.skill(stage)
	local scene, unit = stage.scene, stage.unit
	local center, size, slow = scene.CENTER, unit.actor.size, unit.actor.slow
	scene:setActive(nil)

	-- It draws itself up, and the ice in it begins to shine
	local at = unit.ground
	scene:pan("behind", { at + v3(5 * size, 1.8, 13 * size), at + v3(0.4, 5.8 * size, 0), 56 }, { at + v3(3.8 * size, 1.6, 10.8 * size), at + v3(0.2, 6.2 * size, 0), 55 }, 0.8 * slow, STYLE.Quad)
	scene:alone(unit)
	unit.actor:play("gather", true)
	Effects.gather(at + up * 5.4 * size, size > 1 and unit.actor.tone or stage.color, 6 * size, 0.6 * slow)
	Audio.play("stone.gather")
	task.wait(0.66 * slow)

	-- One leap into the middle of the field. The camera backs away and looks after it, and then the team sees it come down: from
	-- behind their backs, or past the first of them if a giant stands there
	local eye, near = v3(1.6, 5.4, 31), v3(0.6, 5, 29)
	if scene:_giant() then eye, near = v3(-18, 5.6, 23), v3(-16.6, 5.2, 21.6) end
	unit.actor:play("leap", true)
	Audio.play("stone.leap")
	scene:look("behind", at + v3(5 * size, 1.4, 18 * size), at + v3(0.4, 9.5 * size, 2), 58, 0.22, STYLE.Quad)
	task.wait(0.07 * slow)
	thud(stage, at, 1.2)
	task.delay(0.15 * slow, scene.pan, scene, "behind", { center + eye, center + v3(0, 6.6, 0), 46 }, { center + near, center + v3(0, 3.8, 2), 44 }, 0.6 * slow, STYLE.Quad)
	scene:move(unit, CFrame.lookAlong(center + v3(0, 0, 5 - 2.6 * size), Vector3.zAxis), 0.46 * slow, 5.6, STYLE.Linear)
	unit.actor:play("skill", true)
	task.wait(0.05 * slow)
	local ground = center + v3(0, 0, 5)
	thud(stage, ground, 2.6)
	Effects.shockwave(ground + up * 0.2, stage.color, 26, 0.5)
	local lanes = {}
	for i, target in stage.targets do lanes[i] = target.ground.X - center.X end
	task.wait(quake(stage, lanes))

	-- What it does to them
	scene:pan("front", { center + v3(-13.4, 9.4, 5), center + v3(-1.6, 2.6, 18.4), 50 }, { center + v3(-12.4, 7.2, 4), center + v3(-1.2, 2.6, 18.4), 50 }, 0.8, STYLE.Quad)
	scene:without(unit) -- its shoulder would hang in the corner of the picture
	FilmKit.shake(1.3)
	Audio.play("stone.quake")
	stage.land()
	task.wait(0.62)
	home(stage)
end

return Golem
