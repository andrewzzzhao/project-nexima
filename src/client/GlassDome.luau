-- The dome of glass that Nocturne closes over the team.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Effects = require(script.Parent.Effects)

local GlassDome = {}

local v3 = Vector3.new

-- Closes over a place within some seconds, and is gone after life seconds. Returns a function that lets it vanish sooner.
function GlassDome.open(center, seconds, life)
	local dome = ReplicatedStorage.Shared.Models.Props.GlassDome:Clone()
	dome.Size, dome.CFrame = v3(2, 1, 2), CFrame.new(center + v3(0, 0.5, 0))
	dome.Parent = Effects.makePart(CFrame.new(center), Vector3.one, life)
	Effects.tween(dome, seconds, { Size = v3(23, 11.5, 23), Position = center + v3(0, 5.75, 0) }, Enum.EasingStyle.Back)
	Effects.tween(dome, life, { Orientation = v3(0, 100, 0) }, Enum.EasingStyle.Linear)
	return function(fade) Effects.tween(dome, fade, { Transparency = 1 }) end
end

return GlassDome
