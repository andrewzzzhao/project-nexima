--[[
How hair and clothes swing on the bones that the models have for them (see client.Swing). A kind of thing has these numbers:
  speed    how quickly it follows, in radians a second: 12 is about 0.15 seconds behind
  damping  how soon it calms down: 1 is without swinging, and with 0.35 it swings past once or twice
  drag     how far it streams out behind a body that goes on moving, in radians for every stud a second
  kick     how far it is thrown when the body starts, stops or turns
  most     degrees that it can lag behind, for the first bone, the second one and so on: they add up
  within   degrees that it can be away from where the body would carry it, whatever happens, except for a leg below it
  hem      for clothes: degrees that the end of a chain can go outwards from where it hangs at rest, even with a leg below it
  trunk    for hair: how much each bone goes along with the chest instead of the head. Long hair lies on the back when the head turns
  gap      for hair on the back: how many studs it can come closer to the trunk than it is at rest, pigtails to the neck, and a fringe to the forehead
  around   for a fringe: it stays outside of the head on every side, and not only to the left and to the right like pigtails
  close    for hair that is too wide: degrees that the outermost strands hang closer to the middle than in the model, the others less
  apart    with it: degrees that every second strand stands further off the back, so that one sees that there are several
  short    with it: by which share the parts of the outermost strands are shorter than in the model, the others less
  opens    for coats: how far the air blows it open from below when they come down out of a leap, in radians
  hang     how much of it hangs straight down when the body leans: 0 is stiff, 1 is all of it
  follow   how far a bone goes along with what the one above it does
  sway     degrees that the wind moves it to each side. In a puff of wind it is up to twice as much (see client.Wind)
A hero names what they have after its bones: kind, and what differs from that kind. panels: which chains are one piece of cloth,
from which to which, and to which side it opens, in degrees (0: to the front, 90: to their right). Without a side every chain
opens to its own. A ring goes around the hips: its last chain is sewn to the first one. legs: the thigh and the shin inside of
their trousers, seen from the middle of the part: x, y, z and how thick it is there, at the top and at the bottom. shield: the
name of a part whose front no cloth may come through
]]
local Swings = {}

Swings.kinds = {
	coat = { speed = 11.5, damping = 0.36, drag = 0.02, kick = 0.7, most = { 20, 14 }, within = { 21, 30 }, hem = 25, opens = 0.6, hang = 0.65, follow = 0.8, sway = { 6, 6.5 } },
	tuft = { speed = 15, damping = 0.27, drag = 0.013, kick = 0.6, most = { 20 }, within = { 26 }, hang = 0.12, follow = 1, sway = { 9 } },
	long = { speed = 9.5, damping = 0.34, drag = 0.021, kick = 0.65, most = { 15, 15, 17 }, within = { 40, 60, 70 }, hang = 0.7, follow = 0.75, sway = { 3, 6, 11 }, trunk = { 0.2, 0.6, 0.85 }, gap = 0.05 },
	tail = { speed = 10.5, damping = 0.3, drag = 0.02, kick = 0.65, most = { 17, 16 }, within = { 32, 48 }, hang = 0.6, follow = 0.8, sway = { 4.6, 8 }, gap = 0.1 },
	lock = { speed = 11.5, damping = 0.33, drag = 0.018, kick = 0.6, most = { 16, 16 }, within = { 34, 50 }, hang = 0.7, follow = 0.8, sway = { 5, 8 }, trunk = { 0.1, 0.45 }, gap = 0.03 },
	skirt = { speed = 11.5, damping = 0.38, drag = 0.016, kick = 0.55, most = { 12, 8 }, within = { 13, 20 }, hem = 16, hang = 0.5, follow = 0.8, sway = { 5.5, 6 } },
	sleeve = { speed = 13, damping = 0.4, drag = 0.012, kick = 0.4, most = { 16 }, within = { 22 }, hang = 0.3, follow = 1, sway = { 4 } },
	rope = { speed = 13, damping = 0.3, drag = 0.016, kick = 0.6, most = { 18 }, within = { 28 }, hem = 30, hang = 0.7, follow = 1, sway = { 4 } },
	loop = { speed = 14, damping = 0.4, drag = 0.003, kick = 0.2, most = { 10 }, within = { 11 }, hang = 0, follow = 1, sway = { 6 } },
}

Swings.heroes = {
	Kai = {
		legs = {
			Left = { { 0.18, 0.55, -0.18, 0.25, 0.13, -0.88, -0.14, 0.22 }, { 0, 0.51, 0.03, 0.22, 0.01, -0.78, -0.01, 0.18 } },
			Right = { { 0, 0.37, -0.18, 0.25, 0.05, -1.06, -0.14, 0.22 }, { 0, 0.52, 0.03, 0.22, -0.01, -0.77, -0.01, 0.18 } },
		},
		Coat = { kind = "coat", panels = { { 0, 1, 64 }, { 2, 3, 130 }, { 4, 5, 230 }, { 6, 7, 296 } } },
		Hair = { kind = "tuft" },
		Scarf = { kind = "loop" },
	},
	Mira = {
		legs = {
			Left = { { 0.17, 0.77, -0.1, 0.3, 0.23, -0.81, -0.02, 0.17 }, { -0.02, 0.57, 0.05, 0.16, 0.01, -0.86, 0.04, 0.16 } },
			Right = { { 0.2, 0.76, -0.09, 0.31, 0.14, -0.81, -0.02, 0.16 }, { 0.08, 0.58, -0.19, 0.16, 0.05, -0.85, -0.19, 0.16 } },
		},
		Skirt = { kind = "skirt", panels = { { 0, 9, ring = true } } },
		Hair = { kind = "long" },
	},
	Orion = {
		legs = {
			Left = { { 0.25, 1.19, -0.14, 0.39, 0.13, -0.38, -0.05, 0.24 }, { 0.17, 0.87, -0.06, 0.3, 0.15, -0.77, 0.08, 0.13 } },
			Right = { { 0.05, 1.2, -0.08, 0.35, 0.14, -0.37, -0.08, 0.24 }, { -0.17, 0.87, -0.06, 0.3, -0.14, -0.77, 0.08, 0.13 } },
		},
		Coat = { kind = "coat", panels = { { 0, 4 }, { 5, 9 } } },
		Hair = { kind = "long" },
		Lock = { kind = "lock" },
	},
	Juno = {
		Tail = { kind = "tail" },
		Hair = { kind = "tuft", most = { 12 }, within = { 16 } },
		Fringe = { kind = "tuft", most = { 11 }, within = { 14 }, hang = 0.3, sway = { 3 }, around = true, gap = 0.004 },
	},
	Sable = {
		legs = {
			Left = { { 0.17, 0.94, -0.27, 0.39, 0.15, -0.54, -0.3, 0.22 }, { 0.18, 0.79, 0.04, 0.2, 0.19, -0.75, 0.05, 0.19 } },
			Right = { { 0.07, 1.34, -0.27, 0.39, 0.08, -0.14, -0.3, 0.22 }, { -0.18, 0.79, 0.03, 0.2, -0.2, -0.76, 0.05, 0.19 } },
		},
		Coat = { kind = "coat", panels = { { 0, 4 }, { 5, 9 } } },
		Hair = { kind = "tuft" },
	},
	Astra = {
		legs = {
			Left = { { 0.08, 0.84, -0.48, 0.25, 0.05, -0.52, -0.37, 0.3 }, { 0.27, 0.65, -0.36, 0.24, 0.24, -0.69, -0.23, 0.11 } },
			Right = { { -0.07, 0.75, -0.4, 0.24, -0.04, -0.61, -0.3, 0.31 }, { -0.27, 0.66, -0.35, 0.24, -0.24, -0.67, -0.25, 0.12 } },
		},
		Coat = { kind = "skirt", hem = 18, within = { 15, 23 }, panels = { { 0, 9 } } },
		Hair = { kind = "long", close = { 6, 13, 17 }, apart = { 5, 14, 24 }, short = 0.3 },
	},
	Bram = {
		legs = {
			Left = { { 0.25, 0.95, -0.15, 0.38, 0.03, -0.52, -0.22, 0.31 }, { 0.16, 0.71, -0.18, 0.31, 0.11, -0.7, 0.02, 0.17 } },
			Right = { { -0.13, 0.99, -0.13, 0.38, 0.07, -0.49, -0.19, 0.31 }, { -0.15, 0.74, -0.15, 0.32, -0.11, -0.67, 0.02, 0.16 } },
		},
		Coat = { kind = "coat", speed = 10.5, panels = { { 0, 9 } } },
		shield = "Weapon",
	},
	Tolly = {
		legs = {
			Left = { { 0.06, 0.76, -0.1, 0.32, 0.03, -0.67, -0.14, 0.21 }, { 0.01, 0.62, -0.07, 0.26, -0.01, -0.71, 0.09, 0.18 } },
			Right = { { 0.01, 0.59, -0.09, 0.32, 0.03, -0.85, -0.14, 0.21 }, { -0.01, 0.63, -0.07, 0.26, 0.01, -0.71, 0.09, 0.18 } },
		},
		Coat = { kind = "coat", speed = 13, panels = { { 0, 9 } } },
		Rope = { kind = "rope", panels = { { 0, 0, 340 }, { 1, 1, 20 } } },
		Sleeve = { kind = "sleeve" },
		Hair = { kind = "tuft" },
	},
}

return Swings
