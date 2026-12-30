-- The view of the player's hero while they walk around the island. The camera goes along with the hero that one sees and gives
-- way a bit when they run off, stop and land. And it stays free: Roblox's camera only stops at things that are both solid and
-- visible, and here the walls are parts that can't be seen. So buildings bring the camera closer, and trees, lamps and the like
-- are gone while they stand in the way, and so are houses right beside the camera.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Effects = require(script.Parent.Effects)
local Walker = require(script.Parent.Walker)

local Sight = {}

local SOLID = { House = true, Castle = true, Gate = true, Arch = true, Ruin = true }
local SOFT = { BlossomTree = true, StarLamp = true, Planter = true, Crystals = true, Mast = true }
local MARGIN = 1.4 -- how far the camera stays from a wall. Roofs and ledges stick out a little.
local CLOSEST, FARTHEST = 5, 36 -- how far players can zoom
local TIGHT = 3.5 -- walls don't bring the camera closer than this
local GO, COME = 0.1, 0.2 -- seconds in which something fades that is in the way, and in which it comes back
local NEAR, FAINT = 8, 0.85 -- studs: things in front of the camera that are nearer than this fade too, and how far they do
local HOUSE = 5 -- studs: a house fades that is nearer than this to a point as far in front of the camera
-- How players see their hero first: how far away the camera is, how far beside their back, so that one sees a cheek, and how far it
-- looks down, both in degrees. From then on it is up to them
local FIRST = { zoom = 10.4, beside = 26, down = 5 }
local ASIDE = 0.11 -- how far the hero stands beside the middle of the picture, as a share of how far away the camera is
local LENS, WIDER = 70, 4 -- degrees that the camera sees, and how many more while they run
local RUN = 22 -- studs a second
-- A warm light like that of the fountain, always beyond the hero and to the left of them: so it draws a bright edge on hair, shoulders
-- and coat, and never falls on a face that one sees. It comes in nearly level, or it would bleach the floor. { to the right, up, away from the camera } in studs
local RIM = { place = Vector3.new(-5.5, 5.2, 5), middle = 3.5, color = Color3.fromRGB(255, 215, 170) }
local LOST = 9 -- studs: a hero who is further away than this has been put somewhere else

local camera = workspace.CurrentCamera
local walls, pieces, houses = {}, {}, {} -- walls: part -> true, pieces: part -> how faded it is, houses: those of the pieces -> true

-- How far it is from a point to a wall in some direction, or nil if the way is free. margin makes the wall thicker.
local function distance(wall, from, way, margin)
	local o, d = wall.CFrame:PointToObjectSpace(from), wall.CFrame:VectorToObjectSpace(way)
	local half = wall.Size / 2 + Vector3.one * margin
	local round = wall:IsA("Part") and wall.Shape == Enum.PartType.Cylinder
	local enter, leave = -math.huge, math.huge
	for _, axis in round and { "X" } or { "X", "Y", "Z" } do
		if math.abs(d[axis]) < 1e-4 then
			if math.abs(o[axis]) > half[axis] then return nil end
		else
			local a, b = (-half[axis] - o[axis]) / d[axis], (half[axis] - o[axis]) / d[axis]
			enter, leave = math.max(enter, math.min(a, b)), math.min(leave, math.max(a, b))
		end
	end
	if round then
		local a, b, c = d.Y * d.Y + d.Z * d.Z, o.Y * d.Y + o.Z * d.Z, o.Y * o.Y + o.Z * o.Z - half.Y * half.Y
		local root = b * b - a * c
		if root < 0 or a < 1e-6 then return nil end
		enter, leave = math.max(enter, (-b - math.sqrt(root)) / a), math.min(leave, (-b + math.sqrt(root)) / a)
	end
	if enter > leave or leave < 0 then return nil end
	if enter < 0 then return margin > 0 and distance(wall, from, way, 0) or nil end -- they stand right at it
	return enter
end

-- Whether something round about as big as a piece hides the hero, or the camera is in it.
local function hides(piece, eye, hero)
	local half = piece.Size / 2
	local a, b = piece.CFrame:PointToObjectSpace(eye) / half, piece.CFrame:PointToObjectSpace(hero) / half
	if a.Magnitude < 1.25 then return true end
	local way = b - a
	return (a + way * math.clamp(-a:Dot(way) / way:Dot(way), 0, 1)).Magnitude < 1
end

-- Whether a piece is close to the camera and in the picture. reach: how far away the hero is; what is behind them stays.
local function covers(piece, eye, look, reach)
	local half, from = piece.Size / 2, piece.CFrame:PointToObjectSpace(eye)
	local way = from:Max(-half):Min(half) - from
	local along = piece.CFrame:VectorToWorldSpace(way):Dot(look)
	return way.Magnitude < NEAR and along > way.Magnitude * 0.1 and along < reach
end

-- Whether a house fills the picture: its wall is close to where the camera looks, right in front of it. reach: as above. faded: it is
-- faded already, and comes back a bit later, so that it doesn't blink.
local function crowds(house, eye, look, reach, faded)
	local half, from = house.Size / 2, house.CFrame:PointToObjectSpace(eye + look * math.min(HOUSE, reach / 2))
	local way = from:Max(-half):Min(half) - from
	if way.Magnitude > HOUSE + (faded and 1.5 or 0) then return false end
	return (house.CFrame:PointToWorldSpace(from + way) - eye):Dot(look) < reach
end

local function fade(piece, amount)
	if (amount > 0.5) ~= (pieces[piece] > 0.5) then -- its shadow and the light of a lamp too
		piece.CastShadow = amount <= 0.5
		for _, thing in piece:GetDescendants() do
			if thing:IsA("BillboardGui") then thing.Enabled = amount <= 0.5 end
		end
	end
	pieces[piece] = amount
	piece.LocalTransparencyModifier = amount
end

-- Roblox's camera looks at the body that nobody sees (see Walker). Returns how far it has to go from there. It follows the hero
-- with a delay, opens up a bit while they run, and sinks with their weight when they come down.
local seat -- where it has followed them to
local wide, sunk, sinking = 0, 0, 0
local function follow(dt)
	local walker = Walker.mine
	if not walker then return Vector3.zero end
	local at = walker.spot.Position
	if not seat or (at - seat).Magnitude > LOST then seat = at end
	local close, closeUp = 1 - math.exp(-dt * 9), 1 - math.exp(-dt * 7)
	seat += (at - seat) * Vector3.new(close, closeUp, close)
	if walker.landed then
		sinking += walker.landed * 7
		walker.landed = nil
	end
	sinking -= (sunk * 170 + sinking * 21) * dt
	sunk += sinking * dt
	wide += (math.min(1, walker.velocity.Magnitude / RUN) - wide) * (1 - math.exp(-dt * 3))
	camera.FieldOfView = LENS + WIDER * wide
	return seat - walker.part:GetPivot().Position - Vector3.yAxis * sunk
end

local rim = Instance.new("SpotLight")
rim.Face, rim.Angle, rim.Range, rim.Brightness, rim.Color, rim.Shadows, rim.Enabled = Enum.NormalId.Front, 32, 11, 2.8, RIM.color, false, false
local function shine()
	local walker = Walker.mine
	rim.Enabled = walker ~= nil and Walker.shown
	if not rim.Enabled then return end
	local middle, look = walker.spot.Position + Vector3.yAxis * RIM.middle, camera.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.05 then return end
	rim.Parent.CFrame = CFrame.lookAt(middle + camera.CFrame.RightVector * RIM.place.X + Vector3.yAxis * (RIM.place.Y - RIM.middle) + look.Unit * RIM.place.Z, middle)
end

-- The camera waits beside the hero's back, also after a menu, until the player has walked for the first time.
local begun, held = false, 0
local function begin(dt)
	local walker, player = Walker.mine, Players.LocalPlayer
	if begun or not walker then return end
	begun = walker.velocity.Magnitude > 1
	held += dt
	local free = begun or held > 0.5 -- between limits that are the same Roblox's camera goes to this very distance
	player.CameraMaxZoomDistance = free and FARTHEST or FIRST.zoom
	player.CameraMinZoomDistance = free and CLOSEST or FIRST.zoom
	if begun or held > dt then return end
	local turn = walker.spot.Rotation * CFrame.Angles(0, math.rad(FIRST.beside), 0) * CFrame.Angles(-math.rad(FIRST.down), 0, 0)
	camera.CFrame = turn + camera.Focus.Position - turn.LookVector * (camera.CFrame.Position - camera.Focus.Position).Magnitude
end

local short = 0 -- how much closer the camera is than the player has zoomed
local function update(dt)
	if camera.CameraType ~= Enum.CameraType.Custom then -- a menu, a scene or a battle has the camera
		for piece, amount in pieces do if amount > 0 then fade(piece, 0) end end
		short, seat, held, rim.Enabled = 0, nil, 0, false
		return
	end
	begin(dt)
	local shift = follow(math.min(dt, 0.05))
	shift += camera.CFrame.RightVector * ASIDE * (camera.CFrame.Position - camera.Focus.Position).Magnitude
	camera.Focus += shift
	local hero, eye = camera.Focus.Position, camera.CFrame.Position + shift
	local way = eye - hero
	local far = way.Magnitude
	if far < 1 then return end

	local free = far
	for wall in walls do free = math.min(free, distance(wall, hero, way.Unit, MARGIN) or far) end
	local goal = far - math.min(far, math.max(TIGHT, free))
	short += (goal - short) * (1 - math.exp(-dt * (goal > short and 16 or 5)))
	if short > 0.01 then eye -= way.Unit * short end
	camera.CFrame = camera.CFrame.Rotation + eye
	shine()

	local look, reach = camera.CFrame.LookVector, far - short + 1
	for piece, amount in pieces do
		local there
		if houses[piece] then there = crowds(piece, eye, look, reach, amount > 0) else there = hides(piece, eye, hero) or covers(piece, eye, look, reach) end
		local towards = not there and 0 or houses[piece] and 1 or FAINT -- only the lines of a house would be left of it
		if amount ~= towards then fade(piece, amount + math.clamp(towards - amount, -dt / COME, dt / GO)) end
	end
end

function Sight.start(map)
	local player = Players.LocalPlayer
	player.CameraMinZoomDistance, player.CameraMaxZoomDistance = CLOSEST, FARTHEST

	-- Pieces of the island can come and go while the player walks around
	local function watch(folder)
		local function add(part)
			if not part:IsA("BasePart") then return end
			if folder.Name == "Walls" and SOLID[part.Name] then walls[part] = true elseif SOFT[part.Name] and folder.Name ~= "Walls" then pieces[part] = 0 end
		end
		folder.ChildAdded:Connect(add)
		folder.ChildRemoved:Connect(function(part) walls[part], pieces[part] = nil, nil end)
		for _, part in folder:GetChildren() do add(part) end
	end
	for _, name in { "Walls", "Garden", "BrokenShore" } do watch(map:WaitForChild(name)) end
	watch(workspace:WaitForChild("Garlands"))
	for _, thing in map:WaitForChild("City"):GetChildren() do
		if thing.Name == "TownHouse" then pieces[thing], houses[thing] = 0, true end
	end
	walls[map:WaitForChild("Fountain"):WaitForChild("Base")] = true

	local lamp = Effects.makePart(CFrame.new(), Vector3.one * 0.2)
	lamp.Name, lamp.Parent, rim.Parent = "Rim", workspace, lamp
	RunService:BindToRenderStep("Sight", Enum.RenderPriority.Camera.Value + 1, update)
end

return Sight
