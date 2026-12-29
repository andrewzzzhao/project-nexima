-- The picture of a move: the small drawing of its own, or as long as there is none the sign of the weapon, the element or a star.
-- def is a hero or a form of theirs, and slot "basic", "skill", "special" or "ultimate".
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)

return function(def, slot)
	local own = Images.moves[def.id]
	local picture = own and own[slot]
	if picture and picture ~= "" then return picture end
	return Images[slot == "basic" and def.icon or slot == "special" and "star" or def.element]
end
