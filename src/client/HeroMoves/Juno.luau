-- How Juno fights: faster than the storm, with a spear that still crackles from the last one.
local Audio = require(script.Parent.Parent.Audio)
local CameraRig = require(script.Parent.Parent.CameraRig)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local ImpactFrames = require(script.Parent.Parent.ImpactFrames)
local Moves = require(script.Parent.Parent.Moves)
local ScreenFx = require(script.Parent.Parent.ScreenFx)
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

-- The lightning that she carries letters through: a white heart with her colour around it and thin branches to both sides. It
-- runs from one place to the other in a blink, finds another way every few hundredths of a second, and in the end it gets thin
-- and is gone. from and to can be functions, for places that move. bow: how many studs its corners lie beside the straight way.
-- flat: for one that runs over the ground.
local ANEW, RUNS = 0.07, 0.04 -- seconds that one shape lasts, and until it has got there
local TWIGS = 5
local SOFT = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.76), NumberSequenceKeypoint.new(0.75, 0.76), NumberSequenceKeypoint.new(1, 1) })
local function bolt(from, to, color, width, seconds, bow, flat)
	local function at(place) return type(place) == "function" and place() or place end
	local begins, way = at(from), at(to) - at(from)
	local holder = Effects.makePart(CFrame.new(begins), Vector3.one)
	Effects.expire(holder, seconds + 0.1)
	local side = (flat and up or workspace.CurrentCamera.CFrame.LookVector):Cross(way).Unit
	local steps = math.clamp(way.Magnitude // (bow * 2.2), 4, 12)
	local arms = {}
	local function arm(links, wide, layers)
		local new = { links = links, wide = wide, ends = {}, beams = {} }
		for i = 1, links do
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Parent, b.Parent = holder, holder
			new.ends[i], new.beams[i] = { a, b }, {}
			for n, layer in layers do
				local beam = Instance.new("Beam")
				beam.Attachment0, beam.Attachment1, beam.FaceCamera, beam.Segments = a, b, true, 1
				beam.LightInfluence, beam.LightEmission, beam.Brightness, beam.ZOffset = 0, 0.4, 1.3, n * 0.1
				beam.Color, beam.Transparency = ColorSequence.new(layer[2]), layer[3] and NumberSequence.new(layer[3]) or SOFT
				beam.Parent = holder
				new.beams[i][beam] = layer[1]
			end
		end
		table.insert(arms, new)
	end
	arm(steps, width, { { 2.6, color }, { 1, color, 0.1 }, { 0.36, color:Lerp(WHITE, 0.9), 0 } })
	for _ = 1, TWIGS do arm(3, width * 0.32, { { 1, color, 0.1 }, { 0.4, color:Lerp(WHITE, 0.9), 0 } }) end
	local function lay(one, corners)
		for i, pair in one.ends do
			local a, b = corners[i], corners[i + 1]
			local over = (b - a).Unit * one.wide * 0.3 -- no gaps at the corners
			pair[1].WorldPosition, pair[2].WorldPosition = a - over, b + over
		end
	end
	local function anew()
		begins, way = at(from), at(to) - at(from)
		local corners = { begins }
		for i = 1, steps - 1 do
			corners[i + 1] = begins + way * (i + math.random() * 0.5 - 0.25) / steps + side * (i % 2 * 2 - 1) * bow * (0.35 + 0.65 * math.random())
		end
		corners[steps + 1] = begins + way
		lay(arms[1], corners)
		for i = 1, TWIGS do
			local first = (i - 0.4) / (TWIGS + 0.4)
			local corner = math.clamp(math.round(first * steps), 1, steps - 1) + 1
			local out = i % 2 * 2 - 1
			local reach = way.Magnitude * (0.06 + 0.07 * math.random())
			local places = { corners[corner] }
			for k = 1, 3 do places[k + 1] = places[k] + (way.Unit * (0.5 + 0.8 * math.random()) + side * out * (0.3 + 0.9 * math.random())).Unit * reach * (1.2 - 0.25 * k) end
			lay(arms[i + 1], places)
			arms[i + 1].first = first
		end
	end
	local last = -1
	task.spawn(Effects.animate, seconds, function(t)
		local time = t * seconds
		local shape = time // ANEW
		if shape > last then
			last = shape
			anew()
		end
		local thick = (shape % 2 == 0 and 1 or 0.72) * math.min(1, (1 - t) / 0.45)
		for n, one in arms do
			for i, beams in one.beams do
				local seen = time / RUNS > (n == 1 and (i - 1) / one.links or one.first)
				for beam, share in beams do
					local wide = seen and one.wide * share * thick * (n == 1 and 1 or 1 - (i - 1) / 3) or 0
					beam.Width0, beam.Width1 = wide, n == 1 and wide or wide * 0.6
				end
			end
		end
	end)
end

-- She is faster than the eye: it still sees her where she has just been. back: how far that is, for when she is still there.
local function echo(actor, color, seconds, back) Effects.afterimage(actor.model, color, seconds, nil, back) end

-- Until a cut her copy stands where one saw her last, and in the engine one sees it for one picture longer. Where that place is still in
-- sight then, she would be there twice: the copy goes one picture earlier. For the change of FilmKit.place.
local function once(actor)
	return function() task.delay(0, function() actor.twin:leave() end) end
end

-- Where the next number of somebody comes out, if it would lie on her face or on her hand otherwise.
local function numberAt(unit, place)
	unit.wound = place
	task.delay(0.3, function() unit.wound = nil end)
end

---- For the moves that are for the team

-- The others, those next to her first.
local function others(stage)
	local list, x = {}, stage.unit.ground.X
	for _, ally in stage.targets do
		if ally ~= stage.unit then table.insert(list, ally) end
	end
	table.sort(list, function(a, b) return math.abs(a.ground.X - x) < math.abs(b.ground.X - x) end)
	return list
end

-- Everybody but her turns to the lens, right after the camera has cut to all of them. apart: how many studs they stand from each other
-- in this picture, if she isn't in their line. With the next cut they are back in their places.
local function gather(stage, lens, apart)
	local scene, list = stage.scene, {}
	for _, ally in others(stage) do
		if not ally.fallen and not ally.form then table.insert(list, ally) end
	end
	table.sort(list, function(a, b) return a.ground.X < b.ground.X end)
	for i, ally in list do
		local x = apart and scene.CENTER.X + (i - (#list + 1) / 2) * apart or ally.ground.X
		local spot = v3(x, ally.ground.Y, ally.ground.Z)
		scene:put(ally, CFrame.lookAt(spot, v3(lens.X, spot.Y, lens.Z)))
	end
	CameraRig.atCut(function()
		for _, ally in list do
			if not ally.fallen then scene:put(ally, ally.home) end
		end
	end)
end

-- The middle of the line that the team stands in.
local function lineOf(stage)
	local ground = stage.unit.ground
	return v3(stage.scene.CENTER.X, ground.Y, ground.Z)
end

-- Is one of them a giant at the moment? She stands behind the others, and then the camera needs another place.
local function giant(stage)
	for _, ally in stage.allies do
		if ally.form then return true end
	end
	return false
end

---- Spark Thrust

local OFF, THERE = 0.12, 0.33 -- seconds after the start: she is off, and her point is in
local CUT, NEAR = 0.21, 7.5 -- when the picture changes on her way, and how many studs she has still to go then
local REACH = 6 -- studs from the middle of the enemy to where she stands
local ROW = 1.4 -- studs between her doubles

function Juno.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local model = unit.actor.model
	stage.encore = true
	-- She comes from its left side, and the camera stands on her left: one sees its face, hers, and all of the spear
	local ground, more = main.ground, main.bulk - 1
	local way = v3(-1, 0, -1).Unit
	local goal = CFrame.lookAlong(ground - way * REACH, way)
	local function look(from, at, fov, seconds, style)
		scene:look("behind", ground + from * v3(1 + 0.6 * more, 1, 1 + 0.6 * more), ground + at + up * 3 * more, fov, seconds, style)
	end

	-- Off in one streak
	scene:arrive(unit)
	scene:setActive(nil)
	unit.actor:play("basic", true)
	stage.began = os.clock()
	Moves.till(stage, OFF)
	local start = unit.spot.Position
	local line = goal.Position - start
	Audio.play("bolt.launch", 1.2, 0.7)
	Effects.dustRing(start, 2.4, 0.4, 6)
	Strokes.slit(function() return Strokes.along(start + up * 2.6 + line / 2, line) end, stage.color, line.Magnitude, 0.7, 0.12, { hang = 0.6 })
	task.spawn(scene.move, scene, unit, CFrame.lookAlong(goal.Position, line.Unit), THERE - OFF - 0.05, 0, STYLE.Linear)
	Effects.afterimage(model, stage.deep, CUT - OFF - 0.03) -- one stays where she was, and the other four run with her in the next picture
	Moves.till(stage, CUT)

	look(v3(-9.4, 2.7, 9), v3(1.4, 3.7, 1.6), 50)
	scene:alone(main)
	scene:put(unit, goal - way * NEAR)
	for i = 4, 1, -1 do Effects.afterimage(model, stage.deep, 0.12 - i * 0.012, way * (NEAR - 1 + ROW * i), way * -ROW * i) end
	Strokes.slit(function() return Strokes.along(goal * v3(-0.4, 3.9, 5), way) end, stage.color, 16, 0.5, 0.26, { hang = 0.4 })
	task.spawn(scene.move, scene, unit, goal, THERE - CUT, 0, STYLE.Linear)
	Moves.till(stage, THERE)
	local function strikes(back, sparks) -- where the point goes in
		local place = scene:chest(main) - way * back
		Effects.spikes(place, -way, stage.color, sparks, 2.4)
		Effects.burst(place, "bolt", stage.color, sparks // 3, 0.8)
	end
	Audio.play("spear.cut")
	Audio.play("hit.soft")
	strikes(1.6, 8)
	main.actor:play("stagger")
	CameraRig.kick = 0.4

	-- Back, and through it
	look(v3(-8.2, 2.3, 7.6), v3(2.4, 3.6, 2.6), 48, 0.3, STYLE.Sine)
	Moves.till(stage, 0.65)
	Audio.play("spear.thrust")
	Strokes.lance(function() return point(unit) end, "Thrust", stage.color, 5, 0.26)
	look(v3(-9, 2.4, 8.6), v3(0.9, 3.7, 1.1), 50, 0.1, STYLE.Quad)
	Moves.till(stage, 0.7)
	main.thrown, main.glare = main.home + way * 0.8, stage.deep -- quiet, or it would flicker together with the storm
	Moves.tap(stage, main, nil, "shoved")
	Effects.spikes(scene:chest(main) + way * 1.4, way, stage.color, 9, 4.4)
	FilmKit.shake(0.5)
	unit.actor:stop(0.05)

	-- The storm is always one beat behind her: it runs through under her feet, and she looks at whoever is watching
	Moves.till(stage, 1.04)
	local spot = goal.Position
	scene:look("behind", spot + v3(-1.2, 7, 10.6), spot + v3(-1.5, 6.6, 0), 50)
	scene:alone(main)
	scene:look("behind", spot + v3(-0.8, 8, 9.8), spot + v3(-1.1, 7.9, 0), 49, 0.3, STYLE.Sine)
	Moves.till(stage, 1.12)
	local chest = scene:chest(main)
	Audio.play("bolt.strike")
	bolt(goal.Position - way * 13 + up * 2.2, chest + way * 0.8, stage.color, 0.7, 0.42, 1)
	Effects.light(chest - way * 2, stage.color, 1.4, 22, 0.35)
	main.thrown, main.glare = main.home + way * 3, stage.color:Lerp(stage.deep, 0.45)
	Moves.blow(stage, 0.08, nil, "reel")
	if stage.last then return end
	Moves.till(stage, 1.5)
	stage.close()
	scene:cameraWide(0.9)
	task.spawn(scene.move, scene, unit, unit.home, 0.6, 1.4, STYLE.Linear)
	Moves.till(stage, 1.9)
end

---- Tailwind

local CATCH = 0.34 -- seconds from the start of the act "catch" until something is in the hand
local LETTERS = 8 -- around her spear
local SENT, FIRST, EACH = 0.62, 0.26, 0.15 -- seconds: the letters fly off, until the first one is there, and from one to the next
local GUST = 1.36 -- when the wind comes
local SKY, APART = 4.2, 5 -- studs above the ground that she rides it, and between the others then

-- A gust that runs up around someone, from their feet to their chest: it must not hide their face.
local function gust(ground, color)
	local turn = math.random() * 6
	Strokes.ribbon(function(s)
		local angle, wide = turn + s * 8.5, 2.5 - 0.7 * s
		return ground + v3(math.cos(angle) * wide, 0.3 + 3 * s, math.sin(angle) * wide)
	end, color, 0.3, 0.5, { long = 0.36, clear = 0.4, glow = 0.1, heart = WHITE })
	Strokes.ring(CFrame.new(ground + up * 0.5), "Wind", color, 3, { spin = 560, tall = 0.2, seconds = 0.5 })
end

-- Letters come up around her like leaves in a whirlwind, from her hip to over the spear.
local function whirl(at, seconds)
	for i = 1, LETTERS do
		local draw = Strokes.new("Letter", "Letter", WHITE, seconds + 0.1)
		task.spawn(Effects.animate, seconds, function(t)
			local s = math.clamp(t * 1.5 - i * 0.06, 0, 1)
			local angle, wide = i * 2.4 + s * 10, 1.2 + 1.5 * s
			local place = at(math.cos(angle) * wide, 2.8 + 5.4 * s, math.sin(angle) * wide)
			local flutter = CFrame.Angles(0.5 * math.sin(angle * 1.4), 0.8 * math.sin(angle + i), 0.6 * math.sin(angle * 0.8 + i))
			draw(CFrame.lookAt(place, workspace.CurrentCamera.CFrame.Position) * flutter, 0.66 * math.clamp(s * 6, 0.02, 1), 0, 0.15)
		end)
	end
end

function Juno.skill(stage)
	local scene, unit = stage.scene, stage.unit
	local wind = stage.color:Lerp(WHITE, 0.25)
	stage.encore = true
	local side = Moves.join(stage)
	local at = Moves.present(stage, "skill", { v3(2.8 * side, 2.4, -8), v3(0, 4.3, 0), 50 }, { v3(1.7 * side, 2.6, -7.2), v3(0, 4.8, 0), 50 }, 0.7)
	Moves.till(stage, 0.12)
	whirl(at, SENT - 0.12)
	Strokes.ring(CFrame.new(at(0, 0.6, 0)), "Wind", wind, 4.6, { spin = 480, tall = 0.24, seconds = 0.7 })
	for i = 0, 1 do task.delay(0.08 + i * 0.2, Strokes.ring, CFrame.new(at(0.2, 6.9, -0.3)), "Wind", wind, 3.9 + i * 0.6, { spin = 560, tall = 0.14, seconds = 0.45 }) end

	-- One letter for everyone, and the camera rides with them along the line, from one to the next
	stage.answered = true
	local row = table.clone(stage.targets)
	table.sort(row, function(a, b) return a.ground.X * side < b.ground.X * side end) -- from her end of the line to the other
	local arrives, last = {}, FIRST - EACH
	for _, ally in row do
		if ally == unit then continue end
		last += EACH
		arrives[ally] = last
		if not ally.fallen then task.delay(SENT - 0.12 + last - CATCH, ally.actor.play, ally.actor, "catch") end
	end
	function stage.reaches(target) return (arrives[target] or FIRST) - FIRST end
	Moves.till(stage, SENT)
	Audio.play("post.send")
	local begins, ends = row[1].ground, row[#row].ground
	local long = (ends - begins).Magnitude
	local start = math.min(0.5, 5.2 / long) -- the shares of the line where one sees three of them, and nobody is cut in half by the edge
	local stop = math.max(start, 1 - 6.8 / long) -- not the same way from the end: the camera looks a little to the side
	local function ride(share, ...)
		local middle = begins:Lerp(ends, share)
		scene:look("front", middle + v3(-2.6 * side, 2.3, -9.7), middle + v3(0, 3.9, 0), 47, ...)
	end
	ride(start)
	task.delay(FIRST + 0.04, ride, stop, last - FIRST + 0.02, STYLE.Quad, Enum.EasingDirection.InOut)
	for ally, flight in arrives do
		local hand = Moves.hand(ally)
		Strokes.toss("Letter", "Letter", WHITE, 1.5, at(0, 7.4, 0.4), function() return hand.Position - v3(0, 0, 0.4) end, flight, { bow = v3(0, 1.8, 0.6), facing = true, tail = stage.deep, wide = 0.42, shine = 0.15, shrink = 0.3 })
		task.delay(flight, function()
			Audio.play("post.catch")
			Effects.burst(hand.Position - v3(0, 0, 0.4), "star", stage.color, 1, 0.13)
			Effects.burst(hand.Position, "sparkle", stage.color, 5, 0.4)
			gust(ally.ground, wind)
		end)
	end
	Moves.till(stage, SENT + FIRST)
	stage.land()
	Moves.till(stage, GUST)

	-- Then the wind itself comes through the whole team, and she rides on it: now they are all as fast as she is
	local line, mates = lineOf(stage), others(stage)
	FilmKit.place(stage, CFrame.new(line + v3(-12, SKY - 0.8, 1.2)), "ride", once(unit.actor))
	if giant(stage) then
		scene:cameraAllies(unit)
	else
		local lens = line + v3(1.2, 2.3, -11.4)
		scene:look("front", lens, line + v3(0.4, 4.6, 0), 54)
		gather(stage, lens, APART)
		scene:look("front", lens + v3(-0.5, 0.1, 0.5), line + v3(0.2, 4.9, 0), 54, 0.8, STYLE.Sine)
	end
	Audio.play("post.gust")
	for _, ally in mates do
		if ally.fallen then continue end
		ally.actor:play("gale")
		Effects.dustRing(ally.spot.Position + v3(0.6, 0, 1.4), 2.2, 0.28, 4) -- behind their feet, and not higher than their knees
	end
	for i = 0, 4 do task.delay(0.05 + i * 0.025, Effects.afterimage, unit.actor.model, stage.deep, 0.15 - i * 0.01) end
	Strokes.slit(function() return Strokes.along(unit.spot.Position + v3(-7, 0.2, 0.4), v3(1, 0.02, 0)) end, stage.color, 15, 0.7, 0.4, { hang = 0.5 })
	for i = 1, 12 do -- behind them and before them, but none before a face
		local high, near = i * 5 % 12 * 0.8 + 0.5, i % 3 == 0 and -2.4 or 1.6 + i % 4
		if near < 0 then high = 0.5 + high * 0.2 end
		task.delay(i * 0.03, Strokes.slit, function() return Strokes.along(line + v3(i % 4 * 3 - 5, high, near), v3(1, 0.03, 0)) end, wind, 13, 0.07, 0.24)
	end
	local goal = #mates > 0 and (#mates / 2 - 1) * APART or 0 -- over the first gap between them, where her feet hide nobody
	task.spawn(function()
		scene:move(unit, CFrame.new(line + v3(goal - 0.8, SKY, 0.8)), 0.28, 0, STYLE.Quad)
		scene:move(unit, CFrame.new(line + v3(goal + 0.4, SKY + 0.4, 0.8)), 0.7, 0, STYLE.Linear)
	end)
	Moves.till(stage, 2.08)
end

---- Overclock

local STRUCK = 0.51 -- seconds after the start: her spear stands in the ground
local NEXT = 0.06 -- seconds from one to the next

function Juno.special(stage)
	local scene, unit = stage.scene, stage.unit
	stage.encore = true
	Moves.join(stage)
	-- Always from her left: the spear is on her right, and would hide her face from the other side
	local at = Moves.present(stage, "special", { v3(-1.8, 3.3, -6.9), v3(0.4, 4.7, 0), 54 }, { v3(-2.4, 2.8, -6.2), v3(0.4, 4.4, 0), 50 }, 0.4)
	Effects.gather(at(0.9, 7.6, -0.6), stage.color, 4, 0.42)
	Audio.play("bolt.charge")
	Moves.till(stage, 0.4)
	scene:look("front", at(-2.9, 1.9, -9.3), at(0.5, 4.5, -0.6), 60, 0.12, STYLE.Quad)
	Moves.till(stage, STRUCK)

	-- The storm finds it: out of the sky into the point, down through the spear, and out over the ground
	local function tip() return point(unit).Position end
	local foot = at(0.8, 0.2, -1.3)
	Audio.play("bolt.call")
	bolt(at(7, 30, 12), tip, stage.color, 1, 0.6, 1.5)
	Effects.light(at(0.8, 5, -2), stage.color, 3, 30, 0.4)
	unit.actor:stop(0.06)
	FilmKit.shake(0.8)
	task.delay(RUNS, bolt, tip, foot, stage.color, 0.5, 0.5, 0.3)
	task.delay(RUNS * 2, function()
		Strokes.crack(foot, "Gem", stage.color, 6, 1.6)
		Effects.spikes(foot, up, stage.color, 12, 3)
		for _, way in { v3(14, 0, 0.5), v3(-14, 0, 0.5), v3(4.5, 0, -4), v3(-4.5, 0, -4) } do bolt(foot, foot + way, stage.color, 0.42, 0.26, 0.7, true) end
	end)
	Moves.till(stage, 0.76)

	-- … and from one to the next, up into what they hold
	if giant(stage) then
		scene:cameraAllies(unit)
	else
		local line, x = lineOf(stage), unit.ground.X - scene.CENTER.X
		local lens = line + v3(0.8, 2.8, -11.9)
		scene:look("front", line + v3(x * 0.5 + 0.6, 2.5, -10), line + v3(x * 0.55, 4.5, 0), 52)
		gather(stage, lens)
		scene:look("front", lens, line + v3(0, 4.4, 0), 52, 0.5, STYLE.Quint)
	end
	local reached = { [1] = foot, [-1] = foot } -- how far it has got to both sides
	for i, ally in others(stage) do
		local side = math.sign(ally.ground.X - unit.ground.X)
		local from = reached[side]
		reached[side] = ally.ground
		task.delay(i * NEXT, function()
			Effects.creep(from, ally.ground, stage.color, Moves.arm(ally))
			Strokes.ring(CFrame.new(ally.ground + up * 0.4), "Lightning", stage.color, 2.6, { spin = 540, tall = 0.22, seconds = 0.5 })
			if not ally.fallen then ally.actor:play("jolt") end
		end)
	end
	Moves.till(stage, 1.05) -- she jumps up, and the others are only a little slower
	numberAt(unit, unit.ground + up * 3.3) -- 5 studs above that, or she would jump into it
	stage.land()
	Moves.till(stage, 1.86)
end

---- Thunder Express

-- Where she stops on her way: the act, at which enemy, where she comes from and how far she gets (seen from it), where she looks to,
-- the view (where the camera is and what it looks at, both seen from the same enemy), how high the blow hits, and what it does to
-- them. top: all of its heights count from the top of the enemy's head.
local STOPS = {
	{ act = "stopThrust", at = 1, from = v3(7.4, 0, 9.8), to = v3(3.6, 0, 5.2), way = v3(-0.62, 0, -0.78), eye = v3(-5.6, 3.6, 7), look = v3(1.2, 3.4, 3), foe = "shoved" },
	{ act = "stopSweep", at = 2, from = v3(-6.4, 0, 4.8), to = v3(3, 0, 5), way = v3(1, 0, -0.3), eye = v3(3.4, 2.6, 13.8), look = v3(0.6, 2.8, 2), foe = "shoved" },
	{ act = "stopKick", at = 2, from = v3(4.6, 1.6, 3.6), to = v3(3.1, 4.8, 3.4), way = v3(0.7, 0, 0.7), eye = v3(-1.4, 7, 14), look = v3(1.4, 7.1, 1), hits = 7, foe = "reel" },
	{ act = "stopDive", at = 3, from = v3(-3, 1.2, 1.4), to = v3(-0.8, -2.2, 0.7), way = v3(0.9, 0, 0.44), eye = v3(-2, 1.2, 11.6), look = v3(-0.2, 1.2, 0.4), hits = -0.6, foe = "reel", top = true },
}
local STOP = 0.26 -- seconds for each
local HIT = 0.07 -- seconds until she strikes there: that long one sees her come

-- One of them. last: where she was before. look(place, size) turns the camera to the enemy at that place, size: how much further
-- away everything is around a giant. Returns where she is then, once she has struck.
local function halt(stage, i, last, look)
	local scene, unit, stop = stage.scene, stage.unit, STOPS[i]
	local foe = stage.foes[math.min(stop.at, #stage.foes)]
	local place, size = foe.ground + up * (stop.top and foe.height or 0), v3(0.4 + 0.6 * foe.bulk, 1, 0.4 + 0.6 * foe.bulk)
	local from, to = place + stop.from * size, place + stop.to * size
	if i > 1 then
		echo(unit.actor, stage.deep, 0.12)
		scene:put(unit, CFrame.lookAlong(from, stop.way))
		unit.actor:play(stop.act, true, true)
	else
		FilmKit.place(stage, CFrame.lookAlong(from, stop.way), stop.act)
	end
	look(place, size)
	local line = from + up * 3 - last
	Strokes.slit(function() return Strokes.along(last + line / 2, line) end, stage.color, line.Magnitude, 0.3, 0.2, { hang = 0.3 })
	Audio.play("bolt.stop", 0.95 + i * 0.07)
	task.spawn(scene.move, scene, unit, CFrame.lookAlong(to, stop.way), HIT, 0, STYLE.Linear)
	task.wait(HIT)
	Effects.hit(stop.hits and place + up * stop.hits or scene:chest(foe), "Lightning", 0.7, stage)
	Effects.light(to + up * 3 + (place + stop.eye * size - to).Unit * 4, stage.color, 2, 16, 0.24) -- or she would be dark before the dark sky
	if not foe.fallen then foe.actor:play(stop.foe) end
	CameraRig.kick = 0.5
	FilmKit.shake(0.5)
	return to + up * 3
end

-- The letter for all of them, always turned to the lens and with an edge of light. way(t): where it is, how big, and its turn.
local function letter(way, seconds)
	local edge, face = Strokes.new("Letter", "Letter", WHITE, seconds + 0.1), Strokes.new("Letter", "Letter", WHITE, seconds + 0.1)
	task.spawn(Effects.animate, seconds, function(t)
		local place, size, turn = way(t)
		local spot = CFrame.lookAt(place, workspace.CurrentCamera.CFrame.Position) * CFrame.Angles(0, 0, turn)
		edge(spot * CFrame.new(0, 0, 0.1), size * 1.16, 0, 6)
		face(spot, size, 0, 0.2)
	end)
end

local THROWN, SNAP, BACK = 0.32, 0.66, 1.46 -- seconds of the act "signed" until the letter flies, until she snaps her fingers, and until she has it again
local RISES = 0.26 -- seconds until it is up there

-- She throws it over her shoulder, and it stays high up above them until the storm finds it. Returns where that is.
local function post(stage, ground)
	local hand, top = stage.unit.actor.model.LeftHand, ground + v3(0.6, 10.8, 3)
	local from, seconds = hand.Position + up * 0.6, SNAP - THROWN + 0.2
	letter(function(t)
		local risen = 1 - (1 - math.min(1, t * seconds / RISES)) ^ 3
		return from:Lerp(top, risen), 0.9 + 1.7 * risen, 9 * (1 - risen) + 0.14 * math.sin(t * seconds * 8)
	end, seconds)
	Audio.play("post.fly")
	return top
end

-- And then it is delivered: the storm comes down into the letter, from there to every one of them, and strikes twice more by
-- itself. off: called as soon as it has struck them once.
local function deliver(stage, ground, top, off)
	local foes, color, round = stage.foes, stage.color, off and 0.2 or 0.24 -- seconds from one strike to the next
	ImpactFrames.play(stage, ground + up * 4, { pattern = "bolts", struck = foes })
	Audio.play("post.deliver")
	Audio.play("bolt.rain", 0.9)
	if off then off() end
	for _, foe in foes do -- she holds up her hand before the chest of the one behind her
		if math.abs(foe.ground.X - ground.X) < 2 then numberAt(foe, foe.ground + v3(1, 0.4, 0)) end
	end
	stage.land()
	FilmKit.shake(1.6)
	Strokes.crack(ground, "Gem", color, 14, 1.8)
	Effects.shockwave(ground + up * 0.3, color, 40, 0.7)
	Effects.light(ground + v3(0, 9, 3), color, 4, 44, 0.5)
	bolt(top + v3(5, 26, -8), top, color, 1.2, 0.5, 1.6)
	for _, foe in foes do bolt(top, foe.ground + up, color, 0.8, 0.45, 1.2) end
	for i = 1, 2 do
		task.delay(round * i, function()
			Audio.play("bolt.strike", 0.85 + 0.1 * i, 0.9 - 0.15 * i)
			for k, foe in foes do
				if (i + k) % 2 == 0 or #foes == 1 then
					local spot = foe.ground + v3(0, 0.2, -1)
					bolt(spot + v3(8 * (i % 2) - 4, 40, -6), spot, color, 0.8, 0.34, 1.5)
					Effects.burst(spot + up, "bolt", color, 3, 1)
				end
			end
			Effects.light(ground + v3(0, 9, 3), color, 2, 34, 0.24)
		end)
	end
end

function Juno.ultimate(stage)
	local scene, unit, foes = stage.scene, stage.unit, stage.foes
	local actor, home, ground = unit.actor, unit.home, FilmKit.middle(foes)
	local function at(i) return foes[math.min(i, #foes)].ground end
	stage.wordless = true
	FilmKit.opening(stage)

	-- Rails of light run from between her hands right through all of them
	actor:play("marks", true, true)
	FilmKit.settle()
	scene:pan("front", { home * v3(-3.2, 2.7, -8.8), home * v3(0.4, 2.3, 0), 47 }, { home * v3(-2.9, 3.3, -8.8), home * v3(0.3, 3.4, -1.4), 48 }, 0.36, STYLE.Quad, Enum.EasingDirection.In)
	Audio.play("bolt.charge", 1.2)
	local way = { home * v3(0, 0.12, -1.4) }
	for i, x in { -5, 5.4, -4.6, 6 } do way[i + 1] = at(math.min(i, 3)) + v3(x, 0.12, 5 - i) end
	for i = 1, #way - 1 do
		local side = (way[i + 1] - way[i]).Unit:Cross(up) * 0.8
		task.delay(0.06 * (i - 1), function()
			for k = -1, 1, 2 do Strokes.line(way[i] + side * k, way[i + 1] + side * k, stage.color, 0.09, 0.06, 1.7) end
		end)
	end
	task.wait(0.33)
	Audio.play("bolt.launch")
	ScreenFx.speedLines(stage.color:Lerp(WHITE, 0.5), 0.2) -- and the picture cuts while her face still comes at the lens

	-- Four stops, and at each of them she is somebody else's problem already before the last one has noticed
	local last = at(1) + STOPS[1].from + v3(7, 3, 9)
	for i, stop in STOPS do
		last = halt(stage, i, last, function(place, size) scene:look("behind", place + stop.eye * size, place + stop.look * size, 54, i > 1 and 0.16 or nil, STYLE.Quint) end)
		task.wait(STOP - HIT)
	end

	-- Then she stands there with her back to them, and there is one letter for them all. The camera follows it up, until one sees it
	-- hang there over her hand, and she snaps her fingers. She doesn't even look
	stage.began = os.clock()
	FilmKit.place(stage, CFrame.lookAlong(ground + v3(0, 0, 9.5), v3(0.12, 0, 1)), "signed", once(actor))
	local eye = ground + v3(3.2, 2.4, 17.6)
	scene:look("behind", eye, ground + v3(0.7, 3.4, 6), 52)
	scene:look("behind", eye, ground + v3(0.7, 4, 6), 50, THROWN, STYLE.Quad)
	Moves.till(stage, THROWN)
	local top = post(stage, ground)
	scene:look("behind", eye, ground + v3(0.4, 9.2, 3), 50, 0.18, STYLE.Quad)
	Moves.till(stage, SNAP)
	Audio.play("shade.snap", 1.25)
	Effects.burst(actor.model.LeftHand.Position + up * 0.4, "star", stage.color, 1, 0.2)
	task.wait(0.07)
	scene:look("behind", ground + v3(2.6, 2.5, 19.6), ground + v3(0.4, 4.6, 4), 55)
	scene:look("behind", ground + v3(1.8, 3.1, 17.8), ground + v3(0.1, 4.5, 7), 50, 2, STYLE.Sine)
	deliver(stage, ground, top)

	-- It comes back to her, signed, while the storm still rages behind her
	local falls, seen = 0.5, 1.1
	Moves.till(stage, BACK - falls)
	scene:look("behind", ground + v3(1.3, 4, 15.8), ground + v3(0.1, 5, 9), 44, falls, STYLE.Quad)
	local hand = actor.model.LeftHand
	letter(function(t)
		local s = math.min(1, t * seen / falls)
		local place = hand.Position + v3(-0.1, 0.7, 0.1)
		return place + (top - place) * v3(1, 0.7, 1) * (1 - s) + v3(1.2 * math.sin(s * 9) * (1 - s), 0, 0), 1.5 - 0.6 * s, 0.5 * math.sin(s * 9) * (1 - s) + 0.1
	end, seen)
	task.delay(falls, Audio.play, "post.catch")
	Moves.till(stage, 2.05)
end

---- The same with the films off, right after a cut-in. ready: what she does behind it

Juno.quick = { ready = {} }

function Juno.quick.ready.ultimate(stage) stage.unit.actor:play("marks", true) end

function Juno.quick.ultimate(stage)
	local scene, unit, ground = stage.scene, stage.unit, FilmKit.middle(stage.foes)
	local actor = unit.actor
	stage.wordless = true
	stage.began = os.clock()

	-- One camera for all of it: she goes through the row from the left to the right, faster than it can follow
	local last = unit.spot.Position + up * 3
	for _, i in { 1, 2, 4 } do
		last = halt(stage, i, last, function()
			if i == 1 then scene:pan("behind", { ground + v3(-1.6, 2.3, 17), ground + v3(-3, 4, 2), 56 }, { ground + v3(0, 2.5, 19.5), ground + v3(0.4, 5, 5), 54 }, 0.8, STYLE.Quad) end
		end)
		task.wait(0.06)
	end
	echo(actor, stage.deep, 0.3)
	local spot = ground + v3(-2.1, 0, 9.5) -- where she hides none of them
	FilmKit.place(stage, CFrame.lookAlong(spot, v3(0.12, 0, 1)), "signed", once(actor))
	actor:skip(THROWN - 0.06)
	local line = spot + up * 2 - last
	Strokes.slit(function() return Strokes.along(last + line / 2, line) end, stage.color, line.Magnitude, 0.3, 0.2, { hang = 0.3 })
	local top = post(stage, ground)
	task.wait(SNAP - THROWN)
	Audio.play("shade.snap", 1.25)
	task.wait(0.05)
	deliver(stage, ground, top, not stage.last and function() -- she is gone before one hears the thunder
		echo(actor, stage.deep, 0.3)
		Strokes.slit(function() return CFrame.new(spot + up * 24) * CFrame.Angles(0, 0, math.pi / 2) end, stage.color, 48, 0.5, 0.35)
		Audio.play("dash", 1.2)
		scene:hide(unit, true)
	end)
	Moves.till(stage, 1.63)
	if not stage.last then FilmKit.home(stage) end
end

local rgb = Color3.fromRGB
Juno.doubles = { rgb(170, 112, 240), rgb(150, 90, 232), rgb(130, 66, 222), rgb(112, 50, 206), rgb(94, 38, 186) } -- paler ones look like cut out of paper

return Juno
