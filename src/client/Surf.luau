-- The sea around the stage of the Shore Warden. It lies there up to the horizon, comes over the edge of the floor with the tide, and
-- breaks in waves that curl over. All of it is made of bands with running water on them: they cost little, and can change at any time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local CameraRig = require(script.Parent.CameraRig)
local Effects = require(script.Parent.Effects)
local Strokes = require(script.Parent.Strokes)
local UIKit = require(script.Parent.UIKit)
local Warmup = require(script.Parent.Warmup)
local WaterFx = require(script.Parent.WaterFx)

local Surf = {}
Surf.__index = Surf

local up, v3, new = Vector3.yAxis, Vector3.new, UIKit.new
local WHITE, SPRAY = Color3.new(1, 1, 1), Color3.fromRGB(226, 242, 250)
local DEEP, MIDDLE, CLEAR = Color3.fromRGB(10, 48, 74), Color3.fromRGB(24, 106, 132), Color3.fromRGB(116, 208, 214) -- a wave from its foot to its crest
local SIDES = 20 -- pieces that a ring of water is made of
local SHORE, NEAR, FAR = 37, 82, 330 -- how far from the middle of the stage it begins, how far one sees the net of light on it, and where it ends
local SHALLOW = 0.25 -- the share of it that is shallow water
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
	-- Two rings, each from one colour to another one: the farther away a beam is, the fewer pieces it gets, and not as many as its
	-- neighbour. The middle of the net has to be nearer than that of the shallow water, or it would be drawn below that.
	local shallow, before = ring(holder, {})
	local deep, behind = ring(holder, {})
	local near = net({ TILE, -0.05, 0.55, 0.78 })
	net({ TILE * 1.7, 0.03, 0.8, 0.84 })(SHORE, NEAR, 0.08) -- a second one goes the other way
	local foam = ring(holder, { Color = ColorSequence.new(SPRAY), Transparency = clear({ 0, 0.05 }, { 0.3, 0.3 }, { 1, 1 }) })
	self.before, self.behind = before, behind
	Warmup.beams({ Images.water, Images.waterFall, Images.puff, Images.bubble, Images.caustics }, CFrame.new(center - up * 3), parent)
	Warmup.keep({ ReplicatedStorage.Shared.Models.Water }, CFrame.new(center - up * 3), parent)
	local shown, off = math.huge, nil
	off = CameraRig.watch(function() -- it comes and goes like on a beach
		if not holder.Parent then return off() end
		local time = os.clock()
		local reach = self.reach + 0.8 * math.sin(time * 1.1) + 0.35 * math.sin(time * 2.3)
		if math.abs(reach - shown) < 0.04 then return end -- nobody sees less than that
		shown = reach
		local edge = reach + (FAR - reach) * SHALLOW
		shallow(reach, edge, 0)
		deep(edge - 0.5, FAR, 0)
		near(reach, NEAR, 0.05)
		foam(reach - 0.25, reach + 1.9 + 0.7 * math.sin(time * 1.1 + 1), 0.09)
	end)
	return self
end

-- The colours of the water: before one's feet, and at the horizon.
function Surf:dye(near, far)
	local middle = near:Lerp(far, 0.55)
	for i, piece in self.before do
		piece.Color, piece.Transparency = ColorSequence.new(near, middle), clear({ 0, 0.16 }, { 1, 0 })
		self.behind[i].Color, self.behind[i].Transparency = ColorSequence.new(middle, far), NumberSequence.new(0)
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

-- For somebody who is below the water it isn't there: only what is in it is (see Drowned).
function Surf:hide(on)
	self.moving = nil
	self.holder.CFrame = CFrame.new(self.center + up * (on and -90 or self.deep))
end

---- Waves that break

-- The cut through a wave while it rises, when it curls over, and when it has come down: how far before its middle every place is and how
-- high, as shares of its height. Its inner side is one curve from its foot to its lip, with two places in between that pull at it. The
-- others are the corners of its back.
local CUTS = {
	{ { 0.6, 0 }, { 0, 0.05 }, { -0.02, 0.72 }, { 0.1, 1 }, { -0.12, 0.96 }, { -0.5, 0.62 }, { -1.05, 0 } },
	{ { 0.42, 0 }, { -0.6, 0 }, { -0.2, 1.4 }, { 0.5, 0.74 }, { 0.24, 1 }, { -0.34, 0.8 }, { -1, 0 } },
	{ { 0.35, 0 }, { -0.75, 0.05 }, { -0.05, 0.95 }, { 1.1, 0.02 }, { 0.62, 0.44 }, { -0.1, 0.46 }, { -0.95, 0 } },
}
local FOOT, LIP, END = 1, 4, #CUTS[1]
local STRIP, FEWEST, MOST = 9, 7, 13 -- how many studs wide the pieces beside each other are, and how many of them there are
-- Behind every joint of two of them lies a narrow one: how wide, as a share of theirs, and how many studs. Without it there is a slit
-- wherever the sheet is bent.
local SEAM, BELOW = 0.34, 1.5
local FALLS, MELTS, RUNS = 0.2, 0.3, 0.75 -- seconds in which its crest comes down, the foam of that melts, and the rest runs out over the floor

local function tones(...) -- its colours, from its first end to the other one: { share, colour }
	local points = {}
	for i, point in { ... } do points[i] = ColorSequenceKeypoint.new(point[1], point[2]) end
	return ColorSequence.new(points)
end

-- Its water in layers: from which place to which one each goes, how clear it is, how long the picture is that runs over it, as a share of
-- the wave's height, and what it looks like. See-through things are drawn in the order of their middles, and those of its back lie so
-- near to those of the inner side that they have to be pushed apart, or pieces of the one are to be seen in the other.
local APART = 4
local BRIGHT, OUTSIDE = CLEAR:Lerp(WHITE, 0.7), MIDDLE:Lerp(CLEAR, 0.3)
local PULLED = { Color = ColorSequence.new(CLEAR:Lerp(WHITE, 0.6)), Texture = Images.waterFall, TextureSpeed = 0.9, LightEmission = 0.2 }
local WATER = {
	-- One sheet from the foot to the lip: dark below, light comes through higher up, and right under the foam it is brightest, but not any
	-- more when it falls, for then one may look at it from inside
	{ FOOT, LIP, clear = clear({ 0, 0.1 }, { 0.08, 0 }, { 0.6, 0.02 }, { 0.84, 0.08 }, { 1, 0 }), look = {
		Color = tones({ 0, CLEAR }, { 0.07, DEEP }, { 0.36, DEEP:Lerp(MIDDLE, 0.75) }, { 0.64, MIDDLE:Lerp(CLEAR, 0.4) }, { 0.78, CLEAR }, { 0.86, BRIGHT }, { 1, CLEAR:Lerp(BRIGHT, 0.6) }),
	}, falling = tones({ 0, CLEAR }, { 0.07, DEEP }, { 0.36, DEEP:Lerp(MIDDLE, 0.75) }, { 0.64, MIDDLE:Lerp(CLEAR, 0.3) }, { 1, MIDDLE }) },
	{ FOOT, LIP, long = 0.27, nearer = 0.1, clear = clear({ 0, 0.85 }, { 0.4, 0.6 }, { 0.8, 0.36 }, { 1, 0.8 }), look = PULLED }, -- it is pulled up,
	{ FOOT, LIP, long = 0.6, nearer = 0.2, melts = 4, clear = clear({ 0, 1 }, { 0.3, 1 }, { 0.6, 0.72 }, { 0.8, 0.3 }, { 1, 0.1 }), look = { Color = ColorSequence.new(WHITE), Texture = Images.waterFall, TextureSpeed = -0.3 } }, -- and foam runs down in it
	{ LIP, 5, clear = clear({ 0, 0.05 }, { 1, 0.05 }), look = { Color = ColorSequence.new(OUTSIDE) } },
	{ 5, 6, clear = clear({ 0, 0.05 }, { 1, 0 }), look = { Color = ColorSequence.new(OUTSIDE, MIDDLE) } },
	{ 6, END, clear = clear({ 0, 0 }, { 1, 0.1 }), look = { Color = ColorSequence.new(MIDDLE, DEEP) } },
	{ 5, 6, long = 0.5, nearer = 0.1, clear = NumberSequence.new(0.6), look = PULLED },
	{ 6, END, long = 0.5, nearer = 0.1, clear = NumberSequence.new(0.6), look = PULLED },
}

-- Its foam. Soft white spots lie over one another so closely that they are one body, dark below, and single clouds stick out behind it, so
-- that its edge is torn. In rows, on its crest and at its foot: where on the inner side they lie, from the foot (0) to the lip (1), how far
-- one is from the next, how many there are at most, how large the smallest and the largest is, how far before that place and how high
-- above it they are, how far they slide over the edge while the wave curls over, how flat they are, and how dark below. Lengths are
-- shares of the wave's height.
local CREST = {
	{ on = 1, every = 0.26, most = 13, small = 0.3, large = 0.5, out = -0.03, high = 0.1, dark = 0.1 },
	{ on = 1, every = 0.34, most = 10, small = 0.14, large = 0.26, out = 0, high = 0.13, dark = 0.1 },
	{ on = 1, every = 0.05, most = 56, small = 0.38, large = 0.56, out = 0, high = 0.03, dark = 0.2, soft = true },
	{ on = 1, every = 0.09, most = 32, small = 0.26, large = 0.46, out = 0.07, high = -0.07, slides = 0.09, dark = 0.5, soft = true },
	{ every = 0.3, most = 14, small = 0.4, large = 0.66, out = 0.02, high = 0, dark = 0.6, soft = true }, -- down both of its ends
}
local SURGE = {
	{ on = 0, every = 0.3, most = 11, small = 0.14, large = 0.3, out = 0, high = 0.05, flat = 0.62, dark = 0.3 },
	{ on = 0, every = 0.07, most = 40, small = 0.28, large = 0.5, out = 0.05, high = 0.03, flat = 0.55, dark = 0.4, soft = true },
}
local SHADE, SHADOW = Color3.fromRGB(126, 192, 216), Color3.fromRGB(38, 122, 146)

-- Foam: every cloud has its own size and form, leans its own way, and none of them is ever still. The picture has a dark side, which
-- has to stay below. Returns the function that lays it.
-- on(x, share): a place of the wave's inner side, high: how high the wave is, curl: how far it is bent over, gone: how much of the foam
-- has melted, nearer: how many studs nearer it counts than it is when all of that is drawn one after the other. torn: there is less of
-- it, and it is dark below, so that a smaller wave isn't only a white wall.
local function newFoam(rows, holder, wide, tall, torn)
	local clouds = {}
	local more = math.clamp(wide / (3.5 * tall), 1, 1.8) -- a wave as wide as the picture gets more of them, or it would end in a haze
	for _, row in rows do
		local count = math.min(row.on and math.ceil(row.most * more) or row.most, math.ceil(wide / (row.every * tall)))
		local grown = row.on and wide / (count * row.every * tall) or 1 -- if there are fewer of them, they are larger
		local dark, bright = WHITE:Lerp(torn and SHADOW or SHADE, row.dark), WHITE:Lerp(SHADE, row.dark * (torn and 0.35 or 0.1))
		for i = 1, count do
			local share = (i - 0.5 + random:NextNumber(-0.3, 0.3)) / count
			local low, top = new("Attachment", {}, holder), new("Attachment", {}, holder)
			table.insert(clouds, {
				row = row, low = low, top = top, x = row.on and 2 * share - 1 or i % 2 * 2 - 1, share = row.on or share,
				size = (torn and 0.72 or 1) * grown * (row.small + (row.large - row.small) * random:NextNumber() ^ 1.5), form = (row.flat or 1) * random:NextNumber(0.8, 1.25),
				out = row.out + random:NextNumber(-0.04, 0.04), high = row.high + random:NextNumber(-0.03, 0.03),
				leans = random:NextNumber(-0.6, 0.6), beat = random:NextNumber(0, 6), stays = random:NextNumber(0, 0.5),
				beam = band(holder, {
					Attachment0 = low, Attachment1 = top, Color = ColorSequence.new(dark, bright),
					FaceCamera = true, Segments = 1, Transparency = NumberSequence.new(0), Texture = row.soft and Images.glow or Images.puff, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0,
				}),
			})
		end
	end
	return function(on, high, curl, gone, nearer)
		local time, eye = os.clock(), holder.CFrame:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position)
		for _, cloud in clouds do
			local row, beat, melted = cloud.row, time * 5 + cloud.beat, math.clamp(gone * 1.5 - cloud.stays, 0, 1)
			local slid = (row.slides or 0) * curl
			local place = on(cloud.x, cloud.share) + v3(0, cloud.high * (1 - melted) - slid + 0.02 * math.cos(beat), -cloud.out - slid / 2) * high
			local near = math.clamp(((place - eye).Magnitude - 5) / 9, 0, 1) -- right before the lens it would be nothing but a white spot
			local size, lean = high * cloud.size * (1 + 0.12 * math.sin(beat)) * (1 - melted) * near, cloud.leans + 0.16 * math.sin(beat * 0.7)
			local way = v3(math.sin(lean), math.cos(lean), 0) * (size * cloud.form / 2)
			cloud.low.Position, cloud.top.Position = place - way, place + way
			cloud.beam.Width0, cloud.beam.Width1 = size, size
			if cloud.nearer ~= nearer then cloud.nearer, cloud.beam.ZOffset = nearer, nearer - (row.soft and 0 or 0.6) end
			if gone > 0 then cloud.beam.Transparency = NumberSequence.new(melted ^ 3) end
		end
	end
end

-- Drops that are torn off a crest: the wind blows them back over it. fast is how many studs it goes in a second. Returns the function
-- that lets some of them go. wave: where that is now
local function newSpray(wide, tall, fast, seconds)
	local flies, all = v3(0, tall, 0.5 * fast), {}
	for i = 1, 3 do
		local drops = Effects.emitter("glow", SPRAY)
		drops.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.03 * tall, 0.018 * tall), NumberSequenceKeypoint.new(0.7, 0.024 * tall, 0.012 * tall), NumberSequenceKeypoint.new(1, 0) })
		drops.Lifetime, drops.LightEmission, drops.SpreadAngle = NumberRange.new(0.3, 0.65), 0.15, Vector2.new(20, 20)
		drops.Speed, drops.Drag, drops.Acceleration = NumberRange.new(flies.Magnitude * 0.75, flies.Magnitude * 1.15), 0.5, up * -2.6 * tall
		drops.Parent = Effects.makePart(CFrame.new(), v3(wide / 3, 0.1 * tall, 0.02 * tall), seconds + 1)
		all[i] = drops
	end
	return function(wave, on)
		for i, drops in all do
			drops.Parent.CFrame = wave * CFrame.fromMatrix(on((i - 2) * 2 / 3, 1), Vector3.xAxis, flies.Unit)
			drops:Emit(5)
		end
	end
end

-- A wave runs from one place to another, gets higher, curls over and breaks there. from, to: its middle, looking to where it goes. wide
-- and tall: in studs. Returns when it breaks: it goes on for a moment, and its foam runs out over the floor. gone: nobody sees that,
-- because there is another picture by then. torn: see newFoam.
function Surf.breaker(from, to, wide, tall, seconds, parent, gone, torn)
	local holder = Effects.makePart(from, Vector3.one, seconds + FALLS + RUNS + 0.2)
	if parent then holder.Parent = parent end
	local strips, layers, count = {}, {}, math.clamp(math.ceil(wide / STRIP), FEWEST, MOST)
	for i = 1, 2 * count - 1 do
		local seam = i > count
		local middle, half = seam and 2 * (i - count) / count - 1 or (2 * i - 1) / count - 1, (seam and SEAM or 1) / count
		local strip = { hooks = {}, left = middle - half, right = middle + half, seam = seam, last = seam and LIP or END }
		strip.hooks[FOOT] = new("Attachment", {}, holder)
		for n = LIP, strip.last do strip.hooks[n] = new("Attachment", {}, holder) end
		strips[i] = strip
	end
	for k, layer in WATER do
		layers[k] = {}
		for i, strip in strips do
			if strip.seam and k > 1 then break end
			local beam = band(holder, layer.look)
			beam.Attachment0, beam.Attachment1 = strip.hooks[layer[1]], strip.hooks[layer[2]]
			beam.Segments = layer[1] == FOOT and 24 or 1
			if layer.long then beam.TextureLength = layer.long * tall * random:NextNumber(0.9, 1.1) end -- not the same beside each other
			layers[k][i] = beam
		end
	end
	local laps -- how far its strips reach over the next ones: with that there is no slit, but where one sees through them it is a dark line
	local function thin(down) -- the lower its crest is, the more one sees through it
		laps = 0.03 - 0.026 * math.clamp(down * 2 - 1, 0, 1)
		for k, layer in WATER do
			local points, gone = {}, math.clamp(layer.melts and down * layer.melts or down * 2 - 1, 0, 1)
			for i, point in layer.clear.Keypoints do points[i] = NumberSequenceKeypoint.new(point.Time, point.Value + (1 - point.Value) * gone) end
			for _, beam in layers[k] do beam.Transparency = NumberSequence.new(points) end
		end
	end
	thin(0)

	-- Where a place of its cut is, between its ends, which are -1 and 1. size: how high it is, curl: from 0 to 1 it bends over, and up to 2
	-- it falls
	local size, curl = 0, 0
	local function at(x, n)
		local first = curl < 1 and 1 or 2
		local before, after, share = CUTS[first][n], CUTS[first + 1][n], curl - first + 1
		local high = size * (1 - 0.24 * x * x)
		local bow = n > 2 and 0.05 * wide * x * x or 0 -- its ends stay behind, but not on the floor: there its strips couldn't meet then
		return v3(x * wide / 2, (before[2] + (after[2] - before[2]) * share) * high, bow - (before[1] + (after[1] - before[1]) * share) * size)
	end
	local function on(x, share) -- its inner side, from the foot (0) to the lip (1)
		if share == 0 or share == 1 then return at(x, share == 0 and FOOT or LIP) end
		local rest = 1 - share
		return at(x, FOOT) * rest ^ 3 + at(x, 2) * (3 * rest * rest * share) + at(x, 3) * (3 * rest * share * share) + at(x, LIP) * share ^ 3
	end
	local side, over -- from where one looks at it: "front" is its inner side; and how much nearer the foam of its crest counts
	local function draw()
		local far = holder.CFrame:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position).Z / tall
		local now = far < -0.4 and "front" or far < 0.6 and "inside" or "behind"
		if now ~= side then
			side, over = now, now == "behind" and 2 * APART or APART
			for k, layer in WATER do
				local back = layer[1] ~= FOOT
				for i, beam in layers[k] do
					beam.Enabled = side ~= "inside" or not (back or layer.melts) -- there one would see where these end
					beam.ZOffset = (layer.nearer or 0) + (not back and 0 or side == "behind" and APART or -APART) - (strips[i].seam and BELOW or 0)
				end
			end
		end
		for i, strip in strips do
			local places, sides = {}, {}
			for n = FOOT, strip.last do
				local left, right = at(strip.left, n), at(strip.right, n)
				places[n], sides[n] = (left + right) / 2, right - left
			end
			local rises, bends = places[2] - places[FOOT], places[LIP] - places[3]
			sides[LIP] = (sides[LIP] + sides[3]) / 2 -- where the sheet is bent most it counts what is beside the place that pulls at it
			local widths = {}
			for n, hook in strip.hooks do
				if n > LIP then
					hook.CFrame = tie(places[n], places[n] - places[n - 1], sides[n])
				else -- it has to be the way that is exact here, or the strips part from each other further up
					local way = n == FOOT and rises.Unit or bends.Unit
					hook.CFrame = CFrame.fromMatrix(places[n], way, (sides[n] - way * sides[n]:Dot(way)).Unit)
				end
				widths[n] = (1 + laps) * wide * (strip.right - strip.left) / 2 / hook.CFrame.YVector.X
			end
			for k, layer in WATER do
				local beam = layers[k][i]
				if not beam then break end
				beam.Width0, beam.Width1 = widths[layer[1]], widths[layer[2]]
				if layer[1] == FOOT then beam.CurveSize0, beam.CurveSize1 = rises.Magnitude, bends.Magnitude end
			end
		end
	end

	local crest, surge = newFoam(CREST, holder, wide, tall, torn), newFoam(SURGE, holder, wide, tall, torn)
	local spray, sprayed = newSpray(wide, tall, (to.Position - from.Position).Magnitude / seconds, seconds), 0
	local leaves = false -- the next cut takes it away: before the lens it would be an empty wall
	Effects.animate(seconds, function(t)
		size, curl = tall * (0.25 + 0.75 * math.min(1, t * 1.35) ^ 1.2), math.clamp((t - 0.35) / 0.65, 0, 1) ^ 1.6
		holder.CFrame = from:Lerp(to, t)
		draw()
		crest(on, size, curl, 0, over)
		surge(on, size, curl, 0, APART / 2)
		if Effects.covered then Effects.covered(holder.CFrame * on(0, 0.5), wide / 2, 0.1) end -- lines around figures would be drawn over the water
		if gone and t > 0.5 and not leaves then
			leaves = true
			Effects.untilCut(holder)
		end
		if t * seconds > sprayed and holder.Parent then
			sprayed += 0.035
			spray(holder.CFrame, on)
			if random:NextNumber() < 0.25 then Effects.burst(holder.CFrame * (on(random:NextNumber(-1, 1), 1) + up * 0.12 * size), "puff", SPRAY, 1, random:NextNumber(0.2, 0.5) + 0.04 * tall) end
		end
	end)
	if gone then return holder:Destroy() end
	task.spawn(function()
		local sheets = {}
		for i = 1, count do
			sheets[i] = band(holder, { Attachment0 = new("Attachment", {}, holder), Attachment1 = new("Attachment", {}, holder), Color = ColorSequence.new(CLEAR, WHITE), Width0 = wide / count, Width1 = wide / count, Texture = Images.water, TextureLength = 9, TextureSpeed = 0.4 })
		end
		for k, layer in WATER do
			for _, beam in layer.falling and layers[k] or {} do beam.Color = layer.falling end
		end
		local whole, dry = true, 0 -- dry: how much of the foam on its crest is gone
		Effects.animate(FALLS + RUNS, function(t)
			local time = t * (FALLS + RUNS)
			local down, run = math.min(1, time / FALLS), math.max(0, time - FALLS * 0.6) / (FALLS * 0.4 + RUNS)
			local far = 1 - (1 - run) ^ 2.4 -- its foam goes on over the floor, like the last of a wave on a beach
			local reach = 0.42 + 1.9 * far
			local function edge(x) return v3(x * wide / 2, 0, 0.05 * wide * x * x * far - reach * tall * (1 - 0.25 * x * x * far)) end
			size, curl = tall, 1 + down
			if down < 1 then
				thin(down)
				draw()
			elseif whole then
				whole = false
				for _, layer in layers do
					for _, beam in layer do beam.Enabled = false end
				end
			end
			if dry < 1 then
				dry = math.clamp((time - FALLS / 2) / MELTS, 0, 1)
				crest(on, tall * (1 + 0.2 * down), curl, dry, over)
			end
			surge(edge, tall * (1.2 - 0.5 * far), 0, run ^ 1.3, APART / 2)
			local shown = clear({ 0, 1 }, { 0.5, 0.5 + 0.5 * run }, { 1, 0.12 + 0.88 * run ^ 1.5 })
			for i, sheet in sheets do
				local front = edge((2 * i - 1) / count - 1)
				sheet.Attachment0.CFrame = tie(v3(front.X, 0.16, tall * (0.5 - 1.1 * far)), -Vector3.zAxis, Vector3.xAxis)
				sheet.Attachment1.CFrame = tie(v3(front.X, 0.16, front.Z), -Vector3.zAxis, Vector3.xAxis)
				sheet.Transparency = shown
			end
		end)
	end)
	for _ = 1, torn and 1 or 8 do Effects.burst(to * v3(random:NextNumber(-0.45, 0.45) * wide, 0.5, -tall * random:NextNumber(0.7, 1.05)), "puff", SPRAY, 2, random:NextNumber(0.3, 0.9) + 0.05 * tall) end
end

---- Splashes

-- The floor breaks: a dark blue crack, and water shines up from below. size: how far it reaches, in studs
local ABYSS, SHINING = Color3.fromRGB(12, 34, 84), Color3.fromRGB(64, 226, 226)
function Surf.crack(ground, size, seconds)
	local turn, draws = CFrame.Angles(0, random:NextNumber(0, 6), 0), {}
	local off = 0.05 + 0.016 * size
	for i, info in { { v3(off, 0.06, off), ABYSS }, { v3(-off, 0.07, 0), ABYSS }, { v3(0, 0.08, -off), ABYSS }, { v3(0, 0.12, 0), SHINING } } do
		draws[i] = { draw = Strokes.new("Crack", "Gem", info[2], seconds + 0.1), place = CFrame.new(ground + info[1]) * turn, bright = i == 4 }
	end
	task.spawn(Effects.animate, seconds, function(t)
		local wide = size * (0.25 + 0.75 * (1 - (1 - math.min(1, t * seconds / 0.16)) ^ 4))
		local gone = math.clamp((t - 0.62) / 0.38, 0, 1) ^ 1.4
		for _, one in draws do one.draw(one.place, v3(wide, 1, wide), gone, one.bright and 0.5 + math.max(0, 1 - t * 1.7) or 1) end
	end)
end

-- Water jumps up from the floor like a crown, around whoever stands there. It is gone at the next cut, where it could stand right before
-- the camera.
function Surf.splash(parent, ground, size, seconds)
	local folder = new("Folder", { Name = "Splash" }, parent)
	Effects.untilCut(folder)
	task.spawn(WaterFx.splash(folder, ground, CLEAR, size, 0.1), seconds, true)
end

-- Water shoots up out of the floor and falls back, for some seconds.
function Surf.jet(ground, wide, high, seconds)
	local holder = Effects.makePart(CFrame.new(ground), Vector3.one, seconds + 0.1)
	local foot, top = new("Attachment", {}, holder), new("Attachment", {}, holder)
	for i, layer in { { 0.7, 1.1, MIDDLE:Lerp(CLEAR, 0.5), 0.2 }, { 0.36, 0.66, WHITE, 0.05 } } do -- how wide below and above, its colour, how clear
		band(holder, {
			Attachment0 = foot, Attachment1 = top, FaceCamera = true, Width0 = wide * layer[1], Width1 = wide * layer[2], ZOffset = i * 0.1, LightEmission = 0.15,
			Texture = Images.waterFall, TextureLength = high * 0.7, TextureSpeed = 2.4, Color = ColorSequence.new(layer[3], WHITE), Transparency = clear({ 0, 0.7 }, { 0.125, layer[4] }, { 0.7, layer[4] + 0.1 }, { 1, 1 }),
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
