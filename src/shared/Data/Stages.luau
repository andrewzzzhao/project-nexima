--[[
Each stage has depths. A win opens the next one, where the enemies are of a higher level and leave more behind.
  level     of the enemies, which is also about the level that a team needs
  enemies   from left to right, if they are others than those of the stage. At the end of each half a guardian waits
  xp        for the player
  rewards   Coins and Gems
  first     Gems on top for the first win. The first four depths bring just enough for ten wishes: a third hero is needed soon
  drops     how many pieces of equipment are found: at least this many, and at most
  rarities  how likely each star rating is for a piece, from 1 to 5
  card      a guardian leaves a team card behind: always after the first win, later with this chance, and how likely each
            star rating is for it
]]
local GOLEMS = { "ShardGolem", "DriftShade", "ShardGolem" }

return {
	BrokenShore = {
		name = "Broken Shore",
		enemies = { "DriftShade", "ShardGolem", "DriftShade" },
		depths = {
			{ level = 1, xp = 60, rewards = { Coins = 50, Gems = 20 }, first = 200, drops = { 1, 1 }, rarities = { 0.7, 0.27, 0.03, 0, 0 } },
			{ level = 3, xp = 75, rewards = { Coins = 80, Gems = 20 }, first = 200, drops = { 1, 1 }, rarities = { 0.52, 0.38, 0.1, 0, 0 } },
			{ level = 5, enemies = GOLEMS, xp = 90, rewards = { Coins = 120, Gems = 20 }, first = 200, drops = { 1, 2 }, rarities = { 0.36, 0.44, 0.18, 0.02, 0 } },
			{ level = 9, xp = 105, rewards = { Coins = 165, Gems = 20 }, first = 200, drops = { 1, 2 }, rarities = { 0.22, 0.45, 0.28, 0.05, 0 } },
			{ level = 12, enemies = { "DriftShade", "ShoreWarden", "DriftShade" }, xp = 120, rewards = { Coins = 215, Gems = 20 }, first = 200, drops = { 1, 2 }, rarities = { 0.12, 0.42, 0.36, 0.09, 0.01 }, card = { chance = 0.3, rarities = { 0, 0, 0.7, 0.26, 0.04 } } },
			{ level = 17, xp = 135, rewards = { Coins = 270, Gems = 20 }, first = 100, drops = { 1, 3 }, rarities = { 0.05, 0.35, 0.44, 0.14, 0.02 } },
			{ level = 19, enemies = GOLEMS, xp = 150, rewards = { Coins = 330, Gems = 20 }, first = 100, drops = { 1, 3 }, rarities = { 0, 0.28, 0.48, 0.2, 0.04 } },
			{ level = 25, xp = 165, rewards = { Coins = 395, Gems = 20 }, first = 100, drops = { 2, 3 }, rarities = { 0, 0.18, 0.49, 0.27, 0.06 } },
			{ level = 27, enemies = GOLEMS, xp = 180, rewards = { Coins = 465, Gems = 20 }, first = 100, drops = { 2, 3 }, rarities = { 0, 0.1, 0.47, 0.34, 0.09 } },
			{ level = 32, enemies = { "DriftShade", "StarlessRegent", "DriftShade" }, xp = 200, rewards = { Coins = 540, Gems = 20 }, first = 300, drops = { 2, 3 }, rarities = { 0, 0, 0.42, 0.43, 0.15 }, card = { chance = 0.45, rarities = { 0, 0, 0.5, 0.36, 0.14 } } },
		},
	},
}
