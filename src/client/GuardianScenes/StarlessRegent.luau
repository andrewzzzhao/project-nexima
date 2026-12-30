-- The Starless Regent has lost his stars and takes them from everybody else. When he comes the sky goes dark, and he closes his hand
-- around the last star. See GuardianScenes.
local Audio = require(script.Parent.Parent.Audio)
local BrokenMask = require(script.Parent.Parent.BrokenMask)
local CameraRig = require(script.Parent.Parent.CameraRig)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local GuardianSky = require(script.Parent.Parent.GuardianSky)
local Strokes = require(script.Parent.Parent.Strokes)
local Body = require(script.Parent.Parent.EnemyActors.StarlessRegent)

local rgb, v3, up = Color3.fromRGB, Vector3.new, Vector3.yAxis
local WHITE, STAR, SMOKE = Color3.new(1, 1, 1), rgb(206, 222, 255), rgb(74, 40, 84)
local EYES = { v3(-0.25, 0.09, -0.2), v3(0.25, 0.09, -0.2) } -- of the mask, in the studs of a body that isn't enlarged
local BLADES = { 1, 7, 2, 6, 3, 5, 4 } -- the crown opens from the outside to the middle
local WINGS = { 8, 11, 9, 12, 10, 13 } -- and the dark blades behind his back (see Guardians)

local Regent = { starry = true, named = { 3.83, "He lost his stars, and took the sky for it" }, after = "Now nothing shines but his crown" }

local sky = GuardianSky.rows
Regent.looks = {
	dark = {
		sky = sky({ 7, 4, 18, 1 }, { 8, 4, 20, 1 }, { 11, 5, 24, 1 }, { 18, 6, 28, 1 }, { 34, 8, 34, 1 }, { 46, 10, 38, 1 }, { 20, 6, 26, 1 }, { 8, 4, 18, 1 }),
		light = Color3.new(0.42, 0.32, 0.46), sun = 0.08, rim = 0.75, gate = 0.05, pool = 0.8, key = 0.2, warmth = rgb(255, 120, 130), edge = { rgb(255, 72, 112), 1.2 },
	},
	-- Two thirds of the light: the evening of the day, with the large planet dimly behind it
	reign = {
		sky = sky({ 16, 8, 40, 0.94 }, { 20, 9, 46, 0.9 }, { 32, 12, 56, 0.78 }, { 54, 16, 66, 0.8 }, { 100, 26, 74, 0.84 }, { 122, 32, 76, 0.86 }, { 52, 18, 58, 0.9 }, { 20, 10, 40, 1 }),
		light = Color3.new(0.86, 0.7, 0.8), sun = 0.52, rim = 0.55, gate = 0.3, pool = 0.7, key = 0.75, warmth = rgb(255, 176, 160), edge = { rgb(255, 92, 128), 0.9 },
		weather = { color = rgb(255, 132, 168), way = v3(0.5, 1.4, 0.2), long = 0.2, wide = 0.2, clear = 0.2 },
		mood = { TintColor = rgb(255, 240, 246), Brightness = 0, Contrast = 0.06, Saturation = 0.06 },
	},
	-- The large planet is all that still shines, for one last picture of it
	last = {
		sky = sky({ 6, 3, 14, 0.9 }, { 7, 3, 16, 0.62 }, { 10, 4, 20, 0.34 }, { 20, 6, 28, 0.6 }, { 40, 12, 40, 0.9 }, { 54, 16, 42, 0.94 }, { 22, 8, 28, 0.96 }, { 8, 4, 16, 1 }),
		light = Color3.new(0.58, 0.44, 0.56), sun = 0.2, rim = 0.4, gate = 0.1, pool = 0.5, key = 0.5, warmth = rgb(255, 150, 140), edge = { rgb(255, 92, 120), 1.2 },
	},
	-- The rest of the battle: the planet is black with a red edge of light, and everything below it gets only that
	eclipse = {
		sky = sky({ 8, 3, 12, 1 }, { 12, 4, 16, 1 }, { 22, 5, 22, 1 }, { 46, 10, 30, 1 }, { 84, 21, 41, 1 }, { 110, 32, 48, 1 }, { 46, 10, 26, 1 }, { 14, 4, 14, 1 }), clouds = true,
		light = Color3.new(0.62, 0.56, 0.64), sun = 0.36, rim = 0.8, gate = 0.2, pool = 1, key = 0.65, warmth = rgb(255, 220, 210), back = 0.45, edge = { rgb(255, 60, 70), 1.2 },
		weather = { color = rgb(255, 110, 70), way = v3(1.3, 3.2, 0.5), long = 0.36, wide = 0.2, clear = 0.1 },
		mood = { TintColor = rgb(255, 244, 244), Brightness = 0, Contrast = 0.08, Saturation = -0.04 },
	},
	-- While the stars are gone: as dark as when he came, also in the middle of a move
	void = {
		sky = sky({ 5, 3, 14, 1 }, { 6, 3, 16, 1 }, { 9, 4, 20, 1 }, { 15, 5, 26, 1 }, { 30, 8, 34, 1 }, { 42, 10, 38, 1 }, { 18, 6, 26, 1 }, { 8, 4, 18, 1 }),
		light = Color3.new(0.4, 0.3, 0.44), sun = 0.12, rim = 1, gate = 0.05, pool = 0.9, key = 0.35, warmth = rgb(255, 130, 140), back = 0.45, edge = { rgb(255, 72, 112), 1.5 }, always = true,
	},
	-- Every star is back, and there have never been so many of them
	free = {
		sky = sky({ 14, 20, 74, 0.8 }, { 20, 28, 92, 0.72 }, { 36, 48, 132, 0.6 }, { 74, 76, 170, 0.45 }, { 180, 140, 190, 0.3 }, { 255, 206, 160, 0.3 }, { 90, 90, 160, 0.2 }, { 20, 24, 70, 0.2 }),
		light = WHITE, sun = 1, rim = 0, gate = 1, pool = 1, key = 1, warmth = CameraRig.WARM, free = true,
	},
}


-- His eyes light up: two flat flashes on the mask.
local function flare(actor, size, seconds)
	Audio.play("blade.gleam", 0.7)
	for _, eye in EYES do
		local function place() return actor:worldFrame(actor.now.Mask * CFrame.new(eye)) end
		Strokes.slit(function() return Strokes.along(place().Position, workspace.CurrentCamera.CFrame.RightVector) end, rgb(255, 96, 128), 1.15 * size, 0.15 * size, seconds, { hang = 0.2 })
		Effects.burst(place().Position, "sparkle", rgb(255, 150, 170), 2, 0.12 * size, 0.4)
	end
end

-- There has never been anybody behind the mask, only the sky that he has stolen: the hood is as black as the night, and full of small
-- stars that twinkle. (Nothing round and bright may ever be in there: it would look like an eye.) Returns two functions: one that lets
-- them fly out of it, upwards and to both sides, and one that puts out what is left within some seconds.
local OPENING = CFrame.new(0, 0.97, -0.6) * CFrame.Angles(math.rad(-11), 0, 0) -- behind the mask, seen from the joint of his head
local function newHollow(actor)
	local size = actor.size
	local pane = Effects.makePart(actor:worldFrame(actor.now.Head * OPENING), v3(1.72, 2, 0.08) * size) -- its edge is in the cloth
	Instance.new("SpecialMesh", pane).MeshType = Enum.MeshType.Sphere
	pane.Material, pane.Color = Enum.Material.Neon, Effects.neon(rgb(9, 6, 26))
	Effects.tween(pane, 0.16, { Transparency = 0 })
	local field = Effects.makePart(pane.CFrame, pane.Size * v3(0.86, 0.86, 1)) -- where stars can be: not on the cloth
	field.Parent = pane
	local still, flying = {}, {}
	local function stars(scale, color, rate, list)
		local new = Effects.emitter("sparkle", color, scale * size)
		new.RotSpeed, new.Rate, new.Parent = NumberRange.new(-20, 20), rate, field
		table.insert(list, new)
		return new
	end
	for _, info in { { 0.05, STAR, 60 }, { 0.09, WHITE, 26 }, { 0.14, GuardianSky.GOLD, 7 } } do
		local new = stars(info[1], info[2], info[3], still)
		new.Shape, new.ShapeStyle = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeStyle.Volume
		new.Speed, new.LockedToPart, new.Lifetime, new.ZOffset, new.Enabled = NumberRange.new(0), true, NumberRange.new(0.4, 0.9), 0.1, true
		new:Emit(info[3] // 3)
	end
	local off = CameraRig.watch(function()
		pane.CFrame = actor:worldFrame(actor.now.Head * OPENING)
		field.CFrame = pane.CFrame
	end)
	local light, aura
	local function open()
		light = Instance.new("PointLight")
		light.Color, light.Brightness, light.Range, light.Parent = STAR:Lerp(WHITE, 0.4), 1.6, 22, pane
		aura = Effects.halo(pane, 5.6 * size, { { 1, STAR, 0.6 } }, -1.2 * size) -- behind the hood, so that it has a bright edge
		for _, new in still do -- the camera is farther away now
			local points = new.Size.Keypoints
			for i, point in points do points[i] = NumberSequenceKeypoint.new(point.Time, point.Value * 2, point.Envelope * 2) end
			new.Size = NumberSequence.new(points)
		end
		for i, scale in { 0.18, 0.3, 0.46 } do -- many small ones and a few larger ones
			local new = stars(scale, i == 2 and GuardianSky.GOLD or STAR, 66 / i, flying)
			new.EmissionDirection, new.SpreadAngle, new.Brightness = Enum.NormalId.Front, Vector2.new(70, 60), 1.4
			new.Speed, new.Drag, new.Acceleration, new.Lifetime = NumberRange.new(3 * size, 9 * size), 1.4, v3(0, 14, 0), NumberRange.new(0.5, 1.1)
			new.Enabled = true
			new:Emit(12 // i)
		end
	end
	local function out(seconds)
		for _, new in flying do new.Rate /= 4 end
		Effects.tween(light, seconds, { Brightness = 0 })
		for _, label in aura:GetChildren() do Effects.tween(label, seconds, { ImageTransparency = 1 }) end
		task.delay(seconds, function()
			for _, list in { still, flying } do
				for _, new in list do new.Enabled = false end
			end
			pane.Transparency = 1
			task.wait(1.2) -- until the last of them have gone out
			off()
			pane:Destroy()
		end)
	end
	return open, out
end

-- Half of him is gone. So he takes the last thing that shines up there: his hand closes around the planet, and it turns black. show:
-- called when the name of this phase is to be seen
function Regent:change(show)
	local scene, unit, light = self.scene, self.unit, self.sky
	local actor, ground, spot, tone, tall = unit.actor, unit.ground, unit.home, unit.def.look.glow, unit.height
	local function at(x, y, z) return spot * v3(-x, y, -z) end

	-- A hand before his mask, and everything around him goes dim
	FilmKit.settle()
	scene:put(unit, spot) -- the last blow may have turned him round
	scene:pan("behind", { at(-0.35 * tall, 1.5, 18.5), at(0, tall * 0.7, 0), 60 }, { at(-0.2 * tall, 1.5, 15.6), at(0, tall * 0.71, 0), 60 }, 1.2, Enum.EasingStyle.Quint)
	actor:play("wane", true)
	light:light(nil, 0.5)
	light:kindle(0.25, 0.6)
	Audio.duck(0.4, 0.8)
	task.wait(0.95)

	-- He turns to it and reaches out: he on one side of the picture, and the planet on the other one
	FilmKit.settle()
	actor:play("eclipse", true, true)
	light:turn("last", 0)
	scene:look("behind", at(-2.6, 1.4, 21), at(-8.4, 12.2, -9), 56)
	scene:look("behind", at(-3, 1.4, 19.4), at(-8.8, 12.9, -10), 56, 1.1, Enum.EasingStyle.Sine)
	scene:alone(unit)
	scene:unlabel()
	Audio.play("star.pull", 0.7)
	task.wait(0.34)
	Audio.play("moon.night", 0.8)
	task.spawn(light.turn, light, "eclipse", 0.7)
	light:cover(0.55)
	Audio.play("moon.crack", 0.7)
	CameraRig.shake = math.max(CameraRig.shake, 0.9)
	task.wait(0.14)

	-- And now everything that is left belongs to him. The black planet stands behind his shoulder
	actor.raging = true
	scene:look("behind", at(0.4, 1.8, 18), at(-4.2, 8.6, 0), 57, 0.45, Enum.EasingStyle.Quint)
	task.wait(0.2)
	unit.bare = os.clock() + 1.2
	Audio.play("battle.phase")
	Audio.play("ghost.cry", 0.8)
	CameraRig.shake = math.max(CameraRig.shake, 1.1)
	light:light(rgb(255, 40, 44), 0.3, true)
	Effects.shockwave(ground + up * 0.2, tone, 46, 0.9)
	Effects.dustRing(ground, 9, 1.1, 16, SMOKE)
	Strokes.crack(ground, "Magma", tone, 11, 1.6)
	Effects.pillar(ground - v3(0, 0, 3.4), tone, 6, 30, 0.9)
	show()
	task.wait(1.3)
	CameraRig.atCut(function() light:rise(1) end)
end

-- The last blow has hit him, and he holds a hand before his mask. But light comes through between the fingers, more and more of it
local THROUGH = { { -74, 3 }, { -36, 5 }, { -6, 3.6 }, { 24, 5.6 }, { 62, 4 } } -- of each ray: how far it leans to the side, in degrees, and how long it is, in studs
function Regent:sink()
	local actor = self.unit.actor
	local size, began = actor.size, os.clock() + Body.acts.doomed.shines * actor.slow
	local holder, beams = Effects.makePart(self.scene.BELOW, v3(0.9, 1.1, 0.1) * size), {}
	local light, sparks = Instance.new("PointLight"), Effects.emitter("sparkle", STAR, 0.14 * size)
	light.Color, light.Range, light.Brightness, light.Parent = STAR, 9, 0, holder -- only for himself: a hero may stand beside him at the end of their film
	sparks.Speed, sparks.Acceleration, sparks.Rate, sparks.Parent = NumberRange.new(1, 4), up * 5, 16, holder
	for i, ray in THROUGH do
		local way = v3(math.sin(math.rad(ray[1])), math.cos(math.rad(ray[1])), -0.3).Unit
		for n, color in { STAR, WHITE } do
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = Instance.new("Attachment", holder), Instance.new("Attachment", holder)
			beam.FaceCamera, beam.Segments, beam.LightInfluence, beam.LightEmission, beam.ZOffset = true, 6, 0, 0.8, 0.1 * n
			beam.Color, beam.Transparency = ColorSequence.new(color), NumberSequence.new(n == 1 and 0.25 or 0, 1)
			beam.Width0, beam.Width1, beam.Parent = 0.2 / n, 0.9 / n, holder
			beams[beam] = { way = way * ray[2] / n ^ 0.5, late = 0.03 * i }
		end
	end
	local off = CameraRig.watch(function()
		local time = os.clock() - began
		holder.CFrame = actor:worldFrame(actor.now.Mask)
		light.Brightness, sparks.Enabled = 4 * math.clamp(time / 0.4, 0, 1), time > 0
		for beam, ray in beams do
			beam.Enabled = time > ray.late
			beam.Attachment1.Position = ray.way * math.clamp((time - ray.late) / 0.2, 0.01, 1) * (0.86 + 0.14 * math.sin(9 * time + 40 * ray.late))
		end
	end)
	function self.sunk()
		off()
		holder:Destroy()
	end
end

-- The end of him: light breaks out of the mask, it splits, and there has never been anybody behind it but the stars that he took.
-- They fly home, and the robe falls down empty.
function Regent:die()
	local scene, unit, light = self.scene, self.unit, self.sky
	local actor, ground, spot, tall = unit.actor, unit.ground, unit.home, unit.height
	local function at(x, y, z) return spot * v3(-x, y, -z) end
	if self.sunk then self.sunk() end

	-- His mask alone. Nothing is heard but the crack that runs through it
	Audio.duck(0.12, 0.9)
	FilmKit.settle()
	scene:put(unit, spot)
	actor:play("farewell", true, true)
	scene:look("behind", at(-0.8, 9.1, 7), at(-0.6, 9.4, 2.4), 28)
	scene:look("behind", at(-0.7, 11, 6.2), at(-0.3, 11.6, 1), 27, 0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut) -- as fast as he lifts it
	scene:alone(unit)
	local mask, began = BrokenMask.new(actor, scene.BELOW), os.clock()
	unit.bare = began + 2.2 -- or his outline is drawn around everything that is before him
	local off = CameraRig.watch(function()
		local function share(from, seconds) return math.clamp((os.clock() - began - from) / seconds, 0, 1) end
		mask:shine({ share(0.24, 0.3), share(0.56, 0.14) }, { 0.5 + 2.6 * share(0.4, 0.3) ^ 2, 0.5 + 3 * share(0.56, 0.14) })
	end)
	task.delay(0.24, Audio.play, "ghost.mask", 1.3)
	task.delay(0.4, Audio.play, "moon.crack", 1.5, 0.6)
	task.delay(0.56, Audio.play, "moon.crack", 1.2)
	task.wait(0.5)
	local open, out = newHollow(actor) -- the first stars can be seen around the mask
	task.wait(0.22)

	-- It splits. For a blink everything stands still
	off()
	mask:split()
	actor:lose("Mask")
	actor.heart, actor.light.Color = STAR, STAR -- what is left of him doesn't shine in his red any more
	local function heart() return actor:worldFrame(actor.now.Head * OPENING).Position end
	Audio.play("moon.shatter")
	Audio.play("star.out")
	CameraRig.kick = 0.8
	actor.pace = 0.04
	task.wait(0.15)
	actor.pace = nil

	-- What was in there flies back to where it belongs
	actor:play("release", true)
	actor:dissolve(1.4) -- the crown on the floor
	mask:fly()
	open()
	scene:look("behind", at(3, 1.8, 14.6), at(0.2, tall * 0.8, 0), 60)
	scene:look("behind", at(4, 1.6, 18.6), at(-0.5, tall * 1.02, 0), 62, 1.25, Enum.EasingStyle.Sine)
	Audio.play("star.burst", 0.9)
	Audio.play("heaven")
	light:turn("free", 1.1)
	light:uncover()
	light:light(light.GOLD, 1.1, true)
	light:stream(heart, 1.3, { out = true, share = 1, each = 0.5, bend = 0.16 })
	for i, blade in BLADES do task.delay(0.08 + i * 0.06, function()
		actor.shed(blade)
		Audio.play("hit.metal", 1 + 0.06 * i, 0.4)
	end) end
	for i, blade in WINGS do task.delay(0.6 + i * 0.05, actor.shed, blade) end
	for i = 0, 5 do task.delay(0.2 + 0.18 * i, Audio.play, "star.point", 0.9 + 0.09 * i, 0.6) end
	Effects.shockwave(ground + up * 0.25, STAR, 40, 0.9)
	CameraRig.shake = math.max(CameraRig.shake, 0.6)
	task.delay(0.8, out, 0.28) -- before he bows his head
	task.wait(1.25)

	-- Nobody is in the robe. Only one small star was late
	scene:look("behind", at(2.2, 2.6, 15), at(0, 3.6, 0), 52, 0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
	task.wait(0.42)
	Effects.dustRing(ground, 5, 0.6, 10, SMOKE)
	Audio.play("ghost.cloth", 0.8)
	task.wait(0.12)
	local rest = actor:where("Chest")
	Strokes.toss("Star", "Light", STAR, 0.7, rest + up * 0.4, rest + v3(-1.6, 17, -4), 1.1, { facing = true, tail = STAR, bow = v3(1.4, 0, 0) })
	Audio.play("star.point", 1.5)
	Effects.burst(rest, "sparkle", STAR, 10, 0.6)
	task.wait(0.4)
	Strokes.crack(ground + up * 0.1, "Gem", STAR, 4.2 * actor.size, 0.8) -- the ground takes the robe back
	for i = 1, 8 do task.delay(0.05 * i, actor.spark, actor, ground + v3(math.cos(i * 2.4), 0, math.sin(i * 2.4)) * 1.5 * actor.size, 0.7 + 0.1 * (i % 4)) end
	task.wait(0.6)
	unit.hidden = true
	actor:vanish(scene.BELOW.Position)
	task.wait(0.15)
end

function Regent:enter()
	local scene, unit, light = self.scene, self.unit, self.sky
	local actor, ground, spot, tone, tall = unit.actor, unit.ground, unit.spot, unit.def.look.glow, unit.height
	local function at(x, y, z) return spot * v3(-x, y, -z) end -- x to the right of the picture, z towards the heroes

	-- The day is as always. Then the sky goes dark, the stars go out from the edges to the middle, and the lamps one after the other
	actor:greet(1.3)
	actor.fold()
	scene:pan("behind", { at(-10, 1.3, 24), at(-1.5, tall * 0.5, 0), 57 }, { at(-3, 1.2, 16.5), at(-0.6, tall * 0.62, 0), 57 }, 2.4, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
	task.wait(0.66)
	Audio.play("star.descend")
	Audio.duck(0.35, 0.5)
	light:turn("dark", 0.4)
	light:kindle(1, 0.2)
	task.wait(0.2)
	light:light(nil, 0.6)
	local last = light:nearest(at(-3, 22, 0))
	light:kindle(0, 0.75, last)
	for i = 0, 5 do task.delay(i * 0.11, Audio.play, "star.point", 1.2 - i * 0.1, 0.5) end

	-- He rises, his crown first, and closes his hand around the last one
	task.wait(0.44)
	Strokes.crack(ground, "Gem", tone, 8, 1.4)
	Effects.dustRing(ground, 8, 0.8, 12, SMOKE)
	CameraRig.shake = math.max(CameraRig.shake, 0.6)
	Audio.play("rumble")
	local function hand() return actor:where("RightHand") + up * 0.9 end
	task.wait(0.72)
	light:take(last, hand, 0.24)
	Audio.play("star.fall", 0.8)
	task.wait(0.2)
	local out = GuardianSky.carry(hand, STAR, 5)
	task.wait(0.22)
	out(0.07)
	Audio.play("ghost.close")
	Effects.burst(hand(), "sparkle", STAR, 14, 0.5)
	CameraRig.shake = math.max(CameraRig.shake, 0.5)
	task.wait(0.12)

	-- His face alone. The eyes light up, then the crown unfolds, one blade after the other, and the camera makes room for it
	actor:play("wake", true, true)
	FilmKit.settle()
	scene:look("behind", at(0.6, 10.7, 6.2), at(0.05, 11.9, 1.5), 33)
	scene:unlabel()
	task.wait(0.42)
	flare(actor, 1, 0.5)
	CameraRig.kick = 0.4
	task.wait(0.2)
	scene:look("behind", at(1.8, 6.6, 16.5), at(0, 12.4, 0), 40, 0.75, Enum.EasingStyle.Quart)
	for i, blade in BLADES do
		task.delay((i - 1) * 0.05, function()
			local part = actor.unfold(blade)
			Audio.play("hit.metal", 0.8 + 0.07 * i, 0.4)
			CameraRig.shake = math.max(CameraRig.shake, i == #BLADES and 0.6 or 0.3)
			task.wait(0.06)
			Effects.burst(part.Position + part.CFrame.UpVector * part.Size.Y * 0.4, "sparkle", tone, 3, 0.4)
		end)
	end
	task.wait(1.15)

	-- All of this is his: the lamps burn again, but in his colour
	actor:play("rule", false, true)
	FilmKit.settle()
	scene:pan("behind", { at(5.4, 1.8, 19), at(0, tall * 0.64, 0), 56 }, { at(4.4, 2.2, 21.5), at(0, tall * 0.6, 0), 56 }, 0.9, Enum.EasingStyle.Quint)
	task.wait(0.12)
	Audio.play("boom.deep", 0.8)
	light:turn("reign", 0.5)
	light:light(tone, 0.4, true)
	light:kindle(0.8, 1.6)
	Effects.shockwave(ground + up * 0.25, tone, 46, 0.8)
	Effects.dustRing(ground, 9, 0.9, 14, SMOKE)
	CameraRig.shake = math.max(CameraRig.shake, 0.8)
	task.wait(0.62)
end

return Regent
