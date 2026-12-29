--[[
Equipment: four pieces for every hero, found after won fights or in the fountain.

How a piece is saved:
  Slot   = "Blade"                  where it is worn
  Rarity = 3                        1 to 5 stars: how strong it is, and how far it can be raised
  Level  = 0                        up to 4 for each star
  Main   = "attack"                 its main stat, which grows with every level
  Extra  = { { "crit", 1.2 } }      random stats, and how much luck went into each. Every 4th level adds to one of them
  From   = "BrokenShore"            the stage it was found in, or which of Data.Items it is

Only the luck is saved, not the amounts. So changing the numbers here changes every piece that anyone has.
]]
local Items = require(script.Parent.Items)
local Images = require(script.Parent.Images)

local Gear = {
	most = 200, -- how many pieces a player can keep
	order = { "Blade", "Crown", "Cloak", "Charm" },
	slots = {
		Blade = { main = { "attack" }, icon = "Sword" },
		Crown = { main = { "hp" }, icon = "Crown" },
		Cloak = { main = { "defense" }, icon = "Cloak" },
		Charm = { main = { "speed", "crit", "damage" }, icon = "Charm" },
	},
	-- unit: how much one star at level 0 gives. Shares are added to a hero's bonuses, the rest to their stats.
	stats = {
		hp = { name = "HP", unit = 75 },
		attack = { name = "Attack", unit = 9 },
		defense = { name = "Defense", unit = 3.5 },
		speed = { name = "Speed", unit = 1.2 },
		crit = { name = "Crit chance", unit = 0.025, share = true },
		damage = { name = "Damage", unit = 0.014, share = true },
	},
	statOrder = { "hp", "attack", "defense", "speed", "crit", "damage" },
	raise = 4, -- a random stat grows at every level that can be divided by this
	luck = { 0.4, 0.7 }, -- what a random stat gains each time, in units
	colors = {
		Color3.fromRGB(176, 184, 208), Color3.fromRGB(112, 214, 150), Color3.fromRGB(90, 170, 255),
		Color3.fromRGB(190, 120, 255), Color3.fromRGB(255, 205, 90),
	},
}

local STRENGTH = { 1, 1.35, 1.75, 2.2, 2.7 } -- by rarity
local MAIN, PER_LEVEL = 2, 0.15 -- the main stat in units, and what each level adds to it as a share
local WORTH = { 8, 16, 32, 70, 150 } -- Coins for salvaging a piece that was never raised, by rarity
local PAID_BACK = 0.75 -- of the Coins that went into its levels

local NAMES = {
	Blade = { "Driftwood Blade", "Shell Blade", "Tidal Blade", "Starlit Blade", "Blade of the First Tide" },
	Crown = { "Rope Crown", "Shell Crown", "Coral Crown", "Starlit Crown", "Crown of the Sunken King" },
	Cloak = { "Sailcloth Cloak", "Fog Cloak", "Tidewoven Cloak", "Starlit Cloak", "Cloak of the Long Night" },
	Charm = { "Pebble Charm", "Shell Charm", "Sea Glass Charm", "Starlit Charm", "Charm of the Last Lighthouse" },
}

function Gear.name(piece)
	local item = Items[piece.From]
	return item and item.name or NAMES[piece.Slot][piece.Rarity]
end

-- The painted picture of a piece, or its white sign as long as there is none.
function Gear.image(piece)
	local painted = Images.things[piece.From] or Images.goods[piece.Slot .. (piece.Rarity > 3 and 4 or 3)]
	if painted and painted ~= "" then return painted end
	local item = Items[piece.From]
	return Images[item and item.image or Gear.slots[piece.Slot].icon]
end

function Gear.maxLevel(piece) return piece.Rarity * 4 end

-- Its main stat first and then the random ones: { { stat, amount }, … }. level: as if it had another one.
function Gear.amounts(piece, level)
	local strength = STRENGTH[piece.Rarity]
	local function amount(stat, units)
		local info = Gear.stats[stat]
		local value = info.unit * strength * units
		return { stat, info.share and math.round(value * 1000) / 1000 or math.max(1, math.round(value)) }
	end
	local list = { amount(piece.Main, MAIN * (1 + PER_LEVEL * (level or piece.Level))) }
	for _, extra in piece.Extra do table.insert(list, amount(extra[1], extra[2])) end
	return list
end

-- An amount the way players read it: "12" or "4.5%".
function Gear.text(stat, amount)
	if not Gear.stats[stat].share then return tostring(math.round(amount)) end
	return (string.gsub(string.format("%.1f", amount * 100), "%.0$", "")) .. "%"
end

-- Coins that bring a piece from one level to another.
function Gear.cost(piece, from, to)
	local coins = 0
	for level = from, to - 1 do coins += 5 * math.round((10 + 5 * level) * (0.6 + 0.4 * piece.Rarity) / 5) end
	return coins
end

-- Coins for salvaging it.
function Gear.worth(piece)
	return WORTH[piece.Rarity] + math.floor(Gear.cost(piece, 0, piece.Level) * PAID_BACK)
end

-- How good a piece is right now. One unit is worth about the same for every stat.
function Gear.rating(piece)
	local units = MAIN * (1 + PER_LEVEL * piece.Level)
	for _, extra in piece.Extra do units += extra[2] end
	return units * STRENGTH[piece.Rarity]
end

-- The id of the best piece for a hero's place that nobody else wears, or nil if they wear that one already.
function Gear.best(data, hero, slot)
	local worn = data.Worn[hero] and data.Worn[hero][slot]
	local best, rating = nil, worn and Gear.rating(data.Gear[worn]) or 0
	for id, piece in data.Gear do
		if piece.Slot == slot and Gear.rating(piece) > rating + 1e-6 and not Gear.wearer(data.Worn, id) then
			best, rating = id, Gear.rating(piece)
		end
	end
	return best
end

-- Who wears a piece, or nil. worn: Worn in a player's data.
function Gear.wearer(worn, pieceId)
	for hero, pieces in worn do
		for _, id in pieces do
			if id == pieceId then return hero end
		end
	end
	return nil
end

return Gear
