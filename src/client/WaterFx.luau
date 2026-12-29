-- Water for the wish: a glass drop with a star in it, and the crown it throws up when it lands. The crown is a model in ten
-- moments that follow one another. In between each of them is stretched, so that it moves smoothly.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Images = require(Shared.Data.Images)
local Effects = require(script.Parent.Effects)

local WaterFx = {}

local up, v3 = Vector3.yAxis, Vector3.new
local WHITE = Color3.new(1, 1, 1)
local GRAVITY = up * -26 -- lighter than real, so the splash hangs in the air for a moment
local MOMENTS = 10
local random = Random.new()

local function between(low, high) return random:NextNumber(low, high) end

-- How wide and how high the crown is, as shares of its full size, for a time from 0 to 1. The ten models are cut out of
-- the same two lines, each in the middle of its tenth.
local function openAt(t) return 0.34 + 0.66 * (1 - (1 - t) ^ 2.2) end
local function highAt(t) return 0.78 * math.sin(math.pi * t ^ 0.72) end

local function newBody(parent)
	local model = Instance.new("Model")
	model.Name = "Water"
	model.Parent = parent
	return model
end

-- One of the models of water, in a colour if it isn't painted already. They shine by themselves, because a wish happens
-- in the dark.
local function piece(body, name, color)
	local part = Shared.Models.Water[name]:Clone()
	if color then part.Skin.Color = color end
	part.Parent = body
	return part
end

-- Puts a model on a spot, wide and tall times as big as it was made. Most of them stand on it; drops and beads float.
local function shape(part, spot, wide, tall)
	local form, stretch = Shared.Models.Water[part.Name], v3(wide, tall, wide)
	part.Size = form.Size * stretch
	part.CFrame = spot * CFrame.new(form.PivotOffset.Position * -stretch)
end

-- A drop with a star in it and small ones in its wake. Returns the function that draws it: place(middle, size,
-- stretch, wake). size is its radius in studs, stretch is 1 at rest and more in a fast fall, and wake(delay) tells
-- where the drop was some seconds ago, or nothing.
function WaterFx.drop(parent, color)
	local body = newBody(parent)
	local line = Instance.new("Highlight") -- one bright line around the drop and its wake
	line.FillTransparency, line.OutlineColor, line.OutlineTransparency = 1, color:Lerp(WHITE, 0.6), 0.25
	line.DepthMode = Enum.HighlightDepthMode.Occluded
	line.Parent = body
	local glass = piece(body, "Drop")
	local star, starFaces = Effects.picture(CFrame.new(), 1, Images.sparkle, WHITE, 2.4)
	local halo = Effects.picture(CFrame.new(), 1, Images.glow, color, 0.8)
	star.Parent, halo.Parent = parent, parent
	local beads = {}
	for i = 1, 7 do
		beads[i] = { part = piece(body, "Bead", color:Lerp(WHITE, 0.2)), delay = 0.03 + i * 0.022, size = between(0.1, 0.26), side = v3(between(-0.7, 0.7), between(1.6, 2.6), between(-0.7, 0.7)) }
	end

	local function place(middle, size, stretch, wake)
		local view = workspace.CurrentCamera.CFrame
		local wobble = math.sin(os.clock() * 17) * 0.05
		-- The light on the glass is painted on the side that is turned to the camera
		local front = CFrame.lookAlong(middle, (view.Position - middle) * v3(1, 0, 1))
		shape(glass, front, size / math.sqrt(stretch) * (1 + wobble), size * stretch * (1 - wobble))

		local near = -view.LookVector
		star.Size = v3(1, 1, 0.02) * size * (2.1 + wobble * 5)
		star.CFrame = view.Rotation + middle + near * (size * 1.15)
		halo.Size = v3(1, 1, 0.02) * size * 7
		halo.CFrame = view.Rotation + middle - near * (size * 1.6)
		for face, label in starFaces do label.Rotation = os.clock() * (face == 1 and 60 or -60) % 360 end

		for _, info in beads do
			local before = wake and wake(info.delay)
			local wide = before and info.size * size or 0.01
			shape(info.part, CFrame.new(before and before + info.side * size or middle), wide, wide)
		end
	end
	local function remove()
		body:Destroy()
		star:Destroy()
		halo:Destroy()
	end
	return place, remove
end

-- For a heartbeat the star in a drop breaks its light like a prism: faint rays of all colours fan out of it. drop() tells
-- where it is, way where the rays go to, and axis is what they are fanned around.
function WaterFx.prism(parent, drop, way, axis, seconds)
	local holder = Effects.makePart(CFrame.new(drop()), Vector3.one, seconds + 0.1)
	holder.Parent = parent
	local rays = {}
	for i, hue in { 0.95, 0.07, 0.14, 0.42, 0.54, 0.75 } do
		local turned = CFrame.fromAxisAngle(axis, math.rad((i - 3.5) * 6)) * way
		rays[i] = Effects.tail(holder, turned * 0.5, turned * between(2.6, 3.4), 0, Color3.fromHSV(hue, 0.6, 1), 0.5)
	end
	Effects.animate(seconds, function(t)
		holder.Position = drop()
		for _, ray in rays do
			ray.Width0 = 0.5 * math.sin(math.pi * t)
			ray.Width1 = ray.Width0
		end
	end)
end

-- The crown that jumps up where a drop lands, and a jet that answers from its middle. size is how wide it opens, in studs.
-- Returns the function that plays it for some seconds and waits until it has sunk back; with around there is no jet, because
-- somebody stands in the middle. Before that all of it lies inside
-- the water, so that nothing has to load in the middle of the film.
function WaterFx.splash(parent, ground, color, size)
	local body = newBody(parent)
	local spot = CFrame.new(ground) * CFrame.Angles(0, between(0, math.pi * 2), 0)
	local function hide(part) shape(part, spot - up * 0.5, 0.05, 0.05) end
	local function add(name)
		local part = piece(body, name, color)
		hide(part)
		return part
	end
	local moments, spray = {}, {}
	for i = 1, MOMENTS do moments[i] = add("Crown" .. i - 1) end
	local jet, tear = add("Jet"), add("Bead")
	for i = 1, 16 do -- thrown out before the crown is up
		local out = CFrame.Angles(0, between(0, math.pi * 2), 0).LookVector
		spray[i] = { part = add("Bead"), size = between(0.04, 0.1) * size, speed = out * size * between(0.9, 2.4) + up * size * between(2.6, 5) }
	end

	return function(seconds, around)
		local shown
		Effects.animate(seconds, function(t)
			local age = t / 0.76 -- of the crown
			local at = age < 1 and math.floor(age * MOMENTS) + 1 or nil
			if shown and at ~= shown then hide(moments[shown]) end
			shown = at
			if at then
				local made = (at - 0.5) / MOMENTS
				shape(moments[at], spot, size * openAt(age) / openAt(made), size * math.max(0.02, highAt(age) / highAt(made)))
			end
			for _, drop in spray do
				local time = t * seconds
				local place = ground + up * size * 0.2 + drop.speed * time + GRAVITY * (size / 2.4) * time ^ 2 / 2
				if place.Y > ground.Y then shape(drop.part, CFrame.new(place), drop.size, drop.size) else hide(drop.part) end
			end

			if around then return end
			-- The jet rises when the crown falls back, and lets go of one last drop
			local late = math.clamp((t - 0.4) / 0.6, 0, 1)
			local reach = size * 1.3 * math.sin(math.pi * late ^ 0.7)
			if reach > 0.05 then shape(jet, spot, size * (1.1 - 0.35 * late), reach) else hide(jet) end
			local flight = math.clamp((late - 0.36) / 0.64, 0, 1)
			if flight > 0 then
				shape(tear, CFrame.new(ground + up * size * (1.2 + 1.15 * math.sin(flight * math.pi * 0.62))), size * 0.19, size * 0.19)
			end
		end)
		body:Destroy()
	end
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
