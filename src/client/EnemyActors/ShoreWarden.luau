-- The Shore Warden has the body of a Shard Golem, but he is older and slower, and he never steps back. What isn't here is as in
-- ShardGolem.
local Golem = require(script.Parent.ShardGolem)

local Warden = { acts = {}, stone = Color3.fromRGB(96, 84, 98) }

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

-- Bends down to the water, gets under it with both arms and heaves it up over his head. Then he throws all of it forwards
Warden.acts.heave = {
	to = 1.7, sway = 0.15, cues = { { 0.5, sound = "stone.grind", pitch = 0.8 }, { 1.12, sound = "stone.roar", pitch = 0.85 } },
	hips = { { 0.2, 0, -1.15, 0.1, 0, 26 }, { 0.36, 0, -1.2, 0.1, 0, 28 }, { 0.66, 0, -0.3, -0.05, 0, -4 }, { 0.98, 0, 0.02, -0.12, 0, -11 }, { 1.12, 0, -0.5, 0.4, 0, 16 }, { 1.7, 0, -0.9, 0.45, 0, 20 } }, chest = { { 0.2, 0, 26 }, { 0.36, 0, 28 }, { 0.66, 0, -8 }, { 0.98, 0, -20 }, { 1.12, 0, 18 }, { 1.7, 0, 22 } },
	head = { { 0.2, 0, 10 }, { 0.66, 0, -6 }, { 0.98, 0, 4 }, { 1.12, 0, -6 }, { 1.7, 0, -4 } }, jaw = { { 0.5, 0 }, { 0.9, 18 }, { 1.12, 32 }, { 1.7, 8 } },
	left = { { 0.2, 0.3, -0.72, 0.6, 14 }, { 0.36, 0.3, -0.74, 0.62, 14 }, { 0.66, 0.74, 0.2, 0.36, 20 }, { 0.98, 0.5, 0.86, 0, 20 }, { 1.12, 0.3, 0.3, 0.9, 10 }, { 1.7, 0.34, 0, 0.92, 10 } }, right = { { 0.2, 0.3, -0.72, 0.56, 14 }, { 0.36, 0.3, -0.74, 0.58, 14 }, { 0.66, 0.74, 0.24, 0.34, 20 }, { 0.98, 0.5, 0.88, 0, 20 }, { 1.12, 0.3, 0.34, 0.88, 10 }, { 1.7, 0.34, 0.04, 0.9, 10 } },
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
