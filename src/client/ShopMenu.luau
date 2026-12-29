-- The shop: a gift for every day, Coins for Gems, and equipment for the materials that fountain and rebirths leave behind.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Gear = require(Data.Gear)
local Images = require(Data.Images)
local Items = require(Data.Items)
local Shop = require(Data.Shop)
local Client = script.Parent
local Ambience = require(Client.Ambience)
local Audio = require(Client.Audio)
local Menus = require(Client.Menus)
local PlayerState = require(Client.PlayerState)
local UIKit = require(Client.UIKit)
local Parts = require(Client.HeroGrowth.Parts)

local new, label, image, frame = UIKit.new, UIKit.label, UIKit.image, UIKit.frame
local INK, GOLD, WHITE, MUTED, BLUE = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED, UIKit.BLUE
local CENTER, MIDDLE = Vector2.new(0.5, 0.5), Enum.TextXAlignment.Center

local GIFTS, GAP, IN_ROW = 320, 14, 4 -- how wide the part with the gifts is, and the cards beside it

local function look(kind) return kind == "Gems" and BLUE or kind == "Coins" and GOLD or Gear.colors[Items[kind].rarity]:Lerp(WHITE, 0.35) end
local function picture(kind) return Images[Items[kind] and Items[kind].image or kind] end
local function named(kind) return Items[kind] and Items[kind].name or kind end

-- A dark card with the light of a colour in it.
local function newCard(parent, name, color, properties)
	local card = frame(parent, { Name = name, BackgroundColor3 = WHITE })
	for key, value in properties do card[key] = value end
	UIKit.round(card, 14)
	UIKit.stroke(card, color, 1.5, 0.45)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(INK:Lerp(color, 0.34), INK) }, card)
	return card
end

-- A button with a price: a sign and an amount. stars: how many the piece has that one gets, in a row above.
local function priceButton(card, properties, kind, amount, enough, stars, onPressed)
	local button = UIKit.textButton(card, { Text = "", BackgroundColor3 = enough and GOLD or MUTED }, onPressed)
	for key, value in properties do button[key] = value end
	local price = frame(button, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, stars and -5 or 0), Size = UDim2.new(1, 0, stars and 0 or 1, stars and 24 or 0), BackgroundTransparency = 1 })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, price)
	image(price, { LayoutOrder = 1, Image = picture(kind), ImageColor3 = INK, Size = UDim2.fromOffset(21, 21) })
	label(price, { LayoutOrder = 2, Text = UIKit.commas(amount), FontFace = UIKit.BOLD, TextSize = 18, TextColor3 = INK, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24) })
	if stars then
		local row = UIKit.stars(button, stars, 14, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 7) })
		for _, star in row:GetChildren() do
			if star:IsA("ImageLabel") then star.ImageColor3 = INK end
		end
	end
	return button
end

-- "5 h 12 min" until the next day.
local function wait()
	local minutes = math.ceil(Shop.wait() / 60)
	return minutes >= 60 and `{minutes // 60} h {minutes % 60} min` or `{minutes} min`
end

return function(root)
	local phone = UIKit.onPhone()
	local side, bottom = phone and 24 or 40, phone and 12 or 24
	local veil = frame(root, { Name = "Veil", Position = UDim2.fromOffset(-200, -60), Size = UDim2.new(1, 400, 1, 120), BackgroundColor3 = WHITE, ZIndex = 0 })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(UIKit.PANEL, INK), Transparency = NumberSequence.new(0.12, 0.04) }, veil)
	local top, middle = Menus.header(root, "Coins", "Shop", "Trade what you have for what you need.")
	local amounts = {}
	for i, info in { { "Coins", GOLD }, { "Gems", BLUE } } do
		amounts[info[1]] = Parts.purse(root, info[1], info[2], { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -36 - (phone and 62 or 48) - 14 - (i - 1) * 154, 0, middle) })
	end
	local page = frame(root, { Name = "Page", Position = UDim2.fromOffset(side, top), Size = UDim2.new(1, -2 * side, 1, -top - bottom), BackgroundTransparency = 1 })
	local tall = root.Size.Y.Offset - top - bottom
	local act, say = Parts.asking(root, UDim2.new(0.5, GIFTS / 2, 0, top + 34))
	local content, clock

	---- The gift of the day

	local function takeGift(number)
		local got = act("Gift", tostring(number))
		if not got then return end
		Audio.play("grow.great")
		say(`{got.amount} {named(got.kind)} for you`, true)
	end
	local function gifts(data)
		local gift, number, there = Shop.gift(data)
		local panel = newCard(content, "Gifts", GOLD, { Size = UDim2.new(0, GIFTS, 1, 0) })
		label(panel, { Text = "Daily gift", FontFace = UIKit.TITLE, TextSize = 26, Position = UDim2.fromOffset(20, 12), Size = UDim2.fromOffset(260, 32) })
		label(panel, { Text = "One a day, and none is ever lost.", TextSize = 14, TextColor3 = MUTED, Position = UDim2.fromOffset(21, 44), Size = UDim2.fromOffset(280, 18) })
		local height = phone and 62 or 52
		local cell, row = (GIFTS - 32 - 2 * 10) / 3, (tall - 74 - height - 32 - 2 * 10) / 3
		for i, info in Shop.gifts do
			local last, now, taken = i == #Shop.gifts, i == number and there, i < number
			local color = look(info[1])
			local box = frame(panel, { Name = "Day" .. i, Position = UDim2.fromOffset(16 + (i - 1) % 3 * (cell + 10), 74 + (i - 1) // 3 * (row + 10)), Size = UDim2.fromOffset(last and GIFTS - 32 or cell, row), BackgroundColor3 = WHITE })
			UIKit.round(box, 12)
			new("UIGradient", { Rotation = 90, Color = ColorSequence.new(INK:Lerp(color, now and 0.6 or 0.3), INK:Lerp(color, now and 0.2 or 0.05)) }, box)
			local edge = UIKit.stroke(box, now and WHITE or color, now and 2.5 or 1, now and 0 or 0.6)
			if now then Ambience.breathe(edge, 0.9, { Color = GOLD }) end
			local seat = last and UDim2.fromScale(0.32, 0.5) or UDim2.fromScale(0.5, 0.42)
			local wide = math.min(row * 0.5, last and 66 or 48)
			if not taken then image(box, { Image = Images.glow, ImageColor3 = color, ImageTransparency = now and 0.35 or 0.7, AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(wide * 2.1, wide * 2.1) }) end
			image(box, { Image = taken and Images.star or picture(info[1]), ImageColor3 = taken and GOLD or color:Lerp(WHITE, 0.25), ImageTransparency = taken and 0.35 or 0, AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(wide, wide) })
			label(box, { Text = UIKit.commas(info[2]), FontFace = UIKit.BOLD, TextSize = last and 28 or 16, TextColor3 = taken and MUTED or WHITE, TextXAlignment = last and Enum.TextXAlignment.Left or MIDDLE, AnchorPoint = Vector2.new(0, last and 0.5 or 1), Position = last and UDim2.fromScale(0.5, 0.5) or UDim2.new(0, 0, 1, -6), Size = last and UDim2.fromScale(0.5, 0.5) or UDim2.new(1, 0, 0, 20) })
		end
		local take = UIKit.textButton(panel, { Name = "Take", Text = there and `Take {UIKit.commas(gift[2])} {named(gift[1])}` or `Next one in {wait()}`, TextSize = 17, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -16), Size = UDim2.new(1, -32, 0, height), BackgroundColor3 = there and GOLD or MUTED }, function() takeGift(number) end)
		clock = not there and take or nil
	end

	---- Everything with a price

	local function buy(card, id)
		local got = act("Shop", id)
		if not got then return end
		if got.piece then
			local stats = {}
			for _, amount in Gear.amounts(got.piece) do table.insert(stats, `{Gear.stats[amount[1]].name} {Gear.text(amount[1], amount[2])}`) end
			Audio.play("result.drop", 0.9 + 0.1 * got.piece.Rarity)
			say(`{Gear.name(got.piece)}: {table.concat(stats, ", ")}`, true)
		else
			Audio.play("grow.trade")
		end
		task.spawn(Parts.shine, content:FindFirstChild(card, true), 14)
	end
	local function place(i, row)
		local height = (tall - 2 * 30 - GAP) / 2
		return { Position = UDim2.new((i - 1) / IN_ROW, (i - 1) / IN_ROW * GAP, 0, row * (height + GAP + 30) + 30), Size = UDim2.new(1 / IN_ROW, -GAP * (IN_ROW - 1) / IN_ROW, 0, height) }
	end
	-- What every card has: a sign in its light, a name and a line below it.
	local function offer(parent, name, color, spot, sign, size, title, line)
		local card = newCard(parent, name, color, spot)
		image(card, { Image = Images.glow, ImageColor3 = color, ImageTransparency = 0.45, AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0.5, -52), Size = UDim2.fromOffset(size * 2.3, size * 2.3) })
		image(card, { Name = "Sign", Image = sign, ImageColor3 = color:Lerp(WHITE, 0.3), AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0.5, -52), Size = UDim2.fromOffset(size, size) })
		local foot = phone and 62 or 58
		label(card, { Text = title, FontFace = UIKit.BOLD, TextSize = 17, TextXAlignment = MIDDLE, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -foot - 30), Size = UDim2.new(1, 0, 0, 22) })
		label(card, { Name = "Line", Text = line, FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = color:Lerp(WHITE, 0.25), TextXAlignment = MIDDLE, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -foot - 10), Size = UDim2.new(1, 0, 0, 20) })
		return card, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -10), Size = UDim2.new(1, -20, 0, foot - 10) }
	end

	local function update()
		local data = PlayerState.data
		if not data then return end
		local first, focus = content == nil, GuiService.SelectedObject
		if content then content:Destroy() end
		content = frame(page, { Name = "Content", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
		for kind, text in amounts do UIKit.count(text, data[kind]) end
		gifts(data)
		local shelf = frame(content, { Name = "Shelf", Position = UDim2.fromOffset(GIFTS + 20, 0), Size = UDim2.new(1, -GIFTS - 20, 1, 0), BackgroundTransparency = 1 })
		for i, title in { "Coins", "Equipment for materials" } do
			label(shelf, { Text = title, FontFace = UIKit.BOLD, TextSize = 18, Position = UDim2.fromOffset(4, (i - 1) * (tall / 2 + GAP / 2)), Size = UDim2.fromOffset(400, 24) })
		end

		local base = Shop.coins[1]
		for i, info in Shop.coins do
			local card, seat = offer(shelf, info.id, GOLD, place(i, 0), Images.Coins, 50 + i * 12, info.name, `{UIKit.commas(info.gives[2])} Coins`)
			local more = math.round((info.gives[2] / info.cost[2]) / (base.gives[2] / base.cost[2]) * 100 - 100)
			if more > 0 then
				local tag = label(card, { Text = `+{more}%`, FontFace = UIKit.BOLD, TextSize = 14, TextColor3 = INK, TextXAlignment = MIDDLE, BackgroundTransparency = 0, BackgroundColor3 = GOLD, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(54, 22), ZIndex = 2 })
				UIKit.round(tag)
			end
			priceButton(card, seat, info.cost[1], info.cost[2], Shop.has(data, info.cost[1]) >= info.cost[2], nil, function() buy(info.id, info.id) end).Name = "Buy" .. info.id
		end
		local coins, count = 0, 0
		for id, item in Items do
			coins += (item.coins or 0) * (data.Inventory[id] or 0)
			if item.coins then count += data.Inventory[id] or 0 end
		end
		local color = Gear.colors[2]
		local card, seat = offer(shelf, "Materials", color, place(IN_ROW, 0), Images.Dust, 74, "All materials", count == 1 and "You have 1" or `You have {count}`)
		local trade = UIKit.textButton(card, { Name = "Trade", Text = coins > 0 and `+{UIKit.commas(coins)} Coins` or "None left", TextSize = 17, AnchorPoint = seat.AnchorPoint, Position = seat.Position, Size = seat.Size, BackgroundColor3 = coins > 0 and GOLD or MUTED }, function()
			if act("Materials", "all") then Audio.play("grow.trade") end
		end)
		trade.TextTruncate = Enum.TextTruncate.AtEnd

		for i, info in Shop.gear do
			local has = Shop.has(data, info.material)
			local gear, below = offer(shelf, info.slot, look(info.material), place(i, 1), Images[Gear.slots[info.slot].icon], 74, info.slot, `{named(info.material)}  ·  {has}`)
			for k, piece in Shop.pieces do
				local id = info.slot .. piece.rarity
				local button = priceButton(gear, { Name = "Buy" .. id, AnchorPoint = below.AnchorPoint, Position = UDim2.new((k - 1) / 2, k == 1 and 10 or 4, 1, -10), Size = UDim2.new(0.5, -14, 0, below.Size.Y.Offset) }, info.material, piece.amount, has >= piece.amount, piece.rarity, function() buy(info.slot, id) end)
				if has >= piece.amount then button.BackgroundColor3 = Gear.colors[piece.rarity]:Lerp(WHITE, 0.25) end
			end
		end
		if first then
			UIKit.glide(content.Gifts, -80, 0)
			UIKit.glide(shelf, 80, 0, 0.05)
			UIKit.select(root, "Take")
		elseif focus and not focus:IsDescendantOf(game) then
			UIKit.select(root, focus.Name)
		end
	end
	update()

	local changed = PlayerState.changed:Connect(update)
	local open = true
	task.spawn(function() -- the time until the next gift, and the gift itself once that is over
		while open do
			task.wait(10)
			if not open or not clock then continue end
			local _, _, there = Shop.gift(PlayerState.data)
			if there then update() else clock.Text = `Next one in {wait()}` end
		end
	end)
	return function()
		open = false
		changed:Disconnect()
	end
end
