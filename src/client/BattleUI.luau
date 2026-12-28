-- The battle screen: turn order, hero cards, move buttons, enemy bars and pop-up numbers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Data = ReplicatedStorage.Shared.Data
local Colors = require(Data.Colors)
local Elements = require(Data.Elements)
local Images = require(Data.Images)
local Ambience = require(script.Parent.Ambience)
local BattleInput = require(script.Parent.BattleInput)
local CameraRig = require(script.Parent.CameraRig)
local MoveButtons = require(script.Parent.MoveButtons)
local TargetMark = require(script.Parent.TargetMark)
local UIKit = require(script.Parent.UIKit)
local UltimateIcon = require(script.Parent.UltimateIcon)

local PHONE = Vector2.new(1130, 600) -- the size this is laid out for on phones
local PLATE = Vector2.new(158, 70) -- over an enemy: name, health and icons
local CARDS = 232 -- what is this far above the bottom of the screen or higher isn't hidden by the hero cards

local BattleUI = {}
BattleUI.__index = BattleUI

local new, tween, label, image, frame = UIKit.new, UIKit.tween, UIKit.label, UIKit.image, UIKit.frame
local round, stroke = UIKit.round, UIKit.stroke
local INK, GOLD, WHITE, MUTED = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED
local GREEN, BLUE, RED = UIKit.GREEN, UIKit.BLUE, UIKit.RED
local BOLD, TITLE = UIKit.BOLD, UIKit.TITLE
local CENTER = Vector2.new(0.5, 0.5)
local ALIGN = Enum.TextXAlignment

local function fade(parent, rotation, ...)
	local points = {}
	for _, point in { ... } do table.insert(points, NumberSequenceKeypoint.new(point[1], point[2])) end
	return new("UIGradient", { Rotation = rotation, Transparency = NumberSequence.new(points) }, parent)
end

-- A health bar: a pale trail shows how much was just lost, and shields lie on top. A blinking part tells what the chosen move
-- would change.
local function healthBar(parent, position, size, color)
	local back = frame(parent, { Position = position, Size = size, BackgroundColor3 = INK, BackgroundTransparency = 0.25 })
	round(back)
	local bar = { back = back, color = color }
	for i, info in { { "trail", Color3.fromRGB(255, 236, 200) }, { "fill", color }, { "change", WHITE }, { "shield", BLUE } } do
		bar[info[1]] = frame(back, { Size = UDim2.fromScale(i == 4 and 0 or 1, i == 4 and 0.45 or 1), BackgroundColor3 = info[2], ZIndex = i })
		round(bar[info[1]])
	end
	bar.change.Visible = false
	Ambience.breathe(bar.change, 0.4, { BackgroundTransparency = 0.85 })
	return bar
end

local function setHealthBar(bar, ratio, shieldRatio, wait)
	ratio, wait = math.clamp(ratio, 0, 1), wait or 0
	tween(bar.fill, 0.2, { Size = UDim2.fromScale(ratio, 1) }, nil, nil, wait)
	tween(bar.trail, 0.5, { Size = UDim2.fromScale(ratio, 1) }, nil, nil, wait + 0.3)
	if shieldRatio then tween(bar.shield, 0.25, { Size = UDim2.fromScale(math.clamp(shieldRatio, 0, 1), 0.45) }, nil, nil, wait) end
end

-- Lets the part blink that a unit would lose or gain. seen: what the forecast says about them, if they are reached at all.
local function foresee(bar, unit, seen)
	local loss, gain = seen and seen.damage or 0, seen and seen.heal or 0
	local from, to = math.max(unit.hp - loss, 0), math.min(unit.hp + gain, unit.maxHp)
	bar.change.Visible = from < unit.hp or to > unit.hp
	if loss > 0 then to = unit.hp else from = unit.hp end
	bar.change.Position, bar.change.Size = UDim2.fromScale(from / unit.maxHp, 0), UDim2.fromScale((to - from) / unit.maxHp, 1)
	bar.change.BackgroundColor3 = loss > 0 and WHITE or Color3.fromRGB(205, 255, 220)
end

local EFFECT_ICONS = { attack = Images.Sword, damage = Images.power, defense = Images.Shield, speed = Images.speed, form = Images.Scales, guarded = Images.Shield }

-- A row of small icons for effects that last some turns, each with the turns it has left. Gold ones help; the ones that
-- hurt are red and turned around. New ones jump in. Returns a function that shows a new list of effects.
local function effectRow(parent, position, size)
	local row = frame(parent, { Position = position, BackgroundTransparency = 1, LayoutOrder = 1 })
	local before = {} -- the turns that each effect had left
	return function(statuses)
		row:ClearAllChildren()
		local had
		had, before = before, {}
		row.Size = UDim2.fromOffset(#statuses * (size + 1), size)
		row.Visible = #statuses > 0
		for i, status in statuses do
			-- The icon shows what the effect changes most
			local main, change = status.form and "form" or status.guarded and "guarded" or "damage", 0
			for stat, amount in status.stats or {} do
				if math.abs(amount) > math.abs(change) then main, change = stat, amount end
			end
			local box = frame(row, { Position = UDim2.fromOffset((i - 1) * (size + 1), 0), Size = UDim2.fromOffset(size, size), BackgroundColor3 = INK, BackgroundTransparency = 0.25 })
			round(box, 6)
			local hurts = change < 0
			image(box, { Image = EFFECT_ICONS[main], ImageColor3 = hurts and RED or GOLD, Rotation = hurts and 180 or 0, Position = UDim2.fromOffset(2, 1), Size = UDim2.new(1, -7, 1, -7) })
			UIKit.outlined(label(box, { Text = tostring(status.turns), FontFace = BOLD, TextSize = math.floor(size * 0.52), TextXAlignment = ALIGN.Right, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -1, 1, 1), Size = UDim2.fromOffset(20, size * 0.62), ZIndex = 2 }))
			local id = status.id or status.name
			if status.turns > (had[id] or 0) then
				stroke(box, hurts and RED or GOLD, 1.5, 0.2)
				tween(new("UIScale", { Scale = 1.7 }, box), 0.4, { Scale = 1 })
			end
			before[id] = status.turns
		end
	end
end

-- How much Grief a hero carries, on their card. Returns a function that shows a new amount.
local function griefPill(parent, max)
	local phone = UIKit.onPhone()
	local pill = frame(parent, { Name = "Grief", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(139, 101), Size = phone and UDim2.fromOffset(66, 22) or UDim2.fromOffset(57, 20), BackgroundColor3 = INK, BackgroundTransparency = 0.2, ZIndex = 4 })
	round(pill)
	local edge = stroke(pill, MUTED, 1.5, 0.3)
	local icon = image(pill, { Image = Images.Tear, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, -1), Size = UDim2.fromOffset(15, 15) })
	local text = label(pill, { FontFace = BOLD, TextSize = phone and 14 or 12, TextXAlignment = ALIGN.Center, Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -21, 1, 0) })
	local size = new("UIScale", {}, pill)
	local shown
	return function(grief)
		if grief == shown then return end
		local full = grief >= max
		text.Text = `{grief}/{max}`
		pill.BackgroundColor3 = full and WHITE or INK
		text.TextColor3 = full and INK or WHITE
		icon.ImageColor3 = full and INK or GOLD
		edge.Color = full and GOLD or MUTED
		if shown and grief > shown then
			size.Scale = 1.3
			tween(size, 0.35, { Scale = 1 })
		end
		shown = grief
	end
end

-- defs: unit id -> their entry in Characters or Enemies. The caller changes it when a hero takes another form, and then
-- calls dress. callbacks: act(slot), ultimate(unitId), tapCard(unitId), target(unitId) for enemies and for allies who can be
-- chosen, auto(), settings()
function BattleUI.new(defs, state, scene, callbacks)
	local self = setmetatable({ defs = defs, scene = scene, callbacks = callbacks, cards = {}, enemyBars = {}, chips = {}, floating = {}, numbers = {}, bars = {}, marks = {}, taps = {} }, BattleUI)
	self.root, self.gui, self.scale = UIKit.screen("BattleUI", 10, PHONE)
	self.hud = frame(self.root, { Name = "Hud", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 })
	self.unfollow = CameraRig.watch(function() self:_updateFloating() end)

	-- A darker edge behind the controls, so they stay readable over a bright arena. It is wider than the screen, because
	-- phones keep the area next to their camera out of it.
	self.shade = frame(self.hud, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 40), Size = UDim2.new(1, 400, 0, 270), BackgroundColor3 = INK, ZIndex = 0 })
	fade(self.shade, 90, { 0, 1 }, { 1, 0.25 })
	self.slides, self.away = {}, false

	self:_buildOrder()
	self:_buildCards(state)
	self.moves = MoveButtons.new(self.hud, callbacks.act)
	self:_slide(self.moves.row, UDim2.fromOffset(300, 0))
	self:_buildEnemyBars(state)
	for id in self.cards do self:_buildTap(id) end

	local size = UIKit.onPhone() and 60 or 44
	self.auto = UIKit.textButton(self.hud, { Name = "Auto", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -40 - size, 0, 22), Size = UDim2.fromOffset(size + 52, size - 4), Text = "AUTO", TextSize = 16 }, callbacks.auto)
	self.autoEdge = stroke(self.auto, GOLD, 1.5)
	BattleInput.hint(self.auto, "auto", { Position = UDim2.fromScale(0.5, 1) })
	self:setAuto(false)
	local gear = new("TextButton", { Name = "Settings", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -26, 0, 20), Size = UDim2.fromOffset(size, size), BackgroundColor3 = INK, BackgroundTransparency = 0.25, Text = "" }, self.hud)
	BattleInput.hint(gear, "settings", { Position = UDim2.fromScale(0.5, 0.98) })
	round(gear)
	stroke(gear, GOLD, 1.5, 0.35)
	image(gear, { Image = Images.gear, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.58, 0.58) })
	UIKit.pressable(gear, callbacks.settings)
	for _, button in { self.auto, gear } do self:_slide(button, UDim2.fromOffset(0, -110)) end

	self.hint = label(self.hud, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -232), Size = UDim2.fromOffset(620, 26), Text = "", TextXAlignment = ALIGN.Center, FontFace = BOLD, TextSize = 18, TextColor3 = GOLD })
	new("UIStroke", { Color = INK, Thickness = 2, Transparency = 0.3 }, self.hint)
	self:update(state)
	return self
end

---- Making room
-- While a hero acts, everything slides off the screen but the bars over those who are hit (struck[id] is true for them).

-- out: how far something has to go to be off the screen.
function BattleUI:_slide(thing, out)
	self.slides[thing] = { home = thing.Position, away = thing.Position + out }
end

function BattleUI:setAway(on, struck)
	self.struck = on and struck or nil
	if self.away == on then return end
	self.away = on
	for thing, place in self.slides do
		tween(thing, on and 0.15 or 0.3, { Position = on and place.away or place.home }, on and Enum.EasingStyle.Quad or nil, on and Enum.EasingDirection.In or nil)
	end
	tween(self.shade, 0.2, { BackgroundTransparency = on and 1 or 0 })
end

---- Turn order

function BattleUI:_buildOrder()
	local list = frame(self.hud, { Position = UDim2.fromOffset(26, math.max(60, UIKit.topbar(self.root) + 4)), Size = UDim2.fromOffset(150, 380), BackgroundTransparency = 1 })
	self:_slide(list, UDim2.fromOffset(-240, 0))
	new("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	for i = 1, UIKit.onPhone() and 5 or 7 do
		local first = i == 1
		local chip = frame(list, { LayoutOrder = i, Size = first and UDim2.fromOffset(138, 58) or UDim2.fromOffset(98, 42), BackgroundColor3 = WHITE, ClipsDescendants = true })
		round(chip, 8)
		local tint = new("UIGradient", {}, chip)
		local stripe = frame(chip, { Size = UDim2.new(0, 5, 1, 0), ZIndex = 3 })
		local size = first and 84 or 62
		local portrait = image(chip, { AnchorPoint = Vector2.new(0.5, 0.4), Position = UDim2.new(1, first and -42 or -34, 0.5, 0), Size = UDim2.fromOffset(size, size), ZIndex = 2 })
		local name = label(chip, { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -18, 1, 0), FontFace = BOLD, TextSize = first and 15 or 12, ZIndex = 4 })
		new("UIStroke", { Color = INK, Thickness = 1.5, Transparency = 0.35 }, name)
		if first then stroke(chip, GOLD, 2) end
		self.chips[i] = { frame = chip, tint = tint, stripe = stripe, portrait = portrait, name = name }
	end
end

function BattleUI:_updateOrder(state)
	for i, chip in self.chips do
		local id = state.order[i]
		chip.frame.Visible = id ~= nil
		if id then
			local def = self.defs[id]
			local isAlly = string.sub(id, 1, 4) == "ally"
			local colors = Colors(def)
			chip.name.Text = string.match(def.name, "%S+$") -- "Drift Shade" is shown as "Shade"
			UIKit.face(chip.portrait, def)
			chip.stripe.BackgroundColor3 = isAlly and colors.color or RED
			chip.tint.Color = ColorSequence.new(INK, isAlly and colors.deep or Color3.fromRGB(120, 30, 55))
		end
	end
end

---- Hero cards

function BattleUI:_buildCards(state)
	local row = frame(self.hud, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 26, 1, -18), Size = UDim2.fromOffset(720, 184), BackgroundTransparency = 1 })
	self:_slide(row, UDim2.fromOffset(0, 240))
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	for _, unit in state.units do
		if unit.side == "ally" then
			self.cards[unit.id] = self:_buildCard(row, unit)
			self:dress(unit.id)
		end
	end
end

function BattleUI:_buildCard(row, unit)
	local slot = frame(row, { Name = self.defs[unit.id].name, LayoutOrder = unit.index, Size = UDim2.fromOffset(164, 184), BackgroundTransparency = 1 })
	local card = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, slot)
	card.Activated:Connect(function() self.callbacks.tapCard(unit.id) end)

	local panel = frame(card, { Position = UDim2.fromOffset(0, 46), Size = UDim2.fromOffset(142, 98), BackgroundColor3 = WHITE })
	round(panel, 12)
	local tint = new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.35, 0.1) }, panel)
	local edge = stroke(panel, WHITE, 1.5, 0.3)
	local portrait = image(card, { Position = UDim2.fromOffset(-2, 0), Size = UDim2.fromOffset(146, 146), ZIndex = 2 })
	fade(portrait, 90, { 0, 0 }, { 0.8, 0 }, { 0.98, 1 }, { 1, 1 })

	local name = label(card, { Position = UDim2.fromOffset(8, 104), Size = UDim2.fromOffset(130, 18), FontFace = BOLD, TextSize = 16, ZIndex = 3 })
	local hpText = label(card, { Position = UDim2.fromOffset(8, 122), Size = UDim2.fromOffset(134, 16), FontFace = BOLD, TextSize = 13, ZIndex = 3 })
	for _, text in { name, hpText } do new("UIStroke", { Color = INK, Thickness = 2, Transparency = 0.25 }, text) end
	local hp = healthBar(card, UDim2.fromOffset(2, 148), UDim2.fromOffset(138, 10), GREEN)
	local showEffects = effectRow(card, UDim2.fromOffset(2, 161), UIKit.onPhone() and 34 or 30)

	local ultimate = UltimateIcon.new(card, UDim2.fromOffset(136, 52), "ultimate" .. unit.index, function() self.callbacks.ultimate(unit.id) end)
	return {
		card = card, tint = tint, edge = edge, portrait = portrait, name = name, hp = hp, hpText = hpText,
		showEffects = showEffects, ultimate = ultimate, showGrief = unit.maxGrief and griefPill(card, unit.maxGrief),
	}
end

-- Gives a hero's card the name, picture and colours of who they are now.
function BattleUI:dress(unitId)
	local def, card = self.defs[unitId], self.cards[unitId]
	local colors = Colors(def)
	if card.edge.Color ~= WHITE or not card.color then card.edge.Color = colors.color end -- white marks whose turn it is
	card.color = colors.color
	card.tint.Color = ColorSequence.new(colors.color, colors.deep)
	UIKit.face(card.portrait, def)
	card.name.Text = def.name
	card.name.TextSize = card.showGrief and #def.name > 7 and 14 or 16 -- a long name makes room for the counter beside it
	card.ultimate:setLook(def)
end

---- Things that follow the 3D world

-- With riseTime the frame drifts upwards, then disappears. size is the room on the screen that it doesn't share with others.
-- aside is how many studs it stands to the right of its position, as the camera sees it.
function BattleUI:_float(position, properties, riseTime, size, aside)
	properties.AnchorPoint = properties.AnchorPoint or Vector2.new(0.5, 1)
	properties.BackgroundTransparency = 1
	local holder = frame(self.root, properties)
	local info = { holder = holder, position = position, riseTime = riseTime, born = os.clock(), size = size, aside = aside or 0 }
	self.floating[holder] = info
	if size then table.insert(self.numbers, info) end
	return holder
end

-- The first height from y upwards where a number or bar covers none of the placed ones.
local function clear(info, y, placed)
	local i = 1
	while i <= #placed do
		local other = placed[i]
		local room = (info.size + other.size) / 2
		if math.abs(info.spot.X - other.at.X) < room.X and math.abs(y - other.at.Y) < room.Y - 0.5 then
			y, i = other.at.Y - room.Y, 1 -- right above it, where another one may be in the way
		else
			i += 1
		end
	end
	return y
end

-- Numbers or bars that would cover each other move up at once until they stand apart. When there is room again they sink
-- back slowly, but never through another one. The first ones in the list keep their place.
local function spread(list, cut)
	local placed = {}
	for _, info in list do
		if not info.holder.Visible then continue end
		local y = clear(info, info.spot.Y, placed)
		if info.lift and not cut then
			local last = info.spot.Y - info.lift
			local sinking = last + (y - last) * 0.3
			if sinking < y and clear(info, sinking, placed) == sinking then y = sinking end
		end
		info.lift, info.at = info.spot.Y - y, Vector2.new(info.spot.X, y)
		info.holder.Position = UDim2.fromOffset(info.at.X, y)
		table.insert(placed, info)
	end
end

function BattleUI:_updateFloating()
	local camera, scale = workspace.CurrentCamera, self.scale()
	local cut = self.cuts ~= CameraRig.cuts
	self.cuts = CameraRig.cuts
	for holder, info in self.floating do
		local position = info.position
		if info.riseTime then
			local age = (os.clock() - info.born) / info.riseTime
			if age >= 1 or cut and age > 0.25 then -- in the next shot they would lie on somebody's face
				self.floating[holder] = nil
				if info.size then table.remove(self.numbers, table.find(self.numbers, info)) end
				holder:Destroy()
				continue
			end
			position += Vector3.new(0, 1.3 * (1 - (1 - age) ^ 3), 0) + camera.CFrame.RightVector * info.aside
		end
		local point = camera:WorldToViewportPoint(position)
		holder.Visible = point.Z > 0 and not info.hidden and not (self.cinematic and not info.riseTime) and not (info.room and self.struck and not self.struck[info.unit])
		local spot = Vector2.new(point.X, point.Y) / scale
		if info.riseTime and info.size then -- numbers stay on the screen as long as their unit is near it
			local edge = camera.ViewportSize / scale
			local half = info.size / 2 + edge * 0.075
			local inside = Vector2.new(math.clamp(spot.X, half.X, edge.X - half.X), math.clamp(spot.Y, half.Y, edge.Y - half.Y))
			if (inside - spot).Magnitude < 200 then spot = inside end
		end
		info.spot = spot
		holder.Position = UDim2.fromOffset(spot.X, spot.Y)
		local stud = camera.ViewportSize.Y / (2 * math.max(1, point.Z) * math.tan(math.rad(camera.FieldOfView / 2))) / scale
		if info.studs then -- sized to cover something in the world
			holder.Size = UDim2.fromOffset(info.studs.X * stud, info.studs.Y * stud)
			if info.mark then info.mark:hang(camera.ViewportSize.Y / scale - CARDS - spot.Y) end
		elseif info.room then -- narrower when the camera is far away, so that neighbours don't touch
			info.size = Vector2.new(math.clamp(info.room * stud, info.least, info.most), info.size.Y)
			holder.Size = UDim2.fromOffset(info.size.X, info.size.Y)
			-- In a close shot it hangs next to whoever is hit, if there is no room left above their head
			local missing = info.size.Y + 10 - spot.Y
			if self.struck and missing > 0 and missing < 320 then
				local wide = camera.ViewportSize.X / scale
				local reach = (info.size.X / 2 + 2.6 * stud) * math.min(1, missing / 50) * (spot.X < wide / 2 and -1 or 1)
				info.spot = Vector2.new(math.clamp(spot.X + reach, info.size.X / 2 + 10, wide - info.size.X / 2 - 10), spot.Y + missing)
				holder.Position = UDim2.fromOffset(info.spot.X, info.spot.Y)
			end
		end
	end
	for _, info in self.numbers do -- none of them lies on a bar that hangs beside somebody
		for _, bar in self.struck and self.bars or {} do
			if not bar.holder.Visible or math.abs(info.spot.X - bar.spot.X) > (info.size.X + bar.size.X) / 2 then continue end
			local lowest = bar.spot.Y + info.size.Y / 2 + 6
			if info.spot.Y > bar.spot.Y - bar.size.Y - info.size.Y / 2 and info.spot.Y < lowest then info.spot = Vector2.new(info.spot.X, lowest) end
		end
	end
	spread(self.numbers, cut)
	table.sort(self.bars, function(a, b) return a.spot.Y > b.spot.Y end) -- tall enemies make room for small ones
	spread(self.bars, cut)
end

function BattleUI:_buildEnemyBars(state)
	for _, unit in state.units do
		if unit.side ~= "enemy" then continue end
		local def = self.defs[unit.id]
		-- What it is weak to and what is wrong with it, over a dark plate with its name and its health
		local board = self:_float(self.scene:headPosition(unit.id), { Name = "Bar_" .. unit.id, Size = UDim2.fromOffset(PLATE.X, PLATE.Y) })
		local place = self.floating[board]
		place.unit, place.room, place.size, place.most = unit.id, 7.2, PLATE, PLATE.X -- enemies stand 8 studs apart
		table.insert(self.bars, place)
		local icons = frame(board, { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1 })
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, icons)
		for _, element in def.weaknesses do
			local disc = frame(icons, { Size = UDim2.fromOffset(28, 28), BackgroundColor3 = INK, BackgroundTransparency = 0.1 })
			round(disc)
			stroke(disc, Elements[element].color, 1.5, 0.35)
			image(disc, { Image = Images[element], ImageColor3 = Elements[element].color, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(21, 21) })
		end
		local plate = frame(board, { Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = Color3.fromRGB(38, 22, 74), BackgroundTransparency = 0.22 })
		round(plate, 9)
		local name = label(plate, { Position = UDim2.fromOffset(0, 2), Size = UDim2.new(1, 0, 0, 20), Text = def.name, TextSize = 16, FontFace = BOLD, TextXAlignment = ALIGN.Center })
		local hp = healthBar(plate, UDim2.fromOffset(6, 23), UDim2.new(1, -12, 0, 10), RED)
		stroke(hp.back, INK, 1.5, 0.1)
		place.least = 116 -- as wide as the longest name

		-- Tapping an enemy targets it. So does tapping its bar: bodies are small on phones, and bars never cover each other
		self:_tappable(board, unit.id)
		self:_buildTap(unit.id)
		self.enemyBars[unit.id] = { board = board, hp = hp, name = name, showEffects = effectRow(icons, UDim2.new(), 28), edge = stroke(plate, GOLD, 2, 1) }
	end
end

function BattleUI:_tappable(area, unitId)
	local tap = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, area)
	tap.Activated:Connect(function() self.callbacks.target(unitId) end)
end

-- The space on the screen where a unit can be tapped. Those of allies are only there while a move needs one of them.
function BattleUI:_buildTap(unitId)
	local unit = self.scene.units[unitId]
	local area = self:_float(unit.ground + Vector3.new(0, 3.5, 0), { Name = "Tap_" .. unitId, AnchorPoint = CENTER, ZIndex = 0 })
	local info = self.floating[area]
	info.studs, info.hidden = unit.side == "enemy" and Vector2.new(5.5, 7) or Vector2.new(4, 7), unit.side == "ally"
	self:_tappable(area, unitId)
	self.taps[unitId] = area
end

---- Updating

function BattleUI:setHealth(unitId, hp, maxHp, shield)
	local card = self.cards[unitId]
	if card then
		setHealthBar(card.hp, hp / maxHp, shield and shield / maxHp, self.away and 0.45 or 0) -- the cards come back first
		card.hp.fill.BackgroundColor3 = hp / maxHp < 0.3 and RED or GREEN
		card.hpText.Text = hp > 0 and `{hp} / {maxHp}` .. ((shield or 0) > 0 and `  +{shield}` or "") or "Fallen"
		card.portrait.ImageColor3 = hp > 0 and WHITE or Color3.fromRGB(80, 80, 110)
		return
	end
	local enemy = self.enemyBars[unitId]
	setHealthBar(enemy.hp, hp / maxHp)
	if hp <= 0 then
		self.floating[enemy.board].hidden = true
		self.floating[self.taps[unitId]].hidden = true
	end
end

function BattleUI:setEnergy(unitId, ratio, alive)
	local card = self.cards[unitId]
	if card then card.ultimate:set(ratio, alive) end
end

function BattleUI:setGrief(unitId, grief)
	local card = self.cards[unitId]
	if card and card.showGrief then card.showGrief(grief) end
end

function BattleUI:update(state)
	self.state = state
	self:_updateOrder(state)
	self.moves:setPoints(state.skillPoints)
	for _, unit in state.units do
		self:setHealth(unit.id, unit.hp, unit.maxHp, unit.shield)
		local card = self.cards[unit.id]
		local view = card or self.enemyBars[unit.id]
		view.showEffects(unit.statuses)
		if card then
			self:setEnergy(unit.id, unit.energy / unit.maxEnergy, unit.hp > 0)
			self:setGrief(unit.id, unit.grief)
			local active = state.active == unit.id
			card.edge.Color = active and WHITE or card.color
			card.edge.Transparency, card.edge.Thickness = active and 0 or 0.3, active and 3 or 1.5
			tween(card.card, 0.25, { Position = UDim2.fromOffset(0, active and -14 or 0) })
		end
	end
end

-- Shows the acting hero's moves, or hides them when unitId is nil.
function BattleUI:setTurn(unitId)
	self:setHint("")
	self:setAim(nil)
	self.moves:hide()
	for _, unit in self.state.units do
		if unit.id == unitId then self.moves:show(self.defs[unitId], unit, self.state.skillPoints) end
	end
end

-- Shows which move is chosen.
function BattleUI:chooseMove(slot)
	self:setHint("")
	self.moves:choose(slot)
end

-- Says why a move can't be used.
function BattleUI:refuse(slot, why)
	self.moves:refuse(slot)
	self:setHint(why)
end

-- Shows what the chosen move would do: marks on everyone it reaches, and the change on their health bars. aim is who it is
-- aimed at, and view what the forecast says about everyone. With choosing, allies can be tapped. Nothing is shown without a
-- view. An enemy who is aimed at also has a gold edge on their bar, since a hero can hide the ring on the ground.
function BattleUI:setAim(aim, view, choosing)
	for _, unit in self.state.units do
		local id = unit.id
		local seen, enemy, tap = view and view[id], self.enemyBars[id], self.floating[self.taps[id]]
		foresee((enemy or self.cards[id]).hp, unit, seen)
		self:_mark(id, seen, id == aim)
		if enemy then
			enemy.edge.Transparency = id == aim and 0 or 1
			enemy.name.TextColor3 = id == aim and GOLD or WHITE
		else
			tap.hidden, tap.position = not (choosing and unit.hp > 0), self.scene:chest(self.scene.units[id])
		end
	end
end

-- Puts a mark on a unit, or takes it away if the chosen move doesn't reach them.
function BattleUI:_mark(unitId, seen, main)
	local info = self.marks[unitId]
	if not seen then
		if info then
			info.hidden = true
			info.mark:hide()
		end
		return
	end
	if not info then
		info = self.floating[self:_float(Vector3.zero, { Name = "Mark_" .. unitId, AnchorPoint = CENTER })]
		info.studs, info.mark = Vector2.new(5, 5), TargetMark.new(info.holder)
		self.marks[unitId] = info
	end
	info.hidden, info.position = false, self.scene:chest(self.scene.units[unitId])
	info.mark:show(seen, main, self.enemyBars[unitId] ~= nil)
end

function BattleUI:setHint(text) self.hint.Text = text end

function BattleUI:setAuto(on)
	self.auto.TextColor3 = on and INK or MUTED
	self.auto.BackgroundColor3 = on and GOLD or INK
	self.auto.BackgroundTransparency = on and 0 or 0.3
	self.autoEdge.Color = on and GOLD or MUTED
end

-- Hides everything but the numbers while an ultimate plays. Afterwards the rest slides in again.
function BattleUI:setCinematic(on)
	self.cinematic = on
	self.hud.Visible = not on
	self:setAway(on)
end

-- A number or a word that jumps up beside a unit's head, never over their face, and shrinks away again. kind is "big" for the
-- heavy ones, "word" for texts and "all" for a text that is about a whole side: then target is a place over their middle.
-- tag: a small word above it.
function BattleUI:popup(target, text, color, kind, tag)
	local unit = kind ~= "all" and self.scene.units[target]
	local position, aside = target, 0
	if unit then
		unit.aside = -(unit.aside or -1) -- one to the right, the next to the left
		position, aside = self.scene:headPosition(target) - Vector3.new(0, 1.4, 0), unit.aside * (unit.side == "ally" and 1.9 or 2.8)
	end
	local size, letters = kind == "big" and 46 or kind == "word" and 21 or kind == "all" and 27 or 34, utf8.len(text)
	local width, tilt = letters * size * 0.6 + 8, kind ~= "all" and math.random(-6, 6) * math.min(1, 4 / letters) or 0 -- texts stay almost level
	local room = Vector2.new(width, size + (tag and 16 or 0) + width * math.abs(math.sin(math.rad(tilt))) * 0.5)
	local last = kind == "all" and 1.05 or kind and 0.95 or 0.8
	local board = self:_float(position, { AnchorPoint = CENTER, Size = UDim2.fromOffset(300, 60), ZIndex = 5 }, last, room, aside)
	local body = new("UIScale", { Scale = 1.9 }, board)
	local number = label(board, { Size = UDim2.fromScale(1, 1), Text = text, FontFace = TITLE, TextSize = size, TextColor3 = color, TextXAlignment = ALIGN.Center, Rotation = tilt })
	new("UIStroke", { Color = INK, Thickness = kind == "word" and 2.5 or 3 }, number)
	if tag then
		local above = label(board, { AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0.5, -size * 0.62), Size = UDim2.fromOffset(120, 20), Text = tag, FontFace = BOLD, TextSize = 16, TextColor3 = color, TextXAlignment = ALIGN.Center, Rotation = tilt })
		new("UIStroke", { Color = INK, Thickness = 2.5 }, above)
	end
	tween(body, 0.16, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(last - 0.17, tween, body, 0.16, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
end

-- The name of an enemy's move, sliding in near the top.
function BattleUI:announce(text, color)
	local banner = image(self.root, { Image = Images.band, ImageColor3 = INK, ImageTransparency = 0.2, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.fromScale(0.6, 0.13), Size = UDim2.fromOffset(420, 50), ZIndex = 4 })
	local title = label(banner, { Size = UDim2.fromScale(1, 1), Text = text, TextXAlignment = ALIGN.Center, FontFace = TITLE, TextSize = 22, TextColor3 = color })
	tween(banner, 0.3, { Position = UDim2.fromScale(0.5, 0.13) })
	tween(title, 0.2, { TextTransparency = 1 }, nil, nil, 0.85)
	tween(banner, 0.2, { ImageTransparency = 1 }, nil, nil, 0.85).Completed:Once(function() banner:Destroy() end)
end

-- The name of the place a battle is in, big for a moment at its start.
function BattleUI:showPlace(name)
	self.place = name
	local holder = new("CanvasGroup", { Name = "Place", BackgroundTransparency = 1, AnchorPoint = CENTER, Position = UDim2.fromScale(0.54, 0.74), Size = UDim2.fromOffset(1100, 150), GroupTransparency = 1, ZIndex = 4 }, self.root)
	UIKit.logo(holder, { text = name, size = 66, side = Color3.fromRGB(92, 58, 168), colors = ColorSequence.new(WHITE, GOLD) }, { Position = UDim2.new(0.5, 0, 0.5, -14) })
	UIKit.ornament(holder, UDim2.new(0.5, 0, 0.5, 44), nil, 260)
	tween(holder, 0.35, { Position = UDim2.fromScale(0.5, 0.74), GroupTransparency = 0 })
	task.delay(0.8, function()
		tween(holder, 0.2, { GroupTransparency = 1 }).Completed:Wait()
		holder:Destroy()
	end)
end

-- Lets a number count up to an amount.
local function countUp(text, amount, wait)
	local began = os.clock() + wait
	repeat
		local share = math.clamp((os.clock() - began) / 0.7, 0, 1)
		text.Text = `+{UIKit.commas(amount * (1 - (1 - share) ^ 3))}`
		RunService.PreRender:Wait()
	until share >= 1 or not text.Parent
end

-- One of the things that a win pays: its picture in its own light, and how many.
local function prizeCard(parent, name, color, amount, i)
	local card = frame(parent, { Name = name, LayoutOrder = i, Size = UDim2.fromOffset(128, 150), BackgroundColor3 = WHITE })
	round(card, 16)
	stroke(card, color, 1.5, 0.25)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(INK, color:Lerp(INK, 0.55)), Transparency = NumberSequence.new(0.08) }, card)
	image(card, { Image = Images.glow, ImageColor3 = color, ImageTransparency = 0.3, AnchorPoint = CENTER, Position = UDim2.fromOffset(64, 58), Size = UDim2.fromOffset(136, 136) })
	image(card, { Image = Images[name], ImageColor3 = color, AnchorPoint = CENTER, Position = UDim2.fromOffset(64, 58), Size = UDim2.fromOffset(66, 66), ZIndex = 2 })
	local text = label(card, { FontFace = BOLD, TextSize = 26, TextXAlignment = ALIGN.Center, Position = UDim2.new(0, 0, 1, -52), Size = UDim2.new(1, 0, 0, 28), ZIndex = 2 })
	label(card, { Text = name, TextColor3 = MUTED, TextSize = 14, TextXAlignment = ALIGN.Center, Position = UDim2.new(0, 0, 1, -26), Size = UDim2.new(1, 0, 0, 18), ZIndex = 2 })
	task.spawn(countUp, text, amount, 0.35 + i * 0.16)
	tween(new("UIScale", { Scale = 0 }, card), 0.4, { Scale = 1 }, Enum.EasingStyle.Back, nil, 0.2 + i * 0.14)
end

-- How the battle ended. After a win the team stands on the left side of the picture, and this is on the right one.
function BattleUI:showResult(won, rewards, onClose)
	self:setCinematic(true)
	local shade = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 20 }, self.root)
	local across = won and 0.77 or 0.5
	-- Darkness wider than the screen, that leaves whoever is to be seen clear
	local dark = frame(shade, { Position = UDim2.fromOffset(-200, -60), Size = UDim2.new(1, 400, 1, 120), BackgroundColor3 = INK, BackgroundTransparency = 1, ZIndex = 0 })
	tween(dark, 0.5, { BackgroundTransparency = 0 })
	if won then
		fade(dark, 0, { 0, 1 }, { 0.5, 1 }, { 0.68, 0.45 }, { 1, 0.2 })
	else
		fade(dark, 90, { 0, 0.15 }, { 0.34, 0.6 }, { 0.62, 0.6 }, { 0.82, 0.35 }, { 1, 0.1 })
	end

	local place = UDim2.fromScale(across, won and 0.23 or 0.15)
	image(shade, { Image = Images.glow, ImageColor3 = won and GOLD or RED, ImageTransparency = won and 0.5 or 0.7, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = place, Size = won and UDim2.fromOffset(700, 330) or UDim2.fromOffset(1300, 420) })
	if won then
		local wheel = image(shade, { Image = Images.sigil, ImageColor3 = GOLD, ImageTransparency = 1, AnchorPoint = CENTER, Position = place, Size = UDim2.fromOffset(260, 260) })
		tween(wheel, 0.9, { ImageTransparency = 0.6, Size = UDim2.fromOffset(420, 420) })
		Ambience.spin(wheel, 120)
	end
	local point = ColorSequenceKeypoint.new
	local title = UIKit.logo(shade, {
		text = won and "VICTORY" or "DEFEATED", size = won and 82 or 96, side = won and Color3.fromRGB(176, 92, 40) or Color3.fromRGB(88, 34, 92),
		colors = won and ColorSequence.new({ point(0, WHITE), point(0.4, Color3.fromRGB(255, 240, 190)), point(1, Color3.fromRGB(255, 176, 70)) })
			or ColorSequence.new({ point(0, WHITE), point(0.4, Color3.fromRGB(255, 205, 214)), point(1, RED) }),
	}, { Position = place, ZIndex = 2 })
	tween(new("UIScale", { Scale = 1.7 }, title), 0.45, { Scale = 1 })
	UIKit.ornament(shade, place + UDim2.fromOffset(0, won and 58 or 66), nil, won and 150 or 230)

	if won then
		label(shade, { Text = self.place or "", FontFace = BOLD, TextSize = 21, TextXAlignment = ALIGN.Center, AnchorPoint = CENTER, Position = place + UDim2.fromOffset(0, 88), Size = UDim2.fromOffset(420, 28) })
		local prizes = frame(shade, { AnchorPoint = CENTER, Position = UDim2.fromScale(across, 0.57), Size = UDim2.fromOffset(460, 160), BackgroundTransparency = 1 })
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 20), SortOrder = Enum.SortOrder.LayoutOrder }, prizes)
		for i, currency in { { "Coins", GOLD }, { "Gems", BLUE } } do
			if rewards[currency[1]] then prizeCard(prizes, currency[1], currency[2], rewards[currency[1]], i) end
		end
	else
		label(shade, { Text = "Nothing lost. Try again whenever you like.", FontFace = BOLD, TextSize = 22, TextXAlignment = ALIGN.Center, AnchorPoint = CENTER, Position = UDim2.fromScale(across, 0.76), Size = UDim2.fromOffset(600, 40) })
	end
	local keys
	local function close()
		if not keys then return end
		keys:Destroy()
		keys = nil
		onClose()
	end
	keys = UIKit.keys({ Continue = { Enum.KeyCode.Space, Enum.KeyCode.Return, Enum.KeyCode.ButtonA } }, 3500, close)
	UIKit.textButton(shade, { Name = "Continue", Text = "Continue", TextSize = 20, AnchorPoint = CENTER, Position = UDim2.fromScale(across, won and 0.85 or 0.89), Size = UIKit.onPhone() and UDim2.fromOffset(280, 72) or UDim2.fromOffset(230, 54) }, close)
end

function BattleUI:destroy()
	self.unfollow()
	self.gui:Destroy()
end

return BattleUI
