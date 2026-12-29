-- The wind on the home island: a breeze that never quite stops, and every few seconds a gust that travels across the island, so
-- that petals, banners, smoke, grass and coats answer it one after the other.
local Wind = { way = Vector3.new(0.87, 0, 0.5).Unit } -- where it blows to

local EVERY, FAST, SWELL = 9, 26, 1.1 -- seconds between two gusts, studs a second, and seconds until one is at its strongest

-- How hard it blows at a place: about 0.2 to 0.5 all the time, and up to 1.4 in a gust.
function Wind.at(place, now)
	local time = now - place:Dot(Wind.way) / FAST -- of the air that arrives here now
	local since = time % EVERY / SWELL
	local gust = since * math.exp(1 - since) * (0.75 + 0.25 * math.sin(time // EVERY * 2.4))
	return 0.34 + 0.09 * math.sin(time * 0.9) + 0.05 * math.sin(time * 2.3) + gust
end

return Wind
