-- Archery for a hero with a bow. On top of whatever act is playing, the left arm holds the bow towards the aim, the
-- right hand pulls the string, and the head looks along the arrow. It is worked out here instead of being a recorded
-- clip, so she can aim anywhere and the string always follows her hand.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Effects = require(script.Parent.Effects)
local Images = require(ReplicatedStorage.Shared.Data.Images)

local Archer = {}
Archer.__index = Archer

local up = Vector3.yAxis
local WHITE = Color3.new(1, 1, 1)
local STRAIGHT = 0.965 -- how much of its length the bow arm uses
local CARRY = CFrame.Angles(0, math.rad(-32), 0) * CFrame.Angles(math.rad(74), 0, 0) -- upright beside a hanging arm
local LEAN = 0.62 -- how far the arrow over her hand leans away from her: so many studs to the side for each one up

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

-- The shoulder and the elbow that bring an arm's wrist to a place, with the elbow to one side. Also returns where the
-- lower arm points then.
local function reach(arm, wrist, side)
	local base = arm.shoulder.Attachment0.WorldCFrame
	local from = base.Position
	local path = wrist - from
	local a, b = arm.upper.Magnitude, arm.lower.Magnitude
	local distance = math.clamp(path.Magnitude, math.abs(a - b) + 0.01, a + b - 0.01)
	local along = path.Unit
	side = (side - along * side:Dot(along)).Unit
	local x = (a * a + distance * distance - b * b) / (2 * distance)
	local elbow = from + along * x + side * math.sqrt(math.max(0, a * a - x * x))
	local upper = turnBone(arm.upper, elbow - from, side)
	local lower = turnBone(arm.lower, from + along * distance - elbow, side)
	return base.Rotation:Inverse() * upper, upper:Inverse() * lower, lower
end

-- Where an arm's joints put its elbow and its hand.
local function follow(arm)
	local place = arm.shoulder.Attachment0.WorldCFrame * arm.shoulder.Transform * arm.shoulder.Attachment1.CFrame:Inverse() * arm.elbow.Attachment0.CFrame
	return place.Position, place * arm.elbow.Transform * arm.elbow.Attachment1.CFrame:Inverse() * arm.wrist.Attachment0.CFrame * arm.wrist.Transform * arm.wrist.Attachment1.CFrame:Inverse()
end

-- In which direction an elbow leaves the straight line from the shoulder to the wrist.
local function sideways(from, wrist, elbow)
	local along, side = (wrist - from).Unit, elbow - from
	side -= along * side:Dot(along)
	return side.Magnitude > 0.01 and side.Unit or Vector3.zero
end

-- Moves an arm from the pose of the act towards the goal of its grip, and returns where that puts the hand. The wrist and the
-- elbow travel there through the air, a little to the outside. Turning every joint by itself instead could take the arm
-- through her chest.
local function bend(arm, goal, elbowAt, weight, outside)
	local from = arm.shoulder.Attachment0.WorldPosition
	local elbow, hand = follow(arm)
	local start, finish = hand * arm.wrist.Attachment1.Position, goal * arm.wristFromGrip
	local startSide, finishSide = sideways(from, start, elbow), sideways(from, finish, elbowAt)
	local side = startSide:Lerp(finishSide, weight)
	if side.Magnitude < 0.05 then side = finishSide end

	local _, _, lower = reach(arm, finish, finishSide)
	local wrist = lower:Inverse() * goal.Rotation * arm.grip.Rotation:Inverse()
	local ownUpper, ownLower = reach(arm, start, startSide.Magnitude > 0 and startSide or finishSide)
	local upperTurn, lowerTurn = reach(arm, start:Lerp(finish, weight) + outside * math.sin(math.pi * weight) * 0.3, side)
	-- What the act has beyond that, such as a twist of the arm, fades away
	arm.shoulder.Transform = upperTurn * (ownUpper:Inverse() * arm.shoulder.Transform.Rotation):Lerp(CFrame.identity, weight)
	arm.elbow.Transform = lowerTurn * (ownLower:Inverse() * arm.elbow.Transform.Rotation):Lerp(CFrame.identity, weight)
	arm.wrist.Transform = arm.wrist.Transform:Lerp(wrist, weight)
	local _, now = follow(arm)
	return now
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
		aim = Vector3.new(0, 0, -1), weight = 0, drawn = 0, held = 0, spin = 0, strings = {}, width = 0,
	}, Archer)
	bow.Weld.C0 = self.carried
	for _, tip in { bow.StringTop, bow.StringBottom } do
		local string = Instance.new("Beam")
		string.Name = "String"
		string.Attachment0, string.Attachment1 = tip, bow.StringRest
		string.FaceCamera = true
		string.Color = ColorSequence.new(color:Lerp(WHITE, 0.6))
		string.LightEmission, string.LightInfluence, string.Brightness = 0.15, 0, 1
		string.Transparency = NumberSequence.new(0.05)
		string.Segments = 1
		string.Parent = bow
		table.insert(self.strings, string)
	end
	self:_thread()
	return self
end

-- The string is a fine thread from near, and thick enough to be seen from afar
function Archer:_thread()
	local far = (workspace.CurrentCamera.CFrame.Position - self.bow.Position).Magnitude
	local width = math.clamp(far * 0.0021, 0.009, 0.034)
	if math.abs(width - self.width) < 0.001 then return end
	self.width = width
	for _, string in self.strings do string.Width0, string.Width1 = width, width end
end

function Archer:_showArrow(visible)
	if visible and not self.arrow then
		self.arrow, self.nocked = Effects.lightArrow(self.color), os.clock()
		self.arrowSize = self.arrow.Size
		local dust = Effects.emitter("sparkle", self.color, 0.16)
		dust.Speed, dust.Lifetime, dust.Rate, dust.Enabled = NumberRange.new(0.2, 1), NumberRange.new(0.4, 0.9), 16, true
		dust.Parent = self.arrow
		self.arrow.Parent = self.model
	elseif not visible and self.arrow then
		self.arrow:Destroy()
		self.arrow = nil
	end
end

-- An arrow of light that stands in the air over her open right hand, its point to the sky, until hover(false).
function Archer:hover(on)
	local arrow = self.hovering
	if on == (arrow ~= nil) then return end
	if not on then
		self.hovering = nil
		Effects.burst(arrow.Position, "sparkle", self.color, 8, 0.3)
		arrow:Destroy()
		return
	end
	arrow = Effects.lightArrow(self.color)
	self.hovering, self.hoverSize, self.hoverBegan = arrow, arrow.Size * Vector3.new(0.82, 0.82, 0.47), os.clock()
	local dust = Effects.emitter("sparkle", self.color, 0.18)
	dust.Speed, dust.Lifetime, dust.Rate, dust.Enabled = NumberRange.new(0.2, 0.8), NumberRange.new(0.5, 1), 9, true
	dust.Parent = arrow
	-- A little pink, and with a deeper pink behind it, or one would lose it before a pale wall. With more of it its gold turns red
	local surface = arrow:FindFirstChildOfClass("SurfaceAppearance")
	if surface then surface.Color, surface.EmissiveTint = self.color:Lerp(WHITE, 0.8), self.color:Lerp(WHITE, 0.3) end
	local glow = Effects.halo(arrow, 2.8, { { 1, self.color, 1 } }, -0.5)
	glow.Brightness = 1.1
	Effects.tween(glow.ImageLabel, 0.5, { ImageTransparency = 0.15 })

	-- The light sits on its point. It is faint: her hair and her face are pale, and there is a lamp beside the camera already
	self.hoverTip = Instance.new("Attachment")
	self.hoverTip.Parent = arrow
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range = self.color:Lerp(WHITE, 0.15), 0.25, 5
	light.Parent = self.hoverTip
	local spark = Effects.halo(arrow, 0.95, { { 1, self.color:Lerp(WHITE, 0.75), 1 } }, 0.2)
	spark.Adornee, spark.ImageLabel.Image = self.hoverTip, Images.sparkle
	Effects.tween(spark.ImageLabel, 0.5, { ImageTransparency = 0.1 })
	self:_float()
	arrow.Parent = self.model
end

-- It grows out of her palm and then stands there like a spinning top: it turns around itself once in three seconds, and rises and
-- sinks a bit. It leans away from her, so that it is beside her face and not in front of it. Her head follows its point.
function Archer:_float()
	local age = os.clock() - self.hoverBegan
	local grown = 0.05 + 0.95 * TweenService:GetValue(math.min(1, age / 0.45), Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	local wave, turn = math.sin(age * math.pi), age * math.pi * 2 / 3
	local size = self.hoverSize * grown
	self.hovering.Size = size
	self.hoverTip.Position = Vector3.new(0, 0, -0.46 * size.Z)
	local hand = self.model.RightHand.Position
	local away = (hand - self.model.Head.Position) * Vector3.new(1, 0, 1)
	local way = up + (away.Magnitude > 0.1 and away.Unit or Vector3.zero) * (LEAN + 0.08 * math.sin(age * 1.7))
	self.hovering.CFrame = CFrame.lookAlong(hand + up * (0.36 + 0.06 * wave), way.Unit, away.Magnitude > 0.1 and away.Unit or Vector3.xAxis) * CFrame.Angles(0, 0, turn) * CFrame.new(0, 0, -0.5 * size.Z)
	local along = math.min(1, age)
	self.neck.Transform *= CFrame.Angles(math.rad(2.5) * wave * along, math.rad(5) * math.sin(turn - 0.4) * along, 0)
end

-- Raises the bow towards aim (a direction) and pulls the string, over some seconds. She holds it until release. With
-- through her arms then follow the act that she is playing, instead of staying up until it is over. pull is how far she
-- draws, if it isn't all the way (1).
function Archer:draw(aim, seconds, through, pull)
	self.aim, self.began, self.seconds, self.through, self.pull = aim.Unit, os.clock(), seconds, through, pull or 1
	self.released, self.leaving = nil, nil
	self.fromWeight, self.fromPull, self.active = self.weight, self.drawn, true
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
	if not self.active or self.leaving then return end
	self.leaving, self.leaveSeconds, self.leaveWeight = os.clock(), math.max(seconds or 0.25, 0.01), self.weight
	if self.arrow then Effects.burst(self.arrow.Position, "sparkle", self.color, 8, 0.3) end -- an arrow that isn't shot turns into light
	self:_showArrow(false)
end

-- Turns the bow in her hand: from carried (0) to aimed (1), and around her grip in its own plane.
function Archer:_hold(weight)
	local hold = self.carried:Lerp(self.aimed, math.max(weight, self.held))
	if self.spin ~= 0 then
		local at = self.left.grip.Position
		hold = CFrame.new(at) * CFrame.fromAxisAngle(hold.RightVector, math.rad(self.spin)) * CFrame.new(-at) * hold
	end
	self.bow.Weld.C0 = hold
end

function Archer:_stop()
	self.active, self.weight, self.drawn = false, 0, 0
	self.rest.Position = self.restAt
	self:_hold(0)
	self:_showArrow(false)
end

-- Called every frame, once the joints are set. held, spin: how an act wants her to hold the bow (see Data.Acts).
function Archer:step(held, spin)
	local changed = self.held ~= held or self.spin ~= spin
	self.held, self.spin = held, spin
	self:_thread()
	if self.hovering then self:_float() end
	if not self.active then
		if changed then self:_hold(0) end
		return
	end
	local now = os.clock()
	local t = (now - self.began) / self.seconds
	local sinceRelease = self.released and now - self.released
	if self.through and sinceRelease and sinceRelease > 0.09 then self:relax(0.3) end
	if self.leaving then
		self.weight = self.leaveWeight * (1 - ease((now - self.leaving) / self.leaveSeconds))
		if self.weight <= 0.001 then self:_stop() return end
	else
		self.weight = self.fromWeight + (1 - self.fromWeight) * ease(t / 0.6)
	end
	self.drawn = self.fromPull + (self.pull - self.fromPull) * ease((t - 0.3) / 0.65)
	self:_pose(self.weight, self.drawn, sinceRelease)
	if (t > 0.3 or self.arrow) and not self.released and not self.leaving then
		self:_showArrow(true)
		local grown = ease((now - self.nocked) / math.max(0.35 * self.seconds, 0.05)) -- the arrow grows out of her hand while she draws
		self.arrow.Size = self.arrowSize * Vector3.new(0.4 + 0.6 * grown, 0.4 + 0.6 * grown, 0.15 + 0.85 * grown)
		self.arrow.CFrame = CFrame.lookAlong(self.nock + self.aim * (self.arrow.Size.Z / 2), self.aim, up)
	end
end

-- One frame of the pose. It starts from where the act has put the shoulders and the head.
function Archer:_pose(weight, drawn, sinceRelease)
	local aim = self.aim
	local flat = (aim * Vector3.new(1, 0, 1)).Unit
	local front = flat:Cross(up) -- where her chest points: always the same side, or the bow would jump across

	-- She leans back when she aims high
	local tilt = math.asin(math.clamp(aim.Y, -1, 1))
	local waist = self.waist.Attachment0.WorldCFrame.Rotation
	local lean = CFrame.fromAxisAngle(flat:Cross(up), tilt * 0.4 * weight)
	self.waist.Transform = CFrame.new(self.waist.Transform.Position) * (waist:Inverse() * lean * waist) * self.waist.Transform.Rotation

	local right = waist.RightVector -- of her chest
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
	local leftHand = bend(self.left, bow, shoulder + aim - up * 3, weight, -right)
	self:_hold(weight)
	local bowAt = leftHand * self.bow.Weld.C0

	-- The right hand goes from the string to the chin, and flicks back when the arrow leaves
	local string = bow * self.left.grip:Inverse() * self.aimed * self.restAt
	local hand = string:Lerp(line, drawn)
	if sinceRelease then hand = line - (aim * 0.55 - front * 0.1 - up * 0.12) * ease(sinceRelease / 0.12) end
	local behind = self.right.shoulder.Attachment0.WorldPosition
	local palm = CFrame.lookAlong(hand, aim, up * 0.65 - front * 0.75)
	local rightHand = bend(self.right, palm, behind - aim * 3 + front * 0.8 + up * 0.9, weight, right)

	-- The string: in her fingers while she draws, and then it shivers for a moment
	local pulled = bowAt:PointToObjectSpace((rightHand * self.right.grip).Position)
	local shiver = sinceRelease and math.exp(-sinceRelease * 9) * math.cos(sinceRelease * 70) * 0.28 or 0
	local held = not sinceRelease and weight * math.clamp(drawn * 8, 0, 1) or 0
	self.rest.Position = self.restAt:Lerp(pulled, held) - Vector3.new(0, 0, shiver)
	self.nock = bowAt * self.rest.Position
end

return Archer
