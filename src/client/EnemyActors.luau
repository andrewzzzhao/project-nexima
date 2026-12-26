-- Enemies on screen. Their models have a body and two loose arms, so their motion is written here instead of
-- coming from animation clips. Same methods as a hero from CharacterModels.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local EnemyModels = require(ReplicatedStorage.Shared.EnemyModels)

local EnemyActors = {}
local Enemy = {}
Enemy.__index = Enemy

-- Keys are { time, lean, left arm, right arm, lift }: degrees forward (arms swing from the shoulder), then studs up.
local MOTIONS = {
	basic = { hit = 0.3, keys = { { 0, 0, 0, 0, 0 }, { 0.2, -14, -20, 95, 0.4 }, { 0.32, 24, 10, -30, 0 }, { 0.45, 20, 10, -25, 0 }, { 0.75, 0, 0, 0, 0 } } },
	skill = { hit = 0.5, keys = { { 0, 0, 0, 0, 0 }, { 0.36, -20, 140, 140, 1.6 }, { 0.52, 28, -25, -25, -0.2 }, { 0.75, 24, -20, -20, -0.2 }, { 1.1, 0, 0, 0, 0 } } },
	taunt = { hit = 0, keys = { { 0, 0, 0, 0, 0 }, { 0.3, -14, 115, 115, 0.5 }, { 0.65, -10, 130, 130, 0.5 }, { 1, 0, 0, 0, 0 } } },
	hurt = { hit = 0, keys = { { 0, 0, 0, 0, 0 }, { 0.07, -20, 30, 30, 0.2 }, { 0.4, 0, 0, 0, 0 } } },
}

-- Pass a model to bring one that already stands in the world to life.
function EnemyActors.create(id, model)
	model = model or EnemyModels.create(id)
	local body = model.Body
	local arms = {}
	for _, side in { "LeftArm", "RightArm" } do
		local arm = model[side]
		arms[side] = { part = arm, rest = body.CFrame:ToObjectSpace(arm.CFrame), shoulder = CFrame.new(0, arm.Size.Y * 0.42, 0) }
	end
	return setmetatable({
		id = id, model = model, outline = model:FindFirstChildOfClass("Highlight"),
		arms = arms, bodyOffset = model:GetPivot():ToObjectSpace(body.CFrame),
		spot = CFrame.new(), phase = math.random() * 6, floats = id == "DriftShade",
	}, Enemy)
end

function Enemy:start() end

function Enemy:place(spot)
	self.spot = spot
end

function Enemy:play(name)
	local motion = MOTIONS[name]
	self.motion, self.began = motion, os.clock()
	return motion.hit, motion.keys[#motion.keys][1]
end

function Enemy:rest() self.motion = nil end
function Enemy:run() end

local function pose(keys, time)
	for i = 2, #keys do
		local a, b = keys[i - 1], keys[i]
		if time <= b[1] then
			local t = TweenService:GetValue((time - a[1]) / (b[1] - a[1]), Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
			return a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, a[4] + (b[4] - a[4]) * t, a[5] + (b[5] - a[5]) * t
		end
	end
	return nil
end

-- Called every frame.
function Enemy:update(now)
	local lean, left, right, lift
	if self.motion then
		lean, left, right, lift = pose(self.motion.keys, now - self.began)
		if not lean then self.motion = nil end
	end
	lean, left, right, lift = lean or 0, left or 0, right or 0, lift or 0
	local breath = math.sin(now * 1.8 + self.phase)
	if self.floats then lift += 0.35 + breath * 0.25 end
	left += breath * 5
	right += math.sin(now * 1.8 + self.phase + 0.7) * 5

	local body = self.spot * CFrame.new(0, lift, 0) * CFrame.Angles(math.rad(-lean), 0, 0) * self.bodyOffset
	self.model.Body.CFrame = body
	for side, arm in self.arms do
		local angle = math.rad(side == "LeftArm" and left or right)
		arm.part.CFrame = body * arm.rest * arm.shoulder * CFrame.Angles(angle, 0, 0) * arm.shoulder:Inverse()
	end
end

return EnemyActors
