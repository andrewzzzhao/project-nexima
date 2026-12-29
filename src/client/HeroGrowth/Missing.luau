-- What the player sees who has nothing yet for a place of the equipment: all four pieces as large shapes, each with where it can be
-- found, and the ways there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Gear = require(Data.Gear)
local Images = require(Data.Images)
local Items = require(Data.Items)
local Shop = require(Data.Shop)
local Client = script.Parent.Parent
local Audio = require(Client.Audio)
local Guide = require(Client.Guide)
local Menus = require(Client.Menus)
local ShopMenu = require(Client.ShopMenu)
local UIKit = require(Client.UIKit)
local Wipe = require(Client.Wipe)

local label, image, frame = UIKit.label, UIKit.image, UIKit.frame
local INK, GOLD, WHITE, MUTED = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED
local CENTER = Vector2.new(0.5, 0.5)
local SHADOW = Color3.fromRGB(38, 40, 104) -- of what isn't there yet, like heroes whom the player hasn't met
local GAP = 10
local SHAPE, WORDS = 47, 92 -- pixels from the left edge of a piece to the middle of its shape, and to its words

-- Where a piece for a place comes from, in few words.
local function sources(slot)
	local list = { "Won fights" }
	for _, item in Items do
		if item.slot == slot then
			table.insert(list, "Wishes")
			break
		end
	end
	for _, info in Shop.gear do
		if info.slot == slot then table.insert(list, `Shop, {Items[info.material].name}`) end
	end
	return list
end

-- height: how much room there is. best: the best piece that the player has for each place, if any. choose(slot) opens a place.
return function(parent, y, height, slot, best, choose)
	local phone = UIKit.onPhone()
	local page = frame(parent, { Name = "Missing", Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, height), BackgroundTransparency = 1 })
	local foot = phone and 60 or 46
	local tall = (height - foot - 2 * GAP - 4) / 2
	for i, name in Gear.order do
		local info, piece = Gear.slots[name], best[name]
		local box = UIKit.new("TextButton", { Name = name, Text = "", Position = UDim2.new((i - 1) % 2 / 2, (i - 1) % 2 * GAP / 2, 0, (i - 1) // 2 * (tall + GAP)), Size = UDim2.new(0.5, -GAP / 2, 0, tall), BackgroundColor3 = INK, BackgroundTransparency = 0.35 }, page)
		UIKit.round(box, 12)
		UIKit.stroke(box, name == slot and WHITE or GOLD, name == slot and 2.5 or 1, name == slot and 0 or 0.65)
		UIKit.pressable(box, function()
			if name ~= slot then choose(name) end
		end)
		local size = math.min(tall - 20, 84)
		image(box, { Image = Images.glow, ImageColor3 = piece and Gear.colors[piece.Rarity] or GOLD, ImageTransparency = 0.35, AnchorPoint = CENTER, Position = UDim2.new(0, SHAPE, 0.5, 0), Size = UDim2.fromOffset(size * 1.5, size * 1.5) })
		image(box, { Name = "Shape", Image = piece and Gear.image(piece) or Images[info.icon], ImageColor3 = piece and WHITE or SHADOW, AnchorPoint = CENTER, Position = UDim2.new(0, SHAPE, 0.5, 0), Size = UDim2.fromOffset(size, size), ZIndex = 2 })
		local main = {}
		for _, stat in info.main do table.insert(main, Gear.stats[stat].name) end
		local words = { { name, UIKit.BOLD, 18, WHITE }, { #main > 1 and "Speed or crit" or main[1], UIKit.REGULAR, 14, MUTED } }
		for _, source in piece and { "In your bag" } or sources(name) do table.insert(words, { source, UIKit.BOLD, 13, piece and UIKit.GREEN or GOLD }) end
		local line = math.min(20, (tall - 12) / #words)
		for n, word in words do
			label(box, { Text = word[1], FontFace = word[2], TextSize = word[3], TextColor3 = word[4], Position = UDim2.new(0, WORDS, 0.5, (n - 1 - #words / 2) * line), Size = UDim2.new(1, -WORDS - 4, 0, line), ZIndex = 2 })
		end
		UIKit.enter(box, 0, 16, i * 0.04)
	end
	local fights = UIKit.textButton(page, { Name = "ToFights", Text = "Show me the fights  ›", TextSize = 17, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(0.62, -6, 0, foot) }, Guide)
	local shop = UIKit.textButton(page, { Name = "ToShop", Text = "Shop  ›", TextSize = 17, AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.new(0.38, -6, 0, foot), BackgroundColor3 = INK, BackgroundTransparency = 0.2, TextColor3 = GOLD }, function()
		Audio.play("ui.open")
		Menus.open("Shop", ShopMenu, function() return Wipe.STARS end)
	end)
	UIKit.stroke(shop, GOLD, 1.5, 0.3)
	UIKit.enter(fights, 0, 16, 0.2)
	UIKit.enter(shop, 0, 16, 0.24)
	return page
end
