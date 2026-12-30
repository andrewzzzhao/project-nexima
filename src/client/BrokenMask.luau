-- The mask of the Starless Regent when it breaks. Light runs through its cracks, and then it falls apart along them, into real pieces:
-- white outside and dark inside, with holes where its eyes were. See GuardianScenes.StarlessRegent.
--
-- All places here are seen from the bone of the mask, in the studs of a body that isn't enlarged.
local CameraRig = require(script.Parent.CameraRig)
local Effects = require(script.Parent.Effects)
local UIKit = require(script.Parent.UIKit)

local rgb, v3, cf = Color3.fromRGB, Vector3.new, CFrame.new
local WHITE, LIGHT = Color3.new(1, 1, 1), rgb(206, 222, 255)

-- Where its cracks meet, and the corners of its edge and of its eyes. A small letter is the same corner on the other side.
local CORNERS = {
	T = { 0, 0.69 }, A = { 0.24, 0.64 }, B = { 0.45, 0.385 }, C = { 0.51, 0.095 }, D = { 0.45, -0.19 }, E = { 0.29, -0.48 }, F = { -0.015, -0.8 },
	K = { 0.285, 0.375 }, G = { 0.215, -0.14 }, H = { 0.225, -0.33 }, M = { 0.08, 0.27 }, N = { -0.03, 0.03 }, P = { 0.05, -0.21 }, Q = { -0.11, -0.4 },
	I = { 0.11, 0.07 }, U = { 0.24, 0.17 }, O = { 0.4, 0.12 }, L = { 0.265, 0.025 },
}
local CRACK, BRANCH = "AKULGH", "KMNPQF" -- the crack that he has always had, and another one that branches off when it breaks
local PIECES = {
	"ABK", "KBOU", "BCO", "OCDL", "LDHG", "HDE", "TAKM", "MKUI", "MIN", "NILGP", "PGHQ", "QHEF", "TMua", "MNiu", "auocb", "oldc", "iNdl", "NPQed", "QFe",
}
-- Half of the star on his forehead is on this piece, and half of it on that one
local STAR = {
	[7] = { { v3(0.006, 0.63), v3(0.058, 0.48), v3(0.032, 0.33) }, { v3(0.016, 0.53), v3(0.16, 0.48), v3(0.022, 0.43) } },
	[13] = { { v3(0.006, 0.63), v3(-0.022, 0.48), v3(0.032, 0.33) }, { v3(0.016, 0.53), v3(-0.13, 0.48), v3(0.022, 0.43) } },
}
-- What a piece is made of, one behind the other: colour, how thick, and how far in front of its middle
local SHELL, LINING, SIGN = { rgb(250, 246, 255), 0.036, 0.018 }, { rgb(26, 12, 44), 0.03, -0.015 }, { rgb(132, 16, 66), 0.012, 0.04 }
local FALL = 22 -- how fast they fall

local function round(x, y) return v3(x, y, -0.27 + 1.2 * x * x + 0.26 * y * y) end

local function corner(letter)
	local at = CORNERS[string.upper(letter)]
	return round(letter == string.upper(letter) and at[1] or -at[1], at[2])
end

local function wedge(size, color, place, parent)
	return UIKit.new("WedgePart", {
		Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false,
		Size = size, Color = color, Material = Enum.Material.SmoothPlastic, CFrame = place,
	}, parent)
end

local BrokenMask = {}
BrokenMask.__index = BrokenMask

-- Begins to make its pieces, one after the other and where nobody looks: place.
function BrokenMask.new(actor, place)
	local self = setmetatable({ actor = actor, place = place, holder = Effects.makePart(place, Vector3.one), pieces = {}, parts = {}, places = {} }, BrokenMask)
	self.cracks = { self:_crack(CRACK), self:_crack(BRANCH) }
	task.spawn(function()
		while self:_piece() do task.wait() end
	end)
	return self
end

---- Its cracks

-- A thin line of light with a jag in the middle of each part, thinner towards its end, and hairs that go off to both sides.
function BrokenMask:_crack(letters)
	local crack, points = { lines = {}, rays = {}, corners = {} }, {}
	for i = 1, #letters do
		local at = corner(letters:sub(i, i)) - v3(0, 0, 0.02)
		if i > 1 then
			local from = points[#points]
			local way = at - from
			table.insert(points, from + way * 0.55 + v3(way.Y, -way.X, 0) * (i % 2 == 0 and 0.12 or -0.1))
		end
		table.insert(points, at)
		crack.corners[i] = at
		crack.rays[i] = Effects.tail(self.holder, at, Vector3.yAxis, 0, LIGHT, 0.2)
	end
	local function line(from, to, wide, when)
		local part = Effects.makePart(self.holder.CFrame, Vector3.one)
		part.Material, part.Color, part.Parent = Enum.Material.Neon, WHITE, self.holder
		table.insert(crack.lines, { part = part, from = from, to = to, wide = wide, when = when })
	end
	local count = #points - 1
	for i = 1, count do
		local way, wide = points[i + 1] - points[i], 0.036 - 0.026 * i / count
		line(points[i], points[i + 1], wide, (i - 1) / count)
		if i > 1 then
			local side = i % 2 == 0 and 1 or -1
			line(points[i], points[i] + (way.Unit * 0.5 + v3(way.Y, -way.X, 0).Unit * side) * (0.07 + 0.03 * (i % 3)), 0.009, i / count)
		end
	end
	crack.step = 1 / count
	return crack
end

-- Draws the light in them. open: how much of each of the two can be seen, from 0 to 1. long: how far its rays reach, in studs.
function BrokenMask:shine(open, long)
	local mask = self.actor.now.Mask
	local function seen(at) return self.actor:worldFrame(mask * cf(at)).Position end
	self.holder.CFrame = cf(seen(Vector3.zero))
	for i, crack in self.cracks do
		for _, line in crack.lines do
			local share = math.clamp((open[i] - line.when) / crack.step, 0, 1)
			local from, to = seen(line.from), seen(line.from:Lerp(line.to, math.max(share, 0.01)))
			line.part.Transparency = share > 0 and 0 or 1
			line.part.Size, line.part.CFrame = v3(line.wide, line.wide, (to - from).Magnitude + line.wide * 0.6), CFrame.lookAt(from:Lerp(to, 0.5), to)
		end
		for j, ray in crack.rays do
			local at = crack.corners[j]
			local from = seen(at) - self.holder.Position
			local out = (seen(at * v3(1, 1, 0) * 1.4 + v3(0.4 * math.sin(j * 2.4), 0.32 * math.cos(j * 2.4), -0.26)) - self.holder.Position).Unit
			local shown = math.clamp(open[i] * #crack.rays - j + 1, 0, 1)
			local far = out * long[i] * shown * (0.7 + 0.3 * math.sin(j * 1.9))
			ray.Attachment0.Position, ray.Attachment1.Position = from + far, from - far -- only its first half is to be seen (see Effects.tail)
			ray.Width0, ray.Width1 = 0.05 * long[i] * shown, 0.1 * shown
		end
	end
end

---- Its pieces

-- Any triangle consists of two wedges whose vertical sides touch each other.
function BrokenMask:_triangle(piece, a, b, c, layer)
	local size = self.actor.size
	if (b - a).Magnitude > math.max((c - a).Magnitude, (c - b).Magnitude) then
		a, c = c, a
	elseif (c - a).Magnitude > (c - b).Magnitude then
		a, b = b, a
	end
	local along, across = (c - b).Unit, (c - a):Cross(b - a).Unit
	local high = along:Cross(across).Unit
	local tall, before = (b - a):Dot(high), across * (across.Z < 0 and layer[3] or -layer[3]) - piece.middle
	for _, half in { { b, 1 }, { c, -1 } } do
		local turn = half[2]
		table.insert(self.parts, wedge(v3(layer[2], math.abs(tall), math.abs((half[1] - a):Dot(along))) * size, layer[1], self.place, self.holder))
		table.insert(piece.at, CFrame.fromMatrix(((a + half[1]) / 2 + before) * size, across * turn, high, along * turn))
	end
end

-- Makes the next one. Returns whether there are any left to do.
function BrokenMask:_piece()
	local i = #self.pieces + 1
	local letters = PIECES[i]
	if not letters or not self.holder.Parent then return false end
	local points, middle = {}, Vector3.zero
	for j = 1, #letters do
		points[j] = corner(letters:sub(j, j))
		middle += points[j] / #letters
	end
	local far = v3(middle.X, middle.Y + 0.05, 0) / 0.64
	local piece = {
		middle = middle, at = {}, lasts = 0.6 + 0.5 * (i * 0.618 % 1),
		push = far * (3.4 + i % 3) + v3(0.8 * math.sin(i * 2.4), 1.6 + 0.8 * math.cos(i * 2.4), -2.2 - 1.6 * (i * 0.38 % 1)), -- in studs of the world
		axis = v3(math.cos(i * 1.7), math.sin(i * 1.7), 0.5 * math.sin(i * 2.9)).Unit, spin = 5 + 6 * (i * 0.618 % 1),
	}
	self.pieces[i] = piece
	for j = 2, #points - 1 do
		for _, layer in { SHELL, LINING } do self:_triangle(piece, points[1], points[j], points[j + 1], layer) end
	end
	for _, one in STAR[i] or {} do
		self:_triangle(piece, round(one[1].X, one[1].Y), round(one[2].X, one[2].Y), round(one[3].X, one[3].Y), SIGN)
	end
	return true
end

-- It falls apart. Until fly is called its pieces hang before the hood and hardly move. The light in the cracks is gone with the next
-- blink, and its rays soon after that.
function BrokenMask:split()
	while self:_piece() do end
	local actor = self.actor
	local base, began = actor:worldFrame(actor.now.Mask), os.clock()
	for _, crack in self.cracks do
		for _, line in crack.lines do task.delay(0.03, line.part.Destroy, line.part) end
		for _, ray in crack.rays do Effects.tween(ray, 0.14, { Width0 = 0, Width1 = 0 }) end
	end
	-- White light from the side, so that each of them has another shade
	local lamp = Effects.makePart(base * cf(v3(1.1, 0.9, -1.5) * actor.size), Vector3.one)
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows, light.Parent, lamp.Parent = WHITE, 2.6, 5 * actor.size, false, lamp, self.holder
	self.light = light
	local off
	off = CameraRig.watch(function()
		local now = os.clock()
		local held = (self.free or now) - began
		local time = 0.045 * (1 - math.exp(-held / 0.022)) + 0.16 * held + (self.free and now - self.free or 0)
		local count, left = 0, false
		for _, piece in self.pieces do
			local gone = time > piece.lasts
			local at = base * cf(piece.middle * actor.size + piece.push * time) * CFrame.fromAxisAngle(piece.axis, piece.spin * time) - v3(0, FALL / 2 * time * time, 0)
			if gone and not piece.gone then Effects.burst(at.Position, "sparkle", LIGHT, 2, 0.3 * actor.size) end
			piece.gone, left = gone, left or not gone
			for _, offset in piece.at do
				count += 1
				self.places[count] = gone and cf(0, -400, 0) or at * offset
			end
		end
		workspace:BulkMoveTo(self.parts, self.places, Enum.BulkMoveMode.FireCFrameChanged)
		if left then return end
		off()
		self.holder:Destroy()
	end)
end

-- They fly and fall, and each of them becomes a small light.
function BrokenMask:fly()
	self.free = os.clock()
	Effects.tween(self.light, 0.5, { Brightness = 0 })
end

return BrokenMask
