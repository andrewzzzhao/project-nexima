-- Pieces that the pages share on which a player grows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Gear = require(Data.Gear)
local Images = require(Data.Images)
local Client = script.Parent.Parent
local Audio = require(Client.Audio)
local PlayerState = require(Client.PlayerState)
local UIKit = require(Client.UIKit)

local Parts = {}

local new, label, image = UIKit.new, UIKit.label, UIKit.image
local INK, GOLD, WHITE, MUTED = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED
local CENTER = Vector2.new(0.5, 0.5)
local SAY_TIME = 2.4

-- The way back and the title, at the top of a page that lies over a menu. Returns the height of their middle, how high the
-- buttons there are, and how far down they reach.
function Parts.header(page, root, title, subtitle, onBack)
	local phone = UIKit.onPhone()
	local strip, free = UIKit.topbar(root)
	local middle, size, x = phone and strip / 2 or strip + 34, phone and 62 or 48, phone and free + 12 or 36
	local back = new("TextButton", { Name = "Back", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(x, middle), Size = UDim2.fromOffset(size, size), BackgroundColor3 = INK, BackgroundTransparency = 0.25, Text = "‹", FontFace = UIKit.BOLD, TextSize = 38, TextColor3 = WHITE }, page)
	UIKit.round(back)
	UIKit.stroke(back, GOLD, 1.5, 0.3)
	UIKit.pressable(back, onBack)
	x += size + 14
	label(page, { Text = title, FontFace = UIKit.TITLE, TextSize = 34, Position = UDim2.fromOffset(x, middle - (phone and 18 or 26)), Size = UDim2.fromOffset(360, 36) })
	if not phone then
		label(page, { Text = subtitle, TextSize = 14, TextColor3 = MUTED, Position = UDim2.fromOffset(x + 2, middle + 10), Size = UDim2.fromOffset(620, 18) })
	end
	return middle, size, phone and strip + 4 or strip + 84
end

-- For a page that asks the server for things, one at a time. place: the middle of the lower edge of what it has to say.
-- Returns act(itemType, text), which waits for the answer and returns it if all went well, and say(text, good).
function Parts.asking(page, place)
	local note
	local function say(text, good)
		if note then note:Destroy() end
		if not good then Audio.play("ui.deny") end
		local mine = label(page, { Name = "Note", Text = text, FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = good and UIKit.GREEN or UIKit.RED, TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 0.08, BackgroundColor3 = INK, AnchorPoint = Vector2.new(0.5, 1), Position = place, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(380, 38), ZIndex = 8 })
		new("UIPadding", { PaddingLeft = UDim.new(0, 22), PaddingRight = UDim.new(0, 22) }, mine)
		note = mine
		UIKit.round(mine)
		UIKit.stroke(mine, mine.TextColor3, 1.5, 0.3)
		UIKit.tween(mine, 0.25, { Position = place - UDim2.fromOffset(0, 10) })
		task.delay(SAY_TIME, function()
			if note == mine then note = nil end
			mine:Destroy()
		end)
	end
	local asking = false
	local function act(itemType, text)
		if asking then return nil end
		asking = true
		local result = PlayerState.buy(itemType, text)
		asking = false
		if not page.Parent then return nil end
		if not result.ok then say(result.message) end
		return result.ok and result or nil
	end
	return act, say
end

-- Hides what a menu shows while a page lies over it, but the things with a name in stays. Returns a function that shows
-- it again.
function Parts.cover(root, stays)
	local hidden = {}
	for _, item in root:GetChildren() do
		if item:IsA("GuiObject") and item.Visible and not stays[item.Name] then
			item.Visible = false
			table.insert(hidden, item)
		end
	end
	return function()
		for _, item in hidden do item.Visible = true end
	end
end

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
	image(button, { Image = Gear.image(piece), AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0.5, -5), Size = UDim2.fromScale(0.6, 0.6) })
	-- The stars stand on a dark foot, or gold ones would be lost on a gold tile
	local foot = UIKit.frame(button, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK })
	UIKit.round(foot, 12)
	local point, top = NumberSequenceKeypoint.new, 1 - 16 / size
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ point(0, 1), point(top, 1), point(top + 0.001, 0.25), point(1, 0.25) }) }, foot)
	UIKit.stars(foot, piece.Rarity, 12, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2) })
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
	local size = button.TextSize
	local row = UIKit.frame(button, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }) -- not in the button itself: UIKit.pressable puts a light in there
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	local function text(order) return label(row, { LayoutOrder = order, FontFace = UIKit.BOLD, TextSize = size, TextColor3 = INK, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24) }) end
	local title, coin = text(1), image(row, { LayoutOrder = 2, Image = Images.Coins, ImageColor3 = INK, Size = UDim2.fromOffset(size + 3, size + 3) })
	local price = text(3)
	return button, function(words, coins, open, gain)
		title.Text = words
		coin.Visible, price.Visible = coins ~= nil, coins ~= nil
		price.Text = coins and (gain and "+" or "") .. UIKit.commas(coins) or ""
		button.BackgroundColor3 = open and (properties.BackgroundColor3 or GOLD) or MUTED
	end
end

-- A button that has to be held for some seconds, so that nobody presses it by accident. Letting go starts over. onDone()
-- runs once it is full, and onFill(share) whenever it gets fuller or empties. Keyboards and gamepads hold Return or A.
function Parts.holdButton(parent, text, properties, seconds, onDone, onFill)
	local button = new("TextButton", { AutoButtonColor = false, Text = "", BackgroundColor3 = GOLD, ClipsDescendants = true }, parent)
	for key, value in properties do button[key] = value end
	UIKit.round(button)
	local cover = UIKit.frame(button, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.25 })
	UIKit.round(cover)
	label(button, { Text = text, FontFace = UIKit.BOLD, TextSize = 20, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	local point = NumberSequenceKeypoint.new
	local edge = new("UIGradient", { Offset = Vector2.new(-0.5, 0), Transparency = NumberSequence.new({ point(0, 0), point(0.499, 0), point(0.5, 1), point(1, 1) }) }, cover)
	if onFill then edge:GetPropertyChangedSignal("Offset"):Connect(function() onFill(edge.Offset.X + 0.5) end) end
	local filling
	local function hold(on)
		if on == (filling ~= nil) then return end
		if not on then
			filling:Cancel()
			filling = nil
			UIKit.tween(edge, 0.2, { Offset = Vector2.new(-0.5, 0) })
			return
		end
		Audio.play("gather", 0.8)
		filling = UIKit.tween(edge, seconds, { Offset = Vector2.new(0.5, 0) }, Enum.EasingStyle.Linear)
		filling.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed then onDone() end
		end)
	end
	button:GetPropertyChangedSignal("GuiState"):Connect(function() hold(button.GuiState == Enum.GuiState.Press) end)
	local context = new("InputContext", { Priority = 4200, Sink = true }, button)
	local action = new("InputAction", { Name = "Hold" }, context)
	for _, key in { Enum.KeyCode.Return, Enum.KeyCode.ButtonA } do new("InputBinding", { KeyCode = key }, action) end
	action.Pressed:Connect(function() hold(true) end)
	action.Released:Connect(function() hold(false) end)
	return button
end

-- How much a player has of something, as a pill with its sign. Returns the text with the amount.
function Parts.purse(parent, kind, color, properties)
	local pill = UIKit.frame(parent, { Name = kind, Size = UDim2.fromOffset(142, 38), BackgroundColor3 = INK, BackgroundTransparency = 0.25 })
	for key, value in properties do pill[key] = value end
	UIKit.round(pill)
	UIKit.stroke(pill, color, 1.5, 0.4)
	image(pill, { Image = Images[kind], ImageColor3 = color, Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(22, 22) })
	return label(pill, { Name = "Amount", FontFace = UIKit.BOLD, TextSize = 18, Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -48, 1, 0) })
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
	if not gui:IsDescendantOf(game) then return end -- the page may have changed while the server answered
	local cover = UIKit.frame(gui, { Name = "Shine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 5 })
	UIKit.round(cover, radius)
	local point = NumberSequenceKeypoint.new
	local light = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1, 0), Transparency = NumberSequence.new({ point(0, 1), point(0.35, 1), point(0.5, 0.35), point(0.65, 1), point(1, 1) }) }, cover)
	UIKit.tween(light, 0.6, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine).Completed:Wait()
	cover:Destroy()
end

return Parts
