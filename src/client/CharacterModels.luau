-- Heroes on screen: the model, its outline, its animation clips, its face, and the light in its glass and stars.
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
local Drape = require(script.Parent.Drape)
local Motion = require(script.Parent.Motion)

local BLINK_TIME = 0.07 -- seconds for the eyes to close, and again to open
local SHINE = 5 -- how many times brighter glass and stars get during a move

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

-- Streaks of light behind the weapon while it swings: a pale one along its whole length, and a thin bright one at its tip.
local function addTrails(model, color)
	local weapon, trails = model.Weapon, {}
	local edge = Instance.new("Attachment")
	edge.Name, edge.Position = "Edge", weapon.Tip.Position:Lerp(weapon.Base.Position, 0.1)
	edge.Parent = weapon
	for i, info in { { weapon.Base, 0.35, 0.5, 0.14 }, { edge, 0.85, 0, 0.24 } } do -- the other end, how white, how clear, seconds
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = weapon.Tip, info[1]
		trail.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), info[2]), color)
		trail.Transparency = NumberSequence.new(info[3], 1)
		trail.LightEmission, trail.LightInfluence, trail.Brightness = 0.5, 0, 1.3
		trail.Lifetime = info[4]
		trail.Enabled = false
		trail.Parent = weapon
		trails[i] = trail
	end
	return trails
end

-- The turn of a weapon in the hand: from pointing forward towards pointing along the arm (90 degrees), for poses with the arm
-- raised, or back along it (-90), which is upright if the arm hangs down.
local function tilt(degrees) return CFrame.Angles(-math.rad(degrees), 0, 0) end

-- Put hero.model somewhere in the world, then call hero:start().
function CharacterModels.create(id)
	local model = Shared.Models.Heroes[id]:Clone()
	model.PrimaryPart = model.HumanoidRootPart
	if not model.Humanoid:FindFirstChildOfClass("Animator") then Instance.new("Animator", model.Humanoid) end
	local color = Colors(Characters[id]).color
	local grip = model.Weapon:FindFirstChildOfClass("Weld")
	local pointsForward = grip.Part0.Name == "RightHand" and math.abs(grip.C0.YVector.Z) > 0.9 -- not shields, orbs and spears
	local held, rested = grip.C0, pointsForward and Clips[Characters[id].moves.idle].tip or 0 -- rested: how it is held while standing
	grip.C0 = tilt(rested) * held
	local glows = {} -- surfaces that have a light of their own, and how bright it is
	for _, surface in model:GetDescendants() do
		if surface:IsA("SurfaceAppearance") and surface.Name == "Glow" then glows[surface] = surface.EmissiveStrength end
	end
	return setmetatable({
		id = id, def = Characters[id], model = model, outline = Outline(model),
		grip = pointsForward and grip, held = held, tipped = rested, rested = rested,
		trails = addTrails(model, color),
		archer = model.Weapon:FindFirstChild("StringRest") and Archer.new(model, color), -- only for heroes with a bow
		motion = Motion.new(model), tracks = {}, glows = glows, spot = CFrame.new(),
	}, Hero)
end

function Hero:_track(name)
	if not self.tracks[name] then
		local looped = Clips[name].loop == true
		local track = self.model.Humanoid.Animator:LoadAnimation(animations[name])
		track.Looped = looped
		-- Clips of the same priority would mix, and a run that is half standing looks like sliding
		track.Priority = Enum.AnimationPriority[name == "run" and "Movement" or looped and "Idle" or "Action"]
		self.tracks[name] = track
	end
	return self.tracks[name]
end

function Hero:start()
	local idle = self:_track(self.def.moves.idle)
	if not idle.IsPlaying then
		idle:Play(0, 1, 0.94 + math.random() * 0.12)
		idle.TimePosition = math.random() * 3 -- or the whole team would breathe in step
		self.motion:stand(idle)
	end
	for _, clip in self.def.moves do self:_track(clip) end
	task.spawn(CharacterModels.enliven, self.model)
	if self.connection then return end
	-- Right after the clips have set the joints. The bow comes last, or her arrows would miss.
	self.connection = RunService.PreSimulation:Connect(function(dt)
		if not self.model:IsDescendantOf(workspace) then
			self.connection:Disconnect()
			self.connection = nil
			return
		end
		self.motion:step(dt)
		if self.archer then self.archer:step() end
		self.motion:finish(self.archer and self.archer.active)
	end)
end

-- What no clip does, until the model is removed: cloth and hair swing, and the hero blinks now and then. Most heroes
-- have FaceControls. Others have several faces, one of them visible, and their attribute Face says which.
function CharacterModels.enliven(model)
	Drape.start(model)
	local controls = model.Head:FindFirstChildOfClass("FaceControls")
	local faces, shown = {}, "Open"
	for _, part in model:GetChildren() do
		local name = string.match(part.Name, "^Face(%a+)$")
		if name then
			faces[name] = part
			part.Transparency = name == shown and 0 or 1
		end
	end
	local left = 0 -- seconds until the eyes are shut
	while (controls or faces.Open) and model.Parent do
		-- In every frame, right after the animations: Roblox's clips for walking characters move the eyes too
		left -= RunService.PreSimulation:Wait()
		if left < -BLINK_TIME then left = math.random() * 3 + 1.5 end
		local closed = math.max(0, 1 - math.abs(left) / BLINK_TIME)
		if controls then
			controls.LeftEyeClosed, controls.RightEyeClosed = closed, closed
		else
			local face = model:GetAttribute("Face") or closed > 0.4 and "Closed" or "Open"
			if face ~= shown then
				faces[shown].Transparency, faces[face].Transparency = 1, 0
				shown = face
			end
		end
	end
end

-- Makes glass and stars shine brighter, or as usual again (1), within some seconds.
function Hero:_shine(times, seconds)
	for surface, strength in self.glows do TweenService:Create(surface, TweenInfo.new(seconds), { EmissiveStrength = strength * times }):Play() end
end

-- The spot is on the ground between the feet. After a jump to somewhere else, call hero:cut(), or the weapon would leave a
-- streak from the old place to the new one.
function Hero:place(spot)
	self.spot = spot
	self.model:PivotTo(spot)
end

function Hero:cut()
	for _, trail in self.trails do trail:Clear() end
end

function Hero:_streak(on)
	for _, trail in self.trails do trail.Enabled = on end
end

function Hero:_tip(degrees)
	if not self.grip or self.tipped == degrees then return end
	self.tipped = degrees
	TweenService:Create(self.grip, TweenInfo.new(0.25), { C0 = tilt(degrees) * self.held }):Play()
end

-- Plays a clip once, then goes back to standing. Returns the seconds until the blow lands and until the clip ends.
-- With hold, the hero stays in the last pose, breathing, until the next clip. Archers pull their bow during a clip with
-- an aim; call archer:release() when the arrow should fly.
function Hero:play(name, hold)
	local clip, track = Clips[name], self:_track(name)
	local speed = clip.speed or 1
	local windUp = clip.hit and (clip.hit - clip.from) / speed
	if self.playing and self.playing ~= track then self.playing:Stop(0) end
	track:Play(0, 1, speed)
	track.TimePosition = clip.from
	-- Motion melts the poses into each other, in time for the blow
	self.motion:change(windUp and math.clamp(windUp * 0.85, 0.12, clip.turn and 0.5 or 0.32) or 0.1, clip.turn)
	self.motion:follow(track, clip, hold)
	self:_tip(clip.tip or clip.hit and 0 or self.rested)
	self:_shine(clip.hit and SHINE or 1, windUp or 0.3)
	self.model:SetAttribute("Face", clip.face)
	self.playing = track
	self:_streak(clip.hit ~= nil and not self.archer)

	local length = (clip.to - clip.from) / speed
	if self.archer then
		if clip.aim then
			self.archer:draw((self.spot * CFrame.Angles(math.rad(clip.aim), 0, 0)).LookVector, windUp)
		else
			self.archer:relax(0.3)
		end
	end
	local token = {}
	self.token = token
	task.delay(length, function()
		if self.token == token and not hold then self:rest(clip.turn and 0.6) end
	end)
	return windUp or length, length
end

-- Back to standing, within some seconds.
function Hero:rest(seconds)
	seconds = seconds or 0.45
	self.token = nil
	if self.playing then self.playing:Stop(0) end
	self.playing = nil
	self.motion:free()
	self.motion:change(seconds)
	self:_streak(false)
	self:_tip(self.rested)
	self:_shine(1, 0.6)
	self.model:SetAttribute("Face", nil)
	if self.archer then self.archer:relax(seconds * 0.8) end
end

function Hero:run(on)
	local track = self:_track("run")
	if on == track.IsPlaying then return end
	if on then track:Play(0, 1, Clips.run.speed) else track:Stop(0) end
	if not self.playing then self.motion:change(on and 0.12 or 0.25) end
end

function Hero:update() end -- clips do all the moving; enemies need this

return CharacterModels
