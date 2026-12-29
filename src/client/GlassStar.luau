-- A star of stained glass in a golden frame, with a warm light in it: Nocturne weighs her foes against one, and lets a great one
-- fall out of the sky. Two pieces stand across each other, so that it is a star from every side.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Images = require(Shared.Data.Images)
local Outline = require(Shared.Outline)
local Effects = require(script.Parent.Effects)
local Piece = Shared.Models.Nocturne.RoseStar

local GlassStar = {}
GlassStar.__index = GlassStar

local rgb, v3 = Color3.fromRGB, Vector3.new
local REACH = Piece.Size.X / 2 -- how far the points of the piece reach, in studs
local GOLD, WARM, ROSE, PALE = rgb(255, 214, 130), rgb(255, 186, 104), rgb(232, 92, 186), rgb(255, 226, 214)
-- How the two pieces are turned, and the colour of their glass, so deep that no pane is white. With more light in it, all of it
-- would look like paper
local CROSSED = { { CFrame.identity, rgb(255, 140, 212) }, { CFrame.Angles(0, math.pi / 2, 0), rgb(196, 140, 255) } }
local GLOW = 0.42

-- size: how far its points reach, in studs. shine: how brightly its glass glows, 1 if it is left out. It is gone after some
-- seconds, or with destroy.
function GlassStar.new(size, seconds, shine)
	local self = setmetatable({ size = size, plates = {}, heart = Effects.makePart(CFrame.identity, Vector3.one, seconds) }, GlassStar)
	self.model = Instance.new("Model")
	for i, info in CROSSED do
		local plate = Piece:Clone()
		self.middle = -plate.Hinge.Position
		plate.Hinge:Destroy()
		plate.Anchored, plate.CanCollide, plate.CanQuery, plate.CanTouch, plate.CastShadow = true, false, false, false, false
		local skin = plate:FindFirstChildOfClass("SurfaceAppearance")
		skin.Color, skin.EmissiveStrength = info[2], GLOW * (shine or 1)
		plate.Parent, self.plates[i] = self.model, plate
	end
	self.model.Parent = self.heart
	task.delay(0, function() -- Roblox shows lines one frame before what they are around
		if self.model.Parent then Outline(self.model).OutlineColor = GOLD end
	end)
	-- The light in it shines through between the points. It lies behind the glass, or it would be a white spot
	self.glow = Effects.halo(self.heart, size * 3.4, { { 1, ROSE, 0.45 }, { 0.62, WARM, 0.25 } }, -size * 0.6)
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Brightness, lamp.Range = WARM, 0.7, math.min(60, size * 9)
	lamp.Parent = self.heart
	return self
end

-- Puts it somewhere. place looks to where it flies, turn says how it is turned itself, grown how large it is, as a share.
function GlassStar:place(place, turn, grown)
	grown = grown or 1
	self.heart.CFrame = place
	local scale = self.size / REACH * grown
	local base = (turn or place.Rotation).Rotation + place.Position
	for i, plate in self.plates do
		plate.Size = Piece.Size * scale
		plate.CFrame = base * CROSSED[i][1] * CFrame.new(self.middle * scale)
	end
end

-- One band of its tail: from far behind it, where it is thin and clear, up to the star, and it fades again around that. No end of it
-- is ever behind the camera, or Roblox would not draw it.
function GlassStar:_band(long, width, color, clear)
	local band, front = Instance.new("Beam"), self.size * 0.9
	for i, reach in { long, -front } do
		local point = Instance.new("Attachment")
		point.Position, point.Parent = Vector3.zAxis * reach, self.heart
		band["Attachment" .. i - 1] = point
	end
	band.Texture, band.TextureMode, band.TextureLength, band.TextureSpeed = Images.glow, Enum.TextureMode.Stretch, 0.06, 0 -- its very middle: soft edges
	band:SetTextureOffset(0.47)
	band.FaceCamera, band.Segments, band.ZOffset = true, 24, -1
	band.LightEmission, band.LightInfluence, band.Brightness = 0.6, 0, 1.3
	band.Color, band.Width0, band.Width1 = ColorSequence.new(color), width * 0.15, width
	local star = long / (long + front)
	local function at(share, value) return NumberSequenceKeypoint.new(share, value) end
	band.Transparency = NumberSequence.new({ at(0, 1), at(star * 0.55, 0.45 + 0.55 * clear), at(star, clear), at(1, 1) })
	band.Parent = self.heart
end

-- From now on light, sparks and splinters of its glass stream away behind it. long: how far the light reaches, in studs, rate: how
-- many splinters come in a second.
function GlassStar:stream(long, rate)
	local size = self.size
	for _, layer in { { 1, 2.1, ROSE, 0.45 }, { 0.8, 1.15, WARM, 0.35 }, { 0.6, 0.4, PALE, 0.15 } } do -- length, width, colour, how clear
		self:_band(long * layer[1], size * layer[2], layer[3], layer[4])
	end
	for _, info in { { "shard", ROSE:Lerp(PALE, 0.35), 0.13, 1 }, { "sparkle", GOLD, 0.2, 0.8 } } do
		local sparks = Effects.emitter(info[1], info[2], size * info[3])
		sparks.EmissionDirection, sparks.SpreadAngle = Enum.NormalId.Back, Vector2.new(24, 24)
		sparks.Lifetime, sparks.Acceleration, sparks.ZOffset = NumberRange.new(0.4, 0.8), v3(0, -10, 0), -1
		sparks.Rate, sparks.Enabled = rate * info[4], true
		sparks.Parent = self.heart
	end
end

function GlassStar:destroy() self.heart:Destroy() end

return GlassStar
