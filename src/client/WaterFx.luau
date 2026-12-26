-- Water for the wish: a glass drop with a star in it, and the crown it throws up when it lands. All of it is made of
-- one smooth half ball from Models.Props, stretched into shape and redrawn every frame.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Images = require(Shared.Data.Images)
local Effects = require(script.Parent.Effects)

local WaterFx = {}

local up, v3 = Vector3.yAxis, Vector3.new
local WHITE = Color3.new(1, 1, 1)
local UPSIDE_DOWN = CFrame.Angles(math.pi, 0, 0)
local GRAVITY = up * -26 -- lighter than real, so the splash hangs in the air for a moment
-- Half balls that together look like a teardrop: how high each stands above the widest place, its radius and its height
local TEARDROP = { { 0, 1, 1.57 }, { 0.43, 0.85, 1.44 }, { 0.93, 0.61, 1.3 }, { 1.49, 0.3, 1.09 } }
local random = Random.new()

local function between(low, high) return random:NextNumber(low, high) end

-- Calls step(t) every frame while t goes from 0 to 1, together with the camera, so that nothing trembles.
function WaterFx.animate(seconds, step)
	local began = os.clock()
	repeat
		local t = math.min(1, (os.clock() - began) / seconds)
		step(t)
		RunService.PreRender:Wait()
	until t >= 1
end

-- Something made of water. A single bright line runs around all of it.
local function newBody(parent, color)
	local model = Instance.new("Model")
	model.Name = "Water"
	local line = Instance.new("Highlight")
	line.FillTransparency, line.OutlineColor = 1, color:Lerp(WHITE, 0.6)
	line.DepthMode = Enum.HighlightDepthMode.Occluded
	line.Parent = model
	model.Parent = parent
	return model
end

-- It shines by itself, because a wish happens in the dark
local function half(model, color, transparency)
	local part = Shared.Models.Props.GlassDome:Clone()
	part:ClearAllChildren() -- without its stained glass
	part.Color, part.Transparency, part.Material = color, transparency, Enum.Material.Neon
	part.Parent = model
	return part
end

-- Stands a half ball on a spot. With thick, it is as flat as a petal.
local function shape(part, spot, radius, height, thick)
	part.Size = v3(radius * 2, height, (thick or radius) * 2)
	part.CFrame = spot * CFrame.new(0, height / 2, 0)
end

local function bead(model, color)
	local part = Effects.makePart(CFrame.new(), Vector3.one * 0.05)
	part.Shape, part.Material, part.Color, part.Transparency = Enum.PartType.Ball, Enum.Material.Neon, color, 0
	part.Parent = model
	return part
end

-- A drop with a star in it and small ones in its wake. Returns the function that draws it: place(middle, size,
-- stretch, wake). size is its radius in studs, stretch is 1 at rest and more in a fast fall, and wake(delay) tells
-- where the drop was some seconds ago, or nothing.
function WaterFx.drop(parent, color)
	local model = newBody(parent, color)
	local bottom, tops = half(model, color:Lerp(WHITE, 0.22), 0.2), {}
	for i in TEARDROP do tops[i] = half(model, color:Lerp(WHITE, 0.28 - i * 0.07), 0.2) end -- paler where the star shines
	local shine, glint = half(model, WHITE, 0.1), half(model, WHITE, 0.25)
	local star, starFaces = Effects.picture(CFrame.new(), 1, Images.sparkle, WHITE, 2.4)
	local halo = Effects.picture(CFrame.new(), 1, Images.glow, color, 0.8)
	star.Parent, halo.Parent = parent, parent
	local beads = {}
	for i = 1, 7 do
		beads[i] = { part = bead(model, color:Lerp(WHITE, 0.3)), delay = 0.03 + i * 0.022, size = between(0.1, 0.26), side = v3(between(-0.7, 0.7), between(1.6, 2.6), between(-0.7, 0.7)) }
	end

	local function place(middle, size, stretch, wake)
		local view = workspace.CurrentCamera.CFrame
		local wobble = math.sin(os.clock() * 17) * 0.05
		local wide = size / math.sqrt(stretch)
		local spot = CFrame.new(middle)
		shape(bottom, spot * UPSIDE_DOWN, wide * (1 + wobble), size * 1.1 * (1 - wobble))
		for i, info in TEARDROP do
			shape(tops[i], spot + up * (info[1] * size * stretch), info[2] * wide * (1 + wobble), info[3] * size * stretch)
		end

		-- What makes it look like glass: light on the side towards the camera, and the star in front of it
		local right, over, near = view.RightVector, view.UpVector, -view.LookVector
		shape(shine, CFrame.lookAt(middle + (right * -0.42 + over * 0.3 + near * 0.8) * wide, middle) * CFrame.Angles(0, 0, 0.35), wide * 0.13, wide * 0.34)
		shape(glint, CFrame.new(middle + (right * 0.45 + over * -0.4 + near * 0.72) * wide), wide * 0.08, wide * 0.1)
		star.Size = v3(1, 1, 0.02) * size * (2.1 + wobble * 5)
		star.CFrame = view.Rotation + middle + near * (size * 1.15)
		halo.Size = v3(1, 1, 0.02) * size * 7
		halo.CFrame = view.Rotation + middle - near * (size * 1.6)
		for face, label in starFaces do label.Rotation = os.clock() * (face == 1 and 60 or -60) % 360 end

		for _, info in beads do
			local before = wake and wake(info.delay)
			info.part.Size = Vector3.one * (before and info.size * size or 0.05)
			info.part.Position = before and before + info.side * size or middle
		end
	end
	local function remove()
		model:Destroy()
		star:Destroy()
		halo:Destroy()
	end
	return place, remove
end

-- The crown that jumps up where a drop lands: a thin wall of water whose rim runs out into fingers with a bead on each
-- tip, and at last a jet from the middle. size is how wide it opens, in studs. Waits until it has sunk back.
function WaterFx.crown(parent, ground, color, size, seconds)
	local model = newBody(parent, color)
	local deep, pale = color:Lerp(Color3.new(), 0.22), color:Lerp(WHITE, 0.35)
	local wall, lining = half(model, color, 0.2), half(model, deep, 0.2)
	local jet, mound, tear = half(model, pale, 0), half(model, color, 0), bead(model, pale)
	local fingers, drops = {}, {}
	local count = 15
	for i = 1, count do
		fingers[i] = {
			part = half(model, pale, 0), root = half(model, color, 0.1), bead = bead(model, pale),
			turn = CFrame.Angles(0, (i + between(-0.2, 0.2)) / count * math.pi * 2, 0),
			tall = between(0.22, 0.6), wide = between(0.05, 0.075), free = between(0.24, 0.42), size = between(0.05, 0.09) * size,
		}
	end
	for i = 1, 14 do -- the first spray, thrown out before the crown is up
		local out = CFrame.Angles(0, between(0, math.pi * 2), 0).LookVector
		drops[i] = { part = bead(model, pale), size = between(0.035, 0.08) * size, speed = out * size * between(1, 2.6) + up * size * between(2.6, 4.8) }
	end

	WaterFx.animate(seconds, function(t)
		local time = t * seconds
		local rise = math.sin(math.pi * math.min(1, t / 0.74) ^ 0.62) -- fast up, slowly down
		local open = size * (0.3 + 0.7 * (1 - (1 - math.min(1, t / 0.62)) ^ 3))
		local tall = math.max(0.02, size * 0.55 * rise)

		-- Most of the bowl is under the water, so the part above it is a steep wall
		shape(wall, CFrame.new(ground + up * tall) * UPSIDE_DOWN, open, tall * 2.6)
		shape(lining, CFrame.new(ground + up * tall * 0.95) * UPSIDE_DOWN, open * 0.93, tall * 2.4)
		-- Each finger starts inside the bowl and leans just so much that it leaves the wall at the rim
		local lean = math.min(0.7, math.atan2(open * 0.2, tall))
		local rim = tall / math.cos(lean)
		for _, finger in fingers do
			local foot = CFrame.new(ground) * finger.turn * CFrame.new(0, 0, -open * 0.8) * CFrame.Angles(-lean, 0, 0)
			local length = size * finger.tall * rise
			local height = rim + length
			shape(finger.part, foot, size * finger.wide * (1.5 - 0.7 * rise), math.max(0.02, height))
			shape(finger.root, foot + foot.UpVector * rim * 0.7, open * math.pi / count * 1.1, math.max(0.02, rim * 0.3 + length * 0.6), size * 0.03)
			if t < finger.free then
				finger.from = foot * v3(0, height, 0)
				finger.bead.Size, finger.bead.Position = Vector3.one * finger.size * math.min(1, t / 0.12), finger.from
			else
				local age = time - finger.free * seconds
				local place = finger.from + (foot.UpVector * 2.2 + up * 0.6) * size * age + GRAVITY * (size / 2.4) * age ^ 2 / 2
				finger.bead.Size = Vector3.one * (place.Y > ground.Y and finger.size or 0.05)
				finger.bead.Position = place
			end
		end
		for _, drop in drops do
			local place = ground + up * size * 0.2 + drop.speed * time + GRAVITY * (size / 2.4) * time ^ 2 / 2
			drop.part.Size = Vector3.one * (place.Y > ground.Y and drop.size or 0.05)
			drop.part.Position = place
		end

		-- The jet answers when the crown falls back, and lets go of one last drop
		local late = math.clamp((t - 0.36) / 0.6, 0, 1)
		local reach = math.max(0.02, size * 1.25 * math.sin(math.pi * late ^ 0.7))
		shape(jet, CFrame.new(ground), size * 0.1 * (1.4 - late * 0.6), reach)
		shape(mound, CFrame.new(ground), size * (0.2 + late * 0.35), math.max(0.02, reach * 0.16))
		local flight = math.clamp((late - 0.35) / 0.65, 0, 1)
		tear.Size = Vector3.one * (late > 0.08 and size * 0.16 or 0.05)
		tear.Position = ground + up * (flight == 0 and reach or size * (1.2 + 1.1 * math.sin(flight * math.pi * 0.62)))
	end)
	model:Destroy()
end

-- A patch of colour that spreads on the water from where the drop fell in.
function WaterFx.spread(parent, ground, color, size, seconds)
	local patch = Effects.makePart(CFrame.new(ground) * CFrame.Angles(0, 0, math.pi / 2), v3(0.06, 0.4, 0.4), seconds + 0.6)
	patch.Shape, patch.Material, patch.Color, patch.Transparency = Enum.PartType.Cylinder, Enum.Material.Neon, color, 0.4
	patch.Parent = parent
	Effects.tween(patch, seconds, { Size = v3(0.06, size * 2, size * 2) }, Enum.EasingStyle.Cubic)
	Effects.tween(patch, 0.5, { Transparency = 1 }, nil, nil, seconds)
end

return WaterFx
