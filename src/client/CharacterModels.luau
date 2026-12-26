-- Heroes on screen: the model, its outline, its animation clips and its blinking.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Clips = require(Shared.Data.Animations)
local Characters = require(Shared.Data.Characters)
local Colors = require(Shared.Data.Colors)
local Outline = require(Shared.Outline)
local Archer = require(script.Parent.Archer)

local BLINK_TIME = 0.07 -- seconds for the eyes to close, and again to open

local CharacterModels = {}
local Hero = {}
Hero.__index = Hero

local animations = {}
for name, clip in Clips do
	local animation = Instance.new("Animation")
	animation.Name, animation.AnimationId = name, clip.id
	animations[name] = animation
end

-- Downloads every clip and model early, so the first battle doesn't start frozen.
function CharacterModels.preload()
	local list = { Shared.Models }
	for _, animation in animations do table.insert(list, animation) end
	ContentProvider:PreloadAsync(list)
end

-- A streak of light behind the weapon while it swings.
local function addTrail(model, color)
	local weapon = model.Weapon
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = weapon.Tip, weapon.Base
	trail.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.35), color)
	trail.Transparency = NumberSequence.new(0.35, 1)
	trail.LightEmission, trail.LightInfluence, trail.Brightness = 0.5, 0, 1.3
	trail.Lifetime = 0.16
	trail.Enabled = false
	trail.Parent = weapon
	return trail
end

-- Put hero.model somewhere in the world, then call hero:start().
function CharacterModels.create(id)
	local model = Shared.Models.Heroes[id]:Clone()
	model.PrimaryPart = model.HumanoidRootPart
	if not model.Humanoid:FindFirstChildOfClass("Animator") then Instance.new("Animator", model.Humanoid) end
	local color = Colors(Characters[id]).color
	local grip = model.Weapon:FindFirstChildOfClass("Weld")
	local pointsForward = grip.Part0.Name == "RightHand" and math.abs(grip.C0.YVector.Z) > 0.9 -- not shields, orbs and spears
	return setmetatable({
		id = id, def = Characters[id], model = model, outline = Outline(model),
		grip = pointsForward and grip, held = grip.C0, tipped = 0,
		trail = addTrail(model, color),
		archer = model.Weapon:FindFirstChild("StringRest") and Archer.new(model, color), -- only for heroes with a bow
		tracks = {}, spot = CFrame.new(), turn = 0,
	}, Hero)
end

function Hero:_track(name)
	if not self.tracks[name] then
		local looped = Clips[name].loop == true
		local track = self.model.Humanoid.Animator:LoadAnimation(animations[name])
		track.Looped = looped
		track.Priority = looped and Enum.AnimationPriority.Idle or Enum.AnimationPriority.Action
		self.tracks[name] = track
	end
	return self.tracks[name]
end

function Hero:start()
	self:_track(self.def.moves.idle):Play(0)
	for _, clip in self.def.moves do self:_track(clip) end
	task.spawn(CharacterModels.blink, self.model)
end

-- Makes a hero blink now and then, until the model is removed. The eyes are set in every frame, right after the
-- animations, because Roblox's animations for walking characters move the eyes too, with a slow blink of their own.
function CharacterModels.blink(model)
	local face = model:WaitForChild("Head"):FindFirstChildOfClass("FaceControls")
	local left = 0 -- seconds until the eyes are shut
	while face and model.Parent do
		left -= RunService.PreSimulation:Wait()
		if left < -BLINK_TIME then left = math.random() * 3 + 1.5 end
		local closed = math.max(0, 1 - math.abs(left) / BLINK_TIME)
		face.LeftEyeClosed, face.RightEyeClosed = closed, closed
	end
end

-- The spot is on the ground between the feet.
function Hero:place(spot)
	self.spot = spot
	self.model:PivotTo(spot * CFrame.Angles(0, math.rad(self.turn), 0))
end

function Hero:_setTurn(degrees)
	if self.turn == degrees then return end
	self.turn = degrees
	self:place(self.spot)
	self.trail:Clear()
end

-- Turns the weapon from pointing forward towards pointing along the arm (90 degrees), for poses with the arm raised.
function Hero:_tip(degrees)
	if not self.grip or self.tipped == degrees then return end
	self.tipped = degrees
	TweenService:Create(self.grip, TweenInfo.new(0.25), { C0 = CFrame.Angles(-math.rad(degrees), 0, 0) * self.held }):Play()
end

-- Plays a clip once, then goes back to standing. Returns the seconds until the blow lands and until the clip ends.
-- With hold, the hero freezes at the end of the clip until the next one. Archers pull their bow during a clip with an
-- aim; call archer:release() when the arrow should fly.
function Hero:play(name, hold)
	local clip, track = Clips[name], self:_track(name)
	local speed = clip.speed or 1
	local fade = clip.turn and 0 or 0.1
	if self.playing and self.playing ~= track then self.playing:Stop(fade) end
	track:Play(fade, 1, speed)
	track.TimePosition = clip.from
	self:_setTurn(clip.turn or 0)
	self:_tip(clip.tip or 0)
	self.playing = track
	self.trail.Enabled = clip.hit ~= nil and not self.archer

	local length = (clip.to - clip.from) / speed
	if self.archer then
		if clip.aim then
			self.archer:draw((self.spot * CFrame.Angles(math.rad(clip.aim), 0, 0)).LookVector, (clip.hit - clip.from) / speed)
		else
			self.archer:relax(0.15)
		end
	end
	local token = {}
	self.token = token
	task.delay(length, function()
		if self.token ~= token then return end
		if hold then
			track:AdjustSpeed(0)
		else
			self:rest(clip.turn and 0 or 0.25)
		end
	end)
	return (clip.hit or clip.to) / speed - clip.from / speed, length
end

-- Back to standing.
function Hero:rest(fade)
	self.token = nil
	if self.playing then self.playing:Stop(fade or 0.2) end
	self.playing = nil
	self.trail.Enabled = false
	self:_setTurn(0)
	self:_tip(0)
	if self.archer then self.archer:relax(fade or 0.2) end
end

function Hero:run(on)
	local track = self:_track("run")
	if on then track:Play(0.08, 1, Clips.run.speed) else track:Stop(0.1) end
end

function Hero:update() end -- clips do all the moving; enemies need this

return CharacterModels
