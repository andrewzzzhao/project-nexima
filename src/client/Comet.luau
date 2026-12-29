-- A ball of light with a tail, for whoever moves it. glow: how wide the light around it is, in studs.
local Ambience = require(script.Parent.Ambience)
local Effects = require(script.Parent.Effects)
local UIKit = require(script.Parent.UIKit)

local new = UIKit.new

return function(place, size, color, glow)
	local ball = Effects.makePart(CFrame.new(place), Vector3.one * size)
	ball.Shape, ball.Material, ball.Color, ball.Transparency = Enum.PartType.Ball, Enum.Material.Neon, Effects.neon(color:Lerp(UIKit.WHITE, 0.3)), 0
	local up = Vector3.yAxis * size * 0.41
	new("Trail", {
		Attachment0 = new("Attachment", { Position = up }, ball), Attachment1 = new("Attachment", { Position = -up }, ball),
		FaceCamera = true, Lifetime = 0.7, MinLength = 0.05, LightEmission = 0.5, LightInfluence = 0, Brightness = 1.4, Color = ColorSequence.new(color),
		Transparency = NumberSequence.new(0.1, 1), WidthScale = NumberSequence.new(1, 0),
	}, ball)
	Ambience.glow(ball, Vector3.zero, glow, color, 0.8)
	return ball
end
