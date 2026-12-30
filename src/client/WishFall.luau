--[[
How a wish begins, in one long take: a star falls out of the night and gets slower, water closes around it, and the drop falls
into the fountain. For a blink nothing moves. Then light breaks out of the water in the color of the best result, and the camera
draws back before it, turns over the rim and shoots down into it, to where the star waits at the bottom.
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
local rgb, v3, up = Color3.fromRGB, Vector3.new, Vector3.yAxis
local WHITE = UIKit.WHITE
local CENTER = Vector2.new(0.5, 0.5)
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local random = Random.new()

local STARLIGHT, DROP_GLOW, WATER = rgb(190, 225, 255), rgb(70, 140, 255), rgb(150, 205, 255)
-- What each result looks like: the color of its light, how strong that is, the water seen from above, and the water below, near the
-- light and far from it. edge: the darkness at the sides of the picture under water; gilt: how much of the light is on the bubbles
local LOOKS = {
	[5] = { light = rgb(255, 208, 104), strength = 1, water = rgb(255, 192, 72), near = rgb(112, 62, 222), far = rgb(20, 9, 64), edge = rgb(16, 4, 52), gilt = 0.75 }, -- gold in deep violet: water that is golden itself looks like tea
	[4] = { light = rgb(174, 114, 255), strength = 0.7, water = rgb(190, 120, 255), near = rgb(118, 62, 226), far = rgb(20, 8, 62), edge = rgb(18, 4, 56) },
	[3] = { light = rgb(98, 176, 255), strength = 0.4, water = rgb(90, 170, 255), near = rgb(28, 88, 212), far = rgb(6, 10, 60), edge = rgb(2, 6, 44) },
	[2] = { light = rgb(130, 196, 240), strength = 0.4, water = rgb(130, 190, 235), near = rgb(34, 92, 180), far = rgb(6, 12, 54), edge = rgb(2, 8, 42) },
}
local BESIDE = v3(0, 0, 11.6) -- where the drop lands: open water in front of the basin
local POT = v3(-43, 0, 18) -- something of the garden that would stand right behind the splash
-- Seconds: the star falls, water closes around it, the drop falls, and gets slow above the water; the crown of water stands
-- still after so long and for so long; one sees it with the light, then the whole fountain, then the way down and the water
local FLIES, CLOSES, FALLS, SLOW = 0.95, 0.35, 0.7, 0.5
local RISES, STILL, SHINES, WIDE, DIVES, BELOW = 0.27, 0.08, 0.62, 0.5, 0.32, 0.85
local SIZE = 0.62 -- of the drop: its radius in studs
WishFall.DEPTHS = v3(0, 3000, 9000) -- where the underwater set is built, far from everything
local DEPTHS = WishFall.DEPTHS

-- From 0 to 1, slow at both ends.
local function eased(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Leads the camera for some seconds. way(t) tells where it is, what it looks at and how wide it sees, for a share of the time.
local function lead(seconds, way)
	Effects.animate(seconds, function(t)
		local from, at, fov = way(t)
		CameraRig.look(from, at, fov, 0)
	end)
end

-- Hides what would stand in the way, or brings it back.
function WishFall.clear(hidden)
	for _, piece in workspace.Map.Garden:GetChildren() do
		if piece:IsA("BasePart") and ((piece.Position - POT) * v3(1, 0, 1)).Magnitude < 9 then piece.LocalTransparencyModifier = hidden and 1 or 0 end
	end
end

-- The star, with a tail across the whole picture that gets shorter as it slows down. In the end all of its light draws in to a
-- small core. at(time) tells where it is, and near(time) how close the camera has come to it, from 0 to 1.
local function comet(at, near)
	local start = at(0)
	local way = at(FLIES) - start
	local star = Effects.makePart(CFrame.new(start), Vector3.one, FLIES + CLOSES + 0.2)
	local halo = Effects.halo(star, 11, { { 1, STARLIGHT, 0.25 }, { 0.42, STARLIGHT:Lerp(WHITE, 0.6), 0 }, { 0.2, WHITE, 0 } }, 1)
	local tails = {}
	for i, layer in { { 5.5, STARLIGHT:Lerp(DROP_GLOW, 0.4), 0.45, 1 }, { 2, STARLIGHT, 0.2, 0.8 }, { 0.7, WHITE, 0, 0.55 } } do
		tails[i] = { beam = Effects.tail(star, Vector3.zero, -way.Unit, layer[1], layer[2], layer[3]), wide = layer[1], long = layer[4] }
	end
	local dust = Effects.emitter("glow", STARLIGHT, 0.7)
	dust.Rate, dust.Enabled, dust.Speed = 60, true, NumberRange.new(0.5, 3)
	dust.Parent = star
	Effects.animate(FLIES + CLOSES * 0.8, function(t)
		local time = t * (FLIES + CLOSES * 0.8)
		local flown, drawn = math.min(1, time / FLIES), eased((time - FLIES * 0.86) / (CLOSES + FLIES * 0.1))
		local close = 1 - 0.8 * near(time)
		star.Position = at(time)
		halo.Size = UDim2.fromScale(11 * close * (1 - 0.8 * drawn), 11 * close * (1 - 0.8 * drawn))
		if flown > 0.6 then dust.Enabled = false end
		for _, tail in tails do
			local reach = way.Unit * math.max(0.3, tail.long * 88 * (1 - flown) ^ 0.9)
			tail.beam.Attachment0.Position, tail.beam.Attachment1.Position = -reach, reach
			tail.beam.Width0 = tail.wide * close * (1 - drawn)
			tail.beam.Width1 = tail.beam.Width0
		end
	end)
	star:Destroy()
end

-- Clouds at night around the way of the star, seen from a place. Their fronts look there, not their flat ends below. Returns
-- what they are in: later pictures show the same sky from elsewhere.
local function nightClouds(parent, eye)
	local folder = new("Folder", { Name = "Clouds" }, parent)
	for i, info in { { 10.7, 21.7, -17.7, 4.5 }, { -9.3, 52, -28, 8 }, { 35, 62, -22, 10 }, { -3, 21, -34, 6 } } do
		local cloud = Effects.prop(folder, "Cloud", eye + v3(info[1], info[2], info[3]), info[4], 0, 1.6)
		cloud.CFrame = CFrame.lookAt(cloud.Position, eye)
		Ambience.sway(cloud, v3(3, 0, 0), 5 + i)
	end
	return folder
end

-- Rings of light that run up the column.
local function rings(ground, color)
	for i = 0, 3 do
		task.delay(i * 0.11, function()
			local ring, labels = Effects.picture(CFrame.new(ground) * CFrame.Angles(math.pi / 2, 0, 0), 7, Images.ring, color:Lerp(WHITE, 0.4), 2.4, 1)
			tween(ring, 0.85, { CFrame = ring.CFrame + up * 44, Size = v3(24, 24, 0.05) }, STYLE.Quad)
			for _, label in labels do tween(label, 0.85, { ImageTransparency = 1 }, STYLE.Quad, DIRECTION.In) end
		end)
	end
end

-- From the sky into the water. Returns the function that takes the light away that has come out of it.
local function fall(film, best)
	local look = LOOKS[best]
	local color, strength = look.light, look.strength
	local ground = Fountain.surface
	local surface = ground + BESIDE
	local top = surface + up * 26

	ScreenFx.mood({ TintColor = rgb(205, 205, 255), Brightness = -0.05, Contrast = 0.12, Saturation = 0.1 }, 0.3)
	World.dim(true, 0.3)
	World.setWater(3, 0.3)
	Fountain.hush(true)
	WishFall.clear(true)
	local splash = WaterFx.splash(film.sets, surface, color, 2.3, 0.3, WATER)
	local place, remove = WaterFx.drop(film.sets, DROP_GLOW)
	place(surface - up * 3, 0.05, 1)

	-- It crosses the sky from the upper right corner. The camera turns along with it, and rushes up to where it gets slower. One
	-- looks up at it there, so that the sky behind it stays as dark
	local clouds = nightClouds(film.sets, surface + v3(9, 3, 24))
	local eye, sight, start, below = surface + v3(9, 3, 24), surface + v3(17.5, 50.6, -11.2), top + v3(53.5, 26.6, 5.6), v3(4.6, -2.4, 1.6)
	local function flying(time) return start:Lerp(top, 1 - (1 - math.min(1, time / FLIES)) ^ 2.1) end
	local function near(time) return eased((time - 0.3) / (FLIES - 0.26)) end
	CameraRig.look(eye, sight, 60)
	Audio.play("wish.star")
	task.spawn(comet, flying, near)
	lead(FLIES, function(t)
		local time = t * FLIES
		local close = near(time)
		return eye:Lerp(top + below * 1.3, close), sight:Lerp(flying(time) + up * 0.3, eased(time / 0.62)), 60 - 18 * close
	end)

	-- Water closes around it, with its light still inside
	Audio.play("wish.turn")
	task.spawn(lead, CLOSES, function(t) return top + below * (1.3 - 0.3 * t), top + up * (0.3 + 0.1 * t), 42 - 2 * t end)
	WaterFx.close(film.sets, place, top, SIZE, DROP_GLOW, CLOSES)

	-- It falls, with the camera next to it. From here on the camera looks a little away from the fountain, whose basin would
	-- be a dark wall beside the drop
	local low = surface + up * 5
	local function at(time) return top:Lerp(low, math.clamp(time / FALLS, 0, 1) ^ 2) end
	CameraRig.look(low + v3(5, 0.8, -0.6), low + up * 0.7, 54, FALLS, STYLE.Quad, DIRECTION.In)
	Audio.play("wish.fall")
	Effects.animate(FALLS, function(t)
		local time = t * FALLS
		place(at(time), SIZE, 1 + 0.4 * t, function(delay) return time > delay + 0.12 and at(time - delay) end)
	end)

	-- A breath above the water everything slows down. For a 5-star, those who look closely see the light in the drop break
	-- into all colors
	clouds:Destroy()
	local high = surface + up * 2.3
	local now = high
	CameraRig.pan({ surface + v3(5.5, 1.35, -1.7), surface + v3(0, 1.7, 0.1), 42 }, { surface + v3(5.1, 1.15, -1.7), surface + v3(0, 1.2, 0.1), 39 }, SLOW, STYLE.Linear)
	Audio.duck(0.3, 0.4)
	Audio.play("wish.breath")
	if best == 5 then
		task.spawn(WaterFx.prism, film.sets, function() return now end, v3(0, 0.3, -1).Unit, Vector3.xAxis, SLOW - 0.05)
		Audio.play("wish.prism")
	end
	Effects.animate(SLOW, function(t)
		now = high:Lerp(surface + up * SIZE, t)
		place(now, SIZE, 1.25 - 0.2 * t, function(delay) return high:Lerp(surface + up * SIZE, t - delay * 1.5) end)
	end)

	-- It goes under, a crown of water jumps up, and for a blink the night gets darker and nothing moves
	Audio.play("wish.drop")
	WaterFx.sink(film.sets, surface, place, SIZE, STARLIGHT)
	remove()
	Audio.play("wish.splash")
	CameraRig.shake = 0.3
	CameraRig.pan({ surface + v3(5.8, 1.2, -1.9), surface + v3(0, 1.4, 0.1), 44 }, { surface + v3(6, 1.3, -1.9), surface + v3(0, 1.7, 0.1), 46 }, RISES + STILL, STYLE.Quad)
	task.spawn(splash, 1.2, false, { RISES, STILL + 0.04 }) -- a little longer: it takes on the color of the light only after that has come
	task.wait(RISES)
	ScreenFx.mood({ TintColor = rgb(150, 150, 215), Brightness = -0.16, Contrast = 0.2, Saturation = 0.1 }, 0.05)
	task.wait(STILL)

	-- Then there is light. Only the water, its drops and all edges take on its color: stone stays white and blue
	local remains = WaterFx.light(film.sets, surface, color, strength)
	Fountain.tint(look.water, 0.2)
	ScreenFx.flash(color:Lerp(WHITE, 0.55), 0.3, 0.5 * strength)
	ScreenFx.mood({ TintColor = WHITE:Lerp(color, 0.08 * strength), Brightness = -0.09, Contrast = 0.26, Saturation = 0.15 }, 0.1)
	WaterFx.sparks(surface + up * 1.2, color, math.ceil(40 * strength))
	Strokes.glint(surface + v3(1.2, 1.3, 0.3), color:Lerp(WHITE, 0.7), 9 * strength, 0.4)
	for i = 0, 1 do task.delay(i * 0.12, Effects.shockwave, surface + up * (0.22 + i * 0.05), color, 14 + i * 12, 0.7) end
	CameraRig.shake = 0.4 + 0.8 * strength
	CameraRig.look(surface + v3(7.4, 1.9, 2.8), surface + v3(0, 3.6, 0.2), 58, SHINES, STYLE.Quint)
	Audio.duck(1, 1.5)
	Audio.play("wish.rise")
	if best == 4 then Audio.play("wish.good") end
	if best == 5 then
		ScreenFx.speedLines(color, 0.35)
		Audio.play("wish.best")
	end
	task.wait(SHINES)

	-- The camera draws back until the whole fountain is in the picture
	Fountain.hush(false)
	Fountain.excite(best - 2)
	WishFall.clear(false)
	rings(surface + up, color)
	for i = 1, 8 do
		local angle = i * math.pi / 4
		Effects.burst(ground + v3(math.cos(angle) * 11, 1, math.sin(angle) * 11), "glow", color, 7, 1.3)
	end
	CameraRig.look(ground + v3(15, 9, 35), ground + v3(0, 9, 6), 58, WIDE, STYLE.Quart)
	task.wait(WIDE)
	return remains
end

---- Under water

-- A net of light on a wall that slides along with it. size: of one mesh of it, in pixels of the wall.
local function net(fill, size, color, clear, way)
	local meshes = image(fill, { Image = Images.caustics, ImageColor3 = color, ImageTransparency = clear, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(size, size), AnchorPoint = CENTER, Position = UDim2.fromScale(0.5 - way.X / 2, 0.5 - way.Y / 2), Size = UDim2.fromScale(1.3, 1.3) })
	tween(meshes, 1.6, { Position = UDim2.fromScale(0.5 + way.X / 2, 0.5 + way.Y / 2) }, STYLE.Linear)
end

-- Rays that stream out of the light, none of them like another.
local function rays(fill, color)
	for i = 1, 11 do
		local turn, long = math.rad(i * 33 + random:NextNumber(-12, 12)), random:NextNumber(90, 210)
		local ray = image(fill, { Image = Images.streak, ImageColor3 = color, ImageTransparency = random:NextNumber(0.2, 0.5), ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.new(0.5, math.cos(turn) * long / 2, 0.5, math.sin(turn) * long / 2), Size = UDim2.fromOffset(long, random:NextNumber(8, 24)), Rotation = math.deg(turn) + 180 })
		Ambience.breathe(ray, random:NextNumber(0.4, 0.8), { ImageTransparency = 0.85 })
	end
end

-- Water that covers the first moment below, and bubbles that rush outwards from the middle of the screen, as if the camera had just
-- broken through the surface. All of it is made before it is needed, almost clear: pictures and walls that are new are missing for a
-- moment. Returns the function that starts it.
local function breakThrough(root, look)
	local cover = UIKit.frame(root, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = look.near:Lerp(look.far, 0.45), BackgroundTransparency = 1, ZIndex = 1 })
	local star = image(cover, { Image = Images.sparkle, ImageColor3 = look.light, ImageTransparency = 0.99, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(420, 420) })
	local bubbles = {}
	for i = 1, 44 do
		local angle, size = i * 2.4, random:NextNumber(40, 190)
		local near = random:NextNumber(60, 520)
		local way = Vector2.new(math.cos(angle), math.sin(angle) * 0.7)
		bubbles[i] = {
			way = way, size = size, seconds = random:NextNumber(0.3, 0.7),
			label = image(root, { Image = Images.bubble, ImageColor3 = WHITE:Lerp(look.light, look.gilt or 0), ImageTransparency = 0.99, AnchorPoint = CENTER, Position = UDim2.new(0.5, way.X * near, 0.5, way.Y * near), Size = UDim2.fromOffset(size * 0.6, size * 0.6), ZIndex = 2 }),
		}
	end
	return function()
		cover.BackgroundTransparency, star.ImageTransparency = 0, 0.1
		tween(cover, 0.24, { BackgroundTransparency = 1 }, STYLE.Quad, DIRECTION.In)
		tween(star, 0.24, { ImageTransparency = 1 }, STYLE.Quad, DIRECTION.In)
		task.delay(0.25, cover.Destroy, cover)
		for _, bubble in bubbles do
			local label, far = bubble.label, bubble.way * random:NextNumber(760, 1050)
			label.ImageTransparency = 0.08
			tween(label, bubble.seconds, { Position = UDim2.new(0.5, far.X, 0.5, far.Y * 1.3), Size = UDim2.fromOffset(bubble.size * 1.5, bubble.size * 1.5) }, STYLE.Quad, DIRECTION.In)
			task.delay(bubble.seconds, label.Destroy, label)
		end
	end
end

-- Darkness that comes in from all four sides of the picture, for as long as a part is there.
local function darkEdges(root, color, part)
	local shade = UIKit.frame(root, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0 })
	for i, info in { { 0, 0, 0.46, 1 }, { 1, 0, 0.46, 1 }, { 0, 0, 1, 0.5 }, { 0, 1, 1, 0.56 } } do
		local side = UIKit.frame(shade, { AnchorPoint = Vector2.new(info[1], info[2]), Position = UDim2.fromScale(info[1], info[2]), Size = UDim2.fromScale(info[3], info[4]), BackgroundColor3 = color })
		new("UIGradient", { Rotation = ({ 0, 180, 90, 270 })[i], Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(0.5, 0.62), NumberSequenceKeypoint.new(1, 1) }) }, side)
	end
	part.Destroying:Once(function() shade:Destroy() end)
end

-- Builds the depths with the light at their bottom, in the color that the water has taken. Returns where the light is.
local function depths(sets, best)
	local look = LOOKS[best]
	local color, pale = look.light, look.light:Lerp(WHITE, 0.45)
	local core = DEPTHS + v3(0, 0, -62)
	local wall, water = Effects.wall(CFrame.lookAt(core + v3(0, 0, -100), core), 700, 420, look.near:Lerp(look.far, 0.12), look.far, true)
	wall.Parent = sets
	local thin = look.light:Lerp(WHITE, 0.62)
	local mesh = look.near:Lerp(WHITE, 0.62)
	net(water, 105, mesh, 0.7, Vector2.new(0.05, 0.03))
	image(water, { Image = Images.glow, ImageColor3 = look.near, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(620, 480) })
	image(water, { Image = Images.glow, ImageColor3 = color, ImageTransparency = 0.1, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(250, 250) })
	rays(water, pale)
	-- The other net is closer to us, and slides the other way
	local veil, sheet = Effects.wall(CFrame.lookAt(core + v3(0, 0, -34), core), 330, 200, WHITE, WHITE)
	sheet.BackgroundTransparency = 1
	veil.Parent = sets
	net(sheet, 150, mesh, 0.86, Vector2.new(-0.09, 0.02))
	for i, info in { { -16, -46, 13 }, { 6, 12, 17 }, { 24, 52, 12 } } do -- three shafts of light from the surface, that spread on their way
		local holder = Effects.makePart(CFrame.new(DEPTHS + v3(info[1], 0, -90)), Vector3.one)
		holder.Parent = sets
		local above, below = new("Attachment", { Position = v3(0, 70, 0) }, holder), new("Attachment", { Position = v3(info[2], -70, 0) }, holder)
		local ray = new("Beam", { Attachment0 = above, Attachment1 = below, FaceCamera = true, Texture = Images.glow, TextureMode = Enum.TextureMode.Stretch, TextureLength = 0.06, TextureSpeed = 0, LightEmission = 0.5, LightInfluence = 0, Width0 = info[3] * 0.6, Width1 = info[3] * 2, Color = ColorSequence.new(thin), Transparency = NumberSequence.new(0.3, 1) }, holder)
		ray:SetTextureOffset(0.47) -- only the middle of the glow: so they come from the very top
		Ambience.breathe(ray, 0.7 + i * 0.2, { Width1 = info[3] * 2.5 })
	end
	-- Bubbles: small ones near, others further away and far off, and behind all of them large ones out of focus
	for _, info in { { -8, 40, 44, 0.3, 0.8, 0.1 }, { -40, 80, 60, 0.4, 1.3, 0.1 }, { -84, 150, 90, 0.25, 0.8, 0.35 }, { -110, 190, 26, 9, 17, 0.72, Images.glow } } do
		local floor = Effects.makePart(CFrame.new(DEPTHS + v3(0, -info[2] * 0.3, info[1])), v3(info[2], 1, 16))
		floor.Parent = sets
		local bubbles = new("ParticleEmitter", {
			Texture = info[7] or Images.bubble, Color = ColorSequence.new(WHITE:Lerp(color, look.gilt or 0.25)), LightEmission = 0.3, LightInfluence = 0, EmissionDirection = Enum.NormalId.Top,
			Rate = info[3], Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(info[2] * 0.2, info[2] * 0.5), Size = NumberSequence.new(info[4], info[5]), Transparency = NumberSequence.new(info[6], 0.8),
		}, floor)
		bubbles:Emit(info[3])
	end

	-- The star, turned to glass
	local heart = Effects.makePart(CFrame.new(core), Vector3.one)
	heart.Parent = sets
	Effects.halo(heart, 40, { { 1, color, 0.25 }, { 0.5, color:Lerp(WHITE, 0.45), 0.1 } }, -4)
	local star, starPart = Strokes.new("Star", "Gem", color:Lerp(WHITE, 0.7), 3)
	starPart.Parent.Parent = sets
	for _, info in { { v3(16, 20, 22), WHITE, 3 }, { v3(-20, -10, 18), color, 2.4 } } do -- without light of their own its sides would be flat
		local lamp = Effects.makePart(CFrame.new(core + info[1]), Vector3.one)
		lamp.Parent = sets
		new("PointLight", { Color = info[2], Brightness = info[3], Range = 60 }, lamp)
	end
	Effects.picture(CFrame.new(core + v3(0, 0, 3)), 21, Images.sparkle, pale, 2.4).Parent = sets
	task.spawn(Effects.animate, 2.4, function(t)
		local time = t * 2.4
		star(CFrame.new(core) * CFrame.Angles(0.1 * math.sin(time * 2), 0.8 * math.sin(time * 1.9 - 1), 0), 9.5 + 0.4 * math.sin(time * 5), 0, 1.5)
	end)
	return core
end

local function dive(film, best, remains)
	local ground, look = Fountain.surface, LOOKS[best]
	local surface = ground + BESIDE
	Audio.play("wish.sink")
	local core = depths(film.sets, best)
	local held = Effects.makePart(CFrame.new(core), Vector3.one) -- it goes together with the depths
	held.Parent = film.sets
	local through = breakThrough(film.root, look)

	-- Over the rim and straight down into the light
	local from, over, down = ground + v3(15, 9, 35), surface + v3(5, 21, 12), surface + v3(0.5, 2.2, 1.1)
	ScreenFx.speedLines(look.light:Lerp(WHITE, 0.5), DIVES)
	lead(DIVES, function(t)
		local way = t * t * (1.6 - 0.6 * t)
		return from:Lerp(over, way):Lerp(over:Lerp(down, way), way), (ground + v3(0, 9, 6)):Lerp(surface - v3(0, 1.5, 0.4), math.min(1, way * 1.9)), 58 + 24 * way
	end)
	remains()
	ScreenFx.mood(nil, 0)
	World.dim(false, 0)
	World.dusk(true, 0) -- for the heroes who will answer: by day they would be white in front of their dark skies
	World.clear(true) -- and the haze of the town would lie over all of that like milk

	-- The star at the bottom gets larger all the time
	CameraRig.look(core + v3(0, 13, 92), core + v3(0, 5, 0), 74)
	darkEdges(film.root, look.edge, held)
	through()
	Audio.play("wish.dive")
	task.delay(BELOW - 0.3, function()
		ScreenFx.speedLines(look.light:Lerp(WHITE, 0.4), 0.25)
		Audio.play("wish.near")
	end)
	lead(BELOW, function(t)
		local left = 1 - t
		return core + v3(0, 13 * left ^ 1.6, 92 * 0.15 ^ t), core + v3(0, 5 * left ^ 1.6, 0), 74 - 12 * t
	end)
end

-- film: see WishReveal.
function WishFall.play(film, best)
	CameraRig.key = 0 -- the page of the wishes has a lamp of its own
	dive(film, best, fall(film, best))
end

return WishFall
