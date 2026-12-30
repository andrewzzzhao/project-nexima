-- How Nocturne fights: golden scales, a dome of stained glass, and a star that falls like a comet. FilmKit explains stage. She
-- hovers behind the team, so her moves are staged around the team and its foes instead of around her place.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Models, Outline = Shared.Models, require(Shared.Outline)
local Audio = require(script.Parent.Parent.Audio)
local CameraRig = require(script.Parent.Parent.CameraRig)
local Drape = require(script.Parent.Parent.Drape)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local GlassDome = require(script.Parent.Parent.GlassDome)
local GlassStar = require(script.Parent.Parent.GlassStar)
local ImpactFrames = require(script.Parent.Parent.ImpactFrames)
local PlayerState = require(script.Parent.Parent.PlayerState)
local RoseWindow = require(script.Parent.Parent.RoseWindow)
local ScreenFx = require(script.Parent.Parent.ScreenFx)
local Strokes = require(script.Parent.Parent.Strokes)
local Surfaces = require(script.Parent.Parent.Surfaces)
local UIKit = require(script.Parent.Parent.UIKit)

local Nocturne = {}

local up, v3 = Vector3.yAxis, Vector3.new
local WHITE = Color3.new(1, 1, 1)
local ROSE = Color3.fromRGB(225, 60, 150)
local NIGHT_TOP, NIGHT_LOW = Color3.fromRGB(32, 20, 92), Color3.fromRGB(112, 36, 122)
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection

---- Judgment of the Scales

-- The balance that she holds over the field. It is like the small ones on her palms, but so large that a foe stands in one of its
-- dishes: 1 is that one, -1 the one in front of her, for the star. They hang from the beam and swing when it tips.
local GOLD, BRIGHT = Color3.fromRGB(255, 205, 90), Color3.fromRGB(255, 238, 176)
local SHEEN = 0.76 -- how much of their own shading shows through their gold
local BEAM, PAN = 6.6, v3(7.8, 11.6, 7.8) -- half of the beam, and how large a dish is with its chains
local HANGS = 0.93 * PAN.Y -- how far the floor of a dish is below the beam
local GLINT = v3(-0.36, -0.27, -0.36) -- where light catches on the edge of a dish, as a share of its size
local TIPPED = math.rad(24)
local ALONG = CFrame.Angles(0, math.rad(115), 0) -- the beam lies along the field, and the star's dish is a bit nearer to the camera
local HELD, ROD = v3(-0.5, 3, -1.1), 0.36 -- where her wrist is, from the middle of the beam, and how thick the rod between her palm and the beam is
local TURNED, TALL = 40, 1.2 -- degrees that she turns to the camera, and how many times as large as usual she is
local RIBBON = 0.45 -- how long the ribbon behind the star is, as a share of its way
local STAR = 3.1 -- how far the points of the star reach

-- With the next cut she is back in her place, with her lantern and her scales, unless the battle is over by then.
local function backAtCut(unit)
	local giant = unit.actor
	CameraRig.atCut(function()
		unit.stored = nil
		if not giant.model:IsDescendantOf(workspace) then return end
		giant:vanish()
		giant:loom(false, true)
		giant:settle()
		if giant.leaves then return end -- it was her last move
		giant:rest(0.3)
		giant:skip(0.4)
	end)
end

-- giant: she holds it, and her arm gives way when something heavy falls into it. size: how many times as large as usual both are,
-- for a guardian. It is there until the camera cuts.
local function newBalance(giant, ground, size, seconds)
	local self = { goal = -TIPPED, speed = 0, drop = 0, model = Instance.new("Model"), dishes = {} } -- the target's dish lies on the ground
	local half, hangs = BEAM * size, HANGS * size
	local middle = ALONG + ground + up * (0.1 + hangs + half * math.sin(TIPPED)) - ALONG * v3(half * math.cos(TIPPED), 0, 0)
	local holder = Effects.makePart(middle, Vector3.one, seconds)
	Effects.untilCut(holder)
	CameraRig.atCut(function() self.gone = true end)
	local function piece(source, large)
		local part = source:Clone()
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Size, part.Parent = large, self.model
		return part
	end
	local form = Models.Nocturne.Beam
	local scale = half / 2.65 -- there its dishes hang
	local beam, offset = piece(form, form.Size * scale), CFrame.new(form.Hinge.Position * -scale)
	local rod = piece(Instance.new("Part"), Vector3.one)
	rod.Shape, rod.Material, rod.Color = Enum.PartType.Cylinder, Enum.Material.SmoothPlastic, GOLD
	for _, side in { 1, -1 } do
		local dish = piece(Models.Props.ScalePan, PAN * size)
		Surfaces.glint(dish, dish.Size * GLINT, 1.1 * size, BRIGHT)
		self.dishes[side] = { part = dish, swing = 0, speed = 0 }
	end
	-- Gold with a light of its own, so that it stands out before her gown
	UIKit.new("PointLight", { Color = GOLD, Brightness = 0.7, Range = 30 * size }, beam)
	self.model.Parent = holder
	local edge = Outline(self.model)
	edge.FillColor, edge.FillTransparency, edge.OutlineColor = GOLD, SHEEN, BRIGHT

	giant:loom(size * TALL, true)
	giant:hold(middle * (HELD * size), TURNED)
	local arm, sunk, tilt = giant.anchor, 0, -TIPPED
	local function hook(side) -- where a dish hangs, and how it swings there
		local place = (middle - up * sunk) * CFrame.Angles(0, 0, tilt) * v3(side * half, half * -0.06, 0)
		return CFrame.new(place) * ALONG * CFrame.Angles(0, 0, self.dishes[side].swing)
	end
	-- The middle of a dish's floor
	function self.floor(side) return hook(side) * CFrame.new(0, -hangs, 0) end
	-- It flies to splinters
	function self.shatter(side)
		local dish = self.dishes[side]
		self.dishes[side] = nil
		dish.part:Destroy()
		Effects.burst(ground + up * 2, "shard", GOLD, 22, 1.2, 1)
		Effects.burst(ground + up * 5, "sparkle", BRIGHT, 14, 0.7, 1)
	end
	local last = os.clock()
	local function step()
		local now = os.clock()
		local passed = math.min(now - last, 0.05)
		last = now
		self.speed += ((self.goal - tilt) * 170 - self.speed * 11) * passed
		tilt += self.speed * passed
		self.drop += (-sunk * 90 - self.drop * 8) * passed
		sunk = math.max(0, sunk + self.drop * passed)
		if not self.gone then giant.anchor = arm - up * sunk end
		beam.CFrame = (middle - up * sunk) * CFrame.Angles(0, 0, tilt) * offset
		local palm, heart = giant:hand(-1), middle.Position - up * sunk
		rod.Size = v3((palm - heart).Magnitude, ROD * size, ROD * size)
		rod.CFrame = CFrame.lookAt((palm + heart) / 2, heart) * CFrame.Angles(0, math.pi / 2, 0)
		for side, dish in self.dishes do
			dish.speed += (self.speed * side * 3 - dish.swing * 60 - dish.speed * 4) * passed
			dish.swing = math.clamp(dish.swing + dish.speed * passed, -0.26, 0.26) -- never through whoever stands on the other one
			dish.part.CFrame = hook(side) * CFrame.new(0, PAN.Y * size * -0.48, 0)
		end
	end
	step()
	task.spawn(Effects.animate, seconds, step)
	return self
end

function Nocturne.basic(stage)
	local scene, giant, main = stage.scene, stage.unit.actor, stage.main
	local ground, size = main.ground, main.bulk
	local function field(x, y, z) return ground + v3(x, y, z) * size end
	scene:setActive(nil)

	-- Her hand goes up over the team, and a star of glass lights up over it
	giant:settle()
	giant.thread.Enabled = false -- until she is back in her place: one doesn't see where it ends
	local head = giant:headPosition()
	scene:pan("front", { head + v3(-9, -14.5, -29), head + v3(3, -2, 0), 52 }, { head + v3(-8, -14.5, -27), head + v3(4, -1.6, 0), 50 }, 0.5, STYLE.Quad)
	giant:play("judge")
	Audio.play("chain.judge")
	Effects.foreshow(Models.Nocturne.RoseStar, 0.5)
	local star, began, shining = GlassStar.new(STAR * size, 2.8, 1.3), os.clock(), true
	local pale = stage.color:Lerp(WHITE, 0.6)
	local place = function() return giant:hand(1) + up * STAR end
	local function draw(grown) star:place(CFrame.new(place()), CFrame.Angles(0.24, (os.clock() - began) * 3.4, 0.16), grown) end
	Effects.animate(0.42, function(t) draw(0.02 + 0.98 / size * (1 - (1 - math.min(1, t * 1.6)) ^ 3)) end)

	-- She stands behind a balance that she holds over the field, and her foe is in one of its dishes. The camera lies on the ground,
	-- looks up at all of it, and stays there until the end
	scene:pan("side", { field(22.4, 1.4, -7.8), field(0, 12.2, 6.6), 62 }, { field(21, 1.3, -7.2), field(0, 12, 6.5), 61 }, 0.8, STYLE.Quad)
	scene:store(stage.unit, true)
	local balance = newBalance(giant, ground, size, 3.2)
	backAtCut(stage.unit)
	Effects.untilCut(star.heart)
	Audio.play("chain.scales")
	scene:alone(stage.unit, main)
	scene:unlabel()
	-- One sees their face between two of the four chains. The dish is hollow: no foot goes through it
	local facing = CFrame.Angles(0, math.rad(115), 0) * main.home.Rotation + up * 1.1 * size
	task.spawn(scene.ride, scene, main, function() return balance.dishes[1] and facing + balance.floor(1).Position end)
	main.actor:play("weighed", true)

	-- until she lets the star fall into the other one
	local function lies() return balance.floor(-1).Position + up * STAR * 0.9 * size end
	local hangs = giant:hand(1) - up * STAR * 1.2 * size
	place = function() return hangs end
	task.spawn(function()
		while shining do
			draw()
			RunService.PreRender:Wait()
		end
		star:destroy()
	end)
	-- It flies along a way: way(s) is a place on it, with s from 0 to 1. A ribbon of light runs behind it
	local function fly(way, seconds, wide)
		local start = os.clock()
		place = function() return way(math.min(1, (os.clock() - start) / seconds)) end
		Strokes.ribbon(way, stage.color, wide, seconds * (1 + RIBBON), { long = RIBBON, point = 0.05, heart = pale, soft = ROSE })
	end
	local dish = lies()
	fly(function(s) return hangs:Lerp(dish, s) + up * 20 * size * (s - s * s) end, 0.3, 1.5 * size)
	Audio.play("chain.fall")
	task.wait(0.3)
	place = lies
	balance.goal, balance.drop = TIPPED, 9
	Audio.play("chain.weigh")
	FilmKit.shake(0.7)
	Strokes.glint(lies(), GOLD, 8, 0.22)
	task.wait(0.09) -- the dish comes down
	local floor = balance.floor(-1).Position * v3(1, 0, 1) + up * ground.Y
	CameraRig.dip = 0.8
	Effects.dustRing(floor, 8, 0.5, 9)
	Effects.slabs(floor, 5, 4.4, 1, 0.05)
	task.wait(0.34)

	-- He weighs too little. The star leaps over the beam, stays above him for a breath, she bows her head, and it comes down on him
	scene:look("side", field(19.4, 1.2, -6.6), field(0, 11.8, 6.4), 61, 0.55, STYLE.Sine, DIRECTION.InOut)
	local function crown() return scene:chest(main) + up * main.height * 0.42 end
	local high = 7.4 * size
	local from, over = lies(), crown() + up * high
	local arc = v3(18 * size, over.Y - from.Y + 8 * size, -8 * size) -- between her hand and the camera
	fly(function(s) return from:Lerp(over, s) + arc * (s - s * s) end, 0.26, 1.5 * size)
	balance.goal, balance.speed, balance.drop = TIPPED * 0.62, 1.6, 4 -- it pushes itself off, and the empty dish comes up again
	Audio.play("chain.fall", 1.15)
	giant:play("verdict")
	task.wait(0.32)
	Strokes.glint(over, GOLD, 11, 0.16)
	task.wait(0.05)
	local struck = os.clock()
	place = function() return crown() + up * high * math.max(0, 1 - ((os.clock() - struck) / 0.09) ^ 2) end
	task.wait(0.07)
	balance.goal, balance.speed, balance.drop = -TIPPED, -14, 7
	task.wait(0.08)
	shining = false
	local chest = scene:chest(main)
	Audio.play("chain.verdict")
	ImpactFrames.play(stage, chest, { pattern = "drop", looks = { "dark", "bright" }, struck = { main }, things = { [balance.model] = "light" } })
	balance.shatter(1)
	balance.goal = TIPPED * 0.8
	Effects.burst(chest, "shard", pale, 16, 1.1, -2)
	Effects.slabs(ground, 8, 5.4, 1.7, 0.08)
	Strokes.crack(ground, "Gem", stage.color, 13, 0.9)
	Effects.dustRing(ground, 11, 0.7, 11)
	Effects.shockwave(ground + up * 0.2, stage.color, 22, 0.5)
	Effects.light(chest, stage.color, 3, 24, 0.5)
	FilmKit.shake(1.2)
	CameraRig.dip = 1
	main.shove, main.motion = 2.8, "reel"
	scene.unlabeled = nil
	if stage.last then -- the camera draws back until one sees all of her behind what is left of him
		scene:look("side", field(28, 2.6, -9), field(0, 13.4, 8), 54, 0.8, STYLE.Quint)
	end
	stage.land()
	task.wait(0.44)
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
	giant:settle()
	local head = giant:headPosition()
	scene:pan("front", { head + v3(-8, -3, -15), head, 56 }, { head + v3(-6, -2, -12), head, 48 }, 0.5, STYLE.Quint)
	task.wait(0.42)

	-- Glass grows out of the ground around her foes, and she closes her hands over it. The camera goes around it meanwhile, from
	-- them to her, but not so far that her sleeve would hang before her head
	scene:store(unit, true)
	giant:settle(center + v3(0, 0, 12))
	giant:loom(1.6, true)
	giant:play("shelter")
	giant:skip(0.05)
	scene:pan("front", { center + v3(-3, 1.4, -23), center + v3(0, 8, 0), 64 }, { center + v3(-14, 1.8, -24.5), center + v3(0.5, 16, 4), 62 }, 0.72, STYLE.Sine, DIRECTION.InOut)
	local dome = GlassDome.new(center, 0.72, 3.2)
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

	-- Inside, whoever stands next to the glass beats against it. Light climbs up behind the panes, row by row, and falls on them
	local caught, away = nil, Vector3.zero
	for _, foe in foes do
		local way = foe.ground - center
		if not caught or way.Magnitude > away.Magnitude + 0.1 then caught, away = foe, way end
	end
	local out = away.X < -1 and -Vector3.xAxis or Vector3.xAxis
	for _, foe in foes do foe.actor:shade(1) end
	giant:settle(center + v3(0, 0, 27)) -- she must not reach in
	scene:put(caught, CFrame.lookAlong(center + out * (GlassDome.reach(4) - 3), out))
	caught.actor:play("trapped", true)
	scene:pan("front", { center + out * 5.4 + v3(0, 2.2, -7.4), center + out * 8.6 + v3(0, 5.4, 0), 68 }, { center + out * 6 + v3(0, 2.2, -6.8), center + out * 9.2 + v3(0, 5.5, 0), 64 }, 0.66, STYLE.Quad)
	scene:alone(caught)
	dome:dawn(caught.spot.Position, 0.52)
	for i, wait in { 0.17, 0.19, 0.17 } do
		task.wait(wait)
		dome:crack(center + out + v3(0, 0, ({ 0.13, -0.1, 0.02 })[i]), ({ 3.4, 5.6, 4.4 })[i], 1.8 + i)
		Audio.play("chain.crack", 1.27 - i * 0.12, 0.5 + i * 0.2)
		FilmKit.shake(0.15 + i * 0.15)
	end
	task.wait(0.13)

	-- Her hands press down on it from above until it bursts over them. They wanted to run from her. For a moment everything hangs in
	-- the air, and one sees her empty face over it
	local view = { center + v3(-6.4, 1.7, -28), center + v3(0, 12.4, 0), 62 }
	scene:pan("front", view, { center + v3(-7, 1.7, -30), center + v3(0, 13.2, 0), 62 }, 1, STYLE.Quad, DIRECTION.InOut)
	giant:settle(center + v3(0, 0, 16))
	giant:play("crush")
	giant:skip(0.02)
	for i, foe in foes do
		foe.thrown = foe.home * CFrame.Angles(0, math.pi + 0.35 * (i % 3 - 1), 0) * CFrame.new(0, 0, -1.4)
		scene:put(foe, foe.thrown * CFrame.new(0, 0, 1.4))
		foe.motion = "reel"
		foe.actor:play("brace", true)
	end
	scene:unlabel()
	stage.pause = 0.3 -- what lasts comes when one has read the numbers
	task.wait(0.09)
	dome:press()
	dome:crack(center + v3(-1.6, 0, -8), 9, 7, true)
	Audio.play("chain.crack", 0.8, 1.1)
	FilmKit.shake(0.8)
	task.wait(0.09)
	Audio.play("chain.glass")
	ImpactFrames.play(stage, center + up * 5, { pattern = "close", struck = foes, things = { [dome.frames] = "light" }, view = view })
	Audio.play("chain.shards")
	dome:burst()
	for _, foe in foes do foe.unseen = nil end
	Effects.shockwave(center + up * 0.25, stage.color, 44, 0.7)
	Effects.dustRing(center, 15, 0.6, 12)
	Effects.light(center + up * 5, stage.color, 3, 40, 0.6)
	FilmKit.shake(1.4)
	CameraRig.dip = 1
	stage.land()
	if stage.last then scene:look("front", center + v3(-7, 1.9, -29), center + v3(0, 11, 0), 62, 1, STYLE.Quint) end -- until one sees her face
	backAtCut(unit)
	task.wait(0.4)
end

---- Mercy of the Comet

local MERCY = "One star falls, so that all may rest." -- what she says
local BRIGHT_PANES = 1.1 -- how much the window behind her shines
local PALE = Color3.fromRGB(255, 226, 248)

-- A great star of glass that falls out of the sky, with a long tail of light and splinters behind it, until the next cut.
-- where(time) returns its place, looking to where it flies. shine: how brightly its glass glows, long: how far its tail reaches.
local function starfall(where, size, seconds, shine, long)
	local star = GlassStar.new(size, seconds + 0.1, shine)
	Effects.untilCut(star.heart)
	local function draw(time) -- it rolls, and always shows the camera a broad side
		local place = where(time)
		star:place(place, CFrame.lookAt(place.Position, workspace.CurrentCamera.CFrame.Position) * CFrame.Angles(0, 0.5, 0) * CFrame.Angles(0, 0, time * 2.4))
	end
	draw(0)
	star:stream(long, 90)
	task.spawn(Effects.animate, seconds, function(t) draw(t * seconds) end)
end

-- Somebody's line turns into the light of what comes down, until a blow takes it away again.
local function lit(unit, seconds)
	local outline = unit.actor.outline
	outline:SetAttribute("Dark", outline:GetAttribute("Dark") or outline.OutlineColor)
	Effects.tween(outline, seconds, { OutlineColor = PALE }, STYLE.Quad, DIRECTION.In)
end

-- Her foes turn around to what comes out of the sky behind them, dark against its light, which floods the ground and their backs.
local function turnAround(stage, foes, seconds)
	for i, foe in stage.foes do
		for k, share in { 0.35, 0.5, 0.72, 1 } do task.delay(seconds * (k - 1) * 0.28, foe.actor.shade, foe.actor, share) end
		lit(foe, seconds)
		stage.scene:put(foe, foe.home * CFrame.Angles(0, math.pi + 0.3 * (i % 3 - 1), 0))
		foe.actor:play("brace", true)
		foe.actor:skip(0.12 * (i % 3))
	end
	for _, side in { -1, 1 } do
		local lamp = Effects.makePart(CFrame.new(foes + v3(side * 9 - 3, 8, 7)), Vector3.one, seconds)
		local light = UIKit.new("PointLight", { Color = side < 0 and stage.color or ROSE, Brightness = 1, Range = 34 }, lamp)
		Effects.tween(light, seconds, { Brightness = 7 }, STYLE.Quad, DIRECTION.In)
		Effects.untilCut(lamp)
	end
end

-- The last picture before the blow: from behind her foes one sees the star come out of the sky, down to a place. It begins as a tenth of
-- the picture and becomes larger evenly until it fills it: that is, it comes closer by the same share in every frame. Its tail leads past
-- the camera out of the picture, or one would not see it. Returns the view, and where it comes from.
local COMES, NEARER = 0.45, 0.11 -- seconds, and how far away it still is at the end, as a share
local function dive(stage, foes, to, size)
	local view = { foes + v3(-10, 1.2, 14), foes + v3(1.4, 11.5, -6), 70 }
	local from, out = view[1] + v3(-68, 132, -110), view[1] + v3(-74, 84, -42)
	turnAround(stage, foes, 0.5)
	stage.scene:pan("behind", { foes + v3(-11.4, 1.3, 15.4), foes + v3(-11.5, 15.5, -13), 72 }, view, 0.46, STYLE.Quad, DIRECTION.In)
	starfall(function(time)
		local place = from:Lerp(to, (1 - NEARER ^ math.min(1, time / COMES)) / (1 - NEARER))
		return CFrame.lookAlong(place, place - out)
	end, size, 0.5, 0.95, size * 8)
	Audio.play("chain.comet", 1.1)
	return view, from
end

-- The blow, and what it leaves behind: a dome of light stands over the arena for a moment, its wave throws her foes and the camera
-- back, and the floor breaks. Then glass lies everywhere, one reads the numbers over their heads, and only after that sparks sink slowly.
-- The right side of the picture is free for the sum. view: where one sees the blow from, change: what else is different after it.
local function crash(stage, foes, from, view, change)
	stage.pause = 0.5
	if stage.numbers then stage.numbers = { size = 0.6, wait = 0.12, level = true } end
	local shatter = GlassDome.shards(foes, 34, 1.6)
	Audio.play("chain.crash")
	ImpactFrames.play(stage, foes + up * 5, { pattern = "comet", from = from, struck = stage.foes, view = view })
	if change then change() end
	local eye, way = foes + v3(10, 3.4, -33), v3(-11.6, 0, 39).Unit -- where the camera comes to rest, and where it looks
	local tallest = 0
	for _, foe in stage.foes do
		if not foe.def.look then tallest = math.max(tallest, foe.height) end
	end
	for _, foe in stage.foes do
		foe.actor:shade(1)
		foe.thrown, foe.motion = foe.spot * CFrame.new(0, 0, 4), "reel"
		if not foe.def.look then -- right over them, all at one height of the picture, and not on her
			local place = foe.thrown.Position
			foe.tells = v3(place.X, eye.Y + (foes.Y + tallest * 0.43 - eye.Y) * (place - eye):Dot(way) / (foes - eye):Dot(way), place.Z)
		end
	end
	stage.scene:pan("front", { foes + v3(9, 2.8, -29), foes + v3(-1.6, 7, 6), 42 }, { foes + v3(10, 3.4, -33), foes + v3(-1.6, 7.6, 6), 40 }, 0.4, STYLE.Quint)
	CameraRig.atCut(function()
		for _, foe in stage.foes do foe.tells = nil end
	end)
	for i, color in { ROSE, stage.color } do
		local dome = Effects.makePart(CFrame.new(foes), Vector3.one * 8, 0.4)
		dome.Shape, dome.Material, dome.Color, dome.Transparency = Enum.PartType.Ball, Enum.Material.Neon, Effects.neon(color), 0.5 + i * 0.1
		Effects.tween(dome, 0.2, { Size = Vector3.one * (24 + 5 * i), Transparency = 1 }, STYLE.Quad)
	end
	Strokes.crack(foes + v3(0, 0, 3), "Gem", stage.color, 18, 2) -- it ends before the rim of the stage
	Effects.dustRing(foes, 16, 0.9, 14)
	Effects.shockwave(foes + up * 0.3, stage.color, 28, 0.5)
	Effects.slabs(foes, 12, 8, 2.2, 0.3, true)
	Effects.slabs(foes, 14, 14, 3, 0.36, true)
	shatter()
	Effects.light(foes + up * 6, stage.color, 4, 50, 0.9)
	local air = Effects.makePart(CFrame.new(foes + up * 18), v3(44, 1, 30), 2)
	local sparks = Effects.emitter("starlet", stage.color:Lerp(WHITE, 0.5), 0.8)
	sparks.EmissionDirection, sparks.SpreadAngle, sparks.Speed, sparks.Lifetime = Enum.NormalId.Bottom, Vector2.new(20, 20), NumberRange.new(4, 10), NumberRange.new(1.2, 2)
	sparks.Drag, sparks.Acceleration = 0.4, Vector3.zero
	sparks.Parent = air
	task.delay(0.7, sparks.Emit, sparks, 40)
	Audio.play("chain.mercy")
	Audio.duck(0.5, 1.5)
	FilmKit.shake(stage.salvation and 3 or 2.2)
	CameraRig.dip = 1
	stage.land()
end

function Nocturne.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	local giant = unit.actor
	local center, foes = scene.CENTER, FilmKit.middle(stage.foes)
	local size = stage.salvation and 17 or 13.5 -- how far the points of the falling star reach

	-- Before her empty face a star lights up between her palms, and her hands close around it
	scene:store(unit, true) -- one light in the sky is enough
	scene:setActive(nil)
	ScreenFx.bars(true)
	ScreenFx.title(unit.def, stage.name, 0.8, MERCY)
	ScreenFx.speedLines(stage.color:Lerp(WHITE, 0.3), 0.28)
	FilmKit.dusk(stage)
	giant:settle()
	giant:play("gather")
	giant:skip(0.02)
	local head = giant:headPosition()
	scene:pan("front", { head + v3(-9, -6.6, -27), head + v3(4.4, -2.8, 0), 58 }, { head + v3(-4, -6, -21), head + v3(5.4, -4.2, 0), 53 }, 1.1, STYLE.Quint)
	Audio.play("chain.open")
	Audio.duck(0.35, 0.4)
	for i = 1, 8 do Effects.burst(giant.halo:rim(i / 8), "glow", stage.color, 4, 1.5) end -- none in front of her empty face
	local small = GlassStar.new(2, 1.2, 1.4)
	Effects.untilCut(small.heart)
	Effects.foreshow(Models.Nocturne.RoseStar, 3) -- until it fills the picture
	Effects.gather(giant:palms(), GOLD, 7, 0.5)
	task.spawn(Effects.animate, 1.1, function(t)
		local opens, shuts = math.clamp(t / 0.3, 0.02, 1), math.clamp((t - 0.66) / 0.22, 0, 1)
		small:place(CFrame.new(giant:palms() - up * 0.9), CFrame.Angles(0.2, t * 4, 0.1), (1 - (1 - opens) ^ 3) * (1 - 0.62 * shuts * shuts))
	end)
	task.wait(1.02)

	-- Night falls. She towers over the team, lifts the star over everyone, and lets it go
	local behind = giant.anchor.Position
	local eye = behind + v3(4.4, 1.3, -30)
	local star, window
	FilmKit.sweep(stage, function()
		FilmKit.night(stage, center, NIGHT_TOP, NIGHT_LOW, 0)
		FilmKit.lamps(stage, giant.anchor, 3)
		giant:loom(true, true)
		giant:play("summon")
		giant:skip(0.02)
		FilmKit.attend(stage, "gaze", 4)
		scene:pan("front", { behind + v3(9, 1.5, -33), behind + up * 16, 68 }, { eye, behind + up * 20, 72 }, 1.5, STYLE.Sine, DIRECTION.Out)
		window = RoseWindow.open(CFrame.lookAt(behind + v3(0, 30, 24), eye) * CFrame.Angles(0, 0, math.rad(-72)), 96, 1.6, BRIGHT_PANES, stage.night, true)
		window:light(0, 0)
		star = GlassStar.new(6.4, 1.7, 1.6)
		Effects.untilCut(star.heart)
	end)
	-- The panes of the window wake up one after another, from her side around under her. Behind the star it stays dark until that flies
	for i = 1, 6 do
		task.delay(0.1 + 0.12 * i, function()
			window:light(i / 10, 0.2)
			Audio.play("shade.light", Audio.tone(i), 0.6)
		end)
	end
	Effects.sigil(behind + up * 0.2, stage.color, 40, 2)
	Audio.play("chain.summon")
	local began = os.clock()
	local function lift()
		local time = os.clock() - began
		local flown = math.max(0, time - 0.96)
		local place = giant.held.WorldPosition + up * (7.4 + 620 * flown ^ 2)
		star:place(CFrame.lookAlong(place, up, Vector3.zAxis), CFrame.Angles(0.15, time * 3, 0), math.clamp(time / 0.35, 0.02, 1))
	end
	lift()
	task.spawn(Effects.animate, 1.5, lift)
	task.wait(0.94)
	star:stream(46, 70)
	window:light(1, 0.2)
	Audio.play("chain.launch")
	Effects.shockwave(behind + up * 0.3, stage.color, 70, 0.9)
	FilmKit.shake(0.7)
	task.wait(0.36)

	-- It comes back out of the sky, over the heads of the team: its light runs over them, and the wind of it blows through their hair
	local from, to = foes + v3(-46, 128, -128), foes + up * size * 0.6
	local way = to - from
	local function at(share) return CFrame.lookAlong(from + way * share, way) end
	Effects.show(giant.model, false) -- the camera stands right in front of her
	for ally in stage.attending or {} do
		scene:put(ally, ally.home)
		ally.actor:play("gaze", true, true)
		Drape.gust(ally.actor.model, v3(7, -2, 13), 0.6)
	end
	scene:pan("behind", { behind + v3(-5.8, 2, -6), behind + v3(-9, 25, -62), 58 }, { behind + v3(-5.4, 2.3, -7), behind + v3(-7, 23, -62), 60 }, 0.45, STYLE.Quad)
	local high, rush = behind + v3(-34, 52, -78), v3(58, -49, 44)
	starfall(function(time) return CFrame.lookAlong(high + rush * time, rush) end, size * 1.2, 0.6, 1, size * 8)
	for ally in stage.attending or {} do
		Effects.light(ally.ground + v3(-1.5, 8, -3.5), PALE:Lerp(stage.color, 0.4), 6, 14, 0.6)
		scene:gleam(ally, PALE)
	end
	Audio.play("chain.comet", 0.75, 0.6)
	FilmKit.shake(0.35)
	task.wait(0.42)

	-- From far away its tail reaches across the whole sky
	Effects.show(giant.model, true)
	scene:pan("front", { center + v3(124, 34, -94), center + v3(-30, 74, -62), 54 }, { center + v3(108, 24, -80), center + v3(-10, 30, -24), 54 }, 0.55, STYLE.Linear)
	starfall(function(time) return at(0.2 + 0.9 * time) end, size * 1.5, 0.7, 1.7, size * 15)
	Audio.play("chain.comet", 0.9, 0.8)
	Audio.duck(0, 0.9)
	task.wait(0.52)

	-- And then it is right above them, crosses the picture and fills it. The camera comes down with it
	local view, begins = dive(stage, foes, to, size)
	for i = 1, 3 do
		task.wait(0.148)
		FilmKit.shake(0.4 + i * 0.3)
	end

	-- She stands behind what is left, and seems to grow while the camera draws back: the last light of the star flies back into her
	-- hand. The window is darker as long as one looks for her foes and reads the numbers
	crash(stage, foes, begins, view, function()
		window:shine(BRIGHT_PANES * 0.45, 0)
		task.delay(0.6, window.shine, window, BRIGHT_PANES, 0.4)
		window.star.LocalTransparencyModifier = 1 -- two of its points would look like horns on her halo
		giant:loom(false, true)
		giant:play("mercy")
		giant:skip(0.25)
	end)
	backAtCut(unit)
	task.wait(0.4)
	scene:look("front", foes + v3(5, 4, -40), foes + v3(-13, 13, 46), 31, 0.85, STYLE.Sine, DIRECTION.InOut)
	local crater = foes + up * 2
	Strokes.ribbon(function(s)
		return crater:Lerp(giant.held.WorldPosition, s ^ 1.4) + v3(-26, 22, 0) * (s - s * s)
	end, stage.color, 1.1, 0.86, { long = 0.45, point = 0.08, heart = PALE, soft = ROSE })
	Audio.play("chain.fall", 0.8)
	task.wait(0.58)
	Strokes.glint(giant.held.WorldPosition, PALE, 7, 0.3)
	Audio.play("moon.last", 0.7)
	task.wait(0.32)
end

---- The end of her time

-- After her last turn she bows and falls apart into petals. The camera sinks with them, down to where she stood before all this. There
-- she kneels, herself again, and opens her eyes, and her friends stand around her. change: gives her her own body back, and with it
-- comes the day. hush: takes the interface away, or brings it back with the next picture. Nothing of it with the films off.
local AROUND = { v3(-4.6, 0, 4.4), v3(4.6, 0, 4.8), v3(-1.7, 0, 7.4) } -- where the friends stand, seen from her
function Nocturne.farewell(scene, unit, change, hush)
	local data = PlayerState.data
	if data and not data.Settings.UltimateAnimations then return end
	hush(true)
	local giant, spot = unit.actor, unit.home.Position
	local side, friends = spot.X > scene.CENTER.X and -1 or 1, scene:standing("ally")
	table.remove(friends, table.find(friends, unit))
	scene:setActive(nil)
	FilmKit.settle(function()
		scene:solo(nil)
		giant:settle()
		for i, friend in friends do
			local place = spot + AROUND[i]
			scene:put(friend, CFrame.lookAt(place, place:Lerp(spot, 0.6) - Vector3.zAxis * 3))
			friend.actor:rest(0)
		end
	end)
	scene:pan("front", { spot + v3(7 * side, 3.4, -17), giant.home.Position + up * 17, 62 }, { spot + v3(1.6 * side, 2.9, -9), spot + up * 2.3, 46 }, 1.12, STYLE.Sine, DIRECTION.InOut)
	task.wait(giant:leave(spot + up * 2))
	change()
	unit.actor:play("awake", true, true)
	task.wait(0.7)
	scene:outro(function()
		for _, one in { unit, table.unpack(friends) } do
			scene:put(one, one.home)
			one.actor:rest(0)
		end
	end)
	hush(false)
end

---- The same with the films off, right after a cut-in

Nocturne.quick = {}

function Nocturne.quick.ultimate(stage)
	local scene, giant = stage.scene, stage.unit.actor
	local foes = FilmKit.middle(stage.foes)
	scene:store(stage.unit, true)
	giant:play("mercy")
	local size = stage.salvation and 13 or 10
	local view, high = dive(stage, foes, foes + up * 4, size)
	task.wait(0.44)
	crash(stage, foes, high, view)
	backAtCut(stage.unit)
	task.wait(0.7)
end

return Nocturne
