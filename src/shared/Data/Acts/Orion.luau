-- How Orion moves. Data.Acts explains the numbers. A star floats beyond the fingers of his left hand.
local acts = {}

-- He shows them the star. The other hand is behind his back
acts.idle = {
	fidgets = { "orbit", "grasp" }, breath = 5, restless = 0.7,
	fists = { 0.12, 0.3 },
	hips = { { 0, 0, 0, 0, -12, -2 } }, chest = { { 0, 4, -3 } }, head = { { 0, 4, 4 } },
	left = { { 0, 0.3, -0.42, 0.42, 14, 88, -14 } }, orb = { { 0, 0, 1.15, 0.1 } }, right = { { 0, -0.2, -0.62, -0.4, 40, -60 } },
	leftFoot = { { 0, 0, 0, 0.1, -12 } }, rightFoot = { { 0, 0.05, 0, 0.12, 14 } },
}
-- Sends the star around himself, as he once did with worlds
acts.orbit = {
	to = 3.6, cues = { { 0.8, every = 0.4, burst = "sparkle", count = 1, size = 0.3, at = "Weapon" } },
	hips = { { 0.6, 0, 0, 0, -4, -2 }, { 3, 0, 0, 0, -4, -2 }, { 3.6 } }, chest = { { 0.6, 2, -3 }, { 3, 2, -3 }, { 3.6 } }, head = { { 0.6, -10, -2 }, { 1.1, 20, -4 }, { 1.6, 40, -2 }, { 2.1, 10, 2 }, { 2.8, -20, 0 }, { 3.6 } },
	left = { { 0.6, 0.4, -0.3, 0.46, 14, 60, -20 }, { 2.8, 0.4, -0.3, 0.46, 14, 60, -20 }, { 3.6 } },
	orb = { { 0.5, 0.6, 0.9, 1, 60 }, { 1, 2.4, 0.6, 1.2, 160 }, { 1.5, 3.8, 0.5, -0.8, 260 }, { 2, 2, 0.7, -3, 360 }, { 2.5, -0.6, 0.9, -2.4, 460 }, { 3, -0.7, 1.1, -0.6, 560 }, { 3.6, 0, 1.15, 0.1, 720 } },
}
-- Looks at his empty hand, and closes it
acts.grasp = {
	to = 3, fists = { 0.12, 0.2 },
	hips = { { 0.7, 0, 0, 0, -4, -1 }, { 2.2, 0, 0, 0, -4, -1 }, { 3 } }, chest = { { 0.7, 0, 0 }, { 2.2, 0, 0 }, { 3 } }, head = { { 0.7, 16, 20, 4 }, { 1.9, 16, 18, 4 }, { 2.3, 6, 2 }, { 3 } },
	right = { { 0.4, 0.2, -0.6, 0.1, 20 }, { 0.8, 0.1, -0.36, 0.5, 14, 84, -10 }, { 1.9, 0.1, -0.34, 0.5, 14, 84, -10 }, { 2.4, 0.2, -0.6, 0.1, 20 }, { 3 } },
}
-- Comes down from above, as if the ground had to wait for him
acts.turn = {
	to = 1.2, cues = { { 0.1, burst = "sparkle", count = 6, size = 0.4, up = 1.5 }, { 0.62, burst = "puff", count = 4, size = 0.5, up = 0.2 } },
	body = { { 0, 0, 1.9, -1.6 }, { 0.4, 0, 0.7, -0.4 }, { 0.66 }, { 1.2 } },
	hips = { { 0, 0, 0, 0, -16, 2 }, { 0.66, 0, -0.1, 0, -12, 0 }, { 0.8, 0, -0.2, 0, -12, 0 }, { 1.2 } }, chest = { { 0, 4, 2 }, { 0.6, 4, -4 }, { 1.2 } }, head = { { 0, 0, 14 }, { 0.6, 0, 8 }, { 1.2 } },
	left = { { 0, 0.6, -0.4, 0.2, 10, 40 }, { 0.6, 0.4, -0.36, 0.42, 14, 80, -14 }, { 1.2 } }, orb = { { 0, 0.6, 2.4, -0.6, -200 }, { 0.6, 0.1, 1.5, 0, -60 }, { 1.2 } }, right = { { 0, 0.6, -0.6, 0.1, 10, 50 }, { 0.6, 0.4, -0.75, 0, 20, 20 }, { 1.2 } },
	leftFoot = { { 0, 0, 0.1, 0.05, -4, 56 }, { 0.5, 0, 0.06, 0.1, -10, 40 }, { 0.72 }, { 1.2 } }, rightFoot = { { 0, 0, 0.35, -0.2, 6, 62 }, { 0.5, 0.04, 0.14, 0, 12, 44 }, { 0.8 }, { 1.2 } },
}
-- The star lifted high over all of them
acts.skillReady = {
	to = 0.8, sway = 0.4, shine = 2.6, fists = { 0.05, 0.1 }, cues = { { 0.5, every = 0.5, burst = "sparkle", count = 2, size = 0.4, at = "LeftHand", up = 1 } },
	hips = { { 0.6, 0, 0.02, 0, -10, -3 } }, chest = { { 0.6, 4, -6 } }, head = { { 0.6, 0, -6 } },
	left = { { 0.6, 0.26, 0.72, 0.4, 10, 40, -20 } }, orb = { { 0.6, 0, 1.5, 0.2, 160 } }, right = { { 0.6, 0.6, -0.5, 0.2, 10, 70 } },
	leftFoot = { { 0.4, 0, 0, 0.25, -8 } }, rightFoot = { { 0.4, 0.1, 0, -0.1, 20 } },
}
-- The star held out at them, his fingers closing
acts.specialReady = {
	to = 0.8, sway = 0.4, shine = 2.6, fists = { 0.35, 0.3 }, cues = { { 0.5, every = 0.35, burst = "puff", count = 1, size = 0.5, at = "LeftHand" } },
	hips = { { 0.6, 0, -0.12, 0.1, 26, 2 } }, chest = { { 0.6, 10, 1 } }, head = { { 0.6, 0, 7 } },
	left = { { 0.6, 0.04, 0.04, 0.86, 8, -10, -50 } }, orb = { { 0.6, 0.1, 0.1, 1.5, 200 } }, right = { { 0.6, -0.2, -0.62, -0.4, 40, -60 } },
	leftFoot = { { 0.4, 0, 0, 0.6, -2 } }, rightFoot = { { 0.4, 0.15, 0, -0.35, 44 } },
}
-- Won: the star goes back to where it belongs, and he opens his arms to the sky
acts.victory = {
	hit = 0.7, to = 1.9, fists = { 0.05, 0.05 }, cues = { { 0.7, sound = "chimes", pitch = 0.6, burst = "sparkle", count = 18, size = 0.5, at = "Weapon" }, { 1, every = 0.5, burst = "sparkle", count = 2, size = 0.35, at = "Weapon" } },
	hips = { { 0.3, 0, -0.1, 0, -8, 4 }, { 0.8, 0, 0.02, 0, -4, -4 }, { 1.9, 0, 0, 0, -4, -3 } }, chest = { { 0.3, 0, 8 }, { 0.8, 0, -10 }, { 1.9, 0, -8 } }, head = { { 0.3, 0, 12 }, { 0.8, 0, -16 }, { 1.4, 0, -10 }, { 1.9, 0, -4 } },
	left = { { 0.3, 0.1, -0.5, 0.5, 14, 60 }, { 0.8, 0.72, -0.12, 0.3, 6, 70 }, { 1.9, 0.72, -0.18, 0.3, 6, 70 } }, right = { { 0.3, 0.1, -0.5, 0.5, 14, 60 }, { 0.8, 0.72, -0.12, 0.3, 6, 70 }, { 1.9, 0.72, -0.18, 0.3, 6, 70 } },
	orb = { { 0.3, 0.7, 1, 0.3, 90 }, { 0.8, 2.1, 3.1, -0.4, 420 }, { 1.9, 2.1, 3.2, -0.4, 720 } },
	leftFoot = { { 0.4, -0.05, 0, 0.15, -14 } }, rightFoot = { { 0.4, 0.08, 0, 0.1, 14 } },
}

return acts
