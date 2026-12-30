-- How heroes walk, run, turn around, brake and leap, worked out from how their body really moves over the ground. A foot that has
-- come down stays on its spot until the body has left it behind, and only then it swings to where the body will be: so no foot
-- ever slides, whatever the player does. Everything above the legs goes along with the steps. Data.Acts explains the channels,
-- and Data.Strolls what is special about each hero.
local Keys = require(script.Parent.Keys)

local Gait = {}
Gait.__index = Gait

local sin, cos, exp, sqrt, rad, abs, min, max, clamp = math.sin, math.cos, math.exp, math.sqrt, math.rad, math.abs, math.min, math.max, math.clamp
local v3, FLAT = Vector3.new, Vector3.new(1, 0, 1)
local ROUND = 2 * math.pi

local SIDES = { leftFoot = -1, rightFoot = 1 }
local WALK, RUN = 5, 22 -- studs a second
local MOVING = 1.2 -- slower than this they only shift their feet
local TOE = 0.62 -- from the ankle to the ball of the foot, over which it rolls off
local FURTHEST = 1.7 -- no foot is left further away than this, or the hips would have to go down for the leg to reach it
local TWIST = 60 -- degrees that a leg twists at most while the body turns above its foot
local OUTWARD = 6 -- degrees that the feet point to the outside
local TURN = 0.2 -- seconds for a step on the spot
local LIMIT = 110 -- degrees that such a step turns a foot at most

-- What the body does while walking and running. low: how much the hips sink, bounce: how far they go up over a foot that stands
-- (in a run they are deepest there), sway: how far they go to that side, turn: how far a leg takes its hip along, drop: how far
-- the hip of the other leg sinks, shoulders: how far they turn against the hips, lean and bow: hips and chest to the front, nod:
-- the head. back, front: where a hand turns around, and low in between
local STYLES = {
	walk = {
		low = 0.07, bounce = 0.055, sway = 0.1, turn = 5, drop = 3.5, shoulders = 8, lean = 3, bow = 1, nod = 1,
		back = { 0.2, -0.9, -0.3, 8, 0, 0, 0 }, front = { 0.1, -0.86, 0.36, 10, 0, 0, 0 }, between = { 0, -0.05, 0, 0, 0, 0, 0 },
	},
	run = {
		low = 0.19, bounce = -0.12, sway = 0.04, turn = 9, drop = 3, shoulders = 15, lean = 12, bow = 8, nod = -6,
		back = { 0.3, -0.48, -0.44, 38, 0, 0, 0 }, front = { -0.02, -0.14, 0.52, 22, 0, 0, 0 }, between = { 0.05, -0.2, 0, 0, 0, 0, 0 },
	},
}

-- The way of a foot through the air, at shares of its time: how far along it is, as { parts of how far behind it left the
-- ground, parts of how far in front it comes down }, how high, and how far the heel is raised. A run throws the heel up behind.
-- done: how much is left of a spot that lies beside this way
local AT, DONE = { 0.12, 0.28, 0.52, 0.82, 1 }, { 0.1, 0.38, 0.74, 0.97, 1 }
local RISE = { 0, 0.4, 0.85, 1, 1 } -- and how much of the way up or down to where it comes down, on stairs and slopes
local SWING = {
	turn = { { 0, 0, 0.1, 24 }, { 0, 0, 0.17, 20 }, { 0, 0, 0.17, 6 }, { 0, 0, 0.07, -3 }, { 0, 0, 0, 0 } },
	walk = { { -0.93, 0, 0.06, 46 }, { -0.55, 0, 0.14, 42 }, { 0, 0.2, 0.1, 14 }, { 0, 0.98, 0.13, -14 }, { 0, 1, 0, -12 } },
	run = { { -1.16, 0, 0.55, 68 }, { -1, 0, 1.1, 88 }, { -0.06, 0, 1.15, 62 }, { 0, 1.6, 0.44, 4 }, { 0, 1, 0, -6 } },
}

-- In the air: stretched from the hand to the toes on the way up, one knee raised; both legs drawn in at the top, the arms spread;
-- and long towards the ground while the arms still float. This is a leap with the right leg in front. near, far: the hands on the
-- side of that leg and on the other one. Whoever leaps from standing doesn't spread the legs as far
local LEAP = {
	{
		hips = { 0, 0.14, 0.08, -10, 2, 0 }, chest = { 18, -12, -4 }, head = { 0, -14, 0 },
		first = { -0.05, 1.4, 0.62, 0, 18 }, second = { 0, 0, -0.62, 0, 72 },
		near = { 0.36, -0.82, -0.34, 18, 0, 0, 0 }, far = { 0.24, 0.6, 0.44, 20, 0, 0, 0 },
	},
	{
		hips = { 0, 0.05, 0, -6, 16, 0 }, chest = { 6, 14, 0 }, head = { 0, -2, 0 },
		first = { -0.05, 1.75, 0.62, 2, 20 }, second = { 0.04, 1.45, -0.6, 4, 62 },
		near = { 0.84, 0, -0.12, 36, 0, 0, 0 }, far = { 0.8, 0.1, 0.24, 36, 0, 0, 0 },
	},
	{
		hips = { 0, 0.04, 0, -2, -4, 0 }, chest = { 4, 4, 0 }, head = { 0, 16, 0 },
		first = { 0, 0.1, 0.5, 4, 6 }, second = { 0.06, 0.14, -0.2, 6, 34 },
		near = { 0.66, 0.4, 0.06, 26, 0, 0, 0 }, far = { 0.62, 0.34, 0.24, 26, 0, 0, 0 },
	},
}
local MIRRORED = { hips = { 1, 4, 6 }, chest = { 1, 3 }, head = { 1, 3 } } -- numbers that say to which side
local READY = { 0.32, -0.66, -0.46, 26, 0, 0, 0 } -- a hand right before a leap, while the knees are bent
-- The hands of whoever sets off: the one on the side of the leg that goes first is thrown back, the other one to the front
local THROWN = { back = { 0.34, -0.5, -0.52, 34, 0, 0, 0 }, front = { 0.04, -0.3, 0.5, 20, 0, 0, 0 } }

-- How fast things that swing come to their goal, and how soon they come to rest there: 1 is without going past it
local SWAY = { quick = 17, calm = 0.62 } -- into curves
local LEAN = { quick = 23, calm = 0.52 } -- forwards and back
local HALT = { quick = 24, calm = 0.8 } -- back against the leg that brakes,
local AFTER = { quick = 11, calm = 0.35 } -- to the front again when it has done so, and the arms, which come last
local THROW = 0.3 -- how far the hips go ahead of whoever sets off

local function lerp(a, b, share) return a + (b - a) * share end
local function smooth(x)
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function wrap(angle) return (angle + 180) % 360 - 180 end

-- One step of something that swings around its goal. Returns where it is then, and how fast it moves.
local function swayTo(at, speed, goal, how, dt)
	local steps = clamp(math.ceil(dt * 120), 1, 24) -- small ones, or it would swing the wrong way where pictures come slowly
	local piece, quick = dt / steps, how.quick
	for _ = 1, steps do
		speed += ((goal - at) * quick * quick - speed * 2 * quick * how.calm) * piece
		at += speed * piece
	end
	return at, speed
end
-- How far a leg has to stretch from hips that are pushed to the front, more so to the side
local function reach(foot, pushed) return sqrt((1.35 * foot[1]) ^ 2 + (foot[3] - pushed) ^ 2) end

local function mix(a, b, share)
	local list = {}
	for i, value in a do list[i] = lerp(value, b[i], share) end
	return list
end

-- How many degrees to the right of the north of the world something faces.
local function facing(cframe)
	local look = cframe.LookVector
	return math.deg(math.atan2(look.X, -look.Z))
end

-- acting: that of the hero. character: how they differ from others, see Data.Strolls. After every footfall onStep(place,
-- strength) is called, if it is set.
function Gait.new(acting, character)
	local self = setmetatable({
		acting = acting, scale = acting.scale, character = character, feet = {}, -- stopped: the feet stay where they came down until an act goes on
		way = { 0, 1 }, theta = 0, haste = 1, going = 0, spot = 0, aloft = 0, ready = 0, sink = 0, sinking = 0, braking = nil, first = "rightFoot",
	}, Gait)
	self:_settle()
	for name, side in SIDES do
		self.feet[name] = { name = name, side = side, ankle = acting.legs[name].ankle.at.Position * FLAT, now = { 0, 0, 0, 0, 0 }, before = { 0, 0, 0, 0, 0 }, share = 0, phase = 0 }
	end
	self.feet.leftFoot.other, self.feet.rightFoot.other = self.feet.rightFoot, self.feet.leftFoot
	return self
end

-- Nothing pushes them: into the curve, forwards or back while they get faster or brake, back against the leg that brakes, the arms
-- that go on then, how much they throw themselves into a start, and their coat, which comes to rest and down later than they do.
function Gait:_settle()
	self.swayed, self.swaying = { 0, 0 }, { 0, 0 }
	self.brake, self.halting, self.arms, self.armed, self.eager = 0, 0, 0, 0, 0
	self.coat, self.billows = 0, 0
end

---- Feet

-- The foot has come down. Its spot is where the ankle is while the whole sole lies on the ground.
function Gait:_plant(foot, body, strength, pace)
	local now, scale = foot.now, self.scale
	local front = now[3] - TOE * (1 - cos(rad(max(now[5], 0))))
	local place = body.root * (foot.ankle + v3(now[1], now[2], -front) * scale)
	local level = body.ground(place, body.root.Y)
	foot.down, foot.phase = true, 0
	foot.spot, foot.lift = v3(place.X, level, place.Z), (place.Y - level) / scale
	foot.face = facing(body.root) + now[4]
	if strength and self.onStep then self.onStep(foot.spot, strength, self.braking ~= nil and self.braking.foot == foot and pace.speed > 5) end
end

-- The foot leaves the ground. seconds: about how long it will be in the air.
function Gait:_lift(foot, pace, seconds, dt)
	foot.down, foot.share = false, 0
	foot.from, foot.speed = foot.now, {}
	for i, value in foot.now do foot.speed[i] = (value - foot.before[i]) / dt * seconds end
	local home, now = foot.home, foot.now
	foot.off = { now[1] - home[1] + self.way[1] * pace.behind, now[3] - home[3] + self.way[2] * pace.behind, now[4] - home[4] }
end

function Gait:_stand(foot, body, pace, dt)
	foot.lift *= exp(-35 * dt)
	local place = (body.root:PointToObjectSpace(foot.spot) - foot.ankle) / self.scale
	local home = foot.home
	local left = -((place.X - home[1]) * self.way[1] + (-place.Z - home[3]) * self.way[2]) -- how far it has been left behind
	local roll = pace.moving and pace.toe * smooth((left / max(pace.behind, 0.3) - 0.15) / 0.85) or home[5]
	if self.braking and self.braking.foot == foot then roll = -16 * clamp(pace.speed / 8, 0, 1) end -- on the heel
	local heel = foot.now[5] + (roll - foot.now[5]) * (1 - exp(-40 * dt))
	foot.now = { place.X, place.Y + foot.lift, -place.Z + TOE * (1 - cos(rad(max(heel, 0)))), wrap(foot.face - facing(body.root)), heel }
	return left
end

function Gait:_swing(foot, body, pace, dt, rate)
	foot.share = min(1, foot.share + dt / pace.swing * rate)
	local home, way, off, rows = foot.home, self.way, foot.off, {}
	local ahead = pace.ahead
	if self.braking then ahead = self.braking.foot == foot and 1.5 or -0.3 end
	-- How much higher the ground is where it will come down
	local there = body.root * (foot.ankle + v3(home[1] + way[1] * ahead, 0, -home[3] - way[2] * ahead) * self.scale)
	there += body.velocity * ((1 - foot.share) * pace.swing / rate)
	local rise = (body.ground(there, body.root.Y) - body.root.Y) / self.scale
	for i, at in AT do
		local turn, walk, run, left = SWING.turn[i], SWING.walk[i], SWING.run[i], 1 - DONE[i]
		local along = lerp(walk[1], run[1], pace.running) * pace.behind + lerp(walk[2], run[2], pace.running) * ahead
		rows[i] = {
			at, home[1] + way[1] * along + off[1] * left,
			lerp(lerp(turn[3], walk[3], self.going), run[3], pace.running) * self.character.knees * (1 - 0.3 * self.ready) + rise * RISE[i],
			home[3] + way[2] * along + off[2] * left, home[4] + off[3] * left,
			lerp(lerp(turn[4], walk[4], self.going), run[4], pace.running),
		}
	end
	-- Just before it comes down it already moves back with the ground
	local last, back = rows[#rows], min(pace.speed * pace.swing * 0.14, 0.9)
	rows[#rows + 1] = { 1.2, last[2] - way[1] * back, rise, last[4] - way[2] * back, last[5], 0 }
	local now = Keys.at(foot.from, foot.speed, rows, foot.share)
	local far, most = reach(now, 0), FURTHEST + 0.1 + 0.35 * max(now[2], 0)
	if far > most then now[1], now[3] = now[1] * most / far, now[3] * most / far end
	foot.now = now
end

-- Where the feet belong: under the hips and nearly on one line while they move, and as in the pose the hero stands in otherwise.
-- While the body still turns, the feet get ahead of it.
function Gait:_homes(ahead)
	for name, foot in self.feet do
		local still = self.acting.stance[name][1]
		local home = { still[2], still[3], still[4], still[5], still[6] }
		local inward = min(lerp(0.06, 0.16, self.going) * (2 - self.character.wide), abs(foot.ankle.X) / self.scale - 0.1)
		local moving = { -foot.side * inward, 0, 0, foot.side * OUTWARD, 0 }
		home = mix(home, moving, self.going)
		if abs(ahead) > 1 then
			local rest = foot.ankle / self.scale + v3(home[1], 0, -home[3])
			local place = CFrame.Angles(0, -rad(ahead), 0) * rest - foot.ankle / self.scale
			home[1], home[3], home[4] = place.X, -place.Z, home[4] + ahead
		end
		foot.home = home
	end
end

-- Whether a foot that stands has to go somewhere else, while nobody walks: more than 1 says yes.
function Gait:_astray(foot, lead)
	local now, home = foot.now, foot.home
	local far, turn = sqrt((now[1] - home[1]) ^ 2 + (now[3] - home[3]) ^ 2), abs(wrap(now[4] - home[4]))
	return far / 0.3 + turn / 22 + (lead * foot.side > 0 and 0.3 or 0) -- to the right, the right one goes first
end

function Gait:_walk(body, pace, dt)
	local right, left = self.feet.rightFoot, self.feet.leftFoot
	local duty = pace.duty
	local late = max(dt - 1 / 60, 0) -- where pictures come slowly, a foot leaves before the next one would find it too far behind
	local function phase(foot) return foot.down and min(foot.phase, duty) or duty + (1 - duty) * foot.share end
	local early = (phase(right) - phase(left)) % 1 - 0.5 -- how much the right foot is ahead of its turn
	for _, foot in self.feet do
		foot.before = foot.now
		local rate = self.haste * (1 - 1.2 * early * foot.side)
		if foot.down then
			foot.phase += dt / pace.cycle * rate
			local behind = self:_stand(foot, body, pace, dt)
			local go, away = nil, reach(foot.now, THROW * self.eager) + late * pace.speed
			if self.braking then
				go = away > FURTHEST and (foot.other.down or away > 1.1 * FURTHEST)
			elseif pace.moving then
				local twist = abs(wrap(foot.now[4] - foot.home[4]))
				go = foot.phase + late / pace.cycle >= duty or away > (behind > 0 and 1 or 1.05) * FURTHEST or behind > max(pace.behind * 1.2, 0.5) and foot.other.down
					or twist > TWIST and (twist > 1.4 * TWIST or foot.other.down)
			elseif not self.stopped then
				local far = self:_astray(foot, body.lead)
				go = foot.other.down and far > 1 and far >= self:_astray(foot.other, body.lead)
			end
			if go then self:_lift(foot, pace, pace.swing, dt) end
		else
			self:_swing(foot, body, pace, dt, self.braking and 2.3 or pace.moving and rate or 1)
			if foot.share >= 1 then self:_plant(foot, body, clamp(pace.speed / RUN, 0.12, 1), pace) end
		end
	end
	-- The phase that the rest of the body goes along with: 0 is when the right foot comes down
	local goal = phase(right) - ((phase(right) - phase(left)) % 1 - 0.5) / 2
	self.theta = (self.theta + dt / pace.cycle * self.haste) % 1
	self.theta += ((goal - self.theta + 0.5) % 1 - 0.5) * (1 - exp(-14 * dt))
end

---- In the air

function Gait:_fly(body, pace, dt)
	if not self.flying then
		self.flying, self.braking = true, nil
		local right, left = self.feet.rightFoot, self.feet.leftFoot
		local ahead = right.now[3] > left.now[3]
		if right.down ~= left.down then ahead = left.down end -- the one that swings already
		self.first = ahead and "rightFoot" or "leftFoot"
	end
	-- Each pose has about a third of the time: up, over the top, and the feet reach for the ground before it is there
	local rising, near = smooth((body.fall - 8) / 14), body.fall < 0 and smooth((0.25 - body.height / max(-body.fall, 1)) / 0.11) or 0
	local function pose(part) return mix(mix(LEAP[2][part], LEAP[1][part], rising), LEAP[3][part], near) end
	local spread, leap = lerp(0.45, 1, min(pace.speed / 12, 1)), self.character.leap -- how far the legs are apart
	for name, foot in self.feet do
		local goal = pose(name == self.first and "first" or "second")
		goal[1] *= foot.side
		goal[4] *= foot.side
		goal[2] *= lerp(0.8, 1, spread) * leap
		goal[3] *= spread * leap
		goal[5] *= min(1, 0.4 + 0.6 * leap)
		foot.before, foot.down = foot.now, false
		foot.now = mix(foot.now, goal, 1 - exp(-(near > 0 and 28 or 30) * dt))
	end
	self.pose = pose
end

-- Down again: from a run they go right on with the leg that is in front.
function Gait:_land(body, pace, dt)
	self.flying = false
	local hard = clamp(-self.fell / 50, 0.3, 1)
	self.sinking += (pace.speed > 6 and 14 or 27) * hard
	local first = self.feet[self.first]
	self:_plant(first, body, 0.6 + 0.4 * hard, pace)
	if pace.speed > 6 then
		self:_lift(first.other, pace, pace.swing, dt)
		first.other.share, self.haste = 0.15, 1.2
	else
		self:_plant(first.other, body)
		self.stopped = true
	end
	if self.onLand then self.onLand(body.root.Position, hard) end
end

---- The rest of the body

-- Everything above the feet, for how fast they are and where in a step.
function Gait:_carry(body, pace)
	local character, running, theta = self.character, pace.running, self.theta
	local walk, run = STYLES.walk, STYLES.run
	local function get(key) return lerp(walk[key], run[key], running) end
	local swing, stands = cos(ROUND * theta), cos(ROUND * (theta - pace.duty / 2)) -- 1: the right foot is in front, and they stand on it
	local lead, brake, arms, eager, sink, ready = clamp(body.lead, -100, 100), self.brake, self.arms, self.eager, self.sink, self.ready
	local side, on = self.swayed[1], self.swayed[2] -- into the curve, and forwards or backwards while they get faster or brake
	local values = {
		body = { 0, 0, 0, 0, 0, 0 },
		hips = {
			get("sway") * stands, -get("low") + get("bounce") * character.bounce * cos(2 * ROUND * (theta - pace.duty / 2)), 0,
			-get("turn") * swing, get("lean") * character.lean, -get("drop") * stands,
		},
		chest = { (get("turn") + get("shoulders") * character.shoulders) * cos(ROUND * (theta - 0.02)), get("bow") * character.lean, get("drop") * 1.3 * stands },
		head = { 0, get("nod"), 0 },
	}
	local back, front, between = mix(walk.back, run.back, running), mix(walk.front, run.front, running), mix(walk.between, run.between, running)
	for name, way in { left = 1, right = -1 } do
		local share = 0.5 + 0.5 * way * cos(ROUND * (theta - 0.04)) -- the left hand is in front together with the right foot
		share = 0.5 + (share - 0.5) * character.arms
		local hand = mix(back, front, share)
		for i, value in hand do hand[i] = value + between[i] * 4 * share * (1 - share) end
		values[name] = hand
	end

	-- While they stand or turn around on the spot it is the pose they stand in
	for channel, row in values do
		local still = self.acting.stance[channel]
		still = still and still[1]
		for i, value in row do row[i] = lerp(still and still[i + 1] or 0, value, self.going) end
	end

	-- In the air
	if self.aloft > 0 and self.pose then
		local share, way = smooth(self.aloft), self.first == "rightFoot" and 1 or -1
		for channel, turned in MIRRORED do
			local goal = self.pose(channel)
			for _, i in turned do goal[i] *= way end
			values[channel] = mix(values[channel], goal, share)
		end
		values.left = mix(values.left, self.pose(way > 0 and "far" or "near"), share)
		values.right = mix(values.right, self.pose(way > 0 and "near" or "far"), share)
	end

	-- What their speed does to them: curves, starts and stops, and the weight that comes down with a leap. The head is there
	-- first when they turn, then the shoulders, and the hips are last
	local hips, chest, head = values.hips, values.chest, values.head
	hips[1] += math.tan(rad(side)) * 2.3
	hips[2] -= sink + 0.34 * max(brake, 0) + 0.16 * eager + lerp(0.42, 0.26, running) * ready
	hips[3] += THROW * eager - 0.34 * brake
	hips[5] += on * 0.55 + 14 * sink - 13 * brake + 8 * ready
	hips[6] += side
	chest[1] += lead * 0.3
	chest[2] += on * 0.55 + 20 * sink - 4 * brake + 9 * ready
	head[1] += lead * 0.62
	head[2] += 12 * brake - 0.45 * max(on, 0) - 6 * sink - 12 * ready
	head[3] -= side * 0.4
	for name, way in { left = 1, right = -1 } do
		local inFront = (self.first == "rightFoot" and way or -way) > 0 and 1 or 0.35 -- a hand goes to the ground with the weight
		local hand = mix(values[name], READY, 0.9 * ready)
		if eager > 0.01 then hand = mix(hand, self.starts == way and THROWN.front or THROWN.back, 0.85 * eager * (1 - self.going)) end
		hand[1] += 0.2 * arms + 0.1 * sink
		hand[2] += 0.3 * arms * clamp(-2 * hand[2], 0, 1) - 0.1 * sink * inFront -- one that is up in front already doesn't stretch
		hand[3] += 0.45 * arms * clamp((0.75 - hand[3]) / 0.6, 0, 1) + 0.45 * sink * inFront
		values[name] = hand
	end
	for name, foot in self.feet do values[name] = foot.now end
	return values
end

---- All of it

-- Begins to move out of the pose that the hero is in.
function Gait:begin(body)
	local shown = self.acting.shown
	self.theta, self.haste, self.going, self.spot, self.braking, self.flying, self.aloft, self.ready = 0, 2.3, 0, 1, nil, false, 0, 0
	self.fresh, self.stopped = true, nil
	self:_settle()
	for name, foot in self.feet do
		foot.now, foot.before = table.clone(shown[name]), table.clone(shown[name])
		foot.phase = 0
	end
	self:_homes(0)
	for _, foot in self.feet do self:_plant(foot, body) end
	-- The foot that is further behind will go first, and the other hand is thrown to the front with it
	self.starts = self.feet.rightFoot.now[3] < self.feet.leftFoot.now[3] and 1 or -1
end

-- One frame. body: { root = where the body will be in the next picture, on the ground and facing the way the hips do, velocity = how
-- fast that moves, push = how that changes, wish = how fast and where to the player wants to go, lead = how many degrees to the right they
-- still have to turn, ready = whether they are about to leap, air = whether they are in the air, height = how high, fall = how
-- fast upwards, ground(place, height) = how high the ground is there for somebody at that height }. Returns the values of all
-- channels, how lively they stand while they move (0 to 1), and whether they have come to rest, so that an act can go on.
function Gait:step(dt, body)
	dt = max(dt, 1 / 500)
	local moved = body.root:VectorToObjectSpace(body.velocity) / self.scale
	local speed = sqrt(moved.X * moved.X + moved.Z * moved.Z)
	if speed > 0.4 and not self.braking then self.way = { moved.X / speed, -moved.Z / speed } end
	local aim = body.root:VectorToObjectSpace(body.wish) / self.scale
	local wish = aim.Magnitude

	local running, slow = clamp((speed - WALK) / (RUN - WALK), 0, 1), 1 - min(speed / WALK, 1)
	local moving = speed > MOVING
	self.going += ((moving and smooth(speed / 3.5) or 0) - self.going) * (1 - exp(-13 * dt))
	local pace = { speed = speed, running = running, moving = moving }
	pace.cycle = (lerp(0.92, 0.52, running ^ 0.7) + 0.35 * slow) / self.character.cadence
	pace.duty = lerp(0.62, 0.21, running ^ 0.55) + 0.08 * slow
	pace.swing = lerp(TURN, pace.cycle * (1 - pace.duty), self.going)
	pace.toe = lerp(38, 44, running)
	local contact = speed * pace.duty * pace.cycle
	pace.ahead = contact * lerp(0.46, 0.36, running)
	pace.behind = min(contact - pace.ahead, FURTHEST - 0.1)

	local turns = not moving and wish < MOVING and 1 or 0 -- on the spot
	self.spot += (turns - self.spot) * (1 - exp(-(turns > 0 and 30 or 14) * dt))
	self:_homes(clamp(body.lead, -LIMIT, LIMIT) * self.spot)
	if self.fresh and moving then -- the foot that is further behind goes first
		self.fresh = false
		local right, left = self.feet.rightFoot, self.feet.leftFoot
		local ahead = (right.now[1] - left.now[1]) * self.way[1] + (right.now[3] - left.now[3]) * self.way[2]
		local last = ahead > 0 and left or right
		last.phase, last.other.phase = pace.duty, max(0, pace.duty - 0.5)
		self.theta = last == right and pace.duty or (pace.duty + 0.5) % 1
	end
	self.haste = 1 + (self.haste - 1) * exp(-3.5 * dt)

	-- Whoever stops out of a run puts a foot in front of them and leans back against it
	if self.braking then
		self.braking.time += dt
		local foot = self.braking.foot
		if wish > 5 and self.braking.time > 0.05 then
			self.braking = nil
		elseif foot.down and foot.other.down and speed < 1 and self.braking.time > 0.17 then
			self.braking = nil
			self.stopped = true
		end
	elseif speed > 9 and wish < speed * 0.3 and not body.air then
		local right, left = self.feet.rightFoot, self.feet.leftFoot
		local foot = right.now[3] > left.now[3] and right or left
		if right.down ~= left.down then foot = right.down and left or right elseif not right.down then foot = right.share > left.share and right or left end
		self.braking = { foot = foot, time = 0 }
	end
	-- The body leans back against that leg, and swings to the front and past the middle again when it stands. The arms come after it
	self.brake, self.halting = swayTo(self.brake, self.halting, self.braking and 1 or 0, self.braking and HALT or AFTER, dt)
	self.arms, self.armed = swayTo(self.arms, self.armed, self.braking and 1 or 0, AFTER, dt)
	self.coat, self.billows = swayTo(self.coat, self.billows, self.braking and 1 or body.air and clamp(-body.fall / 36, -0.4, 1) or 0, AFTER, dt)
	-- Whoever sets off throws their weight to where they want to go before the feet carry them there
	local eager = (body.air or body.ready or self.braking) and 0 or clamp((wish - 1.1 * speed) / max(wish, 7), 0, 1)
	self.eager += (eager - self.eager) * (1 - exp(-(eager > self.eager and 45 or 8) * dt))

	if body.air then
		self:_fly(body, pace, dt)
		self.fell = body.fall
	else
		if self.flying then self:_land(body, pace, dt) end
		self:_walk(body, pace, dt)
	end
	self.aloft = clamp(self.aloft + (body.air and dt or -dt) / 0.09, 0, 1)
	self.ready += ((body.ready and 1 or 0) - self.ready) * (1 - exp(-(body.ready and 45 or 13) * dt))

	-- The weight on the knees swings back up, and the body leans against what pushes it
	local steps = clamp(math.round(dt * 60), 1, 12) -- small ones, or it would swing the wrong way where pictures come slowly
	for _ = 1, steps do
		self.sinking += (-self.sink * 14 * 14 - self.sinking * 2 * 14 * 0.8) * min(dt / steps, 1 / 40)
		self.sink = clamp(self.sink + self.sinking * min(dt / steps, 1 / 40), -0.12, 0.85)
	end
	local push = body.root:VectorToObjectSpace(body.push)
	local throw = wish > 0.1 and eager / wish or 0
	local goals = { clamp(push.X * 0.15 + 6 * aim.X * throw, -15, 15), clamp(-push.Z * 0.09, -13, 9) - 17 * aim.Z * throw }
	for i, how in { SWAY, LEAN } do self.swayed[i], self.swaying[i] = swayTo(self.swayed[i], self.swaying[i], goals[i], how, dt) end

	local still = not body.air and not body.ready and not self.braking and speed < 0.6 and wish < 0.6 and abs(body.lead) < 3 and self.sink < 0.1
		and abs(self.brake) < 0.12 and abs(self.arms) < 0.2 and abs(self.coat) < 0.2 and abs(self.swayed[2]) < 2.5
	for _, foot in self.feet do still = still and foot.down and (self.stopped or self:_astray(foot, 0) < 1) end
	if moving or abs(body.lead) > 20 then self.stopped = nil end
	return self:_carry(body, pace), lerp(1, 0.2, self.going), still
end

return Gait
