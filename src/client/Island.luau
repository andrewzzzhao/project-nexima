-- How the home island is laid out on this player's screen. The plaza is for running: flower pots and lamps stand on the lawn in
-- front of the houses, and between them masts with banners and chains of little lights. Whatever glows gets smaller before it
-- comes close to the camera and is gone there, or it would be a large white disc in front of everything.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Ambience = require(script.Parent.Ambience)
local Effects = require(script.Parent.Effects)
local Paving = require(script.Parent.Paving)
local UIKit = require(script.Parent.UIKit)
local Wind = require(script.Parent.Wind)

local Island = {}

local new = UIKit.new
local v2, v3, up = Vector2.new, Vector3.new, Vector3.yAxis
local LAWN = -1.2 -- how high the grass is

-- { where something stands in the place, where it stands here }: x and z from the middle of the fountain. Nothing is on the ways
-- from the arch to the fountain, around it, to the star gate and to the doors of the houses
local MOVES = {
	StarLamp = {
		{ v2(0, -52), v2(6, -62.5) }, { v2(52, 0), v2(63.6, -7.2) }, { v2(36.8, 36.8), v2(58.7, 25.5) }, { v2(19.5, 48.2), v2(37.6, 51.8) },
		{ v2(-52, 0), v2(-61.4, -18.2) }, { v2(-36.8, 36.8), v2(-62.1, 15.5) }, { v2(-19.5, 48.2), v2(-42.8, 47.6) },
	},
	Planter = {
		{ v2(18, -43.4), v2(-16.4, -57.9) }, { v2(-18, -43.4), v2(-42, -43.2) }, { v2(43.4, -18), v2(40.4, -64.8) }, { v2(43.4, 18), v2(63.7, 9.9) },
		{ v2(18, 43.4), v2(50.25, 40.5) }, { v2(-43.4, 18), v2(-56.4, 31.4) }, { v2(-43.4, -18), v2(-64.5, -2.1) }, { v2(-18, 43.4), v2(-16.5, 78) },
	},
}
MOVES.Lamp, MOVES.LampLight = MOVES.StarLamp, MOVES.StarLamp -- what one runs against, and what shines
-- The two smaller pots next to every large one: { how large, how far to the middle of the plaza, how far aside }
local SMALLER = { { 0.72, 2, 3.4 }, { 0.55, 2.6, -2.6 } }

-- The masts, in the order in which chains of lights hang between them: { x, z, whether a chain leads to the next one }
local MASTS = {
	{ 55.4, -32, true }, { 66.8, 10, true }, { 52.8, 42, true }, { 23.7, 61.6 },
	{ -54.6, -33.4, true }, { -67.5, -1.8, true }, { -58.7, 33.2, true }, { -23.7, 61.6 },
	{ -14.4, -61.6, large = true }, { -44.2, -42.6, large = true }, -- on both sides of the castle's door
}
local TALL, SAG = 21, 2.6 -- studs: a mast above the grass, and how far a chain hangs down in the middle
local POLE, GOLD, STONE = Color3.fromRGB(240, 232, 226), Color3.fromRGB(240, 196, 110), Color3.fromRGB(214, 203, 210)

-- The houses where somebody cooks, by where they stand (x, z), and where the chimney is: aside and to the back, as shares of the
-- house's size, and how high it ends below the top of the roof, in studs
local COOKS = { v2(-69.4, -30.9), v2(73.7, -18.4) }
local ASIDE, BACK, BELOW = 0.24, 0.1, 0.8

local GONE, WHOLE = 14, 20 -- studs from the camera: up to there a light is gone, and from there on it is as large as it should be

local banners, shy, smoke = {}, {}, {} -- functions(now), lights as { spot, set, share }, and what rises out of the chimneys

-- Something that must not come close to the camera. set(share) makes it smaller: 1 is as it should be, 0 is gone.
local function keepAway(spot, set) table.insert(shy, { spot = spot, set = set, share = 1 }) end

local function solid(parent, class, properties)
	properties.Anchored, properties.CanCollide, properties.CanTouch, properties.CanQuery = true, false, false, false
	properties.Material = properties.Material or Enum.Material.SmoothPlastic
	return new(class, properties, parent)
end

-- What one runs against: something round that can't be seen.
local function wall(parent, spot, wide, high)
	new("Part", {
		Name = "Post", Anchored = true, CanTouch = false, CanQuery = false, Transparency = 1, Shape = Enum.PartType.Cylinder,
		Size = v3(high, wide, wide), CFrame = CFrame.new(spot + up * high / 2) * CFrame.Angles(0, 0, math.pi / 2),
	}, parent)
end

-- Puts a piece of the map where it belongs. Returns whether it is one that moves.
local function move(piece)
	for _, way in MOVES[piece.Name] or {} do
		local from, to = way[1], way[2]
		if (v2(piece.Position.X, piece.Position.Z) - from).Magnitude > 1 then continue end
		-- It keeps looking to the middle
		local turn = math.atan2(to.X, to.Y) - math.atan2(from.X, from.Y)
		piece.CFrame = CFrame.new(to.X, piece.Position.Y + LAWN, to.Y) * CFrame.Angles(0, turn, 0) * piece.CFrame.Rotation
		return true
	end
	return false
end

local function plant(folder, pot)
	if not move(pot) then return end
	local spot = v3(pot.Position.X, LAWN, pot.Position.Z)
	local front = -v3(spot.X, 0, spot.Z).Unit
	local side = front:Cross(up)
	Paving.shade(folder, spot, 11.5, 11.5, 0.62)
	for i, info in SMALLER do
		local place = spot + front * info[2] + side * info[3]
		Effects.prop(folder, pot, place, pot.Size.Y * info[1], i * 130)
		wall(folder, place, 4.4 * info[1], 6)
		Paving.shade(folder, place, 11.5 * info[1], 11.5 * info[1], 0.62)
	end
end

local function light(folder, lamp)
	move(lamp)
	local foot = lamp.Position - up * lamp.Size.Y / 2
	Paving.shade(folder, foot, 6, 6, 0.6)
	local front = -(foot * v3(1, 0, 1)).Unit
	Paving.pool(folder, foot + front * 3.4, 5.4, math.atan2(front.X, front.Z))
	for _, picture in Ambience.lamp(lamp) do
		local gui = picture.Parent
		local size = gui.Size.X.Scale
		keepAway(lamp.Position + up * lamp.Size.Y * 0.3, function(share) gui.Size = UDim2.fromScale(size * share, size * share) end)
	end
end

local function mast(folder, cloths, info)
	local spot = v3(info[1], LAWN, info[2])
	local front = -v3(spot.X, 0, spot.Z).Unit
	local side = front:Cross(up)
	local facing = CFrame.fromMatrix(spot, side, up)
	solid(folder, "Part", { Name = "Mast", Shape = Enum.PartType.Cylinder, Color = POLE, Size = v3(TALL, 0.46, 0.46), CFrame = facing * CFrame.new(0, TALL / 2, 0) * CFrame.Angles(0, 0, math.pi / 2) })
	solid(folder, "Part", { Name = "Mast", Shape = Enum.PartType.Cylinder, Color = STONE, Size = v3(0.7, 1.7, 1.7), CFrame = facing * CFrame.new(0, 0.35, 0) * CFrame.Angles(0, 0, math.pi / 2) })
	solid(folder, "Part", { Name = "Mast", Shape = Enum.PartType.Ball, Color = GOLD, Size = v3(1, 1, 1), CFrame = facing * CFrame.new(0, TALL + 0.3, 0) })
	wall(folder, spot, 1.4, 8)
	Paving.shade(folder, spot, 5, 5, 0.6)

	local wide, long, high = info.large and 3.6 or 2.7, info.large and 10.5 or 7.6, TALL - 2.6
	solid(folder, "Part", { Name = "Mast", Color = GOLD, Size = v3(wide + 0.7, 0.24, 0.24), CFrame = facing * CFrame.new(0, high, -0.36) })
	table.insert(banners, Ambience.banner(cloths, facing * CFrame.new(0, high, -0.42), wide, long))
	return spot + up * (TALL - 1)
end

-- A chimney on the roof of a house, with smoke that the wind takes along.
local function chimney(parent, house)
	local size = house.Size
	local top = house.CFrame * CFrame.new(size.X * ASIDE, size.Y / 2 - BELOW, size.Z * BACK)
	solid(parent, "Part", { Name = "Chimney", Color = STONE, Size = v3(1.5, 7, 1.5), CFrame = top * CFrame.new(0, -3.5, 0) })
	solid(parent, "Part", { Name = "Chimney", Color = POLE, Size = v3(2, 0.5, 2), CFrame = top })
	local mouth = Effects.makePart(top * CFrame.new(0, 0.4, 0), v3(0.7, 0.1, 0.7))
	mouth.Parent = parent
	local function curve(...)
		local points = {}
		for _, point in { ... } do table.insert(points, NumberSequenceKeypoint.new(point[1], point[2])) end
		return NumberSequence.new(points)
	end
	table.insert(smoke, new("ParticleEmitter", {
		Texture = Images.puff, Color = ColorSequence.new(Color3.fromRGB(250, 244, 255), Color3.fromRGB(214, 200, 238)), LightInfluence = 0.5, LightEmission = 0,
		Rate = 1.5, Lifetime = NumberRange.new(4, 5.5), Speed = NumberRange.new(2.2, 2.8), SpreadAngle = Vector2.new(7, 7), Drag = 0.25,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-16, 16), Size = curve({ 0, 0.8 }, { 0.3, 1.9 }, { 1, 4 }), Transparency = curve({ 0, 0.5 }, { 0.15, 0.3 }, { 0.6, 0.62 }, { 1, 1 }),
	}, mouth))
end

-- Sets the island up. garlands and cloths are the folders for masts and lights, and for what waves in the wind.
function Island.arrange(map, garlands, cloths)
	local function each(folder, handle)
		folder.ChildAdded:Connect(handle)
		for _, piece in folder:GetChildren() do handle(piece) end
	end
	each(map:WaitForChild("Garden"), function(piece)
		if piece.Name == "Planter" then plant(garlands, piece) end
		if piece.Name == "StarLamp" then light(garlands, piece) end
		if piece.Name == "LampLight" then move(piece) end
	end)
	each(map:WaitForChild("Walls"), move)
	each(map:WaitForChild("City"), function(piece)
		for _, spot in COOKS do
			if piece.Name == "TownHouse" and (v2(piece.Position.X, piece.Position.Z) - spot).Magnitude < 1 then chimney(garlands, piece) end
		end
	end)

	local before
	for _, info in MASTS do
		local top = mast(garlands, cloths, info)
		if before then
			for _, bulb in Ambience.garland(garlands, before, top, SAG) do
				local size = bulb.Size
				keepAway(bulb.Position, function(share)
					bulb.Size, bulb.Transparency = size * math.max(share, 0.05), share == 0 and 1 or 0
				end)
			end
		end
		before = info[3] and top
	end
end

-- Every frame while somebody sees the island.
function Island.update(now)
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, thing in shy do
		local share = math.clamp(((thing.spot - eye).Magnitude - GONE) / (WHOLE - GONE), 0, 1)
		if share ~= thing.share then
			thing.share = share
			thing.set(share)
		end
	end
	for _, fly in banners do fly(now) end
	for _, puffs in smoke do puffs.Acceleration = Wind.way * (0.5 + 1.6 * Wind.at(puffs.Parent.Position, now)) end
end

return Island
