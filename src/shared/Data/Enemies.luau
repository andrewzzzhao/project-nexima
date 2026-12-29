-- Enemies use "basic" normally and "skill" on every third turn. seconds: how long the move takes, if not as long as those of heroes.
local Enemies = {
	DriftShade = {
		name = "Drift Shade",
		element = "Void",
		weaknesses = { "Fire", "Light" },
		stats = { hp = 700, attack = 110, defense = 20, speed = 100 },
		abilities = {
			basic = { name = "Claw", target = "enemy", seconds = 2.0, effects = { { kind = "damage", mult = 1 } } },
			skill = { name = "Hollow Rend", target = "enemy", seconds = 2.8, effects = {
				{ kind = "damage", mult = 1.6 },
				{ kind = "status", id = "hollow", name = "Hollowed", turns = 2, stats = { defense = -0.25 } },
			} },
		},
	},
	ShardGolem = {
		name = "Shard Golem",
		element = "Ice",
		weaknesses = { "Fire", "Lightning" },
		stats = { hp = 1300, attack = 140, defense = 60, speed = 82 },
		abilities = {
			basic = { name = "Crush", target = "enemy", seconds = 2.0, effects = { { kind = "damage", mult = 1.1 } } },
			skill = { name = "Shatterquake", target = "allEnemies", seconds = 2.7, effects = {
				{ kind = "damage", mult = 0.85 },
				{ kind = "status", id = "shaken", name = "Shaken", turns = 2, stats = { speed = -0.15 } },
			} },
		},
	},
}

for id, enemy in Enemies do enemy.id = id end
return Enemies
