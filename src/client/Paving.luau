-- The floor of the plaza: stones in three tones with fine joints, worn a little lighter where everybody walks, soft shades where
-- something stands on it, warm pools of light in front of doors and lamps, and the shadows of clouds that drift across. Towards the
-- lower edge of the picture it gets darker, so that whoever stands there is brighter than the floor. Nobody can touch any of it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local UIKit = require(script.Parent.UIKit)
local Wind = require(script.Parent.Wind)

local Paving = {}

local new = UIKit.new
local v3, up = Vector3.new, Vector3.yAxis
local rgb = Color3.fromRGB

local WIDTH, HIGH = 0.14, 0.05 -- of a joint, in studs
-- dark: four stones in ten. All stone is dull: a polished floor shows the sun and the lamps as white patches
local INNER = { joint = rgb(140, 116, 116), stone = rgb(102, 99, 148), tones = { rgb(94, 90, 142), rgb(113, 107, 158) }, dark = rgb(72, 68, 118) }
local OUTER = { joint = rgb(150, 122, 114), stone = rgb(108, 104, 150), tones = { rgb(94, 94, 145), rgb(121, 108, 154) }, dark = rgb(74, 70, 120) }
local DULL, RAY = Enum.Material.Concrete, rgb(204, 180, 152)
local PLAIN = Enum.Material.Plaster -- of everything else, above all the clear plates that carry a picture: they shine as well, over the whole floor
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

local DARK, WARM, PALE = rgb(34, 24, 74), rgb(255, 206, 142), rgb(176, 164, 200)
-- Diamonds of pale stone between the rays of the outer floor: { studs from the middle, degrees from the middle of a ray's field, how wide }
local INLAYS = { { 44.4, 0, 1.3 }, { 44.4, 2.2, 0.55 }, { 44.4, -2.2, 0.55 } }
-- The dark part of the floor goes along with the camera: how far in front of it, how wide, how deep, how strong, and how high above
-- the floor the camera may be until that is gone
local EDGE = { ahead = 3, wide = 78, deep = 38, strength = 0.42, high = { 15, 30 } }
local BORDERS = { Curb = rgb(218, 206, 212), Step = rgb(190, 178, 196), Path = rgb(204, 193, 200) } -- any brighter, and the light makes them white
-- Where many feet have been: { x, z, wide, long, degrees }
local WAYS = { { 0, 31, 15, 44, 0 }, { 21, -27, 15, 46, -40 }, { 33, 9, 13, 56, 74 }, { -33, 9, 13, 56, -74 } }
-- The shadows of clouds: how large, how fast in studs a second, how far aside, and where on their way they begin
local CLOUDS = { { 62, 2.6, -14, 0 }, { 48, 2.6, 20, 0.36 }, { 70, 2.6, 2, 0.7 } }
local ACROSS, SOFT = 160, 34 -- studs that they go before they come again, and how much of that they come and go in

local clouds, edge = {}, { clear = 1 - EDGE.strength }

local function piece(parent, class, name, size, cframe, color, material)
	return new(class, {
		Name = name, Size = size, CFrame = cframe, Color = color, Transparency = color and 0 or 1, Material = material or PLAIN,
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

-- Warm light on the ground in front of a door or a lamp: a wide weak spot and a smaller one that lies askew, and no two alike.
-- wide: about how many studs, turn: which way it is longer, in radians
local pools = 0
function Paving.pool(parent, place, wide, turn)
	pools += 1
	local function share(step) return pools * step % 1 end -- it looks like chance, and is the same on every visit
	local size, high = wide * (0.85 + 0.35 * share(0.618)), 0.075 + 0.003 * (pools % 4)
	local seat = CFrame.new(place + up * high) * CFrame.Angles(0, turn + 0.7 * (share(0.382) - 0.5), 0)
	spot(parent, seat, size * 1.25, size * (1.7 + 0.5 * share(0.27)), WARM, 0.42)
	spot(parent, seat * CFrame.new(size * 0.3 * (share(0.755) - 0.5), 0.001, size * 0.16), size * 0.8, size * (0.7 + 0.5 * share(0.45)), WARM, 0.5)
end

-- One slab in another tone than the floor. from, to: studs from the middle, turn: where its middle is, half: half its angle.
local function stone(parent, row, turn, half, color)
	local round = (1 + math.cos(half)) / 2 -- half of the bow is outside of the straight edge
	local near, far = row.from * round, row.to * round
	local slim, long, middle = row.from * math.sin(half), far - near, -(near + far) / 2
	local wider, high = row.to * math.sin(half) - slim, row.top + 0.02 - HIGH / 2
	piece(parent, "Part", "Stone", v3(2 * slim, HIGH, long), turn * CFrame.new(0, high, middle), color, DULL)
	for side = -1, 1, 2 do
		local place = CFrame.fromMatrix(v3(side * (slim + wider / 2), high, middle), up * side, Vector3.xAxis * side, -Vector3.zAxis)
		piece(parent, "WedgePart", "Stone", v3(HIGH, wider, long), turn * place, color, DULL)
	end
end

local function lay(parent, simple)
	local random = Random.new(11)
	for ray = 1, simple and 0 or RAYS do
		for _, inlay in INLAYS do
			local seat = CFrame.Angles(0, (ray + 0.5) / RAYS * 2 * math.pi + math.rad(inlay[2]), 0) * CFrame.new(0, 0.045 - HIGH / 2, -inlay[1])
			piece(parent, "Part", "Inlay", v3(inlay[3], HIGH, inlay[3]), seat * CFrame.Angles(0, math.pi / 4, 0), PALE)
		end
	end
	local function joint(row, size, cframe) piece(parent, "Part", "Joint", size, cframe + up * (row.top + 0.035 - HIGH / 2), row.look.joint) end
	for i, row in ROWS do
		local last = ROWS[i + 1]
		local step = 2 * math.pi / row.slabs
		local pieces = step / 2 > WIDEST and 2 or 1
		local before
		for slab = 0, row.slabs - 1 do
			local tone = random:NextNumber() < 0.6 and 3 or random:NextInteger(0, 2)
			if tone == before then tone = random:NextInteger(0, 2) end -- neighbours differ mostly
			before = tone
			local color = tone == 3 and row.look.dark or row.look.tones[tone]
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
		if BORDERS[plate.Name] or plate.Name == "PathStripe" then plate.Material = DULL end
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
	local plaza = ground:WaitForChild("Plaza")
	plaza.Color, floor.Color, plaza.Material, floor.Material = OUTER.stone, INNER.stone, DULL, DULL
	local function dim(ray) if ray.Name == "Ray" then ray.Color, ray.Material = RAY, DULL end end
	ground.ChildAdded:Connect(dim)
	for _, ray in ground:GetChildren() do dim(ray) end
	lay(parent, simple)
	pathway(ground, parent, simple)
	task.spawn(function() -- the round floor and the sand where the shades wait. It is far away and may come later
		local shore = map:WaitForChild("BrokenShore")
		for _, name in { "StoneFloor", "Sand" } do shore:WaitForChild(name).Material = PLAIN end
	end)

	-- The compass rose of the floor lies on top of the stones
	local rose = floor:WaitForChild("Decal")
	rose.Face, rose.Parent = Enum.NormalId.Top, piece(parent, "Part", "Rose", v3(floor.Size.Y, 0.02, floor.Size.Z), CFrame.new(0, 0.085, 0))

	for i, way in WAYS do spot(parent, CFrame.new(way[1], 0.1 + i * 0.002, way[2]) * CFrame.Angles(0, math.rad(way[5]), 0), way[3], way[4], WARM, 0.15) end
	Paving.shade(parent, v3(0, 0.04, 0), 66, 66, 0.8) -- around the fountain
	edge.plate, edge.picture = spot(parent, CFrame.new(), EDGE.wide, EDGE.deep, DARK, EDGE.strength)
	for i, cloud in simple and {} or CLOUDS do
		local plate, picture = spot(parent, CFrame.new(0, 0.12 + i * 0.002, 0), cloud[1], cloud[1] * 0.8, DARK, 0)
		clouds[i] = { plate = plate, picture = picture, info = cloud, high = plate.Position.Y }
	end
end

-- Every frame while somebody sees the island.
function Paving.update(now)
	local eye = workspace.CurrentCamera.CFrame
	local look = eye.LookVector * v3(1, 0, 1)
	if look.Magnitude > 0.05 then
		look = look.Unit
		local ahead = eye.Position + look * EDGE.ahead
		edge.plate.CFrame = CFrame.lookAlong(v3(ahead.X, 0.13, ahead.Z), look)
		local clear = 1 - EDGE.strength * math.clamp((EDGE.high[2] - eye.Y) / (EDGE.high[2] - EDGE.high[1]), 0, 1)
		if math.abs(clear - edge.clear) > 0.01 then edge.clear, edge.picture.Transparency = clear, clear end
	end
	local aside = Wind.way:Cross(up)
	for _, cloud in clouds do
		local info = cloud.info
		local along = (now * info[2] / ACROSS + info[4]) % 1 * ACROSS - ACROSS / 2
		cloud.plate.CFrame = CFrame.new(Wind.way * along + aside * info[3] + up * cloud.high)
		cloud.picture.Transparency = 1 - 0.42 * math.clamp((ACROSS / 2 - math.abs(along)) / SOFT, 0, 1)
	end
end

return Paving
