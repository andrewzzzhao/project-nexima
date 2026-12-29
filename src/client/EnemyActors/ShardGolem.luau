-- A giant of dark stone that ice has grown into, with a heart of crystal. It walks heavily, hits with its fists and is made of
-- blocks that fall apart when its heart goes out. See EnemyActors.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require(script.Parent.Parent.Audio)
local CameraRig = require(script.Parent.Parent.CameraRig)
local Effects = require(script.Parent.Parent.Effects)
local Limbs = require(script.Parent.Parent.Limbs)
local follow = require(script.Parent.Parent.Spring)
local Shapes = ReplicatedStorage.Shared.Models.Strokes

local v3 = Vector3.new

local Golem = {
	breath = 4.6, restless = 0.7, dust = Color3.fromRGB(196, 188, 232), heart = Color3.fromRGB(150, 235, 255), stone = Color3.fromRGB(78, 72, 140),
	lamp = { on = "Chest", at = v3(0, 0.5, -3), color = Color3.fromRGB(150, 226, 255), bright = 0.9, range = 8, halo = 7 }, -- of the crystal on its chest
}


local TOE = 0.85 -- from the ankle to the ball of the foot, in studs
local LOOK = 0.28 -- how much the head goes along with the chest

-- jaw { degrees }: how far it is open
Golem.stance = {
	body = { 0, 0, 0, 0, 0, 0 }, hips = { 0, -0.16, 0, 6, 2, 0 }, chest = { -4, 5, 0 }, head = { 0, 3, 0 }, jaw = { 0 },
	left = { 0.26, -0.88, 0.22, 10, 0, 0, 0 }, right = { 0.26, -0.88, 0.14, 10, 0, 0, 0 },
	leftFoot = { -0.12, 0, 0.3, -8, 0 }, rightFoot = { 0.14, 0, -0.26, 16, 0 }, claws = { 0.6, 0.6 }, glow = { 1 },
}
-- Like a wall: one forearm before its face, the other fist below it
Golem.guard = { hips = { 0, -0.5, -0.1, 10, 8, 0 }, chest = { -10, 10, 0 }, head = { 4, -4, 0 }, left = { 0.3, 0, 0.62, 20 }, right = { 0.34, -0.34, 0.6, 14 }, claws = { 1, 1 }, glow = { 1.3 } }
-- Its heart is nearly out: its arms hang, its head too, and it can hardly keep all of that up
Golem.worn = { hips = { 0.1, -0.5, 0.05, 8, 12, 4 }, chest = { -6, 16, 5 }, head = { 4, 15, -5 }, left = { 0.16, -0.97, 0.3, 4 }, right = { 0.3, -0.84, 0.42, 14 }, jaw = { 8 }, glow = { 0.5 } }
Golem.idles = { "fidget", "stamp", "stretch" }

local STEP = 0.26 -- seconds from one heavy step to the next
Golem.STEP = STEP

Golem.acts = {
	-- Bends down, then throws its arms up and roars
	taunt = {
		to = 1.2, back = 0.5, sway = 0.3, cues = { { 0.1, sound = "stone.grind" }, { 0.42, sound = "stone.roar", burst = "sparkle", at = "Chest", count = 10, size = 0.7 } },
		hips = { { 0.2, 0, -0.6, -0.1, 0, 12 }, { 0.44, 0, 0.04, 0.16, 0, -7 }, { 0.95, 0, -0.04, 0.12, 0, -5 }, { 1.2, 0, -0.08, 0.08, 0, -3 } },
		chest = { { 0.2, 0, 18 }, { 0.46, 0, -17 }, { 0.95, 0, -14 }, { 1.2, 0, -10 } }, head = { { 0.2, 0, 22 }, { 0.42, 0, -17 }, { 1, 0, -13 }, { 1.2, 0, -8 } }, jaw = { { 0.2, 0 }, { 0.38, 30 }, { 0.62, 22 }, { 0.8, 30 }, { 1.1, 0 } },
		left = { { 0.2, -0.02, -0.6, 0.62, 14 }, { 0.48, 0.64, 0.4, 0.34, 26 }, { 0.95, 0.66, 0.48, 0.26, 26 }, { 1.2, 0.62, 0.2, 0.3, 20 } }, right = { { 0.2, -0.02, -0.6, 0.62, 14 }, { 0.5, 0.64, 0.46, 0.34, 26 }, { 0.95, 0.66, 0.54, 0.26, 26 }, { 1.2, 0.62, 0.26, 0.3, 20 } },
		claws = { { 0.2, 1, 1 }, { 0.46, 0.1, 0.1 }, { 0.8, 1, 1 }, { 1.2, 1, 1 } }, glow = { { 0.2, 0.7 }, { 0.44, 2.4 }, { 1, 1.8 }, { 1.2, 1.2 } },
	},
	-- Knocks its fists together
	fidget = {
		to = 1.7, back = 0.7, sway = 0.7, cues = { { 0.55, sound = "stone.knock", burst = "sparkle", at = "Chest", count = 3, size = 0.4 }, { 0.92, sound = "stone.knock", pitch = 0.9, burst = "sparkle", at = "Chest", count = 5, size = 0.5 } },
		chest = { { 0.4, 0, -4 }, { 0.55, 0, 9 }, { 0.74, 0, 2 }, { 0.92, 0, 11 }, { 1.7, 0, 5 } }, head = { { 0.4, 0, 8 }, { 0.92, 0, 12 }, { 1.3, 0, 0 }, { 1.7 } },
		left = { { 0.4, 0.42, -0.32, 0.6, 30 }, { 0.55, -0.42, -0.4, 0.68, 34 }, { 0.74, 0.1, -0.4, 0.66, 34 }, { 0.92, -0.42, -0.4, 0.68, 34 }, { 1.15, -0.36, -0.42, 0.68, 30 }, { 1.7 } },
		right = { { 0.4, 0.42, -0.32, 0.6, 30 }, { 0.55, -0.42, -0.4, 0.68, 34 }, { 0.74, 0.1, -0.4, 0.66, 34 }, { 0.92, -0.42, -0.4, 0.68, 34 }, { 1.15, -0.36, -0.42, 0.68, 30 }, { 1.7 } },
		claws = { { 0.3, 1, 1 }, { 1.2, 1, 1 }, { 1.7 } }, glow = { { 0.5, 1.1 }, { 0.92, 1.9 }, { 1.7, 1 } },
	},
	-- Stamps twice, the second time harder, like a bull that is kept waiting
	stamp = {
		to = 1.5, back = 0.6, sway = 0.6, cues = { { 0.42, sound = "stone.step", volume = 0.45, thud = "RightFoot", hard = 0.5 }, { 0.78, sound = "stone.step", pitch = 0.9, volume = 0.6, thud = "RightFoot", hard = 0.9 } },
		hips = { { 0.28, -0.25, -0.05, 0, 6, 0, -5 }, { 0.42, -0.05, -0.4, 0, 6, 6 }, { 0.62, -0.28, -0.05, 0, 6, 0, -6 }, { 0.78, -0.05, -0.5, 0.05, 6, 9 }, { 1.1, 0, -0.3, 0, 6, 5 }, { 1.5 } },
		chest = { { 0.28, -4, -4 }, { 0.42, -4, 10 }, { 0.62, -4, -6 }, { 0.78, -4, 14 }, { 1.5 } }, head = { { 0.28, 0, 6 }, { 0.42, 0, 12 }, { 0.62, 0, 4 }, { 0.78, 0, 16 }, { 1.2 }, { 1.5 } }, jaw = { { 0.7, 0 }, { 0.82, 16 }, { 1.2, 0 } },
		left = { { 0.28, 0.36, -0.7, 0.3, 14 }, { 0.42, 0.42, -0.6, 0.36, 14 }, { 0.62, 0.36, -0.7, 0.3, 14 }, { 0.78, 0.46, -0.52, 0.4, 14 }, { 1.5 } }, right = { { 0.28, 0.4, -0.66, 0.1, 14 }, { 0.42, 0.46, -0.56, 0.2, 14 }, { 0.62, 0.4, -0.66, 0.1, 14 }, { 0.78, 0.5, -0.48, 0.26, 14 }, { 1.5 } },
		rightFoot = { { 0.28, 0.14, 0.75, -0.1, 14, -6 }, { 0.42, 0.14, 0, -0.2, 16 }, { 0.62, 0.14, 0.95, -0.05, 14, -8 }, { 0.78, 0.14, 0, -0.2, 16 }, { 1.5 } }, claws = { { 0.3, 1, 1 }, { 1.1, 1, 1 }, { 1.5 } }, glow = { { 0.42, 1.3 }, { 0.78, 1.9 }, { 1.5, 1 } },
	},
	-- Rolls its shoulders and its head until something in there cracks
	stretch = {
		to = 1.8, back = 0.7, sway = 0.7, cues = { { 0.6, sound = "stone.knock", pitch = 1.3, volume = 0.4 }, { 1.2, sound = "stone.knock", pitch = 1.15, volume = 0.5 } },
		chest = { { 0.35, -14, -6, -6 }, { 0.7, 12, -10, 5 }, { 1, 0, -8 }, { 1.3, 0, 6 }, { 1.8 } }, head = { { 0.35, -10, 0, -16 }, { 0.6, -10, 0, -22 }, { 0.95, 10, 0, 16 }, { 1.2, 10, 0, 22 }, { 1.5, 0, 6 }, { 1.8 } },
		left = { { 0.35, 0.5, -0.7, -0.2, 14 }, { 0.75, 0.4, -0.8, 0.3, 14 }, { 1.1, 0.56, -0.62, -0.1, 14 }, { 1.8 } }, right = { { 0.35, 0.4, -0.8, 0.3, 14 }, { 0.75, 0.52, -0.68, -0.2, 14 }, { 1.1, 0.56, -0.62, -0.1, 14 }, { 1.8 } }, claws = { { 0.4, 0.2, 1 }, { 0.8, 1, 0.2 }, { 1.2, 1, 1 }, { 1.8 } },
	},
	-- Its blocks have come together (see Golem.greet): it straightens up, its heart lights, and it knocks its fists together
	greet = {
		to = 1.45, back = 0.45, sway = 0.2,
		cues = { { 0.62, sound = "stone.knock", thud = "Hips", hard = 1 }, { 0.8, sound = "stone.roar", burst = "sparkle", at = "Chest", count = 10, size = 0.7 }, { 1, sound = "stone.knock", pitch = 0.9, burst = "sparkle", at = "Chest", count = 8, size = 0.6 } },
		hips = { { 0.3, 0, -1.2, 0, 0, 20 }, { 0.62, 0, -0.9, 0, 0, 16 }, { 0.8, 0, 0.04, 0.1, 0, -6 }, { 1.05, 0, -0.3, 0, 0, 6 }, { 1.45 } }, chest = { { 0.3, 0, 22 }, { 0.62, 0, 18 }, { 0.8, 0, -14 }, { 1, 0, 10 }, { 1.45, 0, 4 } },
		head = { { 0.3, 0, 24 }, { 0.62, 0, 20 }, { 0.8, 0, -16 }, { 1, 0, -4 }, { 1.45 } }, jaw = { { 0.62, 0 }, { 0.8, 28 }, { 1.1, 4 }, { 1.45, 0 } },
		left = { { 0.3, 0.2, -0.8, 0.2, 10 }, { 0.62, 0.3, -0.7, 0.3, 14 }, { 0.8, 0.7, 0.3, 0.3, 26 }, { 0.98, -0.42, -0.3, 0.7, 34 }, { 1.2, -0.4, -0.35, 0.7, 30 }, { 1.45 } }, right = { { 0.3, 0.2, -0.8, 0.2, 10 }, { 0.62, 0.3, -0.7, 0.3, 14 }, { 0.8, 0.7, 0.3, 0.3, 26 }, { 0.98, -0.42, -0.3, 0.7, 34 }, { 1.2, -0.4, -0.35, 0.7, 30 }, { 1.45 } },
		claws = { { 0.3, 0.6, 0.6 }, { 0.8, 0.4, 0.4 }, { 0.95, 1, 1 }, { 1.45, 1, 1 } }, glow = { { 0.3, 0 }, { 0.74, 0 }, { 0.82, 3 }, { 1.1, 1.6 }, { 1.45, 1 } },
	},

	-- Its turn begins: it heaves a foot off the ground, and when that comes down all of its weight follows. It stays like that, with
	-- its head low
	advance = {
		to = STEP * 2, sway = 0.5,
		hips = { { 0, 0, -0.3, 0, 0, 6 }, { STEP * 0.5, 0.1, -0.15, 0.1, -10, 4, 6 }, { STEP, 0, -0.85, 0.15, 14, 20, 4 }, { STEP * 1.4, 0, -1.08, 0.2, 16, 23, 5 }, { STEP * 2, 0, -0.95, 0.18, 15, 20, 4 } },
		chest = { { 0, 4, 8 }, { STEP * 0.5, 18, -8 }, { STEP, -24, 12 }, { STEP * 1.4, -28, 18 }, { STEP * 2, -26, 14 } }, head = { { 0, 0, 14 }, { STEP * 0.6, 0, -8 }, { STEP, 0, 2 }, { STEP * 1.4, 0, 12 }, { STEP * 2, 0, 0 } }, jaw = { { 0, 0 }, { STEP * 0.9, 4 }, { STEP * 1.3, 22 }, { STEP * 2, 14 } },
		left = { { 0, 0.3, -0.72, 0.4 }, { STEP * 0.5, 0.4, -0.5, 0.5, 14 }, { STEP, 0.5, -0.62, -0.4, 14 }, { STEP * 2, 0.52, -0.62, -0.34, 14 } }, right = { { 0, 0.34, -0.72, 0.2 }, { STEP * 0.5, 0.5, -0.6, -0.4, 14 }, { STEP, 0.3, -0.46, 0.68, 14 }, { STEP * 2, 0.32, -0.5, 0.62, 14 } },
		leftFoot = { { 0, -0.1, 0, 0.1, -6 }, { STEP * 0.4, -0.1, 0.9, 0.5, 0, 16 }, { STEP * 0.75, -0.1, 1.1, 1.6, 0, -12 }, { STEP, -0.1, 0, 1.7 } }, rightFoot = { { 0, 0.1, 0, -0.1, 8 }, { STEP * 0.5, 0.1, 0, -0.9, 6, 22 }, { STEP, 0.1, 0, -1.7, 6, 48 } },
		claws = { { 0, 0.8, 0.8 }, { STEP, 1, 1 } }, glow = { { 0, 0.9 }, { STEP * 1.3, 2.2 }, { STEP * 2, 1.7 } },
	},
	-- Two more of these steps, each on the ground after another STEP seconds. The last one already draws back the right fist
	charge = {
		to = STEP * 2, sway = 0,
		hips = { { STEP * 0.5, 0, -0.25, 0.1, 0, 14, -5 }, { STEP, 0, -0.95, 0.15, -14, 21, -4 }, { STEP * 1.5, 0, -0.25, 0.1, 8, 12, 5 }, { STEP * 2, 0, -0.95, 0, 26, 12, 3 } },
		chest = { { STEP * 0.5, -4, 4 }, { STEP, 24, 13 }, { STEP * 1.5, 20, 2 }, { STEP * 2, 20, 2 } }, head = { { STEP * 0.5, 0, -6 }, { STEP, 0, 4 }, { STEP * 1.5, 0, -6 }, { STEP * 2, 0, 4 } }, jaw = { { STEP, 6 }, { STEP * 2, 10 } },
		left = { { STEP, 0.3, -0.46, 0.68, 14 }, { STEP * 2, 0.16, -0.3, 0.82, 16 } }, right = { { STEP, 0.5, -0.6, -0.45, 14 }, { STEP * 2, 0.62, -0.5, -0.5, 14 } },
		leftFoot = { { STEP * 0.5, 0, 0, 0, 0, 10 }, { STEP, 0, 0.25, -1.7, 0, 52 }, { STEP * 1.35, 0, 1.1, -0.5, 0, 40 }, { STEP * 1.72, 0, 1.15, 1.2, 0, -10 }, { STEP * 2, 0, 0, 1.5, -4 } },
		rightFoot = { { STEP * 0.35, 0, 1.1, -0.5, 0, 40 }, { STEP * 0.72, 0, 1.15, 1.3, 0, -12 }, { STEP, 0, 0, 1.7 }, { STEP * 1.5, 0, 0, 0.2, 6, 10 }, { STEP * 2, 0.14, 0, -1.2, 14, 36 } },
		claws = { { 0.2, 1, 1 } }, glow = { { STEP * 2, 1.7 } },
	},
	-- It turns away and draws the fist far behind its back. For a blink all of it stands still. Then the fist comes down from above
	-- with all its weight behind it, rests on what it has hit, and goes on into the ground
	basic = {
		hit = 0.44, to = 1.2, back = 0.4, sway = 0,
		hips = { { 0.14, 0, -1.0, -0.05, 30, 8 }, { 0.32, 0, -0.42, -0.34, 36, -5 }, { 0.4, 0, -0.38, -0.38, 37, -7 }, { 0.44, 0, -0.75, 0.6, -20, 17 }, { 0.55, 0, -0.85, 0.62, -22, 20 }, { 0.68, 0, -1.1, 0.65, -28, 26 }, { 1.2, 0, -0.62, 0.3, -10, 12 } },
		chest = { { 0.14, 22, 4 }, { 0.32, 32, -14 }, { 0.4, 34, -17 }, { 0.44, -24, 12 }, { 0.55, -26, 14 }, { 0.68, -34, 26 }, { 1.2, -10, 12 } }, head = { { 0.14, 0, 10 }, { 0.32, 0, 0 }, { 0.44, 4, -8 }, { 0.55, 4, 4 }, { 1.2, 2, 0 } }, jaw = { { 0.2, 10 }, { 0.36, 30 }, { 0.62, 14 }, { 0.9, 0 } },
		right = { { 0.14, 0.7, -0.44, -0.5, 14 }, { 0.32, 0.6, 0.56, -0.5, 0 }, { 0.4, 0.58, 0.6, -0.56, 0 }, { 0.42, 0.3, 0.76, 0.5, 0 }, { 0.44, -0.05, 0.2, 0.96, 0 }, { 0.55, -0.06, 0.12, 0.96, 0 }, { 0.68, -0.22, -0.5, 0.82, 0 }, { 1.2, 0.02, -0.76, 0.42 } }, left = { { 0.14, 0.24, -0.2, 0.8, 16 }, { 0.4, 0.16, 0.04, 0.88, 16 }, { 0.44, 0.52, -0.5, -0.4, 10 }, { 1.2, 0.4, -0.76, -0.05, 10 } },
		leftFoot = { { 0.05, 0, 0, 1.5, -4 }, { 1.2, 0, 0, 1.4, -4 } }, rightFoot = { { 0.05, 0.14, 0, -1.2, 14, 36 }, { 0.36, 0.14, 0, -1.2, 24, 8 }, { 0.44, 0.14, 0, -1.1, 10, 52 }, { 1.2, 0.14, 0, -1, 12, 30 } },
		claws = { { 0.05, 1, 1 }, { 1.2, 1, 1 } }, glow = { { 0.14, 1.6 }, { 0.36, 2.8 }, { 0.44, 3 }, { 0.7, 1.4 }, { 1.2, 1 } },
	},
	-- One heavy leap back to its place: it crouches for 0.1 seconds, flies for 0.36, and comes down on both feet and both fists
	back = {
		to = 1.15, back = 0.35, sway = 0,
		hips = { { 0.1, 0, -1.05, 0, 0, 22 }, { 0.18, 0, 0.05, 0, 0, 4 }, { 0.36, 0, 0, 0, 0, -6 }, { 0.46, 0, -0.9, 0.1, 0, 26 }, { 0.54, 0, -1.35, 0.15, 0, 37 }, { 0.72, 0, -1.25, 0.1, 0, 34 }, { 1.15, 0, -0.3, 0, 4, 6 } },
		chest = { { 0.1, 0, 18 }, { 0.2, 0, -10 }, { 0.36, 0, -15 }, { 0.47, 0, 20 }, { 0.56, 0, 28 }, { 0.72, 0, 25 }, { 1.15, 0, 7 } }, head = { { 0.1, 0, 0 }, { 0.3, 0, 8 }, { 0.48, 0, -8 }, { 0.6, 0, 10 }, { 0.8, 0, -6 }, { 1.15 } },
		left = { { 0.1, 0.3, -0.75, -0.3 }, { 0.2, 0.5, 0.1, 0.5 }, { 0.36, 0.5, 0.56, 0.4, 20 }, { 0.46, 0.2, -0.46, 0.78, 14 }, { 0.72, 0.2, -0.5, 0.76, 14 }, { 1.15, 0.4, -0.8, 0.24, 10 } }, right = { { 0.1, 0.3, -0.75, -0.3 }, { 0.2, 0.54, 0.1, 0.46 }, { 0.36, 0.54, 0.6, 0.34, 20 }, { 0.46, 0.2, -0.46, 0.78, 14 }, { 0.74, 0.2, -0.5, 0.76, 14 }, { 1.15, 0.4, -0.8, 0.2, 10 } },
		leftFoot = { { 0.11, -0.1, 0, 0.4 }, { 0.24, -0.1, 0.5, -0.2, 0, 36 }, { 0.37, -0.16, 0.5, 0.5, -8 }, { 0.46, -0.28, 0, 0.5, -14 }, { 1.15, -0.12, 0, 0.3, -8 } }, rightFoot = { { 0.12, 0.1, 0, -0.1, 8, 14 }, { 0.26, 0.1, 0.5, -0.6, 8, 48 }, { 0.38, 0.2, 0.5, -0.2, 14, 10 }, { 0.46, 0.3, 0, -0.4, 18, 14 }, { 1.15, 0.14, 0, -0.26, 16 } },
		claws = { { 0.3, 1, 1 }, { 0.8, 1, 1 }, { 1.15 } },
	},

	-- Draws itself up with both fists over its head, while the ice in it begins to shine
	gather = {
		to = 0.7, sway = 0.2,
		hips = { { 0.2, 0, -0.75, -0.1, 0, 16 }, { 0.5, 0, 0.04, 0, 0, -8 }, { 0.7, 0, 0.02, -0.06, 0, -10 } }, chest = { { 0.2, 0, 16 }, { 0.5, 0, -14 }, { 0.7, 0, -18 } }, head = { { 0.2, 0, 14 }, { 0.5, 0, -8 }, { 0.7, 0, -4 } }, jaw = { { 0.3, 0 }, { 0.5, 26 }, { 0.7, 26 } },
		left = { { 0.2, 0.34, -0.66, 0.46, 10 }, { 0.38, 0.72, 0.1, 0.5, 20 }, { 0.54, 0.24, 0.74, 0.3, 50 }, { 0.7, 0.14, 0.78, 0.12, 56 } }, right = { { 0.2, 0.34, -0.66, 0.46, 10 }, { 0.38, 0.72, 0.1, 0.5, 20 }, { 0.54, 0.24, 0.74, 0.3, 50 }, { 0.7, 0.14, 0.78, 0.12, 56 } },
		claws = { { 0.2, 1, 1 } }, glow = { { 0.2, 1 }, { 0.5, 2.6 }, { 0.7, 3.2 } },
	},
	-- Up with its fists ahead, bent back with its knees drawn up over the middle of the field, and down like a hammer: it is in the
	-- air from 0.07 to 0.53
	leap = {
		to = 0.6, sway = 0,
		body = { { 0.08 }, { 0.3, 0, 0, 0, 0, -16 }, { 0.42, 0, 0, 0, 0, 2 }, { 0.53, 0, 0, 0, 0, 14 }, { 0.6, 0, 0, 0, 0, 10 } },
		hips = { { 0.09, 0, -0.95, 0.1, 0, 20 }, { 0.2, 0, 0.1, 0, 0, 0 }, { 0.32, 0, -0.3, 0, 0, -16 }, { 0.44, 0, -0.2, 0, 0, 8 }, { 0.6, 0, -0.5, 0.1, 0, 20 } }, chest = { { 0.09, 0, 10 }, { 0.2, 0, -8 }, { 0.34, 0, -28 }, { 0.44, 0, -10 }, { 0.54, 0, 18 }, { 0.6, 0, 22 } }, head = { { 0.09, 0, 0 }, { 0.3, 0, 14 }, { 0.44, 0, 20 }, { 0.6, 0, 4 } }, jaw = { { 0.1, 26 }, { 0.44, 34 } },
		left = { { 0.09, 0.14, 0.74, 0.2, 56 }, { 0.18, 0.1, 0.9, 0.3, 20 }, { 0.34, 0.24, 0.78, -0.4, 56 }, { 0.44, 0.1, 0.84, 0.2, 40 }, { 0.55, -0.04, 0, 0.96, 20 }, { 0.6, -0.06, -0.3, 0.88, 16 } }, right = { { 0.09, 0.14, 0.74, 0.2, 56 }, { 0.18, 0.1, 0.9, 0.3, 20 }, { 0.34, 0.24, 0.78, -0.4, 56 }, { 0.44, 0.1, 0.84, 0.2, 40 }, { 0.55, -0.04, 0, 0.96, 20 }, { 0.6, -0.06, -0.3, 0.88, 16 } },
		leftFoot = { { 0.1, -0.1, 0, 0.3 }, { 0.2, -0.1, 0.2, -0.4, 0, 50 }, { 0.34, -0.14, 1.5, 0.5, 0, 20 }, { 0.46, -0.2, 0.8, 0.8, -10 }, { 0.6, -0.25, 0.1, 0.5, -14 } }, rightFoot = { { 0.12, 0.1, 0, -0.3, 10, 10 }, { 0.22, 0.1, 0.2, -0.8, 8, 60 }, { 0.36, 0.16, 1.3, -0.2, 8, 40 }, { 0.48, 0.2, 0.6, 0, 14, 10 }, { 0.6, 0.25, 0.1, -0.5, 18, 20 } },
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
		to = 0.72, back = 0.3, light = true,
		hips = { { 0.07, 0, -0.3, -0.26, -10, -8 }, { 0.32, 0, -0.38, -0.22, -12, -5 }, { 0.5, 0, -0.3, -0.04, -4, 3 }, { 0.72 } }, chest = { { 0.07, -24, -15, 5 }, { 0.32, -22, -11, 4 }, { 0.5, -6, 6 }, { 0.72 } }, head = { { 0.07, -22, -19, -7 }, { 0.3, -18, -10, -6 }, { 0.5, -4, 10 }, { 0.72 } }, jaw = { { 0.07, 24 }, { 0.32, 16 }, { 0.5, 0 } },
		left = { { 0.09, 0.66, -0.56, -0.3, 14 }, { 0.32, 0.7, -0.5, -0.36, 14 }, { 0.72 } }, right = { { 0.09, 0.8, 0.3, -0.1, 14 }, { 0.32, 0.84, 0.12, -0.16, 14 }, { 0.72 } }, glow = { { 0.07, 0.35 }, { 0.32, 0.5 }, { 0.72, 1 } },
	},
	-- Thrown back so far that it has to catch itself with a step
	stagger = {
		to = 0.8, back = 0.4, cues = { { 0.02, sound = "stone.hurt" }, { 0.21, thud = "RightFoot", hard = 0.7 } },
		hips = { { 0.08, 0, -0.35, -0.5, 14, -13, 4 }, { 0.26, 0, -0.75, -0.6, 18, -4, 4 }, { 0.5, 0, -0.55, -0.3, 12, 8 }, { 0.8 } }, chest = { { 0.08, 20, -18, -6 }, { 0.28, 8, 12, 2 }, { 0.55, 2, 12 }, { 0.8 } }, head = { { 0.08, 14, -16, 8 }, { 0.3, 6, 16, 4 }, { 0.6, 0, 6 }, { 0.8 } }, jaw = { { 0.08, 26 }, { 0.5, 6 }, { 0.7, 0 } },
		left = { { 0.1, 0.55, -0.3, 0.7, 14 }, { 0.3, 0.72, -0.45, 0.4, 14 }, { 0.8 } }, right = { { 0.1, 0.8, -0.2, 0.3, 14 }, { 0.32, 0.72, -0.6, -0.1, 14 }, { 0.8 } },
		rightFoot = { { 0.1, 0.2, 0.45, -0.7, 20, 24 }, { 0.22, 0.26, 0, -1.2, 24 }, { 0.55, 0.26, 0, -1.2, 24 }, { 0.68, 0.2, 0.3, -0.7, 20, 14 }, { 0.8 } }, claws = { { 0.1, 0, 0 }, { 0.8 } }, glow = { { 0.08, 0.2 }, { 0.3, 0.9 }, { 0.42, 0.5 }, { 0.8, 1 } },
	},
	-- Down on one knee with a fist on the ground, until it has the strength to get up again
	reel = {
		to = 2.1, back = 0.6, sway = 0.6, down = true, cues = { { 0.02, sound = "stone.hurt" }, { 0.42, sound = "stone.step", volume = 0.6 } },
		hips = { { 0.08, 0, -0.35, -0.5, 10, -15 }, { 0.22, 0, -0.8, -0.45, 10, -2 }, { 0.42, 0, -1.62, -0.1, 6, 20 }, { 0.54, 0, -1.5, -0.08, 6, 17 }, { 1.7, 0, -1.56, -0.08, 6, 20 }, { 2.1, 0, -0.9, 0, 6, 16 } },
		chest = { { 0.08, 16, -20, -4 }, { 0.24, 6, 4 }, { 0.44, -8, 30 }, { 1.7, -8, 27 }, { 2.1, -4, 16 } }, head = { { 0.08, 8, -20 }, { 0.44, 0, 34, 6 }, { 1.4, 0, 28, 8 }, { 1.8, 0, 4 }, { 2.1 } }, jaw = { { 0.08, 28 }, { 0.5, 4 }, { 0.9, 12 }, { 1.3, 3 }, { 1.8, 0 } },
		left = { { 0.1, 0.7, -0.2, 0.5, 14 }, { 0.42, 0.34, -0.7, 0.5, 14 }, { 1.7, 0.32, -0.72, 0.48, 14 }, { 2.1, 0.4, -0.8, 0.2, 14 } }, right = { { 0.1, 0.8, -0.2, 0.3, 14 }, { 0.42, 0.06, -0.66, 0.66, 14 }, { 1.7, 0.06, -0.68, 0.64, 14 }, { 2.1, 0.24, -0.8, 0.3, 14 } },
		leftFoot = { { 0.16, -0.1, 0.3, 0.8, -6 }, { 0.3, -0.1, 0, 1.1, -6 }, { 2.1, -0.1, 0, 1.1, -6 } }, rightFoot = { { 0.2, 0.16, 0.2, -0.7, 14, 40 }, { 0.42, 0.16, 0, -1, 10, 74 }, { 1.75, 0.16, 0, -1, 10, 74 }, { 2.1, 0.16, 0, -0.7, 12, 30 } },
		claws = { { 0.1, 0, 0 }, { 0.42, 0.5, 1 }, { 2.1 } }, glow = { { 0.08, 0.15 }, { 0.3, 0.7 }, { 0.44, 0.25 }, { 1, 0.6 }, { 1.4, 0.4 }, { 2.1, 1 } },
	},
	-- It looks up at what is coming down, and throws its arms over its head
	brace = {
		to = 1.6, back = 0.5, sway = 0.4,
		hips = { { 0.2, 0, -0.1, -0.1, 0, -5 }, { 0.55, 0, -0.7, -0.15, 0, 4 }, { 1.6, 0, -0.85, -0.15, 0, 6 } }, chest = { { 0.2, 0, -14 }, { 0.55, 0, -6 }, { 1.6, 0, 2 } }, head = { { 0.18, 0, -30 }, { 0.5, 0, -24 }, { 1.6, 0, -16 } }, jaw = { { 0.2, 18 }, { 1.6, 8 } },
		left = { { 0.24, 0.5, -0.5, 0.5, 14 }, { 0.56, 0.2, 0.66, 0.62, 24 }, { 1.6, 0.18, 0.62, 0.62, 24 } }, right = { { 0.3, 0.5, -0.5, 0.5, 14 }, { 0.62, 0.16, 0.56, 0.72, 24 }, { 1.6, 0.14, 0.52, 0.72, 24 } },
	},
	-- Too much light: it turns its face away and holds an arm before its eyes
	dazzled = {
		to = 0.5, back = 0.5, sway = 0.6,
		hips = { { 0.16, 0, -0.3, -0.25, -10, -4 }, { 0.5, 0, -0.6, -0.3, -12, 0 } }, chest = { { 0.16, -10, 0 }, { 0.5, -12, 8 } }, head = { { 0.14, -14, 4 }, { 0.5, -24, 14 } }, jaw = { { 0.16, 16 }, { 0.5, 6 } },
		left = { { 0.15, -0.05, 0.3, 0.8, 30 }, { 0.5, -0.1, 0.26, 0.74, 34 } }, right = { { 0.18, 0.3, -0.3, 0.7, 20 }, { 0.5, 0.26, -0.3, 0.6, 20 } },
	},
	-- Struck from below: up on its toes, with its face to the sky
	lifted = {
		to = 0.62, back = 0.4,
		hips = { { 0.05, 0, 0.18, -0.2, 0, -12 }, { 0.24, 0, 0.14, -0.3, 0, -11 }, { 0.62 } }, chest = { { 0.05, 0, -16 }, { 0.24, 0, -20 }, { 0.62 } }, head = { { 0.05, 0, -46 }, { 0.24, 0, -40 }, { 0.62 } }, jaw = { { 0.05, 0 }, { 0.22, 16 }, { 0.62, 0 } },
		left = { { 0.08, 0.62, -0.5, 0.42, 14 }, { 0.24, 0.8, -0.1, 0.3, 14 }, { 0.62 } }, right = { { 0.08, 0.62, -0.5, 0.36, 14 }, { 0.24, 0.8, -0.06, 0.24, 14 }, { 0.62 } },
		leftFoot = { { 0.05, -0.1, 0.1, 0.2, -8, 34 }, { 0.24, -0.1, 0.06, 0.2, -8, 30 }, { 0.62 } }, rightFoot = { { 0.05, 0.12, 0.1, -0.3, 14, 40 }, { 0.24, 0.12, 0.06, -0.3, 14, 36 }, { 0.62 } }, claws = { { 0.08, 0, 0 }, { 0.62 } }, glow = { { 0.05, 0.3 }, { 0.62, 1 } },
	},
	-- Pushed over the ground: bent around what pushes it, with both heels dug in
	shoved = {
		to = 1.15, back = 0.5, down = true,
		hips = { { 0.05, 0, -0.35, -0.7, 0, 20 }, { 0.2, 0, -0.75, -0.62, 0, 22 }, { 0.5, 0, -0.85, -0.3, 0, 18 }, { 1.15 } }, chest = { { 0.05, 0, 30 }, { 0.2, 0, 24 }, { 0.5, 0, 20 }, { 1.15 } }, head = { { 0.05, 0, 26 }, { 0.2, 0, 4 }, { 0.5, 0, -2 }, { 1.15 } }, jaw = { { 0.05, 30 }, { 0.5, 14 }, { 0.8, 0 } },
		left = { { 0.07, 0.3, -0.2, 0.9, 14 }, { 0.24, 0.5, -0.56, 0.6, 14 }, { 0.5, 0.5, -0.66, 0.46, 14 }, { 1.15 } }, right = { { 0.07, 0.34, -0.16, 0.88, 14 }, { 0.24, 0.56, -0.5, 0.56, 14 }, { 0.5, 0.52, -0.66, 0.4, 14 }, { 1.15 } },
		leftFoot = { { 0.05, -0.16, 0, 0.75, -10, -14 }, { 0.5, -0.16, 0, 0.8, -10, -10 }, { 0.9, -0.12, 0, 0.3, -8 } }, rightFoot = { { 0.05, 0.22, 0, 0.35, 16, -12 }, { 0.5, 0.22, 0, 0.4, 16, -8 }, { 0.9, 0.14, 0, -0.26, 16 } }, claws = { { 0.07, 0, 0 }, { 0.5, 0.8, 0.8 }, { 1.15 } }, glow = { { 0.05, 0.2 }, { 0.3, 0.8 }, { 0.42, 0.4 }, { 1.15, 1 } },
	},
	-- Something heavy on its head
	crushed = {
		to = 0.62, back = 0.4, down = true,
		hips = { { 0.06, 0, -0.95, 0, 0, 10 }, { 0.2, 0, -1.2, 0, 0, 14 }, { 0.62, 0, -0.5, 0, 4, 7 } }, chest = { { 0.06, 0, 22 }, { 0.2, 0, 27 }, { 0.62, 0, 10 } }, head = { { 0.06, 0, 30 }, { 0.22, 0, 34 }, { 0.62, 0, 8 } },
		left = { { 0.08, 0.66, -0.5, 0.4, 14 }, { 0.62 } }, right = { { 0.08, 0.66, -0.5, 0.36, 14 }, { 0.62 } }, leftFoot = { { 0.06, -0.3, 0, 0.3, -20 }, { 0.62, -0.3, 0, 0.3, -20 } }, rightFoot = { { 0.06, 0.34, 0, -0.2, 26 }, { 0.62, 0.34, 0, -0.2, 26 } }, claws = { { 0.08, 0, 0 }, { 0.62 } }, glow = { { 0.06, 0.2 }, { 0.62, 1 } },
	},
	-- The ground is gone from under its feet: it rows with its arms, and its legs look for something to stand on
	lofted = {
		to = 1.4, back = 0.5, sway = 0.8, down = true,
		body = { { 0.3, 0, 0, 0, 4, -4, 3 }, { 1.4, 0, 0, 0, 14, -12, 13 } }, hips = { { 0.16, 0, 0.05, -0.1, 0, -8 }, { 0.6, 0, 0.1, -0.2, 6, -12 }, { 1.4, 0, 0.1, -0.2, -6, -14 } }, chest = { { 0.16, 0, -12 }, { 0.6, 10, -4 }, { 1.4, -10, -10 } }, head = { { 0.16, 0, -30 }, { 0.6, 12, -22 }, { 1.4, -12, -28 } }, jaw = { { 0.16, 28 }, { 1.4, 20 } },
		left = { { 0.18, 0.7, -0.5, 0.5, 14 }, { 0.46, 0.94, 0, 0.2, 10 }, { 0.84, 0.8, -0.5, 0.4, 14 }, { 1.2, 0.94, 0.06, 0.2, 10 }, { 1.4, 0.92, -0.1, 0.24, 10 } }, right = { { 0.16, 0.9, -0.1, 0.3, 10 }, { 0.5, 0.76, -0.5, 0.44, 14 }, { 0.9, 0.94, 0.04, 0.2, 10 }, { 1.3, 0.78, -0.5, 0.4, 14 }, { 1.4, 0.82, -0.4, 0.4, 14 } },
		leftFoot = { { 0.2, -0.1, 0.1, 0.1, -10, 30 }, { 0.6, -0.1, 0.5, 0.5, -10, 26 }, { 1, -0.1, 0.1, -0.4, -10, 52 }, { 1.4, -0.1, 0.4, 0.4, -10, 30 } }, rightFoot = { { 0.2, 0.1, 0.3, 0.3, 14, 24 }, { 0.6, 0.1, 0.1, -0.5, 14, 54 }, { 1, 0.1, 0.5, 0.4, 14, 26 }, { 1.4, 0.1, 0.1, -0.5, 14, 54 } }, claws = { { 0.16, 0, 0 }, { 1.4, 0, 0 } }, glow = { { 0.2, 0.5 }, { 1.4, 0.8 } },
	},
	-- It stands on a dish that goes up with it: its knees give in, it keeps its balance with both arms, and looks up at what is
	-- about to come down
	weighed = {
		to = 1.7, back = 0.5, sway = 0.5, down = true,
		hips = { { 0.1, 0, -0.2, 0, 0, 4 }, { 0.32, 0, -0.85, 0, 0, 14 }, { 0.48, 0, -0.3, -0.1, 8, -4 }, { 0.66, 0, -0.5, 0, -8, 7 }, { 0.86, 0, -0.34, -0.1, 4, -5 }, { 1.7, 0, -0.6, -0.1, 0, -6 } }, chest = { { 0.32, 0, 20 }, { 0.48, 10, -8 }, { 0.66, -12, 9 }, { 0.86, 4, -12 }, { 1.7, 0, -13 } },
		head = { { 0.1, 0, -12 }, { 0.32, 0, 26 }, { 0.5, 12, 22 }, { 0.68, -14, 20 }, { 0.86, 0, -24 }, { 1.7, 0, -30 } }, jaw = { { 0.3, 0 }, { 0.42, 18 }, { 0.7, 6 }, { 0.9, 26 } },
		left = { { 0.12, 0.5, -0.7, 0.3, 14 }, { 0.34, 0.7, -0.5, 0.4, 14 }, { 0.48, 0.96, 0.08, 0.1, 10 }, { 0.68, 0.94, -0.26, 0.16, 10 }, { 0.86, 0.86, 0.2, 0.36, 12 }, { 1.05, 0.4, 0.62, 0.6, 22 }, { 1.7, 0.4, 0.62, 0.6, 22 } }, right = { { 0.12, 0.5, -0.7, 0.3, 14 }, { 0.34, 0.7, -0.5, 0.36, 14 }, { 0.48, 0.94, -0.26, 0.1, 10 }, { 0.68, 0.96, 0.16, 0.16, 10 }, { 0.86, 0.86, -0.1, 0.36, 12 }, { 1.08, 0.3, 0.5, 0.74, 22 }, { 1.7, 0.3, 0.5, 0.74, 22 } },
		leftFoot = { { 0.3, -0.34, 0, 0.24, -18 }, { 1.7, -0.34, 0, 0.24, -18 } }, rightFoot = { { 0.3, 0.38, 0, -0.18, 24 }, { 1.7, 0.38, 0, -0.18, 24 } }, claws = { { 0.3, 0, 0 }, { 1.7, 0, 0 } }, glow = { { 0.3, 0.7 }, { 0.8, 1.6 }, { 1.7, 1.6 } },
	},
	-- Beats against the wall that it stands before, with one fist after the other and then with both
	trapped = {
		to = 1.1, back = 0.4, sway = 0, down = true,
		hips = { { 0.08, 0, -0.2, 0.2, 24, -3 }, { 0.17, 0, -0.4, -0.35, -18, 12 }, { 0.27, 0, -0.25, 0, 18, 0 }, { 0.36, 0, -0.4, -0.35, 16, 12 }, { 0.48, 0, 0, 0.25, 0, -9 }, { 0.6, 0, -0.5, -0.45, 0, 16 }, { 1.1, 0, -0.6, -0.3, 0, 12 } }, chest = { { 0.08, 22, -8 }, { 0.17, -22, 10 }, { 0.27, -14, -4 }, { 0.36, 22, 10 }, { 0.48, 0, -18 }, { 0.6, 0, 18 }, { 1.1, 0, 12 } }, head = { { 0.17, 0, -6 }, { 0.48, 0, -16 }, { 0.6, 0, 2 }, { 1.1, 0, 6 } }, jaw = { { 0.1, 26 }, { 0.3, 12 }, { 0.5, 30 }, { 1.1, 8 } },
		right = { { 0.08, 0.4, 0.8, -0.1, 0 }, { 0.17, 0.1, 0.34, 0.94, 0 }, { 0.27, 0.16, 0.3, 0.86, 0 }, { 0.36, 0.3, 0.2, 0.5, 0 }, { 0.48, 0.3, 0.92, 0.1, 0 }, { 0.6, 0.12, 0.44, 0.9, 0 }, { 1.1, 0.2, 0.1, 0.9 } }, left = { { 0.08, 0.2, 0.3, 0.6, 0 }, { 0.27, 0.4, 0.84, 0, 0 }, { 0.36, 0.1, 0.38, 0.94, 0 }, { 0.48, 0.3, 0.92, 0.1, 0 }, { 0.6, 0.12, 0.44, 0.9, 0 }, { 1.1, 0.2, 0.1, 0.9 } },
		leftFoot = { { 0.06, -0.1, 0, 0.7, -8 }, { 1.1, -0.1, 0, 0.7, -8 } }, rightFoot = { { 0.06, 0.2, 0, -0.6, 16, 26 }, { 1.1, 0.2, 0, -0.6, 16, 26 } }, claws = { { 0.05, 1, 1 }, { 1.1, 0.8, 0.8 } }, glow = { { 0.1, 1.6 }, { 1.1, 1.2 } },
	},
	-- A weight that it can't bear: on its knees and hands, with its face to the ground
	pressed = {
		to = 1.55, back = 0.55, down = true, sway = 0.8,
		hips = { { 0.05, 0, -0.9, 0, 0, 14 }, { 0.15, 0, -1.75, -0.2, 0, 34 }, { 1.05, 0, -1.85, -0.2, 0, 37 }, { 1.55, 0, -0.9, 0, 4, 14 } }, chest = { { 0.05, 0, 22 }, { 0.15, 0, 30 }, { 1.05, 0, 34 }, { 1.55, 0, 14 } }, head = { { 0.05, 0, 34 }, { 0.15, 0, 44 }, { 0.8, 0, 40, 6 }, { 1.1, 0, 30 }, { 1.55, 0, 4 } }, jaw = { { 0.06, 26 }, { 0.5, 12 }, { 1.2, 0 } },
		left = { { 0.07, 0.6, -0.4, 0.6, 14 }, { 0.16, 0.42, -0.5, 0.8, 20 }, { 1.05, 0.42, -0.5, 0.8, 20 }, { 1.55, 0.4, -0.8, 0.3, 14 } }, right = { { 0.07, 0.6, -0.4, 0.56, 14 }, { 0.16, 0.42, -0.52, 0.76, 20 }, { 1.05, 0.42, -0.52, 0.76, 20 }, { 1.55, 0.4, -0.8, 0.26, 14 } },
		leftFoot = { { 0.07, -0.24, 0, 0.1, -16 }, { 0.17, -0.24, 0, -0.75, -12, 66 }, { 1.05, -0.24, 0, -0.75, -12, 66 }, { 1.4, -0.24, 0, 0.1, -16 } }, rightFoot = { { 0.07, 0.3, 0, -0.2, 20 }, { 0.17, 0.3, 0, -1, 16, 70 }, { 1.2, 0.3, 0, -1, 16, 70 }, { 1.5, 0.3, 0, -0.2, 20 } }, claws = { { 0.08, 0, 0 }, { 0.6, 0.35, 0.35 }, { 1.55 } }, glow = { { 0.05, 0.15 }, { 0.6, 0.4 }, { 1.55, 1 } },
	},
	-- Something as large as a house has fallen on it: flat on its hands and knees, then it props itself up under it
	bears = {
		to = 1.55, back = 0.55, down = true, sway = 1,
		hips = { { 0.04, 0, -1.2, 0, 0, 18 }, { 0.09, 0, -1.95, -0.2, 0, 38 }, { 0.25, 0, -1.4, -0.3, 0, 24 }, { 0.36, 0, -1.56, -0.25, 0, 28 }, { 0.95, 0, -1.6, -0.25, 0, 29 }, { 1.55, 0, -0.9, 0, 4, 14 } }, chest = { { 0.04, 0, 24 }, { 0.09, 0, 34 }, { 0.26, 0, 14 }, { 0.38, 0, 20 }, { 0.95, 0, 22 }, { 1.55, 0, 14 } }, head = { { 0.05, 0, 40 }, { 0.1, 0, 50 }, { 0.28, 0, 16 }, { 0.5, 0, 24, 6 }, { 0.8, 0, 20, -5 }, { 1.1, 0, 26 }, { 1.55, 0, 4 } }, jaw = { { 0.06, 26 }, { 0.5, 12 }, { 1.2, 0 } },
		left = { { 0.07, 0.6, -0.4, 0.6, 14 }, { 0.12, 0.42, -0.5, 0.8, 20 }, { 0.26, 0.4, -0.72, 0.62, 16 }, { 0.95, 0.4, -0.7, 0.64, 16 }, { 1.55, 0.4, -0.8, 0.3, 14 } }, right = { { 0.07, 0.6, -0.4, 0.56, 14 }, { 0.12, 0.42, -0.52, 0.76, 20 }, { 0.26, 0.4, -0.74, 0.58, 16 }, { 0.95, 0.4, -0.72, 0.6, 16 }, { 1.55, 0.4, -0.8, 0.26, 14 } },
		leftFoot = { { 0.05, -0.24, 0, 0.1, -16 }, { 0.12, -0.24, 0, -0.75, -12, 66 }, { 1.05, -0.24, 0, -0.75, -12, 66 }, { 1.4, -0.24, 0, 0.1, -16 } }, rightFoot = { { 0.05, 0.3, 0, -0.2, 20 }, { 0.12, 0.3, 0, -1, 16, 70 }, { 1.2, 0.3, 0, -1, 16, 70 }, { 1.5, 0.3, 0, -0.2, 20 } }, claws = { { 0.08, 0, 0 }, { 0.6, 0.35, 0.35 }, { 1.55 } }, glow = { { 0.05, 0.15 }, { 0.6, 0.4 }, { 1.55, 1 } },
	},
	-- Before somebody greater: on one knee, with a fist on the ground and its head bowed, for as long as it is held
	kneels = {
		to = 1.4, back = 0.6, down = true, sway = 0.5, cues = { { 0.14, sound = "stone.step" } },
		hips = { { 0.06, 0, -0.8, -0.1, 0, 12 }, { 0.17, 0, -1.8, -0.1, 0, 18 }, { 0.36, 0, -1.6, 0, 0, 2 }, { 1.4, 0, -1.67, 0, 0, 3 } }, chest = { { 0.06, 0, 20 }, { 0.17, 0, 30 }, { 0.38, 0, 2 }, { 1.4, 0, 5 } }, head = { { 0.06, 0, 30 }, { 0.2, 0, 50 }, { 0.46, 0, 20 }, { 1.4, 0, 26 } }, jaw = { { 0.06, 20 }, { 0.4, 0 } },
		left = { { 0.07, 0.6, -0.4, 0.5, 14 }, { 0.2, 0.1, -0.16, 0.66, 30 }, { 0.38, 0.1, -0.4, 0.58, 24 }, { 1.4, 0.1, -0.42, 0.58, 24 } }, right = { { 0.07, 0.6, -0.4, 0.5, 14 }, { 0.18, 0.26, -0.78, 0.56, 12 }, { 0.38, 0.24, -0.97, 0.26, 8 }, { 1.4, 0.24, -0.97, 0.25, 8 } },
		leftFoot = { { 0.07, -0.16, 0, 0.5, -10 }, { 0.17, -0.16, 0, 0.9, -8 }, { 1.4, -0.16, 0, 0.9, -8 } }, rightFoot = { { 0.07, 0.2, 0.2, -0.6, 14, 40 }, { 0.17, 0.2, 0, -1, 12, 72 }, { 1.4, 0.2, 0, -1, 12, 72 } }, claws = { { 0.08, 0, 0 }, { 0.3, 0.8, 0.8 }, { 1.4, 0.8, 0.8 } }, glow = { { 0.05, 0.15 }, { 0.5, 0.5 }, { 1.4, 0.5 } },
	},
	-- The knees give in while its heart flickers
	fall = {
		to = 9, down = true, sway = 0, cues = { { 0.02, sound = "stone.hurt", pitch = 0.8 }, { 0.36, sound = "stone.crumble" } },
		hips = { { 0.07, 0, -0.3, -0.45, 6, -14 }, { 0.2, 0, -0.9, -0.3, 6, -2 }, { 0.38, 0, -1.5, 0, 4, 14 } }, chest = { { 0.07, 10, -20 }, { 0.22, 0, 4 }, { 0.38, 0, 22 } }, head = { { 0.07, 6, -22 }, { 0.38, 0, 30 } }, jaw = { { 0.07, 30 }, { 0.38, 16 } },
		left = { { 0.09, 0.7, -0.3, 0.4, 14 }, { 0.38, 0.4, -0.84, 0.2, 14 } }, right = { { 0.09, 0.8, -0.2, 0.3, 14 }, { 0.38, 0.4, -0.84, 0.2, 14 } },
		leftFoot = { { 0.24, -0.2, 0, 0.6, -10 } }, rightFoot = { { 0.16, 0.2, 0.1, -0.5, 14, 30 }, { 0.38, 0.2, 0, -0.8, 10, 66 } }, claws = { { 0.1, 0, 0 } },
		glow = { { 0.07, 0.1 }, { 0.14, 2 }, { 0.2, 0.3 }, { 0.28, 2.4 }, { 0.32, 0.5 }, { 0.38, 3 }, { 0.54, 0.4 }, { 0.7, 2 }, { 0.84, 0.3 }, { 1, 1.4 }, { 1.2, 0.2 }, { 1.4, -0.2 } },
	},
}

-- Somebody beside it is hit: it starts, looks there and brings up the arm on that side. way: 1 if that is to its right, or -1
local function startle(way)
	local near, far = way > 0 and "right" or "left", way > 0 and "left" or "right"
	return {
		to = 1.25, back = 0.5, cues = { { 0.24, burst = "puff", at = far == "right" and "RightFoot" or "LeftFoot", count = 2, size = 0.5, color = Golem.dust } },
		hips = { { 0.1, -0.08 * way, 0.02, -0.15, 6 * way, -5 }, { 0.26, -0.26 * way, -0.5, -0.3, 16 * way, 3 }, { 0.8, -0.24 * way, -0.44, -0.28, 16 * way, 2 }, { 1.25 } },
		chest = { { 0.12, 8 * way, -10 }, { 0.28, 16 * way, 4 }, { 0.8, 15 * way, 2 }, { 1.25 } }, head = { { 0.1, 26 * way, -8 }, { 0.26, 40 * way, 4 }, { 0.8, 38 * way, 2 }, { 1.25 } }, jaw = { { 0.12, 14 }, { 0.5, 4 }, { 0.8, 0 } },
		[near] = { { 0.14, 0.6, -0.2, 0.5, 14 }, { 0.3, 0.42, 0.12, 0.74, 20 }, { 0.8, 0.42, 0.06, 0.74, 20 }, { 1.25 } }, [far] = { { 0.16, 0.7, -0.5, 0.1, 14 }, { 0.34, 0.6, -0.62, 0.3, 14 }, { 0.8, 0.6, -0.64, 0.3, 14 }, { 1.25 } },
		claws = { { 0.12, 0.1, 0.1 }, { 0.8, 0.3, 0.3 }, { 1.25 } }, glow = { { 0.1, 1.9 }, { 0.6, 1.3 }, { 1.25, 1 } },
	}
end
Golem.acts.startleLeft, Golem.acts.startleRight = startle(-1), startle(1)

Golem.mirrored = { chargeLeft = "charge", basicLeft = "basic", staggerLeft = "stagger", hurtRight = "hurt" }
Golem.sided = { hurt = { "hurt", "hurtRight" }, stagger = { "staggerLeft", "stagger" } }

---- From numbers to bones

local up, front, down = Vector3.yAxis, -Vector3.zAxis, -Vector3.yAxis

function Golem.pose(self, values, _, dt)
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
		-- The stone on its shoulder goes along a bit. It only lies there, and jumps when the body stops
		local name = side .. "Pad"
		local seat = self.now.Chest * (rest[name] - rest.Chest)
		self.springs[name] = self.springs[name] or {}
		local off = self:seen(follow(self.springs[name], self:world(seat), dt, 30, 0.3, 0.86)) - seat
		if off.Magnitude > 0.3 then off = off.Unit * 0.3 end
		self:put(name, seat + off, chestTurn:Lerp(upper, 0.35))
		local closed = math.rad(values.claws[out > 0 and 2 or 1]) * -out
		self:hang(side .. "Fingers", side .. "Hand", hand * CFrame.Angles(0, 0, closed * 74))
		self:hang(side .. "Thumb", side .. "Hand", hand * CFrame.Angles(0, 0, closed * 24))
	end
end

---- Coming together

-- At the start of a battle it is a heap of stones. The block, where it lies, when it sets off, and what stays on it
local BUILDS = {
	{ "LeftShin", v3(-3.2, 0, 1), 0, { "LeftFoot" } }, { "RightShin", v3(3.4, 0, -0.5), 0.04, { "RightFoot" } }, { "LeftThigh", v3(-2, 0, -2), 0.08 }, { "RightThigh", v3(2.2, 0, 2.6), 0.12 },
	{ "Hips", v3(0.4, 0, -1.6), 0.14 }, { "Chest", v3(-0.6, 0, 1.6), 0.2 }, { "LeftUpperArm", v3(-3.6, 0, 3), 0.24 }, { "RightUpperArm", v3(3.8, 0, -2.4), 0.26 },
	{ "LeftPad", v3(-4.4, 0, -1.8), 0.28 }, { "RightPad", v3(4.6, 0, 1.4), 0.3 }, { "LeftLowerArm", v3(-5, 0, 0.6), 0.3 }, { "RightLowerArm", v3(5.2, 0, -1), 0.32 },
	{ "LeftHand", v3(-3.6, 0, -3.8), 0.32, { "LeftFingers", "LeftThumb" } }, { "RightHand", v3(3.6, 0, -3.8), 0.34, { "RightFingers", "RightThumb" } }, { "Head", v3(0.4, 0, -3.8), 0.5, { "Jaw" } },
}

function Golem.greet(self)
	for _, build in BUILDS do self:build(build[1], build[2], build[3], 0.24, build[4]) end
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

local CRUMBLES, FADES = 0.36, 1.35 -- when the first block breaks off, and when what is left of it turns into light
-- What breaks off how much later: seconds, the block, the speed that it gets, how it turns, and the rest of what Enemy:drop wants
-- to know. Its chest, its hips and the stones on its shoulders stay upright: nobody should see where they were joined
local BREAKS = {
	{ 0, "LeftShin", v3(-7, 4, -4), v3(2, 0, 5), { with = { "LeftFoot" } } }, { 0.02, "RightThigh", v3(5, 3, 5), v3(-4, 1, -5) }, { 0.04, "LeftThigh", v3(-4, 2, 5), v3(-4, 0, 4) },
	{ 0.06, "RightLowerArm", v3(9, 4, 2), v3(3, 2, -5) }, { 0.08, "Hips", v3(1, 0, 2), v3(0.8, 0.6, 0), { floor = 0.2 } }, { 0.11, "Chest", v3(-1, 4, 1), v3(-0.9, 0.6, 0.7), { floor = 0.5 } },
	{ 0.12, "LeftLowerArm", v3(-8, 5, 2), v3(3, 1, 6) }, { 0.14, "LeftHand", v3(-9, 4, -3), v3(-5, 2, 4), { with = { "LeftFingers", "LeftThumb" } } }, { 0.14, "RightUpperArm", v3(6, 5, 3), v3(2, 2, -6) },
	{ 0.16, "LeftUpperArm", v3(-5, 5, 3), v3(4, 0, 5) }, { 0.16, "RightPad", v3(7, 6, 2), v3(0.4, 1.6, -0.9) }, { 0.18, "LeftPad", v3(-7, 5, 1), v3(-0.3, -1.4, 1) },
}
-- These two roll towards whoever looks on: seconds, the block, how much further to the left, in degrees, how fast, and what stays on it
local ROLLS = { { 0.06, "RightHand", -24, 13, { "RightFingers", "RightThumb" } }, { 0.2, "Head", 15, 10, { "Jaw" } } }

-- A stone, or a crystal, about so many studs wide
local function lump(size, color)
	local form = size < 0.62 and Shapes.Fang or Shapes.Boulder
	local part = form:Clone()
	part.Size = form.Size * (size / form.Size.X)
	if form == Shapes.Boulder then
		part.Color, part.Material = color, Enum.Material.SmoothPlastic
	else
		Shapes.Skins.Frost:Clone().Parent = part
	end
	return part
end

-- Small stones come loose by themselves.
function Golem.leak(self)
	local way = math.random(2) * 2 - 3
	local at = self.now[way > 0 and "RightPad" or "LeftPad"].Position + v3(0.4 * way, 0.3, -0.5)
	self:scatter(lump(0.42, self.kind.stone), CFrame.new(at), v3(1.6 * way, 2.5, -2.5), v3(2, 1, 3 * way), 1.1)
	Effects.burst(self:world(at), "puff", Golem.dust, 2, 0.4 * self.size)
	Audio.at("stone.piece", self:world(at), 1.2, 0.4)
end

-- A hard blow breaks a stone out of the shoulder that it hits.
function Golem.struck(self, way)
	local shoulder = self.now[way > 0 and "RightPad" or "LeftPad"].Position + v3(0.6 * way, 0.5, 0)
	Audio.at("stone.crack", self:world(shoulder))
	Effects.burst(self:world(shoulder), "puff", Golem.dust, 3, 0.7 * self.size)
	Effects.burst(self:world(shoulder), "shard", self.heart, 5, 0.6 * self.size)
	for i, size in { 1.3, 0.8, 0.56 } do
		self:scatter(lump(size, self.kind.stone), CFrame.new(shoulder + v3(0, 0.3 * i, 0.2 * i)) * CFrame.Angles(i, i * 2, 0), v3(way * (4 + 2.4 * i), 6 + 2 * i, 5 - 3 * i), v3(3 - i, 2, 4) * 1.6, 1.3 + 0.12 * i)
	end
end

function Golem.fall(self)
	self:play("fall", true)
	self:later(CRUMBLES, function()
		Effects.burst(self:where("Chest") + up * self.size, "shard", self.heart, 16, 0.9 * self.size)
		CameraRig.shake = math.max(CameraRig.shake, 0.5)
		for i = 1, 9 do
			local angle = i * 2.4 + math.random()
			local out = v3(math.cos(angle), 0, math.sin(angle))
			local at = self.now.Chest.Position + out * 1.3 + up * (0.4 * (i % 4) - 0.2)
			self:scatter(lump(0.36 + 0.09 * i, self.kind.stone), CFrame.new(at) * CFrame.Angles(angle, angle * 2, 0), out * (6 + 5 * math.random()) + up * (5 + 7 * math.random()), v3(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 16)
		end
	end)
	for _, break_ in BREAKS do
		self:later(CRUMBLES + break_[1], function() self:drop(break_[2], break_[3], break_[4], break_[5]) end)
	end
	for _, roll in ROLLS do
		self:later(CRUMBLES + roll[1], function()
			local way = CFrame.Angles(0, math.rad(roll[3]), 0) * self:onlooker()
			self:drop(roll[2], way * roll[4] + up * 5, up:Cross(way) * 5, { rolls = true, with = roll[5] })
		end)
	end
	self:later(CRUMBLES + 0.42, function() -- most of it has reached the ground
		CameraRig.shake, CameraRig.dip = math.max(CameraRig.shake, 0.55), 1
	end)
	self:later(FADES - 0.02, function() self:drop("RightShin", Vector3.zero, Vector3.zero, { with = { "RightFoot" } }) end) -- it has been standing until now
	self:dissolve(FADES)
	return 2.5
end

return Golem
