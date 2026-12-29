-- The moves of the hero whose turn it is: three buttons, the team's skill points above them, and a card that explains the
-- chosen move. The first press on a button chooses its move, and the next one uses it: see BattleController.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Colors = require(Data.Colors)
local Images = require(Data.Images)
local Ambience = require(script.Parent.Ambience)
local Audio = require(script.Parent.Audio)
local BattleInput = require(script.Parent.BattleInput)
local CameraRig = require(script.Parent.CameraRig)
local UIKit = require(script.Parent.UIKit)

local MoveButtons = {}
MoveButtons.__index = MoveButtons

local new, tween, label, image, frame = UIKit.new, UIKit.tween, UIKit.label, UIKit.image, UIKit.frame
local INK, PANEL, GOLD, WHITE = UIKit.INK, UIKit.PANEL, UIKit.GOLD, UIKit.WHITE
local BOLD = UIKit.BOLD
local CENTER = Vector2.new(0.5, 0.5)
local ALIGN = Enum.TextXAlignment

local MOVES = {
	{ slot = "basic", cost = "+1", size = 88 },
	{ slot = "skill", cost = "-1", size = 104 },
	{ slot = "special", size = 78 },
}
local POINTS, EMPTY = 5, 0.8 -- how many there are at most, and how clear the ones are that the team doesn't have
local PLACE, AWAY = UDim2.new(1, -30, 1, -26), UDim2.new(1, 30, 1, -26)
local CARD = 300 -- how wide the card is
local CARD_PLACE, CARD_AWAY = UDim2.new(1, -26, 1, -222), UDim2.new(1, 24, 1, -222) -- right over the buttons, and beside whoever stands on the field
local REACH = {
	enemy = "One enemy", blast = "One enemy and its neighbours", allEnemies = "Every enemy",
	self = "Only for themselves", ally = "One ally", allAllies = "The whole team",
}

local DROP = UDim2.fromOffset(0, 190) -- where the buttons go that weren't used: down and out of the picture
local FLARE = 0.26 -- seconds that the button of a move is still there once it is used
local SPENT = 0.13 -- seconds that a skill point flies into the button. The move itself begins right after that
local FLIGHT, BEFORE = 0.42, UDim2.fromOffset(-330, -40) -- seconds that a skill point flies, and where it comes from if nobody has earned it
local DEEP = Color3.fromRGB(214, 160, 84)
local RUNNING = ColorSequence.new({ -- a light on the edge of the chosen button
	ColorSequenceKeypoint.new(0, DEEP), ColorSequenceKeypoint.new(0.36, GOLD), ColorSequenceKeypoint.new(0.5, WHITE), ColorSequenceKeypoint.new(0.64, GOLD), ColorSequenceKeypoint.new(1, DEEP),
})

local function square(size) return UDim2.fromOffset(size, size) end

-- The middle of something on the screen, in layout units. parent: a frame that fills the root (see UIKit.screen)
local function middleOf(parent, thing)
	local scale = parent.AbsoluteSize.X / parent.Parent.Size.X.Offset
	return (thing.AbsolutePosition + thing.AbsoluteSize / 2 - parent.AbsolutePosition) / scale
end

-- A ring that opens around a place and is gone
local function ring(parent, place, size, zindex)
	local picture = image(parent, { Image = Images.ring, ImageColor3 = GOLD, AnchorPoint = CENTER, Position = place, Size = square(size), ZIndex = zindex })
	tween(picture, 0.34, { Size = square(size * 2.1), ImageTransparency = 1 }, Enum.EasingStyle.Quad).Completed:Once(function() picture:Destroy() end)
end

-- A skill point flies in a bow from one place to another. arrived() is called when it is there.
local function fly(parent, from, to, seconds, wait, arrived)
	local lane = frame(parent, { Position = UDim2.fromOffset(from.X, 0), Size = square(0), BackgroundTransparency = 1, ZIndex = 7 })
	local gem = frame(lane, { AnchorPoint = CENTER, Position = UDim2.fromOffset(0, from.Y), Size = square(17), Rotation = 45, BackgroundColor3 = GOLD, Visible = false })
	UIKit.round(gem, 3)
	UIKit.stroke(gem, WHITE, 1.5)
	task.delay(wait, function() gem.Visible = true end)
	tween(lane, seconds, { Position = UDim2.fromOffset(to.X, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, wait)
	tween(gem, seconds, { Position = UDim2.fromOffset(0, to.Y), Rotation = 405 }, Enum.EasingStyle.Back, Enum.EasingDirection.In, wait).Completed:Once(function()
		lane:Destroy()
		arrived()
	end)
end

-- onPressed(slot) is called for every press.
function MoveButtons.new(parent, onPressed)
	local self = setmetatable({ parent = parent, moves = {}, points = {}, count = 0 }, MoveButtons)
	local phone = UIKit.onPhone()
	self.panel = frame(parent, { Name = "Moves", AnchorPoint = Vector2.new(1, 1), Position = PLACE, Size = UDim2.fromOffset(400, 190), BackgroundTransparency = 1, Visible = false })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 18), SortOrder = Enum.SortOrder.LayoutOrder }, self.panel)
	for i, move in MOVES do
		local size, middle = move.size, UDim2.new(0.5, 0, 0, move.size / 2)
		local column = frame(self.panel, { LayoutOrder = i, Size = UDim2.fromOffset(math.max(size, 98), size + 36), BackgroundTransparency = 1 })
		-- A magic circle that turns behind the button of the chosen move
		local circle = image(column, { Image = Images.sigil, ImageTransparency = 1, AnchorPoint = CENTER, Position = middle, Size = square(size * 1.2), ZIndex = 0 })
		Ambience.spin(circle, 16)
		local holder = frame(column, { AnchorPoint = CENTER, Position = middle, Size = square(size), BackgroundTransparency = 1 })
		local button = new("TextButton", { Name = move.slot, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, Text = "" }, holder)
		UIKit.round(button)
		UIKit.pressable(button, function() onPressed(move.slot) end)
		local icon = image(button, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromScale(0.56, 0.56), ZIndex = 2 })
		BattleInput.hint(button, move.slot, { Position = UDim2.fromScale(0.5, 0.98) })
		if move.cost then
			local cost = label(button, { Text = move.cost, FontFace = BOLD, TextSize = 14, TextColor3 = INK, TextXAlignment = ALIGN.Center, BackgroundTransparency = 0, BackgroundColor3 = GOLD, AnchorPoint = CENTER, Position = UDim2.fromScale(0.88, 0.14), Size = UDim2.fromOffset(30, 22), ZIndex = 3 })
			UIKit.round(cost)
		end
		-- Long names take two lines. Phones show no key under the button, which leaves room for their bigger text
		local name = label(column, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, size + (phone and 6 or 13)), Size = UDim2.new(1, 14, 0, phone and 38 or 34), FontFace = BOLD, TextSize = 13, TextXAlignment = ALIGN.Center, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
		UIKit.outlined(name)
		local edge = UIKit.stroke(button, WHITE, 2.5)
		local running = new("UIGradient", { Color = RUNNING, Enabled = false }, edge)
		Ambience.spin(running, 1.7)
		self.moves[move.slot] = {
			button = button, icon = icon, name = name, circle = circle, size = size, scale = new("UIScale", {}, holder),
			column = column, holder = holder, middle = middle, below = name.Position,
			tint = new("UIGradient", { Rotation = 90 }, button), edge = edge, running = running,
		}
	end
	self:_buildPoints(parent)
	self:_buildCard(parent)
	return self
end

function MoveButtons:_buildPoints(parent)
	local row = frame(parent, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -34, 1, -186), Size = UDim2.fromOffset(230, 26), BackgroundTransparency = 1 })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	self.row = row
	UIKit.outlined(label(row, { Size = UDim2.fromOffset(94, 20), Text = "Skill points", TextSize = 14, FontFace = BOLD }))
	for i = 1, POINTS do
		local place = frame(row, { LayoutOrder = i, Size = square(15), BackgroundTransparency = 1 }) -- lists don't let their items turn
		local pip = frame(place, { Size = UDim2.fromScale(1, 1), Rotation = 45, BackgroundColor3 = GOLD, BackgroundTransparency = EMPTY })
		UIKit.round(pip, 3)
		UIKit.stroke(pip, WHITE, 1, 0.4)
		self.points[i] = pip
	end
end

function MoveButtons:_buildCard(parent)
	local card = frame(parent, { Name = "About", AnchorPoint = Vector2.new(1, 1), Position = CARD_PLACE, Size = UDim2.fromOffset(CARD, 164), BackgroundColor3 = WHITE, Visible = false })
	UIKit.round(card, 14)
	self.cardEdge = UIKit.stroke(card, WHITE, 1.5, 0.2)
	self.cardTint = new("UIGradient", { Rotation = 25, Transparency = NumberSequence.new(0.12, 0.3) }, card)
	self.card = card
	self.cardIcon = image(card, { AnchorPoint = CENTER, Position = UDim2.fromOffset(32, 30), Size = UDim2.fromOffset(34, 34), ZIndex = 2 })
	self.title = label(card, { Position = UDim2.fromOffset(58, 9), Size = UDim2.new(1, -66, 0, 24), FontFace = UIKit.TITLE, TextSize = 19, ZIndex = 2 })
	self.reach = label(card, { Position = UDim2.fromOffset(58, 32), Size = UDim2.new(1, -66, 0, 18), FontFace = BOLD, TextSize = 13, TextColor3 = GOLD, ZIndex = 2 })
	self.about = label(card, { Position = UDim2.fromOffset(14, 56), Size = UDim2.new(1, -28, 0, 74), TextSize = 14, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 2 })
	self.again = label(card, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -8), Size = UDim2.new(1, -28, 0, 20), FontFace = BOLD, TextSize = 14, TextColor3 = GOLD, ZIndex = 2 })
	Ambience.breathe(self.again, 0.8, { TextTransparency = 0.5 })
	self.about:GetPropertyChangedSignal("TextBounds"):Connect(function() self:_fitCard() end)
	for _, slot in { "skill", "special" } do -- the key to press, on devices that have keys
		local corner = frame(card, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -8), Size = UDim2.fromOffset(24, 19), BackgroundTransparency = 1, ZIndex = 3 })
		BattleInput.hint(corner, slot, { Position = UDim2.fromScale(0.5, 0.5) })
		self.moves[slot].key = corner
	end
end

-- The card is as tall as its text, which is measured in pixels of the screen.
function MoveButtons:_fitCard()
	local scale = self.card.AbsoluteSize.X / CARD
	self.card.Size = UDim2.fromOffset(CARD, 94 + self.about.TextBounds.Y / scale)
end

-- Shows a hero's moves: def is who they are now, and unit and points are what the server says about them.
function MoveButtons:show(def, unit, points)
	local colors = Colors(def)
	self.def, self.unit, self.colors, self.chosen = def, unit, colors, nil
	self.card.Visible = false
	local icons = { basic = Images[def.icon], skill = Images[def.element], special = Images.star }
	for slot, move in self.moves do
		local usable = slot == "basic" or (slot == "skill" and points > 0) or (slot == "special" and not unit.specialUsed)
		move.usable = usable
		move.name.Text = usable and def.abilities[slot].name or slot == "skill" and "No points" or unit.form and `{unit.formTurns} turns left` or "Used"
		move.icon.Image, move.icon.ImageTransparency = icons[slot], usable and 0 or 0.65
		move.tint.Color = slot == "basic" and ColorSequence.new(PANEL, INK) or ColorSequence.new(colors.color, colors.deep)
		move.button.BackgroundTransparency = usable and 0.05 or 0.6
		move.edge.Transparency = usable and 0.1 or 0.75
		move.circle.ImageColor3 = colors.color:Lerp(WHITE, 0.35)
		move.holder.Position, move.name.Position = move.middle, move.below
	end
	self.leaving = nil
	self.panel.Visible = true
	self.panel.Position = AWAY
	tween(self.panel, UIKit.COME, { Position = PLACE })
end

function MoveButtons:hide()
	self.panel.Visible, self.card.Visible = self.leaving ~= nil, false
	self.chosen = nil
	self:setPoints(self.count)
end

-- A move is used: its button flares up and is gone a moment later, and the others drop out of the picture. A skill gets its point.
function MoveButtons:launch(slot)
	local used, leaving = self.moves[slot], {}
	self.leaving = leaving
	for _, move in self.moves do
		if move == used then continue end
		tween(move.holder, UIKit.GO, { Position = move.middle + DROP }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween(move.name, UIKit.GO, { Position = move.below + DROP }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	tween(used.scale, 0.1, { Scale = 1.25 }, Enum.EasingStyle.Quad)
	tween(used.scale, FLARE - 0.1, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In, 0.1)
	tween(used.circle, FLARE, { ImageTransparency = 1, Size = square(used.size * 2.6) }, Enum.EasingStyle.Quad)
	ring(used.column, used.middle, used.size, 0)
	if slot == "skill" and self.count > 0 then
		fly(self.parent, middleOf(self.parent, self.points[self.count]), middleOf(self.parent, used.button), SPENT, 0, function() end)
		self.count -= 1 -- the server will say so in a moment
	end
	local function gone()
		if self.leaving ~= leaving then return end
		self.leaving = nil
		self.panel.Visible = false
	end
	task.delay(FLARE, gone)
	CameraRig.atCut(gone) -- nothing of it lies over the first picture of the move
end

-- Marks the button of the chosen move. Skills and specials are explained on the card.
function MoveButtons:choose(slot)
	if self.chosen == slot then return end
	self.chosen = slot
	for other, move in self.moves do
		local chosen = other == slot
		tween(move.scale, 0.25, { Scale = chosen and 1.1 or 0.92 }, chosen and Enum.EasingStyle.Back or nil)
		tween(move.circle, 0.3, { ImageTransparency = chosen and 0 or 1, Size = square(move.size * (chosen and 1.85 or 1.2)) }, chosen and Enum.EasingStyle.Back or nil)
		move.running.Enabled = chosen
		move.edge.Thickness = chosen and 3.5 or 2.5
		if move.key then move.key.Visible = chosen end
	end
	self:setPoints(self.count)

	self.card.Visible = slot ~= "basic"
	if slot == "basic" then return end
	local ability, left = self.def.abilities[slot], self.unit.specialsLeft
	self.cardEdge.Color = self.colors.color
	self.cardTint.Color = ColorSequence.new(INK, INK:Lerp(self.colors.deep, 0.75))
	self.cardIcon.Image, self.cardIcon.ImageColor3 = self.moves[slot].icon.Image, self.colors.color:Lerp(WHITE, 0.5)
	self.title.Text = ability.name
	self.reach.Text = REACH[ability.target] .. (slot == "special" and ` · {left} {left == 1 and "use" or "uses"} left` or "")
	self.about.Text = ability.description
	self.again.Text = ability.target == "ally" and "Choose an ally, then press again" or "Press again to use it"
	self:_fitCard()
	self.card.Position = CARD_AWAY
	tween(self.card, UIKit.COME, { Position = CARD_PLACE })
end

-- Whether the card lies over a place on the screen. All in layout units; screen is the size of the whole.
function MoveButtons:covers(x, y, screen)
	if not self.card.Visible then return false end
	local low = screen.Y + CARD_PLACE.Y.Offset
	return x > screen.X + CARD_PLACE.X.Offset - CARD - 40 and y > low - self.card.Size.Y.Offset - 14 and y < low + 14
end

-- Shakes the picture on a button whose move can't be used now.
function MoveButtons:refuse(slot)
	local icon = self.moves[slot].icon
	icon.Rotation = 16
	tween(icon, 0.6, { Rotation = 0 }, Enum.EasingStyle.Elastic)
end

-- How many skill points the team has. The one that the chosen move takes or gives blinks. A new one flies to its place from the
-- card of the hero who has earned it (card, see BattleUI), after some seconds.
function MoveButtons:setPoints(count, card, wait)
	local won = self.told and count > self.count
	self.count, self.told = count, true
	if self.blinking then self.blinking:Cancel() end
	self.blinking = nil
	local spends = self.chosen == "skill"
	local changing = spends and count or self.chosen == "basic" and count + 1
	for i, pip in self.points do
		local full = i <= count and 0 or EMPTY
		if i == changing then
			pip.BackgroundTransparency = full
			self.blinking = UIKit.pulse(pip, 0.45, { BackgroundTransparency = spends and 0.75 or 0.3 })
		elseif won and i == count or self.coming == pip then
			pip.BackgroundTransparency = EMPTY
		else
			tween(pip, 0.2, { BackgroundTransparency = full })
		end
	end
	if won then self:_earn(self.points[count], card, wait) end
end

function MoveButtons:_earn(pip, card, wait)
	self.coming = pip
	local place = pip.Parent
	local function arrive()
		if self.coming == pip then self.coming = nil end
		pip.BackgroundTransparency = 0
		ring(place, UDim2.fromScale(0.5, 0.5), 20, 0)
		local size = pip:FindFirstChildOfClass("UIScale") or new("UIScale", {}, pip)
		size.Scale = 2
		tween(size, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		Audio.play("ui.count", 1.1)
	end
	task.delay(wait, function() -- now the row is where it stays
		if not place:IsDescendantOf(game) then return end
		local to = middleOf(self.parent, place)
		local from = card and middleOf(self.parent, card.portrait) or to + Vector2.new(BEFORE.X.Offset, BEFORE.Y.Offset)
		fly(self.parent, from, to, FLIGHT, 0, arrive)
	end)
end

return MoveButtons
