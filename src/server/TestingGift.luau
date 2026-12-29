-- Gives the gift of Data/Testing to everyone who joins, once per player.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local gift = require(ReplicatedStorage.Shared.Data.Testing).gift
local PlayerData = require(script.Parent.PlayerData)

local TestingGift = {}

local function give(player)
	-- Never into temporary data, which is thrown away. Whoever's save can't be reached gets it when their save is back.
	if not gift or not PlayerData.isSafe(player) then return end
	local data = PlayerData.get(player)
	if data.Given[gift.name] then return end
	data.Given[gift.name] = 1
	data.Gems += gift.gems
	player:SetAttribute("TestingGift", gift.gems) -- their screen tells them about it
	PlayerData.changed(player)
end

-- Call this before players' data starts loading.
function TestingGift.init()
	PlayerData.loaded:Connect(give)
	PlayerData.recovered:Connect(give)
end

return TestingGift
