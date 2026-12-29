-- How a team card looks: tall, in the colours of its rarity, with its sign in the middle and a row of small diamonds for its
-- rank. A rank of 0 is a card that wasn't found yet.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Cards = require(Data.Cards)
local Gear = require(Data.Gear)
local Images = require(Data.Images)
local Ambience = require(script.Parent.Ambience)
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

	local seat = UDim2.fromScale(0.5, named and 0.42 or 0.5)
	if found then
		image(button, { Image = Images.glow, ImageColor3 = color, ImageTransparency = 0.2, AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(width * 1.35, width * 1.35) })
		local wheel = image(button, { Image = Images.sigil, ImageColor3 = color:Lerp(WHITE, 0.5), ImageTransparency = 0.6, AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(width * 0.92, width * 0.92) })
		if named then Ambience.spin(wheel, 60) end
	end
	local line = math.max(3, math.round(width * 0.035))
	local rim = frame(button, { Position = UDim2.fromOffset(line, line), Size = UDim2.new(1, -2 * line, 1, -2 * line), BackgroundTransparency = 1, ZIndex = 2 })
	UIKit.round(rim, corner - line + 1)
	UIKit.stroke(rim, color:Lerp(WHITE, 0.45), 1, found and 0.35 or 0.75)

	local sign = { Image = Images[card.symbol], ImageColor3 = INK, ImageTransparency = found and 0.45 or 1, AnchorPoint = CENTER, Position = seat + UDim2.fromOffset(0, width * 0.02), Size = UDim2.fromOffset(width * 0.5, width * 0.5), ZIndex = 2 }
	image(button, sign)
	sign.Position, sign.ImageColor3, sign.ImageTransparency, sign.ZIndex = seat, found and color:Lerp(WHITE, 0.82) or MUTED, found and 0 or 0.72, 3
	image(button, sign)

	local star = math.round(width * (named and 0.1 or 0.13))
	local stars = UIKit.stars(button, card.rarity, star, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, line * 2), ZIndex = 3 })
	for _, picture in stars:GetChildren() do picture.ImageTransparency = found and 0 or 0.65 end
	if named then
		UIKit.outlined(UIKit.label(button, { Text = card.name, FontFace = UIKit.BOLD, TextSize = math.round(width * 0.105), TextColor3 = found and WHITE or MUTED, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.79), Size = UDim2.new(1, -4 * line, 0, width * 0.26), ZIndex = 3 }), 1.5)
	end
	local pip, step = math.max(5, math.round(width * 0.05)), width * (named and 0.095 or 0.13)
	for i = 1, Cards.maxRank do
		local full = i <= rank
		frame(button, { AnchorPoint = CENTER, Position = UDim2.new(0.5, (i - (Cards.maxRank + 1) / 2) * step, 1, -line * 2 - pip * 0.8), Size = UDim2.fromOffset(pip, pip), Rotation = 45, BackgroundColor3 = full and GOLD or WHITE, BackgroundTransparency = full and 0 or 0.78, ZIndex = 3 })
	end
	return button
end
