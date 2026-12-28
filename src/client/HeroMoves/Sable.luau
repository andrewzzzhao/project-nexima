-- How Sable fights: first the cut, and only then the pain. Where he was, there is smoke.
local Audio = require(script.Parent.Parent.Audio)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local Moves = require(script.Parent.Parent.Moves)
local Strokes = require(script.Parent.Parent.Strokes)

local Sable = {}

local up, v3 = Vector3.yAxis, Vector3.new
local STYLE = Enum.EasingStyle
local SHADE = Color3.fromRGB(74, 30, 128) -- the colour of his shadows

local function smoke(stage, position, count)
	Effects.burst(position, "puff", stage.deep, count, 0.8)
	Effects.burst(position, "glow", stage.color, 5, 0.9)
end

-- He dissolves into smoke, or comes out of it.
local function show(stage, visible)
	local unit = stage.unit
	unit.hidden = not visible
	Effects.show(unit.actor.model, visible)
	smoke(stage, unit.spot.Position + up * 3, 8)
end

---- Shade Cut

function Sable.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	Moves.approach(stage, 5.4, 0)

	-- One step, and he is behind them. He knows that it was enough
	local way = unit.spot.LookVector
	local past = CFrame.lookAlong(main.ground + way * 5, way)
	local outer = main.ground.X < scene.CENTER.X - 1 and 1 or -1 -- seen from him, who looks away from his team
	unit.actor:play("basic", true)
	Audio.play("lunge", 1.5)
	Effects.afterimage(unit.actor.model, SHADE, 0.35, nil, true)
	task.delay(0.04, scene.pan, scene, "front", { past * v3(3 * outer, 2.2, -6), past * v3(-1.2 * outer, 3.7, 3), 54 }, { past * v3(2.5 * outer, 2.3, -6.6), past * v3(-1.1 * outer, 3.8, 3), 50 }, 1.2, STYLE.Quint)
	scene:move(unit, past, 0.11, 0, STYLE.Linear)
	task.wait(0.22)

	-- Now the cut opens
	Audio.play("slash", 0.8)
	Strokes.cut(scene:chest(main) + way * 3.4, way, 60 * outer + 90, "Void", stage.color, 6.4, { seconds = 0.5 })
	Moves.blow(stage, 0.08)
	task.wait(0.36)
	if unit.fallen then return end
	show(stage, false)
	Audio.play("whoosh", 1.5, 0.6)
	task.wait(0.1)
	scene:put(unit, unit.home)
	unit.actor:rest(0.1)
	scene:cameraWide()
	show(stage, true)
end

---- Umbral Fang

function Sable.skill(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	Moves.present(stage, "fade", { v3(-2.6, 4.6, -6.6), v3(0.5, 4.4, 0), 44 }, { v3(-1.8, 4.3, -5.4), v3(0.4, 4.1, 0), 40 }, 0.5)
	Audio.play("chimes", 0.6, 0.7)
	task.wait(0.44)
	show(stage, false)
	Audio.play("whoosh", 0.7)
	task.wait(0.1)

	-- Nobody is there. And then he falls out of the dark above them
	local way = (main.ground - unit.spot.Position).Unit
	local spot = CFrame.lookAlong(main.ground - way * 4.2, way)
	scene:cameraStrike(unit, main)
	task.wait(0.16)
	if unit.fallen then return end
	scene:put(unit, spot)
	unit.actor:play("skill", true, true)
	show(stage, true)
	smoke(stage, spot.Position + up * 8, 7)
	Audio.play("lunge", 0.8)
	task.wait(0.12)
	local chest = scene:chest(main) - way * 1.6
	local viewer = ((workspace.CurrentCamera.CFrame.Position - chest) * v3(1, 0, 1)).Unit
	for _, tilt in { 135, -45 } do Strokes.cut(chest, viewer, tilt, "Void", stage.color, 6.4, { fly = -4.4, seconds = 0.5 }) end -- like fangs
	task.wait(0.1)
	Audio.play("boom", 1.2, 0.8)
	Effects.shockwave(main.ground + up * 0.2, stage.color, 20, 0.5)
	Strokes.wave(main.ground, "Void", stage.color, 5.5, { tall = 2.6, seconds = 0.55 })
	FilmKit.shake(0.8)
	Moves.blow(stage, 0.1)
	task.wait(0.5)
	Moves.home(stage)
end

---- Vanishing Step

function Sable.special(stage)
	local unit = stage.unit
	local at = Moves.present(stage, "fade", { v3(2.8, 4, -8.2), v3(0, 3.8, 0), 48 }, { v3(2, 3.9, -7.2), v3(0, 3.8, 0), 44 }, 0.8)
	Audio.play("chimes", 0.6, 0.7)
	task.wait(0.42)

	-- His shadows go in all directions, and nobody knows which of them he is
	for i = -1, 1 do Effects.afterimage(unit.actor.model, SHADE, 0.5, v3(i * 4, 0, i == 0 and 2 or 0.5), true) end
	show(stage, false)
	Audio.play("whoosh", 0.7)
	task.wait(0.26)
	unit.actor:play("special", true, true)
	show(stage, true)
	task.wait(0.16)
	Audio.play("sparkle", 0.6)
	Strokes.ring(CFrame.new(at(0, 1.4, 0)), "Void", stage.color, 3.6, { spin = 420, tall = 0.8, seconds = 0.7 })
	Strokes.wave(at(0, 0, 0), "Void", stage.color, 5.5, { tall = 2, seconds = 0.7 })
	stage.land()
	task.wait(0.95)
	unit.actor:rest(0.4)
end

return Sable
