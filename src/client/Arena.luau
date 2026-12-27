-- The floating battlefield: an island with a star floor, ruins, trees and other islands drifting behind it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Ambience = require(script.Parent.Ambience)
local Effects = require(script.Parent.Effects)

local Arena = {}

local rad = math.rad
local place = Effects.prop
local random = Random.new()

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
	-- The star in the floor lights up slowly and dims again
	local shine, labels = Effects.picture(CFrame.new(at(0, 0.05, 0)) * CFrame.Angles(rad(90), 0, 0), 48, Images.inlay, Color3.fromRGB(165, 205, 255), 1.4)
	shine.Parent = folder
	for _, label in labels do
		label.ImageTransparency = 0.9
		Ambience.breathe(label, 3.5, { ImageTransparency = 0.45 })
	end

	-- Ruins and crystals in an arc behind the enemies
	place(folder, "RuinedArch", at(-20, GRASS, -28), 18, 24)
	place(folder, "RuinedArch", at(3, GRASS, -33), 21, -4)
	place(folder, "RuinedArch", at(26, GRASS, -24), 17, -38)
	Ambience.crystals(place(folder, "Crystals", at(-31, GRASS, -13), 9, 40))
	Ambience.crystals(place(folder, "Crystals", at(-9, GRASS, -32), 7, 160))
	Ambience.crystals(place(folder, "Crystals", at(15, GRASS, -31), 9, 250))
	Ambience.crystals(place(folder, "Crystals", at(33, GRASS, -8), 8, 20))
	place(folder, "BlossomTree", at(-33, GRASS, 3), 18, 30)
	place(folder, "BlossomTree", at(34, GRASS, 6), 16, 200)
	Ambience.lamp(place(folder, "StarLamp", at(-26, GRASS, -6), 8, 60))
	Ambience.lamp(place(folder, "StarLamp", at(26, GRASS, -6), 8, -60))

	-- The world around it
	Ambience.sway(place(folder, "FloatingIsland", at(-95, -38, -120), 60, 20), Vector3.new(0, 4, 0), 9)
	Ambience.sway(place(folder, "FloatingIsland", at(110, -20, -150), 74, 130), Vector3.new(0, -5, 0), 11)
	place(folder, "SkyTower", at(-35, -30, -210), 120, 15)
	Ambience.sway(place(folder, "FloatingIsland", at(-150, 6, 20), 52, 210), Vector3.new(0, -4, 0), 10)
	Ambience.sway(place(folder, "FloatingIsland", at(140, -26, 50), 58, 300), Vector3.new(0, 4, 0), 8)
	local clouds = {
		{ -60, -34, -70, 22 }, { 55, -36, -80, 26 }, { 0, -44, -110, 34 }, { -100, -40, -20, 28 }, { 105, -44, -30, 30 },
		{ -70, -42, 60, 26 }, { 80, -44, 70, 30 }, { 10, -50, 90, 30 }, { -160, -50, -160, 50 }, { 180, -50, -190, 56 },
	}
	for i, spot in clouds do
		local cloud = place(folder, "Cloud", at(spot[1], spot[2], spot[3]), spot[4], i * 70, 1.7)
		cloud.CastShadow = false
		Ambience.sway(cloud, Vector3.new(i % 2 == 0 and 16 or -16, 0, 0), 34 + i * 2)
	end

	-- The air above it: light between the ruins, petals and motes, and now and then a falling star
	local sunbeams = Instance.new("Folder")
	sunbeams.Name, sunbeams.Parent = "Sunbeams", folder
	for _, x in { -34, -8, 14, 38 } do
		Ambience.shaft(at(x + 12, 44, -46), at(x - 4, -8, -40), 15, Color3.fromRGB(255, 232, 214)).Parent = sunbeams
	end
	Ambience.petals(CFrame.new(at(0, 18, -8)), Vector3.new(76, 1, 56), 9).Parent = folder
	Ambience.motes(CFrame.new(at(0, 5, -8)), Vector3.new(60, 10, 44), Color3.fromRGB(255, 232, 190), 14).Parent = folder
	task.spawn(function()
		while true do
			task.wait(random:NextNumber(3, 8))
			if not folder:IsDescendantOf(workspace) then return end
			local from = at(random:NextNumber(-90, 190), random:NextNumber(95, 140), -225)
			Effects.star(from, from + Vector3.new(-120, -52, 0), Color3.fromRGB(225, 238, 255), 1.6, 1.1, Enum.EasingStyle.Linear).Parent = folder
		end
	end)
	return folder
end

return Arena
