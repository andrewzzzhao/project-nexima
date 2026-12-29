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

-- Areas that lie on each other share the room: each of the two ends halfway between their middles. An area is { at = its middle, size },
-- and gets low and high, its corners.
function Room.divide(areas)
	for _, area in areas do
		area.low, area.high = area.at - area.size / 2, area.at + area.size / 2
	end
	for i, one in areas do
		for k = i + 1, #areas do
			local other = areas[k]
			local over = (one.size + other.size) / 2 - Vector2.new(math.abs(one.at.X - other.at.X), math.abs(one.at.Y - other.at.Y))
			if over.X <= 0 or over.Y <= 0 then continue end
			local middle = (one.at + other.at) / 2
			if over.X < over.Y then -- side by side
				local left, right = one, other
				if one.at.X > other.at.X then left, right = other, one end
				left.high = Vector2.new(math.min(left.high.X, middle.X), left.high.Y)
				right.low = Vector2.new(math.max(right.low.X, middle.X), right.low.Y)
			else -- one above the other
				local upper, lower = one, other
				if one.at.Y > other.at.Y then upper, lower = other, one end
				upper.high = Vector2.new(upper.high.X, math.min(upper.high.Y, middle.Y))
				lower.low = Vector2.new(lower.low.X, math.max(lower.low.Y, middle.Y))
			end
		end
	end
end

-- Where a camera has to be to see all of these places in one part of the picture, from as near as possible. look: where it looks.
-- part: the left, top, right and low end of that part, as shares of the picture. below: how much of the room that is left goes below
-- them, 0.5 for the same as above. The second result is whether they fill the height of that part, and not its width.
function Room.fit(places, look, fov, part, below)
	local screen, turn = workspace.CurrentCamera.ViewportSize, CFrame.lookAt(Vector3.zero, look)
	local tall = 2 * math.tan(math.rad(fov / 2)) -- what a camera sees at a distance of one stud
	local wide = tall * screen.X / screen.Y
	-- Each side of that part is a plane through the camera, and every place is on the inner side of it
	local function between(axis, low, high)
		local most, least = math.huge, -math.huge
		for _, place in places do
			local at = turn:PointToObjectSpace(place)
			most, least = math.min(most, at[axis] + low * at.Z), math.max(least, at[axis] + high * at.Z)
		end
		return (most - least) / (high - low), function(forward, share) return (most + low * forward) * (1 - share) + (least + high * forward) * share end
	end
	local x, right = between("X", (part.left - 0.5) * wide, (part.right - 0.5) * wide)
	local y, above = between("Y", (0.5 - part.low) * tall, (0.5 - part.top) * tall)
	local forward = math.min(x, y)
	return turn * Vector3.new(right(forward, 0.5), above(forward, below), -forward), y < x
end

return Room
