--[[
The wishing fountain of the home island, on this player's screen. Water runs from the bowl into the basin and from there
into the pool, jets dance around it, and above it three rings turn inside one another around a star. It wakes up when
the player comes near, when a star falls into it and when a wish is made.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Ambience = require(script.Parent.Ambience)
local Effects = require(script.Parent.Effects)
local UIKit = require(script.Parent.UIKit)

local Fountain = {}

local new = UIKit.new
local v2, v3, up = Vector2.new, Vector3.new, Vector3.yAxis
local WHITE = UIKit.WHITE
local STARLIGHT = Color3.fromRGB(190, 225, 255)
local FLAT = CFrame.Angles(math.pi / 2, 0, 0) -- lays a picture on the water
local EIGHTH = math.pi / 4
local WATER, FOAM = { "Water", "WaterLow", "WaterHigh" }, { "FoamA", "FoamB", "FoamC" }

-- The ways of the water, seen from the side as points { how far from the middle, how high }: from the first to the last,
-- bent towards the two between them.
local SPOUT = { v2(4.7, 9.72), v2(6.4, 10.3), v2(6.95, 7.4), v2(7.05, 3.74) } -- over the lips of the bowl
local SPILL = { v2(7.5, 3.8), v2(9, 4.75), v2(9.15, 3.2), v2(9.2, 2) } -- over the low rims of the basin

-- What streams are drawn with: { how wide at the start and at the end, how long the picture is, how many of them go by in a
-- second, how clear, how white }
local SPOUT_LAYERS = { { 0.8, 2.3, 5, 1.5, 0.45, 0.7 }, { 0.5, 1.35, 5, 1.7, 0.05, 0.45 }, { 0.3, 0.8, 3.4, 2.9, 0, 0.92 } }
local SPILL_LAYERS = { { 1.35, 2.2, 3.2, 1.3, 0.05, 0.45 }, { 1.25, 1.9, 2.1, 2.5, 0.1, 0.92 } }
local BOWL_LAYERS = { { 0.2, 0.42, 2.6, 2.2, 0, 0.75 } }
local JET_LAYERS = { { 0.35, 1.7, 3.1, 1.8, 0.4, 0.7 }, { 0.2, 0.62, 2.6, 2.2, 0, 0.85 } }

-- The light that the star throws through its rings: patches of gold and blue on the floor, on the rim and on the water, which go
-- around together with the rings. { studs from the middle, how high, how wide, how long, how strong }
local PATCHES = { { 25.5, 0.118, 10, 21, 0.56 }, { 14.8, 3.03, 5.6, 2.6, 0.7 }, { 8.8, 2.1, 5, 7.6, 0.5 } }
local RAYS, GOLDEN, BLUE = 6, Color3.fromRGB(255, 206, 122), Color3.fromRGB(112, 176, 255)
-- Foam that turns slowly where water comes down: { studs from the middle, how high, how wide, how far between two of the eight ways }
local FOAMS = { { SPOUT[4].X, 3.81, 1.9, 0 }, { SPILL[4].X + 0.2, 2.1, 2.6, 0.5 }, { 9.7, 2.115, 2, 0 } }

local parts, rest = {}, {} -- the fountain's pieces, by name, and how big they are at rest
local plates, seats = {}, {} -- what lies flat and turns, and where it is
local patches, foams, lights = {}, {}, {}
local tinted = {} -- beams and sparks -> how white they are, besides the colour of the water
local shade -- the colour of the water
local bowlJets, poolJets = {}, {}
local dust, wishes, skin, halo
local near, thrill, stir, hush, hushed, turned = 0, 0, 0, 0, false, 0
local night = false
local swollen = 1

local function sequence(...)
	local points = {}
	for _, point in { ... } do table.insert(points, NumberSequenceKeypoint.new(point[1], point[2])) end
	return NumberSequence.new(points)
end

---- Water

-- Water in the air, on its way out from the middle in a direction. Flat, it is as wide as the rim it runs over; or it is
-- round, and looks the same from all sides.
local function newStream(holder, angle, layers, flat)
	local stream = {
		out = v3(math.sin(angle), 0, math.cos(angle)), side = v3(math.cos(angle), 0, -math.sin(angle)),
		ends = { new("Attachment", {}, holder), new("Attachment", {}, holder) }, beams = {},
	}
	for i, layer in layers do
		stream.beams[i] = new("Beam", {
			Attachment0 = stream.ends[1], Attachment1 = stream.ends[2], FaceCamera = not flat, Segments = 14,
			Texture = Images.waterFall, TextureMode = Enum.TextureMode.Wrap, TextureLength = layer[3], TextureSpeed = layer[4],
			Width0 = layer[1], Width1 = layer[2], Transparency = NumberSequence.new(layer[5]), ZOffset = i * 0.02,
			LightEmission = 0.15, LightInfluence = 0, Brightness = 1.15,
		}, holder)
		tinted[stream.beams[i]] = layer[6]
	end
	return stream
end

local function lay(stream, way)
	local function at(spot) return stream.out * spot.X + up * spot.Y end
	for i, ends in { { way[1], way[2] - way[1] }, { way[4], way[4] - way[3] } } do
		stream.ends[i].CFrame = CFrame.fromMatrix(at(ends[1]), at(ends[2]).Unit, stream.side)
		for _, beam in stream.beams do beam["CurveSize" .. i - 1] = ends[2].Magnitude end
	end
end

-- Where water falls into water: rings that spread on it, drops that jump up and a little mist.
local function newSplash(holder, place, size)
	local spot = new("Attachment", { Position = place + up * 0.06 }, holder)
	local kinds = {
		{ Texture = Images.ring, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, SpreadAngle = Vector2.zero, Speed = NumberRange.new(0.02), Rate = 1.5, Lifetime = NumberRange.new(1, 1.5), Size = sequence({ 0, 0.3 * size }, { 1, 2.6 * size }), Transparency = sequence({ 0, 0.2 }, { 0.5, 0.55 }, { 1, 1 }) },
		{ Texture = Images.glow, SpreadAngle = v2(36, 36), Speed = NumberRange.new(3 * size, 7 * size), Acceleration = up * -24, Rate = 11, Lifetime = NumberRange.new(0.25, 0.5), Size = sequence({ 0, 0.3 * size }, { 1, 0.08 }) },
		{ Texture = Images.puff, SpreadAngle = v2(60, 60), Speed = NumberRange.new(0.3, 1.1), Rate = 3, Lifetime = NumberRange.new(0.7, 1.1), Size = sequence({ 0, 0.5 * size }, { 1, 1.8 * size }), Transparency = sequence({ 0, 1 }, { 0.25, 0.7 }, { 1, 1 }), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30) },
	}
	local emitters = {}
	for i, kind in kinds do
		kind.EmissionDirection, kind.LightEmission, kind.LightInfluence = Enum.NormalId.Top, 0.15, 0
		emitters[i] = new("ParticleEmitter", kind, spot)
		tinted[emitters[i]] = 0.8
	end
	return emitters
end

-- A jet of water that rises from the first spot and comes down at the second. Returns the function that sets how high it is.
local function newJet(holder, angle, from, to, size, layers)
	local stream = newStream(holder, angle, layers)
	local splash = newSplash(holder, stream.out * to.X + up * to.Y, size)
	local on = true
	return function(height)
		if on ~= (height > 0.12) then
			on = not on
			for _, list in { stream.beams, splash } do
				for _, thing in list do thing.Enabled = on end
			end
		end
		if not on then return end
		local lift = v2((to.X - from.X) / 3, height * 4 / 3) -- the path of something that is thrown
		lay(stream, { from, from + lift, to + v2(-lift.X, lift.Y), to })
	end
end

-- Gives everything wet the colour of the water. What glows at night is drawn far brighter than its colour, so it is a
-- deeper one there, or all of it would be white.
local function paint()
	local color = shade.Value
	local hue, saturation, value = color:ToHSV()
	local deep = Color3.fromHSV(hue, math.min(1, saturation * 1.35 + 0.05), value * (night and 0.54 or 0.7))
	for _, name in WATER do
		parts[name].Color = night and deep or color:Lerp(deep, 0.2)
		parts[name].LightA.Transparency, parts[name].LightB.Transparency = night and 0.5 or 0.25, night and 0.8 or 0.62
	end
	for _, name in FOAM do parts[name].Color = night and deep:Lerp(color, 0.5) or color:Lerp(WHITE, 0.72) end
	for thing, white in tinted do thing.Color = ColorSequence.new(color:Lerp(WHITE, night and white * 0.65 or white)) end
	halo.ImageColor3 = color:Lerp(WHITE, 0.6)
end

---- What others may do with it

-- Colours the water. With shine, it also lights up everything around it.
function Fountain.tint(color, seconds, shine)
	Effects.tween(shade, seconds, { Value = color })
	Effects.tween(parts.Glow.PointLight, seconds, { Color = color, Brightness = shine and 1.7 or 0.5, Range = shine and 45 or 16 })
end

-- At night the water glows by itself.
function Fountain.glow(on)
	night = on
	for _, light in lights do light.lamp.Enabled = not on end
	for _, names in { WATER, FOAM } do
		for _, name in names do parts[name].Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic end
	end
	paint()
end

-- Lets the jets in the pool rest, so that the water lies still.
function Fountain.hush(on) hushed = on end

-- Something great happens: the rings whirl, the star flares, the jets leap and waves run through the pool. strength 1 is
-- for a falling star. dry: without waves, for a film in which the pool can't be seen.
function Fountain.excite(strength, dry)
	thrill = math.max(thrill, strength)
	if dry then return end
	for i = 1, 3 do
		task.delay(0.1 + i * 0.28, function()
			local wave, pictures = Effects.picture(CFrame.new(Fountain.surface + up * (0.07 + i * 0.01)) * FLAT, 17, Images.ring, shade.Value:Lerp(WHITE, 0.75), 1.1, 2)
			Effects.tween(wave, 1.9, { Size = v3(28.5, 28.5, 0.05) })
			for _, picture in pictures do
				picture.ImageTransparency = 0.35
				Effects.tween(picture, 1.9, { ImageTransparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
			end
		end)
	end
end

-- How big its star is, for a film. 1 is as always.
function Fountain.swell(size) swollen = size end

---- Every frame

function Fountain.update(now, delta)
	local character = Players.LocalPlayer.Character
	local body = character and character.PrimaryPart
	local away = body and ((body.Position - Fountain.surface) * v3(1, 0, 1)).Magnitude or math.huge
	near += (math.clamp((48 - away) / 20, 0, 1) - near) * (1 - math.exp(-1.8 * delta))
	thrill *= math.exp(-1.1 * delta)
	stir += (thrill - stir) * (1 - math.exp(-7 * delta))
	hush += ((hushed and 1 or 0) - hush) * (1 - math.exp(-3.5 * delta))

	-- Each ring hangs in the one around it
	turned += delta * (1 + 0.5 * near + 5 * stir)
	local first = CFrame.new(Fountain.heart) * CFrame.Angles(0, turned * 0.24, 0)
	local second = first * CFrame.Angles(0.6 + turned * 0.38, 0, 0)
	parts.RingA:PivotTo(first)
	parts.RingB.CFrame = second
	parts.RingC.CFrame = second * CFrame.Angles(0, 0, turned * 0.55)

	local beat = math.sin(now * 2.2)
	parts.Star.CFrame = CFrame.new(Fountain.heart + up * 0.22 * math.sin(now * 1.1)) * CFrame.Angles(0, turned * -0.4, 0)
	parts.Star.Size = rest.Star * swollen * (1 + 0.025 * beat + 0.12 * math.min(1.5, stir))
	skin.EmissiveStrength = 1.3 + 0.2 * beat + 0.35 * stir
	dust.Rate, wishes.Rate = 5 + 8 * stir, 6 + 5 * near + 24 * stir

	for i, name in FOAM do
		local wide = 1 + 0.012 * math.sin(now * 1.3 + i * 2)
		parts[name].CFrame = CFrame.new(parts[name].Position) * CFrame.Angles(0, now * (if i == 2 then -0.035 else 0.06), 0)
		parts[name].Size = rest[name] * v3(wide, 1, wide)
	end

	-- The patches of light go around with the outer ring, and the lamps that light whoever walks through them
	local strong = 1 + 0.1 * beat + 0.5 * math.min(1, stir)
	for i, patch in patches do
		seats[i] = CFrame.Angles(0, turned * 0.24 + patch.turn, 0) * patch.at
		local clear = 1 - patch.strength * strong * (night and 0.4 or 1)
		if math.abs(clear - patch.clear) > 0.012 then patch.clear, patch.picture.Transparency = clear, clear end
	end
	for i, foam in foams do seats[#patches + i] = foam.at * CFrame.Angles(0, now * foam.speed + i, 0) end
	workspace:BulkMoveTo(plates, seats, Enum.BulkMoveMode.FireCFrameChanged)
	for _, light in lights do light.part.CFrame = CFrame.new(Fountain.heart) * CFrame.Angles(0, turned * 0.24 + light.turn, 0) * CFrame.Angles(-0.85, 0, 0) end

	for i, set in bowlJets do set((1 + 0.4 * near) * (0.85 + 0.15 * math.sin(now * 2.1 + i * EIGHTH * 2)) + 1.1 * stir) end
	for i, set in poolJets do set(((0.8 + 1.9 * near) * (0.8 + 0.2 * math.sin(now * 1.6 - i * EIGHTH * 2)) + 2.2 * stir) * (1 - hush)) end
end

----

-- Brings the fountain of the map to life.
function Fountain.start(model)
	for _, names in { WATER, FOAM, { "Star", "RingA", "RingB", "RingC", "Glow" } } do
		for _, name in names do
			parts[name] = model:WaitForChild(name)
			rest[name] = parts[name].Size
		end
	end
	parts.Glow:WaitForChild("PointLight")
	local water = parts.Water
	Fountain.heart = parts.Star.Position
	Fountain.surface = water.Position + up * water.Size.X / 2 -- the middle of the pool; the cylinder's long side points up

	-- Two patterns of light wander over each water in different directions
	for _, name in WATER do
		local big, small = parts[name]:WaitForChild("LightA"), parts[name]:WaitForChild("LightB")
		Ambience.drift(big, 17, big.StudsPerTileU, big.StudsPerTileV)
		Ambience.drift(small, 11, -small.StudsPerTileU, 0)
	end

	local holder = Effects.makePart(CFrame.new(Fountain.surface * v3(1, 0, 1)), Vector3.one)
	holder.Name, holder.Parent = "Water in the air", model
	for i = 0, 7 do
		local angle, between = i * EIGHTH, (i + 0.5) * EIGHTH
		lay(newStream(holder, angle, SPOUT_LAYERS), SPOUT)
		lay(newStream(holder, between, SPILL_LAYERS, true), SPILL)
		newSplash(holder, v3(math.sin(angle), 0, math.cos(angle)) * SPOUT[4].X + up * SPOUT[4].Y, 1)
		newSplash(holder, v3(math.sin(between), 0, math.cos(between)) * SPILL[4].X + up * SPILL[4].Y, 1.1)
		table.insert(bowlJets, newJet(holder, between, v2(2.4, 9.62), v2(4.1, 9.64), 0.55, BOWL_LAYERS))
		table.insert(poolJets, newJet(holder, angle, v2(12.7, 2), v2(9.9, 2), 0.9, JET_LAYERS))
	end

	local function plate(wide, long, picture, color, clear)
		local part = Effects.makePart(CFrame.new(), v3(wide, 0.02, long))
		part.Name, part.Parent = "Shine", model
		table.insert(plates, part)
		return new("Decal", { Face = Enum.NormalId.Top, Texture = Images[picture], Color3 = color, Transparency = clear }, part)
	end
	for _, info in PATCHES do
		for ray = 1, RAYS do
			local picture = plate(info[3], info[4], "glow", ray % 2 == 0 and GOLDEN or BLUE, 1 - info[5])
			table.insert(patches, { picture = picture, clear = 1 - info[5], strength = info[5], turn = ray / RAYS * 2 * math.pi, at = CFrame.new(0, info[2], -info[1]) })
		end
	end
	for _, info in FOAMS do
		for i = 0, 7 do
			plate(info[3], info[3], "puff", WHITE, 0.2)
			local angle = (i + info[4]) * EIGHTH
			table.insert(foams, { at = CFrame.new(math.sin(angle) * info[1], info[2] + i * 0.001, math.cos(angle) * info[1]), speed = i % 2 == 0 and 0.7 or -0.55 })
		end
	end
	for i, color in { GOLDEN, BLUE } do
		local part = Effects.makePart(CFrame.new(Fountain.heart), Vector3.one)
		part.Parent = model
		local lamp = new("SpotLight", { Face = Enum.NormalId.Front, Angle = 70, Brightness = 2, Range = 46, Color = color, Shadows = false }, part)
		lights[i] = { part = part, lamp = lamp, turn = i * math.pi }
	end

	-- The star, its dust, and little lights that rise out of the water to it
	skin = parts.Star:WaitForChild("Skin")
	halo = Ambience.glow(parts.Star, Vector3.zero, 19, STARLIGHT, 0.5)
	dust = Effects.emitter("sparkle", STARLIGHT, 0.4)
	dust.Shape, dust.Speed, dust.Lifetime, dust.Drag = Enum.ParticleEmitterShape.Sphere, NumberRange.new(0.1, 0.5), NumberRange.new(0.7, 1.2), 0
	dust.Size, dust.Enabled = sequence({ 0, 0 }, { 0.5, 0.9 }, { 1, 0 }), true
	dust.Parent = Effects.makePart(CFrame.new(Fountain.heart), Vector3.one * 9)
	dust.Parent.Parent = model
	local pool = Effects.makePart(CFrame.new(Fountain.surface), v3(26, 0.2, 26))
	pool.Parent = model
	wishes = Effects.emitter("glow", UIKit.GOLD, 1)
	wishes.Shape, wishes.EmissionDirection, wishes.SpreadAngle = Enum.ParticleEmitterShape.Disc, Enum.NormalId.Top, v2(6, 6)
	wishes.Speed, wishes.Lifetime, wishes.Drag, wishes.Acceleration = NumberRange.new(1.2, 2.8), NumberRange.new(3.5, 6), 0, v3(0, 0.25, 0)
	wishes.Size, wishes.Enabled = sequence({ 0, 0 }, { 0.15, 0.36 }, { 0.5, 0.22 }, { 0.8, 0.32 }, { 1, 0 }), true
	wishes.Parent = pool

	-- Two little worlds ride on the innermost ring and leave their colours behind
	for i, color in { Color3.fromRGB(205, 187, 255), Color3.fromRGB(150, 235, 240) } do
		local world = v3(0, 3.37, 2.67) * (i == 1 and 1 or -1)
		new("Trail", {
			Attachment0 = new("Attachment", { Position = world * 0.93 }, parts.RingC), Attachment1 = new("Attachment", { Position = world * 1.07 }, parts.RingC),
			FaceCamera = true, Lifetime = 1.5, MinLength = 0.05, Color = ColorSequence.new(color), LightEmission = 0.4, LightInfluence = 0,
			Transparency = sequence({ 0, 0.25 }, { 1, 1 }), WidthScale = sequence({ 0, 1 }, { 1, 0.1 }),
		}, parts.RingC)
	end

	shade = new("Color3Value", { Value = water.Color })
	shade.Changed:Connect(paint)
	paint()
end

return Fountain
