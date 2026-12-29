-- Shows the player's level, and what a rebirth has brought them, on Roblox's own leaderboard.
local Leaderstats = {}

local VALUES = { { "Level", "IntValue" }, { "Multiplier", "NumberValue" } }

function Leaderstats.show(player, data)
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		stats = Instance.new("Folder")
		stats.Name = "leaderstats" -- the name Roblox looks for
		for _, info in VALUES do
			local value = Instance.new(info[2])
			value.Name = info[1]
			value.Parent = stats
		end
		stats.Parent = player
	end
	for _, info in VALUES do stats[info[1]].Value = data[info[1]] end
end

return Leaderstats
