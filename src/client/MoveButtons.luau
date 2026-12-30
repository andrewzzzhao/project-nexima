-- The moves of the hero whose turn it is: three buttons, the team's skill points above them, and a card that explains the
-- chosen move. The first press on a button chooses its move, and the next one uses it: see BattleController.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Colors = require(Data.Colors)
local Images = require(Data.Images)
local Ambience = require(script.Parent.Ambience)
local BattleInput = require(script.Parent.BattleInput)
local CameraRig = require(script.Parent.CameraRig)
local MoveIcon = require(script.Parent.MoveIcon)
local SkillPoints = require(script.Parent.SkillPoints)
local UIKit = require(script.Parent.UIKit)

local MoveButtons = {}
MoveButtons.__index = MoveButtons

local new, tween, label, image, frame = UIKit.new, UIKit.tween, UIKit.label, UIKit.image, UIKit.frame
local INK, GOLD, WHITE = UIKit.INK, UIKit.GOLD, UIKit.WHITE
local BOLD = UIKit.BOLD
local CENTER, MIDDLE = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
local ALIGN = Enum.TextXAlignment

local MOVES = {
	{ slot = "basic", cost = "+1", size = 88 },
	{ slot = "skill", cost = "-1", size = 104 },
	{ slot = "special", size = 78 },
}
local PLACE = UDim2.new(1, -30, 1, -34)
local CHOSEN, OTHERS, RING = 1.1, 0.92, 1.63 -- the size of the buttons, and of the circle that turns behind the chosen one
local NAME, LETTER = 21, 0.6 -- the size of the names under the buttons, and how wide a letter is at most, as a share of that
local WIDE = 98 + 38 -- how wide such a name can be. Very long words, and names that would need three lines, get smaller letters
local DIMMED = Color3.new(0.7, 0.7, 0.7) -- how bright the others are
local RISE, AFTER = 40, 0.05 -- how many pixels the buttons come from below, and how many seconds one after the other
local CARD = 300 -- how wide the card is
local CARD_PLACE, CARD_AWAY = UDim2.new(1, -26, 1, -240), UDim2.new(1, 24, 1, -240) -- right over the buttons, and beside whoever stands on the field
local REACH = {
	enemy = "One enemy", blast = "One enemy and its neighbours", allEnemies = "Every enemy",
	self = "Only for themselves", ally = "One ally", allAllies = "The whole team",
}

local DROP = UDim2.fromOffset(0, 200) -- where the buttons go that weren't used: down and out of the picture
local FLARE = 0.26 -- seconds that the button of a move is still there once it is used
local DEEP = Color3.fromRGB(214, 160, 84)
local RUNNING = ColorSequence.new({ -- a light on the edge of the chosen button
	ColorSequenceKeypoint.new(0, DEEP), ColorSequenceKeypoint.new(0.36, GOLD), ColorSequenceKeypoint.new(0.5, WHITE), ColorSequenceKeypoint.new(0.64, GOLD), ColorSequenceKeypoint.new(1, DEEP),
})

local function square(size) return UDim2.fromOffset(size, size) end

-- A ring that opens around a place and is gone
local function ring(parent, place, size, zindex)
	local picture = image(parent, { Image = Images.ring, ImageColor3 = GOLD, AnchorPoint = CENTER, Position = place, Size = square(size), ZIndex = zindex })
	tween(picture, 0.34, { Size = square(size * 2.1), ImageTransparency = 1 }, Enum.EasingStyle.Quad).Completed:Once(function() picture:Destroy() end)
end

-- onPressed(slot) is called for every press.
function MoveButtons.new(parent, onPressed)
	local self = setmetatable({ parent = parent, moves = {}, points = SkillPoints.new(parent) }, MoveButtons)
	self.row = self.points.row
	local phone = UIKit.onPhone()
	self.panel = frame(parent, { Name = "Moves", AnchorPoint = Vector2.new(1, 1), Position = PLACE, Size = UDim2.fromOffset(400, 200), BackgroundTransparency = 1, Visible = false })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 38), SortOrder = Enum.SortOrder.LayoutOrder }, self.panel)
	for i, move in MOVES do
		local size, middle = move.size, UDim2.new(0.5, 0, 0, move.size / 2)
		local column = frame(self.panel, { LayoutOrder = i, Size = UDim2.fromOffset(math.max(size, 98), size + 46), BackgroundTransparency = 1 })
		-- A soft light and a magic circle that turns behind the button of the chosen move
		local glow = image(column, { Image = Images.glow, ImageTransparency = 1, AnchorPoint = CENTER, Position = middle, Size = square(size * 2.3), ZIndex = 0 })
		local circle = image(column, { Image = Images.sigil, ImageTransparency = 1, AnchorPoint = CENTER, Position = middle, Size = square(size * 1.2), ZIndex = 0 })
		Ambience.spin(circle, 16)
		local holder = frame(column, { AnchorPoint = CENTER, Position = middle, Size = square(size), BackgroundTransparency = 1 })
		local button = new("TextButton", { Name = move.slot, AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, Text = "" }, holder)
		UIKit.round(button)
		UIKit.pressable(button, function() onPressed(move.slot) end)
		local inner = frame(button, { AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.new(1, -11, 1, -11), BackgroundTransparency = 1 })
		UIKit.round(inner)
		UIKit.stroke(inner, WHITE, 1, 0.62)
		local shade = image(button, { ImageColor3 = INK, ImageTransparency = 0.45, AnchorPoint = CENTER, Position = UDim2.new(0.5, 1, 0.47, 3), Size = UDim2.fromScale(0.58, 0.58), ZIndex = 2 })
		local icon = image(button, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.47), Size = UDim2.fromScale(0.58, 0.58), ZIndex = 3 })
		BattleInput.hint(button, move.slot, { Position = UDim2.fromScale(0.5, 0.98), ZIndex = 4 })
		if move.cost then -- at the top, where no circle of a neighbour gets to
			local cost = label(button, { Text = move.cost, FontFace = BOLD, TextSize = 14, TextColor3 = INK, TextXAlignment = ALIGN.Center, BackgroundTransparency = 0, BackgroundColor3 = GOLD, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.01), Size = UDim2.fromOffset(32, 21), ZIndex = 4 })
			UIKit.round(cost)
			UIKit.stroke(cost, INK, 2, 0.15)
		end
		-- Long names take two lines. Phones show no key under the button, which leaves room for their bigger text
		local name = label(column, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, size + (phone and 14 or 22)), Size = UDim2.fromOffset(WIDE, 2.6 * NAME), FontFace = BOLD, TextSize = NAME, TextXAlignment = ALIGN.Center, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 2 })
		UIKit.outlined(name, 2.5)
		local ground = image(column, { Image = Images.glow, ImageColor3 = INK, ImageTransparency = 1, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0, size + (phone and 14 or 22) + NAME), Size = UDim2.new(1, 70, 0, 4.4 * NAME), ZIndex = 0 })
		local edge = UIKit.stroke(button, WHITE, 2.5)
		local running = new("UIGradient", { Color = RUNNING, Enabled = false }, edge)
		Ambience.spin(running, 1.7)
		self.moves[move.slot] = {
			button = button, icon = icon, shade = shade, name = name, ground = ground, glow = glow, circle = circle, size = size, scale = new("UIScale", {}, holder), order = i,
			column = column, holder = holder, middle = middle, below = name.Position,
			tint = new("UIGradient", { Rotation = 90 }, button), edge = edge, running = running,
		}
	end
	self:_buildCard(parent)
	return self
end

function MoveButtons:_buildCard(parent)
	local card = frame(parent, { Name = "About", AnchorPoint = Vector2.new(1, 1), Position = CARD_PLACE, Size = UDim2.fromOffset(CARD, 164), BackgroundColor3 = WHITE, Visible = false })
	UIKit.round(card, 14)
	self.cardEdge = UIKit.stroke(card, WHITE, 1.5, 0.2)
	self.cardTint = new("UIGradient", { Rotation = 25, Transparency = NumberSequence.new(0.12, 0.3) }, card)
	self.card = card
	self.cardIcon = image(card, { AnchorPoint = CENTER, Position = UDim2.fromOffset(30, 30), Size = UDim2.fromOffset(34, 34), ZIndex = 2 })
	self.title = label(card, { Position = UDim2.fromOffset(55, 9), Size = UDim2.new(1, -61, 0, 24), FontFace = UIKit.TITLE, TextSize = 19, ZIndex = 2 })
	self.reach = label(card, { Position = UDim2.fromOffset(55, 32), Size = UDim2.new(1, -61, 0, 18), FontFace = BOLD, TextSize = 13, TextColor3 = GOLD, ZIndex = 2 })
	self.about = label(card, { Position = UDim2.fromOffset(14, 56), Size = UDim2.new(1, -28, 0, 74), TextSize = 14, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 2 })
	self.again = label(card, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -8), Size = UDim2.new(1, -28, 0, 20), FontFace = BOLD, TextSize = 14, TextColor3 = GOLD, ZIndex = 2 })
	Ambience.breathe(self.again, 0.8, { TextTransparency = 0.5 })
	self.about:GetPropertyChangedSignal("TextBounds"):Connect(function() self:_fitCard() end)
	for _, slot in { "skill", "special" } do -- the key to press, on devices that have keys
		local corner = frame(card, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -8), Size = UDim2.fromOffset(24, 19), BackgroundTransparency = 1, ZIndex = 3 })
		BattleInput.hint(corner, slot, { Position = MIDDLE })
		self.moves[slot].key = corner
	end
end

-- The card is as tall as its text, which is measured in pixels of the screen.
function MoveButtons:_fitCard()
	local scale = self.card.AbsoluteSize.X / CARD
	self.card.Size = UDim2.fromOffset(CARD, 94 + self.about.TextBounds.Y / scale)
end

-- Shows a hero's moves: def is who they are now, and unit and points are what the server says about them. The buttons jump up from
-- below, one after the other.
function MoveButtons:show(def, unit, points)
	local colors = Colors(def)
	self.def, self.unit, self.colors, self.chosen, self.leaving = def, unit, colors, nil, nil
	self.card.Visible, self.panel.Visible, self.fresh = false, true, true
	for slot, move in self.moves do
		local usable = slot == "basic" or (slot == "skill" and points > 0) or (slot == "special" and not unit.specialUsed)
		move.usable = usable
		move.name.Text = usable and def.abilities[slot].name or slot == "skill" and "No points" or unit.form and `{unit.formTurns} turns left` or "Used"
		local longest = math.ceil(#move.name.Text / 2) + 1 -- half of it on each of two lines
		for word in string.gmatch(move.name.Text, "%S+") do longest = math.max(longest, #word) end
		move.name.TextSize = math.min(NAME, math.floor(WIDE / LETTER / longest))
		move.icon.Image, move.icon.ImageTransparency = MoveIcon(def, slot), usable and 0 or 0.65
		move.shade.Image, move.shade.ImageTransparency = move.icon.Image, usable and 0.45 or 1
		move.tint.Color = ColorSequence.new(colors.color, colors.deep)
		move.button.BackgroundTransparency = usable and 0 or 0.6
		move.edge.Transparency = usable and 0.1 or 0.75
		move.glow.ImageColor3, move.circle.ImageColor3 = colors.color, colors.color:Lerp(WHITE, 0.35)
		local wait = (move.order - 1) * AFTER
		move.scale.Scale, move.name.TextTransparency, move.name.UIStroke.Transparency = 0, 1, 1
		move.holder.Position, move.name.Position = move.middle + UDim2.fromOffset(0, RISE), move.below
		tween(move.holder, UIKit.COME, { Position = move.middle }, Enum.EasingStyle.Back, nil, wait)
		move.ground.ImageTransparency = 1
		tween(move.name, 0.2, { TextTransparency = 0 }, nil, nil, wait + 0.12)
		tween(move.ground, 0.2, { ImageTransparency = 0.35 }, nil, nil, wait + 0.12)
		tween(move.name.UIStroke, 0.2, { Transparency = 0.1 }, nil, nil, wait + 0.12)
	end
	self.points:lift(true)
end

function MoveButtons:hide()
	self.panel.Visible, self.card.Visible = self.leaving ~= nil, false
	for _, move in self.leaving and {} or self.moves do tween(move.scale, 0.01, { Scale = 0 }) end -- else one would see them for a picture before the next ones come
	self.chosen = nil
	self.points:blink(nil)
	self.points:lift(false)
end

-- A move is used: its button flares up and is gone a moment later, and the others drop out of the picture. A skill gets its point.
function MoveButtons:launch(slot)
	local used, leaving = self.moves[slot], {}
	self.leaving = leaving
	for _, move in self.moves do
		tween(move.glow, UIKit.GO, { ImageTransparency = 1 })
		tween(move.ground, UIKit.GO, { ImageTransparency = 1 })
		if move == used then continue end
		tween(move.holder, UIKit.GO, { Position = move.middle + DROP }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween(move.name, UIKit.GO, { Position = move.below + DROP }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	tween(used.scale, 0.1, { Scale = 1.25 }, Enum.EasingStyle.Quad)
	tween(used.scale, FLARE - 0.1, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In, 0.1)
	tween(used.circle, FLARE, { ImageTransparency = 1, Size = square(used.size * 2.6) }, Enum.EasingStyle.Quad)
	ring(used.column, used.middle, used.size, 0)
	if slot == "skill" then self.points:spend(used.button) end
	local function gone()
		if self.leaving ~= leaving then return end
		self.leaving = nil
		self.panel.Visible = false
	end
	task.delay(FLARE, gone)
	CameraRig.atCut(gone) -- nothing of it lies over the first picture of the move
end

-- Marks the button of the chosen move: it is larger and has light behind it, and the others are darker. Skills and specials are
-- explained on the card.
function MoveButtons:choose(slot)
	if self.chosen == slot then return end
	self.chosen = slot
	for other, move in self.moves do
		local chosen, style = other == slot, other == slot and Enum.EasingStyle.Back or nil
		local wait = self.fresh and (move.order - 1) * AFTER or 0
		tween(move.scale, self.fresh and UIKit.COME or 0.25, { Scale = chosen and CHOSEN or OTHERS }, self.fresh and Enum.EasingStyle.Back or style, nil, wait)
		tween(move.circle, 0.3, { ImageTransparency = chosen and 0 or 1, Size = square(move.size * (chosen and RING or 1.2)) }, style, nil, wait)
		tween(move.glow, 0.25, { ImageTransparency = chosen and 0.15 or 1 }, nil, nil, wait)
		tween(move.button, 0.2, { BackgroundColor3 = chosen and WHITE or DIMMED })
		tween(move.icon, 0.2, { ImageColor3 = chosen and WHITE or WHITE:Lerp(DIMMED, 0.6) })
		move.running.Enabled = chosen
		move.edge.Color, move.edge.Thickness = chosen and WHITE or DIMMED, chosen and 3.5 or 2.5
		if move.key then move.key.Visible = chosen end
	end
	self.fresh = false
	self.points:blink(slot == "skill" and "spend" or slot == "basic" and "earn" or nil)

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

-- How far down something small can hang there without lying on the card. All in layout units; screen is the size of the whole.
function MoveButtons:floor(x, screen)
	if not self.card.Visible or x < screen.X + CARD_PLACE.X.Offset - CARD - 40 then return screen.Y end
	return screen.Y + CARD_PLACE.Y.Offset - self.card.Size.Y.Offset - 16
end

-- Shakes the picture on a button whose move can't be used now.
function MoveButtons:refuse(slot)
	local icon = self.moves[slot].icon
	icon.Rotation = 16
	tween(icon, 0.6, { Rotation = 0 }, Enum.EasingStyle.Elastic)
end

-- How many skill points the team has. giver: the picture of the hero who may have earned one, wait: seconds until one can see it
function MoveButtons:setPoints(count, giver, wait) self.points:set(count, giver, wait) end

-- For how many seconds more a new one is on its way to its place.
function MoveButtons:busy() return math.max(0, self.points.busy - os.clock()) end

return MoveButtons
