-- How Juno fights: faster than the storm, with a spear that still crackles from the last one.
local Audio = require(script.Parent.Parent.Audio)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local Moves = require(script.Parent.Parent.Moves)
local Strokes = require(script.Parent.Parent.Strokes)

local Juno = {}

local up, v3 = Vector3.yAxis, Vector3.new
local WHITE = Color3.new(1, 1, 1)

-- The point of her spear, looking along it.
local function point(unit)
	local weapon = unit.actor.model.Weapon
	local tip = weapon.Tip.WorldPosition
	return CFrame.lookAlong(tip, tip - weapon.Base.WorldPosition)
end

---- Spark Thrust

function Juno.basic(stage)
	local unit, main = stage.unit, stage.main
	Moves.echo(stage, 4, 0.05)
	Moves.approach(stage, 6.4, 0.1)
	unit.actor:play("basic", true)
	Audio.play("slash", 1.5, 0.7)
	task.wait(0.1)
	Moves.tap(stage)
	task.wait(0.27)
	Audio.play("lunge", 1.3)
	Strokes.lance(function() return point(unit) end, "Thrust", stage.color, 6, 0.34)
	task.wait(0.09)
	-- The spark goes on where the spear ends
	local chest, way = stage.scene:chest(main), unit.spot.LookVector
	Effects.lightning(chest, chest + way * 10 - up * 2, stage.color, 0.35)
	FilmKit.shake(0.3)
	Moves.blow(stage, 0.07)
	task.wait(0.3)
	Moves.home(stage)
end

---- Tailwind

function Juno.skill(stage)
	local scene, unit = stage.scene, stage.unit
	local wind = stage.color:Lerp(WHITE, 0.45)
	Moves.join(stage)
	local at = Moves.present(stage, "skill", { v3(3.6, 3, -9.4), v3(0, 4.4, 0), 52 }, { v3(2.4, 3.2, -8.4), v3(0, 4.7, 0), 48 }, 0.8)
	task.wait(0.16)
	for i = 0, 2 do task.delay(i * 0.15, Strokes.ring, CFrame.new(at(0, 6.4 - i * 2.6, 0)), "Wind", wind, 4 + i * 0.5, { spin = 560, tall = 0.4, seconds = 0.6 }) end
	task.wait(0.46)

	-- One letter for everyone, and the wind that brought it stays with them
	scene:cameraAllies()
	Audio.play("whoosh", 1.2)
	for _, ally in stage.targets do
		if ally ~= unit then
			Strokes.toss("Letter", "Letter", WHITE, 1.7, at(0, 6, -0.6), function() return scene:chest(ally) + up * 0.6 - v3(0, 0, 1) end, 0.46, { arc = 2.6, spin = 1.2, lean = 55 })
		end
	end
	task.wait(0.46)
	for _, ally in stage.targets do
		Strokes.ring(CFrame.new(ally.ground + up * 0.8), "Wind", wind, 2.9, { spin = 620, tall = 0.9, seconds = 0.8 })
		Strokes.ring(CFrame.new(ally.ground + up * 2), "Lightning", stage.color, 2.2, { spin = -480, tall = 0.5, seconds = 0.6 })
		task.delay(0.12, Strokes.ring, CFrame.new(ally.ground + up * 3.6), "Wind", wind, 2.3, { spin = 620, tall = 0.9, seconds = 0.8 })
		Effects.burst(ally.ground + up, "sparkle", stage.color, 6, 0.5)
	end
	stage.land()
	task.wait(0.85)
	unit.actor:rest(0.4)
end

---- Overclock

function Juno.special(stage)
	local scene, unit = stage.scene, stage.unit
	Moves.join(stage)
	local at = Moves.present(stage, "special", { v3(-3.6, 3, -9), v3(0, 4.4, 0), 52 }, { v3(-2.6, 2.6, -8), v3(0, 3.9, 0), 48 }, 0.5)
	Effects.gather(at(0, 5.4, -0.4), stage.color, 4, 0.45)
	Audio.play("sparkle", 1.5)
	task.wait(0.5)

	-- The storm finds her spear, and from there it goes to everyone
	scene:cameraAllies()
	Audio.play("thunder", 1.3)
	Effects.lightning(at(3, 44, 3), at(0, 4.6, -1.2), stage.color, 0.6)
	Strokes.wave(at(0, 0, -1.2), "Lightning", stage.color, 6.5, { tall = 2.2, seconds = 0.6 })
	Effects.shockwave(at(0, 0.2, -1.2), stage.color, 26, 0.6)
	FilmKit.shake(0.7)
	task.wait(0.16)
	for _, ally in stage.targets do
		if ally ~= unit then Effects.lightning(at(0, 4.6, -1.2), scene:chest(ally), stage.color, 0.28) end
		Strokes.ring(CFrame.new(ally.ground + up * 2.4), "Lightning", stage.color, 2.5, { spin = 540, tall = 0.8, seconds = 0.65 })
	end
	stage.land()
	task.wait(0.9)
	unit.actor:rest(0.4)
end

return Juno
