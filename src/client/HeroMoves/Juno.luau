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
	Moves.approach(stage, "basic", 6.4, 0.1)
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

local CATCH = 0.34 -- seconds from the start of the act "catch" until something is in the hand

-- A gust that runs up around someone, from their feet to above their head.
local function gust(ground, color)
	local turn = math.random() * 6
	Strokes.ribbon(function(s)
		local angle, wide = turn + s * 9.5, 2.3 - 0.9 * s
		return ground + v3(math.cos(angle) * wide, 0.3 + 7 * s, math.sin(angle) * wide)
	end, color, 0.42, 0.62, { long = 0.42, clear = 0.3, glow = 0.15, heart = WHITE })
	Strokes.ring(CFrame.new(ground + up * 0.5), "Wind", color, 3, { spin = 560, tall = 0.24, seconds = 0.6 })
end

function Juno.skill(stage)
	local scene, unit = stage.scene, stage.unit
	local wind = stage.color:Lerp(WHITE, 0.25)
	Moves.join(stage)
	local at = Moves.present(stage, "skill", { v3(3.6, 3, -9.4), v3(0, 4.4, 0), 52 }, { v3(2.4, 3.2, -8.4), v3(0, 4.7, 0), 48 }, 0.8)
	task.wait(0.14)
	Strokes.ring(CFrame.new(at(0, 0.6, 0)), "Wind", wind, 4.6, { spin = 480, tall = 0.24, seconds = 0.7 })
	for i = 0, 1 do task.delay(0.08 + i * 0.2, Strokes.ring, CFrame.new(at(0.2, 6.9, -0.3)), "Wind", wind, 3.9 + i * 0.6, { spin = 560, tall = 0.14, seconds = 0.45 }) end
	task.wait(0.5)

	-- One letter for everyone. It comes down out of the air right into their hand, and the wind that brought it stays with them
	scene:cameraAllies(unit)
	Audio.play("whoosh", 1.2)
	stage.answered = true
	local first, last = math.huge, 0
	local arrives = {}
	for _, ally in stage.targets do
		if ally == unit then continue end
		local flight = 0.46 + math.abs(ally.ground.X - unit.ground.X) * 0.013
		arrives[ally], first, last = flight, math.min(first, flight), math.max(last, flight)
		local hand = ally.actor.model[ally.actor.acts.catch.left and "LeftHand" or "RightHand"]
		Strokes.toss("Letter", "Letter", WHITE, 2.7, at(0.9, 6.6, -0.6), function() return hand.Position - v3(0, 0, 0.5) end, flight, { arc = 3.6, facing = true, tail = stage.deep, shine = 0.15 })
		if not ally.fallen then task.delay(flight - CATCH, ally.actor.play, ally.actor, "catch") end
		task.delay(flight, function()
			Audio.play("sparkle", 1.4 + 0.1 * math.random(), 0.4)
			Effects.burst(hand.Position - v3(0, 0, 0.6), "star", stage.color, 1, 0.28)
			gust(ally.ground, wind)
		end)
	end
	if last == 0 then first = 0 end -- nobody else is left
	function stage.reaches(target) return (arrives[target] or first) - first end
	task.wait(first)
	stage.land()
	task.wait(last - first + 0.1)
	unit.actor:play("boost") -- delivered!
	task.wait(0.55)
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
	scene:cameraAllies(unit)
	Audio.play("thunder", 1.3)
	Effects.lightning(at(3, 44, 3), at(0, 4.6, -1.2), stage.color, 0.36)
	Strokes.wave(at(0, 0, -1.2), "Lightning", stage.color, 6.5, { tall = 2.2, seconds = 0.6 })
	Effects.shockwave(at(0, 0.2, -1.2), stage.color, 26, 0.6)
	FilmKit.shake(0.7)
	scene:cover(at(0, 3, 0), 3, 0.3)
	task.wait(0.16)
	for _, ally in stage.targets do
		if ally ~= unit then
			Effects.lightning(at(0, 4.6, -1.2), scene:chest(ally), stage.color, 0.28)
			if not ally.fallen then ally.actor:play("jolt") end
		end
		Strokes.ring(CFrame.new(ally.ground + up * 0.7), "Lightning", stage.color, 2.7, { spin = 540, tall = 0.35, seconds = 0.6 })
	end
	task.wait(0.16)
	stage.land()
	task.wait(0.45)
	unit.actor:rest(0.4)
end

return Juno
