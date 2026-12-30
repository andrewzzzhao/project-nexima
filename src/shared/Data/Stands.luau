--[[
How heroes stand on the stage of the team menu, where one sees them from the front, large and close: all of their weapon is in
the picture, and its broad side is towards the camera. Data.Acts explains the numbers. Every hero can have
  pose     what is different from how they stand in a battle: rows without the seconds
  roll     degrees that the weapon is turned in the hand
  slide    studs that it is pushed through the hand, so that a staff stands on the ground
  fidgets  the small things they do, one after the other. All of them work from the front
  greet    what they show when they have come and when they are glad, if a victory would leave the picture
  acts     acts that only exist here, or what is different here about one of their own: the channels that it brings take the
           place of the usual ones. A cue here can also have comet = { { right, up, front }, … }: a spark flies along these
           places, seen from the hero, for so many seconds (seconds =), and goes out
]]
local SMOKE, BREATH = Color3.fromRGB(150, 132, 196), Color3.fromRGB(226, 226, 248)

return {
	-- The tip of his sword burns like a candle, and he blows it out
	Kai = {
		fidgets = { "candle", "ember" }, greet = "boost", roll = 45,
		pose = { right = { 0.15, -0.3, 0.62, 30 }, blade = { 0.2, 0.66, -0.72 } },
		acts = {
			candle = {
				to = 2.6, face = { { 0.3, "Smirk" }, { 0.8, "Blow" }, { 1.35, "Smirk" }, { 2.4, nil } },
				cues = {
					{ 0.3, burn = "flame", blade = 0.86, size = 0.16, rate = 34, at = "Weapon", nearer = 0.2, till = 1.08 }, { 0.92, sound = "cloth", pitch = 1.7, volume = 0.5 },
					{ 1.1, burst = "wisp", color = SMOKE, count = 4, size = 0.24, at = "Weapon", along = 0.94, nearer = 0.2 }, { 1.24, burst = "wisp", color = SMOKE, count = 3, size = 0.18, at = "Weapon", along = 0.96, nearer = 0.2 },
				},
				hips = { { 0.45, 0.12, -0.14, 0, 30, 0, 4 }, { 0.85, 0.06, -0.08, 0, 26, -4, 2 }, { 1.02, 0.16, -0.18, 0, 34, 5, 5 }, { 1.35, 0.16, -0.18, 0, 34, 5, 5 }, { 2.6 } },
				chest = { { 0.45, 4, 0, 2 }, { 0.85, 0, -10, 0 }, { 1.02, 14, 9, 5 }, { 1.35, 14, 8, 5 }, { 1.8, -10, -5, -4 }, { 2.6 } },
				head = { { 0.45, 34, -10, 4 }, { 0.85, 32, -20, 2 }, { 1.02, 38, -14, 6 }, { 1.35, 38, -15, 6 }, { 1.7, -14, -4, 4 }, { 2.1, -14, -3, 4 }, { 2.6 } },
				right = { { 0.4, 0.4, -0.68, 0.46, 20 }, { 1.4, 0.4, -0.66, 0.46, 20 }, { 2 }, { 2.6 } },
				blade = { { 0.2, 0.34, 0.92, -0.2 }, { 0.42, 0.26, 0.93, 0.24 }, { 1.4, 0.26, 0.93, 0.24 }, { 1.74, 0.34, 0.92, -0.2 }, { 2.05 }, { 2.6 } },
			},
			-- The leap onto the stage and the cut that ends it stay below the upper edge of the picture
			turn = {
				body = { { 0, 0, 0.1, -3.4, 0, 8 }, { 0.18, 0, 0.3, -1.6, 0, 6 }, { 0.34 }, { 1 } },
				right = { { 0, 0.5, 0.1, 0.05, 30 }, { 0.18, 0.5, 0.05, 0.45, 30 }, { 0.36, 0.26, -0.5, 0.62, 20 }, { 0.62, 0.34, -0.3, 0.5, 30 }, { 1 } },
				blade = { { 0, 0.6, 0.3, -0.74 }, { 0.18, 0.74, 0.62, 0.26 }, { 0.36, 0.2, -0.3, 0.93 }, { 0.62, 0.62, 0.66, 0.42 }, { 0.84, 0.3, 0.74, -0.6 }, { 1 } },
			},
		},
	},
	-- He opens his hand, and the hammer spins in it like a top
	Tolly = {
		fidgets = { "balance", "beat" }, greet = "cheers", pose = {},
		acts = {
			balance = {
				to = 3, face = { { 0.2, "Happy" }, { 0.75, "Grin" }, { 2, "Laugh" }, { 2.7, nil } },
				cues = { { 0.6, sound = "swing", pitch = 1.3, volume = 0.35 }, { 0.66, fists = { 1, 0.55 } }, { 1.2, sound = "swing", pitch = 1.5, volume = 0.3 }, { 1.98, fists = { 1, 1 } }, { 2.04, sound = "drum.small", volume = 0.5, burst = "sparkle", count = 4, size = 0.3, at = "Weapon", along = 0.8 } },
				hips = { { 0.4, 0.1, -0.4, 0, 12, 0, 4 }, { 0.72, 0.12, -0.34, 0, 14, -2, 5 }, { 1.1, 0.2, -0.4, 0, 14, 0, 7 }, { 1.5, 0.04, -0.36, 0, 12, 0, 2 }, { 1.95, 0.12, -0.44, 0, 12, 3, 4 }, { 3 } },
				chest = { { 0.4, 8, 2 }, { 0.72, 6, -6, 2 }, { 1.1, 6, -4, 5 }, { 1.5, 6, -4, -3 }, { 1.95, 4, 2 }, { 3 } }, head = { { 0.4, 26, 0 }, { 0.8, 34, -16, 4 }, { 1.5, 34, -18, -4 }, { 1.95, 26, -4 }, { 2.3, -6, -4, -6 }, { 3 } },
				grab = { { 0.15, 0, 1.6 }, { 2.3, 0, 1.6 }, { 2.75 }, { 3 } },
				right = { { 0.4, 0.4, -0.76, 0.4, 20 }, { 0.62, 0.78, -0.62, 0.42, 20 }, { 0.8, 0.8, -0.6, 0.42, 20 }, { 1.1, 0.8, -0.6, 0.42, 20 }, { 1.5, 0.72, -0.6, 0.42, 20 }, { 1.95, 0.72, -0.64, 0.42, 20 }, { 2.4, 0.3, -0.6, 0.5, 26 }, { 3 } },
				blade = { { 0.25, 0.2, 0.96, 0 }, { 0.45, 0.02, 1, 0.02 }, { 1.95, 0.02, 1, 0.02 }, { 2.35, -0.1, 0.9, -0.3 }, { 3 } },
				loose = { { 0.6, 0, 1.5, 3.9, 0.9, 0 }, { 0.7, 1, 1.5, 4.1, 0.9, 40 }, { 1.1, 1, 1.6, 4.1, 0.9, 420 }, { 1.5, 1, 1.42, 4.1, 0.9, 780 }, { 1.86, 1, 1.5, 4, 0.9, 1080 }, { 1.98, 0, 1.5, 3.9, 0.9, 1080 }, { 3, 0, 1.5, 3.9, 0.9, 1080 } },
				left = { { 0.5, 0.5, -0.2, 0.2, 16 }, { 1.1, 0.62, 0, 0.1, 12 }, { 1.5, 0.5, -0.1, 0.2, 14 }, { 2, 0.4, -0.3, 0.3, 20 }, { 2.6 }, { 3 } },
			},
			-- A leap for joy, no higher than the picture, with the drum beside him
			cheers = {
				like = "victory", body = { { 0.2 }, { 0.42, 0, 0.35, 0, 0, -4 }, { 0.62 }, { 1.7 } },
				-- It goes around behind his head, or his face would be hidden
				right = { { 0.16, 0.1, -0.5, 0.5, 24 }, { 0.46, 0.5, -0.1, 0.36, 16 }, { 0.78, 0.44, -0.3, 0.4, 18 }, { 1.12, 0.3, -0.5, 0.48, 22 }, { 1.7, 0.3, -0.5, 0.48, 22 } },
				blade = { { 0.14, -0.2, 0.7, -0.68 }, { 0.3, 0.46, 0.62, -0.63 }, { 0.46, 0.72, 0.68, 0 }, { 0.78, 0.62, 0.78, 0.1 }, { 1.12, 0.6, 0.8, 0.06 }, { 1.7, 0.6, 0.8, 0.06 } },
			},
			-- He comes with the drum behind his shoulder instead of above his head
			turn = {
				right = { { 0, 0.3, -0.5, 0.5, 30 }, { 0.12, 0.26, -0.45, 0.52, 30 }, { 0.22, 0, -0.5, 0.54, 28 }, { 0.3, -0.2, -0.66, 0.5, 24 }, { 0.4, -0.2, -0.7, 0.5, 24 }, { 0.6, -0.2, -0.56, 0.5, 24 }, { 1 } },
				blade = { { 0, 0.62, 0.6, -0.5 }, { 0.12, 0.3, 0.7, -0.64 }, { 0.22, -0.24, 0.72, -0.64 }, { 0.3, -0.57, 0.7, -0.36 }, { 1 } }, grab = { { 0, 0, 1.6 }, { 0.2, 0, 1.6 }, { 0.32, 1, 1.6 }, { 1 } },
			},
		},
	},
	-- A spark flies around her. Her eyes go with it until it comes down on her palm
	Celeste = {
		fidgets = { "follows", "brushHair" }, pose = {},
		acts = {
			follows = {
				to = 3.3, face = { { 0.3, "Open" }, { 1.9, "Happy" }, { 3, nil } },
				cues = {
					{ 0.1, seconds = 2, comet = { { -3.4, 5.2, 0.6 }, { -2.6, 6.8, 1.2 }, { 0, 7.4, 1.6 }, { 2.4, 6.6, 1.6 }, { 2.7, 5, 1.6 }, { 1.35, 4.25, 1.75 } } },
					{ 2.06, burst = "sparkle", count = 6, size = 0.3, at = "RightHand", up = 0.35 }, { 2.08, sound = "bow.note", pitch = 1.4, volume = 0.4 },
				},
				hips = { { 0.5, 0.04, -0.1, -0.05, 26, 0, 2 }, { 1.4, 0.12, -0.12, -0.05, 34, 0, 6 }, { 2.7, 0.12, -0.12, -0.05, 34, 0, 6 }, { 3.3 } },
				chest = { { 0.45, -20, -4, 0 }, { 1.3, -6, -4, -6 }, { 2.7, -8, 0, -5 }, { 3.3 } },
				head = { { 0.35, -42, -8, 4 }, { 0.8, -22, -20, 2 }, { 1.15, 8, -22, 0 }, { 1.5, 34, -12, -4 }, { 1.85, 32, 8, 2 }, { 2.1, 20, 18, 4 }, { 2.7, 18, 16, 6 }, { 3.3 } },
				right = { { 1.3 }, { 1.75, 0.2, -0.32, 0.6, 14, 88, -10 }, { 2.7, 0.2, -0.3, 0.6, 14, 88, -10 }, { 3.3 } },
			},
		},
	},
	-- With both hands on the hilt: a vow, and a tap of the blade on the stone
	Astra = {
		fidgets = { "vow", "taps" }, roll = -43,
		pose = {
			hips = { 0, 0, 0, 0, -1 }, chest = { 0, -3 }, head = { 0, -2 }, right = { -0.28, -0.3, 0.5, 26 }, left = { -0.28, -0.3, 0.5, 26 },
			blade = { 0, -1, 0.02 }, grab = { 1, -0.34 }, leftFoot = { -0.1, 0, 0.1, -12 }, rightFoot = { 0.1, 0, 0.1, 14 },
		},
		acts = {
			vow = {
				to = 2.6, face = { { 0.25, "Closed" }, { 1.5, "Happy" }, { 2.4, nil } }, cues = { { 1.3, sound = "blade.gleam", volume = 0.35, burst = "sparkle", count = 5, size = 0.3, at = "Weapon", along = 0.15 } },
				hips = { { 0.6, 0, -0.1, 0, 0, 3 }, { 1.2, 0, -0.1, 0, 0, 3 }, { 1.6, 0.06, 0, 0, 0, -3, 2 }, { 2.6 } }, chest = { { 0.6, 0, 6 }, { 1.2, 0, 6 }, { 1.6, -4, -10 }, { 2.1, -4, -8 }, { 2.6 } },
				head = { { 0.6, 0, 20 }, { 1.2, 0, 20 }, { 1.6, 8, -10, 4 }, { 2.1, 8, -8, 4 }, { 2.6 } },
			},
			taps = {
				to = 1.9, face = { { 0.2, "Stern" }, { 0.8, "Happy" }, { 1.7, nil } }, cues = { { 0.52, sound = "blade.plant", volume = 0.4, ripple = 5, at = "Weapon" }, { 0.52, burst = "sparkle", count = 6, size = 0.3, at = "Weapon", along = 1 } },
				hips = { { 0.36, 0, 0.02, 0, 0, -3 }, { 0.52, 0, -0.2, 0, 0, 3 }, { 0.9, 0, -0.04, 0, 0, 0 }, { 1.9 } }, chest = { { 0.36, 0, -9 }, { 0.52, 0, 3 }, { 0.9, 4, -5 }, { 1.9 } }, head = { { 0.36, -14, -6 }, { 0.52, -8, 6 }, { 0.9, 12, -4, 4 }, { 1.4, 12, -4, 4 }, { 1.9 } },
				right = { { 0.34, -0.28, 0.02, 0.5, 30 }, { 0.5 }, { 1.9 } }, left = { { 0.34, -0.28, 0.02, 0.5, 30 }, { 0.5 }, { 1.9 } }, blade = { { 0.34 }, { 1.9 } }, grab = { { 0.34 }, { 1.9 } },
			},
		},
	},
	Bram = {
		fidgets = { "breath", "knock" },
		pose = { left = { 0.42, -0.84, 0.12, 8 }, guard = { -0.1, 0, 1 }, right = { -0.34, -0.12, 0.3, 36, -50 } },
	},
	Mira = {
		fidgets = { "stars", "listen" }, roll = -75, slide = 1.75,
		pose = { right = { 0.36, -0.34, 0.5, 20 }, blade = { 0.1, 1, 0.04 }, plant = { 0 }, left = { 0.16, -0.78, 0.3, 14 } },
	},
	Juno = { fidgets = { "goggles", "hop", "taps" }, slide = 1.5, pose = {} },
	Orion = { fidgets = { "offers", "orbit" }, greet = "arrive", pose = {} },
	Sable = {
		fidgets = { "edge", "flick" }, roll = 86,
		pose = { right = { 0.42, -0.74, 0.2, 14 }, blade = { 0.56, -0.74, 0.36 } },
	},
}
