-- Below the surface, for the moment in which a great wave is over everybody: light comes down in slanted rays and draws its net on the
-- floor, bubbles rise, and nothing weighs anything.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Acts = require(ReplicatedStorage.Shared.Data.Acts)
local Images = require(ReplicatedStorage.Shared.Data.Images)
local Drape = require(script.Parent.Drape)
local Effects = require(script.Parent.Effects)
local UIKit = require(script.Parent.UIKit)

local Drowned = {}

local v3, up, new = Vector3.new, Vector3.yAxis, UIKit.new
local FOAM, AQUA, WHITE = Color3.fromRGB(214, 255, 250), Color3.fromRGB(120, 240, 232), Color3.new(1, 1, 1)
local SHAFTS = { { -15, 31, 5 }, { -8, 25, 3 }, { -1, 33, 6 }, { 5, 24, 2.6 }, { 12, 30, 4.4 }, { 20, 35, 5.4 } } -- of light: x and z where they are at the floor, and how wide
local RISING = v3(0, 9, 0) -- how bubbles are pulled up, in studs a second squared

Drowned.LASTS = 0.6 -- seconds that they float. After that they fall to the floor
local LASTS, LANDS = Drowned.LASTS, 0.15

local acts = {} -- what has been made already, by hero and side

-- The water has torn them off the ground and turns them round slowly: arms and legs stay behind, and then they float up. Once it is
-- gone they come down on one knee. way: 1 or -1, to which side they turn
local function floating(id, way)
	local name = id .. way
	if not acts[name] then
		local down = LASTS + LANDS
		acts[name] = Acts.fill({
			to = 1.7, sway = 0, settle = 0.4, face = { { 0, "Closed" }, { LASTS, "Pain" }, { 1.2, "Stern" } }, grab = { { 0, 0 }, { 1.3, 0 }, { 1.6 } },
			cues = { { down, sound = "land", volume = 0.6, burst = "puff", color = FOAM, count = 5, size = 0.4, up = 0.2 } },
			body = { { 0, 0, 0.7, -0.3, 4 * way, -14, -4 * way }, { 0.2, 0.1 * way, 1.15, -0.9, 16 * way, -20, 3 * way }, { LASTS, 0.3 * way, 1.5, -1.2, 40 * way, -13, 11 * way }, { LASTS + 0.02, 0, 1.4, -1, 0, 4 }, { down, 0, 0, -1 }, { 1.35, 0, 0, -0.9 }, { 1.7 } },
			hips = { { 0, 0, -0.1, 0, 0, -8 }, { 0.3, 0, 0, 0, 0, -14 }, { LASTS, 0, 0, 0, 0, -8 }, { down, 0, -1, 0, 16, 16 }, { down + 0.1, 0, -1.4, 0.05, 16, 24 }, { 1.2, 0, -1.3, 0, 16, 20 }, { 1.7 } },
			chest = { { 0, 0, 12 }, { 0.3, -6 * way, -4 }, { LASTS, -10 * way, -10 }, { down + 0.1, 0, 18 }, { 1.2, 0, 14 }, { 1.7 } }, head = { { 0, 0, 14 }, { 0.3, -6 * way, -6 }, { LASTS, -12 * way, -16 }, { down + 0.1, 0, 22 }, { 1.1, 0, 14 }, { 1.7 } },
			left = { { 0, 0.4, 0.1, 0.8, 10 }, { 0.3, 0.76, 0.26, 0.5, 20 }, { LASTS, 0.86, 0.5, 0.14, 20 }, { down, 0.6, -0.2, 0.4, 20 }, { down + 0.1, 0.24, -0.84, 0.44, 20 }, { 1.25, 0.24, -0.84, 0.42, 20 }, { 1.7 } },
			right = { { 0, 0.5, 0, 0.7, 10 }, { 0.3, 0.8, 0.1, 0.4, 14 }, { LASTS, 0.86, 0.3, 0.16, 14 }, { down, 0.7, 0, -0.2, 14 }, { down + 0.1, 0.66, -0.3, -0.4, 14 }, { 1.25, 0.64, -0.36, -0.36, 14 }, { 1.7 } },
			leftFoot = { { 0, 0, 0.3, 0.9, 0, 10 }, { 0.3, 0, 0.25, 0.6, 0, 34 }, { LASTS, -0.05, 0.2, 0.15, 0, 46 }, { down, 0, 0, 0.85, -4 }, { 1.35, 0, 0, 0.85, -4 }, { 1.7 } },
			rightFoot = { { 0, 0.1, 0.2, 0.5, 14, 20 }, { 0.3, 0.14, 0.4, 0, 14, 44 }, { LASTS, 0.16, 0.62, -0.5, 14, 56 }, { down, 0.26, 0, -0.75, 20, 60 }, { 1.35, 0.26, 0, -0.75, 20, 60 }, { 1.7 } },
		}, Acts.of(id).idle)
	end
	return acts[name]
end

local function bubbles(props, parent)
	local emitter = new("ParticleEmitter", {
		Texture = Images.bubble, Color = ColorSequence.new(FOAM), LightInfluence = 0, LightEmission = 0.5, Brightness = 1.3, Acceleration = RISING, Drag = 1.4, Lifetime = NumberRange.new(0.6, 1),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.8, 0.25), NumberSequenceKeypoint.new(1, 1) }), RotSpeed = NumberRange.new(-60, 60),
	})
	for key, value in props do emitter[key] = value end
	emitter.Parent = parent
	return emitter
end

-- From the cut to a picture until the next cut. units: whoever is hit by it, for the acts of their next blow.
function Drowned.show(scene, units)
	local center, folder = scene.CENTER, Instance.new("Folder")
	folder.Name, folder.Parent = "Drowned", scene.folder
	Effects.untilCut(folder)
	local function part(place, size)
		local holder = Effects.makePart(place, size)
		holder.Parent = folder
		return holder
	end
	local holder = part(CFrame.new(center), Vector3.one)
	local function beam(from, to, props)
		local line = new("Beam", { Attachment0 = new("Attachment", { CFrame = from }, holder), Attachment1 = new("Attachment", { CFrame = to }, holder), LightInfluence = 0, LightEmission = 1 })
		for key, value in props do line[key] = value end
		line.Parent = holder
	end
	for _, shaft in SHAFTS do
		local x, z, wide = table.unpack(shaft)
		for i = 0, 2 do -- narrow ones inside of wide ones, for soft edges
			beam(CFrame.new(x + 11, 34, z), CFrame.new(x, -2, z), {
				FaceCamera = true, Segments = 1, Width0 = wide * (0.5 - 0.15 * i), Width1 = wide * (1 - 0.3 * i), Color = ColorSequence.new(WHITE, AQUA), Transparency = NumberSequence.new(0.72, 0.94),
			})
		end
	end
	for i = 1, 2 do -- two nets that slide against each other. They begin before the camera, not behind it
		local flat, near, far = CFrame.fromMatrix(Vector3.zero, Vector3.zAxis, -Vector3.xAxis), v3(4, 0.12 + 0.04 * i, 13), v3(4, 0.12 + 0.04 * i, 48)
		beam(flat + near, flat + far, {
			Segments = 10, Width0 = 48, Width1 = 48, Texture = Images.caustics, TextureMode = Enum.TextureMode.Wrap, TextureLength = 15 + 5 * i, TextureSpeed = i == 1 and 0.12 or -0.09, Color = ColorSequence.new(FOAM), Transparency = NumberSequence.new(0.45),
		})
	end
	-- What the wave has torn along, and what goes on rising from the floor
	local all = part(CFrame.new(center + v3(0, 7, 17)), v3(34, 14, 14))
	bubbles({ Rate = 90, Speed = NumberRange.new(2, 6), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(25, 25), Size = NumberSequence.new(0.22, 0.4) }, all):Emit(60)
	bubbles({ Rate = 0, Speed = NumberRange.new(9, 20), EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(30, 30), Drag = 5, Size = NumberSequence.new(0.5, 0.9), Lifetime = NumberRange.new(0.25, 0.5) }, all):Emit(70)
	for i, unit in units do
		if unit.form or unit.fallen then continue end
		local model = unit.actor.model
		unit.motion, unit.unlit = floating(unit.def.id, i % 2 * 2 - 1), true
		Drape.gust(model, v3(-3, 9, -5), 1.1)
		bubbles({ Rate = 34, Speed = NumberRange.new(2, 5), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(35, 35), Size = NumberSequence.new(0.16, 0.34) }, part(CFrame.new(unit.ground + up * 6.4), v3(1.6, 0.6, 1.2))):Emit(5)
	end
end

return Drowned
