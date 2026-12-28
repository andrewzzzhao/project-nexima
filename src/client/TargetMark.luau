-- The mark on someone whom the chosen move would reach: a ring with crystals that close in on them, and a tag with what
-- would happen to them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Ambience = require(script.Parent.Ambience)
local UIKit = require(script.Parent.UIKit)

local TargetMark = {}
TargetMark.__index = TargetMark

local tween, image = UIKit.tween, UIKit.image
local INK, GOLD, WHITE = UIKit.INK, UIKit.GOLD, UIKit.WHITE
local CENTER, MIDDLE = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
local FOE, FRIEND = Color3.fromRGB(255, 96, 104), Color3.fromRGB(150, 235, 255)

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

-- holder: a frame that stays on them, as big as the mark is to be. Whoever made it hides it, too.
function TargetMark.new(holder)
	local self = setmetatable({ holder = holder, crystals = {}, shown = false }, TargetMark)
	local body = UIKit.frame(holder, { AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	self.size = UIKit.new("UIScale", {}, body)
	self.ring = image(body, { Image = Images.ring, AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.fromScale(1, 1) })
	local turning = UIKit.frame(body, { AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	Ambience.spin(turning, 12)
	for i = 1, 4 do -- the picture stands on its short end, so its long one points at the middle after half a turn
		local way = Vector2.new(math.sin(i * math.pi / 2), -math.cos(i * math.pi / 2))
		local crystal = image(turning, { Image = Images.shard, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5 + way.X * 0.54, 0.5 + way.Y * 0.54), Size = UDim2.fromScale(0.2, 0.2), Rotation = i * 90 + 180 })
		Ambience.breathe(crystal, 0.55, { Position = UDim2.fromScale(0.5 + way.X * 0.45, 0.5 + way.Y * 0.45) })
		self.crystals[i] = crystal
	end
	self.tag = UIKit.label(holder, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(60, 25), FontFace = UIKit.BOLD, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Center, BackgroundColor3 = INK, BackgroundTransparency = 0.15, ZIndex = 2 })
	UIKit.round(self.tag)
	self.edge = UIKit.stroke(self.tag, FOE, 1.5)
	return self
end

-- seen: what the forecast says about them. main: the move is aimed right at them. isEnemy: they are on the other side.
-- Allies who are all reached at once only get a tag.
function TargetMark:show(seen, main, isEnemy)
	local text, color = words(seen)
	local side = isEnemy and FOE or FRIEND
	self.ring.Visible = isEnemy or main
	self.ring.ImageColor3, self.ring.ImageTransparency = side, main and 0 or 0.45
	for _, crystal in self.crystals do crystal.ImageColor3, crystal.Visible = side:Lerp(WHITE, 0.35), main end
	self.tag.Visible = text ~= nil
	if text then
		self.tag.Text, self.tag.TextColor3 = text, seen.falls and INK or color
		self.tag.BackgroundColor3, self.tag.BackgroundTransparency = seen.falls and GOLD or INK, seen.falls and 0 or 0.15 -- gold: this would finish them
		self.tag.Size = UDim2.fromOffset(#text * self.tag.TextSize * 0.6 + 22, self.tag.TextSize + 8)
		self.edge.Color = seen.falls and WHITE or side
	end
	if not self.shown or main ~= self.main then
		self.size.Scale = 1.7
		tween(self.size, 0.3, { Scale = main and 1 or 0.72 })
	end
	self.shown, self.main = true, main
end

-- The tag hangs at the lower end of the mark, but never further than room (in pixels) below its middle.
function TargetMark:hang(room)
	self.tag.Position = UDim2.new(0.5, 0, 0.5, math.min(self.holder.Size.Y.Offset / 2, room))
end

function TargetMark:hide() self.shown = false end

return TargetMark
