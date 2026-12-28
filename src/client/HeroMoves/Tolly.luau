-- How Tolly fights: everything is a drum, the ground most of all.
local Audio = require(script.Parent.Parent.Audio)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local Moves = require(script.Parent.Parent.Moves)
local Strokes = require(script.Parent.Parent.Strokes)

local Tolly = {}

local up, v3 = Vector3.yAxis, Vector3.new
local PARTY = { Color3.fromRGB(255, 214, 102), Color3.fromRGB(255, 122, 89), Color3.fromRGB(255, 246, 224), Color3.fromRGB(122, 214, 255) }
local REACH = 4.4 -- studs in front of him where his drum comes down

-- One beat: it runs over the ground in rings, and notes come out of it. size 1 is that of a blow.
local function beat(stage, ground, size)
	Audio.play("boom", 1.7 - size * 0.4, 0.4 + size * 0.4)
	Effects.shockwave(ground + up * 0.2, stage.color, 13 * size, 0.5)
	task.delay(0.07, Effects.shockwave, ground + up * 0.2, PARTY[1], 20 * size, 0.55)
	Strokes.wave(ground, "Blaze", stage.color, 5 * size, { tall = 1.7 * size, seconds = 0.5 })
	Effects.burst(ground + up * 0.6, "firework", stage.color, math.ceil(5 * size), 0.6)
	FilmKit.shake(0.4 * size)
	local turn = math.random() * 6
	for i = 1, math.ceil(3 * size) do
		local angle = turn + i * 2.4
		local way = v3(math.cos(angle), 0, math.sin(angle)) * (1.4 + 1.2 * size)
		Strokes.toss("Note", "Gem", PARTY[(i - 1) % #PARTY + 1], 1.1 + 0.2 * (i % 3), ground + up * 0.6 + way * 0.3, ground + way + up * (4 + 1.4 * (i % 3)), 0.6 + 0.08 * i, { spin = 0.4 })
	end
end

---- Drum Strike

function Tolly.basic(stage)
	local unit = stage.unit
	Moves.approach(stage, "basic", 4.8, 0.1)
	Audio.play("whoosh", 1, 0.7)
	Moves.till(stage, 0.15)
	Moves.tap(stage)
	Moves.till(stage, 0.4)
	Audio.play("lunge", 0.8)
	Moves.till(stage, 0.52)
	beat(stage, unit.spot * v3(0, 0, -REACH), 1)
	Moves.blow(stage, 0.09)
	task.wait(0.3)
	Moves.home(stage)
end

---- Rally Beat

function Tolly.skill(stage)
	local scene, unit = stage.scene, stage.unit
	Moves.join(stage)
	local at = Moves.present(stage, "skill", { v3(-3.8, 1.8, -10.6), v3(0, 3.4, 0), 54 }, { v3(-2.8, 2, -9.6), v3(0, 3.6, 0), 52 }, 0.85)
	Moves.till(stage, 0.27)
	beat(stage, at(0.9, 0, -REACH), 0.6)
	Moves.till(stage, 0.59)
	beat(stage, at(-0.9, 0, -REACH), 0.7)
	Moves.till(stage, 0.85)

	-- The third one is for everyone: it runs along the row, throws them up a bit, and they come down ready to fight
	scene:cameraAllies(unit, true)
	unit.actor:play("rally", true, true)
	task.wait(0.16)
	local middle = at(0, 0, -REACH)
	beat(stage, middle, 1.3)
	stage.answered = true
	for i, ally in stage.targets do
		if ally == unit then continue end
		task.delay(math.abs(ally.ground.X - unit.ground.X) * 0.014, function()
			Strokes.ring(CFrame.new(ally.ground + up * 0.8), "Light", stage.color, 2.7, { spin = 380, tall = 0.5, seconds = 0.6 })
			scene:cheer(ally)
			if not ally.fallen then scene:move(ally, ally.home, 0.32, 0.55) end
		end)
		Strokes.toss("Note", "Gem", PARTY[i % #PARTY + 1], 1.7, middle + up * 0.6, function() return scene:chest(ally) + up * 3.2 end, 0.5, { arc = 2, spin = 0.8 })
	end
	task.wait(0.2)
	stage.land()
	task.wait(0.8)
	unit.actor:rest(0.4)
end

---- Encore

function Tolly.special(stage)
	local scene, unit = stage.scene, stage.unit
	Moves.join(stage)
	local at = Moves.present(stage, "special", { v3(2.4, 4.9, -6.4), v3(-0.2, 4.8, 0), 46 }, { v3(1.6, 5, -5.4), v3(-0.3, 5, 0), 42 }, 0.6)
	Audio.play("sparkle", 1.2, 0.7)
	task.wait(0.56)

	-- They want to hear it again, and he comes down on the first note
	scene:cameraAllies(unit, true)
	unit.actor:play("encore", true, true)
	Audio.play("whoosh", 0.9)
	task.wait(0.43)
	beat(stage, at(0, 0, -REACH), 1.6)
	for i, ally in stage.targets do
		local above = ally.ground + up * 9
		for k = 0, 1 do Effects.burst(above + v3(k * 1.6 - 0.8, k, 0), "petal", PARTY[(i + k) % #PARTY + 1], 7, 1.7) end
		task.delay(0.1 + i * 0.05, Strokes.toss, "Note", "Gem", PARTY[i % #PARTY + 1], 1.6, above, function() return scene:chest(ally) + up * 0.4 end, 0.5, { spin = 0.8 })
	end
	task.wait(0.2)
	stage.land()
	task.wait(1)
	unit.actor:rest(0.4)
end

return Tolly
