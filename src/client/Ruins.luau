-- What stands around the stage and floats behind it, as dark shapes for films that have a sky of their own. A veil in front of all of
-- it would dim that sky just where it glows, at its horizon. So each piece has a double without its picture, in one deep colour that
-- still has light and shade, and only one of the two can be seen.
local Ruins = {}
Ruins.__index = Ruins

local WHITE = Color3.new(1, 1, 1)
local TONE = 0.1 -- how much lighter than the colour of the ruins they are, because hardly any light falls on them
local MORNING = Color3.fromRGB(176, 142, 178) -- what they turn into before they get their own colours back, when it gets light during a film

function Ruins.new(arena)
	local self = setmetatable({ pieces = {}, pictures = {}, shown = false }, Ruins)
	for _, piece in arena:GetChildren() do
		if piece.Name == "Gateway" then -- the light in the gate
			for _, gui in piece:GetChildren() do
				if gui:IsA("SurfaceGui") then table.insert(self.pictures, gui) end
			end
		end
		if not piece:IsA("MeshPart") then continue end
		local dark = piece:Clone()
		dark:ClearAllChildren()
		dark.Name, dark.TextureID, dark.Material, dark.CastShadow, dark.Transparency = "Dark", "", Enum.Material.SmoothPlastic, false, 1
		dark.Parent = arena
		table.insert(self.pieces, { piece = piece, dark = dark, clear = piece.Transparency })
	end
	return self
end

-- color: that of the ruins (the first one, if there are two), or nil: as they are by day. level: from 1 on it is as dark as it gets, and with 0 it is day.
function Ruins:show(color, level)
	local on = color ~= nil and level > 0
	if on ~= self.shown then
		self.shown = on
		for _, gui in self.pictures do gui.Enabled = not on end
		for _, one in self.pieces do
			if on then one.dark.CFrame = one.piece.CFrame end -- some of them sway
			one.piece.Transparency, one.dark.Transparency = on and 1 or one.clear, on and 0 or 1
		end
	end
	if not on then return end
	if typeof(color) == "table" then color = color[1] end -- before a horizon that glows (see Skies)
	local tone = MORNING:Lerp(color:Lerp(WHITE, TONE), level)
	if tone == self.tone then return end
	self.tone = tone
	for _, one in self.pieces do one.dark.Color = tone end
end

return Ruins
