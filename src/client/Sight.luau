-- Keeps the view of the player's hero free while they walk around the island. Roblox's camera only stops at things that are both
-- solid and visible, and here the walls are parts that can't be seen. So buildings bring the camera closer, and trees, lamps
-- and the like fade when they stand in the way.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Sight = {}

local SOLID = { House = true, Castle = true, Gate = true, Arch = true, Ruin = true }
local SOFT = { BlossomTree = true, StarLamp = true, Planter = true, Crystals = true }
local MARGIN = 1.4 -- how far the camera stays from a wall. Roofs and ledges stick out a little.
local CLOSEST, FARTHEST = 5, 36 -- how far players can zoom
local TIGHT = 3.5 -- walls don't bring the camera closer than this
local FADED = 0.85

local camera = workspace.CurrentCamera
local walls, pieces = {}, {} -- walls: part -> true, pieces: part -> how faded it is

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

local function fade(piece, amount)
	pieces[piece] = amount
	piece.LocalTransparencyModifier = amount * FADED
end

local short = 0 -- how much closer the camera is than the player has zoomed
local function update(dt)
	if camera.CameraType ~= Enum.CameraType.Custom then -- a menu, a scene or a battle has the camera
		for piece, amount in pieces do if amount > 0 then fade(piece, 0) end end
		short = 0
		return
	end
	local hero, eye = camera.Focus.Position, camera.CFrame.Position
	local way = eye - hero
	local far = way.Magnitude
	if far < 1 then return end

	local free = far
	for wall in walls do free = math.min(free, distance(wall, hero, way.Unit, MARGIN) or far) end
	local goal = far - math.min(far, math.max(TIGHT, free))
	short += (goal - short) * (1 - math.exp(-dt * (goal > short and 16 or 5)))
	if short > 0.01 then
		eye -= way.Unit * short
		camera.CFrame = camera.CFrame.Rotation + eye
	end

	for piece, amount in pieces do
		local towards = hides(piece, eye, hero) and 1 or 0
		if amount ~= towards then fade(piece, amount + math.clamp(towards - amount, -dt * 5, dt * 5)) end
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
	walls[map:WaitForChild("Fountain"):WaitForChild("Base")] = true

	RunService:BindToRenderStep("Sight", Enum.RenderPriority.Camera.Value + 1, update)
end

return Sight
