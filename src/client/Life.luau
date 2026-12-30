-- What makes a body look alive, on top of the key poses of Acting. Nothing sets off or stops all at once: every part gets a
-- bit behind when it starts to move, and swings past the pose when it arrives. And nobody ever stands still: they breathe,
-- shift their weight from one leg to the other, and look around.
local Life = {}
Life.__index = Life

local exp, cos, sin, sqrt, min, max, noise, random = math.exp, math.cos, math.sin, math.sqrt, math.min, math.max, math.noise, math.random

-- How the channels of an act give way: how stiff they are, how soon they calm down (1: without swinging past the pose), and
-- how far every number of a channel ever gets away from its keys
local GIVE = {
	hips = { 24, 0.55, { 0.07, 0.09, 0.07, 6, 5, 4 } },
	chest = { 22, 0.5, { 9, 8, 6 } },
	head = { 20, 0.55, { 7, 8, 6 } },
	left = { 27, 0.48, { 0.11, 0.11, 0.11, 12, 14, 12, 12 } },
	right = { 34, 0.55, { 0.07, 0.07, 0.07, 10, 14, 12, 12 } },
	blade = { 32, 0.45, { 0.2, 0.2, 0.2 } },
}
local INHALE, EXHALE = 0.42, 0.46 -- shares of a breath. For the rest of it nothing happens

local function smooth(x) return x * x * (3 - 2 * x) end

-- How full the lungs are, from -0.5 to 0.5, after a share of the breath.
local function lungs(share)
	share %= 1
	if share < INHALE then return smooth(share / INHALE) - 0.5 end
	return 0.5 - smooth(min((share - INHALE) / EXHALE, 1))
end

-- A value { now, speed, where to } that gets to its goal without swinging past it, and that sets off gently. The higher the
-- pace, the sooner.
local function glide(value, goal, pace, dt)
	value[3] += (goal - value[3]) * (1 - exp(-2 * pace * dt))
	goal = value[3]
	local away, fade = value[1] - goal, exp(-pace * dt)
	local push = (value[2] + pace * away) * dt
	value[1], value[2] = goal + (away + push) * fade, (value[2] - pace * push) * fade
	return value[1]
end

function Life.new()
	return setmetatable({
		off = {}, speeds = {}, last = {}, -- of the numbers of every channel: how far they are away from the keys, and how fast that changes
		breath = random(), effort = 0, phase = random() * 100,
		weight = { 0, 0, 0 }, onto = random() < 0.5 and -0.6 or 0.6, shift = 0, -- on which leg they stand, from -1 to 1
		turn = { 0, 0, 0 }, nod = { 0, 0, 0 }, follow = { 0, 0, 0 }, gaze = { 0, 0 }, glance = 0,
		song = 0, -- how much they go along with a song in their head
		strain = { 0, 0, 0 }, panting = 0, -- how much a heavy blow still weighs on them, and until when it does
	}, Life)
end

-- When the body starts anew in a pose.
function Life:clear() self.off, self.speeds, self.last = {}, {}, {} end

-- Adds to a channel what its keys leave out. change: how fast the keys move it now.
function Life:give(channel, pose, change, dt)
	local info = GIVE[channel]
	if not info then return end
	local off, speeds, last = self.off[channel], self.speeds[channel], self.last[channel]
	if not off then
		off, speeds, last = table.create(#pose, 0), table.create(#pose, 0), table.clone(change)
		self.off[channel], self.speeds[channel], self.last[channel] = off, speeds, last
	end
	local stiff, calm, most = info[1], info[2], info[3]
	local wave = stiff * sqrt(1 - calm * calm)
	local fade, c, s = exp(-calm * stiff * dt), cos(wave * dt), sin(wave * dt) / wave
	for i, limit in most do
		local x, v = off[i], speeds[i] - (change[i] - last[i])
		last[i] = change[i]
		off[i], speeds[i] = fade * (x * c + (v + calm * stiff * x) * s), fade * (v * c - (stiff * stiff * x + calm * stiff * v) * s)
		pose[i] += limit * math.tanh(off[i] / limit)
	end
end

-- How far down they are after a share of the time from one beat to the next: down on it, and slowly up again.
local function down(share)
	share %= 1
	return share < 0.3 and smooth(share / 0.3) or 1 - smooth((share - 0.3) / 0.7)
end

-- After a blow they breathe harder for a while.
function Life:exert() self.effort = min(1, self.effort + 0.45) end

-- One deep breath that begins in so many seconds. style: the pose they stand in.
function Life:inhale(seconds, style)
	self.effort = 1
	self.breath = 1 - seconds * 1.6 / (style.breath or 3.3)
end

-- After a heavy blow they stand bent for some seconds and gasp for air.
function Life:pant(seconds)
	self.effort, self.panting = 1, os.clock() + seconds
end

-- One frame of standing. much: from 0, for a pose in the middle of a move, to 1. style: the pose they stand in, which can say
-- breath, seconds for a breath, restless, how much they shift and look around, shift, how much further than somebody in a battle
-- they put their weight on one leg, so that the other one rests on its toes, fond, where they like to look, and song: seconds
-- from one beat to the next for somebody who always has one in their head. beat: the same for music that takes all of them along,
-- during an act (busy). Returns how far the collarbones are raised.
function Life:stand(values, much, dt, now, style, beat, busy)
	local restless, further = style.restless or 1, style.shift or 1
	self.effort *= exp(-dt / 5)
	local strain = glide(self.strain, now < self.panting and 1 or 0, 9, dt) * much
	self.breath += dt / (style.breath or 3.3) * (1 + 0.6 * self.effort + 1.6 * strain)
	local deep = max(much, 0.55) * (1 + 0.8 * self.effort + 0.5 * strain)
	local air, late = lungs(self.breath) * deep, lungs(self.breath - 0.06) * deep

	if now > self.shift then
		-- Whoever stands around in town always goes over to the other leg, and all the way
		local town = style.shift
		self.shift = now + (town and 1.5 + random() * 0.8 or 1.9 + random() * 2.3) / restless
		self.onto = ((town or random() < 0.75) and -1 or 1) * (self.onto > 0 and 1 or -1) * (town and 0.8 + 0.2 * random() or 0.45 + 0.55 * random())
	end
	local weight = glide(self.weight, self.onto, 3.6, dt) * much * min(restless, 1.4)
	if now > self.glance then
		self.glance = now + (1.1 + random() * 3) / restless
		local fond = self.gaze ~= style.fond and random() < 0.75 and style.fond
		local ahead = random() < 0.45 -- where the enemies are
		self.gaze = fond or ahead and { 0, 0 } or { (random() < 0.5 and -1 or 1) * (7 + 13 * random()) * further, -5 + 11 * random() }
	end
	local pace = self.gaze == style.fond and 6 or 11
	local turn, nod = glide(self.turn, self.gaze[1], pace, dt) * much, glide(self.nod, self.gaze[2], pace, dt) * much
	local follow = glide(self.follow, self.gaze[1], 4, dt) * much -- the body goes along a bit, and later

	local hips, chest, head = values.hips, values.chest, values.head
	hips[1] += 0.28 * weight * further
	hips[2] += 0.13 * air - 0.02 * math.abs(weight) * further
	hips[4] += 4 * weight * further + 0.1 * follow
	hips[2] -= 0.2 * strain
	hips[6] += 4.5 * weight
	for name, side in style.shift and { leftFoot = 1, rightFoot = -1 } or {} do
		local foot = values[name]
		if foot[2] < 0.05 then foot[5] += max(0, 17 * (style.heel or 1) * weight * side - max(foot[5], 0)) end
	end
	chest[1] += 0.25 * follow - 4 * weight
	chest[2] += 13 * strain - 8 * air
	chest[3] -= 5.5 * weight
	head[1] += turn
	head[2] += nod + 3.6 * late - 5 * strain
	head[3] += 0.14 * turn - 2 * weight
	for i, name in { "left", "right" } do
		local hand = values[name]
		local function drift(speed, seed) return noise(now * speed, seed + i, self.phase) * much end
		hand[1] += 0.03 * late + 0.06 * drift(0.31, 7)
		hand[2] += 0.055 * late
		hand[3] += 0.07 * drift(0.27, 9)
		hand[4] += 9 * late + 9 * drift(0.23, 11)
	end
	if values.blade then -- the tip of what they hold goes in a small circle, up and down with their breath
		values.blade[1] += 0.06 * sin(now * 1.1 + self.phase) * much
		values.blade[2] += 0.15 * late
	end
	if beat then -- the head and the hands come a bit later, and one heel taps in between
		local low, later = down(now / beat) * much, down(now / beat - 0.16) * much
		hips[2] -= 0.52 * low
		hips[6] += 3 * (now / beat % 2 < 1 and low or -low)
		chest[2] += 7 * low
		head[2] += 11 * later
		values.left[2] -= 0.09 * later
		values.right[2] -= 0.09 * later
		if values.rightFoot[2] < 0.05 then values.rightFoot[5] += 24 * max(0, 0.6 - low) end
	end
	if style.song then -- a heel taps, their shoulders go along, what they hold comes a bit later, and they nod to every second beat
		self.song += ((busy and 0 or 1) - self.song) * (1 - exp(-dt * 7))
		local count = now / style.song
		local side, low, later = count % 2 < 1 and 1 or -1, down(count) * self.song, down(count - 0.16) * self.song
		hips[1] += 0.1 * side * low
		hips[2] -= 0.24 * low
		hips[6] += 3 * side * low
		chest[2] += 3 * low
		chest[3] += 3 * side * low
		head[2] += ((count - 0.16) % 2 < 1 and 13 or 2) * later
		values.left[2] -= 0.08 * later
		values.right[2] -= 0.08 * later
		values.blade[2] -= 0.12 * later
		values.rightFoot[5] += 28 * self.song * max(0, 0.7 - down(count))
	end
	return 13 * air
end

-- Where the eyes look, seen from the head: they are always there first. Degrees to the right and down.
function Life:eyes() return self.gaze[1] - self.turn[1], self.gaze[2] - self.nod[1] end

return Life
