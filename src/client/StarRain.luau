-- A sky that comes down: streaks of light that fall through a picture behind whoever stands in it, all of them from its upper right to its
-- lower left. They hang on one part and each is used again and again, so that a hundred of them cost little.
local Effects = require(script.Parent.Effects)

local StarRain = {}

local v3, random = Vector3.new, Random.new()
local WAY = v3(0.4, -1, -0.12).Unit -- where they fall. The team is seen from the front, so +X is on the left
local HOT = Color3.fromRGB(255, 250, 228)
-- Every third one is near. How far behind the figures they are (studs), how thick and how long, and how many studs a second they fall
local FAR, NEAR = { 11, 30, 0.17, 6.5, 58 }, { 3, 8, 0.24, 5.5, 46 }

local function between(low, high) return random:NextNumber(low, high) end

-- count: how many there are at once, behind: how far from the camera the figures are, first: how many of them are there from the beginning.
-- The others come within so many seconds (fills). It rains into the view that the camera has now, for some seconds or until the next cut.
function StarRain.fall(color, count, behind, seconds, first, fills)
	local camera = workspace.CurrentCamera
	local view, high = camera.CFrame, math.tan(math.rad(camera.FieldOfView / 2))
	local wide = high * camera.ViewportSize.X / camera.ViewportSize.Y
	local holder = Effects.makePart(CFrame.new(view.Position), Vector3.one, seconds + 0.5)
	Effects.untilCut(holder)
	local streaks = {}
	for i = 1, count do
		local info = i % 3 == 0 and NEAR or FAR
		local tail, head, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		tail.Parent, head.Parent = holder, holder
		beam.Attachment0, beam.Attachment1 = tail, head
		beam.FaceCamera, beam.Segments, beam.Width0, beam.Width1 = true, 1, 0, 0
		beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, 0.5, 1.5
		beam.Color, beam.Transparency = ColorSequence.new(color, HOT), NumberSequence.new(0.9, 0)
		beam.Parent = holder
		streaks[i] = { info = info, tail = tail, head = head, beam = beam, starts = i > first and between(0.1, 1) * fills or between(0, 0.06) }
	end
	task.spawn(Effects.animate, seconds, function(t)
		local time = t * seconds
		for _, one in streaks do
			local info = one.info
			if not one.from or time > one.starts + one.lasts then -- somewhere else in the picture, and again
				one.beam.Width1 = 0
				if time < one.starts or time > seconds - 0.2 then continue end
				local deep = behind + between(info[1], info[2])
				one.lasts, one.starts, one.thick = between(0.34, 0.5), time, info[3] * between(0.6, 1.3)
				one.from = view * v3(between(-1.15, 1.15) * wide * deep, between(-0.7, 1.15) * high * deep, -deep) - WAY * info[5] * one.lasts / 2
			end
			local age = time - one.starts
			local way = info[5] * age
			local thick = one.thick * math.sin(math.pi * math.min(1, age / one.lasts)) ^ 0.5
			one.head.WorldPosition, one.tail.WorldPosition = one.from + WAY * way, one.from + WAY * math.max(0, way - info[4])
			one.beam.Width1 = thick
		end
	end)
end

return StarRain
