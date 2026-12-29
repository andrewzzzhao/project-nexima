-- This player's saved data, as the server last sent it. Read only: ask the server to change anything.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local event = Instance.new("BindableEvent")

local PlayerState = {
	data = nil, -- nil until the save has loaded
	trouble = nil, -- why progress isn't safe right now, see SaveNotice
	changed = event.Event,
}

function PlayerState.start()
	remotes:WaitForChild("UpdateClientUI").OnClientEvent:Connect(function(data, trouble)
		PlayerState.data, PlayerState.trouble = data, trouble
		event:Fire()
	end)
end

function PlayerState.ask(action, value, target)
	remotes.PerformAction:FireServer(action, value, target)
end

-- Asks the server to buy something and waits for its answer: { ok = true, ... } or { ok = false, message }.
function PlayerState.buy(itemType, itemId)
	local ok, result = pcall(remotes.BuyUpgrade.InvokeServer, remotes.BuyUpgrade, itemType, itemId)
	return ok and result or { ok = false, message = "The server didn't answer. Try again." }
end

return PlayerState
