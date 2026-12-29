-- How a battle ended, at the end of BattleUI: what it brought, how far the next level is, what was found, and the best blow. After
-- a win the team stands on the left side of the picture, and this is on the right one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Data = ReplicatedStorage.Shared.Data
local Colors = require(Data.Colors)
local Images = require(Data.Images)

local Ambience = require(script.Parent.Ambience)
local Audio = require(script.Parent.Audio)
local UIKit = require(script.Parent.UIKit)

local BattleResult = {}

local new, tween, label, image, frame = UIKit.new, UIKit.tween, UIKit.label, UIKit.image, UIKit.frame
local INK, GOLD, WHITE, MUTED, GREEN = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED, UIKit.GREEN
local BOLD, TITLE = UIKit.BOLD, UIKit.TITLE
local CENTER, MIDDLE = Vector2.new(0.5, 0.5), Enum.TextXAlignment.Center
local STYLE = Enum.EasingStyle

local ACROSS, WIDE = 0.77, 500 -- where the column after a win is on the screen, and how wide it is
local GAP, FOUND = 12, 116 -- between two cards in it, and how high the part is where everything lies that was found
-- For equipment: its picture, by where it is worn, and its colour, by its stars
local ICONS = { Blade = "Sword", Crown = "Crown", Cloak = "Cloak", Charm = "Charm" }
local RARITY = {
	Color3.fromRGB(176, 184, 208), Color3.fromRGB(112, 214, 150), Color3.fromRGB(90, 170, 255),
	Color3.fromRGB(190, 120, 255), Color3.fromRGB(255, 205, 90),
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

-- Something jumps up to its size.
local function pop(clock, from, thing)
	local scale = new("UIScale", {}, thing)
	clock.plan(from, 0.34, function(share) scale.Scale = ease(share, STYLE.Back) end)
end

-- A number counts up. pattern: the text around it.
local function count(clock, from, seconds, text, pattern, amount)
	clock.plan(from, seconds, function(share) text.Text = string.format(pattern, UIKit.commas(amount * ease(share))) end)
end

---- What the column is made of. Every piece is as wide as the column

local function piece(column, name, order, height)
	return frame(column, { Name = name, LayoutOrder = order, Size = UDim2.fromOffset(WIDE, height), BackgroundTransparency = 1 })
end

-- Little lights fly off from a place.
local function sparks(parent, position, color)
	for i = 1, 10 do
		local angle, far = i / 10 * math.pi * 2 + math.random(), 40 + 45 * math.random()
		local size = 14 + 16 * math.random()
		local light = image(parent, { Image = Images.sparkle, ImageColor3 = color, AnchorPoint = CENTER, Position = position, Size = UDim2.fromOffset(size, size), Rotation = math.random(0, 45), ZIndex = 5 })
		tween(light, 0.6, { Position = position + UDim2.fromOffset(math.cos(angle) * far, math.sin(angle) * far * 0.8), Size = UDim2.fromOffset(2, 2) }).Completed:Once(function() light:Destroy() end)
	end
end

-- The way to the next level: the bar fills, and for every level that is reached it starts anew. Returns when it is done.
local function experience(block, clock, from, xp, level)
	local seat = UDim2.fromOffset(34, 32)
	local glow = image(block, { Image = Images.glow, ImageColor3 = GOLD, ImageTransparency = 0.55, AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(120, 120) })
	local badge = frame(block, { AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(42, 42), Rotation = 45, BackgroundColor3 = INK, ZIndex = 2 })
	UIKit.round(badge, 6)
	UIKit.stroke(badge, GOLD, 2)
	local number = label(block, { FontFace = TITLE, TextSize = 26, TextColor3 = GOLD, TextXAlignment = MIDDLE, AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(60, 30), ZIndex = 3 })
	local size = new("UIScale", {}, number)
	local title = label(block, { FontFace = BOLD, TextSize = 18, Position = UDim2.fromOffset(78, 8), Size = UDim2.fromOffset(200, 24) })
	local gained = label(block, { FontFace = BOLD, TextSize = 18, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(WIDE - 200, 8), Size = UDim2.fromOffset(200, 24) })
	local back = frame(block, { Position = UDim2.fromOffset(78, 38), Size = UDim2.fromOffset(WIDE - 78, 12), BackgroundColor3 = INK, BackgroundTransparency = 0.2 })
	UIKit.round(back)
	UIKit.stroke(back, WHITE, 1, 0.7)
	local fill = frame(back, { BackgroundColor3 = WHITE, ZIndex = 2 })
	UIKit.round(fill)
	new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(255, 170, 70), Color3.fromRGB(255, 232, 160)) }, fill)

	local most, reached = level.to - level.from, 0
	local way = most + level.finish - level.start
	local highest = way == 0 and level.finish == 1 -- there is nothing more to reach
	local seconds = math.clamp(0.7 + 0.5 * way, 0.8, 2)
	clock.plan(from, seconds, function(share)
		local at = level.start + way * ease(share, STYLE.Sine)
		local passed = math.min(math.floor(at), most)
		fill.Size = UDim2.fromScale(math.clamp(at - passed, 0.03, 1), 1)
		number.Text, title.Text = tostring(level.from + passed), passed > 0 and "Level up!" or highest and "Highest level" or "Level"
		title.TextColor3 = passed > 0 and GOLD or WHITE
		if passed > reached then
			reached = passed
			size.Scale, glow.ImageTransparency, glow.Size = 1.8, 0, UDim2.fromOffset(240, 240)
			tween(size, 0.4, { Scale = 1 }, STYLE.Back)
			tween(glow, 0.8, { ImageTransparency = 0.35, Size = UDim2.fromOffset(140, 140) })
			sparks(block, seat, GOLD)
			Audio.play("result.level")
		end
	end)
	count(clock, from, seconds, gained, "+%s XP", xp)
	clock.at(from, function() Audio.play("ui.run") end)
	return from + seconds
end

-- Where the i-th of some cards lies: always two next to each other, and the last one in the middle if it is alone.
local function seatOf(i, amount, wide, high)
	local side = i == amount and i % 2 == 1 and 0 or (i - 1) % 2 - 0.5
	return UDim2.fromOffset(WIDE / 2 + side * (wide + GAP), high / 2 + (i - 1) // 2 * (high + 8))
end

-- A card with a picture on its left side, in its own light. x, y, size: of the picture.
local function newCard(block, seat, color, wide, high, icon, x, y, size)
	local card = frame(block, { AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(wide, high), BackgroundColor3 = WHITE })
	UIKit.round(card, 14)
	UIKit.stroke(card, color, 1.5, 0.25)
	new("UIGradient", { Color = ColorSequence.new(color:Lerp(INK, 0.55), INK), Transparency = NumberSequence.new(0.08) }, card)
	local place = UDim2.fromOffset(x, y)
	image(card, { Image = Images.glow, ImageColor3 = color, ImageTransparency = 0.3, AnchorPoint = CENTER, Position = place, Size = UDim2.fromOffset(size * 2, size * 2) })
	image(card, { Image = icon, ImageColor3 = color:Lerp(WHITE, 0.15), AnchorPoint = CENTER, Position = place, Size = UDim2.fromOffset(size, size), ZIndex = 2 })
	return card
end

-- Coins and Gems. Returns when the rest can follow.
local function prizes(block, clock, from, rewards)
	local wide = (WIDE - GAP) / 2
	for i, info in { { "Coins", GOLD }, { "Gems", UIKit.BLUE } } do
		local card, start = newCard(block, seatOf(i, 2, wide, 46), info[2], wide, 46, Images[info[1]], 30, 23, 34), from + (i - 1) * 0.14
		pop(clock, start, card)
		clock.at(start, function() Audio.play("result.prize", 0.9 + 0.1 * i) end)
		local amount = label(card, { FontFace = BOLD, TextSize = 25, Position = UDim2.fromOffset(58, 0), Size = UDim2.new(1, -124, 1, 0), ZIndex = 3 })
		count(clock, start + 0.1, 0.7, amount, "+%s", rewards[info[1]])
		label(card, { Text = info[1], TextColor3 = MUTED, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -74, 0, 0), Size = UDim2.new(0, 60, 1, 0), ZIndex = 3 })
	end
	return from + 0.34
end

-- What was found, one after the other: large as long as there are only two of them. Returns when the last one is there.
local function finds(block, clock, from, drops)
	local large = #drops <= 2
	local wide, high = #drops == 1 and 300 or (WIDE - GAP) / 2, large and FOUND or (FOUND - 8) / 2
	local side = large and 86 or 58 -- as much of it is for the picture
	for i, drop in drops do
		local color, start = RARITY[drop.rarity], from + (i - 1) * 0.16
		local card = newCard(block, seatOf(i, #drops, wide, high), color, wide, high, Images[drop.symbol or ICONS[drop.slot]] or Images.star, side / 2, large and 48 or 22, large and 58 or 32)
		pop(clock, start, card)
		clock.at(start, function() Audio.play("result.drop", 0.7 + 0.15 * drop.rarity) end)
		UIKit.stars(card, drop.rarity, large and 14 or 10, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0, side / 2, 1, large and -13 or -4), ZIndex = 3 })
		label(card, { Text = drop.name, FontFace = BOLD, TextSize = large and 16 or 14, TextWrapped = true, Position = UDim2.fromOffset(side, large and 12 or 3), Size = UDim2.new(1, -side - 4, 0, large and 42 or 32), ZIndex = 3 })
		for k, stat in (drop.note or drop.coins) and { false } or drop.stats do
			if k > (large and 2 or 1) then break end
			local text = stat and string.format("+%g%s %s", stat[2], stat[3] or "", stat[1]) or drop.note or `Bag full: +{drop.coins} Coins`
			label(card, { Text = text, TextSize = large and 15 or 14, TextColor3 = not stat and GOLD or k == 1 and GREEN or MUTED, Position = UDim2.fromOffset(side, (large and 60 or 35) + (k - 1) * 21), Size = UDim2.new(1, -side - 4, 0, large and 20 or 17), ZIndex = 3 })
		end
	end
	return from + #drops * 0.16 + 0.2
end

-- Who struck the hardest blow, and how many turns it took.
local function deeds(block, clock, from, best, turns)
	clock.at(from, function() Audio.play("result.best") end)
	local body = new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.3 }, block)
	UIKit.round(body, 14)
	clock.plan(from, 0.3, function(share)
		body.GroupTransparency, body.Position = 1 - share, UDim2.fromOffset(40 * (1 - ease(share)), 0)
	end)
	local colors = Colors(best.def)
	local seat = frame(body, { Position = UDim2.fromOffset(8, 5), Size = UDim2.fromOffset(60, 60), BackgroundColor3 = WHITE })
	UIKit.round(seat)
	UIKit.stroke(seat, colors.color, 2)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(colors.deep:Lerp(INK, 0.4), colors.color) }, seat)
	local picture = image(seat, { Size = UDim2.fromScale(1, 1) })
	UIKit.round(picture)
	UIKit.face(picture, best.def)
	label(body, { Text = "Best hit", TextColor3 = MUTED, TextSize = 14, Position = UDim2.fromOffset(84, 5), Size = UDim2.fromOffset(200, 16) })
	local amount = label(body, { FontFace = TITLE, TextSize = 28, TextColor3 = GOLD, Position = UDim2.fromOffset(84, 20), Size = UDim2.fromOffset(230, 30) })
	count(clock, from + 0.15, 0.6, amount, "%s", best.amount)
	label(body, { Text = `{best.def.name}, {best.name}`, TextSize = 14, TextColor3 = colors.color:Lerp(WHITE, 0.4), TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(84, 49), Size = UDim2.fromOffset(294, 17) })
	frame(body, { Position = UDim2.fromOffset(WIDE - 118, 12), Size = UDim2.fromOffset(1, 46), BackgroundColor3 = WHITE, BackgroundTransparency = 0.7 })
	label(body, { Text = turns == 1 and "Turn" or "Turns", TextColor3 = MUTED, TextSize = 14, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(WIDE - 116, 9), Size = UDim2.fromOffset(110, 16) })
	label(body, { Text = tostring(turns), FontFace = TITLE, TextSize = 28, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(WIDE - 116, 26), Size = UDim2.fromOffset(110, 30) })
	return from + 0.4
end

---- All of it

local GLOSS = {
	won = { "VICTORY", 82, Color3.fromRGB(176, 92, 40), Color3.fromRGB(255, 240, 190), Color3.fromRGB(255, 176, 70) },
	lost = { "DEFEATED", 96, Color3.fromRGB(88, 34, 92), Color3.fromRGB(255, 205, 214), UIKit.RED },
}

-- The word in the middle of a piece, with a light behind it.
local function headline(parent, position, gloss)
	local point = ColorSequenceKeypoint.new
	local title = UIKit.logo(parent, { text = gloss[1], size = gloss[2], side = gloss[3], colors = ColorSequence.new({ point(0, WHITE), point(0.4, gloss[4]), point(1, gloss[5]) }) }, { Position = position, ZIndex = 2 })
	tween(new("UIScale", { Scale = 1.4 }, title), 0.45, { Scale = 1 }) -- larger, and it would reach over the edge of the screen
end

-- What a win brought, from top to bottom. Whatever the server or the battle doesn't tell is left out.
local function fill(column, clock, place, result)
	local progress = result.progress or {}
	local stage = progress.stage
	local head = piece(column, "Head", 1, 142)
	local seat = UDim2.new(0.5, 0, 0, 48)
	image(head, { Image = Images.glow, ImageColor3 = GOLD, ImageTransparency = 0.5, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(700, 330) })
	local wheel = image(head, { Image = Images.sigil, ImageColor3 = GOLD, ImageTransparency = 1, AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(260, 260) })
	tween(wheel, 0.9, { ImageTransparency = 0.6, Size = UDim2.fromOffset(420, 420) })
	Ambience.spin(wheel, 120)
	headline(head, seat, GLOSS.won)
	UIKit.ornament(head, seat + UDim2.fromOffset(0, 57), nil, 150)
	label(head, { Text = stage and `{stage.name}, depth {stage.depth}` or place or "", FontFace = BOLD, TextSize = 20, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(0, 116), Size = UDim2.new(1, 0, 0, 26) })

	local now = 0.45
	if progress.level then
		local block = piece(column, "Experience", 2, 62)
		now = experience(block, clock, now, progress.xp, progress.level) - 0.4
	end
	now = prizes(piece(column, "Prizes", 3, 46), clock, now, result.rewards)
	if progress.drops and #progress.drops > 0 then now = finds(piece(column, "Found", 4, FOUND), clock, now, progress.drops) end
	if result.best then now = deeds(piece(column, "Deeds", 5, 70), clock, now, result.best, result.turns) end
	if stage and (stage.opened or stage.last) then
		local note = piece(column, "Opened", 6, 24)
		local text = label(note, { Text = stage.last and "The stars can begin anew: Rebirth is open now" or `Depth {stage.opened} is open now`, FontFace = BOLD, TextSize = 18, TextColor3 = GREEN, TextXAlignment = MIDDLE, Size = UDim2.fromScale(1, 1) })
		pop(clock, now, text)
		clock.at(now, function() Audio.play("result.open") end)
	end
end

-- place: the name of where it was. result: { won, rewards = { Coins, Gems }, progress, best = { amount, def, name }, turns }.
-- progress is what the server says about levels, equipment and depth: { xp, level = { from, to, start, finish }, drops = { { slot,
-- rarity, name, stats, coins } }, stage = { name, depth, opened, last } }. All of it but won and rewards can be missing. A drop that
-- isn't equipment has a symbol (one of Images) and a note instead of slot and stats.
function BattleResult.show(root, place, result, onClose)
	local shade = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 20 }, root)
	-- Darkness wider than the screen, that leaves whoever is to be seen clear
	local dark = frame(shade, { Position = UDim2.fromOffset(-200, -60), Size = UDim2.new(1, 400, 1, 120), BackgroundColor3 = INK, BackgroundTransparency = 1, ZIndex = 0 })
	tween(dark, 0.5, { BackgroundTransparency = 0 })
	local point = NumberSequenceKeypoint.new
	new("UIGradient", {
		Rotation = result.won and 0 or 90,
		Transparency = NumberSequence.new(result.won and { point(0, 1), point(0.54, 1), point(0.68, 0.4), point(1, 0.2) }
			or { point(0, 0.15), point(0.34, 0.6), point(0.62, 0.6), point(0.82, 0.35), point(1, 0.1) }),
	}, dark)

	local clock, keys = newClock(shade), nil
	local function press() -- first to the end of what is still counting, and then away
		if clock.busy then return clock.skip() end
		if not keys then return end
		keys:Destroy()
		keys = nil
		onClose()
	end
	shade.Activated:Connect(clock.skip)
	local button = { Name = "Continue", Text = "Continue", TextSize = 20, AnchorPoint = CENTER, Size = UIKit.onPhone() and UDim2.fromOffset(280, 66) or UDim2.fromOffset(230, 54) }
	if result.won then
		local column = frame(shade, { Name = "Column", AnchorPoint = CENTER, Position = UDim2.fromScale(ACROSS, 0.5), Size = UDim2.new(0, WIDE, 1, 0), BackgroundTransparency = 1 })
		new("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder }, column)
		fill(column, clock, place, result)
		button.Position = UDim2.fromScale(0.5, 0.5)
		UIKit.textButton(piece(column, "Leave", 7, 68), button, press)
	else
		local seat = UDim2.fromScale(0.5, 0.15)
		image(shade, { Image = Images.glow, ImageColor3 = UIKit.RED, ImageTransparency = 0.7, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(1300, 420) })
		headline(shade, seat, GLOSS.lost)
		UIKit.ornament(shade, seat + UDim2.fromOffset(0, 66), nil, 230)
		label(shade, { Text = "Nothing lost. Try again whenever you like.", FontFace = BOLD, TextSize = 22, TextXAlignment = MIDDLE, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.76), Size = UDim2.fromOffset(600, 40) })
		button.Position = UDim2.fromScale(0.5, 0.89)
		UIKit.textButton(shade, button, press)
	end
	keys = UIKit.keys({ Continue = { Enum.KeyCode.Space, Enum.KeyCode.Return, Enum.KeyCode.ButtonA } }, 3500, press)
	task.spawn(clock.run)
end

return BattleResult
