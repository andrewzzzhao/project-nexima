-- Players look at one another: which heroes somebody shows, how strong those are, and which cards help them. Coins, Gems, what is
-- in their bag and their settings stay their own.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Cards = require(Data.Cards)
local Characters = require(Data.Characters)
local Growth = require(Data.Growth)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)

local ShowcaseService = {}

-- What everybody may see of a player. It is in the shape of a save, so that Growth.build can be used with it.
local function view(player, data)
	local shown = { Characters = {}, Levels = {}, Gear = {}, Worn = {} }
	local heroes = Growth.showcase(data)
	for _, id in heroes do
		shown.Characters[id], shown.Levels[id], shown.Worn[id] = data.Characters[id], data.Levels[id], data.Worn[id]
		for _, piece in data.Worn[id] or {} do shown.Gear[piece] = data.Gear[piece] end
	end
	return {
		ok = true, name = player.DisplayName, level = data.Level, multiplier = data.Multiplier, rebirths = data.Rebirths,
		heroes = heroes, data = shown, deck = Cards.deck(data),
	}
end

function ShowcaseService.init()
	-- "12345": the user id of whom they want to see. In Studio's tests it is below zero
	Remotes.onPurchase("Look", function(_, text)
		local id = #text < 16 and string.match(text, "^%-?%d+$")
		local other = id and Players:GetPlayerByUserId(tonumber(id))
		local data = other and PlayerData.get(other)
		return data and view(other, data) or { ok = false, message = "They have just left" }
	end)

	-- The heroes that others see from now on, in their order. None: the team
	Remotes.onAction("showcase", function(player, value)
		local data = PlayerData.get(player)
		if not data or type(value) ~= "table" then return end
		local chosen = {}
		for place = 1, Growth.mostShown do
			local id = value[place]
			if id == nil then break end
			if type(id) ~= "string" or not Characters[id] or not data.Characters[id] or chosen[id] then return end
			chosen[id] = place
		end
		data.Showcase = chosen
		PlayerData.changed(player)
	end)
end

return ShowcaseService
