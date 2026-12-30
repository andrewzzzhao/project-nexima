-- The 3D side of a battle: arena, units, camera and reactions. Exists only on this player's screen.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Data = ReplicatedStorage.Shared.Data
local Acts = require(Data.Acts)
local Colors = require(Data.Colors)
local Enemies = require(Data.Enemies)
local Images = require(Data.Images)
local Arena = require(script.Parent.Arena)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local CharacterModels = require(script.Parent.CharacterModels)
local Cheers = require(script.Parent.Cheers)
local Effects = require(script.Parent.Effects)
local EnemyActors = require(script.Parent.EnemyActors)
local GuardianScenes = require(script.Parent.GuardianScenes)
local Nocturne = require(script.Parent.Nocturne)
local Room = require(script.Parent.Room)
local StageLight = require(script.Parent.StageLight)
local Traces = require(script.Parent.Traces)
local Victory = require(script.Parent.Victory)
local World = require(script.Parent.World)

local BattleScene = {}
BattleScene.__index = BattleScene

local CENTER = Vector3.new(0, 1500, 4000) -- far from the island
local ALLY_Z, ENEMY_Z = 17, -17
local FRONT_Z = 4 -- where the hero whose turn it is stands
local SPACING = { ally = 6, enemy = 8 }
local BESIDE, BEHIND, BEFORE = 3, 2.2, 1.6 -- how much more room a guardian has than its size says, how far behind the line it stands, and how far before its middle one stands to strike it
local REACHED = 5.8 -- how high up on somebody large a blow lands at most
-- The picture of the team while somebody is about to do something for them: how many degrees from the front one sees them, how many
-- degrees the camera looks up (the first of these for which it doesn't get too low), how wide the picture is, and how many studs apart
-- they stand. With a giant behind them one looks up to its face.
local TEAM_VIEW = { around = 28, tilts = { -5 }, fov = 36, apart = 4 }
local GIANT_VIEW = { around = 20, tilts = { 8, 5, 2, -1 }, fov = 70, apart = 5 }
local STEP = 1.8 -- how far whoever is ready stands in front of the others there
local FLANK = { -5.7, 8.6, 13.5 } -- studs to the side of whoever does something for themselves, seen from behind: where the others stand
local LEAST_HIGH, LEAN = 2.4, 0.04 -- how high the camera is at least, and the share of the way that it goes to the side, to the one who is chosen
local BODY = 1.7 -- studs to both sides of the middle of the hero whose turn it is that belong into the picture
-- What lies over those who aren't chosen, how much of it, and how much of it over the one who is ready. It is nearly black and thin, so
-- that skin stays skin: any more colour in it, and they look like statues.
local NIGHT, SHADE, HALF_SHADE = Color3.fromRGB(22, 6, 26), 0.17, 0.05
local GIANT_Z = ALLY_Z + 12 -- where giants hover, behind the middle of the team
-- In their turn they stand beside their foes: how many studs from the outermost one, how far behind the line, and how many degrees they
-- are turned from the camera to them. The camera looks so many degrees to the left, and as far up as it can without being lower than
-- lowest: the lower it is, the nearer it gets to the foes. It stands before the team, with the first of these lenses that allows that
local GUEST = { aside = 18.5, behind = 5, turned = 26, left = 16, up = { 6, 5, 4, 3, 2, 0 }, lowest = 2, lenses = { 44, 48, 52, 56, 60, 64, 68, 72 }, before = ALLY_Z - 4 }
local TURN_SIZE, READY_SIZE = 6.5, 10 -- of the magic circle under the hero whose turn it is, and once they are ready for a move
local COMES = 0.8 -- seconds in which the camera comes to rest behind them

local EYES = { ally = 5, enemy = 6.5, giant = 20 } -- how high the face is that the enemies look at
local UNREADY = 0.35 -- how much an enemy is on its guard as long as the hero who aims at it isn't ready for a move yet
local SCARED = 1.8 -- how many seconds enemies look at somebody who falls
local BLOWS = { { "hurt", 1.1 }, { "stagger", 2 }, { "reel", 3 } } -- what someone does who is hit, by how hard that is, and how many studs it throws enemies back
local ASKEW = math.rad(36) -- how far that is to the side at most
local OPEN = math.rad(28) -- how far an enemy turns to the lens who is filmed from the side
local SHOWN, STANDS = math.rad(25), Vector2.new(0.38, 0.8) -- the same for a hero, and where their feet are in the picture then: above the cards of the team
local DAZED = 0.22 -- seconds until they come back
local TRACES, WIDEST = { false, 1.25, 1.7 }, 12 -- how large is what the blow leaves on the floor, by how hard it is: as many times as they are wide, and studs at most
local TREMBLE = 0.1 -- studs, while everything stands still for a blow
local FACES = math.cos(math.rad(40)) -- somebody looks at whoever isn't further away from where their face points
local FORMS = { Nocturne = Nocturne } -- the bodies of the forms heroes can turn into. So far they are all giants
local GOWN, BUST = 7.5, Vector2.new(9, 8) -- half of how wide the gown of a giant is, and how large its head is with the shoulders
local FLAT = CFrame.Angles(math.pi / 2, 0, 0)
local FLOOR = Vector3.new(1, 0, 1) -- what is left of a way seen from above
local WHITE = Color3.new(1, 1, 1)
local up, v3 = Vector3.yAxis, Vector3.new

local BELOW = CENTER - up * 200 -- under the island, where nobody looks: whoever is out of the picture waits there

BattleScene.CENTER, BattleScene.BELOW = CENTER, CFrame.new(BELOW)

-- A place on the battlefield: x to the right, y up, z towards the team's side.
local function field(x, y, z) return CENTER + v3(x, y, z) end

-- The field of view that shows as much from left to right on a narrow screen as this one does on a wide one.
local function across(fov)
	local size = workspace.CurrentCamera.ViewportSize
	return math.deg(2 * math.atan(math.tan(math.rad(fov / 2)) * math.max(1, 16 / 9 * size.Y / size.X)))
end

local WIDER = 0.45 -- how much larger, and quite dark, is the spot of whoever has the turn: the pale floor would be as bright as they are
local BARE_FADE = 0.12 -- seconds until an outline is back
local SPOT, SPOTS = 0.25, { ally = 7.6, enemy = 1.2 } -- how much one sees through the dark spots below them (the picture fades towards its edge: 45 % dark across 1.2 shoulders), and how wide they are: studs, and as many times as an enemy is wide
local CATCH, CATCHES = 0.7, 0.85 -- how near light has to be, as a share of its reach, to colour the line around somebody, and how strongly it does
local HELD = { 0.2, 0.45 } -- for how many seconds: at least and at most
-- Whoever wears dark clothes would be lost before a dark stage: the line around them gets light with it. How much of it at most is their
-- bright colour, and how dark it is when that much is there (see StageLight)
local DARK_CLOTHES = { Juno = true, Sable = true, Orion = true, Bram = true, DriftShade = true }
local EDGE, EDGED = 0.75, 0.7
-- Where the team stands in its picture at the start of a battle, close together: whoever struck first in front, and the others behind
-- them on both sides. How many studs to the right in the picture, and how far behind. BOLD: who smiles at what is coming.
local LEADER, SEEN = v3(6.4, 0, 14.6), CFrame.Angles(0, math.rad(141), 0) -- and from where one sees them
local WEDGE = { { 0, 0 }, { 2.8, 2 }, { -2.8, 2.3 }, { 5.3, 4 } }
local BOLD = { Kai = true, Juno = true, Sable = true, Tolly = true }

-- { ClockTime, GeographicLatitude }. "behind" lights the enemies and the heroes' backs, "front" lights the heroes' faces, and
-- "side" shines from the right, for cameras that stand there. "evening" lights their faces, too, but from the left and lower down.
local SUNS = { behind = { 9.75, 55 }, front = { 14.5, -10 }, side = { 9.07, 3 }, evening = { 8.93, -16.7 } }

-- How bright the lamp beside the camera is for each of them: strong where the sun leaves faces in the shade. And in the dark.
local KEY, KEY_DARK = { behind = 1.3, front = 0.4, side = 0.9 }, 0.8
local KEYS = { Celeste = 0.8, Mira = 0.88, Astra = 1.6 } -- and how much of it there is for some: pale hair burns out, and skin in the shade gets grey without it
-- Faces keep most of their own colour in every light: in the red of a guardian and in the evening the lamp is nearly white, and a little
-- cool against the low sun
local NEUTRAL, SHARE, GUARDED, COOL = Color3.fromRGB(232, 240, 236), 0.65, 1.35, Color3.fromRGB(214, 228, 255)
local KEY_WON = 0.3 -- in the picture of a victory, which has a lamp of its own for all four

function BattleScene.new(teamIds, enemyIds)
	local self = setmetatable({ units = {}, edges = true, markers = {}, rings = {}, moves = 0 }, BattleScene) -- moves: how many there were
	self.folder = Instance.new("Folder")
	self.folder.Name = "BattleScene"
	local parts
	self.arena, parts = Arena.build(CENTER)
	self.arena.Parent = self.folder
	self.light = StageLight.new(self.folder, CENTER, parts, self.arena)

	local function add(side, x, index, actor, def)
		local home = CFrame.new(field(x, 0, side == "ally" and ALLY_Z or def.look and ENEMY_Z - BEHIND or ENEMY_Z))
		if side == "enemy" then home *= CFrame.Angles(0, math.pi, 0) end
		local size = side == "enemy" and actor.part.Size
		local unit = {
			id = side .. index, side = side, actor = actor, def = def, own = actor, -- actor changes in another form
			home = home, spot = home, ground = home * v3(0, 0, def.look and -BEFORE or 0), -- what others aim at and stand before
			height = side == "ally" and 6 or size.Y, wide = side == "ally" and 3.6 or size.X, bulk = def.look and def.look.scale or 1,
			shade = self:_shade(side == "ally" and SPOTS.ally or size.X * SPOTS.enemy),
		}
		actor:place(home)
		actor.model.Parent = self.folder
		self.units[unit.id] = unit
	end
	for i, id in teamIds do
		local hero = CharacterModels.create(id)
		hero:soften()
		add("ally", (i - (#teamIds + 1) / 2) * SPACING.ally, i, hero, hero.def)
	end
	local wide, places = 0, {} -- side by side, each with the room that it needs
	for i, id in enemyIds do
		local look = Enemies[id].look
		local room = look and SPACING.enemy * look.scale + BESIDE or SPACING.enemy
		places[i], wide = wide + room / 2, wide + room
	end
	for i, id in enemyIds do add("enemy", places[i] - wide / 2, i, EnemyActors.create(id), Enemies[id]) end
	self.folder.Parent = workspace
	for _, unit in self.units do
		unit.actor:start()
		if unit.side == "ally" then unit.actor:double(BattleScene.BELOW, self.folder) end
		if unit.def.look then self.reign = GuardianScenes.new(self, unit) end
	end

	self.turnRing = self:_marker(TURN_SIZE, Images.sigil, Color3.new(1, 1, 1))

	self.oldSun = { Lighting.ClockTime, Lighting.GeographicLatitude }
	World.setBattle(true)
	CameraRig.take()
	-- Nobody sees this yet, and the camera looks down on all of it: Roblox draws pictures on parts that it has
	-- never shown a moment late, like the light on the floor
	self:look("behind", field(0, 60, 0.1), CENTER, 110)
	self.connection = RunService.PreRender:Connect(function() self:_update() end)
	Effects.covered = function(...) self:cover(...) end
	Effects.lit = function(...) self:_catch(...) end
	Effects.floor = CENTER.Y
	return self
end

-- A soft shadow right below a unit, so that it stands firmly on the ground. When the unit leaps it gets smaller and fainter.
function BattleScene:_shade(size)
	local part, labels = Effects.picture(CFrame.new(CENTER) * FLAT, size, Images.glow, Color3.fromRGB(22, 14, 52), 1)
	part.Parent = self.folder
	return { part = part, label = labels[1], size = size, deep = 0 }
end

function BattleScene:_moveShade(unit)
	local shade, spot = unit.shade, unit.actor.below and unit.actor:below() or unit.spot.Position
	local height = math.max(0, spot.Y - CENTER.Y)
	local acts = self.turnRing and self.turnRing.unit == unit
	shade.deep += ((acts and 1 or 0) - shade.deep) * 0.12
	local size = shade.size * (1 + WIDER * shade.deep) * (1 - math.min(0.6, height * 0.06))
	shade.part.Size = v3(size, size, 0.05)
	shade.part.CFrame = CFrame.new(spot.X, CENTER.Y + 0.07, spot.Z) * FLAT
	shade.label.ImageTransparency = (unit.hidden or unit.stored or unit.actor.waits) and 1 or math.min(1, SPOT * (1 - shade.deep) + height * 0.09)
end

-- A picture on the ground that follows a unit. Without one it waits below the island.
function BattleScene:_marker(size, image, color)
	local part, labels = Effects.picture(CFrame.new(CENTER - up * 50) * FLAT, size, image, color, 1.6)
	part.Parent = self.folder
	local marker = { part = part, labels = labels }
	table.insert(self.markers, marker)
	return marker
end

-- A new size, reached with a little swing.
local function resize(marker, size, seconds)
	Effects.tween(marker.part, seconds, { Size = v3(size, size, 0.05) }, Enum.EasingStyle.Back)
end

-- Whether a hero looks at somebody: enemies who are on the ground lift their heads then.
local function faces(unit, other)
	local head = not unit.form and unit.actor.model:FindFirstChild("Head")
	if not head then return unit.form ~= nil end
	local way = other.spot.Position + up * 4 - head.Position
	return way.Magnitude < 60 and head.CFrame.LookVector:Dot(way.Unit) > FACES
end

function BattleScene:_update()
	if self.frozen then
		self.shaken = not self.shaken
		for _, unit in self.trembling do unit.actor:shake(v3(0, 0, self.shaken and TREMBLE or -TREMBLE)) end
		return
	end
	local gloom = self.gloom -- the light of a guardian
	CameraRig.key = (self.party and KEY_WON or World.isDark() and KEY_DARK or KEY[self.sun]) * (gloom and gloom.look.key or 1)
	local seen = self.party == nil and self.watched
	if seen then CameraRig.key *= KEYS[seen.def.id] or 1 end
	CameraRig.warmth = self.party and COOL or CameraRig.WARM
	if gloom and not gloom.look.free then
		CameraRig.key, CameraRig.warmth = CameraRig.key * GUARDED, gloom.look.warmth:Lerp(NEUTRAL, SHARE)
	end
	if self.cuts ~= CameraRig.cuts then
		self.cuts = CameraRig.cuts
		if not self.film then Effects.douse() end -- fires of the picture before would burn on beside whoever it shows now
	end
	local now = os.clock()
	local watched = self.watched
	local sight = watched and not watched.fallen and (watched.form and watched.actor.anchor or watched.spot).Position + up * (watched.form and EYES.giant * watched.actor.grown or EYES[watched.side])
	for _, unit in self.units do
		if unit.side == "enemy" then
			local scare = unit.scare
			if scare and now > scare.till then unit.scare, scare = nil, nil end
			unit.actor.sight = scare and scare.at or unit ~= watched and sight or nil
			unit.actor.called = watched and watched.side == "ally" and not watched.hidden and faces(watched, unit)
			unit.actor.wary = math.max(scare and scare.guard or 0, (unit.aimed or 0) * (self.poser and 1 or UNREADY))
		end
		unit.actor:update(now)
		self:_moveShade(unit)
		if unit.bare then
			unit.actor.outline.OutlineTransparency = math.clamp(1 - (now - unit.bare) / BARE_FADE, unit.actor.outline:GetAttribute("Clear") or 0, 1)
			if now > unit.bare + BARE_FADE then unit.bare = nil end
		end
		self:_line(unit, now)
	end
	for _, marker in self.markers do
		marker.part.CFrame = CFrame.new(marker.unit and marker.unit.spot.Position + up * 0.12 or CENTER - up * 50) * FLAT
		for _, label in marker.labels do label.Rotation = now * 25 % 360 end
	end
end

-- The colour of the line around somebody, unless a blow or a gift lights it: their dark one, light if they would be lost in the dark,
-- and that of something bright near them (rim).
function BattleScene:_line(unit, now)
	if unit.lined and unit.lined > now then
		unit.edge = nil -- what it is after that has to be written again
		return
	end
	local outline, rim = unit.actor.outline, unit.rim
	local light = self.light
	local share = DARK_CLOTHES[unit.def.body or unit.def.id] and not unit.form and EDGE * math.min(1, math.max(light:past(), light.eve * EDGED) / EDGED) or 0
	if not rim and share == (unit.edge or 0) then return end
	local dark = outline:GetAttribute("Dark") or outline.OutlineColor
	outline:SetAttribute("Dark", dark)
	local line = dark:Lerp(Colors(unit.def).color:Lerp(WHITE, 0.35), share)
	unit.edge = share
	if rim then
		local t = math.min(1, (now - rim.at) / rim.seconds)
		line = rim.color:Lerp(line, 1 - rim.strong * (1 - t * t))
		if t == 1 then unit.rim = nil end
	end
	outline.OutlineColor = line
end

---- Camera

-- Like CameraRig.look, with the light in place first. Changing the sun makes shadows jump, so that always goes with a cut.
function BattleScene:look(sun, from, at, fov, seconds, style, direction)
	if self.sun ~= sun then
		self.sun = sun
		Lighting.ClockTime, Lighting.GeographicLatitude = SUNS[sun][1], SUNS[sun][2]
		World.face(sun ~= "behind")
		self:setEdges(self.edges)
		seconds = nil
	end
	CameraRig.look(from, at, fov, seconds, style, direction)
end

-- The lamps that draw bright edges on everyone (see Arena). At night they are off.
function BattleScene:setEdges(on)
	self.edges = on
	local across = self.sun == "evening" and "front" or self.sun
	for _, pair in self.arena.EdgeLights:GetChildren() do
		for _, lamp in pair:GetChildren() do lamp.SpotLight.Enabled = on and pair.Name == across end
	end
end

-- A cut to one view that then drifts to another, for scenes. from and to are { from, at, fov }.
function BattleScene:pan(sun, from, to, seconds, style, direction)
	self:look(sun, from[1], from[2], from[3])
	self:look(sun, to[1], to[2], to[3], seconds, style or Enum.EasingStyle.Sine, direction)
end

-- Adds the places at the feet and above the head of somebody who stands there, for Room.fit. beside: from their middle to one side.
local function add(places, ground, beside, tall)
	for _, foot in { ground - beside, ground + beside } do
		table.insert(places, foot)
		table.insert(places, foot + up * tall)
	end
end

-- The part of the picture that nothing of the screen covers. The screen sets this, see BattleUI:_room.
function BattleScene.free() return { left = 0.14, near = 0.1, right = 0.73, far = 0.83, aimed = 0.9, top = 0.1, low = 0.75 } end

-- A look over the shoulder of the hero at the front to all places of enemies, as near as there is room for on the screen: their feet
-- are above the cards, and the enemies are beside them. lefts and down: where it looks, in degrees. The first of lefts at which the
-- hero is as tall as can be is taken, because the further to the left, the wider the gap between them and the enemies. last: which
-- end of the free part of the picture is the one for the enemies. aside: how many studs to the hero's left have to be in it, too.
function BattleScene:_shoulder(unit, lefts, down, last, aside)
	local fov, free = across(self.reign and 57 or 50), self.free() -- wider for the crown of a guardian: further back, the rest of the team would be before the lens
	local part = { left = free.near, right = free[last], top = free.top, low = free.low }
	local from, look, tall
	for _, left in lefts do
		look = CFrame.fromEulerAnglesYXZ(math.rad(-down), math.rad(left), 0).LookVector
		local right, places = look:Cross(up).Unit, {}
		add(places, unit.front.Position, right * BODY, unit.height + 0.3)
		table.insert(places, unit.front.Position - right * (aside or BODY))
		for _, enemy in self.units do
			if enemy.side ~= unit.side then add(places, enemy.home.Position, right * enemy.wide * 0.4, enemy.actor.peak and 0.93 * enemy.actor.peak() or enemy.height) end
		end
		from, tall = Room.fit(places, look, fov, part, 0.3)
		if tall then break end
	end
	return { from, from + look * (field(0, 0, ENEMY_Z) - from):Dot(look), fov }
end

-- Where a hero stands while it is their turn.
local function ahead(unit) return CFrame.new(field((unit.ground.X - CENTER.X) * 0.1 - 3.6, 0, FRONT_Z)) end
-- The act with which they step up to there (see Data.Acts).
local function steps(unit) return not unit.form and unit.actor.acts.stepUp and "stepUp" or "turn" end

-- Heroes come to their place from behind it, close past the lens, or out of the air, and there the edge of the picture would cut them.
-- So the camera is turned to them at first and comes along: on the way they are never further to the left in the picture than when
-- they are there, and never above it.
local function meet(unit, start, rest)
	local function seen(from, at, place) -- how far to the left and how high up, in radians
		local to = CFrame.lookAt(from, at):PointToObjectSpace(place)
		return math.atan2(-to.X, -to.Z), math.atan2(to.Y, -to.Z)
	end
	local beside, top = seen(rest[1], rest[2], unit.front * v3(-1, 0, 0)), math.rad(start[3]) * 0.42
	local left, high = 0, 0
	for _, step in unit.actor.acts[steps(unit)].body or {} do
		if step[1] > COMES / 2 then break end
		local early = (1 - step[1] / COMES) ^ 3 -- how much of its own way the camera still has before it, see stepUp
		local from, at, place = rest[1]:Lerp(start[1], early), rest[2]:Lerp(start[2], early), unit.front * v3(step[2], step[3], -step[4])
		local _, head = seen(from, at, place + up * unit.height)
		left, high = math.max(left, (seen(from, at, place - v3(1, 0, 0)) - beside) / early), math.max(high, (head - top) / early)
	end
	local look = start[2] - start[1]
	start[2] = start[1] + CFrame.Angles(0, left, 0) * look + up * look.Magnitude * math.tan(high)
	return start
end

-- Where a giant stands in their turn: beside their foes, turned to them and to the camera.
function BattleScene:_guest(unit)
	local tall, left = unit.actor.tall, math.huge
	for _, enemy in self.units do
		if enemy.side ~= unit.side then left = math.min(left, enemy.home.X - enemy.wide / 2) end
	end
	return CFrame.new(left - GUEST.aside * (0.4 + 0.6 * tall), CENTER.Y, field(0, 0, ENEMY_Z - GUEST.behind).Z) * CFrame.Angles(0, math.rad(180 + GUEST.left + GUEST.turned), 0)
end

-- The whole giant on the left, with the window behind them, and beside them their foes, who are not half as tall.
function BattleScene:_guestViews(unit)
	local free, spot = self.free(), self:_guest(unit).Position
	local part = { left = free.near, right = free.far, top = 0.03, low = free.low } -- room at the top to float
	local right, places = CFrame.Angles(0, math.rad(GUEST.left), 0).RightVector, {}
	for _, enemy in self.units do
		if enemy.side ~= unit.side then add(places, enemy.home.Position, right * enemy.wide / 2, enemy.actor.peak and enemy.actor.peak() or enemy.height) end
	end
	local high, wide = unit.actor:crown()
	for _, way in { right, -right, up } do table.insert(places, spot + up * high + way * wide) end
	table.insert(places, spot + up * 3)
	local look, from, fov
	for _, raised in GUEST.up do
		look = CFrame.fromEulerAnglesYXZ(math.rad(raised), math.rad(GUEST.left), 0).LookVector
		for _, lens in GUEST.lenses do
			fov = across(lens)
			from = Room.fit(places, look, fov, part, 0.4)
			if from.Z < CENTER.Z + GUEST.before then break end
		end
		if from.Y > CENTER.Y + GUEST.lowest then break end
	end
	local at = from + look * (field(0, 0, ENEMY_Z) - from):Dot(look)
	return { from:Lerp(spot + up * high, 0.14) - up * 2.6, at:Lerp(spot + up * high, 0.24), fov }, { from, at, fov }, { from + look * 1.6, at + look * 1.6, fov - 1.5 }
end

-- What the camera shows while a hero has their turn: how the shot begins, where it comes to rest, and further around them, for when
-- they are ready for a move: what they hold then is between them and the enemies. Each is { from, at, fov }.
function BattleScene:_turnViews(unit)
	if unit.form then return self:_guestViews(unit) end
	local rest = self:_shoulder(unit, { 20, 18, 16, 14 }, 7, "far", unit.actor.acts.idle.aside)
	return meet(unit, { rest[1] + v3(1.6, 1.1, 1.6), rest[2], rest[3] + 4 }, rest), rest, self:_shoulder(unit, { 20 }, 9, "aimed")
end

-- The hero whose turn it is steps up to the front, and the camera looks over their shoulder across the field. Giants stay
-- where they are. The cut hides how the others get back into the line: they would walk right past the lens.
function BattleScene:stepUp(unitId)
	local unit = self.units[unitId]
	unit.front = not unit.form and ahead(unit) or nil
	local comes = unit.front and (self.film ~= nil or (unit.spot.Position - unit.front.Position).Magnitude > 0.5)
	local falls = comes and unit.spot.Position.Y > CENTER.Y + 0.4 and unit.actor.acts[steps(unit)].falls -- still in the air from their leap home
	if comes or unit.form then unit.actor:play(steps(unit), false, comes) end
	if falls then unit.actor:skip(falls) end
	CharacterModels.settle(function()
		self:_leave("places")
		for _, other in self:_strayed(unit) do self:put(other, other.home) end
		if comes then self:put(unit, unit.front) end
	end)
	for _, other in self.units do other.wound = nil end
	self.light:back()
	self:setActive(unitId)
	local start, rest = self:_turnViews(unit)
	self:pan("behind", start, rest, unit.form and 1.4 or COMES, Enum.EasingStyle.Cubic)
	if unit.form then -- one cut brings a giant to their foes, and the next one back
		local actor = unit.actor
		actor:visit(self:_guest(unit))
		CameraRig.atCut(function() actor:visit() end)
	end
	if unit.front and (unit.spot.Position - unit.front.Position).Magnitude > 0.5 then -- with this cut their own last move has sent them home
		self:put(unit, unit.front)
		unit.actor:play(steps(unit), false, true)
	end
	if not unit.form then unit.actor.acting:onTurn(true) end
end

---- Ready for a move

-- Some of them stand somewhere else in the next picture. It comes two frames later, because bodies that jump are drawn late, and not
-- at all if something else has been asked for by then.
function BattleScene:_regroup(change, show)
	self.coming = show
	task.spawn(function()
		CharacterModels.settle(change)
		if self.coming == show then show() end
	end)
end

-- On which side of the line somebody has their place: 1 is the right one, or -1.
local function half(unit) return unit.home.X > CENTER.X and 1 or -1 end

-- Somebody of the team stands in the picture of a friend who is ready. eye: they are turned to there. They just stand, until they are back
-- in line: what they do for themselves while they wait is made for a camera behind them, and their weapons would be before a face.
function BattleScene:_attend(unit, spot, eye)
	if unit.form then return self:put(unit, spot) end
	self:put(unit, CFrame.lookAt(spot.Position, v3(eye.X, spot.Y, eye.Z)))
	if unit.fallen then return end
	unit.attends = true
	unit.actor:play(Cheers.stand(unit.def.id), true, true)
end

-- The team stands close together, in the same order as in their line, and whoever is ready is some steps in front. A giant's lantern
-- has a place there, too.
function BattleScene:_huddle(unit)
	self.huddled = self:standing(unit.side)
	local view = self:_giant() and GIANT_VIEW or TEAM_VIEW
	local mine, room = table.find(self.huddled, unit), not unit.form and Acts.of(unit.def.id).idle.room or 0
	for i, other in self.huddled do
		local step = other == unit and STEP or 0 -- towards the camera, see _teamView
		local spot = CFrame.new(field((i - (#self.huddled + 1) / 2) * view.apart - (mine and i < mine and room or 0) - half(unit) * math.tan(math.rad(view.around)) * step, 0, ALLY_Z - step))
		if other == unit then
			self:put(other, spot)
		else
			local around = math.rad(view.around * 0.8)
			self:_attend(other, spot, spot.Position - v3(half(unit) * math.sin(around), 0, math.cos(around)))
		end
	end
end

-- Behind whoever does something for themselves alone, the others stand where nothing of them hides anybody: the first one beside what
-- they hold in their left hand, and the rest on the other side.
function BattleScene:_flank(unit)
	local others = self:standing(unit.side)
	table.remove(others, table.find(others, unit))
	self.huddled = others
	for i, other in others do self:_attend(other, CFrame.new(v3(unit.front.X + FLANK[i], CENTER.Y, other.home.Z)), unit.front * v3(-2.2, 0, -8.4)) end
end

-- Back into line, all but one.
function BattleScene:_disperse(except)
	for _, other in self.huddled or {} do
		if other.attends then
			other.attends = nil
			if not other.fallen and other ~= self.poser then other.actor:rest(0) end
		end
		if other ~= except and not other.fallen then self:put(other, other.home) end
	end
	self.huddled = nil
end

-- What one sees of somebody: the middle of it, and how wide and high it is. Of a giant that is the head with the shoulders.
function BattleScene:figure(unit)
	if unit.form then return unit.actor.anchor.Position + up * EYES.giant * unit.actor.grown, BUST * unit.actor.grown end
	return (unit.side == "ally" and unit.spot.Position or unit.ground) + up * unit.height / 2, Vector2.new(unit.wide, unit.height)
end

-- The whole team from the front and a bit from the side, as large as there is room for on the screen. The camera stands on the side
-- where more of the others are, because whoever is ready turns to them, and it moves a little towards the one who is chosen.
function BattleScene:_teamView()
	local unit, chosen = self.poser, self.among.chosen
	local view = self:_giant() and GIANT_VIEW or TEAM_VIEW
	local around, fov = math.rad(view.around), across(view.fov)
	local right = v3(-math.cos(around), 0, half(unit) * math.sin(around))
	local from, look
	for _, tilt in view.tilts do
		look = v3(half(unit) * math.sin(around), math.tan(math.rad(tilt)), math.cos(around)).Unit
		local places = {}
		for _, other in self.units do
			if other.side ~= unit.side or other.fallen then continue end
			add(places, other.spot.Position, right * other.wide / 2, other.height)
			if not other.form then continue end
			local middle, size = self:figure(other)
			add(places, middle - up * size.Y / 2, right * size.X / 2, size.Y)
		end
		from = Room.fit(places, look, fov, self.free(), 0.5)
		if from.Y - CENTER.Y > LEAST_HIGH then break end
	end
	if chosen then from += right * right:Dot(self:figure(chosen) - from) * LEAN end
	return from, from + look * (unit.spot.Position - from):Dot(look), fov
end

-- Whoever is ready takes the pose they have for it, and some have two: with the others on their right, or on their left. early: before
-- the picture changes. Those who must not be seen on their way into it (atOnce in Data.Acts) are in it then as soon as it does.
function BattleScene:_pose(early)
	local unit, among = self.poser, self.among
	local acts, pose, chosen = Acts.of(unit.def.id), among.pose, among.chosen
	local left = half(unit) > 0 -- most of the others are there
	if chosen and acts[pose].offers then -- a hand held out to them. They stand in the same order as in their line
		left = (chosen.form and self:figure(chosen).X - unit.spot.X or chosen.home.X - unit.home.X) < 0
	end
	if left and acts[pose .. "Left"] then pose ..= "Left" end
	if among.posed == pose or early and not acts[pose].atOnce then return end
	unit.actor:play(pose, true, early)
	among.posed = pose
end

-- Who a move is for has all of their light, or everybody if nobody is chosen, the one who is ready has most of it, and the others stand
-- in the shade. What lies over them is the colour of their outlines, because a change of their surfaces makes bodies late.
function BattleScene:_shine(chosen, seconds)
	for _, other in self.units do
		if other.side ~= self.poser.side or other.form or other.fallen then continue end
		Effects.veil(other.actor.outline, NIGHT, 1 - ((not chosen or other == chosen) and 0 or other == self.poser and HALF_SHADE or SHADE), seconds)
	end
end

-- With the next cut everybody has their light again.
function BattleScene:_shineAtCut()
	local side = self.poser.side
	CameraRig.atCut(function()
		for _, other in self.units do
			if other.side == side then Effects.veil(other.actor.outline, NIGHT, 1) end
		end
	end)
end

-- Shows who somebody would help. Whoever is ready looks at the one, and some hold out a hand to them (offers in Data.Acts).
function BattleScene:_choose(chosen, seconds)
	local unit, among = self.poser, self.among
	self:_shine(chosen, seconds)
	self:_pose()
	among.shown = true
	unit.actor.acting.watch = chosen and chosen ~= unit and unit.spot:PointToObjectSpace(self:figure(chosen) + up * (chosen.form and 0 or chosen.height * 0.35)) or nil
end

-- A bigger magic circle under whoever is ready, with light rising out of it.
function BattleScene:_light(unit)
	resize(self.turnRing, READY_SIZE, 0.4)
	self.lit = { off = not unit.form and Effects.rise((unit.moving and unit.front or unit.spot).Position, Colors(unit.def).color, READY_SIZE * 0.72) }
end

-- The hero whose turn it is gets ready for a move and stays like that, in the pose they have for it. reach is who the move is for:
-- "enemies", "allies" or "self". other: the id of the one it is for, if it is for one of the team.
function BattleScene:ready(unit, slot, reach, other)
	self:_dim()
	local before, pose, alone = self.huddled, slot .. "Ready", reach == "self" and not unit.form
	if self.among then unit.actor.acting.watch = nil end
	self.poser, self.among, self.coming = unit, nil, nil

	if reach == "allies" and not unit.form then
		local among = { pose = pose, chosen = self.units[other] }
		self.among = among
		if not before then self:_pose(true) end
		self:_regroup(function() self:_huddle(unit) end, function()
			local from, at, fov = self:_teamView()
			self:pan("front", { from - (at - from) * 0.1 + up * 0.5, at, fov }, { from, at, fov }, 0.8, Enum.EasingStyle.Quint)
			self:_choose(among.chosen)
			self:_shineAtCut()
			self:_light(unit)
		end)
		return
	end

	local function show()
		if alone then
			self:pan("front", { unit.front * v3(-1, 4.6, -9.6), unit.front * v3(0.2, 3.1, 0), 50 }, { unit.front * v3(-2.2, 4.1, -8.4), unit.front * v3(0.3, 2.9, 0), 46 }, 0.9, Enum.EasingStyle.Quint)
			self:_shine(unit)
			self:_shineAtCut()
		else
			local _, _, view = self:_turnViews(unit)
			self:look("behind", view[1], view[2], view[3], 0.6, Enum.EasingStyle.Quint)
		end
		self:_light(unit)
		local lit = self.lit
		while unit.moving and self.lit == lit do RunService.PreRender:Wait() end -- until they have come to the front
		if self.lit == lit then unit.actor:play(pose, true) end
	end
	if not before and not alone then
		task.spawn(show)
		return
	end
	self:_regroup(function()
		self:_disperse(unit)
		self:put(unit, unit.front)
		if alone then self:_flank(unit) end
	end, show)
end

-- The light around whoever is ready goes out.
function BattleScene:_dim()
	if not self.lit then return end
	if self.lit.off then self.lit.off() end
	self.lit = nil
	resize(self.turnRing, TURN_SIZE, 0.3)
end

-- They use the move: the light bursts, and they keep their pose until it begins.
function BattleScene:launch()
	local unit = self.poser
	if not unit then return end
	self:_dim()
	if unit.form then return end
	local color = Colors(unit.def).color
	Effects.shockwave(unit.spot.Position + up * 0.15, color, 14, 0.45)
	Effects.burst(unit.spot.Position + up * 1.5, "sparkle", color, 14, 0.5)
	if self.among then unit.front, unit.actor.acting.watch = nil, nil end -- what they do for the team begins in line with it
	self.among, self.coming = nil, nil
end

-- They let it be: back to standing at the front, with the camera behind them.
function BattleScene:relax()
	local unit, before = self.poser, self.huddled
	if not unit or not unit.front and not unit.form then return end -- they do it already
	self:_dim()
	self.poser, self.among, self.coming = nil, nil, nil
	local function show()
		if unit.form then unit.actor:play("turn") else unit.actor:rest(0.35) end
		local _, rest = self:_turnViews(unit)
		self:look("behind", rest[1], rest[2], rest[3], 0.5, Enum.EasingStyle.Quint)
	end
	if not before then return show() end
	unit.actor.acting.watch = nil
	self:_regroup(function()
		self:_disperse(unit)
		self:put(unit, unit.front)
	end, show)
end

-- A move begins. If it is someone else's, whoever was ready goes back to standing. slot: what kind of move it is, and the stage gets
-- dark for it, the more the bigger it is. nil: for a film, which has a light of its own.
function BattleScene:begin(unit, slot)
	self.watched, self.moves = unit, self.moves + 1
	if slot then self.light:step(slot, self.gloom ~= nil) else self.light:back() end
	for _, other in self.units do
		other.wound = nil
		if other.side == "ally" and not other.form then other.actor.acting:onTurn(false) end
	end
	self:_dim()
	local poser = self.poser
	if self.among then poser.actor.acting.watch = nil end
	self:_disperse(unit)
	self.poser, self.among, self.coming = nil, nil, nil
	if poser and poser ~= unit and not poser.fallen then poser.actor:rest() end
end

-- Ends the run to the front early, for moves that start before the hero got there.
function BattleScene:arrive(unit)
	if not unit.front then return end
	self:put(unit, unit.front)
	unit.front = nil
end

-- How much bigger than usual the giant on the field is, or nil without one. Cameras step back for it, so that it fits in.
function BattleScene:_giant()
	for _, unit in self.units do
		if unit.form and not unit.fallen then return unit.actor.tall - 1 end
	end
	return nil
end

-- The colours of a giant who is on the field, and who that is, or nil: it stays night around them (see FilmKit.sky).
function BattleScene:nightfall()
	for _, unit in self.units do
		if unit.form and not unit.fallen then return Colors(unit.def), unit.def.id end
	end
	return nil
end

-- Everybody of a side who still stands, from left to right.
function BattleScene:standing(side)
	local list = {}
	for _, unit in self.units do
		if unit.side == side and not unit.fallen then table.insert(list, unit) end
	end
	table.sort(list, function(a, b) return a.id < b.id end)
	return list
end

-- The team gets into its places for its picture at the start of a battle, whoever struck first in front. The others stand so that what
-- they fight with is on the outside, as far as that is possible: whoever has it in the left hand stands on the right side. Bram's shield
-- would hide whoever is beyond him, so he is the last one there.
function BattleScene:_gather()
	local team = self:standing("ally")
	local wedge = { table.remove(team, 1) }
	table.sort(team, function(a, b) return a.def.id ~= "Bram" and (b.def.id == "Bram" or a.id < b.id) end)
	for i = 2, #team + 1 do
		local best = 1
		for k, unit in team do
			local right = not unit.actor.acts.idle.blade or unit.def.id == "Tolly" -- his drum needs room on that side
			if right == (WEDGE[i][1] > 0) then
				best = k
				break
			end
		end
		wedge[i] = table.remove(team, best)
	end
	for i, unit in wedge do self:put(unit, CFrame.new(CENTER + LEADER + SEEN * v3(WEDGE[i][1], 0, -WEDGE[i][2]))) end
	self.wedge = wedge
end

-- How they come into that picture: as they do for their turn. But flames only burn along a blade, and small ones at the boots, and a
-- shield is set down so far in front that no coat comes through it.
local function entry(unit)
	local act = table.clone(unit.actor.acts.turn)
	act.cues = table.clone(act.cues or {})
	for i, cue in act.cues do
		if cue.burst == "flame" then act.cues[i] = { cue[1], burst = "flame", count = 3, size = 0.14, up = 0.15 } end
	end
	if act.stuck then
		act.stuck = table.clone(act.stuck)
		for i, row in act.stuck do
			act.stuck[i] = table.clone(row)
			act.stuck[i][5] += 0.9
		end
	end
	return act
end

-- The start of a battle: the camera passes the enemies while they show themselves one after another. The team gets into its places
-- for the next picture meanwhile. Waits as long as that is worth to be seen.
function BattleScene:cameraIntro()
	for i, unit in self:standing("enemy") do
		if not unit.def.look then unit.actor:greet(0.04 + i * 0.1) end
	end
	self:_gather()
	if self.reign then return self.reign:enter() end -- a guardian has an entrance of its own
	self:pan("behind", { field(-11, 1.8, ENEMY_Z + 15), field(-3, 4.8, ENEMY_Z), across(54) }, { field(9.5, 2.6, ENEMY_Z + 17), field(1, 4.8, ENEMY_Z), across(50) }, 1.5)
	task.wait(1.4)
end

-- The team comes running and stops close together. Light runs through one weapon after the other, last through that of whoever struck
-- first, and with each of them the camera takes a step towards them. Returns how many seconds that is worth to be seen.
local FIRST, NEXT = 0.34, 0.12 -- seconds until the first weapon lights up, and from one to the next
function BattleScene:enter()
	local team = self.wedge
	for i, unit in team do
		unit.actor:play(entry(unit), false, true)
		unit.actor:skip(math.max(0, 0.26 - (i - 1) * 0.06))
		unit.actor.model:SetAttribute("Face", "Stern")
	end
	task.wait() -- until they have taken their first pose
	task.wait()
	local place = CFrame.new(CENTER + LEADER) * SEEN
	local function step(share) -- from hip height
		local from, at = place * v3(2.6 - 0.9 * share, 2.2 + 0.2 * share, 14.2 - 2.9 * share), place * v3(1.9 - 0.4 * share, 3.05 + 0.2 * share, 0)
		return from, at, across(44 - 3 * share)
	end
	self:look("front", step(0))
	-- Warm light from the front, and a cold rim on their shoulders
	local seconds = FIRST + #team * NEXT + 0.34
	for _, info in { { v3(-7, 7, 9), Color3.fromRGB(255, 206, 150), 0.7 }, { v3(7, 9, -11), Color3.fromRGB(120, 176, 255), 2.4 } } do
		local light = Instance.new("SpotLight")
		light.Color, light.Brightness, light.Range, light.Angle = info[2], info[3], 34, 80
		light.Parent = Effects.makePart(CFrame.lookAt(place * info[1], place * v3(1.4, 3.6, -1.6)), Vector3.one, seconds + 0.2)
	end
	for i = 1, #team do
		local unit = team[#team + 1 - i]
		task.delay(FIRST + (i - 1) * NEXT, function()
			local actor = unit.actor
			if not actor.model.Parent then return end
			actor:flash(0.35)
			if BOLD[unit.def.id] then actor.model:SetAttribute("Face", "Smirk") end
			Audio.play("battle.join", 1 + i * 0.08)
			local tip, base = actor.model.Weapon.Tip.WorldPosition, actor.model.Weapon.Base.WorldPosition
			Effects.burst(tip.Y > base.Y and tip or base, "star", Colors(unit.def).color, 1, i == #team and 0.45 or 0.3) -- its upper end: the other one may be behind their legs
			local from, at, fov = step(i / #team)
			CameraRig.look(from, at, fov, 0.11, Enum.EasingStyle.Quint)
		end)
	end
	return seconds
end

-- Then the camera follows their eyes to the enemies. While the team is behind it they get into line, and it comes back over their
-- shoulders. seconds: how long that takes. nextId: who has the first turn. They are on their way already.
function BattleScene:faceOff(seconds, nextId)
	CameraRig.look(field(13.4, 2.8, 5.6), field(-1, 3.4, ENEMY_Z), 54, 0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.wait(0.13)
	for _, unit in self:standing("ally") do
		unit.actor.model:SetAttribute("Face", nil)
		self:put(unit, unit.home)
		if unit.id ~= nextId then continue end
		unit.actor:play(steps(unit), false, true)
		self:put(unit, ahead(unit))
	end
	local next = self.units[nextId]
	self:cameraWide(seconds, true, 28, next and next.side == "ally" and next or nil)
end

-- The battle is won: see Victory. returned: who was a giant until now. Call it while nobody sees it: it waits until everyone is in
-- their pose, and then the camera cuts to them.
function BattleScene:victory(winner, returned)
	if self.film then self.film.places = nil end -- they get other ones
	self:leaveFilm() -- a victory has a sky of its own
	self.light:dark(0, nil, 0) -- all of the light
	self.light:backdrop(false, 0)
	Victory.play(self, winner, returned)
end

-- Both sides, from behind the team. With a giant on the field over the shoulders of the enemies, who look up at it. From beside
-- an enemy the camera would fly right through the row of heroes: there it is a cut, and only comes to rest (not if glide). And so it
-- is after a film. fov: if it is to be closer than usual. near: a hero who comes first, and whom it stands behind then. leaper: somebody who
-- leaps home, and one sees them large on their way.
function BattleScene:cameraWide(seconds, glide, fov, near, leaper)
	if self.over then return end
	local film = self.film
	self:regroup()
	if self.film ~= film then return end -- something else has got the camera meanwhile
	self.light:back()
	local more = self:_giant()
	if more then
		local from, at = field(13, 13, -35 - 26 * more), field(-1, 14 + 12 * more, 16)
		if film then self:look("front", from + v3(3, -1.5, -3), at, 58) end
		self:look("front", from, at, 56, seconds or 1)
		self:unlabel()
	elseif leaper then
		-- Past them on the outer side, where none of the others stands before the lens
		local x = leaper.home.Position.X - CENTER.X
		local at, gap = field(x * 0.5, 4.4, 5), field(x + (x < 0 and -3 or 3), 4.6, 17)
		local back = (gap - at).Unit
		self:look("behind", gap + back * 11, at, 37)
		self:look("behind", gap + back * 11.8, at, 37, seconds or 1)
	else
		local at = field(-7, 1.6, -8)
		if film or not glide and (self.sun ~= "behind" or workspace.CurrentCamera.CFrame.Position.Z < CENTER.Z + 24) then
			self:look("behind", field(22, 6.4, 37), at, fov and fov + 1 or 37)
		end
		if near then
			near.front = ahead(near)
			local view = self:_shoulder(near, { 20, 18, 16, 14 }, 7, "far", near.actor.acts.idle.aside)
			near.front = nil
			self:look("behind", view[1], view[2], view[3], seconds or 1) -- no further back: the others are there
		else
			self:look("behind", field(24, 7, 40), at, fov or 36, seconds or 1)
		end
	end
	self.wide = CameraRig.cuts
	if self.waiting then self.waiting() end
end

-- Calls something once, when the camera shows the whole field again after a move or cuts to the next turn. At once if it does already.
function BattleScene:whenBack(call)
	if self.wide == CameraRig.cuts then return call() end
	if self.waiting then return table.insert(self.calls, call) end -- one move can end while the one before still waits
	local calls = { call }
	local function back()
		if self.calls ~= calls then return end
		self.waiting, self.calls = nil, nil
		for _, each in calls do each() end
	end
	self.waiting, self.calls = back, calls
	CameraRig.atCut(back)
end

-- The same after a move that ends with a picture of its own and not with the way home. The next turn mostly begins right after it and
-- brings its own view: the wide one would only flash up between the two. So it only comes if nothing else has got the camera for a
-- moment after the move is over: some last more than half a second longer on the server than here.
local PAUSE = 0.8 -- seconds
function BattleScene:cameraBack()
	local cuts, moves = CameraRig.cuts, self.moves
	task.spawn(function()
		while CharacterModels.quiet do task.wait() end
		task.wait(PAUSE)
		if CameraRig.cuts == cuts and self.moves == moves and self.folder.Parent then self:cameraWide(0.9) end
	end)
end

-- A film is over, and its last picture stays as it is until the camera cuts to the next one. places: brings everybody back to where
-- they belong, light: takes the sky of the film away (see FilmKit.ending). Without another view the wide one comes soon.
function BattleScene:outro(places, light)
	self:leaveFilm()
	local film = { places = places, light = light }
	self.film = film
	CameraRig.atCut(function()
		if self.film == film then self:leaveFilm() end
	end)
	self:cameraBack()
end

-- Everybody goes back behind the last picture of a film, if there is one: bodies need two frames for that (see
-- CharacterModels.settle). The camera has to cut right after it.
function BattleScene:regroup()
	if self.film then CharacterModels.settle(function() self:_leave("places") end) end
end

-- One of the two, if it hasn't happened yet.
function BattleScene:_leave(what)
	local change = self.film and self.film[what]
	if not change then return end
	self.film[what] = nil
	change()
end

-- Both at once, for what can't wait until the next cut.
function BattleScene:leaveFilm()
	self:_leave("places")
	self:_leave("light")
	self.film = nil
end

-- Over the hero's shoulder at the enemy who is about to be hit. wide leaves room for the neighbours of that one. The camera
-- stands on the outer side of the line, so that nobody next to the target is right before the lens.
function BattleScene:cameraStrike(main, wide)
	local ground = main.ground
	local outer = ground.X < CENTER.X - 1 and -1 or 1
	local x, z, aim, high = 6.3, 9.7, -2.2, 3.8
	if wide then x, z, aim, high = 10.7, 12.5, -0.3, 3.4 end
	local more = main.bulk - 1
	x, z, high = x * (1 + 0.6 * more), z * (1 + 0.6 * more), high + 3 * more
	self:pan("behind",
		{ ground + v3((x + 0.9) * outer, 3.2, z + 1), ground + v3((aim - 0.3) * outer, high, 1), 55 },
		{ ground + v3(x * outer, 3.8, z), ground + v3(aim * outer, high, 1), 50 }, 1.3, Enum.EasingStyle.Quint)
end

-- Takes somebody out of the picture, or brings them back. silent: nor does one hear or see what they do meanwhile. They are moved
-- far away and never made invisible: whenever the look of anything on a body with bones changes, the engine draws all of it up to
-- a tenth of a second late, and after a cut one would see weapons without their heroes.
function BattleScene:hide(unit, gone, silent)
	unit.hidden = gone
	if unit.form then return Effects.show(unit.actor.model, not gone) end -- giants have no bones
	if gone then CameraRig.leave(unit.actor.model) end
	unit.actor.silent = gone and silent
	unit.actor:vanish(gone and BELOW or nil)
end

-- The lantern of a giant is there or not, and her scales. She herself always is.
function BattleScene:store(unit, gone)
	unit.stored = gone
	unit.actor:vanish(gone and BELOW or nil)
end

-- Nobody else of somebody's side is there until the next cut, for pictures that are about them alone: the others would stand
-- right before the lens, or beside the face one is meant to look at. Giants stay, they are the sky, but without their lantern: it
-- stands in the line, right where enemies get to whoever they strike. foe: somebody of the other side, who is alone there, too.
function BattleScene:alone(unit, foe)
	if self.reunite then self.reunite() end
	local others = {}
	for _, other in self.units do
		if other.fallen or other.hidden then continue end
		local goes = other ~= unit or unit.form and not unit.stored
		if other.side ~= unit.side then goes = foe and other ~= foe end
		if goes then table.insert(others, other) end
	end
	local function back()
		if self.reunite ~= back then return end
		self.reunite = nil
		for _, other in others do
			if other.stored then
				if other.form then self:store(other, false) end
				other.stored = nil
			elseif not other.fallen then
				self:hide(other, false)
			end
		end
	end
	self.reunite = back
	for _, other in others do
		if other.form then self:store(other, true) else self:hide(other, true, true) end
	end
	CameraRig.atCut(back)
end

-- Whether one sees some places from another one: nobody stands before them, and no gown of a giant hangs there. except: units
-- that don't count.
function BattleScene:clear(eye, places, except)
	for _, unit in self.units do
		if unit.hidden or unit.fallen or table.find(except, unit) then continue end
		local ground = unit.form and unit.actor.anchor.Position or unit.spot.Position
		local wide, tall = unit.form and GOWN or unit.wide / 2, unit.form and EYES.giant or unit.height
		for _, place in places do
			local way, to = (place - eye) * FLOOR, (ground - eye) * FLOOR
			local along = math.clamp(to:Dot(way) / way:Dot(way), 0, 1)
			if (to - way * along).Magnitude < wide and eye.Y + (place.Y - eye.Y) * along < ground.Y + tall then return false end
		end
	end
	return true
end

-- Until the next cut there are no plates over the enemies, for pictures in which they would hang before something.
function BattleScene:unlabel()
	if self.unlabeled then return end
	self.unlabeled = true
	CameraRig.atCut(function() self.unlabeled = nil end)
end

-- Somebody who would only stand in the way of a picture isn't there until the next cut.
function BattleScene:without(unit)
	self:hide(unit, true)
	CameraRig.atCut(function()
		if not unit.fallen then self:hide(unit, false) end
	end)
end

-- From which side one sees how somebody is struck: 1 (right) or -1. Heroes before a giant are seen from the middle, or her gown
-- would be right behind them.
function BattleScene:clashSide(main, other)
	if main.side == "ally" and not main.form and self:_giant() then return main.ground.X > CENTER.X and -1 or 1 end
	return other and -1 or 1
end

-- A blow between two, from the right: who strikes is on the left, and one sees their face if they turn it to the lens a little.
-- from and to are { from, at, fov }, seen from the one who is hit. For a guardian the camera steps back and looks higher. If
-- something stands before one of the two, one sees it from the other side, where the sun is behind them. other: rather from there
-- (see clashSide). A hero who is hit always stands in the same spot of the picture, wherever it would look otherwise.
-- Returns the side: 1, or -1 for the other one.
function BattleScene:cameraClash(main, from, to, seconds, style, other, open)
	local ground, more = main.ground, main.bulk - 1
	local far = v3(1 + 0.6 * more, 1, 1 + 0.6 * more)
	local others = { main, self.watched }
	for _, unit in self.units do
		if unit.side == main.side and not unit.form then table.insert(others, unit) end -- they are out of the picture
	end
	local way = self:clashSide(main, other)
	for _, view in { from, to } do
		if not self:clear(ground + view[1] * far * v3(way, 1, 1), { self:chest(main), ground + view[2] * v3(way, 1, 1) }, others) then
			way = -way
			break
		end
	end
	local side = v3(way, 1, 1)
	local function seen(view)
		local eye = ground + view[1] * far * side
		if main.side == "ally" then return { eye, CameraRig.aim(eye, ground, view[3], way > 0 and STANDS.X or 1 - STANDS.X, STANDS.Y), view[3] } end
		return { eye, ground + view[2] * side + up * 3 * more, view[3] }
	end
	self:pan(way > 0 and "side" or "behind", seen(from), seen(to), seconds, style)
	self:alone(main)
	self:_aside(main, main.side == "enemy" and way * (open and math.rad(open) or OPEN) or -way * SHOWN)
	CameraRig.atCut(function() self:_aside(main, nil) end)
	return way
end

-- Whoever is seen from the side turns to the lens a little: from the very side a golem is only a heap of stones, and a hero is hair.
function BattleScene:_aside(unit, angle)
	if unit.aside == angle then return end
	unit.aside = angle
	self:_place(unit, unit.spot)
	if unit.actor.cut then unit.actor:cut() end
end

-- With a unit, for what goes from them to everyone else. Whoever stands at an end of the row is seen from there: they are the
-- largest, and the others stand behind them one after another. The view begins close to them. high: how many studs higher than
-- usual it looks, for what is over their heads.
function BattleScene:cameraAllies(unit, high)
	local more = self:_giant()
	if more then -- as near as the giant behind them allows
		local x = unit and (unit.ground.X - CENTER.X) * 0.6 or 5
		self:pan("front", { field(x * 1.3, 3.8, ALLY_Z - 17.5 - 14 * more), field(-0.3, 10.4 + 10 * more, 26), 66 }, { field(x, 3, ALLY_Z - 15.5 - 14 * more), field(-0.3, 11 + 5 * more, 26), 66 }, 2.5, Enum.EasingStyle.Quad)
		return
	end
	if unit then
		local x = unit.ground.X - CENTER.X
		local way = x < 0 and 1 or -1 -- to the others
		local from, at, near, first
		if math.abs(x) >= SPACING.ally then
			from, at = field(x - way * 3.6, 3.5, ALLY_Z - 9.8), field(x + way * 5.2, 3.7, ALLY_Z + 0.5)
			near, first = field(x - way * 2.4, 3.2, ALLY_Z - 7.6), field(x + way * 3, 4, ALLY_Z)
		else
			from, at = field(x * 0.35 + way, 3.8, ALLY_Z - 14.6), field(x * 0.2, 3.4, ALLY_Z)
			near, first = field(x * 0.6 + way, 3.3, ALLY_Z - 11), field(x * 0.6, 3.9, ALLY_Z)
		end
		local lift = up * (high or 0)
		self:look("front", near, first + lift, 51)
		self:look("front", from, at + lift, 51, 1.2, Enum.EasingStyle.Quint)
		return
	end
	self:pan("front", { field(6, 4.8, ALLY_Z - 17.5), field(0, 3.4, ALLY_Z), 50 }, { field(2, 3.9, ALLY_Z - 15.5), field(0, 3.3, ALLY_Z), 46 }, 2.5)
end

-- The enemies who are left, looking down on the player.
function BattleScene:cameraEnemies()
	self:pan("behind", { field(7, 1.6, ENEMY_Z + 19), field(0, 6.2, ENEMY_Z), 56 }, { field(4.5, 1.3, ENEMY_Z + 15), field(0, 6.4, ENEMY_Z), 54 }, 6)
end

-- A quick look at the hero's face, from where they look to.
function BattleScene:cameraFace(unitId)
	local unit, side = self.units[unitId], -1
	local spot, turn = unit.spot, unit.actor.glance and unit.actor:glance() or 0
	if math.abs(turn) > 30 then -- over their shoulder
		spot *= CFrame.Angles(0, -math.rad(turn), 0)
		side = -math.sign(turn)
	end
	local face = spot * v3(0, 5, 0)
	self:pan("front", { spot * v3(3.2 * side, 4.4, -5.4), face, 46 }, { spot * v3(2.2 * side, 4.7, -4.2), face, 38 }, 0.5, Enum.EasingStyle.Quint)
end

---- Units

function BattleScene:headPosition(unitId)
	local unit = self.units[unitId]
	return unit.ground + up * (unit.height + 0.7)
end

-- How far the head of an enemy is from where it is while they stand: they kneel, lie or hang in the air. A little doesn't count, or what
-- hangs on them would sway all the time. It comes a bit later than the head itself, but not after a cut.
local SWAYS, LAG = 0.7, 0.1 -- studs, seconds
function BattleScene:slump(unit)
	local actor, now = unit.actor, os.clock()
	if not actor.where or unit.def.look or unit.form then return Vector3.zero end
	local head = actor:where("Head") - unit.spot.Position
	unit.upright = unit.upright or head
	local last = unit.slumped or { at = Vector3.zero, time = now }
	if last.time == now and unit.slumped then return last.at end
	local far = head - unit.upright
	local goal = far.Magnitude > SWAYS and far * (1 - SWAYS / far.Magnitude) or Vector3.zero
	local share = last.cuts == CameraRig.cuts and 1 - math.exp((last.time - now) / LAG) or 1
	unit.slumped = { at = last.at:Lerp(goal, share), time = now, cuts = CameraRig.cuts }
	return unit.slumped.at
end

-- Where somebody is hit: in the middle of their chest, or where their wound is (see Moves.victim).
function BattleScene:chest(unit)
	return unit.wound or unit.spot.Position + up * math.min(REACHED, unit.height * 0.55)
end

-- Rings under everyone the chosen move would reach: the ids in view. The one it is aimed at (aim, or nil if all are the same
-- to it) has the widest. Nobody has one without a view. Enemies who are aimed at are on their guard.
function BattleScene:setAim(aim, view, color)
	local among = self.among
	if among and self.units[aim] ~= among.chosen then -- somebody else of the team
		among.chosen = self.units[aim]
		if among.shown then -- one sees them already
			self:_choose(among.chosen, 0.12)
			local from, at, fov = self:_teamView()
			self:look("front", from, at, fov, 0.5, Enum.EasingStyle.Quint)
		end
	end
	for id, unit in self.units do
		local ring, reached = self.rings[id], view ~= nil and view[id] ~= nil
		unit.aimed = reached and (id == aim and 1 or 0.6) or 0
		if not reached then
			if ring then ring.unit = nil end
			continue
		end
		if not ring then
			ring = self:_marker(1, Images.ring, color)
			self.rings[id] = ring
		end
		if not ring.unit then ring.part.Size = v3(1, 1, 0.05) end
		ring.unit = unit
		resize(ring, (id == aim and 7 or 5.2) * unit.bulk, 0.25)
		for _, label in ring.labels do
			label.ImageColor3, label.ImageTransparency = color, id == aim and 0 or 0.4
		end
	end
end

function BattleScene:setActive(unitId)
	local unit = unitId and self.units[unitId]
	self.turnRing.unit, self.watched = unit, unit or self.watched
	if unit then
		for _, label in self.turnRing.labels do label.ImageColor3 = Colors(unit.def).color end
	end
end

function BattleScene:_place(unit, spot)
	unit.spot = spot
	unit.actor:place(unit.aside and spot * CFrame.Angles(0, unit.aside, 0) or spot)
end

-- Puts a unit somewhere at once.
function BattleScene:put(unit, spot)
	unit.moving = nil
	self:_place(unit, spot)
	if unit.actor.cut then unit.actor:cut() end
end

-- Moves a unit and waits until it arrives, unless another move takes over. arc is how high it jumps on the way, and air the
-- share of the time until it has landed. style can also be a function that says how much of the way is done after a share of
-- the time. While everything stands still for a blow, enemies stop on their way, or one wouldn't see how it pushes them.
function BattleScene:move(unit, goal, seconds, arc, style, direction, air)
	local start, began, last = unit.spot, os.clock(), os.clock()
	local token = {}
	unit.moving = token
	while unit.moving == token do
		local now = os.clock()
		if self.frozen and unit.side == "enemy" then began += now - last end
		last = now
		local t = math.min(1, (now - began) / seconds)
		local eased = type(style) == "function" and style(t) or TweenService:GetValue(t, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
		local flown = math.min(1, t / (air or 1))
		self:_place(unit, start:Lerp(goal, eased) + up * 4 * flown * (1 - flown) * (arc or 0))
		if t >= 1 or not unit.actor.model.Parent then
			unit.moving = nil
			break
		end
		RunService.PreRender:Wait()
	end
end

-- Whoever stands on something that moves goes along with it, until something else moves them. where returns their place, or nil
-- when they get off.
function BattleScene:ride(unit, where)
	local token = {}
	unit.moving = token
	while unit.moving == token do
		local spot = unit.actor.model.Parent and where()
		if spot then self:_place(unit, spot) else unit.moving = nil end
		RunService.PreRender:Wait()
	end
end

-- For whoever something good happens to: for a moment the line around them is made of light.
function BattleScene:gleam(unit, color)
	local outline = unit.actor.outline
	unit.rim, unit.lined = nil, os.clock() + 0.6
	outline:SetAttribute("Dark", outline:GetAttribute("Dark") or outline.OutlineColor)
	outline.OutlineColor = color
	TweenService:Create(outline, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { OutlineColor = outline:GetAttribute("Dark") }):Play()
end

-- The light of a blow on whoever it hits. A move can choose what the next dark shape of theirs has a little of: unit.glare.
function BattleScene:flash(unit, color)
	unit.bare, unit.rim, unit.lined = nil, nil, os.clock() + 0.35
	Effects.struck(unit.actor.outline, color, unit.glare)
	unit.glare = nil
end

-- Light near them shows on their edges: for a moment the line around them has its colour. Not while a blow or a gift lights it.
function BattleScene:_catch(position, color, reach, seconds)
	local now = os.clock()
	for _, unit in self.units do
		if unit.hidden or unit.fallen or unit.lined and unit.lined > now then continue end
		local near = 1 - ((self:chest(unit) - position).Magnitude - unit.wide / 2) / (reach * CATCH)
		if near <= 0 or unit.rim and unit.rim.strong * (1 - (now - unit.rim.at) / unit.rim.seconds) > near then continue end -- a stronger one is on them
		local outline = unit.actor.outline
		outline:SetAttribute("Dark", outline:GetAttribute("Dark") or outline.OutlineColor)
		unit.rim = { color = color:Lerp(WHITE, 0.2), strong = CATCHES * math.min(1, near * 1.6), at = now, seconds = math.clamp(seconds, HELD[1], HELD[2]) }
	end
end

-- Something bright is at a place for some seconds. Outlines are drawn over everything that is see-through, so whoever stands
-- behind it, as seen from the camera, has none for so long.
function BattleScene:cover(position, reach, seconds)
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, unit in self.units do
		local way = self:chest(unit) - eye
		local along = (position - eye):Dot(way.Unit)
		if along > 0 and along < way.Magnitude + 2 and (position - eye - way.Unit * along).Magnitude < reach then
			unit.bare = math.max(unit.bare or 0, os.clock() + seconds)
		end
	end
end

-- Being hit: a flash, and they flinch (power 1), stagger (2) or go down for a while (3). Whoever strikes can choose something
-- else for them before: unit.motion and unit.shove (see Moves.blow), or unit.thrown, a place where they stay until the next cut.
-- unit.unlit = true spares them the flash, for a light blow right before the one that counts.
-- element: that of the blow, if an enemy should feel it for a moment. from: where whoever strikes stands. Hard blows throw enemies
-- away from there, and they stay where they get to until the next cut, too.
function BattleScene:react(unit, color, power, element, from)
	local isHero, act, shove = unit.actor.acts ~= nil, table.unpack(BLOWS[power or 1])
	if not unit.unlit then self:flash(unit, color) end
	local trace = element and TRACES[power or 1]
	if trace then Traces.leave(unit.ground, element, color, math.min(WIDEST, unit.wide * trace)) end
	act, shove = unit.motion or act, unit.shove or shove
	local thrown, own, hard = unit.thrown, unit.motion ~= nil, from and unit.side == "enemy" and power > 1
	unit.motion, unit.shove, unit.thrown, unit.unlit = nil, nil, nil, nil
	if unit.fallen then return end
	if from and unit.side == "enemy" then
		unit.actor:struck(act, from, own, hard)
	else
		unit.actor:play(unit.form and "hurt" or isHero and act == "reel" and "stagger" or act)
	end
	if isHero then return end -- their steps are in what they do
	if element and unit.side == "enemy" then unit.actor:feel(element, color, power or 1) end
	local blow = {}
	unit.blow = blow
	if hard and not thrown then
		local away = unit.home.Position - from
		local askew = math.clamp(math.atan2(away.X, -away.Z), -ASKEW, ASKEW)
		thrown = unit.home + Vector3.new(math.sin(askew), 0, -math.cos(askew)) * shove / unit.bulk
	end
	if thrown then
		task.spawn(self.move, self, unit, thrown, unit.actor.kind and unit.actor.kind.slides or 0.14)
		CameraRig.atCut(function()
			if unit.blow == blow and not unit.fallen then self:put(unit, unit.home) end
		end)
		return
	end
	task.spawn(function()
		self:move(unit, unit.home * CFrame.new(0, 0, shove), 0.05 + shove * 0.06)
		task.wait(DAZED)
		while unit.actor.beaten and unit.blow == blow and unit.actor.model.Parent do task.wait() end -- they only come back once they get up
		if unit.blow ~= blow or unit.moving or unit.fallen then return end
		self:move(unit, unit.home, 0.35 + shove * 0.15, 0, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	end)
end

-- Whoever stands beside somebody who is hit starts, and looks there. struck: the units that are hit
function BattleScene:startle(struck, striker)
	for _, unit in self.units do
		if unit == striker or unit.fallen or unit.form or unit.moving or table.find(struck, unit) then continue end
		local nearest
		for _, other in struck do
			local way = unit.home:PointToObjectSpace(other.home.Position)
			if other.side == unit.side and (not nearest or way.Magnitude < nearest.Magnitude) then nearest = way end
		end
		if nearest then task.delay(0.05 + nearest.Magnitude * 0.006, unit.actor.play, unit.actor, nearest.X > 0 and "startleRight" or "startleLeft") end
	end
end

-- Something high up pulls an enemy off the ground, so many studs towards a place, for some seconds. Then it lets go, and they
-- fall to their knees. direction: Out for a blast that throws them there.
function BattleScene:loft(unit, place, studs, seconds, direction)
	if unit.fallen then return end
	unit.actor:play("lofted")
	task.spawn(function()
		self:move(unit, unit.home + (place - self:chest(unit)).Unit * studs, seconds, 0, Enum.EasingStyle.Sine, direction or Enum.EasingDirection.InOut)
		if unit.moving or unit.fallen then return end
		unit.actor:play("reel")
		unit.actor:skip(0.22)
		self:move(unit, unit.home, 0.17, 0, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Effects.slabs(unit.ground, 5, unit.height * 0.42, 1.3, 0)
	end)
end

-- Something does a hero good.
function BattleScene:cheer(unit)
	if not unit.fallen then unit.actor:play("boost") end
end

-- Stops everyone in their pose, with the units in a list flinching from a blow, and those in another one trembling with it. nil
-- lets them go on.
function BattleScene:freeze(struck, trembling)
	local since = self.frozen
	self.frozen = struck and (since or os.clock())
	for _, unit in struck or {} do
		unit.actor:play("hurt")
		unit.actor:update(os.clock() + 0.07) -- bent back the furthest
	end
	if not struck then
		for _, unit in self.trembling or {} do unit.actor:shake(Vector3.zero) end
	end
	self.trembling = trembling or {}
	if struck or not since then return end
	for _, unit in self.units do
		if unit.side == "enemy" then unit.actor:resume(os.clock() - since) end
	end
end

-- For some seconds time passes slower for everyone, and for the light around them.
function BattleScene:slow(rate, seconds)
	Effects.slow(rate, seconds)
	self.late = (self.late or 0) + seconds * (1 - rate)
	local function set(pace)
		for _, unit in self.units do unit.actor.pace = pace end
	end
	set(rate)
	task.delay(seconds, set, nil)
end

-- Gives a hero the body of a form (an entry in their def.forms), or their own again with nil: in the light of the old one, or
-- atOnce, for a cut.
function BattleScene:setForm(unit, form, atOnce)
	if unit.form == form then return end
	local old = unit.actor
	if form then
		self:hide(unit, true, true)
		unit.hidden, unit.form, unit.def = false, form, form
		unit.actor = FORMS[form.id].create(CFrame.new(field(0, 0, GIANT_Z)))
		unit.actor.model.Parent = self.folder
		unit.actor:start()
	else
		unit.form, unit.def, unit.actor = nil, unit.own.def, unit.own
		self:hide(unit, false)
		if atOnce then
			old.model:Destroy()
		else
			old:leave(self:chest(unit))
			self:_appear(unit)
		end
	end
	self:put(unit, unit.home)
end

-- Somebody is there again: first only as light, and then as themselves.
function BattleScene:_appear(unit)
	unit.actor:rest()
	Effects.tint(unit.actor.outline, Colors(unit.def).color:Lerp(WHITE, 0.6), 0, 0.5)
	Effects.burst(self:chest(unit), "sparkle", Colors(unit.def).color, 24)
end

-- Hides a hero's teammates during their ultimate, so nobody stands in the shot.
function BattleScene:solo(unit)
	self:_leave("places")
	for _, other in self.units do
		if other.side == "ally" and not other.fallen then
			self:put(other, other.home)
			self:hide(other, unit ~= nil and other ~= unit, true)
		end
	end
end

-- A unit goes down, and then there is only light left of it.
local ASIDE = 3 -- studs that enemies are thrown out of the line
local QUICK = 1.4 -- so much faster they fall in the middle of a battle: one should see it before the camera is with somebody else
function BattleScene:fall(unitId)
	local unit = self.units[unitId]
	if unit.fallen then return end
	unit.fallen = true
	for _, other in self:standing("enemy") do -- they look at who has fallen, and shrink back if that was one of them
		other.scare = { at = unit.spot.Position + up * 1.5, till = os.clock() + SCARED, guard = unit.side == "enemy" and 0.8 or 0 }
	end
	if self.reign and self.reign.unit == unit then -- the end of a guardian is a film of its own, as soon as this move is over
		self.reign.doomed = true
		if self.reign.sink then self.reign:sink() end
		return unit.actor:play("doomed", true)
	end
	if unit.side == "enemy" and not unit.def.look then -- the heaps don't lie in each other: the middle one to the back, the others to the outside
		local x = (unit.home.Position - CENTER).X
		task.spawn(self.move, self, unit, unit.spot + (math.abs(x) < 1 and -Vector3.zAxis or Vector3.new(math.sign(x), 0, -0.3)) * ASIDE, 0.42)
	end
	local late = self.late or 0
	task.delay(unit.actor:fall(not self.over and QUICK or 1), function()
		task.wait((self.late or 0) - late) -- time has passed slower for them
		if not unit.fallen or not unit.actor.model.Parent then return end
		if unit.side == "enemy" then -- nothing is left of it
			unit.hidden = true
			return unit.actor:vanish(BELOW)
		end
		local colors = Colors(unit.def)
		local middle = unit.spot.Position + up * unit.height * 0.4
		Effects.burst(middle, "puff", colors.deep, 7, 0.7)
		Effects.burst(middle, "sparkle", colors.color, 40, 1.2)
		Effects.burst(middle, "glow", colors.color, 30)
		Effects.show(unit.actor.model, false, 0.35) -- nothing moves any more, so it doesn't matter that it is drawn late
		unit.hidden = true
	end)
end

function BattleScene:revive(unitId)
	local unit = self.units[unitId]
	unit.fallen, unit.hidden = false, false
	Effects.show(unit.actor.model, true)
	self:put(unit, unit.home)
	self:_appear(unit)
end

-- Everyone who left their place in the line, except the unit given.
function BattleScene:_strayed(except)
	local list = {}
	for _, unit in self.units do
		if unit ~= except and not unit.fallen and (unit.spot.Position - unit.home.Position).Magnitude > 0.5 then table.insert(list, unit) end
	end
	return list
end

-- They walk back to it.
function BattleScene:sendHome(except)
	for _, unit in self:_strayed(except) do task.spawn(self.move, self, unit, unit.home, 0.3) end
end

function BattleScene:destroy()
	self.connection:Disconnect()
	self.light:destroy()
	if self.film then self.film.places = nil end
	self:leaveFilm()
	Effects.covered, Effects.lit, Effects.floor = nil, nil, nil
	Lighting.ClockTime, Lighting.GeographicLatitude = self.oldSun[1], self.oldSun[2]
	World.setBattle(false)
	if self.reign then self.reign.sky.folder:Destroy() end -- it isn't in the other one if a film has been the last thing to see
	self.folder:Destroy()
	CameraRig.release()
end

return BattleScene
