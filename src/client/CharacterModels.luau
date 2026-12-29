-- Heroes on screen: the model, its outline, its animation clips, its face, and the light in its glass and stars.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Acts = require(Shared.Data.Acts)
local Clips = require(Shared.Data.Animations)
local Characters = require(Shared.Data.Characters)
local Colors = require(Shared.Data.Colors)
local Outline = require(Shared.Outline)
local Images = require(Shared.Data.Images)
local Acting = require(script.Parent.Acting)
local Archer = require(script.Parent.Archer)
local Audio = require(script.Parent.Audio)
local Drape = require(script.Parent.Drape)
local Effects = require(script.Parent.Effects)
local Faces = require(script.Parent.Faces)
local Fingers = require(script.Parent.Fingers)
local Motion = require(script.Parent.Motion)
local Strides = require(script.Parent.Strides)
local Strokes = require(script.Parent.Strokes)

local SHINE = 5 -- how strong the light along a weapon is for a blow, where 1 is none
local GLEAM = 0.7 -- how much of that light one sees

local CharacterModels = { quiet = false } -- with quiet nobody does more than to stand, for while somebody else acts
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

-- The light along a weapon during a move. It is a ribbon of its own and not in the skin of the weapon: whenever the look of any
-- surface on a hero changes, the engine draws their whole body late, up to a tenth of a second behind the weapon and the camera.
-- For the same reason heroes are taken out of the picture by Hero:vanish, and their faces change places (see Faces).
local function addGleam(model, color)
	local weapon = model.Weapon
	if not weapon:FindFirstChildOfClass("SurfaceAppearance") or weapon:FindFirstChild("StringRest") then return nil end
	local beam, way = Instance.new("Beam"), weapon.Tip.Position - weapon.Base.Position
	for name, place in { Attachment0 = weapon.Base.Position - way * 0.1, Attachment1 = weapon.Tip.Position + way * 0.16 } do -- longer, because it fades out
		local attachment = Instance.new("Attachment")
		attachment.Position = place
		attachment.Parent = weapon
		beam[name] = attachment
	end
	beam.Texture, beam.TextureMode, beam.TextureSpeed = Images.glow, Enum.TextureMode.Stretch, 0
	beam.Color, beam.Transparency = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.3)), NumberSequence.new(1)
	beam.LightEmission, beam.LightInfluence, beam.Brightness = 1, 0, 1.5
	beam.Width0, beam.Width1, beam.Segments, beam.FaceCamera, beam.ZOffset = 1.7, 1.7, 1, true, 0.3
	beam.Parent = weapon
	return { beam = beam, now = 0, goal = 0, rate = 0 }
end

-- The turn of a weapon in the hand: from pointing forward towards pointing along the arm (90 degrees), for poses with the arm
-- raised, or back along it (-90), which is upright if the arm hangs down.
local function tilt(degrees) return CFrame.Angles(-math.rad(degrees), 0, 0) end

-- What only a hero with a weapon has.
local function arm(model, color)
	local weapon = model.Weapon
	local weld, bow = weapon:FindFirstChildOfClass("Weld"), weapon:FindFirstChild("StringRest")
	return {
		grip = weld.Part0.Name == "RightHand" and weld, held = weld.C0, fist = weld.Part0:FindFirstChild("RightGripAttachment"),
		pointsForward = math.abs(weld.C0.YVector.Z) > 0.9, -- not spears, which point along the arm
		orbit = weld.Part0.Name == "LeftHand" and not bow and weld, -- of what floats beside the hand
		trails = addTrails(model, color), gleam = addGleam(model, color),
		archer = bow and Archer.new(model, color), -- only for heroes with a bow
	}
end

-- Put hero.model somewhere in the world, then call hero:start(). strolls: the acts of a hero who is out for a walk (see
-- Data.Strolls). They leave the weapon at home.
function CharacterModels.create(id, strolls)
	local model = Shared.Models.Heroes[id]:Clone()
	model.PrimaryPart = model.HumanoidRootPart
	model.Humanoid:Destroy() -- nobody walks them. The controller also moves the muscles of their face in time
	local animator = Instance.new("Animator")
	animator.Parent = Instance.new("AnimationController", model)
	local color = Colors(Characters[id]).color
	if strolls then model.Weapon:Destroy() end
	local self = setmetatable(strolls and { trails = {} } or arm(model, color), Hero)
	local acts = strolls or Acts.of(id)
	for key, value in {
		id = id, def = Characters[id], model = model, animator = animator, outline = Outline(model), color = color,
		motion = Motion.new(model), acts = acts, acting = Acting.new(model, acts.idle), fingers = Fingers.new(model),
		tracks = {}, share = 1, spot = CFrame.new(), patience = 0, waited = 0,
	} do self[key] = value end
	self.acting.onCue = function(cue) self:_cue(cue) end
	self:_tip(0)
	self:_hold(1)
	return self
end

-- What else happens at a moment of an act (see Data.Acts): sounds, light behind the weapon, particles, and a star that stays
-- until the next act.
function Hero:_cue(cue)
	if self.silent then return end -- during a teammate's film
	if cue.sound then Audio.play(cue.sound, cue.pitch, cue.volume) end
	if cue.stroke then
		local place = CFrame.new(self:below()) * self.spot.Rotation * CFrame.new(cue.right or 0, cue.up, -(cue.front or 0))
		place *= CFrame.Angles(0, -math.rad(cue.turn or 0), 0) * CFrame.Angles(-math.rad(cue.lean or 0), 0, 0)
		Strokes[cue.stroke](place, cue.skin or self.def.element, self.color, cue.reach, cue)
	end
	if not (cue.burst or cue.star or cue.ripple or cue.burn) then return end
	local part = self.model:FindFirstChild(cue.at or "")
	local height = cue.up or 0
	local place = part and part.Position or self:below()
	if cue.along then place = part.Base.WorldPosition:Lerp(part.Tip.WorldPosition, cue.along) end
	if cue.burst then
		Effects.burst(place + Vector3.yAxis * height + self.spot.LookVector * (cue.front or 0), cue.burst, cue.color or self.color, cue.count or 1, cue.size, cue.nearer)
	end
	if cue.ripple then Effects.shockwave(Vector3.new(place.X, self:below().Y + 0.12, place.Z), cue.color or self.color, cue.ripple, 0.9) end
	if cue.star then self:_lasts(Effects.twinkle(part, height, self.color, cue.star)) end
	if cue.burn then self:_lasts(Effects.burn(part, cue.burn, cue.color or self.color, cue.size, cue.rate, height, cue.nearer), cue.till and cue.till - cue[1]) end
end

-- Something that goes on until the next act, or for some seconds. off ends it.
function Hero:_lasts(off, seconds)
	local before = self.starOff
	self.starOff = before and function() before() off() end or off
	if seconds then task.delay(seconds, off) end
end

function Hero:_starOut()
	if self.starOff then self.starOff() end
	self.starOff = nil
end

function Hero:_track(name)
	if not self.tracks[name] then
		local track = self.animator:LoadAnimation(animations[name])
		track.Looped, track.Priority = false, Enum.AnimationPriority.Action
		self.tracks[name] = track
	end
	return self.tracks[name]
end

function Hero:start()
	self.acting:rest(0)
	self.motion:perform(self.acting)
	if self.fingers then self.fingers:close(self.acts.idle.fists) end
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
		self.waited += dt
		if self.waited < self.patience then return end -- so many seconds from one pose to the next, for heroes who are far away
		dt, self.waited = math.min(self.waited, 0.1), 0
		if self.pace then -- slower than usual: the act began later, and less time has passed
			self.acting.began += dt * (1 - self.pace)
			dt *= self.pace
		end
		if CharacterModels.quiet then
			self.acting:wake()
			if self.fidget and self.fidget == self.token then self:rest(0.4) end
		elseif self.motion.acting and self.acting:bored() then
			local fidgets = self.acts.idle.fidgets
			self:play(fidgets[math.random(#fidgets)])
			self.fidget = self.token
		end
		self.motion:step(dt)
		self:_hold(dt)
		self:_glow(dt)
		if self.fingers then self.fingers:step(dt) end
		if self.archer then self.archer:step(self:_bow()) end
		self.motion:finish(self.archer and self.archer.active)
	end)
end

-- What no clip does, until the model is removed: cloth and hair swing, and the face lives.
function CharacterModels.enliven(model)
	Drape.start(model)
	Faces.live(model)
end

-- The light along the weapon gets so strong within some seconds: from 1, which is none, to SHINE.
function Hero:_shine(strength, seconds)
	local gleam = self.gleam
	if not gleam then return end
	gleam.goal = math.clamp((strength - 1) / (SHINE - 1), 0, 1)
	gleam.rate = math.abs(gleam.goal - gleam.now) / math.max(seconds, 0.01)
end

function Hero:_glow(dt)
	local gleam = self.gleam
	if not gleam or gleam.now == gleam.goal then return end
	gleam.now += math.clamp(gleam.goal - gleam.now, -gleam.rate * dt, gleam.rate * dt)
	gleam.beam.Transparency = NumberSequence.new(1 - GLEAM * gleam.now)
end

-- How much light there is left for them: 1 is all of it. Only for heroes who stand still, see addGleam.
function Hero:shade(share)
	if self.share == share then return end
	self.share = share
	for _, thing in self.model:GetDescendants() do
		if not thing:IsA("SurfaceAppearance") then continue end
		local color = thing:GetAttribute("Lit") or thing.Color
		thing:SetAttribute("Lit", color)
		thing.Color = Color3.new(color.R * share, color.G * share, color.B * share)
	end
end

-- The spot is on the ground between the feet. After a jump to somewhere else, call hero:cut(), or the weapon would leave a
-- streak from the old place to the new one.
function Hero:place(spot)
	self.spot = spot
	self.model:PivotTo(self.gone and spot.Rotation + self.gone or spot)
end

-- Takes the hero out of the picture: until this is called without a place their model waits there, whatever else they do.
function Hero:vanish(place)
	self.gone = place
	self:place(self.spot)
	self:cut()
end

-- Draws the hero some studs beside where they are, for a blink.
function Hero:shake(off)
	if not self.gone then self.model:PivotTo(self.spot + off) end
end

-- The point that the hero's body is above. Acts can carry it away from the spot.
function Hero:below()
	return self.motion.acting and self.spot * self.acting.away or self.spot.Position
end

function Hero:cut()
	for _, trail in self.trails do trail:Clear() end
end

-- Stands still for a blink in the middle of an act, which gives a blow its weight.
function Hero:stop(seconds) self.acting:stop(seconds) end

-- Begins some seconds later in the act that has just begun.
function Hero:skip(seconds) self.acting:skip(seconds) end

-- Stays in the last pose of the act, whatever was to come after it.
function Hero:stay() self.token = {} end

function Hero:_streak(on)
	for _, trail in self.trails do trail.Enabled = on end
end

-- How many degrees to their right the hero looks at the end of the act they are in.
function Hero:glance()
	local act = self.motion.acting and self.acting.act
	local head = act and act.head
	return head and head[#head][2] or 0
end

-- How an act wants the bow to be held.
function Hero:_bow()
	if not self.motion.acting then return 0, 0 end
	local weapon = self.acting.weapon
	return weapon[1], weapon[2]
end

function Hero:_tip(degrees) self.tipped = self.pointsForward and tilt(degrees) or CFrame.identity end

-- How the weapon lies in the hand: as an act needs it to point somewhere, or as the clip says. Others float.
function Hero:_hold(dt)
	if self.orbit then
		local floats = self.motion.acting and self.acting.orb and self.acting:floating() * self.orbit.C1
		self.lies = floats or self.lies and self.lies:Lerp(self.held, 1 - math.exp(-dt * 6)) or self.held -- a clip knows nothing of it
		self.orbit.C0 = self.lies
		return
	end
	if not self.grip then return end
	local goal, slant = self.tipped, self.motion.acting and self.acting.slant
	if slant then goal = CFrame.new(self.fist.Position) * slant * CFrame.new(-self.fist.Position) end
	self.lies = self.lies and self.lies:Lerp(goal, 1 - math.exp(-dt * 18)) or goal
	self.grip.C0 = self.lies * self.held
end

-- Plays an act or a clip once, then goes back to standing: one with this name, or what the hero has for a move with this name
-- (see Data.Characters), or an act itself. Returns the seconds until the blow lands and until it ends.
-- With hold, the hero stays in the last pose, breathing, until the next one. With cut, an act starts right in its first pose,
-- because nobody sees the one before. Archers pull their bow during a move with an aim (from draw seconds on, if it says so);
-- call archer:release() when the arrow should fly.
function Hero:play(name, hold, cut)
	local token = {}
	self.token = token
	self:_starOut()
	name = self.def.moves[name] or name
	local act, clip = type(name) == "table" and name or self.acts[name], Clips[name]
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
	self:_tip(info.tip or 0)
	self:_shine(info.shine or info.hit and SHINE or 1, windUp or 0.3)
	self:_look(info.face)
	if self.fingers then self.fingers:close(info.fists) end
	self.playing = track or nil
	self:_streak(info.hit ~= nil and not self.archer and not info.strokes)

	local length = (info.to - from) / speed
	if self.archer then
		self.archer:hover(info.hover == true)
		if info.aim then
			local wait = info.draw or 0
			if wait > 0 then self.archer:relax(wait) end -- from the shot that she was ready for until now
			task.delay(wait, function()
				if self.token == token then self.archer:draw((self.spot * CFrame.Angles(math.rad(info.aim), 0, 0)).LookVector, (windUp or length) - wait, act ~= nil, info.pull) end
			end)
		else
			self.archer:relax(cut and 0 or 0.3)
		end
	end
	task.delay(length, function()
		if self.token == token and not hold then self:rest(info.turn and 0.6) end
	end)
	return windUp or length, length
end

-- What the hero's face shows (see Faces): one expression, or a list of { seconds, expression } for one move. nil is the usual one.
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
	local fresh = not self.motion.acting
	self.acting:rest(fresh and 0 or seconds)
	self.motion:perform(self.acting)
	self.motion:change(fresh and seconds or 0)
	self:_streak(false)
	self:_tip(0)
	self:_shine(1, 0.6)
	self:_look(nil)
	if self.fingers then self.fingers:close(self.acts.idle.fists) end
	if self.archer then
		self.archer:hover(false)
		self.archer:relax(seconds * 0.8)
	end
end

-- Runs over some studs of ground, which take them so many seconds. next is the name of the act that begins on the way, lead
-- seconds before they are there: they come down on the foot that it starts from.
function Hero:run(way, seconds, next, lead)
	local act, stance = self.acts[next or ""] or self.acts.idle, self.acts.idle
	local left, right = (act.leftFoot or stance.leftFoot)[1], (act.rightFoot or stance.rightFoot)[1]
	local foot, row = "leftFoot", left
	if right[4] > left[4] then foot, row = "rightFoot", right end
	self:play(Strides.run(self.acts, self.acting.values, way / self.acting.scale, seconds, { foot, seconds - (lead or 0) + row[1], row[4] }), true)
end

-- Goes down for good. Returns how long that takes.
function Hero:fall()
	local _, length = self:play("fall", true)
	return length
end

function Hero:update() end -- clips do all the moving; enemies need this

return CharacterModels
