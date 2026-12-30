-- Drawn effects for battles, ultimates and wishes. They exist only on this player's screen and remove themselves.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Elements = require(Shared.Data.Elements)
local Images = require(Shared.Data.Images)
local CameraRig = require(script.Parent.CameraRig)
local Doubles = require(script.Parent.Doubles)
local Surfaces = require(script.Parent.Surfaces)
local Props = Shared.Models.Props

local Effects = { pace = 1 } -- pace: how fast time passes for what Effects.animate moves

local WHITE, DARK = Color3.new(1, 1, 1), Color3.fromRGB(34, 12, 52)
local DUST = Color3.fromRGB(214, 204, 240) -- of the battlefield
local HOT = Color3.fromRGB(255, 244, 205)
local FLAT = CFrame.Angles(math.pi / 2, 0, 0) -- lays a picture on the ground
local random = Random.new()

-- A color on its way to white heat: reds and golds get yellow first.
local function hotter(color, share) return color:Lerp(color.G > color.B and HOT or WHITE, share) end

function Effects.tween(instance, seconds, goal, style, direction, wait)
	local tween = TweenService:Create(instance, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out, 0, false, wait or 0), goal)
	tween:Play()
	return tween
end
local tween = Effects.tween

-- Calls step(t) every frame while t goes from 0 to 1, together with the camera, so that nothing trembles. Waits for the end.
function Effects.animate(seconds, step)
	local passed, last = 0, os.clock()
	repeat
		local t = math.min(1, passed / seconds)
		step(t)
		RunService.PreRender:Wait()
		local now = os.clock()
		passed += (now - last) * Effects.pace
		last = now
	until t >= 1
end

-- Shows or hides a character with everything on it that shines. Given some seconds, it fades.
function Effects.show(model, visible, seconds)
	local hidden = visible and 0 or 1
	for _, thing in model:GetDescendants() do
		if thing:IsA("BasePart") then
			if seconds then tween(thing, seconds, { LocalTransparencyModifier = hidden }) else thing.LocalTransparencyModifier = hidden end
		elseif thing:IsA("Highlight") or thing:IsA("Beam") or thing:IsA("Light") or thing:IsA("ParticleEmitter") or thing:IsA("SurfaceGui") then
			thing.Enabled = visible
		end
	end
end

local folder
local function makePart(cframe, size, life)
	if not folder or not folder.Parent then
		folder = Instance.new("Folder")
		folder.Name = "Effects"
		folder.Parent = workspace
	end
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Size, part.CFrame = size, cframe
	part.Parent = folder
	if life then Debris:AddItem(part, life) end
	return part
end
Effects.makePart = makePart

-- Removes something after some seconds, as they pass for Effects.animate.
function Effects.expire(thing, seconds)
	task.spawn(Effects.animate, seconds, function(t)
		if t >= 1 then thing:Destroy() end
	end)
end

-- Removes something with the next cut of the camera, for scenery that was only made for this view.
function Effects.untilCut(thing)
	CameraRig.atCut(function() thing:Destroy() end)
end

-- Roblox loads the picture on something sharply only once it is drawn large: what appears close to the camera for the first time
-- is a blur for half a second. This holds a copy of it before the camera for some seconds before that, so clear that nobody sees it.
Effects.UNSEEN = 0.985 -- how see-through that is
local HELD_OUT = CFrame.new(0, 0, -7)
function Effects.foreshow(source, seconds)
	local copy, camera = source:Clone(), workspace.CurrentCamera
	for _, child in copy:GetChildren() do
		if not child:IsA("SurfaceAppearance") then child:Destroy() end
	end
	copy.Anchored, copy.CanCollide, copy.CanTouch, copy.CanQuery, copy.CastShadow = true, false, false, false, false
	copy.Size *= 4 / math.max(copy.Size.X, copy.Size.Y, copy.Size.Z)
	copy.CFrame, copy.Transparency = camera.CFrame * HELD_OUT, Effects.UNSEEN
	copy.Parent = makePart(copy.CFrame, Vector3.one * 0.1, seconds)
	task.spawn(Effects.animate, seconds, function() copy.CFrame = camera.CFrame * HELD_OUT end)
end

-- How far around itself something bright hides whoever is behind it, in studs, and how long. Outlines are drawn over everything
-- that is see-through, so they have to go for so long. Effects.covered(position, reach, seconds) is set by whoever shows figures.
local COVERS = { star = { 3.4, 0.2 }, flash = { 3.6, 0.2 }, flame = { 1.8, 0.4 }, impact = { 4.4, 0.16 } }
local SMALL = 0.8 -- flames that are smaller than this hide nobody
local BRIEF = { star = true, flash = true, impact = true }

-- For some seconds time passes slower for all light and all sparks that are there now. The flash of a blow is over as fast as
-- ever, or it would hide what it has done.
function Effects.slow(rate, seconds)
	local slowed = {}
	for _, item in folder and folder:GetDescendants() or {} do
		if item:IsA("ParticleEmitter") and not BRIEF[item.Name] then table.insert(slowed, item) end
	end
	local function set(pace)
		Effects.pace = pace
		for _, emitter in slowed do emitter.TimeScale = pace end
	end
	set(rate)
	task.delay(seconds, set, 1)
end

---- Scenery

-- What Neon shows for greys from 34 on, in steps of 6: much more than they are for light ones, nearly nothing for dark ones
local SHOWN = { 0, 2, 7, 14, 24, 36, 51, 69, 88, 109, 130, 150, 169, 187, 202, 215, 227, 235, 244, 255 }
local STRONGER = 1.22 -- how much the picture's saturation adds to all colors

local function dimmer(seen)
	seen = math.clamp(seen, 0, 1) * 255
	local i = 2
	while i < #SHOWN and seen > SHOWN[i] do i += 1 end
	return (28 + 6 * (i - 1 + (seen - SHOWN[i - 1]) / (SHOWN[i] - SHOWN[i - 1]))) / 255
end

-- The color that something of Neon needs to be seen in the given one, without a glow around it.
function Effects.neon(color)
	local grey = 0.2126 * color.R + 0.7152 * color.G + 0.0722 * color.B
	local function back(share) return dimmer(grey + (share - grey) / STRONGER) end
	return Color3.new(back(color.R), back(color.G), back(color.B))
end

-- Puts one of the props into a place, or a copy of a piece of the map, standing on a position. height is in studs, and
-- stretch makes it wider.
function Effects.prop(parent, piece, position, height, turn, stretch)
	local prop = (typeof(piece) == "Instance" and piece or Props[piece]):Clone()
	local scale = height / prop.Size.Y
	prop.Size *= stretch and Vector3.new(scale * stretch, scale, scale * stretch) or scale
	prop.PivotOffset = CFrame.new(0, -prop.Size.Y / 2, 0)
	prop.Anchored, prop.CanCollide, prop.CanTouch, prop.CanQuery = true, false, false, false
	prop:PivotTo(CFrame.new(position) * CFrame.Angles(0, math.rad(turn or 0), 0))
	prop.Parent = parent
	return prop
end

-- A wall of colour behind a set, seen from the side it faces. Returns it and the frame that pictures can go on. Pictures on a
-- wall always let a little through of what is behind it, and for one frame after a cut they aren't there at all. With solid,
-- nothing can be seen but the wall itself, which then has nearly the same colours.
function Effects.wall(cframe, width, height, top, bottom, solid)
	local part = makePart(cframe, Vector3.new(width, height, 1))
	if solid then part.Transparency, part.Material, part.Color = 0, Enum.Material.Neon, Effects.neon(top:Lerp(bottom, 0.4)) end
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.LightInfluence, gui.Brightness = Enum.NormalId.Front, 0, 1
	gui.SizingMode, gui.CanvasSize = Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(1024, 1024 * height / width)
	local fill = Instance.new("Frame")
	fill.Size, fill.BackgroundColor3, fill.BorderSizePixel = UDim2.fromScale(1, 1), WHITE, 0
	local gradient = Instance.new("UIGradient")
	gradient.Rotation, gradient.Color = 90, ColorSequence.new(top, bottom)
	gradient.Parent = fill
	fill.Parent = gui
	gui.Parent = part
	return part, fill
end

---- Pictures standing in the world

-- A glowing picture seen from both sides. Returns the part and its two labels.
function Effects.picture(cframe, size, image, color, brightness, life)
	local part = makePart(cframe, Vector3.new(size, size, 0.05), life)
	local labels = {}
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.LightInfluence = 0
		gui.Brightness = brightness or 2.5
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(512, 512)
		local label = Instance.new("ImageLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Image, label.ImageColor3 = image, color
		label.Parent = gui
		gui.Parent = part
		table.insert(labels, label)
	end
	return part, labels
end

-- A crescent cut. It faces along the CFrame; roll the CFrame to tilt it.
function Effects.slash(cframe, size, color)
	for layer, info in { { size, color, 3 }, { size * 0.9, WHITE, 5 } } do
		local part, labels = Effects.picture(cframe * CFrame.new(0, 0, -0.1 * layer), info[1] * 0.75, Images.slash, info[2], info[3], 0.5)
		tween(part, 0.3, { Size = Vector3.new(info[1], info[1], 0.05) }, Enum.EasingStyle.Quint)
		for side, label in labels do
			local turn = side == 1 and 1 or -1
			label.Rotation = -80 * turn
			tween(label, 0.3, { Rotation = 30 * turn }, Enum.EasingStyle.Quint)
			tween(label, 0.2, { ImageTransparency = 1 }, nil, Enum.EasingDirection.In, layer == 1 and 0.16 or 0.08)
		end
	end
end

-- A magic circle on the ground that turns slowly for some seconds.
function Effects.sigil(position, color, size, seconds)
	local part, labels = Effects.picture(CFrame.new(position) * FLAT, size * 0.5, Images.sigil, color, 3, seconds + 0.5)
	tween(part, 0.45, { Size = Vector3.new(size, size, 0.05) }, Enum.EasingStyle.Back)
	for _, label in labels do
		label.ImageTransparency = 1
		tween(label, 0.2, { ImageTransparency = 0 })
		tween(label, seconds + 0.5, { Rotation = 90 + seconds * 30 }, Enum.EasingStyle.Sine)
		task.delay(seconds, tween, label, 0.45, { ImageTransparency = 1 })
	end
	return part
end

-- A ring racing outwards along the ground.
function Effects.shockwave(position, color, size, seconds)
	seconds = seconds or 0.5
	local part, labels = Effects.picture(CFrame.new(position) * FLAT, size * 0.1, Images.ring, color, 4, seconds + 0.1)
	tween(part, seconds, { Size = Vector3.new(size, size, 0.05) }, Enum.EasingStyle.Quint)
	for _, label in labels do tween(label, seconds, { ImageTransparency = 1 }, nil, Enum.EasingDirection.In) end
end

-- Light shows on what it falls on, also on devices that hardly draw lamps: it lies on the floor in its colour, and on the edges of
-- figures near it. Effects.floor (its height) and Effects.lit(position, color, reach, seconds) are set by whoever shows figures.
local POOLS, POOL = 8, 0.6 -- how many of them can lie on the floor at a time, and how strong they are
local pools = 0
function Effects.shed(position, color, brightness, reach, seconds)
	if Effects.lit then Effects.lit(position, color, reach, seconds) end
	local height = Effects.floor and position.Y - Effects.floor or math.huge
	local strong = POOL * math.clamp(brightness * 0.45, 0.25, 1) * (1 - height / reach)
	if strong < 0.08 or height < -1 or pools >= POOLS then return end
	pools += 1
	local part, labels = Effects.picture(CFrame.new(position.X, Effects.floor + 0.06, position.Z) * FLAT, reach * 1.6, Images.glow, color, 1.3, seconds + 0.1)
	labels[2].Parent:Destroy() -- nobody sees it from below
	labels[1].ImageTransparency = 1 - strong
	tween(labels[1], seconds, { ImageTransparency = 1 })
	part.Destroying:Once(function() pools -= 1 end)
end

---- Particles

local function range(a, b) return NumberRange.new(a, b) end
-- Each point: { when, how much, and by how much that may differ from one particle to the next }
local function sequence(...)
	local points = {}
	for _, point in { ... } do table.insert(points, NumberSequenceKeypoint.new(point[1], point[2], point[3] or 0)) end
	return NumberSequence.new(points)
end

-- LightEmission near 1 adds light like a flame does, but on a bright sky that washes out to white, so most stay lower. Large
-- pictures with a soft glow, like the bolt, can't have much Brightness either: the bloom makes a white cloud out of it.
-- Whatever flies apart from one spot starts small, because a dozen lights at full size in one place would be a white blob.
-- Flames and smoke are drawn, with flat tones and clear edges: a film that each of them plays once. Dust stays behind the legs
-- of whoever kicks it up (ZOffset).
local FILM = Enum.ParticleFlipbookLayout.Grid4x4
local ONCE = Enum.ParticleFlipbookMode.OneShot
local PARTICLES = {
	sparkle = { Texture = Images.sparkle, Brightness = 1.7, LightEmission = 0.55, Size = sequence({ 0, 0.25, 0.1 }, { 0.16, 1.15, 0.45 }, { 1, 0 }), Lifetime = range(0.35, 0.9), Speed = range(8, 24), Drag = 4, RotSpeed = range(-90, 90) },
	glow = { Texture = Images.glow, Brightness = 1.3, LightEmission = 0.4, Size = sequence({ 0, 0.15 }, { 0.3, 1.1 }, { 1, 0 }), Lifetime = range(0.5, 1.2), Speed = range(3, 12), Drag = 3, Acceleration = Vector3.new(0, 6, 0) },
	flame = { Texture = Images.flames, FlipbookLayout = FILM, FlipbookMode = ONCE, Brightness = 1.25, LightEmission = 0.1, Size = sequence({ 0, 1.8, 0.5 }, { 0.25, 3.3, 1 }, { 1, 3.7, 1.2 }), Lifetime = range(0.4, 0.75), Speed = range(2, 9), Drag = 3, Acceleration = Vector3.new(0, 14, 0), Rotation = range(-22, 22) },
	ember = { Texture = Images.shard, Brightness = 2, LightEmission = 0.5, Size = sequence({ 0, 0.5, 0.2 }, { 0.6, 0.34, 0.14 }, { 1, 0 }), Lifetime = range(0.6, 1.1), Speed = range(8, 20), Drag = 1.4, Acceleration = Vector3.new(0, -26, 0), SpreadAngle = Vector2.new(80, 80), Orientation = Enum.ParticleOrientation.VelocityParallel },
	shard = { Texture = Images.shard, Brightness = 1.4, LightEmission = 0.1, Size = sequence({ 0, 1.7 }, { 0.7, 1.2 }, { 1, 0 }), Lifetime = range(0.4, 0.9), Speed = range(14, 34), Drag = 3, Acceleration = Vector3.new(0, -34, 0), Orientation = Enum.ParticleOrientation.VelocityParallel },
	bolt = { Texture = Images.bolt, Brightness = 1.35, LightEmission = 0.25, Size = sequence({ 0, 3.4 }, { 1, 4.2 }), Lifetime = range(0.1, 0.26), Speed = range(0, 4), Rotation = range(0, 360), FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random, FlipbookStartRandom = true, FlipbookFramerate = range(12, 16) },
	puff = { Texture = Images.smoke, FlipbookLayout = FILM, FlipbookMode = ONCE, Brightness = 1, LightEmission = 0, Size = sequence({ 0, 1.1, 0.3 }, { 0.4, 2.3, 0.6 }, { 1, 2.8, 0.7 }), Transparency = sequence({ 0, 0.35 }, { 0.4, 0.55 }, { 1, 1 }), Lifetime = range(0.28, 0.46), Speed = range(6, 15), Drag = 5, Rotation = range(-35, 35), RotSpeed = range(-25, 25), ZOffset = -1.5 },
	wisp = { Texture = Images.smoke, FlipbookLayout = FILM, FlipbookMode = ONCE, Brightness = 1, LightEmission = 0, Size = sequence({ 0, 1.6, 0.4 }, { 0.5, 3.4, 0.8 }, { 1, 2.6, 0.8 }), Transparency = sequence({ 0, 0.3 }, { 0.4, 0.5 }, { 1, 1 }), Lifetime = range(0.32, 0.55), Speed = range(1, 4), Drag = 1.5, Acceleration = Vector3.new(0, 20, 0), Rotation = range(-60, 60), RotSpeed = range(-70, 70), ZOffset = -1.5 },
	impact = { Texture = Images.impact, FlipbookLayout = FILM, FlipbookMode = ONCE, Brightness = 1.25, LightEmission = 0.15, Size = sequence({ 0, 8 }, { 0.3, 10 }, { 1, 11.5 }), Lifetime = range(0.17, 0.17), Speed = range(0, 0), Rotation = range(0, 360) },
	star = { Texture = Images.sparkle, Brightness = 2, LightEmission = 0.5, Size = sequence({ 0, 2 }, { 0.25, 13 }, { 1, 0 }), Lifetime = range(0.24, 0.28), Speed = range(0, 0), Rotation = range(-20, 20), RotSpeed = range(-120, 120), ZOffset = 2 },
	firework = { Texture = Images.sparkle, Brightness = 1.7, LightEmission = 0.25, Size = sequence({ 0, 1.2 }, { 0.3, 2.4 }, { 1, 0 }), Lifetime = range(0.6, 1), Speed = range(20, 30), Drag = 3, Acceleration = Vector3.new(0, -7, 0), RotSpeed = range(-120, 120) },
	starlet = { Texture = Images.starlet, Brightness = 1.5, LightEmission = 0.2, Size = sequence({ 0, 0.2 }, { 0.15, 0.85 }, { 0.7, 0.65 }, { 1, 0 }), Lifetime = range(0.6, 1.1), Speed = range(12, 30), Drag = 3, Acceleration = Vector3.new(0, -20, 0), Rotation = range(0, 360), RotSpeed = range(-260, 260) },
	petal = { Texture = Images.Petal, Brightness = 1.2, LightEmission = 0, Size = sequence({ 0, 0.3 }, { 0.2, 0.42 }, { 1, 0.42 }), Transparency = sequence({ 0, 0 }, { 0.7, 0 }, { 1, 1 }), Lifetime = range(1.4, 2.4), Speed = range(1.5, 4), Drag = 1, Acceleration = Vector3.new(0.6, 0.8, 0), Rotation = range(0, 360), RotSpeed = range(-120, 120) },
	flash = { Texture = Images.glow, Brightness = 1.2, LightEmission = 0.3, Size = sequence({ 0, 3 }, { 0.3, 9 }, { 1, 10 }), Transparency = sequence({ 0, 0.35 }, { 1, 1 }), Lifetime = range(0.25, 0.3), Speed = range(0, 0), ZOffset = 1 },
}

local function sized(points, by)
	local new = {}
	for _, point in points.Keypoints do table.insert(new, NumberSequenceKeypoint.new(point.Time, point.Value * by, point.Envelope * by)) end
	return NumberSequence.new(new)
end

-- The dark partner of a light, for the edges around it: what is bright stands out from a pale sky only with one. Gold would turn
-- into brown, so violet takes its place.
local DUSK = Color3.fromRGB(78, 50, 150)
local function darker(color) return color.G > 0.8 and color.B < 0.6 and DUSK or color:Lerp(DARK, 0.68) end
Effects.darker = darker

-- An emitter that isn't running yet. scale multiplies its size and speed.
function Effects.emitter(kind, color, scale)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = kind
	emitter.LightInfluence = 0
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Enabled = false
	for key, value in PARTICLES[kind] do emitter[key] = value end
	if kind == "flame" then -- its picture has the colours of fire already
		emitter.Color = ColorSequence.new(WHITE, color:Lerp(WHITE, 0.55))
		emitter.Acceleration *= scale or 1 -- small ones stay where they burn
	elseif kind == "ember" then -- they cool down while they fall
		emitter.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, hotter(color, 0.75)), ColorSequenceKeypoint.new(0.45, color), ColorSequenceKeypoint.new(1, darker(color)) })
	else
		emitter.Color = ColorSequence.new((kind == "puff" or kind == "wisp" or kind == "firework" or kind == "impact") and color or color:Lerp(WHITE, 0.35), color)
	end
	if scale and scale ~= 1 then
		emitter.Size = sized(emitter.Size, scale)
		emitter.Speed = range(emitter.Speed.Min * scale, emitter.Speed.Max * scale)
	end
	return emitter
end

-- Fire burns in layers. Behind the flames is dark smoke that tears apart together with them: a torn dark edge that eats its way inwards
-- in the end. (Dark flames would be red ones, because their picture has the colours of fire, and what is left of them in the air looks
-- like drops of blood.) In front of the flames are small white-hot ones that go out first. And sparks fall out of it. share: how many
-- there are for one flame. size, life: as many times as large and as long lived. nearer: how much nearer to the camera, in studs.
local LAYERS = {
	{ picture = Images.smoke, color = Color3.fromRGB(72, 40, 112), share = 0.5, size = 1.1, life = 0.85, nearer = -0.7, brightness = 1, emission = 0, clear = sequence({ 0, 0.25 }, { 0.5, 0.45 }, { 1, 1 }) },
	{ picture = Images.flames, color = Color3.fromRGB(255, 250, 228), share = 0.5, size = 0.52, life = 0.62, nearer = 0.5, brightness = 2, emission = 0.5 },
}
local EMBERS, MOST = { 0.5, 1.6 }, 30 -- sparks for one flame: of a trail of single ones, and of a burst; and how many at most
local LARGE = 0.5 -- the scale from which on flames have a dark edge and a hot core. Smaller ones would be nothing but edge

local function layer(fire, info)
	local other = fire:Clone()
	other.Texture, other.Color, other.Brightness, other.LightEmission = info.picture, ColorSequence.new(info.color), info.brightness, info.emission
	other.Size, other.Lifetime, other.ZOffset = sized(fire.Size, info.size), range(fire.Lifetime.Min * info.life, fire.Lifetime.Max * info.life), fire.ZOffset + info.nearer
	other.Rate = fire.Rate * info.share
	if info.clear then other.Transparency = info.clear end
	other.Parent = fire.Parent
	return other
end

-- Gives flames that go on burning (an emitter that has its place and its rate) their other layers. They are beside it in the same part.
-- Returns all of them. first: how many flames there are at once, with the sparks of a burst.
function Effects.blaze(fire, color, scale, first)
	local all, embers = { fire }, Effects.emitter("ember", color, math.max(0.6, scale))
	if scale >= LARGE then for _, info in LAYERS do table.insert(all, layer(fire, info)) end end
	for i, other in all do
		if first then other:Emit(math.floor(first * (i == 1 and 1 or LAYERS[i - 1].share))) end
	end
	embers.Rate, embers.Enabled, embers.ZOffset = math.min(MOST, fire.Rate * EMBERS[1]), fire.Enabled, fire.ZOffset + 1
	embers.Shape, embers.ShapeStyle, embers.ShapeInOut = fire.Shape, fire.ShapeStyle, fire.ShapeInOut
	embers.Parent = fire.Parent
	if first then embers:Emit(math.min(MOST, math.floor(first * EMBERS[2]))) end
	table.insert(all, embers)
	return all
end

-- With a cut in the middle of a fight, the flames of the picture before go out quickly.
local flames, HURRY = setmetatable({}, { __mode = "k" }), 2.2 -- how many times as fast: the longest-lived are gone after 0.35 seconds
function Effects.douse()
	for part in flames do
		for _, fire in part:GetChildren() do if fire:IsA("ParticleEmitter") then fire.TimeScale = HURRY end end
	end
	table.clear(flames)
end

local BEHIND = -2.6 -- see nearer below: behind somebody who is as big as a golem

-- As many as share says on average: 0.3 is one in three out of ten times.
local function some(share) return math.floor(share + random:NextNumber()) end
local FIRE = "Fire" -- what the parts of such flames, embers and splinters are called
-- nearer: how many studs it is drawn nearer to the camera than it is. With less than 0 it stays behind whoever stands there.
function Effects.burst(position, kind, color, count, scale, nearer)
	local part = makePart(CFrame.new(position), Vector3.one, 1.6)
	if kind == "flame" then
		part.Name = FIRE
		flames[part] = true
	elseif kind == "shard" or kind == "ember" then
		part.Name = FIRE
	end
	local emitter = Effects.emitter(kind, color, scale)
	emitter.ZOffset = nearer or emitter.ZOffset
	emitter.Parent = part
	if kind == "flame" then
		for _, info in (scale or 1) >= LARGE and LAYERS or {} do
			local many = some(count * info.share)
			if many > 0 then layer(emitter, info):Emit(many) end
		end
		local sparks = math.min(MOST, some(count * EMBERS[count > 2 and 2 or 1]))
		if sparks > 0 then
			local embers = Effects.emitter("ember", color, math.max(0.6, scale or 1))
			embers.ZOffset, embers.Parent = emitter.ZOffset + 1, part
			embers:Emit(sparks)
		end
		if count > 4 then Effects.shed(position, color, 1.6, 9 * (scale or 1), 0.3) end
	end
	if kind == "puff" and count > 1 then -- the drawn clouds have hard edges: every other one is soft, and lies over them
		local soft = emitter:Clone()
		soft.Texture, soft.FlipbookLayout, soft.Size, soft.ZOffset = Images.glow, Enum.ParticleFlipbookLayout.None, sized(emitter.Size, 1.5), emitter.ZOffset + 0.3
		soft.Parent = part
		soft:Emit(math.ceil(count / 2))
		count //= 2
	end
	if (kind == "flame" or kind == "petal") and count > 1 then -- not all of them the same
		local other = emitter:Clone()
		if kind == "flame" then other.Texture = Images.flames2 else other.Color = ColorSequence.new(color:Lerp(DARK, 0.22)) end
		other.Parent = part
		other:Emit(count // 2)
		count -= count // 2
	end
	emitter:Emit(count)
	local cover = COVERS[kind]
	local reach = cover and cover[1] * (scale or 1)
	if cover and Effects.covered and emitter.ZOffset >= 0 and (kind ~= "flame" or reach > SMALL) then Effects.covered(position, math.max(1.8, reach), cover[2]) end
	return part
end

-- All flames, embers and splinters of such bursts and of hits are gone at once, for a picture that has nothing to do with them any more.
function Effects.quench()
	for _, part in folder and folder:GetChildren() or {} do
		if part.Name == FIRE then part:Destroy() end
	end
end

-- A star that twinkles some studs above a body part until that is gone. Returns a function that lets it go out earlier.
function Effects.twinkle(part, height, color, size)
	local function where() return CFrame.new(part.Position + Vector3.yAxis * height) end
	local place = makePart(where(), Vector3.one * 0.2)
	local star, dust = Effects.emitter("sparkle", color, 1), Effects.emitter("sparkle", color, 0.2)
	star.Lifetime, star.Speed, star.Rate, star.Brightness = range(0.8, 1), range(0, 0), 5, 2.6
	star.Size, star.LockedToPart = sequence({ 0, 0 }, { 0.4, size }, { 1, 0 }), true
	dust.Lifetime, dust.Speed, dust.Rate, dust.Acceleration = range(0.6, 1.1), range(0.4, 1.4), 9, Vector3.new(0, 1.5, 0)
	star.Enabled, dust.Enabled = true, true
	star.Parent, dust.Parent = place, place
	local following
	local function off()
		if not following.Connected then return end
		following:Disconnect()
		star.Enabled, dust.Enabled = false, false
		Debris:AddItem(place, 1.2)
	end
	following = RunService.PreRender:Connect(function()
		if part:IsDescendantOf(workspace) then place.CFrame = where() else off() end
	end)
	return off
end

-- A fire, or another kind of burst, that goes on: a weapon burns all along, a body part some studs above its middle. rate is
-- how many pieces come in a second. blade: only the steel of the weapon burns, with short flames that stay on it, all of it or from a
-- share of its length on. Returns a function that puts it out. That happens by itself when the part is gone.
function Effects.burn(part, kind, color, size, rate, height, nearer, blade)
	local fire, place, fires, following = Effects.emitter(kind, color, size), part, nil, nil
	local function off()
		if not fire.Enabled then return end
		for _, other in fires do other.Enabled = false end
		task.delay(0.7, function()
			if following then following:Disconnect() end
			if place ~= part then place:Destroy() return end
			for _, other in fires do other:Destroy() end
		end)
	end
	if part.Name ~= "Weapon" or blade then -- nothing is put into a body: its look must not change (see BattleScene:hide)
		local from = type(blade) == "number" and blade or 0
		local function where()
			if not blade then return CFrame.new(part.Position + Vector3.yAxis * height) end
			return CFrame.lookAt(part.Base.WorldPosition:Lerp(part.Tip.WorldPosition, (1 + from) / 2), part.Tip.WorldPosition)
		end
		place = makePart(where(), blade and Vector3.new(0.3, 0.3, (part.Tip.Position - part.Base.Position).Magnitude * (1 - from)) or Vector3.one * 0.2)
		following = RunService.PreRender:Connect(function()
			if part:IsDescendantOf(workspace) then place.CFrame = where() else off() end
		end)
	end
	if kind == "flame" then fire.Lifetime, fire.Acceleration = range(0.3, 0.55), Vector3.new(0, 5, 0) end
	if blade then fire.Lifetime, fire.Speed, fire.LockedToPart = range(0.2, 0.34), range(0, 1), true end
	fire.Rate, fire.ZOffset, fire.Enabled = rate, nearer or fire.ZOffset, true
	fire.Parent = place
	fires = kind == "flame" and Effects.blaze(fire, color, size or 1) or { fire }
	return off
end

-- Sparks that rise out of a circle on the ground, some studs wide. Returns a function that ends it.
function Effects.rise(ground, color, size)
	local place = makePart(CFrame.new(ground), Vector3.new(size, 0.2, size))
	for _, info in { { "sparkle", 0.24, 22 }, { "glow", 0.3, 9 } } do
		local sparks = Effects.emitter(info[1], color, info[2])
		sparks.Shape, sparks.ShapeStyle = Enum.ParticleEmitterShape.Disc, Enum.ParticleEmitterShapeStyle.Surface -- only from its edge
		sparks.EmissionDirection, sparks.SpreadAngle = Enum.NormalId.Top, Vector2.new(6, 6)
		sparks.Speed, sparks.Lifetime, sparks.Acceleration = range(1.5, 5), range(0.7, 1.3), Vector3.new(0, 4, 0)
		sparks.Drag, sparks.Rate, sparks.Enabled = 1, info[3], true
		sparks.Parent = place
	end
	return function()
		for _, sparks in place:GetChildren() do sparks.Enabled = false end
		Debris:AddItem(place, 1.4)
	end
end

-- Flames all along a circle on the ground, for some seconds. scale: how big they are.
function Effects.fireRing(ground, color, reach, seconds, scale)
	scale = scale or 0.7
	local place = makePart(CFrame.new(ground + Vector3.yAxis * scale), Vector3.new(reach * 2, 0.2, reach * 2), seconds + 1)
	if Effects.covered then Effects.covered(ground + Vector3.yAxis * 1.5, reach, seconds) end
	for _, picture in { Images.flames, Images.flames2 } do
		local fire = Effects.emitter("flame", color, scale)
		fire.Texture = picture
		fire.Shape, fire.ShapeStyle = Enum.ParticleEmitterShape.Disc, Enum.ParticleEmitterShapeStyle.Surface
		fire.EmissionDirection, fire.SpreadAngle, fire.Rotation = Enum.NormalId.Top, Vector2.new(8, 8), range(-10, 10)
		fire.Speed, fire.Acceleration = range(0.5, 2), Vector3.new(0, 3, 0)
		fire.Rate, fire.Enabled = reach * 6, true
		fire.Parent = place
		if picture == Images.flames then Effects.blaze(fire, color, scale, reach * 1.5) else fire:Emit(math.floor(reach * 1.5)) end
	end
	task.delay(seconds, function()
		for _, fire in place:GetChildren() do fire.Enabled = false end
	end)
end

-- Dust that a heavy blow drives outwards over the ground, all around its place. reach: how far, in studs. scale: how big its
-- clouds are.
function Effects.dustRing(ground, reach, scale, count, color)
	local first = reach * 0.35
	for i = 1, count do
		local angle = (i + random:NextNumber(-0.3, 0.3)) / count * 2 * math.pi
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local part = makePart(CFrame.lookAlong(ground + out * first + Vector3.yAxis * 0.5 * scale, out), Vector3.one, 1.6)
		local dust = Effects.emitter("puff", color or DUST, scale)
		dust.EmissionDirection, dust.SpreadAngle, dust.Lifetime = Enum.NormalId.Front, Vector2.new(10, 10), range(0.6, 1.1)
		dust.Drag, dust.Speed = 3, range((reach - first) * 1.7, (reach - first) * 2.4) -- it loses half of its speed three times a second
		dust.Parent = part
		dust:Emit(2)
	end
end

-- A blow breaks the floor: slabs of it jump up around a place, their outer edges first, hang there for some seconds as if they
-- had no weight, and fall back. None comes up between that place and the camera. reach: how far from the middle they are.
-- size: about how big, in studs. cut: true if they are gone in the next picture, where they could stand before somebody.
function Effects.slabs(ground, count, reach, size, hang, cut)
	local UP, DOWN, GONE, FREE = 0.12, 0.11, 0.3, 1.5 -- seconds, and the angle that stays free
	local eye = workspace.CurrentCamera.CFrame.Position - ground
	local first = math.atan2(eye.Z, eye.X) + FREE / 2
	for i = 1, count do
		local angle = first + (i - 0.5 + random:NextNumber(-0.22, 0.22)) / count * (2 * math.pi - FREE)
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local wide, high, lean = size * random:NextNumber(0.75, 1.2), size * random:NextNumber(0.5, 1.15), random:NextNumber(0.45, 0.95)
		local spin, whole = CFrame.Angles(0, random:NextNumber(0, 6), 0), UP + hang + DOWN + GONE
		local part = Surfaces.rock(Surfaces.FLOOR:Lerp(WHITE, random:NextNumber(0, 0.16)), Vector3.new(wide * random:NextNumber(0.9, 1.4), size * 0.42, wide))
		part.CFrame, part.Parent = CFrame.new(ground), makePart(CFrame.new(ground), Vector3.one, whole + 0.5)
		Effects.expire(part, whole)
		if cut then Effects.untilCut(part) end
		local fallen
		task.spawn(Effects.animate, whole, function(t)
			local time = t * whole
			local up = 1 - (1 - math.min(1, time / UP)) ^ 2 + 0.14 * math.clamp((time - UP) / math.max(hang, 0.01), 0, 1)
			local down = math.clamp((time - UP - hang) / DOWN, 0, 1)
			up *= 1 - down * down
			if down == 1 and not fallen then
				fallen = true
				if i % 2 == 0 then Effects.burst(ground + out * reach + Vector3.yAxis * 0.3, "puff", DUST, 2, 0.4) end
			end
			local sunk = math.clamp((time - whole + GONE - 0.08) / (GONE - 0.08), 0, 1)
			part.CFrame = CFrame.new(ground + out * reach * (1 + 0.1 * up) + Vector3.yAxis * (high * up + size * (0.02 - 0.24 * sunk)))
				* CFrame.fromAxisAngle(out:Cross(Vector3.yAxis), lean * up) * spin
		end)
	end
end

-- Light that flies in from all sides, up to some studs away, and gathers in one place for some seconds.
function Effects.gather(position, color, reach, seconds)
	local part = makePart(CFrame.new(position), Vector3.one * reach * 1.6, seconds + 0.6)
	local emitter = Effects.emitter("sparkle", color, 0.45)
	emitter.Shape, emitter.ShapeStyle, emitter.ShapeInOut = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeStyle.Surface, Enum.ParticleEmitterShapeInOut.Inward
	emitter.SpreadAngle, emitter.Drag = Vector2.zero, 0
	emitter.Lifetime, emitter.Speed = range(0.24, 0.3), range(reach * 2.4, reach * 2.9)
	emitter.Size = sequence({ 0, 0 }, { 0.4, 0.8 }, { 1, 0.3 })
	emitter.Rate, emitter.Enabled = 70, true
	emitter.Parent = part
	task.delay(math.max(0, seconds - 0.2), function() emitter.Enabled = false end)
end


-- A flash of light that fades. Simple graphics light a figure from all sides at once, so it can't be strong, or everyone
-- near it would be white there.
function Effects.light(position, color, brightness, reach, seconds)
	local part = makePart(CFrame.new(position), Vector3.one, seconds + 0.1)
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range = color, brightness * 0.22, reach
	light.Parent = part
	tween(light, seconds, { Brightness = 0 })
	Effects.shed(position, color, brightness, reach, seconds)
end

---- Beams, bolts and falling things

-- A column of light on a spot. glow (0 to 1) can be high in dark scenes; by day it would wash out to white.
function Effects.pillar(ground, color, width, height, seconds, glow)
	local part = makePart(CFrame.new(ground), Vector3.one, seconds + 0.1)
	if Effects.covered then Effects.covered(ground + Vector3.yAxis * 3, width * 0.6, seconds * 0.6) end
	local bottom, top = Instance.new("Attachment", part), Instance.new("Attachment", part)
	-- The soft glow picture is stretched so that its bright middle lies on the ground
	bottom.Position, top.Position = Vector3.new(0, -height * 1.3, 0), Vector3.new(0, height * 1.3, 0)
	for _, info in { { width * 1.5, color, 1, 0.1 }, { width * 0.5, color:Lerp(WHITE, 0.5), 1.2, 0.1 } } do
		local beam = Instance.new("Beam")
		beam.Texture = Images.glow
		beam.TextureMode, beam.TextureSpeed = Enum.TextureMode.Stretch, 0
		beam.Attachment0, beam.Attachment1 = top, bottom
		beam.FaceCamera = true
		beam.LightEmission, beam.LightInfluence, beam.Brightness = glow or 0.2, 0, info[3]
		beam.Color = ColorSequence.new(info[2])
		beam.Transparency = NumberSequence.new(info[4])
		beam.Width0, beam.Width1 = info[1], info[1]
		beam.Parent = part
		tween(beam, seconds, { Width0 = 0, Width1 = 0 }, nil, Enum.EasingDirection.In)
	end
	local rise = Effects.emitter("glow", color)
	rise.EmissionDirection = Enum.NormalId.Top
	rise.SpreadAngle = Vector2.new(12, 12)
	rise.Speed = range(8, 22)
	rise.Parent = part
	part.Size = Vector3.new(width * 0.6, 0.2, width * 0.6)
	rise:Emit(18)
end

-- A jagged line of light from one place to another that gets thin and goes out: white inside, in its color around that. ending is
-- how wide its far end is, as a share. zigzag: how many studs its corners lie to the left and to the right, for a great one.
-- Returns the corners on its way.
local function bolt(from, to, color, width, seconds, ending, zigzag)
	local length = (to - from).Magnitude
	local steps = math.max(3, math.floor(length / (zigzag and zigzag * 2.1 or 3)))
	local corners = { from }
	local side = zigzag and workspace.CurrentCamera.CFrame.LookVector:Cross(to - from).Unit
	for i = 1, steps do
		local point = i == steps and to or from:Lerp(to, i / steps) + random:NextUnitVector() * math.min(1.5, length * 0.07)
		if zigzag and i < steps then point = from:Lerp(to, (i + random:NextNumber(-0.25, 0.25)) / steps) + side * (i % 2 * 2 - 1) * zigzag * random:NextNumber(0.55, 1) end
		local last = corners[i]
		local wide = width * (1 + ((ending or 1) - 1) * i / steps)
		for _, layer in { { 1, color:Lerp(WHITE, 0.85), 0 }, { 2.7, color, 0.55 } } do
			local size = Vector3.new(wide * layer[1], wide * layer[1], (point - last).Magnitude + wide * 0.4)
			local part = makePart(CFrame.lookAt((last + point) / 2, point), size, seconds + 0.05)
			part.Material, part.Color, part.Transparency = Enum.Material.Neon, layer[2], layer[3]
			tween(part, seconds, { Size = Vector3.new(0.03, 0.03, size.Z), Transparency = 1 }, nil, Enum.EasingDirection.In)
		end
		corners[i + 1] = point
	end
	return corners
end

-- Lightning that flickers twice, on another way each time, with branches.
function Effects.lightning(from, to, color, width)
	width = width or 0.26
	local way = to - from
	for flicker = 0, 1 do
		task.delay(flicker * 0.08, function()
			local corners = bolt(from, to, color, width * (1 - 0.25 * flicker), 0.13 + 0.09 * flicker)
			for _ = 1, 3 - flicker do
				local start = corners[random:NextInteger(2, #corners - 1)]
				bolt(start, start + (way.Unit + random:NextUnitVector() * 0.8).Unit * way.Magnitude * random:NextNumber(0.12, 0.24), color, width * 0.55, 0.12, 0.2)
			end
		end)
	end
	Effects.light(to, color, 2, 18, 0.3)
end

-- One great bolt out of the sky, in zigzags and with two branches. It is there, gone, and there again. zigzag: how many studs
-- its corners lie to the left and to the right, 2.6 if it isn't there. From nearby less looks better: more corners can be seen.
function Effects.strike(from, to, color, width, zigzag)
	zigzag = zigzag or 2.6
	for flicker = 0, 1 do
		task.delay(flicker * 0.1, function()
			local corners = bolt(from, to, color, width * (1 - 0.3 * flicker), 0.06 + 0.16 * flicker, 0.7, zigzag)
			for i = 1, 2 do
				local start = corners[math.max(2, math.floor(#corners * (0.3 + 0.28 * i)))]
				local out = workspace.CurrentCamera.CFrame.RightVector * (i * 2 - 3) + (to - from).Unit * 1.1
				bolt(start, start + out.Unit * (to - from).Magnitude * 0.24, color, width * 0.45, 0.06 + 0.12 * flicker, 0.2, zigzag * 0.42)
			end
		end)
	end
	Effects.light(to, color, 2, 24, 0.35)
end

-- A short spark that jumps from one place to another.
function Effects.spark(from, to, color, width) bolt(from, to, color, width, 0.14, 0.6, 0.6) end

-- A thin spark that runs over the ground to somebody and jumps up into a part of them.
function Effects.creep(from, to, color, part)
	local foot = to + Vector3.yAxis * 0.25
	for flicker = 0, 2 do
		task.delay(flicker * 0.06, function()
			bolt(from + Vector3.yAxis * 0.25, foot, color, 0.09, 0.12, 0.8, 0.55)
			if flicker > 0 then bolt(foot, part.Position, color, 0.08, 0.12, 0.6, 0.4) end
		end)
	end
end

-- A round glow that always faces the camera, around the middle of a part. size and nearer (how far it is moved towards the
-- camera) are in studs. layers go from the outside to the inside: { how wide it is as a share of size, color, how clear }
function Effects.halo(part, size, layers, nearer)
	local gui = Instance.new("BillboardGui")
	gui.Size, gui.StudsOffset, gui.LightInfluence, gui.Brightness = UDim2.fromScale(size, size), Vector3.new(0, 0, nearer), 0, 2
	for i, layer in layers do
		local label = Instance.new("ImageLabel")
		label.BackgroundTransparency, label.ZIndex = 1, i
		label.AnchorPoint, label.Position, label.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(layer[1], layer[1])
		label.Image, label.ImageColor3, label.ImageTransparency = Images.glow, layer[2], layer[3]
		label.Parent = gui
	end
	gui.Parent = part
	return gui
end

-- A small sun hanging in the air, growing to its size over some seconds: white hot inside, in its color further out, with
-- flames all around. Destroy it when it has done its job.
function Effects.fireball(position, color, deep, size, seconds)
	local ball = makePart(CFrame.new(position), Vector3.one * size)
	local halo = Effects.halo(ball, size, { { 1, deep, 0.1 }, { 0.68, color, 0 }, { 0.48, hotter(color, 0.6), 0 }, { 0.36, hotter(color, 1), 0 } }, 1)
	tween(halo, seconds, { Size = UDim2.fromScale(size * 3.6, size * 3.6) }, Enum.EasingStyle.Back)
	for _, kind in { "flame", "sparkle" } do
		local fire = Effects.emitter(kind, color, size * 0.15)
		fire.Shape, fire.ShapeStyle, fire.ShapeInOut = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeStyle.Surface, Enum.ParticleEmitterShapeInOut.Outward
		fire.Rate, fire.Enabled = kind == "flame" and 100 or 40, true
		fire.Parent = ball
		if kind == "flame" then Effects.blaze(fire, color, size * 0.15) end
	end
	return ball
end

-- Tails on something that starts to fly straight now: a wide one with a thin bright one inside. When it arrives, after some
-- seconds, they run into the target. start and back (one stud towards their ends) are seen from the part. way: how far it flies.
function Effects.tails(part, start, back, way, width, length, color, seconds)
	local tails = {}
	for i, layer in { { 1, 1, color:Lerp(WHITE, 0.15), 0.3 }, { 0.36, 0.73, color:Lerp(WHITE, 0.8), 0 } } do
		local reach = math.min(layer[2] * length, way * 0.8)
		tails[i] = Effects.tail(part, start, back * reach, layer[1] * width, layer[3], layer[4], seconds * reach / way)
	end
	task.delay(seconds, function()
		for _, beam in tails do
			tween(beam, 0.25, { Width0 = 0, Width1 = 0 })
			for _, last in { beam.Attachment0, beam.Attachment1 } do tween(last, 0.25, { Position = Vector3.zero }) end
		end
	end)
end

-- A falling star: a white hot point in a glow of its color, with a tail. It goes out where it lands. Returns it.
function Effects.star(from, to, color, size, seconds, style)
	local star = makePart(CFrame.new(from), Vector3.one, seconds + 0.5)
	local halo = Effects.halo(star, size * 4, { { 1, color, 0.1 }, { 0.5, hotter(color, 0.6), 0 }, { 0.3, hotter(color, 1), 0 }, { 0.2, WHITE, 0 } }, size)
	local way = to - from
	Effects.tails(star, Vector3.zero, -way.Unit, way.Magnitude, size * 1.3, size * 9, color, seconds)
	tween(star, seconds, { Position = to }, style or Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(seconds, function() halo.Enabled = false end)
	return star
end

-- An arrow of light that points along -Z. The one of glass and gold is among Nocturne's pieces; without them there is a
-- plain one that shines in a color.
function Effects.lightArrow(color)
	local pieces = Shared.Models:FindFirstChild("Nocturne")
	local crystal = pieces and pieces:FindFirstChild("LightArrow")
	local arrow = (crystal or Props.LightArrow):Clone()
	arrow.Anchored, arrow.CanCollide, arrow.CanQuery, arrow.CanTouch, arrow.CastShadow = true, false, false, false, false
	if not crystal then arrow.Material, arrow.Color = Enum.Material.Neon, color end -- pale colours turn white in Neon
	return arrow
end

-- A tail of light on something that flies, soft on all sides and brightest at the start: the glow picture, stretched so
-- that its bright middle is there. The half in front of it stays hidden. start and back, the way to its far end, are seen
-- from the part. With grow it needs that many seconds to get so long.
function Effects.tail(part, start, back, width, color, clear, grow)
	local ends = {}
	for i, way in { back, -back } do
		ends[i] = Instance.new("Attachment")
		ends[i].Position = start + way * (grow and 0.05 or 1)
		ends[i].Parent = part
		if grow then tween(ends[i], grow, { Position = start + way }, Enum.EasingStyle.Linear) end
	end
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = ends[1], ends[2]
	beam.Texture, beam.TextureMode, beam.TextureSpeed = Images.glow, Enum.TextureMode.Stretch, 0 -- or the picture slides along
	beam.FaceCamera, beam.Segments = true, 30
	beam.LightEmission, beam.LightInfluence, beam.Brightness = 0.6, 0, 1.3
	beam.Color, beam.Width0, beam.Width1 = ColorSequence.new(color), width, width
	beam.Transparency = sequence({ 0, clear }, { 0.5, clear }, { 0.57, 1 }, { 1, 1 })
	beam.Parent = part
	return beam
end

-- An arrow of light with a tail, flying straight from one place to another. scale 1 is as long as the ones she shoots.
function Effects.arrow(from, to, color, seconds, scale, style)
	scale = scale or 1
	local holder = makePart(CFrame.new(from), Vector3.one, seconds + 0.5)
	local arrow = Effects.lightArrow(color)
	arrow.Size *= scale
	arrow.CFrame = CFrame.lookAt(from, to)
	arrow.Parent = holder
	-- The tails begin at the end of the arrow, so that they don't hide it
	Effects.tails(arrow, Vector3.zAxis * arrow.Size.Z * 0.42, Vector3.zAxis, (to - from).Magnitude, 1.1 * scale, 15 * scale, color, seconds)
	tween(arrow, seconds, { Position = to }, style or Enum.EasingStyle.Linear)
	task.delay(seconds, function() arrow.Transparency = 1 end)
	return arrow
end

-- A falling star that burns, or leaves stardust behind if its color isn't that of fire. Waits until it lands.
function Effects.meteor(from, to, color, size, seconds)
	local fire = Effects.emitter(color.G > color.B and color.G < 0.7 and "flame" or "sparkle", color, size * 0.35)
	fire.Rate, fire.Enabled = 70, true
	fire.Parent = Effects.star(from, to, color, size, seconds)
	local fires = fire.Name == "flame" and Effects.blaze(fire, color, size * 0.35) or { fire }
	task.wait(seconds)
	for _, other in fires do other.Enabled = false end
end

-- Ice that bursts out of the ground, stands for a while and shatters. With sinks it goes back into the ground instead.
function Effects.crystals(position, color, height, seconds, sinks)
	local crystal = Props.Crystals:Clone()
	local full = crystal.Size * (height / crystal.Size.Y)
	local up = CFrame.new(position) * CFrame.Angles(0, random:NextNumber(0, math.pi * 2), 0)
	crystal.CanCollide, crystal.CanQuery = false, false
	crystal.Size = full * 0.2
	crystal.CFrame = up
	crystal.Parent = makePart(CFrame.new(position), Vector3.one, seconds + 0.25)
	tween(crystal, sinks and 0.16 or 0.28, { Size = full, CFrame = up * CFrame.new(0, height * 0.22, 0) }, Enum.EasingStyle.Back) -- the rocky base stays underground
	local share = math.clamp(height / 5, 0.3, 1)
	Effects.burst(position, "puff", color:Lerp(WHITE, 0.6), sinks and 1 or 3, 0.3 + 0.4 * share, BEHIND)
	if sinks then
		tween(crystal, 0.22, { CFrame = up * CFrame.new(0, -height * 0.7, 0) }, nil, Enum.EasingDirection.In, seconds)
		return
	end
	task.delay(seconds, function()
		crystal.Transparency = 1
		Effects.burst(position + Vector3.new(0, height * 0.4, 0), "shard", color, 8, share)
	end)
end

---- Doubles: flat shapes of a figure, for dashes and for shadows that stay behind

local waiting = {} -- the doubles of each model

local function flat(model, color, place, parent)
	local double = Doubles.new(model, place, parent, Effects.neon(color))
	local hue, strength = color:ToHSV()
	local edge = Instance.new("Highlight") -- one colour over all of it, so that no face can be seen, and a line of light around it
	edge.FillColor, edge.FillTransparency, edge.OutlineColor, edge.DepthMode = color, 0, Color3.fromHSV(hue, strength * 0.5, 1), Enum.HighlightDepthMode.Occluded
	edge.Parent = double.body
	return double
end

-- Makes the doubles that a model will need, one of each color, in the order in which they are used. They wait at place.
-- colors.sink: they sink into the ground at the end.
function Effects.prepare(model, colors, place, parent)
	local list = { sink = colors.sink }
	for i, color in ipairs(colors) do list[i] = flat(model, color, place, parent) end
	waiting[model] = list
	model.Destroying:Once(function() waiting[model] = nil end)
end

-- Leaves a double behind, where the model is now, for some seconds. With shift it drifts so many studs away, and back (in studs)
-- is where it begins, for models that haven't moved away from there yet. The color is for models that have none that waits. even: it
-- doesn't get slower on its way, for one that runs behind a model. clear: how much one sees through it, else nothing.
local SINK = 7 -- studs
function Effects.afterimage(model, color, seconds, shift, back, even, clear)
	local list = waiting[model]
	local own = list and table.remove(list, 1)
	local double = own or flat(model, color, CFrame.new(0, -400, 0), makePart(CFrame.new(), Vector3.one, seconds + 0.2))
	double:take(back)
	if clear then double:fade(clear) end
	task.spawn(function()
		Effects.animate(seconds, function(t)
			local off = shift and shift * (even and t or 1 - (1 - t) ^ 2) or Vector3.zero
			if list and list.sink and not back then off -= Vector3.yAxis * SINK * math.max(0, t * 4 - 3) ^ 2 end
			if off ~= Vector3.zero then double:drift(off) end
		end)
		double:leave()
		if clear then double:fade(0) end
		if own then table.insert(list, own) end -- another one is thrown away with its part
	end)
end

---- Hits

-- What lies over figures for a moment. All of it is done with their outline, a Highlight. looks: what each of them shows now
local looks = setmetatable({}, { __mode = "k" })
local function newLook(outline)
	local before = looks[outline]
	local look = { bright = before and before.bright or -1 }
	if before and before.tween then before.tween:Cancel() end
	if before and before.line then outline.OutlineColor = before.line end
	looks[outline] = look
	return look
end

-- A colour that goes away.
function Effects.tint(outline, color, clear, seconds)
	local look = newLook(outline)
	outline.FillColor, outline.FillTransparency = color, clear
	look.tween = tween(outline, seconds, { FillTransparency = 1 })
end

-- A colour that stays, for somebody who stands in the shade. clear: 1 takes it away. seconds: how long it takes to come, nothing for
-- at once.
function Effects.veil(outline, color, clear, seconds)
	local look = newLook(outline)
	outline.FillColor = color
	if seconds then look.tween = tween(outline, seconds, { FillTransparency = clear }) else outline.FillTransparency = clear end
end

-- How somebody looks who is struck: a dark shape before the light of the blow, with a white line around it for a blink, and then one in
-- the colour of the blow. After that they have their own colours, and only the line burns for a moment: over their body it would look
-- like a dirty veil. They are never bright themselves, or they would look like cut paper. In a quick row of blows, only some of them make
-- a shape: nothing may flicker more than three times a second. glare: another colour that the shape has a little of.
local NIGHT = Color3.fromRGB(40, 15, 70)
local BLINK, HOLD, CALM, FADE = 0.034, 0.085, 0.34, 0.2 -- seconds: of the white line, of the shape, between two of them, of the line
function Effects.struck(outline, color, glare)
	local look, began = newLook(outline), os.clock()
	local line = outline:GetAttribute("Dark") or outline.OutlineColor
	outline:SetAttribute("Dark", line)
	outline.OutlineTransparency = outline:GetAttribute("Clear") or 0
	look.line = line
	local shape = began - look.bright > CALM
	if shape then look.bright = began end
	local burning, dark = color:Lerp(WHITE, 0.3), NIGHT:Lerp(glare or color, 0.05)
	task.spawn(function()
		while looks[outline] == look and outline.Parent do
			local t = os.clock() - began
			local fade = (t - (shape and HOLD or BLINK)) / FADE
			outline.OutlineColor = t < BLINK and WHITE or burning:Lerp(line, math.clamp(fade, 0, 1) ^ 2)
			outline.FillColor = t < BLINK and NIGHT or dark
			outline.FillTransparency = shape and fade < 0 and 0.16 or 1
			if fade >= 1 then return end
			RunService.PreRender:Wait()
		end
	end)
end

-- Thin lines of light that fly off from where a blow lands, back and to all sides, the way they are drawn in comics.
-- way: where the blow goes.
function Effects.spikes(position, way, color, count, reach)
	local place, turn = CFrame.lookAlong(position, way), random:NextNumber(0, math.pi * 2)
	for i = 1, count do
		local angle, back = turn + (i + random:NextNumber(-0.3, 0.3)) / count * math.pi * 2, random:NextNumber(0.25, 0.8)
		local off, length = place:VectorToWorldSpace(Vector3.new(math.cos(angle), math.sin(angle), back)).Unit, reach * random:NextNumber(0.45, 1)
		local part = makePart(CFrame.lookAlong(position + off * length * 0.5, off), Vector3.new(0.12, 0.12, length * 0.6), 0.25)
		part.Material, part.Color, part.Transparency = Enum.Material.Neon, color:Lerp(WHITE, 0.55), 0
		tween(part, 0.2, { CFrame = CFrame.lookAlong(position + off * length * 1.5, off), Size = Vector3.new(0.02, 0.02, length * 0.7) }, Enum.EasingStyle.Cubic)
	end
end

-- What a hit of each element looks like. strength 1 is a basic attack, and size 1 fits whoever is as big as a golem. Everything
-- large stays behind whoever is hit and comes out from there on all sides: how they take the blow is what counts. Only sparks
-- are in front of them.
local HITS = {
	Fire = function(position, info, strength, size)
		Effects.burst(position, "flame", info.color, math.ceil(5 * strength), (0.9 + strength * 0.2) * size, BEHIND)
	end,
	Ice = function(position, info, strength, size)
		Effects.burst(position, "shard", info.color, math.ceil(9 * strength), 0.8 * size, BEHIND)
		Effects.burst(position, "puff", info.color:Lerp(WHITE, 0.5), math.ceil(2 * strength), 0.7 * size, BEHIND)
	end,
	Lightning = function(position, info, strength, size)
		Effects.burst(position, "bolt", info.color, math.ceil(3 * strength), (1 + strength * 0.2) * size, BEHIND)
		if strength >= 1.5 then
			local spot = position + workspace.CurrentCamera.CFrame.LookVector * Vector3.new(3, 0, 3)
			Effects.lightning(spot + Vector3.new(random:NextNumber(-3, 3), 26, 0), spot - Vector3.new(0, 3, 0), info.color)
		end
	end,
	Light = function(position, info, strength, size)
		Effects.burst(position, "sparkle", info.color, math.ceil(5 * strength), 0.9 * size, BEHIND)
		Effects.burst(position, "flash", info.color, 1, (0.5 + strength * 0.12) * size, BEHIND)
	end,
	Void = function(position, info, strength, size)
		Effects.burst(position, "puff", info.deep, math.ceil(2 * strength), 0.7 * size, BEHIND)
		Effects.burst(position, "glow", info.deep, math.ceil(6 * strength), size, BEHIND)
	end,
}

-- What comes out of the ground below a strong hit: around whoever is hit, and drawn behind them.
local ERUPTIONS = {
	Fire = function(_, info, i, ground) -- one ring of them, because each fire has several layers
		if i > 0 then return end
		local fire = Effects.emitter("flame", info.color, 0.9)
		fire.Shape, fire.ShapeStyle, fire.EmissionDirection = Enum.ParticleEmitterShape.Disc, Enum.ParticleEmitterShapeStyle.Surface, Enum.NormalId.Top
		fire.SpreadAngle, fire.ZOffset = Vector2.new(25, 25), 2 * BEHIND
		fire.Parent = makePart(CFrame.new(ground + Vector3.yAxis), Vector3.new(5.6, 0.2, 5.6), 1.6)
		fire.Parent.Name = FIRE
		Effects.blaze(fire, info.color, 0.9, 14)
	end,
	Ice = function(place, info, i) Effects.crystals(place(0), info.color, 3.2 - i % 2 * 1.2, 0.5 + i * 0.03, true) end,
	Lightning = function(place, info) Effects.burst(place(1), "bolt", info.color, 2, 0.8, BEHIND) end,
	Light = function(place, info) Effects.burst(place(1), "sparkle", info.color, 5, 1.1, BEHIND) end,
	Void = function(place, info) Effects.burst(place(1), "puff", info.deep, 2, 0.7, 2 * BEHIND) end,
}

-- colors: of the hero who strikes, if they aren't those of the element. ground: below whoever is hit, if something should
-- come out of it. small: whoever is hit isn't bigger than a human. from: where the blow comes from. colors.star: how much of the
-- star behind them there is, if there has just been light enough.
function Effects.hit(position, element, strength, colors, ground, small, from)
	local info = colors or Elements[element]
	local own = info.sparks -- of a move: (position, colors, strength, size), instead of what usually comes out of whoever is hit
	local sparks = own or HITS[element]
	sparks(position, info, small and strength * 0.6 or strength, small and 0.6 or 1)
	-- For a blink a star stands behind them, so large that its points come out on all sides
	local size, back = (0.85 + strength * 0.15) * (small and 0.52 or 1) * (info.star or 1), small and -1.4 or BEHIND
	Effects.burst(position, "impact", darker(info.color), 1, size * 1.16, back - 0.4)
	Effects.burst(position, "impact", info.color, 1, size, back)
	Effects.burst(position, "impact", hotter(info.color, 0.9), 1, size * 0.7, back + 0.3)
	local way = from and (position - from) * Vector3.new(1, 0.4, 1) or -workspace.CurrentCamera.CFrame.LookVector
	way = way.Magnitude > 0.1 and way.Unit or Vector3.yAxis
	Effects.spikes(position - way * (small and 0.7 or 1.9), way, info.color, math.floor(5 + 2 * strength), (2.2 + strength * 0.7) * (small and 0.6 or 1))
	Effects.burst(position - way, "sparkle", info.color, math.ceil(5 * strength), 0.4)
	if element ~= "Fire" then Effects.burst(position - way, "ember", info.color, math.min(MOST, math.ceil(8 * strength)), small and 0.7 or 0.9) end
	Effects.light(position, info.color, 0.8 * strength, 14 + 4 * strength, 0.35)
	if ground and strength > 1 and not small and not own then
		local turn = random:NextNumber(0, math.pi * 2)
		for i = 0, 4 do
			local angle = turn + i / 5 * math.pi * 2
			ERUPTIONS[element](function(height) return ground + Vector3.new(math.cos(angle) * 2.8, height, math.sin(angle) * 2.8) end, info, i, ground)
		end
	end
end

return Effects
