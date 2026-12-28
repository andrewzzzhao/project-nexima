-- How Celeste fights: arrows of light, the fall of a dead moon, and the night she turns into. FilmKit explains stage.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Images = require(Shared.Data.Images)
local Audio = require(script.Parent.Parent.Audio)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local ImpactFrames = require(script.Parent.Parent.ImpactFrames)
local Moves = require(script.Parent.Parent.Moves)
local RoseWindow = require(script.Parent.Parent.RoseWindow)
local ScreenFx = require(script.Parent.Parent.ScreenFx)
local UIKit = require(script.Parent.Parent.UIKit)

local Celeste = {}

local up, v3 = Vector3.yAxis, Vector3.new
local WHITE = Color3.new(1, 1, 1)
local NIGHT_TOP, NIGHT_LOW = Color3.fromRGB(38, 28, 104), Color3.fromRGB(132, 58, 142)
local VIOLET, SHADOW, DUST = Color3.fromRGB(170, 90, 220), Color3.fromRGB(38, 20, 58), Color3.fromRGB(214, 204, 240)
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local random = Random.new()
local near, middle, scatter = FilmKit.near, FilmKit.middle, FilmKit.scatter

local function between(low, high) return random:NextNumber(low, high) end

-- Lets the arrow go, with a flash and a ring of light at the bow, small enough that her face can still be seen. Returns where
-- it starts.
local function release(stage)
	local archer = stage.unit.actor.archer
	local place = archer:release()
	local from = place.Position
	Effects.burst(place * v3(0, 0, -1.2), "star", stage.color, 1, 0.13)
	Effects.burst(from, "sparkle", stage.color, 8, 0.4)
	local ring, labels = Effects.picture(place * CFrame.new(0, 0, -0.6), 1, Images.ring, stage.color:Lerp(WHITE, 0.3), 3, 0.4)
	Effects.tween(ring, 0.34, { Size = v3(6, 6, 0.05), CFrame = place * CFrame.new(0, 0, -1.8) }, STYLE.Quint)
	for _, label in labels do Effects.tween(label, 0.34, { ImageTransparency = 1 }) end
	Audio.play("whoosh", 1.5)
	Audio.play("sparkle", 1.7)
	return from
end

-- While she draws: a circle of signs opens in front of the bow, and light gathers in it. When the arrow goes through, it
-- bursts open. place: its middle, looking along the arrow.
local function charge(stage, place, size, seconds)
	local circle, labels = Effects.picture(place, size * 0.2, Images.sigil, stage.color, 2.6, seconds + 0.4)
	Effects.tween(circle, seconds * 0.7, { Size = v3(size, size, 0.05) }, STYLE.Back)
	for i, label in labels do
		label.ImageTransparency = 1
		Effects.tween(label, seconds * 0.4, { ImageTransparency = 0.1 })
		Effects.tween(label, seconds + 0.35, { Rotation = i == 1 and 150 or -150 }, STYLE.Quad, DIRECTION.In)
		task.delay(seconds, Effects.tween, label, 0.25, { ImageTransparency = 1 })
	end
	task.delay(seconds, Effects.tween, circle, 0.3, { Size = v3(size, size, 0.05) * 1.7 }, STYLE.Quint)
	Effects.gather(place.Position, stage.color, size, seconds)
end

-- Arrows of light falling on the foes and the ground around them, over some seconds. marks: who every third one hits, in turn.
local function rain(stage, center, count, seconds, height, marks)
	local here = stage.unit.spot.Position
	marks = marks or stage.foes
	for i = 1, count do
		local foe = i % 3 == 0 and marks[(i // 3) % #marks + 1]
		local spot = foe and foe.ground + v3(between(-1, 1), 1.5, between(-1, 1)) or scatter(center, 11)
		-- Not on herself, nor between her and the camera, which looks over her right shoulder
		if spot.X > here.X - 5 and spot.Z > here.Z - 5 then spot = center * 2 - spot end
		task.delay(i / count * seconds, function()
			Effects.arrow(spot + v3(between(-4, 4), height, between(4, 9)), spot, stage.color, 0.26, 1.3)
			task.wait(0.26)
			Effects.burst(spot, "sparkle", stage.color, 4, 0.8)
			if i % 2 == 0 then Effects.shockwave(spot + up * 0.15, stage.color, 5, 0.35) end
			if i % 7 == 0 then Audio.play("hit", between(1.5, 1.9)) end
		end)
	end
end

-- The impact frames of a rain: arrows go through everyone, seen from close by. window: the one they come from.
local function pelted(stage, center, window)
	return {
		pattern = "rain", from = center + v3(4, 30, 7), struck = stage.foes, window = window,
		view = { center + v3(9, 1.6, 13), center + v3(0, 5.2, 0), 56 },
	}
end

---- Starlight Arrow

function Celeste.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	scene:arrive(unit)
	scene:setActive(nil)
	local at = unit.spot.Position
	scene:put(unit, CFrame.lookAt(at, v3(main.ground.X, at.Y, main.ground.Z)))
	local spot = unit.spot

	-- A long step towards the camera while she draws
	scene:pan("front", { spot * v3(6.8, 3.4, -4.4), spot * v3(0, 3.7, 0), 50 }, { spot * v3(4.5, 4.5, -5.8), spot * v3(0.2, 4.7, -2), 40 }, 0.6, STYLE.Quad)
	local hit = unit.actor:play("shot")
	task.wait(0.18)
	Effects.burst(spot * v3(0.2, 0.3, 0.4), "puff", DUST, 4, 0.35)
	charge(stage, spot * CFrame.new(0.35, 4.75, -4), 3.2, hit - 0.18)
	task.wait(hit - 0.18)
	local from = release(stage)
	FilmKit.shake(0.25)
	local target = scene:chest(main)
	Effects.arrow(from, target, stage.color, 0.3, 1.4)
	task.wait(0.11)
	scene:cameraStrike(unit, main)
	task.wait(0.19)
	Audio.play("hit", 0.7)
	ImpactFrames.play(stage, target, { pattern = "pierce", looks = { "dark", "bright" }, from = from, struck = { main } })
	stage.land()
	FilmKit.shake(0.5)
	task.wait(0.32)
end

---- Arrow Rain

function Celeste.skill(stage)
	local scene, unit = stage.scene, stage.unit
	local center = middle(stage.foes)
	ScreenFx.nameplate(unit.def, stage.name, 0.38)
	Moves.flourish(stage)

	-- She whirls up into the air, the camera flies ahead of her, and she shoots into the sky
	local spot = unit.spot
	scene:setActive(nil)
	scene:look("front", spot * v3(8.4, 5.6, -5), spot * v3(0, 2.8, 0.7), 48)
	local hit = unit.actor:play("leap")
	task.wait(0.15)
	scene:look("front", spot * v3(7.6, 12.6, -2.9), spot * v3(0, 10.4, 0.4), 52, 0.42, STYLE.Quad)
	Effects.shockwave(spot * v3(0, 0.2, 0), stage.color, 14)
	Effects.burst(spot * v3(0, 0.4, 0), "puff", DUST, 7, 0.6)
	Effects.burst(spot * v3(0, 1, 0), "sparkle", stage.color, 16, 0.9)
	Audio.play("whoosh", 1.1)
	task.wait(0.2)
	charge(stage, CFrame.lookAlong(spot * v3(0.3, 13.8, -2.2), spot:VectorToWorldSpace(v3(0, 1.6, -1))), 3.2, hit - 0.35)
	task.wait(hit - 0.35)
	local from = release(stage)
	local above = center + v3(0, 30, 2)
	Effects.arrow(from, from + (above - from).Unit * 40, stage.color, 0.3, 1.5)
	task.wait(0.16)

	-- It opens above them and falls as a hundred, while she comes down again in front of the camera
	scene:pan("behind", { spot * v3(7.4, 4.4, 10), center + v3(-1, 10.5, 0), 60 }, { spot * v3(6, 4.8, 8.6), center + v3(-2, 6, 0), 50 }, 1, STYLE.Quad)
	Effects.sigil(above - up * 8, stage.color, 30, 0.9)
	Effects.burst(above - up * 8, "star", stage.color, 1, 1.4)
	Audio.play("chimes", 1.4)
	local marks = { stage.main, stage.main }
	for _, foe in stage.foes do table.insert(marks, foe) end
	rain(stage, center, 40, 0.75, 22, marks)
	task.delay(0.23, Effects.burst, spot * v3(0, 0.3, 0), "puff", DUST, 5, 0.5) -- she lands
	task.wait(0.55)
	Audio.play("boom", 1.5)
	ImpactFrames.play(stage, center + up * 4, pelted(stage, center))
	Effects.light(center + up * 6, stage.color, 2, 34, 0.7)
	stage.land()
	FilmKit.shake(0.9)
	task.wait(0.6)
end

---- Starfall Requiem

-- The moon's shell is one jagged piece, used twelve times. Its middle points up, and one of its neighbours lies
-- towards its back. These are the turns that make all the edges meet.
local PIECE_MIDDLE = v3(0.00118, 0.42072, -0.01389) -- of the piece that points up, for a moon one stud across
local PIECE_TURNS = {}
do
	local out, height = 2 / math.sqrt(5), 1 / math.sqrt(5)
	local faces = { up, -up }
	for i = 0, 9 do
		local angle = math.rad(i * 36)
		table.insert(faces, v3(math.cos(angle) * out, i % 2 == 0 and height or -height, math.sin(angle) * out))
	end
	for i, face in faces do
		for _, other in faces do
			if other ~= face and other:Dot(face) > 0 then
				local back = (other - face * other:Dot(face)).Unit
				PIECE_TURNS[i] = CFrame.fromMatrix(Vector3.zero, face:Cross(back), face, back)
				break
			end
		end
	end
end

-- A dead moon: a cold shell around a light that has gone out. Returns the light, the shell, and a function that moves its
-- pieces outwards by some studs and lets them tumble. Given an eye, it hides the pieces on the far side from there.
local function buildMoon(stage, center, size)
	local core = Effects.makePart(CFrame.new(center), Vector3.one * size * 0.8)
	core.Shape, core.Material, core.Color, core.Transparency = Enum.PartType.Ball, Enum.Material.Neon, stage.deep:Lerp(SHADOW, 0.6), 0
	core.Parent = stage.night
	local shell, pieces = Instance.new("Model"), {}
	for i in PIECE_TURNS do
		pieces[i] = Shared.Models.Props.MoonShell:Clone()
		pieces[i].Size *= size
		pieces[i].Parent = shell
	end
	shell.Parent = stage.night
	local function spread(out, tumble, eye)
		for i, turn in PIECE_TURNS do
			local spin = CFrame.fromAxisAngle(PIECE_TURNS[i % 12 + 1].YVector, tumble * (i % 2 == 0 and 1 or -1.3))
			pieces[i].CFrame = CFrame.new(center + turn * (PIECE_MIDDLE * size) + turn.YVector * out) * spin * turn
			pieces[i].LocalTransparencyModifier = eye and turn.YVector:Dot(eye - center) < 0 and 1 or 0
		end
	end
	spread(0, 0)
	return core, shell, spread
end

-- Splinters of glass that fly in from all sides and gather in one point.
local function gather(stage, point, count, seconds, radius)
	for i = 1, count do
		local angle, tilt = between(0, math.pi * 2), between(-0.6, 1)
		local from = point + v3(math.cos(angle) * radius, tilt * radius * 0.6, math.sin(angle) * radius)
		local wait = i / count * seconds * 0.55
		task.delay(wait, function()
			local splinter, labels = Effects.picture(CFrame.lookAt(from, workspace.CurrentCamera.CFrame.Position, point - from), between(1.2, 2.2), Images.shard, stage.color:Lerp(i % 3 == 0 and VIOLET or WHITE, 0.3), 2.2, seconds)
			Effects.tween(splinter, seconds * 0.45, { Position = point, Size = v3(0.3, 0.3, 0.05) }, STYLE.Quad, DIRECTION.In)
			for _, label in labels do Effects.tween(label, seconds * 0.12, { ImageTransparency = 1 }, nil, nil, seconds * 0.36) end
		end)
	end
end

function Celeste.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	local actor = unit.actor
	local center = middle(stage.foes)
	FilmKit.dusk(stage)
	FilmKit.opening(stage, "vow") -- 1.05 s

	-- She steps out into a night without a moon's light, high above the clouds
	local sky = scene.CENTER + up * 900
	FilmKit.night(stage, sky, NIGHT_TOP, NIGHT_LOW)
	local moonAt = sky + v3(0, 34, -92)
	local core, shell, spread = buildMoon(stage, moonAt, 46)
	-- Light from one side only, so that the moon is round and its other half lies in the dark
	local lamp = Effects.makePart(CFrame.lookAt(moonAt + v3(-34, 24, 22), moonAt), Vector3.one)
	local light = UIKit.new("SpotLight", { Color = Color3.fromRGB(255, 214, 236), Brightness = 9, Range = 60, Angle = 100 }, lamp)
	lamp.Parent = stage.night
	local stand = CFrame.new(sky)
	FilmKit.lamps(stage, stand)
	scene:put(unit, stand)
	actor:rest()
	local ground = Effects.sigil(sky + up * 0.05, stage.color, 12, 4)
	ground.Parent = stage.night
	ScreenFx.flash(WHITE, 0.4, 0.8)
	unit.actor:play("reach", true)
	scene:pan("behind", { sky + v3(4, 2.6, 15), sky + v3(0, 14, -40), 62 }, { sky + v3(2.8, 3, 10.5), sky + v3(0, 13.4, -40), 56 }, 1.35, STYLE.Quad)
	Audio.play("chimes", 0.6)
	task.wait(1.3)

	-- The bow, and what is left of that moon's glass
	local aim = (moonAt - (sky + up * 5)).Unit
	scene:pan("front", { stand * v3(6.4, 4, -5), stand * v3(0, 4.6, -0.8), 52 }, { stand * v3(5.4, 6.3, -6.4), stand * v3(0.2, 5.2, -1.5), 43 }, 1.3, STYLE.Quad)
	actor:play("skyDraw", true)
	actor.archer:draw(aim, 1)
	local tip = stand * v3(0.3, 4.7, -0.4) + aim * 2.9
	task.delay(0.35, charge, stage, CFrame.lookAlong(tip, aim), 3, 0.9)
	gather(stage, tip, 22, 1.3, 13)
	Audio.play("sparkle", 0.8)
	task.wait(1.25)
	ScreenFx.speedLines(stage.color:Lerp(WHITE, 0.5), 0.3)
	local from = release(stage)
	FilmKit.shake(0.8)
	Effects.shockwave(stand * v3(0, 0.3, 0), stage.color, 26)

	-- The arrow finds the heart of the moon
	scene:pan("behind", { sky + v3(-15, 20, 2), moonAt, 60 }, { sky + v3(-9, 18, -16), moonAt, 56 }, 1.2, STYLE.Quad)
	Effects.arrow(from, moonAt + v3(0, -4, 16), stage.color, 0.42, 5)
	task.wait(0.36)
	Effects.burst(moonAt + (from - moonAt).Unit * 23.5, "star", stage.color, 1, 1.5) -- where its tip goes in
	task.wait(0.06)
	ScreenFx.flash(stage.color:Lerp(WHITE, 0.5), 0.35, 0.55)
	Audio.play("ice", 0.7)
	FilmKit.shake(1)
	Effects.tween(core, 0.5, { Color = stage.color, Size = core.Size * 1.12 }, STYLE.Quad, DIRECTION.In)
	for i = 1, 8 do -- light leaks out between the pieces
		spread(i * 0.3, 0)
		Effects.burst(moonAt + v3(between(-1, 1), between(-1, 1), 1).Unit * 23, "sparkle", stage.color, 6, 2.2)
		task.wait(0.07)
	end

	-- It breaks open, and a great window of light unfolds from it
	Audio.play("boom", 0.8)
	local behind = sky + v3(3.4, 5, 13.5) -- the moon is above her from there
	spread(7, 0.3, behind)
	ImpactFrames.play(stage, moonAt + v3(5, -4, 0), { pattern = "shatter", from = sky + v3(0.6, 5.5, -2), things = { [shell] = "others" }, view = { behind, sky + v3(0, 12, -40), 58 } })
	Audio.play("chimes", 1.2)
	FilmKit.shake(2)
	ScreenFx.flash(WHITE, 0.6, 0.85)
	scene:pan("behind", { sky + v3(0, 9, 26), sky + v3(0, 30, -60), 66 }, { sky + v3(0, 6, 34), sky + v3(0, 33, -60), 70 }, 1.1, STYLE.Quint)
	Effects.tween(core, 0.3, { Size = Vector3.one, Transparency = 1 }, STYLE.Quad)
	Effects.tween(light, 0.3, { Brightness = 3 })
	RoseWindow.open(CFrame.lookAt(moonAt, sky + v3(0, 8, 30)), 112, 0.8, 2.2, stage.night, true)
	local began = os.clock()
	while os.clock() - began < 0.9 do
		local t = (os.clock() - began) / 0.9
		spread(7 + 56 * (1 - (1 - t) ^ 2), 0.3 + t * 2.3)
		task.wait()
	end

	-- Its light rains down on the battlefield
	scene:put(unit, unit.home)
	actor:rest()
	stage.night:ClearAllChildren()
	FilmKit.night(stage, scene.CENTER, NIGHT_TOP, NIGHT_LOW)
	ScreenFx.flash(WHITE, 0.35, 0.9)
	scene:pan("behind", { center + v3(17, 3, 21), center + v3(0, 16, 0), 68 }, { center + v3(14, 5, 23), center + v3(0, 9, 0), 64 }, 1.5, STYLE.Quad)
	local window = RoseWindow.open(CFrame.lookAt(center + v3(-32, 42, -47), center + v3(14, 5, 23)), 66, 0.6, 2, stage.night, true)
	local glow = Effects.makePart(CFrame.new(center + v3(-8, 21, -9)), Vector3.one) -- what the window throws on everyone
	UIKit.new("PointLight", { Color = stage.color:Lerp(WHITE, 0.45), Brightness = 0.6, Range = 48 }, glow)
	glow.Parent = stage.night
	Effects.sigil(center + up * 0.15, stage.color, 36, 1.8)
	Audio.play("whoosh", 0.6)
	rain(stage, center, 84, 1.5, 34)
	for i = 1, 5 do
		task.wait(0.2)
		FilmKit.shake(0.3 + i * 0.12)
		Audio.play("sparkle", 0.9 + i * 0.12)
	end
	FilmKit.impact(stage, center, 16, pelted(stage, center, window))
	for _, foe in stage.foes do Effects.pillar(foe.ground, stage.color, 5, 50, 0.9, 0.5) end

	-- Stardust, and quiet: she sinks to the ground in front of a small window of her own
	task.wait(0.45)
	local rest = CFrame.new(center + v3(3, 0, 14))
	actor:play("farewell", true, true)
	task.wait() -- joints follow one frame later
	scene:put(unit, rest)
	FilmKit.lamps(stage, rest)
	RoseWindow.open(CFrame.lookAt(rest * v3(-0.75, 5.8, 2.6), rest * v3(1.2, 4.6, -7)), 9.5, 0.35, 1, stage.night) -- behind her head
	scene:pan("front", { rest * v3(2.8, 5.4, -8), rest * v3(-0.2, 5.2, 0), 50 }, { rest * v3(1.6, 4.5, -6), rest * v3(-0.1, 4.9, 0), 44 }, 1.2, STYLE.Quad)
	for _ = 1, 5 do
		for _ = 1, 2 do Effects.burst(rest * v3(between(-4, 4), between(2.5, 8), between(0, 2)), "sparkle", stage.color, 4, 0.35) end
		task.wait(0.2)
	end
end

---- Nightfall

-- The impact frames of her new body: light bursts from its halo over everyone. wait: how far her arms still are from being
-- wide open, in seconds.
local function unveil(stage, wait, looks)
	local giant = stage.unit.actor
	giant:skip(wait)
	ImpactFrames.play(stage, giant.halo:middle(), { pattern = "rays", looks = looks })
end

function Celeste.special(stage)
	local scene, unit = stage.scene, stage.unit
	local actor = unit.actor
	FilmKit.dusk(stage)
	FilmKit.opening(stage, "vow") -- 1.05 s

	-- A window of glass opens behind her, and its lights go out one after another
	actor:play("curl", true)
	ScreenFx.mood({ TintColor = Color3.fromRGB(176, 150, 235), Brightness = -0.2, Contrast = 0.2, Saturation = -0.45 }, 1.2)
	scene:pan("front", { near(stage, 2.6, 2.4, -8.4), near(stage, 0, 3.9, 0), 58 }, { near(stage, 1.2, 4, -7.8), near(stage, 0, 5.1, 0), 54 }, 1.7, STYLE.Quad)
	Audio.play("chimes", 0.5)
	local holder = Effects.makePart(unit.home, Vector3.one, 1.75)
	local window = RoseWindow.open(CFrame.lookAt(near(stage, 0, 5.2, 1.6), near(stage, 1.2, 3.4, -7)), 9, 0.5, 1.5, holder)
	local bow = actor.model.Weapon
	Effects.show(bow, false) -- its string. It comes back together with the rest of her
	Effects.tween(bow, 0.7, { LocalTransparencyModifier = 1 })
	Effects.burst(bow.Position, "sparkle", stage.color, 26, 0.8)
	local heart = scene:chest(unit)
	for i = 1, 8 do
		window:light(1 - i / 8, 0.15)
		Effects.burst(near(stage, between(-3, 3), between(4, 7.5), 1.2), "shard", VIOLET, 3, 0.4)
		if i % 3 == 1 then Effects.burst(unit.ground + up, "puff", SHADOW, 4, 0.7) end
		task.wait(0.15)
	end

	-- She becomes a shadow, and the shadow sinks into a lantern
	actor.outline.FillColor = SHADOW
	Effects.tween(actor.outline, 0.3, { FillTransparency = 0 })
	Audio.play("whoosh", 0.4)
	task.wait(0.35)
	Effects.burst(heart, "puff", SHADOW, 12, 0.8)
	Effects.burst(heart, "glow", VIOLET, 30, 1.2)
	ScreenFx.flash(SHADOW, 0.4, 0.8)
	stage.transform()
	actor.outline.FillTransparency = 1
	scene:solo(nil)
	local giant = unit.actor
	giant:emerge(1.7)
	FilmKit.shake(0.6)

	-- Behind the team the ground opens, and she rises
	local line = middle(stage.allies)
	local below = giant.anchor.Position
	ScreenFx.mood({ TintColor = Color3.fromRGB(214, 192, 255), Brightness = -0.02, Contrast = 0.1, Saturation = 0 }, 0.7)
	Effects.sigil(below + up * 0.2, VIOLET, 34, 1.8)
	for i = 0, 2 do task.delay(i * 0.25, Effects.burst, below + up, "puff", SHADOW, 12, 1.8) end
	Audio.play("thunder", 0.5)
	scene:pan("front", { line + v3(7, 1.6, -13), line + v3(0, 4, 6), 58 }, { line + v3(5, 1.2, -15), line + v3(0, 13.5, 6), 66 }, 1.6, STYLE.Quad)
	for i = 1, 4 do
		task.wait(0.3)
		FilmKit.shake(0.35 + i * 0.1)
	end

	-- Her arms open over everyone
	Audio.play("boom", 0.7)
	unveil(stage, 0.35)
	ScreenFx.speedLines(VIOLET, 0.4)
	Effects.shockwave(below + up * 0.3, VIOLET, 60, 0.9)
	for i = 1, 12 do Effects.burst(giant.halo:rim(i / 12), "glow", VIOLET, 5, 1.6) end -- none in front of her empty face
	stage.land()
	task.wait(0.25)
	local head = giant:headPosition()
	ScreenFx.title(giant.def, giant.def.name, 1.05)
	scene:pan("front", { head + v3(-5, -8, -23), head + v3(0, 0.5, 0), 60 }, { head + v3(-3, -6, -19), head + v3(0, 1, 0), 55 }, 1.4)
	task.wait(1.35)
end

---- The same moves with the films off, right after a cut-in

Celeste.quick = {}

function Celeste.quick.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	local center = middle(stage.foes)
	scene:arrive(unit)
	scene:setActive(nil)
	release(stage)
	local spot = unit.spot
	scene:pan("behind", { spot * v3(7.4, 4, 10), center + v3(-1, 9, 0), 58 }, { spot * v3(6, 4.6, 8.6), center + v3(-2, 6, 0), 50 }, 0.8, STYLE.Quad)
	Effects.sigil(center + up * 20, stage.color, 30, 0.7)
	rain(stage, center, 40, 0.6, 24)
	task.wait(0.5)
	FilmKit.impact(stage, center, 13, pelted(stage, center))
	task.wait(0.45)
end

function Celeste.quick.special(stage)
	local scene, unit = stage.scene, stage.unit
	scene:setActive(nil)
	Effects.burst(scene:chest(unit), "puff", SHADOW, 12, 0.9)
	ScreenFx.flash(SHADOW, 0.35, 0.85)
	stage.transform()
	unit.actor:emerge(0.8)
	scene:cameraAllies()
	Audio.play("thunder", 0.6)
	task.wait(0.45)
	Audio.play("boom", 0.8)
	unveil(stage, 1, { "dark", "bright" })
	FilmKit.shake(1)
	Effects.shockwave(unit.actor.anchor.Position + up * 0.3, VIOLET, 50, 0.8)
	stage.land()
	task.wait(0.6)
end

return Celeste
