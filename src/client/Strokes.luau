-- Light that weapons leave in the air, and small things for the moves of heroes: the shapes in Shared.Models.Strokes, each in one
-- of the skins that lie beside them. Shapes are made for a reach of one stud and stretched from there. All of it exists only on
-- this player's screen and removes itself.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Effects = require(script.Parent.Effects)
local Pieces = ReplicatedStorage.Shared.Models.Strokes

local Strokes = {}

local rad, v3, turned = math.rad, Vector3.new, CFrame.Angles
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local TINTED = { Wind = true, Gem = true, Shell = true, Drop = true } -- white skins that take a colour
local SPARKS = { -- what flies off a blade: a kind of Effects.burst, and its size
	Fire = { "flame", 0.34 }, Ice = { "shard", 0.45 }, Lightning = { "sparkle", 0.4 }, Light = { "sparkle", 0.45 }, Void = { "glow", 0.6 },
}

local function ease(t, style, direction) return TweenService:GetValue(math.clamp(t, 0, 1), STYLE[style], DIRECTION[direction or "Out"]) end

-- 0 until a time, and from there to 1.
local function late(t, from) return math.clamp((t - from) / (1 - from), 0, 1) end

-- One of the shapes in one of the skins, for some seconds. Returns the function that draws it and its part:
-- draw(spot, stretch, clear, shine). stretch is in studs, a number or a Vector3. clear goes from 0 to 1, which is gone. shine is how
-- many times as bright as usual it is.
function Strokes.new(shape, skin, color, seconds)
	local form = Pieces[shape]
	local part, surface = form:Clone(), Pieces.Skins[skin]:Clone()
	local glow = surface.EmissiveStrength
	if TINTED[skin] then surface.Color = color end
	surface.Parent = part
	part.Transparency = 1
	part.Parent = Effects.makePart(CFrame.new(), Vector3.one)
	Effects.expire(part.Parent, seconds)
	return function(spot, stretch, clear, shine)
		if type(stretch) == "number" then stretch *= Vector3.one end
		part.Size = form.Size * stretch
		part.CFrame = spot * CFrame.new(form.PivotOffset.Position * -stretch)
		part.Transparency = clear or 0
		surface.EmissiveStrength = glow * (shine or 1)
	end, part
end

-- The crescent behind a blade. place is the middle of the swing and looks to where the blow goes. It can also be a function that
-- returns it, for swings that move. info:
--   roll      where the blade comes from, in degrees: 0 from the right, 90 from above, 180 from the left, -90 from below
--   from, to  how far around the place it swings, in degrees, with 0 where the place looks
--   dish      how deep it is, like a bowl, so that it can also be seen from its side
--   fly       how many studs it travels: the ones that a blade throws
--   hang      the share of its time that it stays as it was cut before it flies and grows
--   grow      how much bigger it gets on the way, as a share of its size
--   seconds, sparks (false for none)
--   thin      a slim one, for quick blows
function Strokes.arc(place, skin, color, reach, info)
	info = info or {}
	local seconds, dish = info.seconds or 0.36, info.dish or 0.5
	local from, to, hang = info.from or -75, info.to or 40, info.hang or 0
	local fading = math.max(0.42, hang + (1 - hang) * 0.42)
	local draw = Strokes.new(info.thin and "Sickle" or "Arc", skin, color, seconds + 0.1)
	local kind = info.sparks ~= false and SPARKS[skin]
	local function middle() return type(place) == "function" and place() or place end
	local head, sparks = kind and Effects.makePart(middle(), Vector3.one * 0.6, seconds + 1), nil
	if head then
		sparks = Effects.emitter(kind[1], color, kind[2])
		sparks.Rate, sparks.Enabled = info.thin and 45 or 70, true
		sparks.Parent = head
	end
	task.spawn(Effects.animate, seconds, function(t)
		local swing, gone = ease(t, "Quint"), late(t, hang)
		local spot = middle() * CFrame.new(0, 0, -(info.fly or 0) * gone) * turned(0, 0, rad(info.roll or 0)) * turned(0, rad(from + (to - from) * swing), 0)
		local size = reach * (0.78 + 0.27 * swing) * (1 + (info.grow or 0) * gone)
		draw(spot, v3(size, size * dish, size), late(t, fading) ^ 1.4, 1.7 - 1.1 * (hang > 0 and gone or t))
		if head then
			head.CFrame = spot * CFrame.new(0, 0, -size * 0.95)
			sparks.Enabled = t < 0.4 or info.fly ~= nil and t < 0.8
		end
	end)
end


-- A cut that opens across someone, for a view of it from the front. at is their middle (or a function that returns it), viewer
-- a direction from there to the camera, and tilt (in degrees) where its bow points: 0 to the right of the picture, 90 up. info
-- is that of Strokes.arc; with a negative fly it comes from further out. info.lean lays the bow back by so many degrees, away
-- from the camera: that makes a flat arc of it.
function Strokes.cut(at, viewer, tilt, skin, color, reach, info)
	viewer = viewer.Unit
	local out = CFrame.fromAxisAngle(viewer, rad(tilt)) * -viewer:Cross(Vector3.yAxis).Unit
	local lean = rad(info and info.lean or 0)
	out, viewer = out * math.cos(lean) - viewer * math.sin(lean), viewer * math.cos(lean) + out * math.sin(lean)
	local middle = CFrame.fromMatrix(-out * (reach * 0.86 + (info and info.fly or 0) * 0.8), viewer:Cross(-out), viewer, -out)
	local function place() return middle + (type(at) == "function" and at() or at) end
	Strokes.arc(place, skin, color, reach, setmetatable(info or {}, { __index = { from = -50, to = 62, dish = 0.25 } }))
end

-- A straight cut through the air: a line of light, thick in the middle and pointed at both ends, that shoots from one end to
-- the other and gets thin again. where() is its middle, and its right side is where it goes to. length and width are in studs.
-- info: hang (the share of its time that it stays before it gets thin), grow (how much longer it gets then)
function Strokes.slit(where, color, length, width, seconds, info)
	info = info or {}
	local hang = info.hang or 0.35
	local holder = Effects.makePart(CFrame.new(where().Position), Vector3.one)
	Effects.expire(holder, seconds + 0.1)
	local ends, beams = {}, {}
	for i = 1, 3 do -- where it began, its middle, and how far it has got
		ends[i] = Instance.new("Attachment")
		ends[i].Parent = holder
	end
	for i, layer in { { 1, color, 0.35, 0.5 }, { 0.46, color:Lerp(Color3.new(1, 1, 1), 0.85), 0, 0.2 } } do
		for side = 1, 3, 2 do
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1, beam.Width1 = ends[2], ends[side], 0
			beam.FaceCamera, beam.LightInfluence, beam.LightEmission, beam.Brightness, beam.ZOffset = true, 0, layer[4], 1.2, i * 0.1
			beam.Color, beam.Transparency = ColorSequence.new(layer[2]), NumberSequence.new(layer[3])
			beam.Parent = holder
			beams[beam] = layer[1]
		end
	end
	task.spawn(Effects.animate, seconds, function(t)
		local place, shot, gone = where(), ease(t * seconds / 0.1, "Quad"), late(t, hang)
		local long = length * (1 + (info.grow or 0) * gone) / 2
		holder.CFrame = place
		ends[1].Position, ends[3].Position = v3(-long, 0, 0), v3(long * (2 * shot - 1), 0, 0)
		ends[2].Position = (ends[1].Position + ends[3].Position) / 2
		local thick = width * math.min(1, 0.4 + shot) * (1 - gone ^ 1.6) * (1 + 0.5 * math.max(0, 1 - t * seconds / 0.16))
		for beam, share in beams do beam.Width0 = thick * share end
	end)
end

-- The marks of a claw: three straight cuts side by side, of which the middle one is the longest. For the rest see Strokes.slit.
function Strokes.claw(where, color, length, width, seconds, info)
	for i = -1, 1 do
		local far = math.abs(i)
		local function finger() return where() * CFrame.new(length * -0.05 * far, i * length * 0.115, 0) end
		task.delay(0.016 * far, Strokes.slit, finger, color, length * (1 - 0.2 * far), width * (1 - 0.2 * far), seconds, info)
	end
end

-- A band of light all around a place, whose up points along the axis. It turns by spin degrees while it opens. tall: how high it
-- is, as a share of its reach.
function Strokes.ring(place, skin, color, reach, info)
	info = info or {}
	local seconds, tall = info.seconds or 0.5, info.tall or 0.5
	if Effects.covered then Effects.covered(place.Position, 2.2, seconds * 0.6) end -- whoever it runs around
	local draw = Strokes.new("Ring", skin, color, seconds + 0.1)
	task.spawn(Effects.animate, seconds, function(t)
		local open = ease(t, "Quint")
		local size = reach * (0.45 + 0.6 * open)
		draw(place * turned(0, rad((info.spin or 200) * ease(t, "Cubic")), 0), v3(size, size * tall, size), late(t, 0.45) ^ 1.3, 1.7 - 1.1 * t)
	end)
end

-- A wall of light or flames (Blaze) that runs outwards over the ground and sinks into it. tall is in studs.
function Strokes.wave(ground, skin, color, reach, info)
	info = info or {}
	local seconds, tall = info.seconds or 0.6, info.tall or reach * 0.32
	local draw = Strokes.new("Wave", skin, color, seconds + 0.1)
	local turn = math.random() * 360
	task.spawn(Effects.animate, seconds, function(t)
		local wide = reach * (0.1 + 0.9 * ease(t, "Quart"))
		local high = tall * math.max(0.03, math.sin(math.pi * math.min(1, t ^ 0.5)) ^ 0.8)
		draw(CFrame.new(ground - Vector3.yAxis * high * 0.16) * turned(0, rad(turn + 40 * t), 0), v3(wide, high * 1.16, wide), late(t, 0.5) ^ 1.6, 1.8 - 1.1 * t) -- its lower edge is blurred, so that goes into the ground
	end)
end

-- Light around the point of a weapon that thrusts. where() is its tip, looking to where it goes.
function Strokes.lance(where, skin, color, length, seconds)
	local draw = Strokes.new("Lance", skin, color, seconds + 0.1)
	task.spawn(Effects.animate, seconds, function(t)
		local long = length * (0.5 + 0.5 * ease(t * 3, "Quad"))
		local wide = long * (0.8 + 0.5 * late(t, 0.5))
		draw(where() * CFrame.new(0, 0, long * 0.84) * turned(0, 0, rad(t * 260)), v3(wide, wide, long), late(t, 0.55), 1.8 - t)
	end)
end

-- A shield of ice, as tall as a man, that shoots up before someone, stands for some seconds and melts away. place is its middle and
-- looks away from them. size: half of its height in studs. Once it stands it gets so clear that they can be seen behind it.
function Strokes.aegis(place, size, seconds)
	local draw = Strokes.new("Aegis", "Frost", nil, seconds + 0.1)
	task.spawn(Effects.animate, seconds, function(t)
		local time = t * seconds
		local grown, gone = ease(time / 0.26, "Back"), late(t, 1 - 0.25 / seconds)
		local spot = place * CFrame.new(0, -size * (1 - grown), 0) * turned(0, rad(-70 * (1 - math.min(1, grown))), 0)
		local clear = 0.42 * ease((time - 0.16) / 0.3, "Sine", "InOut")
		draw(spot, size * (0.3 + 0.7 * grown) * (1 + 0.1 * gone), clear + (1 - clear) * gone ^ 1.5, 1 + 3.5 * math.max(0, 1 - time / 0.3) + 2 * gone)
	end)
end

-- A banner of light that unrolls, hangs in the air for some seconds and goes out. top is the middle of its upper edge and looks
-- to where it is seen from.
function Strokes.banner(top, width, seconds)
	local draw = Strokes.new("Banner", "Banner", nil, seconds + 0.1)
	local turn = math.random() * 6
	task.spawn(Effects.animate, seconds, function(t)
		local time = t * seconds
		local long, gone = ease(time / 0.35, "Back"), late(t, 1 - 0.4 / seconds)
		draw(top * turned(rad(2 * math.sin(time * 3 + turn)), 0, 0) + Vector3.yAxis * 0.6 * gone,
			v3(width * (0.6 + 0.4 * ease(time / 0.2, "Quad")), width * math.max(0.02, long), width),
			0.1 + 0.9 * gone, 0.35 + 0.65 * math.max(0, 1 - time / 0.4) + 0.4 * gone)
	end)
end

-- A shape that springs up somewhere, stands there for some seconds and breaks into splinters. where is its place, or a function
-- that returns it. info: turn (how many degrees it turns about its own axis), thick (how deep it is, as a share of its size),
-- splinters (a kind of Effects.burst), into (a place where it goes instead of breaking, getting smaller on the way), shine (how
-- many times as bright as usual it is after the first moment)
function Strokes.stand(shape, skin, where, color, size, seconds, info)
	info = info or {}
	local glow = info.shine or 0.22
	local draw = Strokes.new(shape, skin, color, seconds + 0.1)
	local turn, thick, into = rad(info.turn or 0), info.thick or 1, info.into
	local place
	task.spawn(Effects.animate, seconds, function(t)
		place = type(where) == "function" and where() or where
		local time = t * seconds
		local grown, shine = ease(time / 0.2, "Back"), glow + 0.7 * math.max(0, 1 - time / 0.25)
		local gone = 0
		if into then
			gone = ease(1 - (seconds - time) / 0.26, "Quad", "In")
			place += (into - place.Position) * gone
			grown *= 1 - 0.85 * gone
		else
			gone = 1 - ease((seconds - time) / 0.08, "Quad")
			grown *= 1 + 0.15 * gone
		end
		local wide = size * math.max(0.02, grown)
		draw(place * turned(0, 0, turn * (ease(t, "Cubic") - 0.5)), v3(wide, wide, wide * thick), into and gone ^ 3 or gone, shine + 0.8 * gone)
	end)
	if not into then task.delay(seconds - 0.05, function()
		for _ = 1, 3 do Effects.burst(place * v3(size * (math.random() - 0.5), size * (math.random() - 0.5), 0), info.splinters or "shard", color, 5, 0.6) end
	end) end
end

-- Something small that flies in a bow and is gone when it arrives. from and to are places, or functions that return them for
-- things that move. info: arc (how high the bow is), spin (turns on the way), lean (degrees), facing (true: it turns its face to
-- the camera instead, and only sways), tail (the color of a band of light behind it), shine (how many times as bright as usual it
-- is), wait (seconds before it starts, while it grows). Returns how long it takes.
function Strokes.toss(shape, skin, color, size, from, to, seconds, info)
	info = info or {}
	local wait, whole = info.wait or 0, (info.wait or 0) + seconds
	local draw, part = Strokes.new(shape, skin, color, whole + 0.2)
	local function at(place) return type(place) == "function" and place() or place end
	local turn = math.random() * 360
	if info.tail then
		for i, layer in { { 0.3, info.tail, 0.25, 0.5, 0.26 }, { 0.09, info.tail:Lerp(Color3.new(1, 1, 1), 0.8), 0, 0.3, 0.2 } } do -- width, color, how clear, light it adds, seconds
			local trail = Instance.new("Trail")
			for k = -1, 1, 2 do
				local edge = Instance.new("Attachment")
				edge.Position = v3(0, k * layer[1] * size, 0)
				edge.Parent = part
				trail[k < 0 and "Attachment0" or "Attachment1"] = edge
			end
			trail.Color, trail.Transparency, trail.WidthScale = ColorSequence.new(layer[2]), NumberSequence.new(layer[3], 1), NumberSequence.new(1, 0.1)
			trail.FaceCamera, trail.LightInfluence, trail.LightEmission, trail.Brightness, trail.Lifetime = true, 0, layer[4], 1.2 + i * 0.1, layer[5]
			trail.Parent = part
		end
	end
	task.spawn(Effects.animate, whole, function(t)
		local time = t * whole
		local way = ease((time - wait) / seconds, "Sine", "InOut")
		local spot = at(from):Lerp(at(to), way) + Vector3.yAxis * (info.arc or 0) * math.sin(math.pi * way)
		local grown = ease(time / 0.2, "Back") * (1 - 0.5 * late(way, 0.8))
		local place = CFrame.new(spot) * turned(0, rad(turn + 360 * (info.spin or 1) * t), 0) * turned(rad(info.lean or 0), 0, 0)
		if info.facing then place = CFrame.lookAt(spot, workspace.CurrentCamera.CFrame.Position) * turned(0, 0.35 * math.sin(time * 9 + turn), 0.3 * math.sin(time * 7 + turn)) end
		draw(place, size * math.max(0.02, grown), late(t, 0.94), info.shine)
	end)
	return whole
end

-- Something that falls out of the sky, faster and faster, with a tail of light. It turns its face to the camera. bounce says how
-- it jumps off again: { to (where it is gone), high (of the bow to there), seconds }. Returns how long it falls.
function Strokes.plunge(shape, skin, color, size, from, to, seconds, bounce)
	local whole = seconds + (bounce and bounce.seconds or 0)
	local draw = Strokes.new(shape, skin, color, whole + 0.1)
	local carrier, way = Effects.makePart(CFrame.new(from), Vector3.one, whole + 0.4), to - from
	Effects.tails(carrier, Vector3.zero, -way.Unit, way.Magnitude, size * 1.5, size * 8, color, seconds)
	task.spawn(Effects.animate, whole, function(t)
		local time = t * whole
		local spot, flat, grown = nil, 1, 1
		if time < seconds then
			local x = time / seconds
			spot = from + way * (0.45 * x + 0.55 * x * x)
		elseif bounce then
			local x = (time - seconds) / bounce.seconds
			spot = to:Lerp(bounce.to, x) + Vector3.yAxis * bounce.high * 4 * x * (1 - x)
			flat, grown = 1 - 0.45 * math.max(0, 1 - x / 0.18), 1 + 0.25 * late(x, 0.7)
		else
			spot = to
		end
		carrier.Position = spot
		local facing = CFrame.lookAt(spot, workspace.CurrentCamera.CFrame.Position)
		draw(facing * turned(0, 0.4 * math.sin(time * 11), -time * 9), v3(size, size * flat, size) * grown, not bounce and late(t, 0.92) or 0, 1.4)
	end)
	return seconds
end

-- A band of water, smoke or light that runs along a way: path(s) is the place on it, with s from 0 to 1. width is in studs. info:
--   long            how much of the way it covers at once, as a share
--   picture         one of Images that lies on it and runs with it
--   clear, glow     how clear it is, and how much light it adds to what is behind it (0 to 1)
--   heart           the color of a thin band inside it
--   drops           the color of what drips off it, or nil
local LINKS = 8 -- pieces it is made of
function Strokes.ribbon(path, color, width, seconds, info)
	info = info or {}
	local long = info.long or 0.4
	local holder = Effects.makePart(CFrame.new(path(0)), Vector3.one * 0.4, seconds + 1)
	local knots, bands = {}, {}
	for i = 0, LINKS do
		knots[i] = Instance.new("Attachment")
		knots[i].Parent = holder
	end
	local layers = { { 1, color, info.clear or 0.2, info.glow or 0.3, info.picture } }
	if info.heart then layers[2] = { 0.3, info.heart, 0.1, 0.6 } end
	for n, layer in layers do
		for i = 1, LINKS do
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = knots[i - 1], knots[i]
			beam.FaceCamera, beam.Segments, beam.ZOffset = true, 6, n * 0.05
			beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, layer[4], 1.2
			beam.Color, beam.Transparency = ColorSequence.new(layer[2]), NumberSequence.new(layer[3])
			if layer[5] then beam.Texture, beam.TextureMode, beam.TextureSpeed = layer[5], Enum.TextureMode.Stretch, 2 end
			beam.Parent = holder
			table.insert(bands, { beam = beam, link = i, wide = layer[1] * width })
		end
	end
	local drops = info.drops and Effects.emitter("glow", info.drops, 0.32)
	if drops then
		drops.Rate, drops.Enabled, drops.Acceleration = 70, true, v3(0, -26, 0)
		drops.Parent = holder
	end
	-- Thin where it began, thickest near its head, which is round
	local function thick(x) return math.min(1, 0.1 + x / 0.7) * math.min(1, 0.2 + (1 - x) / 0.16) end
	task.spawn(Effects.animate, seconds, function(t)
		local head, tail = math.min(1, t * (1 + long)), math.max(0, t * (1 + long) - long)
		if t >= 1 then tail = head - 0.001 end
		holder.CFrame = CFrame.new(path(head))
		local places = {}
		for i = 0, LINKS do
			local s = tail + (head - tail) * i / LINKS
			places[i] = path(s)
			local ahead = path(math.min(1, s + 0.01)) - path(math.max(0, s - 0.01))
			knots[i].WorldCFrame = CFrame.lookAlong(places[i], ahead) * turned(0, math.pi / 2, 0)
		end
		local opened = math.min(1, t * seconds / 0.08)
		for _, band in bands do
			local beam, i = band.beam, band.link
			local bow = (places[i] - places[i - 1]).Magnitude / 3
			beam.CurveSize0, beam.CurveSize1 = bow, bow
			beam.Width0, beam.Width1 = band.wide * opened * thick((i - 1) / LINKS), band.wide * opened * thick(i / LINKS)
		end
		if drops then drops.Enabled = head < 1 end
	end)
	task.delay(seconds, function()
		for _, band in bands do band.beam.Enabled = false end
	end)
end

-- A thin line of light from one place to another. It is drawn in the first draws seconds, and goes out at the end of the others.
function Strokes.line(from, to, color, width, draws, seconds)
	local holder = Effects.makePart(CFrame.new(from), Vector3.one, seconds + 0.1)
	local start, tip = Instance.new("Attachment"), Instance.new("Attachment")
	start.Parent, tip.Parent = holder, holder
	local beams = {}
	for i, layer in { { 5, color, 0.65, 0.4 }, { 1, color:Lerp(Color3.new(1, 1, 1), 0.75), 0, 0.3 } } do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = start, tip
		beam.FaceCamera, beam.Segments, beam.ZOffset = true, 1, i * 0.1
		beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, layer[4], 1.4
		beam.Color, beam.Transparency = ColorSequence.new(layer[2]), NumberSequence.new(layer[3])
		beam.Parent = holder
		beams[beam] = layer[1] * width
	end
	task.spawn(Effects.animate, seconds, function(t)
		local time = t * seconds
		tip.Position = (to - from) * math.min(1, time / draws)
		local there = math.clamp((seconds - time) / 0.25, 0, 1)
		for beam, wide in beams do beam.Width0, beam.Width1 = wide * there, wide * there end
	end)
end

-- A ball of light that closes around someone, stays for some seconds and opens out at the end. It is only the side of it that
-- the camera sees: a lens that always looks there. skin: "Shell" has stars on it, "Drop" is one of water. size: its radius.
function Strokes.shell(middle, skin, color, size, seconds)
	local draw = Strokes.new("Shell", skin, color, seconds + 0.1)
	local lean = math.random(-20, 20)
	task.spawn(Effects.animate, seconds, function(t)
		local time = t * seconds
		local grown, gone = ease(time / 0.3, "Back"), late(t, 1 - 0.24 / seconds)
		local spot = CFrame.lookAt(middle, workspace.CurrentCamera.CFrame.Position) * CFrame.new(0, 0, size * -0.45) * turned(0, 0, rad(lean + 14 * time))
		draw(spot, size * (0.3 + 0.7 * grown) * (1 + 0.18 * gone), math.max(1 - time / 0.1, gone ^ 1.3), 1 + 1.6 * math.max(0, 1 - time / 0.4) + gone)
	end)
end

-- A black hole: a ball without any light, and two bands of glowing dust that race around it, one of them across it. middle is a
-- place, or a function that returns it. size is its radius in studs. It opens with a jerk and closes at the end.
function Strokes.hole(middle, color, size, seconds)
	local function at() return CFrame.new(type(middle) == "function" and middle() or middle) end
	local ball = Effects.makePart(at(), Vector3.one * 0.1, seconds + 0.1)
	ball.Shape, ball.Material, ball.Color, ball.Transparency = Enum.PartType.Ball, Enum.Material.SmoothPlastic, Color3.fromRGB(7, 3, 18), 0
	local bands = {}
	for i, info in { { 16, -14, 2.3, 5 }, { 68, 24, 1.75, -7 } } do -- degrees backwards and to the side, reach, turns
		bands[i] = { draw = Strokes.new("Orbit", "Orbit", color, seconds + 0.1), tilt = turned(rad(info[1]), 0, rad(info[2])), reach = info[3], speed = info[4] }
	end
	task.spawn(Effects.animate, seconds, function(t)
		local time = t * seconds
		local wide = size * math.max(0.02, ease(time / 0.32, "Back") * (1 - ease(1 - (seconds - time) / 0.22, "Quad", "In")))
		local place = at()
		ball.Size, ball.CFrame = Vector3.one * 2 * wide * (1 + 0.03 * math.sin(time * 30)), place
		for _, band in bands do
			band.draw(place * band.tilt * turned(0, band.speed * time, 0), wide * band.reach, 0, 1.6)
		end
	end)
end

-- Every shape and every skin once, to keep them loaded (see Warmup).
function Strokes.samples()
	local folder, shapes = Instance.new("Folder"), {}
	for _, item in Pieces:GetChildren() do
		if item:IsA("MeshPart") then table.insert(shapes, item) end
	end
	for i, skin in Pieces.Skins:GetChildren() do
		local part = shapes[(i - 1) % #shapes + 1]:Clone()
		skin:Clone().Parent = part
		part.Parent = folder
	end
	return folder
end

return Strokes
