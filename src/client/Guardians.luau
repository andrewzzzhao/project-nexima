-- What sets a guardian apart from the enemy whose body it has (see look in Data.Enemies): how big it is, the colour over its
-- surface, its own light, and what floats around it. Its moves are those of that enemy, too, and fit its size (see EnemyMoves).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Effects = require(script.Parent.Effects)
local follow = require(script.Parent.Spring)
local Pieces = ReplicatedStorage.Shared.Models.Strokes

local Guardians = {}

local v3, turned, rad = Vector3.new, CFrame.Angles, math.rad
local HEAVY = 0.4 -- how much longer everything takes somebody twice as big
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
local ADORNMENTS = { ShardGolem = CREST, DriftShade = CROWN }

-- Makes the body of an enemy bigger and gives it its colours, once, before anybody sees it: while a battle goes on its look has
-- to stay as it is, or all bodies would be drawn late. def: its entry in Data.Enemies
function Guardians.dress(enemy, def)
	local look = def.look
	local part, size = enemy.part, look.scale
	enemy.size, enemy.slow = size, 1 + HEAVY * (size - 1)
	enemy.tint, enemy.tone, enemy.heart = look.color, look.glow, look.glow
	part.Size *= size -- the bones stay where they were
	part.PivotOffset = part.PivotOffset.Rotation + part.PivotOffset.Position * size
	enemy.offset = part.PivotOffset:Inverse()
	for _, bone in part:GetChildren() do
		if bone:IsA("Bone") then bone.Position *= size end
	end
	local surface, old, new = enemy.surface, enemy.kind.lamp.color, look.glow
	local r, g, b = new.R / old.R, new.G / old.G, new.B / old.B -- what makes the old light into the new one
	local most = math.max(r, g, b)
	surface.Color, surface.EmissiveTint = look.color, Color3.new(r / most, g / most, b / most)
	surface.EmissiveStrength *= math.min(most, 2)
	enemy.outline.OutlineColor = look.glow:Lerp(Color3.new(0, 0, 0), 0.78)
	Guardians._adorn(enemy, look, ADORNMENTS[def.body])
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
		pieces[i] = { part = part, info = info, foot = CFrame.new(form.PivotOffset.Position * -stretch), spring = {} }
	end
	function enemy.adorn(glow, dt)
		now += dt
		local goal = enemy.raging and 1 or math.clamp((glow - 1.1) / 1.4, 0, 1)
		opened += (goal - opened) * (1 - math.exp(-dt * 7))
		for i, piece in pieces do
			local info = piece.info
			local seat = enemy:worldFrame(enemy.now[info.on] * info.at:Lerp(info.open, opened) * CFrame.new(0, 0.09 * math.sin(now * 1.7 + i * 1.3), 0))
			local at = follow(piece.spring, seat.Position, dt, 17, 0.55, 0.8)
			piece.part.CFrame = if enemy.gone then CFrame.new(enemy.gone) else seat.Rotation * piece.foot + at
		end
	end
	-- Nothing holds them any more: they fall to the ground like all else that was part of it.
	function enemy.shed()
		enemy.adorn = nil
		for _, piece in pieces do
			local at = enemy:seenFrame(piece.part.CFrame)
			piece.part.Size /= enemy.size -- scatter makes it as large as the enemy is
			enemy:scatter(piece.part, at, v3(at.X * random:NextNumber(1, 2.4), random:NextNumber(2, 9), random:NextNumber(-7, 3)), random:NextUnitVector() * random:NextNumber(3, 8))
		end
	end
end

return Guardians
