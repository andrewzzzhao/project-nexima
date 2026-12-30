-- Light that weapons leave in the air, and small things for the moves of heroes: the shapes in Shared.Models.Strokes, each in one
-- of the skins that lie beside them. Shapes are made for a reach of one stud and stretched from there. All of it exists only on
-- this player's screen and removes itself.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Effects = require(script.Parent.Effects)
local Pieces = ReplicatedStorage.Shared.Models.Strokes

local Strokes = {}

local rad, v3, turned = math.rad, Vector3.new, CFrame.Angles
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local POLE = Color3.fromRGB(226, 178, 98) -- of banners
local FROST = Color3.fromRGB(190, 228, 255) -- of snow crystals
local EMBER = Color3.fromRGB(255, 170, 84) -- of what falls into black holes
local TINTED = { Wind = true, Gem = true, Shell = true, Flare = true, Spark = true } -- white skins that take a colour
local SPARKS = { -- what flies off a blade: a kind of Effects.burst, and its size
	Fire = { "flame", 0.34 }, Ice = { "shard", 0.45 }, Lightning = { "sparkle", 0.4 }, Light = { "sparkle", 0.45 }, Void = { "glow", 0.6 },
}

local function ease(t, style, direction) return TweenService:GetValue(math.clamp(t, 0, 1), STYLE[style], DIRECTION[direction or "Out"]) end

-- The outlines of whoever stands behind something bright are away for so long (see Effects.covered).
local function cover(position, reach, seconds)
	if Effects.covered then Effects.covered(position, reach, seconds) end
end

-- 0 until a time, and from there to 1.
local function late(t, from) return math.clamp((t - from) / (1 - from), 0, 1) end

-- Gives a beam soft edges without an end: only the very middle of a round glow, stretched over all of it.
local function soften(beam)
	beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = Images.glow, Enum.TextureMode.Stretch, 0.06, 0
	beam:SetTextureOffset(0.47)
end

-- One of the shapes in one of the skins, for some seconds, or until its holder is destroyed if there are none: that is the parent of
-- its part. Returns the function that draws it, its part and its skin:
-- draw(spot, stretch, clear, shine). stretch is in studs, a number or a Vector3. clear goes from 0 to 1, which is gone. shine is how
-- many times as bright as usual it is. Without a skin it is plain stone in that colour.
function Strokes.new(shape, skin, color, seconds)
	local form = Pieces[shape]
	local part, surface = form:Clone(), skin and Pieces.Skins[skin]:Clone()
	local glow = surface and surface.EmissiveStrength
	if TINTED[skin] then surface.Color = color end
	if surface then surface.Parent = part else part.Color, part.Material = color, Enum.Material.SmoothPlastic end
	part.Transparency = 1
	part.Parent = Effects.makePart(CFrame.new(), Vector3.one)
	if seconds then Effects.expire(part.Parent, seconds) end
	return function(spot, stretch, clear, shine)
		if type(stretch) == "number" then stretch *= Vector3.one end
		part.Size = form.Size * stretch
		part.CFrame = spot * CFrame.new(form.PivotOffset.Position * -stretch)
		part.Transparency = clear or 0
		if surface then surface.EmissiveStrength = glow * (shine or 1) end
	end, part, surface
end

-- Has one of the shapes ready for a picture in which it is large at once (see Effects.foreshow).
function Strokes.foreshow(shape, skin, color, seconds)
	local part, surface = Pieces[shape]:Clone(), Pieces.Skins[skin]:Clone()
	surface.Color, surface.Parent = color, part
	Effects.foreshow(part, seconds)
end

-- How large one of the shapes is before it is stretched.
function Strokes.size(shape) return Pieces[shape].Size end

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
local SHADED = 1.07 -- how much larger the dark edge is
function Strokes.arc(place, skin, color, reach, info)
	info = info or {}
	local seconds, dish = info.seconds or 0.36, info.dish or 0.5
	local from, to, hang = info.from or -75, info.to or 40, info.hang or 0
	local fading = math.max(0.42, hang + (1 - hang) * 0.42)
	local draw = Strokes.new(info.thin and "Sickle" or "Arc", skin, color, seconds + 0.1)
	local shade = not info.thin and Strokes.new("Arc", "Wind", Effects.darker(color), seconds + 0.1) -- its dark edge, without any glow
	local kind = info.sparks ~= false and SPARKS[skin]
	local function middle() return type(place) == "function" and place() or place end
	if not info.thin then cover(middle().Position, reach * 0.5, seconds * 0.6) end
	local head, flying = kind and Effects.makePart(middle(), Vector3.one * 0.6, seconds + 1.2), {}
	if head then
		flying = { Effects.emitter(kind[1], color, kind[2]), Effects.emitter("ember", color, 0.7) } -- some stay in the air, some fall
		for i, sparks in flying do
			sparks.Rate, sparks.Enabled = (info.thin and 45 or 70) / i, true
			sparks.Parent = head
		end
	end
	task.spawn(Effects.animate, seconds, function(t)
		local swing, gone = ease(t, "Quint"), late(t, hang)
		local spot = middle() * CFrame.new(0, 0, -(info.fly or 0) * gone) * turned(0, 0, rad(info.roll or 0)) * turned(0, rad(from + (to - from) * swing), 0)
		local size = reach * (0.78 + 0.27 * swing) * (1 + (info.grow or 0) * gone)
		local clear = late(t, fading) ^ 1.4
		draw(spot, v3(size, size * dish, size), clear, 1.7 - 1.1 * (hang > 0 and gone or t))
		if shade then -- behind it, as seen from the camera
			local back = (spot.Position - workspace.CurrentCamera.CFrame.Position).Unit * 0.25
			shade(spot + back, v3(size * SHADED, size * dish, size * SHADED), 0.3 + 0.7 * clear, 0)
		end
		if head then
			head.CFrame = spot * CFrame.new(0, 0, -size * 0.95)
			for _, sparks in flying do sparks.Enabled = t < 0.4 or info.fly ~= nil and t < 0.8 end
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

-- A crescent that runs along a row of people, upright, with its bow ahead and flames or sparks behind it. from and to are where
-- its bow begins and ends, viewer is a direction to the camera, which sees it from the side.
function Strokes.sweep(from, to, viewer, skin, color, reach, seconds)
	local way = (to - from).Unit
	viewer = (viewer - way * viewer:Dot(way)).Unit
	local facing = CFrame.fromMatrix(Vector3.zero, viewer:Cross(-way), viewer, -way) * turned(0, rad(58), 0)
	local gone, kind = 0.16, SPARKS[skin]
	local head = Effects.makePart(CFrame.new(from), v3(1, reach * 1.1, 1), seconds + 1.2)
	local sparks = Effects.emitter(kind[1], color, kind[2] * 1.5)
	sparks.Rate, sparks.Enabled, sparks.ZOffset = 90, true, -1
	sparks.Parent = head
	local flying = kind[1] == "flame" and Effects.blaze(sparks, color, kind[2] * 1.5) or { sparks }
	for _, layer in { { 1, 0, 0 }, { 1.1, 0.012, 0.35 }, { 1.2, 0.026, 0.62 } } do -- the crescent, and what the eye still sees of it: size, how late, how clear
		local draw = Strokes.new("Arc", skin, color, seconds + gone + 0.2)
		task.spawn(Effects.animate, seconds + gone, function(t)
			local time = t * (seconds + gone) - layer[2]
			local out = math.clamp((time - seconds) / gone, 0, 1)
			local size = reach * layer[1] * (0.5 + 0.5 * ease(time / 0.07, "Quad")) * (1 + 0.25 * out)
			local bow = from:Lerp(to, math.clamp(time / seconds, 0, 1))
			draw(facing + bow - way * size, v3(size, size * 0.4, size), time < 0 and 1 or layer[3] + (1 - layer[3]) * out ^ 1.4, 1.5 - 0.7 * out)
			if layer[2] > 0 then return end
			head.Position = bow - way * reach * 0.3
			for _, other in flying do other.Enabled = time < seconds end
		end)
	end
end

-- A place whose right side is where something goes to: for slits.
function Strokes.along(position, way)
	way = way.Unit
	return CFrame.fromMatrix(position, way, way:Cross(v3(0, 0, 1)):Cross(way).Unit)
end

-- A straight cut through the air: a line of light, thick in the middle and pointed at both ends, that shoots from one end to
-- the other and gets thin again. where() is its middle, and its right side is where it goes to. length and width are in studs.
-- info: hang (the share of its time that it stays before it gets thin), grow (how much longer it gets then), swell (a function
-- that returns how many times as big as that it is right now), edge (a dark colour around it instead of its soft edge), shoots (the
-- seconds until it has got to its other end, 0.1 if it is left out), wipe (true: it doesn't get thin but goes out from where it
-- began to its end), bend (it is curved like a sickle: how far its middle is out to its upper side, as a share of its length).
-- Wide ones have a dark edge of their colour, throw sparks and light up what is near (not with plain). bare: without its soft edge,
-- which looks like a pane of glass around a slit that points at the camera.
local WIDE = 0.3 -- studs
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
	local wide = width >= WIDE and length > 3
	if wide then cover(where().Position, length * 0.35, seconds * 0.6) end
	local layers = { info.edge and { 2, info.edge, 0.1, 0 } or { 2.3, color, 0.74, 0.5 }, { 1, color, 0.1, 0.4 }, { 0.36, color:Lerp(Color3.new(1, 1, 1), 0.9), 0, 0.2 } } -- its edge, the cut, and its white heart
	if info.bare then table.remove(layers, 1) end
	if wide and not info.edge then table.insert(layers, 2, { 1.45, Effects.darker(color), 0.25, 0 }) end
	for i, layer in layers do
		for side = 1, 3, 2 do
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1, beam.Width1 = ends[2], ends[side], 0
			beam.FaceCamera, beam.LightInfluence, beam.LightEmission, beam.Brightness, beam.ZOffset = true, 0, layer[4], 1.2, i * 0.1
			beam.Color, beam.Transparency = ColorSequence.new(layer[2]), NumberSequence.new(layer[3])
			beam.Parent = holder
			beams[beam] = layer[1]
		end
	end
	-- A curved one is a piece of a circle: how far it turns from its middle to an end
	local round = info.bend and 2 * math.atan(2 * info.bend) or 0
	for i, side in { [1] = -1, [3] = 1 } do ends[i].CFrame = turned(0, 0, side > 0 and -round or math.pi + round) end
	task.spawn(Effects.animate, seconds, function(t)
		local place, shot, gone = where(), ease(t * seconds / (info.shoots or 0.1), "Quad"), late(t, hang)
		local swell = info.swell and info.swell() or 1
		local long = length * swell * (1 + (info.grow or 0) * gone) / 2
		holder.CFrame = place
		ends[1].Position, ends[3].Position = v3(long * (2 * (info.wipe and gone or 0) - 1), 0, 0), v3(long * (2 * shot - 1), 0, 0)
		local half = (ends[3].Position.X - ends[1].Position.X) / 2
		ends[2].Position = (ends[1].Position + ends[3].Position) / 2 + v3(0, half * math.tan(round / 2), 0)
		local reach = round ~= 0 and 4 / 3 * math.tan(round / 4) * half / math.sin(round) or 0
		local thick = width * swell * math.min(1, 0.4 + shot) * (1 - gone ^ 1.6) * (1 + 0.5 * math.max(0, 1 - t * seconds / 0.16))
		for beam, share in beams do
			beam.Width0 = thick * share
			beam.CurveSize0, beam.CurveSize1 = beam.Attachment1 == ends[3] and reach or -reach, reach
		end
	end)
	if not wide or info.plain then return end
	local place = where()
	Effects.shed(place.Position, color, 1.4, math.clamp(length, 5, 16), 0.25)
	local sparks = Effects.emitter("ember", color, 0.7)
	sparks.Parent = Effects.makePart(place, v3(length * 0.7, 0.2, 0.2), 1.4)
	sparks:Emit(math.floor(math.clamp(length * 0.9, 4, 14)))
end

-- The marks of a claw: three straight cuts side by side, of which the middle one is the longest. For the rest see Strokes.slit.
function Strokes.claw(where, color, length, width, seconds, info)
	for i = -1, 1 do
		local far = math.abs(i)
		local function finger() return where() * CFrame.new(length * -0.05 * far, i * length * 0.115, 0) end
		task.delay(0.016 * far, Strokes.slit, finger, color, length * (1 - 0.2 * far), width * (1 - 0.2 * far), seconds, setmetatable({ plain = far > 0 }, { __index = info }))
	end
end

-- A band of light all around a place, whose up points along the axis. It turns by spin degrees while it opens. tall: how high it
-- is, as a share of its reach.
function Strokes.ring(place, skin, color, reach, info)
	info = info or {}
	local seconds, tall = info.seconds or 0.5, info.tall or 0.5
	cover(place.Position, 2.2, seconds * 0.6) -- whoever it runs around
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
	cover(ground + Vector3.yAxis * tall * 0.5, reach * 0.75, seconds * 0.5)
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

-- Something that flies through the air in flames. where(time) is its place, looking to where it flies, and how big it is: the
-- radius of its stone, in studs. colors: the flames, from the outside to the inside. heart: what flies in them if it isn't a stone
-- of magma, { shape, skin, how bright, how fast it rolls around its way in radians a second, how far the flames stream behind it,
-- how much of it looks out of them in front, how large and how many the flames are that it leaves behind, 1 is usual }.
-- It should cross the picture: from the front its flames are nothing but circles. When the camera cuts away it is gone.
function Strokes.comet(where, colors, seconds, heart)
	local shape, skin, bright, roll, reach, bare, torn = table.unpack(heart or { "Boulder", "Magma", 1.3 })
	reach, bare, torn = reach or 2.5, bare or 0, torn or 1 -- in sizes of the stone
	local stone, part = Strokes.new(shape, skin, nil, seconds + 0.1)
	local shells, light = {}, Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Parent = colors[2] or EMBER, 1.4, 50, part
	Effects.untilCut(part.Parent)
	if #colors > 0 then
		local tone, _, large = colors[2] or colors[1], where(0)
		local flames, embers = Effects.emitter(tone.G > tone.B and "flame" or "sparkle", tone, large * 0.42 * torn), Effects.emitter("ember", tone, math.clamp(large * 0.4, 0.8, 2))
		colors = { Effects.darker(colors[1]), table.unpack(colors) } -- a dark edge around the flames
		for _, trail in { flames, embers } do -- they stay behind it, torn off, and fall
			trail.Shape, trail.ShapeStyle, trail.ShapeInOut = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeStyle.Volume, Enum.ParticleEmitterShapeInOut.Outward
			trail.Rate, trail.ZOffset, trail.Enabled = trail == flames and 46 * torn or 60, trail == flames and -large or 0, true
			trail.Parent = part
		end
		flames.Lifetime = NumberRange.new(flames.Lifetime.Min * torn, flames.Lifetime.Max * torn)
	end
	for i, flames in colors do
		local draw, shell = Strokes.new("Flare", "Flare", flames, seconds + 0.1)
		shells[i - 1] = draw -- the dark one is number 0
		Effects.untilCut(shell.Parent)
	end
	task.spawn(Effects.animate, seconds, function(t)
		local time = t * seconds
		local place, size = where(time)
		stone(place * (roll and turned(0, 0, time * roll) or turned(time * 7, time * 2, time * 4)), size, 0, bright)
		-- What is see-through is drawn from the back to the front, by where its middle is. All of these have the same one, so
		-- that the flames inside have to be a little nearer to the camera
		local eye = (workspace.CurrentCamera.CFrame.Position - place.Position).Unit
		for i, shell in shells do
			local wide = size * (1.98 - 0.34 * i)
			local long = size * reach * (1 + 0.07 * math.sin(time * 31 + i * 2))
			shell((place + eye * size * 0.12 * i) * CFrame.new(0, 0, size * (bare + 0.09 * i)) * turned(0, 0, time * (6 + 3 * i) * (i % 2 == 0 and -1 or 1)), v3(wide, wide, long), 0, 1.15)
		end
	end)
end

-- The ground breaks open around a place, and light comes out of the cracks. skin: "Magma" has the colours of fire, "Gem" takes a
-- color. size: how far they reach, in studs. After some seconds the light goes out.
function Strokes.crack(ground, skin, color, size, seconds)
	local draw = Strokes.new("Crack", skin, color, seconds + 0.1)
	local place = CFrame.new(ground + Vector3.yAxis * 0.09) * turned(0, math.random() * 6, 0)
	task.spawn(Effects.animate, seconds, function(t)
		local wide = size * (0.25 + 0.75 * ease(t * seconds / 0.16, "Quint"))
		draw(place, v3(wide, 1, wide), late(t, 0.62) ^ 1.4, 0.7 + 2.4 * math.max(0, 1 - t * 1.7))
	end)
end

-- A firework that opens around a place: white at first and then in its color. Its streaks fall and go out. size: how far they
-- fly. inner: the color of a smaller one inside it.
function Strokes.bloom(at, color, size, seconds, inner)
	local turn = turned(math.random() * 6, math.random() * 6, 0)
	turn = turned(0, math.random() * 6, 0) * turn:Lerp(CFrame.identity, 0.9) -- they all fall down, but no two are the same
	for i, ring in { { color, 1 }, inner and { inner, 0.55 } } do
		local draw, _, surface = Strokes.new("Bloom", "Spark", color, seconds + 0.1)
		task.spawn(Effects.animate, seconds, function(t)
			local time = t * seconds
			local open, falls = ease(t / 0.55, "Quart"), late(t, 0.3)
			local wide = size * ring[2] * (0.1 + 0.9 * open)
			surface.Color = Color3.new(1, 1, 1):Lerp(ring[1], math.clamp((time - 0.05 * i) / 0.14, 0, 1))
			draw(CFrame.new(at - Vector3.yAxis * size * 0.3 * falls * falls) * turn, v3(wide, wide * (1 + 0.16 * falls), wide), late(t, 0.5) ^ 1.7, 0.75 + 2.6 * (1 - t) ^ 3)
		end)
	end
	-- Its sparks go on falling when it is out
	Effects.burst(at, "ember", color, math.floor(math.clamp(size * 1.6, 8, 26)), math.clamp(size * 0.09, 0.7, 2.4))
	Effects.shed(at, color, 1.6, math.clamp(size * 1.6, 10, 34), 0.3)
end

-- Something that shoots up out of the ground, stands there for some seconds and sinks back into it. place: its foot. info:
--   grows    seconds until it stands
--   from     where it comes from instead, in studs above its place: it falls down from there
--   ends     "sink" (as it is without it), "fade", "break": it flies to splinters, "cut": it is there until the camera cuts, or
--            "stay": somebody else takes it away
--   shine    how many times as bright as usual it is once it stands
function Strokes.rise(shape, skin, color, place, size, seconds, info)
	info = info or {}
	local grows, glow = info.grows or 0.16, info.shine or 1
	local draw, part = Strokes.new(shape, skin, color, seconds + 0.1)
	if type(size) == "number" then size *= Vector3.one end
	local whole = info.ends == "cut" or info.ends == "stay" or info.ends == "break"
	if info.ends == "cut" then Effects.untilCut(part.Parent) end
	if info.ends == "break" then task.delay(seconds, function()
		part.Transparency = 1
		for i = 1, 2 do Effects.burst((place * CFrame.new(0, size.Y * (0.4 * i - 0.1), 0)).Position, "shard", color, 4, 0.3 + 0.1 * size.Y) end
	end) end
	task.spawn(Effects.animate, seconds, function(t)
		local time = t * seconds
		local up = info.from and ease(time / grows, "Quad", "In") or ease(time / grows, "Back")
		local gone = whole and 0 or ease(1 - (seconds - time) / 0.3, "Quad", "In")
		local spot, stretch = place, size
		if info.from then
			local after = math.max(0, time - grows) -- it bounces a little where it lands
			spot *= CFrame.new(0, info.from * (1 - up) + (after > 0 and math.abs(math.sin(after * 24)) * math.exp(-after * 13) * size.Y * 0.1 or 0), 0)
		else
			stretch = v3(size.X * (0.7 + 0.3 * up), size.Y * math.max(0.02, up), size.Z * (0.7 + 0.3 * up))
		end
		if info.ends ~= "fade" then stretch *= v3(1, 1 - 0.97 * gone, 1) end
		draw(spot, stretch, info.ends == "fade" and gone or 0, glow * (1 + 2.5 * math.max(0, 1 - math.max(0, time - grows) / 0.25) * (time > grows * 0.6 and 1 or 0)))
	end)
	return part
end

-- Ice that something heavy brings out of the ground where it comes down: small fangs all around that place, leaning outwards, which
-- sink back after some seconds. reach: how far out they stand, in studs. info: count, seconds, color
local THORNS = { "Needles", "Fang", "Twins", "Fang", "Stump" }
function Strokes.thorns(place, skin, color, reach, info)
	local count, seconds = info.count or 6, info.seconds or 2
	for i = 1, count do
		local out = place * turned(0, rad(360 * (i + 0.3 * (i % 2)) / count), 0) * CFrame.new(0, -0.05, -reach) * turned(rad(-24), 0, 0)
		local part = Strokes.rise(THORNS[i % #THORNS + 1], skin, color, out, reach * (0.18 + 0.07 * (i % 3)), seconds + 0.12 * (i % 3), { grows = 0.09, shine = 0.4 })
		part:FindFirstChildOfClass("SurfaceAppearance").Color = info.color or color
	end
end

-- A shield of clear ice: a snow crystal opens, turns and becomes it. It stands for some seconds and goes out. place is its middle
-- and looks away from whoever it protects. size: half of its height in studs.
function Strokes.aegis(place, size, seconds)
	local flake, shield = Strokes.new("Flake", "Gem", FROST, seconds + 0.1), Strokes.new("Aegis", "Pane", nil, seconds + 0.1)
	local crest = CFrame.new(0, size * 0.1, size * -0.37) -- where the crystal on the shield is, 0.4 times as big as the shield
	task.spawn(Effects.animate, seconds, function(t)
		local time = t * seconds
		local opened, becomes, gone = ease(time / 0.13, "Back"), ease((time - 0.17) / 0.17, "Back"), late(t, 1 - 0.2 / seconds)
		local bright = math.max(0, 1 - math.max(0, time - 0.17) / 0.35)
		flake(place * crest * turned(0, 0, rad(240 * (1 - ease(time / 0.24, "Sine")))), size * math.max(0.02, 1.5 * opened - 1.1 * math.min(1, becomes)), becomes >= 1 and 1 or 0, 0.3)
		shield(place, size * math.max(0.02, becomes) * (1 + 0.1 * gone), becomes <= 0 and 1 or gone ^ 1.5, 1 + 1.2 * bright + 1.5 * gone)
	end)
end

-- A banner of light that unrolls from its pole, swings out, hangs in the air for some seconds and goes out. top is the middle of
-- its upper edge and looks to where it is seen from.
function Strokes.banner(top, width, seconds)
	local draw = Strokes.new("Banner", "Banner", nil, seconds + 0.1)
	local turn = math.random() * 6
	local pole = Effects.makePart(top, v3(0.1, 0.17, 0.17), seconds + 0.1)
	pole.Shape, pole.Material, pole.Color = Enum.PartType.Cylinder, Enum.Material.SmoothPlastic, POLE
	task.spawn(Effects.animate, seconds, function(t)
		local time = t * seconds
		local long, gone = ease(time / 0.35, "Back"), late(t, 1 - 0.3 / seconds)
		local swing = time > 0.2 and 15 * math.exp((0.2 - time) * 4.5) * math.sin((time - 0.2) * 13) or 0 -- when it has reached its length
		local place = top + Vector3.yAxis * 0.6 * gone
		draw(place * turned(rad(swing + 2.4 * math.sin(time * 3 + turn)), 0, rad(1.6 * math.sin(time * 2.3 + turn))),
			v3(width * (0.6 + 0.4 * ease(time / 0.2, "Quad")), width * math.max(0.02, long), width),
			0.06 + 0.94 * gone, 0.3 + 0.6 * math.max(0, 1 - time / 0.3) + 0.3 * gone)
		pole.Size, pole.CFrame, pole.Transparency = v3(width * 1.25 * ease(time / 0.16, "Quad"), 0.17, 0.17), place, gone
	end)
end

-- A shape that springs up somewhere, stands there for some seconds and breaks into splinters. where is its place, or a function
-- that returns it. info: turn (how many degrees it turns about its own axis), thick (how deep it is, as a share of its size),
-- splinters (a kind of Effects.burst), into (a place where it goes instead of breaking, getting smaller on the way), cut (true: it
-- is gone with the next cut), shine (how many times as bright as usual it is after the first moment)
function Strokes.stand(shape, skin, where, color, size, seconds, info)
	info = info or {}
	local glow = info.shine or 0.22
	local draw, part = Strokes.new(shape, skin, color, seconds + 0.1)
	local turn, thick, into = rad(info.turn or 0), info.thick or 1, info.into
	local place
	if info.cut then Effects.untilCut(part.Parent) end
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
	if not into and not info.cut then task.delay(seconds - 0.05, function()
		for _ = 1, 3 do Effects.burst(place * v3(size * (math.random() - 0.5), size * (math.random() - 0.5), 0), info.splinters or "shard", color, 5, 0.6) end
	end) end
end

-- A band of light that follows a part. at: where on the part it begins, seconds: how long it is.
function Strokes.tail(part, at, color, size, seconds)
	for i, layer in { { 0.3, color, 0.25, 0.5, 1 }, { 0.09, color:Lerp(Color3.new(1, 1, 1), 0.8), 0, 0.3, 0.77 } } do -- width, color, how clear, light it adds, length
		local trail = Instance.new("Trail")
		for k = -1, 1, 2 do
			local edge = Instance.new("Attachment")
			edge.Position = at + v3(0, k * layer[1] * size, 0)
			edge.Parent = part
			trail[k < 0 and "Attachment0" or "Attachment1"] = edge
			trail.Destroying:Connect(function() edge:Destroy() end)
		end
		trail.Color, trail.Transparency, trail.WidthScale = ColorSequence.new(layer[2]), NumberSequence.new(layer[3], 1), NumberSequence.new(1, 0.1)
		trail.FaceCamera, trail.LightInfluence, trail.LightEmission, trail.Brightness, trail.Lifetime = true, 0, layer[4], 1.2 + i * 0.1, seconds * layer[5]
		trail.Name = "Tail"
		trail.Parent = part
	end
end

-- The wake of something fast: a band of light along the way that it came in the last so many seconds. It is one smooth curve,
-- however few pictures a second there are, and runs out to a point. where returns the place it is at now. links: of how many pieces it is
-- made, for ways that are nearly straight. Returns what ends the wake: then it runs into the place where that happens. It is gone with
-- the next cut of the camera at the latest. smoke: a dark colour, if it is no light but a veil that
-- gets clearer and darker towards its end.
function Strokes.wake(where, color, width, seconds, links, smoke)
	links = links or 10
	local holder = Effects.makePart(CFrame.new(where()), Vector3.one * 0.2)
	Effects.untilCut(holder)
	local knots, bands, trace, ended = {}, {}, {}, nil -- trace: { when, where }, the newest last
	for i = 0, links do
		knots[i] = Instance.new("Attachment")
		knots[i].Parent = holder
	end
	-- What shines around it, the band, and its white heart: { width, color, how clear }. All of them fade out to their edges, so that it is
	-- never a flat lath. They add no light to what is behind them: before a bright sky all of it would be white
	local layers = smoke and { { 2.6, smoke:Lerp(color, 0.2), 0.3 }, { 1.2, color, 0.3 } } or { { 2.8, Color3.new(color.R, color.G * 0.78, color.B * 0.4), 0.5 }, { 1.6, Color3.new(color.R, color.G * 0.93, color.B * 0.6), 0 }, { 0.7, color:Lerp(Color3.new(1, 1, 1), 0.85), 0 } }
	for n, layer in layers do
		for i = 1, links do
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = knots[i - 1], knots[i]
			beam.FaceCamera, beam.Segments, beam.ZOffset = true, 12, n * 0.05 -- with fewer one sees where its links meet
			beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, 0, 1
			beam.Color, beam.Transparency = ColorSequence.new(layer[2]), NumberSequence.new(layer[3])
			if smoke then
				local from, to = ((i - 1) / links) ^ 0.6, (i / links) ^ 0.6
				beam.Color = ColorSequence.new(smoke:Lerp(layer[2], from), smoke:Lerp(layer[2], to))
				beam.Transparency = NumberSequence.new(1 - (1 - layer[3]) * from, 1 - (1 - layer[3]) * to)
			end
			soften(beam)
			beam.Parent = holder
			table.insert(bands, { beam = beam, link = i, wide = layer[1] * width })
		end
	end
	-- Where it was at a time: between two pictures it went in a bow, too
	local function was(time)
		local k = 1
		while k < #trace - 1 and trace[k + 1][1] < time do k += 1 end
		local a, b = trace[k], trace[math.min(k + 1, #trace)]
		local long = b[1] - a[1]
		if time <= a[1] or long <= 0 then return a[2] end
		local function speed(i)
			local before, after = trace[math.max(i - 1, 1)], trace[math.min(i + 1, #trace)]
			return (after[2] - before[2]) / (after[1] - before[1])
		end
		local t = math.min(1, (time - a[1]) / long)
		local rest = 1 - t
		return a[2] * (1 + 2 * t) * rest * rest + b[2] * (3 - 2 * t) * t * t + (speed(k) * rest - speed(k + 1) * t) * t * rest * long
	end
	task.spawn(function()
		while holder.Parent and not (ended and os.clock() - ended >= seconds) do
			local now = os.clock()
			if not ended and (not trace[1] or now > trace[#trace][1]) then table.insert(trace, { now, where() }) end
			while #trace > 3 and trace[3][1] < now - seconds do table.remove(trace, 1) end
			local head, tail = ended or now, math.max(now - seconds, trace[1][1])
			local places, far = {}, 0
			for i = 0, links do
				places[i] = was(tail + (head - tail) * i / links)
				if i > 0 then far += (places[i] - places[i - 1]).Magnitude end
			end
			local full = math.min(1, far / (4 * width)) -- while it hardly moves there is hardly any
			local eye, sizes = workspace.CurrentCamera.CFrame.Position, {}
			for i = 0, links do
				local ahead = places[math.min(links, i + 1)] - places[math.max(0, i - 1)]
				ahead = ahead.Magnitude > 1e-3 and ahead.Unit or Vector3.xAxis
				knots[i].WorldCFrame = CFrame.lookAlong(places[i], ahead) * turned(0, math.pi / 2, 0)
				-- It runs out to a point, and where it flies towards the lens a wide one would break into triangles
				sizes[i] = full * (i / links) ^ 0.8 * (0.35 + 0.65 * ahead:Cross((places[i] - eye).Unit).Magnitude)
			end
			for _, band in bands do
				local beam, i = band.beam, band.link
				local bow = (places[i] - places[i - 1]).Magnitude / 3
				beam.CurveSize0, beam.CurveSize1 = bow, bow
				beam.Width0, beam.Width1 = band.wide * sizes[i - 1], band.wide * sizes[i]
			end
			RunService.PreRender:Wait()
		end
		holder:Destroy()
	end)
	return function() ended = ended or os.clock() end
end

-- A star that floats somewhere until the returned function lets it go out. It rises and sinks a little, and shines on what is near.
-- where returns its place, or nothing when there is none any more. there: it has been there before and doesn't grow first. cut: it is gone
-- with the next cut at the latest.
function Strokes.hover(where, color, size, there, cut)
	local draw, part = Strokes.new("Star", "Gem", color)
	local holder = part.Parent
	if cut then Effects.untilCut(holder) end
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Brightness = color, 7, 0
	lamp.Parent = part
	local began, ended = os.clock(), nil
	task.spawn(function()
		local place = where()
		while place and not (ended and os.clock() - ended > 0.12) do
			local time = os.clock() - began
			local grown = (there and 1 or ease(time / 0.4, "Back")) * (ended and math.max(0, 1 - (os.clock() - ended) / 0.12) or 1)
			local breath = math.sin(time * 2.4)
			local spot = place + Vector3.yAxis * 0.12 * breath
			local facing = CFrame.lookAt(spot, workspace.CurrentCamera.CFrame.Position) * turned(0, 0.5 * math.sin(time * 1.7), 0.16 * math.sin(time * 1.1))
			draw(facing, size * math.max(0.02, grown) * (1 + 0.05 * breath), 0, 1.1 + 0.25 * breath)
			lamp.Brightness = 0.55 * math.clamp(grown, 0, 1) * (1 + 0.2 * breath)
			RunService.PreRender:Wait()
			place = holder.Parent and where()
		end
		holder:Destroy()
	end)
	return function() ended = ended or os.clock() end
end

-- Something small that flies in a bow and is gone when it arrives. from and to are places, or functions that return them for
-- things that move. info: arc (how high the bow is), bow (a Vector3: how far it goes out of its way), spin (turns on the way),
-- lean (degrees), facing (true: it turns its face to the camera instead, and only sways), tail (the color of a band of light
-- behind it) and wide (how wide that is, as a share of what is usual), wake (seconds: a smooth wake of its colour behind it instead,
-- pointed from the first moment, for large ones), shine (how many times as bright as usual it is), wait (seconds before it starts,
-- while it grows), cut (true: it is gone with the next cut of the camera). Returns how long it takes.
function Strokes.toss(shape, skin, color, size, from, to, seconds, info)
	info = info or {}
	local wait, whole = info.wait or 0, (info.wait or 0) + seconds
	local draw, part = Strokes.new(shape, skin, color, whole + 0.2)
	if info.cut then Effects.untilCut(part.Parent) end
	local function at(place) return type(place) == "function" and place() or place end
	local turn = math.random() * 360
	if info.tail then Strokes.tail(part, Vector3.zero, info.tail, size * (info.wide or 1), 0.26) end
	local function where(way) return at(from):Lerp(at(to), way) + (info.bow or Vector3.yAxis * (info.arc or 0)) * math.sin(math.pi * way) end
	if info.wake then
		local began = os.clock() + wait
		task.delay(whole, Strokes.wake(function() return where(ease((os.clock() - began) / seconds, "Sine", "InOut")) end, color, size * 0.5 * (info.wide or 1), info.wake, 7))
	end
	task.spawn(Effects.animate, whole, function(t)
		local time = t * whole
		local way = ease((time - wait) / seconds, "Sine", "InOut")
		local spot = where(way)
		local grown = ease(time / 0.2, "Back") * (1 - (info.shrink or 0.5) * late(way, info.since or 0.8))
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
	Effects.tails(carrier, Vector3.zero, -way.Unit, way.Magnitude, size * 1.2, 4 + size * 2, color, seconds)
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

-- A band of smoke or light that runs along a way: path(s) is the place on it, with s from 0 to 1. width is in studs. info:
--   long            how much of the way it covers at once, as a share
--   clear, glow     how clear it is, and how much light it adds to what is behind it (0 to 1)
--   soft            the color of its soft edge, if it isn't the same
--   heart           the color of a thin band inside it
--   point           over which share of it its head gets thin. Without it the head is round
local LINKS = 8 -- pieces it is made of
function Strokes.ribbon(path, color, width, seconds, info)
	info = info or {}
	local long, point, glow = info.long or 0.4, info.point or 0.16, info.glow or 0.3
	local holder = Effects.makePart(CFrame.new(path(0)), Vector3.one * 0.4, seconds + 1)
	local knots, bands = {}, {}
	for i = 0, LINKS do
		knots[i] = Instance.new("Attachment")
		knots[i].Parent = holder
	end
	local layers = { { 2.6, info.soft or color, 0.35, glow }, { 1, color, info.clear or 0.2, glow } } -- a soft edge, and the band
	if info.heart then table.insert(layers, { 0.3, info.heart, 0.1, 0.6 }) end
	for n, layer in layers do
		for i = 1, LINKS do
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = knots[i - 1], knots[i]
			beam.FaceCamera, beam.Segments, beam.ZOffset = true, 6, n * 0.05
			beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, layer[4], 1.2
			beam.Color, beam.Transparency = ColorSequence.new(layer[2]), NumberSequence.new(layer[3])
			if n == 1 then soften(beam) end
			beam.Parent = holder
			table.insert(bands, { beam = beam, link = i, wide = layer[1] * width })
		end
	end
	task.spawn(Effects.animate, seconds, function(t)
		local head, tail = math.min(1, t * (1 + long)), math.max(0, t * (1 + long) - long)
		if t >= 1 then tail = head - 0.001 end
		holder.CFrame = CFrame.new(path(head))
		local opened, places, sizes = math.min(1, t * seconds / 0.08), {}, {}
		for i = 0, LINKS do places[i] = path(tail + (head - tail) * i / LINKS) end
		for i = 0, LINKS do
			local ahead, x = places[math.min(LINKS, i + 1)] - places[math.max(0, i - 1)], i / LINKS
			knots[i].WorldCFrame = CFrame.lookAlong(places[i], ahead.Magnitude > 1e-3 and ahead.Unit or Vector3.yAxis) * turned(0, math.pi / 2, 0)
			-- Thickest near its head, and thin where it began
			sizes[i] = opened * math.min(1, 0.1 + x / 0.7) * (info.point and math.min(1, 0.04 + ((1 - x) / point) ^ 0.8) or math.min(1, 0.2 + (1 - x) / point))
		end
		for _, band in bands do
			local beam, i = band.beam, band.link
			local bow = (places[i] - places[i - 1]).Magnitude / 3
			beam.CurveSize0, beam.CurveSize1 = bow, bow
			beam.Width0, beam.Width1 = band.wide * sizes[i - 1], band.wide * sizes[i]
		end
	end)
	task.delay(seconds, function()
		for _, band in bands do band.beam.Enabled = false end
	end)
end

-- Thin wisps of smoke that are pulled up behind somebody: count of them, so many studs high, side by side over reach studs to
-- the left and to the right of the middle. Behind is where the camera doesn't look from.
function Strokes.wisps(ground, color, count, high, reach, seconds)
	local away = ((ground - workspace.CurrentCamera.CFrame.Position) * v3(1, 0, 1)).Unit
	cover(ground + Vector3.yAxis * high * 0.4, reach + 0.6, seconds * 0.7)
	local holder = Effects.makePart(CFrame.fromMatrix(ground, away:Cross(Vector3.yAxis), Vector3.yAxis), Vector3.one, seconds + 0.3)
	for i = 1, count do
		local x, tall, turn = ((i - 0.5) / count * 2 - 1) * reach, high * (0.62 + 0.19 * (i * 2 % 3)), math.random() * 6
		local low, top, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		low.Parent, top.Parent = holder, holder
		beam.Attachment0, beam.Attachment1, beam.FaceCamera, beam.Segments = low, top, true, 12
		beam.Texture, beam.TextureMode, beam.TextureSpeed = Images.glow, Enum.TextureMode.Stretch, 0
		beam.Color, beam.Transparency = ColorSequence.new(color), NumberSequence.new(0)
		beam.LightInfluence, beam.LightEmission, beam.Brightness, beam.ZOffset = 0, 0, 1, -0.4
		beam.Parent = holder
		local function at(s) -- where it is at a share of its height
			return CFrame.new(x * (1 - 0.35 * s) + 0.4 * math.sin(turn + s * 6), tall * s, -0.8) * turned(0, 0, math.pi / 2 - 0.9 * math.cos(turn + s * 6))
		end
		local late0 = i * 2 % 3 * 0.12
		task.spawn(Effects.animate, seconds, function(t)
			local time = math.clamp((t - late0) / (1 - late0), 0, 1)
			local head, tail = ease(time / 0.75, "Quad"), ease((time - 0.25) / 0.75, "Quad", "In")
			low.CFrame, top.CFrame = at(tail), at(head)
			local bow = tall * (head - tail) / 3
			beam.CurveSize0, beam.CurveSize1 = bow, bow
			local wide = 1.5 * math.min(1, time / 0.12) * (1 - 0.75 * time)
			beam.Width0, beam.Width1 = wide, wide * 0.7
		end)
	end
end

-- A thin line of light from one place to another. It is drawn in the first draws seconds, and goes out at the end of the others.
function Strokes.line(from, to, color, width, draws, seconds)
	local holder = Effects.makePart(CFrame.new(from), Vector3.one, seconds + 0.1)
	local beams = {}
	-- A soft glow, longer than the line so that its ends don't fade, and the line itself
	for i, layer in { { width * 8, color, 0.25, Images.glow }, { width, color:Lerp(Color3.new(1, 1, 1), 0.8), 0 } } do
		local start, tip, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		start.Parent, tip.Parent = holder, holder
		beam.Attachment0, beam.Attachment1 = start, tip
		beam.FaceCamera, beam.Segments, beam.ZOffset = true, 1, i * 0.1
		beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, 0.35, 1.4
		beam.Color, beam.Transparency = ColorSequence.new(layer[2]), NumberSequence.new(layer[3])
		if layer[4] then beam.Texture, beam.TextureMode, beam.TextureSpeed = layer[4], Enum.TextureMode.Stretch, 0 end
		beam.Parent = holder
		beams[beam] = { start = start, tip = tip, wide = layer[1], over = layer[4] and 0.3 or 0 }
	end
	task.spawn(Effects.animate, seconds, function(t)
		local time = t * seconds
		local way = (to - from) * math.min(1, time / draws)
		local there = math.clamp((seconds - time) / 0.25, 0, 1)
		for beam, info in beams do
			info.start.Position, info.tip.Position = way * -info.over, way * (1 + info.over)
			beam.Width0, beam.Width1 = info.wide * there, info.wide * there
		end
	end)
end

-- The light of a star, with four points, that always faces the camera. It flares up, stays and goes out. size: in studs. place can
-- be a function that returns it, for something that moves.
function Strokes.glint(place, color, size, seconds)
	local moves = type(place) == "function"
	local holder = Effects.makePart(CFrame.new(moves and place() or place), Vector3.one, seconds + 0.1)
	local gui, label = Instance.new("BillboardGui"), Instance.new("ImageLabel")
	gui.LightInfluence, gui.Brightness = 0, 2.4
	label.BackgroundTransparency, label.Size = 1, UDim2.fromScale(1, 1)
	label.Image, label.ImageColor3 = Images.sparkle, color:Lerp(Color3.new(1, 1, 1), 0.5)
	label.Parent = gui
	gui.Parent = holder
	task.spawn(Effects.animate, seconds, function(t)
		local time = t * seconds
		local wide = size * math.min(1, time / 0.06) * (1 + 1.1 * math.max(0, 1 - time / 0.24)) * math.clamp((seconds - time) / 0.16, 0, 1) * (1 + 0.08 * math.sin(time * 17))
		gui.Size = UDim2.fromScale(wide, wide)
		if moves then holder.Position = place() end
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

-- A soap bubble that rises out of the ground around somebody, closes over them and wobbles for a moment. All there is of it is a thin
-- rim, pink on one side and blue on the other, which runs around it, and light at its upper left. At the end it opens out, or it is gone
-- with the next cut. where returns its middle. size: its radius.
local PINK, CYAN = Color3.fromRGB(255, 150, 214), Color3.fromRGB(110, 226, 255)
function Strokes.bubble(where, size, seconds)
	local holder = Effects.makePart(CFrame.new(where()), Vector3.one, seconds + 0.2)
	local gui, sides = Instance.new("BillboardGui"), {}
	Effects.untilCut(holder)
	gui.LightInfluence, gui.Brightness, gui.StudsOffset = 0, 1.7, v3(0, 0, size * 0.5)
	for i, layer in { { 1.11, PINK, 0 }, { 1.05, CYAN, 180 }, { 0.2, Color3.new(1, 1, 1) } } do -- how wide, its colour, and on which side it is
		local label = Instance.new("ImageLabel")
		label.BackgroundTransparency, label.Image, label.ImageColor3, label.ZIndex = 1, layer[3] and Images.ring or Images.glow, layer[2], i
		label.AnchorPoint, label.Position, label.Size = Vector2.one / 2, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(layer[1], layer[1])
		if not layer[3] then label.Position, label.Size, label.Rotation = UDim2.fromScale(0.2, 0.22), UDim2.fromScale(layer[1], layer[1] * 0.4), -50 end -- small and at the edge: it must not lie over a face
		if layer[3] then
			local side = Instance.new("UIGradient")
			side.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 0.1), NumberSequenceKeypoint.new(0.75, 0.9), NumberSequenceKeypoint.new(1, 1) })
			side.Parent = label
			sides[side] = layer[3]
		end
		label.Parent = gui
	end
	gui.Parent = holder
	task.spawn(Effects.animate, seconds, function(t)
		local time = t * seconds
		local gone = late(t, 1 - 0.14 / seconds)
		local wide, risen = 2.18 * size * (1 + 0.14 * gone), ease(time / 0.26, "Back")
		local wobble = 0.05 * math.sin((time - 0.2) * 21) * math.exp(-4 * math.max(0, time - 0.2)) * math.min(1, time / 0.2)
		holder.Position = where() - Vector3.yAxis * wide / 2 * (1 - risen)
		gui.Size = UDim2.fromScale(wide * (1 + wobble + 0.16 * math.max(0, 1 - risen)), wide * math.max(0.03, risen - wobble))
		for side, turn in sides do side.Rotation = turn + 40 + 130 * time end
		for i, label in gui:GetChildren() do label.ImageTransparency = math.max(1 - time / 0.08, gone, i == 3 and 0.4 or 0.2) end
	end)
end

-- A black hole: a ball without any light in it, with a thin edge of fire. Light whirls into it on a slanted way, in crescents of
-- two colours, and streaks from all around. It opens with a jerk, and at the end it falls into itself. middle is a place, or a
-- function that returns it. size: the radius of the ball, or a function, too. pull: how far away the streaks begin, in such radii;
-- none without it.
function Strokes.hole(middle, color, size, seconds, pull)
	local function at() return type(middle) == "function" and middle() or middle end
	local function big() return type(size) == "function" and size() or size end
	local holder = Effects.makePart(CFrame.new(at()), Vector3.one, seconds + 0.1)
	local function ball(shade)
		local part = Instance.new("Part")
		part.Shape, part.Material, part.Color = Enum.PartType.Ball, Enum.Material.Neon, shade
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
		part.Parent = holder
		return part
	end
	local edge, night = ball(Effects.neon(EMBER)), ball(Color3.new())
	local whirl = {}
	local function slant() -- the way on which light falls into it: always seen a little from above
		local eye = workspace.CurrentCamera.CFrame.Position
		return CFrame.lookAt(at(), eye).Rotation * turned(0, 0, rad(16)) * turned(rad(-24), 0, 0)
	end
	for i, skin in { "Light", "Void", "Void", "Light" } do
		whirl[i] = { draw = Strokes.new("Arc", skin, color, seconds + 0.1), reach = 1.05 + 0.5 * i, speed = 15 - 2.4 * i, turn = i * 2.2 }
	end
	local open = true
	if pull then task.spawn(function()
		task.wait(0.08)
		while open do
			local angle, far, born = math.random() * 2 * math.pi, big() * pull * (0.6 + 0.4 * math.random()), os.clock()
			local out = slant() * v3(math.cos(angle) * far, far * (math.random() - 0.5) * 0.5, math.sin(angle) * far)
			Strokes.slit(function() return Strokes.along(at() + out * (1 - math.min(1, (os.clock() - born) / 0.26)), -out.Unit) end, math.random() < 0.5 and EMBER or color, big() * 1.1, 0.13, 0.28, { hang = 0.6 })
			task.wait(0.045)
		end
	end) end
	task.spawn(Effects.animate, seconds, function(t)
		local time, left = t * seconds, (1 - t) * seconds
		if left < 0.3 then open = false end
		local shut = ease(1 - left / 0.11, "Quad", "In")
		local wide = big() * math.max(0.01, ease(time / 0.3, "Back") * (1 - shut) * (1 + 0.03 * math.sin(time * 31)))
		local spot = at()
		local away = (spot - workspace.CurrentCamera.CFrame.Position).Unit
		night.Size, night.CFrame = Vector3.one * 2 * wide, CFrame.new(spot)
		edge.Size, edge.CFrame = Vector3.one * 2.34 * wide, CFrame.new(spot + away * wide * 0.5)
		local plane = slant()
		for _, arc in whirl do
			local reach = wide * arc.reach
			arc.draw(CFrame.new(spot) * plane * turned(0, arc.turn + arc.speed * time + 5 * shut, 0), v3(reach, reach * 0.3, reach), shut ^ 2, 1.2)
		end
	end)
end

-- A tear in the air, long and ragged as one in cloth: behind it is a night with stars, and light along its edges. It stands
-- upright, turned to the camera, and trembles. where, tall and wide can be functions: its middle, how long it is and how far open,
-- in studs. lean: how far it leans to the side, in degrees. rim: how many times as wide the light along its edge is. With it, edge and night have more of the color.
local RIM = 0.085 -- how wide the light along its edge is, in studs
local BENDS = { -- from its lower end to the upper one: how high, how far to the side, both in shares of its length, and how far open:
	-- twice wide and narrow in between, or it would look like an eye
	{ -0.5, 0.02, 0 }, { -0.3, 0.045, 0.42 }, { -0.16, -0.04, 0.8 }, { 0.02, 0.045, 0.34 }, { 0.17, -0.035, 1 }, { 0.31, 0.03, 0.44 }, { 0.5, -0.012, 0 },
}
local TEETH = { -- where the air is torn further: on which side, at which height, how far it goes out and up, and how wide it is there
	{ 1, -0.21, 1.05, 0.13, 0.07 }, { 1, 0.06, 1.3, 0.19, 0.07 }, { -1, -0.25, 0.8, -0.13, 0.05 }, { -1, -0.06, 1.15, -0.17, 0.07 }, { -1, 0.13, 1, -0.1, 0.07 },
}
local STARS = { -- those that twinkle in it: at which height, how far to the side in shares of how wide it is there, and how large in studs
	{ -0.33, 0, 0.34 }, { -0.21, 0.2, 0.46 }, { -0.14, -0.24, 0.66 }, { -0.03, 0.05, 0.3 }, { 0.09, -0.12, 0.42 }, { 0.15, 0.26, 0.36 }, { 0.21, -0.22, 0.74 }, { 0.33, 0.05, 0.4 },
}
function Strokes.rift(where, color, dark, tall, wide, seconds, lean, rim)
	local function now(value) return type(value) == "function" and value() or value end
	local holder = Effects.makePart(CFrame.new(now(where)), Vector3.one, seconds + 0.1)
	-- A soft edge, the light, the dark and the stars in it: how much wider they are, the colour, how clear, how much light they add
	local edge = RIM * (rim or 1)
	local layers = { { edge * 16, color, 0.2, 0.5 }, { edge * 3.6, color:Lerp(Color3.new(1, 1, 1), rim and 0.1 or 0.4), 0, 0.4 }, { 0, dark, 0, 0 }, { -edge, rim and color:Lerp(dark, 0.6) or Color3.fromRGB(124, 108, 168), 0, 0 } }
	-- A piece of it goes from one point to another and has a width at both. set(from, to, width, other width, how much of the light).
	-- Without a width it ends in a point
	local function piece()
		local from, to, beams = Instance.new("Attachment"), Instance.new("Attachment"), {}
		from.Parent, to.Parent = holder, holder
		for n, layer in layers do
			local beam = Instance.new("Beam")
			if n == 1 then soften(beam) elseif n == 4 then beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = Images.galaxy, Enum.TextureMode.Static, 6, 0.1 end
			beam.Attachment0, beam.Attachment1 = from, to
			beam.FaceCamera, beam.Segments, beam.ZOffset = true, 1, n * 0.3 -- far enough apart that no piece draws its light over another one
			beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, layer[4], 1.2
			beam.Color, beam.Transparency = ColorSequence.new(layer[2]), NumberSequence.new(layer[3])
			beam.Parent = holder
			beams[beam] = layer[1]
		end
		return function(a, b, first, second, lit)
			from.WorldPosition, to.WorldPosition = a, b
			for beam, more in beams do beam.Width0, beam.Width1 = first > 0 and math.max(0, first + more * lit) or 0, second > 0 and math.max(0, second + more * lit) or 0 end
		end
	end
	local body, teeth, stars = {}, {}, {}
	for i = 1, #BENDS - 1 do body[i] = piece() end
	for i in TEETH do teeth[i] = piece() end
	for i in STARS do
		local at, gui, label = Instance.new("Attachment"), Instance.new("BillboardGui"), Instance.new("ImageLabel")
		gui.LightInfluence, gui.Brightness = 0, 1.8
		label.BackgroundTransparency, label.Size, label.Image, label.ImageColor3 = 1, UDim2.fromScale(1, 1), Images.sparkle, color:Lerp(Color3.new(1, 1, 1), 0.8)
		label.Parent, gui.Parent, at.Parent = gui, at, holder
		stars[i] = { at = at, gui = gui }
	end
	task.spawn(Effects.animate, seconds, function(t)
		local time, long, open = t * seconds, math.max(0.01, now(tall)), now(wide)
		local facing = CFrame.lookAt(now(where), workspace.CurrentCamera.CFrame.Position) * turned(0, 0, rad(lean or 0))
		local lit = math.min(1, open * 4)
		local spots, ways, over = {}, {}, {}
		for i, at in BENDS do spots[i] = v3(at[2] * long + 0.05 * open * math.sin(time * 31 + i * 2), at[1] * long, 0) end
		for i in body do ways[i] = (spots[i + 1] - spots[i]).Unit end
		for i in BENDS do -- a piece goes on past a bend until its outer edge meets that of the next one
			local straight = ways[i - 1] and ways[i] and ways[i - 1]:Dot(ways[i]) or 1
			over[i] = (open * BENDS[i][3] / 2 + RIM) * math.sqrt((1 - straight) / (1 + straight))
		end
		for i, set in body do
			set(facing * (spots[i] - ways[i] * over[i]), facing * (spots[i + 1] + ways[i] * over[i + 1]), open * BENDS[i][3], open * BENDS[i + 1][3], lit)
		end
		local function inside(high) -- the middle of it at some height, and how wide it is there
			local n = 1
			while BENDS[n + 1][1] < high do n += 1 end
			local share = (high - BENDS[n][1]) / (BENDS[n + 1][1] - BENDS[n][1])
			return spots[n]:Lerp(spots[n + 1], share), open * (BENDS[n][3] + (BENDS[n + 1][3] - BENDS[n][3]) * share)
		end
		for i, set in teeth do
			local side, high, out, rise, thick = table.unpack(TEETH[i])
			local root = inside(high)
			out *= 1 + 0.16 * math.sin(time * 23 + i * 1.7)
			set(facing * root, facing * (root + v3(side * open * out, rise * long, 0)), thick * long * math.min(1, open), 0, lit * 0.7)
		end
		for i, star in stars do
			local high, aside, size = table.unpack(STARS[i])
			local middle, width = inside(high)
			local large = size * math.min(1, width / size) * (0.8 + 0.2 * math.sin(time * 19 + i * 2.3))
			star.at.WorldPosition, star.gui.Size = facing * (middle + v3(aside * width, 0, -1.6)), UDim2.fromScale(large, large) -- before the beams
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
