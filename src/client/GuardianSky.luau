-- The sky and the light that a guardian brings along instead of the day: dark curtains with stars of their own, lamps around the
-- stage that burn in its colour, light from below, rain or sparks in the air, and a black planet that moves before the largest one of
-- the sky. All of it hangs farther away than the skies of films. They cover it, and it is still there after them (see gloom in
-- FilmKit).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local CameraRig = require(script.Parent.CameraRig)
local Effects = require(script.Parent.Effects)
local FilmKit = require(script.Parent.FilmKit)
local Skies = require(script.Parent.Skies)
local UIKit = require(script.Parent.UIKit)
local Warmup = require(script.Parent.Warmup)
local World = require(script.Parent.World)

local GuardianSky = {}
GuardianSky.__index = GuardianSky

local up, v3, rad, new = Vector3.yAxis, Vector3.new, math.rad, UIKit.new
local WHITE, GOLD = Color3.new(1, 1, 1), Color3.fromRGB(255, 214, 160)
local PALE = Color3.fromRGB(206, 222, 255) -- of the stars
local random = Random.new()

local SIDES, FAR = 16, 520 -- the number of curtains, and how far away they are: far enough behind the stars, see SIGHT in Skies
local ANGLES = { 70, 44, 26, 14, 6, -1, -12, -45 } -- degrees above the horizon where they have colours of their own
local function rise(angle) return FAR * math.tan(rad(angle)) end

local STARS, DOME = 150, 372 -- how many there are, and how far away
local RIM, WALL = 35.4, 8 -- the light around the stage: how far from its middle, and how high
local HEAVEN = 344 -- how far away the black planet is
-- Where that is, how much it is wide (as a share of its distance), and from which side of it light comes: before the large planet of the
-- sky, beside him in the next picture, and for the rest of the battle behind the ruins, so that most views have its bright edge
local PLANET = { way = v3(-0.45, 0.43, -0.78).Unit, wide = 0.222, lit = rad(-38) }
local BESIDE = { way = v3(-0.43, 0.33, -0.84).Unit, wide = 0.222, lit = rad(-38) }
local BEHIND = { way = v3(-0.5, 0.15, -0.84).Unit, wide = 0.16, lit = rad(15) }
local EMBERS = 13 -- streaks of that light which can fly out of it
local DROPS, AIR, NEAREST = 64, v3(48, 28, 48), 5 -- rain or sparks: how many, the room around whoever looks that they fill, and how near they come

local function ease(t) return t * t * (3 - 2 * t) end
local function over(color, bright) return Color3.new(math.min(1, color.R * bright), math.min(1, color.G * bright), math.min(1, color.B * bright)) end
local function hook(parent, place) return new("Attachment", { Position = place }, parent) end

---- What it is made of

local function curtain(self, place, width, height, segments)
	local part = Effects.makePart(place, Vector3.one)
	local ends = {}
	for i, y in { height / 2, height / -2 } do ends[i] = new("Attachment", { CFrame = CFrame.fromMatrix(up * y, -up, Vector3.xAxis) }, part) end
	local beam = new("Beam", {
		Attachment0 = ends[1], Attachment1 = ends[2], Width0 = width, Width1 = width, Segments = segments, FaceCamera = false,
		Transparency = NumberSequence.new(1), LightInfluence = 0, LightEmission = 0,
	}, part)
	part.Parent = self.folder
	return beam
end

function GuardianSky:_paint(rows)
	self.rows = rows
	local bright = self.bright or 1
	for i = 1, #rows - 1 do
		local above, below = rows[i], rows[i + 1]
		local color, cover = ColorSequence.new(over(above[1], bright), over(below[1], bright)), NumberSequence.new(1 - above[2], 1 - below[2])
		for _, pile in self.curtains do pile[i].Color, pile[i].Transparency = color, cover end
	end
	self.lid.Color, self.lid.Transparency = ColorSequence.new(rows[1][1]), NumberSequence.new(1 - rows[1][2])
	for _, cloud in self.clouds or {} do
		local row = rows[cloud.row]
		cloud.part.Color, cloud.part.Transparency = Effects.neon(over(row[1], 0.55 * bright)), math.clamp(2.4 * (1 - row[2]), 0, 1)
	end
end

-- Two banks of clouds, one behind the other, darker than the sky behind them: with only its colours it would be one flat wall. They are
-- farther away than the black planet.
local BANKS = { { row = 6, count = 11, far = 410, high = 16, tall = 40, flat = 5 }, { row = 5, count = 8, far = 470, high = 72, tall = 34, flat = 7 } } -- row: whose colour they get
local function newClouds(self)
	local clouds = {}
	for n, bank in BANKS do
		for i = 1, bank.count do
			local out = CFrame.Angles(0, 2 * math.pi * (i + 0.5 * n + random:NextNumber(-0.25, 0.25)) / bank.count, 0).LookVector
			local part = Effects.prop(self.folder, "Cloud", self.center + out * bank.far + up * (bank.high + random:NextNumber(-10, 10)), bank.tall * random:NextNumber(0.75, 1.2), random:NextInteger(0, 3) * 90, bank.flat)
			part.TextureID, part.Material, part.CastShadow, part.Transparency = "", Enum.Material.Neon, false, 1
			table.insert(clouds, { part = part, row = bank.row })
		end
	end
	return clouds
end

-- It shines more strongly until the next cut, so many times: whoever is as dark as the night has an edge before it then.
function GuardianSky:glare(times)
	self.bright = times
	self:_paint(self.rows)
	CameraRig.atCut(function()
		self.bright = nil
		self:_paint(self.rows)
	end)
end

-- A star is a picture between two points on the dome, and a streak between the same two while it flies.
local function newStar(self, way)
	local size = 6 + 13 * random:NextNumber() ^ 2.4
	local star = { place = way * DOME, long = CFrame.fromAxisAngle(way, random:NextNumber(-0.4, 0.4)) * way:Cross(up).Unit * size / 2, size = size }
	local ends = { Attachment0 = hook(self.dome, star.place), Attachment1 = hook(self.dome, star.place) }
	star.head, star.tail = ends.Attachment0, ends.Attachment1
	local function light(picture, color, emission)
		local beam = new("Beam", { Texture = picture, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0, FaceCamera = true, Segments = 1, Enabled = false, LightInfluence = 0, LightEmission = emission, Brightness = 1.6, Color = color, Transparency = NumberSequence.new(0) }, self.dome)
		beam.Attachment0, beam.Attachment1 = star.head, star.tail
		return beam
	end
	star.point = light(Images.sparkle, ColorSequence.new(PALE:Lerp(WHITE, random:NextNumber())), 0.6)
	star.streak = light(Images.glow, ColorSequence.new(WHITE, self.tone:Lerp(PALE, 0.35)), 0.8)
	return star
end

local function shine(star, share)
	star.lit = share
	star.point.Enabled, star.streak.Enabled = share > 0.02, false
	star.point.Width0, star.point.Width1 = star.size * share, star.size * share
	star.head.Position, star.tail.Position = star.place + star.long * share, star.place - star.long * share
end

-- Evenly spread, more of them behind the enemies, where most views look.
local function spread(count)
	local ways = {}
	for i = 1, count do
		local best, most
		for _ = 1, 8 do
			local around, high = math.pi * random:NextNumber(-1, 1) * (i % 3 == 0 and 1 or 0.45), rad(random:NextNumber(5, 60))
			local way = v3(math.sin(around) * math.cos(high), math.sin(high), -math.cos(around) * math.cos(high))
			local near = 2
			for _, other in ways do near = math.min(near, (other - way).Magnitude) end
			if not most or near > most then best, most = way, near end
		end
		ways[i] = best
	end
	return ways
end

-- The lamps and the small lights of the stage, from behind the heroes to the enemies: where each of them is, and a function that sets its
-- colour, or puts it out with nil.
local function findLamps(scene)
	local lamps, center = {}, scene.CENTER
	for _, small in scene.light.parts.lamps do
		table.insert(lamps, { place = small.Position, z = small.Position.Z - center.Z, set = function(color)
			scene.light:hue(small, if color == GOLD then nil elseif color then Effects.neon(color) else false)
		end })
	end
	for _, thing in scene.arena:GetChildren() do
		if thing.Name ~= "StarLamp" then continue end
		local halos = {}
		for _, item in thing:GetDescendants() do
			if item:IsA("ImageLabel") then table.insert(halos, item) end
		end
		table.insert(lamps, { place = thing.Position, z = thing.Position.Z - center.Z, set = function(color)
			for _, halo in halos do halo.ImageColor3, halo.Visible = color or WHITE, color ~= nil end
		end })
	end
	table.sort(lamps, function(a, b) return a.z > b.z end)
	return lamps
end

-- Light that comes up from under the edge of the stage, everywhere but behind the heroes, and a lamp in the floor before the
-- guardian that shines up at it.
local function footlights(self, ground)
	local step = rad(15)
	local wide = 2 * RIM * math.tan(step / 2)
	self.rim = {}
	for i = -8, 8 do
		local out = CFrame.Angles(0, -step * i, 0).LookVector * RIM
		local beam = curtain(self, CFrame.lookAt(self.center + out + up * (WALL / 2 - 1.4), self.center + up * (WALL / 2 - 1.4)), wide, WALL, 8)
		beam.Color, beam.LightEmission = ColorSequence.new(self.tone), 1
		table.insert(self.rim, beam)
	end
	local lamp = Effects.makePart(CFrame.lookAt(ground + v3(0, 0.3, 7), ground + v3(0, 8, -1)), Vector3.one)
	self.below = new("SpotLight", { Color = self.tone, Brightness = 0, Range = 34, Angle = 85 }, lamp)
	lamp.Parent = self.folder
end

local function setRim(self, share)
	self.glow = share
	local clear = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 1 - 0.1 * share), NumberSequenceKeypoint.new(1, 1 - 0.6 * share) })
	for _, beam in self.rim do beam.Transparency = clear end
	self.below.Brightness = 3.2 * share
end

-- Three thin discs behind one another. The first one is black. The others look out on one side only, as an edge of light, and rays
-- come from there. A round part has only about 20 corners, and a thin edge would show them: so there are four of each in the same place,
-- every one turned a little further.
local function newEclipse(self)
	local eclipse = { discs = {}, parts = {} }
	for i, info in { { Color3.new(), 0 }, { Color3.fromRGB(255, 214, 176), 0.028 }, { Color3.fromRGB(232, 38, 58), 0.075 } } do
		for n = 0, 3 do
			local disc = new("Part", {
				Name = "Eclipse", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Color = i == 1 and info[1] or Effects.neon(info[1]), CastShadow = false,
				Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, Size = v3(0.4, 1, 1), CFrame = self.scene.BELOW,
			}, self.folder)
			table.insert(eclipse.discs, { part = disc, aside = info[2], behind = 1.5 * (i - 1), turn = CFrame.Angles(rad(4.5 * n), 0, 0) })
		end
	end
	local holder = Effects.makePart(self.scene.BELOW, Vector3.one)
	holder.Parent = self.folder
	eclipse.holder, eclipse.rays = holder, {}
	for i, info in { { -58, 1.5, 0.1 }, { -30, 2.3, 0.16 }, { -9, 1.8, 0.09 }, { 6, 2.8, 0.2 }, { 27, 1.9, 0.12 }, { 52, 2.4, 0.13 } } do -- degrees from the lit side, how long, how wide
		local beam = new("Beam", { Texture = Images.glow, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0, FaceCamera = true, Segments = 6, LightInfluence = 0, LightEmission = 0.7, Brightness = 1.3, Color = ColorSequence.new(Color3.fromRGB(255, 120, 104), Color3.fromRGB(196, 22, 54)), Transparency = NumberSequence.new(0.45) }, holder)
		beam.Attachment0, beam.Attachment1 = hook(holder, Vector3.zero), hook(holder, Vector3.zero)
		eclipse.rays[i] = { beam = beam, angle = rad(info[1]), long = info[2], wide = info[3] }
	end
	local soft = new("Beam", { Texture = Images.glow, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0, FaceCamera = true, Segments = 1, LightInfluence = 0, LightEmission = 0.6, Brightness = 1, Color = ColorSequence.new(Color3.fromRGB(214, 30, 54)), Transparency = NumberSequence.new(0.35) }, holder)
	soft.Attachment0, soft.Attachment1 = hook(holder, Vector3.zero), hook(holder, Vector3.zero)
	eclipse.soft, eclipse.embers = soft, {}
	local way = BEHIND.way
	local right = way:Cross(up).Unit
	for i = 1, EMBERS do
		local angle = BEHIND.lit + rad(124 * (i - 1) / (EMBERS - 1) - 62)
		local ember = newStar(self, (way + (right * math.cos(angle) + right:Cross(way) * math.sin(angle)) * BEHIND.wide).Unit)
		ember.streak.Color, ember.thick = ColorSequence.new(Color3.fromRGB(255, 226, 196), Color3.fromRGB(232, 38, 58)), 1.8
		eclipse.embers[i] = ember
	end
	return eclipse
end

-- Rain, or sparks that rise. They are always around whoever looks: what leaves that room on one side comes back on the other one. In
-- a film with a sky of its own there are none.
local function newWeather(self)
	local holder = Effects.makePart(CFrame.new(self.center), Vector3.one)
	holder.Parent = self.folder
	local drops = {}
	for i = 1, UIKit.onPhone() and DROPS / 2 or DROPS do
		local drop = { start = v3(random:NextNumber(), random:NextNumber(), random:NextNumber()) * AIR, speed = random:NextNumber(0.8, 1.2) }
		drop.beam = new("Beam", { Texture = Images.glow, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0, FaceCamera = true, Segments = 1, Enabled = false, LightInfluence = 0, LightEmission = 0.6 }, holder)
		drop.head, drop.tail = hook(holder, Vector3.zero), hook(holder, Vector3.zero)
		drop.beam.Attachment0, drop.beam.Attachment1 = drop.head, drop.tail
		drops[i] = drop
	end
	local falls, off = false, nil
	off = CameraRig.watch(function()
		if not holder.Parent then return off() end
		local weather, there = self.weather, self.scene.folder
		local before = falls
		falls = weather ~= nil and self.thick > 0.02 and not there:FindFirstChild("Night") and not there:FindFirstChild("Dusk")
		if not falls then
			for _, drop in before and drops or {} do drop.beam.Enabled = false end
			return
		end
		local eye, time, along = workspace.CurrentCamera.CFrame.Position, os.clock(), weather.way.Unit * weather.long / 2
		for _, drop in drops do
			local place = drop.start + weather.way * drop.speed * time - eye
			place = v3(place.X % AIR.X, place.Y % AIR.Y, place.Z % AIR.Z) - AIR / 2
			drop.beam.Enabled = place.Magnitude > NEAREST
			drop.head.Position, drop.tail.Position = eye + place + along - self.center, eye + place - along - self.center
		end
	end)
	return drops
end

function GuardianSky:_rain(thick)
	self.thick = thick
	local weather = self.weather
	if not weather then return end
	local color, clear = ColorSequence.new(weather.color), NumberSequence.new(1 - (1 - weather.clear) * thick)
	for _, drop in self.drops do drop.beam.Color, drop.beam.Transparency, drop.beam.Width0, drop.beam.Width1 = color, clear, weather.wide, weather.wide end
end

-- Hangs it into the sky as it is seen from an eye. place: one of the three above. aside: how far it still is from there, in its own
-- widths. bright: how much light comes out behind it, from 0 to 1.
function GuardianSky:_hang(eye, place, aside, bright)
	local eclipse, way, r = self.eclipse, place.way, HEAVEN * place.wide
	local right = way:Cross(up).Unit
	local over = right:Cross(way)
	local middle = eye + way * HEAVEN + (over * 0.55 - right) * aside * 2 * r
	local function toward(angle) return right * math.cos(angle) + over * math.sin(angle) end
	for _, disc in eclipse.discs do
		disc.part.Size = v3(0.4, 2 * r, 2 * r)
		disc.part.CFrame = CFrame.fromMatrix(middle + way * disc.behind + toward(place.lit) * r * disc.aside * bright, way, over) * disc.turn
	end
	eclipse.holder.CFrame = CFrame.new(middle + way * 6)
	for _, ray in eclipse.rays do
		local out = toward(place.lit + ray.angle)
		ray.beam.Attachment0.Position, ray.beam.Attachment1.Position = out * r * 0.55, out * r * (1 + (ray.long - 1) * bright)
		ray.beam.Width0, ray.beam.Width1 = r * ray.wide * bright * 1.3, r * ray.wide * bright * 2.2
		ray.beam.Enabled = bright > 0.02
	end
	local soft, out = eclipse.soft, toward(place.lit)
	soft.Attachment0.Position, soft.Attachment1.Position = out * r * -0.2, out * r * 1.9
	soft.Width0, soft.Width1, soft.Enabled = r * 2.3 * bright, r * 2.3 * bright, bright > 0.02
end

-- The colours of a sky from the top down, and how much they hide of the real one
function GuardianSky.rows(...)
	local rows = {}
	for i, row in { ... } do rows[i] = { Color3.fromRGB(row[1], row[2], row[3]), row[4] or 1 } end
	return rows
end

-- looks: how the light is at different times of the battle, by name:
--   sky                  a colour for each of ANGLES, and how much the curtains hide of the real sky there (see GuardianSky.rows)
--   light, sun, always   see World.gloom
--   rim                  how much light comes up from under the edge of the stage
--   gate, pool           how much is left of the picture in the gate and of the pool of light on the floor
--   key, warmth          the lamp beside the camera: how bright it is, as a share of what it usually is, and its colour
--   back                 how much of what stands around the stage goes into the dark (see StageLight:backdrop), if it isn't a quarter
--   edge                 the lamps that draw edges on everybody: { color, brightness }
--   weather              rain or sparks: { color =, way = studs a second, long = and wide = in studs, clear = how clear they are }
--   clouds               true: from now on there are banks of clouds in it
--   free                 true: it is the sky without the guardian, and everything has its own colours
--   mood                 see ScreenFx.rest
-- starry: whether its sky has stars and the black planet
function GuardianSky.new(scene, unit, looks, starry)
	local center = scene.CENTER
	local self = setmetatable({ scene = scene, center = center, looks = looks, tone = unit.def.look.glow, stars = {}, curtains = {}, glow = 0, thick = 0 }, GuardianSky)
	self.folder = new("Folder", { Name = "GuardianSky" }, scene.folder)
	local wide, heights = 2 * FAR * math.tan(math.pi / SIDES), {}
	for i, angle in ANGLES do heights[i] = rise(angle) end
	for i = 0, SIDES - 1 do
		local out = CFrame.Angles(0, 2 * math.pi * i / SIDES, 0).LookVector * FAR
		self.curtains[i + 1] = Skies.pile(self.folder, CFrame.lookAt(center + out, center), wide, heights)
	end
	self.lid = curtain(self, CFrame.lookAt(center + up * heights[1], center, Vector3.zAxis), FAR * 2.1, FAR * 2.1, 10)
	local rows = {}
	for i in ANGLES do rows[i] = { Color3.new(), 0 } end
	self:_paint(rows)
	self.dome = Effects.makePart(CFrame.new(center + up * 6), Vector3.one)
	self.dome.Parent = self.folder
	if starry then
		for i, way in spread(STARS) do
			self.stars[i] = newStar(self, way)
			shine(self.stars[i], 0)
		end
		self.eclipse = newEclipse(self)
		Warmup.beams({ Images.sparkle, Images.glow }, CFrame.new(center - up * 3), self.folder)
	end
	self.lamps, self.pictures = findLamps(scene), {}
	for _, thing in scene.arena:GetChildren() do -- the picture in the gate, and the pool of light on the floor
		if thing.Name ~= "Gateway" and thing.Name ~= "Pool" then continue end
		for _, label in thing:GetDescendants() do
			if label:IsA("ImageLabel") then table.insert(self.pictures, { label = label, name = thing.Name, color = label.ImageColor3, clear = label.ImageTransparency }) end
		end
	end
	footlights(self, unit.ground)
	self.drops = newWeather(self)
	return self
end

---- What happens to it

-- Lets the light of the day change to another look within some seconds.
function GuardianSky:turn(name, seconds)
	local look, from, glow, thick, turning = self.looks[name], self.rows, self.glow, self.thick, {}
	local stage = self.scene.light -- it has the pool of light on the floor, and changes it as well
	local full = stage.full
	self.look, self.turning = look, turning
	self.weather = look.weather or self.weather
	if look.clouds and not self.clouds then self.clouds = newClouds(self) end -- from then on they stay in every look
	if not self.away then self:_shade(true) end
	FilmKit.sky(self.scene, seconds)
	self:_tint(look, seconds)
	self.scene.arena:SetAttribute("Starless", not look.free or nil)
	local function set(t)
		if self.turning ~= turning then return end
		local rows = {}
		for i, row in look.sky do rows[i] = { from[i][1]:Lerp(row[1], t), from[i][2] + (row[2] - from[i][2]) * t } end
		self:_paint(rows)
		self:_rain(thick + ((look.weather and 1 or 0) - thick) * t)
		setRim(self, glow + (look.rim - glow) * t)
		stage:ebb(full + (look.pool - full) * t)
	end
	if seconds > 0 then task.spawn(Effects.animate, seconds, set) else set(1) end
end

-- What it does to the light on everybody. on: whether that is there
function GuardianSky:_shade(on)
	local look = self.look
	self.scene.gloom = on and self or nil
	if on then World.gloom(look.light, look.sun, look.always) else World.gloom(nil) end
	self:_edge(on and look.edge or nil)
end

-- A film has a sky and a light of its own, and maybe a place far above the stage: nothing of this one may be there then. It comes
-- back with the first picture after the film (see FilmKit.sky).
function GuardianSky:yield(on)
	if not self.look or on == (self.away or false) then return end
	self.away, self.folder.Parent = on, not on and self.scene.folder or nil
	self:_shade(not on)
end

-- The lamps that draw edges on everybody take a colour. nil: their own again.
function GuardianSky:_edge(edge)
	for _, pair in self.scene.arena.EdgeLights:GetChildren() do
		for i, lamp in pair:GetChildren() do
			local light = lamp.SpotLight
			self.edges = self.edges or {}
			local old = self.edges[light] or { light.Color, light.Brightness }
			self.edges[light] = old
			light.Color, light.Brightness = edge and edge[1] or old[1], edge and edge[2] * (i == 1 and 1.4 or 0.6) or old[2]
		end
	end
end

-- The picture in the gate and the pool of light on the floor get the guardian's colour, or their own again.
function GuardianSky:_tint(look, seconds)
	for _, picture in self.pictures do
		local goal = { ImageColor3 = look.free and picture.color or self.tone }
		if picture.name == "Gateway" then goal.ImageTransparency = 1 - (1 - picture.clear) * look.gate end
		Effects.tween(picture.label, seconds, goal)
	end
end

-- Runs through the lamps, one after the other, from the heroes to the enemies or back. color: what they get, nil puts them out.
GuardianSky.GOLD = GOLD -- what they have without a guardian
function GuardianSky:light(color, seconds, back)
	local count = #self.lamps
	for i, lamp in self.lamps do task.delay(seconds * (back and count - i or i - 1) / count, lamp.set, color) end
end

-- The star that is seen in the direction of a place.
function GuardianSky:nearest(place)
	local eye, found, most = workspace.CurrentCamera.CFrame.Position, nil, -1
	for _, star in self.stars do
		local near = (self.dome.Position + star.place - eye).Unit:Dot((place - eye).Unit)
		if near > most then found, most = star, near end
	end
	return found
end

-- All stars get light or lose it, one after the other: those at the edges of the picture first. share: how bright they are then,
-- except: one that stays as it is
function GuardianSky:kindle(share, seconds, except)
	local view, order, turning = workspace.CurrentCamera.CFrame, {}, {}
	self.kindling = turning
	for i, star in self.stars do order[i] = { star = star, from = star.lit, near = (self.center + star.place - view.Position).Unit:Dot(view.LookVector) } end
	table.sort(order, function(a, b) return a.near < b.near end)
	local SOFT = 0.22 -- the part of the time that one of them takes
	task.spawn(Effects.animate, seconds, function(t)
		if self.kindling ~= turning then return end
		for i, one in order do
			local done = math.clamp((t - (1 - SOFT) * (i - 1) / #order) / SOFT, 0, 1)
			if done > 0 and one.done ~= done and one.star ~= except then
				one.done = done
				shine(one.star, one.from + (share - one.from) * done + (one.from > share and 0.7 * math.sin(math.pi * done) * one.from or 0)) -- it flares up once more
			end
		end
	end)
end

-- A star on its way from the sky to a place in the world: how far its head and its tail are, from 0 to 1. bend: how far upwards the
-- way is bent. It flies through the picture evenly: what is far away would hardly move, and be past at once when it is close.
function GuardianSky:_fly(star, target, head, tail, bend)
	local eye = workspace.CurrentCamera.CFrame.Position
	local base, way = self.dome.Position - eye, target - eye
	local from, near = base + star.place, way.Magnitude
	local far = from.Magnitude
	for hook, share in { [star.head] = head, [star.tail] = tail } do
		local out = from.Unit:Lerp(way.Unit, share).Unit + up * bend * math.sin(math.pi * share)
		hook.Position = out.Unit * far ^ (1 - share) * near ^ share - base
	end
	local thick = star.thick or 1
	star.streak.Width0, star.streak.Width1 = (star.head.Position + base).Magnitude * 0.011 * thick, (star.tail.Position + base).Magnitude * 0.005 * thick
	star.point.Enabled, star.streak.Enabled = false, true
end

-- One star comes down to a place within some seconds, and is gone from the sky. where: a function that returns the place
function GuardianSky:take(star, where, seconds)
	task.spawn(Effects.animate, seconds, function(t)
		if t < 1 then self:_fly(star, where(), math.min(1, t * 1.3) ^ 1.8, math.max(0, t * 1.3 - 0.3) ^ 1.8, 0) else shine(star, 0) end
	end)
end

-- The stars leave the sky as thin streaks and vanish in a place, or come out of it and find back to the sky. During the eclipse the
-- light behind the black planet does the same. where: a function that returns the place. info: out (whether they come out), share (how
-- bright they are up there then), each (seconds that one flies), bend (how far upwards their way is bent)
function GuardianSky:stream(where, seconds, info)
	local turning, order, covered = {}, table.clone(self.stars), self.covered
	self.kindling = turning
	if covered then table.move(self.eclipse.embers, 1, EMBERS, #order + 1, order) end
	random:Shuffle(order)
	local each, bend, share = info.each or 0.4, info.bend or 0, info.share or 1
	local starts = {}
	for i, star in order do starts[star] = (seconds - each) * ((i - 1) / #order) ^ (info.out and 1.3 or 0.8) end
	task.spawn(Effects.animate, seconds, function(t)
		if covered and self.covered then self:rise(info.out and math.min(1, t * 1.6) + 0.4 * math.sin(math.pi * t) or 1 - ease(t)) end
		if self.kindling ~= turning then return end
		local target = where()
		for star, start in starts do
			local time = (t * seconds - start) / each
			if time <= 0 then continue end
			local head, tail = math.min(1, time * 1.35), math.max(0, time * 1.35 - 0.35)
			if info.out then head, tail = 1 - head ^ 0.7, 1 - tail ^ 0.7 else head, tail = head ^ 2.2, tail ^ 1.6 end
			if time >= 1 then
				starts[star] = nil
				shine(star, info.out and not star.thick and share or 0)
				continue
			end
			self:_fly(star, target, head, tail, bend)
		end
	end)
end

-- What shines out of something for a moment: a light that goes along with it. where: a function that returns its place. Returns the
-- function that puts it out within some seconds.
function GuardianSky.carry(where, color, size)
	local part = Effects.makePart(CFrame.new(where()), Vector3.one)
	local halo = Effects.halo(part, size, { { 1, color, 0.2 }, { 0.5, color:Lerp(WHITE, 0.6), 0 }, { 0.24, WHITE, 0 } }, 1.4)
	local light = new("PointLight", { Color = color:Lerp(WHITE, 0.4), Brightness = 2.4, Range = 22 }, part)
	local off = CameraRig.watch(function() part.Position = where() end)
	return function(seconds)
		Effects.tween(halo, seconds, { Size = UDim2.new() }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Effects.tween(light, seconds, { Brightness = 0 })
		task.delay(seconds + 0.05, function()
			off()
			part:Destroy()
		end)
	end
end

-- The black planet moves before the large one of the sky, and light breaks out behind it.
function GuardianSky:cover(seconds)
	local eye = workspace.CurrentCamera.CFrame.Position
	Effects.animate(seconds, function(t) self:_hang(eye, PLANET, 1.25 * (1 - ease(t)), 0) end)
	task.spawn(Effects.animate, 0.35, function(t) self:_hang(eye, PLANET, 0, 1 + 0.5 * math.sin(math.pi * t) - (1 - t) ^ 2) end)
	self.covered = true
	CameraRig.atCut(function() self:_hang(self.center + up * 5, BESIDE, 0, 1) end)
end

-- It stands behind the ruins like a black sun that rises. bright: see _hang
function GuardianSky:rise(bright)
	if self.covered then self:_hang(self.center + up * 5, BEHIND, 0, bright) end
end

-- It is gone, and the planet shines again as soon as the sky is clear. This belongs to a cut.
function GuardianSky:uncover()
	if not self.covered then return end
	self.covered = false
	for _, disc in self.eclipse.discs do disc.part.CFrame = self.scene.BELOW end
	self.eclipse.holder.CFrame = self.scene.BELOW
end

return GuardianSky
