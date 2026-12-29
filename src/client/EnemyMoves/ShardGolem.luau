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
local random = Random.new()

-- Something heavy comes down on the ground: the dust flies, the camera gives way, and it goes through the golem itself.
local function thud(stage, ground, strength)
	Effects.dustRing(ground, 1.8 + 1.3 * strength, 0.3 + 0.12 * strength, math.ceil(5 + 2 * strength), Body.dust)
	FilmKit.shake(0.4 * strength)
	CameraRig.dip = math.max(CameraRig.dip, 0.6 * strength)
	stage.unit.actor:jolt(-0.3 * strength)
	Audio.play(strength < 1.5 and "stone.step" or "stone.smash", 1.15 - 0.1 * strength, 0.35 + 0.25 * strength)
end

-- One heavy leap back to its place.
local function home(stage)
	local scene, unit = stage.scene, stage.unit
	unit.actor:play("back")
	scene:cameraWide(0.9)
	task.wait(0.1)
	thud(stage, unit.spot.Position, 0.8)
	scene:move(unit, unit.home, 0.36, 5, STYLE.Linear)
	thud(stage, unit.ground, 2)
	Effects.slabs(unit.ground, 7, 3.4, 0.9, 0.04)
end

---- Crush

function Golem.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	scene:setActive(nil)
	local at, ground = unit.ground, Moves.victim(stage)

	-- Two heavy steps towards us. The cut after them hides the rest of the way
	unit.actor:play("charge", true)
	scene:pan("behind", { at + v3(3.8, 2, 18), at + v3(0.2, 5.4, 0), 50 }, { at + v3(3.6, 1.8, 20.4), at + v3(0.2, 5.6, 8), 50 }, STEP * 2.2, STYLE.Linear)
	scene:alone(unit)
	Audio.play("stone.grind")
	for i = 1, 2 do
		scene:move(unit, CFrame.new(0, 0, STRIDE * i) * unit.home, STEP, 0.3, STYLE.Sine, DIRECTION.InOut)
		thud(stage, unit.spot * v3(i == 1 and -1.2 or 1.2, 0, -1.7), 0.8 + 0.2 * i)
	end

	-- The third one is right before them, and its fist comes down on them and goes on into the ground
	Moves.clash(stage, { v3(14.6, 2.7, -0.6), v3(0, 4.8, -3.4), 53 }, { v3(12.8, 2.5, 0.6), v3(0, 4.1, -2.8), 51 }, 1.1)
	local spot = CFrame.lookAlong(ground - Vector3.zAxis * REACH, Vector3.zAxis)
	scene:put(unit, spot * CFrame.new(0, 0, STRIDE))
	scene:move(unit, spot, STEP, 0.3, STYLE.Sine, DIRECTION.InOut)
	thud(stage, spot * v3(-1.2, 0, -1.5), 1)
	unit.actor:play("basic", true)
	Audio.play("stone.swing")
	task.wait(0.2)
	Moves.blow(stage, 0.1, nil, "stagger")
	task.wait(0.1)
	local fist = unit.actor:where("RightHand") * v3(1, 0, 1) + up * ground.Y
	thud(stage, fist, 1.8)
	Effects.shockwave(fist + up * 0.2, stage.color, 13, 0.45)
	Effects.burst(fist + up * 0.5, "shard", stage.color, 12, 0.8)
	Effects.slabs(fist, 7, 2.6, 0.9, 0.06)
	task.wait(0.42)
	home(stage)
end

---- Shatterquake

local ROWS, ROW_TIME, FIRST, LAST = 5, 0.05, 5.6, 13.4 -- rows of ice, seconds from one to the next, and where the first and the last one are
local FORMS = { "Fang", "Fan", "Twins", "Needles", "Stump" } -- all of them are about 4 studs high and lean forwards

-- Ice breaks out of the ground in a wave that runs from its fists to the heroes: every row is wider and higher than the one
-- before it and leans further over to them. Soon after, all of it flies to pieces. It leaves room before the heroes, whose
-- places are lanes. Returns the seconds until the last row breaks out.
local function quake(stage, lanes)
	local center = stage.scene.CENTER
	for row = 1, ROWS do
		local far = (row - 1) / (ROWS - 1)
		task.delay((row - 1) * ROW_TIME, function()
			local wide = 2.2 + 8.4 * far
			for i = 0, row + 1 do
				local x = (i / (row + 1) * 2 - 1) * wide + random:NextNumber(-0.5, 0.5)
				local tall = (2.4 + 2.8 * far) * random:NextNumber(0.85, 1.15)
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
	local center = scene.CENTER
	scene:setActive(nil)

	-- It draws itself up, and the ice in it begins to shine
	local at = unit.ground
	scene:pan("behind", { at + v3(5, 1.8, 13), at + v3(0.4, 5.8, 0), 56 }, { at + v3(3.8, 1.6, 10.8), at + v3(0.2, 6.2, 0), 55 }, 0.8, STYLE.Quad)
	scene:alone(unit)
	unit.actor:play("gather", true)
	Effects.gather(at + up * 5.4, stage.color, 6, 0.6)
	Audio.play("stone.gather")
	task.wait(0.66)

	-- One leap into the middle of the field. The camera backs away and looks after it, and then the team sees it come down: from
	-- behind their backs, or past the first of them if a giant stands there
	local eye, near = v3(1.6, 5.4, 31), v3(0.6, 5, 29)
	if scene:_giant() then eye, near = v3(-18, 5.6, 23), v3(-16.6, 5.2, 21.6) end
	unit.actor:play("leap", true)
	Audio.play("stone.leap")
	scene:look("behind", at + v3(5, 1.4, 18), at + v3(0.4, 9.5, 2), 58, 0.22, STYLE.Quad)
	task.wait(0.07)
	thud(stage, at, 1.2)
	task.delay(0.15, scene.pan, scene, "behind", { center + eye, center + v3(0, 6.6, 0), 46 }, { center + near, center + v3(0, 3.8, 2), 44 }, 0.6, STYLE.Quad)
	scene:move(unit, CFrame.lookAlong(center + v3(0, 0, 2.4), Vector3.zAxis), 0.46, 5.6, STYLE.Linear)
	unit.actor:play("skill", true)
	task.wait(0.05)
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
