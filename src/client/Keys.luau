-- Motion through key poses, for bodies that no clip moves. It flows through the keys instead of stopping at each of them,
-- and starts with whatever pose and speed the body already has.
local Keys = {}

-- The speed at a key: 0 where a value turns around, so that it never swings past a key.
local function speedAt(before, after)
	if before * after <= 0 then return 0 end
	return 2 * before * after / (before + after)
end

-- from, speed: the values at the start, and how fast they change. keys: a list of { seconds, value, value … }. A first key
-- at 0 seconds is where the body already is, in full motion.
-- Returns the values after some seconds, how fast they change, whether the last key is behind, the number of the next key, and
-- how much of the way to it is done.
function Keys.at(from, speed, keys, time)
	local count = #keys
	local pose, change = {}, {}
	if time >= keys[count][1] then
		for i = 1, #from do pose[i], change[i] = keys[count][i + 1], 0 end
		return pose, change, true, count, 1
	end
	local k = 1
	while time >= keys[k][1] do k += 1 end
	local began = k > 1 and keys[k - 1][1] or 0
	local length = keys[k][1] - began
	local x = (time - began) / length
	for i = 1, #from do
		local a, b = k > 1 and keys[k - 1][i + 1] or from[i], keys[k][i + 1]
		local slope = (b - a) / length
		local first, last = 0, 0
		if began == 0 and k > 1 then
			first = slope
		elseif k > 1 then
			local early = k > 2 and keys[k - 2] or nil
			first = speedAt((a - (early and early[i + 1] or from[i])) / (began - (early and early[1] or 0)), slope)
		else
			first = math.clamp(speed[i], -2 * math.abs(slope) - 20, 2 * math.abs(slope) + 20)
		end
		if k < count then last = speedAt(slope, (keys[k + 1][i + 1] - b) / (keys[k + 1][1] - keys[k][1])) end
		pose[i] = (1 + 2 * x) * (1 - x) ^ 2 * a + x * x * (3 - 2 * x) * b + length * (x * (1 - x) ^ 2 * first - x * x * (1 - x) * last)
		change[i] = 6 * x * (1 - x) * slope + (1 - 4 * x + 3 * x * x) * first + (3 * x * x - 2 * x) * last
	end
	return pose, change, false, k, x
end

return Keys
