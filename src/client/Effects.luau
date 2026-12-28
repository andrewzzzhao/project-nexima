-- Drawn effects for battles, ultimates and wishes. They exist only on this player's screen and remove themselves.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Elements = require(Shared.Data.Elements)
local Images = require(Shared.Data.Images)
local Props = Shared.Models.Props

local Effects = { pace = 1 } -- pace: how fast time passes for what Effects.animate moves

local WHITE = Color3.new(1, 1, 1)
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

-- How far around itself something bright hides whoever is behind it, in studs, and how long. Outlines are drawn over everything
-- that is see-through, so they have to go for so long. Effects.covered(position, reach, seconds) is set by whoever shows figures.
local COVERS = { star = { 3.4, 0.2 }, flash = { 3.6, 0.2 }, impact = { 3, 0.15 } }

-- For some seconds time passes slower for all light and all sparks that are there now. The flash of a blow is over as fast as
-- ever, or it would hide what it has done.
function Effects.slow(rate, seconds)
	local slowed = {}
	for _, item in folder and folder:GetDescendants() or {} do
		if item:IsA("ParticleEmitter") and not COVERS[item.Name] then table.insert(slowed, item) end
	end
	local function set(pace)
		Effects.pace = pace
		for _, emitter in slowed do emitter.TimeScale = pace end
	end
	set(rate)
	task.delay(seconds, set, 1)
end

---- Scenery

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
	if solid then part.Transparency, part.Material, part.Color = 0, Enum.Material.Neon, top:Lerp(bottom, 0.4):Lerp(Color3.new(), 0.35) end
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
	shard = { Texture = Images.shard, Brightness = 1.4, LightEmission = 0.1, Size = sequence({ 0, 1.7 }, { 0.7, 1.2 }, { 1, 0 }), Lifetime = range(0.4, 0.9), Speed = range(14, 34), Drag = 3, Acceleration = Vector3.new(0, -34, 0), Orientation = Enum.ParticleOrientation.VelocityParallel },
	bolt = { Texture = Images.bolt, Brightness = 1.35, LightEmission = 0.25, Size = sequence({ 0, 3.4 }, { 1, 4.2 }), Lifetime = range(0.1, 0.26), Speed = range(0, 4), Rotation = range(0, 360), FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random, FlipbookStartRandom = true, FlipbookFramerate = range(12, 16) },
	puff = { Texture = Images.smoke, FlipbookLayout = FILM, FlipbookMode = ONCE, Brightness = 1, LightEmission = 0, Size = sequence({ 0, 1.2, 0.3 }, { 0.4, 2.9, 0.8 }, { 1, 3.7, 1 }), Transparency = sequence({ 0, 0.15 }, { 0.4, 0.35 }, { 1, 0.9 }), Lifetime = range(0.4, 0.85), Speed = range(6, 15), Drag = 5, Rotation = range(-35, 35), RotSpeed = range(-25, 25), ZOffset = -1.5 },
	wisp = { Texture = Images.smoke, FlipbookLayout = FILM, FlipbookMode = ONCE, Brightness = 1, LightEmission = 0, Size = sequence({ 0, 1.6, 0.4 }, { 0.5, 3.4, 0.8 }, { 1, 2.6, 0.8 }), Transparency = sequence({ 0, 0.2 }, { 0.4, 0.4 }, { 1, 1 }), Lifetime = range(0.4, 0.75), Speed = range(1, 4), Drag = 1.5, Acceleration = Vector3.new(0, 20, 0), Rotation = range(-60, 60), RotSpeed = range(-70, 70), ZOffset = -1.5 },
	impact = { Texture = Images.impact, FlipbookLayout = FILM, FlipbookMode = ONCE, Brightness = 1.25, LightEmission = 0.15, Size = sequence({ 0, 8 }, { 0.3, 10 }, { 1, 11.5 }), Lifetime = range(0.27, 0.27), Speed = range(0, 0), Rotation = range(0, 360), ZOffset = 2.6 },
	star = { Texture = Images.sparkle, Brightness = 2, LightEmission = 0.5, Size = sequence({ 0, 2 }, { 0.25, 13 }, { 1, 0 }), Lifetime = range(0.24, 0.28), Speed = range(0, 0), Rotation = range(-20, 20), RotSpeed = range(-120, 120), ZOffset = 2 },
	firework = { Texture = Images.sparkle, Brightness = 1.7, LightEmission = 0.25, Size = sequence({ 0, 1.2 }, { 0.3, 2.4 }, { 1, 0 }), Lifetime = range(0.6, 1), Speed = range(20, 30), Drag = 3, Acceleration = Vector3.new(0, -7, 0), RotSpeed = range(-120, 120) },
	starlet = { Texture = Images.starlet, Brightness = 1.5, LightEmission = 0.2, Size = sequence({ 0, 0.2 }, { 0.15, 0.85 }, { 0.7, 0.65 }, { 1, 0 }), Lifetime = range(0.6, 1.1), Speed = range(12, 30), Drag = 3, Acceleration = Vector3.new(0, -20, 0), Rotation = range(0, 360), RotSpeed = range(-260, 260) },
	petal = { Texture = Images.Petal, Brightness = 1.2, LightEmission = 0, Size = sequence({ 0, 0.3 }, { 0.2, 0.42 }, { 1, 0.42 }), Transparency = sequence({ 0, 0 }, { 0.7, 0 }, { 1, 1 }), Lifetime = range(1.4, 2.4), Speed = range(1.5, 4), Drag = 1, Acceleration = Vector3.new(0.6, 0.8, 0), Rotation = range(0, 360), RotSpeed = range(-120, 120) },
	flash = { Texture = Images.glow, Brightness = 1.2, LightEmission = 0.3, Size = sequence({ 0, 3 }, { 0.3, 9 }, { 1, 10 }), Transparency = sequence({ 0, 0.35 }, { 1, 1 }), Lifetime = range(0.25, 0.3), Speed = range(0, 0), ZOffset = 1 },
}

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
	else
		emitter.Color = ColorSequence.new((kind == "puff" or kind == "wisp" or kind == "firework" or kind == "impact") and color or color:Lerp(WHITE, 0.35), color)
	end
	if scale and scale ~= 1 then
		local points = {}
		for _, point in emitter.Size.Keypoints do table.insert(points, NumberSequenceKeypoint.new(point.Time, point.Value * scale, point.Envelope * scale)) end
		emitter.Size = NumberSequence.new(points)
		emitter.Speed = range(emitter.Speed.Min * scale, emitter.Speed.Max * scale)
	end
	return emitter
end

local BEHIND = -2.6 -- see nearer below: behind somebody who is as big as a golem

-- nearer: how many studs it is drawn nearer to the camera than it is. With less than 0 it stays behind whoever stands there.
function Effects.burst(position, kind, color, count, scale, nearer)
	local part = makePart(CFrame.new(position), Vector3.one, 1.6)
	local emitter = Effects.emitter(kind, color, scale)
	emitter.ZOffset = nearer or emitter.ZOffset
	emitter.Parent = part
	if kind == "flame" and count > 1 then -- not all of them the same
		local other = emitter:Clone()
		other.Texture = Images.flames2
		other.Parent = part
		other:Emit(count // 2)
		count -= count // 2
	end
	emitter:Emit(count)
	local cover = COVERS[kind]
	if cover and Effects.covered then Effects.covered(position, math.max(1.8, cover[1] * (scale or 1)), cover[2]) end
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
		fire:Emit(math.floor(reach * 1.5))
		task.delay(seconds, function() fire.Enabled = false end)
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
end

---- Beams, bolts and falling things

-- A column of light on a spot. glow (0 to 1) can be high in dark scenes; by day it would wash out to white.
function Effects.pillar(ground, color, width, height, seconds, glow)
	local part = makePart(CFrame.new(ground), Vector3.one, seconds + 0.1)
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
-- how wide its far end is, as a share. Returns the corners on its way.
local function bolt(from, to, color, width, seconds, ending)
	local length = (to - from).Magnitude
	local steps = math.max(3, math.floor(length / 3))
	local corners = { from }
	for i = 1, steps do
		local point = i == steps and to or from:Lerp(to, i / steps) + random:NextUnitVector() * math.min(1.5, length * 0.07)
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
		fire.Rate, fire.Enabled = kind == "flame" and 130 or 40, true
		fire.Parent = ball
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
	task.wait(seconds)
	fire.Enabled = false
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

-- Leaves nothing on the copy of a mesh but its bones, turned the way they are now.
local function keepBones(copy, original)
	for _, item in copy:GetChildren() do
		local bone = item:IsA("Bone") and original:FindFirstChild(item.Name)
		if bone then
			item.Transform = bone.Transform
			keepBones(item, bone)
		else
			item:Destroy()
		end
	end
end

-- Leaves a flat shape of a model behind, in one color, that fades where it is now, for dashes. With shift it drifts so many
-- studs away, and back (in studs) is where it begins, for models that haven't moved away from there yet.
function Effects.afterimage(model, color, seconds, shift, back)
	local holder = makePart(CFrame.new(), Vector3.one, seconds + 0.1)
	local copies = Instance.new("Model")
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local copy
			if part:FindFirstChildOfClass("FaceControls") then -- without its skin it would be a mask with holes for the eyes
				copy = Instance.new("Part")
				copy.Shape, copy.Size, copy.CFrame = Enum.PartType.Ball, part.Size * 0.94, part.CFrame
			else
				copy = part:Clone()
				keepBones(copy, part)
				if copy:IsA("MeshPart") then copy.TextureID = "" end
			end
			copy.Anchored, copy.CanCollide, copy.CanQuery, copy.CastShadow = true, false, false, false
			copy.Material, copy.Color, copy.Transparency = Enum.Material.SmoothPlastic, color, 0.96 -- the Highlight is what is seen of it
			copy.Position += back or Vector3.zero
			copy.Parent = copies
			if shift then tween(copy, seconds, { Position = copy.Position + shift }) end
		end
	end
	local shape = Instance.new("Highlight")
	shape.FillColor, shape.FillTransparency, shape.OutlineTransparency = color, 0.4, 1
	shape.DepthMode = Enum.HighlightDepthMode.Occluded
	shape.Parent = copies
	copies.Parent = holder
	tween(shape, seconds, { FillTransparency = 1 })
end

---- Hits

-- Bright lines that shoot out of a hit, the way they are drawn in comics.
function Effects.spikes(position, color, count, reach)
	for _ = 1, count do
		local way, length = random:NextUnitVector(), reach * random:NextNumber(0.35, 0.8)
		local part = makePart(CFrame.lookAlong(position + way * reach * 0.25, way), Vector3.new(0.13, 0.13, length * 0.5), 0.35)
		part.Material, part.Color, part.Transparency = Enum.Material.Neon, color:Lerp(WHITE, 0.55), 0
		tween(part, 0.32, { CFrame = CFrame.lookAlong(position + way * reach, way), Size = Vector3.new(0.02, 0.02, length) }, Enum.EasingStyle.Quint)
	end
end

-- What a hit of each element looks like. strength 1 is a basic attack, and size 1 fits whoever is as big as a golem. Fire, smoke
-- and glow stay behind whoever is hit, and come out from there on all sides: how they take the blow is what counts.
local HITS = {
	Fire = function(position, info, strength, size)
		Effects.burst(position, "flame", info.color, math.ceil(5 * strength), (0.9 + strength * 0.2) * size, BEHIND)
		Effects.burst(position, "sparkle", info.color, math.ceil(7 * strength), 0.8 * size)
	end,
	Ice = function(position, info, strength, size)
		Effects.burst(position, "shard", info.color, math.ceil(9 * strength), 0.8 * size)
		Effects.burst(position, "puff", info.color:Lerp(WHITE, 0.5), math.ceil(2 * strength), 0.7 * size, BEHIND)
	end,
	Lightning = function(position, info, strength, size)
		Effects.burst(position, "bolt", info.color, math.ceil(3 * strength), (0.8 + strength * 0.2) * size)
		Effects.burst(position, "sparkle", info.color, math.ceil(7 * strength), 0.8 * size)
		if strength >= 1.5 then Effects.lightning(position + Vector3.new(random:NextNumber(-3, 3), 26, 0), position - Vector3.new(0, 3, 0), info.color) end
	end,
	Light = function(position, info, strength, size)
		Effects.burst(position, "sparkle", info.color, math.ceil(9 * strength), 0.9 * size)
		Effects.burst(position, "flash", info.color, 1, (0.5 + strength * 0.12) * size, BEHIND)
	end,
	Void = function(position, info, strength, size)
		Effects.burst(position, "puff", info.deep, math.ceil(2 * strength), 0.7 * size, BEHIND)
		Effects.burst(position, "glow", info.deep, math.ceil(6 * strength), size, BEHIND)
		Effects.burst(position, "sparkle", info.color, math.ceil(5 * strength), 0.8 * size)
	end,
}

-- What comes out of the ground below a strong hit: around whoever is hit, and drawn behind them.
local ERUPTIONS = {
	Fire = function(place, info) Effects.burst(place(1), "flame", info.color, 3, 0.9, 2 * BEHIND) end,
	Ice = function(place, info, i) Effects.crystals(place(0), info.color, 3.2 - i % 2 * 1.2, 0.5 + i * 0.03, true) end,
	Lightning = function(place, info) Effects.burst(place(1), "bolt", info.color, 2, 0.8, BEHIND) end,
	Light = function(place, info) Effects.burst(place(1), "sparkle", info.color, 5, 1.1, BEHIND) end,
	Void = function(place, info) Effects.burst(place(1), "puff", info.deep, 2, 0.7, 2 * BEHIND) end,
}

-- colors: of the hero who strikes, if they aren't those of the element. ground: below whoever is hit, if something should
-- come out of it. small: whoever is hit isn't bigger than a human, and has to be seen behind it.
function Effects.hit(position, element, strength, colors, ground, small)
	local info = colors or Elements[element]
	HITS[element](position, info, small and strength * 0.6 or strength, small and 0.6 or 1)
	local size = (0.5 + strength * 0.2) * (small and 0.5 or 1)
	Effects.burst(position, "impact", info.color, 1, size)
	Effects.burst(position, "impact", hotter(info.color, 0.9), 1, size * 0.66, 2.8)
	if strength > 1 then Effects.spikes(position, info.color, math.floor(3 * strength), 3 + 1.8 * strength) end
	Effects.light(position, info.color, 0.8 * strength, 14 + 4 * strength, 0.35)
	if ground and strength > 1 and not small then
		local turn = random:NextNumber(0, math.pi * 2)
		for i = 0, 4 do
			local angle = turn + i / 5 * math.pi * 2
			ERUPTIONS[element](function(height) return ground + Vector3.new(math.cos(angle) * 2.8, height, math.sin(angle) * 2.8) end, info, i)
		end
	end
end

return Effects
