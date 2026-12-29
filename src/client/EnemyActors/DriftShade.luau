-- A robe that floats, with claws, a mask and a crystal heart, and nobody in it. Its cloth hangs on springs and lags behind
-- whatever it does. See EnemyActors.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require(script.Parent.Parent.Audio)
local CameraRig = require(script.Parent.Parent.CameraRig)
local Effects = require(script.Parent.Parent.Effects)
local Limbs = require(script.Parent.Parent.Limbs)
local follow = require(script.Parent.Parent.Spring)
local Strokes = require(script.Parent.Parent.Strokes)
local Splinter = ReplicatedStorage.Shared.Models.Strokes.Splinter

local v3, up = Vector3.new, Vector3.yAxis

local Shade = {
	breath = 3.8, restless = 1.1, dust = Color3.fromRGB(230, 214, 240), heart = Color3.fromRGB(255, 110, 235),
	lamp = { on = "Chest", at = v3(0, -0.8, -2.2), color = Color3.fromRGB(196, 150, 255), bright = 0.4, range = 7, halo = 5 }, -- of its heart
}

local LOOK = 0.2 -- how much the head goes along with the chest
local FLOAT, BOB = 0.66, 0.2 -- how high it floats, and how much that goes up and down, in studs
local BONE = Color3.fromRGB(240, 226, 240)

-- float { share }: 0 is on the ground. hem { spread }: how far the robe opens at the bottom
Shade.stance = {
	body = { 0, 0, 0, 0, 0, 0 }, hips = { 0, 0, 0, 4, 2, 0 }, chest = { -4, 8, 0 }, head = { 0, 5, 0 },
	left = { 0.62, -0.62, 0.3, 0, 0, 10, 0 }, right = { 0.6, -0.58, 0.36, 0, 0, 10, 0 }, claws = { 0.12, 0.12 },
	float = { 1 }, hem = { 0 }, glow = { 1 },
}
-- Leans away from whoever aims at it and looks past its raised claws
Shade.guard = { hips = { 0, 0.15, -0.35, 16, -4, 0 }, chest = { -10, 8, 0 }, head = { -6, 2, 8 }, left = { 0.42, 0.05, 0.74, 10, 10, -10 }, right = { 0.66, -0.3, 0.5, 0, 0, 10 }, claws = { -0.4, -0.4 }, hem = { 0.35 }, glow = { 1.3 } }
Shade.idles = { "fidget", "beckon", "whirl" }

Shade.acts = {
	-- Curls up around its heart, then throws its robe open
	taunt = {
		to = 1.25, back = 0.6, sway = 0.4, cues = { { 0.05, sound = "ghost.breath" }, { 0.46, sound = "ghost.cloth", burst = "sparkle", at = "Chest", count = 12, size = 0.7 } },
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
	-- Holds a claw out to them, palm up, and asks them twice to come nearer
	beckon = {
		to = 2, back = 0.8, sway = 0.8, cues = { { 0.4, sound = "ghost.breath", volume = 0.4 } },
		hips = { { 0.45, 0, 0.15, 0.2, -10, 6 }, { 1.5, 0, 0.1, 0.2, -10, 6 }, { 2 } }, chest = { { 0.45, -14, 8 }, { 1.5, -14, 8 }, { 2 } }, head = { { 0.45, 0, 4, -12 }, { 1.1, 0, 6, -16 }, { 1.6, 0, 4, 8 }, { 2 } },
		right = { { 0.45, 0.26, 0.02, 0.92, 10, 100, -10 }, { 0.75, 0.24, 0.06, 0.84, 10, 100, 0 }, { 0.95, 0.26, 0.02, 0.92, 10, 100, -10 }, { 1.25, 0.24, 0.08, 0.8, 10, 100, 0 }, { 1.5, 0.26, 0, 0.88, 10, 90, -10 }, { 2 } }, left = { { 0.5, 0.7, -0.5, 0.1, 0, 0, 10 }, { 1.5, 0.7, -0.5, 0.1, 0, 0, 10 }, { 2 } },
		claws = { { 0.45, 0.1, -0.3 }, { 0.72, 0.1, 0.8 }, { 0.95, 0.1, -0.3 }, { 1.25, 0.1, 0.9 }, { 1.5, 0.1, -0.2 }, { 2 } }, glow = { { 0.72, 1.4 }, { 1.25, 1.8 }, { 2, 1 } },
	},
	-- Turns round once, so that its robe flies
	whirl = {
		to = 1.6, back = 0.7, sway = 0.6, cues = { { 0.16, sound = "ghost.cloth", volume = 0.5 } },
		body = { { 0.16, 0, 0, 0, -16 }, { 0.8, 0, 0, 0, 372 }, { 1, 0, 0, 0, 360 }, { 1.6, 0, 0, 0, 360 } }, hips = { { 0.16, 0, -0.2, 0, 4, 6 }, { 0.5, 0, 0.75, 0, 4, 0, 6 }, { 0.9, 0, 0.3, 0, 4, 4 }, { 1.6 } }, chest = { { 0.16, 10, 10 }, { 0.6, -10, -4 }, { 1, 0, 10 }, { 1.6 } }, head = { { 0.16, 10, 8 }, { 0.7, -8, 4 }, { 1, 0, 8, 10 }, { 1.6 } },
		left = { { 0.2, 0.2, -0.4, 0.6 }, { 0.5, 0.94, 0.04, 0.1, 0, 0, -10 }, { 0.8, 0.9, 0, 0.14, 0, 0, -10 }, { 1.1, 0.7, -0.5, 0.3 }, { 1.6 } }, right = { { 0.2, 0.2, -0.36, 0.6 }, { 0.5, 0.94, 0.08, 0.1, 0, 0, -10 }, { 0.8, 0.9, 0.04, 0.14, 0, 0, -10 }, { 1.1, 0.7, -0.46, 0.3 }, { 1.6 } },
		claws = { { 0.4, -0.4, -0.4 }, { 1, 0, 0 }, { 1.6 } }, hem = { { 0.16, 0 }, { 0.5, 1 }, { 0.85, 0.9 }, { 1.2, 0.1 }, { 1.6 } }, glow = { { 0.5, 1.8 }, { 1.6, 1 } },
	},
	-- Rises out of the ground turning, wrapped up in its own arms, and then throws them open and looks at them with its head tilted
	greet = {
		to = 1.45, back = 0.55, sway = 0.3, cues = { { 0.02, sound = "ghost.breath" }, { 0.5, sound = "ghost.cloth", burst = "sparkle", at = "Chest", count = 12, size = 0.7 } },
		body = { { 0.01, 0, 0, 0, -170 }, { 0.5, 0, 0, 0, 8 }, { 0.7 }, { 1.45 } }, float = { { 0.01, 0 }, { 0.4, 1 } },
		hips = { { 0.01, 0, -8.6, 0, 0, 4 }, { 0.42, 0, 1, 0, 0, 0 }, { 0.6, 0, 0.8, 0.1, 0, -8 }, { 0.95, 0, 0.5, 0.1, 0, -5 }, { 1.45 } }, chest = { { 0.01, 0, 26 }, { 0.42, 0, 24 }, { 0.6, 0, -16 }, { 0.95, 0, -11 }, { 1.45 } }, head = { { 0.01, 0, 34 }, { 0.42, 0, 30 }, { 0.6, 0, -6, 4 }, { 0.85, 0, 4, 16 }, { 1.45, 0, 5, 8 } },
		left = { { 0.01, -0.38, -0.16, 0.66, 10 }, { 0.42, -0.38, -0.16, 0.66, 10 }, { 0.6, 0.92, 0.3, 0.12, 0, 0, -10 }, { 0.95, 0.94, 0.2, 0.14, 0, 0, -10 }, { 1.45, 0.72, -0.5, 0.28 } }, right = { { 0.01, -0.38, -0.02, 0.66, 10 }, { 0.42, -0.38, -0.02, 0.66, 10 }, { 0.6, 0.92, 0.34, 0.12, 0, 0, -10 }, { 0.95, 0.94, 0.24, 0.14, 0, 0, -10 }, { 1.45, 0.7, -0.46, 0.3 } },
		claws = { { 0.01, 0.6, 0.6 }, { 0.42, 0.6, 0.6 }, { 0.58, -0.5, -0.5 }, { 0.95, -0.4, -0.4 }, { 1.45, 0, 0 } }, hem = { { 0.01, -0.3 }, { 0.4, -0.1 }, { 0.6, 0.4 }, { 1.2, 0.2 } }, glow = { { 0.01, 0.2 }, { 0.42, 0.6 }, { 0.58, 3 }, { 1.1, 1.3 }, { 1.45, 1 } },
	},

	-- Dives at somebody: low over the ground, its claws behind it
	glide = {
		to = 0.6, sway = 0,
		hips = { { 0.12, 0, 0.5, -0.4, 0, -12 }, { 0.3, 0, -0.5, 0.2, 14, 44 }, { 0.6, 0, -0.55, 0.3, 26, 40 } }, chest = { { 0.12, 0, -8 }, { 0.3, 8, 14 }, { 0.6, 16, 8 } }, head = { { 0.12, 0, 4 }, { 0.3, 0, 8 }, { 0.6, 0, 6 } },
		left = { { 0.12, 0.6, -0.1, 0.5 }, { 0.32, 0.6, -0.1, -0.7 }, { 0.6, 0.3, -0.3, 0.6 } }, right = { { 0.12, 0.6, -0.1, 0.5 }, { 0.32, 0.6, 0, -0.7 }, { 0.6, 0.72, 0.5, -0.4 } }, claws = { { 0.2, -0.4, -0.4 }, { 0.6, -0.3, -0.4 } }, glow = { { 0.4, 1.8 } },
	},
	-- Its right claw goes up behind it, comes down on somebody's chest and tears through it. The same swing throws it back, with
	-- its arms open and its robe before it
	basic = {
		hit = 0.24, to = 1, back = 0.5, sway = 0,
		hips = { { 0.12, 0, 0.5, -0.1, 34, 2 }, { 0.17, 0, 0.45, 0.1, 30, 6 }, { 0.24, 0, -0.25, 0.7, -24, 22 }, { 0.33, 0, -0.7, 0.8, -48, 28 }, { 0.5, 0, 0.5, -0.4, -14, -18 }, { 0.7, 0, 0.4, -0.2, -6, -10 }, { 1 } },
		chest = { { 0.12, 30, -20 }, { 0.17, 28, -16 }, { 0.24, -28, 12 }, { 0.33, -44, 26 }, { 0.5, -14, -14 }, { 0.7, -8, -6 }, { 1 } }, head = { { 0.12, 0, 0 }, { 0.24, 0, 8 }, { 0.33, 0, 12 }, { 0.5, 0, 6, 6 }, { 0.75, 0, 8, 14 }, { 1, 0, 6, 8 } },
		right = { { 0.12, 0.56, 0.86, -0.3, 0, 0, -30 }, { 0.17, 0.5, 0.9, -0.1, 0, 0, -30 }, { 0.205, 0.3, 0.7, 0.62, 0, 0, 0 }, { 0.24, -0.02, 0.12, 0.98, 0, 0, 24 }, { 0.33, -0.62, -0.56, 0.46, 0, 0, 20 }, { 0.5, 0.86, -0.16, 0.36 }, { 0.75, 0.9, -0.2, 0.24 }, { 1 } },
		left = { { 0.12, 0.34, -0.1, 0.84 }, { 0.24, 0.84, -0.1, -0.4 }, { 0.33, 0.8, 0.2, -0.56 }, { 0.5, 0.9, 0, 0.3 }, { 0.75, 0.88, -0.14, 0.26 }, { 1 } },
		claws = { { 0.12, 0, -0.5 }, { 0.22, 0, -0.4 }, { 0.26, 0, 0.3 }, { 0.36, 0, 0.8 }, { 0.5, -0.5, -0.5 }, { 0.75, -0.4, -0.2 }, { 1 } }, hem = { { 0.14, 0.6 }, { 0.3, 0 }, { 0.5, 1 }, { 1, 0.1 } }, glow = { { 0.12, 1.6 }, { 0.24, 2 }, { 0.6, 1.2 }, { 1, 1 } },
	},
	-- Backwards to its place, its arms before its face
	back = {
		to = 0.75, back = 0.45, sway = 0,
		hips = { { 0.14, 0, -0.2, 0, 0, 20 }, { 0.32, 0, 0.7, 0, 0, -18 }, { 0.55, 0, 0.2, 0, 0, -12 }, { 0.75, 0, -0.25, 0, 0, 4 } }, chest = { { 0.14, 0, 16 }, { 0.32, 0, -4 }, { 0.75, 0, 10 } }, head = { { 0.32, 0, 4 }, { 0.75, 0, 6 } },
		left = { { 0.14, -0.2, -0.1, 0.8 }, { 0.32, 0.3, -0.1, 0.9 }, { 0.56, 0.6, -0.2, 0.7 }, { 0.75, 0.66, -0.5, 0.4 } }, right = { { 0.14, -0.2, -0.1, 0.8 }, { 0.32, 0.3, -0.06, 0.9 }, { 0.56, 0.6, -0.16, 0.7 }, { 0.75, 0.66, -0.46, 0.4 } }, claws = { { 0.3, -0.2, -0.2 }, { 0.75, 0, 0 } }, hem = { { 0.5, 0 }, { 0.68, 0.5 }, { 0.75, 0.4 } },
	},

	-- Rises with its arms wide open, and holds something dark before its belly, between one claw on the left of it and one on the
	-- right. It looks down on that
	gather = {
		to = 0.8, sway = 0.3,
		hips = { { 0.16, 0, -0.5, 0, 0, 10 }, { 0.38, 0, 0.6, 0, 0, -8 }, { 0.8, 0, 0.7, 0, 0, -3 } }, chest = { { 0.16, 0, 18 }, { 0.38, 0, -16 }, { 0.8, 0, 4 } }, head = { { 0.16, 0, 20 }, { 0.38, 0, 0 }, { 0.8, 0, 22, 5 } },
		left = { { 0.16, 0.1, -0.7, 0.5 }, { 0.34, 0.92, 0.1, 0.1, 0, 0, -10 }, { 0.52, 0.5, -0.76, 0.46, 10, 50 }, { 0.8, 0.42, -0.8, 0.46, 10, 50 } }, right = { { 0.16, 0.1, -0.7, 0.5 }, { 0.34, 0.92, 0.14, 0.1, 0, 0, -10 }, { 0.52, 0.5, -0.72, 0.48, 10, 50 }, { 0.8, 0.42, -0.76, 0.48, 10, 50 } },
		claws = { { 0.16, 0.5, 0.5 }, { 0.42, -0.5, -0.5 }, { 0.8, 0.15, 0.15 } }, hem = { { 0.16, 0 }, { 0.46, 0.8 }, { 0.8, 0.4 } }, glow = { { 0.16, 0.6 }, { 0.8, 2.8 } },
	},
	-- Throws it
	cast = {
		hit = 0.1, to = 0.4, sway = 0,
		hips = { { 0.1, 0, 1.2, 0.5, 0, 16 }, { 0.4, 0, 1, 0.5, 0, 18 } }, chest = { { 0.05, 0, -6 }, { 0.12, 0, 20 }, { 0.4, 0, 18 } }, head = { { 0.12, 0, 6 } },
		left = { { 0.04, 0.4, -0.7, 0.2, 20, 50 }, { 0.12, 0.24, -0.3, 0.94, 10, 30, -40 }, { 0.4, 0.3, -0.2, 0.94, 10, 30, -40 } }, right = { { 0.04, 0.4, -0.7, 0.2, 20, 50 }, { 0.12, 0.24, -0.26, 0.94, 10, 30, -40 }, { 0.4, 0.3, -0.16, 0.94, 10, 30, -40 } },
		claws = { { 0.1, -0.5, -0.5 }, { 0.4, -0.4, -0.4 } }, hem = { { 0.1, 0 }, { 0.3, 0.5 } }, glow = { { 0.1, 3 }, { 0.4, 1.6 } },
	},
	-- Glides after what it has thrown and holds one claw out to it, while that grows. When it closes the claw and tears it back,
	-- the dark thing bursts
	skill = {
		hit = 0.44, to = 1.05, back = 0.5, sway = 0.1,
		hips = { { 0, 0, -0.2, 0.3, 10, 30 }, { 0.16, 0, 0.3, 0, -20, 4 }, { 0.38, 0, 0.5, 0.1, -24, -2 }, { 0.44, 0, 0.1, -0.2, 14, -10 }, { 0.7, 0, 0.3, -0.2, 10, -6 }, { 1.05 } },
		chest = { { 0, 6, 12 }, { 0.16, -20, -2 }, { 0.38, -26, -8 }, { 0.44, 18, -10 }, { 0.7, 14, -8 }, { 1.05 } }, head = { { 0, 0, 6 }, { 0.16, 0, 4 }, { 0.38, 0, 0, 6 }, { 0.46, 0, 10, 0 }, { 0.7, 0, 6, 16 }, { 1.05, 0, 5, 6 } },
		right = { { 0, 0.4, -0.2, 0.5 }, { 0.16, 0.1, 0.14, 0.98, 10, 30, -20 }, { 0.38, 0.06, 0.22, 0.98, 10, 30, -20 }, { 0.44, 0.4, 0.1, 0.5, 20, 60, 20 }, { 0.7, 0.42, 0.06, 0.46, 20, 70, 20 }, { 1.05 } }, left = { { 0, 0.5, -0.4, 0.4 }, { 0.16, 0.8, -0.3, -0.3 }, { 0.38, 0.84, -0.2, -0.4 }, { 0.46, 0.7, -0.4, 0.2 }, { 1.05 } },
		claws = { { 0, 0, -0.3 }, { 0.16, -0.2, -0.5 }, { 0.39, -0.3, -0.5 }, { 0.44, 0.3, 1 }, { 0.75, 0.2, 1 }, { 1.05 } }, hem = { { 0.16, 0.1 }, { 0.38, 0.4 }, { 0.5, 1 }, { 1.05, 0.1 } }, glow = { { 0, 2 }, { 0.38, 3.2 }, { 0.5, 1.8 }, { 1.05, 1 } },
	},

	hurt = {
		to = 0.76, back = 0.35,
		hips = { { 0.07, 0, 0.15, -0.38, 8, -14 }, { 0.32, 0, 0.05, -0.42, 9, -8 }, { 0.52, 0, -0.2, -0.1, 4, 5 }, { 0.76 } }, chest = { { 0.07, 12, -16, -7 }, { 0.32, 9, -8, -5 }, { 0.52, 0, 14 }, { 0.76 } }, head = { { 0.07, 18, -18, 11 }, { 0.32, 13, -6, 9 }, { 0.52, 5, 14, 3 }, { 0.76 } },
		left = { { 0.09, 0.62, -0.1, 0.66 }, { 0.32, 0.68, -0.06, 0.56 }, { 0.52, 0.42, -0.6, 0.4 }, { 0.76 } }, right = { { 0.09, 0.66, -0.16, 0.6 }, { 0.32, 0.72, -0.1, 0.48 }, { 0.52, 0.44, -0.6, 0.4 }, { 0.76 } }, claws = { { 0.07, -0.4, -0.4 }, { 0.32, -0.3, -0.3 }, { 0.76 } }, hem = { { 0.1, 0.3 }, { 0.5, 0 } }, glow = { { 0.07, 0.35 }, { 0.32, 0.6 }, { 0.76, 1 } },
	},
	-- Blown back, with its claws dragging behind
	stagger = {
		to = 0.85, back = 0.45, cues = { { 0.02, sound = "ghost.hurt" } },
		hips = { { 0.08, 0, 0.3, -0.7, 16, -22, 6 }, { 0.28, 0, 0.1, -0.9, 20, -10, 6 }, { 0.5, 0, -0.45, -0.3, 8, 14 }, { 0.85 } }, chest = { { 0.08, 22, -18, -10 }, { 0.3, 12, 12, -4 }, { 0.52, 0, 24 }, { 0.85 } }, head = { { 0.08, 24, -20, 14 }, { 0.32, 10, 18, 8 }, { 0.56, 0, 22, -4 }, { 0.85 } },
		left = { { 0.1, 0.5, 0.1, 0.84 }, { 0.3, 0.66, 0, 0.7 }, { 0.56, 0.4, -0.7, 0.4 }, { 0.85 } }, right = { { 0.1, 0.7, 0.2, 0.6 }, { 0.3, 0.8, 0.1, 0.4 }, { 0.56, 0.4, -0.7, 0.4 }, { 0.85 } }, claws = { { 0.08, -0.5, -0.5 }, { 0.5, 0.4, 0.4 }, { 0.85 } }, hem = { { 0.1, 0.4 }, { 0.5, 0 } }, glow = { { 0.08, 0.2 }, { 0.3, 0.9 }, { 0.42, 0.45 }, { 0.85, 1 } },
	},
	-- Sinks to the ground, held up by its claws, until it floats again
	reel = {
		to = 2.1, back = 0.7, sway = 0.6, down = true, cues = { { 0.02, sound = "ghost.hurt", pitch = 0.85 } },
		float = { { 0.1, 1 }, { 0.42, 0 }, { 1.7, 0 }, { 2.1, 0.6 } }, hips = { { 0.08, 0, 0.3, -0.8, 10, -24 }, { 0.24, 0, 0, -0.7, 8, -4 }, { 0.46, 0, -1.75, 0, 4, 18 }, { 0.58, 0, -1.6, 0, 4, 15 }, { 1.65, 0, -1.7, 0, 4, 18 }, { 2.1, 0, -0.5, 0, 4, 10 } },
		chest = { { 0.08, 14, -18, -6 }, { 0.26, 4, 6 }, { 0.48, -6, 32 }, { 1.65, -6, 29 }, { 2.1, 0, 16 } }, head = { { 0.08, 10, -22 }, { 0.48, 0, 38, 8 }, { 1.3, 0, 32, 12 }, { 1.75, 0, 2 }, { 2.1 } },
		left = { { 0.1, 0.7, 0.2, 0.6 }, { 0.46, 0.34, -0.66, 0.62, 10, 0, -30 }, { 1.65, 0.34, -0.68, 0.6, 10, 0, -30 }, { 2.1 } }, right = { { 0.1, 0.76, 0.26, 0.5 }, { 0.46, 0.3, -0.62, 0.68, 10, 0, -30 }, { 1.65, 0.3, -0.64, 0.66, 10, 0, -30 }, { 2.1 } },
		claws = { { 0.1, -0.5, -0.5 }, { 0.46, 0.1, 0.1 }, { 1.65, 0.2, 0.2 }, { 2.1 } }, hem = { { 0.46, 0.3 }, { 1.7, 0.2 }, { 2.1, 0 } }, glow = { { 0.08, 0.15 }, { 0.3, 0.7 }, { 0.46, 0.25 }, { 1, 0.6 }, { 1.4, 0.35 }, { 2.1, 1 } },
	},
	-- It looks up at what is coming down, and hides behind its claws
	brace = {
		to = 1.6, back = 0.6, sway = 0.5,
		hips = { { 0.2, 0, 0.1, -0.2, 0, -12 }, { 0.6, 0, -0.5, -0.3, 0, -6 }, { 1.6, 0, -0.7, -0.3, 0, -4 } }, chest = { { 0.2, 0, -10 }, { 0.6, 0, -2 }, { 1.6, 0, 4 } }, head = { { 0.18, 0, -34 }, { 0.6, 0, -20 }, { 1.6, 0, -14 } },
		left = { { 0.24, 0.7, 0, 0.5 }, { 0.6, 0.1, 0.7, 0.6 }, { 1.6, 0.08, 0.66, 0.6 } }, right = { { 0.28, 0.7, 0.1, 0.4 }, { 0.66, 0.24, 0.8, 0.46 }, { 1.6, 0.2, 0.76, 0.46 } },
		claws = { { 0.24, -0.5, -0.5 }, { 1.6, -0.5, -0.5 } }, hem = { { 0.3, 0.5 }, { 1.6, 0.1 } }, glow = { { 0.2, 0.6 }, { 1.6, 1.4 } },
	},
	-- Struck from below: off the ground, with its face to the sky
	lifted = {
		to = 0.66, back = 0.45,
		hips = { { 0.05, 0, 0.7, -0.2, 0, -12 }, { 0.24, 0, 0.9, -0.3, 0, -14 }, { 0.66 } }, chest = { { 0.05, 0, -14 }, { 0.24, 0, -20 }, { 0.66 } }, head = { { 0.05, 0, -40 }, { 0.24, 0, -34 }, { 0.66 } },
		left = { { 0.08, 0.6, -0.5, 0.4 }, { 0.26, 0.84, 0.1, 0.2 }, { 0.66 } }, right = { { 0.08, 0.6, -0.5, 0.36 }, { 0.26, 0.84, 0.14, 0.16 }, { 0.66 } }, claws = { { 0.08, -0.5, -0.5 }, { 0.66 } }, hem = { { 0.08, 0 }, { 0.3, 0.7 }, { 0.66, 0.1 } }, glow = { { 0.05, 0.3 }, { 0.66, 1 } },
	},
	-- Pushed back: bent around what pushes it, its claws and its robe trail in front of it
	shoved = {
		to = 1.1, back = 0.5, down = true,
		float = { { 0.05, 0.6 }, { 0.5, 0.4 }, { 1.1, 1 } }, hips = { { 0.05, 0, 0, -0.9, 0, 18 }, { 0.2, 0, -0.3, -0.8, 0, 14 }, { 0.5, 0, -0.5, -0.4, 0, 14 }, { 1.1 } }, chest = { { 0.05, 0, 32 }, { 0.2, 0, 26 }, { 0.5, 0, 22 }, { 1.1 } }, head = { { 0.05, 0, 28 }, { 0.22, 0, 6 }, { 0.5, 0, 0 }, { 1.1 } },
		left = { { 0.07, 0.2, 0, 0.96 }, { 0.24, 0.4, -0.2, 0.8 }, { 0.5, 0.5, -0.6, 0.5 }, { 1.1 } }, right = { { 0.07, 0.24, 0.06, 0.94 }, { 0.24, 0.44, -0.14, 0.78 }, { 0.5, 0.52, -0.58, 0.46 }, { 1.1 } }, claws = { { 0.07, -0.5, -0.5 }, { 0.5, 0.4, 0.4 }, { 1.1 } }, hem = { { 0.1, 0.6 }, { 0.5, 0.2 }, { 1.1, 0 } }, glow = { { 0.05, 0.2 }, { 0.3, 0.8 }, { 0.42, 0.4 }, { 1.1, 1 } },
	},
	-- Something heavy on its head
	crushed = {
		to = 0.6, back = 0.45, down = true,
		float = { { 0.06, 0 }, { 0.3, 0 }, { 0.6, 0.6 } }, hips = { { 0.06, 0, -1.5, 0, 0, 8 }, { 0.2, 0, -1.8, 0, 0, 12 }, { 0.6, 0, -0.5, 0, 0, 6 } }, chest = { { 0.06, 0, 20 }, { 0.2, 0, 28 }, { 0.6, 0, 10 } }, head = { { 0.06, 0, 30 }, { 0.22, 0, 36 }, { 0.6, 0, 8 } },
		left = { { 0.08, 0.86, 0.2, 0.3 }, { 0.6 } }, right = { { 0.08, 0.86, 0.24, 0.3 }, { 0.6 } }, claws = { { 0.08, -0.5, -0.5 }, { 0.6 } }, hem = { { 0.08, 0.9 }, { 0.6, 0 } }, glow = { { 0.06, 0.2 }, { 0.6, 1 } },
	},
	-- Something sucks it up into the air: its robe is over it before it knows, and it claws at nothing
	lofted = {
		to = 1.4, back = 0.6, sway = 0.8, down = true,
		body = { { 0.3, 0, 0, 0, -6, -6, -6 }, { 1.4, 0, 0, 0, -22, -20, -20 } }, hips = { { 0.14, 0, 0.3, -0.1, 0, -12 }, { 0.6, 0, 0.4, -0.2, 8, -16 }, { 1.4, 0, 0.4, -0.2, -8, -18 } }, chest = { { 0.14, 0, -12 }, { 0.6, -12, -4 }, { 1.4, 12, -12 } }, head = { { 0.14, 0, -34 }, { 0.6, -12, -22 }, { 1.4, 12, -30 } },
		left = { { 0.16, 0.8, 0.1, 0.5 }, { 0.5, 0.7, 0.5, 0.4 }, { 0.9, 0.9, 0, 0.4 }, { 1.4, 0.6, 0.6, 0.4 } }, right = { { 0.18, 0.7, 0.5, 0.4 }, { 0.56, 0.9, 0, 0.4 }, { 1, 0.6, 0.6, 0.4 }, { 1.4, 0.86, 0.1, 0.44 } },
		claws = { { 0.16, -0.5, -0.5 }, { 0.5, 0.4, -0.5 }, { 0.9, -0.5, 0.4 }, { 1.4, -0.5, -0.5 } }, hem = { { 0.2, 0.9 }, { 1.4, 0.8 } }, glow = { { 0.2, 0.5 }, { 1.4, 0.9 } },
	},
	-- It stands on a dish that goes up with it: its robe lies on it at first, it reaches out for something to hold on to, and looks
	-- up at what is about to come down
	weighed = {
		to = 1.7, back = 0.6, sway = 0.7, down = true,
		float = { { 0.32, 0.1 }, { 0.5, 0.8 }, { 1.7, 0.4 } }, hips = { { 0.1, 0, 0.1, 0, 0, 2 }, { 0.32, 0, -0.9, 0, 0, 12 }, { 0.48, 0, 0.3, -0.1, 10, -8 }, { 0.68, 0, -0.1, 0, -10, 8 }, { 0.86, 0, 0, -0.1, 0, -8 }, { 1.7, 0, -0.5, -0.1, 0, -8 } }, chest = { { 0.32, 0, 24 }, { 0.48, 12, -8 }, { 0.68, -14, 8 }, { 0.86, 0, -12 }, { 1.7, 0, -12 } },
		head = { { 0.1, 0, -14 }, { 0.32, 0, 30 }, { 0.5, 14, 24 }, { 0.68, -16, 20 }, { 0.86, 0, -26 }, { 1.7, 0, -32 } }, hem = { { 0.32, 0.9 }, { 0.5, 0.1 }, { 1.7, 0.4 } }, claws = { { 0.3, -0.5, -0.5 }, { 1.7, -0.5, -0.5 } }, glow = { { 0.3, 0.6 }, { 0.9, 1.6 }, { 1.7, 1.6 } },
		left = { { 0.12, 0.6, -0.4, 0.4 }, { 0.34, 0.7, -0.3, 0.5 }, { 0.48, 0.94, 0.16, 0.1 }, { 0.68, 0.92, -0.24, 0.2 }, { 0.86, 0.84, 0.24, 0.36 }, { 1.05, 0.3, 0.72, 0.56 }, { 1.7, 0.3, 0.72, 0.56 } }, right = { { 0.12, 0.6, -0.4, 0.4 }, { 0.34, 0.7, -0.3, 0.5 }, { 0.48, 0.92, -0.24, 0.1 }, { 0.68, 0.94, 0.2, 0.2 }, { 0.86, 0.84, 0, 0.36 }, { 1.08, 0.2, 0.6, 0.72 }, { 1.7, 0.2, 0.6, 0.72 } },
	},
	-- Beats against the wall that it stands before, with one claw after the other and then with both
	trapped = {
		to = 1.1, back = 0.5, sway = 0, down = true,
		hips = { { 0.08, 0, 0.3, 0.2, 22, -6 }, { 0.17, 0, 0, -0.5, -18, 14 }, { 0.27, 0, 0.1, -0.2, 0, 2 }, { 0.36, 0, 0, -0.5, 18, 14 }, { 0.48, 0, 0.5, 0.1, 0, -12 }, { 0.6, 0, -0.2, -0.6, 0, 18 }, { 1.1, 0, -0.9, -0.4, 0, 14 } }, chest = { { 0.08, 22, -10 }, { 0.17, -20, 12 }, { 0.27, -8, -4 }, { 0.36, 20, 12 }, { 0.48, 0, -20 }, { 0.6, 0, 20 }, { 1.1, 0, 14 } }, head = { { 0.17, 0, -8 }, { 0.48, 0, -22 }, { 0.6, 0, 0 }, { 1.1, 0, 8 } }, hem = { { 0.1, 0.5 }, { 0.5, 0.7 }, { 1.1, 0.2 } },
		right = { { 0.08, 0.5, 0.9, 0 }, { 0.17, 0.1, 0.4, 0.96 }, { 0.27, 0.16, 0.36, 0.9 }, { 0.36, 0.3, 0.3, 0.5 }, { 0.48, 0.4, 0.96, 0.1 }, { 0.6, 0.16, 0.5, 0.92 }, { 1.1, 0.2, 0, 0.9 } }, left = { { 0.08, 0.3, 0.4, 0.6 }, { 0.27, 0.5, 0.92, 0 }, { 0.36, 0.1, 0.44, 0.96 }, { 0.48, 0.4, 0.96, 0.1 }, { 0.6, 0.16, 0.5, 0.92 }, { 1.1, 0.2, 0, 0.9 } },
		claws = { { 0.08, 0.3, 0.3 }, { 0.17, -0.5, -0.5 }, { 1.1, -0.4, -0.4 } }, glow = { { 0.1, 1.8 }, { 1.1, 1.2 } },
	},
	-- A weight that it can't bear: its robe lies on the ground, and it props itself up on its claws
	pressed = {
		to = 1.55, back = 0.6, down = true, sway = 0.8,
		float = { { 0.06, 0 }, { 1.05, 0 }, { 1.55, 0.7 } }, hips = { { 0.05, 0, -1, 0, 0, 12 }, { 0.15, 0, -2.1, 0, 0, 30 }, { 1.05, 0, -2.15, 0, 0, 33 }, { 1.55, 0, -0.6, 0, 0, 12 } }, chest = { { 0.05, 0, 24 }, { 0.15, 0, 34 }, { 1.05, 0, 38 }, { 1.55, 0, 16 } }, head = { { 0.05, 0, 34 }, { 0.15, 0, 44 }, { 0.8, 0, 38, 10 }, { 1.15, 0, 24 }, { 1.55, 0, 2 } },
		left = { { 0.07, 0.8, 0, 0.5 }, { 0.16, 0.5, -0.4, 0.78, 14, 0, -34 }, { 1.05, 0.5, -0.4, 0.78, 14, 0, -34 }, { 1.55 } }, right = { { 0.07, 0.8, 0.06, 0.5 }, { 0.16, 0.48, -0.36, 0.82, 14, 0, -34 }, { 1.05, 0.48, -0.36, 0.82, 14, 0, -34 }, { 1.55 } },
		claws = { { 0.08, -0.5, -0.5 }, { 0.6, 0.2, 0.2 }, { 1.55 } }, hem = { { 0.08, 0.9 }, { 0.5, 0.6 }, { 1.55, 0 } }, glow = { { 0.05, 0.15 }, { 0.6, 0.4 }, { 1.55, 1 } },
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

-- Somebody beside it is hit: it drifts away from there with its claws up. way: 1 if that is to its right, or -1
local function startle(way)
	local near, far = way > 0 and "right" or "left", way > 0 and "left" or "right"
	return {
		to = 1.3, back = 0.6, sway = 0.5,
		hips = { { 0.1, -0.15 * way, 0.35, -0.2, 8 * way, -10 }, { 0.3, -0.55 * way, 0.1, -0.4, 18 * way, -4, 5 * way }, { 0.85, -0.5 * way, 0, -0.35, 18 * way, -3, 4 * way }, { 1.3 } },
		chest = { { 0.12, 10 * way, -12 }, { 0.32, 18 * way, 6 }, { 0.85, 16 * way, 5 }, { 1.3 } }, head = { { 0.1, 30 * way, -8 }, { 0.3, 46 * way, 6, 6 * way }, { 0.85, 42 * way, 5, 6 * way }, { 1.3 } },
		[near] = { { 0.14, 0.7, 0, 0.5 }, { 0.32, 0.3, 0.14, 0.76, 10 }, { 0.85, 0.3, 0.08, 0.76, 10 }, { 1.3 } }, [far] = { { 0.16, 0.86, -0.1, 0.2 }, { 0.36, 0.2, -0.24, 0.66, 10 }, { 0.85, 0.2, -0.28, 0.66, 10 }, { 1.3 } },
		claws = { { 0.12, -0.5, -0.5 }, { 0.85, -0.2, -0.2 }, { 1.3 } }, hem = { { 0.2, 0.45 }, { 0.8, 0.1 }, { 1.3 } }, glow = { { 0.1, 2 }, { 0.6, 1.3 }, { 1.3, 1 } },
	}
end
Shade.acts.startleLeft, Shade.acts.startleRight = startle(-1), startle(1)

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
		local point = self:seen(follow(springs[link], self:world(at + goal * link.long), dt, info.speed - i * 1.6, info.damping, info.calm))
		local way = (point - at).Unit
		local away = math.acos(math.clamp(goal:Dot(way), -1, 1))
		if away > MOST then way = goal:Lerp(way, MOST / away).Unit end
		drag = way - goal
		-- What would be under the ground lies on it instead
		local high = at.Y + self.away.Y / self.size - 0.05 * i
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

---- The beginning

-- The ground opens where it comes from, and smoke goes up with it.
function Shade.greet(self)
	local ground = self:below() + up * 0.1
	self:later(0.01, function() Strokes.crack(ground, "Gem", self.tone, 4.4 * self.size, 0.9) end)
	for i = 0, 7 do
		local angle = i * 2.4
		self:later(0.02 + i * 0.045, function()
			Effects.burst(ground + v3(math.cos(angle), 0, math.sin(angle)) * (1 + i * 0.22) * self.size, "wisp", self.tone:Lerp(Color3.new(0, 0, 0), 0.4), 2, 0.7 * self.size)
		end)
	end
end

---- The end

Shade.blocks = { Mask = { v3(0, 0.16, 0.06), v3(0.55, 0.9, 0.22) } }

function Shade.fall(self)
	self:play("fall", true)
	Audio.play("ghost.cry")
	self:later(0.3, function() Effects.gather(self:where("Chest") + up * 0.6 * self.size, self.heart, 3.4 * self.size, 0.3) end)
	self:later(0.56, function() -- its heart bursts, and the mask comes off
		local heart, size = self:where("Chest") + up * 0.5 * self.size, self.size
		Audio.play("ghost.end")
		Effects.burst(heart, "star", self.heart, 1, 0.45 * size)
		Effects.burst(heart, "shard", self.heart, 12, 0.7 * size)
		Effects.burst(heart, "sparkle", self.heart, 16, 0.9 * size)
		CameraRig.shake = math.max(CameraRig.shake, 0.4)
		-- Its white side turns to whoever looks on, and it breaks on the ground
		local way = self:onlooker()
		self:drop("Mask", way * 6 + up * 9, v3(2.2, 1.6 * math.clamp(math.atan2(-way.X, -way.Z), -1.3, 1.3), 0.4), { breaks = function(place)
			Audio.play("ghost.mask")
			Effects.burst(place.Position, "shard", BONE, 9, 0.5 * size)
			for i = 1, 5 do
				local splinter = Splinter:Clone()
				splinter.Size, splinter.Color, splinter.Material = splinter.Size * v3(1, 1, 2) * (0.35 + 0.13 * i), BONE, Enum.Material.SmoothPlastic
				local at, out = self:seenFrame(place * CFrame.new(0.25 * math.cos(i * 1.3), 0.3 * math.sin(i * 1.3), 0)), CFrame.Angles(0, i * 1.26, 0) * v3(0, 0, -1)
				self:later(0, function() self:scatter(splinter, at, out * (4 + i) + up * (5 + i), v3(4, 3 - i, 5)) end)
			end
		end })
	end)
	return 1.5
end

return Shade
