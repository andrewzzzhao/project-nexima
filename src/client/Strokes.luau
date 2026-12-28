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
local TINTED = { Wind = true, Ward = true, Gem = true } -- white skins that take a colour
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
	part.Parent = Effects.makePart(CFrame.new(), Vector3.one, seconds)
	return function(spot, stretch, clear, shine)
		if type(stretch) == "number" then stretch *= Vector3.one end
		part.Size = form.Size * stretch
		part.CFrame = spot * CFrame.new(form.PivotOffset.Position * -stretch)
		part.Transparency = clear or 0
		surface.EmissiveStrength = glow * (shine or 1)
	end, part
end

-- The crescent behind a blade. place is the middle of the swing and looks to where the blow goes. info:
--   roll      where the blade comes from, in degrees: 0 from the right, 90 from above, 180 from the left, -90 from below
--   from, to  how far around the place it swings, in degrees, with 0 where the place looks
--   dish      how deep it is, like a bowl, so that it can also be seen from its side
--   fly       how many studs it travels: the ones that a blade throws
--   seconds, sparks (false for none)
function Strokes.arc(place, skin, color, reach, info)
	info = info or {}
	local seconds, dish = info.seconds or 0.36, info.dish or 0.5
	local from, to = info.from or -75, info.to or 40
	local draw = Strokes.new("Arc", skin, color, seconds + 0.1)
	local kind = info.sparks ~= false and SPARKS[skin]
	local head, sparks = kind and Effects.makePart(place, Vector3.one * 0.6, seconds + 1), nil
	if head then
		sparks = Effects.emitter(kind[1], color, kind[2])
		sparks.Rate, sparks.Enabled = 110, true
		sparks.Parent = head
	end
	task.spawn(Effects.animate, seconds, function(t)
		local swing = ease(t, "Quint")
		local spot = place * CFrame.new(0, 0, -(info.fly or 0) * t) * turned(0, 0, rad(info.roll or 0)) * turned(0, rad(from + (to - from) * swing), 0)
		local size = reach * (0.78 + 0.27 * swing)
		draw(spot, v3(size, size * dish, size), late(t, 0.42) ^ 1.4, 1.7 - 1.1 * t)
		if head then
			head.CFrame = spot * CFrame.new(0, 0, -size * 0.95)
			sparks.Enabled = t < 0.4 or info.fly ~= nil and t < 0.8
		end
	end)
end

-- A cut that opens across someone, for a view of it from the front. at is their middle, viewer a direction from there to the
-- camera, and tilt (in degrees) where its bow points: 0 to the right of the picture, 90 up. info is that of Strokes.arc; with
-- a negative fly it comes from further out.
function Strokes.cut(at, viewer, tilt, skin, color, reach, info)
	local right = -viewer:Cross(Vector3.yAxis).Unit
	local out = CFrame.fromAxisAngle(viewer.Unit, rad(tilt)) * right
	local place = CFrame.fromMatrix(at - out * (reach * 0.86 + (info and info.fly or 0) * 0.8), viewer.Unit:Cross(-out), viewer.Unit, -out)
	Strokes.arc(place, skin, color, reach, setmetatable(info or {}, { __index = { from = -50, to = 62, dish = 0.25 } }))
end

-- A band of light all around a place, whose up points along the axis. It turns by spin degrees while it opens. tall: how high it
-- is, as a share of its reach.
function Strokes.ring(place, skin, color, reach, info)
	info = info or {}
	local seconds, tall = info.seconds or 0.5, info.tall or 0.5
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
		draw(CFrame.new(ground) * turned(0, rad(turn + 40 * t), 0), v3(wide, high, wide), late(t, 0.5) ^ 1.6, 1.8 - 1.1 * t)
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

-- A pane of glass that opens before someone, stands for some seconds and goes out. place is its middle and looks away from them.
function Strokes.ward(place, color, width, seconds)
	local draw = Strokes.new("Ward", "Ward", color, seconds + 0.1)
	task.spawn(Effects.animate, seconds, function(t)
		local time = t * seconds
		local open, tall, gone = ease(time / 0.3, "Back"), ease((time - 0.06) / 0.3, "Back"), late(t, 1 - 0.35 / seconds)
		local size = width * (1 + 0.12 * gone)
		draw(place, v3(size * math.max(0.02, open), size * math.max(0.02, tall), size), 0.12 + 0.88 * gone, 1 + 1.6 * math.max(0, 1 - time / 0.45) + 1.5 * gone)
	end)
end

-- Something small that flies in a bow and is gone when it arrives. from and to are places, or functions that return them for
-- things that move. info: arc (how high the bow is), spin (turns on the way), lean (degrees), wait (seconds before it starts,
-- while it grows). Returns how long it takes.
function Strokes.toss(shape, skin, color, size, from, to, seconds, info)
	info = info or {}
	local wait, whole = info.wait or 0, (info.wait or 0) + seconds
	local draw = Strokes.new(shape, skin, color, whole + 0.1)
	local function at(place) return type(place) == "function" and place() or place end
	local turn = math.random() * 360
	task.spawn(Effects.animate, whole, function(t)
		local time = t * whole
		local way = ease((time - wait) / seconds, "Sine", "InOut")
		local spot = at(from):Lerp(at(to), way) + Vector3.yAxis * (info.arc or 0) * math.sin(math.pi * way)
		local grown = ease(time / 0.2, "Back") * (1 - 0.5 * late(way, 0.8))
		draw(CFrame.new(spot) * turned(0, rad(turn + 360 * (info.spin or 1) * t), 0) * turned(rad(info.lean or 0), 0, 0), size * math.max(0.02, grown), late(t, 0.94))
	end)
	return whole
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
