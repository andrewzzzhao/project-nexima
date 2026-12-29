-- Who acts when: a column of signs at the left edge of the screen. The next one stands on top, larger and with their name. A sign
-- belongs to one turn: once that is over it leaves to the left, all the others move up, and a new one comes in below them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Colors = require(ReplicatedStorage.Shared.Data.Colors)
local UIKit = require(script.Parent.UIKit)

local TurnOrder = {}
TurnOrder.__index = TurnOrder

local tween, frame = UIKit.tween, UIKit.frame
local INK, GOLD, WHITE, RED = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.RED
local ENEMY = Color3.fromRGB(120, 30, 55)
local FIRST, OTHER, GAP = UDim2.fromOffset(150, 58), UDim2.fromOffset(74, 42), 7
local OUT = 190 -- how far to the left a sign is out of the picture
local AIMED = 9 -- how far the sign of whoever is aimed at stands out
local FAR = 3 -- a sign goes up or down by so many places at most. Further away somebody gets a new one

-- parent: where the column is, defs: see BattleUI
function TurnOrder.new(parent, defs)
	return setmetatable({ parent = parent, defs = defs, signs = {} }, TurnOrder)
end

local function height(i) return i == 1 and 0 or FIRST.Y.Offset + GAP + (i - 2) * (OTHER.Y.Offset + GAP) end

function TurnOrder:_sign(id)
	local sign = { id = id }
	sign.frame = frame(self.parent, { Name = id, BackgroundColor3 = WHITE, ClipsDescendants = true })
	UIKit.round(sign.frame, 8)
	sign.tint = UIKit.new("UIGradient", {}, sign.frame)
	sign.stripe = frame(sign.frame, { Size = UDim2.new(0, 5, 1, 0), ZIndex = 3 })
	sign.portrait = UIKit.image(sign.frame, { AnchorPoint = Vector2.new(0.5, 0.4), ZIndex = 2 })
	UIKit.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0), NumberSequenceKeypoint.new(1, 0) }) }, sign.portrait) -- long names reach into it
	sign.name = UIKit.label(sign.frame, { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -86, 1, 0), FontFace = UIKit.BOLD, TextSize = 16, TextWrapped = true, ZIndex = 4 })
	sign.line = UIKit.new("UIStroke", { Color = INK, Thickness = 1.5 }, sign.name)
	sign.edge = UIKit.stroke(sign.frame, GOLD, 2, 1)
	self:_dress(sign)
	return sign
end

function TurnOrder:_dress(sign)
	local def = self.defs[sign.id]
	local colors, isAlly = Colors(def), string.sub(sign.id, 1, 4) == "ally"
	sign.name.Text = string.match(def.name, "%S+$") -- "Drift Shade" is shown as "Shade"
	sign.name.TextSize = #sign.name.Text > 7 and 15 or 16
	UIKit.face(sign.portrait, def)
	if def.look then sign.portrait.ImageColor3 = def.look.color end -- a guardian has the picture of whose body it has
	sign.stripe.BackgroundColor3 = isAlly and colors.color or RED
	sign.tint.Color = ColorSequence.new(INK, isAlly and colors.deep or ENEMY)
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
	local wide = first and 92 or 70
	local function go(thing, goal)
		if seconds > 0 then tween(thing, seconds, goal, nil, nil, wait) return end
		for key, value in goal do thing[key] = value end
	end
	go(sign.frame, { Position = UDim2.fromOffset(sign.id == self.aimed and not first and AIMED or 0, height(i)), Size = first and FIRST or OTHER })
	go(sign.portrait, { Position = first and UDim2.new(1, -36, 0.5, 0) or UDim2.new(0.5, 3, 0.5, 0), Size = UDim2.fromOffset(wide, wide) })
	go(sign.name, { TextTransparency = first and 0 or 1 })
	go(sign.line, { Transparency = first and 0.35 or 1 })
	go(sign.edge, { Transparency = (first or sign.id == self.aimed) and 0 or 1 })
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

-- order: the ids of those who act next. wait: how many seconds until one sees the column.
function TurnOrder:update(order, wait)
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
