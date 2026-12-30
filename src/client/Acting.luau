-- Moves a hero's body by numbers instead of a recorded clip. An act has channels, such as the hips or the left hand, and each
-- of them has key poses that the body flows through (see Keys). Arms and legs are worked out from where the hands and the
-- feet should be, so feet stay on the ground while everything above them moves. Life adds what no key says: breathing, weight,
-- and that nothing stops dead. Data.Acts explains the numbers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Acts = require(ReplicatedStorage.Shared.Data.Acts)
local Keys = require(script.Parent.Keys)
local Life = require(script.Parent.Life)
local Limbs = require(script.Parent.Limbs)

local Acting = {}
Acting.__index = Acting

local rad, sin, cos, exp, abs, sqrt, min, max, clamp = math.rad, math.sin, math.cos, math.exp, math.abs, math.sqrt, math.min, math.max, math.clamp
local v3, cf, turnAround = Vector3.new, CFrame.new, CFrame.fromAxisAngle
local turned, arc, turnBone, square, bend = Limbs.turned, Limbs.arc, Limbs.turnBone, Limbs.square, Limbs.bend
local up, down, front, back = Vector3.yAxis, -Vector3.yAxis, -Vector3.zAxis, Vector3.zAxis

local HIP_HEIGHT = 2.9 -- in studs, of the body that distances in Data.Acts are meant for. Other bodies scale them
local TOE, HEEL = 0.62, 0.3 -- from the ankle to the ball of the foot and to the heel, in studs
local WAIST, SPINE = 0.42, 0.74 -- shares of the turn of the chest that the lower joints of the back have already made
local WRIST = 35 -- degrees that a wrist bends at most, to point a weapon somewhere
-- Degrees per second that a hand rolls, an elbow swings, and an arm swings from the shoulder at most. There are poses near
-- which they would turn over at once
local ROLL, SWING, ARC = 1500, 1100, 1900
local OVER = v3(0.6, 0.7, 0.2) -- right, up, front: where a weapon passes on its way to the opposite direction
local ROUND = { body = { 4, 5, 6 }, weapon = { 2 }, orb = { 4 } } -- numbers that can go around in a circle
local FIRST = 0.12 -- seconds from the end of the act with which they step up to the first of their fidgets
-- A blow starts in the feet and the hips and gets to the hand last. So many seconds are the others ahead of their keys
local AHEAD = { leftFoot = 0.05, rightFoot = 0.05, hips = 0.055, chest = 0.03, head = 0.015 }
-- On the way back to standing, some parts of the body are there before others
local RETURN = { hips = 0.9, head = 0.7, left = 1.15, right = 1.05, blade = 1.15 }
local STRIDE, LIFT = 0.12, 0.24 -- in studs: a foot that has to get further than this steps there, and how high it is lifted at most
local ALONG = 0.12 -- how much the head goes along with the chest. For the rest the eyes stay where they are
-- After a blow nobody freezes in the last pose: from so many seconds after it, within so many more, they get this far back
-- towards how they stand. Acts with a sway of their own keep their pose
local AFTER, SLOWLY, EASED = 0.16, 0.9, { hips = 0.36, chest = 0.34, head = 0.4, left = 0.3, right = 0.24, blade = 0.2 }
local MELT = 13 -- how soon a pose turns into the first one of a guide
local EYES, WIDEST, LOWEST, HIGHEST = 5.5, 78, 32, -38 -- studs above the ground, and degrees that they look aside, down and up at most
local NECK = 54 -- how many degrees the head turns at most, seen from the chest: further, and one sees nothing but hair from the front
local SOLES = { leftFoot = true, rightFoot = true }

---- Turning bones

local LEG, KNEE = down, front -- a knee points to the front when the leg reaches down

-- The turn that brings two directions, at a right angle to each other, to two others.
local function turnBoth(a, b, toA, toB)
	return CFrame.fromMatrix(Vector3.zero, toA, toB, toA:Cross(toB)) * CFrame.fromMatrix(Vector3.zero, a, b, a:Cross(b)):Inverse()
end

local function angleBetween(a, b) return math.acos(clamp(a:Dot(b), -1, 1)) end

-- A turn that follows another one, by at most so many radians.
local function follow(last, turn, most)
	if not last then return turn end
	local _, angle = (last:Inverse() * turn):ToAxisAngle()
	angle = min(abs(angle), 2 * math.pi - abs(angle))
	return angle > most and last:Lerp(turn, most / angle) or turn
end

-- The same for a direction. Between opposite ones it goes around an axis.
local function followWay(last, way, most, axis)
	if not last then return way end
	local angle = angleBetween(last, way)
	if angle <= most then return way end
	local across = last:Cross(way)
	return turnAround(across.Magnitude > 0.05 and across.Unit or square(axis, last, up), most) * last
end

-- How far a turn goes around an axis, whatever else it does.
local function around(turn, axis)
	local way, angle = turn:ToAxisAngle()
	return 2 * math.atan2(way:Dot(axis) * sin(angle / 2), cos(angle / 2))
end

---- Measuring a body

-- Everything is measured from the spot on the ground between the feet, in the pose the model was made in. The stance is the
-- act the hero stands in between others. onCue, if it is set, gets the cues of every act at their time. With guide(dt) somebody
-- else moves the body: whenever that returns the values of channels, they count instead of the act (see Gait), and the second
-- thing it returns is how much they sway. watch, if it is set, is a place seen from the spot that they look at. reaches.left and
-- reaches.right are places that a fist gets to, however the body moves: { at = seen from the spot, share = 0 to 1 of the way }.
-- flutter, if it is set, is how many degrees the wind turns the hem of a coat at the leftFoot and at the rightFoot.
function Acting.new(model, stance)
	local joints = {}
	for _, item in model:GetDescendants() do
		if item:IsA("AnimationConstraint") or item:IsA("Bone") then joints[item.Name] = item end
	end
	local function joint(name, base, noBone) -- base: the place of what it hangs on
		local item = joints[name]
		if item:IsA("Bone") then return { item = item, inside = item.CFrame, at = base * item.CFrame, after = CFrame.identity }, base * item.CFrame end
		local before, after = item.Attachment0.CFrame, item.Attachment1.CFrame:Inverse()
		return { item = item, inside = before, at = base * before, after = after }, base * before * after
	end
	local self = setmetatable({
		pose = {}, values = {}, speeds = {}, keys = {}, sway = 0, phase = math.random() * 100, arms = {}, legs = {}, away = Vector3.zero, life = Life.new(), collar = 0,
		gaze = { 0, 0, 0 }, -- degrees to the right and down to what they watch, and how much they look there
	}, Acting)
	local lower, upper, spine, chest
	self.root, lower = joint("Root", model:GetPivot():ToObjectSpace(model.HumanoidRootPart.CFrame))
	self.lower = lower
	self.waist, upper = joint("Waist", lower)
	self.spine, spine = joint("Spine", upper)
	self.chest, chest = joint("Chest", spine)
	self.neck = joint("Neck", chest)
	for out, side in { [-1] = "Left", [1] = "Right" } do
		local arm = { out = out, name = string.lower(side) }
		local base
		local lowerArm, hand
		arm.collar, base = joint(side .. "Clavicle", chest)
		arm.shoulder, base = joint(side .. "Shoulder", base)
		arm.elbow, lowerArm = joint(side .. "Elbow", base)
		arm.wrist, hand = joint(side .. "Wrist", lowerArm)
		local first, second = arm.elbow.at.Position - arm.shoulder.at.Position, arm.wrist.at.Position - arm.elbow.at.Position
		arm.first, arm.second, arm.a, arm.b = first.Unit, second.Unit, first.Magnitude, second.Magnitude
		arm.thumb = arm.second:Cross(front).Unit -- turns the hand towards its thumb
		arm.palm = arm.second:Cross((v3(-out, -1, 0) - arm.second * v3(-out, -1, 0):Dot(arm.second)).Unit).Unit -- and towards its palm
		self.arms[arm.name] = arm

		-- What the arm holds: a weapon that points somewhere, or a shield that faces somewhere
		local weapon = model:FindFirstChild("Weapon")
		local weld = weapon and weapon:FindFirstChildOfClass("Weld")
		local place = weld and weld.C0 * weld.C1:Inverse()
		arm.grip = hand * model[side .. "Hand"][side .. "GripAttachment"].Position - arm.wrist.at.Position -- of the fist, from the wrist
		arm.fist = square(front, arm.second, back) -- where a pole in the fist points, towards the thumb
		if weld and weld.Part0.Name == "RightHand" and side == "Right" then
			arm.points = (hand * place):VectorToWorldSpace((weapon.Tip.Position - weapon.Base.Position).Unit)
			arm.fist = square(arm.points, arm.second, front)
			arm.hand, arm.lies = hand, (hand * place).Rotation
		elseif weld and weld.Part0.Name == "LeftLowerArm" and side == "Left" then
			arm.faces = (lowerArm * place).LookVector
			if arm.faces:Dot((lowerArm * place).Position - arm.elbow.at.Position) < 0 then arm.faces = -arm.faces end -- away from the arm
			arm.rim = weapon.Size.Y
		end

		local leg = { out = out, name = string.lower(side) .. "Foot" }
		leg.hip, base = joint(side .. "Hip", lower)
		leg.knee, base = joint(side .. "Knee", base)
		leg.ankle = joint(side .. "Ankle", base)
		first, second = leg.knee.at.Position - leg.hip.at.Position, leg.ankle.at.Position - leg.knee.at.Position
		leg.first, leg.second, leg.a, leg.b = first.Unit, second.Unit, first.Magnitude, second.Magnitude
		self.legs[leg.name] = leg
	end
	self.middle = (self.legs.leftFoot.hip.at.Position + self.legs.rightFoot.hip.at.Position) / 2
	self.scale = self.middle.Y / HIP_HEIGHT
	self.stance = stance
	return self
end

---- Playing

-- The key poses of a weapon's direction. Two that are nearly opposite get another one in between, or it would go right
-- through the hand.
local function goAround(from, rows)
	local list, last, before = {}, v3(from[1], from[2], from[3]), 0
	for _, row in rows do
		local this = v3(row[2], row[3], row[4])
		if this.Magnitude > 0.01 then this = this.Unit end
		if last.Magnitude > 0.01 and row[1] > before and last.Unit:Dot(this) < -0.3 then
			local middle = (last.Unit + this + OVER).Unit
			table.insert(list, { (before + row[1]) / 2, middle.X, middle.Y, middle.Z })
		end
		table.insert(list, { row[1], this.X, this.Y, this.Z })
		last, before = this, row[1]
	end
	return list
end

-- What the channel plant is for whoever holds their staff in the air: nearly the same, so that it goes straight up and down
function Acting:_lifted()
	local standing = self.stance.plant and self.stance.plant[1]
	return standing and { 0, standing[3], standing[4] } or Acts.zero.plant
end

-- Starts an act. If the body was moved by something else until now, or by nothing at all, it begins in the first pose of every channel.
function Acting:play(act, fresh)
	fresh = fresh or not next(self.values)
	self.act, self.began, self.due = act, os.clock(), {}
	if not fresh then -- after a whole turn everything is where it was
		for channel, list in ROUND do
			local values = self.values[channel]
			for _, i in list do values[i] = (values[i] + 180) % 360 - 180 end
		end
	end
	for channel, still in Acts.still do
		local keys = act[channel]
		if channel == "plant" and not keys and (act.right or act.blade) then keys = { { fresh and 0 or 0.2, table.unpack(self:_lifted()) } } end
		local first = keys and keys[1] or self.stance[channel] and self.stance[channel][1] or still
		if fresh or not self.values[channel] then
			self.values[channel], self.speeds[channel] = table.move(first, 2, #first, 1, {}), table.clone(Acts.zero[channel])
		end
		self.keys[channel] = { from = self.values[channel], speed = self.speeds[channel], rows = keys or { Acts.at(first, act.settle or 0.3) } }
	end
	if fresh then
		for _, arm in self.arms do arm.lowerWas, arm.handWas, arm.poleWas, arm.wayWas = nil end
		self.life:clear()
	end
	if act.hit then self.life:exert() end
	self.keys.blade.rows = goAround(self.keys.blade.from, self.keys.blade.rows)
end

-- Back to standing, within some seconds.
function Acting:rest(seconds)
	self:play(self.stance, seconds == 0)
	self.act = nil
	local turned = self.asked and self.stance.turned or {}
	local function goal(channel, time)
		local rows = turned[channel] or self.stance[channel]
		return Acts.at(rows and rows[1] or Acts.still[channel], max(time, 0.05))
	end
	for channel, keys in self.keys do keys.rows = { goal(channel, seconds * (RETURN[channel] or 1)) } end
	-- One foot after the other, and first the one that has the longer way
	local function far(channel)
		local from, to = self.keys[channel].from, self.keys[channel].rows[1]
		return sqrt((from[1] - to[2]) ^ 2 + (from[3] - to[4]) ^ 2)
	end
	local first, second = "leftFoot", "rightFoot"
	if far(second) > far(first) then first, second = second, first end
	if far(second) > STRIDE and seconds > 0.2 then
		self.keys[first].rows = { goal(first, seconds * 0.55) }
		self.keys[second].rows = { { seconds * 0.42, table.unpack(self.keys[second].from) }, goal(second, seconds) }
	end
	self.keys.blade.rows = goAround(self.keys.blade.from, self.keys.blade.rows)
	local often, soon = self.stance.often, self.stance.soon -- seconds until they do something else: always so many, or for those who have nothing to do about so many
	local wait = seconds + (often or soon and soon * (1 + 0.8 * math.random()) or 4 + math.random() * 6)
	if self.asked then -- it is their turn: they do something as soon as they have stepped up, and then never wait as long as the others
		self.asked += 1
		local turns, busy = self.stance.turns, self.stance.busy
		wait = self.asked == 1 and FIRST or seconds + (busy or turns and turns.after or often or 2.6 + 2.4 * math.random())
	end
	self.wait = os.clock() + wait
end

-- Stands still for some seconds in the middle of an act, which goes on after that.
function Acting:stop(seconds)
	self.began += seconds
	self.still = os.clock() + seconds
end

-- Begins some seconds later in the act that has just begun, without what would have happened until then.
function Acting:skip(seconds)
	self.began -= seconds
	for _, cue in self.act.cues or {} do
		if cue[1] < seconds then self.due[cue] = math.huge end
	end
end

-- Their turn begins, or it is over.
function Acting:onTurn(on)
	self.asked = on and (self.act and 0 or 1) or nil -- how often they have come to rest since it began
	if on and not self.act then self.wait = os.clock() + FIRST end
end

-- Something happens that they watch: it will take a while until they are bored again.
function Acting:wake()
	if self.wait then self.wait = max(self.wait, os.clock() + 2 + self.phase % 3) end
end

-- Whether the hero has stood around for so long that they should do something: one of their fidgets.
function Acting:bored() return not self.act and self.stance.fidgets and self.wait and os.clock() > self.wait end

-- A foot that gets to another place on the ground doesn't slide there: it is lifted, its heel first. from, to: the two poses,
-- share: how much of the way is done, seconds: how long all of it takes. Returns how high it is lifted.
local function step(pose, from, to, share, seconds)
	local way = sqrt((to[1] - from[1]) ^ 2 + (to[3] - from[3]) ^ 2)
	local flat = 1 - clamp(max(from[2], to[2]) * 8, 0, 1) -- poses in the air say themselves how high it is
	local high = clamp((way - STRIDE) * 0.34, 0, LIFT) * flat * clamp(seconds * 5 - 0.2, 0, 1)
	if high <= 0 or share >= 1 then return 0 end
	local lifted = high * sin(share * math.pi)
	pose[2] += lifted
	pose[5] += high / LIFT * max(26 * sin(share * 2 * math.pi), -7)
	return lifted
end

-- One frame. Afterwards pose holds the transform of every joint; that of the root is seen from the spot.
function Acting:step(dt)
	local now = os.clock()
	if self.still then
		if now < self.still then return end
		self.still = nil
	end
	if self.guide then
		local given, alive = self.guide(dt)
		if given then
			given.plant = given.plant or self:_lifted()
			return self:_follow(given, alive, dt, now)
		end
		self.melting = nil
	end
	for _, cue in self.act and self.act.cues or {} do
		local due = self.due[cue] or cue[1]
		if now - self.began < due then continue end
		self.due[cue] = cue.every and due + cue.every <= (cue.till or math.huge) and due + cue.every or math.huge
		if self.onCue then self.onCue(cue) end
	end
	local values, time = {}, now - self.began
	local early, lifted = clamp(time / 0.15, 0, 1), 0
	early *= early * (3 - 2 * early) -- not from the first moment, or the body would jump
	local act = self.act
	local calm = act and act.hit and not act.sway and clamp((time - act.hit - AFTER) / SLOWLY, 0, 1) or 0
	for channel, keys in self.keys do
		local pose, change, _, k, share = Keys.at(keys.from, keys.speed, keys.rows, time + (AHEAD[channel] or 0) * early)
		if calm > 0 and EASED[channel] then
			local standing = self.stance[channel] and self.stance[channel][1] or Acts.still[channel]
			local back = EASED[channel] * calm * calm * (3 - 2 * calm)
			for i, value in pose do pose[i] += (standing[i + 1] - value) * back end
		end
		self.values[channel], self.speeds[channel] = pose, change
		values[channel] = table.clone(pose)
		self.life:give(channel, values[channel], change, dt)
		if channel == "leftFoot" or channel == "rightFoot" then
			local from = k > 1 and table.move(keys.rows[k - 1], 2, 6, 1, {}) or keys.from
			local seconds = keys.rows[k][1] - (k > 1 and keys.rows[k - 1][1] or 0)
			lifted += step(values[channel], from, table.move(keys.rows[k], 2, 6, 1, {}), share, seconds) * (channel == "leftFoot" and 1 or -1)
		end
	end
	values.hips[1] += lifted * 0.5 -- over the foot that stays on the ground
	self:_show(values, not act and 1 or act.sway or calm > 0 and 0.7 or 0.25, dt, now)
end

-- One frame of what a guide wants. The pose from before melts into it, but feet are where it says at once: it knows where they were.
function Acting:_follow(given, alive, dt, now)
	local melting, values = self.melting or {}, {}
	self.melting = melting
	for channel, before in self.values do
		local goal = given[channel] or before
		local pose, change = table.clone(goal), {}
		if not SOLES[channel] and given[channel] then
			if not melting[channel] then
				local away = {}
				for i, value in goal do away[i] = before[i] - value end
				melting[channel] = { away, table.clone(self.speeds[channel]) }
			end
			local away, speed = melting[channel][1], melting[channel][2]
			local fade = exp(-MELT * dt)
			for i, value in goal do
				local push = (speed[i] + MELT * away[i]) * dt
				away[i], speed[i] = (away[i] + push) * fade, (speed[i] - MELT * push) * fade
				pose[i] = value + away[i]
			end
		end
		for i, value in pose do change[i] = (value - before[i]) / dt end
		self.values[channel], self.speeds[channel] = pose, change
		values[channel] = table.clone(pose)
		self.life:give(channel, values[channel], change, dt)
	end
	self:_show(values, alive, dt, now)
end

-- Turns the head to what they watch, and the chest a bit with it. What is too far aside for the neck, the chest does.
function Acting:_look(values, dt)
	local gaze, watch = self.gaze, self.watch
	gaze[3] += ((watch and 1 or 0) - gaze[3]) * (1 - exp(-dt * 6))
	if gaze[3] < 0.01 then return end
	if watch then
		local way = watch - up * EYES * self.scale
		local turn, lean = math.deg(math.atan2(way.X, -way.Z)), -math.deg(math.atan2(way.Y, sqrt(way.X * way.X + way.Z * way.Z)))
		local follow = 1 - exp(-dt * 7)
		gaze[1] += (clamp(turn, -WIDEST, WIDEST) - gaze[1]) * follow
		gaze[2] += (clamp(lean, HIGHEST, LOWEST) - gaze[2]) * follow
	end
	local head, chest = values.head, values.chest
	local front = values.hips[4] + chest[1] + gaze[1] * 0.22
	local turn = clamp(gaze[1], front - NECK, front + NECK)
	head[1] += (turn - head[1]) * gaze[3]
	head[2] += (gaze[2] - head[2]) * gaze[3]
	chest[1] += (gaze[1] * 0.22 + (gaze[1] - turn) * 0.4) * gaze[3]
end

-- Shows a pose, with everything that no key says.
function Acting:_show(values, alive, dt, now)
	self.sway += (alive - self.sway) * (1 - exp(-dt * 2.5))
	self.collar = self.life:stand(values, self.sway, dt, now, self.stance, self.act and self.act.beat, self.act ~= nil)
	self:_look(values, dt)
	self.weapon, self.orb = values.weapon, values.orb
	self.away = v3(values.body[1], values.body[2], -values.body[3]) * self.scale -- from the spot
	self.roll, self.swing, self.arc = rad(ROLL) * dt, rad(SWING) * dt, rad(ARC) * dt
	self.shown = values
	self:_solve(values)
end

---- From numbers to joints

-- Turns a joint: what hangs on it gets a turn (from its pose at rest, seen from the spot). Returns the joint's place and that
-- of what hangs on it.
function Acting:_turn(joint, base, turn)
	local place = base * joint.inside
	local transform = place.Rotation:Inverse() * turn * joint.at.Rotation
	self.pose[joint.item] = transform
	return place, place * transform * joint.after
end


-- Moves an arm. hold: a place on the weapon of the other hand that this one reaches for: { share, at, points }. Returns where
-- a weapon in this hand is, and where it points.
function Acting:_arm(arm, values, chest, chestTurn, hold)
	local hand, out = values[arm.name], arm.out
	local goal = v3(hand[1] * out, hand[2], -hand[3])
	local far = max(goal.Magnitude, 0.05)
	local way = goal / far
	-- The collarbone goes along when the arm reaches up or to the front
	local raised, forward = clamp(way.Y + 0.15, -0.2, 1) * 17 * min(far, 1), clamp(-way.Z, -0.5, 1) * 8 * min(far, 1)
	local _, base = self:_turn(arm.collar, chest, chestTurn * CFrame.Angles(0, rad(forward) * out, rad(raised + self.collar) * out))
	local shoulder = (base * arm.shoulder.inside).Position
	local target = shoulder + chestTurn * way * far * (arm.a + arm.b)
	local reached, stands = self.reaches and self.reaches[arm.name], arm.points and self.act and self.act.stands
	if stands then reached = { at = v3(stands[1], stands[2], -stands[3]) * self.scale, share = min((os.clock() - self.began) / 0.3, 1) } end
	arm.stands = arm.faces and values.stuck[1] > 0.001 and self:_planted(values.stuck) or nil
	if arm.stands and values.stuck[8] > 0.001 then reached = { at = arm.stands * v3(self.planted[9], arm.rim + self.planted[10], 0), share = min(values.stuck[8], 1) } end
	if reached then target = target:Lerp(reached.at - (arm.handWas or CFrame.identity) * arm.grip, reached.share) end

	-- The turns of the upper arm, the lower arm and the hand for a place of the wrist
	local wrist, first, second, hinge, side, pole
	local function reach(place)
		local to = chestTurn:Inverse() * (place - shoulder)
		way = followWay(arm.wayWas, to.Unit, self.arc, up)
		pole = turnAround(way, -rad(hand[4]) * out) * Limbs.elbow(out, way) -- where the elbow points
		if arm.wayWas then pole = followWay(arc(arm.wayWas, way) * arm.poleWas, pole, self.swing, way) end
		local elbow
		elbow, wrist, hinge = bend(shoulder, shoulder + chestTurn * way * to.Magnitude, arm.a, arm.b, chestTurn * pole)
		first, second = (elbow - shoulder).Unit, (wrist - elbow).Unit
		side = hinge:Cross(second)
		return turnBone(arm.second, back, second, hinge)
	end
	local lower = reach(target)
	local handTurn
	if hold then -- a fist around the pole, square to it, or as nearly as the wrist can
		local fist
		for _ = 1, 3 do
			local along = square(second, hold.points, side)
			local away = angleBetween(along, second)
			if away > rad(WRIST) then along = turnAround(along:Cross(second).Unit, away - rad(WRIST)) * along end
			fist = turnBoth(arm.second, arm.fist, along, square(hold.points, along, side))
			lower = reach(target:Lerp(hold.at - fist * arm.grip, hold.share))
		end
		handTurn = fist
	end
	arm.wayWas, arm.poleWas = way, pole
	local own = lower * turnAround(arm.second, rad(hand[5]) * out) * turnAround(arm.palm, rad(hand[6])) * turnAround(arm.thumb, rad(hand[7]))
	handTurn = hold and own:Lerp(handTurn, hold.share) or own

	local blade = arm.points and v3(values.blade[1], values.blade[2], -values.blade[3]) or Vector3.zero
	local points, plant = blade.Magnitude > 0.01 and blade.Unit, values.plant
	if points and plant[1] > 0.001 then points = points:Lerp((wrist + second * arm.grip.Magnitude - v3(plant[2], 0, -plant[3]) * self.scale).Unit, min(plant[1], 1)).Unit end
	if points then
		-- The weapon points where the act says. If that isn't square to the arm, the wrist bends a bit
		local angle = angleBetween(second, points)
		angle = clamp(angle + clamp((math.pi / 2 - angle) * 0.4, -rad(WRIST), rad(WRIST)), 0.02, math.pi - 0.02)
		local along = points * cos(angle) + square(second, points, side) * sin(angle)
		handTurn = turnBoth(arm.second, arm.fist, along, square(points, along, side)):Lerp(handTurn, clamp(values.loose[1], 0, 1))
	end
	local guard = v3(values.guard[1], values.guard[2], -values.guard[3])
	if arm.faces and guard.Magnitude > 0.01 then -- the lower arm turns until the shield faces there, if it carries it
		local now, goalFace = square(lower * arm.faces, second, side), square(guard.Unit, second, side)
		local twist = turnAround(second, math.atan2(now:Cross(goalFace):Dot(second), now:Dot(goalFace)) * (1 - clamp(values.stuck[1], 0, 1)))
		lower = twist * lower
		handTurn = twist * handTurn
	end
	handTurn = follow(arm.handWas, handTurn, self.roll)
	arm.handWas = handTurn
	local slant = CFrame.identity
	if points then slant = arc(arm.points, handTurn:Inverse() * points) end -- for the rest the weapon lies slanted in the fist
	if arm.points then self.slant = points and arm.hand.Rotation:Inverse() * slant * arm.hand.Rotation end

	_, base = self:_turn(arm.shoulder, base, turnBone(arm.first, back, first, hinge))
	lower = lower * turnAround(arm.second, around(lower:Inverse() * handTurn, arm.second) * 0.5) -- half of a twist is in the lower arm
	lower = follow(arm.lowerWas, lower, self.roll)
	lower = arc(lower * arm.second, second) * lower -- it rolls slowly, but it always reaches from the elbow to the wrist
	arm.lowerWas = lower
	_, arm.lower = self:_turn(arm.elbow, base, lower)
	_, arm.now = self:_turn(arm.wrist, arm.lower, handTurn)
	arm.fistAt = wrist + handTurn * arm.grip
	return arm.points and { at = arm.fistAt, points = handTurn * slant * arm.points }
end

-- Where a weapon that floats is, seen from the left hand.
function Acting:floating()
	local arm, orb = self.arms.left, self.orb
	local t = os.clock() + self.phase
	local bob = 0.09 * sin(t * 1.3)
	local place = cf(arm.fistAt + v3(orb[1], orb[2] + bob, -orb[3]) * self.scale) * turned(orb[4] + t * 24, 0, 0) * turned(0, 7, 9)
	return arm.now:Inverse() * place
end

-- Where a weapon is that stands there by itself, seen from the right hand that has let go of it, and how much of the way from the
-- hand it has got there: from 0 to 1. On its way back into the hand it comes from where it stood.
function Acting:apart()
	local loose, arm, blade = self.values.loose, self.arms.right, self.values.blade
	if not loose or loose[1] < 0.001 or not arm.lies then return nil end
	if self.speeds.loose[1] > -0.5 or not self.stood then self.stood = table.clone(loose) end
	local _, right, high, ahead, turn = table.unpack(self.stood)
	local t = os.clock() + self.phase
	local points = v3(blade[1], blade[2] + 0.001, -blade[3]).Unit
	local place = cf(v3(right, high + 0.1 * sin(t * 1.5), -ahead) * self.scale) * turnAround(points, rad(turn + 5 * sin(t * 0.9))) * arc(arm.points, points) * arm.lies
	return arm.now:Inverse() * place, min(loose[1], 1)
end

-- Where the tip of a shield is that stands in the ground by itself, wherever the whole body goes. On its way back to the arm it comes
-- from where it stood.
function Acting:_planted(stuck)
	if self.speeds.stuck[1] > -0.5 or not self.planted then self.planted = table.clone(stuck) end
	local _, right, high, ahead, turn, lean, tilt = table.unpack(self.planted)
	return self.whole:Inverse() * cf(v3(right, high, -ahead) * self.scale) * turned(turn, lean, tilt)
end

-- The middle of that shield, seen from the lower arm that has let go of it. held: where it is when the arm carries it. On its way from
-- one to the other it always goes on from where it is at that moment (shield: that, seen from the spot), because the arm swings around
-- meanwhile. Returns nothing while the arm carries it.
function Acting:stands(held)
	local arm, share, was = self.arms.left, clamp(self.values.stuck[1], 0, 1), self.carries or 0
	self.carries = share
	if not arm.stands then
		self.shield = nil
		return nil
	end
	local carried, ground = self.whole * arm.lower * held, self.whole * arm.stands * cf(0, arm.rim / 2, 0)
	local last = self.shield or carried
	if share > 0.999 then
		self.shield = ground
	elseif share > was then
		self.shield = last:Lerp(ground, (share - was) / (1 - was))
	else
		self.shield = last:Lerp(carried, (was - share) / max(was, 0.001))
	end
	return (self.whole * arm.lower):Inverse() * self.shield
end

-- How far a staff that stands on the ground has slid down through the right hand. place: where it is without that, seen from the hand,
-- half: from its middle to its end
function Acting:slid(place, half)
	local share, hand = self.values.plant and self.values.plant[1] or 0, self.arms.right.now
	if share < 0.001 or not hand then return 0 end
	local staff = hand * place
	return min(share, 1) * (staff.Position.Y / max(staff.UpVector.Y, 0.4) - half)
end

function Acting:_solve(values)
	local scale, pose = self.scale, self.pose
	local hips, middle = values.hips, self.middle
	local hipTurn = turned(hips[4], hips[5], hips[6])
	local at = middle + v3(hips[1], hips[2], -hips[3]) * scale

	-- The feet, and how far the hips have to go down for the legs to reach them
	local drop, ankles = 0, {}
	for name, leg in self.legs do
		local foot = values[name]
		local raise = foot[5] > 0 and TOE or HEEL
		local ankle = leg.ankle.at.Position + v3(foot[1], foot[2] + sin(rad(abs(foot[5]))) * raise, -foot[3]) * scale
		local hip = at + hipTurn * (leg.hip.at.Position - middle)
		local wide = v3(hip.X - ankle.X, 0, hip.Z - ankle.Z).Magnitude
		drop = max(drop, hip.Y - ankle.Y - sqrt(max(0, ((leg.a + leg.b) * 0.995) ^ 2 - wide * wide)))
		ankles[name] = ankle
	end
	at -= up * drop

	-- The back, from below to above
	local lower = cf(at) * hipTurn * cf(-middle) * self.lower
	local body = values.body
	local whole = cf(v3(body[1], body[2], -body[3]) * scale + middle) * turned(body[4], body[5], body[6]) * cf(-middle)
	pose[self.root.item] = whole * lower * self.root.after:Inverse()
	self.whole = whole
	local bent = turned(values.chest[1], values.chest[2], values.chest[3])
	local chestTurn = hipTurn * bent
	local _, base = self:_turn(self.waist, lower, hipTurn * CFrame.identity:Lerp(bent, WAIST))
	_, base = self:_turn(self.spine, base, hipTurn * CFrame.identity:Lerp(bent, SPINE))
	local _, chest = self:_turn(self.chest, base, chestTurn)
	self:_turn(self.neck, chest, turned(values.head[1], values.head[2], values.head[3]):Lerp(chestTurn, ALONG))

	local grab, hold = values.grab, nil
	local held = self:_arm(self.arms.right, values, chest, chestTurn)
	if held and grab[1] > 0.01 then
		local from = cf(chest.Position) * chestTurn
		if self.speeds.grab[1] > -0.5 or not self.held then
			self.held = from:ToObjectSpace(CFrame.lookAlong(held.at + held.points * grab[2] * scale, held.points * (grab[3] > 0.5 and -1 or 1)))
		end -- otherwise the hand is letting go, and the weapon doesn't drag it along any more
		local place = from * self.held
		hold = { share = min(grab[1], 1), at = place.Position, points = place.LookVector }
	end
	self:_arm(self.arms.left, values, chest, chestTurn, hold)

	for name, leg in self.legs do
		local foot = values[name]
		local hip = (lower * leg.hip.inside).Position
		local way = (ankles[name] - hip).Unit
		local side = turned((hips[4] + foot[4]) / 2 + leg.out * 7, 0, 0) * KNEE
		side = arc(LEG, way) * side
		local knee, ankle, hinge = bend(hip, ankles[name], leg.a, leg.b, side)
		local flutter = self.flutter and self.flutter[name] or 0 -- a coat goes with the thighs: turned a bit around themselves, they move only its hem
		_, base = self:_turn(leg.hip, lower, turnBone(leg.first, front, (knee - hip).Unit, flutter == 0 and hinge or CFrame.fromAxisAngle((knee - hip).Unit, rad(flutter)) * hinge))
		_, base = self:_turn(leg.knee, base, turnBone(leg.second, front, (ankle - knee).Unit, hinge))
		self:_turn(leg.ankle, base, turned(foot[4], foot[5], 0))
	end
end

return Acting
