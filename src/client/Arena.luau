-- The floating battlefield: an island with a star floor, ruins, trees and other islands drifting behind it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Images = require(Shared.Data.Images)
local Props = Shared.Models.Props

local Arena = {}

local rad = math.rad

-- height in studs; the prop stands on the position
local function place(parent, name, position, height, turn, stretch)
	local prop = Props[name]:Clone()
	local scale = height / prop.Size.Y
	prop.Size *= stretch and Vector3.new(scale * stretch, scale, scale * stretch) or scale
	prop.PivotOffset = CFrame.new(0, -prop.Size.Y / 2, 0)
	prop.Anchored, prop.CanCollide, prop.CanTouch, prop.CanQuery = true, false, false, false
	prop:PivotTo(CFrame.new(position) * CFrame.Angles(0, rad(turn or 0), 0))
	prop.Parent = parent
	return prop
end

local function disc(parent, center, radius, top, color)
	local part = Instance.new("Part")
	part.Name = "Floor"
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(3, radius * 2, radius * 2)
	part.CFrame = CFrame.new(center + Vector3.new(0, top - 1.5, 0)) * CFrame.Angles(0, 0, rad(90))
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored, part.CanCollide = true, false
	part.Parent = parent
	return part
end

local ISLAND_HEIGHT = 66
local GRASS = -2.4 -- the floor is a raised platform, so the bumpy grass stays below it

-- center is the middle of the floor. Enemies stand towards -Z.
function Arena.build(center)
	local folder = Instance.new("Folder")
	folder.Name = "Arena"
	local function at(x, y, z) return center + Vector3.new(x, y, z) end

	place(folder, "IslandBase", at(0, GRASS - ISLAND_HEIGHT * 0.965, 0), ISLAND_HEIGHT)
	local floor = disc(folder, center, 24, 0, Color3.fromRGB(128, 124, 178))
	disc(folder, center, 25.5, -0.9, Color3.fromRGB(236, 205, 160))
	disc(folder, center, 27.5, -1.7, Color3.fromRGB(150, 146, 196))
	local inlay = Instance.new("Decal")
	inlay.Face = Enum.NormalId.Right
	inlay.Texture = Images.inlay
	inlay.Transparency = 0.5
	inlay.Parent = floor

	-- Ruins and crystals in an arc behind the enemies
	place(folder, "RuinedArch", at(-20, GRASS, -28), 18, 24)
	place(folder, "RuinedArch", at(3, GRASS, -33), 21, -4)
	place(folder, "RuinedArch", at(26, GRASS, -24), 17, -38)
	place(folder, "Crystals", at(-31, GRASS, -13), 9, 40)
	place(folder, "Crystals", at(-9, GRASS, -32), 7, 160)
	place(folder, "Crystals", at(15, GRASS, -31), 9, 250)
	place(folder, "Crystals", at(33, GRASS, -8), 8, 20)
	place(folder, "BlossomTree", at(-33, GRASS, 3), 18, 30)
	place(folder, "BlossomTree", at(34, GRASS, 6), 16, 200)
	place(folder, "StarLamp", at(-26, GRASS, -6), 8, 60)
	place(folder, "StarLamp", at(26, GRASS, -6), 8, -60)

	-- The world around it
	place(folder, "FloatingIsland", at(-95, -38, -120), 60, 20)
	place(folder, "FloatingIsland", at(110, -20, -150), 74, 130)
	place(folder, "SkyTower", at(-35, -30, -210), 120, 15)
	place(folder, "FloatingIsland", at(-150, 6, 20), 52, 210)
	place(folder, "FloatingIsland", at(140, -26, 50), 58, 300)
	local clouds = {
		{ -60, -34, -70, 22 }, { 55, -36, -80, 26 }, { 0, -44, -110, 34 }, { -100, -40, -20, 28 }, { 105, -44, -30, 30 },
		{ -70, -42, 60, 26 }, { 80, -44, 70, 30 }, { 10, -50, 90, 30 }, { -160, -50, -160, 50 }, { 180, -50, -190, 56 },
	}
	for i, cloud in clouds do
		place(folder, "Cloud", at(cloud[1], cloud[2], cloud[3]), cloud[4], i * 70, 1.7).CastShadow = false
	end
	return folder
end

return Arena
