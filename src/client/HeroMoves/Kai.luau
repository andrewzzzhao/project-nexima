-- How Kai fights: a big sword, and fire wherever it has been.
local Audio = require(script.Parent.Parent.Audio)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local Moves = require(script.Parent.Parent.Moves)
local ScreenFx = require(script.Parent.Parent.ScreenFx)
local Strokes = require(script.Parent.Parent.Strokes)

local Kai = {}

local up, v3 = Vector3.yAxis, Vector3.new
local STYLE = Enum.EasingStyle

---- Ember Slash

function Kai.basic(stage)
	local unit, main = stage.unit, stage.main
	Moves.approach(stage, 4.2, 0.1)
	unit.actor:play("basic", true)
	Audio.play("slash", 1.15)
	task.wait(0.19)
	Moves.tap(stage)
	task.wait(0.2)
	Audio.play("slash", 0.85)
	task.wait(0.09)
	Strokes.wave(main.ground, "Blaze", stage.color, 5, { tall = 2.4, seconds = 0.5 })
	FilmKit.shake(0.3)
	Moves.blow(stage, 0.07)
	task.wait(0.3)
	Moves.home(stage)
end

---- Blazing Arc

function Kai.skill(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main

	-- He whirls around, and the fire of his sword closes to a ring
	scene:arrive(unit)
	scene:setActive(nil)
	ScreenFx.nameplate(unit.def, stage.name, 0.38)
	local spot = unit.spot
	scene:pan("front", { spot * v3(-3.4, 1.7, -9.6), spot * v3(0, 3.7, 0), 50 }, { spot * v3(-2.2, 2.3, -7.6), spot * v3(0.2, 3.5, 0), 46 }, 0.55, STYLE.Quad)
	unit.actor:play("whirl", true)
	Audio.play("lunge", 0.9)
	task.wait(0.14)
	Strokes.ring(spot + up * 3.4, "Fire", stage.color, 5.6, { spin = 420, seconds = 0.5 })
	Strokes.wave(spot.Position, "Blaze", stage.color, 6.5, { tall = 1.8, seconds = 0.55 })
	task.wait(0.34)

	-- What is left of the ring flies through all of them
	Moves.approach(stage, 8.5, 0.12, { v3(4.5, 7.4, 8.6), v3(0.4, 2.6, -6), 58 })
	unit.actor:play("skill", true)
	task.wait(0.22)
	Audio.play("lunge", 0.7)
	Audio.play("whoosh", 0.8)
	Strokes.arc(unit.spot * CFrame.new(0, 3, 0.5), "Fire", stage.color, 8, { from = -20, to = 78, fly = 10, seconds = 0.5, dish = 0.35 })
	FilmKit.shake(0.4)
	task.wait(0.14)
	for _, target in stage.targets do Effects.burst(target.ground + up, "flame", stage.color, 6, target == main and 1.8 or 1.1) end
	Strokes.wave(main.ground, "Blaze", stage.color, 6, { tall = 3.4, seconds = 0.6 })
	Moves.blow(stage, 0.09)
	task.wait(0.5)
	Moves.home(stage)
end

---- Last Ember

function Kai.special(stage)
	local scene, unit = stage.scene, stage.unit
	scene:arrive(unit)
	scene:setActive(nil)
	ScreenFx.nameplate(unit.def, stage.name, 0.38)
	local spot = unit.spot
	local function at(x, y, z) return spot * v3(x, y, z) end

	-- One last ember in his fist
	scene:pan("front", { at(-2.6, 4.7, -6.4), at(0.4, 4.2, 0), 42 }, { at(-1.7, 4.6, -5), at(0.3, 4.3, 0), 38 }, 0.6, STYLE.Quad)
	unit.actor:play("special", true)
	Effects.gather(at(-0.5, 3.9, -0.9), stage.color, 3.4, 0.5)
	Audio.play("sparkle", 0.6)
	task.wait(0.52)

	-- It is enough to set everything alight again
	scene:pan("front", { at(3.6, 1.6, -9.4), at(0, 4, 0), 54 }, { at(3.2, 2, -10.8), at(0, 4, 0), 50 }, 1.2, STYLE.Quint)
	Audio.play("boom", 1.3)
	Strokes.wave(spot.Position, "Blaze", stage.color, 7, { tall = 3.2, seconds = 0.8 })
	Strokes.ring(spot + up * 2.5, "Fire", stage.color, 4.6, { spin = 300, seconds = 0.6, tall = 0.9 })
	Effects.burst(at(0, 1, 0), "flame", stage.color, 14, 1.5)
	Effects.shockwave(at(0, 0.2, 0), stage.color, 26, 0.7)
	FilmKit.shake(0.8)
	stage.land()
	for _ = 1, 5 do
		task.wait(0.16)
		Effects.burst(at(math.random() * 5 - 2.5, 0.8, math.random() * 3 - 0.5), "flame", stage.color, 3, 1.1)
	end
	unit.actor:rest(0.4)
	task.wait(0.15)
end

return Kai
