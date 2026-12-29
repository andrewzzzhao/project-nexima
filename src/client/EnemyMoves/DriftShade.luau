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

-- The marks of a claw, right before the target. tilt: where they go to in the picture, in degrees: 0 to the right, 90 up
local function claw(stage, tilt, length)
	local chest = stage.scene:chest(stage.main)
	local viewer = (workspace.CurrentCamera.CFrame.Position - chest).Unit
	local way = CFrame.fromAxisAngle(viewer, math.rad(tilt)) * -viewer:Cross(up).Unit
	local place = CFrame.fromMatrix(chest + viewer * 1.7, way, viewer:Cross(way), viewer)
	Audio.play("slash", 1.15 + math.random() * 0.2, 0.7)
	Strokes.claw(function() return place end, stage.color, length, 0.34, 0.26, { hang = 0.2, edge = INK })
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

---- Claw

function Shade.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	scene:setActive(nil)
	local ground = Moves.victim(stage)
	local spot = CFrame.lookAlong(ground - Vector3.zAxis * REACH, Vector3.zAxis)
	local place = Moves.around(stage, unit.ground.X < ground.X and -1 or 1)

	-- It dives at them low over the ground, seen over their shoulder
	unit.actor:play("glide", true)
	if main.form then -- from before her gown, she is as wide as the picture
		scene:pan("behind", { ground + v3(4.8, 6, -1), ground + v3(0.4, 4.4, -20), 54 }, { ground + v3(4.2, 4.2, -1.6), ground + v3(0.4, 4, -9), 54 }, 0.5, STYLE.Sine)
	else
		scene:pan("behind", { place(3.4, 7, 10), place(0.4, 4.6, -14), 50 }, { place(3.2, 3.4, 8), place(0.8, 3.9, -4), 50 }, 0.5, STYLE.Sine)
	end
	Audio.play("whoosh", 0.65)
	task.wait(0.1)
	Moves.echo(stage, 4, 0.07)
	scene:move(unit, spot * CFrame.new(0, 0, 8), 0.3, 0, STYLE.Sine, DIRECTION.In)

	-- Before them its claw goes up, and comes down on their chest. There it stops for a blink
	Moves.clash(stage, { v3(12.6, 3.3, -1.4), v3(0, 4.3, -2.9), 50 }, { v3(11.2, 3, -0.2), v3(0, 3.8, -2), 48 }, 1.1)
	unit.actor:play("basic", true)
	task.spawn(scene.move, scene, unit, spot, 0.2, 0, STYLE.Sine)
	Audio.play("lunge", 1.2)
	task.wait(0.24)
	task.delay(0.04, claw, stage, 218, 5.8) -- while they are still there
	Moves.blow(stage, 0.09, nil, "stagger")

	-- Then it tears through them, and the swing carries it back
	task.spawn(scene.move, scene, unit, spot * CFrame.new(0, 0, 3.6), 0.26, 0, STYLE.Quad)
	task.wait(0.5)
	home(stage)
end

---- Hollow Rend

local SMALL, LARGE = 0.8, 1.7 -- the radius of the dark thing while the shade holds it, and when it has got hold of somebody
local FLY, GROW = 0.2, 0.24 -- seconds that it flies through the picture, and that it grows
local AWAY = v3(0, -500, 0) -- where nobody sees it

function Shade.skill(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	scene:setActive(nil)

	-- Something dark comes out of its heart. It holds it before its belly, and the light of it falls on its mask from below
	local at, ground = unit.ground, Moves.victim(stage)
	unit.actor:play("gather", true)
	scene:pan("behind", { at + v3(4.6, 4.2, 13), at + v3(0.2, 5.4, 0), 54 }, { at + v3(2.9, 4.4, 10.4), at + v3(0.1, 5.6, 0), 52 }, 0.85, STYLE.Quad)
	scene:alone(unit)
	Audio.play("chimes", 0.5, 0.7)
	task.wait(0.44)
	local actor, thrown, gone = unit.actor, nil, false
	local function held() return (actor:where("LeftHand") + actor:where("RightHand")) / 2 + v3(0, -0.3, 0.7) end
	local from = held()
	Strokes.hole(function()
		if gone then return AWAY end
		if thrown then return from + v3(0, -4, 70) * (os.clock() - thrown) end
		from = held()
		return from
	end, stage.color, SMALL, 0.8, 3.4)
	task.wait(0.36)

	-- It throws it at them …
	actor:play("cast", true)
	task.wait(0.08)
	thrown = os.clock()
	Audio.play("whoosh", 0.55)
	task.wait(0.1)

	-- … and glides after it, one claw held out. The dark thing gets hold of them, grows and draws them in …
	gone = true
	local chest = scene:chest(main) - Vector3.zAxis * 1.1
	local began = os.clock()
	Moves.clash(stage, { v3(13.8, 3.2, -2.4), v3(0, 4.3, -3.6), 52 }, { v3(12.2, 3, -0.8), v3(0, 3.9, -2.8), 50 }, 1.2)
	Strokes.hole(function()
		return chest - Vector3.zAxis * 10 * math.max(0, 1 - (os.clock() - began) / FLY)
	end, stage.color, function()
		return SMALL + (LARGE - SMALL) * math.clamp((os.clock() - began - FLY) / GROW, 0, 1) ^ 2
	end, FLY + GROW + 0.06, 2.6)
	scene:put(unit, CFrame.lookAlong(ground - Vector3.zAxis * 15, Vector3.zAxis))
	actor:play("skill", true, true)
	task.spawn(scene.move, scene, unit, CFrame.lookAlong(ground - Vector3.zAxis * 7.4, Vector3.zAxis), FLY + 0.12, 0, STYLE.Quad)
	task.wait(FLY)
	Moves.tap(stage)
	Audio.play("chimes", 0.35, 0.6)
	if not main.form then
		main.actor:play("drawn", true)
		task.spawn(scene.move, scene, main, main.home * CFrame.new(0, 0, -1), GROW, 0, STYLE.Quad, DIRECTION.In)
	end

	-- … until the claw closes
	task.wait(GROW)
	Audio.play("boom", 1.3, 0.8)
	Effects.shockwave(ground + up * 0.2, stage.color, 18, 0.5)
	Strokes.wave(ground, "Void", stage.color, 4, { tall = 0.8, seconds = 0.36 })
	Effects.dustRing(ground, 5, 0.4, 8)
	Effects.burst(chest, "shard", stage.color, 14, 0.9, -1)
	FilmKit.shake(0.9)
	Moves.blow(stage, 0.1, nil, "stagger")
	if not main.form then task.spawn(scene.move, scene, main, main.home, 0.2) end
	task.wait(0.5)
	home(stage)
end

return Shade
