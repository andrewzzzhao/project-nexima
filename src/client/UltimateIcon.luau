-- The round ultimate button on a hero's card. It fills up like a glass with the hero's colour as they gain energy, and
-- shines when it is full.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Data = ReplicatedStorage.Shared.Data
local Colors = require(Data.Colors)
local Images = require(Data.Images)
local Audio = require(script.Parent.Audio)
local BattleInput = require(script.Parent.BattleInput)
local UIKit = require(script.Parent.UIKit)

local new, tween = UIKit.new, UIKit.tween
local WHITE, INK = UIKit.WHITE, UIKit.INK
local CENTER, MIDDLE = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)

local UltimateIcon = {}
UltimateIcon.__index = UltimateIcon

-- action is what BattleInput calls this hero's ultimate. Call setLook next.
function UltimateIcon.new(parent, position, action, onPressed)
	local self = setmetatable({ color = WHITE, ratio = 0, ready = false }, UltimateIcon)
	local holder = new("Frame", { Name = "Ultimate", AnchorPoint = CENTER, Position = position, Size = UDim2.fromOffset(68, 68), BackgroundTransparency = 1, ZIndex = 5 }, parent)
	self.holder = holder

	self.glow = UIKit.image(holder, { Image = Images.glow, ImageTransparency = 1, AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.fromScale(2.3, 2.3), ZIndex = 1 })
	self.rays = UIKit.image(holder, { Image = Images.sparkle, ImageTransparency = 1, AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.fromScale(2.6, 2.6), ZIndex = 1 })

	local button = new("TextButton", { AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.08, Text = "", ZIndex = 2 }, holder)
	UIKit.round(button)
	UIKit.pressable(button, onPressed)
	self.edge = UIKit.stroke(button, WHITE, 2.5, 0.35)

	-- The fill is a full circle whose upper part is see-through. Moving the gradient raises the level.
	local fill = new("Frame", { AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.new(1, -6, 1, -6), BackgroundColor3 = WHITE }, button)
	UIKit.round(fill)
	self.level = new("UIGradient", {
		Rotation = 90, Offset = Vector2.new(0, 0.5),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.498, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 0) }),
	}, fill)

	self.icon = UIKit.image(button, { ImageTransparency = 0.4, AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.fromScale(0.6, 0.6), ZIndex = 3 })
	BattleInput.hint(holder, action, { Position = UDim2.fromScale(0.5, 1), ZIndex = 4 })
	return self
end

-- The colours and the element of a hero, or of the form they are in.
function UltimateIcon:setLook(def)
	local colors = Colors(def)
	self.color = colors.color
	self.glow.ImageColor3, self.rays.ImageColor3 = colors.color, colors.color:Lerp(WHITE, 0.5)
	self.edge.Color = self.ready and WHITE or colors.color
	self.level.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.51, WHITE), -- bright line on the surface
		ColorSequenceKeypoint.new(0.56, colors.color), ColorSequenceKeypoint.new(1, colors.deep),
	})
	self.icon.Image = Images[def.element]
end

-- A ring that grows out of the icon and fades.
function UltimateIcon:_ping(size, seconds)
	local ring = UIKit.image(self.holder, { Image = Images.ring, ImageColor3 = self.color:Lerp(WHITE, 0.4), AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.fromScale(1, 1), ZIndex = 3 })
	tween(ring, seconds, { Size = UDim2.fromScale(size, size), ImageTransparency = 1 }).Completed:Once(function() ring:Destroy() end)
end

-- ratio is 0 to 1. A fallen hero's icon can't be used, however full it is.
function UltimateIcon:set(ratio, alive)
	ratio = math.clamp(ratio, 0, 1)
	if ratio ~= self.ratio then
		tween(self.level, 0.6, { Offset = Vector2.new(0, 0.5 - ratio) })
		if ratio > self.ratio then
			self:_ping(1.35, 0.4)
			self.level.Rotation = 78 -- the surface sloshes, then settles
			TweenService:Create(self.level, TweenInfo.new(1.1, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Rotation = 90 }):Play()
		end
		self.ratio = ratio
	end

	local ready = alive and ratio >= 1
	if ready == self.ready then return end
	self.ready = ready
	tween(self.icon, 0.2, { ImageTransparency = ready and 0 or 0.4 })
	self.edge.Color = ready and WHITE or self.color
	self.edge.Transparency = ready and 0 or 0.35
	for _, pulse in self.pulses or {} do pulse:Cancel() end
	self.pulses = nil
	if not ready then
		tween(self.glow, 0.2, { ImageTransparency = 1 })
		tween(self.rays, 0.2, { ImageTransparency = 1 })
		self.icon.Size = UDim2.fromScale(0.6, 0.6)
		return
	end

	Audio.play("sparkle", 1.9)
	self:_ping(2.4, 0.7)
	self.glow.ImageTransparency, self.rays.ImageTransparency, self.rays.Rotation = 0.55, 0.5, 0
	local breathe = TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	self.pulses = {
		TweenService:Create(self.glow, breathe, { ImageTransparency = 0.05, Size = UDim2.fromScale(2.6, 2.6) }),
		TweenService:Create(self.icon, breathe, { Size = UDim2.fromScale(0.72, 0.72) }),
		TweenService:Create(self.rays, TweenInfo.new(7, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = 360 }),
	}
	for _, pulse in self.pulses do pulse:Play() end
end

return UltimateIcon
