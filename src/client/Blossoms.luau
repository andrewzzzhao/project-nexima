-- Petals of a cherry tree: many that a shot tears along, and one that sails down to somebody and stays with them for a while.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Effects = require(script.Parent.Effects)
local Models = ReplicatedStorage.Shared.Models

local Blossoms = {}

local up, v3 = Vector3.yAxis, Vector3.new
local PINK = Color3.fromRGB(226, 112, 162) -- much darker than it looks: by day the light makes anything paler plain white
local LONG = 0.28 -- studs, of one that is there to be looked at: less than her palm
local SPREAD = 0.3 -- how far each half of a petal leans to its side, as an angle
local SWINGS, WIDE = 1.5, 0.6 -- how often it swings from side to side on its way, and how far
local LEAVES = 0.9 -- seconds until the wind has carried it off
local random = Random.new()

local function between(low, high) return random:NextNumber(low, high) end

-- Drops of water that are pressed flat, because those are round at one end and pointed at the other. Two of them that spread from the
-- same point are a petal with a notch. Its flat side looks along Z.
local function fold(long, holder)
	local layers = {}
	for k, layer in { { 1, 0.05, PINK, SPREAD }, { 1, 0.05, PINK, -SPREAD } } do
		local part = Models.Water.Drop:Clone()
		part:ClearAllChildren()
		part.Material, part.Color = Enum.Material.SmoothPlastic, layer[3]
		part.Parent = holder
		local size = v3(0.56 * layer[1], layer[1], layer[2]) * long
		layers[k] = { part = part, size = size, off = CFrame.new(0, long / 2, 0) * CFrame.Angles(0, 0, layer[4]) * CFrame.new(0, -size.Y / 2, 0) }
	end
	return layers
end

-- Single petals, each of them smaller than a hand, that tumble through the air and get slower. place: where they come from, looking
-- the way they fly. speed: in studs a second, how fast they are at first
function Blossoms.scatter(place, count, speed, seconds)
	local holder, list, parts, places = Effects.makePart(place, Vector3.one, seconds + 0.1), {}, {}, {}
	for i = 1, count do
		list[i] = {
			off = v3(math.cos(i * 2.4), math.sin(i * 2.4), 0) * between(0.35, 1.2), speed = speed * between(0.45, 1), late = between(0, 0.1),
			axis = random:NextUnitVector(), spin = between(4, 9), phase = between(0, 6), layers = fold(between(0.22, 0.34), holder),
		}
		for _, layer in list[i].layers do
			table.insert(parts, layer.part)
			table.insert(places, place)
		end
	end
	task.spawn(Effects.animate, seconds, function(t)
		local n = 0
		for _, petal in list do
			local time = math.max(0, t * seconds - petal.late)
			local gone = 1 - math.exp(-3 * time)
			local sway = v3(math.sin(petal.phase + time * 3.1), 0.4 * math.cos(petal.phase + time * 4), math.cos(petal.phase + time * 2.3)) * 0.35 * gone
			local at = CFrame.new(place * (petal.off * (1 + 0.8 * gone) - Vector3.zAxis * petal.speed / 3 * gone) + sway - up * 0.7 * time ^ 2) * CFrame.fromAxisAngle(petal.axis, petal.phase + petal.spin * time)
			for _, layer in petal.layers do
				n += 1
				places[n] = at * layer.off
			end
			if t > 0 and t < 0.8 then continue end
			for _, layer in petal.layers do layer.part.Size = layer.size * math.clamp((1 - t) / 0.2, 0.05, 1) end
		end
		workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

-- One petal that needs so many seconds to sail down, swinging from side to side like a boat, and lies there until the wind takes it
-- along again: when the function that this returns is called. there: says where it lies, or nil once that is gone. from: where it
-- comes from, seen from there.
function Blossoms.land(there, from, seconds)
	local goal = there()
	if not goal then return function() end end
	local holder = Effects.makePart(CFrame.new(goal + from), Vector3.one)
	local layers = fold(LONG, holder)
	local flat = v3(from.X, 0, from.Z).Unit
	local across = flat:Cross(up)
	local time, left = 0, nil
	task.spawn(function()
		repeat
			goal = there() or goal
			local rest = math.max(0, 1 - time / seconds)
			local swing, high = math.sin((1 - rest) * SWINGS * 2 * math.pi), math.sqrt(rest)
			local at = goal + from * v3(rest, rest ^ 1.2, rest) + (across * swing + up * 0.4 * swing * swing) * WIDE * high
			local bank = swing * high * 0.8
			if rest == 0 then -- it rocks on what it has come to rest on
				local since = time - seconds
				bank = 0.35 * math.exp(-4 * since) * math.sin(11 * since)
			end
			local size, spin = math.min(1, time / 0.15), 0
			if left then
				local since = time - left
				at += (flat + up * 0.7) * (1.4 * since + 5 * since * since) + across * math.sin(since * 9) * 0.3 * since
				size, spin = math.clamp((LEAVES - since) / 0.3, 0, 1), since * 8
			end
			-- Its flat side looks half up and half at us, or one would only see an edge
			local seen = (workspace.CurrentCamera.CFrame.Position - at).Unit + up * 0.5
			local place = CFrame.lookAlong(at, seen) * CFrame.Angles(bank * 0.7 + spin * 0.6, 0, 1.2 + rest * 1.8 + bank + spin)
			for _, layer in layers do layer.part.Size, layer.part.CFrame = layer.size * math.max(0.05, size), place * layer.off end
			time += RunService.PreRender:Wait()
		until left and time > left + LEAVES or not there()
		holder:Destroy()
	end)
	return function() left = left or time end
end

return Blossoms
