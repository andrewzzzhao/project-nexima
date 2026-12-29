--[[
What the shop has. cost is { kind, amount }, where kind is Coins, Gems or a material of Data/Items, and gives is { kind, amount }
or a piece of equipment as { slot = , rarity = }. The server looks up everything here, so a player can only say which one.

robux is empty: the game sells nothing for Robux, and there is no code for it yet. Products belong to the owner of the game, who
makes them on Roblox's creator page. Before entering any, read Roblox's rules for paid random items: once Gems can be bought, a
wish is one of them, so the chance of every single result has to be shown before, and nobody may be offered them for whom
PolicyService says ArePaidRandomItemsRestricted.
]]
local Shop = {
	robux = {},

	-- One a day, which begins at midnight UTC. After the last one they begin again. Nobody loses anything by staying away
	gifts = { { "Coins", 1000 }, { "Gems", 60 }, { "EmberDust", 4 }, { "Coins", 2000 }, { "MoonPetal", 4 }, { "Coins", 3000 }, { "Gems", 200 } },

	-- In the order of the page. They cost about as many Gems as the wins bring that one would need for these Coins at the last depth
	coins = {
		{ id = "Purse", name = "Purse of Coins", cost = { "Gems", 40 }, gives = { "Coins", 1000 } },
		{ id = "Chest", name = "Chest of Coins", cost = { "Gems", 160 }, gives = { "Coins", 4400 } },
		{ id = "Hoard", name = "Harbor Hoard", cost = { "Gems", 480 }, gives = { "Coins", 14000 } },
	},
	gear = { -- what equipment becomes in a rebirth can be made into equipment again
		{ slot = "Blade", material = "EmberDust" }, { slot = "Crown", material = "Stardust" },
		{ slot = "Cloak", material = "DriftShard" }, { slot = "Charm", material = "MoonPetal" },
	},
	pieces = { { rarity = 3, amount = 6 }, { rarity = 4, amount = 20 } }, -- how many materials each of them costs, by its stars
}

local DAY = 24 * 60 * 60

-- Everything that can be bought, by its id
Shop.offers = {}
for _, offer in Shop.coins do Shop.offers[offer.id] = offer end
for _, info in Shop.gear do
	for _, piece in Shop.pieces do
		Shop.offers[info.slot .. piece.rarity] = { cost = { info.material, piece.amount }, gives = { slot = info.slot, rarity = piece.rarity } }
	end
end

function Shop.today() return os.time() // DAY end

-- Seconds until the next day begins.
function Shop.wait() return DAY - os.time() % DAY end

-- The next gift: { kind, amount }, its number, and whether it is there already.
function Shop.gift(data)
	local number = data.Gift.Count % #Shop.gifts + 1
	return Shop.gifts[number], number, data.Gift.Day < Shop.today()
end

-- How much of something a player has.
function Shop.has(data, kind)
	if kind == "Coins" or kind == "Gems" then return data[kind] end
	return data.Inventory[kind] or 0
end

return Shop
