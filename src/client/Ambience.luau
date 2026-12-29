-- What makes a place feel alive: glowing lamps, glinting crystals, motes of light and drifting clouds. Petals are in Petals.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Effects = require(script.Parent.Effects)
local UIKit = require(script.Parent.UIKit)

local Ambience = {}

local new = UIKit.new
local LAMPLIGHT, ICE = Color3.fromRGB(255, 214, 150), Color3.fromRGB(170, 235, 255)
local LANTERN = Vector3.new(0.435, 0.3, 0) -- where the star lanterns hang on the lamp's model, as a share of its size
local random = Random.new()

local function sequence(...)
	local points = {}
	for _, point in { ... } do table.insert(points, NumberSequenceKeypoint.new(point[1], point[2])) end
	return NumberSequence.new(points)
end

local function forever(thing, seconds, style, back, goal)
	local tween = TweenService:Create(thing, TweenInfo.new(seconds, style, Enum.EasingDirection.InOut, -1, back), goal)
	thing.Destroying:Once(function() tween:Cancel() end)
	tween:Play()
end

-- Goes back and forth between how something is now and a goal, until it is removed.
function Ambience.breathe(thing, seconds, goal)
	forever(thing, seconds, Enum.EasingStyle.Sine, true, goal)
end

-- Turns a picture round and round, until it is removed. seconds is the time for one turn. A negative one turns it left.
function Ambience.spin(picture, seconds)
	forever(picture, math.abs(seconds), Enum.EasingStyle.Linear, false, { Rotation = picture.Rotation + math.sign(seconds) * 360 })
end

-- Lets a tiled picture on a part slide on by u and v studs, again and again. It never jumps if they are whole tiles.
function Ambience.drift(texture, seconds, u, v)
	forever(texture, seconds, Enum.EasingStyle.Linear, false, { OffsetStudsU = texture.OffsetStudsU + u, OffsetStudsV = texture.OffsetStudsV + v })
end

-- Lets a cloud or a floating island sway through the air. seconds is the time for one way.
function Ambience.sway(part, offset, seconds)
	Ambience.breathe(part, seconds, { CFrame = part.CFrame + offset })
end

-- A soft glow around a point on a part. size is in studs. strength 1 is as bright as a lamp. Returns its picture.
function Ambience.glow(part, offset, size, color, strength)
	local point = new("Attachment", { Name = "Glow", Position = offset }, part)
	local gui = new("BillboardGui", { Size = UDim2.fromScale(size, size), StudsOffset = Vector3.new(0, 0, size * 0.25), LightInfluence = 0, Brightness = 1.4, MaxDistance = 300 }, point)
	local picture = UIKit.image(gui, { Image = Images.glow, ImageColor3 = color, ImageTransparency = 1 - 0.88 * strength, Size = UDim2.fromScale(1, 1) })
	Ambience.breathe(picture, random:NextNumber(1.6, 2.8), { ImageTransparency = 1 - 0.55 * strength })
	return picture
end

-- Lets the two lanterns of a star lamp glow.
function Ambience.lamp(lamp)
	for side = -1, 1, 2 do
		Ambience.glow(lamp, lamp.Size * LANTERN * Vector3.new(side, 1, 1), lamp.Size.Y * 0.36, LAMPLIGHT, 1)
	end
end

-- A string of little lights that hangs between two places, some studs deep in the middle.
local BULBS = { Color3.fromRGB(255, 226, 170), Color3.fromRGB(255, 190, 222), Color3.fromRGB(196, 222, 255) }
function Ambience.garland(parent, from, to, sag)
	local way, drop, up = to - from, Vector3.new(0, -4 * sag, 0), Vector3.yAxis
	local holder = new("Part", { Name = "Garland", Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, Transparency = 1, Size = Vector3.one, CFrame = CFrame.new(from) }, parent)
	local function hook(place, slope) return new("Attachment", { CFrame = CFrame.fromMatrix(place, slope.Unit, slope:Cross(up).Unit) }, holder) end
	new("Beam", {
		Attachment0 = hook(Vector3.zero, way + drop), Attachment1 = hook(way, way - drop), CurveSize0 = (way + drop).Magnitude / 3, CurveSize1 = (way - drop).Magnitude / 3,
		Width0 = 0.07, Width1 = 0.07, Segments = 16, FaceCamera = true, Color = ColorSequence.new(Color3.fromRGB(86, 70, 120)), LightInfluence = 0.4,
	}, holder)
	local count = math.round(way.Magnitude / 3.4)
	for i = 1, count - 1 do
		local share = i / count
		new("Part", {
			Name = "Bulb", Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Color = BULBS[i % #BULBS + 1], Size = Vector3.one * 0.34, Position = from + way * share + drop * share * (1 - share) - up * 0.16,
			Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false,
		}, holder)
	end
end

-- Lets a group of crystals glint, and light up the ground around it.
function Ambience.crystals(crystals)
	new("ParticleEmitter", {
		Texture = Images.sparkle, Color = ColorSequence.new(ICE), LightEmission = 0.6, LightInfluence = 0, Brightness = 2, ZOffset = 1.5,
		Rate = 1.8, Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(0), RotSpeed = NumberRange.new(-60, 60),
		Size = sequence({ 0, 0 }, { 0.5, crystals.Size.Y * 0.2 }, { 1, 0 }),
	}, crystals)
	new("PointLight", { Color = ICE, Brightness = 0.9, Range = crystals.Size.Y * 1.6 }, crystals)
end

-- A shaft of light that falls from one place to another.
function Ambience.shaft(from, to, width, color)
	local part = Effects.makePart(CFrame.new(from), Vector3.one)
	local top, bottom = new("Attachment", {}, part), new("Attachment", { Position = to - from }, part)
	local beam = new("Beam", {
		Attachment0 = top, Attachment1 = bottom, FaceCamera = true, Texture = Images.glow, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0,
		Width0 = width * 0.7, Width1 = width, Color = ColorSequence.new(color), LightEmission = 0.4, LightInfluence = 0, Transparency = NumberSequence.new(0.72),
	}, part)
	Ambience.breathe(beam, random:NextNumber(4, 7), { Width0 = width * 0.4, Width1 = width * 0.7 })
	return part
end

-- Motes of light that rise slowly in a space. Returns the part they come from, and their emitter.
function Ambience.motes(cframe, size, color, rate)
	local space = Effects.makePart(cframe, size)
	local motes = new("ParticleEmitter", {
		Texture = Images.glow, Color = ColorSequence.new(color), LightEmission = 0.6, LightInfluence = 0, Brightness = 1.6,
		Rate = rate, Lifetime = NumberRange.new(4, 8), Speed = NumberRange.new(0.3, 1.1), SpreadAngle = Vector2.new(50, 50),
		Size = sequence({ 0, 0 }, { 0.2, 0.34 }, { 0.5, 0.2 }, { 0.8, 0.34 }, { 1, 0 }),
	}, space)
	return space, motes
end

return Ambience
