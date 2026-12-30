--[[
How heroes are on the island, where they leave their weapon at home: how each of them stands, what they do while they wait, how
they wave, and how they walk. Data.Acts explains the numbers of the poses. Every hero here has
  gait   how they differ from others while they walk and run (see client.Gait). 1 is usual. lean: how far forward, bounce: how much
         up and down, arms: how far they swing, knees: how high the feet come, wide: how far apart they are, cadence: how
         quick the steps are, shoulders: how much they turn, leap: how far they spread and draw up their legs in the air
  acts   idle is the pose they stand in, with fidgets, what they do in it now and then. wave is for somebody they know. shift says
         how much further than in a battle they put their weight on one leg, soon after how many seconds they are bored, and heel
         how far the heel of the other leg comes up (1 is usual, less for those whose boots have heels already)
  hello  what they say to somebody who comes by
Strolls.places are other ways to spend a day there: those acts take the place of the hero's own. And there is "led", for the hero whom
the player leads and sees from behind: they soon do something, and first they look back at the player.
]]
local Acts = require(script.Parent.Acts)

local Strolls = {}

local HIP, POCKET = { 0, 0.14, -0.6, 0.06, 66, -90, 25 }, { 0, -0.05, -0.86, 0.1, 30, -20 } -- a hand on the hip, and one in a pocket
local BACK = { 0, -0.28, -0.64, -0.36, 40, -60 } -- a hand behind the back

-- A hand goes up beside the head and says hello. wide: how far it swings, out: how far beside the head it is
local function wave(side, wide, out)
	out = out or 0.44
	local near, far = out - 0.07 * wide, out + 0.07 * wide
	return {
		to = 1.9, sway = 0.8, face = { { 0.1, "Happy" }, { 1.8, nil } }, fists = side == "left" and { 0, 0.25 } or { 0.25, 0 },
		[side] = {
			{ 0.26, 0.42, 0.1, 0.42, 26, -50 }, { 0.46, far, 0.42, 0.28, 30, -85, 0, -24 * wide }, { 0.66, near, 0.46, 0.28, 26, -85, 0, 22 * wide },
			{ 0.86, far, 0.42, 0.28, 30, -85, 0, -24 * wide }, { 1.06, near, 0.46, 0.28, 26, -85, 0, 22 * wide }, { 1.28, far, 0.4, 0.3, 30, -80, 0, -16 * wide }, { 1.9 },
		},
	}
end

-- Looks around: over one shoulder, and then over the other one
local LOOK = {
	to = 3.4,
	hips = { { 0.55, 0.08, -0.03, 0, 9, 0, 2 }, { 1.4, 0.09, -0.03, 0, 10, 0, 2 }, { 2, -0.07, -0.03, 0, -9, 0, -2 }, { 2.7, -0.08, -0.03, 0, -10, 0, -2 }, { 3.4 } },
	chest = { { 0.6, 17, -3, 2 }, { 1.4, 19, -3, 2 }, { 2.05, -16, -2, -2 }, { 2.75, -18, -2, -2 }, { 3.4 } },
	head = { { 0.45, 36, -4, 3 }, { 1.4, 40, -2, 3 }, { 1.95, -32, -2, -3 }, { 2.7, -36, 0, -3 }, { 3.4 } },
}

-- Turns around to whoever stands behind them, a foot first, and looks over the right shoulder
local BEHIND = {
	to = 3, face = { { 0.4, "Happy" }, { 2.3, nil } },
	hips = { { 0.5, 0.1, 0, -0.05, 32, 0, 3 }, { 1.9, 0.12, 0, -0.05, 34, 0, 3 }, { 3 } },
	chest = { { 0.6, 34, -4, 4 }, { 1.9, 37, -3, 4 }, { 3 } },
	head = { { 0.55, 108, -4, 4 }, { 1.2, 116, 4, 7 }, { 1.9, 116, -3, 4 }, { 2.5, 14, 2 }, { 3 } },
	rightFoot = { { 0.45, 0.14, 0, -0.3, 48 }, { 2.2, 0.14, 0, -0.3, 48 }, { 2.7 } },
}

local heroes = {}

heroes.Kai = {
	hello = { "Need a guide? I know every ruin out there.", "Something drifted past the docks last night." },
	gait = { arms = 1.05, wide = 1.1, shoulders = 1.1 },
	acts = {
		idle = {
			fidgets = { "spark", "stretch" }, breath = 3, restless = 1.1, fists = { 0.3, 0.5 },
			hips = { { 0, 0.14, -0.02, 0, 14, -1, -4 } }, chest = { { 0, -6, -2, 7 } }, head = { { 0, -4, -1, -2 } }, left = { HIP }, right = { POCKET },
			leftFoot = { { 0, -0.1, 0, 0.3, -16 } }, rightFoot = { { 0, 0.02, 0, -0.06, 14 } },
		},
		-- Tosses a flame, catches it and closes his fist on it
		spark = {
			to = 3, face = { { 0.5, "Smirk" }, { 2.5, nil } }, fists = { 0.3, 0.05 }, cues = { { 0.6, every = 0.16, till = 1.9, burst = "flame", count = 1, size = 0.12, at = "RightHand", up = 0.3 }, { 1.25, burst = "flame", count = 1, size = 0.17, at = "RightHand", up = 0.7 } },
			head = { { 0.6, 14, 16, 4 }, { 1.1, 16, 12, 6 }, { 1.4, 14, -2, 4 }, { 1.8, 14, 12, 4 }, { 2.3, 0, -4 }, { 3 } }, chest = { { 0.6, 6, 2, 4 }, { 2, 6, 2, 4 }, { 3 } },
			right = { { 0.3, 0.26, -0.6, 0.3, 24, 20 }, { 0.65, 0.3, -0.36, 0.5, 14, 84, -10 }, { 1.12, 0.3, -0.44, 0.48, 14, 84, -10 }, { 1.3, 0.3, -0.18, 0.52, 14, 84, -16 }, { 1.75, 0.3, -0.38, 0.5, 14, 84, -10 }, { 2.2, 0.26, -0.56, 0.4, 20, 30 }, { 3 } },
		},
		stretch = {
			to = 2.9, face = { { 0.4, "Closed" }, { 1.9, nil } }, fists = { 0.6, 0.6 },
			hips = { { 0.7, 0.05, 0, 0.08, 4, -4 }, { 1.6, 0.05, 0, 0.08, 4, -5 }, { 2.9 } }, chest = { { 0.7, 0, -11 }, { 1.2, 0, -14, 6 }, { 1.7, 0, -13, -5 }, { 2.9 } }, head = { { 0.7, 0, -12 }, { 1.5, 0, -16, 4 }, { 2.1, 0, 5 }, { 2.9 } },
			left = { { 0.35, 0.5, 0.1, 0.5, 30 }, { 0.75, 0.12, 0.86, 0.1, 36 }, { 1.65, 0.08, 0.9, 0.06, 36 }, { 2.1, 0.7, 0.2, 0.15, 30 }, { 2.9 } },
			right = { { 0.35, 0.5, 0.1, 0.5, 30 }, { 0.75, 0.12, 0.84, 0.12, 36 }, { 1.65, 0.08, 0.88, 0.08, 36 }, { 2.05, 0.7, 0.2, 0.15, 30 }, { 2.9 } },
		},
		wave = wave("right", 0.8),
	},
}

heroes.Juno = {
	hello = { "No letter for you today. Sorry!", "I outran a storm this morning. Twice." },
	gait = { lean = 1.3, bounce = 1.2, arms = 1.1, knees = 1.15, wide = 0.9, cadence = 1.07, shoulders = 1.1, leap = 1.1 },
	acts = {
		idle = {
			fidgets = { "goggles", "hop" }, breath = 2.5, restless = 1.6, fists = { 0.3, 0.3 },
			hips = { { 0, -0.1, -0.02, 0, -10, 1, 4 } }, chest = { { 0, 6, -5, -6 } }, head = { { 0, 4, -3, 4 } }, left = { HIP }, right = { HIP },
			leftFoot = { { 0, -0.02, 0, -0.06, -16 } }, rightFoot = { { 0, 0.16, 0, 0.24, 18 } },
		},
		-- Sets her goggles right
		goggles = {
			to = 2.4, face = { { 0.4, "Smirk" }, { 2.2, nil } }, fists = { 0.45, 0.3 },
			hips = { { 0.6, -0.04, -0.05, 0, -6, 1, 2 }, { 1.6, -0.04, -0.05, 0, -6, 1, 2 }, { 2.4 } }, head = { { 0.55, 4, 12, -4 }, { 1.2, 4, 10, 6 }, { 1.6, 2, -8, 2 }, { 2.4 } },
			left = { { 0.25, 0.2, -0.1, 0.4, 40 }, { 0.6, -0.12, 0.5, 0.26, 50, 20 }, { 0.9, -0.08, 0.52, 0.26, 50, 20 }, { 1.2, -0.12, 0.5, 0.26, 50, 20 }, { 1.6, 0.2, 0.1, 0.4, 40 }, { 2.4 } },
		},
		-- Bounces on her toes: is there really nothing to deliver?
		hop = {
			to = 2.4, face = { { 0.2, "Happy" }, { 2.2, nil } }, cues = { { 0.6, burst = "bolt", count = 1, size = 0.4, up = 0.3 }, { 1.44, burst = "bolt", count = 1, size = 0.4, up = 0.3 } },
			body = { { 0.3 }, { 0.42, 0, 0.3 }, { 0.6 }, { 0.72 }, { 0.84, 0, 0.3 }, { 1.02 }, { 1.14 }, { 1.28, 0, 0.45 }, { 1.44 }, { 2.4 } },
			hips = { { 0.28, 0, -0.32, 0, 0, 4 }, { 0.42, 0, 0, 0, 4 }, { 0.62, 0, -0.32, 0, 0, 4 }, { 0.84, 0, 0, 0, -4 }, { 1.06, 0, -0.36, 0, 0, 5 }, { 1.28, 0, 0, 0, 0 }, { 1.5, 0, -0.4, 0, -6, 5 }, { 2.4 } },
			chest = { { 0.3, 0, 3 }, { 1.5, 0, 4 }, { 2.4 } }, head = { { 0.4, 18, 0, 4 }, { 1, -18, 0, 4 }, { 1.5, 0, 0, 4 }, { 2.4 } },
			left = { { 0.4, 0.3, -0.5, 0.35, 30 }, { 0.62, 0.3, -0.62, 0.2, 30 }, { 0.84, 0.3, -0.5, 0.35, 30 }, { 1.06, 0.3, -0.62, 0.2, 30 }, { 1.28, 0.4, -0.4, 0.35, 30 }, { 1.5, 0.3, -0.6, 0.2, 30 }, { 2.4 } },
			right = { { 0.4, 0.3, -0.54, 0.32, 30 }, { 0.62, 0.3, -0.64, 0.18, 30 }, { 0.84, 0.3, -0.54, 0.32, 30 }, { 1.06, 0.3, -0.64, 0.18, 30 }, { 1.28, 0.4, -0.42, 0.33, 30 }, { 1.5, 0.3, -0.62, 0.18, 30 }, { 2.4 } },
			leftFoot = { { 0.25, 0, 0, 0.1, -10, 16 }, { 1.6, 0, 0, 0.1, -10, 16 }, { 2.2 } }, rightFoot = { { 0.25, 0.1, 0, -0.05, 10, 16 }, { 1.6, 0.1, 0, -0.05, 10, 16 }, { 2.2 } },
		},
		-- Behind her counter: look there! She points past herself, and at whoever stands before her
		offer = {
			to = 2.4, sway = 0.8, face = { { 0.05, "Happy" }, { 1.35, "Grin" }, { 2.3, nil } }, fists = { 2, 0.3 },
			hips = { { 0.35, -0.12, -0.04, 0, -16, 0, -4 }, { 1.2, -0.12, -0.04, 0, -16, 0, -4 }, { 1.5, -0.04, -0.08, 0, -8, 3, 2 }, { 2.4 } },
			chest = { { 0.35, -8, -3, -4 }, { 1.2, -8, -3, -4 }, { 1.5, 4, 4, 3 }, { 2.4 } }, head = { { 0.35, -34, 4, -4 }, { 1, -34, 4, -4 }, { 1.4, 8, 2, 8 }, { 2, 8, 0, 8 }, { 2.4 } },
			left = {
				{ 0.18, 0.16, -0.26, 0.42, 30 }, { 0.4, 0.27, 0.18, 0.5, 34 }, { 0.62, 0.19, 0.18, 0.48, 38 }, { 0.82, 0.29, 0.2, 0.5, 34 }, { 1.04, 0.21, 0.18, 0.48, 38 }, { 1.24, 0.29, 0.18, 0.48, 34 },
				{ 1.8, 0.2, -0.5, 0.2, 40 }, { 2.4 },
			},
		},
		wave = wave("right", 0.9, 0.4),
	},
}

heroes.Sable = {
	hello = { "You again. Ready for a duel?", "This is my lamp. I won it in a duel." },
	gait = { lean = 1.35, bounce = 0.6, arms = 0.75, knees = 0.85, wide = 0.8, shoulders = 0.8 },
	acts = {
		idle = {
			fidgets = { "ponder", "glove" }, breath = 4.2, restless = 0.75, fists = { 0.5, 0.24 },
			hips = { { 0, -0.14, -0.06, 0, 26, -2, 4 } }, chest = { { 0, -12, -2, -7 } }, head = { { 0, -4, 5, 2 } }, left = { POCKET }, right = { { 0, 0.2, -0.94, 0.05, 8 } },
			leftFoot = { { 0, 0, 0, -0.06, -8 } }, rightFoot = { { 0, 0.16, 0, 0.28, 36 } },
		},
		-- A hand at his chin: is there anybody here worth a duel?
		ponder = {
			to = 3.6, face = { { 0.6, "Calm" }, { 3.2, nil } }, fists = { 0.5, 0.45 },
			head = { { 0.7, -8, 8, 4 }, { 1.5, -26, 4, 4 }, { 2.4, 18, 2, 2 }, { 3.6 } }, chest = { { 0.8, -14, 1, -4 }, { 2.6, -8, 1, -4 }, { 3.6 } },
			right = { { 0.4, 0.2, -0.4, 0.42, 30, -20 }, { 0.8, -0.26, -0.04, 0.4, 34, -60, 10 }, { 2.6, -0.26, -0.04, 0.4, 34, -60, 10 }, { 3, 0.2, -0.5, 0.36, 26 }, { 3.6 } },
		},
		-- Pulls his glove tight
		glove = {
			to = 2.6, fists = { 0.7, 0.1 },
			head = { { 0.5, 2, 18, 2 }, { 1.6, 2, 16, 2 }, { 2, 0, 2 }, { 2.6 } }, chest = { { 0.5, 2, 3 }, { 1.7, 2, 3 }, { 2.6 } },
			left = { { 0.3, 0.2, -0.5, 0.3, 26 }, { 0.6, -0.26, -0.3, 0.5, 26, -40 }, { 0.9, -0.12, -0.34, 0.46, 30, -40 }, { 1.15, -0.26, -0.3, 0.5, 26, -40 }, { 1.45, -0.1, -0.34, 0.46, 30, -40 }, { 1.9, 0.2, -0.6, 0.2, 26 }, { 2.6 } },
			right = { { 0.55, -0.2, -0.28, 0.54, 22, -70 }, { 1.6, -0.2, -0.26, 0.54, 22, -70 }, { 2.6 } },
		},
		wave = wave("right", 0.4),
	},
}

heroes.Astra = {
	hello = { "At ease. I'm only counting stars.", "My fleet would have liked this harbor." },
	gait = { lean = 0.6, bounce = 0.8, arms = 0.8, knees = 0.45, wide = 0.85, shoulders = 0.8, leap = 0.5 },
	acts = {
		idle = {
			fidgets = { "horizon", "hair" }, breath = 3.8, restless = 0.7, fists = { 0.4, 0.4 },
			hips = { { 0, 0.05, 0, 0, 8, -2, -2 } }, chest = { { 0, -4, -5, 3 } }, head = { { 0, -3, -2 } }, left = { BACK }, right = { BACK },
			leftFoot = { { 0, -0.02, 0, 0.12, -10 } }, rightFoot = { { 0, 0.04, 0, -0.06, 14 } },
		},
		-- Shades her eyes and looks for the ships of a fleet that isn't there any more
		horizon = {
			to = 3.6, face = { { 0.5, "Calm" }, { 3.2, nil } }, fists = { 0.4, 0.05 },
			hips = { { 0.7, 0.08, 0, 0.06, 0, 1, -2 }, { 2.6, 0.08, 0, 0.06, 10, 1, -2 }, { 3.6 } }, head = { { 0.7, -24, -4 }, { 2.5, 26, -5 }, { 3.6 } }, chest = { { 0.7, -8, -2 }, { 2.5, 8, -2 }, { 3.6 } },
			right = { { 0.35, 0.4, 0, 0.44, 40, -40 }, { 0.75, -0.14, 0.47, 0.3, 56, -80, 10 }, { 2.7, -0.14, 0.47, 0.3, 56, -80, 10 }, { 3.05, 0.4, -0.3, 0.3, 30, -20 }, { 3.6 } },
		},
		-- Puts her long hair back
		hair = {
			to = 2.6, face = { { 0.3, "Calm" }, { 2.3, nil } }, fists = { 0.1, 0.4 },
			hips = { { 0.5, 0.04, 0, 0, 4, -1, -1 }, { 1.7, 0.04, 0, 0, 4, -1, -1 }, { 2.6 } }, chest = { { 0.5, 0, -3, 4 }, { 1.7, -2, -3, 2 }, { 2.6 } },
			head = { { 0.5, 12, 4, 10 }, { 1.1, 16, 4, 12 }, { 1.4, -10, -6, -4 }, { 1.9, -4, -2 }, { 2.6 } },
			left = { { 0.35, 0.3, -0.3, 0.42, 40, -30 }, { 0.75, 0.12, 0.2, 0.32, 54, 10, 30 }, { 1.1, 0.16, 0.18, 0.2, 60, 10, 20 }, { 1.45, 0.7, 0.1, -0.05, 36, 40, -20 }, { 1.9, 0.62, -0.45, 0.05, 40 }, { 2.6 } },
		},
		wave = wave("right", 0.5),
	},
}

heroes.Mira = {
	hello = { "Drop a wish in. I'll listen for it.", "Somebody wished for rain today. I said no." },
	gait = { lean = 0.75, arms = 0.65, knees = 0.6, wide = 0.75, cadence = 1.08, shoulders = 0.8, leap = 0.45 },
	acts = {
		idle = {
			fidgets = { "listen", "wish" }, breath = 3.8, restless = 0.8, heel = 0.2, fists = { 0.35, 0.35 },
			hips = { { 0, 0.07, -0.05, 0, -6, 0, -3 } }, chest = { { 0, 2, 1, 5 } }, head = { { 0, 2, 3, 5 } }, shift = 0.9,
			left = { { 0, -0.34, -0.52, 0.3, 14, -60 } }, right = { { 0, -0.3, -0.48, 0.34, 14, -60 } },
			leftFoot = { { 0, -0.2, 0, 0.08, -24 } }, rightFoot = { { 0, 0.2, 0, -0.04, 26 } },
		},
		-- A hand at her ear: another wish has fallen into the water
		listen = {
			to = 3, face = { { 0.5, "Closed" }, { 2.3, "Happy" }, { 2.9, nil } }, fists = { 0.1, 0.35 }, cues = { { 1.1, burst = "sparkle", count = 3, size = 0.28, at = "LeftHand", up = 0.3 } },
			hips = { { 0.7, -0.05, -0.05, 0, 4, 1, 3 }, { 2.2, -0.05, -0.05, 0, 4, 1, 3 }, { 3 } }, chest = { { 0.7, 2, 2, -4 }, { 2.2, 2, 2, -4 }, { 3 } }, head = { { 0.7, 14, 8, -12 }, { 1.7, 16, 10, -14 }, { 2.2, 2, -4, 2 }, { 3 } },
			left = { { 0.35, 0.2, -0.2, 0.4, 20 }, { 0.75, 0.1, 0.36, 0.06, 35 }, { 2, 0.1, 0.36, 0.06, 35 }, { 2.4, 0.1, -0.4, 0.4, 20 }, { 3 } },
		},
		-- Holds a little light in both hands and lets it go
		wish = {
			to = 3.4, face = { { 0.4, "Happy" }, { 3, nil } }, fists = { 0.05, 0.05 }, cues = { { 0.7, every = 0.2, till = 1.7, burst = "sparkle", count = 1, size = 0.22, at = "RightHand", up = 0.4 }, { 1.95, burst = "sparkle", count = 7, size = 0.3, at = "RightHand", up = 0.7 } },
			hips = { { 0.7, 0.03, -0.06, 0, 0, 2 }, { 1.7, 0.03, -0.08, 0, 0, 3 }, { 2, 0.03, -0.03, 0, 0, -3 }, { 3.4 } }, chest = { { 0.7, 0, 5 }, { 1.7, 0, 6 }, { 2, 0, -8 }, { 2.7, 0, -7 }, { 3.4 } }, head = { { 0.7, 0, 22 }, { 1.7, 0, 24 }, { 2.05, 0, -18 }, { 2.8, 0, -20, 4 }, { 3.4 } },
			left = { { 0.6, -0.26, -0.42, 0.46, 10, 80 }, { 1.7, -0.26, -0.44, 0.44, 10, 80 }, { 1.98, 0.1, 0.12, 0.6, 14, 80 }, { 2.7, 0.24, 0.1, 0.56, 14, 70 }, { 3.4 } },
			right = { { 0.6, -0.26, -0.42, 0.46, 10, 80 }, { 1.7, -0.26, -0.44, 0.44, 10, 80 }, { 1.98, 0.1, 0.12, 0.6, 14, 80 }, { 2.7, 0.24, 0.1, 0.56, 14, 70 }, { 3.4 } },
		},
		-- Throws a coin over her shoulder into the fountain, and listens for it
		toss = {
			to = 2.6, sway = 0.8, face = { { 0.2, "Closed" }, { 1.3, "Happy" }, { 2.5, nil } }, fists = { 0.35, 0.5 },
			hips = { { 0.35, 0.05, -0.1, 0, -8, 3, -2 }, { 0.62, 0.05, -0.04, 0, 6, -4, -2 }, { 1.4, 0.05, -0.04, 0, 8, -2, -3 }, { 2.6 } }, chest = { { 0.35, -8, 5, 3 }, { 0.62, 10, -8, 3 }, { 1.4, 12, -3, 3 }, { 2.6 } }, head = { { 0.35, 4, 8, 3 }, { 0.62, -4, -10, 3 }, { 1.2, 38, 2, 8 }, { 1.9, 38, 4, 8 }, { 2.6 } },
			right = { { 0.35, 0.16, -0.5, 0.44, 24, 30 }, { 0.6, 0.36, 0.5, 0.12, 34, 20 }, { 0.9, 0.34, 0.4, 0, 36, 10 }, { 1.4, 0.26, -0.4, 0.3, 24, 0 }, { 2.6 } },
		},
		wave = wave("right", 0.7),
	},
}

heroes.Tolly = {
	hello = { "Listen! The fountain keeps the beat.", "One day this whole plaza will dance." },
	gait = { lean = 0.9, bounce = 1.45, arms = 1.15, knees = 1.15, wide = 1.15, shoulders = 1.25 },
	acts = {
		idle = {
			fidgets = { "groove", "drum" }, breath = 2.7, restless = 1.5, fists = { 0.4, 0.3 },
			hips = { { 0, 0.12, -0.02, 0, -12, -1, -5 } }, chest = { { 0, 6, -4, 8 } }, head = { { 0, 4, -2, -5 } }, left = { POCKET }, right = { HIP },
			leftFoot = { { 0, -0.14, 0, 0.2, -22 } }, rightFoot = { { 0, 0.08, 0, 0, 16 } },
		},
		-- A song is stuck in his head
		groove = {
			to = 3.36, beat = 0.56, face = { { 0, "Happy" }, { 3.2, nil } }, fists = { 0.7, 0.7 }, cues = { { 0.56, burst = "sparkle", count = 1, size = 0.3, at = "Head", up = 0.9 }, { 1.68, burst = "sparkle", count = 1, size = 0.3, at = "Head", up = 0.9 }, { 2.8, burst = "sparkle", count = 1, size = 0.3, at = "Head", up = 0.9 } },
			chest = { { 0.28, -8, 0, 6 }, { 0.84, 8, 0, -6 }, { 1.4, -8, 0, 6 }, { 1.96, 8, 0, -6 }, { 2.52, -8, 0, 6 }, { 3.36 } },
			left = { { 0.28, 0.3, -0.36, 0.42, 30 }, { 0.84, 0.3, -0.5, 0.3, 30 }, { 1.4, 0.3, -0.36, 0.42, 30 }, { 1.96, 0.3, -0.5, 0.3, 30 }, { 2.52, 0.3, -0.36, 0.42, 30 }, { 3.36 } },
			right = { { 0.28, 0.3, -0.5, 0.3, 30 }, { 0.84, 0.3, -0.36, 0.42, 30 }, { 1.4, 0.3, -0.5, 0.3, 30 }, { 1.96, 0.3, -0.36, 0.42, 30 }, { 2.52, 0.3, -0.5, 0.3, 30 }, { 3.36 } },
		},
		-- Plays a roll on a drum that nobody else sees
		drum = {
			to = 3, face = { { 0.2, "Closed" }, { 2.2, "Laugh" }, { 2.9, nil } }, fists = { 0.8, 0.8 },
			hips = { { 0.4, 0, -0.26, 0, 0, 6 }, { 2.1, 0, -0.26, 0, 0, 6 }, { 2.3, 0, 0, 0, 0, -4 }, { 3 } }, chest = { { 0.4, 0, 8 }, { 2.1, 0, 8 }, { 2.3, 0, -10 }, { 3 } }, head = { { 0.4, 0, 12 }, { 2.1, 0, 12 }, { 2.32, 0, -10 }, { 3 } },
			left = { { 0.4, 0, -0.2, 0.56, 24, -70 }, { 0.6, 0, -0.42, 0.56, 24, -70 }, { 0.8, 0, -0.2, 0.56, 24, -70 }, { 1, 0, -0.42, 0.56, 24, -70 }, { 1.2, 0, -0.2, 0.56, 24, -70 }, { 1.4, 0, -0.42, 0.56, 24, -70 }, { 1.6, 0, -0.2, 0.56, 24, -70 }, { 1.8, 0, -0.42, 0.56, 24, -70 }, { 2.3, 0.4, 0.7, 0.2, 24 }, { 3 } },
			right = { { 0.5, 0, -0.2, 0.56, 24, -70 }, { 0.7, 0, -0.42, 0.56, 24, -70 }, { 0.9, 0, -0.2, 0.56, 24, -70 }, { 1.1, 0, -0.42, 0.56, 24, -70 }, { 1.3, 0, -0.2, 0.56, 24, -70 }, { 1.5, 0, -0.42, 0.56, 24, -70 }, { 1.7, 0, -0.2, 0.56, 24, -70 }, { 1.9, 0, -0.42, 0.56, 24, -70 }, { 2.3, 0.4, 0.7, 0.2, 24 }, { 3 } },
		},
		wave = wave("left", 1.3),
	},
}

heroes.Bram = {
	hello = { "The gate is safe. Go on.", "I stand here until nobody needs me to." },
	gait = { bounce = 1.15, arms = 0.9, knees = 0.7, wide = 1.5, cadence = 0.92, shoulders = 1.35 },
	acts = {
		idle = {
			fidgets = { "breath", "shrug" }, breath = 4.4, restless = 0.75, fists = { 0.55, 0.55 },
			hips = { { 0, 0.05, -0.1, 0, 6, 1, -2 } }, chest = { { 0, -3, 0, 3 } }, head = { { 0, -3, 2 } }, left = { { 0, 0.36, -0.86, 0.06, 18 } }, right = { { 0, 0.34, -0.88, 0.04, 16 } },
			leftFoot = { { 0, -0.14, 0, 0.12, -16 } }, rightFoot = { { 0, 0.14, 0, -0.06, 18 } },
		},
		-- A deep breath, white in the cold around him
		breath = {
			to = 3, face = { { 0.4, "Calm" }, { 2.8, nil } }, cues = { { 1.45, burst = "puff", color = Color3.fromRGB(226, 240, 255), count = 3, size = 0.3, at = "Head", up = -0.2, front = 0.8 } },
			hips = { { 1, 0.05, -0.04, 0, 6, -1 }, { 1.8, 0.05, -0.16, 0, 8, 3 }, { 3 } }, chest = { { 1, -4, -7 }, { 1.8, -4, 5 }, { 3 } }, head = { { 1, 10, -8 }, { 1.8, 14, 2 }, { 2.4, 12, 0 }, { 3 } },
			left = { { 1, 0.42, -0.82, 0.04, 22 }, { 1.8, 0.34, -0.88, 0.08, 16 }, { 3 } }, right = { { 1, 0.42, -0.82, 0.02, 22 }, { 1.8, 0.34, -0.88, 0.06, 16 }, { 3 } },
		},
		-- Rolls his shoulders: a post is a post
		shrug = {
			to = 2.8, head = { { 0.5, 0, 6, 10 }, { 1.1, 0, 4, -10 }, { 1.7, 4, -2 }, { 2.8 } }, chest = { { 0.5, 8, 2, 5 }, { 1.1, -8, 2, -5 }, { 1.7, 0, -6 }, { 2.8 } },
			left = { { 0.5, 0.4, -0.7, 0.2, 30 }, { 1.1, 0.44, -0.74, -0.18, 26 }, { 1.7, 0.4, -0.84, 0, 20 }, { 2.8 } }, right = { { 0.5, 0.44, -0.74, -0.18, 26 }, { 1.1, 0.4, -0.7, 0.2, 30 }, { 1.7, 0.4, -0.84, 0, 20 }, { 2.8 } },
		},
		wave = wave("right", 0.6),
	},
}

heroes.Orion = {
	hello = { "The ground has flowers. Nobody told me.", "That star up there used to bow to me." },
	gait = { lean = 0.45, bounce = 0.7, arms = 0.6, knees = 0.45, cadence = 0.95, shoulders = 0.7 },
	acts = {
		idle = {
			fidgets = { "stars", "grasp" }, breath = 5, restless = 0.7, fists = { 0.2, 0.4 },
			hips = { { 0, 0.04, 0, 0, -10, -2, -1 } }, chest = { { 0, 4, -4, 2 } }, head = { { 0, 4, -1 } }, left = { { 0, -0.24, -0.54, 0.36, 18, -40 } }, right = { BACK },
			leftFoot = { { 0, 0, 0, 0.14, -12 } }, rightFoot = { { 0, 0.05, 0, -0.02, 14 } },
		},
		-- Lifts a hand, and small stars follow it as they once did
		stars = {
			to = 3.6, face = { { 0.5, "Calm" }, { 3.2, nil } }, fists = { 0.05, 0.4 }, cues = { { 0.8, every = 0.16, till = 2.3, burst = "sparkle", count = 1, size = 0.26, at = "LeftHand", up = 0.5 } },
			hips = { { 0.7, 0.02, 0, 0, -4, -3 }, { 2.4, 0.02, 0, 0, -4, -3 }, { 3.6 } }, chest = { { 0.7, 0, -7 }, { 2.4, 6, -7 }, { 3.6 } }, head = { { 0.7, -10, 0 }, { 1.4, -14, -14 }, { 2.4, 10, -16 }, { 3.6 } },
			left = { { 0.6, 0.2, -0.3, 0.5, 14, 70 }, { 1.4, 0.42, 0.1, 0.56, 14, 80 }, { 2.4, -0.1, 0.16, 0.66, 14, 80 }, { 2.9, 0, -0.3, 0.5, 16, 20 }, { 3.6 } },
		},
		-- Looks at his empty hand, and closes it
		grasp = {
			to = 3, face = { { 0.5, "Calm" }, { 2.6, nil } }, fists = { 0.12, 0.4 },
			hips = { { 0.7, 0, 0, 0, -4, -1 }, { 2.2, 0, 0, 0, -4, -1 }, { 3 } }, head = { { 0.7, -14, 20, -4 }, { 1.9, -14, 18, -4 }, { 2.3, -4, 0 }, { 3 } },
			left = { { 0.7, 0.06, -0.36, 0.5, 14, 84, -10 }, { 1.9, 0.06, -0.34, 0.5, 14, 84, -10 }, { 2.4, -0.1, -0.5, 0.4, 18 }, { 3 } },
		},
		wave = wave("left", 0.4),
	},
}

heroes.Celeste = {
	hello = { "It never blinks, that star. I checked.", "Shh. I'm choosing my next wish." },
	gait = { lean = 0.8, bounce = 1.1, arms = 0.75, wide = 0.75, cadence = 1.04, shoulders = 0.85, leap = 0.45 },
	acts = {
		idle = {
			fidgets = { "petal", "brushHair" }, breath = 3.4,
			hips = { { 0, 0.12, -0.02, 0, 14, 0, -4 } }, chest = { { 0, -8, -3, 6 } }, head = { { 0, 4, -2, -6 } }, left = { BACK }, right = { BACK },
			leftFoot = { { 0, 0.04, 0, 0.3, -4, 6 } }, rightFoot = { { 0, 0, 0, -0.08, 18 } },
		},
		-- Catches a petal, and lets it fly on
		petal = {
			to = 3.4, face = { { 0, nil }, { 1.5, "Happy" }, { 2.6, nil } }, cues = { { 2.45, burst = "petal", count = 3, at = "RightHand", up = 0.3 } },
			hips = { { 0.6, 0.08, -0.02, 0, 6, 0, -3 }, { 2.4, 0.08, -0.02, 0, 6, 0, -3 }, { 3.4 } }, chest = { { 0.6, -4, -5, 3 }, { 1.4, -4, 2, 3 }, { 2.4, -4, 0, 3 }, { 3.4 } }, head = { { 0.6, 6, -20 }, { 0.95, 8, -14, 2 }, { 1.4, 10, 18, 6 }, { 2.2, 10, 16, 8 }, { 2.5, 0, -8 }, { 3.4 } },
			right = { { 0.3, 0.24, -0.5, 0.3, 20, 30 }, { 0.65, 0.2, -0.05, 0.72, 10, 80, -10 }, { 1.4, 0.18, -0.2, 0.62, 10, 90, -20 }, { 2.2, 0.18, -0.2, 0.6, 10, 90, -20 }, { 2.5, 0.22, 0.02, 0.76, 10, 80, 10 }, { 2.95, 0.3, -0.6, 0.2, 20, 20 }, { 3.4 } },
		},
		-- Puts her hair back over her shoulder
		brushHair = {
			to = 2.7, hips = { { 0.5, 0.1, -0.02, 0, 8, 0, -4 }, { 1.9, 0.08, -0.04, 0, 10, 0, -3 }, { 2.7 } }, chest = { { 0.5, -4, -3, 5 }, { 1.9, -6, -3, 5 }, { 2.7 } }, head = { { 0.6, -14, 4, -14 }, { 1.2, -18, 4, -16 }, { 1.5, 8, -4, 4 }, { 1.9, 4, 0, 0 }, { 2.7 } },
			right = { { 0.35, 0.3, -0.35, 0.45, 40, -40 }, { 0.75, 0.14, 0.22, 0.4, 50, 10, 30 }, { 1.15, 0.16, 0.2, 0.32, 60, 10, 20 }, { 1.5, 0.62, 0.12, 0.12, 40, 40, -20 }, { 1.9, 0.62, -0.4, 0.1, 40 }, { 2.7 } },
		},
		wave = wave("right", 1),
	},
}

---- Other ways to spend a day on the island

-- Two feet that hang down and swing, one of them while the other one is back
local function dangle(side, late)
	local rows = {}
	for i = 1, 4 do
		local forward = (i + late) % 2 == 0
		rows[i] = { i * 0.62, side * 0.05, forward and 1.58 or 1.36, forward and 0.74 or -0.05, side * 6, forward and -8 or 24 }
	end
	return rows
end

-- When which hand comes down on the drum
local taps = {}
for i, tap in { { 0.28, "Right" }, { 0.56, "Left" }, { 0.8, "Right" }, { 0.98, "Right" }, { 1.12, "Left" }, { 1.96, "Right" }, { 2.24, "Left" }, { 2.48, "Right" }, { 2.66, "Right" }, { 2.8, "Left" } } do
	taps[i] = { tap[1], burst = "sparkle", color = Color3.fromRGB(255, 196, 96), count = 2, size = 0.3, at = tap[2] .. "Hand", up = 0.1 }
end

Strolls.places = {
	-- Sits on the rim of the fountain, which is as high as their hips. The spot is right outside of it
	rim = {
		idle = {
			breath = 3.4, fists = { 0.1, 0.1 }, shift = false,
			hips = { { 0, 0, -0.04, -1.1, 0, -5 } }, chest = { { 0, 0, 8 } }, head = { { 0, 0, 2 } }, left = { { 0, 0.26, -1.02, -0.12, 14, 0, -66 } }, right = { { 0, 0.26, -1.02, -0.12, 14, 0, -66 } },
			leftFoot = { { 0, -0.05, 1.36, -0.05, -6, 24 } }, rightFoot = { { 0, 0.05, 1.58, 0.74, 6, -8 } },
		},
		dangle = { to = 2.48, sway = 0.7, leftFoot = dangle(-1, 1), rightFoot = dangle(1, 0) },
	},
	-- Leans with the back at a lamp, a foot against it
	lamp = {
		idle = {
			fidgets = { "coin" }, breath = 4, restless = 0.6, fists = { 0.4, 0.3 }, shift = false,
			hips = { { 0, 0, -0.16, -0.55, 0, -9 } }, chest = { { 0, 0, 5 } }, head = { { 0, -8, 9, 3 } }, left = { POCKET }, right = { { 0, 0.16, -0.92, 0.1, 10 } },
			leftFoot = { { 0, 0, 0, 0.12, -6 } }, rightFoot = { { 0, 0, 0.9, -0.62, 8, 40 } },
		},
		-- Lets a little star jump over his hand
		coin = {
			to = 2.8, fists = { 0.4, 0.1 }, cues = { { 0.7, burst = "sparkle", count = 1, size = 0.3, at = "RightHand", up = 0.3 }, { 1.15, burst = "sparkle", count = 3, size = 0.26, at = "RightHand", up = 1.1 }, { 1.6, burst = "sparkle", count = 1, size = 0.3, at = "RightHand", up = 0.3 } },
			head = { { 0.6, 14, 18, 2 }, { 1.15, 14, 2, 2 }, { 1.6, 14, 16, 2 }, { 2.8 } },
			right = { { 0.5, 0.1, -0.4, 0.46, 14, 80, -10 }, { 0.98, 0.1, -0.46, 0.44, 14, 80, -10 }, { 1.12, 0.1, -0.26, 0.5, 14, 80, -10 }, { 1.7, 0.1, -0.42, 0.46, 14, 80, -10 }, { 2.8 } },
		},
	},
	-- Looks up at the star above the fountain. The hands do what they always do
	star = {
		idle = {
			breath = 3.8, restless = 0.5,
			hips = { { 0, 0.05, -0.02, 0.04, 0, -2, -2 } }, chest = { { 0, 0, -8, 3 } }, head = { { 0, 0, -26, 4 } },
			leftFoot = { { 0, 0.03, 0, 0.12, -6 } }, rightFoot = { { 0, 0, 0, -0.06, 12 } },
		},
	},
	-- Stands behind his drum, which is on the floor in front of him, and plays with flat hands
	drum = {
		idle = {
			breath = 2.7, restless = 1.2, fists = { 0.1, 0.1 }, shift = false,
			hips = { { 0, 0, -0.14, -0.05, 0, 5 } }, chest = { { 0, 0, 7 } }, head = { { 0, 0, 4 } }, left = { { 0, 0.02, -0.3, 0.58, 24, -60 } }, right = { { 0, 0.02, -0.3, 0.58, 24, -60 } },
			leftFoot = { { 0, -0.16, 0, 0.04, -18 } }, rightFoot = { { 0, 0.16, 0, -0.04, 18 } },
		},
		-- Right, left, right right left: a small spark jumps up at every beat
		tap = {
			to = 3.36, beat = 0.56, sway = 0.7, face = { { 0, "Happy" }, { 1.7, "Laugh" }, { 3.1, nil } }, fists = { 0.1, 0.1 },
			cues = taps,
			chest = { { 0.28, -7, 7, 3 }, { 0.56, 7, 7, -3 }, { 1.12, 6, 8, -3 }, { 1.96, -7, 7, 3 }, { 2.24, 7, 7, -3 }, { 2.8, 6, 8, -3 }, { 3.36 } },
			left = {
				{ 0.36, 0.06, 0.06, 0.6, 26, -50 }, { 0.56, 0.02, -0.44, 0.6, 24, -70 }, { 0.68, 0.02, -0.3, 0.6, 24, -60 }, { 0.98, 0.14, 0.24, 0.56, 28, -40 }, { 1.12, 0.02, -0.44, 0.6, 24, -70 }, { 1.4, 0.02, -0.24, 0.6, 24, -60 },
				{ 2.04, 0.06, 0.06, 0.6, 26, -50 }, { 2.24, 0.02, -0.44, 0.6, 24, -70 }, { 2.36, 0.02, -0.3, 0.6, 24, -60 }, { 2.66, 0.14, 0.24, 0.56, 28, -40 }, { 2.8, 0.02, -0.44, 0.6, 24, -70 }, { 3.36 },
			},
			right = {
				{ 0.12, 0.06, 0.06, 0.6, 26, -50 }, { 0.28, 0.02, -0.44, 0.6, 24, -70 }, { 0.62, 0.06, 0.1, 0.6, 26, -50 }, { 0.8, 0.02, -0.44, 0.6, 24, -70 }, { 0.88, 0.02, -0.16, 0.6, 24, -60 }, { 0.98, 0.02, -0.44, 0.6, 24, -70 }, { 1.3, 0.02, -0.24, 0.6, 24, -60 },
				{ 1.8, 0.06, 0.06, 0.6, 26, -50 }, { 1.96, 0.02, -0.44, 0.6, 24, -70 }, { 2.3, 0.06, 0.1, 0.6, 26, -50 }, { 2.48, 0.02, -0.44, 0.6, 24, -70 }, { 2.56, 0.02, -0.16, 0.6, 24, -60 }, { 2.66, 0.02, -0.44, 0.6, 24, -70 }, { 3.36 },
			},
		},
	},
	-- Keeps watch, with open eyes and both hands behind the back
	gate = {
		idle = {
			fidgets = { "look" }, breath = 4.4, restless = 1.2, fists = { 0.5, 0.5 },
			hips = { { 0, 0, -0.03, 0, 0, -1 } }, chest = { { 0, 0, -6 } }, head = { { 0, 0, -1 } }, left = { BACK }, right = { BACK },
			leftFoot = { { 0, -0.14, 0, 0, -14 } }, rightFoot = { { 0, 0.14, 0, 0, 14 } },
		},
	},
}

----

local function copy(value)
	if typeof(value) ~= "table" then return value end
	local result = {}
	for key, item in value do result[key] = copy(item) end
	return result
end

-- The acts of a hero without a weapon, by their names. place: one of those above, or nil for wherever they walk.
local sets = {}
function Strolls.of(id, place)
	local name = id .. (place or "")
	if sets[name] then return sets[name] end
	local acts = copy(heroes[id].acts)
	local usual = acts.idle
	for key, act in place and Strolls.places[place] or {} do acts[key] = copy(act) end
	local idle = acts.idle
	for _, key in { "left", "right", "fists" } do idle[key] = idle[key] or usual[key] end
	if idle.shift == nil then idle.shift = 1.7 end
	idle.soon = idle.soon or 3
	acts.look, acts.behind = copy(LOOK), copy(BEHIND)
	if not place then -- what is their own comes first and most often
		table.insert(idle.fidgets, idle.fidgets[1])
		table.insert(idle.fidgets, "look")
	elseif place == "led" then
		idle.fidgets, idle.inOrder, idle.soon = { "behind", idle.fidgets[2], "look", "behind", idle.fidgets[1] }, true, 1.8
	end
	Acts.fill(idle, {})
	for key, act in acts do
		if key ~= "idle" then Acts.fill(act, acts.idle) end
	end
	for _, fidget in acts.idle.fidgets or {} do acts[fidget].sway = acts[fidget].sway or 1 end
	acts.fall = Acts.of(id).fall
	sets[name] = acts
	return acts
end

function Strolls.hello(id)
	local lines = heroes[id].hello
	return lines[math.random(#lines)]
end

-- How a hero walks. Every number that isn't mentioned is 1.
function Strolls.gait(id)
	local gait = { lean = 1, bounce = 1, arms = 1, knees = 1, wide = 1, cadence = 1, shoulders = 1, leap = 1 }
	for key, value in heroes[id].gait do gait[key] = value end
	return gait
end

return Strolls
