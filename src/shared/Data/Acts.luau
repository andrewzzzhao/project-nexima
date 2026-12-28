--[[
Motions written in numbers, for Acting: what no recorded clip has. Every act is a set of channels, and every channel is a
list of key poses, { seconds, ... }, that the body flows through. Numbers left out at the end of a row are 0. Channels left
out go back to the pose the hero stands in, and { seconds } alone means that pose too.

  body                { right, up, front, turn, lean, tilt }    the whole hero, feet and all: steps, leaps and spins
  hips                { right, up, front, turn, lean, tilt }    the feet stay where they are, and the knees give way
  chest               { turn, lean, tilt }                      on top of the hips
  head                { turn, lean, tilt }                      seen from where the hero faces, whatever the chest does
  left, right         { out, up, front, elbow, roll, bend, side }
      a hand, seen from its shoulder and carried by the chest, in lengths of the arm: { 0, 0, 1 } is stretched to the front.
      elbow: how far it is lifted to the outside. roll: the palm turns up. bend: towards the palm. side: towards the thumb
  leftFoot, rightFoot { right, up, front, turn, heel }          from where it stands at rest; heel: how far it is raised
  weapon              { aim, spin }                             for bows: from carried (0) to aimed (1), and a twirl

Distances are in studs for a hero whose hips are 2.9 studs above the ground. Angles are in degrees: to the right, forwards.
hit, to: when the blow lands and when the act is over. settle: how fast the other channels go back to standing. fidgets:
acts that a hero plays now and then while standing. face, aim, draw: see Hero:play in CharacterModels.
cues: what else happens, in the order of time: { seconds, sound =, pitch =, volume = } plays a sound of Audio, and
{ seconds, burst =, count =, size =, color =, at =, up = } is an Effects.burst some studs above a body part, or above the
ground without at. star = size is a star that twinkles there until the next act. every = seconds repeats a cue for as long as
the act goes on: some are held until the player decides.
]]
local Acts = {}

-- Arms hanging down, for whatever a pose doesn't mention.
Acts.still = {
	body = { 0, 0, 0, 0, 0, 0, 0 }, hips = { 0, 0, 0, 0, 0, 0, 0 }, chest = { 0, 0, 0, 0 }, head = { 0, 0, 0, 0 },
	left = { 0, 0.2, -0.95, 0.08, 0, 0, 0, 0 }, right = { 0, 0.2, -0.95, 0.08, 0, 0, 0, 0 },
	leftFoot = { 0, 0, 0, 0, 0, 0 }, rightFoot = { 0, 0, 0, 0, 0, 0 }, weapon = { 0, 0, 0 },
}
Acts.zero = {} -- no speed at all, for every channel
Acts.plain = {} -- the stance of heroes who have none: arms hanging down
for channel, row in Acts.still do Acts.zero[channel], Acts.plain[channel] = table.create(#row - 1, 0), { row } end

-- The same pose at another time.
function Acts.at(row, seconds)
	local copy = table.clone(row)
	copy[1] = seconds
	return copy
end

---- Everyone

-- Ready for a move, while the player looks at what it would do: who has no poses of their own for that takes these
local all = {}
all.skillReady = {
	to = 0.6, shine = 2.5,
	hips = { { 0.45, 0, -0.42, -0.05, 34, 9 } }, chest = { { 0.45, 8, 4 } }, head = { { 0.45, -2, 2 } },
	left = { { 0.45, 0.12, -0.1, 0.7, 14, 0, -30 } }, right = { { 0.45, 0.5, -0.6, -0.35, 20 } },
	leftFoot = { { 0.2, 0, 0.14, 0.4, 0, 10 }, { 0.38, 0, 0, 0.75, -2 } }, rightFoot = { { 0.4, 0.3, 0, -0.5, 52 } },
}
all.specialReady = {
	to = 0.7, shine = 2.5,
	hips = { { 0.5, 0.04, -0.1, 0, 10, 2, 2 } }, chest = { { 0.5, -4, 6 } }, head = { { 0.5, -2, 18, -3 } },
	left = { { 0.5, -0.28, -0.3, 0.32, 20, -90, 10 } }, right = { { 0.5, 0.32, -0.85, 0.05, 10 } },
	leftFoot = { { 0.4, 0, 0, 0.35, -4 } }, rightFoot = { { 0.4, 0.15, 0, -0.2, 30 } },
}

---- Celeste

local archer = {}
local DUST = Color3.fromRGB(214, 204, 240)

-- How she waits: a hand on her hip, the bow low, her weight on one leg
archer.archerReady = {
	fidgets = { "brushHair", "pluck", "petal" },
	hips = { { 0, 0.1, -0.12, -0.05, 30, 2, 5 } }, chest = { { 0, -16, -3, -6 } }, head = { { 0, -2, 1, -4 } },
	left = { { 0, 0.42, -0.72, 0.36, 10 } }, right = { { 0, 0.14, -0.6, 0.06, 66, -90, 25 } },
	leftFoot = { { 0, 0, 0, 0.62, -4 } }, rightFoot = { { 0, 0.22, 0, -0.38, 50 } }, weapon = { { 0, 0.35 } },
}

-- Puts her hair back over her shoulder
archer.brushHair = {
	to = 2.7,
	hips = { { 0.5, 0.06, -0.08, -0.05, 24, 1, 6 }, { 1.9, 0.02, -0.1, -0.05, 26, 2, 3 }, { 2.7 } },
	chest = { { 0.5, -10, -2, -8 }, { 1.9, -12, -2, -6 }, { 2.7 } },
	head = { { 0.6, -14, 4, -14 }, { 1.2, -18, 4, -16 }, { 1.5, 8, -4, 4 }, { 1.9, 4, 0, 0 }, { 2.7 } },
	right = { { 0.35, 0.3, -0.35, 0.45, 40, -40 }, { 0.75, 0.14, 0.22, 0.4, 50, 10, 30 }, { 1.15, 0.16, 0.2, 0.32, 60, 10, 20 }, { 1.5, 0.62, 0.12, 0.12, 40, 40, -20 }, { 1.9, 0.62, -0.4, 0.1, 40 }, { 2.7 } },
}
-- Plays two notes on the string of her bow
archer.pluck = {
	to = 3,
	cues = {
		{ 1.1, sound = "chimes", pitch = 1.7, volume = 0.3, burst = "sparkle", count = 4, size = 0.22, at = "RightHand" },
		{ 1.88, sound = "chimes", pitch = 2.1, volume = 0.3, burst = "sparkle", count = 5, size = 0.22, at = "RightHand" },
	},
	hips = { { 0.6, 0.08, -0.1, -0.05, 22, 2, 4 }, { 2.3, 0.08, -0.1, -0.05, 22, 2, 4 }, { 3 } },
	chest = { { 0.6, -10, 4, -2 }, { 2.3, -10, 4, -2 }, { 3 } },
	head = { { 0.7, -12, 18, -8 }, { 2.2, -12, 16, -10 }, { 3 } },
	left = { { 0.6, 0.02, -0.5, 0.66, 20, 62 }, { 2.3, 0.02, -0.5, 0.66, 20, 62 }, { 3 } },
	right = { { 0.5, -0.3, -0.3, 0.48, 40, -30 }, { 0.8, -0.56, -0.3, 0.42, 40, -30 }, { 1.05, -0.5, -0.3, 0.28, 44, -30 }, { 1.15, -0.28, -0.18, 0.4, 44 }, { 1.55, -0.56, -0.42, 0.42, 40, -30 }, { 1.8, -0.5, -0.42, 0.28, 44, -30 }, { 1.92, -0.22, -0.3, 0.4, 44 }, { 2.3, 0.1, -0.5, 0.3, 40, -40 }, { 3 } },
	weapon = { { 0.6, 1 }, { 2.3, 1 }, { 3 } },
}
-- Catches a petal, and lets it fly on
archer.petal = {
	to = 3.4, face = { { 0, "Open" }, { 1.5, "Happy" }, { 2.3, "Open" } }, cues = { { 2.45, burst = "petal", count = 3, at = "RightHand", up = 0.3 } },
	hips = { { 0.6, 0.05, -0.05, 0, 12, 0, 3 }, { 2.4, 0.05, -0.05, 0, 10, 0, 3 }, { 3.4 } },
	chest = { { 0.6, -6, -4, -2 }, { 1.4, -6, 2, -2 }, { 2.4, -6, 0, -2 }, { 3.4 } },
	head = { { 0.6, 6, -20 }, { 0.95, 8, -14, 2 }, { 1.4, 10, 18, 6 }, { 2.2, 10, 16, 8 }, { 2.5, 0, -8 }, { 3.4 } },
	right = { { 0.6, 0.2, -0.05, 0.72, 10, 80, -10 }, { 1.4, 0.18, -0.2, 0.62, 10, 90, -20 }, { 2.2, 0.18, -0.2, 0.6, 10, 90, -20 }, { 2.5, 0.22, 0.02, 0.76, 10, 80, 10 }, { 3.4 } },
}

-- Steps up for her turn: a light skip and a twirl of the bow
archer.skip = {
	to = 0.95, cues = { { 0.47, burst = "sparkle", count = 7, size = 0.3, up = 0.3 } },
	body = { { 0, 0, 0, -4 }, { 0.12, 0, 0.35, -2.9, 0, 6 }, { 0.24, 0, 0.6, -1.6, 0, 6 }, { 0.36, 0, 0.3, -0.5, 0, 2 }, { 0.46 }, { 0.95 } },
	hips = { { 0, 0.02, -0.1, 0, 20, 8 }, { 0.24, 0, 0, 0, 14, 4 }, { 0.46, 0, -0.2, 0, 22, 6 }, { 0.56, 0, -0.5, 0, 30, 6 }, { 0.95 } },
	chest = { { 0, 0, 8 }, { 0.24, -10, -4 }, { 0.5, -6, 8 }, { 0.95 } },
	head = { { 0, 0, -4 }, { 0.5, 0, 0 }, { 0.95 } },
	left = { { 0, 0.4, -0.7, -0.2 }, { 0.24, 0.7, 0.1, 0.2 }, { 0.5, 0.75, -0.3, 0.3 }, { 0.95 } },
	right = { { 0, 0.4, -0.7, 0.2 }, { 0.24, 0.75, -0.1, -0.1 }, { 0.5, 0.55, -0.55, 0.1 }, { 0.95 } },
	leftFoot = { { 0, 0, 0, 0.3, 0, 10 }, { 0.14, 0, 0.3, 0.7, 0, 20 }, { 0.36, 0, 0.1, 0.9 }, { 0.46 }, { 0.95 } },
	rightFoot = { { 0, 0.05, 0, -0.5, 10, 50 }, { 0.14, 0.05, 0.6, -0.8, 10, 60 }, { 0.36, 0.1, 0.6, -0.4, 20, 40 }, { 0.5, 0.2, 0, -0.1, 34, 10 }, { 0.6, 0.22, 0, -0.38, 46 }, { 0.95 } },
	weapon = { { 0, 0.4 }, { 0.24, 0.6, 60 }, { 0.6, 0.8, 330 }, { 0.8, 0.5, 360 }, { 0.95, 0.35, 360 } },
}

-- One long step and an arrow straight ahead
archer.shot = {
	hit = 0.56, to = 1.2, aim = 0, draw = 0.12, face = "Stern", cues = { { 0.37, burst = "puff", color = DUST, count = 3, size = 0.22, up = 0.2 } },
	hips = { { 0.14, 0.02, -0.46, -0.3, 56, 12, 4 }, { 0.36, -0.05, -0.34, 0.42, 88, 3 }, { 0.56, 0, -0.38, 0.12, 95, -2, 6 }, { 0.68, 0, -0.26, -0.16, 101, -4, 9 }, { 0.95, 0.05, -0.2, 0.1, 80, 0, 4 }, { 1.2 } },
	chest = { { 0.14, 16, 10 }, { 0.36, -4 }, { 0.56, -8, -4, -2 }, { 0.66, 6, -8, -5 }, { 1.2 } },
	head = { { 0.14, 4, 8 }, { 0.4, 0, 0, 4 }, { 0.68, 0, -5 }, { 1.2 } },
	left = { { 0.14, 0.3, -0.78, -0.12 }, { 0.36, 0.9, 0.05, 0.3 }, { 0.6, 0.99, 0.02, 0.05 }, { 0.82, 0.86, -0.42, 0.24 }, { 1.2 } },
	right = { { 0.14, 0.5, -0.5, -0.32, 40 }, { 0.36, 0.1, -0.1, 0.45, 50 }, { 0.62, 0.92, 0.22, -0.1, 30 }, { 0.84, 0.8, -0.35, -0.3, 20 }, { 1.2 } },
	leftFoot = { { 0.14, 0, 0.02, 0.62, -2, 8 }, { 0.25, 0, 0.32, 1.05, 2, 20 }, { 0.36, 0, 0, 1.45, 6 }, { 0.9, 0, 0, 1.45, 6 }, { 1.05, 0, 0.18, 1, 0, 14 }, { 1.2 } },
	rightFoot = { { 0.2, 0.22, 0, -0.38, 60, 10 }, { 0.36, 0.2, 0, -0.5, 84, 16 }, { 0.56, 0.2, 0, -0.5, 88 }, { 0.9, 0.2, 0, -0.5, 80 }, { 1.2 } },
	weapon = { { 0.14, 0.1, -30 }, { 0.36, 1, 0 }, { 0.66, 1, 0 }, { 1.1, 0.35, 360 } },
}

-- An arrow on the string, half drawn and pointing down: ready to leap
archer.crouch = {
	to = 0.75, aim = -26, draw = 0.12, pull = 0.42, shine = 2.6, face = "Stern", cues = { { 0.5, every = 0.55, burst = "sparkle", count = 2, size = 0.26, at = "LeftHand" } },
	hips = { { 0.22, 0.02, -0.5, -0.12, 58, 12 }, { 0.6, 0, -0.42, 0, 66, 7, -3 } },
	chest = { { 0.22, 12, 10 }, { 0.6, 0, 7, 3 } },
	head = { { 0.22, 0, 6 }, { 0.6, -2, 3, 3 } },
	left = { { 0.25, 0.4, -0.75, 0.2 }, { 0.6, 0.86, -0.3, 0.2 } },
	right = { { 0.25, 0.2, -0.5, 0.4, 40 }, { 0.6, 0.3, -0.2, 0.3, 40 } },
	leftFoot = { { 0.14, 0, 0.12, 0.8, 0, 12 }, { 0.3, 0, 0, 1.15, 4 } }, rightFoot = { { 0.2, 0.22, 0.06, -0.45, 64, 14 }, { 0.36, 0.22, 0, -0.55, 80, 8 } },
	weapon = { { 0.15, 0.4 }, { 0.5, 1 } },
}
-- Head bowed, a hand on her heart: she listens to the night
archer.hush = {
	to = 0.9, shine = 2.6, face = "Closed", cues = { { 0.6, every = 0.8, burst = "sparkle", count = 2, size = 0.24, at = "RightHand" } },
	hips = { { 0.4, 0.03, -0.1, 0, 12, 3, 2 }, { 0.8, 0.02, -0.14, 0, 10, 4, 1 } },
	chest = { { 0.4, -4, 4 }, { 0.8, -4, 9 } },
	head = { { 0.4, -4, 10, -4 }, { 0.8, -2, 22, -4 } },
	left = { { 0.5, 0.42, -0.84, -0.1, 0, 10 } },
	right = { { 0.4, -0.2, -0.24, 0.36, 24, -80 }, { 0.7, -0.3, -0.3, 0.27, 20, -90, 10 } },
	leftFoot = { { 0.35, 0, 0, 0.42, -6 } }, rightFoot = { { 0.35, 0.1, 0, -0.25, 24 } }, weapon = { { 0.4, 0 } },
}

-- Whirls up into the air, shoots at the sky and lands on one knee
archer.leap = {
	hit = 0.74, to = 1.6, aim = 58, draw = 0.3, face = "Stern",
	body = { { 0.14 }, { 0.3, 0, 2.7, 0, -190 }, { 0.46, 0, 4.5, 0.2, -335 }, { 0.64, 0, 5.2, 0.2, -360 }, { 0.82, 0, 5, 0.1, -360 }, { 1.02, 0, 2.4, 0, -360 }, { 1.13, 0, 0, 0, -360 }, { 1.6, 0, 0, 0, -360 } },
	hips = { { 0.13, 0.02, -0.75, -0.15, 50, 20, 2 }, { 0.3, 0, 0, 0, 88, -4 }, { 0.72, 0, 0, 0, 92, -14, 4 }, { 1.04, 0, 0, 0, 70 }, { 1.2, 0, -0.95, 0, 58, 24 }, { 1.6 } },
	chest = { { 0.13, 10, 14 }, { 0.3, 0, -4 }, { 0.72, -6, -12 }, { 0.84, 5, -14 }, { 1.2, -8, 16 }, { 1.6 } },
	head = { { 0.13, 0, 14 }, { 0.72, 0, -30 }, { 1.04, 0, 10 }, { 1.2, 0, 8 }, { 1.6 } },
	left = { { 0.13, 0.45, -0.7, -0.5 }, { 0.3, 0.8, 0.5, 0.2 }, { 0.86, 0.95, 0.2, 0.05 }, { 1.2, 0.9, -0.3, -0.1 }, { 1.6 } },
	right = { { 0.13, 0.45, -0.7, -0.5, 20 }, { 0.3, 0.2, 0.3, 0.6 }, { 0.86, 0.9, 0.15, -0.2, 20 }, { 1.2, 0.35, -0.85, 0.3, 20 }, { 1.6 } },
	leftFoot = { { 0.13, 0, 0, 0.62, -4 }, { 0.3, 0, 0.2, 0.3, 10, 55 }, { 0.7, 0, 0.35, 0.55, 20, 50 }, { 1.06, 0, 0.1, 0.8, 10, 20 }, { 1.14, 0, 0, 0.95, 6 }, { 1.42, 0, 0, 0.95, 4 }, { 1.52, 0, 0.12, 0.75, 0, 12 }, { 1.6 } },
	rightFoot = { { 0.13, 0.22, 0, -0.38, 50, 20 }, { 0.3, 0.1, 0.7, -0.6, 70, 60 }, { 0.7, 0.05, 1.15, -0.75, 80, 60 }, { 1.06, 0.2, 0.3, -0.7, 60, 40 }, { 1.14, 0.25, 0, -0.85, 60, 30 }, { 1.36, 0.25, 0, -0.85, 60, 26 }, { 1.6 } },
	weapon = { { 0.13, 0.3 }, { 0.34, 1 }, { 0.86, 1 }, { 1.2, 0.75 }, { 1.6 } },
}

-- A hand on her heart, and then she opens it
archer.vow = {
	to = 1.5, face = { { 0, "Closed" }, { 0.62, "Stern" } },
	hips = { { 0.3, 0.02, -0.06, 0, 8, 3 }, { 0.75, 0.05, 0.02, 0.08, 2, -3, 3 } },
	chest = { { 0.3, 0, 8 }, { 0.75, -8, -5, -2 } },
	head = { { 0.3, 0, 20, -4 }, { 0.45, 0, 20, -4 }, { 0.78, -16, -2, -6 } },
	left = { { 0.3, 0.5, -0.8, -0.18, 0, 10 }, { 0.9, 0.62, -0.7, -0.22, 0, 10 } },
	right = { { 0.3, -0.3, -0.3, 0.27, 20, -90, 10 }, { 0.5, -0.3, -0.28, 0.27, 20, -90, 10 }, { 0.9, 0.2, -0.2, 0.62, 6, 80, -20 } },
	leftFoot = { { 0.3, 0, 0, 0.4, -6 } }, rightFoot = { { 0.3, 0.1, 0, -0.25, 24 } }, weapon = { { 0.3, 0 } },
}

-- One step towards the moon, a hand held out to it
archer.reach = {
	to = 1.6,
	hips = { { 0.5, 0, 0, 0.1, 10, -3 }, { 1.2, 0.05, 0.02, 0.32, 16, -4, 2 } },
	chest = { { 0.5, 4, -6 }, { 1.2, -14, -10 } },
	head = { { 0.5, 4, -14 }, { 1.2, 6, -22, 4 } },
	left = { { 0.5, 0.35, -0.85, 0.1, 10 }, { 1.2, 0.4, -0.8, -0.2, 10 } },
	right = { { 0.5, 0.36, -0.3, 0.5, 20 }, { 1.2, 0.3, 0.5, 0.76, 10, 30, -8 } },
	leftFoot = { { 0.35, 0, 0.12, 0.3, 0, 10 }, { 0.6, 0, 0, 0.62 } }, rightFoot = { { 0.6, 0.1, 0, -0.15, 24, 6 }, { 1.2, 0.1, 0, -0.15, 24, 34 } },
	weapon = { { 0.5, 0.2 }, { 1.2, 0.25 } },
}

-- Pulls the string with all she has, the bow raised to the sky. The film says where to
archer.skyDraw = {
	to = 1.6, face = "Stern",
	hips = { { 0.3, 0, -0.55, -0.15, 56, 10 }, { 0.65, 0.05, -0.3, -0.05, 86, -5 }, { 1.6, 0.05, -0.42, -0.24, 94, -10 } },
	chest = { { 0.3, 12, 10 }, { 0.7, -4, -6 }, { 1.6, -4, -12 } },
	head = { { 0.3, 0, 8 }, { 0.7, 0, -24 } },
	left = { { 0.28, 0.3, -0.85, 0.1 }, { 0.65, 0.85, 0.4, 0.3 } },
	right = { { 0.28, 0.1, -0.7, 0.4 }, { 0.65, 0.3, 0.3, 0.4 } },
	leftFoot = { { 0.14, 0, 0.04, 0.6, 0, 14 }, { 0.3, 0, 0.2, 0.95, 2, 16 }, { 0.42, 0, 0, 1.3, 6 } }, rightFoot = { { 0.3, 0.2, 0, -0.5, 70, 10 }, { 0.5, 0.2, 0, -0.62, 88 } },
	weapon = { { 0.3, 0.6 }, { 0.6, 1 } },
}

-- After it all: she sinks to the ground, and her bow with her
archer.farewell = {
	to = 2, face = { { 0, "Closed" }, { 1.25, "Open" } },
	body = { { 0, 0, 1.6 }, { 0.8, 0, 0.45 }, { 1.15 }, { 2 } },
	hips = { { 0, 0, 0, 0, 40, -4 }, { 1.1, 0, -0.1, 0, 28, 2, 3 }, { 1.35, 0.05, -0.32, 0, 24, 5, 3 }, { 1.8, 0.1, -0.12, -0.05, 20, 1, 4 } },
	chest = { { 0, -10, -8 }, { 1.2, -8, 4 }, { 1.8, -10, -2, -3 } },
	head = { { 0, 0, -12, 4 }, { 1, -4, 14, 4 }, { 1.7, -12, 0, -6 } },
	left = { { 0, 0.92, 0.25, 0.1, 0, 0, 0, -30 }, { 0.7, 0.9, -0.3, -0.1, 10, 0, 0, -30 }, { 1.4, 0.62, -0.7, -0.12, 10, 0, 0, -20 } },
	right = { { 0, 0.88, 0.12, -0.2, 10 }, { 0.8, 0.6, -0.5, 0.1, 10 }, { 1.4, -0.28, -0.3, 0.28, 20, -90, 10 } },
	leftFoot = { { 0, 0, 0.05, 0.2, 0, 50 }, { 1, 0, 0, 0.4, 0, 34 }, { 1.3, 0, 0, 0.5, -4 } }, rightFoot = { { 0, 0.02, 0.5, -0.4, 10, 62 }, { 1, 0.1, 0.2, -0.45, 24, 46 }, { 1.3, 0.2, 0, -0.38, 40, 12 }, { 1.6, 0.2, 0, -0.38, 46 } },
	weapon = { { 0, 1 }, { 1.2, 0.1 } },
}

-- Floats up and folds in on herself, before the night takes her
archer.curl = {
	to = 1.8, face = "Closed",
	body = { { 0.35 }, { 1.2, 0, 1.1, 0, 0, -4 }, { 1.8, 0, 1.3, 0, 0, -4 } },
	hips = { { 0.3, 0, -0.2, 0, 4, 8 }, { 1.2, 0, 0, 0, 0, 12 } },
	chest = { { 0.3, 0, 8 }, { 1.2, 0, 16 } },
	head = { { 0.3, 0, 14 }, { 1.2, 6, 30, 8 } },
	left = { { 0.45, 0.2, -0.6, 0.3, 0, -40 }, { 1.2, -0.48, -0.22, 0.42, -20, -70, 30 } },
	right = { { 0.45, -0.3, -0.24, 0.34, 0, -70, 20 }, { 1.2, -0.5, -0.12, 0.34, -20, -70, 30 } },
	leftFoot = { { 0.35, 0, 0, 0.1 }, { 0.6, 0, 0.05, 0.05, 0, 40 }, { 1.2, 0.05, 0.75, -0.35, 0, 62 } }, rightFoot = { { 0.35, 0, 0, -0.1, 4 }, { 0.6, 0, 0.05, -0.1, 4, 40 }, { 1.2, -0.02, 0.3, -0.1, 0, 60 } },
}

-- Struck: she staggers back behind her bow
archer.flinch = {
	to = 0.85, face = "Closed", settle = 0.4,
	hips = { { 0.07, 0.1, -0.25, -0.35, 44, -10, 4 }, { 0.3, 0.12, -0.3, -0.42, 48, -6, 4 }, { 0.85 } },
	chest = { { 0.07, 8, -14, -8 }, { 0.3, 4, 6, -6 }, { 0.85 } },
	head = { { 0.07, 18, 8, 10 }, { 0.3, 20, 16, 8 }, { 0.85 } },
	left = { { 0.08, 0.5, -0.1, 0.62, 30, -40 }, { 0.32, 0.36, -0.12, 0.66, 30, -40 }, { 0.85 } },
	right = { { 0.08, 0.85, -0.3, -0.35, 10 }, { 0.32, 0.6, -0.6, -0.2, 20 }, { 0.85 } },
	rightFoot = { { 0.12, 0.3, 0.16, -0.8, 56, 20 }, { 0.2, 0.3, 0, -0.95, 60 }, { 0.6, 0.3, 0, -0.95, 60 }, { 0.72, 0.26, 0.14, -0.6, 54, 16 }, { 0.85 } },
	weapon = { { 0.1, 0.8 }, { 0.4, 0.8 }, { 0.85 } },
}

-- Fallen: she sinks down on one knee and leans on her bow
archer.kneel = {
	to = 0.95, face = "Closed", cues = { { 0.5, burst = "puff", color = DUST, count = 5, size = 0.3, up = 0.2 } },
	hips = { { 0.12, 0, -0.35, -0.2, 20, -4 }, { 0.5, 0, -1.65, -0.15, 16, 12 }, { 0.62, 0, -1.55, -0.12, 16, 10 }, { 0.95, 0, -1.66, -0.12, 16, 16, 2 } },
	chest = { { 0.12, 0, -10 }, { 0.5, -4, 14 }, { 0.95, -4, 22, 4 } },
	head = { { 0.12, 8, 6 }, { 0.5, 0, 26 }, { 0.95, 4, 34, 8 } },
	left = { { 0.14, 0.7, -0.2, 0.3, 20 }, { 0.5, 0.86, -0.3, 0.2, 10 }, { 0.95, 0.84, -0.34, 0.24, 10 } },
	right = { { 0.14, 0.6, -0.4, 0.2, 20 }, { 0.5, 0.1, -0.8, 0.4, 20 }, { 0.95, -0.1, -0.7, 0.42, 20, -40 } },
	leftFoot = { { 0.3, 0, 0, 0.7 } }, rightFoot = { { 0.2, 0.1, 0.1, -0.4, 14, 40 }, { 0.5, 0.1, 0, -0.75, 10, 74 } },
	weapon = { { 0.2, 1 }, { 0.95, 1 } },
}

-- Won: she twirls her bow and holds out her palm for a star
archer.triumph = {
	hit = 0.95, to = 1.7, face = { { 0, "Open" }, { 0.62, "Happy" } },
	cues = {
		{ 0.3, sound = "whoosh", pitch = 1.5, volume = 0.5 },
		{ 0.95, sound = "sparkle", pitch = 1.5, star = 1.7, burst = "sparkle", count = 14, size = 0.4, at = "RightHand", up = 0.7 },
	},
	hips = { { 0.25, 0.02, -0.2, 0, 40, 4 }, { 0.6, 0.12, 0, 0, 0, -4, 6 }, { 0.95, 0.16, -0.05, 0, -12, 0, 8 }, { 1.7, 0.16, -0.05, 0, -14, 0, 8 } },
	chest = { { 0.25, 14, 6 }, { 0.6, -6, -8, -4 }, { 0.95, 0, -4, -8 }, { 1.7, 0, -5, -8 } },
	head = { { 0.25, 0, 6 }, { 0.6, 0, -8 }, { 0.95, 8, 6, 8 }, { 1.7, 2, 2, 10 } },
	left = { { 0.25, 0.4, -0.7, -0.3 }, { 0.6, 0.85, 0.3, 0.3 }, { 0.95, 0.6, -0.6, 0.2, 20 }, { 1.7, 0.6, -0.62, 0.2, 20 } },
	right = { { 0.25, 0.4, -0.6, 0.3 }, { 0.6, 0.2, -0.3, 0.5, 20, 60 }, { 0.95, 0.52, -0.14, 0.5, 10, 90, -20 }, { 1.7, 0.54, -0.1, 0.5, 10, 90, -20 } },
	leftFoot = { { 0.3, 0, 0, 0.5, 4 }, { 0.5, 0, 0.14, 0.3, -4, 20 }, { 0.7, -0.05, 0, 0.35, -14, 30 } }, rightFoot = { { 0.4, 0.2, 0, -0.38, 50 }, { 0.55, 0.16, 0.1, -0.2, 30, 16 }, { 0.7, 0.14, 0, -0.1, 16 } },
	weapon = { { 0.25, 0.6 }, { 0.75, 0.8, 720 }, { 0.95, 0.4, 720 }, { 1.7, 0.4, 720 } },
}

---- All together

-- Fills in what the rows above leave out.
local function add(acts, stance)
	for name, act in acts do
		for channel, still in Acts.still do
			for i, key in act[channel] or {} do
				if #key == 1 and channel ~= "body" and stance[channel] then
					act[channel][i] = Acts.at(stance[channel][1], key[1])
				else
					for n = #key + 1, #still do key[n] = 0 end
				end
			end
		end
		Acts[name] = act
	end
end

add(all, Acts.plain)
add({ archerReady = archer.archerReady }, Acts.plain)
add(archer, archer.archerReady)
return Acts
