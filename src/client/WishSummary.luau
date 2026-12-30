--[[
What a wish gave, on cards in front of the fountain at night. They fly in like a hand of cards with their backs up and spread
out. Things turn over first, all at once, then one 4-star hero after another. A 5-star hero comes last: the card trembles, light
shines out from under its edge, and then it turns. It is larger than the others, and gold dust goes on rising behind it, while
light runs over all heroes now and then. If there is only one card, it is large, and beside it is what one wants to know.
]]
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Data = ReplicatedStorage.Shared.Data
local Characters = require(Data.Characters)
local Colors = require(Data.Colors)
local Images = require(Data.Images)
local Items = require(Data.Items)
local Wishes = require(Data.Wishes)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local ScreenFx = require(script.Parent.ScreenFx)
local UIKit = require(script.Parent.UIKit)
local WishCard = require(script.Parent.WishCard)
local World = require(script.Parent.World)

local new, label, image, frame, tween = UIKit.new, UIKit.label, UIKit.image, UIKit.frame, UIKit.tween
local WHITE, INK, GOLD = UIKit.WHITE, UIKit.INK, UIKit.GOLD
local CENTER, MIDDLE = Vector2.new(0.5, 0.5), Enum.TextXAlignment.Center
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local random = Random.new()

local CARD, GAP, PER_ROW = Vector2.new(236, 272), 12, 5
local ALONE = 1.5 -- how much larger a card is that has the page for itself
local GREAT, USUAL = 1.09, 0.93 -- how large 5-star cards are, and all others. Any larger, and they reach into the other row
local AGAIN, SWEEP, LAG = 1.5, 0.6, 0.0003 -- seconds: how often light runs over the heroes, for how long, and how much later a pixel further on
local FAN, SPREAD, LATER = 0.26, 0.24, 0.012 -- seconds: until they are a fan, from there to their places, and between two cards
local TURN, THINGS, EACH, PAUSE = 0.18, 0.3, 0.12, 0.2 -- seconds: to turn over, for all things, between two heroes, and before the next kind
local TREMBLE, LINGER = 0.34, 0.4 -- seconds: how long a 5-star card trembles, and one looks at it before the next one does
local RADIUS, ANGLE = 660, 6.6 -- of the fan, and the degrees between two of its cards
local SMALL = 0.8 -- how big they are in the fan
local GOLDEN, BLUISH = Color3.fromRGB(255, 232, 164), Color3.fromRGB(176, 220, 255) -- of the tags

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

-- A tag in the upper corner, where it hides nothing of a face.
local function tagOn(parent, text, color)
	local tag = label(parent, { Text = text, FontFace = UIKit.BOLD, TextSize = 16, TextColor3 = INK, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(-10, 14), Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 0, BackgroundColor3 = color, ZIndex = 6 })
	UIKit.round(tag, 9)
	UIKit.stroke(tag, INK, 2, 0.45)
	new("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 14) }, tag)
	return tag
end

local function faceOf(body, result, color)
	local def = Characters[result.id] or Items[result.id]
	local isHero = result.kind == "Character"
	local face = frame(body, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, Visible = false })
	UIKit.round(face, 14)
	local top, foot = color:Lerp(INK, 0.83), color:Lerp(INK, result.rarity >= 4 and 0.1 or 0.51) -- things stay in the dark a little, so that the heroes shine
	local tone = Color3.new(0.85, 0.85, 0.85)
	if isHero then top = Colors(def).deep:Lerp(INK, 0.5) end
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ colorPoint(0, top), colorPoint(0.55, top:Lerp(foot, 0.45)), colorPoint(1, foot) }) }, face)
	image(face, { Image = Images.glow, ImageColor3 = isHero and Colors(def).color or color, ImageTransparency = 0.25, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromScale(1.2, 1.05) })
	if isHero then
		local portrait = image(face, { Image = Images.portraits[result.id], ScaleType = Enum.ScaleType.Stretch, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.86), Size = UDim2.fromScale(0.98, 0.98 * CARD.X / CARD.Y) })
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ point(0, 0), point(0.88, 0), point(1, 0.7) }) }, portrait)
	elseif Images.things[result.id] then
		image(face, { Image = Images.things[result.id], ImageColor3 = tone, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.385), Size = UDim2.fromScale(0.82, 0.82 * CARD.X / CARD.Y) })
	else -- its sign on a cut stone
		local stone = frame(face, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.385), Size = UDim2.fromOffset(100, 100), Rotation = 45, BackgroundColor3 = WHITE })
		UIKit.round(stone, 12)
		UIKit.stroke(stone, color:Lerp(WHITE, 0.6), 2, 0.1)
		new("UIGradient", { Rotation = 45, Color = ColorSequence.new({ colorPoint(0, color:Lerp(WHITE, 0.55)), colorPoint(0.5, color:Lerp(INK, 0.1)), colorPoint(0.501, color:Lerp(INK, 0.35)), colorPoint(1, color:Lerp(INK, 0.6)) }) }, stone)
		for step, tint in { INK, WHITE } do
			image(face, { Image = Images[def.image], ImageColor3 = tint, ImageTransparency = step == 1 and 0.55 or 0, AnchorPoint = CENTER, Position = UDim2.new(0.5, 4 - step * 2, 0.385, 6 - step * 3), Size = UDim2.fromOffset(88, 88), ZIndex = 1 + step })
		end
	end

	-- The name and the stars, on a dark end that rises when the card has turned. Words can't be squeezed like pictures, so they aren't
	-- there before
	local below = frame(face, { Visible = false, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 86), BackgroundColor3 = INK, ZIndex = 4 })
	UIKit.round(below, 14)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ point(0, 1), point(0.3, 0.3), point(1, 0.12) }) }, below)
	label(below, { Text = def.name, FontFace = UIKit.BOLD, TextSize = 21, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 0, 26), ZIndex = 5 })
	UIKit.stars(below, result.rarity, 20, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 54), ZIndex = 5 })
	local note
	if result.gems then
		note = tagOn(face, `+{result.gems} Gems`, BLUISH)
	elseif isHero then
		note = tagOn(face, result.copies == 1 and "New hero" or `Awakening {result.copies - 1}`, GOLDEN)
	end
	if note then note.Visible = false end
	return face, below, note
end

-- Gold dust that rises behind a card, and looks out at its sides and above it.
local function dustBehind(slot, color)
	local bits = {}
	for i = 1, 16 do
		local size = random:NextNumber(7, 18)
		bits[i] = { x = (i % 2 == 0 and -1 or 1) * random:NextNumber(0.3, 0.62), y = random:NextNumber(), pace = random:NextNumber(0.16, 0.34),
			bit = image(slot, { Image = Images.glow, ImageColor3 = color:Lerp(WHITE, random:NextNumber(0.1, 0.6)), ImageTransparency = 1, AnchorPoint = CENTER, Size = UDim2.fromOffset(size, size), ZIndex = 0 }) }
	end
	return function(time, strength)
		for i, info in bits do
			local share = (info.y + time * info.pace) % 1
			info.bit.Position = UDim2.fromScale(0.5 + info.x + 0.03 * math.sin(time * 1.7 + i), 1.04 - 1.28 * share)
			info.bit.ImageTransparency = 1 - strength * math.sin(share * math.pi)
		end
	end
end

-- Soft light behind the best cards: rays that are all of a different length and don't stand evenly.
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

-- Light in a color that bursts out from behind a card as it turns, with small stars.
local function flare(slot, color, count, reach)
	local light = image(slot, { Image = Images.glow, ImageColor3 = color:Lerp(WHITE, 0.4), ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.6, 1.6), ZIndex = 9 })
	tween(light, 0.34, { Size = UDim2.fromScale(3, 2.8), ImageTransparency = 1 })
	task.delay(0.36, light.Destroy, light)
	for i = 1, count do
		local angle, size, seconds = (i + random:NextNumber(-0.3, 0.3)) / count * 2 * math.pi, random:NextNumber(14, 34), random:NextNumber(0.4, 0.75)
		local way = Vector2.new(math.cos(angle) * CARD.X, math.sin(angle) * CARD.Y) * 0.4
		local star = image(slot, { Image = Images.sparkle, ImageColor3 = color:Lerp(WHITE, random:NextNumber(0.2, 0.8)), AnchorPoint = CENTER, Position = UDim2.new(0.5, way.X, 0.5, way.Y), Size = UDim2.fromOffset(size, size), Rotation = random:NextNumber(-30, 30), ZIndex = 10 })
		way *= 1 + reach * random:NextNumber(0.5, 1)
		tween(star, seconds, { Position = UDim2.new(0.5, way.X, 0.5, way.Y), Size = UDim2.new() }, STYLE.Quad)
		task.delay(seconds, star.Destroy, star)
	end
end

-- One card. home is where it belongs, seen from the middle of the page, and lean where it is in the fan, from -1 to 1. Returns the
-- function that puts it where it is at a time.
local function newCard(page, result, best, info)
	local color = Wishes.colors[result.rarity]
	local great, isHero = result.rarity == 5, result.kind == "Character"
	local slot = frame(page, { AnchorPoint = CENTER, Size = UDim2.fromOffset(CARD.X, CARD.Y), BackgroundTransparency = 1, ZIndex = (best or great) and 1 or 2 })
	local halo = image(slot, { Image = Images.glow, ImageColor3 = color, ImageTransparency = 1, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(2, 1.9), ZIndex = 0 })
	local rays = (great or best and result.rarity >= 4) and raysBehind(slot, color)
	local dust = great and dustBehind(slot, color)
	local body = frame(slot, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true })
	UIKit.round(body, 14)
	local rim = UIKit.stroke(body, GOLD, 2, 0.15)
	local back = backOf(body)
	local face, below, note = faceOf(body, result, color)
	local turned, told, light = false, false, nil

	local function tell()
		told = true
		below.Visible = true
		UIKit.glide(below, 0, 60)
		if not note then return end
		note.Visible = true
		tween(new("UIScale", { Scale = 0 }, note), 0.3, { Scale = 1 }, STYLE.Back)
	end

	local function open()
		turned = true
		back.Visible, face.Visible = false, true
		rim.Color, rim.Thickness = color:Lerp(WHITE, 0.2), great and 5 or result.rarity == 4 and 3 or 2
		halo.ImageTransparency = result.rarity >= 4 and 0.05 or 0.5
		tween(halo, 0.6, { ImageTransparency = great and 0.1 or result.rarity == 4 and 0.6 or 1 })
		Audio.play("wish.card", 0.8 + 0.1 * result.rarity)
		if result.rarity < 4 then return end
		flare(slot, color, great and 18 or 8, great and 1.6 or 0.9)
		if great then ScreenFx.flash(color:Lerp(WHITE, 0.4), 0.3, 0.35, true) end
		Audio.play((best or great) and "wish.all" or "wish.rare")
		local shine = frame(face, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 8 })
		UIKit.round(shine, 14)
		light = new("UIGradient", { Rotation = 22, Offset = Vector2.new(-0.9, 0), Transparency = NumberSequence.new({ point(0, 1), point(0.38, 1), point(0.5, 0.25), point(0.62, 1), point(1, 1) }) }, shine)
		tween(light, 0.55, { Offset = Vector2.new(0.9, 0) }, STYLE.Quad, DIRECTION.InOut, 0.06)
	end

	return function(time)
		local fan, spread = eased(time, info.leaves - FAN, FAN), eased(time, info.leaves, SPREAD)
		local angle = math.rad(info.lean)
		local fanned = Vector2.new(math.sin(angle) * RADIUS, RADIUS * (1 - math.cos(angle)) + 40)
		local place = Vector2.new(0, 620):Lerp(fanned, fan):Lerp(info.home, spread)
		local k = math.clamp((time - info.turns) / TURN, 0, 1)
		local wild = info.trembles and math.clamp((time - info.turns) / TREMBLE + 1, 0, 1) * (1 - k) or 0 -- how hard it trembles
		local size = (SMALL + (info.scale - SMALL) * spread) * (1 + 0.07 * math.sin(math.pi * k) + 0.07 * wild)
		slot.Position = UDim2.new(0.5, place.X + 3 * wild * math.sin(time * 91), 0.5, place.Y - 14 * math.sin(math.pi * k))
		if great and k >= 1 then slot.Position += UDim2.fromOffset(0, 3 * math.sin((time - info.turns) * 1.9)) end -- it floats
		slot.Size = UDim2.fromOffset(CARD.X * size, CARD.Y * size)
		slot.Rotation = info.lean * fan * (1 - spread) + 2.6 * wild * math.sin(time * 74)
		if k >= 0.5 and not turned then open() end
		if k >= 0.86 and not told then tell() end
		if wild > 0 and not turned then halo.ImageTransparency, rim.Color = 1 - 0.95 * wild, GOLD:Lerp(WHITE, wild) end
		body.Size = UDim2.fromScale(math.max(0.02, math.abs(math.cos(math.pi * k))), 1)
		local shown = eased(time, info.turns + TURN / 2, 0.5)
		if rays then rays(time, math.max(0.7 * wild ^ 2, shown)) end
		if dust then dust(time, shown) end
		local since = time - info.ends - 1 - (info.home.X + info.home.Y * 0.5) * LAG
		if light and isHero and since > 0 then
			light.Offset = Vector2.new(-0.9 + 1.8 * math.min(1, since % AGAIN / SWEEP), 0)
		end
	end
end

local function scaleOf(result, count) return count == 1 and 1 or result.rarity == 5 and GREAT or USUAL end

-- Where every card belongs and when it does what. Returns that for each of them, and when all have turned.
local function plan(sorted)
	local count = #sorted
	local rows = math.ceil(count / PER_ROW)
	local list, kinds = {}, { {}, {}, {} } -- things, 4-star heroes and 5-star heroes
	for i, result in sorted do
		local row = (i - 1) // PER_ROW
		local inRow = math.min(PER_ROW, count - row * PER_ROW)
		local first, before, wide = row * PER_ROW + 1, 0, 0
		for k = first, first + inRow - 1 do
			local own = CARD.X * scaleOf(sorted[k], count)
			if k < i then before += own + GAP elseif k == i then before += own / 2 end
			wide += own + (k > first and GAP or 0)
		end
		local home = Vector2.new(before - wide / 2, (row - (rows - 1) / 2) * (CARD.Y + GAP))
		list[i] = { home = home, scale = scaleOf(result, count), lean = (i - (count + 1) / 2) * ANGLE, leaves = count == 1 and 0.02 or FAN + (i - 1) * LATER, trembles = result.rarity == 5 }
		table.insert(kinds[math.clamp(result.rarity - 2, 1, 3)], list[i])
	end
	local time, last = list[count].leaves + SPREAD, 0
	local function turn(card, wait)
		time += wait
		card.turns, last = time, time
	end
	for i, card in kinds[1] do turn(card, i == 1 and 0 or THINGS / #kinds[1]) end
	if #kinds[1] > 0 then time += TURN + PAUSE end
	for i, card in kinds[2] do turn(card, i == 1 and 0 or EACH) end
	if #kinds[2] > 0 then time += TURN + PAUSE end
	for i, card in kinds[3] do turn(card, i == 1 and TREMBLE or TREMBLE + LINGER) end
	for _, card in list do card.ends = last + TURN end
	return list, last + TURN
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
	local page = frame(sheet, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1232, 688), BackgroundTransparency = 1 })
	if UIKit.onPhone() then new("UIScale", { Scale = 0.86 }, page) end
	UIKit.outlined(label(page, { Text = "The fountain answers", FontFace = UIKit.TITLE, TextSize = 36, TextXAlignment = MIDDLE, Size = UDim2.new(1, 0, 0, 44) }))
	UIKit.ornament(page, UDim2.new(0.5, 0, 0, 24), 226, 150)

	local sorted = table.clone(results)
	table.sort(sorted, function(a, b)
		if a.rarity ~= b.rarity then return a.rarity > b.rarity end
		return a.id < b.id
	end)
	local alone = #sorted == 1 and sorted[1]
	local grid = frame(page, { AnchorPoint = CENTER, Position = UDim2.new(0.5, alone and -240 or 0, 0.5, 4), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	if alone then new("UIScale", { Scale = ALONE }, grid) end
	local list, ends = plan(sorted)
	local cards = {}
	for i, result in sorted do cards[i] = newCard(grid, result, i == 1, list[i]) end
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
			if alone then WishCard.beside(page, alone, UDim2.new(0.5, -16, 0.5, 4)) end
			WishCard.more(page, 0)
		end
		RunService.PreRender:Wait()
	end
	Audio.play("ui.confirm")
	return function()
		sheet:Destroy()
		bright()
	end
end
