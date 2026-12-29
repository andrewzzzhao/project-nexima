-- Numbers on the screen that run to their new value instead of jumping there.
local RunService = game:GetService("RunService")

local Audio = require(script.Parent.Audio)

local SECONDS = 0.5

local states = setmetatable({}, { __mode = "k" }) -- label -> where its number is and where it is going

-- write(value) turns the number into the label's text. A label's first number is there at once.
return function(label, goal, write)
	local state = states[label]
	if not state or state.goal == goal then
		states[label] = state or { value = goal, goal = goal }
		label.Text = write(states[label].value)
		return
	end
	Audio.play("ui.run", goal > state.value and 1 or 0.85)
	local from, began = state.value, os.clock()
	state.goal = goal
	repeat
		RunService.PreRender:Wait()
		if state.goal ~= goal or not label.Parent then return end
		local share = math.min(1, (os.clock() - began) / SECONDS)
		state.value = from + (goal - from) * (1 - (1 - share) ^ 3)
		label.Text = write(state.value)
	until share == 1
end
