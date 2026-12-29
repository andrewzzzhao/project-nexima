--[[
How a wish begins: a star falls out of the night, water closes around it, and the drop falls into the fountain. Its water takes
the color of the best result, and the camera dives after the drop to the light at the bottom.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Images = require(Data.Images)
local Wishes = require(Data.Wishes)
local Ambience = require(script.Parent.Ambience)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local Effects = require(script.Parent.Effects)
local Fountain = require(script.Parent.Fountain)
local ScreenFx = require(script.Parent.ScreenFx)
local Strokes = require(script.Parent.Strokes)
local UIKit = require(script.Parent.UIKit)
local WaterFx = require(script.Parent.WaterFx)
local World = require(script.Parent.World)

local WishFall = {}

local new, image, tween = UIKit.new, UIKit.image, UIKit.tween
local v3, up = Vector3.new, Vector3.yAxis
local WHITE, INK = UIKit.WHITE, UIKit.INK
local CENTER = Vector2.new(0.5, 0.5)
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local random = Random.new()

local STARLIGHT, DROP_GLOW, POOL = Color3.fromRGB(190, 225, 255), Color3.fromRGB(70, 140, 255), Color3.fromRGB(58, 124, 240)
local BESIDE = v3(0, 0, 11) -- where the drop lands: open water in front of the basin
local POT = v3(-43, 0, 18) -- something of the garden that would stand right behind the splash
WishFall.DEPTHS = v3(0, 3000, 9000) -- where the underwater set is built, far from everything
local DEPTHS = WishFall.DEPTHS

-- Light effects drift towards white, so they use a deeper version of a color.
local function deepen(color)
	local hue, saturation, value = color:ToHSV()
	return Color3.fromHSV(hue, math.min(1, saturation * 1.4), value * 0.95)
end

-- Hides what would stand in the way, or brings it back.
function WishFall.clear(hidden)
	for _, piece in workspace.Map.Garden:GetChildren() do
		if piece:IsA("BasePart") and ((piece.Position - POT) * v3(1, 0, 1)).Magnitude < 9 then piece.LocalTransparencyModifier = hidden and 1 or 0 end
	end
end

-- The star: fast at first, with a tail across the whole picture, that gets shorter as it slows down.
local function comet(from, to, seconds)
	local way = to - from
	local star = Effects.makePart(CFrame.new(from), Vector3.one, seconds + 1)
	Effects.halo(star, 11, { { 1, STARLIGHT, 0.25 }, { 0.42, STARLIGHT:Lerp(WHITE, 0.6), 0 }, { 0.2, WHITE, 0 } }, 2)
	local tails = {}
	for i, layer in { { 5.5, STARLIGHT:Lerp(DROP_GLOW, 0.4), 0.45, 1 }, { 2, STARLIGHT, 0.2, 0.8 }, { 0.7, WHITE, 0, 0.55 } } do
		tails[i] = { beam = Effects.tail(star, Vector3.zero, -way.Unit, layer[1], layer[2], layer[3]), long = layer[4] }
	end
	local dust = Effects.emitter("glow", STARLIGHT, 0.7)
	dust.Rate, dust.Enabled, dust.Speed = 60, true, NumberRange.new(0.5, 3)
	dust.Parent = star
	Effects.animate(seconds, function(t)
		star.Position = from:Lerp(to, 1 - (1 - t) ^ 1.9)
		for _, tail in tails do
			local reach = way.Unit * math.max(0.6, tail.long * 88 * (1 - t) ^ 0.9)
			tail.beam.Attachment0.Position, tail.beam.Attachment1.Position = -reach, reach
		end
	end)
	star:Destroy()
end

-- Clouds at night that the star flies past, seen from a place.
local function nightClouds(parent, eye)
	for i, info in { { 33, 54, -58, 14 }, { 6, 54, -46, 9 }, { -13, 32, -46, 11 }, { -21, 38, -28, 6 } } do
		Ambience.sway(Effects.prop(parent, "Cloud", eye + v3(info[1], info[2], info[3]), info[4], i * 80, 1.8), v3(4, 0, 0), 5 + i)
	end
end

-- Rings of light that run up the column over the fountain.
local function rings(ground, color)
	for i = 0, 3 do
		task.delay(i * 0.16, function()
			local ring, labels = Effects.picture(CFrame.new(ground) * CFrame.Angles(math.pi / 2, 0, 0), 12, Images.ring, color:Lerp(WHITE, 0.3), 2.2, 1.4)
			tween(ring, 1.2, { CFrame = ring.CFrame + up * 46, Size = v3(26, 26, 0.05) }, STYLE.Quad)
			for _, label in labels do tween(label, 1.2, { ImageTransparency = 1 }, STYLE.Quad, DIRECTION.In) end
		end)
	end
end

local function fall(film, best)
	local color = deepen(Wishes.colors[best])
	local ground = Fountain.surface
	local surface = ground + BESIDE
	local top = surface + up * 26

	ScreenFx.mood({ TintColor = Color3.fromRGB(205, 205, 255), Brightness = -0.05, Contrast = 0.12, Saturation = 0.1 }, 0.3)
	World.dim(true, 0.3)
	World.setWater(3, 0.3)
	Fountain.hush(true)
	WishFall.clear(true)
	local splash = WaterFx.splash(film.sets, surface, color, 2.3, 0.45)
	local place, remove = WaterFx.drop(film.sets, DROP_GLOW)
	place(surface - up * 3, 0.05, 1)

	nightClouds(film.sets, surface + v3(9, 3, 24))
	CameraRig.pan({ surface + v3(9, 3, 24), surface + v3(24, 66, -40), 60 }, { surface + v3(9.5, 5, 21), top + v3(-0.6, 1.4, 0), 44 }, 1, STYLE.Quad, DIRECTION.InOut)
	Audio.play("wish.star")
	comet(surface + v3(100, 170, -60), top, 1)

	-- Water closes around it, with its light still inside
	local size = 0.62
	local side = v3(5, 0.8, 1.6)
	CameraRig.pan({ top + side * 1.15, top + up * 0.1, 42 }, { top + side, top + up * 0.4, 40 }, 0.46, STYLE.Quad)
	Audio.play("wish.turn")
	WaterFx.close(film.sets, place, top, size, DROP_GLOW, 0.46)

	-- It falls, with the camera next to it
	local low = surface + up * 5
	local function at(time) return top:Lerp(low, math.clamp(time / 0.85, 0, 1) ^ 2) end
	CameraRig.pan({ top + side, top + up * 0.4, 40 }, { low + side, low + up * 0.7, 54 }, 0.85, STYLE.Quad, DIRECTION.In)
	Audio.play("wish.fall")
	Effects.animate(0.85, function(t)
		local time = t * 0.85
		place(at(time), size, 1 + 0.4 * t, function(delay) return time > delay + 0.15 and at(time - delay) end)
	end)

	-- A breath above the water everything slows down. For a 5-star, those who look closely see the light in the drop break
	-- into all colors
	local near = surface + up * 2.3
	local now = near
	CameraRig.pan({ surface + v3(5.6, 1.3, -0.4), surface + up * 1.7, 44 }, { surface + v3(5.1, 1.1, -0.5), surface + up * 1.2, 40 }, 0.6, STYLE.Linear)
	Audio.duck(0.3, 0.4)
	Audio.play("wish.breath")
	if best == 5 then
		task.spawn(WaterFx.prism, film.sets, function() return now end, v3(0, 0.3, -1).Unit, Vector3.xAxis, 0.55)
		Audio.play("wish.prism")
	end
	Effects.animate(0.6, function(t)
		now = near:Lerp(surface + up * size, t)
		place(now, size, 1.25 - 0.2 * t, function(delay) return near:Lerp(surface + up * size, t - delay * 1.5) end)
	end)

	-- It lands: it sinks in, a crown of water jumps up, and its color runs through the fountain
	Audio.play("wish.drop")
	WaterFx.sink(film.sets, surface, place, size, POOL, STARLIGHT)
	remove()
	Audio.play("wish.splash")
	CameraRig.shake = 0.35
	task.spawn(splash, 1.25)
	WaterFx.spread(film.sets, surface + up * 0.13, color:Lerp(Color3.new(), 0.45), 4.4, 0.45)
	Effects.light(surface + up * 1.4, color, 4, 24, 1.1)
	Effects.burst(surface + up, "sparkle", color, 10, 0.4)
	for i = 0, 2 do task.delay(i * 0.13, Effects.shockwave, surface + up * (0.22 + i * 0.05), color, 9 + i * 8, 0.8) end
	CameraRig.pan({ surface + v3(5.4, 1.5, -0.6), surface + up * 1.5, 46 }, { surface + v3(5.8, 3.8, -2.2), surface + up * 1.1, 50 }, 0.95, STYLE.Quad)
	task.wait(0.15)
	World.setWater(best, 0.45, true)
	task.wait(0.72)

	Fountain.hush(false)
	Fountain.excite(best - 2)
	WishFall.clear(false)
	CameraRig.pan({ surface + v3(7, 5, 12), ground + v3(-1, 4, 0), 56 }, { ground + v3(17, 11, 34), ground + v3(0, 10, 0), 56 }, 1.4, STYLE.Quint)
	Effects.pillar(ground, color, 10, 90, 2.4, 0.8) -- thin enough to leave the rings in sight
	rings(ground + up * 2, color)
	for i = 1, 8 do
		local angle = i * math.pi / 4
		Effects.burst(ground + v3(math.cos(angle) * 11, 1, math.sin(angle) * 11), "glow", color, 7, 1.3)
	end
	Audio.duck(1, 1.5)
	Audio.play("wish.rise")
	if best == 4 then Audio.play("wish.good") end
	if best == 5 then
		CameraRig.shake = 1.2
		ScreenFx.speedLines(color, 0.4)
		Audio.play("wish.best")
	end
	task.wait(1.15)
end

---- Under water

-- Two nets of light on the wall, that slide over each other.
local function caustics(fill, color)
	for _, info in { { 300, 0.68, 0.14 }, { 430, 0.76, -0.1 } } do
		local net = image(fill, { Image = Images.caustics, ImageColor3 = color, ImageTransparency = info[2], ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(info[1], info[1]), AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.6, 1.6) })
		tween(net, 3, { Position = UDim2.fromScale(0.5 + info[3], 0.5 - info[3] * 0.7) }, STYLE.Linear)
	end
end

-- Bubbles rush outwards from the middle of the screen, as if the camera had just broken through the surface.
local function breakThrough(root)
	for i = 1, 40 do
		local angle, size, seconds = i * 2.4, random:NextNumber(40, 190), random:NextNumber(0.3, 0.7)
		local near, far = random:NextNumber(30, 260), random:NextNumber(620, 980)
		local way = Vector2.new(math.cos(angle), math.sin(angle))
		local bubble = image(root, { Image = Images.bubble, ImageTransparency = 0.08, AnchorPoint = CENTER, Position = UDim2.new(0.5, way.X * near, 0.5, way.Y * near), Size = UDim2.fromOffset(size * 0.5, size * 0.5) })
		tween(bubble, seconds, { Position = UDim2.new(0.5, way.X * far, 0.5, way.Y * far), Size = UDim2.fromOffset(size * 1.5, size * 1.5) }, STYLE.Quad, DIRECTION.In)
		task.delay(seconds, bubble.Destroy, bubble)
	end
end

-- Builds the depths with the light at their bottom. Returns where that is.
local function depths(sets, best)
	local color = Wishes.colors[best]
	local core = DEPTHS + v3(0, 0, -62)
	local wall, water = Effects.wall(CFrame.lookAt(core + v3(0, 0, -110), core), 760, 460, Color3.fromRGB(28, 84, 206), Color3.fromRGB(6, 8, 44), true)
	wall.Parent = sets
	image(water, { Image = Images.glow, ImageColor3 = color, ImageTransparency = 0.3, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(640, 640) })
	caustics(water, color:Lerp(WHITE, 0.45))
	for i = 1, 6 do -- light from the surface
		local shaft = Effects.makePart(CFrame.new(DEPTHS + v3((i - 3.5) * 19, 0, -44 - (i % 3) * 22)), Vector3.one)
		shaft.Parent = sets
		local above, below = new("Attachment", { Position = v3(14, 60, 0) }, shaft), new("Attachment", { Position = v3(-14, -60, 0) }, shaft)
		new("Beam", { Attachment0 = above, Attachment1 = below, FaceCamera = true, Texture = Images.streak, LightEmission = 0.4, LightInfluence = 0, Width0 = 5, Width1 = 14, Color = ColorSequence.new(color:Lerp(WHITE, 0.5)), Transparency = NumberSequence.new(0.78, 1) }, shaft)
	end
	local floor = Effects.makePart(CFrame.new(DEPTHS + v3(0, -26, -30)), v3(90, 1, 90))
	floor.Parent = sets
	local bubbles = new("ParticleEmitter", {
		Texture = Images.bubble, Color = ColorSequence.new(WHITE), LightEmission = 0.1, LightInfluence = 0, EmissionDirection = Enum.NormalId.Top,
		Rate = 70, Lifetime = NumberRange.new(1.6, 2.6), Speed = NumberRange.new(16, 34), Size = NumberSequence.new(0.5, 1.9), Transparency = NumberSequence.new(0.1, 0.7),
	}, floor)
	bubbles:Emit(60)

	-- A star of glass that the water has carried down, with rings around it
	local heart = Effects.makePart(CFrame.new(core), Vector3.one)
	heart.Parent = sets
	Effects.halo(heart, 34, { { 1, color, 0.35 }, { 0.5, color:Lerp(WHITE, 0.35), 0.2 } }, -4)
	local star, starPart = Strokes.new("Star", "Gem", color, 3)
	starPart.Parent.Parent = sets
	local orbits = {}
	for i, tilt in { { 0.5, 0.35, 11, 1.3 }, { -0.42, -0.5, 15.5, -0.9 }, { 1.05, 0.2, 20, 0.6 } } do
		local draw, part = Strokes.new("Orbit", "Orbit", color:Lerp(WHITE, 0.2), 3)
		part.Parent.Parent = sets
		orbits[i] = { draw = draw, tilt = tilt }
	end
	task.spawn(Effects.animate, 2.9, function(t)
		local time = t * 2.9
		star(CFrame.new(core) * CFrame.Angles(0.1 * math.sin(time * 2), time * 1.6, 0), 5.4 + 0.25 * math.sin(time * 5), 0, 1.5)
		for _, orbit in orbits do
			local tilt = orbit.tilt
			orbit.draw(CFrame.new(core) * CFrame.Angles(tilt[1], 0, tilt[2]) * CFrame.Angles(0, time * tilt[4] * 2, 0), tilt[3], 0.15, 1)
		end
	end)
	return core
end

local function dive(film, best)
	local surface = Fountain.surface + BESIDE
	Audio.play("wish.sink")
	local core = depths(film.sets, best)
	CameraRig.pan({ surface + v3(1.5, 18, 4), surface, 60 }, { surface + v3(0.2, 0.9, 0.5), surface, 80 }, 0.46, STYLE.Quad, DIRECTION.In)
	task.wait(0.46)
	ScreenFx.mood(nil, 0)
	World.dim(false, 0)
	CameraRig.pan({ DEPTHS + v3(0, 17, 40), core + v3(0, 6, 0), 72 }, { core + v3(0, 0, 17), core, 60 }, 1.5, STYLE.Quad, DIRECTION.In)
	breakThrough(film.root)
	Audio.play("wish.dive")
	task.wait(1.05)
	ScreenFx.speedLines(Wishes.colors[best]:Lerp(WHITE, 0.4), 0.3)
	Audio.play("wish.near")
	task.wait(0.35)
end

-- film: see WishReveal.
function WishFall.play(film, best)
	fall(film, best)
	dive(film, best)
end

return WishFall
