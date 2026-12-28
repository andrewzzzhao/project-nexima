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
  blade               { right, up, front }                      where a weapon in the right hand points, seen from the hero.
      The hand turns for that, whatever roll, bend and side say. It can be of any length
  grab                { share, studs, turned }                  with 1 the left hand holds the weapon too, so many studs from
      the right one towards its tip. turned = 1: with its thumb towards the other end. { seconds, 0 } lets go
  guard               { right, up, front }                      where a shield on the left arm faces
  weapon              { aim, spin }                             for bows: from carried (0) to aimed (1), and a twirl
  orb                 { right, up, front, turn }                where a weapon that floats is, seen from the left hand

Distances are in studs for a hero whose hips are 2.9 studs above the ground. Angles are in degrees: to the right, forwards.
hit, to: when the blow lands and when the act is over. settle: how fast the other channels go back to standing. sway: how
much the hero moves about in a pose, like breathing: 1 is as much as while standing. fists = { left, right }: how far the
hands are closed, from 0 to 1. face, aim, draw, pull, shine: see Hero:play in CharacterModels.
cues: what else happens, in the order of time: { seconds, sound =, pitch =, volume = } plays a sound of Audio, and
{ seconds, burst =, count =, size =, color =, at =, up =, front = } is an Effects.burst some studs above and in front of a
body part, or of the ground without at. star = size is a star that twinkles there until the next act. every = seconds repeats
a cue for as long as the act goes on: some are held until the player decides. stroke = "arc" is the light behind a blade (see
Strokes.arc): right, up, front, turn and lean say where the middle of the swing is and where the blow goes, seen from the
hero, reach is how far it gets, and roll where the blade comes from. Whoever has strokes doesn't get the usual streaks behind
the weapon; strokes = true says so for acts whose light is drawn in HeroMoves.

The modules in here are the heroes. Each returns a table of acts. These names have a meaning:
  idle        the pose they stand in. fidgets: the names of acts that they play now and then while they stand
  turn        how they step up when it is their turn, from a few studs behind the place
  skillReady, specialReady   what they hold while the player looks at what a move would do
  dash, back  on the way to an enemy, and the leap back home
  hurt, fall, victory
  boost       when something does them good
  basic, skill, special   the moves themselves, and other names for more parts of them (see HeroMoves)
Other acts are for the moves in Data.Characters and for scenes. For names that a hero doesn't have, everyone's acts below are
used. An act with like = "dash" is everyone's dash, except for what it says itself.
]]
local Acts = {}

-- Arms hanging down, for whatever a pose doesn't mention.
Acts.still = {
	body = { 0, 0, 0, 0, 0, 0, 0 }, hips = { 0, 0, 0, 0, 0, 0, 0 }, chest = { 0, 0, 0, 0 }, head = { 0, 0, 0, 0 },
	left = { 0, 0.2, -0.95, 0.08, 0, 0, 0, 0 }, right = { 0, 0.2, -0.95, 0.08, 0, 0, 0, 0 },
	leftFoot = { 0, 0, 0, 0, 0, 0 }, rightFoot = { 0, 0, 0, 0, 0, 0 }, weapon = { 0, 0, 0 },
	blade = { 0, 0, 0, 0 }, grab = { 0, 0, 0, 0 }, guard = { 0, 0, 0, 0 }, orb = { 0, 0, 1.1, 0, 0 },
}
Acts.zero = {} -- no speed at all, for every channel
for channel, row in Acts.still do Acts.zero[channel] = table.create(#row - 1, 0) end

-- The same pose at another time.
function Acts.at(row, seconds)
	local copy = table.clone(row)
	copy[1] = seconds
	return copy
end

-- For heroes who have none of their own.
local everyone = {}
local DUST = Color3.fromRGB(214, 204, 240)
everyone.idle = {
	hips = { { 0, 0.08, -0.1, 0, 16, 1, 3 } }, chest = { { 0, -8, 0, -4 } }, head = { { 0, -4, 0, -2 } },
	left = { { 0, 0.3, -0.86, 0.12, 10 } }, right = { { 0, 0.34, -0.8, 0.12, 10 } },
	leftFoot = { { 0, 0, 0, 0.42, -4 } }, rightFoot = { { 0, 0.16, 0, -0.26, 34 } },
}
everyone.skillReady = {
	to = 0.6, shine = 2.5, sway = 0.5,
	hips = { { 0.45, 0, -0.42, -0.05, 34, 9 } }, chest = { { 0.45, 8, 4 } }, head = { { 0.45, -2, 2 } },
	left = { { 0.45, 0.12, -0.1, 0.7, 14, 0, -30 } }, right = { { 0.45, 0.5, -0.6, -0.35, 20 } },
	leftFoot = { { 0.2, 0, 0.14, 0.4, 0, 10 }, { 0.38, 0, 0, 0.75, -2 } }, rightFoot = { { 0.4, 0.3, 0, -0.5, 52 } },
}
everyone.specialReady = {
	to = 0.7, shine = 2.5, sway = 0.5,
	hips = { { 0.5, 0.04, -0.1, 0, 10, 2, 2 } }, chest = { { 0.5, -4, 6 } }, head = { { 0.5, -2, 18, -3 } },
	left = { { 0.5, -0.28, -0.3, 0.32, 20, -90, 10 } }, right = { { 0.5, 0.32, -0.85, 0.05, 10 } },
	leftFoot = { { 0.4, 0, 0, 0.35, -4 } }, rightFoot = { { 0.4, 0.15, 0, -0.2, 30 } },
}

everyone.turn = {
	to = 0.9, cues = { { 0.42, burst = "puff", color = DUST, count = 3, size = 0.3, up = 0.2 } },
	body = { { 0, 0, 0, -3, 0, 6 }, { 0.42 }, { 0.9 } }, hips = { { 0, 0, -0.2, 0, 10, 8 }, { 0.44, 0, -0.4, 0, 18, 6 }, { 0.9 } }, chest = { { 0, 0, 4 }, { 0.9 } }, head = { { 0, 0, -2 }, { 0.9 } },
	grab = { { 0, 0 }, { 0.5, 0 }, { 0.9 } }, left = { { 0, 0.3, -0.7, 0.4 }, { 0.22, 0.3, -0.8, -0.3 }, { 0.9 } }, right = { { 0, 0.4, -0.7, -0.3, 10 }, { 0.22, 0.4, -0.7, 0.3, 10 }, { 0.9 } },
	leftFoot = { { 0, 0, 0.1, -0.5, 0, 40 }, { 0.2, 0, 0.1, 0.9, 0, -8 }, { 0.42, 0, 0, 0.5 }, { 0.9 } }, rightFoot = { { 0, 0, 0.05, 0.8 }, { 0.22, 0.05, 0.3, -0.4, 10, 50 }, { 0.42, 0.1, 0.1, 0 }, { 0.54, 0.16, 0, -0.26, 34 }, { 0.9 } },
}
-- One long bound: close to the ground, and everything streams behind
everyone.dash = {
	to = 0.6, cues = { { 0.08, burst = "puff", color = DUST, count = 4, size = 0.4, up = 0.2 } },
	body = { { 0.07, 0, 0, 0, 0, 6 }, { 0.2, 0, 0.35, 0, 0, 24 }, { 0.5, 0, 0.25, 0, 0, 20 } },
	hips = { { 0.07, 0, -0.55, 0, 24, 14 }, { 0.22, 0, -0.05, 0, 18, 12 } }, chest = { { 0.07, 8, 10 }, { 0.24, 16, 2 } }, head = { { 0.07, 0, 0 }, { 0.24, 0, -10 } },
	grab = { { 0.16, 0 } }, left = { { 0.12, 0.35, -0.6, 0.4, 10 }, { 0.24, 0.45, -0.45, -0.6, 10 } }, right = { { 0.11, 0.4, -0.7, -0.2, 20 }, { 0.24, 0.45, -0.5, -0.6, 20 } }, blade = { { 0.11, 0.3, -0.1, -0.9 }, { 0.24, 0.25, -0.05, -0.97 } },
	leftFoot = { { 0.07, 0, 0, 0.6, 0, 4 }, { 0.2, 0, 1.15, 1.05, 0, 10 }, { 0.5, 0, 0.95, 1.3, 0, 4 } }, rightFoot = { { 0.07, 0.1, 0, -0.6, 20, 40 }, { 0.2, 0.05, 0.55, -1.6, 10, 78 }, { 0.5, 0.05, 0.6, -1.7, 10, 84 } },
}
-- A leap backwards: knees up, eyes on them, and a soft landing
everyone.back = {
	to = 0.85, cues = { { 0.44, burst = "puff", color = DUST, count = 4, size = 0.35, up = 0.2 } },
	body = { { 0.06, 0, 0, 0, 0, 0 }, { 0.22, 0, 0, 0, 0, 12 }, { 0.44 }, { 0.85 } },
	hips = { { 0.06, 0, -0.55, 0, 14, 12 }, { 0.2, 0, 0, 0, 10, 8 }, { 0.42, 0, -0.2, 0, 14, 6 }, { 0.54, 0, -0.75, 0, 20, 15 }, { 0.85 } }, chest = { { 0.06, 0, 8 }, { 0.24, 0, 8 }, { 0.54, 0, 8 }, { 0.85 } }, head = { { 0.1, 0, 2 }, { 0.54, 0, -4 }, { 0.85 } },
	grab = { { 0.17, 0 }, { 0.5, 0 }, { 0.85 } }, left = { { 0.08, 0.3, -0.7, 0.3 }, { 0.24, 0.75, 0.1, 0.35, 10 }, { 0.5, 0.6, -0.5, 0.3, 14 }, { 0.85 } }, right = { { 0.1, 0.5, -0.6, 0.1, 14 }, { 0.26, 0.7, -0.1, 0.1, 14 }, { 0.52, 0.55, -0.6, 0.1, 14 }, { 0.85 } },
	leftFoot = { { 0.06, 0, 0, 0.5 }, { 0.22, 0, 0.8, 0.55, 0, 24 }, { 0.36, 0, 0.35, 0.6, 0, 26 }, { 0.44, 0, 0, 0.6 }, { 0.85 } }, rightFoot = { { 0.06, 0.1, 0, -0.3, 20 }, { 0.22, 0.1, 0.55, -0.35, 14, 40 }, { 0.36, 0.16, 0.2, -0.5, 24, 44 }, { 0.44, 0.2, 0, -0.55, 34, 16 }, { 0.85 } },
}
-- Something does them good: they breathe in and stand taller
everyone.boost = {
	to = 0.95, shine = 2.5,
	body = { { 0.16 }, { 0.32, 0, 0.3 }, { 0.46 }, { 0.95 } }, hips = { { 0.15, 0, -0.36, 0, 6, 6 }, { 0.34, 0, 0, 0, 4, -5 }, { 0.48, 0, -0.2, 0, 6, 0 }, { 0.95 } },
	chest = { { 0.15, 0, 8 }, { 0.36, 0, -13 }, { 0.6, 0, -8 }, { 0.95 } }, head = { { 0.15, 0, 10 }, { 0.38, 0, -10 }, { 0.62, 0, -7 }, { 0.95 } },
}
everyone.hurt = {
	to = 0.8, face = "Closed", settle = 0.4,
	hips = { { 0.07, 0, -0.28, -0.35, 4, -10, 4 }, { 0.28, 0, -0.34, -0.42, 8, -5, 3 }, { 0.8 } }, chest = { { 0.07, 14, -14, -8 }, { 0.28, 8, 8, -5 }, { 0.8 } }, head = { { 0.07, 14, 6, 10 }, { 0.28, 12, 18, 6 }, { 0.8 } },
	grab = { { 0.18, 0 }, { 0.4, 0 }, { 0.8 } }, left = { { 0.11, 0.6, -0.2, 0.45, 24 }, { 0.32, 0.3, -0.3, 0.5, 30, -30 }, { 0.8 } }, right = { { 0.11, 0.6, -0.4, 0.2, 24 }, { 0.32, 0.45, -0.5, 0.25, 24 }, { 0.8 } },
	rightFoot = { { 0.12, 0.26, 0.16, -0.75, 34, 20 }, { 0.2, 0.28, 0, -0.9, 40 }, { 0.55, 0.28, 0, -0.9, 40 }, { 0.68, 0.22, 0.12, -0.5, 36, 14 }, { 0.8 } },
}
-- Down on one knee, the weapon in the ground
everyone.fall = {
	to = 0.95, face = "Closed", cues = { { 0.5, burst = "puff", color = DUST, count = 6, size = 0.35, up = 0.2 } },
	hips = { { 0.12, 0, -0.35, -0.25, 8, -6 }, { 0.5, 0, -1.65, -0.1, 14, 14 }, { 0.62, 0, -1.55, -0.08, 14, 12 }, { 0.95, 0, -1.66, -0.08, 14, 18, 3 } }, chest = { { 0.12, 6, -12 }, { 0.5, -4, 14 }, { 0.95, -4, 24, 4 } }, head = { { 0.12, 8, 4 }, { 0.5, 0, 26 }, { 0.95, 4, 36, 8 } },
	left = { { 0.14, 0.6, -0.3, 0.2, 20 }, { 0.5, 0.2, -0.8, 0.4, 20 }, { 0.95, 0.05, -0.75, 0.4, 20, -20 } }, right = { { 0.14, 0.6, -0.2, 0.2, 20 }, { 0.5, 0.3, -0.3, 0.7, 24 }, { 0.95, 0.24, -0.42, 0.66, 24 } },
	blade = { { 0.16, 0.2, 0.3, 0.9 }, { 0.5, 0.08, -0.95, 0.25 }, { 0.95, 0.08, -0.95, 0.2 } }, grab = { { 0.2, 0 } }, guard = { { 0.5, -0.3, 0, 1 } },
	leftFoot = { { 0.3, 0, 0, 0.7 } }, rightFoot = { { 0.2, 0.1, 0.1, -0.4, 14, 40 }, { 0.5, 0.1, 0, -0.75, 10, 74 } },
}

-- Fills in what an act leaves out. { seconds } alone is the pose that the hero stands in.
function Acts.fill(act, stance)
	for channel, still in Acts.still do
		for i, key in act[channel] or {} do
			local standing = stance[channel] and stance[channel][1]
			if #key == 1 and channel ~= "body" and standing then
				act[channel][i] = Acts.at(standing, key[1])
			else
				if channel == "grab" and #key == 2 and standing then key[3], key[4] = standing[3], standing[4] end
				for n = #key + 1, #still do key[n] = 0 end
			end
		end
	end
	return act
end

-- Gives an act whatever it doesn't have from another one. Rows are copied: every hero stands in another pose.
local function borrow(act, other)
	for key, value in other do
		if act[key] ~= nil then continue end
		act[key] = Acts.still[key] and {} or value
		for i, row in Acts.still[key] and value or {} do act[key][i] = table.clone(row) end
	end
	return act
end

local function complete(acts)
	for _, act in acts do
		if act.like then borrow(act, everyone[act.like]) end
	end
	for name, act in everyone do
		if not acts[name] then acts[name] = borrow({}, act) end
	end
	Acts.fill(acts.idle, {})
	for name, act in acts do
		if name ~= "idle" then Acts.fill(act, acts.idle) end
		for _, cue in act.cues or {} do act.strokes = act.strokes or cue.stroke ~= nil end
	end
	for _, name in acts.idle.fidgets or {} do acts[name].sway = acts[name].sway or 1 end
	return acts
end

local heroes = {}
for _, module in script:GetChildren() do heroes[module.Name] = complete(require(module)) end

-- All acts of a hero, by their names.
function Acts.of(id)
	heroes[id] = heroes[id] or complete({})
	return heroes[id]
end

return Acts
