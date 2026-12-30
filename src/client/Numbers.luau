-- The numbers of a battle. They burst out of whatever is hit, almost twice as large as they stay, jump aside in the direction of the
-- blow, fall back a little, drift upwards and shrink away. What does somebody good rises from them calmly instead. No number lies on a
-- face or on another number, and all of them stay well inside of the picture.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Room = require(script.Parent.Room)
local UIKit = require(script.Parent.UIKit)

local Numbers = {}
Numbers.__index = Numbers

local new, tween, image, frame = UIKit.new, UIKit.tween, UIKit.image, UIKit.frame
local INK, WHITE = UIKit.INK, UIKit.WHITE
local CENTER, MIDDLE = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)

local SIZE = 0.07 -- of the letters, as a share of the picture's height. A digit with its edge is two thirds of that
local BURST, FALL = 1.8, 0.08 -- how much larger they begin, and how many seconds it takes until they have their size
local HOP, HIGH = 0.22, 0.034 -- seconds that they jump, and how high, as a share of the picture's height
local STAY, GO = 0.5, 0.12 -- seconds that one can read them then, and in which they shrink away
local DRIFT = 0.04 -- how far they go up meanwhile, as a share of the picture's height
local EDGE = 0.1 -- the share of the picture that stays free all around
local YOUNG = 0.25 -- nobody has read a number that is younger than this: it goes along into the next picture
local JOLT = 0.012 -- how far a critical one is thrown to the side, as a share of the picture's height
local BESIDE = 1.1 -- studs from the middle of somebody to a number that stands beside them
local WAYS = { 56, 24, 84, 40 } -- degrees above the level at which one after the other leaves the same wound
local ASIDE = { 0, -28, 28, -56, 50, 76, -84, 104, 132, 160 } -- how many degrees they turn away from there if something is in their way
local FURTHER = { 1, 1.5, 2.1 }
local APART = 1 -- how much room is between two of them, both sides together, as a share of their height

-- root: the frame that fills the screen
function Numbers.new(root) return setmetatable({ root = root, list = {} }, Numbers) end

local function square(size) return UDim2.fromOffset(size, size) end

-- The sign of what somebody is weak to breaks in two behind a number: it is higher than the number, and its halves fall away from
-- each other.
local function crack(parent, picture, color, size)
	for side = -1, 1, 2 do
		local here, gone = side < 0 and 0 or 1, side < 0 and 1 or 0
		local function half(properties) -- cut along a slanted line
			properties.Image, properties.AnchorPoint, properties.Position = picture, CENTER, properties.Position or MIDDLE
			local thing = image(properties.Parent, properties)
			new("UIGradient", { Rotation = 24, Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, here), NumberSequenceKeypoint.new(0.499, here), NumberSequenceKeypoint.new(0.501, gone), NumberSequenceKeypoint.new(1, gone),
			}) }, thing)
			return thing
		end
		local piece = frame(parent, { AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0.5, -size * 0.12), Size = square(size), BackgroundTransparency = 1 })
		local dark = half({ Parent = piece, ImageColor3 = INK, ImageTransparency = 0.25, Size = UDim2.fromScale(1.16, 1.16) })
		local sign = half({ Parent = piece, ImageColor3 = WHITE, Size = UDim2.fromScale(1, 1), ZIndex = 2 })
		tween(sign, 0.12, { ImageColor3 = color }, Enum.EasingStyle.Quad)
		tween(piece, 0.42, { Position = UDim2.new(0.5, side * size * 0.36, 0.5, size * 0.1), Rotation = side * 26 }, Enum.EasingStyle.Quint, nil, 0.07)
		for _, thing in { dark, sign } do tween(thing, 0.16, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, nil, 0.36) end
	end
end

-- what: place (in the world), text, color, size (1 is usual), side (1: the blow goes to the right of the screen, or -1), shade (the
-- colour that the letters have at their feet), rim (that of a second, light line around them), sign (a picture before them), weak (the picture
-- that breaks behind them), hard (a critical blow), calm (they rise), above (the blow is a sight of its own: they jump out over the
-- heads, and the picture behind them is small), beside (calm ones that stand at the side of somebody, as high as their chest)
function Numbers:add(what)
	local screen = self.root.Size
	local tall = math.min(screen.Y.Offset, screen.X.Offset * 9 / 16)
	local size, letters = math.floor(tall * SIZE * (what.size or 1)), utf8.len(what.text)
	local sign = what.sign and size * 0.86 or 0
	local wide = letters * size * 0.6 + size * 0.16
	local tilt = what.calm and -3 or -(what.side or 1) * math.random(4, 7) -- up to where they go
	local lean = math.abs(math.sin(math.rad(tilt)))
	-- What lights or darkens the picture behind a number never lies on the letters of another one
	local layers = {}
	for i, zindex in { 4, 6 } do
		local holder = frame(self.root, { Name = "Number", AnchorPoint = CENTER, Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, ZIndex = zindex, Visible = false })
		local body = frame(holder, { AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.fromOffset(wide + sign, size), BackgroundTransparency = 1 })
		layers[i] = { holder = holder, body = body, scale = new("UIScale", { Scale = 0 }, body) }
	end
	local back, body = layers[1].body, layers[2].body
	image(back, { Image = Images.glow, ImageColor3 = INK, ImageTransparency = 0.5, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.new(1.3, size * 0.8, 2, 0), ZIndex = 0 })
	if what.weak then crack(back, what.weak, what.color, size * (what.above and 1.6 or 2.5)) end
	if what.hard then
		local flash = image(back, { Image = Images.sparkle, ImageColor3 = what.color, AnchorPoint = CENTER, Position = MIDDLE, Size = square(size * 2), Rotation = 20, ZIndex = 1 })
		tween(flash, 0.22, { Size = square(size * 4.4), Rotation = 45, ImageTransparency = 1 }, Enum.EasingStyle.Quad)
	end
	local edge = math.max(2.5, size * 0.07)
	local function text(color, line, thick, zindex)
		local item = UIKit.label(body, { Text = what.text, FontFace = UIKit.TITLE, TextSize = size, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(sign, 0), Size = UDim2.new(1, -sign, 1, 0), Rotation = tilt, ZIndex = zindex })
		new("UIStroke", { Color = line, Thickness = thick }, item)
		return item
	end
	if what.rim then -- outside of the dark line: within it, it would fill the holes of an 8
		text(INK, INK, edge * 2.4, 2)
		text(what.rim, what.rim, edge * 1.9, 2)
	end
	local front = text(WHITE, INK, edge, 3)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.42, WHITE), ColorSequenceKeypoint.new(0.8, what.shade or WHITE), ColorSequenceKeypoint.new(1, what.shade or WHITE) }) }, front)
	tween(front, 0.14, { TextColor3 = what.color }, Enum.EasingStyle.Quad, nil, 0.03) -- out of white heat
	if what.sign then image(body, { Image = what.sign, ImageColor3 = what.color, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, sign * 0.12), Size = square(sign), Rotation = tilt, ZIndex = 3 }) end

	local told = 0 -- how many the same one has got just now
	for _, other in self.list do
		if other.target == what.target then told += 1 end
	end
	table.insert(self.list, {
		layers = layers, holder = layers[2].holder, target = what.target, place = what.place, calm = what.calm, hard = what.hard, beside = what.beside,
		side = what.side or 1, way = what.above and told == 0 and 90 or WAYS[told % #WAYS + 1], born = os.clock(), life = HOP + STAY + GO + ((what.hard or what.calm) and 0.14 or 0),
		size = Vector2.new(wide + sign, size * 0.86 + wide * lean * 0.5), push = Vector2.zero,
	})
end

-- What the others keep clear of: a number, and half of its height around it
local function around(at, size) return { at = at, size = size + Vector2.new(size.Y, size.Y) * APART, cost = 2 } end

-- Where a number comes to rest, seen from its wound: beside it, where nothing else is.
local function rest(info, wound, stud, screen, tall, taken)
	if info.calm then
		local out = info.beside and Vector2.new(BESIDE * stud + info.size.X / 2, 0) or Vector2.new(0, -info.size.Y / 2)
		local goal = Room.inside(wound + out, info.size, screen, EDGE)
		return Room.free(goal, info.size, taken, screen, EDGE) - wound
	end
	local gap, best, least = math.clamp(stud * 0.8, tall * 0.02, tall * 0.07), nil, math.huge
	for _, turn in ASIDE do
		for i, far in FURTHER do
			local angle = math.rad(info.way + turn)
			local out = Vector2.new(math.cos(angle) * info.side, -math.sin(angle))
			local goal = wound + out * ((math.abs(out.X) * info.size.X + math.abs(out.Y) * info.size.Y) / 2 + gap) * far
			local spot = Room.inside(goal, info.size, screen, EDGE)
			local cost = Room.covered(spot, info.size, taken) * 400 + math.abs(turn) * 0.4 + (i - 1) * 24 + (spot - goal).Magnitude * 0.5
			if cost < least then best, least = spot - wound, cost end
		end
	end
	return best
end

-- What rises from friends who stand close together in the picture makes one row above them, and no pile.
local function row(list, screen, taken)
	local wide, middle, high = 0, 0, math.huge
	for _, one in list do
		wide += one.info.size.X
		middle += one.at.X / #list
		high = math.min(high, one.at.Y)
	end
	local size = Vector2.new(wide, list[1].info.size.Y)
	local at = Room.free(Room.inside(Vector2.new(middle, high - size.Y / 2), size, screen, EDGE), size, taken, screen, EDGE)
	local x = at.X - wide / 2
	for _, one in list do
		one.info.rest = Vector2.new(x + one.info.size.X / 2, at.Y) - one.at
		x += one.info.size.X
		table.insert(taken, { at = one.at + one.info.rest, size = one.info.size, cost = 2 })
	end
end

local function rows(list, camera, scale, screen, taken)
	local rising, near = {}, {}
	for _, info in list do
		if info.calm and not info.beside and not info.rest then table.insert(rising, { info = info, at = Room.see(camera, scale, info.place) }) end
	end
	table.sort(rising, function(one, other) return one.at.X < other.at.X end)
	for i, one in rising do
		table.insert(near, one)
		local other = rising[i + 1]
		if other and other.at.X - one.at.X < (one.info.size.X + other.info.size.X) / 2 and math.abs(other.at.Y - one.at.Y) < 2 * one.info.size.Y then continue end
		if #near > 1 then row(near, screen, taken) end
		near = {}
	end
end

-- All of them go now, but one that is still young can be read first.
function Numbers:hush()
	for _, info in self.list do info.life = math.min(info.life, math.max(os.clock() - info.born, HOP + YOUNG) + GO) end
end

-- Call it in every frame. cut: the camera has jumped to another view. boxes(): what no number should lie on
function Numbers:update(camera, scale, cut, boxes)
	local now, screen = os.clock(), camera.ViewportSize / scale
	for i = #self.list, 1, -1 do
		local info = self.list[i]
		local age = now - info.born
		if cut and age <= YOUNG then
			info.rest, info.push = nil, Vector2.zero
			local at = Room.see(camera, scale, info.place)
			if at ~= Room.inside(at, Vector2.zero, screen, 0) then age = info.life end -- whoever is hit isn't in the new picture
		end
		if age >= info.life or cut and age > YOUNG then
			table.remove(self.list, i)
			for _, layer in info.layers do layer.holder:Destroy() end
		end
	end
	if #self.list == 0 then return end

	local tall, taken, placed, fresh = math.min(screen.Y, screen.X * 9 / 16), nil, {}, false
	for _, info in self.list do fresh = fresh or not info.rest end
	if fresh then
		taken = boxes()
		for _, info in self.list do
			if info.rest then table.insert(taken, around(info.at, info.size)) end
		end
		rows(self.list, camera, scale, screen, taken)
	end
	for _, info in self.list do
		local wound, stud = Room.see(camera, scale, info.place)
		if not info.rest then
			info.rest = rest(info, wound, stud, screen, tall, taken)
			table.insert(taken, around(wound + info.rest, info.size))
		end
		local age = now - info.born
		local left = info.life - age
		local hop = math.min(1, age / HOP)
		local rise = 1 - (1 - math.clamp((age - HOP * 0.7) / (info.life - HOP * 0.7), 0, 1)) ^ 2
		local spot, size
		if info.calm then
			spot = wound + info.rest - Vector2.new(0, tall * DRIFT * 1.3 * rise)
			size = age < 0.12 and 0.4 + 0.72 * (age / 0.12) or 1 + 0.12 * math.max(0, 1 - (age - 0.12) / 0.1)
		else
			local jolt = info.hard and math.sin(age * 85) * math.exp(-age * 12) * tall * JOLT or 0
			spot = wound + info.rest * (1 - (1 - hop) ^ 3) - Vector2.new(-jolt - info.side * tall * DRIFT * 0.5 * rise, tall * (HIGH * math.sin(math.pi * hop) + DRIFT * rise))
			size = age < FALL and BURST + (0.93 - BURST) * (age / FALL) or 1 - 0.07 * math.max(0, 1 - (age - FALL) / 0.06)
		end
		spot = Room.inside(spot + info.push, info.size, screen, EDGE)
		info.at = Room.free(spot, info.size, placed, screen, EDGE)
		info.push += info.at - spot
		table.insert(placed, info)
		for _, layer in info.layers do
			layer.scale.Scale = left < GO and size * (1 - (1 - left / GO) ^ 2) or size
			layer.holder.Position = UDim2.fromOffset(info.at.X, info.at.Y)
			layer.holder.Visible = true
		end
	end
end

return Numbers
