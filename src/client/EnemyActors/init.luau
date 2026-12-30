--[[
Enemies on screen, with the same methods as a hero from CharacterModels. Each is one mesh, and all of its bones lie directly in
it, so every piece is moved by itself: an enemy can even fall apart. How one is built and what it can do is in the module that
has its id. That returns

  stance   the pose it stands in: the numbers of every channel it has. body, hips, chest, head, left, right, leftFoot and
           rightFoot are those of Data.Acts, and so are the rules for acts. Others:
             claws { left, right }   how far the hands are closed, from 0 to 1; below 0 the fingers are spread
             glow { times }          how brightly its lamp shines
  heart    the colour of what flies out of it when its heart breaks, and of the light around what is left of it
  acts     what it can do, by name. to: when it goes back to standing. light: what a light blow does. down: that doesn't get it out
           of this one. bends: whoever is hit hard stays down from then on, until the move is over (see Enemy:_sink), and at least
           until it is lies seconds old. low: it is on the ground. scrapes: its feet draw furrows if something pushes it meanwhile
  mirrored which acts it can do to the other side, too, and what they are called then: { its name = the act }
  guard    how it stands while a hero aims at it: the numbers of some channels
  worn     the same when there is little life left in it (enemy.weak), and
  leak     (enemy): what comes out of it then now and again
  idles    the names of the acts it plays when nothing happens for a while
  greet    (enemy): what else happens in the act with this name, with which it shows itself at the start of a battle
  pose     (enemy, values, now, dt): brings the numbers to the bones, with enemy:put and enemy:hang
  blocks   the size of the pieces that can fall to the ground: { their middle, seen from the bone, half their size }
  lamp     a small light that goes along with a bone and shines on its face from below: { on, at, color, bright, range }, and
           halo: how wide the glow around it gets in studs while an act makes it shine
  pants    how it breathes while it is on the ground (see Life:stand)
  slides   seconds that a hard blow pushes it over the floor, and turns: seconds that it needs at least for half a turn
  scrape   (enemy): what its feet do to the floor meanwhile
  rising   (enemy): what else happens as it gets up again
  fall     (enemy): goes down for good, and returns how long that takes until nothing is left of it
  sided    the acts for blows that come from its left and from its right: { act = { left, right } }
  struck   (enemy, way): what else a hard blow does to it. way: 1 if it comes from its right, or -1

All of this is in the studs of a body that isn't enlarged, and in its seconds. Guardians are larger (enemy.size), and everything
takes them longer (enemy.slow times as long): enemy:world and enemy:seen take the first into account, enemy:update the second.
What else is different about them is in Guardians.

BattleScene plays hurt, stagger and reel (blows, from light to heavy), lofted and taunt. The moves are in EnemyMoves.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Colors = require(ReplicatedStorage.Shared.Data.Colors)
local Enemies = require(ReplicatedStorage.Shared.Data.Enemies)
local EnemyModels = require(ReplicatedStorage.Shared.EnemyModels)
local Ailments = require(script.Parent.Ailments)
local Apart = require(script.Parent.Apart)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local CharacterModels = require(script.Parent.CharacterModels)
local Effects = require(script.Parent.Effects)
local Guardians = require(script.Parent.Guardians)
local Keys = require(script.Parent.Keys)
local Life = require(script.Parent.Life)
local Limbs = require(script.Parent.Limbs)
local Strokes = require(script.Parent.Strokes)

local EnemyActors = {}
local Enemy = {}
Enemy.__index = Enemy

local v3, cf = Vector3.new, CFrame.new
local GRAVITY = v3(0, -62, 0) -- of pieces that fall. More than in the rest of the world, because they are heavy
local JOLT = { chest = { 0, -330 }, head = { 60, -420 }, hips = { 0, 0, -2.6, 0, -60 } } -- how fast a blow makes them move, by channel
local STRIDE = 0.2 -- in studs: a foot that has to get further than this steps there
local LUMP = 0.8 -- an eighth of the cubic studs from which on a piece raises a whole ring of dust
local AWAY = v3(0, -60, 0) -- where pieces are that have broken
local GOES, NEXT = 0.2, 0.034 -- seconds in which what is left of a piece goes out, and until the next one does
local SEES, NODS = 52, 24 -- degrees: how far it turns its head to whoever has the turn
local HEEDS, RAISED = 0.55, -8 -- how much it still does that in the middle of an act, and how it holds its head if it lifts it from the ground, in degrees
local JERKS, TILTS = 1, 15 -- studs and degrees that a blow throws it to one side while it is on the ground
local LIES = 0.7 -- seconds after a blow before it gets up again
local PATIENCE = { 4, 9 } -- seconds until it does something out of impatience

-- The same act to the other side: whatever goes to the right goes to the left. Arms are measured from the side that they are on.
local TURNED = { body = { 2, 5, 7 }, hips = { 2, 5, 7 }, chest = { 2, 4 }, head = { 2, 4 }, leftFoot = { 2, 5 }, rightFoot = { 2, 5 } } -- which numbers of a key
local OTHER = { left = "right", right = "left", leftFoot = "rightFoot", rightFoot = "leftFoot", RightFoot = "LeftFoot", LeftFoot = "RightFoot" }
local function mirrored(act, stance)
	local other = table.clone(act)
	for channel in stance do
		local rows = act[channel] and table.clone(act[channel])
		for i, key in rows or {} do
			rows[i] = channel == "claws" and { key[1], key[3], key[2] } or table.clone(key)
			for _, n in TURNED[channel] or {} do rows[i][n] = key[n] and -key[n] end
		end
		other[OTHER[channel] or channel] = rows
	end
	other.cues = {}
	for i, cue in act.cues or {} do
		other.cues[i] = table.clone(cue)
		other.cues[i].thud, other.cues[i].at = OTHER[cue.thud], OTHER[cue.at] or cue.at
	end
	return other
end

-- Numbers left out at the end of a key are 0, and { seconds } alone is the pose they stand in.
local kinds = {}
for _, module in script:GetChildren() do
	local kind = require(module)
	kinds[module.Name] = kind
	for name, act in kind.mirrored or {} do kind.acts[name] = mirrored(kind.acts[act], kind.stance) end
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

local function over(color, light) return Color3.new(color.R * light.R, color.G * light.G, color.B * light.B) end

-- Pass a model to bring one that already stands in the world to life.
function EnemyActors.create(id, model)
	model = model or EnemyModels.create(id)
	Apart(model)
	local kind, part = kinds[id] or kinds[Enemies[id].body], model.Body
	local self = setmetatable({
		id = id, kind = kind, model = model, part = part, outline = model:FindFirstChildOfClass("Highlight"),
		surface = part.Glow,
		offset = part.PivotOffset:Inverse(), -- from the spot on the ground to the middle of the mesh
		bones = {}, rest = {}, now = {}, loose = {}, springs = {},
		values = {}, speeds = {}, keys = {}, life = Life.new(), calm = 1, away = Vector3.zero,
		spot = CFrame.identity, frame = CFrame.identity, last = os.clock(), phase = math.random() * 100,
		size = 1, slow = 1, tint = Color3.new(1, 1, 1), tone = Colors(Enemies[id]).color, heart = kind.heart,
		gaze = { 0, 0 }, heed = 0, wary = 0, guard = 0, tired = 0, leaks = 0, idle = math.random(#kind.idles), building = {},
		proud = Enemies[id].look ~= nil, rises = 0, late = 0,
	}, Enemy)
	if Enemies[id].look then Guardians.dress(self, Enemies[id]) end
	for _, bone in part:GetChildren() do
		if not bone:IsA("Bone") then continue end
		self.bones[bone.Name] = bone
		self.rest[bone.Name] = self.offset * bone.Position / self.size -- seen from the spot
	end
	for channel, still in kind.stance do self.values[channel], self.speeds[channel] = table.clone(still), table.create(#still, 0) end
	if kind.lamp then
		self.lamp = Instance.new("Attachment")
		self.light = Instance.new("PointLight")
		local color = Enemies[id].look and self.tone or kind.lamp.color
		self.light.Color = Enemies[id].look and Enemies[id].look.mask and color:Lerp(Color3.new(1, 1, 1), 0.45) or color -- its full red would dye a white mask
		self.light.Brightness, self.light.Range = kind.lamp.bright, kind.lamp.range * self.size
		self.light.Parent, self.lamp.Parent = self.lamp, part
		self.flare = Effects.halo(self.lamp, kind.lamp.halo * self.size, { { 1, color, 1 } }, 1)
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
function Enemy:cut()
	table.clear(self.springs)
	self.facing, self.late, self.wheels, self.furrows = nil, 0, nil, nil
end

---- Playing

function Enemy:_begin(rows)
	self.began, self.heard, self.plans = os.clock(), 0, {}
	local body = self.values.body
	body[4] = (body[4] + 180) % 360 - 180 -- it may have turned round once
	for channel in self.kind.stance do self.keys[channel] = { from = self.values[channel], speed = self.speeds[channel], rows = rows(channel) } end
end

-- Shows itself at the start of a battle, after so many seconds. Until then it is in the first pose of that.
function Enemy:greet(wait)
	self:play("greet", false, true)
	self:skip(-wait)
	if self.kind.greet then self.kind.greet(self) end
end

-- Plays an act once, and then goes back to standing. With hold it stays in the last pose until the next one. cut: it is in the
-- first pose at once, for when the camera cuts to it.
function Enemy:play(name, hold, cut)
	local act = self.kind.acts[name]
	if act.light then
		self:jolt()
		if self.act and self.act.low then return self:jerk() end
		if self.act and self.act.down then return end
	end
	if name == "taunt" then self.raging = true end -- a guardian does that when its second phase begins
	self.act, self.hold = act, hold
	self:_begin(function(channel) return act[channel] or { { act.settle or 0.3, table.unpack(self.kind.stance[channel]) } } end)
	if act.bends and CharacterModels.quiet and not hold then
		self.beaten = self.beaten or not act.light and (act.down or not self.proud) -- a guardian only if it is on the ground anyway
		self.rises = os.clock() + (act.lies or LIES)
		if self.beaten then self:later(act.bends, function() self:_sink() end) end
	end
	if not cut then return end
	for _, keys in self.keys do
		local first = keys.rows[1]
		keys.from, keys.speed = { table.unpack(first, 2) }, table.create(#first - 1, 0)
	end
	self:cut()
end

-- Is hit by somebody who stands at a place in the world: the shoulder on that side gives way. If they are right before it, it is the
-- other one every time, and if one sees it from the side, the one that is nearer to the lens, or it would turn its back on us. own: it
-- is up to the move what it does. hard: there is more to it than that (see struck).
function Enemy:struck(act, from, own, hard)
	local aside, eye = self:seen(from).X, self:onlooker().X
	self.way = math.abs(eye) > 0.6 and math.sign(eye) or math.abs(aside) > 0.6 and math.sign(aside) or -(self.way or self.phase > 50 and 1 or -1)
	if hard and self.kind.struck then self.kind.struck(self, self.way) end
	if not own and act ~= "reel" and self.act and self.act.low then return self:jerk((self.spot.Position - from) * v3(1, 0, 1)) end
	local sides = not own and self.kind.sided[act]
	self:play(sides and sides[self.way > 0 and 2 or 1] or act)
end

-- Hit once more while it is on the ground: it is thrown over to where the blow goes, looks up, and falls back on its fist. way: a
-- direction in the world. Without one it is the other side every time.
function Enemy:jerk(way)
	local to = way and way.Magnitude > 0.01 and self.spot:VectorToObjectSpace(way).Unit or Vector3.zero
	self.flung = math.abs(to.X) > 0.3 and math.sign(to.X) or -(self.flung or 1)
	if to.Magnitude < 0.5 then to = v3(self.flung, 0, 0) end
	self:play(self.flung > 0 and "jerk" or "jerkLeft")
	self.rises = os.clock() + LIES
	local x, z = JERKS * to.X, -JERKS * to.Z
	self.keys.body.rows = { { 0.05, 0.8 * x, 0, 0.8 * z, 0, TILTS * -to.Z, TILTS * to.X }, { 0.17, x, 0, z, 0, 0.8 * TILTS * -to.Z, 0.8 * TILTS * to.X }, { 0.4, x, 0, z, 0, 0, 0 } }
end

-- Whoever has been hit hard stays on the ground until the move is over, breathes heavily and hangs their head. They stay where the blow
-- has thrown them.
local LOW, JERK = -1, 0.2 -- studs: whoever has their hips further down than that lies on the ground. Seconds: how long an act rears up
function Enemy:_sink()
	if not CharacterModels.quiet then return end
	local body, low = self.values.body, self.values.hips[2] < LOW
	self:play("beaten", true)
	self.life:exert()
	self.keys.body.rows = { { 0.25, body[1], 0, body[3], 0, 0, 0 } }
	if not low then return end
	self.heard = #self.act.cues -- it has hit the ground already
	for channel, keys in self.keys do
		if channel ~= "body" then keys.rows = { { 0.35, table.unpack(keys.rows[#keys.rows], 2) } } end
	end
end

-- Begins an act so many seconds after its start.
function Enemy:skip(seconds) self.began -= seconds end

-- Back to standing, within some seconds.
function Enemy:relax(seconds)
	self.act, self.hold, self.beaten = nil, nil, nil
	self.bored = os.clock() + PATIENCE[1] + math.random() * (PATIENCE[2] - PATIENCE[1])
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
	if self.edge then self:_line(self.edge) end
	self.haste = nil
	for piece in self.loose do
		if typeof(piece) == "Instance" then piece:Destroy() end
	end
	table.clear(self.loose)
	table.clear(self.building)
	self:relax(seconds or 0.45)
end

-- How much light there is on it, from 0 to 1.
function Enemy:shade(share)
	self.lit = share
	self.surface.Color = over(self.tint, Color3.new(share, share, share))
end

-- The line around it gets another colour, within some seconds. A blow lets it burn, and it goes back to this one after that.
function Enemy:_line(color, seconds)
	self.outline:SetAttribute("Dark", color)
	Effects.tween(self.outline, seconds or 0.01, { OutlineColor = color })
end

-- Goes down for good. The line around it turns to light, so that one sees every piece on the dark floor. The surface itself has to
-- stay as it is (see the end of Enemy:update). haste: how many times as fast as usual. Returns how long it takes until nothing is
-- left.
function Enemy:fall(haste)
	self.ail, self.weak, self.beaten, self.haste = nil, nil, nil, haste or 1
	self.edge = self.edge or self.outline:GetAttribute("Dark") or self.outline.OutlineColor
	local hips, float = self.values.hips[2], self.values.float
	local seconds = self.kind.fall(self)
	if hips < LOW then self:_stayDown(hips, float and float[1]) end
	self:later(0.36, function() self:_line(self.heart:Lerp(Color3.new(1, 1, 1), 0.35), 0.4) end)
	if self.shed then self:later(0.42, self.shed) end
	return seconds * self.slow / self.haste
end

-- Whoever lies on the ground doesn't get up again to fall: the beginning of the act is left out, and they stay as far down as they are.
function Enemy:_stayDown(hips, float)
	for channel, keys in self.keys do
		local rows = {}
		for i, key in keys.rows do
			if key[1] < JERK and keys.rows[i + 1] then continue end
			key = table.clone(key)
			if channel == "hips" then key[3] = math.min(key[3], hips) elseif channel == "float" then key[2] = math.min(key[2], float) end
			table.insert(rows, key)
		end
		keys.rows = rows
	end
end

-- One slender splinter of light goes up from a place in the world, turns round and gets thin.
function Enemy:spark(place, large)
	local out, turn = v3(math.random() - 0.5, 0, math.random() - 0.5) * 1.6, math.random() * 6
	local high, seconds = 2 + 1.8 * math.random(), 0.5 + 0.15 * math.random()
	local draw = Strokes.new("Splinter", "Gem", self.heart, seconds + 0.1)
	task.spawn(Effects.animate, seconds, function(t)
		local spot = place + (out * (0.5 + t) + Vector3.yAxis * high * (1 - (1 - t) ^ 2)) * self.size
		draw(cf(spot) * CFrame.Angles(0, turn + 7 * t, out.X * 0.4), v3(0.4, 1.3, 1) * large * self.size * math.max(0.02, math.min(1, 7 * t, 1.5 - 1.5 * t)), 0, 1.5)
	end)
end

-- What lies on the ground goes out at a time of the act, the lowest piece first: it turns into light, gets small and flies up in
-- splinters. Nothing gets see-through, that would look like glass.
function Enemy:dissolve(from)
	self:later(from, function()
		Audio.play("shimmer.fall", 1.1, 0.7)
		local pieces = {}
		for name, piece in self.loose do
			if not piece.gone then table.insert(pieces, { name = name, piece = piece }) end
		end
		table.sort(pieces, function(a, b) return a.piece.at.Y < b.piece.at.Y end)
		for i, one in pieces do
			self:later(from + (i - 1) * NEXT, function() self:_goOut(one.name, one.piece) end)
		end
	end)
end

function Enemy:_goOut(name, piece)
	if piece.gone then return end
	local place, half = self:_lies(piece), piece.block[2] * self.size
	if piece.slim then half *= v3(0.35, 1, 0.8) end -- a bent blade needs more room than its light
	piece.gone = true
	if typeof(name) == "Instance" then name.Parent = nil end
	-- A large one breaks up into several lumps of light
	local large = half.X * half.Y * half.Z / self.size ^ 3
	local count = large > 4 * LUMP and 4 or large > LUMP and 2 or 1
	for i = 1, count do
		local seat = count > 1 and half * v3(i % 2 - 0.5, i > 2 and 0.4 or -0.2, i % 4 > 1 and 0.3 or -0.3) or Vector3.zero
		local draw = Strokes.new("Boulder", "Gem", self.heart, GOES + 0.1)
		task.spawn(Effects.animate, GOES, function(t)
			draw(place * cf(seat) * CFrame.Angles(i, 2 * t, i * 2) + Vector3.yAxis * (0.5 + 0.4 * i) * t, half * (count > 1 and 0.5 or 1) * math.max(0.02, 1 - t * t), 0, 1.4 - t)
		end)
		if large > LUMP / 4 then self:spark(place * seat, 0.7 + 0.15 * i) end
	end
	if large > LUMP / 4 then Effects.burst(place.Position, "shard", self.heart, 2 + count, 0.5 * self.size) end
end

-- Stands still for a blink in the middle of an act, which gives a blow its weight.
function Enemy:stop(seconds)
	self.began += seconds
	self.still = os.clock() + seconds
end

-- After it wasn't updated for some seconds: its act goes on where it was.
function Enemy:resume(seconds)
	seconds = math.clamp(os.clock() - (self.still or 0), 0, seconds) -- Enemy:stop has counted its part of them already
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

-- What the element of a blow does to it for a moment (see Ailments). hard: 1 for a light one, up to 3
function Enemy:feel(element, color, hard) self.ail = Ailments[element](self, color, hard) end

-- What else happens at a moment of an act: { seconds, sound =, pitch =, volume = }, { seconds, burst =, at = (a bone), count =,
-- size =, color = } and { seconds, thud = (a foot or a hand that hits the ground), hard = }.
function Enemy:_cue(cue)
	if self.silent then return end
	if cue.sound then Audio.at(cue.sound, self:where("Chest"), cue.pitch, cue.volume) end -- some of them stand on the island
	if cue.burst then Effects.burst(self:where(cue.at), cue.burst, cue.color or self.tone, cue.count or 1, (cue.size or 1) * self.size) end
	if cue.thud then
		Effects.dustRing(self:where(cue.thud) * v3(1, 0, 1) + v3(0, self.spot.Y + 0.1, 0), 2.4 * cue.hard * self.size, 0.34, 5, self.kind.dust)
		self:jolt(-0.3 * cue.hard)
		CameraRig.dip = math.max(CameraRig.dip, 0.25 * cue.hard)
	end
end

---- Bones

-- From a place seen from the spot to one in the world, and back
function Enemy:world(at) return self.frame * (at * self.size) end
function Enemy:seen(place) return self.frame:PointToObjectSpace(place) / self.size end

-- The same for a place that is turned, too
function Enemy:worldFrame(at) return self.frame * (cf(at.Position * self.size) * at.Rotation) end
function Enemy:seenFrame(place)
	local at = self.frame:ToObjectSpace(place)
	return cf(at.Position / self.size) * at.Rotation
end

-- Where a bone is in the world.
function Enemy:where(bone) return self:world(self.now[bone].Position) end

-- Puts a bone somewhere, seen from the spot, turned from how it is at rest. Returns its place.
function Enemy:put(name, at, turn)
	local place = cf(at) * turn
	self.now[name] = place
	self.bones[name].Transform = cf((at - self.rest[name]) * self.size) * turn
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

-- A piece is gone at once and for good. Whoever calls this shows what has become of it.
function Enemy:lose(name) self.loose[name] = { gone = true, with = {} } end

-- Something that was no bone of it falls like its pieces: a stone or a splinter, which is a part. at: where it is, seen from the
-- spot. It stays where it falls, whatever the enemy does then, and goes out with it, or after some seconds.
function Enemy:scatter(part, at, push, spin, seconds)
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	local piece = { at = at.Position, turn = at.Rotation, speed = push, spin = spin, floor = 0, block = { Vector3.zero, part.Size / 2 }, with = {}, frame = self.frame }
	self.loose[part] = piece
	part.Size *= self.size
	part.CFrame = self:_lies(piece)
	part.Parent = self.model
	if seconds then task.delay(seconds, self._goOut, self, part, piece) end
end

-- Where a loose piece is in the world.
function Enemy:_lies(piece)
	return (piece.frame or self.frame) * cf(piece.at * self.size) * piece.turn
end

-- How far away from there such a stone is drawn: nobody sees it either while the enemy is out of the picture.
function Enemy:_off() return self.gone and self.gone - self.spot.Position or Vector3.zero end

-- The way from it to whoever looks on, flat over the ground and seen from the spot.
function Enemy:onlooker()
	local way = self.frame:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position) * v3(1, 0, 1)
	return way.Magnitude > 1 and way.Unit or -Vector3.zAxis
end

function Enemy:_dust(piece)
	if self.gone then return end
	local ground, half = self:_lies(piece).Position * v3(1, 0, 1) + v3(0, self.spot.Y + 0.1, 0), piece.block[2]
	if piece.down or half.X * half.Y * half.Z < LUMP then
		Effects.burst(ground + Vector3.yAxis * 0.3, "puff", self.kind.dust, 2, 0.4 * self.size)
	else
		Effects.dustRing(ground, (1.4 + half.X) * self.size, 0.32 * self.size, 5, self.kind.dust)
		Audio.play("stone.piece")
	end
end

function Enemy:_fallOn(dt)
	for name, piece in self.loose do
		if piece.gone then
			if typeof(name) == "string" then self:put(name, AWAY, CFrame.identity) else self.loose[name] = nil end
			for other in piece.with do self:put(other, AWAY, CFrame.identity) end
			continue
		end
		local half = piece.block[2]
		piece.speed += GRAVITY * dt / self.size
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
				piece.breaks(self:_lies(piece))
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
			name.CFrame = self:_lies(piece) + self:_off()
			continue
		end
		local place = self:put(name, piece.at - piece.turn * piece.block[1], piece.turn)
		for other, seat in piece.with do self:put(other, (place * seat).Position, (place * seat).Rotation) end
	end
end

---- Pieces that come together

-- A piece that lies on the ground, and that flies to its place in the body: at a time of the act, within some seconds. at: where it
-- lies, over the ground and seen from the spot. with: bones that go along with it.
function Enemy:build(name, at, time, seconds, with)
	local half = self.kind.blocks[name][2]
	self.building[name] = {
		lies = cf(at.X, half.Y * 0.8, at.Z) * CFrame.Angles(at.X * 1.7, at.Z * 2.3, at.X + at.Z) * cf(-self.kind.blocks[name][1]),
		time = time, seconds = seconds, with = with or {},
	}
end

function Enemy:_buildOn(time)
	for name, piece in self.building do
		local goal, share = self.now[name], (time - piece.time) / piece.seconds
		if share >= 1 then
			self.building[name] = nil
			if not self.silent then -- it hits, and one feels it
				Audio.play("stone.piece")
				Effects.burst(self:where(name), "sparkle", self.tone, 3, 0.4 * self.size)
				Effects.burst(self:where(name), "puff", self.kind.dust, 2, 0.32 * self.size)
				CameraRig.shake = math.max(CameraRig.shake, 0.14)
			end
			continue
		end
		local seats = {}
		for _, other in piece.with do seats[other] = goal:ToObjectSpace(self.now[other]) end
		if share > 0 and not piece.up then
			piece.up = true
			if not self.silent then Effects.burst(self:world(piece.lies.Position), "puff", self.kind.dust, 1, 0.4 * self.size) end
		end
		share = math.max(0, share)
		local place = piece.lies:Lerp(goal, share * share * (1.7 - 0.7 * share)) + Vector3.yAxis * 5 * share * (1 - share)
		self:put(name, place.Position, place.Rotation)
		for other, seat in seats do self:put(other, (place * seat).Position, (place * seat).Rotation) end
	end
end

---- Every frame

-- Somebody heavy doesn't turn round on the spot like a toy, however fast the move wants it: the head and the chest go first, the rest
-- follows with a step, and that hits the floor.
local WHEELS = 40 -- degrees that it has to be late for that step
function Enemy:_wheel(values, dt)
	local look = self.spot.LookVector
	local facing = math.deg(math.atan2(look.X, -look.Z))
	self.late += self.facing and (facing - self.facing + 180) % 360 - 180 or 0
	self.facing = facing
	local most = 180 / self.kind.turns * dt
	self.late -= math.clamp(self.late, -most, most)
	if self.late == 0 and not self.wheels then return end
	local share = math.clamp(self.late / 90, -1, 1)
	self.wheels = self.wheels or math.abs(self.late) > WHEELS and (self.late > 0 and "rightFoot" or "leftFoot")
	values.body[4] -= self.late
	values.hips[4] += 10 * share
	values.chest[1] += 30 * share
	values.head[1] += 50 * share
	if not self.wheels then return end
	values[self.wheels][2] += 1.1 * math.sin(math.pi * math.min(1, math.abs(share)))
	if self.late ~= 0 then return end
	self:_cue({ sound = "stone.step", thud = self.wheels == "rightFoot" and "RightFoot" or "LeftFoot", hard = 1 })
	self.wheels = nil
end

-- It doesn't let whoever has the turn out of its sight (enemy.sight, a place in the world), and is on its guard as far as somebody
-- aims at it (enemy.wary, from 0 to 1). All of that only as long as it stands there. On the ground it hangs its head, and lifts it for
-- somebody who turns to it (enemy.called).
function Enemy:_attend(values, dt)
	local turn, nod = 0, 0
	if self.sight then
		local at = self.spot:PointToObjectSpace(self.sight) / self.size
		turn = math.deg(math.atan2(at.X, -at.Z))
		nod = math.clamp(math.deg(math.atan2(self.rest.Head.Y - at.Y, (at * v3(1, 0, 1)).Magnitude)), -NODS, NODS)
		if math.abs(turn) > 110 then turn, nod = 0, 0 end -- behind it
	end
	local soon = 1 - math.exp(-dt * 5)
	self.gaze[1] += (math.clamp(turn, -SEES, SEES) - self.gaze[1]) * soon
	self.gaze[2] += (nod - self.gaze[2]) * soon
	self.guard += (self.wary - self.guard) * (1 - math.exp(-dt * 9))
	self.tired += ((self.weak and 1 or 0) - self.tired) * (1 - math.exp(-dt * 2.5))

	local low = self.act and self.act.low
	local much = low and 0 or self.calm
	self.heed += ((low and self.called and 1 or 0) - self.heed) * (1 - math.exp(-dt * 7))
	for name, share in { guard = self.guard * much, worn = self.tired * much * (1 - 0.6 * self.guard) } do
		for channel, pose in share > 0.01 and self.kind[name] or {} do
			for i, value in pose do values[channel][i] += (value - self.kind.stance[channel][i]) * share end
		end
	end
	local eyes = low and self.heed or math.max(much, HEEDS)
	values.head[1] += self.gaze[1] * eyes
	values.head[2] += low and (RAISED + self.gaze[2] - values.head[2]) * eyes or self.gaze[2] * eyes
	values.chest[1] += self.gaze[1] * 0.3 * much
end

function Enemy:update(now)
	local dt = math.clamp(now - self.last, 0, 0.1)
	self.last = now
	if self.still then
		if now < self.still then return end
		self.still = nil
	end
	local pace = (self.pace or 1) * (self.haste or 1) / self.slow
	if pace ~= 1 then -- slower than usual: the act began later, and less time has passed
		self.began += dt * (1 - pace)
		dt *= pace
	end
	local act, time = self.act, math.max(0, now - self.began)
	if act and act.low and not CharacterModels.quiet and now > self.rises then -- the move is over
		self.beaten = nil
		self:play("rise")
		if self.kind.rising then self.kind.rising(self) end
		act, time = self.act, 0
	elseif act and (time >= act.to and not self.hold or CharacterModels.quiet and act == self.idling) then
		if self.beaten and CharacterModels.quiet then self:_sink() else self:relax(act.back or 0.45) end
		act, time = self.act, 0
	elseif not act and now > self.bored then
		self:relax(0.3)
		if not CharacterModels.quiet and self.wary < 1 then
			local idles = self.kind.idles
			self.idle = (self.idle + math.random(#idles - 1) - 1) % #idles + 1 -- never the same twice
			self:play(idles[self.idle])
			self.idling = self.act
		end
	end
	while act and act.cues and act.cues[self.heard + 1] and time >= act.cues[self.heard + 1][1] do
		self.heard += 1
		self:_cue(act.cues[self.heard])
	end
	local plans = self.plans
	for i = #plans, 1, -1 do
		if self.plans == plans and time >= plans[i][1] then table.remove(plans, i)[2]() end
	end
	if self.plans ~= plans then act, time = self.act, 0 end -- one of them has begun something else

	local values = {}
	for channel, keys in self.keys do
		local pose, change = Keys.at(keys.from, keys.speed, keys.rows, time)
		self.values[channel], self.speeds[channel] = pose, change
		values[channel] = table.clone(pose)
		self.life:give(channel, values[channel], change, dt)
	end
	self.calm += ((not act and 1 or act.sway or 0.25) - self.calm) * (1 - math.exp(-dt * 2.5))
	self:_attend(values, dt)
	if self.kind.turns then self:_wheel(values, dt) end
	local low = act and act.low
	local air = self.life:stand(values, self.calm, dt, now, low and self.kind.pants or self.kind)
	if low then
		values.chest[2] -= 0.4 * air
		values.glow[1] += 0.03 * air
	end
	if self.ail and (self.gone or self.ail(values, dt)) then self.ail = nil end -- whoever is out of the picture doesn't burn on in there
	if self.weak and now > self.leaks then
		self.leaks = now + 0.7 + 1.1 * math.random()
		if self.calm > 0.6 and not self.gone then self.kind.leak(self) end
	end

	local body = values.body
	self.away = v3(body[1], body[2], -body[3]) * self.size
	self.frame = self.spot * cf(self.away) * Limbs.turned(body[4], body[5], body[6])
	self:_draw()
	self.kind.pose(self, values, now, dt)
	if act and act.scrapes and self.kind.scrape then self.kind.scrape(self) end
	self:_buildOn(time)
	self:_fallOn(dt)
	if self.adorn then self.adorn(values.glow[1], dt) end
	-- The glow of the body itself (EmissiveStrength, EmissiveTint) has to stay as it is. While several bodies change theirs in
	-- every frame, Roblox draws all bodies late, those of the heroes too: after a cut one sees them where they were before.
	if self.lamp then
		local lamp, shine = self.kind.lamp, math.max(0, values.glow[1]) * (self.lit or 1)
		self.lamp.Position = self.offset:PointToObjectSpace(self.now[lamp.on] * lamp.at * self.size)
		self.light.Brightness = lamp.bright * math.clamp(shine + 0.14 * math.sin(now * 2.1 + self.phase), 0, 2.4)
		self.flare.Enabled = shine > 1.1 and not self.gone and not self.dim -- dim: something dark is before it
		self.flare.ImageLabel.ImageTransparency = 1 - 0.6 * math.clamp((shine - 1) / 2, 0, 1)
	end
end

return EnemyActors
