-- A team card that a guardian left behind, after the result of a battle: it lies there face down, turns over in a flash, and
-- tells what it does. drop: as from CardRules.drop. onDone() runs when the player goes on.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Cards = require(Data.Cards)
local Gear = require(Data.Gear)
local Images = require(Data.Images)
local Ambience = require(script.Parent.Ambience)
local Audio = require(script.Parent.Audio)
local CardFace = require(script.Parent.CardFace)
local Effects = require(script.Parent.Effects)
local Gleam = require(script.Parent.Gleam)
local UIKit = require(script.Parent.UIKit)

local new, tween, label, image, frame = UIKit.new, UIKit.tween, UIKit.label, UIKit.image, UIKit.frame
local INK, GOLD, WHITE = UIKit.INK, UIKit.GOLD, UIKit.WHITE
local CENTER = Vector2.new(0.5, 0.5)
local STYLE, IN = Enum.EasingStyle, Enum.EasingDirection.In

local WIDE, TALL = 333, 453
local SEAT, MOVED = UDim2.fromScale(0.5, 0.5), UDim2.new(0.5, -215, 0.5, 0) -- it turns over in the middle, and then there is what it does beside it
local MOVES = 0.35
local SHINES = 2 -- seconds from one light that sweeps over it to the next
local WAITS, TURNS = 0.75, 0.13 -- seconds until it turns over, and for each half of that
local TREMBLES = 0.4 -- for so many seconds before that it can hardly wait

-- Little stars fly off to all sides.
local function sparks(parent, color)
	for i = 1, 22 do
		local angle, far, size = i / 22 * math.pi * 2 + math.random() * 0.3, 190 + 170 * math.random(), 16 + 24 * math.random()
		local light = image(parent, { Image = Images.sparkle, ImageColor3 = i % 3 == 0 and WHITE or color, AnchorPoint = CENTER, Position = SEAT, Size = UDim2.fromOffset(size, size), Rotation = math.random(0, 45), ZIndex = 5 })
		tween(light, 0.6 + 0.5 * math.random(), { Position = SEAT + UDim2.fromOffset(math.cos(angle) * far * 1.25, math.sin(angle) * far * 0.9), Size = UDim2.fromOffset(2, 2) }).Completed:Once(function() light:Destroy() end)
	end
end

-- What rises around the card for as long as one looks at it: a picture, its colour, and how large it is. All others have sparks
local RISES = {
	GoldenNet = { Images.goods.Coins, WHITE, 40 }, EmberDawn = { Images.Ember, Color3.fromRGB(255, 170, 84), 26 }, LastLighthouse = { Images.Ember, GOLD, 26 }, KindledStars = { Images.starlet, GOLD, 28 },
	RisingTide = { Images.bubble, WHITE, 30 }, HarborWall = { Images.bubble, WHITE, 30 }, FullSails = { Images.bubble, WHITE, 30 }, SixthStar = { Images.starlet, GOLD, 30 }, StarChart = { Images.starlet, GOLD, 24 },
	ColdThunder = { Images.shard, Color3.fromRGB(190, 228, 255), 26 },
}
local EACH = 0.32 -- seconds from one to the next
local function rise(holder, id, color)
	local info = RISES[id] or { Images.sparkle, color:Lerp(WHITE, 0.4), 34 }
	while holder.Parent do
		local left = math.random() < 0.5 and -1 or 1
		local x, size = left * (WIDE / 2 - 20 + 90 * math.random()), info[3] * (0.6 + 0.6 * math.random())
		local thing = image(holder, { Image = info[1], ImageColor3 = info[2], ImageTransparency = 0.1, AnchorPoint = CENTER, Position = UDim2.fromOffset(x, TALL * (0.5 - 0.35 * math.random())), Size = UDim2.fromOffset(size, size), Rotation = math.random(-25, 25) })
		tween(thing, 2.6, { Position = thing.Position + UDim2.fromOffset(left * 24, -TALL * 0.7), ImageTransparency = 1, Rotation = math.random(-60, 60) }, STYLE.Sine, Enum.EasingDirection.Out).Completed:Once(function() thing:Destroy() end)
		task.wait(EACH)
	end
end

return function(root, drop, onDone)
	local color = Gear.colors[drop.rarity]
	local sheet = new("TextButton", { Name = "CardReveal", Position = UDim2.fromOffset(-200, -60), Size = UDim2.new(1, 400, 1, 120), BackgroundColor3 = INK, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 30 }, root)
	tween(sheet, 0.25, { BackgroundTransparency = 0.12 })
	local glow = image(sheet, { Image = Images.glow, ImageColor3 = color, ImageTransparency = 0.6, AnchorPoint = CENTER, Position = SEAT, Size = UDim2.fromOffset(360, 360) })
	local wheel = image(sheet, { Image = Images.sigil, ImageColor3 = color, ImageTransparency = 1, AnchorPoint = CENTER, Position = SEAT, Size = UDim2.fromOffset(300, 300) })
	Ambience.spin(wheel, 50)
	-- The wheel turns behind the card and gets lost in the dark beside it, where one reads
	local dark = frame(sheet, { AnchorPoint = Vector2.new(0, 0.5), Position = MOVED + UDim2.fromOffset(WIDE / 2 - 20, 0), Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 1, ZIndex = 2 })
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.09, 0.1), NumberSequenceKeypoint.new(1, 0) }) }, dark)

	local back = frame(sheet, { AnchorPoint = CENTER, Position = SEAT, Size = UDim2.fromOffset(WIDE, TALL), BackgroundColor3 = WHITE, ZIndex = 3 })
	UIKit.round(back, 18)
	UIKit.stroke(back, GOLD, 2, 0.2)
	new("UIGradient", { Rotation = 60, Color = ColorSequence.new(UIKit.PANEL, INK) }, back)
	image(back, { Image = Images.sigil, ImageColor3 = GOLD, ImageTransparency = 0.45, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.66), ZIndex = 3 })
	image(back, { Image = Images.star, ImageColor3 = GOLD, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.36, 0.26), ZIndex = 3 })
	UIKit.pop(back)
	Audio.play("result.drop", 0.8)
	tween(glow, WAITS, { ImageTransparency = 0.2, Size = UDim2.fromOffset(560, 560) }, STYLE.Quad, IN)
	task.delay(WAITS - TREMBLES, function()
		tween(back, TREMBLES, { Size = UDim2.fromOffset(WIDE * 1.07, TALL * 1.07) }, STYLE.Quad, IN)
		for i = 1, 8 do
			back.Rotation = (i % 2 * 2 - 1) * i * 0.3
			task.wait(TREMBLES / 8)
		end
		back.Rotation = 0
	end)

	local keys
	local function leave()
		if not keys then return end
		keys:Destroy()
		keys = nil
		onDone()
	end
	task.delay(WAITS, function()
		tween(back, TURNS, { Size = UDim2.fromOffset(0, TALL) }, STYLE.Quad, IN).Completed:Wait()
		back:Destroy()
		Audio.play("grow.great")
		-- Like through a gap that opens, because a picture can't be made narrower as a whole
		local gap = frame(sheet, { AnchorPoint = CENTER, Position = SEAT, Size = UDim2.fromOffset(0, TALL + 12), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 3 })
		local face = CardFace(gap, WIDE, drop.id, drop.rank, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5) }, true)
		UIKit.stroke(face, color:Lerp(WHITE, 0.3), 2.5)
		local flash = image(sheet, { Image = Images.glow, ImageColor3 = WHITE, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = SEAT, Size = UDim2.fromOffset(90, TALL * 1.9), ZIndex = 4 })
		tween(flash, 0.4, { ImageTransparency = 1, Size = UDim2.fromOffset(560, TALL * 1.3) })
		tween(gap, TURNS * 1.6, { Size = UDim2.fromOffset(WIDE + 12, TALL + 12) })
		local gleam = Gleam(face, WIDE * 0.45)
		task.delay(TURNS * 2.5, function()
			while face:IsDescendantOf(root) do
				Effects.animate(0.6, gleam)
				task.wait(SHINES - 0.6)
			end
		end)
		tween(wheel, 0.7, { ImageTransparency = 0.45, Size = UDim2.fromOffset(780, 780) })
		tween(glow, 0.5, { Size = UDim2.fromOffset(960, 960), ImageTransparency = 0.35 })
		sparks(sheet, color)
		task.wait(TURNS * 1.6)
		tween(dark, 0.4, { BackgroundTransparency = 0 })
		for _, thing in { gap, wheel, glow } do tween(thing, MOVES, { Position = MOVED }) end
		task.delay(MOVES, function() -- and there it floats
			if not gap.Parent then return end
			Ambience.breathe(gap, 1.9, { Position = MOVED - UDim2.fromOffset(0, 9) })
			Ambience.breathe(new("UIScale", {}, face), 2.6, { Scale = 0.975 })
			rise(frame(sheet, { Name = "Rising", Position = MOVED, BackgroundTransparency = 1, ZIndex = 2 }), drop.id, color)
		end)

		-- What it does, beside it
		local words = MOVED + UDim2.fromOffset(WIDE / 2 + 44, 0)
		local function line(high, tall, properties)
			properties.AnchorPoint, properties.Position, properties.Size, properties.ZIndex = Vector2.new(0, 0.5), words + UDim2.fromOffset(0, high), UDim2.fromOffset(410, tall), 3
			properties.TextWrapped = true
			return label(sheet, properties)
		end
		local title = line(-92, 44, { Text = drop.rank == 1 and "New team card" or `Your card rises to rank {drop.rank}`, FontFace = UIKit.TITLE, TextSize = drop.rank == 1 and 36 or 28, TextColor3 = GOLD })
		local text = line(-22, 84, { Text = Cards.text(drop.id, drop.rank), FontFace = UIKit.BOLD, TextSize = 24 })
		local where = line(40, 24, { Text = "You find all of them under Team, Cards.", TextSize = 16, TextColor3 = UIKit.MUTED })
		for i, thing in { title, text, where } do UIKit.glide(thing, 40, 0, i * 0.05) end
		local size = UIKit.onPhone() and UDim2.fromOffset(280, 66) or UDim2.fromOffset(230, 54)
		UIKit.pop(UIKit.textButton(sheet, { Name = "Take", Text = "Take it", TextSize = 20, AnchorPoint = CENTER, Position = words + UDim2.fromOffset(size.X.Offset / 2, 112), Size = size, ZIndex = 3 }, leave))
		keys = UIKit.keys({ Take = { Enum.KeyCode.Space, Enum.KeyCode.Return, Enum.KeyCode.ButtonA } }, 3600, leave)
		sheet.Destroying:Once(function()
			if keys then keys:Destroy() end
		end)
	end)
end
