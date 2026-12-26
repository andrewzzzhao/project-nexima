-- Archery for a hero with a bow. On top of whatever clip is playing, the left arm holds the bow towards the aim, the
-- right hand pulls the string, and the head looks along the arrow. It is worked out here instead of being a recorded
-- clip, so she can aim anywhere and the string always follows her hand.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Props = ReplicatedStorage.Shared.Models.Props

local Archer = {}
Archer.__index = Archer

local up = Vector3.yAxis
local WHITE = Color3.new(1, 1, 1)
local STRAIGHT = 0.965 -- how much of its length the bow arm uses
local CARRY = CFrame.Angles(0, math.rad(-32), 0) * CFrame.Angles(math.rad(74), 0, 0) -- upright beside a hanging arm

local function ease(t) return TweenService:GetValue(math.clamp(t, 0, 1), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut) end

---- Arms

local function findArm(model, side)
	local shoulder, elbow, wrist = model:FindFirstChild(side .. "Shoulder", true), model:FindFirstChild(side .. "Elbow", true), model:FindFirstChild(side .. "Wrist", true)
	local grip = model[side .. "Hand"][side .. "GripAttachment"].CFrame
	return {
		shoulder = shoulder, elbow = elbow, wrist = wrist, grip = grip,
		upper = elbow.Attachment0.Position - shoulder.Attachment1.Position, -- the bones at rest
		lower = wrist.Attachment0.Position - elbow.Attachment1.Position,
		wristFromGrip = grip:Inverse() * wrist.Attachment1.Position,
	}
end

-- The rotation that brings a bone from its rest direction to another one, with the tip of the elbow towards side.
local function turnBone(rest, now, side)
	rest, now = rest.Unit, now.Unit
	local restSide = (Vector3.zAxis - rest * rest.Z).Unit -- elbows point backwards at rest
	side = (side - now * side:Dot(now)).Unit
	return CFrame.fromMatrix(Vector3.zero, now, side, now:Cross(side)) * CFrame.fromMatrix(Vector3.zero, rest, restSide, rest:Cross(restSide)):Inverse()
end

-- The three joints that bring an arm's grip to a goal, with the elbow towards a point.
local function reach(arm, goal, elbowAt)
	local base = arm.shoulder.Attachment0.WorldCFrame
	local from = base.Position
	local path = goal * arm.wristFromGrip - from
	local a, b = arm.upper.Magnitude, arm.lower.Magnitude
	local distance = math.clamp(path.Magnitude, math.abs(a - b) + 0.01, a + b - 0.01)
	local along = path.Unit
	local side = elbowAt - from
	side = (side - along * side:Dot(along)).Unit
	local x = (a * a + distance * distance - b * b) / (2 * distance)
	local elbow = from + along * x + side * math.sqrt(math.max(0, a * a - x * x))
	local upper = turnBone(arm.upper, elbow - from, side)
	local lower = turnBone(arm.lower, from + along * distance - elbow, side)
	return base.Rotation:Inverse() * upper, upper:Inverse() * lower, lower:Inverse() * goal.Rotation * arm.grip.Rotation:Inverse()
end

-- Blends the joints from the clip's pose towards the goal, and returns where that puts the hand.
local function bend(arm, goal, elbowAt, weight)
	local place = arm.shoulder.Attachment0.WorldCFrame
	local turns = { reach(arm, goal, elbowAt) }
	for i, joint in { arm.shoulder, arm.elbow, arm.wrist } do
		joint.Transform = joint.Transform:Lerp(turns[i], weight)
		if i > 1 then place *= joint.Attachment0.CFrame end
		place = place * joint.Transform * joint.Attachment1.CFrame:Inverse()
	end
	return place
end

---- The bow

-- Works for models whose Weapon has the attachments StringTop, StringBottom and StringRest.
function Archer.new(model, color)
	local bow = model.Weapon
	local left = findArm(model, "Left")
	local self = setmetatable({
		model = model, bow = bow, color = color,
		left = left, right = findArm(model, "Right"),
		aimed = bow.Weld.C0, carried = left.grip * CARRY * left.grip:Inverse() * bow.Weld.C0,
		neck = model:FindFirstChild("Neck", true), waist = model:FindFirstChild("Waist", true),
		rest = bow.StringRest, restAt = bow.StringRest.Position,
		aim = Vector3.new(0, 0, -1), weight = 0,
	}, Archer)
	bow.Weld.C0 = self.carried
	for _, tip in { bow.StringTop, bow.StringBottom } do
		local string = Instance.new("Beam")
		string.Name = "String"
		string.Attachment0, string.Attachment1 = tip, bow.StringRest
		string.FaceCamera = true
		string.Width0, string.Width1 = 0.05, 0.05
		string.Color = ColorSequence.new(color:Lerp(WHITE, 0.6))
		string.LightEmission, string.LightInfluence, string.Brightness = 0.4, 0, 1.4
		string.Transparency = NumberSequence.new(0.05)
		string.Segments = 1
		string.Parent = bow
	end
	return self
end

function Archer:_showArrow(visible)
	if visible and not self.arrow then
		local arrow = Props.LightArrow:Clone()
		arrow.Anchored, arrow.CanCollide, arrow.CanQuery, arrow.CanTouch, arrow.CastShadow = true, false, false, false, false
		arrow.Material, arrow.Color = Enum.Material.Neon, self.color -- pale colours turn white in Neon
		arrow.Parent = self.model
		self.arrow = arrow
	elseif not visible and self.arrow then
		self.arrow:Destroy()
		self.arrow = nil
	end
end

-- Raises the bow towards aim (a direction) and pulls the string, over some seconds. She holds it until release.
function Archer:draw(aim, seconds)
	self.aim, self.began, self.seconds = aim.Unit, os.clock(), seconds
	self.released, self.leaving = nil, nil
	self.fromWeight = self.weight
	if not self.connection then
		self.connection = RunService.PreSimulation:Connect(function(dt) self:_update(dt) end)
	end
end

-- Lets the arrow go. Returns where it starts, pointing along its flight.
function Archer:release()
	self.released = os.clock()
	local from = self.arrow and self.arrow.CFrame or CFrame.lookAlong(self.bow.Position, self.aim)
	self:_showArrow(false)
	return from
end

-- Lowers the bow again.
function Archer:relax(seconds)
	if not self.connection or self.leaving then return end
	self.leaving, self.leaveSeconds, self.leaveWeight = os.clock(), math.max(seconds or 0.25, 0.01), self.weight
	self:_showArrow(false)
end

function Archer:_stop()
	self.connection:Disconnect()
	self.connection = nil
	self.weight = 0
	self.rest.Position = self.restAt
	self.bow.Weld.C0 = self.carried
	self:_showArrow(false)
end

function Archer:_update(dt)
	if not self.model.Parent then self:_stop() return end
	local now = os.clock()
	local t = (now - self.began) / self.seconds
	local sinceRelease = self.released and now - self.released
	if self.leaving then
		self.weight = self.leaveWeight * (1 - ease((now - self.leaving) / self.leaveSeconds))
		if self.weight <= 0.001 then self:_stop() return end
	else
		self.weight = self.fromWeight + (1 - self.fromWeight) * ease(t / 0.4)
	end
	self:_pose(self.weight, ease((t - 0.3) / 0.6), sinceRelease)
	if t > 0.3 and not self.released and not self.leaving then
		self:_showArrow(true)
		self.arrow.CFrame = CFrame.lookAlong(self.nock + self.aim * (self.arrow.Size.Z / 2), self.aim, up)
	end
end

-- One frame of the pose. It starts from where the clip has put the shoulders and the head.
function Archer:_pose(weight, drawn, sinceRelease)
	local aim, model = self.aim, self.model
	local flat = (aim * Vector3.new(1, 0, 1)).Unit
	local chest = model.UpperTorso.CFrame.LookVector
	local front = (chest - flat * chest:Dot(flat)) * Vector3.new(1, 0, 1)
	front = front.Magnitude > 0.05 and front.Unit or flat:Cross(up)

	-- She leans back when she aims high
	local tilt = math.asin(math.clamp(aim.Y, -1, 1))
	local waist = self.waist.Attachment0.WorldCFrame.Rotation
	local lean = CFrame.fromAxisAngle(flat:Cross(up), tilt * 0.4 * weight)
	self.waist.Transform = CFrame.new(self.waist.Transform.Position) * (waist:Inverse() * lean * waist) * self.waist.Transform.Rotation

	local neck = self.neck.Attachment0.WorldCFrame
	local look = neck.Rotation:Inverse() * CFrame.lookAlong(Vector3.zero, (aim + front * 0.25).Unit, up)
	self.neck.Transform = self.neck.Transform:Lerp(CFrame.new(self.neck.Transform.Position) * look, weight * 0.92)

	-- The arrow lies on a line beside her chin. The bow is on it as far ahead as a straight arm can hold it.
	local shoulder = self.left.shoulder.Attachment0.WorldPosition
	local line = neck.Position + front * 0.5 + up * 0.1 + aim * 0.05
	local beside = line - shoulder
	local across = (beside - aim * beside:Dot(aim)).Magnitude
	local length = (self.left.upper.Magnitude + self.left.lower.Magnitude) * STRAIGHT + self.left.wristFromGrip.Magnitude
	local grip = line + aim * (math.sqrt(math.max(0.05, length * length - across * across)) - beside:Dot(aim))
	local bowUp = up - aim * aim.Y - front * 0.16
	if bowUp.Magnitude < 0.2 then bowUp = -flat end
	local bow = CFrame.lookAlong(grip, aim, bowUp)
	local leftHand = bend(self.left, bow, shoulder + aim - up * 3, weight)
	self.bow.Weld.C0 = self.carried:Lerp(self.aimed, weight)
	local bowAt = leftHand * self.bow.Weld.C0

	-- The right hand goes from the string to the chin, and flicks back when the arrow leaves
	local string = bow * self.left.grip:Inverse() * self.aimed * self.restAt
	local hand = string:Lerp(line, drawn)
	if sinceRelease then hand = line - (aim * 0.55 - front * 0.1 - up * 0.12) * ease(sinceRelease / 0.12) end
	local right = self.right.shoulder.Attachment0.WorldPosition
	local palm = CFrame.lookAlong(hand, aim, up * 0.65 - front * 0.75)
	local rightHand = bend(self.right, palm, right - aim * 3 + front * 0.8 + up * 0.9, weight)

	-- The string: in her fingers while she draws, and then it shivers for a moment
	local pulled = bowAt:PointToObjectSpace((rightHand * self.right.grip).Position)
	local shiver = sinceRelease and math.exp(-sinceRelease * 9) * math.cos(sinceRelease * 70) * 0.28 or 0
	local held = not sinceRelease and weight * math.clamp(drawn * 8, 0, 1) or 0
	self.rest.Position = self.restAt:Lerp(pulled, held) - Vector3.new(0, 0, shiver)
	self.nock = bowAt * self.rest.Position
end

return Archer
