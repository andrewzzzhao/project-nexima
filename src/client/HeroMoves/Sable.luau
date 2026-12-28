-- How Sable fights: first the cut, and only then the pain. Where he was, there is smoke.
local Audio = require(script.Parent.Parent.Audio)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local Moves = require(script.Parent.Parent.Moves)
local ScreenFx = require(script.Parent.Parent.ScreenFx)
local Strokes = require(script.Parent.Parent.Strokes)

local Sable = {}

local up, v3 = Vector3.yAxis, Vector3.new
local STYLE = Enum.EasingStyle
local SHADE = Color3.fromRGB(74, 30, 128) -- the colour of his shadows

local function smoke(stage, position, count)
	Effects.burst(position, "wisp", stage.deep, count, 1)
	Effects.burst(position, "glow", stage.color, 4, 0.6)
end

-- He dissolves into smoke, or comes out of it.
local function show(stage, visible)
	local unit = stage.unit
	unit.hidden = not visible
	Effects.show(unit.actor.model, visible)
	for height = 1.4, 4, 1.3 do smoke(stage, unit.spot.Position + up * height, 2) end
end

---- Shade Cut

function Sable.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	Moves.approach(stage, "basic", 5.4, 0)

	-- One step, and he is behind them. He knows that it was enough
	local way = unit.spot.LookVector
	local past = CFrame.lookAlong(main.ground + way * 5, way)
	local outer = main.ground.X < scene.CENTER.X - 1 and 1 or -1 -- seen from him, who looks away from his team
	Audio.play("lunge", 1.5)
	Effects.afterimage(unit.actor.model, SHADE, 0.35)
	task.delay(0.04, scene.pan, scene, "front", { past * v3(3 * outer, 2.2, -6), past * v3(-1.2 * outer, 3.7, 3), 54 }, { past * v3(2.5 * outer, 2.3, -6.6), past * v3(-1.1 * outer, 3.8, 3), 50 }, 1.2, STYLE.Quint)
	scene:move(unit, past, 0.11, 0, STYLE.Linear)
	task.wait(0.22)

	-- Now the cut opens, and then a second one across it
	Audio.play("slash", 0.8)
	Moves.mark(stage, 180 + 58 * outer, 13, 1, 0.5)
	task.delay(0.07, Moves.mark, stage, 180 - 22 * outer, 9, 0.6, 0.42)
	Moves.blow(stage, 0.09, nil, "crushed")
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

	-- Nobody is there. Something gleams above them, and then he falls out of the dark
	local place = Moves.around(stage)
	local way = (main.ground - unit.spot.Position).Unit
	local spot = CFrame.lookAlong(main.ground - way * 4.2, way)
	scene:pan("behind", { place(8.6, 5, 15), place(-1.4, 6, 1), 55 }, { place(8.2, 4.6, 14), place(-1.4, 5.7, 1), 54 }, 0.4, STYLE.Quad)
	Audio.play("sparkle", 0.5, 0.7)
	Effects.burst(spot * v3(0, 10.4, 1.4), "star", stage.color, 1, 0.34)
	smoke(stage, spot.Position + up * 8.4, 3)
	task.wait(0.17)
	if unit.fallen then return end
	scene:put(unit, spot)
	unit.actor:play("skill", true, true)
	stage.began = os.clock()
	FilmKit.settle()
	show(stage, true)
	Audio.play("lunge", 0.8)
	Moves.till(stage, 0.14)
	scene:look("behind", place(6, 3, 9.4), place(-2, 3.6, 1), 50, 0.5, STYLE.Quint)
	Moves.till(stage, 0.19)
	Moves.mark(stage, -84, 14, 1.7, 0.36) -- the fang
	Moves.till(stage, 0.22)
	ScreenFx.impact()
	Audio.play("boom", 1.2, 0.8)
	Effects.shockwave(main.ground + up * 0.2, stage.color, 20, 0.5)
	Strokes.wave(main.ground, "Void", stage.color, 5, { tall = 1.7, seconds = 0.55 })
	FilmKit.shake(0.8)
	Moves.blow(stage, 0.1, nil, "crushed")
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
	for i = -1, 1 do Effects.afterimage(unit.actor.model, SHADE, 0.3, v3(i * 4, 0, i == 0 and 2 or 0.5)) end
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
	task.wait(0.72)
	unit.actor:rest(0.4)
end

return Sable
