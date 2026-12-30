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
  orb                 { right, up, front, turn, less }          where a weapon that floats is, seen from the left hand. less:
      how much smaller than usual it is; with 1 nothing is left of it
  loose               { share, right, up, front, turn }         a weapon in the right hand can stand there by itself: with 1 its
      middle is so far from the spot, it points where blade says, and the hand does what its own numbers say. turn: around itself
  stuck               { share, right, up, front, turn, lean, tilt, hold, along, above }    a shield can stand in the ground by
      itself: with share = 1 its tip is there, seen from the spot, whatever the arm does. hold = 1: the left hand stays on its
      upper rim, so many studs to the right of the middle and above it
  plant               { share, right, front }                   with 1 a staff in the right hand stands on the ground there and slides
      through the hand. For somebody who stands like that, acts that do something with right or blade lift it, unless they say so, too

Distances are in studs for a hero whose hips are 2.9 studs above the ground. Angles are in degrees: to the right, forwards.
hit, to: when the blow lands and when the act is over. settle: how fast the other channels go back to standing. sway: how
much the hero moves about in a pose, like breathing: 1 is as much as while standing. After a blow without it they ease out of
their pose by themselves. next: the name of an act that follows, instead of standing, and is held until something else happens.
beat = seconds: with a sway, knees and head go along with a beat. fists = { left, right }: how far
the hands are closed, from 0 to 1, or 2 for one that points with a finger. With wave = { left, right } in it, their fingers close
so much further one after the other, all the time. face, aim, draw, pull, shine:
see Hero:play in CharacterModels. hover = true: an arrow of light floats over an archer's open right hand.
stands = { right, up, front }: the weapon in the right hand stands on the ground, and the fist stays at this place, however the
body moves.
cues: what else happens, in the order of time: { seconds, sound =, pitch =, volume = } plays a sound of Audio, and
{ seconds, burst =, count =, size =, color =, nearer =, at =, up =, front = } is an Effects.burst some studs above and in
front of a body part, or of the ground without at. With at = "Weapon", along says where on it: 0 is its end in the hand, 1 is
its tip. ripple = size is a ring that runs over the ground below. star = size is a star that twinkles there until the next act.
flies = size is one that flies off its tip in a bow (arc = its height) and is gone after seconds = at to = { right, up, front }, seen
from the hero, while one of the size spins = turns where it was. gem = size is a golden one that floats so many studs (up =)
above the middle between both hands and shines on them until then.
{ seconds, burn =, size =, rate =, at =, up =, nearer =, till = } is a kind of burst that goes on, so many pieces in a second,
until the next act or till =: the whole weapon burns, with blade = true only its steel (blade = 0.3: from there to the tip), or
a hand. { seconds, petal =, at =, up =, from =, till = } is a petal that sails down within so many seconds and lies on a hand, or
with at = "Weapon" on the upper end of a bow, until the next act or till =. from is a Vector3 from there to where it appears, seen
from the hero. { seconds, fists = { left, right } } closes or opens the hands. every = seconds repeats a cue until till =, or for as
long as the act goes on: some are held until the player decides. stroke = "arc" is the light behind a blade (see
Strokes.arc): right, up, front, turn and lean say where the middle of the swing is and where the blow goes, seen from the
hero, reach is how far it gets, and roll where the blade comes from. Whoever has strokes doesn't get the usual streaks behind
the weapon; strokes = true says so for acts whose light is drawn in HeroMoves.

The modules in here are the heroes. Each returns a table of acts. These names have a meaning:
  idle        the pose they stand in. fidgets: the names of acts that they play now and then while they stand, in any order, or
              with inOrder = true one after the other. often: the seconds between two of these, else 4 to 10, and 2.6 to 5
              while it is their turn (or busy; with less than 0 they are still on their way back to standing): then the first
              one comes almost at once, and first: which one that is, or { which ones take turns }. turned: channels that are different in their
              turn, so that one sees their face while they wait. turns: { acts that they
              play one after the other while it is their turn, after = the seconds between them }, for those that are made for
              the view over the shoulder. breath: how many seconds they take for one, 3.3 if it isn't there. restless: how much they shift
              their weight and look around, 1 is usual. fond: where they like to look, { turn, lean } of the head. aside: how
              many studs to their left the camera leaves room for in their turn, else 1.7. rim: light along the edges of
              somebody in black. room: how many studs further to their left the others stand while they are ready for a move
              that is for the team, for whoever holds something long to that side. color is that of the line around them, and lamps, { right, up, front, brightness, range },
              go along with them and only shine at them
  turn        how they step up when it is their turn, from a few studs behind the place. falls: so many seconds of it are left
              out for those who are still in the air from their leap home. stepUp: the same for heroes who do more than that in
              a battle, where one has time to watch
  skillReady, specialReady   what they hold while the player looks at what a move would do. skillReadyLeft: the same with the others
              on their left. offers = true: for a move that helps one of the team, whom they look at then; the camera shows both.
              atOnce = true: when the picture changes to the team, they are in the first pose of it already
  run         how they carry their things on the way to an enemy. Strides adds the rest: the legs, and the hands it leaves out.
              A move can have its own one: run = { … } in its act
  back        the leap back home
  hurt, stagger, fall, victory   stagger is what a heavy blow does
  finish      after the blow that ends a battle (see Moves.linger): their weapon sinks. They have turned away from the
              enemies, and whoever looks on stands before them, a little to their right
  proud       how they stand there after a win, for those whose weapon is in somebody's way when they stand as usual
  boost       when something does them good
  catch       when something flies to them: it is in their hand after 0.34 seconds
  startleLeft, startleRight   when somebody beside them is hit
  gale        when a gust that helps them goes through the team
  touch, touchRight   a hand on what protects them. The one that is free: whoever has a left catch uses the left one
  thanksLeft, thanksRight   something does them good, and they nod to whoever it came from
  jolt        when lightning goes through them that does them good. grip, raise, tingle: what some of them do with it then
  makeWay     when something runs over the ground right before their feet: half a step back, and they look down at it
  basic, skill, special   the moves themselves, and other names for more parts of them (see HeroMoves)
Other acts are for the moves in Data.Characters and for scenes. For names that a hero doesn't have, everyone's acts below are
used. An act with like = "back" is everyone's back, except for what it says itself.
]]
local Acts = {}

-- Arms hanging down, for whatever a pose doesn't mention.
Acts.still = {
	body = { 0, 0, 0, 0, 0, 0, 0 }, hips = { 0, 0, 0, 0, 0, 0, 0 }, chest = { 0, 0, 0, 0 }, head = { 0, 0, 0, 0 },
	left = { 0, 0.2, -0.95, 0.08, 0, 0, 0, 0 }, right = { 0, 0.2, -0.95, 0.08, 0, 0, 0, 0 },
	leftFoot = { 0, 0, 0, 0, 0, 0 }, rightFoot = { 0, 0, 0, 0, 0, 0 }, weapon = { 0, 0, 0 },
	blade = { 0, 0, 0, 0 }, grab = { 0, 0, 0, 0 }, guard = { 0, 0, 0, 0 }, orb = { 0, 0, 1.1, 0, 0, 0 }, loose = { 0, 0, 0, 0, 0, 0 },
	stuck = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, plant = { 0, 0, 0, 0 },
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
	to = 0.6, shine = 2.5, sway = 0.8,
	hips = { { 0.45, 0, -0.42, -0.05, 34, 9 } }, chest = { { 0.45, 8, 4 } }, head = { { 0.45, -2, 2 } },
	left = { { 0.45, 0.12, -0.1, 0.7, 14, 0, -30 } }, right = { { 0.45, 0.5, -0.6, -0.35, 20 } },
	leftFoot = { { 0.2, 0, 0.14, 0.4, 0, 10 }, { 0.38, 0, 0, 0.75, -2 } }, rightFoot = { { 0.4, 0.3, 0, -0.5, 52 } },
}
everyone.specialReady = {
	to = 0.7, shine = 2.5, sway = 0.8,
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
-- The weapon trails behind, and the other arm swings
everyone.run = { to = 0.5, right = { { 0.14, 0.42, -0.5, -0.45, 20 } }, blade = { { 0.14, 0.25, -0.1, -0.96 } } }
-- A leap backwards (see Moves.home): down and off, knees up, then the feet reach for the ground, first the one behind. They
-- slide to a stop, deep in their knees, and straighten up
everyone.back = {
	to = 1.1, cues = { { 0.52, burst = "puff", color = DUST, count = 5, size = 0.4, up = 0.2 }, { 0.58, burst = "puff", color = DUST, count = 3, size = 0.3, up = 0.15 } },
	body = { { 0.07 }, { 0.24, 0, 0, 0, 0, 12 }, { 0.42, 0, 0, 0, 0, 8 }, { 0.54 }, { 1.1 } },
	hips = { { 0.07, 0, -0.6, 0, 14, 14 }, { 0.18, 0, 0.04, 0, 10, 4 }, { 0.42, 0, -0.1, 0, 14, 4 }, { 0.52, 0, -0.3, -0.05, 18, 8 }, { 0.64, 0, -0.9, -0.1, 22, 18 }, { 0.8, 0, -0.62, 0, 20, 12 }, { 1.1 } },
	chest = { { 0.07, 0, 12 }, { 0.2, 0, -4 }, { 0.42, 0, 4 }, { 0.66, 0, 14 }, { 0.84, 0, 6 }, { 1.1 } }, head = { { 0.1, 0, -4 }, { 0.42, 0, 6 }, { 0.66, 0, -8 }, { 1 } },
	grab = { { 0.17, 0 }, { 0.7, 0 }, { 1.1 } }, left = { { 0.08, 0.3, -0.75, -0.2 }, { 0.24, 0.6, 0.1, 0.5, 10 }, { 0.42, 0.85, 0.12, 0.2, 14 }, { 0.62, 0.62, -0.5, 0.3, 18 }, { 0.8, 0.5, -0.6, 0.25, 14 }, { 1.1 } }, right = { { 0.1, 0.5, -0.6, 0.1, 14 }, { 0.28, 0.7, -0.05, 0.1, 14 }, { 0.44, 0.76, -0.05, 0, 14 }, { 0.64, 0.55, -0.62, 0.05, 14 }, { 1.1 } },
	leftFoot = { { 0.09, 0, 0, 0.5, 0, 24 }, { 0.26, 0, 0.8, 0.55, 0, 24 }, { 0.42, 0, 0.42, 0.75, 0, -4 }, { 0.55, 0, 0, 0.7, 0, -4 }, { 0.76, 0, 0, 0.7 }, { 0.98 } }, rightFoot = { { 0.11, 0.1, 0, -0.2, 20, 34 }, { 0.26, 0.1, 0.6, -0.35, 14, 44 }, { 0.42, 0.18, 0.2, -0.5, 24, 30 }, { 0.52, 0.22, 0, -0.6, 34, 22 }, { 0.62, 0.22, 0, -0.6, 34 }, { 0.88, 0.22, 0, -0.6, 34 }, { 1.1 } },
}
-- Something does them good: they breathe in and stand taller
everyone.boost = {
	to = 0.95, face = "Happy", shine = 2.5,
	body = { { 0.16 }, { 0.32, 0, 0.3 }, { 0.46 }, { 0.95 } }, hips = { { 0.15, 0, -0.36, 0, 6, 6 }, { 0.34, 0, 0, 0, 4, -5 }, { 0.48, 0, -0.2, 0, 6, 0 }, { 0.95 } },
	chest = { { 0.15, 0, 8 }, { 0.36, 0, -13 }, { 0.6, 0, -8 }, { 0.95 } }, head = { { 0.15, 0, 10 }, { 0.38, 0, -10 }, { 0.62, 0, -7 }, { 0.95 } },
}
-- A hand goes up, closes and comes to the chest with what was in the air. Two versions, for whoever has only one hand free
local function catch(side)
	local act = {
		to = 1.2, face = { { 0, nil }, { 0.34, "Happy" } }, shine = 2.5, fists = side == "left" and { 0.7, 1 } or { 1, 0.7 },
		hips = { { 0.16, 0, -0.2, 0, 8, 4 }, { 0.34, 0, 0.02, 0, 4, -4 }, { 0.52, 0, -0.18, 0, 8, 3 }, { 0.8, 0, -0.08, 0, 8 }, { 1.2 } },
		chest = { { 0.16, 0, 4 }, { 0.34, 0, -10 }, { 0.52, 0, 4 }, { 0.8, 0, -1 }, { 1.2 } }, head = { { 0.14, 0, -8 }, { 0.32, 0, -14 }, { 0.54, 0, 14, 4 }, { 0.8, 0, 8, 6 }, { 1.2 } },
		[side] = { { 0.18, 0.16, 0.3, 0.5, 20 }, { 0.32, 0.06, 0.66, 0.44, 16 }, { 0.38, 0.06, 0.6, 0.44, 18 }, { 0.56, -0.04, -0.1, 0.48, 30, -20 }, { 0.82, -0.04, -0.14, 0.46, 30, -20 }, { 1.2 } },
	}
	if side == "left" then act.grab = { { 0.1, 0 }, { 0.85, 0 }, { 1.2 } } end
	return act
end
everyone.catch, everyone.catchRight = catch("left"), catch("right")
-- A gust from their left goes through the team: they lean into it, with an arm before their face.
everyone.gale = {
	to = 0.9, settle = 0.4, face = { { 0, "Closed" }, { 0.24, "Smirk" } }, fists = { 0.6, 1 }, cues = { { 0.05, burst = "puff", color = DUST, count = 3, size = 0.35, up = 0.2 } },
	hips = { { 0.1, 0.18, -0.12, 0, -10, 0, 9 }, { 0.26, -0.16, -0.42, 0, -26, 4, -8 }, { 0.6, -0.12, -0.36, 0, -24, 4, -6 }, { 0.9 } }, chest = { { 0.1, 8, -6, 10 }, { 0.28, -10, 6, -8 }, { 0.6, -8, 5, -6 }, { 0.9 } }, head = { { 0.1, 12, 6, 10 }, { 0.3, -16, 4, -6 }, { 0.62, -14, -2, -4 }, { 0.9 } },
	grab = { { 0.12, 0 }, { 0.6, 0 }, { 0.9 } }, left = { { 0.12, 0.3, 0.1, 0.5, 40, -30 }, { 0.26, 0.2, 0.34, 0.56, 50, -30 }, { 0.6, 0.2, 0.24, 0.56, 46, -30 }, { 0.9 } }, right = { { 0.14, 0.7, -0.4, 0, 20 }, { 0.3, 0.66, -0.56, -0.3, 20 }, { 0.6, 0.6, -0.6, -0.2, 20 }, { 0.9 } },
	leftFoot = { { 0.12, -0.1, 0.12, 0.2, -30, 10 }, { 0.22, -0.45, 0, 0.2, -40 }, { 0.62, -0.45, 0, 0.2, -40 }, { 0.76, -0.2, 0.12, 0.2, -20, 14 }, { 0.9 } }, rightFoot = { { 0.22, 0.35, 0, -0.1, 30, 12 }, { 0.62, 0.35, 0, -0.1, 30, 10 }, { 0.9 } },
}
-- Looks up at something wonderful, and holds out a hand for it.
local function gaze(side)
	return {
		to = 2, sway = 0.6, face = { { 0, "Calm" }, { 0.5, "Happy" } }, fists = side == "left" and { 0, 1 } or { 1, 0 },
		hips = { { 0.35, 0, -0.04, 0, 8, -2 }, { 2, 0, -0.04, 0, 8, -2 } }, chest = { { 0.35, -4, -9 }, { 2, -4, -8 } }, head = { { 0.32, -2, -22 }, { 2, -2, -19 } },
		[side] = { { 0.4, 0.4, -0.2, 0.62, 28, 80, 10 }, { 2, 0.4, -0.24, 0.62, 28, 80, 10 } }, grab = side == "left" and { { 0.12, 0 } } or nil,
	}
end
everyone.gaze, everyone.gazeRight = gaze("left"), gaze("right")
-- Lays a hand on what has come to stand beside them, and nods to whoever sent it.
local function touch(side)
	local way = side == "left" and -1 or 1
	return {
		to = 1.5, settle = 0.4, face = { { 0, nil }, { 0.3, "Happy" } }, fists = side == "left" and { 0.1, 1 } or { 1, 0.1 }, grab = side == "left" and { { 0.12, 0 }, { 1.1, 0 }, { 1.5 } } or nil,
		hips = { { 0.24, 0.1 * way, -0.14, 0, 12 * way, 2, 3 * way }, { 1, 0.1 * way, -0.1, 0, 12 * way, 0, 3 * way }, { 1.5 } }, chest = { { 0.24, 8 * way, 2 }, { 1, 8 * way, -4 }, { 1.5 } },
		head = { { 0.2, 30 * way, 4, 5 * way }, { 0.6, 26 * way, 0, 6 * way }, { 0.78, 10 * way, 10 }, { 0.94, 6 * way, -4 }, { 1.5 } },
		[side] = { { 0.28, 0.42, 0, 0.72, 22, 0, -46 }, { 1, 0.42, -0.03, 0.72, 22, 0, -46 }, { 1.5 } },
	}
end
everyone.touch, everyone.touchRight = touch("left"), touch("right")
-- They feel that something does them good, and nod to whoever sent it. way: 1 if that one stands to their right, or -1
local function thanks(way)
	return {
		to = 1.7, settle = 0.4, shine = 2.5, face = { { 0, "Closed" }, { 0.42, "Happy" } },
		hips = { { 0.16, 0, -0.28, 0, 4, 5 }, { 0.4, 0, 0, 0, 4, -4 }, { 0.62, 0, -0.08, 0, 10 * way }, { 1.3, 0, -0.08, 0, 10 * way }, { 1.7 } }, chest = { { 0.16, 0, 8 }, { 0.4, 0, -12 }, { 0.62, 12 * way, -2 }, { 1.3, 12 * way, -2 }, { 1.7 } },
		head = { { 0.16, 0, 10 }, { 0.38, 0, -14 }, { 0.58, 46 * way, -3, 4 * way }, { 0.74, 46 * way, 14, 4 * way }, { 0.94, 44 * way, -4, 4 * way }, { 1.3, 42 * way, -2, 4 * way }, { 1.7 } },
	}
end
everyone.thanksLeft, everyone.thanksRight = thanks(-1), thanks(1)
-- They look round what protects them, to whoever has sent it, and put their thumb up. way: as before, side: of the hand without a weapon
local function thumb(way, side)
	local high = (side == "left") == (way < 0) and 0.42 or 0.14 -- over the edge of the shield, if it is the hand behind it
	return {
		to = 1.7, settle = 0.4, shine = 2, face = { { 0, nil }, { 0.16, "Happy" } }, fists = side == "left" and { 3, 1 } or { 1, 3 },
		hips = { { 0.2, 0, -0.06, 0, 8 * way, 2, 4 * way }, { 1.3, 0, -0.04, 0, 8 * way, 0, 4 * way }, { 1.7 } }, chest = { { 0.22, 8 * way, 4, 5 * way }, { 0.44, 8 * way, -5, 5 * way }, { 1.3, 8 * way, -4, 5 * way }, { 1.7 } },
		head = { { 0.2, 28 * way, 0, 6 * way }, { 0.4, 26 * way, 7, 6 * way }, { 0.56, 26 * way, -4, 6 * way }, { 1.3, 24 * way, -3, 6 * way }, { 1.7 } },
		[side] = { { 0.2, 0.4, -0.3, 0.5, 26 }, { 0.36, 0.4, high + 0.06, 0.7, 26 }, { 0.48, 0.4, high - 0.01, 0.72, 26 }, { 1.3, 0.4, high, 0.72, 26 }, { 1.7 } },
	}
end
everyone.thumbLeft, everyone.thumbRight, everyone.otherThumbLeft, everyone.otherThumbRight = thumb(-1, "left"), thumb(1, "left"), thumb(-1, "right"), thumb(1, "right")
everyone.makeWay = {
	to = 1.1, settle = 0.4,
	body = { { 0.18, 0, 0, -0.9 }, { 0.62, 0, 0, -1 }, { 1.1 } }, hips = { { 0.08, 0, -0.1, -0.1, 0, -5 }, { 0.22, 0, -0.42, 0, 8, 5 }, { 0.62, 0, -0.3, 0, 8, 6 }, { 1.1 } }, chest = { { 0.08, 0, -8 }, { 0.24, 0, 8 }, { 0.62, 0, 8 }, { 1.1 } },
	head = { { 0.08, 0, 10 }, { 0.22, 0, 26 }, { 0.5, 0, 24 }, { 0.76, 0, 2 }, { 1.1 } },
	rightFoot = { { 0.08, 0.1, 0.3, 0.1, 10, 24 }, { 0.18, 0.2, 0, -0.5, 30 }, { 0.62, 0.2, 0, -0.5, 30 }, { 1.1 } }, leftFoot = { { 0.1, 0, 0, 0.9, 0, 20 }, { 0.2, 0, 0.26, 0.6, 0, 12 }, { 0.28, 0, 0, 0.4, -4 }, { 0.62, 0, 0, 0.4, -4 }, { 1.1 } },
}
-- Off the ground for a blink, arms and fingers apart and eyes wide, and down again with bent knees
everyone.jolt = {
	to = 0.6, face = "Shock", settle = 0.3, shine = 4, fists = { 0, 1 },
	body = { { 0.07, 0, 0.6 }, { 0.17 }, { 0.6 } }, hips = { { 0.07, 0, 0.04, -0.05, 6, -5 }, { 0.16, 0, -0.1, 0, 8 }, { 0.24, 0, -0.5, 0, 10, 5 }, { 0.6 } },
	chest = { { 0.06, -6, -14, 3 }, { 0.12, 6, -8, -3 }, { 0.18, -4, 2, 2 }, { 0.6 } }, head = { { 0.06, 0, -12, -4 }, { 0.12, 0, -4, 5 }, { 0.19, 0, -6, -3 }, { 0.6 } },
	left = { { 0.08, 0.8, 0.1, 0.2, 40 }, { 0.18, 0.74, -0.2, 0.26, 36 }, { 0.6 } }, right = { { 0.08, 0.72, -0.24, 0.3, 40 }, { 0.18, 0.66, -0.4, 0.34, 36 }, { 0.6 } }, grab = { { 0.04, 0 }, { 0.5, 0 }, { 0.6 } },
	leftFoot = { { 0.09, -0.3, 0, 0.1, -16, 24 }, { 0.17, -0.3, 0, 0.1, -20 }, { 0.4, -0.3, 0, 0.1, -20 }, { 0.6 } }, rightFoot = { { 0.09, 0.35, 0, 0, 20, 24 }, { 0.17, 0.35, 0, 0, 24 }, { 0.4, 0.35, 0, 0, 24 }, { 0.6 } },
}
-- A spark of it is left on their palm, and they close their fist around it
everyone.grip = {
	to = 1.3, sway = 1, shine = 3.5, face = { { 0, "Happy" }, { 0.28, "Grin" } }, fists = { 0, 1 }, cues = {
		{ 0.1, burst = "bolt", count = 2, size = 0.4, at = "LeftHand", up = 0.4 }, { 0.2, burst = "bolt", count = 2, size = 0.4, at = "LeftHand", up = 0.4 }, { 0.3, fists = { 1, 1 }, burst = "bolt", count = 5, size = 0.6, at = "LeftHand" },
		{ 0.46, every = 0.16, till = 0.95, burst = "bolt", count = 1, size = 0.4, at = "LeftHand" },
	},
	hips = { { 0.16, 0, -0.4, 0, 12, 5 }, { 0.34, 0.1, -0.04, 0, 16, -3, 5 }, { 1.1, 0.1, -0.1, 0, 16, -3, 5 }, { 1.3 } },
	chest = { { 0.16, 4, 8 }, { 0.34, -16, -10, -5 }, { 1.1, -14, -8, -5 }, { 1.3 } }, head = { { 0.16, 8, 10 }, { 0.34, 2, -6, 7 }, { 1.1, 2, -5, 7 }, { 1.3 } },
	left = { { 0.16, 0.44, -0.1, 0.66, 24, 80 }, { 0.26, 0.5, 0.1, 0.6, 24, 80 }, { 0.36, 0.66, 0.5, 0.34, 20, -10 }, { 0.44, 0.64, 0.42, 0.36, 20, -10 }, { 1.1, 0.64, 0.44, 0.36, 20, -10 }, { 1.3 } },
}
-- What they hold goes up to the sky that it came from
everyone.raise = {
	to = 1.3, sway = 0.8, shine = 4, face = { { 0, "Shout" }, { 0.42, "Happy" } }, fists = { 1, 1 }, cues = { { 0.32, burst = "bolt", count = 5, size = 0.6, at = "Weapon", along = 0.95 }, { 0.46, every = 0.16, till = 0.95, burst = "bolt", count = 1, size = 0.5, at = "Weapon", along = 0.9 } },
	hips = { { 0.14, 0, -0.55, 0, 10, 8 }, { 0.32, 0, 0.04, 0, 4, -4 }, { 1.1, 0, -0.04, 0, 4, -3 }, { 1.3 } },
	chest = { { 0.14, 10, 10 }, { 0.32, -6, -13, -3 }, { 1.1, -5, -9, -3 }, { 1.3 } }, head = { { 0.14, 0, 8 }, { 0.32, 0, -18 }, { 0.7, 0, -4, 3 }, { 1.1, 0, -4, 3 }, { 1.3 } },
	right = { { 0.14, 0.4, -0.5, 0.4, 24 }, { 0.32, 0.34, 0.95, 0.1, 8 }, { 0.44, 0.36, 0.88, 0.12, 10 }, { 1.1, 0.36, 0.9, 0.12, 10 }, { 1.3 } }, blade = { { 0.14, 0.2, 0.9, 0.3 }, { 0.32, 0.12, 1, 0 }, { 1.1, 0.14, 1, 0 }, { 1.3 } },
	left = { { 0.14, 0.4, -0.6, 0.3, 24 }, { 0.32, 0.6, -0.62, -0.2, 24 }, { 1.1, 0.6, -0.64, -0.16, 24 }, { 1.3 } },
}
-- It tingles as far as their heart: a hand on it, a hop, and they have to laugh
everyone.tingle = {
	to = 1.3, sway = 1, shine = 3.5, face = { { 0, "Closed" }, { 0.36, "Laugh" }, { 1, "Happy" } }, fists = { 1, 0.1 }, cues = { { 0.22, burst = "bolt", count = 3, size = 0.4, at = "RightHand", up = 0.2 }, { 0.42, every = 0.16, till = 0.95, burst = "bolt", count = 1, size = 0.36, at = "RightHand", up = 0.2 } },
	body = { { 0.26 }, { 0.38, 0, 0.5 }, { 0.52 }, { 1.3 } }, hips = { { 0.16, 0, -0.55, 0, 14, 8 }, { 0.36, -0.04, 0.02, 0, 10, -4, -3 }, { 0.56, -0.04, -0.3, 0, 10, 2, -3 }, { 0.74, -0.06, -0.06, 0, 10, -2, -5 }, { 1.1, -0.06, -0.08, 0, 10, -2, -5 }, { 1.3 } },
	chest = { { 0.16, -4, 12 }, { 0.36, -6, -12, 4 }, { 0.58, -6, -3, 5 }, { 0.74, -6, -9, 6 }, { 1.1, -6, -8, 6 }, { 1.3 } }, head = { { 0.16, 0, 14 }, { 0.36, 2, -8, 10 }, { 1.1, 2, -5, 12 }, { 1.3 } },
	right = { { 0.16, -0.3, -0.24, 0.42, 34, -40 }, { 1.1, -0.28, -0.18, 0.42, 36, -40 }, { 1.3 } }, left = { { 0.18, 0.7, -0.5, 0.1, 14, -60 }, { 0.38, 0.86, 0.06, 0.1, 10, -60 }, { 1.1, 0.84, -0.04, 0.1, 10, -60 }, { 1.3 } },
	leftFoot = { { 0.24, 0, 0, 0.3, 0, 4 }, { 0.38, 0, 0.12, 0.1, 0, 44 }, { 0.52, 0, 0, 0.3 }, { 1.1, 0, 0, 0.3 }, { 1.3 } }, rightFoot = { { 0.24, 0.1, 0, 0, 14 }, { 0.38, 0.1, 0.5, -0.4, 14, 60 }, { 0.52, 0.1, 0, 0, 14 }, { 1.1, 0.1, 0, 0, 14 }, { 1.3 } },
}
-- Something before them draws them in by the chest: they are up on their toes, and their arms hang behind
everyone.drawn = {
	to = 0.8, face = "Pain", settle = 0.3, sway = 0, fists = { 0, 1 },
	body = { { 0.1, 0, 0.1 }, { 0.26, 0, 0.3 }, { 0.8 } }, hips = { { 0.08, 0, -0.12, 0.1, 4, 12 }, { 0.26, 0, -0.06, 0.42, 4, 13 }, { 0.8 } },
	chest = { { 0.08, 4, -4 }, { 0.26, 4, -20 }, { 0.8 } }, head = { { 0.08, 0, 10, 6 }, { 0.26, 0, -14, 8 }, { 0.8 } }, grab = { { 0.1, 0 }, { 0.5, 0 }, { 0.8 } },
	left = { { 0.1, 0.5, -0.4, -0.2, 14 }, { 0.26, 0.52, -0.34, -0.62, 14 }, { 0.8 } }, right = { { 0.1, 0.5, -0.4, -0.2, 14 }, { 0.26, 0.52, -0.4, -0.56, 14 }, { 0.8 } },
	leftFoot = { { 0.12, -0.08, 0.06, -0.2, 0, 34 }, { 0.26, -0.08, 0.08, -0.55, 0, 48 }, { 0.8 } }, rightFoot = { { 0.12, 0.14, 0.06, -0.6, 12, 40 }, { 0.26, 0.14, 0.1, -1, 12, 54 }, { 0.8 } },
}
everyone.hurt = {
	to = 0.8, face = "Pain", settle = 0.4,
	hips = { { 0.07, 0, -0.28, -0.35, 4, -10, 4 }, { 0.28, 0, -0.34, -0.42, 8, -5, 3 }, { 0.8 } }, chest = { { 0.07, 14, -14, -8 }, { 0.28, 8, 8, -5 }, { 0.8 } }, head = { { 0.07, 14, 6, 10 }, { 0.28, 12, 18, 6 }, { 0.8 } },
	grab = { { 0.18, 0 }, { 0.4, 0 }, { 0.8 } }, left = { { 0.11, 0.6, -0.2, 0.45, 24 }, { 0.32, 0.3, -0.3, 0.5, 30, -30 }, { 0.8 } }, right = { { 0.11, 0.6, -0.4, 0.2, 24 }, { 0.32, 0.45, -0.5, 0.25, 24 }, { 0.8 } },
	rightFoot = { { 0.12, 0.26, 0.16, -0.75, 34, 20 }, { 0.2, 0.28, 0, -0.9, 40 }, { 0.55, 0.28, 0, -0.9, 40 }, { 0.68, 0.22, 0.12, -0.5, 36, 14 }, { 0.8 } },
}
-- Somebody beside them is hit: they start, look there, step away and raise their hands. way: 1 if that is to their right, or -1
local function startle(way)
	local away, x = way > 0 and "leftFoot" or "rightFoot", way > 0 and -0.12 or 0.3
	return {
		to = 1.3, settle = 0.45, face = { { 0, "Shout" }, { 0.35, "Stern" } },
		hips = { { 0.09, 0, -0.22, -0.15, 8 * way, -4 }, { 0.24, 0, -0.44, -0.3, 20 * way, 7 }, { 0.8, 0, -0.42, -0.28, 20 * way, 6 }, { 1.3 } },
		chest = { { 0.09, 8 * way, -9 }, { 0.26, 14 * way, 5 }, { 0.8, 13 * way, 4 }, { 1.3 } }, head = { { 0.08, 40 * way, -8 }, { 0.24, 52 * way, 3 }, { 0.72, 48 * way, 2 }, { 1.3 } },
		grab = { { 0.12, 0 }, { 0.75, 0 }, { 1.2 } }, left = { { 0.12, 0.6, -0.1, 0.4, 24 }, { 0.3, 0.42, -0.24, 0.52, 26 }, { 0.8, 0.42, -0.28, 0.5, 26 }, { 1.3 } },
		right = { { 0.14, 0.6, -0.3, 0.2, 24 }, { 0.32, 0.4, -0.38, 0.42, 24 }, { 0.8, 0.4, -0.42, 0.4, 24 }, { 1.3 } },
		[away] = { { 0.1, x, 0.2, -0.35, 24 * -way, 24 }, { 0.2, x, 0, -0.85, 34 * -way, 8 }, { 0.85, x, 0, -0.85, 34 * -way, 8 }, { 1.02, x / 2, 0.14, -0.3, 10 * -way, 14 }, { 1.2 } },
	}
end
everyone.startleLeft, everyone.startleRight = startle(-1), startle(1)
-- Thrown back: they skid over the ground, deep in their knees and with a hand before them, and hop back into line
everyone.stagger = {
	to = 1.4, face = { { 0, "Pain" }, { 0.75, "Stern" } }, settle = 0.4,
	cues = { { 0.1, burst = "puff", color = DUST, count = 4, size = 0.4, up = 0.2 }, { 0.2, burst = "puff", color = DUST, count = 4, size = 0.4, up = 0.2 }, { 0.32, burst = "puff", color = DUST, count = 3, size = 0.3, up = 0.2 }, { 1.08, burst = "puff", color = DUST, count = 3, size = 0.3, up = 0.15 } },
	body = { { 0.07, 0, 0.12, -0.6 }, { 0.17, 0, 0, -1.4 }, { 0.36, 0, 0, -2 }, { 0.8, 0, 0, -2.05 }, { 0.94, 0, 0.42, -1 }, { 1.07 }, { 1.4 } },
	hips = { { 0.07, 0, -0.25, -0.35, 6, -16, 4 }, { 0.2, 0, -0.9, 0.05, 18, 6 }, { 0.36, 0, -1.3, 0.2, 22, 22 }, { 0.56, 0, -1.22, 0.2, 22, 19 }, { 0.8, 0, -1.28, 0.2, 20, 22 }, { 0.94, 0, -0.1, 0, 14, 8 }, { 1.12, 0, -0.55, 0, 14, 10 }, { 1.4 } },
	chest = { { 0.07, 18, -20, -8 }, { 0.2, 4, 8, -4 }, { 0.36, -8, 20 }, { 0.8, -8, 15 }, { 1.4 } }, head = { { 0.07, 16, -12, 12 }, { 0.22, 8, 18, 8 }, { 0.44, 2, 10, 2 }, { 0.62, 0, -8 }, { 0.8, 0, -8 }, { 1.4 } },
	grab = { { 0.1, 0 }, { 0.9, 0 }, { 1.3 } }, left = { { 0.1, 0.7, 0.16, 0.55, 20 }, { 0.32, 0.26, -0.82, 0.5, 20, 0, -40 }, { 0.8, 0.26, -0.84, 0.48, 20, 0, -40 }, { 1.4 } }, right = { { 0.1, 0.8, 0, 0.2, 20 }, { 0.32, 0.72, -0.2, -0.45, 20 }, { 0.8, 0.68, -0.3, -0.42, 20 }, { 1.4 } },
	blade = { { 0.3, 0.55, 0.1, -0.83 }, { 0.85, 0.55, 0, -0.83 }, { 1.3 } },
	leftFoot = { { 0.08, 0, 0.2, 0.9, 0, -10 }, { 0.18, -0.1, 0, 1.15 }, { 0.82, -0.1, 0, 1.15 }, { 0.95, 0, 0.1, 0.6, 0, 10 }, { 1.06 }, { 1.4 } }, rightFoot = { { 0.1, 0.24, 0.16, -0.7, 34, 26 }, { 0.2, 0.28, 0, -1.05, 38, 20 }, { 0.82, 0.28, 0, -1.05, 38, 24 }, { 0.95, 0.24, 0.16, -0.6, 34, 30 }, { 1.08 }, { 1.4 } },
}
-- Down on one knee, the weapon in the ground
everyone.fall = {
	to = 0.95, face = "Pain", cues = { { 0.5, burst = "puff", color = DUST, count = 6, size = 0.35, up = 0.2 } },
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
				if (channel == "grab" or channel == "plant") and #key == 2 and standing then key[3], key[4] = standing[3], standing[4] end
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
	for _, name in { "stagger", "driven" } do if acts[name] then acts[name].strains = true end end -- see Hero:_strain
	for _, name in acts.idle.fidgets or {} do acts[name].sway = acts[name].sway or 1 end
	if acts.victory then acts.victory.sway, acts.victory.strokes = acts.victory.sway or 0.7, true end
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
