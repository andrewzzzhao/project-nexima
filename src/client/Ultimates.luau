--[[
One short film per hero for their ultimate, with the hero's id as its name. Each takes about 4.3 seconds, inside the
time the server leaves for it (PACE in BattleService). Celeste's is in CelesteMoves. FilmKit explains stage.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Images = require(Shared.Data.Images)
local Outline = require(Shared.Outline)
local Audio = require(script.Parent.Audio)
local Effects = require(script.Parent.Effects)
local FilmKit = require(script.Parent.FilmKit)
local Moves = require(script.Parent.Moves)
local ScreenFx = require(script.Parent.ScreenFx)

local Ultimates = {}

local up = Vector3.yAxis
local WHITE = Color3.new(1, 1, 1)
local random = Random.new()
local v3 = Vector3.new
local near, middle, scatter = FilmKit.near, FilmKit.middle, FilmKit.scatter
local shake, impact, dusk, opening = FilmKit.shake, FilmKit.impact, FilmKit.dusk, FilmKit.opening

-- Kai leaps into the sky and comes down with a comet.
function Ultimates.Kai(stage)
	local scene, unit = stage.scene, stage.unit
	dusk(stage)
	opening(stage)
	local ground = middle(stage.foes)

	scene:pan("front", { near(stage, 5, 1.2, -9), near(stage, 0, 4, 0), 58 }, { near(stage, 5, 1, -9), near(stage, 0, 15, 0), 58 }, 0.3)
	Effects.shockwave(unit.ground + up * 0.2, stage.color, 22)
	Effects.burst(unit.ground + up, "flame", stage.color, 26, 1.6)
	Effects.burst(unit.ground + up, "puff", Color3.fromRGB(230, 200, 210), 8, 1.2)
	Audio.play("whoosh", 0.8)
	scene:move(unit, unit.home + up * 20, 0.26)

	-- High above the enemies, sword raised, with the comet burning behind him
	local sky = CFrame.lookAt(ground + v3(0, 34, 22), ground + v3(0, 30, 0))
	scene:put(unit, sky)
	unit.actor:play("slam", true)
	scene:pan("front", { sky * v3(-3.4, 0.6, -6.5), sky * v3(0, 3.6, 0), 62 }, { sky * v3(-1.4, 0.2, -5.4), sky * v3(0, 4, 0), 50 }, 0.6, Enum.EasingStyle.Quint)
	ScreenFx.speedLines(stage.color, 0.5)
	local comet = Effects.fireball(sky * v3(3, 7, 15), stage.color, stage.deep, 10, 0.5)
	task.wait(0.55)
	comet:Destroy()

	scene:look("behind", ground + v3(15, 3, 19), ground + v3(0, 5, 0), 62)
	unit.actor.outline.Enabled = false
	task.spawn(function() scene:move(unit, CFrame.new(ground + v3(0, 0, 8)) * CFrame.Angles(0, math.pi, 0), 0.32, 0, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end)
	Effects.meteor(ground + v3(-14, 44, -6), ground + up * 2, stage.color, 9, 0.32)
	impact(stage, ground, 14)
	Effects.burst(ground + v3(0, 3, -6), "puff", stage.deep, 7, 1.5)
	for i = 0, 6 do -- behind and beside the enemies, never in front of them
		local angle = math.rad(180 + i * 30)
		Effects.burst(ground + v3(math.cos(angle) * 10, 1, math.sin(angle) * 5), "flame", stage.color, 7, 2)
	end

	-- He gets up in front of the flames
	unit.actor.outline.Enabled = true
	task.wait(0.4)
	scene:pan("behind", { ground + v3(-3.5, 1.8, 17), ground + v3(0, 3.6, 5), 52 }, { ground + v3(-2, 2.4, 18), ground + v3(0, 4, 5), 47 }, 1.2)
	for i = 1, 5 do
		if i == 3 then unit.actor:rest(0.35) end
		for _ = 1, 3 do Effects.burst(ground + v3(random:NextNumber(-11, 11), 0.5, random:NextNumber(-7, -2)), "flame", stage.color, 5, 1.9) end
		task.wait(0.22)
	end
end

-- Mira calls a rain of falling stars down on her friends.
function Ultimates.Mira(stage)
	local scene, unit = stage.scene, stage.unit
	dusk(stage)
	opening(stage)
	local ground = middle(stage.allies)

	unit.actor:play("pray", true)
	scene:solo(nil)
	scene:pan("front", { ground + v3(5, 1.6, -13), ground + v3(0, 9, 0), 66 }, { ground + v3(1, 2.4, -14), ground + v3(0, 6.5, 0), 60 }, 1.5)
	Effects.sigil(ground + up * 19, stage.color, 34, 1.5)
	Effects.sigil(ground + up * 0.15, stage.color, 26, 1.7)
	Audio.play("sparkle", 0.7)
	for i = 1, 24 do
		local spot = scatter(ground, 9)
		task.spawn(function()
			Effects.meteor(spot + v3(-5, 20, -3), spot, stage.color, random:NextNumber(0.35, 0.7), 0.42)
			Effects.burst(spot + up * 0.3, "sparkle", stage.color, 4, 0.8)
			Effects.shockwave(spot + up * 0.15, stage.color, 4, 0.35)
		end)
		if i % 6 == 0 then Audio.play("sparkle", 1 + i * 0.03) end
		task.wait(0.045)
	end
	ScreenFx.flash(stage.color:Lerp(WHITE, 0.7), 0.6, 0.55)
	for _, ally in stage.targets do Effects.pillar(ally.ground + v3(0, 0, 1), stage.color, 4, 22, 0.9) end
	Audio.play("sparkle", 0.6)
	stage.land()
	unit.actor:rest(0.3)
	scene:pan("front", { near(stage, -4.4, 4, -8.5), near(stage, 0, 4, 0), 52 }, { near(stage, -3, 4.4, -7.6), near(stage, 0, 4.2, 0), 46 }, 1.2)
	for _ = 1, 5 do
		Effects.burst(scatter(ground, 7) + up * 4, "sparkle", stage.color, 6, 0.9)
		task.wait(0.22)
	end
end

-- Bram raises a wall of ice around the team.
function Ultimates.Bram(stage)
	local scene, unit = stage.scene, stage.unit
	dusk(stage)
	opening(stage)
	local ground = middle(stage.allies)

	scene:pan("front", { near(stage, -4, 1.2, -6), near(stage, 0, 3.6, 0), 58 }, { near(stage, -3, 1, -5), near(stage, 0, 3, 0), 50 }, 0.8)
	local hit = unit.actor:play("shieldSlam")
	Audio.play("whoosh", 0.6)
	task.wait(hit)
	ScreenFx.impact()
	shake(1.6)
	Audio.play("ice")
	Audio.play("boom", 1.2)
	Effects.shockwave(unit.ground + up * 0.2, stage.color, 40, 0.7)
	Effects.burst(unit.ground + up, "shard", stage.color, 30, 1.3)
	Effects.burst(unit.ground + up, "puff", WHITE, 10, 1.4)
	task.wait(0.22)

	scene:solo(nil)
	scene:pan("front", { ground + v3(13, 5, -21), ground + v3(0, 4, -2), 58 }, { ground + v3(9, 7.5, -22), ground + v3(0, 4, -2), 54 }, 1.6)
	local dome = Effects.makePart(CFrame.new(ground), Vector3.one * 4, 1.9)
	dome.Shape, dome.Material, dome.Color, dome.Transparency = Enum.PartType.Ball, Enum.Material.ForceField, stage.color, 0
	Effects.tween(dome, 0.6, { Size = Vector3.one * 34 }, Enum.EasingStyle.Back)
	for i = 0, 12 do
		local angle = math.rad(200 + i * 11.7)
		local height = 6.5 - 2 * math.sin(i / 12 * math.pi) + (i % 2) * 1.2 -- lowest in the middle, so the team shows behind it
		Effects.crystals(ground + v3(math.cos(angle) * 15, 0, math.sin(angle) * 9), stage.color, height, 1.7 - i * 0.035)
		task.wait(0.035)
	end
	ScreenFx.flash(stage.color:Lerp(WHITE, 0.7), 0.5, 0.5)
	for _, ally in stage.targets do Effects.pillar(ally.ground, stage.color, 5, 14, 0.8) end
	stage.land()
	task.wait(0.5)
	Effects.tween(dome, 0.6, { Transparency = 1 })
	task.wait(0.75)
end

-- Juno rides the lightning from enemy to enemy.
function Ultimates.Juno(stage)
	local scene, unit = stage.scene, stage.unit
	dusk(stage)
	-- Two bolts far enough behind her that they look thin next to her face
	Effects.lightning(near(stage, 14, 40, 6), near(stage, 11, 0, 6), stage.color, 0.5)
	task.delay(0.3, Effects.lightning, near(stage, 1, 40, 16), near(stage, 4, 0, 15), stage.color, 0.5)
	Audio.play("thunder", 1.1)
	opening(stage)
	local ground = middle(stage.foes)

	scene:pan("behind", { ground + v3(16, 5, 15), ground + v3(0, 3, 1), 60 }, { ground + v3(12, 4, 17), ground + v3(0, 3, 0), 52 }, 1.2)
	local hops = {}
	for i = 1, 6 do hops[i] = stage.foes[(i - 1) % #stage.foes + 1] end
	local last = unit.home
	for i, foe in hops do
		local side = i % 2 == 0 and 1 or -1
		local spot = CFrame.lookAt(foe.ground + v3(side * 3.6, 0, 2.6), foe.ground)
		Effects.afterimage(unit.actor.model, stage.color, 0.35)
		Effects.lightning(last.Position + up * 3, spot.Position + up * 3, stage.color, 0.55)
		scene:put(unit, spot)
		unit.actor:play("thrust")
		Effects.slash(CFrame.lookAt(foe.ground + up * 3.4 + v3(0, 0, 1.6), foe.ground + up * 3.4) * CFrame.Angles(0, 0, random:NextNumber(-1, 1)), 7, stage.color)
		Effects.hit(scene:chest(foe), "Lightning", 0.6)
		scene:flash(foe, stage.color)
		Audio.play("slash", 1.1 + i * 0.06)
		shake(0.5)
		last = spot
		task.wait(0.15)
	end

	-- She lands with her back to them, and then the storm arrives
	Effects.afterimage(unit.actor.model, stage.color, 0.4)
	scene:put(unit, CFrame.new(ground + v3(0, 0, 9)) * CFrame.Angles(0, math.pi, 0))
	unit.actor:rest()
	scene:pan("behind", { ground + v3(2.6, 2.2, 17), ground + v3(0, 5.5, 4), 54 }, { ground + v3(1.8, 2.4, 18), ground + v3(0, 5.5, 4), 50 }, 1.6)
	task.wait(0.3)
	for i = 1, 3 do
		for _, foe in stage.foes do
			Effects.lightning(foe.ground + v3(random:NextNumber(-9, 9), 46, -4), foe.ground, stage.color, 0.7)
		end
		if i == 1 then
			Audio.play("thunder", 0.9)
			impact(stage, ground, 11)
		end
		task.wait(0.16)
	end
	task.wait(0.65)
end

-- Sable cuts so fast that only the shadows show, under a black sun.
function Ultimates.Sable(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	dusk(stage)
	opening(stage)

	-- The black sun: a round disc before a wide glow, a bright rim and one last spark of light. It hangs in front of the
	-- star gate.
	local behind = CFrame.lookAt(main.ground + v3(0, 25, -38), main.ground + v3(0, 5, 12))
	local pale = stage.color:Lerp(WHITE, 0.6)
	Effects.picture(behind, 124, Images.glow, stage.color, 3, 3.4)
	Effects.picture(behind * CFrame.new(0, 0, -1), 55, Images.glow, pale, 3, 3.4)
	Effects.picture(behind * CFrame.new(0, 0, -2), 27, Images.ring, WHITE, 5, 3.4)
	local _, sun = Effects.picture(behind * CFrame.new(0, 0, -3), 22, "", WHITE, 1, 3.4)
	for _, face in sun do
		face.BackgroundColor3, face.BackgroundTransparency = Color3.new(), 0
		Instance.new("UICorner", face).CornerRadius = UDim.new(1, 0)
	end
	Effects.picture(behind * CFrame.new(-8, 8, -4), 11, Images.sparkle, WHITE, 3, 3.4)

	Effects.afterimage(unit.actor.model, stage.deep, 0.5)
	Effects.burst(scene:chest(unit), "puff", stage.deep, 10)
	scene:pan("behind", { main.ground + v3(6, 2, 13), main.ground + v3(0, 5.5, 0), 56 }, { main.ground + v3(-3, 1.6, 12), main.ground + v3(0, 5.5, 0), 50 }, 1.3, Enum.EasingStyle.Linear)
	local chest = main.ground + up * 3.8
	unit.actor:play("flurry")
	for i = 1, 7 do
		local angle = math.rad(i * 137)
		scene:put(unit, CFrame.lookAt(main.ground + v3(math.cos(angle) * 5.4, 0, math.abs(math.sin(angle)) * 4), main.ground))
		Effects.afterimage(unit.actor.model, stage.color, 0.4)
		Effects.slash(CFrame.lookAt(chest + v3(0, 0, 2), chest) * CFrame.Angles(random:NextNumber(-0.3, 0.3), random:NextNumber(-0.4, 0.4), i * 1.9), 11, i % 2 == 0 and stage.color or stage.deep)
		Effects.burst(chest, "sparkle", stage.color, 5)
		scene:flash(main, stage.color)
		Audio.play("slash", 0.9 + i * 0.07)
		shake(0.45)
		task.wait(0.115)
	end

	-- A breath of silence, then the last cut
	scene:put(unit, CFrame.new(main.ground + v3(0, 0, 8)) * CFrame.Angles(0, math.pi, 0))
	scene:look("behind", main.ground + v3(-2.4, 2.6, 15), main.ground + v3(0, 5, 3), 50)
	task.wait(0.38)
	for _, tilt in { 0.5, -0.6 } do
		Effects.slash(CFrame.lookAt(chest + v3(0, 0, 3), chest) * CFrame.Angles(0, 0, tilt), 26, stage.color)
	end
	Audio.play("lunge", 0.7)
	impact(stage, main.ground, 11)
	Effects.burst(chest, "puff", stage.deep, 7, 1)
	Effects.burst(chest, "glow", stage.color, 40, 1.6)
	task.wait(1)
end

local FIREWORKS = { Color3.fromRGB(255, 120, 70), Color3.fromRGB(255, 210, 90), Color3.fromRGB(255, 110, 170), Color3.fromRGB(120, 210, 255), Color3.fromRGB(170, 130, 255) }

local function firework(position, scale)
	local color = FIREWORKS[random:NextInteger(1, #FIREWORKS)]
	Effects.burst(position, "firework", color, 34, scale)
	Effects.burst(position, "firework", color:Lerp(WHITE, 0.5), 12, 0.5 * scale)
	Effects.light(position, color, 1.2, 30, 0.5)
end

-- Tolly drums the sky full of fireworks.
function Ultimates.Tolly(stage)
	local scene, unit = stage.scene, stage.unit
	dusk(stage)
	opening(stage)
	local ground = middle(stage.foes)

	unit.actor:play("drum")
	local shots = { { -5, 2, -8.5, 58 }, { 4.5, 1.4, -8, 56 }, { -0.5, 1, -7.5, 54 } } -- x, y, z, field of view
	for i, shot in shots do
		local aim = near(stage, 0, 5.4 + i * 0.3, 0)
		scene:look("front", near(stage, shot[1], shot[2], shot[3]), aim, shot[4])
		scene:look("front", near(stage, shot[1] * 0.8, shot[2], shot[3] + 0.6), aim, shot[4] - 6, 0.4)
		task.wait(0.1)
		Effects.shockwave(unit.ground + up * 0.2, FIREWORKS[i], 26 + i * 6, 0.5)
		Effects.burst(near(stage, 0, 1, 4), "flame", stage.color, 7, 0.9)
		for side = -1, 1 do firework(near(stage, side * 12 + random:NextNumber(-4, 4), random:NextNumber(14, 23), 24), 1.3) end
		Audio.play("boom", 1.7 + i * 0.12)
		shake(0.7)
		task.wait(0.26)
	end

	scene:pan("behind", { ground + v3(4, 1.6, 15), ground + v3(0, 10, 0), 68 }, { ground + v3(0, 2.4, 16.5), ground + v3(0, 6, 0), 64 }, 1.8)
	for i = 1, 3 do
		firework(ground + v3((i - 2) * 11, 15 + i % 2 * 4, -8), 1.6)
		Audio.play("boom", 1.5 + i * 0.1)
		task.wait(0.13)
	end
	for _, foe in stage.foes do
		firework(foe.ground + up * 4, 1.4)
		Effects.burst(foe.ground + v3(0, 1, -2), "flame", stage.color, 7, 1.6)
	end
	Audio.play("boom", 0.8)
	impact(stage, ground, 13)
	for _ = 1, 6 do
		task.wait(0.2)
		firework(ground + v3(random:NextNumber(-17, 17), random:NextNumber(11, 20), -9), 1.4)
	end
end

-- Astra commands a sword of light out of the sky.
function Ultimates.Astra(stage)
	local scene, unit = stage.scene, stage.unit
	dusk(stage)
	opening(stage, "command")
	local ground = middle(stage.foes)

	local blade = unit.actor.model.Weapon:Clone()
	for _, child in blade:GetChildren() do
		if not child:IsA("SurfaceAppearance") then child:Destroy() end
	end
	local full = blade.Size * (34 / blade.Size.Y)
	blade.Anchored, blade.CastShadow = true, false
	blade.Size = full * 0.2
	local outline = Outline(blade)
	outline.FillColor, outline.FillTransparency = stage.color, 0.65
	local pointing = CFrame.Angles(math.pi, 0, 0) -- tip downwards
	local raised = CFrame.new(ground + up * 36) * pointing
	blade.CFrame = raised
	blade.Parent = Effects.makePart(CFrame.new(), Vector3.one, 4)

	scene:pan("front", { near(stage, 5, 1.4, 9), ground + v3(0, 21, 0), 66 }, { near(stage, 3.5, 1.2, 8), ground + v3(0, 25, 0), 72 }, 1.1)
	Effects.sigil(ground + up * 40, stage.color, 46, 1.3)
	Effects.tween(blade, 0.7, { Size = full }, Enum.EasingStyle.Back)
	Audio.play("sparkle", 0.5)
	for i = 1, 5 do
		Effects.burst(ground + v3(0, 46 - i * 5, 0), "sparkle", stage.color, 14, 1.8)
		task.wait(0.17)
	end

	scene:look("behind", ground + v3(18, 3, 20), ground + v3(0, 8, 0), 62)
	ScreenFx.speedLines(stage.color, 0.2)
	Audio.play("whoosh", 0.6)
	Effects.tween(blade, 0.24, { CFrame = CFrame.new(ground + up * 12) * pointing }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.wait(0.24)
	impact(stage, ground, 15)
	for _, foe in stage.foes do
		Effects.pillar(foe.ground, stage.color, 5, 50, 0.7)
		Effects.burst(foe.ground + up * 3, "sparkle", stage.color, 30, 1.8)
	end
	task.wait(0.45)

	-- Dawn breaks behind her
	unit.actor:rest()
	scene:put(unit, CFrame.new(ground + v3(0, 0, 11)) * CFrame.Angles(0, math.pi, 0))
	unit.actor:play("command", true)
	scene:pan("behind", { ground + v3(-3, 1.8, 19), ground + v3(0, 6, 5), 52 }, { ground + v3(-1.6, 2.2, 20), ground + v3(0, 6, 5), 47 }, 1.1)
	Effects.tween(blade, 0.7, { Transparency = 1 }, nil, nil, 0.45)
	Effects.tween(outline, 0.7, { FillTransparency = 1, OutlineTransparency = 1 }, nil, nil, 0.45)
	for _ = 1, 4 do
		Effects.burst(scatter(ground, 8) + up * 5, "sparkle", stage.color, 12, 1.4)
		task.wait(0.24)
	end
end

-- Orion joins the stars into a crown and pulls it down.
function Ultimates.Orion(stage)
	local scene, unit = stage.scene, stage.unit
	dusk(stage)
	opening(stage, "king")
	local ground = middle(stage.foes)

	local crown = { { -21, 3 }, { -14, 13 }, { -8, 5 }, { 0, 17 }, { 8, 5 }, { 14, 13 }, { 21, 3 } }
	local points = {}
	scene:pan("front", { near(stage, 2.4, 1.6, 8), ground + v3(0, 22, -8), 68 }, { near(stage, 1.2, 1.4, 7), ground + v3(0, 24, -8), 74 }, 1.2)
	Effects.sigil(ground + up * 0.15, stage.color, 34, 2)
	for i, spot in crown do
		local point = ground + v3(spot[1], 22 + spot[2], -10)
		points[i] = point
		Effects.picture(CFrame.lookAt(point, unit.ground), 7, Images.sparkle, stage.color:Lerp(WHITE, 0.5), 4, 1.5)
		Effects.burst(point, "sparkle", stage.color, 8, 1.6)
		if i > 1 then
			local from = points[i - 1]
			local line = Effects.makePart(CFrame.lookAt((from + point) / 2, point), v3(0.25, 0.25, (point - from).Magnitude), 1.5 - i * 0.02)
			line.Material, line.Color, line.Transparency = Enum.Material.Neon, stage.color:Lerp(WHITE, 0.5), 0.1
		end
		Audio.play("sparkle", 0.8 + i * 0.12)
		task.wait(0.095)
	end
	task.wait(0.25)

	scene:pan("behind", { ground + v3(17, 3, 19), ground + v3(0, 9, 0), 64 }, { ground + v3(14, 4, 20), ground + v3(0, 5, 0), 58 }, 0.9)
	for i = 1, 12 do
		local spot = i <= #stage.foes and stage.foes[i].ground or scatter(ground, 9)
		task.spawn(function()
			Effects.meteor(points[i % #points + 1], spot + up, stage.color, random:NextNumber(1.6, 2.6), 0.34)
			Effects.burst(spot + up, "sparkle", stage.color, 10, 1.4)
			Effects.shockwave(spot + up * 0.2, stage.color, 10, 0.4)
		end)
		shake(0.4)
		task.wait(0.045)
	end
	impact(stage, ground, 14)
	for _, foe in stage.foes do Effects.burst(foe.ground + up * 2, "puff", stage.deep, 4, 0.9) end
	task.wait(0.5)

	-- The night settles over his team as a shield
	scene:solo(nil)
	scene:cameraAllies()
	for _, ally in stage.allies do Effects.pillar(ally.ground, stage.color, 5, 16, 0.9) end
	task.wait(0.9)
end

-- What follows the cut-in when the films are off. Also for moves that a hero has nothing of their own for.
function Ultimates.quick(stage)
	local unit = stage.unit
	if stage.main.side == unit.side then
		Moves.support(stage, "call")
	elseif unit.def.fights == "melee" then
		Moves.melee(stage, "slash")
	else
		Moves.ranged(stage, "cast")
	end
end

return Ultimates
