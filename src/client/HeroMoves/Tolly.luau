-- How Tolly fights: everything is a drum, the ground most of all. His moves keep time. Every beat is greater than the one before,
-- and the camera, the floor, his team and the enemies go along with it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Acts = require(ReplicatedStorage.Shared.Data.Acts)
local Colors = require(ReplicatedStorage.Shared.Data.Colors)
local Images = require(ReplicatedStorage.Shared.Data.Images)
local Audio = require(script.Parent.Parent.Audio)
local CameraRig = require(script.Parent.Parent.CameraRig)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local ImpactFrames = require(script.Parent.Parent.ImpactFrames)
local Moves = require(script.Parent.Parent.Moves)
local Strokes = require(script.Parent.Parent.Strokes)

local Tolly = {}

local up, v3 = Vector3.yAxis, Vector3.new
local STYLE = Enum.EasingStyle
local GOLD, EMBER, CREAM, SKY = Color3.fromRGB(255, 214, 102), Color3.fromRGB(255, 122, 89), Color3.fromRGB(255, 246, 224), Color3.fromRGB(122, 214, 255)
local PARTY = { GOLD, EMBER, CREAM, SKY }
local NOTE = Color3.fromRGB(255, 170, 80)
local REACH = 4.4 -- studs in front of him where his drum comes down
local BEAT = 0.42 -- seconds from one beat of his moves for the team to the next

-- One beat: a ring runs over the ground, so many studs far, the floor jumps up around it, and the camera gives way with it by
-- so many studs.
local function beat(stage, ground, reach, gives)
	local strong = reach / 16
	Audio.play("drum.beat", 1.25 - 0.3 * strong, 0.55 + 0.45 * strong)
	Effects.shockwave(ground + up * 0.2, stage.color, reach * 2, 0.4 + 0.25 * strong)
	task.delay(0.06, Effects.shockwave, ground + up * 0.2, GOLD, reach * 1.5, 0.45 + 0.25 * strong)
	Strokes.wave(ground, "Blaze", stage.color, 1.8 + 2.6 * strong, { tall = 0.6 + 1.2 * strong, seconds = 0.34 + 0.16 * strong })
	Effects.slabs(ground, math.floor(5 + 5 * strong), 1.6 + 2 * strong, 0.4 + 0.4 * strong, 0.05 * strong)
	Effects.dustRing(ground, 2 + 6 * strong, 0.25 + 0.3 * strong, math.floor(5 + 6 * strong))
	CameraRig.dip = math.max(CameraRig.dip, gives / 0.35)
	FilmKit.shake(0.25 + strong)
end

-- A note that flies up behind everybody, in a curve that goes so many studs aside. The one right behind it is its thin edge.
local function note(from, to, aside, size, seconds)
	local face, edge = Strokes.new("Note", "Gem", NOTE, seconds + 0.1), Strokes.new("Note", "Gem", Color3.new(1, 1, 1), seconds + 0.1)
	task.spawn(Effects.animate, seconds, function(t)
		local risen = 1 - (1 - t) ^ 2
		local spot = from:Lerp(to, risen) + Vector3.xAxis * aside * math.sin(math.pi * risen)
		local place = CFrame.lookAt(spot, workspace.CurrentCamera.CFrame.Position) * CFrame.Angles(0, 0, math.sign(aside) * (0.35 - 0.6 * t))
		local wide, clear = size * math.min(1, 0.3 + t * 5), math.clamp((t - 0.7) / 0.3, 0.03, 1) -- never quite solid: then the sun would bleach them
		face(place, wide, clear)
		edge(place * CFrame.new(0, 0, 0.3), wide * 1.1, clear)
	end)
end

-- The beat shines on all of them, but only along their outlines: a light at their feet turns them white in the engine.
local function warm(stage)
	for _, ally in stage.allies do
		if not ally.fallen then stage.scene:gleam(ally, GOLD) end
	end
end

-- A rocket goes up and opens.
local function rocket(from, to, color, size, seconds)
	Effects.star(from, to, color, 0.12 * size ^ 0.5, seconds, STYLE.Linear)
	Audio.play("drum.rocket")
	task.delay(seconds, function()
		Strokes.bloom(to, color, size, 1.4, CREAM)
		Audio.play("drum.work", 1.3 - size * 0.04, 0.5 + size * 0.04)
	end)
end

-- What comes out of whoever Drum Strike hits: no flames, but a firework behind their head, and with every blow a greater one.
local function sparks(position, stage, strength)
	stage.tollyWorks = (stage.tollyWorks or 0) + 1
	local away = workspace.CurrentCamera.CFrame.LookVector * v3(1, 0, 1)
	Strokes.bloom(position + away.Unit * 5 + up * 2.2, PARTY[stage.tollyWorks % 3 + 1], 1.4 + 0.9 * stage.tollyWorks + 1.2 * strength, 0.55, CREAM)
end

---- What his team does to the music

-- An act for anybody: the numbers in it come on top of how they stand.
local function swung(ally, act)
	for channel, still in Acts.still do
		local stands = ally.actor.acts.idle[channel]
		local first = stands and stands[1] or still
		for _, row in act[channel] or {} do
			for i = 2, #first do row[i] = first[i] + (row[i] or 0) end
		end
	end
	return act
end

-- Everybody else who can go along: call(ally, how many studs away). A giant has no knees.
local function others(stage, call)
	for _, ally in stage.allies do
		if ally ~= stage.unit and not ally.fallen and not ally.form then call(ally, math.abs(ally.ground.X - stage.unit.ground.X)) end
	end
end

-- Their knees give way to a beat, and their heads go along.
local function nod(stage, deep)
	others(stage, function(ally, far)
		task.delay(far * 0.004, function()
			ally.actor:play(swung(ally, {
				to = 0.4, face = "Happy", sway = 0.5, hips = { { 0.07, 0, -0.5 * deep, 0, 0, 7 * deep }, { 0.26, 0, 0, 0, 0, -2 }, { 0.4 } },
				chest = { { 0.08, 0, 9 * deep }, { 0.28, 0, -4 }, { 0.4 } }, head = { { 0.11, 0, 12 * deep }, { 0.3, 0, -4 }, { 0.4 } },
			}), true)
		end)
	end)
end

-- What each of them does when it has done them good: a fist goes up, or a chin. The rest open their eyes to it.
local FISTS, CHINS = { Juno = true, Kai = true, Bram = true }, { Orion = true, Sable = true }

-- The great beat throws them up, the nearer the sooner, and with the next one all of them are down again. Then, one after the
-- other, they show how good that was, and nod to one more.
local function rouse(stage, high)
	local lands, order = os.clock() + BEAT, 0
	others(stage, function(ally, far)
		local mine = order * 0.08
		order += 1
		task.delay(far * 0.012, function()
			if ally.moving then return end
			local air = lands - os.clock()
			local shows, id = air + 0.14 + mine, ally.own.def.id
			local proud = CHINS[id]
			local chin = proud and 1 or 0
			local act = swung(ally, {
				to = air + 1.3, sway = 0.6, face = { { 0, "Shock" }, { air, "Closed" }, { shows, proud and "Happy" or "Grin" } },
				cues = { { air, burst = "puff", color = Color3.fromRGB(214, 204, 240), count = 3, size = 0.34, up = 0.15 } },
				hips = { { 0.05, 0, -0.3, 0, 0, 5 }, { air * 0.45, 0, 0.02, 0, 0, -7 }, { air + 0.05, 0, -0.62, 0, 0, 10 }, { air + 0.12, 0, -0.62, 0, 0, 10 }, { shows + 0.12, 0, 0.04, 0, 0, -4 }, { air + BEAT + 0.05, 0, -0.3, 0, 0, 4 }, { air + BEAT + 0.25, 0, 0, 0, 0, -2 } },
				chest = { { 0.05, 0, 8 }, { air * 0.45, 0, -12 }, { air + 0.06, 0, 13 }, { air + 0.13, 0, 13 }, { shows + 0.13, 0, -9 - 4 * chin }, { air + BEAT + 0.06, 0, 2 - 6 * chin }, { air + BEAT + 0.27, 0, -7 - 4 * chin } },
				head = { { 0.05, 0, 8 }, { air * 0.45, 0, -14 }, { air + 0.08, 0, 13 }, { air + 0.14, 0, 13 }, { shows + 0.16, 0, -7 - 9 * chin }, { air + BEAT + 0.09, 0, 9 - 10 * chin }, { air + BEAT + 0.3, 0, -5 - 7 * chin } },
				leftFoot = { { 0.06 }, { air * 0.5, 0, 0.3, 0.1, 0, 36 }, { air } }, rightFoot = { { 0.05 }, { air * 0.5, 0, 0.45, -0.15, 0, 44 }, { air } },
			})
			if FISTS[id] then
				act[ally.actor.acts.catch.left and "left" or "right"] = { { air, 0.5, -0.5, 0.4, 24, 0, 0, 0 }, { shows + 0.1, 0.4, 0.66, 0.24, 20, 0, 0, 0 }, { shows + 0.2, 0.42, 0.36, 0.3, 26, 0, 0, 0 }, { shows + 0.32, 0.4, 0.62, 0.24, 20, 0, 0, 0 } }
				act.fists = { 1, 1 }
			end
			ally.actor:play(act)
			stage.scene:move(ally, ally.home, air, high, STYLE.Linear)
		end)
	end)
end

---- Drum Strike

function Tolly.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local more = main.bulk - 1
	stage.sparks = sparks
	local function seen(eye, at) return main.ground + eye * v3(1 + 0.6 * more, 1, 1 + 0.6 * more), main.ground + at + up * 3 * more end
	-- The camera goes around the two of them with every blow, from behind him to where one sees both faces
	Moves.approach(stage, "basic", 5.4, 0.1, function()
		scene:cameraClash(main, { v3(9.8, 2.6, 10.6), v3(0, 4.3, 4.6), 58 }, { v3(10.8, 2.4, 7.8), v3(-0.4, 4.6, 3), 52 }, 0.4, STYLE.Quint, nil, 50)
	end)
	Audio.play("drum.whirl")
	Moves.till(stage, 0.14)
	main.unlit = true -- the first two are only sparks, and the light is kept for the third one
	Moves.tap(stage)
	local eye, at = seen(v3(11, 2.6, 6.8), v3(-0.3, 7, 2.9))
	scene:look("side", eye, at, 51, 0.24, STYLE.Quad) -- up with him …
	Moves.till(stage, 0.41)
	Audio.play("drum.swing")

	-- … and down on their head with the second one, which stops there for a blink
	eye, at = seen(v3(10.8, 3.2, 5.8), v3(-0.3, 5.6, 2.8))
	scene:look("side", eye, at, 50, 0.1, STYLE.Quad)
	Moves.till(stage, 0.5)
	Audio.play("drum.bonk")
	main.unlit = true
	Moves.tap(stage, main, 0, "crushed")
	Effects.shockwave(main.ground + up * (main.height + 0.2), stage.color, 9, 0.3)
	CameraRig.dip = math.max(CameraRig.dip, 0.4)
	FilmKit.shake(0.45)

	-- The third one is the ground itself, right in front of them, and it makes even them hop
	Moves.till(stage, 0.67)
	Audio.play("drum.swing", 0.85)
	eye, at = seen(v3(10.4, 2.4, 4.9), v3(-0.1, 3.9, 3.3))
	scene:look("side", eye, at, 47, 0.1, STYLE.Quad)
	Moves.till(stage, 0.76)
	local ground = unit.spot * v3(0, 0, 1.3 - REACH)
	stage.encore = true
	beat(stage, ground, 12, 0.3)
	Strokes.crack(ground, "Magma", nil, 5, 1.2)
	task.spawn(function()
		task.wait(0.12)
		if not main.fallen then scene:move(main, main.home, 0.3, 0.9 / main.bulk, STYLE.Linear) end
	end)
	Moves.blow(stage, 0.09, 0, main.actor.kind and main.actor.kind.acts.dazed and "dazed" or "stagger")
	if stage.last then return end
	task.wait(0.16)
	Moves.land(stage, "lands", { v3(-2.2, 2.6, -8.4), v3(2.4, 3.5, 0), 55 }, { v3(-1.8, 3, -7.2), v3(2.1, 3.9, 0), 51 }, 0.45)
end

---- Rally Beat

-- In front of all of them, from low down, near studs away: he is the largest, and everybody else stands beside him. high: where
-- the camera is, tall: how high it looks. Returns a view for BattleScene:pan.
local function stageView(stage, near, high, tall, fov)
	local home, center = stage.unit.home.Position, stage.scene.CENTER.X
	local x, more = home.X - center, stage.scene:_giant()
	local outer = math.abs(x) > 6 -- at the end of the line: the whole line has to fit in beside him
	return {
		v3(center + x * (outer and 0.3 or 0.5), home.Y + high, home.Z - near - (outer and 1.4 or 0) - (more and 4 + 8 * more or 0)),
		v3(center + x * (outer and 0.24 or -0.06), home.Y + tall + (more and 3 or 0), home.Z), fov,
	}
end

function Tolly.skill(stage)
	local scene, unit = stage.scene, stage.unit
	Moves.join(stage)
	-- One finger gives the time, with the drum beside his face
	local at = Moves.present(stage, "skill", { v3(-1.5, 5, -5.6), v3(0.5, 4.9, 0), 46 }, { v3(-1.2, 4.9, -4.8), v3(0.45, 4.9, 0), 44 }, 0.4)
	local ground = at(0.85, 0, -4.2) -- where he drums

	-- The first beat is all drum, the second one is all of him, from the side where his drum hides nobody …
	Moves.till(stage, BEAT - 0.09)
	scene:pan("front", { at(-0.6, 4, -7.6), at(0.8, 0.9, -4.1), 46 }, { at(-0.5, 3.6, -7.3), at(0.8, 0.7, -4.1), 44 }, 0.3)
	scene:alone(unit)
	Moves.till(stage, BEAT)
	beat(stage, ground, 4, 0.1)
	Moves.till(stage, 1.5 * BEAT)
	scene:pan("front", { at(-1.4, 2.5, -10.8), at(-0.35, 3.5, 0), 50 }, { at(-1.26, 2.4, -10), at(-0.35, 3.2, 0), 50 }, 0.4, STYLE.Quad)
	Moves.till(stage, 2 * BEAT)
	beat(stage, ground, 8, 0.2)
	nod(stage, 0.7)

	-- … and for the third he leaps out before all of them. It throws them up, and they come down ready to fight
	Moves.till(stage, 2.36 * BEAT)
	local front = unit.home * CFrame.new(0.4 * (scene.CENTER.X - unit.home.Position.X), 0, -3) -- a bit towards the middle
	local flight = stage.began + 3 * BEAT - os.clock()
	scene:pan("front", stageView(stage, 13, 2.3, 6.4, 57), stageView(stage, 12.6, 2.3, 3.6, 56), flight, STYLE.Quad, Enum.EasingDirection.In)
	Audio.play("drum.leap")
	task.spawn(scene.move, scene, unit, front, flight, 0, STYLE.Linear)
	Moves.till(stage, 3 * BEAT)
	local middle = front * v3(0, 0, -REACH)
	beat(stage, middle, 16, 0.4)
	stage.answered = true
	warm(stage)
	rouse(stage, 1.5)
	for i = -2, 2 do -- between their heads and over them, but none where his fist goes up
		local place = v3(scene.CENTER.X + i * 6, unit.home.Position.Y, unit.home.Position.Z + 5)
		if math.abs(place.X - unit.home.Position.X + 3) < 1 then continue end
		task.delay(0.03 * math.abs(i), note, place + up * 3, place + v3(i < 0 and 2 or -2, 9 + 1.2 * (i % 2), 0), i < 0 and -1.6 or 1.6, 1.7, 0.46)
	end
	Moves.till(stage, 3 * BEAT + 0.14)
	unit.actor:play("stomps", true)
	Moves.till(stage, 3 * BEAT + 0.2)
	stage.land()

	-- His boot goes on with it. The camera stays so far away that it has all four of them
	local near = stageView(stage, 14.2, 2.6, 3.9, 54)
	local aside = v3(0.25 * (scene.CENTER.X - unit.home.Position.X), 0, 0) -- whoever stands on the outer side would be cut off
	scene:look("front", near[1] + aside, near[2], near[3], 0.9, STYLE.Sine)
	for i = 4, 5 do
		Moves.till(stage, i * BEAT)
		Audio.play("drum.small", 0.8 + 0.08 * i, 0.9)
		Effects.burst(front * v3(1, 2, -1.6), "firework", PARTY[i - 3], 4, 0.4)
		Effects.shockwave(front * v3(1, 0.2, -1.6), GOLD, 9, 0.35)
		CameraRig.dip = math.max(CameraRig.dip, 0.4)
		warm(stage)
	end
end

---- Encore

function Tolly.special(stage)
	local scene, unit = stage.scene, stage.unit
	local at = nil
	Moves.join(stage)
	at = Moves.present(stage, "special", { v3(-1, 4.9, -6.6), v3(0.75, 5, 0), 44 }, { v3(-1.3, 5, -5.2), v3(0.7, 5.1, 0), 44 }, 0.6)
	Audio.play("drum.ready")
	task.wait(0.5)

	-- They want to hear it again. Everyone is there when his drum goes up, and with the first note it throws them off their feet
	stage.began = os.clock() -- and not after the frames that the cut waits for
	unit.actor:play("encore", true, true)
	FilmKit.settle()
	Audio.play("drum.leap")
	scene:pan("front", stageView(stage, 12.4, 3.2, 5.2, 57), stageView(stage, 13.4, 3.6, 4.6, 57), 1.2, STYLE.Sine)
	others(stage, function(ally)
		ally.actor:play(swung(ally, { to = 0.5, face = "Open", hips = { { 0.2, 0, -0.3, 0, 0, 4 } }, chest = { { 0.2, 0, 5 } }, head = { { 0.2, 0, -4 } } }), true)
	end)
	Moves.till(stage, 0.36)
	local middle = at(0, 0, -REACH)
	beat(stage, middle, 16, 0.4)
	stage.answered = true
	rouse(stage, 1.7)
	-- Sparks fly out of it over everybody's heads: behind each of them opens one in their colour …
	local function behind(who, high) return v3(scene.CENTER.X + (who.home.Position.X - scene.CENTER.X) * 1.5, unit.home.Position.Y + high, unit.home.Position.Z + 9) end
	others(stage, function(ally, far) task.delay(far * 0.014, rocket, middle + up * 0.6, behind(ally, 11.4 + far * 0.2), Colors(ally.own.def).color, 6, 0.2) end)
	task.wait(0.18)
	stage.land()

	-- … with the second beat they are all down again, and with the third one his own opens, the greatest of all
	Moves.till(stage, 0.36 + BEAT)
	Audio.play("drum.small", 1, 0.9)
	CameraRig.dip = math.max(CameraRig.dip, 0.6)
	FilmKit.shake(0.3)
	Moves.till(stage, 0.36 + 2 * BEAT - 0.24)
	rocket(middle + up * 0.6, behind(unit, 9.6), GOLD, 12, 0.24)
	scene:look("front", at(-2.6, 3.3, -13.2), at(-0.3, 4.6, 0), 53, 0.5, STYLE.Quad) -- one sees him beam with it, and all the others beside him
	Moves.till(stage, 0.36 + 2 * BEAT)
	CameraRig.dip = math.max(CameraRig.dip, 0.8)
	task.wait(0.28)
end

---- Grand Finale

local DRUM = v3(6.2, 5, 6.2) -- the greatest drum of the festival: how far it reaches, and how big it is upwards
local TOP = 0.84 * DRUM.Y -- where he stands on it
local GIVES = { 0.35, 0.5, 0.85 } -- how its skin gives way to each of the three blows. It gets three quarters as many studs down
local FLIES = { { -16, 21, 5 }, { 15, 25, 6.5 }, { -9, 31, 8 }, { 9, 18, 10 }, { 0, 28, 15 } } -- the fireworks over the enemies: to the right, up, size
local HOOP, STUDS = 6.3, 26 -- how far the golden hoop around the skin reaches, and of how many pieces it is

-- The drum, where he stands in line, with its flame towards the camera. Its hoop stays where it is, and the skin inside of it gives
-- way to every blow and trembles, with him on it. Returns a function that hits it, for the i-th of three times, and its part.
local function newDrum(stage)
	local home, draw, drum = stage.unit.home, Strokes.new("Drum", "Drum", nil, 8)
	local turned, beaten, deep = home * CFrame.Angles(0, math.pi, 0), -9, 0
	local function low() -- how many studs the skin is down: soon after the blow the most, and then it springs back twice
		local since = os.clock() - beaten
		return deep * math.exp(-since * 4.5) * math.sin(since * 21)
	end
	task.spawn(Effects.animate, 7.8, function()
		draw(turned, DRUM * v3(1, 1 - low() / TOP, 1), 0, 1 + 1.6 * math.exp((beaten - os.clock()) * 7))
	end)
	for i = 1, STUDS do
		local angle = i / STUDS * 2 * math.pi
		local piece = Effects.makePart(home * CFrame.Angles(0, angle, 0) * CFrame.new(0, TOP - 0.05, -HOOP), v3(2 * HOOP * math.sin(math.pi / STUDS) + 0.12, 0.62, 0.42))
		piece.Transparency, piece.Material, piece.Color = 0, Enum.Material.SmoothPlastic, i % 2 == 0 and GOLD or GOLD:Lerp(EMBER, 0.35)
		piece.Parent = drum.Parent
	end
	local function hit(i)
		beaten, deep = os.clock(), GIVES[i]
		Audio.play("drum.beat", 1.25 - i * 0.12, 0.7 + i * 0.12)
		Effects.shockwave(home * v3(0, TOP + 0.4, 0), i == 3 and CREAM or PARTY[i], 12 + 4 * i, 0.4)
		CameraRig.dip = math.max(CameraRig.dip, 0.25 + 0.3 * i)
		FilmKit.shake(0.2 + i * 0.4)
	end
	local function on() -- he stands on its skin
		task.spawn(stage.scene.ride, stage.scene, stage.unit, function() return home + up * (TOP - low()) end)
	end
	return hit, on, drum
end

-- His shadow on the skin, from the first picture on: wide and faint, and small and dark when he lands, after so many seconds.
local function shadow(home, seconds)
	local part, labels = Effects.picture(home * CFrame.new(0, TOP + 0.06, 0) * CFrame.Angles(math.pi / 2, 0, 0), 9, Images.glow, Color3.fromRGB(12, 4, 28), 1, seconds + 0.2)
	task.spawn(Effects.animate, seconds, function(t)
		part.Size = v3(9 - 5 * t, 9 - 5 * t, 0.05)
		for _, label in labels do label.ImageTransparency = 0.3 - 0.3 * t end
	end)
end

-- All of them go off over the enemies, each greater than the one before. every: seconds from one to the next.
local function salute(stage, every)
	local scene, foes, ground = stage.scene, stage.foes, FilmKit.middle(stage.foes)
	FilmKit.brace(foes)
	for i, foe in foes do task.delay(0.04 * i, scene.move, scene, foe, foe.home, 0.32, 1.3 / foe.bulk, STYLE.Linear) end -- the last beat gets to them
	scene:pan("behind", { ground + v3(5.4, 2, 16), ground + v3(0, 11.6, -4), 68 }, { ground + v3(4, 2.2, 15), ground + v3(0, 13, -4), 66 }, 0.8, STYLE.Quad)
	for i, spot in FLIES do
		rocket(ground + v3(spot[1] * 0.6, 0, -11), ground + v3(spot[1], spot[2], -14), PARTY[i % #PARTY + 1], spot[3], 0.18)
		task.wait(every)
	end
	task.wait(0.14 + every * 2.5)
	local view = { ground + v3(-12.6, 3, 17.4), ground + v3(0, 6.2, -1), 62 }
	ImpactFrames.play(stage, ground + up * 4, { pattern = "blooms", struck = foes, view = view })
	scene:pan("behind", view, { ground + v3(-13.4, 3.2, 18.6), ground + v3(0, 6.2, -1), 62 }, 0.7, STYLE.Quint)
	for i, foe in foes do Strokes.bloom(scene:chest(foe) + v3(0, 5.4, -3.4), PARTY[i % #PARTY + 1], 4.6, 0.9, CREAM) end
	Strokes.bloom(ground + v3(2, 21, -14), EMBER, 11, 1.2, GOLD)
	Strokes.crack(ground, "Magma", nil, 13, 2)
	Effects.shockwave(ground + up * 0.3, stage.color, 40, 0.7)
	Effects.light(ground + up * 6, stage.color, 4, 36, 0.8)
	Audio.play("drum.finale")
	FilmKit.shake(1.8)
	stage.land()
end

-- A wheel of fire that his hammer draws while he goes over it: the bow lies around his hips, with its head at the drum.
local function wheel(unit, seconds)
	local weapon, last = unit.actor.model.Weapon, nil
	local draw = Strokes.new("Arc", "Fire", EMBER, seconds + 0.1)
	Effects.animate(seconds, function(t)
		local tip, along = weapon.Tip.WorldPosition, weapon.Tip.WorldPosition - weapon.Base.WorldPosition
		local middle = tip - along.Unit * 7.4
		local out = (tip - middle).Unit
		local way = last and out - last or Vector3.zero -- where it goes to
		last = out
		way -= out * way:Dot(out)
		if way.Magnitude < 1e-3 then return end
		draw(CFrame.fromMatrix(middle, -way.Unit, (-out):Cross(-way.Unit), -out), v3(7.8, 2.6, 7.8), math.clamp(math.abs(t - 0.45) * 2.6 - 0.3, 0, 1), 1.2)
	end)
end

-- The last beat: a ring of light flies past the camera, and all the rockets are off.
local function finale(stage, hit)
	local function at(x, y, z) return stage.unit.home * v3(x, y, z) end
	hit(3)
	Effects.shockwave(at(0, TOP + 1.4, 0), GOLD, 46, 0.4)
	for i = -3, 3 do -- the stars that are painted on its skin fly up from it
		local from = at(i * 1.05, TOP + 0.2, 3.9 - 0.2 * i * i)
		Strokes.toss("Star", "Gem", CREAM, 0.34 + 0.08 * (i % 3), from, from, 0.58 + 0.05 * (i % 2), { arc = 2.6 + 0.8 * (i % 3), facing = true, shrink = 0 })
	end
	for i = -4, 4 do -- from all around it, only not from where the camera is
		local out = CFrame.Angles(0, math.rad(i * 36), 0) * v3(0, 0, 9)
		Effects.star(at(out.X, 0.4, out.Z), at(out.X * 1.5, 52, out.Z * 1.5), PARTY[i % #PARTY + 1], 0.36, 0.62)
		Effects.burst(at(out.X, 0.6, out.Z), "firework", PARTY[i % #PARTY + 1], 3, 0.3)
	end
	Audio.play("drum.rocket", 0.8)
end

function Tolly.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	local home = unit.home
	local function at(x, y, z) return home * v3(x, y, z) end
	local _, painted = Strokes.new("Drum", "Drum", nil, 0.1)
	Effects.foreshow(painted, 1)
	-- A flash and not a veil: the picture behind him is there one frame later. The flames stay behind the drum on his shoulder
	FilmKit.opening(stage, "louder", { flash = GOLD, brief = 0.14, seconds = 0.86, room = 3.4 })

	-- There it is, all of it. He comes down on it, the camera comes down with him, and that is the first beat
	-- (first he is up there, then the drum and the cut: until it he is still seen where he was, and that would be inside of it)
	stage.began = FilmKit.place(stage, home + up * TOP, "finale")
	local hit, on, drum = newDrum(stage)
	on()
	shadow(home, stage.began + 0.4 - os.clock())
	scene:look("front", at(-5, 17, -13), at(-0.6, 5.2, 0), 50)
	scene:look("front", at(-4.4, 6.4, -10), at(0.7, 7.4, 0), 56, stage.began + 0.4 - os.clock(), STYLE.Quad, Enum.EasingDirection.In)
	Moves.till(stage, 0.4)
	hit(1)
	rocket(at(9, 2, 12), at(15, 22, 26), GOLD, 8, 0.24)
	scene:look("front", at(-3.8, 5.8, -9.4), at(0.7, 7.6, 0), 56, 0.3, STYLE.Quad)

	-- With the second one he is right before us, laughing, and behind him one opens that is in time
	Moves.till(stage, 0.5)
	rocket(at(10, 2, 14), at(16, 17, 22), EMBER, 10, 0.24)
	Moves.till(stage, 0.7)
	scene:pan("front", { at(-4.5, TOP + 1.9, -5.5), at(-0.1, TOP + 3.3, 0), 50 }, { at(-4, TOP + 1.8, -4.9), at(-0.1, TOP + 3.5, 0), 50 }, 0.34, STYLE.Quad)
	Moves.till(stage, 0.74)
	hit(2)
	for side = -1, 1, 2 do rocket(at(-8 * side, 2, 12), at(-14 * side, 21 + side, 25), side < 0 and SKY or EMBER, 10.5, 0.24) end

	-- Up he goes, all stretched out, in front of the golden one
	Moves.till(stage, 1.01)
	scene:pan("front", { at(-2.8, 6.8, -11.4), at(-0.5, 9.6, 0), 57 }, { at(-2, 8, -13), at(-1.4, 13, 0), 58 }, 0.22, STYLE.Quad)
	Audio.play("drum.leap", 0.9)
	rocket(at(-5, 2, 14), at(-11.5, 16, 17), GOLD, 12, 0.18)
	task.spawn(wheel, unit, 0.48) -- gone before he turns to us again, when one would see it from its edge
	Moves.till(stage, 1.36)
	scene:look("front", at(-3, 10.4, -10.4), at(0, 5.2, 0), 57, 0.24, STYLE.Quad, Enum.EasingDirection.In) -- down with him
	Moves.till(stage, 1.6)
	finale(stage, hit)
	unit.actor:stop(0.06)
	task.wait(0.3)
	salute(stage, 0.08)
	task.wait(0.5)

	-- He takes a bow, and jumps when the last rocket opens
	stage.began = FilmKit.place(stage, home + up * TOP, "bow")
	on()
	scene:pan("front", { at(-3.4, TOP + 3, -6.6), at(0.7, TOP + 3.6, 0), 52 }, { at(-2.6, TOP + 2.8, -6.2), at(0.7, TOP + 4.4, 0), 54 }, 1, STYLE.Sine)
	Effects.untilCut(drum.Parent)
	rocket(at(-5, 0, 30), at(-7, 21, 32), SKY, 8, 0.24)
	Moves.till(stage, 0.5)
	rocket(at(20, 0, 18), at(24, 22, 20), GOLD, 14, 0.26)
	Moves.till(stage, 0.98)
	hit(1)
	task.wait(0.1)
end

---- The same with the films off, right after a cut-in

Tolly.quick = {}

-- Only the last of the three blows
function Tolly.quick.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	local home = unit.home
	local function at(x, y, z) return home * v3(x, y, z) end
	stage.began = FilmKit.place(stage, home + up * TOP, "finale", function() unit.actor:skip(1.31) end) - 1.31
	local hit, on, drum = newDrum(stage)
	on()
	scene:pan("front", { at(-3.4, 14, -14), at(0, 8, 0), 58 }, { at(-3.2, 10.6, -11), at(0, 5.4, 0), 57 }, stage.began + 1.6 - os.clock(), STYLE.Quad, Enum.EasingDirection.In)
	scene:alone(unit)
	Effects.untilCut(drum.Parent)
	Moves.till(stage, 1.59)
	finale(stage, hit)
	task.wait(0.26)
	salute(stage, 0.03)
	if stage.last then return end
	task.wait(0.5)
	FilmKit.home(stage)
end

return Tolly
