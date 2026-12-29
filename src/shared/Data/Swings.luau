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
  gap      for hair on the back: how many studs it can come closer to the trunk than it is at rest, and pigtails to the neck
  hang     how much of it hangs straight down when the body leans: 0 is stiff, 1 is all of it
  follow   how far a bone goes along with what the one above it does
  sway     degrees that the wind moves it to each side
A hero names what they have after its bones: kind, and what differs from that kind. panels: which chains are one piece of cloth,
from which to which, and to which side it opens, in degrees (0: to the front, 90: to their right). Without a side every chain
opens to its own. A ring goes around the hips: its last chain is sewn to the first one. legs: how thick the thighs and the
shins are, with trousers
]]
local Swings = {}

Swings.kinds = {
	coat = { speed = 11.5, damping = 0.36, drag = 0.02, kick = 0.7, most = { 20, 14 }, within = { 21, 30 }, hem = 25, hang = 0.65, follow = 0.8, sway = { 2, 2.4 } },
	tuft = { speed = 15, damping = 0.27, drag = 0.013, kick = 0.6, most = { 20 }, within = { 26 }, hang = 0.12, follow = 1, sway = { 2.6 } },
	long = { speed = 9.5, damping = 0.34, drag = 0.021, kick = 0.65, most = { 15, 15, 17 }, within = { 40, 60, 70 }, hang = 0.7, follow = 0.75, sway = { 1.2, 1.8, 2.4 }, trunk = { 0.2, 0.6, 0.85 }, gap = 0.05 },
	tail = { speed = 10.5, damping = 0.3, drag = 0.02, kick = 0.65, most = { 17, 16 }, within = { 32, 48 }, hang = 0.6, follow = 0.8, sway = { 1.8, 2.6 }, gap = 0.1 },
	lock = { speed = 11.5, damping = 0.33, drag = 0.018, kick = 0.6, most = { 16, 16 }, within = { 34, 50 }, hang = 0.7, follow = 0.8, sway = { 2, 2.4 }, trunk = { 0.1, 0.45 }, gap = 0.03 },
	skirt = { speed = 11.5, damping = 0.38, drag = 0.016, kick = 0.55, most = { 12, 8 }, within = { 13, 20 }, hem = 16, hang = 0.5, follow = 0.8, sway = { 1.6, 2 } },
	sleeve = { speed = 13, damping = 0.4, drag = 0.012, kick = 0.4, most = { 16 }, within = { 22 }, hang = 0.3, follow = 1, sway = { 1.5 } },
	rope = { speed = 13, damping = 0.3, drag = 0.016, kick = 0.6, most = { 18 }, within = { 28 }, hem = 30, hang = 0.7, follow = 1, sway = { 2.5 } },
	loop = { speed = 14, damping = 0.4, drag = 0.003, kick = 0.2, most = { 6 }, within = { 7 }, hang = 0, follow = 1, sway = { 0.8 } },
}

Swings.heroes = {
	Kai = {
		legs = { 0.25, 0.21 },
		Coat = { kind = "coat", panels = { { 0, 1, 64 }, { 2, 3, 130 }, { 4, 5, 230 }, { 6, 7, 296 } } },
		Hair = { kind = "tuft" },
		Scarf = { kind = "loop" },
	},
	Mira = {
		legs = { 0.24, 0.2 },
		Skirt = { kind = "skirt", panels = { { 0, 9, ring = true } } },
		Hair = { kind = "long" },
	},
	Orion = {
		legs = { 0.26, 0.22 },
		Coat = { kind = "coat", panels = { { 0, 4 }, { 5, 9 } } },
		Hair = { kind = "long" },
		Lock = { kind = "lock" },
	},
	Juno = {
		Tail = { kind = "tail" },
		Hair = { kind = "tuft", most = { 12 }, within = { 16 } },
	},
	Sable = {
		legs = { 0.25, 0.21 },
		Coat = { kind = "coat", panels = { { 0, 4 }, { 5, 9 } } },
		Hair = { kind = "tuft" },
	},
	Astra = {
		legs = { 0.25, 0.2 },
		Coat = { kind = "skirt", panels = { { 0, 9 } } },
		Hair = { kind = "long" },
	},
	Bram = {
		legs = { 0.29, 0.25 },
		Coat = { kind = "coat", speed = 10.5, panels = { { 0, 9 } } },
	},
	Tolly = {
		legs = { 0.25, 0.21 },
		Coat = { kind = "coat", speed = 13, panels = { { 0, 9 } } },
		Rope = { kind = "rope", panels = { { 0, 0, 340 }, { 1, 1, 20 } } },
		Sleeve = { kind = "sleeve" },
		Hair = { kind = "tuft" },
	},
}

return Swings
