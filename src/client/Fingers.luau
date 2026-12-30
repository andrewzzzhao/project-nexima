-- Hands that close. The models stretch out all their fingers; here they bend around a weapon, or hang loosely. It works on
-- models that have bones in their fingers, and leaves the others alone.
local Fingers = {}
Fingers.__index = Fingers

local rad, exp, abs = math.rad, math.exp, math.abs

local BEND = { 68, 84, 58 } -- degrees that the three joints of a finger turn by in a fist, from the knuckle to the tip
local THUMB = { 52, 30, 36 } -- how far the thumb swings in front of the palm, and how far its two other joints bend over the fingers
local LOOSE = 0.24 -- how far a hand closes that holds nothing
local MORE = { Index = 0.86, Middle = 1, Ring = 1.06, Pinky = 1.12 } -- in a loose hand every finger is a bit further along
local SPEED = 14 -- how fast a hand opens and closes
local ROUND, AFTER = 2.6, { Pinky = 0, Ring = 0.11, Middle = 0.22, Index = 0.33, Thumb = 0.5 } -- a wave through a hand: its seconds, and when each finger has its turn, as shares of them

-- Whether a hand is at the weapon. An orb that floats beside it isn't held.
local function holds(hand, weapon)
	local place, half = weapon.CFrame:PointToObjectSpace(hand.Position), weapon.Size / 2 + Vector3.one * 0.25
	return abs(place.X) < half.X and abs(place.Y) < half.Y and abs(place.Z) < half.Z
end

-- Returns nil for a model without such bones.
function Fingers.new(model)
	if not model:FindFirstChild("RightHandIndex1", true) then return nil end
	local self = setmetatable({ hands = {} }, Fingers)
	local weapon = model:FindFirstChild("Weapon")
	for sign, side in { [-1] = "Left", [1] = "Right" } do
		local part = model[side .. "Hand"]
		local function bone(finger, i) return part:FindFirstChild(`{side}Hand{finger}{i}`, true) end
		-- Seen from the hand: where the fingers point, where the thumb is, and what the palm faces. All bones of a hand are turned alike
		local function at(finger, i) return part.CFrame:PointToObjectSpace(bone(finger, i).WorldPosition) end
		local along = (at("Middle", 3) - at("Middle", 1)).Unit
		local thumb = at("Index", 1) - at("Pinky", 1)
		thumb = (thumb - along * thumb:Dot(along)).Unit
		local palm = (thumb:Cross(along) * sign).Unit
		local turn = part.CFrame:ToObjectSpace(bone("Index", 1).WorldCFrame)
		local function axis(direction) return turn:VectorToObjectSpace(direction) end

		local hand = { joints = {}, rest = weapon and holds(part, weapon) and 1 or LOOSE }
		hand.goal = hand.rest
		local close = axis(along:Cross(palm))
		for finger, more in MORE do
			for i, angle in BEND do
				local item = bone(finger, i)
				if item then table.insert(hand.joints, { item = item, open = item.CFrame, axis = close, angle = rad(angle), more = more, points = finger == "Index", after = AFTER[finger] }) end -- one of Orion's fingers has fewer
			end
		end
		local swing, bend = axis(thumb:Cross(palm)), axis((along + thumb).Unit:Cross(palm))
		for i, angle in THUMB do
			local item = bone("Thumb", i)
			table.insert(hand.joints, { item = item, open = item.CFrame, axis = i == 1 and swing or bend, angle = rad(angle), more = 1, thumb = true, after = AFTER.Thumb })
		end
		self.hands[side] = hand
	end
	self:step(1)
	return self
end

-- How far the hands are closed from now on, from 0 (stretched) to 1 (a fist), 2 for one that points, or 3 for one with its thumb up: { left, right }. nil is
-- the usual way. wave, if the list has one: how much further the fingers close one after the other, again and again, as if they
-- turned something that floats over them, { left, right }.
function Fingers:close(list)
	for i, side in { "Left", "Right" } do
		local hand = self.hands[side]
		local goal = list and list[i] or hand.rest
		hand.goal, hand.points, hand.thumb, hand.wave = math.min(goal, 1), goal == 2, goal == 3, list and list.wave and list.wave[i] or 0
	end
end

function Fingers:step(dt)
	for _, hand in self.hands do
		local straight, wave = (hand.points or hand.thumb) and 1 or 0, hand.wave or 0 -- the finger that points, or the thumb
		if hand.now == hand.goal and hand.straight == straight and (hand.waves or 0) == wave and wave == 0 then continue end
		local function near(now, goal) return (not now or abs(now - goal) < 0.005) and goal or goal + (now - goal) * exp(-dt * SPEED) end
		hand.now, hand.straight, hand.waves = near(hand.now, hand.goal), near(hand.straight, straight), near(hand.waves, wave)
		for _, joint in hand.joints do
			local share = hand.now * (joint.more + (1 - joint.more) * hand.now) -- in a fist they are all the same
			if hand.thumb and joint.thumb or not hand.thumb and joint.points then share *= 1 - 0.94 * hand.straight end
			if hand.waves > 0 then share += hand.waves * (0.5 - 0.5 * math.cos(2 * math.pi * (os.clock() / ROUND - joint.after))) end
			joint.item.CFrame = joint.open * CFrame.fromAxisAngle(joint.axis, joint.angle * share)
		end
	end
end

return Fingers
