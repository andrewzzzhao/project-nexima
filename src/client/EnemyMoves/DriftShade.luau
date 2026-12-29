-- How the Drift Shade fights: without a sound, and from very near.
local Audio = require(script.Parent.Parent.Audio)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local Moves = require(script.Parent.Parent.Moves)
local Strokes = require(script.Parent.Parent.Strokes)

local Shade = {}

local up, v3 = Vector3.yAxis, Vector3.new
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local REACH = 4.7 -- studs between it and somebody whose chest its claw gets to
local INK = Color3.fromRGB(34, 12, 78) -- the dark edges of what its claws leave

-- The colour of what it does: a guardian has its own.
local function shine(stage) return stage.unit.def.look and stage.unit.actor.tone or stage.color end

-- The marks of a claw, right before a place. tilt: where they go to in the picture, in degrees: 0 to the right, 90 up
local function claw(stage, at, tilt, length, seconds)
	local viewer = (workspace.CurrentCamera.CFrame.Position - at).Unit
	local way = CFrame.fromAxisAngle(viewer, math.rad(tilt)) * -viewer:Cross(up).Unit
	local place = CFrame.fromMatrix(at + viewer * 1.7, way, viewer:Cross(way), viewer)
	Audio.play("ghost.claw")
	Strokes.claw(function() return place end, shine(stage), length, 0.06 * length, seconds, { hang = 0.2, edge = INK })
end

-- Backwards to its place. Its robe follows later.
local function home(stage)
	local scene, unit = stage.scene, stage.unit
	local slow = unit.actor.slow
	unit.actor:play("back")
	scene:cameraWide(0.9)
	Audio.play("ghost.cloth")
	task.wait(0.08 * slow)
	scene:move(unit, unit.home, 0.5 * slow, 0.5, STYLE.Cubic, DIRECTION.Out)
end

-- Both sides from behind the team, for what a guardian does to several of them: it hangs over the heroes before it.
local function overlook(stage, seconds)
	local center = stage.scene.CENTER
	local x = (stage.main.ground.X - center.X) * 0.7
	local side = x > 1 and -1 or 1
	stage.scene:pan("behind", { center + v3(x + 7 * side, 9.6, 36.5), center + v3(x, 5, 12), 46 }, { center + v3(x + 6 * side, 8.8, 35), center + v3(x, 4.6, 12), 46 }, seconds, STYLE.Quad)
end

---- Claw

local AFTER = 0.5 -- seconds from the blow of a guardian until the marks of its claw have got to those beside whom it hits

function Shade.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local size, slow = unit.actor.size, unit.actor.slow
	local more = size - 1
	scene:setActive(nil)
	local ground = Moves.victim(stage)
	local spot = CFrame.lookAlong(ground - Vector3.zAxis * REACH * size, Vector3.zAxis)
	local place = Moves.around(stage, unit.ground.X < ground.X and -1 or 1)

	-- It dives at them low over the ground, seen over their shoulder
	unit.actor:play("glide", true)
	if main.form then -- from before her gown, she is as wide as the picture
		scene:pan("behind", { ground + v3(4.8, 6, -1), ground + v3(0.4, 4.4, -20), 54 }, { ground + v3(4.2, 4.2, -1.6), ground + v3(0.4, 4, -9), 54 }, 0.5, STYLE.Sine)
	else
		scene:pan("behind", { place(3.4, 7, 10), place(0.4, 4.6 + 3 * more, -14), 50 }, { place(3.2, 3.4, 8), place(0.8, 3.9 + 3 * more, -4), 50 }, 0.5 * slow, STYLE.Sine)
	end
	Audio.play("ghost.rush")
	task.wait(0.1 * slow)
	Moves.echo(stage, 4, 0.07)
	scene:move(unit, spot * CFrame.new(0, 0, 8), 0.3 * slow, 0, STYLE.Sine, DIRECTION.In)

	-- Before them its claw goes up, and comes down on their chest. There it stops for a blink
	Moves.clash(stage, { v3(12.6 + 13 * more, 3.3, -1.4 - 3 * more), v3(0, 4.3 + 5.8 * more, -2.9 * size), 50 }, { v3(11.2 + 12 * more, 3, -0.2 - 3 * more), v3(0, 3.8 + 5.2 * more, -2 * size), 48 }, 1.1)
	unit.actor:play("basic", true)
	task.spawn(scene.move, scene, unit, spot, 0.2 * slow, 0, STYLE.Sine)
	Audio.play("ghost.raise")
	if #stage.targets > 1 then stage.reaches = function(target) return target == main and 0 or AFTER end end
	task.wait(0.24 * slow)
	task.delay(0.04, function() claw(stage, scene:chest(main), 218, 5.8 * (1 + 0.5 * more), 0.26) end) -- while they are still there
	Moves.blow(stage, 0.09, nil, "stagger")

	-- Then it tears through them, and the swing carries it back
	task.spawn(scene.move, scene, unit, spot * CFrame.new(0, 0, 3.6 * size), 0.26 * slow, 0, STYLE.Quad)
	if stage.reaches then
		task.wait(0.26)
		overlook(stage, 0.9)
		task.delay(0.1, claw, stage, main.ground + v3(0, 3.6, -1.6), 176, 19, 0.42)
	end
	task.wait(0.5)
	home(stage)
end

---- Hollow Rend

local SMALL, LARGE = 0.8, 1.7 -- the radius of the dark thing while the shade holds it, and when it has got hold of somebody
local FLY, GROW = 0.2, 0.24 -- seconds that it flies through the picture, and that it grows
local AWAY = v3(0, -500, 0) -- where nobody sees it

function Shade.skill(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local size, slow, color = unit.actor.size, unit.actor.slow, shine(stage)
	local more = size - 1
	scene:setActive(nil)

	-- Something dark comes out of its heart. It holds it before its belly, and the light of it falls on its mask from below
	local at, ground = unit.ground, Moves.victim(stage)
	unit.actor:play("gather", true)
	scene:pan("behind", { at + v3(4.6, 4.2, 13) * size, at + v3(0.2, 5.4, 0) * size, 54 }, { at + v3(2.9, 4.4, 10.4) * size, at + v3(0.1, 5.6, 0) * size, 52 }, 0.85 * slow, STYLE.Quad)
	scene:alone(unit)
	Audio.play("ghost.gather")
	task.wait(0.44 * slow)
	local actor, thrown, gone = unit.actor, nil, false
	local function held() return (actor:where("LeftHand") + actor:where("RightHand")) / 2 + v3(0, -0.3, 0.7) * size end
	local from = held()
	actor.dim = true
	Strokes.hole(function()
		if gone then return AWAY end
		if thrown then return from + v3(0, -4, 70) * (os.clock() - thrown) end
		from = held()
		return from
	end, color, SMALL * size, 0.8 * slow, 3.4 * size)
	task.wait(0.36 * slow)

	-- It throws it at them …
	actor:play("cast", true)
	task.wait(0.08 * slow)
	thrown, actor.dim = os.clock(), nil
	Audio.play("ghost.throw")
	task.wait(0.1)

	-- … and glides after it, one claw held out. The dark thing gets hold of them, grows and draws them in …
	gone = true
	local chest = scene:chest(main) - Vector3.zAxis * 1.1
	local began = os.clock()
	Moves.clash(stage, { v3(13.8 + 13 * more, 3.2, -2.4 - 3 * more), v3(0, 4.3 + 5.4 * more, -3.6 * size), 52 }, { v3(12.2 + 12 * more, 3, -0.8 - 3 * more), v3(0, 3.9 + 4.8 * more, -2.8 * size), 50 }, 1.2)
	local grow = GROW * slow
	Strokes.hole(function()
		return chest - Vector3.zAxis * 10 * size * math.max(0, 1 - (os.clock() - began) / FLY)
	end, color, function()
		return SMALL * size + (LARGE - SMALL) * size ^ 0.5 * math.clamp((os.clock() - began - FLY) / grow, 0, 1) ^ 2
	end, FLY + grow + 0.06, 2.6)
	scene:put(unit, CFrame.lookAlong(ground - Vector3.zAxis * 15 * size, Vector3.zAxis))
	actor:play("skill", true)
	task.spawn(scene.move, scene, unit, CFrame.lookAlong(ground - Vector3.zAxis * 7.4 * size, Vector3.zAxis), FLY + 0.12, 0, STYLE.Quad)
	task.wait(FLY)
	Moves.tap(stage)
	Audio.play("ghost.grasp")
	if not main.form then
		main.actor:play("drawn", true)
		task.spawn(scene.move, scene, main, main.home * CFrame.new(0, 0, -1), grow, 0, STYLE.Quad, DIRECTION.In)
	end

	-- … until the claw closes
	task.wait(grow)
	Audio.play("ghost.close")
	Effects.shockwave(ground + up * 0.2, color, 18 * size, 0.5)
	Strokes.wave(ground, "Void", color, 4 * size, { tall = 0.8 * size, seconds = 0.36 })
	Effects.dustRing(ground, 5 * size, 0.4 * size, 8)
	Effects.burst(chest, "shard", color, 14, 0.9, -1)
	FilmKit.shake(0.9 * size)
	if #stage.targets > 1 then stage.reaches = function(target) return target == main and 0 or AFTER end end
	Moves.blow(stage, 0.1, nil, "stagger")
	if not main.form then task.spawn(scene.move, scene, main, main.home, 0.2) end
	if stage.reaches then -- what is left of it runs over the ground to the others
		task.wait(0.22)
		overlook(stage, 0.9)
		task.wait(0.06)
		Audio.play("ghost.end")
		Strokes.wave(main.ground, "Void", color, 11, { tall = 2.4, seconds = 0.5 })
		Effects.dustRing(main.ground, 9, 0.8, 12)
		FilmKit.shake(0.9)
	end
	task.wait(0.5)
	home(stage)
end

local rgb = Color3.fromRGB
Shade.doubles = { rgb(196, 178, 252), rgb(160, 132, 238), rgb(122, 84, 204), rgb(82, 36, 158) } -- behind it when it dives

return Shade
