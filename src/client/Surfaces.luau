-- How things are made to look: stone is dull and has edges that are worn light, ice and flying stones have an edge of light, and
-- polished metal shows one hard point of it. All of it works without pictures of its own.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local UIKit = require(script.Parent.UIKit)

local Pieces = ReplicatedStorage.Shared.Models.Strokes

local Surfaces = {}

Surfaces.STONE = Enum.Material.Plaster -- the light spreads evenly on it, and it has hardly any grain
Surfaces.FLOOR = Color3.fromRGB(255, 165, 178) -- the violet of the battlefield for Surfaces.rock, whose picture is blue
local WORN = 0.3 -- how much lighter the edges of stone are than the rest of it
local WHITE = Color3.new(1, 1, 1)

function Surfaces.worn(color) return color:Lerp(WHITE, WORN) end

-- A broken piece of stone with facets: pale on its upper side and dark below. It is anchored and has no parent yet.
function Surfaces.rock(color, size)
	local part, skin = Pieces.Boulder:Clone(), Pieces.Skins.Frost:Clone()
	skin.Color, skin.EmissiveStrength, skin.Parent = color, 0.1, part
	part.Size, part.Anchored = size, true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	return part
end

-- An edge of light around something that stands before the dark: a part, or a model with many of them, which cost no more than one.
function Surfaces.edge(thing, color, clear)
	return UIKit.new("Highlight", {
		Name = "Edge", FillTransparency = 1, OutlineColor = color, OutlineTransparency = clear or 0.15, DepthMode = Enum.HighlightDepthMode.Occluded,
	}, thing)
end

-- The point of light on polished metal: small, hard, and always at the same place. at: where on the part. size: in studs
function Surfaces.glint(part, at, size, color)
	local spot = UIKit.new("Attachment", { Name = "Glint", Position = at }, part)
	return UIKit.new("ParticleEmitter", {
		Texture = Images.sparkle, Color = ColorSequence.new(color:Lerp(WHITE, 0.7)), LightEmission = 0.8, LightInfluence = 0, Brightness = 2, ZOffset = 0.5,
		Rate = 2.5, Lifetime = NumberRange.new(0.8), Speed = NumberRange.new(0), LockedToPart = true, Rotation = NumberRange.new(-8, 8),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.6), NumberSequenceKeypoint.new(0.5, size), NumberSequenceKeypoint.new(1, size * 0.6) }),
	}, spot)
end

return Surfaces
