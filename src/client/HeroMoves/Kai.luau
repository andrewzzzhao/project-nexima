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
	local main = stage.main
	Moves.approach(stage, "basic", 4.2, 0.1)
	Audio.play("slash", 1.15)
	task.wait(0.2)
	Moves.tap(stage)
	task.wait(0.27)
	Audio.play("slash", 0.85)
	task.wait(0.1)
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

	-- What is left of the ring leaves the blade as a crescent and runs through all of them, the ones in the middle first
	Moves.approach(stage, "skill", 8.5, 0.12, { v3(4.6, 3.4, 6.2), v3(-0.8, 3.9, -6), 56 })
	task.wait(0.27)
	Audio.play("lunge", 0.7)
	Audio.play("whoosh", 0.8)
	local from = unit.spot * CFrame.new(0, 2.9, 0)
	Strokes.arc(from, "Fire", stage.color, 5, { from = -60, to = 100, hang = 0.2, fly = 15, grow = 0.9, seconds = 0.46, dish = 0.6, roll = -24 })
	FilmKit.shake(0.4)
	function stage.reaches(target) return math.abs(from:PointToObjectSpace(target.ground).X) * 0.017 end
	task.wait(0.15)
	for _, target in stage.targets do
		task.delay(stage.reaches(target), function()
			Effects.burst(target.ground + up, "flame", stage.color, 6, target == main and 1.5 or 1.1, -2.6)
			Effects.fireRing(target.ground, stage.color, target == main and 3 or 2.3, 0.3, 0.6)
		end)
	end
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

	-- He plants his sword, bows over it, and what is left of the fire comes to him …
	scene:pan("front", { at(3.4, 2.2, -8.2), at(0, 3.4, 0), 50 }, { at(3.1, 2.3, -9), at(0, 3.5, 0), 48 }, 0.5, STYLE.Quad)
	task.wait(0.1)
	Audio.play("hit", 0.8, 0.5)
	FilmKit.shake(0.25)
	Effects.burst(at(0.1, 0.3, -1.4), "glow", stage.color, 5, 0.3)
	Effects.gather(at(0, 2.2, -1.2), stage.color, 5, 0.32)
	task.wait(0.26)

	-- … runs up the blade, and sets everything alight again
	local sword = unit.actor.model.Weapon
	for i = 0, 5 do
		task.delay(i * 0.025, function()
			Effects.burst(sword.Tip.WorldPosition:Lerp(sword.Base.WorldPosition, i / 5), "flame", stage.color, 1, 0.24, 0.6)
		end)
	end
	task.wait(0.1)
	scene:pan("front", { at(3.1, 2.3, -9), at(0, 3.8, 0), 50 }, { at(3, 2.4, -11), at(0, 4.2, 0), 50 }, 1, STYLE.Quint)
	Audio.play("boom", 1.3)
	Strokes.wave(spot.Position, "Blaze", stage.color, 7.5, { tall = 1.7, seconds = 0.7 })
	Effects.fireRing(at(0, 0, 0), stage.color, 3.7, 0.75, 0.75)
	Effects.shockwave(at(0, 0.2, 0), stage.color, 26, 0.7)
	FilmKit.shake(0.8)
	stage.land()
	task.wait(0.72)
	unit.actor:rest(0.4)
	task.wait(0.12)
end

return Kai
