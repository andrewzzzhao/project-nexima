-- The dead moon that Celeste breaks: 60 pieces of stone that fit together, and what they are broken from still
-- glows. Cracks run over it, light comes out, and it flies apart. It exists only on this player's screen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Effects = require(script.Parent.Effects)
local Pieces = ReplicatedStorage.Shared.Models.Moon -- one stud across, around the origin

local DeadMoon = {}
DeadMoon.__index = DeadMoon

local v3 = Vector3.new
local WHITE = Color3.new(1, 1, 1)
local DEAD, LIT, BURNT = 1.1, 2, 1.4 -- how much its pieces glow: at first, when light comes out of the cracks, and in the air
local CRUMBS = 2 -- small splinters that fly along with every piece
local SHRINK = 0.15 -- seconds that a piece needs to become a star
local CLEAR = 6 -- studs around somebody among the pieces that stay free
local HALO = { { 1, 0.62 }, { 0.62, 0.45 } } -- the glow around it when it shines again, from the outside to the inside: how wide, how clear
local random = Random.new()
local function between(low, high) return random:NextNumber(low, high) end

-- center: its middle, size: how many studs it is across, color: of the light in it. whole: one that nobody breaks (see shine).
function DeadMoon.new(center, size, color, parent, whole)
	local self = setmetatable({ center = center, size = size, color = color, model = Instance.new("Model"), pieces = {}, parts = {}, places = {} }, DeadMoon)
	local function add(form, share, crumb)
		local part = form:Clone()
		part.Size *= size * share
		part.CFrame = CFrame.new(center + form.Position * size * (crumb and 0.8 or 1))
		part.Parent = self.model
		table.insert(self.pieces, {
			part = part, surface = part:FindFirstChildOfClass("SurfaceAppearance"), glow = DEAD, full = part.Size, crumb = crumb,
			rest = part.CFrame, way = form.Position.Unit, axis = random:NextUnitVector(), spin = between(0.5, 1.4), far = between(0.45, 1.15),
		})
		table.insert(self.parts, part)
	end
	for _, form in Pieces:GetChildren() do
		add(form, 1)
		for _ = 1, whole and 0 or CRUMBS do add(form, between(0.08, 0.2), true) end
	end
	for _, piece in self.pieces do piece.surface.EmissiveStrength = DEAD end
	if whole then
		self.model.Parent = parent
		return self
	end
	-- What is left of its light. It can only be seen through the cracks
	self.core = Effects.makePart(CFrame.new(center), Vector3.one * size * 0.64)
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
	Effects.tween(light, seconds, { Brightness = 3 })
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

-- Moves every piece: step(piece) returns how many studs it has flown, how far it has turned, and how much of its detour it has
-- made (see _avoid).
function DeadMoon:_move(step)
	for i, piece in self.pieces do
		local out, turn, aside = step(piece)
		self.places[i] = CFrame.new(piece.rest.Position + piece.way * out + (piece.shift or Vector3.zero) * (aside or 0)) * CFrame.fromAxisAngle(piece.axis, turn)
	end
	workspace:BulkMoveTo(self.parts, self.places, Enum.BulkMoveMode.FireCFrameChanged)
end

-- A jet of light that shoots out between two pieces, somewhere on the side that a direction points to.
function DeadMoon:_jet(side, seconds)
	local one
	repeat one = self.pieces[random:NextInteger(1, #self.pieces)] until one.way:Dot(side) > -0.2
	local other, near = nil, -1
	for _, piece in self.pieces do
		if piece.way:Dot(one.way) > near and piece.way:Dot(one.way) < 0.99 then other, near = piece, piece.way:Dot(one.way) end
	end
	local way = (one.way + other.way).Unit
	local part = Effects.makePart(CFrame.new(self.center), Vector3.one, seconds)
	Effects.tail(part, way * self.size * 0.49, way * self.size * between(0.35, 0.75), self.size * between(0.07, 0.15), self.color:Lerp(WHITE, 0.45), 0.05, 0.18)
end

-- It has been hit: cracks run from that place over the whole moon, wider and wider, and it shines once more. Waits until they
-- meet on the far side.
function DeadMoon:crack(hit, seconds)
	local from = (hit - self.center).Unit
	for _, piece in self.pieces do piece.late = math.acos(math.clamp(piece.way:Dot(from), -1, 1)) / math.pi end
	local jets = 0
	Effects.animate(seconds, function(t)
		self:_move(function(piece)
			local open = math.clamp((t * 1.15 - piece.late * 0.8) / 0.3, 0, 1)
			if not piece.crumb then glow(piece, DEAD + (LIT - DEAD) * open) end
			local shiver = open * math.noise(t * 22, piece.far * 90) * 0.006
			return self.size * (0.016 * open + 0.02 * t * t * open + shiver) * (piece.crumb and 0 or 1), 0.03 * open * t * (piece.spin - 1)
		end)
		if t * 16 > jets + 2 then
			jets += 1
			self:_jet(from, seconds * (1 - t) + 0.05)
		end
	end)
end

-- As far apart as they are in the very moment when it breaks.
function DeadMoon:open()
	self:_move(function(piece) return self.size * (piece.crumb and 0.3 or 0.13) * piece.far * 1.4, piece.spin * 0.3 end)
end

-- A piece that would come to a stop right behind somebody, or beside them, flies a little further to the outside. eye: from where
-- one looks at them, spot: where they are.
function DeadMoon:_avoid(piece, eye, spot)
	local out = self.size * (0.13 * 1.4 + 0.95 + 0.07) * piece.far
	local goal = piece.rest.Position + piece.way * out - eye
	local line, far = (spot - eye).Unit, goal.Magnitude
	local side = goal - line * goal:Dot(line)
	local free = CLEAR / (spot - eye).Magnitude + piece.full.Magnitude * 0.4 / far -- as an angle
	if goal:Dot(line) <= 0 or math.asin(math.min(1, side.Magnitude / far)) >= free then return end
	side = side.Magnitude > 0.1 and side.Unit or Vector3.xAxis
	if side.Y < 0 then side = (side * v3(1, -0.4, 1)).Unit end -- below are only clouds
	piece.shift = (line * math.cos(free) + side * math.sin(free)) * far - goal
end

-- It flies apart. The pieces get slower, hang in the air, and then one after another they shrink to a point of light, where
-- star(place, piece) is called: first the splinters (they have crumb = true), then the others. eye, spot: whom one should see
-- between them, and from where. Waits until the last one is a star.
function DeadMoon:burst(seconds, star, eye, spot)
	Effects.tween(self.core, 0.07, { Size = self.core.Size * 0.02 })
	Effects.burst(self.center, "star", self.color, 1, self.size * 0.07)
	for i, piece in self.pieces do
		-- Those above and in the middle first, in no strict order
		piece.turned = 0.46 * seconds + (0.54 * seconds - SHRINK) * math.clamp(0.5 - piece.way.Y * 0.35 + between(-0.25, 0.25), 0, 1)
		piece.done = piece.crumb and between(0.35, 0.9) * seconds
		if eye and not piece.crumb then self:_avoid(piece, eye, spot) end
	end
	Effects.animate(seconds, function(t)
		local time = t * seconds
		self:_move(function(piece)
			local fly = 1 - math.exp(-6 * time)
			if piece.crumb then
				if not piece.gone then
					piece.gone = time >= piece.done
					piece.part.Size = piece.full * math.max(0.02, 1 - (time / piece.done) ^ 3)
					if piece.gone then
						piece.part.Transparency = 1
						star(piece.part.Position, piece)
					end
				end
				return self.size * (0.3 + 1.5 * fly + 0.2 * time) * piece.far, piece.spin * (0.3 + 7 * fly + 2 * time)
			end
			local late = (time - piece.turned) / SHRINK
			if late > 0 and not piece.gone then
				if late >= 1 or t >= 1 then
					piece.gone = true
					piece.part.Transparency = 1
					star(piece.part.Position, piece)
				else
					glow(piece, BURNT + 2.5 * late)
					piece.part.Size = piece.full * (1 - 0.94 * late ^ 1.5)
				end
			elseif not piece.gone then
				glow(piece, BURNT)
			end
			return self.size * (0.13 * 1.4 + 0.95 * fly + 0.07 * time) * piece.far, piece.spin * (0.3 + 2.6 * fly + 0.7 * time), fly
		end)
	end)
	self:destroy()
end

return DeadMoon
