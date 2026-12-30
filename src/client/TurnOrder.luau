-- Who acts when: a column of signs at the left edge of the screen. The next one stands on top, larger and with their name. Below, a
-- sign belongs to one turn, or to all those that somebody has in a row: "x3". Once it is over it leaves to the left, all the others
-- move up, and a new one comes in below them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Colors = require(ReplicatedStorage.Shared.Data.Colors)
local UIKit = require(script.Parent.UIKit)

local TurnOrder = {}
TurnOrder.__index = TurnOrder

local tween, frame = UIKit.tween, UIKit.frame
local INK, GOLD, WHITE, RED = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.RED
-- Signs of enemies are sharp: a light ground in their colour, because they are dark themselves, a thin red edge, and one corner is cut off
local RIM = 1.5 -- how thick that edge is
local CUT, CUT_INSIDE = 0.1, 0.098 -- where the cut goes, as a share of the way from that corner to the other one, on the edge and inside of it
local FIRST, OTHER, GAP = UDim2.fromOffset(150, 58), UDim2.fromOffset(74, 42), 7
local OUT = 190 -- how far to the left a sign is out of the picture
local AIMED = 9 -- how far the sign of whoever is aimed at stands out
local FAR = 3 -- a sign goes up or down by so many places at most. Further away somebody gets a new one

-- parent: where the column is, defs: see BattleUI, letters: those of enemies who are there more than once, by their ids
function TurnOrder.new(parent, defs, letters)
	return setmetatable({ parent = parent, defs = defs, letters = letters, signs = {} }, TurnOrder)
end

local function height(i) return i == 1 and 0 or FIRST.Y.Offset + GAP + (i - 2) * (OTHER.Y.Offset + GAP) end

-- Takes away the upper left corner of a frame.
local function cut(gradient, share)
	gradient.Rotation = 45
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(share, 1), NumberSequenceKeypoint.new(share + 0.004, 0), NumberSequenceKeypoint.new(1, 0),
	})
end

function TurnOrder:_sign(id)
	local isAlly = string.sub(id, 1, 4) == "ally"
	local sign = { id = id, isAlly = isAlly }
	sign.frame = frame(self.parent, { Name = id, BackgroundColor3 = WHITE, ClipsDescendants = true })
	UIKit.round(sign.frame, isAlly and 8 or 3)
	sign.tint = UIKit.new("UIGradient", {}, sign.frame)
	if isAlly then
		sign.edge = UIKit.stroke(sign.frame, GOLD, 2, 1)
	else -- the frame itself is the edge, with a smaller one in it
		cut(sign.tint, CUT)
		local inner = frame(sign.frame, { Position = UDim2.fromOffset(RIM, RIM), Size = UDim2.new(1, -2 * RIM, 1, -2 * RIM), BackgroundColor3 = WHITE })
		UIKit.round(inner, 2)
		sign.ground = UIKit.new("UIGradient", {}, inner)
		cut(sign.ground, CUT_INSIDE)
	end
	sign.stripe = frame(sign.frame, { AnchorPoint = Vector2.new(isAlly and 0 or 1, 0), Position = UDim2.fromScale(isAlly and 0 or 1, 0), Size = UDim2.new(0, isAlly and 5 or 4, 1, 0), ZIndex = 3 })
	sign.portrait = UIKit.image(sign.frame, { AnchorPoint = Vector2.new(0.5, 0.4), ZIndex = 2 })
	UIKit.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0), NumberSequenceKeypoint.new(1, 0) }) }, sign.portrait) -- long names reach into it
	sign.name = UIKit.label(sign.frame, { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -72, 1, 0), FontFace = UIKit.BOLD, TextSize = 16, TextWrapped = true, ZIndex = 4 })
	sign.line = UIKit.new("UIStroke", { Color = INK, Thickness = 1.5 }, sign.name)
	sign.times = UIKit.outlined(UIKit.label(sign.frame, { Name = "Times", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, 1), Size = UDim2.fromOffset(40, 24), Text = "", FontFace = UIKit.BOLD, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 5 }), 2)
	sign.letter = UIKit.outlined(UIKit.label(sign.frame, { Name = "Letter", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 7, 1, 1), Size = UDim2.fromOffset(20, 24), Text = self.letters[id] or "", FontFace = UIKit.BOLD, TextSize = 19, ZIndex = 5 }), 2)
	self:_dress(sign)
	return sign
end

function TurnOrder:_dress(sign)
	local def = self.defs[sign.id]
	local colors = Colors(def)
	sign.name.Text = string.match(def.name, "%S+$") .. (self.letters[sign.id] and " " .. self.letters[sign.id] or "") -- "Drift Shade" is shown as "Shade"
	sign.name.TextSize = #sign.name.Text > 7 and 15 or 16
	UIKit.face(sign.portrait, def, true)
	if def.look then sign.portrait.ImageColor3 = def.look.color end -- a guardian has the picture of whose body it has
	sign.stripe.BackgroundColor3 = sign.isAlly and colors.color or RED
	if sign.isAlly then
		sign.tint.Color = ColorSequence.new(INK, colors.deep)
	else
		sign.ground.Color = ColorSequence.new(colors.color:Lerp(INK, 0.25), colors.color:Lerp(WHITE, 0.45))
	end
end

-- Somebody has taken another form.
function TurnOrder:dress(unitId)
	for _, sign in self.signs do
		if sign.id == unitId then self:_dress(sign) end
	end
end

-- Brings a sign to its place in the column.
function TurnOrder:_place(sign, i, seconds, wait)
	local first = i == 1
	local bright = first or sign.id == self.aimed
	local wide = first and 92 or 70
	local function go(thing, goal)
		if seconds > 0 then tween(thing, seconds, goal, nil, nil, wait) return end
		for key, value in goal do thing[key] = value end
	end
	go(sign.frame, { Position = UDim2.fromOffset(sign.id == self.aimed and not first and AIMED or 0, height(i)), Size = first and FIRST or OTHER })
	go(sign.portrait, { Position = first and UDim2.new(1, -36, 0.5, 0) or UDim2.new(0.5, 3, 0.5, 0), Size = UDim2.fromOffset(wide, wide) })
	sign.letter.Visible = not first
	go(sign.name, { TextTransparency = first and 0 or 1 })
	go(sign.line, { Transparency = first and 0.35 or 1 })
	if sign.edge then go(sign.edge, { Transparency = bright and 0 or 1 }) else go(sign.frame, { BackgroundColor3 = bright and GOLD or RED }) end
end

-- Which of the signs there are stands for which turn of the new order, if everybody has moved up by so many places. Returns
-- them, and how far they would have to go in all.
local function match(signs, order, passed)
	local list, used, way = {}, {}, 0
	for i, id in order do
		local best
		for n, sign in signs do
			local far = math.abs(n - i - passed)
			if sign.id == id and not used[sign] and far <= FAR and (not best or far < math.abs(best - i - passed)) then best = n end
		end
		if best then
			list[i], used[signs[best]] = signs[best], true
			way += math.abs(best - i - passed)
		else
			way += FAR + 1
		end
	end
	return list, way
end

-- turns: the ids of those who act next. wait: how many seconds until one sees the column.
function TurnOrder:update(turns, wait)
	local order, times = {}, {}
	for i, id in turns do
		if i > 2 and id == order[#order] then
			times[#order] += 1
		else
			table.insert(order, id)
			times[#order] = 1
		end
	end
	local stays, farStays = match(self.signs, order, 0)
	local passes, farPasses = match(self.signs, order, 1)
	local list = farPasses < farStays and passes or stays
	local kept = {}
	for _, sign in list do kept[sign] = true end
	for _, sign in self.signs do
		if kept[sign] then continue end
		tween(sign.frame, UIKit.GO, { Position = sign.frame.Position - UDim2.fromOffset(OUT, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, wait)
		task.delay((wait or 0) + UIKit.GO, sign.frame.Destroy, sign.frame)
	end
	local began = #self.signs > 0
	self.signs = {}
	for i, id in order do
		local sign = list[i]
		if sign then
			self:_place(sign, i, UIKit.COME, (wait or 0) + 0.03 * i)
		else
			sign = self:_sign(id)
			self:_place(sign, i, 0)
			if began then UIKit.glide(sign.frame, -OUT, 0, (wait or 0) + 0.06 + 0.03 * i) end
		end
		sign.times.Text = times[i] > 1 and `x{times[i]}` or ""
		self.signs[i] = sign
	end
end

-- Shows when somebody who is aimed at will act. Nobody with nil.
function TurnOrder:mark(unitId)
	if self.aimed == unitId then return end
	self.aimed = unitId
	for i, sign in self.signs do self:_place(sign, i, 0.2) end
end

return TurnOrder
