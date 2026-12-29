-- The dead moon that Celeste breaks: a hollow ball of 60 pieces of stone that fit together, and what they are broken from still
-- glows. Cracks run over it, light comes out, and it flies apart. It exists only on this player's screen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Effects = require(script.Parent.Effects)
local Pieces = ReplicatedStorage.Shared.Models.Moon -- one stud across, around the origin

local DeadMoon = {}
DeadMoon.__index = DeadMoon

local v3 = Vector3.new
local WHITE = Color3.new(1, 1, 1)
local DEAD, LIT, BURNT = 1.1, 1.5, 1.4 -- how much its pieces glow: at first, when light comes out of the cracks, and in the air
local CRUMBS = { { 0.28, 0.46 }, { 0.1, 0.2 } } -- smaller pieces that fly along with every piece: how big they are, from and to
local BROKEN = 0.6 -- the pieces break once more when it flies apart: how big they are then
local INSIDE, BELOW = 0.64, 0.955 -- how wide the light in it is: behind the shell, and right below its surface, where cracks let it out
local RUN, SPAN = 0.25, 1.35 -- the seconds in which the cracks run from the arrow to the edge of what one sees of it, and that way as an angle
local FAST, WHOLE = 7.5, 0.32 -- how quickly the pieces lose their speed, and the seconds before the first of them becomes a star
local SHRINK = 0.13 -- seconds that it needs for that
local CLEAR = 6 -- studs around somebody among the pieces that stay free
local NEAREST = 50 -- how far from the camera they stay
local SHINING = 1.9 -- how much a whole one glows when it shines again
local HALO = { { 1, 0.62 }, { 0.62, 0.45 } } -- the light around it then, from the outside to the inside: how wide, how clear
local random = Random.new()
local function between(low, high) return random:NextNumber(low, high) end

-- center: its middle, size: how many studs it is across, color: of the light in it. whole: one that nobody breaks (see shine).
function DeadMoon.new(center, size, color, parent, whole)
	local self = setmetatable({ center = center, size = size, color = color, model = Instance.new("Model"), pieces = {}, veins = {}, parts = {}, places = {} }, DeadMoon)
	local function add(form, share, crumb)
		local part = form:Clone()
		part.Size *= size * share
		part.CFrame = CFrame.new(center + form.Position * size * (crumb and 0.8 or 1))
		part.Parent = self.model
		table.insert(self.pieces, {
			part = part, surface = part:FindFirstChildOfClass("SurfaceAppearance"), glow = DEAD, full = part.Size, crumb = crumb,
			rest = part.CFrame, way = form.Position.Unit, axis = random:NextUnitVector(), spin = between(0.5, 1.4), far = between(0.45, 1.15), veins = {},
		})
		table.insert(self.parts, part)
	end
	for _, form in Pieces:GetChildren() do
		add(form, 1)
		for _, share in whole and {} or CRUMBS do add(form, between(share[1], share[2]), true) end
	end
	for _, piece in self.pieces do piece.surface.EmissiveStrength = DEAD end
	if whole then
		self.model.Parent = parent
		return self
	end
	-- What is left of its light. It can only be seen through the cracks
	self.core = Effects.makePart(CFrame.new(center), Vector3.one * size * INSIDE)
	self.core.Shape, self.core.Material, self.core.Color, self.core.Transparency = Enum.PartType.Ball, Enum.Material.Neon, color, 0
	self.core.Parent = parent
	self.model.Parent = parent
	return self
end

function DeadMoon:destroy()
	self.model:Destroy()
	self.core:Destroy()
end

-- A whole one shines again: light falls on the side that one sees from a place, and a soft glow opens around it.
function DeadMoon:shine(eye, seconds)
	local way = (eye - self.center).Unit
	local lamp, back = Effects.makePart(CFrame.new(self.center + (way + v3(-0.3, 0.45, 0)) * self.size * 0.95), Vector3.one), Effects.makePart(CFrame.new(self.center - way * self.size * 0.5), Vector3.one)
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range = self.color:Lerp(WHITE, 0.75), 0, 60
	light.Parent = lamp
	Effects.tween(light, seconds, { Brightness = 2.4 })
	for _, piece in self.pieces do Effects.tween(piece.surface, seconds, { EmissiveStrength = SHINING }) end
	local layers = {}
	for i, layer in HALO do layers[i] = { layer[1], self.color:Lerp(WHITE, 0.3 * i), 1 } end
	local halo = Effects.halo(back, self.size * 3.4, layers, 0)
	for _, label in halo:GetChildren() do Effects.tween(label, seconds, { ImageTransparency = HALO[label.ZIndex][2] }) end
	lamp.Parent, back.Parent = self.model, self.model
end

local function glow(piece, strength)
	if math.abs(strength - piece.glow) < 0.12 then return end
	piece.glow = strength
	piece.surface.EmissiveStrength = strength
end

-- Moves every piece, and the cracks on it: step(piece) returns how many studs it has flown, how far it has turned, and how much
-- of its detour it has made (see _avoid).
function DeadMoon:_move(step)
	local parts, places = self.parts, self.places
	local count = #self.pieces
	for i, piece in self.pieces do
		local out, turn, aside = step(piece)
		local place = CFrame.new(piece.rest.Position + piece.way * out + (piece.shift or Vector3.zero) * (aside or 0)) * CFrame.fromAxisAngle(piece.axis, turn)
		places[i] = place
		for _, vein in piece.veins do
			count += 1
			parts[count], places[count] = vein.part, place * vein.offset
		end
	end
	workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

---- It is hit

-- Cracks of light in the stone: jagged lines that run from the place where it was hit to all sides, and split. from: that place,
-- seen from the middle.
function DeadMoon:_crackle(from)
	local radius = self.size * 0.502
	local function run(way, heading, steps, wide, late)
		local side = random:NextInteger(0, 1) * 2 - 1
		for i = 1, steps do
			local angle = between(0.06, 0.15)
			heading = CFrame.fromAxisAngle(way, side * between(0.35, 1)) * heading
			local new = way * math.cos(angle) + heading * math.sin(angle)
			heading = heading * math.cos(angle) - way * math.sin(angle)
			local start, stop = self.center + way * radius, self.center + new * radius
			local width = self.size * wide * (0.003 + 0.011 * (1 - i / steps) ^ 1.6)
			local place = CFrame.lookAt(start:Lerp(stop, 0.5), stop, way)
			local part = Effects.makePart(place, v3(width, 0.12, (stop - start).Magnitude + width * 0.5))
			part.Material, part.Color = Enum.Material.Neon, self.color:Lerp(WHITE, 0.25)
			part.Parent = self.model
			local owner, near = nil, -1
			for _, piece in self.pieces do
				if not piece.crumb and piece.way:Dot(way) > near then owner, near = piece, piece.way:Dot(way) end
			end
			late = math.max(late, math.acos(math.clamp(way:Dot(from), -1, 1)) / SPAN * RUN)
			local vein = { part = part, offset = owner.rest:ToObjectSpace(place), late = late }
			table.insert(owner.veins, vein)
			table.insert(self.veins, vein)
			if wide == 1 and i > 1 and random:NextNumber() < 0.36 then run(new, CFrame.fromAxisAngle(new, side * between(0.6, 1)) * heading, random:NextInteger(2, 5), 0.55, late) end
			way, side = new, -side
		end
	end
	local first = from:Cross(math.abs(from.Y) < 0.9 and Vector3.yAxis or Vector3.xAxis).Unit
	for i = 1, 7 do run(from, CFrame.fromAxisAngle(from, (i + between(-0.3, 0.3)) / 7 * 2 * math.pi) * first, 12, 1, 0) end
end

-- A ray of light that breaks out between two pieces, somewhere on the side that one sees.
function DeadMoon:_ray(seconds)
	local eye = (workspace.CurrentCamera.CFrame.Position - self.center).Unit
	local open = {}
	for _, piece in self.pieces do
		local turned = piece.way:Dot(eye)
		if not piece.crumb and turned > 0.5 and turned < 0.9 then table.insert(open, piece) end
	end
	local one = open[random:NextInteger(1, #open)]
	local other, near = nil, -1
	for _, piece in self.pieces do
		if not piece.crumb and piece ~= one and piece.way:Dot(one.way) > near then other, near = piece, piece.way:Dot(one.way) end
	end
	local way = (one.way + other.way).Unit
	local part = Effects.makePart(CFrame.new(self.center), Vector3.one, seconds)
	Effects.tail(part, way * self.size * 0.47, way * self.size * between(0.4, 0.85), self.size * between(0.06, 0.14), self.color:Lerp(WHITE, 0.45), 0.05, 0.12)
	Effects.burst(self.center + way * self.size * 0.51, "sparkle", self.color, 3, self.size * 0.026)
end

-- It has been hit: cracks run from that place over all of it, the pieces come loose behind them, and light breaks out. Waits until
-- it can't hold together any longer.
function DeadMoon:crack(hit, seconds)
	local from = (hit - self.center).Unit
	self:_crackle(from)
	for _, piece in self.pieces do piece.late = math.acos(math.clamp(piece.way:Dot(from), -1, 1)) / SPAN * RUN + 0.05 end
	Effects.tween(self.core, RUN, { Size = Vector3.one * self.size * BELOW }, Enum.EasingStyle.Quad)
	local rays = 0
	Effects.animate(seconds, function(t)
		local time = t * seconds
		for _, vein in self.veins do
			if vein.late and time >= vein.late then
				vein.late, vein.part.Transparency = nil, 0
				Effects.tween(vein.part, seconds - time + 0.05, { Size = vein.part.Size * v3(1.7, 1, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end
		end
		self:_move(function(piece)
			local open = math.clamp((time - piece.late) / 0.16, 0, 1)
			if not piece.crumb then glow(piece, DEAD + (LIT - DEAD) * open) end
			local shiver = open * math.noise(time * 34, piece.far * 90) * (0.005 + 0.012 * t)
			return self.size * (0.01 * open + 0.034 * t * t * open + shiver) * (piece.crumb and 0 or 1), 0.05 * open * t * (piece.spin - 1)
		end)
		local due = math.max(0, time - RUN * 0.6) / (seconds - RUN * 0.6)
		if due * 15 > rays then
			rays += 1
			self:_ray(seconds - time + 0.05)
		end
	end)
end

---- It breaks

-- How far a piece has flown so many seconds after it broke, as a share of the size of the moon.
local function flown(piece, time)
	local first, more = 0.18, 0.95
	if piece.crumb then first, more = 0.42, 1.25 end
	return (first + more * (1 - math.exp(-FAST * time))) * piece.far + 0.05 * time
end

-- As far apart as they are in the very moment when it breaks.
function DeadMoon:open()
	self:_move(function(piece) return self.size * flown(piece, 0), piece.spin * 0.3 end)
end

-- A piece doesn't come too close to the camera. One that would come to a stop right behind somebody, or beside them, flies a
-- little further to the outside. eye: from where one looks at them, spot: where they are.
function DeadMoon:_avoid(piece, eye, spot)
	local function rests() return piece.rest.Position + piece.way * self.size * flown(piece, 1) - eye end
	while rests().Magnitude < NEAREST and piece.far > 0.2 do piece.far *= 0.92 end
	local goal = rests()
	local line, far = (spot - eye).Unit, goal.Magnitude
	local side = goal - line * goal:Dot(line)
	local free = CLEAR / (spot - eye).Magnitude + piece.full.Magnitude * 0.4 / far -- as an angle
	if goal:Dot(line) <= 0 or math.asin(math.min(1, side.Magnitude / far)) >= free then return end
	side = side.Magnitude > 0.1 and side.Unit or Vector3.xAxis
	if side.Y < 0 then side = (side * v3(1, -0.4, 1)).Unit end -- below are only clouds
	piece.shift = (line * math.cos(free) + side * math.sin(free)) * far - goal
end

-- It flies apart, into smaller pieces than one saw before. They get slower and hang in the air, and then one after another they
-- shrink to a point of light, from the middle of the picture outwards. There star(place, piece) is called (the small ones have
-- crumb = true). eye, spot: whom one should see between them, and from where. Waits until the last one is a star.
function DeadMoon:burst(seconds, star, eye, spot)
	Effects.tween(self.core, 0.07, { Size = self.core.Size * 0.02 })
	Effects.burst(self.center, "star", self.color, 1, self.size * 0.07)
	Effects.light(self.center, self.color, 40, 60, seconds * 0.6) -- on what was the inside
	for _, vein in self.veins do vein.part:Destroy() end
	while #self.parts > #self.pieces do
		table.remove(self.parts)
		table.remove(self.places)
	end
	local last = seconds - SHRINK
	for _, piece in self.pieces do
		table.clear(piece.veins)
		if not piece.crumb then piece.full *= BROKEN end
		piece.part.Size = piece.full
		local out = random:NextNumber()
		if eye then
			self:_avoid(piece, eye, spot)
			local goal = piece.rest.Position + piece.way * self.size * flown(piece, 1) + (piece.shift or Vector3.zero) - eye
			out = math.acos(math.clamp(goal.Unit:Dot((self.center - eye).Unit), -1, 1)) / 0.8
		end
		piece.turned = WHOLE + (last - WHOLE) * math.clamp(out + between(-0.12, 0.12), 0, 1)
	end
	Effects.animate(seconds, function(t)
		local time = t * seconds
		self:_move(function(piece)
			if not piece.gone then
				local late = (time - piece.turned) / SHRINK
				if late >= 1 or t >= 1 then
					piece.gone = true
					piece.part.Transparency = 1
					star(piece.part.Position, piece)
				elseif late > 0 then
					glow(piece, BURNT + 2.5 * late)
					piece.part.Size = piece.full * (1 - 0.94 * late ^ 1.5)
				else
					glow(piece, BURNT)
				end
			end
			local fly = 1 - math.exp(-FAST * time)
			return self.size * flown(piece, time), piece.spin * (0.3 + (piece.crumb and 5 or 1.7) * fly + 0.7 * time), fly
		end)
	end)
	self:destroy()
end

return DeadMoon
