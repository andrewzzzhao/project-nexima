-- The stage among the stars where heroes are shown big in the team menu. They stand in its middle and face -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Ambience = require(script.Parent.Ambience)
local Effects = require(script.Parent.Effects)
local UIKit = require(script.Parent.UIKit)

local HeroStage = {}
HeroStage.__index = HeroStage

local new, image, v3 = UIKit.new, UIKit.image, Vector3.new
local WHITE = UIKit.WHITE
local NIGHT, FLOOR, RIM = Color3.fromRGB(66, 46, 150), Color3.fromRGB(34, 28, 92), Color3.fromRGB(236, 205, 160)
local LAMP, BRIGHT = Color3.fromRGB(255, 226, 198), 1 -- in front of the hero, and how bright it is
local BEHIND = 3.2 -- how bright the two lamps at the back are
local CHEST = v3(0, 3.5, 0)
local FAR = 70 -- how far behind the hero the sky is
local WIDTH, HEIGHT, MIDDLE = 560, 300, 0.74 -- of the sky, and how far down in it the wheel is
local CENTER = Vector2.new(0.5, 0.5)
local random = Random.new()

local function cylinder(parent, position, radius, color)
	local part = Effects.makePart(CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2), v3(3, radius * 2, radius * 2))
	part.Shape, part.Transparency, part.Color, part.Material = Enum.PartType.Cylinder, 0, color, Enum.Material.SmoothPlastic
	part.Parent = parent
	return part
end

function HeroStage.new(position, parent)
	local folder = new("Folder", { Name = "HeroStage" }, parent)
	local self = setmetatable({ position = position, folder = folder, tints = {}, streams = {} }, HeroStage)
	-- pale: how much white goes into the hero's colour
	local function tint(thing, property, pale) table.insert(self.tints, { thing = thing, property = property, pale = pale }) end

	-- The sky, with a glow and wheels of signs that rise behind the hero
	local wall, sky = Effects.wall(CFrame.new(), WIDTH, HEIGHT, UIKit.INK, NIGHT, true)
	self.wall = wall
	wall.Parent = folder
	local middle = UDim2.fromScale(0.5, MIDDLE)
	image(sky, { Image = Images.galaxy, ImageTransparency = 0.45, ScaleType = Enum.ScaleType.Crop, Size = UDim2.fromScale(1, 1) })
	tint(image(sky, { Image = Images.glow, ImageTransparency = 0.25, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = middle, Size = UDim2.fromOffset(400, 240) }), "ImageColor3", 0)
	for _, info in { { size = 250, clear = 0.86, turn = -140 }, { size = 114, clear = 0.45, turn = 110 } } do
		local wheel = image(sky, { Image = Images.sigil, ImageTransparency = info.clear, AnchorPoint = CENTER, Position = middle, Size = UDim2.fromOffset(info.size, info.size) })
		tint(wheel, "ImageColor3", 0.45)
		Ambience.spin(wheel, info.turn)
	end
	for i = 1, 34 do
		local size = random:NextNumber(1.5, 5)
		local star = image(sky, { Image = Images.sparkle, ImageTransparency = 0.1, AnchorPoint = CENTER, Position = middle + UDim2.fromOffset(random:NextNumber(-150, 150), random:NextNumber(-90, 40)), Size = UDim2.fromOffset(size, size) })
		if i % 2 == 0 then Ambience.breathe(star, random:NextNumber(0.8, 2.4), { ImageTransparency = 0.85 }) end
	end
	self:face(position + v3(0, 3.6, -12.5))

	-- The floor, crystals around its far side and light that falls between them
	cylinder(folder, position - v3(0, 2.1, 0), 31.5, RIM)
	tint(new("Decal", { Face = Enum.NormalId.Right, Texture = Images.inlay, Transparency = 0.45 }, cylinder(folder, position - v3(0, 1.5, 0), 30, FLOOR)), "Color3", 0.2)
	for _, spot in { { -15, -0.6, 17, 7, 20 }, { 14, -0.6, 20, 9, 200 }, { -27, -4, 22, 15, 110 }, { 29, -4, 16, 12, 300 } } do
		Ambience.crystals(Effects.prop(folder, "Crystals", position + v3(spot[1], spot[2], spot[3]), spot[4], spot[5]))
	end
	for i, x in { -13, -2, 11 } do
		local shaft = Ambience.shaft(position + v3(x + 9, 34, 26), position + v3(x - 3, -4, 20 + i), 9, WHITE)
		shaft.Parent = folder
		table.insert(self.streams, shaft:FindFirstChildOfClass("Beam"))
	end

	-- Dust that rises behind the hero, a light on each side there that draws a thin edge in their colour along hair and shoulders,
	-- and a warm lamp in front, high on one side, so that their face has a light and a dark half
	local dust = Effects.emitter("glow", WHITE)
	dust.Rate, dust.Enabled, dust.EmissionDirection = 10, true, Enum.NormalId.Top
	dust.Speed, dust.Lifetime, dust.SpreadAngle = NumberRange.new(2, 5), NumberRange.new(2, 4), Vector2.new(12, 12)
	local source = Effects.makePart(CFrame.new(position + v3(0, 0, 11)), v3(34, 0.5, 12))
	source.Parent = folder
	dust.Parent = source
	table.insert(self.streams, dust)
	local lamps = Effects.makePart(CFrame.new(position), Vector3.one)
	lamps.Parent = folder
	self.rims = {}
	for i, side in { -1, 1 } do
		self.rims[i] = new("PointLight", { Brightness = BEHIND, Range = 11 }, new("Attachment", { Position = v3(side * 3.8, 5.8, 3.4) }, lamps))
		tint(self.rims[i], "Color", 0.1)
	end
	self.lamp = new("PointLight", { Color = LAMP, Brightness = BRIGHT, Range = 20 }, new("Attachment", { Position = v3(5.5, 8, -7) }, lamps))
	return self
end

-- Moves the sky so that its wheel is right behind the hero, seen from a place.
function HeroStage:face(eye)
	local chest = self.position + CHEST
	local behind = chest + (chest - eye) * (FAR / (chest - eye).Z)
	self.wall.CFrame = CFrame.lookAlong(behind + v3(0, HEIGHT * (MIDDLE - 0.5), 0), -Vector3.zAxis)
end

-- A blow lands: the lights behind the hero flare up for a moment.
function HeroStage:pulse()
	for _, lamp in self.rims do
		lamp.Brightness = BEHIND * 3
		Effects.tween(lamp, 0.5, { Brightness = BEHIND }, Enum.EasingStyle.Quad)
	end
end

-- Lights the stage in a hero's colours, over some seconds or at once. lit: how much of the light in front they get, 1 is all.
function HeroStage:light(colors, seconds, lit)
	self.lamp.Brightness = BRIGHT * lit
	for _, info in self.tints do
		local color = colors.color:Lerp(WHITE, info.pale)
		if seconds then Effects.tween(info.thing, seconds, { [info.property] = color }) else info.thing[info.property] = color end
	end
	for _, stream in self.streams do stream.Color = ColorSequence.new(colors.color:Lerp(WHITE, 0.35), colors.color) end
end

return HeroStage
