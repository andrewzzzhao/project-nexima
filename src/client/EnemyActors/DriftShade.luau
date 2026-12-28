-- A robe that floats, with claws, a mask and a crystal heart, and nobody in it. Its cloth hangs on springs and lags behind
-- whatever it does. See EnemyActors.
local CameraRig = require(script.Parent.Parent.CameraRig)
local Effects = require(script.Parent.Parent.Effects)
local Limbs = require(script.Parent.Parent.Limbs)
local follow = require(script.Parent.Parent.Spring)

local Shade = { breath = 3.8, restless = 1.1, dust = Color3.fromRGB(230, 214, 240) }

local v3, up = Vector3.new, Vector3.yAxis
local LOOK = 0.2 -- how much the head goes along with the chest
local FLOAT, BOB = 0.66, 0.2 -- how high it floats, and how much that goes up and down, in studs
local HEART, BONE = Color3.fromRGB(255, 110, 235), Color3.fromRGB(240, 226, 240)

-- float { share }: 0 is on the ground. hem { spread }: how far the robe opens at the bottom
Shade.stance = {
	body = { 0, 0, 0, 0, 0, 0 }, hips = { 0, 0, 0, 4, 2, 0 }, chest = { -4, 8, 0 }, head = { 0, 5, 0 },
	left = { 0.62, -0.62, 0.3, 0, 0, 10, 0 }, right = { 0.6, -0.58, 0.36, 0, 0, 10, 0 }, claws = { 0.12, 0.12 },
	float = { 1 }, hem = { 0 }, glow = { 1 },
}

Shade.acts = {
	-- Curls up around its heart, then throws its robe open
	taunt = {
		to = 1.25, back = 0.6, sway = 0.4, cues = { { 0.5, burst = "sparkle", at = "Chest", count = 12, size = 0.7 } },
		hips = { { 0.26, 0, -0.55, 0, 0, 10 }, { 0.52, 0, 0.85, 0.1, 0, -8 }, { 1, 0, 0.7, 0.1, 0, -6 }, { 1.25, 0, 0.3, 0, 0, -2 } }, chest = { { 0.26, -10, 30 }, { 0.52, 0, -16 }, { 1, 0, -13 }, { 1.25, 0, -4 } }, head = { { 0.26, 0, 30 }, { 0.52, 0, -8, 0 }, { 0.75, 0, -4, 12 }, { 1.25, 0, 0, 10 } },
		left = { { 0.26, -0.38, -0.16, 0.66, 10 }, { 0.54, 0.92, 0.3, 0.12, 0, 0, -10 }, { 1, 0.94, 0.22, 0.14, 0, 0, -10 }, { 1.25, 0.86, -0.1, 0.24 } }, right = { { 0.26, -0.38, -0.02, 0.66, 10 }, { 0.54, 0.92, 0.34, 0.12, 0, 0, -10 }, { 1, 0.94, 0.26, 0.14, 0, 0, -10 }, { 1.25, 0.86, -0.06, 0.24 } },
		claws = { { 0.26, 0.6, 0.6 }, { 0.5, -0.5, -0.5 }, { 1, -0.4, -0.4 }, { 1.25, 0, 0 } }, hem = { { 0.26, -0.1 }, { 0.5, 0.9 }, { 1.25, 0.2 } }, glow = { { 0.26, 0.5 }, { 0.5, 2.6 }, { 1.25, 1.2 } },
	},
	-- Looks at its claws, one after the other, and tilts its head
	fidget = {
		to = 2.3, back = 0.8, sway = 0.8,
		chest = { { 0.6, 10, 8 }, { 1.7, 12, 8 }, { 2.3 } }, head = { { 0.6, 16, 14, 8 }, { 1.2, 18, 16, 16 }, { 1.8, 4, 4, -6 }, { 2.3 } },
		right = { { 0.6, 0.22, -0.1, 0.72, 10, 70, -10 }, { 1.7, 0.24, -0.06, 0.72, 10, 80, -10 }, { 2.3 } }, claws = { { 0.6, 0.1, -0.4 }, { 0.95, 0.1, 0.7 }, { 1.3, 0.1, -0.4 }, { 1.7, 0.1, 0.5 }, { 2.3 } },
	},

	-- Dives at somebody: low over the ground, its claws behind it
	glide = {
		to = 0.6, sway = 0,
		hips = { { 0.12, 0, 0.5, -0.4, 0, -12 }, { 0.3, 0, -0.5, 0.2, 14, 44 }, { 0.6, 0, -0.55, 0.3, 26, 40 } }, chest = { { 0.12, 0, -8 }, { 0.3, 8, 14 }, { 0.6, 16, 8 } }, head = { { 0.12, 0, 4 }, { 0.3, 0, 8 }, { 0.6, 0, 6 } },
		left = { { 0.12, 0.6, -0.1, 0.5 }, { 0.32, 0.6, -0.1, -0.7 }, { 0.6, 0.3, -0.3, 0.6 } }, right = { { 0.12, 0.6, -0.1, 0.5 }, { 0.32, 0.6, 0, -0.7 }, { 0.6, 0.72, 0.5, -0.4 } }, claws = { { 0.2, -0.4, -0.4 }, { 0.6, -0.3, -0.4 } }, glow = { { 0.4, 1.8 } },
	},
	-- Three cuts: from its right, from its left, and with both claws at once
	basic = {
		hit = 0.44, to = 0.9, back = 0.5, sway = 0,
		hips = { { 0.1, 0, -0.35, 0.5, -20, 16 }, { 0.24, 0, -0.35, 0.65, 20, 16 }, { 0.36, 0, 0.55, 0.2, 0, -10 }, { 0.45, 0, -0.55, 0.75, 0, 24 }, { 0.6, 0, -0.65, 0.8, 0, 28 }, { 0.9, 0, -0.2, 0.3, 0, 8 } },
		chest = { { 0.1, -30, 14 }, { 0.24, 32, 14 }, { 0.36, 0, -18 }, { 0.45, 0, 26 }, { 0.6, 0, 30 }, { 0.9, 0, 10 } }, head = { { 0.1, 0, 4 }, { 0.36, 0, 0 }, { 0.45, 0, 6 }, { 0.9, 0, 4 } },
		right = { { 0.05, 0.6, 0.45, 0.6 }, { 0.1, -0.35, -0.2, 0.9 }, { 0.15, -0.62, -0.42, 0.5 }, { 0.24, -0.1, -0.1, 0.4 }, { 0.36, 0.7, 0.7, 0 }, { 0.4, 0.5, 0.45, 0.65 }, { 0.45, -0.25, -0.3, 0.9 }, { 0.55, -0.55, -0.6, 0.45 }, { 0.9, 0.3, -0.6, 0.5 } },
		left = { { 0.1, 0.7, 0.5, -0.4 }, { 0.18, 0.7, 0.5, 0.45 }, { 0.24, -0.3, -0.2, 0.9 }, { 0.29, -0.62, -0.4, 0.5 }, { 0.36, 0.6, 0.7, 0 }, { 0.4, 0.5, 0.5, 0.65 }, { 0.45, -0.25, -0.2, 0.9 }, { 0.55, -0.55, -0.5, 0.5 }, { 0.9, 0.3, -0.6, 0.5 } },
		claws = { { 0.1, -0.2, 0.1 }, { 0.36, -0.5, -0.5 }, { 0.46, 0.2, 0.2 }, { 0.9 } }, hem = { { 0.36, 0.5 }, { 0.9, 0 } }, glow = { { 0.1, 2 }, { 0.36, 1.6 }, { 0.44, 3 }, { 0.9, 1 } },
	},
	-- Backwards to its place, its arms before its face
	back = {
		to = 0.75, back = 0.45, sway = 0,
		hips = { { 0.14, 0, -0.2, 0, 0, 20 }, { 0.32, 0, 0.7, 0, 0, -18 }, { 0.55, 0, 0.2, 0, 0, -12 }, { 0.75, 0, -0.25, 0, 0, 4 } }, chest = { { 0.14, 0, 16 }, { 0.32, 0, -4 }, { 0.75, 0, 10 } }, head = { { 0.32, 0, 4 }, { 0.75, 0, 6 } },
		left = { { 0.14, -0.2, -0.1, 0.8 }, { 0.32, 0.3, -0.1, 0.9 }, { 0.56, 0.6, -0.2, 0.7 }, { 0.75, 0.66, -0.5, 0.4 } }, right = { { 0.14, -0.2, -0.1, 0.8 }, { 0.32, 0.3, -0.06, 0.9 }, { 0.56, 0.6, -0.16, 0.7 }, { 0.75, 0.66, -0.46, 0.4 } }, claws = { { 0.3, -0.2, -0.2 }, { 0.75, 0, 0 } }, hem = { { 0.5, 0 }, { 0.68, 0.5 }, { 0.75, 0.4 } },
	},

	-- Rises with its arms wide open, and closes its claws around something dark before its chest, one from below, one from above
	gather = {
		to = 0.8, sway = 0.3,
		hips = { { 0.16, 0, -0.5, 0, 0, 10 }, { 0.46, 0, 1.7, 0, 0, -8 }, { 0.8, 0, 1.9, 0, 0, -4 } }, chest = { { 0.16, 0, 18 }, { 0.44, 0, -16 }, { 0.8, 0, 2 } }, head = { { 0.16, 0, 20 }, { 0.44, 0, 0 }, { 0.8, 0, 14 } },
		left = { { 0.16, 0.1, -0.7, 0.5 }, { 0.44, 0.9, 0.3, 0.1, 0, 0, -10 }, { 0.66, 0.1, -0.66, 0.72, 6, 60 }, { 0.8, 0.08, -0.62, 0.74, 6, 60 } }, right = { { 0.16, 0.1, -0.7, 0.5 }, { 0.44, 0.9, 0.34, 0.1, 0, 0, -10 }, { 0.68, 0.2, 0.1, 0.84, 40, -60, 20 }, { 0.8, 0.16, 0.06, 0.84, 40, -60, 24 } },
		claws = { { 0.16, 0.5, 0.5 }, { 0.44, -0.5, -0.5 }, { 0.8, 0.25, 0.25 } }, hem = { { 0.16, 0 }, { 0.5, 0.8 }, { 0.8, 0.4 } }, glow = { { 0.16, 0.6 }, { 0.8, 2.6 } },
	},
	-- Throws it
	cast = {
		hit = 0.1, to = 0.4, sway = 0,
		hips = { { 0.1, 0, 1.2, 0.5, 0, 16 }, { 0.4, 0, 1, 0.5, 0, 18 } }, chest = { { 0.05, 0, -6 }, { 0.12, 0, 20 }, { 0.4, 0, 18 } }, head = { { 0.12, 0, 6 } },
		left = { { 0.04, 0.2, 0, 0.5, 20 }, { 0.12, 0.12, 0.06, 0.98, 10, 0, -40 }, { 0.4, 0.16, 0, 0.96, 10, 0, -40 } }, right = { { 0.04, 0.2, 0, 0.5, 20 }, { 0.12, 0.12, 0.1, 0.98, 10, 0, -40 }, { 0.4, 0.16, 0.04, 0.96, 10, 0, -40 } },
		claws = { { 0.1, -0.5, -0.5 }, { 0.4, -0.4, -0.4 } }, hem = { { 0.1, 0 }, { 0.3, 0.5 } }, glow = { { 0.1, 3 }, { 0.4, 1.6 } },
	},
	-- Appears before them with crossed claws, and tears apart what is between them
	skill = {
		hit = 0.2, to = 0.75, back = 0.5, sway = 0,
		hips = { { 0, 0, 0.5, -0.2, 0, 8 }, { 0.12, 0, 0.7, 0, 0, 10 }, { 0.2, 0, 0.1, 0.6, 0, 4 }, { 0.32, 0, 0, 0.65, 0, 2 }, { 0.75, 0, 0, 0.3, 0, 4 } }, chest = { { 0, 0, 30 }, { 0.12, 0, 34 }, { 0.2, 0, -12 }, { 0.32, 0, -17 }, { 0.75, 0, 4 } }, head = { { 0, 0, 16 }, { 0.2, 0, 2 }, { 0.4, 0, 2, 8 }, { 0.75 } },
		left = { { 0, -0.5, 0.3, 0.7 }, { 0.12, -0.6, 0.34, 0.6 }, { 0.17, 0.2, -0.05, 0.98 }, { 0.22, 0.9, -0.32, 0.25 }, { 0.75, 0.8, -0.4, 0.3 } }, right = { { 0, -0.5, 0.1, 0.8 }, { 0.12, -0.6, 0.14, 0.7 }, { 0.17, 0.2, 0, 0.98 }, { 0.22, 0.9, 0.36, 0.25 }, { 0.75, 0.8, -0.1, 0.3 } },
		claws = { { 0, 0, 0 }, { 0.12, 0.1, 0.1 }, { 0.22, -0.5, -0.5 }, { 0.75, -0.2, -0.2 } }, hem = { { 0.12, -0.1 }, { 0.24, 0.9 }, { 0.75, 0.2 } }, glow = { { 0, 2 }, { 0.2, 3.4 }, { 0.75, 1 } },
	},

	hurt = {
		to = 0.38, back = 0.3,
		hips = { { 0.07, 0, 0.15, -0.35, 6, -12 }, { 0.22, 0, 0, -0.2, 4, 2 }, { 0.38 } }, chest = { { 0.07, 10, -14, -6 }, { 0.22, 0, 12 }, { 0.38 } }, head = { { 0.07, 16, -16, 10 }, { 0.22, 6, 12, 4 }, { 0.38 } },
		left = { { 0.09, 0.62, -0.1, 0.66 }, { 0.38 } }, right = { { 0.09, 0.66, -0.16, 0.6 }, { 0.38 } }, claws = { { 0.07, -0.4, -0.4 }, { 0.38 } }, glow = { { 0.07, 0.35 }, { 0.38, 1 } },
	},
	-- Blown back, with its claws dragging behind
	stagger = {
		to = 0.85, back = 0.45,
		hips = { { 0.08, 0, 0.3, -0.7, 16, -22, 6 }, { 0.28, 0, 0.1, -0.9, 20, -10, 6 }, { 0.5, 0, -0.45, -0.3, 8, 14 }, { 0.85 } }, chest = { { 0.08, 22, -18, -10 }, { 0.3, 12, 12, -4 }, { 0.52, 0, 24 }, { 0.85 } }, head = { { 0.08, 24, -20, 14 }, { 0.32, 10, 18, 8 }, { 0.56, 0, 22, -4 }, { 0.85 } },
		left = { { 0.1, 0.5, 0.1, 0.84 }, { 0.3, 0.66, 0, 0.7 }, { 0.56, 0.4, -0.7, 0.4 }, { 0.85 } }, right = { { 0.1, 0.7, 0.2, 0.6 }, { 0.3, 0.8, 0.1, 0.4 }, { 0.56, 0.4, -0.7, 0.4 }, { 0.85 } }, claws = { { 0.08, -0.5, -0.5 }, { 0.5, 0.4, 0.4 }, { 0.85 } }, hem = { { 0.1, 0.4 }, { 0.5, 0 } }, glow = { { 0.08, 0.2 }, { 0.3, 0.9 }, { 0.42, 0.45 }, { 0.85, 1 } },
	},
	-- Sinks to the ground, held up by its claws, until it floats again
	reel = {
		to = 2.1, back = 0.7, sway = 0.6, down = true,
		float = { { 0.1, 1 }, { 0.42, 0 }, { 1.7, 0 }, { 2.1, 0.6 } }, hips = { { 0.08, 0, 0.3, -0.8, 10, -24 }, { 0.24, 0, 0, -0.7, 8, -4 }, { 0.46, 0, -1.75, 0, 4, 18 }, { 0.58, 0, -1.6, 0, 4, 15 }, { 1.65, 0, -1.7, 0, 4, 18 }, { 2.1, 0, -0.5, 0, 4, 10 } },
		chest = { { 0.08, 14, -18, -6 }, { 0.26, 4, 6 }, { 0.48, -6, 32 }, { 1.65, -6, 29 }, { 2.1, 0, 16 } }, head = { { 0.08, 10, -22 }, { 0.48, 0, 38, 8 }, { 1.3, 0, 32, 12 }, { 1.75, 0, 2 }, { 2.1 } },
		left = { { 0.1, 0.7, 0.2, 0.6 }, { 0.46, 0.34, -0.66, 0.62, 10, 0, -30 }, { 1.65, 0.34, -0.68, 0.6, 10, 0, -30 }, { 2.1 } }, right = { { 0.1, 0.76, 0.26, 0.5 }, { 0.46, 0.3, -0.62, 0.68, 10, 0, -30 }, { 1.65, 0.3, -0.64, 0.66, 10, 0, -30 }, { 2.1 } },
		claws = { { 0.1, -0.5, -0.5 }, { 0.46, 0.1, 0.1 }, { 1.65, 0.2, 0.2 }, { 2.1 } }, hem = { { 0.46, 0.3 }, { 1.7, 0.2 }, { 2.1, 0 } }, glow = { { 0.08, 0.15 }, { 0.3, 0.7 }, { 0.46, 0.25 }, { 1, 0.6 }, { 1.4, 0.35 }, { 2.1, 1 } },
	},
	-- Something heavy on its head
	crushed = {
		to = 0.6, back = 0.45, down = true,
		float = { { 0.06, 0 }, { 0.3, 0 }, { 0.6, 0.6 } }, hips = { { 0.06, 0, -1.5, 0, 0, 8 }, { 0.2, 0, -1.8, 0, 0, 12 }, { 0.6, 0, -0.5, 0, 0, 6 } }, chest = { { 0.06, 0, 20 }, { 0.2, 0, 28 }, { 0.6, 0, 10 } }, head = { { 0.06, 0, 30 }, { 0.22, 0, 36 }, { 0.6, 0, 8 } },
		left = { { 0.08, 0.86, 0.2, 0.3 }, { 0.6 } }, right = { { 0.08, 0.86, 0.24, 0.3 }, { 0.6 } }, claws = { { 0.08, -0.5, -0.5 }, { 0.6 } }, hem = { { 0.08, 0.9 }, { 0.6, 0 } }, glow = { { 0.06, 0.2 }, { 0.6, 1 } },
	},
	-- Something pulls at it: its robe and its arms are there first
	drawn = {
		to = 1.2, back = 0.5, sway = 0.6, down = true,
		hips = { { 0.22, 0, 0.1, 0.3, 0, 30 }, { 0.6, 0, 0.3, -0.1, 0, 18 }, { 1.2, 0, 0.1, 0, 0, 22 } }, chest = { { 0.22, 0, 20 }, { 0.6, 0, 24 }, { 1.2, 0, 20 } }, head = { { 0.22, 0, 10 }, { 0.6, 0, -8 }, { 1.2, 0, 0 } },
		left = { { 0.24, 0.2, 0, 0.96 }, { 0.6, 0.16, 0.14, 0.96 }, { 1.2, 0.2, 0, 0.94 } }, right = { { 0.28, 0.26, 0, 0.94 }, { 0.7, 0.2, 0.18, 0.94 }, { 1.2, 0.26, 0, 0.92 } }, claws = { { 0.24, -0.4, -0.4 }, { 0.7, 0.4, 0.4 }, { 1.2, -0.2, -0.2 } }, glow = { { 0.3, 0.5 }, { 1.2, 0.8 } },
	},
	-- Curls up around its heart until that bursts. Then there is nobody in the robe any more
	fall = {
		to = 9, down = true, sway = 0,
		float = { { 0.52, 1 }, { 0.8, 0 } },
		hips = { { 0.08, 0, 0.4, -0.7, 8, -24 }, { 0.32, 0, 0.5, 0, 0, 6 }, { 0.54, 0, 0.6, 0, 0, 10 }, { 0.72, 0, -0.9, 0, 0, 8 }, { 0.9, 0, -2.6, 0, 6, 14 }, { 1.05, 0, -2.75, 0, 8, 18 } },
		chest = { { 0.08, 14, -20 }, { 0.34, 0, 36 }, { 0.54, 0, 42 }, { 0.64, 0, 20 }, { 0.95, -10, 50, 10 }, { 1.1, -10, 60, 12 } }, head = { { 0.08, 10, -24 }, { 0.34, 0, 40 }, { 0.54, 0, 46 }, { 0.62, 0, 0 }, { 0.95, 0, 60, 16 }, { 1.1, 0, 74, 20 } },
		left = { { 0.1, 0.8, 0.3, 0.4 }, { 0.34, -0.36, -0.36, 0.6, 10 }, { 0.54, -0.4, -0.38, 0.58, 10 }, { 0.62, 0.8, 0.1, 0.3 }, { 0.9, 0.7, 0.3, 0.5, 0, 0, 40 }, { 1.05, 0.7, 0.1, 0.66, 0, 0, 40 } }, right = { { 0.1, 0.8, 0.36, 0.3 }, { 0.34, -0.36, -0.2, 0.62, 10 }, { 0.54, -0.4, -0.24, 0.6, 10 }, { 0.62, 0.8, 0.2, 0.3 }, { 0.9, 0.8, 0.3, 0.3, 0, 0, 40 }, { 1.05, 0.86, 0.1, 0.4, 0, 0, 40 } },
		claws = { { 0.1, -0.5, -0.5 }, { 0.34, 0.6, 0.6 }, { 0.62, -0.5, -0.5 }, { 1.05, 0.3, 0.3 } }, hem = { { 0.34, -0.2 }, { 0.54, -0.3 }, { 0.64, 0.7 }, { 1, 0.4 } },
		glow = { { 0.08, 0.2 }, { 0.3, 1.6 }, { 0.38, 0.8 }, { 0.54, 4 }, { 0.6, 0 } },
	},
}

---- Cloth

-- Chains of bones: ten strips of the robe, two ribbons behind and the ends of the sleeves. on: the bone that they hang on,
-- hang: how much they hang straight down instead of going along with it, speed, damping, calm: see Spring, wave: how far they
-- move by themselves
local MOST = math.rad(62) -- how far a link gets away from how it would hang

local function addChain(self, list, names, on, info)
	local rest, links = self.rest, {}
	for i, name in names do
		local ending = rest[names[i + 1] or ""] or rest[name] * 2 - rest[names[i - 1]]
		links[i] = { bone = name, way = (ending - rest[name]).Unit, long = (ending - rest[name]).Magnitude, spring = {} }
	end
	local flat = rest[names[1]] * v3(1, 0, 1)
	local out = flat.Magnitude > 0.1 and flat.Unit or v3(0, 0, -1)
	table.insert(list, { links = links, on = on, out = out, side = out:Cross(up), start = rest[names[1]] - rest[on], info = info, phase = #list * 2.1 })
end

local function weave(self)
	local list = {}
	for k = 0, 9 do addChain(self, list, { `Hem{k}A`, `Hem{k}B`, `Hem{k}C` }, "Waist", { hang = 0.62, speed = 13, damping = 0.42, calm = 0.62, wave = 0.055 }) end
	for _, side in { "Right", "Left" } do
		addChain(self, list, { side .. "StripA", side .. "StripB", side .. "StripC" }, "Waist", { hang = 0.6, speed = 10, damping = 0.32, calm = 0.4, wave = 0.1 })
		addChain(self, list, { side .. "SleeveA", side .. "SleeveB" }, side .. "LowerArm", { hang = 0.86, speed = 14, damping = 0.4, calm = 0.6, wave = 0.05 })
	end
	return list
end

local function swing(self, chain, now, dt, spread)
	local info, base, springs = chain.info, self.now[chain.on], self.springs
	local at = base * chain.start
	local facing = base.LookVector * v3(1, 0, 1)
	local upright = facing.Magnitude > 0.1 and CFrame.lookAlong(Vector3.zero, facing.Unit) or CFrame.identity
	local out, side, drag = upright * chain.out, upright * chain.side, Vector3.zero
	for i, link in chain.links do
		local along = base:VectorToWorldSpace(link.way)
		local hanging = info.hang > 0.8 and -up or upright * link.way
		local rock = now * 2.2 + chain.phase - i * 0.9
		local goal = along:Lerp(hanging, info.hang) + drag * 0.6 + out * (spread * 0.4 + info.wave * i * math.sin(rock)) + side * info.wave * i * math.sin(rock * 0.77 + 2)
		goal = goal.Unit
		springs[link] = springs[link] or {}
		local point = self.frame:PointToObjectSpace(follow(springs[link], self.frame * (at + goal * link.long), dt, info.speed - i * 1.6, info.damping, info.calm))
		local way = (point - at).Unit
		local away = math.acos(math.clamp(goal:Dot(way), -1, 1))
		if away > MOST then way = goal:Lerp(way, MOST / away).Unit end
		drag = way - goal
		-- What would be under the ground lies on it instead
		local high = at.Y + self.away.Y - 0.05 * i
		if link.long * -way.Y > high then
			local flat = way * v3(1, 0, 1) + out * 0.05
			local down = math.clamp(high / link.long, -0.3, 1)
			way = flat.Unit * math.sqrt(1 - down * down) - up * down
		end
		self:put(link.bone, at, Limbs.arc(along, way) * base.Rotation)
		at += way * link.long
	end
end

---- From numbers to bones

function Shade.pose(self, values, now, dt)
	local hips, chest, claws = values.hips, values.chest, values.claws
	local hipTurn = Limbs.turned(hips[4], hips[5], hips[6])
	local floats = math.max(0, values.float[1]) * (FLOAT + BOB * math.sin(now * 1.75 + self.phase))
	self:put("Waist", self.rest.Waist + v3(hips[1], hips[2] + floats, -hips[3]), hipTurn)
	local chestTurn = hipTurn * Limbs.turned(chest[1], chest[2], chest[3])
	self:hang("Chest", "Waist", chestTurn)
	local headTurn = Limbs.turned(values.head[1], values.head[2], values.head[3]):Lerp(chestTurn, LOOK)
	self:hang("Head", "Chest", headTurn)
	self:hang("Mask", "Head", headTurn)
	for out, side in { [-1] = "Left", [1] = "Right" } do
		local palm = v3(-0.45 * out, -0.25, -1)
		local _, _, hand = self:arm(out, values[string.lower(side)], "Chest", chestTurn, palm)
		-- The fingers are never quite still
		local second = self.limbs[side .. "UpperArm"].second
		local axis = second:Cross(Limbs.square(palm, second, up))
		local closed = claws[out > 0 and 2 or 1] + 0.09 * math.sin(now * 1.9 + self.phase + out)
		local function close(degrees) return hand * CFrame.fromAxisAngle(axis, math.rad(closed * degrees)) end
		self:hang(side .. "FingersA", side .. "Hand", close(46))
		self:hang(side .. "FingersB", side .. "FingersA", close(104))
		self:hang(side .. "Thumb", side .. "Hand", close(40))
	end
	self.cloth = self.cloth or weave(self)
	for _, chain in self.cloth do swing(self, chain, now, dt, chain.on == "Waist" and values.hem[1] or 0) end
end

---- The end

Shade.blocks = { Mask = { v3(0, 0.16, 0.06), v3(0.55, 0.9, 0.22) } }

function Shade.fall(self)
	self:play("fall", true)
	local act = self.act
	local function later(seconds, what)
		task.delay(seconds, function() if self.act == act and self.model.Parent then what() end end)
	end
	later(0.3, function() Effects.gather(self:where("Chest") + up * 0.6, HEART, 3.4, 0.3) end)
	later(0.56, function() -- its heart bursts, and the mask comes off
		local heart = self:where("Chest") + up * 0.5
		Effects.burst(heart, "star", HEART, 1, 0.45)
		Effects.burst(heart, "shard", HEART, 12, 0.7)
		Effects.burst(heart, "sparkle", HEART, 16, 0.9)
		CameraRig.shake = math.max(CameraRig.shake, 0.4)
		self:drop("Mask", v3(0.8, 9, -4), v3(-5, 1, 2))
	end)
	later(1.42, function() Effects.burst(self.frame * self.loose.Mask.at + up * 0.3, "shard", BONE, 14, 0.7) end) -- it breaks
	return 1.45
end

return Shade
