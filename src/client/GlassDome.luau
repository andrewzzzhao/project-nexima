-- The dome of stained glass that Nocturne closes over her foes: ten walls of golden tracery and glass, which grow out of the
-- ground like the petals of a flower. The glass cracks where somebody beats against it, and then all of it bursts. Its pieces
-- are made for exactly this size, in studs.
local TweenService = game:GetService("TweenService")

local Effects = require(script.Parent.Effects)
local Strokes = require(script.Parent.Strokes)

local GlassDome = {}
GlassDome.__index = GlassDome

local rad, clamp, v3, up = math.rad, math.clamp, Vector3.new, Vector3.yAxis
local WALLS, RADIUS = 10, 12 -- the radius is that of the foot
local BEND, ARCH = 21, rad(61) -- the walls are bent inwards: the radius of that, and how far around it they go
local OPEN, BROKEN = -52, 46 -- how far a wall leans outwards when it starts, and its tracery inwards when it breaks, in degrees
local WAVE = 0.3 -- the walls on the foes' side close last, by this share of the time
local CLEAR = 0.2 -- how see-through the glass is, besides what its picture says
local GRAVITY = 44 -- on splinters, in studs per second squared
local random = Random.new()

local function ease(t, style) return TweenService:GetValue(clamp(t, 0, 1), Enum.EasingStyle[style], Enum.EasingDirection.Out) end

-- How far from its middle the glass is, at a height above the ground.
function GlassDome.reach(height)
	return RADIUS - BEND * (1 - math.cos(math.asin(math.min(height / BEND, math.sin(ARCH)))))
end

-- Closes over a place within some seconds, and is gone after life seconds. .frames is its tracery.
function GlassDome.new(center, seconds, life)
	local self = setmetatable({ center = center, seconds = seconds, began = os.clock(), walls = {}, frames = Instance.new("Model") }, GlassDome)
	local holder = Effects.makePart(CFrame.new(center), Vector3.one, life)
	self.frames.Parent = holder
	for i = 1, WALLS do
		local angle = (i - 0.5) * 2 * math.pi / WALLS
		local wall = { turn = CFrame.Angles(0, angle, 0), wait = WAVE * (0.5 + 0.5 * math.cos(angle)) }
		for name, piece in { frame = { "Vault", "Regal" }, glass = { "Glass", "Stained" }, broken = { "Glass", "Cracked" } } do
			local draw, part = Strokes.new(piece[1], piece[2], nil, life)
			part.Parent = name == "frame" and self.frames or holder
			wall[name] = draw
		end
		self.walls[i] = wall
	end
	task.spawn(Effects.animate, life, function() self:_draw(os.clock()) end)
	return self
end

function GlassDome:_draw(now)
	local passed = (now - self.began) / self.seconds
	local broken = self.broken and clamp((now - self.broken) / 0.42, 0, 1) or 0
	local flash = 1.6 * math.max(0, 1 - math.abs(passed - 1) * 4) -- when it has closed
	for _, wall in self.walls do
		local t = clamp((passed - wall.wait) / (1 - WAVE), 0, 1)
		local tall, shut = ease(t * 1.3, "Quad"), ease((t - 0.25) / 0.75, "Back")
		local place = CFrame.new(self.center) * wall.turn * CFrame.new(0, -9 * broken ^ 2, -RADIUS * (1 - 0.25 * broken)) * CFrame.Angles(rad(OPEN * (1 - shut) + BROKEN * broken ^ 2), 0, 0)
		local size, shine = v3(1, math.max(tall, 0.02), 1), 1 + flash + 1.2 * (1 - t)
		wall.frame(place, size, (t == 0 or broken == 1) and 1 or 0, shine)
		wall.glass(place, size, (t == 0 or wall.cracked or self.broken) and 1 or CLEAR, shine)
		wall.broken(place, size, (not wall.cracked or self.broken) and 1 or 0, 1 + 0.5 * math.max(0, 1 - (now - (wall.cracked or 0)) / 0.18))
	end
end

-- Cracks run over the wall that is nearest to a place, and over so many on each side of it.
function GlassDome:crack(place, more)
	local way = ((place - self.center) * v3(1, 0, 1)).Unit
	for _, wall in self.walls do
		if not wall.cracked and wall.turn.LookVector:Dot(way) > math.cos(rad(360 / WALLS * (more + 0.6))) then wall.cracked = os.clock() end
	end
end

-- Splinters of stained glass that fly, fall and lie on the ground, for some seconds. start(i) returns where one comes from, its
-- speed, and a CFrame that says how it is turned.
local function scatter(ground, count, seconds, start)
	local pieces = {}
	for i = 1, count do
		local spot, speed, turn = start(i)
		pieces[i] = {
			draw = Strokes.new("Splinter", i % 3 == 0 and "Cracked" or "Stained", nil, seconds), spot = spot, speed = speed, turn = turn,
			axis = random:NextUnitVector(), spin = random:NextNumber(3, 13), size = random:NextNumber(0.8, 2.7),
		}
	end
	task.spawn(Effects.animate, seconds, function(t)
		local time = t * seconds
		for i, piece in pieces do
			local spot = piece.spot + piece.speed * time - up * (GRAVITY / 2 * time * time)
			local turn = CFrame.fromAxisAngle(piece.axis, piece.spin * time) * piece.turn
			if piece.lies or spot.Y < ground.Y + 0.1 then
				piece.lies = piece.lies or v3(spot.X, ground.Y + 0.08 + i * 0.002, spot.Z)
				spot, turn = piece.lies, CFrame.Angles(math.pi / 2, 0, piece.spin)
			end
			piece.draw(turn + spot, piece.size, clamp(t * 4 - 3, 0, 1), 1)
		end
	end)
end

-- All its glass flies apart, and the tracery falls in on whoever is inside.
function GlassDome:burst()
	self.broken = os.clock()
	scatter(self.center, 44, 1, function(i)
		local wall, high = self.walls[i % WALLS + 1], random:NextNumber(0.5, 16)
		local out, right = wall.turn.LookVector, wall.turn.RightVector
		return self.center + out * GlassDome.reach(high) + right * random:NextNumber(-2.5, 2.5) + up * high,
			out * random:NextNumber(-9, 21) + right * random:NextNumber(-7, 7) + up * random:NextNumber(-3, 15), wall.turn
	end)
end

-- Something of the same glass bursts on the ground.
function GlassDome.shatter(ground, count, seconds)
	scatter(ground, count, seconds, function(i)
		local turn = CFrame.Angles(0, i * 2.4, 0)
		return ground + turn.LookVector * random:NextNumber(1, 4) + up * random:NextNumber(1, 5), turn.LookVector * random:NextNumber(8, 34) + up * random:NextNumber(10, 26), turn
	end)
end

return GlassDome
