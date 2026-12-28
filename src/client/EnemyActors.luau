-- Enemies on screen. Their models have a body and two loose arms, so their motion is written here instead of
-- coming from animation clips. Same methods as a hero from CharacterModels.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EnemyModels = require(ReplicatedStorage.Shared.EnemyModels)
local Keys = require(script.Parent.Keys)

local EnemyActors = {}
local Enemy = {}
Enemy.__index = Enemy

-- Keys are { time, lean, left arm, right arm, lift }: degrees forward (arms swing from the shoulder), then studs up.
-- A motion starts from whatever pose the enemy is in.
local MOTIONS = {
	basic = { hit = 0.3, keys = { { 0.2, -14, -20, 95, 0.4 }, { 0.32, 24, 10, -30, 0 }, { 0.45, 20, 10, -25, 0 }, { 0.95, 0, 0, 0, 0 } } },
	skill = { hit = 0.5, keys = { { 0.36, -20, 140, 140, 1.6 }, { 0.52, 28, -25, -25, -0.2 }, { 0.75, 24, -20, -20, -0.2 }, { 1.3, 0, 0, 0, 0 } } },
	taunt = { hit = 0, keys = { { 0.35, -14, 115, 115, 0.5 }, { 0.65, -10, 130, 130, 0.5 }, { 1.15, 0, 0, 0, 0 } } },
	hurt = { hit = 0, keys = { { 0.07, -20, 30, 30, 0.2 }, { 0.5, 0, 0, 0, 0 } } },
	reel = { hit = 0, keys = { { 0.08, -28, 44, 40, 0.3 }, { 0.42, 27, 8, 4, -0.1 }, { 0.9, 23, 4, 0, -0.1 }, { 2, 25, 5, 2, -0.1 }, { 2.7, 0, 0, 0, 0 } } },
	fall = { hit = 0, keys = { { 0.08, -26, 50, 50, 0.3 }, { 0.3, -34, 80, 70, 0.5 }, { 0.5, -30, 60, 50, 0.1 } } },
}
local STILL = { 0, 0, 0, 0 }
local BACK = { { 0.3, 0, 0, 0, 0 } }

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
		spot = CFrame.new(), phase = math.random() * 6, floats = id == "DriftShade", pose = STILL, speed = STILL,
	}, Enemy)
end

function Enemy:start() end

function Enemy:place(spot)
	self.spot = spot
end

function Enemy:_move(keys)
	self.from, self.fromSpeed = self.pose, self.speed
	self.keys, self.began = keys, os.clock()
end

function Enemy:play(name)
	local motion = MOTIONS[name]
	self:_move(motion.keys)
	return motion.hit, motion.keys[#motion.keys][1]
end

-- Goes down for good. Returns how long that takes.
function Enemy:fall()
	local _, length = self:play("fall")
	return length
end

function Enemy:rest() self:_move(BACK) end
function Enemy:run() end

-- Called every frame.
function Enemy:update(now)
	if self.keys then
		local ended
		self.pose, self.speed, ended = Keys.at(self.from, self.fromSpeed, self.keys, now - self.began)
		if ended then self.keys = nil end
	end
	local lean, left, right, lift = table.unpack(self.pose)
	-- Between their moves they breathe and sway a little, those that float more than those that stand
	local breath, sway = math.sin(now * 1.8 + self.phase), math.sin(now * 0.8 + self.phase * 2)
	if self.floats then lift += 0.35 + breath * 0.25 end
	lean += math.sin(now * 1.8 + self.phase - 0.8) * 1.3
	left += breath * 5
	right += math.sin(now * 1.8 + self.phase + 0.7) * 5

	local turn = self.floats and CFrame.Angles(math.rad(-lean), math.rad(sway * 5), math.rad(sway * 2.5)) or CFrame.Angles(math.rad(-lean), math.rad(sway * 2.5), 0)
	local body = self.spot * CFrame.new(0, lift, 0) * turn * self.bodyOffset
	self.model.Body.CFrame = body
	for side, arm in self.arms do
		local angle = math.rad(side == "LeftArm" and left or right)
		arm.part.CFrame = body * arm.rest * arm.shoulder * CFrame.Angles(angle, 0, 0) * arm.shoulder:Inverse()
	end
end

return EnemyActors
