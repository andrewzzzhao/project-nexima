-- How Bram fights: like the wall he guards. Whatever his shield touches freezes.
local Audio = require(script.Parent.Parent.Audio)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local Moves = require(script.Parent.Parent.Moves)
local Strokes = require(script.Parent.Parent.Strokes)

local Bram = {}

local up, v3 = Vector3.yAxis, Vector3.new
local PALE = Color3.fromRGB(190, 228, 255)
local STEP = 1.7 -- studs from one crystal to the next

-- Ice that runs over the ground from one place to another, crystal after crystal. Returns how long it takes.
local function run(from, to, color, tall, seconds)
	local way = to - from
	local count = math.max(1, math.floor(way.Magnitude / STEP))
	for i = 1, count do
		local side = way.Unit:Cross(up) * (i % 2 == 0 and 0.35 or -0.35)
		task.delay((i - 1) / count * seconds, Effects.crystals, from + way * i / count + side, color, tall * (0.75 + 0.25 * (i % 3)), 0.5, true)
	end
	return seconds
end

---- Frost Bash

function Bram.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	Moves.approach(stage, "basic", 4, 0.08)
	Audio.play("whoosh", 0.85, 0.7)
	task.wait(0.15)
	Moves.tap(stage)
	task.wait(0.18)
	Audio.play("lunge", 0.7)
	task.wait(0.12)

	-- All of him is behind it. Where the shield has hit there is a star of frost, and the ground behind them freezes
	local way = unit.spot.LookVector
	Audio.play("ice", 0.8, 0.9)
	Strokes.stand("Flake", "Gem", function() return CFrame.lookAlong(scene:chest(main) - way * 2.1, way) end, PALE, 2.5, 0.42, { turn = 30, thick = 2, shine = 0.8 })
	run(main.ground + way * 1.4, main.ground + way * 7, stage.color, 2.6, 0.16)
	Strokes.wave(main.ground, "Ice", stage.color, 4.4, { tall = 1.2, seconds = 0.5 })
	FilmKit.shake(0.6)
	Moves.blow(stage, 0.1, 1.9)
	task.wait(0.34)
	Moves.home(stage)
end

---- Glacier Guard

function Bram.skill(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	Moves.join(stage)
	local at = Moves.present(stage, "skill", { v3(2.8, 3, -8), v3(0, 3.6, 0), 50 }, { v3(2.2, 3.2, -7), v3(0, 3.5, 0), 47 }, 0.7)
	Audio.play("whoosh", 0.8, 0.7)
	task.wait(0.42)
	local foot = at(-0.2, 0, -1.9)
	Audio.play("boom", 1.4, 0.8)
	Audio.play("ice", 0.9)
	FilmKit.shake(0.6)
	Strokes.wave(foot, "Ice", stage.color, 4, { tall = 1.3, seconds = 0.5 })
	Effects.shockwave(foot + up * 0.2, stage.color, 14, 0.5)
	task.wait(0.14)

	-- The ice runs to whoever he guards. A snow crystal rises before them, turns once and goes into them
	Moves.pair(stage, main)
	if main ~= unit then task.wait(run(foot, main.ground - up * 0.1 + v3(0, 0, -2.4), stage.color, 1.7, 0.22)) end
	local before = main.home * CFrame.new(0, 3.3, -2.6)
	Audio.play("ice", 1.25)
	Audio.play("chimes", 0.9, 0.7)
	Strokes.stand("Flake", "Gem", before, PALE, 2.3, 0.62, { turn = 120, thick = 2, into = scene:chest(main) })
	Strokes.ring(CFrame.new(main.ground + up * 0.8), "Ice", stage.color, 3.2, { spin = 160, tall = 0.5, seconds = 0.6 })
	task.wait(0.5)
	stage.land()
	Strokes.aegis(main.home * CFrame.new(0, 2.7, -2.3), 2.5, 0.95)
	task.wait(0.9)
	unit.actor:rest(0.4)
end

---- Unbroken

function Bram.special(stage)
	local scene, unit = stage.scene, stage.unit
	Moves.join(stage)
	local at = Moves.present(stage, "special", { v3(3.2, 3.2, -9.4), v3(0.2, 3.5, 0), 50 }, { v3(2.2, 3, -8), v3(0.1, 3.5, 0), 48 }, 0.85)
	task.wait(0.66)

	-- Twice his fist on the shield, and then he stands as if he had grown there
	local crest = at(0, 5.4, 1.6)
	Audio.play("boom", 1, 1)
	Audio.play("ice", 0.75)
	FilmKit.shake(1)
	Strokes.stand("Flake", "Gem", unit.home.Rotation + crest, PALE, 3.8, 1.9, { turn = 40, thick = 1.4 })
	Strokes.wave(at(0, 0, 0), "Ice", stage.color, 6.4, { tall = 1.6, seconds = 0.6 })
	Effects.shockwave(at(0, 0.2, 0), stage.color, 24, 0.6)
	for i, spot in { v3(-2.6, 0, 1), v3(2.8, 0, 0.8), v3(-1.6, 0, 2.6), v3(1.8, 0, 2.7) } do
		task.delay(i * 0.03, Effects.crystals, at(spot.X, 0, spot.Z), stage.color, 3 - i * 0.35, 1.3, true)
	end
	task.wait(0.34)

	-- From him the ice runs to everyone he stands for
	scene:cameraAllies(unit)
	for _, ally in scene.units do
		if ally.side == "ally" and ally ~= unit and not ally.fallen then
			local far = math.abs(ally.ground.X - unit.ground.X)
			run(unit.ground + v3(0, -0.1, -1), ally.ground + v3(0, -0.1, -1.6), stage.color, 1.2, far * 0.016)
			task.delay(far * 0.016 + 0.06, Strokes.aegis, ally.home * CFrame.new(0, 2.4, -2.2), 2.2, 1)
		end
	end
	task.wait(0.2)
	stage.land()
	task.wait(0.95)
	unit.actor:rest(0.4)
end

return Bram
