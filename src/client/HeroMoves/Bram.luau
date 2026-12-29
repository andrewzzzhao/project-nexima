-- How Bram fights: like the wall he guards. Whatever his shield touches freezes.
local Audio = require(script.Parent.Parent.Audio)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local ImpactFrames = require(script.Parent.Parent.ImpactFrames)
local Moves = require(script.Parent.Parent.Moves)
local Strokes = require(script.Parent.Parent.Strokes)

local Bram = {}

local up, v3 = Vector3.yAxis, Vector3.new
local STYLE = Enum.EasingStyle
local PALE = Color3.fromRGB(190, 228, 255)
local STEP = 1.1 -- studs from one crystal to the next

-- Ice that runs over the ground from one place to another, crystal after crystal, along a white edge of frost. Returns how long
-- it takes.
local function run(from, to, color, tall, seconds)
	local way = to - from
	local count = math.max(1, math.floor(way.Magnitude / STEP))
	Strokes.line(from + up * 0.1, to + up * 0.1, PALE, 0.09, seconds, seconds + 0.8)
	for i = 1, count do
		local side = way.Unit:Cross(up) * (i % 2 == 0 and 0.4 or -0.4)
		task.delay((i - 1) / count * seconds, Effects.crystals, from + way * i / count + side, color, tall * (0.7 + 0.3 * (i % 3) / 2), 0.45, true)
	end
	return seconds
end

---- Frost Bash

function Bram.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	Moves.approach(stage, "basic", 4, 0.1, function()
		scene:cameraClash(main, { v3(14.2, 2.8, 6.4), v3(0, 4.4, 2.2), 54 }, { v3(12.4, 2.5, 4.4), v3(0, 4.3, 1.2), 52 }, 1.1, STYLE.Quint)
	end)

	-- Out of his knees, and the rim of the shield is under its chin
	Audio.play("ice.heave")
	Moves.till(stage, 0.18)
	Audio.play("ice.knock")
	Moves.tap(stage, main, 0.4, "lifted")
	Moves.till(stage, 0.44)
	Audio.play("swing.heavy", 0.9)
	Moves.till(stage, 0.54)

	-- Then all of him is behind it. A snow crystal opens where the shield has hit, and they slide over the ground, which freezes
	local way = unit.spot.LookVector
	local across = up:Cross(way)
	Audio.play("ice.bash")
	Strokes.stand("Flake", "Gem", CFrame.lookAlong(scene:chest(main) - way * 1.6 + v3(-2.4, 0.4, 0), v3(1, 0, 0)), PALE, 3.4, 0.5, { turn = 50, thick = 1.6, shine = 0.6 })
	FilmKit.shake(0.7)
	Moves.blow(stage, 0.1, 2.6, "shoved")
	if stage.last then return end
	for i = -1, 1, 2 do
		local foot = main.ground + across * i * 0.8 + up * 0.12
		Strokes.line(foot - way * 0.9, foot + way * 2.3, PALE, 0.08, 0.16, 0.95)
		Effects.burst(foot + way * 2.4, "puff", PALE, 4, 0.5)
	end
	for i = 1, 5 do -- on the side that is away from the camera, so that nothing stands before them
		task.delay(i * 0.03, Effects.crystals, main.ground + way * (i * 1.5 - 2) + v3(-2.2 - 0.4 * (i % 2), 0, 0), stage.color, 1.3 + i * 0.45, 0.7, true)
	end
	scene:look("side", main.ground + v3(10.4, 2.6, 2.4), main.ground + v3(0, 4.4, -0.2), 52, 0.4, STYLE.Quint)
	task.wait(0.46)
	Moves.home(stage)
end

---- Glacier Guard

function Bram.skill(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local side = Moves.join(stage)
	local at = Moves.present(stage, "skill", { v3(2.6 * side, 3, -8.8), v3(-1.5 * side, 4.1, 0), 50 }, { v3(1.9 * side, 3.1, -8), v3(-1.5 * side, 3.7, 0), 48 }, 0.7)
	Audio.play("ice.heave", 0.9, 0.8)
	Moves.till(stage, 0.43)
	local foot = at(0, 0, -2.4)
	Audio.play("ice.slam")
	FilmKit.shake(0.6)
	Strokes.wave(foot, "Ice", stage.color, 3.2, { tall = 1, seconds = 0.5 })
	Effects.shockwave(foot + up * 0.2, stage.color, 14, 0.5)
	Moves.till(stage, 0.6)

	-- The ice runs to whoever he guards, and beside them a snow crystal turns into a shield, on the side of the hand that is free
	local _, free = Moves.hand(main)
	local tall = main.height / 6
	local under = main.ground + v3(2 * free, 0, -1.4) * tall
	local seconds = 0
	if main ~= unit then seconds = run(foot, under, stage.color, 3, math.clamp((under - foot).Magnitude * 0.036, 0.2, 0.4)) end
	local way = Moves.gift(stage, main, seconds + 0.05)
	local place = CFrame.new(under + up * 2.7 * tall) * CFrame.Angles(0, math.rad(-20 * way), 0) -- turned to the camera
	task.wait(seconds)
	Audio.play("ice.aegis")
	Strokes.wave(under, "Ice", stage.color, 2.4 * tall, { tall = 0.5, seconds = 0.45 })
	Strokes.aegis(place, 1.95 * tall, 1.2)
	task.wait(0.22)
	stage.answered = true
	if not main.fallen then main.actor:play(free < 0 and "touch" or "touchRight") end
	stage.land()
	task.wait(0.7)
	if main ~= unit then unit.actor:rest(0.4) end
end

---- Unbroken

function Bram.special(stage)
	local scene, unit = stage.scene, stage.unit
	local side = Moves.join(stage)
	local at = Moves.present(stage, "special", { v3(3 * side, 3.4, -9.4), v3(-1.8 * side, 4, 0), 50 }, { v3(2 * side, 3, -8.6), v3(-1.6 * side, 4, 0), 49 }, 0.85)

	-- Twice his fist on the shield, and all the ice around, from above and from the side where nobody stands, flies to it
	local shield = at(-0.2, 3.7, -1.9)
	for i = 1, 11 do
		local angle, far = math.rad(-4 + 106 * (i * 7 % 11) / 10), 4.4 + i * 5 % 4 * 0.6
		local out = v3(-side * math.cos(angle), math.sin(angle), 0)
		Strokes.toss("Flake", "Gem", PALE, 0.44 + 0.14 * (i % 3), shield + out * far + v3(0, 0, 1 - 0.8 * (i % 3)), shield + out * 0.7, 0.24, { arc = 0.4, wait = 0.045 * i, facing = true, shine = 0.3 })
	end
	Moves.till(stage, 0.66)

	-- Then he stands as if he had grown there
	Audio.play("ice.stand")
	FilmKit.shake(1)
	Strokes.stand("Flake", "Gem", unit.home.Rotation + at(0, 5.6, 1.8), PALE, 4, 1.4, { turn = 60, thick = 1.4, cut = true })
	Strokes.wave(at(0, 0, -1), "Ice", stage.color, 4, { tall = 0.9, seconds = 0.6 })
	Effects.shockwave(at(0, 0.2, 0), stage.color, 24, 0.6)
	for i, spot in { v3(-2.6, 0, 1), v3(2.8, 0, 0.8), v3(-1.6, 0, 2.6), v3(1.8, 0, 2.7) } do
		task.delay(i * 0.03, Effects.crystals, at(spot.X, 0, spot.Z), stage.color, 3 - i * 0.35, 1.3, true)
	end
	Moves.till(stage, 1.12)

	-- From him the ice runs to everyone he stands for, and a shield of it floats before each of them
	scene:cameraAllies(unit)
	stage.answered = true
	for _, ally in scene.units do
		if ally.side == "ally" and ally ~= unit and not ally.fallen then
			local far = math.abs(ally.ground.X - unit.ground.X)
			local tall = ally.height / 6
			local eye = ((workspace.CurrentCamera.CFrame.Position - ally.ground) * v3(1, 0, 1)).Unit
			local before = ally.ground + (eye * 1.9 + eye:Cross(up) * 0.7 * side + up * 2.5) * tall
			run(unit.ground + v3(0, 0, -1), ally.ground + v3(0, 0, -1.8), stage.color, 1.7, far * 0.014)
			task.delay(far * 0.014, Strokes.aegis, CFrame.lookAlong(before, eye), 1.3 * tall, 1)
			task.delay(far * 0.014 + 0.18, scene.cheer, scene, ally)
		end
	end
	task.wait(0.26)
	stage.land()
	task.wait(0.66)
	unit.actor:rest(0.4)
end

---- Winter Citadel

-- The citadel, in the order that it rises: what, how far to the right and behind the team, and how big. The gate comes last.
local CITADEL = {
	{ "Rampart", 0, 9.6, v3(4.6, 6, 3) },
	{ "Tower", -6, 9, v3(2.5, 3.2, 2.5) }, { "Tower", 6, 9, v3(2.5, 3.2, 2.5) },
	{ "Rampart", -11.4, 8.4, v3(3.2, 4.6, 2.6) }, { "Rampart", 11.4, 8.4, v3(3.2, 4.6, 2.6) },
	{ "Tower", -17, 6.4, v3(3.2, 4, 3.2) }, { "Tower", 17, 6.4, v3(3.2, 4, 3.2) },
	{ "Rampart", -10.6, -6.4, v3(3.6, 1.7, 2) }, { "Rampart", 10.6, -6.4, v3(3.6, 1.7, 2) },
	{ "Tower", -5.6, -6.8, v3(1.6, 2.2, 1.6) }, { "Tower", 5.6, -6.8, v3(1.6, 2.2, 1.6) },
}

-- The shield goes up and comes down, and the ground freezes. He has just begun his act "fortress". early: how much of it is left
-- out, in seconds.
local function slam(stage, early)
	local scene, unit = stage.scene, stage.unit
	local function at(x, y, z) return unit.home * v3(x, y, z) end
	unit.actor:skip(early)
	stage.began = os.clock() - early
	scene:pan("front", { at(-4.6, 2.4, -10), at(0.4, 4, 0), 52 }, { at(-3.6, 2, -9), at(0.4, 3.6, 0), 52 }, 0.5 - early, STYLE.Quad)
	scene:alone(unit)
	Moves.till(stage, 0.42)
	Audio.play("ice.hammer")
	ImpactFrames.play(stage, at(0, 0.6, -1.8), { pattern = "drop" })
	Strokes.crack(at(0, 0, -1.6), "Gem", PALE, 11, 1.4)
	Strokes.wave(at(0, 0, -1), "Ice", stage.color, 7, { tall = 2, seconds = 0.6 })
	for side = -1, 1 do Effects.burst(at(side * 3.4, 0.8, 3.4), "puff", PALE, 3, 1.1, -3) end
	FilmKit.shake(1.8)
end

-- Wall after wall, and the gate last of all. every: seconds between two pairs of them. ends: what becomes of them, see
-- Strokes.rise. Returns them.
local function build(stage, every, ends)
	local scene, actor, ground = stage.scene, stage.unit.actor, FilmKit.middle(stage.allies)
	actor:play("guarded", true, true)
	actor:stop(0.6)
	FilmKit.settle()
	scene:pan("front", { ground + v3(12, 5, -24.4), ground + v3(0, 6.4, 0), 58 }, { ground + v3(4.6, 6.4, -26.4), ground + v3(0, 7.2, 0), 55 }, 1.6, STYLE.Quad)
	local walls = {}
	for i, piece in CITADEL do
		walls[i] = Strokes.rise(piece[1], "Frost", nil, CFrame.new(ground + v3(piece[2], -0.2, piece[3])), piece[4], 6, { grows = 0.14, ends = ends })
		Effects.burst(ground + v3(piece[2], 0.6, piece[3] + 2), "puff", PALE, 2, 1, -3)
		if i % 2 == 1 then
			Audio.play("ice.wall", 0.8 + i * 0.04)
			FilmKit.shake(0.5)
			task.wait(every)
		end
	end
	Strokes.rise("Gate", "Frost", nil, CFrame.new(ground + v3(0, -0.2, -7)), v3(3.4, 3.1, 3), 6, { from = 20, grows = 0.13, ends = "cut" })
	task.wait(0.13)
	Audio.play("ice.gate")
	FilmKit.shake(1.4)
	for side = -1, 1, 2 do Effects.burst(ground + v3(side * 4, 0.6, -6), "puff", PALE, 3, 0.9, -2) end
	Effects.light(ground + v3(0, 7, 2), stage.color, 3.4, 40, 0.8)
	for _, ally in stage.targets do scene:gleam(ally, PALE) end
	stage.land()
	return walls
end

function Bram.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	local function at(x, y, z) return unit.home * v3(x, y, z) end
	FilmKit.opening(stage)
	unit.actor:play("fortress", true, true)
	FilmKit.settle()
	slam(stage, 0)
	task.wait(0.34)
	scene:solo(nil)
	local walls = build(stage, 0.09, "stay")
	task.wait(0.7)

	-- He has built walls before. This one holds, too
	Moves.join(stage)
	unit.actor:play("guarded", true, true)
	FilmKit.settle()
	local side = unit.ground.X > scene.CENTER.X + 1 and -1 or 1 -- where the others stand
	scene:pan("front", { at(-3.6 * side, 3.2, -5.6), at(0.8 * side, 4.5, 0), 56 }, { at(-3 * side, 3.4, -5.4), at(0.7 * side, 4.8, 0), 50 }, 1.2, STYLE.Quad)
	for _, wall in walls do Effects.untilCut(wall.Parent) end
	task.wait(1.15)
end

---- The same with the films off, right after a cut-in

Bram.quick = {}

function Bram.quick.ultimate(stage)
	FilmKit.place(stage, stage.unit.home, "fortress")
	slam(stage, 0.16)
	task.wait(0.16)
	build(stage, 0.035, "cut")
	task.wait(0.42)
	stage.unit.actor:rest(0.3)
	stage.scene:cameraWide()
end

return Bram
