-- What happens when somebody takes an offer of Data/Shop. Only changes the player's data, so it can be tested on its own.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Gear = require(Data.Gear)
local Shop = require(Data.Shop)
local GearRules = require(script.Parent.GearRules)
local Rewards = require(script.Parent.Rewards)

local ShopRules = {}

local function refuse(message) return { ok = false, message = message } end

local function add(data, kind, amount)
	if kind == "Coins" or kind == "Gems" then
		data[kind] += amount
	else
		data.Inventory[kind] = (data.Inventory[kind] or 0) + amount
		if data.Inventory[kind] == 0 then data.Inventory[kind] = nil end
	end
end

-- id: of an offer. Returns what the player got: { ok = true, kind, amount } or { ok = true, piece }.
function ShopRules.buy(data, id, random)
	local offer = Shop.offers[id]
	if not offer then return refuse("Unknown offer") end
	local kind, price = offer.cost[1], offer.cost[2]
	if Shop.has(data, kind) < price then return refuse(kind == "Gems" and "Not enough Gems" or "Not enough materials") end
	local gives = offer.gives
	if not gives.slot then
		add(data, kind, -price)
		add(data, gives[1], gives[2])
		return { ok = true, kind = gives[1], amount = gives[2] }
	end
	local count = 0
	for _ in data.Gear do count += 1 end
	if count >= Gear.most then return refuse("Your bag is full. Salvage something first") end
	add(data, kind, -price)
	local piece = GearRules.make(gives.slot, gives.rarity, "Shop", random)
	Rewards.keep(data, piece)
	return { ok = true, piece = piece }
end

-- The gift of today. number: which one the player saw, so that asking twice doesn't give the next one as well.
function ShopRules.gift(data, number)
	local gift, next, there = Shop.gift(data)
	if not there or number ~= next then return refuse("The next gift comes tomorrow") end
	data.Gift.Day = Shop.today()
	data.Gift.Count += 1
	add(data, gift[1], gift[2])
	return { ok = true, kind = gift[1], amount = gift[2] }
end

return ShopRules
