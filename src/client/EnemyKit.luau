-- What the moves of enemies are made of (see EnemyMoves): how a turn of theirs begins, and how whoever they strike sees it coming
-- and takes it. Heroes have more of that in Moves.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Acts = require(ReplicatedStorage.Shared.Data.Acts)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local Effects = require(script.Parent.Effects)
local Strokes = require(script.Parent.Strokes)

local EnemyKit = {}

local v3, up = Vector3.new, Vector3.yAxis
local DUST, SPARK = Color3.fromRGB(214, 204, 240), Color3.fromRGB(255, 214, 150)

---- On their way

-- Somebody flies so fast that their cloak leaves smoke in its own shape behind: a veil from each of these bones. It has torn ends, since
-- every bone goes its own way. threads: { bone, width in studs }, color, dark: how it looks at the body and at its end, seconds: how
-- long it is. Returns what ends it; it is gone with the next cut at the latest.
function EnemyKit.shroud(unit, threads, color, dark, seconds)
	local actor, ends = unit.actor, {}
	for i, thread in threads do
		ends[i] = Strokes.wake(function() return actor:where(thread[1]) end, color, thread[2] * actor.size, seconds * (1 - 0.12 * (i % 3)), 6, dark)
	end
	return function()
		for _, finish in ends do finish() end
	end
end

---- Turns

-- The front of whoever has the turn, as soon as it begins: nobody knows yet what it will do. act: what it does meanwhile, from and
-- to: { from, at, fov }, seen from its place in the studs of a body that isn't enlarged. Its move goes on in this picture, but not
-- before some seconds are over: until then one couldn't read what it does.
function EnemyKit.present(scene, unit, act, from, to, seconds)
	local size, ground = unit.actor.size, unit.home.Position
	local function seen(view) return { ground + view[1] * size, ground + view[2] * size, view[3] } end
	unit.actor:play(act, true, true)
	scene:put(unit, unit.home)
	scene:pan("behind", seen(from), seen(to), 0.9 * unit.actor.slow, Enum.EasingStyle.Quad)
	scene:alone(unit)
	Effects.quench() -- what a hero has set on fire isn't there any more
	scene.poised = { unit = unit, cuts = CameraRig.cuts, till = os.clock() + seconds }
end

-- How a move begins. If somebody's ultimate has come between, that picture is shown once more.
function EnemyKit.open(stage, ready)
	local poised = stage.scene.poised
	if not (poised and poised.unit == stage.unit and poised.cuts == CameraRig.cuts) then ready(stage.scene, stage.unit) end
	stage.scene:setActive(nil)
	local left = stage.scene.poised.till - os.clock()
	if left > 0 then task.wait(left) end
end

-- Whether the picture is already that of the next one, who doesn't care how somebody else gets home.
function EnemyKit.passed(stage)
	local poised = stage.scene.poised
	return poised ~= nil and poised.unit ~= stage.unit and poised.cuts == CameraRig.cuts
end

-- The blow has landed. The picture goes on to the face of whoever has taken it, until the next turn has a picture of its own. Whoever
-- has struck goes home behind it. side: from which side one has seen the blow (see BattleScene:cameraClash). Returns whether it does:
-- giants, the fallen and the next turn don't have that picture.
EnemyKit.CUTS = 0.13 -- seconds from the end of the blow until then
function EnemyKit.answer(stage, side)
	local scene, main = stage.scene, stage.main
	if main.form or main.fallen or EnemyKit.passed(stage) then return false end
	local turned = main.spot * CFrame.Angles(0, main.aside or 0, 0)
	local head = main.spot * turned:PointToObjectSpace(main.actor.model.Head.Position) -- they aren't turned to the lens any longer then
	local function view(far, fov)
		local eye = head + v3(3.8 * side, 0.1, -5) * far
		return { eye, CameraRig.aim(eye, head, fov, 0.5 - 0.1 * side, 0.36), fov }
	end
	scene:pan("front", view(1.14, 44), view(1, 42), 0.9, Enum.EasingStyle.Quad)
	CameraRig.follow(main.actor.model.Head, 14) -- they are still being pushed
	scene:alone(main)
	Effects.quench() -- splinters of the blow would fly past right before the lens
	return true
end

-- The same for a guardian, and then the way home: he is so large that something of him would hang right before that lens, so nobody sees
-- him until the next picture. goes: how he gets home
function EnemyKit.leave(stage, side, goes)
	local cuts = CameraRig.cuts
	EnemyKit.answer(stage, side)
	if CameraRig.cuts ~= cuts then stage.scene:without(stage.unit) end
	task.spawn(goes, stage)
	task.wait(0.1)
	stage.scene:cameraBack()
end

---- Whoever is struck

-- The ground on which they find the one they go for. A giant is far behind her lantern: she is struck on her gown or, for whoever
-- can fly, on her breast. high: how far up, in studs.
local GOWN = 3.6 -- studs from the middle of a giant to where something strikes her
function EnemyKit.mark(stage, high)
	local main = stage.main
	if not main.form then return main.ground end
	local ground = main.actor.anchor.Position - Vector3.zAxis * GOWN
	main.wound = ground + up * high
	return ground
end

-- Where somebody stands to strike whoever is on that ground, some studs away from them. They come a little from the far side of the
-- picture, or one would only see a shoulder and a back of them. angle: how far, in degrees. side: where the camera is (see
-- BattleScene:cameraClash).
function EnemyKit.before(ground, far, angle, side)
	local way = v3(math.sin(math.rad(angle)) * side, 0, math.cos(math.rad(angle)))
	return CFrame.lookAlong(ground - way * far, way)
end

-- Whoever is about to be hit looks at what comes, even if they are turned to the lens. place: where that is, or nil: then they look
-- wherever their act does.
function EnemyKit.eye(main, place)
	if main.form then return end
	local turned = main.spot * CFrame.Angles(0, main.aside or 0, 0)
	main.actor.acting.watch = place and turned:PointToObjectSpace(place)
end

-- How each of them holds what they have before them: the numbers of some channels (see Data.Acts). Whoever has acts of their own for
-- what follows (guardLow, guardHigh, driven, dragged) isn't in here
local GUARDS = {
	Kai = { right = { 0.1, -0.06, 0.56, 40 }, blade = { -0.66, 0.72, 0.2 }, grab = { 1, 1.9 } },
	Astra = { right = { 0.16, 0.12, 0.6, 34 }, blade = { -0.86, 0.5, 0.1 }, left = { 0.3, 0.3, 0.6, 24 } },

	Celeste = { left = { 0.1, 0.02, 0.7, 30, -40 }, weapon = { 1 }, right = { 0.1, 0.1, 0.5, 40 } },
	Juno = { right = { 0.1, -0.1, 0.54, 30 }, blade = { -0.75, 0.6, 0.2 }, grab = { 1, 1.4 } },
	Mira = { right = { 0.02, 0, 0.68, 24 }, blade = { -0.35, 0.93, 0.1 }, grab = { 1, -0.9 }, across = { 0.8, 0.3, -0.52 } },
	Orion = { left = { 0.2, 0.1, 0.78, 10, 0, -60 }, orb = { 0, 0.2, 1.5, 120 }, right = { 0.3, -0.3, 0.3 } },
	Sable = { right = { 0, 0.02, 0.54, 40 }, blade = { -0.9, 0.2, 0.36 }, left = { 0.1, -0.2, 0.4, 40 } },
	Tolly = { right = { 0.2, -0.1, 0.54, 30 }, blade = { -0.9, 0.42, 0 }, grab = { 1, 1.6 } },
}
-- across: where a weapon that they usually hold upright points while something comes down on it
local HANDS = { left = true, right = true }
local HIGH = 0.4 -- how much further up their hands are for something that comes from above, in lengths of their arm

local function at(seconds, pose) return { seconds, table.unpack(pose) } end

-- The rows of an act for what they hold: the same pose at every one of these times. lift, push: how much further up and to the
-- front their hands are at each of them, across: whether they hold it across. Then it goes back to how they stand.
local function hold(act, id, keys, back)
	local across = GUARDS[id].across
	for channel, pose in GUARDS[id] do
		if channel == "across" then continue end
		local rows = {}
		for i, key in keys do
			local row = at(key[1], channel == "blade" and key[4] and across or pose)
			if HANDS[channel] then
				row[3] += key[2]
				row[4] += key[3]
			end
			rows[i] = row
		end
		if back then table.insert(rows, { back }) end
		act[channel] = rows
	end
	return Acts.fill(act, Acts.of(id).idle)
end

local acts = {} -- what has been made already

local function made(id, name, make)
	acts[id] = acts[id] or {}
	acts[id][name] = acts[id][name] or make()
	return acts[id][name]
end

-- They see it coming: one foot goes back, they go down in their knees and pull what they have before them. high: it comes from
-- above, and they look up at it. slowly: it takes its time, and so do they: at first they only look up at it and shrink back, and what
-- they hold goes up over their heads with the step back. Whatever hits them ends it.
function EnemyKit.guard(units, high, slowly)
	for i, unit in units do
		if unit.fallen or unit.form then continue end
		local id = unit.def.id
		local act = Acts.of(id)[high and "guardHigh" or "guardLow"] or slowly and made(id, "slowly", function()
			return hold({
				to = 3, sway = 0.3, face = "Stern", settle = 0.25, shine = 2,
				hips = { { 0.08, 0, -0.12, -0.16, 8, -5 }, { 0.18, 0, -0.34, -0.2, 10, -7 }, { 0.36, 0, -0.42, -0.2, 12, -6 }, { 0.44, 0, -0.3, -0.3, 20, -5 }, { 0.54, 0, -0.76, -0.08, 28, 8 }, { 3, 0, -0.8, -0.08, 28, 8 } },
				chest = { { 0.08, 4, 5 }, { 0.18, 6, -4 }, { 0.36, 6, -6 }, { 0.54, -8, -16 }, { 3, -8, -16 } }, head = { { 0.1, 0, -16 }, { 0.2, 0, -26 }, { 0.36, 0, -30 }, { 0.54, -4, -34 }, { 3, -4, -34 } },
				leftFoot = { { 0.36 }, { 0.5, 0, 0, 0.6, -6 }, { 3, 0, 0, 0.6, -6 } }, rightFoot = { { 0.08, 0.14, 0.1, -0.2, 14, 12 }, { 0.17, 0.2, 0, -0.34, 24, 6 }, { 0.36, 0.2, 0, -0.34, 24, 12 }, { 0.45, 0.26, 0.2, -0.8, 34, 24 }, { 0.53, 0.28, 0, -1.12, 42, 18 }, { 3, 0.28, 0, -1.12, 42, 18 } },
			}, id, { { 0.18, -0.04, -0.12 }, { 0.36, -0.02, -0.14 }, { 0.52, HIGH, 0, true }, { 3, HIGH, 0, true } })
		end) or made(id, high and "high" or "low", function()
			local lean, lift = high and -16 or 6, high and HIGH or 0
			return hold({
				to = 3, sway = 0.3, face = "Stern", settle = 0.25, shine = 2,
				hips = { { 0.07, 0, -0.2, -0.12, 14, -3 }, { 0.17, 0, -0.62, 0.02, 28, 10 }, { 3, 0, -0.66, 0.02, 28, 10 } },
				chest = { { 0.07, 4, -8 }, { 0.17, -8, lean }, { 3, -8, lean } }, head = { { 0.09, -4, high and -34 or -6 }, { 3, -4, high and -34 or 0 } },
				leftFoot = { { 0.08, 0, 0.16, 0.5, 0, -8 }, { 0.16, 0, 0, 0.84, -6 }, { 3, 0, 0, 0.84, -6 } }, rightFoot = { { 0.09, 0.2, 0.14, -0.5, 30, 22 }, { 0.18, 0.28, 0, -0.8, 42, 14 }, { 3, 0.28, 0, -0.8, 42, 14 } },
			}, id, { { 0.15, lift, 0, high }, { 3, lift, 0, high } })
		end)
		task.delay((i - 1) * 0.04, function()
			if not unit.fallen then unit.actor:play(act, true) end
		end)
	end
end

-- What a blow does to somebody in their own way ("hurt" or "stagger"), without the flames that some of them throw up then: those
-- would seem to come from the blow. First of all they shut an eye and clench their teeth.
local WINCES = 0.3 -- seconds
function EnemyKit.struck(unit, name)
	if unit.form then return end
	return made(unit.def.id, name, function()
		local act = table.clone(Acts.of(unit.def.id)[name])
		local cues = {}
		for _, cue in act.cues or {} do
			if cue.burst ~= "flame" then table.insert(cues, cue) end
		end
		act.cues, act.face = cues, { { 0, "Wince" }, { WINCES, "Pain" }, { 0.6, "Stern" } }
		return act
	end)
end

-- Something heavy comes down on what they hold before them: first their knees give in under it, and then it pushes them over the
-- ground until their boots hold. After that they hop back into line.
local HOLDS = 0.16 -- seconds until they are pushed
EnemyKit.HOLDS = HOLDS
function EnemyKit.driven(unit, studs)
	if unit.form then return end
	local id = unit.def.id
	return Acts.of(id).driven or made(id, "driven" .. studs, function()
		return hold({
			to = 1.75, sway = 0, settle = 0.35, strains = true, face = { { 0, "Wince" }, { WINCES, "Teeth" }, { 0.8, "Stern" } }, cues = { { 1.44, sound = "land", volume = 0.5, burst = "puff", color = DUST, count = 4, size = 0.34, up = 0.2 } },
			body = { { HOLDS, 0, 0, -0.12 }, { HOLDS + 0.08, 0, 0, -0.42 * studs }, { HOLDS + 0.2, 0, 0, -0.8 * studs }, { HOLDS + 0.38, 0, 0, -studs }, { 1.16, 0, 0, -studs }, { 1.3, 0, 0.55, -0.45 * studs }, { 1.43 }, { 1.75 } },
			hips = { { 0.05, 0, -1.2, -0.1, 26, 12 }, { HOLDS, 0, -1.5, -0.1, 26, 16 }, { HOLDS + 0.12, 0, -1.2, 0.3, 26, 24 }, { HOLDS + 0.4, 0, -1.28, 0.24, 26, 20 }, { 1.12, 0, -1.02, 0.1, 24, 12 }, { 1.28, 0, -0.1, 0, 16, 6 }, { 1.45, 0, -0.62, 0, 16, 10 }, { 1.75 } },
			chest = { { 0.05, -8, 12 }, { HOLDS, -8, 20 }, { HOLDS + 0.12, -8, 14 }, { 1.12, -6, 4 }, { 1.75 } }, head = { { 0.05, -4, 14 }, { HOLDS, -4, 22 }, { HOLDS + 0.2, -4, 8 }, { 0.8, -4, -8 }, { 1.2, -2, -6 }, { 1.75 } },
			leftFoot = { { 0.05, 0, 0, 0.84, -6 }, { 1.14, 0, 0, 0.84, -6 }, { 1.28, 0, 0.12, 0.6, 0, 12 }, { 1.42 }, { 1.75 } }, rightFoot = { { 0.05, 0.28, 0, -0.8, 42, 14 }, { HOLDS + 0.1, 0.28, 0, -1.05, 42, 30 }, { 1.14, 0.28, 0, -1, 42, 26 }, { 1.3, 0.24, 0.14, -0.5, 36, 24 }, { 1.44 }, { 1.75 } },
		}, id, { { 0.05, -0.12, -0.16, true }, { HOLDS, -0.2, -0.22, true }, { HOLDS + 0.2, -0.06, -0.06 }, { 1.12, -0.04, -0.02 } }, 1.6)
	end)
end

-- Something before them draws them in, over so many studs: they lean back against it with their heels in the ground, and what they
-- hold is pulled out of their hands nearly.
function EnemyKit.dragged(unit, studs)
	local id = unit.def.id
	return Acts.of(id).dragged or made(id, "dragged" .. studs, function()
		return hold({
			to = 1.2, sway = 0, face = "Pain", settle = 0.3,
			body = { { 0.1, 0, 0, 0.1 * studs }, { 0.3, 0, 0, 0.4 * studs }, { 0.66, 0, 0, studs }, { 1.2, 0, 0, studs } },
			hips = { { 0.1, 0, -0.7, -0.3, 22, -4 }, { 0.3, 0, -0.95, -0.6, 24, -12 }, { 0.66, 0, -0.8, -0.55, 24, -16 }, { 1.2, 0, -0.8, -0.55, 24, -16 } },
			chest = { { 0.12, -8, 14 }, { 0.3, -8, 22 }, { 0.66, -6, 30 }, { 1.2, -6, 30 } }, head = { { 0.12, -4, 6 }, { 0.3, 14, 12, 8 }, { 0.66, 20, 14, 10 }, { 1.2, 20, 14, 10 } },
			leftFoot = { { 0.1, 0, 0, 0.95, -4, -14 }, { 1.2, 0, 0, 0.95, -4, -14 } }, rightFoot = { { 0.12, 0.28, 0, -0.5, 40, -4 }, { 1.2, 0.28, 0, -0.45, 40, -6 } },
		}, id, { { 0.12, 0.02, 0.08 }, { 0.66, 0.1, 0.26 }, { 1.2, 0.1, 0.26 } })
	end)
end

-- Sparks and dust under their boots while something pushes them, for some seconds.
function EnemyKit.skid(unit, seconds)
	if unit.form or unit.fallen then return end
	local body = unit.actor.model
	Audio.play("stone.grind", 1.35, 0.8)
	local ends = os.clock() + seconds
	while os.clock() < ends do
		for _, side in { "LeftFoot", "RightFoot" } do
			local ground = body[side].Position * v3(1, 0, 1) + up * (unit.home.Y + 0.15)
			Effects.burst(ground, "sparkle", SPARK, 3, 0.36)
			Effects.burst(ground - Vector3.zAxis * 0.5, "puff", DUST, 1, 0.36)
		end
		task.wait(0.04)
	end
end

return EnemyKit
