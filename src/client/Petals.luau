-- Blossom petals that tumble down through the air. They keep out of the picture: one that comes close to the camera is gone
-- before it could cover anything.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Effects = require(script.Parent.Effects)

local Petals = {}

local COLOR = Color3.fromRGB(255, 185, 220)
local WIND = Vector3.new(-0.9, 0, 0.5) -- studs a second
local NEAR, CLEAR = 9, 15 -- studs from the camera where they are gone, and where they are as they should be
local SIZE = 0.44
local random = Random.new()

local function newPetal(parent)
	local part = Effects.makePart(CFrame.new(), Vector3.new(SIZE, SIZE, 0.02) * random:NextNumber(0.75, 1.2))
	local sides = {}
	for i, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local side = Instance.new("Decal")
		side.Face, side.Texture, side.Color3, side.Transparency = face, Images.Petal, COLOR, 1
		side.Parent = part
		sides[i] = side
	end
	part.Parent = parent
	return {
		part = part, sides = sides, clear = 1,
		spot = Vector3.new(random:NextNumber(), random:NextNumber(), random:NextNumber()), -- in the space, as shares of its size
		speed = random:NextNumber(1.8, 3), phase = random:NextNumber(0, 6), turn = random:NextNumber(0.5, 1.3), axis = random:NextUnitVector(),
	}
end

-- Fills a space with petals. middle() is where it is, or nil while nobody can see them. They leave it at one side and come back
-- at the other, so it can move along with somebody. It ends with the parent.
function Petals.fill(parent, size, count, middle)
	local list = {}
	for i = 1, count do list[i] = newPetal(parent) end
	local shown, begun, connection = true, false, nil
	connection = RunService.PreRender:Connect(function(dt)
		if not parent:IsDescendantOf(workspace) then
			if begun then connection:Disconnect() end
			return
		end
		begun = true
		local center = middle()
		if not center then
			if shown then
				for _, petal in list do petal.part:PivotTo(CFrame.new(0, -500, 0)) end
			end
			shown = false
			return
		end
		shown = true
		local eye, now, corner = workspace.CurrentCamera.CFrame.Position, os.clock(), center - size / 2
		for _, petal in list do
			local time = now * petal.turn + petal.phase
			local sway = Vector3.new(math.sin(time), math.sin(time * 2.1) * 0.3, math.cos(time * 0.8))
			petal.spot += (WIND - Vector3.yAxis * petal.speed) * dt / size
			local seen = petal.spot - corner / size -- where it is in the space, when that has moved
			seen = Vector3.new(seen.X % 1, seen.Y % 1, seen.Z % 1)
			local position = corner + seen * size + sway
			petal.part.CFrame = CFrame.new(position) * CFrame.fromAxisAngle(petal.axis, time * 1.7) * CFrame.Angles(time, 0, 0)
			-- They come and go softly at the top and at the bottom
			local edge = math.min(1, seen.Y * 8, (1 - seen.Y) * 8)
			local far = math.clamp(((position - eye).Magnitude - NEAR) / (CLEAR - NEAR), 0, 1)
			local clear = 1 - 0.92 * edge * far
			if math.abs(clear - petal.clear) > 0.02 then
				petal.clear = clear
				for _, side in petal.sides do side.Transparency = clear end
			end
		end
	end)
end

return Petals
