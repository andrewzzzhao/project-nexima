-- How Bram moves. Data.Acts explains the numbers. A shield as tall as his chest on his left arm.
local DUST = Color3.fromRGB(214, 204, 240)

local acts = {}

-- Planted like a wall, the shield at his side
acts.idle = {
	fidgets = { "knock", "breath" }, fists = { 1, 0.8 },
	hips = { { 0, 0, -0.18, 0, 18, 2 } }, chest = { { 0, -4, 1 } }, head = { { 0, -4, 0 } },
	left = { { 0, 0.16, -0.5, 0.42, 26 } }, guard = { { 0, -0.35, 0.05, 1 } },
	right = { { 0, 0.36, -0.82, 0.02, 16 } },
	leftFoot = { { 0, -0.08, 0, 0.4, -8 } }, rightFoot = { { 0, 0.22, 0, -0.35, 40 } },
}
-- Knocks on the shield: it still holds
acts.knock = {
	to = 2.6, fists = { 1, 1 }, cues = { { 0.86, sound = "ice", pitch = 1.8, volume = 0.2, burst = "sparkle", count = 3, size = 0.3, at = "LeftHand" }, { 1.2, sound = "ice", pitch = 2, volume = 0.2, burst = "sparkle", count = 3, size = 0.3, at = "LeftHand" } },
	hips = { { 0.6, 0, -0.18, 0, 6, 3 }, { 1.6, 0, -0.18, 0, 6, 3 }, { 2.6 } }, chest = { { 0.6, -6, 5 }, { 1.6, -6, 5 }, { 2.6 } }, head = { { 0.6, -16, 14 }, { 1.4, -16, 12 }, { 1.9, 0, -2 }, { 2.6 } },
	left = { { 0.6, 0.02, -0.36, 0.56, 22 }, { 1.6, 0.02, -0.36, 0.56, 22 }, { 2.6 } },
	right = { { 0.6, -0.1, -0.2, 0.5, 50, -30 }, { 0.84, -0.3, -0.26, 0.5, 50, -30 }, { 1, -0.14, -0.2, 0.5, 50, -30 }, { 1.18, -0.3, -0.26, 0.5, 50, -30 }, { 1.5, 0, -0.4, 0.45, 40, -20 }, { 2.6 } },
}
-- A deep breath, white in the cold around him
acts.breath = {
	to = 3, cues = { { 1.45, burst = "puff", color = Color3.fromRGB(226, 240, 255), count = 3, size = 0.3, at = "Head", up = -0.2, front = 0.8 } },
	hips = { { 1, 0, -0.12, 0, 16, 0 }, { 1.8, 0, -0.22, 0, 18, 3 }, { 3 } }, chest = { { 1, -4, -6 }, { 1.8, -4, 5 }, { 3 } }, head = { { 1, 10, -8 }, { 1.8, 14, 2 }, { 2.4, 12, 0 }, { 3 } },
	left = { { 1, 0.2, -0.46, 0.42, 26 }, { 3 } }, right = { { 1, 0.42, -0.78, 0.02, 20 }, { 1.8, 0.36, -0.84, 0.04, 14 }, { 3 } },
}
-- Two heavy steps, and the shield comes down in front of him
acts.turn = {
	to = 1.1, fists = { 1, 1 }, cues = { { 0.52, burst = "puff", color = DUST, count = 6, size = 0.45, up = 0.2 }, { 0.52, burst = "sparkle", count = 6, size = 0.35, at = "LeftHand" } },
	body = { { 0, 0, 0, -2.4 }, { 0.5 }, { 1.1 } },
	hips = { { 0, 0, -0.16, 0, 10, 7 }, { 0.26, 0, -0.1, 0, -6, 6 }, { 0.52, 0, -0.62, 0, 24, 8 }, { 0.66, 0, -0.66, 0, 24, 7 }, { 1.1 } }, chest = { { 0, 6, 4 }, { 0.4, 0, -4 }, { 0.54, 2, 9 }, { 1.1 } }, head = { { 0, 0, 2 }, { 0.54, -2, 0 }, { 1.1 } },
	left = { { 0, 0.2, -0.4, 0.5, 24 }, { 0.36, 0.12, 0.16, 0.7, 26 }, { 0.54, 0.06, -0.42, 0.66, 22 }, { 0.7, 0.06, -0.42, 0.66, 22 }, { 1.1 } }, guard = { { 0, -0.3, 0.1, 1 }, { 0.54, -0.1, 0, 1 }, { 1.1 } },
	right = { { 0, 0.4, -0.7, -0.3, 20 }, { 0.3, 0.4, -0.7, 0.3, 20 }, { 0.54, 0.5, -0.6, -0.2, 24 }, { 1.1 } },
	leftFoot = { { 0, 0, 0, -0.3, 0, 30 }, { 0.14, 0, 0.3, 0.2, 0, 10 }, { 0.28, -0.08, 0, 1 }, { 0.5, -0.08, 0, 0.4, -8 }, { 1.1 } }, rightFoot = { { 0, 0.1, 0, 0.9 }, { 0.2, 0.15, 0, 0.1, 10, 10 }, { 0.34, 0.2, 0.25, -0.2, 20, 30 }, { 0.5, 0.26, 0, -0.45, 44 }, { 1.1 } },
}
-- The shield held out to whoever needs it
acts.skillReady = {
	to = 0.7, sway = 0.4, shine = 2.6, fists = { 1, 1 }, cues = { { 0.5, every = 0.5, burst = "sparkle", count = 2, size = 0.35, at = "LeftHand" } },
	hips = { { 0.5, 0, -0.42, 0.05, 30, 6 } }, chest = { { 0.5, 6, 2 } }, head = { { 0.5, -2, 2 } },
	left = { { 0.5, 0.04, 0.02, 0.76, 22 } }, guard = { { 0.5, -0.05, 0.16, 1 } },
	right = { { 0.5, 0.42, -0.62, -0.3, 24 } },
	leftFoot = { { 0.2, 0, 0.14, 0.6, 0, 10 }, { 0.38, 0, 0, 0.85, -2 } }, rightFoot = { { 0.42, 0.3, 0, -0.5, 52 } },
}
-- On one knee behind the planted shield
acts.specialReady = {
	to = 0.9, sway = 0.4, shine = 2.6, fists = { 1, 1 }, cues = { { 0.6, burst = "puff", count = 6, size = 0.5, up = 0.2 }, { 1, every = 0.7, burst = "sparkle", count = 2, size = 0.35, at = "LeftHand" } },
	hips = { { 0.3, 0, -0.6, 0, 20, 8 }, { 0.6, 0, -1.3, 0.05, 18, 8 } }, chest = { { 0.6, 2, 8 } }, head = { { 0.6, -4, 6 } },
	left = { { 0.3, 0.1, -0.1, 0.7, 20 }, { 0.6, 0.02, -0.52, 0.6, 22 } }, guard = { { 0.6, -0.06, 0.02, 1 } },
	right = { { 0.6, 0.25, -0.75, 0.32, 20 } },
	leftFoot = { { 0.35, 0, 0, 0.7, -2 } }, rightFoot = { { 0.35, 0.15, 0.05, -0.4, 14, 30 }, { 0.6, 0.12, 0, -0.65, 8, 62 } },
}
-- Won: the shield comes to rest, a fist goes to his heart
acts.victory = {
	hit = 0.4, to = 1.5, fists = { 1, 1 }, cues = { { 0.4, sound = "ice", pitch = 1.1, volume = 0.5, burst = "puff", count = 7, size = 0.5, up = 0.2 } },
	hips = { { 0.2, 0, -0.1, 0, 20, -2 }, { 0.42, 0, -0.5, 0, 16, 6 }, { 1, 0, -0.06, 0, 14, -1 }, { 1.5, 0, -0.06, 0, 14, -1 } }, chest = { { 0.2, 4, -6 }, { 0.42, 0, 8 }, { 1, -6, -4 }, { 1.5, -6, -3 } }, head = { { 0.42, 0, 4 }, { 0.8, -4, -6 }, { 1.2, -4, 8 }, { 1.5, -4, 4 } },
	left = { { 0.2, 0.2, 0, 0.6, 26 }, { 0.42, 0.16, -0.6, 0.5, 20 }, { 1, 0.16, -0.5, 0.42, 26 } }, guard = { { 0.4, -0.35, 0, 1 } },
	right = { { 0.2, 0.5, -0.5, 0.1, 24 }, { 0.6, 0.3, -0.4, 0.4, 40 }, { 0.95, -0.34, -0.12, 0.3, 36, -50 }, { 1.5, -0.34, -0.12, 0.3, 36, -50 } },
	leftFoot = { { 0.3, -0.12, 0, 0.35, -12 } }, rightFoot = { { 0.3, 0.26, 0, -0.2, 34 } },
}

-- The shield goes first
acts.dash = { like = "dash", left = { { 0.07, 0, -0.3, 0.6, 24 }, { 0.24, -0.04, -0.06, 0.66, 26 } }, guard = { { 0.1, 0, 0.1, 1 } }, chest = { { 0.07, 14, 10 }, { 0.24, 22, 4 } } }

return acts
