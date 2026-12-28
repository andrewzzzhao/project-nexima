-- How Astra fights: like the flagship of her fleet, with starlight on the edge of a long sword.
local Audio = require(script.Parent.Parent.Audio)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local Moves = require(script.Parent.Parent.Moves)
local Strokes = require(script.Parent.Parent.Strokes)

local Astra = {}

local up, v3 = Vector3.yAxis, Vector3.new
local STYLE = Enum.EasingStyle

---- Starlit Edge

function Astra.basic(stage)
	local main = stage.main
	Moves.approach(stage, "basic", 4.6, 0.1, function() -- from her left: the blow turns her that way, and the sword ends there
		local place = Moves.around(stage, -1)
		stage.scene:pan("behind", { place(8, 2.5, 7.4), place(0, 4, 2.6), 54 }, { place(7, 2.8, 6), place(0, 3.8, 1.9), 52 }, 1.2, STYLE.Quint)
	end)
	Audio.play("slash", 1.25, 0.8)
	Moves.till(stage, 0.13)
	Moves.tap(stage)
	Moves.till(stage, 0.42)
	Audio.play("slash", 0.95)
	Moves.till(stage, 0.5)
	Moves.mark(stage, -118, 10, 0.8, 0.34)
	Strokes.wave(main.ground, "Light", stage.color, 4.6, { tall = 1.4, seconds = 0.5 })
	FilmKit.shake(0.3)
	Moves.blow(stage, 0.08)
	task.wait(0.3)
	Moves.home(stage)
end

---- Meridian Cross

function Astra.skill(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local at = Moves.present(stage, "rise", { v3(3.2, 2.4, -8.8), v3(0, 4.6, 0), 52 }, { v3(2.2, 2.6, -7.6), v3(0, 5.2, 0), 48 }, 0.55)
	Audio.play("whoosh", 1.2, 0.7)
	Moves.till(stage, 0.32)
	Audio.play("chimes", 1.3)
	Effects.gather(at(0.4, 9.6, -0.4), stage.color, 3, 0.25)
	Strokes.ring(CFrame.new(at(0, 1, 0)), "Light", stage.color, 3.6, { spin = 260, tall = 0.6, seconds = 0.5 })
	Moves.till(stage, 0.52)

	-- As the target sees her: she comes running and cuts twice through the air. The first cut stays there until the second
	-- crosses it, and then the cross comes flying. The view gets wider while she comes closer
	local facing = CFrame.lookAlong(main.ground, unit.spot.Position - main.ground)
	scene:pan("front", { facing * v3(1.8, 2.2, -3.2), facing * v3(-0.3, 3, -12), 31 }, { facing * v3(1.4, 2.4, -3.8), facing * v3(-0.2, 4.5, -12), 55 }, 0.9, STYLE.Quad)
	Moves.approach(stage, "skill", 12, 0.12, function() end)
	local FLIES, SEEN, THERE, GONE = 0.54, 0.61, 0.7, 0.96 -- seconds of the act
	local chest, from = scene:chest(main), unit.spot * v3(0, 5, -2.6)
	local place = Moves.around(stage)
	local function cut(tilt, now)
		local viewer = -unit.spot.LookVector -- the cross faces the way that it flies
		local way = CFrame.fromAxisAngle(viewer, math.rad(tilt)) * -viewer:Cross(up).Unit
		local turned = CFrame.fromMatrix(Vector3.zero, way, viewer:Cross(way), viewer)
		Audio.play("lunge", tilt > -90 and 1 or 0.85)
		Strokes.slit(function() return turned + from:Lerp(chest, math.clamp((os.clock() - stage.began - FLIES) / (THERE - FLIES), 0, 1)) end,
			stage.color, 8, 0.7, GONE - now, { hang = (THERE - now) / (GONE - now), grow = 0.9 })
	end
	Moves.till(stage, 0.2)
	cut(-140, 0.2)
	Moves.till(stage, 0.44)
	cut(-40, 0.44)
	Moves.till(stage, FLIES)
	Audio.play("whoosh", 1.4)
	Moves.till(stage, SEEN)
	scene:pan("behind", { place(11.8, 2.8, 14.4), place(-2.8, 3.8, 1.4), 56 }, { place(11, 3.2, 13.2), place(-2.6, 3.7, 1.2), 53 }, 1.2, STYLE.Quint)
	FilmKit.shake(0.4)
	Moves.till(stage, THERE)
	Strokes.wave(main.ground, "Light", stage.color, 6.5, { tall = 2, seconds = 0.6 })
	Moves.blow(stage, 0.1)
	task.wait(0.5)
	Moves.home(stage)
end

---- Commander's Oath

function Astra.special(stage)
	local scene, unit = stage.scene, stage.unit
	Moves.join(stage)
	local at = Moves.present(stage, "special", { v3(-3, 3.4, -8), v3(0, 4.4, 0), 48 }, { v3(-2, 2.6, -7), v3(0, 3.7, 0), 46 }, 0.55)
	Audio.play("sparkle", 0.8)
	Moves.till(stage, 0.6)
	Audio.play("boom", 1.3, 0.8)
	Audio.play("chimes", 0.9)
	Strokes.wave(at(0, 0, -1.3), "Light", stage.color, 7, { tall = 1.8, seconds = 0.7 })
	Effects.shockwave(at(0, 0.2, -1.3), stage.color, 30, 0.7)
	FilmKit.shake(0.5)
	Moves.till(stage, 0.72)

	-- Where her sword stands, a fleet stands: those next to her answer first
	scene:cameraAllies(unit)
	stage.answered = true
	local order = table.clone(stage.targets)
	local function far(ally) return math.abs(ally.ground.X - unit.ground.X) end
	table.sort(order, function(a, b) return far(a) < far(b) end)
	for i, ally in order do
		task.delay((i - 1) * 0.08, function()
			Strokes.banner(CFrame.new(ally.ground + v3(0, 8.6, 2.2)), 2.7, 1.2)
			if ally == unit then return end
			scene:cheer(ally)
			task.wait(0.34)
			if not ally.fallen then Effects.burst(ally.actor.model.Weapon.Position + up, "star", stage.color, 1, 0.3) end
		end)
	end
	task.wait(0.24)
	stage.land()
	task.wait(0.75)
	unit.actor:rest(0.4)
end

return Astra
