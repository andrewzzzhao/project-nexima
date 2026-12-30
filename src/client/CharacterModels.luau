-- Heroes on screen: the model, its outline, how it moves, its face, and the light in its glass and stars.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Acts = require(Shared.Data.Acts)
local Characters = require(Shared.Data.Characters)
local Colors = require(Shared.Data.Colors)
local Outline = require(Shared.Outline)
local Images = require(Shared.Data.Images)
local Acting = require(script.Parent.Acting)
local Apart = require(script.Parent.Apart)
local Archer = require(script.Parent.Archer)
local Audio = require(script.Parent.Audio)
local Blossoms = require(script.Parent.Blossoms)
local CameraRig = require(script.Parent.CameraRig)
local Doubles = require(script.Parent.Doubles)
local Drape = require(script.Parent.Drape)
local Effects = require(script.Parent.Effects)
local Faces = require(script.Parent.Faces)
local Fingers = require(script.Parent.Fingers)
local Strides = require(script.Parent.Strides)
local Strokes = require(script.Parent.Strokes)

local SHINE = 5 -- how strong the light along a weapon is for a blow, where 1 is none
local GLEAM = 0.7 -- how much of that light one sees
local FILL = 0.45 -- how much of a hero's own faint glow is left under a light
local FAINT = 0.36 -- what glows brighter than this is meant to be a light
local STRAINS = 1 -- seconds that a heavy blow weighs on them after they have got up from it
local CLENCH, CLENCHED = 0.1, 0.3 -- seconds before a blow that somebody clenches their teeth, and after it that they let go

-- With quiet nobody does more than to stand, for while somebody else acts. ready: preload is through
local CharacterModels = { quiet = false, ready = false }
local doubled = {} -- the heroes who have a copy that can stand in for them
local Hero = {}
Hero.__index = Hero

-- Downloads every model early, so the first battle doesn't start frozen.
function CharacterModels.preload()
	ContentProvider:PreloadAsync({ Shared.Models })
	CharacterModels.ready = true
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

-- What only a hero with a weapon has.
local function arm(model, color)
	local weapon = model.Weapon
	local weld, bow = weapon:FindFirstChildOfClass("Weld"), weapon:FindFirstChild("StringRest")
	return {
		grip = weld.Part0.Name == "RightHand" and weld, held = weld.C0, fist = weld.Part0:FindFirstChild("RightGripAttachment"),
		orbit = weld.Part0.Name == "LeftHand" and not bow and weld, whole = weapon.Size, less = 0, -- of what floats beside the hand
		shield = weld.Part0.Name == "LeftLowerArm" and weld,
		trails = addTrails(model, color), gleam = addGleam(model, color),
		archer = bow and Archer.new(model, color), -- only for heroes with a bow
	}
end

-- Put hero.model somewhere in the world, then call hero:start(). strolls: the acts of a hero who is out for a walk (see
-- Data.Strolls). They leave the weapon at home.
function CharacterModels.create(id, strolls)
	local model = Shared.Models.Heroes[id]:Clone()
	model.PrimaryPart = model.HumanoidRootPart
	Apart(model)
	Instance.new("Animator").Parent = Instance.new("AnimationController", model) -- it moves the muscles of their face in time
	local color = Colors(Characters[id]).color
	if strolls then model.Weapon:Destroy() end
	local self = setmetatable(strolls and { trails = {} } or arm(model, color), Hero)
	local acts = strolls or Acts.of(id)
	for key, value in {
		id = id, def = Characters[id], model = model, outline = Outline(model, color), color = color,
		acts = acts, acting = Acting.new(model, acts.idle), fingers = Fingers.new(model),
		share = 1, spot = CFrame.new(), patience = 0, waited = 0,
	} do self[key] = value end
	self.acting.onCue = function(cue) self:_cue(cue) end
	if acts.idle.rim then self:_rim(acts.idle.rim) end
	self.acting:rest(0) -- they stand from the beginning on, whatever they are asked to do before they start
	self:_hold(1)
	return self
end

-- Somebody in black is drawn by the light along their edges (rim in Data.Acts): the line around them has its colour, and lamps
-- go along with them. They only shine at them, because friends in white stand as close as that. It is there from the beginning
-- and never changes.
function Hero:_rim(rim)
	local root, spot = self.model.PrimaryPart, self.model:GetPivot()
	self.outline.OutlineColor = rim.color
	for _, lamp in rim.lamps do
		local place, light = Instance.new("Attachment"), Instance.new("SpotLight")
		place.CFrame = root.CFrame:ToObjectSpace(CFrame.lookAt(spot * Vector3.new(lamp[1], lamp[2], -lamp[3]), spot * Vector3.new(0, 3.2, 0)))
		light.Color, light.Brightness, light.Range, light.Angle, light.Face = rim.color, lamp[4], lamp[5], 120, Enum.NormalId.Front
		light.Parent, place.Parent = place, root
	end
end

-- Heroes glow faintly, for the sides of them that no light reaches. Where lamps or the sun shine on them, that much of it is
-- left: with all of it, white clothes would have no folds and faces no shape. Do this once, before one sees them, because
-- bodies whose glow changes are drawn late after a cut.
function Hero:soften()
	for _, surface in self.model:GetDescendants() do
		if surface:IsA("SurfaceAppearance") and surface.EmissiveStrength < FAINT then surface.EmissiveStrength *= FILL end
	end
end

-- Makes a copy of the hero that can stand in for them. It waits at a place, a CFrame.
function Hero:double(place, parent)
	self.twin = Doubles.new(self.model, place, parent)
	self.twin.edge = Outline(self.twin.body, self.color)
	doubled[self] = true
	self.model.Destroying:Once(function() doubled[self] = nil end)
end

-- Lamps that go along with the body stay with the copy: otherwise it would stand in the dark until the cut. way: from the body to it.
function Hero:_leaveLamps(way)
	local lamps = {}
	for _, lamp in self.model.PrimaryPart:GetDescendants() do
		if not lamp:IsA("Light") or not lamp.Parent:IsA("Attachment") then continue end
		local part = Effects.makePart(way * lamp.Parent.WorldCFrame, Vector3.one, 0.5)
		lamp:Clone().Parent = part
		table.insert(lamps, part)
	end
	self.twin.lamps = lamps
end

-- Out of the picture for a moment. If one saw them in the last picture, their copy goes on standing there until token is over.
function Hero:_wait(token)
	local twin = self.twin
	CameraRig.leave(self.model)
	if not self.jumped and not self.out then twin:note() end
	if twin.last then
		for _, key in { "FillColor", "FillTransparency", "OutlineColor", "OutlineTransparency" } do twin.edge[key] = self.outline[key] end
		-- The engine can draw the body itself for one more frame. Where both are in the same place their outlines run all over the face
		-- like cracks, so the copy stands a hair nearer to the lens and covers it.
		local head = self.model.Head
		twin:take((workspace.CurrentCamera.CFrame.Position - twin.last.places[table.find(twin.twins, head)].Position).Unit * 0.06)
		self:_leaveLamps(twin.body.Head.CFrame * head.CFrame:Inverse())
	end
	twin.token, self.waits = token, twin.place.Position
	self:place(self.spot)
	self:cut()
end

-- For the two frames before the camera cuts. The joints of a body that begins in a new pose follow later than the camera, so
-- whoever has just been told to do that (hero:play with cut) waits out of the picture for so long, and so do those who have
-- jumped somewhere else since the last picture. Until the cut, copies stand where one saw them last, so that nobody is
-- missing. change: what one must not see before the cut, for example how somebody is put somewhere else. If there won't be a cut,
-- call what this returns: then the copies go at once.
function CharacterModels.settle(change)
	local waiting = {}
	local function wait(which)
		for hero in doubled do
			if waiting[hero] or not hero[which] then continue end
			waiting[hero] = true
			hero:_wait(waiting)
		end
	end
	wait("leapt")
	if change then change() end
	wait("jumped")
	local function clear()
		for hero in waiting do
			if hero.twin.token ~= waiting then continue end
			hero.twin:leave()
			for _, part in hero.twin.lamps or {} do part:Destroy() end
			hero.twin.lamps = nil
		end
	end
	CameraRig.atCut(clear)
	task.wait()
	task.wait()
	for hero in waiting do
		hero.waits = nil
		hero:place(hero.spot)
		hero:cut()
	end
	task.delay(0, clear) -- in case there is no cut
	return clear
end

-- What else happens at a moment of an act (see Data.Acts): sounds, light behind the weapon, particles, and a star that stays
-- until the next act.
function Hero:_cue(cue)
	if self.silent then return end -- during a teammate's film
	if cue.sound then Audio.play(cue.sound, cue.pitch, cue.volume) end
	if cue.fists and self.fingers then self.fingers:close(cue.fists) end
	if cue.stroke then
		local place = CFrame.new(self:below()) * self.spot.Rotation * CFrame.new(cue.right or 0, cue.up, -(cue.front or 0))
		place *= CFrame.Angles(0, -math.rad(cue.turn or 0), 0) * CFrame.Angles(-math.rad(cue.lean or 0), 0, 0)
		Strokes[cue.stroke](place, cue.skin or self.def.element, self.color, cue.reach, cue)
	end
	if cue.gem then
		local left, right = self.model.LeftHand, self.model.RightHand
		local function above() return left:IsDescendantOf(workspace) and (left.Position + right.Position) / 2 + Vector3.yAxis * cue.up or nil end
		self:_lasts(Strokes.hover(above, self.color, cue.gem))
	end
	if not (cue.burst or cue.star or cue.ripple or cue.burn or cue.flies or cue.petal) then return end
	if self.gone and (cue.burst or cue.ripple or cue.flies) then return end -- nobody is there from whom it could come
	local part = self.model:FindFirstChild(cue.at or "")
	local height = cue.up or 0
	local place = part and part.Position or self:below()
	if cue.along then place = part.Base.WorldPosition:Lerp(part.Tip.WorldPosition, cue.along) end
	if cue.burst then
		Effects.burst(place + Vector3.yAxis * height + self.spot.LookVector * (cue.front or 0), cue.burst, cue.color or self.color, cue.count or 1, cue.size, cue.nearer)
	end
	if cue.ripple then Effects.shockwave(Vector3.new(place.X, self:below().Y + 0.12, place.Z), cue.color or self.color, cue.ripple, 0.9) end
	if cue.star then self:_lasts(Effects.twinkle(part, height, self.color, cue.star)) end
	if cue.flies then
		local function there() return part.Tip.WorldPosition end
		if cue.spins then Strokes.toss("Star", "Gem", self.color, cue.spins, there, there, 0.8, { spin = 4, shrink = 0, cut = true }) end
		Strokes.toss("Star", "Gem", self.color, cue.flies, place, self.spot * Vector3.new(cue.to[1], cue.to[2], -cue.to[3]), cue.seconds, { arc = cue.arc, facing = true, wake = 0.16, shrink = 0, cut = true })
	end
	if cue.burn then self:_lasts(Effects.burn(part, cue.burn, cue.color or self.color, cue.size, cue.rate, height, cue.nearer, cue.blade), cue.till and cue.till - cue[1]) end
	if cue.petal then
		local function there() return part:IsDescendantOf(workspace) and (cue.at == "Weapon" and part.StringTop.WorldPosition or part.Position) + Vector3.yAxis * height or nil end
		self:_lasts(Blossoms.land(there, self.spot.Rotation * cue.from, cue.petal), cue.till and cue.till - cue[1])
	end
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

-- Puts the pose that Acting has worked out on the joints. It is the whole pose in every frame, because the bow moves some of them on
-- from there.
function Hero:_pose()
	local pose, root = self.acting.pose, self.acting.root
	for item, transform in pose do item.Transform = transform end
	root.item.Transform = root.at:Inverse() * pose[root.item] -- this one is seen from the spot
end

function Hero:start()
	self.acting:rest(0)
	if self.fingers then self.fingers:close(self.acts.idle.fists) end
	task.spawn(CharacterModels.enliven, self.model)
	if self.connection then return end
	-- The bow comes last, or her arrows would miss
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
		elseif self.acting:bored() then
			local idle = self.acts.idle
			local name = self.acting.asked == 1 and idle.first
			if type(name) == "table" then -- they take turns
				self.opened = (self.opened or 0) % #name + 1
				name = name[self.opened]
			elseif not name and self.acting.asked and idle.turns then
				self.turned = (self.turned or 0) % #idle.turns + 1
				name = idle.turns[self.turned]
			elseif not name then
				self.habit = idle.inOrder and (self.habit or 0) % #idle.fidgets + 1 or math.random(#idle.fidgets)
				name = idle.fidgets[self.habit]
			end
			self:play(name)
			self.fidget = self.token
		end
		self.acting:step(math.max(dt, 1 / 1000))
		self:_pose()
		self.leapt, self.jumped = false, false
		if self.twin then self.twin.last = nil end
		self:_hold(dt)
		self:_glow(dt)
		if self.fingers then self.fingers:step(dt) end
		if self.archer then self.archer:step(self.acting.weapon[1], self.acting.weapon[2]) end -- how the act wants the bow to be held
	end)
end

-- What no act does, until the model is removed: cloth and hair swing, and the face lives.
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

-- Light runs through the weapon at once, and goes out again after some seconds.
function Hero:flash(seconds)
	self:_shine(SHINE, 0)
	task.delay(seconds, self._shine, self, 1, 0.4)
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
	local out = self.gone or self.waits
	if self.twin and not self.out then self.twin:note() end
	self.spot, self.out = spot, out
	self.model:PivotTo(out and spot.Rotation + out or spot)
end

-- Takes the hero out of the picture: until this is called without a place their model waits there, whatever else they do.
function Hero:vanish(place)
	self.gone = place
	self:place(self.spot)
	self:cut()
end

-- Draws the hero some studs beside where they are, for a blink.
function Hero:shake(off)
	if not self.out then self.model:PivotTo(self.spot + off) end
end

-- The point that the hero's body is above. Acts can carry it away from the spot.
function Hero:below() return self.spot * self.acting.away end

function Hero:cut()
	self.jumped = true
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
	local act = self.acting.act
	local head = act and act.head
	return head and head[#head][2] or 0
end

-- How the weapon lies in the hand: as an act needs it to point somewhere. Others float.
function Hero:_hold(dt)
	if self.orbit then
		local orb = self.acting.orb
		self.orbit.C0 = orb and self.acting:floating() * self.orbit.C1 or self.held
		local less = orb and math.min(orb[5], 0.98) or 0
		if less ~= self.less then self.less, self.model.Weapon.Size = less, self.whole * (1 - less) end
		return
	end
	if self.shield then
		local stands = self.acting:stands(self.held * self.shield.C1:Inverse())
		self.shield.C0 = stands and stands * self.shield.C1 or self.held
		return
	end
	if not self.grip then return end
	local slant = self.acting.slant
	local goal = slant and CFrame.new(self.fist.Position) * slant * CFrame.new(-self.fist.Position) or CFrame.identity
	self.lies = self.lies and self.lies:Lerp(goal, 1 - math.exp(-dt * 18)) or goal
	self.grip.C0 = self.lies * self.held
	local place = self.grip.C0 * self.grip.C1:Inverse()
	local slid = self.acting:slid(place, self.model.Weapon.Size.Y / 2)
	if slid ~= 0 then self.grip.C0 = place * CFrame.new(0, -slid, 0) * self.grip.C1 end
	local apart, share = self.acting:apart()
	if apart then self.grip.C0 = self.grip.C0:Lerp(apart * self.grip.C1, share) end
end

-- Plays an act once, then goes back to standing: one of the hero's (see Data.Acts) by its name, or an act itself. Returns the
-- seconds until the blow lands and until it ends.
-- With hold, the hero stays in the last pose until the next one. With cut, it starts right in its first pose, because nobody sees
-- the one before. Archers pull their bow during an act with an aim (from draw seconds on, if it says so); call archer:release()
-- when the arrow should fly.
function Hero:play(name, hold, cut)
	local token, act = {}, type(name) == "table" and name or self.acts[name]
	local hit = act.hit or act.to
	self.token = token
	self.leapt = self.leapt or cut == true
	self:_starOut()
	self.acting:play(act, cut)
	self:_shine(act.shine or act.hit and SHINE or 1, act.hit or 0.3)
	self:_look(act.face, act.hit)
	if self.fingers then self.fingers:close(act.fists) end
	self:_streak(act.hit ~= nil and not self.archer and not act.strokes)

	if self.archer then
		self.archer:hover(act.hover == true)
		if act.aim then
			local wait = act.draw or 0
			if wait > 0 then self.archer:relax(wait) end -- from the shot that she was ready for until now
			task.delay(wait, function()
				if self.token == token then self.archer:draw((self.spot * CFrame.Angles(math.rad(act.aim), 0, 0)).LookVector, hit - wait, true, act.pull) end
			end)
		else
			self.archer:relax(cut and 0 or 0.3)
		end
	end
	task.delay(act.to, function()
		if self.token ~= token or hold then return end
		local first = act.next and act.next == self.acts.idle.first -- their first gesture ends like any other, or they would never do another one
		if first and self.acting.asked then self.acting.asked = 1 end
		if act.next then self:play(act.next, not first) else self:rest() end
		if act.strains and not act.next then self:_strain() end
	end)
	return hit, act.to
end

-- A heavy blow isn't over when they stand again: for a moment they gasp for air with lowered brows, and only then they are themselves.
function Hero:_strain()
	local strain = {}
	self.strain = strain
	self.acting.life:pant(STRAINS)
	if self.acting.wait then self.acting.wait = math.max(self.acting.wait, os.clock() + STRAINS + 0.3) end
	self.model:SetAttribute("Face", "Stern")
	task.delay(STRAINS, function()
		if self.strain == strain and not self.token then self:_look(nil) end
	end)
end

-- What the hero's face shows (see Faces): one expression, or a list of { seconds, expression } for one move. nil is the usual one.
-- Whoever looks stern when their blow lands, hit seconds after the move began, clenches their teeth for it.
function Hero:_look(face, hit)
	local changes = type(face) == "table" and table.clone(face) or { { 0, face } }
	if hit then
		local before, after = nil, math.huge
		for _, change in changes do
			if change[1] <= hit then before = change[2] else after = math.min(after, change[1]) end
		end
		if before == "Stern" then
			table.insert(changes, { math.max(0, hit - CLENCH), "Teeth" })
			if after > hit + CLENCHED then table.insert(changes, { hit + CLENCHED, "Stern" }) end
		end
	end
	local token = self.token
	for _, change in changes do
		local function look() self.model:SetAttribute("Face", change[2]) end
		if change[1] == 0 then look() else task.delay(change[1], function() if self.token == token then look() end end) end
	end
end

-- Back to standing, within some seconds.
function Hero:rest(seconds)
	seconds = seconds or 0.45
	self.token = nil
	self:_starOut()
	self.acting:rest(seconds)
	self:_streak(false)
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
	self:play(Strides.run(self.acts, self.acting.values, way / self.acting.scale, seconds, { foot, seconds - (lead or 0) + row[1], row[4] }, act.run), true)
end

-- Goes down for good. Returns how long that takes.
function Hero:fall()
	local _, length = self:play("fall", true)
	return length
end

function Hero:update() end -- only enemies need it

return CharacterModels
