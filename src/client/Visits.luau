-- The action button beside other players on the island: it opens what they show of themselves.
local Players = game:GetService("Players")

local Audio = require(script.Parent.Audio)
local PlayerState = require(script.Parent.PlayerState)
local UIKit = require(script.Parent.UIKit)

local Visits = {}

local REACH = 9 -- studs

-- onLook(view) runs when somebody wants to see another player, with what the server tells about them.
function Visits.start(onLook)
	local asking = false
	local function look(player)
		if asking then return end
		asking = true
		local view = PlayerState.buy("Look", tostring(player.UserId))
		asking = false
		if view.ok then onLook(view) else Audio.play("ui.deny") end
	end
	local function meet(player, character)
		local prompt = UIKit.new("ProximityPrompt", {
			Name = "Look", ActionText = `Look at {player.DisplayName}`, Style = Enum.ProximityPromptStyle.Custom,
			MaxActivationDistance = REACH, RequiresLineOfSight = false, KeyboardKeyCode = Enum.KeyCode.F, GamepadKeyCode = Enum.KeyCode.ButtonX,
		}, character:WaitForChild("HumanoidRootPart"))
		prompt:SetAttribute("Icon", "team")
		prompt.Triggered:Connect(function() look(player) end)
	end
	local function onPlayer(player)
		if player == Players.LocalPlayer then return end
		player.CharacterAdded:Connect(function(character) meet(player, character) end)
		if player.Character then meet(player, player.Character) end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do task.spawn(onPlayer, player) end
end

return Visits
