--[[
The page where a hero grows: levels for Coins, and the four pieces of equipment they wear. It takes the place of the team
menu for a while, whose hero stays on the stage.
]]
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Characters = require(Data.Characters)
local Colors = require(Data.Colors)
local Elements = require(Data.Elements)
local Gear = require(Data.Gear)
local Images = require(Data.Images)
local Items = require(Data.Items)
local Client = script.Parent
local Audio = require(Client.Audio)
local CountUp = require(Client.CountUp)
local Effects = require(Client.Effects)
local PlayerState = require(Client.PlayerState)
local UIKit = require(Client.UIKit)
local GearPage = require(script.GearPage)
local LevelPage = require(script.LevelPage)
local Parts = require(script.Parts)

local HeroGrowth = {}

local new, label, image, frame = UIKit.new, UIKit.label, UIKit.image, UIKit.frame
local round, stroke = UIKit.round, UIKit.stroke
local INK, GOLD, WHITE, MUTED = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED
local CENTER = Vector2.new(0.5, 0.5)
local MIDDLE, RIGHT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

-- The same places as in the team menu, so nothing jumps between the two
local SLOT_WIDTH, SLOT_GAP = 172, 8
local GRID_WIDTH, CHIP_HEIGHT = 664, 98
local PANEL = GRID_WIDTH + 20
local STAYS = { Stage = true, Shade = true, Close = true } -- of the menu below
local SAY_TIME = 2.4

-- One of the four places on a hero. Returns the card and a function that updates it.
local function slotCard(parent, index, height, slot, onPressed)
	local card = new("TextButton", { Name = slot, Position = UDim2.fromOffset(0, (index - 1) * (height + SLOT_GAP)), Size = UDim2.fromOffset(SLOT_WIDTH, height), Text = "" }, parent)
	UIKit.pressable(card, onPressed)
	local inside, shown
	return card, function(id, piece, chosen)
		if inside then inside:Destroy() end
		inside = frame(card, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.45 })
		round(inside, 14)
		card.BackgroundTransparency = 1
		local color = piece and Gear.colors[piece.Rarity] or GOLD
		stroke(inside, chosen and WHITE or color, chosen and 3 or 1.5, chosen and 0 or 0.45)
		-- Above stands what it is for: the name of the place, or the stat that the piece in it gives
		local main = piece and Gear.amounts(piece)[1]
		local above = label(inside, { Text = main and Gear.stats[main[1]].name or slot, FontFace = UIKit.BOLD, TextSize = 14, TextColor3 = piece and WHITE or MUTED, Position = UDim2.fromOffset(13, 8), Size = UDim2.fromOffset(100, 18), ZIndex = 3 })
		local icon = image(inside, { Name = "Icon", Image = Images[Gear.slots[slot].icon], ImageTransparency = 0.8, AnchorPoint = CENTER, Position = UDim2.new(1, -44, 0.5, 0), Size = UDim2.fromOffset(58, 58), ZIndex = 2 })
		if not piece then
			label(inside, { Text = "Empty", FontFace = UIKit.BOLD, TextSize = 16, TextColor3 = MUTED, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 13, 1, -10), Size = UDim2.fromOffset(90, 20) })
			shown = nil
			return
		end
		Parts.paint(inside, piece.Rarity, 0)
		UIKit.outlined(above, 1.5)
		icon.Image, icon.ImageTransparency = Gear.image(piece), 0
		UIKit.outlined(label(inside, { Text = `+{Gear.text(main[1], main[2])}`, FontFace = UIKit.BOLD, TextSize = 23, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 13, 0.5, 2), Size = UDim2.fromOffset(100, 26), ZIndex = 3 }))
		UIKit.stars(inside, piece.Rarity, 14, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 11, 1, -7), ZIndex = 3 })
		if piece.Level > 0 then
			UIKit.outlined(label(inside, { Text = `+{piece.Level}`, FontFace = UIKit.BOLD, TextSize = 15, TextXAlignment = RIGHT, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -9, 0, 5), Size = UDim2.fromOffset(50, 18), ZIndex = 3 }))
		end
		local key = `{id}/{piece.Rarity}/{piece.Level}/{main[2]}/{#piece.Extra}`
		if shown and shown ~= key then task.spawn(Parts.shine, inside, 14) end
		shown = key
	end
end

local function heroChip(parent, order, count, id, onPressed)
	local def = Characters[id]
	local pitch = math.min(74.5, (GRID_WIDTH + 7) / count)
	local chip = new("TextButton", { Name = id, Position = UDim2.fromOffset((order - 1) * pitch, 0), Size = UDim2.fromOffset(pitch - 7, CHIP_HEIGHT), BackgroundColor3 = WHITE, Text = "", ClipsDescendants = true }, parent)
	round(chip, 12)
	local edge = stroke(chip, WHITE, 1.5)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Colors(def).color, Colors(def).deep) }, chip)
	image(chip, { Image = Images.portraits[id], AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(92, 92) })
	UIKit.nameBar(chip, def.name, WHITE, 12)
	local level = UIKit.outlined(label(chip, { FontFace = UIKit.BOLD, TextSize = 16, Position = UDim2.fromOffset(7, 3), Size = UDim2.fromOffset(40, 20), ZIndex = 3 }))
	UIKit.pressable(chip, onPressed)
	return function(value, chosen)
		level.Text = tostring(value)
		edge.Color, edge.Thickness, edge.Transparency = chosen and WHITE or GOLD, chosen and 3 or 1.5, chosen and 0 or 0.45
	end
end

-- Who the page is about, at the top of the panel.
local function heading(panel, id)
	local def = Characters[id]
	local element = Elements[def.element]
	label(panel, { Text = def.name, FontFace = UIKit.TITLE, TextSize = 36, Position = UDim2.fromOffset(26, 18), Size = UDim2.fromOffset(300, 40) })
	label(panel, { Text = def.title, FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = GOLD, Position = UDim2.fromOffset(28, 57), Size = UDim2.fromOffset(300, 20) })
	UIKit.stars(panel, def.rarity, 20, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 30) })
	label(panel, { Text = `{def.element} · {def.role}`, FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = element.color:Lerp(WHITE, 0.4), TextXAlignment = RIGHT, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -26, 0, 57), Size = UDim2.fromOffset(200, 20) })
end

-- The button that opens the page, for the details in the team menu.
function HeroGrowth.button(parent, id, onPressed)
	local data = PlayerState.data
	local count = 0
	for _ in data.Worn[id] or {} do count += 1 end
	local wide = parent.Size.X.Scale > 0
	local button = UIKit.textButton(parent, { Name = "Growth", Text = wide and `Level {data.Levels[id] or 1}  ·  Equipment {count} of {#Gear.order}  ›` or `Level {data.Levels[id] or 1}  ›`, TextSize = 16, Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.2, TextColor3 = GOLD }, function()
		Audio.play("ui.open")
		onPressed()
	end)
	stroke(button, GOLD, 1.5, 0.2)
end

-- root and showcase belong to the menu below. onClose(id) runs when the page closes, with the hero who is on the stage then.
function HeroGrowth.open(root, showcase, id, onClose)
	local phone = UIKit.onPhone()
	local side, bottom = phone and 24 or 40, phone and 12 or 24
	local strip, free = UIKit.topbar(root)
	local top, middle = phone and strip + 4 or strip + 84, phone and strip / 2 or strip + 34
	local hidden = {}
	for _, item in root:GetChildren() do
		if item:IsA("GuiObject") and item.Visible and not STAYS[item.Name] then
			item.Visible = false
			table.insert(hidden, item)
		end
	end
	local page = frame(root, { Name = "Growth", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local tab, slot, update = "Level", nil, nil
	local landing -- the place that a piece is on its way to

	---- Asking the server, one thing at a time

	local note
	local function say(text, good)
		if note then note:Destroy() end
		if not good then Audio.play("ui.deny") end
		local mine = label(page, { Name = "Note", Text = text, FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = good and UIKit.GREEN or UIKit.RED, TextXAlignment = MIDDLE, BackgroundTransparency = 0.08, BackgroundColor3 = INK, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0, side + 296, 1, -bottom - CHIP_HEIGHT), Size = UDim2.fromOffset(380, 38), ZIndex = 8 })
		note = mine
		round(mine)
		stroke(mine, mine.TextColor3, 1.5, 0.3)
		UIKit.tween(mine, 0.25, { Position = mine.Position - UDim2.fromOffset(0, 10) })
		task.delay(SAY_TIME, function()
			if note == mine then note = nil end
			mine:Destroy()
		end)
	end
	local asking = false
	local function act(itemType, text)
		if asking then return false end
		asking = true
		local result = PlayerState.buy(itemType, text)
		asking = false
		if not page.Parent then return false end
		if not result.ok then say(result.message) end
		return result.ok
	end

	---- The strip along the top

	local size = phone and 62 or 48
	local function close()
		Audio.play("ui.close")
		page:Destroy()
		for _, item in hidden do item.Visible = true end
		onClose(id)
	end
	local back = new("TextButton", { Name = "Back", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(phone and free + 12 or 36, middle), Size = UDim2.fromOffset(size, size), BackgroundColor3 = INK, BackgroundTransparency = 0.25, Text = "‹", FontFace = UIKit.BOLD, TextSize = 38, TextColor3 = WHITE }, page)
	round(back)
	stroke(back, GOLD, 1.5, 0.3)
	UIKit.pressable(back, close)
	local x = (phone and free + 12 or 36) + size + 14
	label(page, { Text = "Growth", FontFace = UIKit.TITLE, TextSize = 34, Position = UDim2.fromOffset(x, middle - (phone and 18 or 26)), Size = UDim2.fromOffset(200, 36) })
	if not phone then
		label(page, { Text = "Coins raise heroes and what they wear.", TextSize = 14, TextColor3 = MUTED, Position = UDim2.fromOffset(x + 2, middle + 10), Size = UDim2.fromOffset(400, 18) })
	end
	local purse = frame(page, { Name = "Coins", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -36 - size - 14, 0, middle), Size = UDim2.fromOffset(142, 38), BackgroundColor3 = INK, BackgroundTransparency = 0.25 })
	round(purse)
	stroke(purse, GOLD, 1.5, 0.4)
	image(purse, { Image = Images.Coins, ImageColor3 = GOLD, Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(22, 22) })
	local coins = label(purse, { Name = "Amount", FontFace = UIKit.BOLD, TextSize = 18, Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -48, 1, 0) })
	local trade = UIKit.textButton(page, { Name = "Trade", TextSize = 15, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -36 - size - 14 - 142 - 12, 0, middle), Size = UDim2.fromOffset(300, phone and 46 or 38), BackgroundColor3 = INK, BackgroundTransparency = 0.25, TextColor3 = GOLD }, function()
		if act("Materials", "all") then Audio.play("grow.trade") end
	end)
	stroke(trade, GOLD, 1.5, 0.4)

	---- The hero's four places on the left, and all heroes below the stage

	local owned = {}
	for hero in PlayerState.data.Characters do
		if Characters[hero] then table.insert(owned, hero) end
	end
	table.sort(owned, function(a, b)
		if Characters[a].rarity ~= Characters[b].rarity then return Characters[a].rarity > Characters[b].rarity end
		return a < b
	end)
	local left = frame(page, { Name = "Slots", Position = UDim2.fromOffset(side - 60, top), Size = UDim2.new(0, SLOT_WIDTH, 1, -top - bottom - CHIP_HEIGHT - 40), BackgroundTransparency = 1 })
	UIKit.tween(left, 0.35, { Position = UDim2.fromOffset(side, top) })
	local slotHeight = math.min(110, (root.Size.Y.Offset - top - bottom - CHIP_HEIGHT - 40 - 3 * SLOT_GAP) / 4)
	local cards, slots, chips = {}, {}, {}
	for i, name in Gear.order do
		cards[name], slots[name] = slotCard(left, i, slotHeight, name, function()
			Audio.play("click")
			tab, slot = "Equipment", name
			update(true)
		end)
	end
	label(page, { Text = "Heroes", FontFace = UIKit.BOLD, TextSize = 18, Position = UDim2.new(0, side + 2, 1, -bottom - CHIP_HEIGHT - 32), Size = UDim2.fromOffset(150, 24) })
	-- Only there while something would make them stronger than what they wear
	local dressing = false
	local best = UIKit.textButton(page, { Name = "Best", Text = "Wear the best", TextSize = 15, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0, side + GRID_WIDTH - 7, 1, -bottom - CHIP_HEIGHT - 8), Size = UDim2.fromOffset(170, phone and 42 or 34), BackgroundColor3 = INK, BackgroundTransparency = 0.2, TextColor3 = GOLD }, function()
		if dressing then return end
		dressing = true
		local hero = id
		for i, name in Gear.order do
			local piece = Gear.best(PlayerState.data, hero, name)
			if not piece then continue end
			if not act("GearWear", `{hero}/{piece}`) then break end
			Audio.play("grow.wear", 0.92 + 0.08 * i)
		end
		dressing = false
	end)
	stroke(best, GOLD, 1.5, 0.2)
	local row = frame(page, { Name = "Heroes", Position = UDim2.new(0, side, 1, -bottom - CHIP_HEIGHT), Size = UDim2.fromOffset(GRID_WIDTH, CHIP_HEIGHT), BackgroundTransparency = 1 })
	for i, hero in owned do
		chips[hero] = heroChip(row, i, #owned, hero, function()
			if hero == id then return end
			Audio.play("click")
			id = hero
			showcase:show(id, true)
			update(true)
		end)
	end

	---- The panel on the right

	-- Lights up the hero for a new level. After a great step they are glad about it, too.
	local function glow(great)
		local place, color = showcase.stage.position, Colors(Characters[id]).color
		Effects.sigil(place + Vector3.new(0, 0.12, 0), GOLD, 9, 0.7)
		Effects.burst(place + Vector3.new(0, 2.6, 0), "sparkle", GOLD, 22, 0.9)
		Effects.burst(place + Vector3.new(0, 1, 0), "glow", color, 14, 1.2)
		if great then
			Audio.play("grow.great")
			Effects.pillar(place, GOLD, 4.5, 12, 0.9, 0.35)
			showcase.hero:play("victory")
		end
	end
	local function fly(from, piece)
		local scale, target = root.UIScale.Scale, cards[piece.Slot]
		local function spot(gui) return (gui.AbsolutePosition + gui.AbsoluteSize / 2 - page.AbsolutePosition) / scale end
		local start, goal = spot(from), spot(target) + Vector2.new(SLOT_WIDTH / 2 - 46, 0)
		local picture = image(page, { Image = Gear.image(piece), AnchorPoint = CENTER, Position = UDim2.fromOffset(start.X, start.Y), Size = UDim2.fromOffset(48, 48), ZIndex = 7 })
		UIKit.tween(picture, 0.35, { Position = UDim2.fromOffset(goal.X, goal.Y), Size = UDim2.fromOffset(58, 58) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut).Completed:Wait()
		picture:Destroy()
	end
	-- Puts on a piece out of the list. Its card on the left waits until the picture has got there.
	local function wear(from, pieceId)
		local piece = PlayerState.data.Gear[pieceId]
		landing = piece.Slot
		local done = act("GearWear", `{id}/{pieceId}`)
		if done then
			Audio.play("ui.slide", 1.1)
			fly(from, piece)
			Audio.play("grow.wear") -- it has got there
		end
		landing = nil
		if page.Parent then update() end
	end

	local panel, refresh
	local function build()
		if panel then panel:Destroy() end
		panel = frame(page, { Name = "Panel", Position = UDim2.fromOffset(side + PANEL + 24, top), Size = phone and UDim2.new(1, -2 * side - PANEL, 1, -top - bottom) or UDim2.new(1, -2 * side - PANEL, 0, 530), BackgroundColor3 = WHITE })
		UIKit.tween(panel, 0.3, { Position = UDim2.fromOffset(side + PANEL, top) })
		round(panel, 18)
		stroke(panel, GOLD, 1.5, 0.4)
		new("UIGradient", { Rotation = 70, Color = ColorSequence.new(INK, Colors(Characters[id]).deep:Lerp(INK, 0.45)), Transparency = NumberSequence.new(0.1, 0.2) }, panel)
		heading(panel, id)
		local tabs = frame(panel, { Name = "Pages", Position = UDim2.fromOffset(26, 86), Size = UDim2.new(1, -52, 0, phone and 38 or 30), BackgroundTransparency = 1 })
		for i, name in { "Level", "Equipment" } do
			local open = name == tab
			local gui = UIKit.textButton(tabs, { Name = name, Text = name, TextSize = 15, Position = UDim2.new((i - 1) / 2, (i - 1) * 4, 0, 0), Size = UDim2.new(0.5, -4, 1, 0), BackgroundColor3 = open and GOLD or INK, BackgroundTransparency = open and 0 or 0.35, TextColor3 = open and INK or MUTED }, function()
				Audio.play("click")
				tab, slot = name, name == "Equipment" and (slot or Gear.order[1]) or nil
				update(true)
			end)
			if not open then stroke(gui, GOLD, 1, 0.6) end
		end
		local y = phone and 136 or 128
		local body = frame(panel, { Name = "Body", Position = UDim2.fromOffset(26, y), Size = UDim2.new(1, -52, 1, -y - (phone and 14 or 20)), BackgroundTransparency = 1 })
		refresh = tab == "Level" and LevelPage(body, id, act, say, glow) or GearPage(body, id, slot, act, say, wear)
	end

	function update(anew)
		local data = PlayerState.data
		if not data then return end
		local focus = GuiService.SelectedObject
		task.spawn(CountUp, coins, data.Coins, UIKit.commas)
		local count, worth = 0, 0
		for item, amount in data.Inventory do
			if Items[item] and Items[item].coins then
				count += amount
				worth += amount * Items[item].coins
			end
		end
		trade.Visible, trade.Text = count > 0, `Trade {count} {count == 1 and "material" or "materials"} for {UIKit.commas(worth)}`
		local worn = data.Worn[id] or {}
		best.Visible = false
		for name, show in slots do
			if name ~= landing then show(id, data.Gear[worn[name]], name == slot) end
			best.Visible = best.Visible or Gear.best(data, id, name) ~= nil
		end
		for hero, show in chips do show(data.Levels[hero] or 1, hero == id) end
		if anew then build() end
		refresh()
		if focus and not focus:IsDescendantOf(game) then UIKit.select(page, focus.Name) end
	end
	update(true)
	UIKit.select(page, "LevelUp")

	local changed = PlayerState.changed:Connect(function() update() end)
	local keys = UIKit.keys({ Back = { Enum.KeyCode.ButtonB, Enum.KeyCode.Backspace } }, 4100, close)
	page.Destroying:Once(function()
		changed:Disconnect()
		keys:Destroy()
	end)
end

return HeroGrowth
