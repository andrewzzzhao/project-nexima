-- How Mira fights: she asks the fountain. Water comes when she calls it, and wishes fall out of the sky. Every ability has a gesture of
-- its own: she shows a star the way, dips her staff into the ground, lets a wish fly off her hands, and opens her arms to the sky.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Acts = require(ReplicatedStorage.Shared.Data.Acts)
local Audio = require(script.Parent.Parent.Audio)
local CameraRig = require(script.Parent.Parent.CameraRig)
local Cheers = require(script.Parent.Parent.Cheers)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local ImpactFrames = require(script.Parent.Parent.ImpactFrames)
local Moves = require(script.Parent.Parent.Moves)
local StarRain = require(script.Parent.Parent.StarRain)
local Strokes = require(script.Parent.Parent.Strokes)
local WaterFx = require(script.Parent.Parent.WaterFx)

local Mira = {}

local up, v3 = Vector3.yAxis, Vector3.new
local STYLE = Enum.EasingStyle
local WHITE = Color3.new(1, 1, 1)
local WATER = Color3.fromRGB(72, 190, 232)
local DEEP = Color3.fromRGB(26, 104, 176) -- of a lot of water that shines by itself in the sun: anything lighter would be white as milk
local BEHIND = -2.6 -- for light that stays behind whoever stands there

-- The place of the star on her staff
local function star(stage) return stage.unit.actor.model.Weapon.Tip.WorldPosition end

-- The place over a finger of somebody's free hand, or over a giant's lantern
local function finger(unit) return (Moves.hand(unit)).Position + up * 0.6 end

-- Between and above her two hands
local function bowl(unit)
	local model = unit.actor.model
	return (model.LeftHand.Position + model.RightHand.Position) / 2 + up * 0.5
end

-- A star stays over her finger, and its light is on her face. Returns what lets it go out; the next cut does so, too. high() says how far over it
local function rests(stage, size, high)
	Effects.burst(finger(stage.unit), "sparkle", stage.color, 4, 0.2)
	return Strokes.hover(function() return finger(stage.unit) + up * (high and high() or 0) end, stage.color, size, true, true)
end

---- Star Drop

-- Whoever a star has fallen on sees some more of them: small ones that circle over their head
local function dizzy(unit, color)
	local above, wide, stars = unit.ground + up * (unit.height * 1.04 + 0.3), 0.9 + unit.height * 0.08, {}
	for i = 1, 4 do stars[i] = Strokes.new("Star", "Gem", color, 1) end
	task.spawn(Effects.animate, 0.9, function(t)
		local eye = workspace.CurrentCamera.CFrame.Position
		for i, draw in stars do
			local turn = i * math.pi / 2 + t * 7
			local spot = above + v3(math.cos(turn) * wide, 0.16 * math.sin(turn * 2), math.sin(turn) * wide * 0.7)
			local size = unit.fallen and 0 or 0.34 * math.min(1, t / 0.12, (1 - t) / 0.15)
			draw(CFrame.lookAt(spot, eye) * CFrame.Angles(0, 0, 0.4 * math.sin(turn)), size + 0.01, unit.fallen and 1 or 0, 0.8)
		end
	end)
end

function Mira.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	-- We are close to her, and the star that she swings over her head pushes us back
	Moves.show(stage, "basic", { v3(2.2, 4.7, -5.1), v3(0.2, 5, 0), 48 }, { v3(2.4, 4.1, -7.1), v3(-0.3, 6.5, 0), 60 }, 0.46)
	Moves.till(stage, 0.09)
	local done = Strokes.wake(function() return star(stage) end, stage.color, 0.5, 0.2)
	Moves.till(stage, 0.3)
	-- The star leaves her staff for the sky …
	local from = star(stage)
	Effects.burst(from, "starlet", stage.color, 5, 0.6, BEHIND)
	Strokes.toss("Star", "Gem", stage.color, 1.1, from, from + v3(-3, 9, 2), 0.16, { facing = true, wake = 0.14, shrink = 0 })
	Moves.till(stage, 0.4)
	done()

	-- … comes down past us, faster and faster, on whoever she points at …
	local place, outer = Moves.around(stage)
	local head = main.ground + up * main.height * 0.92
	scene:pan("behind", { place(4, 2.6, 16.4), place(-1.3, 5.7, 0), 57 }, { place(3.7, 2.6, 15.6), place(-1.1, 5.5, 0), 55 }, 0.16, STYLE.Linear)
	if not main.fallen then main.actor:play("brace", true) end
	Audio.play("water.plunge")
	task.wait(Strokes.plunge("Star", "Gem", stage.color, 2.1, place(-2.6, 8, 10.6), head + up * 0.7, 0.16, { to = place(-1.4, 8.8, 12.4), high = 1.1, seconds = 0.4 }) - 0.02)
	Audio.play("water.chime")
	Effects.burst(head, "starlet", stage.color, 7, 1.1, BEHIND)
	Strokes.wave(main.ground, "Light", stage.color, 4.4, { tall = 1.1, seconds = 0.5 })
	FilmKit.shake(0.4)
	stage.encore = true
	if not (main.fallen or stage.last) then dizzy(main, stage.color) end
	Moves.blow(stage, 0.08, 0.4, "crushed")
	if stage.last then return end
	-- … springs back over us, and the camera looks after it …
	scene:look("behind", place(3.2, 2.7, 15), place(-1.6, 8.4, 0), 57, 0.2, STYLE.Quad)
	task.wait(0.27)

	-- … and is in her hand again
	local spot, actor = unit.spot, unit.actor
	actor:play("wink", true, true)
	FilmKit.settle()
	scene:look("front", spot * v3(-2, 5.1, -6), spot * v3(-0.5, 4.7, 0), 44)
	scene:look("front", spot * v3(-1.6, 5.1, -5.1), spot * v3(-0.5, 4.75, 0), 42, 0.8, STYLE.Quad)
	scene:alone(unit)
	Strokes.toss("Star", "Gem", stage.color, 0.55, finger(unit) + v3(-1.2, 4, -0.6), function() return finger(unit) end, 0.15, { facing = true, wake = 0.16, shrink = 0 })
	task.wait(0.14)
	Audio.play("water.catch")
	local caught = os.clock()
	-- It hops off her finger once and falls back into her hand
	local gone = rests(stage, 0.5, function()
		local t = math.clamp((os.clock() - caught - 0.14) / 0.32, 0, 1)
		return 0.75 * math.sin(math.pi * t) - 0.25 * t
	end)
	task.delay(0.46, Audio.play, "water.touch")
	task.wait(0.6)
	gone()
	scene:cameraBack()
	actor:rest(0.25)
end

---- Fountain's Grace

-- What everybody does whom the water heals. Tired, they have bent over with a hand on their thigh; they start, look up to where it closes
-- over them, breathe in as deep as they can, up on their toes, and let go of it with a smile. Their free hand opens and comes to their
-- chest, and their weapon is out of the way. way: the side from which one looks on, 1 (right) or -1. fallen: they were down on one knee
-- and do it slower.
local KNEEL, SLOWER = { leftFoot = { 0, 0, 0.7 }, rightFoot = { 0.1, 0, -0.75, 10, 74 } }, 1.3
local function recovers(unit, way, fallen)
	local _, side = Moves.hand(unit)
	local stance, other = Cheers.stance(unit.def.id), side < 0 and "right" or "left"
	local heavy = table.clone(stance[other][1]) -- what stands on the ground doesn't go into it when they bend over
	if stance.blade and stance.blade[1][3] < 0 then heavy[3], heavy[4] = heavy[3] + 0.5, heavy[4] - 0.2 end
	local function foot(channel)
		local row = table.clone(stance[channel][1])
		local first, high = fallen and { 0.1, table.unpack(KNEEL[channel]) } or Acts.at(row, 0), table.clone(row)
		row[1], high[1], high[6] = 0.4, 0.86, row[6] + 15
		return { first, row, Acts.at(row, 0.6), high, { 1.1 }, { 1.8 } }
	end
	unit.actor.acting.life:inhale(fallen and 0.2 or 0.12, stance)
	local act = {
		to = 1.8, settle = 0.4, sway = 0.6, shine = 2.5, face = { { 0, "Closed" }, { 0.14, "Shock" }, { 0.36, "Closed" }, { 0.62, Cheers.smile(unit.def.id) } }, fists = side < 0 and { 0.1, 1 } or { 1, 0.1 },
		hips = { { 0, 0, -0.5, -0.06, 4 * side, 12 }, { 0.14, 0, -0.56, -0.06, 4 * side, 13 }, { 0.34, 0, -0.1, 0, 4 * side, -3 }, { 0.58, 0, -0.08, 0, 3 * side, -3 }, { 0.86, 0, 0.1, 0.04, 2 * side, -7 }, { 1.1, 0, -0.18, 0, 4 * side, 2 }, { 1.4, 0, -0.1, 0, 4 * side, 0 }, { 1.8 } },
		chest = { { 0, 0, 20 }, { 0.14, 0, 21 }, { 0.34, 0, -6 }, { 0.58, 0, -8 }, { 0.86, 0, -20 }, { 1.1, 0, 3 }, { 1.4, 0, -2 }, { 1.8 } }, head = { { 0, 4 * way, 20, -3 * way }, { 0.12, 4 * way, 20, -3 * way }, { 0.32, 0, -20, 3 }, { 0.56, 4 * way, -18, 3 }, { 0.84, 10 * way, -9, 4 * way }, { 1.08, 17 * way, -6, 5 * way }, { 1.36, 18 * way, -7, 6 * way }, { 1.8 } },
		[side < 0 and "left" or "right"] = { { 0, 0.16, -0.84, 0.32, 34, -20 }, { 0.14, 0.16, -0.84, 0.32, 34, -20 }, { 0.34, 0.52, -0.44, 0.42, 26, 70 }, { 0.58, 0.6, -0.32, 0.38, 28, 78 }, { 0.86, 0.74, -0.18, 0.24, 30, 84 }, { 1.12, -0.2, -0.24, 0.36, 28, -80 }, { 1.4, -0.2, -0.26, 0.36, 28, -80 }, { 1.8 } },
		[other] = { Acts.at(heavy, 0), Acts.at(heavy, 0.14), { 0.36 } }, grab = side < 0 and { { 0, 0 }, { 1.4, 0 }, { 1.8 } } or nil, leftFoot = foot("leftFoot"), rightFoot = foot("rightFoot"),
	}
	if fallen then
		local hips = act.hips
		hips[1][3], hips[2][3], hips[3][1], hips[3][3] = -1.55, -1.6, 0.44, -0.3
		act.to *= SLOWER
		for _, change in act.face do change[1] *= SLOWER end
	end
	for channel in Acts.still do
		if channel ~= "body" and stance[channel] and not act[channel] then act[channel] = { { 0 } } end
		for _, row in fallen and act[channel] or {} do row[1] *= SLOWER end
	end
	if stance.orb then -- a world before them would be larger than they are: it waits behind them
		local _, right, high, _, turn = table.unpack(stance.orb[1])
		local function back(time) return { time, right or 0, (high or 0) + 0.1, -2.2, (turn or 0) + 70 * time, 0.25 } end
		act.orb = { { 0 }, { 0.3 }, back(0.62), back(1.5), { 1.8 } }
	end
	return Acts.fill(act, stance)
end

-- The fountain comes out of the ground around somebody: a stream runs around them twice, and a narrow clear one within it. In front of
-- them they pass at their knees and at their waist. Behind them they leap up, over their head. tall: 1 for somebody as tall as she is.
-- The water is lit from inside, so that its light is on their chin and their clothes.
local TURNS = 1.95
-- How wide a stream is, how many degrees after the place behind them it begins, how far from them it is, how clear, and its drops
local STREAMS = { { 1.05, 0, 2.3, 0.34, 20 }, { 0.55, 70, 1.8, 0.5, 4 } }
local function fountain(parent, ground, high, tall, seconds)
	local eye = workspace.CurrentCamera.CFrame.Position
	local away = (ground - eye) * v3(1, 0, 1)
	local start = math.atan2(away.Z, away.X)
	for i, info in STREAMS do
		local wide, late, far, clear, drops = table.unpack(info)
		local function way(s)
			local angle = start + math.rad(late) + math.pi * 2 * TURNS * s
			local out = v3(math.cos(angle), 0, math.sin(angle))
			local leaps = math.clamp((s - 0.78) / 0.22, 0, 1)
			local height = 0.2 + 3.5 * tall * s + (high - 3.7 * tall) * leaps ^ 1.6
			return ground + out * far * math.min(1, 0.5 + s / 0.3) * (1 - 0.4 * leaps) + up * height, out
		end
		task.delay(0.04 * (i - 1), WaterFx.stream, parent, way, wide, seconds, 0.72, drops, clear)
	end
	local lamp = Effects.makePart(CFrame.lookAt(ground - away.Unit * 3 + up * 0.8, ground + up * high * 0.72), Vector3.one, seconds + 0.4)
	local light = Instance.new("SpotLight")
	light.Color, light.Range, light.Angle, light.Brightness, light.Face = Color3.fromRGB(96, 196, 255), 11, 60, 0, Enum.NormalId.Front
	light.Parent = lamp
	task.spawn(Effects.animate, seconds + 0.3, function(t) light.Brightness = 2 * math.sin(math.pi * t ^ 0.6) * (1 + 0.15 * math.sin(t * 40)) end)
end

function Mira.skill(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	Moves.join(stage)
	scene.light:dark(0.3) -- the water gives the light then
	Moves.present(stage, "skill", { v3(1.8, 3.4, -9), v3(-0.2, 3.1, 0), 56 }, { v3(1.2, 2.7, -7.5), v3(-0.2, 2.3, -0.6), 60 }, 0.5)
	local function under() return star(stage) * v3(1, 0, 1) + up * (unit.ground.Y + 0.12) end

	-- For the star of her staff the ground is water: it splashes, and rings run out from wherever it goes, right up to us
	Moves.till(stage, 0.5)
	task.spawn(WaterFx.splash(scene.folder, under(), WATER, 0.9), 0.5, true)
	for i, wide in { 9, 6, 9 } do
		Moves.till(stage, 0.4 + i * 0.1)
		Effects.shockwave(under(), WATER, wide, 0.7)
	end
	Moves.till(stage, 0.8)

	-- And when she lifts it, the water comes out at the feet of whoever needs it. She stands behind them, on the side of their free hand
	local ground, answered, _, side = main.ground, main ~= unit, Moves.hand(main)
	local way = answered and -side or side
	if main.form then
		scene:put(unit, CFrame.lookAt(unit.ground, unit.ground:Lerp(ground, 0.6) - Vector3.zAxis * 3))
		Moves.gift(stage, main)
		main.actor:play("thanksLeft")
	else
		local body = main.actor.model
		local tall = (body.Head.Position.Y - body:GetPivot().Position.Y) / 5.2 -- they can still wait far away for the picture before this one
		if not main.fallen then
			main.actor:play(recovers(main, way), true, true)
			if not answered then main.actor:skip(0.3) end -- she knows what comes
		end
		local aside = answered and way or 0.3 * way -- there is nobody else in the picture when it is for herself
		FilmKit.settle(function()
			if answered then scene:put(unit, CFrame.lookAt(ground + v3(-7.4 * way, 0, 4.6), ground)) end
		end)
		scene:look("front", ground + v3(3 * way, 3.7, -8.8), ground + v3(-1.9 * aside, 3.5 * tall, 0.2), 50)
		scene:look("front", ground + v3(1.9 * way, 4.7 * tall, -6), ground + v3(-1.4 * aside, 4.75 * tall, 0.2), 37, 1.05, STYLE.Sine)
		scene:alone(unit)
		scene:hide(main, false)
	end
	Audio.play("water.flow")
	Effects.shockwave(ground + up * 0.12, WATER, 8, 0.5)
	fountain(scene.folder, ground, 7.4, main.form and 1 or main.height / 6, 1.05)
	for _, one in { main, unit } do scene:cover(scene:chest(one), 2, 1.2) end -- or their outlines would be drawn over the water
	task.wait(0.12)
	Audio.play("water.splash")
	task.spawn(WaterFx.splash(scene.folder, ground + up * 0.1, DEEP, 2.6, 0.6), 0.7, true)
	task.wait(0.34)
	stage.answered, stage.encore = answered, true
	stage.land()
	task.wait(0.76)

	if answered then
		-- The last drop of it was for her
		local spot, actor = unit.home, unit.actor
		actor:play("drop", true, true)
		FilmKit.settle(function() scene:put(unit, spot) end)
		scene:look("front", spot * v3(-1.7, 4.7, -6), spot * v3(0.15, 5.5, 0), 44)
		scene:look("front", spot * v3(-1.4, 4.9, -5.2), spot * v3(0.05, 5.2, 0), 40, 0.66, STYLE.Quad)
		scene:alone(unit)
		local head = actor.model.Head
		WaterFx.drip(scene.folder, function() return star(stage) - up * 0.4 end, function() return head.CFrame * v3(0, -0.12, -0.56) end, 0.08, WATER, 0.1, 0.18)
		Audio.play("water.touch")
		task.wait(0.4)
	end
	scene:cameraBack()
	unit.actor:rest(0.25)
end

---- Second Wish

-- One of somebody's acts, but with their weapon out of the way
local function bare(unit, name)
	local _, side = Moves.hand(unit)
	if unit.form then return name end
	local act, stance = table.clone(unit.actor.acts[name]), Cheers.stance(unit.def.id)
	for _, channel in { side < 0 and "right" or "left", "blade", "guard", "orb", "plant" } do
		act[channel] = { Acts.at(stance[channel] and stance[channel][1] or Acts.still[channel], 0.25) }
	end
	return act
end

-- The giant among those whom she helps, if there is one
local function giant(stage)
	for _, ally in stage.targets do
		if ally.form then return ally end
	end
	return nil
end

function Mira.special(stage)
	local scene, unit = stage.scene, stage.unit
	Moves.join(stage)
	local at = Moves.present(stage, "special", { v3(-1.9, 5, -5.8), v3(0.5, 4.5, 0), 45 }, { v3(-1.5, 4.9, -5), v3(0.4, 4.7, 0), 43 }, 0.5)
	local gone = Strokes.hover(function() return bowl(unit) end, stage.color, 0.42, true)
	Moves.till(stage, 0.6)

	-- The star flies off her hands, and the camera looks after it. High above it stops, and then it isn't one star any more
	gone()
	Audio.play("water.send")
	local from, high = bowl(unit), at(0.5, 8.4, -0.8)
	Effects.burst(from, "star", stage.color, 1, 0.1, BEHIND)
	scene:look("front", at(-2.1, 4.4, -7.8), at(0.4, 6.1, 0), 58, 0.26, STYLE.Quad)
	local around = at(3, 0, -0.4) - at(0, 0, 0) -- past her face, not over it
	Strokes.toss("Star", "Gem", stage.color, 1.3, from, high, 0.26, { bow = around, facing = true, wake = 0.22, shrink = -0.5, since = 0.1 })
	task.wait(0.24)
	local back = stage.revived
	Strokes.stand("Star", "Gem", function() return CFrame.lookAt(high, workspace.CurrentCamera.CFrame.Position) end, stage.color, 1.95, back and 2 or 0.2, { turn = 40, cut = true })
	task.wait(0.08)
	Effects.burst(high, "starlet", stage.color, 9, 0.8, BEHIND)
	if not back then
		for i = -3, 3, 2 do Strokes.toss("Star", "Gem", stage.color, 1, high, high + v3(i * 3.4, 3.4 - math.abs(i) * 1.3, -3), 0.2, { arc = 1.2, facing = true, wake = 0.18, shrink = 0 }) end
	end
	task.wait(0.08)

	if back then
		-- For someone who has fallen it comes down as it is, and they get up in its light. She stands behind them with open arms
		local ground, way = back.ground, -select(2, Moves.hand(back))
		FilmKit.settle(function() scene:put(unit, CFrame.lookAt(ground + v3(-6.6 * way, 0, 4.6), ground)) end)
		scene:look("front", ground + v3(3.2 * way, 3.4, -9.2), ground + v3(-1.9 * way, 3.2, 0.2), 50)
		scene:look("front", ground + v3(2.1 * way, 4.2, -6.8), ground + v3(-1.4 * way, 4.3, 0.2), 41, 1.5, STYLE.Sine)
		scene:alone(unit)
		Strokes.plunge("Star", "Gem", stage.color, 2, ground + v3(-1.5, 12, 1), ground + up, 0.26)
		task.wait(0.24)
		Audio.play("water.bless")
		Strokes.wave(ground, "Light", stage.color, 5, { tall = 1.8, seconds = 0.7 })
		stage.encore = true
		stage.land()
		back.actor:play(recovers(back, way, true), true, true)
		task.wait(0.46)
		unit.actor:play("glad", true)
		task.wait(0.84)
		scene:cameraBack()
		unit.actor:rest(0.25)
		return
	end

	-- For everyone else there is a small one: they look up to it. A bubble closes around them where it gets to them, and they feel how
	-- it holds
	Audio.play("water.veil")
	local touches = {}
	for _, ally in stage.targets do
		if ally == unit or ally.fallen then continue end
		local left = select(2, Moves.hand(ally)) < 0
		ally.actor:play(bare(ally, left and "gaze" or "gazeRight"), true, not ally.form)
		touches[ally] = bare(ally, left and "touch" or "touchRight")
	end
	FilmKit.settle()
	if giant(stage) then
		scene:cameraAllies(unit)
	else -- all of them, one behind the other, from the side she is on
		local first, last = math.huge, -math.huge
		for _, ally in stage.targets do first, last = math.min(first, ally.ground.X), math.max(last, ally.ground.X) end
		local middle, far = v3((first + last) / 2, unit.ground.Y, unit.ground.Z), math.max(0.78, (last - first + 6) / 24)
		local way = unit.ground.X > middle.X and 1 or -1
		local function seen(x, y, z) return middle + v3(x * way * far, y, z * far) end
		scene:look("front", seen(1.9, 3.6, -13.9), seen(0.8, 4.4, 0), 58)
		scene:look("front", seen(1.3, 3.4, -13.1), seen(0.55, 4.2, 0), 58, 1.2, STYLE.Sine)
	end
	stage.answered = true
	for i, ally in stage.targets do
		local tall = ally.height / 6
		task.delay((i - 1) * 0.06, function()
			local goal = ally.ground + up * 6.4 * tall -- the top of the bubble, not a face
			task.wait(Strokes.plunge("Star", "Gem", stage.color, 0.9, goal + v3(-2, 7, 1), goal, 0.22))
			Strokes.bubble(function() return ally.ground + up * 3.05 * tall end, 2.85 * tall, 1.1)
			Effects.burst(goal, "starlet", stage.color, 4, 0.5, BEHIND)
			Effects.shockwave(ally.ground + up * 0.15, WATER, 7 * tall, 0.5)
			scene:gleam(ally, stage.color)
			task.wait(0.16)
			if touches[ally] then ally.actor:play(touches[ally]) end
		end)
	end
	task.wait(0.34)
	stage.encore = true
	stage.land()
	task.wait(0.66)

	-- And the last one comes home to her staff
	unit.actor:play("wished", true, true)
	FilmKit.settle()
	scene:look("front", at(-1.9, 4.8, -6.2), at(0.8, 5.3, -0.7), 42)
	scene:look("front", at(-1.6, 4.9, -5.6), at(0.8, 5.2, -0.7), 40, 0.6, STYLE.Quad)
	scene:alone(unit)
	Strokes.plunge("Star", "Gem", stage.color, 0.7, star(stage) + v3(-1.2, 3.4, 0.4), star(stage), 0.16)
	task.wait(0.15)
	Audio.play("water.chime")
	Effects.burst(star(stage), "star", stage.color, 1, 0.12)
	Effects.light(star(stage), stage.color, 3, 8, 0.6)
	task.wait(0.32)
	scene:cameraBack()
	unit.actor:rest(0.25)
end

---- Rain of Wishes

local FROM = v3(-10, 26, 4) -- where the stars come from, seen from where they land: the upper right, as one sees the team
local GOLD = Color3.fromRGB(255, 214, 120) -- of the ones far away
local AMBER = Color3.fromRGB(255, 160, 70) -- of their light on her: anything paler would only make her face white

-- How the star is received by those who would hide it, or their face, with what they usually do when they catch something
local TAKES = {
	Bram = function(idle) -- on the rim of his shield, whose front is turned to whoever looks on: there it sits like a lamp, and he bends down to it
		return {
			to = 1.7, face = { { 0, "Calm" }, { 0.4, "Open" }, { 0.7, "Happy" } }, fists = { 0.4, 0.3 }, shine = 2.5, stuck = { idle.stuck[1] },
			hips = { { 0.2, 0.06, -0.1, 0, 4, -2 }, { 0.32, 0.06, -0.12, 0, 2, 0 }, { 0.44, 0.1, -0.62, 0, -6, 6, -3 }, { 0.72, 0.08, -0.5, 0, -10, 5, -3 }, { 1.3, 0.08, -0.5, 0, -10, 5, -3 }, { 1.7 } }, chest = { { 0.2, 0, -8 }, { 0.44, -8, 7 }, { 0.72, -14, 6, -3 }, { 1.3, -14, 7, -3 }, { 1.7 } },
			head = { { 0.2, -8, -16 }, { 0.32, -16, -6 }, { 0.46, -34, 16 }, { 0.8, -38, 14, -5 }, { 1.3, -36, 13, -5 }, { 1.7 } },
			right = { { 0.24, 0.4, -0.7, 0.2, 20 }, { 0.44, 0.44, -0.6, 0.3, 30 }, { 0.8, -0.1, -0.34, 0.66, 30, 40 }, { 1.3, -0.12, -0.32, 0.68, 30, 40 }, { 1.7 } },
		}
	end,
	Celeste = function() -- in her open hand, close to her, with her bow far away from it
		return {
			to = 1.7, face = { { 0, "Open" }, { 0.36, "Happy" } }, fists = { 0.6, 0 },
			hips = { { 0.24, 0.04, 0.02, 0, 12, -3, 2 }, { 0.4, 0.05, -0.24, 0, 14, 4, 3 }, { 0.66, 0.05, -0.08, 0, 14, 0, 4 }, { 1.3, 0.05, -0.08, 0, 14, 0, 4 }, { 1.7 } }, chest = { { 0.24, -6, -10 }, { 0.4, -6, 6, -2 }, { 0.66, -6, 2, -3 }, { 1.3, -6, 2, -3 }, { 1.7 } }, head = { { 0.22, 0, -18 }, { 0.42, 0, 14, 4 }, { 0.7, 2, 10, 7 }, { 1.3, 2, 9, 7 }, { 1.7 } },
			right = { { 0.24, -0.12, -0.56, 0.6, 20, 84, -10 }, { 0.4, -0.18, -0.8, 0.5, 18, 84, -10 }, { 0.66, -0.18, -0.64, 0.54, 18, 84, -10 }, { 1.3, -0.18, -0.66, 0.54, 18, 84, -10 }, { 1.7 } }, left = { { 0.24, 0.44, -0.7, 0.24, 16 }, { 1.3, 0.44, -0.72, 0.24, 16 }, { 1.7 } },
		}
	end,
}
local LANDS = 0.34 -- seconds after which something is in the hand of whoever catches it

-- Where that is: over a finger, or on the rim of a shield
local function holds(ally, low)
	if ally.def.id == "Bram" and not ally.form then return Moves.arm(ally).CFrame * v3(-0.8, 2.35, 0) end
	return finger(ally) - up * (low and 0.15 or 0)
end

-- The sky answers her. Everybody looks up, and for everybody but her one of the stars has a wish: every so many seconds the next one of
-- them gets there, and the first after wait seconds.
local function answer(stage, wait, every)
	local scene, unit, ground = stage.scene, stage.unit, FilmKit.middle(stage.allies)
	local team = {}
	for _, ally in stage.targets do
		if ally ~= unit then table.insert(team, ally) end
	end
	table.sort(team, function(a, b) return a.ground.X > b.ground.X end) -- from the left to the right of the picture
	for _, ally in team do
		if not ally.fallen then ally.actor:play(select(2, Moves.hand(ally)) < 0 and "gaze" or "gazeRight", true, not ally.form) end
	end
	FilmKit.settle()
	if giant(stage) then
		scene:cameraAllies()
	else
		scene:pan("front", { ground + v3(3.8, 3.6, -14), ground + v3(1.4, 5.8, 0), 58 }, { ground + v3(2.2, 3.1, -12.1), ground + v3(0.9, 5.1, 0), 58 }, 1.6, STYLE.Sine)
		if stage.sky and stage.sky.horn then Strokes.glint(stage.sky.horn, stage.color, 7, 0.55) end -- the moon has heard her
	end
	StarRain.fall(GOLD, 42, (workspace.CurrentCamera.CFrame.Position - ground).Magnitude, 1.9, 42, 0)
	Audio.play("water.sky")
	for i = 1, 6 do -- the ones that only fall for the beauty of it
		local spot = ground + v3((i * 0.618 % 1 * 2 - 1) * 12, 0, i % 2 == 0 and 4 or -3.6 + i % 3)
		task.delay(0.13 * i, function()
			task.wait(Strokes.plunge("Star", "Gem", stage.color, 0.7, spot + FROM, spot, 0.34))
			Effects.shockwave(spot + up * 0.15, stage.color, 4.4, 0.5)
		end)
	end
	for i, ally in team do
		local lands, own = wait + every * (i - 1), not ally.form and TAKES[ally.def.id]
		task.delay(lands - LANDS, function()
			if not ally.fallen then ally.actor:play(own and Acts.fill(own(ally.actor.acts.idle), ally.actor.acts.idle) or "catch") end
		end)
		task.delay(lands - 0.4, function()
			local function goal() return holds(ally, own) end
			local from = own and v3(goal().X > ally.ground.X and 11 or -11, 15, -2) or FROM * 0.7 -- from the side of a low hand, so never across the face
			task.wait(Strokes.toss("Star", "Gem", stage.color, own and 0.8 or 1, goal() + from, goal, 0.4, { spin = 1, arc = 0, tail = stage.color, facing = true }))
			if own and not ally.fallen then -- and there it stays
				Strokes.stand("Star", "Gem", function() return CFrame.lookAt(goal(), workspace.CurrentCamera.CFrame.Position) end, stage.color, 0.5, 1.2, { turn = 50, cut = true })
			end
			Audio.play("water.touch", Audio.tone(i))
			task.delay(0.5, Effects.rise(ally.ground, stage.color, 3.4)) -- around them, and it ends: it used to go on for the whole battle
			Strokes.ring(CFrame.new(ally.ground + up * 0.5), "Light", stage.color, 2.6, { spin = 200, tall = 0.6, seconds = 0.6 })
			Effects.burst(goal(), "starlet", stage.color, 4, 0.5, BEHIND)
		end)
	end
	task.wait(wait + every * #team - 0.08)
	stage.answered = true
	-- Her staff is up in the air, and her number would lie on it
	if not unit.form then unit.tells = unit.actor.model.Head.Position + v3(-2.6, 1.9, 0) end
	CameraRig.atCut(function() unit.tells = nil end)
	stage.land()
end

-- The first ones come down close to us, one after another, as large as she is, and the light of two of them runs over her. at: a place seen
-- from her
local function near(stage, at)
	for i, info in { { 0.02, 1.9, -3.4 }, { 0.16, 3.2, -2.6 }, { 0.26, -1.7, -2.2 }, { 0.34, 2.3, -3.2 }, { 0.44, 3.9, -1.6 }, { 0.52, 1.7, -3.3 }, { 0.6, -2.2, -1.4 } } do -- when, and where it passes her: to the side and in front
		local middle, way = at(info[2], 5, info[3]), v3(2.4, -6, 0)
		task.delay(info[1], Strokes.toss, "Star", "Gem", stage.color, 0.42 + 0.08 * (i % 3), middle - way, middle + way, 0.34, { arc = 0, facing = true, tail = stage.color, shrink = 0, wide = 0.9, cut = true })
	end
	for i = 0, 1 do
		task.delay(0.1 + 0.36 * i, function()
			local holder = Effects.makePart(CFrame.new(at(-4, 9, -3.4)), Vector3.one, 0.5)
			Effects.untilCut(holder)
			local lamp = Instance.new("PointLight")
			lamp.Color, lamp.Range = AMBER, 11
			lamp.Parent = holder
			Effects.animate(0.34, function(t)
				holder.Position = at(-4 + 7.5 * t, 9 - 7 * t, -3.4)
				lamp.Brightness = 0.7 * math.sin(math.pi * t)
			end)
		end)
	end
end

local DIM = 0.5 -- how much light there is at the title
function Mira.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	local actor = unit.actor
	local function at(x, y, z) return unit.home * v3(x, y, z) end
	FilmKit.opening(stage, nil, { lit = DIM }) -- her staff is white and stands close to the light
	for _, holder in stage.carried do holder:FindFirstChildOfClass("PointLight").Brightness /= DIM end

	-- The star of her staff draws a circle in the air
	actor:play("wishes", true, true)
	FilmKit.settle()
	stage.began = os.clock()
	scene:solo(nil)
	if giant(stage) and stage.sky then stage.sky.crescent:Destroy() end -- the giant stands where it hangs
	scene:pan("front", { at(-3.6, 3.9, -10), at(0.4, 4.4, 0), 54 }, { at(-2.8, 3.6, -9.4), at(0.5, 6, 0), 59 }, 0.8, STYLE.Sine)
	scene:alone(unit)
	local done = Strokes.wake(function() return star(stage) end, stage.color, 0.62, 0.46)
	Moves.till(stage, 0.62)
	Effects.light(at(0, 9, -2), stage.color, 3, 24, 0.6)
	Moves.till(stage, 0.78)
	done()

	-- She opens her arms, and the whole sky begins to fall
	actor:play("hopes", true, true)
	FilmKit.settle()
	scene:pan("front", { at(-2.6, 4.2, -7), at(0.7, 5.6, 0), 52 }, { at(-2.1, 3.9, -6.2), at(0.6, 5.9, 0), 54 }, 0.8, STYLE.Sine)
	scene:alone(unit)
	Audio.play("star.fall")
	StarRain.fall(GOLD, 48, 7, 1.4, 5, 0.3)
	near(stage, at)
	task.wait(0.68)

	actor:play("wishes", true, true)
	actor:skip(0.7)
	answer(stage, 0.46, 0.13)
	task.wait(0.74)

	-- And one has waited for her
	actor:play("thanks", true, true)
	FilmKit.settle()
	if stage.sky and stage.sky.crescent then stage.sky.crescent:Destroy() end -- one horn of the moon would look in at the edge of the picture
	scene:pan("front", { at(-4.6, 4.2, -5.2), at(0.7, 5.4, -0.7), 38 }, { at(-4.15, 4.3, -4.75), at(0.7, 5.4, -0.7), 36 }, 1, STYLE.Sine)
	scene:alone(unit)
	for i = 1, 6 do -- the last ones only float down, behind her
		local spot = at(3 + i % 3 * 1.6, 10.4 - i % 2 * 1.4, -4.6 + i * 1.3)
		Strokes.toss("Star", "Gem", stage.color, 0.24 + 0.08 * (i % 3), spot, spot + v3(0, -5, 0.8), 1.4 + 0.2 * (i % 3), { arc = 0, facing = true, shrink = 0, shine = 0.5, cut = true })
	end
	task.wait(Strokes.toss("Star", "Gem", stage.color, 0.5, function() return finger(unit) + v3(0.6, 1.6, -1.4) end, function() return finger(unit) end, 0.38, { arc = -0.3, facing = true, wake = 0.26, shrink = 0, cut = true }) - 0.02)
	Audio.play("water.catch")
	Audio.play("water.thanks")
	rests(stage, 0.42)
	task.wait(0.46)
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
	answer(stage, 0.42, 0.08)
	task.wait(0.6)
	scene:cameraBack()
	unit.actor:rest(0.25)
end

return Mira
