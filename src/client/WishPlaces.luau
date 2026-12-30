--[[
Where the heroes stand who answer a wish: a place of their own for everyone, at night and built for one view. Everything lies
behind the hero, and the camera looks about along +Z, so what is further left in the picture has a higher X.

A place has: sky { top, high, low, at the horizon }, ground (a color), water (whether that is what they stand on), edge (how far
behind the hero the ground ends, if one can look down there), key (the color of the lamp in front of them), lamp (where that
is), pale (whether their clothes are white, which takes less light) and dress(set), which brings everything else. For a
5-star hero also turn (how far they stand turned, in degrees), column (the color of the light behind them), behind (the view from
behind, { from, at, fov, to where the camera goes on, at }, if they are taller with what they hold up), dark (whether they need
light behind them as they land), close (the name of the place where one sees their eyes and the picture that stays, if it is
another one) and what happens there: land(set) when their star comes down, near(set, hero) while one sees their eyes, and
last(set) when they take their place in the picture that stays; poster is the view { from, at, fov } of that one, if it isn't the
usual. There set.close is true, and the hero stands on the right with what is grand right behind them, or on the left if side
is -1.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Ambience = require(script.Parent.Ambience)
local DeadMoon = require(script.Parent.DeadMoon)
local Effects = require(script.Parent.Effects)
local RoseWindow = require(script.Parent.RoseWindow)
local Strokes = require(script.Parent.Strokes)
local UIKit = require(script.Parent.UIKit)

local Models = ReplicatedStorage.Shared.Models

local rgb, v3, up, rad = Color3.fromRGB, Vector3.new, Vector3.yAxis, math.rad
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
	return part, labels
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

-- Something small that drifts through the picture all the time, behind the hero: nothing passes before a face. way: how fast it
-- goes, in studs a second.
function Place:drift(kind, color, scale, rate, way)
	local space = Effects.makePart(CFrame.new(self:at(0, 5, 13)), v3(40, 13, 20))
	space.Parent = self.folder
	local bits = Effects.emitter(kind, color, scale)
	bits.Speed, bits.Drag, bits.Acceleration = NumberRange.new(0.2, 0.8), 0, way * 0.4
	bits.Lifetime, bits.Rate, bits.ZOffset, bits.Enabled = NumberRange.new(1.6, 2.8), rate, 0, true
	bits.Parent = space
	bits:Emit(rate)
	return bits
end

-- The same right before the lens, large and out of focus, and only along both sides of the picture. way: 1 if it falls, -1 if it rises.
function Place:blur(color, way, wide, high)
	local soft = {}
	for i, side in { 1, -1, 1 } do
		local part, labels = Effects.picture(CFrame.new(), 1, Images.glow, color, 1)
		for _, label in labels do label.ImageTransparency = 0.35 end
		part.Size, part.Parent = v3(wide, high, 0.05) * (1 - i * 0.12), self.folder
		soft[i] = { part = part, side = side, late = i * 1.35 }
	end
	self:alive(function(time)
		local eye = workspace.CurrentCamera
		local tall = 2 * math.tan(rad(eye.FieldOfView / 2)) -- of the picture, one stud before the lens
		for _, piece in soft do
			local share = ((time + piece.late) % 4.1) / 4.1
			local spot = v3(piece.side * (0.78 - 0.2 * share) * tall, way * (0.75 - 1.5 * share) * tall, -1) * 2.4
			piece.part.CFrame = eye.CFrame * CFrame.new(spot) * CFrame.Angles(0, 0, share * 5 + piece.late)
		end
	end)
end

-- Fire on the ground in a half circle behind the hero, that runs along it from his right to his left. No sparks fly out of it.
-- reach: how far away from him it burns. scale: how high.
function Place:fire(color, reach, scale)
	for i = -3, 3 do
		local angle = -rad(i * 33)
		local hearth = Effects.makePart(CFrame.new(self:at(math.sin(angle) * reach, scale * 0.9, math.cos(angle) * reach)) * CFrame.Angles(0, angle, 0), v3(reach * 0.5, 0.2, 0.8))
		hearth.Parent = self.folder
		task.delay((i + 3) * 0.035, function()
			for _, picture in { Images.flames, Images.flames2 } do
				local flames = Effects.emitter("flame", color, scale)
				flames.Texture, flames.Rotation, flames.Speed = picture, NumberRange.new(-10, 10), NumberRange.new(0.5, 2)
				flames.EmissionDirection, flames.SpreadAngle, flames.Acceleration = Enum.NormalId.Top, Vector2.new(8, 8), up * 3
				flames.Rate, flames.ZOffset, flames.Enabled, flames.Parent = 5, -0.5, true, hearth
				local layers = Effects.blaze(flames, color, scale, 3)
				layers[#layers]:Destroy() -- the sparks
			end
		end)
	end
end

function Place:lamp(x, y, z, color, brightness, range)
	local lamp = Effects.makePart(CFrame.new(self:at(x, y, z)), Vector3.one)
	lamp.Parent = self.folder
	UIKit.new("PointLight", { Color = color, Brightness = brightness, Range = range }, lamp)
end

-- A cloud with light on its edge: a second one of that color a little further back, up and to the side where the light is (1 is
-- the left of the picture). So it only looks out along that edge. drift: seconds that it takes to sway one
-- way, or nil. Returns the lit one.
function Place:cloud(x, y, z, size, color, edge, side, drift, stretch)
	local turn = random:NextInteger(0, 3) * 90
	local lit
	for i, tone in { color, edge } do
		local shift = (i - 1) * size
		lit = self:shape("Cloud", x + side * 0.05 * shift, y + 0.055 * shift, z + 0.3 * shift, size, turn, tone, stretch or 1.5)
		if drift then Ambience.sway(lit, v3(3, 0, 0), drift) end
	end
	return lit
end

-- Rows of clouds in flat colors, or of hills if they don't move. The nearer ones move faster. With edge they have a lit one towards
-- sun (its x), and a soft foot that melts into mist.
function Place:clouds(rows, sun)
	for row, info in rows do
		for i = 1, info.count do
			local x = ((i - 0.5) / info.count - 0.5) * info.wide + random:NextNumber(-3, 3)
			local y, size = info.y + random:NextNumber(-0.8, 0.8), info.size * random:NextNumber(0.85, 1.2)
			if info.edge then
				self:cloud(x, y, info.z, size, info.color, info.edge, x > sun and -1 or 1, 9 + row)
			else
				local cloud = self:shape("Cloud", x, y, info.z, size, random:NextInteger(0, 3) * 90, info.color, info.flat or 1.5)
				if not info.still then Ambience.sway(cloud, v3(3, 0, 0), 9 + row) end
			end
		end
		if info.edge then
			local mist = Effects.picture(CFrame.lookAlong(self:at(0, info.y + 1, info.z - info.size), -Vector3.zAxis), 1, Images.glow, info.color:Lerp(info.edge, 0.4), 1)
			mist.Size, mist.Parent = v3(info.wide * 1.3, info.size * 1.1, 0.05), self.folder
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

-- Calls something in every frame for as long as the place is there, with the seconds since it began.
function Place:alive(step)
	local began, moving = os.clock(), nil
	moving = RunService.PreRender:Connect(function()
		if self.folder:IsDescendantOf(workspace) then step(os.clock() - began) else moving:Disconnect() end
	end)
end

-- A banner of hers on its pole: gold with a star, like the one she calls for in a battle. It swings in the wind. turn: where it
-- looks, 0 is towards us. light: what falls on it here.
function Place:banner(x, z, height, turn, light)
	local wide = height * 0.31
	local top = CFrame.new(self:at(x, height, z)) * CFrame.Angles(0, rad(turn), 0)
	self:block(top * CFrame.new(0, -height / 2, height * 0.03), v3(height * 0.016, height * 1.05, 0.2), rgb(46, 34, 92))
	self:block(top, v3(wide * 1.22, height * 0.014, 0.2), rgb(255, 206, 122))
	local draw, cloth, skin = Strokes.new("Banner", "Banner")
	cloth.Parent.Parent, skin.Color = self.folder, light
	local phase = x * 0.21 + z * 0.13
	self:alive(function(time)
		local swing = top * CFrame.Angles(rad(5 * math.sin(time * 1.7 + phase) + 4), 0, rad(2.4 * math.sin(time * 1.1 + phase)))
		draw(swing, v3(wide, wide * 1.1, wide), 0, 0.3)
	end)
end

-- Single petals that come down through the picture, thin and bent like real ones, and soft large ones right before the lens.
function Place:petals(color, count, size)
	local space, list = v3(22, 11, 16), {}
	for i = 1, count do
		local part = Effects.makePart(CFrame.new(), v3(0.24, 0.035, 0.15) * random:NextNumber(0.8, 1.35) * (size or 1))
		UIKit.new("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, part)
		part.Transparency, part.Material, part.Color, part.Parent = 0, Enum.Material.Neon, Effects.neon(color:Lerp(WHITE, random:NextNumber(0, 0.55))), self.folder
		list[i] = { part = part, spot = v3(random:NextNumber(), random:NextNumber(), random:NextNumber()) * space, speed = random:NextNumber(0.9, 1.7), phase = random:NextNumber(0, 6), axis = random:NextUnitVector() }
	end
	self:blur(color, 1, 0.62, 0.34)
	local corner = self.middle - v3(space.X / 2 - 1, 0, 3)
	self:alive(function(time)
		for _, petal in list do
			local sway = time * 1.5 + petal.phase
			local y = (petal.spot.Y - time * petal.speed) % space.Y
			local x = (petal.spot.X - time * 0.7 + math.sin(sway) * 0.5) % space.X
			petal.part.CFrame = CFrame.new(corner + v3(x, y, petal.spot.Z + math.cos(sway * 0.8) * 0.4)) * CFrame.fromAxisAngle(petal.axis, sway * 1.3)
		end
	end)
end

-- A narrow light that runs over a face from the left of the picture to the right and is gone after some seconds.
local function sweep(hero, color, brightness, seconds)
	local lamp = Effects.makePart(CFrame.new(), Vector3.one, seconds + 0.2)
	local light = UIKit.new("SpotLight", { Color = color, Brightness = 0, Range = 8, Angle = 34 }, lamp)
	task.spawn(Effects.animate, seconds, function(t)
		local face = hero.model.Head.Position
		lamp.CFrame = CFrame.lookAt(face + v3(2.4 - 4.8 * t, -0.3, -4), face + v3(1.2 - 2.4 * t, 0.1, 0))
		light.Brightness = brightness * math.sin(t * math.pi)
	end)
end

---- The places

local places = {}

-- The horizon burns, and what stood there is black against it.
places.Kai = {
	sky = { rgb(16, 8, 44), rgb(96, 20, 64), rgb(226, 70, 46), rgb(255, 198, 104) }, ground = rgb(48, 18, 36), key = rgb(255, 214, 180), lamp = { 5, 7, -8 },
	dress = function(set)
		set:paint("glow", 26, 1, 260, 44, rgb(255, 148, 60), 0.25)
		set:paint("glow", 30, 0, 100, 28, rgb(255, 240, 190), 0.05)
		set:lay("glow", 16, 40, 60, 100, rgb(255, 120, 54), 1)
		local BLACK = rgb(34, 8, 30)
		for _, info in { { "SkyTower", 46, 62, 42, 0 }, { "RuinedArch", 24, 44, 17, 14 }, { "RuinedArch", -17, 52, 14, -30 }, { "RuinedArch", 78, 56, 20, 50 }, { "RuinedArch", -52, 58, 22, 20 } } do set:shape(info[1], info[2], -1, info[3], info[4], info[5], BLACK) end
		for _, x in { 12, 28, 47, -8, -24 } do Effects.fireRing(set:at(x, -0.6, 42), rgb(255, 112, 60), 3.4, 6, 1.5) end
		set:drift("glow", rgb(255, 150, 70), 0.3, 34, v3(1.6, 4, 0))
		set:blur(rgb(255, 128, 60), -1, 0.34, 0.34)
		set:lamp(-3.5, 5, 6, rgb(255, 120, 50), 3.4, 15)
		set:lamp(5, 4, 5, rgb(255, 90, 60), 2, 12)
	end,
}

-- Still water under a sky full of stars, that lies in it once more. Lanterns drift on it.
places.Mira = {
	sky = { rgb(6, 10, 54), rgb(18, 40, 128), rgb(58, 118, 204), rgb(190, 234, 255) }, ground = rgb(26, 58, 92), water = true, key = rgb(222, 238, 255), lamp = { 5, 8, -7 },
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
		for i, spot in { { 5.4, 3.2 }, { 7.6, -0.4 }, { -4.6, 4.8 }, { -6.4, 1.2 }, { 2.4, 7.2 }, { -1.8, 9 }, { -3.4, -2 } } do -- around her, for whoever looks down
			local lantern = set:prop("Lantern", spot[1], -0.3, spot[2], 1.5 + i % 3 * 0.25, i * 70)
			Ambience.glow(lantern, Vector3.zero, 3, rgb(255, 190, 104), 1)
			set:lay("glow", spot[1], spot[2] - 1.6, 1.3, 4.2, rgb(255, 196, 116), 1.1, 0.05)
		end
		-- For whoever looks down: stars in the water, a net of light that turns slowly, and one ring after another around her feet
		set:lay("galaxy", 1, 6, 46, 34, rgb(206, 228, 255), 1.5, 0.35, 0.5)
		local net, meshes = set:lay("caustics", 0, 8, 48, 48, rgb(120, 190, 255), 1.2, 0.66)
		for _, label in meshes do label.ScaleType, label.TileSize = Enum.ScaleType.Tile, UDim2.fromScale(0.22, 0.22) end
		local seat, ring, lines = net.CFrame + up * 0.02, set:lay("ring", 0, 0, 1, 1, rgb(210, 238, 255), 1.6)
		set:alive(function(time)
			net.CFrame = seat * CFrame.Angles(0, 0, time * 0.05)
			local share = time < 1.2 and 1 or (time - 1.2) % 2.7 / 2.7 -- she comes from above
			ring.Size = v3(1.4 + 17 * share, 1.4 + 17 * share, 0.05)
			for _, label in lines do label.ImageTransparency = math.min(1, 0.4 + 0.65 * share) end
		end)
		set:drift("sparkle", rgb(190, 232, 255), 0.24, 18, v3(0, 1.4, 0))
		set:lamp(-3.5, 5.5, 5, rgb(120, 200, 255), 2.6, 14)
		set:lamp(4.5, 4, 4.5, rgb(255, 214, 140), 1.6, 11)
	end,
}

-- The far north: a citadel of ice below the northern lights.
places.Bram = {
	sky = { rgb(6, 10, 50), rgb(12, 34, 108), rgb(32, 98, 160), rgb(130, 210, 236) }, ground = rgb(84, 116, 178), key = rgb(226, 238, 255), lamp = { 5, 8, -8 },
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

-- In the middle of a thunderstorm: clouds like towers, near and far, and letters that the wind has taken. With every lightning
-- the edges of the towers light up, and hers too.
places.Juno = {
	sky = { rgb(10, 6, 30), rgb(40, 22, 88), rgb(104, 66, 180), rgb(182, 136, 244) }, ground = rgb(30, 24, 62), key = rgb(228, 218, 255), lamp = { 5, 7, -8 },
	dress = function(set)
		local storm = set:paint("glow", 8, 14, 280, 70, rgb(186, 136, 255), 0.4)
		local FLASH = rgb(236, 214, 255)
		local edges = {}
		-- Where a tower stands, how high it is, its colors, and on which side the light is
		for _, info in {
			{ 44, 66, 50, rgb(98, 68, 172), rgb(168, 124, 236), -1 }, { 4, 70, 38, rgb(98, 68, 172), rgb(168, 124, 236), 1 }, { -40, 64, 54, rgb(98, 68, 172), rgb(168, 124, 236), 1 },
			{ 27, 42, 37, rgb(62, 42, 122), rgb(130, 90, 206), -1 }, { -22, 40, 26, rgb(62, 42, 122), rgb(130, 90, 206), 1 }, { -46, 44, 40, rgb(62, 42, 122), rgb(130, 90, 206), 1 },
			{ 17, 23, 21, rgb(32, 22, 74), rgb(92, 62, 164), -1 }, { -25, 24, 19, rgb(32, 22, 74), rgb(92, 62, 164), 1 },
		} do
			local x, z, high, color, edge, side = table.unpack(info)
			for level = 0, 3 do -- wide at its foot and where it spreads out below the sky, and never quite above one another
				local size, off, y = table.unpack(({ { 0.42, 0, -0.1 }, { 0.36, 0.14, 0.12 }, { 0.42, -0.1, 0.3 }, { 0.5, 0.08, 0.52 } })[level + 1])
				local lean = (off + random:NextNumber(-0.04, 0.04)) * high * side
				table.insert(edges, { part = set:cloud(x + lean, y * high, z + level * 0.06 * high, high * size, color, edge, side, nil, 1), color = Effects.neon(edge) })
			end
		end
		local behind = Effects.makePart(CFrame.new(set:at(-2.4, 6, 2.6)), Vector3.one) -- the lightning on her edge
		behind.Parent = set.folder
		local shine = UIKit.new("PointLight", { Color = rgb(226, 200, 255), Brightness = 0, Range = 12 }, behind)
		for i, info in { { 0.08, 15, 30 }, { 0.62, -11, 26 }, { 1.2, 9, 34 }, { 1.78, 20, 30 }, { 2.4, -14, 32 } } do
			task.delay(info[1], function()
				if not set.folder.Parent then return end
				Effects.strike(set:at(info[2] + 5, 25, info[3]), set:at(info[2], 0, info[3]), rgb(200, 150, 255), 0.5 - 0.03 * i)
				storm.ImageTransparency, shine.Brightness = 0, 9
				for _, lit in edges do lit.part.Color = Effects.neon(FLASH) end
				task.delay(0.05, function()
					Effects.tween(storm, 0.5, { ImageTransparency = 0.4 })
					Effects.tween(shine, 0.2, { Brightness = 0 })
					for _, lit in edges do Effects.tween(lit.part, 0.25, { Color = lit.color }) end
				end)
			end)
		end
		for i = 1, 11 do
			local draw, letter = Strokes.new("Letter", "Letter", WHITE)
			letter.Parent.Parent = set.folder
			local size, wide = 0.7 + i % 3 * 0.25, 4 + i * 1.9 % 5
			set:alive(function(time) -- around an axis behind her, higher and higher
				local angle, share = i * 2.4 + time * (2.6 - wide * 0.14), (i * 0.29 + time * 0.16) % 1
				local place = set:at(-3 + math.cos(angle) * wide * 1.3, 0.5 + share * 12, 11 + math.sin(angle) * wide * 0.8)
				local flutter = CFrame.Angles(0.6 * math.sin(angle * 1.7), 0.9 * math.sin(angle * 1.3 + i), 0.8 * math.sin(angle + i))
				draw(CFrame.lookAt(place, workspace.CurrentCamera.CFrame.Position) * flutter, size * math.clamp(math.min(share, 1 - share) * 8, 0.02, 1), 0, 0)
			end)
		end
		set:drift("sparkle", rgb(210, 160, 255), 0.26, 16, v3(0, 2.4, 0))
		set:lamp(-3.6, 5.6, 5, rgb(170, 100, 255), 3.4, 14)
	end,
}

-- Where many have fought: their swords still stand in the ground, black against a pale light.
places.Sable = {
	sky = { rgb(10, 6, 30), rgb(38, 24, 90), rgb(120, 92, 200), rgb(232, 218, 255) }, ground = rgb(36, 26, 68), key = rgb(224, 214, 255), lamp = { 6, 6, -7 },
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
		set:petals(rgb(150, 116, 236), 24, 1.5)
		set:drift("glow", rgb(190, 160, 255), 0.26, 14, v3(0, 1.8, 0))
		set:lamp(-3.4, 5.6, 5, rgb(150, 110, 255), 3, 14)
	end,
}

-- The night of the festival: lanterns on ropes, and fireworks over the roofs.
places.Tolly = {
	sky = { rgb(10, 12, 58), rgb(46, 28, 110), rgb(142, 58, 134), rgb(255, 158, 116) }, ground = rgb(66, 34, 72), key = rgb(255, 224, 190), lamp = { 5, 7, -8 },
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

-- The first light of a day, above a sea of clouds. The banners of a fleet that is gone still fly there, for her.
places.Astra = {
	sky = { rgb(8, 12, 60), rgb(36, 34, 122), rgb(176, 92, 156), rgb(255, 200, 138) }, ground = rgb(58, 56, 136), edge = 11, key = rgb(255, 240, 220), lamp = { 5, 8, -8 }, pale = true, turn = -30, column = rgb(255, 214, 130),
	behind = { v3(3.4, 2.8, -13), v3(-0.6, 6, 0), 50, v3(2.6, 2.6, -14.2), v3(-0.6, 6.4, 0) },
	dress = function(set)
		set:stars(0.45)
		local x, y, size = 0, 2, 1 -- where the sun comes up, or stands already
		if set.close then x, y, size = -15, 11, 1.5 end
		for i, info in { { -84, 0.7 }, { -58, 0.68 }, { -36, 0.56 }, { -17, 0.68 }, { 6, 0.54 }, { 27, 0.66 }, { 49, 0.56 }, { 70, 0.7 }, { 92, 0.7 } } do -- its rays
			local angle, long = rad(info[1]), (108 + i % 3 * 16) * size
			set:paint("glow", x + math.sin(angle) * long * 0.36, y + math.cos(angle) * long * 0.36, (9 + i % 2 * 5) * size, long, rgb(255, 216, 160), info[2], -info[1])
		end
		set:paint("glow", x, 0, 300, 34, rgb(255, 196, 140), 0.15)
		set:paint("glow", x, y, 90 * size, 40 * size ^ 2, rgb(255, 222, 160), 0.05)
		set:paint("glow", x, y + 1, 40 * size, 30 * size, WHITE, 0)
		set:clouds({
			{ count = 8, wide = 260, y = -7, z = 70, size = 13, color = rgb(222, 132, 150), edge = rgb(255, 216, 160) }, { count = 6, wide = 190, y = -10, z = 50, size = 15, color = rgb(126, 84, 164), edge = rgb(250, 164, 150) }, { count = 5, wide = 130, y = -10.5, z = 32, size = 13, color = rgb(62, 56, 142), edge = rgb(186, 112, 170) },
		}, x)
		for _, info in { { 50, 74, 31, 6 }, { 34, 52, 27, 8 }, { 22, 36, 23, 14 }, { 13.5, 21, 18.5, 20 }, { -40, 74, 31, -6 }, { -27, 52, 27, -8 }, { -25, 34, 23, -14 }, { -21, 20, 19, -22 } } do
			set:banner(info[1], info[2], info[3], info[4], rgb(176, 134, 190):Lerp(rgb(255, 216, 200), info[2] / 74)) -- the nearer ones are darker against the sun
		end
		set:drift("glow", rgb(255, 222, 150), 0.28, 22, v3(0.4, 2, 0))
		set:lamp(-4, 6, 5, rgb(255, 200, 110), 3, 15)
		set:lamp(4.5, 5, 5, rgb(255, 176, 120), 2.4, 13)
	end,
	near = function(_, hero) -- the light of the morning runs up on the blade, from beside her chin to its point
		sweep(hero, rgb(255, 226, 178), 1, 0.9)
		local weapon, began = hero.model.Weapon, os.clock() + 0.3
		task.delay(0.3, Strokes.glint, function()
			return weapon.Base.WorldPosition:Lerp(weapon.Tip.WorldPosition, 0.3 + 0.7 * math.min(1, (os.clock() - began) / 0.5)) - v3(0, 0, 0.3)
		end, rgb(255, 236, 190), 1.1, 0.5)
	end,
}

-- The throne: its stars, and which of them are joined. A high back with a crown of points, a seat, and two arms.
local THRONE = {
	{ -5.2, 0 }, { -5.5, 8.4 }, { -4.6, 12.6 }, { -2.5, 10.6 }, { 0, 16 }, { 2.5, 10.6 }, { 4.6, 12.6 }, { 5.5, 8.4 }, { 5.2, 0 },
	{ -3, 3.6 }, { 3, 3.6 }, { 0, 7.6 }, { -6.4, 4.6 }, { 6.4, 4.6 },
}
local JOINED = { { 5, 4 }, { 5, 6 }, { 4, 3 }, { 6, 7 }, { 3, 2 }, { 7, 8 }, { 4, 12 }, { 6, 12 }, { 2, 13 }, { 8, 14 }, { 13, 10 }, { 14, 11 }, { 10, 11 }, { 2, 1 }, { 8, 9 } }

-- The sky at midnight. Stars far apart are joined to the figures that he rules, beside a dark world with its ring, and behind him
-- to a throne.
places.Orion = {
	sky = { rgb(4, 4, 28), rgb(16, 12, 70), rgb(58, 38, 136), rgb(140, 104, 226) }, ground = rgb(26, 20, 70), key = rgb(226, 220, 255), lamp = { 5, 8, -8 }, turn = -30, column = rgb(150, 116, 255),
	dark = true, poster = { v3(1.3, 3.5, -7), v3(1.2, 4, 0), 40 },
	dress = function(set)
		set:stars(0.15)
		-- The throne, of which one sees only stars at first
		local seat, nodes = set:at(-5.2, 0, 22), {}
		for i, spot in THRONE do
			nodes[i] = seat + v3(spot[1] * 1.45, spot[2], 0)
			Effects.picture(CFrame.lookAlong(nodes[i], -Vector3.zAxis), i == 5 and 3.4 or 1.9, Images.sparkle, rgb(226, 214, 255), 2).Parent = set.folder
		end
		set.lines = {}
		for i, pair in JOINED do
			local from, to = nodes[pair[1]], nodes[pair[2]]
			local line = set:block(CFrame.lookAt(from, to), v3(0.1, 0.1, 0.1), rgb(176, 156, 255))
			line.Transparency = 1
			set.lines[i] = { part = line, from = from, to = to }
		end
		set:paint("glow", -10, 2, 300, 40, rgb(150, 110, 255), 0.35)
		if set.close then -- a cloud of stars that glows, so that one sees somebody dark before it
			set:paint("glow", -17, 14, 150, 92, rgb(150, 104, 255), 0.25, 24)
			set:paint("glow", -18, 15, 74, 58, rgb(214, 190, 255), 0.12, 24)
			set:paint("glow", -4, 27, 60, 22, rgb(255, 170, 226), 0.5, 30)
		end
		local world = Models.Heroes.Orion.Weapon:Clone() -- the one he carries is a small image of it
		for _, thing in world:GetChildren() do
			if not thing:IsA("SurfaceAppearance") then thing:Destroy() end
		end
		world.Size *= 30 / world.Size.Y
		world.Anchored, world.CanCollide, world.CanTouch, world.CanQuery = true, false, false, false
		world.CFrame = CFrame.new(set:at(11, 18, 44)) * CFrame.Angles(0.3, 0.6, 0.35)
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
	near = function(_, hero) sweep(hero, rgb(206, 186, 255), 1, 0.8) end, -- the light of his star
	last = function(set) -- light runs from star to star, from the point of its back down to the ground
		for i, line in set.lines do
			task.delay(0.04 * i, function()
				line.part.Transparency = 0.15
				task.spawn(Effects.animate, 0.16, function(t)
					local tip = line.from:Lerp(line.to, math.max(t, 0.02))
					line.part.Size, line.part.CFrame = v3(0.13, 0.13, (tip - line.from).Magnitude), CFrame.lookAt((line.from + tip) / 2, tip)
				end)
			end)
		end
	end,
}

-- A hall in the dark, with a great window of stained glass. It wakes when her star comes down: three spots of light, and out of
-- them ring after ring.
-- A pillar out of drums of stone in two tones, dark and lit on one side (1 is the left of the picture). No two drums are quite the
-- same, so its edges are ragged like those of old stone. broken: whether only splinters are left where its top was.
local function pillar(set, x, z, high, wide, dark, lit, side, broken)
	local y, i = -1, 0
	while y < high do
		i += 1
		local tall = wide * (1.1 + i * 0.37 % 0.5)
		local broad, off = wide * (0.94 + i * 0.29 % 0.13), wide * (i * 0.41 % 0.08 - 0.04)
		local share = 0.42 + i * 0.53 % 0.2 -- of it that the light reaches
		set:block(CFrame.new(set:at(x + off, y + tall / 2, z)), v3(broad, tall, wide), dark)
		set:block(CFrame.new(set:at(x + off + side * broad * (1 - share) / 2, y + tall / 2, z - wide * 0.5)), v3(broad * share, tall * 0.985, 0.1), lit)
		if i % 3 == 1 then -- a piece has come off its lit edge
			local chip = wide * (0.2 + i * 0.17 % 0.12)
			set:block(CFrame.new(set:at(x + off + side * (broad / 2 - chip * 0.3), y + tall * 0.9, z - wide * 0.52)) * CFrame.Angles(0, 0, rad(38 + i * 9)), v3(chip, chip * 1.3, 0.1), dark)
		end
		y += tall
	end
	if not broken then return end
	for k = -1, 1 do
		local size = v3(wide * 0.46, wide * (1.5 - 0.35 * (k * side + 1)), wide * 0.8)
		set:block(CFrame.new(set:at(x + k * wide * 0.3, y, z)) * CFrame.Angles(0, 0, rad(k * 11 + 6)), size, k == side and lit or dark)
	end
end

places.Celeste = {
	sky = { rgb(8, 10, 44), rgb(16, 18, 72), rgb(34, 28, 102), rgb(60, 44, 130) }, ground = rgb(40, 34, 92), key = rgb(255, 236, 246), lamp = { 5, 8, -8 }, pale = true, turn = -30, column = rgb(255, 160, 210), close = "Moonlit",
	dress = function(set)
		set.glow = set:paint("glow", 0, 14, 150, 70, rgb(150, 70, 170), 0.82)
		for i, z in { 24, 14, 4 } do -- broken pillars with the light of the moon on the side of the window, the nearer ones darker
			for side = -1, 1, 2 do pillar(set, side * (13 + 6 * i), z, 17 + 5 * i + 6 * side, 3, rgb(44 - 7 * i, 36 - 6 * i, 110 - 18 * i), rgb(142 - 16 * i, 112 - 14 * i, 214 - 18 * i), -side, true) end
		end
		set.spots = {}
		for i = 1, 3 do
			local angle = rad(i * 120 - 90)
			local spot = Effects.picture(CFrame.lookAlong(set:at(math.cos(angle) * 7, 12.5 + math.sin(angle) * 7, 25.4), -Vector3.zAxis), 3.4, Images.glow, rgb(255, 150, 205), 1.8)
			spot.Parent = set.folder
			set.spots[i] = spot
		end
		set:petals(rgb(255, 170, 208), 26)
		set:lamp(-4, 6, 5, rgb(255, 120, 190), 3, 15)
		set:lamp(4.5, 5, 5, rgb(150, 130, 255), 2, 12)
	end,
	land = function(set)
		local middle = set:at(0, 12.5, 26)
		for _, spot in set.spots do
			Effects.tween(spot, 0.12, { Position = middle - v3(0, 0, 0.6), Size = v3(9, 9, 0.05) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.16, spot.Destroy, spot)
		end
		RoseWindow.open(CFrame.lookAlong(middle, -Vector3.zAxis), 25, 0.34, 1.7, set.folder, true, true)
		Effects.tween(set.glow, 0.4, { ImageTransparency = 0.5 })
		for _, x in { -7, 0, 7 } do Ambience.shaft(set:at(x, 16, 25), set:at(x * 0.7, 0, -2), 6, rgb(255, 170, 214)).Parent = set.folder end
	end,
}

-- The same hall by day would be a ruin. Through the hole in its roof one sees the moon that is dead, and its light falls on her.
places.Moonlit = {
	sky = { rgb(10, 9, 44), rgb(32, 24, 88), rgb(74, 48, 140), rgb(126, 88, 182) }, ground = rgb(34, 27, 80), key = rgb(255, 236, 240), lamp = { 5, 8, -8 }, pale = true, turn = 0, column = rgb(255, 176, 216), side = -1, poster = { v3(-2, 4, -6.2), v3(-1.95, 4.15, 0), 40 },
	dress = function(set)
		set:stars(0.4)
		set:paint("glow", 9, 21, 150, 124, rgb(255, 150, 206), 0.35)
		local moon = DeadMoon.new(set:at(7, 17, 62), 38, rgb(255, 190, 220), set.folder, true)
		set:lamp(-14, 38, 32, rgb(255, 222, 236), 2.8, 60) -- on the side of it that one sees
		moon.model.Name = "Moon"
		local FAR_STONE, STONE, NEAR_STONE = rgb(40, 30, 96), rgb(26, 19, 70), rgb(15, 11, 48)
		-- What is left of the wall behind it, and of the roof: broken on every side
		for _, info in { { -23, 46, 33, -20 }, { 38, 48, 30, 24 }, { -52, 52, 38, 10 } } do
			set:shape("RuinedArch", info[1], -1, info[2], info[3], info[4], FAR_STONE)
			set:shape("RuinedArch", info[1] + (info[1] > 7 and -0.7 or 0.7), -0.6, info[2] + 0.9, info[3], info[4], rgb(112, 78, 164)) -- what the moon lights of it
		end
		for _, info in { { -30, 31, 26, 9, -12 }, { -17, 34, 12, 6, 18 }, { -11.5, 29.5, 5, 4, -38 }, { 30, 33, 16, 7, -20 }, { 24, 28, 5, 4, 32 }, { 44, 29, 22, 10, 8 }, { 6, 38, 40, 7, -3 } } do
			set:block(CFrame.new(set:at(info[1], info[2], 42)) * CFrame.Angles(0, 0, rad(info[5])), v3(info[3], info[4], 5), STONE)
		end
		set:block(CFrame.new(set:at(-1, 25.5, 41)) * CFrame.Angles(0, 0, rad(20)), v3(21, 0.9, 1.4), STONE) -- a beam still hangs before the moon
		-- Pillars, some of them broken, with the light of the moon on one side
		for _, info in { { -19, 24, 60, 3.4 }, { -31, 34, 60, 3.6 }, { 10.5, 21, 13, 3.2, -24 }, { 15.5, 11, 60, 3.4 }, { 27, 30, 22, 3.6, 20 } } do
			local x, z, high, wide, broken = table.unpack(info)
			local near = z < 22
			pillar(set, x, z, math.min(high, z * 1.5 + 8), wide, near and NEAR_STONE or STONE, near and rgb(92, 66, 148) or rgb(118, 84, 172), x > 10 and -1 or 1, broken)
			set:block(CFrame.new(set:at(x, 0.5, z)), v3(wide * 1.5, 1.4, wide * 1.5), near and NEAR_STONE or STONE)
		end
		for i = 1, 11 do -- stones that have come down
			local side = i % 2 == 0 and -1 or 1
			local size = 0.5 + i * 0.37 % 1.1
			set:block(CFrame.new(set:at(side * (4 + i * 1.7), size * 0.3, 8 + i * 5 % 13)) * CFrame.Angles(i, i * 2, i * 3), Vector3.one * size, i % 3 == 0 and NEAR_STONE or STONE)
		end
		for _, info in { { -1, -7.5 }, { 9, 2.5 } } do -- two wide beams from the moon down to the floor, with dust in them
			local from, to = set:at(info[1], 30, 26), set:at(info[2], 0, 6)
			local shaft = Ambience.shaft(from, to, 9, rgb(255, 196, 224))
			local beam = shaft.Beam -- only the middle of its glow, so that it reaches the floor
			beam.TextureLength, beam.Transparency = 0.06, NumberSequence.new(0.5, 0.74)
			beam:SetTextureOffset(0.47)
			shaft.Parent = set.folder
			set:lay("glow", info[2], 7, 9, 6, rgb(255, 196, 224), 0.8)
			local dust = Ambience.motes(CFrame.lookAt(from:Lerp(to, 0.68), to), v3(5, 5, 20), rgb(255, 214, 232), 16)
			dust.Parent = set.folder
		end
		set:petals(rgb(255, 170, 208), 30)
		set:drift("glow", rgb(255, 206, 228), 0.2, 14, v3(-0.6, 0.8, 0))
		set:lamp(-4.4, 7.4, 4.6, rgb(255, 206, 226), 3.4, 15)
		set:lamp(4.4, 5, 5, rgb(170, 130, 255), 2, 12)
	end,
}

---- Building one

local GROUND = v3(WIDE, 4, 190)
local NEAR = 6 -- how far behind the hero the ground begins to melt into the light at the horizon

-- Night, with a little of somebody's color at the horizon: for whoever has no place of their own.
local function anywhere(colors)
	return {
		sky = { rgb(6, 8, 40), rgb(18, 20, 82), rgb(48, 44, 142), rgb(112, 104, 220) }, ground = rgb(26, 24, 74), key = rgb(255, 246, 240), lamp = { 5, 8, -8 }, column = colors.color, turn = -25,
		dress = function(set)
			set:stars(0.35)
			set:drift("glow", colors.color, 0.26, 24, v3(0, 2, 0))
			set:lamp(-4, 5.5, 5, colors.color, 3, 14)
			set:lamp(4.5, 5, 5, rgb(110, 120, 255), 2, 12)
		end,
	}
end

-- Builds the place of a hero around a point, or one that fits everybody. colors are theirs. close: for the eyes of a 5-star hero and
-- the picture that stays.
function Place.new(id, colors, middle, parent, close)
	local plan = places[id] or anywhere(colors)
	local folder = UIKit.new("Folder", { Name = "Place" }, parent)
	local self = setmetatable({ plan = plan, middle = middle, folder = folder, close = close }, Place)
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
		local mist = Effects.picture(CFrame.lookAlong(self:at(0, 1.6, 42), -Vector3.zAxis), 1, Images.glow, light, 1) -- the horizon is no line behind it
		mist.Size, mist.Parent = v3(240, 11, 0.05), folder
	end
	self:lamp(plan.lamp[1], plan.lamp[2], plan.lamp[3], plan.key, plan.pale and 0.5 or 0.7, 17)
	plan.dress(self)
	return self
end

return Place
