--[[
Every sound of the game by what it means. Moves, acts and menus ask Audio for a name, and only this file knows what one hears then.
The recordings come from Roblox's licensed libraries (Pro Sound Effects and APM Music), the rbxasset ones ship with Roblox.

A sound is a list of recordings. Each time one of them is chosen, never the same one twice in a row. Besides:
volume  how loud it is, where 1 is a hard blow. How loud the recording itself is doesn't matter, see Recordings
pitch   how fast it plays, or a range to choose from: higher is brighter, lower is heavier
at      so many seconds after the call it is loudest, for whatever swells before. Otherwise it begins with the call
long    so many seconds of it are heard at most, and then it fades out
most    how often it is heard at once, 4 if nothing is said. The oldest one makes room
group   whose volume it has: Effects if nothing is said, Interface, Ambience or Music
with    other sounds that belong to it: { name, seconds later, pitch, volume }
loops   it goes on until something else begins; so many seconds of its end and of its next start lie on top of each other
stays   music that goes on where it was left when one comes back to it
place   where it is in the world, and near and far: from which distance on it gets quieter, and where nobody hears it
]]
local sounds = {
	---- Interface
	click = { "rbxasset://sounds/clickfast.wav", volume = 0.25, pitch = { 0.97, 1.03 }, group = "Interface" },
	["ui.hover"] = { most = 1, with = { { "click", 0, 1.75, 0.25 } } },
	["ui.slide"] = { 9120704978, 9120704709, 9120704522, volume = 0.16, pitch = { 0.95, 1.05 }, group = "Interface", most = 2 },
	["ui.chime"] = { 9126073026, volume = 0.16, group = "Interface", most = 3 },
	["ui.open"] = { with = { { "ui.slide" }, { "ui.chime", 0.06, 0.75, 0.5 } } },
	["ui.close"] = { with = { { "ui.slide", 0, 0.75, 0.8 } } },
	["ui.confirm"] = { with = { { "click" }, { "ui.chime", 0.02, 1.2 } } },
	["ui.deny"] = { 9114646693, volume = 0.13, pitch = 0.7, group = "Interface", most = 1 },
	["ui.count"] = { 9119717523, 9119717529, volume = 0.1, pitch = { 1.25, 1.4 }, group = "Interface", most = 3 },
	["ui.run"] = { with = { { "ui.count" }, { "ui.count", 0.09, 1.04 }, { "ui.count", 0.18, 1.08 }, { "ui.count", 0.28, 1.12 }, { "ui.count", 0.4, 1.16 }, { "ui.count", 0.54, 1.2 } } }, -- a number runs to its new value
	["ui.hero"] = { with = { { "swing", 0, 1.1, 0.7 }, { "cloth", 0.05, 1, 0.8 } } }, -- a hero steps out onto the stage of a menu
	["ui.title"] = { with = { { "whoosh.big", 0, 1, 0.6 }, { "chimes", 0.1, 1, 0.8 } } }, -- the title makes room for the island

	---- Levels and equipment
	["grow.level"] = { with = { { "ping" }, { "glow", 0, 1.2 } } },
	["grow.great"] = { with = { { "chimes", 0.05, 1.15 }, { "bell.tree", 0.1, 1.2, 0.8 } } }, -- many at once: the hero is glad too
	["grow.wear"] = { with = { { "hit.metal", 0, 1.4, 0.2 }, { "blade.shine", 0, 1.1 }, { "ping", 0.05, 1.2, 0.6 } } },
	["grow.off"] = { with = { { "cloth" }, { "ui.slide", 0, 0.8 } } },
	["grow.trade"] = { with = { { "tinkle" }, { "tinkle", 0.07, 1.1 }, { "ui.run", 0.05 } } }, -- things become Coins

	---- A battle
	["turn.hero"] = { with = { { "ui.chime", 0, 0.75, 0.8 } } },
	["battle.leap"] = { with = { { "dash", 0, 1.05 }, { "cloth" } } }, -- on the island: whoever leads them strikes first
	["battle.arm"] = { with = { { "blade.shine", 0, 1.1 }, { "glow", 0, 1.3 } } }, -- a weapon grows out of their fist
	["battle.strike"] = { with = { { "hit.crit" }, { "hit.blade", 0, 0.95, 0.8 }, { "boom.short", 0, 1, 0.7 } } },
	["battle.start"] = { with = { { "whoosh.big", 0, 0.9 }, { "boom.deep", 0.3, 0.9, 0.7 } } },
	["battle.leave"] = { with = { { "whoosh.big", 0, 0.9, 0.8 } } },
	["battle.join"] = { with = { { "swing", 0, 1.2, 0.8 } } }, -- one of the team comes running
	["battle.target"] = { with = { { "ui.hover", 0, 0.8, 1.8 } } },
	["battle.aim"] = { with = { { "glow", 0, 1.1, 0.8 }, { "cloth", 0, 1, 0.8 } } }, -- a hero gets ready for a skill
	["battle.charged"] = { with = { { "energy", 0, 1.2, 0.8 }, { "bell", 0.12, 1.2, 0.7 } } }, -- an ultimate can be used
	["battle.fall"] = { with = { { "fall.dust" }, { "shimmer.fall", 0.25, 0.9, 0.5 } } }, -- somebody goes down and turns into light
	["battle.phase"] = { with = { { "gather", 0, 0.7 }, { "rumble", 0.1, 0.8 }, { "boom.sub", 0.5 }, { "boom.great", 0.5, 0.8, 0.8 } } }, -- a guardian gets up once more
	["battle.last"] = { with = { { "boom.sub" }, { "boom.great", 0, 0.9, 0.8 } } }, -- the blow that ends it
	["friends.bump"] = { with = { { "hit.soft", 0, 1.25, 0.6 }, { "ping", 0.02, 1.2, 0.8 }, { "ping", 0.09, 1.5, 0.6 } } }, -- after a win: two fists meet
	["friends.five"] = { with = { { "hit.soft", 0, 1.7, 0.7 }, { "ping", 0.02, 1.35, 0.8 }, { "ping", 0.09, 1.7, 0.6 } } }, -- two palms
	["friends.clasp"] = { with = { { "cloth", 0, 1.1 }, { "chimes", 0.02, 1.3, 0.5 } } },
	["friends.shoulder"] = { with = { { "cloth", 0, 0.9, 1.2 }, { "hit.soft", 0.02, 0.8, 0.3 } } },
	flourish = { with = { { "ui.slide", 0, 0.9, 1.3 }, { "glow", 0, 1.3, 0.8 }, { "blade.shine", 0.05, 1.1, 0.7 } } }, -- before a skill, with its name
	["result.level"] = { with = { { "chimes", 0, 1.1 }, { "bell.tree", 0, 1.2, 0.8 }, { "burst", 0, 1.2, 0.4 } } },
	["result.prize"] = { with = { { "ui.slide", 0, 1.1 }, { "ui.chime", 0.05, 0.9, 0.8 }, { "ui.run", 0.1 } } },
	["result.drop"] = { with = { { "ui.slide" }, { "ping", 0.03, 1, 0.8 } } }, -- higher the rarer it is
	["result.best"] = { with = { { "ui.slide", 0, 0.9 }, { "ui.run", 0.15, 0.9 } } },
	["result.open"] = { with = { { "bell", 0, 1.2, 0.8 }, { "ui.chime", 0.1, 1.5 } } }, -- the next depth
	victory = { 9042409054, volume = 0.6, group = "Music", most = 1 },
	defeat = { 125909120236588, volume = 0.55, group = "Music", most = 1 },

	---- Films
	["film.open"] = { with = { { "whoosh.big", 0, 0.8, 0.8 }, { "gather", 0, 0.8, 0.6 }, { "chimes", 0.3, 0.8, 0.8 } } },
	["film.quick"] = { with = { { "dash", 0, 0.9 }, { "glow", 0, 1.2 }, { "gather", 0.05 } } }, -- the cut-in instead of a film
	["film.sweep"] = { with = { { "dash", 0, 0.8 }, { "glow", 0.08, 1.3, 0.5 } } },
	["film.flash"] = { with = { { "boom.short", 0, 1.2, 0.8 }, { "blade.shine", 0, 0.8 } } }, -- an impact frame
	["film.impact"] = { with = { { "boom.great" }, { "boom", 0, 1, 0.8 } } }, -- and what comes after it

	---- What cuts through the air
	slash = { "rbxasset://sounds/swordslash.wav", volume = 0.5, pitch = { 0.97, 1.03 } },
	lunge = { "rbxasset://sounds/swordlunge.wav", volume = 0.5, pitch = { 0.97, 1.03 } },
	whoosh = { 9120629501, 9120629728, volume = 0.5, at = 0.2 },
	swing = { 9120704715, 9120705181, 9120704936, volume = 0.35, pitch = { 0.94, 1.06 }, at = 0.08 },
	["swing.heavy"] = { 9120728815, 9120728883, 9120729007, 9120729005, volume = 0.6, pitch = { 0.94, 1.04 }, at = 0.12 },
	["swing.huge"] = { 9119228137, 9119227893, 9119227910, volume = 0.65, pitch = { 0.92, 1 }, at = 0.2 },
	["whoosh.big"] = { 9120746010, 9120744990, 9120745189, volume = 0.6, at = 0.35, long = 1.8, most = 2 },
	dash = { 9126229255, 9126229488, 9126229409, volume = 0.45, pitch = { 0.96, 1.06 }, at = 0.12 },
	leap = { 9114890978, 9114890995, volume = 0.4, at = 0.15 },
	land = { 9113316178, 9113316165, volume = 0.4, pitch = { 0.8, 0.9 } },
	cloth = { 9113824230, 9113823418, 9113819689, volume = 0.25, most = 2 },
	paper = { 9126143504, 9125723307, 9125723208, volume = 0.45, pitch = { 1, 1.15 } },
	["blade.swing"] = { 9119750447, 9119749931, 9119750131, volume = 0.5, pitch = { 0.95, 1.05 }, at = 0.08 },
	["blade.great"] = { with = { { "blade.swing", 0, 0.8 }, { "swing.heavy", 0, 0.95, 0.8 } } },
	["blade.shine"] = { 9113450682, 9113450710, volume = 0.25, pitch = { 1, 1.1 }, most = 1 },
	["blade.draw"] = { 9119744718, 9119744642, volume = 0.35, most = 1 },
	["blade.gleam"] = { with = { { "blade.shine" }, { "glow", 0, 1.2, 0.8 } } },
	["blade.block"] = { with = { { "hit.metal", 0, 1.1, 0.5 } } },
	["blade.plant"] = { with = { { "hit.metal", 0, 0.8, 0.7 }, { "hit.soft", 0, 0.8 } } }, -- its point goes into the ground
	["staff.swing"] = { 9126283592, 9126283272, 9126284289, volume = 0.35, pitch = { 0.95, 1.05 }, at = 0.08 },
	["spear.swing"] = { 9125495506, 9125495923, 9125495498, volume = 0.45, pitch = { 1, 1.12 }, at = 0.07 },

	---- Blows
	hit = { 9120271740, 9113487470, 9113485712, volume = 0.8, pitch = { 0.96, 1.04 }, most = 3 },
	["hit.soft"] = { 9113502506, 9113514100, volume = 0.45, pitch = { 1.05, 1.2 }, most = 3 }, -- before the one that counts
	["hit.deep"] = { 9114036511, 9126009571, volume = 0.9, most = 2 },
	["hit.crit"] = { with = { { "hit.deep" }, { "blade.shine", 0, 0.8, 0.9 } } },
	["hit.blade"] = { 9119746598, 9119746592, 9119746759, 9119746751, volume = 0.55, pitch = { 0.95, 1.05 }, most = 3 },
	["hit.metal"] = { 9119072660, 9119072674, volume = 0.6, pitch = { 0.95, 1.05 }, most = 2 },
	["hit.Fire"] = { 9117983605, 9117985933, 9117986652, volume = 0.6, most = 2, long = 1.3, with = { { "hit" } } },
	["hit.Ice"] = { 9114865628, 9114865174, 9114865798, volume = 0.55, most = 2, with = { { "hit" } } },
	["hit.Lightning"] = { 9114277757, 9114277402, 9114277338, volume = 0.5, most = 2, long = 0.9, with = { { "hit" } } },
	["hit.Light"] = { 9126072453, 9126071469, 9126072038, volume = 0.4, most = 2, with = { { "hit" } } },
	["hit.Void"] = { 9119378289, 9119377942, volume = 0.5, at = 0.03, most = 2, with = { { "hit" } } },

	---- Large and heavy
	boom = { 9113220677, volume = 0.9, pitch = { 0.96, 1.04 }, most = 3 },
	["boom.great"] = { 9117876706, 9117876774, volume = 1, at = 0.05, most = 1, long = 3.5 },
	["boom.deep"] = { 9125404320, 9125402735, 9125403433, volume = 0.8, most = 2 },
	["boom.sub"] = { 9119661508, 9119661511, volume = 0.9, most = 1, long = 3 },
	["boom.short"] = { 9116973611, 9116973607, 9116973593, volume = 0.7, pitch = { 0.95, 1.05 }, most = 4 },
	rumble = { 9118748998, 9118748295, volume = 0.55, most = 2 },
	["fall.dust"] = { 9118586709, volume = 0.35, pitch = { 1.2, 1.35 }, most = 2, long = 1.2 },

	---- Light, bells and wonders
	sparkle = { 9126075967, 9126076030, volume = 0.4, pitch = { 0.98, 1.02 } },
	chimes = { 9125635430, 9125635426, 9125635650, volume = 0.45, most = 2 },
	ping = { 9126073303, volume = 0.3, most = 6 }, -- only one recording, because melodies are played with it
	tinkle = { 9114597147, 9114596112, volume = 0.25, pitch = { 1.15, 1.5 }, most = 5 },
	bell = { 9126073001, 9126073318, volume = 0.35, most = 3 },
	["bell.tree"] = { 9119447936, 9119448154, volume = 0.35, at = 0.6, most = 1 },
	glow = { 9116394545, 9116395089, volume = 0.35, most = 3 },
	gather = { 9113070119, 9113069681, 9113068963, volume = 0.35, at = 0.5, most = 2 }, -- light runs together
	hum = { 9116393976, 9116393765, 9116394525, volume = 0.45, most = 3 },
	shimmer = { 9125646918, 9125646705, volume = 0.4, at = 0.4, most = 2 },
	["shimmer.fall"] = { 9116418035, 9116418234, volume = 0.4, at = 0.5, most = 2 },
	twirl = { 9125644410, 9125644661, volume = 0.4, most = 2 },
	burst = { 9116385087, 9116384485, volume = 0.55, most = 2 },
	poof = { 9125640290, 9125641003, 9125639499, volume = 0.4, most = 3 },
	heaven = { 9113122694, 9113122760, volume = 0.45, at = 0.8, most = 1, long = 4 },
	["music.box"] = { 9117043866, volume = 0.4, most = 2 }, -- a single note
	drop = { 9117942768, 9117943083, 9117943121, volume = 0.65 },
	splash = { 9117942473, 9117941991, 9117940443, volume = 0.75, most = 2 },

	---- What moves do for somebody
	shield = { with = { { "hum", 0, 0.8, 1.1 }, { "bell", 0.02, 0.6, 0.7 } } },
	heal = { with = { { "twirl" }, { "glow", 0.1, 1.1 } } },
	energy = { with = { { "ping", 0, 1 }, { "ping", 0.07, 1.25, 0.9 }, { "ping", 0.14, 1.5, 0.8 } } },
	buff = { with = { { "hum", 0, 1.25 }, { "ping", 0.1, 1.2, 0.7 }, { "ping", 0.2, 1.5, 0.7 } } },
	debuff = { 9114046692, volume = 0.3, pitch = { 0.8, 0.9 }, most = 1 },
	cleanse = { with = { { "shimmer", 0, 1.2 }, { "bell", 0.25, 1.1, 0.7 } } },
	revive = { with = { { "heaven", 0, 1.1 }, { "chimes", 0.15, 1 } } },

	---- Fire
	["fire.swing"] = { 9114463219, 9114463016, 9114463410, 9114463022, volume = 0.55, pitch = { 0.95, 1.05 }, at = 0.22, most = 3, long = 1.4 },
	["fire.blast"] = { 9114446852, 9114444052, 9114446277, volume = 0.6, most = 3 },
	["fire.fly"] = { 9114428740, 9114428863, volume = 0.6, at = 0.4, most = 2 },
	["fire.burst"] = { 9114554567, 9114554766, volume = 0.7, most = 2, long = 2.2 },

	---- Kai, and the comet that he strikes down on them
	["fire.cut"] = { with = { { "blade.swing", 0.08, 1.1 }, { "fire.swing", 0.05, 1.15, 0.6 } } },
	["fire.cleave"] = { with = { { "blade.great", 0.02 }, { "fire.swing" } } },
	["fire.ring"] = { with = { { "swing.huge" }, { "fire.swing", 0.04 }, { "fire.fly", 0.1, 1.2, 0.7 } } },
	["fire.crescent"] = { with = { { "blade.great" }, { "fire.blast" } } },
	["fire.gather"] = { with = { { "gather", 0, 0.8 }, { "fire.swing", 0.2, 0.8, 0.5 } } },
	["fire.blaze"] = { with = { { "fire.burst" }, { "boom", 0, 1.1, 0.8 } } },
	["fire.jump"] = { with = { { "fire.blast" }, { "boom.short" }, { "whoosh.big", 0, 1.1 } } },
	["fire.comet"] = { with = { { "fire.fly" }, { "rumble", 0, 1.2, 0.7 } } },
	["fire.strike"] = { with = { { "hit.crit" }, { "fire.blast", 0, 0.9 }, { "boom", 0, 1.2, 0.8 } } },
	["fire.fall"] = { with = { { "whoosh.big", 0.05, 0.8 }, { "fire.fly", 0.02, 0.8 } } }, -- it hits 0.42 s later
	["fire.crash"] = { with = { { "boom.great" }, { "fire.burst" }, { "boom.sub", 0, 1, 0.8 } } },

	---- Ice
	ice = { 9125610305, 9125610574, volume = 0.6, most = 3, long = 1.2 },
	["ice.grow"] = { 9125611419, volume = 0.6, pitch = { 1, 1.2 }, most = 3, long = 1.5 },
	["ice.break"] = { 9114855870, 9114856016, volume = 0.75, most = 2 },
	["ice.slide"] = { 9119317209, 9119316983, volume = 0.4, most = 2 },
	["ice.land"] = { 9125965053, 9125965109, 9125965499, volume = 0.5, most = 2 },

	---- Bram and his shield
	["ice.tap"] = { with = { { "hit.metal", 0, 1.3, 0.25 }, { "ice", 0, 1.7, 0.25 } } },
	["ice.knock"] = { with = { { "hit.metal", 0, 0.9, 0.7 }, { "ice", 0, 1.4, 0.5 } } },
	["ice.block"] = { with = { { "hit.metal", 0, 1, 0.5 }, { "ice", 0, 1.3, 0.4 } } },
	["ice.skid"] = { with = { { "ice.block", 0, 0.85 }, { "ice.slide", 0.05, 1, 0.7 } } },
	["ice.heave"] = { with = { { "swing.heavy", 0.04, 0.9 } } },
	["ice.bash"] = { with = { { "hit.deep" }, { "hit.metal", 0, 0.7 }, { "ice.break" }, { "ice.slide", 0.08 } } },
	["ice.slam"] = { with = { { "boom.short", 0, 0.9 }, { "ice.land" }, { "ice.grow", 0.05 } } },
	["ice.aegis"] = { with = { { "ice.grow", 0, 1.2 }, { "chimes", 0, 0.9, 0.7 }, { "hum", 0, 0.8 } } },
	["ice.stand"] = { with = { { "boom.deep", 0, 1.1, 0.9 }, { "ice.land", 0, 0.8 }, { "ice.grow", 0, 0.8 } } },
	["ice.hammer"] = { with = { { "boom", 0, 0.9 }, { "boom.sub", 0, 1, 0.7 }, { "ice.break" } } },
	["ice.wall"] = { with = { { "ice.grow" }, { "boom.short", 0, 0.9, 0.5 } } },
	["ice.gate"] = { with = { { "boom.great", 0, 0.9, 0.9 }, { "ice.break", 0, 0.8 }, { "hit.metal", 0, 0.6, 0.8 } } },

	---- Lightning, paper and trains
	["bolt.zap"] = { 9116275998, 9116276946, volume = 0.4, pitch = { 1, 1.2 }, at = 0.06, most = 3, long = 0.7 },
	["bolt.charge"] = { 9125980435, 9125980459, 9125980784, volume = 0.4, most = 1 },
	["bolt.strike"] = { 9126067628, 9116281189, volume = 0.7, most = 3, long = 1.8 },
	thunder = { 9117879477, volume = 0.75, at = 0.15, most = 3 },
	["bolt.far"] = { 9120018050, 9120017499, volume = 0.7, most = 1 },
	["post.stamp"] = { 9114026047, 9114025631, 9114025813, volume = 0.5, most = 1, long = 0.35 },
	["post.whistle"] = { 9119627875, volume = 0.35, pitch = 1.1, most = 1, long = 1.6 },
	["post.steam"] = { 9125579343, 9125578903, volume = 0.45, most = 2, long = 1.2 },

	---- Juno and her letters
	["spear.cut"] = { with = { { "spear.swing", 0, 1.1 }, { "bolt.zap", 0.04, 1.2, 0.6 } } },
	["spear.thrust"] = { with = { { "spear.swing", 0, 0.9 }, { "bolt.zap", 0.08 } } },
	["bolt.call"] = { with = { { "bolt.strike" }, { "thunder", 0.02, 1.2, 0.8 } } }, -- into her spear
	["bolt.launch"] = { with = { { "bolt.strike", 0, 1.1 }, { "post.whistle", 0.02, 1.2 } } }, -- she runs off like a train
	["bolt.stop"] = { with = { { "bolt.zap" }, { "dash", 0, 1.1 }, { "hit.soft", 0.06 } } }, -- at every one of them
	["bolt.rain"] = { with = { { "bolt.strike" }, { "thunder", 0, 1, 0.9 } } },
	["post.send"] = { with = { { "paper" }, { "paper", 0.07, 1.1 }, { "whoosh", 0, 1.2, 0.7 }, { "post.whistle", 0, 1, 0.7 } } },
	["post.catch"] = { with = { { "paper", 0, 1.2, 0.8 }, { "ping", 0, 1.4, 0.7 } } },
	["post.gust"] = { with = { { "whoosh.big", 0, 1.1 }, { "post.steam", 0.1, 1, 0.7 } } },
	["post.fly"] = { with = { { "paper", 0, 0.9 }, { "whoosh", 0.05, 1.5, 0.7 } } },
	["post.deliver"] = { with = { { "boom.great" }, { "post.stamp" } } },

	---- Water
	["water.ping"] = { 9120519034, 9120517888, volume = 0.35, pitch = { 0.95, 1.1 }, most = 3 },
	["water.rise"] = { 9125408763, volume = 0.45, most = 1, long = 1.6 },
	["water.flow"] = { 9125890994, 9125890619, volume = 0.45, pitch = 1.2, most = 1, long = 1.6 },

	---- Mira, the water of the fountain and the stars in it
	["staff.raise"] = { with = { { "staff.swing" }, { "ping", 0.05, 1.2, 0.7 } } },
	["staff.knock"] = { with = { { "hit.soft", 0, 1.2, 0.5 } } },
	["water.plunge"] = { with = { { "whoosh", 0.06, 1.4, 0.7 }, { "ping", 0, 1.6, 0.6 } } },
	["water.chime"] = { with = { { "chimes", 0, 1.4, 0.8 }, { "water.ping", 0, 1.2 } } },
	["water.catch"] = { with = { { "ping", 0, 1.3 }, { "bell", 0, 1.3, 0.5 } } },
	["water.splash"] = { with = { { "splash", 0, 1.15, 0.8 }, { "twirl", 0.05, 1.1, 0.7 } } },
	["water.send"] = { with = { { "glow", 0, 1.2 }, { "shimmer" } } },
	["water.veil"] = { with = { { "water.rise" }, { "chimes", 0, 1.2, 0.8 } } },
	["water.bless"] = { with = { { "heaven", 0, 1, 0.8 }, { "chimes", 0, 0.8 } } },
	["water.sky"] = { with = { { "heaven", 0, 1, 0.7 }, { "bell.tree" } } },
	["water.touch"] = { with = { { "ping" }, { "water.ping", 0, 1, 0.6 } } },
	["water.thanks"] = { with = { { "music.box" }, { "chimes", 0.1, 1.2, 0.6 } } },

	---- Drums and a festival
	["drum.big"] = { 9113343286, volume = 0.95, pitch = { 0.96, 1.02 }, most = 3, long = 0.4 }, -- the next beat comes after that
	["drum.small"] = { 9125514674, 9125514525, 9125513939, volume = 0.7, most = 4, long = 1.2 },
	["drum.cymbal"] = { 9114024181, 9114024014, volume = 0.4, most = 2 },
	["drum.rocket"] = { 9125805579, 9125807267, volume = 0.3, pitch = { 1.2, 1.4 }, most = 3 },
	["drum.spark"] = { 9114447505, 9114447275, volume = 0.35, most = 2, long = 1.4 }, -- what fireworks leave in the air
	["drum.work"] = { with = { { "boom.short", 0, 1.2, 0.7 }, { "drum.spark", 0.04 } } },
	["drum.beat"] = { with = { { "drum.big" }, { "drum.small", 0, 0.8, 0.6 }, { "boom.short", 0, 0.9, 0.5 } } },
	["drum.whirl"] = { with = { { "swing.heavy" }, { "drum.small", 0.15, 1.1, 0.8 } } },
	["drum.swing"] = { with = { { "swing", 0, 0.8, 1.3 } } },
	["drum.bonk"] = { with = { { "drum.big", 0, 1.15 }, { "hit.deep" } } }, -- on somebody's head
	["drum.ready"] = { with = { { "drum.small", 0, 1.2, 0.5 }, { "drum.small", 0.15, 1.2, 0.5 }, { "drum.small", 0.3, 1.3, 0.6 } } }, -- one, two, three
	["drum.leap"] = { with = { { "leap" }, { "whoosh", 0.2, 0.9 } } },
	["drum.finale"] = { with = { { "boom.great" }, { "drum.big", 0, 0.8 }, { "drum.cymbal" }, { "fire.burst", 0.05 } } },

	---- Shadows
	["shade.cut"] = { 9119691969, 9119692278, 9119691895, volume = 0.5, pitch = { 0.9, 1 }, at = 0.07, most = 3 },
	["shade.snap"] = { 9114427575, 9114428048, 9114427352, volume = 0.6, most = 1 },
	["shade.smoke"] = { 9113840530, 9113842150, 9113842305, volume = 0.45, pitch = { 0.8, 0.9 }, at = 0.3, most = 2, long = 1.2 },
	["shade.sink"] = { 9125484349, volume = 0.5, at = 0.8, most = 1 },

	---- Sable, who is never where one looks
	["shade.dash"] = { with = { { "dash", 0, 1.2 }, { "cloth", 0, 1.1 } } },
	["shade.open"] = { with = { { "shade.cut", 0, 0.9, 1.2 }, { "hit.blade", 0.03 }, { "blade.shine", 0, 0.9, 0.6 } } }, -- a cut that opens late
	["shade.fade"] = { with = { { "glow", 0, 0.6 }, { "gather", 0, 0.7, 0.8 } } },
	["shade.above"] = { with = { { "cloth" }, { "blade.shine", 0.08, 1.1 } } },
	["shade.plunge"] = { with = { { "swing.heavy", 0.03 } } },
	["shade.fang"] = { with = { { "boom", 0, 1.2, 0.8 }, { "shade.cut", 0, 0.8, 1.2 }, { "hit.deep" } } },
	["shade.return"] = { with = { { "glow", 0, 0.6 }, { "hum", 0, 0.7 }, { "boom.short", 0, 0.7, 0.5 } } },
	["shade.bow"] = { with = { { "cloth", 0, 0.9 }, { "chimes", 0, 0.6, 0.6 } } },
	["shade.sever"] = { with = { { "blade.shine", 0, 0.8, 1.2 }, { "shade.cut", 0.02, 0.75, 1.3 } } }, -- all of his cuts at once
	["shade.end"] = { with = { { "boom.great", 0, 0.95 }, { "boom.sub" }, { "shade.smoke", 0.1, 0.8 } } },

	---- Astra, whose sword comes out of the sky
	["dawn.cut"] = { with = { { "blade.swing", 0.02, 1.15 } } },
	["dawn.slash"] = { with = { { "blade.great" }, { "glow", 0, 1.2, 0.6 } } },
	["dawn.rise"] = { with = { { "leap" }, { "whoosh", 0, 1.1 } } },
	["dawn.gather"] = { with = { { "chimes", 0, 1.3, 0.8 }, { "blade.shine" } } },
	["dawn.cross"] = { with = { { "whoosh", 0, 1.1 }, { "shimmer", 0, 1.2 } } },
	["dawn.strike"] = { with = { { "hit.blade" }, { "blade.shine", 0, 0.9 }, { "burst" } } },
	["dawn.oath"] = { with = { { "blade.draw" }, { "glow", 0.1, 0.9 } } },
	["dawn.plant"] = { with = { { "blade.plant" }, { "boom.short" }, { "chimes", 0, 0.9 } } },
	["dawn.call"] = { with = { { "blade.draw", 0, 1.1 }, { "chimes", 0.05, 1.3, 0.7 }, { "heaven", 0.1, 1.1, 0.6 } } },
	["dawn.sky"] = { with = { { "whoosh.big", 0, 0.7 }, { "rumble" } } },
	["dawn.sword"] = { with = { { "heaven" }, { "bell.tree", 0, 0.8 }, { "chimes", 0, 0.7 } } },
	["dawn.fall"] = { with = { { "swing", 0, 0.6, 1.5 }, { "swing.heavy", 0, 0.7 } } },
	["dawn.crash"] = { with = { { "boom.great", 0, 0.95 }, { "boom.sub" }, { "hit.metal", 0, 0.5 }, { "thunder", 0, 0.7, 0.6 } } },
	["dawn.light"] = { with = { { "chimes", 0, 0.9 }, { "heaven", 0, 1, 0.8 } } },

	---- Stars and gravity
	["star.fall"] = { 9125648149, 9125647922, 9125648137, volume = 0.4, at = 0.3, most = 3 },
	["star.pull"] = { 9126102694, 9126102843, volume = 0.5, most = 1, long = 1.4 },
	["star.burst"] = { 9120057087, 9120057338, volume = 0.75, at = 0.03, most = 1, with = { { "boom.sub", 0, 1, 0.8 } } },

	---- Orion, who pulls the sky down on them
	["star.pass"] = { with = { { "chimes", 0, 0.7, 0.6 }, { "glow", 0, 0.8 } } },
	["star.planet"] = { with = { { "star.fall", 0, 0.8 }, { "whoosh", 0.08, 0.7 } } },
	["star.crash"] = { with = { { "boom", 0, 0.9 }, { "hit.deep", 0, 0.8 } } },
	["star.point"] = { with = { { "ping", 0, 0.8 }, { "tinkle", 0, 0.8, 0.6 } } },
	["star.figure"] = { with = { { "bell.tree", 0, 0.9 }, { "chimes", 0, 0.7, 0.8 } } },
	["star.mantle"] = { with = { { "shimmer", 0, 0.8 }, { "cloth", 0, 0.8 }, { "hum", 0.1, 0.7 } } },
	["star.hole"] = { with = { { "star.pull" }, { "boom.deep", 0, 0.8, 0.8 } } },
	["star.collapse"] = { with = { { "whoosh", 0, 0.8 } } },
	["star.descend"] = { with = { { "whoosh.big", 0, 0.7 }, { "rumble", 0, 1, 0.8 } } },
	["star.crush"] = { with = { { "boom.great", 0, 0.85 }, { "boom.sub" }, { "chimes", 0.05, 0.5 } } },
	["star.out"] = { with = { { "shimmer.fall", 0, 0.9 }, { "glow", 0, 0.7 } } },

	---- Celeste and her bow
	["bow.draw"] = { 9125407239, 9125407481, volume = 0.35, most = 1 },
	["bow.shoot"] = { 9113166206, 9113166361, 9113166362, volume = 0.6, long = 0.9, most = 2, with = { { "swing", 0, 1.1, 0.6 }, { "ping", 0.01, 1.5, 0.8 } } },
	["bow.pass"] = { 9113167619, 9113166995, 9113167197, volume = 0.4, at = 0.1, pitch = { 1, 1.2 }, most = 4, long = 0.7 },
	["bow.strike"] = { 9113161406, 9113162981, 9113161719, 9113161857, 9113161827, 9113161728, volume = 0.5, pitch = { 0.95, 1.1 }, most = 5, long = 0.8 },

	["bow.pierce"] = { with = { { "hit.deep" }, { "bow.strike", 0, 0.9, 1.2 }, { "glow", 0.02, 0.8, 0.8 } } },
	["bow.open"] = { with = { { "chimes", 0, 1.4 }, { "shimmer", 0, 1.2, 0.8 } } }, -- the arrow turns into many
	["bow.rain"] = { with = { { "bow.strike" }, { "hit.soft", 0, 1, 0.6 } } },
	["bow.burst"] = { with = { { "boom", 0, 1.2, 0.8 }, { "burst" }, { "tinkle", 0.1 }, { "tinkle", 0.18, 1.2 } } },
	["bow.fade"] = { with = { { "tinkle", 0, 1.1 }, { "tinkle", 0.07, 1.3, 0.7 } } },
	["bow.note"] = { with = { { "music.box", 0, 1, 0.5 } } }, -- she plays on the string

	---- The dead moon and its stars
	["moon.crack"] = { 9114590269, 9114592237, volume = 0.65, pitch = 0.8, most = 2, with = { { "stone.crack", 0.03, 0.7, 0.9 } } },
	["moon.break"] = { 9114588728, 9114589521, 9114589190, volume = 1, pitch = 0.9, most = 1, with = { { "boom.sub", 0.02 }, { "boom", 0, 0.8 } } },
	["moon.stars"] = { 9114369623, 9116396053, 9116396069, 9116396427, volume = 0.4, at = 0.4, most = 2, long = 3 }, -- a whole swarm of them
	["moon.night"] = { with = { { "chimes", 0, 0.6 }, { "heaven", 0.1, 0.8, 0.5 } } },
	["moon.star"] = { with = { { "ping", 0, 0.8 }, { "tinkle", 0, 1, 0.5 } } }, -- one more of them, higher and higher
	["moon.shot"] = { with = { { "whoosh.big", 0, 1.2 }, { "boom.short", 0, 1.1 } } },
	["moon.shatter"] = { with = { { "shimmer.fall" }, { "chain.shards", 0.05 }, { "tinkle", 0.15 }, { "tinkle", 0.3 }, { "tinkle", 0.42 } } },
	["moon.swarm"] = { with = { { "moon.stars" }, { "whoosh.big", 0, 1.1 }, { "shimmer" } } },
	["moon.drop"] = { with = { { "tinkle" }, { "hit.soft", 0, 1.1, 0.6 } } }, -- one of them hits
	["moon.beat"] = { with = { { "ping" }, { "boom.short", 0, 1, 0.6 } } },
	["moon.last"] = { with = { { "music.box" }, { "glow", 0.02, 0.9 } } }, -- the last one, in her hand

	---- Chains, scales and stained glass
	["chain.pull"] = { 9113763590, 9113763639, 9113763589, volume = 0.45, most = 2 },
	["chain.scales"] = { 9113764330, 9113764229, volume = 0.5, most = 2 },
	["chain.bell"] = { 9113804401, 9113804171, volume = 0.45, pitch = 0.75, most = 1, long = 3 },
	["chain.gong"] = { 9114631260, 9114631461, volume = 0.6, most = 1 },
	["chain.crack"] = { 9114590633, 9114591567, volume = 0.5, most = 3, long = 1 },
	["chain.dome"] = { 9125641291, volume = 0.45, most = 1, long = 2.4, with = { { "chimes", 0, 0.7 }, { "chain.pull", 0.05, 0.8 } } },
	["chain.angel"] = { 9113124234, 9113124233, volume = 0.4, pitch = 0.9, most = 1, long = 3.5 },
	["chain.glass"] = { 9114590297, 9114592245, 9114591515, volume = 0.85, most = 1, with = { { "boom", 0, 0.9, 0.8 }, { "chain.shards", 0.25 } } },
	["chain.shards"] = { 9114031948, 9114032006, volume = 0.45, most = 1 },

	---- Nightfall: Celeste says goodbye to the light and becomes Nocturne
	["shade.dissolve"] = { with = { { "twirl", 0, 0.8 }, { "poof", 0.4, 0.8 } } },
	["shade.window"] = { with = { { "bell.tree", 0, 0.6, 0.8 }, { "chimes", 0, 0.5 } } },
	["shade.light"] = { with = { { "ping", 0, 0.5 }, { "tinkle", 0, 0.6 } } }, -- one light of the window after the other goes out
	["chain.rise"] = { with = { { "bolt.far", 0, 0.8 }, { "rumble", 0, 0.8 }, { "chain.pull", 0.3, 0.7 }, { "chain.pull", 0.8, 0.8 } } },
	["chain.quake"] = { with = { { "boom.short", 0, 0.7 } } },
	["chain.unveil"] = { with = { { "boom.great", 0, 0.8 }, { "boom.sub" }, { "chain.gong" }, { "chain.angel", 0.1 }, { "chain.bell", 0.2 } } },

	---- Nocturne
	["chain.judge"] = { with = { { "chain.pull" }, { "glow", 0, 0.7 } } },
	["chain.fall"] = { with = { { "whoosh", 0.08, 0.9 }, { "ping", 0, 1.5, 0.6 } } }, -- a star falls into the scales
	["chain.weigh"] = { with = { { "hit.metal", 0, 0.8 }, { "chain.scales", 0, 0.9 }, { "bell", 0, 0.7 } } },
	["chain.verdict"] = { with = { { "boom", 0, 0.9 }, { "hit.metal", 0, 0.7 }, { "chain.shards", 0.1 }, { "chain.bell", 0.05, 1, 0.8 } } },
	["chain.close"] = { with = { { "boom.short", 0, 0.8 }, { "hit.metal", 0, 0.6 } } }, -- the dome of glass
	["chain.salvation"] = { with = { { "chain.bell", 0, 0.9 }, { "chain.angel" }, { "bolt.far", 0, 1, 0.7 } } },
	["chain.open"] = { with = { { "whoosh.big", 0, 0.6 }, { "chain.bell" }, { "chain.angel", 0.1, 1, 0.7 } } },
	["chain.summon"] = { with = { { "bolt.far", 0, 0.8 }, { "chain.pull", 0, 0.8 }, { "gather", 0.4 }, { "shimmer", 0.4, 0.8 } } },
	["chain.launch"] = { with = { { "whoosh.big", 0, 0.8 }, { "boom.short", 0, 0.8 } } },
	["chain.comet"] = { with = { { "whoosh.big", 0, 0.8 }, { "rumble", 0, 0.9 } } },
	["chain.crash"] = { with = { { "boom.great", 0, 0.8 }, { "boom.sub", 0, 0.9 }, { "thunder", 0, 0.8 }, { "chain.glass", 0.05 } } },
	["chain.mercy"] = { with = { { "shimmer.fall", 0, 0.9 }, { "bell", 0.2, 0.5 }, { "tinkle", 0.3 }, { "tinkle", 0.45 } } },

	---- The shard golem
	["stone.step"] = { 9114081009, 9114080709, 9114078861, volume = 0.6, pitch = { 0.95, 1.1 }, most = 2 },
	["stone.grind"] = { 9125874628, 9125874341, volume = 0.4, pitch = { 0.8, 0.95 }, most = 1 },
	["stone.smash"] = { 9118612665, 9118614058, volume = 0.85, most = 2 },
	["stone.crack"] = { 9125869504, 9125869495, 9125869138, volume = 0.55, most = 3 },
	["stone.quake"] = { 9114221264, 9114221443, volume = 0.7, most = 1, long = 2.6, with = { { "ice.break" } } },
	["stone.crumble"] = { 9118694335, volume = 0.6, pitch = { 0.9, 1 }, most = 2 },
	["stone.piece"] = { with = { { "stone.step", 0, 1.25, 0.5 } } },
	["stone.knock"] = { with = { { "stone.step", 0, 1.4, 0.35 } } }, -- its fists against each other
	["stone.hurt"] = { with = { { "stone.crack", 0, 0.9 } } },
	["stone.roar"] = { with = { { "rumble", 0, 1.2 }, { "stone.grind", 0, 0.8 } } },
	["stone.swing"] = { with = { { "swing.huge" }, { "stone.grind", 0, 1.2, 0.6 } } },
	["stone.leap"] = { with = { { "whoosh.big", 0, 0.8 } } },
	["stone.gather"] = { with = { { "ice.grow", 0, 0.7 }, { "stone.grind", 0, 0.9 }, { "hum", 0, 0.5 } } },
	["stone.row"] = { with = { { "ice.grow" }, { "stone.crack", 0, 0.8, 0.6 } } }, -- ice breaks out of the ground

	---- The drift shade
	["ghost.cloth"] = { 9113819190, 9113820124, 9113716768, volume = 0.4, pitch = { 0.75, 0.9 }, most = 4, long = 1.2 },
	["ghost.rush"] = { 9119467693, 9119468107, 9119468376, volume = 0.5, at = 0.3, most = 2, long = 0.9 },
	["ghost.claw"] = { 9126013644, 9126013382, 9126012986, volume = 0.55, pitch = { 0.95, 1.1 }, at = 0.05, most = 3 },
	["ghost.breath"] = { 9126213993, 9126214321, volume = 0.45, pitch = 0.8, most = 1 },
	["ghost.mask"] = { 9117654146, 9117654482, 9117654198, volume = 0.4, most = 2 },
	["ghost.cry"] = { 9114463401, 9114463646, volume = 0.35, pitch = 0.9, most = 1 },
	["ghost.hurt"] = { with = { { "ghost.breath", 0, 1.4, 0.7 } } },
	["ghost.raise"] = { with = { { "ghost.cloth", 0, 1.2 } } },
	["ghost.gather"] = { with = { { "ghost.breath" }, { "glow", 0, 0.6 } } }, -- something dark comes out of its heart
	["ghost.throw"] = { with = { { "whoosh", 0, 0.7 } } },
	["ghost.grasp"] = { with = { { "glow", 0, 0.5 }, { "hum", 0, 0.5 } } },
	["ghost.close"] = { with = { { "boom.short", 0, 0.9 }, { "ghost.claw", 0, 0.8 } } },
	["ghost.end"] = { with = { { "burst", 0, 0.7, 0.7 }, { "shimmer.fall", 0, 0.7, 0.6 } } },

	---- Wishes
	["wish.star"] = { with = { { "wish.far" }, { "chimes", 0.1, 0.9 } } },
	["wish.far"] = { 9119470999, 9119471684, volume = 0.35, pitch = 1.3, at = 0.35, most = 1 },
	["wish.turn"] = { with = { { "water.ping", 0.1, 1.3 }, { "glow", 0, 1.3 }, { "ping", 0.02, 1.2, 0.7 } } }, -- the star becomes a drop
	["wish.fall"] = { 9125806038, 9125805781, volume = 0.35, pitch = 1.3, at = 0.82, most = 1 },
	["wish.breath"] = { with = { { "glow", 0, 0.6, 0.8 } } }, -- everything holds its breath before the drop lands
	["wish.prism"] = { with = { { "tinkle", 0.12, 1.4, 0.6 }, { "tinkle", 0.26, 1.7, 0.45 } } }, -- hardly to be heard, and only for the best
	["wish.drop"] = { with = { { "drop" }, { "water.ping", 0.02, 0.6 } } },
	["wish.splash"] = { with = { { "splash", 0, 0.9 }, { "water.ping", 0.05, 0.6, 1.2 } } },
	["wish.rise"] = { with = { { "shimmer" }, { "water.rise", 0, 0.9 } } },
	["wish.good"] = { with = { { "chimes", 0, 1.1 }, { "bell", 0, 1.2, 0.7 } } },
	["wish.best"] = { with = { { "bell.tree", 0.1 }, { "chimes", 0, 1.3 }, { "boom.deep", 0, 1.1, 0.7 }, { "heaven", 0.15, 1.2 } } },
	["wish.sink"] = { with = { { "whoosh.big", 0.1, 0.8, 0.8 } } }, -- the camera falls after the drop
	["wish.dive"] = { 9125337823, 9125337817, volume = 0.5, at = 0.3, most = 1, with = { { "water.rise", 0.2, 1.1 } } },
	["wish.near"] = { with = { { "gather", 0, 0.8 }, { "chimes", 0, 1.2 } } },
	["wish.step"] = { with = { { "swing.heavy", 0, 1, 0.8 }, { "land", 0.12, 1, 0.8 } } }, -- a hero steps out from behind the stripes
	["wish.hero"] = { with = { { "burst", 0, 1.1, 0.7 }, { "chimes", 0.05 } } },
	["wish.meteor"] = { with = { { "whoosh.big", 0.1 }, { "wish.far", 0.1, 0.8 } } },
	["wish.land"] = { with = { { "boom", 0, 0.9 }, { "boom.sub" }, { "chimes", 0.1, 0.8 } } },
	["wish.eyes"] = { with = { { "blade.shine", 0, 0.9 }, { "swing.heavy", 0, 0.9, 0.8 } } },
	["wish.grand"] = { with = { { "boom.deep", 0, 1.2, 0.8 }, { "burst", 0, 1 }, { "bell.tree", 0, 1, 0.9 }, { "heaven", 0, 1.1, 0.7 } } }, -- and then one sees all of them
	["wish.deal"] = { with = { { "ui.slide", 0, 1.1, 1.2 }, { "ui.slide", 0.08, 1.2, 1.2 }, { "ui.slide", 0.16, 1.3, 1.2 } } }, -- the cards fly in
	["wish.card"] = { with = { { "ui.slide", 0, 1.1, 1.2 }, { "click", 0.02, 1.2, 0.7 } } }, -- one of them turns over
	["wish.rare"] = { with = { { "chimes", 0, 1.3, 0.8 }, { "ping", 0, 1.2, 0.8 } } }, -- and there is a hero on it
	["wish.all"] = { with = { { "bell.tree", 0, 1, 0.9 }, { "bell", 0.05, 0.75 }, { "burst", 0, 1, 0.5 } } }, -- the best of them, as the last

	---- The island
	["step.stone"] = { 9114523345, 9114523358, 9114523629, volume = 0.16, pitch = { 1.2, 1.45 }, long = 0.3, near = 14, far = 55 },
	["step.grass"] = { 9120063512, 9120062559, 9120063187, volume = 0.12, pitch = { 1.1, 1.3 }, long = 0.4, near = 14, far = 55 },
	["step.leap"] = { with = { { "cloth", 0, 1.15, 0.7 }, { "leap", 0, 1.1, 0.35 } } },
	["step.land"] = { with = { { "land", 0, 1.1, 0.5 }, { "cloth", 0.03, 0.9, 0.5 } } },
	["hub.hello"] = { with = { { "ui.chime", 0, 1.2, 0.7 }, { "cloth", 0, 1.1, 0.5 } } }, -- somebody waves and says something
	["hub.cranes"] = { 9113444620, 9113444618, 9120769674, volume = 0.3, pitch = { 1.2, 1.35 }, most = 2, near = 14, far = 70, with = { { "paper", 0, 1.2, 0.8 }, { "paper", 0.22, 1.35, 0.6 } } }, -- paper birds take off
	["hub.star"] = { with = { { "ping", 1.15, 1.5, 0.3 }, { "tinkle", 1.25, 1, 0.35 } } }, -- one falls into the fountain, after its way down
	["hub.fountain"] = { 9118034171, 9118034034, volume = 0.28, group = "Ambience", loops = 2, place = Vector3.new(0, 7, 0), near = 16, far = 110 },
	["hub.basin"] = { 9126195782, 9119293570, volume = 0.25, group = "Ambience", loops = 1.6, place = Vector3.new(0, 2, 0), near = 14, far = 90 },
	["hub.wind"] = { 9116431856, 9116432106, volume = 0.12, pitch = 0.8, group = "Ambience", loops = 3 },
	["battle.wind"] = { 9114229142, 9114229167, volume = 0.1, pitch = 0.9, group = "Ambience", loops = 2.5 },

	---- Music
	["music.hub"] = { 1840017736, volume = 1.05, group = "Music", loops = 3, stays = true }, -- Enchanted Kingdom (c)
	["music.battle"] = { 9043598274, volume = 0.8, group = "Music", loops = 2 }, -- Ghost Ship (a)
	["music.night"] = { 1841594242, volume = 0.85, group = "Music", loops = 2 }, -- Lair of the Wizard a
	["music.wish"] = { 9045934037, volume = 0.75, group = "Music", loops = 3, stays = true }, -- The Night Sky
}

-- What is heard all the time, by where the player is.
local scenes = {
	hub = { "music.hub", "hub.fountain", "hub.basin", "hub.wind" },
	battle = { "music.battle", "battle.wind" },
	night = { "music.night", "battle.wind" }, -- as long as the goddess of the night is on the field
	wish = { "music.wish", "hub.basin" },
	quiet = {},
}

-- The echo of a place: how many seconds it takes to die away, and how loud it is in decibels. Out on the island there is none.
local echoes = {
	battle = { seconds = 1.3, level = -20 },
	night = { seconds = 3.4, level = -12 }, -- her sanctuary is a cathedral
	wish = { seconds = 2.6, level = -16 },
}

-- The first words of the names that only some need. They are loaded when one of them comes into a battle; all others are loaded
-- from the start.
local kits = {
	Kai = { "fire" },
	Mira = { "water", "staff" },
	Bram = { "ice" },
	Juno = { "bolt", "post", "spear" },
	Sable = { "shade" },
	Tolly = { "drum", "fire" },
	Orion = { "star" },
	Celeste = { "bow", "moon", "stone", "chain", "shade", "bolt" }, -- and Nocturne
	DriftShade = { "ghost" },
	ShardGolem = { "stone", "ice" },
	ShoreWarden = { "stone", "ice", "water", "bolt.far", "wish.dive", "wish.splash", "chain.pull", "chain.scales" },
	StarlessRegent = { "ghost", "star", "moon.crack", "moon.night", "moon.shatter", "chain.shards", "stone.crack" },
	Wish = { "wish", "water", "star" },
}

return { sounds = sounds, scenes = scenes, echoes = echoes, kits = kits }
