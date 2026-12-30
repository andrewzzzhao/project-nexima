--[[
Who has answered a wish, in words: the name beside a hero, six lights for the awakenings that further copies of them bring, and
the line that says how it goes on.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Data = ReplicatedStorage.Shared.Data
local Awakenings = require(Data.Awakenings)
local Characters = require(Data.Characters)
local Colors = require(Data.Colors)
local Images = require(Data.Images)
local Items = require(Data.Items)
local Ambience = require(script.Parent.Ambience)
local Audio = require(script.Parent.Audio)
local UIKit = require(script.Parent.UIKit)
local Wipe = require(script.Parent.Wipe)

local new, label, image, frame, tween = UIKit.new, UIKit.label, UIKit.image, UIKit.frame, UIKit.tween
local WHITE, INK, GOLD = UIKit.WHITE, UIKit.INK, UIKit.GOLD
local CENTER, MIDDLE = Vector2.new(0.5, 0.5), Enum.TextXAlignment.Center

local WishCard = {}

-- What a copy of a hero brings: a few words for a tag, and what that means, if there is anything to say about it.
function WishCard.news(result, def)
	if result.gems then return `Fully awakened · +{result.gems} Gems` end
	local level = Awakenings.level(result.copies)
	local awakening = Awakenings.of(result.id)[level]
	if awakening then return `Awakening {level} of {Awakenings.max}`, `{awakening.name}: {awakening.text}` end
	return "New hero!", `{def.element} · {def.role}`
end

-- One light for every awakening. If a new one goes on, that happens some seconds from now.
function WishCard.lights(parent, result, size, late, properties)
	local level, step = Awakenings.level(result.copies), size * 1.95
	local base = { Size = UDim2.fromOffset(Awakenings.max * step, size * 1.6), BackgroundTransparency = 1 }
	for key, value in properties or {} do base[key] = value end
	local row = frame(parent, base)
	for i = 1, Awakenings.max do
		local spot = frame(row, { AnchorPoint = CENTER, Position = UDim2.new(0, (i - 0.5) * step, 0.5, 0), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1 })
		local setting = frame(spot, { Size = UDim2.fromScale(1, 1), Rotation = 45, BackgroundColor3 = INK, BackgroundTransparency = 0.3 })
		UIKit.stroke(setting, GOLD, 2, i <= level and 0 or 0.45)
		if i > level then continue end
		local glow = image(spot, { Image = Images.glow, ImageColor3 = GOLD, ImageTransparency = 0.35, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(2.8, 2.8), ZIndex = 2 })
		local light = frame(spot, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.72, 0.72), Rotation = 45, BackgroundColor3 = GOLD:Lerp(WHITE, 0.45), ZIndex = 3 })
		if i == level and not result.gems then
			light.Size, glow.Size = UDim2.new(), UDim2.new()
			tween(light, 0.3, { Size = UDim2.fromScale(0.72, 0.72) }, Enum.EasingStyle.Back, nil, late)
			tween(glow, 0.16, { Size = UDim2.fromScale(6.5, 6.5), ImageTransparency = 0 }, nil, nil, late)
			tween(glow, 0.5, { Size = UDim2.fromScale(2.8, 2.8), ImageTransparency = 0.35 }, nil, nil, late + 0.17)
			task.delay(late, Audio.play, "ping", Audio.tone(7), 0.9)
		end
	end
	return row
end

-- The name of a hero, their stars and what this copy brings. grand: with everything that one may want to know, for as long as the
-- player likes. right: on the right of the picture, not on the left. place: somewhere else.
function WishCard.name(root, def, colors, result, grand, right, place)
	local side, wide = right and 1 or -1, right and 480 or 600
	local tall = grand and 0.5 or 0.56 -- how far down it is: with more words below it, it begins further up
	place = place or right and UDim2.new(1, -530, tall, 0) or UDim2.new(0, 70, tall, 0)
	local card = frame(root, { Name = "Reveal", AnchorPoint = Vector2.new(0, 0.5), Position = place, Size = UDim2.fromOffset(620, 300), BackgroundTransparency = 1 })
	image(card, { Image = Images.band, ImageColor3 = Wipe.dark(colors, 0.35), ImageTransparency = 0.12, ScaleType = Enum.ScaleType.Stretch, Position = UDim2.fromOffset(-100, 42), Size = UDim2.fromOffset(700, 122) })
	image(card, { Image = Images[def.element], ImageColor3 = colors.color:Lerp(WHITE, 0.35), Position = UDim2.fromOffset(0, 58), Size = UDim2.fromOffset(88, 88) })
	UIKit.outlined(label(card, { Text = def.name, FontFace = UIKit.TITLE, TextSize = #def.name > 9 and 70 or 82, Position = UDim2.fromOffset(110, 46), Size = UDim2.fromOffset(500, 84) }), 3)
	UIKit.outlined(label(card, { Text = def.title, FontFace = UIKit.BOLD, TextSize = 26, TextColor3 = GOLD, Position = UDim2.fromOffset(114, 126), Size = UDim2.fromOffset(500, 30) }))
	UIKit.glide(card, 260 * side, 0)

	for i = 1, def.rarity do
		local star = image(card, { Image = Images.star, ImageColor3 = GOLD, AnchorPoint = CENTER, Position = UDim2.fromOffset(24 + (i - 1) * 42, 188), Size = UDim2.new() })
		tween(star, 0.3, { Size = UDim2.fromOffset(38, 38) }, Enum.EasingStyle.Back, nil, 0.1 + i * 0.07)
		task.delay(0.1 + i * 0.07, Audio.play, "ping", Audio.tone(i), 0.8)
	end
	local short, long = WishCard.news(result, def)
	local row = frame(card, { Position = UDim2.fromOffset(2, 218), Size = UDim2.fromOffset(600, 34), BackgroundTransparency = 1 })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 14) }, row)
	local tag = label(row, { Text = short, FontFace = UIKit.BOLD, TextSize = 21, TextColor3 = INK, TextXAlignment = MIDDLE, BackgroundTransparency = 0, BackgroundColor3 = GOLD, Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 1 })
	new("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, tag)
	UIKit.round(tag)
	WishCard.lights(row, result, 15, 0.75, { LayoutOrder = 2 })
	UIKit.glide(row, 520 * side, 0, 0.12)
	if grand then
		local words = frame(card, { Position = UDim2.fromOffset(4, 264), Size = UDim2.fromOffset(wide, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
		new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, words)
		local high = 0
		for i, text in { long or "", `“{def.line}”` } do
			if text == "" then continue end
			local size = #text > 70 and 22 or #text > 38 and 25 or 28 -- what is a little too long for one row gets smaller
			local textHigh = UIKit.lines(text, size, wide) * size * 1.25
			high += textHigh + 6
			UIKit.outlined(label(words, { -- its height is told: the engine sometimes leaves out the last row when it has to find that by itself
				Text = text, FontFace = UIKit.BOLD, TextSize = size, TextColor3 = i == 1 and GOLD or WHITE, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
				Size = UDim2.new(1, 0, 0, textHigh), LayoutOrder = i,
			}))
		end
		UIKit.glide(words, 520 * side, 0, 0.18)
		local back = image(card, { Image = Images.band, ImageColor3 = Wipe.dark(colors, 0.5), ImageTransparency = 0.2, ScaleType = Enum.ScaleType.Stretch, Position = UDim2.fromOffset(-90, 206), Size = UDim2.fromOffset(wide + 130, high + 74), ZIndex = 0 }) -- one can read them before banners and blades as well
		UIKit.glide(back, 520 * side, 0, 0.12)
	end
	return card
end

-- What one wants to know about the only thing that a wish gave, beside its card.
function WishCard.beside(parent, result, place)
	local def = Characters[result.id]
	if def then return WishCard.name(parent, def, Colors(def), result, true, true, place) end
	def = Items[result.id]
	local card = frame(parent, { AnchorPoint = Vector2.new(0, 0.5), Position = place, Size = UDim2.fromOffset(620, 200), BackgroundTransparency = 1 })
	UIKit.outlined(label(card, { Text = def.name, FontFace = UIKit.TITLE, TextSize = 58, Position = UDim2.fromOffset(0, 26), Size = UDim2.fromOffset(620, 64) }), 3)
	UIKit.outlined(label(card, { Text = def.slot and `Equipment · {def.slot}` or `Material · worth {def.coins} Coins`, FontFace = UIKit.BOLD, TextSize = 22, TextColor3 = GOLD, Position = UDim2.fromOffset(4, 90), Size = UDim2.fromOffset(600, 28) }))
	UIKit.stars(card, result.rarity, 32, { Position = UDim2.fromOffset(2, 130) })
	UIKit.glide(card, 260, 0)
end

-- Tells the player that it goes on as soon as they like, at the lower edge of something. right: in its corner, not in the middle.
function WishCard.more(parent, below, right)
	local press = ({ Touch = "Tap anywhere", Gamepad = "Press A" })[UserInputService.PreferredInput.Name] or "Click anywhere"
	local text = UIKit.outlined(label(parent, { Name = "More", Text = press .. " to continue", FontFace = UIKit.BOLD, TextSize = 26, TextXAlignment = MIDDLE, AnchorPoint = Vector2.new(right and 1 or 0.5, 1), Position = UDim2.new(right and 1 or 0.5, right and -36 or 0, 1, -below), Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = right and 0.4 or 1, BackgroundColor3 = INK, ZIndex = 10 }))
	new("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }, text)
	UIKit.round(text)
	UIKit.glide(text, 0, 16)
	Ambience.breathe(text, 0.9, { TextTransparency = 0.35 })
	return text
end

return WishCard
