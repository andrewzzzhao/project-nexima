-- Tiny stars: what becomes of the pieces of a broken moon. All the stars of a swarm move together, once in every frame, and
-- one that has gone out is used again. They exist only on this player's screen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Effects = require(script.Parent.Effects)
local Images = require(ReplicatedStorage.Shared.Data.Images)
local Pieces = ReplicatedStorage.Shared.Models.Strokes

local Stardust = {}
Stardust.__index = Stardust

local rgb, v3, up = Color3.fromRGB, Vector3.new, Vector3.yAxis
local COLORS = { rgb(255, 224, 240), rgb(255, 146, 202), rgb(255, 224, 240), rgb(255, 204, 122), rgb(255, 146, 202), rgb(196, 168, 255) }
local SHINE = 1 -- how brightly they glow
local FALL = 58 -- how fast they get faster when they fall, in studs per second and second
local random = Random.new()
local function between(low, high) return random:NextNumber(low, high) end

-- Grows out of nothing with a little swing.
local function pop(age, seconds)
	local t = math.min(1, age / seconds) - 1
	return 1 + 2.7 * t ^ 3 + 1.7 * t ^ 2
end

-- parent: where they are in the world. When it is gone, so are they.
function Stardust.new(parent)
	local self = setmetatable({ folder = Instance.new("Folder"), stars = {}, spare = {}, made = 0 }, Stardust)
	self.folder.Name = "Stardust"
	self.folder.Parent = parent
	self.connection = RunService.PreRender:Connect(function() self:_update() end)
	self.folder.Destroying:Once(function() self.connection:Disconnect() end)
	return self
end

function Stardust:destroy() self.folder:Destroy() end

-- One more star that waits to be used, or a used one.
function Stardust:_make()
	self.made += 1
	local color = COLORS[self.made % #COLORS + 1]
	local part, surface = Pieces.Bit:Clone(), Pieces.Skins.Gem:Clone()
	surface.Color, surface.EmissiveStrength = color, SHINE
	surface.Parent = part
	local ends = { Instance.new("Attachment", part), Instance.new("Attachment", part) }
	local tail = Instance.new("Trail")
	tail.Attachment0, tail.Attachment1 = ends[1], ends[2]
	tail.FaceCamera, tail.Lifetime, tail.MinLength = true, 0.18, 0.05
	tail.LightEmission, tail.LightInfluence, tail.Brightness = 0.4, 0, 1.2
	tail.Color = ColorSequence.new(color)
	tail.WidthScale, tail.Transparency = NumberSequence.new(1, 0), NumberSequence.new(0.35, 1)
	tail.Parent = part
	local glow = Instance.new("ParticleEmitter") -- a single picture that goes along with it
	glow.Texture, glow.Color = Images.glow, ColorSequence.new(color)
	glow.LightEmission, glow.LightInfluence, glow.Brightness = 0.6, 0, 1
	glow.Enabled, glow.LockedToPart, glow.ZOffset = false, true, -0.4
	glow.Lifetime, glow.Speed, glow.Transparency = NumberRange.new(9), NumberRange.new(0), NumberSequence.new(0.6)
	glow.Parent = part
	return { part = part, surface = surface, color = color, ends = ends, tail = tail, glow = glow, shine = SHINE, size = 0 }
end

-- Makes stars before they are needed, so that nothing jerks when many of them come at once.
function Stardust:prepare(count)
	for _ = 1, count do table.insert(self.spare, self:_make()) end
end

-- A star of a size (in studs) that does what step says: step(age) returns where it is, how big it is as a share of its size,
-- and how many times as bright as usual. When it returns nothing, the star goes out.
function Stardust:_light(size, step)
	local star = table.remove(self.spare) or self:_make()
	star.full, star.step, star.began = size, step, os.clock()
	star.roll, star.spin, star.phase = between(0, 6.3), between(2, 6) * (random:NextInteger(0, 1) * 2 - 1), between(0, 6.3)
	for i, thing in star.ends do thing.Position = v3(0, size * (i == 1 and 0.2 or -0.2), 0) end
	star.tail.Enabled, star.tail.Lifetime = false, 0.18
	star.glow.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.02, size * 2.3), NumberSequenceKeypoint.new(1, size * 2.3) })
	self.stars[star] = true
	return star
end

function Stardust:_out(star)
	self.stars[star] = nil
	star.glow:Clear()
	star.part.Parent = nil
	table.insert(self.spare, star)
end

function Stardust:_update()
	local now, eye = os.clock(), workspace.CurrentCamera.CFrame.Position
	local parts, places = {}, {}
	for star in table.clone(self.stars) do
		local spot, size, shine = star.step(now - star.began)
		if not spot then
			self:_out(star)
			continue
		end
		star.spot = spot
		size = star.full * math.max(0.02, size or 1)
		if math.abs(size - star.size) > star.full * 0.015 then
			star.size = size
			star.part.Size = Pieces.Bit.Size * (size / 2)
		end
		shine = SHINE * (shine or 1)
		if math.abs(shine - star.shine) > 0.15 then
			star.shine = shine
			star.surface.EmissiveStrength = shine
		end
		if not star.part.Parent then
			star.part.Parent = self.folder
			star.tail:Clear()
			star.glow:Emit(1)
		end
		-- Always seen from the front, rolling and wobbling, so that everybody can tell that it is a star
		local face = (spot - eye).Magnitude > 0.2 and CFrame.lookAt(spot, eye) or CFrame.new(spot)
		table.insert(parts, star.part)
		table.insert(places, face * CFrame.Angles(0, 0.7 * math.sin(star.phase + now * 3), star.roll + star.spin * (now - star.began)))
	end
	workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

---- What they do

-- A star has arrived. If nobody tells it what to do next, it goes out.
function Stardust:_land(star, place, speed, landed)
	local step = star.step
	if landed then landed(star, place, speed) end
	if star.step == step then return nil end
	return place, 1
end

-- Lights up with a flash, and hangs in the air. drift: how far it still floats. Returns it, for send.
function Stardust:hang(spot, size, drift)
	local phase = between(0, 6)
	return self:_light(size, function(age)
		return spot + drift * (1 - math.exp(-2 * age)), pop(age, 0.22), 1 + 3 * math.max(0, 1 - age / 0.2) + 0.5 * math.sin(phase + age * 9)
	end)
end

-- Lets a star that hangs somewhere fly off: a little back at first, and then faster and faster to a place, on a bent way. bend
-- is how far it leaves the straight one, and share how big it still is in the end. to can be a function, for something that
-- moves. landed: see shoot.
function Stardust:send(star, to, seconds, bend, share, landed)
	if not self.stars[star] or not star.spot then return end
	local from = star.spot
	star.began, star.tail.Enabled, star.tail.Lifetime = os.clock(), true, 0.08
	if share < 0.9 then -- its light would stay as big as it was
		star.glow:Clear()
		for i, thing in star.ends do thing.Position = v3(0, star.full * share * (i == 1 and 0.12 or -0.12), 0) end
	end
	star.step = function(age)
		local t = age / seconds
		local goal = type(to) == "function" and to() or to
		if t >= 1 then return self:_land(star, goal, (goal - from) / seconds, landed) end
		local way = 1.12 * t ^ 2.2 - 0.12 * math.sin(math.pi * math.min(1, t * 1.6)) * (1 - t)
		return from:Lerp(goal, math.min(1, way)) + bend * math.sin(math.pi * math.clamp(way, 0, 1)), 1 + (share - 1) * math.clamp(way, 0, 1), 1
	end
end

-- All that are there float on together, with a speed.
function Stardust:float(speed)
	for star in self.stars do
		if not star.spot then continue end
		local from, phase = star.spot, between(0, 6)
		star.began = os.clock()
		star.step = function(age) return from + speed * age, 1, 1 + 0.5 * math.sin(phase + age * 9) end
	end
end

-- And all of them stop at once, brighter than before.
function Stardust:stop()
	for star in self.stars do
		local spot = star.spot
		if not spot then continue end
		star.step = function() return spot, 1.15, 2 end
	end
end

-- And all of them fly off the same way, one beside the other, faster and faster, and go out at its end. The one furthest ahead is
-- the first, and the last one leaves some time later.
function Stardust:stream(way, seconds, wait)
	local ahead, back = -math.huge, math.huge
	for star in self.stars do
		if not star.spot then continue end
		local place = star.spot:Dot(way.Unit)
		ahead, back = math.max(ahead, place), math.min(back, place)
	end
	for star in self.stars do
		local from = star.spot
		if not from then continue end
		local late = wait * (ahead - from:Dot(way.Unit)) / math.max(1, ahead - back)
		star.began, star.tail.Enabled, star.tail.Lifetime = os.clock(), true, 0.14
		star.step = function(age)
			local t = math.max(0, age - late) / seconds
			if t >= 1 then return nil end
			return from + way * t ^ 2.4, 1.15, 2
		end
	end
end

-- A star that comes flying from one place to another. landed(star, place, speed) is called there and can tell it what to do
-- next. Without that it goes out. tail: how wide its tail is as a share of its size, which has to be little right before the lens.
function Stardust:shoot(from, to, size, seconds, landed, tail)
	local star
	star = self:_light(size, function(age)
		local t = age / seconds
		star.tail.Enabled = true
		if t >= 1 then return self:_land(star, to, (to - from) / seconds, landed) end
		return from:Lerp(to, t * (0.8 + 0.2 * t)), 1, 1.2
	end)
	for i, thing in tail and star.ends or {} do thing.Position = v3(0, size * tail * (i - 1.5), 0) end
	return star
end

-- Bounces off with a speed, falls on the ground at a height and lies there, turning, until flare. Without stay it goes out on
-- the way.
function Stardust:hop(star, speed, height, stay)
	local from, last = star.spot, nil
	star.began, star.tail.Enabled = os.clock(), false
	local phase = between(0, 6)
	star.step = function(age)
		if not stay then
			if age > 0.45 then return nil end
			return from + speed * age - up * FALL / 2 * age ^ 2, 1 - age / 0.45, 1.5
		end
		if not last then
			local spot = from + speed * age - up * FALL / 2 * age ^ 2
			if age < 0.05 or spot.Y > height then return spot, 1 - 0.2 * math.min(1, age * 3) end
			last = v3(spot.X, height, spot.Z)
			star.glow:Clear() -- many lie close together there, and all their light would add up to plain white
		end
		return last + up * 0.12 * math.sin(phase + age * 4), 0.8, 1 + 0.25 * math.sin(phase + age * 5) -- with so many of them, more would flicker
	end
end

-- Sinks down slowly, swinging like a leaf, and goes out near the end of some seconds. rises: studs a second that it floats up
-- instead.
function Stardust:drift(from, size, seconds, rises)
	local phase, wide = between(0, 6), between(0.5, 1.1)
	return self:_light(size, function(age)
		if age > seconds then return nil end
		local swing = v3(math.sin(phase + age * 2.1), 0, math.cos(phase + age * 1.7)) * wide
		return from + swing + up * (rises or -1.5) * age, pop(age, 0.3) * math.min(1, (seconds - age) / 0.3), 1 + 0.6 * math.sin(phase + age * 7)
	end)
end

-- Every star that is there shrinks to nothing within some seconds.
function Stardust:fade(seconds)
	for star in self.stars do
		local spot, share = star.spot, star.size / star.full
		if not spot then continue end
		star.glow:Clear()
		star.began, star.tail.Enabled = os.clock(), false
		star.step = function(age)
			if age >= seconds then return nil end
			return spot, share * (1 - age / seconds)
		end
	end
end

-- Every star that is there lights up and bursts, one after another within some seconds (0: all at once).
function Stardust:flare(seconds)
	local i = 0
	for star in self.stars do
		if not star.spot then continue end
		i += 1
		local spot, wait, small = star.spot, between(0, 1) * seconds, i % 2 == 0
		star.began, star.tail.Enabled = os.clock(), false
		star.step = function(age)
			local t = math.max(0, age - wait) / 0.14
			if t >= 1 then
				Effects.burst(spot, "sparkle", star.color, small and 1 or 3, small and 0.35 or 0.5)
				return nil
			end
			return spot + up * 0.8 * t, 0.8 + 0.5 * t, 1 + 1.2 * t
		end
	end
end

return Stardust
