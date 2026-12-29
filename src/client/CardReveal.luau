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
local CENTER, MIDDLE = Vector2.new(0.5, 0.5), Enum.TextXAlignment.Center
local STYLE, IN = Enum.EasingStyle, Enum.EasingDirection.In

local WIDE, TALL = 208, 283
local SEAT = UDim2.fromScale(0.5, 0.36)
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

return function(root, drop, onDone)
	local color = Gear.colors[drop.rarity]
	local sheet = new("TextButton", { Name = "CardReveal", Position = UDim2.fromOffset(-200, -60), Size = UDim2.new(1, 400, 1, 120), BackgroundColor3 = INK, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 30 }, root)
	tween(sheet, 0.25, { BackgroundTransparency = 0.12 })
	local glow = image(sheet, { Image = Images.glow, ImageColor3 = color, ImageTransparency = 0.6, AnchorPoint = CENTER, Position = SEAT, Size = UDim2.fromOffset(360, 360) })
	local wheel = image(sheet, { Image = Images.sigil, ImageColor3 = color, ImageTransparency = 1, AnchorPoint = CENTER, Position = SEAT, Size = UDim2.fromOffset(300, 300) })
	Ambience.spin(wheel, 50)
	-- The wheel rises behind the card and gets lost in the dark below it, where one reads
	local dark = frame(sheet, { AnchorPoint = Vector2.new(0.5, 0), Position = SEAT + UDim2.fromOffset(0, TALL / 2 - 40), Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 1, ZIndex = 2 })
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.09, 0.1), NumberSequenceKeypoint.new(1, 0) }) }, dark)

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
		task.delay(TURNS * 2.5, Effects.animate, 0.6, gleam)
		tween(wheel, 0.7, { ImageTransparency = 0.45, Size = UDim2.fromOffset(620, 620) })
		tween(dark, 0.4, { BackgroundTransparency = 0 })
		tween(glow, 0.5, { Size = UDim2.fromOffset(820, 820), ImageTransparency = 0.35 })
		sparks(sheet, color)

		local title = label(sheet, { Text = drop.rank == 1 and "New team card" or `Your card rises to rank {drop.rank}`, FontFace = UIKit.TITLE, TextSize = 30, TextColor3 = GOLD, TextXAlignment = MIDDLE, AnchorPoint = CENTER, Position = SEAT + UDim2.fromOffset(0, TALL / 2 + 42), Size = UDim2.fromOffset(700, 40), ZIndex = 3 })
		local text = label(sheet, { Text = Cards.text(drop.id, drop.rank), FontFace = UIKit.BOLD, TextSize = 20, TextWrapped = true, TextXAlignment = MIDDLE, AnchorPoint = CENTER, Position = SEAT + UDim2.fromOffset(0, TALL / 2 + 82), Size = UDim2.fromOffset(760, 30), ZIndex = 3 })
		local where = label(sheet, { Text = "You find all of them under Team, Cards.", TextSize = 15, TextColor3 = UIKit.MUTED, TextXAlignment = MIDDLE, AnchorPoint = CENTER, Position = SEAT + UDim2.fromOffset(0, TALL / 2 + 112), Size = UDim2.fromOffset(700, 22), ZIndex = 3 })
		for i, line in { title, text, where } do UIKit.glide(line, 0, 26, i * 0.05) end
		local size = UIKit.onPhone() and UDim2.fromOffset(280, 66) or UDim2.fromOffset(230, 54)
		UIKit.pop(UIKit.textButton(sheet, { Name = "Take", Text = "Take it", TextSize = 20, AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 1, -118), Size = size, ZIndex = 3 }, leave))
		keys = UIKit.keys({ Take = { Enum.KeyCode.Space, Enum.KeyCode.Return, Enum.KeyCode.ButtonA } }, 3600, leave)
		sheet.Destroying:Once(function()
			if keys then keys:Destroy() end
		end)
	end)
end
