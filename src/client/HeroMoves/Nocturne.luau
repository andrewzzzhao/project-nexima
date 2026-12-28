-- How Nocturne fights: golden scales, a dome of stained glass, and a lantern that falls like a comet. FilmKit explains
-- stage. She hovers behind the team, so her moves are staged around the team and its foes instead of around her place.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared

local Audio = require(script.Parent.Parent.Audio)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local GlassDome = require(script.Parent.Parent.GlassDome)
local ImpactFrames = require(script.Parent.Parent.ImpactFrames)
local RoseWindow = require(script.Parent.Parent.RoseWindow)
local ScreenFx = require(script.Parent.Parent.ScreenFx)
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

function Nocturne.basic(stage)
	local scene, giant, main = stage.scene, stage.unit.actor, stage.main
	local ground = main.ground
	scene:setActive(nil)

	-- Her hand goes up over the team
	local head = giant:headPosition()
	scene:pan("front", { head + v3(-9, -17, -29), head + v3(3, -5, 0), 56 }, { head + v3(-8, -16, -27), head + v3(4, -3, 0), 50 }, 0.5, STYLE.Quad)
	giant:play("judge")
	Audio.play("chimes", 0.5)
	task.wait(0.4)

	-- Two golden pans come down on the target, one after the other
	local outer = ground.X < scene.CENTER.X - 1 and -1 or 1
	scene:pan("behind", { ground + v3(9.5 * outer, 2.6, 13.5), ground + v3(0, 6.4, 0), 62 }, { ground + v3(8.4 * outer, 3, 12), ground + v3(0, 4.8, 0), 56 }, 0.8, STYLE.Quad)
	Effects.sigil(ground + up * 0.15, ROSE, 13, 0.8)
	local pans = {}
	for i, side in { -outer, outer } do
		local pan = Props.ScalePan:Clone()
		pans[pan] = "light"
		pan.Size *= 1.7
		pan.Transparency = 1
		pan.CFrame = CFrame.new(ground + v3(side * 5, 15, 0)) * CFrame.Angles(0, 0, side * 0.25)
		local holder = Effects.makePart(CFrame.new(ground), Vector3.one, 1.6)
		pan.Parent = holder
		local edge = Instance.new("Highlight")
		edge.FillColor, edge.FillTransparency, edge.OutlineColor, edge.DepthMode = ROSE, 0.8, ROSE:Lerp(WHITE, 0.7), Enum.HighlightDepthMode.Occluded
		edge.Parent = pan
		Effects.tween(pan, 0.12, { Transparency = 0.05 })
		task.delay(i * 0.3 - 0.12, function()
			Effects.tween(pan, 0.18, { CFrame = CFrame.new(ground + v3(side * 0.7, pan.Size.Y / 2, 0)) }, STYLE.Quad, DIRECTION.In)
			Audio.play("whoosh", 0.7 + i * 0.1)
			task.wait(0.18)
			Audio.play("boom", 1.7 - i * 0.3)
			FilmKit.shake(0.5 * i)
			Effects.shockwave(ground + up * 0.2, ROSE, 9 * i)
		end)
	end
	task.wait(0.68)
	local chest = scene:chest(main)
	ImpactFrames.play(stage, chest, { pattern = "close", looks = { "dark", "bright" }, struck = { main }, things = pans })
	for pan in pans do
		Effects.tween(pan, 0.35, { Transparency = 1 })
		Effects.tween(pan.Highlight, 0.3, { OutlineTransparency = 1, FillTransparency = 1 })
	end
	Effects.burst(chest, "flash", ROSE, 1, 1.5)
	Effects.burst(chest, "glow", ROSE, 30, 1.6)
	Effects.burst(ground + up, "puff", SHADOW, 6, 0.9)
	Effects.light(chest, ROSE, 3, 24, 0.5)
	stage.land()
	task.wait(0.65)
end

---- Twisted Sanctuary

-- A lantern of light that comes to hang above the dome. It drinks the darkness of everyone below. Returns it.
local function hangLantern(stage, place, seconds)
	local lantern = Props.Lantern:Clone()
	local full = lantern.Size * (6 / lantern.Size.Y)
	lantern.Size, lantern.CFrame = full * 0.2, CFrame.new(place + up * 9)
	lantern.Parent = Effects.makePart(CFrame.new(place), Vector3.one, seconds)
	Effects.tween(lantern, 0.7, { Size = full, CFrame = CFrame.new(place) * CFrame.Angles(0, 2.6, 0) }, STYLE.Back)
	Effects.halo(lantern, 11, { { 1, stage.deep, 0.35 }, { 0.6, stage.color, 0.2 } }, -3)
	return lantern
end

-- Ribbons of darkness that rise out of someone into the lantern, for some seconds.
local function drain(stage, from, lantern, seconds)
	local spot = Effects.makePart(CFrame.new(from), Vector3.one, seconds + 0.3)
	Effects.burst(from, "puff", SHADOW, 5, 0.6)
	local upright = CFrame.Angles(0, 0, math.pi / 2)
	for i = -1, 1 do
		local start = UIKit.new("Attachment", { CFrame = CFrame.new(i * 1.3, i * 0.9, 0) * CFrame.Angles(0, 0, math.pi / 2 + i * 0.5) }, spot)
		local finish = UIKit.new("Attachment", { CFrame = upright }, lantern)
		local ribbon = UIKit.new("Beam", {
			Attachment0 = start, Attachment1 = finish, CurveSize0 = 7, CurveSize1 = 6, Segments = 24, FaceCamera = true,
			Texture = Images.streak, TextureMode = Enum.TextureMode.Wrap, TextureLength = 9, TextureSpeed = 2.2,
			Color = ColorSequence.new(i == 0 and stage.color or SHADOW, stage.color), Transparency = NumberSequence.new(0.1, 0.25),
			LightEmission = i == 0 and 0.5 or 0, LightInfluence = 0, Brightness = 1.4, Width0 = 0, Width1 = 0,
		}, spot)
		Effects.tween(ribbon, 0.25, { Width0 = i == 0 and 0.9 or 2.2, Width1 = 0.5 })
		task.delay(seconds, Effects.tween, ribbon, 0.25, { Width0 = 0, Width1 = 0 })
	end
end

function Nocturne.skill(stage)
	local scene, unit = stage.scene, stage.unit
	local giant = unit.actor
	local center = FilmKit.middle(stage.foes)
	scene:setActive(nil)
	ScreenFx.nameplate(unit.def, stage.name, 0.38)
	ScreenFx.speedLines(stage.color, 0.3)
	Audio.play("sparkle", 0.7)
	local head = giant:headPosition()
	scene:pan("front", { head + v3(-8, -3, -15), head, 56 }, { head + v3(-6, -2, -12), head, 48 }, 0.5, STYLE.Quint)
	task.wait(0.42)

	-- Glass grows out of the ground around her foes. She floats up behind it and closes her arms, as if the dome lay in them
	giant:glide(14)
	giant:glide(28, 1.1)
	giant:loom(true)
	giant:play("shelter")
	scene:pan("front", { center + v3(-7, 1.4, -27), center + v3(0, 10, 8), 62 }, { center + v3(-3.4, 2, -30), center + v3(0, 15, 8), 62 }, 1.3, STYLE.Quad)
	Effects.sigil(center + up * 0.15, stage.color, 26, 1.1)
	Audio.play("chimes", 0.7)
	Audio.play("ice", 0.8)
	local crush = GlassDome.open(center, 0.75, 2.4)
	local lantern = hangLantern(stage, center + up * 19, 2.6)
	task.wait(0.5)
	for _, foe in stage.foes do drain(stage, scene:chest(foe), lantern, 0.6) end
	Audio.play("whoosh", 0.45)
	task.wait(0.6)
	Audio.play("sparkle", 0.5)
	Effects.burst(lantern.Position, "star", stage.color, 1, 1.1)
	Effects.burst(lantern.Position, "glow", stage.color, 24, 1.4)
	FilmKit.shake(0.5)
	task.wait(0.16)

	-- It breaks in on them
	crush(0.36)
	Audio.play("ice", 0.55)
	scene:pan("front", { center + v3(-10, 2.4, -19), center + v3(0.5, 5.4, 0), 66 }, { center + v3(-8.6, 2.2, -16.5), center + v3(0.5, 4.8, 0), 58 }, 0.4, STYLE.Quad, DIRECTION.In)
	task.wait(0.24)
	Audio.play("boom", 0.9)
	-- Seen from between her and them, or her shadow would run into theirs
	ImpactFrames.play(stage, center + up * 4.5, { pattern = "close", struck = stage.foes, view = { center + v3(11.5, 1.6, 8), center + v3(-0.5, 5.2, 0), 62 } })
	for _, foe in stage.foes do
		Effects.burst(scene:chest(foe), "shard", stage.color, 12, 1.2)
		Effects.burst(foe.ground + up, "puff", SHADOW, 5, 0.9)
	end
	Effects.shockwave(center + up * 0.25, stage.color, 44, 0.7)
	Effects.shockwave(center + up * 0.35, WHITE, 26, 0.5)
	Effects.light(center + up * 5, stage.color, 3, 40, 0.6)
	FilmKit.shake(1.4)
	stage.land()
	giant:loom(false)
	giant:glide(0, 1.2)
	task.wait(0.7)
end

---- Mercy of the Comet

-- Her lantern falls out of the sky like a comet: a bright star from afar, with a long tail of light, flames and splinters
-- of glass. Returns a function that puts it out, for when it has landed.
local function fall(stage, from, to, seconds, height)
	local lantern = Props.Lantern:Clone()
	lantern.Size *= height / lantern.Size.Y
	local turn = CFrame.lookAt(from, to).Rotation * CFrame.Angles(math.pi / 2, 0, 0) -- its foot goes first
	lantern.CFrame = turn + from
	lantern.Parent = Effects.makePart(CFrame.new(to), Vector3.one, seconds + 1.2)
	local pale = stage.color:Lerp(WHITE, 0.6)
	local burning = {}
	local function add(class, properties, parent)
		local thing = UIKit.new(class, properties, parent or lantern)
		table.insert(burning, thing)
		return thing
	end
	for _, info in { { "flame", stage.color, 110, 0.14 }, { "sparkle", ROSE, 40, 0.14 }, { "shard", pale, 40, 0.07 } } do
		local fire = Effects.emitter(info[1], info[2], height * info[4])
		fire.EmissionDirection, fire.SpreadAngle, fire.Orientation = Enum.NormalId.Top, Vector2.new(30, 30), Enum.ParticleOrientation.VelocityParallel
		fire.Rate, fire.Enabled = info[3], true
		fire.Parent = lantern
		table.insert(burning, fire)
	end
	for _, info in { { 4.5, 1.5, stage.color, 0.3 }, { 3, 0.6, pale, 0 } } do
		table.insert(burning, Effects.tail(lantern, Vector3.zero, up * height * info[1], height * info[2], info[3], info[4]))
	end
	-- The shine around it and the star at its tip, which are smaller when it comes near, and the light that it throws on the ground
	local tip = UIKit.new("Attachment", { Position = up * height * -0.6 }, lantern) -- a little in front of it, or its point would show in the star
	for _, info in { { Images.glow, stage.color, 2.8, 1.7 }, { Images.sparkle, WHITE, 4.6, 1, tip } } do
		local shine = add("BillboardGui", { Size = UDim2.fromScale(height * info[3], height * info[3]), LightInfluence = 0, Brightness = 1.4 }, info[5])
		UIKit.image(shine, { Image = info[1], ImageColor3 = info[2], Size = UDim2.fromScale(1, 1) })
		Effects.tween(shine, seconds, { Size = UDim2.fromScale(height * info[4], height * info[4]) }, STYLE.Quad, DIRECTION.In)
	end
	add("PointLight", { Color = pale, Brightness = 1.6, Range = 60 })
	Effects.star(from, to, pale, height * 0.2, seconds) -- the light behind its glass
	Effects.tween(lantern, seconds, { CFrame = turn + to }, STYLE.Quad, DIRECTION.In)
	return function()
		lantern.Transparency = 1
		for _, thing in burning do thing.Enabled = false end
	end
end

-- The comet hits everyone, seen from low on the ground. The last frame turns into the light that follows.
local function crushed(stage, foes, from)
	return {
		pattern = "comet", from = from, struck = stage.foes,
		view = { foes + v3(15, 1.2, 12), foes + v3(0, 8.6, -3), 72 },
	}
end

function Nocturne.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	local giant = unit.actor
	local center, foes = scene.CENTER, FilmKit.middle(stage.foes)
	local size = stage.salvation and 36 or 26 -- how tall the falling lantern is

	-- The face that isn't there, and the name of the move
	giant:glide(0)
	scene:setActive(nil)
	ScreenFx.bars(true)
	ScreenFx.flash(stage.color, 0.3, 0.6)
	ScreenFx.title(unit.def, stage.name, 0.95)
	ScreenFx.speedLines(stage.color:Lerp(WHITE, 0.3), 0.28)
	FilmKit.dusk(stage)
	local head = giant:headPosition()
	scene:pan("front", { head + v3(-6, -8, -24), head + v3(0, 0.5, 0), 60 }, { head + v3(-3, -6, -19), head + v3(0, 1, 0), 54 }, 1.1, STYLE.Quint)
	Audio.play("whoosh", 0.4)
	Audio.play("chimes", 0.5)
	for i = 1, 8 do Effects.burst(giant.halo:rim(i / 8), "glow", stage.color, 4, 1.5) end -- none in front of her empty face
	task.wait(1.05)

	-- Night falls. She towers over the team with outstretched arms, and her lantern goes up into the sky
	FilmKit.night(stage, center, NIGHT_TOP, NIGHT_LOW)
	FilmKit.lamps(stage, giant.anchor, 3)
	ScreenFx.flash(SHADOW, 0.5, 0.9)
	giant:loom(true)
	giant:play("summon")
	local behind = giant.anchor.Position
	local eye = behind + v3(4, 1.2, -27.8) -- between the two sides
	scene:pan("front", { behind + v3(8, 1.6, -27), behind + up * 8, 64 }, { eye, behind + up * 15.5, 74 }, 1.8, STYLE.Quad)
	RoseWindow.open(CFrame.lookAt(behind + v3(0, 30, 24), eye), 96, 1.6, 1.1, stage.night)
	Effects.sigil(behind + up * 0.2, stage.color, 40, 2)
	Audio.play("thunder", 0.4)
	task.spawn(scene.move, scene, unit, unit.home * CFrame.new(0, 80, 0), 1.5, 0, STYLE.Cubic, DIRECTION.In)
	for i = 1, 6 do
		task.wait(0.28)
		FilmKit.shake(0.15 + i * 0.05)
		if i % 2 == 0 then Effects.shockwave(behind + up * 0.3, stage.color, 70, 0.9) end
	end

	-- It comes back as a comet
	Effects.show(giant.model, false) -- the camera stands right in front of her
	local from, to = foes + v3(-46, 128, -128), foes + up * size * 0.3
	local putOut = fall(stage, from, to, 2.1, size)
	scene:pan("behind", { behind + v3(-5.8, 2, -6), from:Lerp(foes, 0.25), 58 }, { behind + v3(-4.4, 2.4, -7), from:Lerp(foes, 0.4), 62 }, 0.7, STYLE.Quad)
	Effects.burst(from, "star", stage.color, 1, 6)
	Audio.play("whoosh", 0.35)
	task.wait(0.65)
	-- From far away its tail reaches across the whole sky
	Effects.show(giant.model, true)
	Effects.show(giant.lantern, false) -- her own lantern is the comet now
	giant.lantern.LocalTransparencyModifier = 1
	scene:pan("front", { center + v3(120, 30, -90), center + v3(-22, 57, -43), 56 }, { center + v3(113, 27, -85), center + v3(-16, 42, -28), 56 }, 0.85, STYLE.Linear)
	Effects.sigil(foes + up * 0.15, stage.color, 34, 1.3) -- where it will land
	Audio.play("whoosh", 0.45)
	task.wait(0.8)
	scene:pan("behind", { foes + v3(27, 2.4, 13), foes + v3(-4, 17, -10), 74 }, { foes + v3(25, 2.2, 14), foes + v3(0, 9, 0), 66 }, 0.65, STYLE.Quad)
	Audio.play("whoosh", 0.55)
	for i = 1, 4 do
		task.wait(0.162)
		FilmKit.shake(0.4 + i * 0.22)
	end

	-- Blinding light, and what is left behind it
	Audio.play("boom", 0.6)
	Audio.play("thunder", 0.8)
	ImpactFrames.play(stage, foes + up * 5, crushed(stage, foes, from))
	putOut()
	FilmKit.shake(stage.salvation and 3 or 2.2)
	ScreenFx.cover(WHITE, 0)
	task.wait(0.45)
	giant:loom(false)
	giant:play("mercy")
	scene:put(unit, unit.home)
	Effects.show(giant.model, true)
	scene:cameraWide()
	Effects.shockwave(foes + up * 0.3, WHITE, 60, 0.9)
	Effects.shockwave(foes + up * 0.4, stage.color, 90, 1.2)
	Effects.sigil(foes + up * 0.15, stage.color, 34, 1.2)
	Audio.play("chimes", 0.9)
	ScreenFx.cover(nil, 0.6)
	stage.land()
	for i = 1, 6 do -- embers, and what is left of the foes' strength flies off to her lantern
		Effects.burst(foes + v3(random:NextNumber(-9, 9), random:NextNumber(3, 12), random:NextNumber(-5, 5)), "sparkle", stage.color, 9, 1.2)
		if i % 2 == 0 then
			local foe = stage.foes[i // 2]
			if foe then Effects.star(scene:chest(foe), giant.lantern.Position, stage.color, 0.7, 0.5) end
		end
		task.wait(0.2)
	end
end

---- The same with the films off, right after a cut-in

Nocturne.quick = {}

function Nocturne.quick.ultimate(stage)
	local scene, giant = stage.scene, stage.unit.actor
	local foes = FilmKit.middle(stage.foes)
	scene:setActive(nil)
	giant:play("mercy")
	scene:pan("behind", { foes + v3(25, 2.6, 14), foes + v3(-3, 16, -5), 70 }, { foes + v3(23, 2.6, 14), foes + v3(0, 8, 0), 62 }, 0.55, STYLE.Quad)
	local from = foes + v3(-26, 66, -44)
	local putOut = fall(stage, from, foes + up * 6, 0.5, stage.salvation and 26 or 19)
	task.wait(0.5)
	FilmKit.impact(stage, foes, 18, crushed(stage, foes, from))
	putOut()
	giant:rest(0.5)
	task.wait(0.45)
end

return Nocturne
