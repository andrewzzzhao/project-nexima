--[[
Enemies on screen, with the same methods as a hero from CharacterModels. Each is one mesh, and all of its bones lie directly in
it, so every piece is moved by itself: an enemy can even fall apart. How one is built and what it can do is in the module that
has its id. That returns

  stance   the pose it stands in: the numbers of every channel it has. body, hips, chest, head, left, right, leftFoot and
           rightFoot are those of Data.Acts, and so are the rules for acts. Others:
             claws { left, right }   how far the hands are closed, from 0 to 1; below 0 the fingers are spread
             glow { times }          how brightly its lamp shines
  acts     what it can do, by name. to: when it goes back to standing. down: a light blow doesn't get it out of this one
  pose     (enemy, values, now, dt): brings the numbers to the bones, with enemy:put and enemy:hang
  blocks   the size of the pieces that can fall to the ground: { their middle, seen from the bone, half their size }
  lamp     a small light that goes along with a bone and shines on its face from below: { on, at, color, bright, range }, and
           halo: how wide the glow around it gets in studs while an act makes it shine
  fall     (enemy): goes down for good, and returns how long that takes

BattleScene plays hurt, stagger and reel (blows, from light to heavy), lofted and taunt. The moves are in EnemyMoves.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Colors = require(ReplicatedStorage.Shared.Data.Colors)
local Enemies = require(ReplicatedStorage.Shared.Data.Enemies)
local EnemyModels = require(ReplicatedStorage.Shared.EnemyModels)
local Audio = require(script.Parent.Audio)
local CharacterModels = require(script.Parent.CharacterModels)
local Effects = require(script.Parent.Effects)
local Keys = require(script.Parent.Keys)
local Life = require(script.Parent.Life)
local Limbs = require(script.Parent.Limbs)

local EnemyActors = {}
local Enemy = {}
Enemy.__index = Enemy

local v3, cf = Vector3.new, CFrame.new
local GRAVITY = v3(0, -62, 0) -- of pieces that fall. More than in the rest of the world, because they are heavy
local JOLT = { chest = { 0, -330 }, head = { 60, -420 }, hips = { 0, 0, -2.6, 0, -60 } } -- how fast a blow makes them move, by channel
local STRIDE = 0.2 -- in studs: a foot that has to get further than this steps there
local LUMP = 0.8 -- an eighth of the cubic studs from which on a piece raises a whole ring of dust
local AWAY = v3(0, -60, 0) -- where pieces are that have broken
local DARK = Color3.fromRGB(150, 144, 176) -- the colour over somebody without any light left

-- Numbers left out at the end of a key are 0, and { seconds } alone is the pose they stand in.
local kinds = {}
for _, module in script:GetChildren() do
	local kind = require(module)
	kinds[module.Name] = kind
	for _, act in kind.acts do
		for channel, still in kind.stance do
			for i, key in act[channel] or {} do
				if #key == 1 then
					act[channel][i] = { key[1], table.unpack(still) }
				else
					for n = #key + 1, #still + 1 do key[n] = 0 end
				end
			end
		end
	end
end

-- Pass a model to bring one that already stands in the world to life.
function EnemyActors.create(id, model)
	model = model or EnemyModels.create(id)
	local kind, part = kinds[id], model.Body
	local self = setmetatable({
		id = id, kind = kind, model = model, part = part, outline = model:FindFirstChildOfClass("Highlight"),
		surface = part.Glow,
		offset = part.PivotOffset:Inverse(), -- from the spot on the ground to the middle of the mesh
		bones = {}, rest = {}, now = {}, loose = {}, springs = {},
		values = {}, speeds = {}, keys = {}, life = Life.new(), calm = 1, away = Vector3.zero,
		spot = CFrame.identity, frame = CFrame.identity, last = os.clock(), phase = math.random() * 100,
	}, Enemy)
	for _, bone in part:GetChildren() do
		if not bone:IsA("Bone") then continue end
		self.bones[bone.Name] = bone
		self.rest[bone.Name] = self.offset * bone.Position -- seen from the spot
	end
	for channel, still in kind.stance do self.values[channel], self.speeds[channel] = table.clone(still), table.create(#still, 0) end
	if kind.lamp then
		self.lamp = Instance.new("Attachment")
		self.light = Instance.new("PointLight")
		self.light.Color, self.light.Brightness, self.light.Range = kind.lamp.color, kind.lamp.bright, kind.lamp.range
		self.light.Parent, self.lamp.Parent = self.lamp, part
		self.flare = Effects.halo(self.lamp, kind.lamp.halo, { { 1, kind.lamp.color, 1 } }, 1)
		self.flare.Enabled = false
	end
	self:relax(0.05)
	return self
end

function Enemy:start() self:update(os.clock()) end

function Enemy:place(spot) self.spot = spot end

-- Draws the body where it is, some studs beside that, or far away while it is out of the picture.
function Enemy:_draw(off)
	local frame = self.gone and self.frame.Rotation + self.gone or self.frame + (off or Vector3.zero)
	self.part.CFrame = frame * self.offset
end

-- Draws it some studs beside where it is, for a blink.
function Enemy:shake(off) self:_draw(off) end

-- Takes it out of the picture: until this is called without a place its body waits there, whatever else it does (see
-- CharacterModels).
function Enemy:vanish(place)
	self.gone = place
	self:_draw()
end

-- The point that the body is above. Acts can carry it away from the spot.
function Enemy:below() return self.spot * self.away end

-- It was put somewhere else: nothing that hangs on it streams behind.
function Enemy:cut() table.clear(self.springs) end

---- Playing

function Enemy:_begin(rows)
	self.began, self.heard, self.plans = os.clock(), 0, {}
	for channel in self.kind.stance do self.keys[channel] = { from = self.values[channel], speed = self.speeds[channel], rows = rows(channel) } end
end

-- Plays an act once, and then goes back to standing. With hold it stays in the last pose until the next one. Returns the
-- seconds until the blow lands and until the act ends.
function Enemy:play(name, hold)
	local act = self.kind.acts[name]
	if name == "hurt" then
		self:jolt()
		if self.act and self.act.down then return 0, 0 end
	end
	self.act, self.hold = act, hold
	self:_begin(function(channel) return act[channel] or { { act.settle or 0.3, table.unpack(self.kind.stance[channel]) } } end)
	return act.hit or 0, act.to
end

-- Begins an act so many seconds after its start.
function Enemy:skip(seconds) self.began -= seconds end

-- Back to standing, within some seconds.
function Enemy:relax(seconds)
	self.act, self.hold = nil, nil
	self.bored = os.clock() + 5 + math.random() * 8
	local stance = self.kind.stance
	self:_begin(function(channel) return { { seconds, table.unpack(stance[channel]) } } end)
	for i, foot in { "leftFoot", "rightFoot" } do -- one after the other, and they are lifted
		local still, from = stance[foot], self.values[foot]
		if not still or (v3(still[1], 0, still[3]) - v3(from[1], 0, from[3])).Magnitude < STRIDE then continue end
		local late = seconds * 0.4 * (i - 1)
		local rows = { { late + seconds * 0.3, (from[1] + still[1]) / 2, 0.4, (from[3] + still[3]) / 2, still[4], 12 }, { late + seconds * 0.6, table.unpack(still) } }
		if late > 0 then table.insert(rows, 1, { late, table.unpack(from) }) end
		self.keys[foot].rows = rows
	end
end

function Enemy:rest(seconds)
	for piece in self.loose do
		if typeof(piece) == "Instance" then piece:Destroy() end
	end
	table.clear(self.loose)
	self:relax(seconds or 0.45)
end

-- How much light there is on it, from 0 to 1.
function Enemy:shade(share)
	self.lit = share
	self.surface.Color = Color3.new(share, share, share)
end

-- Goes down for good, and whatever shines on it goes out. Returns how long that takes.
function Enemy:fall()
	local seconds = self.kind.fall(self)
	Effects.tween(self.surface, 0.8, { Color = DARK }, Enum.EasingStyle.Sine, nil, 0.5)
	self:later(0.6, function() self.surface.EmissiveStrength = 0 end)
	return seconds
end

-- Stands still for a blink in the middle of an act, which gives a blow its weight.
function Enemy:stop(seconds)
	self.began += seconds
	self.still = os.clock() + seconds
end

-- After it wasn't updated for some seconds: its act goes on where it was.
function Enemy:resume(seconds)
	self.began += seconds
	self.bored += seconds
	self.last = os.clock()
end

-- Calls something as soon as the act that has just begun is so many seconds old, if it gets that far.
function Enemy:later(seconds, what) table.insert(self.plans, { seconds, what }) end

-- A blow goes through the whole body, whatever it is doing. share: how hard it is, 1 if it is left out. Below 0 it comes from
-- behind: that is what a heavy step feels like.
function Enemy:jolt(share)
	for channel, push in JOLT do
		for i, speed in push do
			if self.life.speeds[channel] then self.life.speeds[channel][i] += speed * (share or 1) end
		end
	end
end

-- What else happens at a moment of an act: { seconds, sound =, pitch =, volume = } and { seconds, burst =, at = (a bone),
-- count =, size =, color = }.
function Enemy:_cue(cue)
	if self.silent then return end
	if cue.sound then Audio.at(cue.sound, self:where("Chest"), cue.pitch, cue.volume) end -- some of them stand on the island
	if cue.burst then Effects.burst(self:where(cue.at), cue.burst, cue.color or Colors(Enemies[self.id]).color, cue.count or 1, cue.size) end
end

---- Bones

-- Where a bone is in the world.
function Enemy:where(bone) return self.frame * self.now[bone].Position end

-- Puts a bone somewhere, seen from the spot, turned from how it is at rest. Returns its place.
function Enemy:put(name, at, turn)
	local place = cf(at) * turn
	self.now[name] = place
	self.bones[name].Transform = cf(-self.rest[name]) * place
	return place
end

-- The same for a bone that hangs on another one and goes along with it.
function Enemy:hang(name, on, turn)
	return self:put(name, self.now[on] * (self.rest[name] - self.rest[on]), turn)
end

-- Arms and legs have two halves. Measured once: which way they point at rest, and how long they are.
function Enemy:limb(first, second, ending)
	self.limbs = self.limbs or {}
	local limb = self.limbs[first]
	if not limb then
		local a, b = self.rest[second] - self.rest[first], self.rest[ending] - self.rest[second]
		limb = { first = a.Unit, second = b.Unit, a = a.Magnitude, b = b.Magnitude }
		self.limbs[first] = limb
	end
	return limb
end

-- Brings an arm to where its hand should be. out: 1 for the right one, -1 for the left one, hand: the numbers of its channel,
-- on, turn: the bone that it hangs on and the turn of that. palm: where the palm faces at rest. Returns the turns of the upper
-- arm, the lower arm and the hand.
function Enemy:arm(out, hand, on, turn, palm)
	local side = out > 0 and "Right" or "Left"
	local upper, lower, last = side .. "UpperArm", side .. "LowerArm", side .. "Hand"
	local limb = self:limb(upper, lower, last)
	local shoulder = self.now[on] * (self.rest[upper] - self.rest[on])
	local goal = v3(hand[1] * out, hand[2], -hand[3])
	local way = goal.Magnitude > 0.05 and goal.Unit or -Vector3.yAxis
	local pole = CFrame.fromAxisAngle(way, -math.rad(hand[4]) * out) * Limbs.elbow(out, way)
	local elbow, wrist, hinge = Limbs.bend(shoulder, shoulder + turn * goal * (limb.a + limb.b), limb.a, limb.b, turn * pole)
	local first = Limbs.turnBone(limb.first, Vector3.zAxis, (elbow - shoulder).Unit, hinge)
	local second = Limbs.turnBone(limb.second, Vector3.zAxis, (wrist - elbow).Unit, hinge)
	palm = Limbs.square(palm, limb.second, Vector3.zAxis)
	local third = second * CFrame.fromAxisAngle(limb.second, math.rad(hand[5]) * out) * CFrame.fromAxisAngle(limb.second:Cross(palm), math.rad(hand[6])) * CFrame.fromAxisAngle(palm, math.rad(hand[7]) * out)
	self:put(upper, shoulder, first)
	self:put(lower, elbow, second)
	self:put(last, wrist, third)
	return first, second, third
end

---- Pieces that fall

-- Lets go of a piece: from now on it falls, bounces and comes to lie. push: its speed in studs a second, seen from the spot,
-- spin: how fast it turns. info: floor (how high above the ground it comes to lie, on others), with (bones that stay with it),
-- rolls (it goes on after it has landed), breaks (a function that is called with its place in the world as soon as it hits the
-- ground, and there it ends).
function Enemy:drop(name, push, spin, info)
	info = info or {}
	local block, place = self.kind.blocks[name], self.now[name]
	local piece = { at = place * block[1], turn = place.Rotation, speed = push, spin = spin, floor = info.floor or 0, block = block, with = {}, rolls = info.rolls, breaks = info.breaks }
	for _, other in info.with or {} do piece.with[other] = place:ToObjectSpace(self.now[other]) end
	self.loose[name] = piece
end

-- Something that was no bone of it falls like its pieces: a stone or a splinter, which is a part. at: where it is, seen from the
-- spot. It is gone with the enemy.
function Enemy:scatter(part, at, push, spin)
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	part.CFrame = self.frame * at
	part.Parent = self.model
	self.loose[part] = { at = at.Position, turn = at.Rotation, speed = push, spin = spin, floor = 0, block = { Vector3.zero, part.Size / 2 }, with = {} }
end

-- The way from it to whoever looks on, flat over the ground and seen from the spot.
function Enemy:onlooker()
	local way = self.frame:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position) * v3(1, 0, 1)
	return way.Magnitude > 1 and way.Unit or -Vector3.zAxis
end

function Enemy:_dust(piece)
	local ground, half = self.frame * v3(piece.at.X, 0.1, piece.at.Z), piece.block[2]
	if piece.down or half.X * half.Y * half.Z < LUMP then
		Effects.burst(ground + Vector3.yAxis * 0.3, "puff", self.kind.dust, 2, 0.4)
	else
		Effects.dustRing(ground, 1.4 + half.X, 0.32, 5, self.kind.dust)
		Audio.play("stone.piece")
	end
end

function Enemy:_fallOn(dt)
	for name, piece in self.loose do
		if piece.gone then
			self:put(name, AWAY, CFrame.identity)
			continue
		end
		local half = piece.block[2]
		piece.speed += GRAVITY * dt
		piece.at += piece.speed * dt
		if piece.spin.Magnitude > 0.01 then piece.turn = CFrame.fromAxisAngle(piece.spin.Unit, piece.spin.Magnitude * dt) * piece.turn end
		local x, y, z = piece.turn.XVector, piece.turn.YVector, piece.turn.ZVector
		local low = piece.at.Y - math.abs(x.Y) * half.X - math.abs(y.Y) * half.Y - math.abs(z.Y) * half.Z - piece.floor
		if low < 0 then
			local fast = -piece.speed.Y
			piece.at -= v3(0, low, 0)
			if fast > 9 and piece.floor < 1 then self:_dust(piece) end
			if piece.breaks then
				piece.gone = true
				piece.breaks(self.frame * (cf(piece.at) * piece.turn))
				continue
			end
			local slide = piece.rolls and 0.94 or 0.5
			piece.speed = v3(piece.speed.X * slide, fast > 5 and fast * (piece.down and 0.24 or 0.4) or 0, piece.speed.Z * slide)
			piece.down = true
			if piece.rolls and (piece.speed * v3(1, 0, 1)).Magnitude > 2.5 then
				piece.spin = Vector3.yAxis:Cross(piece.speed) / half.Y
			else -- it tips over onto the side that is nearest to the ground
				local flat, most = y, 0
				for _, axis in { x, y, z } do
					if math.abs(axis.Y) > most then flat, most = axis * math.sign(axis.Y), math.abs(axis.Y) end
				end
				piece.spin = piece.spin * 0.45 + flat:Cross(Vector3.yAxis) * 9
			end
		end
		if typeof(name) == "Instance" then
			name.CFrame = self.frame * (cf(piece.at) * piece.turn)
			continue
		end
		local place = self:put(name, piece.at - piece.turn * piece.block[1], piece.turn)
		for other, seat in piece.with do self:put(other, (place * seat).Position, (place * seat).Rotation) end
	end
end

---- Every frame

function Enemy:update(now)
	local dt = math.clamp(now - self.last, 0, 0.1)
	self.last = now
	if self.pace then -- slower than usual: the act began later, and less time has passed
		self.began += dt * (1 - self.pace)
		dt *= self.pace
	end
	if self.still then
		if now < self.still then return end
		self.still = nil
	end
	local act, time = self.act, now - self.began
	if act and (time >= act.to and not self.hold or CharacterModels.quiet and act == self.kind.acts.fidget) then
		self:relax(act.back or 0.45)
		act, time = nil, 0
	elseif not act and now > self.bored then
		self:relax(0.3)
		if not CharacterModels.quiet and self.kind.acts.fidget then self:play("fidget") end
	end
	while act and act.cues and act.cues[self.heard + 1] and time >= act.cues[self.heard + 1][1] do
		self.heard += 1
		self:_cue(act.cues[self.heard])
	end
	for i = #self.plans, 1, -1 do
		if time >= self.plans[i][1] then table.remove(self.plans, i)[2]() end
	end

	local values = {}
	for channel, keys in self.keys do
		local pose, change = Keys.at(keys.from, keys.speed, keys.rows, time)
		self.values[channel], self.speeds[channel] = pose, change
		values[channel] = table.clone(pose)
		self.life:give(channel, values[channel], change, dt)
	end
	self.calm += ((not act and 1 or act.sway or 0.25) - self.calm) * (1 - math.exp(-dt * 2.5))
	self.life:stand(values, self.calm, dt, now, self.kind)

	local body = values.body
	self.away = v3(body[1], body[2], -body[3])
	self.frame = self.spot * cf(self.away) * Limbs.turned(body[4], body[5], body[6])
	self:_draw()
	self.kind.pose(self, values, now, dt)
	self:_fallOn(dt)
	-- The glow of the body itself (EmissiveStrength, EmissiveTint) has to stay as it is. While several bodies change theirs in
	-- every frame, Roblox draws all bodies late, those of the heroes too: after a cut one sees them where they were before.
	if self.lamp then
		local lamp, shine = self.kind.lamp, math.max(0, values.glow[1]) * (self.lit or 1)
		self.lamp.Position = self.offset:PointToObjectSpace(self.now[lamp.on] * lamp.at)
		self.light.Brightness = lamp.bright * math.clamp(shine + 0.14 * math.sin(now * 2.1 + self.phase), 0, 2.4)
		self.flare.Enabled = shine > 1.1 and not self.gone
		self.flare.ImageLabel.ImageTransparency = 1 - 0.6 * math.clamp((shine - 1) / 2, 0, 1)
	end
end

return EnemyActors
