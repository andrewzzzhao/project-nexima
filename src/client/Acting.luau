-- Moves a hero's body by numbers instead of a recorded clip. An act has channels, such as the hips or the left hand, and each
-- of them has key poses that the body flows through (see Keys). Arms and legs are worked out from where the hands and the
-- feet should be, so feet stay on the ground while everything above them moves. Data.Acts explains the numbers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Acts = require(ReplicatedStorage.Shared.Data.Acts)
local Keys = require(script.Parent.Keys)

local Acting = {}
Acting.__index = Acting

local rad, sin, exp, abs, sqrt, min, max, clamp, noise = math.rad, math.sin, math.exp, math.abs, math.sqrt, math.min, math.max, math.clamp, math.noise
local v3, cf, turnAround = Vector3.new, CFrame.new, CFrame.fromAxisAngle
local up, down, front, back = Vector3.yAxis, -Vector3.yAxis, -Vector3.zAxis, Vector3.zAxis

local HIP_HEIGHT = 2.9 -- in studs, of the body that distances in Data.Acts are meant for. Other bodies scale them
local TOE, HEEL = 0.62, 0.3 -- from the ankle to the ball of the foot and to the heel, in studs
local WAIST, SPINE = 0.42, 0.74 -- shares of the turn of the chest that the lower joints of the back have already made
local ROUND = { body = { 4, 5, 6 }, weapon = { 2 } } -- numbers that can go around in a circle

---- Turning bones

local function turned(turn, lean, tilt) -- in degrees: to the right, forwards, and sideways to the right
	return CFrame.Angles(0, -rad(turn), 0) * CFrame.Angles(-rad(lean), 0, 0) * CFrame.Angles(0, 0, -rad(tilt))
end

-- The shortest turn that brings one direction to another.
local function arc(from, to)
	local axis = from:Cross(to)
	if axis.Magnitude < 1e-5 then return CFrame.identity end
	return turnAround(axis.Unit, math.atan2(axis.Magnitude, from:Dot(to)))
end

-- The turn that brings a bone from its direction at rest to another one, and its joint from pointing to one side to another.
local function turnBone(rest, restSide, now, side)
	restSide = (restSide - rest * restSide:Dot(rest)).Unit
	side = (side - now * side:Dot(now)).Unit
	return CFrame.fromMatrix(Vector3.zero, now, side, now:Cross(side)) * CFrame.fromMatrix(Vector3.zero, rest, restSide, rest:Cross(restSide)):Inverse()
end

-- Elbows and knees: where they point when a limb reaches in a direction. It is known for one direction and carried along to
-- all others, and the only one where that jumps lies opposite, where no arm or leg can go.
local LEG, KNEE = down, front
local ARM, ELBOW = {}, {}
for out = -1, 1, 2 do
	ARM[out] = v3(0.5 * out, -0.4, -1).Unit
	local side = v3(0.35 * out, -1, 0)
	ELBOW[out] = (side - ARM[out] * side:Dot(ARM[out])).Unit
end

---- Measuring a body

-- Everything is measured from the spot on the ground between the feet, in the pose the model was made in. The stance is the
-- pose the hero stands in between acts. onCue, if it is set, gets the cues of every act at their time.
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
	local self = setmetatable({ pose = {}, values = {}, speeds = {}, keys = {}, sway = 0, phase = math.random() * 100, arms = {}, legs = {}, away = Vector3.zero }, Acting)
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
		arm.collar, base = joint(side .. "Clavicle", chest)
		arm.shoulder, base = joint(side .. "Shoulder", base)
		arm.elbow, base = joint(side .. "Elbow", base)
		arm.wrist = joint(side .. "Wrist", base)
		local first, second = arm.elbow.at.Position - arm.shoulder.at.Position, arm.wrist.at.Position - arm.elbow.at.Position
		arm.first, arm.second, arm.a, arm.b = first.Unit, second.Unit, first.Magnitude, second.Magnitude
		arm.thumb = arm.second:Cross(front).Unit -- turns the hand towards its thumb
		arm.palm = arm.second:Cross((v3(-out, -1, 0) - arm.second * v3(-out, -1, 0):Dot(arm.second)).Unit).Unit -- and towards its palm
		self.arms[arm.name] = arm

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

-- Starts an act. If the body was moved by something else until now, it begins in the first pose of every channel.
function Acting:play(act, fresh)
	self.act, self.began, self.fidget, self.due = act, os.clock(), false, {}
	if not fresh then -- after a whole turn everything is where it was
		for channel, list in ROUND do
			local values = self.values[channel]
			for _, i in list do values[i] = (values[i] + 180) % 360 - 180 end
		end
	end
	for channel, still in Acts.still do
		local keys = act[channel]
		local first = keys and keys[1] or self.stance[channel] and self.stance[channel][1] or still
		if fresh or not self.values[channel] then
			self.values[channel], self.speeds[channel] = table.move(first, 2, #first, 1, {}), table.clone(Acts.zero[channel])
		end
		self.keys[channel] = { from = self.values[channel], speed = self.speeds[channel], rows = keys or { Acts.at(first, act.settle or 0.3) } }
	end
end

-- Back to standing, within some seconds.
function Acting:rest(seconds)
	self:play(self.stance, seconds == 0)
	self.act = nil
	for channel, keys in self.keys do keys.rows = { Acts.at(keys.rows[1], max(seconds, 0.05)) } end
	self.wait = os.clock() + seconds + 4 + math.random() * 6 -- until the hero does something out of boredom
end

-- Small movements while standing, never the same twice.
function Acting:_sway(values, now)
	local w, t = self.sway, now + self.phase
	if w < 0.01 then return end
	local breath = sin(t * 1.65)
	local function drift(speed, seed) return noise(t * speed, seed, self.phase) * w end
	local hips, chest, head = values.hips, values.chest, values.head
	hips[1] += 0.16 * drift(0.17, 1)
	hips[2] += 0.012 * breath * w
	hips[4] += 5 * drift(0.13, 2)
	hips[6] += 3 * drift(0.17, 1)
	chest[1] -= 4 * drift(0.13, 2)
	chest[2] += 1.1 * breath * w + 2 * drift(0.2, 3)
	chest[3] -= 3.5 * drift(0.17, 1)
	head[1] += 14 * drift(0.16, 4)
	head[2] += -0.8 * breath * w + 6 * drift(0.19, 5)
	head[3] += 5 * drift(0.14, 6)
	for i, name in { "left", "right" } do
		local hand = values[name]
		hand[1] += 0.03 * drift(0.31, 7 + i)
		hand[2] += (0.008 * breath) * w
		hand[3] += 0.05 * drift(0.27, 9 + i)
		hand[4] += 8 * drift(0.23, 11 + i)
	end
end

-- One frame. Afterwards pose holds the transform of every joint; that of the root is seen from the spot.
function Acting:step(dt)
	local now = os.clock()
	if not self.act and self.stance.fidgets and self.wait and now > self.wait then
		local list = self.stance.fidgets
		self:play(Acts[list[math.random(#list)]])
		self.fidget = true
	elseif self.fidget and now - self.began > self.act.to then
		self:rest(0.7)
	end
	for _, cue in self.act and self.act.cues or {} do
		local due = self.due[cue] or cue[1]
		if now - self.began < due then continue end
		self.due[cue] = cue.every and due + cue.every or math.huge
		if self.onCue then self.onCue(cue) end
	end
	local values = {}
	for channel, keys in self.keys do
		local pose, change = Keys.at(keys.from, keys.speed, keys.rows, now - self.began)
		self.values[channel], self.speeds[channel] = pose, change
		values[channel] = table.clone(pose)
	end
	self.sway += ((self.act and not self.fidget and 0.25 or 1) - self.sway) * (1 - exp(-dt * 2.5))
	self:_sway(values, now)
	self.weapon = values.weapon
	self.away = v3(values.body[1], values.body[2], -values.body[3]) * self.scale -- from the spot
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

-- The middle joint of a limb, and where its end really gets to.
local function bend(from, to, a, b, side)
	local way = to - from
	local along = way.Unit
	local distance = clamp(way.Magnitude, abs(a - b) + 0.03, (a + b) * 0.998)
	side = (side - along * side:Dot(along)).Unit
	local x = (a * a + distance * distance - b * b) / (2 * distance)
	return from + along * x + side * sqrt(max(0, a * a - x * x)), from + along * distance, side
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
	local bent = turned(values.chest[1], values.chest[2], values.chest[3])
	local chestTurn = hipTurn * bent
	local _, base = self:_turn(self.waist, lower, hipTurn * CFrame.identity:Lerp(bent, WAIST))
	_, base = self:_turn(self.spine, base, hipTurn * CFrame.identity:Lerp(bent, SPINE))
	local _, chest = self:_turn(self.chest, base, chestTurn)
	self:_turn(self.neck, chest, turned(values.head[1], values.head[2], values.head[3]))

	for name, arm in self.arms do
		local hand, out = values[name], arm.out
		local goal = v3(hand[1] * out, hand[2], -hand[3])
		local far = max(goal.Magnitude, 0.05)
		local way = goal / far
		-- The collarbone goes along when the arm reaches up or to the front
		local raised, forward = clamp(way.Y + 0.15, -0.2, 1) * 17 * min(far, 1), clamp(-way.Z, -0.5, 1) * 8 * min(far, 1)
		_, base = self:_turn(arm.collar, chest, chestTurn * CFrame.Angles(0, rad(forward) * out, rad(raised) * out))
		local shoulder = (base * arm.shoulder.inside).Position
		local side = chestTurn * (turnAround(way, -rad(hand[4]) * out) * (arc(ARM[out], way) * ELBOW[out]))
		local elbow, wrist
		elbow, wrist, side = bend(shoulder, shoulder + chestTurn * way * far * (arm.a + arm.b), arm.a, arm.b, side)
		local first, second = (elbow - shoulder).Unit, (wrist - elbow).Unit
		_, base = self:_turn(arm.shoulder, base, turnBone(arm.first, back, first, side))
		local lowerTurn = turnBone(arm.second, back, second, side)
		_, base = self:_turn(arm.elbow, base, lowerTurn * turnAround(arm.second, rad(hand[5]) * out * 0.5)) -- half of a twist is in the lower arm
		self:_turn(arm.wrist, base, lowerTurn * turnAround(arm.second, rad(hand[5]) * out) * turnAround(arm.palm, rad(hand[6])) * turnAround(arm.thumb, rad(hand[7])))
	end

	for name, leg in self.legs do
		local foot = values[name]
		local hip = (lower * leg.hip.inside).Position
		local way = (ankles[name] - hip).Unit
		local side = turned((hips[4] + foot[4]) / 2 + leg.out * 7, 0, 0) * KNEE
		side = arc(LEG, way) * side
		local knee, ankle
		knee, ankle, side = bend(hip, ankles[name], leg.a, leg.b, side)
		_, base = self:_turn(leg.hip, lower, turnBone(leg.first, front, (knee - hip).Unit, side))
		_, base = self:_turn(leg.knee, base, turnBone(leg.second, front, (ankle - knee).Unit, side))
		self:_turn(leg.ankle, base, turned(foot[4], foot[5], 0))
	end
end

return Acting
