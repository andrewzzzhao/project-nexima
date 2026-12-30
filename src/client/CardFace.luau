-- How a team card looks: tall, in the colours of its rarity, with its painted picture in the middle and a row of small diamonds for
-- its rank. A rank of 0 is a card that wasn't found yet: that one only shows its sign.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Cards = require(Data.Cards)
local Gear = require(Data.Gear)
local Images = require(Data.Images)
local CardArt = require(script.Parent.CardArt)
local UIKit = require(script.Parent.UIKit)

local new, image, frame = UIKit.new, UIKit.image, UIKit.frame
local INK, GOLD, WHITE, MUTED = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED
local CENTER = Vector2.new(0.5, 0.5)
local TALL = 1.36 -- times as high as wide
local NAMED = 120 -- units: narrower cards have no room for their name

-- Returns the card, a button that does nothing yet. still: only a picture of it, for places where nobody presses it.
return function(parent, width, id, rank, properties, still)
	local card = Cards.list[id]
	local found, named, height = rank > 0, width >= NAMED, math.round(width * TALL)
	local color = found and Gear.colors[card.rarity] or MUTED
	local button = new(still and "Frame" or "TextButton", { Name = id, Size = UDim2.fromOffset(width, height), BackgroundColor3 = WHITE, ClipsDescendants = true }, parent)
	if not still then button.Text, button.AutoButtonColor = "", false end
	for key, value in properties or {} do button[key] = value end
	local corner = math.round(width * 0.09)
	UIKit.round(button, corner)
	local function tone(share) return INK:Lerp(color, found and share or share * 0.3) end
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, tone(0.5)), ColorSequenceKeypoint.new(0.6, tone(0.3)), ColorSequenceKeypoint.new(1, tone(0.06)) }) }, button)

	local line, star = math.max(3, math.round(width * 0.035)), math.round(width * (named and 0.1 or 0.13))
	local rim = frame(button, { Position = UDim2.fromOffset(line, line), Size = UDim2.new(1, -2 * line, 1, -2 * line), BackgroundTransparency = 1, ZIndex = 2 })
	UIKit.round(rim, corner - line + 1)
	UIKit.stroke(rim, color:Lerp(WHITE, 0.45), 1, found and 0.35 or 0.75)

	if found then
		local top, wide = line * 2.6 + star, width - 4 * line
		local high = (named and width * 0.93 or height - line * 4.6) - top
		local window = frame(button, { Name = "Picture", Position = UDim2.fromOffset(2 * line, top), Size = UDim2.fromOffset(wide, high), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 3 })
		CardArt(window, id, wide, high)
		local edge = frame(button, { Position = window.Position, Size = window.Size, BackgroundTransparency = 1, ZIndex = 4 })
		UIKit.stroke(edge, color:Lerp(WHITE, 0.55), math.max(1, width * 0.008), 0.15)
	else
		image(button, { Image = Images[card.symbol], ImageColor3 = MUTED, ImageTransparency = 0.72, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, named and 0.42 or 0.5), Size = UDim2.fromOffset(width * 0.5, width * 0.5), ZIndex = 3 })
	end

	local stars = UIKit.stars(button, card.rarity, star, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, line * 2), ZIndex = 3 })
	for _, picture in stars:GetChildren() do picture.ImageTransparency = found and 0 or 0.65 end
	if named then
		UIKit.outlined(UIKit.label(button, { Text = card.name, FontFace = UIKit.BOLD, TextSize = math.round(width * 0.1), TextColor3 = found and WHITE or MUTED, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.782), Size = UDim2.new(1, -4 * line, 0, width * 0.26), ZIndex = 3 }), 1.5)
	end
	local pip, step = math.max(5, math.round(width * 0.05)), width * (named and 0.095 or 0.13)
	for i = 1, Cards.maxRank do
		local full = i <= rank
		frame(button, { AnchorPoint = CENTER, Position = UDim2.new(0.5, (i - (Cards.maxRank + 1) / 2) * step, 1, -line * 2 - pip * 0.8), Size = UDim2.fromOffset(pip, pip), Rotation = 45, BackgroundColor3 = full and GOLD or WHITE, BackgroundTransparency = full and 0 or 0.78, ZIndex = 3 })
	end
	return button
end
