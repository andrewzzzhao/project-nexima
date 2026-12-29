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
		scene:cameraClash(main, { v3(13.6, 2.2, 5), v3(0, 4.4, 2.7), 54 }, { v3(12.6, 2.3, 3), v3(0, 4.4, 1.9), 52 }, 1, STYLE.Quint)
	end)

	-- Out of his knees, and the rim of the shield is under its chin
	Audio.play("ice.heave")
	Moves.till(stage, 0.19)
	Audio.play("ice.knock")
	Moves.tap(stage, main, 0.4, "lifted")
	Moves.till(stage, 0.44)
	Audio.play("swing.heavy", 0.9)
	Moves.till(stage, 0.54)

	-- Then all of him is behind it, and a snow crystal opens where the shield has hit
	local way = unit.spot.LookVector
	local across = up:Cross(way)
	Audio.play("ice.bash")
	Strokes.stand("Flake", "Gem", CFrame.lookAlong(scene:chest(main) - way * 1.6 + v3(-2.4, 0.4, 0), v3(1, 0, 0)), PALE, 3.4, 0.5, { turn = 50, thick = 1.6, shine = 0.6 })
	FilmKit.shake(0.7)
	stage.encore = true
	Moves.blow(stage, 0.1, 0.3, "hurt")
	if stage.last then return end

	-- And this wall goes on: he pushes it over the ground, which freezes under them, until one last heave throws it off
	local PUSH, FAR = 0.22, 2.7
	Audio.play("ice.skid")
	task.spawn(scene.move, scene, main, main.spot * CFrame.new(0, 0, FAR), PUSH, 0, STYLE.Sine)
	task.spawn(scene.move, scene, unit, unit.spot * CFrame.new(0, 0, -FAR), PUSH, 0, STYLE.Sine)
	scene:look("side", main.ground + v3(11.4, 2.3, 0.6), main.ground + v3(0, 4.4, -0.9), 52, PUSH + 0.1, STYLE.Quad)
	for i = -1, 1, 2 do
		local foot = main.ground + across * i * 0.8 + up * 0.12
		Strokes.line(foot - way * 0.6, foot + way * FAR, PALE, 0.08, PUSH, 0.7)
	end
	for i = 1, 5 do -- on the side that is away from the camera, so that nothing stands before them
		task.delay(i * 0.04, function()
			local along = main.ground + way * (i * 1.2 - 1.6)
			Effects.crystals(along + v3(-2.2 - 0.4 * (i % 2), 0, 0), stage.color, 1.5 + i * 0.7, 0.55, true)
			Effects.burst(along + way * 1.4 + up * 0.3, "puff", PALE, 2, 0.5, -1)
		end)
	end
	task.wait(PUSH + 0.05)
	Audio.play("ice.knock", 0.85)
	if not main.fallen then main.actor:play("hurt", true) end
	Effects.burst(scene:chest(main) - way * 1.8, "shard", PALE, 9, 0.7)
	task.spawn(scene.move, scene, main, main.spot * CFrame.new(0, 0, 1.4), 0.14, 0, STYLE.Quad)
	FilmKit.shake(0.5)
	task.wait(0.1)
	Moves.land(stage, "lands", { v3(3.2, 2.6, -8.6), v3(-0.9, 4.8, 0), 54 }, { v3(2.2, 3.2, -6.5), v3(-0.7, 4, 0), 46 }, 0.42)
end

---- Glacier Guard

function Bram.skill(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local side = Moves.join(stage)
	local at = Moves.present(stage, "skill", { v3(2.6 * side, 3, -8.4), v3(-1.2 * side, 4.2, 0), 51 }, { v3(1.8 * side, 3.1, -7.4), v3(-1.1 * side, 3.4, 0), 49 }, 0.6)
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
	local under = main.ground + v3(2.6 * free, 0, -1) * tall
	local seconds = 0
	if main ~= unit then seconds = run(foot, under, stage.color, 3, math.clamp((under - foot).Magnitude * 0.036, 0.2, 0.4)) end
	local way = Moves.gift(stage, main, seconds + 0.05)
	local place = CFrame.new(under + up * 2.7 * tall) * CFrame.Angles(0, math.rad(-20 * way), 0) -- turned to the camera
	task.wait(seconds)
	Audio.play("ice.aegis")
	Strokes.wave(under, "Ice", stage.color, 2.4 * tall, { tall = 0.5, seconds = 0.45 })
	Strokes.aegis(place, 1.62 * tall, 1.2)
	task.wait(0.2)
	stage.answered = true
	if not main.fallen then main.actor:play(free < 0 and "touch" or "touchRight") end
	stage.encore = main ~= unit
	stage.land()
	if main == unit then return task.wait(0.7) end
	task.wait(0.42)

	-- He looks over to it, and nods: this one will hold
	unit.actor:play("nods", true, true)
	FilmKit.settle()
	scene:look("front", at(2.5, 4, -6.6), at(-0.5, 4.3, 0), 46)
	scene:look("front", at(2, 4.2, -5.8), at(-0.5, 4.5, 0), 44, 0.6, STYLE.Quad)
	scene:alone(unit)
	task.wait(0.4)
	unit.actor:rest(0.4)
end

---- Unbroken

function Bram.special(stage)
	local scene, unit = stage.scene, stage.unit
	local side = Moves.join(stage)
	local at = Moves.present(stage, "special", { v3(3, 3.8, -8), v3(-1, 4.2, 0), 50 }, { v3(2.2, 3.2, -7.2), v3(-0.9, 3.9, 0), 50 }, 0.8)

	-- Twice his fist on the shield, and all the ice around flies to it
	local shield = at(-0.4, 3.6, -1.9)
	for i = 1, 11 do
		local share, far = i * 7 % 11 / 10, 4.4 + i * 5 % 4 * 0.6
		local angle = math.rad(share < 0.5 and 100 * share or 80 + 100 * share) -- from the left and the right, so that none crosses his face
		local out = v3(math.cos(angle), math.sin(angle), 0)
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
	local shields = {}
	for _, ally in scene.units do
		if ally.side == "ally" and ally ~= unit and not ally.fallen then
			local far = math.abs(ally.ground.X - unit.ground.X)
			local tall = ally.height / 6
			local eye = ((workspace.CurrentCamera.CFrame.Position - ally.ground) * v3(1, 0, 1)).Unit
			local before = ally.ground + (eye * 1.9 + eye:Cross(up) * 0.9 * side + up * 2.4) * tall
			table.insert(shields, before + eye * 0.3)
			run(unit.ground + v3(0, 0, -1), ally.ground + v3(0, 0, -1.8), stage.color, 1.7, far * 0.014)
			task.delay(far * 0.014, Strokes.aegis, CFrame.lookAlong(before, eye), 1.25 * tall, 1.1)
			task.delay(far * 0.014 + 0.18, scene.cheer, scene, ally)
		end
	end
	task.wait(0.26)
	stage.land()

	-- Once more his fist on the shield, and every one of them answers
	Moves.till(stage, 1.68)
	Audio.play("ice.tap", 0.9)
	for i, place in shields do task.delay(0.05 * i, Strokes.glint, place, PALE, 2.6, 0.26) end
	FilmKit.shake(0.4)
	task.wait(0.4)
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
	scene:solo(nil) -- the others are back with the next cut
	slam(stage, 0)
	task.wait(0.24)
	local walls = build(stage, 0.09, "stay")
	task.wait(0.34)

	-- The camera flies up to the gate, and behind it he stands. He has built walls before. He knocks on his shield and turns it to the front: this one holds, too
	local ground = FilmKit.middle(stage.allies)
	scene:look("front", ground + v3(1.2, 4.8, -11.5), ground + v3(0, 5.4, 0), 60, 0.32, STYLE.Quad)
	task.wait(0.24)
	Moves.join(stage)
	unit.actor:play("holds", true, true)
	FilmKit.settle()
	scene:pan("front", { at(3.7, 3.7, -5.6), at(-0.8, 4.4, 0), 54 }, { at(2.7, 4.4, -5.6), at(-0.9, 4.2, 0), 45 }, 1.4, STYLE.Quad)
	for _, wall in walls do Effects.untilCut(wall.Parent) end
	for i = 1, 9 do -- it has begun to snow
		local spot = at(3.4 - 1.1 * i, 7.5 + i % 3, 1.2 - 1.1 * (i % 4))
		Strokes.toss("Flake", "Gem", PALE, 0.13 + 0.05 * (i % 3), spot, spot + v3(0.7, -6, 0), 1.6 + 0.2 * (i % 3), { facing = true, shrink = 0 })
	end
	task.wait(0.88)
	local hand = unit.actor.model.LeftHand.Position
	Strokes.glint(hand:Lerp(workspace.CurrentCamera.CFrame.Position, 0.22), PALE, 3, 0.3) -- its front catches the light
	task.wait(0.3)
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
