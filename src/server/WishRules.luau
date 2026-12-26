-- Decides what each wish gives. No Instances or saving here, so the odds can be tested on their own.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Wishes = require(ReplicatedStorage.Shared.Data.Wishes)

local WishRules = {}

-- banner: an entry of Wishes.banners. counters: { Total, Since5, Since4 }, updated in place; on limited banners also
-- Promised, which is true while the next 5-star hero has to be the featured one. random: () -> number in [0, 1)
-- Returns the star rating and the id of what came out.
function WishRules.roll(banner, counters, random)
	local roll = random()
	local rarity = 2
	local limit = 0
	for _, stars in { 5, 4, 3 } do
		limit += Wishes.rates[stars]
		if roll < limit then
			rarity = stars
			break
		end
	end
	if counters.Since5 + 1 >= Wishes.guarantee5 then
		rarity = 5
	elseif rarity < 4 and counters.Since4 + 1 >= Wishes.guarantee4 then
		rarity = 4
	end

	counters.Total += 1
	counters.Since5 = rarity == 5 and 0 or counters.Since5 + 1
	counters.Since4 = rarity >= 4 and 0 or counters.Since4 + 1

	if rarity == 5 and banner.featured then
		counters.Promised = not (counters.Promised or random() < Wishes.featuredChance)
		if not counters.Promised then return rarity, banner.featured end
	end
	local pool = Wishes.pool[rarity]
	return rarity, pool[math.min(#pool, math.floor(random() * #pool) + 1)]
end

return WishRules
