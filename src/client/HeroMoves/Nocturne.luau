-- How Nocturne fights: golden scales, a dome of stained glass, and a lantern that falls like a comet. FilmKit explains
-- stage. She hovers behind the team, so her moves are staged around the team and its foes instead of around her place.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared

local Audio = require(script.Parent.Parent.Audio)
local CameraRig = require(script.Parent.Parent.CameraRig)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local GlassDome = require(script.Parent.Parent.GlassDome)
local ImpactFrames = require(script.Parent.Parent.ImpactFrames)
local RoseWindow = require(script.Parent.Parent.RoseWindow)
local ScreenFx = require(script.Parent.Parent.ScreenFx)
local Strokes = require(script.Parent.Parent.Strokes)
local UIKit = require(script.Parent.Parent.UIKit)
local Images = require(Shared.Data.Images)
local Props = Shared.Models.Props

local Nocturne = {}

local up, v3 = Vector3.yAxis, Vector3.new
local WHITE = Color3.new(1, 1, 1)
local ROSE, SHADOW = Color3.fromRGB(225, 60, 150), Color3.fromRGB(38, 20, 58)
local NIGHT_TOP, NIGHT_LOW = Color3.fromRGB(32, 20, 92), Color3.fromRGB(112, 36, 122)
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local random = Random.new()

---- Judgment of the Scales

-- The balance that she holds over the field: a beam, and a dish at each end of it. 1 is the one under the target, -1 the one that is
-- nearer to the team. They hang from the beam and swing when it tips.
local BEAM, DISH = 4.3, v3(2.9, 2.6, 2.9) -- half of the beam, and how large a dish is: 1 is from its middle to its rim
local HANGS, HELD = 4.55 * DISH.Y, 0.43 * BEAM -- how far a dish hangs below the beam, and the beam below her hand
local TIPPED = math.rad(31)
local ALONG = CFrame.Angles(0, math.pi / 2, 0) -- the beam lies along the field

-- With the next cut she is back in her place, unless the battle is over by then.
local function backAtCut(giant)
	CameraRig.atCut(function()
		if not giant.model:IsDescendantOf(workspace) then return end
		giant:loom(false, true)
		giant:glide(0)
		giant:rest(0.3)
		giant:skip(0.4)
	end)
end

local function newBalance(ground, seconds)
	local self = { goal = -TIPPED, speed = 0 } -- the target's dish lies on the ground
	local middle = CFrame.new(ground + v3(0, 0.1 + HANGS + BEAM * math.sin(TIPPED), BEAM * math.cos(TIPPED))) * ALONG
	local tilt, dishes = -TIPPED, {}
	local beam, rod = Strokes.new("Balance", "Regal", nil, seconds + 0.1)
	local holders = { rod.Parent }
	for _, side in { 1, -1 } do
		local draw, part = Strokes.new("Dish", "Regal", nil, seconds + 0.1)
		dishes[side] = { draw = draw, swing = 0, speed = 0 }
		table.insert(holders, part.Parent)
	end
	-- Gone together with the last view of it
	function self.goes()
		for _, holder in holders do Effects.untilCut(holder) end
	end
	self.hand = middle.Position + up * HELD
	-- The middle of a dish's floor
	function self.floor(side)
		return CFrame.new(middle * CFrame.Angles(0, 0, tilt) * v3(side * BEAM, BEAM * -0.055, 0)) * ALONG * CFrame.Angles(0, 0, dishes[side].swing) * CFrame.new(0, -HANGS, 0)
	end
	local last = os.clock()
	task.spawn(Effects.animate, seconds, function(t)
		local now = os.clock()
		local passed = math.min(now - last, 0.05)
		last = now
		self.speed += ((self.goal - tilt) * 170 - self.speed * 11) * passed
		tilt += self.speed * passed
		beam(middle * CFrame.Angles(0, 0, tilt), BEAM, math.max(0, 8 * t - 7), 1)
		for side, dish in dishes do
			dish.speed += (self.speed * side * 3 - dish.swing * 60 - dish.speed * 4) * passed
			dish.swing = math.clamp(dish.swing + dish.speed * passed, -0.26, 0.26) -- never through whoever stands on the other one
			dish.draw(self.floor(side), DISH, math.max(0, 8 * t - 7), 1)
		end
	end)
	return self
end

function Nocturne.basic(stage)
	local scene, giant, main = stage.scene, stage.unit.actor, stage.main
	local ground = main.ground
	scene:setActive(nil)

	-- Her hand goes up over the team
	local head = giant:headPosition()
	scene:pan("front", { head + v3(-9, -17, -29), head + v3(3, -5, 0), 56 }, { head + v3(-8, -16, -27), head + v3(4, -3, 0), 50 }, 0.5, STYLE.Quad)
	giant:play("judge")
	Audio.play("chain.judge")
	task.wait(0.42)

	-- She holds a balance over the field, and the target stands on one of its dishes
	local balance = newBalance(ground, 2.1)
	giant:hold(balance.hand)
	Audio.play("chain.scales")
	scene:pan("side", { ground + v3(27, 3.4, -7), ground + v3(0, 10.4, 6), 45 }, { ground + v3(25.4, 3.2, -6.4), ground + v3(0, 10, 6), 43 }, 0.9, STYLE.Quad)
	scene:alone(main)
	local facing = CFrame.Angles(0, math.rad(38), 0) * main.home.Rotation
	task.spawn(scene.ride, scene, main, function() return facing + balance.floor(1).Position end)
	main.actor:play("weighed", true)

	-- until a star falls into the other one
	local star, part = Strokes.new("Comet", "Regal", nil, 2)
	local pale = stage.color:Lerp(WHITE, 0.6)
	local function lies() return balance.floor(-1).Position + up * 2.1 end
	local place, spin = lies, os.clock()
	local shining = true
	Strokes.tail(part, Vector3.zero, pale, 1.6, 0.2)
	task.spawn(function()
		while shining do
			star(CFrame.new(place()) * CFrame.Angles(0.3, (os.clock() - spin) * 5, 0.2), 1.8, 0, 3)
			RunService.PreRender:Wait()
		end
		star(CFrame.identity, 1.8, 1)
	end)
	local fell = os.clock()
	place = function() return lies() + up * 22 * math.max(0, 1 - (os.clock() - fell) / 0.28) end
	Audio.play("chain.fall")
	task.wait(0.28)
	place = lies
	balance.goal = TIPPED
	Audio.play("chain.weigh")
	FilmKit.shake(0.6)
	Strokes.glint(lies(), stage.color, 6, 0.2)
	task.wait(0.52)

	-- He weighs too little. The star leaps over to him and comes down on his head, with him and the dish
	scene:pan("side", { ground + v3(14.4, 4.2, 2.4), ground + v3(0, 8.4, 2.2), 53 }, { ground + v3(13.2, 3.1, 2.2), ground + v3(0, 5, 1), 50 }, 0.5, STYLE.Quad, DIRECTION.In)
	scene:alone(main)
	balance.goes()
	backAtCut(giant)
	for _, tail in part:GetChildren() do -- or it would still reach up to where the star came from
		if tail:IsA("Trail") then tail:Clear() end
	end
	local from, leapt = lies(), os.clock()
	place = function()
		local t = math.min(1, (os.clock() - leapt) / 0.26)
		return from:Lerp(scene:chest(main) + up * main.height * 0.42, t) + up * 16 * t * (1 - t)
	end
	Audio.play("chain.fall", 1.15)
	task.wait(0.26)
	balance.goal, balance.speed = -TIPPED, -16
	place = function() return scene:chest(main) + up * main.height * 0.42 end
	task.wait(0.1)
	shining = false
	local chest = scene:chest(main)
	Audio.play("chain.verdict")
	ImpactFrames.play(stage, chest, { pattern = "close", looks = { "dark", "bright" }, struck = { main } })
	Effects.burst(chest, "shard", pale, 16, 1.1, -2)
	Effects.slabs(ground, 6, 4.6, 1.4, 0)
	Strokes.wave(ground, "Void", stage.color, 5.5, { tall = 1.6, seconds = 0.45 })
	Effects.shockwave(ground + up * 0.2, stage.color, 20, 0.5)
	Effects.light(chest, stage.color, 3, 24, 0.5)
	FilmKit.shake(1)
	main.shove, main.motion = 2.8, "reel"
	if stage.last then -- the camera draws back until one sees all of her behind what is left of him
		scene:look("side", ground + v3(26, 3.2, -6.4), ground + v3(0, 10.2, 5.8), 46, 0.8, STYLE.Quint)
	end
	stage.land()
	task.wait(0.5)
end

---- Twisted Sanctuary

function Nocturne.skill(stage)
	local scene, unit, foes = stage.scene, stage.unit, stage.foes
	local giant = unit.actor
	local center = FilmKit.middle(foes)
	scene:setActive(nil)
	ScreenFx.nameplate(unit.def, stage.name, 0.38)
	ScreenFx.speedLines(stage.color, 0.3)
	Audio.play("flourish", 0.7)
	local head = giant:headPosition()
	scene:pan("front", { head + v3(-8, -3, -15), head, 56 }, { head + v3(-6, -2, -12), head, 48 }, 0.5, STYLE.Quint)
	task.wait(0.42)

	-- Glass grows out of the ground around her foes, and she closes her hands over it
	giant:glide(center + v3(0, 0, 16), nil, true)
	giant:loom(1.6, true)
	giant:play("shelter")
	giant:skip(0.05)
	scene:pan("front", { center + v3(-6, 1.2, -23), center + v3(0, 8.6, 0), 66 }, { center + v3(-3.4, 1.6, -28), center + v3(0, 20, 6), 66 }, 0.8, STYLE.Sine, DIRECTION.InOut)
	local dome = GlassDome.new(center, 0.72, 3)
	for i, foe in foes do
		foe.unseen = true
		foe.actor:play(i % 2 == 0 and "startleLeft" or "startleRight")
	end
	Audio.play("chain.dome")
	Effects.animate(0.4, function(t) -- they are dark shapes behind the glass, with no line around them
		for _, foe in foes do foe.actor:shade(1 - 0.85 * math.max(0, 2 * t - 1)) end
	end)
	for _, foe in foes do foe.bare = os.clock() + 0.4 end
	task.wait(0.28)
	Audio.play("chain.close")
	FilmKit.shake(0.6)
	task.wait(0.12)

	-- Inside, whoever stands next to the glass beats against it, until it cracks
	local caught, away = nil, Vector3.zero
	for _, foe in foes do
		local way = foe.ground - center
		if not caught or way.Magnitude > away.Magnitude + 0.1 then caught, away = foe, way end
	end
	local out = away.X < -1 and -Vector3.xAxis or Vector3.xAxis
	for _, foe in foes do foe.actor:shade(1) end
	giant:glide(center + v3(0, 0, 27), nil, true) -- she must not reach in
	scene:put(caught, CFrame.lookAlong(center + out * (GlassDome.reach(4) - 3), out))
	caught.actor:play("trapped", true)
	scene:pan("front", { center + out * 6 + v3(0, 3, -6.8), center + out * 9 + v3(0, 4.3, 0), 64 }, { center + out * 6.5 + v3(0, 3, -6.2), center + out * 9.4 + v3(0, 4.4, 0), 60 }, 0.46, STYLE.Quad)
	scene:alone(caught)
	for more, when in { [0] = 0.17, 0.19, 0.14 } do
		task.wait(when)
		dome:crack(center + out, more == 2 and 5 or more)
		Audio.play("chain.crack", 1.15 - more * 0.12, 0.7 + more * 0.2)
		FilmKit.shake(0.3 + more * 0.15)
	end
	task.wait(0.04)

	-- She presses her hands together, and it bursts over them. They wanted to run from her
	local view = { center + v3(-5, 1.8, -19), center + v3(0, 7.8, 0), 64 }
	scene:pan("front", view, { center + v3(-4.4, 1.6, -16.5), center + v3(0, 6.8, 0), 62 }, 0.9, STYLE.Quad)
	giant:glide(center + v3(0, 0, 16), nil, true)
	for i, foe in foes do
		foe.thrown = foe.home * CFrame.Angles(0, math.pi + 0.35 * (i % 3 - 1), 0) * CFrame.new(0, 0, -1.4)
		scene:put(foe, foe.thrown * CFrame.new(0, 0, 1.4))
		foe.motion = "reel"
		foe.actor:play("brace", true)
	end
	task.wait(0.05) -- everyone is back
	Audio.play("chain.glass")
	ImpactFrames.play(stage, center + up * 5, { pattern = "close", struck = foes, things = { [dome.frames] = "light" }, view = view })
	for _, foe in foes do foe.unseen = nil end
	dome:burst()
	Effects.shockwave(center + up * 0.25, stage.color, 44, 0.7)
	Effects.light(center + up * 5, stage.color, 3, 40, 0.6)
	FilmKit.shake(1.4)
	stage.land()
	if stage.last then scene:look("front", center + v3(-7, 1.9, -29), center + v3(0, 11, 0), 62, 1, STYLE.Quint) end -- until one sees her face
	backAtCut(giant)
	task.wait(0.75)
end

---- Mercy of the Comet

local GOLD, PALE = Color3.fromRGB(255, 200, 120), Color3.fromRGB(255, 226, 248)

-- A star of glass that falls out of the sky, with a long tail and splinters behind it. where(time) returns its place, looking to
-- where it flies, and how far its points reach. burning: flames are all around it. They are for when it crosses the picture, from
-- the front they would only be rings. The next cut takes it away.
local function starfall(stage, where, seconds, burning)
	local dusky = stage.deep:Lerp(ROSE, 0.45)
	Strokes.comet(where, burning and { dusky, stage.color, GOLD } or {}, seconds, { "Comet", "Regal", 2.6, 2.4 })
	local place, size = where(0)
	local tail = Effects.makePart(place, Vector3.one, seconds)
	Effects.untilCut(tail)
	if not burning then Effects.halo(tail, size * 5, { { 1, dusky, 0.45 }, { 0.62, stage.color, 0.35 } }, -size) end
	for _, info in { { 12, 2.6, dusky, 0.35 }, { 8.5, 1.2, stage.color, 0.1 }, { 5.5, 0.42, PALE, 0 } } do -- length, width, colour, how clear
		Effects.tail(tail, Vector3.zero, Vector3.zAxis * size * info[1], size * info[2], info[3], info[4])
	end
	local sparks = Effects.emitter("shard", stage.color:Lerp(WHITE, 0.5), size * 0.09)
	sparks.EmissionDirection, sparks.SpreadAngle, sparks.Rate, sparks.Enabled, sparks.ZOffset = Enum.NormalId.Back, Vector2.new(40, 40), 60, true, -1
	sparks.Parent = tail
	task.spawn(Effects.animate, seconds, function(t) tail.CFrame = where(t * seconds) end)
end

-- Her foes turn around to what comes out of the sky behind them, dark against its light.
local function turnAround(stage)
	for i, foe in stage.foes do
		foe.actor:shade(0.4)
		stage.scene:put(foe, foe.home * CFrame.Angles(0, math.pi + 0.3 * (i % 3 - 1), 0))
		foe.actor:play("brace", true)
		foe.actor:skip(0.12 * (i % 3))
	end
end

-- The blow, and what it leaves behind: her foes on the ground with their faces to us, a ring of dust that runs outwards, glass
-- everywhere, and sparks that sink slowly. view: where one sees the blow from, change: what else is different after it.
local function crash(stage, foes, from, view, change)
	Audio.play("chain.crash")
	ImpactFrames.play(stage, foes + up * 5, { pattern = "comet", from = from, struck = stage.foes, view = view })
	if change then change() end
	for _, foe in stage.foes do
		foe.actor:shade(1)
		foe.thrown, foe.motion = foe.spot, "reel"
	end
	stage.scene:pan("front", { foes + v3(-6.4, 1.3, -17), foes + v3(1.6, 8.4, 6), 64 }, { foes + v3(-5, 1.5, -15.6), foes + v3(1.6, 8.8, 6), 60 }, 1.2, STYLE.Quad)
	Strokes.crack(foes, "Gem", stage.color, 20, 2)
	Effects.dustRing(foes, 34, 1.5, 16, stage.color:Lerp(NIGHT_TOP, 0.45))
	Effects.shockwave(foes + up * 0.3, stage.color, 70, 1)
	Effects.slabs(foes, 14, 11, 2.4, 0.25)
	GlassDome.shatter(foes, 34, 1.6)
	Effects.light(foes + up * 6, stage.color, 4, 50, 0.9)
	local air = Effects.makePart(CFrame.new(foes + up * 18), v3(44, 1, 30), 2)
	local sparks = Effects.emitter("starlet", stage.color:Lerp(WHITE, 0.5), 0.8)
	sparks.EmissionDirection, sparks.SpreadAngle, sparks.Speed, sparks.Lifetime = Enum.NormalId.Bottom, Vector2.new(20, 20), NumberRange.new(4, 10), NumberRange.new(1.2, 2)
	sparks.Drag, sparks.Acceleration = 0.4, Vector3.zero
	sparks.Parent = air
	sparks:Emit(70)
	Audio.play("chain.mercy")
	Audio.duck(0.5, 1.5)
	FilmKit.shake(stage.salvation and 3 or 2.2)
	stage.land()
end

function Nocturne.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	local giant = unit.actor
	local center, foes = scene.CENTER, FilmKit.middle(stage.foes)
	local size = stage.salvation and 17 or 13.5 -- how far the points of the falling star reach

	-- The face that isn't there, and the name of the move
	giant:glide(0, nil, true)
	scene:setActive(nil)
	ScreenFx.bars(true)
	ScreenFx.title(unit.def, stage.name, 0.8)
	ScreenFx.speedLines(stage.color:Lerp(WHITE, 0.3), 0.28)
	FilmKit.dusk(stage)
	local head = giant:headPosition()
	scene:pan("front", { head + v3(-6, -8, -24), head + v3(0, 0.5, 0), 60 }, { head + v3(-3, -6, -19), head + v3(0, 1, 0), 54 }, 1.1, STYLE.Quint)
	Audio.play("chain.open")
	Audio.duck(0.35, 0.4)
	for i = 1, 8 do Effects.burst(giant.halo:rim(i / 8), "glow", stage.color, 4, 1.5) end -- none in front of her empty face
	task.wait(1.02)

	-- Night falls. She towers over the team, lifts a star of glass over everyone, and lets it go
	local behind = giant.anchor.Position
	local eye = behind + v3(4.4, 1.3, -30)
	local star, body
	FilmKit.sweep(stage, function()
		FilmKit.night(stage, center, NIGHT_TOP, NIGHT_LOW, 0)
		FilmKit.lamps(stage, giant.anchor, 3)
		giant:loom(true, true)
		giant:play("summon")
		giant:skip(0.02)
		FilmKit.attend(stage, "gaze", 4)
		scene:pan("front", { behind + v3(9, 1.5, -33), behind + up * 16, 68 }, { eye, behind + up * 20, 72 }, 1.5, STYLE.Sine, DIRECTION.Out)
		RoseWindow.open(CFrame.lookAt(behind + v3(0, 30, 24), eye), 96, 1.6, 1.1, stage.night)
		star, body = Strokes.new("Comet", "Regal", nil, 1.6)
		Effects.untilCut(body.Parent)
	end)
	Effects.sigil(behind + up * 0.2, stage.color, 40, 2)
	Audio.play("chain.summon")
	Strokes.tail(body, Vector3.zero, PALE, 5, 0.3)
	local began = os.clock()
	task.spawn(Effects.animate, 1.5, function()
		local time = os.clock() - began
		local gone = math.max(0, time - 0.96)
		star(CFrame.new(giant.held.WorldPosition + up * (5.4 + 620 * gone ^ 2)) * CFrame.Angles(math.pi / 2, 0, time * 3), 4.6 * math.clamp(time / 0.35, 0.02, 1), 0, 2.4)
	end)
	task.wait(0.94)
	Audio.play("chain.launch")
	Effects.shockwave(behind + up * 0.3, stage.color, 70, 0.9)
	FilmKit.shake(0.7)
	task.wait(0.4)

	-- It comes back out of the sky, over the heads of the team
	local from, to = foes + v3(-46, 128, -128), foes + up * size * 0.35
	local way = to - from
	local function at(share) return CFrame.lookAlong(from + way * share, way) end
	local high = foes + v3(26, 128, -140)
	Effects.show(giant.model, false) -- the camera stands right in front of her
	for ally in stage.attending or {} do
		scene:put(ally, ally.home)
		ally.actor:play("gaze", true, true)
	end
	scene:pan("behind", { behind + v3(-5.8, 2, -6), high:Lerp(foes, 0.24), 58 }, { behind + v3(-4.4, 2.4, -7), high:Lerp(foes, 0.32), 60 }, 0.45, STYLE.Quad)
	starfall(stage, function(time) return CFrame.lookAlong(high + v3(-60, -46, 6) * time, v3(-60, -46, 6)), size end, 0.6)
	Audio.play("chain.comet", 0.75, 0.6)
	task.wait(0.42)

	-- From far away its tail reaches across the whole sky
	Effects.show(giant.model, true)
	Effects.show(giant.lantern, false) -- one light in the sky is enough
	giant.lantern.LocalTransparencyModifier = 1
	scene:pan("front", { center + v3(124, 34, -94), center + v3(-30, 74, -62), 54 }, { center + v3(108, 24, -80), center + v3(-10, 30, -24), 54 }, 0.55, STYLE.Linear)
	starfall(stage, function(time) return at(0.2 + 0.9 * time), size end, 0.7, true)
	Audio.play("chain.comet", 0.9, 0.8)
	Audio.duck(0, 0.9)
	task.wait(0.52)

	-- And then it is right above them
	turnAround(stage)
	local view = { foes + v3(-10, 1.2, 14), foes + v3(1.4, 11.5, -6), 70 }
	scene:pan("behind", { foes + v3(-11.4, 1.3, 15.4), foes + v3(-3, 19, -12), 72 }, view, 0.46, STYLE.Quad)
	starfall(stage, function(time) return at(0.66 + 0.34 * math.min(1, time / 0.45) ^ 1.5), size end, 0.5)
	Audio.play("chain.comet", 1.1)
	for i = 1, 3 do
		task.wait(0.148)
		FilmKit.shake(0.4 + i * 0.3)
	end

	-- The goddess stands small behind what is left
	crash(stage, foes, from, view, function()
		giant:loom(false, true)
		giant:play("mercy")
		giant:skip(0.25)
	end)
	task.wait(1.1)
end

---- The same with the films off, right after a cut-in

Nocturne.quick = {}

function Nocturne.quick.ultimate(stage)
	local scene, giant = stage.scene, stage.unit.actor
	local foes = FilmKit.middle(stage.foes)
	giant:play("mercy")
	turnAround(stage)
	local from, to = foes + v3(-30, 76, -62), foes + up * 4
	local way = to - from
	local view = { foes + v3(-10, 1.2, 14), foes + v3(1.4, 11.5, -6), 70 }
	scene:pan("behind", { foes + v3(-11.4, 1.3, 15.4), foes + v3(-3, 19, -12), 72 }, view, 0.5, STYLE.Quad)
	starfall(stage, function(time) return CFrame.lookAlong(from + way * math.min(1, time / 0.5) ^ 1.6, way), stage.salvation and 13 or 10 end, 0.56)
	Audio.play("chain.comet", 1.1)
	task.wait(0.48)
	crash(stage, foes, from, view)
	giant:rest(0.5)
	task.wait(0.7)
end

return Nocturne
