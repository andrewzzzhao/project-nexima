-- The team cards that help in a battle, for a moment at its start: above the name of the place, in the lower left corner.
local CardFace = require(script.Parent.CardFace)
local UIKit = require(script.Parent.UIKit)

local WIDE, GAP = 62, 8
local STAYS = 1.3 -- seconds: they are gone before one sees the team

-- deck: { { id, rank }, … }
return function(root, deck)
	for i, held in deck do
		local place = UDim2.new(0, 74 + (i - 1) * (WIDE + GAP), 1, -190)
		local card = CardFace(root, WIDE, held.id, held.rank, { AnchorPoint = Vector2.new(0, 1), Position = place, ZIndex = 4 }, true)
		UIKit.glide(card, -330, 0, 0.25 + i * 0.05, place)
		task.delay(STAYS + i * 0.03, function() UIKit.pop(card, true).Completed:Once(function() card:Destroy() end) end)
	end
end
