-- The pigeons of the plaza. They sit where people run, walk about and pick at the ground, and all of them fly up when somebody
-- comes through. They come down again somewhere else, and look for company when nobody has been near for a while.
local Audio = require(script.Parent.Audio)
local Effects = require(script.Parent.Effects)
local Lanternfolk = require(script.Parent.Lanternfolk)
local UIKit = require(script.Parent.UIKit)
local Walker = require(script.Parent.Walker)

local Pigeons = {}

local v3, up, FLAT = Vector3.new, Vector3.yAxis, Vector3.new(1, 0, 1)
local rgb = Color3.fromRGB
local rad, sin, cos, exp, clamp = math.rad, math.sin, math.cos, math.exp, math.clamp
local random = Random.new()

local SPOTS = { v3(6, 0, 27), v3(20, 0, -21), v3(-21, 0, -22), v3(41, 0, 11), v3(-40, 0, 10), v3(-15, 0, 41) } -- on the plaza, away from the cranes'
local SCARED, LONELY = 7, 42 -- studs from the player: nearer they fly up, and farther away they come closer after so many seconds:
local PATIENCE = 7
local LENS = 15 -- studs from a camera without a player
local ROOM = 2 -- studs that they leave to the small folk who come through
local SPEED = 15 -- studs a second in the air
local CENTER = 19 -- studs from the middle that they fly around the fountain at least
local FLOOR = 0.05 -- how high the ground is
local CLEAR = 9 -- studs from the camera: whoever flies past nearer is shown at this distance, or it would fill the picture

local COATS = { { rgb(182, 178, 214), rgb(126, 120, 176) }, { rgb(222, 216, 236), rgb(160, 150, 200) }, { rgb(150, 152, 204), rgb(98, 98, 160) } } -- light and dark
local BILL, EYE = rgb(244, 172, 128), rgb(48, 36, 88)
-- { class, size, where, which color of the coat or a color of its own }. They look to the front, which is -Z
local PIECES = {
	{ "Ball", v3(0.62, 0.62, 0.62), CFrame.new(0, 0.44, 0.04), 1 },
	{ "Ball", v3(0.5, 0.5, 0.5), CFrame.new(0, 0.5, -0.17), 1 },
	{ "Wedge", v3(0.34, 0.14, 0.6), CFrame.new(0, 0.42, 0.5) * CFrame.Angles(rad(8), math.pi, 0), 2 },
	{ "Block", v3(0.2, 0.16, 0.07), CFrame.new(0, 0.1, 0), BILL },
}
local HEAD = { -- turns and nods by itself
	{ "Ball", v3(0.36, 0.36, 0.36), CFrame.new(0, 0, 0), 2 },
	{ "Wedge", v3(0.1, 0.09, 0.2), CFrame.new(0, -0.03, -0.24), BILL },
	{ "Block", v3(0.35, 0.065, 0.065), CFrame.new(0, 0.05, -0.08), EYE },
}
local NECK = v3(0, 0.88, -0.3)
local WING, SHOULDER = v3(0.05, 0.86, 0.5), v3(0.24, 0.6, 0) -- thick, long, wide

local flock = {}
local parts, places = {}, {}
local perch, alone = SPOTS[1], 0

local function piece(parent, class, size, color)
	return UIKit.new(class == "Wedge" and "WedgePart" or "Part", {
		Name = "Pigeon", Size = size, Color = color, Material = Enum.Material.SmoothPlastic,
		Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = class == "Ball" and size.X > 0.6,
	}, parent)
end

local function newBird(parent, index)
	local coat = COATS[index % #COATS + 1]
	local bird = { body = {}, head = {}, wings = {}, off = v3(sin(index * 2.4), 0, cos(index * 2.4)) * (0.9 + 0.95 * math.sqrt(index)), phase = random:NextNumber(0, 6), open = 0, nod = 0, till = 0, size = random:NextNumber(0.95, 1.15) }
	for key, list in { body = PIECES, head = HEAD } do
		for i, info in list do
			local part = piece(parent, info[1], info[2] * bird.size, typeof(info[4]) == "Color3" and info[4] or coat[info[4]])
			if info[1] == "Ball" then part.Shape = Enum.PartType.Ball end
			bird[key][i] = part
		end
	end
	for side = -1, 1, 2 do bird.wings[side] = piece(parent, "Wedge", WING * bird.size, coat[2]) end
	bird.spot = perch + bird.off + up * FLOOR
	bird.look = v3(sin(index * 1.7), 0, cos(index * 1.7))
	bird.at = CFrame.lookAlong(bird.spot, bird.look)
	return bird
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

-- All of them fly to another place. from: whom they flee from.
local function takeOff(from, now, goal)
	Audio.at("hub.cranes", perch, 0.82, 0.9)
	Effects.burst(perch + up * 0.4, "puff", rgb(226, 220, 244), 5, 0.13)
	perch, alone = goal, 0
	for _, bird in flock do
		local start, finish = bird.at.Position, perch + bird.off + up * FLOOR
		local away = (start - from) * FLAT
		away = away.Magnitude > 0.1 and away.Unit or bird.look
		local middle = start:Lerp(finish, 0.5) * FLAT
		if middle.Magnitude < CENTER then middle = (middle.Magnitude > 1 and middle.Unit or away) * CENTER end
		local loose = v3(random:NextNumber(-2.2, 2.2), random:NextNumber(-1, 1.6), random:NextNumber(-2.2, 2.2))
		local points = { start, start + away * 3.4 + up * random:NextNumber(3.6, 5) + loose * 0.4, middle + up * 9.5 + loose, finish + (middle - finish) * FLAT * 0.16 + up * 2.6 + loose * 0.3, finish }
		local far = 0
		for i = 2, #points do far += (points[i] - points[i - 1]).Magnitude end
		bird.flight = { points = points, began = now + (start - from).Magnitude * 0.035, seconds = far / SPEED, last = start, way = away }
	end
end

-- Away from whoever is there, but where they can be seen.
local function choose(from, least)
	local best, score
	for _, spot in SPOTS do
		if spot == perch then continue end
		local far = (spot - from).Magnitude
		local points = far < least and -100 or -far + random:NextNumber(0, 16)
		if not best or points > score then best, score = spot, points end
	end
	return best
end

local function fly(bird, now, dt)
	local flight = bird.flight
	local share = (now - flight.began) / flight.seconds
	if share < 0 then return end
	if share >= 1 then
		bird.flight, bird.look, bird.till, bird.flap, bird.quick = nil, (flight.way * FLAT).Unit, now + random:NextNumber(0.6, 2.5), 0, 1
		bird.spot = flight.points[#flight.points]
		bird.at = CFrame.lookAlong(bird.spot, bird.look)
		return
	end
	local place = along(flight.points, share)
	local way = (place - flight.last) / dt
	flight.last = place
	if way.Magnitude > 1 then
		local before = flight.way
		flight.way = before:Lerp(way.Unit, 1 - exp(-dt * 8)).Unit
		flight.bank = (flight.bank or 0) + (clamp(before:Cross(way.Unit).Y * 2.2, -0.8, 0.8) - (flight.bank or 0)) * (1 - exp(-dt * 6))
	end
	local landing = clamp((share - 0.82) / 0.14, 0, 1)
	bird.at = CFrame.lookAlong(place, flight.way) * CFrame.Angles(0.75 * landing, 0, flight.bank or 0)
	-- Quick beats on the way up and before they come down, and a glide in between
	local hard = share < 0.3 and 1 or share > 0.8 and 1 or 0.35 + 0.65 * clamp(sin(now * 2.4 + bird.phase) * 3, 0, 1)
	bird.flap = 14 + 52 * hard * sin((now * (share < 0.3 and 8.5 or 6.5) + bird.phase) * 2 * math.pi)
	bird.open += (1 - bird.open) * (1 - exp(-dt * 26))
end

-- On the ground: they walk a few steps with a nodding head, pick at something, or look around.
local function stroll(bird, now, dt)
	bird.open *= exp(-dt * 11)
	local passer = Lanternfolk.near(bird.spot, ROOM)
	if passer then
		local way = (bird.spot - passer) * FLAT
		if bird.does ~= "walk" then bird.does, bird.since = "walk", now end
		bird.goal, bird.till, bird.quick = way.Magnitude > 0.05 and way.Unit or bird.look, now + 0.4, 4
	elseif now > bird.till then
		bird.does = ({ "walk", "pick", "look", "pick" })[random:NextInteger(1, 4)]
		bird.since, bird.till, bird.quick = now, now + random:NextNumber(0.9, 2.2), 1
		if bird.does == "walk" then
			local home = (perch + bird.off - bird.spot) * FLAT
			bird.goal = (home * 0.5 + random:NextUnitVector() * FLAT * 1.2) * FLAT
			bird.goal = bird.goal.Magnitude > 0.05 and bird.goal.Unit or bird.look
		end
		bird.turn = random:NextNumber(-50, 50)
	end
	local time, nod, turn = now - (bird.since or now), 0, 0
	local forward = 0
	if bird.does == "walk" then
		bird.look = bird.look:Lerp(bird.goal, 1 - exp(-dt * 6 * bird.quick)).Unit
		bird.spot += bird.look * 0.75 * bird.quick * dt
		forward = 0.09 * math.abs((time * 3.4) % 2 - 1) -- the head stays behind and catches up
	elseif bird.does == "pick" then
		nod = clamp(sin(time * 7.5) * 1.6, 0, 1)
	else
		turn = (bird.turn or 0) * clamp(time * 6, 0, 1) * clamp((bird.till - now) * 6, 0, 1)
	end
	bird.nod += (nod - bird.nod) * (1 - exp(-dt * 20))
	bird.at = CFrame.lookAlong(bird.spot, bird.look) * CFrame.Angles(rad(-34) * bird.nod, 0, 0)
	bird.headAt = CFrame.new(0, -0.24 * bird.nod, -forward - 0.12 * bird.nod) * CFrame.Angles(rad(-30) * bird.nod, rad(turn), 0)
end

local function show(bird)
	local at, size, open = bird.at, bird.size, bird.open
	local function put(part, place)
		table.insert(parts, part)
		table.insert(places, at * (place.Rotation + place.Position * size))
	end
	for i, info in PIECES do put(bird.body[i], info[3]) end
	local head = CFrame.new(NECK) * (bird.headAt or CFrame.identity)
	if open > 0.01 then head = head:Lerp(CFrame.new(0, 0.62, -0.52), open) end -- the neck is stretched in the air
	for i, info in HEAD do put(bird.head[i], head * info[3]) end
	for side, wing in bird.wings do
		-- Folded they lie along the body, and open they beat
		local angle = rad(bird.flap or 0)
		local spread = v3(side * cos(angle), sin(angle), 0)
		local flat = CFrame.fromMatrix(v3(side * SHOULDER.X, SHOULDER.Y, 0) + spread * WING.Y / 2, spread:Cross(Vector3.zAxis), spread, Vector3.zAxis)
		local folded = CFrame.new(side * 0.3, 0.52, 0.2) * CFrame.Angles(rad(98), 0, rad(side * 7))
		put(wing, open > 0.99 and flat or folded:Lerp(flat, open))
	end
end

-- Every frame while somebody sees the island. On the wish page and in films the camera is what scares them.
function Pigeons.update(now, dt)
	local mine, walks = Walker.mine, Walker.shown
	local from = mine and (walks and mine.spot.Position or workspace.CurrentCamera.CFrame.Position)
	local scared = walks and SCARED or LENS
	if from and not flock[1].flight then
		local near = (from - perch).Magnitude
		alone = walks and near > LONELY and alone + dt or 0
		if near < scared + 4 then
			for _, bird in flock do
				if not bird.flight and (bird.at.Position - from).Magnitude < scared then
					takeOff(from, now, choose(from, 20))
					break
				end
			end
		elseif alone > PATIENCE then
			takeOff(from, now, choose(from, 14))
		end
	end
	local camera = workspace.CurrentCamera.CFrame
	table.clear(parts)
	table.clear(places)
	for _, bird in flock do
		if bird.flight then fly(bird, now, dt) else stroll(bird, now, dt) end
		local way = bird.at.Position - camera.Position
		if bird.flight and way.Magnitude < CLEAR then
			way = (way.Magnitude > 0.1 and way.Unit or camera.LookVector) * CLEAR
			bird.at = bird.at.Rotation + camera.Position + way
		end
		local seen = way.Magnitude < 12 or way.Magnitude < 120 and way.Unit:Dot(camera.LookVector) > 0.35
		if seen or bird.seen then show(bird) end
		bird.seen = seen
	end
	if #parts > 0 then workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged) end
end

-- simple: for devices that can't draw much.
function Pigeons.start(parent, simple)
	for i = 1, simple and 5 or 9 do flock[i] = newBird(parent, i) end
end

return Pigeons
