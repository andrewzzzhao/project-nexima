-- The floor of the plaza: stones in three tones with fine joints, worn a little lighter where everybody walks, soft shades where
-- something stands on it, and the shadows of clouds that drift across. Nobody can touch any of it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local UIKit = require(script.Parent.UIKit)
local Wind = require(script.Parent.Wind)

local Paving = {}

local new = UIKit.new
local v3, up = Vector3.new, Vector3.yAxis
local rgb = Color3.fromRGB

local WIDTH, HIGH = 0.14, 0.05 -- of a joint, in studs
local INNER = { joint = rgb(92, 87, 142), stone = rgb(107, 104, 153), tones = { rgb(97, 93, 144), rgb(117, 112, 164) } }
local OUTER = { joint = rgb(112, 107, 158), stone = rgb(128, 124, 170), tones = { rgb(117, 112, 160), rgb(138, 132, 179) } }
-- Rows of slabs from the fountain to the curb. from, to: studs from the middle, slabs: in the whole row, top: how high the floor
-- is there. The bright rays of the outer floor are joints already
local ROWS = {
	{ from = 17.2, to = 23, slabs = 16, top = 0.04, look = INNER },
	{ from = 23, to = 28.7, slabs = 32, top = 0.04, look = INNER },
	{ from = 28.7, to = 34.1, slabs = 48, top = 0.04, look = INNER },
	{ from = 35.3, to = 41.4, slabs = 32, top = 0, look = OUTER },
	{ from = 41.4, to = 47.5, slabs = 48, top = 0, look = OUTER },
	{ from = 47.5, to = 53.7, slabs = 48, top = 0, look = OUTER },
}
local RAYS, PIECES = 16, 60 -- and into how many straight pieces a whole circle is cut
local WIDEST = math.rad(12) -- a slab that is wider is laid in two pieces, so that its edges follow the circle

local DARK, WORN = rgb(34, 24, 74), rgb(255, 240, 232)
local BORDERS = { Curb = rgb(218, 206, 212), Step = rgb(190, 178, 196), Path = rgb(204, 193, 200) } -- any brighter, and the light makes them white
-- Where many feet have been: { x, z, wide, long, degrees }
local WAYS = { { 0, 31, 15, 44, 0 }, { 21, -27, 15, 46, -40 }, { 33, 9, 13, 56, 74 }, { -33, 9, 13, 56, -74 } }
-- The shadows of clouds: how large, how fast in studs a second, how far aside, and where on their way they begin
local CLOUDS = { { 62, 2.6, -14, 0 }, { 48, 2.6, 20, 0.36 }, { 70, 2.6, 2, 0.7 } }
local ACROSS, SOFT = 160, 34 -- studs that they go before they come again, and how much of that they come and go in

local clouds = {}

local function piece(parent, class, name, size, cframe, color)
	return new(class, {
		Name = name, Size = size, CFrame = cframe, Color = color, Transparency = color and 0 or 1, Material = Enum.Material.SmoothPlastic,
		Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false,
	}, parent)
end

-- A soft spot of colour on the ground. Returns the plate that carries it, and its picture.
function Paving.spot(parent, cframe, wide, deep, color, strength)
	local plate = piece(parent, "Part", "Shade", v3(wide, 0.02, deep), cframe)
	return plate, new("Decal", { Face = Enum.NormalId.Top, Texture = Images.glow, Color3 = color, Transparency = 1 - strength }, plate)
end
local spot = Paving.spot

local layer = 0
-- The dark, soft edge on the ground below something that stands there, so that it doesn't seem to float. wide, deep: in studs,
-- about two and a half times as large as the thing. turn: in radians
function Paving.shade(parent, place, wide, deep, strength, turn)
	layer = layer % 12 + 1 -- never two at the same height
	return spot(parent, CFrame.new(place + up * (0.05 + 0.002 * layer)) * CFrame.Angles(0, turn or 0, 0), wide, deep, DARK, strength)
end

-- One slab in another tone than the floor. from, to: studs from the middle, turn: where its middle is, half: half its angle.
local function stone(parent, row, turn, half, color)
	local round = (1 + math.cos(half)) / 2 -- half of the bow is outside of the straight edge
	local near, far = row.from * round, row.to * round
	local slim, long, middle = row.from * math.sin(half), far - near, -(near + far) / 2
	local wider, high = row.to * math.sin(half) - slim, row.top + 0.02 - HIGH / 2
	piece(parent, "Part", "Stone", v3(2 * slim, HIGH, long), turn * CFrame.new(0, high, middle), color)
	for side = -1, 1, 2 do
		local place = CFrame.fromMatrix(v3(side * (slim + wider / 2), high, middle), up * side, Vector3.xAxis * side, -Vector3.zAxis)
		piece(parent, "WedgePart", "Stone", v3(HIGH, wider, long), turn * place, color)
	end
end

local function lay(parent, simple)
	local random = Random.new(11)
	local function joint(row, size, cframe) piece(parent, "Part", "Joint", size, cframe + up * (row.top + 0.035 - HIGH / 2), row.look.joint) end
	for i, row in ROWS do
		local last = ROWS[i + 1]
		local step = 2 * math.pi / row.slabs
		local pieces = step / 2 > WIDEST and 2 or 1
		local before
		for slab = 0, row.slabs - 1 do
			local tone = random:NextInteger(0, 2)
			if tone == before then tone = (tone + 1) % 3 end -- neighbours differ
			before = tone
			local color = row.look.tones[tone]
			for part = 1, color and not simple and pieces or 0 do
				stone(parent, row, CFrame.Angles(0, (slab + (part - 0.5) / pieces) * step, 0), step / pieces / 2, color)
			end
			if row.look == OUTER and slab * RAYS % row.slabs == 0 then continue end
			joint(row, v3(WIDTH, HIGH, row.to - row.from), CFrame.Angles(0, slab * step, 0) * CFrame.new(0, 0, -(row.from + row.to) / 2))
		end
		if not last or last.from ~= row.to then continue end
		for part = 1, PIECES do
			local turn = CFrame.Angles(0, part / PIECES * 2 * math.pi, 0)
			joint(row, v3(2 * row.to * math.tan(math.pi / PIECES) + 0.01, HIGH, WIDTH), turn * CFrame.new(0, 0, -row.to))
		end
	end
end

-- The borders, and the way to the star gate: on every plate of it lie two rows with a long and a short stone.
local function pathway(ground, parent, simple)
	ground:WaitForChild("Path").Position -= up * 0.03 -- it begins below the plaza, and both are as high: they would flicker
	local function pave(plate)
		plate.Color = BORDERS[plate.Name] or plate.Color
		if plate.Name ~= "PathStripe" then return end
		plate.Color = simple and OUTER.stone or OUTER.joint
		for i = 1, simple and 0 or 4 do
			local row, side, wide = i < 3 and -1 or 1, i % 2 == 0 and 1 or -1, (i == 1 or i == 4) and 0.585 or 0.4
			local size = plate.Size * v3(wide, 0, 0.485) + up * HIGH
			local place = plate.CFrame * CFrame.new(side * (plate.Size.X - size.X) / 2, plate.Size.Y / 2 + 0.02 - HIGH / 2, row * plate.Size.Z / 4)
			piece(parent, "Part", "Stone", size, place, OUTER.tones[(math.round(plate.Position.X) + 2 * i) % 3] or OUTER.stone)
		end
	end
	ground.ChildAdded:Connect(pave)
	for _, plate in ground:GetChildren() do pave(plate) end
end

-- Paves the plaza of the map. simple: for devices that can't draw much.
function Paving.lay(map, parent, simple)
	local ground = map:WaitForChild("Ground")
	local floor = ground:WaitForChild("StarFloor")
	ground:WaitForChild("Plaza").Color, floor.Color = OUTER.stone, INNER.stone
	lay(parent, simple)
	pathway(ground, parent, simple)

	-- The compass rose of the floor lies on top of the stones
	local rose = floor:WaitForChild("Decal")
	rose.Face, rose.Parent = Enum.NormalId.Top, piece(parent, "Part", "Rose", v3(floor.Size.Y, 0.02, floor.Size.Z), CFrame.new(0, 0.085, 0))

	for i, way in WAYS do spot(parent, CFrame.new(way[1], 0.1 + i * 0.002, way[2]) * CFrame.Angles(0, math.rad(way[5]), 0), way[3], way[4], WORN, 0.2) end
	Paving.shade(parent, v3(0, 0.04, 0), 66, 66, 0.8) -- around the fountain
	for i, cloud in simple and {} or CLOUDS do
		local plate, picture = spot(parent, CFrame.new(0, 0.12 + i * 0.002, 0), cloud[1], cloud[1] * 0.8, DARK, 0)
		clouds[i] = { plate = plate, picture = picture, info = cloud, high = plate.Position.Y }
	end
end

-- Every frame while somebody sees the island.
function Paving.update(now)
	local aside = Wind.way:Cross(up)
	for _, cloud in clouds do
		local info = cloud.info
		local along = (now * info[2] / ACROSS + info[4]) % 1 * ACROSS - ACROSS / 2
		cloud.plate.CFrame = CFrame.new(Wind.way * along + aside * info[3] + up * cloud.high)
		cloud.picture.Transparency = 1 - 0.42 * math.clamp((ACROSS / 2 - math.abs(along)) / SOFT, 0, 1)
	end
end

return Paving
