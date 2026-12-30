-- What an ultimate has done in all: a large sum at the edge of the picture. It jumps up with every blow, runs to its new value, and is
-- gone a moment after the last one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Room = require(script.Parent.Room)
local UIKit = require(script.Parent.UIKit)

local Total = {}
Total.__index = Total

local new, tween, image, frame = UIKit.new, UIKit.tween, UIKit.image, UIKit.frame
local INK, WHITE = UIKit.INK, UIKit.WHITE
local CENTER, MIDDLE = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)

local SIZE = 0.13 -- of its letters, as a share of the picture's height. A digit with its edge is two thirds of that
local EDGE = 0.045 -- how far it is from the edge, as a share of the picture's width
local HEIGHTS = { 0.36, 0.25, 0.5, 0.62 } -- where it can be, from the top of the picture
local RUN, PUNCH = 0.16, 0.2 -- seconds until the sum has run to its new value, and until it has its usual size again after a blow
local STAY = 1 -- seconds that it stays after the last blow
local OTHER = 0.12 -- it is only on the left if it would cover so much more on the right
local STAYS = 0.35 -- and it only leaves the place that it has if another one is so much better

-- colors: those of the hero (see Colors). plus: it is something good, and gets a plus sign
function Total.new(root, colors, plus)
	local tall = math.min(root.Size.Y.Offset, root.Size.X.Offset * 9 / 16)
	local size = math.floor(tall * SIZE)
	local self = setmetatable({ root = root, tall = size, plus = plus, sum = 0, from = 0, shown = 0, blow = os.clock(), texts = {} }, Total)
	self.holder = frame(root, { Name = "Total", AnchorPoint = CENTER, Size = UDim2.fromOffset(size * 3, size * 1.3), BackgroundTransparency = 1, Rotation = -5, ZIndex = 5, Visible = false })
	self.scale = new("UIScale", {}, self.holder)
	image(self.holder, { Image = Images.band, ImageColor3 = INK, ImageTransparency = 0.3, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.56), Size = UDim2.new(1.35, 0, 1.15, 0), ZIndex = 1 })
	self.line = image(self.holder, { Image = Images.streak, ImageColor3 = colors.color, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.98), Size = UDim2.new(1.2, 0, 0, size * 0.16), ZIndex = 2 })
	local function letters(color, below, line, thick, zindex)
		local text = UIKit.label(self.holder, { Text = "", FontFace = UIKit.TITLE, TextSize = size, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, below + size * 0.12), Size = UDim2.fromScale(1, 1), ZIndex = zindex })
		if line then new("UIStroke", { Color = line, Thickness = thick }, text) end
		table.insert(self.texts, text)
		return text
	end
	letters(colors.deep, size * 0.05, INK, size * 0.06, 3)
	local face = letters(WHITE, 0, INK, size * 0.035, 4)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.4, colors.color:Lerp(WHITE, 0.62)), ColorSequenceKeypoint.new(0.78, colors.color), ColorSequenceKeypoint.new(1, colors.color) }) }, face)
	self.blink = letters(WHITE, 0, nil, nil, 5)
	self.word = UIKit.outlined(UIKit.label(self.holder, { Text = "TOTAL", FontFace = UIKit.TITLE, TextSize = math.floor(size * 0.34), TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(size * 0.1, -size * 0.1), Size = UDim2.fromOffset(size * 2, size * 0.36), ZIndex = 6 }), size * 0.035)
	return self
end

function Total:add(amount)
	self.from, self.sum, self.blow = self.shown, self.sum + amount, os.clock()
	self.blink.TextTransparency = 0
	tween(self.blink, 0.16, { TextTransparency = 1 }, Enum.EasingStyle.Quad)
end

-- It is over, for example because something else needs the place. atOnce: together with the picture that it belongs to.
function Total:close(atOnce)
	if atOnce then
		self.closing, self.holder.Visible = 0, false
	else
		self.closing = self.closing or os.clock()
	end
end

-- The room that it takes: its word lies above the sum, and both of them are aslant.
function Total:box() return { at = self.at - Vector2.new(0, self.tall * 0.1), size = Vector2.new(self.size.X * 1.06, self.tall * 1.75), cost = 2 } end

function Total:_place(screen, boxes)
	local taken, least, before = boxes(true), math.huge, self.at
	local height, side = self.height, self.side
	for i, share in HEIGHTS do
		for other = 1, -1, -2 do
			local at = Vector2.new(screen.X / 2 + other * (screen.X * (0.5 - EDGE) - self.size.X / 2), screen.Y * share)
			local cost = Room.covered(at, self.size, taken) + (i - 1) * 0.2 + (other < 0 and OTHER or 0) - (share == height and other == side and STAYS or 0)
			if cost < least then least, self.at, self.side, self.height = cost, at, other, share end
		end
	end
	if before and (self.height ~= height or self.side ~= side) then self.laid = nil end -- it would still be drawn at its old place once
end

-- Call it in every frame, as with Numbers. Returns whether it is still there.
function Total:update(camera, scale, cut, boxes)
	local now, screen = os.clock(), camera.ViewportSize / scale
	local since = now - self.blow
	if since > RUN + STAY then self:close() end
	local gone = self.closing and (now - self.closing) / UIKit.GO or 0
	if gone >= 1 then
		self.holder:Destroy()
		return false
	end
	local run = math.min(1, since / RUN)
	self.shown = math.floor(self.from + (self.sum - self.from) * (1 - (1 - run) ^ 2) + 0.5)
	local text = (self.plus and "+" or "") .. UIKit.commas(self.shown)
	for _, letters in self.texts do letters.Text = text end
	local wide = math.max(2.1, #UIKit.commas(self.sum) * 0.6 + (self.plus and 0.6 or 0) + 0.2) * self.tall
	self.size = Vector2.new(wide, self.tall * 1.3)
	self.holder.Size = UDim2.fromOffset(wide, self.size.Y)
	if cut or not self.at then
		self:_place(screen, boxes)
	else -- one more digit: it grows away from the edge of the screen
		self.at = Vector2.new(screen.X / 2 + self.side * (screen.X * (0.5 - EDGE) - wide / 2), self.at.Y)
	end
	local punch = math.max(0, 1 - since / PUNCH)
	self.scale.Scale = (1 + 0.32 * punch * punch) * (1 - gone * gone)
	self.holder.Position = UDim2.fromOffset(self.at.X + self.side * (screen.X * EDGE + self.size.X / 2) * gone * gone, self.at.Y)
	self.holder.Visible, self.laid = self.laid == true, true -- not in its first picture, which would still show it in the corner
	return true
end

return Total
