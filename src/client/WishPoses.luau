--[[
What heroes do in the pictures of a wish, and on its page. The numbers are explained in Data.Acts, but a pose without numbers,
{ seconds }, is the one in which a hero waits here: turned to whoever looks at them.

wait: how they stand before the fountain. greet: what they do there every few seconds, before they look at the player again.
near: what one sees of a 5-star hero close by, from a little to their right. poster: how they take their place in the picture that
stays, and look at the player. again: what they do there after that. The two of them take turns. enter: how a 4-star hero comes.
bow = { from, seconds, till, back, side, up, pull }: when an archer begins to draw, how long that takes, when she lowers her bow and
in how many seconds, how many degrees to her left and upwards she aims, and how far she draws, where 1 is all the way.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Acts = require(ReplicatedStorage.Shared.Data.Acts)

local poses = { Celeste = {}, Astra = {}, Orion = {}, Kai = {}, Sable = {}, Bram = {}, Mira = {}, Tolly = {}, Juno = {} }

---- Before the fountain

-- Her bow hangs beside her, and the other hand lies on her heart
poses.Celeste.wait = {
	to = 0.6, sway = 1, fists = { 1, 0.55 },
	hips = { { 0.5, 0.12, -0.12, -0.04, 26, 1, 6 } }, chest = { { 0.5, -14, -3, -8 } }, head = { { 0.5, 2, 9, 5 } },
	left = { { 0.5, 0.56, -0.72, 0.2, 12, -60 } }, right = { { 0.5, -0.24, -0.3, 0.4, 30, -60 } },
	leftFoot = { { 0.4, -0.05, 0, 0.42, -4 } }, rightFoot = { { 0.4, 0.2, 0, -0.26, 44 } }, weapon = { { 0.5, 1, -38 } },
}
-- She draws her bow halfway, after a star that falls beyond the roofs. It gets away, and she turns to the player and laughs
poses.Celeste.greet = {
	to = 3.4, sway = 0.6, fists = { 1, 0.55 }, face = { { 0, "Open" }, { 0.5, "Stern" }, { 1.7, "Open" }, { 2.15, "Happy" }, { 3.3, "Open" } },
	bow = { from = 0.36, seconds = 1, till = 1.75, back = 0.5, side = 74, up = 9, pull = 0.55 },
	hips = { { 0.24, 0.1, -0.3, 0, 34, 6, 4 }, { 0.62, -0.08, -0.12, 0, -4, -2, -3 }, { 1.7, -0.12, -0.08, 0, -8, -3, -4 }, { 2.1, 0.05, -0.2, 0, 10, 3, 3 }, { 2.5 }, { 3.4 } },
	chest = { { 0.24, -4, 8, -4 }, { 0.62, -4, -4, 3 }, { 1.7, -6, -5, 4 }, { 2.1, -8, 4, -4 }, { 2.5, -14, -5, -9 }, { 3.4 } },
	head = { { 0.2, 4, 14, 2 }, { 0.5, -40, -10, 0 }, { 1.7, -50, -14, 0 }, { 2.05, -20, 10, 4 }, { 2.4, 4, 9, 12 }, { 2.7, 3, 14, 13 }, { 2.95, 3, 8, 12 }, { 3.4 } },
	left = { { 0.2, 0.7, -0.68, 0.1, 14, -50 }, { 0.42, 0.92, -0.26, 0.1, 12, -20 }, { 0.66, 0.92, 0.1, 0.26, 12 }, { 1.7, 0.9, 0.12, 0.3, 12 }, { 2.1, 0.8, -0.46, 0.2, 14, -40 }, { 2.5 }, { 3.4 } },
	right = { { 0.24, 0.1, -0.5, 0.45, 30, -30 }, { 0.6, 0.3, 0, 0.6, 40 }, { 1.7, 0.2, 0.06, 0.5, 44 }, { 2.05, 0.1, -0.1, 0.55, 30, -20 }, { 2.4, -0.2, -0.24, 0.44, 32, -60 }, { 3.4 } },
	leftFoot = { { 0.3, -0.05, 0, 0.42, -4 }, { 0.42, -0.24, 0.14, 0.36, -20, 12 }, { 0.56, -0.42, 0, 0.3, -40 }, { 1.86, -0.42, 0, 0.3, -40 }, { 2.02, -0.2, 0.12, 0.36, -20, 12 }, { 2.16 }, { 3.4 } },
	rightFoot = { { 0.3, 0.2, 0, -0.26, 44 }, { 0.6, 0.2, 0, -0.26, 30, 10 }, { 1.8, 0.2, 0, -0.26, 26, 14 }, { 2.2 }, { 3.4 } },
	weapon = { { 0.3, 1, -20 }, { 0.6, 1, 0 }, { 1.8, 1, 0 }, { 2.4 }, { 3.4 } },
}

-- The sword at her shoulder like a banner
poses.Astra.wait = {
	to = 0.6, sway = 1, fists = { 0.6, 1 }, face = "Open",
	hips = { { 0.5, 0.05, -0.06, 0, 30, -1, 3 } }, chest = { { 0.5, -8, -4, -4 } }, head = { { 0.5, 1, 1, 4 } },
}
-- The salute of an admiral, and a smile for whoever has come
poses.Astra.greet = {
	to = 3.3, sway = 0.6, fists = { 0.6, 1 }, face = { { 0, "Calm" }, { 0.4, "Closed" }, { 1.2, "Open" }, { 1.75, "Happy" }, { 3.2, "Open" } }, cues = { { 0.62, burst = "sparkle", count = 4, size = 0.3, at = "Weapon", up = 1 } },
	hips = { { 0.5, 0, 0, 0, 6, -1 }, { 1.15, 0, 0, 0, 6, -2 }, { 1.6, 0.02, -0.14, 0, 12, 3, 1 }, { 2.2 }, { 3.3 } }, chest = { { 0.5, -2, -2 }, { 1.15, -2, -5 }, { 1.55, 8, 3 }, { 2.1 }, { 3.3 } },
	head = { { 0.45, 0, 9 }, { 1.1, 0, 7 }, { 1.45, 2, -4 }, { 1.85, 1, 9, 3 }, { 2.2, 2, -1, 7 }, { 3.3 } },
	right = { { 0.5, -0.1, -0.44, 0.46, 16 }, { 1.15, -0.1, -0.42, 0.46, 16 }, { 1.52, 0.7, -0.5, 0.25, 14 }, { 1.9, 0.6, -0.6, 0.25, 14 }, { 2.5 }, { 3.3 } },
	blade = { { 0.5, 0.06, 1, 0.06 }, { 1.15, 0.06, 1, 0.06 }, { 1.34, 0.5, 0.6, 0.6 }, { 1.52, 0.8, -0.45, 0.4 }, { 1.9, 0.78, -0.46, 0.4 }, { 2.2, 0.6, 0.6, 0.4 }, { 2.55 }, { 3.3 } },
	leftFoot = { { 0.45, 0, 0, 0.05, -8 }, { 1.25, 0, 0, 0.05, -8 }, { 1.7 }, { 3.3 } }, rightFoot = { { 0.45, 0, 0, 0, 10 }, { 1.35, 0, 0, 0, 10 }, { 1.85 }, { 3.3 } },
}
-- A star over one hand, the other one behind his back
poses.Orion.wait = {
	to = 0.6, sway = 1, fists = { 0.12, 0.3 }, face = "Calm",
	hips = { { 0.5, 0, 0, 0, -14, -2 } }, chest = { { 0.5, 6, -3 } }, head = { { 0.5, -1, 3, -3 } },
}
-- The star goes around him once, behind his head and back before his belt, and he smiles at whoever has come
poses.Orion.greet = {
	to = 3.4, sway = 0.6, fists = { 0.12, 0.3 }, face = { { 0, "Calm" }, { 1.9, "Happy" }, { 3.2, "Calm" } }, cues = { { 0.4, every = 0.35, till = 2.4, burst = "sparkle", count = 1, size = 0.3, at = "Weapon" } },
	hips = { { 0.5, 0, 0, 0, -4, -2 }, { 2.1, 0, 0, 0, -4, -2 }, { 2.8 }, { 3.4 } }, chest = { { 0.5, 2, -3 }, { 2.1, 2, -3 }, { 2.8 }, { 3.4 } },
	head = { { 0.3, -14, -4 }, { 0.7, 16, -6 }, { 1.05, 36, 0 }, { 1.45, 14, 10 }, { 1.8, -6, 10, -2 }, { 2.3, 0, 1, -6 }, { 3.4 } },
	left = { { 0.45, 0.4, -0.3, 0.46, 14, 60, -20 }, { 2, 0.4, -0.3, 0.46, 14, 60, -20 }, { 2.6 }, { 3.4 } },
	orb = { { 0.35, -0.38, 1.05, -1.6, 60 }, { 0.7, 1.62, 1.45, -2.9, 160 }, { 1.05, 3.8, 0.55, -1.2, 260 }, { 1.4, 3, -0.8, 0.8, 360 }, { 1.75, 0.95, -1.15, 1.3, 460 }, { 2.2, 0, 0.9, 0.2, 560 }, { 2.7, 0, 1.15, 0.1, 720 }, { 3.4, 0, 1.15, 0.1, 720 } },
}

---- 5-star heroes

-- A hand on her heart. She looks up, and opens her eyes
poses.Celeste.near = {
	to = 1.2, sway = 0.3, fists = { 1, 0.4 }, face = { { 0, "Closed" }, { 0.32, "Open" } }, cues = { { 0.05, sound = "cloth" } },
	hips = { { 0, 0, -0.08, 0, 14, 3 }, { 0.6, 0.02, 0, 0, 2, -1, 2 }, { 1.2, 0.02, 0, 0, 1, -1, 2 } }, chest = { { 0, 2, 8 }, { 0.6, -2, -3, -2 }, { 1.2, -2, -3, -2 } },
	head = { { 0, -6, 20, 3 }, { 0.26, -6, 18, 3 }, { 0.6, -4, 0, -4 }, { 1.2, -4, -1, -5 } },
	left = { { 0, 0.56, -0.72, 0.2, 12, -60 }, { 1.2, 0.56, -0.7, 0.22, 12, -60 } }, right = { { 0, -0.3, -0.31, 0.27, 20, -90, 10 }, { 1.2, -0.3, -0.27, 0.27, 20, -90, 10 } },
	leftFoot = { { 0, 0, 0, 0.35, -6 } }, rightFoot = { { 0, 0.1, 0, -0.2, 24 } }, weapon = { { 0, 1, -38 } },
}
-- She turns on one foot, and her bow goes once around her hand, behind her head so that it never hides her face, and stands beside
-- her like a sail. A hand on her heart, and a smile
poses.Celeste.poster = {
	to = 3, sway = 0.6, fists = { 1, 0.4 }, face = { { 0, "Open" }, { 0.4, "Closed" }, { 0.76, "Open" }, { 1, "Happy" }, { 2.8, "Open" } },
	cues = { { 0.04, sound = "cloth" }, { 0.28, sound = "swing", pitch = 1.3, volume = 0.5 }, { 0.3, every = 0.06, till = 0.76, burst = "sparkle", count = 2, size = 0.3, at = "Weapon", along = 1 }, { 0.88, sound = "bow.note", star = 0.5, at = "Weapon", along = 1 } },
	hips = { { 0.18, 0, -0.3, 0, 14, 5, 3 }, { 0.42, 0.02, 0, 0, -50, -3, -3 }, { 0.7, 0, -0.08, 0, -48, 0, -4 }, { 0.94, 0, -0.2, 0, -29, 2, -4 }, { 1.24, 0, -0.1, 0, -28, -1, -4 }, { 3, 0, -0.12, 0, -28, -1, -4 } },
	chest = { { 0.18, 10, 7, -4 }, { 0.42, -14, -6, 5 }, { 0.7, -10, -2, 6 }, { 0.94, -2, 1, 7 }, { 1.24, -4, -4, 5 }, { 3, -4, -4, 5 } },
	head = { { 0.18, 4, 10, 2 }, { 0.46, -34, -4, -2 }, { 0.76, -20, 7, -4 }, { 1.05, -15, 1, -10 }, { 3, -15, 3, -8 } },
	left = { { 0.18, 0.5, -0.74, -0.2, 20, -50 }, { 0.34, 0.75, -0.45, 0.35, 10, 20 }, { 0.46, 0.42, -0.32, 0.84, 8, 56 }, { 0.72, 0.42, -0.34, 0.85, 8, 56 }, { 0.94, 0.55, -0.5, 0.58, 12 }, { 1.2, 0.55, -0.45, 0.6, 12 }, { 3, 0.55, -0.45, 0.6, 12 } },
	weapon = { { 0.18, 1, -72 }, { 0.3, 1, -50 }, { 0.5, 1, 90 }, { 0.72, 1, 290 }, { 0.88, 1, 320 }, { 1.12, 1, 308 }, { 3, 1, 308 } },
	right = { { 0.18, 0.2, -0.6, 0.3, 26, -30 }, { 0.46, 0.5, -0.5, 0.1, 14, 20 }, { 0.8, 0, -0.34, 0.5, 30, -50 }, { 1.05, -0.24, -0.27, 0.4, 30, -60 }, { 3, -0.24, -0.28, 0.4, 30, -60 } },
	leftFoot = { { 0.12, 0, 0, 0.35, -6 }, { 0.3, -0.1, 0.12, 0, -20, 10 }, { 0.46, -0.1, 0, -0.3, -40 } }, rightFoot = { { 0.3, 0.1, 0, -0.2, 24 }, { 0.5, 0.15, 0.12, 0.15, 5, -6 }, { 0.66, 0.15, 0, 0.4, -10 } },
}
-- Her hand leaves her heart and holds out a star to the player
poses.Celeste.again = {
	to = 4.6, sway = 0.6, fists = { 1, 0.15 }, face = { { 0, "Open" }, { 1.5, "Happy" }, { 2.7, "Open" } },
	cues = { { 0.05, sound = "cloth", volume = 0.7 }, { 0.72, sound = "moon.last", volume = 0.8, star = 0.4, burst = "glow", count = 5, size = 0.3, at = "RightHand", up = 0.32 } },
	hips = { { 0.3, 0, -0.18, 0, -20, 4, -5 }, { 0.78, 0, -0.06, 0.04, -34, -2, -6 }, { 4.6, 0, -0.08, 0.04, -32, -1, -6 } }, chest = { { 0.3, 4, 6, 5 }, { 0.78, -8, -5, 6 }, { 4.6, -8, -4, 7 } },
	head = { { 0.3, -6, 14, 2 }, { 0.8, 14, 9, 5 }, { 1.4, -12, 2, 8 }, { 4.6, -12, 3, 8 } },
	left = { { 0.4, 0.67, -0.51, 0.48, 12 }, { 4.6, 0.67, -0.51, 0.48, 12 } },
	right = { { 0.3, 0.22, -0.46, 0.42, 24, -10 }, { 0.76, 0.66, -0.3, 0.34, 14, 80, -12 }, { 4.6, 0.66, -0.28, 0.34, 14, 80, -12 } }, -- the star hovers beside her shoulder: near her cheek it bleaches half her face
	leftFoot = { { 0.2, -0.1, 0, -0.3, -40 } }, rightFoot = { { 0.2, 0.15, 0, 0.4, -10 } }, weapon = { { 0.5, 1, -40 } },
}

-- Her blade glides past her face, and light runs over it (see WishPlaces). Behind the blade she has opened her eyes
poses.Astra.near = {
	to = 1.3, sway = 0.2, fists = { 1, 1 }, face = { { 0, "Closed" }, { 0.25, "Open" }, { 0.7, "Calm" } }, cues = { { 0.04, sound = "blade.gleam" }, { 0.06, sound = "cloth" } },
	hips = { { 0, 0, -0.06, 0, 6, 2 }, { 0.5, 0, 0, 0, -4, -1 }, { 1.3, 0, 0, 0, -5, -1 } }, chest = { { 0, -4, 5 }, { 0.5, 4, -4 }, { 1.3, 4, -4 } },
	head = { { 0, 0, 9, 0 }, { 0.2, 1, 7, 0 }, { 0.5, 4, 0, 3 }, { 1.3, 4, 0, 3 } },
	right = { { 0, -0.62, -0.36, 0.5, 26 }, { 0.1, -0.58, -0.36, 0.5, 26 }, { 0.42, -0.02, -0.38, 0.6, 24 }, { 0.9, 0.28, -0.42, 0.6, 22 }, { 1.3, 0.3, -0.42, 0.6, 22 } },
	blade = { { 0, 0.02, 0.99, 0.1 }, { 0.42, 0.1, 0.98, 0.12 }, { 0.9, 0.3, 0.92, 0.22 }, { 1.3, 0.3, 0.92, 0.22 } }, grab = { { 0, 1, -0.34 }, { 0.16, 1, -0.34 }, { 0.3, 0, -0.34 } },
	left = { { 0, -0.1, -0.56, 0.46, 20 }, { 0.6, -0.3, -0.26, 0.27, 20, -90, 10 }, { 1.3, -0.3, -0.24, 0.27, 20, -90, 10 } },
	leftFoot = { { 0, 0, 0, 0.35, -6 } }, rightFoot = { { 0, 0.14, 0, -0.25, 34 } },
}
-- One long step towards the player. The sword comes up out of the deep and stops before them, and behind it she smiles
poses.Astra.poster = {
	to = 3, sway = 0.5, fists = { 1, 1 }, strokes = true, face = { { 0, "Stern" }, { 1, "Happy" }, { 2.8, "Open" } }, shine = 4,
	cues = { { 0.12, sound = "swing.heavy", volume = 0.7 }, { 0.44, sound = "blade.gleam", star = 0.55, at = "Weapon", along = 0.9 }, { 0.46, burst = "sparkle", count = 8, size = 0.35, at = "Weapon", along = 0.7 } },
	hips = { { 0.14, 0, -0.32, -0.1, 18, 8 }, { 0.36, 0, -0.36, 0.2, -30, 5, -2 }, { 0.58, 0, -0.24, 0.12, -35, 0, -3 }, { 3, 0, -0.2, 0.1, -33, 0, -3 } }, chest = { { 0.14, 16, 8 }, { 0.36, -10, 4, 2 }, { 0.6, -12, -4, 3 }, { 3, -11, -4, 3 } },
	head = { { 0.14, 6, 8 }, { 0.42, 18, 2, -3 }, { 1.1, 17, 1, 3 }, { 3, 16, 1, 4 } },
	right = { { 0.14, 0.5, -0.6, -0.4, 18 }, { 0.27, 0.85, -0.5, -0.1, 8 }, { 0.42, 0.9, -0.2, 0.22, 8 }, { 0.62, 0.85, -0.32, 0.2, 10 }, { 3, 0.85, -0.3, 0.2, 10 } }, -- out to her right: her face stays free
	blade = { { 0.14, 0.45, -0.45, -0.75 }, { 0.27, 0.9, -0.4, 0.1 }, { 0.42, 0.56, 0.42, 0.72 }, { 0.62, 0.63, 0.29, 0.72 }, { 3, 0.62, 0.31, 0.72 } },
	left = { { 0.2, 0.44, -0.6, -0.2, 20 }, { 0.54, 0.14, -0.6, 0.06, 66, -90, 25 }, { 3, 0.14, -0.6, 0.06, 66, -90, 25 } },
	leftFoot = { { 0.14, 0, 0, 0.1, -20 }, { 0.36, -0.12, 0, -0.55, -50, 12 }, { 3, -0.12, 0, -0.55, -50 } }, rightFoot = { { 0.14, 0.12, 0.12, 0.1, 20, 20 }, { 0.25, 0.12, 0.2, 0.55, 6, -6 }, { 0.38, 0.12, 0, 0.8, 4 }, { 3, 0.12, 0, 0.8, 4 } },
}
-- The sword goes back to her shoulder, and she holds out her hand: come along
poses.Astra.again = {
	to = 4.6, sway = 0.6, fists = { 0.08, 1 }, face = { { 0, "Open" }, { 0.9, "Happy" }, { 2.6, "Open" } }, cues = { { 0.08, sound = "swing", pitch = 0.9, volume = 0.5 }, { 0.14, sound = "cloth", volume = 0.7 } },
	hips = { { 0.3, 0, -0.26, 0.08, -8, 5 }, { 0.85, 0.06, -0.06, 0, 16, -1, 3 }, { 4.6, 0.06, -0.06, 0, 16, -1, 3 } }, chest = { { 0.3, 2, 5 }, { 0.85, 4, -5, -3 }, { 4.6, 4, -4, -3 } },
	head = { { 0.3, 15, 9 }, { 0.85, 15, -1, 6 }, { 1.5, 15, 7, 5 }, { 1.9, 15, 0, 6 }, { 4.6, 15, 0, 6 } },
	right = { { 0.3, 0.74, -0.2, 0.4, 16 }, { 0.75, 0.42, -0.56, 0.3, 20 }, { 4.6, 0.42, -0.58, 0.3, 20 } }, blade = { { 0.3, 0.86, 0.34, 0.4 }, { 0.75, 0.5, 0.84, -0.2 }, { 4.6, 0.48, 0.85, -0.2 } },
	left = { { 0.34, 0.2, -0.4, 0.3, 40 }, { 0.86, 0.26, -0.16, 0.8, 14, 80, -14 }, { 4.6, 0.26, -0.14, 0.8, 14, 80, -14 } },
	leftFoot = { { 0.3, -0.12, 0, -0.55, -50 }, { 0.5, -0.06, 0.14, 0, -20, 20 }, { 0.68, 0, 0, 0.4, -6 } }, rightFoot = { { 0.6, 0.12, 0, 0.95, 4 }, { 0.8, 0.14, 0.12, 0.3, 20, 16 }, { 1, 0.14, 0, -0.25, 34 } },
}

-- The star rises beside his face, and he opens his eyes to it
poses.Orion.near = {
	to = 1.3, sway = 0.25, fists = { 0.05, 0.3 }, face = { { 0, "Closed" }, { 0.3, "Calm" } }, cues = { { 0.03, sound = "star.pass" }, { 0.35, every = 0.16, till = 1.2, burst = "sparkle", count = 2, size = 0.24, at = "Weapon" } },
	hips = { { 0, 0, -0.06, 0, 10, 3 }, { 0.5, 0, 0, 0, 4, -1 }, { 1.3, 0, 0, 0, 3, -1 } }, chest = { { 0, 4, 8 }, { 0.5, 2, -4 }, { 1.3, 2, -4 } },
	head = { { 0, 0, 16 }, { 0.26, -4, 10 }, { 0.58, 3, 0, -4 }, { 1.3, 4, 1, -5 } },
	left = { { 0, 0.4, -0.5, 0.4, 20, 80, -10 }, { 0.5, 0.36, -0.1, 0.56, 24, 84, -10 }, { 1.3, 0.36, -0.06, 0.56, 24, 84, -10 } }, orb = { { 0, 0.1, 0.5, 0.05, 0 }, { 0.5, 0.3, 0.95, 0.05, 200 }, { 1.3, 0.34, 1, 0.05, 440 } },
	right = { { 0, -0.2, -0.62, -0.4, 40, -60 } }, leftFoot = { { 0, 0, 0, 0.15, -10 } }, rightFoot = { { 0, 0.08, 0, 0, 16 } },
}
-- He takes the star by the hand, as it were, swings it around before him and holds it out: a world for whoever wants one
poses.Orion.poster = {
	to = 3, sway = 0.5, fists = { 0.05, 0.05 }, face = { { 0, "Calm" }, { 1, "Happy" }, { 2.8, "Calm" } }, cues = { { 0.06, sound = "star.pass" }, { 0.62, sound = "star.figure", volume = 0.7, star = 0.5, at = "Weapon" }, { 0.1, every = 0.05, till = 0.7, burst = "sparkle", count = 2, size = 0.3, at = "Weapon" }, { 0.8, every = 0.3, till = 2.9, burst = "sparkle", count = 2, size = 0.3, at = "Weapon" } },
	hips = { { 0.2, 0, -0.16, 0, -14, 4 }, { 0.6, 0, 0, 0.06, 28, -3, 2 }, { 1, 0, -0.04, 0.06, 25, -2, 2 }, { 3, 0, 0, 0.06, 25, -3, 2 } }, chest = { { 0.2, -8, 7 }, { 0.6, 8, -8 }, { 1, 6, -5 }, { 3, 6, -7 } }, head = { { 0.2, -10, 9 }, { 0.6, 6, -5 }, { 1.05, 15, 4, -5 }, { 3, 15, 2, -5 } },
	left = { { 0.2, 0.05, -0.6, 0.6, 20, 60, -10 }, { 0.42, 0.36, -0.76, 0.66, 12, 76, -10 }, { 0.64, 0.64, -0.6, 0.5, 12, 84, -10 }, { 1, 0.6, -0.7, 0.5, 14, 84, -10 }, { 3, 0.6, -0.68, 0.5, 14, 84, -10 } }, orb = { { 0.2, 0.2, 0.7, 0.2, 60 }, { 0.42, 0.1, 0.8, 0.4, 180 }, { 0.64, 0, 1.08, 0.2, 300 }, { 1, 0, 0.94, 0.15, 340 }, { 3, 0, 1, 0.15, 480 } },
	right = { { 0.2, 0.3, -0.5, 0.3, 20 }, { 0.62, 0.8, -0.34, -0.2, 12, 60 }, { 1, 0.78, -0.4, -0.12, 14, 60 }, { 3, 0.78, -0.4, -0.12, 14, 60 } },
	leftFoot = { { 0.14, 0, 0, 0.15, -10 }, { 0.3, 0, 0.12, 0.4, -8, 10 }, { 0.44, 0, 0, 0.55, -8 } }, rightFoot = { { 0.4, 0.1, 0, -0.25, 34 } },
}
-- It goes around him once, behind his head and back before his belt, so that nothing ever hides his face. Then he lays his hand on
-- his heart
poses.Orion.again = {
	to = 4.6, sway = 0.6, fists = { 0.12, 0.2 }, face = { { 0, "Calm" }, { 2.1, "Happy" }, { 4.2, "Calm" } }, cues = { { 0.1, sound = "star.pass" }, { 0.3, every = 0.2, till = 2, burst = "sparkle", count = 2, size = 0.3, at = "Weapon" } },
	hips = { { 0.5, 0, -0.04, 0, 10, 0 }, { 1.9, 0, 0, 0, 8, -3 }, { 4.6, 0, 0, 0, 8, -3 } }, chest = { { 0.5, 4, 0 }, { 1.9, 4, -4 }, { 4.6, 4, -4 } }, head = { { 0.3, -6, -5 }, { 0.7, 24, -5 }, { 1, 34, 2 }, { 1.5, 6, 13 }, { 1.9, -8, 3 }, { 2.4, 15, 4, -5 }, { 4.6, 15, 3, -5 } },
	left = { { 0.4, 0.5, -0.4, 0.66, 12, 70, -14 }, { 1.9, 0.5, -0.66, 0.54, 14, 86, -14 }, { 4.6, 0.5, -0.64, 0.54, 14, 86, -14 } }, orb = { { 0.35, -0.45, 1.2, -2.35, 200 }, { 0.65, 1.46, 1.6, -3.62, 280 }, { 0.95, 3.68, 1, -2.07, 360 }, { 1.25, 3, -0.2, 0.3, 440 }, { 1.55, 0.92, -0.6, 0.95, 520 }, { 1.95, 0, 0.9, 0.2, 600 }, { 2.4, 0, 1, 0.1, 680 }, { 4.6, 0, 1, 0.1, 900 } },
	right = { { 0.5, 0.5, -0.3, 0.3, 16, 20 }, { 1.6, -0.2, -0.24, 0.36, 26, -70 }, { 4.6, -0.2, -0.26, 0.36, 26, -70 } },
	leftFoot = { { 0.5, 0, 0, 0.55, -8 }, { 0.8, 0, 0, 0.2, -10 } }, rightFoot = { { 1, 0.08, 0, 0, 18 } },
}

---- 4-star heroes: how they come into the picture (the camera and what flies about is in WishEntrances)

-- Out of a crouch into one turn with the whole blade, and it stops right before whoever is looking
poses.Kai.enter = {
	to = 1.2, sway = 0.35, fists = { 1, 1 }, strokes = true, face = { { 0, "Stern" }, { 0.3, "Teeth" }, { 0.6, "Smirk" } },
	cues = {
		{ 0.1, sound = "fire.swing" }, { 0.14, stroke = "arc", right = 0, up = 3.5, front = 0, turn = 60, lean = 4, roll = 176, to = 100, reach = 6, seconds = 0.36 },
		{ 0.44, sound = "blade.gleam", burst = "flame", count = 3, size = 0.34, at = "Weapon", along = 0.6, nearer = -0.6 }, { 0.46, burn = "flame", size = 0.1, rate = 44, at = "Weapon", nearer = -0.25 },
	},
	body = { { 0, 0, 0, -1.2, 172 }, { 0.1, 0, 0.05, -1.1, 160 }, { 0.42 }, { 1.2 } },
	hips = { { 0, 0, -0.66, 0, 34, 14 }, { 0.2, 0, -0.5, 0.05, 10, 10 }, { 0.42, 0, -0.66, 0.1, -32, 10, -3 }, { 0.6, 0, -0.56, 0.1, -30, 6, -3 }, { 1.2, 0, -0.52, 0.1, -29, 5, -3 } },
	chest = { { 0, 22, 12 }, { 0.2, 16, 6 }, { 0.42, -16, 4, 2 }, { 0.6, -12, -4, 2 }, { 1.2, -12, -4, 2 } }, head = { { 0, 0, 16 }, { 0.25, 40, 6 }, { 0.46, -8, 6, 2 }, { 0.8, -9, 3, 6 }, { 1.2, -9, 3, 6 } },
	right = { { 0, 0.5, -0.5, -0.4, 20 }, { 0.2, 0.95, -0.1, 0.1, 10 }, { 0.34, 0.86, -0.2, 0.34, 10 }, { 0.48, 0.36, -0.52, -0.06, 24 }, { 0.66, 0.31, -0.57, -0.16, 26 }, { 1.2, 0.31, -0.56, -0.15, 26 } }, -- beside his hip, where the blade leaves his face free
	blade = { { 0, 0.3, -0.2, -0.9 }, { 0.2, 0.96, 0.05, 0.1 }, { 0.34, 0.84, -0.05, 0.54 }, { 0.48, -0.42, -0.26, 0.86 }, { 0.66, -0.52, -0.22, 0.82 }, { 1.2, -0.5, -0.21, 0.84 } },
	left = { { 0, -0.1, -0.5, 0.5, 30 }, { 0.3, 0.7, -0.3, -0.2, 14 }, { 0.62, 0.14, -0.6, 0.06, 66, -90, 25 }, { 1.2, 0.14, -0.6, 0.06, 66, -90, 25 } },
	leftFoot = { { 0, -0.2, 0, 0.5, -10 }, { 0.2, -0.15, 0.1, 0, -20, 10 }, { 0.42, -0.15, 0, -0.75, -46 } }, rightFoot = { { 0, 0.25, 0, -0.5, 30, 20 }, { 0.22, 0.2, 0.2, 0.2, 10 }, { 0.4, 0.15, 0, 0.9, 2 } },
}
-- One sees his back. A cut goes through the mist before him, the sword comes to rest on his shoulder, and he looks round
poses.Sable.enter = {
	to = 1.4, sway = 0.25, fists = { 0.6, 1 }, strokes = true, face = { { 0, "Calm" }, { 0.86, "Smirk" } },
	cues = { { 0.16, sound = "blade.swing" }, { 0.18, stroke = "arc", thin = true, right = 0, up = 4.2, front = 0.4, turn = 20, lean = 2, roll = -8, reach = 6.4, seconds = 0.3 }, { 0.62, sound = "blade.shine", pitch = 0.8, star = 0.4, at = "Weapon", along = 0.8 } },
	hips = { { 0, 0, -0.24, 0, -30, 6 }, { 0.14, 0, -0.26, 0, -34, 7 }, { 0.32, 0, -0.16, 0, 26, 2 }, { 0.66, 0, -0.06, 0, -12, -1, -2 }, { 1.4, 0, -0.06, 0, -13, -1, -2 } }, chest = { { 0, -24, 8 }, { 0.14, -28, 8 }, { 0.32, 26, 0 }, { 0.7, -20, -3, -2 }, { 1.4, -22, -3, -2 } },
	head = { { 0, -20, 8 }, { 0.32, 10, 2 }, { 0.56, -10, 6 }, { 0.86, -92, 0, 4 }, { 1.4, -96, -1, 5 } },
	right = { { 0, -0.5, -0.2, 0.6, 40 }, { 0.14, -0.54, -0.16, 0.6, 40 }, { 0.3, 0.92, 0, 0.3, 10 }, { 0.42, 0.9, 0.05, 0, 14 }, { 0.66, 0.16, -0.24, 0.42, 26 }, { 1.4, 0.16, -0.24, 0.42, 26 } },
	blade = { { 0, -0.9, 0.2, 0.1 }, { 0.14, -0.92, 0.2, 0 }, { 0.24, 0.1, 0.1, 1 }, { 0.32, 0.98, 0.05, 0.1 }, { 0.42, 0.8, 0.2, -0.5 }, { 0.54, 0.5, 0.9, 0 }, { 0.7, 0.02, 0.62, -0.78 }, { 1.4, 0.02, 0.6, -0.8 } },
	left = { { 0, 0.3, -0.7, 0, 20 }, { 0.32, 0.5, -0.6, -0.4, 16 }, { 0.8, 0.12, -0.74, 0.06, 40, -40, 10 }, { 1.4, 0.12, -0.74, 0.06, 40, -40, 10 } },
	leftFoot = { { 0, -0.1, 0, 0.3, -10 } }, rightFoot = { { 0, 0.2, 0, -0.3, 30 } },
}
-- Nothing but the shield, until it sinks and one sees his eyes above it. Then he sets it down beside him, like a gate that closes
poses.Bram.enter = {
	to = 1.5, sway = 0.3, fists = { 1, 1 }, face = { { 0, "Closed" }, { 0.4, "Stern" }, { 1.2, "Calm" }, { 1.5, "Happy" } },
	cues = { { 0.14, sound = "ice.grow", pitch = 1.1, volume = 0.6 }, { 0.5, burst = "puff", count = 2, size = 0.2, at = "Head", front = 0.8, up = -0.3 }, { 1, sound = "ice.slam", pitch = 1.1, volume = 0.6 } },
	hips = { { 0, 0, -0.34, 0.1, 4, 6 }, { 0.6, 0, -0.34, 0.1, 4, 6 }, { 0.98, 0, -0.46, 0, 6, 8, -2 }, { 1.2, 0, -0.1, 0, 0, 0, 0 }, { 1.5, 0, -0.12, 0, 0, 0, 0 } }, chest = { { 0, 0, 8 }, { 0.6, 0, 7 }, { 0.98, 2, 9 }, { 1.2, -4, -4 }, { 1.5, -4, -3 } },
	head = { { 0, 0, 12 }, { 0.34, 2, 10 }, { 0.56, 3, 0 }, { 0.98, 6, -6 }, { 1.5, 8, -1, 1 } },
	left = { { 0, -0.34, 0.06, 0.62, 40 }, { 0.26, -0.34, 0.04, 0.62, 40 }, { 0.6, -0.34, -0.24, 0.62, 40 }, { 0.8, 0.34, 0, 0.6, 40 }, { 0.98, 0.5, -0.92, 0.22, 40 }, { 1.5, 0.5, -0.92, 0.22, 40 } }, guard = { { 0, 0, 0.02, 1 }, { 0.6, 0, 0.1, 1 }, { 0.98, 0.15, 0, 1 }, { 1.5, 0.15, 0, 1 } },
	right = { { 0, 0.2, -0.6, 0.3, 24 }, { 0.8, 0.4, -0.7, 0, 20 }, { 1.2, 0.14, -0.6, 0.06, 66, -90, 25 }, { 1.5, 0.14, -0.6, 0.06, 66, -90, 25 } },
	leftFoot = { { 0, -0.15, 0, 0.3, -12 } }, rightFoot = { { 0, 0.22, 0, -0.35, 34 } },
}
-- She floats down, her foot touches the water, and she looks up and holds out her hand
poses.Mira.enter = {
	to = 1.4, sway = 0.5, fists = { 0.08, 1 }, face = { { 0, "Closed" }, { 0.62, "Open" }, { 0.8, "Happy" } },
	cues = { { 0.02, every = 0.12, till = 0.5, burst = "sparkle", count = 2, size = 0.3, at = "Weapon", along = 0.9 }, { 0.4, sound = "water.chime" }, { 0.7, star = 0.5, at = "Weapon", along = 0.95 } },
	body = { { 0, 0, 2.5, 0, 46 }, { 0.4, 0, 0.02, 0, 8 }, { 0.54 }, { 1.4 } },
	hips = { { 0, 0, 0, 0, 0, -3 }, { 0.42, 0, -0.06, 0, 0, 3 }, { 0.56, 0, -0.3, 0, 6, 6 }, { 0.9, 0.03, -0.05, 0, 14, -4, 3 }, { 1.4, 0.03, -0.05, 0, 14, -4, 3 } }, chest = { { 0, 0, 4 }, { 0.56, 0, 10 }, { 0.9, 0, -8, -3 }, { 1.4, 0, -8, -3 } },
	head = { { 0, 0, 24 }, { 0.5, 0, 22 }, { 0.86, 10, -30, -4 }, { 1.4, 11, -31, -6 } },
	right = { { 0, 0.8, 0.1, 0.2, 14 }, { 0.42, 0.75, 0, 0.2, 14 }, { 0.9, 0.42, -0.4, 0.4, 16 }, { 1.4, 0.42, -0.4, 0.4, 16 } }, blade = { { 0, 0.5, 0.86, 0 }, { 0.9, 0.42, 0.9, -0.05 }, { 1.4, 0.42, 0.9, -0.05 } }, grab = { { 0, 0, -0.4 } },
	left = { { 0, 0.85, 0.1, 0, 10, 20 }, { 0.42, 0.8, 0.02, 0.05, 10, 20 }, { 0.62, 0.3, -0.5, 0.4, 24, 40 }, { 0.96, 0.5, 0.4, 0.64, 12, 84, -14 }, { 1.4, 0.48, 0.42, 0.66, 12, 84, -14 } }, -- up to whoever looks down at her
	leftFoot = { { 0, 0.05, 0.25, -0.1, 0, 46 }, { 0.36, 0.05, 0.2, -0.1, 0, 40 }, { 0.6, 0, 0, 0.2, -6 } }, rightFoot = { { 0, 0, 0, 0.1, 0, 46 }, { 0.4, 0, 0, 0.1, 0, 30 }, { 0.54, 0.05, 0, -0.14, 20 } },
}
-- Out of the sky, and the hammer comes down right before whoever is looking. That was fun
poses.Tolly.enter = {
	to = 1.6, sway = 0.7, fists = { 2, 1 }, strokes = true, face = { { 0, "Shout" }, { 0.5, "Teeth" }, { 0.78, "Laugh" }, { 1.5, "Grin" } },
	cues = { { 0.12, sound = "swing.heavy" }, { 0.26, stroke = "arc", right = 0.2, up = 3.6, front = 0.6, turn = 0, lean = 6, roll = 91, reach = 5.6, seconds = 0.3 }, { 0.42, sound = "drum.work" }, { 1.06, sound = "drum.small", pitch = 1.1, volume = 0.7, burst = "star", count = 1, size = 0.18, at = "LeftHand", front = 0.6 } },
	body = { { 0, 0, 5.4, -9, 0, -6 }, { 0.2, 0, 5.2, -4.6, 0, 4 }, { 0.42, 0, 0, 0.4 }, { 0.8, 0, 0, 0.3 }, { 1.6, 0, 0, 0.3 } },
	hips = { { 0, 0, 0, 0, 0, -10 }, { 0.24, 0, 0, 0, 0, -14 }, { 0.43, 0, -0.95, 0, 0, 22 }, { 0.62, 0, -0.98, 0, 0, 20 }, { 0.92, 0.06, 0.02, 0, 8, -4, 4 }, { 1.1, 0.06, -0.12, 0, 10, 0, 4 }, { 1.6, 0.06, -0.08, 0, 10, -1, 4 } }, chest = { { 0, 0, -14 }, { 0.24, 0, -18 }, { 0.43, 0, 22 }, { 0.62, 0, 20 }, { 0.92, 4, -12, -4 }, { 1.1, 2, -2, -5 }, { 1.6, 2, -3, -5 } },
	head = { { 0, 0, 14 }, { 0.43, 4, -20 }, { 0.62, 8, -24 }, { 0.92, 12, -6, -5 }, { 1.6, 13, 0, -8 } },
	right = { { 0, 0.05, 0.75, 0, 24 }, { 0.24, 0.05, 0.78, -0.1, 24 }, { 0.36, 0.05, 0.4, 0.7, 24 }, { 0.43, 0.02, -0.5, 0.74, 24 }, { 0.62, 0.02, -0.52, 0.74, 24 }, { 0.84, 0.66, -0.1, 0.3, 26 }, { 1.02, 0.36, -0.22, 0.42, 34 }, { 1.6, 0.36, -0.2, 0.42, 34 } },
	blade = { { 0, 0, 0.5, -0.86 }, { 0.24, 0, 0.3, -0.95 }, { 0.34, 0, 0.95, 0.4 }, { 0.43, 0.05, -0.36, 0.93 }, { 0.62, 0.05, -0.36, 0.93 }, { 0.84, 0.8, 0.6, 0.1 }, { 1.02, 0.42, 0.62, -0.66 }, { 1.6, 0.42, 0.64, -0.64 } }, grab = { { 0, 1, 0.5 }, { 0.62, 1, 0.5 }, { 0.72, 0, 0.8 } },
	left = { { 0, -0.1, 0.7, 0.1, 24 }, { 0.62, -0.2, -0.5, 0.7, 24 }, { 0.84, 0.5, -0.5, 0.1, 30 }, { 1.06, 0.12, 0.06, 0.94, 10, -10 }, { 1.6, 0.12, 0.04, 0.94, 10, -10 } },
	leftFoot = { { 0, -0.2, 0.7, 0.3, -10, 20 }, { 0.42, -0.4, 0, 0.35, -24 }, { 0.86, -0.4, 0, 0.35, -24 }, { 1.02, -0.2, 0, 0.2, -20 } }, rightFoot = { { 0, 0.2, 0.9, -0.3, 10, 50 }, { 0.42, 0.42, 0, 0, 26 }, { 0.8, 0.42, 0, 0, 26 }, { 0.96, 0.22, 0, -0.1, 22 } },
}
-- She is there before one has seen her come, and skids to a stop. Two fingers from her brow, and a wink
poses.Juno.enter = {
	to = 1.4, sway = 0.5, fists = { 2, 1 }, face = { { 0, "Stern" }, { 0.44, "Grin" }, { 0.86, "Wink" }, { 1.3, "Happy" } },
	cues = { { 0.08, sound = "bolt.stop", volume = 0.8 }, { 0.3, burst = "puff", count = 5, size = 0.4, up = 0.2 }, { 0.36, every = 0.07, till = 0.56, burst = "bolt", count = 2, size = 0.5, up = 0.3 }, { 0.92, sound = "ping", pitch = 1.5, burst = "star", count = 1, size = 0.15, at = "LeftHand", up = 0.5 } },
	body = { { 0, -14, 0.1, 0, 60, 14 }, { 0.12, -11, 0.1, 0, 60, 14 }, { 0.32, -2.2, 0, 0, 30, -4 }, { 0.54, 0, 0, 0, 8 }, { 0.7 }, { 1.4 } },
	hips = { { 0, 0, -0.4, 0, 10, 8 }, { 0.32, 0, -0.95, 0, 10, -6, 8 }, { 0.56, 0, -0.9, 0, 8, -2, 8 }, { 0.84, -0.06, -0.04, 0, 8, -1, -4 }, { 1.4, -0.06, -0.05, 0, 8, -1, -4 } }, chest = { { 0, 6, 10 }, { 0.32, -10, 10, 6 }, { 0.56, -6, 6, 6 }, { 0.86, 2, -5, 4 }, { 1.4, 2, -4, 5 } },
	head = { { 0, 0, -8 }, { 0.32, -20, -6 }, { 0.6, -10, -4, 4 }, { 0.9, -8, -2, 10 }, { 1.4, -8, -1, 11 } },
	right = { { 0, 0.5, -0.3, -0.6, 20 }, { 0.32, 0.8, 0.2, -0.3, 20 }, { 0.6, 0.8, 0.1, -0.1, 20 }, { 0.9, 0.5, -0.4, 0.4, 24 }, { 1.4, 0.5, -0.4, 0.4, 24 } }, blade = { { 0, 0.1, 0.1, 1 }, { 0.32, 0.3, 0.6, 0.7 }, { 0.6, 0.4, 0.88, 0.2 }, { 0.9, 0.24, 0.96, 0.1 }, { 1.4, 0.24, 0.96, 0.1 } },
	left = { { 0, 0.4, -0.3, 0.6 }, { 0.32, 0.6, -0.7, 0.2 }, { 0.56, 0.5, -0.76, 0.2 }, { 0.76, 0.34, 0.46, 0.04, 66, -40, 10 }, { 0.86, 0.34, 0.46, 0.04, 66, -40, 10 }, { 0.98, 0.6, 0.44, 0.5, 30, -10, 0 }, { 1.4, 0.6, 0.42, 0.5, 30, -10, 0 } },
	leftFoot = { { 0, 0, 0.3, 0.6 }, { 0.3, -0.7, 0, 0.3, -40, -10 }, { 0.6, -0.6, 0, 0.3, -40 }, { 0.82, -0.05, 0, 0.05, -18 } }, rightFoot = { { 0, 0, 0.7, -0.6, 0, 60 }, { 0.3, 0.7, 0, -0.1, 30 }, { 0.6, 0.6, 0, -0.1, 30 }, { 0.8, 0.12, 0, 0.05, 16 } },
}

----

-- What they do now and then if somebody goes on looking at them: { how it differs from the pose in which they have come, for a
-- moment }, and their faces.
local MOVES = {
	Kai = { hips = { 0, -0.12, 0.06, 4, 3 }, chest = { 4, 5, 2 }, head = { 4, 6, -8 }, right = { 0.04, 0.05, 0.08 }, blade = { 0.08, 0.13, 0 }, face = { { 0, "Smirk" }, { 0.5, "Grin" }, { 2.4, "Smirk" } } },
	Sable = { hips = { 0, -0.05, 0, -6, 1 }, chest = { -5, 2, 2 }, head = { 14, 9, -4 }, blade = { 0, 0.1, 0.05 }, face = { { 0, "Smirk" }, { 0.4, "Closed" }, { 1, "Calm" }, { 1.6, "Smirk" } } },
	Bram = { hips = { 0, -0.1, 0, -5, 4 }, chest = { -3, 6, 0 }, head = { -4, 13, 0 }, face = { { 0, "Calm" }, { 0.3, "Closed" }, { 0.9, "Calm" }, { 1.3, "Happy" }, { 3, "Calm" } } },
	Mira = { hips = { 0.05, -0.08, 0, -10, 3, -5 }, chest = { -5, 5, 5 }, head = { -8, 7, 16 }, left = { 0.05, 0.1, -0.1 }, blade = { 0.12, 0, 0.08 }, face = { { 0, "Happy" }, { 0.5, "Laugh" }, { 1.8, "Happy" } } },
	Tolly = { hips = { -0.08, -0.2, 0, -8, 5, -6 }, chest = { -6, 7, 6 }, head = { -8, 7, 14 }, left = { 0.06, 0.12, -0.12 }, face = { { 0, "Grin" }, { 0.35, "Laugh" }, { 1.9, "Grin" } } },
	Juno = { hips = { 0.12, -0.14, 0, 10, 3, 8 }, chest = { 6, 5, -8 }, head = { 8, 5, -18 }, left = { 0.1, -0.06, 0.06 }, blade = { 0.12, 0, 0.06 }, face = { { 0, "Happy" }, { 0.5, "Wink" }, { 1.3, "Grin" }, { 2.6, "Happy" } } },
}

-- An act that begins and ends in the last pose of another one.
local function goOn(act, change)
	local own = { to = 3.8, sway = act.sway, fists = act.fists, face = change.face }
	for channel in Acts.still do
		local keys = act[channel]
		if not keys or #keys == 0 then continue end
		local last, there = keys[#keys], nil
		for i, seconds in change[channel] and { 0.12, 0.6, 1.1, 1.8 } or { 0.12 } do
			there = table.clone(last)
			there[1] = seconds
			for n, off in (i == 2 or i == 3) and change[channel] or {} do there[n + 1] += off end
			own[channel] = own[channel] or {}
			own[channel][i] = there
		end
	end
	return own
end

local WishPoses = {}

for id, change in MOVES do
	local idle = Acts.of(id).idle
	poses[id].again = goOn(Acts.fill(poses[id].enter, idle), change)
end
for id, own in poses do
	local wait = Acts.fill(own.wait or {}, Acts.of(id).idle)
	for name, act in own do
		if name ~= "wait" then Acts.fill(act, wait) end
	end
end

-- Whether there is one with that name for a hero.
function WishPoses.has(id, name) return poses[id] ~= nil and poses[id][name] ~= nil end

-- A hero plays one of theirs and stays in its last pose. With cut they begin right in it. Returns how many seconds it takes.
function WishPoses.play(hero, name, cut)
	local act = poses[hero.id][name]
	hero:play(act, true, cut)
	local token, bow = hero.token, act.bow
	if bow then
		local function at(seconds, call)
			task.delay(seconds, function()
				if hero.token == token then call() end
			end)
		end
		at(bow.from, function() hero.archer:draw((hero.spot * CFrame.Angles(0, math.rad(bow.side), 0) * CFrame.Angles(math.rad(bow.up), 0, 0)).LookVector, bow.seconds, true, bow.pull) end)
		at(bow.till, function() hero.archer:relax(bow.back) end)
	end
	return act.to
end

return WishPoses
