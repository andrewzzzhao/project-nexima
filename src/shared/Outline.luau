-- The line around characters that makes them look drawn: a very dark tone of their own colour (black without one), a little
-- see-through, because it would be too thick otherwise and can't be made thinner. The same Highlight also flashes when they are hit.
local INK, CLEAR = Color3.fromRGB(25, 18, 35), 0.22

return function(model, color)
	local outline = Instance.new("Highlight")
	outline.FillTransparency = 1
	outline.OutlineColor = color and INK:Lerp(Color3.new(color.R * 0.4, color.G * 0.4, color.B * 0.4), 0.5) or INK
	outline.OutlineTransparency = CLEAR
	outline:SetAttribute("Clear", CLEAR) -- what it goes back to
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Parent = model
	return outline
end
