-- Puts Nocturne's body together: a torn robe, hair without a face, arms of shadow, arms of light and two golden scales.
-- She is made of smooth half shells, and of a hero's arms and hands many times bigger. Nocturne moves what this returns.
-- Every place is in studs from her waist, and she looks towards -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Models = ReplicatedStorage.Shared.Models

local NocturneBody = {}
NocturneBody.__index = NocturneBody

local rad, sin, cos, rgb, v3 = math.rad, math.sin, math.cos, Color3.fromRGB, Vector3.new
local up, FRONT = Vector3.yAxis, v3(0, 0, -1)

local HEAD, NECK = v3(0, 8.6, -0.1), v3(0, 6.2, 0.1)
local VOID, ROBE, SILK, HAIR = rgb(6, 3, 10), rgb(46, 32, 66), rgb(84, 48, 108), rgb(38, 23, 54)
local LINING, SKIN, GHOST, GOLD = rgb(172, 34, 122), rgb(56, 38, 78), rgb(255, 176, 226), rgb(236, 190, 108)
local GLASS = { rgb(255, 92, 172), rgb(168, 116, 255), rgb(118, 140, 255), rgb(255, 164, 120) }

NocturneBody.HEAD, NocturneBody.NECK = HEAD, NECK

---- Shapes

-- A CFrame at a point whose top points along one direction, and whose front looks as far as it can towards another.
local function aim(point, along, front)
	local right = along:Cross(front).Unit
	return CFrame.fromMatrix(point, right, along, right:Cross(along))
end
NocturneBody.aim = aim

local function still(part)
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Material = Enum.Material.SmoothPlastic
	return part
end

-- A hero's limb without its colours, and where its joints are.
local function borrow(hero, name)
	local part, joints = Models.Heroes[hero][name]:Clone(), {}
	for _, item in part:GetChildren() do if item:IsA("Attachment") then joints[item.Name] = item.Position end end
	part:ClearAllChildren()
	part.TextureID = ""
	return still(part), joints
end

-- shell: half of a stretched ball, open at its root and pointed at its end. limb: reaches from .from along .turn. hands:
-- by side (-1 is her left), .turn brings the fingers to X and the palm to Y.
local shapes
local function getShapes()
	if shapes then return shapes end
	local shell = still(Models.Props.GlassDome:Clone())
	shell:ClearAllChildren()
	local limb, joints = borrow("Mira", "RightLowerArm")
	local from = joints.RightElbowRigAttachment
	local reach = joints.RightWristRigAttachment - from
	shapes = { shell = shell, limb = { part = limb, from = from, length = reach.Magnitude, turn = aim(Vector3.zero, reach.Unit, FRONT):Inverse() }, hands = {} }
	for side, name in { [-1] = "Left", [1] = "Right" } do
		local hand, places = borrow("Tolly", name .. "Hand")
		local along, palm = v3(0.64 * side, -0.768, 0), v3(-0.768 * side, -0.64, 0)
		shapes.hands[side] = { part = hand, from = places[name .. "WristRigAttachment"], turn = CFrame.fromMatrix(Vector3.zero, along, palm, along:Cross(palm)):Inverse() }
	end
	return shapes
end

---- Pieces that hang on her hips, chest or head

-- sway is how many degrees a piece swings, length how far its middle is from its root.
function NocturneBody:_piece(part, bone, place, size, sway, length)
	part.Parent = self.body
	table.insert(self.pieces, { part = part, bone = bone, place = place, size = size, sway = sway or 0, length = length or 0, phase = #self.pieces * 1.7 })
	return part
end

function NocturneBody:_leaf(bone, root, along, front, size, color, sway)
	local part = getShapes().shell:Clone()
	part.Color = color
	return self:_piece(part, bone, aim(root, along.Unit, front), size, sway, size.Y)
end

-- A torn strip of cloth or a strand of hair in the wind. It leaves its root along one direction and ends along another;
-- how far its end blows about is in studs.
function NocturneBody:_strip(list, bone, root, start, tip, finish, width, color, sway)
	local strip = Instance.new("Beam")
	strip.Name = "Strip"
	strip.Attachment0, strip.Attachment1 = Instance.new("Attachment", self.air), Instance.new("Attachment", self.air)
	strip.Color, strip.Transparency = ColorSequence.new(color), NumberSequence.new(0)
	strip.LightEmission, strip.LightInfluence, strip.Segments, strip.FaceCamera, strip.Width1 = 0, 1, 12, true, 0
	strip.Parent = self.air
	table.insert(list, {
		beam = strip, bone = bone, root = root, start = start.Unit, tip = tip, finish = finish.Unit, width = width,
		bend = (tip - root).Magnitude * 0.42, sway = sway, phase = #list * 2.1,
	})
end

-- The skirt hangs in rings of long leaves that part near the ground. Angles go around her: 0 is the front, and behind
-- her it trails further out. width, length and tilt are those of one leaf.
function NocturneBody:_skirt(count, turn, high, radius, width, length, tilt, color, sway)
	for i = 1, count do
		local angle = rad(turn + i * 360 / count)
		local out = v3(sin(angle), 0, -cos(angle))
		local back, uneven = (1 - cos(angle)) / 2, sin(i * 2.4 + count)
		local lean = rad(tilt * (0.72 + back * 0.6))
		local leaf = self:_leaf("hips", out * v3(radius * 1.15, 0, radius) + up * high, out * sin(lean) - up * cos(lean), out, v3(width + uneven * 0.3, length + uneven * 1.1 + back, 1.1), color, sway)
		leaf.CastShadow = true
	end
end

function NocturneBody:_robe()
	self:_skirt(8, 22, 0.4, 0.8, 4.7, 11.6, 12, LINING, 1.6)
	self:_skirt(10, 0, 0.9, 1.05, 4.2, 12.6, 21, ROBE, 2.2)
	self:_skirt(7, 26, 1.2, 1.15, 2.8, 7, 34, SILK, 2.6)
	for i, angle in { 24, -52 } do -- two panes of glass between the folds
		local out = v3(sin(rad(angle)), 0, -cos(rad(angle)))
		local pane = self:_leaf("hips", out * 1.6 + up * 0.6, out * 0.42 - up * 0.9, out, v3(1.9, 8.4 - i, 0.8), GLASS[1], 2.2)
		Models.Props.GlassDome:FindFirstChildOfClass("SurfaceAppearance"):Clone().Parent = pane
	end
	-- A train sweeps out at both sides, torn into strips that lie along the ground
	for _, side in { 1, -1 } do
		for i, angle in { 62, 96, 134 } do
			local out = v3(side * sin(rad(angle)), 0, -cos(rad(angle)))
			local lean = rad(44 + i * 3)
			local along = out * sin(lean) - up * cos(lean)
			self:_leaf("hips", out * 2.6 - up * 3.2, along, out, v3(3.2, 11.4 - i * 0.5 + side * 0.6, 0.9), i == 2 and SILK or ROBE, 2.8)
			self:_leaf("hips", out * 2.5 - up * 3.9, along, out, v3(2.7, 10 - i * 0.4 + side * 0.6, 0.7), LINING, 2.8)
			self:_strip(self.strips, "hips", out * 5.6 - up * 7.4, along, out * (13.4 - i * 0.6) - up * (11.6 + side * 0.5), out + up * 0.55, 2.1, i == 2 and LINING or ROBE, 1.3)
			self:_strip(self.strips, "hips", v3(side * sin(rad(angle - 18)), 0, -cos(rad(angle - 18))) * 2.2 - up * 6, along, v3(side * sin(rad(angle - 26)), 0, -cos(rad(angle - 26))) * 10 - up * 12.4, out + up * 0.2, 1.5, SILK, 1)
		end
	end

	-- Waist, chest and shoulders
	self:_leaf("chest", v3(0, 0.95, 0), up, FRONT, v3(3.5, 0.5, 3), GOLD)
	self:_leaf("chest", v3(0, 0.95, 0), -up, FRONT, v3(3.5, 0.6, 3), GOLD)
	self:_leaf("chest", v3(0, 5.3, 0), -up, FRONT, v3(4.7, 5.8, 3.1), ROBE)
	self:_leaf("chest", v3(0, 5.3, 0), up, FRONT, v3(4.7, 1.6, 3.1), ROBE)
	for _, side in { 1, -1 } do
		-- Two folds cross on her chest, and a collar stands up behind her neck, each with silk under it
		local from, to = v3(side * 1.75, 6, -0.75), v3(side * -0.75, 0.9, -1.35)
		self:_leaf("chest", from + v3(side * -0.22, 0, 0.05), to - from, v3(0, 0.1, -1), v3(2.3, 5.9, 1.2), LINING)
		self:_leaf("chest", from, to - from, v3(0, 0.1, -1), v3(2.2, 5.9 + side * 0.2, 1.35), side > 0 and SILK or ROBE)
		self:_leaf("chest", v3(side * 1.1, 5.6, 0.5), v3(side * 0.62, 0.8, 0.16), v3(side * -0.4, 0.2, -1), v3(1.9, 2.7, 0.4), LINING)
		self:_leaf("chest", v3(side * 1.12, 5.5, 0.62), v3(side * 0.66, 0.8, 0.18), v3(side * -0.4, 0.2, -1), v3(2.1, 2.9, 0.4), ROBE)
	end
	for i = 0, 5 do -- a band of small panes along the upper fold
		local point = v3(1.45, 5.9, -1.35):Lerp(v3(-0.4, 2, -2.05), i / 5) + v3(0, 0, -0.35 * sin(i / 5 * math.pi))
		local place = CFrame.lookAt(point, point + v3(0.1, 0.25, -1)) * CFrame.Angles(0, 0, rad(24))
		for _, info in { { GOLD, 0.8, 0.1, 0 }, { GLASS[i % 4 + 1], 0.6, 0.12, -0.03 } } do
			local pane = still(Instance.new("Part"))
			pane.Color = info[1]
			if info[1] ~= GOLD then pane.Material = Enum.Material.Neon end
			self:_piece(pane, "chest", place * CFrame.new(0, 0, info[4]), v3(info[2], info[2], info[3]))
		end
	end
end

function NocturneBody:_head()
	local function lock(place, along, front, size, color, sway) self:_leaf("head", HEAD + place - NECK, along, front, size, color, sway) end
	-- Where a face would be, there is nothing
	self:_leaf("chest", v3(0, 5.6, 0.1), up, FRONT, v3(1.3, 2, 1.3), VOID)
	lock(Vector3.zero, up, FRONT, v3(2.5, 1.5, 2.6), VOID)
	lock(Vector3.zero, -up, FRONT, v3(2.5, 2.2, 2.5), VOID)
	-- Hair, parted in the middle, with silk on its inside
	lock(v3(0, -0.1, 0.32), v3(0, 1, 0.24), FRONT, v3(3.1, 2.2, 3.3), HAIR)
	for _, side in { -1, 1 } do
		lock(v3(side * 0.25, 1.75, -0.95), v3(side * 0.62, -1, -0.12), v3(side * 0.3, 0.3, -1), v3(1.5, 3.6, 0.7), HAIR, 0.6)
		lock(v3(side * 1.3, 0.6, -0.55), v3(side * 0.12, -1, -0.16), v3(side * 0.5, 0, -1), v3(1.25, 6.6, 0.75), HAIR, 1.6)
		lock(v3(side * 1.08, -0.2, -0.5), v3(side * 0.05, -1, -0.13), v3(side * 0.5, 0, -1), v3(0.95, 4.6, 0.6), LINING, 2)
		lock(v3(side * 1.45, 0.4, 0.3), v3(side * 0.34, -1, 0.06), v3(side, 0, -0.3), v3(1.3, 6, 0.7), HAIR, 2.2)
	end
	for i = -2, 2 do
		lock(v3(i * 0.55, 0.7, 1.15), v3(i * 0.13, -1, 0.2), v3(0, 0, 1), v3(1.7, 9.6 - math.abs(i) * 0.9, 0.7), i % 2 == 0 and HAIR or SILK, 1.5)
	end
	for _, side in { -1, 1 } do -- strands in the wind
		for i = 1, 3 do
			local root = HEAD - NECK + v3(side * 1.4, -0.6 - i * 0.5, 0.2 + i * 0.3)
			self:_strip(self.strips, "head", root, v3(side * 0.5, -1, 0.1), root + v3(side * (2.6 + i * 0.5), -2.6 - i * 1.3, 0.6 * i), v3(side, 0.35 - i * 0.2, 0.3), 1.05 - i * 0.1, i == 2 and LINING or HAIR, 0.7)
		end
	end
end

---- Arms

-- upper, lower and hand are how long its parts are. raise is how many degrees it points upwards.
function NocturneBody:_arm(holder, side, shoulder, raise, color, upper, lower, hand)
	local arm = { holder = holder, side = side, shoulder = shoulder, raise = raise, upper = upper, lower = lower, hand = hand, phase = #self.arms * 0.9, parts = {} }
	table.insert(self.arms, arm)
	function arm.add(key, template, size, tint)
		local part = template:Clone()
		part.Color, part.Parent = tint or color, holder
		arm.parts[key] = part
		table.insert(self.sized, { part = part, size = size })
	end
	local limb = getShapes().limb
	arm.add("upper", limb.part, limb.part.Size * upper / limb.length)
	arm.add("lower", limb.part, limb.part.Size * lower / limb.length)
	local palm = getShapes().hands[side].part
	arm.add("palm", palm, palm.Size * hand)
	return arm
end

-- Wide sleeves, and cloth that hangs from them: { how far along the lower arm, length, width }.
local DRAPES = { { -0.25, 4.2, 2.6 }, { 0.12, 6.2, 2.6 }, { 0.46, 8.6, 2.5 }, { 0.76, 7, 1.7 } }
function NocturneBody:_sleeves(arm)
	local shell = getShapes().shell
	arm.drapes = DRAPES
	arm.add("sleeve", shell, v3(2.5, arm.upper + 1.4, 2.4), ROBE)
	arm.add("cuff", shell, v3(3, arm.lower + 0.6, 2.5), ROBE)
	arm.add("silk", shell, v3(2.75, arm.lower + 0.5, 2.25), LINING)
	for i, drape in DRAPES do
		arm.add("drape" .. i, shell, v3(drape[3], drape[2], 0.6), i == 2 and SILK or ROBE)
		arm.add("under" .. i, shell, v3(drape[3] * 0.92, drape[2] * 0.86, 0.5), LINING)
	end
	arm.strips = {} -- these go wherever the sleeve is
	for i = 1, 2 do self:_strip(arm.strips, "sleeve", Vector3.zero, up, up * (i * 2 + 6), up, 1.9 - i * 0.3, i == 1 and ROBE or LINING, 1.2) end
end

---- The golden scales beside her

function NocturneBody:_scales(side)
	local scales = { side = side, parts = {} }
	local function add(key, part, size, color)
		part.Color, part.Parent = color, self.things
		scales.parts[key] = part
		table.insert(self.sized, { part = part, size = size })
	end
	local shell = getShapes().shell
	local pole, beam = still(Instance.new("Part")), still(Instance.new("Part"))
	pole.Shape = Enum.PartType.Cylinder
	add("pole", pole, v3(7, 0.3, 0.3), GOLD)
	add("beam", beam, v3(5.4, 0.2, 0.2), GOLD)
	add("foot", shell:Clone(), v3(2.3, 0.6, 2.3), GOLD)
	add("base", shell:Clone(), v3(1, 1.6, 1), GOLD)
	add("knob", shell:Clone(), v3(0.7, 1.1, 0.7), GOLD)
	local gem = still(Instance.new("Part"))
	gem.Material = Enum.Material.Neon
	add("gem", gem, v3(0.7, 0.7, 0.7), GLASS[1])
	for i = 1, 2 do
		add("end" .. i, shell:Clone(), v3(0.45, 0.9, 0.45), GOLD)
		local pan = Models.Props.ScalePan:Clone()
		add("pan" .. i, pan, pan.Size * 0.6, pan.Color)
	end
	table.insert(self.scales, scales)
end

---- All of her

function NocturneBody.new(model)
	local self = setmetatable({ pieces = {}, sized = {}, arms = {}, scales = {}, strips = {}, shapes = getShapes() }, NocturneBody)
	for key, name in { body = "Body", ghost = "Ghost", extra = "Extra", things = "Things" } do
		self[key] = Instance.new("Model")
		self[key].Name, self[key].Parent = name, model
	end
	self.air = still(Instance.new("Part")) -- unseen, around her waist: holds what has no part of its own
	self.air.Name, self.air.Transparency, self.air.Size, self.air.Parent = "Air", 1, v3(24, 20, 8), model
	self:_robe()
	self:_head()
	for side in self.shapes.hands do
		self:_sleeves(self:_arm(self.body, side, v3(side * 2.1, 5.3, 0.1), 4, SKIN, 5, 4.8, 5.6))
		for i, raise in { 22, -12, -46 } do self:_arm(self.ghost, side, v3(side * 1.5, 5.6 - i * 0.7, 1.2), raise, GHOST, 5.2 - i * 0.2, 5 - i * 0.2, 5) end
		for i, raise in { 58, -76 } do self:_arm(self.extra, side, v3(side * 1.2, 4.8 - i * 0.5, 1.5), raise, GHOST, 5, 4.8, 5) end
		self:_scales(side)
	end
	return self
end

return NocturneBody
