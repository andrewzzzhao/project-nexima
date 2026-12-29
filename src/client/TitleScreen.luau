-- The title that covers the screen while the game loads.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Ambience = require(script.Parent.Ambience)
local ScreenFx = require(script.Parent.ScreenFx)
local UIKit = require(script.Parent.UIKit)

local TitleScreen = {}

local new, label, image, frame, tween = UIKit.new, UIKit.label, UIKit.image, UIKit.frame, UIKit.tween
local GOLD, WHITE, INK = UIKit.GOLD, UIKit.WHITE, UIKit.INK
local CENTER, MIDDLE = Vector2.new(0.5, 0.5), Enum.TextXAlignment.Center
local LOGO = UDim2.fromScale(0.5, 0.43) -- where the middle of the name is
local LONG, BELOW = 380, 142 -- pixels: how long the bar is, and how far below that
local CURTAIN = { Color3.fromRGB(255, 236, 200), Color3.fromRGB(236, 150, 220), Color3.fromRGB(58, 42, 130) } -- the stars that lead to the island
local random = Random.new()

local function square(size) return UDim2.fromOffset(size, size) end

-- A row of clouds along the bottom of the screen. They drift from side to side.
local function clouds(parent, size, below, color)
	for i = 0, 11 do
		local cloud = image(parent, { Image = Images.puff, ImageColor3 = color, AnchorPoint = CENTER, Position = UDim2.new(i / 11, 0, 1, below + random:NextNumber(-0.1, 0.1) * size), Size = square(size * random:NextNumber(0.85, 1.3)) })
		Ambience.breathe(cloud, random:NextNumber(9, 15), { Position = cloud.Position + UDim2.fromOffset(random:NextNumber(30, 70), random:NextNumber(-10, 10)) })
	end
end

-- The night sky: wheels of signs that turn behind the name, twinkling stars, and clouds far below.
local function sky(root)
	local back = frame(root, { Name = "Sky", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, Active = true, ZIndex = 0 })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, INK), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(58, 42, 130)), ColorSequenceKeypoint.new(1, Color3.fromRGB(196, 112, 190)) }) }, back)
	image(back, { Image = Images.galaxy, ImageTransparency = 0.45, ScaleType = Enum.ScaleType.Crop, Size = UDim2.fromScale(1, 1) })
	image(back, { Image = Images.glow, ImageColor3 = Color3.fromRGB(170, 110, 255), ImageTransparency = 0.3, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = LOGO, Size = UDim2.fromOffset(1500, 900) })
	for _, wheel in { { size = 640, clear = 0.7, turn = 240 }, { size = 1120, clear = 0.88, turn = -300 } } do
		Ambience.spin(image(back, { Image = Images.sigil, ImageColor3 = GOLD, ImageTransparency = wheel.clear, AnchorPoint = CENTER, Position = LOGO, Size = square(wheel.size) }), wheel.turn)
	end
	for _ = 1, 28 do
		local star = image(back, { Image = Images.sparkle, ImageTransparency = random:NextNumber(0, 0.4), AnchorPoint = CENTER, Position = UDim2.fromScale(random:NextNumber(), random:NextNumber(0, 0.85)), Size = square(random:NextNumber(10, 40)) })
		Ambience.breathe(star, random:NextNumber(0.8, 2.6), { ImageTransparency = 0.95 })
	end
	clouds(back, 330, 0, Color3.fromRGB(112, 74, 178))
	clouds(back, 300, 34, Color3.fromRGB(168, 112, 210))
	clouds(back, 280, 74, Color3.fromRGB(240, 190, 236))
	return back
end

-- Lets a star fall across the sky now and then, until the sky is gone.
local function fallingStars(back)
	while true do
		task.wait(random:NextNumber(0.6, 2.6))
		if not back.Parent then return end
		local x, y = random:NextNumber(0.3, 1.1), random:NextNumber(-0.05, 0.3)
		local star = image(back, { Image = Images.streak, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Rotation = 148, Position = UDim2.fromScale(x, y), Size = UDim2.fromOffset(280, 14) })
		tween(star, 0.9, { Position = UDim2.new(x, -700, y, 437), ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Wait()
		star:Destroy()
	end
end

local function logo(root)
	local box = frame(root, { AnchorPoint = CENTER, Position = LOGO, Size = UDim2.fromOffset(900, 210), BackgroundTransparency = 1 })
	label(box, { Text = "P R O J E C T", FontFace = UIKit.BOLD, TextSize = 24, TextColor3 = GOLD, TextXAlignment = MIDDLE, Size = UDim2.new(1, 0, 0, 34) })
	UIKit.ornament(box, UDim2.new(0.5, 0, 0, 18), 118, 170)
	local point = ColorSequenceKeypoint.new
	UIKit.logo(box, {
		text = "NEXIMA", size = 136, side = Color3.fromRGB(92, 58, 168),
		colors = ColorSequence.new({ point(0, WHITE), point(0.35, WHITE), point(0.62, Color3.fromRGB(255, 226, 170)), point(1, Color3.fromRGB(255, 150, 214)) }),
	}, { Position = UDim2.new(0.5, 0, 0, 111) })
end

function TitleScreen.show()
	local root, gui = UIKit.screen("Title", 100)
	gui.ScreenInsets = Enum.ScreenInsets.None -- all the way to the edges, also next to a phone's camera
	task.spawn(fallingStars, sky(root))
	logo(root)

	local bar = frame(root, { Name = "Bar", AnchorPoint = CENTER, Position = LOGO + UDim2.fromOffset(0, BELOW), Size = UDim2.fromOffset(LONG, 5), BackgroundColor3 = INK, BackgroundTransparency = 0.45 })
	UIKit.round(bar)
	local fill = frame(bar, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GOLD })
	UIKit.round(fill)
	local tip = image(bar, { Image = Images.sparkle, AnchorPoint = CENTER, Position = UDim2.fromScale(0, 0.5), Size = square(44) })
	local status = UIKit.outlined(label(root, { Text = "Crossing the Sea of Stars…", FontFace = UIKit.BOLD, TextSize = 17, TextXAlignment = MIDDLE, AnchorPoint = CENTER, Position = LOGO + UDim2.fromOffset(0, 174), Size = UDim2.fromOffset(500, 24) }))
	Ambience.breathe(status, 0.9, { TextTransparency = 0.5 })
	ReplicatedFirst:RemoveDefaultLoadingScreen()

	local title = {}

	-- How much is loaded, from 0 to 1.
	function title.progress(share)
		tween(fill, 0.3, { Size = UDim2.fromScale(share, 1) })
		tween(tip, 0.3, { Position = UDim2.fromScale(share, 0.5) })
	end

	-- The light at the end of the bar flies to the middle and becomes the star that covers the title. Then a star opens over
	-- the island. onCover runs while nothing behind it can be seen yet.
	function title.close(onCover)
		tip.Parent, tip.ZIndex, tip.Position = root, 3, LOGO + UDim2.fromOffset(LONG / 2, BELOW)
		tween(tip, 0.4, { Position = UDim2.fromScale(0.5, 0.5), Size = square(130), Rotation = 180 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Wait()
		gui.DisplayOrder = 49 -- below that star
		ScreenFx.close(CURTAIN, 0.6)
		gui:Destroy()
		onCover()
		ScreenFx.open(CURTAIN, 0.7)
		task.wait(0.75)
	end
	return title
end

return TitleScreen
