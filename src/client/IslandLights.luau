-- The island turns into lights and comes back, for the film of a rebirth. From its edge to its middle every piece melts from the
-- top to the foot with a glowing edge, what was in it flies in a bow into the star above the fountain, and the lawn rolls up
-- behind it all. On the way back lights fly out of the star, and where they land everything grows again.
-- The pieces of the map aren't changed: they are only clear meanwhile, on this screen.
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

local Images = require(game:GetService("ReplicatedStorage").Shared.Data.Images)
local Client = script.Parent
local Effects = require(Client.Effects)
local Fountain = require(Client.Fountain)
local UIKit = require(Client.UIKit)

local IslandLights = {}
IslandLights.__index = IslandLights

local new, rgb, v3 = UIKit.new, Color3.fromRGB, Vector3.new
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local GOLD, STARLIGHT = UIKit.GOLD, rgb(190, 225, 255)
local LEVEL, UP = v3(1, 0, 1), Vector3.yAxis
local LYING, STANDING = CFrame.Angles(math.pi / 2, 0, 0), CFrame.Angles(0, 0, math.pi / 2) -- a picture on the ground, and a cylinder

local COLORS = { -- of the light in the pieces, by their name or that of the model they are in. The others are STARLIGHT
	BlossomTree = rgb(255, 160, 208), TownHouse = rgb(255, 196, 150), Castle = rgb(255, 226, 170), StarGate = GOLD, StarLamp = GOLD,
	Crystals = rgb(140, 235, 240), Planter = rgb(205, 180, 255), RuinedArch = rgb(200, 180, 255), Fountain = rgb(255, 210, 140),
}
local EDGE = 98 -- studs from the middle: here it begins, together with everything that is further out
local LARGE, FLAT = 5, 1 -- studs: smaller and lower pieces go without a shape of light
local MELT, GROW = 0.28, 0.4 -- seconds that a small piece takes to go, and to come back
local SLOWER = 0.006 -- and so much more for each stud of its height
local LEAD = 0.25 -- so many seconds earlier its shape is there, a bit smaller and hidden in it, because new things are drawn late
local RIM, HIGHER, INSIDE = 0.5, 0.018, 0.955 -- studs that the light stands out at the top of what melts, and so much more for each stud of its height; its width
local FLY, LAND = 1.25, 0.7 -- seconds that a light flies to the star at most, and back
local LIGHTS, FEWER = 170, 90 -- how many can be in the air at once, and on a phone
local MANY = 2.6 -- times as many fly in all
local SPIN, SPINS = 3.6, 1.7 -- how far they circle around the star on their way to it, in radians, and on the way back
local BEHIND = 11 -- studs that the edge of the lawn is behind the pieces which go
local CURB = 62 -- studs: where the lawn begins. Without it, all that would be left of the rock are blades of grass around the plaza
local FOREGROUND = 30 -- studs from the middle towards the cameras: no masts are there in the film, they would be in the middle of the picture
local CLOSE, FAR = 12, 62 -- studs before the camera: no light flies closer than the first, and up to the second they are thinner
local DISCS = { Meadow = true, Plaza = true, StarFloor = true } -- the ground, one on the other. They lie, so their Size.X is how thick they are
local WET = { Water = true, WaterLow = true, WaterHigh = true } -- nothing that melts or grows

local random = Random.new()

---- What there is

local FADES, SWITCHES = { "BasePart", "Decal" }, { "Beam", "Light", "ParticleEmitter", "BillboardGui", "SurfaceGui", "Highlight" }
local function isOne(thing, classes)
	for _, class in classes do
		if thing:IsA(class) then return true end
	end
	return false
end

-- Everything in some folders that can be seen, apart from the star of the fountain and its rings. Each is { thing, out (how
-- far it is from the middle), clear (how clear it is, or nil if it is switched on and off), with (what else is on this part) }.
-- Signs that one reads go into a list of their own.
local function find(holders, signs)
	local list, parts = {}, {}
	for _, holder in holders do
		for _, thing in holder:GetDescendants() do
			local fades = isOne(thing, FADES)
			if fades and thing.Transparency >= 1 or not fades and not (isOne(thing, SWITCHES) and thing.Enabled) then continue end
			local part = thing:IsA("BasePart") and thing or thing:FindFirstAncestorWhichIsA("BasePart")
			if part and (part.Position - Fountain.heart).Magnitude < 1 then continue end
			local piece = { thing = thing, out = part and math.min(EDGE, (part.Position * LEVEL).Magnitude) or 0, clear = fades and thing.LocalTransparencyModifier or nil, with = {} }
			if part == thing then parts[part] = piece end
			local reads = signs and thing:IsA("BillboardGui") and thing:FindFirstChildWhichIsA("TextLabel", true)
			table.insert(reads and signs or parts[part] and part ~= thing and parts[part].with or list, piece)
		end
	end
	return list
end

-- Shows or hides a piece, and what is on it goes along.
local function setSeen(piece, seen)
	piece.gone = not seen
	if piece.clear then piece.thing.LocalTransparencyModifier = seen and piece.clear or 1 else piece.thing.Enabled = seen end
	for _, other in piece.with do setSeen(other, seen) end
end

-- The axis of a part that points up or down the most, how long it is that way, and 1 if it points up or -1.
local function standing(part)
	local axis, height, best = UP, 0, 0
	for _, way in { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis } do
		local y = part.CFrame:VectorToWorldSpace(way).Y
		if math.abs(y) > math.abs(best) + 0.01 then axis, height, best = way, part.Size:Dot(way), y end
	end
	return axis, height, math.sign(best)
end

-- Finds the island. What is far away, signs, and everybody who lives there are gone at once, so do this while nobody sees it.
function IslandLights.new()
	local self = setmetatable({ shapes = {}, free = {}, air = {}, arrived = 0 }, IslandLights)
	local map = workspace.Map
	local function present(holder, names, list)
		for _, name in names do table.insert(list, holder:FindFirstChild(name)) end
		return list
	end
	local everybody = present(workspace, { "Walkers", "Townsfolk", "Cranes" }, CollectionService:GetTagged("Encounter"))
	self.asleep = find(present(workspace.Pennants, { "Folk" }, everybody))
	self.pieces = find(present(workspace, { "Paving", "Garlands", "Pennants", "Petals" }, present(map, { "Ground", "City", "Garden", "Fountain", "BrokenShore" }, {})), self.asleep)
	local castle = map.City:FindFirstChild("Castle")
	for i = #self.pieces, 1, -1 do
		local thing = self.pieces[i].thing
		local part = thing:IsA("BasePart") and thing or thing:FindFirstAncestorWhichIsA("BasePart")
		local hangs = thing:IsDescendantOf(workspace.Garlands) or thing:IsDescendantOf(workspace.Pennants)
		if hangs and part and part.Position.Z > FOREGROUND then
			table.insert(self.asleep, table.remove(self.pieces, i))
		elseif castle and part and thing:IsDescendantOf(workspace.Pennants) and (part.Position - castle.Position).Magnitude < 40 and part.Position.Y > castle.Position.Y + 12 then
			self.pieces[i].out, self.pieces[i].flies = (castle.Position * LEVEL).Magnitude + 0.5, true -- a flag on its roofs doesn't stay in the air without them
		end
	end
	table.sort(self.pieces, function(a, b) return a.out > b.out end)
	self.folder = new("Folder", { Name = "IslandLights" }, workspace)
	self.ground, self.weight, self.count = {}, 0, UIKit.onPhone() and FEWER or LIGHTS
	for _, piece in self.pieces do
		local part = piece.thing
		piece.color = COLORS[part.Name] or COLORS[part.Parent.Name] or STARLIGHT
		-- Water and little things wait for the basin and the walls they belong to. What lies on the ground comes with it
		piece.late = (part.Parent == map.Ground or part:IsDescendantOf(workspace.Paving)) and 0 or piece.flies and GROW + 0.25 or GROW
		if part.Parent == map.Ground and (DISCS[part.Name] or part.Name == "IslandBase") then
			self.ground[part.Name] = piece
		elseif piece.out >= EDGE then
			setSeen(piece, false)
		elseif part:IsA("BasePart") and part.Size.Magnitude > LARGE and select(2, standing(part)) > FLAT and not (piece.flies or WET[part.Name] or part:IsDescendantOf(map.Ground) or part.Parent.Name == "Paving") then
			piece.large = math.clamp(part.Size.Y / 8, 0.5, 5)
			self.weight += piece.large
		end
	end
	for _, piece in self.asleep do setSeen(piece, false) end
	for _ = 1, self.count do
		local size = random:NextNumber(0.45, 0.95)
		local ball = new("Part", {
			Name = "Light", Shape = Enum.PartType.Ball, Size = Vector3.one * size, Material = Enum.Material.Neon, Anchored = true, CanCollide = false,
			CanTouch = false, CanQuery = false, CastShadow = false, Transparency = 1, CFrame = CFrame.new(Fountain.heart),
		}, self.folder)
		local trail = new("Trail", {
			Attachment0 = new("Attachment", { Position = UP * size * 0.42 }, ball), Attachment1 = new("Attachment", { Position = UP * size * -0.42 }, ball),
			FaceCamera = true, Lifetime = 0.42, MinLength = 0.1, LightEmission = 0.5, LightInfluence = 0, Brightness = 1.4, Enabled = false,
			Transparency = NumberSequence.new(0.1, 1),
		}, ball)
		table.insert(self.free, { ball = ball, trail = trail, size = size })
	end
	return self
end

---- Its lights

-- Where a light is between a place and the star: s goes from 0, there, to 1. First it rises, then it circles inwards.
local function bow(place, s, spin)
	local heart = Fountain.heart
	local away = (place - heart) * LEVEL
	local inwards = s ^ 1.6
	local flat = CFrame.Angles(0, spin * s ^ 1.4, 0):VectorToWorldSpace(away) * (1 - inwards)
	local height = place.Y + (heart.Y - place.Y) * math.sin(s * math.pi / 2) + (5 + away.Magnitude * 0.1) * math.sin(math.pi * s)
	return CFrame.new(heart.X + flat.X, height, heart.Z + flat.Z)
end

-- Sends a light from a place to the star, or the other way round. If none is free, or it would fly past the camera, it counts as
-- one that has arrived.
function IslandLights:_send(place, color, began, seconds, back)
	local spin, view, depth = (back and SPINS or SPIN) * random:NextNumber(0.8, 1.15), workspace.CurrentCamera.CFrame, math.huge
	for s = 0, 0.8, 0.1 do depth = math.min(depth, -view:PointToObjectSpace(bow(place, s, spin).Position).Z) end
	local light = depth > CLOSE and table.remove(self.free)
	if not light then
		self.arrived += 1
		return
	end
	local thin = math.min(1, depth / FAR)
	light.place, light.began, light.seconds, light.back, light.spin, light.frames = place, began, seconds, back, spin, 0
	light.ball.Color, light.trail.Color = Effects.neon(color:Lerp(UIKit.WHITE, 0.25)), ColorSequence.new(color)
	light.ball.Size, light.trail.WidthScale = Vector3.one * light.size * thin, NumberSequence.new(thin, 0)
	table.insert(self.air, light)
end

function IslandLights:_fly(now)
	local balls, places = {}, {}
	for i = #self.air, 1, -1 do
		local light = self.air[i]
		local t = math.clamp((now - light.began) / light.seconds, 0, 1)
		table.insert(balls, light.ball)
		table.insert(places, bow(light.place, light.back and 1 - t or t, light.spin))
		light.frames += 1
		if light.frames == 2 then -- its tail begins where it is now, not where it was the last time
			light.trail:Clear()
			light.trail.Enabled, light.ball.Transparency = true, 0
		elseif t >= 1 then
			light.trail.Enabled, light.ball.Transparency = false, 1
			self.arrived += 1
			table.remove(self.air, i)
			table.insert(self.free, 1, light) -- the one that has rested longest is the next
		end
	end
	if #balls > 0 then workspace:BulkMoveTo(balls, places, Enum.BulkMoveMode.FireCFrameChanged) end
end

---- Its pieces

local LOOKS = { "SurfaceAppearance", "Decal", "DataModelMesh" } -- what belongs to the look of a part

-- What one sees of a piece while it melts, or comes out of the ground if it grows: a copy of it, and in that a shape of light.
function IslandLights:_shape(piece, begins, grows)
	local copy = piece.thing:Clone()
	for _, thing in copy:GetChildren() do
		if not isOne(thing, LOOKS) then thing:Destroy() end
	end
	copy.CanCollide, copy.CanTouch, copy.CanQuery, copy.CastShadow, copy.LocalTransparencyModifier = false, false, false, false, piece.clear
	local light = copy:Clone()
	light:ClearAllChildren()
	light.Name, light.Material, light.Color, light.Transparency, light.LocalTransparencyModifier = "Shape", Enum.Material.Neon, Effects.neon(piece.color), 0, 0
	if light:IsA("MeshPart") then light.TextureID = "" end
	local axis, height, way = standing(copy)
	local shape = {
		piece = piece, copy = copy, light = light, size = copy.Size, place = copy.CFrame, axis = axis, height = height, way = way,
		begins = begins, seconds = (grows and GROW or MELT) + SLOWER * height, grows = grows, sent = 0,
	}
	self:_stretch(shape, grows and 0 or INSIDE, 0, INSIDE)
	copy.Parent, light.Parent = self.folder, self.folder
	table.insert(self.shapes, shape)
	return shape
end

-- Makes a shape a share of its height tall. Its foot stays where it is. rim: how strongly its upper edge glows, up to 1, because
-- the light in it is taller. wide: a share of its width.
function IslandLights:_stretch(shape, share, rim, wide)
	local function put(part, tall, across)
		tall = math.max(0.02, tall)
		part.Size = shape.size * (Vector3.one * across + shape.axis * (tall - across))
		part.CFrame = shape.place * CFrame.new(shape.axis * shape.way * shape.height * (tall - 1) / 2)
	end
	put(shape.copy, share, wide)
	put(shape.light, share * INSIDE + rim * math.min(1, 0.25 + share) * (1 - INSIDE + RIM / shape.height + HIGHER), wide * INSIDE)
end

-- Somewhere in a piece, at a share of its height.
local function within(shape, share)
	local side = (Vector3.one - shape.axis) * shape.size * v3(random:NextNumber(-0.36, 0.36), random:NextNumber(-0.36, 0.36), random:NextNumber(-0.36, 0.36))
	return (shape.place * CFrame.new(side + shape.axis * shape.way * shape.height * (share - 0.5))).Position
end

function IslandLights:_melt(now)
	for i = #self.shapes, 1, -1 do
		local shape = self.shapes[i]
		local t = (now - shape.begins) / shape.seconds
		if t < 0 then continue end
		local piece = shape.piece
		if shape.grows then
			self:_stretch(shape, TweenService:GetValue(math.min(1, t), STYLE.Back, DIRECTION.Out), 1 - math.min(1, t) ^ 3, 1)
		else
			local gone = math.min(1, t) ^ 1.4
			if not piece.gone then setSeen(piece, false) end
			self:_stretch(shape, 1 - gone, math.min(1, t * 6), 1)
			while shape.sent < shape.lights and gone >= (shape.sent + 0.5) / shape.lights do
				self:_send(within(shape, 1 - gone), piece.color, now, FLY * random:NextNumber(0.82, 1))
				shape.sent += 1
			end
		end
		if t >= 1 then
			if shape.grows then setSeen(piece, true) end
			shape.copy:Destroy()
			shape.light:Destroy()
			table.remove(self.shapes, i)
		end
	end
end

---- Its lawn

-- How far the ground reaches from the middle; with nothing or less there is none. The rock below gets smaller with it, and its
-- edge glows. Without a number, it is the one of the map again.
function IslandLights:_roll(reach)
	if not reach then
		for name, part in self.rolled do
			part:Destroy()
			if self.ground[name] then setSeen(self.ground[name], true) end
		end
		self.rolled = nil
		return
	end
	if not self.rolled then
		self.rolled = { Rim = Effects.makePart(CFrame.new(), Vector3.one) }
		local rim = self.rolled.Rim
		rim.Shape, rim.Material, rim.Color, rim.Transparency = Enum.PartType.Cylinder, Enum.Material.Neon, Effects.neon(rgb(255, 224, 150)), 0
		for name, piece in self.ground do self.rolled[name] = piece.thing:Clone() end
		for _, part in self.rolled do part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false end
		for _, piece in self.ground do setSeen(piece, false) end
	end
	for _, part in self.rolled do part.Parent = reach > 0 and self.folder or nil end
	if reach <= 0 then return end
	local meadow = self.ground.Meadow.thing
	local top, whole = meadow.Position.Y + meadow.Size.X / 2, meadow.Size.Y / 2
	for name, piece in self.ground do
		local part = piece.thing
		if DISCS[name] then
			local wide = math.min(part.Size.Y, 2 * reach)
			self.rolled[name].Size = v3(part.Size.X, wide, wide)
			if part.Size.Y > reach * 2 then top = math.max(top, part.Position.Y + part.Size.X / 2) end
		else
			if reach < CURB then self.rolled[name].Parent = nil end
			local share = math.min(1, reach / whole)
			self.rolled[name].Size, self.rolled[name].CFrame = part.Size * share, part.CFrame * CFrame.new(0, part.Size.Y * (1 - share) / 2, 0)
		end
	end
	self.rolled.Rim.Size = v3(0.6, 2 * reach + 1.4, 2 * reach + 1.4)
	self.rolled.Rim.CFrame = CFrame.new(0, top - 0.38, 0) * STANDING
end

-- Pieces that go or come without a shape of light.
local function isPlain(self, piece) return not piece.large and self.ground[piece.thing.Name] ~= piece end

---- All of it

-- The island turns into lights within some seconds. arrives(share) runs whenever some of them have come to the star. Waits
-- until the last one has.
function IslandLights:leave(seconds, arrives)
	local whole = self.count * MANY -- lights in all
	local each = whole / self.weight -- and for a piece of weight 1
	local ahead, behind, before = 1, 1, 0 -- the next piece that gets a shape, and the next that goes
	local long = seconds + MELT + 0.15 + FLY
	Effects.animate(long, function(t)
		local now = t * long
		local function goes(piece) return (1 - piece.out / EDGE) * seconds end
		while self.pieces[ahead] and goes(self.pieces[ahead]) <= now + LEAD do
			local piece = self.pieces[ahead]
			if piece.large then
				local shape = self:_shape(piece, goes(piece), false)
				shape.lights = math.max(1, math.floor(each * piece.large + random:NextNumber()))
			end
			ahead += 1
		end
		while self.pieces[behind] and goes(self.pieces[behind]) <= now do
			local piece = self.pieces[behind]
			if isPlain(self, piece) and not piece.gone then setSeen(piece, false) end
			behind += 1
		end
		self:_melt(now)
		self:_fly(now)
		if self.arrived > before then
			before = self.arrived
			arrives(math.min(1, before / whole))
		end
		local reach = EDGE * (1 - now / seconds) + BEHIND
		if reach < EDGE then self:_roll(reach) end
	end)
	arrives(1)
end

-- And it comes back out of the star: a ring of light runs outwards, and everything grows behind it.
function IslandLights:come(seconds)
	local ring, pictures = Effects.picture(CFrame.new(Fountain.surface + UP * 0.4) * LYING, 1, Images.ring, GOLD, 3)
	local long = LEAD + seconds + GROW + 0.45 -- until the tower far outside has grown, too
	local sent, ahead, behind = 1, 1, 1
	local function comes(piece) return LEAD + piece.out / EDGE * seconds + (piece.large and 0 or piece.late) end
	local list = table.clone(self.pieces)
	table.sort(list, function(a, b) return comes(a) < comes(b) end)
	Effects.animate(long, function(t)
		local now = t * long
		while list[sent] and comes(list[sent]) - math.min(LAND, comes(list[sent])) <= now do
			local piece = list[sent]
			if piece.large then
				local wide = piece.thing.Size.Magnitude * 0.25
				for _ = 1, math.ceil(piece.large) do
					local place = piece.thing.Position * LEVEL + UP * Fountain.surface.Y + v3(random:NextNumber(-wide, wide), 0, random:NextNumber(-wide, wide))
					self:_send(place, piece.color, now, math.max(0.1, comes(piece) - now) * random:NextNumber(0.85, 1.1), true)
				end
			end
			sent += 1
		end
		while list[ahead] and comes(list[ahead]) <= now + LEAD do
			local piece = list[ahead]
			if piece.large then self:_shape(piece, comes(piece), true) end
			ahead += 1
		end
		while list[behind] and comes(list[behind]) <= now do
			local piece = list[behind]
			if isPlain(self, piece) then setSeen(piece, true) end
			behind += 1
		end
		self:_melt(now)
		self:_fly(now)
		local reach = EDGE * math.max(0, now - LEAD / 2) / seconds + BEHIND * math.min(1, now / LEAD)
		if reach < EDGE then
			self:_roll(reach)
		elseif self.rolled then
			self:_roll()
		end
		ring.Size = v3(1, 1, 0) * reach * 2.25 + v3(0, 0, 0.05)
		for _, picture in pictures do picture.ImageTransparency = math.clamp((reach / EDGE - 0.55) / 0.5, 0, 1) end
	end)
	ring:Destroy()
end

-- Everything is as it was before, whatever was going on.
function IslandLights:destroy()
	if self.rolled then self:_roll() end
	for _, list in { self.pieces, self.asleep } do
		for _, piece in list do setSeen(piece, true) end
	end
	self.folder:Destroy()
end

return IslandLights
