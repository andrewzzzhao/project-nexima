-- The battle screen: turn order, hero cards, move buttons, enemy bars and pop-up numbers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Colors = require(Data.Colors)
local Images = require(Data.Images)
local BattleInput = require(script.Parent.BattleInput)
local BattleResult = require(script.Parent.BattleResult)
local CameraRig = require(script.Parent.CameraRig)
local GuardianBar = require(script.Parent.GuardianBar)
local HeroCard = require(script.Parent.HeroCard)
local LifeBar = require(script.Parent.LifeBar)
local MoveButtons = require(script.Parent.MoveButtons)
local Numbers = require(script.Parent.Numbers)
local Plates = require(script.Parent.Plates)
local Room = require(script.Parent.Room)
local TargetMark = require(script.Parent.TargetMark)
local Total = require(script.Parent.Total)
local TurnOrder = require(script.Parent.TurnOrder)
local UIKit = require(script.Parent.UIKit)
local UltimateIcon = require(script.Parent.UltimateIcon)
local Words = require(script.Parent.Words)

local PHONE = Vector2.new(1130, 600) -- the size this is laid out for on phones
local CARD_SIZE, APART = 0.76, 6 -- of the hero cards on a big screen, and the room between them. Phones show them in full size, for fingers
local BELOW = 18 -- from them to the edge of the screen
local CARDS = 182 -- what is this far above the bottom of the screen or higher isn't hidden by them, and on phones 46 more
local LEFT, NEAR, RIGHT, FAR, TOP, BAR = 184, 124, 344, 130, 80, 106 -- how much room there is around the figures, see BattleUI:_room. BAR: below that of a guardian
local SHADE = Color3.fromRGB(22, 16, 50) -- of the soft dark shapes behind what one presses
local HEAD = Vector2.new(2.6, 2.4) -- the size of a face in studs, which no number covers
local CHEST = Vector2.new(2.8, 3.2) -- and what is below it
local FACE, MASK = 1, 0.55 -- how bad it is to lie on the face of a hero, and on that of an enemy

local BattleUI = {}
BattleUI.__index = BattleUI

local new, tween, label, image, frame = UIKit.new, UIKit.tween, UIKit.label, UIKit.image, UIKit.frame
local round, stroke = UIKit.round, UIKit.stroke
local INK, GOLD, WHITE, MUTED = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED
local BOLD, TITLE = UIKit.BOLD, UIKit.TITLE
local CENTER = Vector2.new(0.5, 0.5)
local ALIGN = Enum.TextXAlignment

local function fade(parent, rotation, ...)
	local points = {}
	for _, point in { ... } do table.insert(points, NumberSequenceKeypoint.new(point[1], point[2])) end
	return new("UIGradient", { Rotation = rotation, Transparency = NumberSequence.new(points) }, parent)
end

-- Enemies of the same kind get letters, so that one knows which of them comes next: their ids and the letters.
local function letters(state, defs)
	local count, list = {}, {}
	for _, unit in state.units do
		local name = unit.side == "enemy" and defs[unit.id].name
		if name then count[name] = (count[name] or 0) + 1 end
	end
	local given = {}
	for _, unit in state.units do
		local name = defs[unit.id].name
		if (count[name] or 0) < 2 or unit.side ~= "enemy" then continue end
		given[name] = (given[name] or 0) + 1
		list[unit.id] = string.char(64 + given[name])
	end
	return list
end

-- defs: unit id -> their entry in Characters or Enemies. The caller changes it when a hero takes another form, and then
-- calls dress. callbacks: act(slot), ultimate(unitId), tapCard(unitId), target(unitId) for enemies and for allies who can be
-- chosen, auto(), settings()
function BattleUI.new(defs, state, scene, callbacks)
	local self = setmetatable({ defs = defs, scene = scene, callbacks = callbacks, cards = {}, enemyBars = {}, floating = {}, marks = {}, taps = {}, lanterns = {}, guardians = {} }, BattleUI)
	self.root, self.gui, self.scale = UIKit.screen("BattleUI", 10, PHONE)
	self.thumb = math.ceil(44 / self.scale()) -- what one presses with it is at least 44 pixels large
	local size = math.max(44, self.thumb) -- of the buttons at the upper right
	self.figures, self.words, self.plates = Numbers.new(self.root), Words.new(self.root), Plates.new(self.root, scene, Vector2.new(2 * size + 124, size + 36))
	self.numbers, self.bars = self.figures.list, self.plates.list
	self.low = CARDS + (UIKit.onPhone() and 46 or 0)
	scene.free = function() return self:_room() end
	self.hud = frame(self.root, { Name = "Hud", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 })
	self.unfollow = CameraRig.watch(function() self:_updateFloating() end)

	-- A soft dark shape behind the cards and one behind the buttons, so they stay readable over a bright arena
	self.shades = {}
	for i, place in { { UDim2.new(0, 290, 1, -40), UDim2.fromOffset(1000, 380) }, { UDim2.new(1, -190, 1, -90), UDim2.fromOffset(800, 480) } } do
		self.shades[i] = image(self.hud, { Image = Images.glow, ImageColor3 = SHADE, ImageTransparency = 0.4, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = place[1], Size = place[2], ZIndex = 0 })
	end
	self.slides, self.away, self.sunk, self.foes = {}, false, false, false -- away: nothing is there, sunk: the cards are low, foes: an enemy has the turn

	local list = frame(self.hud, { Name = "Order", Position = UDim2.fromOffset(26, math.max(60, UIKit.topbar(self.root) + 4)), Size = UDim2.fromOffset(150, 380), BackgroundTransparency = 1 })
	self:_slide(list, UDim2.fromOffset(-240, 0))
	self.letters = letters(state, defs)
	self.order = TurnOrder.new(list, defs, self.letters)
	self:_buildCards(state)
	self.moves = MoveButtons.new(self.hud, callbacks.act)
	self:_slide(self.moves.row, UDim2.fromOffset(self.moves.row.Size.X.Offset + 40, 0))
	self:_buildEnemyBars(state)
	for id in self.cards do
		self.taps[id] = self:_buildTap(id)
		if defs[id].forms then self.lanterns[id] = self:_buildTap(id, "Lantern_") end -- that of a giant stands in the line
	end

	self.auto = UIKit.textButton(self.hud, { Name = "Auto", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -40 - size, 0, 20), Size = UDim2.fromOffset(size + 52, size), Text = "AUTO", TextSize = 16 }, callbacks.auto)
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
-- While a hero acts, everything slides off the screen. While enemies do, one still sees who is next and how the team is: the cards are
-- low, except for those of whoever is hit, and only what one needs for a move of one's own is gone.

-- out: how far something has to go to be off the screen.
function BattleUI:_slide(thing, out)
	self.slides[thing] = { home = thing.Position, away = thing.Position + out, gone = false }
end

-- Everything goes to where it belongs now. Away at once: a banner may come right after.
function BattleUI:_arrange()
	local seconds, style = self.away and 0.08 or UIKit.COME, self.away and Enum.EasingStyle.Linear or nil
	for thing, place in self.slides do
		local gone = self.away or thing == self.moves.row and self.foes and self.moves:busy() == 0
		if gone == place.gone then continue end
		place.gone = gone
		tween(thing, seconds, { Position = gone and place.away or place.home }, style)
	end
	for _, shade in self.shades do tween(shade, self.away and 0.08 or 0.2, { ImageTransparency = (self.away or self.sunk) and 1 or 0.4 }) end
end

-- Whose turn it is, or who comes next if nobody has it. The cards go down as soon as that is an enemy, but the skill points stay until
-- it is their turn, and until the last one that was won has got its place. All of it comes back when a hero has the turn.
function BattleUI:giveWay(state)
	local enemy = self.scene.units[state.active or state.order[1]].side == "enemy"
	self.coming = state
	if state.active then self.foes = enemy end
	if state.active or enemy then self.sunk = enemy end
	for _, card in self.cards do card:sink(self.sunk, not enemy) end
	self:_arrange()
	if self.foes and self.moves:busy() > 0 then
		task.delay(self.moves:busy() + 0.02, function()
			if self.hud:IsDescendantOf(game) then self:_arrange() end
		end)
	end
end

-- struck: [id] = true for everybody who will be hit, nil if one doesn't see their plates. stays: it is an enemy who acts
function BattleUI:setAway(on, struck, stays)
	if on then
		self.struck, self.left = struck, nil
	elseif self.away then
		self.struck = nil -- that is a new picture already
	elseif self.struck then
		self.left = { cuts = CameraRig.cuts, at = os.clock() } -- the plates stay away until the next picture
	end
	for id, card in on and stays and self.cards or {} do card:stand(false, struck[id]) end
	on = on and not stays
	if self.away == on then return end
	if not on then
		self.back = os.clock() + UIKit.COME
		for _, card in self.cards do card:back(self.since) end
		self:_showPoints(self.coming, 0.1)
	end
	self.away, self.since = on, os.clock()
	self:_arrange()
end

-- The part of the picture that nothing of this lies on while a hero has their turn, in shares of the picture. left and right are its
-- ends for a team between the turn order and what is said about a move. A hero before the enemies only has to be beside the small
-- signs (from near on), and enemies may go on to far, or to aimed as soon as something is said: on a big screen they stand above it.
function BattleUI:_room()
	local size, phone = workspace.CurrentCamera.ViewportSize / self.scale(), UIKit.onPhone()
	local right = 1 - RIGHT / size.X
	return {
		left = LEFT / size.X, near = NEAR / size.X, right = right, far = 1 - 1.7 * FAR / size.X, aimed = phone and right or 1 - FAR / size.X,
		top = (phone and 44 or next(self.guardians) and BAR or TOP) / size.Y, low = 1 - self.low / size.Y,
	}
end

-- How many seconds it takes until the screen can be seen again
function BattleUI:_soon() return self.away and 0.45 or math.max(0, (self.back or 0) - os.clock()) end

---- Hero cards

function BattleUI:_buildCards(state)
	local row = frame(self.hud, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 26, 1, -BELOW), Size = UDim2.fromOffset(720, 184), BackgroundTransparency = 1 })
	self.row = row
	self:_slide(row, UDim2.fromOffset(0, 240))
	local size = UIKit.onPhone() and 1 or math.max(CARD_SIZE, self.thumb / UltimateIcon.SIZE)
	new("UIScale", { Scale = size }, row)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, APART), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	for _, unit in state.units do
		if unit.side == "ally" then
			self.cards[unit.id] = HeroCard.new(row, unit, self.defs[unit.id], BELOW / size, function() self.callbacks.tapCard(unit.id) end, function() self.callbacks.ultimate(unit.id) end)
			self:dress(unit.id)
		end
	end
end

-- Gives a hero's card the name, picture and colours of who they are now.
function BattleUI:dress(unitId)
	self.cards[unitId]:dress(self.defs[unitId])
	self.order:dress(unitId)
end

---- Things that follow the 3D world

-- A frame around a place in the world. studs: how large it is there
function BattleUI:_float(position, name, studs)
	local holder = frame(self.root, { Name = name, AnchorPoint = CENTER, BackgroundTransparency = 1, ZIndex = 0 }) -- behind the plates
	self.floating[holder] = { holder = holder, position = position, studs = studs }
	return holder
end

-- Where the head of a unit is on the screen, if it can be seen. looks: it is a hero's, and one sees their face
local function face(unit, camera, scale)
	if not unit or unit.form or unit.hidden or unit.fallen then return nil end
	local actor = unit.actor
	local point = camera:WorldToViewportPoint(actor.where and actor:where("Head") + Vector3.new(0, 0.7 * unit.bulk, 0) or actor.model.Head.Position)
	if point.Z < 1 then return nil end
	local stud = camera.ViewportSize.Y / (2 * point.Z * math.tan(math.rad(camera.FieldOfView / 2))) / scale
	local head = unit.side == "ally" and actor.model.Head.CFrame
	local looks = head and head.LookVector:Dot((camera.CFrame.Position - head.Position).Unit) > 0.2
	return { at = Vector2.new(point.X, point.Y) / scale, size = HEAD * stud * unit.bulk, looks = looks, stud = stud }
end

function BattleUI:_faces(camera, scale)
	local list = {}
	for _, unit in self.scene.units do
		local head = face(unit, camera, scale)
		if not head then continue end
		head.cost = unit.side == "ally" and FACE or MASK
		table.insert(list, head)
		-- Whoever turns to us stands before the others, and nothing lies on their chest either
		if head.looks then table.insert(list, { at = head.at + Vector2.new(0, (HEAD.Y + CHEST.Y) / 2 * head.stud), size = CHEST * head.stud, cost = MASK, looks = true }) end
	end
	return list
end

-- Everything that no number and no word should lie on: faces, plates, and what else is on the screen now. sum: it is for the sum of
-- an ultimate, which isn't in its own way.
function BattleUI:_boxes(camera, scale, sum)
	local list, middle = self:_faces(camera, scale), camera.ViewportSize.X / scale / 2
	for _, bar in self.bars do
		if bar.seen then table.insert(list, { at = bar.at - Vector2.new(0, bar.size.Y / 2), size = bar.size, cost = MASK }) end
	end
	for _, bar in self.guardians do
		if bar.shown then table.insert(list, { at = Vector2.new(middle, GuardianBar.LOW / 2), size = bar.room }) end
	end
	if self.total and self.total.at and not sum then table.insert(list, self.total:box()) end
	local function add(corner, size) table.insert(list, { at = (corner - self.root.AbsolutePosition + size / 2) / scale, size = size / scale }) end
	for _, card in self.away and {} or self.cards do add(card:room()) end
	for thing, place in self.slides do
		if thing ~= self.row and not place.gone and thing.Visible then add(thing.AbsolutePosition, thing.AbsoluteSize) end
	end
	return list
end

function BattleUI:_updateFloating()
	local camera, scale = workspace.CurrentCamera, self.scale()
	local screen = camera.ViewportSize / scale
	local cut = self.cuts ~= CameraRig.cuts
	self.cuts = CameraRig.cuts
	if cut then self.settled = os.clock() + 0.05 end
	local new = os.clock() < (self.settled or 0) -- so soon after a cut nothing but numbers lies on the picture
	if self.left and (self.left.cuts ~= CameraRig.cuts or os.clock() - self.left.at > 1) then self.struck, self.left = nil, nil end
	local taps = {}
	for holder, info in self.floating do
		local position, studs = info.position, info.studs
		if info.marks then -- a frame goes down with somebody who kneels
			local low = math.clamp(-self.scene:slump(info.marks).Y, 0, studs.Y * 0.6)
			position, studs = position - Vector3.new(0, low / 2, 0), studs - Vector2.new(0, low)
		end
		local spot, stud = Room.see(camera, scale, position)
		local size = studs * stud
		local seen = not info.hidden and not new and not self.cinematic and camera:WorldToViewportPoint(info.position).Z > 0
		holder.Visible, info.seen = seen and info.seen == true, seen -- one picture after it has got its place, see Plates
		holder.Position, holder.Size = UDim2.fromOffset(spot.X, spot.Y), UDim2.fromOffset(size.X, size.Y)
		if info.mark then -- its tag hangs at their feet, but above the cards
			info.mark:hang(math.min(spot.Y + size.Y / 2, screen.Y - self.low, self.moves:floor(spot.X, screen)) - spot.Y)
		end
		if info.tap and seen then table.insert(taps, { holder = holder, at = spot, size = size }) end
	end
	Room.divide(taps)
	for _, area in taps do
		local middle, size = (area.low + area.high) / 2, area.high - area.low
		area.holder.Position, area.holder.Size = UDim2.fromOffset(middle.X, middle.Y), UDim2.fromOffset(size.X, size.Y)
	end

	-- The enemies only have plates while a hero has the turn: in the pictures of a move they lie on what one should see, and in the wide
	-- one between two turns on each other
	local active = self.state and self.scene.units[self.state.active]
	local shown = active ~= nil and active.side == "ally" and not (self.struck or new or self.cinematic or self.scene.wide == CameraRig.cuts)
	self.plates:update(camera, scale, cut, shown, shown and face(active, camera, scale) or nil)
	for _, bar in self.guardians do bar:show(not self.cinematic and not bar.gone) end

	local function boxes(sum) return self:_boxes(camera, scale, sum) end
	local function withNumbers(sum)
		local list = boxes(sum)
		for _, number in self.numbers do table.insert(list, { at = number.at or Room.see(camera, scale, number.place), size = number.size }) end
		return list
	end
	if self.total and not self.total:update(camera, scale, cut, withNumbers) then self.total = nil end
	self.figures:update(camera, scale, cut, boxes, self.total and self.total.at and self.total:box() or nil)
	self.words:update(camera, scale, cut, withNumbers)
end

function BattleUI:_buildEnemyBars(state)
	for _, unit in state.units do
		if unit.side ~= "enemy" then continue end
		local def = self.defs[unit.id]
		self.taps[unit.id] = self:_buildTap(unit.id)
		if def.look then
			self.guardians[unit.id] = GuardianBar.new(self.root, def, function() self.callbacks.target(unit.id) end)
			self.enemyBars[unit.id] = self.guardians[unit.id]
			continue
		end
		-- Tapping an enemy targets it. So does tapping its plate: bodies are small on phones, and plates never cover each other
		local name, letter = string.match(def.name, "%S+$"), self.letters[unit.id] -- as in the turn order
		self.enemyBars[unit.id] = self.plates:add(unit.id, def, letter and `{name} {letter}` or name, letter, function() self.callbacks.target(unit.id) end)
	end
end

-- The space on the screen where a unit can be tapped: no two of them lie on each other. Those of allies are only there while a move
-- needs one of them.
function BattleUI:_buildTap(unitId, name)
	local unit = self.scene.units[unitId]
	local area = self:_float(unit.ground + Vector3.new(0, 3.5, 0), (name or "Tap_") .. unitId, unit.side == "enemy" and Vector2.new(5.5, 7) * unit.bulk or Vector2.new(4.2, 7))
	self.floating[area].tap, self.floating[area].hidden = true, unit.side == "ally"
	local tap = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, area)
	tap.Activated:Connect(function() self.callbacks.target(unitId) end)
	return area
end

---- Updating

function BattleUI:setHealth(unitId, hp, maxHp, shield)
	local card = self.cards[unitId]
	if card then return card:setHealth(hp, maxHp, shield, self:_soon()) end -- the cards come back first
	local enemy = self.enemyBars[unitId]
	if self.guardians[unitId] then enemy:setHealth(hp, maxHp, shield) else Plates.set(enemy, hp / maxHp, shield and shield / maxHp) end
	if hp <= 0 then
		enemy.gone = true
		self.floating[self.taps[unitId]].hidden = true
	elseif self.guardians[unitId] and hp / maxHp <= enemy.def.phase.at then
		enemy:breakMark()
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

-- How many skill points there are now. A new one comes from whoever has just acted, wait: in so many seconds.
function BattleUI:_showPoints(state, wait)
	local giver = self.state and self.cards[self.state.active]
	self.moves:setPoints(state.skillPoints, giver and giver.portrait, wait)
end

function BattleUI:update(state)
	self:_showPoints(state, self:_soon())
	self.state = state
	self:giveWay(state)
	self.order:update({ table.unpack(state.order, 1, UIKit.onPhone() and 5 or 7) }, self:_soon())
	for _, unit in state.units do
		self:setHealth(unit.id, unit.hp, unit.maxHp, unit.shield)
		local card = self.cards[unit.id]
		local view = card or self.enemyBars[unit.id]
		view.showEffects(unit.statuses)
		if card then
			self:setEnergy(unit.id, unit.energy / unit.maxEnergy, unit.hp > 0)
			self:setGrief(unit.id, unit.grief)
			card:stand(state.active == unit.id)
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

-- The hero uses a move: its button flares up.
function BattleUI:launch(slot) self.moves:launch(slot) end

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
	self.order:mark(self.enemyBars[aim] and aim)
	for _, unit in self.state.units do
		local id = unit.id
		local seen, enemy, tap = view and view[id], self.enemyBars[id], self.floating[self.taps[id]]
		LifeBar.foresee((enemy or self.cards[id]).hp, unit, seen)
		self:_mark(id, seen, id == aim)
		if enemy then
			Plates.aim(enemy, id == aim)
		else
			local figure, lantern = self.scene.units[id], self.floating[self.lanterns[id]]
			local middle, size = self.scene:figure(figure)
			tap.hidden, tap.position, tap.studs = not (choosing and unit.hp > 0), middle, size + Vector2.new(0.6, 1)
			if lantern then lantern.hidden, lantern.position = tap.hidden or not figure.form, figure.spot.Position + Vector3.new(0, 3, 0) end
		end
	end
end

-- Puts a mark on a unit, or takes it away if the chosen move doesn't reach them.
function BattleUI:_mark(unitId, seen, main)
	local info, unit = self.marks[unitId], self.scene.units[unitId]
	if not seen then
		if info then
			info.hidden = true
			info.mark:hide()
		end
		return
	end
	if not info then
		info = self.floating[self:_float(Vector3.zero, "Mark_" .. unitId, Vector2.zero)]
		info.mark, info.marks = TargetMark.new(info.holder, unit.side == "enemy"), unit.side == "enemy" and unit or nil
		self.marks[unitId] = info
	end
	local middle, size = self.scene:figure(unit)
	info.hidden, info.position, info.studs = false, middle, Vector2.new(size.X * 0.86, size.Y + 0.5)
	info.mark:show(seen, main, self.moves.colors.color)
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

-- The place above somebody's head
function BattleUI:_above(unit)
	if unit.wound then return unit.wound + Vector3.new(0, 5, 0) end -- a giant, whose head is far away
	if unit.actor.where and not unit.form then return unit.actor:where("Head") + Vector3.new(0, 1.9 * unit.bulk, 0) end -- also of whoever kneels or leaps
	return self.scene:headPosition(unit.id) + unit.spot.Position - unit.home.Position
end

-- A number that jumps out of a unit, or rises from them. look: how it looks, see Numbers. from: where a blow comes from, in the world
function BattleUI:popup(target, text, color, look, from)
	local unit = self.scene.units[target]
	look.target, look.text, look.color = target, text, color
	look.place = unit.tells or self:_above(unit) -- tells: a place that a move has chosen for it
	if from then
		local way = look.place - from
		local across = workspace.CurrentCamera.CFrame.RightVector:Dot(way) / math.max(1, way.Magnitude)
		look.side = across < -0.12 and -1 or 1
	end
	if look.weak and self.enemyBars[target] and self.enemyBars[target].signs then Plates.strike(self.enemyBars[target], look.weak) end
	look.weak = look.weak and Images[look.weak]
	self.figures:add(look)
end

-- What an ultimate does in all, blow by blow. def: whose it is
function BattleUI:count(def, amount, heals)
	self.total = self.total or Total.new(self.root, Colors(def), heals)
	self.total:add(amount)
end

-- What has happened to somebody: a sign that flies to them from another unit, and a word (or nil).
function BattleUI:tell(target, from, look)
	local unit, giver = self.scene.units[target], self.scene.units[from]
	look.target, look.from = target, giver ~= unit and not giver.form and self.scene:chest(giver) or nil -- from a giant they would fly over the whole interface
	function look.over() return self:_above(unit) end
	self.words:add(look)
end

-- A share of the screen's height from its top, or right below the bar of a guardian if that is there.
function BattleUI:_top(share)
	local y = self.root.Size.Y.Offset * share
	for _, bar in self.guardians do
		if bar.shown then y = math.max(y, GuardianBar.LOW + 24) end
	end
	return y
end

-- What has happened to a whole side at once. It has a place of its own at the top, where nobody's face is.
function BattleUI:proclaim(text, color)
	local y = self:_top(0.115)
	local title = label(self.root, { AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0, y + 11), Size = UDim2.fromOffset(600, 40), Text = text, FontFace = TITLE, TextSize = 27, TextColor3 = color, TextXAlignment = ALIGN.Center, ZIndex = 5 })
	local line, body = new("UIStroke", { Color = INK, Thickness = 3 }, title), new("UIScale", { Scale = 1.5 }, title)
	tween(body, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
	tween(title, 0.9, { Position = UDim2.new(0.5, 0, 0, y) })
	tween(line, 0.18, { Transparency = 1 }, nil, nil, 0.8)
	tween(title, 0.18, { TextTransparency = 1 }, nil, nil, 0.8).Completed:Once(function() title:Destroy() end)
end

-- The name of an enemy's move, sliding in near the top.
function BattleUI:announce(text, color)
	local y = self:_top(0.095)
	local banner = image(self.root, { Image = Images.band, ImageColor3 = INK, ImageTransparency = 0.2, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.new(0.6, 0, 0, y), Size = UDim2.fromOffset(420, 50), ZIndex = 4 })
	local title = label(banner, { Size = UDim2.fromScale(1, 1), Text = text, TextXAlignment = ALIGN.Center, FontFace = TITLE, TextSize = 22, TextColor3 = color })
	tween(banner, UIKit.COME, { Position = UDim2.new(0.5, 0, 0, y) })
	tween(title, 0.2, { TextTransparency = 1 }, nil, nil, 0.85)
	tween(banner, 0.2, { ImageTransparency = 1 }, nil, nil, 0.85).Completed:Once(function() banner:Destroy() end)
end

-- The name of the place a battle is in, for a moment at its start: in the lower left corner, with a line that runs out from it.
function BattleUI:showPlace(name)
	self.place = name
	local holder = new("CanvasGroup", { Name = "Place", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, -20, 1, -74), Size = UDim2.fromOffset(760, 108), GroupTransparency = 1, ZIndex = 4 }, self.root)
	local title = UIKit.outlined(label(holder, { Text = name, FontFace = TITLE, TextSize = 50, Position = UDim2.fromOffset(62, 10), Size = UDim2.new(1, -62, 0, 62) }), 3)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, GOLD) }, title)
	image(holder, { Image = Images.star, ImageColor3 = GOLD, AnchorPoint = CENTER, Position = UDim2.fromOffset(44, 82), Size = UDim2.fromOffset(26, 26) })
	local line = frame(holder, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(62, 82), Size = UDim2.fromOffset(0, 3), BackgroundColor3 = GOLD })
	fade(line, 0, { 0, 0 }, { 0.6, 0.1 }, { 1, 1 })
	tween(holder, 0.3, { Position = UDim2.new(0, 10, 1, -74), GroupTransparency = 0 }, nil, nil, 0.2)
	tween(line, 0.6, { Size = UDim2.fromOffset(560, 3) }, nil, nil, 0.3)
	task.delay(1.25, function()
		tween(holder, 0.15, { GroupTransparency = 1 }).Completed:Wait()
		holder:Destroy()
	end)
end

-- The name of a guardian when it appears, some seconds after the battle has begun, and who it is.
function BattleUI:introduce(...) task.spawn(GuardianBar.introduce, self.root, ...) end

-- How the battle ended, see BattleResult.
function BattleUI:showResult(result, onClose)
	self:setCinematic(true)
	BattleResult.show(self.root, self.place, result, onClose)
end

function BattleUI:destroy()
	self.unfollow()
	self.gui:Destroy()
end

return BattleUI
