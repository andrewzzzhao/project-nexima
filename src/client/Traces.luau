-- What a strong blow leaves on the floor for some seconds: burnt stone with embers in it, frost, a burn that still crackles, stars,
-- cracks full of darkness. In the end it doesn't fade but falls to pieces.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Effects = require(script.Parent.Effects)
local Strokes = require(script.Parent.Strokes)

local Traces = {}

local MOST, SECONDS, AGAIN = 8, 3, 1.2 -- how many there can be at a time, how long they stay, and when a new one can take the place of an old one
local LOW = 0.075 -- how high over the floor the lowest picture lies, in studs. Each one after it is a bit higher
local FLAT, up = CFrame.Angles(math.pi / 2, 0, 0), Vector3.yAxis
local rgb, WHITE = Color3.fromRGB, Color3.new(1, 1, 1)
local random = Random.new()

-- The drawn star of a blow is a film of sixteen pictures: it grows until the fourth one, and from there on it breaks apart.
local PICTURE, WHOLE, GONE = Vector2.new(256, 256), 4, 15

-- The layers of each kind, from below: how large, in which colour, how clear, and from when to when it breaks apart. crack: the skin
-- of cracks in the floor, and how large they are. bits: { kind of particle, colour, size, seconds between two }. stars: how many
local KINDS = {
	Fire = function(color)
		return { { 1, rgb(32, 12, 30), 0.1, 2, SECONDS }, { 0.62, rgb(150, 26, 34), 0, 0.9, 2.2 }, { 0.46, color, 0, 0.5, 1.6 }, { 0.26, rgb(255, 232, 170), 0, 0.15, 0.8 }, bits = { "flame", color, 0.26, 0.22 } }
	end,
	Ice = function(color)
		return { { 1, color:Lerp(rgb(60, 110, 220), 0.5), 0.3, 2.1, SECONDS }, { 0.82, color:Lerp(WHITE, 0.72), 0.12, 1.8, 2.8 }, { 0.4, WHITE, 0, 1.3, 2.3 }, bits = { "sparkle", color, 0.3, 0.3 } }
	end,
	Lightning = function(color)
		return { { 0.86, rgb(24, 12, 46), 0.12, 2, SECONDS }, { 0.4, color, 0, 0.3, 1.1 }, crack = { "Gem", 0.62 }, bits = { "bolt", color, 0.34, 0.42 } }
	end,
	Light = function(color)
		return { { 0.8, color, 0.45, 0.8, 2 }, { 0.44, color:Lerp(WHITE, 0.6), 0.1, 0.4, 1.4 }, stars = 7 }
	end,
	Void = function(color)
		return { { 1, rgb(20, 8, 46), 0.08, 2, SECONDS }, { 0.5, color, 0.1, 0.4, 1.5 }, crack = { "Gem", 0.7 }, bits = { "wisp", rgb(52, 22, 104), 0.3, 0.26 } }
	end,
}

local function lying(place, size, image, color, clear)
	local part, labels = Effects.picture(place, size, image, color, 1)
	labels[2].Parent:Destroy() -- nobody sees it from below
	labels[1].ImageTransparency = clear
	return part, labels[1]
end

local all = {} -- the oldest one first: { part, ground, size, since }

local function forget(trace)
	local at = table.find(all, trace)
	if at then table.remove(all, at) end
	trace.part:Destroy()
end

-- ground: where. size: how wide it is, in studs. In a quick row of blows on the same spot only the first and larger ones count.
function Traces.leave(ground, element, color, size)
	for _, trace in table.clone(all) do
		if (trace.ground - ground).Magnitude > 1.5 then continue end
		if os.clock() - trace.since < AGAIN and size <= trace.size then return end
		forget(trace)
	end
	if #all >= MOST then forget(all[1]) end
	local kind = KINDS[element](color)
	local holder, layers, stars = Effects.makePart(CFrame.new(ground + up * 0.3), Vector3.new(size * 0.5, 0.2, size * 0.5)), {}, {}
	local trace = { part = holder, ground = ground, size = size, since = os.clock() }
	table.insert(all, trace)
	for i, layer in ipairs(kind) do
		local place = CFrame.new(ground + up * (LOW + i * 0.012)) * CFrame.Angles(0, random:NextNumber(0, 6), 0) * FLAT
		local part, label = lying(place, size * layer[1], Images.impact, layer[2], layer[3])
		label.ImageRectSize, part.Parent = PICTURE, holder
		layers[i] = { label = label, from = layer[4], to = layer[5] }
	end
	for i = 1, kind.stars or 0 do
		local angle, far = i * 2.4, size * 0.5 * math.sqrt(i / kind.stars) * random:NextNumber(0.8, 1.15)
		local place = CFrame.new(ground + Vector3.new(math.cos(angle) * far, LOW + 0.05, math.sin(angle) * far)) * CFrame.Angles(0, random:NextNumber(-0.3, 0.3), 0) * FLAT
		local part = lying(place, 0.05, Images.sparkle, color:Lerp(WHITE, 0.45), 0)
		part.Parent = holder
		stars[i] = { part = part, size = random:NextNumber(2.2, 3.8), ends = random:NextNumber(1.6, SECONDS) }
	end
	if kind.crack then Strokes.crack(ground, kind.crack[1], color, size * kind.crack[2], SECONDS) end

	local bits = kind.bits
	local due = 0.3
	task.spawn(Effects.animate, SECONDS, function(t)
		local time = t * SECONDS
		if holder.Parent then
			for _, layer in layers do
				local picture = time < layer.from and math.min(WHOLE, 1 + time // 0.03) or math.floor(WHOLE + (GONE - WHOLE) * math.min(1, (time - layer.from) / (layer.to - layer.from)))
				if picture ~= layer.picture then
					layer.picture, layer.label.ImageRectOffset = picture, Vector2.new((picture - 1) % 4, (picture - 1) // 4) * PICTURE
					layer.label.Visible = picture < GONE
				end
			end
			for _, star in stars do
				local wide = star.size * math.clamp(time / 0.14, 0.02, 1) * math.clamp((star.ends - time) / 0.25, 0, 1)
				star.part.Size = Vector3.new(math.max(0.05, wide), math.max(0.05, wide), 0.05)
			end
			if bits and time >= due and time < SECONDS - 0.8 then
				due = time + bits[4]
				local angle, far = random:NextNumber(0, 6.3), size * random:NextNumber(0.16, 0.36)
				Effects.burst(ground + Vector3.new(math.cos(angle) * far, 0.35, math.sin(angle) * far), bits[1], bits[2], 1, bits[3], 0)
			end
		end
		if t == 1 and holder.Parent then forget(trace) end
	end)
end

return Traces
