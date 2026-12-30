--[[
How the 4-star heroes answer a wish: every one of them in a picture of their own, in one take. What they do in it is in WishPoses.

An entrance has: turn (how far they stand turned, in degrees; 0 is towards us), right (true: the name is on the right, because
the hero stands on the left), named (after how many seconds one reads it), views and happens.
views { when, from, at, fov, seconds, style }: the first one is a cut, and the camera glides on to the others from that moment.
happens { when, function(set, hero, color) }: what else there is, besides the cues of the act.
Everything is seen from where the hero stands in the end. The camera looks along +Z, so a higher X is further left.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local CameraRig = require(script.Parent.CameraRig)
local Effects = require(script.Parent.Effects)
local Strokes = require(script.Parent.Strokes)
local WaterFx = require(script.Parent.WaterFx)
local WishPoses = require(script.Parent.WishPoses)

local rgb, v3, up = Color3.fromRGB, Vector3.new, Vector3.yAxis
local WHITE = Color3.new(1, 1, 1)
local STYLE = Enum.EasingStyle

local entrances = {}

-- Small flames along the outer half of a blade, and a glow that cools down on it. Effects.burn has sparks as well, and they would
-- fly before his face.
local function kindle(set, weapon, color)
	local tip, base = weapon.Tip, weapon.Base
	local glow = Effects.tail(weapon, tip.Position, base.Position - tip.Position, 0.8, rgb(255, 170, 84), 0.3)
	Effects.tween(glow, 2, { Width0 = 0, Width1 = 0 })
	local edge = Effects.makePart(weapon.CFrame, v3(0.2, 0.2, (tip.Position - base.Position).Magnitude * 0.5))
	edge.Parent = set.folder
	local flames = Effects.emitter("flame", color, 0.13)
	flames.Lifetime, flames.Speed, flames.LockedToPart = NumberRange.new(0.2, 0.36), NumberRange.new(0, 0.6), true
	flames.Rate, flames.ZOffset, flames.Enabled, flames.Parent = 34, -0.2, true, edge
	set:alive(function()
		if tip:IsDescendantOf(workspace) then edge.CFrame = CFrame.lookAt(base.WorldPosition:Lerp(tip.WorldPosition, 0.75), tip.WorldPosition) end
	end)
end

-- From below, and the sword stops right before the lens. The fire that it has drawn around him stands behind him
entrances.Kai = {
	turn = 0, right = true, named = 0.66,
	views = {
		{ 0, v3(-1.5, 2, -8.6), v3(-1.3, 3.2, 0), 54 },
		{ 0.1, v3(-1, 2, -6.2), v3(-1.5, 3.5, 0), 48, 0.42, STYLE.Quint },
		{ 0.7, v3(-0.8, 2.1, -5.7), v3(-1.4, 3.55, 0), 44, 3 },
	},
	happens = {
		{ 0.22, function(set, _, color) set:fire(color, 4.4, 0.65) end },
		{ 0.46, function(set, hero, color)
			CameraRig.shake = 0.5
			local tip = hero.model.Weapon.Tip
			Strokes.glint(function() return tip.WorldPosition end, rgb(255, 214, 150), 1.5, 0.3)
			kindle(set, hero.model.Weapon, color)
		end },
	},
}

-- From behind. Mist, one cut through it, and a look over his shoulder
entrances.Sable = {
	turn = -110, named = 0.86,
	views = {
		{ 0, v3(2.6, 4.5, -8), v3(1, 3.9, 0), 46 },
		{ 0.12, v3(1.5, 4.55, -6.6), v3(1.4, 4.1, 0), 44, 0.6, STYLE.Quint },
		{ 0.8, v3(1.2, 4.75, -5.1), v3(1.4, 4.4, 0), 40, 3 },
	},
	happens = {
		{ 0, function(set, _, color) Strokes.wisps(set:at(0.6, 0, 2.4), color:Lerp(rgb(60, 40, 130), 0.4), 9, 9, 6, 0.9) end },
		{ 0.2, function(set, _, color)
			Strokes.slit(function() return CFrame.new(set:at(0.4, 4.4, 1.6)) * CFrame.Angles(0, math.pi, math.rad(-7)) end, color:Lerp(WHITE, 0.6), 15, 0.16, 0.42, { hang = 0.3, grow = 0.3 })
			Effects.burst(set:at(0.4, 4.4, 1.6), "sparkle", color, 12, 0.35)
		end },
	},
}

-- Nothing but his shield. It sinks, and there are his eyes
entrances.Bram = {
	turn = 0, named = 1.02,
	views = {
		{ 0, v3(0, 4, -4.8), v3(0, 3.6, 0), 46 },
		{ 0.05, v3(0.35, 4.85, -4.1), v3(0.2, 4.8, 0), 43, 0.6, STYLE.Sine },
		{ 0.72, v3(1, 3.6, -7.1), v3(0.9, 3.8, 0), 42, 0.44, STYLE.Quint },
		{ 1.2, v3(0.9, 3.9, -6.4), v3(0.8, 4, 0), 42, 3 },
	},
	happens = {
		{ 0.16, function(_, hero) Strokes.glint(hero.model.LeftHand.Position + v3(0.7, 1.2, -0.8), rgb(214, 244, 255), 2, 0.4) end },
		{ 0.98, function(set, hero, color)
			CameraRig.shake = 0.7
			local foot = hero.model.LeftHand.Position * v3(1, 0, 1) + up * set.middle.Y
			Effects.shockwave(foot + up * 0.12, color:Lerp(WHITE, 0.4), 13, 0.6)
			Effects.dustRing(foot, 6, 0.6, 10, rgb(214, 236, 255))
			Effects.burst(foot + up * 0.6, "shard", rgb(190, 234, 255), 10, 0.4)
		end },
	},
}

-- From above: her foot touches the water, and light runs out from there
entrances.Mira = {
	turn = 0, named = 0.94,
	views = {
		{ 0, v3(3.4, 13.4, -7), v3(0.6, 3.4, 0), 44 },
		{ 0.1, v3(1.5, 10.6, -6.6), v3(1.15, 2.7, 0.2), 40, 0.6, STYLE.Quint },
		{ 0.8, v3(1.1, 9.6, -6.5), v3(1.05, 3.3, 0), 37, 3 },
	},
	happens = {
		{ 0, function(set, _, color)
			-- What the water shows of her: her light hair and dress, and the stars around it
			for _, info in { { 1.5, 4.6, rgb(214, 236, 255), 0.5, -2.6 }, { 0.8, 2.6, WHITE, 0.45, -1.7 } } do set:lay("glow", 0, info[5], info[1], info[2], info[3], 1, info[4]) end
			set.crown = WaterFx.splash(set.folder, set.middle + up * 0.08, color:Lerp(rgb(150, 210, 255), 0.5), 2.6, 0.3)
		end },
		{ 0.4, function(set, _, color)
			task.spawn(set.crown, 0.95, true)
			for i = 0, 2 do
				task.delay(i * 0.13, function()
					if not set.folder.Parent then return end
					local ring, labels = Effects.picture(CFrame.new(set:at(0, 0.1 + i * 0.02, 0)) * CFrame.Angles(math.pi / 2, 0, 0), 1.4, Images.ring, color:Lerp(WHITE, 0.45), 2.4, 1.4)
					ring.Parent = set.folder
					Effects.tween(ring, 1.2, { Size = v3(17 - i * 3, 17 - i * 3, 0.05) })
					for _, label in labels do Effects.tween(label, 1.2, { ImageTransparency = 1 }, STYLE.Quad, Enum.EasingDirection.In) end
				end)
			end
			Effects.burst(set:at(0, 0.5, 0), "sparkle", color, 16, 0.4)
		end },
	},
}

-- Out of the sky, and right before the lens the hammer comes down
entrances.Tolly = {
	turn = 0, named = 0.96,
	views = {
		{ 0, v3(0.9, 2.7, -9.4), v3(0.5, 5, 0), 60 },
		{ 0.2, v3(0.8, 2.7, -8.6), v3(0.4, 2.9, 0), 58, 0.22, STYLE.Quad },
		{ 0.6, v3(1.6, 3.3, -7.2), v3(1.8, 3.75, 0), 45, 0.46, STYLE.Quint },
		{ 1.1, v3(1.45, 3.4, -6.4), v3(1.7, 3.95, 0), 44, 3 },
	},
	happens = {
		{ 0.42, function(set, _, color)
			CameraRig.shake = 1.4
			local at = set:at(0, 0.1, -4)
			Effects.shockwave(at, color:Lerp(WHITE, 0.3), 20, 0.6)
			Effects.dustRing(at, 9, 0.8, 12, rgb(255, 214, 170))
			Effects.burst(at + up * 0.6, "star", rgb(255, 224, 130), 8, 0.6)
			Effects.burst(at + up * 0.4, "sparkle", color, 16, 0.6)
			for i, x in { 7, -6 } do task.delay(0.08 * i, Strokes.bloom, set:at(x, 9 + i, 12), i == 1 and rgb(255, 150, 90) or rgb(255, 120, 170), 8, 1.1, rgb(255, 232, 170)) end
		end },
	},
}

-- A thin bolt that gets thinner on its way, white in a violet light, with two branches. It is there twice, on another way each
-- time. width: in studs, where it begins.
local function bolt(set, from, to, color, width)
	local random = Random.new()
	local function draw(holder, a, b, wide, steps, off)
		local last, corners = nil, {}
		for i = 0, steps do
			local point = Instance.new("Attachment")
			point.Position = a:Lerp(b, i / steps) + (i > 0 and i < steps and random:NextUnitVector() * off or Vector3.zero)
			point.Parent = holder
			corners[i] = point.Position
			for _, layer in last and { { 3.4, color, 0.45 }, { 1, color:Lerp(WHITE, 0.85), 0 } } or {} do
				local beam = Instance.new("Beam")
				beam.Attachment0, beam.Attachment1, beam.FaceCamera, beam.Segments = last, point, true, 1
				beam.Width0, beam.Width1 = wide * layer[1] * (1.06 - (i - 1) / steps), wide * layer[1] * (1.06 - i / steps)
				beam.Color, beam.Transparency = ColorSequence.new(layer[2]), NumberSequence.new(layer[3])
				beam.LightEmission, beam.LightInfluence, beam.Brightness, beam.ZOffset = 0.4, 0, 1.3, layer[1] == 1 and 0.05 or 0
				beam.Parent = holder
			end
			last = point
		end
		return corners
	end
	for flicker = 0, 1 do
		task.delay(flicker * 0.09, function()
			if not set.folder.Parent then return end
			local holder = Effects.makePart(CFrame.new(from), Vector3.one, 0.09 + 0.08 * flicker)
			local way = to - from
			local corners = draw(holder, Vector3.zero, way, width * (1 - 0.25 * flicker), 11, way.Magnitude * 0.028)
			for i, k in { 3, 6 } do
				local out = (way.Unit + random:NextUnitVector() * 0.7).Unit * way.Magnitude * 0.2
				draw(holder, corners[k], corners[k] + out, width * (0.6 - 0.1 * i), 4, way.Magnitude * 0.02)
			end
		end)
	end
end

-- In from the right like lightning, and she only just comes to a stop
entrances.Juno = {
	turn = 0, right = true, named = 0.8,
	views = {
		{ 0, v3(-5.4, 3.3, -9.4), v3(-6.2, 3, 0), 56 },
		{ 0.1, v3(-1.6, 3.5, -8.2), v3(-1.9, 3.5, 0), 48, 0.44, STYLE.Quart },
		{ 0.7, v3(-1.3, 3.6, -7.2), v3(-1.9, 3.75, 0), 46, 0.5, STYLE.Quint },
		{ 1.2, v3(-1.15, 3.7, -6.2), v3(-1.75, 4, 0), 43, 3 },
	},
	happens = {
		{ 0.04, function(set, _, color)
			for i, y in { 1.3, 2.9, 4.3 } do bolt(set, set:at(-24, y + 1, 1.2), set:at(-1, y, 0.8), color:Lerp(WHITE, 0.08 * i), 0.13) end
		end },
		{ 0.34, function(set, _, color)
			CameraRig.shake = 0.6
			Effects.dustRing(set:at(0.8, 0, 0), 6, 0.6, 9, rgb(214, 196, 255))
			Effects.burst(set:at(1, 0.4, 0), "bolt", color, 6, 0.8)
		end },
		{ 0.62, function(set, hero, color) -- one letter out of the storm is for whoever is looking: it comes to her hand and stays there
			local hand, from, began = hero.model.LeftHand, set:at(-9, 9, 6), os.clock()
			local edge, back = Strokes.new("Letter", "Letter", color:Lerp(WHITE, 0.5))
			local face, front = Strokes.new("Letter", "Letter", WHITE)
			back.Parent.Parent, front.Parent.Parent = set.folder, set.folder
			set:alive(function()
				if not hand:IsDescendantOf(workspace) then return end
				local t = math.min(1, (os.clock() - began) / 0.42)
				local held = hand.Position + v3(-0.42, 0.02, -0.3)
				local place = from:Lerp(held, 1 - (1 - t) ^ 2) + up * 1.6 * math.sin(t * math.pi)
				local spot = CFrame.lookAt(place, workspace.CurrentCamera.CFrame.Position) * CFrame.Angles(0, (1 - t) * 9, (1 - t) * 5 - 0.2)
				edge(spot * CFrame.new(0, 0, 0.06), 0.68, 0, 1)
				face(spot, 0.6, 0, 0)
			end)
			task.delay(0.42, function() if set.folder.Parent then bolt(set, set:at(-9, 12, 8), hand.Position + v3(-0.4, 0.3, 0.6), color, 0.08) end end)
		end },
	},
}

-- For whoever has none
local anybody = {
	turn = 12, named = 0.7,
	views = { { 0, v3(3, 3.2, -10.4), v3(0.8, 3.9, 0), 46 }, { 0.1, v3(1.7, 3.4, -7.4), v3(1.86, 3.8, 0), 44, 0.6, STYLE.Quint }, { 0.75, v3(1.6, 3.4, -7), v3(1.8, 3.85, 0), 44, 3 } },
	happens = {},
}

local WishEntrances = {}

-- A hero comes into their place (see WishPlaces). Returns their entrance.
function WishEntrances.play(hero, set, color)
	local plan = entrances[hero.id] or anybody
	hero:place(CFrame.new(set.middle) * CFrame.Angles(0, math.rad(plan.turn), 0))
	if entrances[hero.id] then WishPoses.play(hero, "enter", true) else hero:play("turn", true, true) end
	local function at(seconds, call)
		if seconds == 0 then return call() end
		task.delay(seconds, function()
			if set.folder.Parent then call() end -- they have gone on meanwhile
		end)
	end
	for _, view in plan.views do
		at(view[1], function() CameraRig.look(set.middle + view[2], set.middle + view[3], view[4], view[5], view[6] or STYLE.Sine) end)
	end
	for _, happens in plan.happens do at(happens[1], function() happens[2](set, hero, color) end) end
	return plan
end

return WishEntrances
