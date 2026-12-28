-- Turns for bones, and where elbows and knees are, for everybody who is moved by a script. Directions are unit vectors.
local Limbs = {}

local rad = math.rad
local v3, down = Vector3.new, -Vector3.yAxis

-- In degrees: to the right, forwards, and sideways to the right.
function Limbs.turned(turn, lean, tilt)
	return CFrame.Angles(0, -rad(turn), 0) * CFrame.Angles(-rad(lean), 0, 0) * CFrame.Angles(0, 0, -rad(tilt))
end

-- The shortest turn that brings one direction to another.
function Limbs.arc(from, to)
	local axis = from:Cross(to)
	if axis.Magnitude < 1e-5 then return CFrame.identity end
	return CFrame.fromAxisAngle(axis.Unit, math.atan2(axis.Magnitude, from:Dot(to)))
end

-- The turn that brings a bone from its direction at rest to another one. At rest its limb would bend to restSide; now it
-- bends around the hinge, which is square to the bone.
function Limbs.turnBone(rest, restSide, now, hinge)
	restSide = (restSide - rest * restSide:Dot(rest)).Unit
	return CFrame.fromMatrix(Vector3.zero, now, hinge:Cross(now), hinge) * CFrame.fromMatrix(Vector3.zero, rest, restSide, rest:Cross(restSide)):Inverse()
end

-- What of a direction is square to another one, as a unit. When there is hardly anything, other decides.
function Limbs.square(direction, to, other)
	local rest = direction - to * direction:Dot(to)
	if rest.Magnitude < 0.2 then rest += (other - to * other:Dot(to)) * (0.2 - rest.Magnitude) end
	return rest.Unit
end

-- The middle joint of a limb, where its end really gets to, and the hinge that the limb bends around. a, b: how long its two
-- halves are, side: where the joint points.
function Limbs.bend(from, to, a, b, side)
	local way = to - from
	local along = way.Unit
	local distance = math.clamp(way.Magnitude, math.abs(a - b) + 0.03, (a + b) * 0.998)
	side = Limbs.square(side, along, down)
	local x = (a * a + distance * distance - b * b) / (2 * distance)
	return from + along * x + side * math.sqrt(math.max(0, a * a - x * x)), from + along * distance, along:Cross(side)
end

-- Where an elbow points when the arm reaches in a direction: known for one direction and carried along to all others. The only
-- one where that jumps lies opposite, where no arm can go. out: 1 for the right arm, -1 for the left one.
local ARM, ELBOW = {}, {}
for out = -1, 1, 2 do
	ARM[out] = v3(0.5 * out, -0.4, -1).Unit
	local side = v3(0.35 * out, -1, 0)
	ELBOW[out] = (side - ARM[out] * side:Dot(ARM[out])).Unit
end
function Limbs.elbow(out, way) return Limbs.arc(ARM[out], way) * ELBOW[out] end

return Limbs
