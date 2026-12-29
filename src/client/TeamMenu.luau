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
local PANEL = GRID_WIDTH + 20 -- where the panel with the details starts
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
		label(card, { Text = "Empty", FontFace = UIKit.BOLD, TextSize = 16, TextColor3 = MUTED, Position = UDim2.fromOffset(70, 0), Size = UDim2.new(1, -70, 1, 0) })
		return
	end
	local def = Characters[id]
	local colors = Colors(def)
	edge.Color = selected and WHITE or colors.color
	new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, INK), ColorSequenceKeypoint.new(0.55, colors.deep), ColorSequenceKeypoint.new(1, colors.color) }) }, card)
	image(card, { Image = Images[def.element], ImageTransparency = 0.82, AnchorPoint = CENTER, Position = UDim2.new(1, -56, 0.5, 0), Size = UDim2.fromOffset(100, 100) })
	image(card, { Image = Images.portraits[id], AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(1, -52, 1, 2), Size = UDim2.fromOffset(height + 12, height + 12), ZIndex = 2 })
	UIKit.outlined(label(card, { Text = def.name, FontFace = UIKit.BOLD, TextSize = 18, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 13, 1, -25), Size = UDim2.fromOffset(110, 22), ZIndex = 3 }))
	UIKit.stars(card, def.rarity, 14, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 11, 1, -10), ZIndex = 3 })
	label(card, { Text = index == 1 and "Leader" or tostring(index), FontFace = UIKit.BOLD, TextSize = 13, TextColor3 = index == 1 and GOLD or MUTED, Position = UDim2.fromOffset(13, 9), Size = UDim2.fromOffset(60, 16), ZIndex = 3 })
end

local function heroChip(parent, order, id, owned, place, selected, onPressed)
	local def = Characters[id]
	local pitch = (GRID_WIDTH + 7) / HEROES_PER_ROW
	local column, row = (order - 1) % HEROES_PER_ROW, (order - 1) // HEROES_PER_ROW
	local chip = new("TextButton", { Name = id, Position = UDim2.fromOffset(column * pitch, row * ROW_HEIGHT), Size = UDim2.fromOffset(pitch - 7, ROW_HEIGHT - 7), BackgroundColor3 = owned and WHITE or INK, BackgroundTransparency = owned and 0 or 0.3, Text = "", ClipsDescendants = true }, parent)
	round(chip, 12)
	stroke(chip, selected and WHITE or def.rarity == 5 and GOLD or Wishes.colors[4], selected and 3 or 1.5, selected and 0 or 0.35)
	if owned then new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Colors(def).color, Colors(def).deep) }, chip) end
	image(chip, { Image = Images.portraits[id], ImageColor3 = owned and WHITE or Color3.new(), ImageTransparency = owned and 0 or 0.35, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(92, 92) })
	UIKit.nameBar(chip, owned and def.name or "?", owned and WHITE or MUTED, 12)
	if place then
		local badge = label(chip, { Text = tostring(place), FontFace = UIKit.BOLD, TextSize = 13, TextColor3 = INK, TextXAlignment = MIDDLE, BackgroundTransparency = 0, BackgroundColor3 = GOLD, Position = UDim2.fromOffset(5, 5), Size = UDim2.fromOffset(20, 20), ZIndex = 3 })
		round(badge)
	end
	UIKit.pressable(chip, onPressed)
end

-- A hero's own moves, or the ones of a form they can transform into, below what makes that form special.
local function moveList(parent, y, height, def, form)
	local owner = form or def
	local colors = Colors(owner)
	local rows = {}
	if form then table.insert(rows, { def.passive, "Passive", "star" }) end
	for _, move in MOVES do
		local slot = move[1]
		if form and slot == "special" then continue end
		table.insert(rows, { owner.abilities[slot], move[2], slot == "basic" and owner.icon or slot == "special" and "star" or owner.element })
	end
	for i, info in rows do
		local row = frame(parent, { Position = UDim2.fromOffset(26, y + (i - 1) * height), Size = UDim2.new(1, -46, 0, height - 4), BackgroundTransparency = 1 })
		local disc = frame(row, { Position = UDim2.fromOffset(0, 6), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = WHITE })
		round(disc)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(colors.color, colors.deep) }, disc)
		image(disc, { Image = Images[info[3]], AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.58, 0.58) })
		label(row, { RichText = true, Text = `{info[1].name}  <font size="{UIKit.onPhone() and 15 or 12}" color="#b2b6d8">{info[2]}</font>`, FontFace = UIKit.BOLD, TextSize = 16, Position = UDim2.fromOffset(52, 1), Size = UDim2.new(1, -52, 0, 20) })
		label(row, { Text = info[1].description, TextSize = 13, TextColor3 = MUTED, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(52, 21), Size = UDim2.new(1, -52, 1, -21) })
	end
end

-- The six buffs that extra copies switch on. Active ones are lit. Phones show them in one column that scrolls.
local function awakeningList(parent, y, height, def, level)
	local phone = UIKit.onPhone()
	local page = new("ScrollingFrame", { Name = "Awakenings", Position = UDim2.fromOffset(20, y), Size = UDim2.new(1, -32, 0, height), BackgroundTransparency = 1, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = GOLD, Selectable = phone }, parent)
	new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, phone and 14 or 6), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2) }, page)
	new("UIGridLayout", { CellSize = phone and UDim2.new(1, 0, 0, 72) or UDim2.new(0.5, -4, 0, 72), CellPadding = UDim2.fromOffset(8, 6), SortOrder = Enum.SortOrder.LayoutOrder }, page)
	for i, awakening in Awakenings.of(def.id) do
		local active = i <= level
		local cell = frame(page, { Name = "Awakening" .. i, LayoutOrder = i, BackgroundColor3 = active and WHITE or INK, BackgroundTransparency = active and 0 or 0.5 })
		round(cell, 10)
		stroke(cell, active and GOLD or MUTED, 1.5, active and 0.25 or 0.75)
		if active then new("UIGradient", { Rotation = 20, Color = ColorSequence.new(Colors(def).deep, INK), Transparency = NumberSequence.new(0.1, 0.4) }, cell) end
		image(cell, { Image = Images.star, ImageColor3 = active and GOLD or MUTED, ImageTransparency = active and 0 or 0.65, AnchorPoint = CENTER, Position = UDim2.fromOffset(23, 24), Size = UDim2.fromOffset(38, 38) })
		label(cell, { Text = tostring(i), FontFace = UIKit.BOLD, TextSize = 14, TextColor3 = active and INK or WHITE, TextXAlignment = MIDDLE, AnchorPoint = CENTER, Position = UDim2.fromOffset(23, 25), Size = UDim2.fromOffset(38, 20), ZIndex = 2 })
		label(cell, { Name = "Title", Text = awakening.name, FontFace = UIKit.BOLD, TextSize = 14, TextColor3 = active and GOLD or MUTED, Position = UDim2.fromOffset(47, 5), Size = UDim2.new(1, -52, 0, 18) })
		label(cell, { Name = "Text", Text = awakening.text, TextSize = 12, TextColor3 = active and WHITE or MUTED, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(47, 23), Size = UDim2.new(1, -52, 1, -24) })
	end
end

-- What one hero is and can do. page is "moves", "awakenings" or the name of a form; onPage(page) turns to another one.
local function details(parent, id, copies, page, onPage)
	local phone = UIKit.onPhone() -- less height and bigger text, so the longer lines are left out
	local def = Characters[id]
	local element = Elements[def.element]
	local level = Awakenings.level(copies)
	label(parent, { Text = def.name, FontFace = UIKit.TITLE, TextSize = 36, Position = UDim2.fromOffset(26, 18), Size = UDim2.fromOffset(300, 40) })
	label(parent, { Text = def.title, FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = GOLD, Position = UDim2.fromOffset(28, 57), Size = UDim2.fromOffset(300, 20) })
	UIKit.stars(parent, def.rarity, 20, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 30) })
	local kind = frame(parent, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -22, 0, 56), Size = UDim2.fromOffset(170, 24), BackgroundTransparency = 1 })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, kind)
	image(kind, { Image = Images[def.element], ImageColor3 = element.color, Size = UDim2.fromOffset(20, 20) })
	label(kind, { LayoutOrder = 1, Text = `{def.element} · {def.role}`, FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = element.color:Lerp(WHITE, 0.4), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20) })
	if not phone then
		label(parent, { Text = def.about, TextSize = 14, TextColor3 = MUTED, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(28, 86), Size = UDim2.new(1, -54, 0, 38) })
	end

	local y = phone and 82 or 132
	local grown = Growth.build(PlayerState.data, id)
	local row = frame(parent, { Position = UDim2.fromOffset(26, y), Size = UDim2.new(1, -52, 0, phone and 44 or 50), BackgroundTransparency = 1 })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	for i, info in STATS do
		local box = frame(row, { LayoutOrder = i, Size = UDim2.new(0.25, -7.5, 1, 0), BackgroundColor3 = INK, BackgroundTransparency = 0.4 })
		round(box, 10)
		local value = Growth.stat(grown, info[2])
		local raised = value > def.stats[info[2]]
		label(box, { Text = info[1], TextSize = 12, TextColor3 = MUTED, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(0, phone and 3 or 5), Size = UDim2.new(1, 0, 0, 15) })
		label(box, { Text = UIKit.commas(value), FontFace = UIKit.BOLD, TextSize = 19, TextColor3 = raised and GOLD or WHITE, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(0, phone and 18 or 21), Size = UDim2.new(1, 0, 0, 24) })
	end

	-- Pages
	local pages = { { "moves", "Moves" } }
	for formId, form in def.forms or {} do table.insert(pages, { formId, form.name }) end
	table.insert(pages, { "awakenings", `Awakenings {level}/{Awakenings.max}` })
	y += phone and 50 or 58
	local tabs = frame(parent, { Name = "Pages", Position = UDim2.fromOffset(26, y), Size = UDim2.new(1, -52, 0, phone and 38 or 28), BackgroundTransparency = 1 })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalFlex = Enum.UIFlexAlignment.Fill, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, tabs)
	for i, info in pages do
		local open = info[1] == page
		local tab = UIKit.textButton(tabs, { Name = info[1], LayoutOrder = i, Text = info[2], TextSize = 14, Size = UDim2.new(1 / #pages, -8, 1, 0), BackgroundColor3 = open and GOLD or INK, BackgroundTransparency = open and 0 or 0.35, TextColor3 = open and INK or MUTED }, function() onPage(info[1]) end)
		if not open then stroke(tab, GOLD, 1, 0.6) end
	end

	y += phone and 42 or 34
	local height = phone and 63 or 58
	if page == "awakenings" then
		awakeningList(parent, y, height * 4, def, level)
	else
		moveList(parent, y, height, def, def.forms and def.forms[page])
	end
	if copies == 0 then
		label(parent, { Text = "Not met yet. Call them at the wishing fountain.", FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = UIKit.RED, TextXAlignment = MIDDLE, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 26, 1, -24), Size = UDim2.new(1, -52, 0, 30) })
	end
end

return function(root)
	local phone = UIKit.onPhone()
	local side, bottom = phone and 24 or 40, phone and 12 or 24 -- space left at the edges of the screen
	local roster = math.ceil(#everyone / HEROES_PER_ROW) * ROW_HEIGHT - 7 -- the height of the cards of all heroes
	Menus.shade(root, 0, 170)
	Menus.shade(root, 1, roster + 160)
	local top = Menus.header(root, "team", "Team", "The first hero is who you walk around as. In battle the fastest hero acts first.")
	local free = top + bottom + roster + 40 -- what the cards below and everything above leave of the height
	local stage = frame(root, { Name = "Stage", Position = UDim2.fromOffset(side + SLOT_WIDTH, top), Size = UDim2.new(0, GRID_WIDTH - SLOT_WIDTH, 1, -free), BackgroundTransparency = 1, Active = true, ZIndex = 0 })
	local showcase = HeroShowcase.new(stage)
	local team, owned = table.clone(PlayerState.data.Team), PlayerState.data.Characters
	local selected, page = team[1], "moves"
	local content, hint, show

	local function change(message)
		Audio.play("click")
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
	local function choose(id)
		Audio.play("click")
		selected = id
		if page ~= "awakenings" then page = "moves" end
		show()
	end
	local function turnTo(name)
		Audio.play("click")
		page = name
		show()
	end

	function show()
		local focus = GuiService.SelectedObject
		if content then content:Destroy() end
		content = frame(root, { Name = "Content", Position = UDim2.fromOffset(side, top), Size = UDim2.new(1, -2 * side, 1, -top - bottom), BackgroundTransparency = 1 })
		local slotHeight = math.min(110, (root.Size.Y.Offset - free - (MAX_TEAM - 1) * SLOT_GAP) / MAX_TEAM)
		for i = 1, MAX_TEAM do
			local id = team[i]
			slotCard(content, i, slotHeight, id, id == selected, function() if id then choose(id) end end)
		end
		local count = 0
		for _ in owned do count += 1 end
		UIKit.outlined(label(content, { Text = `Heroes  {count} of {#everyone}`, FontFace = UIKit.BOLD, TextSize = 18, Position = UDim2.new(0, 2, 1, -roster - 32), Size = UDim2.fromOffset(150, 24) }))
		local grid = frame(content, { Position = UDim2.new(0, 0, 1, -roster), Size = UDim2.fromOffset(GRID_WIDTH, roster), BackgroundTransparency = 1 })
		for i, id in everyone do
			heroChip(grid, i, id, owned[id] ~= nil, table.find(team, id), id == selected, function() choose(id) end)
		end

		local panel = frame(content, { Name = "Details", Position = UDim2.fromOffset(PANEL, 0), Size = phone and UDim2.new(1, -PANEL, 1, 0) or UDim2.new(1, -PANEL, 0, 530), BackgroundColor3 = WHITE })
		round(panel, 18)
		stroke(panel, GOLD, 1.5, 0.4)
		new("UIGradient", { Rotation = 70, Color = ColorSequence.new(INK, Colors(Characters[selected]).deep:Lerp(INK, 0.45)), Transparency = NumberSequence.new(0.1, 0.2) }, panel)
		local copies = owned[selected] or 0
		showcase:show(selected, copies > 0)
		details(panel, selected, copies, page, turnTo)
		if copies > 0 then
			local grow = panel:FindFirstChild("Grow") or frame(panel, { Name = "Grow", Position = UDim2.new(1, -254, 0, 18), Size = UDim2.fromOffset(122, 40), BackgroundTransparency = 1 })
			HeroGrowth.button(grow, selected, function()
				HeroGrowth.open(root, showcase, selected, function(id)
					selected = id
					show()
				end)
			end)
			local place = table.find(team, selected)
			UIKit.textButton(panel, { Name = "Toggle", Text = place and "Remove from team" or "Add to team", TextSize = 17, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 26, 1, -bottom + 4), Size = UDim2.new(0.5, -34, 0, phone and 60 or 46), BackgroundColor3 = place and MUTED or GOLD }, toggle)
			if place ~= 1 then
				UIKit.textButton(panel, { Name = "Lead", Text = "Make leader", TextSize = 17, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -26, 1, -bottom + 4), Size = UDim2.new(0.5, -34, 0, phone and 60 or 46), BackgroundColor3 = WHITE }, lead)
			end
		end
		local about = ""
		if page == "awakenings" then
			about = copies >= Wishes.maxCopies and "Fully awakened: every buff is active."
				or `{copies > 0 and `Copy {copies} of {Wishes.maxCopies}. ` or ""}Every extra copy switches on the next awakening.`
		end
		hint = UIKit.outlined(label(content, { Name = "Hint", Text = about, FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(0, 160, 1, -roster - 32), Size = UDim2.fromOffset(GRID_WIDTH - 162, 24) }))
		if focus then UIKit.select(content, focus.Name) end
	end
	show()
	return function() showcase:destroy() end
end
