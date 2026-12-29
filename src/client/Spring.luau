-- For cloth and hair: a point that follows its goal through the world and swings past it. spring is a table that belongs to the
-- point. speed says how quickly it follows, and damping how soon it calms down (1: without swinging). calm is the share of the
-- goal's own speed that the air around it has, or everything would stream out behind a runner. wind: how fast that air blows, if
-- it does. Returns where the point is.
local JUMP = 2.5 -- a goal that moves further than this within a frame was put somewhere else

return function(spring, goal, dt, speed, damping, calm, wind)
	if not spring.at or (goal - spring.goal).Magnitude > JUMP then
		spring.at, spring.goal, spring.velocity = goal, goal, Vector3.zero
		return goal
	end
	if dt <= 0 then return spring.at end
	local from, air = spring.goal, (goal - spring.goal) / dt * calm + (wind or Vector3.zero)
	spring.goal = goal
	local steps = math.ceil(dt * 120 - 0.001)
	local h = dt / steps
	for i = 1, steps do
		spring.velocity += ((from:Lerp(goal, i / steps) - spring.at) * speed * speed - (spring.velocity - air) * 2 * damping * speed) * h
		spring.at += spring.velocity * h
	end
	return spring.at
end
