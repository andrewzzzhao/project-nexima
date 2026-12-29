-- The dome of stained glass that Nocturne closes over her foes: ten walls of golden tracery and glass, which grow out of the
-- ground like the petals of a flower. From inside one sees light climb up behind its panes. Then all of it bursts, and for a
-- moment the splinters hang in the air. Its pieces are made for exactly this size, in studs.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Effects = require(script.Parent.Effects)
local Strokes = require(script.Parent.Strokes)
local UIKit = require(script.Parent.UIKit)

local GlassDome = {}
GlassDome.__index = GlassDome

local rad, clamp, rgb, v3, up = math.rad, math.clamp, Color3.fromRGB, Vector3.new, Vector3.yAxis
local WALLS, RADIUS = 10, 12 -- the radius is that of the foot
local BEND, ARCH = 21, rad(61) -- the walls are bent inwards: the radius of that, and how far around it they go
local OPEN = -52 -- how far a wall leans outwards when it starts, in degrees
local WAVE = 0.3 -- the walls on the foes' side close last, by this share of the time
local CLEAR = 0.2 -- how see-through the glass is, besides what its picture says
local GRAVITY = 44 -- on splinters, in studs per second squared
local BURST, HANG = 0.07, 0.11 -- seconds that the splinters fly apart, and then hang in the air as if time stood still
local ROWS = 6 -- of panes, one above the other
local GOLD, ROSE, PALE, BLUE = rgb(255, 206, 130), rgb(255, 120, 206), rgb(255, 234, 246), rgb(150, 150, 255)
local SLIVERS = { ROSE, rgb(140, 84, 232), BLUE, rgb(214, 60, 160), GOLD } -- their colours
local random = Random.new()

local function between(low, high) return random:NextNumber(low, high) end
local function ease(t, style) return TweenService:GetValue(clamp(t, 0, 1), Enum.EasingStyle[style], Enum.EasingDirection.Out) end

-- How far from its middle the glass is, at a height above the ground.
function GlassDome.reach(height)
	return RADIUS - BEND * (1 - math.cos(math.asin(math.min(height / BEND, math.sin(ARCH)))))
end

---- Splinters

-- Makes splinters of stained glass that nobody sees yet, at a place: slivers in one colour, no two of them alike, and a few with the
-- pattern of the panes, each in another tone. They are gone after some seconds. Each is a function that puts it somewhere: (place,
-- how clear it is).
local LENS = 11 -- one of so many flies past the lens: a sliver, and a smaller one
local function splinters(place, count, seconds)
	local pieces = {}
	for i = 1, count do
		local lens, color = i % LENS == 0, SLIVERS[i % #SLIVERS + 1]
		local pane, large = i % 6 == 1 and not lens, lens and 1 or 1.6
		local draw, _, skin = Strokes.new("Splinter", pane and "Stained" or "Gem", color, seconds)
		if pane then skin.Color = color:Lerp(PALE, 0.3) end
		local stretch = (pane and v3(between(0.7, 1.2), between(1.1, 2.2), 1) or v3(between(0.25, 0.9), between(0.8, 3), 1)) * v3(large, large, 1)
		draw(CFrame.new(place), stretch, i <= 2 and Effects.UNSEEN or 1) -- so that both pictures are loaded when it bursts
		pieces[i] = function(place, clear) draw(place, stretch, clear, pane and 1.5 or 0.8) end
	end
	return pieces
end

-- Lets them fly, fall and lie on the ground for some seconds. start(i) returns where one comes from, its speed, and a CFrame that
-- says how it is turned. hangs: they stop in the air for a moment.
local function scatter(pieces, ground, seconds, start, hangs)
	local flights = {}
	for i in pieces do
		local spot, speed, turn = start(i)
		flights[i] = { spot = spot, speed = speed, turn = turn, axis = random:NextUnitVector(), spin = between(3, 13) }
	end
	task.spawn(Effects.animate, seconds, function(t)
		local time = t * seconds
		if hangs then time = math.min(time, BURST) * 1.9 + clamp(time - BURST, 0, HANG) * 0.08 + math.max(0, time - BURST - HANG) end
		for i, move in pieces do
			local flight = flights[i]
			local spot = flight.spot + flight.speed * time - up * (GRAVITY / 2 * time * time)
			local turn = CFrame.fromAxisAngle(flight.axis, flight.spin * time) * flight.turn
			if flight.lies or spot.Y < ground.Y + 0.1 then
				flight.lies = flight.lies or v3(spot.X, ground.Y + 0.08 + i * 0.002, spot.Z)
				spot, turn = flight.lies, CFrame.Angles(math.pi / 2, 0, flight.spin)
			end
			move(turn + spot, clamp(t * 4 - 3, 0, 1))
		end
	end)
end

-- For something of the same glass that will burst on the ground: call it a little before that. Returns the function that lets its
-- splinters fly for some seconds.
function GlassDome.shards(ground, count, seconds)
	local pieces = splinters(ground + up * 3, count, seconds + 1)
	return function()
		scatter(pieces, ground, seconds, function(i)
			local turn = CFrame.Angles(0, i * 2.4, 0)
			return ground + turn.LookVector * between(1, 4) + up * between(1, 5), turn.LookVector * between(8, 34) + up * between(10, 26), turn
		end)
	end
end

---- The dome

-- Closes over a place within some seconds, and is gone after life seconds. .frames is its tracery.
function GlassDome.new(center, seconds, life)
	local self = setmetatable({ center = center, seconds = seconds, began = os.clock(), walls = {}, cracks = {}, frames = Instance.new("Model") }, GlassDome)
	local holder = Effects.makePart(CFrame.new(center), Vector3.one, life)
	self.frames.Parent = holder
	for i = 1, WALLS do
		local angle = (i - 0.5) * 2 * math.pi / WALLS
		local wall = {
			turn = CFrame.Angles(0, angle, 0), wait = WAVE * (0.5 + 0.5 * math.cos(angle)),
			axis = random:NextUnitVector(), spin = between(0.8, 2), out = between(1, 4), high = between(-0.3, 2.4), tilt = between(0.1, 0.34), -- when it breaks
		}
		for name, piece in { frame = { "Vault", "Regal" }, glass = { "Glass", "Stained" } } do
			local draw, part = Strokes.new(piece[1], piece[2], nil, life)
			part.Parent = name == "frame" and self.frames or holder
			wall[name] = draw
		end
		self.walls[i] = wall
	end
	task.spawn(Effects.animate, life, function() self:_draw(os.clock()) end)
	task.delay(seconds * 0.6, function() self.splinters = splinters(center + up * 5, 70, life - seconds * 0.6) end) -- before they are needed
	return self
end

function GlassDome:_draw(now)
	local passed = (now - self.began) / self.seconds
	local broken = self.broken and now - self.broken
	local pressed = self.pressed and ease((now - self.pressed) / 0.14, "Quad") or 0
	local flash = 1.6 * math.max(0, 1 - math.abs(passed - 1) * 4) + 0.7 * pressed -- when it has closed, and when it gives way
	for _, wall in self.walls do
		local t = clamp((passed - wall.wait) / (1 - WAVE), 0, 1)
		local tall, shut = ease(t * 1.3, "Quad"), ease((t - 0.25) / 0.75, "Back")
		local place = CFrame.new(self.center) * wall.turn * CFrame.new(0, 0, -RADIUS) * CFrame.Angles(rad(OPEN * (1 - shut)), 0, 0)
		local clear = t == 0 and 1 or 0
		if broken then -- its ribs are torn from each other, hang there, and tumble outwards
			local torn, free = math.min(1, broken / BURST), math.max(0, broken - BURST - HANG)
			local heart = CFrame.new(place * v3(0, 8, 4) + wall.turn.LookVector * (wall.out * torn + 16 * free) + up * (wall.high * torn + 6 * free - GRAVITY / 2 * free * free))
			place = heart * CFrame.fromAxisAngle(wall.axis, wall.tilt * torn + wall.spin * free) * place.Rotation * CFrame.new(0, -8, -4)
			clear = wall.near and 1 or clamp((free - 0.08) / 0.26, 0, 1)
		end
		local size, shine = v3(1, math.max(tall - 0.09 * pressed, 0.02), 1), 1 + flash + 1.2 * (1 - t)
		wall.frame(place, size, clear, shine)
		wall.glass(place, size, (t == 0 or broken) and 1 or CLEAR, shine * (self.dim or 1))
	end
end

-- Until the camera cuts it is dark in there, and light climbs up behind the panes that are nearest to a place, row by row within
-- some seconds. It falls through them on the ground and on whoever stands there. For a view from inside.
function GlassDome:dawn(place, seconds)
	local way = ((place - self.center) * v3(1, 0, 1)).Unit
	local outside, handle = BEND + 0.8, 4 / 3 * math.tan(ARCH / 4) * (BEND + 0.8)
	local holder = Effects.makePart(CFrame.new(self.center), Vector3.one)
	local lights = {}
	for _, wall in self.walls do
		if wall.turn.LookVector:Dot(way) < 0.25 then continue end
		local foot = CFrame.new(self.center) * wall.turn * CFrame.new(0, 0, -RADIUS)
		local ends = {}
		for i, turn in { 0, ARCH } do -- a beam runs along the X axis of its ends and is as wide as they look up
			local along = v3(0, math.cos(turn), math.sin(turn))
			ends[i] = UIKit.new("Attachment", {}, holder)
			ends[i].WorldCFrame = foot * CFrame.fromMatrix(v3(0, math.sin(turn) * outside, BEND - math.cos(turn) * outside), along, Vector3.xAxis)
		end
		table.insert(lights, UIKit.new("Beam", {
			Attachment0 = ends[1], Attachment1 = ends[2], CurveSize0 = handle, CurveSize1 = handle, Width0 = 8.2, Width1 = 2.4, Segments = 16, ZOffset = -2, -- behind the glass
			FaceCamera = false, LightEmission = 0.4, LightInfluence = 0, Brightness = 1.2, Color = ColorSequence.new(GOLD, ROSE), Transparency = NumberSequence.new(1),
		}, holder))
	end

	-- What falls through them: panes of light on the ground that wander inwards while it climbs, and coloured lamps on whoever is there
	local plate = Effects.makePart(CFrame.new(self.center + way * 5 + up * 0.14) * CFrame.lookAlong(Vector3.zero, way) * CFrame.Angles(math.pi / 2, 0, 0), v3(20, 20, 0.05))
	plate.Parent = holder
	local gui = UIKit.new("SurfaceGui", { Face = Enum.NormalId.Back, LightInfluence = 0, Brightness = 1.4, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(512, 512) }, plate)
	local panes = {}
	for i = 0, 27 do
		local row, column = i // 7, i % 7
		panes[i + 1] = { row = row, x = (column + 0.5 * (row % 2) + 0.25) / 7, frame = UIKit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.075, 0.075), Rotation = 45, BackgroundTransparency = 1, BackgroundColor3 = ({ ROSE, GOLD, BLUE })[(i * 2 + row) % 3 + 1],
		}, gui) }
	end
	-- What the cracks will look like, right before the lens
	local crack = Strokes.new("Crack", "Gem", PALE, seconds)
	crack(CFrame.new(place + way * 2 + up * 4) * CFrame.Angles(math.pi / 2, 0, 0), 4, Effects.UNSEEN)

	local lamps = {}
	for i, color in { ROSE, GOLD, BLUE } do
		lamps[i] = Effects.makePart(CFrame.identity, Vector3.one)
		lamps[i].Parent = holder
		UIKit.new("SpotLight", { Face = Enum.NormalId.Front, Color = color, Brightness = 2.4, Range = 20, Angle = 34 }, lamps[i])
	end

	local began = os.clock()
	local function step()
		local time = (os.clock() - began) / seconds
		local points = {}
		for row = 1, ROWS do -- each flares up, and then goes on glowing
			local since = time * ROWS - row + 1
			local clear = since < 0 and 1 or 0.56 - 0.34 * math.max(0, 1 - since / 1.6) + 0.44 * math.max(0, 1 - since * 5)
			table.insert(points, NumberSequenceKeypoint.new((row - 1) / ROWS + (row > 1 and 0.004 or 0), clear))
			table.insert(points, NumberSequenceKeypoint.new(row / ROWS - (row < ROWS and 0.004 or 0), clear))
		end
		for _, light in lights do light.Transparency = NumberSequence.new(points) end
		self.dim = 0.25 + 0.45 * clamp(time, 0, 1)
		for _, pane in panes do
			pane.frame.Position = UDim2.fromScale(pane.x, 0.16 + pane.row * 0.17 + 0.16 * time)
			pane.frame.BackgroundTransparency = 1 - 0.42 * clamp(time * ROWS - pane.row, 0, 1)
		end
		for i, lamp in lamps do
			local side = way:Cross(up)
			local from = self.center + way * 13 + side * (i - 2) * 6 + up * (4 + 9 * time)
			lamp.CFrame = CFrame.lookAt(from, place + side * math.sin(time * 5 + i * 2.1) * 1.6 + up * (2 + 1.5 * math.cos(time * 4 + i * 2)))
		end
	end
	step()
	local loop = RunService.PreRender:Connect(step)
	holder.Destroying:Once(function()
		loop:Disconnect()
		self.dim = nil
	end)
	Effects.untilCut(holder)
end

-- Something presses on it from above, and it sinks a little.
function GlassDome:press() self.pressed = os.clock() end

-- Bright cracks run over the glass from where somebody beats against it, at a height above the ground. size: how far, in studs.
-- outside: they are on its outer side.
function GlassDome:crack(place, height, size, outside)
	local way = ((place - self.center) * v3(1, 0, 1)).Unit
	local lean = math.asin(math.min(height / BEND, math.sin(ARCH)))
	local inwards = -way * math.cos(lean) - up * math.sin(lean)
	local spot = self.center + way * GlassDome.reach(height) + up * height + inwards * (outside and -0.4 or 0.25)
	local draw, part = Strokes.new("Crack", "Gem", PALE, 2)
	Effects.untilCut(part.Parent)
	table.insert(self.cracks, part.Parent)
	local turn = CFrame.fromMatrix(spot, way:Cross(up), inwards) * CFrame.Angles(0, between(0, 6), 0)
	task.spawn(Effects.animate, 1.6, function(t)
		local wide = size * (0.3 + 0.7 * ease(t * 1.6 / 0.12, "Quint"))
		draw(turn, v3(wide, 1, wide), 0, 1 + 2 * math.max(0, 1 - t * 1.6 / 0.2))
	end)
	Effects.burst(spot + inwards * 0.4, "shard", PALE, 7, 0.4)
end

-- All its glass flies apart, some of it past the camera, and its ribs with it. Waits while everything hangs in the air.
function GlassDome:burst()
	self.broken = os.clock()
	for _, crack in self.cracks do crack:Destroy() end
	local camera = workspace.CurrentCamera
	local eye, wide = camera.CFrame, math.tan(rad(camera.FieldOfView / 2))
	for _, wall in self.walls do wall.near = wall.turn.LookVector:Dot((eye.Position - self.center) * v3(1, 0, 1)) > 0.55 * RADIUS end -- they would fall on the lens
	scatter(self.splinters or splinters(self.center, 70, 1.1), self.center, 1.1, function(i)
		if i % LENS == 0 then -- a few close to the lens, at the edges of the picture
			local far, turn = between(5, 8), i * 1.3
			local spot = eye * v3(math.cos(turn) * far * wide * 1.35, math.sin(turn) * far * wide * 0.7, -far)
			return spot, eye.RightVector * math.cos(turn) * 7 + eye.LookVector * -9, eye.Rotation * CFrame.Angles(between(-0.7, 0.7), between(-0.7, 0.7), turn)
		end
		local wall = self.walls[i % WALLS + 1]
		local high = between(0.5, wall.near and 8 or 17) -- none flies before the face of whoever stands behind the dome
		local out, right = wall.turn.LookVector, wall.turn.RightVector
		return self.center + out * GlassDome.reach(high) + right * between(-3, 3) + up * high,
			out * between(4, 26) + right * between(-9, 9) + up * between(-2, 17), wall.turn * CFrame.Angles(between(-0.6, 0.6), between(-0.6, 0.6), between(0, 6))
	end, true)
	task.wait(BURST + HANG)
end

return GlassDome
