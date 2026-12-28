-- The battle screen: turn order, hero cards, move buttons, enemy bars and pop-up numbers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Data = ReplicatedStorage.Shared.Data
local Colors = require(Data.Colors)
local Elements = require(Data.Elements)
local Images = require(Data.Images)
local Ambience = require(script.Parent.Ambience)
local BattleInput = require(script.Parent.BattleInput)
local UIKit = require(script.Parent.UIKit)
local UltimateIcon = require(script.Parent.UltimateIcon)

local PHONE = Vector2.new(1130, 600) -- the size this is laid out for on phones

local BattleUI = {}
BattleUI.__index = BattleUI

local new, tween, label, image, frame = UIKit.new, UIKit.tween, UIKit.label, UIKit.image, UIKit.frame
local round, stroke = UIKit.round, UIKit.stroke
local INK, PANEL, GOLD, WHITE, MUTED = UIKit.INK, UIKit.PANEL, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED
local GREEN, BLUE, RED = UIKit.GREEN, UIKit.BLUE, UIKit.RED
local BOLD, TITLE = UIKit.BOLD, UIKit.TITLE
local CENTER = Vector2.new(0.5, 0.5)
local ALIGN = Enum.TextXAlignment

local function fade(parent, rotation, ...)
	local points = {}
	for _, point in { ... } do table.insert(points, NumberSequenceKeypoint.new(point[1], point[2])) end
	return new("UIGradient", { Rotation = rotation, Transparency = NumberSequence.new(points) }, parent)
end

-- A health bar: a pale trail shows how much was just lost, and shields lie on top.
local function healthBar(parent, position, size, color)
	local back = frame(parent, { Position = position, Size = size, BackgroundColor3 = INK, BackgroundTransparency = 0.25 })
	round(back)
	local bar = { back = back, color = color }
	for i, info in { { "trail", Color3.fromRGB(255, 236, 200) }, { "fill", color }, { "shield", BLUE } } do
		bar[info[1]] = frame(back, { Size = UDim2.fromScale(i == 3 and 0 or 1, i == 3 and 0.45 or 1), BackgroundColor3 = info[2], ZIndex = i })
		round(bar[info[1]])
	end
	return bar
end

local function setHealthBar(bar, ratio, shieldRatio)
	ratio = math.clamp(ratio, 0, 1)
	tween(bar.fill, 0.2, { Size = UDim2.fromScale(ratio, 1) })
	tween(bar.trail, 0.5, { Size = UDim2.fromScale(ratio, 1) }, nil, nil, 0.3)
	if shieldRatio then tween(bar.shield, 0.25, { Size = UDim2.fromScale(math.clamp(shieldRatio, 0, 1), 0.45) }) end
end

local EFFECT_ICONS = { attack = Images.Sword, damage = Images.power, defense = Images.Shield, speed = Images.speed, form = Images.Scales, guarded = Images.Lantern }

-- A row of small icons for effects that last some turns, each with the turns it has left. Gold ones help; the ones that
-- hurt are red and turned around. Returns a function that shows a new list of effects.
local function effectRow(parent, position, size)
	local row = frame(parent, { Position = position, BackgroundTransparency = 1, LayoutOrder = 1 })
	return function(statuses)
		row:ClearAllChildren()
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
			image(box, { Image = EFFECT_ICONS[main], ImageColor3 = hurts and RED or GOLD, Rotation = hurts and 180 or 0, Position = UDim2.fromOffset(2, 1), Size = UDim2.new(1, -6, 1, -6) })
			UIKit.outlined(label(box, { Text = tostring(status.turns), FontFace = BOLD, TextSize = 12, TextXAlignment = ALIGN.Right, AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(16, 15), ZIndex = 2 }))
		end
	end
end

-- How much Grief a hero carries, on their card. Returns a function that shows a new amount.
local function griefPill(parent, max)
	local phone = UIKit.onPhone()
	local pill = frame(parent, { Name = "Grief", Position = UDim2.fromOffset(5, 50), Size = phone and UDim2.fromOffset(74, 24) or UDim2.fromOffset(62, 21), BackgroundColor3 = INK, BackgroundTransparency = 0.2, ZIndex = 4 })
	round(pill)
	local edge = stroke(pill, MUTED, 1.5, 0.3)
	local icon = image(pill, { Image = Images.Lantern, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 5, 0.5, 0), Size = UDim2.fromOffset(15, 15) })
	local text = label(pill, { FontFace = BOLD, TextSize = 13, TextXAlignment = ALIGN.Center, Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -24, 1, 0) })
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
-- calls dress. callbacks: act(slot), ultimate(unitId), tapCard(unitId), target(unitId), auto(), settings()
function BattleUI.new(defs, state, scene, callbacks)
	local self = setmetatable({ defs = defs, scene = scene, callbacks = callbacks, cards = {}, enemyBars = {}, moves = {}, chips = {}, floating = {}, numbers = {}, bars = {} }, BattleUI)
	self.root, self.gui, self.scale = UIKit.screen("BattleUI", 10, PHONE)
	self.hud = frame(self.root, { Name = "Hud", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 })
	self.follow = RunService.PreRender:Connect(function() self:_updateFloating() end)

	-- A darker edge behind the controls, so they stay readable over a bright arena. It is wider than the screen, because
	-- phones keep the area next to their camera out of it.
	local shade = frame(self.hud, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 40), Size = UDim2.new(1, 400, 0, 270), BackgroundColor3 = INK, ZIndex = 0 })
	fade(shade, 90, { 0, 1 }, { 1, 0.25 })

	self:_buildOrder()
	self:_buildCards(state)
	self:_buildMoves()
	self:_buildEnemyBars(state)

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

	self.hint = label(self.hud, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -232), Size = UDim2.fromOffset(620, 26), Text = "", TextXAlignment = ALIGN.Center, FontFace = BOLD, TextSize = 18, TextColor3 = GOLD })
	new("UIStroke", { Color = INK, Thickness = 2, Transparency = 0.3 }, self.hint)
	self:update(state)
	return self
end

---- Turn order

function BattleUI:_buildOrder()
	local list = frame(self.hud, { Position = UDim2.fromOffset(26, math.max(60, UIKit.topbar(self.root) + 4)), Size = UDim2.fromOffset(150, 380), BackgroundTransparency = 1 })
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
	local showEffects = effectRow(card, UDim2.fromOffset(2, 161), UIKit.onPhone() and 26 or 22)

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
	card.ultimate:setLook(def)
end

---- Moves

local MOVES = {
	{ slot = "basic", cost = "+1", size = 88 },
	{ slot = "skill", cost = "-1", size = 104 },
	{ slot = "special", size = 78 },
}

function BattleUI:_buildMoves()
	local phone = UIKit.onPhone()
	self.movePanel = frame(self.hud, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -30, 1, -26), Size = UDim2.fromOffset(400, 190), BackgroundTransparency = 1 })
	local row = frame(self.movePanel, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 18), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	for i, move in MOVES do
		local column = frame(row, { LayoutOrder = i, Size = UDim2.fromOffset(math.max(move.size, 98), move.size + 36), BackgroundTransparency = 1 })
		local button = new("TextButton", { Name = move.slot, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(move.size, move.size), BackgroundColor3 = WHITE, Text = "" }, column)
		round(button)
		UIKit.pressable(button, function() self.callbacks.act(move.slot) end)
		local tint = new("UIGradient", { Rotation = 90 }, button)
		local edge = stroke(button, WHITE, 2.5)
		local icon = image(button, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromScale(0.56, 0.56), ZIndex = 2 })
		BattleInput.hint(button, move.slot, { Position = UDim2.fromScale(0.5, 0.98) })
		if move.cost then
			local cost = label(button, { Text = move.cost, FontFace = BOLD, TextSize = 14, TextColor3 = INK, TextXAlignment = ALIGN.Center, BackgroundTransparency = 0, BackgroundColor3 = GOLD, AnchorPoint = CENTER, Position = UDim2.fromScale(0.88, 0.14), Size = UDim2.fromOffset(30, 22), ZIndex = 3 })
			round(cost)
		end
		-- Long names take two lines. Phones show no key under the button, which leaves room for their bigger text
		local name = label(column, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, move.size + (phone and 6 or 13)), Size = UDim2.new(1, 14, 0, phone and 38 or 34), FontFace = BOLD, TextSize = 13, TextXAlignment = ALIGN.Center, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
		new("UIStroke", { Color = INK, Thickness = 2, Transparency = 0.3 }, name)
		self.moves[move.slot] = { button = button, tint = tint, edge = edge, icon = icon, name = name }
	end

	local points = frame(self.hud, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -34, 1, -186), Size = UDim2.fromOffset(230, 26), BackgroundTransparency = 1 })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder }, points)
	local title = label(points, { Size = UDim2.fromOffset(94, 20), Text = "Skill points", TextSize = 14, FontFace = BOLD })
	new("UIStroke", { Color = INK, Thickness = 2, Transparency = 0.3 }, title)
	self.points = {}
	for i = 1, 5 do
		local pip = frame(points, { LayoutOrder = i, Size = UDim2.fromOffset(15, 15), Rotation = 45, BackgroundColor3 = GOLD })
		round(pip, 3)
		stroke(pip, WHITE, 1, 0.4)
		self.points[i] = pip
	end
end

---- Things that follow the 3D world

-- With riseTime the frame drifts upwards, then disappears. size is the room on the screen that it doesn't share with others.
function BattleUI:_float(position, properties, riseTime, size)
	properties.AnchorPoint = properties.AnchorPoint or Vector2.new(0.5, 1)
	properties.BackgroundTransparency = 1
	local holder = frame(self.root, properties)
	local info = { holder = holder, position = position, riseTime = riseTime, born = os.clock(), size = size }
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
	local view, last = camera.CFrame, self.lastView
	local cut = last and ((view.Position - last.Position).Magnitude > 4 or view.LookVector:Dot(last.LookVector) < 0.97)
	self.lastView = view
	for holder, info in self.floating do
		local position = info.position
		if info.riseTime then
			local age = (os.clock() - info.born) / info.riseTime
			if age >= 1 then
				self.floating[holder] = nil
				if info.size then table.remove(self.numbers, table.find(self.numbers, info)) end
				holder:Destroy()
				continue
			end
			position += Vector3.new(0, 2.2 * (1 - (1 - age) ^ 3), 0)
		end
		local point = camera:WorldToViewportPoint(position)
		holder.Visible = point.Z > 0 and not info.hidden and not (self.cinematic and not info.riseTime)
		local spot = Vector2.new(point.X, point.Y) / scale
		if info.riseTime and info.size then -- numbers stay on the screen as long as their unit is near it
			local edge, half = camera.ViewportSize / scale, info.size / 2 + Vector2.new(10, 10)
			local inside = Vector2.new(math.clamp(spot.X, half.X, edge.X - half.X), math.clamp(spot.Y, half.Y, edge.Y - half.Y))
			if (inside - spot).Magnitude < 200 then spot = inside end
		end
		info.spot = spot
		holder.Position = UDim2.fromOffset(spot.X, spot.Y)
		local stud = camera.ViewportSize.Y / (2 * math.max(1, point.Z) * math.tan(math.rad(camera.FieldOfView / 2))) / scale
		if info.studs then -- sized to cover something in the world
			holder.Size = UDim2.fromOffset(info.studs.X * stud, info.studs.Y * stud)
		elseif info.room then -- narrower when the camera is far away, so that neighbours don't touch
			info.size = Vector2.new(math.clamp(info.room * stud, info.least, 136), info.size.Y)
			holder.Size = UDim2.fromOffset(info.size.X, info.size.Y)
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
		local board = self:_float(self.scene:headPosition(unit.id), { Name = "Bar_" .. unit.id, Size = UDim2.fromOffset(136, 50) })
		local place = self.floating[board]
		place.room, place.size = 6.6, Vector2.new(136, 50) -- enemies stand 7.5 studs apart
		table.insert(self.bars, place)
		local icons = frame(board, { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1 })
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, icons)
		for _, element in def.weaknesses do -- the elements it is weak to
			local disc = frame(icons, { Size = UDim2.fromOffset(22, 22), BackgroundColor3 = INK, BackgroundTransparency = 0.15 })
			round(disc)
			image(disc, { Image = Images[element], ImageColor3 = Elements[element].color, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(15, 15) })
		end
		local hp = healthBar(board, UDim2.fromOffset(0, 26), UDim2.new(1, 0, 0, 8), RED)
		local name = label(board, { Position = UDim2.fromOffset(0, 35), Size = UDim2.new(1, 0, 0, 15), Text = def.name, TextSize = 12, FontFace = BOLD, TextXAlignment = ALIGN.Center })
		new("UIStroke", { Color = INK, Thickness = 1.5, Transparency = 0.3 }, name)
		place.least = name.TextSize * 6 -- about as wide as the name, which is bigger on phones

		-- Tapping an enemy targets it. So does tapping its bar: bodies are small on phones, and bars never cover each other
		local tapArea = self:_float(self.scene.units[unit.id].ground + Vector3.new(0, 3.5, 0), { Name = "Tap_" .. unit.id, AnchorPoint = CENTER, ZIndex = 0 })
		self.floating[tapArea].studs = Vector2.new(5.5, 7)
		for _, area in { tapArea, board } do
			local tap = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, area)
			tap.Activated:Connect(function() self.callbacks.target(unit.id) end)
		end
		self.enemyBars[unit.id] = { board = board, tap = tapArea, hp = hp, name = name, showEffects = effectRow(icons, UDim2.new(), 22), edge = stroke(hp.back, GOLD, 2, 1) }
	end
end

---- Updating

function BattleUI:setHealth(unitId, hp, maxHp, shield)
	local card = self.cards[unitId]
	if card then
		setHealthBar(card.hp, hp / maxHp, shield and shield / maxHp)
		card.hp.fill.BackgroundColor3 = hp / maxHp < 0.3 and RED or GREEN
		card.hpText.Text = hp > 0 and `{hp} / {maxHp}` .. ((shield or 0) > 0 and `  +{shield}` or "") or "Fallen"
		card.portrait.ImageColor3 = hp > 0 and WHITE or Color3.fromRGB(80, 80, 110)
		return
	end
	local enemy = self.enemyBars[unitId]
	setHealthBar(enemy.hp, hp / maxHp)
	if hp <= 0 then
		self.floating[enemy.board].hidden = true
		self.floating[enemy.tap].hidden = true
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
	for i, pip in self.points do
		tween(pip, 0.2, { BackgroundTransparency = i <= state.skillPoints and 0 or 0.8 })
	end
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
	self.movePanel.Visible = unitId ~= nil
	if not unitId then
		self.hint.Text = ""
		return
	end
	local def = self.defs[unitId]
	local colors = Colors(def)
	local unit
	for _, other in self.state.units do
		if other.id == unitId then unit = other end
	end
	local icons = { basic = Images[def.icon], skill = Images[def.element], special = Images.star }
	for slot, move in self.moves do
		local usable = slot == "basic" or (slot == "skill" and self.state.skillPoints > 0) or (slot == "special" and not unit.specialUsed)
		move.name.Text = usable and def.abilities[slot].name or slot == "skill" and "No points" or unit.form and `{unit.formTurns} turns left` or "Used"
		move.icon.Image = icons[slot]
		move.icon.ImageTransparency = usable and 0 or 0.65
		move.tint.Color = slot == "basic" and ColorSequence.new(PANEL, INK) or ColorSequence.new(colors.color, colors.deep)
		move.button.BackgroundTransparency = usable and 0.05 or 0.6
		move.edge.Transparency = usable and 0.1 or 0.75
	end
	self.movePanel.Position = UDim2.new(1, 30, 1, -26)
	tween(self.movePanel, 0.3, { Position = UDim2.new(1, -30, 1, -26) })
end

-- Marks the targeted enemy's bar in gold, since a hero can hide the ring on the ground.
function BattleUI:setTarget(unitId)
	for id, enemy in self.enemyBars do
		enemy.edge.Transparency = id == unitId and 0 or 1
		enemy.name.TextColor3 = id == unitId and GOLD or WHITE
	end
end

function BattleUI:setHint(text) self.hint.Text = text end

function BattleUI:setAuto(on)
	self.auto.TextColor3 = on and INK or MUTED
	self.auto.BackgroundColor3 = on and GOLD or INK
	self.auto.BackgroundTransparency = on and 0 or 0.3
	self.autoEdge.Color = on and GOLD or MUTED
end

-- Hides everything but the numbers while an ultimate plays.
function BattleUI:setCinematic(on)
	self.cinematic = on
	self.hud.Visible = not on
end

function BattleUI:popup(position, text, color, big)
	local size, letters = big and 46 or 32, utf8.len(text)
	local width, tilt = letters * size * 0.6 + 8, math.random(-6, 6) * math.min(1, 5 / letters) -- long texts stay almost level
	local room = Vector2.new(width, size + width * math.abs(math.sin(math.rad(tilt))) * 0.5)
	local board = self:_float(position + Vector3.new(math.random(-12, 12) / 10, math.random(-4, 6) / 10, 0), { AnchorPoint = CENTER, Size = UDim2.fromOffset(300, 60), ZIndex = 5 }, 1.05, room)
	local number = label(board, { Size = UDim2.fromScale(1, 1), Text = text, FontFace = TITLE, TextSize = size * 1.7, TextColor3 = color, TextXAlignment = ALIGN.Center, Rotation = tilt })
	local outline = new("UIStroke", { Color = INK, Thickness = 3 }, number)
	tween(number, 0.18, { TextSize = size }, Enum.EasingStyle.Back)
	tween(number, 0.35, { TextTransparency = 1 }, Enum.EasingStyle.Linear, nil, 0.7)
	tween(outline, 0.35, { Transparency = 1 }, Enum.EasingStyle.Linear, nil, 0.7)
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

function BattleUI:showResult(won, rewards, onClose)
	self:setCinematic(true)
	local shade = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 20 }, self.root)
	-- Dark edges, wider than the screen, that leave the heroes in the middle clear. A defeat is darker
	local dark = frame(shade, { Position = UDim2.fromOffset(-200, -60), Size = UDim2.new(1, 400, 1, 120), BackgroundColor3 = INK, ZIndex = 0 })
	fade(dark, 90, { 0, won and 0.3 or 0.15 }, { 0.34, won and 1 or 0.6 }, { 0.62, won and 1 or 0.6 }, { 0.82, 0.35 }, { 1, 0.1 })

	local place = UDim2.fromScale(0.5, 0.15)
	image(shade, { Image = Images.glow, ImageColor3 = won and GOLD or RED, ImageTransparency = won and 0.35 or 0.7, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = place, Size = UDim2.fromOffset(1300, 420) })
	if won then
		local wheel = image(shade, { Image = Images.sigil, ImageColor3 = GOLD, ImageTransparency = 1, AnchorPoint = CENTER, Position = place, Size = UDim2.fromOffset(300, 300) })
		tween(wheel, 0.9, { ImageTransparency = 0.55, Size = UDim2.fromOffset(470, 470) })
		Ambience.spin(wheel, 120)
	end
	local point = ColorSequenceKeypoint.new
	local title = UIKit.logo(shade, {
		text = won and "VICTORY" or "DEFEATED", size = 96, side = won and Color3.fromRGB(176, 92, 40) or Color3.fromRGB(88, 34, 92),
		colors = won and ColorSequence.new({ point(0, WHITE), point(0.4, Color3.fromRGB(255, 240, 190)), point(1, Color3.fromRGB(255, 176, 70)) })
			or ColorSequence.new({ point(0, WHITE), point(0.4, Color3.fromRGB(255, 205, 214)), point(1, RED) }),
	}, { Position = place, ZIndex = 2 })
	tween(new("UIScale", { Scale = 1.7 }, title), 0.45, { Scale = 1 })
	UIKit.ornament(shade, place + UDim2.fromOffset(0, 66), nil, 230)

	local prizes = frame(shade, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.76), Size = UDim2.fromOffset(700, 70), BackgroundTransparency = 1 })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 18), SortOrder = Enum.SortOrder.LayoutOrder }, prizes)
	for i, currency in { { "Coins", GOLD }, { "Gems", BLUE } } do
		if rewards[currency[1]] then
			local prize = frame(prizes, { LayoutOrder = i, Size = UDim2.fromOffset(166, 62), BackgroundColor3 = WHITE })
			round(prize, 14)
			stroke(prize, currency[2], 1.5, 0.2)
			new("UIGradient", { Rotation = 90, Color = ColorSequence.new(INK, currency[2]:Lerp(INK, 0.6)), Transparency = NumberSequence.new(0.1) }, prize)
			image(prize, { Image = Images.glow, ImageColor3 = currency[2], ImageTransparency = 0.35, AnchorPoint = CENTER, Position = UDim2.new(0, 38, 0.5, 0), Size = UDim2.fromOffset(84, 84) })
			image(prize, { Image = Images[currency[1]], ImageColor3 = currency[2], AnchorPoint = CENTER, Position = UDim2.new(0, 38, 0.5, 0), Size = UDim2.fromOffset(38, 38) })
			local text = label(prize, { FontFace = BOLD, TextSize = 27, Position = UDim2.fromOffset(72, 0), Size = UDim2.new(1, -78, 1, 0) })
			task.spawn(countUp, text, rewards[currency[1]], 0.2 + i * 0.2)
			tween(new("UIScale", { Scale = 0 }, prize), 0.35, { Scale = 1 }, Enum.EasingStyle.Back, nil, 0.1 + i * 0.15)
		end
	end
	if not won then
		label(prizes, { Text = "Nothing lost. Try again whenever you like.", FontFace = BOLD, TextSize = 22, TextXAlignment = ALIGN.Center, Size = UDim2.fromOffset(600, 40) })
	end
	local keys
	local function close()
		if not keys then return end
		keys:Destroy()
		keys = nil
		onClose()
	end
	keys = UIKit.keys({ Continue = { Enum.KeyCode.Space, Enum.KeyCode.Return, Enum.KeyCode.ButtonA } }, 3500, close)
	UIKit.textButton(shade, { Name = "Continue", Text = "Continue", TextSize = 20, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.89), Size = UIKit.onPhone() and UDim2.fromOffset(280, 72) or UDim2.fromOffset(230, 54) }, close)
end

function BattleUI:destroy()
	self.follow:Disconnect()
	self.gui:Destroy()
end

return BattleUI
