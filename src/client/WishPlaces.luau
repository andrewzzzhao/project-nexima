--[[
Where the heroes stand who answer a wish: a place of their own for everyone, at night and built for one view. Everything lies
behind the hero, and the camera looks about along +Z, so what is further left in the picture has a higher X.

A place has: sky { top, high, low }, ground (a color), edge (how far behind the hero the ground ends, if one can look down
there), key (the color of the lamp in front of them), lamp (where that is), enter (the first view of a 4-star hero, { from, at,
fov, to where the camera goes on, at }), column (the color of the light behind a 5-star hero), turn (how far they stand turned,
in degrees) and dress(set), which brings everything else.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Ambience = require(script.Parent.Ambience)
local Effects = require(script.Parent.Effects)
local RoseWindow = require(script.Parent.RoseWindow)
local Strokes = require(script.Parent.Strokes)
local UIKit = require(script.Parent.UIKit)

local rgb, v3, up = Color3.fromRGB, Vector3.new, Vector3.yAxis
local WHITE = Color3.new(1, 1, 1)
local CENTER = Vector2.new(0.5, 0.5)
local random = Random.new()

local FAR, WIDE, HIGH, DOWN = 80, 460, 120, 12 -- of the sky: how far away it is, how big, and how much of it is below the ground
local HORIZON = 1 - DOWN / HIGH -- where the ground ends on it

local Place = {}
Place.__index = Place

---- What the places are made of

function Place:at(x, y, z) return self.middle + v3(x, y, z) end

-- A picture on the sky: x and y are in studs from where the horizon is behind the hero, and so are its sizes.
function Place:paint(name, x, y, wide, high, color, clear)
	local scale = 1024 / WIDE
	return UIKit.image(self.sky, { Image = Images[name], ImageColor3 = color, ImageTransparency = clear, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5 - x / WIDE, HORIZON - y / HIGH), Size = UDim2.fromOffset(wide * scale, high * scale) })
end

-- Something in one flat color, as it looks against the light.
function Place:shape(piece, x, y, z, height, turn, color, stretch)
	local prop = Effects.prop(self.folder, piece, self:at(x, y, z), height, turn, stretch)
	prop.TextureID, prop.Material, prop.Color = "", Enum.Material.Neon, color
	local skin = prop:FindFirstChildOfClass("SurfaceAppearance")
	if skin then skin:Destroy() end
	return prop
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

-- Clouds in flat colors, one row behind the other. The nearer ones move faster.
function Place:clouds(rows)
	for row, info in rows do
		for i = 1, info.count do
			local x = ((i - 0.5) / info.count - 0.5) * info.wide + random:NextNumber(-3, 3)
			local cloud = self:shape("Cloud", x, info.y + random:NextNumber(-0.8, 0.8), info.z, info.size * random:NextNumber(0.85, 1.2), random:NextInteger(0, 3) * 90, info.color, info.flat or 1.5)
			Ambience.sway(cloud, v3(info.moves or 3, 0, 0), 9 + row)
		end
	end
end

-- A pool of light on the ground below the hero.
function Place:pool(color, size, strength)
	local part = Effects.picture(CFrame.new(self:at(0, 0.05, 0)) * CFrame.Angles(math.pi / 2, 0, 0), size, Images.glow, color, strength)
	part.Parent = self.folder
end

-- A soft column of light behind the hero, that rises from the ground.
function Place:column(color, wide, clear)
	local foot = Effects.makePart(CFrame.new(self:at(0, 0, 3.4)), Vector3.one)
	foot.Parent = self.folder
	for _, info in { { wide, color, clear }, { wide * 0.42, color:Lerp(WHITE, 0.6), clear + 0.12 } } do
		local beam = Effects.tail(foot, Vector3.zero, up * 26, info[1], info[2], info[3])
		beam.LightEmission = 0.35
	end
end

---- The places

local places = {}

-- The horizon burns, and what stood there is black against it.
places.Kai = {
	sky = { rgb(20, 8, 40), rgb(116, 26, 62), rgb(255, 150, 62) }, ground = rgb(40, 16, 32), key = rgb(255, 214, 180), lamp = { 5, 7, -8 }, turn = -34,
	enter = { v3(-7.4, 2.1, -8.2), v3(0.9, 3.3, 0), 44, v3(-6.6, 2.2, -7.6), v3(1, 3.5, 0) },
	dress = function(set)
		set:paint("glow", 20, 2, 330, 74, rgb(255, 196, 90), 0.05)
		set:paint("glow", 44, 0, 120, 40, rgb(255, 240, 190), 0.1)
		local BLACK = rgb(34, 10, 28)
		for _, info in { { "RuinedArch", 34, 46, 19, 14 }, { "RuinedArch", -20, 58, 13, -30 }, { "SkyTower", 58, 70, 40, 0 }, { "RuinedArch", 74, 60, 17, 50 } } do set:shape(info[1], info[2], -1, info[3], info[4], info[5], BLACK) end
		for _, x in { 12, 26, 47, -8 } do Effects.fireRing(set:at(x, -0.6, 42), rgb(255, 112, 60), 3.4, 6, 1.5) end
		set:drift("glow", rgb(255, 150, 70), 0.3, 34, v3(1.6, 4, 0))
		set:lamp(-3.5, 5, 6, rgb(255, 120, 50), 3.4, 15)
		set:lamp(5, 4, 5, rgb(255, 90, 60), 2, 12)
	end,
}

-- Still water under a sky full of stars, that lies in it once more. Every step sends rings over it.
places.Mira = {
	sky = { rgb(8, 14, 66), rgb(26, 74, 176), rgb(150, 226, 255) }, ground = rgb(18, 48, 134), key = rgb(222, 238, 255), lamp = { 5, 8, -7 }, turn = -34,
	enter = { v3(3.4, 12.5, -9.5), v3(0.6, 1.6, 0.4), 40, v3(2.4, 11, -9.8), v3(0.7, 1.9, 0) },
	dress = function(set)
		set:paint("galaxy", 0, 52, 460, 110, WHITE, 0.45)
		set:paint("glow", 14, 1, 300, 34, rgb(214, 246, 255), 0.2)
		local mirror = Effects.picture(CFrame.new(set:at(0, 0.03, 8)) * CFrame.Angles(math.pi / 2, 0, 0), 96, Images.galaxy, rgb(150, 190, 255), 1.1)
		mirror.Size, mirror.Parent = v3(120, 68, 0.05), set.folder
		for i = 0, 5 do task.delay(0.1 + i * 0.42, Effects.shockwave, set:at(0, 0.07 + i * 0.01, 0), rgb(170, 226, 255), 13 + i * 2, 1.7) end
		set:drift("sparkle", rgb(190, 232, 255), 0.24, 18, v3(0, 1.4, 0))
		set:lamp(-3.5, 5.5, 5, rgb(120, 200, 255), 2.6, 14)
		set:lamp(4.5, 4, 4.5, rgb(255, 214, 140), 1.6, 11)
	end,
}

-- A pass in the snow, between walls of ice.
places.Bram = {
	sky = { rgb(14, 26, 84), rgb(62, 116, 200), rgb(206, 234, 255) }, ground = rgb(150, 186, 232), key = rgb(226, 238, 255), lamp = { 5, 8, -8 }, turn = -34,
	enter = { v3(4.6, 1.3, -11), v3(1, 4.2, 0), 46, v3(3.4, 1.4, -10.4), v3(1, 4.3, 0) },
	dress = function(set)
		set:paint("glow", 6, 8, 260, 60, WHITE, 0.3)
		for _, info in { { 13, 11, 13, 20 }, { 19, 19, 22, 120 }, { -12, 14, 16, 200 }, { -21, 22, 25, 60 }, { 30, 34, 30, 0 }, { -34, 36, 32, 90 } } do Ambience.crystals(set:prop("Crystals", info[1], -1.4, info[2], info[3], info[4])) end
		set:clouds({ { count = 6, wide = 130, y = -5, z = 46, size = 14, color = rgb(196, 220, 250) }, { count = 5, wide = 90, y = -6.5, z = 28, size = 9, color = rgb(226, 240, 255) } })
		set:drift("glow", WHITE, 0.24, 46, v3(-2.6, -4.4, -1))
		set:lamp(-4, 6, 5, rgb(110, 190, 255), 2.8, 14)
	end,
}

-- In the middle of a thunderstorm. Lightning strikes behind her.
places.Juno = {
	sky = { rgb(12, 8, 34), rgb(44, 26, 92), rgb(136, 92, 214) }, ground = rgb(30, 24, 62), key = rgb(228, 218, 255), lamp = { 5, 7, -8 }, turn = -34,
	enter = { v3(3.8, 1.1, -9.6), v3(0.8, 4.9, 0), 52, v3(3, 1.2, -9.2), v3(0.8, 5.1, 0) },
	dress = function(set)
		set:paint("glow", 8, 14, 260, 60, rgb(170, 120, 255), 0.25)
		set:clouds({
			{ count = 6, wide = 150, y = 21, z = 52, size = 22, color = rgb(74, 50, 138) }, { count = 5, wide = 110, y = 19, z = 34, size = 17, color = rgb(46, 32, 96) }, { count = 4, wide = 70, y = 16, z = 20, size = 11, color = rgb(28, 20, 66) },
			{ count = 6, wide = 130, y = -6, z = 40, size = 12, color = rgb(40, 28, 88) },
		})
		for i, info in { { 0.08, 15, 30 }, { 0.62, -11, 26 }, { 1.05, 9, 34 }, { 1.7, 20, 30 }, { 2.4, -14, 32 } } do
			task.delay(info[1], function()
				if set.folder.Parent then Effects.strike(set:at(info[2] + 5, 25, info[3]), set:at(info[2], 0, info[3]), rgb(200, 150, 255), 0.42 - 0.03 * i) end
			end)
		end
		set:drift("sparkle", rgb(210, 160, 255), 0.26, 16, v3(0, 2.4, 0))
		set:lamp(-3.6, 5.6, 5, rgb(170, 100, 255), 3.4, 14)
	end,
}

-- Nothing but a pale light in the dark, and black mist that creeps out of it.
places.Sable = {
	sky = { rgb(14, 8, 34), rgb(58, 36, 116), rgb(176, 150, 236) }, ground = rgb(34, 24, 66), key = rgb(224, 214, 255), lamp = { 6, 6, -7 }, turn = -34,
	enter = { v3(-4.8, 2, -10.4), v3(1.2, 3.5, 0), 40, v3(-4, 2.2, -9.4), v3(1.2, 3.7, 0) },
	dress = function(set)
		set:paint("glow", 28, 26, 170, 120, rgb(226, 212, 255), 0)
		set:paint("glow", 28, 26, 74, 58, WHITE, 0)
		local BLACK = rgb(20, 12, 44)
		for _, info in { { 17, 30, 34, 17 }, { 40, 44, 46, -13 }, { -13, 34, 40, -9 }, { -34, 48, 50, 12 }, { 62, 56, 42, 22 } } do
			local stone = Effects.makePart(CFrame.new(set:at(info[1], info[3] / 2 - 6, info[2])) * CFrame.Angles(0, 0.5, math.rad(info[4])), v3(5, info[3], 4))
			stone.Transparency, stone.Material, stone.Color, stone.Parent = 0, Enum.Material.Neon, BLACK, set.folder
		end
		local mist = set:drift("wisp", rgb(40, 24, 84), 1.5, 10, v3(1, 1.4, 0), v3(44, 1, 16))
		mist.Speed = NumberRange.new(0.5, 1.5)
		set:drift("glow", rgb(170, 130, 255), 0.26, 16, v3(0, 1.8, 0))
		set:lamp(-3.4, 5.6, 5, rgb(150, 110, 255), 3, 14)
	end,
}

-- The night of the festival: rows of lanterns, and fireworks over the roofs.
places.Tolly = {
	sky = { rgb(14, 14, 62), rgb(66, 34, 120), rgb(236, 120, 130) }, ground = rgb(66, 34, 72), key = rgb(255, 224, 190), lamp = { 5, 7, -8 }, turn = -34,
	enter = { v3(5.4, 3.2, -11.4), v3(0.6, 3.9, 0), 46, v3(4, 3.1, -10.8), v3(0.8, 3.9, 0) },
	dress = function(set)
		set:paint("glow", 6, 0, 300, 50, rgb(255, 170, 120), 0.25)
		local ROOF = rgb(44, 22, 70)
		for i = -4, 4 do set:shape("RuinedArch", i * 17 + 5, -4, 52, 13 + (i % 3) * 4, i * 40, ROOF, 1.4) end
		for i = 0, 4 do
			for side = -1, 1, 2 do
				local lantern = set:prop("Lantern", side * (7 + i * 2.6), 0, 5 + i * 6.5, 7.4, side * 90)
				Ambience.glow(lantern, v3(0, lantern.Size.Y * 0.22, 0), 5, rgb(255, 176, 90), 1)
			end
		end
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

-- For 5-star heroes: grand is what they stand before when one sees them from behind.

-- The first light of a day, above a sea of clouds.
places.Astra = {
	sky = { rgb(10, 14, 70), rgb(58, 58, 158), rgb(255, 190, 130) }, ground = rgb(70, 66, 142), edge = 11, key = rgb(255, 240, 220), lamp = { 5, 8, -8 }, turn = -30, column = rgb(255, 214, 130),
	dress = function(set)
		set:paint("galaxy", 0, 72, 460, 90, WHITE, 0.5)
		set:paint("glow", 0, 4, 340, 66, rgb(255, 214, 150), 0.1)
		set:paint("glow", 0, 5, 96, 60, rgb(255, 246, 216), 0)
		set:clouds({
			{ count = 9, wide = 260, y = -6, z = 70, size = 16, color = rgb(250, 178, 150) }, { count = 7, wide = 190, y = -9, z = 50, size = 17, color = rgb(176, 122, 186) }, { count = 6, wide = 130, y = -9.5, z = 32, size = 14, color = rgb(98, 84, 176) },
		})
		set:drift("glow", rgb(255, 222, 150), 0.28, 22, v3(0.4, 2, 0))
		set:lamp(-4, 6, 5, rgb(255, 200, 110), 3, 15)
		set:lamp(4.5, 5, 5, rgb(120, 130, 255), 2, 12)
	end,
}

-- The sky at midnight. Stars far apart are joined to the figures that he rules, beside a dark world with its ring.
places.Orion = {
	sky = { rgb(6, 6, 34), rgb(26, 18, 86), rgb(96, 62, 178) }, ground = rgb(26, 20, 70), key = rgb(226, 220, 255), lamp = { 5, 8, -8 }, turn = -30, column = rgb(150, 116, 255),
	dress = function(set)
		set:paint("galaxy", 0, 54, 460, 120, WHITE, 0.2)
		set:paint("glow", -10, 4, 300, 50, rgb(150, 100, 255), 0.35)
		local world = Effects.makePart(CFrame.new(set:at(-9, 23, 62)), Vector3.one * 34)
		world.Shape, world.Transparency, world.Material, world.Color, world.Parent = Enum.PartType.Ball, 0, Enum.Material.SmoothPlastic, rgb(70, 50, 150), set.folder
		for _, info in { { 62, 1.8 }, { 74, 0.9 } } do
			Effects.picture(CFrame.new(world.Position) * CFrame.Angles(math.pi / 2 + 0.3, 0.3, 0), info[1], Images.ring, rgb(190, 160, 255), info[2]).Parent = set.folder
		end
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
					local line = Effects.makePart(CFrame.lookAt((here + there) / 2, there), v3(0.12, 0.12, (there - here).Magnitude - 1.6))
					line.Transparency, line.Material, line.Color, line.Parent = 0.25, Enum.Material.Neon, rgb(150, 130, 230), set.folder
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
	sky = { rgb(10, 12, 46), rgb(24, 24, 84), rgb(92, 56, 140) }, ground = rgb(40, 34, 92), key = rgb(255, 236, 246), lamp = { 5, 8, -8 }, turn = -30, column = rgb(255, 160, 210),
	dress = function(set)
		set:paint("glow", 0, 14, 240, 90, rgb(200, 90, 170), 0.45)
		RoseWindow.open(CFrame.lookAlong(set:at(0, 12.5, 26), -Vector3.zAxis), 25, 0.5, 1.7, set.folder, true)
		for _, info in { { 19, 24 }, { -19, 24 }, { 25, 14 }, { -25, 14 }, { 31, 4 }, { -31, 4 } } do
			local pillar = Effects.makePart(CFrame.new(set:at(info[1], 14, info[2])), v3(3, 36, 3))
			pillar.Transparency, pillar.Material, pillar.Color, pillar.Parent = 0, Enum.Material.SmoothPlastic, rgb(62, 54, 122), set.folder
		end
		for _, x in { -7, 0, 7 } do Ambience.shaft(set:at(x, 16, 25), set:at(x * 0.7, 0, -2), 6, rgb(255, 170, 214)).Parent = set.folder end
		set:drift("petal", rgb(255, 170, 208), 1.1, 14, v3(-1.6, -1.8, 0))
		set:lamp(-4, 6, 5, rgb(255, 120, 190), 3, 15)
		set:lamp(4.5, 5, 5, rgb(150, 130, 255), 2, 12)
	end,
}

---- Building one

local GROUND = v3(300, 4, 190)
local VIOLET = rgb(84, 58, 160)

-- Night, with a little of somebody's color at the horizon: for whoever has no place of their own.
local function anywhere(colors)
	return {
		sky = { rgb(8, 10, 42), rgb(24, 26, 92), VIOLET:Lerp(colors.color, 0.2) }, ground = rgb(26, 24, 74), key = rgb(255, 246, 240), lamp = { 5, 8, -8 }, turn = -34, column = colors.color,
		enter = places.Tolly.enter,
		dress = function(set)
			set:paint("galaxy", 0, 60, 460, 110, WHITE, 0.45)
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
	local wall, sky = Effects.wall(CFrame.lookAlong(self:at(0, HIGH / 2 - DOWN, FAR), -Vector3.zAxis), WIDE, HIGH, plan.sky[1], plan.sky[3], true)
	local point = ColorSequenceKeypoint.new
	sky.UIGradient.Color = ColorSequence.new({ point(0, plan.sky[1]), point(HORIZON * 0.62, plan.sky[2]), point(HORIZON, plan.sky[3]), point(1, plan.sky[3]) })
	sky.ClipsDescendants = true
	wall.Parent, self.sky = folder, sky
	local ground = Effects.makePart(CFrame.new(self:at(0, -GROUND.Y / 2, (plan.edge or FAR) - GROUND.Z / 2)), GROUND)
	ground.Transparency, ground.Material, ground.Color, ground.Parent = 0, Enum.Material.SmoothPlastic, plan.ground, folder
	self:lamp(plan.lamp[1], plan.lamp[2], plan.lamp[3], plan.key, 1.5, 17)
	plan.dress(self)
	return self
end

return Place
