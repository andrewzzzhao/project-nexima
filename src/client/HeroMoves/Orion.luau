-- How Orion fights: he doesn't. He tells the night what to do.
local Audio = require(script.Parent.Parent.Audio)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local Moves = require(script.Parent.Parent.Moves)
local Strokes = require(script.Parent.Parent.Strokes)

local Orion = {}

local up, v3 = Vector3.yAxis, Vector3.new
local WHITE = Color3.new(1, 1, 1)
local NIGHT = Color3.fromRGB(120, 84, 240)

---- Falling Star

function Orion.basic(stage)
	local main = stage.main
	Moves.show(stage, "basic", { v3(3.2, 3, -7.8), v3(-0.3, 5.2, 0), 56 }, { v3(2.4, 3.2, -6.8), v3(-0.3, 5.3, 0), 52 }, 0.5)
	task.wait(0.43)

	-- It is heavy, and whoever it hits goes down to their knees
	local outer = Moves.below(stage)
	local head = main.ground + up * main.height * 0.8
	Audio.play("whoosh", 0.8, 0.8)
	task.wait(Strokes.plunge("Star", "Gem", NIGHT, 2.8, head + v3(-5 * outer, 10, 1), head, 0.25) - 0.03)
	Audio.play("boom", 1.2, 0.8)
	Effects.burst(head, "starlet", stage.color, 9, 1.2)
	Strokes.wave(main.ground, "Void", stage.color, 5.6, { tall = 1.7, seconds = 0.55 })
	Effects.shockwave(main.ground + up * 0.2, stage.color, 16, 0.5)
	FilmKit.shake(0.7)
	-- Its splinters hang in the air for a moment, as if they had no weight, and then they have far too much
	for i = 1, 6 do
		local angle, color = math.rad(i * 60 + 15), i % 2 == 0 and stage.color or stage.color:Lerp(WHITE, 0.5)
		local out = v3(math.cos(angle) * 3.6, 0, math.sin(angle) * 2.8)
		local over = main.ground + out + up * (main.height * 0.8 + i % 3)
		Strokes.toss("Bit", "Gem", color, 0.75, head, over, 0.34, { spin = 0.7, shine = 1.5 })
		task.delay(0.33, Strokes.plunge, "Bit", "Gem", color, 0.75, over, main.ground + out * 0.5, 0.12)
	end
	task.delay(0.44, function()
		Audio.play("boom", 1.7, 0.5)
		Effects.shockwave(main.ground + up * 0.2, stage.color, 11, 0.4)
		FilmKit.shake(0.35)
	end)
	Moves.blow(stage, 0.09, 0.2, "crushed")
	task.wait(0.52)
	stage.scene:cameraWide(0.9)
	task.wait(0.1)
end

---- Constellation Ward

-- Stars over the team: the first ones stand over a hero each, in the order they are joined. The others are the roof
local function sky(allies)
	local list = {}
	for i, ally in allies do list[i] = ally.ground + v3(0, 7.5 + (i % 2) * 1.2, 0) end
	local first, last = allies[1].ground, allies[#allies].ground
	return list, { first + v3(-1, 9.6, 5), (first + last) / 2 + v3(0, 11.6, 5.6), last + v3(1, 9.6, 5) }
end

local function point(place, color, size)
	Effects.burst(place, "star", WHITE, 1, size * 0.3)
	Strokes.toss("Star", "Gem", color, size, place, place, 1.25, { spin = 0.5 })
end

function Orion.skill(stage)
	local scene, unit = stage.scene, stage.unit
	Moves.join(stage)
	Moves.present(stage, "skill", { v3(-3.4, 2.8, -8.2), v3(0, 4.4, 0), 54 }, { v3(-2.6, 2.6, -7.4), v3(0, 5, 0), 52 }, 0.6)
	task.wait(0.6)

	-- He joins the stars over them, one after another, and then they are a roof
	scene:cameraAllies(unit)
	local allies = table.clone(stage.targets)
	table.sort(allies, function(a, b) return a.ground.X < b.ground.X end)
	local stars, roof = sky(allies)
	for i, place in stars do
		if i > 1 then Strokes.line(stars[i - 1], place, stage.color, 0.13, 0.08, 1.3 - i * 0.05) end
		task.wait(i > 1 and 0.08 or 0)
		Audio.play("sparkle", 0.8 + i * 0.16, 0.7)
		point(place, stage.color, 0.75)
	end
	for i, place in roof do
		point(place, stage.color, 0.55)
		if i > 1 then Strokes.line(roof[i - 1], place, stage.color, 0.1, 0.1, 0.95) end
		for k, low in stars do
			if math.abs((k - 1) / math.max(1, #stars - 1) * 2 + 1 - i) < 0.8 then Strokes.line(low, place, stage.color, 0.1, 0.12, 0.95) end
		end
	end
	Audio.play("chimes", 0.7)
	task.wait(0.14)
	stage.land()
	for _, ally in allies do
		Strokes.shell(ally.ground + up * 3.1, "Shell", stage.color, 3.15, 0.95)
	end
	task.wait(0.95)
	unit.actor:rest(0.4)
end

---- Event Horizon

function Orion.special(stage)
	local scene = stage.scene
	Moves.present(stage, "special", { v3(-3.4, 4.2, -7), v3(-0.2, 4.8, 0), 48 }, { v3(-2.4, 4.3, -5.8), v3(-0.2, 4.9, 0), 42 }, 0.6)
	task.wait(0.5)

	-- What he closed his hand around is open somewhere else, and everything there leans towards it
	local middle = FilmKit.middle(stage.targets)
	local hole = middle + v3(-2, 5.4, 11.5)
	scene:pan("behind", { middle + v3(17, 3.2, 14.5), middle + v3(0, 4.8, 4.6), 54 }, { middle + v3(15.5, 2.8, 14), middle + v3(0, 4.6, 4.6), 50 }, 1.6, Enum.EasingStyle.Quint)
	Audio.play("boom", 0.6)
	Audio.play("whoosh", 0.5)
	Strokes.hole(hole, stage.color, 1.9, 1.55)
	Effects.gather(hole, stage.color, 8, 1.3)
	Effects.shockwave(middle + v3(-2, 0.2, 11.5), stage.color, 26, 0.8)
	FilmKit.shake(0.6)
	for i = 1, 7 do -- dust from the floor, in a spiral
		local angle, far = i * 2.4, 8 + i % 3 * 1.6
		task.delay(0.05 + i * 0.09, Strokes.ribbon, function(s)
			local turn, near = angle + 3.6 * s ^ 1.6, far * (1 - s) ^ 0.8
			return hole + v3(math.cos(turn) * near, -4.6 * (1 - s) ^ 1.5, math.sin(turn) * near * 0.8)
		end, i % 2 == 0 and stage.color or stage.deep, 0.5, 0.6, { long = 0.5, clear = 0.3, heart = i % 2 == 0 and WHITE or nil })
	end
	task.wait(0.14)
	for _, foe in stage.targets do scene:drag(foe, hole, 1.2, 1.15) end
	task.wait(0.3)
	stage.land()
	task.wait(1.15)
end

return Orion
