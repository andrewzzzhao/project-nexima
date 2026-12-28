-- The dome of stained glass that Nocturne closes over her foes: ten walls with golden tracery that come up out of the ground
-- like the petals of a flower, and break in on whoever is inside.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Effects = require(script.Parent.Effects)
local Pieces = ReplicatedStorage.Shared.Models.Nocturne

local GlassDome = {}

local rad, clamp = math.rad, math.clamp
local WALLS, RADIUS = 10, 11.6 -- the radius is that of the foot, in studs
local OPEN, BROKEN = -84, 38 -- how far a wall leans outwards when it starts, and inwards when it breaks, in degrees
local LAYERS = { { "Vault", 0 }, { "VaultGlass", 0.62 } } -- what a wall is made of, and how see-through that is
local CROWN, CROWN_SIZE = 13.75, 0.235 -- where the ring on top is, and its size next to that of a RoseWindow
local SPLINTER = Color3.fromRGB(255, 170, 226)

-- Closes over a place within some seconds, and is gone after life seconds. Returns a function that lets it break in on its
-- middle within some seconds.
function GlassDome.open(center, seconds, life)
	local holder = Effects.makePart(CFrame.new(center), Vector3.one, life)
	local began, breaking, breakTime = os.clock(), nil, nil
	local parts = {}
	local function add(name, clear, wall)
		local part = Pieces[name]:Clone()
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		table.insert(parts, { part = part, clear = clear, size = part.Size, middle = -part.Hinge.Position, wall = wall })
		part.Hinge:Destroy()
		part.Parent = holder
	end
	for wall = 1, WALLS do
		for _, layer in LAYERS do add(layer[1], layer[2], wall) end
	end
	add("RoseRing", 0)

	local function step()
		local passed = os.clock() - began
		local broken = breaking and clamp((os.clock() - breaking) / breakTime, 0, 1) or 0
		local gone, fall = clamp(broken * 3 - 2, 0, 1), broken * broken
		local middle = CFrame.new(center) * CFrame.Angles(0, passed * 0.06, 0)
		for _, info in parts do
			local part = info.part
			local angle = info.wall and info.wall * 2 * math.pi / WALLS or 0
			-- The walls on the team's side close last
			local wait = info.wall and 0.3 * (0.5 + 0.5 * math.cos(angle)) or 0.8
			local time = clamp((passed / seconds - wait) / (info.wall and 0.7 or 0.2), 0, 1)
			local share = TweenService:GetValue(time, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			part.Transparency = 1 - (1 - info.clear) * math.min(time * 6, 1) * (1 - gone)
			if info.wall then
				local size = 0.25 + 0.75 * share
				part.Size = info.size * size
				part.CFrame = middle * CFrame.Angles(0, angle, 0) * CFrame.new(0, -3 * fall, -RADIUS * size * (1 - 0.45 * fall)) * CFrame.Angles(rad(OPEN * (1 - share) + BROKEN * fall), 0, 0) * CFrame.new(info.middle * size)
			else
				part.Size = info.size * CROWN_SIZE
				part.CFrame = middle * CFrame.new(0, CROWN * (1 - 0.7 * fall), 0) * CFrame.Angles(math.pi / 2, 0, 0)
			end
		end
	end
	step()
	local moving
	moving = RunService.PreRender:Connect(function()
		if holder:IsDescendantOf(workspace) then step() else moving:Disconnect() end
	end)
	return function(within)
		breaking, breakTime = os.clock(), within
		for wall = 1, WALLS do
			local out = CFrame.Angles(0, wall * 2 * math.pi / WALLS, 0).LookVector
			Effects.burst(center + out * RADIUS * 0.8 + Vector3.yAxis * (wall % 2 == 0 and 9 or 5), "shard", SPLINTER, 4, 1.1)
		end
	end
end

return GlassDome
