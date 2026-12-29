-- Puts Nocturne together out of the pieces in Models.Nocturne: a gown of night sky in swinging panels, a front of stained
-- glass, a head without a face, long hair, wide sleeves, arms of glass and golden scales. Nocturne moves what this returns.
-- Every place is in studs from her waist, and she looks towards -Z. A piece hangs down from the attachment "Hinge" in it
-- and shows its outside to -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Models = ReplicatedStorage.Shared.Models

local NocturneBody = {}
NocturneBody.__index = NocturneBody

local rad, sin, cos, rgb, v3 = math.rad, math.sin, math.cos, Color3.fromRGB, Vector3.new
local up = Vector3.yAxis

local HEAD, NECK = v3(0, 8.6, -0.1), v3(0, 6.2, 0.1)
local GLASS, GHOST, PLUM, ROSE = rgb(198, 104, 232), rgb(255, 176, 226), rgb(58, 34, 92), rgb(226, 96, 164)

NocturneBody.HEAD, NocturneBody.NECK = HEAD, NECK

-- A CFrame at a point whose top points along one direction, and whose front looks as far as it can towards another.
function NocturneBody.aim(point, along, front)
	local right = along:Cross(front).Unit
	return CFrame.fromMatrix(point, right, along, right:Cross(along))
end

-- Where a piece goes that hangs from a point along one direction, and shows its outside to another.
local function hang(point, along, front)
	local right = along:Cross(front).Unit
	return CFrame.fromMatrix(point, right, -along, along:Cross(right))
end
NocturneBody.hang = hang

local function still(part)
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	return part
end

-- A copy of one of her pieces. Without its colours it is a shape of light. Second is where its middle is, seen from the hinge.
local function take(name, bare)
	local part = still(Models.Nocturne[name]:Clone())
	local middle = -part.Hinge.Position
	part.Hinge:Destroy()
	if bare then part:FindFirstChildOfClass("SurfaceAppearance"):Destroy() end
	return part, middle
end

---- Pieces that hang on her hips, chest or head

-- scale makes it wider, longer and deeper. sway is how many degrees it swings, loose how much it lags behind her, phase
-- when in the swing it begins: neighbours have nearly the same, so that a wave runs through the cloth. hangs: how much its
-- own weight pulls it straight down when she leans, from 0 to 1.
function NocturneBody:_piece(name, bone, place, scale, sway, loose, phase, hangs)
	local part, middle = take(name)
	scale = scale or Vector3.one
	part.Parent = self.body
	table.insert(self.pieces, {
		part = part, bone = bone, place = place or CFrame.identity, size = part.Size * scale, middle = middle * scale,
		sway = sway or 0, loose = loose or 0, phase = phase or 0, hangs = hangs or (loose or 0) * 0.4,
	})
	return part
end

-- Around her: 0 is the front, 90 her right. tilt is how many degrees it leans outwards.
function NocturneBody:_around(name, bone, angle, radius, height, tilt, scale, sway, loose, phase, hangs)
	local out = v3(sin(rad(angle)), 0, -cos(rad(angle)))
	return self:_piece(name, bone, hang(out * radius + up * height, out * sin(rad(tilt)) - up * cos(rad(tilt)), out), scale, sway, loose, phase or rad(angle) * 1.5, hangs)
end

-- A wisp of night or a strand of hair in the wind. It leaves its root along one direction and ends along another; how far
-- its end blows about is in studs.
function NocturneBody:_strip(bone, root, start, tip, finish, width, color, tipColor, sway)
	local strip = Instance.new("Beam")
	strip.Name = "Strip"
	strip.Attachment0, strip.Attachment1 = Instance.new("Attachment", self.air), Instance.new("Attachment", self.air)
	strip.Color, strip.Transparency = ColorSequence.new(color, tipColor), NumberSequence.new(0.1, 1)
	strip.LightEmission, strip.LightInfluence, strip.Segments, strip.FaceCamera, strip.Width1 = 0, 1, 14, true, 0
	strip.Parent = self.air
	table.insert(self.strips, {
		beam = strip, bone = bone, root = root, start = start.Unit, tip = tip, finish = finish.Unit, width = width,
		bend = (tip - root).Magnitude * 0.42, sway = sway, phase = #self.strips * 2.1,
	})
end

function NocturneBody:_gown()
	self:_piece("Under", "hips")
	for i = 1, 7 do -- open in front, where the glass hangs
		local angle = i * 45
		local back = (1 - cos(rad(angle))) / 2
		self:_around(i % 2 == 1 and "GownA" or "GownB", "hips", angle, 1.12, -0.12, back * 5, v3(1.02 + back * 0.12, 0.97 + 0.05 * sin(i * 2.4) + back * 0.05, 1), 1.5, 1).CastShadow = true
	end
	self:_around("Apron", "hips", 0, 1.16, -0.3, 1, nil, 0.9, 0.8, 1)
	for i, angle in { 38, -38, 85, -85, 134, -134, 180 } do
		self:_around("Petal", "hips", angle, 1.3, -0.32, i > 6 and 3 or 0.5, v3(1, i > 6 and 1.08 or 0.9 + (i + 1) // 2 * 0.05, 1), 1.9, 1.3, rad(angle) * 1.5 + 0.6)
	end
	for _, side in { 1, -1 } do
		self:_around("Train", "hips", side * 147, 1.5, -0.3, 7, v3(1.05, 1.02, 1), 2, 1.9)
		self:_around("Train", "hips", side * 112, 1.5, -0.3, 6, v3(0.95, 0.94, 0.96), 2.2, 1.9)
		self:_around("Tail", "hips", 180 - side * 11, 1.76, 0, 12, v3(1, 1 + side * 0.06, 1), 2.4, 2.2)
	end
	self:_piece("Hips", "hips")
	for i = 1, 5 do -- wisps where the hem touches the night
		for _, side in { 1, -1 } do
			local angle = rad(side * (38 + i * 27))
			local out = v3(sin(angle), 0, -cos(angle))
			self:_strip("hips", out * 5 - up * 10.4, out * 0.6 - up, out * (9.6 + i % 2 * 1.8 + side * 0.4) - up * (13.3 + side * 0.3 - i % 3 * 0.5), out + up * 0.5, 1.5 - i % 2 * 0.4, i % 2 == 0 and ROSE or PLUM, i % 2 == 0 and GHOST or ROSE, 1.1)
		end
	end
end

function NocturneBody:_head()
	self:_piece("Bust", "chest")
	self:_piece("Head", "head")
	-- When she bows, the hair beside her face falls before it, and what is behind stays on her back
	local function lock(name, angle, radius, height, tilt, scale, sway)
		self:_around(name, "head", angle, radius, height, tilt, scale, sway or 1.4, 1.2, rad(angle) * 2, 0.65 + 0.4 * cos(rad(angle)))
	end
	for i, angle in { 180, 155, -157, 132, -130 } do lock("LockA", angle, 1.3, 2.2, 5 + i * 0.6, v3(i % 2 == 0 and -1 or 1, 1, 1):Abs() * v3(1.08, 1.02 - (i // 2) * 0.05, 1)) end
	for i, angle in { 169, -169, 144, -146, 116, -114 } do lock("LockB", angle, 1.52, 2.35, 6 + i * 0.5, v3(1.06, 1 - (i % 3) * 0.07, 1)) end
	for _, side in { 1, -1 } do -- in front of her shoulders
		lock("LockB", side * 58, 1.42, 1.25, 13, v3(0.72, 0.94 + side * 0.03, 0.8), 1.8)
		for i = 1, 2 do
			local root = v3(side * 1.45, 0.9 - i * 0.6, 0.5)
			self:_strip("head", root, v3(side * 0.5, -1, 0.2), root + v3(side * (2.9 + i * 0.6), -2.8 - i * 1.6, 0.8 * i), v3(side, 0.3 - i * 0.2, 0.3), 0.62, i == 2 and ROSE or PLUM, i == 2 and GHOST or ROSE, 0.7)
		end
	end
end

---- Arms

-- upper and lower are how long its halves are. raise is how many degrees it points upwards.
function NocturneBody:_arm(holder, side, shoulder, raise, upper, lower)
	local arm = { holder = holder, side = side, shoulder = shoulder, raise = raise, upper = upper, lower = lower, phase = #self.arms * 0.9, parts = {}, middles = {} }
	table.insert(self.arms, arm)
	function arm.add(key, name, scale, color, parent)
		local part, middle = take(name, color ~= nil)
		if color then part.Color, part.Material = color, Enum.Material.SmoothPlastic end
		part.Parent, arm.parts[key], arm.middles[part] = parent or holder, part, middle * scale
		table.insert(self.sized, { part = part, size = part.Size * scale })
	end
	return arm
end

-- An arm of glass, as strong as her own ones. length: from the shoulder to the wrist.
function NocturneBody:_armOfGlass(holder, side, shoulder, raise, length)
	local long = length / 9.8
	local arm = self:_arm(holder, side, shoulder, raise, length / 2, length / 2)
	arm.add("whole", side < 0 and "ArmL" or "ArmR", v3(long, long * 1.3, long * 1.3), GLASS)
	return arm
end

-- Wide sleeves, and cloth that hangs from them: { how far along the lower arm, width, length }.
local FALLS = { { 0.16, 0.95, 0.74 }, { 0.5, 1.02, 0.98 }, { 0.82, 0.95, 1.2 } }
function NocturneBody:_sleeves(arm)
	arm.falls = FALLS
	arm.add("palm", arm.side < 0 and "HandL" or "HandR", Vector3.one * 1.12, nil, self.hands)
	arm.add("sleeve", "Sleeve", v3(1, arm.upper / 5, 1))
	arm.add("cuff", "Cuff", v3(1, arm.lower / 4.8 * 0.86, 1))
	for i, fall in FALLS do arm.add("fall" .. i, "Fall", v3(fall[2], fall[3], 1)) end
end

---- The golden scales beside her, on the palms of two arms of glass

function NocturneBody:_scales(side, arm)
	local scales = { side = side, arm = arm, parts = {}, middles = {} }
	arm.carries = true
	local function add(key, part, middle, scale)
		part.Parent, scales.parts[key], scales.middles[key] = self.things, part, middle
		table.insert(self.sized, { part = part, size = part.Size * (scale or 1) })
	end
	add("stand", take("Stand"))
	add("beam", take("Beam"))
	for i = 1, 2 do add("pan" .. i, still(Models.Props.ScalePan:Clone()), Vector3.zero, 0.6) end
	table.insert(self.scales, scales)
end

---- All of her

function NocturneBody.new(model)
	local self = setmetatable({ pieces = {}, sized = {}, arms = {}, scales = {}, strips = {} }, NocturneBody)
	for key, name in { body = "Body", hands = "Hands", ghost = "Ghost", extra = "Extra", things = "Things" } do
		self[key] = Instance.new("Model")
		self[key].Name, self[key].Parent = name, model
	end
	self.air = still(Instance.new("Part")) -- unseen, around her waist: holds what has no part of its own
	self.air.Name, self.air.Transparency, self.air.Size, self.air.Parent = "Air", 1, v3(24, 20, 8), model
	self:_gown()
	self:_head()
	for _, side in { -1, 1 } do
		self:_sleeves(self:_arm(self.body, side, v3(side * 2.1, 5.05, 0), 4, 5, 4.8))
		self:_armOfGlass(self.ghost, side, v3(side * 1.5, 4.8, 1.3), 27, 9.8)
		self:_scales(side, self:_armOfGlass(self.ghost, side, v3(side * 1.4, 1.7, 0.4), -18, 10.4))
		for i, raise in { 58, -58 } do self:_armOfGlass(self.extra, side, v3(side * 1.2, 4.7 - i * 0.5, 1.5), raise, 9.4) end
	end
	return self
end

return NocturneBody
