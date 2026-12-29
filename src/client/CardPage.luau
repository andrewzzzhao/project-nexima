-- The page of the team cards: four places whose cards help the whole team, every card there is, and what the chosen one does. It
-- lies over the team menu.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Cards = require(Data.Cards)
local Enemies = require(Data.Enemies)
local Gear = require(Data.Gear)
local Images = require(Data.Images)
local Stages = require(Data.Stages)
local Client = script.Parent
local Audio = require(Client.Audio)
local CardFace = require(Client.CardFace)
local Flight = require(Client.Flight)
local PlayerState = require(Client.PlayerState)
local UIKit = require(Client.UIKit)
local Parts = require(Client.HeroGrowth.Parts)

local CardPage = {}

local new, label, image, frame = UIKit.new, UIKit.label, UIKit.image, UIKit.frame
local round, stroke = UIKit.round, UIKit.stroke
local INK, GOLD, WHITE, MUTED = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED
local CENTER = Vector2.new(0.5, 0.5)
local MIDDLE, RIGHT, TOP = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right, Enum.TextYAlignment.Top

local WIDE = 664 -- the part on the left, as wide as the heroes in the team menu
local PLACE, PLACE_GAP = 148, 24
local SMALL, SMALL_GAP, IN_ROW = 76, 8, 8 -- the cards below
local FLY = 0.32 -- seconds that a card needs to its place, and back into the box
local STAYS = { Stage = true, Shade = true, Close = true } -- of the menu below

local everything = {}
for id in Cards.list do table.insert(everything, id) end
table.sort(everything, function(a, b)
	local one, other = Cards.list[a], Cards.list[b]
	if one.rarity ~= other.rarity then return one.rarity > other.rarity end
	return one.name < other.name
end)

-- Where cards are found: { stage, depth, enemy, card }
local sources = {}
for _, stage in Stages do
	for number, depth in stage.depths do
		if not depth.card then continue end
		for _, id in depth.enemies do
			if Enemies[id].boss then table.insert(sources, { stage = stage, depth = number, enemy = Enemies[id], card = depth.card }) end
		end
	end
end

local function placeOf(data, id)
	for place, held in data.Deck do
		if held == id then return place end
	end
	return nil
end

local function counted(list)
	local count = 0
	for _ in list do count += 1 end
	return count
end

-- What the next rank that changes anything does, or nil.
local function further(id, rank)
	local now = Cards.text(id, rank)
	for next = rank + 1, Cards.maxRank do
		local text = Cards.text(id, next)
		if text ~= now then return `Rank {next}: {text}` end
	end
	return nil
end

-- One line about a guardian: who it is, how often it leaves a card, and how likely each rarity is.
local function source(parent, y, info)
	local row = frame(parent, { Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 50), BackgroundColor3 = INK, BackgroundTransparency = 0.45 })
	round(row, 10)
	local face = frame(row, { Position = UDim2.fromOffset(6, 5), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = info.enemy.look.glow:Lerp(INK, 0.5) })
	round(face)
	local picture = image(face, { Size = UDim2.fromScale(1, 1) })
	round(picture)
	UIKit.face(picture, info.enemy)
	label(row, { Text = info.enemy.name, FontFace = UIKit.BOLD, TextSize = 15, Position = UDim2.fromOffset(56, 5), Size = UDim2.fromOffset(190, 20) })
	label(row, { Text = `Depth {info.depth}`, TextSize = 14, TextColor3 = MUTED, Position = UDim2.fromOffset(56, 25), Size = UDim2.fromOffset(70, 18) })
	label(row, { Text = `First win: always, later {math.round(info.card.chance * 100)}%`, FontFace = UIKit.BOLD, TextSize = 14, TextColor3 = GOLD, TextXAlignment = RIGHT, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 5), Size = UDim2.fromOffset(230, 20) })
	local odds = frame(row, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 26), Size = UDim2.fromOffset(280, 18), BackgroundTransparency = 1 })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, odds)
	for rarity, chance in info.card.rarities do
		if chance == 0 then continue end
		UIKit.stars(odds, 1, 13, { LayoutOrder = rarity * 2 })
		label(odds, { Text = `{rarity}: {math.round(chance * 100)}%`, FontFace = UIKit.BOLD, TextSize = 14, TextColor3 = Gear.colors[rarity], AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = rarity * 2 + 1, Size = UDim2.fromOffset(0, 18) })
	end
end

-- The way in, for the strip at the top of the team menu: the four places in small, side by side, and its name. The right end of the
-- button is at position. Returns the button.
function CardPage.button(parent, position, onPressed)
	local data, width, gap = PlayerState.data, UIKit.onPhone() and 40 or 34, 5
	local tall = math.round(width * 1.36)
	local row = Cards.most * (width + gap)
	local button = new("TextButton", { Name = "Cards", AnchorPoint = Vector2.new(1, 0.5), Position = position, Size = UDim2.fromOffset(row + 142, tall + 14), BackgroundColor3 = INK, BackgroundTransparency = 0.25, Text = "" }, parent)
	round(button, 14)
	stroke(button, GOLD, 1.5, 0.4)
	for i = 1, Cards.most do
		local id, spot = data.Deck[tostring(i)], UDim2.fromOffset(8 + (i - 1) * (width + gap), 7)
		if id then
			CardFace(button, width, id, data.Cards[id], { Position = spot }, true)
		else
			local place = frame(button, { Position = spot, Size = UDim2.fromOffset(width, tall), BackgroundColor3 = WHITE, BackgroundTransparency = 0.92 })
			round(place, 5)
			stroke(place, WHITE, 1, 0.7)
		end
	end
	label(button, { Text = "Team cards  ›", FontFace = UIKit.BOLD, TextSize = 16, TextColor3 = GOLD, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(row + 8, 0), Size = UDim2.new(1, -row - 14, 1, 0) })
	return UIKit.pressable(button, function()
		Audio.play("ui.open")
		onPressed()
	end)
end

-- root belongs to the menu below. onClose() runs when the page closes.
function CardPage.open(root, onClose)
	local phone = UIKit.onPhone()
	local side, bottom = phone and 24 or 40, phone and 12 or 24
	local uncover = Parts.cover(root, STAYS)
	local page = frame(root, { Name = "CardPage", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local veil = frame(page, { Position = UDim2.fromOffset(-200, -60), Size = UDim2.new(1, 400, 1, 120), BackgroundColor3 = INK, BackgroundTransparency = 1, ZIndex = 0 })
	UIKit.tween(veil, 0.25, { BackgroundTransparency = 0.22 })
	local act, say = Parts.asking(page, UDim2.new(0, side + WIDE / 2, 1, -bottom - 40))
	local function close()
		Audio.play("ui.close")
		page:Destroy()
		uncover()
		onClose()
	end
	local _, _, top = Parts.header(page, root, "Team Cards", "Guardians leave them behind. Up to four help the whole team in every battle.", close)

	local first = Cards.deck(PlayerState.data)[1]
	local chosen, place, update = first and first.id or everything[1], nil, nil -- the card on the right, and the place that was pressed last
	local function choose(id, where)
		Audio.play("click")
		chosen, place = id or chosen, where or place
		update()
	end

	---- What helps now, and all cards below

	local places = label(page, { FontFace = UIKit.BOLD, TextSize = 18, Position = UDim2.fromOffset(side + 2, top), Size = UDim2.fromOffset(300, 24) })
	local row = frame(page, { Name = "Places", Position = UDim2.fromOffset(side, top + 32), Size = UDim2.fromOffset(WIDE, 202), BackgroundTransparency = 1 })
	local all = label(page, { FontFace = UIKit.BOLD, TextSize = 18, Position = UDim2.fromOffset(side + 2, top + 252), Size = UDim2.fromOffset(300, 24) })
	local box = frame(page, { Name = "Box", Position = UDim2.fromOffset(side, top + 284), Size = UDim2.fromOffset(WIDE, 220), BackgroundTransparency = 1 })
	UIKit.glide(row, -60, 0)
	UIKit.glide(box, 0, 60, 0.05)

	local shown = {} -- place -> what was there
	local landing -- the place that a card is on its way to. It stays as it was until then
	local function showPlaces(data)
		for i = 1, Cards.most do
			if i == landing then continue end
			local id, x = data.Deck[tostring(i)], (i - 1) * (PLACE + PLACE_GAP)
			local before = row:FindFirstChild("Place" .. i)
			if before then before:Destroy() end
			local gui
			if id then
				gui = CardFace(row, PLACE, id, data.Cards[id], { Name = "Place" .. i, Position = UDim2.fromOffset(x, 0) })
			else
				gui = new("TextButton", { Name = "Place" .. i, Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(PLACE, 201), BackgroundColor3 = INK, BackgroundTransparency = 0.4, Text = "" }, row)
				round(gui, 13)
				image(gui, { Image = Images.star, ImageTransparency = 0.88, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromOffset(72, 72) })
				label(gui, { Text = "Empty", FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = MUTED, TextXAlignment = MIDDLE, Position = UDim2.new(0, 0, 0.72, 0), Size = UDim2.new(1, 0, 0, 20) })
			end
			local open = id and id == chosen or not id and place == i
			stroke(gui, open and WHITE or id and Gear.colors[Cards.list[id].rarity] or WHITE, open and 3 or 1.5, open and 0 or id and 0.3 or 0.7)
			UIKit.pressable(gui, function() choose(id, i) end)
			local key = id and `{id}{data.Cards[id]}`
			if key and shown[i] ~= nil and shown[i] ~= key then
				UIKit.pop(gui)
				task.spawn(Parts.shine, gui, 13)
			end
			shown[i] = key or false
		end
	end
	local function showBox(data)
		box:ClearAllChildren()
		for i, id in everything do
			local card = CardFace(box, SMALL, id, data.Cards[id] or 0, { Position = UDim2.fromOffset((i - 1) % IN_ROW * (SMALL + SMALL_GAP), (i - 1) // IN_ROW * (103 + SMALL_GAP)) })
			local used = placeOf(data, id)
			if used then -- it helps already
				local mark = frame(card, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -5, 1, -18), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = GOLD, ZIndex = 4 })
				round(mark)
				label(mark, { Text = used, FontFace = UIKit.BOLD, TextSize = 14, TextColor3 = INK, TextXAlignment = MIDDLE, Size = UDim2.fromScale(1, 1), ZIndex = 4 })
			end
			if id == chosen then stroke(card, WHITE, 3) end
			UIKit.pressable(card, function() choose(id) end)
		end
	end

	---- What the chosen card does

	local panel = frame(page, { Name = "Panel", Position = UDim2.fromOffset(side + WIDE + 20, top), Size = UDim2.new(1, -2 * side - WIDE - 20, 1, -top - bottom), BackgroundColor3 = WHITE })
	round(panel, 18)
	stroke(panel, GOLD, 1.5, 0.4)
	new("UIGradient", { Rotation = 70, Color = ColorSequence.new(INK, UIKit.PANEL), Transparency = NumberSequence.new(0.1, 0.2) }, panel)
	UIKit.glide(panel, 60, 0)
	local content = frame(panel, { Name = "Content", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local height = phone and 60 or 46

	-- Where the chosen card would go: the place that was pressed if it is empty, or else the first empty one. If all are
	-- taken, it is the one that was pressed.
	local function goal(data)
		if place and not data.Deck[tostring(place)] then return place end
		for i = 1, Cards.most do
			if not data.Deck[tostring(i)] then return i end
		end
		return place or 1
	end
	local function fly(id, rank, from, to, small, big)
		local card = CardFace(page, PLACE, id, rank, { Name = "Flying", ZIndex = 9 }, true)
		Flight.carry(card, { from = Flight.spot(from, root), to = Flight.spot(to, root), small = small / PLACE, big = big / PLACE, seconds = FLY, bend = 0.2 })
	end
	local busy = false
	local function use()
		if busy then return end
		busy = true
		local data, id = PlayerState.data, chosen
		local used, rank = placeOf(data, id), data.Cards[id]
		local spot = used or goal(data)
		landing = not used and spot or nil
		if act("Card", used and used .. "/" or `{spot}/{id}`) then
			Audio.play(used and "grow.off" or "ui.slide")
			fly(id, rank, used and row["Place" .. spot] or content.Face, used and box[id] or row["Place" .. spot], used and PLACE or content.Face.Size.X.Offset, used and SMALL or PLACE)
			Audio.play("grow.wear", used and 0.85 or 1)
		end
		landing, busy = nil, false
		if page.Parent then update() end
	end
	local function showCard(data)
		content:ClearAllChildren()
		local card, rank, used = Cards.list[chosen], data.Cards[chosen] or 0, placeOf(data, chosen)
		local y, wide = phone and 14 or 24, phone and 92 or 124 -- phones have less height
		local x = wide + 42
		CardFace(content, wide, chosen, rank, { Name = "Face", Position = UDim2.fromOffset(24, y) }, true)
		label(content, { Name = "Name", Text = card.name, FontFace = UIKit.TITLE, TextSize = 27, Position = UDim2.fromOffset(x, y), Size = UDim2.new(1, -x - 16, 0, 34) })
		UIKit.stars(content, card.rarity, 20, { Position = UDim2.fromOffset(x - 2, y + 38) })
		label(content, { Text = rank > 0 and `Rank {rank} of {Cards.maxRank}` or "Not found yet", FontFace = UIKit.BOLD, TextSize = 16, TextColor3 = rank > 0 and GOLD or MUTED, Position = UDim2.fromOffset(x, y + 64), Size = UDim2.fromOffset(200, 20) })
		label(content, { Text = rank == Cards.maxRank and "It can't be raised any further." or rank > 0 and "Every further one raises it by a rank." or "", TextSize = 14, TextColor3 = MUTED, TextWrapped = true, TextYAlignment = TOP, Position = UDim2.fromOffset(x, y + 87), Size = UDim2.new(1, -x - 20, 0, 40) })

		y += math.round(wide * 1.36) + (phone and 10 or 16)
		local effect = frame(content, { Position = UDim2.fromOffset(24, y), Size = UDim2.new(1, -48, 0, phone and 92 or 104), BackgroundColor3 = INK, BackgroundTransparency = 0.4 })
		round(effect, 12)
		label(effect, { Name = "Text", Text = Cards.text(chosen, math.max(1, rank)), FontFace = UIKit.BOLD, TextSize = 18, TextWrapped = true, TextYAlignment = TOP, Position = UDim2.fromOffset(16, phone and 7 or 11), Size = UDim2.new(1, -32, 0, 46) })
		local more = rank > 0 and further(chosen, rank)
		if more then
			label(effect, { Name = "Next", Text = more, TextSize = 14, TextColor3 = UIKit.GREEN, TextWrapped = true, TextYAlignment = TOP, Position = UDim2.new(0, 16, 1, -43), Size = UDim2.new(1, -32, 0, 36) })
		end

		y += effect.Size.Y.Offset + (phone and 6 or 12)
		label(content, { Text = "Who leaves cards behind", FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = GOLD, Position = UDim2.fromOffset(26, y), Size = UDim2.fromOffset(300, 20) })
		local list = frame(content, { Position = UDim2.fromOffset(24, y + 24), Size = UDim2.new(1, -48, 0, #sources * 56), BackgroundTransparency = 1 })
		for i, info in sources do source(list, (i - 1) * 56, info) end

		if rank == 0 then return end
		local other = data.Deck[tostring(goal(data))]
		UIKit.textButton(content, { Name = "Use", Text = used and "Put it back into the box" or other and `Take the place of {Cards.list[other].name}` or "Let it help", TextSize = 17, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, -(phone and 12 or 18)), Size = UDim2.new(1, -48, 0, height), BackgroundColor3 = used and MUTED or GOLD }, use)
	end

	function update()
		local data = PlayerState.data
		if not data then return end
		local focus = GuiService.SelectedObject
		places.Text = `Help the team  {#Cards.deck(data)} of {Cards.most}`
		all.Text = `All cards  {counted(data.Cards)} of {#everything}`
		showPlaces(data)
		showBox(data)
		showCard(data)
		if focus and not focus:IsDescendantOf(game) then UIKit.select(page, focus.Name) end
	end
	update()
	UIKit.select(page, "Use")

	local changed = PlayerState.changed:Connect(function() update() end)
	local keys = UIKit.keys({ Back = { Enum.KeyCode.ButtonB, Enum.KeyCode.Backspace } }, 4100, close)
	page.Destroying:Once(function()
		changed:Disconnect()
		keys:Destroy()
	end)
end

return CardPage
