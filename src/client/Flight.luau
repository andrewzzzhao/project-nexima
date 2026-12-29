-- Small pictures that fly over the screen in an arc: coins into the counter, a face onto its place in the team.
local TweenService = game:GetService("TweenService")

local Effects = require(script.Parent.Effects)
local UIKit = require(script.Parent.UIKit)

local Flight = {}

local FLY, GAP = 0.5, 0.045 -- seconds that a coin flies, and until the next one follows

-- The middle of something, in the units of a root from UIKit.screen.
function Flight.spot(thing, root)
	return (thing.AbsolutePosition + thing.AbsoluteSize / 2 - root.AbsolutePosition) / root.UIScale.Scale
end

-- Goes along an arc and waits for its end. info: from and to, seconds, and bend, which is how far it swings out to its left as a
-- share of the way. step(place, how much of the way is done, how much of the time)
local function along(info, step)
	local way, from, to = info.to - info.from, info.from, info.to
	local corner = from + way * 0.4 + Vector2.new(way.Y, -way.X) * info.bend
	Effects.animate(info.seconds, function(t)
		local s = TweenService:GetValue(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		local at = from:Lerp(corner, s):Lerp(corner:Lerp(to, s), s)
		step(UDim2.fromOffset(at.X, at.Y), s, t)
	end)
end

-- One picture on its way, and waits until it is there. look is what an image needs. info: as above, and how big it is at both
-- ends (small and big), and spins, for coins.
function Flight.go(root, look, info)
	local picture = UIKit.image(root, look)
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	along(info, function(place, s, t)
		local size = info.small + (info.big - info.small) * s
		local wide = info.spins and 0.2 + 0.8 * math.abs(math.cos(t * math.pi * info.spins)) or 1
		picture.Position, picture.Size = place, UDim2.fromOffset(size * wide, size)
	end)
	picture:Destroy()
end

-- The same with something that is there already, like a card, which is gone afterwards. small and big: how many times its size.
function Flight.carry(thing, info)
	thing.AnchorPoint = Vector2.new(0.5, 0.5)
	local scale = UIKit.new("UIScale", {}, thing)
	along(info, function(place, s, t)
		thing.Position, thing.Rotation = place, 10 * math.sin(t * math.pi)
		scale.Scale = info.small + (info.big - info.small) * s
	end)
	thing:Destroy()
end

-- Some coins jump out of a place and fly to a counter, which jumps for each of them. onArrive() runs with the first one.
function Flight.into(root, look, from, counter, count, onArrive)
	local goal = Flight.spot(counter, root)
	for i = 1, count do
		task.delay((i - 1) * GAP, function()
			if not root.Parent then return end
			local angle, own = i * 2.4, table.clone(look) -- around the place, so that they don't lie on each other
			own.ScaleType, own.ZIndex = Enum.ScaleType.Stretch, 20
			Flight.go(root, own, { from = from + Vector2.new(34 * math.cos(angle), 26 * math.sin(angle)), to = goal, small = 34, big = 22, seconds = FLY, bend = 0.2 + 0.09 * math.sin(i * 1.7), spins = 3 })
			if not counter.Parent then return end
			UIKit.bump(counter)
			if i == 1 and onArrive then onArrive() end
		end)
	end
end

return Flight
