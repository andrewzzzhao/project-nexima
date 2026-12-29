-- Paper cranes that wishes have brought to life. One flock sits somewhere on the plaza and takes off when the player comes
-- near, flies around the star above the fountain and comes down somewhere else. Another one always circles high above.
local Audio = require(script.Parent.Audio)
local Effects = require(script.Parent.Effects)
local UIKit = require(script.Parent.UIKit)
local Walker = require(script.Parent.Walker)

local Cranes = {}

local v3, up = Vector3.new, Vector3.yAxis
local rad, sin, cos, exp = math.rad, math.sin, math.cos, math.exp
local random = Random.new()

local PAPER = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 214, 232), Color3.fromRGB(212, 226, 255), Color3.fromRGB(255, 240, 206) }
-- Folded out of flat triangles. Each is { size, place }. A wedge gets thinner to the front, which is where they look
local NECK = CFrame.new(0, 0.2, -0.34) * CFrame.Angles(rad(48), 0, 0)
local PIECES = {
	{ v3(0.05, 0.2, 0.74), NECK },
	{ v3(0.06, 0.13, 0.3), NECK * CFrame.new(0, -0.02, -0.4) * CFrame.Angles(rad(-82), 0, 0) },
	{ v3(0.05, 0.2, 0.8), CFrame.new(0, 0.12, 0.42) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(rad(30), 0, 0) },
}
local WING = v3(0.03, 0.95, 0.62) -- thick, long, wide
local FOLDED = 58 -- degrees that the wings point up while they sit

local SCARED = 8 -- studs
local PERCHES = { v3(-6, 0, 31), v3(-33, 0, -8), v3(8, 0, -30), v3(31, 0, -4), v3(36, 0, -37), v3(27, 0, 27) } -- on the plaza, where there is nothing else
local ORBIT, HIGH = 15, 19 -- studs: how they go around the star
local SPEED = 21 -- studs a second
local SKY = { radius = 42, height = 41, speed = 0.2 } -- of the flock above, in radians a second

local parts, places = {}, {} -- of all cranes, for one move of everything

local function newCrane(folder, size)
	local crane = { size = size, first = #parts, phase = random:NextNumber(0, 6), wings = FOLDED, at = CFrame.new(0, -400, 0) }
	local color = PAPER[random:NextInteger(1, #PAPER)]
	local function piece(shape, shade)
		local part = UIKit.new("WedgePart", {
			Name = "Crane", Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false,
			Size = shape * size, Color = color:Lerp(Color3.fromRGB(150, 130, 190), shade), Material = Enum.Material.SmoothPlastic,
		}, folder)
		table.insert(parts, part)
		table.insert(places, crane.at)
		return part
	end
	for i, info in PIECES do piece(info[1], i == 2 and 0.3 or 0.12) end
	for _ = 1, 2 do piece(WING, 0) end
	crane.dust = Effects.emitter("sparkle", color, 0.16)
	crane.dust.Rate, crane.dust.Speed = 7, NumberRange.new(0.2, 0.8)
	crane.dust.Parent = parts[#parts - 2]
	return crane
end

-- Puts all pieces of a crane where it is.
local function fold(crane)
	local at, size, first = crane.at, crane.size, crane.first
	for i, info in PIECES do places[first + i] = at * (info[2].Rotation + info[2].Position * size) end
	local angle = rad(crane.wings)
	for i, side in { 1, -1 } do
		local out = v3(side * cos(angle), sin(angle), 0)
		places[first + #PIECES + i] = at * CFrame.fromMatrix((out * WING.Y / 2 + up * 0.04) * size, out:Cross(Vector3.zAxis), out, Vector3.zAxis)
	end
end

-- Wings that beat: fast while they climb, and with rests in between once they are up there.
local function beat(crane, now, climbing)
	local quick = climbing and 8 or 4.6
	local rest = climbing and 1 or math.clamp(sin(now * 1.1 + crane.phase) * 3 + 1.6, 0.12, 1)
	crane.wings = 12 + 46 * rest * sin((now * quick + crane.phase) * 2 * math.pi)
end

-- Points on the way from one place to another, around the star. aside keeps them from flying through one another.
local function route(from, to, aside)
	local begin = math.atan2(from.X, from.Z)
	local turn = random:NextNumber() < 0.5 and 1 or -1
	local final = math.atan2(to.X, to.Z)
	local round = (final - begin) * turn % (2 * math.pi)
	if round < math.pi then round += 2 * math.pi end
	local points = { from, from + from.Unit * v3(1, 0, 1) * 3 + up * 6 + aside }
	local steps = math.ceil(round / 0.7)
	for i = 1, steps - 1 do
		local angle, bow = begin + turn * round * i / steps, sin(i / steps * math.pi)
		points[#points + 1] = v3(sin(angle), 0, cos(angle)) * (ORBIT + 9 * (1 - bow)) + up * (8 + (HIGH - 8) * bow) + aside
	end
	points[#points + 1] = to + up * 2.2 + to.Unit * v3(1, 0, 1) * -5
	points[#points + 1] = to
	return points
end

-- Where a way through points leads after a share of it, as a curve that touches every one of them.
local function along(points, share)
	local place = share * (#points - 1)
	local i = math.min(math.floor(place), #points - 2) + 1
	local t = place - (i - 1)
	local b, c = points[i], points[i + 1]
	local a, d = points[i - 1] or b, points[i + 2] or c
	return ((b * 2) + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * (t * t) + (b * 3 - a - c * 3 + d) * (t * t * t)) * 0.5
end

local flock, sky = {}, {}
local perch = PERCHES[1]
local scared = false

local function seat(crane)
	local spot = perch + v3(crane.off.X, 0, crane.off.Z)
	return spot + up * ((Walker.groundAt(spot) or 0) + 0.24 * crane.size)
end

-- All of them fly somewhere else, far away from whoever frightened them.
local function takeOff(from, now)
	Audio.at("hub.cranes", perch)
	local free = {}
	for _, spot in PERCHES do
		if spot ~= perch and (spot - from).Magnitude > 26 then table.insert(free, spot) end
	end
	perch = free[random:NextInteger(1, #free)]
	for _, crane in flock do
		local points = route(crane.at.Position, seat(crane), v3(random:NextNumber(-2, 2), random:NextNumber(-1.5, 2), random:NextNumber(-2, 2)))
		local way = 0
		for i = 2, #points do way += (points[i] - points[i - 1]).Magnitude end
		crane.flight = { points = points, began = now + random:NextNumber(0, 0.3), seconds = way / SPEED, last = crane.at.Position, way = crane.at.LookVector }
	end
end

local function fly(crane, now, dt)
	local flight = crane.flight
	local share = (now - flight.began) / flight.seconds
	if share < 0 then return end
	crane.dust.Enabled = true
	if share >= 1 then
		crane.flight, crane.dust.Enabled = nil, false
		crane.at, crane.nod = CFrame.lookAlong(flight.points[#flight.points], v3(flight.way.X, 0, flight.way.Z)), now + 1
		return
	end
	local place = along(flight.points, share)
	local way = (place - flight.last) / dt
	flight.last = place
	if way.Magnitude > 1 then
		local before = flight.way
		flight.way = before:Lerp(way.Unit, 1 - exp(-dt * 7)).Unit
		flight.bank = (flight.bank or 0) + (math.clamp(before:Cross(way.Unit).Y * 2.4, -0.9, 0.9) - (flight.bank or 0)) * (1 - exp(-dt * 6))
	end
	crane.at = CFrame.lookAlong(place, flight.way) * CFrame.Angles(share > 0.94 and 0.5 or 0, 0, flight.bank or 0)
	beat(crane, now, share < 0.22 or share > 0.92)
end

-- They sit there with folded wings and pick at the ground now and then.
local function sit(crane, now, dt)
	crane.wings += (FOLDED - crane.wings) * (1 - exp(-dt * 9))
	if now > crane.nod + 0.7 then crane.nod = now + random:NextNumber(0.5, 4) end
	local share = math.clamp((now - crane.nod) / 0.7, 0, 1)
	local place, look = crane.at.Position, crane.at.LookVector
	return CFrame.lookAlong(place, v3(look.X, 0, look.Z)) * CFrame.Angles(-0.55 * sin(share * math.pi) ^ 2, 0, 0)
end

-- Every frame while somebody sees the island.
function Cranes.update(now, dt)
	local mine = Walker.mine
	local from = mine and mine.spot.Position
	local near = from and not flock[1].flight and (from - perch).Magnitude < SCARED + 4
	if near then
		for _, crane in flock do
			if (crane.at.Position - from).Magnitude < SCARED then scared = true end
		end
	end
	if scared then
		scared = false
		takeOff(from, now)
	end
	for _, crane in flock do
		if crane.flight then fly(crane, now, dt) else crane.at = sit(crane, now, dt) end
		fold(crane)
	end
	for i, crane in sky do
		local row = math.ceil((i - 1) / 2)
		local angle = now * SKY.speed - row * 0.075
		local out = SKY.radius + (i % 2 == 0 and 1 or -1) * row * 3.1 + 4 * sin(now * 0.31)
		local place = v3(sin(angle) * out, SKY.height + 3 * sin(now * 0.4 + row * 0.4), cos(angle) * out * 0.86)
		crane.at = CFrame.lookAlong(place, v3(cos(angle), 0.1 * cos(now * 0.4), -sin(angle) * 0.86)) * CFrame.Angles(0, 0, 0.16)
		beat(crane, now, false)
		fold(crane)
	end
	workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

function Cranes.start()
	local folder = UIKit.new("Folder", { Name = "Cranes" }, workspace)
	for i = 1, 5 do
		local crane = newCrane(folder, random:NextNumber(0.85, 1.1))
		local angle = i * 2.4
		crane.off = v3(sin(angle), 0, cos(angle)) * (1 + i * 0.55)
		crane.nod = i
		crane.at = CFrame.new(seat(crane)) * CFrame.Angles(0, random:NextNumber(0, 6), 0)
		flock[i] = crane
	end
	for i = 1, 7 do
		sky[i] = newCrane(folder, 1.9)
		sky[i].dust.Enabled = false
	end
end

return Cranes
