-- What one sees behind the winners of a battle, small and far away: the castle and the star gate of the island they have fought for,
-- on pieces of land that float in the sky. In the castle one window after the other lights up, and it greets them with fireworks in
-- their colours. After a guardian there is what the victory over that one has brought back instead: the light that the Warden kept
-- burns up there like that of a lighthouse, and all the stars that the Regent had taken lie in one band across the sky.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Ambience = require(script.Parent.Ambience)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local Effects = require(script.Parent.Effects)
local Skies = require(script.Parent.Skies)
local Strokes = require(script.Parent.Strokes)
local UIKit = require(script.Parent.UIKit)

local Horizon = {}

local up, v3, rad = Vector3.yAxis, Vector3.new, math.rad
local WHITE, LIT = Color3.new(1, 1, 1), Color3.fromRGB(255, 214, 150)
local random = Random.new()

local EYE = v3(0.4, 5.6, 0.7) -- where the last picture of a victory is seen from (see Victory): all of this is seen from there
local CASTLE = { far = 205, foot = -9, tall = 46, turn = 25 }
local GATE = { far = 150, foot = -5, tall = 20, turn = -28 }
-- The lights in the windows of the castle: how far to the left of its middle, and how far above its foot, as shares of its height, and
-- how large they are
local WINDOWS = { { 0.01, 0.55, 6 }, { 0.2, 0.52, 3.4 }, { -0.12, 0.53, 3.4 }, { 0, 0.76, 4 }, { -0.23, 0.52, 3.4 }, { 0.04, 0.2, 5 }, { -0.18, 0.2, 4.4 } }
local LIGHTS, EACH = 1.5, 0.32 -- seconds until there is light in the first of them, and from one to the next
-- How far away the air gets misty. In the evening the places are in the clouds behind that. By night this air is what glows, and they
-- are dark before it, so all of them are nearer then, and as much smaller
local MIST, NEARER = 138, 0.62

-- Something so many degrees to the left of straight ahead, and so far away. height: above the eye that looks at it.
local function at(scene, left, far, height)
	return scene.CENTER + EYE + v3(math.sin(rad(left)) * far, height, math.cos(rad(left)) * far)
end

-- A piece of the map, small and far away, on land of its own. info: one of the two above. size: NEARER by night, or 1
local function stand(scene, parent, name, left, info, size)
	local form = workspace.Map.City:FindFirstChild(name)
	if not form then return end
	local far, foot, tall = info.far * size, info.foot * size, info.tall * size
	local piece = Effects.prop(parent, form, at(scene, left, far, foot), tall, info.turn + left)
	piece:ClearAllChildren()
	local high = tall * 0.8
	local land = Effects.prop(parent, "FloatingIsland", at(scene, left, far, foot - high * 0.93), high, info.turn, 1.25)
	piece.CastShadow, land.CastShadow = false, false
	return piece
end

---- Fireworks

-- Where they open: how many degrees to the left of straight ahead, and how many studs above the eye. Never behind somebody's face.
local OPEN, AWAY = { { 10, 24 }, { 29, 23 }, { 21, 28 }, { 4, 21 }, { 26, 27 }, { 13, 27 } }, 190
-- One after the other, for as long as alive() says so. colors: of all who have won
function Horizon.greet(scene, colors, alive)
	task.wait(1.1)
	local count = 0
	while alive() do
		count += 1
		local place = OPEN[(count - 1) % #OPEN + 1]
		Strokes.bloom(at(scene, place[1] + random:NextNumber(-1.5, 1.5), AWAY, place[2] + random:NextNumber(-2, 2)), colors[(count - 1) % #colors + 1], random:NextNumber(9, 12), 1.5)
		if count <= 3 then Audio.play("drum.spark", 0.8, 0.3) end
		task.wait(count == 3 and 1.6 or count < 8 and random:NextNumber(0.45, 0.8) or random:NextNumber(1.4, 2.4))
	end
end

---- What a guardian has left

-- A star with four points whose light goes around in two rays, for as long as it is there.
local TURN = 9 -- seconds for once around
local LAYERS = { { 13, 0.84 }, { 6, 0.74 }, { 1.7, 0.5 } } -- one in the other: how wide a ray is at its end, and how clear where it begins
local function lighthouse(scene, parent, left)
	local color = Color3.fromRGB(255, 190, 96)
	local part = Effects.makePart(CFrame.new(at(scene, left, 125, 17)), Vector3.one)
	Effects.halo(part, 22, { { 1, color, 0.55 }, { 0.45, color:Lerp(WHITE, 0.6), 0.25 } }, 1)
	local gui = UIKit.new("BillboardGui", { Size = UDim2.fromScale(12, 12), StudsOffset = v3(0, 0, 2), LightInfluence = 0, Brightness = 2.4 }, part)
	local star = UIKit.image(gui, { Image = Images.sparkle, ImageColor3 = color:Lerp(WHITE, 0.7), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) })
	Ambience.breathe(star, 1.3, { Size = UDim2.fromScale(0.8, 0.8) })
	local rays = {}
	for side = 0, 1 do
		for _, layer in LAYERS do
			local ends = { UIKit.new("Attachment", {}, part), UIKit.new("Attachment", {}, part) }
			UIKit.new("Beam", {
				Attachment0 = ends[1], Attachment1 = ends[2], Width0 = layer[1] * 0.05, Width1 = layer[1], FaceCamera = true, Segments = 10, LightInfluence = 0, LightEmission = 1,
				Color = ColorSequence.new(color:Lerp(WHITE, 0.45)), Transparency = NumberSequence.new(layer[2], 1),
			}, part)
			table.insert(rays, { ends = ends, side = side })
		end
	end
	local began, off = os.clock(), nil
	off = CameraRig.watch(function()
		if not part:IsDescendantOf(workspace) then return off() end
		for _, ray in rays do
			local way = CFrame.Angles(0, 2 * math.pi * ((os.clock() - began) / TURN + ray.side / 2), 0).LookVector - up * 0.1
			ray.ends[1].Position, ray.ends[2].Position = way * 2, way * 100
		end
	end)
	part.Parent = parent
end

-- A band of stars from one side of the sky to the other. They come one after the other, as if somebody drew them there.
local COUNT, FAR = 120, 130
local COMES, LASTS = 0.9, 1.6 -- seconds: when the first one is there, and until the last one is
local function band(scene, parent)
	local holder = Effects.makePart(CFrame.new(scene.CENTER + EYE), Vector3.one)
	-- share: from -1, far to the right, to 1. aside: so many degrees above the middle of the band
	local function place(share, aside)
		return (CFrame.Angles(0, math.pi + rad(14 + 55 * share), 0) * CFrame.Angles(rad(9 + 18 * share + aside), 0, 0)).LookVector * FAR
	end
	local function picture(from, to, wide, properties)
		properties.Attachment0, properties.Attachment1 = UIKit.new("Attachment", { Position = from }, holder), UIKit.new("Attachment", { Position = to }, holder)
		properties.Width0, properties.Width1, properties.TextureMode, properties.TextureSpeed, properties.LightInfluence = wide, wide, Enum.TextureMode.Stretch, 0, 0
		return UIKit.new("Beam", properties, holder)
	end
	for i, color in { Color3.fromRGB(150, 124, 255), Color3.fromRGB(255, 176, 226) } do -- its soft light
		picture(place(-0.8, 0), place(0.9, 0), 42 / i, { Texture = Images.glow, FaceCamera = true, Segments = 8, LightEmission = 0.5, Color = ColorSequence.new(color), Transparency = NumberSequence.new(0.45 + 0.15 * i) })
	end
	for i = 1, UIKit.onPhone() and COUNT / 2 or COUNT do
		local share, size = random:NextNumber(-1, 1), 1.2 + 3 * random:NextNumber() ^ 3
		local spot = place(share, 7 * (random:NextNumber() - random:NextNumber()))
		local across = spot:Cross(up).Unit * size / 2
		local star = picture(spot - across, spot + across, size, {
			Texture = Images.sparkle, FaceCamera = true, Segments = 1, LightEmission = 0.6, Brightness = 1.8, Enabled = false,
			Color = ColorSequence.new(Color3.fromRGB(206, 214, 255):Lerp(WHITE, random:NextNumber())),
		})
		task.delay(COMES + LASTS * (0.5 - share / 2), function() star.Enabled = true end)
		if i % 4 == 0 then Ambience.breathe(star, random:NextNumber(0.7, 1.6), { Width0 = size * 0.4, Width1 = size * 0.4 }) end
	end
	holder.Parent = parent
end

local LEFT = { ShoreWarden = lighthouse, StarlessRegent = band }

----

-- seats: where the castle and the gate stand, in degrees to the left of straight ahead: nobody's head is there in the last picture.
-- mist: the colour of the air (see MIST). guardian: the id of the one who has been beaten, if there was one.
function Horizon.build(scene, parent, seats, mist, guardian)
	local size = guardian and NEARER or 1
	local castle = stand(scene, parent, "Castle", seats.castle, CASTLE, size)
	stand(scene, parent, "StarGate", seats.gate, GATE, size)
	if castle then
		local toEye = (scene.CENTER + EYE - castle.Position) * v3(1, 0, 1)
		local right = toEye.Unit:Cross(up)
		for i, window in WINDOWS do
			local spot = castle.Position + toEye.Unit * castle.Size.X * 0.45 + right * window[1] * castle.Size.Y + up * (window[2] - 0.5) * castle.Size.Y
			local light = Ambience.glow(castle, castle.CFrame:PointToObjectSpace(spot), window[3] * size, LIT, 1).Parent
			light.Enabled = false
			task.delay(LIGHTS + (i - 1) * EACH, function() light.Enabled = true end)
		end
	end
	local middle = guardian and 0.5 or 0.72
	Skies.surround(scene.CENTER, MIST, function(place)
		for i, beam in Skies.pile(parent, place, 2 * MIST * math.tan(math.pi / Skies.SIDES), { 42, 15, -18 }) do
			beam.Color, beam.Transparency = ColorSequence.new(mist), NumberSequence.new(table.unpack(i == 1 and { 1, middle } or { middle, 0.2 }))
		end
	end)
	if LEFT[guardian] then LEFT[guardian](scene, parent, seats.castle + 8) end
end

return Horizon
