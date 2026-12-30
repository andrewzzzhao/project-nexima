-- The shop: a gift for every day, Coins for Gems, and equipment for the materials that fountain and rebirths leave behind. A friend
-- looks after it. Nothing here is built anew when something is bought: tiles open, coins fly, and buttons change their colour.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Gear = require(Data.Gear)
local Images = require(Data.Images)
local Items = require(Data.Items)
local Shop = require(Data.Shop)
local Client = script.Parent
local Audio = require(Client.Audio)
local Flight = require(Client.Flight)
local Menus = require(Client.Menus)
local PlayerState = require(Client.PlayerState)
local ShopStall = require(Client.ShopStall)
local UIKit = require(Client.UIKit)
local Parts = require(Client.HeroGrowth.Parts)

local new, label, image, frame = UIKit.new, UIKit.label, UIKit.image, UIKit.frame
local INK, GOLD, WHITE, MUTED, BLUE = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED, UIKit.BLUE
local CENTER, MIDDLE = Vector2.new(0.5, 0.5), Enum.TextXAlignment.Center

local GAP, IN_ROW = 12, 4 -- between the cards, and how many stand in a row
local SMALL, LARGE = 0.14, 0.3 -- seconds that a tile needs to jump open and to come back
local STAMP = -14 -- degrees that the stamp on a gift is turned
-- What the friend says
local MEETS = 1.05 -- seconds until she has come out of the dark and says something
local GIFT, HELLO, COINS, TRADE = "Your gift is here.\nGo on, open it!", "Good to see you!\nHave a look around.", "Counted twice,\nI promise.", "Deal! I know who\nneeds these."
-- The ground of the cards: for Coins, for materials, and the gift that can be taken
local VIOLET, TEAL, READY = Color3.fromRGB(62, 48, 124), Color3.fromRGB(34, 62, 118), { Color3.fromRGB(138, 104, 226), Color3.fromRGB(70, 50, 146) }

local function look(kind) return kind == "Gems" and BLUE or kind == "Coins" and GOLD or Gear.colors[Items[kind].rarity]:Lerp(WHITE, 0.35) end
local function named(kind) return Items[kind] and Items[kind].name or kind end

-- The painted picture of something as { Image, ImageColor3 }, or its white sign in its colour as long as nobody has painted it.
local function picture(kind)
	local painted = Images.goods[kind] or Images.things[kind]
	if painted and painted ~= "" then return { Image = painted } end
	return { Image = Images[Items[kind] and Items[kind].image or kind] or Images.Coins, ImageColor3 = Items[kind] and look(kind) or kind == "Gems" and BLUE or GOLD:Lerp(WHITE, 0.25) }
end

local function place(properties, more)
	for key, value in more do properties[key] = value end
	return properties
end

-- A dark card with an edge in some colour.
local function newCard(parent, name, ground, color, properties)
	local card = frame(parent, place({ Name = name, BackgroundColor3 = WHITE }, properties))
	UIKit.round(card, 14)
	UIKit.stroke(card, color, 1.5, 0.45)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(ground, INK) }, card)
	return card
end

-- A button with a price: a sign and an amount. stars: how many the piece has that one gets, in a row above. Returns the button and
-- a function that tells it whether the player can pay: what they can't is dark.
local function priceButton(card, properties, kind, amount, stars, onPressed)
	local bright = properties.BackgroundColor3 or GOLD
	local button = UIKit.textButton(card, place({ Text = "" }, properties), onPressed)
	local edge = UIKit.stroke(button, bright, 1.5, 0.6)
	local price = frame(button, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, stars and -4 or 0), Size = UDim2.new(1, 0, stars and 0 or 1, stars and 24 or 0), BackgroundTransparency = 1 })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, price)
	local signs = { image(price, { LayoutOrder = 1, Image = Images[Items[kind] and Items[kind].image or kind], Size = UDim2.fromOffset(21, 21) }) }
	local text = label(price, { LayoutOrder = 2, Text = UIKit.commas(amount), FontFace = UIKit.BOLD, TextSize = 18, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24) })
	if stars then
		local row = UIKit.stars(button, stars, 14, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6) })
		for _, star in row:GetChildren() do
			if star:IsA("ImageLabel") then table.insert(signs, star) end
		end
	end
	return button, function(enough)
		local color = enough and INK or MUTED
		UIKit.tween(button, 0.25, { BackgroundColor3 = enough and bright or INK })
		edge.Transparency, text.TextColor3 = enough and 1 or 0.65, color
		for _, sign in signs do sign.ImageColor3 = color end
	end
end

-- "5 h 12 min" until the next day.
local function wait()
	local minutes = math.ceil(Shop.wait() / 60)
	return minutes >= 60 and `{minutes // 60} h {minutes % 60} min` or `{minutes} min`
end

-- One of the seven gifts. Returns its tile, and functions that bring it up to date and that open it.
local function giftTile(parent, i, info, spot)
	local kind, color = info[1], look(info[1])
	local tile = frame(parent, place({ Name = "Day" .. i, BackgroundColor3 = WHITE }, spot))
	UIKit.round(tile, 12)
	local tint, edge = new("UIGradient", { Rotation = 90 }, tile), UIKit.stroke(tile, color, 1, 0.6)
	local scale = new("UIScale", {}, tile)
	local tall = spot.Size.Y.Offset
	local size, seat = tall * 0.6, UDim2.new(0.5, 0, 0.5, -10)
	local light = image(tile, { Image = Images.glow, ImageColor3 = color, AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(size * 2, size * 2) })
	local thing = image(tile, place(picture(kind), { Name = "Thing", AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(size, size), ZIndex = 2 }))
	label(tile, { Text = tostring(i), FontFace = UIKit.BOLD, TextSize = 14, TextColor3 = MUTED, Position = UDim2.fromOffset(9, 5), Size = UDim2.fromOffset(20, 16), ZIndex = 2 })
	local amount = label(tile, { Text = UIKit.commas(info[2]), FontFace = UIKit.BOLD, TextSize = 17, TextXAlignment = MIDDLE, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -5), Size = UDim2.new(1, 0, 0, 20), ZIndex = 2 })
	local stamp = image(tile, { Name = "Stamp", Image = Images.star, ImageColor3 = GOLD, AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(size, size), Rotation = STAMP, Visible = false, ZIndex = 3 })
	local opening, waiting, beats = false, nil, {}

	local function tell(state) -- "taken", "now" or "later"
		if opening then
			waiting = state
			return
		end
		for _, beat in beats do beat:Cancel() end
		table.clear(beats)
		local now, taken = state == "now", state == "taken"
		tint.Color = now and ColorSequence.new(READY[1], READY[2]) or ColorSequence.new(INK:Lerp(VIOLET, taken and 0.25 or 1), INK)
		edge.Color, edge.Thickness, edge.Transparency = now and WHITE or color, now and 2.5 or 1, now and 0 or taken and 0.85 or 0.6
		light.ImageTransparency, amount.TextColor3 = now and 0.2 or taken and 1 or 0.7, taken and MUTED or WHITE
		thing.ImageTransparency, thing.Position, thing.Size, stamp.Visible = taken and 0.75 or 0, seat, UDim2.fromOffset(size, size), taken
		if not now then return end
		table.insert(beats, UIKit.pulse(edge, 0.8, { Color = GOLD }))
		table.insert(beats, UIKit.pulse(thing, 0.8, { Position = seat - UDim2.fromOffset(0, 5) }))
		table.insert(beats, UIKit.pulse(light, 0.8, { ImageTransparency = 0.5 }))
	end
	-- It jumps up, what is in it bursts out of it, and a stamp lands on it. burst() runs when it is open.
	local function open(burst)
		opening = true
		for _, beat in beats do beat:Cancel() end
		tile.ZIndex = 6
		UIKit.tween(scale, SMALL, { Scale = 1.3 }, Enum.EasingStyle.Quad).Completed:Wait()
		burst()
		local flash = image(tile, { Image = Images.sparkle, ImageColor3 = color:Lerp(WHITE, 0.5), AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(size, size), ZIndex = 4 })
		UIKit.tween(flash, 0.45, { Size = UDim2.fromOffset(size * 4, size * 4), Rotation = 80, ImageTransparency = 1 }, Enum.EasingStyle.Quad)
		UIKit.tween(thing, 0.2, { Size = UDim2.fromOffset(size * 1.5, size * 1.5), ImageTransparency = 1 }, Enum.EasingStyle.Quad)
		UIKit.tween(light, 0.3, { ImageTransparency = 1 })
		UIKit.tween(scale, LARGE, { Scale = 1 }, Enum.EasingStyle.Back)
		task.wait(0.42)
		if not tile.Parent then return end
		opening = false
		tell(waiting or "taken")
		stamp.Visible, stamp.Size, stamp.ImageTransparency = true, UDim2.fromOffset(size * 3, size * 3), 1
		UIKit.tween(stamp, 0.16, { Size = UDim2.fromOffset(size, size), ImageTransparency = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Wait()
		Audio.play("grow.wear", 0.8)
		flash:Destroy()
		scale.Scale = 0.9
		UIKit.tween(scale, LARGE, { Scale = 1 }, Enum.EasingStyle.Back)
		tile.ZIndex = 1
	end
	return tile, tell, open
end

return function(root)
	local phone = UIKit.onPhone()
	local side, bottom = phone and 24 or 40, phone and 12 or 24
	local keeper = phone and 250 or 300 -- how wide the part is where the friend stands
	local width = root.Size.X.Offset - 2 * side - keeper
	Menus.shade(root, 0, 130)
	local veil = frame(root, { Name = "Veil", Position = UDim2.fromOffset(side + keeper - 70, -60), Size = UDim2.new(1, 200 - keeper, 1, 120), BackgroundColor3 = INK, ZIndex = 0 })
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 0.35), NumberSequenceKeypoint.new(1, 0.25) }) }, veil)
	local top, middle = Menus.header(root, "Coins", "Shop", "Trade what you have for what you need.", side + keeper)
	local tall = root.Size.Y.Offset - top - bottom
	local free = frame(root, { Name = "Stage", Position = UDim2.fromOffset(side - 10, top), Size = UDim2.fromOffset(keeper, tall), BackgroundTransparency = 1, ZIndex = 0 })
	local offers = select(3, Shop.gift(PlayerState.data)) -- whether today's gift is still there
	local stall = ShopStall.new(free, offers)
	local amounts = {}
	for i, info in { { "Coins", GOLD }, { "Gems", BLUE } } do
		amounts[info[1]] = Parts.purse(root, info[1], info[2], { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -36 - (phone and 62 or 48) - 14 - (i - 1) * 154, 0, middle) })
	end
	local page = frame(root, { Name = "Page", Position = UDim2.fromOffset(side + keeper, top), Size = UDim2.fromOffset(width, tall), BackgroundTransparency = 1 })
	local act = Parts.asking(root, UDim2.new(0, side + keeper + width / 2, 0, top + 34))

	---- What the friend says, in a bubble over her head

	local bubble = frame(root, { Name = "Bubble", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(side - 10 + keeper / 2, top + tall * 0.3), Size = UDim2.fromOffset(phone and 214 or 206, 58), BackgroundColor3 = WHITE, BackgroundTransparency = 0.04, ZIndex = 3 })
	UIKit.round(bubble, 16)
	frame(bubble, { AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 1, -1), Size = UDim2.fromOffset(14, 14), Rotation = 45, BackgroundColor3 = WHITE, BackgroundTransparency = 0.04, ZIndex = 0 })
	local words = label(bubble, { FontFace = UIKit.BOLD, TextSize = 16, TextColor3 = INK, TextXAlignment = MIDDLE, Size = UDim2.fromScale(1, 1) })
	local function speak(text)
		words.Text = text
		stall:speak(text)
		bubble.Visible, bubble.Size = true, UDim2.fromOffset(bubble.Size.X.Offset, 18 + 20 * #string.split(text, "\n"))
		UIKit.pop(bubble)
	end

	---- Amounts at the top. What still flies there isn't counted yet

	local flying = {}
	local function count()
		for kind, text in amounts do
			if not flying[kind] then UIKit.count(text, PlayerState.data[kind]) end
		end
	end
	local function send(kind, from, goal, pieces)
		Flight.into(root, picture(kind), Flight.spot(from, root), goal, pieces, function()
			flying[kind] = nil
			Audio.play("grow.trade", 1.15)
			if kind == "Coins" or kind == "Gems" then count() end
		end)
	end

	---- The gift of the day

	local update
	local tiles, stocks = {}, {} -- stocks: what tells how much of a material there is
	local high = phone and 146 or 166 -- of the part with the gifts
	local gifts = newCard(page, "Gifts", VIOLET:Lerp(INK, 0.35), GOLD, { Size = UDim2.new(1, 0, 0, high) })
	label(gifts, { Text = "Daily gift", FontFace = UIKit.TITLE, TextSize = 25, Position = UDim2.fromOffset(18, 10), Size = UDim2.fromOffset(170, 32) })
	label(gifts, { Text = "One a day, and none is ever lost.", TextSize = 15, TextColor3 = MUTED, Position = UDim2.fromOffset(186, 17), Size = UDim2.fromOffset(280, 20) })
	local take = UIKit.textButton(gifts, { Name = "Take", TextSize = 17, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(250, phone and 46 or 40) }, function()
		local gift, number, there = Shop.gift(PlayerState.data)
		if not there then return end
		local kind = gift[1]
		flying[kind] = true
		if not act("Gift", tostring(number)) then
			flying[kind] = nil
			return
		end
		Audio.play("grow.great")
		stall:deal(true)
		speak(`{UIKit.commas(gift[2])} {named(kind)} for you.\nSee you tomorrow!`)
		tiles[number].open(function() send(kind, tiles[number].tile, (amounts[kind] or stocks[kind]).Parent, kind == "Coins" and 10 or 6) end)
	end)
	local line = UIKit.stroke(take, GOLD, 1.5, 1)
	local head = phone and 60 or 56
	local cell = (width - 20 - 6 * 8) / 7
	for i, info in Shop.gifts do
		local tile, tell, open = giftTile(gifts, i, info, { Position = UDim2.fromOffset(10 + (i - 1) * (cell + 8), head), Size = UDim2.fromOffset(cell, high - head - 10) })
		tiles[i] = { tile = tile, tell = tell, open = open }
	end

	---- Everything with a price

	local title = phone and 0 or 28 -- the height of the words above a row
	local height = (tall - high - 2 * (GAP + title)) / 2
	local foot = phone and 54 or 48
	local shelf = frame(page, { Name = "Shelf", Position = UDim2.fromOffset(0, high + GAP), Size = UDim2.new(1, 0, 0, tall - high - GAP), BackgroundTransparency = 1 })
	local function row(i) return (i - 1) * (height + GAP + title) + title end
	if not phone then
		for i, text in { "Coins", "Equipment for materials" } do
			UIKit.outlined(label(shelf, { Text = text, FontFace = UIKit.BOLD, TextSize = 17, Position = UDim2.fromOffset(4, row(i) - title), Size = UDim2.fromOffset(400, 22) }))
		end
	end
	local wide = (width - GAP * (IN_ROW - 1)) / IN_ROW -- of a card
	local stands = height - foot > wide * 0.75 -- on a tablet they are higher, and the words are below the picture
	-- What every card has: a large picture, and beside it its name and a line below that. Returns the card, the line, and where buttons go
	local function offer(i, line, name, color, thing, words, below)
		local card = newCard(shelf, name, (line == 2 or name == "Materials") and TEAL or VIOLET, color, { Position = UDim2.new((i - 1) / IN_ROW, (i - 1) / IN_ROW * GAP, 0, row(line)), Size = UDim2.new(1 / IN_ROW, -GAP * (IN_ROW - 1) / IN_ROW, 0, height) })
		local size = stands and math.min(wide - 40, height - foot - 96) or height - foot - 24
		local seat = UDim2.fromOffset(stands and wide / 2 or 10 + size / 2, 9 + size / 2)
		image(card, { Image = Images.glow, ImageColor3 = color, ImageTransparency = 0.4, AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(size * 1.7, size * 1.7) })
		local sign = image(card, place(table.clone(thing), { Name = "Sign", AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(size, size), ZIndex = 2 }))
		local x, y, high = stands and 6 or size + 18, stands and size + 34 or size / 2 + 12, stands and 24 or size / 2 + 2
		local align = stands and MIDDLE or Enum.TextXAlignment.Left
		label(card, { Text = words, FontFace = UIKit.BOLD, TextSize = 17, TextXAlignment = align, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Bottom, Position = UDim2.fromOffset(x, y - 4 - high), Size = UDim2.new(1, -x - 6, 0, high), ZIndex = 2 })
		local text = label(card, { Name = "Line", Text = below, FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = color:Lerp(WHITE, 0.3), TextXAlignment = align, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(x, y), Size = UDim2.new(1, -x - 6, 0, stands and 20 or size / 2), ZIndex = 2 })
		UIKit.glide(card, 0, 90, 0.05 + 0.03 * (i + line * 2))
		return card, text, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 9, 1, -9), Size = UDim2.new(1, -18, 0, foot) }, sign
	end
	local paid = {} -- { kind, amount, function that tells whether there is enough }
	local function poor(button, kind)
		Audio.play("ui.deny")
		speak(`Not enough\n{named(kind)} yet.\nWon fights bring some.`)
		Parts.shake(button)
	end
	-- buys something. done(what the server gave) runs if it worked. button and cost: what was pressed, and what it costs
	local function buy(id, cost, button, done)
		if Shop.has(PlayerState.data, cost[1]) < cost[2] then return poor(button, cost[1]) end
		local got = act("Shop", id)
		if got then
			stall:deal(false)
			done(got)
		end
	end

	local base = Shop.coins[1]
	for i, info in Shop.coins do
		local card, _, spot, sign = offer(i, 1, info.id, GOLD, picture(info.id), info.name, `{UIKit.commas(info.gives[2])} Coins`)
		local more = math.round((info.gives[2] / info.cost[2]) / (base.gives[2] / base.cost[2]) * 100 - 100)
		if more > 0 then
			local tag = label(card, { Text = `+{more}%`, FontFace = UIKit.BOLD, TextSize = 14, TextColor3 = INK, TextXAlignment = MIDDLE, BackgroundTransparency = 0, BackgroundColor3 = GOLD, Position = UDim2.fromOffset(-5, -7), Size = UDim2.fromOffset(50, 21), Rotation = -8, ZIndex = 4 })
			UIKit.round(tag)
		end
		local button, tell
		button, tell = priceButton(card, place(spot, { Name = "Buy" .. info.id }), info.cost[1], info.cost[2], nil, function()
			flying.Coins = true
			buy(info.id, info.cost, button, function()
				speak(COINS)
				UIKit.bump(sign)
				send("Coins", sign, amounts.Coins.Parent, 4 + 3 * i)
			end)
			task.delay(1, function() -- they have flown, or nothing came of it
				flying.Coins = nil
				if root.Parent then count() end
			end)
		end)
		table.insert(paid, { info.cost[1], info.cost[2], tell })
	end

	local color = Gear.colors[2]
	local _, left, under, heap = offer(IN_ROW, 1, "Materials", color, picture("Stardust"), "All materials", "")
	local trade = UIKit.textButton(heap.Parent, place(under, { Name = "Trade", TextSize = 17, TextTruncate = Enum.TextTruncate.AtEnd }), function()
		if act("Materials", "all") then
			Audio.play("grow.trade")
			stall:deal(false)
			speak(TRADE)
			send("Coins", heap, amounts.Coins.Parent, 8)
		end
	end)
	local tradeEdge = UIKit.stroke(trade, GOLD, 1.5, 1)

	for i, info in Shop.gear do
		local slot = Gear.slots[info.slot]
		local gives = #slot.main > 1 and "Speed or crit" or Gear.stats[slot.main[1]].name
		local card, text, below, sign = offer(i, 2, info.slot, look(info.material), { Image = Gear.image({ Slot = info.slot, Rarity = 4 }) }, info.slot, gives)
		local pile = frame(card, { Name = "Stock", Position = text.Position + UDim2.fromOffset(stands and wide / 2 - 34 or 0, 19), Size = UDim2.fromOffset(90, 24), BackgroundTransparency = 1, ZIndex = 2 })
		image(pile, place(picture(info.material), { Position = UDim2.fromOffset(-3, 0), Size = UDim2.fromOffset(24, 24) }))
		stocks[info.material] = label(pile, { Name = "Amount", FontFace = UIKit.BOLD, TextSize = 17, Position = UDim2.fromOffset(25, 0), Size = UDim2.new(1, -25, 1, 0) })
		for k, piece in Shop.pieces do
			local id, button, tell = info.slot .. piece.rarity, nil, nil
			local spot = { Name = "Buy" .. id, BackgroundColor3 = Gear.colors[piece.rarity]:Lerp(WHITE, 0.25), AnchorPoint = below.AnchorPoint, Position = UDim2.new((k - 1) / 2, k == 1 and 9 or 4, 1, -9), Size = UDim2.new(0.5, -13, 0, foot) }
			button, tell = priceButton(card, spot, info.material, piece.amount, piece.rarity, function()
				buy(id, { info.material, piece.amount }, button, function(got)
					local told = { Gear.name(got.piece) }
					for _, amount in Gear.amounts(got.piece) do table.insert(told, `{Gear.stats[amount[1]].name} +{Gear.text(amount[1], amount[2])}`) end
					Audio.play("result.drop", 0.9 + 0.1 * got.piece.Rarity)
					speak(table.concat(told, "\n"))
					UIKit.bump(sign)
					Parts.shine(card, 14)
				end)
			end)
			table.insert(paid, { info.material, piece.amount, tell })
		end
	end

	function update()
		local data = PlayerState.data
		if not data then return end
		count()
		local gift, number, there = Shop.gift(data)
		-- After the seventh one all of them stay taken until the next day begins
		local taken = there and number - 1 or data.Gift.Count > 0 and (data.Gift.Count - 1) % #Shop.gifts + 1 or 0
		for i, tile in tiles do tile.tell(i <= taken and "taken" or i == number and there and "now" or "later") end
		take.Text = there and `Take {UIKit.commas(gift[2])} {named(gift[1])}` or `Next one in {wait()}`
		take.BackgroundColor3, take.TextColor3, line.Transparency = there and GOLD or INK, there and INK or MUTED, there and 1 or 0.7

		for _, info in paid do info[3](Shop.has(data, info[1]) >= info[2]) end
		for material, text in stocks do text.Text = `× {Shop.has(data, material)}` end
		local coins, amount = 0, 0
		for id, item in Items do
			if not item.coins then continue end
			coins += item.coins * (data.Inventory[id] or 0)
			amount += data.Inventory[id] or 0
		end
		left.Text = `You have {amount}`
		trade.Text = coins > 0 and `+{UIKit.commas(coins)} Coins` or "None left"
		trade.BackgroundColor3, trade.TextColor3, tradeEdge.Transparency = coins > 0 and GOLD or INK, coins > 0 and INK or MUTED, coins > 0 and 1 or 0.7
	end
	update()
	UIKit.glide(gifts, 0, -90, 0.05)
	UIKit.select(root, "Take")

	local changed = PlayerState.changed:Connect(update)
	local open = true
	bubble.Visible = false
	task.delay(MEETS, function() -- when one sees her, or nobody would see her lips move
		if open and not bubble.Visible then speak(offers and GIFT or HELLO) end
	end)
	task.spawn(function() -- the time until the next gift, and the gift itself once that is over
		while open do
			task.wait(10)
			if open then update() end
		end
	end)
	return function()
		open = false
		changed:Disconnect()
		stall:destroy()
	end
end
