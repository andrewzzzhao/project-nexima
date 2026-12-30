-- How a battle ended, at the end of BattleUI: what it brought, how far the next level is, what was found, and the best blow. After
-- a win the team stands on the left side of the picture, and this is on the right one. After a defeat there is a piece of advice.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Data = ReplicatedStorage.Shared.Data
local Colors = require(Data.Colors)
local Images = require(Data.Images)

local Ambience = require(script.Parent.Ambience)
local Audio = require(script.Parent.Audio)
local FoundCards = require(script.Parent.FoundCards)
local Gleam = require(script.Parent.Gleam)
local UIKit = require(script.Parent.UIKit)

local BattleResult = {}

local new, tween, label, image, frame = UIKit.new, UIKit.tween, UIKit.label, UIKit.image, UIKit.frame
local INK, GOLD, WHITE, MUTED, BLUE = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED, UIKit.BLUE
local BOLD, TITLE = UIKit.BOLD, UIKit.TITLE
local CENTER, HALF, MIDDLE, RIGHT = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local STYLE = Enum.EasingStyle
local DARK, ORANGE = Color3.fromRGB(24, 18, 60), Color3.fromRGB(255, 170, 70)

-- The column after a win: where its middle is on the screen, how wide it is, how high its parts are, and how large its letters. A phone
-- has 600 units from top to bottom instead of 720 (see BattleUI). says: where the last word is, { x, y, size } of its middle. tight:
-- there is no room for a star under the title
local DESK = {
	across = 0.77, wide = 500, gap = 9, small = 16, text = 19, big = 26, title = 82, button = Vector2.new(230, 54), says = { 0.285, 0.13, 35 },
	head = 142, experience = 72, prizes = 54, found = 160, deeds = 80, depth = 44, rebirth = 68, leave = 62,
}
local PHONE = {
	across = 0.77, wide = 490, gap = 6, small = 18, text = 20, big = 26, title = 62, button = Vector2.new(240, 56), says = { 0.35, 0.115, 30 }, -- beside Roblox's own buttons
	head = 100, experience = 66, prizes = 50, found = 142, deeds = 74, depth = 43, rebirth = 60, leave = 57, tight = true,
}

---- One clock for everything, so that the player can jump to the end

local function newClock(holder)
	local clock = { steps = {}, busy = true }
	-- From some seconds on, draw gets a share that grows from 0 to 1.
	function clock.plan(from, seconds, draw)
		draw(0)
		table.insert(clock.steps, { from = from, seconds = seconds, draw = draw })
	end
	-- Something that only happens for those who wait for it.
	function clock.at(from, call) table.insert(clock.steps, { from = from, call = call }) end
	function clock.skip() clock.skipped = true end
	function clock.run()
		local began = os.clock()
		repeat
			local now, left = clock.skipped and math.huge or os.clock() - began, false
			for _, step in clock.steps do
				if step.done or now < step.from then
					left = left or not step.done
				elseif step.call then
					step.done = true
					if not clock.skipped then task.spawn(step.call) end
				else
					local share = math.min(1, (now - step.from) / step.seconds)
					step.draw(share)
					step.done = share >= 1
					left = left or not step.done
				end
			end
			if left then RunService.PreRender:Wait() end
		until not left or not holder:IsDescendantOf(game)
		clock.busy = false
	end
	return clock
end

local function ease(share, style) return TweenService:GetValue(share, style or STYLE.Cubic, Enum.EasingDirection.Out) end

-- A number counts up. pattern: the text around it.
local function count(clock, from, seconds, text, pattern, amount)
	clock.plan(from, seconds, function(share) text.Text = string.format(pattern, UIKit.commas(amount * ease(share))) end)
end

---- What the column is made of. page: { look (DESK or PHONE), column, clock, onLevel }

local function piece(page, name, order, height)
	return frame(page.column, { Name = name, LayoutOrder = order, Size = UDim2.fromOffset(page.look.wide, height), BackgroundTransparency = 1 })
end

-- The same, but it flies in from the right. Returns what everything goes on, and when it is there.
local function flying(page, name, order, height)
	local body = frame(piece(page, name, order, height), { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local from = order * 0.06
	page.clock.plan(from, 0.36, function(share)
		body.Position = UDim2.fromScale(1.4 * (1 - ease(share, STYLE.Quint)), 0)
	end)
	return body, from + 0.2
end

-- Little lights fly off from a place.
local function sparks(parent, position, color, amount, reach)
	for i = 1, amount do
		local angle, far = i / amount * math.pi * 2 + math.random() * 0.5, reach * (0.5 + 0.5 * math.random())
		local size = 14 + 18 * math.random()
		local light = image(parent, { Image = Images.sparkle, ImageColor3 = color, AnchorPoint = CENTER, Position = position, Size = UDim2.fromOffset(size, size), Rotation = math.random(0, 45), ZIndex = 5 })
		tween(light, 0.5 + 0.3 * math.random(), { Position = position + UDim2.fromOffset(math.cos(angle) * far, math.sin(angle) * far * 0.8), Size = UDim2.fromOffset(2, 2) }).Completed:Once(function() light:Destroy() end)
	end
end

-- The way to the next level. The bar fills, holds its breath, and the new level bursts out of it. Returns when that is over.
local BREATH = 0.1
local LARGE, HOLD, SHRINK = 3, 0.6, 0.28 -- the word for it lies over the bar first: how many times as large as in its place, and seconds
local function experience(page, order, xp, level)
	local look, clock = page.look, page.clock
	local high = look.experience
	local block, from = flying(page, "Experience", order, high)
	local seat, left = UDim2.fromOffset(high / 2, high / 2), high + 10
	local glow = image(block, { Image = Images.glow, ImageColor3 = GOLD, ImageTransparency = 0.55, AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(high * 1.9, high * 1.9) })
	local badge = frame(block, { AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(high * 0.64, high * 0.64), Rotation = 45, BackgroundColor3 = INK, ZIndex = 2 })
	UIKit.round(badge, 7)
	UIKit.stroke(badge, GOLD, 2.5)
	local swell = new("UIScale", {}, badge)
	local number = label(block, { FontFace = TITLE, TextSize = high * 0.42, TextColor3 = GOLD, TextXAlignment = MIDDLE, AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(high * 1.2, high * 0.5), ZIndex = 3 })
	local size = new("UIScale", {}, number)
	local row = UDim2.fromOffset(260, high * 0.42)
	local title = label(block, { FontFace = BOLD, TextSize = look.text, Position = UDim2.fromOffset(left, high * 0.08), Size = row })
	local gained = label(block, { FontFace = BOLD, TextSize = look.text, TextColor3 = GOLD, TextXAlignment = RIGHT, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, high * 0.08), Size = row })
	local back = frame(block, { Position = UDim2.fromOffset(left, high * 0.58), Size = UDim2.fromOffset(look.wide - left, high * 0.2), BackgroundColor3 = INK, BackgroundTransparency = 0.2 })
	UIKit.round(back)
	UIKit.stroke(back, WHITE, 1, 0.6)
	local fill = frame(back, { BackgroundColor3 = WHITE, ZIndex = 2 })
	UIKit.round(fill)
	new("UIGradient", { Color = ColorSequence.new(ORANGE, Color3.fromRGB(255, 236, 170)) }, fill)

	local most, reached = level.to - level.from, 0
	local highest = most == 0 and level.start == 1 -- there is nothing more to reach
	local word, grown
	local function shout()
		if not word then
			local tall = look.text * 1.2 * LARGE
			word = UIKit.outlined(label(block, { Text = "LEVEL UP!", FontFace = TITLE, TextSize = tall, AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(look.wide - left, tall * 1.2), ZIndex = 6 }), 4)
			new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, GOLD) }, word)
			grown = new("UIScale", {}, word)
		end
		title.Text, gained.Visible, back.Visible, word.Position, grown.Scale = "", false, false, UDim2.fromOffset(left, high * 0.55), 0.45
		tween(grown, 0.18, { Scale = 1 }, STYLE.Back)
		if reached < most then return end
		task.delay(HOLD, function()
			tween(grown, SHRINK, { Scale = 1 / LARGE }, STYLE.Quad, Enum.EasingDirection.InOut)
			tween(word, SHRINK, { Position = UDim2.fromOffset(left, high * 0.29) }, STYLE.Quad, Enum.EasingDirection.InOut).Completed:Once(function() gained.Visible, back.Visible = true, true end)
		end)
	end
	local function burst()
		shout()
		swell.Scale, badge.BackgroundColor3, size.Scale = 1.7, WHITE, 0
		tween(swell, 0.45, { Scale = 1 }, STYLE.Back)
		tween(badge, 0.4, { BackgroundColor3 = INK })
		tween(size, 0.09, { Scale = 2.1 }).Completed:Once(function() tween(size, 0.4, { Scale = 1 }, STYLE.Back) end)
		glow.ImageTransparency, glow.Size = 0, UDim2.fromOffset(high * 4, high * 4)
		tween(glow, 0.8, { ImageTransparency = 0.3, Size = UDim2.fromOffset(high * 2.2, high * 2.2) })
		sparks(block, seat, GOLD, 14, high * 1.7)
		Audio.play("result.level", 1 - 0.06 * (most - reached))
		if page.onLevel then page.onLevel() end
		if reached < most then return end
		-- Once around the whole page, behind what is on it
		local ring = image(block, { Image = Images.ring, ImageColor3 = GOLD, ImageTransparency = 0.1, AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(high, high), ZIndex = 0 })
		tween(ring, 0.8, { ImageTransparency = 1, Size = UDim2.fromOffset(1700, 1700) }, STYLE.Quad).Completed:Once(function() ring:Destroy() end)
		if level.gems == 0 then return end
		task.delay(HOLD + SHRINK * 0.7, function()
			local gift = frame(block, { Position = UDim2.fromOffset(left + look.text * 7.8, high * 0.05), Size = UDim2.fromOffset(110, high * 0.46), BackgroundTransparency = 1 })
			image(gift, { Image = Images.Gems, Size = UDim2.fromOffset(high * 0.44, high * 0.44) })
			label(gift, { Text = `+{level.gems}`, FontFace = BOLD, TextSize = look.text * 1.1, TextColor3 = BLUE, Position = UDim2.fromOffset(high * 0.5, 0), Size = UDim2.fromScale(1, 1) })
			UIKit.pop(gift)
		end)
	end
	-- Of many new levels only the last ones get a moment of their own. Every leg of the way: when it ends, and where
	local legs, ends = {}, 0
	for i = math.min(most, 3), 1, -1 do
		ends += #legs == 0 and 0.65 or 0.28
		table.insert(legs, { ends = ends, to = most - i + 1 })
		ends += BREATH
	end
	local over = ends
	ends += most == 0 and 0.75 or 0.5
	table.insert(legs, { ends = ends, to = most + level.finish })
	clock.plan(from, ends, function(share)
		local t, start, began = share * ends, level.start, 0
		local passed, part = 0, 0
		for _, leg in legs do
			if t < leg.ends or leg.ends == ends then
				local at = start + (leg.to - start) * TweenService:GetValue((t - began) / (leg.ends - began), STYLE.Sine, Enum.EasingDirection.InOut)
				passed = math.min(math.floor(at), most)
				part = at - passed
				break
			elseif t < leg.ends + BREATH then
				passed, part = leg.to - 1, 1
				break
			end
			start, began = leg.to, leg.ends + BREATH
		end
		fill.Size, number.Text = UDim2.fromScale(math.clamp(part, 0.03, 1), 1), tostring(level.from + passed)
		if passed == 0 then title.Text = highest and "Highest level" or "Level" end
		if passed > reached then
			reached = passed
			burst()
		end
	end)
	count(clock, from, ends * 0.7, gained, "+%s XP", xp)
	clock.at(from, function() Audio.play("ui.run") end)
	return from + (most > 0 and over + 0.45 or 0.45)
end

-- Coins and Gems.
local function prizes(page, order, rewards)
	local look, clock = page.look, page.clock
	local block, from = flying(page, "Prizes", order, look.prizes)
	local wide, high = (look.wide - 10) / 2, look.prizes
	for i, info in { { "Coins", GOLD }, { "Gems", BLUE } } do
		local color, seat = info[2], UDim2.fromOffset(high * 0.62, high / 2)
		local card = frame(block, { Position = UDim2.fromOffset((i - 1) * (wide + 10), 0), Size = UDim2.fromOffset(wide, high), BackgroundColor3 = WHITE })
		UIKit.round(card, 14)
		UIKit.stroke(card, color, 1.5, 0.25)
		new("UIGradient", { Color = ColorSequence.new(color:Lerp(INK, 0.55), INK), Transparency = NumberSequence.new(0.08) }, card)
		image(card, { Image = Images.glow, ImageColor3 = color, ImageTransparency = 0.3, AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(high * 1.5, high * 1.5) })
		local icon = image(card, { Image = Images[info[1]], AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(high * 0.76, high * 0.76), ZIndex = 2 })
		local jump = new("UIScale", {}, icon)
		local amount = label(card, { FontFace = BOLD, TextSize = look.big, Position = UDim2.fromOffset(high * 1.18, 0), Size = UDim2.new(1, -high * 1.18, 1, 0), ZIndex = 3 })
		label(card, { Text = info[1], TextColor3 = MUTED, TextSize = look.small, TextXAlignment = RIGHT, Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, -14, 1, 0), ZIndex = 3 })
		count(clock, from + (i - 1) * 0.12, 0.7, amount, "+%s", rewards[info[1]])
		clock.at(from + (i - 1) * 0.12, function()
			Audio.play("result.prize", 0.9 + 0.1 * i)
			jump.Scale = 1.4
			tween(jump, 0.5, { Scale = 1 }, STYLE.Back)
		end)
	end
end

-- Who struck the hardest blow, and how many turns it took.
local function deeds(page, order, best, turns)
	local look, clock = page.look, page.clock
	local block, from = flying(page, "Deeds", order, look.deeds)
	local high, small, apart = look.deeds, look.small, 92 + look.small * 2
	local body = frame(block, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.3 })
	UIKit.round(body, 14)
	local colors = Colors(best.def)
	local seat = frame(body, { Position = UDim2.fromOffset(8, 7), Size = UDim2.fromOffset(high - 14, high - 14), BackgroundColor3 = WHITE })
	UIKit.round(seat)
	UIKit.stroke(seat, colors.color, 2)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(colors.deep:Lerp(INK, 0.4), colors.color) }, seat)
	local picture = image(seat, { Size = UDim2.fromScale(1, 1) })
	UIKit.round(picture)
	UIKit.face(picture, best.def)
	local left = high + 12
	local function line(text, tone, y, wide) return label(body, { Text = text, TextColor3 = tone, TextSize = small, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(left, y), Size = UDim2.fromOffset(wide, small + 3) }) end
	line("Best hit", MUTED, high * 0.05, 200)
	line(`{best.def.name}, {best.name}`, colors.color:Lerp(WHITE, 0.45), high * 0.95 - small - 3, look.wide - left - apart - 6)
	local amount = label(body, { FontFace = TITLE, TextSize = look.big * 1.15, TextColor3 = GOLD, Position = UDim2.fromOffset(left, high * 0.5 - look.big * 0.6), Size = UDim2.fromOffset(220, look.big * 1.2) })
	count(clock, from + 0.1, 0.6, amount, "%s", best.amount)
	clock.at(from + 0.1, function() Audio.play("result.best") end)
	frame(body, { Position = UDim2.new(1, -apart, 0.18, 0), Size = UDim2.new(0, 1, 0.64, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.7 })
	label(body, { Text = turns == 1 and "Turn" or "Turns", TextColor3 = MUTED, TextSize = small, TextXAlignment = MIDDLE, Position = UDim2.new(1, -apart, 0.13, 0), Size = UDim2.fromOffset(apart, small + 3) })
	label(body, { Text = tostring(turns), FontFace = TITLE, TextSize = look.big * 1.15, TextXAlignment = MIDDLE, Position = UDim2.new(1, -apart, 0.4, 0), Size = UDim2.fromOffset(apart, look.big * 1.2) })
	return from + 0.4
end

-- Something is open now: a banner turns to the player, and a star rises on it. great: for a new beginning
local function banner(page, order, from, great, text, more)
	local look, clock = page.look, page.clock
	local wide, high = look.wide, great and look.rebirth or look.depth
	local place = piece(page, "Opened", order, high)
	local body = frame(place, { AnchorPoint = CENTER, Position = HALF, BackgroundColor3 = WHITE, ClipsDescendants = true })
	UIKit.round(body, 14)
	UIKit.stroke(body, great and Color3.fromRGB(255, 246, 214) or BLUE, great and 2.5 or 1.5)
	local point = ColorSequenceKeypoint.new
	new("UIGradient", { Rotation = 90, Color = great and ColorSequence.new({ point(0, Color3.fromRGB(255, 240, 180)), point(0.5, Color3.fromRGB(255, 200, 96)), point(1, Color3.fromRGB(236, 140, 52)) })
		or ColorSequence.new(BLUE:Lerp(INK, 0.35), BLUE:Lerp(INK, 0.75)) }, body)
	local on = frame(body, { AnchorPoint = CENTER, Position = HALF, Size = UDim2.fromOffset(wide, high), BackgroundTransparency = 1, ZIndex = 2 }) -- all that gets smaller while it is narrow
	local small = new("UIScale", {}, on)
	local seat = high * 0.62
	local light = image(on, { Image = Images.glow, ImageColor3 = great and WHITE or BLUE, AnchorPoint = CENTER, Size = UDim2.fromOffset(high * 2.4, high * 2.4) })
	local star = image(on, { Image = Images.star, ImageColor3 = great and WHITE or GOLD, AnchorPoint = CENTER, Size = UDim2.fromOffset(high * 0.7, high * 0.7), ZIndex = 2 })
	local tone = great and Color3.fromRGB(92, 40, 24) or WHITE
	local left = high * 1.16
	label(on, { Text = text, FontFace = great and TITLE or BOLD, TextSize = great and look.big * 1.12 or look.text * 1.05, TextColor3 = tone, Position = UDim2.fromOffset(left, great and high * 0.08 or 0), Size = UDim2.new(1, -left, great and 0.5 or 1, 0), ZIndex = 3 })
	if more then label(on, { Text = more, FontFace = BOLD, TextSize = look.small, TextColor3 = tone, Position = UDim2.fromOffset(left, high * 0.56), Size = UDim2.new(1, -left, 0.34, 0), ZIndex = 3 }) end
	clock.plan(from, 0.3, function(share)
		local open = math.max(0.05, ease(share, STYLE.Back))
		body.Visible, body.Size, small.Scale = share > 0, UDim2.fromScale(open, 1), open
	end)
	clock.plan(from + 0.12, 0.6, function(share)
		local y = high * (1.6 - 1.1 * ease(share, STYLE.Back))
		star.Position, light.Position = UDim2.fromOffset(seat, y), UDim2.fromOffset(seat, y)
		star.Rotation = -140 * (1 - ease(share))
	end)
	clock.plan(from + 0.3, 0.7, Gleam(body, high * 0.9))
	clock.at(from, function() Audio.play("result.open") end)
	clock.at(from + 0.35, function() sparks(place, UDim2.fromOffset(seat, high / 2), great and Color3.fromRGB(255, 240, 190) or BLUE, great and 18 or 9, high * (great and 2.2 or 1.4)) end)
end

---- All of it

local GLOSS = {
	won = { "VICTORY", Color3.fromRGB(176, 92, 40), Color3.fromRGB(255, 240, 190), Color3.fromRGB(255, 176, 70) },
	lost = { "DEFEATED", Color3.fromRGB(88, 34, 92), Color3.fromRGB(255, 205, 214), UIKit.RED },
}

-- The word in the middle of a piece, with a light behind it.
local function headline(parent, position, gloss, size)
	local point = ColorSequenceKeypoint.new
	local title = UIKit.logo(parent, { text = gloss[1], size = size, side = gloss[2], colors = ColorSequence.new({ point(0, WHITE), point(0.4, gloss[3]), point(1, gloss[4]) }) }, { Position = position, ZIndex = 2 })
	tween(new("UIScale", { Scale = 1.4 }, title), 0.4, { Scale = 1 }) -- larger, and it would reach over the edge of the screen
end

-- What a win brought, from top to bottom. Whatever the server or the battle doesn't tell is left out.
local function fill(page, place, result)
	local look, progress = page.look, result.progress or {}
	local stage = progress.stage
	local head = piece(page, "Head", 1, look.head)
	local seat = UDim2.new(0.5, 0, 0, look.title * 0.58)
	image(head, { Image = Images.glow, ImageColor3 = GOLD, ImageTransparency = 0.5, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(look.wide * 1.4, look.title * 4) })
	local wheel = image(head, { Image = Images.sigil, ImageColor3 = GOLD, ImageTransparency = 1, AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(260, 260) })
	tween(wheel, 0.9, { ImageTransparency = 0.6, Size = UDim2.fromOffset(420, 420) })
	Ambience.spin(wheel, 120)
	headline(head, seat, GLOSS.won, look.title)
	UIKit.ornament(head, seat + UDim2.fromOffset(0, look.title * (look.tight and 0.56 or 0.68)), look.tight and 8 or nil, 150)
	label(head, { Text = stage and `{stage.name}, depth {stage.depth}` or place or "", FontFace = BOLD, TextSize = look.text + 1, TextXAlignment = MIDDLE, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, look.text + 8) })

	local open = 0.8 -- when the first of the cards turns over
	if progress.level then open = experience(page, 2, progress.xp, progress.level) end
	prizes(page, 3, result.rewards)
	local over = open
	if progress.drops and #progress.drops > 0 then
		local block = flying(page, "Found", 4, look.found)
		block.Parent.ZIndex = 0 -- the rays of a card reach out behind all the rest
		over = FoundCards(block, look.wide, look.found, page.clock, open, progress.drops)
	end
	if result.best then over = math.max(over, deeds(page, 5, result.best, result.turns)) end
	if not stage then return end
	if stage.last then
		banner(page, 6, over + 0.4, true, "REBIRTH IS OPEN", "The stars can begin anew.")
	elseif stage.opened then
		banner(page, 6, over + 0.2, false, `Depth {stage.opened} is open now`)
	end
end

-- What whoever struck last says, above the friends: their name on a dark tag, and the words appear while the lips move. says: { at
-- (os.clock), text, def }
local SPOKEN, STAYS = 0.7, 5 -- seconds until all of it is there, and how long it stays then: the castle and its fireworks are behind it
local function lastWord(shade, look, says)
	task.wait(math.max(0, says.at - os.clock()))
	if not shade.Parent then return end
	local color = Colors(says.def).color
	local x, y, size = table.unpack(look.says)
	local line = frame(shade, { Name = "LastWord", AnchorPoint = CENTER, Position = UDim2.fromScale(x, y), Size = UDim2.fromOffset(760, 110), BackgroundTransparency = 1 })
	image(line, { Image = Images.glow, ImageColor3 = INK, ImageTransparency = 0.45, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1.7), ZIndex = 0 })
	local name = label(line, {
		Name = "Speaker", Text = says.def.name, FontFace = BOLD, TextSize = look.text, TextColor3 = color:Lerp(WHITE, 0.6), TextXAlignment = MIDDLE, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 15), Size = UDim2.fromOffset(0, look.text + 9), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = INK, BackgroundTransparency = 0.15,
	})
	new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, name)
	UIKit.round(name)
	UIKit.stroke(name, color, 1.5, 0.15)
	UIKit.pop(name)
	local text = `“{says.text}”`
	local words = UIKit.outlined(label(line, { Text = text, FontFace = TITLE, TextSize = size, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 52), MaxVisibleGraphemes = 0, ZIndex = 2 }), 2.5)
	tween(words, SPOKEN, { MaxVisibleGraphemes = utf8.len(text) }, STYLE.Linear)
	task.wait(SPOKEN + STAYS)
	if line.Parent then UIKit.pop(line, true) end -- the player may have left the page by now
end

-- After a defeat: what would help, on a card. advice: see BattleAdvice
local function advise(shade, look, clock, advice)
	local phone = look == PHONE
	local wide, high = phone and 740 or 680, phone and 94 or 88
	local place = frame(shade, { Name = "Advice", AnchorPoint = CENTER, Size = UDim2.fromOffset(wide, high), BackgroundColor3 = WHITE })
	UIKit.round(place, 16)
	UIKit.stroke(place, advice.color, 2, 0.15)
	new("UIGradient", { Color = ColorSequence.new(advice.color:Lerp(INK, 0.6), INK), Transparency = NumberSequence.new(0.06) }, place)
	local seat = frame(place, { Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(high - 20, high - 20), BackgroundColor3 = WHITE })
	UIKit.round(seat)
	UIKit.stroke(seat, advice.color, 2)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(advice.color:Lerp(INK, 0.7), advice.color) }, seat)
	local picture = image(seat, { AnchorPoint = CENTER, Position = HALF, Size = advice.def and UDim2.fromScale(1, 1) or UDim2.fromScale(0.62, 0.62) })
	if advice.def then
		UIKit.round(picture)
		UIKit.face(picture, advice.def)
	else
		picture.Image = advice.image
	end
	label(place, { Text = "What would help", FontFace = BOLD, TextSize = look.small, TextColor3 = advice.color:Lerp(WHITE, 0.4), Position = UDim2.fromOffset(high + 8, high * 0.08), Size = UDim2.fromOffset(wide - high - 20, look.small + 6) })
	label(place, { Text = advice.text, FontFace = BOLD, TextSize = look.text, TextWrapped = true, Position = UDim2.fromOffset(high + 8, high * 0.34), Size = UDim2.fromOffset(wide - high - 24, high * 0.6) })
	clock.plan(0.35, 0.4, function(share) place.Position = UDim2.fromScale(0.5 + 1.1 * (1 - ease(share, STYLE.Quint)), 0.735) end)
end

-- place: the name of where it was. result: { won, rewards = { Coins, Gems }, progress, best = { amount, def, name }, turns, says (see
-- lastWord), advice (see BattleAdvice), onLevel (called for every new level) }.
-- progress is what the server says about levels, equipment and depth: { xp, level = { from, to, start, finish, gems }, drops = { { slot,
-- rarity, name, stats, coins } }, stage = { name, depth, opened, last } }. All of it but won and rewards can be missing. A drop that
-- isn't equipment has a symbol (one of Images) and a note instead of slot and stats.
function BattleResult.show(root, place, result, onClose)
	local shade = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 20 }, root)
	-- Darkness wider than the screen, that leaves whoever is to be seen clear
	local dark = frame(shade, { Position = UDim2.fromOffset(-200, -60), Size = UDim2.new(1, 400, 1, 120), BackgroundColor3 = result.won and DARK or INK, BackgroundTransparency = 1, ZIndex = 0 })
	tween(dark, 0.3, { BackgroundTransparency = 0 })
	local point = NumberSequenceKeypoint.new
	local shares = { point(0, 0.15), point(0.34, 0.6), point(0.62, 0.6), point(0.82, 0.35), point(1, 0.1) }
	if result.won then -- a soft curve without any corner, or one would see an edge from top to bottom
		shares = { point(0, 1) }
		for i = 0, 12 do
			local t = i / 12
			table.insert(shares, point(0.46 + 0.23 * t, 1 - 0.92 * t * t * (3 - 2 * t)))
		end
		table.insert(shares, point(1, 0.08))
	end
	new("UIGradient", { Rotation = result.won and 0 or 90, Transparency = NumberSequence.new(shares) }, dark)

	local look = UIKit.onPhone() and PHONE or DESK
	local clock, keys = newClock(shade), nil
	local function press() -- first to the end of what is still counting, and then away
		if clock.busy then return clock.skip() end
		if not keys then return end
		keys:Destroy()
		keys = nil
		onClose()
	end
	shade.Activated:Connect(clock.skip)
	local button = { Name = "Continue", Text = "Continue", TextSize = look == PHONE and 22 or 20, AnchorPoint = CENTER, Size = UDim2.fromOffset(look.button.X, look.button.Y) }
	if result.won then
		local across = math.min(look.across * root.Size.X.Offset, root.Size.X.Offset - look.wide / 2 - 30) -- a narrow screen still shows its right edge
		local column = frame(shade, { Name = "Column", AnchorPoint = CENTER, Position = UDim2.new(0, across, 0.5, 0), Size = UDim2.new(0, look.wide, 1, 0), BackgroundTransparency = 1 })
		new("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, look.gap), SortOrder = Enum.SortOrder.LayoutOrder }, column)
		local page = { look = look, column = column, clock = clock, onLevel = result.onLevel }
		fill(page, place, result)
		button.Position = HALF
		UIKit.textButton(piece(page, "Leave", 7, look.leave), button, press)
		if result.says then task.spawn(lastWord, shade, look, result.says) end
	else
		local seat = UDim2.fromScale(0.5, 0.15)
		image(shade, { Image = Images.glow, ImageColor3 = UIKit.RED, ImageTransparency = 0.7, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(1300, 420) })
		headline(shade, seat, GLOSS.lost, 96)
		UIKit.ornament(shade, seat + UDim2.fromOffset(0, 66), nil, 230)
		label(shade, { Text = "Nothing lost. Try again whenever you like.", FontFace = BOLD, TextSize = look.text + 3, TextXAlignment = MIDDLE, AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0.15, 100), Size = UDim2.fromOffset(700, 40) })
		if result.advice then advise(shade, look, clock, result.advice) end
		button.Position = UDim2.fromScale(0.5, 0.89)
		UIKit.textButton(shade, button, press)
	end
	keys = UIKit.keys({ Continue = { Enum.KeyCode.Space, Enum.KeyCode.Return, Enum.KeyCode.ButtonA } }, 3500, press)
	task.spawn(clock.run)
end

return BattleResult
