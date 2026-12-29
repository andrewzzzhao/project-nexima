-- Sells wishes: takes the Gems, rolls, hands over the results and saves.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Characters = require(Data.Characters)
local Items = require(Data.Items)
local Wishes = require(Data.Wishes)
local BattleService = require(script.Parent.BattleService)
local GearRules = require(script.Parent.GearRules)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)
local Rewards = require(script.Parent.Rewards)
local WishRules = require(script.Parent.WishRules)

local WishService = {}

local generator = Random.new()
local function random() return generator:NextNumber() end

-- Adds one result to the player's data and describes it for the reveal.
local function grant(data, rarity, id)
	if not Characters[id] then
		if Items[id].slot then
			Rewards.keep(data, GearRules.fromItem(id, random))
		else
			data.Inventory[id] = (data.Inventory[id] or 0) + 1
		end
		return { id = id, rarity = rarity, kind = "Item" }
	end
	local owned = data.Characters[id] or 0
	if owned >= Wishes.maxCopies then
		local gems = Wishes.gemsForExtraCopy[rarity]
		data.Gems += gems
		return { id = id, rarity = rarity, kind = "Character", copies = owned, gems = gems }
	end
	data.Characters[id] = owned + 1
	return { id = id, rarity = rarity, kind = "Character", copies = owned + 1 }
end

local function findBanner(id)
	for _, banner in Wishes.banners do
		if banner.id == id then return banner end
	end
	return nil
end

-- itemId names the banner and how many wishes, like "Standard/Ten".
local function buy(player, itemId)
	local bannerId, optionId = string.match(itemId, "^(%a+)/(%a+)$")
	local banner, option = findBanner(bannerId), Wishes.options[optionId or ""]
	if not banner or not option then return { ok = false, message = "Unknown wish" } end
	local data = PlayerData.get(player)
	if not data then return { ok = false, message = "Your save is still loading" } end
	if BattleService.isBusy(player) then return { ok = false, message = "Finish the battle first" } end
	if data.Gems < option.cost then return { ok = false, message = "Not enough Gems" } end

	data.Gems -= option.cost -- paid before anything is rolled
	local results = {}
	for _ = 1, option.count do
		local rarity, id = WishRules.roll(banner, data[banner.counts], random)
		table.insert(results, grant(data, rarity, id))
	end
	PlayerData.changed(player)
	return { ok = true, results = results }
end

function WishService.init()
	Remotes.onPurchase("Wish", buy)
end

return WishService
