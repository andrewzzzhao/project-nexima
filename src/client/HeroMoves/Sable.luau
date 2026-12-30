-- How Sable fights: first the cut, and only then the pain. Where he was, there is smoke.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Audio = require(script.Parent.Parent.Audio)
local CameraRig = require(script.Parent.Parent.CameraRig)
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

-- An enemy with its head thrown back and its arms down, so that nothing hides its face. Those who can't do that stand as they are.
local function stun(foe)
	if foe.actor.kind and foe.actor.kind.acts.dazed and not foe.fallen then
		foe.actor:play("dazed", true)
		return true
	end
	return false
end

-- He dissolves into smoke: long wisps that are pulled up.
local function vanish(stage)
	stage.scene:hide(stage.unit, true)
	Strokes.wisps(stage.unit.spot.Position, SHADE, 10, 7, 2, 0.42)
end

-- He doesn't walk back into line: with the next picture he is there, and only smoke tells how. If it is his turn again, he is in
-- front already, and the smoke stays low: he is about to turn round to us.
local function slip(stage)
	local scene, unit, actor = stage.scene, stage.unit, stage.unit.actor
	local act = actor.token
	CameraRig.atCut(function()
		if stage.last or unit.fallen or not actor.model:IsDescendantOf(workspace) then return end
		if not unit.front then
			scene:put(unit, unit.home)
		elseif actor.token ~= act then
			return
		end
		actor:rest(0)
		scene:hide(unit, false)
		Strokes.wisps(unit.spot.Position, SHADE, 4, unit.front and 3 or 5, 2, 0.28)
		Audio.play("shade.smoke")
	end)
end

---- Shade Cut

local LATE = 0.4 -- seconds from his step until they notice
local BESIDE = 2.2 -- studs that he stands to the side of them then, or he would hide their face

function Sable.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	stage.encore = true
	Moves.approach(stage, "basic", 5.4, 0)

	-- One step, and he is behind them
	local way, taller = unit.spot.LookVector, math.max(0, main.height - 8)
	local past = CFrame.lookAlong(main.ground + way * (5 + taller * 0.4), way)
	Audio.play("shade.dash")
	Effects.afterimage(unit.actor.model, SHADE, 0.3)
	scene:hide(unit, true) -- or one would see him between their legs
	task.delay(0.04, function()
		scene:pan("front", { past * v3(-3.2, 2.4, -6.4), past * v3(1.4, 3.6 + taller * 0.3, 3), 54 }, { past * v3(-2.6, 2.3, -7), past * v3(1.3, 3.8 + taller * 0.3, 3), 51 }, 1.2, STYLE.Quint)
		scene:alone(main)
	end)
	Moves.till(stage, 0.11)
	scene:put(unit, past * CFrame.new(BESIDE, 0, 0))
	scene:hide(unit, false)

	-- One line, as thin as a hair, from one side of them to the other. They turn round and lift their arm, and know nothing of it yet
	local eye = workspace.CurrentCamera.CFrame
	local cut = Strokes.along(scene:chest(main) - eye.LookVector * 2.4 - up * 0.5, eye.RightVector + up * 0.09)
	local turned = main.home * CFrame.Angles(0, math.rad(-140), 0)
	Strokes.slit(function() return cut end, Color3.new(1, 1, 1), 15, 0.09, LATE - 0.1, { hang = 0.9 })
	Audio.play("blade.shine", 1.3, 0.6)
	main.actor:play("basic")
	task.spawn(scene.move, scene, main, turned, 0.18, 0, STYLE.Quad)
	Moves.till(stage, 0.24)
	main.actor:stop(LATE - 0.24)
	Moves.till(stage, LATE)

	-- Now it opens, and then a second one across it
	Audio.play("shade.open")
	Strokes.slit(function() return cut end, stage.color, 15, 1.1, 0.46, { hang = 0.3, grow = 0.2 })
	task.delay(0.07, Moves.mark, stage, 58, 11, 0.6, 0.4)
	main.thrown = turned
	Moves.blow(stage, 0.09, nil, "crushed")
	if stage.last then return end
	-- The first cut wasn't all: when he has got up already, a piece breaks off its shoulder
	Moves.till(stage, 0.92)
	local shoulder = scene:chest(main) + up * main.height * 0.16
	Strokes.slit(function() return cut end, stage.color, 11, 0.5, 0.24, { hang = 0.3, grow = 0.2 })
	Effects.burst(shoulder, "shard", stage.color, 9, 0.9)
	Audio.play("shade.cut", 0.8)
	if main.actor.jolt and not main.fallen then main.actor:jolt(1.3) end -- no act: its arm would come up before its head
	Moves.till(stage, 1.2)
	slip(stage)
end

---- Umbral Fang

local SNAPS, SINKS = 0.08, 0.2 -- how many seconds the fangs need to close, and to go
local HALF = math.rad(40) -- so much of its circle a fang is long, to either side of its middle
-- A fang is made of blades that have their point together: its back, which still gets some light, the dark side that it bites with, and
-- under that a line of light as its edge. The colour, how far it is turned in around the point (in degrees), and how far it stands out
-- and how much nearer to the camera it is, as shares of their height. They are never see-through: dark things turn grey then.
local BLADES = {
	{ Color3.fromRGB(84, 38, 164), 0, 0, 0 },
	{ Color3.fromRGB(15, 6, 34), 6.5, 0, 0.005 },
	{ Color3.fromRGB(176, 108, 255), 6.5, 0.015, -0.005 },
}

-- The shadow under somebody opens its mouth on both sides of them, as the camera sees it, and after some seconds it bites: four
-- fangs on either side with their roots close together, and every one of them gets over the middle at another height, two in front
-- of what they bite and two behind it. When they are ends seconds old the floor takes them back.
local function jaws(stage, waits, ends)
	local ground, high = stage.main.ground, stage.main.height
	local eye = ((workspace.CurrentCamera.CFrame.Position - ground) * v3(1, 0, 1)).Unit
	local whole, fangs = Instance.new("Model"), {}
	whole.Parent = stage.scene.folder
	Effects.untilCut(whole)
	for side = -1, 1, 2 do
		for i = 1, 4 do
			-- where its root is, and how far in and up from there its point gets
			local root, inward, height = high * (0.5 + 0.07 * i), high * (0.56 + 0.07 * i), high * (0.14 + 0.29 * i + 0.07 * side)
			local fang = { out = eye:Cross(up) * side, root = root, long = math.sqrt(inward * inward + height * height), lean = math.atan2(inward, height), near = high * (0.5 - 0.13 * i + 0.03 * side), blades = {} }
			for k, blade in BLADES do
				local color = k == 1 and blade[1]:Lerp(BLADES[2][1], 0.2 * (i - 1)) or blade[1] -- the further away, the darker their backs
				local draw, part = Strokes.new("Sickle", nil, Effects.neon(color), ends + SINKS + 0.4)
				part.Material, part.Parent.Parent = Enum.Material.Neon, whole
				fang.blades[draw] = blade
			end
			table.insert(fangs, fang)
		end
	end
	local function show(time)
		local risen, shut = 1 - (1 - math.min(1, time / waits)) ^ 3, math.clamp((time - waits) / SNAPS, 0, 1) ^ 2
		local after, gone = math.max(0, time - waits - SNAPS), math.max(0, time - ends) / SINKS
		for _, fang in fangs do
			local out, long = fang.out, fang.long
			local lean = fang.lean * shut + 0.12 * math.sin(after * 38) * math.exp(-after * 13) -- they tremble when they have met
			local root, sunk = fang.root + high * 0.3 * (1 - shut), long * ((1 - 0.6 * risen) * (1 - shut) + 1.1 * gone * gone)
			local along, under = up * math.cos(lean) - out * math.sin(lean), -up * math.sin(lean) - out * math.cos(lean)
			local size, point = long / (2 * math.sin(HALF)), ground + eye * fang.near + out * root - up * sunk + along * long
			for draw, blade in fang.blades do
				local tip = math.pi / 2 + lean - math.rad(blade[2]) + HALF
				local middle = point + (up * math.cos(tip) - out * math.sin(tip)) * size + ((along + under) * blade[3] + eye * blade[4]) * high
				local turn = tip - math.rad(95) -- there its mesh has its point
				local x, z = out * math.sin(turn) - up * math.cos(turn), -out * math.cos(turn) - up * math.sin(turn)
				draw(CFrame.fromMatrix(middle, x, z:Cross(x), z), v3(size, 0.2, size)) -- flat, or they get in front of each other
			end
		end
	end
	task.spawn(Effects.animate, ends + SINKS, function(t) show(t * (ends + SINKS)) end)
end

local RISES, FALLS = 0.28, 0.1 -- seconds that he hangs in the air, and that he falls
local CUTS = 0.35 -- the share of the damage that his sword does. The rest is what the fangs do
local OPENS = 0.08 -- seconds that he has walked when they come out of the floor

function Sable.skill(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	stage.encore = true
	local at = Moves.present(stage, "fade", { v3(-2.8, 3.6, -10), v3(0.3, 3.7, 0), 48 }, { v3(-2.2, 3.6, -9), v3(0.2, 3.7, 0), 47 }, 0.5)
	Audio.play("shade.fade")
	Moves.till(stage, 0.28)
	Audio.play("shade.sink")
	Strokes.wisps(at(0, 0, 0.8), SHADE, 8, 5, 1.8, 0.4)
	Effects.shockwave(at(0, 0.2, 0), stage.color, 12, 0.5)
	Moves.till(stage, 0.44)
	if unit.fallen then return end

	-- He comes out of the dark above it, and it looks up. Over its shoulder we see his face, and while he falls we are thrown back
	-- until both of them are in the picture
	local ground, high = main.ground, main.height
	local wide = math.max(1, high / 8)
	local spot, top, near = CFrame.lookAlong(ground + v3(0, 0, 4.4), -Vector3.zAxis), math.max(4.4, high * 0.56), math.min(1.3, wide)
	FilmKit.brace({ main })
	stage.began = FilmKit.place(stage, spot + up * top, "skill")
	scene:pan("side", { ground + v3(10.2 * near, top + 5, 6), ground + v3(0, top + 2.4, 2), 54 }, { ground + v3(9.6 * near, top + 4.9, 5.6), ground + v3(0, top + 2.6, 2.1), 52 }, RISES, STYLE.Sine)
	scene:alone(main)
	local turned = main.home * CFrame.Angles(0, math.rad(35), 0) -- its face a little to the camera
	scene:put(main, turned)
	Audio.play("shade.above")
	Strokes.wisps(spot.Position + up * (top - 1), SHADE, 7, 7, 2.2, 0.36)
	Moves.till(stage, RISES)
	Audio.play("shade.plunge")
	stun(main) -- its arms go down, or one would be before its head
	task.spawn(scene.move, scene, unit, spot, FALLS, 0, STYLE.Quad, Enum.EasingDirection.In)
	scene:look("side", ground + v3(12.2 * wide, 3.3, 1.8), ground + v3(0, 4.2 * wide, 1.9), 52, FALLS, STYLE.Quad, Enum.EasingDirection.In)
	local fall = Strokes.along(ground + v3(0.4, top * 0.5 + 4, 2.2), v3(0, -1, 0.05))
	Strokes.slit(function() return fall end, stage.color:Lerp(Color3.new(1, 1, 1), 0.3), top + 9, 0.7, 0.28, { hang = 0.3 }) -- from above his head down to the floor
	Moves.till(stage, RISES + FALLS)
	ScreenFx.impact(true)
	Audio.play("shade.fang")
	Audio.play("hit.soft")
	Effects.shockwave(ground + v3(0, 0.2, 2), stage.color, 22, 0.5)
	Effects.dustRing(ground + v3(0, 0, 2), 8, 0.8, 12)
	Effects.hit(scene:chest(main), stage.element, 1.2, stage, ground, false, spot.Position + up * 3)
	main.motion, main.unlit, main.thrown = "crushed", true, turned
	scene:react(main, stage.color)
	stage.part(main, CUTS)
	FilmKit.shake(0.8)
	unit.actor:stop(0.11)
	scene:freeze({}, { unit, main })
	task.wait(0.08)
	scene:freeze(nil)
	scene:look("side", ground + v3(9.4 * wide, 2.9, 2.9), ground + v3(0, 3.6 * wide, 2.9), 47, 0.4, STYLE.Quint)
	Moves.till(stage, 0.72)

	-- First the cut, and only then the pain: he walks away from it while it is down on one knee. It lifts its head, and there his shadow
	-- opens its jaws around it. His hand closes, and so do they. With one flick of his sword they are gone
	FilmKit.place(stage, CFrame.lookAlong(ground + v3(-4.7, 0, 8), v3(0.14, 0, 1)), "beckon")
	main.actor:play("reel", true, true)
	main.actor:skip(1.45) -- just before it lifts its head
	stage.began = os.clock()
	scene:pan("behind", { ground + v3(-0.9, 3, 16.8), ground + v3(-0.8, 4.9, 0), 52 }, { ground + v3(-1.7, 2.9, 15.6), ground + v3(-1.7, 4.8, 0), 51 }, 1.2, STYLE.Quad)
	scene:alone(main)
	Moves.till(stage, OPENS)
	jaws(stage, 0.3, 0.78)
	Audio.play("shade.above", 0.7)
	Moves.till(stage, OPENS + 0.27)
	unit.actor:play("bite", true)
	Moves.till(stage, OPENS + 0.3 + SNAPS)
	Audio.play("shade.open")
	Audio.play("hit.deep", 0.8)
	Strokes.crack(ground, "Gem", stage.color, 14, 0.9)
	FilmKit.shake(1)
	Moves.blow(stage, 0.07, nil, "reel")
	if stage.last then return end
	Moves.till(stage, OPENS + 0.78)
	Audio.play("shade.smoke")
	Effects.burst(scene:chest(main), "shard", stage.color, 14, 1.1)
	Strokes.wisps(ground, SHADE, 9, high, 3.4, 0.5)
	Moves.till(stage, OPENS + 1.12)
	slip(stage)
end

---- Vanishing Step

-- Three shadows, and nobody knows which of them he is: where they stand and where they look, seen from his place, what they do, and
-- where they glide to meanwhile
local SHADOWS = {
	{ at = v3(3.2, 0, 1.4), way = v3(0, 0, -1), act = "waltzLunge", glides = v3(0.5, 0, 0) },
	{ at = v3(-2.9, 0, 1.4), way = v3(0, 0, 1), act = "waltzLunge", glides = v3(-0.5, 0, 0) },
	{ at = v3(0.1, 2.3, 3), way = v3(0, 0, -1), act = "waltzRise", glides = v3(0, 0.6, 0) },
}
local COMES, WAITS, GOES, RUN = 0.06, 0.52, 0.09, 0.1 -- seconds from one to the next, until the first of them runs, from one to the next again, and how long each needs

-- The moon that they stand before: where its middle is, seen from his place, and how far it is from there to its edge. Something dark
-- waits under the horizon, and with every shadow that he takes back it moves before the moon a little further: this is where its middle
-- is then, nearer to us, up and to his right, in the same measure. The camera comes closer meanwhile, so the moon loses a stud, too
local MOON, WIDE = v3(3.4, 5, 30), 15
local WAITING, BITES = v3(0.03, -2.4, 1.4), { v3(0.03, -0.72, 1.15), v3(0.03, -0.42, 0.7), v3(0.03, -0.18, 0.32), v3(0.03, -0.1, 0.18) }

-- Around each of the two its light gets less bit by bit, or the edge would be a line with steps: how many studs further out, and how clear
local RIMS = { { 0.1, 0.4 }, { 0.2, 0.65 }, { 0.3, 0.84 } }

-- Lets the moon stand there until the next cut. Returns a function that takes the next bite out of it, within some seconds: at last only
-- a crescent is left.
local function moonrise(stage, spot)
	local whole = Instance.new("Model")
	whole.Parent = stage.scene.folder
	Effects.untilCut(whole)
	local place, wide, bites = spot * CFrame.new(MOON) * CFrame.Angles(0, math.pi / 2, 0), WIDE, 0 -- a round part lies on its side
	local parts = {}
	local function disc(color, light, at, isDark) -- a round part has about 20 corners, so there are four of them, each turned a little further
		for i = 0, 3 + #RIMS do
			local rim = RIMS[i - 3] or { 0, 0 }
			local across, thick = (WIDE + rim[1]) * 2, 0.2 - rim[1] * 0.4 -- thinner further out, or they would lie in one plane and flicker
			local part = Effects.makePart(place * CFrame.new(at * WIDE) * CFrame.Angles(math.rad(4.5 * i), 0, 0), v3(thick, across, across))
			part.Shape, part.Material, part.Color, part.Transparency, part.Parent = Enum.PartType.Cylinder, Enum.Material.Neon, Effects.neon(rim[1] > 0 and light or color), rim[2], whole
			table.insert(parts, { part = part, wider = rim[1], isDark = isDark })
		end
	end
	local pale = Color3.fromRGB(226, 212, 255)
	disc(pale, pale, Vector3.zero, false)
	disc(Color3.fromRGB(38, 20, 88), Color3.fromRGB(132, 104, 204), WAITING, true)
	Effects.picture(place * CFrame.new(-0.6, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), WIDE * 3, Images.glow, stage.color, 1.6).Parent = whole
	return function(seconds)
		bites, wide = bites + 1, wide - (seconds and 0 or 1)
		for _, layer in parts do
			local across = (wide + layer.wider) * 2
			local middle = layer.isDark and BITES[bites] * wide or Vector3.zero
			Effects.tween(layer.part, seconds or 0.14, { Size = v3(layer.part.Size.X, across, across), CFrame = layer.part.CFrame.Rotation + place * middle })
		end
	end
end

-- One of his shadows does something while he himself is out of the picture.
local function shadow(stage, spot, act, seconds, glides)
	local scene, unit = stage.scene, stage.unit
	scene:put(unit, spot)
	unit.actor:play(act, true, true)
	unit.actor:skip(0.3)
	FilmKit.settle()
	Effects.afterimage(unit.actor.model, SHADE, seconds, glides, spot.Position - scene.BELOW.Position)
end

function Sable.special(stage)
	local scene, unit = stage.scene, stage.unit
	stage.encore = true
	local at = Moves.present(stage, "hush", { v3(1.7, 4.9, -6.6), v3(0.5, 4.3, 0), 48 }, { v3(1.1, 4.9, -5.4), v3(0.3, 4.5, 0), 44 }, 0.5)
	local spot, ground = unit.spot, unit.spot.Position
	Audio.play("shade.fade")
	task.wait(0.42)
	Effects.afterimage(unit.actor.model, SHADE, 0.2) -- the floor swallows what is left of him
	vanish(stage)
	Audio.play("shade.smoke")
	task.wait(0.16)

	-- Everywhere at once …
	stage.began = os.clock()
	scene:pan("front", { at(-1.6, 3.4, -12.6), at(-0.9, 3.9, 0), 53 }, { at(-0.8, 3.4, -11.6), at(-0.5, 3.8, 0), 52 }, 0.8, STYLE.Quad)
	scene:alone(unit)
	local bite = moonrise(stage, spot)
	Strokes.wisps(ground, SHADE, 6, 3.4, 2.4, 0.4)
	for i, info in SHADOWS do
		Moves.till(stage, COMES * i) -- not in the very frame of the cut: the copies of the others would still be there for them
		Audio.play("shade.dash", 0.8 + 0.15 * i, 0.7)
		shadow(stage, CFrame.lookAlong(spot * info.at, spot:VectorToWorldSpace(info.way)), info.act, WAITS + GOES * (i - 1) - (os.clock() - stage.began), spot:VectorToWorldSpace(info.glides))
	end
	Moves.till(stage, WAITS - 0.03)

	-- … and then one after the other runs into him, and he gets up with each of them
	stage.began = FilmKit.place(stage, spot, "special")
	for i, info in SHADOWS do
		local from = spot:VectorToWorldSpace(info.at + info.glides)
		Moves.till(stage, GOES * (i - 1))
		Effects.afterimage(unit.actor.model, SHADE, RUN, -from, from)
		task.delay(RUN, function()
			bite()
			Audio.play("shade.return", 0.8 + 0.2 * i, 0.4 + 0.2 * i)
			Effects.shockwave(ground + up * 0.2, stage.color:Lerp(Color3.new(1, 1, 1), 0.25 * (i - 1)), 8 * i, 0.5)
			Strokes.wisps(ground, SHADE, 2 + 2 * i, 4 + 1.4 * i, 1.8, 0.4)
		end)
	end
	Moves.till(stage, 0.3)
	stage.land()
	scene:look("front", at(-0.9, 4.9, -5.6), at(0, 4.6, 0), 42, 0.4, STYLE.Quint)
	-- The dark goes on creeping over the moon while he closes his eyes, and what is left of its light runs along his edges
	Moves.till(stage, 0.62)
	bite(0.5)
	scene:gleam(unit, stage.color:Lerp(Color3.new(1, 1, 1), 0.6))
	Moves.till(stage, 1.12)
	slip(stage)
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

-- The steps of the waltz: one, two, three, and once more the other way round. The act, where he gets to, where he looks then and
-- from where he came (seen from the one that he dances around), what his sword leaves in the air: the middle of that line, right
-- and up from their feet, which way it goes (degrees: 0 to the right, 90 up) and how thick it is, and how long it all takes.
local STEPS = {
	{ act = "waltzPass", at = v3(-2.8, 0, 5.8), way = v3(-1, 0, 0.15), from = v3(6, 0, 0), cut = { 0.2, 4.6, 176, 0.9 }, seconds = 0.3 },
	{ act = "waltzRise", at = v3(3.4, 0, 5.4), way = v3(-0.35, 0, 1), from = v3(-3, 0, 0), cut = { 0.6, 6.4, 62, 0.26 }, seconds = 0.2 },
	{ act = "waltzFall", at = v3(-2.8, 0, 6), way = v3(0.85, 0, 0.55), from = v3(-0.6, 1, 0), cut = { -1.6, 5.2, -62, 0.26 }, seconds = 0.2 },
	{ act = "waltzLow", at = v3(2.4, 0, 6), way = v3(0.34, 0, 1), from = v3(-6, 0, 0), cut = { -0.3, 3, 24, 0.9 }, seconds = 0.3 },
	{ act = "waltzRise", at = v3(-3.4, 0, 5.4), way = v3(0.35, 0, 1), from = v3(3, 0, 0), cut = { 1.9, 5, 114, 0.26 }, seconds = 0.2 },
	{ act = "waltzLast", at = v3(2.8, 0, 6), way = v3(-0.85, 0, 0.55), from = v3(0.6, 1, 0), cut = { -1, 6.3, -140, 0.26 }, seconds = 0.24 },
}
local WHIRL = 0.12 -- seconds that he needs for half a turn

-- A cut goes through everybody who is in its way: the first one bends them, and every other one throws them to the side that it goes to.
-- There is no light on them, they only see the lines. bent: whom one has gone through already.
local function sever(stage, cut, bent)
	local way = cut.RightVector
	for _, foe in stage.foes do
		local high = cut.Position.Y + (foe.ground.X - cut.Position.X) * way.Y / way.X - foe.ground.Y -- where it goes through them
		if foe.fallen or foe ~= stage.main and (high < 0 or high > foe.height) then continue end
		if foe ~= stage.main or not stun(foe) then foe.actor:struck(bent[foe] and "hurt" or "stagger", foe.ground - v3(8 * math.sign(way.X), 0, 0)) end
		bent[foe] = true
	end
end

-- He is never where they look. He comes into every step with half a turn, where he was there is only his shadow, and every cut stays
-- in the air. rest: how long after the last of them, in seconds. Returns them.
local function waltz(stage, steps, rest)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local ground, tall = main.ground, main.height / 8
	local total, over, cuts, bent, began = rest, 0, {}, {}, os.clock()
	for _, step in steps do total += step.seconds end
	for i, step in steps do
		local first, round = i % 3 == 1, i <= 3 and 1 or -1
		local goal = CFrame.lookAlong(ground + step.at, step.way)
		if not first then Effects.afterimage(unit.actor.model, SHADE, 0.12, nil, v3(2.6 * math.sign(unit.spot.X - ground.X), 0, -2.4)) end -- further out and behind him, or it would hide whom he dances around
		local _, alone = FilmKit.place(stage, goal * CFrame.Angles(0, math.rad(170) * round, 0) + step.from, step.act)
		if first then -- one sees him from the side that he looks to
			scene:pan("behind", { ground + v3(-4.6 * round, 3.2, 13.4), ground + v3(2.2 * round, 4.1, 0), 51 }, { ground + v3(0.6 * round, 3, 13.6), ground + v3(0, 4.4, 0), 50 }, 0.75, STYLE.Sine)
		else
			alone()
		end
		task.spawn(scene.move, scene, unit, goal, WHIRL, 0, STYLE.Quad)
		task.wait(WHIRL * 0.4)

		local right, high, tilt, wide = table.unpack(step.cut)
		local cut = Strokes.along(ground + v3(right, high, 3.2 + 0.12 * i) * tall, v3(math.cos(math.rad(tilt)), math.sin(math.rad(tilt)), 0))
		cuts[i] = cut
		Strokes.slit(function() return cut end, stage.color, 17 * tall, wide, total - (os.clock() - began) + 0.22, { hang = 0.9, shoots = 0.05 })
		Audio.play("shade.cut", first and 0.85 or 1 + i % 3 * 0.08)
		sever(stage, cut, bent)
		local side = math.sign(cut.RightVector.X)
		task.spawn(scene.move, scene, main, main.home * CFrame.new(-0.7 * side, 0, 0) * CFrame.Angles(0, 0, 0.07 * side), 0.05, 0, STYLE.Quad)
		FilmKit.shake(first and 0.7 or 0.4)
		over += step.seconds
		task.wait(over - (os.clock() - began))
	end
	task.spawn(scene.move, scene, main, main.home, 0.2, 0, STYLE.Quad)
	return cuts
end

local SNAP, BOWS = 0.42, 0.36 -- seconds of his acts until he snaps his fingers, and until his bow is at its lowest

-- Silence. He has turned his back on them, and the cuts are still in the air, until he snaps his fingers and all of them open. For
-- a moment longer they are on their feet. He bows, and they go down with him. early: how much of the silence is left out, in
-- seconds.
local function finale(stage, cuts, early)
	local scene, unit, foes, main = stage.scene, stage.unit, stage.foes, stage.main
	local ground, chest = main.ground, scene:chest(main) + v3(0, 0, 3.2)
	stage.began = FilmKit.place(stage, CFrame.lookAlong(ground + v3(3.7, 0, 7.4), v3(-0.35, 0, 1)), "snap") - early
	unit.actor:skip(early)
	local near = { ground + v3(3, 2.3, 14.9), ground + v3(1.7, 4.5, 3), 48 } -- from here he hides none of them
	scene:pan("behind", { ground + v3(2.6, 2.2, 16.6), ground + v3(1.4, 4.7, 3), 50 }, near, SNAP - early, STYLE.Sine)
	Moves.till(stage, SNAP)
	Audio.play("shade.snap")
	Audio.play("shade.sever")
	local white = stage.color:Lerp(Color3.new(1, 1, 1), 0.3)
	for i, cut in cuts do Strokes.slit(function() return cut end, white, 26, i % 3 == 1 and 1.9 or 0.9, 0.58, { hang = 0.25, grow = 0.4 }) end
	for i, foe in foes do
		if foe == main then continue end
		local cut = Strokes.along(scene:chest(foe) + v3(0, 0, 3), v3(1, i % 2 == 0 and 0.7 or -0.5, 0))
		Strokes.slit(function() return cut end, white, 16, 1.1, 0.58, { hang = 0.25, grow = 0.4 })
	end
	task.wait(0.09)
	ImpactFrames.play(stage, chest, { pattern = "cut", looks = { "vivid", "bright" }, struck = foes, from = chest + v3(-20, 3, 0) }) -- no dark one: the open cuts are as bright as the paper
	Strokes.crack(ground, "Gem", stage.color, 15, 1.5)
	Effects.light(ground + v3(0, 6, 4), stage.color, 4, 32, 0.8)
	for _, foe in foes do
		if not foe.fallen then foe.actor:stop(BOWS) end
		Strokes.wisps(foe.ground - v3(0, 0, 2.6), SHADE, 6, 8, 2.6, 0.6)
	end

	unit.actor:play("farewell", true)
	scene:pan("behind", near, { ground + v3(3.5, 2.7, 13.7), ground + v3(2.1, 4.3, 3), 46 }, 1.1, STYLE.Sine)
	task.wait(BOWS)
	Audio.play("shade.end")
	Effects.shockwave(ground + up * 0.3, stage.color, 36, 0.7)
	for _, foe in foes do
		foe.motion, foe.shove, foe.unlit = "crushed", 0, true
		Effects.burst(scene:chest(foe), "shard", stage.color, 12, 1.1)
		Effects.dustRing(foe.ground, 5, 0.8, 9)
	end
	FilmKit.shake(1.6)
	stage.star = 0.5 -- there has just been light enough
	stage.land()
	FilmKit.topple(stage) -- also after the last blow of all: they go down with him, and nobody waits for a picture of its own
end


function Sable.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	local actor, home, ground = unit.actor, unit.home, stage.main.ground
	FilmKit.opening(stage, nil, { behind = function()
		FilmKit.hang(stage, scene.CENTER, NIGHT, HORIZON, nil, function()
			eclipse(stage, home * v3(29, 27, 48), home * v3(-2, 2, -8), 21)
			eclipse(stage, ground + v3(-15, 30, -50), ground + v3(0, 2, 14), 17)
		end)
	end })

	-- The sun goes black behind him, and he asks for this dance
	FilmKit.night(stage, scene.CENTER, NIGHT, HORIZON, "cut")
	FilmKit.lamps(stage, home)
	actor:play("bow", true, true)
	FilmKit.settle()
	scene:pan("front", { home * v3(-2.7, 2.2, -8.6), home * v3(1, 4.2, 0), 52 }, { home * v3(-1.9, 2.3, -6.8), home * v3(0.6, 4, 0), 50 }, 0.66, STYLE.Quad)
	Audio.play("shade.bow")
	task.wait(0.58)
	Audio.play("shade.smoke", 0.9)
	Strokes.wisps(unit.spot.Position, SHADE, 7, 6.6, 1.7, 0.42)
	Effects.afterimage(actor.model, SHADE, 0.3, nil, home:VectorToWorldSpace(v3(-0.05, 0, -0.15))) -- only his shadow still holds out its hand, a little before him: he goes behind it
	task.wait()
	scene:hide(unit, true)
	task.wait(0.07)

	-- One, two, three …
	FilmKit.lamps(stage, CFrame.new(ground + v3(0, 0, 6)) * CFrame.Angles(0, math.pi, 0))
	finale(stage, waltz(stage, STEPS, 0.44), 0)
	task.wait(stage.last and 1.4 or 0.72)
end

---- The same with the films off, right after a cut-in. ready: what he does behind it

Sable.quick = { ready = {} }

-- He bows, and then there is only smoke
function Sable.quick.ready.ultimate(stage)
	stage.unit.actor:play("bow", true)
	Audio.play("shade.bow")
	task.delay(0.4, vanish, stage)
end

function Sable.quick.ultimate(stage)
	finale(stage, waltz(stage, { STEPS[1], STEPS[2], STEPS[3] }, 0.12), 0.3)
	if stage.last then return end
	task.wait(0.22)
	slip(stage)
end

Sable.doubles = { SHADE, SHADE, SHADE, SHADE, SHADE, sink = true }

return Sable
