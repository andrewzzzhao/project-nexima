-- What an enemy goes through for a moment after a blow, by its element: it beats at flames, stands in ice until that bursts,
-- sparks run through it, it is dazzled, or something drags it to the ground. Each is a function (enemy, color, hard) that returns
-- what happens in a frame: (values, dt), with the numbers of the pose (see EnemyActors). That returns true when it is over.
-- Nothing here changes the look of the body itself: it would be drawn late.
local Audio = require(script.Parent.Audio)
local Effects = require(script.Parent.Effects)
local Strokes = require(script.Parent.Strokes)

local Ailments = {}

local v3, sin, random = Vector3.new, math.sin, math.random
local FLINCH = 0.1 -- seconds in which one only sees the blow
local PLACES = { "Chest", "LeftUpperArm", "Head", "RightLowerArm", "RightUpperArm", "LeftLowerArm" } -- where it sparks, if not in enemy.burns

-- From 0 to 1 within the first seconds, and back to 0 within the last ones
local function swell(time, long, first, last) return math.clamp(math.min(time / first, (long - time) / last), 0, 1) end

-- Calls what happens again and again, so many seconds apart. Returns a function (time), for every frame.
local function every(seconds, what)
	local count = 0
	return function(time)
		if time < count * seconds then return end
		count += 1
		what(count)
	end
end

-- A place on the side of its body that one sees, about where a bone is
local function outside(enemy, count, far)
	local places = enemy.burns or PLACES
	local at = enemy:where(places[count % #places + 1])
	return at + ((workspace.CurrentCamera.CFrame.Position - at).Unit * 1.7 + v3(random() - 0.5, random() - 0.3, random() - 0.5) * far) * enemy.size
end

-- A place on the outer side of one of its arms, from the shoulder down to the hand. None of them is before its face, as one sees it
local FACE = 1.7 -- studs around the middle of the face that stay free
local function onArm(enemy, count)
	local out = count % 2 * 2 - 1
	local arm, place = out > 0 and "Right" or "Left", count % 6 // 2
	local at = enemy:where(arm .. (place == 0 and "Hand" or place == 1 and "LowerArm" or "UpperArm"))
	at += enemy.frame:VectorToWorldSpace(v3(out * (0.7 + 0.4 * random()), 0.3 + 0.5 * random(), random() - 0.5)) * enemy.size
	local eye = workspace.CurrentCamera.CFrame.Position
	local way = enemy:where("Head") + v3(0, 0.6, 0) * enemy.size - eye
	local off = at - eye - way.Unit * (at - eye):Dot(way.Unit)
	return at + off.Unit * math.max(0, FACE * enemy.size - off.Magnitude)
end

-- How far its arms are free to do something: on the ground it leans on one of them
local function free(enemy) return enemy.act and enemy.act.low and 0.3 or 1 end

-- Starts once the blow itself has been seen. step(values, time, share, dt): share is how much of it there is right now
local function lasting(seconds, first, last, step)
	local time = -FLINCH
	return function(values, dt)
		time += dt
		if time > 0 then step(values, time, swell(time, seconds, first, last), dt) end
		return time >= seconds
	end
end

function Ailments.Fire(enemy, color, hard)
	local burn = every(0.06, function(count)
		local at = enemy.burns and outside(enemy, count, 1) or onArm(enemy, count)
		Effects.untilCut(Effects.burst(at, "flame", color, 1, (0.2 + 0.04 * hard) * enemy.size)) -- or it would burn on in the next picture, beside somebody else
		if count % 4 == 0 then Effects.untilCut(Effects.burst(at + v3(0, 0.8, 0) * enemy.size, "wisp", enemy.kind.dust, 1, 0.34 * enemy.size)) end
	end)
	local long = 0.7 + 0.25 * hard
	return lasting(long, 0.1, 0.35, function(values, time, share)
		if time < long - 0.2 then burn(time) end
		local beat, arms = sin(time * 23), free(enemy) * share
		values.chest[1] += 9 * share * beat
		values.chest[3] += 4 * share * sin(time * 17)
		values.head[3] += 9 * share * sin(time * 20 + 1)
		values.left[1] -= 0.4 * arms * (0.6 + 0.4 * beat) -- one arm after the other beats at its chest
		values.left[3] += 0.25 * arms
		values.right[1] -= 0.4 * arms * (0.6 - 0.4 * beat)
		values.right[3] += 0.25 * arms
	end)
end

-- Its act stands still as long as the ice holds.
function Ailments.Ice(enemy, color, hard)
	local grown, broken = false, false
	local hold = 0.26 + 0.1 * hard
	return lasting(hold + 0.35, 0.02, 0.3, function(values, time, _, dt)
		if not grown then
			grown = true
			Audio.play("ice.grow", 1.3, 0.6)
			for i, form in { "Needles", "Fang", "Twins", "Needles", "Fang" } do
				local angle = i * 1.26 + 0.4
				local out = v3(math.cos(angle), 0, math.sin(angle))
				local foot = enemy:below() + out * 1.9 * enemy.size
				local tall = (0.55 + 0.12 * hard - 0.13 * (i % 2)) * enemy.size
				Strokes.rise(form, "Frost", color, CFrame.lookAlong(foot, -out) * CFrame.Angles(-0.24, 0, 0), tall, hold + 0.02 * i, { grows = 0.07, ends = "break", shine = 0.4 })
			end
		end
		if time < hold then
			enemy.began += dt
			values.hips[1] += (random() - 0.5) * 0.06 * time / hold -- it strains against it
		elseif not broken then
			broken = true
			Audio.play("ice.break", 1.2, 0.5)
			Effects.burst(enemy:where("Chest"), "shard", color, 7, 0.45 * enemy.size)
			enemy:jolt(-0.35)
		end
	end)
end

function Ailments.Lightning(enemy, color, hard)
	local spark = every(0.08, function(count) Effects.spark(outside(enemy, count, 1), outside(enemy, count + 2, 2.4), color, (0.07 + 0.015 * hard) * enemy.size) end)
	local way = 1
	return lasting(0.42 + 0.16 * hard, 0.02, 0.18, function(values, time, share)
		spark(time)
		way = -way * (0.6 + 0.4 * random()) / math.abs(way) -- from one side to the other in every frame
		values.hips[1] += 0.07 * way * share
		values.chest[1] += 6 * way * share
		values.chest[2] -= 7 * share
		values.head[2] -= 12 * share
		values.head[3] += 8 * way * share
		for _, side in { "left", "right" } do
			values[side][1] += 0.16 * share * free(enemy)
			values[side][2] += (0.18 + 0.06 * way) * share * free(enemy)
		end
	end)
end

function Ailments.Light(enemy, color, hard)
	local glitter = every(0.11, function(count) Effects.burst(outside(enemy, count, 2), "sparkle", color, 2, 0.3 * enemy.size) end)
	return lasting(0.75 + 0.15 * hard, 0.13, 0.35, function(values, time, share)
		glitter(time)
		local arm = values.left
		for i, goal in { -0.24, 0.5, 0.66, 20 } do arm[i] += (goal - arm[i]) * share end -- before its eyes
		values.head[1] += 16 * share
		values.head[2] += 14 * share
		values.chest[1] += 12 * share
		values.hips[3] -= 0.2 * share
	end)
end

function Ailments.Void(enemy, color, hard)
	local deep, long = color:Lerp(Color3.new(0, 0, 0), 0.45), 0.6 + 0.2 * hard
	local caught = false
	return lasting(long, 0.16, 0.3, function(values, _, share)
		if not caught then
			caught = true
			Strokes.wisps(enemy:below(), deep, 6, 5.4 * enemy.size, 3 * enemy.size, long + 0.2)
			Effects.dustRing(enemy:below(), 2.6 * enemy.size, 0.36 * enemy.size, 7, deep)
		end
		share *= free(enemy)
		values.hips[2] -= (0.35 + 0.15 * hard) * share
		values.chest[2] += 12 * share
		values.head[2] += 18 * share
		for _, side in { "left", "right" } do values[side][2] -= 0.2 * share end
	end)
end

return Ailments
