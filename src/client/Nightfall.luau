-- Nightfall, the film in which Celeste turns into Nocturne: her lights go out, she falls into her own shadow, and a giant of night
-- and stained glass climbs out of it. FilmKit explains stage.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Pieces = Shared.Models.Nocturne
local Colors = require(Shared.Data.Colors)
local Images = require(Shared.Data.Images)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local Effects = require(script.Parent.Effects)
local FilmKit = require(script.Parent.FilmKit)
local ImpactFrames = require(script.Parent.ImpactFrames)
local RoseWindow = require(script.Parent.RoseWindow)
local ScreenFx = require(script.Parent.ScreenFx)
local Strokes = require(script.Parent.Strokes)
local UIKit = require(script.Parent.UIKit)

local Nightfall = {}

local up, v3 = Vector3.yAxis, Vector3.new
local WHITE = Color3.new(1, 1, 1)
local VIOLET, SHADOW, INK = Color3.fromRGB(170, 90, 220), Color3.fromRGB(38, 20, 58), Color3.fromRGB(20, 9, 40)
local AURA, LAST, LINE = Color3.fromRGB(158, 120, 236), Color3.fromRGB(236, 150, 226), Color3.fromRGB(255, 176, 220) -- the sky behind the giant, the last light behind Celeste, and the edge that it draws around her
local FAREWELL = "Where my light ends, the night begins." -- what she says before she turns into it
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local LIGHTS, BLINK = 8, 0.12 -- how many lights go out, and how many seconds each has
local FALL, BIRTH = 0.58, 1.45 -- seconds in which she falls, and in which the giant climbs out of the ground
local HUGE = 1.25 -- how many times as large as usual the giant is while she does that
local SIDE = 6.4 -- how far to the side one of her hands can come down, in studs
local random = Random.new()
local near = FilmKit.near

local function between(low, high) return random:NextNumber(low, high) end

---- Pieces of it

-- Her bow turns into light, from its lower end to its upper one.
local function dissolve(stage, seconds)
	local bow = stage.unit.actor.model.Weapon
	local spark = Effects.makePart(CFrame.new(bow.StringBottom.WorldPosition), v3(0.3, 0.3, 0.3), seconds + 1.4)
	for _, info in { { "sparkle", stage.color, 0.24, 90 }, { "petal", stage.color:Lerp(WHITE, 0.4), 0.3, 46 } } do
		local dust = Effects.emitter(info[1], info[2], info[3])
		dust.Speed, dust.Lifetime, dust.Acceleration = NumberRange.new(0.3, 1.8), NumberRange.new(0.5, 0.9), v3(-1.5, 4, 0)
		dust.Rate, dust.Enabled = info[4], true
		dust.Parent = spark
		task.delay(seconds, function() dust.Enabled = false end)
	end
	Effects.show(bow, false) -- its string
	Audio.play("shade.dissolve")
	task.spawn(Effects.animate, seconds, function(t)
		spark.Position = bow.StringBottom.WorldPosition:Lerp(bow.StringTop.WorldPosition, t)
		bow.LocalTransparencyModifier = math.clamp(t * 1.5 - 0.35, 0, 1)
	end)
end

-- One petal sinks past her, from side to side.
local function petal(stage, seconds)
	local from, to = near(stage, 1.3, 6.3, -1.8), near(stage, 0.5, 2.6, -2.2)
	local part = Effects.picture(CFrame.new(from), 0.55, Images.Petal, stage.color:Lerp(WHITE, 0.55), 1.4, seconds)
	task.spawn(Effects.animate, seconds, function(t)
		local swing = math.sin(t * 9)
		part.CFrame = CFrame.new(from:Lerp(to, t) + v3(swing * 0.4, math.abs(swing) * 0.16, 0)) * CFrame.Angles(0.5 + swing * 0.5, t * 2.4, swing * 0.9 + t * 2)
	end)
end

-- Her shadow on the ground, with a night sky in it: soft dark clouds side by side, so that it has no edge anywhere, and some stars.
-- It runs out from where she is to a place behind her and spreads there. Returns a function that lets it dry up.
local POOL = 56 -- how wide the plate is that it is painted on, in studs
local function pour(from, to, seconds)
	-- Its front looks up: the picture's right side is that of the world, and its lower side is in front of her
	local plate = Effects.makePart(CFrame.fromMatrix(to + up * 0.12, -Vector3.xAxis, -Vector3.zAxis), v3(POOL, POOL, 0.05))
	local gui = UIKit.new("SurfaceGui", { Face = Enum.NormalId.Front, LightInfluence = 0, Brightness = 1, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(1024, 1024) }, plate)
	local labels = {}
	local function paint(place, size, image, color, wait, grows)
		local seen = (place - to) / POOL
		local label = UIKit.image(gui, { Image = image, ImageColor3 = color, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + seen.X, 0.5 + seen.Z), Size = UDim2.new() })
		table.insert(labels, label)
		Effects.tween(label, grows, { Size = UDim2.fromScale(size / POOL, size / POOL) }, STYLE.Quint, DIRECTION.Out, wait)
		return label
	end
	local way = (to - from).Magnitude
	for i, share in { 0, 0, 0.3, 0.62 } do
		paint(from:Lerp(to, share) + v3(between(-1, 1), 0, between(-1, 1)), 11 + 9 * share, Images.glow, INK, share * seconds * 0.5, i < 3 and 0.3 or 0.4).ZIndex = 1
	end
	for i = 0, 8 do
		local turn, out = i * 2 * math.pi / 9 + between(-0.2, 0.2), i % 2 == 0 and 5 or 9.5
		local place = to + v3(math.sin(turn) * out * 1.25, 0, math.cos(turn) * out * 0.85)
		paint(place, between(17, 23), Images.glow, INK, seconds * (0.35 + 0.5 * (place - from).Magnitude / (way + 12)), 0.5).ZIndex = 1
	end
	for i = 1, 12 do -- in its middle, where it is dark
		local turn, out = i * 2.4, 3 + 9 * math.sqrt(i / 12)
		local star = paint(to + v3(math.sin(turn) * out * 1.2, 0, math.cos(turn) * out * 0.8), between(0.7, 1.7), Images.sparkle, WHITE:Lerp(AURA, between(0, 0.6)), seconds * between(0.6, 1), 0.3)
		star.ZIndex = 2
	end
	return function(dries)
		for _, label in labels do Effects.tween(label, dries * between(0.6, 1), { Size = UDim2.new(), ImageTransparency = 1 }, STYLE.Quad, DIRECTION.In) end
		task.delay(dries, plate.Destroy, plate)
	end
end

-- The impact frames of her new body: light bursts from its halo over everyone. wait: how far her arms still are from being
-- wide open, in seconds.
local function unveil(stage, wait, looks)
	local giant = stage.unit.actor
	giant:skip(wait)
	ImpactFrames.play(stage, giant.halo:middle(), { pattern = "rays", looks = looks })
end

-- One of her hands comes down, and the ground gives way under it.
local function grasp(place, strength)
	Strokes.crack(place + up * 0.06, "Gem", VIOLET, 8 * strength, 1.7)
	Effects.slabs(place, 7, 3.3 * strength, 1.25 * strength, 0.28)
	Effects.dustRing(place, 8 * strength, 0.4, 9)
	Effects.burst(place + up * 0.4, "shard", VIOLET, 7, 0.6, -1)
	Effects.light(place + up * 2.5 - Vector3.zAxis * 2, VIOLET, 3, 20, 0.8)
	FilmKit.shake(1.15 * strength)
	CameraRig.dip = strength
	Audio.play("chain.quake", 0.9, 0.8 * strength)
	Audio.play("stone.crack", 0.85, strength)
end

---- The film

function Nightfall.film(stage)
	local scene, unit = stage.scene, stage.unit
	local actor, home = unit.actor, unit.home
	local night = Colors(unit.def.forms.Nocturne)
	task.delay(0.3, dissolve, stage, 0.6)
	for _, piece in { "RosePane", "Sleeve" } do Effects.foreshow(Pieces[piece], 3) end -- the window and the giant come close to the camera
	FilmKit.opening(stage, "goodbye", { line = FAREWELL, night = night, view = { { v3(-2.3, -0.4, -4.6), v3(0.5, -0.2, 0), 44 }, { v3(-1.6, -0.2, -4), v3(0.45, -0.16, 0), 38 } } }) -- 1.02 s
	stage.color, stage.deep = night.color, night.deep

	-- A window of glass opens behind her, and its lights go out one after another
	actor:play("curl", true)
	scene:pan("front", { near(stage, 2.6, 2.4, -8.6), near(stage, 0, 3.9, 0), 58 }, { near(stage, 1, 4.1, -7), near(stage, 0, 4.9, 0), 55 }, LIGHTS * BLINK + 0.35, STYLE.Sine)
	ScreenFx.mood({ TintColor = Color3.fromRGB(176, 150, 235), Brightness = -0.2, Contrast = 0.2, Saturation = -0.45 }, 1.1)
	Audio.play("shade.window")
	Audio.duck(0, 1.2) -- the music goes out with the lights
	local holder = Effects.makePart(home, Vector3.one, 3)
	local window = RoseWindow.open(CFrame.lookAt(near(stage, 0, 5.2, 1.6), near(stage, 1.2, 3.4, -7)), 9, 0.4, 1.5, holder)
	petal(stage, 1.4)
	for i = 1, LIGHTS do
		window:light(1 - i / LIGHTS, 0.13)
		Audio.play("shade.light", Audio.tone(LIGHTS - i))
		Effects.burst(near(stage, between(-3, 3), between(4, 7.5), 1.2), "shard", VIOLET, 3, 0.4)
		task.wait(BLINK)
	end
	task.wait(0.06)

	-- She becomes a shadow, lets go, and falls into the one below her, before the last light. That goes out when the night has her
	local usual = actor.outline.OutlineColor
	actor.outline.FillColor = SHADOW
	Effects.tween(actor.outline, 0.14, { FillTransparency = 0, OutlineColor = LINE })
	Audio.play("shade.sink")
	task.wait(0.15)
	holder:Destroy()
	local below = v3(scene.CENTER.X, home.Y, home.Z + 12)
	actor:play("letGo", true)
	local dry = pour(near(stage, 0, 0, 2), below, FALL + 0.2)
	scene:pan("side", { home * v3(13.4, 2.9, 0.6), home * v3(0, 3.9, 0.8), 48 }, { home * v3(12.2, 3, 2.2), home * v3(0, 2.7, 2.8), 48 }, FALL + 0.1, STYLE.Sine)
	ScreenFx.mood({ TintColor = Color3.fromRGB(214, 184, 248), Brightness = -0.05, Contrast = 0.14, Saturation = -0.05 }, 0)
	local light, labels = Effects.picture(CFrame.lookAt(near(stage, -15, 4, 2.4), near(stage, 13, 3, 2.4)), 40, Images.glow, LAST, 1.3)
	Effects.untilCut(light)
	for _, label in labels do Effects.tween(label, 0.24, { ImageTransparency = 0.8 }, STYLE.Quad, DIRECTION.In, FALL * 0.72) end
	task.wait(FALL * 0.86)
	Effects.burst(near(stage, 0, 0.6, 3.6), "petal", stage.color:Lerp(WHITE, 0.4), 16, 1.5)
	Audio.play("shade.smoke")
	task.wait(FALL * 0.14 + 0.03)

	-- Behind the team the night gathers on the ground, and everybody has turned around. A hand reaches out of it, where she stood,
	-- and then the other one: the giant pulls herself up in two pushes. The camera is always higher than the hems of her friends
	local line = v3(below.X, below.Y, home.Z)
	local gap = math.clamp(home.X - below.X, -SIDE, SIDE)
	local first = gap < 0 and -1 or 1
	local aside = math.abs(gap) > 4 and 1.1 or 0 -- from an end of the line the camera looks past the friend who stood beside her
	local places = { below + v3(gap, 0, -9.4), below + v3(first * -3.8, 0, -8) }
	local giant, began, falls
	local function til(moment) task.wait(began + moment - os.clock()) end
	FilmKit.settle(function()
		stage.transform()
		scene:solo(nil)
		FilmKit.attend(stage, "gaze")
		giant, began = unit.actor, os.clock()
		giant:loom(HUGE, true)
		falls = { giant:emerge(BIRTH, places) }
		Effects.show(giant.body.things, false) -- her lantern and scales would stand before her
	end)
	scene:pan("front", { line + v3(gap * 1.45, 3.3, -6.6), line + v3(gap, 2, 3), 52 }, { line + v3(gap * 1.4, 3.1, -5.8), line + v3(gap, 1.8, 3), 50 }, falls[1], STYLE.Sine)
	actor.outline.FillTransparency, actor.outline.OutlineColor = 1, usual -- Celeste is herself again when she comes back, with her bow and its string
	Effects.show(actor.model.Weapon, true)
	actor.model.Weapon.LocalTransparencyModifier = 0
	ScreenFx.mood({ TintColor = Color3.fromRGB(214, 192, 255), Brightness = -0.02, Contrast = 0.1, Saturation = 0 }, 0.3)
	Audio.play("chain.rise")
	for i = 1, 10 do task.delay(BIRTH * (0.8 + i * 0.02), Audio.play, "shade.light", Audio.tone(i)) end -- in her halo the lights come back
	til(falls[1])
	grasp(places[1], 1)
	FilmKit.recoil(stage, first > 0 and "startleRight" or "startleLeft", 1.2)
	task.wait(0.1)
	scene:look("front", line + v3(gap * (1.3 + aside), 3, -11), line + v3(gap * 0.3, 8.5, 6), 60, BIRTH * 0.32, STYLE.Quad, DIRECTION.InOut)
	til(falls[2])
	grasp(places[2], 1.15)
	for other in stage.attending do other.actor:play("gaze", true) end
	task.wait(0.06)
	scene:look("front", line + v3(gap * (1.1 + aside), 3, -14), line + v3(0, 15.6, 6), 68, BIRTH - falls[2] - 0.06, STYLE.Quad, DIRECTION.InOut)
	til(BIRTH)

	-- Her arms open over everyone
	Audio.play("chain.unveil")
	unveil(stage, 0)
	FilmKit.recoil(stage, "gale", 1)
	Effects.shockwave(below + up * 0.3, VIOLET, 60, 0.9)
	Effects.burst(giant.halo:middle() + v3(0, 0, 2), "shard", VIOLET, 30, 2.2, -4)
	FilmKit.shake(1.2)
	task.wait(0.32)
	dry(0.6)
	giant:loom(false, true)
	local head = giant:headPosition()
	Effects.picture(CFrame.lookAt(giant.halo:middle() + v3(0, 2, 12), head + v3(-8, -8, -21)), 74, Images.glow, AURA, 0.8, 2.5) -- her dark hands stand out before it
	ScreenFx.title(giant.def, giant.def.name, 0.9)
	scene:pan("front", { head + v3(-15, -9, -18), head + v3(-0.5, 1.6, 0), 60 }, { head + v3(-5, -7.5, -24), head + v3(0, 1.4, 0), 54 }, 1.5, STYLE.Quad)
	giant:kindle(1, 0.25)
	CameraRig.atCut(function() giant:kindle(0, 0.2) end)
	Effects.burst(head + v3(-7, 3, -10), "shard", VIOLET, 9, 0.9, -2) -- between her and the camera
	task.wait(0.9)
end

-- The same with the films off, right after a cut-in.
function Nightfall.quick(stage)
	local scene, unit = stage.scene, stage.unit
	local below = v3(scene.CENTER.X, unit.home.Y, unit.home.Z + 12)
	ScreenFx.flash(SHADOW, 0.35, 0.85)
	stage.transform()
	unit.actor:emerge(0.8)
	task.delay(0.7, pour(below, below, 0.2), 0.8)
	scene:cameraAllies()
	Audio.play("chain.rise", 1.2)
	task.wait(0.45)
	Audio.play("chain.unveil")
	unveil(stage, 0.35, { "dark", "bright" })
	FilmKit.shake(1)
	Effects.shockwave(below + up * 0.3, VIOLET, 50, 0.8)
	stage.land()
	task.wait(0.6)
end

return Nightfall
