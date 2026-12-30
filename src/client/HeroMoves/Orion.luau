-- How Orion fights: he doesn't. He tells the night what to do.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Acts = require(ReplicatedStorage.Shared.Data.Acts)
local Images = require(ReplicatedStorage.Shared.Data.Images)
local Outline = require(ReplicatedStorage.Shared.Outline)
local Audio = require(script.Parent.Parent.Audio)
local CameraRig = require(script.Parent.Parent.CameraRig)
local Constellation = require(script.Parent.Parent.Constellation)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local ImpactFrames = require(script.Parent.Parent.ImpactFrames)
local KingsNight = require(script.Parent.Parent.KingsNight)
local Moves = require(script.Parent.Parent.Moves)
local ScreenFx = require(script.Parent.Parent.ScreenFx)
local Strokes = require(script.Parent.Parent.Strokes)
local Surfaces = require(script.Parent.Parent.Surfaces)
local World = require(script.Parent.Parent.World)

local Orion = {}

local up, v3 = Vector3.yAxis, Vector3.new
local STYLE = Enum.EasingStyle
local WHITE = Color3.new(1, 1, 1)
local STONE = Color3.fromRGB(96, 90, 142) -- of the floor
local EDGE = Color3.fromRGB(206, 188, 255) -- the light on the edges of pieces of it
local PETAL = Color3.fromRGB(236, 150, 206) -- of those that lie on it
local SHADE, INK = Color3.fromRGB(16, 10, 44), Color3.fromRGB(8, 6, 30)

---- Falling Star

-- His star, as large as he wants it: a copy that he can put somewhere for some seconds. Returns a function(place, size), with
-- size in times of the one he carries, and the copy.
local function planet(stage, seconds)
	local weapon = stage.unit.actor.model.Weapon
	local ball, whole = weapon:Clone(), stage.unit.actor.whole
	for _, thing in ball:GetChildren() do
		if not thing:IsA("SurfaceAppearance") then thing:Destroy() end
	end
	ball.Anchored, ball.LocalTransparencyModifier = true, 0
	ball.Parent = Effects.makePart(CFrame.new(), Vector3.one)
	Outline(ball)
	Effects.expire(ball.Parent, seconds)
	return function(place, size) ball.Size, ball.CFrame = whole * size, place end, ball
end

function Orion.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	Moves.show(stage, "basic", { v3(1.9, 4.2, -5.6), v3(-0.9, 4.2, 0), 46 }, { v3(2.3, 3.5, -6.2), v3(-0.8, 5.5, 0), 53 }, 0.3)
	-- Only a glint is left of his star in the sky, and out of that grows a world, as large as a house. It takes the light from him, he has
	-- it on his fingertips for a moment, and it comes along with his hand
	Moves.till(stage, 0.28)
	local GROWS, SHADE_FIRST, FALL, GONE = 0.17, 0.1, 0.12, 0.13
	local LONGEST = 1.4 -- if nobody lets it go
	local put, ball = planet(stage, GROWS + LONGEST)
	local sky, lens = unit.spot * v3(-17, 25.5, 23), unit.spot * v3(2.3, 3.5, -6.2)
	World.eclipse(0.9, 0.12, GROWS + 0.3, 0.25)
	Audio.play("star.descend", 1.15, 0.6)
	Effects.animate(GROWS, function(t)
		local grown = TweenService:GetValue(math.min(1, t / 0.65), STYLE.Back, Enum.EasingDirection.Out)
		put(CFrame.new(sky:Lerp(lens, 0.3 * math.max(0, t - 0.6) ^ 2 / 0.16)) * CFrame.Angles(0.35, 2 * t, -0.3), 12 * math.max(0.02, grown))
	end)
	Moves.till(stage, 0.45)

	-- First its shadow is on them, and then it falls
	local place, outer = Moves.around(stage)
	local actor, size = main.actor, main.actor.size or 1
	local wide = 3 * main.height / 6 -- radius
	local shade, labels = Effects.picture(CFrame.new(main.ground + up * 0.14) * CFrame.Angles(math.pi / 2, 0, 0), 1, Images.glow, SHADE, 1, SHADE_FIRST + FALL + 0.3)
	if not main.fallen then actor:play("brace", true) end
	Effects.tint(actor.outline, SHADE, 0.35, SHADE_FIRST + FALL)
	scene:pan("behind", { place(4.6, 1.8, 16.4), place(-1.4, 9, 0), 60 }, { place(3.4, 1.7, 15), place(-1.1, 6.4, 0), 57 }, SHADE_FIRST + FALL + 0.02, STYLE.Quad)
	scene:unlabel() -- until the next cut: the plate would hang right on the world
	Audio.play("star.planet")

	local function back() -- what it lies on: between the shoulders and the head of whoever carries it, wherever that is now
		return actor:where("Chest"):Lerp(actor:where("Head"), 0.55) + up * (wide * 0.94 + 0.8 * size)
	end
	local landed, free, leaves
	task.spawn(Effects.animate, LONGEST, function(t)
		local time = t * LONGEST
		if leaves and time > leaves + GONE then return end
		local dark = math.clamp(time / SHADE_FIRST, 0, 1)
		shade.Size, labels[1].ImageTransparency, labels[2].ImageTransparency = v3(1, 1, 0) * wide * (1.4 + 2 * dark) + v3(0, 0, 0.05), 1 - 0.8 * dark, 1 - 0.8 * dark
		if free and not leaves then -- it jumps off, and what was under it can breathe again
			leaves = time
			Audio.play("star.pass", 0.8)
			Effects.dustRing(main.ground, main.height * 0.8, 0.5, 8, stage.deep:Lerp(WHITE, 0.25))
		end
		local x, gone = math.clamp((time - SHADE_FIRST) / FALL, 0, 1), leaves and math.min(1, (time - leaves) / GONE) or 0
		local spot = back()
		if x < 1 then spot += v3(-4.5 * outer, 26, -4) * (1 - x) end
		put(CFrame.new(spot + up * 24 * gone * gone) * CFrame.Angles(0.35, 3 * time + 11 * math.max(0, time - SHADE_FIRST - FALL), -0.3 * outer), wide / 0.72 * (1 - 0.4 * gone))
		landed = x >= 1
	end)
	for i = 1, 3 do -- the air it falls through
		local side = v3(math.cos(i * 2.1), 0, math.sin(i * 2.1)) * wide * 0.9
		task.delay(SHADE_FIRST, Strokes.slit, function() return Strokes.along(ball.Position + side + up * (wide + 3), v3(4.5 * outer, -26, 4)) end, stage.color, 11, 0.3, 0.2, { hang = 0.6 })
	end
	repeat RunService.PreRender:Wait() until landed

	-- Whoever it hits is on hands and knees in the same moment
	if not main.fallen then
		actor:play("bears")
		actor:skip(0.1)
	end
	Audio.play("star.crash")
	ImpactFrames.play(stage, main.ground + up * main.height * 0.5, { pattern = "drop", looks = { "dark" }, struck = { main }, things = { [ball] = "light" } })
	Strokes.crack(main.ground, "Gem", stage.color, 9, 1.2)
	Effects.slabs(main.ground, 6, main.height * 0.62, 2, 0.24)
	Effects.dustRing(main.ground, main.height * 0.9, 0.7, 8, stage.deep:Lerp(WHITE, 0.25))
	FilmKit.shake(1.2)
	stage.encore = true
	main.tells = back() + v3(1.7 * wide + 0.5, 0.2 * wide, 0) -- the number is beside the world, not on it
	CameraRig.atCut(function() main.tells = nil end)
	task.defer(function()
		if not main.fallen then actor:skip(0.1) end -- they are down already
	end)
	main.unlit = true -- they were a dark shape in the picture before\n	Moves.blow(stage, 0.04, 0.01, "bears")\n	main.unlit = nil
	if stage.last then
		free = true
		return
	end
	-- It doesn't lie still there: it turns on, and just when they try to get up under it, it presses once more and jumps off
	Audio.play("stone.grind")
	task.wait(0.07)
	if not main.fallen then
		actor:play("bears")
		actor:skip(0.03)
	end
	FilmKit.shake(0.7)
	Strokes.crack(main.ground, "Gem", stage.color, 12, 0.9)
	for i = 0, 2 do task.delay(0.03 * i, Effects.burst, main.ground + v3((i - 1) * wide * 0.7, 0.4, 1), "puff", stage.deep, 2, 0.5, -1) end
	task.wait(0.09)
	free = true
	task.wait(0.14)

	-- It flies in behind him, with a trail, and is over his hand before he has opened his eyes
	local spot = unit.spot
	unit.actor:play("takes", true, true)
	FilmKit.settle()
	scene:look("front", spot * v3(2.4, 4.8, -5.8), spot * v3(-0.8, 4.7, 0), 43)
	scene:look("front", spot * v3(1.8, 4.8, -4.9), spot * v3(-0.8, 4.75, 0), 41, 0.6, STYLE.Quad)
	scene:alone(unit)
	Audio.play("star.pass")
	local from, over, to = v3(3.3, 5.8, 3.2), v3(0.6, 8.7, 3), v3(-2.3, 5.2, 1) -- over his head, behind him
	local function path(s) return spot * from:Lerp(over, s):Lerp(over:Lerp(to, s), s) end
	Strokes.ribbon(path, stage.color, 0.42, 0.28, { long = 0.6, clear = 0.15, glow = 0.5, heart = stage.color:Lerp(WHITE, 0.7) })
	task.wait(0.26)
	scene:cameraBack()
	unit.actor:rest(0.25)
end

-- He writes into the air between himself and whoever looks at him: a line goes along with the tip of a finger, and at every corner a
-- star stays. act: what he does it with, which says when he is at which corner. began: when he has started with that. thin: how wide the
-- line is, big and small: the stars, by turns. closes: whether it ends where it began. Returns a table: the figure, its stars and lines
-- so far, and the lamp at his finger.
local function write(stage, act, side, began, thin, big, small, closes)
	local hand, corners = stage.unit.actor.model[side .. "Hand"], stage.unit.actor.acts[act].corners
	local last, before = hand:FindFirstChild(side .. "HandIndex3", true), hand:FindFirstChild(side .. "HandIndex2", true) -- joints of that finger
	local function tip() return last.WorldPosition + (last.WorldPosition - before.WorldPosition) * 1.2 end
	local lamp = Instance.new("PointLight")
	local sign = { figure = Constellation.new(stage.color, 1.4, CFrame.new(), thin), stars = {}, lines = {}, lamp = lamp }
	lamp.Color, lamp.Brightness, lamp.Range = stage.color:Lerp(WHITE, 0.5), 3, 10
	lamp.Parent = last
	Effects.untilCut(lamp)
	task.spawn(function()
		local line
		for i, at in corners do
			while os.clock() - began < at do
				if line then line.to = tip() end
				RunService.PreRender:Wait()
			end
			local place = tip()
			if line then line.to = place end
			sign.stars[i] = sign.figure:star(place, i % 2 == 0 and big or small)
			Audio.play("star.point", Audio.tone(i - 1))
			if i < #corners then
				line = sign.figure:line(place, place, nil, 0.01)
				sign.lines[i] = line
			elseif closes then
				sign.figure:line(place, sign.stars[1].at, nil, 0.1)
			end
		end
		sign.figure:flare()
		Audio.play("star.figure")
	end)
	return sign
end

---- Constellation Ward

-- The ribs of his dome: on which side of the team each of them comes down, in degrees (90 is behind them), and how far down its
-- two stars are, as a share. In front there are only the ends of it, so that nothing hides a face.
local RIBS = { { -14, 0.4, 0.74 }, { 14, 0.3, 0.66 }, { 42, 0.42, 0.72 }, { 72, 0.34, 0.62 }, { 106, 0.4, 0.7 }, { 138, 0.3, 0.64 }, { 166, 0.42, 0.72 }, { 194, 0.34, 0.7 } }
local DEEP, HIGH_UP = 4.8, 8.7 -- studs that it reaches behind them, and how high its peak is
local FALLS = 0.12 -- seconds from one star of a rib to the next
local STANDS, THINS = 0.86, 0.16 -- seconds from its first line until it goes, and how long that takes
local CLOTH = { Color3.fromRGB(34, 22, 104), Color3.fromRGB(104, 74, 230) } -- between the ribs, at its peak and on the ground

-- A piece of the night between two ribs, from the edge above it to the one below. high: how high its two edges are, as shares.
-- Returns the beam that it is made of.
local function cloth(holder, above, below, high)
	local beam, ends = Instance.new("Beam"), {}
	local way = below[1] + below[2] - above[1] - above[2]
	for i, edge in { above, below } do
		local wide = edge[2] - edge[1]
		ends[i] = Instance.new("Attachment")
		ends[i].CFrame = CFrame.fromMatrix((edge[1] + edge[2]) / 2, way.Unit, way:Cross(below[2] - below[1]):Cross(way).Unit)
		ends[i].Parent = holder
		beam["Width" .. i - 1] = wide.Magnitude
	end
	beam.Attachment0, beam.Attachment1, beam.FaceCamera, beam.Segments, beam.ZOffset = ends[1], ends[2], false, 2, -0.6
	beam.LightInfluence, beam.LightEmission, beam.Transparency = 0, 0, NumberSequence.new(1)
	beam.Color = ColorSequence.new(CLOTH[2]:Lerp(CLOTH[1], high[1]), CLOTH[2]:Lerp(CLOTH[1], high[2]))
	beam.Parent = holder
	return beam
end

-- A place on a rib. share: how much of the way it is from the peak to the ground. Returns how high that is, too, as a share.
local function onRib(peak, floor, wide, rib, share)
	local angle, out, high = math.rad(rib[1]), math.sin(share * math.pi / 2), math.cos(share * math.pi / 2)
	return v3(peak.X + math.cos(angle) * wide * out, floor + 0.1 + (peak.Y - floor) * high, peak.Z + math.sin(angle) * DEEP * out), high
end

-- It runs from its peak to the ground around the middle of the team, star after star and as fast as his arm comes down, and between
-- its lines there is night. wide: how far to each side.
local function dome(stage, peak, middle, wide)
	local figure = Constellation.new(stage.color, STANDS + 0.4, CFrame.new(), 0.045)
	local holder, pieces = Effects.makePart(CFrame.new(), Vector3.one, STANDS + THINS + 0.1), {}
	local before
	figure:star(peak, 6)
	for i, rib in RIBS do
		local joints, high = { peak }, { 1 }
		for k, share in { rib[2], rib[3], 1 } do joints[k + 1], high[k + 1] = onRib(peak, middle.Y, wide, rib, share) end
		for k = 2, 4 do
			local born = (k - 2) * FALLS + i % 3 * 0.02
			figure:line(joints[k - 1], joints[k], born, FALLS)
			figure:star(joints[k], k == 4 and 2.2 or 3.2, born + FALLS)
			if not before then continue end
			if (i + k) % 3 ~= 0 then figure:line(before[k], joints[k], born + FALLS, 0.08) end
			pieces[cloth(holder, { before[k - 1], joints[k - 1] }, { before[k], joints[k] }, { high[k - 1], high[k] })] = born + 0.04
		end
		before = joints
	end
	-- Light runs down over the cloth once, and then one hardly sees it
	task.spawn(Effects.animate, STANDS + THINS, function(t)
		local time = t * (STANDS + THINS)
		local gone = math.clamp((time - STANDS) / THINS, 0, 1)
		for beam, born in pieces do
			local since = time - born
			local light = math.clamp(1 - math.abs(since - 0.12) / 0.16, 0, 1)
			beam.Brightness = 1 + 2 * light
			beam.Transparency = NumberSequence.new(1 - (0.3 + 0.4 * light) * math.clamp(since / 0.1, 0, 1) * (1 - gone))
		end
	end)
	for i, box in { { 1.7, 0.5, 20 }, { 1.05, 0.34, 11 } } do -- its small stars: how wide and how high, as shares, and how many
		local high = (peak.Y - middle.Y) * box[2]
		local part = Effects.makePart(CFrame.new(peak.X, middle.Y + high * (i - 0.5) + 0.6, peak.Z + DEEP * (i == 1 and 0.72 or 0.5)), v3(wide * box[1], high, 0.6), STANDS + THINS + 0.1)
		local stars = Effects.emitter("sparkle", stage.color, 0.5)
		stars.Speed, stars.RotSpeed, stars.Lifetime = NumberRange.new(0), NumberRange.new(-20, 20), NumberRange.new(STANDS - 0.3, STANDS - 0.16)
		stars.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.6, 0.3), NumberSequenceKeypoint.new(0.5, 0.3, 0.1), NumberSequenceKeypoint.new(0.8, 0.6, 0.3), NumberSequenceKeypoint.new(1, 0) })
		stars.Parent = part
		task.delay(0.2 - 0.08 * i, stars.Emit, stars, box[3])
	end
	task.delay(STANDS, figure.out, figure, 0)
end

-- The others follow his finger with their eyes, and then they look up at what comes down around them. What somebody carries across
-- their body would be before their face when all of them are seen from the front, so it hangs down beside them.
local BESIDE = { right = { { 0.3, 0.34, -0.7, 0.16, 18, 0, 0, 0 } }, blade = { { 0.3, 0.12, -0.72, 0.66 } } }
local function marvels(ally, unit)
	local acts, way = ally.actor.acts, ally.spot.X < unit.spot.X and 1 or -1 -- to the side where he is
	if ally.form or not acts then return end
	local act = {
		to = 2, sway = 0.5, face = { { 0, "Calm" }, { 0.94, "Happy" } },
		hips = { { 0, 0, 0, 0, 5 * way, 0 }, { 0.86, 0, 0, 0, 4 * way, 0 }, { 1.06, 0, -0.07, 0, 0, -3 }, { 1.34, 0.05 * way, 0.02, 0, 4 * way, -3 }, { 1.74, -0.06 * way, -0.04, 0, -4 * way, -2 }, { 2, -0.05 * way, 0, 0, -3 * way, -2 } },
		chest = { { 0, 7 * way, -1 }, { 0.86, 6 * way, -3 }, { 1.04, 0, -10 }, { 1.36, 5 * way, -9 }, { 1.74, -6 * way, -9 }, { 2, -5 * way, -7 } },
		head = { { 0, 30 * way, 0 }, { 0.42, 32 * way, -2 }, { 0.62, 28 * way, -9 }, { 0.86, 22 * way, -14 }, { 1.04, 3 * way, -24 }, { 1.3, 16 * way, -23, 3 }, { 1.5, 14 * way, -21, 3 }, { 1.74, -14 * way, -22, -3 }, { 2, -10 * way, -18, -3 } },
	}
	if acts.idle.blade and acts.idle.blade[1][2] < -0.3 then act.right, act.blade = BESIDE.right, BESIDE.blade end
	ally.actor:play(Acts.fill(act, acts.idle), false, true)
end

-- Where they stand meanwhile: nearly as close together as when he got ready for this, and he at their end, a step in front of them and
-- a bit farther off, so that neither his hand nor his star hides who is next to him.
local APART, AHEAD, OFF = 3.4, 1.4, 1
-- He writes this many stars. The last one becomes the peak, and the others go to these ribs, if the team is on his right.
local ONTO = { 7, 5, 4, 2 }

function Orion.skill(stage)
	local scene, unit = stage.scene, stage.unit
	local team = scene:standing(unit.side)
	local slot, middle, wide = table.find(team, unit), v3(scene.CENTER.X, unit.ground.Y, unit.ground.Z), ((#team - 1) * APART + OFF) / 2 + 2.5
	local side = slot <= #team / 2 and 1 or -1 -- where the others are, seen from him: 1 for right
	unit.front = nil
	table.remove(team, slot)
	-- Bram has his shield in his left hand and Tolly his drum in his right one. In the same gap one would hide the other
	table.sort(team, function(a, b) return a.def.id == "Bram" and b.def.id ~= "Bram" end)
	table.insert(team, side == 1 and 1 or #team + 1, unit)
	for i, ally in team do
		local x, own = (i - (#team + 1) / 2) * APART, ally == unit
		scene:put(ally, CFrame.new(middle + v3(x + OFF / 2 * (own and -side or side), 0, own and -AHEAD or 0)))
	end

	unit.actor:rest(0) -- his star is over his left hand again, whichever one he showed it on
	-- He writes it into the night with one finger, where nobody stands behind it, and the others look on
	Moves.present(stage, side == 1 and "skillLeft" or "skill", { v3(-1.6 * side, 3.7, -7), v3(-0.3 * side, 4.3, 0), 50 }, { v3(-2.5 * side, 4.2, -4.5), v3(-side, 5.75, 0), 50 }, 0.92)
	if scene.reunite then scene.reunite() end
	scene.light:dark(0.4) -- night comes to the sky and the ruins, and most of all his stars give light. It goes by itself
	World.eclipse(0.5, 0.6, 2.4)
	stage.answered = true
	for _, ally in team do
		if ally ~= unit then marvels(ally, unit) end
	end
	local sign = write(stage, "skill", side == 1 and "Left" or "Right", stage.began, 0.02, 1.05, 0.8)
	Moves.till(stage, 0.92)

	-- It flies up from his finger, and on the way it grows until all of them have room under it …
	local peak = middle + v3(0, HIGH_UP, 1.6)
	local from, goals = {}, { [#sign.stars] = peak }
	for i, star in sign.stars do
		from[i] = star.at
		goals[i] = goals[i] or onRib(peak, middle.Y, wide, RIBS[side == 1 and ONTO[i] or #RIBS + 1 - ONTO[i]], 0.38)
	end
	Audio.play("star.pass", 1.2)
	Effects.tween(sign.lamp, 0.4, { Brightness = 0 })
	scene:look("front", middle + v3(-1.2 * side, 3.9, -11.5), middle + v3(0.3 * side, 4.75, 0), 57, 0.44, STYLE.Quint)
	CameraRig.atCut(function() World.eclipse(0, 0.3, 0) end)
	Effects.animate(0.12, function(t)
		for i, star in sign.stars do star.at, star.size = from[i]:Lerp(goals[i], t * (2 - t)), 1 + 2.5 * t end
		for i, line in sign.lines do line.from, line.to = sign.stars[i].at, sign.stars[i + 1].at end
	end)
	sign.figure:out(0)

	-- … and with his arm it comes down around them like a tent
	Audio.play("star.mantle")
	dome(stage, peak, middle, wide)
	task.wait(0.34)
	for _, ally in stage.targets do
		scene:gleam(ally, stage.color)
		ally.tells = v3(ally.spot.X, peak.Y + 0.9, middle.Z) -- one row over the highest star: on the dome one couldn't read them
	end
	stage.land()
	task.wait(0.4)
	CameraRig.atCut(function()
		for _, ally in stage.targets do ally.tells = nil end
		for _, ally in team do
			if not ally.fallen then scene:put(ally, ally.home) end
		end
	end)
	scene:cameraBack()
	unit.actor:rest(0.4)
end

---- Event Horizon

-- The darkness in the sky over them: its radius, how far from the camera its middle is, and how high that is in degrees. It is so
-- large that one only sees its lower edge.
local WIDE, FAR, STEEP = 30, 46, 65
-- Stars beside it, which it draws out and winds around itself until they are in it: where on that edge, in degrees from its lowest
-- point, how far off it their ends are (the edge is 1), how long, how thick and how fast
local ARCS = {
	{ -58, 1.16, 34, 0.13, 30 }, { -40, 1.34, 24, 0.22, 38 }, { -22, 1.12, 30, 0.1, 34 }, { -8, 1.44, 20, 0.17, 44 }, { 6, 1.22, 28, 0.24, 36 },
	{ 22, 1.1, 32, 0.12, 30 }, { 34, 1.38, 22, 0.15, 42 }, { 50, 1.18, 30, 0.2, 32 }, { 64, 1.3, 26, 0.14, 38 },
}
-- All light that it swallows runs around it once more, in a band as wide as somebody's arm: from the outside in a glow, gold, his violet
-- and white. The last one is darkness and covers the edge of the ball, which has corners at this size. How far out the middle of each
-- is and how wide, in degrees, its colour (or how white his is, or false), how clear, how much light it adds and how bright. soft: it
-- has no edges, runs: it is made of streaks, so many of them a second
local GOLD = Color3.fromRGB(255, 176, 84)
local RIM = {
	{ 4.2, 17, 0, 0.55, 0.9, 1.1, soft = true }, { 4.6, 6.4, GOLD, 0, 0.4, 1.6, soft = true }, { 2.5, 5.4, 0, 0, 0.5, 1.9, soft = true }, { 3.5, 4.8, 0.6, 0, 0.9, 1.6, runs = 1.7 },
	{ 0.8, 2.8, 0.75, 0, 0.6, 2.2, soft = true }, { 0.2, 0.6, 0.92, 0, 0.2, 2.4 }, { -1.55, 3.2, false, 0, 0, 1 },
}
local PIECES, PIECE = 4, 46 -- how many pieces it has where one can see it, and how long each is, in degrees
local BEFORE, BEYOND = 29, 70 -- studs from the camera: its edge, before the ball, and the stars, behind it

-- It comes down out of the sky, over a place, for some seconds. Returns what it draws in: a place just behind its edge.
local function abyss(stage, eye, middle, seconds)
	local holder = Effects.makePart(CFrame.new(middle), Vector3.one, seconds)
	local function part(class, props)
		local thing = Instance.new(class)
		for key, value in props do thing[key] = value end
		thing.Parent = holder
		return thing
	end
	local ball = part("Part", {
		Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Color = Color3.new(),
		Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false,
	})
	local function bow(props) -- a line that will be bent around its middle
		local ends = { part("Attachment", {}), part("Attachment", {}) }
		local beam = part("Beam", { Attachment0 = ends[1], Attachment1 = ends[2], FaceCamera = true, LightInfluence = 0 })
		for key, value in props do beam[key] = value end
		return { beam = beam, ends = ends }
	end
	local arcs, rim = {}, {}
	for i in ARCS do
		arcs[i] = bow({ Segments = 16, LightEmission = 0.6, Brightness = 2, ZOffset = 1, Color = ColorSequence.new(stage.color, stage.color:Lerp(WHITE, 0.7)), Transparency = NumberSequence.new(0.9, 0), Width0 = 0 })
	end
	for i, row in RIM do
		local tint = type(row[3]) == "number" and Effects.neon(stage.color:Lerp(WHITE, row[3])) or row[3] or Color3.new()
		for k = 1, PIECES do
			local piece = bow({ Segments = 24, LightEmission = row[5], Brightness = row[6], ZOffset = i * 0.2, Color = ColorSequence.new(tint) })
			if row.soft then -- only the middle of a round glow, stretched over all of it
				piece.beam.Texture, piece.beam.TextureMode, piece.beam.TextureLength, piece.beam.TextureSpeed = Images.glow, Enum.TextureMode.Stretch, 0.06, 0
				piece.beam:SetTextureOffset(0.47)
			elseif row.runs then
				piece.beam.Texture, piece.beam.TextureMode, piece.beam.TextureLength, piece.beam.TextureSpeed = Images.streak, Enum.TextureMode.Wrap, 7, row.runs
			end
			piece.row, piece.first = row, (k - 1 - PIECES / 2) * PIECE
			table.insert(rim, piece)
		end
	end
	-- Its light lies on the heads and shoulders of those below it, and along the lines around them
	for x, tint in { [-7] = GOLD:Lerp(WHITE, 0.3), [6] = stage.color:Lerp(WHITE, 0.4) } do
		local lamp = Instance.new("PointLight")
		lamp.Color, lamp.Brightness, lamp.Range = tint, 0, 24
		lamp.Parent = part("Attachment", { Position = v3(x, 13, 6) })
		Effects.tween(lamp, 0.3, { Brightness = 3 })
	end
	for _, at in { 0.12, 0.46 } do
		task.delay(at, function()
			if Effects.lit then Effects.lit(middle + up * 9, stage.color:Lerp(GOLD, 0.35), 26, 0.45) end
		end)
	end
	local flat = ((middle - eye) * v3(1, 0, 1)).Unit
	local function heart(steep) return eye + (flat * math.cos(math.rad(steep)) + up * math.sin(math.rad(steep))) * FAR end
	local function thick(angle) return 0.3 + 0.7 * math.cos(math.rad(angle * 0.8)) ^ 2 end -- of the band, which is widest at its lowest point
	task.spawn(Effects.animate, seconds, function(t)
		local time, seen = t * seconds, workspace.CurrentCamera.CFrame.Position
		local at = heart(STEEP + 34 * (1 - TweenService:GetValue(math.min(1, time / 0.26), STYLE.Quint, Enum.EasingDirection.Out)) - 4 * t)
		local way, far = (at - seen).Unit, (at - seen).Magnitude
		local edge = math.asin(WIDE / far) -- the angle under which one sees its radius
		ball.Size, ball.CFrame = Vector3.one * 2 * WIDE, CFrame.new(at)
		local right = way:Cross(up).Unit
		local over = right:Cross(way)
		-- From one angle to another (0 is its lowest point), so far off its middle at both ends, all in degrees and seen from the camera
		local function bend(line, first, last, begins, ends, studs)
			local long = math.rad(last - first)
			for k, angle in { math.rad(first), math.rad(last) } do
				local open = math.rad(k == 1 and begins or ends)
				local out, along = right * math.sin(angle) - over * math.cos(angle), right * math.cos(angle) + over * math.sin(angle)
				local off = out * math.cos(open) - way * math.sin(open)
				local tangent = (along * math.sin(open) + off * math.rad(ends - begins) / long).Unit
				line.ends[k].WorldCFrame = CFrame.fromMatrix(seen + (way * math.cos(open) + out * math.sin(open)) * studs, tangent, out)
				line.beam["CurveSize" .. k - 1] = studs * math.sin(open) * 4 / 3 * math.tan(long / 4)
			end
		end
		local wide = math.deg(edge)
		for _, piece in rim do
			local row, last = piece.row, piece.first + PIECE
			local studs, begins, ends = math.rad(row[2]) * BEFORE, thick(piece.first), thick(last)
			if not row[3] then begins, ends = 1, 1 end
			bend(piece, piece.first, last, wide + row[1] * begins, wide + row[1] * ends, BEFORE)
			piece.beam.Width0, piece.beam.Width1 = studs * begins, studs * ends
			if row[3] then -- its light is brightest on one side, and that side runs around it
				local points = {}
				for k = 0, 4 do
					local off = math.rad(piece.first + PIECE * k / 4 - (-52 + 115 * time))
					points[k + 1] = NumberSequenceKeypoint.new(k / 4, 1 - (1 - row[4]) * (0.45 + 0.55 * math.max(0, math.cos(off)) ^ 2))
				end
				piece.beam.Transparency = NumberSequence.new(points)
			end
		end
		for i, arc in ARCS do
			local head = arc[1] + arc[5] * time
			bend(arcs[i], head - arc[3] * math.min(1, 0.2 + time / 0.4), head, wide * arc[2], wide * (1 + 0.24 * (arc[2] - 1)), BEYOND)
			arcs[i].beam.Width1 = arc[4] * 2.4 * math.min(1, time / 0.2)
		end
	end)
	return heart(STEEP) - up * WIDE * 0.86
end

-- A piece that has broken out of the floor: a plate with a golden line in it, whose edges are teeth of different lengths. wide: in
-- studs. Returns a function(place, size) that puts it somewhere, and what it hangs in.
local LINE = Color3.fromRGB(255, 196, 96)
local FLAGS = { 2.1, 0.8, 1.4 } -- how wide they are
local TEETH = { { 1, 0.62, 0.34, 0.19 }, { 1, 0.38, 0.2, -0.31 }, { -1, 0.45, 0.4, -0.27 }, { -1, 0.55, 0.16, 0.22 } } -- side, how long, how far out, where along it
local ENDS = { { 1, 0.5, 0.3, 0.2 }, { 1, 0.42, 0.18, -0.26 }, { -1, 0.6, 0.34, -0.16 }, { -1, 0.3, 0.2, 0.33 } } -- the same for the two short sides
local function flag(wide, i, seconds)
	local holder, parts = Effects.makePart(CFrame.new(), Vector3.one, seconds), {}
	local long, thick = wide * (1.05 + 0.12 * (i % 3)), 0.2 + 0.08 * wide
	local function piece(class, size, place, color, glows)
		local part = Instance.new(class)
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
		part.Material, part.Color = glows and Enum.Material.Neon or Surfaces.STONE, color
		part.Parent = holder
		table.insert(parts, { part = part, size = size, place = place })
	end
	local stone = STONE:Lerp(WHITE, 0.06 * (i % 3))
	piece("Part", v3(wide, thick, long), CFrame.new(), stone)
	-- Wedges that lie on their side: the right corner of each is at the plate. edge: how long that side of the plate is, deep: how far away
	local function jagged(teeth, turn, edge, deep)
		for k, tooth in teeth do
			local side, along, out, at = table.unpack(tooth)
			if wide < 1 and k % 2 == 0 then continue end
			local flip = (k + i) % 2 == 0 and 1 or -1
			local right, back = v3(0, flip * side, 0), v3(-side, 0, 0)
			piece("WedgePart", v3(thick, along * edge, out * wide), turn * CFrame.fromMatrix(v3(side * (deep + out * wide) / 2, 0, at * edge), right, back:Cross(right), back), stone)
		end
	end
	jagged(TEETH, CFrame.identity, long, wide)
	jagged(ENDS, CFrame.Angles(0, math.pi / 2, 0), wide, long)
	piece("Part", v3(wide * 0.09, thick * 1.08, long * 0.98), CFrame.new(wide * 0.17, 0, 0) * CFrame.Angles(0, 0.09, 0), Effects.neon(LINE), true)
	return function(place, size)
		for _, one in parts do one.part.Size, one.part.CFrame = one.size * size, place * (one.place.Rotation + one.place.Position * size) end
	end, holder
end

-- Something is drawn into it from a place, on a way that winds around the middle once. Returns where it is after a share of that.
local function whirled(from, middle, into, turns)
	local off = from - middle
	return function(share)
		local s = share * share * (1.6 - 0.6 * share)
		local spun = CFrame.Angles(0, turns * 2 * math.pi * share, 0) * (off * v3(1, 0, 1)) * (1 - s)
		return middle:Lerp(into, s) * v3(1, 0, 1) + spun + up * (from.Y + (into.Y - from.Y) * s)
	end
end

function Orion.special(stage)
	local scene, unit = stage.scene, stage.unit
	-- The world floats before his face, and his fingers close around it until nothing is left. What runs out of his fist is night
	ScreenFx.nameplate(unit.def, stage.name, 0.22)
	Audio.play("flourish")
	local place = Moves.show(stage, "special", { v3(2.7, 4.9, -6.2), v3(-0.5, 4.7, 0), 45 }, { v3(2.2, 5, -5.4), v3(-0.45, 4.9, -0.3), 43 }, 0.28)
	World.eclipse(0.6, 0.3, 0.6)
	Moves.till(stage, 0.28)
	scene:look("front", place(1.3, 5.05, -3.8), place(-0.36, 5.05, -0.5), 38, 0.2, STYLE.Quad)
	Moves.till(stage, 0.48)
	Audio.play("star.hole")
	ScreenFx.swallow(INK, unit.actor.model.LeftHand.Position, 0.12, 0.05)

	-- It is open somewhere else: in the sky over them, and everything falls up in one large whirl
	local HOLDS, PICTURES = 0.8, 0.14
	local middle = FilmKit.middle(stage.targets)
	local eye = middle + v3(-7, 1.6, 12.6)
	scene:look("behind", middle + v3(-9.4, 1.3, 16.6), middle + v3(1.2, 6.6, 0), 60)
	scene:look("behind", eye, middle + v3(1.6, 8.8, 0), 62, HOLDS, STYLE.Sine)
	scene:unlabel()
	World.eclipse(1.1, 0, HOLDS + PICTURES, 0.35)
	World.clear(true)
	CameraRig.atCut(function() World.clear(scene.veil ~= nil) end)
	local into = abyss(stage, eye, middle, HOLDS + PICTURES)
	FilmKit.shake(0.7)
	for i = 1, 5 do -- light and dust, all of it behind them
		local angle = math.rad(150 + 40 * i)
		local way = whirled(middle + v3(math.cos(angle) * 14, 0.6, math.sin(angle) * 8 - 2), middle, into, 0.45)
		task.delay(i % 3 * 0.09, Strokes.ribbon, way, i % 2 == 0 and stage.color or stage.deep:Lerp(stage.color, 0.4), 0.3 + 0.12 * (i % 3), 0.66, { long = 0.5, clear = 0.2 })
	end
	local pieces = Effects.makePart(CFrame.new(middle), Vector3.one, HOLDS + PICTURES + 0.2)
	local stones = Instance.new("Model")
	stones.Parent = pieces
	Surfaces.edge(stones, EDGE, 0.25)
	for i = 1, 16 do -- pieces of the floor, and petals that lay on it
		local angle, petal = i * 2.4, i % 2 == 0
		local way = whirled(middle + v3(math.cos(angle) * (7 + i % 5 * 1.4), 0.2, math.sin(angle) * (4 + i % 4)), middle, into, 0.55 + 0.1 * (i % 4))
		local spin, late = CFrame.Angles(i, i * 2, 0), 0.03 + i * 0.026
		local put, thing
		if petal then
			thing = Effects.makePart(CFrame.new(way(0)), Vector3.one)
			thing.Transparency, thing.Material, thing.Color = 0, Enum.Material.SmoothPlastic, PETAL
			put = function(spot, size) thing.Size, thing.CFrame = v3(0.5, 0.06, 0.34) * size, spot end
		else -- they lie in the floor, and tilt out of it
			spin = CFrame.Angles(0, i, 0)
			put, thing = flag(FLAGS[i % #FLAGS + 1], i, late + 1)
			thing.Parent = stones
		end
		put(CFrame.new(way(0)) * spin, 1)
		task.delay(late, Effects.animate, 0.62, function(t)
			local turn = petal and CFrame.Angles(5 * t, 3 * t, 0) or CFrame.Angles(3.4 * t, 1.6 * t, (i % 3 - 1) * 2 * t)
			put(CFrame.new(way(t)) * turn * spin, 1 - 0.6 * t ^ 3)
			if t >= 1 then thing:Destroy() end
		end)
	end
	for i, foe in stage.targets do
		local late = 0.05 + i % 3 * 0.04
		task.delay(late, scene.loft, scene, foe, into, 5.4 - foe.height * 0.12, HOLDS + PICTURES - late - 0.02)
	end
	task.wait(HOLDS)

	-- Then it falls into itself, and what it held is let go
	Audio.play("star.collapse")
	ImpactFrames.play(stage, into, { pattern = "gather", looks = { "dark", "vivid" }, struck = stage.targets, view = { middle + v3(0.4, 2, 19.5), middle + v3(0, 7.4, 0), 58 } })
	scene:look("behind", middle + v3(-8.6, 1.9, 15), middle + v3(0.6, 4.2, -1), 60, 0.16, STYLE.Quad)
	task.wait(0.12)
	Audio.play("star.burst")
	Effects.dustRing(middle, 15, 0.9, 12, stage.deep:Lerp(WHITE, 0.3))
	FilmKit.shake(1.3)
	stage.encore = true
	for _, foe in stage.targets do foe.motion, foe.shove = "reel", 0 end
	stage.land()
	for _, foe in stage.targets do
		if not foe.fallen then foe.actor:skip(0.34) end -- they are on the ground already
	end
	task.wait(0.36)
	if stage.last then return end

	-- And when he opens his hand, it is there again. He has turned away already
	local spot = unit.spot
	unit.actor:play("opens", true, true)
	FilmKit.settle()
	scene:look("front", spot * v3(2, 4.8, -5.6), spot * v3(-0.7, 4.7, 0), 44)
	scene:look("front", spot * v3(1.5, 4.8, -5.4), spot * v3(-0.4, 4.9, 0), 43, 0.6, STYLE.Quad)
	scene:alone(unit)
	Audio.play("star.pass")
	task.wait(0.34)
	scene:cameraBack()
	unit.actor:rest(0.25)
end

---- Night of Kings

-- The crown of his night, all of it stars: how far it reaches, how high its band is, how many points it has, and how high the big and
-- the small ones are.
local REACH, BAND, POINTS, HIGH, LOW = 12.6, 2.4, 10, 9.6, 6.8
local SKY = 15.5 -- how high it is above the enemies until it comes down
local HORIZON = Color3.fromRGB(38, 27, 104) -- of his night, from which it gets dark upwards
local FINGER = v3(4.2, 0, 27) -- where he stands when he writes it, seen from the enemies

-- The crown, where at is the place of its foot, a function that returns a CFrame. size: 1 is the one for his enemies. stars: how big
-- they are. every: with it one point comes after the other, so many seconds later. Returns the figure, the tips of its points and
-- its lines as pairs of places, both seen from its foot. In front there is a gap between two of the points.
local function crown(color, seconds, at, size, stars, every)
	local figure, tips, lines = Constellation.new(color, seconds, at, 0.075 * size ^ 0.65), {}, {}
	local function corner(i, reach, height)
		local angle = math.rad(90 - 360 * i / POINTS)
		return v3(math.cos(angle) * reach, height, math.sin(angle) * reach) * size
	end
	for i = 0, POINTS - 1 do
		local big, born = i % 2 == 0, (every or 0) * i
		local tip, a, b = corner(i + 0.5, REACH * 1.14, big and HIGH or LOW), corner(i, REACH, BAND), corner(i + 1, REACH, BAND)
		for _, pair in { { corner(i, REACH, 0), corner(i + 1, REACH, 0) }, { a, b }, { a, tip }, { tip, b } } do
			figure:line(pair[1], pair[2], born)
			table.insert(lines, pair)
		end
		figure:star(a, 0.4 * stars, born)
		figure:star(tip, (big and 1 or 0.66) * stars, born)
		tips[i + 1] = tip
	end
	return figure, tips, lines
end

-- The one above his enemies. Returns a table: its figure, tips and lines, how high it is and how far it is turned.
local function heaven(stage, ground, every)
	local self = { high = SKY, turn = 0 }
	self.figure, self.tips, self.lines = crown(stage.color, 4, function() return CFrame.new(ground + up * self.high) * CFrame.Angles(0, self.turn, 0) end, 1, 7.6, every)
	for _, light in { { v3(0, 7, -5), 1.1 }, { v3(5, 8, 9), 1.5 } } do -- behind them, and from where one looks at them
		local lamp = Instance.new("PointLight")
		lamp.Color, lamp.Brightness, lamp.Range = stage.color:Lerp(WHITE, 0.25), light[2], 40
		lamp.Parent = self.figure:point(light[1])
	end
	return self
end

-- Darkness that hangs behind them until the next cut: the gate and the towers would be all that one looks at.
local function curtain(stage, place)
	local holder, beam = Effects.makePart(CFrame.new(place), Vector3.one), Instance.new("Beam")
	for i, high in { 34, -2 } do
		local edge = Instance.new("Attachment")
		edge.CFrame = CFrame.fromMatrix(up * high, -up, Vector3.xAxis)
		edge.Parent = holder
		beam["Attachment" .. i - 1], beam["Width" .. i - 1] = edge, 110
	end
	beam.FaceCamera, beam.Segments, beam.LightInfluence, beam.LightEmission = false, 6, 0, 0
	beam.Color, beam.Transparency = ColorSequence.new(INK, HORIZON:Lerp(INK, 0.4)), NumberSequence.new(0.5, 0.24)
	beam.Parent = holder
	Effects.untilCut(holder)
end

-- It comes down on them. The enemies of the night have to kneel.
local function crush(stage, ground, sky)
	local scene, foes = stage.scene, stage.foes
	Audio.play("swing.huge", 0.8)
	for i, tip in sky.tips do
		local spot = ground + tip * v3(1, 0, 1) + up * 17
		if i % 2 == 0 then Strokes.slit(function() return Strokes.along(spot, -up) end, stage.color, 24, 0.24, 0.3) end
	end
	Effects.animate(0.16, function(t) sky.high, sky.turn = SKY * (1 - t * t), sky.turn * (1 - t) end)
	sky.figure:flare()
	local lines = {}
	for i, pair in sky.lines do lines[i] = { ground + pair[1], ground + pair[2] } end
	ImpactFrames.play(stage, ground + up, { pattern = "drop", struck = foes, lines = lines, view = { ground + v3(-17, 6.4, 25), ground + v3(0, 4.6, 0), 56 } })

	-- Inside of it one sees them, on their knees. Behind them there is only night
	scene:pan("behind", { ground + v3(5.2, 3.5, 10.4), ground + v3(1.7, 3.2, 0), 61 }, { ground + v3(4.1, 2.6, 9.6), ground + v3(1.6, 3.2, 0), 60 }, 0.8, STYLE.Quad)
	curtain(stage, ground - Vector3.zAxis * 17)
	sky.figure:dim(0.4, 0.15)
	Effects.slabs(ground, 9, REACH, 1.9, 0.3)
	Effects.dustRing(ground, REACH, 0.8, 10, stage.deep:Lerp(WHITE, 0.2))
	for i = 1, 6 do -- stars that fall off it
		local angle = i * 1.05
		local out = v3(math.cos(angle), 0, -math.abs(math.sin(angle)))
		Strokes.toss("Star", "Gem", stage.color, 0.4 + 0.15 * (i % 3), ground + out * 11 + up * 5, ground + out * (15 + i % 3 * 3), 0.6 + 0.05 * (i % 4), { arc = 3 + i % 3 * 2, spin = 1.4 })
	end
	Audio.play("star.crush")
	FilmKit.shake(1.6)
	for _, foe in foes do foe.motion, foe.shove = "kneels", 0 end
	stage.land()
	for _, foe in foes do
		if not foe.fallen then foe.actor:skip(0.08) end
	end
end

-- His night stays with his team as a shield, which is seen once everything else is over.
local function shelter(stage)
	if stage.last then return end
	for _, ally in stage.allies do
		task.delay(0.1, Strokes.shell, ally.ground + up * 3.1, "Shell", stage.color, 3.15, 1)
	end
end


-- Where he stands when he gets his crown, seen from the middle of his enemies, and from how far before him one comes to him: from
-- behind them, where one sees him between two of them. The crown and the sleeves of a guardian would hide him then, so one begins in
-- front of all of them, and he stands in the wide gap beside it.
local function aisle(foes, ground)
	for _, foe in foes do
		if foe.bulk > 1 then return foe.ground.X - ground.X + 6.8, 9.6, 8.6 end
	end
	for _, x in { 4.3, -4.3, 0, 8, -8, 12 } do
		local free = true
		for _, foe in foes do free = free and (foe.fallen or math.abs(foe.ground.X - ground.X - x) > foe.wide * 0.5 + 0.8) end
		if free then return x, 7.6, 14.4 end
	end
	return 4.3, 7.6, 14.4
end

function Orion.ultimate(stage)
	local scene, foes = stage.scene, stage.foes
	local actor, ground = stage.unit.actor, FilmKit.middle(foes)

	-- His hand sinks, and all light goes out of the world with it
	task.delay(0.3, World.eclipse, 0.8, 0.6, 2)
	local night
	FilmKit.opening(stage, "commands", { night = { color = stage.color, deep = HORIZON }, behind = function()
		FilmKit.hang(stage, ground, INK, HORIZON, nil, function()
			night = KingsNight.new(stage.night, CFrame.new(ground + v3(4.5, 5, 14), ground + v3(4.5, 5, 99)), stage.color)
			night:kings({ { -27, 68 }, { 25, 74 } }, 0.4)
		end)
	end })

	-- From now on there are only his stars. He writes a crown with them, and sends it up to where it belongs
	local stand, began = CFrame.new(ground + FINGER), os.clock()
	FilmKit.place(stage, stand, "signs", function()
		FilmKit.night(stage, ground, INK, HORIZON, "cut")
		CameraRig.atCut(function()
			FilmKit.lamps(stage, stand, 1, 1.4)
			World.fade(0.6, 0)
		end)
	end)
	World.eclipse(0.3, 0, 1.4)
	scene:pan("behind", { stand * v3(0.35, 4.75, -7.7), stand * v3(0.95, 5.35, 0), 43 }, { stand * v3(0.8, 4.9, -5.5), stand * v3(1.05, 5.55, 0), 43 }, 1.05, STYLE.Sine)
	local sign = write(stage, "signs", "Right", began, 0.015, 0.95, 0.55, true)
	task.wait(0.9 - (os.clock() - began))
	Audio.play("star.pass", 1.2)
	Effects.animate(0.14, function(t) sign.figure.place = CFrame.new(up * 8 * t * t) end)

	-- There it is as wide as all of them together. One sees it like they do: from the feet of whoever is next to the middle, with its
	-- points coming down on both sides
	local sky = heaven(stage, ground)
	CameraRig.atCut(function() World.fade(1, 0) end)
	local near = foes[1]
	for _, foe in foes do
		if math.abs(foe.ground.X - ground.X) < math.abs(near.ground.X - ground.X) then near = foe end
	end
	local x, z = (near.ground.X - ground.X) * 0.6 + 2.4, 5.4 + 3.4 * near.bulk
	scene:pan("behind", { ground + v3(x, 1.8, z + 0.8), ground + v3(x - 2.8, 16, -4), 78 }, { ground + v3(x, 1.8, z), ground + v3(x - 2.8, 9, -4), 78 }, 0.44, STYLE.Quad, Enum.EasingDirection.In)
	World.eclipse(0.5, 0, 3)
	FilmKit.brace(foes)
	Audio.play("star.descend")
	Effects.animate(0.2, function(t) sky.high, sky.turn = SKY + 16 * (1 - t) ^ 2, 0.5 * (1 - t) + 0.12 end)
	sky.figure:flare()
	task.wait(0.06)
	crush(stage, ground, sky)
	-- Just when they try to lift their heads, it weighs on them once more
	task.wait(0.36)
	sky.figure:flare()
	Audio.play("stone.grind")
	FilmKit.shake(0.8)
	for _, foe in foes do
		if not foe.fallen then foe.actor:play("kneels") end
	end
	task.wait(0.5)

	-- There is only one king. What they carry flies to him and is a small one, and it has a weight: it sinks on to his head
	local side, ahead, far = aisle(foes, ground)
	local throne = CFrame.new(ground + v3(side, 0, ahead))
	FilmKit.place(stage, throne, "crowned", function()
		CameraRig.atCut(function()
			FilmKit.lamps(stage, throne)
			World.fade(0.45, 0)
		end)
		night:kings({ { -20, 74 }, { 20, 74 } }, 0.65, 0.018)
		for _, foe in foes do
			if not foe.fallen then foe.actor:play("kneels", true) end
		end
	end)
	-- One comes over their bent backs: between them the stones of a golem would fill a third of the picture for a moment
	scene:pan("behind", { throne * v3(1.3, 9.2, -far), throne * v3(0.2, 4.7, 0), 41 }, { throne * v3(0.4, 4.95, -5.7), throne * v3(0, 5.62, 0), 37 }, 1.05, STYLE.Quad)
	World.eclipse(0.3, 0, 1.2)
	Audio.play("star.out")
	sky.figure:out(0.2)
	local head, crowned = actor.model.Head, { high = 2.7 }
	local function brow() return CFrame.new(up * crowned.high) * head.CFrame * CFrame.new(0, 0.24, 0.04) end
	for i, tip in sky.tips do
		Strokes.toss("Star", "Gem", stage.color, 0.5 + 0.15 * (i % 3), ground + tip, function() return brow().Position end, 0.3, { arc = 2, spin = 1.2, tail = stage.color, shrink = 0.7, wait = i * 0.012 })
	end
	task.wait(0.28)
	local small = crown(stage.color, 5, brow, 0.041, 0.3)
	Effects.untilCut(small.holder)
	local lamp = Instance.new("PointLight") -- its light runs down over his face and his shoulders
	lamp.Color, lamp.Brightness, lamp.Range = stage.color:Lerp(WHITE, 0.45), 1, 9
	lamp.Parent = small:point(v3(0, 0.45, -1.3))
	Effects.animate(0.34, function(t)
		crowned.high = 2.7 * (1 - TweenService:GetValue(t, STYLE.Quad, Enum.EasingDirection.InOut))
		lamp.Brightness = 1 + 2 * t
	end)
	small:flare()
	night:bow(0.95)
	Audio.play("star.mantle", 0.8, 0.7)
	Effects.tween(lamp, 0.5, { Brightness = 2 })
	Audio.play("star.figure")
	for _, foe in foes do
		if not foe.fallen then foe.actor:play("pressed") end -- they bow even lower
	end
	task.wait(0.6)
	shelter(stage)
end

---- The same with the films off, right after a cut-in. ready: what he does behind it

Orion.quick = { ready = {} }

function Orion.quick.ready.ultimate(stage)
	stage.unit.actor:play("draws", true)
	World.eclipse(1.1, 0.3, 2.2)
	stage.heaven = heaven(stage, FilmKit.middle(stage.foes), 0.055)
	task.spawn(Effects.animate, 0.9, function(t) stage.heaven.turn = 0.5 * t end)
	for i = 0, 5 do task.delay(i * 0.1, Audio.play, "star.point", Audio.tone(i)) end
end

function Orion.quick.ultimate(stage)
	local scene, foes, sky = stage.scene, stage.foes, stage.heaven
	local ground = FilmKit.middle(foes)
	local stand = CFrame.new(ground + FINGER)
	FilmKit.place(stage, stand, "draws")
	stage.unit.actor:skip(0.6)
	scene:pan("behind", { stand * v3(-4.6, 2.4, 8.6), ground + v3(0, 13.6, -4), 66 }, { stand * v3(-4.1, 2.3, 8.2), ground + v3(0, 15.4, -4), 68 }, 0.4, STYLE.Quad)
	scene:alone(stage.unit)
	FilmKit.brace(foes)
	sky.figure:flare()
	Audio.play("star.figure")
	task.wait(0.36)
	scene:look("behind", ground + v3(12.8, 2.2, 20), ground + v3(-1, 9.4, -4), 74)
	crush(stage, ground, sky)
	if stage.last then return sky.figure:out() end
	task.wait(0.6)
	Audio.play("star.out")
	sky.figure:out(0.3)
	FilmKit.home(stage)
	shelter(stage)
end

return Orion
