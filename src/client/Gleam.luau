-- A slanted ray of light that runs across a card or a banner. What it runs across has to cut off what sticks out (ClipsDescendants).
-- Returns a function that puts it somewhere on its way: 0 is before the left edge, and 1 behind the right one.
local UIKit = require(script.Parent.UIKit)

local point = NumberSequenceKeypoint.new
local SHAPE = NumberSequence.new({ point(0, 1), point(0.5, 0.25), point(1, 1) })

-- wide: of the ray, in units
return function(parent, wide)
	local ray = UIKit.frame(parent, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, wide, 3, 0), Rotation = 24, BackgroundColor3 = UIKit.WHITE, ZIndex = 5 })
	UIKit.new("UIGradient", { Transparency = SHAPE }, ray)
	local function put(share) ray.Visible, ray.Position = share > 0 and share < 1, UDim2.fromScale(-0.25 + 1.5 * share, 0.5) end
	put(0)
	return put
end
