-- Paper cranes that wishes have brought to life. Flocks of them sit on the plaza, pick at the ground, hop about and look at
-- whoever comes near. If somebody comes too close, the whole flock takes off, flies around the star above the fountain and comes
-- down somewhere else. One more flock always circles high above.
local Audio = require(script.Parent.Audio)
local Effects = require(script.Parent.Effects)
local Lanternfolk = require(script.Parent.Lanternfolk)
local UIKit = require(script.Parent.UIKit)
local Walker = require(script.Parent.Walker)

local Cranes = {}

local v3, up, FLAT = Vector3.new, Vector3.yAxis, Vector3.new(1, 0, 1)
local rgb = Color3.fromRGB
local rad, sin, cos, exp, clamp = math.rad, math.sin, math.cos, math.exp, math.clamp
local random = Random.new()

local PAPER, SHADE = { rgb(255, 255, 255), rgb(255, 247, 240), rgb(245, 246, 255) }, rgb(158, 140, 204)
local GOLD = Effects.neon(rgb(255, 200, 118)) -- light runs along the front edge of their wings
-- Folded out of flat triangles. Each is { size, place, how much shade is on it }. A wedge gets thinner to the front, which is
-- where they look. The first two turn with the head
local NECK = CFrame.new(0, 0.2, -0.34) * CFrame.Angles(rad(48), 0, 0)
local PIECES = {
	{ v3(0.05, 0.2, 0.74), NECK, 0.14 },
	{ v3(0.06, 0.13, 0.3), NECK * CFrame.new(0, -0.02, -0.4) * CFrame.Angles(rad(-82), 0, 0), 0.45 },
	{ v3(0.05, 0.2, 0.8), CFrame.new(0, 0.12, 0.42) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(rad(30), 0, 0), 0.14 },
}
local WING = v3(0.03, 0.95, 0.62) -- thick, long, wide
local SLOPE = v3(0, WING.Y, WING.Z) -- its front edge
local ALONG = CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, SLOPE.Unit, Vector3.xAxis:Cross(SLOPE.Unit))
local FOLDED = 58 -- degrees that the wings point up while they sit
local SEAT = 0.24 -- how high the middle of one is above the ground

local SCARED, WATCHES = 8, 17 -- studs from which on they fly up, and from which on they keep an eye on somebody
local ROOM = 2.3 -- studs that they leave to the small folk who come through
local PERCHES = { v3(-6, 0, 31), v3(-33, 0, -8), v3(8, 0, -30), v3(31, 0, -4), v3(36, 0, -37), v3(27, 0, 27) } -- on the plaza, where there is nothing else
local ORBIT, HIGH = 15, 19 -- studs: how they go around the star
local SPEED = 21 -- studs a second
local SKY = { radius = 42, height = 41, speed = 0.2 } -- of the flock above, in radians a second

local flocks, sky = {}, nil

-- A flock: its cranes, and all of their parts for one move of everything. perch: where it sits.
local function newFlock(folder, count, perch, small, large)
	local flock = { cranes = {}, parts = {}, places = {}, perch = perch }
	for i = 1, count do
		local size, color = random:NextNumber(small, large), PAPER[i % #PAPER + 1]
		local crane = { size = size, first = #flock.parts, phase = random:NextNumber(0, 6), wings = FOLDED, turn = 0, at = CFrame.new(0, -400, 0), off = v3(sin(i * 2.4), 0, cos(i * 2.4)) * 1.55 * math.sqrt(i) }
		local function piece(class, shape, shade, light)
			local part = UIKit.new(class, {
				Name = "Crane", Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false,
				Size = shape * size, Color = light or color:Lerp(SHADE, shade), Material = light and Enum.Material.Neon or Enum.Material.SmoothPlastic,
			}, folder)
			table.insert(flock.parts, part)
			table.insert(flock.places, crane.at)
			return part
		end
		for _, info in PIECES do piece("WedgePart", info[1], info[3]) end
		crane.dust = Effects.emitter("sparkle", GOLD, 0.16)
		crane.dust.Rate, crane.dust.Speed = 7, NumberRange.new(0.2, 0.8)
		crane.dust.Parent = flock.parts[#flock.parts]
		for side = 1, 2 do piece("WedgePart", WING, side == 1 and 0 or 0.08) end
		if perch then
			for _ = 1, 2 do piece("Part", v3(0.05, SLOPE.Magnitude, 0.05), 0, GOLD) end
		end
		flock.cranes[i] = crane
	end
	return flock
end

-- Puts all pieces of a crane where it is.
local function fold(flock, crane)
	local at, size, first, places = crane.at, crane.size, crane.first, flock.places
	local head = at * CFrame.Angles(0, crane.turn, 0)
	for i, info in PIECES do places[first + i] = (i < 3 and head or at) * (info[2].Rotation + info[2].Position * size) end
	local angle = rad(crane.wings)
	for i, side in { 1, -1 } do
		local out = v3(side * cos(angle), sin(angle), 0)
		local wing = at * CFrame.fromMatrix((out * WING.Y / 2 + up * 0.04) * size, out:Cross(Vector3.zAxis), out, Vector3.zAxis)
		places[first + #PIECES + i] = wing
		if flock.perch then places[first + #PIECES + 2 + i] = wing * ALONG end
	end
end

---- In the air

-- Wings that beat: fast while they climb, and with rests in between once they are up there.
local function beat(crane, now, climbing)
	local quick = climbing and 6.4 or 3.8
	local rest = climbing and 1 or clamp(sin(now * 1.1 + crane.phase) * 3 + 1.6, 0.12, 1)
	crane.wings = 12 + 46 * rest * sin((now * quick + crane.phase) * 2 * math.pi)
end

-- Points on the way from one place to another, around the star. away: which way they flee, aside: keeps them from flying through
-- one another.
local function route(from, to, away, aside)
	local begin = math.atan2(from.X, from.Z)
	local turn = random:NextNumber() < 0.5 and 1 or -1
	local final = math.atan2(to.X, to.Z)
	local round = (final - begin) * turn % (2 * math.pi)
	if round < math.pi then round += 2 * math.pi end
	local points = { from, from + away * 3 + up * 6 + aside }
	local steps = math.ceil(round / 0.7)
	for i = 1, steps - 1 do
		local angle, bow = begin + turn * round * i / steps, sin(i / steps * math.pi)
		points[#points + 1] = v3(sin(angle), 0, cos(angle)) * (ORBIT + 9 * (1 - bow)) + up * (8 + (HIGH - 8) * bow) + aside
	end
	points[#points + 1] = to + up * 2.2 + to.Unit * FLAT * -5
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

local function seat(crane, spot)
	return spot * FLAT + up * ((Walker.groundAt(spot) or 0) + SEAT * crane.size)
end

-- All of them fly somewhere else, far away from whoever frightened them. The closest ones notice it first.
local function takeOff(flock, from, now)
	Audio.at("hub.cranes", flock.perch)
	local free = {}
	for _, spot in PERCHES do
		local taken = (spot - from).Magnitude < 26
		for _, other in flocks do taken = taken or other.perch == spot end
		if not taken then table.insert(free, spot) end
	end
	flock.perch = free[random:NextInteger(1, #free)]
	for _, crane in flock.cranes do
		local start = crane.at.Position
		local off, way = (start - from) * FLAT, 0
		local points = route(start, seat(crane, flock.perch + crane.off), off.Magnitude > 0.1 and off.Unit or crane.look, v3(random:NextNumber(-2, 2), random:NextNumber(-1.5, 2), random:NextNumber(-2, 2)))
		for i = 2, #points do way += (points[i] - points[i - 1]).Magnitude end
		crane.flight = { points = points, began = now + off.Magnitude * 0.03 + random:NextNumber(0, 0.08), seconds = way / SPEED, last = start, way = crane.at.LookVector, bank = 0 }
	end
end

local function land(crane, now)
	local flight = crane.flight
	crane.flight, crane.dust.Enabled = nil, false
	crane.spot, crane.look = flight.points[#flight.points], (flight.way * FLAT).Unit
	crane.does, crane.since, crane.till = "rest", now, now + random:NextNumber(0.5, 1.6)
end

local function fly(crane, now, dt)
	local flight = crane.flight
	local share = (now - flight.began) / flight.seconds
	if share < 0 then return end
	crane.dust.Enabled = true
	if share >= 1 then
		land(crane, now)
		return
	end
	local place = along(flight.points, share)
	local way = (place - flight.last) / dt
	flight.last = place
	if way.Magnitude > 1 then
		local before = flight.way
		flight.way = before:Lerp(way.Unit, 1 - exp(-dt * 7)).Unit
		flight.bank += (clamp(before:Cross(way.Unit).Y * 2.4, -0.9, 0.9) - flight.bank) * (1 - exp(-dt * 6))
	end
	crane.turn *= exp(-dt * 9)
	crane.at = CFrame.lookAlong(place, flight.way) * CFrame.Angles(share > 0.94 and 0.5 or 0, 0, flight.bank)
	beat(crane, now, share < 0.22 or share > 0.92)
end

---- On the ground

local function hop(crane, now, way)
	local far = math.min(way.Magnitude, 1.5)
	crane.does, crane.since, crane.till = "hop", now, now + 0.36
	crane.start, crane.goal = crane.spot, seat(crane, crane.spot + (far > 0.05 and way.Unit or crane.look) * far)
end

-- What a crane does next. Between two things it always rests. watched: whether somebody is near.
local function choose(flock, crane, now, watched)
	crane.since = now
	if crane.does ~= "rest" then
		crane.does, crane.till = "rest", now + random:NextNumber(0.3, watched and 1.2 or 2.2)
		return
	end
	local dice = random:NextNumber()
	if dice < 0.36 then
		local turn = random:NextNumber(0, 2 * math.pi)
		local way = (flock.perch + crane.off + v3(sin(turn), 0, cos(turn)) * random:NextNumber(0.4, 1.1) - crane.spot) * FLAT
		if way.Magnitude > 0.4 then
			hop(crane, now, way)
			return
		end
	end
	if dice < 0.8 and not watched then
		crane.does, crane.till = "peck", now + 0.95
	elseif dice > 0.9 then
		crane.does, crane.till = "stretch", now + 1.2
	else
		crane.does, crane.till, crane.aim = "look", now + random:NextNumber(0.9, 1.6), random:NextNumber(-1, 1)
	end
end

local function sit(flock, crane, now, dt, from)
	local to = from and (from - crane.spot) * FLAT
	local watched = to and to.Magnitude < WATCHES
	local passer = crane.does ~= "hop" and Lanternfolk.near(crane.spot, ROOM)
	if passer then
		hop(crane, now, (crane.spot - passer) * FLAT)
	elseif now > crane.till then
		choose(flock, crane, now, watched)
	end
	local s = clamp((now - crane.since) / (crane.till - crane.since), 0, 1)
	local wings, nod, lift, turn = FOLDED, 0, 0, crane.does == "look" and crane.aim or 0
	if watched then
		local side = CFrame.lookAlong(crane.spot, crane.look):VectorToObjectSpace(to)
		turn = clamp(math.atan2(-side.X, -side.Z), -1.25, 1.25)
	end
	if crane.does == "peck" then
		nod = 0.62 * sin(s * 2 * math.pi) ^ 2 -- twice
	elseif crane.does == "hop" then
		crane.spot = crane.start:Lerp(crane.goal, s * s * (3 - 2 * s))
		crane.look = crane.look:Lerp(((crane.goal - crane.start) * FLAT).Unit, 1 - exp(-dt * 11))
		lift, wings, nod = 1.9 * s * (1 - s) * crane.size, FOLDED - 46 * sin(s * math.pi), -0.28 * sin(s * 2 * math.pi)
	elseif crane.does == "stretch" then
		wings, nod = FOLDED - 54 * sin(s * math.pi) - 14 * sin(s * 4 * math.pi) * sin(s * math.pi), -0.16 * sin(s * math.pi)
	end
	crane.wings += (wings - crane.wings) * (1 - exp(-dt * 24))
	crane.turn += (turn - crane.turn) * (1 - exp(-dt * 7))
	crane.at = CFrame.lookAlong(crane.spot + up * lift, crane.look) * CFrame.Angles(-nod, 0, 0)
end

---- Every frame while somebody sees the island

local function move(flock)
	workspace:BulkMoveTo(flock.parts, flock.places, Enum.BulkMoveMode.FireCFrameChanged)
end

local function live(flock, now, dt, from, camera)
	local away, near = false, false
	for _, crane in flock.cranes do
		away = away or crane.flight ~= nil
		near = near or from ~= nil and ((crane.at.Position - from) * FLAT).Magnitude < SCARED
	end
	if near and not away then
		takeOff(flock, from, now)
		away = true
	end
	-- Those who sit there and can't be seen do nothing
	local way = flock.perch - camera.Position
	if not away and way.Magnitude > 16 and (way.Magnitude > 130 or way.Unit:Dot(camera.LookVector) < 0.35) then return end
	for _, crane in flock.cranes do
		if crane.flight then fly(crane, now, dt) else sit(flock, crane, now, dt, from) end
		fold(flock, crane)
	end
	move(flock)
end

function Cranes.update(now, dt)
	local mine, camera = Walker.mine, workspace.CurrentCamera.CFrame
	for _, flock in flocks do live(flock, now, dt, mine and mine.spot.Position, camera) end
	for i, crane in sky.cranes do
		local row = math.ceil((i - 1) / 2)
		local angle = now * SKY.speed - row * 0.075
		local out = SKY.radius + (i % 2 == 0 and 1 or -1) * row * 3.1 + 4 * sin(now * 0.31)
		local place = v3(sin(angle) * out, SKY.height + 3 * sin(now * 0.4 + row * 0.4), cos(angle) * out * 0.86)
		crane.at = CFrame.lookAlong(place, v3(cos(angle), 0.1 * cos(now * 0.4), -sin(angle) * 0.86)) * CFrame.Angles(0, 0, 0.16)
		beat(crane, now, false)
		fold(sky, crane)
	end
	move(sky)
end

-- simple: for devices that can't draw much.
function Cranes.start(simple)
	local folder, now = UIKit.new("Folder", { Name = "Cranes" }, workspace), os.clock()
	for i = 1, simple and 1 or 2 do
		local flock = newFlock(folder, simple and 5 or 6, PERCHES[i], 1.25, 1.55)
		for _, crane in flock.cranes do
			local turn = random:NextNumber(0, 2 * math.pi)
			crane.spot, crane.look = seat(crane, flock.perch + crane.off), v3(sin(turn), 0, cos(turn))
			crane.does, crane.since, crane.till = "rest", now, now + random:NextNumber(0.2, 2)
			sit(flock, crane, now, 0, nil)
			fold(flock, crane)
		end
		move(flock)
		flocks[i] = flock
	end
	sky = newFlock(folder, simple and 5 or 7, nil, 1.9, 1.9)
end

return Cranes
