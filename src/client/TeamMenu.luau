-- Choose who fights, and read what every hero does. The chosen hero stands on a stage behind the menu.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Awakenings = require(Data.Awakenings)
local Characters = require(Data.Characters)
local Colors = require(Data.Colors)
local Elements = require(Data.Elements)
local Growth = require(Data.Growth)
local Images = require(Data.Images)
local Wishes = require(Data.Wishes)
local Audio = require(script.Parent.Audio)
local CardPage = require(script.Parent.CardPage)
local HeroGrowth = require(script.Parent.HeroGrowth)
local HeroShowcase = require(script.Parent.HeroShowcase)
local Menus = require(script.Parent.Menus)
local PlayerState = require(script.Parent.PlayerState)
local UIKit = require(script.Parent.UIKit)

local new, label, image, frame = UIKit.new, UIKit.label, UIKit.image, UIKit.frame
local round, stroke = UIKit.round, UIKit.stroke
local INK, GOLD, WHITE, MUTED = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED
local CENTER = Vector2.new(0.5, 0.5)
local MIDDLE = Enum.TextXAlignment.Center

local MAX_TEAM = 4
local SLOT_WIDTH, SLOT_GAP = 172, 8
local HEROES_PER_ROW, GRID_WIDTH, ROW_HEIGHT = 9, 664, 105
local FOOT, FOOT_EDGE = 126, -16 -- the height of the panel's lower part, and where its buttons end
local SHADOW = Color3.fromRGB(38, 40, 104) -- of heroes whom the player hasn't met
local STATS = { { "HP", "hp" }, { "Attack", "attack" }, { "Defense", "defense" }, { "Speed", "speed" } }
local MOVES = { { "basic", "Basic" }, { "skill", "Skill" }, { "ultimate", "Ultimate" }, { "special", "Special" } }

-- Everyone in the game: highest rarity first, then by name.
local everyone = {}
for id in Characters do table.insert(everyone, id) end
table.sort(everyone, function(a, b)
	if Characters[a].rarity ~= Characters[b].rarity then return Characters[a].rarity > Characters[b].rarity end
	return a < b
end)

-- A place in the team: the cards look like the ones that show the turn order in battle.
local function slotCard(parent, index, height, id, selected, onPressed)
	local card = new("TextButton", { Name = "Slot" .. index, Position = UDim2.fromOffset(0, (index - 1) * (height + SLOT_GAP)), Size = UDim2.fromOffset(SLOT_WIDTH, height), BackgroundColor3 = id and WHITE or INK, BackgroundTransparency = id and 0 or 0.45, Text = "", ClipsDescendants = true }, parent)
	round(card, 14)
	local edge = stroke(card, selected and WHITE or GOLD, selected and 3 or 1.5, selected and 0 or 0.45)
	UIKit.pressable(card, onPressed)
	if not id then
		label(card, { Text = "+", FontFace = UIKit.BOLD, TextSize = 40, TextColor3 = MUTED, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(20, 0), Size = UDim2.new(0, 40, 1, -6) })
		label(card, { Text = "Empty", FontFace = UIKit.BOLD, TextSize = 18, TextColor3 = MUTED, Position = UDim2.fromOffset(70, 0), Size = UDim2.new(1, -70, 1, 0) })
		return card
	end
	local def = Characters[id]
	local colors = Colors(def)
	edge.Color = selected and WHITE or colors.color
	new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, INK), ColorSequenceKeypoint.new(0.55, colors.deep), ColorSequenceKeypoint.new(1, colors.color) }) }, card)
	image(card, { Image = Images[def.element], ImageTransparency = 0.82, AnchorPoint = CENTER, Position = UDim2.new(1, -56, 0.5, 0), Size = UDim2.fromOffset(100, 100) })
	image(card, { Image = Images.portraits[id], AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(1, -52, 1, 2), Size = UDim2.fromOffset(height + 12, height + 12), ZIndex = 2 })
	UIKit.outlined(label(card, { Text = def.name, FontFace = UIKit.BOLD, TextSize = 21, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 13, 1, -26), Size = UDim2.fromOffset(110, 24), ZIndex = 3 }))
	UIKit.stars(card, def.rarity, 15, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 11, 1, -10), ZIndex = 3 })
	label(card, { Text = index == 1 and "Leader" or tostring(index), FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = index == 1 and GOLD or WHITE, Position = UDim2.fromOffset(13, 8), Size = UDim2.fromOffset(70, 18), ZIndex = 3 })
	return card
end

-- One of all heroes. Those whom the player hasn't met are blue shapes before the light of their element.
local function heroChip(parent, order, id, owned, place, selected, onPressed)
	local def = Characters[id]
	local colors = Colors(def)
	local pitch = (GRID_WIDTH + 7) / HEROES_PER_ROW
	local column, row = (order - 1) % HEROES_PER_ROW, (order - 1) // HEROES_PER_ROW
	local chip = new("TextButton", { Name = id, Position = UDim2.fromOffset(column * pitch, row * ROW_HEIGHT), Size = UDim2.fromOffset(pitch - 7, ROW_HEIGHT - 7), BackgroundColor3 = WHITE, Text = "", ClipsDescendants = true }, parent)
	round(chip, 12)
	stroke(chip, selected and WHITE or not owned and colors.color or def.rarity == 5 and GOLD or Wishes.colors[4], selected and 3 or 1.5, selected and 0 or 0.35)
	new("UIGradient", { Rotation = 90, Color = owned and ColorSequence.new(colors.color, colors.deep) or ColorSequence.new(SHADOW:Lerp(colors.deep, 0.35), INK) }, chip)
	if not owned then image(chip, { Image = Images.glow, ImageColor3 = colors.color, ImageTransparency = 0.45, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(120, 110) }) end
	image(chip, { Image = Images.portraits[id], ImageColor3 = owned and WHITE or SHADOW, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(92, 92) })
	UIKit.nameBar(chip, owned and def.name or string.sub(def.name, 1, 1) .. " · · ·", owned and WHITE or MUTED, 12)
	if place then
		local badge = label(chip, { Text = tostring(place), FontFace = UIKit.BOLD, TextSize = 14, TextColor3 = INK, TextXAlignment = MIDDLE, BackgroundTransparency = 0, BackgroundColor3 = GOLD, Position = UDim2.fromOffset(5, 5), Size = UDim2.fromOffset(20, 20), ZIndex = 3 })
		round(badge)
	end
	UIKit.pressable(chip, onPressed)
end

-- A hero's own moves, or the ones of a form they can transform into, after what makes that form special.
local function moves(def, form)
	local owner = form or def
	local items = {}
	if form then table.insert(items, { icon = "star", kind = "Passive", what = def.passive }) end
	for _, move in MOVES do
		local slot = move[1]
		if form and slot == "special" then continue end
		table.insert(items, { icon = slot == "basic" and owner.icon or slot == "special" and "star" or owner.element, kind = move[2], what = owner.abilities[slot] })
	end
	for _, item in items do item.name, item.text, item.active = item.what.name, item.what.description, true end
	return items
end

-- The six buffs that extra copies switch on.
local function awakenings(def, level)
	local items = {}
	for i, awakening in Awakenings.of(def.id) do
		table.insert(items, { icon = "star", number = i, kind = i <= level and "Active" or i == level + 1 and "Next copy" or "Asleep", name = awakening.name, text = awakening.text, active = i <= level })
	end
	return items
end

-- Round buttons in a row, and below them what the chosen one does. onPick(i) hears about it when it's another one.
local function picker(parent, y, items, colors, picked, onPick)
	local row = frame(parent, { Name = "Row", Position = UDim2.fromOffset(18, y), Size = UDim2.new(1, -36, 0, 78), BackgroundTransparency = 1 })
	local box = frame(parent, { Name = "Meaning", Position = UDim2.fromOffset(24, y + 82), Size = UDim2.new(1, -48, 1, -y - 82 - FOOT), BackgroundColor3 = INK, BackgroundTransparency = 0.4 })
	round(box, 12)
	local name = label(box, { Name = "Title", FontFace = UIKit.BOLD, TextSize = 19, Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -120, 0, 22) })
	local kind = label(box, { Name = "Kind", FontFace = UIKit.BOLD, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 10), Size = UDim2.fromOffset(100, 18) })
	local text = label(box, { Name = "Text", TextSize = 18, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(16, 32), Size = UDim2.new(1, -32, 1, -34) })
	local discs = {}

	local function choose(i, quietly)
		if picked == i and not quietly then return end
		picked = i
		local item = items[i]
		name.Text, kind.Text, text.Text = item.name, item.kind, item.text
		name.TextColor3 = item.active and WHITE or MUTED
		kind.TextColor3 = item.kind == "Asleep" and MUTED or GOLD
		for n, disc in discs do
			UIKit.tween(disc.scale, UIKit.GO, { Scale = n == i and 1.12 or 1 })
			UIKit.tween(disc.edge, UIKit.GO, { Color = n == i and GOLD or WHITE, Transparency = n == i and 0 or 0.7 })
			disc.caption.TextColor3 = n == i and GOLD or MUTED
		end
		if quietly then return end
		UIKit.glide(text, 18, 0, 0, UDim2.fromOffset(16, 32))
		UIKit.glide(name, 18, 0, 0, UDim2.fromOffset(16, 8))
		onPick(i)
	end
	for i, item in items do
		local cell = new("TextButton", { Name = "Pick" .. i, Position = UDim2.fromScale((i - 1) / #items, 0), Size = UDim2.fromScale(1 / #items, 1), BackgroundTransparency = 1, Text = "" }, row)
		local disc = frame(cell, { AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0, 30), Size = UDim2.fromOffset(50, 50), BackgroundColor3 = WHITE })
		round(disc)
		new("UIGradient", { Rotation = 90, Color = item.active and ColorSequence.new(colors.color, colors.deep) or ColorSequence.new(SHADOW, INK) }, disc)
		image(disc, { Image = Images[item.icon], ImageColor3 = item.number and (item.active and GOLD or MUTED) or WHITE, ImageTransparency = item.active and 0 or 0.5, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(item.number and 0.84 or 0.6, item.number and 0.84 or 0.6) })
		if item.number then
			label(disc, { Text = tostring(item.number), FontFace = UIKit.BOLD, TextSize = 17, TextColor3 = item.active and INK or WHITE, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(0, 1), Size = UDim2.fromScale(1, 1), ZIndex = 2 })
		end
		local caption = label(cell, { Text = item.number and (item.active and "On" or "") or item.kind, FontFace = UIKit.BOLD, TextSize = 14, TextXAlignment = MIDDLE, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 16) })
		discs[i] = { scale = new("UIScale", {}, disc), edge = stroke(disc, WHITE, 2, 0.7), caption = caption }
		UIKit.pressable(cell, function()
			Audio.play("click")
			choose(i)
		end)
		cell.MouseEnter:Connect(function() choose(i) end)
		cell.SelectionGained:Connect(function() choose(i) end)
	end
	choose(picked, true)
end

-- What one hero is and can do. view: the page ("moves", "awakenings" or the name of a form), what is picked on it, and whether
-- the hero is new here. onPage(page) turns to another page, and onPick(i) hears what is picked.
local function details(parent, id, copies, view, onPage, onPick)
	local phone = UIKit.onPhone() -- less height, so the longest text is left out
	local def = Characters[id]
	local element = Elements[def.element]
	local level = Awakenings.level(copies)
	local name = label(parent, { Text = def.name, FontFace = UIKit.TITLE, TextSize = 40, Position = UDim2.fromOffset(26, 12), Size = UDim2.fromOffset(300, 42) })
	local title = label(parent, { Text = def.title, FontFace = UIKit.BOLD, TextSize = 17, TextColor3 = GOLD, Position = UDim2.fromOffset(28, 53), Size = UDim2.fromOffset(280, 20) })
	if view.fresh then
		UIKit.glide(name, 40, 0)
		UIKit.glide(title, 40, 0, 0.04)
	end
	UIKit.stars(parent, def.rarity, 22, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 24) })
	local kind = frame(parent, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 51), Size = UDim2.fromOffset(190, 24), BackgroundTransparency = 1 })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, kind)
	image(kind, { Image = Images[def.element], ImageColor3 = element.color, Size = UDim2.fromOffset(22, 22) })
	label(kind, { LayoutOrder = 1, Text = `{def.element} · {def.role}`, FontFace = UIKit.BOLD, TextSize = 16, TextColor3 = element.color:Lerp(WHITE, 0.4), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20) })
	if not phone then
		label(parent, { Text = def.about, TextSize = 15, TextColor3 = MUTED, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(28, 80), Size = UDim2.new(1, -54, 0, 38) })
	end

	local y = phone and 78 or 122
	local grown = Growth.build(PlayerState.data, id)
	local row = frame(parent, { Position = UDim2.fromOffset(24, y), Size = UDim2.new(1, -48, 0, 46), BackgroundTransparency = 1 })
	for i, info in STATS do
		local cell = frame(row, { Position = UDim2.fromScale((i - 1) / #STATS, 0), Size = UDim2.fromScale(1 / #STATS, 1), BackgroundTransparency = 1 })
		if i > 1 then frame(cell, { Position = UDim2.fromScale(0, 0.15), Size = UDim2.new(0, 1, 0.7, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.8 }) end
		local value = Growth.stat(grown, info[2])
		label(cell, { Text = info[1], TextSize = 14, TextColor3 = MUTED, TextXAlignment = MIDDLE, Size = UDim2.new(1, 0, 0, 17) })
		label(cell, { Text = UIKit.commas(value), FontFace = UIKit.BOLD, TextSize = 23, TextColor3 = value > def.stats[info[2]] and GOLD or WHITE, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 26) })
	end

	-- Pages
	local pages = { { "moves", "Moves" } }
	for formId, form in def.forms or {} do table.insert(pages, { formId, form.name }) end
	table.insert(pages, { "awakenings", `Awakenings {level}/{Awakenings.max}` })
	y += phone and 52 or 56
	local tabs = frame(parent, { Name = "Pages", Position = UDim2.fromOffset(24, y), Size = UDim2.new(1, -48, 0, phone and 42 or 32), BackgroundTransparency = 1 })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalFlex = Enum.UIFlexAlignment.Fill, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, tabs)
	for i, info in pages do
		local open = info[1] == view.page
		local tab = UIKit.textButton(tabs, { Name = info[1], LayoutOrder = i, Text = info[2], TextSize = 16, Size = UDim2.new(1 / #pages, -8, 1, 0), BackgroundColor3 = open and GOLD or INK, BackgroundTransparency = open and 0 or 0.35, TextColor3 = open and INK or MUTED }, function() onPage(info[1]) end)
		if not open then stroke(tab, GOLD, 1, 0.6) end
	end

	y += phone and 48 or 40
	local form = def.forms and def.forms[view.page]
	local items = view.page == "awakenings" and awakenings(def, level) or moves(def, form)
	local picked = view.picked or view.page == "awakenings" and math.min(level + 1, #items) or 1
	picker(parent, y, items, Colors(form or def), picked, onPick)
end

return function(root)
	local phone = UIKit.onPhone()
	local side, bottom = phone and 24 or 40, phone and 12 or 24 -- space left at the edges of the screen
	local roster = math.ceil(#everyone / HEROES_PER_ROW) * ROW_HEIGHT - 7 -- the height of the cards of all heroes
	Menus.shade(root, 0, 170)
	Menus.shade(root, 1, roster + 160)
	local top = Menus.header(root, "team", "Team", "The first hero is who you walk around as. In battle the fastest hero acts first.")
	local free = top + bottom + roster + 40 -- what the cards below and everything above leave of the height
	local wide = math.clamp(root.Size.X.Offset - 2 * side - GRID_WIDTH - 20, 400, 560) -- the panel with the details
	local tall = math.min(root.Size.Y.Offset - top - bottom, 600)
	local stage = frame(root, { Name = "Stage", Position = UDim2.fromOffset(side + SLOT_WIDTH, top), Size = UDim2.new(1, -2 * side - SLOT_WIDTH - wide - 20, 1, -free), BackgroundTransparency = 1, Active = true, ZIndex = 0 })
	local showcase = HeroShowcase.new(stage)
	local team, owned = table.clone(PlayerState.data.Team), PlayerState.data.Characters
	local selected = team[1]
	local view = { page = "moves", fresh = true }
	local content, hint, show

	local function change(message)
		Audio.play(message and "ui.deny" or "ui.confirm")
		if message then
			hint.Text = message
			return
		end
		PlayerState.ask("team", team)
		show()
	end
	local function toggle()
		local place = table.find(team, selected)
		if place and #team == 1 then return change("A team needs at least one hero.") end
		if not place and #team == MAX_TEAM then return change("The team is full. Remove someone first.") end
		if place then table.remove(team, place) else table.insert(team, selected) end
		change()
	end
	local function lead()
		local place = table.find(team, selected)
		if place then table.remove(team, place) end
		if #team == MAX_TEAM then table.remove(team) end
		table.insert(team, 1, selected)
		change()
	end
	local function turnTo(page)
		Audio.play("click")
		view.page, view.picked = page, nil
		show()
	end
	local function choose(id)
		view.fresh = selected ~= id
		selected = id
		turnTo(view.page == "awakenings" and view.page or "moves")
	end

	function show()
		local first = content == nil
		local focus = GuiService.SelectedObject
		if content then content:Destroy() end
		content = frame(root, { Name = "Content", Position = UDim2.fromOffset(side, top), Size = UDim2.new(1, -2 * side, 1, -top - bottom), BackgroundTransparency = 1 })
		local slotHeight = math.min(110, (root.Size.Y.Offset - free - (MAX_TEAM - 1) * SLOT_GAP) / MAX_TEAM)
		for i = 1, MAX_TEAM do
			local id = team[i]
			local card = slotCard(content, i, slotHeight, id, id == selected, function() if id then choose(id) end end)
			if first then UIKit.glide(card, -SLOT_WIDTH - side, 0, i * 0.03) end
		end
		local count = 0
		for _ in owned do count += 1 end
		UIKit.outlined(label(content, { Text = `Heroes  {count} of {#everyone}`, FontFace = UIKit.BOLD, TextSize = 18, Position = UDim2.new(0, 2, 1, -roster - 32), Size = UDim2.fromOffset(150, 24) }))
		local grid = frame(content, { Position = UDim2.new(0, 0, 1, -roster), Size = UDim2.fromOffset(GRID_WIDTH, roster), BackgroundTransparency = 1 })
		if first then UIKit.glide(grid, 0, roster + bottom, 0.05) end
		for i, id in everyone do
			heroChip(grid, i, id, owned[id] ~= nil, table.find(team, id), id == selected, function() choose(id) end)
		end

		local panel = frame(content, { Name = "Details", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(wide, tall), BackgroundColor3 = WHITE, BackgroundTransparency = 0.12 })
		round(panel, 18)
		stroke(panel, GOLD, 1.5, 0.4)
		new("UIGradient", { Rotation = 70, Color = ColorSequence.new(INK, Colors(Characters[selected]).deep:Lerp(INK, 0.66)) }, panel)
		if first then UIKit.glide(panel, wide + side, 0, 0.04) end
		local copies = owned[selected] or 0
		showcase:show(selected, copies > 0)
		details(panel, selected, copies, view, turnTo, function(i) view.picked = i end)
		view.fresh = false
		CardPage.button(content, UDim2.fromOffset(SLOT_WIDTH + 14, 0), function() CardPage.open(root, show) end)
		frame(panel, { Name = "Grow", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, -FOOT + 50), Size = UDim2.new(1, -48, 0, 44), BackgroundTransparency = 1 })
		local place = table.find(team, selected)
		local height = phone and 56 or 46
		local function button(name, text, right, color, onPressed)
			return UIKit.textButton(panel, { Name = name, Text = text, TextSize = 18, AnchorPoint = Vector2.new(right and 1 or 0, 1), Position = UDim2.new(right and 1 or 0, right and -24 or 24, 1, FOOT_EDGE), Size = UDim2.new(0.5, -30, 0, height), BackgroundColor3 = color }, onPressed)
		end
		if copies > 0 then
			HeroGrowth.button(panel.Grow, selected, function()
				HeroGrowth.open(root, showcase, selected, function(id)
					selected = id
					show()
				end)
			end)
			button("Toggle", place and "Remove from team" or "Add to team", false, place and MUTED or GOLD, toggle)
			if place ~= 1 then
				button("Lead", "Make leader", true, WHITE, lead)
			else
				label(panel, { Name = "Leads", Text = "Leads the team", FontFace = UIKit.BOLD, TextSize = 18, TextColor3 = GOLD, TextXAlignment = MIDDLE, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, FOOT_EDGE), Size = UDim2.new(0.5, -30, 0, height) })
			end
		else
			label(panel, { Text = "Not met yet. Call them at the wishing fountain.", FontFace = UIKit.BOLD, TextSize = 17, TextColor3 = UIKit.RED, TextXAlignment = MIDDLE, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, FOOT_EDGE), Size = UDim2.new(1, -48, 0, height) })
		end
		local about = ""
		if view.page == "awakenings" then
			about = copies >= Wishes.maxCopies and "Fully awakened: every buff is active."
				or `{copies > 0 and `Copy {copies} of {Wishes.maxCopies}. ` or ""}Every extra copy switches on the next awakening.`
		end
		hint = UIKit.outlined(label(content, { Name = "Hint", Text = about, FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(0, 160, 1, -roster - 32), Size = UDim2.fromOffset(GRID_WIDTH - 162, 24) }))
		if focus then UIKit.select(content, focus.Name) end
	end
	show()
	return function() showcase:destroy() end
end
