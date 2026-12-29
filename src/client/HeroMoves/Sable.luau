-- How Sable fights: first the cut, and only then the pain. Where he was, there is smoke.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Audio = require(script.Parent.Parent.Audio)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local ImpactFrames = require(script.Parent.Parent.ImpactFrames)
local Moves = require(script.Parent.Parent.Moves)
local ScreenFx = require(script.Parent.Parent.ScreenFx)
local Strokes = require(script.Parent.Parent.Strokes)

local Sable = {}

local up, v3 = Vector3.yAxis, Vector3.new
local STYLE = Enum.EasingStyle
local SHADE = Color3.fromRGB(74, 30, 128) -- the colour of his shadows
local HANG = 1.4 -- how many studs his feet are below the head of the one he falls on, when he comes out of the dark


-- He dissolves into smoke, or comes out of it: long wisps that are pulled up, and a little haze behind him.
local function show(stage, visible)
	local unit = stage.unit
	stage.scene:hide(unit, not visible)
	Strokes.wisps(unit.spot.Position, SHADE, 7, 6, 1.8, 0.4)
	Effects.burst(unit.spot.Position + up * 2.6, "wisp", stage.deep, 2, 0.6, -3)
end

-- And in the smoke he goes back into line.
local function slip(stage)
	local scene, unit = stage.scene, stage.unit
	if unit.fallen then return end
	show(stage, false)
	Audio.play("shade.smoke")
	task.wait(0.1)
	scene:put(unit, unit.home)
	unit.actor:rest(0.1)
	scene:cameraWide()
	show(stage, true)
end

---- Shade Cut

function Sable.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	Moves.approach(stage, "basic", 5.4, 0)

	-- One step, and he is behind them. He knows that it was enough
	local way = unit.spot.LookVector
	local past = CFrame.lookAlong(main.ground + way * 5, way)
	local outer = main.ground.X < scene.CENTER.X - 1 and 1 or -1 -- seen from him, who looks away from his team
	Audio.play("shade.dash")
	Effects.afterimage(unit.actor.model, SHADE, 0.35)
	task.delay(0.04, scene.pan, scene, "front", { past * v3(3 * outer, 2.2, -6), past * v3(-1.2 * outer, 3.7, 3), 54 }, { past * v3(2.5 * outer, 2.3, -6.6), past * v3(-1.1 * outer, 3.8, 3), 50 }, 1.2, STYLE.Quint)
	scene:move(unit, past, 0.11, 0, STYLE.Linear)
	task.wait(0.22)

	-- Now the cut opens, and then a second one across it
	Audio.play("shade.open")
	Moves.mark(stage, 180 + 58 * outer, 13, 1, 0.5)
	task.delay(0.07, Moves.mark, stage, 180 - 22 * outer, 9, 0.6, 0.42)
	Moves.blow(stage, 0.09, nil, "crushed")
	if stage.last then return end
	task.wait(0.5)
	slip(stage)
end

---- Umbral Fang

function Sable.skill(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	Moves.present(stage, "fade", { v3(-2.6, 4.6, -6.6), v3(0.5, 4.4, 0), 44 }, { v3(-1.8, 4.3, -5.4), v3(0.4, 4.1, 0), 40 }, 0.5)
	Audio.play("shade.fade")
	task.wait(0.44)
	show(stage, false)
	Audio.play("shade.smoke")
	task.wait(0.1)

	-- Nobody is there. Something gleams high above them …
	local ground = main.ground
	local high = main.height
	scene:cameraClash(main, { v3(14.6, 1.8, 9.4), v3(0, high * 0.86, 1.8), 56 }, { v3(13.8, 1.7, 8.6), v3(0, high * 0.9, 1.8), 54 }, 0.6, STYLE.Quad)
	local spot = CFrame.lookAlong(ground + v3(0, 0, 4.2), -Vector3.zAxis)
	Audio.play("shade.above")
	Effects.burst(spot.Position + up * (high + 1.2), "wisp", stage.deep, 5, 0.9, -2)
	Strokes.wisps(spot.Position + up * (high - 1.4), SHADE, 5, 4.4, 1.5, 0.4)
	task.delay(0.08, Effects.burst, spot.Position + v3(0.6, high + 3.6, 1), "star", stage.color, 1, 0.3)
	task.wait(0.17)
	if unit.fallen then return end

	-- … and there he hangs, with the sword over his head, for as long as a breath. Then the fang comes down
	scene:put(unit, spot + up * (high - HANG))
	unit.actor:play("skill", true, true)
	stage.began = os.clock()
	FilmKit.settle()
	scene:hide(unit, false)
	Moves.till(stage, 0.13)
	Audio.play("shade.plunge")
	task.spawn(scene.move, scene, unit, spot, 0.13, 0, STYLE.Quad, Enum.EasingDirection.In)
	Moves.till(stage, 0.19)
	scene:look("side", ground + v3(11.6, 2.5, 7), ground + v3(0, 3.9, 2), 52, 0.3, STYLE.Quint)
	Strokes.slit(function() return Strokes.along(ground + v3(1.6, high * 0.52, 1.6), v3(0, -1, 0.16)) end, stage.color, high * 2, 1.7, 0.4, { hang = 0.4 }) -- the fang
	Moves.till(stage, 0.28)
	if not stage.last then ScreenFx.impact() end -- that one has its own
	Audio.play("shade.fang")
	Effects.shockwave(ground + up * 0.2, stage.color, 20, 0.5)
	Strokes.wave(ground - v3(0, 0, 1.8), "Void", stage.color, 4.4, { tall = 1, seconds = 0.5 })
	FilmKit.shake(0.8)
	Moves.blow(stage, 0.1, nil, "crushed")
	task.wait(0.5) -- while they go down behind him, he looks over his shoulder
	Moves.home(stage)
end

---- Vanishing Step

function Sable.special(stage)
	local unit = stage.unit
	local at = Moves.present(stage, "fade", { v3(2.8, 4, -8.2), v3(0, 3.8, 0), 48 }, { v3(2, 3.9, -7.2), v3(0, 3.8, 0), 44 }, 0.8)
	Audio.play("shade.fade")
	task.wait(0.42)

	-- His shadows go in all directions, and nobody knows which of them he is
	for i = -1, 1 do Effects.afterimage(unit.actor.model, SHADE, 0.3, v3(i * 4, 0, i == 0 and 2 or 0.5)) end
	show(stage, false)
	Audio.play("shade.smoke")
	task.wait(0.24)
	unit.actor:play("special", true, true)
	FilmKit.settle()
	show(stage, true)
	task.wait(0.14)
	Audio.play("shade.return")
	Effects.shockwave(at(0, 0.2, 0), stage.color, 20, 0.6)
	Strokes.ring(CFrame.new(at(0, 0.5, 0)), "Void", stage.color, 4.2, { spin = 420, tall = 0.16, seconds = 0.6 })
	stage.land()
	task.wait(0.5)
end

---- Eclipse Waltz

local NIGHT, HORIZON = Color3.fromRGB(13, 5, 34), Color3.fromRGB(66, 26, 118)

-- The black sun, seen from a place: its light only gets past the moon on one side. It goes with the night.
local function eclipse(stage, at, from, size)
	local place, behind = CFrame.lookAt(at, from), 0.4
	local far = 1 + behind * size / (at - from).Magnitude -- what is further back looks smaller
	local function ball(offset, wide, color)
		local part = Effects.makePart(place * CFrame.new(offset * size), Vector3.one * size * wide)
		part.Shape, part.Material, part.Color, part.Transparency = Enum.PartType.Ball, Enum.Material.Neon, color, 0
		part.Parent = stage.night
	end
	ball(v3(0.055, 0.05, behind), 1.05 * far, stage.color:Lerp(Color3.new(1, 1, 1), 0.8))
	ball(Vector3.zero, 1, Color3.new())
	Effects.picture(place * CFrame.new(0.05 * size, 0.04 * size, 1.4 * size), size * 3.6, Images.glow, stage.color, 2.2, 9).Parent = stage.night
end

-- The steps of the waltz: one, two, three, and once more. The act, where he gets to and where he looks (seen from the one that he
-- dances around), which way the cut goes, and how long that takes.
local STEPS = {
	{ act = "waltzLunge", at = v3(-4.6, 0, 4.6), way = v3(-1, 0, 0.12), cut = v3(1, 0.1, 0.1), seconds = 0.2 },
	{ act = "waltzRise", at = v3(4.2, 0, 4), way = v3(0.5, 0, 1), cut = v3(0.55, 1, -0.1), seconds = 0.14 },
	{ act = "waltzFall", at = v3(-2.4, 2.4, 4.2), way = v3(0.6, 0, -1), cut = v3(-0.3, 1, 0.1), seconds = 0.16 },
	{ act = "waltzLunge", at = v3(4.8, 0, 4.4), way = v3(1, 0, 0.2), cut = v3(1, -0.45, 0), seconds = 0.2 },
	{ act = "waltzFall", at = v3(2.4, 2.6, 4.2), way = v3(-0.7, 0, -1), cut = v3(0.8, 1, 0.1), seconds = 0.14 },
	{ act = "waltzRise", at = v3(-3.8, 0, 4.8), way = v3(-0.5, 0, 1), cut = v3(-1, 0.75, 0), seconds = 0.2 },
}

-- He is never where they look, and every cut stays in the air where it was. rest: how long after the last of them, in seconds.
-- Returns them.
local function waltz(stage, steps, rest)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local actor, ground, chest = unit.actor, main.ground, scene:chest(main) + v3(0, 0, 3.2)
	local total, cuts, began = rest, {}, os.clock()
	for _, step in steps do total += step.seconds end
	for i, step in steps do
		local goal = CFrame.lookAlong(ground + step.at, step.way)
		local from = goal * CFrame.new(0, 0, step.at.Y > 0 and 2.4 or 6) + up * (step.at.Y > 0 and 1.6 or 0)
		local first, side = i % 3 == 1, i % 2 * 2 - 1
		if first then
			FilmKit.place(stage, from, step.act)
			side = i == 1 and 1 or -1
			scene:pan("behind", { ground + v3(6 * side, 2.2, 13.8), ground + v3(-0.4 * side, 4.3, 0), 54 }, { ground + v3(2.6 * side, 2, 12.8), ground + v3(0, 4.8, 0), 52 }, 0.55, STYLE.Quad)
		else
			Effects.afterimage(actor.model, SHADE, 0.3)
			scene:put(unit, from)
			actor:play(step.act, true, true)
		end
		task.spawn(scene.move, scene, unit, goal, 0.1, 0, STYLE.Quint)
		local cut = Strokes.along(chest + v3(0, 0.25 * (i % 3 - 1), 0.12 * i), step.cut)
		cuts[i] = cut
		local left = total - (os.clock() - began)
		Strokes.slit(function() return cut end, stage.color, 17, 0.42, left + 0.22, { hang = 0.9 })
		Audio.play("shade.cut", first and 0.85 or 1 + i % 3 * 0.08)
		if first and not main.fallen then -- only now and then, or it would flicker
			scene:flash(main, stage.color)
			main.actor:play("hurt")
		end
		task.spawn(scene.move, scene, main, main.home * CFrame.new(-0.7 * side, 0, 0) * CFrame.Angles(0, 0, 0.07 * side), 0.05, 0, STYLE.Quad)
		FilmKit.shake(first and 0.7 or 0.4)
		task.wait(step.seconds)
	end
	task.spawn(scene.move, scene, main, main.home, 0.2, 0, STYLE.Quad)
	return cuts
end

local SNAP = 0.42 -- seconds of his act until he snaps his fingers

-- Silence. He has turned his back on them, and the cuts are still in the air, until he snaps his fingers. early: how much of the
-- silence is left out, in seconds.
local function snap(stage, cuts, early)
	local scene, foes, main = stage.scene, stage.foes, stage.main
	local ground, chest = main.ground, scene:chest(main) + v3(0, 0, 3.2)
	FilmKit.place(stage, CFrame.lookAlong(ground + v3(3.7, 0, 7.4), v3(-0.35, 0, 1)), "snap")
	stage.unit.actor:skip(early)
	scene:pan("behind", { ground + v3(3, 2.2, 16.4), ground + v3(1.5, 4.7, 3), 50 }, { ground + v3(2.4, 2.3, 15.8), ground + v3(1.2, 4.6, 3), 47 }, 0.7 - early, STYLE.Sine) -- from here he hides none of them
	task.wait(SNAP - early)
	Audio.play("shade.snap")
	Audio.play("shade.sever")
	for _, cut in cuts do Strokes.slit(function() return cut end, stage.color:Lerp(Color3.new(1, 1, 1), 0.3), 26, 1.3, 0.58, { hang = 0.25, grow = 0.4 }) end
	task.wait(0.09)
	ImpactFrames.play(stage, chest, { pattern = "cut", struck = foes, from = chest + v3(-20, 3, 0) })
	Strokes.crack(ground, "Gem", stage.color, 15, 1.5)
	Strokes.wave(ground, "Void", stage.color, 6, { tall = 2.6, seconds = 0.6 })
	Effects.shockwave(ground + up * 0.3, stage.color, 36, 0.7)
	Effects.light(ground + v3(0, 6, 4), stage.color, 4, 32, 0.8)
	for _, foe in foes do
		Effects.burst(scene:chest(foe), "shard", stage.color, 12, 1.1)
		Effects.burst(foe.ground + v3(0, 1, -3), "wisp", stage.deep, 5, 1.5, -3)
	end
	Audio.play("shade.end")
	FilmKit.shake(1.6)
	stage.land()
end

-- Everyone but the one he dances around sees it coming.
local function gasp(stage)
	local others = {}
	for _, foe in stage.foes do if foe ~= stage.main then table.insert(others, foe) end end
	FilmKit.brace(others)
end

function Sable.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	local actor, home, ground = unit.actor, unit.home, stage.main.ground
	FilmKit.opening(stage)

	-- The sun goes black behind him, and he asks for this dance
	FilmKit.night(stage, scene.CENTER, NIGHT, HORIZON, 0)
	eclipse(stage, home * v3(29, 27, 48), home * v3(-2, 2, -8), 21)
	eclipse(stage, ground + v3(-15, 30, -50), ground + v3(0, 2, 14), 17)
	FilmKit.lamps(stage, home)
	actor:play("bow", true, true)
	FilmKit.settle()
	scene:pan("front", { home * v3(-2.9, 2, -9.4), home * v3(0.9, 4.3, 0), 52 }, { home * v3(-2.2, 2.1, -8), home * v3(0.8, 4.2, 0), 49 }, 0.9, STYLE.Quad)
	Audio.play("shade.bow")
	task.wait(0.66)
	Audio.play("shade.smoke", 0.9)
	Strokes.wisps(unit.spot.Position, SHADE, 7, 6.6, 1.7, 0.42)
	Effects.afterimage(actor.model, SHADE, 0.2, up * 1.5)
	scene:hide(unit, true)
	task.wait(0.1)

	-- One, two, three …
	gasp(stage)
	FilmKit.lamps(stage, CFrame.new(ground + v3(0, 0, 6)) * CFrame.Angles(0, math.pi, 0))
	snap(stage, waltz(stage, STEPS, 0.44), 0)
	task.wait(1)
end

---- The same with the films off, right after a cut-in. ready: what he does behind it

Sable.quick = { ready = {} }

-- He bows, and then there is only smoke
function Sable.quick.ready.ultimate(stage)
	stage.unit.actor:play("bow", true)
	Audio.play("shade.bow")
	task.delay(0.4, show, stage, false)
end

function Sable.quick.ultimate(stage)
	gasp(stage)
	snap(stage, waltz(stage, { STEPS[1], STEPS[2], STEPS[3] }, 0.12), 0.2)
	if stage.last then return end
	task.wait(0.42)
	slip(stage)
end

return Sable
