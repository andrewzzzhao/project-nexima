-- The lawn around the plaza: blue-green in several tones that run into each other, with tufts of grass and small flowers, and
-- tulips at the doors of the houses and on both sides of the path to the star gate. Whatever stands on it has a soft shade below.
local Paving = require(script.Parent.Paving)
local UIKit = require(script.Parent.UIKit)

local Lawn = {}

local v3, up = Vector3.new, Vector3.yAxis
local rgb = Color3.fromRGB
local rad, sin, cos = math.rad, math.sin, math.cos

local HIGH = -1.2 -- studs
local GRASS = rgb(92, 148, 116)
local TONES = { { rgb(150, 206, 138), 0.5 }, { rgb(50, 104, 104), 0.45 } } -- lighter and darker spots, and how strong they are
local BLADES = { rgb(112, 172, 128), rgb(86, 146, 116), rgb(134, 188, 136) }
local STEM = rgb(78, 138, 104)
local TULIPS = { rgb(244, 128, 172), rgb(250, 226, 214), rgb(186, 150, 236), rgb(250, 196, 112) }
local SMALL = { rgb(255, 244, 236), rgb(255, 214, 226), rgb(255, 232, 160) } -- flowers in the grass
-- How much shade things have on the lawn, as shares of their size: { wide, deep, how dark }
local SHADES = { TownHouse = { 2.5, 2.5, 0.85 }, Castle = { 2.3, 2.3, 0.85 }, StarGate = { 1.7, 3, 0.7 }, BlossomTree = { 0.62, 0.7, 0.75 }, RuinedArch = { 1.6, 2.6, 0.7 }, Crystals = { 2, 2, 0.6 } }
local EDGE = 59.7 -- studs from the middle to where the grass begins behind the curb
local SEEN = 78 -- and to where it is behind the houses
local PATH, ALONG = v3(48.5, HIGH, -57.8), v3(0.643, 0, -0.766) -- the middle of the path, and where it leads
-- Tulips on both sides of the path: { studs along it, side }
local BEDS = { { -7, 1 }, { -9, -1 }, { 1, -1 }, { 10.5, 1 }, { 10, -1 }, { 18, 1 }, { 17.5, -1 } }

local random = Random.new(5)

local function piece(parent, class, size, cframe, color)
	return UIKit.new(class, {
		Name = "Grass", Size = size, CFrame = cframe, Color = color, Material = Enum.Material.Plaster,
		Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false,
	}, parent)
end

-- A few blades of grass: the inner ones stand, the outer ones are shorter and lean away from them.
local function tuft(parent, place, size)
	local first = random:NextNumber(0, 6)
	for i = 1, 6 do
		local outer = i > 2
		local high = random:NextNumber(0.8, 1.05) * size * (outer and 0.72 or 1)
		local lean = CFrame.new(place) * CFrame.Angles(0, first + i * 1.57, 0) * CFrame.Angles(rad(outer and random:NextNumber(30, 48) or random:NextNumber(5, 14)), 0, 0)
		piece(parent, "WedgePart", v3(0.07, high, 0.34 * size), lean * CFrame.new(0, high / 2 - 0.05, 0.1), BLADES[i % #BLADES + 1])
	end
end

local function flower(parent, place, color)
	local high, wide = random:NextNumber(0.3, 0.55), random:NextNumber(0.26, 0.36)
	piece(parent, "Part", v3(0.06, high, 0.06), CFrame.new(place + up * high / 2), STEM)
	piece(parent, "Part", v3(wide, wide, wide), CFrame.new(place + up * high), color).Shape = Enum.PartType.Ball
end

local function tulip(parent, place, color)
	local high = random:NextNumber(0.85, 1.25)
	local at = CFrame.new(place) * CFrame.Angles(0, random:NextNumber(0, 6), 0) * CFrame.Angles(rad(random:NextNumber(-9, 9)), 0, rad(random:NextNumber(-9, 9)))
	piece(parent, "Part", v3(0.09, high, 0.09), at * CFrame.new(0, high / 2, 0), STEM)
	piece(parent, "WedgePart", v3(0.06, high * 0.72, 0.24), at * CFrame.Angles(rad(14), 0, 0) * CFrame.new(0, high * 0.34, 0.12), STEM)
	piece(parent, "Part", v3(0.4, 0.4, 0.4), at * CFrame.new(0, high, 0), color).Shape = Enum.PartType.Ball
	for i = 1, 3 do -- the tips of its petals
		piece(parent, "WedgePart", v3(0.3, 0.36, 0.17), at * CFrame.Angles(0, i * 2 * math.pi / 3, 0) * CFrame.new(0, high + 0.2, 0.11), color)
	end
end

local function bed(parent, place, count)
	local color = random:NextInteger(1, #TULIPS)
	for i = 1, count do
		local angle, far = i * 2.4, 0.42 * math.sqrt(i)
		tulip(parent, place + v3(sin(angle), 0, cos(angle)) * far, TULIPS[(color + i % 2) % #TULIPS + 1])
	end
	tuft(parent, place + v3(0.7, 0, -0.5), 0.8)
end

local function shade(parent, thing)
	local info = SHADES[thing.Name]
	if not info then return end
	local _, turn = thing.CFrame:ToOrientation()
	Paving.shade(parent, v3(thing.Position.X, HIGH, thing.Position.Z), thing.Size.X * info[1], thing.Size.Z * info[2], info[3], turn)
end

-- simple: for devices that can't draw much.
function Lawn.lay(map, parent, simple)
	local ground = map:WaitForChild("Ground")
	local meadow = ground:WaitForChild("Meadow")
	meadow.Color, meadow.Material = GRASS, Enum.Material.Plaster -- smooth, it shows the sun as a white patch
	for i, thing in ground:GetChildren() do
		if thing.Name == "Patch" then thing.Transparency = 1 end -- their edges are too hard
		local picture = thing.Name == "Flower" and thing:FindFirstChildWhichIsA("Decal")
		if not picture or v3(thing.Position.X, 0, thing.Position.Z).Magnitude > SEEN then continue end
		-- A painted flower lies on the grass like a sticker. Real ones grow in its place, where one sees them from close by
		picture.Transparency = 1
		for k = 1, simple and i % 2 or random:NextInteger(2, 3) do
			flower(parent, v3(thing.Position.X, HIGH, thing.Position.Z) + v3(cos(k * 2.4 + i), 0, sin(k * 2.4 + i)) * random:NextNumber(0.3, 1), picture.Color3)
		end
	end
	for i = 1, simple and 8 or 22 do
		local tone, angle, far, wide = TONES[i % 2 + 1], i * 2.4, random:NextNumber(66, 82), random:NextNumber(16, 32)
		local place = CFrame.new(cos(angle) * far, HIGH + 0.02 + 0.002 * i, sin(angle) * far) * CFrame.Angles(0, -angle, 0)
		Paving.spot(parent, place, wide * 0.7, wide, tone[1], tone[2])
	end
	for _, name in { "City", "Garden" } do
		for _, thing in map:WaitForChild(name):GetChildren() do
			shade(parent, thing)
			if thing.Name ~= "TownHouse" then continue end
			local out = v3(thing.Position.X, 0, thing.Position.Z).Unit
			local side = random:NextInteger(0, 1) * 2 - 1
			bed(parent, v3(0, HIGH, 0) + out * 67.8 + out:Cross(up) * 3.4 * side, simple and 2 or 3)
		end
	end
	local across = ALONG:Cross(up)
	for _, info in BEDS do bed(parent, PATH + ALONG * info[1] + across * info[2] * 7.7, simple and 2 or 4) end
	-- Tufts grow in groups, most of them along the curb, and none on the path itself
	local groups = simple and 14 or 46
	for i = 1, groups do
		local angle = (i + random:NextNumber(-0.4, 0.4)) / groups * 2 * math.pi
		local far = EDGE + random:NextNumber(0, 1) ^ 1.6 * 24
		local place = v3(cos(angle) * far, HIGH, sin(angle) * far)
		if math.abs((place - PATH):Dot(across)) < 7.6 and (place - PATH):Dot(ALONG) > -30 then continue end
		for k = 1, simple and 1 or random:NextInteger(1, 3) do
			tuft(parent, place + v3(cos(k * 2.4), 0, sin(k * 2.4)) * 0.75 * (k - 1), random:NextNumber(1.1, 1.7) / math.sqrt(k))
		end
		local color = SMALL[i % #SMALL + 1]
		for k = 1, not simple and i % 3 > 0 and random:NextInteger(2, 4) or 0 do
			flower(parent, place + v3(cos(k * 2.4 + i), 0, sin(k * 2.4 + i)) * random:NextNumber(0.7, 1.9), color)
		end
	end
end

return Lawn
