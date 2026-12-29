-- The round ultimate button on a hero's card. It fills up like a glass with the hero's colour as they gain energy. Once it is full it
-- burns: their element comes out from behind it until it is used.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Data = ReplicatedStorage.Shared.Data
local Colors = require(Data.Colors)
local Images = require(Data.Images)
local Ambience = require(script.Parent.Ambience)
local Audio = require(script.Parent.Audio)
local BattleInput = require(script.Parent.BattleInput)
local Blaze = require(script.Parent.Blaze)
local UIKit = require(script.Parent.UIKit)

local new, tween = UIKit.new, UIKit.tween
local WHITE, INK, GOLD = UIKit.WHITE, UIKit.INK, UIKit.GOLD
local CENTER, MIDDLE = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
local SIZE = 68
local READY, KEY = 1.1, 1.4 -- how much larger the button is when it is full, and its key

local UltimateIcon = {}
UltimateIcon.__index = UltimateIcon

-- action is what BattleInput calls this hero's ultimate. onReady(on) is called when it is full, and when it isn't any more. Call
-- setLook next.
function UltimateIcon.new(parent, position, action, onPressed, onReady)
	local self = setmetatable({ color = WHITE, ratio = 0, ready = false, onReady = onReady }, UltimateIcon)
	local holder = new("Frame", { Name = "Ultimate", AnchorPoint = CENTER, Position = position, Size = UDim2.fromOffset(SIZE, SIZE), BackgroundTransparency = 1, ZIndex = 5 }, parent)
	self.holder, self.scale = holder, new("UIScale", {}, holder)
	self.glow = UIKit.image(holder, { Image = Images.glow, ImageTransparency = 1, AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.fromScale(2.4, 2.4), ZIndex = 1 })

	local button = new("TextButton", { AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.08, Text = "", ZIndex = 3 }, holder)
	UIKit.round(button)
	UIKit.pressable(button, onPressed)
	self.edge = UIKit.stroke(button, WHITE, 2.5, 0.35)
	self.running = new("UIGradient", { Enabled = false }, self.edge)
	Ambience.spin(self.running, 1.4)

	-- The fill is a full circle whose upper part is see-through. Moving the gradient raises the level.
	local fill = new("Frame", { AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.new(1, -6, 1, -6), BackgroundColor3 = WHITE }, button)
	UIKit.round(fill)
	self.level = new("UIGradient", {
		Rotation = 90, Offset = Vector2.new(0, 0.5),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.498, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 0) }),
	}, fill)

	self.icon = UIKit.image(button, { ImageTransparency = 0.4, AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.fromScale(0.6, 0.6), ZIndex = 3 })
	self.flash = new("Frame", { AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 4 }, button)
	UIKit.round(self.flash)
	self.key = BattleInput.hint(holder, action, { Position = UDim2.fromScale(0.5, 1), ZIndex = 5 })
	self.keySize = new("UIScale", {}, self.key)
	return self
end

-- The colours and the element of a hero, or of the form they are in.
function UltimateIcon:setLook(def)
	local colors = Colors(def)
	local own = Images.moves and Images.moves[def.id]
	self.element, self.color = def.element, colors.color
	self.glow.ImageColor3 = colors.color
	self.edge.Color = self.ready and WHITE or colors.color
	self.running.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, colors.color), ColorSequenceKeypoint.new(0.35, colors.color:Lerp(WHITE, 0.4)), ColorSequenceKeypoint.new(0.5, WHITE), ColorSequenceKeypoint.new(0.65, colors.color:Lerp(WHITE, 0.4)), ColorSequenceKeypoint.new(1, colors.color) })
	self.level.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.51, WHITE), -- bright line on the surface
		ColorSequenceKeypoint.new(0.56, colors.color), ColorSequenceKeypoint.new(1, colors.deep),
	})
	self.icon.Image = own and own.ultimate or Images[def.element]
	if self.quench then -- it burns in the colours of who they are now
		self.quench()
		self.quench = Blaze(self.holder, self.element, self.color, 2)
	end
end

-- A ring that grows out of the button and fades. size: how many times as large as it is
function UltimateIcon:_ping(size, seconds)
	local ring = UIKit.image(self.holder, { Image = Images.ring, ImageColor3 = self.color:Lerp(WHITE, 0.4), AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.fromScale(1, 1), ZIndex = 6 })
	tween(ring, seconds, { Size = UDim2.fromScale(size, size), ImageTransparency = 1 }, Enum.EasingStyle.Quad).Completed:Once(function() ring:Destroy() end)
end

-- ratio is 0 to 1. A fallen hero's button can't be used, however full it is.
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
	self.edge.Color, self.edge.Thickness = ready and WHITE or self.color, ready and 4 or 2.5
	self.edge.Transparency = ready and 0 or 0.35
	self.running.Enabled = ready
	self.key.BackgroundColor3, self.key.TextColor3 = ready and GOLD or INK, ready and INK or WHITE
	tween(self.keySize, 0.25, { Scale = ready and KEY or 1 }, Enum.EasingStyle.Back)
	tween(self.scale, 0.3, { Scale = ready and READY or 1 }, Enum.EasingStyle.Back)
	for _, pulse in self.pulses or {} do pulse:Cancel() end
	self.pulses = nil
	if self.quench then self.quench() end
	self.quench = nil
	self.onReady(ready)
	if not ready then
		tween(self.glow, 0.2, { ImageTransparency = 1 })
		self.icon.Size = UDim2.fromScale(0.6, 0.6)
		return
	end

	Audio.play("battle.charged")
	self.flash.BackgroundTransparency = 0
	tween(self.flash, 0.16, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
	self:_ping(6.4, 0.34) -- over the whole card
	self.quench = Blaze(self.holder, self.element, self.color, 2)
	self.glow.ImageTransparency = 0.4
	self.pulses = {
		UIKit.pulse(self.glow, 0.75, { ImageTransparency = 0.05, Size = UDim2.fromScale(2.8, 2.8) }),
		UIKit.pulse(self.icon, 0.75, { Size = UDim2.fromScale(0.72, 0.72) }),
	}
end

return UltimateIcon
