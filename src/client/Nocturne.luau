-- Nocturne, the giant Celeste turns into: a faceless figure in a gown of night sky, with a stained-glass window for a halo. She hovers behind the
-- team, and a lantern keeps her place in the line, so that enemies have something to strike. NocturneBody builds her, her
-- motion is written here. Same methods as a hero from CharacterModels.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Characters = require(Shared.Data.Characters)
local Images = require(Shared.Data.Images)
local Outline = require(Shared.Outline)
local Audio = require(script.Parent.Audio)
local Effects = require(script.Parent.Effects)
local Keys = require(script.Parent.Keys)
local Limbs = require(script.Parent.Limbs)
local NocturneBody = require(script.Parent.NocturneBody)
local RoseWindow = require(script.Parent.RoseWindow)
local follow = require(script.Parent.Spring)
local UIKit = require(script.Parent.UIKit)

local Nocturne = {}
Nocturne.__index = Nocturne

local rad, sin, cos, clamp, rgb, v3 = math.rad, math.sin, math.cos, math.clamp, Color3.fromRGB, Vector3.new
local up, FRONT, FLAT = Vector3.yAxis, v3(0, 0, -1), v3(1, 0, 1)
local aim, hang, NECK = NocturneBody.aim, NocturneBody.hang, NocturneBody.NECK

local HOVER = 13.6 -- how high her waist is, in studs
local SALVATION = 1.15 -- how much bigger she is in the Salvation State
local LOOMING = 1.35 -- and during her ultimate
local LANTERN = 5 -- how tall the lantern is, in studs
local HALO, HALO_SIZE = v3(0, 9.4, 2.2), 17
local EDGE, FURY, PALE = rgb(214, 74, 168), rgb(255, 60, 150), rgb(255, 218, 242) -- lines around her, around her in the Salvation State, and the thread in her ribbons
local GOLD = rgb(255, 208, 112) -- the edge of light on her hands, her arms of glass and her scales
local KINDLED = rgb(255, 156, 214) -- and the light in her hands
local HAZE, STAINED = 0.3, 0.72 -- how see-through the arms of glass are, and the light in them
local ALONG = CFrame.Angles(0, 0, math.pi / 2) -- turns what lies along X so that it stands upright

-- Keys are { time, lean, left arm, right arm, reach, fan, lift, bow, turn }: seconds; degrees forward, both arms upwards,
-- both arms towards the front, the arms of glass towards the front (or opened wide, below 0); studs up; and degrees that her
-- head bows and her shoulders turn to her right. What is left out at the end is 0. A motion starts from whatever pose she is in.
local MOTIONS = {
	-- She sinks a little, then her right hand rises, and lets the scales fall
	judge = { hit = 0.85, keys = { { 0.12, 5, -6, -12, 16, 6, -0.6, 7, -5 }, { 0.42, -7, 10, 66, 8, -18, 0.9, -5, 9 }, { 0.62, -6, 10, 68, 8, -18, 0.8, -4, 8 }, { 0.86, 11, -8, -24, 34, 16, -0.4, 10, -6 }, { 1.25, 9, -6, -18, 30, 10, -0.3, 6, -4 }, { 1.8 } } },
	-- Both arms are wide open, and close over what lies before her. She bows over it, and her hands press down on it
	shelter = { hit = 0.6, keys = { { 0.01, -9, 46, 46, 2, -26, 1, -8 }, { 0.16, -7, 42, 42, 12, -20, 0.9, -4 }, { 0.56, 14, -11, -11, 68, 46, -0.8, 10 }, { 0.74, 11, -8, -8, 64, 42, -0.4, 6 }, { 1, 14, -16, -16, 72, 56, -0.8, 12 }, { 2.4, 13, -14, -14, 68, 52, -0.7, 9 } } },
	-- She looks at something in her right hand, lifts it up over everyone, gathers strength, and lets it fly into the sky. She is so
	-- large meanwhile that the hem of her gown lies on the ground
	summon = { hit = 1, slow = 0.1, keys = { { 0.01, 9, -58, -34, 30, 40, -4.4, 14, -8 }, { 0.6, -7, -14, 58, 8, -14, -4.4, -6, 4 }, { 0.88, -2, -20, 46, 18, -22, -4.9, 2, 8 }, { 1.08, -14, -23, 80, -7, -36, -4, -14, -4 }, { 1.3, -12, -20, 73, -5, -31, -4.3, -11, -2 }, { 2.6, -14, -20, 74, -6, -32, -4.2, -10 } } },
	-- It is her turn, and she looks down on her foes, who stand to her left: that arm is over them, and her arms of glass are open. After
	-- a while she bends to them, passes her hand over them, and straightens up again
	turn = { hit = 0, slow = 0.12, keys = {
		{ 0.5, 8, -20, -50, 26, 10, -0.4, 12, -4 }, { 1.1, 4, -6, -44, 20, -10, 0.2, 8, -9 },
		{ 2.3, 9, 6, -48, 40, 2, -0.5, 14, -13 }, { 3.2, 8, 2, -40, 44, -2, -0.3, 13, 2 }, { 4.4, 2, -12, -24, 20, -16, 0.5, 4, 3 }, { 5.8, 4, -6, -44, 20, -10, 0.2, 8, -9 },
	} },
	-- Ready for a move, for as long as the player thinks it over: she lifts one hand, opens her arms, or closes her hands before her chest
	basicReady = { hit = 0.5, keys = { { 0.6, 2, -38, 22, 20, -14, 0.4, 4, 4 } } },
	skillReady = { hit = 0.5, keys = { { 0.6, -3, 36, 36, 14, -22, 0.9, 5, -6 } } },
	ultimateReady = { hit = 0.5, keys = { { 0.6, 4, -33, -33, 70, -14, 0.5, 15 } } },
	-- Leans over the field and holds something there in her left hand, and something else hangs below her right one
	hold = { hit = 0, keys = { { 0.01, 10, -40, -26, 58, 40, 0, 6 } } },
	-- Her judgment: she looks up from the balance that she holds, and bows her head when it falls
	verdict = { hit = 0.5, keys = { { 0.3, 10, -40, -14, 58, 30, 0, -10 }, { 0.36, 10, -40, -12, 58, 30, 0, -12 }, { 0.54, 10, -40, -58, 58, 54, 0, 20 }, { 1, 10, -40, -52, 58, 50, 0, 14 }, { 1.6, 10, -40, -44, 58, 46 } } },
	-- Her palms close around something before her chest, and she bows her head to it
	gather = { hit = 0.84, slow = 0.12, keys = { { 0.01, -4, -46, -46, 30, 40, -0.4, -2 }, { 0.36, 3, -33, -33, 72, -14, 0.4, 13 }, { 0.62, 4, -31, -31, 76, -18, 0.5, 14 }, { 0.84, 9, -35, -35, 90, -6, 0, 23 }, { 1.4, 9, -35, -35, 91, -4, 0, 23 } } },
	-- She leans on what lies between her hands, until it breaks. The arms of glass are wide open meanwhile
	crush = { hit = 0.14, keys = { { 0.01, 5, 4, 4, 62, -8, 0.4, 2 }, { 0.14, 19, -30, -30, 84, -20, -4.2, 18 }, { 0.34, 21, -34, -34, 88, -24, -4.8, 21 }, { 0.95, 13, -14, -14, 58, -14, -1.6, 8 }, { 1.6, 11, -8, -8, 52, 0, -0.4, 6 } } },
	-- What she summoned comes down, and she bows her head
	mercy = { hit = 0.3, keys = { { 0.3, 14, -24, -24, 34, 28, -1, 12 }, { 0.6, 10, -14, -14, 26, 16, -0.4, 14 }, { 1.4, 9, -12, -12, 24, 14, -0.3, 6 } } },
	-- Climbing out of the ground (see CLIMB) with her head bowed. The hem of her gown stays there, and once she stands her arms
	-- rise and open wide. Then she bends down to everyone and holds out her hands, one after the other
	rise = { hit = 1.5, slow = 0.12, keys = {
		{ 0.01, 34, -84, -84, 30, 80, 0, 16, 10 }, { 0.36, 38, -84, -84, 30, 80, 0, 20, 12 }, { 0.74, 24, -84, -84, 26, 74, 0, 16, -6 }, { 0.9, 31, -84, -84, 24, 70, 0, 24, -8 },
		{ 1.2, 11, -80, -80, 16, 50, -1.8, 22, 0 }, { 1.5, -9, 44, 44, -6, -26, -1.6, -4, 0 }, { 2, -8, 39, 39, -4, -24, -1.4, 0, 0 },
		{ 2.62, 7, 12, -8, 34, 4, -1, 4, 6 }, { 3, 10, -11, -11, 47, 6, -0.7, 7, 0 }, { 3.6, 10, -12, -12, 48, 6, -0.6, 7, 0 }, { 4.8 },
	} },
	hurt = { hit = 0, keys = { { 0.09, -9, 16, 20, 14, 18, 0.3, -9, 7 }, { 0.3, 3, 2, 4, 8, 6, -0.3, 8, 2 }, { 0.9 } } },
	-- Her time is over: she bows her head over her hands
	farewell = { hit = 1, slow = 0.12, keys = { { 0.3, 9, -30, -30, 64, 6, -0.4, 18 }, { 1.1, 13, -36, -36, 76, 4, -1.2, 26 } } },
	-- Somebody does her good: she bows to them, and her sleeves open a bit
	answer = { hit = 0.4, keys = { { 0.42, 9, 14, 14, 30, -6, 0.5, 12 }, { 0.8, 8, 12, 12, 28, -6, 0.5, 10 }, { 1.5 } } },
}
local STILL = table.create(8, 0)
for _, motion in MOTIONS do
	for _, key in motion.keys do
		for i = #key + 1, #STILL + 1 do key[i] = 0 end
	end
end

-- How deep in the ground she still is while she rises for the first time, in studs: { share of the time, depth }. One hand comes
-- up, falls on the ground and pulls her out as far as her shoulders. She sinks back a little, and then both push her up.
local CLIMB, DEEP = { { 0.24, 23.6 }, { 0.3, 23.4 }, { 0.5, 11.4 }, { 0.6, 12.9 }, { 0.84, -0.9 }, { 1, 0 } }, { 31 }
local GRASPS, FALLS = 0.15, 0.235 -- a hand is at its highest and on the ground, as shares of that time after it has come
local SECOND, LEAVES = 0.3, 0.67 -- when the other hand comes, and when they leave the ground again

local LATE = 0.07 -- seconds her hands are behind her shoulders. Some motions have a longer time (slow)
local CLOTH = 8 -- how far below an arm the end of its sleeve hangs, in studs
-- What a blow does to her: seconds, and how far she has given way by then. She turns her face to where it comes from
local FLINCH = { { 0, 0 }, { 0.09, 1 }, { 0.5, 0.86 }, { 1.15, 0 } }
local GIVES, FACES, SWINGS = 17, 30, 34 -- degrees that her chest turns, and her head, and how hard her gown swings
local HEAVY = 4 -- Spring is made for heroes: she is so many times as large

local function soft(t)
	t = clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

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

-- Crystals that drift behind her: none may ever hang before her empty face.
local function newCrystals(colors)
	local crystals = Effects.emitter("shard", colors.color, 0.7)
	crystals.Color = ColorSequence.new(PALE, colors.color)
	crystals.Orientation, crystals.Acceleration = Enum.ParticleOrientation.FacingCamera, v3(0, 0.12, 0.1)
	crystals.Speed, crystals.Lifetime = NumberRange.new(0.2, 0.8), NumberRange.new(3, 6)
	crystals.Rotation, crystals.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-24, 24)
	crystals.Rate, crystals.Enabled = 4, true
	return crystals
end

-- Mist of the night that flows out below her hem. Its edges are soft, so that it never looks like smoke.
local function newMist(colors)
	local mist = Effects.emitter("glow", colors.deep, 1)
	mist.Color, mist.LightEmission, mist.Brightness = ColorSequence.new(colors.deep:Lerp(colors.color, 0.3), colors.deep), 0.15, 1
	mist.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 9) })
	mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.65), NumberSequenceKeypoint.new(1, 1) })
	mist.EmissionDirection, mist.SpreadAngle, mist.Acceleration, mist.Drag = Enum.NormalId.Bottom, Vector2.new(80, 80), Vector3.zero, 1
	mist.Speed, mist.Lifetime, mist.ZOffset, mist.Enabled = NumberRange.new(1, 4), NumberRange.new(1.4, 2.4), -1, true
	return mist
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
		moved = {}, places = {}, swings = {}, wrists = {}, pose = STILL, speed = STILL, late = STILL, last = 0, tall = 1, grown = 1, size = 1, flare = 0, flareSpeed = 0,
	}, Nocturne)

	self.halo = RoseWindow.new(HALO_SIZE, 1.35)
	self.halo.model.Parent = model
	body.air.CFrame = anchor * CFrame.new(0, HOVER, 0)
	self.ribbons = addRibbons(body.air, colors.color, rgb(160, 110, 255))
	self.hem, self.back = Effects.makePart(anchor, v3(8, 1, 7)), Effects.makePart(anchor, v3(26, 20, 1))
	self.hem.Parent, self.back.Parent = model, model
	self.mist, self.crystals = newMist(colors), newCrystals(colors)
	self.mist.Parent, self.crystals.Parent = self.hem, self.back
	self.shine = Instance.new("SpotLight") -- see visit
	self.shine.Color, self.shine.Brightness, self.shine.Range, self.shine.Angle, self.shine.Enabled = colors.color:Lerp(PALE, 0.3), 2.2, 50, 110, false
	self.shine.Parent = self.back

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
	self.gloves = Outline(body.hands)
	self.gloves.OutlineColor, self.gloves.OutlineTransparency, self.gloves.FillColor = GOLD, 0, KINDLED
	Outline(body.things).OutlineColor = GOLD
	for _, holder in { body.ghost, body.extra } do
		local edge = Outline(holder)
		edge.OutlineColor, edge.FillColor, edge.FillTransparency = GOLD, colors.color, STAINED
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
	if name == "hurt" then self:_flinch() end
	self:_go(motion.keys, motion.slow)
	return motion.hit, motion.keys[#motion.keys][1]
end

-- The shoulder that is hit gives way, and her gown swings back.
function Nocturne:_flinch()
	self.struck = os.clock()
	self.flareSpeed -= SWINGS
end

-- How far she gives way right now, from 0 to 1.
function Nocturne:_gives(now)
	if not self.struck then return 0 end
	local time = now - self.struck
	for i = 2, #FLINCH do
		local from, to = FLINCH[i - 1], FLINCH[i]
		if time < to[1] then
			local share = (time - from[1]) / (to[1] - from[1])
			return from[2] + (to[2] - from[2]) * share * share * (3 - 2 * share)
		end
	end
	self.struck = nil
	return 0
end

-- Takes her lantern and her scales out of the picture, or brings them back without a place: she is the sky behind everyone, but
-- they would be right before the lens (see BattleScene:alone).
function Nocturne:vanish(place)
	self.stored = place
	self.thread.Parent = not place and self.lantern or nil
	if not place then return end
	self.motes:Clear()
	local gone = CFrame.new(place) -- at once: this may be the last thing that happens before the picture is drawn
	self.lantern.CFrame = gone
	for _, scales in self.body.scales do
		for _, part in scales.parts do part.CFrame = gone end
	end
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

-- Her sleeves and her hair hang still, her halo is behind her, and nothing of her is left where she was: she was put somewhere
-- else.
function Nocturne:_calm()
	self.haloAt, self.high, self.flare, self.flareSpeed = nil, nil, 0, 0
	for _, arm in self.body.arms do arm.swing = nil end
	table.clear(self.swings)
	self.mist:Clear()
	self.crystals:Clear()
	self:update(os.clock())
end

-- The place between her palms, for something that they close around.
function Nocturne:palms()
	return (self.wrists[-1] + self.wrists[1]) / 2 + self.anchor:VectorToWorldSpace(v3(0, 0.6, -1.9) * self.size)
end

-- The middle of one of her own hands. side: 1 is her right one, -1 her left one.
function Nocturne:hand(side)
	for _, arm in self.body.arms do
		if arm.falls and arm.side == side then return arm.parts.palm.Position end
	end
end

-- Her dark hands shine from within, while one has to see what they do. share: from 0 to 1
function Nocturne:kindle(share, seconds) Effects.tween(self.gloves, seconds, { FillTransparency = 1 - 0.5 * share }) end

-- She is at once where the wrist of her left hand is at a place, and holds something there, turned to her right by some degrees.
-- settle() brings her back.
function Nocturne:hold(place, turned)
	self.anchor = self.home * CFrame.Angles(0, -rad(turned), 0)
	self:play("hold")
	self:skip(1)
	self.anchor += place - self.wrists[-1]
	self:_calm()
end

-- She is at once over a place on the ground, or back over her usual one without it.
function Nocturne:settle(place) self:visit(place and self.home.Rotation + place) end

-- The same with a direction, for her turn: then she stands beside her foes, and the light of her window falls on them. Without an
-- anchor she is back in her place. Her lantern stays there, so the thread to it would run through the picture.
function Nocturne:visit(anchor)
	if not self.model:IsDescendantOf(workspace) then return end -- the battle is over
	self.anchor = anchor or self.home
	self.thread.Enabled, self.shine.Enabled = not anchor, anchor ~= nil
	self:_calm()
end

-- How high the middle of her halo is, and how far its crystals reach from there: what a picture of her must have.
function Nocturne:crown() return (HOVER + HALO.Y) * self.tall, 0.62 * HALO_SIZE * self.tall end

-- Climbs out of the ground behind the team, over some seconds. hands: the two places on the ground that she props herself on, one
-- after the other. Her halo opens once she stands, its lights go on one after another, and it blazes for a while. The arms of
-- glass come when her own ones open. Returns when each hand comes down.
function Nocturne:emerge(seconds, hands)
	local rise, size = MOTIONS.rise, self.grown
	local keys = {} -- as many seconds as she has until she stands, and then as fast as ever
	for i, key in rise.keys do
		keys[i] = table.clone(key)
		keys[i][1] = key[1] < rise.hit and key[1] * seconds / rise.hit or key[1] - rise.hit + seconds
	end
	self.risingSince, self.riseTime, self.grips = os.clock(), seconds, {}
	for i, place in hands or { self.anchor * (v3(3.4, 0, -8.6) * size), self.anchor * (v3(-3.6, 0, -7.6) * size) } do
		local side = self.anchor:PointToObjectSpace(place).X < 0 and -1 or 1
		local from = self.anchor * (v3(side * 2.6, -8, -2) * size)
		local function over(share, high)
			local spot = from:Lerp(place, share)
			return spot.X, place.Y + high * size, spot.Z
		end
		self.grips[side] = {
			comes = i == 1 and 0 or SECOND, along = ((place - self.anchor.Position) * FLAT).Unit, from = { from.X, from.Y, from.Z },
			keys = { { GRASPS * 0.62, over(0.42, 4.8) }, { GRASPS, over(0.62, 5.8) }, { FALLS, over(1, 0.5) } },
		}
		if i == 1 and side < 0 then -- she turns to the hand that she props herself on
			for _, key in keys do key[9] *= -1 end
		end
	end
	self:_go(keys, rise.slow)
	self.blazing = true
	self.halo:light(0, 0)
	self:_showGhost(false)
	task.delay(seconds * 0.95, self._showGhost, self, true, 0.4)
	task.delay(seconds + 2, function()
		self.blazing = false
		self.halo:light(self.grief, 1)
	end)
	self:_calm()
	return FALLS * seconds, (SECOND + FALLS) * seconds
end

-- Her arms of glass are there or not. With seconds they appear slowly.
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
	Effects.tween(edge, seconds, { OutlineTransparency = 0, FillTransparency = STAINED })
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
	self:_go({ { math.max(seconds or 0.6, 0.3), table.unpack(STILL) } })
end

-- She goes, and is gone for good after LEAVING seconds: from her hem up to her window she falls apart into petals, piece by piece. All
-- of them drift to one place, where somebody else will be. Returns when the last of them have left her.
local LEAVING, CLIMBS, SHRINKS, DRIFTS = 1.2, 0.5, 0.13, 0.75 -- how long all of it takes, until it has got to the top, for one piece, and for one petal on its way
local SWARM, BLOWN = 7, 9 -- petals out of one piece, and how far they are blown about on their way
function Nocturne:leave(to)
	if self.leaves then return 0 end
	self.leaves = true
	self:play("farewell")
	Audio.play("chain.mercy")
	local low, tall, count = self.anchor.Position.Y, 31 * self.size, UIKit.onPhone() and SWARM // 2 or SWARM
	local pink = self.def.colors.color:Lerp(PALE, 0.35)
	local function when(place) return CLIMBS * clamp((place.Y - low) / tall, 0, 1) end
	local function scatter(part, glass) -- its petals fill the room that it had
		local cloud = Effects.makePart(part.CFrame, part.Size, 2)
		local petals = Effects.emitter("petal", glass and GOLD or pink, 2.2)
		petals.Shape, petals.Lifetime, petals.Drag = Enum.ParticleEmitterShape.Box, NumberRange.new(DRIFTS * 0.8, DRIFTS * 1.2), 0
		petals.Speed, petals.Acceleration = NumberRange.new(0, BLOWN), (to - part.Position) * 2 / DRIFTS ^ 2
		petals.Parent = cloud
		petals:Emit(glass and 1 or count)
	end
	for _, thing in self.model:GetDescendants() do
		if thing:IsA("BasePart") then
			if thing.Transparency == 1 then continue end
			local size = thing.Size
			task.delay(when(thing.Position), function()
				scatter(thing, thing:IsDescendantOf(self.halo.model))
				Effects.tween(thing, SHRINKS, { Size = size * 0.02 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				task.delay(SHRINKS, function() thing.LocalTransparencyModifier = 1 end)
			end)
		elseif thing:IsA("ImageLabel") then -- the light in the middle of her halo
			Effects.tween(thing, CLIMBS, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		elseif thing:IsA("Beam") then
			task.delay(when(thing.Attachment0.WorldPosition), function() thing.Enabled = false end)
		elseif thing:IsA("Light") or thing:IsA("ParticleEmitter") then
			thing.Enabled = false
		end
	end
	task.spawn(Effects.animate, LEAVING, function()
		if self.model.Parent then self:update(os.clock()) end
	end)
	task.delay(LEAVING, self.model.Destroy, self.model)
	return CLIMBS + SHRINKS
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
	self.mist.Rate = salvation and 12 or 5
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

-- Where a hand is that pulls her out of the ground (see emerge), how much it holds on to it, and how flat it lies there.
function Nocturne:_grip(side)
	local grip = self.grips and self.grips[side]
	if not grip then return nil, 0 end
	local since = self.risen - grip.comes
	local at = Keys.at(grip.from, STILL, grip.keys, math.max(since, 0))
	return grip, 1 - soft((self.risen - LEAVES) / 0.17), v3(at[1], at[2], at[3]), soft((since - FALLS) / 0.05 + 1)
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
	elseif arm.carries then -- calm, or what stands on the hand would fall. Before her sleeves, and low when she looks over it
		local function raise(value) return arm.raise + (value < 0 and value * -0.25 or value * -0.5) end
		first = direction(side, raise(fan) + wave * 1.2, 22)
		second = direction(side, (raise(fan) + raise(lateFan)) * 0.5 + wave * 1.8, 25)
		tip = 0
	else
		local wide = math.max(-fan, 0) * 0.3 * (arm.raise > 0 and 1 or -0.4)
		first = direction(side, arm.raise + wide + wave * 3, fan - 10)
		second = direction(side, arm.raise * 0.85 + wide - 5 + wave * 5, (fan + lateFan) * 0.5 * 1.2 - 2)
		tip = 58
	end
	local shoulder = arm.shoulder * size
	local elbow = shoulder + first * arm.upper * size
	local wrist = elbow + second * arm.lower * size
	local palm = v3(0, cos(rad(tip)), -sin(rad(tip)))
	if arm.falls then palm = palm:Lerp(v3(side * -0.9, 0.45, 0), clamp((lateFront - 66) / 14, 0, 1)) end -- they look at each other when they meet

	-- While she climbs, the ground says where her hands are
	if arm.falls then
		local grip, held, place, flat = self:_grip(side)
		if held > 0 then
			local bends = chest:VectorToObjectSpace(up + v3(side * 0.45, 0, 0)):Lerp(elbow - shoulder:Lerp(wrist, 0.5), 1 - held)
			elbow, wrist = Limbs.bend(shoulder, wrist:Lerp(chest:PointToObjectSpace(place), held), arm.upper * size, arm.lower * size, bends)
			first, second = (elbow - shoulder).Unit, (wrist - elbow).Unit
			third = third:Lerp(second:Lerp(chest:VectorToObjectSpace(grip.along), flat), held).Unit
			palm = palm:Lerp(FRONT:Lerp(chest:VectorToObjectSpace(-up), flat), held)
		end
	end

	local function put(part, place) self:_move(part, chest * place * CFrame.new(arm.middles[part] * size)) end
	-- x along the hand or the arm, y to where the palm looks
	local function reach(from, along)
		local face = (palm - along * palm:Dot(along)).Unit
		return CFrame.fromMatrix(from, along, face, along:Cross(face))
	end
	if not arm.falls then
		local place = reach(shoulder, (wrist - shoulder).Unit)
		if arm.holder.Parent then put(parts.whole, place) end
		arm.palm = chest * place * v3((arm.upper + arm.lower) * 1.09 * size, 0.5 * size, 0)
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

-- Which way something long and heavy hangs from a point that moves: it comes after it and swings past it. long: in studs, most:
-- how far to the side, as a share of that. Returns the turn from straight down to there.
function Nocturne:_swing(key, from, long, most, passed)
	local spring = self.swings[key] or {}
	self.swings[key] = spring
	local aside = (follow(spring, (from - up * long) / HEAVY, passed, 4.4, 0.3, 0) * HEAVY - from) * FLAT / long
	if aside.Magnitude > most then aside = aside.Unit * most end
	return Limbs.arc(-up, (aside - up).Unit)
end

-- Puts a strip of cloth where it belongs and lets its end blow about. hanging: the turn that its weight gives it.
function Nocturne:_moveStrip(strip, frame, hanging, now)
	local size, beam = self.size, strip.beam
	local root, tip, start, finish = strip.root * size, strip.tip * size, strip.start, strip.finish
	local blown = v3(sin(now * 1.3 + strip.phase), 0.6 * sin(now * 1.7 + strip.phase * 1.4), cos(now * 1.1 + strip.phase)) * strip.sway * size
	local spot = CFrame.new(frame * root)
	local hung = spot * CFrame.identity:Lerp(hanging, 0.8) * spot:Inverse() * frame
	beam.Attachment0.WorldCFrame, beam.Attachment1.WorldCFrame = frame * aim(root, start, FRONT) * ALONG, hung * aim(tip + blown, (finish + blown * 0.12 / size).Unit, FRONT) * ALONG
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

-- Each pair of scales stands on the palm of an arm of glass. Its pans swing when that moves.
function Nocturne:_moveScales(scales, now, passed)
	local size, side, parts, middles = self.size, scales.side, scales.parts, scales.middles
	local tilt = 7 * sin(now * 0.7 + side) + (self.pose[3] - self.pose[2]) * 0.3
	local foot = CFrame.new(scales.arm.palm - up * (self.stored and 200 or 0)) * self.anchor.Rotation * CFrame.Angles(0, rad(side * -14), 0)
	self:_move(parts.stand, foot * CFrame.new(middles.stand * size))
	local beam = foot * CFrame.new(0, 6.32 * size, 0) * CFrame.Angles(0, 0, rad(tilt))
	self:_move(parts.beam, beam * CFrame.new(middles.beam * size))
	local swing = self:_swing(scales, beam.Position, 3 * size, 0.5, passed)
	for i, x in { -2.65, 2.65 } do
		local pan = parts["pan" .. i]
		self:_move(pan, CFrame.new(beam * v3(x * size, -0.16 * size, 0)) * swing * foot.Rotation * CFrame.Angles(rad(sin(now * 1.1 + i) * 3), 0, rad(sin(now * 1.3 + i * 2) * 3 - tilt * 0.2)) * CFrame.new(0, -pan.Size.Y * 0.48, 0))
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
		self.risen = t
		open = TweenService:GetValue(clamp((t - 0.78) / 0.24, 0.02, 1), Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		local lights = math.round(clamp((t - 0.8) / 0.2, 0, 1) * 10)
		if lights ~= self.halo.lit then self.halo:light(lights / 10, 0.1) end
		lift -= Keys.at(DEEP, STILL, CLIMB, math.max(t, 0))[1] * self.size
		if t >= 1.1 then self.risingSince, self.grips = nil, nil end
	end
	table.clear(self.moved)
	table.clear(self.places)
	local size, breath, bow, turn = self.size, sin(now * 0.9), self.pose[7], self.pose[8]
	local waist = self.anchor * CFrame.new(0, HOVER * size + lift + breath * 0.35, 0)
	-- Cloth and hair lag behind when she rises or falls: they spread out like a bell and swing back
	passed = math.min(passed, 0.05)
	local high = waist.Position.Y
	local rising = passed > 0 and clamp((high - (self.high or high)) / passed, -26, 26) or 0
	self.high = high
	self.flareSpeed += ((-rising * 1.1 - self.flare) * 26 - self.flareSpeed * 3.6) * passed
	self.flare += self.flareSpeed * passed

	local gives = self:_gives(now)
	local chest = waist * CFrame.Angles(0, rad(-turn), 0) * CFrame.Angles(rad(-lean + 5 * gives), rad(-GIVES * gives), rad(-5 * gives))
	local head = chest * CFrame.new(NECK * size) * CFrame.Angles(rad(-7 + breath * 1.5 - lean * 0.5 - bow - 12 * gives), rad(sin(now * 0.45) * 4 - turn * 0.4 + (GIVES - FACES) * gives), 0)
	local hips = waist * CFrame.Angles(0, rad(-turn * 0.3), 0) * CFrame.Angles(rad(-lean * 0.35), 0, 0)
	local bones = { chest = chest, head = head, hips = hips }
	self.head = head * ((NocturneBody.HEAD - NECK) * size)
	-- What her hair and her gown would have to turn by to hang down as if she stood upright, and where they swing on top of that
	local hanging = {
		head = self:_swing("head", head.Position, 7 * size, 0.5, passed) * waist.Rotation * CFrame.Angles(rad(-7), 0, 0) * head.Rotation:Inverse(),
		hips = self:_swing("hips", hips.Position, 10 * size, 0.24, passed) * waist.Rotation * hips.Rotation:Inverse(),
	}

	for _, info in self.body.pieces do
		local place = bones[info.bone] * info.scaled
		if info.sway > 0 then
			local sway, phase = info.sway, info.phase
			place = CFrame.new(place.Position) * CFrame.identity:Lerp(hanging[info.bone], info.hangs) * place.Rotation
				* CFrame.Angles(rad(sway * sin(now * 1.3 + phase) + clamp(self.flare * info.loose, -7, 20)), 0, rad(sway * 0.7 * sin(now * 1.1 + phase * 1.3)))
		end
		self:_move(info.part, place * info.offset)
	end
	for _, arm in self.body.arms do
		if arm.holder.Parent or arm.carries then
			local wrist = self:_moveArm(arm, chest, now, passed)
			if arm.falls then self.wrists[arm.side] = chest * wrist end
		end
	end
	self.held.WorldPosition = self.wrists[1]
	for _, scales in self.body.scales do self:_moveScales(scales, now, passed) end
	self:_move(self.hem, waist * CFrame.new(0, -11 * size, 0))
	self:_move(self.back, waist * CFrame.new(0, 2 * size, 6 * size))
	self:_move(self.lantern, (self.stored and CFrame.new(self.stored) or self.spot) * CFrame.new(0, 1 + LANTERN / 2 + sin(now * 1.6) * 0.2, 0) * CFrame.Angles(rad(sin(now * 1.1) * 3), rad(now * 14 % 360), rad(cos(now * 1.3) * 3)))
	workspace:BulkMoveTo(self.moved, self.places, Enum.BulkMoveMode.FireCFrameChanged)

	for _, strip in self.body.strips do self:_moveStrip(strip, bones[strip.bone], hanging[strip.bone], now) end
	self:_moveRibbons(waist, now)
	-- Her halo floats after her
	local behind = chest * CFrame.new(HALO * size)
	if self.haloAt and (self.haloAt.Position - behind.Position).Magnitude < 9 then behind = self.haloAt:Lerp(behind, 1 - math.exp(-passed * 7)) end
	self.haloAt = behind
	self.halo:resize(HALO_SIZE * size * open)
	self.halo:place(behind, now)
end

return Nocturne
