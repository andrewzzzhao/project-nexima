-- The floating battlefield: a stage of dull stone with the stars in it, with a star gate, ruins, trees and other
-- islands around it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Ambience = require(script.Parent.Ambience)
local Effects = require(script.Parent.Effects)
local Petals = require(script.Parent.Petals)
local Surfaces = require(script.Parent.Surfaces)
local UIKit = require(script.Parent.UIKit)

local Arena = {}

local rad, up, v3 = math.rad, Vector3.yAxis, Vector3.new
local place, new = Effects.prop, UIKit.new
local random = Random.new()
local rgb = Color3.fromRGB

-- The light is violet and makes stone much bluer than it is, so these are greyer than what one sees. They are light enough for the
-- dark coats and robes to stand out.
local STONE, BAND, GOLD = rgb(96, 92, 132), rgb(74, 69, 112), rgb(240, 196, 118)
local STEPS = { rgb(104, 97, 156), rgb(118, 110, 170), rgb(132, 123, 184) } -- of the stage, from below
local PALE = STONE:Lerp(Color3.new(1, 1, 1), 0.1) -- inside the rays of the star
local LAMPS = Effects.neon(rgb(204, 142, 62)) -- the small lights around the edge
local GRASS = -2.4 -- the floor is a raised stage, so the bumpy grass stays below it

---- The stage

local function solid(class, properties, parent)
	local part = new(class, properties, nil)
	part.Name, part.Material = "Floor", Enum.Material.SmoothPlastic
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	part.Parent = parent
	return part
end

-- Gold is polished, stone is dull.
local function disc(parent, center, radius, top, color)
	local part = solid("Part", {
		Shape = Enum.PartType.Cylinder, Size = v3(3, radius * 2, radius * 2), CFrame = CFrame.new(center + up * (top - 1.5)) * CFrame.Angles(0, 0, rad(90)),
		Color = color,
	}, parent)
	if color ~= GOLD then part.Material = Surfaces.STONE end
	return part
end

-- A thin ring of short straight pieces, sharp from every distance.
local function ring(parent, center, radius, width, top, color, count, material)
	local long = 2 * (radius + width / 2) * math.tan(math.pi / count)
	for i = 1, count do
		solid("Part", { Size = v3(long, 0.1, width), CFrame = CFrame.new(center + up * (top - 0.05)) * CFrame.Angles(0, i / count * math.pi * 2, 0) * CFrame.new(0, 0, radius), Color = color, CastShadow = false }, parent).Material = material or Enum.Material.SmoothPlastic
	end
end

-- One ray of the star in the floor: a pale triangle between two thin lines of gold.
local function ray(parent, center, angle, length, width, top)
	local out = CFrame.Angles(0, rad(angle), 0).LookVector
	for side = -1, 1, 2 do
		local across = out:Cross(up) * side
		solid("WedgePart", { Size = v3(0.1, width, length), CFrame = CFrame.fromMatrix(center + up * (top - 0.05) + out * length / 2 + across * width / 2, across:Cross(-out), across, -out), Color = PALE, CastShadow = false }, parent).Material = Surfaces.STONE
		local from, to = center + across * width + up * (top - 0.042), center + out * length + up * (top - 0.042)
		solid("Part", { Size = v3(0.15, 0.1, (to - from).Magnitude), CFrame = CFrame.lookAt((from + to) / 2, to), Color = GOLD, CastShadow = false }, parent)
	end
end

-- Its highest pieces end at the height of the ground, where the units stand. Returns what of it changes with the story (see StageLight).
local function stage(folder, center)
	for i, step in { { 41.5, -1.9 }, { 38.6, -1.25 }, { 36, -0.6 } } do
		disc(folder, center, step[1], step[2], STEPS[i])
		if i > 1 then ring(folder, center, step[1] - 0.1, 0.26, step[2] + 0.02, Surfaces.worn(STEPS[i]), 40, Surfaces.STONE) end -- its edge
	end
	disc(folder, center, 34, -0.09, BAND)
	local floor = disc(folder, center, 29, -0.06, STONE)
	-- The stars of the sky, slowly passing by in the stone
	local sky = new("Texture", { Face = Enum.NormalId.Right, Texture = Images.galaxy, Color3 = rgb(205, 190, 255), Transparency = 0.66, StudsPerTileU = 76, StudsPerTileV = 42.75 }, floor)
	Ambience.drift(sky, 240, 76, 0)

	for _, info in { { 33.8, 0.4, 72 }, { 29, 0.32, 72 }, { 21.2, 0.1, 64 }, { 13.5, 0.22, 48 } } do ring(folder, center, info[1], info[2], -0.01, GOLD, info[3]) end
	for i = 0, 3 do ray(folder, center, 45 + i * 90, 17, 1.7, -0.045) end
	for i = 0, 3 do ray(folder, center, i * 90, 27.5, 2.5, -0.03) end
	disc(folder, center, 3.1, -0.02, GOLD)
	disc(folder, center, 2.8, 0, BAND)
	-- Planets on their orbit, and seams between the stones at the edge
	for i, size in { 1.5, 0.7, 1, 0.8, 1.2, 0.7, 1, 0.8 } do
		local planet = center + CFrame.Angles(0, rad(i * 45 - 22.5), 0).LookVector * 21.2
		disc(folder, planet, size, -0.02, GOLD)
		disc(folder, planet, size - 0.14, -0.005, i % 2 == 0 and PALE or BAND)
	end
	for i = 1, 24 do
		solid("Part", { Size = v3(0.1, 0.1, 4.5), CFrame = CFrame.new(center) * CFrame.Angles(0, rad(i * 15 - 7.5), 0) * CFrame.new(0, -0.09, 31.4), Color = STONE, CastShadow = false }, folder)
	end
	local parts = { floor = {}, lines = {}, lamps = {}, gold = LAMPS, soft = 0.72 }
	for _, part in folder:GetChildren() do
		if part.Name == "Floor" then parts[part.Color == GOLD and "lines" or "floor"][part] = part.Color end
	end
	-- A soft light in the middle
	local pool, labels = Effects.picture(CFrame.new(center + up * 0.05) * CFrame.Angles(rad(90), 0, 0), 62, Images.glow, rgb(178, 164, 240), 1)
	labels[1].ImageTransparency = parts.soft
	pool.Name, pool.Parent, parts.pool = "Pool", folder, labels[1]
	-- Small lights around the edge, from behind the enemies on
	for i = 0, 23 do
		local size = i % 6 == 0 and 1.5 or i % 2 == 0 and 0.95 or 0.6
		local light = solid("Part", { Size = v3(size, 0.12, size), CFrame = CFrame.new(center) * CFrame.Angles(0, i / 24 * math.pi * 2, 0) * CFrame.new(0, -0.05, -31.4) * CFrame.Angles(0, rad(45), 0), Color = LAMPS, CastShadow = false }, folder)
		light.Material = Enum.Material.Neon
		table.insert(parts.lamps, light)
	end
	return parts
end

---- The world around it

-- A gate of stars behind the enemies, open to somewhere else.
local function gate(folder, position, height, turn)
	local model = workspace.Map.City:FindFirstChild("StarGate")
	if not model then return end
	local arch = place(folder, model, position, height, turn)
	for _, board in arch:GetDescendants() do -- what the sign above the real one says
		if board:IsA("BillboardGui") then board:Destroy() end
	end
	local middle = CFrame.new(position + up * height * 0.44) * CFrame.Angles(0, rad(turn), 0)
	for i, info in { { 0.62, Images.glow, rgb(255, 170, 225), 1.2, 0.15 }, { 0.5, Images.sigil, rgb(255, 226, 190), 2, 0.1 } } do
		local picture, labels = Effects.picture(middle * CFrame.new(0, 0, -0.1 * i), height * info[1], info[2], info[3], info[4])
		picture.Name, picture.Parent = "Gateway", folder
		for side, label in labels do
			label.ImageTransparency = info[5]
			if i == 2 then Ambience.spin(label, side == 1 and 60 or -60) end
		end
	end
	return arch
end

-- Lamps at the corners of the stage that nobody sees. They draw a cool edge on one side of a figure and a pink one on the
-- other, so that it stands out from what is behind it. That only works from behind: BattleScene switches on the pair that
-- stands across from the camera, the one of "behind" or the one of "front" (see SUNS there). On devices with simple graphics
-- a lamp lights a figure from all sides at once, so strong ones would turn everybody white there.
local function edgeLights(folder, center)
	for sun, corners in {
		behind = { v3(-25, 12, -24), v3(25, 12, -24) }, front = { v3(-25, 12, 24), v3(25, 12, 24) }, side = { v3(-27, 12, -27), v3(-27, 12, 1) },
	} do
		local pair = new("Folder", { Name = sun }, folder)
		for i, corner in corners do
			local lamp = Effects.makePart(CFrame.lookAt(center + corner, center + v3(0, 3, sun == "side" and -14 or corner.Z * 0.6)), Vector3.one)
			new("SpotLight", { Face = Enum.NormalId.Front, Color = i == 1 and rgb(150, 190, 255) or rgb(255, 150, 214), Brightness = UIKit.onPhone() and 0.6 or 0.95, Range = 60, Angle = 80, Enabled = false }, lamp)
			lamp.Parent = pair
		end
	end
end

-- center is the middle of the floor. Enemies stand towards -Z. Returns its folder, and what of it changes with the story.
function Arena.build(center)
	local folder = new("Folder", { Name = "Arena" })
	local function at(x, y, z) return center + v3(x, y, z) end

	place(folder, "IslandBase", at(0, GRASS - 74 * 0.965, 0), 74, 0, 1.3)
	local parts = stage(folder, center)

	-- Behind the enemies the view is open, with the gate in the distance and ruins on both sides
	gate(folder, at(-2, -6, -66), 40, 0)
	place(folder, "RuinedArch", at(-37, GRASS, -33), 25, 42)
	place(folder, "RuinedArch", at(41, GRASS, -28), 24, -52)
	place(folder, "RuinedArch", at(-20, GRASS, -50), 17, 14)
	Ambience.crystals(place(folder, "Crystals", at(-45, GRASS, -14), 11, 40))
	Ambience.crystals(place(folder, "Crystals", at(-13, GRASS, -44), 7, 160))
	Ambience.crystals(place(folder, "Crystals", at(27, GRASS, -42), 11, 250))
	Ambience.crystals(place(folder, "Crystals", at(47, GRASS, -6), 9, 20))
	-- Trees and lamps at the sides, where no camera has them behind a head. Behind the heroes there is only the sky
	place(folder, "BlossomTree", at(-48, GRASS, 26), 25, 30)
	place(folder, "BlossomTree", at(52, GRASS, 12), 22, 200)
	Ambience.crystals(place(folder, "Crystals", at(-50, GRASS, 2), 8, 90))
	for _, spot in { { -41, -7, 78 }, { 41, -10, -76 }, { -38, 19, 116 }, { 38, 21, -118 } } do
		Ambience.lamp(place(folder, "StarLamp", at(spot[1], GRASS, spot[2]), 9, spot[3]))
	end

	-- The world around it
	Ambience.sway(place(folder, "FloatingIsland", at(-62, 12, -78), 17, 60), v3(0, 3, 0), 7)
	Ambience.sway(place(folder, "FloatingIsland", at(58, 20, -92), 21, 200), v3(0, -3, 0), 8)
	Ambience.sway(place(folder, "FloatingIsland", at(-120, -34, -140), 66, 20), v3(0, 4, 0), 9)
	Ambience.sway(place(folder, "FloatingIsland", at(130, -20, -150), 74, 130), v3(0, -5, 0), 11)
	place(folder, "SkyTower", at(66, -82, -215), 184, 15)
	Ambience.sway(place(folder, "FloatingIsland", at(-160, 6, 20), 52, 210), v3(0, -4, 0), 10)
	Ambience.sway(place(folder, "FloatingIsland", at(150, -26, 50), 58, 300), v3(0, 4, 0), 8)
	local clouds = {
		{ -70, -34, -84, 24 }, { 62, -36, -92, 28 }, { 0, -40, -118, 36 }, { -112, -38, -24, 30 }, { 116, -42, -34, 32 },
		{ -82, -40, 66, 28 }, { 90, -42, 76, 32 }, { 10, -46, 100, 32 }, { -170, -50, -170, 52 }, { 190, -50, -200, 58 },
	}
	for i, spot in clouds do
		local cloud = place(folder, "Cloud", at(spot[1], spot[2], spot[3]), spot[4], i * 70, 1.7)
		cloud.CastShadow = false
		Ambience.sway(cloud, v3(i % 2 == 0 and 16 or -16, 0, 0), 34 + i * 2)
	end

	-- What only the day has: light that falls between the ruins (and mist, see Haze)
	local day = new("Folder", { Name = "Daylight" }, folder)
	for _, x in { -46, -16, 18, 50 } do
		Ambience.shaft(at(x - 16, 58, -70), at(x + 6, -8, -52), 19, rgb(255, 226, 214)).Parent = day
	end

	edgeLights(new("Folder", { Name = "EdgeLights" }, folder), center)

	-- The air: petals and motes, and now and then a falling star
	Petals.fill(folder, v3(92, 26, 80), 56, function() return at(0, 11, -4) end)
	Ambience.motes(CFrame.new(at(0, 6, -4)), v3(76, 12, 60), rgb(255, 232, 190), 20).Parent = folder
	task.spawn(function()
		while true do
			task.wait(random:NextNumber(3, 8))
			if not folder:IsDescendantOf(workspace) then return end
			if folder:GetAttribute("Starless") then continue end -- a guardian has darkened the sky
			local from = at(random:NextNumber(-90, 190), random:NextNumber(95, 140), -225)
			Effects.star(from, from + v3(-120, -52, 0), rgb(225, 238, 255), 1.6, 1.1, Enum.EasingStyle.Linear).Parent = folder
		end
	end)
	return folder, parts
end

return Arena
