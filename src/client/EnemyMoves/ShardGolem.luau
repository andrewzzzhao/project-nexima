-- How the Shard Golem fights. Whatever it does can be felt in the ground.
local Audio = require(script.Parent.Parent.Audio)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local Moves = require(script.Parent.Parent.Moves)
local Strokes = require(script.Parent.Parent.Strokes)
local Body = require(script.Parent.Parent.EnemyActors.ShardGolem)

local Golem = {}

local up, v3 = Vector3.yAxis, Vector3.new
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local random = Random.new()

-- Something heavy comes down on the ground.
local function thud(ground, strength)
	Effects.burst(ground + up * 0.3, "puff", Body.dust, math.ceil(4 * strength), 0.36 + 0.2 * strength, -3)
	FilmKit.shake(0.45 * strength)
	Audio.play("boom", 1.9 - 0.4 * strength, 0.35 + 0.3 * strength)
end

-- A leap back to its place.
local function home(stage)
	local scene, unit = stage.scene, stage.unit
	unit.actor:play("back")
	scene:cameraWide(0.9)
	task.wait(0.07)
	thud(unit.spot.Position, 0.7)
	Moves.leap(stage, unit.home)
	thud(unit.ground, 1.4)
end

---- Crush

function Golem.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	scene:setActive(nil)
	-- It comes to them a bit from the side. Its right fist swings over to its left, so its chest is turned to that side then
	local place = Moves.around(stage, 1)
	local from, spot = unit.spot, CFrame.lookAt(place(-4, 0, -5.7), main.ground) * CFrame.Angles(0, -0.17, 0)

	-- Three steps, seen over the shoulder of whoever it wants to hit. The blow is seen from where its chest is turned to
	unit.actor:play("charge", true)
	scene:pan("behind", { place(-3.2, 7, 9.6), place(-0.6, 4.6, -14), 50 }, { place(-3.6, 3, 9), place(-1.4, 4.8, -6), 54 }, Body.STEP * 2.6, STYLE.Quad)
	for i = 1, 3 do
		if i == 3 then task.delay(Body.STEP * 0.5, scene.pan, scene, "front", { place(9.6, 2.3, -9), place(-2.4, 4.7, -2.7), 54 }, { place(8.8, 2.1, -8.4), place(-2.2, 4.1, -2.4), 50 }, 1, STYLE.Quint) end
		scene:move(unit, from:Lerp(spot, i / 3), Body.STEP, 0.5, STYLE.Sine, DIRECTION.InOut)
		thud(unit.spot * v3(i == 2 and 1.2 or -1.2, 0, -1.2), 0.5 + 0.2 * i)
	end

	-- And its fist, which goes on into the ground
	unit.actor:play("basic", true)
	Audio.play("lunge", 0.6)
	task.wait(0.2)
	Moves.blow(stage, 0.1, nil, "stagger")
	task.wait(0.1)
	local fist = unit.actor:where("RightHand") * v3(1, 0, 1) + up * unit.ground.Y
	thud(fist, 1.4)
	Effects.shockwave(fist + up * 0.2, stage.color, 13, 0.45)
	Effects.burst(fist + up * 0.5, "shard", stage.color, 12, 0.8)
	task.wait(0.42)
	home(stage)
end

---- Shatterquake

local ROWS, ROW_TIME, FIRST, LAST = 5, 0.05, 6, 15.4 -- rows of crystals, seconds from one to the next, and where the first and the last one are

-- Ice breaks out of the ground, from the middle of the field to the heroes: every row is wider and higher than the one before
-- it, and only the last one stays for a while. It leaves room before the heroes, whose places are lanes.
local function quake(stage, lanes)
	local center = stage.scene.CENTER
	for row = 1, ROWS do
		local far = (row - 1) / (ROWS - 1)
		task.delay((row - 1) * ROW_TIME, function()
			local wide = 2.4 + 8.6 * far
			for i = 0, row + 1 do
				local x = (i / (row + 1) * 2 - 1) * wide + random:NextNumber(-0.5, 0.5)
				local tall = (1.8 + 3 * far) * random:NextNumber(0.8, 1.1)
				if row == ROWS then
					for _, lane in lanes do
						if math.abs(x - lane) < 1.7 then tall *= 0.4 end
					end
				end
				Effects.crystals(center + v3(x, 0, FIRST + (LAST - FIRST) * far + random:NextNumber(-0.4, 0.4)), stage.color, tall, row == ROWS and 0.45 or 0.12, true)
			end
		end)
	end
	return ROWS * ROW_TIME
end

function Golem.skill(stage)
	local scene, unit = stage.scene, stage.unit
	local center = scene.CENTER
	scene:setActive(nil)

	-- It draws itself up, and the ice in it begins to shine
	local at = unit.ground
	scene:pan("behind", { at + v3(5.4, 1.5, 13), at + v3(0.4, 6, 0), 56 }, { at + v3(4.2, 1.2, 11), at + v3(0.2, 6.4, 0), 54 }, 0.8, STYLE.Quad)
	unit.actor:play("gather", true)
	Effects.gather(at + up * 5.4, stage.color, 6, 0.6)
	Audio.play("ice", 0.6, 0.8)
	task.wait(0.66)

	-- One leap into the middle of the field, seen by the team
	unit.actor:play("leap", true)
	thud(at, 0.9)
	Audio.play("lunge", 0.55)
	task.delay(0.14, scene.pan, scene, "behind", { center + v3(1.6, 5.4, 31), center + v3(0, 6, 0), 46 }, { center + v3(0.6, 5, 29), center + v3(0, 3.8, 2), 44 }, 0.6, STYLE.Quad)
	scene:move(unit, CFrame.lookAlong(center + v3(0, 0, 2.4), Vector3.zAxis), 0.46, 5.6, STYLE.Linear)
	unit.actor:play("skill", true)
	task.wait(0.05)
	local ground = center + v3(0, 0, 5)
	thud(ground, 2.4)
	Effects.shockwave(ground + up * 0.2, stage.color, 26, 0.5)
	Strokes.wave(ground, "Ice", stage.color, 7, { tall = 2, seconds = 0.5 })
	local lanes = {}
	for i, target in stage.targets do lanes[i] = target.ground.X - center.X end
	task.wait(quake(stage, lanes))

	-- What it does to them
	scene:pan("front", { center + v3(-13, 5.2, 7), center + v3(-1.4, 3, 18.4), 52 }, { center + v3(-12.2, 4.8, 6), center + v3(-1, 2.8, 18.4), 52 }, 0.8, STYLE.Quad)
	FilmKit.shake(1.3)
	Audio.play("ice", 0.75)
	stage.land()
	task.wait(0.62)
	home(stage)
end

return Golem
