--[[
The wish: a star falls and becomes a drop, the fountain's water takes the colour of the best result, the camera dives
to the glowing core, and then every hero who answered steps out. A 5-star hero gets a cutscene of their own.
The server has already saved the results, so nothing that happens here can lose them.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Data = ReplicatedStorage.Shared.Data
local Awakenings = require(Data.Awakenings)
local Characters = require(Data.Characters)
local Colors = require(Data.Colors)
local Images = require(Data.Images)
local Items = require(Data.Items)
local Wishes = require(Data.Wishes)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local CharacterModels = require(script.Parent.CharacterModels)
local Effects = require(script.Parent.Effects)
local ScreenFx = require(script.Parent.ScreenFx)
local UIKit = require(script.Parent.UIKit)
local WaterFx = require(script.Parent.WaterFx)
local World = require(script.Parent.World)

local WishScene = {}

local new, label, image, frame, tween = UIKit.new, UIKit.label, UIKit.image, UIKit.frame, UIKit.tween
local v3, up = Vector3.new, Vector3.yAxis
local WHITE, INK, GOLD = UIKit.WHITE, UIKit.INK, UIKit.GOLD
local CENTER = Vector2.new(0.5, 0.5)
local MIDDLE = Enum.TextXAlignment.Center
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection

local STARLIGHT, DROP_GLOW = Color3.fromRGB(190, 225, 255), Color3.fromRGB(70, 140, 255)
local NIGHT, FLOOR = Color3.fromRGB(66, 46, 150), Color3.fromRGB(34, 28, 92)
local GOLDEN = Wishes.colors[5]
local DEPTHS = v3(0, 3000, 9000) -- where the underwater set is built, far from everything
local STAGE = v3(0, 3000, 11000) -- where heroes step out. They face -Z.
local PHONE = Vector2.new(1180, 600) -- the size the texts are laid out for on phones

local cast, sets -- folders with the heroes who answered and the scenery built around them

-- Light effects drift towards white, so they use a deeper version of a colour.
local function deepen(color)
	local hue, saturation, value = color:ToHSV()
	return Color3.fromHSV(hue, math.min(1, saturation * 1.4), value * 0.95)
end

-- A wall of colour behind a set, seen from the point it looks at.
local function backdrop(cframe, width, height, top, bottom)
	local part = Effects.makePart(cframe, v3(width, height, 1))
	part.Parent = sets
	local gui = new("SurfaceGui", { Face = Enum.NormalId.Front, LightInfluence = 0, Brightness = 1, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(1024, 1024 * height / width) }, part)
	local fill = frame(gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(top, bottom) }, fill)
	return fill
end

---- 1. The falling star and the drop, 2. the water changes colour, 3. the dive

local function fall(best)
	local color = deepen(Wishes.colors[best])
	local star = workspace.Map.Fountain.Star
	local ground = v3(star.Position.X, workspace.Map.Fountain.Water.Position.Y + 0.5, star.Position.Z)
	local surface = ground + v3(0, 0, 11) -- open water in front of the fountain
	local top = surface + up * 26

	ScreenFx.bars(true)
	ScreenFx.mood({ TintColor = Color3.fromRGB(205, 205, 255), Brightness = -0.05, Contrast = 0.12, Saturation = 0.1 }, 0.6)
	World.dim(true, 0.6)
	World.setWater(3, 0.3)
	CameraRig.pan({ surface + v3(12, 2.5, 22), surface + v3(-6, 44, -20), 62 }, { surface + v3(11, 2.5, 21), surface + v3(-2, 24, -6), 56 }, 1.1)
	Audio.play("chimes", 0.9)
	local falling = Effects.star(surface + v3(-70, 120, -80), top, STARLIGHT, 3, 0.85, STYLE.Linear)
	task.wait(0.85)
	falling:Destroy()
	Effects.burst(top, "star", STARLIGHT, 1, 0.3)
	Effects.burst(top, "sparkle", STARLIGHT, 12, 0.5)

	-- It turns into a drop of water, with the light still in it
	local size = 0.62
	local side = v3(5, 0.8, 1.6)
	local place, remove = WaterFx.drop(sets, DROP_GLOW)
	CameraRig.pan({ top + side * 0.8, top + up * 0.3, 44 }, { top + side, top + up * 0.4, 40 }, 0.5, STYLE.Quad)
	Audio.play("ice", 1.7)
	WaterFx.animate(0.5, function(t) place(top, size * math.max(0.05, TweenService:GetValue(t, STYLE.Back, DIRECTION.Out)), 1) end)

	-- It falls, with the camera next to it
	local low = surface + up * 5
	local function at(time) return top:Lerp(low, math.clamp(time / 0.95, 0, 1) ^ 2) end
	CameraRig.pan({ top + side, top + up * 0.4, 40 }, { low + side, low + up * 0.7, 54 }, 0.95, STYLE.Quad, DIRECTION.In)
	Audio.play("whoosh", 0.8)
	WaterFx.animate(0.95, function(t)
		local time = t * 0.95
		place(at(time), size, 1 + 0.4 * t, function(delay) return time > delay + 0.15 and at(time - delay) end)
	end)

	-- A breath above the water everything slows down
	local near = surface + up * 2.3
	CameraRig.pan({ surface + v3(5.6, 1.3, -0.4), surface + up * 1.7, 44 }, { surface + v3(5.1, 1.1, -0.5), surface + up * 1.2, 40 }, 0.6, STYLE.Linear)
	Audio.play("sparkle", 0.5)
	WaterFx.animate(0.6, function(t)
		place(near:Lerp(surface + up * size, t), size, 1.25 - 0.2 * t, function(delay) return near:Lerp(surface + up * size, t - delay * 1.5) end)
	end)
	remove()

	-- It lands: a crown of water, and its colour runs through the fountain
	Audio.play("drop")
	Audio.play("splash", 0.9)
	CameraRig.shake = 0.35
	task.spawn(WaterFx.crown, sets, surface, color, 2.3, 1.15)
	WaterFx.spread(sets, surface + up * 0.13, color:Lerp(INK, 0.3), 4.4, 0.45)
	Effects.light(surface + up * 2, color, 3, 30, 1)
	Effects.burst(surface + up, "sparkle", color, 18, 0.7)
	for i = 0, 2 do task.delay(i * 0.13, Effects.shockwave, surface + up * (0.22 + i * 0.05), color, 9 + i * 8, 0.8) end
	CameraRig.pan({ surface + v3(5.4, 1.5, -0.6), surface + up * 1.5, 46 }, { surface + v3(5.8, 3.8, -2.2), surface + up * 1.1, 50 }, 1, STYLE.Quad)
	task.wait(0.2)
	World.setWater(best, 0.45, true)
	task.wait(0.75)
	CameraRig.pan({ surface + v3(7, 5, 12), ground + v3(-1, 4, 0), 56 }, { ground + v3(17, 11, 34), ground + v3(0, 10, 0), 56 }, 1.6, STYLE.Quint)
	Effects.pillar(ground, color, 34, 90, 2.6, 0.9)
	Effects.pillar(ground, color, 18, 90, 2.2, 0.9)
	for i = 1, 8 do
		local angle = i * math.pi / 4
		Effects.burst(ground + v3(math.cos(angle) * 11, 1, math.sin(angle) * 11), "glow", color, 7, 1.3)
	end
	Audio.play("whoosh", 0.7)
	if best >= 4 then Audio.play("chimes", best == 5 and 1.3 or 1.1) end
	if best == 5 then
		CameraRig.shake = 1.2
		ScreenFx.speedLines(color, 0.5)
		Audio.play("boom", 1.3)
		for i = 1, 5 do task.delay(i * 0.18, Effects.burst, ground + v3(0, 14 + i * 3, 0), "firework", color, 26, 1.3) end
	end
	task.wait(1.35)

	Audio.play("whoosh", 0.5)
	CameraRig.pan({ surface + v3(1.5, 18, 4), surface, 60 }, { surface + v3(0.2, 1, 0.6), surface, 78 }, 0.55, STYLE.Quad, DIRECTION.In)
	task.wait(0.43)
	ScreenFx.cover(color:Lerp(INK, 0.35), 0.1)
	task.wait(0.12)
end

local function dive(best)
	local color = Wishes.colors[best]
	local core = DEPTHS + v3(0, 0, -62)
	ScreenFx.mood(nil, 0)
	World.dim(false, 0)
	local water = backdrop(CFrame.lookAt(core + v3(0, 0, -110), core), 760, 460, Color3.fromRGB(38, 100, 225), Color3.fromRGB(8, 10, 46))
	image(water, { Image = Images.water, ImageColor3 = color:Lerp(WHITE, 0.3), ImageTransparency = 0.88, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(300, 300), Size = UDim2.fromScale(1, 1) })
	image(water, { Image = Images.glow, ImageColor3 = color, ImageTransparency = 0.15, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(700, 700) })

	-- Light from the surface, and bubbles
	for i = 1, 7 do
		local shaft = Effects.makePart(CFrame.new(DEPTHS + v3((i - 4) * 17, 0, -40 - (i % 3) * 22)), Vector3.one)
		shaft.Parent = sets
		local above, below = new("Attachment", { Position = v3(14, 60, 0) }, shaft), new("Attachment", { Position = v3(-14, -60, 0) }, shaft)
		new("Beam", { Attachment0 = above, Attachment1 = below, FaceCamera = true, Texture = Images.streak, LightEmission = 0.4, LightInfluence = 0, Width0 = 5, Width1 = 14, Color = ColorSequence.new(color:Lerp(WHITE, 0.5)), Transparency = NumberSequence.new(0.72, 1) }, shaft)
	end
	local floor = Effects.makePart(CFrame.new(DEPTHS + v3(0, -26, -30)), v3(90, 1, 90))
	floor.Parent = sets
	local bubbles = new("ParticleEmitter", {
		Texture = Images.ring, Color = ColorSequence.new(WHITE), LightEmission = 0.3, LightInfluence = 0, EmissionDirection = Enum.NormalId.Top,
		Rate = 90, Lifetime = NumberRange.new(1.6, 2.6), Speed = NumberRange.new(16, 34), Size = NumberSequence.new(0.4, 1.6), Transparency = NumberSequence.new(0.25, 0.8),
	}, floor)
	bubbles:Emit(70)

	-- The core
	local ball = Effects.makePart(CFrame.new(core), Vector3.one * 7)
	ball.Shape, ball.Material, ball.Color, ball.Transparency = Enum.PartType.Ball, Enum.Material.Neon, color:Lerp(WHITE, 0.35), 0
	ball.Parent = sets
	for _, layer in { { 52, Images.glow, 0, 1.2 }, { 24, Images.sigil, 40, 2 }, { 36, Images.sigil, -26, 1.6 }, { 30, Images.ring, 0, 2 }, { 44, Images.sparkle, 30, 1.6 } } do
		local picture, labels = Effects.picture(CFrame.lookAt(core + v3(0, 0, -5), DEPTHS), layer[1], layer[2], color, layer[4])
		picture.Parent = sets
		for _, part in labels do tween(part, 2.4, { Rotation = layer[3] * 2.4 }, STYLE.Linear) end
	end

	CameraRig.pan({ DEPTHS + v3(0, 17, 40), core + v3(0, 6, 0), 72 }, { core + v3(0, 0, 21), core, 60 }, 1.9, STYLE.Quad, DIRECTION.In)
	ScreenFx.cover(nil, 0.35)
	Audio.play("splash", 0.5)
	Audio.play("sparkle", 0.5)
	task.wait(1.45)
	ScreenFx.speedLines(color:Lerp(WHITE, 0.4), 0.45)
	tween(ball, 0.5, { Size = Vector3.one * 26 }, STYLE.Quint, DIRECTION.In)
	Audio.play("chimes", 1.2)
	task.wait(0.42)
	ScreenFx.cover(WHITE, 0.08)
	task.wait(0.12)
end

-- Brings in everyone who answered, the best last. They wait behind the underwater backdrop, where their textures load unseen.
local function gather(results)
	local heroes = {}
	for _, result in results do
		if result.kind == "Character" then table.insert(heroes, { result = result, actor = CharacterModels.create(result.id) }) end
	end
	table.sort(heroes, function(a, b) return a.result.rarity < b.result.rarity end)
	for i, entry in heroes do
		entry.actor.model.Parent = cast
		entry.actor:place(CFrame.new(DEPTHS + v3((i - (#heroes + 1) / 2) * 7, 0, -190)))
		entry.actor.outline.Enabled = false -- it would show through the backdrop
		entry.actor:start()
	end
	return heroes
end

---- 4. The heroes who answered

local function buildStage(colors)
	local back = backdrop(CFrame.lookAt(STAGE + v3(0, 70, 70), STAGE + v3(0, 70, 0)), 560, 300, INK, NIGHT)
	image(back, { Image = Images.galaxy, ImageTransparency = 0.45, ScaleType = Enum.ScaleType.Crop, Size = UDim2.fromScale(1, 1) })
	image(back, { Image = Images.glow, ImageColor3 = colors.color, ImageTransparency = 0.3, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.74), Size = UDim2.fromOffset(620, 330) })
	local wheel = image(back, { Image = Images.sigil, ImageColor3 = colors.color:Lerp(WHITE, 0.3), ImageTransparency = 0.72, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.74), Size = UDim2.fromOffset(255, 255) })
	tween(wheel, 60, { Rotation = 200 }, STYLE.Linear)

	local floor = Effects.makePart(CFrame.new(STAGE - up * 1.5) * CFrame.Angles(0, 0, math.pi / 2), v3(3, 60, 60))
	floor.Shape, floor.Transparency, floor.Color, floor.Material = Enum.PartType.Cylinder, 0, FLOOR, Enum.Material.SmoothPlastic
	floor.Parent = sets
	new("Decal", { Face = Enum.NormalId.Right, Texture = Images.inlay, Color3 = colors.color:Lerp(WHITE, 0.2), Transparency = 0.3 }, floor)
	local dust = Effects.emitter("glow", colors.color)
	dust.Rate, dust.Enabled, dust.EmissionDirection = 14, true, Enum.NormalId.Top
	dust.Speed, dust.Lifetime, dust.SpreadAngle = NumberRange.new(2, 5), NumberRange.new(2, 4), Vector2.new(20, 20)
	local source = Effects.makePart(CFrame.new(STAGE), v3(30, 0.5, 24))
	source.Parent = sets
	dust.Parent = source
end

-- The cutscene only a 5-star hero gets.
local function arrive(hero, def, colors)
	hero:place(CFrame.new(STAGE - up * 60)) -- out of sight until the star lands
	CameraRig.pan({ STAGE + v3(7, 1.2, -23), STAGE + v3(-1, 12, 10), 60 }, { STAGE + v3(6, 1.4, -20), STAGE + v3(0, 3.5, 0), 54 }, 0.95, STYLE.Quad, DIRECTION.In)
	Audio.play("whoosh", 0.5)
	Effects.meteor(STAGE + v3(-34, 64, 34), STAGE + up, GOLDEN, 2.4, 0.9)
	ScreenFx.impact()
	Audio.play("boom", 0.9)
	Audio.play("chimes", 0.8)
	task.wait(0.1)
	ScreenFx.flash(GOLDEN:Lerp(WHITE, 0.5), 0.5, 0.8)
	CameraRig.shake = 2
	for i = 0, 2 do Effects.shockwave(STAGE + up * (0.2 + i * 0.1), i == 1 and WHITE or GOLDEN, 26 + i * 14, 0.6 + i * 0.2) end
	Effects.pillar(STAGE, GOLDEN, 12, 70, 1.8)
	Effects.burst(STAGE + up * 2, "sparkle", GOLDEN, 40, 1.6)
	task.wait(0.45)

	-- From behind and below, then the eyes
	hero:place(CFrame.new(STAGE))
	hero:play(def.moves.ultimate, true)
	CameraRig.pan({ STAGE + v3(3.2, 0.8, 7.5), STAGE + v3(0, 3.4, 0), 52 }, { STAGE + v3(1.4, 1.6, 8.5), STAGE + v3(0, 5, 0), 46 }, 1)
	Effects.burst(STAGE + up * 3, "glow", colors.color, 22, 1.4)
	task.wait(0.95)
	hero:rest(0) -- a calm look straight ahead
	ScreenFx.flash(colors.color, 0.3, 0.7)
	ScreenFx.speedLines(colors.color:Lerp(WHITE, 0.4), 0.7)
	Audio.play("lunge", 0.8)
	CameraRig.pan({ STAGE + v3(-2.5, 5, -4.4), STAGE + v3(0, 5.1, 0), 34 }, { STAGE + v3(-1.7, 5.1, -4), STAGE + v3(0, 5.15, 0), 27 }, 1, STYLE.Quint)
	task.wait(1)
	ScreenFx.flash(WHITE, 0.45)
	Audio.play("boom", 1.1)
	hero:play("victory", true)
end

local function reveal(root, hero, result, waitForClick)
	local def = Characters[result.id]
	local colors = Colors(def)
	sets:ClearAllChildren()
	buildStage(colors)
	hero.outline.Enabled = true
	ScreenFx.cover(nil, 0.4)
	if def.rarity == 5 then
		arrive(hero, def, colors)
	else
		hero:place(CFrame.new(STAGE))
		hero:play("victory", true)
		Audio.play("chimes", 1)
	end
	Effects.sigil(STAGE + up * 0.15, colors.color, 16, 1.6)
	Effects.burst(STAGE + up * 3, "sparkle", def.rarity == 5 and GOLDEN or colors.color, 36, 1.4)
	CameraRig.pan({ STAGE + v3(4.5, 3.4, -10), STAGE + v3(2.4, 3.6, 0), 50 }, { STAGE + v3(3.2, 3.6, -12.5), STAGE + v3(3.6, 3.5, 0), 46 }, 1.6, STYLE.Quint)

	-- Name, title and stars on the left
	local card = frame(root, { Name = "Reveal", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 20, 0.56, 0), Size = UDim2.fromOffset(620, 300), BackgroundTransparency = 1 })
	tween(card, 0.5, { Position = UDim2.new(0, 70, 0.56, 0) })
	image(card, { Image = Images.band, ImageColor3 = colors.deep, ImageTransparency = 0.25, ScaleType = Enum.ScaleType.Stretch, Position = UDim2.fromOffset(-90, 46), Size = UDim2.fromOffset(720, 120) })
	image(card, { Image = Images[def.element], ImageColor3 = colors.color:Lerp(WHITE, 0.35), Position = UDim2.fromOffset(0, 58), Size = UDim2.fromOffset(88, 88) })
	UIKit.outlined(label(card, { Text = def.name, FontFace = UIKit.TITLE, TextSize = #def.name > 9 and 70 or 82, Position = UDim2.fromOffset(110, 48), Size = UDim2.fromOffset(500, 84) }), 3)
	UIKit.outlined(label(card, { Text = def.title, FontFace = UIKit.BOLD, TextSize = 22, TextColor3 = GOLD, Position = UDim2.fromOffset(114, 128), Size = UDim2.fromOffset(500, 28) }))
	UIKit.outlined(label(card, { Text = `“{def.line}”`, FontFace = UIKit.BOLD, TextSize = 20, Position = UDim2.fromOffset(4, 218), Size = UDim2.fromOffset(600, 28) }))
	local level = Awakenings.level(result.copies)
	local awakening = not result.gems and Awakenings.of(result.id)[level]
	local text = result.gems and `Fully awakened · +{result.gems} Gems` or awakening and `Awakening {level}: {awakening.name}` or "New hero!"
	local tag = label(card, { Text = text, FontFace = UIKit.BOLD, TextSize = 17, TextColor3 = INK, TextXAlignment = MIDDLE, BackgroundTransparency = 0, BackgroundColor3 = GOLD, Position = UDim2.fromOffset(2, 258), Size = UDim2.fromOffset(0, 32), AutomaticSize = Enum.AutomaticSize.X })
	new("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, tag)
	UIKit.round(tag)
	if awakening then
		UIKit.outlined(label(card, { Text = awakening.text, FontFace = UIKit.BOLD, TextSize = 17, TextColor3 = GOLD, Position = UDim2.fromOffset(4, 296), Size = UDim2.fromOffset(640, 26) }))
	end
	for i = 1, def.rarity do
		local star = image(card, { Image = Images.star, ImageColor3 = GOLD, AnchorPoint = CENTER, Position = UDim2.fromOffset(24 + (i - 1) * 42, 190), Size = UDim2.fromOffset(0, 0) })
		task.delay(0.25 + i * 0.13, function()
			tween(star, 0.35, { Size = UDim2.fromOffset(38, 38) }, STYLE.Back)
			Audio.play("sparkle", 0.9 + i * 0.12)
		end)
	end
	task.wait(1)
	waitForClick()
	card:Destroy()
	ScreenFx.cover(WHITE, 0.12)
	task.wait(0.14)
	hero.model:Destroy()
end

---- 5. Everything at once

local function resultCard(parent, order, result)
	local def = Characters[result.id] or Items[result.id]
	local color = Wishes.colors[result.rarity]
	local isHero = result.kind == "Character"
	local card = frame(parent, { LayoutOrder = order, Size = UDim2.fromOffset(196, 224), BackgroundTransparency = 1 })
	local body = new("CanvasGroup", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.62), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, GroupTransparency = 1 }, card)
	UIKit.round(body, 14)
	local fill = frame(body, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 0 })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(color:Lerp(INK, 0.75), color:Lerp(INK, result.rarity >= 4 and 0.05 or 0.4)) }, fill)
	image(body, { Image = Images.glow, ImageColor3 = color, ImageTransparency = 0.35, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(230, 230) })
	if isHero then
		local portrait = image(body, { Image = Images.portraits[result.id], AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -40), Size = UDim2.fromOffset(190, 190) })
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.85, 0), NumberSequenceKeypoint.new(1, 1) }) }, portrait)
	else
		image(body, { Image = Images[def.image], ImageColor3 = color:Lerp(WHITE, 0.55), AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(96, 96) })
	end
	frame(body, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = color, ZIndex = 4 })
	local foot = frame(body, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 62), BackgroundColor3 = INK, BackgroundTransparency = 0.25, ZIndex = 2 })
	label(foot, { Text = def.name, FontFace = UIKit.BOLD, TextSize = 17, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 20), ZIndex = 3 })
	UIKit.stars(foot, result.rarity, 16, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 33), ZIndex = 3 })
	local tag = result.gems and `+{result.gems} Gems` or isHero and (result.copies == 1 and "New!" or `Awakening {result.copies - 1}`)
	if tag then
		local chip = label(body, { Text = tag, FontFace = UIKit.BOLD, TextSize = 14, TextColor3 = INK, TextXAlignment = MIDDLE, BackgroundTransparency = 0, BackgroundColor3 = GOLD, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(result.gems and 86 or result.copies == 1 and 62 or 106, 24), ZIndex = 5 })
		UIKit.round(chip, 8)
	end
	tween(body, 0.3, { GroupTransparency = 0, Position = UDim2.fromScale(0.5, 0.5) }, STYLE.Back, nil, order * 0.06)
end

local function summary(root, results, best, waitForClick)
	local back = frame(root, { Name = "Summary", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(INK, Color3.fromRGB(72, 54, 146)) }, back)
	image(back, { Image = Images.galaxy, ImageTransparency = 0.5, ScaleType = Enum.ScaleType.Crop, Size = UDim2.fromScale(1, 1) })
	image(back, { Image = Images.glow, ImageColor3 = Wishes.colors[best], ImageTransparency = 0.6, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.5, 1.7) })
	local page = frame(back, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1044, 616), BackgroundTransparency = 1 })
	if UIKit.onPhone() then new("UIScale", { Scale = 0.9 }, page) end
	label(page, { Text = "The fountain answers", FontFace = UIKit.TITLE, TextSize = 36, TextXAlignment = MIDDLE, Size = UDim2.new(1, 0, 0, 44) })
	local grid = frame(page, { AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0.5, 6), Size = UDim2.fromOffset(1044, 464), BackgroundTransparency = 1 })
	new("UIGridLayout", { CellSize = UDim2.fromOffset(196, 224), CellPadding = UDim2.fromOffset(14, 14), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	if #results == 1 then new("UIScale", { Scale = 1.5 }, grid) end
	local sorted = table.clone(results)
	table.sort(sorted, function(a, b)
		if a.rarity ~= b.rarity then return a.rarity > b.rarity end
		return a.id < b.id
	end)
	for i, result in sorted do resultCard(grid, i, result) end
	Audio.play(best >= 4 and "chimes" or "sparkle", 1)
	local press = ({ Touch = "Tap anywhere", Gamepad = "Press A" })[UserInputService.PreferredInput.Name] or "Click anywhere"
	label(page, { Text = press .. " to continue", FontFace = UIKit.BOLD, TextSize = 16, TextColor3 = UIKit.MUTED, TextXAlignment = MIDDLE, Position = UDim2.new(0, 0, 0.5, 270), Size = UDim2.new(1, 0, 0, 24) })
	task.wait(0.5)
	waitForClick()
end

----

-- Shows what a wish gave, from the falling star to the summary, and waits until the player has seen it.
-- The camera must already be taken with CameraRig.take().
function WishScene.play(results)
	local best = 2
	for _, result in results do best = math.max(best, result.rarity) end
	sets, cast = Instance.new("Folder"), Instance.new("Folder")
	sets.Name, cast.Name = "WishScenery", "WishHeroes"
	sets.Parent, cast.Parent = workspace, workspace

	local root, gui = UIKit.screen("WishScene", 40, PHONE)
	local clicked = false
	local function waitForClick()
		clicked = false
		while not clicked do task.wait() end
		Audio.play("click")
	end
	local catcher = new("TextButton", { Name = "Next", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, root)
	catcher.Activated:Connect(function() clicked = true end)

	local filmOver = false
	local film
	local function skip()
		if filmOver then return end
		task.cancel(film)
		filmOver = true
	end
	local phone = UIKit.onPhone()
	local skipButton = UIKit.textButton(root, { Name = "Skip", Text = "Skip", TextSize = 16, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -36, 0, math.max(UIKit.topbar(root), 62) + (phone and 4 or 14)), Size = phone and UDim2.fromOffset(120, 60) or UDim2.fromOffset(92, 40), BackgroundColor3 = INK, BackgroundTransparency = 0.3, TextColor3 = WHITE, ZIndex = 10 }, skip)
	local keys = UIKit.keys({ Next = { Enum.KeyCode.Space, Enum.KeyCode.Return, Enum.KeyCode.ButtonA }, Skip = { Enum.KeyCode.Backspace, Enum.KeyCode.ButtonB } }, 5000, function(name)
		if name == "Next" then clicked = true else skip() end
	end)

	film = task.spawn(function()
		local ok, problem = xpcall(function()
			local heroes = gather(results)
			fall(best)
			dive(best)
			for _, entry in heroes do reveal(root, entry.actor, entry.result, waitForClick) end
		end, debug.traceback)
		if not ok then warn("Wish animation error: " .. problem) end
		filmOver = true
	end)
	while not filmOver do task.wait() end

	skipButton:Destroy()
	sets:Destroy()
	cast:Destroy()
	local card = root:FindFirstChild("Reveal")
	if card then card:Destroy() end
	ScreenFx.bars(false)
	ScreenFx.mood(nil, 0.3)
	ScreenFx.cover(nil, 0.3)
	World.dim(false, 0)
	summary(root, results, best, waitForClick)
	keys:Destroy()
	gui:Destroy()
end

return WishScene
