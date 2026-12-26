--[[
The wishing fountain: prices, odds and what can come out. The odds screen in the game is built from this table.

Gems are only earned by playing. If they are ever sold for Robux, the fountain becomes a "paid random item" and
Roblox requires the odds to stay visible and PolicyService's ArePaidRandomItemsRestricted to be checked first.
]]
return {
	options = {
		Single = { cost = 100, count = 1 },
		Ten = { cost = 1000, count = 10 },
	},
	-- The banners, from left to right. "featured" is a hero who can only be met there, which makes it a limited banner.
	-- "counts" names the counters in the player's data; limited banners share theirs, so a guarantee carries over to the
	-- next one. A limited banner stays open until it is taken off this list.
	banners = {
		{ id = "Celeste", name = "Light of a Dead Moon", featured = "Celeste", counts = "LimitedWishes" },
		{ id = "Standard", name = "Lost Worlds", counts = "Wishes" },
	},
	-- How often a 5-star hero on a limited banner is the featured one. After someone else, the next one is always them.
	featuredChance = 0.5,
	-- Chance of each star rating. Apart from a featured hero, everything within a rating is equally likely.
	rates = { [5] = 0.01, [4] = 0.10, [3] = 0.30, [2] = 0.59 },
	guarantee5 = 50, -- the 50th wish without a 5-star is always a 5-star
	guarantee4 = 10, -- the 10th wish without a 4-star or better is always at least a 4-star
	pool = {
		[5] = { "Astra", "Orion" },
		[4] = { "Kai", "Mira", "Bram", "Juno", "Sable", "Tolly" },
		[3] = { "TideBlade", "LanternStaff", "HarborShield", "GaleSpear", "CometCharm" },
		[2] = { "Stardust", "DriftShard", "EmberDust", "MoonPetal" },
	},
	-- Every copy after the first gives a hero their next awakening (Data.Awakenings). After that copies turn into Gems.
	maxCopies = 7,
	gemsForExtraCopy = { [5] = 300, [4] = 30 },
	colors = {
		[5] = Color3.fromRGB(255, 205, 90),
		[4] = Color3.fromRGB(190, 120, 255),
		[3] = Color3.fromRGB(90, 170, 255),
		[2] = Color3.fromRGB(130, 190, 235),
	},
}
