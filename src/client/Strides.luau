-- How heroes run. When and where their feet touch the ground follows from how fast the body moves over it, so no foot slides:
-- each comes down in front of them, stays on its spot until the body has left it behind, and swings to the front again.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Acts = require(ReplicatedStorage.Shared.Data.Acts)

local Strides = {}

local STEP, SWING = 0.16, 0.15 -- seconds from one foot to the other, and that a foot is in the air at least
local FASTER, SLOWER = 0.3, 0.36 -- shares of the time in which they speed up, and brake
local BEHIND = 1.25 -- how far behind the hips a foot pushes, in studs
local DUST = Color3.fromRGB(214, 204, 240)
local OTHER = { leftFoot = "rightFoot", rightFoot = "leftFoot" }

-- How much of the way is done after a share of the time.
function Strides.ease(x)
	local speed = 2 / (2 - FASTER - SLOWER)
	if x < FASTER then return speed * x * x / (2 * FASTER) end
	if x <= 1 - SLOWER then return speed * (x - FASTER / 2) end
	return 1 - speed * (1 - x) ^ 2 / (2 * SLOWER)
end

-- How long they need for a way.
function Strides.seconds(way) return 0.2 + way * 0.021 end

-- The act of a run. acts: those of the hero. Their run says how they carry their things on the way, and a hand it doesn't
-- mention swings. step: seconds from one foot to the other, for heavy ones, and low: how many studs deeper they go in their knees.
-- now: the pose they are in. plant: { foot, time, place }, the foot that comes down last and stays there, so
-- far in front of them: from it they strike. own: how they carry their things this time, if it isn't as usual.
function Strides.run(acts, now, way, seconds, plant, own)
	local style, front = own or acts.run, plant[1]
	local pace, low = style.step or STEP, style.low or 0
	local function at(time) return way * Strides.ease(math.clamp(time / seconds, 0, 1)) end
	local function speed(time) return (at(time + 0.01) - at(time - 0.01)) / 0.02 end

	-- When each foot comes down, worked out from the last time back to the first
	local falls, foot, time = {}, front, plant[2]
	repeat
		table.insert(falls, 1, { time = time, foot = foot })
		foot, time = OTHER[foot], time - pace
	until time < 0.13

	local act = {
		to = seconds + 0.1, sway = 0.15, face = "Stern", fists = style.fists, cues = { { 0.05, burst = "puff", color = DUST, count = 4, size = 0.4, up = 0.2 } },
		hips = { { 0.07, 0, -0.4 - low, 0.1, 0, 22 } }, chest = {}, head = { { 0.1, 0, -3 } }, left = {}, right = {}, leftFoot = {}, rightFoot = {},
		blade = style.blade, guard = style.guard, stuck = style.stuck, grab = style.grab or { { 0.12, 0 } },
	}

	for name in OTHER do
		local rows, side = act[name], name == "leftFoot" and 0.1 or -0.1 -- they run nearly on one line
		local since, spot = 0, now[name][3] -- how long it has been on the ground, and where on the way
		local function leave(before)
			local off = since
			while off < before and at(off) - spot < BEHIND do off += 1 / 120 end
			table.insert(rows, { off, side, 0, spot - at(off), 0, 12 + 34 * math.clamp((at(off) - spot) / BEHIND, 0, 1) })
			return off
		end
		for _, fall in falls do
			if fall.foot ~= name then continue end
			local off = leave(math.max(since + 0.02, fall.time - SWING))
			local length, behind = fall.time - off, at(off) - spot
			if behind > 0.4 then
				table.insert(rows, { off + length * 0.34, side, 1.05, -behind * 0.85, 0, 86 })
				table.insert(rows, { off + length * 0.7, side, 0.72, 0.5, 0, 26 })
			else -- from standing the knee goes up at once
				table.insert(rows, { off + length * 0.5, side, 0.55, math.max(-behind, 0) + 0.35, 0, 22 })
			end
			local reach = fall.time == plant[2] and plant[3] or math.clamp(speed(fall.time) * 0.024, 0.45, 1)
			table.insert(rows, { fall.time, side, 0, reach, 0, -5 })
			since, spot = fall.time, at(fall.time) + reach
		end
		if name ~= front then
			local off = leave(seconds)
			table.insert(rows, { math.max(off + 0.08, seconds + 0.05), 0.2, 0, -0.5, 30, 26 })
		end
	end

	-- What is above them goes along: hips and shoulders turn against each other, and the body sinks a bit onto every foot
	local turn, lean = style.chest and style.chest[1][2] or 0, style.chest and style.chest[1][3] or 4
	for i, fall in falls do
		local right = fall.foot == "rightFoot" and 1 or -1
		local bent = fall.time == plant[2] and 6 or 21 - 8 * fall.time / seconds
		table.insert(act.hips, { fall.time + 0.03, 0, -0.26 - low, 0, -10 * right, bent })
		if i < #falls then table.insert(act.hips, { fall.time + 0.03 + pace / 2, 0, -0.05 - low, 0, 0, bent }) end
		table.insert(act.chest, { fall.time + 0.02, turn + 20 * right, lean, 0 })
		for name, way in { left = right, right = -right } do
			local held = style[name] and style[name][1]
			if held then
				table.insert(act[name], { fall.time + 0.02, held[2], held[3] + 0.03 * way, held[4] + 0.1 * way, held[5], held[6], held[7], held[8] })
			else
				table.insert(act[name], way > 0 and { fall.time + 0.02, 0.06, -0.4, 0.52, 14 } or { fall.time + 0.02, 0.28, -0.5, -0.42, 20 })
			end
		end
		table.insert(act.cues, { fall.time, burst = "puff", color = DUST, count = style.step and 5 or 2, size = style.step and 0.44 or 0.32, up = 0.15 })
	end
	return Acts.fill(act, acts.idle)
end

return Strides
