-- How the Drift Shade fights: without a sound, and from very near.
local Audio = require(script.Parent.Parent.Audio)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local Moves = require(script.Parent.Parent.Moves)
local Strokes = require(script.Parent.Parent.Strokes)

local Shade = {}

local up, v3 = Vector3.yAxis, Vector3.new
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection

-- The marks of a claw, right before the target. from: where it comes from, in degrees: 0 from its right, 90 from above, 180
-- from its left
local function claw(stage, from, length)
	local chest = stage.scene:chest(stage.main)
	local way = ((stage.unit.spot.Position - chest) * v3(1, 0, 1)).Unit
	local place = CFrame.lookAlong(chest + way * 1.2, -way) * CFrame.Angles(0, 0, math.rad(from + 180))
	Audio.play("slash", 1.15 + math.random() * 0.2, 0.7)
	Strokes.claw(function() return place end, stage.color, length, 0.62, 0.3, { hang = 0.4 })
end

-- Backwards to its place. Its robe follows later.
local function home(stage)
	local scene, unit = stage.scene, stage.unit
	unit.actor:play("back")
	scene:cameraWide(0.9)
	Audio.play("whoosh", 0.8, 0.5)
	task.wait(0.08)
	scene:move(unit, unit.home, 0.5, 0.5, STYLE.Cubic, DIRECTION.Out)
end

-- It turns into smoke, or comes out of it.
local function show(stage, visible)
	local unit = stage.unit
	unit.hidden = not visible
	Effects.show(unit.actor.model, visible)
	Effects.burst(unit.spot * v3(0, 4, 0), "puff", stage.deep, 8, 0.8)
	Effects.burst(unit.spot * v3(0, 4, 0), "glow", stage.color, 6, 0.9)
end

---- Claw

function Shade.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	scene:setActive(nil)
	local place = Moves.around(stage, unit.ground.X < main.ground.X and -1 or 1)
	local spot = CFrame.lookAt(place(1.4, 0, -5.4), main.ground)

	-- It dives at them, seen over their shoulder
	unit.actor:play("glide", true)
	scene:pan("behind", { place(3.4, 7, 10), place(0.4, 4.6, -14), 50 }, { place(3.2, 3.4, 8), place(0.8, 3.9, -4), 50 }, 0.5, STYLE.Sine)
	Audio.play("whoosh", 0.65)
	task.wait(0.1)
	Moves.echo(stage, 4, 0.07)
	scene:move(unit, spot, 0.36, 0, STYLE.Sine, DIRECTION.In)

	-- Three cuts, and it gets nearer with each
	task.spawn(scene.move, scene, unit, spot * CFrame.new(0, 0, -1.9), 0.45, 0, STYLE.Sine)
	unit.actor:play("basic", true)
	task.wait(0.05)
	claw(stage, 32, 7)
	task.wait(0.04)
	Moves.tap(stage)
	task.wait(0.11)
	claw(stage, 148, 7)
	task.wait(0.04)
	Moves.tap(stage)
	task.wait(0.16)
	claw(stage, 62, 8.4)
	claw(stage, 118, 8.4)
	task.wait(0.04)
	Moves.blow(stage, 0.08)
	task.wait(0.34)
	home(stage)
end

---- Hollow Rend

function Shade.skill(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	scene:setActive(nil)
	local place = Moves.around(stage, unit.ground.X < main.ground.X and -1 or 1)

	-- Something dark comes out of its heart, and it closes its claws around it
	local at = unit.ground
	unit.actor:play("gather", true)
	scene:pan("behind", { at + v3(4.8, 4.4, 13), at + v3(0.3, 5.2, 0), 54 }, { at + v3(2.8, 5, 10.4), at + v3(0.1, 5.7, 0), 50 }, 0.8, STYLE.Quad)
	Audio.play("chimes", 0.5, 0.7)
	task.wait(0.32)
	local start, thrown = nil, nil
	local before = scene:chest(main) + (at - main.ground).Unit * 1.4
	Strokes.hole(function()
		if thrown then return start:Lerp(before, math.min(1, (os.clock() - thrown) / 0.24)) end
		start = unit.actor:where("Chest") + v3(0, 0.3, 2.3)
		return start
	end, stage.color, 0.85, 0.92)
	task.wait(0.36)

	-- It throws it at them, and is gone
	unit.actor:play("cast", true)
	task.wait(0.09)
	thrown = os.clock()
	Audio.play("whoosh", 0.55)
	task.wait(0.05)
	scene:pan("behind", { place(3.2, 7, 10), place(0.4, 4.6, -12), 50 }, { place(3.2, 3.4, 8), place(0.6, 4, -3), 50 }, 0.4, STYLE.Quad)
	task.wait(0.2)
	show(stage, false)

	-- It comes out of the dark right before them and tears it apart
	scene:put(unit, CFrame.lookAt(place(1, 0, -4), main.ground))
	unit.actor:play("skill", true, true)
	show(stage, true)
	task.wait(0.14)
	claw(stage, 40, 9)
	claw(stage, 140, 9)
	task.wait(0.05)
	Audio.play("boom", 1.3, 0.8)
	Effects.shockwave(main.ground + up * 0.2, stage.color, 18, 0.5)
	Strokes.wave(main.ground, "Void", stage.color, 5, { tall = 2, seconds = 0.5 })
	FilmKit.shake(0.9)
	Moves.blow(stage, 0.1)
	task.wait(0.42)
	home(stage)
end

return Shade
