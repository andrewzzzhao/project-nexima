--[[
What a wish gave, on cards in front of the fountain at night. They fly in like a hand of cards with their backs up, spread
out and turn over one after another: things first, then heroes, and after a small pause the best one.
]]
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Data = ReplicatedStorage.Shared.Data
local Characters = require(Data.Characters)
local Colors = require(Data.Colors)
local Images = require(Data.Images)
local Items = require(Data.Items)
local Wishes = require(Data.Wishes)
local Ambience = require(script.Parent.Ambience)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local UIKit = require(script.Parent.UIKit)
local World = require(script.Parent.World)

local new, label, image, frame, tween = UIKit.new, UIKit.label, UIKit.image, UIKit.frame, UIKit.tween
local WHITE, INK, GOLD = UIKit.WHITE, UIKit.INK, UIKit.GOLD
local CENTER, MIDDLE = Vector2.new(0.5, 0.5), Enum.TextXAlignment.Center
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local random = Random.new()

local CARD, GAP, PER_ROW = Vector2.new(196, 224), 14, 5
local FAN, SPREAD, LATER = 0.26, 0.24, 0.012 -- seconds: until they are a fan, from there to their places, and between two cards
local TURN, NEXT, RARE, PAUSE = 0.18, 0.05, 0.09, 0.24 -- seconds: to turn over, between two things or two heroes, before the best
local RADIUS, ANGLE = 620, 6.6 -- of the fan, and the degrees between two of its cards
local SMALL = 0.8 -- how big they are in the fan
local GOLDEN = { Color3.fromRGB(255, 240, 190), Color3.fromRGB(240, 172, 74) }
local BLUISH = { Color3.fromRGB(214, 240, 255), Color3.fromRGB(110, 184, 250) }

local point, colorPoint = NumberSequenceKeypoint.new, ColorSequenceKeypoint.new

-- From 0 to 1 between two moments, fast at first.
local function eased(time, from, seconds)
	local left = 1 - math.clamp((time - from) / seconds, 0, 1)
	return 1 - left * left * left
end

---- The cards. Whatever is on them gets as narrow as they do while they turn, so its width is a share of theirs.

local function backOf(body)
	local back = frame(body, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE })
	UIKit.round(back, 14)
	new("UIGradient", { Rotation = 65, Color = ColorSequence.new(Color3.fromRGB(44, 58, 150), Color3.fromRGB(20, 20, 62)) }, back)
	local inner = frame(back, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.88, 0.895), BackgroundTransparency = 1 })
	UIKit.round(inner, 9)
	UIKit.stroke(inner, GOLD, 1.5, 0.45)
	image(back, { Image = Images.sigil, ImageColor3 = GOLD, ImageTransparency = 0.15, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.78, 0.78 * CARD.X / CARD.Y) })
	return back
end

-- A small ribbon with folded ends, across the lower edge of a portrait.
local function ribbon(parent, text, colors)
	local holder = frame(parent, { AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 1, -67), Size = UDim2.fromOffset(150, 24), BackgroundTransparency = 1, ZIndex = 5 })
	for side = -1, 1, 2 do
		frame(holder, { AnchorPoint = CENTER, Position = UDim2.new(0.5, side * 72, 0.5, 6), Size = UDim2.fromOffset(26, 22), BackgroundColor3 = colors[2]:Lerp(INK, 0.45) })
	end
	local band = frame(holder, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 142, 1, 0), BackgroundColor3 = WHITE, ZIndex = 2 })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(colors[1], colors[2]) }, band)
	label(band, { Text = text, FontFace = UIKit.BOLD, TextSize = 14, TextColor3 = INK, TextXAlignment = MIDDLE, Size = UDim2.fromScale(1, 1) })
	return holder
end

local function faceOf(body, result, color)
	local def = Characters[result.id] or Items[result.id]
	local isHero = result.kind == "Character"
	local face = frame(body, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, Visible = false })
	UIKit.round(face, 14)
	local top, foot = color:Lerp(INK, 0.8), color:Lerp(INK, result.rarity >= 4 and 0.1 or 0.42)
	if isHero then top = Colors(def).deep:Lerp(INK, 0.5) end
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ colorPoint(0, top), colorPoint(0.55, top:Lerp(foot, 0.45)), colorPoint(1, foot) }) }, face)
	image(face, { Image = Images.glow, ImageColor3 = isHero and Colors(def).color or color, ImageTransparency = 0.25, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromScale(1.2, 1.05) })
	if isHero then
		local portrait = image(face, { Image = Images.portraits[result.id], ScaleType = Enum.ScaleType.Stretch, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.79), Size = UDim2.fromScale(0.98, 0.98 * CARD.X / CARD.Y) })
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ point(0, 0), point(0.88, 0), point(1, 0.7) }) }, portrait)
	elseif Images.things[result.id] then
		image(face, { Image = Images.things[result.id], ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.385), Size = UDim2.fromScale(0.82, 0.82 * CARD.X / CARD.Y) })
	else -- its sign on a cut stone
		local stone = frame(face, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.385), Size = UDim2.fromOffset(84, 84), Rotation = 45, BackgroundColor3 = WHITE })
		UIKit.round(stone, 12)
		UIKit.stroke(stone, color:Lerp(WHITE, 0.6), 2, 0.1)
		new("UIGradient", { Rotation = 45, Color = ColorSequence.new({ colorPoint(0, color:Lerp(WHITE, 0.55)), colorPoint(0.5, color:Lerp(INK, 0.1)), colorPoint(0.501, color:Lerp(INK, 0.35)), colorPoint(1, color:Lerp(INK, 0.6)) }) }, stone)
		for step, tint in { INK, WHITE } do
			image(face, { Image = Images[def.image], ImageColor3 = tint, ImageTransparency = step == 1 and 0.55 or 0, AnchorPoint = CENTER, Position = UDim2.new(0.5, 4 - step * 2, 0.385, 6 - step * 3), Size = UDim2.fromOffset(74, 74), ZIndex = 1 + step })
		end
	end

	-- The name and the stars, on a dark end that rises when the card has turned
	local below = frame(face, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 74), BackgroundColor3 = INK, ZIndex = 4 })
	UIKit.round(below, 14)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ point(0, 1), point(0.3, 0.3), point(1, 0.12) }) }, below)
	label(below, { Text = def.name, FontFace = UIKit.BOLD, TextSize = 18, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 22), ZIndex = 5 })
	UIKit.stars(below, result.rarity, 17, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 47), ZIndex = 5 })
	local note
	if result.gems then
		note = ribbon(face, `+{result.gems} Gems`, BLUISH)
	elseif isHero then
		note = ribbon(face, result.copies == 1 and "New hero" or `Awakening {result.copies - 1}`, GOLDEN)
	end
	return face, below, note
end

-- Soft light behind the best card: rays that are all of a different length and don't stand evenly.
local function raysBehind(slot, color)
	local rays = {}
	for i = 1, 9 do
		local turn = i / 9 * 360 + random:NextNumber(-13, 13)
		local long, wide = random:NextNumber(150, 285), random:NextNumber(34, 84)
		local ray = image(slot, { Image = Images.streak, ImageColor3 = color:Lerp(WHITE, 0.25), ImageTransparency = 1, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Size = UDim2.fromOffset(long, wide), Rotation = turn + 180, ZIndex = 0 })
		rays[i] = { ray = ray, turn = math.rad(turn), long = long, clear = random:NextNumber(0.25, 0.6), pace = random:NextNumber(0.7, 1.6) }
	end
	return function(time, strength)
		for i, info in rays do
			local reach = info.long * (0.5 + 0.08 * math.sin(time * info.pace + i)) + 40
			info.ray.Position = UDim2.new(0.5, math.cos(info.turn) * reach, 0.5, math.sin(info.turn) * reach)
			info.ray.ImageTransparency = 1 - (1 - info.clear) * strength * (0.75 + 0.25 * math.sin(time * info.pace * 1.7 + i * 2))
		end
	end
end

-- One card. home is where it belongs, seen from the middle of the page, and lean where it is in the fan, from -1 to 1. Returns the
-- function that puts it where it is at a time.
local function newCard(page, result, best, info)
	local color = Wishes.colors[result.rarity]
	local slot = frame(page, { AnchorPoint = CENTER, Size = UDim2.fromOffset(CARD.X, CARD.Y), BackgroundTransparency = 1, ZIndex = best and 1 or 2 })
	local halo = image(slot, { Image = Images.glow, ImageColor3 = color, ImageTransparency = 1, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(2, 1.9), ZIndex = 0 })
	local rays = best and result.rarity >= 4 and raysBehind(slot, color)
	local body = frame(slot, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true })
	UIKit.round(body, 14)
	local rim = UIKit.stroke(body, GOLD, 2, 0.15)
	local back = backOf(body)
	local face, below, note = faceOf(body, result, color)
	local turned = false

	local function open()
		turned = true
		back.Visible, face.Visible = false, true
		rim.Color, rim.Thickness = color:Lerp(WHITE, 0.2), result.rarity >= 4 and 3 or 2
		UIKit.glide(below, 0, 60)
		if note then
			local scale = new("UIScale", { Scale = 0 }, note)
			tween(scale, 0.3, { Scale = 1 }, STYLE.Back, nil, 0.08)
		end
		halo.ImageTransparency = result.rarity >= 4 and 0.05 or 0.5
		tween(halo, 0.6, { ImageTransparency = result.rarity >= 4 and 0.5 or 1 })
		Audio.play("wish.card", 0.8 + 0.1 * result.rarity)
		if result.rarity < 4 then return end
		Audio.play(best and "wish.all" or "wish.rare")
		local shine = frame(face, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 8 })
		UIKit.round(shine, 14)
		local light = new("UIGradient", { Rotation = 22, Offset = Vector2.new(-0.9, 0), Transparency = NumberSequence.new({ point(0, 1), point(0.38, 1), point(0.5, 0.25), point(0.62, 1), point(1, 1) }) }, shine)
		tween(light, 0.55, { Offset = Vector2.new(0.9, 0) }, STYLE.Quad, DIRECTION.InOut, 0.06)
	end

	return function(time)
		local fan, spread = eased(time, info.leaves - FAN, FAN), eased(time, info.leaves, SPREAD)
		local angle = math.rad(info.lean)
		local fanned = Vector2.new(math.sin(angle) * RADIUS, RADIUS * (1 - math.cos(angle)) + 40)
		local place = Vector2.new(0, 620):Lerp(fanned, fan):Lerp(info.home, spread)
		local k = math.clamp((time - info.turns) / TURN, 0, 1)
		local size = (SMALL + (1 - SMALL) * spread) * (1 + 0.07 * math.sin(math.pi * k))
		slot.Position = UDim2.new(0.5, place.X, 0.5, place.Y - 14 * math.sin(math.pi * k))
		slot.Size = UDim2.fromOffset(CARD.X * size, CARD.Y * size)
		slot.Rotation = info.lean * fan * (1 - spread)
		if k >= 0.5 and not turned then open() end
		body.Size = UDim2.fromScale(math.max(0.02, math.abs(math.cos(math.pi * k))), 1)
		if rays then rays(time, eased(time, info.turns + TURN / 2, 0.5)) end
	end
end

-- Where every card belongs and when it does what. Returns that for each of them, and when all have turned.
local function plan(sorted)
	local count = #sorted
	local rows = math.ceil(count / PER_ROW)
	local list = {}
	for i = 1, count do
		local row = (i - 1) // PER_ROW
		local inRow = math.min(PER_ROW, count - row * PER_ROW)
		local home = Vector2.new(((i - 1) % PER_ROW - (inRow - 1) / 2) * (CARD.X + GAP), (row - (rows - 1) / 2) * (CARD.Y + GAP) + 8)
		list[i] = { home = home, lean = (i - (count + 1) / 2) * ANGLE, leaves = count == 1 and 0.02 or FAN + (i - 1) * LATER }
	end
	local time = list[1].leaves + SPREAD
	for _, heroes in { false, true } do
		for i = 2, count do
			if (sorted[i].rarity >= 4) == heroes then
				list[i].turns = time
				time += heroes and RARE or NEXT
			end
		end
	end
	list[1].turns = count == 1 and time or time + PAUSE
	return list, list[1].turns + TURN
end

---- What is around them

-- The fountain at night, out of focus, in the color of the best result. Returns the function that puts everything back.
local function night(best)
	World.dim(true, 0)
	World.setWater(best, 0, true)
	local blur = new("BlurEffect", { Name = "WishSummary", Size = 18 }, Lighting)
	CameraRig.pan({ Vector3.new(-17, 7, 38), Vector3.new(-3, 9.5, 0), 48 }, { Vector3.new(-6, 6, 35), Vector3.new(0, 9.5, 0), 48 }, 24, STYLE.Sine)
	return function()
		blur:Destroy()
		World.dim(false, 0)
	end
end

-- Lights that rise like drops of the fountain. Returns the function that moves them.
local function risingLights(parent, color)
	local lights = {}
	for i = 1, 18 do
		local size = random:NextNumber(10, 44)
		local light = image(parent, { Image = Images.glow, ImageColor3 = color:Lerp(WHITE, random:NextNumber(0.2, 0.7)), ImageTransparency = random:NextNumber(0.35, 0.7), AnchorPoint = CENTER, Size = UDim2.fromOffset(size, size) })
		lights[i] = { light = light, x = random:NextNumber(), y = random:NextNumber(), pace = random:NextNumber(0.03, 0.075) + size * 0.0008, sway = random:NextNumber(0.5, 1.3) }
	end
	return function(time)
		for i, info in lights do
			info.light.Position = UDim2.fromScale(info.x + 0.012 * math.sin(time * info.sway + i), 1.05 - (info.y + time * info.pace) % 1.1)
		end
	end
end

-- pressed() tells whether the player has clicked since it was last asked. The first click lets all cards turn at once, if they
-- haven't yet, and the next one leaves the page. Returns the function that takes it away.
return function(root, results, best, pressed)
	local bright = night(best)
	local sheet = frame(root, { Name = "Summary", Position = UDim2.fromOffset(-200, -60), Size = UDim2.new(1, 400, 1, 120), BackgroundColor3 = WHITE })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(INK, Color3.fromRGB(44, 34, 104)), Transparency = NumberSequence.new({ point(0, 0.12), point(0.5, 0.42), point(1, 0.16) }) }, sheet)
	image(sheet, { Image = Images.glow, ImageColor3 = Wishes.colors[best], ImageTransparency = 0.72, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(1.3, 1.4) })
	local rise = risingLights(sheet, Wishes.colors[best])
	local page = frame(sheet, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1044, 616), BackgroundTransparency = 1 })
	if UIKit.onPhone() then new("UIScale", { Scale = 0.9 }, page) end
	UIKit.outlined(label(page, { Text = "The fountain answers", FontFace = UIKit.TITLE, TextSize = 36, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(0, -2), Size = UDim2.new(1, 0, 0, 44) }))
	UIKit.ornament(page, UDim2.new(0.5, 0, 0, 22), 226, 150)

	local sorted = table.clone(results)
	table.sort(sorted, function(a, b)
		if a.rarity ~= b.rarity then return a.rarity > b.rarity end
		return a.id < b.id
	end)
	local grid = frame(page, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	if #sorted == 1 then new("UIScale", { Scale = 1.5 }, grid) end
	local list, ends = plan(sorted)
	local cards = {}
	for i, result in sorted do cards[i] = newCard(grid, result, i == 1, list[i]) end
	local press = ({ Touch = "Tap anywhere", Gamepad = "Press A" })[UserInputService.PreferredInput.Name] or "Click anywhere"
	local more = label(page, { Text = press .. " to continue", FontFace = UIKit.BOLD, TextSize = 16, TextTransparency = 1, TextXAlignment = MIDDLE, Position = UDim2.new(0, 0, 0.5, 274), Size = UDim2.new(1, 0, 0, 24) })
	Audio.play("wish.deal")

	pressed() -- what they have clicked before isn't meant for this
	local began, done = os.clock(), false
	while true do
		if pressed() then
			if done then break end
			began = math.min(began, os.clock() - ends)
		end
		local time = os.clock() - began
		for _, put in cards do put(time) end
		rise(time)
		if time >= ends and not done then
			done = true
			more.TextTransparency = 0.15
			Ambience.breathe(more, 0.9, { TextTransparency = 0.6 })
		end
		RunService.PreRender:Wait()
	end
	Audio.play("ui.confirm")
	return function()
		sheet:Destroy()
		bright()
	end
end
