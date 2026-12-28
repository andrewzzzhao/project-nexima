--[[
Playable characters. To add one, add an entry here, their six buffs in Data.Awakenings and a model with the same
name in Shared.Models.Heroes: the battle, team screen and fountain read everything from this table.

Ability target: "enemy", "blast" (target + neighbours), "allEnemies", "self", "ally", "allAllies"
Effect kinds:
  damage { mult, splash? }          multiplier of ATK; splash is for everyone but the main target
      againstDebuff                 more mult if the target has a debuff
      grief                         Grief for the attacker from every target; with againstDebuff only from weakened ones
      perGrief, perAbsorbed, maxAbsorbed, salvation   spends all Grief: see "grief" below
  heal { atk, flat }                multiplier of ATK plus a flat amount
  healPercent { percent }           share of the target's max HP
  healFromDamage { percent }        share of all damage this move has dealt
  shield { atk, flat }
  energy { amount }                 fills the ultimate
  cleanse {}                        takes away one debuff
  advance { percent }               the target's next turn comes sooner; with 1 at once
  status { id, name, turns, stats, redirect? }
      stats: added to "damage" (0.3 = +30%), "attack", "defense" or "speed". Below zero makes it a debuff
      redirect: this share of the damage hits the hero who cast it instead
  transform { form, turns, energy? }  become one of the hero's forms, with other moves
  reviveOrShield { percent, atk, flat }  revive one fallen ally, or shield the team if nobody has fallen
An effect can have its own target, when one move both hits enemies and helps allies.

fights: "melee" runs up to its target, "ranged" attacks from its place.
moves: which act in Data.Acts or clip in Data.Animations each move plays. turn: how they step up when it is their turn.
skillReady and specialReady: the pose they hold while the player looks at what a move would do. hurt, fall and victory can be
there too, for heroes who don't do what everyone else does.
icon: the picture in Data.Images for the basic attack.
seconds: how long the move's animation takes, if it isn't the usual time. film: Settings can shorten it, like ultimates.
colors: a hero's own colours for effects and cards, if they shouldn't be those of the element.
grief: the most Grief this hero can carry. They gain it whenever an ally is hit or weakened, and from some of their moves.
griefDamage: how much more damage they deal with each. passive explains it all to the player.
forms: what a hero can transform into. Everything a form doesn't mention stays as it is.
]]
local Characters = {
	Kai = {
		name = "Kai", title = "Island Scout", rarity = 4, element = "Fire", role = "Damage",
		about = "Grew up on Nexima's lowest docks and knows every ruin that drifts past them.",
		line = "One spark is all I need!",
		stats = { hp = 1000, attack = 120, defense = 40, speed = 106 },
		fights = "melee", icon = "Sword",
		moves = { idle = "ready", basic = "slash", skill = "spin", ultimate = "slam", special = "call" },
		abilities = {
			basic = {
				name = "Ember Slash", target = "enemy",
				description = "Deal Fire damage to one enemy.",
				effects = { { kind = "damage", mult = 1 } },
			},
			skill = {
				name = "Blazing Arc", target = "blast",
				description = "Heavy Fire damage to one enemy and some to its neighbours.",
				effects = { { kind = "damage", mult = 1.8, splash = 0.8 } },
			},
			ultimate = {
				name = "Comet Breaker", target = "allEnemies",
				description = "Massive Fire damage to every enemy.",
				effects = { { kind = "damage", mult = 2.4 } },
			},
			special = {
				name = "Last Ember", target = "self",
				description = "Recover 40% HP and deal 50% more damage for 2 turns.",
				effects = {
					{ kind = "healPercent", percent = 0.4 },
					{ kind = "status", id = "lastEmber", name = "Last Ember", turns = 2, stats = { damage = 0.5 } },
				},
			},
		},
	},
	Mira = {
		name = "Mira", title = "Keeper of the Fountain", rarity = 4, element = "Light", role = "Healer",
		about = "Tends the wishing fountain, and hears every wish that falls into it.",
		line = "Stars above, hear our wish.",
		stats = { hp = 1100, attack = 85, defense = 50, speed = 98 },
		fights = "ranged", icon = "Staff",
		moves = { idle = "staffStand", basic = "cast", skill = "call", ultimate = "pray", special = "pray" },
		abilities = {
			basic = {
				name = "Star Drop", target = "enemy",
				description = "Deal Light damage to one enemy.",
				effects = { { kind = "damage", mult = 1 } },
			},
			skill = {
				name = "Fountain's Grace", target = "ally",
				description = "Heal one ally.",
				effects = { { kind = "heal", atk = 2.5, flat = 150 } },
			},
			ultimate = {
				name = "Rain of Wishes", target = "allAllies",
				description = "Heal the whole team, remove a debuff from everyone and raise damage by 25% for 2 turns.",
				effects = {
					{ kind = "heal", atk = 2, flat = 120 },
					{ kind = "status", id = "wishes", name = "Rain of Wishes", turns = 2, stats = { damage = 0.25 } },
					{ kind = "cleanse" },
				},
			},
			special = {
				name = "Second Wish", target = "allAllies",
				description = "Revive a fallen ally at 50% HP. If nobody has fallen, shield the team.",
				effects = { { kind = "reviveOrShield", percent = 0.5, atk = 2, flat = 100 } },
			},
		},
	},
	Bram = {
		name = "Bram", title = "Frost Warden", rarity = 4, element = "Ice", role = "Shield",
		about = "Last guard of a kingdom that froze in a single night. He has not left his post since.",
		line = "The wall holds. Always.",
		stats = { hp = 1350, attack = 80, defense = 70, speed = 92 },
		fights = "melee", icon = "Shield",
		moves = { idle = "ready", basic = "slash", skill = "call", ultimate = "shieldSlam", special = "call" },
		abilities = {
			basic = {
				name = "Frost Bash", target = "enemy",
				description = "Deal Ice damage to one enemy.",
				effects = { { kind = "damage", mult = 1 } },
			},
			skill = {
				name = "Glacier Guard", target = "ally",
				description = "Give one ally a strong shield.",
				effects = { { kind = "shield", atk = 3, flat = 180 } },
			},
			ultimate = {
				name = "Winter Citadel", target = "allAllies",
				description = "Shield the whole team and raise defense by 40% for 2 turns.",
				effects = {
					{ kind = "shield", atk = 2.6, flat = 160 },
					{ kind = "status", id = "citadel", name = "Winter Citadel", turns = 2, stats = { defense = 0.4 } },
				},
			},
			special = {
				name = "Unbroken", target = "self",
				description = "Recover 30% HP, gain a heavy shield and take 30% of the team's damage for 2 turns.",
				effects = {
					{ kind = "healPercent", percent = 0.3 },
					{ kind = "shield", atk = 4, flat = 250 },
					{ kind = "status", target = "allAllies", id = "unbroken", name = "Unbroken", turns = 2, redirect = 0.3 },
				},
			},
		},
	},
	Juno = {
		name = "Juno", title = "Storm Courier", rarity = 4, element = "Lightning", role = "Support",
		about = "Delivers letters between islands faster than the storms that chase her.",
		line = "Special delivery, express speed!",
		stats = { hp = 950, attack = 95, defense = 38, speed = 115 },
		fights = "melee", icon = "Spear",
		moves = { idle = "ready", basic = "thrust", skill = "call", ultimate = "thrust", special = "call" },
		abilities = {
			basic = {
				name = "Spark Thrust", target = "enemy",
				description = "Deal Lightning damage to one enemy.",
				effects = { { kind = "damage", mult = 1 } },
			},
			skill = {
				name = "Tailwind", target = "allAllies",
				description = "The team is 20% faster and deals 10% more damage for 2 turns.",
				effects = { { kind = "status", id = "tailwind", name = "Tailwind", turns = 2, stats = { speed = 0.2, damage = 0.1 } } },
			},
			ultimate = {
				name = "Thunder Express", target = "allEnemies",
				description = "Lightning damage to every enemy. The team deals 20% more damage for 2 turns.",
				effects = {
					{ kind = "damage", mult = 1.8 },
					{ kind = "status", target = "allAllies", id = "express", name = "Express", turns = 2, stats = { damage = 0.2 } },
				},
			},
			special = {
				name = "Overclock", target = "allAllies",
				description = "Fill everyone's ultimate by 30.",
				effects = { { kind = "energy", amount = 30 } },
			},
		},
	},
	Sable = {
		name = "Sable", title = "Shadow Duelist", rarity = 4, element = "Void", role = "Damage",
		about = "Won every duel in a city that no longer exists. He is still looking for a worthy one.",
		line = "Blink, and it's already over.",
		stats = { hp = 920, attack = 130, defense = 36, speed = 110 },
		fights = "melee", icon = "Sword",
		moves = { idle = "ready", basic = "slash", skill = "spin", ultimate = "flurry", special = "call" },
		abilities = {
			basic = {
				name = "Shade Cut", target = "enemy",
				description = "Deal Void damage to one enemy.",
				effects = { { kind = "damage", mult = 1 } },
			},
			skill = {
				name = "Umbral Fang", target = "enemy",
				description = "Very heavy Void damage to one enemy.",
				effects = { { kind = "damage", mult = 2.3 } },
			},
			ultimate = {
				name = "Eclipse Waltz", target = "blast",
				description = "Enormous Void damage to one enemy, and heavy damage to its neighbours.",
				effects = { { kind = "damage", mult = 3.6, splash = 1.4 } },
			},
			special = {
				name = "Vanishing Step", target = "self",
				description = "Become 40% faster and deal 30% more damage for 2 turns.",
				effects = { { kind = "status", id = "vanish", name = "Vanishing Step", turns = 2, stats = { speed = 0.4, damage = 0.3 } } },
			},
		},
	},
	Tolly = {
		name = "Tolly", title = "Festival Drummer", rarity = 4, element = "Fire", role = "Support",
		about = "His world ended mid-festival. He carries the last song of it on his back.",
		line = "Louder! Let the sky hear us!",
		stats = { hp = 1080, attack = 90, defense = 46, speed = 101 },
		fights = "melee", icon = "Hammer",
		moves = { idle = "ready", basic = "slash", skill = "drum", ultimate = "drum", special = "victory" },
		abilities = {
			basic = {
				name = "Drum Strike", target = "enemy",
				description = "Deal Fire damage to one enemy.",
				effects = { { kind = "damage", mult = 1 } },
			},
			skill = {
				name = "Rally Beat", target = "allAllies",
				description = "Raise the team's attack by 25% for 2 turns.",
				effects = { { kind = "status", id = "rally", name = "Rally Beat", turns = 2, stats = { attack = 0.25 } } },
			},
			ultimate = {
				name = "Grand Finale", target = "allEnemies",
				description = "Fire damage to every enemy. The team deals 30% more damage for 2 turns.",
				effects = {
					{ kind = "damage", mult = 1.6 },
					{ kind = "status", target = "allAllies", id = "finale", name = "Grand Finale", turns = 2, stats = { damage = 0.3 } },
				},
			},
			special = {
				name = "Encore", target = "allAllies",
				description = "The whole team recovers 25% HP.",
				effects = { { kind = "healPercent", percent = 0.25 } },
			},
		},
	},
	Astra = {
		name = "Astra", title = "Star Commander", rarity = 5, element = "Light", role = "Damage",
		about = "Led the final fleet of a fallen star. When Nexima called, she answered before the wish was finished.",
		line = "By my command, let dawn break.",
		stats = { hp = 1150, attack = 150, defense = 48, speed = 108 },
		fights = "melee", icon = "Sword",
		moves = { idle = "stand", basic = "slash", skill = "spin", ultimate = "command", special = "victory" },
		abilities = {
			basic = {
				name = "Starlit Edge", target = "enemy",
				description = "Deal Light damage to one enemy.",
				effects = { { kind = "damage", mult = 1.1 } },
			},
			skill = {
				name = "Meridian Cross", target = "blast",
				description = "Heavy Light damage to one enemy and its neighbours.",
				effects = { { kind = "damage", mult = 2.2, splash = 1.1 } },
			},
			ultimate = {
				name = "Heaven's Dawn", target = "allEnemies",
				description = "Devastating Light damage to every enemy.",
				effects = { { kind = "damage", mult = 3.2 } },
			},
			special = {
				name = "Commander's Oath", target = "allAllies",
				description = "The team deals 30% more damage for 2 turns.",
				effects = { { kind = "status", id = "oath", name = "Commander's Oath", turns = 2, stats = { damage = 0.3 } } },
			},
		},
	},
	Orion = {
		name = "Orion", title = "King of Constellations", rarity = 5, element = "Void", role = "Shield",
		about = "Ruled a night sky with no planets left beneath it. He is learning to look down.",
		line = "Kneel before the night sky.",
		stats = { hp = 1500, attack = 105, defense = 75, speed = 97 },
		fights = "ranged", icon = "Orb",
		moves = { idle = "stand", basic = "cast", skill = "call", ultimate = "king", special = "cast" },
		abilities = {
			basic = {
				name = "Falling Star", target = "enemy",
				description = "Deal Void damage to one enemy.",
				effects = { { kind = "damage", mult = 1 } },
			},
			skill = {
				name = "Constellation Ward", target = "allAllies",
				description = "Shield the whole team.",
				effects = { { kind = "shield", atk = 1.8, flat = 150 } },
			},
			ultimate = {
				name = "Night of Kings", target = "allEnemies",
				description = "Void damage to every enemy, and a strong shield for the whole team.",
				effects = {
					{ kind = "damage", mult = 2.2 },
					{ kind = "shield", target = "allAllies", atk = 2.4, flat = 200 },
				},
			},
			special = {
				name = "Event Horizon", target = "allEnemies",
				description = "Every enemy is 30% slower for 2 turns.",
				effects = { { kind = "status", id = "horizon", name = "Slowed", turns = 2, stats = { speed = -0.3 } } },
			},
		},
	},
	Celeste = {
		name = "Celeste", title = "Archer of the Dead Moon", rarity = 5, element = "Light", role = "Damage",
		about = "She kept the lamps of a small moon until it went dark. The last light of its great glass window came with her.",
		line = "Even a dead moon can shine once more.",
		colors = { color = Color3.fromRGB(255, 150, 200), deep = Color3.fromRGB(222, 72, 146) },
		stats = { hp = 1040, attack = 152, defense = 42, speed = 107 },
		fights = "ranged", icon = "Bow",
		moves = {
			idle = "archerReady", turn = "skip", basic = "shot", skill = "leap", ultimate = "vow", special = "vow", hurt = "flinch", fall = "kneel", victory = "triumph",
			skillReady = "crouch", specialReady = "hush",
		},
		grief = 10, griefDamage = 0.03,
		passive = {
			name = "Weight of Grief",
			description = "She gains Grief when an ally is hit or weakened, and from her own attacks. Each adds 3% damage. At 10, Nocturne enters the Salvation State: her ultimate hits even harder.",
		},
		abilities = {
			basic = {
				name = "Starlight Arrow", target = "enemy", seconds = 1.45,
				description = "Deal Light damage to one enemy and gain 1 Grief.",
				effects = { { kind = "damage", mult = 1.1, grief = 1 } },
			},
			skill = {
				name = "Arrow Rain", target = "allEnemies", seconds = 2.8,
				description = "Arrows rain from the sky on every enemy, most of them on the one she aims at. She gains 1 Grief for each one hit.",
				effects = { { kind = "damage", mult = 1.9, splash = 0.95, grief = 1 } },
			},
			ultimate = {
				name = "Starfall Requiem", target = "allEnemies", seconds = 8.8,
				description = "She breaks a dead moon, and its light rains down as arrows. Huge Light damage to every enemy.",
				effects = { { kind = "damage", mult = 3.3 } },
			},
			special = {
				name = "Nightfall", target = "self", seconds = 6, film = true,
				description = "Become Nocturne, a giant shadow with a halo of glass, for 5 turns: new moves, 30 energy, and her next turn at once.",
				effects = { { kind = "transform", form = "Nocturne", turns = 5, energy = 30 }, { kind = "advance", percent = 1 } },
			},
		},
		forms = {
			Nocturne = {
				name = "Nocturne", element = "Void", icon = "Scales",
				line = "Give me your sorrow. I will carry it.",
				colors = { color = Color3.fromRGB(226, 120, 214), deep = Color3.fromRGB(96, 34, 120) },
				abilities = {
					basic = {
						name = "Judgment of the Scales", target = "enemy", seconds = 2.1,
						description = "Two ghostly scale pans slam one enemy. A weakened enemy takes far more damage and gives 1 Grief.",
						effects = { { kind = "damage", mult = 1.9, againstDebuff = 0.8, grief = 1 } },
					},
					skill = {
						name = "Twisted Sanctuary", target = "allEnemies", seconds = 3,
						description = "A dome of glass closes over the enemies and breaks: heavy Void damage, 2 Grief from each, and 20% less defense for 2 turns.",
						effects = {
							{ kind = "damage", mult = 1.7, grief = 2 },
							{ kind = "status", id = "sanctuary", name = "Broken Glass", turns = 2, stats = { defense = -0.2 } },
						},
					},
					ultimate = {
						name = "Mercy of the Comet", target = "allEnemies", seconds = 7,
						description = "Spend all Grief on a comet that crushes every enemy, harder the more the team suffered. It weakens them, heals her, and she acts again at once.",
						effects = {
							{ kind = "damage", mult = 2.2, perGrief = 0.2, perAbsorbed = 0.3, maxAbsorbed = 1200, salvation = 0.25 },
							{ kind = "status", id = "despair", name = "Despair", turns = 2, stats = { attack = -0.25 } },
							{ kind = "healFromDamage", target = "self", percent = 0.1 },
							{ kind = "advance", target = "self", percent = 1 },
						},
					},
				},
			},
		},
	},
}

for id, character in Characters do
	character.id = id
	for formId, form in character.forms or {} do
		form.id = formId
		form.abilities.special = character.abilities.special
		setmetatable(form, { __index = character })
	end
end
return Characters
