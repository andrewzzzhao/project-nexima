-- Joins a hero's clips together. Clips are short pieces of longer recordings, so one ends in a different pose than the next
-- one starts in. Whenever that happens, every joint keeps the place and the speed it had, and what is left of the old pose
-- melts away over a moment. Clips also speed up into their blow and slow down after it, and a held pose keeps breathing.
-- Poses can also come from Acting instead of a clip. They are joined in the same way.
local Motion = {}
Motion.__index = Motion

local rad, sin, exp, max, min, clamp = math.rad, math.sin, math.exp, math.max, math.min, math.clamp

local SEAM = 0.5 -- seconds to go from the end of a standing clip to its beginning
local SETTLE = 0.2 -- seconds after a change in which a new clip may still show up late
local LATE = rad(14) -- a joint that turns further than this in one frame then has jumped
local BACK, REST = rad(20), 0.2 -- a neck bends back this far, and of anything beyond that only this share
local SMALL = 1e-4

-- Some clips throw the head so far back that a hero seen from below seems to have none.
local function easeNeck(pose)
	local up = pose.UpVector
	local bent, flat = math.acos(clamp(up.Y, -1, 1)), Vector3.new(up.X, 0, up.Z)
	if bent <= BACK or up.Z <= 0 then return pose, false end
	local axis = Vector3.yAxis:Cross(flat).Unit
	return CFrame.fromAxisAngle(axis, (BACK - bent) * (1 - REST) * up.Z / flat.Magnitude) * pose.Rotation + pose.Position, true
end

local function has(name, words)
	for _, word in words do if string.find(name, word) then return true end end
	return false
end

-- The rotation as an axis and an angle of at most half a turn.
local function axisAngle(cframe)
	local axis, angle = cframe:ToAxisAngle()
	if angle > math.pi then return -axis, 2 * math.pi - angle end
	if angle < 0 then return -axis, -angle end
	return axis, angle
end

local function angleBetween(a, b)
	local _, angle = axisAngle(a.Rotation:Inverse() * b.Rotation)
	return angle
end

-- From a value with a speed to rest at 0 within some seconds, t of them gone. speed is limited, so it never swings past 0.
local function melt(value, speed, seconds, t)
	if t >= seconds then return 0 end
	local x = t / seconds
	speed = clamp(speed, -3 * value / seconds, 1.5 * value / seconds)
	return (1 + 2 * x) * (1 - x) ^ 2 * value + x * (1 - x) ^ 2 * seconds * speed
end

function Motion.new(model)
	local root = model.HumanoidRootPart
	local self = setmetatable({
		model = model, joints = {}, turn = 0,
		pivot = model:GetPivot():ToObjectSpace(root.CFrame), -- the root inside the spot the hero stands on
		began = 0, seconds = 0, changed = -math.huge, breath = 0,
	}, Motion)
	for _, item in model:GetDescendants() do
		-- Drape moves the bones of cloth and hair, and Fingers those of the hands. Clips don't
		if item:IsA("Motor6D") or item:IsA("AnimationConstraint") or item:IsA("Bone") and not has(item.Name, { "^Skirt", "Cape$", "Lock", "^Hair", "Hand%a+%d$" }) then
			local joint = { item = item }
			table.insert(self.joints, joint)
			if item.Name == "Root" then
				self.root = joint
				self.pivot *= item:IsA("Motor6D") and item.C0 or item.Attachment0.CFrame
			elseif item.Name == "Waist" or item.Name == "Neck" then
				self[item.Name] = joint
			end
		end
	end
	return self
end

-- Call this when the clips change. seconds: how long the old pose takes to melt into the new one. turn: the
-- degrees that a clip recorded facing sideways has to be turned by.
function Motion:change(seconds, turn)
	self.next, self.changed = seconds, os.clock()
	self.turn = turn or 0
end

-- Follows a clip on its way through from, hit and to. The speed is about the clip's own, but gentle at first, fast into the
-- blow and slow at the end. With hold it goes on, slower and slower.
function Motion:follow(track, clip, hold)
	local speed = clip.speed or 1
	local hit = clip.hit or clip.from
	self.track, self.trackBegan, self.hold, self.held = track, os.clock(), hold, nil
	local first, whole = (hit - clip.from) / speed, (clip.to - clip.from) / speed
	self.keys = first > 0.05 and { { 0, clip.from, 0.5 * speed }, { first, hit, 1.35 * speed }, { whole, clip.to, 0.3 * speed } }
		or { { 0, clip.from, 1.3 * speed }, { whole, clip.to, 0.3 * speed } }
end

-- The clip a hero stands in goes round and round, and its end doesn't quite meet its beginning.
function Motion:stand(track)
	self.standing, self.stood = track, track.TimePosition
end

function Motion:free()
	self.track, self.hold, self.held = nil, nil, nil
end

-- From now on an Acting moves the joints, or clips again with nil.
function Motion:perform(acting) self.acting = acting end

-- Where in the clip it should be after some seconds.
function Motion:_timeAt(t)
	local keys = self.keys
	for i = 2, #keys do
		local a, b = keys[i - 1], keys[i]
		if t < b[1] then
			local length = b[1] - a[1]
			local x = t / length - a[1] / length
			return (1 + 2 * x) * (1 - x) ^ 2 * a[2] + x * (1 - x) ^ 2 * length * a[3] + x * x * (3 - 2 * x) * b[2] - x * x * (1 - x) * length * b[3]
		end
	end
	local last = keys[#keys]
	return last[2] + last[3] * 0.4 * (1 - exp((last[1] - t) / 0.4))
end

function Motion:_pace(dt, now)
	local track = self.track
	if not track then return end
	local t = now - self.trackBegan
	self.held = self.hold and t > self.keys[#self.keys][1]
	local goal = self:_timeAt(t + dt)
	if track.Length > 0 then goal = min(goal, track.Length - 0.05) end -- a clip that reaches its end stops by itself
	track:AdjustSpeed(clamp((goal - track.TimePosition) / dt, 0, 6))
end

-- The pose of a joint as the clip wants it. The root's is seen from the spot the hero stands on, turned like the clip.
function Motion:_wanted(joint)
	local now = joint.item.Transform
	if joint.wrote and now:FuzzyEq(joint.wrote, 1e-6) then now = joint.clip else joint.clip = now end -- or no clip has touched it since the last frame
	if self.acting then return self.acting.pose[joint.item] or CFrame.identity end
	if joint == self.root then now = CFrame.Angles(0, rad(self.turn), 0) * self.pivot * now end
	if joint == self.Neck then now, self.eased = easeNeck(now) end
	return now
end

-- Every joint starts from where it was in the last frame, with the speed it had.
function Motion:_catch(seconds, now, dt)
	self.began, self.seconds = now - dt, seconds
	for _, joint in self.joints do
		local shown = joint.shown
		if not shown or seconds <= 0 then
			joint.angle = 0
			joint.away = nil
			continue
		end
		local off = shown * joint.raw:Inverse()
		joint.axis, joint.angle = axisAngle(off)
		joint.spin = 0
		if joint.before and joint.passed > 0 then
			local axis, angle = axisAngle(shown * joint.before:Inverse())
			joint.spin = angle > SMALL and axis:Dot(joint.axis) * angle / joint.passed or 0
		end
		joint.away = shown.Position - joint.raw.Position
	end
end

-- One frame. Call it in PreSimulation: the clips have just set the joints.
function Motion:step(dt)
	dt = max(dt, 1 / 1000)
	local now = os.clock()
	self.eased = false
	self:_pace(dt, now)
	if self.acting then self.acting:step(dt) end
	local standing = self.standing
	if standing then
		if standing.TimePosition < self.stood and not self.next and not self.track then self.next = SEAM end -- another clip hides it
		self.stood = standing.TimePosition
	end

	local jumped, settling = false, now - self.changed < SETTLE
	for _, joint in self.joints do
		local raw = self:_wanted(joint)
		if settling and joint.raw and not jumped then jumped = angleBetween(joint.raw, raw) > LATE end
		joint.raw = raw
	end
	if self.next then
		self:_catch(self.next, now, dt)
		self.last, self.next = self.next, nil
	elseif jumped then -- the new clip took a frame or two to arrive
		self:_catch(self.last, now, dt)
	end

	local t = now - self.began
	local melting = t < self.seconds
	self.breath += ((self.held and 1 or 0) - self.breath) * (1 - exp(-dt * 4))
	self.busy = melting or self.acting ~= nil or self.eased or self.breath > 0.01 or self.turn ~= 0
	for _, joint in self.joints do
		local pose = joint.raw
		if melting then
			if joint.angle > SMALL then pose = CFrame.fromAxisAngle(joint.axis, melt(joint.angle, joint.spin, self.seconds, t)) * pose.Rotation + pose.Position end
			if joint.away then pose += joint.away * melt(1, 0, self.seconds, t) end
		end
		joint.before, joint.shown, joint.passed = joint.shown, pose, dt
		if joint == self.root then
			pose = self.pivot:Inverse() * pose
		elseif self.breath > 0.01 then
			if joint == self.Waist then pose *= CFrame.Angles(rad(1.6) * self.breath * sin(now * 1.9), 0, rad(0.7) * self.breath * sin(now * 1.1)) end
			if joint == self.Neck then pose *= CFrame.Angles(rad(-1.5) * self.breath * sin(now * 1.9 - 0.5), rad(1.4) * self.breath * sin(now * 0.8), 0) end
		end
		if self.busy then joint.item.Transform = pose end
	end
end

-- Call it at the end of the frame, once nothing else moves the joints. more: something else did.
function Motion:finish(more)
	local busy = self.busy or more
	if not busy and not self.wasBusy then return end
	self.wasBusy = busy
	for _, joint in self.joints do joint.wrote = busy and joint.item.Transform or nil end
end

return Motion
