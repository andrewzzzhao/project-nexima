-- What has happened to somebody, in a word: a sign flies to them from whoever has done it, opens above their head, and closes again.
-- Everybody has one word at a time and the signs of the others beside it, and all of them end with the next cut.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Room = require(script.Parent.Room)
local UIKit = require(script.Parent.UIKit)

local Words = {}
Words.__index = Words

local image, frame = UIKit.image, UIKit.frame
local INK, WHITE = UIKit.INK, UIKit.WHITE
local CENTER = Vector2.new(0.5, 0.5)

local TALL, LETTERS = 32, 18 -- pixels
local FLY, OPEN, STAY, GO = 0.22, 0.12, 0.6, 0.14 -- seconds
local BOW = 46 -- how high a sign flies above the straight way, in pixels
local EDGE = 0.07 -- the share of the picture that stays free all around

-- root: the frame that fills the screen
function Words.new(root) return setmetatable({ root = root, list = {} }, Words) end

-- what: target (an id), text (nil: only the sign), sign (a picture), turned (it is upside down), color, from (a place in the world, or
-- nil if it comes from themselves), over() (the place above their head)
function Words:add(what)
	local wide = what.text and utf8.len(what.text) * LETTERS * 0.6 + 14 or 0
	local holder = frame(self.root, { Name = "Word", AnchorPoint = CENTER, Size = UDim2.fromOffset(TALL, TALL), BackgroundColor3 = INK, BackgroundTransparency = 0.18, ClipsDescendants = true, ZIndex = 7, Visible = false })
	UIKit.round(holder)
	UIKit.stroke(holder, what.color, 2, 0.1)
	image(holder, { Image = what.sign, ImageColor3 = what.color, Rotation = what.turned and 180 or 0, AnchorPoint = CENTER, Position = UDim2.new(0, TALL / 2, 0.5, 0), Size = UDim2.fromOffset(TALL * 0.68, TALL * 0.68) })
	if what.text then UIKit.label(holder, { Text = what.text, FontFace = UIKit.BOLD, TextSize = LETTERS, TextColor3 = what.color:Lerp(WHITE, 0.45), Position = UDim2.fromOffset(TALL + 1, 0), Size = UDim2.new(0, wide, 1, -1) }) end
	local tail = what.from and image(self.root, { Name = "Tail", Image = Images.streak, ImageColor3 = what.color, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Size = UDim2.fromOffset(0, TALL * 0.7), ZIndex = 6, Visible = false })
	table.insert(self.list, {
		target = what.target, holder = holder, tail = tail, scale = UIKit.new("UIScale", {}, holder), from = what.from, over = what.over,
		wide = wide, flight = what.from and FLY or 0, born = os.clock(),
	})
end

function Words:_drop(i)
	local word = table.remove(self.list, i)
	word.holder:Destroy()
	if word.tail then word.tail:Destroy() end
end

-- Call it in every frame. cut: the camera has jumped to another view. boxes(): what they should not lie on
function Words:update(camera, scale, cut, boxes)
	local now, screen = os.clock(), camera.ViewportSize / scale
	for i = #self.list, 1, -1 do
		local word = self.list[i]
		if (cut and word.seen) or now - word.born >= word.flight + OPEN + STAY + GO then self:_drop(i) end
	end
	local taken
	for i = #self.list, 1, -1 do
		local word = self.list[i]
		local size = Vector2.new(TALL + word.wide, TALL)
		local head = Room.see(camera, scale, word.over())
		if not word.seen then
			if head ~= Room.inside(head, Vector2.zero, screen, 0) then -- nobody sees them
				self:_drop(i)
				continue
			end
			word.seen = true
			if not taken then
				taken = boxes()
				for _, other in self.list do
					if other.rest then table.insert(taken, { at = other.at, size = other.size }) end
				end
			end
			local above = Room.inside(head - Vector2.new(0, TALL * 0.7), size, screen, EDGE)
			word.rest, word.size = Room.free(above, size, taken, screen, EDGE) - head, size
			table.insert(taken, { at = head + word.rest, size = size })
			word.start = word.from and Room.inside(Room.see(camera, scale, word.from), Vector2.new(TALL, TALL), screen, 0.02)
		end
		word.at = Room.inside(head + word.rest, size, screen, EDGE * 0.5)
		local age = now - word.born
		local fly = word.flight > 0 and math.min(1, age / word.flight) or 1
		local open = math.clamp((age - word.flight) / OPEN, 0, 1)
		local close = math.clamp((age - word.flight - OPEN - STAY) / GO, 0, 1)
		local spot, wide = word.at, word.wide * (1 - (1 - open) ^ 3) * (1 - math.min(1, close * 1.6) ^ 2)
		if fly < 1 then
			local eased = fly * fly * (3 - 2 * fly)
			spot = word.start:Lerp(word.at, eased) - Vector2.new(0, BOW * math.sin(math.pi * eased))
			local way = spot - (word.last or word.start)
			word.last = spot
			local long = math.min(150, way.Magnitude * 5)
			word.tail.Visible = way.Magnitude > 1
			if word.tail.Visible then
				local behind = spot - way.Unit * long / 2
				word.tail.Size, word.tail.Rotation = UDim2.fromOffset(long, TALL * 0.7), math.deg(math.atan2(way.Y, way.X))
				word.tail.Position = UDim2.fromOffset(behind.X, behind.Y)
			end
		elseif word.tail then
			word.tail.Visible = false
		end
		word.holder.Size = UDim2.fromOffset(TALL + wide, TALL)
		word.holder.Position = UDim2.fromOffset(spot.X, spot.Y + close * TALL * 0.8)
		word.scale.Scale = (fly < 1 and 0.75 or 1 + 0.35 * math.max(0, 1 - (age - word.flight) / 0.16)) * (1 - math.max(0, close * 2 - 1) ^ 2)
		word.holder.Visible, word.laid = word.laid == true, true -- not in its first picture, which would still show it in the corner
	end
end

return Words
