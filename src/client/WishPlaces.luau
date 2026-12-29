--[[
Where the heroes stand who answer a wish: a place of their own for everyone, at night and built for one view. Everything lies
behind the hero, and the camera looks about along +Z, so what is further left in the picture has a higher X.

A place has: sky { top, high, low, at the horizon }, ground (a color), water (whether that is what they stand on), edge (how far
behind the hero the ground ends, if one can look down there), key (the color of the lamp in front of them), lamp (where that
is), pale (whether their clothes are white, which takes less light), turn (how far they stand turned, in degrees) and
dress(set), which brings everything else. For a 4-star hero also enter
(the first view, { from, at, fov, to where the camera goes on, at }) and beat (after how many seconds of their pose one sees them
close by). For a 5-star hero also column (the color of the light behind them), behind (a view like enter, if they are taller
with what they hold up), dark (whether they need light behind them as they land), eyes (a view like enter, seen from their
head, with another turn if they have one) and last(set), before the picture that stays.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Ambience = require(script.Parent.Ambience)
local Effects = require(script.Parent.Effects)
local RoseWindow = require(script.Parent.RoseWindow)
local Strokes = require(script.Parent.Strokes)
local UIKit = require(script.Parent.UIKit)

local Models = ReplicatedStorage.Shared.Models

local rgb, v3, up = Color3.fromRGB, Vector3.new, Vector3.yAxis
local WHITE = Color3.new(1, 1, 1)
local CENTER = Vector2.new(0.5, 0.5)
local random = Random.new()

local FAR, WIDE, HIGH, DOWN = 80, 700, 170, 12 -- of the sky: how far away it is, how big, and how much of it is below the ground
local HORIZON = 1 - DOWN / HIGH -- where the ground ends on it
local LEVELS = { 108, 44, 15, 0 } -- how high above the ground each of the four colors of a sky is
local LYING = CFrame.Angles(math.pi / 2, 0, 0)
local STARS, PIECE = Rect.new(112, 0, 912, 576), Vector2.new(342, 249) -- the part of its picture that the sky shows, and the size there
local SWORDS = { "Sable", "Kai", "Astra" } -- whose swords stand in the ground around Sable

local Place = {}
Place.__index = Place

---- What the places are made of

function Place:at(x, y, z) return self.middle + v3(x, y, z) end

-- A picture on the sky: x and y are in studs from where the horizon is behind the hero, and so are its sizes.
function Place:paint(name, x, y, wide, high, color, clear, turn)
	local scale = 1024 / WIDE
	return UIKit.image(self.sky, { Image = Images[name], ImageColor3 = color, ImageTransparency = clear, ScaleType = Enum.ScaleType.Stretch, Rotation = turn or 0, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5 - x / WIDE, HORIZON - y / HIGH), Size = UDim2.fromOffset(wide * scale, high * scale) })
end

-- Stars over the whole sky, three pictures side by side. The outer ones are mirrored, so that no edges show.
function Place:stars(clear)
	local size = STARS.Max - STARS.Min
	for i = 0, 2 do
		local mirrored = i ~= 1
		UIKit.image(self.sky, {
			Image = Images.galaxy, ImageTransparency = clear, ScaleType = Enum.ScaleType.Stretch,
			ImageRectOffset = mirrored and Vector2.new(STARS.Max.X, 0) or STARS.Min,
			ImageRectSize = Vector2.new(mirrored and -size.X or size.X, size.Y),
			Position = UDim2.fromOffset(i * PIECE.X - 1, 0), Size = UDim2.fromOffset(PIECE.X, PIECE.Y),
		})
	end
end

-- A picture that lies on the ground: light, or what the water shows of the sky. turn: around itself, in radians.
function Place:lay(name, x, z, wide, deep, color, strength, clear, turn)
	local part, labels = Effects.picture(CFrame.new(self:at(x, 0.05, z)) * CFrame.Angles(0, turn or 0, 0) * LYING, 1, Images[name], color, strength)
	for _, label in labels do label.ImageTransparency = clear or 0 end
	part.Size, part.Parent = v3(wide, deep, 0.05), self.folder
	return part
end

-- Something in one flat color, as it looks against the light.
function Place:shape(piece, x, y, z, height, turn, color, stretch)
	local prop = Effects.prop(self.folder, piece, self:at(x, y, z), height, turn, stretch)
	prop.TextureID, prop.Material, prop.Color = "", Enum.Material.Neon, Effects.neon(color)
	prop:ClearAllChildren()
	return prop
end

-- The same as a plain block.
function Place:block(cframe, size, color, clear)
	local part = Effects.makePart(cframe, size)
	part.Transparency, part.Material, part.Color, part.Parent = clear or 0, Enum.Material.Neon, Effects.neon(color), self.folder
	return part
end

function Place:prop(piece, x, y, z, height, turn) return Effects.prop(self.folder, piece, self:at(x, y, z), height, turn) end

-- Something small that drifts through the picture all the time. way: how fast it goes, in studs a second.
function Place:drift(kind, color, scale, rate, way, size)
	local space = Effects.makePart(CFrame.new(self:at(0, 5, 6)), size or v3(34, 12, 22))
	space.Parent = self.folder
	local bits = Effects.emitter(kind, color, scale)
	bits.Speed, bits.Drag, bits.Acceleration = NumberRange.new(0.2, 0.8), 0, way * 0.4
	bits.Lifetime, bits.Rate, bits.ZOffset, bits.Enabled = NumberRange.new(1.6, 2.8), rate, 0, true
	bits.Parent = space
	bits:Emit(rate)
	return bits
end

function Place:lamp(x, y, z, color, brightness, range)
	local lamp = Effects.makePart(CFrame.new(self:at(x, y, z)), Vector3.one)
	lamp.Parent = self.folder
	UIKit.new("PointLight", { Color = color, Brightness = brightness, Range = range }, lamp)
end

-- Rows of clouds in flat colors, or of hills if they don't move. The nearer ones move faster.
function Place:clouds(rows)
	for row, info in rows do
		for i = 1, info.count do
			local x = ((i - 0.5) / info.count - 0.5) * info.wide + random:NextNumber(-3, 3)
			local cloud = self:shape("Cloud", x, info.y + random:NextNumber(-0.8, 0.8), info.z, info.size * random:NextNumber(0.85, 1.2), random:NextInteger(0, 3) * 90, info.color, info.flat or 1.5)
			if not info.still then Ambience.sway(cloud, v3(3, 0, 0), 9 + row) end
		end
	end
end

-- A pool of light on the ground below the hero.
function Place:pool(color, size, strength) return self:lay("glow", 0, 0, size, size, color, strength) end

-- A soft column of light behind the hero, that rises from the ground.
function Place:column(color, wide, clear)
	local foot = Effects.makePart(CFrame.new(self:at(0, 0, 3.4)), Vector3.one)
	foot.Parent = self.folder
	for _, info in { { wide, color, clear }, { wide * 0.42, color:Lerp(WHITE, 0.6), clear + 0.12 } } do
		local beam = Effects.tail(foot, Vector3.zero, up * 26, info[1], info[2], info[3])
		beam.LightEmission = 0.35
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, info[3]), NumberSequenceKeypoint.new(0.42, info[3]), NumberSequenceKeypoint.new(0.496, 1), NumberSequenceKeypoint.new(1, 1) }) -- its second half is below the ground, and no edge shows there
	end
end

-- Rings that run over still water from where somebody has stepped into it, some seconds from now.
function Place:ripple(x, z, size, seconds)
	for i = 0, 2 do
		task.delay(seconds + i * 0.2, function()
			if not self.folder.Parent then return end
			local ring, labels = Effects.picture(CFrame.new(self:at(x, 0.09, z)) * LYING, size * 0.1, Images.ring, rgb(190, 232, 255), 1.1, 2.4)
			ring.Parent = self.folder
			Effects.tween(ring, 2.3, { Size = v3(size - i * 2.4, size - i * 2.4, 0.05) })
			for _, label in labels do
				label.ImageTransparency = 0.4
				Effects.tween(label, 2.3, { ImageTransparency = 1 })
			end
		end)
	end
end

-- Small lanterns on a rope that hangs between two points.
function Place:garland(from, to, count, sag)
	local before
	for i = 0, count do
		local share = i / count
		local knot = self.middle + from:Lerp(to, share) - up * sag * math.sin(share * math.pi)
		if before then self:block(CFrame.lookAt((before + knot) / 2, knot), v3(0.09, 0.09, (knot - before).Magnitude), rgb(44, 18, 58)) end
		if i > 0 and i < count then
			local lantern = Effects.prop(self.folder, "Lantern", knot - up * 2.3, 2.3, i * 70)
			Ambience.glow(lantern, Vector3.zero, 2.8, rgb(255, 168, 80), 1)
		end
		before = knot
	end
end

---- The places

local places = {}

-- The horizon burns, and what stood there is black against it.
places.Kai = {
	sky = { rgb(16, 8, 44), rgb(96, 20, 64), rgb(226, 70, 46), rgb(255, 198, 104) }, ground = rgb(48, 18, 36), key = rgb(255, 214, 180), lamp = { 5, 7, -8 }, turn = -34,
	enter = { v3(-4.6, 2, -10.6), v3(1, 3.8, 0), 45, v3(-3.9, 2.1, -10), v3(1.1, 3.3, 0) },
	dress = function(set)
		set:paint("glow", 26, 1, 260, 44, rgb(255, 148, 60), 0.25)
		set:paint("glow", 30, 0, 100, 28, rgb(255, 240, 190), 0.05)
		set:lay("glow", 16, 40, 60, 100, rgb(255, 120, 54), 1)
		local BLACK = rgb(34, 8, 30)
		for _, info in { { "SkyTower", 46, 62, 42, 0 }, { "RuinedArch", 24, 44, 17, 14 }, { "RuinedArch", -17, 52, 14, -30 }, { "RuinedArch", 78, 56, 20, 50 }, { "RuinedArch", -52, 58, 22, 20 } } do set:shape(info[1], info[2], -1, info[3], info[4], info[5], BLACK) end
		for _, x in { 12, 28, 47, -8, -24 } do Effects.fireRing(set:at(x, -0.6, 42), rgb(255, 112, 60), 3.4, 6, 1.5) end
		set:drift("glow", rgb(255, 150, 70), 0.3, 34, v3(1.6, 4, 0))
		set:lamp(-3.5, 5, 6, rgb(255, 120, 50), 3.4, 15)
		set:lamp(5, 4, 5, rgb(255, 90, 60), 2, 12)
	end,
}

-- Still water under a sky full of stars, that lies in it once more. Lanterns drift on it.
places.Mira = {
	sky = { rgb(6, 10, 54), rgb(18, 40, 128), rgb(58, 118, 204), rgb(190, 234, 255) }, ground = rgb(26, 58, 92), water = true, key = rgb(222, 238, 255), lamp = { 5, 8, -7 }, turn = -34,
	enter = { v3(3.2, 12.2, -11), v3(0.7, 2.6, 0.4), 42, v3(2.4, 10.8, -11), v3(0.8, 2.5, 0) },
	dress = function(set)
		set:stars(0.62)
		set:paint("glow", 12, 0, 260, 26, rgb(226, 248, 255), 0.1)
		set:lay("galaxy", 0, 34, 150, 120, rgb(200, 226, 255), 1.4, 0.6)
		set:lay("glow", 8, 42, 22, 100, rgb(196, 236, 255), 0.9)
		for i = 1, 16 do
			local z = 5 + i * 3.6
			local x = ((i * 0.618) % 1 - 0.5) * (24 + z * 1.5) + 2
			if math.abs(x) < 3 then x += 8 end -- not right behind her
			local lantern = set:prop("Lantern", x, -0.3, z, 1.9 + i % 3 * 0.4, i * 50)
			Ambience.glow(lantern, Vector3.zero, 3.4, rgb(255, 190, 104), 1)
			local toUs = math.atan2(x + 0.6, z + 9) -- its light on the water comes towards us
			set:lay("glow", x - math.sin(toUs) * 2.4, z - math.cos(toUs) * 2.4, 1.3, 6, rgb(255, 196, 116), 1, 0, toUs)
		end
		set:ripple(0.5, -0.3, 13, 0.34)
		set:ripple(-0.6, 0.5, 10, 0.62)
		set:ripple(0.3, 0.1, 15, 1.3)
		set:drift("sparkle", rgb(190, 232, 255), 0.24, 18, v3(0, 1.4, 0))
		set:lamp(-3.5, 5.5, 5, rgb(120, 200, 255), 2.6, 14)
		set:lamp(4.5, 4, 4.5, rgb(255, 214, 140), 1.6, 11)
	end,
}

-- The far north: a citadel of ice below the northern lights.
places.Bram = {
	sky = { rgb(6, 10, 50), rgb(12, 34, 108), rgb(32, 98, 160), rgb(130, 210, 236) }, ground = rgb(84, 116, 178), key = rgb(226, 238, 255), lamp = { 5, 8, -8 }, turn = -34, beat = 0.36,
	enter = { v3(4.6, 1.3, -11), v3(1, 4.2, 0), 46, v3(3.4, 1.4, -10.4), v3(1, 4.3, 0) },
	dress = function(set)
		for i = 1, 26 do -- curtains of light that hang in a wave
			local bend = i * 0.42
			set:paint("glow", 124 - i * 9, 42 + 9 * math.sin(bend), 22, 76 + 16 * math.sin(i * 2.3), rgb(80, 255, 190):Lerp(rgb(110, 120, 255), 0.5 - 0.5 * math.cos(i * 0.5)), 0.5, 10 * math.cos(bend))
		end
		local pieces = Models.Strokes
		for _, info in { { 34, 62, 34 }, { 52, 66, 48 }, { 70, 62, 30 } } do set:shape(pieces.Tower, info[1], -2, info[2], info[3], info[1] * 7, rgb(34, 74, 148)) end
		for _, info in { { 100, 66, 40 }, { -12, 70, 24 }, { -44, 66, 38 }, { -80, 70, 46 } } do set:shape(pieces.Needles, info[1], -5, info[2], info[3], info[1] * 3, rgb(44, 92, 164), 1.5) end
		set:clouds({ { count = 5, wide = 190, y = -7, z = 54, size = 12, color = rgb(58, 104, 172), flat = 3, still = true }, { count = 5, wide = 130, y = -7, z = 30, size = 10, color = rgb(84, 132, 196), flat = 3, still = true } })
		for _, info in { { 27, 40, 24, 20 }, { 45, 44, 34, 120 }, { -16, 38, 22, 200 }, { -34, 42, 32, 60 } } do Ambience.crystals(set:prop("Crystals", info[1], -0.32 * info[3], info[2], info[3], info[4])) end
		set:drift("glow", WHITE, 0.24, 46, v3(-2.6, -4.4, -1))
		set:lamp(-4, 6, 5, rgb(110, 190, 255), 2.8, 14)
	end,
}

-- In the middle of a thunderstorm. Lightning strikes behind her, and the clouds light up.
places.Juno = {
	sky = { rgb(10, 6, 30), rgb(40, 22, 88), rgb(104, 66, 180), rgb(182, 136, 244) }, ground = rgb(30, 24, 62), key = rgb(228, 218, 255), lamp = { 5, 7, -8 }, turn = -34,
	enter = { v3(3.8, 1.1, -9.6), v3(0.8, 4.9, 0), 52, v3(3, 1.2, -9.2), v3(0.8, 5.1, 0) },
	dress = function(set)
		local storm = set:paint("glow", 8, 14, 280, 70, rgb(186, 136, 255), 0.4)
		set:clouds({
			{ count = 6, wide = 150, y = 21, z = 52, size = 22, color = rgb(74, 50, 138) }, { count = 5, wide = 110, y = 19, z = 34, size = 17, color = rgb(46, 32, 96) }, { count = 4, wide = 70, y = 16, z = 20, size = 11, color = rgb(28, 20, 66) },
			{ count = 6, wide = 130, y = -6, z = 40, size = 12, color = rgb(40, 28, 88) },
		})
		for i, info in { { 0.08, 15, 30 }, { 0.62, -11, 26 }, { 1.05, 9, 34 }, { 1.7, 20, 30 }, { 2.4, -14, 32 } } do
			task.delay(info[1], function()
				if not set.folder.Parent then return end
				Effects.strike(set:at(info[2] + 5, 25, info[3]), set:at(info[2], 0, info[3]), rgb(200, 150, 255), 0.5 - 0.03 * i)
				storm.ImageTransparency = 0
				Effects.tween(storm, 0.5, { ImageTransparency = 0.4 })
			end)
		end
		set:drift("sparkle", rgb(210, 160, 255), 0.26, 16, v3(0, 2.4, 0))
		set:lamp(-3.6, 5.6, 5, rgb(170, 100, 255), 3.4, 14)
	end,
}

-- Where many have fought: their swords still stand in the ground, black against a pale light.
places.Sable = {
	sky = { rgb(10, 6, 30), rgb(38, 24, 90), rgb(120, 92, 200), rgb(232, 218, 255) }, ground = rgb(36, 26, 68), key = rgb(224, 214, 255), lamp = { 6, 6, -7 }, turn = -34, beat = 0.3,
	enter = { v3(-4.8, 2, -10.4), v3(1.2, 3.5, 0), 40, v3(-4, 2.2, -9.4), v3(1.2, 3.7, 0) },
	dress = function(set)
		set:paint("glow", 26, 2, 250, 60, rgb(208, 188, 255), 0.2)
		set:paint("glow", 26, 3, 84, 44, WHITE, 0)
		set:lay("glow", 14, 36, 30, 92, rgb(196, 176, 255), 1.1)
		set:clouds({ { count = 7, wide = 190, y = -4.4, z = 62, size = 7, color = rgb(84, 64, 160), flat = 3 } })
		local BLACK = rgb(18, 10, 42)
		for i = 1, 20 do
			local z = 9 + 2.3 * i
			local x = ((i * 0.618) % 1 - 0.5) * (22 + z * 1.7) + 3
			if math.abs(x) < 3 then x += 7 end -- not right behind him
			local sword = set:shape(Models.Heroes[SWORDS[i % #SWORDS + 1]].Weapon, x, 0, z, 6.4 + i % 3, 0, BLACK)
			local point = i % #SWORDS == 0 and 0 or math.pi -- his own points down as it is
			sword.CFrame = CFrame.new(set:at(x, sword.Size.Y * 0.35, z)) * CFrame.Angles(0, i * 0.5, math.rad(i * 37 % 34 - 17)) * CFrame.Angles(point, 0, 0)
		end
		set:drift("petal", rgb(120, 90, 210), 0.8, 12, v3(-2.2, -0.6, 0))
		set:drift("glow", rgb(190, 160, 255), 0.26, 14, v3(0, 1.8, 0))
		set:lamp(-3.4, 5.6, 5, rgb(150, 110, 255), 3, 14)
	end,
}

-- The night of the festival: lanterns on ropes, and fireworks over the roofs.
places.Tolly = {
	sky = { rgb(10, 12, 58), rgb(46, 28, 110), rgb(142, 58, 134), rgb(255, 158, 116) }, ground = rgb(66, 34, 72), key = rgb(255, 224, 190), lamp = { 5, 7, -8 }, turn = -34,
	enter = { v3(5.4, 3.2, -11.4), v3(0.6, 3.9, 0), 46, v3(4, 3.1, -10.8), v3(0.8, 3.9, 0) },
	dress = function(set)
		set:paint("glow", 6, 0, 300, 40, rgb(255, 176, 116), 0.2)
		for i = -6, 6 do -- houses, and somebody is at home in all of them
			local x, z, wide, high = i * 11 + 4, 56 + i % 2 * 9, 9 + i * i % 4, 9 + i * i * 5 % 8
			local color = i % 2 == 0 and rgb(46, 22, 78) or rgb(66, 32, 98)
			set:block(CFrame.new(set:at(x, high / 2, z)), v3(wide, high, 6), color)
			set:block(CFrame.new(set:at(x, high, z)) * CFrame.Angles(0, 0, math.pi / 4), v3(wide * 0.8, wide * 0.8, 6.6), color)
			for k = 0, 2 do set:block(CFrame.new(set:at(x + (k - 1) * wide * 0.26, high * (0.4 + 0.22 * ((i + k) % 3)), z - 3.4)), v3(0.9, 1.4, 0.1), WHITE).Color = rgb(196, 138, 92) end
		end
		set:garland(v3(38, 17, 34), v3(5, 14.5, 26), 8, 4)
		set:garland(v3(5, 14.5, 26), v3(-30, 18, 34), 8, 4.4)
		set:garland(v3(22, 13, 14), v3(-16, 13.5, 15), 7, 3.4)
		for i, info in { { 0.02, 15, 21, 46, rgb(255, 120, 90), rgb(255, 214, 120) }, { 0.36, -13, 25, 50, rgb(255, 170, 70), rgb(255, 240, 180) }, { 0.74, 27, 16, 40, rgb(255, 130, 170), rgb(255, 220, 230) }, { 1.1, 3, 27, 52, rgb(130, 200, 255), WHITE }, { 1.7, -18, 18, 44, rgb(255, 120, 90), rgb(255, 214, 120) }, { 2.3, 17, 24, 48, rgb(180, 140, 255), WHITE } } do
			task.delay(info[1], function()
				if set.folder.Parent then Strokes.bloom(set:at(info[2], info[3], info[4]), info[5], 11 + i % 2 * 3, 1.5, info[6]) end
			end)
		end
		set:drift("glow", rgb(255, 190, 110), 0.3, 18, v3(0, 1.6, 0))
		set:lamp(-4, 5, 5, rgb(255, 140, 70), 3, 14)
		set:lamp(5, 5, 5, rgb(255, 120, 150), 2, 12)
	end,
}

-- For 5-star heroes: what is grand lies behind them, and last(set) comes before the picture that stays.

-- The first light of a day, above a sea of clouds.
places.Astra = {
	sky = { rgb(8, 12, 60), rgb(36, 34, 122), rgb(176, 92, 156), rgb(255, 200, 138) }, ground = rgb(58, 56, 136), edge = 11, key = rgb(255, 240, 220), lamp = { 5, 8, -8 }, pale = true, turn = -30, column = rgb(255, 214, 130),
	behind = { v3(3.4, 2.8, -13), v3(-0.6, 6, 0), 50, v3(2.6, 2.6, -14.2), v3(-0.6, 6.4, 0) },
	eyes = { v3(-0.6, 0, -7), v3(-0.8, 0.25, 0), 42, v3(-0.4, 0.05, -6.5), v3(-0.8, 0.35, 0), turn = -12 },
	dress = function(set)
		set:stars(0.45)
		set:paint("glow", 0, 0, 300, 34, rgb(255, 196, 140), 0.15)
		set:paint("glow", 0, 2, 90, 40, rgb(255, 246, 216), 0)
		set:clouds({
			{ count = 9, wide = 260, y = -7, z = 70, size = 13, color = rgb(238, 150, 150) }, { count = 7, wide = 190, y = -10, z = 50, size = 15, color = rgb(126, 84, 164) }, { count = 6, wide = 130, y = -10.5, z = 32, size = 13, color = rgb(62, 56, 142) },
		})
		set:drift("glow", rgb(255, 222, 150), 0.28, 22, v3(0.4, 2, 0))
		set:lamp(-4, 6, 5, rgb(255, 200, 110), 3, 15)
		set:lamp(4.5, 5, 5, rgb(120, 130, 255), 2, 12)
	end,
}

-- The sky at midnight. Stars far apart are joined to the figures that he rules, beside a dark world with its ring.
places.Orion = {
	sky = { rgb(4, 4, 28), rgb(16, 12, 70), rgb(58, 38, 136), rgb(140, 104, 226) }, ground = rgb(26, 20, 70), key = rgb(226, 220, 255), lamp = { 5, 8, -8 }, turn = -30, column = rgb(150, 116, 255),
	dark = true, eyes = { v3(-0.6, 0.1, -6.2), v3(-0.9, -0.25, 0), 42, v3(-0.4, 0.1, -5.4), v3(-0.9, -0.2, 0) },
	dress = function(set)
		set:stars(0.15)
		set:paint("glow", -10, 2, 300, 40, rgb(150, 110, 255), 0.35)
		local world = Models.Heroes.Orion.Weapon:Clone() -- the one he carries is a small image of it
		for _, thing in world:GetChildren() do
			if not thing:IsA("SurfaceAppearance") then thing:Destroy() end
		end
		world.Size *= 25 / world.Size.Y
		world.Anchored, world.CanCollide, world.CanTouch, world.CanQuery = true, false, false, false
		world.CFrame = CFrame.new(set:at(4, 17, 41)) * CFrame.Angles(0.3, 0.6, 0.35)
		world.Parent = set.folder
		local figures = {
			{ { 38, 12 }, { 30, 22 }, { 20, 19 }, { 24, 32 }, { 33, 38 }, { 24, 32 }, { 14, 40 } },
			{ { -36, 14 }, { -44, 25 }, { -33, 33 }, { -46, 41 } },
		}
		for _, figure in figures do
			for i, spot in figure do
				local here = set:at(spot[1], spot[2], 58)
				local star = Effects.picture(CFrame.lookAlong(here, -Vector3.zAxis), 3.4, Images.sparkle, rgb(220, 210, 255), 2)
				star.Parent = set.folder
				local after = figure[i + 1]
				if after then
					local there = set:at(after[1], after[2], 58)
					set:block(CFrame.lookAt((here + there) / 2, there), v3(0.12, 0.12, (there - here).Magnitude - 1.6), rgb(150, 130, 230), 0.25)
				end
			end
		end
		set:drift("sparkle", rgb(190, 160, 255), 0.24, 20, v3(0, 1.4, 0))
		set:lamp(-4, 6, 5, rgb(140, 100, 255), 3.2, 15)
		set:lamp(4.5, 5, 5, rgb(90, 120, 255), 2, 12)
	end,
}

-- A hall in the dark, and the light that falls through a great window of stained glass.
places.Celeste = {
	sky = { rgb(8, 10, 44), rgb(16, 18, 72), rgb(34, 28, 102), rgb(60, 44, 130) }, ground = rgb(40, 34, 92), key = rgb(255, 236, 246), lamp = { 5, 8, -8 }, pale = true, turn = -30, column = rgb(255, 160, 210),
	eyes = { v3(-0.6, 0.1, -7), v3(0.9, -0.4, 0), 40, v3(-0.4, 0.1, -6.3), v3(0.8, -0.35, 0) },
	dress = function(set)
		set:paint("glow", 0, 14, 150, 70, rgb(150, 70, 170), 0.5)
		RoseWindow.open(CFrame.lookAlong(set:at(0, 12.5, 26), -Vector3.zAxis), 25, 0.5, 1.7, set.folder, true)
		for i, z in { 24, 14, 4 } do -- pillars, the nearer ones darker
			for side = -1, 1, 2 do set:block(CFrame.new(set:at(side * (13 + 6 * i), 24, z)), v3(3, 56, 3), rgb(56 - 8 * i, 50 - 8 * i, 138 - 20 * i)) end
		end
		for _, x in { -7, 0, 7 } do Ambience.shaft(set:at(x, 16, 25), set:at(x * 0.7, 0, -2), 6, rgb(255, 170, 214)).Parent = set.folder end
		set:drift("petal", rgb(255, 170, 208), 1.1, 14, v3(-1.6, -1.8, 0))
		set:lamp(-4, 6, 5, rgb(255, 120, 190), 3, 15)
		set:lamp(4.5, 5, 5, rgb(150, 130, 255), 2, 12)
	end,
	last = function(set) -- the window has done its part, and what is pink and white now is she alone
		set:block(CFrame.new(set:at(0, 40, 21)), v3(200, 100, 0.2), rgb(14, 12, 56), 0.4)
	end,
}

---- Building one

local GROUND = v3(WIDE, 4, 190)
local NEAR = 6 -- how far behind the hero the ground begins to melt into the light at the horizon

-- Night, with a little of somebody's color at the horizon: for whoever has no place of their own.
local function anywhere(colors)
	return {
		sky = { rgb(6, 8, 40), rgb(18, 20, 82), rgb(48, 44, 142), rgb(112, 104, 220) }, ground = rgb(26, 24, 74), key = rgb(255, 246, 240), lamp = { 5, 8, -8 }, turn = -34, column = colors.color,
		enter = places.Tolly.enter, eyes = places.Celeste.eyes,
		dress = function(set)
			set:stars(0.35)
			set:drift("glow", colors.color, 0.26, 24, v3(0, 2, 0))
			set:lamp(-4, 5.5, 5, colors.color, 3, 14)
			set:lamp(4.5, 5, 5, rgb(110, 120, 255), 2, 12)
		end,
	}
end

-- Builds the place of a hero around a point, or one that fits everybody. colors are theirs.
function Place.new(id, colors, middle, parent)
	local plan = places[id] or anywhere(colors)
	local folder = UIKit.new("Folder", { Name = "Place" }, parent)
	local self = setmetatable({ plan = plan, middle = middle, folder = folder }, Place)
	local light = plan.sky[#plan.sky]
	local wall, sky = Effects.wall(CFrame.lookAlong(self:at(0, HIGH / 2 - DOWN, FAR), -Vector3.zAxis), WIDE, HIGH, plan.sky[1], light, true)
	local points = { ColorSequenceKeypoint.new(0, plan.sky[1]) }
	for i, color in plan.sky do table.insert(points, ColorSequenceKeypoint.new(HORIZON - LEVELS[i] / HIGH, color)) end
	table.insert(points, ColorSequenceKeypoint.new(1, light))
	sky.UIGradient.Color = ColorSequence.new(points)
	sky.ClipsDescendants = true
	wall.Parent, self.sky = folder, sky
	local ground = Effects.makePart(CFrame.new(self:at(0, -GROUND.Y / 2, (plan.edge or FAR) - GROUND.Z / 2)), GROUND)
	ground.Transparency, ground.Material, ground.Color, ground.Parent = 0, Enum.Material.Neon, Effects.neon(plan.ground), folder
	if not plan.edge then
		local haze, veil = Effects.wall(CFrame.new(self:at(0, -0.4, (NEAR + FAR) / 2)) * LYING, WIDE, FAR - NEAR, light, light) -- it is on the upper side, half a stud higher
		veil.UIGradient.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.4, 0.62), NumberSequenceKeypoint.new(1, 1) })
		haze.Parent = folder
	end
	self:lamp(plan.lamp[1], plan.lamp[2], plan.lamp[3], plan.key, plan.pale and 0.5 or 0.7, 17)
	plan.dress(self)
	return self
end

return Place
