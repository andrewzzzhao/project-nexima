-- Drawn effects for battles, ultimates and wishes. They exist only on this player's screen and remove themselves.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Elements = require(Shared.Data.Elements)
local Images = require(Shared.Data.Images)
local Props = Shared.Models.Props

local Effects = {}

local WHITE = Color3.new(1, 1, 1)
local FLAT = CFrame.Angles(math.pi / 2, 0, 0) -- lays a picture on the ground
local random = Random.new()

function Effects.tween(instance, seconds, goal, style, direction, wait)
	local tween = TweenService:Create(instance, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out, 0, false, wait or 0), goal)
	tween:Play()
	return tween
end
local tween = Effects.tween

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

---- Scenery

-- Puts one of the props into a place, standing on a position. height is in studs, and stretch makes it wider.
function Effects.prop(parent, name, position, height, turn, stretch)
	local prop = Props[name]:Clone()
	local scale = height / prop.Size.Y
	prop.Size *= stretch and Vector3.new(scale * stretch, scale, scale * stretch) or scale
	prop.PivotOffset = CFrame.new(0, -prop.Size.Y / 2, 0)
	prop.Anchored, prop.CanCollide, prop.CanTouch, prop.CanQuery = true, false, false, false
	prop:PivotTo(CFrame.new(position) * CFrame.Angles(0, math.rad(turn or 0), 0))
	prop.Parent = parent
	return prop
end

-- A wall of colour behind a set, seen from the side it faces. Returns it and the frame that pictures can go on.
function Effects.wall(cframe, width, height, top, bottom)
	local part = makePart(cframe, Vector3.new(width, height, 1))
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
local function sequence(...)
	local points = {}
	for _, point in { ... } do table.insert(points, NumberSequenceKeypoint.new(point[1], point[2])) end
	return NumberSequence.new(points)
end

-- LightEmission near 1 adds light like a flame does, but on a bright sky that washes out to white, so most stay lower.
local PARTICLES = {
	sparkle = { Texture = Images.sparkle, Brightness = 2.2, LightEmission = 0.8, Size = sequence({ 0, 1.9 }, { 1, 0 }), Lifetime = range(0.35, 0.9), Speed = range(8, 24), Drag = 4, RotSpeed = range(-90, 90) },
	glow = { Texture = Images.glow, Brightness = 1.4, LightEmission = 0.5, Size = sequence({ 0, 1.1 }, { 1, 0 }), Lifetime = range(0.5, 1.2), Speed = range(3, 12), Drag = 3, Acceleration = Vector3.new(0, 6, 0) },
	flame = { Texture = Images.flame, Brightness = 1.3, LightEmission = 0.2, Size = sequence({ 0, 1 }, { 0.25, 3 }, { 1, 0 }), Lifetime = range(0.35, 0.75), Speed = range(6, 18), Drag = 3, Acceleration = Vector3.new(0, 22, 0), Rotation = range(-25, 25) },
	shard = { Texture = Images.shard, Brightness = 1.4, LightEmission = 0.1, Size = sequence({ 0, 1.7 }, { 0.7, 1.2 }, { 1, 0 }), Lifetime = range(0.4, 0.9), Speed = range(14, 34), Drag = 3, Acceleration = Vector3.new(0, -34, 0), Orientation = Enum.ParticleOrientation.VelocityParallel },
	bolt = { Texture = Images.bolt, Brightness = 3, LightEmission = 0.6, Size = sequence({ 0, 4 }, { 1, 5 }), Lifetime = range(0.08, 0.24), Speed = range(0, 4), Rotation = range(0, 360) },
	puff = { Texture = Images.puff, Brightness = 1, LightEmission = 0, Size = sequence({ 0, 1.4 }, { 1, 5 }), Transparency = sequence({ 0, 0.1 }, { 0.5, 0.35 }, { 1, 1 }), Lifetime = range(0.5, 1.1), Speed = range(8, 20), Drag = 5, Rotation = range(-20, 20), RotSpeed = range(-40, 40) },
	star = { Texture = Images.sparkle, Brightness = 3, LightEmission = 0.8, Size = sequence({ 0, 2 }, { 0.25, 13 }, { 1, 0 }), Lifetime = range(0.24, 0.28), Speed = range(0, 0), Rotation = range(-20, 20), RotSpeed = range(-120, 120), ZOffset = 2 },
	firework = { Texture = Images.sparkle, Brightness = 1.7, LightEmission = 0.25, Size = sequence({ 0, 1.2 }, { 0.3, 2.4 }, { 1, 0 }), Lifetime = range(0.6, 1), Speed = range(20, 30), Drag = 3, Acceleration = Vector3.new(0, -7, 0), RotSpeed = range(-120, 120) },
	flash = { Texture = Images.glow, Brightness = 1.2, LightEmission = 0.3, Size = sequence({ 0, 3 }, { 0.3, 9 }, { 1, 10 }), Transparency = sequence({ 0, 0.35 }, { 1, 1 }), Lifetime = range(0.25, 0.3), Speed = range(0, 0), ZOffset = 1 },
}

-- An emitter that isn't running yet. scale multiplies its size and speed.
function Effects.emitter(kind, color, scale)
	local emitter = Instance.new("ParticleEmitter")
	emitter.LightInfluence = 0
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Enabled = false
	for key, value in PARTICLES[kind] do emitter[key] = value end
	emitter.Color = ColorSequence.new((kind == "puff" or kind == "firework") and color or color:Lerp(WHITE, 0.35), color)
	if scale and scale ~= 1 then
		local points = {}
		for _, point in emitter.Size.Keypoints do table.insert(points, NumberSequenceKeypoint.new(point.Time, point.Value * scale)) end
		emitter.Size = NumberSequence.new(points)
		emitter.Speed = range(emitter.Speed.Min * scale, emitter.Speed.Max * scale)
	end
	return emitter
end

function Effects.burst(position, kind, color, count, scale)
	local part = makePart(CFrame.new(position), Vector3.one, 1.6)
	local emitter = Effects.emitter(kind, color, scale)
	emitter.Parent = part
	emitter:Emit(count)
end

-- A flash of light that fades.
function Effects.light(position, color, brightness, reach, seconds)
	local part = makePart(CFrame.new(position), Vector3.one, seconds + 0.1)
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range = color, brightness, reach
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

-- A jagged bolt that flickers for a moment.
function Effects.lightning(from, to, color, width)
	width = width or 0.45
	local length = (to - from).Magnitude
	local steps = math.max(4, math.floor(length / 3.5))
	for flicker = 0, 2 do
		task.delay(flicker * 0.055, function()
			local last = from
			for i = 1, steps do
				local point = i == steps and to or from:Lerp(to, i / steps) + random:NextUnitVector() * length * 0.05
				local size = Vector3.new(width, width, (point - last).Magnitude + width * 0.4)
				local part = makePart(CFrame.lookAt((last + point) / 2, point), size, 0.22)
				part.Material = Enum.Material.Neon
				part.Color = color:Lerp(WHITE, flicker == 0 and 0.45 or 0.1)
				part.Transparency = 0
				tween(part, 0.18, { Size = Vector3.new(0.03, 0.03, size.Z), Transparency = 1 }, nil, Enum.EasingDirection.In)
				last = point
			end
		end)
	end
	Effects.light(to, color, 2, 18, 0.3)
end

-- A ball of fire hanging in the air, growing to its size over some seconds. Destroy it when it has done its job.
function Effects.fireball(position, color, deep, size, seconds)
	local ball = makePart(CFrame.new(position), Vector3.one * 2)
	ball.Shape, ball.Material, ball.Color, ball.Transparency = Enum.PartType.Ball, Enum.Material.Neon, deep:Lerp(color, 0.6), 0
	tween(ball, seconds, { Size = Vector3.one * size }, Enum.EasingStyle.Back)
	local halo = Effects.picture(CFrame.lookAt(position, workspace.CurrentCamera.CFrame.Position), size * 2.2, Images.glow, color, 1.3)
	halo.Parent = ball
	for _, kind in { "flame", "sparkle" } do
		local fire = Effects.emitter(kind, color, size * 0.15)
		fire.Shape, fire.ShapeStyle, fire.ShapeInOut = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeStyle.Surface, Enum.ParticleEmitterShapeInOut.Outward
		fire.Rate, fire.Enabled = kind == "flame" and 130 or 40, true
		fire.Parent = ball
	end
	return ball
end

-- A bright point with a tail, flying from one place to another. Returns it.
function Effects.star(from, to, color, size, seconds, style)
	local ball = makePart(CFrame.new(from), Vector3.one * size, seconds + 0.7)
	ball.Shape = Enum.PartType.Ball
	ball.Material = Enum.Material.Neon
	ball.Color = color
	ball.Transparency = 0
	local a0, a1 = Instance.new("Attachment", ball), Instance.new("Attachment", ball)
	a0.Position, a1.Position = Vector3.new(0, size * 0.48, 0), Vector3.new(0, -size * 0.48, 0)
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Color = ColorSequence.new(color:Lerp(WHITE, 0.3), color)
	trail.LightEmission, trail.LightInfluence, trail.Brightness = 0.6, 0, 1.6
	trail.Transparency = NumberSequence.new(0.1, 1)
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Lifetime = 0.45
	trail.FaceCamera = true
	trail.Parent = ball
	tween(ball, seconds, { Position = to }, style or Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	return ball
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
	-- A wide tail with a thin bright one inside. They begin at the end of the arrow, so that they don't hide it
	local way, tails = (to - from).Magnitude, {}
	for i, layer in { { 1.1, 15, color:Lerp(WHITE, 0.15), 0.3 }, { 0.4, 11, color:Lerp(WHITE, 0.8), 0 } } do
		local reach = math.min(layer[2] * scale, way * 0.8)
		tails[i] = Effects.tail(arrow, Vector3.zAxis * arrow.Size.Z * 0.42, Vector3.zAxis * reach, layer[1] * scale, layer[3], layer[4], seconds * reach / way)
	end
	tween(arrow, seconds, { Position = to }, style or Enum.EasingStyle.Linear)
	task.delay(seconds, function()
		arrow.Transparency = 1
		for _, beam in tails do -- they run into the target
			tween(beam, 0.25, { Width0 = 0, Width1 = 0 })
			for _, last in { beam.Attachment0, beam.Attachment1 } do tween(last, 0.25, { Position = Vector3.zero }) end
		end
	end)
	return arrow
end

-- A burning ball with a tail. Waits until it lands.
function Effects.meteor(from, to, color, size, seconds)
	local ball = Effects.star(from, to, color, size, seconds)
	local fire = Effects.emitter("flame", color, size * 0.35)
	fire.Rate, fire.Enabled = 70, true
	fire.Parent = ball
	task.wait(seconds)
	ball.Transparency = 1
	fire.Enabled = false
end

-- Ice that bursts out of the ground, stands for a while and shatters.
function Effects.crystals(position, color, height, seconds)
	local crystal = Props.Crystals:Clone()
	local full = crystal.Size * (height / crystal.Size.Y)
	local up = CFrame.new(position) * CFrame.Angles(0, random:NextNumber(0, math.pi * 2), 0)
	crystal.CanCollide, crystal.CanQuery = false, false
	crystal.Size = full * 0.2
	crystal.CFrame = up
	crystal.Parent = makePart(CFrame.new(position), Vector3.one, seconds + 0.2)
	tween(crystal, 0.28, { Size = full, CFrame = up * CFrame.new(0, height * 0.22, 0) }, Enum.EasingStyle.Back) -- the rocky base stays underground
	Effects.burst(position, "puff", color:Lerp(WHITE, 0.6), 6, 0.8)
	task.delay(seconds, function()
		crystal.Transparency = 1
		Effects.burst(position + Vector3.new(0, height * 0.4, 0), "shard", color, 14)
	end)
end

-- Leaves a fading coloured copy of a model where it is now, for dashes.
function Effects.afterimage(model, color, seconds)
	local holder = makePart(CFrame.new(), Vector3.one, seconds + 0.1)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local copy = part:Clone()
			copy:ClearAllChildren()
			if copy:IsA("MeshPart") then copy.TextureID = "" end
			copy.Anchored, copy.CanCollide, copy.CanQuery, copy.CastShadow = true, false, false, false
			copy.Material = Enum.Material.Neon
			copy.Color = color
			copy.Transparency = 0.45
			copy.Parent = holder
			tween(copy, seconds, { Transparency = 1 })
		end
	end
end

---- Hits

-- What a hit of each element looks like. strength 1 is a basic attack.
local HITS = {
	Fire = function(position, info, strength)
		Effects.burst(position, "flame", info.color, math.ceil(6 * strength), 0.7 + strength * 0.2)
		Effects.burst(position, "sparkle", info.color, math.ceil(10 * strength))
	end,
	Ice = function(position, info, strength)
		Effects.burst(position, "shard", info.color, math.ceil(12 * strength))
		Effects.burst(position, "puff", info.color:Lerp(WHITE, 0.5), math.ceil(4 * strength), 0.7)
	end,
	Lightning = function(position, info, strength)
		Effects.burst(position, "bolt", info.color, math.ceil(5 * strength), 1 + strength * 0.2)
		Effects.burst(position, "sparkle", info.color, math.ceil(10 * strength))
		if strength >= 1.5 then Effects.lightning(position + Vector3.new(random:NextNumber(-3, 3), 26, 0), position - Vector3.new(0, 3, 0), info.color) end
	end,
	Light = function(position, info, strength)
		Effects.burst(position, "sparkle", info.color, math.ceil(14 * strength))
		Effects.burst(position, "flash", info.color, 1, 0.5 + strength * 0.15)
	end,
	Void = function(position, info, strength)
		Effects.burst(position, "puff", info.deep, math.ceil(4 * strength), 0.6)
		Effects.burst(position, "glow", info.deep, math.ceil(7 * strength))
		Effects.burst(position, "sparkle", info.color, math.ceil(7 * strength))
	end,
}

-- colors: of the hero who strikes, if they aren't those of the element
function Effects.hit(position, element, strength, colors)
	local info = colors or Elements[element]
	HITS[element](position, info, strength)
	Effects.burst(position, "star", info.color, 1, 0.55 + strength * 0.25)
	Effects.light(position, info.color, 0.8 * strength, 14 + 4 * strength, 0.35)
end

return Effects
