-- The painted picture on a team card: a sky in two colours, and before it what its name tells of, put together from pictures that the
-- game has already. The thing itself comes last.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local UIKit = require(script.Parent.UIKit)

local CENTER, WHITE = Vector2.new(0.5, 0.5), Color3.new(1, 1, 1)
local rgb = Color3.fromRGB
local GOLD, FOAM, NIGHT, DEEP = rgb(255, 214, 130), rgb(214, 244, 255), rgb(26, 22, 78), rgb(20, 46, 110)
local things, goods = Images.things, Images.goods

-- One thing in it: its picture, where its middle is and how wide it is, as shares of the picture, how far it is turned, its colour, how
-- clear it is, and the rest: high = how high, if it isn't as high as wide; cell = where the square part of it begins that is taken
local function thing(picture, x, y, wide, turn, color, clear, more)
	local info = more or {}
	info.picture, info.x, info.y, info.wide, info.turn, info.color, info.clear = picture, x, y, wide, turn or 0, color or WHITE, clear or 0
	return info
end
local function glow(x, y, wide, color, clear) return thing(Images.glow, x, y, wide, 0, color, clear) end
local function twinkle(x, y, wide, color) return thing(Images.sparkle, x, y, wide, 0, color) end
local function cloud(x, y, wide, color, clear) return thing(Images.puff, x, y, wide, 0, color, clear) end
-- A beam of light that is widest at its far end: turn = where that is, in degrees from the right
local function ray(x, y, long, wide, turn, color, clear)
	local way = math.rad(turn)
	return thing(Images.streak, x + math.cos(way) * long / 2, y + math.sin(way) * long / 2, long, turn, color, clear, { high = wide })
end
local function flame(x, y, size, which) return thing(Images.flames, x, y, size, 0, WHITE, 0, { cell = { which % 4 * 256, which // 4 * 256 } }) end
local function bolt(x, y, size, turn, which) return thing(Images.bolt, x, y, size, turn, rgb(214, 236, 255), 0, { cell = { which % 2 * 256, which // 2 * 256 } }) end
-- The sea from one side to the other. The picture of the water runs from top to bottom, so it lies on its side
local function sea(y, tone, tilt) return thing(Images.stream, 0.5, y, 0.34, 90 + (tilt or 0), tone, 0, { high = 1.5 }) end

-- top and foot of the sky, how many stars there are in it (0 to 1), and the things from the back to the front
local PICTURES = {
	RisingTide = { rgb(38, 84, 176), rgb(142, 214, 240), 0.5, {
		glow(0.55, 0.4, 1.3, FOAM, 0.35), sea(0.74, rgb(150, 190, 235), -5), thing(things.TideBlade, 0.5, 0.45, 0.86, -12), sea(0.92, WHITE, 4),
		cloud(0.36, 0.8, 0.22, FOAM, 0.1), cloud(0.5, 0.83, 0.26, WHITE, 0.05), cloud(0.63, 0.81, 0.18, FOAM, 0.15), twinkle(0.8, 0.2, 0.26),
	} },
	HarborWall = { rgb(48, 62, 150), rgb(255, 190, 150), 0.4, {
		glow(0.5, 0.62, 1.5, rgb(255, 206, 150), 0.35), sea(0.8, rgb(160, 180, 230), 3), thing(things.HarborShield, 0.5, 0.47, 0.88), sea(1, WHITE, -4),
		cloud(0.22, 0.88, 0.26, FOAM, 0.1), cloud(0.8, 0.86, 0.3, FOAM, 0.1),
	} },
	FullSails = { rgb(44, 110, 208), rgb(190, 232, 250), 0.15, {
		cloud(0.16, 0.3, 0.4, WHITE, 0.3), cloud(0.88, 0.44, 0.46, WHITE, 0.35), ray(0.02, 0.56, 0.9, 0.05, 0, WHITE, 0.3), thing(goods.Cloak3, 0.5, 0.46, 0.84, -6),
		ray(0.3, 0.3, 0.7, 0.04, 0, WHITE, 0.2), sea(0.96, WHITE, 4),
	} },
	StarChart = { NIGHT, rgb(92, 84, 190), 1, {
		glow(0.5, 0.48, 1.2, rgb(150, 160, 255), 0.4), thing(Images.inlay, 0.5, 0.48, 0.86, 12, GOLD), thing(things.Stardust, 0.76, 0.74, 0.42, 10), twinkle(0.24, 0.2, 0.3, GOLD), twinkle(0.8, 0.24, 0.22),
	} },
	GoldenNet = { rgb(22, 74, 150), rgb(24, 38, 98), 0.2, {
		glow(0.5, 0.56, 1.3, GOLD, 0.35), thing(goods.Coins, 0.5, 0.52, 0.76), thing(Images.caustics, 0.5, 0.5, 1.15, 45, GOLD, 0.15), twinkle(0.3, 0.24, 0.3), twinkle(0.76, 0.32, 0.22),
	} },
	FairWind = { rgb(70, 78, 190), rgb(170, 232, 226), 0.3, {
		cloud(0.2, 0.72, 0.5, WHITE, 0.25), cloud(0.84, 0.28, 0.44, WHITE, 0.3), ray(0.02, 0.98, 1.1, 0.12, -45, rgb(190, 255, 236), 0.25), thing(things.GaleSpear, 0.52, 0.48, 0.92), cloud(0.74, 0.88, 0.5, WHITE, 0.15),
	} },
	KeenStars = { NIGHT, rgb(126, 74, 196), 1, {
		glow(0.5, 0.52, 1.3, rgb(196, 150, 255), 0.3), thing(goods.Charm4, 0.5, 0.5, 0.86), twinkle(0.18, 0.26, 0.36), twinkle(0.84, 0.3, 0.28), twinkle(0.16, 0.78, 0.24, GOLD), twinkle(0.86, 0.8, 0.32, GOLD),
	} },
	MorningWatch = { rgb(74, 78, 176), rgb(255, 184, 138), 0.35, {
		glow(0.4, 0.5, 1.5, rgb(255, 224, 160), 0.2), sea(0.9, rgb(190, 180, 230), -3), cloud(0.86, 0.66, 0.44, rgb(255, 214, 200), 0.25), thing(things.LanternStaff, 0.5, 0.46, 0.92), cloud(0.12, 0.86, 0.4, rgb(255, 220, 206), 0.15),
	} },
	KindledStars = { NIGHT, rgb(150, 84, 168), 1, {
		glow(0.5, 0.58, 1.3, rgb(255, 190, 120), 0.3), thing(things.Stardust, 0.5, 0.54, 0.82), twinkle(0.5, 0.12, 0.34, GOLD), twinkle(0.24, 0.24, 0.26, GOLD), twinkle(0.78, 0.22, 0.28, GOLD),
	} },
	EmberDawn = { rgb(112, 46, 110), rgb(255, 156, 84), 0.3, {
		glow(0.5, 0.5, 1.5, rgb(255, 214, 130), 0.2), flame(0.2, 0.62, 0.5, 6), flame(0.8, 0.6, 0.5, 5), thing(things.EmberDust, 0.5, 0.52, 0.86), twinkle(0.2, 0.2, 0.24, GOLD), twinkle(0.82, 0.22, 0.3, GOLD),
	} },
	ColdThunder = { rgb(24, 26, 84), rgb(92, 134, 222), 0.4, {
		cloud(0.26, 0.1, 0.6, rgb(120, 126, 196), 0.1), cloud(0.78, 0.12, 0.6, rgb(104, 110, 184), 0.1), bolt(0.22, 0.42, 0.62, 62, 0), bolt(0.8, 0.44, 0.62, 118, 3), glow(0.5, 0.56, 1.1, rgb(170, 220, 255), 0.35), thing(things.DriftShard, 0.5, 0.56, 0.82),
	} },
	MoonlessNight = { rgb(18, 12, 48), rgb(76, 42, 136), 1, {
		glow(0.5, 0.5, 1.2, rgb(150, 96, 230), 0.4), thing(goods.Cloak4, 0.5, 0.47, 0.88), cloud(0.14, 0.92, 0.5, rgb(84, 60, 150), 0.2), cloud(0.84, 0.92, 0.56, rgb(84, 60, 150), 0.2), twinkle(0.82, 0.18, 0.26),
	} },
	FallingComet = { NIGHT, rgb(196, 92, 168), 1, {
		ray(0.7, 0.72, 1.2, 0.34, 225, GOLD, 0.1), ray(0.7, 0.72, 1.1, 0.14, 225, WHITE, 0.1), glow(0.62, 0.66, 0.9, GOLD, 0.2), thing(things.CometCharm, 0.5, 0.52, 0.9), twinkle(0.72, 0.74, 0.5),
	} },
	SixthStar = { NIGHT, rgb(104, 72, 190), 1, {
		glow(0.5, 0.56, 1.3, GOLD, 0.2), thing(Images.starlet, 0.12, 0.44, 0.16), thing(Images.starlet, 0.28, 0.24, 0.18), thing(Images.starlet, 0.5, 0.14, 0.2), thing(Images.starlet, 0.72, 0.24, 0.18), thing(Images.starlet, 0.88, 0.44, 0.16),
		thing(Images.star, 0.5, 0.6, 0.56, -8, GOLD), twinkle(0.64, 0.46, 0.34),
	} },
	LastLighthouse = { NIGHT, rgb(226, 118, 150), 0.8, {
		ray(0.5, 0.3, 0.8, 0.34, -14, GOLD, 0.25), ray(0.5, 0.3, 0.8, 0.34, 194, GOLD, 0.25), sea(0.86, rgb(120, 130, 200), 2),
		thing(nil, 0.5, 0.62, 0.17, 0, rgb(236, 232, 250), 0, { high = 0.5 }), thing(nil, 0.5, 0.56, 0.17, 0, rgb(92, 104, 206), 0, { high = 0.1 }), thing(nil, 0.5, 0.76, 0.17, 0, rgb(92, 104, 206), 0, { high = 0.1 }),
		thing(nil, 0.5, 0.375, 0.25, 0, rgb(70, 74, 160), 0, { high = 0.035 }), thing(nil, 0.5, 0.29, 0.12, 0, rgb(255, 238, 190), 0, { high = 0.14 }), thing(nil, 0.5, 0.205, 0.2, 0, rgb(70, 74, 160), 0, { high = 0.04 }),
		glow(0.5, 0.29, 0.6, GOLD, 0.1), twinkle(0.5, 0.29, 0.44), sea(1, rgb(200, 210, 250), -4), cloud(0.38, 0.88, 0.24, FOAM, 0.1), cloud(0.6, 0.9, 0.28, FOAM, 0.1),
	} },
}

-- Draws the picture of a card into a frame that cuts off what sticks out. wide, high: how large that is, in units.
return function(parent, id, wide, high)
	local top, foot, stars, list = table.unpack(PICTURES[id])
	local sky = UIKit.frame(parent, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE })
	UIKit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(top, foot) }, sky)
	local night = UIKit.image(parent, {
		Image = Images.galaxy, ImageRectOffset = Vector2.new(120, 0), ImageRectSize = Vector2.new(500 * wide / high, 500), ScaleType = Enum.ScaleType.Stretch,
		Size = UDim2.fromScale(1, 1), ImageTransparency = 1 - 0.6 * stars, ZIndex = 2,
	})
	UIKit.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 1) }, night)
	for i, info in list do
		local place = {
			AnchorPoint = CENTER, Position = UDim2.fromScale(info.x, info.y), Size = UDim2.fromOffset(info.wide * wide, (info.high or info.wide) * wide), Rotation = info.turn, ZIndex = 2 + i,
		}
		if info.picture then
			place.Image, place.ImageColor3, place.ImageTransparency, place.ScaleType = info.picture, info.color, info.clear, Enum.ScaleType.Stretch
			if info.cell then place.ImageRectOffset, place.ImageRectSize = Vector2.new(table.unpack(info.cell)), Vector2.new(256, 256) end
			UIKit.image(parent, place)
		else
			place.BackgroundColor3 = info.color
			UIKit.frame(parent, place)
		end
	end
end
