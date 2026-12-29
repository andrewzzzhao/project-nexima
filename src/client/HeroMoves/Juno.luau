-- How Juno fights: faster than the storm, with a spear that still crackles from the last one.
local Audio = require(script.Parent.Parent.Audio)
local CameraRig = require(script.Parent.Parent.CameraRig)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local ImpactFrames = require(script.Parent.Parent.ImpactFrames)
local Moves = require(script.Parent.Parent.Moves)
local Strokes = require(script.Parent.Parent.Strokes)

local Juno = {}

local up, v3 = Vector3.yAxis, Vector3.new
local WHITE = Color3.new(1, 1, 1)
local STYLE = Enum.EasingStyle

-- The point of her spear, looking along it.
local function point(unit)
	local weapon = unit.actor.model.Weapon
	local tip = weapon.Tip.WorldPosition
	return CFrame.lookAlong(tip, tip - weapon.Base.WorldPosition)
end

-- She is faster than the eye: it still sees her where she has just been. back: how far that is, for when she is still there.
local function echo(actor, color, seconds, back) Effects.afterimage(actor.model, color, seconds, nil, back, 0.2) end

---- Spark Thrust

function Juno.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local function look(from, at, fov, seconds, style) scene:look("side", main.ground + from, main.ground + at, fov, seconds, style) end
	stage.encore = true
	local behind = (unit.spot.Position - main.ground).Unit * 1.7
	for i = 1, 5 do task.delay(i * 0.05, echo, unit.actor, stage.deep, 0.14 + i * 0.02, behind) end
	Moves.approach(stage, "basic", 6.4, 0.16, function()
		scene:cameraClash(main, { v3(13, 2.5, 7), v3(0, 4, 4), 50 }, { v3(12.2, 2.4, 6), v3(0, 4, 4.1), 49 }, 0.4)
	end)
	Audio.play("spear.cut")
	Moves.till(stage, 0.1)
	Moves.tap(stage)

	-- While she draws back the camera comes around to her face, and goes along with the thrust
	Moves.till(stage, 0.17)
	look(v3(10, 1.9, 3.6), v3(0, 4.1, 5.4), 50, 0.2, STYLE.Sine)
	Moves.till(stage, 0.35)
	Audio.play("spear.thrust")
	look(v3(10.4, 2.1, 4.4), v3(0, 3.8, 3.5), 50, 0.12, STYLE.Quad)
	Strokes.lance(function() return point(unit) end, "Thrust", stage.color, 4.6, 0.26)
	Moves.till(stage, 0.41)
	FilmKit.shake(0.3)
	Moves.blow(stage, 0.07)

	-- One more spark: it runs down the shaft and comes out behind them
	look(v3(7, 2.4, 8.4), v3(-0.2, 3.9, 3.2), 50, 0.36, STYLE.Sine)
	Moves.till(stage, 0.76)
	local chest, way = scene:chest(main), unit.spot.LookVector
	Audio.play("bolt.stop")
	Strokes.ring(CFrame.lookAlong(point(unit).Position - way * 1.6, up, way), "Lightning", stage.color, 2.2, { spin = 500, tall = 0.3, seconds = 0.34 })
	for i = -1, 1 do Effects.lightning(chest + way * 1.5, chest + way * (10 - math.abs(i) * 2) + up * (i * 4.4 + 1), stage.color, 0.45) end
	Moves.tap(stage)
	Moves.till(stage, 1)
	stage.close()
	Moves.home(stage)
end

---- Tailwind

local CATCH = 0.34 -- seconds from the start of the act "catch" until something is in the hand

-- A gust that runs up around someone, from their feet to their chest: it must not hide their face.
local function gust(ground, color)
	local turn = math.random() * 6
	Strokes.ribbon(function(s)
		local angle, wide = turn + s * 8.5, 2.5 - 0.7 * s
		return ground + v3(math.cos(angle) * wide, 0.3 + 3 * s, math.sin(angle) * wide)
	end, color, 0.3, 0.5, { long = 0.36, clear = 0.4, glow = 0.1, heart = WHITE })
	Strokes.ring(CFrame.new(ground + up * 0.5), "Wind", color, 3, { spin = 560, tall = 0.2, seconds = 0.5 })
end

function Juno.skill(stage)
	local scene, unit = stage.scene, stage.unit
	local wind = stage.color:Lerp(WHITE, 0.25)
	stage.encore = true
	local side = Moves.join(stage)
	local at = Moves.present(stage, "skill", { v3(2.8 * side, 2.4, -8), v3(0, 4.3, 0), 50 }, { v3(1.7 * side, 2.6, -6.8), v3(0, 4.8, 0), 48 }, 0.7)
	task.wait(0.14)
	Strokes.ring(CFrame.new(at(0, 0.6, 0)), "Wind", wind, 4.6, { spin = 480, tall = 0.24, seconds = 0.7 })
	for i = 0, 1 do task.delay(0.08 + i * 0.2, Strokes.ring, CFrame.new(at(0.2, 6.9, -0.3)), "Wind", wind, 3.9 + i * 0.6, { spin = 560, tall = 0.14, seconds = 0.45 }) end
	task.wait(0.46)

	-- One letter for everyone. They fly off past the lens …
	scene:look("front", at(0.7, 2.6, -6.8), at(0, 4.9, 0), 58, 0.22, STYLE.Quad)
	Audio.play("post.send")
	stage.answered = true
	local row = table.clone(stage.targets)
	table.sort(row, function(a, b) return a.ground.X * side < b.ground.X * side end) -- from her end of the line to the other
	local first, last = math.huge, 0
	local arrives = {}
	for _, ally in row do
		if ally == unit then continue end
		local flight = first < math.huge and last + 0.13 or 0.5
		arrives[ally], first, last = flight, math.min(first, flight), flight
		local hand = Moves.hand(ally)
		Strokes.toss("Letter", "Letter", WHITE, 2.7, at(0.9, 6.6, -0.6), function() return hand.Position - v3(0, 0, 0.4) end, flight, { bow = v3(0, 1.6, -3.4), facing = true, tail = stage.deep, wide = 0.3, shine = 0.15, shrink = 0.64, since = 0.25 })
		if not ally.fallen then task.delay(flight - CATCH, ally.actor.play, ally.actor, "catch") end
		task.delay(flight, function()
			Audio.play("post.catch")
			Effects.burst(hand.Position - v3(0, 0, 0.4), "star", stage.color, 1, 0.13)
			Effects.burst(hand.Position, "sparkle", stage.color, 5, 0.4)
			gust(ally.ground, wind)
		end)
	end
	if last == 0 then first = 0 end -- nobody else is left
	function stage.reaches(target) return (arrives[target] or first) - first end
	task.wait(0.2)

	-- … and the camera rides with them along the line, to one after the other
	local begins, ends = row[1].ground, row[#row].ground
	local from, to = begins:Lerp(ends, 0.2), begins:Lerp(ends, 0.74)
	local function beside(ground) return { ground + v3(-1.6 * side, 3.1, -10.6), ground + v3(1.4 * side, 3.5, 0), 47 } end
	scene:pan("front", beside(from), beside(to), last - 0.1, STYLE.Sine)
	task.wait(first - 0.2)
	stage.land()
	task.wait(last - first + 0.1)
	-- The wind that brought them goes through the whole team, and they lean into it: now they are faster
	scene:cameraAllies(unit)
	Audio.play("post.gust")
	unit.actor:play("boost") -- delivered!
	for _, ally in stage.targets do
		if ally ~= unit and not ally.fallen then ally.actor:play("gale") end
	end
	local middle = FilmKit.middle(stage.targets)
	for i = 1, 9 do
		local high, near = 0.8 + i * 5 % 9 * 0.75, i * 7 % 5 * 1.1 - 3.4
		task.delay(i * 0.022, function()
			Strokes.slit(function() return Strokes.along(middle + v3(4 - i % 3 * 4, high, near), v3(-1, 0.04, 0)) end, wind, 15, 0.13, 0.26)
		end)
	end
	Effects.burst(middle + v3(8, 3, 0), "petal", stage.color, 16, 2.4)
	task.wait(0.42)
end

---- Overclock

function Juno.special(stage)
	local scene, unit = stage.scene, stage.unit
	stage.encore = true
	Moves.join(stage)
	-- Always from her left: her right arm is up, and would hide her face from the other side
	local at = Moves.present(stage, "special", { v3(-1.6, 3.6, -6.8), v3(0.3, 5, 0), 52 }, { v3(-2.2, 3, -6.2), v3(0.2, 4.7, 0), 48 }, 0.5)
	Effects.gather(at(0.2, 8.6, -0.4), stage.color, 4, 0.45)
	Audio.play("bolt.charge")
	Moves.till(stage, 0.47)

	-- The storm finds her spear …
	scene:look("front", at(-2.7, 1.9, -7.4), at(0.2, 4.4, 0), 57, 0.2, STYLE.Quint)
	Audio.play("bolt.call")
	Effects.strike(at(3, 24, 6), at(0, 4.9, -1), stage.color, 0.17, 0.9)
	for i = -1, 1, 2 do task.delay(0.05, Effects.strike, at(0.4 * i, 5, -0.6), at(5.4 * i, 0.1, 1.6), stage.color, 0.09, 0.45) end
	Strokes.wave(at(0, 0, 0.6), "Lightning", stage.color, 4.6, { tall = 1.2, seconds = 0.5 })
	Effects.shockwave(at(0, 0.2, -1.2), stage.color, 26, 0.6)
	FilmKit.shake(0.7)
	Moves.till(stage, 0.72)

	-- … and from there it runs over the ground to everyone, and up into what they hold
	scene:cameraAllies(unit)
	for _, ally in stage.targets do
		if ally ~= unit then
			Effects.creep(at(0, 0, -1), ally.ground, stage.color, Moves.arm(ally))
			if not ally.fallen then ally.actor:play("jolt") end
		end
		Strokes.ring(CFrame.new(ally.ground + up * 0.4), "Lightning", stage.color, 2.6, { spin = 540, tall = 0.22, seconds = 0.5 })
	end
	Moves.till(stage, 1.02) -- she jumps up, and the others are only a little slower
	stage.land()
	task.wait(0.52)
end

---- Thunder Express

-- Where she stops on her way: the act, at which enemy, where she comes from and how far she gets (seen from it), where she looks to,
-- the view (where the camera is and what it looks at, both seen from the same enemy), and how high the blow hits.
local STOPS = {
	{ act = "stopThrust", at = 1, from = v3(6, 0, 8), to = v3(3.6, 0, 5.2), way = v3(-0.62, 0, -0.78), eye = v3(-2.4, 2.1, 10.6), look = v3(1.9, 3.3, 3) },
	{ act = "stopSweep", at = 2, from = v3(-6.4, 0, 4.8), to = v3(3, 0, 5), way = v3(1, 0, -0.3), eye = v3(3.4, 1.9, 12), look = v3(0.7, 3, 2) },
	{ act = "stopKick", at = 2, from = v3(4.6, 2.4, 3.6), to = v3(3.1, 6, 3.4), way = v3(0.7, 0, 0.7), eye = v3(-1.6, 2.6, 11), look = v3(1.8, 7.9, 1), hits = 7.4 },
	{ act = "stopDive", at = 3, from = v3(-5, 12, 6), to = v3(-1.8, 3.2, 3.6), way = v3(0.86, 0, -0.5), eye = v3(-4.2, 2, 11.8), look = v3(-1.3, 5, 1) },
}
local STOP = 0.26 -- seconds for each
local HIT = 0.06 -- seconds until she strikes there

-- One of them. last: where she was before. look(place) turns the camera to the enemy at that place. Returns where she is then, once
-- she has struck.
local function halt(stage, i, last, look)
	local scene, unit, stop = stage.scene, stage.unit, STOPS[i]
	local foe = stage.foes[math.min(stop.at, #stage.foes)]
	local place = foe.ground
	local from, to = place + stop.from, place + stop.to
	if i > 1 then
		echo(unit.actor, stage.deep, 0.3)
		scene:put(unit, CFrame.lookAlong(from, stop.way))
		unit.actor:play(stop.act, true, true)
	else
		FilmKit.place(stage, CFrame.lookAlong(from, stop.way), stop.act)
	end
	look(place)
	local line = from + up * 3 - last
	Strokes.slit(function() return Strokes.along(last + line / 2, line) end, stage.color, line.Magnitude, 0.5, 0.3)
	Audio.play("bolt.stop", 0.95 + i * 0.07)
	task.spawn(scene.move, scene, unit, CFrame.lookAlong(to, stop.way), 0.2, 0, STYLE.Quint)
	task.wait(HIT)
	Effects.hit(stop.hits and place + up * stop.hits or scene:chest(foe), "Lightning", 0.7, stage)
	if not foe.fallen then foe.actor:play("hurt") end
	CameraRig.kick = 0.5
	FilmKit.shake(0.5)
	return to + up * 3
end

-- She throws a letter for everybody over her shoulder, some seconds from now.
local function sign(stage, ground, wait)
	local hand = stage.unit.actor.model.LeftHand
	Strokes.toss("Letter", "Letter", WHITE, 0.8, function() return hand.Position + up * 0.5 end, ground + up * 7, 0.26, { arc = 2.4, facing = true, tail = stage.deep, shine = 0.15, wait = wait })
end

-- And then it is delivered: the storm strikes them, and strikes them again. off: called as soon as it has struck them once.
local function deliver(stage, ground, times, off)
	local foes = stage.foes
	ImpactFrames.play(stage, ground + up * 4, { pattern = "bolts", struck = foes })
	Audio.play("post.deliver")
	if off then off() end
	stage.land()
	FilmKit.shake(1.6)
	Strokes.crack(ground, "Gem", stage.color, 14, 1.8)
	Strokes.wave(ground, "Lightning", stage.color, 8, { tall = 2.6, seconds = 0.5 })
	Effects.shockwave(ground + up * 0.3, stage.color, 40, 0.7)
	for i = 1, times do
		Audio.play("bolt.rain", 0.8 + 0.1 * i, 1 - 0.15 * i)
		for k, foe in foes do
			if (i + k) % 2 == 0 or #foes == 1 then
				local spot = foe.ground + v3((i % 3 - 1) * 1.4, 0, -1)
				Effects.lightning(spot + v3(6 * (i % 2) - 3, 46, -4), spot, stage.color, 0.7)
				Effects.burst(spot + up, "bolt", stage.color, 3, 1)
			end
		end
		Effects.light(ground + v3(0, 9, 3), stage.color, 4, 34, 0.2)
		task.wait(0.17)
	end
end

function Juno.ultimate(stage)
	local scene, unit, foes = stage.scene, stage.unit, stage.foes
	local actor, home, ground = unit.actor, unit.home, FilmKit.middle(foes)
	local function at(i) return foes[math.min(i, #foes)].ground end
	FilmKit.opening(stage)

	-- Rails of light run from between her hands right through all of them
	actor:play("marks", true, true)
	FilmKit.settle()
	scene:pan("front", { home * v3(-3.2, 1.7, -7.2), home * v3(0.5, 2.6, 0), 52 }, { home * v3(-2.3, 1.2, -5.9), home * v3(0.4, 2.4, 0), 51 }, 0.36, STYLE.Quad)
	Audio.play("bolt.charge", 1.2)
	local way = { home * v3(0, 0.12, -1.4) }
	for i, x in { -5, 5.4, -4.6, 6 } do way[i + 1] = at(math.min(i, 3)) + v3(x, 0.12, 5 - i) end
	for i = 1, #way - 1 do
		local side = (way[i + 1] - way[i]).Unit:Cross(up) * 0.8
		task.delay(0.06 * (i - 1), function()
			for k = -1, 1, 2 do Strokes.line(way[i] + side * k, way[i + 1] + side * k, stage.color, 0.09, 0.06, 1.7) end
		end)
	end
	task.wait(0.35)
	Audio.play("bolt.launch")
	Effects.shockwave(home * v3(0, 0.2, 0), stage.color, 16, 0.4)
	FilmKit.shake(0.7)
	scene:move(unit, home * CFrame.new(0.2, 0, -8), 0.07, 0, STYLE.Linear) -- right past the lens

	-- Four stops, and at each of them she is somebody else's problem already before the last one has noticed
	local last = way[2] + up * 3
	for i, stop in STOPS do
		last = halt(stage, i, last, function(place) scene:look("behind", place + stop.eye, place + stop.look, 54, i > 1 and 0.16 or nil, STYLE.Quint) end)
		task.wait(STOP - HIT)
	end

	-- Then she stands there with her back to them. There is a letter for everybody
	FilmKit.place(stage, CFrame.lookAlong(ground + v3(0, 0, 9.5), v3(0.12, 0, 1)), "signed")
	scene:pan("behind", { ground + v3(3.4, 2.2, 17.4), ground + v3(0.6, 3.7, 5), 52 }, { ground + v3(2.2, 2.6, 18), ground + v3(0.4, 4.4, 5), 50 }, 0.9, STYLE.Quint)
	sign(stage, ground, 0.24)
	task.wait(0.54)
	Audio.play("post.fly")
	task.wait(0.24)
	deliver(stage, ground, 4)
	task.wait(0.3)
end

---- The same with the films off, right after a cut-in. ready: what she does behind it

Juno.quick = { ready = {} }

function Juno.quick.ready.ultimate(stage) stage.unit.actor:play("marks", true) end

function Juno.quick.ultimate(stage)
	local scene, unit, ground = stage.scene, stage.unit, FilmKit.middle(stage.foes)
	local actor = unit.actor

	-- One camera for all of it: she goes through the row from the left to the right, faster than it can follow
	local last = unit.spot.Position + up * 3
	for _, i in { 1, 2, 4 } do
		last = halt(stage, i, last, function()
			if i == 1 then scene:pan("behind", { ground + v3(-1.6, 2.3, 17), ground + v3(-3, 4, 2), 56 }, { ground + v3(0, 2.5, 18), ground + v3(0.4, 4.2, 5), 51 }, 0.8, STYLE.Quad) end
		end)
		task.wait(0.07)
	end
	echo(actor, stage.deep, 0.3)
	local spot = ground + v3(-2.1, 0, 9.5) -- where she hides none of them
	FilmKit.place(stage, CFrame.lookAlong(spot, v3(0.12, 0, 1)), "signed")
	actor:skip(0.22)
	local line = spot + up * 2 - last
	Strokes.slit(function() return Strokes.along(last + line / 2, line) end, stage.color, line.Magnitude, 0.5, 0.3)
	Audio.play("post.fly")
	sign(stage, ground, 0.03)
	task.wait(0.33)
	deliver(stage, ground, 3, not stage.last and function() -- she is gone before one hears the thunder
		echo(actor, stage.deep, 0.3)
		Strokes.slit(function() return CFrame.new(spot + up * 24) * CFrame.Angles(0, 0, math.pi / 2) end, stage.color, 48, 0.5, 0.35)
		Audio.play("dash", 1.2)
		scene:hide(unit, true)
	end)
	if not stage.last then FilmKit.home(stage) end
end

local rgb = Color3.fromRGB
Juno.doubles = { rgb(226, 200, 255), rgb(200, 156, 252), rgb(170, 112, 240), rgb(140, 74, 226), rgb(110, 45, 210) }

return Juno
