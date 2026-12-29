-- Pieces that the pages of HeroGrowth share.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Gear = require(Data.Gear)
local Images = require(Data.Images)
local Client = script.Parent.Parent
local UIKit = require(Client.UIKit)

local Parts = {}

local new, label, image = UIKit.new, UIKit.label, UIKit.image
local INK, GOLD, WHITE, MUTED = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED
local CENTER = Vector2.new(0.5, 0.5)

-- The colours of a rarity on the background of a card or tile, from dark to bright.
function Parts.paint(card, rarity, rotation)
	local color = Gear.colors[rarity]
	card.BackgroundColor3, card.BackgroundTransparency = WHITE, 0
	return new("UIGradient", { Rotation = rotation, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, INK:Lerp(color, 0.12)), ColorSequenceKeypoint.new(0.55, INK:Lerp(color, 0.42)), ColorSequenceKeypoint.new(1, color),
	}) }, card)
end

-- A piece of equipment in a list. Returns the button and a function that updates it.
function Parts.tile(parent, size, piece, onPressed)
	local button = new("TextButton", { Name = "Piece", Size = UDim2.fromOffset(size, size), Text = "" }, parent)
	UIKit.round(button, 12)
	Parts.paint(button, piece.Rarity, 90)
	local edge = UIKit.stroke(button, Gear.colors[piece.Rarity], 1.5, 0.3)
	image(button, { Image = Gear.image(piece), AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.fromScale(0.62, 0.62) })
	UIKit.stars(button, piece.Rarity, 11, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3) })
	local level = UIKit.outlined(label(button, { FontFace = UIKit.BOLD, TextSize = 13, Position = UDim2.fromOffset(6, 3), Size = UDim2.fromOffset(34, 16), ZIndex = 2 }), 1.5)
	local face = UIKit.frame(button, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 5, 0, -5), Size = UDim2.fromOffset(27, 27), BackgroundColor3 = INK, ZIndex = 3 })
	UIKit.round(face)
	UIKit.stroke(face, GOLD, 1.5)
	local portrait = image(face, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) })
	UIKit.round(portrait)
	UIKit.pressable(button, onPressed)
	return button, function(wearer, chosen)
		level.Text = piece.Level > 0 and `+{piece.Level}` or ""
		face.Visible = wearer ~= nil
		portrait.Image = wearer and Images.portraits[wearer] or ""
		edge.Color, edge.Thickness, edge.Transparency = chosen and WHITE or Gear.colors[piece.Rarity], chosen and 3 or 1.5, chosen and 0 or 0.3
	end
end

-- A button with a price in Coins. Returns it and a function that updates it: open is false while it can't be used, and
-- gain is true for Coins that one gets.
function Parts.priceButton(parent, properties, onPressed)
	local button = UIKit.textButton(parent, { Text = "" }, onPressed)
	for key, value in properties do button[key] = value end
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, button)
	local function text(order) return label(button, { LayoutOrder = order, FontFace = UIKit.BOLD, TextSize = 17, TextColor3 = INK, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24) }) end
	local title, coin = text(1), image(button, { LayoutOrder = 2, Image = Images.Coins, ImageColor3 = INK, Size = UDim2.fromOffset(20, 20) })
	local price = text(3)
	return button, function(words, coins, open, gain)
		title.Text = words
		coin.Visible, price.Visible = coins ~= nil, coins ~= nil
		price.Text = coins and (gain and "+" or "") .. UIKit.commas(coins) or ""
		button.BackgroundColor3 = open and (properties.BackgroundColor3 or GOLD) or MUTED
	end
end

-- A short "no" of something that was pressed.
function Parts.shake(gui)
	local place = gui.Position
	for _, x in { 7, -6, 4, 0 } do
		UIKit.tween(gui, 0.05, { Position = place + UDim2.fromOffset(x, 0) }, Enum.EasingStyle.Linear).Completed:Wait()
	end
end

-- Light that passes once over something with round corners.
function Parts.shine(gui, radius)
	local cover = UIKit.frame(gui, { Name = "Shine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 5 })
	UIKit.round(cover, radius)
	local point = NumberSequenceKeypoint.new
	local light = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1, 0), Transparency = NumberSequence.new({ point(0, 1), point(0.35, 1), point(0.5, 0.35), point(0.65, 1), point(1, 1) }) }, cover)
	UIKit.tween(light, 0.6, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine).Completed:Wait()
	cover:Destroy()
end

return Parts
