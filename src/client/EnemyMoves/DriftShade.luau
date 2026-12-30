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
local NIGHT, ABYSS = Color3.fromRGB(10, 4, 28), Color3.fromRGB(3, 0, 12) -- what is behind the air that it tears open, and behind that
local BREAST, FLIES = 17, 4.6 -- how high up it strikes a giant, and how far below that it hovers then

-- The marks of a claw, right before a place. tilt: where they go to in the picture, in degrees: 0 to the right, 90 up
local function claw(stage, at, tilt, length, bend)
	local viewer = (workspace.CurrentCamera.CFrame.Position - at).Unit
	local way = CFrame.fromAxisAngle(viewer, math.rad(tilt)) * -viewer:Cross(up).Unit
	local place = CFrame.fromMatrix(at + viewer * 1.7, way, viewer:Cross(way), viewer)
	Audio.play("ghost.claw")
	Strokes.claw(function() return place end, stage.color, length, 0.03 * length, 0.17, { hang = 0.25, shoots = 0.06, bend = bend, edge = INK })
end

-- One of its claws scratches over the floor: the grooves glow for a moment, and sparks fly out of them. hand: "Right" or "Left"
local function scratch(stage, hand, seconds)
	local actor, ends, last = stage.unit.actor, os.clock() + seconds, nil
	while os.clock() < ends do
		local tip = actor:where(hand .. "FingersB") * v3(1, 0, 1) + up * (stage.main.ground.Y + 0.05)
		local way = last and tip - last or v3()
		if way.Magnitude > 0.3 then
			for n = -1, 1 do
				local groove = Effects.makePart(CFrame.lookAlong(last + way / 2, way) * CFrame.new(0.27 * n * actor.size, 0, 0), v3(0.1 * actor.size, 0.05, way.Magnitude + 0.06), 0.6)
				groove.Transparency, groove.Material, groove.Color = 0, Enum.Material.Neon, stage.color
				Effects.tween(groove, 0.36, { Size = groove.Size * v3(0.05, 1, 1) }, nil, nil, 0.2)
			end
			Effects.burst(tip, "sparkle", stage.color, 5, 0.5)
		end
		if not last or way.Magnitude > 0.3 then last = tip end
		task.wait()
	end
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

-- From which side one sees it as its turn begins: 1 (right) or -1. Two of them never look the same.
local function sideOf(scene, unit) return unit.home.X > scene.CENTER.X and -1 or 1 end

-- It has three claws, and one never sees the same one twice in a row: from above, from below while it scratches over the floor behind it,
-- and both hands at once after a turn around itself. Which one comes shows in how its turn begins. act: the blow, near: it is done
-- with the hand that is before its body, because one has to see what it does with it, tilt: the way of its marks through the picture,
-- in degrees, bend: how much they are curved (see Strokes.slit).
local CLAWS = {
	{ ready = "stalk", act = "basic", tilt = 218, bend = -0.17 },
	{ ready = "peek", act = "rake", near = true, tilt = 138, bend = 0.17 },
	{ ready = "whet", act = "cleave", tilt = 258, bend = -0.1 },
}
local turn = 0

-- Its turn begins right before the lens.
function Shade.ready(scene, unit)
	local side = sideOf(scene, unit)
	turn = turn % #CLAWS + 1
	local act = CLAWS[turn].ready
	EnemyKit.present(scene, unit, side > 0 and act or act .. "Left", { v3(3.2 * side, 4.3, 11), v3(0.1 * side, 5.1, 0), 46 }, { v3(2.4 * side, 4.4, 9.4), v3(0, 5, 0), 44 }, 0.66)
end

---- Claw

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
	EnemyKit.open(stage, Shade.ready)
	local kind = CLAWS[turn]

	-- It bursts at the lens, until there is nothing but its mask
	unit.actor:play("glide", true)
	Audio.play("ghost.rush")
	task.wait(0.06 * slow)
	scene:move(unit, unit.home * CFrame.new(-1.6 * sideOf(scene, unit) * size, 0.4, -7.4 * size), 0.13 * slow, 0, STYLE.Quad, DIRECTION.In)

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
		scene:pan("behind", { place(3.7, 5.8, 4.9), place(0.2, 4.6, -9), 46 }, { place(3.2, 5.1, 3.9), place(0.3, 4.3, -7), 50 }, 0.44 * slow, STYLE.Sine)
		task.delay(0.16 * slow, EnemyKit.guard, { main })
	end
	scene:alone(main)
	dart(stage, spot * v3(0, 0, (giant and 5.4 or 2.6) * size), way, giant and 0 or 0.2)

	-- Its claw hangs in the air for a blink, and then it stops in their chest. If that is over its head it is the one behind it, or one
	-- wouldn't see its mask
	local side = 1
	if giant then
		scene:pan("side", { ground + v3(17.6, 2.6, -14), ground + v3(0, 5, -1.2), 52 }, { ground + v3(16.2, 3, -12.2), ground + v3(0, 5.2, -0.6), 50 }, 1.2, STYLE.Quint) -- so far before her that her sleeve isn't before her face
		scene:alone(main)
	else
		side = scene:cameraClash(main, { v3(10.8, 3.2, -2.4), v3(0, 4.6, -2.8), 56 }, { v3(9.8, 3, -1.6), v3(0, 4.4, -2.1), 54 }, 1.2, STYLE.Quint, other)
		spot = EnemyKit.before(ground, REACH * size, 30, side)
		scene:put(unit, spot * CFrame.new(0, 0, 2.6 * size))
	end
	EnemyKit.eye(main, spot.Position + up * 6)
	local right = (side > 0) ~= (kind.near == true)
	unit.actor:play(right and kind.act or kind.act .. "Left", true, true)
	if kind.near and not giant then task.delay(0.2 * slow, scratch, stage, right and "Right" or "Left", 0.24 * slow) end
	task.spawn(scene.move, scene, unit, spot, 0.3 * slow, 0, STYLE.Quad)
	Audio.play("ghost.raise")
	task.wait(0.5 * slow)
	task.delay(0.04, function() claw(stage, scene:chest(main), side > 0 and kind.tilt or 180 - kind.tilt, giant and 10 or 7, kind.bend * side) end) -- while they are still there
	EnemyKit.eye(main, nil)
	Moves.blow(stage, 0.09, nil, EnemyKit.struck(main, "stagger"))

	-- Then it tears through them, and the swing carries it away
	task.spawn(scene.move, scene, unit, spot * CFrame.new(0, 0, 4.4 * size), 0.42 * slow, 0.3, STYLE.Quad)
	Audio.play("ghost.cloth", 1.1)
	task.wait(EnemyKit.CUTS)
	EnemyKit.answer(stage, side)
	task.spawn(home, stage)
	task.wait(0.24)
	scene:cameraBack()
end

---- Hollow Rend

local HELD, TORN = 3.4, 9.4 -- how long the tear is between its claws, and before somebody, in studs
local BEFORE = 4.4 -- studs from them to it
local PULLS = 0.86 -- seconds that it pulls them

-- What lies on the floor around somebody flies into the tear, and so does the light. size: how large all of that is
local CHIP = Color3.fromRGB(196, 182, 230)
local function draw(stage, tear, size, seconds)
	local ends = os.clock() + seconds
	local i = 0
	while os.clock() < ends do
		i += 1
		local angle, far = i * 2.4, (3.5 + 2.6 * (i * 0.618 % 1)) * size
		local from = tear + v3(math.sin(angle) * far * 0.8, 0, math.cos(angle) * far)
		local floor = v3(from.X, stage.main.ground.Y + 0.2, from.Z)
		Strokes.toss("Boulder", "Cracked", nil, (0.26 + 0.34 * (i * 0.37 % 1)) * size, floor, tear + up * (i % 5 - 2.4) * size, 0.36, { arc = 0.9 - 0.5 * (i % 3), spin = 2, shrink = 0.8, since = 0.7 })
		if i % 3 == 0 then Effects.burst(floor, "puff", CHIP, 1, 0.6) end
		local born, out = os.clock(), (from + up * (i % 5 - 1.4) * size - tear)
		Strokes.slit(function() return Strokes.along(tear + out * (1 - math.min(1, (os.clock() - born) / 0.22)), -out.Unit) end, stage.color, 3.2 * size, 0.17 * size, 0.24, { hang = 0.6 })
		task.wait(0.028)
	end
end

function Shade.skill(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local size, slow, color, giant = unit.actor.size, unit.actor.slow, stage.color, main.form ~= nil
	local actor, vast = unit.actor, giant and 1.4 * size or size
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
	local tear, side = (giant and scene:chest(main) or main.ground + up * 0.44 * TORN) - Vector3.zAxis * BEFORE * vast, 1
	if giant then
		scene:pan("side", { ground + v3(19, 2.6, -13.4), ground + v3(0, 5, -3.8), 54 }, { ground + v3(17.4, 3, -11.8), ground + v3(0, 5.2, -3), 52 }, 1.4, STYLE.Quint)
		scene:alone(main)
	else
		side = scene:cameraClash(main, { v3(13, 3.3, -3.4), v3(0, 4.2, -4.4), 55 }, { v3(11.6, 3, -2.4), v3(0, 3.8, -3.5), 54 }, 1.6, STYLE.Quint)
	end
	EnemyKit.guard({ main })
	EnemyKit.eye(main, tear)
	local opens = os.clock() + 0.16
	scene:put(unit, CFrame.lookAlong(ground - Vector3.zAxis * 15 * size, Vector3.zAxis))
	actor:play(side > 0 and "skill" or "skillLeft", true, true)
	task.spawn(scene.move, scene, unit, CFrame.lookAlong(ground - Vector3.zAxis * (BEFORE * vast + 5.7 * size), Vector3.zAxis), 0.3, 0, STYLE.Quad)
	local shut -- when it closes
	for _, layer in { { INK, ABYSS, 1.3, 1.16 }, { color, NIGHT, 0, 1 } } do -- there is another one behind it, darker and larger: how far, and how large
		Strokes.rift(function()
			local far = math.max(0, 1 - (os.clock() - opens + 0.16) / 0.16) -- it comes flying as a thin line
			return tear - Vector3.zAxis * 9 * size * far + (tear - workspace.CurrentCamera.CFrame.Position).Unit * layer[3]
		end, layer[1], layer[2], function()
			local open = math.clamp((os.clock() - opens) / 0.2, 0, 1)
			return (HELD + (TORN - HELD) * open) * vast * layer[4] * (shut and math.max(0.1, 1 - (os.clock() - shut) / 0.1) or 1)
		end, function()
			if shut then return 0.06 * size end
			return (0.1 + 2.5 * math.clamp((os.clock() - opens) / PULLS, 0, 1) ^ 0.6) * vast * layer[4] ^ 2
		end, 0.16 + PULLS + 0.12, 12)
	end
	task.wait(0.16)
	Audio.play("ghost.grasp")
	Audio.play("ghost.claw", 0.5)
	task.spawn(draw, stage, tear, vast, PULLS - 0.08)
	FilmKit.shake(0.4)
	if not giant then
		main.actor:play(EnemyKit.dragged(main, 2.1), true)
		task.spawn(EnemyKit.skid, main, PULLS - 0.1)
		Drape.gust(main.actor.model, v3(0, 5, -80), PULLS + 0.1)
	end

	-- … until its claws clap together, and the tear with them
	task.wait(PULLS)
	shut = os.clock()
	task.wait(0.05)
	Audio.play("ghost.close")
	Effects.burst(tear, "shard", color, 18, 1 * size, -1)
	Effects.burst(tear, "sparkle", color, 16, 0.9 * size)
	Strokes.slit(function() return Strokes.along(tear, v3(0, 1, 0.24)) end, color, TORN * vast, 0.5 * vast, 0.22, { hang = 0.2, edge = INK, grow = 0.4 }) -- gone before the next cut
	if not giant then
		Effects.shockwave(main.ground + up * 0.2, color, 18 * size, 0.5)
		Effects.dustRing(main.ground, 5 * size, 0.4 * size, 8)
	end
	FilmKit.shake(0.9 * size)
	EnemyKit.eye(main, nil)
	Moves.blow(stage, 0.1, nil, EnemyKit.struck(main, "stagger"))
	task.wait(EnemyKit.CUTS)
	EnemyKit.answer(stage, side)
	task.spawn(home, stage)
	task.wait(0.24)
	scene:cameraBack()
end

local rgb = Color3.fromRGB
Shade.doubles = { rgb(112, 72, 200), rgb(94, 54, 176), rgb(76, 38, 150), rgb(58, 24, 122) } -- behind it when it darts, dark like its robe

return Shade
