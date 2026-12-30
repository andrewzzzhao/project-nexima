-- How Orion moves. Data.Acts explains the numbers. A star floats over his open left hand.
local acts = {}
local DUST = Color3.fromRGB(214, 204, 240)

-- Where the star floats while he stands: above his open palm, not higher than his chest and outside of his shoulder. Nobody who looks
-- at him from the front, or up to 45 degrees from the side, may see it before his face, and that is true for whatever else he does
-- in his line, too.
local function home(seconds, turn) return { seconds, -0.25, 0.62, 0.02, turn } end

-- He shows them the star. The other hand is behind his back. His look over his shoulder is only for his turn: from the front, the ring
-- would run before his face
acts.idle = {
	fidgets = { "offers", "orbit", "greets" }, inOrder = true, first = "aside", often = 1.3, breath = 4.6, restless = 1.2, shift = 1.4,
	fists = { 0.06, 0.3, wave = { 0.3, 0 } }, -- his fingers turn it
	hips = { { 0, 0, 0, 0, -12, -2 } }, chest = { { 0, 4, -3 } }, head = { { 0, 4, 4 } },
	left = { { 0, 0.52, -0.76, 0.2, 18, 88, -14 } }, orb = { home(0) }, right = { { 0, -0.2, -0.62, -0.4, 40, -60 } },
	leftFoot = { { 0, 0, 0, 0.1, -12 } }, rightFoot = { { 0, 0.05, 0, 0.12, 14 } },
}
-- Sends the star around himself, as he once did with worlds: it passes before his chest. He follows it with his eyes, and behind him
-- they find us
acts.orbit = {
	to = 3.4, face = { { 0, "Calm" }, { 1.9, "Smirk" }, { 2.8, "Calm" } }, cues = { { 0.4, sound = "star.pass", volume = 0.25 }, { 0.6, every = 0.2, till = 2.6, burst = "sparkle", count = 1, size = 0.3, at = "Weapon" } },
	hips = { { 0.5, 0, -0.1, 0, -10, 2 }, { 1.1, 0, 0, 0, 6, -2 }, { 1.8, 0.05, 0.02, 0, 30, -3, 2 }, { 2.6, 0.05, 0, 0, 31, -3, 2 }, { 3.4 } }, chest = { { 0.5, -4, 4 }, { 1.1, 14, -3 }, { 1.8, 42, -5 }, { 2.6, 43, -5 }, { 3.4 } },
	head = { { 0.5, -16, 3 }, { 1, 24, 2 }, { 1.4, 74, 3 }, { 1.8, 140, -2, 5 }, { 2.6, 142, -4, 7 }, { 3.05, 40, 3 }, { 3.4 } },
	left = { { 0.3, 0.5, -0.8, 0.24, 18, 84, -10 }, { 0.6, 0.46, -0.64, 0.34, 14, 66, -20 }, { 2.6, 0.5, -0.66, 0.26, 14, 72, -20 }, { 3.4 } },
	orb = { { 0.25, -0.2, 0.44, 0.2, 20 }, { 0.5, 0.7, 0.06, 1.3, 60 }, { 1, 2.6, 0.02, 1.4, 160 }, { 1.5, 4, 0.2, -0.6, 260 }, { 2, 2.1, 0.5, -2.8, 360 }, { 2.5, -0.6, 0.4, -2, 460 }, { 2.9, -0.8, 0.42, -0.6, 560 }, home(3.4, 720) },
	leftFoot = { { 1.1 }, { 1.7, -0.02, 0, 0.16, 6, 14 }, { 2.7, -0.02, 0, 0.16, 6, 14 }, { 3.2 } },
}
-- A star comes out of his free hand. He looks at us over it, and closes his fingers around it again
acts.offers = {
	to = 2.7, face = { { 0, "Calm" }, { 1.2, "Smirk" }, { 2.1, "Calm" } }, cues = {
		{ 0.45, fists = { 0.06, 0.04 } }, { 0.75, sound = "star.point", volume = 0.35, burst = "star", count = 1, size = 0.3, at = "RightHand", up = 0.55 }, { 0.8, every = 0.12, till = 1.6, burst = "sparkle", count = 1, size = 0.26, at = "RightHand", up = 0.55 },
		{ 1.66, fists = { 0.06, 1 } }, { 2.3, fists = { 0.06, 0.3 } },
	},
	body = { { 0.08 }, { 0.6, 0, 0, 0, 62 }, { 1.95, 0, 0, 0, 62 }, { 2.6 } },
	hips = { { 0.3, 0, -0.18, 0, 6, 5 }, { 0.65, -0.05, 0.03, 0, 10, -4, -2 }, { 1.9, -0.05, 0.02, 0, 12, -3, -2 }, { 2.3, 0, -0.1, 0, 0, 2 }, { 2.7 } }, chest = { { 0.3, 6, 6 }, { 0.65, 20, -5 }, { 1.9, 24, -6, -2 }, { 2.7 } },
	head = { { 0.25, 40, 6 }, { 0.6, 52, 14, 3 }, { 0.95, 54, 13, 3 }, { 1.25, 84, -2, 5 }, { 1.9, 86, -4, 7 }, { 2.3, 24, 6 }, { 2.7 } },
	right = { { 0.35, 0.36, -0.66, 0.05, 24 }, { 0.75, 0.4, -0.32, 0.5, 16, 84, -10 }, { 1.55, 0.42, -0.26, 0.5, 16, 84, -10 }, { 1.8, 0.4, -0.36, 0.44, 18, 60, -10 }, { 2.2, 0.32, -0.7, -0.1, 26, -10 }, { 2.7 } }, left = { { 0.35, 0.56, -0.9, 0.16, 18, 88, -14 }, { 2, 0.56, -0.92, 0.16, 18, 88, -14 }, { 2.6 } }, orb = { { 0.35, -0.25, 0.42, 0.02, 60 }, { 2, -0.25, 0.4, 0.02, 270 }, home(2.7, 360) },
	leftFoot = { { 0.18 }, { 0.42, -0.04, 0, 0.12, -24 }, { 2.05, -0.04, 0, 0.12, -24 }, { 2.35 }, { 2.7 } }, rightFoot = { { 0.26 }, { 0.54, 0.06, 0, 0, 8 }, { 2.15, 0.06, 0, 0, 8 }, { 2.5 }, { 2.7 } },
}
-- He looks up at his night, and then he greets us as a king does: a hand on his heart, his eyes closed for a moment
acts.greets = {
	to = 2.8, face = { { 0, "Calm" }, { 1.15, "Closed" }, { 1.55, "Calm" } }, fists = { 0.06, 0.14 }, cues = { { 1.2, sound = "cloth", volume = 0.35 } },
	body = { { 0.08 }, { 0.7, 0, 0, 0, 84 }, { 2.05, 0, 0, 0, 84 }, { 2.7 } },
	hips = { { 0.3, 0, -0.16, 0, 6, 5 }, { 0.75, 0, 0.04, 0, -4, -4 }, { 1.05, 0, 0.03, 0, -2, -4 }, { 1.35, 0, -0.1, 0, 12, 5 }, { 1.7, -0.03, 0, 0, 12, -2, -1 }, { 2.05, -0.03, 0, 0, 12, -2, -1 }, { 2.4, 0, -0.1, 0, 0, 2 }, { 2.8 } },
	chest = { { 0.3, 4, 5 }, { 0.75, 2, -9 }, { 1.05, 6, -9 }, { 1.35, 20, 7 }, { 1.7, 20, -5 }, { 2.05, 20, -5 }, { 2.8 } },
	head = { { 0.3, 30, 0 }, { 0.7, 12, -20, -2 }, { 1, 20, -21, -2 }, { 1.35, 60, 13, 3 }, { 1.65, 64, -3, 4 }, { 2.05, 66, -5, 5 }, { 2.45, 18, 5 }, { 2.8 } },
	right = { { 0.8 }, { 1.05, 0.3, -0.5, 0.2, 28, -20 }, { 1.35, -0.08, -0.16, 0.46, 30, -30 }, { 2.05, -0.08, -0.14, 0.46, 30, -30 }, { 2.35, 0.3, -0.6, 0.05, 28, -20 }, { 2.8 } }, left = { { 0.35, 0.58, -0.94, 0.14, 18, 88, -14 }, { 2.1, 0.58, -0.94, 0.14, 18, 88, -14 }, { 2.7 } }, orb = { { 0.35, -0.25, 0.4, 0.02, 60 }, { 2.1, -0.25, 0.36, 0.02, 280 }, home(2.8, 360) },
	leftFoot = { { 0.18 }, { 0.44, -0.04, 0, 0.12, -28 }, { 2.15, -0.04, 0, 0.12, -28 }, { 2.45 }, { 2.8 } }, rightFoot = { { 0.28 }, { 0.58, 0.06, 0, 0.02, 8 }, { 2.25, 0.06, 0, 0.02, 8 }, { 2.6 }, { 2.8 } },
}
-- Comes down out of the air on one foot, and his star follows him
acts.turn = {
	to = 1.2, face = "Calm", cues = { { 0.24, burst = "puff", color = DUST, count = 5, size = 0.45, up = 0.2 }, { 0.62, burst = "sparkle", count = 5, size = 0.35, at = "Weapon" } },
	body = { { 0, 0, 1.25, -1.7, 0, -4 }, { 0.12, 0, 0.75, -0.8, 0, -2 }, { 0.24, 0, 0, -0.1 }, { 0.32 }, { 1.2 } },
	hips = { { 0, 0, 0, 0, -18, -3 }, { 0.24, 0, -0.12, 0, -6, 1 }, { 0.4, 0, -0.66, 0, 6, 11 }, { 0.62, 0, -0.5, 0, 0, 7 }, { 1.2 } }, chest = { { 0, 4, -8 }, { 0.26, 4, 2 }, { 0.42, 2, 12 }, { 0.7, 4, 0 }, { 1.2 } }, head = { { 0, 0, 14 }, { 0.42, 0, 4 }, { 0.8, 0, -2 }, { 1.2 } },
	left = { { 0, 0.84, 0.06, 0.1, 10, 40 }, { 0.3, 0.7, -0.1, 0.26, 12, 60 }, { 0.7, 0.56, -0.68, 0.24, 16, 84, -14 }, { 1.2 } }, orb = { { 0, 0.5, 2.6, -0.6, -260 }, { 0.3, 0.1, 2.2, -0.5, -170 }, { 0.5, -0.3, 1.5, -0.3, -100 }, { 0.72, -0.4, 0.86, -0.1, -30 }, { 1.2 } }, right = { { 0, 0.84, 0.02, -0.1, 10, 40 }, { 0.32, 0.72, -0.3, -0.1, 16, 20 }, { 0.8, 0.3, -0.76, -0.2, 26, -20 }, { 1.2 } },
	leftFoot = { { 0, 0, 0, 0.3, -6, 30 }, { 0.2, 0, 0, 0.3, -8, 12 }, { 0.26, 0, 0, 0.3, -10 }, { 0.8, 0, 0, 0.3, -10 }, { 0.94, 0, 0.06, 0.2, -10, 8 }, { 1.06 }, { 1.2 } }, rightFoot = { { 0, 0.05, 0.7, -0.5, 10, 62 }, { 0.24, 0.05, 0.4, -0.5, 12, 50 }, { 0.38, 0.1, 0, -0.45, 28, 14 }, { 0.72, 0.1, 0, -0.45, 28, 10 }, { 0.86, 0.08, 0.08, -0.1, 20, 14 }, { 1 }, { 1.2 } },
}
-- Won: the star goes back to where it belongs, and he opens his arms to the sky
acts.victory = {
	hit = 0.7, to = 1.9, face = "Calm", fists = { 0.05, 0.05 }, cues = { { 0.7, sound = "star.figure", volume = 0.7, burst = "sparkle", count = 18, size = 0.5, at = "Weapon" }, { 1, every = 0.5, burst = "sparkle", count = 2, size = 0.35, at = "Weapon" } },
	hips = { { 0.3, 0, -0.1, 0, -8, 4 }, { 0.8, 0, 0.02, 0, -4, -4 }, { 1.9, 0, 0, 0, -4, -3 } }, chest = { { 0.3, 0, 8 }, { 0.8, 0, -10 }, { 1.9, 0, -8 } }, head = { { 0.3, 0, 12 }, { 0.8, 0, -16 }, { 1.4, 0, -10 }, { 1.9, 0, -4 } },
	left = { { 0.3, 0.14, -0.66, 0.46, 14, 60 }, { 0.8, 0.72, -0.12, 0.3, 6, 70 }, { 1.9, 0.72, -0.18, 0.3, 6, 70 } }, right = { { 0.3, 0.14, -0.66, 0.46, 14, 60 }, { 0.8, 0.72, -0.12, 0.3, 6, 70 }, { 1.9, 0.72, -0.18, 0.3, 6, 70 } },
	orb = { { 0.3, 0.7, 0.1, 0.5, 90 }, { 0.42, -0.5, 0, 0.1, 150 }, { 0.55, -0.7, 0.8, -0.5, 240 }, { 0.68, 0.3, 2.2, -0.6, 330 }, { 0.86, 2.1, 3.1, -0.4, 440 }, { 1.9, 2.1, 3.2, -0.4, 720 } }, -- up beside him, not past his face
	leftFoot = { { 0.4, -0.05, 0, 0.15, -14 } }, rightFoot = { { 0.4, 0.08, 0, 0.1, 14 } },
}
-- After the last blow: his star comes home to his hand
acts.finish = {
	to = 2.2, sway = 0.35, fists = { 0.05, 0.3 }, face = { { 0, "Calm" }, { 0.5, "Closed" }, { 1.5, "Calm" } }, cues = { { 0.9, sound = "star.pass", volume = 0.6, burst = "sparkle", count = 8, size = 0.35, at = "Weapon" } },
	hips = { { 0, 0, -0.16, 0.05, 6, 4 }, { 0.15, 0, -0.18, 0.05, 6, 4 }, { 0.9, 0, -0.02, 0, -8, -1 }, { 2.2, 0, 0, 0, -8, -2 } }, chest = { { 0, 4, 6 }, { 0.15, 5, 6 }, { 0.9, 4, -2 }, { 2.2, 4, -4 } },
	head = { { 0, 2, 0 }, { 0.9, 4, 12 }, { 1.4, 4, 12 }, { 1.75, 22, -3 }, { 2.2, 22, -3 } },
	left = { { 0, 0.4, 0.3, 0.8, 10, 40 }, { 0.15, 0.42, 0.28, 0.78, 10, 44 }, { 0.85, 0.54, -0.68, 0.26, 16, 86, -14 }, { 2.2, 0.52, -0.74, 0.22, 16, 88, -14 } }, orb = { { 0, 0.5, 1.05, 2, 0 }, { 0.15, 0.5, 1.12, 1.9, 40 }, { 0.5, -1.1, 1.3, 0.3, 170 }, { 0.85, -0.3, 0.75, 0.02, 300 }, home(2.2, 420) },
	right = { { 0, 0.4, -0.7, -0.2, 20 }, { 0.8, -0.2, -0.62, -0.4, 40, -60 } },
	leftFoot = { { 0, 0, 0, 0.35, -8 } }, rightFoot = { { 0, 0.08, 0, -0.2, 22 } },
}

-- The night pays its tribute, and he takes it with one hand
acts.boost = {
	to = 1.15, face = { { 0, "Closed" }, { 0.4, "Calm" } }, shine = 2.6, cues = { { 0.42, burst = "sparkle", count = 3, size = 0.35, at = "Weapon" }, { 0.12, fists = { 0.6, 0.3 } }, { 0.36, fists = { 0, 0.3 } } },
	hips = { { 0.18, 0, -0.1, 0, -10, 2 }, { 0.42, 0, 0, 0, -8, -4 }, { 0.76, 0, 0, 0, -8, -3 }, { 1.15 } }, chest = { { 0.18, 4, 5 }, { 0.42, 2, -9 }, { 0.76, 2, -7 }, { 1.15 } }, head = { { 0.18, 4, 11 }, { 0.42, 4, -6 }, { 0.76, 4, -3 }, { 1.15 } },
	left = { { 0.18, 0.5, -0.82, 0.2, 18, 80, -10 }, { 0.42, 0.64, -0.6, 0.24, 16, 88, -14 }, { 0.76, 0.63, -0.63, 0.24, 16, 88, -14 }, { 1.15 } }, orb = { { 0.18, -0.2, 0.56, 0.02, 30 }, { 0.42, -0.3, 0.76, 0.02, 200 }, { 0.76, -0.3, 0.72, 0.02, 290 }, home(1.15, 360) },
}
-- Against a gust he holds the arm before his face that doesn't carry the star
acts.gale = {
	like = "gale", fists = { 0.2, 0.6 }, left = { { 0.12, 0.62, -0.62, 0.1, 20, 70 }, { 0.6, 0.6, -0.7, 0.12, 20, 80 }, { 0.9 } },
	right = { { 0.12, 0.3, 0.1, 0.5, 40, -30 }, { 0.26, 0.2, 0.34, 0.56, 50, -30 }, { 0.6, 0.2, 0.24, 0.56, 46, -30 }, { 0.9 } },
}
-- Somebody beside him is hit: his star goes to the outside with his hand, not up before his face
for name, ahead in { startleLeft = 0.07, startleRight = -0.42 } do
	acts[name] = { like = name, face = "Stern", left = { { 0.12, 0.66, -0.54, ahead, 20, 70 }, { 0.8, 0.63, -0.6, ahead, 20, 80 }, { 1.3 } } }
end
-- Whatever he does with his free hand or with his head alone, the star makes room for it and floats a bit farther out meanwhile
local function beside(from, till, to) return { { from, -0.55, 0.45, -0.2, 60 }, { till, -0.55, 0.45, -0.2, 300 }, home(to, 360) } end
acts.catch = { like = "catchRight", orb = beside(0.26, 0.85, 1.2) }
for _, name in { "gaze", "gazeRight" } do acts[name] = { like = "gazeRight", orb = { { 0.35, -0.55, 0.45, -0.2, 60 }, { 2, -0.55, 0.45, -0.2, 360 } } } end
acts.thanksLeft, acts.thanksRight = { like = "thanksLeft", orb = beside(0.3, 1.3, 1.7) }, { like = "thanksRight", orb = beside(0.3, 1.3, 1.7) }
acts.touch = { like = "touch", left = { { 0.28, 0.72, -0.34, 0.26, 22, 84, -14 }, { 1, 0.72, -0.37, 0.26, 22, 84, -14 }, { 1.5 } } }
acts.touchRight = { like = "touchRight", orb = beside(0.28, 1, 1.5) }
-- His star flies before him and takes the worst of it
acts.hurt = {
	to = 0.85, face = "Stern", settle = 0.4, fists = { 0, 0.3 }, cues = { { 0.03, sound = "star.pass", volume = 0.6, burst = "sparkle", count = 10, size = 0.4, at = "Weapon" } },
	body = { { 0.1, 0, 0, -0.3 }, { 0.32, 0, 0.06, -0.55 }, { 0.54, 0, 0, -0.45 }, { 0.85 } },
	hips = { { 0.07, 0, -0.12, -0.2, -20, -8, -3 }, { 0.3, 0, -0.24, -0.12, -18, 2 }, { 0.85 } }, chest = { { 0.07, -8, -12, 3 }, { 0.3, -4, 6 }, { 0.85 } }, head = { { 0.07, 4, 10, -5 }, { 0.3, 6, 10 }, { 0.5, 2, -2 }, { 0.85 } },
	left = { { 0.07, 0.24, -0.1, 0.74, 14, 0, -60 }, { 0.32, 0.24, -0.12, 0.7, 14, 0, -60 }, { 0.6, 0.38, -0.42, 0.46, 16, 60, -20 }, { 0.85 } }, orb = { { 0.06, 0, -0.1, 1.5, 120 }, { 0.32, 0, 0, 1.1, 260 }, { 0.6, -0.1, 0.6, 0.3, 340 }, home(0.85, 360) }, right = { { 0.1, 0.5, -0.5, -0.3, 24 }, { 0.32, 0.4, -0.6, -0.36, 30, -40 }, { 0.85 } },
	rightFoot = { { 0.12, 0.08, 0.12, -0.35, 18, 18 }, { 0.22, 0.1, 0, -0.5, 20, 10 }, { 0.54, 0.1, 0, -0.5, 20, 10 }, { 0.7, 0.06, 0.1, -0.2, 16, 14 }, { 0.85 } },
}
-- The blow lifts him off the ground, and he lets himself down again when he likes
acts.stagger = {
	to = 1.6, face = { { 0, "Pain" }, { 0.4, "Stern" }, { 1, "Calm" } }, settle = 0.4, fists = { 0, 0 },
	cues = { { 0.03, sound = "star.pass", pitch = 0.8, burst = "sparkle", count = 14, size = 0.5, at = "Weapon" }, { 0.3, burst = "sparkle", count = 5, size = 0.34, up = 0.3 }, { 0.6, burst = "sparkle", count = 5, size = 0.34, up = 0.3 }, { 1.18, burst = "puff", color = DUST, count = 3, size = 0.3, up = 0.15 } },
	body = { { 0.08, 0, 0.4, -0.7, 0, -8 }, { 0.26, 0, 1.0, -1.6, 0, -14 }, { 0.5, 0, 1.15, -2.15, 0, -5 }, { 0.8, 0, 1.0, -1.9, 0, 2 }, { 1.18, 0, 0, -0.2, 0, 3 }, { 1.3 }, { 1.6 } },
	hips = { { 0.08, 0, -0.1, -0.2, -16, -10 }, { 0.26, 0, -0.05, 0, -18, 4 }, { 0.5, 0, 0, 0, -16, 0 }, { 0.9, 0, 0, 0, -14, 0 }, { 1.2, 0, -0.1, 0, -12, 2 }, { 1.34, 0, -0.34, 0, -12, 4 }, { 1.6 } },
	chest = { { 0.08, -6, -18 }, { 0.26, 0, 12 }, { 0.5, 2, 2 }, { 0.9, 4, -6 }, { 1.6 } }, head = { { 0.08, 0, 16 }, { 0.28, 0, 22 }, { 0.5, 2, 10 }, { 0.7, 2, 8 }, { 1.2, 2, 14 }, { 1.6 } },
	left = { { 0.09, 0.5, 0.2, 0.56, 10 }, { 0.3, 0.7, 0.1, 0.4, 8, 20 }, { 0.6, 0.8, -0.1, 0.24, 8, 40 }, { 1.05, 0.66, -0.3, 0.3, 10, 60 }, { 1.6 } }, right = { { 0.09, 0.6, 0.2, 0.44, 12 }, { 0.3, 0.78, 0.1, 0.2, 8, 20 }, { 0.6, 0.84, -0.1, 0.1, 8, 40 }, { 1.05, 0.6, -0.5, 0, 14, 20 }, { 1.6 } },
	orb = { { 0.07, 0, 0.2, 1.4, 160 }, { 0.3, 0.5, 0.8, 0.6, 420 }, { 0.7, 0.2, 1.1, 0.2, 640 }, home(1.2, 710), home(1.6, 720) },
	leftFoot = { { 0.1, 0, 0, 0.3, -10, 20 }, { 0.28, 0, -0.05, 0.36, -8, 36 }, { 0.8, 0, -0.05, 0.12, -8, 40 }, { 1.12, 0, 0, 0.1, -10, 30 }, { 1.26 }, { 1.6 } }, rightFoot = { { 0.1, 0.05, 0, 0.1, 10, 26 }, { 0.28, 0.05, 0.1, -0.1, 10, 46 }, { 0.8, 0.05, 0.16, -0.2, 10, 48 }, { 1.14, 0.05, 0.1, 0, 12, 34 }, { 1.32 }, { 1.6 } },
}
-- For a look at his face: the star rises out of his hand beside his shoulder, and he opens his eyes to it
acts.portrait = {
	to = 1.2, face = { { 0, "Closed" }, { 0.46, "Calm" }, { 0.8, "Smirk" } }, fists = { 0.05, 0.05 }, sway = 0.3,
	cues = { { 0.05, sound = "star.pass" }, { 0.4, burst = "star", count = 1, size = 0.15, at = "Weapon" }, { 0.45, every = 0.16, burst = "sparkle", count = 2, size = 0.26, at = "Weapon" } },
	hips = { { 0, 0, -0.06, 0, 10, 3 }, { 0.5, 0, 0, 0, -4, -1 }, { 1.2, 0, 0, 0, -6, -1 } }, chest = { { 0, 6, 8 }, { 0.5, 0, -4 }, { 1.2, 0, -4 } },
	head = { { 0, 10, 18 }, { 0.36, 14, 4 }, { 0.62, -18, 0 }, { 1.2, -24, 1 } },
	left = { { 0, 0.5, -0.76, 0.24, 20, 80, -10 }, { 0.5, 0.66, -0.58, 0.26, 20, 84, -10 }, { 1.2, 0.68, -0.56, 0.26, 20, 84, -10 } }, orb = { { 0, 0.1, 0.4, 0.05, 0 }, { 0.5, -0.2, 0.95, 0.05, 200 }, { 1.2, -0.2, 1, 0.05, 420 } },
	right = { { 0, 0.3, -0.66, 0.3, 20 }, { 0.4, 0.4, -0.3, 0.5, 20, 50 }, { 0.7, 0.44, 0.06, 0.56, 16, 40 }, { 1.2, 0.46, 0.1, 0.56, 16, 40 } },
	leftFoot = { { 0, 0, 0, 0.15, -10 } }, rightFoot = { { 0, 0.08, 0, 0, 16 } },
}
-- Has come when somebody wished for him: the orb rises over one hand, and he looks down at whoever called
acts.arrive = {
	to = 1.6, face = { { 0, "Closed" }, { 0.4, "Calm" } }, fists = { 0.05, 0.05 }, sway = 0.3,
	cues = { { 0.05, sound = "star.pass" }, { 0.5, burst = "sparkle", count = 10, size = 0.4, at = "Weapon" }, { 1, every = 0.5, burst = "sparkle", count = 2, size = 0.3, at = "Weapon" } },
	hips = { { 0, 0, -0.08, 0, -8, 4 }, { 0.6, 0, 0.02, 0, -4, -3 }, { 1.6, 0, 0, 0, -4, -3 } }, chest = { { 0, 0, 8 }, { 0.6, 0, -8 }, { 1.6, 0, -7 } },
	head = { { 0, 4, 14 }, { 0.6, -14, -6 }, { 1.6, -16, -3 } },
	left = { { 0, 0.5, -0.78, 0.24, 14, 70 }, { 0.6, 0.66, -0.6, 0.22, 14, 84, -10 }, { 1.6, 0.66, -0.64, 0.22, 14, 84, -10 } }, orb = { { 0, -0.1, 0.6, 0.02, 0 }, { 0.6, -0.3, 0.8, 0.02, 240 }, { 1.6, -0.3, 0.84, 0.02, 460 } },
	right = { { 0, 0.3, -0.66, 0.2, 20 }, { 0.6, 0.5, -0.5, 0.36, 20, 70, -10 }, { 1.6, 0.52, -0.46, 0.36, 20, 70, -10 } },
	leftFoot = { { 0, -0.05, 0, 0.15, -14 } }, rightFoot = { { 0, 0.08, 0, 0.1, 14 } },
}
-- Seen from behind: his finger draws a king on the sky
acts.draws = {
	hit = 0.72, to = 2, face = { { 0, "Calm" }, { 0.6, "Stern" } }, fists = { 0.12, 2 }, strokes = true, cues = { { 0, every = 0.06, till = 0.8, burst = "sparkle", count = 2, size = 0.3, at = "RightHand", up = 0.4 } },
	hips = { { 0, 0, -0.1, 0, -6, 4 }, { 0.3, 0, 0, 0, 4, -2 }, { 0.72, 0, 0.02, 0, 8, -5 }, { 2, 0, 0.02, 0, 8, -5 } }, chest = { { 0, 6, 6 }, { 0.3, -4, -4 }, { 0.72, -10, -12 }, { 2, -10, -12 } }, head = { { 0, 6, 4 }, { 0.3, 4, -10 }, { 0.72, 4, -24 }, { 2, 4, -24 } },
	right = { { 0, 0.2, -0.66, 0.5, 16 }, { 0.16, -0.2, -0.1, 0.86, 14 }, { 0.34, 0.5, 0.36, 0.74, 10 }, { 0.5, 0, 0.62, 0.72, 12 }, { 0.72, 0.3, 0.93, 0.2, 8 }, { 2, 0.3, 0.95, 0.14, 8 } },
	leftFoot = { { 0, 0, 0, 0.2, -12 } }, rightFoot = { { 0, 0.05, 0, -0.1, 20 } },
}
-- The film of Night of Kings begins with his hand, palm to the ground. It sinks as slowly as a weight that nobody can hold up:
-- kneel …
acts.commands = {
	to = 1.2, sway = 0.25, face = { { 0, "Closed" }, { 0.36, "Calm" }, { 0.74, "Stern" } }, fists = { 0.12, 0 },
	cues = { { 0.05, sound = "star.pass" }, { 0.3, every = 0.14, burst = "sparkle", count = 1, size = 0.24, at = "RightHand", up = -0.3 } },
	hips = { { 0, 0, 0.03, 0, 8, -3 }, { 0.5, 0, 0, 0, 2, -1 }, { 1.2, 0, -0.08, 0, 0, 1 } }, chest = { { 0, -6, -6 }, { 0.5, 0, -2 }, { 1.2, 4, 3 } },
	head = { { 0, 2, 14 }, { 0.3, -6, 8 }, { 0.64, -18, -2 }, { 1.2, -22, -4 } },
	right = { { 0, 0.26, 0.52, 0.62, 40, -84, 58 }, { 0.3, 0.3, 0.46, 0.68, 40, -84, 52 }, { 1.05, 0.34, 0.06, 0.82, 40, -84, 8 }, { 1.2, 0.34, 0.03, 0.82, 40, -84, 4 } },
	left = { { 0, -0.2, -0.62, -0.4, 40, -60 } }, orb = { { 0, -1.2, 1.6, -1.4, 0 }, { 1.2, -1.2, 1.75, -1.4, 160 } },
	leftFoot = { { 0, 0, 0, 0.15, -10 } }, rightFoot = { { 0, 0.08, 0, 0, 16 } },
}
-- … then he writes it into the air with one finger. At each of these times it is at another corner, and all of them are a crown.
-- After the last one it has uncovered his face, and his hand sends what it wrote up to where it belongs …
local CORNERS = { 0.03, 0.14, 0.24, 0.38, 0.5, 0.62, 0.74 }
acts.signs = {
	to = 1.4, sway = 0.2, strokes = true, fists = { 0.12, 2 }, face = { { 0, "Calm" }, { 0.5, "Stern" }, { 0.86, "Smirk" } }, corners = CORNERS,
	cues = { { 0.8, fists = { 0.12, 0 } } },
	hips = { { 0, -0.05, -0.08, 0, -2, 2 }, { 0.45, 0.12, 0, 0, 2, -1 }, { CORNERS[7], 0.3, 0, 0, 5, -3 }, { 1.4, 0.2, 0, 0, 8, -2 } }, chest = { { 0, 2, 2 }, { 0.45, 6, -4 }, { CORNERS[7], 10, -7 }, { 1.4, 12, -5 } },
	head = { { 0, 10, 0 }, { 0.14, 14, -8 }, { 0.38, 18, -9 }, { 0.62, 24, -6 }, { 0.8, 20, 2 }, { 1, 2, -6 }, { 1.4, 0, -6 } },
	right = {
		{ 0, 0.33, 0, 0.47, 14 }, { CORNERS[1], 0.33, 0, 0.47, 14 }, { CORNERS[2], 0.2, 0.44, 0.55, 12 }, { CORNERS[3], 0.38, 0.19, 0.53, 14 }, { CORNERS[4], 0.41, 0.7, 0.5, 12 }, { CORNERS[5], 0.53, 0.17, 0.61, 14 },
		{ CORNERS[6], 0.68, 0.47, 0.53, 12 }, { CORNERS[7], 0.73, -0.04, 0.63, 14 }, { 0.86, 0.72, -0.12, 0.4, 18, 40 }, { 1, 0.66, 0.72, 0.34, 14, 70, -20 }, { 1.4, 0.68, 0.7, 0.3, 14, 70, -20 },
	},
	left = { { 0, -0.2, -0.62, -0.4, 40, -60 } }, orb = { { 0, -1.4, 14, 2, 0 }, { 1.4, -1.4, 14, 2, 100 } },
	leftFoot = { { 0, -0.05, 0, 0.12, -14 } }, rightFoot = { { 0, 0.1, 0, 0, 16 } },
}
-- … and those who are left on their knees see how he gets the one crown that there is. It has a weight: his head gives way to it,
-- and comes up again. His hand is still where it told them to kneel
acts.crowned = {
	to = 2.4, sway = 0.25, strokes = true, fists = { 0.12, 0 }, face = { { 0, "Closed" }, { 0.86, "Calm" }, { 1.04, "Smirk" } },
	hips = { { 0, 0, 0, 0, 6, -2 }, { 0.62, 0, 0.02, 0, 4, -2 }, { 0.74, 0, -0.07, 0, 4, 0 }, { 1, 0, 0.02, 0, 2, -3 }, { 2.4, 0, 0.02, 0, 2, -3 } }, chest = { { 0, 0, -3 }, { 0.62, 0, -6 }, { 0.74, 0, 0 }, { 1.02, 0, -8 }, { 2.4, 0, -7 } },
	head = { { 0, 0, 7 }, { 0.6, 0, 3 }, { 0.72, 0, 10 }, { 1.02, 0, -5 }, { 2.4, 0, -4 } },
	right = { { 0, 0.62, -0.06, 0.42, 30, -84, 30 }, { 0.6, 0.66, -0.2, 0.38, 32, -84, 18 }, { 1.05, 0.7, -0.36, 0.28, 30, -84, 6 }, { 2.4, 0.7, -0.38, 0.26, 30, -84, 5 } },
	left = { { 0, -0.2, -0.62, -0.4, 40, -60 } }, orb = { { 0, -1.4, 14, 2, 0 }, { 2.4, -1.4, 14, 2, 100 } },
	leftFoot = { { 0, 0.04, 0, 0.1, -12 } }, rightFoot = { { 0, 0, 0, 0, 14 } },
}
-- One round of a motion again and again, for acts that are held until the player decides: first some keys, and then so many rounds of
-- so many seconds. more: how much a number grows with every round, by its place in the row
local function again(first, seconds, rounds, rows, more)
	local list = table.clone(first)
	for n = 0, rounds - 1 do
		for _, row in rows do
			local key = table.clone(row)
			key[1] += n * seconds
			for i, step in more or {} do key[i] += n * step end
			table.insert(list, key)
		end
	end
	return list
end

-- For his turn he comes down like that, too, and out of the bend of his knees he goes right into what follows
acts.stepUp = {
	to = 0.46, next = "aside", face = "Calm", cues = { acts.turn.cues[1] },
	body = { { 0, 0, 1.25, -1.7, 0, -4 }, { 0.12, 0, 0.75, -0.8, 0, -2 }, { 0.24, 0, 0, -0.1 }, { 0.32 }, { 0.46 } },
	hips = { { 0, 0, 0, 0, -18, -3 }, { 0.24, 0, -0.12, 0, -6, 1 }, { 0.38, 0, -0.62, 0, -2, 11 }, { 0.46, 0, -0.5, 0, 4, 9 } }, chest = { { 0, 4, -8 }, { 0.26, 4, 2 }, { 0.42, 2, 12 }, { 0.46, 2, 11 } }, head = { { 0, 0, 14 }, { 0.36, 2, 6 }, { 0.46, 12, 4 } },
	left = { { 0, 0.84, 0.06, 0.1, 10, 40 }, { 0.3, 0.7, -0.1, 0.26, 12, 60 }, { 0.46, 0.56, -0.44, 0.36, 14, 76, -8 } }, orb = { { 0, 0.7, 2.6, -0.4, -260 }, { 0.3, 0.5, 2.5, 0.1, -170 }, { 0.46, 0.2, 2.1, 0.1, -90 } }, right = { { 0, 0.84, 0.02, -0.1, 10, 40 }, { 0.32, 0.72, -0.3, -0.1, 16, 20 }, { 0.46, 0.55, -0.5, -0.16, 20, 0 } },
	leftFoot = { { 0, 0, 0, 0.3, -6, 30 }, { 0.2, 0, 0, 0.3, -8, 12 }, { 0.26, 0, 0, 0.3, -10 }, { 0.46, 0, 0, 0.3, -10 } }, rightFoot = { { 0, 0.05, 0.7, -0.5, 10, 62 }, { 0.24, 0.05, 0.4, -0.5, 12, 50 }, { 0.36, 0.1, 0, -0.45, 28, 14 }, { 0.46, 0.09, 0.08, -0.3, 24, 14 } },
}
-- He turns his side to them and sends his star around in a ring over his open hand, as if he had all the time in the world. A look
-- over his shoulder asks whoever gives him orders what they are waiting for
local function ring(from, to, rounds, wide) -- first it is right above his hand and quick, last it hangs below and is slow
	local rows = {}
	for i = 0, rounds * 8 do
		local t = i / (rounds * 8)
		local way = math.rad(90 - 360 * rounds * (1 - (1 - t) ^ 1.5))
		table.insert(rows, { from + (to - from) * t, 0, 1.36 + wide * math.sin(way), 0.12 + wide * math.cos(way), 120 + 720 * t })
	end
	return rows
end
acts.aside = {
	to = 2.1, next = "waits", face = { { 0, "Calm" }, { 1.3, "Smirk" }, { 2.1, "Calm" } }, sway = 0.6, fists = { 0.05, 0.3 },
	cues = { { 0.1, sound = "star.pass", volume = 0.35, fists = { 0.34, 0.3 } }, { 0.2, fists = { 0, 0.3 } }, { 0.24, every = 0.09, burst = "sparkle", count = 1, size = 0.3, at = "Weapon" } },
	body = { { 0.08, 0, 0, 0, 8 }, { 0.42, 0, 0, 0, 92 }, { 0.62, 0, 0, 0, 78 }, { 0.8, 0, 0, 0, 80 } },
	hips = { { 0.24, 0, -0.18, 0, 10, 5 }, { 0.5, 0, 0.05, 0, -6, -5 }, { 0.72, 0, -0.03, 0, -1, -2 }, { 1.15, 0.04, 0, 0, -3, -2, 1 }, { 1.45, -0.03, 0.02, 0, 6, -4, -2 }, { 1.9, -0.03, 0.02, 0, 6, -4, -2 }, { 2.1, -0.02, 0.02, 0, 4, -4, -2 } },
	chest = { { 0.26, 2, 7 }, { 0.52, 6, -9 }, { 0.78, 4, -5 }, { 1.15, 5, -4 }, { 1.45, 20, -7 }, { 1.9, 20, -6 }, { 2.1, 18, -6 } },
	head = { { 0.12, 34, 4 }, { 0.36, 24, 0 }, { 0.54, 4, -7 }, { 0.72, 4, 10 }, { 0.95, 5, -3 }, { 1.18, 6, 11 }, { 1.4, 66, -2, 5 }, { 1.9, 68, -5, 7 }, { 2.1, 60, -4, 6 } },
	left = { { 0.1, 0.36, -0.74, 0.4, 20, 84, -4 }, { 0.22, 0.32, -0.36, 0.56, 14, 88, -16 }, { 0.5, 0.2, -0.5, 0.6, 15, 88, -12 }, { 0.72, 0.18, -0.6, 0.56, 16, 84, -8 }, { 0.95, 0.18, -0.5, 0.6, 15, 88, -12 }, { 1.2, 0.18, -0.6, 0.55, 15, 84, -8 }, { 1.5, 0.17, -0.58, 0.56, 15, 86, -10 }, { 2.1, 0.16, -0.64, 0.55, 15, 86, -10 } },
	orb = { { 0.08, -0.05, 0.84, 0.08, 40 } },
	right = { { 0.4, -0.2, -0.62, -0.4, 40, -60 } },
	leftFoot = { { 0.18, -0.02, 0.12, 0.14, -20, 14 }, { 0.32, -0.04, 0, 0.12, -30 } }, rightFoot = { { 0.22, 0.06, 0, 0, 14 }, { 0.36, 0.06, 0.14, 0, 10, 12 }, { 0.52, 0.06, 0, 0.02, 8 } },
}
for _, row in ring(0.2, 1.5, 2.5, 0.58) do table.insert(acts.aside.orb, row) end
table.insert(acts.aside.orb, { 2.1, 0, 0.74, 0.1, 840 })
-- While the player makes up their mind he stays like that: his side to us, so that one always sees his face, and his world between him
-- and them. Every few seconds he does one small thing: he looks at us, he takes a star out of the air for us, he looks up at his night
-- and greets us with a hand on his heart
local MUSES, HAND = 9, { -0.2, -0.62, -0.4, 40, -60 }
local function free(time) return { time, table.unpack(HAND) } end
acts.waits = {
	to = 0.8, sway = 0.8, fists = { 0.06, 0.3, wave = { 0.34, 0 } },
	face = again({ { 0, "Calm" } }, MUSES, 12, { { 1.8, "Smirk" }, { 2.9, "Calm" }, { 4.5, "Smirk" }, { 5.6, "Calm" }, { 7.2, "Closed" }, { 7.6, "Calm" } }),
	cues = {
		{ 1.1, every = 1.5, burst = "sparkle", count = 1, size = 0.3, at = "Weapon" }, { 3.5, every = MUSES, fists = { 0.06, 0.04 } }, { 5.35, every = MUSES, fists = { 0.06, 1 } }, { 5.9, every = MUSES, fists = { 0.06, 0.3, wave = { 0.34, 0 } } },
		{ 3.85, every = MUSES, sound = "star.point", volume = 0.35, burst = "star", count = 1, size = 0.3, at = "RightHand", up = 0.55 }, { 7.25, every = MUSES, sound = "cloth", volume = 0.35 },
	},
	body = { { 0.4, 0, 0, 0, 80 } },
	hips = again({ { 0.4, 0, 0.02, 0, 0, -3, -1 } }, MUSES, 12, {
		{ 1.2, 0.04, 0, 0, -3, -2, 1 }, { 1.8, -0.03, 0.02, 0, 6, -4, -2 }, { 2.8, -0.03, 0.01, 0, 6, -3, -2 }, { 3.35, 0.02, -0.1, 0, -2, 3 }, { 3.85, -0.04, 0.03, 0, 4, -4, -2 }, { 5.2, -0.04, 0.02, 0, 6, -3, -2 },
		{ 5.75, 0.04, -0.05, 0, -3, 1, 1 }, { 6.5, 0.03, 0.04, 0, -4, -4, 1 }, { 7.05, 0.02, 0.03, 0, -3, -4 }, { 7.4, 0, -0.1, 0, 6, 5 }, { 7.8, -0.03, 0.01, 0, 6, -2, -1 }, { 8.3, -0.03, 0, 0, 6, -2, -1 }, { 9.3, 0, 0.02, 0, 0, -3, -1 },
	}),
	chest = again({ { 0.4, 6, -6 } }, MUSES, 12, {
		{ 1.2, 5, -4, 2 }, { 1.85, 20, -7 }, { 2.8, 20, -6 }, { 3.35, 6, 5 }, { 3.85, 16, -5 }, { 5.2, 20, -6, -2 }, { 5.8, 4, -4 }, { 6.5, 2, -9 }, { 7.05, 4, -9 }, { 7.4, 16, 7 }, { 7.8, 18, -5 }, { 8.3, 18, -5 }, { 9.3, 6, -6 },
	}),
	head = again({ { 0.4, 8, 6, 2 } }, MUSES, 12, {
		{ 1.2, 8, 9, 3 }, { 1.75, 66, -2, 5 }, { 2.75, 68, -5, 7 }, { 3.2, 26, 10 }, { 3.6, 36, 13, 3 }, { 4.15, 38, 12, 3 }, { 4.5, 66, -2, 5 }, { 5.25, 68, -4, 7 }, { 5.75, 14, 6 }, { 6.35, 10, -18, -2 }, { 6.95, 12, -19, -2 },
		{ 7.35, 58, 13, 3 }, { 7.7, 64, -3, 4 }, { 8.35, 66, -5, 5 }, { 8.9, 12, 5, 2 }, { 9.3, 8, 6, 2 },
	}),
	left = again({ { 0.4, 0.16, -0.64, 0.55, 15, 86, -10 } }, MUSES, 12, {
		{ 1.4, 0.14, -0.68, 0.53, 15, 78, -12 }, { 2.6, 0.18, -0.6, 0.57, 14, 94, -12 }, { 3.6, 0.16, -0.68, 0.53, 14, 88, -10 }, { 5.4, 0.2, -0.62, 0.55, 14, 84, -10 }, { 6.6, 0.18, -0.58, 0.57, 14, 92, -14 }, { 7.6, 0.16, -0.68, 0.53, 15, 86, -10 }, { 9.3, 0.16, -0.64, 0.55, 15, 86, -10 },
	}),
	orb = again({ { 0.4, 0, 0.74, 0.1, 120 } }, MUSES, 12, {
		{ 1.4, 0, 0.7, -0.12, 200 }, { 2.6, 0, 0.74, 0.34, 330 }, { 4.1, 0, 0.7, 0.16, 460 }, { 5.6, 0, 0.78, 0.1, 580 }, { 6.6, 0, 0.98, 0.14, 720 }, { 7.6, 0, 0.7, 0.14, 820 }, { 9.3, 0, 0.74, 0.1, 1020 },
	}, { [5] = 900 }),
	right = again({ free(0.4) }, MUSES, 12, {
		free(3.1), { 3.45, 0.36, -0.66, 0.05, 24 }, { 3.85, 0.4, -0.32, 0.5, 16, 84, -10 }, { 5.2, 0.42, -0.26, 0.5, 16, 84, -10 }, { 5.45, 0.4, -0.36, 0.44, 18, 60, -10 }, { 5.8, 0.3, -0.7, -0.12, 28, -20 }, free(6.2),
		free(6.8), { 7.05, 0.3, -0.5, 0.2, 28, -20 }, { 7.35, -0.08, -0.16, 0.46, 30, -30 }, { 8.3, -0.08, -0.14, 0.46, 30, -30 }, { 8.6, 0.3, -0.6, 0.05, 28, -20 }, free(9.05),
	}),
	leftFoot = { { 0.4, -0.04, 0, 0.12, -30 } }, rightFoot = { { 0.4, 0.06, 0, 0.02, 8 } },
}
-- The star over his open hand, for all of them to see, and his chin up. He lets it jump, as others do with a coin, and his eyes and
-- his whole body go with it; then it turns on the tips of his fingers. The other hand stays on his back
local ROUND = 2.5
acts.skillReady = {
	to = 0.8, face = "Calm", sway = 0.8, shine = 2.6, fists = { 0.05, 0.3 },
	cues = { { 0.72, every = ROUND, fists = { 0.34, 0.3 } }, { 0.9, every = ROUND, fists = { 0, 0.3 } }, { 0.94, every = ROUND, burst = "sparkle", count = 3, size = 0.36, at = "Weapon" }, { 1.5, every = ROUND, fists = { 0.42, 0.3 } }, { 1.8, every = ROUND, fists = { 0.06, 0.3, wave = { 0.34, 0 } } } },
	hips = again({ { 0.6, 0, 0.02, 0, -20, -3 } }, ROUND, 6, { { 0.76, 0, -0.09, 0, -19, -1 }, { 0.92, 0, 0.05, 0, -21, -4 }, { 1.3, 0, 0.03, 0, -21, -4 }, { 1.52, 0, -0.05, 0, -19, -2 }, { 1.8, 0.03, 0.02, 0, -17, -3, 1 }, { 2.4, -0.04, 0, 0, -23, -3, -1 }, { 3, 0, 0.02, 0, -20, -3 } }),
	chest = again({ { 0.6, 6, -5 } }, ROUND, 6, { { 0.76, 7, -1 }, { 0.94, 5, -8 }, { 1.3, 5, -7 }, { 1.54, 8, -3 }, { 1.85, 3, -5, 1 }, { 2.4, 9, -5, -2 }, { 3, 6, -5 } }),
	head = again({ { 0.6, 6, -8 } }, ROUND, 6, { { 0.78, -4, 2 }, { 0.98, -14, -18 }, { 1.22, -14, -16 }, { 1.5, -12, 6 }, { 1.9, 4, -4, 2 }, { 2.4, 12, -8 }, { 3, 6, -8 } }),
	right = { { 0.6, -0.2, -0.62, -0.4, 40, -60 } },
	left = again({ { 0.6, 0.64, -0.56, 0.18, 20, 86, -10 } }, ROUND, 6, {
		{ 0.76, 0.6, -0.72, 0.18, 22, 84, -4 }, { 0.9, 0.67, -0.4, 0.2, 18, 88, -16 }, { 1.24, 0.65, -0.48, 0.2, 20, 88, -14 }, { 1.44, 0.65, -0.44, 0.2, 20, 88, -14 }, { 1.58, 0.61, -0.64, 0.18, 22, 84, -6 },
		{ 1.86, 0.65, -0.54, 0.2, 20, 74, -14, 14 }, { 2.4, 0.61, -0.58, 0.18, 20, 96, -8, -14 }, { 3, 0.64, -0.56, 0.18, 20, 86, -10 },
	}),
	orb = again({ { 0.6, -0.1, 0.95, 0.05, 160 } }, ROUND, 6, {
		{ 0.76, -0.1, 0.9, 0.05, 190 }, { 0.92, -0.1, 1.25, 0.05, 250 }, { 1.2, -0.12, 2.05, 0.05, 470 }, { 1.46, -0.1, 1.06, 0.05, 660 }, { 1.6, -0.1, 0.9, 0.05, 730 }, { 1.86, -0.04, 0.96, 0.05, 820 }, { 2.4, -0.16, 0.96, 0.05, 930 }, { 3, -0.1, 0.95, 0.05, 1060 },
	}, { [5] = 900 }),
	leftFoot = { { 0.4, 0, 0, 0.35, -8 } }, rightFoot = { { 0.4, 0.1, 0, -0.15, 26 } },
}
-- With most of the others on his left somebody's weapon would be there, too: he shows it over his other hand. Where a star is counts from
-- the left hand, which is on his back then: ACROSS is the way from there to the other one, and to above
-- the heads of those behind him
local ACROSS = { 1.69, 0.85, 0.62 }
local function mirrored(rows, ...)
	local list = {}
	for i, row in rows do
		list[i] = table.clone(row)
		for _, k in { ... } do list[i][k] = -(row[k] or 0) end
	end
	return list
end
local function swapped(fists) return fists and { fists[2], fists[1], wave = fists.wave and { fists.wave[2], fists.wave[1] } } end
do
	local ready = acts.skillReady
	local left = table.clone(ready)
	left.atOnce, left.fists, left.cues, left.orb = true, swapped(ready.fists), {}, {}
	for i, cue in ready.cues do
		left.cues[i] = table.clone(cue)
		left.cues[i].fists = swapped(cue.fists)
	end
	left.hips, left.chest, left.head = mirrored(ready.hips, 2, 5, 7), mirrored(ready.chest, 2, 4), mirrored(ready.head, 2, 4)
	left.left, left.right, left.leftFoot, left.rightFoot = ready.right, ready.left, ready.rightFoot, ready.leftFoot
	for i, row in ready.orb do left.orb[i] = { row[1], ACROSS[1] - row[2], ACROSS[2] + row[3], ACROSS[3] + row[4], -row[5] } end
	acts.skillReadyLeft = left
end
-- He turns his back on them and looks at the one who gives him orders, over the world between his hands. They press it together,
-- and it still springs back
local SQUEEZE = 0.8
acts.specialReady = {
	to = 0.8, face = { { 0, "Stern" }, { 0.5, "Smirk" } }, sway = 0.6, shine = 2.6, fists = { 0.3, 0.3 },
	cues = { { 1.05, every = SQUEEZE, burst = "sparkle", count = 3, size = 0.3, at = "Weapon" }, { 0.66, every = SQUEEZE, fists = { 0.62, 0.62 } }, { 1.02, every = SQUEEZE, fists = { 0.22, 0.22 } } },
	body = { { 0.1, 0, 0, 0, 12 }, { 0.46, 0, 0, 0, 124 }, { 0.62, 0, 0, 0, 122 } },
	hips = again({ { 0.16, 0, -0.14, 0, 8, 4 }, { 0.46, 0, 0.02, 0, 10, -3 } }, SQUEEZE, 14, { { 0.66, 0, 0, 0, 10, -2 }, { 1.02, 0, -0.05, 0, 11, 0 }, { 1.14, 0, 0.02, 0, 9, -4 } }),
	chest = again({ { 0.46, 6, -2 } }, SQUEEZE, 14, { { 0.66, 6, -1 }, { 1.02, 7, 4 }, { 1.14, 5, -4 } }), head = again({ { 0.14, 40, 4 }, { 0.46, 24, 4 } }, SQUEEZE, 14, { { 0.66, 20, 5 }, { 1.02, 20, 9, -2 }, { 1.14, 20, 3 } }),
	left = again({ { 0.46, 0.08, -0.36, 0.6, 34, 10, 10 } }, SQUEEZE, 14, { { 0.66, 0.08, -0.36, 0.6, 34, 10, 10 }, { 1.02, -0.02, -0.34, 0.62, 36, 10, 16 }, { 1.12, 0.14, -0.37, 0.58, 32, 10, 4 }, { 1.3, 0.08, -0.36, 0.6, 34, 10, 10 } }),
	right = again({ { 0.46, 0.08, -0.36, 0.6, 34, 10, 10 } }, SQUEEZE, 14, { { 0.66, 0.08, -0.36, 0.6, 34, 10, 10 }, { 1.02, -0.02, -0.34, 0.62, 36, 10, 16 }, { 1.12, 0.14, -0.37, 0.58, 32, 10, 4 }, { 1.3, 0.08, -0.36, 0.6, 34, 10, 10 } }),
	orb = again({ { 0.46, 1.07, 0.06, 0.2, 220, 0 } }, SQUEEZE, 14, { { 0.66, 1.07, 0.06, 0.2, 260, 0 }, { 1.02, 0.86, 0.06, 0.2, 420, 0.14 }, { 1.12, 1.2, 0.06, 0.2, 470, -0.05 }, { 1.3, 1.07, 0.06, 0.2, 520, 0 } }, { [5] = 280 }),
	leftFoot = { { 0.14, 0, 0.14, 0.1, -6, 10 }, { 0.3, 0, 0, 0.2, -10 } }, rightFoot = { { 0.26, 0.05, 0, 0, 14 }, { 0.38, 0.1, 0.14, 0, 20, 12 }, { 0.52, 0.12, 0, -0.1, 26 } },
}
-- … and it comes back over his hand while his eyes are still closed
acts.takes = {
	to = 1.4, face = { { 0, "Closed" }, { 0.22, "Smirk" } }, strokes = true, sway = 0.4, shine = 2.6, fists = { 0.05, 0.3 }, cues = { { 0.15, burst = "sparkle", count = 8, size = 0.36, at = "Weapon" }, { 0.13, fists = { 0.4, 0.3 } }, { 0.3, fists = { 0.05, 0.3 } } },
	hips = { { 0, 0, -0.1, 0.05, -8, 3 }, { 0.17, 0, -0.1, 0, -14, 2 }, { 0.34, 0, 0, 0, -16, -3 }, { 1.4, 0, 0, 0, -16, -3 } }, chest = { { 0, 4, 5 }, { 0.17, 2, 5 }, { 0.36, 2, -5 }, { 1.4, 2, -4 } }, head = { { 0, -4, 12, 3 }, { 0.17, -6, 13, 4 }, { 0.38, 16, -5, -3 }, { 1.4, 18, -4, -3 } },
	left = { { 0, 0.5, -0.4, 0.5, 16, 60 }, { 0.11, 0.5, -0.42, 0.46, 20, 86, -10 }, { 0.18, 0.5, -0.62, 0.42, 20, 84, -4 }, { 0.36, 0.52, -0.46, 0.44, 20, 88, -12 }, { 1.4, 0.52, -0.5, 0.44, 20, 88, -12 } },
	orb = { { 0, 3.9, 0.9, -3.4, -260 }, { 0.05, 2.7, 2.2, -3.2, -100 }, { 0.1, 0.9, 2.7, -1.9, 90 }, { 0.14, -0.1, 1.15, 0.05, 240 }, { 0.19, -0.1, 0.8, 0.05, 280 }, { 0.38, -0.1, 1.05, 0.05, 420 }, { 1.4, -0.1, 0.98, 0.05, 560 } }, right = { { 0, -0.2, -0.62, -0.4, 40, -60 } },
	leftFoot = { { 0, 0, 0, 0.3, -8 } }, rightFoot = { { 0, 0.1, 0, -0.1, 24 } },
}
-- Constellation Ward: he sends his star up to where it belongs. Then he writes stars into the night with one finger, and at each of
-- these times he is at another one, higher and higher. His hand lets them fly, takes hold of the night and pulls it down before him
-- like a cloth. way: on which side of him the others are, 1 for right or -1
local STARS = { 0.42, 0.53, 0.64, 0.75, 0.86 }
local function ward(way)
	local lead, other = way > 0 and "right" or "left", way > 0 and "left" or "right"
	local shows = {
		{ 0.35, 0.84, -0.12, 0.4, 14 }, { STARS[1], 0.95, 0.1, 0.24, 12 }, { STARS[2], 0.8, 0.66, 0.24, 10 }, { STARS[3], 0.66, 0.02, 0.44, 12 }, { STARS[4], 0.42, 0.84, 0.36, 10 }, { STARS[5], 0.06, 0.98, 0.2, 8 },
		{ 0.98, 0.2, 0.96, 0.24, 8, -40 }, { 1.06, 0.22, 0.92, 0.36, 10, -84, -10 }, { 1.18, 0.36, 0.44, 0.7, 12, -84, -30 }, { 1.3, 0.46, -0.16, 0.7, 14, -84, -40 }, { 1.45, 0.62, -0.58, 0.34, 18, -84, -50 }, { 2.4, 0.64, -0.65, 0.28, 18, -84, -50 },
	}
	local throws = { { 0.13, 0.4, -0.76, 0.42, 18, 80 }, { 0.24, 0.5, -0.02, 0.46, 14, 84, -10 } }
	return {
		to = 2.4, face = { { 0, "Closed" }, { 0.2, "Calm" }, { 1.06, "Stern" }, { 1.46, "Smirk" } }, strokes = true, shine = 2.8, fists = way > 0 and { 0.12, 2 } or { 2, 0.3 }, corners = STARS,
		cues = { { 0.22, sound = "whoosh", pitch = 1.1, volume = 0.6 }, { STARS[1], every = 0.06, till = STARS[5], burst = "sparkle", count = 1, size = 0.24, at = way > 0 and "RightHand" or "LeftHand", up = 0.4 }, { 0.92, fists = way > 0 and { 0.12, 0 } or { 0, 0.3 } }, { 1.08, sound = "whoosh", pitch = 0.7, volume = 0.8 } },
		hips = { { 0.13, 0, -0.3, 0, -8, 5 }, { 0.24, 0, 0.04, 0, -8, -4 }, { 0.44, 0.08 * way, -0.1, 0, 10 * way, 1 }, { 0.62, 0.06 * way, -0.03, 0, 6 * way, -1 }, { 0.86, -0.04 * way, 0.05, 0, -4 * way, -5 }, { 1.04, -0.05 * way, 0.07, 0, -4 * way, -6 }, { 1.2, 0, -0.08, 0, 4 * way, 2 }, { 1.36, 0, -0.17, 0.02, 6 * way, 4 }, { 1.64, 0, 0.02, 0, 2 * way, -3 }, { 2.4, 0, 0.02, 0, 2 * way, -3 } },
		chest = { { 0.13, 0, 9 }, { 0.24, 2, -10 }, { 0.42, 11 * way, 0 }, { 0.55, 8 * way, -7 }, { 0.66, 7 * way, -1 }, { 0.77, 2 * way, -9 }, { 0.88, -3 * way, -12 }, { 1.04, -4 * way, -14 }, { 1.2, 5 * way, 2 }, { 1.36, 8 * way, 6 }, { 1.64, 2 * way, -6 }, { 2.4, 2 * way, -5 } },
		head = { { 0.13, 0, 8 }, { 0.26, 0, -16 }, { 0.42, 22 * way, 2 }, { 0.55, 18 * way, -11 }, { 0.66, 14 * way, -3 }, { 0.77, 9 * way, -15 }, { 0.9, 2 * way, -24 }, { 1.06, 0, -26 }, { 1.2, -2 * way, -20 }, { 1.36, -4 * way, -8 }, { 1.56, -6 * way, 4 }, { 2.4, -6 * way, 3 } },
		[lead] = way > 0 and { { 0.24, -0.1, -0.6, -0.3, 40, -40 }, table.unpack(shows) } or { throws[1], throws[2], table.unpack(shows) },
		[other] = way < 0 and { { 0.6, -0.2, -0.62, -0.4, 40, -60 } } or { throws[1], throws[2], { 0.42, 0.4, -0.5, 0.3, 20, 0 }, { 0.6, -0.2, -0.62, -0.4, 40, -60 } },
		orb = { { 0.13, -0.1, 0.8, 0.1, 200 }, { 0.26, -0.1, 3, 0, 460 }, { 0.42, -0.1, 12, 0, 700 }, { 2.4, -0.1, 12, 0, 900 } },
		leftFoot = { { 0.3, 0, 0, 0.2, -10, 8 }, { 0.94, 0, 0, 0.2, -10 }, { 1.05, 0, 0, 0.12, -10 }, { 2.4, 0, 0, 0.12, -10 } }, rightFoot = { { 0.3, 0.1, 0, -0.1, 20, 8 }, { 0.94, 0.1, 0, -0.1, 20 }, { 1.05, 0.04, 0, 0, 14 }, { 2.4, 0.04, 0, 0, 14 } },
	}
end
acts.skill, acts.skillLeft = ward(1), ward(-1)
-- Event Horizon: he lifts the world before his face, and his fingers close until nothing of it is left …
acts.special = {
	to = 2, face = { { 0, "Stern" }, { 0.4, "Smirk" } }, sway = 0.3, strokes = true, shine = 3, fists = { 0.12, 0.3 }, cues = { { 0.04, sound = "whoosh", pitch = 0.7, volume = 0.8 }, { 0.26, fists = { 1, 0.3 } } },
	body = { { 0 }, { 2 } }, hips = { { 0, 0, -0.06, 0, -10, 2 }, { 0.26, 0, 0, 0, -4, -1 }, { 0.42, 0, -0.1, 0.05, 6, 4 }, { 2, 0, -0.08, 0.05, 6, 3 } }, chest = { { 0, -10, 2 }, { 0.26, -4, -4 }, { 0.42, 8, 7 }, { 2, 8, 6 } }, head = { { 0, 14, 10 }, { 0.26, 16, 2 }, { 0.42, 18, 8, -3 }, { 2, 18, 7, -3 } },
	left = { { 0, 0.1, -0.5, 0.52, 20, 84, -10 }, { 0.24, -0.02, -0.18, 0.58, 24, 84, -16 }, { 0.42, -0.08, 0.06, 0.6, 26, 70, 0 }, { 2, -0.08, 0.05, 0.6, 26, 70, 0 } }, orb = { { 0, 0.2, 0.8, 0.05, 0, 0 }, { 0.24, 0.2, 0.84, 0.05, 220, -0.06 }, { 0.3, 0.2, 0.74, 0.05, 330, 0 }, { 0.44, 0.02, 0.1, 0.02, 900, 1 }, { 2, 0.02, 0.1, 0.02, 1100, 1 } }, right = { { 0.2, -0.2, -0.62, -0.4, 40, -60 } },
	leftFoot = { { 0, 0, 0, 0.3, -6 } }, rightFoot = { { 0, 0.12, 0, -0.15, 30 } },
}
-- … and when he opens them, the star is there again, as if it had never been anywhere else. He has already turned away
acts.opens = {
	to = 1.3, face = { { 0, "Closed" }, { 0.16, "Smirk" } }, strokes = true, sway = 0.4, shine = 2.6, fists = { 1, 0.3 }, cues = { { 0.02, fists = { 0, 0.3 } }, { 0.1, burst = "sparkle", count = 8, size = 0.36, at = "Weapon" }, { 0.2, sound = "whoosh", pitch = 0.9, volume = 0.5 } },
	body = { { 0, 0, 0, 0, 8 }, { 0.13, 0, 0, 0, 14 }, { 0.3, 0, 0, -0.05, -44 }, { 0.5, 0, 0, -0.3, -104 }, { 1.3, 0, 0, -0.3, -108 } },
	hips = { { 0, 0, -0.08, 0.02, -4, 2 }, { 0.13, 0, -0.16, 0, 6, 3 }, { 0.32, 0, -0.04, 0, -14, 0 }, { 0.52, 0, 0, 0, -6, -2 }, { 1.3, 0, 0, 0, -4, -2 } }, chest = { { 0, 4, 6 }, { 0.13, 8, 5 }, { 0.32, -10, 0 }, { 0.52, 6, -4 }, { 1.3, 8, -4 } }, head = { { 0, 6, 10 }, { 0.13, 4, 6, 2 }, { 0.32, 40, -2, -3 }, { 0.52, 62, -3, -3 }, { 1.3, 62, -3 } },
	left = { { 0, 0.1, -0.12, 0.66, 18, 70 }, { 0.13, 0.36, -0.52, 0.54, 20, 88, -8 }, { 0.3, 0.24, -0.42, 0.68, 18, 88, -12 }, { 0.5, 0.1, -0.5, 0.74, 16, 88, -12 }, { 1.3, 0.12, -0.54, 0.72, 16, 88, -12 } }, orb = { { 0, 0.02, 0.1, 0.02, 0, 1 }, { 0.05, 0, 0.5, 0.05, 80, 0.7 }, { 0.14, -0.1, 1, 0.05, 260, -0.12 }, { 0.26, -0.1, 0.94, 0.05, 400, 0 }, { 1.3, -0.1, 0.96, 0.05, 620, 0 } }, right = { { 0, -0.2, -0.62, -0.4, 40, -60 } },
	leftFoot = { { 0, 0, 0, 0.3, -8 }, { 0.3, 0, 0, 0.1, -20 }, { 0.42, 0, 0.14, -0.2, -24, 30 }, { 0.54, 0, 0, -0.3, -20, 14 } }, rightFoot = { { 0, 0.1, 0, -0.1, 24 }, { 0.16, 0.1, 0, -0.1, 24, 14 }, { 0.3, 0.1, 0.16, 0.2, 10, 20 }, { 0.42, 0.08, 0, 0.45, 6 } },
}
-- Falling Star: he throws it up into the sky, holds the whole sky with one hand, and lets it fall: from over his head down to his
-- knee, with all of him behind it
acts.basic = {
	hit = 0.5, to = 2, face = { { 0, "Calm" }, { 0.2, "Stern" } }, strokes = true, shine = 2.6, fists = { 0.05, 0.3 }, cues = { { 0.06, sound = "star.pass", pitch = 1.1, volume = 0.8 }, { 0.2, burst = "sparkle", count = 8, size = 0.4, at = "Weapon" }, { 0.33, sound = "swing", pitch = 0.8 } },
	hips = { { 0.1, 0, -0.42, 0.02, -16, 8 }, { 0.21, 0, 0.05, 0, -24, -6 }, { 0.32, 0, 0.06, -0.04, -26, -8 }, { 0.46, 0, -0.62, 0.2, 10, 14 }, { 0.6, 0, -0.55, 0.18, 8, 12 }, { 2, 0, -0.5, 0.18, 8, 12 } },
	chest = { { 0.1, -4, 14 }, { 0.21, -8, -14 }, { 0.32, -10, -18 }, { 0.46, 12, 18 }, { 0.6, 10, 15 }, { 2, 10, 14 } }, head = { { 0.1, -12, 16 }, { 0.21, -8, -16 }, { 0.32, -2, -18 }, { 0.42, 6, -4 }, { 0.5, 8, 2 }, { 2, 8, 2 } },
	left = { { 0.1, 0.34, -0.72, 0.42, 22, 84 }, { 0.17, 0.5, -0.1, 0.62, 14, 84, -10 }, { 0.23, 0.46, 0.7, 0.36, 10, 70, -10 }, { 0.32, 0.42, 0.88, 0.16, 8, -20, -10 }, { 0.39, 0.56, 0.5, 0.66, 8, -70, -20 }, { 0.46, 0.58, -0.32, 0.72, 8, -84, -20 }, { 0.6, 0.6, -0.46, 0.6, 10, -84, -20 }, { 2, 0.6, -0.44, 0.6, 10, -84, -20 } },
	orb = { { 0.1, 0, 0.9, 0.1, 60 }, { 0.18, 0, 1.6, 0.1, 200 }, { 0.32, 0, 12, 0.2, 520 }, { 2, 0, 14, 0.6, 720 } },
	leftFoot = { { 0.12, 0, 0, 0.3, -8 }, { 0.32, 0, 0.16, 0.3, -8, -8 }, { 0.44, 0, 0, 0.75, -6 } }, rightFoot = { { 0.12, 0.1, 0, -0.1, 24 }, { 0.22, 0.1, 0, -0.1, 24, 14 }, { 0.46, 0.14, 0, -0.45, 32, 26 } },
}

return acts
