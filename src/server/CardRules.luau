-- Which team cards are found, and where they lie. No Instances or saving here, so the odds can be tested on their own.
-- random: () -> number in [0, 1)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cards = require(ReplicatedStorage.Shared.Data.Cards)
local GearRules = require(script.Parent.GearRules)

local CardRules = {}

-- One card, by how likely each star rating is. Those with the highest rank aren't found again, so once there are no others
-- of a rating it is one of another rating. Returns nil if there is nothing left to find.
function CardRules.pick(data, rarities, random)
	for _, rarity in { GearRules.stars(rarities, random), 5, 4, 3 } do
		local pool = {}
		for id, card in Cards.list do
			if card.rarity == rarity and (data.Cards[id] or 0) < Cards.maxRank then table.insert(pool, id) end
		end
		table.sort(pool)
		if #pool > 0 then return GearRules.pick(pool, random) end
	end
	return nil
end

-- Raises a card by one rank. A new one goes into a free place by itself. Returns its rank.
function CardRules.give(data, id)
	local rank = (data.Cards[id] or 0) + 1
	data.Cards[id] = rank
	for place = 1, rank == 1 and Cards.most or 0 do
		if data.Deck[tostring(place)] then continue end
		data.Deck[tostring(place)] = id
		break
	end
	return rank
end

-- What a guardian leaves behind: a card for sure after the first win, and later by chance. depth: an entry of a stage's
-- depths. Returns what the result screen shows, or nil.
function CardRules.drop(data, depth, first, random)
	if not depth.card or not first and random() >= depth.card.chance then return nil end
	local id = CardRules.pick(data, depth.card.rarities, random)
	if not id then return nil end
	local rank, card = CardRules.give(data, id), Cards.list[id]
	return { kind = "Card", id = id, rank = rank, rarity = card.rarity, name = card.name, symbol = card.symbol, note = rank == 1 and "New team card" or `Rank {rank} of {Cards.maxRank}` }
end

-- Puts a card into one of the places, or takes away what is there if id is nil. The one that was there goes where the new
-- one came from.
function CardRules.put(data, place, id)
	for other, held in data.Deck do
		if held == id then data.Deck[other] = data.Deck[place] end
	end
	data.Deck[place] = id
end

return CardRules
