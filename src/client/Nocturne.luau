-- Nocturne, the giant Celeste turns into: a faceless figure in a gown of night sky, with a stained-glass window for a halo. She hovers behind the
-- team, and a lantern keeps her place in the line, so that enemies have something to strike. NocturneBody builds her, her
-- motion is written here. Same methods as a hero from CharacterModels.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Characters = require(Shared.Data.Characters)
local Images = require(Shared.Data.Images)
local Outline = require(Shared.Outline)
local Effects = require(script.Parent.Effects)
local Keys = require(script.Parent.Keys)
local NocturneBody = require(script.Parent.NocturneBody)
local RoseWindow = require(script.Parent.RoseWindow)
local follow = require(script.Parent.Spring)

local Nocturne = {}
Nocturne.__index = Nocturne

local rad, sin, cos, rgb, v3 = math.rad, math.sin, math.cos, Color3.fromRGB, Vector3.new
local up, FRONT = Vector3.yAxis, v3(0, 0, -1)
local aim, hang, NECK = NocturneBody.aim, NocturneBody.hang, NocturneBody.NECK

local HOVER = 13.6 -- how high her waist is, in studs
local SALVATION = 1.15 -- how much bigger she is in the Salvation State
local LOOMING = 1.35 -- and during her ultimate
local DEEP = 34 -- how far below the ground she starts when she rises
local LANTERN = 5 -- how tall the lantern is, in studs
local HALO, HALO_SIZE = v3(0, 9.4, 2.2), 17
local EDGE, FURY, PALE = rgb(214, 74, 168), rgb(255, 60, 150), rgb(255, 218, 242) -- lines around her, around her in the Salvation State, and around the arms of light
local HAZE = 0.55 -- how see-through the arms of light are
local ALONG = CFrame.Angles(0, 0, math.pi / 2) -- turns what lies along X so that it stands upright


-- Keys are { time, lean, left arm, right arm, reach, fan, lift }: seconds; degrees forward, both arms upwards, both arms
-- towards the front, the arms of light towards the front (or opened wide, below 0); and studs up. A motion starts from
-- whatever pose she is in.
local MOTIONS = {
	-- The right hand rises, then lets the scales fall
	judge = { hit = 0.85, keys = { { 0.4, -5, 8, 62, 10, -14, 0.6 }, { 0.62, -6, 10, 68, 8, -18, 0.8 }, { 0.86, 11, -8, -24, 34, 16, -0.4 }, { 1.25, 9, -6, -18, 30, 10, -0.3 }, { 1.8, 0, 0, 0, 0, 0, 0 } } },
	-- Both arms are wide open, and close over what lies before her. Then her hands press down on it
	shelter = { hit = 0.6, keys = { { 0.01, -9, 46, 46, 2, -26, 1 }, { 0.16, -6, 40, 40, 14, -18, 0.8 }, { 0.56, 12, -8, -8, 62, 40, -0.4 }, { 0.9, 14, -16, -16, 72, 56, -0.8 }, { 2.4, 13, -14, -14, 68, 52, -0.7 } } },
	-- She lifts something up in her right hand, holds it over everyone, and lets it fly into the sky. She is so large meanwhile
	-- that the hem of her gown lies on the ground
	summon = { hit = 1, slow = 0.1, keys = { { 0.01, 9, -58, -34, 30, 40, -4.4 }, { 0.6, -7, -14, 58, 8, -14, -4.4 }, { 0.88, -4, -18, 50, 14, -20, -4.5 }, { 1.08, -13, -22, 78, -6, -34, -4.2 }, { 2.6, -14, -20, 74, -6, -32, -4.2 } } },
	-- It is her turn, and she looks down on her foes. Her arms are low, or her sleeves would hang before them
	turn = { hit = 0, keys = { { 0.7, 3, -22, -46, 14, 52, 0.2 } } },
	-- Ready to close her arms, for as long as the player thinks it over
	skillReady = { hit = 0.5, keys = { { 0.6, -3, 48, -50, 12, 52, 0.9 } } },
	-- Leans over the field and holds something there in her right hand
	hold = { hit = 0, keys = { { 0.01, 13, -44, -6, 58, 50, 0 } } },
	-- What she summoned comes down
	mercy = { hit = 0.3, keys = { { 0.3, 12, -20, -20, 30, 24, -0.6 }, { 1.2, 9, -12, -12, 24, 14, -0.3 } } },
	-- Rising for the first time: her arms hang down, and then they rise from her hips and open wide. The hem of her gown stays on
	-- the ground. Then she bends down to everyone and holds out her hands
	rise = { hit = 1.2, slow = 0.13, keys = { { 0.01, 14, -86, -86, 26, 80, -2.6 }, { 1.02, 8, -84, -84, 24, 70, -2.6 }, { 1.42, -9, 44, 44, -6, -26, -2.4 }, { 1.95, -8, 38, 38, -4, -24, -1.8 }, { 2.85, 9, -10, -10, 46, 4, -0.8 }, { 3.4, 10, -12, -12, 48, 6, -0.6 }, { 4.7, 0, 0, 0, 0, 0, 0 } } },
	hurt = { hit = 0, keys = { { 0.09, -8, 16, 16, 14, 18, 0.3 }, { 0.6, 0, 0, 0, 0, 0, 0 } } },
	-- Somebody does her good: she bows to them, and her sleeves open a bit
	answer = { hit = 0.4, keys = { { 0.42, 9, 14, 14, 30, -6, 0.5 }, { 0.8, 8, 12, 12, 28, -6, 0.5 }, { 1.5, 0, 0, 0, 0, 0, 0 } } },
}
local STILL = { 0, 0, 0, 0, 0, 0 }
local LATE = 0.07 -- seconds her hands are behind her shoulders. Some motions have a longer time (slow)
local CLOTH = 8 -- how far below an arm the end of its sleeve hangs, in studs
local HEAVY = 4 -- Spring is made for heroes: she is so many times as large

---- Things around her

-- Ribbons of light that wind around her from the ground up. Each is a row of beams, wide and faint with a bright thread
-- inside. :_moveRibbons keeps the points between them where they belong.
local STEPS, TURNS = 7, 1.35 -- beams in a row, and how often a ribbon goes around her
local function addRibbons(holder, color, deep)
	local list = {}
	for i = 1, 2 do
		local ribbon = { points = {}, beams = {} }
		for k = 0, STEPS do ribbon.points[k] = Instance.new("Attachment", holder) end
		for k = 1, STEPS do
			for _, layer in { { i == 1 and color or deep, 0.75, 0.76 }, { PALE:Lerp(color, 0.35), 0.15, 0.15 } } do
				local beam = Instance.new("Beam")
				beam.Name = "Ribbon"
				beam.Attachment0, beam.Attachment1 = ribbon.points[k - 1], ribbon.points[k]
				beam.Color, beam.Transparency = ColorSequence.new(layer[1]), NumberSequence.new(layer[3])
				beam.LightEmission, beam.LightInfluence, beam.Brightness = 0.25, 0, 1.3
				beam.Width0, beam.Width1 = layer[2] * sin((k - 1) / STEPS * math.pi) + 0.02, layer[2] * sin(k / STEPS * math.pi) + 0.02
				beam.FaceCamera, beam.Segments = true, 14
				beam.Parent = holder
				table.insert(ribbon.beams, beam)
			end
		end
		list[i] = ribbon
	end
	return list
end

-- Crystals that drift around her, and shadow that trickles out of her robe.
local function addDrift(holder, colors)
	local crystals = Effects.emitter("shard", colors.color, 0.7)
	crystals.Color = ColorSequence.new(PALE, colors.color)
	crystals.Orientation, crystals.Acceleration = Enum.ParticleOrientation.FacingCamera, v3(0, 0.12, 0)
	crystals.Speed, crystals.Lifetime = NumberRange.new(0.2, 0.9), NumberRange.new(3, 6)
	crystals.Rotation, crystals.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-24, 24)
	crystals.Rate, crystals.Enabled = 4, true
	crystals.Parent = holder
end

---- Making her

-- anchor is the spot on the ground below her. Her lantern stands wherever place() puts her.
function Nocturne.create(anchor)
	local def = Characters.Celeste.forms.Nocturne
	local colors = def.colors
	local model = Instance.new("Model")
	model.Name = "Nocturne"
	local body = NocturneBody.new(model)
	local self = setmetatable({
		id = "Nocturne", def = def, model = model, body = body, anchor = anchor, home = anchor, spot = anchor,
		moved = {}, places = {}, pose = STILL, speed = STILL, late = STILL, last = 0, tall = 1, grown = 1, size = 1, open = 1, flare = 0, flareSpeed = 0,
	}, Nocturne)

	self.halo = RoseWindow.new(HALO_SIZE, 1.35)
	self.halo.model.Parent = model
	body.air.CFrame = anchor * CFrame.new(0, HOVER, 0)
	addDrift(body.air, colors)
	self.ribbons = addRibbons(body.air, colors.color, rgb(160, 110, 255))
	self.hem = Effects.makePart(anchor, v3(8, 1, 7))
	self.hem.Parent = model
	local shadow = Effects.emitter("puff", colors.deep:Lerp(Color3.new(), 0.6), 1.3)
	shadow.EmissionDirection, shadow.SpreadAngle = Enum.NormalId.Bottom, Vector2.new(50, 50)
	shadow.Speed, shadow.Lifetime, shadow.Enabled = NumberRange.new(1, 4), NumberRange.new(1.2, 2.2), true
	shadow.Parent = self.hem
	self.shadow = shadow

	-- The lantern, its light and the thread of light to her hand
	local lantern = Shared.Models.Props.Lantern:Clone()
	lantern.Size *= LANTERN / lantern.Size.Y
	lantern.Parent = body.things
	self.lantern = lantern
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range = colors.color, 0.4, 12
	light.Parent = lantern
	self.light = light
	local motes = Effects.emitter("glow", colors.color, 0.6)
	motes.Rate, motes.Enabled = 5, true
	motes.Parent = lantern
	self.motes = motes
	local top = Instance.new("Attachment", lantern)
	top.Position = v3(0, LANTERN / 2, 0)
	self.held = Instance.new("Attachment", body.air) -- where her right hand is
	local thread = Instance.new("Beam")
	thread.Name = "Thread"
	thread.Attachment0, thread.Attachment1 = top, self.held
	thread.Texture, thread.TextureMode, thread.TextureSpeed, thread.TextureLength = Images.streak, Enum.TextureMode.Wrap, 0.6, 14
	thread.FaceCamera, thread.Width0, thread.Width1 = true, 0.3, 0.5
	thread.CurveSize0, thread.CurveSize1, thread.Segments = 6, -3, 16
	thread.LightEmission, thread.LightInfluence, thread.Brightness = 0.6, 0, 1.6
	thread.Color, thread.Transparency = ColorSequence.new(colors.color), NumberSequence.new(0.25, 0.65)
	thread.Parent = lantern
	self.thread = thread

	self.outline = Outline(body.body)
	self.outline.OutlineColor = EDGE
	Outline(body.things)
	for _, holder in { body.ghost, body.extra } do
		local edge = Outline(holder)
		edge.OutlineColor, edge.FillColor, edge.FillTransparency = PALE, PALE, 0.8
		for _, part in holder:GetChildren() do if part:IsA("BasePart") then part.Transparency = HAZE end end
	end

	self:_resize(1)
	self:setGrief(0, 10)
	return self
end

function Nocturne:_resize(factor)
	self.size = factor
	for _, info in self.body.sized do info.part.Size = info.size * factor end
	for _, info in self.body.pieces do
		info.part.Size = info.size * factor
		info.scaled, info.offset = CFrame.new(info.place.Position * factor) * info.place.Rotation, CFrame.new(info.middle * factor)
	end
end

-- Call it once she is in the world.
function Nocturne:start() self:update(os.clock()) end

function Nocturne:run() end

function Nocturne:place(spot) self.spot = spot end

function Nocturne:headPosition() return self.head end

function Nocturne:_go(keys, slow)
	self.from, self.fromSpeed, self.motion, self.began, self.behind = self.pose, self.speed, keys, os.clock(), slow or LATE
end

-- Returns the seconds until the move lands and until it ends. She stays in its last pose. Whatever heroes do when they get
-- something from somebody (thanks, catch, gale …) is a bow of hers.
function Nocturne:play(name)
	local motion = MOTIONS[name] or MOTIONS.answer
	self:_go(motion.keys, motion.slow)
	return motion.hit, motion.keys[#motion.keys][1]
end

-- She stays in her last pose by herself (see Hero:stay).
function Nocturne:stay() end

function Nocturne:shake() end -- nothing shakes somebody as large as this

-- Jumps ahead in what she is doing.
function Nocturne:skip(seconds)
	self.began -= seconds
	if self.risingSince then self.risingSince -= seconds end
	self:update(os.clock())
	self.late = self.pose
	self:_calm()
end

-- Her sleeves hang still and her halo is behind her: she was put somewhere else.
function Nocturne:_calm()
	self.haloAt = nil
	for _, arm in self.body.arms do arm.swing = nil end
	self:update(os.clock())
end

-- She is at once where her right hand is at a place, and holds something there. Her own scales and the thread to her lantern are
-- gone meanwhile. glide(0) brings her back.
function Nocturne:hold(place)
	self.way, self.stowed, self.thread.Enabled = nil, true, false
	self:play("hold")
	self:skip(1)
	self.anchor += place - self.held.WorldPosition
	self:_calm()
end

-- Floats forwards over the field, some studs away from her usual place, or back to it with 0, or to a place on the ground.
-- Without seconds she is there at once. bare: her own scales are gone meanwhile.
function Nocturne:glide(studs, seconds, bare)
	self.stowed, self.thread.Enabled = bare, true
	local goal = typeof(studs) == "Vector3" and self.home.Rotation + studs or self.home * CFrame.new(0, 0, -studs)
	self.way = seconds and { from = self.anchor, to = goal, began = os.clock(), seconds = seconds }
	if seconds then return end
	self.anchor = goal
	self:_calm()
end

-- Rises out of the ground behind the team, over some seconds. Her halo opens once she stands, its lights go on one after another,
-- and it blazes for a while. Her outline comes when most of her is there, and the arms of light when her own ones open.
function Nocturne:emerge(seconds)
	self.risingSince, self.riseTime = os.clock(), seconds
	self:play("rise")
	self.blazing = true
	self.halo:light(0, 0)
	self.outline.OutlineTransparency = 1
	Effects.tween(self.outline, 0.25, { OutlineTransparency = 0 }, nil, nil, seconds * 0.4)
	self:_showGhost(false)
	task.delay(MOTIONS.rise.hit * 0.95, self._showGhost, self, true, 0.4)
	task.delay(seconds + 2, function()
		self.blazing = false
		self.halo:light(self.grief, 1)
	end)
end

-- Her arms of light are there or not. With seconds they appear slowly.
function Nocturne:_showGhost(on, seconds)
	local ghost, edge = self.body.ghost, self.body.ghost:FindFirstChildOfClass("Highlight")
	ghost.Parent = on and self.model or nil
	if not (on and seconds) then return end
	for _, part in ghost:GetChildren() do
		if part:IsA("BasePart") then
			part.Transparency = 1
			Effects.tween(part, seconds, { Transparency = HAZE })
		end
	end
	edge.OutlineTransparency, edge.FillTransparency = 1, 1
	Effects.tween(edge, seconds, { OutlineTransparency = 0, FillTransparency = 0.8 })
end

-- Towers over everything, for as long as a move takes. on can also be how many times as large she is. With cut she is so at
-- once.
function Nocturne:loom(on, cut)
	self.looming = on
	self:_grow()
	if not cut then return end
	self:_resize(self.grown)
	self:_calm()
end

function Nocturne:_grow()
	self.tall = self.salvation and SALVATION or 1 -- how large she is between her moves
	self.grown = self.tall * (self.looming == true and LOOMING or self.looming or 1)
end

-- Back to hovering.
function Nocturne:rest(seconds)
	self:_go({ { math.max(seconds or 0.6, 0.3), 0, 0, 0, 0, 0, 0 } })
end

-- Every Grief lights a tenth of her halo. At the most she is in the Salvation State: taller, burning at the edges, wrapped
-- in shadow, and with more arms. Returns whether she has just entered it.
function Nocturne:setGrief(grief, max)
	local salvation = grief >= max
	local entered = salvation and not self.salvation
	self.salvation, self.grief = salvation, grief / max
	self:_grow()
	if not self.blazing then self.halo:light(self.grief) end
	self.halo:shine(salvation and 2.1 or 1.35)
	self.body.extra.Parent = salvation and self.model or nil
	Effects.tween(self.outline, 0.6, { OutlineColor = salvation and FURY or EDGE })
	Effects.tween(self.light, 0.4, { Brightness = salvation and 1.6 or 0.4 + grief / max * 0.6, Range = salvation and 20 or 12 })
	self.motes.Rate = salvation and 26 or 5 + grief
	self.shadow.Rate = salvation and 24 or 8
	if entered then self:update(os.clock()) end -- puts the new arms where they belong
	return entered
end

---- Motion


function Nocturne:_move(part, place)
	table.insert(self.moved, part)
	table.insert(self.places, place)
end

-- A direction out of angles: degrees upwards, and degrees from the side towards the front. side is -1 on her left.
local function direction(side, raise, front)
	raise, front = rad(raise), rad(front)
	return v3(side * cos(raise) * cos(front), sin(raise), -cos(raise) * sin(front))
end

function Nocturne:_moveArm(arm, chest, now, passed)
	local size, parts = self.size, arm.parts
	local _, left, right, toFront, fan = table.unpack(self.pose)
	local _, lateLeft, lateRight, lateFront, lateFan = table.unpack(self.late)
	local side, wave = arm.side, sin(now * 0.9 + arm.phase)
	local first, second, third, tip
	if arm.falls then
		local raise, late = side < 0 and left or right, side < 0 and lateLeft or lateRight
		first = direction(side, arm.raise + raise * 0.75 + wave * 1.5, toFront * 0.7)
		second = direction(side, arm.raise + 34 + (raise + late) * 0.5 + wave * 2.5, 6 + (toFront + lateFront) * 0.5 * 1.35)
		third = direction(side, arm.raise + 10 + late * 1.1 + wave * 4, 4 + lateFront * 1.25)
		tip = 38 - math.min(late, 0) * 4 -- the palm looks at the sky, and at the ground when the arm comes down
	else
		local wide = math.max(-fan, 0) * 0.3 * (arm.raise > 0 and 1 or -0.4)
		first = direction(side, arm.raise + wide + wave * 3, fan - 10)
		second = direction(side, arm.raise * 0.85 + wide - 5 + wave * 5, (fan + lateFan) * 0.5 * 1.2 - 2)
		tip = 58
	end
	local shoulder = arm.shoulder * size
	local elbow = shoulder + first * arm.upper * size
	local wrist = elbow + second * arm.lower * size

	local function put(part, place) self:_move(part, chest * place * CFrame.new(arm.middles[part] * size)) end
	-- x along the hand or the arm, y to where the palm looks
	local function reach(from, along)
		local palm = v3(0, cos(rad(tip)), -sin(rad(tip)))
		palm = (palm - along * palm:Dot(along)).Unit
		return CFrame.fromMatrix(from, along, palm, along:Cross(palm))
	end
	if not arm.falls then
		put(parts.whole, reach(shoulder, (wrist - shoulder).Unit))
		return wrist
	end
	put(parts.palm, reach(wrist, third))

	-- Sleeves open towards the hand. Their cloth hangs straight down, and is heavy: it swings after the arm
	put(parts.sleeve, hang(shoulder, first, FRONT))
	put(parts.cuff, hang(elbow, second, FRONT * side))
	local from, long = chest * (elbow + second * arm.lower * 0.55 * size), CLOTH * size
	arm.swing = arm.swing or {}
	local lag = (follow(arm.swing, (from - up * long) / HEAVY, passed, 5, 0.34, 0) * HEAVY - from) / long
	local aside = lag * v3(1, 0, 1)
	if aside.Magnitude > 0.8 then aside = aside.Unit * 0.8 end
	local hanging = chest:VectorToObjectSpace(aside + up * math.min(lag.Y, -0.35))
	local out = v3(second.X, 0, second.Z)
	local face = v3(-second.Z, 0, second.X)
	face = face.Magnitude > 0.1 and face.Unit or -FRONT
	for i, fall in arm.falls do
		local down = (out * (0.08 + 0.05 * sin(now * 1.2 + i * 0.7 + arm.phase)) + face * (0.06 * sin(now * 1.5 + i * 0.8) + self.flare * 0.006) + hanging).Unit
		put(parts["fall" .. i], hang(elbow + (second * arm.lower * fall[1] - up * (0.1 + 0.55 * fall[1])) * size, down, face))
	end
	return wrist
end

-- Puts a strip of cloth where it belongs and lets its end blow about.
function Nocturne:_moveStrip(strip, frame, root, start, tip, finish, now)
	local size, beam = self.size, strip.beam
	local blown = v3(sin(now * 1.3 + strip.phase), 0.6 * sin(now * 1.7 + strip.phase * 1.4), cos(now * 1.1 + strip.phase)) * strip.sway * size
	beam.Attachment0.WorldCFrame, beam.Attachment1.WorldCFrame = frame * aim(root, start, FRONT) * ALONG, frame * aim(tip + blown, (finish + blown * 0.12 / size).Unit, FRONT) * ALONG
	beam.CurveSize0, beam.CurveSize1, beam.Width0 = strip.bend * size, strip.bend * size, strip.width * size
end

-- Where a ribbon is, from its lower end (0) to its upper end (1).
local function ribbonPoint(t, number, now)
	local turn = (t * TURNS + number / 2) * 2 * math.pi + now * 0.45
	local wide = 9.5 - 6 * sin(t * math.pi * 0.8) + 1.2 * sin(now * 0.7 + t * 5 + number)
	return v3(sin(turn) * wide * 1.2, -9.5 + 17 * t + 1.1 * sin(now * 0.9 + t * 7 + number * 2), cos(turn) * wide * 0.8)
end

function Nocturne:_moveRibbons(waist, now)
	local size = self.size
	for number, ribbon in self.ribbons do
		for k, point in ribbon.points do
			local spot, ahead = ribbonPoint(k / STEPS, number, now), ribbonPoint(k / STEPS + 0.01, number, now) - ribbonPoint(k / STEPS - 0.01, number, now)
			point.WorldCFrame = waist * aim(spot * size, ahead.Unit, up) * ALONG
			ribbon[k] = ahead.Magnitude * 50 / STEPS / 3 * size -- a third of the way to the next point
		end
		for i, beam in ribbon.beams do beam.CurveSize0, beam.CurveSize1 = ribbon[math.ceil(i / 2) - 1], ribbon[math.ceil(i / 2)] end
	end
end

function Nocturne:_moveScales(scales, lift, now)
	local size, side, parts, middles = self.size, scales.side, scales.parts, scales.middles
	local tilt = 7 * sin(now * 0.7 + side) + (self.pose[3] - self.pose[2]) * 0.3
	local foot = self.anchor * CFrame.new(v3(side * 11.5, HOVER - 9 + sin(now * 0.8 + side * 2) * 0.4, -3.5) * size + up * (lift * 0.6 - (self.stowed and 200 or 0))) * CFrame.Angles(0, rad(side * -14), rad(side * -4))
	self:_move(parts.stand, foot * CFrame.new(middles.stand * size))
	local beam = foot * CFrame.new(0, 6.32 * size, 0) * CFrame.Angles(0, 0, rad(tilt))
	self:_move(parts.beam, beam * CFrame.new(middles.beam * size))
	for i, x in { -2.65, 2.65 } do
		local pan = parts["pan" .. i]
		self:_move(pan, CFrame.new(beam * v3(x * size, -0.16 * size, 0)) * foot.Rotation * CFrame.Angles(rad(sin(now * 1.1 + i) * 3), 0, rad(sin(now * 1.3 + i * 2) * 3 - tilt * 0.2 + side * 4)) * CFrame.new(0, -pan.Size.Y * 0.48, 0))
	end
end

-- Called every frame.
function Nocturne:update(now)
	local passed = math.clamp(now - self.last, 0, 0.1)
	self.last = now
	if self.motion then
		if self.pace then self.began += passed * (1 - self.pace) end -- time passes slower
		local ended
		self.pose, self.speed, ended = Keys.at(self.from, self.fromSpeed, self.motion, now - self.began)
		if ended then self.motion = nil end
	end
	if self.way then
		local t = math.min((now - self.way.began) / self.way.seconds, 1)
		self.anchor = self.way.from:Lerp(self.way.to, TweenService:GetValue(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut))
		if t == 1 then self.way = nil end
	end
	-- Hands follow the arms a little later, and never stop all at once
	local late, share = {}, 1 - math.exp(-passed / (self.behind or LATE))
	for i, value in self.pose do late[i] = self.late[i] + (value - self.late[i]) * share end
	self.late = late
	if self.size ~= self.grown then
		local step = self.size + (self.grown - self.size) * (1 - math.exp(-passed * 7.5))
		self:_resize(math.abs(self.grown - step) < 0.002 and self.grown or step)
	end

	local lean, lift = self.pose[1], self.pose[6]
	local open = 1
	if self.risingSince then
		local t = (now - self.risingSince) / self.riseTime
		open = TweenService:GetValue(math.clamp(t * 1.6 - 0.75, 0.02, 1), Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		local lights = math.round(math.clamp((t - 0.47) * 3.6, 0, 1) * 10)
		if lights ~= self.halo.lit then self.halo:light(lights / 10, 0.12) end
		if t >= 1.1 then self.risingSince = nil end
		lift -= DEEP * (1 - TweenService:GetValue(math.min(t, 1), Enum.EasingStyle.Cubic, Enum.EasingDirection.Out))
	end
	-- Cloth and hair lag behind when she rises or falls: they spread out like a bell and swing back
	passed = math.min(passed, 0.05)
	local rising = passed > 0 and math.clamp((lift - (self.lastLift or lift)) / passed, -12, 12) or 0
	self.lastLift = lift
	self.flareSpeed += ((-rising * 1.1 - self.flare) * 26 - self.flareSpeed * 6) * passed
	self.flare += self.flareSpeed * passed
	table.clear(self.moved)
	table.clear(self.places)
	local size, breath = self.size, sin(now * 0.9)
	local waist = self.anchor * CFrame.new(0, HOVER * size + lift + breath * 0.35, 0)
	local chest = waist * CFrame.Angles(rad(-lean), 0, 0)
	local head = chest * CFrame.new(NECK * size) * CFrame.Angles(rad(-7 + breath * 1.5 - lean * 0.5), rad(sin(now * 0.45) * 4), 0)
	local bones = { chest = chest, head = head, hips = waist * CFrame.Angles(rad(-lean * 0.35), 0, 0) }
	self.head = head * ((NocturneBody.HEAD - NECK) * size)

	for _, info in self.body.pieces do
		local place = bones[info.bone] * info.scaled
		if info.sway > 0 then
			local sway, phase = info.sway, info.phase
			place *= CFrame.Angles(rad(sway * sin(now * 1.3 + phase) + math.clamp(self.flare * info.loose, -6, 14)), 0, rad(sway * 0.7 * sin(now * 1.1 + phase * 1.3)))
		end
		self:_move(info.part, place * info.offset)
	end
	for _, arm in self.body.arms do
		if arm.holder.Parent then
			local wrist = self:_moveArm(arm, chest, now, passed)
			if arm.falls and arm.side > 0 then self.held.WorldPosition = chest * wrist end
		end
	end
	for _, scales in self.body.scales do self:_moveScales(scales, lift, now) end
	self:_move(self.hem, waist * CFrame.new(0, -11 * size, 0))
	self:_move(self.lantern, self.spot * CFrame.new(0, 1 + LANTERN / 2 + sin(now * 1.6) * 0.2, 0) * CFrame.Angles(rad(sin(now * 1.1) * 3), rad(now * 14 % 360), rad(cos(now * 1.3) * 3)))
	workspace:BulkMoveTo(self.moved, self.places, Enum.BulkMoveMode.FireCFrameChanged)

	for _, strip in self.body.strips do self:_moveStrip(strip, bones[strip.bone], strip.root * size, strip.start, strip.tip * size, strip.finish, now) end
	self:_moveRibbons(waist, now)
	-- Her halo floats after her
	local behind = chest * CFrame.new(HALO * size)
	if self.haloAt and (self.haloAt.Position - behind.Position).Magnitude < 9 then behind = self.haloAt:Lerp(behind, 1 - math.exp(-passed * 7)) end
	self.haloAt = behind
	self.halo:resize(HALO_SIZE * size * open)
	self.halo:place(behind, now)
end

return Nocturne
