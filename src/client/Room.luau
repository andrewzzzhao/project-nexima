-- Finds room on the screen for what belongs to the figures of a battle: their numbers, words and plates. Everything is in layout units
-- (see UIKit.screen). A box is { at = its middle, size, cost = how bad it is to lie on it, 1 if left out }.
local Room = {}

-- Where a place in the world is on the screen, and how many pixels a stud is long there. What is behind the camera is far out on the
-- side to which one would have to turn.
function Room.see(camera, scale, place)
	local seen, half = camera.CFrame:PointToObjectSpace(place), camera.ViewportSize / scale / 2
	local stud = half.Y / math.tan(math.rad(camera.FieldOfView / 2)) / math.max(1, -seen.Z)
	return half + Vector2.new(seen.X, -seen.Y) * stud, stud
end

-- The nearest place at which a box is inside of the picture. edge: the share of the picture that stays free all around
function Room.inside(at, size, screen, edge)
	local low = screen * edge + size / 2
	local high = screen - low
	return Vector2.new(low.X < high.X and math.clamp(at.X, low.X, high.X) or screen.X / 2, low.Y < high.Y and math.clamp(at.Y, low.Y, high.Y) or screen.Y / 2)
end

-- How much of a box would lie on others, as a share of it, by what that costs.
function Room.covered(at, size, taken)
	local sum = 0
	for _, box in taken do
		local x, y = (size.X + box.size.X) / 2 - math.abs(at.X - box.at.X), (size.Y + box.size.Y) / 2 - math.abs(at.Y - box.at.Y)
		if x > 0 and y > 0 then sum += math.min(x, size.X) * math.min(y, size.Y) / (size.X * size.Y) * (box.cost or 1) end
	end
	return sum
end

local function under(at, size, taken)
	for _, box in taken do
		local room = (size + box.size) / 2
		if math.abs(at.X - box.at.X) < room.X - 0.5 and math.abs(at.Y - box.at.Y) < room.Y - 0.5 then return box end
	end
	return nil
end

local WAYS = { Vector2.new(0, -1), Vector2.new(1, 0), Vector2.new(-1, 0), Vector2.new(0, 1) }

-- The nearest place where a box covers none of the others: above, beside or below what is in its way.
function Room.free(at, size, taken, screen, edge)
	if not under(at, size, taken) then return at end
	local best, nearest = at, math.huge
	for _, way in WAYS do
		local spot = at
		for _ = 1, 8 do -- there may be something else behind that
			local box = under(spot, size, taken)
			if not box then break end
			local room = (size + box.size) / 2
			spot = way.X == 0 and Vector2.new(spot.X, box.at.Y + way.Y * room.Y) or Vector2.new(box.at.X + way.X * room.X, spot.Y)
		end
		local far = (spot - at).Magnitude
		if far < nearest and not under(spot, size, taken) and Room.inside(spot, size, screen, edge) == spot then best, nearest = spot, far end
	end
	return best
end

return Room
