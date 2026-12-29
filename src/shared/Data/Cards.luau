--[[
Team cards. Guardians leave them behind, and up to four of them help the whole team in every battle.

  rarity   3 to 5 stars: how seldom it is found (Data.Stages says where)
  symbol   its picture, from Data.Images
  text     what it does. %s stands for the amount
  amounts  for every rank. Finding the same card again raises it by one
  bonus    the amount is a share that is added to this stat of all heroes, or only of those with one of the elements in "only"
  start    what every battle begins with: energy, points (skill points), or a shield, as a share of everybody's HP
  rescue   once in a battle, the first hero who falls gets up again with this share of their HP
  win      more "Coins" or "Xp" from every win, as a share
]]
local Cards = {
	most = 4, -- how many can help at the same time
	maxRank = 5,
	list = {
		RisingTide = { name = "Rising Tide", rarity = 3, symbol = "Sword", bonus = "attack", text = "Attack of the whole team +%s", amounts = { 0.06, 0.08, 0.1, 0.12, 0.14 } },
		HarborWall = { name = "Harbor Wall", rarity = 3, symbol = "Shield", bonus = "defense", text = "Defense of the whole team +%s", amounts = { 0.1, 0.13, 0.16, 0.19, 0.22 } },
		FullSails = { name = "Full Sails", rarity = 3, symbol = "Cloak", bonus = "hp", text = "HP of the whole team +%s", amounts = { 0.08, 0.1, 0.12, 0.14, 0.16 } },
		StarChart = { name = "Old Star Chart", rarity = 3, symbol = "star", win = "Xp", text = "XP from every win +%s", amounts = { 0.1, 0.15, 0.2, 0.25, 0.3 } },
		GoldenNet = { name = "Golden Net", rarity = 3, symbol = "Coins", win = "Coins", text = "Coins from every win +%s", amounts = { 0.1, 0.15, 0.2, 0.25, 0.3 } },

		FairWind = { name = "Fair Wind", rarity = 4, symbol = "speed", bonus = "speed", text = "Speed of the whole team +%s", amounts = { 0.03, 0.04, 0.05, 0.06, 0.07 } },
		KeenStars = { name = "Keen Stars", rarity = 4, symbol = "Charm", bonus = "crit", text = "Crit chance of the whole team +%s", amounts = { 0.04, 0.055, 0.07, 0.085, 0.1 } },
		MorningWatch = { name = "Morning Watch", rarity = 4, symbol = "Orb", start = "shield", text = "Every battle begins with a shield of %s of everybody's HP", amounts = { 0.1, 0.13, 0.16, 0.19, 0.22 } },
		KindledStars = { name = "Kindled Stars", rarity = 4, symbol = "power", start = "energy", text = "Everybody begins a battle with %s more energy", amounts = { 15, 20, 25, 30, 35 } },
		EmberDawn = { name = "Ember and Dawn", rarity = 4, symbol = "Fire", bonus = "damage", only = { "Fire", "Light" }, text = "Heroes of Fire and Light deal %s more damage", amounts = { 0.12, 0.15, 0.18, 0.21, 0.24 } },
		ColdThunder = { name = "Cold Thunder", rarity = 4, symbol = "Lightning", bonus = "damage", only = { "Ice", "Lightning" }, text = "Heroes of Ice and Lightning deal %s more damage", amounts = { 0.12, 0.15, 0.18, 0.21, 0.24 } },
		MoonlessNight = { name = "Moonless Night", rarity = 4, symbol = "Void", bonus = "damage", only = { "Void" }, text = "Heroes of the Void deal %s more damage", amounts = { 0.15, 0.19, 0.23, 0.27, 0.31 } },

		FallingComet = { name = "Falling Comet", rarity = 5, symbol = "Crystal", bonus = "damage", text = "The whole team deals %s more damage", amounts = { 0.12, 0.15, 0.18, 0.21, 0.24 } },
		SixthStar = { name = "The Sixth Star", rarity = 5, symbol = "wish", start = "points", text = "Every battle begins with %s", amounts = { 1, 1, 2, 2, 2 } },
		LastLighthouse = { name = "The Last Lighthouse", rarity = 5, symbol = "Ember", rescue = true, text = "Once in a battle, the first hero who falls gets up again with %s of their HP", amounts = { 0.3, 0.4, 0.5, 0.6, 0.7 } },
	},
}
for id, card in Cards.list do card.id = id end

-- What a card does at a rank, in words.
function Cards.text(id, rank)
	local card = Cards.list[id]
	local amount = card.amounts[rank]
	if card.start == "points" then
		amount = `{amount} more skill {amount == 1 and "point" or "points"}`
	elseif card.start ~= "energy" then
		amount = string.gsub(string.format("%.1f", amount * 100), "%.0$", "") .. "%"
	end
	return string.format(card.text, amount)
end

-- The cards that help a player's team: { { id, rank }, … }
function Cards.deck(data)
	local deck = {}
	for place = 1, Cards.most do
		local id = data.Deck[tostring(place)]
		if id then table.insert(deck, { id = id, rank = data.Cards[id] }) end
	end
	return deck
end

-- Adds to a hero from Growth.build what the cards do for them.
function Cards.strengthen(def, deck)
	for _, held in deck do
		local card = Cards.list[held.id]
		if card.bonus and (not card.only or table.find(card.only, def.element)) then
			def.bonus[card.bonus] = (def.bonus[card.bonus] or 0) + card.amounts[held.rank]
		end
	end
end

-- What all cards of a deck give together of one kind, like "win" and "Coins".
function Cards.total(deck, kind, what)
	local total = 0
	for _, held in deck do
		local card = Cards.list[held.id]
		if card[kind] == what then total += card.amounts[held.rank] end
	end
	return total
end

-- What a battle begins with, for BattleEngine.
function Cards.start(deck)
	local start = { rescue = Cards.total(deck, "rescue", true) }
	for _, what in { "energy", "points", "shield" } do start[what] = Cards.total(deck, "start", what) end
	return start
end

return Cards
