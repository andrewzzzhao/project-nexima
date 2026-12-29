--[[
Enemies use "basic" normally and "skill" on every third turn. seconds: how long the move takes, if not as long as those of heroes.

Guardians (boss) wait at the end of an area. More about them:
  body   the enemy whose model, movements and sounds they have
  look   how they differ from that: scale of the body, color over its surface, glow of its lights
  phase  what begins once they are down to a share (at) of their life: stats and abilities change, they get a shield (a share
         of their life), and "skill" comes on every skillEvery-th turn
]]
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

	ShoreWarden = {
		name = "Shore Warden",
		boss = true,
		body = "ShardGolem",
		look = { scale = 1.45, color = Color3.fromRGB(255, 214, 166), glow = Color3.fromRGB(255, 176, 84) },
		element = "Ice",
		weaknesses = { "Fire", "Lightning" },
		stats = { hp = 2300, attack = 135, defense = 60, speed = 90 },
		abilities = {
			basic = { name = "Harbor Fist", target = "blast", effects = { { kind = "damage", mult = 1.1, splash = 0.5 } } },
			skill = { name = "Breakwater", target = "allEnemies", effects = {
				{ kind = "damage", mult = 0.8 },
				{ kind = "status", id = "shaken", name = "Shaken", turns = 2, stats = { speed = -0.15 } },
			} },
		},
		phase = {
			at = 0.5, name = "Storm Tide", shield = 0.1, skillEvery = 2, stats = { attack = 0.15, speed = 0.1 },
			abilities = {
				skill = { name = "Drowning Wave", target = "allEnemies", effects = {
					{ kind = "damage", mult = 0.95 },
					{ kind = "status", id = "shaken", name = "Shaken", turns = 2, stats = { speed = -0.15 } },
				} },
			},
		},
	},
	StarlessRegent = {
		name = "Starless Regent",
		boss = true,
		body = "DriftShade",
		look = { scale = 1.6, color = Color3.fromRGB(255, 132, 150), glow = Color3.fromRGB(255, 72, 112) },
		element = "Void",
		weaknesses = { "Fire", "Light" },
		stats = { hp = 2500, attack = 120, defense = 45, speed = 104 },
		abilities = {
			basic = { name = "Night Talon", target = "blast", effects = { { kind = "damage", mult = 1.05, splash = 0.5 } } },
			skill = { name = "Put Out the Stars", target = "blast", effects = {
				{ kind = "damage", mult = 1.6, splash = 0.7 },
				{ kind = "status", id = "hollow", name = "Hollowed", turns = 2, stats = { defense = -0.25 } },
			} },
		},
		phase = {
			at = 0.5, name = "Last Eclipse", shield = 0.12, skillEvery = 2, stats = { attack = 0.15, speed = 0.1 },
			abilities = {
				skill = { name = "Devour the Light", target = "blast", effects = {
					{ kind = "damage", mult = 1.7, splash = 0.8 },
					{ kind = "status", id = "hollow", name = "Hollowed", turns = 2, stats = { defense = -0.25 } },
				} },
			},
		},
	},
}

for id, enemy in Enemies do
	enemy.id = id
	-- They move like the one they have the body of, but they are heavier and take longer
	for _, abilities in enemy.body and { enemy.abilities, enemy.phase.abilities } or {} do
		for slot, ability in abilities do ability.seconds = Enemies[enemy.body].abilities[slot].seconds * 1.3 end
	end
end
return Enemies
