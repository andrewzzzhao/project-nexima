-- How Orion fights: he doesn't. He tells the night what to do.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Outline = require(ReplicatedStorage.Shared.Outline)
local Audio = require(script.Parent.Parent.Audio)
local CameraRig = require(script.Parent.Parent.CameraRig)
local Constellation = require(script.Parent.Parent.Constellation)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local ImpactFrames = require(script.Parent.Parent.ImpactFrames)
local Moves = require(script.Parent.Parent.Moves)
local ScreenFx = require(script.Parent.Parent.ScreenFx)
local Strokes = require(script.Parent.Parent.Strokes)
local World = require(script.Parent.Parent.World)

local Orion = {}

local up, v3 = Vector3.yAxis, Vector3.new
local STYLE = Enum.EasingStyle
local WHITE = Color3.new(1, 1, 1)
local STONE = Color3.fromRGB(96, 90, 142) -- of the floor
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
	Moves.till(stage, 0.45)

	-- His hand sweeps down. First its shadow is on them and all light is gone, and then it falls, as large as a house
	local place, outer = Moves.around(stage)
	local actor, size = main.actor, main.actor.size or 1
	local wide = 3 * main.height / 6 -- radius
	local SHADE_FIRST, FALL, REST, GONE = 0.1, 0.12, 0.5, 0.14
	local whole = SHADE_FIRST + FALL + REST + GONE
	local put, ball = planet(stage, whole)
	local shade, labels = Effects.picture(CFrame.new(main.ground + up * 0.14) * CFrame.Angles(math.pi / 2, 0, 0), 1, Images.glow, SHADE, 1, SHADE_FIRST + FALL + 0.3)
	if not main.fallen then actor:play("brace", true) end
	Effects.tint(actor.outline, SHADE, 0.35, 0.4)
	World.eclipse(0.9, 0.07, 0.3, 0.25)
	scene:pan("behind", { place(4.6, 1.8, 16.4), place(-1.4, 9, 0), 60 }, { place(3.4, 1.7, 15), place(-1.1, 6.4, 0), 57 }, SHADE_FIRST + FALL + 0.02, STYLE.Quad)
	Audio.play("star.planet")

	local function back() -- what it lies on: between the shoulders and the head of whoever carries it, wherever that is now
		return actor:where("Chest"):Lerp(actor:where("Head"), 0.55) + up * (wide * 0.94 + 0.8 * size)
	end
	local landed
	task.spawn(Effects.animate, whole, function(t)
		local time = t * whole
		local dark = math.clamp(time / SHADE_FIRST, 0, 1)
		shade.Size, labels[1].ImageTransparency, labels[2].ImageTransparency = v3(1, 1, 0) * wide * (1.4 + 2 * dark) + v3(0, 0, 0.05), 1 - 0.8 * dark, 1 - 0.8 * dark
		local x, gone = math.clamp((time - SHADE_FIRST) / FALL, 0, 1), math.clamp((time - whole + GONE) / GONE, 0, 1)
		local spot = back()
		if x < 1 then spot += v3(-4.5 * outer, 26, -4) * (1 - x) end
		put(CFrame.new(spot + up * 4 * gone * gone) * CFrame.Angles(0.35, 3 * time, -0.3 * outer), wide / 0.72 * math.max(0.02, 1 - gone * gone))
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
	ImpactFrames.play(stage, main.ground + up * main.height * 0.5, { pattern = "drop", looks = { "dark", "bright" }, struck = { main }, things = { [ball] = "light" } })
	Strokes.crack(main.ground, "Gem", stage.color, 9, 1.2)
	Effects.slabs(main.ground, 6, main.height * 0.62, 2, 0.24)
	Effects.dustRing(main.ground, main.height * 0.9, 0.7, 8, stage.deep:Lerp(WHITE, 0.25))
	FilmKit.shake(1.2)
	stage.encore = true
	task.defer(function()
		if not main.fallen then actor:skip(0.1) end -- they are down already
	end)
	Moves.blow(stage, 0.04, 0.01, "bears")
	if stage.last then return end
	Audio.play("stone.grind")
	FilmKit.shake(0.4)
	for i = 0, 2 do task.delay(0.05 * i, Effects.burst, main.ground + v3((i - 1) * wide * 0.7, 0.4, 1), "puff", stage.deep, 2, 0.5, -1) end
	task.wait(REST - 0.2)

	-- It is back over his hand before he has opened his eyes
	local spot = unit.spot
	unit.actor:play("takes", true, true)
	FilmKit.settle()
	scene:look("front", spot * v3(2.4, 4.8, -5.8), spot * v3(-0.8, 4.7, 0), 43)
	scene:look("front", spot * v3(1.8, 4.8, -4.9), spot * v3(-0.8, 4.75, 0), 41, 0.6, STYLE.Quad)
	scene:alone(unit)
	Audio.play("star.pass")
	task.wait(0.26)
	scene:cameraBack()
	unit.actor:rest(0.25)
end

---- Constellation Ward

-- The ribs of his dome: on which side of the team each of them comes down, in degrees (90 is behind them), and how far down its
-- two stars are, as a share. In front there are only the ends of it, so that nothing hides a face.
local RIBS = { { -14, 0.4, 0.74 }, { 14, 0.3, 0.66 }, { 42, 0.42, 0.72 }, { 72, 0.34, 0.62 }, { 106, 0.4, 0.7 }, { 138, 0.3, 0.64 }, { 166, 0.42, 0.72 }, { 194, 0.34, 0.7 } }
local DEEP = 6.4 -- studs that it reaches behind them
local FALLS = 0.12 -- seconds from one star of a rib to the next
local STANDS, THINS = 0.86, 0.16 -- seconds from its first line until it goes, and how long that takes
local CLOTH = { Color3.fromRGB(13, 9, 48), Color3.fromRGB(58, 38, 150) } -- between the ribs, at its peak and on the ground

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

-- It runs from its peak to the ground around the middle of the team, star after star and as fast as his arm comes down, and between
-- its lines there is night. wide: how far to each side.
local function dome(stage, peak, middle, wide)
	local figure = Constellation.new(stage.color, STANDS + 0.4, CFrame.new(), 0.055)
	local holder, pieces = Effects.makePart(CFrame.new(), Vector3.one, STANDS + THINS + 0.1), {}
	local before
	figure:star(peak, 7)
	for i, rib in RIBS do
		local angle, high = math.rad(rib[1]), { 1 }
		local function at(share) -- of the way from the peak to the ground
			local out, up = math.sin(share * math.pi / 2), math.cos(share * math.pi / 2)
			table.insert(high, up)
			return v3(peak.X + math.cos(angle) * wide * out, middle.Y + 0.1 + (peak.Y - middle.Y) * up, peak.Z + math.sin(angle) * DEEP * out)
		end
		local joints = { peak, at(rib[2]), at(rib[3]), at(1) }
		for k = 2, 4 do
			local born = (k - 2) * FALLS + i % 3 * 0.02
			figure:line(joints[k - 1], joints[k], born, FALLS)
			figure:star(joints[k], k == 4 and 2.4 or 3.6, born + FALLS)
			if not before then continue end
			if (i + k) % 3 ~= 0 then figure:line(before[k], joints[k], born + FALLS, 0.08) end
			pieces[cloth(holder, { before[k - 1], joints[k - 1] }, { before[k], joints[k] }, { high[k - 1], high[k] })] = born + 0.04
		end
		before = joints
	end
	-- Light runs down over the cloth once, and then it is only dark
	task.spawn(Effects.animate, STANDS + THINS, function(t)
		local time = t * (STANDS + THINS)
		local gone = math.clamp((time - STANDS) / THINS, 0, 1)
		for beam, born in pieces do
			local since = time - born
			local light = math.clamp(1 - math.abs(since - 0.12) / 0.16, 0, 1)
			beam.Brightness = 1 + 2.4 * light
			beam.Transparency = NumberSequence.new(1 - 0.78 * math.clamp(since / 0.1, 0, 1) * (1 - gone))
		end
	end)
	for i, box in { { 1.7, 0.5, 26 }, { 1.05, 0.34, 14 } } do -- its small stars: how wide and how high, as shares, and how many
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

-- They all look up at it. What somebody carries across their body would be before their face, so it hangs down beside them.
local BESIDE = { right = { { 0.3, 0.34, -0.7, 0.16, 18, 0, 0, 0 } }, blade = { { 0.3, 0.5, -0.6, 0.6 } } }
local function wonder(ally)
	local acts = ally.actor.acts
	local across = acts and acts.idle.blade and acts.idle.blade[1][2] < -0.3
	if ally.fallen or ally.form or not across then return Moves.gaze(ally) end
	local act = table.clone(acts.gaze)
	act.right, act.blade = BESIDE.right, BESIDE.blade
	ally.actor:play(act)
end

function Orion.skill(stage)
	local scene, unit = stage.scene, stage.unit
	local side = Moves.join(stage)
	Moves.present(stage, side == 1 and "skill" or "skillLeft", { v3(-2.2 * side, 3.8, -6.6), v3(0.5 * side, 4.2, 0), 50 }, { v3(-1.6 * side, 3.4, -6.2), v3(0.5 * side, 5.2, 0), 53 }, 0.45)
	World.eclipse(0.8, 0.6, 2.4)
	Moves.till(stage, 0.44)

	-- His finger goes from star to star: first the one over him, then one for everybody else, and at last the one that holds them all
	scene:cameraAllies(unit, 1.4)
	stage.answered = true
	local allies = table.clone(stage.targets)
	local function far(ally) return math.abs(ally.ground.X - unit.ground.X) end
	table.sort(allies, function(a, b) return far(a) < far(b) end)
	local FIRST, EVERY = 0.1, 0.09
	local figure, stars = Constellation.new(stage.color, 1, CFrame.new(), 0.05), {}
	Effects.untilCut(figure.holder)
	for i, ally in allies do
		local star, born = ally.ground + v3(0, 7.7 + i % 2 * 0.9, 0) * ally.height / 6, FIRST + (i - 1) * EVERY
		stars[i] = star
		figure:star(star, 3, born)
		if i > 1 then figure:line(stars[i - 1], star, born - EVERY * 0.8, EVERY * 0.8) end
		task.delay(born, function()
			Audio.play("star.point", Audio.tone(i))
			if ally ~= unit then wonder(ally) end
		end)
	end
	local middle, last = FilmKit.middle(allies), FIRST + #allies * EVERY
	local peak = middle + v3(0, 11.2, 2.4)
	for _, star in stars do figure:line(star, peak, last, 0.08) end
	figure:star(peak, 5.4, last + 0.06)
	task.wait(last + 0.06)
	Audio.play("star.figure")
	Moves.till(stage, 1.05)

	-- His arm comes down in one wide curve, and the night comes with it: from that star it runs to the ground around all of them
	Audio.play("star.mantle")
	scene:look("front", unit.ground + v3(1.7 * side, 3.3, -8.8), unit.ground + v3(1.4 * side, 5.3, 0), 58)
	scene:look("front", middle + v3(-6 * side, 3.1, -14.6), middle + v3(-1.8 * side, 5.1, 0), 61, 0.5, STYLE.Quint)
	CameraRig.atCut(function() World.eclipse(0, 0.3, 0) end)
	local wide = 0
	for _, ally in allies do wide = math.max(wide, math.abs(ally.ground.X - middle.X)) end
	dome(stage, peak, middle, wide + 5)
	task.wait(0.34)
	for _, ally in allies do scene:gleam(ally, stage.color) end
	stage.land()
	task.wait(0.4)
	scene:cameraBack()
	unit.actor:rest(0.4)
end

---- Event Horizon

-- The darkness in the sky over them: its radius, how far from the camera its middle is, and how high that is in degrees. It is so
-- large that one only sees its lower edge.
local WIDE, FAR, STEEP = 30, 46, 65
-- Stars beside it, which it draws out to arcs: where on that edge, in degrees from its lowest point, how far off it, how long, how
-- thick and how fast
local ARCS = { { -52, 1.08, 26, 0.13, 26 }, { -30, 1.2, 15, 0.2, 34 }, { -12, 1.05, 22, 0.1, 30 }, { 4, 1.3, 11, 0.16, 40 }, { 14, 1.12, 18, 0.22, 32 }, { 33, 1.24, 14, 0.12, 36 }, { 48, 1.06, 24, 0.16, 26 }, { 60, 1.17, 16, 0.2, 30 } }

-- It comes down out of the sky, over a place, for some seconds. Returns what it draws in: a place just behind its edge.
local function abyss(stage, eye, middle, seconds)
	local holder = Effects.makePart(CFrame.new(middle), Vector3.one, seconds)
	local function part(class, props)
		local thing = Instance.new(class)
		for key, value in props do thing[key] = value end
		thing.Parent = holder
		return thing
	end
	local balls, bows = {}, {}
	for i, layer in { { Color3.new(), 0, 0, 0 }, { Effects.neon(stage.color:Lerp(WHITE, 0.25)), 0, 0.5, 14 }, { Effects.neon(stage.color), 0.8, 2.4, 20 } } do -- colour, how clear, degrees that it is seen beyond the darkness, studs behind it
		balls[i] = { layer[3], layer[4], part("Part", {
			Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Color = layer[1], Transparency = layer[2],
			Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false,
		}) }
	end
	for i, arc in ARCS do
		local from, to = part("Attachment", {}), part("Attachment", {})
		bows[i] = { arc, from, to, part("Beam", {
			Attachment0 = from, Attachment1 = to, FaceCamera = true, Segments = 12, LightInfluence = 0, LightEmission = 0.6, Brightness = 2, ZOffset = 1,
			Color = ColorSequence.new(stage.color, stage.color:Lerp(WHITE, 0.7)), Transparency = NumberSequence.new(0.9, 0), Width0 = 0,
		}) }
	end
	local flat = ((middle - eye) * v3(1, 0, 1)).Unit
	local function heart(steep) return eye + (flat * math.cos(math.rad(steep)) + up * math.sin(math.rad(steep))) * FAR end
	task.spawn(Effects.animate, seconds, function(t)
		local time, seen = t * seconds, workspace.CurrentCamera.CFrame.Position
		local at = heart(STEEP + 34 * (1 - TweenService:GetValue(math.min(1, time / 0.26), STYLE.Quint, Enum.EasingDirection.Out)) - 4 * t)
		local way, far = (at - seen).Unit, (at - seen).Magnitude
		local edge = math.asin(WIDE / far) -- the angle under which one sees its radius
		for _, ball in balls do
			ball[3].Size = Vector3.one * 2 * (far + ball[2]) * math.sin(edge + math.rad(ball[1]))
			ball[3].CFrame = CFrame.new(at + way * ball[2])
		end
		local right = way:Cross(up).Unit
		local over = right:Cross(way)
		for _, bow in bows do
			local arc, from, to, beam = table.unpack(bow)
			local open, long = edge * arc[2], math.rad(arc[3]) * math.min(1, 0.2 + time / 0.4)
			local reach = 70 * math.sin(open)
			for k, spot in { from, to } do
				local angle = math.rad(arc[1] + arc[5] * time) + long * (k - 1.5)
				local out, along = right * math.sin(angle) - over * math.cos(angle), right * math.cos(angle) + over * math.sin(angle)
				spot.WorldCFrame = CFrame.fromMatrix(seen + way * 70 * math.cos(open) + out * reach, along, out)
			end
			beam.CurveSize0, beam.CurveSize1 = reach * 4 / 3 * math.tan(long / 4), reach * 4 / 3 * math.tan(long / 4)
			beam.Width1 = arc[4] * 2.4 * math.min(1, time / 0.2)
		end
	end)
	return heart(STEEP) - up * WIDE * 0.86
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
	for i = 1, 16 do -- pieces of the floor, and petals that lay on it
		local angle, petal = i * 2.4, i % 2 == 0
		local way = whirled(middle + v3(math.cos(angle) * (7 + i % 5 * 1.4), 0.2, math.sin(angle) * (4 + i % 4)), middle, into, 0.55 + 0.1 * (i % 4))
		local stone, spin = Effects.makePart(CFrame.new(way(0)), Vector3.one), CFrame.Angles(i, i * 2, 0)
		local size = petal and v3(0.5, 0.06, 0.34) or v3(1.5, 0.5, 1.1) * (0.7 + 0.2 * (i % 4))
		stone.Transparency, stone.Material, stone.Color = 0, Enum.Material.SmoothPlastic, petal and PETAL or STONE
		task.delay(0.03 + i * 0.026, Effects.animate, 0.62, function(t)
			stone.Size, stone.CFrame = size * (1 - 0.6 * t ^ 3), CFrame.new(way(t)) * CFrame.Angles(5 * t, 3 * t, 0) * spin
			if t >= 1 then stone:Destroy() end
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
	local figure, tips, lines = Constellation.new(color, seconds, at, 0.075 * size ^ 0.5), {}, {}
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
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Brightness, lamp.Range = stage.color, 1.1, 46
	lamp.Parent = self.figure:point(v3(0, 7, -5))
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

	-- Between two points of the crown one sees them, on their knees. Behind them there is only night
	scene:pan("behind", { ground + v3(0.9, 5.6, 20.5), ground + v3(0.4, 3, 0), 56 }, { ground + v3(1.4, 3.7, 12), ground + v3(0.1, 3.2, 0), 57 }, 0.8, STYLE.Quint)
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
	for _, ally in stage.allies do
		task.delay(0.1, Strokes.shell, ally.ground + up * 3.1, "Shell", stage.color, 3.15, 1)
	end
end

-- He writes it into the air between himself and whoever looks at him: a line goes along with the tip of his finger, and at every
-- corner a star stays. began: when he has started with it. Returns the figure.
local function write(stage, began)
	local hand, corners = stage.unit.actor.model.RightHand, stage.unit.actor.acts.signs.corners
	local last, before = hand:FindFirstChild("RightHandIndex3", true), hand:FindFirstChild("RightHandIndex2", true) -- joints of that finger
	local function tip() return last.WorldPosition + (last.WorldPosition - before.WorldPosition) * 1.2 end
	local figure = Constellation.new(stage.color, 1.4, CFrame.new(), 0.045)
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Brightness, lamp.Range = stage.color:Lerp(WHITE, 0.5), 1.4, 9
	lamp.Parent = last
	Effects.untilCut(lamp)
	task.spawn(function()
		local first, line
		for i, at in corners do
			while os.clock() - began < at do
				if line then line.to = tip() end
				RunService.PreRender:Wait()
			end
			local place = tip()
			if line then line.to = place end
			figure:star(place, i % 2 == 0 and 1.5 or 0.95)
			Audio.play("star.point", Audio.tone(i - 1))
			if i < #corners then line = figure:line(place, place, nil, 0.01) else figure:line(place, first, nil, 0.1) end
			first = first or place
		end
		figure:flare()
		Audio.play("star.figure")
	end)
	return figure
end

-- Where he stands when he gets his crown: in front of his enemies, where whoever looks from behind them sees him between two of them.
local function aisle(foes, ground)
	for _, x in { 4.3, -4.3, 0, 8, -8, 12 } do
		local free = true
		for _, foe in foes do free = free and (foe.fallen or math.abs(foe.ground.X - ground.X - x) > foe.wide * 0.5 + 0.8) end
		if free then return x end
	end
	return 4.3
end

function Orion.ultimate(stage)
	local scene, foes = stage.scene, stage.foes
	local actor, ground = stage.unit.actor, FilmKit.middle(foes)

	-- His hand sinks, and all light goes out of the world with it
	task.delay(0.3, World.eclipse, 0.8, 0.6, 2)
	FilmKit.opening(stage, "commands", { night = { color = stage.color, deep = HORIZON } })

	-- From now on there are only his stars. He writes a crown with them, and sends it up to where it belongs
	local stand, began = CFrame.new(ground + FINGER), os.clock()
	FilmKit.place(stage, stand, "signs", function()
		FilmKit.night(stage, ground, INK, HORIZON, 0)
		FilmKit.lamps(stage, stand)
	end)
	World.eclipse(0.4, 0, 1.4)
	scene:pan("behind", { stand * v3(0.4, 4.7, -10), stand * v3(1.3, 5.3, 0), 44 }, { stand * v3(0.9, 4.9, -7), stand * v3(1.35, 5.5, 0), 45 }, 1.05, STYLE.Sine)
	local sign = write(stage, began)
	task.wait(0.9 - (os.clock() - began))
	Audio.play("star.pass", 1.2)
	Effects.animate(0.14, function(t) sign.place = CFrame.new(up * 8 * t * t) end)

	-- There it is as wide as all of them together
	local sky = heaven(stage, ground)
	scene:pan("behind", { ground + v3(13.6, 2.2, 21), ground + v3(-1, 17, -4), 74 }, { ground + v3(12.8, 2.2, 20), ground + v3(-1, 11.8, -4), 74 }, 0.46, STYLE.Quad)
	World.eclipse(0.5, 0, 3)
	FilmKit.brace(foes)
	Audio.play("star.descend")
	Effects.animate(0.2, function(t) sky.high, sky.turn = SKY + 16 * (1 - t) ^ 2, 0.5 * (1 - t) + 0.12 end)
	sky.figure:flare()
	task.wait(0.06)
	crush(stage, ground, sky)
	World.eclipse(0.8, 0.1, 3)
	task.wait(0.86)

	-- There is only one king. What they carry flies to him and is a small one, and it has a weight: it sinks on to his head
	local throne = CFrame.new(ground + v3(aisle(foes, ground), 0, 11.5))
	FilmKit.place(stage, throne, "crowned", function()
		FilmKit.lamps(stage, throne)
		for _, foe in foes do
			if not foe.fallen then foe.actor:play("kneels", true) end
		end
	end)
	scene:pan("behind", { throne * v3(0.3, 4.2, -18), throne * v3(0, 4.8, 0), 34 }, { throne * v3(0.5, 5, -8.4), throne * v3(0, 5.65, 0), 33 }, 1.3, STYLE.Sine)
	World.eclipse(0.4, 0, 1.2)
	Audio.play("star.out")
	sky.figure:out(0.2)
	local head, crowned = actor.model.Head, { high = 2.7 }
	local function brow() return CFrame.new(up * crowned.high) * head.CFrame * CFrame.new(0, 0.62, 0.1) end
	for i, tip in sky.tips do
		Strokes.toss("Star", "Gem", stage.color, 0.5 + 0.15 * (i % 3), ground + tip, function() return brow().Position end, 0.3, { arc = 2, spin = 1.2, tail = stage.color, shrink = 0.7, wait = i * 0.012 })
	end
	task.wait(0.28)
	local small = crown(stage.color, 1.4, brow, 0.066, 0.62)
	Effects.untilCut(small.holder)
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Brightness, lamp.Range = stage.color:Lerp(WHITE, 0.35), 1.6, 9
	lamp.Parent = small:point(v3(0, 0.5, -1.4))
	Effects.animate(0.34, function(t) crowned.high = 2.7 * (1 - TweenService:GetValue(t, STYLE.Quad, Enum.EasingDirection.InOut)) end)
	small:flare()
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
