-- Heroes on screen: the model, its outline, its animation clips, its face, and the light in its glass and stars.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Acts = require(Shared.Data.Acts)
local Clips = require(Shared.Data.Animations)
local Characters = require(Shared.Data.Characters)
local Colors = require(Shared.Data.Colors)
local Outline = require(Shared.Outline)
local Acting = require(script.Parent.Acting)
local Archer = require(script.Parent.Archer)
local Audio = require(script.Parent.Audio)
local Drape = require(script.Parent.Drape)
local Effects = require(script.Parent.Effects)
local Fingers = require(script.Parent.Fingers)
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
	local idle = Characters[id].moves.idle -- the name of a clip or an act
	local held, rested = grip.C0, pointsForward and Clips[idle] and Clips[idle].tip or 0 -- rested: how it is held while standing
	grip.C0 = tilt(rested) * held
	local glows = {} -- surfaces that have a light of their own, and how bright it is
	for _, surface in model:GetDescendants() do
		if surface:IsA("SurfaceAppearance") and surface.Name == "Glow" then glows[surface] = surface.EmissiveStrength end
	end
	local self = setmetatable({
		id = id, def = Characters[id], model = model, outline = Outline(model), color = color,
		grip = pointsForward and grip, held = held, tipped = rested, rested = rested,
		trails = addTrails(model, color),
		archer = model.Weapon:FindFirstChild("StringRest") and Archer.new(model, color), -- only for heroes with a bow
		motion = Motion.new(model), acting = Acting.new(model, Acts[idle] or Acts.plain), stance = Acts[idle], fingers = Fingers.new(model),
		tracks = {}, glows = glows, spot = CFrame.new(),
	}, Hero)
	self.acting.onCue = function(cue) self:_cue(cue) end
	return self
end

-- What else happens at a moment of an act (see Data.Acts): sounds, particles, and a star that stays until the next act.
function Hero:_cue(cue)
	if cue.sound then Audio.play(cue.sound, cue.pitch, cue.volume) end
	if not (cue.burst or cue.star) then return end
	local part = self.model:FindFirstChild(cue.at or "")
	local height = cue.up or 0
	if cue.burst then Effects.burst((part and part.Position or self:below()) + Vector3.yAxis * height, cue.burst, cue.color or self.color, cue.count or 1, cue.size) end
	if cue.star then self.starOff = Effects.twinkle(part, height, self.color, cue.star) end
end

function Hero:_starOut()
	if self.starOff then self.starOff() end
	self.starOff = nil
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
	local idle = not self.stance and self:_track(self.def.moves.idle)
	if self.stance then
		self.acting:rest(0)
		self.motion:perform(self.acting)
	elseif not idle.IsPlaying then
		idle:Play(0, 1, 0.94 + math.random() * 0.12)
		idle.TimePosition = math.random() * 3 -- or the whole team would breathe in step
		self.motion:stand(idle)
	end
	for _, name in self.def.moves do
		if Clips[name] then self:_track(name) end
	end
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
		if self.fingers then self.fingers:step(dt) end
		if self.archer then self.archer:step(self:_bow()) end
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

-- The point that the hero's body is above. Acts can carry it away from the spot.
function Hero:below()
	return self.motion.acting and self.spot * self.acting.away or self.spot.Position
end

function Hero:cut()
	for _, trail in self.trails do trail:Clear() end
end

function Hero:_streak(on)
	for _, trail in self.trails do trail.Enabled = on end
end

-- How an act wants the bow to be held.
function Hero:_bow()
	if not self.motion.acting then return 0, 0 end
	local weapon = self.acting.weapon
	return weapon[1], weapon[2]
end

function Hero:_tip(degrees)
	if not self.grip or self.tipped == degrees then return end
	self.tipped = degrees
	TweenService:Create(self.grip, TweenInfo.new(0.25), { C0 = tilt(degrees) * self.held }):Play()
end

-- Plays a clip or an act once, then goes back to standing: one with this name, or what the hero has for a move with this name
-- (see Data.Characters). Returns the seconds until the blow lands and until it ends.
-- With hold, the hero stays in the last pose, breathing, until the next one. With cut, an act starts right in its first pose,
-- because nobody sees the one before. Archers pull their bow during a move with an aim (from draw seconds on, if it says so);
-- call archer:release() when the arrow should fly.
function Hero:play(name, hold, cut)
	local token = {}
	self.token = token
	self:_starOut()
	name = self.def.moves[name] or name
	local act, clip = Acts[name], Clips[name]
	local info = act or clip
	local from, speed = info.from or 0, info.speed or 1
	local windUp = info.hit and (info.hit - from) / speed
	local track = not act and self:_track(name)
	if self.playing and self.playing ~= track then self.playing:Stop(0) end
	if act then
		local fresh = cut or not self.motion.acting -- a clip has moved the hero until now
		self.acting:play(act, fresh)
		self.motion:perform(self.acting)
		self.motion:free()
		self.motion:change(fresh and not cut and 0.25 or 0)
	else
		track:Play(0, 1, speed)
		track.TimePosition = from
		self.motion:perform(nil)
		-- Motion melts the poses into each other, in time for the blow
		self.motion:change(windUp and math.clamp(windUp * 0.85, 0.12, clip.turn and 0.5 or 0.32) or 0.1, clip.turn)
		self.motion:follow(track, clip, hold)
	end
	self:_tip(info.tip or info.hit and 0 or self.rested)
	self:_shine(info.shine or info.hit and SHINE or 1, windUp or 0.3)
	self:_look(info.face)
	if self.fingers then self.fingers:close(info.fists) end
	self.playing = track or nil
	self:_streak(info.hit ~= nil and not self.archer)

	local length = (info.to - from) / speed
	if self.archer then
		if info.aim then
			local wait = info.draw or 0
			if wait > 0 then self.archer:relax(wait) end -- from the shot that she was ready for until now
			task.delay(wait, function()
				if self.token == token then self.archer:draw((self.spot * CFrame.Angles(math.rad(info.aim), 0, 0)).LookVector, (windUp or length) - wait, act ~= nil, info.pull) end
			end)
		else
			self.archer:relax(0.3)
		end
	end
	task.delay(length, function()
		if self.token == token and not hold then self:rest(info.turn and 0.6) end
	end)
	return windUp or length, length
end

-- The face of a hero who has several: one of them, or a list of { seconds, face } for one move. nil is the usual one.
function Hero:_look(face)
	local token = self.token
	for _, change in type(face) == "table" and face or { { 0, face } } do
		local function look() self.model:SetAttribute("Face", change[2]) end
		if change[1] == 0 then look() else task.delay(change[1], function() if self.token == token then look() end end) end
	end
end

-- Back to standing, within some seconds.
function Hero:rest(seconds)
	seconds = seconds or 0.45
	self.token = nil
	self:_starOut()
	if self.playing then self.playing:Stop(0) end
	self.playing = nil
	self.motion:free()
	if self.stance then
		local fresh = not self.motion.acting
		self.acting:rest(fresh and 0 or seconds)
		self.motion:perform(self.acting)
		self.motion:change(fresh and seconds or 0)
	else
		self.motion:perform(nil)
		self.motion:change(seconds)
	end
	self:_streak(false)
	self:_tip(self.rested)
	self:_shine(1, 0.6)
	self:_look(nil)
	if self.fingers then self.fingers:close(nil) end
	if self.archer then self.archer:relax(seconds * 0.8) end
end

function Hero:run(on)
	local track = self:_track("run")
	if on == track.IsPlaying then return end
	if on then track:Play(0, 1, Clips.run.speed) else track:Stop(0) end
	if self.playing then return end
	if on then
		self.motion:perform(nil)
		self.motion:change(0.12)
	elseif self.stance then
		self:rest(0.25)
	else
		self.motion:change(0.25)
	end
end

-- Goes down for good. Returns how long that takes.
function Hero:fall()
	if not self.def.moves.fall then return 0 end
	local _, length = self:play("fall", true)
	return length
end

function Hero:update() end -- clips do all the moving; enemies need this

return CharacterModels
