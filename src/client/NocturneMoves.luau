-- How Nocturne fights: golden scales, a dome of stained glass, and a lantern that falls like a comet. FilmKit explains
-- stage. She hovers behind the team, so her moves are staged around the team and its foes instead of around her place.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared

local Audio = require(script.Parent.Audio)
local Effects = require(script.Parent.Effects)
local FilmKit = require(script.Parent.FilmKit)
local GlassDome = require(script.Parent.GlassDome)
local ImpactFrames = require(script.Parent.ImpactFrames)
local RoseWindow = require(script.Parent.RoseWindow)
local ScreenFx = require(script.Parent.ScreenFx)
local UIKit = require(script.Parent.UIKit)
local Images = require(Shared.Data.Images)
local Props = Shared.Models.Props

local NocturneMoves = {}

local up, v3 = Vector3.yAxis, Vector3.new
local WHITE = Color3.new(1, 1, 1)
local ROSE, SHADOW, GOLD = Color3.fromRGB(225, 60, 150), Color3.fromRGB(38, 20, 58), Color3.fromRGB(255, 205, 110)
local NIGHT_TOP, NIGHT_LOW = Color3.fromRGB(32, 20, 92), Color3.fromRGB(112, 36, 122)
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local random = Random.new()

---- Judgment of the Scales

function NocturneMoves.basic(stage)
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

function NocturneMoves.skill(stage)
	local scene, unit = stage.scene, stage.unit
	local giant = unit.actor
	scene:setActive(nil)
	ScreenFx.nameplate(unit.def, stage.name, 0.38)
	ScreenFx.speedLines(stage.color, 0.3)
	Audio.play("sparkle", 0.7)
	local head = giant:headPosition()
	scene:pan("front", { head + v3(-8, -3, -15), head, 56 }, { head + v3(-6, -2, -12), head, 48 }, 0.5, STYLE.Quint)
	task.wait(0.42)

	-- Her arms close around the team, and glass grows between them
	local center = v3(scene.CENTER.X, unit.ground.Y, unit.ground.Z)
	local lantern = giant.lantern
	giant:play("shelter")
	scene:pan("front", { center + v3(10, 25, -27), center + v3(0, 10.7, 4), 70 }, { center + v3(5.5, 24, -26.5), center + v3(0, 11, 4), 67 }, 2.2, STYLE.Quad) -- over the heads of her foes
	Effects.sigil(center + up * 0.15, stage.color, 25, 1.7)
	Audio.play("chimes", 0.7)
	local open = GlassDome.open(center, 0.8, 2.6)

	-- The darkness in everyone goes into the lantern
	for i, ally in stage.allies do
		task.delay(0.35 + i * 0.09, function()
			local from = scene:chest(ally)
			Effects.burst(from, "puff", SHADOW, 3, 0.5)
			if ally ~= unit then Effects.star(from, lantern.Position, stage.deep, 0.8, 0.45) end
		end)
	end
	task.wait(1.1)
	Audio.play("sparkle", 0.5)
	ImpactFrames.play(stage, lantern.Position, { pattern = "gather", looks = { "dark", "vivid" } })
	Effects.burst(lantern.Position, "glow", stage.color, 30, 1.2)
	Effects.burst(lantern.Position, "star", stage.color, 1, 0.6)
	Effects.shockwave(center + up * 0.25, stage.color, 30)
	stage.land()
	task.wait(0.7)
	open(0.45)
	task.wait(0.3)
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
	-- The tail: the soft glow picture, stretched so that its bright middle is at the lantern. The half in front stays hidden.
	for _, info in { { 4.5, 1.5, stage.color, 0.3 }, { 3, 0.6, pale, 0 } } do
		local reach, width = up * height * info[1], height * info[2]
		add("Beam", {
			Attachment0 = UIKit.new("Attachment", { Position = reach }, lantern), Attachment1 = UIKit.new("Attachment", { Position = -reach }, lantern),
			Texture = Images.glow, TextureMode = Enum.TextureMode.Stretch, FaceCamera = true, Segments = 30, Width0 = width, Width1 = width,
			Color = ColorSequence.new(info[3]), LightEmission = 0.6, LightInfluence = 0, Brightness = 1.3,
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, info[4]), NumberSequenceKeypoint.new(0.5, info[4]), NumberSequenceKeypoint.new(0.57, 1), NumberSequenceKeypoint.new(1, 1) }),
		})
	end
	-- The shine around it and the star at its tip, which are smaller when it comes near, and the light that it throws on the ground
	local tip = UIKit.new("Attachment", { Position = up * height * -0.6 }, lantern) -- a little in front of it, or its point would show in the star
	for _, info in { { Images.glow, stage.color, 2.8, 1.7 }, { Images.sparkle, WHITE, 4.6, 1, tip } } do
		local shine = add("BillboardGui", { Size = UDim2.fromScale(height * info[3], height * info[3]), LightInfluence = 0, Brightness = 1.4 }, info[5])
		UIKit.image(shine, { Image = info[1], ImageColor3 = info[2], Size = UDim2.fromScale(1, 1) })
		Effects.tween(shine, seconds, { Size = UDim2.fromScale(height * info[4], height * info[4]) }, STYLE.Quad, DIRECTION.In)
	end
	add("PointLight", { Color = pale, Brightness = 4, Range = 60 })
	local core = Effects.star(from, to, pale, height * 0.2, seconds) -- the light behind its glass
	Effects.tween(lantern, seconds, { CFrame = turn + to }, STYLE.Quad, DIRECTION.In)
	return function()
		lantern.Transparency, core.Transparency = 1, 1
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

function NocturneMoves.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	local giant = unit.actor
	local center, foes = scene.CENTER, FilmKit.middle(stage.foes)
	local size = stage.salvation and 36 or 26 -- how tall the falling lantern is

	-- The face that isn't there, and the name of the move
	scene:setActive(nil)
	ScreenFx.bars(true)
	ScreenFx.flash(stage.color, 0.3, 0.6)
	ScreenFx.title(unit.def, stage.name, 0.95)
	ScreenFx.speedLines(stage.color:Lerp(WHITE, 0.3), 0.28)
	FilmKit.dim(Color3.fromRGB(235, 210, 255), 0.02)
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
	giant:play("summon", true)
	local behind = giant.anchor.Position
	local eye = center + v3(4, 1.2, -4.8) -- between the two sides
	scene:pan("front", { center + v3(8, 1.6, -4), behind + up * 8, 64 }, { eye, behind + up * 15.5, 74 }, 1.8, STYLE.Quad)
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
	scene:pan("behind", { center + v3(-5.8, 2, 17), from:Lerp(foes, 0.25), 58 }, { center + v3(-4.4, 2.4, 16), from:Lerp(foes, 0.4), 62 }, 0.7, STYLE.Quad)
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
	giant:play("mercy", true)
	scene:put(unit, unit.home)
	Effects.show(giant.model, true)
	scene:cameraWide()
	Effects.shockwave(foes + up * 0.3, WHITE, 60, 0.9)
	Effects.shockwave(foes + up * 0.4, stage.color, 90, 1.2)
	Effects.sigil(foes + up * 0.15, stage.color, 34, 1.2)
	Audio.play("chimes", 0.9)
	ScreenFx.cover(nil, 0.6)
	stage.land()
	for _ = 1, 6 do -- mercy for the team, embers for the rest
		for _, ally in stage.allies do Effects.burst(scene:chest(ally) + up * 3, "glow", GOLD, 4, 0.8) end
		Effects.burst(foes + v3(random:NextNumber(-9, 9), random:NextNumber(3, 12), random:NextNumber(-5, 5)), "sparkle", stage.color, 9, 1.2)
		task.wait(0.2)
	end
end

---- The same with the films off, right after a cut-in

NocturneMoves.quick = {}

function NocturneMoves.quick.ultimate(stage)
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

return NocturneMoves
