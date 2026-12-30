-- Blossom petals that tumble down through the air, and others that lie on the ground until the wind takes them along. They keep out
-- of the picture: one that comes close to the camera is gone before it could cover anything.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Effects = require(script.Parent.Effects)
local Wind = require(script.Parent.Wind)

local Petals = {}

local COLOR = Color3.fromRGB(255, 185, 220)
local WIND = Vector3.new(-0.9, 0, 0.5) -- studs a second
local NEAR, CLEAR = 9, 15 -- studs from the camera where they are gone, and where they are as they should be
local SIZE = 0.44
local CALM = 0.62 -- how hard it has to blow until those in the air go along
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

---- On the ground

local AREA, PLAZA = 36, 56 -- studs: how large the place is in which they lie around the player, and how far the plaza reaches
local EDGE = 6 -- studs: so near to the border of that place they fade out
local GROUPS, EVERY, BLOWS = 4, 9, 4 -- they lie together in small drifts, which the wind takes along one after the other: seconds between two times, and for how long
local FAST, WIDE = 8.5, 3.4 -- studs a second, and studs from the middle of a drift
local BRUSHED = 3.2 -- studs: how close somebody has to run by to take them along
local FLAT = Vector3.new(1, 0, 1)

-- Strews petals on the island around the player. runner() is where their hero is and how fast they move. Returns a function(now, dt) for
-- every frame.
function Petals.strew(parent, count, runner)
	local list, parts, places, drifts = {}, {}, {}, {}
	for i = 1, GROUPS do drifts[i] = { at = Vector3.new((i / GROUPS - 0.6) * AREA, 0, (i * 0.618 % 1 - 0.5) * AREA), spin = i, blow = 0 } end
	for i = 1, count do
		local petal = newPetal(parent)
		petal.drift, petal.far, petal.angle = drifts[i % GROUPS + 1], WIDE * math.sqrt(random:NextNumber(0.02, 1)), random:NextNumber(0, 6.3)
		petal.velocity, petal.off, petal.roll, petal.late = Vector3.zero, Vector3.zero, 0, random:NextNumber(0, 2.6)
		list[i], parts[i] = petal, petal.part
	end
	local aside = Wind.way:Cross(Vector3.yAxis)
	return function(now, dt)
		local center, speed = runner()
		if not center then return end
		-- The first drift flies with the gust that hair and banners feel, the others in between
		local look = workspace.CurrentCamera.CFrame.LookVector * FLAT
		local middle = center * FLAT + look * 5
		local _, since = Wind.puff(middle, now)
		for i, drift in drifts do
			local share = (since + (i - 1) * EVERY / GROUPS) % EVERY / BLOWS
			drift.blow = share < 1 and math.sin(share * math.pi) or 0
			drift.at += (Wind.way + aside * 0.7 * math.sin(now * 1.3 + i * 2)) * FAST * drift.blow * dt
			-- What has left the place on one side comes back on the other one
			local off = drift.at - middle
			drift.at -= Vector3.new(math.round(off.X / AREA), 0, math.round(off.Z / AREA)) * AREA
			off = drift.at - middle
			drift.clear = math.clamp((AREA / 2 - math.max(math.abs(off.X), math.abs(off.Z))) / EDGE, 0, 1)
			drift.spin += 2.4 * drift.blow * dt
		end
		for i, petal in list do
			local drift = petal.drift
			local blow = drift.blow
			local angle, far = petal.angle + drift.spin * petal.turn, petal.far * (1 - 0.3 * blow)
			-- In the air they go round one another, and some come behind
			local at = drift.at + Vector3.new(math.cos(angle) * far, 0, math.sin(angle) * far) - Wind.way * petal.late * blow + petal.off
			local off = (at - center) * FLAT
			local push = off.Magnitude < BRUSHED and speed.Magnitude > 8 and (off.Unit * 60 + speed * 3) * (1 - off.Magnitude / BRUSHED) or Vector3.zero
			petal.velocity += (push - petal.velocity * 3) * dt
			petal.off = (petal.off + petal.velocity * dt) * math.exp(-0.9 * blow * dt)
			local fast = petal.velocity.Magnitude + FAST * blow
			local high = math.clamp(fast / FAST, 0, 1) * (0.35 + 1.1 * (petal.phase / 6) + 0.35 * math.sin(now * 3.1 + petal.phase))
			petal.roll += fast * 1.1 * dt
			local flying = math.min(1, high * 3)
			local ground = (at * FLAT).Magnitude < PLAZA and 0.16 or -1.1
			places[i] = CFrame.new(at.X, ground + high, at.Z) * CFrame.Angles(0, petal.phase + petal.roll * 0.3, 0) * CFrame.Angles(math.pi / 2 + math.sin(petal.roll) * 1.2 * flying, petal.roll * flying, 0)
			local clear = 1 - 0.95 * drift.clear
			if math.abs(clear - petal.clear) > 0.04 or clear ~= petal.clear and drift.clear % 1 == 0 then
				petal.clear = clear
				for _, side in petal.sides do side.Transparency = clear end
			end
		end
		workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

---- In the air

-- Fills a space with petals. middle() is where it is, or nil while nobody can see them. They leave it at one side and come back
-- at the other, so it can move along with somebody. It ends with the parent. gusty: whether the wind of the island drives them.
function Petals.fill(parent, size, count, middle, gusty)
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
		local wind
		if gusty then
			wind = Wind.way * (0.8 + 7 * math.max(0, Wind.at(center, now) - CALM))
		else -- the puffs that hair and coats feel take petals along too
			local _, since, lasts, strength = Wind.puff(center, now)
			wind = WIND * (1 + 6 * strength * Wind.push(since / lasts))
		end
		for _, petal in list do
			local time = now * petal.turn + petal.phase
			local sway = Vector3.new(math.sin(time), math.sin(time * 2.1) * 0.3, math.cos(time * 0.8))
			petal.spot += (wind - Vector3.yAxis * petal.speed) * dt / size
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
