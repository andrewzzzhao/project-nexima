-- What one hero is and can do: the panel on the right of the team menu. It stays there while one hero follows the other. Their
-- words slide in, their numbers run on from those before, and it is as high as the longest of their texts needs.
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
local Effects = require(script.Parent.Effects)
local HeroGrowth = require(script.Parent.HeroGrowth)
local MoveIcon = require(script.Parent.MoveIcon)
local PlayerState = require(script.Parent.PlayerState)
local UIKit = require(script.Parent.UIKit)
local Parts = require(script.Parent.HeroGrowth.Parts)

local HeroDetails = {}
HeroDetails.__index = HeroDetails

local new, label, image, frame = UIKit.new, UIKit.label, UIKit.image, UIKit.frame
local round, stroke = UIKit.round, UIKit.stroke
local INK, GOLD, WHITE, MUTED = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED
local CENTER = Vector2.new(0.5, 0.5)
local MIDDLE, RIGHT, TOP = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right, Enum.TextYAlignment.Top

local SIDE = 24 -- space at the left and right edge of the panel
local FOOT, FOOT_EDGE = 120, -16 -- the height of its lower part, and where the buttons there end
local ROW, DISC = 80, 56 -- the row of round buttons, and one of them
local HEAD = 32 -- the title of the box below them
local SMALL, USUAL = { size = 15, line = 18.5 }, { size = 17, line = 21 } -- the text in it
local COPIES = 26 -- and below an awakening the line about copies
local SHADOW = Color3.fromRGB(38, 40, 104) -- what isn't there yet
local STATS = { { "HP", "hp" }, { "Attack", "attack" }, { "Defense", "defense" }, { "Speed", "speed" } }
local MOVES = { { "basic", "Basic" }, { "skill", "Skill" }, { "ultimate", "Ultimate" }, { "special", "Special" } }

-- A hero's own moves, or the ones of a form they can transform into, after what makes that form special.
local function moves(def, form)
	local owner, items = form or def, {}
	if form then table.insert(items, { image = Images.Tear, kind = "Passive", name = def.passive.name, text = def.passive.description, active = true }) end
	for _, move in MOVES do
		local slot, what = move[1], owner.abilities[move[1]]
		if form and slot == "special" then continue end
		table.insert(items, { image = MoveIcon(owner, slot), kind = move[2], name = what.name, text = what.description, active = true, slot = not form and slot or nil })
	end
	return items
end

-- The six buffs that extra copies switch on.
local function awakenings(def, level)
	local items = {}
	for i, awakening in Awakenings.of(def.id) do
		table.insert(items, { image = Images.star, number = i, kind = i <= level and "Active" or i == level + 1 and "Next copy" or "Asleep", name = awakening.name, text = awakening.text, active = i <= level })
	end
	return items
end

-- calls: move(slot) when a move is pressed, grow(), toggle() and lead() for the buttons at the foot.
function HeroDetails.new(parent, wide, tall, calls)
	local phone = UIKit.onPhone()
	local self = setmetatable({ wide = wide, tall = tall, calls = calls, page = "moves" }, HeroDetails)
	self.panel = frame(parent, { Name = "Details", AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(wide, tall), BackgroundColor3 = WHITE, BackgroundTransparency = 0.12 })
	round(self.panel, 18)
	stroke(self.panel, GOLD, 1.5, 0.4)
	self.tint = new("UIGradient", { Rotation = 70, Color = ColorSequence.new(INK) }, self.panel)

	self.stats, self.numbers = frame(self.panel, { Name = "Numbers", Position = UDim2.fromOffset(SIDE, 0), Size = UDim2.new(1, -2 * SIDE, 0, 46), BackgroundTransparency = 1 }), {}
	for i, info in STATS do
		local cell = frame(self.stats, { Position = UDim2.fromScale((i - 1) / #STATS, 0), Size = UDim2.fromScale(1 / #STATS, 1), BackgroundTransparency = 1 })
		if i > 1 then frame(cell, { Position = UDim2.fromScale(0, 0.15), Size = UDim2.new(0, 1, 0.7, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.8 }) end
		label(cell, { Text = info[1], TextSize = 14, TextColor3 = MUTED, TextXAlignment = MIDDLE, Size = UDim2.new(1, 0, 0, 17) })
		self.numbers[i] = label(cell, { FontFace = UIKit.BOLD, TextSize = 23, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 26) })
	end

	-- The foot: what can be done with them
	local height = phone and 56 or 46
	self.grow = frame(self.panel, { Name = "Grow", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, SIDE, 1, FOOT_EDGE - height - 10), Size = UDim2.new(1, -2 * SIDE, 0, 42), BackgroundTransparency = 1 })
	local function seat(right) return { TextSize = 18, AnchorPoint = Vector2.new(right and 1 or 0, 1), Position = UDim2.new(right and 1 or 0, right and -SIDE or SIDE, 1, FOOT_EDGE), Size = UDim2.new(0.5, -SIDE - 6, 0, height) } end
	local function put(properties, more)
		for key, value in more do properties[key] = value end
		return properties
	end
	self.toggle = UIKit.textButton(self.panel, put(seat(false), { Name = "Toggle", TextSize = 17 }), calls.toggle)
	self.lead = UIKit.textButton(self.panel, put(seat(true), { Name = "Lead", Text = "Make leader", BackgroundColor3 = WHITE }), calls.lead)
	self.leads = label(self.panel, put(seat(true), { Name = "Leads", Text = "Leads the team", FontFace = UIKit.BOLD, TextColor3 = GOLD, TextXAlignment = MIDDLE }))
	self.unknown = label(self.panel, put(seat(false), { Text = "Not met yet. Call them at the wishing fountain.", FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = UIKit.RED, TextXAlignment = MIDDLE, Size = UDim2.new(1, -2 * SIDE, 0, height) }))
	return self
end

---- Who they are

-- copies: how many of this hero the player has, and place: which one they are in the team, or nil.
function HeroDetails:show(id, copies, place)
	local first = self.id == nil
	self.id, self.copies = id, copies
	self.page, self.picked = self.page == "awakenings" and self.page or "moves", nil
	if self.sheet then self.sheet:Destroy() end
	local def = Characters[id]
	local element, colors = Elements[def.element], Colors(def)
	local phone, inside = UIKit.onPhone(), self.wide - 2 * SIDE

	local sheet = frame(self.panel, { Name = "Sheet", Size = UDim2.new(1, 0, 1, -FOOT), BackgroundTransparency = 1 })
	self.sheet = sheet
	image(sheet, { Image = Images[def.element], ImageColor3 = colors.color, ImageTransparency = 0.9, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 6), Size = UDim2.fromOffset(136, 136), ZIndex = 0 })
	local kind = frame(sheet, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -SIDE, 0, 50), Size = UDim2.fromOffset(190, 24), BackgroundTransparency = 1 })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, kind)
	image(kind, { Image = Images[def.element], ImageColor3 = element.color, Size = UDim2.fromOffset(22, 22) })
	label(kind, { LayoutOrder = 1, Text = `{def.element} · {def.role}`, FontFace = UIKit.BOLD, TextSize = 16, TextColor3 = element.color:Lerp(WHITE, 0.4), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20) })
	local words = {
		label(sheet, { Text = def.name, FontFace = UIKit.TITLE, TextSize = 40, Position = UDim2.fromOffset(SIDE + 2, 10), Size = UDim2.fromOffset(230, 42) }),
		UIKit.stars(sheet, def.rarity, 22, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -SIDE, 0, 22) }),
		label(sheet, { Text = def.title, FontFace = UIKit.BOLD, TextSize = 17, TextColor3 = GOLD, Position = UDim2.fromOffset(SIDE + 4, 52), Size = UDim2.fromOffset(240, 20) }),
		kind,
	}
	local y = 78
	if not phone then
		local lines = UIKit.lines(def.about, 15, inside - 6)
		table.insert(words, label(sheet, { Text = def.about, TextSize = 15, TextColor3 = MUTED, TextWrapped = true, TextYAlignment = TOP, Position = UDim2.fromOffset(SIDE + 4, y), Size = UDim2.fromOffset(inside - 4, lines * 18.5) }))
		y += lines * 18.5 + 10
	end
	for i, piece in words do UIKit.enter(piece, 36, 0, first and 0.12 or (i - 1) * 0.02) end

	-- The panel is as high as the longest text of all their pages needs. On phones there is no height to spare.
	local level, about = Awakenings.level(copies), {}
	for _, item in moves(def) do table.insert(about, item.text) end
	for _, form in def.forms or {} do
		for _, item in moves(def, form) do table.insert(about, item.text) end
	end
	local tabs = phone and 42 or 30
	local free = self.tall - FOOT - (y + 46 + 8 + tabs + 10 + ROW + 4) - 8
	local function need(font)
		local most, high = 2, 0
		for _, text in about do most = math.max(most, UIKit.lines(text, font.size, inside - 32)) end
		for _, item in awakenings(def, level) do high = math.max(high, HEAD + UIKit.lines(item.text, SMALL.size, inside - 32) * SMALL.line + COPIES) end
		return math.max(HEAD + most * font.line + 10, high)
	end
	self.font = need(USUAL) <= free and USUAL or SMALL
	local box = phone and free or math.min(free, need(self.font))
	self.box = box

	local height = y + 46 + 8 + tabs + 10 + ROW + 4 + box + 8 + FOOT
	if first then
		self.panel.Size, self.stats.Position = UDim2.fromOffset(self.wide, height), UDim2.fromOffset(SIDE, y)
	else
		UIKit.tween(self.panel, 0.28, { Size = UDim2.fromOffset(self.wide, height) })
		UIKit.tween(self.stats, 0.28, { Position = UDim2.fromOffset(SIDE, y) })
	end
	self:_paint(Color3.new(colors.deep.R, colors.deep.G, colors.deep.B):Lerp(INK, 0.62), first)
	self:_count(def, first)
	self:_tabs(def, level, y + 54, tabs)
	self:_foot(place)
end

-- The colour of the panel goes over into that of the next hero.
function HeroDetails:_paint(color, now)
	local from = now and color or self.color
	self.color = color
	task.spawn(Effects.animate, now and 0.01 or 0.3, function(t)
		if self.color == color then self.tint.Color = ColorSequence.new(INK, from:Lerp(color, t)) end
	end)
end

-- The stats run from those of the hero before to theirs. What is more than they were born with is gold.
function HeroDetails:_count(def, now)
	local grown, values = Growth.build(PlayerState.data, def.id), {}
	for i, info in STATS do
		values[i] = Growth.stat(grown, info[2])
		self.numbers[i].TextColor3 = values[i] > def.stats[info[2]] and GOLD or WHITE
	end
	local from = not now and self.values or values
	self.values = values
	task.spawn(Effects.animate, 0.45, function(t)
		if self.values ~= values then return end
		for i, value in values do self.numbers[i].Text = UIKit.commas(math.round(value + (from[i] - value) * (1 - t) ^ 3)) end
	end)
end

---- The pages: their moves, those of a form, and their awakenings

function HeroDetails:_tabs(def, level, y, height)
	local pages = { { "moves", "Moves" } }
	for formId, form in def.forms or {} do table.insert(pages, { formId, form.name }) end
	table.insert(pages, { "awakenings", `Awakenings {level}/{Awakenings.max}` })
	local row = frame(self.sheet, { Name = "Pages", Position = UDim2.fromOffset(SIDE, y), Size = UDim2.new(1, -2 * SIDE, 0, height), BackgroundTransparency = 1 })
	local count, tabs = #pages, {}
	local function place(i) return UDim2.new((i - 1) / count, (i - 1) * 8 / count, 0, 0) end
	local size = UDim2.new(1 / count, -8 * (count - 1) / count, 1, 0)
	for i in pages do
		local pill = frame(row, { Position = place(i), Size = size, BackgroundColor3 = INK, BackgroundTransparency = 0.35 })
		round(pill)
		stroke(pill, GOLD, 1, 0.6)
	end
	local mark = frame(row, { Size = size, BackgroundColor3 = GOLD, ZIndex = 2 }) -- it glides to the page that is open
	round(mark)
	local function look(seconds)
		for i, info in pages do
			local open = info[1] == self.page
			if open then UIKit.tween(mark, seconds, { Position = place(i) }) end
			UIKit.tween(tabs[i], seconds, { TextColor3 = open and INK or MUTED })
		end
	end
	for i, info in pages do
		tabs[i] = UIKit.pressable(new("TextButton", { Name = info[1], Text = info[2], FontFace = UIKit.BOLD, TextSize = count > 2 and 14.5 or 16, Position = place(i), Size = size, BackgroundTransparency = 1, ZIndex = 3 }, row), function()
			if self.page == info[1] then return end
			Audio.play("click")
			self.page, self.picked = info[1], nil
			look(0.22)
			self:_picker(def, level, y + height + 10)
		end)
		if info[1] == self.page then mark.Position = place(i) end
	end
	look(0)
	self:_picker(def, level, y + height + 10)
end

-- Round buttons in a row, and below them what the chosen one does.
function HeroDetails:_picker(def, level, y)
	local focus = GuiService.SelectedObject
	for _, old in { "Row", "Meaning" } do
		local gui = self.sheet:FindFirstChild(old)
		if gui then gui:Destroy() end
	end
	local form = def.forms and def.forms[self.page]
	local asleep = self.page == "awakenings"
	local items, colors = asleep and awakenings(def, level) or moves(def, form), Colors(form or def)
	local row = frame(self.sheet, { Name = "Row", Position = UDim2.fromOffset(SIDE - 6, y), Size = UDim2.new(1, 12 - 2 * SIDE, 0, ROW), BackgroundTransparency = 1 })
	local box = frame(self.sheet, { Name = "Meaning", Position = UDim2.fromOffset(SIDE, y + ROW + 4), Size = UDim2.new(1, -2 * SIDE, 0, self.box), BackgroundColor3 = INK, BackgroundTransparency = 0.4 })
	round(box, 12)
	local seats = { UDim2.fromOffset(16, 7), UDim2.new(1, -16, 0, 9), UDim2.fromOffset(16, HEAD) }
	local name = label(box, { Name = "Title", FontFace = UIKit.BOLD, TextSize = 19, Position = seats[1], Size = UDim2.new(1, -120, 0, 22) })
	local kind = label(box, { Name = "Kind", FontFace = UIKit.BOLD, TextSize = 15, TextXAlignment = RIGHT, AnchorPoint = Vector2.new(1, 0), Position = seats[2], Size = UDim2.fromOffset(100, 18) })
	local font, room = asleep and SMALL or self.font, self.box - HEAD - 2 - (asleep and COPIES or 0)
	local text = label(box, { Name = "Text", TextSize = font.size, TextWrapped = true, TextYAlignment = TOP, Position = seats[3], Size = UDim2.new(1, -32, 1, -HEAD - 2) })
	if asleep then
		label(box, { Name = "Copies", Text = self.copies >= Wishes.maxCopies and "Fully awakened" or `{self.copies > 0 and `Copy {self.copies} of {Wishes.maxCopies}. ` or ""}Each copy switches on the next.`, FontFace = UIKit.BOLD, TextSize = 14, TextColor3 = GOLD, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -7), Size = UDim2.new(1, -32, 0, 18) })
	end
	local discs = {}

	local function choose(i, quietly)
		if self.picked == i and not quietly then return end
		self.picked = i
		local item = items[i]
		name.Text, kind.Text, text.Text = item.name, item.kind, item.text
		text.LineHeight = UIKit.lines(item.text, font.size, self.wide - 2 * SIDE - 32) * font.line > room and 0.92 or 1 -- close lines only where there is no room, on phones
		name.TextColor3 = item.active and WHITE or MUTED
		kind.TextColor3 = item.kind == "Asleep" and MUTED or GOLD
		for n, disc in discs do
			UIKit.tween(disc.scale, UIKit.GO, { Scale = n == i and 1.12 or 1 })
			UIKit.tween(disc.edge, UIKit.GO, { Color = n == i and GOLD or WHITE, Transparency = n == i and 0 or 0.7 })
			UIKit.tween(disc.light, UIKit.GO * 2, { ImageTransparency = n == i and 0.25 or 1 })
			disc.caption.TextColor3 = n == i and GOLD or MUTED
		end
		if quietly then return end
		for n, part in { name, kind, text } do UIKit.glide(part, 18, 0, 0, seats[n]) end
	end
	for i, item in items do
		local cell = new("TextButton", { Name = "Pick" .. i, Position = UDim2.fromScale((i - 1) / #items, 0), Size = UDim2.fromScale(1 / #items, 1), BackgroundTransparency = 1, Text = "" }, row)
		local light = image(cell, { Image = Images.glow, ImageColor3 = colors.color, ImageTransparency = 1, AnchorPoint = CENTER, Position = UDim2.fromOffset(0, DISC / 2 + 3) + UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(DISC * 2.1, DISC * 2.1) })
		local disc = frame(cell, { AnchorPoint = CENTER, Position = light.Position, Size = UDim2.fromOffset(DISC, DISC), BackgroundColor3 = WHITE, ZIndex = 2 })
		round(disc)
		new("UIGradient", { Rotation = 90, Color = item.active and ColorSequence.new(colors.color, colors.deep) or ColorSequence.new(SHADOW, INK) }, disc)
		image(disc, { Image = item.image, ImageColor3 = item.number and (item.active and GOLD or MUTED) or WHITE, ImageTransparency = item.active and 0 or 0.5, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(item.number and 0.84 or 0.7, item.number and 0.84 or 0.7) })
		if item.number then
			label(disc, { Text = tostring(item.number), FontFace = UIKit.BOLD, TextSize = 17, TextColor3 = item.active and INK or WHITE, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(0, 1), Size = UDim2.fromScale(1, 1), ZIndex = 2 })
		end
		local caption = label(cell, { Text = item.number and (item.active and "On" or "") or item.kind, FontFace = UIKit.BOLD, TextSize = 14, TextXAlignment = MIDDLE, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 16), ZIndex = 2 })
		discs[i] = { scale = new("UIScale", { Scale = 0.4 }, disc), edge = stroke(disc, WHITE, 2, 0.7), caption = caption, light = light }
		UIKit.pressable(cell, function()
			Audio.play("click")
			choose(i)
			if item.slot and self.copies > 0 then self.calls.move(item.slot) end
		end)
		cell.MouseEnter:Connect(function() choose(i) end)
		cell.SelectionGained:Connect(function() choose(i) end)
	end
	self.picked = self.picked or asleep and math.min(level + 1, #items) or 1
	choose(self.picked, true)
	for i, disc in discs do -- they come one after another
		disc.scale.Scale = 0.4
		UIKit.tween(disc.scale, 0.3, { Scale = i == self.picked and 1.12 or 1 }, Enum.EasingStyle.Back, nil, 0.05 + i * 0.03)
	end
	UIKit.enter(box, 24, 0, 0.08)
	if focus and not focus:IsDescendantOf(game) then UIKit.select(self.panel, focus.Name) end
end

---- The foot

function HeroDetails:_foot(place)
	local met = self.copies > 0
	self.grow:ClearAllChildren()
	if met then HeroGrowth.button(self.grow, self.id, self.calls.grow) end
	self.place = place
	self.toggle.Visible, self.lead.Visible, self.leads.Visible, self.unknown.Visible = met, met and place ~= 1, met and place == 1, not met
	self:_word()
end

function HeroDetails:_word()
	self.toggle.Text = self.place and "Remove from team" or "Add to team"
	UIKit.tween(self.toggle, 0.2, { BackgroundColor3 = self.place and MUTED or GOLD })
end

-- The team has changed.
function HeroDetails:put(place)
	self:_foot(place)
	if place == 1 then UIKit.pop(self.leads) end
end

-- Says for a moment why the team can't be changed like this, right where it was pressed.
function HeroDetails:deny(text)
	Audio.play("ui.deny")
	self.toggle.Text, self.said = text, {}
	UIKit.tween(self.toggle, 0.08, { BackgroundColor3 = UIKit.RED })
	local mine = self.said
	task.delay(1.4, function()
		if self.said == mine and self.toggle.Parent then self:_word() end
	end)
	Parts.shake(self.toggle)
end

return HeroDetails
