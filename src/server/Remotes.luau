--[[
Creates the remotes and passes what players ask for to whichever system handles it.

  PerformAction (client -> server)   (action, value, targetId)   battle moves, team and settings
  BuyUpgrade    (client -> server)   (itemType, itemId) -> result
  UpdateClientUI (server -> client)  the player's saved data, and why it isn't safe if something is wrong
  BattleUpdate  (server -> client)   what happened in a battle
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

local folder = Instance.new("Folder")
folder.Name = "Remotes"

local function create(class, name)
	local remote = Instance.new(class)
	remote.Name = name
	remote.Parent = folder
	Remotes[name] = remote
	return remote
end
create("RemoteEvent", "PerformAction")
create("RemoteEvent", "BattleUpdate")
create("RemoteEvent", "UpdateClientUI")
create("RemoteFunction", "BuyUpgrade")
folder.Parent = ReplicatedStorage

local actions, purchases = {}, {}

-- handler(player, value, targetId). Everything in value comes from the client, so check it.
function Remotes.onAction(name, handler)
	actions[name] = handler
end

-- handler(player, itemId) returns a table with ok = true or false.
function Remotes.onPurchase(itemType, handler)
	purchases[itemType] = handler
end

Remotes.PerformAction.OnServerEvent:Connect(function(player, action, value, targetId)
	local handler = type(action) == "string" and actions[action]
	if handler then
		handler(player, value, type(targetId) == "string" and targetId or nil)
	end
end)

Remotes.BuyUpgrade.OnServerInvoke = function(player, itemType, itemId)
	local handler = type(itemType) == "string" and purchases[itemType]
	if not handler or type(itemId) ~= "string" then
		return { ok = false, message = "Unknown item" }
	end
	return handler(player, itemId)
end

return Remotes
