-- What the Shore Warden has saved from his harbor and always carries with him: the lantern of its lighthouse in his chest, an anchor on a
-- broken chain that comes out of his left arm, and mussels on his shoulders, from which the sea still drips. All of it is made of simple
-- parts that are put into their places in every frame, like the crystals behind his shoulders (see Guardians).
--
-- Places are seen from the bone that something goes with, in the studs of a body that isn't enlarged. Those of the anchor are seen from
-- the ring at its upper end.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Audio = require(script.Parent.Audio)
local Beacon = require(script.Parent.Beacon)
local Effects = require(script.Parent.Effects)
local Keys = require(script.Parent.Keys)
local UIKit = require(script.Parent.UIKit)
local Shapes = ReplicatedStorage.Shared.Models.Strokes

local rgb, v3, cf, up, rad = Color3.fromRGB, Vector3.new, CFrame.new, Vector3.yAxis, math.rad
local function turned(x, y, z) return CFrame.Angles(rad(x), rad(y), rad(z)) end
local random = Random.new(5)

local CAGE, IRON, WORN, RUST, GLASS = rgb(52, 58, 82), rgb(92, 118, 138), rgb(144, 172, 184), rgb(172, 94, 62), rgb(255, 196, 96)
local PEARL, SLATE, SAND = rgb(214, 198, 230), rgb(104, 112, 168), rgb(244, 226, 206)
local SPRAY = rgb(214, 240, 255)
local BLOCK, BALL, ROUND, NEON = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.Material.Neon

---- What it is made of: { shape, size, place, colour, material }

local LANTERN = {
	on = "Chest", at = cf(0, 0.8, -1.85) * turned(0, 17, -5),
	{ ROUND, v3(0.2, 1.56, 1.56), cf(0, 0.92, 0) * turned(0, 0, 90), CAGE }, { ROUND, v3(0.24, 1.06, 1.06), cf(0, 1.12, 0) * turned(0, 0, 90), IRON }, { BALL, v3(0.42, 0.42, 0.42), cf(0, 1.34, 0), RUST },
	{ ROUND, v3(0.22, 1.6, 1.6), cf(0, -0.86, 0) * turned(0, 0, 90), CAGE }, { ROUND, v3(0.24, 1.1, 1.1), cf(0, -1.06, 0) * turned(0, 0, 90), IRON },
	{ ROUND, v3(1.6, 0.86, 0.86), cf(0, 0.02, 0) * turned(0, 0, 90), GLASS, NEON },
}
for i = 0, 5 do table.insert(LANTERN, { BLOCK, v3(0.13, 1.7, 0.13), turned(0, 60 * i + 30, 0) * cf(0, 0.02, 0.66), CAGE }) end
local SHINE = 6 -- which of these is its light

local TALL = 2.4 -- from the ring to the lower end
local ANCHOR = {
	{ "Ring", v3(0.6, 0.24, 0.6), cf(0, -0.24, 0) * turned(90, 0, 0), WORN }, { BLOCK, v3(0.32, 1.76, 0.28), cf(0, -1.26, 0), IRON },
	{ BLOCK, v3(1.5, 0.24, 0.24), cf(0, -0.74, 0), WORN }, { BLOCK, v3(0.42, 0.42, 0.32), cf(0, -2.08, 0) * turned(0, 0, 45), RUST },
	{ BALL, v3(0.3, 0.3, 0.3), cf(0.12, -1.5, -0.14), SAND }, { BALL, v3(0.2, 0.2, 0.2), cf(-0.06, -1.72, -0.16), PEARL },
}
for side = -1, 1, 2 do
	table.insert(ANCHOR, { BALL, v3(0.38, 0.38, 0.38), cf(0.76 * side, -0.74, 0), RUST })
	table.insert(ANCHOR, { BLOCK, v3(0.84, 0.32, 0.28), cf(0.36 * side, -2.02, 0) * turned(0, 0, 14 * side), IRON })
	table.insert(ANCHOR, { BLOCK, v3(0.7, 0.28, 0.25), cf(0.9 * side, -1.72, 0) * turned(0, 0, 46 * side), IRON })
	for half = -1, 1, 2 do -- the point at its end consists of two wedges
		table.insert(ANCHOR, { "Wedge", v3(0.2, 0.6, 0.36), cf(1.12 * side, -1.32, 0) * turned(0, 0, -16 * side) * cf(0.18 * half, 0, 0) * turned(0, -90 * half, 0), WORN })
	end
end

local CUFF = { on = "LeftLowerArm", at = cf(-0.26, -1.3, 0), { "Ring", v3(2.7, 0.9, 2.9), cf(), IRON }, { "Ring", v3(2.6, 0.7, 2.8), cf(0, -0.32, 0), WORN } }
local HOLE = v3(-1.6, -1.45, -0.1) -- where the chain comes out of it, seen from the elbow

-- Mussels sit in small groups. Each: where it is, which way it looks, and how large it is
local function mussels(side)
	local list = { on = side < 0 and "LeftPad" or "RightPad", at = cf() }
	local spots = side < 0 and { { 0.4, 0.1, -1.25, 0.95 }, { 1.05, -0.3, -1.3, 0.75 }, { 0.95, 0.38, -1.1, 0.62 }, { 0.15, -0.48, -1.35, 0.6 }, { 1.62, 0.05, -0.75, 0.7 } } or { { 0.6, -0.2, -1.3, 0.85 }, { 1.2, 0.2, -1.1, 0.62 }, { 0.15, 0.3, -1.2, 0.58 } }
	for i, spot in spots do
		local at = v3(spot[1] * side, spot[2], spot[3])
		local out = (at - v3(0.6 * side, -0.3, 0)).Unit
		table.insert(list, { "Shell", v3(1, 1, 0.5) * spot[4], CFrame.lookAlong(at, out) * turned(-18, 0, 50 * i), ({ PEARL, SLATE, SAND })[i % 3 + 1] })
	end
	return list
end
local THINGS = { lantern = LANTERN, cuff = CUFF, left = mussels(-1), right = mussels(1) }

local LINKS, PITCH, LINK = 18, 0.36, v3(0.34, 0.13, 0.52) -- of the chain: how many there are, how far apart, and how large
local LOOSE = 2.5 -- so much of it hangs out of his arm
local LIST = {}
for i = 1, LINKS do LIST[i] = i end

---- How they move

local GRAVITY, AIR = -110, 1.3 -- studs a second squared, and how soon it calms down
local LEANS = 0.3 -- how much the anchor leans over to him while it stands on the floor
local DROPS = 24 -- how fast it falls after a blow, in studs a second
local JUMP = 5 -- he was put somewhere else if his arm is so many studs away from where it was
local START, STILL, LAGS = { 0, 0, LOOSE, 0, 0 }, { 0, 0, 0, 0, 0 }, 0.035 -- of a throw: where it is before its first row, how fast, and how many seconds the anchor is behind its chain
local BEAMS = { reach = 17, wide = 5, clear = 0.91, open = 72, sweeps = 17, every = 6.5 } -- the two rays: degrees between them and the front, how far they go to and fro, and in how many seconds

local HarborGear = {}
HarborGear.__index = HarborGear

function HarborGear.new(enemy)
	local self = setmetatable({ enemy = enemy, parts = {}, places = {}, seats = {}, groups = {}, time = random:NextNumber(0, 10), long = LOOSE }, HarborGear)
	self.folder = Instance.new("Model") -- everything that is in the enemy's model gets its outline
	self.folder.Name = "Gear"
	for name, thing in THINGS do self:_make(name, thing) end
	self:_make("anchor", ANCHOR)
	for i = 1, LINKS do self:_make(i, { { "Ring", LINK, cf(), i % 2 == 0 and IRON or WORN } }) end
	self.light = self.parts[self.groups.lantern.first + SHINE - 1]
	self.light.CastShadow = false
	for _, side in { "left", "right" } do self:_drips(self.parts[self.groups[side].first]) end
	self:_streams(self.parts[self.groups.anchor.first + 1])
	self.folder.Parent = enemy.model
	self.beacon = Beacon.new(enemy.model, enemy.tone, 8, BEAMS.reach * enemy.size, BEAMS.wide * enemy.size, BEAMS.clear)
	return self
end

-- The parts of a thing, which move together from now on.
function HarborGear:_make(name, thing)
	local size = self.enemy.size
	self.groups[name] = { first = #self.parts + 1, last = #self.parts + #thing, on = thing.on, at = thing.at }
	for _, piece in ipairs(thing) do -- it also says where it is
		local form, part = piece[1], nil
		if form == "Wedge" then
			part = Instance.new("WedgePart")
		elseif type(form) == "string" then
			part = Shapes[form]:Clone()
		else
			part = UIKit.new("Part", { Shape = form })
		end
		part.Size = piece[2] * size
		part.Color, part.Material = piece[4], piece[5] or Enum.Material.SmoothPlastic
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, true
		part.Parent = self.folder
		table.insert(self.parts, part)
		table.insert(self.seats, cf(piece[3].Position * size) * piece[3].Rotation)
	end
end

-- Water that has stayed between the mussels.
function HarborGear:_drips(part)
	UIKit.new("ParticleEmitter", {
		Texture = Images.glow, Color = ColorSequence.new(SPRAY), LightInfluence = 0.3, LightEmission = 0.3, Brightness = 1.4, Rate = 5, Lifetime = NumberRange.new(0.6, 0.8),
		Speed = NumberRange.new(0.2, 1.2), SpreadAngle = Vector2.new(60, 60), Acceleration = v3(0, -34, 0), Size = NumberSequence.new(0.3), Squash = NumberSequence.new(1.6),
		Orientation = Enum.ParticleOrientation.VelocityParallel,
	}, part)
end

-- What the anchor leaves behind it while he throws it: light between its two points, water between its ends, and drops. shank: the part
-- in its middle
function HarborGear:_streams(shank)
	local size = self.enemy.size
	local function hook(x, y) return UIKit.new("Attachment", { Position = v3(x, y, 0) * size }, shank) end
	self.streams = {}
	for i, info in { { hook(-1.15, 0), hook(1.15, 0), self.enemy.tone, 0.3, 0.17 }, { hook(0, 0.7), hook(0, -1.1), SPRAY, 0.45, 0.13 } } do -- from, to, colour, how clear, seconds
		self.streams[i] = UIKit.new("Trail", {
			Attachment0 = info[1], Attachment1 = info[2], Color = ColorSequence.new(info[3]:Lerp(Color3.new(1, 1, 1), 0.35), info[3]), Transparency = NumberSequence.new(info[4], 1),
			Lifetime = info[5], MinLength = 0.05, LightEmission = 0.45, LightInfluence = 0, Brightness = 1.2, Enabled = false,
		}, shank)
	end
	self.streams[3] = UIKit.new("ParticleEmitter", {
		Texture = Images.glow, Color = ColorSequence.new(SPRAY), LightInfluence = 0.2, LightEmission = 0.3, Brightness = 1.4, Rate = 90, Lifetime = NumberRange.new(0.25, 0.5),
		Speed = NumberRange.new(2, 7), SpreadAngle = Vector2.new(180, 180), Acceleration = v3(0, -40, 0), Size = NumberSequence.new(0.34, 0.1), Enabled = false,
	}, shank)
end

function HarborGear:_put(name, place)
	local group = self.groups[name]
	for i = group.first, group.last do self.places[i] = place * self.seats[i] end
end

-- Where the light of his lantern is.
function HarborGear:lamp() return self.enemy:worldFrame(self.enemy.now.Chest * LANTERN.at).Position end

-- Where the anchor is while he throws it. Such an act has rows for it: { seconds, turn, high, long, roll, aims }. Seen from the end of
-- his arm the chain points so many degrees to the right of where he looks (180 is behind him) and so many upwards (beyond 90 it goes
-- over his head to the other side), and so much of it is out. roll: how the anchor is turned around it, aims: how much of the way to
-- self.goal it is brought, which is where its lower end has to arrive. Returns the places of its ring and of that end, and the direction
-- of its arms, or nothing: then it only hangs on him.
function HarborGear:_thrown(top)
	local enemy, size = self.enemy, self.enemy.size
	local rows = enemy.act and enemy.act.anchor
	if rows ~= self.rows then self.rows, self.over = rows, false end
	if not rows or self.over then return end
	local time = os.clock() - enemy.began
	local values, _, over = Keys.at(START, STILL, rows, math.max(0, time))
	local before = Keys.at(START, STILL, rows, math.max(0, time - LAGS))
	local function way(at) return enemy.spot.Rotation * CFrame.Angles(0, -rad(at[1]), 0) * CFrame.Angles(rad(at[2]), 0, 0) * CFrame.Angles(0, 0, rad(at[4])) end
	local tall = TALL * size
	local ring = top + way(values).LookVector * values[3] * size
	local foot = ring + way(before).LookVector * tall
	if self.goal and values[5] > 0 then
		foot = foot:Lerp(self.goal, values[5])
		ring = foot + (ring:Lerp(top, values[5]) - foot).Unit * tall
	end
	self.over = over
	return ring, foot, way(values).RightVector
end

-- He was put somewhere else: the anchor stands beside him, on the floor.
function HarborGear:settle()
	local enemy = self.enemy
	local foot = enemy.spot * (v3(-5.7, 0.05, -1.7) * enemy.size)
	self.foot, self.ring = foot, foot + (up + enemy.spot.RightVector * LEANS).Unit * TALL * enemy.size
	self.across = enemy.spot.RightVector
	self.fast = { Vector3.zero, Vector3.zero }
	self.high = false
end

-- Two heavy points that a bar holds apart, the upper one on a rope: on the floor it stands, and he drags it along; and when he lifts his
-- arm it swings from that.
function HarborGear:_swing(top, dt)
	local size, floor = self.enemy.size, self.floor + 0.05
	local long, tall = self.long * size, TALL * size
	local from = self.top
	local steps = math.ceil(dt * 120 - 0.001)
	local h = dt / steps
	local still, slow = math.exp(-AIR * h), math.exp(-16 * h)
	for i = 1, steps do
		local hold = from:Lerp(top, i / steps)
		local ring, foot = self.ring, self.foot
		local fall, sinks = self.fast[1] + up * GRAVITY * h, self.fast[2] + up * GRAVITY * h
		if foot.Y < floor + 0.1 * size and (ring - hold).Magnitude < long * 0.985 and not self.limp then -- nothing pulls at it: it stands there
			local lean = (hold - foot) * v3(1, 0, 1)
			local goal = foot + (up + (lean.Magnitude > 0.1 and lean.Unit or Vector3.zero) * LEANS).Unit * tall
			fall += (goal - ring) * 260 * h - up * GRAVITY * h
			fall *= math.exp(-14 * h)
		end
		local newRing, newFoot = ring + fall * h, foot + sinks * h
		for _ = 1, 3 do
			local bar = newRing - newFoot
			local wrong = bar.Unit * (bar.Magnitude - tall)
			newRing -= wrong * 0.55
			newFoot += wrong * 0.45
			if newFoot.Y < floor then newFoot = v3(newFoot.X, floor, newFoot.Z) end
			if newRing.Y < floor + 0.2 * size then newRing = v3(newRing.X, floor + 0.2 * size, newRing.Z) end
			local rope = newRing - hold
			if rope.Magnitude > long then newRing = hold + rope.Unit * long end
		end
		self.fast[1], self.fast[2] = (newRing - ring) / h * still, (newFoot - foot) / h * still
		if newFoot.Y < floor + 0.02 then
			if self.high and sinks.Y < -16 then self:_hits(newFoot, -sinks.Y) end
			self.high = false
			self.fast[2] *= v3(slow, 0, slow)
		elseif newFoot.Y > floor + 1.2 then
			self.high = true
		end
		self.ring, self.foot = newRing, newFoot
	end
end

-- It comes down on the floor.
function HarborGear:_hits(place, speed)
	local size = self.enemy.size
	Audio.at("hit.metal", place, 0.6, math.clamp(speed / 50, 0.3, 0.9))
	Effects.dustRing(place, 1.6 * size, 0.3 * size, 5, self.enemy.kind.dust)
	Effects.burst(place + up * 0.3, "sparkle", self.enemy.tone, 5, 0.4 * size)
end

-- The chain between his arm and the ring. What isn't needed of it is in his arm.
function HarborGear:_link(top, hidden)
	local size, ring = self.enemy.size, self.ring
	local way = ring - top
	local far = way.Magnitude
	local sag = math.sqrt(math.max(0, 0.375 * far * (self.long * size - far))) -- how far it hangs down in the middle
	local count = math.min(LINKS, math.ceil(far / (PITCH * size)) + (sag > 0.4 and 1 or 0))
	local function at(share)
		local point = ring:Lerp(top, share) - up * 4 * sag * share * (1 - share)
		return point.Y < self.floor + 0.1 and v3(point.X, self.floor + 0.1, point.Z) or point
	end
	for i = 1, LINKS do
		if i > count then
			self:_put(i, hidden)
			continue
		end
		local a, b = at((i - 1) / count), at(i / count)
		self:_put(i, CFrame.lookAt(a:Lerp(b, 0.5), b, math.abs((b - a).Unit.Y) > 0.9 and self.across or up) * CFrame.Angles(0, 0, i % 2 * math.pi / 2 + 0.5))
	end
end

function HarborGear:_move()
	if self.folder:IsDescendantOf(workspace) then workspace:BulkMoveTo(self.parts, self.places, Enum.BulkMoveMode.FireCFrameChanged) end
end

-- In every frame, after his bones have moved. glow: how brightly he shines.
function HarborGear:update(glow, dt)
	local enemy = self.enemy
	if enemy.gone then
		if not self.away then
			self.away = true
			for i in self.parts do self.places[i] = cf(enemy.gone) end
			self:_move()
			self.beacon:draw(enemy.gone, { up, up }, 0, 1)
		end
		return
	end
	self.away = nil
	self.time += dt
	self.floor = math.min(self.floor or math.huge, enemy.spot.Y)
	for name, thing in THINGS do self:_put(name, enemy:worldFrame(enemy.now[thing.on] * thing.at)) end

	-- The lamp turns to and fro, and its rays go over the stage
	local size, seat = enemy.size, enemy:worldFrame(enemy.now.Chest * LANTERN.at)
	local burns = math.clamp(glow, 0, 3) * (enemy.lit or 1)
	local sweep = BEAMS.sweeps * math.sin(self.time * 2 * math.pi / BEAMS.every)
	local ways = {}
	for i, side in { -1, 1 } do ways[i] = (enemy.frame.Rotation * turned(0, -BEAMS.open * side + sweep, 0) * turned(5, 0, 0)).LookVector end
	self.beacon:draw(seat.Position, ways, self.rests and 0 or math.clamp(burns * 0.62 - 0.1, 0, 1), 0.9 * size) -- rests: larger ones are there
	local color = rgb(60, 48, 52):Lerp(GLASS, math.clamp(burns * 1.3, 0, 1))
	if math.abs(color.R - self.light.Color.R) > 0.02 then self.light.Color = color end

	-- And he drags the anchor along, until his arm has broken off and turned into light
	local arm = enemy.loose.LeftLowerArm
	self.limp = arm ~= nil
	if arm and arm.gone then
		if not self.lost then
			self.lost = true
			for i = 0, 3 do Effects.burst(self.ring:Lerp(self.foot, i / 3), "sparkle", enemy.heart, 4, 0.4 * size) end
			for _, name in { "anchor", table.unpack(LIST) } do self:_put(name, cf(0, -400, 0)) end
		end
		return self:_move()
	end
	local top = enemy:worldFrame(enemy.now.LeftLowerArm * cf(HOLE)).Position
	if not self.top or (top - self.top).Magnitude > JUMP then
		self:settle()
		self.top = top
	end
	local ring, foot, across = self:_thrown(top)
	for _, stream in self.streams do
		if stream.Enabled ~= (ring ~= nil) then stream.Enabled = ring ~= nil end
	end
	if ring then
		self.ring, self.foot, self.long, self.high = ring, foot, (ring - top).Magnitude / size, true
		self.fast = { (top - foot).Unit * 3 - up * DROPS, (top - foot).Unit * 3 - up * DROPS } -- it ends with a blow, and falls from there
	else
		self.long += ((self.paid or LOOSE) - self.long) * (1 - math.exp(-dt * 6))
		if dt > 0 then self:_swing(top, dt) end
		local side = enemy.spot.RightVector
		across = self.across:Lerp(side * (self.across:Dot(side) < 0 and -1 or 1), 1 - math.exp(-dt * 3))
	end
	self.top = top
	local high = (self.ring - self.foot).Unit
	across -= high * across:Dot(high)
	if across.Magnitude > 0.05 then self.across = across.Unit end
	self:_put("anchor", CFrame.fromMatrix(self.ring, self.across, high))
	self:_link(top, seat)
	self:_move()
end

return HarborGear
