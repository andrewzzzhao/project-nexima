-- A giant of dark stone that ice has grown into, with a heart of crystal. It walks heavily, hits with its fists and is made of
-- blocks that fall apart when its heart goes out. See EnemyActors.
local CameraRig = require(script.Parent.Parent.CameraRig)
local Effects = require(script.Parent.Parent.Effects)
local Limbs = require(script.Parent.Parent.Limbs)

local Golem = { breath = 4.6, restless = 0.7, dust = Color3.fromRGB(196, 188, 232) }

local v3 = Vector3.new
local TOE = 0.85 -- from the ankle to the ball of the foot, in studs
local LOOK = 0.28 -- how much the head goes along with the chest
local KNOCK = Color3.fromRGB(150, 235, 255)

-- jaw { degrees }: how far it is open
Golem.stance = {
	body = { 0, 0, 0, 0, 0, 0 }, hips = { 0, -0.16, 0, 6, 2, 0 }, chest = { -4, 5, 0 }, head = { 0, 3, 0 }, jaw = { 0 },
	left = { 0.26, -0.88, 0.22, 10, 0, 0, 0 }, right = { 0.26, -0.88, 0.14, 10, 0, 0, 0 },
	leftFoot = { -0.12, 0, 0.3, -8, 0 }, rightFoot = { 0.14, 0, -0.26, 16, 0 }, claws = { 0.6, 0.6 }, glow = { 1 },
}

local STEP = 0.24 -- seconds from one heavy step to the next
Golem.STEP = STEP

Golem.acts = {
	-- Bends down, then throws its arms up and roars
	taunt = {
		to = 1.2, back = 0.5, sway = 0.3, cues = { { 0.42, burst = "sparkle", at = "Chest", count = 10, size = 0.7 } },
		hips = { { 0.2, 0, -0.6, -0.1, 0, 12 }, { 0.44, 0, 0.04, 0.16, 0, -7 }, { 0.95, 0, -0.04, 0.12, 0, -5 }, { 1.2, 0, -0.08, 0.08, 0, -3 } },
		chest = { { 0.2, 0, 18 }, { 0.46, 0, -17 }, { 0.95, 0, -14 }, { 1.2, 0, -10 } }, head = { { 0.2, 0, 22 }, { 0.42, 0, -17 }, { 1, 0, -13 }, { 1.2, 0, -8 } }, jaw = { { 0.2, 0 }, { 0.38, 30 }, { 0.62, 22 }, { 0.8, 30 }, { 1.1, 0 } },
		left = { { 0.2, -0.02, -0.6, 0.62, 14 }, { 0.48, 0.64, 0.4, 0.34, 26 }, { 0.95, 0.66, 0.48, 0.26, 26 }, { 1.2, 0.62, 0.2, 0.3, 20 } }, right = { { 0.2, -0.02, -0.6, 0.62, 14 }, { 0.5, 0.64, 0.46, 0.34, 26 }, { 0.95, 0.66, 0.54, 0.26, 26 }, { 1.2, 0.62, 0.26, 0.3, 20 } },
		claws = { { 0.2, 1, 1 }, { 0.46, 0.1, 0.1 }, { 0.8, 1, 1 }, { 1.2, 1, 1 } }, glow = { { 0.2, 0.7 }, { 0.44, 2.4 }, { 1, 1.8 }, { 1.2, 1.2 } },
	},
	-- Knocks its fists together
	fidget = {
		to = 1.7, back = 0.7, sway = 0.7, cues = { { 0.55, burst = "sparkle", at = "Chest", count = 3, size = 0.4 }, { 0.92, burst = "sparkle", at = "Chest", count = 5, size = 0.5 } },
		chest = { { 0.4, 0, -4 }, { 0.55, 0, 9 }, { 0.74, 0, 2 }, { 0.92, 0, 11 }, { 1.7, 0, 5 } }, head = { { 0.4, 0, 8 }, { 0.92, 0, 12 }, { 1.3, 0, 0 }, { 1.7 } },
		left = { { 0.4, 0.42, -0.32, 0.6, 30 }, { 0.55, -0.42, -0.4, 0.68, 34 }, { 0.74, 0.1, -0.4, 0.66, 34 }, { 0.92, -0.42, -0.4, 0.68, 34 }, { 1.15, -0.36, -0.42, 0.68, 30 }, { 1.7 } },
		right = { { 0.4, 0.42, -0.32, 0.6, 30 }, { 0.55, -0.42, -0.4, 0.68, 34 }, { 0.74, 0.1, -0.4, 0.66, 34 }, { 0.92, -0.42, -0.4, 0.68, 34 }, { 1.15, -0.36, -0.42, 0.68, 30 }, { 1.7 } },
		claws = { { 0.3, 1, 1 }, { 1.2, 1, 1 }, { 1.7 } }, glow = { { 0.5, 1.1 }, { 0.92, 1.9 }, { 1.7, 1 } },
	},

	-- Three heavy steps, each on the ground after another STEP seconds. The last ones already draw back the right fist
	charge = {
		to = STEP * 3, sway = 0,
		hips = { { STEP * 0.4, 0, -0.5, 0.1, 0, 14 }, { STEP, 0, -0.62, 0.15, 10, 18 }, { STEP * 1.5, 0, -0.12, 0.1, 0, 14 }, { STEP * 2, 0, -0.62, 0.15, -10, 18 }, { STEP * 2.5, 0, -0.1, 0.1, 6, 12 }, { STEP * 3, 0, -0.62, 0, 26, 12 } },
		chest = { { STEP, -18, 10 }, { STEP * 2, 16, 10 }, { STEP * 3, 24, 2 } }, head = { { STEP, 0, -4 }, { STEP * 3, 0, 2 } }, jaw = { { STEP * 2, 0 }, { STEP * 3, 18 } },
		left = { { STEP * 0.4, 0.3, -0.72, 0.4 }, { STEP, 0.44, -0.62, -0.42, 10 }, { STEP * 2, 0.3, -0.5, 0.66, 10 }, { STEP * 3, 0.12, -0.18, 0.86, 16 } }, right = { { STEP * 0.4, 0.3, -0.72, -0.2 }, { STEP, 0.3, -0.5, 0.66, 10 }, { STEP * 2, 0.5, -0.5, -0.5, 10 }, { STEP * 3, 0.56, 0.36, -0.34, 10 } },
		leftFoot = { { STEP * 0.3, 0, 0.3, 0.2, 0, 10 }, { STEP * 0.65, 0, 0.8, 0.9, 0, 6 }, { STEP, 0, 0, 1.15 }, { STEP * 1.35, 0, 0.1, -0.2, 0, 24 }, { STEP * 1.7, 0, 0.45, -0.9, 0, 56 }, { STEP * 2.15, 0, 0.6, -0.7, 0, 50 }, { STEP * 2.6, 0, 0.8, 0.7, 0, 6 }, { STEP * 3, 0, 0, 1.2, -4 } },
		rightFoot = { { STEP * 0.6, 0, 0.1, -0.9, 0, 44 }, { STEP, 0, 0.45, -0.95, 0, 56 }, { STEP * 1.35, 0, 0.75, -0.1, 0, 30 }, { STEP * 1.7, 0, 0.7, 0.95, 0, 4 }, { STEP * 2, 0, 0, 1.15 }, { STEP * 2.35, 0, 0.05, 0, 0, 16 }, { STEP * 3, 0.14, 0, -1, 14, 34 } },
		claws = { { 0.2, 1, 1 } }, glow = { { STEP * 3, 1.7 } },
	},
	-- The fist comes down from above, with all its weight behind it
	basic = {
		hit = 0.2, to = 0.78, back = 0.4,
		hips = { { 0.08, 0, -0.5, -0.16, 32, 4 }, { 0.2, 0, -0.75, 0.6, -22, 17 }, { 0.32, 0, -1.05, 0.65, -28, 25 }, { 0.78, 0, -0.62, 0.3, -10, 12 } },
		chest = { { 0.08, 26, -10 }, { 0.2, -26, 13 }, { 0.32, -32, 25 }, { 0.78, -10, 12 } }, head = { { 0.08, 0, 0 }, { 0.2, 4, -8 }, { 0.78, 2, 0 } }, jaw = { { 0.08, 24 }, { 0.3, 12 }, { 0.6, 0 } },
		right = { { 0.08, 0.5, 0.74, -0.2, 0 }, { 0.14, 0.3, 0.74, 0.55, 0 }, { 0.2, -0.05, 0.2, 0.96, 0 }, { 0.32, -0.22, -0.5, 0.82, 0 }, { 0.78, 0.02, -0.76, 0.42 } }, left = { { 0.08, 0.24, -0.1, 0.84, 16 }, { 0.2, 0.52, -0.52, -0.4, 10 }, { 0.78, 0.4, -0.76, -0.05, 10 } },
		leftFoot = { { 0.05, 0, 0, 1.2, -4 }, { 0.78, 0, 0, 1.2, -4 } }, rightFoot = { { 0.05, 0.14, 0, -1, 14, 34 }, { 0.2, 0.14, 0, -1.05, 10, 52 }, { 0.78, 0.14, 0, -1, 12, 30 } },
		claws = { { 0.05, 1, 1 }, { 0.78, 1, 1 } }, glow = { { 0.08, 2 }, { 0.2, 3 }, { 0.5, 1.2 }, { 0.78, 1 } },
	},
	-- A leap back to its place: 0.56 seconds, most of them in the air, and then it lands on both feet
	back = {
		to = 0.95, back = 0.35, sway = 0,
		hips = { { 0.07, 0, -0.9, 0, 0, 18 }, { 0.2, 0, 0, 0, 0, 8 }, { 0.36, 0, -0.1, 0, 0, 0 }, { 0.46, 0, -0.35, 0, 0, 4 }, { 0.58, 0, -1.2, -0.1, 0, 18 }, { 0.72, 0, -1, 0, 0, 14 }, { 0.95, 0, -0.35, 0, 4, 5 } },
		chest = { { 0.07, 0, 16 }, { 0.24, 0, -2 }, { 0.46, 0, 0 }, { 0.6, 0, 18 }, { 0.95, 0, 7 } }, head = { { 0.24, 0, 4 }, { 0.6, 0, -4 }, { 0.95 } },
		left = { { 0.07, 0.3, -0.75, -0.3 }, { 0.24, 0.66, -0.1, 0.46 }, { 0.46, 0.86, 0.06, 0.2 }, { 0.62, 0.62, -0.62, 0.34, 10 }, { 0.95, 0.4, -0.8, 0.24, 10 } }, right = { { 0.07, 0.3, -0.75, -0.3 }, { 0.24, 0.7, -0.1, 0.4 }, { 0.46, 0.86, 0.1, 0.14 }, { 0.62, 0.62, -0.62, 0.3, 10 }, { 0.95, 0.4, -0.8, 0.2, 10 } },
		leftFoot = { { 0.08, -0.1, 0, 0.4 }, { 0.24, -0.1, 0.6, 0.4, 0, 20 }, { 0.44, -0.1, 0.2, 0.4 }, { 0.5, -0.2, 0, 0.34, -10 }, { 0.95, -0.12, 0, 0.3, -8 } }, rightFoot = { { 0.1, 0.1, 0, -0.1, 8, 14 }, { 0.26, 0.1, 0.6, -0.1, 8, 34 }, { 0.44, 0.2, 0.2, -0.2, 14, 6 }, { 0.5, 0.24, 0, -0.26, 16 }, { 0.95, 0.14, 0, -0.26, 16 } },
	},

	-- Draws itself up with both fists over its head, while the ice in it begins to shine
	gather = {
		to = 0.7, sway = 0.2,
		hips = { { 0.2, 0, -0.75, -0.1, 0, 16 }, { 0.5, 0, 0.04, 0, 0, -8 }, { 0.7, 0, 0.02, -0.06, 0, -10 } }, chest = { { 0.2, 0, 16 }, { 0.5, 0, -14 }, { 0.7, 0, -18 } }, head = { { 0.2, 0, 14 }, { 0.5, 0, -8 }, { 0.7, 0, -4 } }, jaw = { { 0.3, 0 }, { 0.5, 26 }, { 0.7, 26 } },
		left = { { 0.2, 0.34, -0.66, 0.46, 10 }, { 0.38, 0.72, 0.1, 0.5, 20 }, { 0.54, 0.24, 0.74, 0.3, 50 }, { 0.7, 0.14, 0.78, 0.12, 56 } }, right = { { 0.2, 0.34, -0.66, 0.46, 10 }, { 0.38, 0.72, 0.1, 0.5, 20 }, { 0.54, 0.24, 0.74, 0.3, 50 }, { 0.7, 0.14, 0.78, 0.12, 56 } },
		claws = { { 0.2, 1, 1 } }, glow = { { 0.2, 1 }, { 0.5, 2.6 }, { 0.7, 3.2 } },
	},
	leap = {
		to = 0.6, sway = 0,
		hips = { { 0.09, 0, -0.95, 0.1, 0, 20 }, { 0.22, 0, 0, 0, 0, -4 }, { 0.6, 0, -0.1, 0, 0, -12 } }, chest = { { 0.09, 0, 10 }, { 0.24, 0, -16 }, { 0.6, 0, -20 } }, head = { { 0.09, 0, 0 }, { 0.3, 0, 10 }, { 0.6, 0, 16 } }, jaw = { { 0.1, 26 } },
		left = { { 0.09, 0.14, 0.74, 0.2, 56 }, { 0.6, 0.14, 0.82, -0.1, 50 } }, right = { { 0.09, 0.14, 0.74, 0.2, 56 }, { 0.6, 0.14, 0.82, -0.1, 50 } },
		leftFoot = { { 0.1, -0.1, 0, 0.3 }, { 0.26, -0.1, 0.7, 0, 0, 40 }, { 0.6, -0.1, 0.5, 0.2, 0, 30 } }, rightFoot = { { 0.12, 0.1, 0, -0.3, 10, 10 }, { 0.28, 0.1, 0.6, -0.6, 8, 60 }, { 0.6, 0.1, 0.5, -0.4, 8, 50 } },
		claws = { { 0.1, 1, 1 } }, glow = { { 0.3, 3 }, { 0.6, 3.4 } },
	},
	-- Both fists into the ground
	skill = {
		hit = 0.06, to = 0.95, back = 0.5, sway = 0,
		hips = { { 0.06, 0, -1.3, 0.2, 0, 34 }, { 0.16, 0, -1.4, 0.22, 0, 36 }, { 0.7, 0, -1.3, 0.2, 0, 32 }, { 0.95, 0, -0.8, 0.1, 0, 18 } }, chest = { { 0.06, 0, 26 }, { 0.16, 0, 30 }, { 0.7, 0, 26 }, { 0.95, 0, 14 } }, head = { { 0.06, 0, -6 }, { 0.3, 0, 10 }, { 0.7, 0, -4 }, { 0.95, 0, 0 } }, jaw = { { 0.06, 30 }, { 0.5, 10 }, { 0.95, 0 } },
		left = { { 0.06, -0.06, -0.5, 0.78, 14 }, { 0.7, -0.04, -0.5, 0.76, 14 }, { 0.95, 0.2, -0.7, 0.5, 12 } }, right = { { 0.06, -0.06, -0.5, 0.78, 14 }, { 0.7, -0.04, -0.5, 0.76, 14 }, { 0.95, 0.2, -0.7, 0.5, 12 } },
		leftFoot = { { 0.05, -0.25, 0, 0.5, -14 }, { 0.95, -0.25, 0, 0.5, -14 } }, rightFoot = { { 0.05, 0.25, 0, -0.5, 18, 20 }, { 0.95, 0.25, 0, -0.5, 18 } },
		claws = { { 0.05, 1, 1 }, { 0.95, 1, 1 } }, glow = { { 0.06, 3.6 }, { 0.3, 1.6 }, { 0.95, 1 } },
	},

	hurt = {
		to = 0.36, back = 0.25,
		hips = { { 0.07, 0, -0.26, -0.22, 4, -7 }, { 0.2, 0, -0.3, -0.1, 6, -1 }, { 0.36 } }, chest = { { 0.07, 8, -13, -4 }, { 0.2, 0, 4 }, { 0.36 } }, head = { { 0.07, 12, -14, 6 }, { 0.22, 4, 8 }, { 0.36 } }, jaw = { { 0.07, 16 }, { 0.3, 0 } },
		left = { { 0.09, 0.5, -0.7, 0.36, 14 }, { 0.36 } }, right = { { 0.09, 0.5, -0.72, 0.3, 14 }, { 0.36 } }, glow = { { 0.07, 0.35 }, { 0.36, 1 } },
	},
	-- Thrown back so far that it has to catch itself with a step
	stagger = {
		to = 0.8, back = 0.4,
		hips = { { 0.08, 0, -0.35, -0.5, 14, -13, 4 }, { 0.26, 0, -0.75, -0.6, 18, -4, 4 }, { 0.5, 0, -0.55, -0.3, 12, 8 }, { 0.8 } }, chest = { { 0.08, 20, -18, -6 }, { 0.28, 8, 12, 2 }, { 0.55, 2, 12 }, { 0.8 } }, head = { { 0.08, 14, -16, 8 }, { 0.3, 6, 16, 4 }, { 0.6, 0, 6 }, { 0.8 } }, jaw = { { 0.08, 26 }, { 0.5, 6 }, { 0.7, 0 } },
		left = { { 0.1, 0.55, -0.3, 0.7, 14 }, { 0.3, 0.72, -0.45, 0.4, 14 }, { 0.8 } }, right = { { 0.1, 0.8, -0.2, 0.3, 14 }, { 0.32, 0.72, -0.6, -0.1, 14 }, { 0.8 } },
		rightFoot = { { 0.1, 0.2, 0.45, -0.7, 20, 24 }, { 0.22, 0.26, 0, -1.2, 24 }, { 0.55, 0.26, 0, -1.2, 24 }, { 0.68, 0.2, 0.3, -0.7, 20, 14 }, { 0.8 } }, claws = { { 0.1, 0, 0 }, { 0.8 } }, glow = { { 0.08, 0.2 }, { 0.3, 0.9 }, { 0.42, 0.5 }, { 0.8, 1 } },
	},
	-- Down on one knee with a fist on the ground, until it has the strength to get up again
	reel = {
		to = 2.1, back = 0.6, sway = 0.6, down = true,
		hips = { { 0.08, 0, -0.35, -0.5, 10, -15 }, { 0.22, 0, -0.8, -0.45, 10, -2 }, { 0.42, 0, -1.62, -0.1, 6, 20 }, { 0.54, 0, -1.5, -0.08, 6, 17 }, { 1.7, 0, -1.56, -0.08, 6, 20 }, { 2.1, 0, -0.9, 0, 6, 16 } },
		chest = { { 0.08, 16, -20, -4 }, { 0.24, 6, 4 }, { 0.44, -8, 30 }, { 1.7, -8, 27 }, { 2.1, -4, 16 } }, head = { { 0.08, 8, -20 }, { 0.44, 0, 34, 6 }, { 1.4, 0, 28, 8 }, { 1.8, 0, 4 }, { 2.1 } }, jaw = { { 0.08, 28 }, { 0.5, 4 }, { 0.9, 12 }, { 1.3, 3 }, { 1.8, 0 } },
		left = { { 0.1, 0.7, -0.2, 0.5, 14 }, { 0.42, 0.34, -0.7, 0.5, 14 }, { 1.7, 0.32, -0.72, 0.48, 14 }, { 2.1, 0.4, -0.8, 0.2, 14 } }, right = { { 0.1, 0.8, -0.2, 0.3, 14 }, { 0.42, 0.06, -0.66, 0.66, 14 }, { 1.7, 0.06, -0.68, 0.64, 14 }, { 2.1, 0.24, -0.8, 0.3, 14 } },
		leftFoot = { { 0.16, -0.1, 0.3, 0.8, -6 }, { 0.3, -0.1, 0, 1.1, -6 }, { 2.1, -0.1, 0, 1.1, -6 } }, rightFoot = { { 0.2, 0.16, 0.2, -0.7, 14, 40 }, { 0.42, 0.16, 0, -1, 10, 74 }, { 1.75, 0.16, 0, -1, 10, 74 }, { 2.1, 0.16, 0, -0.7, 12, 30 } },
		claws = { { 0.1, 0, 0 }, { 0.42, 0.5, 1 }, { 2.1 } }, glow = { { 0.08, 0.15 }, { 0.3, 0.7 }, { 0.44, 0.25 }, { 1, 0.6 }, { 1.4, 0.4 }, { 2.1, 1 } },
	},
	-- Something heavy on its head
	crushed = {
		to = 0.62, back = 0.4, down = true,
		hips = { { 0.06, 0, -0.95, 0, 0, 10 }, { 0.2, 0, -1.2, 0, 0, 14 }, { 0.62, 0, -0.5, 0, 4, 7 } }, chest = { { 0.06, 0, 22 }, { 0.2, 0, 27 }, { 0.62, 0, 10 } }, head = { { 0.06, 0, 30 }, { 0.22, 0, 34 }, { 0.62, 0, 8 } },
		left = { { 0.08, 0.66, -0.5, 0.4, 14 }, { 0.62 } }, right = { { 0.08, 0.66, -0.5, 0.36, 14 }, { 0.62 } }, leftFoot = { { 0.06, -0.3, 0, 0.3, -20 }, { 0.62, -0.3, 0, 0.3, -20 } }, rightFoot = { { 0.06, 0.34, 0, -0.2, 26 }, { 0.62, 0.34, 0, -0.2, 26 } }, claws = { { 0.08, 0, 0 }, { 0.62 } }, glow = { { 0.06, 0.2 }, { 0.62, 1 } },
	},
	-- Something pulls at it, and it leans against that with its heels in the ground
	drawn = {
		to = 1.2, back = 0.5, sway = 0.5, down = true,
		hips = { { 0.22, 0, -0.5, 0.3, 0, 14 }, { 0.6, 0, -0.75, -0.3, 0, 2 }, { 1.2, 0, -0.7, -0.2, 0, 6 } }, chest = { { 0.22, 0, 20 }, { 0.6, 0, 26 }, { 1.2, 0, 22 } }, head = { { 0.22, 0, 6 }, { 0.6, 0, -6 }, { 1.2, 0, 0 } }, jaw = { { 0.3, 24 }, { 1.2, 10 } },
		left = { { 0.24, 0.12, -0.2, 0.9, 10 }, { 0.6, 0.06, -0.06, 0.96, 10 }, { 1.2, 0.12, -0.2, 0.9, 10 } }, right = { { 0.28, 0.2, -0.3, 0.86, 10 }, { 0.7, 0.14, -0.16, 0.92, 10 }, { 1.2, 0.2, -0.3, 0.86, 10 } },
		leftFoot = { { 0.2, -0.14, 0, 0.9, -8, -14 }, { 1.2, -0.14, 0, 0.9, -8, -14 } }, rightFoot = { { 0.24, 0.2, 0, 0.3, 14, -10 }, { 1.2, 0.2, 0, 0.3, 14, -10 } }, claws = { { 0.24, 0, 0 }, { 1.2, 0, 0 } }, glow = { { 0.3, 0.5 }, { 1.2, 0.8 } },
	},
	-- The knees give in while its heart flickers
	fall = {
		to = 9, down = true, sway = 0,
		hips = { { 0.08, 0, -0.3, -0.45, 6, -14 }, { 0.26, 0, -0.9, -0.3, 6, -2 }, { 0.46, 0, -1.5, 0, 4, 14 } }, chest = { { 0.08, 10, -20 }, { 0.28, 0, 4 }, { 0.46, 0, 22 } }, head = { { 0.08, 6, -22 }, { 0.46, 0, 30 } }, jaw = { { 0.08, 30 }, { 0.46, 16 } },
		left = { { 0.1, 0.7, -0.3, 0.4, 14 }, { 0.46, 0.4, -0.84, 0.2, 14 } }, right = { { 0.1, 0.8, -0.2, 0.3, 14 }, { 0.46, 0.4, -0.84, 0.2, 14 } },
		leftFoot = { { 0.3, -0.2, 0, 0.6, -10 } }, rightFoot = { { 0.2, 0.2, 0.1, -0.5, 14, 30 }, { 0.46, 0.2, 0, -0.8, 10, 66 } }, claws = { { 0.1, 0, 0 } },
		glow = { { 0.08, 0.1 }, { 0.16, 2 }, { 0.22, 0.3 }, { 0.3, 2.4 }, { 0.36, 0.5 }, { 0.46, 3 }, { 0.7, 0 } },
	},
}

---- From numbers to bones

local up, front, down = Vector3.yAxis, -Vector3.zAxis, -Vector3.yAxis

function Golem.pose(self, values)
	local hips, chest, rest = values.hips, values.chest, self.rest
	local hipTurn = Limbs.turned(hips[4], hips[5], hips[6])
	local at = rest.Hips + v3(hips[1], hips[2], -hips[3])

	-- The feet, and how far the hips have to go down for the legs to reach them
	local legs, drop = {}, 0
	for out, side in { [-1] = "Left", [1] = "Right" } do
		local foot = values[string.lower(side) .. "Foot"]
		local limb = self:limb(side .. "Thigh", side .. "Shin", side .. "Foot")
		local ankle = rest[side .. "Foot"] + v3(foot[1], foot[2] + math.sin(math.rad(math.abs(foot[5]))) * TOE, -foot[3])
		local hip = at + hipTurn * (rest[side .. "Thigh"] - rest.Hips)
		local wide = v3(hip.X - ankle.X, 0, hip.Z - ankle.Z).Magnitude
		drop = math.max(drop, hip.Y - ankle.Y - math.sqrt(math.max(0, ((limb.a + limb.b) * 0.995) ^ 2 - wide * wide)))
		legs[side] = { limb = limb, foot = foot, ankle = ankle, out = out }
	end
	self:put("Hips", at - up * drop, hipTurn)
	for side, leg in legs do
		local limb, foot = leg.limb, leg.foot
		local hip = self.now.Hips * (rest[side .. "Thigh"] - rest.Hips)
		local knees = Limbs.arc(down, (leg.ankle - hip).Unit) * (Limbs.turned((hips[4] + foot[4]) / 2 + leg.out * 7, 0, 0) * front)
		local knee, ankle, hinge = Limbs.bend(hip, leg.ankle, limb.a, limb.b, knees)
		self:put(side .. "Thigh", hip, Limbs.turnBone(limb.first, front, (knee - hip).Unit, hinge))
		self:put(side .. "Shin", knee, Limbs.turnBone(limb.second, front, (ankle - knee).Unit, hinge))
		self:put(side .. "Foot", ankle, Limbs.turned(foot[4], foot[5], 0))
	end

	local chestTurn = hipTurn * Limbs.turned(chest[1], chest[2], chest[3])
	self:hang("Chest", "Hips", chestTurn)
	local headTurn = Limbs.turned(values.head[1], values.head[2], values.head[3]):Lerp(chestTurn, LOOK)
	self:hang("Head", "Chest", headTurn)
	self:hang("Jaw", "Head", headTurn * CFrame.Angles(-math.rad(values.jaw[1]), 0, 0))
	for out, side in { [-1] = "Left", [1] = "Right" } do
		local upper, _, hand = self:arm(out, values[string.lower(side)], "Chest", chestTurn, v3(-out, 0, 0))
		self:hang(side .. "Pad", "Chest", chestTurn:Lerp(upper, 0.35)) -- the stone on its shoulder goes along a bit
		local closed = math.rad(values.claws[out > 0 and 2 or 1]) * -out
		self:hang(side .. "Fingers", side .. "Hand", hand * CFrame.Angles(0, 0, closed * 74))
		self:hang(side .. "Thumb", side .. "Hand", hand * CFrame.Angles(0, 0, closed * 24))
	end
end

---- Falling apart

-- The blocks it is made of (see Enemy:drop)
Golem.blocks = {
	Hips = { v3(0, -0.47, -0.15), v3(1.35, 0.8, 1.1) }, Chest = { v3(0, 1.17, 0), v3(2.1, 1.5, 1.5) }, Head = { v3(0, 0.7, 0), v3(1, 1, 0.95) },
	RightPad = { v3(0.6, 0.35, 0), v3(1.15, 1.3, 1.05) }, LeftPad = { v3(-0.6, 0.35, 0), v3(1.15, 1.3, 1.05) },
	RightUpperArm = { v3(0, -0.65, 0), v3(0.6, 0.65, 0.6) }, LeftUpperArm = { v3(0, -0.65, 0), v3(0.6, 0.65, 0.6) },
	RightLowerArm = { v3(0.3, -0.55, 0), v3(1, 0.9, 1) }, LeftLowerArm = { v3(-0.3, -0.55, 0), v3(1, 0.9, 1) },
	RightHand = { v3(0.05, -0.55, 0), v3(0.8, 0.75, 0.88) }, LeftHand = { v3(-0.05, -0.55, 0), v3(0.8, 0.75, 0.88) },
	RightThigh = { v3(0.08, -0.65, 0), v3(0.65, 0.75, 0.65) }, LeftThigh = { v3(-0.08, -0.65, 0), v3(0.65, 0.75, 0.65) },
	RightShin = { v3(0.1, -0.45, 0), v3(0.8, 0.8, 0.85) }, LeftShin = { v3(-0.1, -0.45, 0), v3(0.8, 0.8, 0.85) },
}

-- What breaks off when: seconds, the block, the speed that it gets, how it turns, how high it comes to lie, and what stays on it
local BREAKS = {
	{ 0.44, "LeftShin", v3(-7, 3, -4), v3(2, 0, 5), 0, { "LeftFoot" } }, { 0.46, "RightThigh", v3(5, 2, 5), v3(-4, 1, -5), 0 }, { 0.48, "LeftThigh", v3(-4, 1, 5), v3(-4, 0, 4), 0 },
	{ 0.5, "RightLowerArm", v3(9, 2, -3), v3(3, 2, -5), 0 }, { 0.5, "RightHand", v3(6, 1, -7), v3(-6, 0, -3), 0, { "RightFingers", "RightThumb" } }, { 0.52, "Hips", v3(1, 0, 2), v3(2, 1, 0), 0.3 },
	{ 0.55, "Chest", v3(-1, 2, 1), v3(-2.2, 0.6, 1), 0.7 }, { 0.56, "LeftLowerArm", v3(-8, 3, 1), v3(3, 1, 6), 0 }, { 0.58, "LeftHand", v3(-9, 2, -5), v3(-5, 2, 4), 0, { "LeftFingers", "LeftThumb" } },
	{ 0.58, "RightUpperArm", v3(6, 3, 3), v3(2, 2, -6), 0 }, { 0.6, "LeftUpperArm", v3(-5, 3, 3), v3(4, 0, 5), 0 }, { 0.6, "RightPad", v3(6, 5, 1), v3(1, 1, -4), 0 }, { 0.62, "LeftPad", v3(-6, 4, -1), v3(-2, 1, 5), 0 },
	{ 0.66, "Head", v3(2, 7, -9), v3(-7, 1, -2), 0, { "Jaw" } },
}

function Golem.fall(self)
	self:play("fall", true)
	local act = self.act
	local function later(seconds, what)
		task.delay(seconds, function() if self.act == act and self.model.Parent then what() end end)
	end
	later(0.44, function()
		Effects.burst(self:where("Chest") + up, "shard", KNOCK, 16, 0.9)
		CameraRig.shake = math.max(CameraRig.shake, 0.5)
	end)
	for _, break_ in BREAKS do
		later(break_[1], function() self:drop(break_[2], break_[3], break_[4], break_[5], break_[6]) end)
	end
	later(0.86, function() CameraRig.shake = math.max(CameraRig.shake, 0.55) end) -- most of it has reached the ground
	return 1.65
end

return Golem
