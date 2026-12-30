-- The wind on the home island: a breeze that never quite stops, and every few seconds a gust that travels across the island, so
-- that petals, banners, smoke, grass and coats answer it one after the other. And the puffs of wind high above it, where battles
-- are and heroes are looked at.
local Wind = { way = Vector3.new(0.87, 0, 0.5).Unit } -- where it blows to

local EVERY, FAST, SWELL = 9, 26, 1.1 -- seconds between two gusts, studs a second, and seconds until one is at its strongest
local HIGH = 1000 -- studs: nothing that is up there belongs to the island
local ACROSS = Vector3.new(-0.91, 0, 0.41) -- where it blows to there: along the row that a team stands in
local PUFFS, LATE, LONG = 6, 0.05, 1.5 -- seconds between two puffs, seconds that one arrives later for every stud, and seconds that it takes

-- How hard it blows at a place: about 0.2 to 0.5 all the time, and up to 1.4 in a gust.
function Wind.at(place, now)
	local time = now - place:Dot(Wind.way) / FAST -- of the air that arrives here now
	local since = time % EVERY / SWELL
	local gust = since * math.exp(1 - since) * (0.75 + 0.25 * math.sin(time // EVERY * 2.4))
	return 0.34 + 0.09 * math.sin(time * 0.9) + 0.05 * math.sin(time * 2.3) + gust
end

-- What takes hold of hair and clothes at a place: where the wind blows to, how many seconds ago the last puff arrived there, how
-- many it takes, how strong it is (at most 1), and how far it turns aside. On the island that is the gust which everything there
-- feels. High above puffs come after 5 to 7 seconds, and no two in a row are alike.
function Wind.puff(place, now)
	if place.Y < HIGH then
		local time = now - place:Dot(Wind.way) / FAST
		return Wind.way, time % EVERY, 3 * SWELL, 0.75 + 0.25 * math.sin(time // EVERY * 2.4), 0
	end
	local time = now - place:Dot(ACROSS) * LATE
	local count = time // PUFFS
	return ACROSS, time % PUFFS - count * 0.618 % 1 * 1.4, LONG, 0.65 + 0.35 * (count * 0.382 % 1), (count * 0.755 % 1 - 0.5) * 0.5
end

-- How hard a puff blows, from 0 to 1, when a share of its time has gone by.
function Wind.push(share) return share > 0 and share < 1 and 6.75 * share * (1 - share) * (1 - share) or 0 end

return Wind
