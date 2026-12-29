-- Shows the player's level on Roblox's own leaderboard.
local Leaderstats = {}

function Leaderstats.show(player, level)
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		stats = Instance.new("Folder")
		stats.Name = "leaderstats" -- the name Roblox looks for
		local value = Instance.new("IntValue")
		value.Name = "Level"
		value.Parent = stats
		stats.Parent = player
	end
	stats.Level.Value = level
end

return Leaderstats
