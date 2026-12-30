-- The Shore Warden has the body of a Shard Golem, but he is older and slower, and he never steps back. What isn't here is as in
-- ShardGolem.
local Golem = require(script.Parent.ShardGolem)

local Warden = { acts = {}, stone = Color3.fromRGB(96, 84, 98) }
local STEP = Golem.STEP

-- One heavy step, and with it he pulls his anchor off the floor, until it hangs from his raised arm. What an act does with the anchor is
-- in its rows of that name (see HarborGear)
Warden.acts.haul = {
	to = STEP * 2, sway = 0,
	hips = { { STEP * 0.5, 0, -0.35, 0.1, 8, 18, -5 }, { STEP, 0, -0.95, 0.15, -12, 8, -4 }, { STEP * 1.6, 0, -0.75, 0.1, -16, 1, -2 } }, chest = { { STEP * 0.5, 8, 14, 4 }, { STEP, -14, -4, 8 }, { STEP * 1.6, -18, -9, 10 } },
	head = { { STEP * 0.5, 0, 2 }, { STEP, 0, -4 }, { STEP * 1.6, 0, -2 } }, jaw = { { STEP, 8 }, { STEP * 1.6, 20 } },
	left = { { STEP * 0.4, 0.3, -0.74, 0.46, 14 }, { STEP, 0.78, 0.34, 0.2, 10 }, { STEP * 1.6, 0.62, 0.74, 0, 6 } }, right = { { STEP * 0.5, 0.42, -0.6, 0.4, 14 }, { STEP, 0.54, -0.56, -0.2, 14 }, { STEP * 1.6, 0.5, -0.5, 0.3, 14 } },
	leftFoot = { { STEP * 0.5, 0, 0, 0, 0, 10 }, { STEP, 0, 0.25, -1.7, 0, 52 }, { STEP * 1.6, 0, 0.2, -1.65, 0, 50 } }, rightFoot = { { STEP * 0.35, 0, 1.1, -0.5, 0, 40 }, { STEP * 0.72, 0, 1.15, 1.3, 0, -12 }, { STEP, 0, 0, 1.7 } },
	claws = { { STEP, 1, 1 } }, glow = { { STEP, 1.8 }, { STEP * 1.6, 2.4 } },
}

-- He swings it once around himself, over all their heads, and leans against it like somebody who throws a hammer. When it is behind him
-- he bends back, takes a step, and it comes down over his head
Warden.acts.swing = {
	hit = 0.7, steps = 0.5, to = 1.5, back = 0.4, sway = 0,
	anchor = {
		{ 0, -120, -36, 2.4, 30, 0 }, { 0.14, -50, -10, 3.2, 80, 0 }, { 0.26, 20, -4, 3.6, 90, 0 }, { 0.37, 95, -2, 3.7, 90, 0 }, { 0.47, 160, 8, 3.7, 60, 0 }, { 0.53, 180, 40, 3.7, 20, 0 }, { 0.6, 180, 100, 3.7, 0, 0 }, { 0.685, 180, 192, 3.7, 0, 1 },
		{ 0.73, 180, 192, 3.7, 0, 1 },
	},
	hips = { { 0, 0, -0.55, 0, -26, 4, 0 }, { 0.16, 0, -0.6, -0.1, -4, 5, 2 }, { 0.32, 0, -0.5, -0.1, 20, 2, 4 }, { 0.47, 0, -0.35, -0.3, 10, -9 }, { 0.58, 0, -0.3, 0, 0, -5 }, { 0.7, 0, -0.95, 0.55, 16, 18 }, { 0.8, 0, -1.2, 0.62, 18, 25 }, { 1.5, 0, -1.05, 0.58, 16, 22 } },
	chest = { { 0, -24, 0 }, { 0.16, 0, 2 }, { 0.32, 24, -4 }, { 0.47, 6, -18 }, { 0.58, -6, -12 }, { 0.7, 14, 16 }, { 0.8, 17, 26 }, { 1.5, 13, 21 } }, head = { { 0, 0, 2 }, { 0.3, 0, 0 }, { 0.5, 0, 8 }, { 0.7, 0, -8 }, { 0.8, 0, 2 }, { 1.5, 0, 2 } }, jaw = { { 0, 10 }, { 0.44, 10 }, { 0.58, 32 }, { 0.8, 16 }, { 1.1, 2 } },
	left = { { 0, 0.7, 0.44, 0.1, 6 }, { 0.16, 0.34, 0.84, 0.36 }, { 0.32, -0.14, 0.9, 0.3 }, { 0.46, 0.1, 0.92, -0.34 }, { 0.57, 0.22, 0.88, -0.28 }, { 0.64, 0.16, 0.86, 0.42 }, { 0.7, 0.02, 0.3, 0.93 }, { 0.8, -0.04, -0.12, 0.96 }, { 1.5, 0, -0.24, 0.92 } },
	right = { { 0, 0.3, -0.5, 0.6, 14 }, { 0.3, 0.72, -0.4, -0.1, 14 }, { 0.5, 0.6, -0.16, 0.5, 14 }, { 0.7, 0.62, -0.5, -0.5, 14 }, { 1.5, 0.5, -0.68, -0.3, 14 } },
	leftFoot = { { 0, -0.36, 0, 0.3, -20 }, { 0.48, -0.36, 0, 0.3, -20 }, { 0.58, -0.3, 0.8, 0.6, -12, -8 }, { 0.68, -0.2, 0, 1.5, -6 }, { 1.5, -0.2, 0, 1.5, -6 } }, rightFoot = { { 0, 0.4, 0, -0.3, 28 }, { 0.48, 0.4, 0, -0.3, 28, 6 }, { 0.68, 0.4, 0, -1.6, 28, 44 }, { 1.5, 0.4, 0, -1.6, 28, 40 } },
	claws = { { 0, 1, 1 } }, glow = { { 0, 2 }, { 0.5, 2.8 }, { 0.7, 3 }, { 1, 1.4 }, { 1.5, 1 } },
}

-- Down on one knee with a fist on the ground, and he doesn't get up any more. His heart goes out and comes back once more
Warden.acts.doomed = {
	to = 9, sway = 0.5, down = true, cues = { { 0.02, sound = "stone.hurt", pitch = 0.8 }, { 0.42, sound = "stone.step", volume = 0.8, thud = "LeftFoot", hard = 1 } },
	hips = { { 0.08, 0, -0.35, -0.5, 10, -15 }, { 0.22, 0, -0.8, -0.45, 10, -2 }, { 0.42, 0, -1.62, -0.1, 6, 20 }, { 0.54, 0, -1.5, -0.08, 6, 17 }, { 1.7, 0, -1.62, -0.08, 6, 22 } },
	chest = { { 0.08, 16, -20, -4 }, { 0.24, 6, 4 }, { 0.44, -8, 30 }, { 1.7, -8, 31 } }, head = { { 0.08, 8, -20 }, { 0.44, 0, 34, 6 }, { 1.7, 0, 38, 8 } }, jaw = { { 0.08, 28 }, { 0.5, 4 }, { 0.9, 12 }, { 1.3, 3 } },
	left = { { 0.1, 0.7, -0.2, 0.5, 14 }, { 0.42, 0.34, -0.7, 0.5, 14 }, { 1.7, 0.32, -0.72, 0.48, 14 } }, right = { { 0.1, 0.8, -0.2, 0.3, 14 }, { 0.42, 0.06, -0.66, 0.66, 14 }, { 1.7, 0.06, -0.68, 0.64, 14 } },
	leftFoot = { { 0.16, -0.1, 0.3, 0.8, -6 }, { 0.3, -0.1, 0, 1.1, -6 } }, rightFoot = { { 0.2, 0.16, 0.2, -0.7, 14, 40 }, { 0.42, 0.16, 0, -1, 10, 74 } },
	claws = { { 0.1, 0, 0 }, { 0.42, 0.5, 1 } }, glow = { { 0.08, 0.15 }, { 0.3, 0.7 }, { 0.44, 0.2 }, { 0.9, 0.6 }, { 1.1, 0.2 }, { 1.5, 0.5 }, { 1.7, 0.15 } },
}

-- He lifts his head once more and opens his hands, and what has burned in him all the time leaves him
Warden.acts.entrust = {
	to = 9, sway = 0.3, down = true,
	hips = { { 0.4, 0, -1.45, -0.05, 0, 4 } }, chest = { { 0.42, 0, -14 } }, head = { { 0.44, 0, -24 } }, jaw = { { 0.3, 0 }, { 0.6, 10 } },
	left = { { 0.42, 0.88, -0.36, 0.4, 14 } }, right = { { 0.46, 0.88, -0.36, 0.4, 14 } }, claws = { { 0.4, 0, 0 } },
	leftFoot = { { 0.3, -0.1, 0, 1.1, -6 } }, rightFoot = { { 0.3, 0.16, 0, -1, 10, 74 } }, glow = { { 0.2, 2.6 }, { 0.6, 0.05 } },
}

-- The sea breaks behind him, and he throws his arms open before it like a gate
Warden.acts.rule = {
	to = 1.5, back = 0.7, sway = 0.2, cues = { { 0.24, sound = "stone.roar", pitch = 0.9 } },
	hips = { { 0, 0, -0.8, 0, 0, 18 }, { 0.2, 0, 0.02, 0.1, 0, -6 }, { 1.1, 0, -0.04, 0.1, 0, -5 }, { 1.5 } }, chest = { { 0, 0, 22 }, { 0.22, 0, -16 }, { 1.1, 0, -13 }, { 1.5 } }, head = { { 0, 0, 24 }, { 0.2, 0, -14 }, { 1.1, 0, -10 }, { 1.5 } }, jaw = { { 0, 0 }, { 0.2, 30 }, { 0.5, 22 }, { 0.8, 6 }, { 1.3, 0 } },
	left = { { 0, -0.02, -0.6, 0.62, 14 }, { 0.22, 0.86, 0.1, 0.3, 20 }, { 1.1, 0.88, 0.02, 0.28, 20 }, { 1.5 } }, right = { { 0, -0.02, -0.6, 0.62, 14 }, { 0.24, 0.86, 0.14, 0.3, 20 }, { 1.1, 0.88, 0.06, 0.28, 20 }, { 1.5 } },
	leftFoot = { { 0, -0.3, 0, 0.3, -18 }, { 1.2, -0.3, 0, 0.3, -18 }, { 1.5 } }, rightFoot = { { 0, 0.34, 0, -0.2, 22 }, { 1.2, 0.34, 0, -0.2, 22 }, { 1.5 } },
	claws = { { 0, 1, 1 }, { 0.2, 0, 0 }, { 1.1, 0.2, 0.2 }, { 1.5 } }, glow = { { 0, 1 }, { 0.22, 3 }, { 1, 1.8 }, { 1.5, 1.1 } },
}

-- Bends down to the water, but not so far that one loses the lamp in his chest, gets under it with both arms and heaves it up over his head. Then he throws all of it forwards
Warden.acts.heave = {
	to = 1.7, sway = 0.15, cues = { { 0.5, sound = "stone.grind", pitch = 0.8 }, { 1.12, sound = "stone.roar", pitch = 0.85 } },
	hips = { { 0.2, 0, -0.75, 0.1, 0, 12 }, { 0.36, 0, -0.8, 0.1, 0, 13 }, { 0.66, 0, -0.3, -0.05, 0, -4 }, { 0.98, 0, 0.02, -0.12, 0, -11 }, { 1.12, 0, -0.5, 0.4, 0, 16 }, { 1.7, 0, -0.9, 0.45, 0, 20 } }, chest = { { 0.2, 0, 11 }, { 0.36, 0, 12 }, { 0.66, 0, -8 }, { 0.98, 0, -20 }, { 1.12, 0, 18 }, { 1.7, 0, 22 } },
	head = { { 0.2, 0, -8 }, { 0.36, 0, -8 }, { 0.66, 0, -6 }, { 0.98, 0, 4 }, { 1.12, 0, -6 }, { 1.7, 0, -4 } }, jaw = { { 0.5, 0 }, { 0.9, 18 }, { 1.12, 32 }, { 1.7, 8 } },
	left = { { 0.2, 0.62, -0.7, 0.4, 14 }, { 0.36, 0.6, -0.72, 0.44, 14 }, { 0.66, 0.74, 0.2, 0.36, 20 }, { 0.98, 0.5, 0.86, 0, 20 }, { 1.12, 0.3, 0.3, 0.9, 10 }, { 1.7, 0.34, 0, 0.92, 10 } }, right = { { 0.2, 0.62, -0.7, 0.36, 14 }, { 0.36, 0.6, -0.72, 0.4, 14 }, { 0.66, 0.74, 0.24, 0.34, 20 }, { 0.98, 0.5, 0.88, 0, 20 }, { 1.12, 0.3, 0.34, 0.88, 10 }, { 1.7, 0.34, 0.04, 0.9, 10 } },
	leftFoot = { { 0.2, -0.3, 0, 0.4, -16 }, { 1.7, -0.3, 0, 0.4, -16 } }, rightFoot = { { 0.2, 0.34, 0, -0.4, 20, 8 }, { 1.7, 0.34, 0, -0.4, 20, 14 } },
	claws = { { 0.2, 0, 0 }, { 0.36, 0.5, 0.5 }, { 0.98, 0.2, 0.2 }, { 1.12, 0, 0 } }, glow = { { 0.2, 1.2 }, { 0.66, 2 }, { 0.98, 3.2 }, { 1.7, 1.4 } },
}

-- A head as large as his would roll right before the lens: it stays halfway, and one sees his face once more.
function Warden.fall(self)
	local seconds = Golem.fall(self)
	self:later(0.7, function()
		local head = self.loose.Head
		if head then head.speed *= Vector3.new(0.4, 1, 0.4) end
	end)
	return seconds
end

setmetatable(Warden.acts, { __index = Golem.acts })
return setmetatable(Warden, { __index = Golem })
