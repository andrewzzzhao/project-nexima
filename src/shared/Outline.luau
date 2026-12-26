-- The dark line around characters that makes them look drawn. The same Highlight also flashes when they are hit.
return function(model)
	local outline = Instance.new("Highlight")
	outline.FillTransparency = 1
	outline.OutlineColor = Color3.fromRGB(25, 18, 35)
	outline.OutlineTransparency = 0
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Parent = model
	return outline
end
