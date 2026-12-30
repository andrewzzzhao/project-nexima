-- How the Drift Shade fights: quick, crooked and without a sound, and from very near.
local Audio = require(script.Parent.Parent.Audio)
local Drape = require(script.Parent.Parent.Drape)
local Effects = require(script.Parent.Parent.Effects)
local EnemyKit = require(script.Parent.Parent.EnemyKit)
local FilmKit = require(script.Parent.Parent.FilmKit)
local Moves = require(script.Parent.Parent.Moves)
local Strokes = require(script.Parent.Parent.Strokes)

local Shade = {}

local up, v3 = Vector3.yAxis, Vector3.new
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local REACH = 4.7 -- studs between it and somebody whose chest its claw gets to
local INK = Color3.fromRGB(34, 12, 78) -- the dark edges of what its claws leave
local NIGHT = Color3.fromRGB(10, 4, 28) -- what is behind the air that it tears open
local BREAST, FLIES = 17, 4.6 -- how high up it strikes a giant, and how far below that it hovers then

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

-- Backwards to its place, its arms before its face, while the picture stays with whoever it has hit. Its robe follows later.
local function home(stage)
	local scene, unit = stage.scene, stage.unit
	local slow = unit.actor.slow
	unit.actor:play("back")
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

-- From which side one sees it as its turn begins: 1 (right) or -1. Two of them never look the same.
local function sideOf(scene, unit) return unit.home.X > scene.CENTER.X and -1 or 1 end

-- Its turn begins right before the lens, with a claw over its mask.
function Shade.ready(scene, unit)
	local side = sideOf(scene, unit)
	EnemyKit.present(scene, unit, side > 0 and "stalk" or "stalkLeft", { v3(3.2 * side, 4.3, 11), v3(0.1 * side, 5.1, 0), 46 }, { v3(2.4 * side, 4.4, 9.4), v3(0, 5, 0), 44 }, 0.36)
end

---- Claw

local AFTER = 0.5 -- seconds from the blow of a guardian until the marks of its claw have got to those beside whom it hits
local times = 0 -- how many claws there have been: every other one comes with the other hand, and is seen from the other side
local CORNERS, LEG = { { 0.34, 5, 0.8 }, { 0.68, -4, 0.3 }, { 1, 0, 0 } }, 0.125 -- its way to somebody: shares of it, how many studs beside it and above the ground, and the seconds from one corner to the next

-- Never straight: it darts from one corner to the next one, leans into each, and leaves itself standing there. goal: where it
-- ends, side: on which side the first corner is, 1 (right) or -1, stays: how many seconds the last double outlasts its way
local function dart(stage, goal, side, stays)
	local scene, unit = stage.scene, stage.unit
	local size, leg = unit.actor.size, LEG * unit.actor.slow
	local from, places = unit.spot.Position, { [0] = unit.spot.Position }
	for i, corner in CORNERS do places[i] = from:Lerp(goal, corner[1]) + v3(corner[2] * side, corner[3], 0) * size end
	local began, at = os.clock(), 0
	local function double() Effects.afterimage(unit.actor.model, stage.color, (#CORNERS - at) * leg + (at == #CORNERS - 1 and stays or 0)) end
	double()
	scene:ride(unit, function()
		local time = (os.clock() - began) / leg
		if time >= #CORNERS then return nil end
		local i = math.floor(time)
		local share = time - i
		if i > at then
			at = i
			double()
			Audio.play("ghost.rush", 1.1 + 0.1 * i, 0.6)
		end
		local way = places[i + 1] - places[i]
		local place = places[i] + way * (share + 0.25 * share * (1 - share)) -- quicker at first
		local facing = CFrame.lookAlong(place, way.Unit):Lerp(CFrame.lookAlong(place, Vector3.zAxis), 0.72) -- its mask is always turned to them
		return facing * CFrame.Angles(0, 0, math.rad(-20) * math.sign(way.X) * -math.sin(math.pi * share))
	end)
	scene:put(unit, CFrame.lookAlong(goal, Vector3.zAxis))
end

function Shade.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local size, slow, giant = unit.actor.size, unit.actor.slow, main.form ~= nil
	local more = size - 1
	EnemyKit.open(stage, Shade.ready)

	-- It bursts out of the picture, past the lens
	unit.actor:play("glide", true)
	Audio.play("ghost.rush")
	task.wait(0.06 * slow)
	scene:move(unit, unit.home * CFrame.new(-2.4 * sideOf(scene, unit) * size, 1, -11 * size), 0.13 * slow, 0, STYLE.Quad, DIRECTION.In)

	-- Whoever it goes for sees it come, from one side to the other. Up to the breast of a giant one looks after it. The first
	-- corner is on the side from which one sees its claw, or its double would stand right before the lens there
	times += 1
	local other = times % 2 == 0
	local floor, way = EnemyKit.mark(stage, BREAST), scene:clashSide(main, other)
	local ground = giant and floor + up * (BREAST - FLIES) or floor -- it hovers before her
	local spot = CFrame.lookAlong(ground - Vector3.zAxis * REACH * size, Vector3.zAxis)
	if giant then
		scene:put(unit, unit.home.Rotation + floor + v3(-10 * way, 0.5, -21))
		scene:pan("front", { floor + v3(9 * way, 6.6, -34), floor + v3(-0.6 * way, 10.6, 0), 52 }, { floor + v3(8 * way, 6.2, -31), floor + v3(0, 12.4, 0), 50 }, 0.42, STYLE.Quad)
	else
		scene:put(unit, spot * CFrame.new(0, 0, 11 * size))
		local place = Moves.around(stage, -way)
		scene:pan("behind", { place(3.7, 5.8, 4.9), place(0.2, 4.6 + 3 * more, -9), 46 }, { place(3.2, 5.1, 3.9), place(0.3, 4.3 + 3 * more, -7), 50 }, 0.44 * slow, STYLE.Sine)
		task.delay(0.16 * slow, EnemyKit.guard, { main })
	end
	scene:alone(main)
	dart(stage, spot * v3(0, 0, (giant and 5.4 or 2.6) * size), way, giant and 0 or 0.2)

	-- Its claw hangs in the air beside its head for a blink, and comes down on their chest. There it stops. It is always the claw
	-- behind its head, or one wouldn't see its mask
	local side = 1
	if giant then
		scene:pan("side", { ground + v3(17.6, 2.6, -14), ground + v3(0, 5, -1.2), 52 }, { ground + v3(16.2, 3, -12.2), ground + v3(0, 5.2, -0.6), 50 }, 1.2, STYLE.Quint) -- so far before her that her sleeve isn't before her face
		scene:alone(main)
	else
		side = scene:cameraClash(main, { v3(11.8 + 13 * more, 3.3, -1.7 - 3 * more), v3(0, 4.7 + 5.2 * more, -2.8 * size), 53 }, { v3(10.8 + 12 * more, 3.1, -0.6 - 3 * more), v3(0, 4.5 + 4.4 * more, -2.1 * size), 52 }, 1.2, STYLE.Quint, other)
	end
	unit.actor:play(side > 0 and "basic" or "basicLeft", true, true)
	task.spawn(scene.move, scene, unit, spot, 0.26 * slow, 0, STYLE.Quad)
	Audio.play("ghost.raise")
	if #stage.targets > 1 then stage.reaches = function(target) return target == main and 0 or AFTER end end
	task.wait(0.32 * slow)
	task.delay(0.04, function() claw(stage, scene:chest(main), side > 0 and 218 or 322, (giant and 9.5 or 5.8) * (1 + 0.5 * more), 0.28) end) -- while they are still there
	Moves.blow(stage, 0.09, nil, EnemyKit.struck(main, "stagger"))

	-- Then it tears through them, and the swing carries it away
	task.spawn(scene.move, scene, unit, spot * CFrame.new(0, 0, 4.4 * size), 0.42 * slow, 0.3, STYLE.Quad)
	Audio.play("ghost.cloth", 1.1)
	if stage.reaches then
		task.wait(0.26)
		overlook(stage, 0.9)
		task.delay(0.1, claw, stage, main.ground + v3(0, 3.6, -1.6), 176, 19, 0.42)
	end
	task.wait(0.5)
	task.spawn(home, stage)
	task.wait(0.24)
	scene:cameraBack()
end

---- Hollow Rend

local HELD, TORN = 3.4, 6.6 -- how long the tear is between its claws, and before somebody, in studs
local BEFORE = 3.7 -- studs from them to it
local PULLS = 0.66 -- seconds that it pulls them

-- What lies on the floor around somebody flies into the tear, and so does the light. size: how large all of that is
local function draw(stage, tear, size, seconds)
	local ends = os.clock() + seconds
	local i = 0
	while os.clock() < ends do
		i += 1
		local angle, far = i * 2.4, (3.5 + 2.6 * (i * 0.618 % 1)) * size
		local from = tear + v3(math.sin(angle) * far * 0.8, 0, math.cos(angle) * far)
		local floor = v3(from.X, stage.main.ground.Y + 0.2, from.Z)
		if i % 2 == 0 then Strokes.toss("Boulder", "Cracked", nil, 0.13 + 0.1 * (i * 0.37 % 1), floor, tear, 0.3, { arc = -0.6, spin = 2, shrink = 0.8, since = 0.6 }) end
		if i % 3 == 0 then Effects.burst(floor, "puff", Color3.fromRGB(196, 182, 230), 1, 0.5) end
		local born, out = os.clock(), (from + up * (i % 5 - 1.4) * size - tear)
		Strokes.slit(function() return Strokes.along(tear + out * (1 - math.min(1, (os.clock() - born) / 0.22)), -out.Unit) end, shine(stage), 3.2 * size, 0.17 * size, 0.24, { hang = 0.6 })
		task.wait(0.028)
	end
end

function Shade.skill(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local size, slow, color, giant = unit.actor.size, unit.actor.slow, shine(stage), main.form ~= nil
	local more, actor, vast = size - 1, unit.actor, giant and 1.5 * size or size
	EnemyKit.open(stage, Shade.ready)

	-- It takes the air before its heart between its claws and tears it open. The light of that falls on its mask from below
	local at = unit.home.Position
	actor:play("gather", true)
	scene:look("behind", at + v3(2.9 * sideOf(scene, unit), 4.4, 10.8) * size, at + v3(0, 5.5, 0) * size, 52, 0.7 * slow, STYLE.Quad, DIRECTION.InOut)
	Audio.play("ghost.gather")
	local began, thrown = os.clock(), nil
	local function held() return (actor:where("LeftHand") + actor:where("RightHand")) / 2 + v3(0, 0.1, 0.8) * size end
	local function grown() return math.clamp((os.clock() - began - 0.26 * slow) / (0.4 * slow), 0, 1) end
	Strokes.rift(function()
		if thrown then return held() + v3(-1, 0.4, 60) * (os.clock() - thrown) end
		return held()
	end, color, NIGHT, function() return HELD * size * grown() ^ 0.5 end, function() return thrown and 0.12 * size or 0.8 * size * grown() ^ 2 end, 0.86 * slow, 14)
	task.delay(0.3 * slow, Audio.play, "ghost.claw", 0.6, 0.8)
	task.wait(0.68 * slow)

	-- It flings it at them …
	actor:play("cast", true)
	task.wait(0.09 * slow)
	thrown = os.clock()
	Audio.play("ghost.throw")
	task.wait(0.09)

	-- … and it opens right before them, wider and wider. Whatever isn't fast flies into it, and they are dragged over the ground …
	local ground = EnemyKit.mark(stage, BREAST)
	if giant then ground += up * (BREAST - FLIES) end
	local tear = scene:chest(main) - Vector3.zAxis * BEFORE * vast
	if giant then
		scene:pan("side", { ground + v3(19, 2.6, -13.4), ground + v3(0, 5, -3.8), 54 }, { ground + v3(17.4, 3, -11.8), ground + v3(0, 5.2, -3), 52 }, 1.4, STYLE.Quint)
		scene:alone(main)
	else
		scene:cameraClash(main, { v3(13.2 + 13 * more, 3.3, -3.6 - 3 * more), v3(0, 4.2 + 5.4 * more, -4.4 * size), 53 }, { v3(11.6 + 12 * more, 3.1, -2.4 - 3 * more), v3(0, 3.8 + 4.8 * more, -3.5 * size), 51 }, 1.4, STYLE.Quint)
	end
	EnemyKit.guard({ main })
	local opens = os.clock() + 0.16
	scene:put(unit, CFrame.lookAlong(ground - Vector3.zAxis * 15 * size, Vector3.zAxis))
	actor:play("skill", true, true)
	task.spawn(scene.move, scene, unit, CFrame.lookAlong(ground - Vector3.zAxis * (BEFORE * vast + 5.7 * size), Vector3.zAxis), 0.3, 0, STYLE.Quad)
	local shut -- when it closes
	Strokes.rift(function()
		local far = math.max(0, 1 - (os.clock() - opens + 0.16) / 0.16) -- it comes flying as a thin line
		return tear - Vector3.zAxis * 9 * size * far
	end, color, NIGHT, function()
		local open = math.clamp((os.clock() - opens) / 0.2, 0, 1)
		return (HELD + (TORN - HELD) * open) * vast * (shut and math.max(0.1, 1 - (os.clock() - shut) / 0.1) or 1)
	end, function()
		if shut then return 0.06 * size end
		return (0.1 + 1.35 * math.clamp((os.clock() - opens) / PULLS, 0, 1) ^ 0.6) * vast
	end, 0.16 + PULLS + 0.12, 12)
	task.wait(0.16)
	Audio.play("ghost.grasp")
	Audio.play("ghost.claw", 0.5)
	task.spawn(draw, stage, tear, vast, PULLS - 0.08)
	FilmKit.shake(0.4)
	if not giant then
		main.actor:play(EnemyKit.dragged(main, 2.1), true)
		task.spawn(EnemyKit.skid, main, PULLS - 0.1)
		Drape.gust(main.actor.model, v3(0, 2, -34), PULLS)
	end

	-- … until its claws clap together, and the tear with them
	task.wait(PULLS)
	shut = os.clock()
	task.wait(0.05)
	Audio.play("ghost.close")
	Effects.burst(tear, "shard", color, 18, 1 * size, -1)
	Effects.burst(tear, "sparkle", color, 16, 0.9 * size)
	Strokes.slit(function() return Strokes.along(tear, v3(0, 1, 0.24)) end, color, 11 * vast, 0.5 * vast, 0.3, { hang = 0.25, edge = INK, grow = 0.4 })
	if not giant then
		Effects.shockwave(main.ground + up * 0.2, color, 18 * size, 0.5)
		Effects.dustRing(main.ground, 5 * size, 0.4 * size, 8)
	end
	FilmKit.shake(0.9 * size)
	if #stage.targets > 1 then stage.reaches = function(target) return target == main and 0 or AFTER end end
	Moves.blow(stage, 0.1, nil, EnemyKit.struck(main, "stagger"))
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
	task.spawn(home, stage)
	task.wait(0.24)
	scene:cameraBack()
end

local rgb = Color3.fromRGB
Shade.doubles = { rgb(112, 72, 200), rgb(94, 54, 176), rgb(76, 38, 150), rgb(58, 24, 122) } -- behind it when it darts, dark like its robe

return Shade
