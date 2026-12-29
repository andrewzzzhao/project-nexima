-- How Mira fights: she asks the fountain. Water comes when she calls it, and wishes fall out of the sky.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Audio = require(script.Parent.Parent.Audio)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local ImpactFrames = require(script.Parent.Parent.ImpactFrames)
local Moves = require(script.Parent.Parent.Moves)
local Strokes = require(script.Parent.Parent.Strokes)
local WaterFx = require(script.Parent.Parent.WaterFx)

local Mira = {}

local up, v3 = Vector3.yAxis, Vector3.new
local STYLE = Enum.EasingStyle
local WHITE = Color3.new(1, 1, 1)
local WATER = Color3.fromRGB(72, 190, 232)
local BEHIND = -2.6 -- for light that stays behind whoever stands there

-- The place of the star on her staff
local function star(stage) return stage.unit.actor.model.Weapon.Tip.WorldPosition end

-- It draws a line of light in the air, for as long as she plays an act. Returns what ends it.
local function draws(stage, width, seconds)
	local weapon = stage.unit.actor.model.Weapon
	Strokes.tail(weapon, weapon.Tip.Position, stage.color, width, seconds)
	return function()
		for _, thing in weapon:GetChildren() do
			if thing.Name == "Tail" then thing:Destroy() end
		end
	end
end

---- Star Drop

function Mira.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	Moves.show(stage, "basic", { v3(3.4, 4.3, -7.2), v3(0.1, 5.5, 0), 56 }, { v3(2.9, 3.9, -7.5), v3(-0.4, 6.5, 0), 58 }, 0.46)
	local done = draws(stage, 0.7, 0.26)
	Moves.till(stage, 0.3)
	-- The star leaves her staff for the sky …
	local from = star(stage)
	Effects.burst(from, "starlet", stage.color, 5, 0.6, BEHIND)
	Strokes.toss("Star", "Gem", stage.color, 1.1, from, from + v3(-3, 9, 2), 0.16, { facing = true, tail = stage.color, shrink = 0 })
	Moves.till(stage, 0.44)
	done()

	-- … falls on whoever she points at, and one sees all of its way …
	local place, outer = Moves.around(stage)
	local head = main.ground + up * main.height * 0.92
	scene:pan("behind", { place(4, 2.3, 16.4), place(-0.9, 8.5, 0), 60 }, { place(3.6, 2.3, 15.6), place(-1, 8.3, 0), 59 }, 0.28, STYLE.Linear)
	if not main.fallen then main.actor:play("brace", true) end
	Audio.play("water.plunge")
	task.wait(Strokes.plunge("Star", "Gem", stage.color, 3, head + v3(9 * outer, 11, -2), head + up * 0.9, 0.28, { to = head + v3(-5 * outer, 7.5, 7), high = 1.4, seconds = 0.42 }) - 0.03)
	Audio.play("water.chime")
	Effects.burst(head, "starlet", stage.color, 7, 1.1, BEHIND)
	Strokes.wave(main.ground, "Light", stage.color, 4.4, { tall = 1.1, seconds = 0.5 })
	FilmKit.shake(0.4)
	stage.encore = true
	Moves.blow(stage, 0.08, 0.4, "crushed")
	if stage.last then return end
	scene:look("behind", place(2.9, 2.4, 13.6), place(-1.6, 5.8, 0), 52, 0.26, STYLE.Quad)
	task.wait(0.3)

	-- … and jumps back into her hand
	local spot, actor = unit.spot, unit.actor
	local function palm() return actor.model.LeftHand.Position + up * 0.62 end
	actor:play("wink", true, true)
	FilmKit.settle()
	scene:look("front", spot * v3(-2, 5.1, -6), spot * v3(-0.5, 4.7, 0), 44)
	scene:look("front", spot * v3(-1.6, 5.1, -5.1), spot * v3(-0.5, 4.75, 0), 42, 0.8, STYLE.Quad)
	scene:alone(unit)
	Strokes.toss("Star", "Gem", stage.color, 0.55, palm() + v3(-1.2, 4, -0.6), palm, 0.15, { facing = true, tail = stage.color, shrink = 0 })
	task.wait(0.14)
	Audio.play("water.catch")
	Strokes.stand("Star", "Gem", function() return CFrame.lookAt(palm(), workspace.CurrentCamera.CFrame.Position) end, stage.color, 0.5, 2, { turn = 60, cut = true })
	Effects.burst(palm(), "starlet", stage.color, 5, 0.5)
	task.wait(0.48)
	scene:cameraWide(0.9)
	actor:rest(0.05)
end

---- Fountain's Grace

-- The way of the water: out of the ground, in one bow over the team, and around someone down to their feet.
local function fall(from, ground)
	local TURNS, SHARE = 1.3, 0.46 -- how often it goes around them, and which share of the way that is
	local side = from.X < ground.X and -1 or 1
	local function around(u)
		local angle = math.rad(-90 + 360 * TURNS * u) -- it comes from the front
		return ground + v3(math.cos(angle) * -side, 0, math.sin(angle)) * (1.9 + 0.4 * u) + up * (6 * (1 - u) ^ 1.1 + 0.2)
	end
	local top = around(0)
	local far = (top - from).Magnitude
	-- It leans over to them from the beginning, so that it never hides her
	local a, b = from + (ground - from) * v3(0.45, 0, 0.45) + up * (5 + far * 0.3), top - (around(0.02) - top).Unit * far * 0.5
	return function(s)
		if s > 1 - SHARE then return around((s - 1 + SHARE) / SHARE) end
		local t = s / (1 - SHARE)
		return from:Lerp(a, t):Lerp(a:Lerp(b, t), t):Lerp(a:Lerp(b, t):Lerp(b:Lerp(top, t), t), t)
	end
end

function Mira.skill(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	Moves.join(stage)
	-- She draws the star towards the picture's right, and looks after it
	local at = Moves.present(stage, "skill", { v3(2.6, 3.8, -10), v3(-1.2, 2.4, -0.8), 53 }, { v3(2.2, 3.6, -9.2), v3(-1.4, 2.2, -0.8), 54 }, 0.6)
	local function under() return star(stage) * v3(1, 0, 1) + up * (unit.ground.Y + 0.12) end

	-- For the star of her staff the ground is water: rings run out from wherever it goes
	for i, wide in { 4, 6, 8, 8 } do
		Moves.till(stage, 0.1 + i * 0.12)
		Effects.shockwave(under(), WATER, wide, 0.6)
	end
	Moves.till(stage, 0.62)
	scene:look("front", at(2, 4, -8.6), at(-1.1, 4.2, -0.2), 52, 0.24, STYLE.Quad)
	local pool = under()
	task.spawn(WaterFx.splash(scene.folder, pool, WATER, 1.3), 0.7)
	Moves.till(stage, 0.78)
	if main ~= unit then -- it comes out on the side of whoever gets it
		local place = unit.ground + v3(2.8 * math.sign(main.ground.X - unit.ground.X), 0.12, -3.8)
		if (place - pool).Magnitude > 3 then task.spawn(WaterFx.splash(scene.folder, place, WATER, 1.3), 0.7) end
		pool = place
	end

	-- She lifts it out, and it flies over to whoever needs it
	local LONG, SECONDS = 0.5, 0.96
	local arrives = SECONDS / (1 + LONG)
	Audio.play("water.flow")
	Moves.gift(stage, main, arrives * 0.8)
	Strokes.ribbon(fall(pool, main.ground), WHITE, 0.95, SECONDS, {
		long = LONG, clear = 0, glow = 0.05, picture = Images.stream, soft = WATER, drops = WATER, foot = 1.8, point = 0.5, strands = 2, winds = 4, around = 0.9,
	})
	task.wait(arrives - 0.03)
	Audio.play("water.splash")
	task.spawn(WaterFx.splash(scene.folder, main.ground + up * 0.1, WATER, 2.5), 0.95, true)
	Effects.burst(main.ground + up, "starlet", stage.color, 8, 0.9, BEHIND)
	stage.answered = main ~= unit
	if stage.answered and not main.fallen then main.actor:play(unit.ground.X > main.ground.X and "thanksRight" or "thanksLeft") end
	stage.encore = stage.answered
	stage.land()
	task.wait(stage.answered and 0.28 or 0.72)
	if stage.answered then
		-- One drop of it comes back to her, and she lets it go
		local spot, actor = unit.spot, unit.actor
		actor:play("drop", true, true)
		FilmKit.settle()
		scene:look("front", spot * v3(-2, 4.9, -6), spot * v3(-0.6, 4.7, 0), 44)
		scene:look("front", spot * v3(-1.6, 4.9, -5.3), spot * v3(-0.5, 4.75, 0), 43, 0.7, STYLE.Quad)
		local palm = actor.model.LeftHand.Position + up * 0.75
		Strokes.shell(palm, "Drop", WHITE, 0.5, 0.3)
		task.wait(0.26)
		Audio.play("water.touch")
		Effects.burst(palm + up * 0.4, "starlet", stage.color, 7, 0.5)
		task.wait(0.21)
	end
	unit.actor:rest(0.4)
end

---- Second Wish

function Mira.special(stage)
	local scene, unit = stage.scene, stage.unit
	Moves.join(stage)
	local at = Moves.present(stage, "special", { v3(-2.6, 4, -7), v3(0.9, 4, 0), 46 }, { v3(-1.9, 3.7, -5.6), v3(0.6, 3.6, 0), 43 }, 0.5)
	Moves.till(stage, 0.6)

	-- The star leaves her staff, and the camera looks after it. High above it stops, and then it isn't one star any more
	Audio.play("water.send")
	local from = star(stage)
	local high = from + v3(0.3, 2, 0)
	Effects.burst(from, "star", stage.color, 1, 0.13, BEHIND)
	Effects.burst(from, "starlet", stage.color, 5, 0.6, BEHIND)
	scene:look("front", at(-2.2, 3.6, -7.4), at(0.8, 7.4, 0), 60, 0.28, STYLE.Quad)
	Strokes.toss("Star", "Gem", stage.color, 1.5, from, high, 0.26, { arc = 0, facing = true, tail = stage.color, shrink = -0.5, since = 0.1 })
	task.wait(0.24)
	local back = stage.revived
	Strokes.stand("Star", "Gem", function() return CFrame.lookAt(high, workspace.CurrentCamera.CFrame.Position) end, stage.color, 2.25, back and 2 or 0.2, { turn = 40, cut = true })
	task.wait(0.08)
	Effects.burst(high, "starlet", stage.color, 12, 0.9)
	if not back then
		for i = -3, 3, 2 do Strokes.toss("Star", "Gem", stage.color, 1, high, high + v3(i * 3.2, 5 - math.abs(i) * 1.6, -3), 0.2, { arc = 1, facing = true, tail = stage.color, shrink = 0 }) end
	end
	task.wait(0.11)

	if back then
		-- For someone who has fallen it comes down as it is, and they get up in its light
		Moves.gift(stage, back)
		local above = back.ground + v3(1.5, 12, 1)
		Strokes.plunge("Star", "Gem", stage.color, 2, above, back.ground + up, 0.26)
		task.wait(0.24)
		Audio.play("water.bless")
		Strokes.wave(back.ground, "Light", stage.color, 5, { tall = 1.8, seconds = 0.7 })
		stage.land()
		task.wait(1.1)
	else
		-- For everyone else there is a small one. Water closes around them where it lands, and opens again like a flower
		Audio.play("water.veil")
		scene:cameraAllies(unit)
		stage.answered = true
		for i, ally in stage.targets do
			local tall = ally.height / 6
			task.delay((i - 1) * 0.06, function()
				local goal = ally.ground + up * 5.6 * tall
				if ally ~= unit then Moves.gaze(ally) end
				task.wait(Strokes.plunge("Star", "Gem", stage.color, 0.9, goal + v3(1, 7, 1), goal, 0.22))
				Strokes.shell(ally.ground + up * 3.05 * tall, "Drop", WHITE, 2.7 * tall, 0.4)
				Effects.burst(goal, "starlet", stage.color, 5, 0.7)
				task.wait(0.32)
				Strokes.wave(ally.ground, "Light", stage.color, 3 * tall, { tall = 1.5, seconds = 0.5 })
				Effects.shockwave(ally.ground + up * 0.15, WATER, 9 * tall, 0.5)
				scene:gleam(ally, stage.color)
			end)
		end
		task.wait(0.3)
		stage.encore = true
		stage.land()
		task.wait(0.46)

		-- The last one is the star of her staff, which comes home
		unit.actor:play("wished", true, true)
		FilmKit.settle()
		scene:look("front", at(-2.8, 4, -7.2), at(0.3, 5.7, 0), 54)
		scene:look("front", at(-2.2, 4.1, -6.5), at(0.2, 5.6, 0), 52, 0.7, STYLE.Quad)
		scene:alone(unit)
		local tip = star(stage)
		Strokes.plunge("Star", "Gem", stage.color, 0.9, tip + v3(2, 4, 0), tip, 0.16)
		task.wait(0.15)
		Audio.play("water.chime")
		Effects.burst(tip, "star", stage.color, 1, 0.16)
		Effects.burst(tip, "starlet", stage.color, 6, 0.6)
		task.wait(0.3)
	end
	unit.actor:rest(0.4)
end

---- Rain of Wishes

local FROM = v3(11, 27, 9) -- where the stars come from, seen from where they land

-- The sky answers her. Everybody looks up, and for everybody one of the stars has a wish: every so many seconds the next one of them
-- gets there, and the first after wait seconds.
local function answer(stage, wait, every)
	local scene, ground = stage.scene, FilmKit.middle(stage.allies)
	local team = table.clone(stage.targets)
	table.sort(team, function(a, b) return a.ground.X > b.ground.X end) -- from the left to the right of the picture
	for _, ally in team do
		if ally ~= stage.unit then ally.actor:play("gaze", true) end
	end
	FilmKit.settle()
	scene:pan("front", { ground + v3(6.6, 4.6, -17.6), ground + v3(0.4, 7.4, 0), 58 }, { ground + v3(3.4, 4.4, -16.4), ground + v3(0, 6.6, 0), 56 }, 1.3, STYLE.Sine)
	for side = -1, 1, 2 do -- the sky opens
		Strokes.ring(CFrame.new(ground + v3(0, 19 + side, 4)), "Light", stage.color, 11 - 3 * side, { spin = 120 * side, tall = 0.5, seconds = 1.3 + 0.1 * side })
	end
	Audio.play("water.sky")
	for i = 1, 16 do -- the ones that only fall for the beauty of it
		local angle, far = i * 2.4, math.sqrt(i / 16)
		local spot = ground + v3(math.cos(angle) * 15 * far, 0, 1 + math.sin(angle) * 7 * far)
		for _, ally in team do
			if math.abs(spot.X - ally.ground.X) < 1.8 and spot.Z < ally.ground.Z + 1.5 then spot += v3(2.6, 0, 1.6) end
		end
		task.delay(0.05 * i, function()
			Effects.star(spot + FROM, spot, stage.color, 0.26, 0.32, STYLE.Linear)
			task.wait(0.32)
			Effects.shockwave(spot + up * 0.15, stage.color, 4.4, 0.5)
			Effects.burst(spot + up * 0.3, "starlet", stage.color, 2, 0.4)
		end)
	end
	for i, ally in team do
		local hand = ally.ground + v3(0.4, 5.6, -1.4)
		task.delay(wait - 0.4 + every * (i - 1), function()
			task.wait(Strokes.toss("Star", "Gem", stage.color, 1.1, hand + FROM * 0.7, hand, 0.4, { spin = 1, tail = stage.color }))
			Audio.play("water.touch", Audio.tone(i))
			scene:gleam(ally, stage.color)
			Effects.rise(ally.ground, stage.color, 1)
			Strokes.ring(CFrame.new(ally.ground + up * 0.5), "Light", stage.color, 2.6, { spin = 200, tall = 0.6, seconds = 0.6 })
			Effects.burst(hand, "starlet", stage.color, 5, 0.6)
		end)
	end
	task.wait(wait + every * #team - 0.08)
	stage.land()
end

-- What falls through the sky behind her before the first of them is here
local function herald(at)
	for i = 0, 8 do
		local side = (i * 0.618 % 1 * 2 - 1) * 12
		task.delay(0.055 * i, Effects.star, at(side + 5, 21 - i % 3 * 2, 13), at(side - 4, 2, 15), Color3.fromRGB(255, 226, 150), 0.24 + 0.06 * (i % 3), 0.36, STYLE.Linear)
	end
end

function Mira.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	local actor, ground = unit.actor, FilmKit.middle(stage.allies)
	local function at(x, y, z) return unit.home * v3(x, y, z) end
	FilmKit.opening(stage)

	-- The star of her staff draws a circle in the air
	actor:play("wishes", true, true)
	FilmKit.settle()
	stage.began = os.clock()
	scene:solo(nil)
	scene:pan("front", { at(-3.6, 3.9, -10), at(0.4, 4.4, 0), 54 }, { at(-2.8, 3.6, -9.4), at(0.5, 6, 0), 59 }, 0.8, STYLE.Sine)
	scene:alone(unit)
	local done = draws(stage, 0.9, 0.5)
	Moves.till(stage, 0.62)
	Effects.light(at(0, 9, -2), stage.color, 3, 24, 0.6)
	Moves.till(stage, 0.78)
	done()

	-- She looks up, and the sky behind her begins to fall
	actor:play("hopes", true, true)
	FilmKit.settle()
	scene:pan("front", { at(-2.6, 3.9, -5.9), at(0.5, 5.4, 0), 50 }, { at(-2, 3.7, -5.4), at(0.4, 5.8, 0), 52 }, 0.6, STYLE.Sine)
	scene:alone(unit)
	herald(at)
	task.wait(0.52)

	actor:play("wishes", true, true)
	actor:skip(0.7)
	answer(stage, 0.44, 0.1)
	task.wait(0.3)

	-- She thanks it
	actor:play("thanks", true, true)
	FilmKit.settle()
	scene:pan("front", { at(-2.7, 4.4, -7.2), at(0.6, 4.7, 0), 48 }, { at(-1.9, 4.6, -5.6), at(0.4, 4.9, 0), 43 }, 1.4, STYLE.Quad)
	scene:alone(unit)
	Audio.play("water.thanks")
	for i = 1, 12 do -- the last ones only float down
		local spot = at(5 - i * 7 % 12 * 0.85, 7.8 + i % 3, 0.8 + 1.3 * (i % 4))
		Strokes.toss("Star", "Gem", stage.color, 0.24 + 0.1 * (i % 3), spot, spot + v3(-0.9, -6, 0), 1.5 + 0.2 * (i % 3), { arc = 0, facing = true, shrink = 0, shine = 0.5 })
	end
	task.wait(0.92)
	Effects.burst(star(stage), "starlet", stage.color, 9, 0.6, BEHIND) -- as she jumps for joy
	task.wait(0.28)
end

---- The same with the films off, right after a cut-in

Mira.quick = {}

function Mira.quick.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	local function at(x, y, z) return unit.home * v3(x, y, z) end
	FilmKit.place(stage, unit.home, "wishes")
	unit.actor:skip(0.4)
	scene:pan("front", { at(-3.2, 3.6, -8.8), at(0.4, 4.8, 0), 54 }, { at(-2.7, 3.4, -8.2), at(0.4, 5.6, 0), 54 }, 0.3, STYLE.Quad)
	scene:alone(unit)
	task.wait(0.2)
	local spot = star(stage)
	ImpactFrames.play(stage, spot, { pattern = "stars", looks = { "vivid", "bright" }, from = spot + FROM })
	answer(stage, 0.42, 0.06)
	task.wait(0.6)
	unit.actor:rest(0.4)
	scene:cameraWide()
end

return Mira
