-- What was found in a battle, on the page with its result: cards that lie there face down, turn over one after the other, and show what
-- they are. The more stars it has, the more light is around its picture. One alone is as wide as the page, two or three stand side by
-- side, and more of them are small.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Data = ReplicatedStorage.Shared.Data
local Gear = require(Data.Gear)
local Images = require(Data.Images)
local Ambience = require(script.Parent.Ambience)
local Audio = require(script.Parent.Audio)
local CardFace = require(script.Parent.CardFace)
local Gleam = require(script.Parent.Gleam)
local UIKit = require(script.Parent.UIKit)

local new, tween, label, image, frame = UIKit.new, UIKit.tween, UIKit.label, UIKit.image, UIKit.frame
local INK, GOLD, WHITE, MUTED, GREEN, BOLD = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED, UIKit.GREEN, UIKit.BOLD
local CENTER, HALF = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
local STYLE, X, Y = Enum.EasingStyle, Enum.TextXAlignment, Enum.TextYAlignment

local GAP = 10 -- between two of them
local APART, TURN, GLEAM, TREMBLE = 0.2, 0.34, 0.5, 0.24 -- seconds from one to the next, for turning over, for the light that runs across it, and for how long the best one trembles before it turns
-- By the number of stars: how strong the light behind the picture is, how dark the ground, how large the picture, and how many small
-- stars twinkle around it
local SHOWS = { { 0.25, 0.74, 1.08, 0 }, { 0.4, 0.62, 1.08, 0 }, { 0.6, 0.45, 1.12, 0 }, { 0.8, 0.32, 1.16, 2 }, { 1, 0.24, 1.28, 4 } }

-- Where everything is on a card: the picture { x, y, size } from its middle, the stars { x, y, size, 0.5 if x is their middle }, and the
-- texts { x, y, width, height, size, where they are in that }. what is the amount of a stat, and of its name. Without of, what is both.
local function layout(amount, wide, high)
	if amount == 1 then
		local size = high - 28
		local left = size + 30
		local rest = wide - left - 12
		return {
			wide = wide, high = high, picture = { high / 2, high / 2, size }, stars = { left, high * 0.52, 21, 0 },
			name = { left, 8, rest, high * 0.47 - 8, 24, X.Left, Y.Bottom }, what = { left, high * 0.68, rest, high * 0.24, 24, X.Left, Y.Center },
		}
	elseif amount == 2 then
		wide = (wide - GAP) / 2
		local size = high * 0.54
		local left = size + 23
		local rest = wide - left - 6
		return {
			wide = wide, high = high, picture = { 12 + size / 2, 12 + size / 2, size }, stars = { left, 15, 17, 0 },
			what = { left, high * 0.23, rest, high * 0.2, 27, X.Left, Y.Center }, of = { left, high * 0.42, rest, high * 0.15, 17, X.Left, Y.Center },
			name = { 12, size + 14, wide - 20, high - size - 20, 18, X.Left, Y.Center },
		}
	elseif amount == 3 then
		wide = (wide - 2 * GAP) / 3
		local size, star = high * 0.38, 14
		return {
			wide = wide, high = high, picture = { wide / 2, 9 + size / 2, size }, stars = { wide / 2, size + 12, star, 0.5 },
			name = { 6, size + star + 13, wide - 12, high * 0.26, 16, X.Center, Y.Center }, what = { 4, high * 0.82, wide - 8, high * 0.15, 17, X.Center, Y.Center },
		}
	end
	wide, high = (wide - GAP) / 2, (high - 8) / 2
	local size, star = high - 14, 11
	local left = size + 17
	local rest = wide - left - 5
	return {
		wide = wide, high = high, picture = { 7 + size / 2, high / 2, size }, stars = { 7 + size / 2, high - star - 5, star, 0.5 },
		name = { left, 4, rest, high * 0.56, 16, X.Left, Y.Center }, what = { left, high * 0.63, rest, high * 0.3, 16, X.Left, Y.Center },
	}
end

-- Where the middle of the i-th one is.
local function seatOf(i, amount, plan, wide, high)
	if amount <= 3 then return UDim2.fromOffset(wide / 2 + (i - (amount + 1) / 2) * (plan.wide + GAP), high / 2) end
	local side = i == amount and i % 2 == 1 and 0 or (i - 1) % 2 - 0.5
	return UDim2.fromOffset(wide / 2 + side * (plan.wide + GAP), plan.high / 2 + (i - 1) // 2 * (plan.high + 8))
end

-- The side with what it is. While a card turns, its ground and its picture get as narrow as it is. Words can't: they only get smaller,
-- and so does all else. Returns the side, its ground, and the scales of what gets smaller.
local function face(body, drop, plan, color)
	local side = frame(body, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
	local light, dark, large, twinkles = table.unpack(SHOWS[drop.rarity])
	local ground = frame(side, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ClipsDescendants = true })
	UIKit.round(ground, 14)
	UIKit.stroke(ground, color:Lerp(WHITE, 0.25), 2.5)
	new("UIGradient", { Rotation = 25, Color = ColorSequence.new(color:Lerp(INK, dark), INK:Lerp(color, 0.12)) }, ground)
	local scales = {}
	local function layer(z)
		local holder = frame(side, { AnchorPoint = CENTER, Position = HALF, Size = UDim2.fromOffset(plan.wide, plan.high), BackgroundTransparency = 1, ZIndex = z })
		table.insert(scales, new("UIScale", {}, holder))
		return holder
	end
	local small, front = layer(2), layer(4) -- behind the picture and before it

	local x, y, size = table.unpack(plan.picture)
	local seat, spot = UDim2.fromScale(x / plan.wide, y / plan.high), UDim2.fromOffset(x, y)
	local function across(times) return UDim2.fromScale(size * times / plan.wide, size * times / plan.high) end
	image(ground, { Image = Images.glow, ImageColor3 = color:Lerp(WHITE, 0.15), ImageTransparency = 1 - 0.85 * light, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = seat, Size = across(2.3) })
	if drop.rarity >= 4 then
		Ambience.spin(image(small, { Image = Images.sigil, ImageColor3 = color:Lerp(WHITE, 0.6), ImageTransparency = 0.55, AnchorPoint = CENTER, Position = spot, Size = UDim2.fromOffset(size * 1.12, size * 1.12), ZIndex = 0 }), 40)
	end
	if drop.slot then
		local painted = image(side, { Image = Gear.image({ Slot = drop.slot, Rarity = drop.rarity }), ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = seat, Size = across(large), ZIndex = 3 })
		Ambience.breathe(painted, 1.7, { Position = seat + UDim2.fromScale(0, 0.03) })
	else
		CardFace(small, size * 0.8, drop.id, drop.rank, { AnchorPoint = CENTER, Position = spot, ZIndex = 3 }, true)
	end
	for i = 1, twinkles do
		local angle = math.rad(i * 137.5 - 80)
		local star = image(front, { Image = Images.sparkle, AnchorPoint = CENTER, Position = spot + UDim2.fromOffset(math.cos(angle) * size * 0.58, math.sin(angle) * size * 0.5), ZIndex = 5 })
		Ambience.breathe(star, 0.5 + 0.17 * i, { Size = UDim2.fromOffset(size * 0.24, size * 0.24) })
	end

	local left, top, star, middle = table.unpack(plan.stars)
	UIKit.stars(front, drop.rarity, star, { AnchorPoint = Vector2.new(middle, 0), Position = UDim2.fromOffset(left, top), ZIndex = 4 })
	local function write(text, place, tone)
		label(front, { Text = text, FontFace = BOLD, TextSize = place[5], TextColor3 = tone, TextWrapped = true, TextXAlignment = place[6], TextYAlignment = place[7], Position = UDim2.fromOffset(place[1], place[2]), Size = UDim2.fromOffset(place[3], place[4]), ZIndex = 4 })
	end
	write(drop.name, plan.name, WHITE)
	local note = drop.note or drop.coins and `Bag full: +{drop.coins} Coins`
	if note then
		local place = table.clone(plan.what)
		if plan.of then place[4], place[5] = plan.of[2] + plan.of[4] - place[2], plan.of[5] + 2 end
		write(note, place, GOLD)
	else
		local stat = drop.stats[1]
		local much = string.format("+%g%s", stat[2], stat[3] or "")
		write(plan.of and much or `{much} {stat[1]}`, plan.what, GREEN)
		if plan.of then write(stat[1], plan.of, MUTED) end
	end
	return side, ground, scales
end

-- The other side: dark with a star, and only its edge tells how good it is.
local function backSide(body, plan, color)
	local back = frame(body, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ClipsDescendants = true })
	UIKit.round(back, 14)
	UIKit.stroke(back, color, 2, 0.1)
	new("UIGradient", { Rotation = 60, Color = ColorSequence.new(UIKit.PANEL:Lerp(color, 0.12), INK) }, back)
	local shape = plan.high / plan.wide
	image(back, { Image = Images.sigil, ImageColor3 = color:Lerp(WHITE, 0.3), ImageTransparency = 0.6, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = HALF, Size = UDim2.fromScale(1.25 * shape, 1.25) })
	image(back, { Image = Images.star, ImageColor3 = GOLD, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = HALF, Size = UDim2.fromScale(0.36 * shape, 0.36), ZIndex = 2 })
	return back
end

-- Rays that reach out from behind the best cards, all of a different length. Returns their scale.
local function raysBehind(place, color, high)
	local wheel = frame(place, { AnchorPoint = CENTER, Position = HALF, BackgroundTransparency = 1, ZIndex = 0 })
	for i = 1, 11 do
		local angle, long = (i + 0.7 * math.random()) / 11 * 2 * math.pi, high * (0.8 + 0.5 * math.random())
		image(wheel, {
			Image = Images.streak, ImageColor3 = color:Lerp(WHITE, 0.25), ImageTransparency = 0.3 + 0.35 * math.random(), ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Rotation = math.deg(angle) + 180,
			Position = UDim2.fromOffset(math.cos(angle) * long * 0.75, math.sin(angle) * long * 0.75), Size = UDim2.fromOffset(long, high * (0.2 + 0.2 * math.random())),
		})
	end
	Ambience.spin(wheel, 80)
	return new("UIScale", {}, wheel)
end

-- Little lights fly off from a card.
local function sparks(place, plan, color, amount)
	for i = 1, amount do
		local angle, size = i / amount * math.pi * 2 + math.random() * 0.5, 14 + 16 * math.random()
		local far = 0.55 + 0.3 * math.random()
		local x, y = math.cos(angle), math.sin(angle)
		local light = image(place, { Image = Images.sparkle, ImageColor3 = i % 3 == 0 and WHITE or color, AnchorPoint = CENTER, Position = HALF + UDim2.fromOffset(x * plan.wide * 0.4, y * plan.high * 0.4), Size = UDim2.fromOffset(size, size), Rotation = math.random(0, 45), ZIndex = 6 })
		tween(light, 0.55 + 0.3 * math.random(), { Position = HALF + UDim2.fromOffset(x * (plan.wide * 0.5 + 80 * far), y * (plan.high * 0.5 + 60 * far)), Size = UDim2.fromOffset(2, 2) }).Completed:Once(function() light:Destroy() end)
	end
end

-- block: where they go, as wide and high as given. clock: see BattleResult. from: when the first one turns over. Returns when the last
-- one lies there open.
return function(block, wide, high, clock, from, drops)
	local plan = layout(#drops, wide, high)
	for i, drop in drops do
		local color, start = Gear.colors[drop.rarity], from + (i - 1) * APART
		local best = drop.rarity == 5
		local seat = seatOf(i, #drops, plan, wide, high)
		local place = frame(block, { AnchorPoint = CENTER, Position = seat, Size = UDim2.fromOffset(plan.wide, plan.high), BackgroundTransparency = 1, ZIndex = best and 1 or 2 })
		local lift = new("UIScale", {}, place)
		local glow = image(place, { Image = Images.glow, ImageColor3 = color, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = HALF, Size = UDim2.fromScale(1.5, 1.9), ZIndex = 0 })
		local rays = best and raysBehind(place, color, plan.high)
		local body = frame(place, { AnchorPoint = CENTER, Position = HALF, BackgroundTransparency = 1, ZIndex = 2 })
		local back = backSide(body, plan, color)
		local side, ground, scales = face(body, drop, plan, color)
		if best then
			clock.plan(start - TREMBLE, TREMBLE, function(share)
				place.Position = seat + UDim2.fromOffset(share < 1 and 3.5 * share * math.sin(share * 26) or 0, 0)
				lift.Scale = 1 + 0.07 * share
			end)
		end
		clock.plan(start, TURN, function(share)
			local turned = TweenService:GetValue(share, STYLE.Sine, Enum.EasingDirection.InOut)
			local open = math.max(0.05, math.abs(math.cos(math.pi * turned)))
			back.Visible, side.Visible = turned < 0.5, turned >= 0.5
			body.Size = UDim2.fromScale(open, 1)
			for _, scale in scales do scale.Scale = open end
			lift.Scale = 1 + (best and 0.07 * (1 - turned) or 0) + 0.07 * math.sin(math.pi * turned)
			local lit = math.max(0, 2 * turned - 1)
			glow.ImageTransparency = 0.8 - (drop.rarity >= 4 and 0.45 or 0.25) * lit
			if rays then rays.Scale = lit end
		end)
		clock.plan(start + TURN * 0.6, GLEAM, Gleam(ground, plan.high * 0.55))
		clock.at(start, function() Audio.play("result.drop", 0.7 + 0.15 * drop.rarity) end)
		clock.at(start + TURN * 0.45, function() sparks(place, plan, color, 4 + 3 * drop.rarity) end)
	end
	return from + (#drops - 1) * APART + TURN
end
