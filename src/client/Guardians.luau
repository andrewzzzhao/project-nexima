-- What sets a guardian apart from the enemy whose body it has (see look in Data.Enemies): how big it is, the colour over its
-- surface, its own light, and what floats around it. How it fights is in EnemyMoves, and how it comes and goes in GuardianScenes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Effects = require(script.Parent.Effects)
local HarborGear = require(script.Parent.HarborGear)
local follow = require(script.Parent.Spring)
local Pieces = ReplicatedStorage.Shared.Models.Strokes

local Guardians = {}

local v3, turned, rad = Vector3.new, CFrame.Angles, math.rad
local HEAVY = 0.4 -- how much longer everything takes somebody twice as big
local SNAP = 0.1 -- seconds that a blade of the crown needs to open
local random = Random.new()

-- What goes along with which body, and what it hangs on. Every piece: its shape and skin, how big it is in the studs of a body
-- that isn't enlarged, where it is seen from the bone it goes with, and where it is while the guardian gathers its strength.
local CREST, CROWN = {}, {}
for i = -2, 2 do -- crystals behind the shoulders of the golem, like the points of a crown
	local far = math.abs(i)
	table.insert(CREST, {
		on = "Chest", shape = far == 1 and "Twins" or "Fang", skin = "Gem", size = 0.8 - 0.1 * far,
		at = CFrame.new(1.25 * i, 3 - 0.42 * far, 1.8) * turned(rad(-10), 0, rad(-21 * i)), open = CFrame.new(1.65 * i, 3.9 - 0.5 * far, 1.9) * turned(rad(-6), 0, rad(-29 * i)),
	})
end
for i = -3, 3 do -- a crown of black and red blades around the hood
	local angle, far = rad(27 * i), math.abs(i)
	table.insert(CROWN, {
		on = "Head", shape = "Fang", skin = far % 2 == 0 and "Gem" or "Void", size = 0.62 - 0.09 * far, wide = 0.36,
		at = CFrame.new(1.15 * math.sin(angle), 1.2 + 1.05 * math.cos(angle), 0.75) * turned(rad(-8), 0, -angle), open = CFrame.new(1.9 * math.sin(angle), 1.5 + 1.8 * math.cos(angle), 0.85) * turned(rad(-4), 0, -angle),
	})
end
for side = -1, 1, 2 do -- and dark blades behind its back, like wings
	for i = 1, 3 do
		table.insert(CROWN, {
			on = "Chest", shape = "Sickle", skin = "Void", size = 1.9 - 0.28 * i,
			at = CFrame.new(side * (0.9 + 0.35 * i), 1.5 - 0.95 * i, 1.7) * turned(rad(78), rad(side * 10 * i), rad(side * (24 + 16 * i))), open = CFrame.new(side * (1.7 + 0.5 * i), 2.2 - 1.05 * i, 1.8) * turned(rad(84), rad(side * 14 * i), rad(side * (40 + 24 * i))),
		})
	end
end
for _, piece in CROWN do -- folded, the blades of the crown stand side by side, like the bud of a flower
	if piece.on == "Head" then piece.shut = CFrame.new(piece.at.X * 0.16, 1.75 - 0.1 * math.abs(piece.at.X), 0.9) * turned(rad(-10), 0, rad(-3 * piece.at.X)) end
end
for _, piece in CREST do piece.shut = CFrame.new(piece.at.X * 0.4, 0.6, 1.5) * turned(rad(-4), 0, 0) end -- and the crystals are behind its back
local ADORNMENTS = { ShardGolem = CREST, DriftShade = CROWN }

-- A small lamp that hangs before a white mask and shines on nothing else, or it would be as red as all that is around it. Its colour
-- makes up for the one that lies over the whole body.
local function maskLight(enemy, color)
	local size, place = enemy.size, Instance.new("Attachment")
	local lamp = Instance.new("SpotLight")
	lamp.Color, lamp.Brightness, lamp.Range, lamp.Angle, lamp.Shadows, lamp.Face = color, 1.3, 4.4 * size, 58, false, Enum.NormalId.Front
	lamp.Parent, place.Parent = place, enemy.part
	return { update = function()
		local mask = enemy.now.Mask
		lamp.Enabled = not enemy.loose.Mask and not enemy.gone
		place.CFrame = enemy.offset:ToObjectSpace(CFrame.lookAt(mask * v3(0, 0.5, -2.6) * size, mask * v3(0, 0, -0.2) * size))
	end }
end

-- Makes the body of an enemy bigger and gives it its colours, once, before anybody sees it: while a battle goes on its look has
-- to stay as it is, or all bodies would be drawn late. def: its entry in Data.Enemies
function Guardians.dress(enemy, def)
	local look = def.look
	local part, size = enemy.part, look.scale
	enemy.size, enemy.slow = size, 1 + HEAVY * (size - 1)
	enemy.tint, enemy.tone, enemy.heart = look.cloth or look.color, look.glow, look.glow
	part.Size *= size -- the bones stay where they were
	part.PivotOffset = part.PivotOffset.Rotation + part.PivotOffset.Position * size
	enemy.offset = part.PivotOffset:Inverse()
	for _, bone in part:GetChildren() do
		if bone:IsA("Bone") then bone.Position *= size end
	end
	local surface, old, new = enemy.surface, enemy.kind.lamp.color, look.glow
	local r, g, b = new.R / old.R, new.G / old.G, new.B / old.B -- what makes the old light into the new one
	local most = math.max(r, g, b)
	surface.Color, surface.EmissiveTint = enemy.tint, Color3.new(r / most, g / most, b / most)
	surface.EmissiveStrength *= math.min(most, 2)
	enemy.outline.OutlineColor = look.glow:Lerp(Color3.new(0, 0, 0), 0.78)
	Guardians._adorn(enemy, look, ADORNMENTS[def.body])
	if def.body == "ShardGolem" then enemy.gear = HarborGear.new(enemy) end
	if look.mask then enemy.gear = maskLight(enemy, look.mask) end
end

-- What floats around it follows its body a little late. It spreads as soon as the body shines, and stays like that once
-- enemy.raging is true.
function Guardians._adorn(enemy, look, list)
	local pieces, opened, now = {}, 0, 0
	for i, info in list do
		local form = Pieces[info.shape]
		local part, surface = form:Clone(), Pieces.Skins[info.skin]:Clone()
		surface.Color = info.skin == "Gem" and look.glow or look.color
		surface.Parent = part
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, true
		local stretch = v3(info.wide or 1, 1, info.wide or 1) * info.size * look.scale
		part.Size = form.Size * stretch
		part.Parent = enemy.model
		pieces[i] = { part = part, info = info, foot = CFrame.new(form.PivotOffset.Position * -stretch), spring = {}, since = -1 }
	end
	-- For its entrance: all of that is folded, until its pieces snap open, one at a time. i: from its right to its left
	function enemy.fold()
		for _, piece in pieces do piece.since = piece.info.shut and math.huge or -1 end
	end
	function enemy.unfold(i)
		pieces[i].since = now
		return pieces[i].part
	end
	-- How far above its spot the highest of them ends, in studs
	function enemy.peak()
		local high = 0
		for _, piece in pieces do
			local place = enemy.raging and piece.info.open or piece.info.at
			high = math.max(high, (enemy.rest[piece.info.on].Y + place.Y) * enemy.size + place.UpVector.Y * piece.part.Size.Y)
		end
		return high
	end
	function enemy.adorn(glow, dt)
		now += dt
		local goal = enemy.raging and 1 or math.clamp((glow - 1.1) / 1.4, 0, 1)
		opened += (goal - opened) * (1 - math.exp(-dt * 7))
		for i, piece in pieces do
			if piece.lost then continue end
			local info = piece.info
			local place, out = info.at:Lerp(info.open, opened), math.clamp((now - piece.since) / SNAP, 0, 1)
			if out < 1 then place = info.shut:Lerp(place, TweenService:GetValue(out, Enum.EasingStyle.Back, Enum.EasingDirection.Out)) end
			local seat = enemy:worldFrame(enemy.now[info.on] * place * CFrame.new(0, 0.09 * math.sin(now * 1.7 + i * 1.3), 0))
			local at = follow(piece.spring, seat.Position, dt, out < 1 and 60 or 17, 0.55, 0.8)
			piece.part.CFrame = if enemy.gone then CFrame.new(enemy.gone) else seat.Rotation * piece.foot + at
		end
		if enemy.gear then enemy.gear:update(glow, dt) end
	end
	-- Nothing holds them any more: they fall to the ground like all else that was part of it. only: just this one, and it flies further
	function enemy.shed(only, hard)
		for i, piece in pieces do
			if piece.lost or only and i ~= only then continue end
			piece.lost = true
			local at = enemy:seenFrame(piece.part.CFrame)
			piece.part.Size /= enemy.size -- scatter makes it as large as the enemy is
			local push = only and (at.UpVector * random:NextNumber(11, 15) + v3(0, 5, random:NextNumber(-3, 5))) * (hard or 1) or v3(at.X * random:NextNumber(1, 2.4), random:NextNumber(2, 9), random:NextNumber(-7, 3))
			enemy:scatter(piece.part, at, push, random:NextUnitVector() * random:NextNumber(3, 8))
			enemy.loose[piece.part].slim = true
		end
	end
end

return Guardians
