-- The mark on someone whom the chosen move would reach: four corners that close in around them, and a tag with what would
-- happen to them.
local Ambience = require(script.Parent.Ambience)
local UIKit = require(script.Parent.UIKit)

local TargetMark = {}
TargetMark.__index = TargetMark

local tween, frame = UIKit.tween, UIKit.frame
local INK, GOLD, WHITE = UIKit.INK, UIKit.GOLD, UIKit.WHITE
local CENTER, MIDDLE = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
local THICK, EDGE, GEM = 4, 2, 10 -- of a corner's arms, of the dark edge around them, and of the diamond where they meet, in pixels
local CATCH, WIDER, TURN = 0.12, 1.3, 10 -- how many seconds the corners take to close in, from how far outside, and by how many degrees they turn

-- What a forecast (see BattleEngine) says about someone, in words, and the colour for it. Nil for effects without numbers.
local function words(seen)
	local list, color = {}, nil
	local function add(text, itsColor)
		table.insert(list, text)
		color = color or itsColor
	end
	if seen.damage then add(tostring(seen.damage), WHITE) end
	if seen.heal then add(seen.heal > 0 and `+{seen.heal}` or "Full HP", UIKit.GREEN) end
	if seen.shield then add(`Shield {seen.shield}`, UIKit.BLUE) end
	if seen.energy then add(`Energy +{seen.energy}`, GOLD) end
	return #list > 0 and table.concat(list, "  ") or nil, color
end

-- One corner of the mark: two arms and a small diamond where they meet, all with a dark edge. x and y: -1 or 1, where it
-- sits. Adds its parts to a list; the light ones take the mark's colour.
local function corner(parent, x, y, pieces)
	local spot = Vector2.new((x + 1) / 2, (y + 1) / 2)
	local box = frame(parent, { AnchorPoint = spot, Position = UDim2.fromScale(spot.X, spot.Y), Size = UDim2.fromScale(0.27, 0.2), BackgroundTransparency = 1 })
	for layer, grow in { EDGE, 0 } do
		local color = layer == 1 and INK or WHITE
		local flat = frame(box, { AnchorPoint = spot, Position = UDim2.new(spot.X, x * grow, spot.Y, y * grow), Size = UDim2.new(1, grow * 2, 0, THICK + grow * 2), BackgroundColor3 = color, ZIndex = layer })
		local tall = frame(box, { AnchorPoint = spot, Position = UDim2.new(spot.X, x * grow, spot.Y, y * grow), Size = UDim2.new(0, THICK + grow * 2, 1, grow * 2), BackgroundColor3 = color, ZIndex = layer })
		local gem = frame(box, { AnchorPoint = CENTER, Position = UDim2.new(spot.X, -x * THICK / 2, spot.Y, -y * THICK / 2), Size = UDim2.fromOffset(GEM + grow * 2, GEM + grow * 2), Rotation = 45, BackgroundColor3 = color, ZIndex = layer + 2 })
		for _, piece in { flat, tall, gem } do table.insert(pieces, piece) end
	end
end

-- holder: a frame that stays on them, as big as the mark is to be. Whoever made it hides it, too.
function TargetMark.new(holder, isEnemy)
	local self = setmetatable({ holder = holder, isEnemy = isEnemy, pieces = {}, shown = false }, TargetMark)
	local body = frame(holder, { AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	self.size, self.body = UIKit.new("UIScale", {}, body), body
	local breath = frame(body, { AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	Ambience.breathe(breath, 0.6, { Size = UDim2.fromScale(0.98, 0.98) })
	for x = -1, 1, 2 do
		for y = -1, 1, 2 do corner(breath, x, y, self.pieces) end
	end
	self.tag = UIKit.label(holder, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(60, 25), FontFace = UIKit.BOLD, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Center, BackgroundColor3 = INK, BackgroundTransparency = 0.15, ZIndex = 5 })
	UIKit.round(self.tag)
	self.edge = UIKit.stroke(self.tag, WHITE, 1.5)
	return self
end

-- seen: what the forecast says about them. main: the move is aimed right at them. tone: the colour of the move. Allies who
-- are all reached at once only get a tag.
function TargetMark:show(seen, main, tone)
	local text, color = words(seen)
	local side = tone:Lerp(WHITE, 0.15)
	self.body.Visible = self.isEnemy or main
	for _, piece in self.pieces do
		if piece.BackgroundColor3 ~= INK then piece.BackgroundColor3 = side end
		piece.BackgroundTransparency = main and 0 or 0.4
	end
	self.says = text ~= nil
	if text then
		self.tag.Text, self.tag.TextColor3 = text, seen.falls and INK or color
		self.tag.BackgroundColor3, self.tag.BackgroundTransparency = seen.falls and GOLD or INK, seen.falls and 0 or 0.15 -- gold: this would finish them
		self.tag.Size = UDim2.fromOffset(#text * self.tag.TextSize * 0.6 + 22, self.tag.TextSize + 8)
		self.edge.Color = seen.falls and WHITE or side
	end
	if not self.shown or main ~= self.main then
		self.size.Scale, self.body.Rotation = WIDER, main and TURN or 0
		tween(self.size, CATCH, { Scale = main and 1 or 0.88 })
		tween(self.body, CATCH, { Rotation = 0 })
	end
	self.shown, self.main = true, main
end

-- Where the tag hangs: so many pixels below the mark's middle.
function TargetMark:hang(down)
	self.tag.Position, self.tag.Visible = UDim2.new(0.5, 0, 0.5, down), self.says
end

function TargetMark:hide() self.shown = false end

return TargetMark
