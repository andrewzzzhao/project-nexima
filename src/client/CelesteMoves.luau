-- How Celeste fights: arrows of light, the fall of a dead moon, and the night she turns into. FilmKit explains stage.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Images = require(Shared.Data.Images)
local Audio = require(script.Parent.Audio)

local Effects = require(script.Parent.Effects)
local FilmKit = require(script.Parent.FilmKit)
local Moves = require(script.Parent.Moves)
local ScreenFx = require(script.Parent.ScreenFx)

local CelesteMoves = {}

local up, v3 = Vector3.yAxis, Vector3.new
local WHITE = Color3.new(1, 1, 1)
local NIGHT_TOP, NIGHT_LOW = Color3.fromRGB(14, 12, 40), Color3.fromRGB(120, 52, 130)
local VIOLET, SHADOW = Color3.fromRGB(170, 90, 220), Color3.fromRGB(38, 20, 58)
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local random = Random.new()
local near, middle, scatter = FilmKit.near, FilmKit.middle, FilmKit.scatter

local function between(low, high) return random:NextNumber(low, high) end

-- Lets the arrow go, with a flash at the bow. Returns where it starts.
local function release(stage)
	local actor = stage.unit.actor
	local from = actor.archer:release().Position
	Effects.burst(from, "star", stage.color, 1, 0.3)
	Effects.burst(from, "sparkle", stage.color, 8, 0.6)
	Audio.play("whoosh", 1.5)
	Audio.play("sparkle", 1.7)
	return from
end

-- Arrows of light falling on the foes and the ground around them, over some seconds.
local function rain(stage, center, count, seconds, height)
	for i = 1, count do
		local foe = i % 3 == 0 and stage.foes[(i // 3) % #stage.foes + 1]
		local spot = foe and foe.ground + v3(between(-1, 1), 1.5, between(-1, 1)) or scatter(center, 11)
		task.delay(i / count * seconds, function()
			Effects.arrow(spot + v3(between(-4, 4), height, between(4, 9)), spot, stage.color, 0.26, 1.3)
			task.wait(0.26)
			Effects.burst(spot, "sparkle", stage.color, 4, 0.8)
			if i % 2 == 0 then Effects.shockwave(spot + up * 0.15, stage.color, 5, 0.35) end
			if i % 7 == 0 then Audio.play("hit", between(1.5, 1.9)) end
		end)
	end
end

---- Starlight Arrow

function CelesteMoves.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	scene:arrive(unit)
	scene:setActive(nil)
	local at = unit.spot.Position
	scene:put(unit, CFrame.lookAt(at, v3(main.ground.X, at.Y, main.ground.Z)))
	local spot = unit.spot
	scene:pan("front", { spot * v3(5.6, 4.4, -3.4), spot * v3(0, 4.3, -0.8), 50 }, { spot * v3(4.8, 4.6, -3.8), spot * v3(0, 4.5, -1), 42 }, 0.6, STYLE.Quad)
	task.wait(unit.actor:play("bowShot"))
	local from = release(stage)
	local target = scene:chest(main)
	Effects.arrow(from, target, stage.color, 0.17, 1.4)
	task.wait(0.05)
	scene:cameraStrike(unit, main)
	task.wait(0.12)
	stage.land()
	FilmKit.shake(0.5)
	task.wait(0.32)
end

---- Arrow Rain

function CelesteMoves.skill(stage)
	local scene, unit = stage.scene, stage.unit
	local center = middle(stage.foes)
	ScreenFx.nameplate(unit.def, stage.name, 0.38)
	Moves.flourish(stage)

	-- One arrow straight into the sky
	local spot = unit.spot
	scene:setActive(nil)
	scene:pan("front", { spot * v3(5, 1.2, -5), spot * v3(0, 3.4, 0), 58 }, { spot * v3(4.4, 0.9, -4.6), spot * v3(0, 4.4, 0), 62 }, 0.62, STYLE.Quad)
	task.wait(unit.actor:play("bowSky"))
	local from = release(stage)
	local above = center + v3(0, 30, 2)
	Effects.arrow(from, from + (above - from).Unit * 40, stage.color, 0.3, 1.5)
	task.wait(0.16)

	-- It opens above them, and falls as a hundred
	scene:pan("behind", { center + v3(13, 3.4, 17), center + v3(0, 9, 0), 66 }, { center + v3(11, 5, 18), center + v3(0, 4.5, 0), 58 }, 1, STYLE.Quad)
	Effects.sigil(above - up * 8, stage.color, 30, 0.9)
	Effects.burst(above - up * 8, "star", stage.color, 1, 1.4)
	Audio.play("chimes", 1.4)
	rain(stage, center, 34, 0.75, 22)
	task.wait(0.55)
	Effects.light(center + up * 6, stage.color, 2, 34, 0.7)
	Audio.play("boom", 1.5)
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

-- A dead moon: a cold shell around a light that has gone out. Returns the light, and a function that moves the pieces
-- outwards by some studs and lets them tumble.
local function buildMoon(stage, center, size)
	local core = Effects.makePart(CFrame.new(center), Vector3.one * size * 0.8)
	core.Shape, core.Material, core.Color, core.Transparency = Enum.PartType.Ball, Enum.Material.Neon, stage.deep:Lerp(SHADOW, 0.6), 0
	core.Parent = stage.night
	local pieces = {}
	for i in PIECE_TURNS do
		pieces[i] = Shared.Models.Props.MoonShell:Clone()
		pieces[i].Size *= size
		pieces[i].Parent = stage.night
	end
	local function spread(out, tumble)
		for i, turn in PIECE_TURNS do
			local spin = CFrame.fromAxisAngle(PIECE_TURNS[i % 12 + 1].YVector, tumble * (i % 2 == 0 and 1 or -1.3))
			pieces[i].CFrame = CFrame.new(center + turn * (PIECE_MIDDLE * size) + turn.YVector * out) * spin * turn
		end
	end
	spread(0, 0)
	return core, spread
end

-- Little moths of light that fly in from all sides and gather in one point.
local function gather(stage, point, count, seconds, radius)
	for i = 1, count do
		local angle, tilt = between(0, math.pi * 2), between(-0.6, 1)
		local from = point + v3(math.cos(angle) * radius, tilt * radius * 0.6, math.sin(angle) * radius)
		local wait = i / count * seconds * 0.55
		task.delay(wait, function()
			local moth, labels = Effects.picture(CFrame.lookAt(from, workspace.CurrentCamera.CFrame.Position) * CFrame.Angles(0, 0, between(-0.5, 0.5)), between(1, 1.9), Images.moth, stage.color:Lerp(WHITE, 0.3), 2.4, seconds)
			Effects.tween(moth, seconds * 0.45, { Position = point, Size = v3(0.3, 0.3, 0.05) }, STYLE.Quad, DIRECTION.In)
			for _, label in labels do Effects.tween(label, seconds * 0.12, { ImageTransparency = 1 }, nil, nil, seconds * 0.36) end
		end)
	end
end

function CelesteMoves.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	local actor = unit.actor
	local center = middle(stage.foes)
	FilmKit.dim(Color3.fromRGB(255, 220, 240), 0.08)
	FilmKit.opening(stage) -- 1.05 s

	-- She steps out into a night without a moon's light, high above the clouds
	local sky = scene.CENTER + up * 900
	FilmKit.night(stage, sky, NIGHT_TOP, NIGHT_LOW)
	local moonAt = sky + v3(0, 34, -92)
	local core, spread = buildMoon(stage, moonAt, 46)
	local stand = CFrame.new(sky)
	scene:put(unit, stand)
	actor:rest(0)
	local ground = Effects.sigil(sky + up * 0.05, stage.color, 12, 4)
	ground.Parent = stage.night
	ScreenFx.flash(WHITE, 0.4, 0.8)
	scene:pan("behind", { sky + v3(3.4, 1.2, 15), sky + v3(0, 14, -40), 62 }, { sky + v3(2.2, 2, 11), sky + v3(0, 13, -40), 56 }, 1.35, STYLE.Quad)
	Audio.play("chimes", 0.6)
	task.wait(1.3)

	-- The bow, and the last moths of that moon
	local aim = (moonAt - (sky + up * 5)).Unit
	scene:pan("front", { stand * v3(5.8, 4.4, -4.2), stand * v3(0, 5.2, -0.8), 50 }, { stand * v3(4.8, 4.6, -4.6), stand * v3(0, 5.5, -1), 42 }, 1.3, STYLE.Quad)
	actor:play("bowSky", true)
	actor.archer:draw(aim, 0.9)
	gather(stage, stand * v3(0, 6.4, -4), 22, 1.3, 13)
	Audio.play("sparkle", 0.8)
	task.wait(1.25)
	ScreenFx.speedLines(stage.color:Lerp(WHITE, 0.5), 0.3)
	local from = release(stage)
	FilmKit.shake(0.8)
	Effects.shockwave(stand * v3(0, 0.3, 0), stage.color, 26)

	-- The arrow finds the heart of the moon
	scene:pan("behind", { sky + v3(-15, 20, 2), moonAt, 60 }, { sky + v3(-9, 18, -16), moonAt, 56 }, 1.2, STYLE.Quad)
	Effects.arrow(from, moonAt + v3(0, -4, 16), stage.color, 0.42, 5)
	task.wait(0.42)
	ScreenFx.flash(stage.color:Lerp(WHITE, 0.5), 0.35, 0.55)
	Audio.play("ice", 0.7)
	FilmKit.shake(1)
	Effects.tween(core, 0.5, { Color = stage.color, Size = core.Size * 1.12 }, STYLE.Quad, DIRECTION.In)
	for i = 1, 8 do -- light leaks out between the pieces
		spread(i * 0.3, 0)
		Effects.burst(moonAt + v3(between(-1, 1), between(-1, 1), 1).Unit * 23, "sparkle", stage.color, 6, 2.2)
		task.wait(0.07)
	end

	-- It breaks open, and a great moth of light unfolds from it
	ScreenFx.impact()
	Audio.play("boom", 0.8)
	Audio.play("chimes", 1.2)
	FilmKit.shake(2)
	ScreenFx.flash(WHITE, 0.6, 0.85)
	scene:pan("behind", { sky + v3(0, 9, 26), sky + v3(0, 30, -60), 66 }, { sky + v3(0, 6, 34), sky + v3(0, 33, -60), 70 }, 1.1, STYLE.Quint)
	Effects.tween(core, 0.7, { Size = Vector3.one * 4, Transparency = 1 }, STYLE.Quad)
	local facing = CFrame.lookAt(moonAt, sky + v3(0, 8, 30))
	for layer, info in { { 150, stage.color, 1.5 }, { 104, WHITE, 2.2 } } do
		local moth, labels = Effects.picture(facing * CFrame.new(0, 0, -layer), 20, layer == 1 and Images.glow or Images.moth, info[2], info[3], 1.4)
		moth.Parent = stage.night
		Effects.tween(moth, 0.7, { Size = v3(info[1], info[1], 0.05) }, STYLE.Back)
		for _, label in labels do Effects.tween(label, 0.4, { ImageTransparency = 1 }, nil, nil, 0.75) end
	end
	local began = os.clock()
	while os.clock() - began < 0.9 do
		local t = (os.clock() - began) / 0.9
		spread(2.4 + 60 * (1 - (1 - t) ^ 2), t * 2.6)
		task.wait()
	end

	-- Its light rains down on the battlefield
	scene:put(unit, unit.home)
	actor:rest(0)
	stage.night:ClearAllChildren()
	FilmKit.night(stage, scene.CENTER, NIGHT_TOP, NIGHT_LOW)
	ScreenFx.flash(WHITE, 0.35, 0.9)
	scene:pan("behind", { center + v3(17, 3, 21), center + v3(0, 16, 0), 68 }, { center + v3(14, 5, 23), center + v3(0, 9, 0), 64 }, 1.5, STYLE.Quad)
	local moth = Effects.picture(CFrame.lookAt(center + v3(-32, 42, -47), center + v3(14, 5, 23)), 64, Images.moth, stage.color:Lerp(WHITE, 0.4), 2.2, 3.4)
	moth.Parent = stage.night
	Effects.sigil(center + up * 0.15, stage.color, 36, 1.8)
	Audio.play("whoosh", 0.6)
	rain(stage, center, 84, 1.5, 34)
	for i = 1, 5 do
		task.wait(0.2)
		FilmKit.shake(0.3 + i * 0.12)
		Audio.play("sparkle", 0.9 + i * 0.12)
	end
	FilmKit.impact(stage, center, 16) -- lands after 0.1 s
	for _, foe in stage.foes do Effects.pillar(foe.ground, stage.color, 5, 50, 0.9, 0.5) end

	-- Stardust, and quiet
	task.wait(0.45)
	scene:put(unit, CFrame.new(center + v3(3, 0, 13)))
	scene:pan("behind", { center + v3(-1.8, 1.9, 20.5), center + v3(-1, 6.5, 6), 56 }, { center + v3(-1.2, 2.3, 21.5), center + v3(-1, 7, 6), 52 }, 1.2)
	for _ = 1, 5 do
		Effects.burst(scatter(center, 9) + up * between(4, 10), "sparkle", stage.color, 10, 1.2)
		task.wait(0.2)
	end
end

---- Nightfall

function CelesteMoves.special(stage)
	local scene, unit = stage.scene, stage.unit
	local actor = unit.actor
	FilmKit.dim(Color3.fromRGB(225, 200, 255), 0.12)
	FilmKit.opening(stage) -- 1.05 s

	-- The lamp in her goes out
	actor:play("pray", true)
	ScreenFx.mood({ TintColor = Color3.fromRGB(176, 150, 235), Brightness = -0.2, Contrast = 0.2, Saturation = -0.45 }, 1.2)
	scene:pan("front", { near(stage, 2.6, 2, -8.4), near(stage, 0, 3.6, 0), 52 }, { near(stage, 1.2, 3.2, -6.6), near(stage, 0, 3.9, 0), 44 }, 1.7, STYLE.Quad)
	Audio.play("chimes", 0.5)
	local bow = actor.model.Weapon
	Effects.show(bow, false) -- its string. It comes back together with the rest of her
	Effects.tween(bow, 0.7, { LocalTransparencyModifier = 1 })
	Effects.burst(bow.Position, "sparkle", stage.color, 26, 0.8)
	local heart = scene:chest(unit)
	for i = 1, 8 do
		local angle = i * 2.4
		local moth, labels = Effects.picture(CFrame.lookAt(near(stage, math.cos(angle) * 1.6, 1.5, math.sin(angle) * 1.6), near(stage, 1.2, 3.2, -6.6)) * CFrame.Angles(0, 0, between(-0.6, 0.6)), 0.7, Images.moth, VIOLET, 2.2, 1.3)
		Effects.tween(moth, 1.2, { Position = near(stage, math.cos(angle + 1.4) * 4.6, 7.5 + i % 3, math.sin(angle + 1.4) * 4.6), Size = v3(1.9, 1.9, 0.05) }, STYLE.Sine)
		for _, label in labels do Effects.tween(label, 0.4, { ImageTransparency = 1 }, nil, nil, 0.8) end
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
	Effects.sigil(below + up * 0.2, VIOLET, 34, 1.8)
	for i = 0, 2 do task.delay(i * 0.25, Effects.burst, below + up, "puff", SHADOW, 12, 1.8) end
	Audio.play("thunder", 0.5)
	scene:pan("front", { line + v3(7, 1.6, -13), line + v3(0, 4, 6), 58 }, { line + v3(5, 1.2, -15), line + v3(0, 13.5, 6), 66 }, 1.6, STYLE.Quad)
	for i = 1, 4 do
		task.wait(0.3)
		FilmKit.shake(0.35 + i * 0.1)
	end

	-- Wings open over everyone
	Audio.play("boom", 0.7)
	ScreenFx.impact()
	ScreenFx.speedLines(VIOLET, 0.4)
	Effects.shockwave(below + up * 0.3, VIOLET, 60, 0.9)
	Effects.burst(below + up * 22, "glow", VIOLET, 60, 2.6)
	stage.land()
	task.wait(0.25)
	local mask = giant.giant.Mask.Position
	ScreenFx.title(giant.def, giant.def.name, 1.05)
	scene:pan("front", { mask + v3(-9, -5, -19), mask + v3(0, -1, 0), 50 }, { mask + v3(-5.5, -4, -14), mask, 44 }, 1.4)
	task.wait(1.35)
end

---- The same moves with the films off, right after a cut-in

CelesteMoves.quick = {}

function CelesteMoves.quick.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	local center = middle(stage.foes)
	scene:arrive(unit)
	scene:setActive(nil)
	release(stage)
	scene:pan("behind", { center + v3(13, 4, 17), center + v3(0, 8, 0), 64 }, { center + v3(11, 5, 18), center + v3(0, 4.5, 0), 58 }, 0.8, STYLE.Quad)
	Effects.sigil(center + up * 20, stage.color, 30, 0.7)
	rain(stage, center, 40, 0.6, 24)
	task.wait(0.5)
	FilmKit.impact(stage, center, 13)
	task.wait(0.6)
end

function CelesteMoves.quick.special(stage)
	local scene, unit = stage.scene, stage.unit
	scene:setActive(nil)
	Effects.burst(scene:chest(unit), "puff", SHADOW, 12, 0.9)
	ScreenFx.flash(SHADOW, 0.35, 0.85)
	stage.transform()
	unit.actor:emerge(0.8)
	scene:cameraAllies()
	Audio.play("thunder", 0.6)
	task.wait(0.55)
	FilmKit.shake(1)
	Effects.shockwave(unit.actor.anchor.Position + up * 0.3, VIOLET, 50, 0.8)
	Audio.play("boom", 0.8)
	stage.land()
	task.wait(0.75)
end

return CelesteMoves
