-- How Mira fights: she asks the fountain. Water comes when she calls it, and wishes fall out of the sky.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Audio = require(script.Parent.Parent.Audio)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local Moves = require(script.Parent.Parent.Moves)
local Strokes = require(script.Parent.Parent.Strokes)
local WaterFx = require(script.Parent.Parent.WaterFx)

local Mira = {}

local up, v3 = Vector3.yAxis, Vector3.new
local WHITE = Color3.new(1, 1, 1)
local WATER = Color3.fromRGB(96, 186, 255)

-- The place of the star on her staff
local function star(stage) return stage.unit.actor.model.Weapon.Tip.WorldPosition end

---- Star Drop

function Mira.basic(stage)
	local main = stage.main
	Moves.show(stage, "basic", { v3(3.8, 5.6, -8), v3(0.2, 4.3, 0), 54 }, { v3(3.1, 5.4, -7.2), v3(0.2, 4.5, 0), 52 }, 0.5)
	task.wait(0.42)

	-- One star falls on whoever she points at, jumps off their head and bursts into small ones
	local outer = Moves.below(stage)
	local head = main.ground + up * main.height * 0.92
	local gone = head + v3(-4 * outer, -1.2, 2)
	Audio.play("whoosh", 1.5, 0.6)
	task.wait(Strokes.plunge("Star", "Gem", stage.color, 1.8, head + v3(4.4 * outer, 8.6, 1), head, 0.27, { to = gone, high = 1.9, seconds = 0.36 }) - 0.03)
	Audio.play("chimes", 1.5, 0.8)
	Effects.burst(head, "starlet", stage.color, 7, 1.1)
	Strokes.wave(main.ground, "Light", stage.color, 4.4, { tall = 1.1, seconds = 0.5 })
	FilmKit.shake(0.3)
	Moves.blow(stage, 0.06, 0.4, "crushed")
	task.wait(0.28)
	Audio.play("sparkle", 1.6, 0.8)
	Effects.burst(gone, "starlet", stage.color, 12, 1.3)
	task.wait(0.24)
	stage.scene:cameraWide(0.9)
	task.wait(0.1)
end

---- Fountain's Grace

-- The way of the water: out of the ground, over the team, and around someone down to their feet.
local function fall(from, ground)
	local TURNS, SHARE = 1.5, 0.5 -- how often it goes around them, and which share of the way that is
	local side = from.X < ground.X and -1 or 1
	local function around(u)
		local angle = math.rad(-90 + 360 * TURNS * u) -- it comes from the front
		return ground + v3(math.cos(angle) * -side, 0, math.sin(angle)) * (1.7 + 0.5 * u) + up * (6.4 * (1 - u) ^ 1.2 + 0.2)
	end
	local top = around(0)
	local a, b = from + up * 8, top - (around(0.03) - top).Unit * 5 + up * 2
	return function(s)
		if s > 1 - SHARE then return around((s - 1 + SHARE) / SHARE) end
		local t = s / (1 - SHARE)
		return from:Lerp(a, t):Lerp(a:Lerp(b, t), t):Lerp(a:Lerp(b, t):Lerp(b:Lerp(top, t), t), t)
	end
end

function Mira.skill(stage)
	local scene, main = stage.scene, stage.main
	Moves.join(stage)
	local at = Moves.present(stage, "skill", { v3(-3.2, 3.6, -9.2), v3(0, 2.9, -0.6), 52 }, { v3(-2.4, 3.3, -8.2), v3(0, 3.5, -0.4), 49 }, 0.7)
	task.wait(0.2)

	-- For the star of her staff the ground is water
	local pool = at(0, 0.12, -2.8)
	for i, wide in { 4, 7, 9 } do task.delay((i - 1) * 0.13, Effects.shockwave, pool, WATER, wide, 0.6) end
	task.wait(0.3)
	task.spawn(WaterFx.splash(scene.folder, pool, WATER, 1.3), 0.7)
	task.wait(0.14)

	-- She lifts it out, and it flies over the team to whoever needs it
	Audio.play("whoosh", 1.3, 0.7)
	Moves.pair(stage, main)
	local LONG, SECONDS = 0.42, 0.95
	Strokes.ribbon(fall(pool, main.ground), WATER, 1.5, SECONDS, { long = LONG, clear = 0.15, glow = 0.35, picture = Images.waterFall, heart = WHITE, drops = WATER })
	task.wait(SECONDS / (1 + LONG) - 0.03)
	Audio.play("splash", 1.2)
	task.spawn(WaterFx.splash(scene.folder, main.ground + up * 0.1, WATER, 2.5), 0.95)
	Effects.burst(main.ground + up, "starlet", stage.color, 8, 0.9)
	stage.land()
	task.wait(0.9)
	stage.unit.actor:rest(0.4)
end

---- Second Wish

function Mira.special(stage)
	local scene, unit = stage.scene, stage.unit
	Moves.join(stage)
	Moves.present(stage, "special", { v3(3.4, 4.8, -9), v3(0, 3.2, 0), 50 }, { v3(2.6, 4.5, -8), v3(0, 3.7, 0), 48 }, 0.8)
	task.wait(0.66)

	-- The star leaves her staff
	Audio.play("sparkle", 0.8)
	local from = star(stage)
	Effects.burst(from, "star", WHITE, 1, 0.35)
	scene:cameraAllies(unit)
	local back = stage.revived
	local above = back and back.ground + up * 12 or FilmKit.middle(stage.targets) + v3(0, 9.4, 1)
	task.wait(Strokes.toss("Star", "Gem", stage.color, 1.5, from, above, 0.34, { arc = 1, spin = 1 }))
	if back then
		-- For someone who has fallen it comes down as it is, and they get up in its light
		Strokes.plunge("Star", "Gem", stage.color, 2, above, back.ground + up, 0.24)
		task.wait(0.22)
		Audio.play("chimes", 0.8)
		Strokes.wave(back.ground, "Light", stage.color, 5, { tall = 1.8, seconds = 0.7 })
		stage.land()
		task.wait(1.1)
	else
		-- For everyone else there is a small one, and it closes around them
		Audio.play("chimes", 1.2)
		Effects.burst(above, "starlet", stage.color, 10, 1.2)
		for i, ally in stage.targets do
			task.delay((i - 1) * 0.05, function()
				local goal = scene:chest(ally) + up * 1.6
				task.wait(Strokes.plunge("Star", "Gem", stage.color, 0.8, above, goal, 0.26))
				Strokes.shell(ally.ground + up * 3.1, "Drop", stage.color, 3.15, 1.05)
				Effects.burst(goal, "starlet", stage.color, 5, 0.7)
			end)
		end
		task.wait(0.34)
		stage.land()
		task.wait(1)
	end
	unit.actor:rest(0.4)
end

return Mira
