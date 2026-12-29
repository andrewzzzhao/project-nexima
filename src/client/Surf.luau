-- The sea around the stage of the Shore Warden. It lies there up to the horizon, comes over the edge of the floor with the tide, and
-- breaks in waves that curl over. All of it is made of bands with running water on them: they cost little, and can change at any time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local CameraRig = require(script.Parent.CameraRig)
local Effects = require(script.Parent.Effects)
local UIKit = require(script.Parent.UIKit)
local Warmup = require(script.Parent.Warmup)
local WaterFx = require(script.Parent.WaterFx)

local Surf = {}
Surf.__index = Surf

local up, v3, new = Vector3.yAxis, Vector3.new, UIKit.new
local WHITE, SPRAY = Color3.new(1, 1, 1), Color3.fromRGB(226, 242, 250)
local DEEP, MIDDLE, CLEAR = Color3.fromRGB(10, 48, 74), Color3.fromRGB(24, 106, 132), Color3.fromRGB(116, 208, 214) -- a wave from its foot to its crest
local SIDES = 20 -- pieces that a ring of water is made of
local SHORE, NEAR, FAR = 37, 96, 330 -- how far from the middle of the stage it begins, how far one sees the net of light on it, and where it ends
local TILE = 17 -- studs of one piece of that net
local random = Random.new()

-- A band of water. Its colours are only right where two of its segments meet, so it has some.
local function band(parent, props)
	local beam = new("Beam", { FaceCamera = false, Segments = 8, LightInfluence = 0, LightEmission = 0, TextureMode = Enum.TextureMode.Wrap }, parent)
	for key, value in props do beam[key] = value end
	return beam
end

-- One of its ends: where that is, where the band goes from there, and in which direction it is wide.
local function tie(place, way, side)
	side = side.Unit
	return CFrame.fromMatrix(place, (way - side * way:Dot(side)).Unit, side)
end

local function clear(...) -- how clear it is, from its first end to the other one: { share, clearness }
	local points = {}
	for i, point in { ... } do points[i] = NumberSequenceKeypoint.new(point[1], point[2]) end
	return NumberSequence.new(points)
end

-- A ring that lies flat. Returns the function that lays it from one distance to another one, and its pieces.
local function ring(holder, props)
	local bands, ways = {}, {}
	for i = 1, SIDES do
		local turn = CFrame.Angles(0, 2 * math.pi * i / SIDES, 0)
		bands[i], ways[i] = band(holder, props), { out = turn.LookVector, side = turn.RightVector }
		bands[i].Attachment0, bands[i].Attachment1 = new("Attachment", {}, holder), new("Attachment", {}, holder)
	end
	local wide = 2 * math.tan(math.pi / SIDES) * 1.01
	return function(from, to, high)
		for i, piece in bands do
			local way = ways[i]
			piece.Attachment0.CFrame = tie(way.out * from + up * high, way.out, way.side)
			piece.Attachment1.CFrame = tie(way.out * to + up * high, way.out, way.side)
			piece.Width0, piece.Width1 = from * wide, to * wide
		end
	end, bands
end

-- center: the middle of the stage's floor. The water lies far below it at first, where nobody sees it.
function Surf.new(center, parent)
	local self = setmetatable({ center = center, folder = parent, deep = -14, reach = SHORE }, Surf)
	local holder = Effects.makePart(CFrame.new(center + up * self.deep), Vector3.one)
	holder.Name, holder.Parent = "Sea", parent
	self.holder = holder
	local function net(props) return ring(holder, { Texture = Images.water, Color = ColorSequence.new(CLEAR), LightEmission = 0.3, TextureLength = props[1], TextureSpeed = props[2], Transparency = clear({ 0, props[3] }, { 0.5, props[4] }, { 1, 1 }) }) end
	local sea, bodies = ring(holder, { Segments = 20 })
	local near = net({ TILE, -0.05, 0.55, 0.78 })
	net({ TILE * 1.7, 0.03, 0.8, 0.84 })(SHORE, NEAR, 0.08) -- a second one goes the other way
	local foam = ring(holder, { Color = ColorSequence.new(SPRAY), Transparency = clear({ 0, 0.05 }, { 0.3, 0.3 }, { 1, 1 }) })
	self.bodies = bodies
	Warmup.beams({ Images.water, Images.waterFall, Images.puff }, CFrame.new(center - up * 3), parent)
	Warmup.keep({ ReplicatedStorage.Shared.Models.Water }, CFrame.new(center - up * 3), parent)
	local shown, off = math.huge, nil
	off = CameraRig.watch(function() -- it comes and goes like on a beach
		if not holder:IsDescendantOf(workspace) then return off() end
		local time = os.clock()
		local reach = self.reach + 0.8 * math.sin(time * 1.1) + 0.35 * math.sin(time * 2.3)
		if math.abs(reach - shown) < 0.04 then return end -- nobody sees less than that
		shown = reach
		sea(reach, FAR, 0)
		near(reach, NEAR, 0.05)
		foam(reach - 0.25, reach + 1.9 + 0.7 * math.sin(time * 1.1 + 1), 0.09)
	end)
	return self
end

-- The colours of the water: before one's feet, and at the horizon.
function Surf:dye(near, far)
	for _, piece in self.bodies do
		piece.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, near), ColorSequenceKeypoint.new(0.2, near:Lerp(far, 0.55)), ColorSequenceKeypoint.new(1, far) })
		piece.Transparency = clear({ 0, 0.22 }, { 0.05, 0.06 }, { 0.2, 0 }, { 1, 0 })
	end
end

-- The tide: high is how far above the floor it lies then, and reach how near to the middle of the stage it comes.
function Surf:tide(high, reach, seconds)
	local before, from, token = self.deep, self.reach, {}
	self.deep, self.moving = high, token
	task.spawn(Effects.animate, seconds, function(t)
		if self.moving ~= token then return end
		local share = t * t * (3 - 2 * t)
		self.holder.CFrame = CFrame.new(self.center + up * (before + (high - before) * share))
		self.reach = from + ((reach or SHORE) - from) * share
	end)
end

---- Waves that break

-- The cut through a wave from its foot over the crest and down its back. How far before its middle every corner is and how high, as
-- shares of its height: while it rises, when it curls over, and when it has come down.
local CUTS = {
	{ { 0.6, 0 }, { 0.3, 0.1 }, { 0.12, 0.28 }, { 0.04, 0.5 }, { 0.02, 0.72 }, { 0.06, 0.9 }, { 0.1, 1 }, { -0.12, 0.96 }, { -0.5, 0.62 }, { -1.05, 0 } },
	{ { 0.42, 0 }, { 0.06, 0.1 }, { -0.14, 0.3 }, { -0.18, 0.54 }, { -0.08, 0.78 }, { 0.16, 0.92 }, { 0.5, 0.74 }, { 0.24, 1 }, { -0.34, 0.8 }, { -1, 0 } },
	{ { 0.35, 0 }, { 0.02, 0.06 }, { -0.16, 0.16 }, { -0.12, 0.3 }, { 0.1, 0.4 }, { 0.55, 0.34 }, { 1.1, 0.02 }, { 0.62, 0.44 }, { -0.1, 0.46 }, { -0.95, 0 } },
}
local FOOT, LIP = 1, 7 -- the corners along which there is foam
local TONES = { CLEAR, DEEP, DEEP:Lerp(MIDDLE, 0.5), MIDDLE, MIDDLE:Lerp(CLEAR, 0.45), CLEAR, WHITE, CLEAR, MIDDLE, DEEP } -- its colour at each of them
local THIN = { 0.1, 0, 0, 0.02, 0.06, 0.14, 0.05, 0.05, 0, 0.1 } -- and how clear it is there: light comes through below the crest
local STRIPS = 6 -- pieces beside each other
local FALLS, RUNS = 0.2, 0.75 -- seconds until its crest is down, and until its foam has run out over the floor

-- A row of foam from one end of a wave to the other, bent like that is: two chains of puffs that slide past each other. Returns the
-- function that lays it through three points, and its beams. size: how thick it is, in studs
local function newFoam(holder, size)
	local from, to, beams = new("Attachment", {}, holder), new("Attachment", {}, holder), {}
	for i = 1, 2 do
		beams[i] = band(holder, {
			Attachment0 = from, Attachment1 = to, FaceCamera = true, Segments = 12, Texture = Images.puff, TextureLength = size * (1.1 - 0.35 * i), TextureSpeed = 0.5 * i - 0.8, ZOffset = 0.3 * i,
			Color = ColorSequence.new(i == 1 and SPRAY:Lerp(CLEAR, 0.3) or WHITE),
		})
	end
	return function(left, middle, right, thick, gone)
		local corner = 2 * middle - (left + right) / 2 -- where the lines meet that it follows at its ends
		for hook, way in { [from] = corner - left, [to] = right - corner } do hook.CFrame = tie(hook == from and left or right, way, way:Cross(up)) end
		for i, beam in beams do
			beam.CurveSize0, beam.CurveSize1 = (corner - left).Magnitude * 2 / 3, (right - corner).Magnitude * 2 / 3
			beam.Width0, beam.Width1, beam.Transparency = thick * (1.3 - 0.3 * i), thick * (1.3 - 0.3 * i), NumberSequence.new(gone)
		end
	end, beams
end

-- A wave runs from one place to another, gets higher, curls over and breaks there. from, to: its middle, looking to where it goes. wide
-- and tall: in studs. Returns when it breaks: it goes on for a moment, and its foam runs out over the floor.
function Surf.breaker(from, to, wide, tall, seconds, parent)
	local holder = Effects.makePart(from, Vector3.one, seconds + FALLS + RUNS + 0.2)
	if parent then holder.Parent = parent end
	local strips = {}
	for i = 1, STRIPS do
		local strip = { corners = {}, bands = {}, left = 2 * (i - 1) / STRIPS - 1, right = 2 * i / STRIPS - 1 }
		for n in TONES do strip.corners[n] = new("Attachment", {}, holder) end
		for n = 1, #TONES - 1 do
			local function cover(props)
				props.Attachment0, props.Attachment1, props.Segments = strip.corners[n], strip.corners[n + 1], 1
				props.Width0, props.Width1 = wide / STRIPS * 1.06, wide / STRIPS * 1.06
				return band(holder, props)
			end
			table.insert(strip.bands, { beam = cover({ Color = ColorSequence.new(TONES[n], TONES[n + 1]) }), from = THIN[n], to = THIN[n + 1] })
			if n > 1 then -- water that is pulled up its front and runs down its back
				local clear = n < LIP and 0.75 - 0.09 * n or 0.6
				table.insert(strip.bands, { beam = cover({ Color = ColorSequence.new(CLEAR:Lerp(WHITE, 0.6)), Texture = Images.waterFall, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0.9, LightEmission = 0.2, ZOffset = 0.1 }), from = clear, to = clear - 0.06 })
			end
		end
		strips[i] = strip
	end
	local function thin(gone)
		for _, strip in strips do
			for _, one in strip.bands do one.beam.Transparency = NumberSequence.new(one.from + (1 - one.from) * gone, one.to + (1 - one.to) * gone) end
		end
	end
	thin(0)
	local lip, crests = newFoam(holder, 0.34 * tall)
	local foot = newFoam(holder, 0.3 * tall)

	-- Where a corner is at a place between its ends, which are -1 and 1. size: how high it is, curl: from 0 to 1 it bends over, and up to
	-- 2 it falls
	local size, curl = 0, 0
	local function at(x, n)
		local first = curl < 1 and 1 or 2
		local before, after, share = CUTS[first][n], CUTS[first + 1][n], curl - first + 1
		local high = size * (1 - 0.24 * x * x + 0.03 * math.sin(9 * x + 7 * os.clock()))
		return v3(x * wide / 2, (before[2] + (after[2] - before[2]) * share) * high, 0.05 * wide * x * x - (before[1] + (after[1] - before[1]) * share) * size)
	end
	local function draw(gone)
		for _, strip in strips do
			local last, way
			for n, corner in strip.corners do
				local left, right = at(strip.left, n), at(strip.right, n)
				local middle = (left + right) / 2
				if n < #strip.corners then way = (at(strip.left, n + 1) + at(strip.right, n + 1)) / 2 - middle else way = middle - last end
				corner.CFrame, last = tie(middle, way, right - left), middle
			end
		end
		lip(at(-1, LIP), at(0, LIP), at(1, LIP), (0.24 + 0.2 * math.max(0, curl - 1)) * size, gone)
	end

	local sprayed = 0
	Effects.animate(seconds, function(t)
		size, curl = tall * (0.25 + 0.75 * math.min(1, t * 1.35) ^ 1.2), math.clamp((t - 0.35) / 0.65, 0, 1) ^ 1.6
		holder.CFrame = from:Lerp(to, t)
		draw(0)
		foot(at(-1, FOOT), at(0, FOOT), at(1, FOOT), 0.2 * size, 0.05)
		if t * seconds > sprayed then
			sprayed += 0.07
			Effects.burst(holder.CFrame * at(random:NextNumber(-1, 1), LIP), "puff", SPRAY, 1, 0.4 + 0.04 * tall)
		end
	end)
	task.spawn(function()
		local sheets = {}
		for i = 1, STRIPS do
			sheets[i] = band(holder, { Attachment0 = new("Attachment", {}, holder), Attachment1 = new("Attachment", {}, holder), Color = ColorSequence.new(CLEAR, WHITE), Width0 = wide / STRIPS, Width1 = wide / STRIPS, Texture = Images.water, TextureLength = 9, TextureSpeed = 0.4 })
		end
		local whole = true
		Effects.animate(FALLS + RUNS, function(t)
			local time = t * (FALLS + RUNS)
			local down, run = math.min(1, time / FALLS), math.max(0, time - FALLS * 0.6) / (FALLS * 0.4 + RUNS)
			local far = 1 - (1 - run) ^ 2.4 -- its foam goes on over the floor, like the last of a wave on a beach
			if down < 1 then
				size, curl = tall, 1 + down
				local gone = math.max(0, down * 2 - 1)
				if gone > 0 then thin(gone) end
				draw(gone * 0.6)
			elseif whole then
				whole = false
				for _, strip in strips do
					for _, one in strip.bands do one.beam.Enabled = false end
				end
				for _, beam in crests do beam.Enabled = false end
			end
			local reach = 0.42 + 1.9 * far
			local function edge(x) return v3(x * wide / 2, 0.12 * tall * (1 - 0.6 * far), 0.05 * wide * x * x - reach * tall * (1 - 0.25 * x * x)) end
			foot(edge(-1), edge(0), edge(1), (0.2 + 0.1 * math.sin(math.pi * run)) * tall, 0.05 + 0.95 * run ^ 2)
			local shown = clear({ 0, 1 }, { 0.5, 0.5 + 0.5 * run }, { 1, 0.12 + 0.88 * run ^ 1.5 })
			for i, sheet in sheets do
				local front = edge((2 * i - 1) / STRIPS - 1)
				sheet.Attachment0.CFrame = tie(v3(front.X, 0.16, tall * (0.5 - 1.1 * far)), -Vector3.zAxis, Vector3.xAxis)
				sheet.Attachment1.CFrame = tie(v3(front.X, 0.16, front.Z), -Vector3.zAxis, Vector3.xAxis)
				sheet.Transparency = shown
			end
		end)
	end)
	for i = 0, 4 do Effects.burst(to * v3((i / 4 - 0.5) * wide * 0.9, 0.5, -tall * 0.9), "puff", SPRAY, 3, 0.6 + 0.05 * tall) end
end

---- Splashes

-- Water jumps up from the floor like a crown, around whoever stands there.
function Surf.splash(parent, ground, size, seconds) task.spawn(WaterFx.splash(parent, ground, CLEAR, size, 0.1), seconds, true) end

-- Water shoots up out of the floor and falls back, for some seconds.
function Surf.jet(ground, wide, high, seconds)
	local holder = Effects.makePart(CFrame.new(ground), Vector3.one, seconds + 0.1)
	local foot, top = new("Attachment", {}, holder), new("Attachment", {}, holder)
	for i, layer in { { 0.7, 1.1, MIDDLE:Lerp(CLEAR, 0.5), 0.2 }, { 0.36, 0.66, WHITE, 0.05 } } do -- how wide below and above, its colour, how clear
		band(holder, {
			Attachment0 = foot, Attachment1 = top, FaceCamera = true, Width0 = wide * layer[1], Width1 = wide * layer[2], ZOffset = i * 0.1, LightEmission = 0.15,
			Texture = Images.waterFall, TextureLength = high * 0.7, TextureSpeed = 2.4, Color = ColorSequence.new(layer[3], WHITE), Transparency = clear({ 0, layer[4] }, { 0.7, layer[4] + 0.1 }, { 1, 1 }),
		})
	end
	local sprayed = 0
	task.spawn(Effects.animate, seconds, function(t)
		local tall = high * math.sin(math.pi * t ^ 0.45) ^ 0.8
		top.Position = up * math.max(0.05, tall)
		if t * seconds >= sprayed and t < 0.6 then
			sprayed += 0.06
			Effects.burst(ground + up * tall * 0.9, "puff", SPRAY, 1, 0.24 * wide)
		end
	end)
end

return Surf
