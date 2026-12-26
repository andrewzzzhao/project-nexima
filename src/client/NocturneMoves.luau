-- How Nocturne fights: ghostly scales, a dome of stained glass, and a lantern that falls like a comet. FilmKit explains
-- stage. She hovers behind the team, so her moves are staged around the team and its foes instead of around her place.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared

local Audio = require(script.Parent.Audio)
local Effects = require(script.Parent.Effects)
local FilmKit = require(script.Parent.FilmKit)
local ImpactFrames = require(script.Parent.ImpactFrames)
local RoseWindow = require(script.Parent.RoseWindow)
local ScreenFx = require(script.Parent.ScreenFx)
local Props = Shared.Models.Props

local NocturneMoves = {}

local up, v3 = Vector3.yAxis, Vector3.new
local WHITE = Color3.new(1, 1, 1)
local ROSE, SHADOW, GOLD = Color3.fromRGB(225, 60, 150), Color3.fromRGB(38, 20, 58), Color3.fromRGB(255, 205, 110)
local NIGHT_TOP, NIGHT_LOW = Color3.fromRGB(8, 4, 26), Color3.fromRGB(92, 28, 100)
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

	-- Two ghostly pans come down on the target, one after the other
	local outer = ground.X < scene.CENTER.X - 1 and -1 or 1
	scene:pan("behind", { ground + v3(9.5 * outer, 2.6, 13.5), ground + v3(0, 6.4, 0), 62 }, { ground + v3(8.4 * outer, 3, 12), ground + v3(0, 4.8, 0), 56 }, 0.8, STYLE.Quad)
	Effects.sigil(ground + up * 0.15, ROSE, 13, 0.8)
	local pans = {}
	for i, side in { -outer, outer } do
		local pan = Props.ScalePan:Clone()
		pans[pan] = "light"
		pan.Size *= 1.7
		pan.Material, pan.TextureID, pan.Color, pan.Transparency = Enum.Material.Neon, "", ROSE, 1
		pan.CFrame = CFrame.new(ground + v3(side * 5, 15, 0)) * CFrame.Angles(0, 0, side * 0.25)
		local holder = Effects.makePart(CFrame.new(ground), Vector3.one, 1.6)
		pan.Parent = holder
		local edge = Instance.new("Highlight")
		edge.FillTransparency, edge.OutlineColor, edge.DepthMode = 1, ROSE:Lerp(WHITE, 0.7), Enum.HighlightDepthMode.Occluded
		edge.Parent = pan
		Effects.tween(pan, 0.12, { Transparency = 0.3 })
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
		Effects.tween(pan.Highlight, 0.3, { OutlineTransparency = 1 })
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
	scene:cameraAllies()
	Effects.sigil(center + up * 0.15, stage.color, 25, 1.7)
	Audio.play("chimes", 0.7)
	local dome = Props.GlassDome:Clone()
	dome.Size, dome.CFrame = v3(2, 1, 2), CFrame.new(center + up * 0.5)
	dome.Parent = Effects.makePart(CFrame.new(center), Vector3.one, 2.6)
	Effects.tween(dome, 0.7, { Size = v3(23, 11.5, 23), Position = center + up * 5.75 }, STYLE.Back)
	Effects.tween(dome, 2.4, { Orientation = v3(0, 100, 0) }, STYLE.Linear)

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
	Effects.tween(dome, 0.45, { Transparency = 1 })
	task.wait(0.3)
end

---- Mercy of the Comet

-- Her lantern falls out of the sky, burning. Returns a function that puts it out, for when it has landed.
local function fall(stage, from, to, seconds, height)
	local lantern = Props.Lantern:Clone()
	lantern.Size *= height / lantern.Size.Y
	local turn = CFrame.lookAt(from, to).Rotation * CFrame.Angles(math.pi / 2, 0, 0) -- its foot goes first
	lantern.CFrame = turn + from
	lantern.Parent = Effects.makePart(CFrame.new(to), Vector3.one, seconds + 1.2)
	local flames = {}
	for kind, color in { flame = stage.color, puff = SHADOW, sparkle = ROSE } do
		local fire = Effects.emitter(kind, color, height * 0.14)
		fire.Rate, fire.Enabled = kind == "flame" and 90 or 40, true
		fire.Parent = lantern
		table.insert(flames, fire)
	end
	local light = Effects.star(from, to, stage.color, height * 0.42, seconds) -- the light inside it, with a tail
	Effects.tween(lantern, seconds, { CFrame = turn + to }, STYLE.Quad, DIRECTION.In)
	return function()
		lantern.Transparency, light.Transparency = 1, 1
		for _, fire in flames do fire.Enabled = false end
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
	Effects.burst(head, "glow", stage.color, 26, 2)
	task.wait(1.05)

	-- Night falls. She towers over the team with outstretched arms, and her lantern goes up into the sky
	FilmKit.night(stage, center, NIGHT_TOP, NIGHT_LOW)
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
	scene:pan("behind", { center + v3(-7, 2, 17), from:Lerp(foes, 0.25), 58 }, { center + v3(-5, 2.4, 16), from:Lerp(foes, 0.45), 68 }, 1.2, STYLE.Quad)
	Effects.burst(from, "star", stage.color, 1, 6)
	Audio.play("whoosh", 0.35)
	task.wait(1.15)
	Effects.show(giant.model, true)
	scene:pan("behind", { foes + v3(27, 2.4, 13), foes + v3(-6, 24, -12), 74 }, { foes + v3(25, 2.2, 14), foes + v3(0, 9, 0), 66 }, 0.95, STYLE.Quad)
	Audio.play("whoosh", 0.55)
	for i = 1, 5 do
		task.wait(0.19)
		FilmKit.shake(0.3 + i * 0.2)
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
