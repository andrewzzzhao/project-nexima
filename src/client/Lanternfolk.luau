-- The small folk of the town: round like the paper lanterns they were folded from. All day they carry things from one house to
-- another, waddle around whoever stands in their way, hop aside when somebody runs into them and greet those who stand still.
-- Everybody sees their own.
local Audio = require(script.Parent.Audio)
local Paving = require(script.Parent.Paving)
local UIKit = require(script.Parent.UIKit)
local Walker = require(script.Parent.Walker)

local Lanternfolk = {}

local v3, up, FLAT = Vector3.new, Vector3.yAxis, Vector3.new(1, 0, 1)
local rgb = Color3.fromRGB
local rad, sin, cos, exp, max = math.rad, math.sin, math.cos, math.exp, math.max
local random = Random.new()

-- The doors of the houses: { where they are around the fountain, in degrees from the east to the south, how far away }
local DOORS = { { -14, 69.5 }, { 1, 69 }, { 16, 71 }, { 31, 68.5 }, { 46, 71 }, { 143, 71 }, { 158, 68.5 }, { 174, 71.5 }, { 189, 69 }, { 204, 70 } }
local EDGE, LAWN = { 55.9, 58.2 }, -1.2 -- how far the plaza and the step below it reach, and how high the lawn is
local ROUND, ACROSS = 49, 35 -- how far from the fountain they go to a house on the same side, and to one on the other side
local PACE = { 4.4, 5.6 } -- studs a second
local INSIDE = { 1.5, 6 } -- seconds in a house
local CLOSE, GREETS, AGAIN = 3.2, 7.5, 25 -- studs that they keep away, studs from where on they greet the player, and seconds until they do so again
local MEETS, CHATS = 4.2, 1.9 -- studs from which on two of them stop for each other, and for how many seconds
local HOP, HIGH = 0.42, 0.8 -- seconds and studs

local PAPER = { rgb(255, 232, 190), rgb(255, 219, 226), rgb(224, 226, 255), rgb(255, 240, 214), rgb(222, 244, 232), rgb(255, 224, 196) }
local CAP, GOLD, DARK = rgb(70, 96, 210), rgb(244, 198, 108), rgb(58, 44, 104)

-- What they are made of: { shape, size, where, color }. They look to the front, which is -Z
local BODY = {
	{ "Ball", 1.7, v3(0, 1.28, 0) },
	{ "Cylinder", v3(0.2, 0.98, 0.98), v3(0, 2.08, 0), CAP }, { "Cylinder", v3(0.24, 0.62, 0.62), v3(0, 2.27, 0), CAP }, { "Ball", 0.3, v3(0, 2.46, 0), GOLD },
	{ "Cylinder", v3(0.18, 0.98, 0.98), v3(0, 0.5, 0), CAP },
	{ "Ball", 0.2, v3(-0.29, 1.44, -0.76), DARK }, { "Ball", 0.2, v3(0.29, 1.44, -0.76), DARK }, { "Ball", 0.17, v3(0, 1.2, -0.79), rgb(214, 84, 110) },
	{ "Ball", 0.26, v3(-0.5, 1.22, -0.61), rgb(255, 160, 172) }, { "Ball", 0.26, v3(0.5, 1.22, -0.61), rgb(255, 160, 172) },
}
local FOOT, HAND = 0.46, 0.4
-- What they carry above their heads, on both hands
local LOADS = {
	{ { "Block", v3(1.2, 0.84, 1), v3(0, 0.42, 0), rgb(240, 110, 158) }, { "Block", v3(1.22, 0.86, 0.17), v3(0, 0.42, 0), GOLD }, { "Block", v3(0.17, 0.86, 1.02), v3(0, 0.42, 0), GOLD } },
	{ { "Block", v3(1.35, 0.42, 0.95), v3(0, 0.21, 0), rgb(168, 114, 80) }, { "Cylinder", v3(1.1, 0.4, 0.4), v3(0, 0.5, -0.22), rgb(240, 190, 112) }, { "Cylinder", v3(1, 0.4, 0.4), v3(0.05, 0.5, 0.2), rgb(230, 172, 96) } },
	{ { "Cylinder", v3(0.55, 0.85, 0.85), v3(0, 0.28, 0), CAP, true }, { "Ball", 0.5, v3(-0.24, 0.72, 0.05), rgb(250, 140, 186) }, { "Ball", 0.5, v3(0.22, 0.74, 0.16), rgb(255, 214, 128) }, { "Ball", 0.5, v3(0.04, 0.86, -0.18), rgb(255, 238, 240) }, { "Ball", 0.4, v3(0.05, 0.6, -0.1), rgb(110, 176, 128) } },
	{ { "Block", v3(1.15, 0.24, 0.85), v3(0, 0.12, 0), rgb(92, 78, 176) }, { "Block", v3(1.05, 0.22, 0.8), v3(0.06, 0.35, 0.03), rgb(240, 120, 150) }, { "Block", v3(1.1, 0.2, 0.78), v3(-0.05, 0.56, -0.02), rgb(246, 214, 140) } },
}

local folder
local folk = {}
local parts, places = {}, {} -- of all whom one can see now, for one move of everything

local function piece(info, color)
	local shape, size = info[1], info[2]
	return UIKit.new("Part", {
		Name = "Folk", Shape = Enum.PartType[shape], Size = typeof(size) == "number" and v3(size, size, size) or size, Color = info[4] or color,
		Material = Enum.Material.SmoothPlastic, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = shape == "Ball" and size == 1.7,
	}, folder)
end

-- A cylinder lies on its side unless it is turned. lies: whether it should.
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)
local function seat(info, stands) return info[1] == "Cylinder" and stands and CFrame.new(info[3]) * UPRIGHT or CFrame.new(info[3]) end

local function around(door, far)
	local angle = rad(door[1])
	return v3(cos(angle) * far, 0, sin(angle) * far)
end

-- The way from one door to another one, as places on the ground.
local function route(from, to)
	local way = { around(from, from[2] - 3), around(from, 57), around(from, ROUND + 2) }
	local turn = to[1] - from[1]
	local far = math.abs(turn) > 70 -- to the other side: in front of the fountain, or behind it
	if far and random:NextNumber() < 0.35 then turn -= math.sign(turn) * 360 end
	local steps = math.ceil(math.abs(turn) / 13)
	local reach = ROUND + random:NextNumber(-2.5, 2)
	for i = 1, steps - 1 do
		local share = i / steps
		table.insert(way, around({ from[1] + turn * share }, reach - (far and (ROUND - ACROSS) * sin(share * math.pi) or 0)))
	end
	for _, place in { around(to, ROUND + 2), around(to, 57), around(to, to[2] - 3), around(to, to[2] + 2.4) } do table.insert(way, place) end
	return way
end

-- Somebody leaves a house with something new to carry.
local function leave(one)
	local from = one.door or random:NextInteger(1, #DOORS)
	local to = random:NextInteger(1, #DOORS - 1)
	if to >= from then to += 1 end
	one.way, one.next, one.door, one.inside = route(DOORS[from], DOORS[to]), 1, to, nil
	one.at = around(DOORS[from], DOORS[from][2] + 2.4)
	one.velocity = v3()
	for _, thing in one.load do thing.part:Destroy() end
	one.load = {}
	local load = LOADS[random:NextInteger(1, #LOADS)]
	for i, info in load do one.load[i] = { part = piece(info), at = seat(info, info[5]) } end
end

local function newOne(index)
	local color = PAPER[(index - 1) % #PAPER + 1]
	local one = {
		body = {}, load = {}, feet = {}, hands = {}, pace = random:NextNumber(PACE[1], PACE[2]), phase = random:NextNumber(0, 2), again = 0, meets = 0, chats = 0, hop = -1, look = random:NextUnitVector() * FLAT,
		stride = 0, high = 0, lag = 0, veil = 0,
	}
	one.shade, one.dark = Paving.shade(folder, Vector3.zero, 3.6, 3.6, 0.75)
	for i, info in BODY do one.body[i] = { part = piece(info, color), at = seat(info, true) } end
	for side = -1, 1, 2 do
		one.feet[side] = piece({ "Ball", FOOT, nil, DARK })
		one.hands[side] = piece({ "Ball", HAND }, color:Lerp(Color3.new(1, 1, 1), 0.4))
	end
	leave(one)
	for _ = 1, random:NextInteger(0, #one.way - 3) do -- they are on their way already
		one.at = one.way[one.next]
		one.next += 1
	end
	return one
end

local function level(place)
	local far = (place * FLAT).Magnitude
	return far < EDGE[1] and 0 or far < EDGE[2] and -0.55 or LAWN
end

local function hop(one, now, count)
	one.hop, one.hops = now, count
end

-- Turns towards somebody. Two of them can stand at the very same place.
local function face(one, way, dt)
	way *= FLAT
	if way.Magnitude > 0.05 then one.look = one.look:Lerp(way.Unit, 1 - exp(-8 * dt)) end
end

-- Leads somebody around whoever is in the way. off: from there to them, push: how fast they also go away from there.
local function past(wish, off, push)
	local out = off.Unit
	local towards, side = max(0, -out:Dot(wish)), out:Cross(up)
	if side:Dot(wish) < 0 then side = -side end
	return wish + out * (towards + push) + side * towards
end

-- Where somebody is after a piece of time. friends: places that they go around.
local function walk(one, now, dt, friends)
	if one.inside then
		if now > one.inside then leave(one) end
		return
	end
	local mine = Walker.mine
	local away = mine and (one.at - mine.spot.Position) * FLAT or v3(999, 0, 0)
	local near, fast = away.Magnitude, mine and mine.velocity.Magnitude or 0
	if near < GREETS and fast < 3 and now > one.again and (one.at * FLAT).Magnitude < EDGE[1] then
		one.again, one.greets = now + AGAIN, now + 2.4
		hop(one, now + 0.35, 2)
		Audio.at("hub.hello", one.at + up * 2, random:NextNumber(1.5, 1.7), 0.5)
	end

	for _, other in folk do
		if other == one or other.inside or now < one.meets or now < other.meets or ((one.at - other.at) * FLAT).Magnitude > MEETS then continue end
		one.meets, one.chats, one.friend = now + AGAIN, now + CHATS, other
		other.meets, other.chats, other.friend = now + AGAIN, now + CHATS, one
		hop(one, now + 0.3, 1)
		hop(other, now + 0.6, 1)
	end

	local wish = v3()
	if one.greets and now < one.greets and near < GREETS + 3 then
		face(one, -away, dt)
	elseif now < one.chats then
		face(one, one.friend.at - one.at, dt)
	else
		one.greets = nil
		-- A place on the way where somebody stands now is left out, and in front of a door they wait until it is free
		local function taken(place)
			if mine and ((place - mine.spot.Position) * FLAT).Magnitude < CLOSE + 1 then return true end
			for _, friend in friends do
				if ((place - friend) * FLAT).Magnitude < CLOSE + 1 then return true end
			end
			return false
		end
		while one.next < #one.way and taken(one.way[one.next]) do one.next += 1 end
		local to = (one.way[one.next] - one.at) * FLAT
		if to.Magnitude < 1.5 then
			one.next += 1
			if one.next > #one.way then
				one.inside = now + random:NextNumber(INSIDE[1], INSIDE[2])
				return
			end
			to = (one.way[one.next] - one.at) * FLAT
		end
		if near < CLOSE + 1 and to.Magnitude < 2 * CLOSE + 1 and taken(one.way[one.next]) then
			face(one, -away, dt)
		else
			wish = to.Unit * one.pace
		end
	end
	-- Around whoever stands there, and out of the way of whoever runs
	if near < CLOSE + fast * 0.12 and near > 0.01 then
		if fast > 8 and now > one.hop + 1 then hop(one, now, 1) end
		wish = past(wish, away, fast > 8 and 13 or 3)
	end
	for _, place in friends do
		local off = (one.at - place) * FLAT
		if off.Magnitude < CLOSE and off.Magnitude > 0.01 then wish = past(wish, off, 2) end
	end
	for _, other in folk do
		local off = other ~= one and not other.inside and (one.at - other.at) * FLAT
		if off and off.Magnitude < 2.6 and off.Magnitude > 0.01 then wish = past(wish, off, 1.2) end
	end
	one.velocity = one.velocity:Lerp(wish, 1 - exp(-7 * dt))
	one.at += one.velocity * dt
	local speed = one.velocity.Magnitude
	if speed > 0.6 then one.look = one.look:Lerp(one.velocity.Unit, 1 - exp(-7 * dt)) end
	one.stride += (math.min(1, speed / 3) - one.stride) * (1 - exp(-9 * dt))
	one.phase += speed * dt * 0.62
	one.high += (level(one.at) - one.high) * (1 - exp(-13 * dt))
end

-- Puts all pieces of somebody where they are.
local function show(one, now)
	local function put(part, place)
		table.insert(parts, part)
		table.insert(places, place)
	end
	local beat, stride = one.phase * math.pi, one.stride
	local time = (now - one.hop) / HOP
	local lift = time > 0 and time < (one.hops or 0) and sin(time % 1 * math.pi) or 0
	local ground = CFrame.lookAlong(v3(one.at.X, one.high, one.at.Z), one.look)
	local roll = rad(9) * stride * sin(beat)
	local rest = (1 - stride) * 0.03 * sin(now * 2.4 + one.pace)
	local body = ground * CFrame.new(0, HIGH * lift + 0.11 * stride * math.abs(cos(beat)) + rest, 0) * CFrame.Angles(rad(-5) * stride, rad(5) * stride * cos(beat), roll)
	for _, thing in one.body do put(thing.part, body * thing.at) end
	for side, foot in one.feet do
		local step = beat + (side > 0 and math.pi or 0)
		put(foot, ground * CFrame.new(side * 0.36, FOOT / 2 + 0.3 * stride * max(0, cos(step)) + HIGH * 0.8 * lift, -0.44 * stride * sin(step)))
	end
	-- What they carry comes a bit later than they do
	one.lag += (roll - one.lag) * 0.25
	local load = ground * CFrame.new(0, 2.62 + 0.09 * stride * math.abs(cos(beat - 0.5)) + HIGH * lift * 1.12 + rest, 0) * CFrame.Angles(rad(-3) * stride, 0, -0.9 * one.lag)
	for _, thing in one.load do put(thing.part, load * thing.at) end
	for side, hand in one.hands do put(hand, load * CFrame.new(side * 0.72, 0.1, -0.1)) end
	put(one.shade, CFrame.new(one.at.X, one.high + 0.075, one.at.Z))
end

-- Where the one is who is closest to a place, if somebody is so many studs or less away.
function Lanternfolk.near(place, reach)
	local found
	for _, one in folk do
		local far = one.inside and math.huge or (one.at - place).Magnitude
		if far < reach then found, reach = one.at + up * 1.5, far end
	end
	return found
end

-- Nobody walks through the picture right in front of the player's hero: whoever is between the camera and them is gone meanwhile.
local function hide(one, camera, dt)
	local mine, eye = Walker.mine, camera.CFrame.Position
	local way, off = mine and (mine.spot.Position - eye) * FLAT or v3(), (one.at - eye) * FLAT
	local far = way.Magnitude
	local along = camera.CameraType == Enum.CameraType.Custom and far > 2 and off:Dot(way.Unit) or 0 -- scenes and menus show everybody
	local covers = along > 0 and along < far - 1.6 and (off - way.Unit * along).Magnitude < 1.5
	local veil = math.clamp(one.veil + (covers and dt / 0.1 or -dt / 0.2), 0, 1)
	if veil == one.veil then return end
	one.veil = veil
	one.dark.LocalTransparencyModifier = veil
	for _, list in { one.body, one.load } do for _, thing in list do thing.part.LocalTransparencyModifier = veil end end
	for _, list in { one.feet, one.hands } do for _, part in list do part.LocalTransparencyModifier = veil end end
end

-- Every frame while somebody sees the island. friends: the places of the heroes who spend their day there.
function Lanternfolk.update(now, dt, friends)
	local camera = workspace.CurrentCamera
	local eye, look = camera.CFrame.Position, camera.CFrame.LookVector
	table.clear(parts)
	table.clear(places)
	for _, one in folk do
		walk(one, now, dt, friends)
		local way = one.at - eye
		local seen = not one.inside and (way.Magnitude < 15 or way.Magnitude < 150 and way.Unit:Dot(look) > 0.35)
		if seen or one.seen then show(one, now) end -- once more, when they are gone
		if seen then hide(one, camera, dt) end
		one.seen = seen
	end
	if #parts > 0 then workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged) end
end

-- simple: for devices that can't draw much.
function Lanternfolk.start(parent, simple)
	folder = parent
	for i = 1, simple and 3 or 6 do folk[i] = newOne(i) end
end

return Lanternfolk
