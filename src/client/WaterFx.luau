-- Water for the wish: a glass drop with a star in it, and the crown it throws up when it lands. The crown is a model in ten
-- moments that follow one another. In between each of them is stretched, so that it moves smoothly.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Images = require(Shared.Data.Images)
local Effects = require(script.Parent.Effects)

local WaterFx = {}

local up, v3 = Vector3.yAxis, Vector3.new
local WHITE = Color3.new(1, 1, 1)
local GRAVITY = up * -26 -- lighter than real, so the splash hangs in the air for a moment
local MOMENTS = 10
local TALL = 110 -- studs: how high the light out of the water reaches
-- What a drop shows of the town behind it, upside down: { how far to the right, wide, high, leaning by how many degrees }, seen
-- in shares of its size. The street they hang from is bent like an arch.
local TOWN = { { -0.61, 0.19, 0.2, -30 }, { -0.36, 0.23, 0.36, -18 }, { -0.1, 0.21, 0.25, -5 }, { 0.17, 0.25, 0.42, 8 }, { 0.43, 0.2, 0.27, 21 }, { 0.63, 0.17, 0.18, 31 } }
-- Two thin lights on its glass, bent like its edge: { from, over, over, to, width, how clear }
local GLINTS = {
	{ v3(-0.5, 0.56, 0), v3(-0.88, 0.2, 0), v3(-0.9, -0.2, 0), v3(-0.62, -0.52, 0), 0.17, 0 },
	{ v3(0.2, -0.82, 0), v3(0.6, -0.76, 0), v3(0.86, -0.4, 0), v3(0.86, 0, 0), 0.1, 0.25 },
}
local HOUSE, LIT_WINDOW = Color3.fromRGB(34, 54, 176), Color3.fromRGB(255, 206, 134)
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
local function shape(part, spot, wide, tall, deep)
	local form, stretch = Shared.Models.Water[part.Name], v3(wide, tall, deep or wide)
	part.Size = form.Size * stretch
	part.CFrame = spot * CFrame.new(form.PivotOffset.Position * -stretch)
end

-- Something flat that shines by itself, for the town in a drop.
local function flat(parent, color)
	local part = Effects.makePart(CFrame.new(), Vector3.one * 0.01)
	part.Transparency, part.Material, part.Color, part.Parent = 0, Enum.Material.Neon, Effects.neon(color), parent
	return part
end

-- A drop with a star in it, the town upside down behind that, and small ones in its wake. Returns the function that draws it:
-- place(middle, size, stretch, wake, heart). size is its radius in studs, stretch is 1 at rest and more in a fast fall, and
-- wake(delay) tells where the drop was some seconds ago, or nothing. heart is { where its star is, how big } as long as that
-- isn't in the middle yet.
function WaterFx.drop(parent, color)
	local body = newBody(parent)
	local line = Instance.new("Highlight") -- one bright line around the drop and its wake
	line.FillTransparency, line.OutlineColor, line.OutlineTransparency = 1, color:Lerp(WHITE, 0.6), 0.25
	line.DepthMode = Enum.HighlightDepthMode.Occluded
	line.Parent = body
	local glass = piece(body, "Drop")
	glass.Transparency = 0.42
	local inside = Instance.new("Folder")
	inside.Parent = parent
	local town, glints = {}, {}
	for i in TOWN do town[i] = { flat(inside, HOUSE), flat(inside, HOUSE), flat(inside, LIT_WINDOW), flat(inside, HOUSE) } end
	for i, info in GLINTS do
		local holder = Effects.makePart(CFrame.new(), Vector3.one)
		holder.Parent = inside
		local ends = { Instance.new("Attachment", holder), Instance.new("Attachment", holder) }
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1, beam.FaceCamera, beam.Segments = ends[1], ends[2], true, 16
		beam.Texture, beam.TextureMode, beam.TextureSpeed = Images.glow, Enum.TextureMode.Stretch, 0
		beam.LightEmission, beam.LightInfluence, beam.Brightness = 0.5, 0, 2
		beam.Color, beam.Transparency = ColorSequence.new(WHITE), NumberSequence.new(info[6])
		beam.Parent = holder
		glints[i] = { holder = holder, ends = ends, beam = beam }
	end
	local star, starFaces = Effects.picture(CFrame.new(), 1, Images.sparkle, WHITE, 2.4)
	local halo = Effects.picture(CFrame.new(), 1, Images.glow, color, 0.8)
	local lamp = Instance.new("PointLight") -- the light of the star falls on whatever the drop passes
	lamp.Color, lamp.Brightness, lamp.Range, lamp.Parent = color:Lerp(WHITE, 0.45), 1.6, 15, star
	star.Parent, halo.Parent = parent, parent
	local beads = {}
	for i = 1, 7 do
		beads[i] = { part = piece(body, "Bead", color:Lerp(WHITE, 0.2)), delay = 0.03 + i * 0.022, size = between(0.1, 0.26), side = v3(between(-0.7, 0.7), between(1.6, 2.6), between(-0.7, 0.7)) }
	end

	local function place(middle, size, stretch, wake, heart)
		local view = workspace.CurrentCamera.CFrame
		local wobble, sway = math.sin(os.clock() * 17) * 0.07, math.sin(os.clock() * 12.4) * 0.05
		-- The side with the lights that are painted on it is turned away. It has thinner ones that bend with it
		local back = CFrame.lookAlong(middle, (middle - view.Position) * v3(1, 0, 1))
		local wide, tall = size / math.sqrt(stretch) * (1 + wobble), size * stretch * (1 - wobble)
		shape(glass, back, wide * (1 + sway), tall, wide * (1 - sway))
		local lens = CFrame.lookAt(middle, view.Position, view.UpVector) * CFrame.Angles(0, math.pi, 0) -- what is on its front stays there wherever it is in the picture
		local shown = 1 - size / (view.Position - middle).Magnitude -- the town is right before the glass, which would hide it, and so a little smaller
		for i, info in TOWN do
			local house, side, high = town[i], info[2] * wide * shown, info[3] * tall * shown
			local spot = lens * CFrame.new(info[1] * wide * shown, (0.68 - 0.42 * info[1] ^ 2) * tall * shown, size) * CFrame.Angles(0, 0, math.rad(info[4]))
			house[1].Size, house[1].CFrame = v3(side, high, 0.01), spot * CFrame.new(0, -high / 2, 0)
			house[2].Size, house[2].CFrame = v3(side, side, 0.01) * 0.86, spot * CFrame.new(0, -high, 0) * CFrame.Angles(0, 0, math.pi / 4)
			house[3].Size, house[3].CFrame = v3(side * 0.3, side * 0.42, 0.01), spot * CFrame.new(0, -high * 0.62, 0.03)
			house[4].Size, house[4].CFrame = v3(0.32 * wide, 0.06 * tall, 0.01) * shown, spot * CFrame.new(0, 0.02 * tall, 0)
		end
		for i, info in GLINTS do
			local glint, stretched = glints[i], v3(wide * (1 + sway), tall, 1)
			local from, over, under, to = info[1] * stretched, info[2] * stretched, info[3] * stretched, info[4] * stretched
			glint.holder.CFrame = lens * CFrame.new(0, 0, size * 0.72)
			glint.ends[1].CFrame = CFrame.fromMatrix(from, (over - from).Unit, Vector3.zAxis)
			glint.ends[2].CFrame = CFrame.fromMatrix(to, (to - under).Unit, Vector3.zAxis)
			glint.beam.CurveSize0, glint.beam.CurveSize1 = (over - from).Magnitude, (to - under).Magnitude
			glint.beam.Width0, glint.beam.Width1 = info[5] * size, info[5] * size
		end

		local spot, bright = middle, size
		if heart then spot, bright = heart[1], heart[2] end
		star.Size = v3(1, 1, 0.02) * bright * (2.1 + wobble * 5)
		star.CFrame = view.Rotation + spot + lens.LookVector * (size * -1.15)
		halo.Size = v3(1, 1, 0.02) * size * 7
		halo.CFrame = view.Rotation + middle + lens.LookVector * (size * 1.6)
		for face, label in starFaces do label.Rotation = os.clock() * (face == 1 and 60 or -60) % 360 end

		for _, info in beads do
			local before = wake and wake(info.delay)
			local across = before and info.size * size or 0.01
			shape(info.part, CFrame.new(before and before + info.side * size or middle), across, across)
		end
	end
	local function remove()
		body:Destroy()
		inside:Destroy()
		star:Destroy()
		halo:Destroy()
	end
	return place, remove
end

-- Water closes around a star that hangs in the air: drops of it fly up from below in a spiral, and the big one grows around
-- the star from its foot. place draws that one, as in WaterFx.drop, and its star is where the other one was all along.
function WaterFx.close(parent, place, middle, size, color, seconds)
	local body = newBody(parent)
	local drops = {}
	for i = 1, 14 do drops[i] = { part = piece(body, "Bead", color:Lerp(WHITE, 0.25)), wide = between(0.09, 0.2), turn = i * 2.4, starts = between(0, 0.45), deep = between(3.5, 7) } end
	Effects.animate(seconds, function(t)
		for _, drop in drops do
			local way = math.clamp((t - drop.starts) / 0.5, 0, 1)
			local out = 1.9 * size * (1 - way) ^ 0.7 + 0.1
			local wide = way > 0 and way < 1 and drop.wide * (0.5 + 0.5 * way) or 0.01
			shape(drop.part, CFrame.new(middle + v3(math.cos(drop.turn + way * 4) * out, -drop.deep * (1 - way) ^ 1.6, math.sin(drop.turn + way * 4) * out)), wide, wide)
		end
		local grown = 1 - (1 - math.clamp((t - 0.12) / 0.88, 0, 1)) ^ 2
		place(middle - up * size * 0.9 * (1 - grown), size * (0.04 + 0.96 * grown + 0.12 * math.sin(math.pi * grown)), 1 + 0.35 * (1 - grown), nil, { middle, size * (0.35 + 0.65 * grown) })
	end)
	body:Destroy()
end

-- A drop goes under: gone in a blink, and the water caves in below it, dark, with a bright edge that runs outwards.
function WaterFx.sink(parent, ground, place, size, color)
	local lying = CFrame.new(ground) * CFrame.Angles(math.pi / 2, 0, 0)
	local hollow, shades = Effects.picture(lying + up * 0.07, 1, Images.glow, Color3.fromRGB(6, 10, 66), 1, 0.5)
	local edge, lines = Effects.picture(lying + up * 0.12, 1, Images.ring, color:Lerp(WHITE, 0.7), 2.6, 0.5)
	hollow.Parent, edge.Parent = parent, parent
	local function open(wide)
		hollow.Size, edge.Size = v3(wide * 1.5, wide * 1.5, 0.05), v3(wide, wide, 0.05)
	end
	Effects.animate(0.07, function(t)
		place(ground + up * size * (1 - 2.6 * t), size, 1.1 - 0.25 * t)
		open(size * (2 + 2.6 * t))
	end)
	task.spawn(Effects.animate, 0.36, function(t)
		open(size * (4.6 + 7 * (1 - (1 - t) ^ 2)))
		for _, list in { shades, lines } do
			for _, label in list do label.ImageTransparency = t end
		end
	end)
end

-- One small drop that grows where from() is, lets go of it and falls on to(), where it breaks into even smaller ones. size is its
-- radius. Waits until it lands.
function WaterFx.drip(parent, from, to, size, color, grows, falls)
	local body = newBody(parent)
	local drop, spray = piece(body, "Bead", color), {}
	for i = 1, 5 do spray[i] = piece(body, "Bead", color) shape(spray[i], CFrame.new(from()), 0.01, 0.01) end
	Effects.animate(grows, function(t) shape(drop, CFrame.new(from() - up * size * (1 + 0.6 * t)), size * (0.4 + 0.6 * t), size * (0.4 + 0.9 * t)) end)
	local start = from() - up * size * 1.6
	Effects.animate(falls, function(t) shape(drop, CFrame.new(start:Lerp(to(), t * t)), size * (1 - 0.15 * t), size * (1.3 + 0.4 * t)) end)
	shape(drop, CFrame.new(start), 0.01, 0.01)
	local at = to()
	task.spawn(function()
		Effects.animate(0.26, function(t)
			for i, part in spray do
				local way = CFrame.Angles(0, i * 1.26, 0).LookVector * 2.6 + up * 3.4
				local wide = size * 0.36 * (1 - t)
				shape(part, CFrame.new(at + way * t * 0.26 + GRAVITY * (t * 0.26) ^ 2 / 2), wide, wide)
			end
		end)
		body:Destroy()
	end)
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
-- somebody stands in the middle. Before that all of it lies inside the water, so that nothing has to load in the middle of
-- the film. clear: how much one can see through it, from 0 to 1. The one that plays it may get still = { from, seconds }: then
-- everything hangs in the air for that long. before: the color of the water until then, if light comes into it afterwards.
function WaterFx.splash(parent, ground, color, size, clear, before)
	local body = newBody(parent)
	local spot = CFrame.new(ground) * CFrame.Angles(0, between(0, math.pi * 2), 0)
	local function hide(part) shape(part, spot - up * 0.5, 0.05, 0.05) end
	local function add(name, tint)
		local part = piece(body, name, tint)
		hide(part)
		return part
	end
	local looks, spray = {}, {}
	for i, tint in before and { before, color } or { color } do
		local moments, beads = {}, {}
		for k = 1, MOMENTS do
			moments[k] = add("Crown" .. k - 1, tint)
			moments[k].Transparency = clear or 0
		end
		for k = 1, 16 do beads[k] = add("Bead", tint) end
		looks[i] = { moments = moments, beads = beads }
	end
	local jet, tear = add("Jet", color), add("Bead", color)
	for i = 1, 16 do -- thrown out before the crown is up
		local out = CFrame.Angles(0, between(0, math.pi * 2), 0).LookVector
		spray[i] = { size = between(0.04, 0.1) * size, speed = out * size * between(0.9, 2.4) + up * size * between(2.6, 5) }
	end

	return function(seconds, around, still)
		local look, shown = looks[1], nil
		local stands = still and still[2] or 0
		Effects.animate(seconds + stands, function(t)
			local passed = t * (seconds + stands)
			if still and passed > still[1] then
				if passed >= still[1] + stands and look ~= looks[#looks] then
					for _, bead in look.beads do hide(bead) end
					look = looks[#looks]
				end
				passed = math.max(still[1], passed - stands)
			end
			t = passed / seconds
			local age = t / 0.76 -- of the crown
			local at = age < 1 and math.floor(age * MOMENTS) + 1 or nil
			local crown = at and look.moments[at]
			if shown and crown ~= shown then hide(shown) end
			shown = crown
			if crown then
				local made = (at - 0.5) / MOMENTS
				shape(crown, spot, size * openAt(age) / openAt(made), size * math.max(0.02, highAt(age) / highAt(made)))
			end
			for i, drop in spray do
				local time, bead = t * seconds, look.beads[i]
				local place = ground + up * size * 0.2 + drop.speed * time + GRAVITY * (size / 2.4) * time ^ 2 / 2
				if place.Y > ground.Y then shape(bead, CFrame.new(place), drop.size, drop.size) else hide(bead) end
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

-- Light in a color breaks out of the water: a column up to the sky with a white heart, its shine on the water, and what it
-- throws on everything around. strength: 1 is the strongest. Returns the function that takes it away.
function WaterFx.light(parent, ground, color, strength)
	local folder = newBody(parent)
	local size = 0.5 + 0.5 * strength
	-- Bright light turns every color paler. A deeper one stays gold on the stones, and does not become the yellow of a lemon
	local deep = Color3.new(color.R ^ 1.5, color.G ^ 1.5, color.B ^ 1.5)
	local function shineFrom(spot, brightness, range)
		local lamp = Effects.makePart(CFrame.new(ground + spot), Vector3.one)
		local light = Instance.new("PointLight")
		light.Color, light.Brightness, light.Range = deep, brightness * strength, range
		light.Parent, lamp.Parent = lamp, folder
	end
	shineFrom(up * 2.4, 2, 26)
	shineFrom(up * 13, 1.3, 60)
	for i = 1, 5 do shineFrom(CFrame.Angles(0, i * math.pi * 0.4, 0).LookVector * 30 + up * 3, 1.5, 26) end -- for what stands around
	local shine = Effects.picture(CFrame.new(ground + up * 0.16) * CFrame.Angles(math.pi / 2, 0, 0), 1, Images.glow, color, 1.1)
	shine.Parent = folder
	local layers = {}
	for i, info in { { 17, deep, 1, 0.4 }, { 7, color, 1.15, 0.08 }, { 3.2, color:Lerp(WHITE, 0.55), 1.5, 0 }, { 1.4, WHITE, 2.2, 0 } } do
		local part, labels = Effects.picture(CFrame.new(ground), 1, Images.glow, info[2], info[3])
		for _, label in labels do label.ImageTransparency = info[4] end
		part.Parent = folder
		layers[i] = { part = part, wide = info[1] * size }
	end
	local heart = Effects.makePart(CFrame.new(ground + up * 0.9), Vector3.one)
	heart.Parent = folder
	Effects.halo(heart, 11 * size, { { 1, color, 0.3 }, { 0.5, color:Lerp(WHITE, 0.5), 0.1 }, { 0.24, WHITE, 0 } }, 0)

	local began = os.clock()
	local moving = RunService.PreRender:Connect(function()
		local age = os.clock() - began
		local grown = math.min(1, age / 0.1)
		local opens = grown * (1 + 0.5 * math.max(0, 1 - age / 0.35)) * (1 + 0.05 * math.sin(age * 21)) -- wide at first, and it is never quite still
		local toUs = ((workspace.CurrentCamera.CFrame.Position - ground) * v3(1, 0, 1)).Unit
		for i, layer in layers do
			layer.part.Size = v3(layer.wide * opens, TALL * 2 * grown, 0.02) -- the lower half of the picture is under water
			layer.part.CFrame = CFrame.lookAlong(ground + toUs * 0.1 * i, toUs)
		end
		shine.Size = v3(34, 34, 0.05) * size * opens
	end)
	return function()
		moving:Disconnect()
		folder:Destroy()
	end
end

-- Sparks that fly out of the water towards the camera, and past it.
function WaterFx.sparks(from, color, count)
	local source = Effects.makePart(CFrame.lookAt(from, workspace.CurrentCamera.CFrame.Position + up * 0.8), Vector3.one, 1.4)
	for kind, info in { glow = { 0.6, 0.42 }, sparkle = { 0.4, 0.34 } } do
		local bits = Effects.emitter(kind, color, info[2])
		bits.EmissionDirection, bits.SpreadAngle = Enum.NormalId.Front, Vector2.new(48, 40)
		bits.Speed, bits.Drag, bits.Acceleration = NumberRange.new(8, 30), 1, up * -12
		bits.Lifetime = NumberRange.new(0.4, 0.85)
		bits.Parent = source
		bits:Emit(math.ceil(count * info[1]))
	end
end

return WaterFx
