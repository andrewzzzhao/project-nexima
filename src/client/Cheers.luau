-- What friends do together once a battle is won: two hands meet, the others cheer in their own way, and whoever struck last has the
-- last word. Every function returns an act for one hero (see Data.Acts for the numbers). They need to know where the others are:
--
--   p = { hand (the free one), way (1 if it goes to somebody on their right, or -1), angle (where the hand goes) and look (where the
--         other one's face is), both in degrees to their right }
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Acts = require(ReplicatedStorage.Shared.Data.Acts)

local Cheers = {}

local rad, sin, cos = math.rad, math.sin, math.cos
local SHOULDER, ARM = 4.6, 2.1 -- how high and how long, in studs
local HIP = { 0.14, -0.6, 0.06, 66, -90, 25 } -- a hand on the hip

---- How they are

local SMILES = { Kai = "Grin", Juno = "Grin", Tolly = "Grin", Sable = "Smirk", Celeste = "Open" } -- everybody else smiles without showing their teeth
local LOUD = { Kai = "Laugh", Juno = "Laugh", Tolly = "Laugh", Celeste = "Happy" } -- who laughs out loud. Their eyes are shut then, so it is only for a moment
function Cheers.smile(id) return SMILES[id] or "Happy" end
function Cheers.laugh(id) return LOUD[id] or Cheers.smile(id) end

-- How they stand meanwhile, if that isn't as usual: no weapon is in front of anybody, and one hand is free.
local EASE = {
	Kai = { right = { 0.34, -0.8, 0.08, 18 }, blade = { 0.24, -0.86, -0.45 } }, -- his sword points down beside his leg
	Astra = { right = { 0.4, -0.76, 0.3, 14 }, blade = { 0.14, -0.8, 0.58 } }, -- her sword is held low before her outer leg: raised, it would be cut off by the edge of the picture
	Bram = { -- his shield stands on the ground beside his hip, turned aside, his hand on its rim: on his arm it would be the largest thing in the picture
		hips = { 0.05, -0.08, 0, 6, 0, 3 }, chest = { -2, -2, -2 }, stuck = { 1, -0.8, -0.3, 0.5, -68, 0, 0, 1, 0, 0.08 }, right = { 0.34, -0.84, 0.04, 16 },
		left = { 0.5, -0.5, 0.2, 30 }, leftFoot = { -0.02, 0, 0.1, -10 }, rightFoot = { 0.18, 0, -0.1, 26 },
	},
	Orion = { left = { 0.52, -0.78, 0.2, 14, 84, -14 }, orb = { 0.1, 0.74, 0 }, right = { 0.3, -0.84, 0.08, 14 } }, -- his star is no higher than his chest
	Tolly = { -- the hammer stands on the ground beside him
		hips = { 0.06, -0.2, 0, 8, 0, 4 }, chest = { 0, -3, -4 }, right = { 0.5, -0.42, 0.42, 24 }, blade = { 0.52, -0.74, 0.42 }, grab = { 0, 1.4 }, left = HIP,
		leftFoot = { -0.12, 0, 0.3, -14 }, rightFoot = { 0.3, 0, -0.1, 34 },
	},
	Sable = { -- his blade points to the ground behind him
		hips = { 0, -0.05, 0, 14, -1 }, chest = { -6, -2 }, right = { 0.22, -0.86, 0.04, 14 }, blade = { 0.12, -0.52, -0.84 }, left = { 0.12, -0.72, 0.1, 50, -40, 10 },
		leftFoot = { 0, 0, 0.25 }, rightFoot = { 0.08, 0, -0.2, 26 },
	},
	Mira = { right = { 0.34, -0.55, 0.42, 16 }, plant = { 1, 0.75, 0.65 }, left = { 0.24, -0.86, 0.16, 12 } }, -- the staff stands beside her
}
-- The pose that somebody stands in then. Mira wants them like that, too, when she heals them: with nothing in front of their face.
local stances = {}
function Cheers.stance(id)
	if stances[id] then return stances[id] end
	local stance = table.clone(Acts.of(id).idle)
	for channel, row in EASE[id] or {} do stance[channel] = { { 0, table.unpack(row) } } end
	stances[id] = Acts.fill(stance, {})
	return stance
end

-- Gives an act all that it doesn't say from how the hero stands there, and lets them stand like that until they do something else.
-- fist: how far the free hand is closed.
local LONG = 600 -- seconds
local function finish(id, act, hand, fist)
	local stance, lifted = Cheers.stance(id), act.blade ~= nil
	for channel in Acts.still do
		if channel == "body" or not stance[channel] or act[channel] or lifted and channel == "plant" then continue end
		act[channel] = { { 0.35 } }
	end
	act.to, act.sway = LONG, 0.9
	local usual = stance.fists or { 0.24, 1 }
	act.fists = hand and { hand == "left" and fist or usual[1], hand == "right" and fist or usual[2] } or stance.fists
	return Acts.fill(act, stance)
end

-- Just standing there.
function Cheers.ease(id) return finish(id, { face = Cheers.smile(id) }) end

-- The same in a battle, while a friend gets ready to do something for the team: with the face they have then. Tolly's drum
-- lies behind him, or it would be before whoever stands beside him.
function Cheers.stand(id) return finish(id, id == "Tolly" and { right = { { 0, 0.4, -0.55, 0.02, 20 } }, blade = { { 0, 0.22, -0.72, -0.66 } } } or {}) end

---- Hands that meet

-- high: how far above the ground, forth: how far in front of the two, stay: for how many seconds, fist: how far the hands are closed
Cheers.HIT = 0.36 -- seconds until they touch
Cheers.meetings = {
	bump = { high = 4.4, forth = 1.15, stay = 0.1, fist = 1 },
	five = { high = 6.45, forth = 0.75, stay = 0.08, fist = 0 },
	clasp = { high = 4.9, forth = 1.15, stay = 0.7, fist = 0.35 },
	shoulder = { high = 4.9, forth = 0, stay = 1.15, fist = 0.12 }, -- laid on the shoulder of the other one, who just looks at them
}
local LIKES = { Kai = "bump", Juno = "five", Tolly = "five", Sable = "bump", Bram = "shoulder", Astra = "shoulder", Orion = "shoulder", Mira = "clasp", Celeste = "clasp" }

-- What somebody does with the one who struck last. crossed: only the hand on their other side is free.
function Cheers.likes(id, crossed)
	return LIKES[id] == "shoulder" and crossed and "clasp" or LIKES[id]
end

function Cheers.meet(id, kind, p)
	local info, way = Cheers.meetings[kind], p.way
	local crossed = (p.hand == "right") ~= (way > 0)
	local hips, chest = crossed and 36 or 20, crossed and 28 or 14
	local angle, side = rad(p.angle - way * (hips + chest)), p.hand == "right" and 1 or -1 -- seen from the chest
	local out, up, front = 0.8 * sin(angle) * side, (info.high - SHOULDER) / ARM * 0.85, 0.8 * cos(angle)
	local hit, off = Cheers.HIT, Cheers.HIT + info.stay
	local over = off + 0.95
	return finish(id, {
		face = { { 0, Cheers.smile(id) }, { hit - 0.04, Cheers.laugh(id) }, { math.min(off + 0.75, hit + 1.15), Cheers.smile(id) } },
		hips = { { 0.18, -0.06 * way, -0.26, -0.04, 6 * way, 3 }, { hit, 0.12 * way, -0.12, 0.05, hips * way, 3, 3 * way }, { off, 0.1 * way, -0.14, 0.03, hips * way, 2, 3 * way }, { off + 0.26, 0.04 * way, -0.03, 0, 0.7 * hips * way, -3, way }, { over } },
		chest = { { 0.18, -10 * way, 4 }, { hit, chest * way, 2 }, { off, chest * way, 1 }, { off + 0.26, 0.5 * chest * way, -9 }, { over } },
		head = { { 0.2, p.look, 3, 3 * way }, { hit, p.look, 5, 2 * way }, { off + 0.22, p.look, -9, 6 * way }, { off + 0.55, p.look, 0, 3 * way }, { over, p.look } },
		[p.hand] = { kind == "five" and { 0.18, 0.5, 0.25, 0.1, 40 } or { 0.18, 0.42, -0.42, 0.06, 36 }, { hit, out, up, front, 20 }, { off, out, up, front, 20 }, { off + 0.28, 0.42, up * 0.6 - 0.42, 0.46, 26, 30 }, { over } },
	}, p.hand, info.fist)
end

-- Somebody's hand is on their shoulder: they look there, and nod.
function Cheers.thank(id, p)
	local way = p.way
	return finish(id, {
		face = { { 0, Cheers.smile(id) }, { 0.9, Cheers.laugh(id) }, { 1.5, Cheers.smile(id) } },
		hips = { { 0.36, 0, -0.1, 0, 8 * way, 1 }, { 0.46, 0.05 * -way, -0.16, 0, 10 * way, 2, -2 * way }, { 1.3, 0, -0.06, 0, 12 * way }, { 1.9 } }, chest = { { 0.36, 4 * way }, { 0.46, 6 * way, 3, -2 * way }, { 1.3, 10 * way, -5 }, { 1.9 } },
		head = { { 0.34, p.look * 0.6, 2 }, { 0.62, p.look, -3, 4 * way }, { 0.86, p.look, 12, 3 * way }, { 1.06, p.look, -5, 5 * way }, { 1.9, p.look } },
	})
end

---- Everyone's own applause

local own = {}

-- A fist goes up twice.
function own.pump(id, p)
	local way = p.way
	return finish(id, {
		face = { { 0, Cheers.smile(id) }, { 0.3, Cheers.laugh(id) }, { 1.1, Cheers.smile(id) } },
		hips = { { 0.16, 0, -0.42, 0, 8 * way, 8 }, { 0.36, 0, 0, 0, 10 * way, -5 }, { 0.54, 0, -0.22, 0, 10 * way, 3 }, { 0.72, 0, 0, 0, 10 * way, -5 }, { 1.45 } },
		chest = { { 0.16, 0, 8 }, { 0.36, 6 * way, -10 }, { 0.54, 6 * way, -2 }, { 0.72, 6 * way, -10 }, { 1.45 } }, head = { { 0.16, p.look * 0.6, 4 }, { 0.36, p.look, -6, 4 * way }, { 1.1, p.look, -2, 4 * way }, { 1.45, p.look } },
		[p.hand] = { { 0.16, 0.4, -0.5, 0.3, 34 }, { 0.36, 0.22, 0.9, 0.18, 8 }, { 0.54, 0.3, 0.58, 0.34, 22 }, { 0.72, 0.2, 0.93, 0.14, 8 }, { 1, 0.26, 0.8, 0.2, 10 }, { 1.45 } },
	}, p.hand, 1)
end

-- Claps, against the hand on the staff, which stands beside her (see Victory for how the two find each other).
Cheers.CLAPS = { 0.34, 0.58, 0.82, 1.06, 1.3 }
function own.clap(id, p)
	local way = p.way
	return finish(id, {
		face = Cheers.smile(id),
		hips = { { 0.3, 0, -0.08, 0, 12 * way, 1 }, { 1.4, 0, -0.08, 0, 12 * way, 0 }, { 1.8 } }, chest = { { 0.3, 8 * way, 1 }, { 1.4, 8 * way, -4 }, { 1.8 } },
		head = { { 0.3, p.look, 0, 5 * way }, { 0.7, p.look, 6, 6 * way }, { 1.1, p.look, -4, 5 * way }, { 1.8, p.look } },
		[p.hand] = { { 0.24, 0.1, -0.2, 0.56, 30, 0, 30 }, { 1.4, 0.1, -0.2, 0.56, 30, 0, 30 }, { 1.8 } },
	}, p.hand, 0)
end

-- A hand on the heart, or a knight's fist, and a slow nod.
function own.heart(id, p)
	return finish(id, {
		face = { { 0, Cheers.smile(id) }, { 0.55, "Closed" }, { 1, Cheers.smile(id) } },
		hips = { { 0.4, 0, -0.06, 0, 10 * p.way, 1 }, { 0.8, 0, -0.1, 0, 10 * p.way, 6 }, { 1.2, 0, -0.03, 0, 10 * p.way, -1 }, { 1.8 } }, chest = { { 0.4, 6 * p.way, -2 }, { 0.8, 6 * p.way, 8 }, { 1.2, 6 * p.way, -4 }, { 1.8 } },
		head = { { 0.36, p.look, -2 }, { 0.8, p.look, 16 }, { 1.2, p.look, -4 }, { 1.8, p.look } },
		[p.hand] = { { 0.42, -0.34, -0.12, 0.3, 36, -50 }, { 1.35, -0.34, -0.12, 0.3, 36, -50 }, { 1.8 } },
	}, p.hand, id == "Bram" and 1 or 0.1)
end

-- The sword upright beside the face, and down to the side: how officers thank each other.
function own.salute(id, p)
	return finish(id, {
		face = { { 0, "Calm" }, { 0.75, Cheers.smile(id) } }, cues = { { 0.34, burst = "star", count = 1, size = 0.24, at = "Weapon", along = 1 } },
		hips = { { 0.34, 0, 0, 0, 10 * p.way, -2 }, { 0.85, 0, 0, 0, 10 * p.way, -2 }, { 1.05, 0, -0.08, 0, 16 * p.way, 3 }, { 1.8 } }, chest = { { 0.34, 6 * p.way, -5 }, { 0.85, 6 * p.way, -5 }, { 1.05, 12 * p.way, 3 }, { 1.8 } },
		head = { { 0.34, p.look, -3 }, { 0.85, p.look, -3 }, { 1.08, p.look, 7 }, { 1.4, p.look, -3 }, { 1.8, p.look } },
		right = { { 0.34, 0.34, -0.3, 0.36, 30 }, { 0.85, 0.34, -0.3, 0.36, 30 }, { 1.08, 0.56, -0.56, 0.4, 12 }, { 1.4, 0.5, -0.62, 0.34, 12 }, { 1.8 } }, -- its guard stays beside her chin
		blade = { { 0.34, 0.3, 0.95, 0.04 }, { 0.85, 0.3, 0.95, 0.04 }, { 1.08, 0.6, -0.62, 0.5 }, { 1.4, 0.5, -0.74, 0.44 }, { 1.8 } },
	})
end

-- No more than a nod: from him that is a lot.
function own.nod(id, p)
	return finish(id, {
		face = Cheers.smile(id), chest = { { 0.3, 6 * p.way, -3 }, { 0.6, 6 * p.way, 4 }, { 0.9, 6 * p.way, -4 }, { 1.4 } },
		head = { { 0.28, p.look, -4, 3 * p.way }, { 0.56, p.look, 13, 2 * p.way }, { 0.82, p.look, -5, 4 * p.way }, { 1.4, p.look } },
	})
end

local CHEERS = { Mira = own.clap, Orion = own.heart, Celeste = own.heart, Bram = own.heart, Sable = own.nod, Astra = own.salute }
function Cheers.cheer(id, p)
	local how = CHEERS[id] or own.pump
	return how(id, p), how == own.clap
end

---- After a guardian

-- All of them raise what they fight with at the same moment.
function Cheers.raise(id)
	local acts = Acts.of(id)
	if acts.idle.orb then return acts.victory end -- his star is over both hands then
	local hand, shield = acts.idle.blade and "right" or "left", id == "Bram"
	local top = shield and { 0.56, 0.8, 0.02, 8 } or { 0.24, 0.9, 0.16, 8 } -- a shield goes beside his head, and shows its front to that side
	return finish(id, {
		face = { { 0, "Stern" }, { 0.34, "Shout" }, { 0.9, Cheers.laugh(id) }, { 1.9, Cheers.smile(id) } },
		hips = { { 0.2, 0, -0.6, 0, 10, 12 }, { 0.44, 0, 0, 0, 0, -5 }, { 0.7, 0, -0.08, 0, 2, -3 }, { 1.7, 0, -0.05, 0, 2, -3 } }, chest = { { 0.2, 8, 12 }, { 0.44, -4, -14 }, { 0.7, -2, -9 }, { 1.7, -2, -8 } }, head = { { 0.2, 0, 10 }, { 0.44, 0, -18 }, { 0.9, 0, -10 }, { 1.7, 0, -6 } },
		[hand] = { { 0.2, 0.4, -0.5, 0.35, 28 }, { 0.44, top[1] - 0.04, top[2] + 0.05, top[3] - 0.04, 6 }, { 0.7, table.unpack(top) }, { 1.7, table.unpack(top) } },
		blade = hand == "right" and { { 0.2, 0.2, 0.7, 0.6 }, { 0.44, 0.06, 1, 0 }, { 1.7, 0.1, 0.99, 0.04 } } or nil,
		guard = shield and { { 0.2, -0.7, 0, 0.7 }, { 0.44, -0.97, 0.08, 0.24 }, { 1.7, -0.97, 0.08, 0.24 } } or nil, stuck = shield and { { 0, 0 }, { 1.7, 0 } } or nil,
		[hand == "right" and "left" or "right"] = { { 0.2, 0.3, -0.6, 0.3, 26 }, { 0.5, table.unpack(HIP) }, { 1.7, table.unpack(HIP) } },
	})
end

---- The last word

-- What whoever struck last does then: look is where the camera is.
local WORDS = {
	Kai = function(p) -- two fingers at his brow, and off to whoever is watching: straight ahead, because a friend stands behind this hand
		return {
			face = { { 0, "Grin" }, { 0.4, "Wink" }, { 1, "Grin" } }, hips = { { 0.3, 0.1, -0.1, 0, 14, -2, 5 }, { 0.6, 0.1, -0.16, 0, 10, 1, 5 }, { 1.7 } }, chest = { { 0.3, -8, -3, -5 }, { 0.6, -14, 2, -5 }, { 1.7 } },
			head = { { 0.3, p.look, 0, 7 }, { 0.62, p.look, 5, 8 }, { 1, p.look, -3, 7 }, { 1.7, p.look, -2, 5 } }, left = { { 0.3, -0.04, 0.58, 0.3, 44, 20 }, { 0.48, -0.06, 0.58, 0.3, 44, 20 }, { 0.62, 0.06, 0.5, 0.78, 20, 40 }, { 0.95, 0.06, 0.42, 0.78, 20, 40 }, { 1.5 } },
		}, 2
	end,
	Juno = function(p) -- you, too
		return {
			face = { { 0, "Wink" }, { 0.95, "Grin" } }, hips = { { 0.2, 0, -0.34, 0, 4, 5 }, { 0.42, 0, 0, 0.06, 16, -2, -4 }, { 1.1, 0, -0.06, 0.04, 16, -1, -4 }, { 1.7 } }, chest = { { 0.2, -6, 6 }, { 0.42, 14, -3, 4 }, { 1.1, 14, -3, 4 }, { 1.7 } },
			head = { { 0.2, p.look, 6 }, { 0.42, p.look, -2, 9 }, { 1.7, p.look, 0, 8 } }, left = { { 0.2, 0.3, -0.3, 0.1, 40 }, { 0.42, 0.5, -0.06, 0.8, 8 }, { 1.1, 0.5, -0.08, 0.78, 8 }, { 1.7 } },
		}, 2
	end,
	Tolly = function(p) -- a fist for the sky
		return {
			face = { { 0, "Laugh" }, { 1.2, "Grin" } }, hips = { { 0.2, 0, -0.5, 0, 6, 9 }, { 0.44, 0, 0, 0, 2, -6 }, { 1, 0.04, -0.08, 0, 4, -3, 3 }, { 1.7 } }, chest = { { 0.2, 0, 10 }, { 0.44, 0, -13 }, { 1, 0, -8, -4 }, { 1.7 } },
			head = { { 0.2, p.look, 6 }, { 0.44, p.look, -12 }, { 1, p.look, -6, -6 }, { 1.7, p.look, -2, -5 } }, left = { { 0.2, 0.42, -0.5, 0.3, 32 }, { 0.44, 0.24, 0.94, 0.1, 6 }, { 1, 0.28, 0.86, 0.16, 8 }, { 1.7 } },
		}, 1
	end,
	Bram = function(p) -- the fist on his heart, as the guards of his kingdom did
		return {
			face = "Happy", cues = { { 0.42, sound = "ice.tap", volume = 0.8 } }, hips = { { 0.3, 0, -0.16, 0, 10, 0 }, { 0.8, 0, -0.18, 0, 10, 4 }, { 1.2, 0, -0.12, 0, 10, -1 }, { 1.9 } }, chest = { { 0.3, -4, -5 }, { 0.8, -4, 6 }, { 1.2, -4, -3 }, { 1.9 } },
			head = { { 0.3, p.look, -4 }, { 0.8, p.look, 13 }, { 1.2, p.look, -3 }, { 1.9, p.look } }, right = { { 0.26, 0.2, -0.2, 0.5, 40, -30 }, { 0.42, -0.34, -0.12, 0.3, 36, -50 }, { 1.4, -0.34, -0.12, 0.3, 36, -50 }, { 1.9 } },
		}, 1
	end,
	Astra = function(p) -- a commander who is content
		return {
			face = "Happy", hips = { { 0.4, 0, 0, 0, 12, -2 }, { 1.4, 0, 0, 0, 12, -2 }, { 1.9 } }, chest = { { 0.4, -4, -6 }, { 0.8, -4, 1 }, { 1.2, -4, -5 }, { 1.9 } },
			head = { { 0.36, p.look, -5 }, { 0.8, p.look, 10 }, { 1.15, p.look, -5, 3 }, { 1.9, p.look, -2, 3 } }, left = { { 0.42, -0.34, -0.16, 0.3, 34, -50 }, { 1.4, -0.34, -0.16, 0.3, 34, -50 }, { 1.9 } },
		}, 0.1
	end,
	Sable = function(p) -- waves them off: next
		return {
			face = { { 0, "Smirk" }, { 0.7, "Closed" }, { 1.05, "Smirk" } }, hips = { { 0.4, 0, -0.06, 0, 26, -1 }, { 1.7 } }, chest = { { 0.4, 4, -4 }, { 1.7 } },
			head = { { 0.36, p.look, -3, 4 }, { 0.75, p.look * 0.6, 8, 6 }, { 1.1, p.look, -2, 5 }, { 1.7, p.look, 0, 3 } }, left = { { 0.28, 0.1, 0.1, 0.56, 34, 0, 30 }, { 0.5, 0.46, 0.2, 0.62, 20, 0, -40 }, { 0.9, 0.46, 0.14, 0.62, 20, 0, -40 }, { 1.7 } },
		}, 0.1
	end,
	Mira = function(p) -- a small wave
		return {
			face = "Happy", hips = { { 0.3, 0.06, -0.06, 0, 4, -1, 4 }, { 1.4, 0.06, -0.06, 0, 4, -1, 4 }, { 1.8 } }, chest = { { 0.3, 0, -4, -4 }, { 1.4, 0, -4, -4 }, { 1.8 } }, head = { { 0.3, p.look, 0, 9 }, { 1.2, p.look, 3, 11 }, { 1.8, p.look, 0, 7 } },
			left = { { 0.3, 0.44, 0.2, 0.4, 24, 90, 0, -18 }, { 0.5, 0.44, 0.2, 0.4, 24, 90, 0, 18 }, { 0.7, 0.44, 0.2, 0.4, 24, 90, 0, -18 }, { 0.9, 0.44, 0.2, 0.4, 24, 90, 0, 18 }, { 1.1, 0.44, 0.2, 0.4, 24, 90, 0, -14 }, { 1.8 } },
		}, 0
	end,
	Orion = function(p) -- his open hand: this sky is yours, too
		return {
			face = "Happy", hips = { { 0.5, 0, 0, 0, -4, -2 }, { 1.5, 0, 0, 0, -4, -2 }, { 2 } }, chest = { { 0.5, -4, -5 }, { 1, -4, 2 }, { 1.5, -4, -4 }, { 2 } },
			head = { { 0.4, p.look, -4 }, { 0.95, p.look, 9 }, { 1.4, p.look, -2, -3 }, { 2, p.look, 0, -3 } }, right = { { 0.3, 0.1, -0.3, 0.4, 24, 40 }, { 0.62, 0.42, -0.08, 0.68, 12, 90, -16 }, { 1.5, 0.42, -0.1, 0.68, 12, 90, -16 }, { 2 } },
		}, 0
	end,
	Celeste = function(p) -- a hand on her heart, for a moon that shines once more. She leans away from whoever stands behind her free hand
		return {
			face = { { 0, "Happy" }, { 0.5, "Closed" }, { 1.05, "Open" } }, hips = { { 0.4, -0.06, -0.1, 0, 20, 0, -3 }, { 0.8, -0.06, -0.14, 0, 20, 4, -3 }, { 1.3, -0.06, -0.08, 0, 20, -1, -3 }, { 2 } }, chest = { { 0.4, -10, -2, 3 }, { 0.8, -10, 6, 3 }, { 1.3, -10, -3, 3 }, { 2 } },
			head = { { 0.36, p.look, 0, -3 }, { 0.8, p.look, 15, -3 }, { 1.25, p.look, -3, -5 }, { 2, p.look, 0, -4 } }, right = { { 0.42, -0.34, -0.16, 0.3, 34, -50 }, { 1.45, -0.34, -0.16, 0.3, 34, -50 }, { 2 } },
		}, 0.1
	end,
}
function Cheers.word(id, p)
	local act, fist = WORDS[id](p)
	return finish(id, act, p.hand, fist)
end

-- And what they say. The last one of each is for a guardian.
Cheers.LINES = {
	Kai = { "One spark was enough!", "I know every stone out here.", "Did you see that? We really did it!" },
	Mira = { "The fountain heard us.", "Is everyone all right? Good.", "Look up. Our wish is up there." },
	Bram = { "The wall held.", "Nobody left behind. Good.", "Write it down: we held." },
	Juno = { "Delivered! Please sign here.", "Right on time!", "Biggest delivery of my life!" },
	Sable = { "Over already?", "You blinked.", "Finally. A worthy one." },
	Tolly = { "Did the sky hear that?", "Once more, from the top!", "Now that was a finale!" },
	Astra = { "The dawn is ours.", "Well fought, all of you.", "My fleet would have been proud." },
	Orion = { "The stars approve.", "Rise. You have earned it.", "They shine for you tonight." },
	Celeste = { "One more light stays on.", "The moon was watching.", "Nobody sits in the dark tonight." },
}

return Cheers
