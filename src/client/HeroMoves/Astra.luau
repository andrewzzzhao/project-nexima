-- How Astra fights: like the flagship of her fleet, with starlight on the edge of a long sword.
local Audio = require(script.Parent.Parent.Audio)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local Moves = require(script.Parent.Parent.Moves)
local Strokes = require(script.Parent.Parent.Strokes)

local Astra = {}

local up, v3 = Vector3.yAxis, Vector3.new
local WHITE = Color3.new(1, 1, 1)

---- Starlit Edge

function Astra.basic(stage)
	local main = stage.main
	Moves.approach(stage, "basic", 4.6, 0.1)
	Audio.play("slash", 1.25, 0.8)
	task.wait(0.13)
	Moves.tap(stage)
	task.wait(0.28)
	Audio.play("slash", 0.95)
	task.wait(0.09)
	Effects.burst(stage.scene:chest(main), "star", WHITE, 3, 0.7)
	Strokes.wave(main.ground, "Light", stage.color, 4.6, { tall = 1.4, seconds = 0.5 })
	FilmKit.shake(0.3)
	Moves.blow(stage, 0.07)
	task.wait(0.32)
	Moves.home(stage)
end

---- Meridian Cross

function Astra.skill(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local at = Moves.present(stage, "rise", { v3(3.2, 2.4, -8.8), v3(0, 4.6, 0), 52 }, { v3(2.2, 2.6, -7.6), v3(0, 5.2, 0), 48 }, 0.55)
	Audio.play("whoosh", 1.2, 0.7)
	task.wait(0.32)
	Audio.play("chimes", 1.3)
	Effects.gather(at(0.4, 9.6, -0.4), stage.color, 3, 0.25)
	Strokes.ring(CFrame.new(at(0, 1, 0)), "Light", stage.color, 3.6, { spin = 260, tall = 0.6, seconds = 0.5 })
	task.wait(0.2)

	-- Two cuts through the air. The first stays there until the second crosses it, and then the cross flies
	Moves.approach(stage, "skill", 9, 0.12, { v3(4.2, 6.4, 8.8), v3(0.4, 3.2, -6), 58 })
	local FLIES, THERE, GONE = 0.54, 0.66, 0.92 -- seconds from now
	local start, chest, from = os.clock(), scene:chest(main), unit.spot * v3(0, 5.2, -4.6)
	local viewer = (workspace.CurrentCamera.CFrame.Position - from).Unit
	local across = -viewer:Cross(up).Unit
	local function cut(tilt, now)
		local way = CFrame.fromAxisAngle(viewer, math.rad(tilt)) * across
		local turned = CFrame.fromMatrix(Vector3.zero, way, viewer:Cross(way), viewer)
		Audio.play("lunge", tilt > -90 and 1 or 0.85)
		Strokes.slit(function() return turned + from:Lerp(chest, math.clamp((os.clock() - start - FLIES) / (THERE - FLIES), 0, 1)) end,
			stage.color, 13, 1.3, GONE - now, { hang = (THERE - now) / (GONE - now), grow = 0.7 })
	end
	task.wait(0.2)
	cut(-140, 0.2)
	task.wait(0.24)
	cut(-40, 0.44)
	task.wait(FLIES - 0.44)
	Audio.play("whoosh", 1.4)
	FilmKit.shake(0.4)
	task.wait(THERE - FLIES - 0.03)
	Effects.burst(chest, "star", stage.color, 1, 1.4)
	Strokes.wave(main.ground, "Light", stage.color, 6.5, { tall = 2, seconds = 0.6 })
	Moves.blow(stage, 0.1)
	task.wait(0.5)
	Moves.home(stage)
end

---- Commander's Oath

function Astra.special(stage)
	local scene, unit = stage.scene, stage.unit
	Moves.join(stage)
	local at = Moves.present(stage, "special", { v3(-3, 3.4, -8), v3(0, 4.4, 0), 48 }, { v3(-2, 3, -7), v3(0, 4, 0), 44 }, 0.6)
	Audio.play("sparkle", 0.8)
	task.wait(0.58)

	-- Where her sword stands, a fleet stands
	scene:cameraAllies()
	Audio.play("boom", 1.3, 0.8)
	Audio.play("chimes", 0.9)
	Strokes.wave(at(0, 0, -1.3), "Light", stage.color, 7, { tall = 1.8, seconds = 0.7 })
	Effects.shockwave(at(0, 0.2, -1.3), stage.color, 30, 0.7)
	FilmKit.shake(0.5)
	for _, ally in stage.targets do
		local far = math.abs(ally.ground.X - unit.ground.X)
		task.delay(far * 0.012, function()
			Strokes.banner(CFrame.new(ally.ground + v3(0, 8.6, 2.2)), 2.7, 1.5)
			Effects.burst(ally.ground + up, "sparkle", stage.color, 6, 0.4)
		end)
	end
	task.wait(0.2)
	stage.land()
	task.wait(0.95)
	unit.actor:rest(0.4)
end

return Astra
