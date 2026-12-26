-- Nocturne, the giant Celeste turns into. She hovers behind the team, and a lantern keeps her place in the line, so
-- that enemies have something to strike. Same methods as a hero from CharacterModels; her motion is written here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Characters = require(Shared.Data.Characters)
local Images = require(Shared.Data.Images)
local Outline = require(Shared.Outline)
local Effects = require(script.Parent.Effects)

local Nocturne = {}
Nocturne.__index = Nocturne

local rad = math.rad

local SCALE = 0.72 -- of the model, which is 36 studs tall
local HOVER = 14.6 -- how high the middle of her body is, in studs
local SALVATION = 1.15 -- how much bigger she is in the Salvation State
local LOOMING = 1.35 -- and during her ultimate
local DEEP = 34 -- how far below the ground she starts when she rises
local LANTERN = 5 -- how tall the lantern is, in studs
local SHOULDER, WING_ROOT = Vector3.new(2.3, 7.5, -0.85), Vector3.new(0.6, 6.2, 0.5) -- on her right side, in the model

-- Her glass: a tint, and how strongly the panes shine by themselves
local CALM, SHADOW = Color3.fromRGB(235, 215, 255), Color3.fromRGB(150, 105, 170)

-- Keys are { time, lean, left arm, right arm, reach, wings, lift }: seconds; degrees forward, both arms upwards, both
-- arms towards the front, wings towards the front; and studs up. A motion starts from whatever pose she is in.
local MOTIONS = {
	-- The right hand rises, then lets the scales fall
	judge = { hit = 0.85, keys = { { 0.4, -5, 8, 62, 10, -14, 0.6 }, { 0.62, -6, 10, 68, 8, -18, 0.8 }, { 0.86, 11, -8, -18, 34, 16, -0.4 }, { 1.25, 9, -6, -14, 30, 10, -0.3 }, { 1.8, 0, 0, 0, 0, 0, 0 } } },
	-- Both arms close around the team
	shelter = { hit = 1.1, keys = { { 0.5, -7, 38, 38, -6, -20, 0.9 }, { 1.1, 9, 2, 2, 52, 34, -0.3 }, { 2.1, 8, 4, 4, 48, 30, -0.2 }, { 2.7, 0, 0, 0, 0, 0, 0 } } },
	-- Arms outstretched to the sky
	summon = { hit = 1, keys = { { 1, -10, 64, 64, -8, -24, 1.8 }, { 3, -12, 70, 70, -10, -28, 2.2 } } },
	-- What she summoned comes down
	mercy = { hit = 0.3, keys = { { 0.3, 12, -14, -14, 30, 24, -0.6 }, { 1.2, 9, -8, -8, 24, 14, -0.3 } } },
	-- Rising for the first time: folded up, then wide open
	rise = { hit = 1.2, keys = { { 0.01, 16, -12, -12, 58, 62, 0 }, { 0.9, 10, -8, -8, 50, 56, 0.4 }, { 1.5, -9, 46, 46, -6, -26, 1.4 }, { 2.8, -4, 24, 24, -2, -10, 0.6 }, { 4, 0, 0, 0, 0, 0, 0 } } },
	hurt = { hit = 0, keys = { { 0.09, -8, 16, 16, 14, 18, 0.3 }, { 0.6, 0, 0, 0, 0, 0, 0 } } },
}
local STILL = { 0, 0, 0, 0, 0, 0 }

local function mirror(point) return Vector3.new(-point.X, point.Y, point.Z) end

-- anchor is the spot on the ground below her. Her lantern stands wherever place() puts her.
function Nocturne.create(anchor)
	local def = Characters.Celeste.forms.Nocturne
	local model = Instance.new("Model")
	model.Name = "Nocturne"
	local giant = Shared.Models.Nocturne:Clone()
	giant.Name = "Giant"
	giant.Parent = model
	local body = giant.Body
	local hem = Effects.makePart(body.CFrame * CFrame.new(0, -17, 0), Vector3.new(7, 1, 6)) -- where shadow trickles out
	hem.Parent = giant
	local self = setmetatable({
		id = "Nocturne", def = def, model = model, giant = giant, body = body,
		anchor = anchor, spot = anchor, parts = {}, glass = {},
		pose = STILL, grown = 1, size = 1,
	}, Nocturne)

	for _, part in giant:GetChildren() do
		if not part:IsA("BasePart") then continue end
		local side = string.match(part.Name, "^Left") and -1 or string.match(part.Name, "^Right") and 1 or 0
		local isArm = string.find(part.Name, "Arm") ~= nil
		local hinge = side ~= 0 and (isArm and SHOULDER or WING_ROOT) or nil
		if hinge and side < 0 then hinge = mirror(hinge) end
		part.CastShadow = part == body
		table.insert(self.parts, {
			part = part, size = part.Size, side = side, isArm = isArm, hinge = hinge,
			rest = body.CFrame:ToObjectSpace(part.CFrame),
		})
		local glass = part:FindFirstChildOfClass("SurfaceAppearance")
		if glass then table.insert(self.glass, glass) end
	end

	-- The lantern, its light and the thread of light to her hand
	local lantern = Shared.Models.Props.Lantern:Clone()
	lantern.Size *= LANTERN / lantern.Size.Y
	lantern.Parent = model
	self.lantern = lantern
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range = def.colors.color, 1, 12
	light.Parent = lantern
	self.light = light
	local motes = Effects.emitter("glow", def.colors.color, 0.6)
	motes.Rate, motes.Enabled = 5, true
	motes.Parent = lantern
	self.motes = motes
	local top, hand = Instance.new("Attachment", lantern), Instance.new("Attachment", giant.RightArm)
	top.Position = Vector3.new(0, LANTERN / 2, 0)
	hand.Position = Vector3.new(0.4, -0.34, -0.35) * giant.RightArm.Size * SCALE
	local thread = Instance.new("Beam")
	thread.Name = "Thread"
	thread.Attachment0, thread.Attachment1 = top, hand
	thread.Texture, thread.TextureMode, thread.TextureSpeed, thread.TextureLength = Images.streak, Enum.TextureMode.Wrap, 0.6, 14
	thread.FaceCamera, thread.Width0, thread.Width1 = true, 0.3, 0.5
	thread.CurveSize0, thread.CurveSize1, thread.Segments = 6, -3, 16
	thread.LightEmission, thread.LightInfluence, thread.Brightness = 0.6, 0, 1.6
	thread.Color, thread.Transparency = ColorSequence.new(def.colors.color), NumberSequence.new(0.25, 0.65)
	thread.Parent = lantern

	local shadow = Effects.emitter("puff", def.colors.deep:Lerp(Color3.new(), 0.45), 1.3)
	shadow.EmissionDirection, shadow.SpreadAngle = Enum.NormalId.Bottom, Vector2.new(50, 50)
	shadow.Speed, shadow.Lifetime, shadow.Enabled = NumberRange.new(1, 4), NumberRange.new(1.2, 2.2), true
	shadow.Parent = hem
	self.shadow = shadow

	self:_resize(1)
	self.outline = Outline(model)
	self:setGrief(0, 10)
	self:update(os.clock())
	return self
end

function Nocturne:_resize(factor)
	self.size = factor
	for _, info in self.parts do info.part.Size = info.size * SCALE * factor end
end

function Nocturne:start() end
function Nocturne:run() end

function Nocturne:place(spot) self.spot = spot end

-- Returns the seconds until the move lands and until it ends. With hold, she stays in the last pose.
function Nocturne:play(name, hold)
	local motion = MOTIONS[name]
	self.from, self.motion, self.began, self.hold = self.pose, motion.keys, os.clock(), hold
	return motion.hit, motion.keys[#motion.keys][1]
end

-- Rises out of the ground behind the team, over some seconds.
function Nocturne:emerge(seconds)
	self.risingSince, self.riseTime = os.clock(), seconds
	self:play("rise")
end

-- Towers over everything, for as long as her ultimate takes.
function Nocturne:loom(on)
	self.looming = on
	self:_grow()
end

function Nocturne:_grow()
	self.grown = (self.salvation and SALVATION or 1) * (self.looming and LOOMING or 1)
end

-- Back to hovering.
function Nocturne:rest(seconds)
	self.from, self.motion, self.began, self.hold = self.pose, { { math.max(seconds or 0.3, 0.01), 0, 0, 0, 0, 0, 0 } }, os.clock(), nil
end

-- The more Grief she carries, the brighter her glass and her lantern. At the most she is in the Salvation State:
-- taller, darker and wrapped in shadow. Returns whether she has just entered it.
function Nocturne:setGrief(grief, max)
	local salvation = grief >= max
	local entered = salvation and not self.salvation
	self.salvation = salvation
	self:_grow()
	local shine = salvation and 3 or 0.6 + grief / max
	for _, glass in self.glass do
		Effects.tween(glass, 0.6, { Color = salvation and SHADOW or CALM, EmissiveStrength = shine })
	end
	Effects.tween(self.light, 0.4, { Brightness = salvation and 4 or 1 + grief / max * 1.5, Range = salvation and 20 or 12 })
	self.motes.Rate = salvation and 26 or 5 + grief
	self.shadow.Rate = salvation and 22 or 7
	return entered
end

local function poseAt(from, keys, time)
	local last, lastTime = from, 0
	for _, key in keys do
		local pose = { select(2, table.unpack(key)) }
		if time < key[1] then
			local t = TweenService:GetValue((time - lastTime) / (key[1] - lastTime), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			for i, value in pose do pose[i] = last[i] + (value - last[i]) * t end
			return pose
		end
		last, lastTime = pose, key[1]
	end
	return last, true
end

-- Called every frame.
function Nocturne:update(now)
	if self.motion then
		local ended
		self.pose, ended = poseAt(self.from, self.motion, now - self.began)
		if ended and not self.hold then self.motion = nil end
	end
	if self.size ~= self.grown then
		local step = self.size + (self.grown - self.size) * 0.12
		self:_resize(math.abs(self.grown - step) < 0.002 and self.grown or step)
	end

	local lean, left, right, reach, wings, lift = table.unpack(self.pose)
	if self.risingSince then
		local t = (now - self.risingSince) / self.riseTime
		if t >= 1 then self.risingSince = nil else lift -= DEEP * (1 - TweenService:GetValue(t, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)) end
	end
	local breath, beat = math.sin(now * 0.9), math.sin(now * 1.5)
	local size = SCALE * self.size
	local body = self.anchor * CFrame.new(0, HOVER * self.size + lift + breath * 0.35, 0) * CFrame.Angles(rad(-lean), 0, 0)
	for _, info in self.parts do
		local rest = info.rest
		local place = rest
		if info.hinge then
			local side = info.side
			local turn = info.isArm
				and CFrame.Angles(0, rad(side * (reach + breath * 2)), 0) * CFrame.Angles(0, 0, rad(side * ((side < 0 and left or right) + beat * 2.5)))
				or CFrame.Angles(0, rad(side * (wings + beat * 9)), 0) * CFrame.Angles(0, 0, rad(side * beat * 2))
			place = CFrame.new(info.hinge) * turn * CFrame.new(-info.hinge) * rest
		end
		info.part.CFrame = body * CFrame.new(place.Position * size) * place.Rotation
	end
	self.lantern.CFrame = self.spot * CFrame.new(0, 1 + LANTERN / 2 + math.sin(now * 1.6) * 0.2, 0) * CFrame.Angles(rad(math.sin(now * 1.1) * 3), rad(now * 14 % 360), rad(math.cos(now * 1.3) * 3))
end

return Nocturne
