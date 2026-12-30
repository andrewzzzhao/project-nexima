-- How Bram fights: like the wall he guards. Whatever his shield touches freezes, and whatever hits it breaks.
local TweenService = game:GetService("TweenService")

local Audio = require(script.Parent.Parent.Audio)
local CameraRig = require(script.Parent.Parent.CameraRig)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local ImpactFrames = require(script.Parent.Parent.ImpactFrames)
local Moves = require(script.Parent.Parent.Moves)
local Strokes = require(script.Parent.Parent.Strokes)
local Surfaces = require(script.Parent.Parent.Surfaces)

local Bram = {}

local up, v3, turned = Vector3.yAxis, Vector3.new, CFrame.Angles
local STYLE = Enum.EasingStyle
local WHITE, PALE = Color3.new(1, 1, 1), Color3.fromRGB(190, 228, 255)
local ICE = Color3.fromRGB(148, 196, 240) -- laid over the pictures of ice, so that only its edges are white
local WINDOW = Color3.fromRGB(236, 178, 108)
local DARK, GLOOM = Color3.fromRGB(58, 24, 104), Color3.fromRGB(150, 76, 240) -- what breaks on his shield
local FORMS = { "Fang", "Twins", "Needles", "Fan", "Stump" } -- shapes of ice. All of them are about 4 studs high and lean forwards
local PLACE = 6 -- studs from one hero in the row to the next

local function ease(t, style, direction) return TweenService:GetValue(math.clamp(t, 0, 1), style, direction or Enum.EasingDirection.Out) end

-- Where the tip of his shield stands, and the middle of the snowflake on its front.
local function tip(unit) return (unit.actor.model.Weapon.CFrame * v3(0, -2.05, 0)) * v3(1, 0, 1) + up * unit.ground.Y end
local function front(unit) return unit.actor.model.Weapon.CFrame * v3(0, 0.2, -0.5) end

-- In the next picture, some of the others aren't there: its edge would cut them in two. out(x): who that is, by their place in the row
local function without(scene, out)
	CameraRig.atCut(function()
		for _, ally in scene.units do
			if ally.side == "ally" and not ally.fallen and not ally.form and out(ally.ground.X) then scene:without(ally) end
		end
	end)
end

---- Ice

-- Something of ice that comes out of the ground (see Strokes.rise). It has shades: only its edges are as white as snow.
local function freeze(shape, place, size, seconds, info)
	info.shine = info.shine or 0.4
	local part = Strokes.rise(shape, "Frost", PALE, place, size, seconds, info)
	part:FindFirstChildOfClass("SurfaceAppearance").Color = info.color or ICE
	return part
end

-- Ice that runs over the ground, block after block in three sizes, all of them leaning to where it goes. bow is how far it goes
-- out of its way. tall: the largest ones, in studs.
local function run(from, to, bow, tall, seconds)
	local count = math.max(3, math.floor((to - from).Magnitude / 1.35))
	local function at(s) return from:Lerp(to, s) + bow * math.sin(math.pi * s) end
	Strokes.line(from + up * 0.1, to + up * 0.1, PALE, 0.08, seconds, seconds + 0.5)
	for i = 1, count do
		local s = i / count
		local ahead = (at(math.min(1, s + 0.05)) - at(s - 0.05)).Unit
		local size = tall / 4 * ({ 1, 0.46, 0.7 })[i % 3 + 1]
		local spot = at(s) + ahead:Cross(up) * (i % 2 == 0 and 0.5 or -0.4) * size
		task.delay((i - 1) / count * seconds, freeze, FORMS[i % #FORMS + 1], CFrame.lookAlong(spot, ahead) * turned(-0.34, 0, 0), size, 0.55, { grows = 0.07, shine = 0.35 })
	end
end

-- A shield of ice like his own that stands before somebody: a snow crystal opens, and the ice grows out from its middle between its
-- six arms, which stay as the ribs of it. It is blue, only its rim is as white as they are, and one sees through it. place is its
-- middle and looks away from whoever it protects, or a call that returns that. high: in studs. stays: it is still there in the next
-- picture. Returns a call that lets it flare up.
local function guard(place, high, seconds, stays)
	local where = type(place) == "function" and place or function() return place end
	local flake, arms = Strokes.new("Flake", "Gem", PALE, seconds + 0.1)
	local pane, ice = Strokes.new("Aegis", "Frost", nil, seconds + 0.1)
	local function leave() -- with the cut: the view after it may begin right in it
		for _, part in { arms, ice } do Effects.untilCut(part.Parent) end
	end
	if stays then CameraRig.atCut(leave) else leave() end
	local size, flared = high / 2.13, -1
	task.spawn(Effects.animate, seconds, function(t)
		local time = t * seconds
		local opened, filled = ease(time / 0.18, STYLE.Back), ease((time - 0.1) / 0.22, STYLE.Quart)
		local gone, flare = math.clamp((time - seconds + 0.2) / 0.2, 0, 1) ^ 1.5, math.max(0, 1 - (os.clock() - flared) / 0.3)
		local at = where()
		flake(at * CFrame.new(0, size * 0.08, size * -0.3) * turned(0, 0, 1.6 * (1 - opened)), size * 0.74 * math.max(0.02, opened), math.max(0.3 - 0.2 * flare, gone), 0.3 + 0.5 * math.max(0, 1 - time / 0.3) + 0.6 * flare)
		pane(at, size * (0.3 + 0.7 * filled) * (1 + 0.08 * gone + 0.06 * flare), filled <= 0 and 1 or math.max(0.45 - 0.1 * flare, gone), 0.4 + 0.4 * math.max(0, 1 - math.max(0, time - 0.1) / 0.4) + 0.5 * flare)
	end)
	return function() flared = os.clock() end
end

-- It has begun to snow behind him, until the camera cuts. at(x, y, z) is a place, seen from him.
local function snow(at)
	for i = 1, 8 do
		local draw, part = Strokes.new("Flake", "Gem", PALE, 3)
		Effects.untilCut(part.Parent)
		local size, turn = 0.1 + 0.04 * (i % 3), i * 2.4
		task.spawn(Effects.animate, 3, function(t)
			local spot = at(4 - 1.4 * i + 0.4 * math.sin(t * 5 + turn), 8 - i * 5 % 8 * 0.7 - t * (5 + i % 3), 2 + i % 3)
			draw(CFrame.lookAt(spot, workspace.CurrentCamera.CFrame.Position) * turned(0, 0.4 * math.sin(t * 9 + turn), t * 3), size, math.max(0, 1 - t * 12), 0.3)
		end)
	end
end

-- His breath in the cold: a little cloud that comes straight out of his mouth, and is gone again at once
local function breathe(unit)
	local mouth = Effects.makePart(unit.actor.model.Head.CFrame * CFrame.new(0, -0.3, -0.62), Vector3.one * 0.1, 1)
	local cloud = Effects.emitter("puff", WHITE, 0.1)
	cloud.EmissionDirection, cloud.SpreadAngle, cloud.Speed, cloud.Drag = Enum.NormalId.Front, Vector2.new(7, 7), NumberRange.new(2.6, 3.4), 3
	cloud.Lifetime, cloud.Transparency, cloud.ZOffset = NumberRange.new(0.3, 0.4), NumberSequence.new(0.6, 1), 0
	cloud.Parent = mouth
	cloud:Emit(3)
end

---- What breaks on it

-- A bolt of darkness that flies from one place to another. Waits until it is there. stays: for how many seconds one sees it there,
-- or until somebody hides what this returns
local function bolt(from, to, size, seconds, stays)
	local draw, part = Strokes.new("Fang", "Gem", DARK, seconds + (stays or 0.1))
	Strokes.tail(part, Vector3.zero, DARK:Lerp(GLOOM, 0.5), size * 0.4, 0.07)
	local way = CFrame.lookAlong(Vector3.zero, to - from)
	Effects.animate(seconds, function(t) draw((way + from:Lerp(to, t)) * turned(-math.pi / 2, 0, 0) * turned(0, t * 5, 0), v3(size * 0.5, size, size * 0.5), 0, 1.4) end)
	if not stays then part.Transparency = 1 end
	return part
end

-- It breaks: its splinters fly to all sides and back to where it came from (out). low: only to the sides and down, for views where
-- his face is right over the shield.
local function shatter(place, out, size, count, low)
	local plane = CFrame.lookAlong(place, out)
	local eye = (workspace.CurrentCamera.CFrame.Position - place).Unit -- there the flash is before the shield, and not beside it
	Audio.play("hit.Void", 1.1)
	Effects.burst(place, "shard", GLOOM, count, 0.4 + 0.12 * size)
	Effects.burst(place + eye * 0.6, "star", PALE, 1, 0.16 + 0.08 * size)
	Effects.light(place + eye * 2 - up * (low and 1 or 0), GLOOM:Lerp(WHITE, 0.4), low and 1.1 or 1.6 + 0.3 * size, 12 * size, 0.35)
	for i = 1, count do
		local angle, far = i / count * 2 * math.pi + 0.3, size * (2.2 + 0.8 * (i % 3))
		if low then angle = math.pi * (0.94 + 1.12 * (i - 0.5) / count) end
		local goal = plane * v3(math.cos(angle) * far, math.sin(angle) * far * 0.7, -far * (0.25 + 0.2 * (i % 2)))
		Strokes.toss(i % 2 == 0 and "Fang" or "Splinter", "Gem", i % 3 == 0 and GLOOM or DARK, size * (0.09 + 0.05 * (i % 3)), place, goal, 0.34 + 0.07 * (i % 3), { arc = 0.4 * size, spin = 2, lean = 40 * i, shrink = 0.7, since = 0.4 })
	end
end

-- The fist of a golem, seen from its middle, with its knuckles to the front: shape, colour, place and size
local STONE, GOLD = Color3.fromRGB(62, 54, 98), Color3.fromRGB(242, 192, 104)
local FIST = {
	{ "Boulder", STONE, CFrame.identity, v3(0.64, 0.58, 0.6) }, { "Boulder", STONE:Lerp(DARK, 0.4), CFrame.new(0.1, -0.5, -0.4), v3(0.44, 0.17, 0.22) },
	{ "Boulder", STONE:Lerp(DARK, 0.25), CFrame.new(0, 0, 1.55), v3(0.56, 0.56, 0.85) },
}
-- Its golden band is of hammered plates with a rivet on each, and it is broken: two of them are gone
for i = 1, 9 do
	if i == 2 or i == 6 then continue end
	local around = turned(0, 0, i * 2 * math.pi / 9)
	table.insert(FIST, { "Boulder", GOLD:Lerp(DARK, i % 2 * 0.14), CFrame.new(0, 0, 0.74) * around * CFrame.new(0, 0.5, 0), v3(0.38, 0.09, 0.15) })
	table.insert(FIST, { "Boulder", GOLD:Lerp(WHITE, 0.45), CFrame.new(0, 0, 0.74) * around * CFrame.new(0, 0.56, 0), v3(0.07, 0.06, 0.07) })
end
for i = -1.5, 1.5 do table.insert(FIST, { "Boulder", STONE:Lerp(WHITE, 0.12), CFrame.new(0.32 * i, 0.08, -0.52), v3(0.17, 0.36, 0.26) }) end

-- And one of them comes too close to the cold: with its knuckles already on the shield, the fist of a golem is caught by ice that grows
-- around it, and hangs there for some seconds until that breaks. The pieces fall to his left: his face is on the other side.
local function hang(from, to, size, seconds)
	local way = (to - from).Unit
	local flat = CFrame.lookAlong(to, way)
	local stones, claws = {}, {}
	for i, piece in FIST do stones[i] = Strokes.new(piece[1], nil, piece[2], seconds + 0.4) end
	local function fist(at, clear)
		for i, draw in stones do draw((flat.Rotation + at) * CFrame.new(FIST[i][3].Position * size) * FIST[i][3].Rotation, FIST[i][4] * size, clear) end
	end
	local rests = to - way * 0.8 * size
	Effects.animate(0.16, function(t) fist(from:Lerp(rests, t), 0) end)
	Audio.play("ice.grow", 1.3)
	Audio.play("stone.hurt", 1.2, 0.5)
	Effects.burst(to, "shard", PALE, 4, 0.4)
	FilmKit.shake(0.4)
	for i = 1, 5 do
		local out = (flat * turned(0, 0, i * 2 * math.pi / 5)).RightVector
		local along = (out * 0.5 - way).Unit
		local draw, _, surface = Strokes.new("Fang", "Frost", nil, seconds + 0.1)
		surface.Color = ICE
		claws[i] = { draw, CFrame.fromMatrix(to + out * 0.78 * size, along:Cross(out).Unit, along), size * (0.2 + 0.05 * (i * 3 % 4)) }
	end
	Effects.animate(seconds, function(t)
		local time = t * seconds
		for i, claw in claws do
			local grown = ease((time - 0.012 * i) / 0.1, STYLE.Back)
			claw[1](claw[2], claw[3] * v3(0.8, math.max(0.02, grown), 0.8), 0, 0.4 + 1.2 * math.max(0, 1 - time / 0.2))
		end
	end)
	fist(rests, 1)
	for _, claw in claws do claw[1](claw[2], claw[3], 1) end
	Audio.play("ice.break", 1.1)
	for i = 1, 8 do
		local spot = rests - way * size * 0.28 * i
		if i % 2 == 0 then Effects.burst(spot, "shard", PALE, 2, 0.4) end
		Strokes.toss(i % 4 == 3 and "Splinter" or "Boulder", nil, i % 4 == 3 and GOLD or STONE, size * (0.17 + 0.06 * (i % 3)), spot, spot + v3(-0.9 - 0.6 * (i % 3), -1.2 - 0.35 * i, -0.6), 0.34, { arc = 0.5, spin = 1.5, lean = 40 * i, shrink = 0.6, since = 0.5 })
	end
end

---- Frost Bash

-- Where he passes with his shield before him, the ground freezes on both sides, like a wave at the bow of a ship.
local function plough(unit, from, seconds)
	local last, ends = 0, os.clock() + seconds
	while os.clock() < ends do
		local way = unit.spot.Position - from
		if way.Magnitude > last + 2 then
			last = way.Magnitude
			for side = -1, 1, 2 do
				local out = way.Unit:Cross(up) * side
				local size = 0.2 + 0.1 * (math.floor(last) % 3)
				freeze(FORMS[(math.floor(last) + side) % #FORMS + 1], CFrame.lookAlong(unit.spot.Position + out * 1.7, out - way.Unit * 0.8) * turned(-0.3, 0, 0), size, 0.5, { grows = 0.06, shine = 0.35 })
			end
		end
		task.wait()
	end
end

-- A knock that goes through an enemy without moving it from its place
local function knock(stage, main, hard)
	Audio.play("hit.soft")
	Effects.hit(stage.scene:chest(main), stage.element, 0.5, stage, nil, false, stage.unit.spot.Position + up * 3)
	main.actor:jolt(hard)
end

function Bram.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	-- The wall comes towards whoever looks on, step by step, until the shield is all one sees
	scene:arrive(unit)
	local start = unit.spot.Position
	local way = ((main.ground - start) * v3(1, 0, 1)).Unit
	local across = way:Cross(up) -- to his right
	local function ahead(x, y, z) return start + across * x + up * y + way * z end
	local function beside(x, y, z) return across * x + up * y - way * z end -- to his right, and from the enemy back to him
	scene:pan("front", { ahead(3, 1.5, 14.4), ahead(-0.4, 3.5, 0), 38 }, { ahead(2.4, 1.3, 16.4), ahead(-0.5, 3.3, 5), 54 }, 0.42, STYLE.Quad)
	scene:alone(unit)
	task.spawn(plough, unit, start, 0.8)
	Moves.approach(stage, "basic", 4, 0.1, function()
		scene:cameraClash(main, { beside(12.2, 2.2, 3.6), beside(0, 4, 2.4), 54 }, { beside(11.4, 2.4, 2.4), beside(0, 4.1, 1.8), 52 }, 1, STYLE.Quint, nil, 50)
	end)
	FilmKit.shake(0.5)

	-- Out of his knees, with the tip of the shield under its chin: only its head goes back
	Audio.play("ice.heave")
	Moves.till(stage, 0.2)
	Audio.play("ice.knock")
	knock(stage, main, 0.8)
	FilmKit.shake(0.4)
	Moves.till(stage, 0.45)
	Audio.play("swing.heavy", 0.9)
	Moves.till(stage, 0.54)

	-- Then all of him is behind it. Between the shield and the enemy a snow crystal opens, as flat as the shield itself. It goes along
	-- with them and breaks when the enemy flies off
	local PUSH, FAR = 0.26, 3
	Audio.play("ice.bash")
	local shield = unit.actor.model.Weapon
	local function contact() return CFrame.lookAlong(shield.Position + way * 1.1 - across * 1.3, shield.CFrame.LookVector) end
	Strokes.stand("Flake", "Gem", contact, PALE, 4, PUSH + 0.2, { turn = 40, thick = 1.4, shine = 0.5 })
	FilmKit.shake(1)
	stage.encore = true
	local acts = main.actor.kind.acts
	Moves.blow(stage, 0.1, 0.3, acts.dazed and "dazed" or acts.staggerLeft and "staggerLeft" or "stagger") -- its arms aren't in the way, and its head flies back
	if stage.last then return end

	-- And this wall goes on: he pushes it over the ground, and its feet draw two furrows that freeze, until one last heave throws it off
	Audio.play("ice.skid")
	task.spawn(scene.move, scene, main, main.spot * CFrame.new(0, 0, FAR), PUSH, 0, STYLE.Sine)
	task.spawn(scene.move, scene, unit, unit.spot * CFrame.new(0, 0, -FAR), PUSH, 0, STYLE.Sine)
	scene:look("side", main.ground + beside(10.8, 2.4, -0.4), main.ground + beside(0, 4, -1.2), 52, PUSH + 0.1, STYLE.Quad)
	for side = -1, 1, 2 do
		local foot = main.ground + across * side * 0.9 + up * 0.12
		Strokes.line(foot - way * 0.6, foot + way * FAR, PALE, 0.15, PUSH, 1)
		for i = 1, 3 do
			task.delay(i * PUSH / 3, freeze, FORMS[i + 1], CFrame.lookAlong(foot + across * side * 0.5 + way * i * 0.9, across * side - way * 0.6) * turned(-0.3, 0, 0), 0.2 + 0.07 * i, 0.6, { grows = 0.07 })
		end
	end
	Effects.dustRing(main.ground, 2.6, 0.5, 8)
	task.wait(PUSH + 0.05)
	Audio.play("ice.knock", 0.85)
	if not main.fallen then knock(stage, main, 1) end
	Effects.burst(scene:chest(main) - way * 1.8, "shard", PALE, 9, 0.7)
	task.spawn(scene.move, scene, main, main.spot * CFrame.new(0, 0, 1.4), 0.14, 0, STYLE.Quad)
	FilmKit.shake(0.6)
	task.wait(0.1)
	task.delay(0.31, function() -- when he comes down
		if unit.fallen then return end
		FilmKit.shake(1)
		Effects.slabs(unit.home.Position, 6, 2.6, 0.9, 0.02)
	end)
	without(scene, function(x) return x > unit.home.X + 1 end)
	Moves.land(stage, "lands", { v3(3.8, 3.4, -8.8), v3(-0.8, 6.6, 0), 56 }, { v3(3, 3.2, -6.8), v3(-0.8, 3.3, 0), 48 }, 0.4, 0.03)
	if not unit.fallen then unit.actor:rest(0.7) end
end

---- Glacier Guard

-- He can guard himself, too: the ice grows on his own shield, and he knocks on it to show how strong it is now.
local function guardSelf(stage, at)
	local scene, unit = stage.scene, stage.unit
	local shield = unit.actor.model.Weapon
	scene:look("front", at(3.4, 3, -7.4), at(-0.9, 3.4, 0), 49, 0.6, STYLE.Sine)
	Audio.play("ice.aegis")
	guard(function() return shield.CFrame * CFrame.new(0, 0, -0.5) end, 5.2, 1.3)
	task.wait(0.24)
	stage.answered = true
	stage.land()
	unit.actor:play("nods", true)
	task.wait(0.8)
	if not unit.fallen then unit.actor:rest(0.5) end
end

function Bram.skill(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	Moves.join(stage)
	local at = Moves.present(stage, "skill", { v3(3.6, 2.5, -8.8), v3(-0.8, 5, 0), 56 }, { v3(3, 2.2, -7.4), v3(-0.9, 3.1, 0), 50 }, 0.6)
	Audio.play("ice.heave", 0.9, 0.8)
	Moves.till(stage, 0.43)
	local foot = tip(unit)
	Audio.play("ice.slam")
	FilmKit.shake(1)
	scene.light:dark(0.3) -- ice is the brightest there is, from now on
	Effects.slabs(foot, 6, 2.4, 0.9, 0.04)
	Strokes.crack(foot, "Gem", PALE, 6, 0.8)
	Strokes.wave(foot, "Ice", stage.color, 3.2, { tall = 1, seconds = 0.5 })
	Effects.shockwave(foot + up * 0.2, stage.color, 14, 0.5)
	Moves.till(stage, 0.64)
	if main == unit then return guardSelf(stage, at) end

	-- The ice runs along before the feet of the others to whoever he guards. They make way for it
	local tall = main.height / 6
	local under = main.ground + v3(0, 0, -1.5) * tall
	local far = under - foot
	local seconds = math.clamp(far.Magnitude * 0.036, 0.22, 0.42)
	run(foot, under, v3(0, 0, -1.6), 3, seconds)
	for _, other in scene.units do
		local share = (other.ground.X - foot.X) / far.X
		if other.side == "ally" and other ~= unit and other ~= main and not other.fallen and not other.form and share > 0 and share < 1 then
			task.delay(share * seconds - 0.06, other.actor.play, other.actor, "makeWay")
		end
	end
	local first, last = math.min(foot.X, under.X) - 3, math.max(foot.X, under.X) + 3
	without(scene, function(x) return x < first or x > last end)
	local way = Moves.gift(stage, main, seconds + 0.05)
	if not main.form and math.abs(math.abs(main.ground.X - unit.ground.X) - 2 * PLACE) < 1 then -- there the edge of the picture would cut him in two
		scene:look("front", main.ground + v3(3.4 * way, 3.6, -8.8), main.ground + v3((way > 0 and -2.8 or 2.1), 3.3, 0.4), 47, seconds + 0.05, STYLE.Sine)
	end
	task.wait(seconds)
	Audio.play("ice.aegis")
	-- Whoever is behind it looks over its rim, as he does. The giant is too far away from her lantern to be in one picture with him
	local both, turn = not main.form, -24 * way
	local middle, high = both and 2.05 or 3.5, both and 4.4 or 7.2
	local flare = guard(function() return CFrame.new(under + v3(-0.4 * way, middle, 0) * tall) * turned(0, math.rad(turn), 0) end, high * tall, 1.75, both)
	Strokes.wave(under, "Ice", stage.color, 2.6 * tall, { tall = 0.5, seconds = 0.45 })
	for side = -1, 1, 2 do freeze(FORMS[2 + side], CFrame.lookAlong(under + v3(2.2 * side, 0, 0) * tall, v3(side, 0, -0.4)) * turned(-0.2, 0, 0), 0.36 * tall, 1.2, { ends = both and "cut" or "break" }) end
	task.wait(0.24)
	local _, free = Moves.hand(main)
	if not main.fallen then main.actor:play(free < 0 and "touch" or "touchRight") end
	stage.answered, stage.encore = true, true
	stage.land()
	task.wait(0.56)

	-- He has seen it, and knocks on his own shield. The frost runs over, and the other one answers: that one will hold, too
	unit.actor:play(both and way > 0 and "nodsLeft" or "nods", true, true)
	if both then
		-- However far away their place is, the other one stands beside him here: both are large, one before the other. The ice shield covers
		-- only half of them, so that one sees who it is
		local beside = unit.ground + v3(6.5 * way, 0, 0)
		if not main.fallen then main.actor:play((free < 0 and "thumb" or "otherThumb") .. (way > 0 and "Left" or "Right"), true, true) end
		without(scene, function(x) return x ~= unit.ground.X and x ~= main.ground.X end)
		FilmKit.settle(function() scene:put(main, main.home.Rotation + beside + v3(2.6 * way, 0, -1.3) * tall) end)
		under, turn = beside + v3(-0.4 * way, 0, -1.25) * tall, 35 * way
		local angle = math.rad(way > 0 and 40 or 44) * way
		local function seen(x, z, y) return at(x * way, 3.3, z), at(x * way + 9 * math.sin(angle), y, z + 9 * math.cos(angle)) end
		local from, to = { seen(-4.2, -7.8, 3.4) }, { seen(-3.9, -7.3, 3.3) }
		scene:pan("front", { from[1], from[2], 48 }, { to[1], to[2], 46 }, 0.8, STYLE.Quad)
	else
		FilmKit.settle()
		scene:pan("front", { at(3.5, 3.4, -6.8), at(-0.9, 3.4, 0), 48 }, { at(3.2, 3.5, -6.2), at(-0.9, 3.5, 0), 46 }, 0.7, STYLE.Quad)
		scene:alone(unit)
	end
	task.wait(0.18)
	FilmKit.shake(0.3)
	Strokes.glint(unit.actor.model.RightHand.Position, PALE, 1.5, 0.2)
	if both then
		local mine = tip(unit)
		Strokes.line(mine + up * 0.1, under + up * 0.1, PALE, 0.14, 0.1, 0.5)
		task.wait(0.1)
		Audio.play("ice.knock", 1.5, 0.5)
		flare()
		Strokes.wave(under, "Ice", stage.color, 2.2, { tall = 0.4, seconds = 0.4 })
	end
	task.wait(both and 0.34 or 0.4)
	unit.actor:rest(0.4)
	if not both then return end
	scene:outro(function()
		if not main.fallen then scene:put(main, main.home) end
	end)
end

---- Unbroken

local KNOCKS = 0.56 -- seconds in his act "bearsLeft" until he does

function Bram.special(stage)
	local scene, unit = stage.scene, stage.unit
	Moves.join(stage)
	-- His eyes over the rim of the shield, and twice his fist on it
	local at = Moves.present(stage, "special", { v3(2.5, 4.9, -5.4), v3(0.2, 4.4, 0), 42 }, { v3(2.2, 4.9, -4.9), v3(0.2, 4.45, 0), 41 }, 0.42)
	for i, seconds in { 0.18, 0.36 } do
		Moves.till(stage, seconds)
		Strokes.glint(unit.actor.model.RightHand.Position, PALE, 1.2 + 0.6 * i, 0.18)
		FilmKit.shake(0.2 + 0.1 * i)
	end
	Moves.till(stage, 0.44)

	-- Up with it, its front to whoever looks on, and down
	scene:pan("front", { at(4, 2.4, -9), at(-0.6, 5.2, 0), 54 }, { at(3.7, 2.2, -8.4), at(-0.6, 3.8, 0), 52 }, 0.4, STYLE.Quad, Enum.EasingDirection.In)
	scene:alone(unit)
	Moves.till(stage, 0.74)
	Audio.play("ice.stand")
	FilmKit.shake(1.2)
	Effects.slabs(at(0, 0, 0), 8, 3.4, 1.2, 0.05)
	Strokes.crack(tip(unit), "Gem", PALE, 9, 1)
	Strokes.stand("Flake", "Gem", unit.home.Rotation + at(0.4, 5.4, 2.4), PALE, 4.4, 1.4, { turn = 60, thick = 1.4, cut = true })
	Strokes.wave(at(0, 0, -1), "Ice", stage.color, 4, { tall = 0.9, seconds = 0.6 })
	Effects.shockwave(at(0, 0.2, 0), stage.color, 24, 0.6)
	for i, spot in { v3(-3.4, 0, 1), v3(3, 0, 1.2), v3(-2.2, 0, 3), v3(2, 0, 3.2) } do
		task.delay(i * 0.03, freeze, FORMS[i], CFrame.lookAlong(at(spot.X, 0, spot.Z), at(spot.X, 0, spot.Z) - at(0, 0, 0)) * turned(-0.15, 0, 0), 0.95 - 0.12 * i, 1.4, { ends = "cut" })
	end
	Moves.till(stage, 1.14)

	-- He stands before them all now, one place beyond the end of the row, so that his shield hides none of them. Each of them has a
	-- shield of ice, and what flies at them bends to his and breaks
	local others, first = {}, unit.home.X + PLACE
	for _, ally in scene.units do
		if ally.side ~= "ally" or ally == unit or ally.fallen then continue end
		table.insert(others, ally)
		first = math.min(first, ally.ground.X)
	end
	table.sort(others, function(a, b) return a.ground.X < b.ground.X end)
	local spot = unit.home * CFrame.new(first - PLACE - unit.home.X, 0, -3.8)
	scene:put(unit, spot)
	unit.actor:play("standsLeft", true, true)
	FilmKit.settle()
	if scene:nightfall() then -- from below: she towers over all of them, and he is before her
		scene:pan("front", { spot * v3(-3.4, 1.9, -9.8), spot * v3(1.6, 7, 4), 66 }, { spot * v3(-3, 1.9, -9.2), spot * v3(1.4, 6.8, 4), 66 }, 1.4, STYLE.Quad)
	else
		local eye, aim = v3(-3.8, 3.1, -7.2), v3(4.6, 3.5, 4)
		scene:pan("front", { spot * eye, spot * aim, 53 }, { spot * eye:Lerp(aim, 0.05), spot * aim, 53 }, 1.4, STYLE.Quad)
	end
	stage.answered, stage.encore = true, true
	task.wait() -- until the camera is there: the shields look at it
	Audio.play("ice.aegis")
	for i, ally in others do
		local middle = ally.form and Moves.arm(ally).Position or ally.ground + up * 2.9
		local eye = ((workspace.CurrentCamera.CFrame.Position - middle) * v3(1, 0, 1)).Unit
		task.delay(0.08 * (i - 1), guard, CFrame.lookAlong(middle + eye * 1.7, eye), 3.7, 1.3)
		if not ally.form then task.delay(0.08 * i + 0.1, ally.actor.play, ally.actor, ally.ground.X < spot.X and "thanksRight" or "thanksLeft") end
	end
	task.wait(0.2)
	stage.land()
	-- Two of them break on his shield. The third one freezes before it, and he only has to knock. All of them come from the side where
	-- his face isn't
	local shield = front(unit)
	for i, from in { v3(-18, 13, -19), v3(-19, 15, -14) } do
		task.delay(0.1 * (i - 1), function()
			bolt(spot * from, shield, 0.9, 0.16)
			if i == 1 then unit.actor:play("bearsLeft", true) end
			shatter(shield, (spot * from - shield).Unit, 0.9, 5, true)
			Audio.play("ice.block", 0.9 + 0.12 * i)
			FilmKit.shake(0.5)
		end)
	end
	task.delay(0.2, hang, shield + spot.Rotation * v3(-17.6, 9, -1), shield, 1.05, KNOCKS - 0.2)
	task.wait(0.16 + KNOCKS)
	Strokes.glint(unit.actor.model.RightHand.Position, PALE, 1.5, 0.2)
	FilmKit.shake(0.4)
	task.wait(0.3)
	scene:outro(function() -- he is back in line with the next picture
		if unit.fallen then return end
		scene:put(unit, unit.home)
		unit.actor:rest(0)
	end)
end

---- Winter Citadel

-- The citadel: what, how far to the right and behind the team, and how big. First what rises around the camera, then what one
-- sees from the enemies' side. The gate comes last.
local CITADEL = {
	{ "Tower", 5.8, -6.6, v3(1.6, 2.2, 1.6) }, { "Tower", -5.8, -6.6, v3(1.6, 2.2, 1.6) },
	{ "Rampart", 0, 9.6, v3(4.6, 6, 3) }, { "Tower", -6, 9, v3(2.5, 3.2, 2.5) }, { "Tower", 6, 9, v3(2.5, 3.2, 2.5) },
	{ "Rampart", -11.4, 8.4, v3(3.2, 4.6, 2.6) }, { "Rampart", 11.4, 8.4, v3(3.2, 4.6, 2.6) },
	{ "Rampart", -10.6, -6.2, v3(3.6, 2.2, 2) }, { "Rampart", 10.6, -6.2, v3(3.6, 2.2, 2) },
	{ "Tower", -17, 5, v3(3.2, 4, 3.2) }, { "Tower", 17, 5, v3(3.2, 4, 3.2) },
}
local INNER = 5 -- so many of them come first
local GATE = 7 -- how far the gate is before the team, and he stands
local GUARDS = 3.7 -- so far before the gate
-- Ice on the lens. Where on the edge of the picture, from -1 to 1 to the right and up, and how large
local RIME = {
	{ -1, 0.84, 1 }, { 1, 0.84, 1 }, { 1, -0.84, 0.8 }, { -1, 0.3, 0.7 }, { 1, 0.24, 0.8 }, { 1, -0.3, 0.7 }, { -0.62, 0.86, 0.8 }, { 0.66, 0.86, 0.7 },
	{ -0.24, 0.86, 0.5 }, { 0.3, 0.86, 0.45 }, { 0.62, -0.86, 0.5 }, { -1, -0.2, 0.5 }, { -1, -0.84, 0.7 },
}

-- Ice that grows over the lens, from the edges of the picture inwards, until the camera cuts.
local function rime(seconds)
	local camera = workspace.CurrentCamera
	local NEAR = 1.4 -- studs before the camera
	for i, piece in RIME do
		local draw, part, surface = Strokes.new(FORMS[i % #FORMS + 1], "Frost", nil, seconds + 0.1)
		surface.Color = ICE
		Effects.untilCut(part.Parent)
		task.spawn(Effects.animate, seconds, function(t)
			local high = math.tan(math.rad(camera.FieldOfView / 2)) * NEAR
			local edge = v3(piece[1] * high * camera.ViewportSize.X / camera.ViewportSize.Y, piece[2] * high, 0)
			local inwards = (v3(edge.X * 0.4, 0, 0) - edge).Unit
			local grown = ease((t * seconds - 0.12 - 0.03 * i) / 0.55, STYLE.Quart)
			local place = CFrame.fromMatrix(edge - inwards * 0.03 - Vector3.zAxis * NEAR, inwards:Cross(Vector3.zAxis), inwards, Vector3.zAxis)
			draw(camera.CFrame * place, high * 0.17 * piece[3] * v3(1, math.max(0.02, grown), 1), 0, 0.35)
		end)
	end
end

-- The shield goes up and comes down, and the ground freezes. He has just begun his act "fortress". early: how much of it is left
-- out, in seconds.
local function slam(stage, early)
	local scene, unit = stage.scene, stage.unit
	local function at(x, y, z) return unit.home * v3(x, y, z) end
	unit.actor:skip(early)
	stage.began = os.clock() - early
	scene:pan("front", { at(4.6, 2.1, -9.4), at(-0.5, 4.8, 0), 52 }, { at(3.8, 1.8, -8.4), at(-0.6, 3.2, 0), 52 }, 0.5 - early, STYLE.Quad)
	scene:alone(unit)
	Moves.till(stage, 0.42)
	Audio.play("ice.hammer")
	ImpactFrames.play(stage, tip(unit) + up * 0.6, { pattern = "drop" })
	Effects.slabs(at(0, 0, 0), 9, 4, 1.5, 0.1)
	Strokes.crack(tip(unit), "Gem", PALE, 11, 1.4)
	Strokes.wave(at(0, 0, -1), "Ice", stage.color, 7, { tall = 2, seconds = 0.6 })
	for side = -1, 1, 2 do Effects.burst(at(side * 3.4, 0.8, 3.4), "puff", PALE, 3, 1.1, -3) end
	FilmKit.shake(1.8)
end

-- What the tower right before the lens has, so that it is a tower and no blue wall: light on its edges, windows with somebody at home,
-- and rime around its foot. The mesh is one wide and five high, with six corners. Everything here is stretched with it while it grows.
local HIGH, WIDE = { 0, 1.1, 2.5, 2.9 }, { 1, 0.84, 0.74, 1 }
local function inhabit(tower, place, seconds)
	local whole = Strokes.size("Tower")
	local eye = ((workspace.CurrentCamera.CFrame.Position - place) * v3(1, 0, 1)).Unit
	local pieces = {}
	local function corner(i, k)
		local angle, wide = i * math.pi / 3 + 0.26, WIDE[k] * (k == 2 and 1 + 0.05 * math.sin(i * 2.4) or 1)
		return v3(math.sin(angle) * wide, HIGH[k] + ((k == 2 or k == 3) and 0.12 * math.sin(i * 1.9 + k - 1) or 0), -math.cos(angle) * wide)
	end
	local function add(from, to, wide, deep, color, dark)
		local part = Effects.makePart(CFrame.new(place), Vector3.one * 0.05, seconds)
		part.Transparency, part.Material, part.Color = 0, Enum.Material.Neon, color:Lerp(Color3.new(), dark)
		Effects.untilCut(part)
		table.insert(pieces, { part, from, to, wide, deep })
	end
	for i = 0, 5 do
		if corner(i, 1).Unit:Dot(eye) > -0.1 then
			add(corner(i, 1), corner(i, 2), 0.045, 0.045, ICE, 0.3)
			for k = 0, 3 do add(corner(i, 2):Lerp(corner(i, 3), k / 4), corner(i, 2):Lerp(corner(i, 3), (k + 1) / 4), 0.045, 0.045, ICE, 0.36 + 0.07 * k) end -- the light comes from below
			add(corner(i, 3), corner(i, 4), 0.045, 0.045, ICE, 0.62)
		end
		local low, high = corner(i, 2):Lerp(corner(i + 1, 2), 0.5), corner(i, 3):Lerp(corner(i + 1, 3), 0.5)
		if (low * v3(1, 0, 1)).Unit:Dot(eye) > 0 then
			for k = 0, 3 do
				local share = k < 2 and 0.12 + 0.13 * k or 0.32 + 0.13 * k
				add(low:Lerp(high, share), low:Lerp(high, share + 0.13), 0.11, 0.03, WINDOW, 0.24 + 0.1 * k)
			end
		end
	end
	task.spawn(Effects.animate, seconds, function()
		local stretch = tower.Size / whole
		for _, piece in pieces do
			local from, to = piece[2] * stretch, piece[3] * stretch
			local out = ((from + to) * v3(1, 0, 1)).Unit
			local way = (to - from).Magnitude > 0.01 and (to - from).Unit or up
			piece[1].Size = v3(piece[4], (to - from).Magnitude, piece[5]) * v3(stretch.X, 1, stretch.X)
			piece[1].CFrame = CFrame.fromMatrix(place + (from + to) / 2, way:Cross(out).Unit, way)
		end
	end)
end

-- One piece of the citadel, with snow where it breaks the ground.
local function wall(ground, piece, grows, ends)
	Effects.burst(ground + v3(piece[2], 0.6, piece[3] + 2), "puff", PALE, 2, 1, -3)
	local part = freeze(piece[1], CFrame.new(ground + v3(piece[2], -0.2, piece[3])), piece[4], 6, { grows = grows, ends = ends })
	Surfaces.edge(part, PALE, 0.3)
	return part
end

-- How much protects each of them: these numbers stand in a row over the gate, one before every place in the line.
local function protect(stage, ground)
	for _, ally in stage.targets do ally.wound = v3(ally.home.X, ground.Y + 6, ground.Z - GATE) end
	stage.land()
	for _, ally in stage.targets do ally.wound = nil end
end

-- Wall after wall, and the gate last of all, right behind him. below: whether one sees it from below first, where the first tower
-- shoots up past the lens. every: seconds between two pairs of them. ends: what becomes of them, see Strokes.rise. Returns
-- them, and how to find places as seen from him.
local function build(stage, below, every, ends)
	local scene, unit, ground = stage.scene, stage.unit, FilmKit.middle(stage.allies)
	local before = unit.home.Rotation + ground - Vector3.zAxis * (GATE + GUARDS)
	local function at(x, y, z) return before * v3(x, y, z) end
	local walls = {}
	FilmKit.place(stage, before, "stands")
	if below then
		scene:pan("front", { at(3.8, 0.8, -9), at(-1.5, 4.2, 0), 62 }, { at(3.4, 1.1, -8.8), at(-2, 7.4, 2), 70 }, 0.6, STYLE.Quad)
		local spot = at(-2.4, -0.3, -6.2)
		inhabit(freeze("Tower", CFrame.new(spot), v3(1.5, 2.9, 1.5), 2, { grows = 0.3, ends = "cut" }), spot, 2)
		for i = 1, 4 do
			local out = turned(0, i * 0.9 - 2.2, 0).LookVector
			freeze(FORMS[i % #FORMS + 1], CFrame.lookAlong(spot + out * 1.7, out) * turned(-0.3, 0, 0), 0.2 + 0.06 * (i % 3), 2, { grows = 0.2, ends = "cut", color = WHITE })
		end
		Audio.play("ice.wall", 0.7)
		FilmKit.shake(1.2)
		for i = 1, INNER do
			task.wait(0.07)
			walls[i] = wall(ground, CITADEL[i], 0.16, ends)
			if i ~= 4 then Audio.play("ice.wall", 0.8 + i * 0.04) end
		end
		FilmKit.shake(0.9)
		task.wait(0.14)
	end
	scene:pan("front", { at(5.8, 1.5, -12.4), at(-0.8, 5.2, 2), 61 }, { at(3.2, 2.4, -14.6), at(-0.4, 5.9, 2), 60 }, 1.5, STYLE.Quad)
	protect(stage, ground) -- that is gone again when something strikes
	for i = below and INNER + 1 or 1, #CITADEL do
		walls[i] = wall(ground, CITADEL[i], 0.14, ends)
		if i % 2 == 1 then
			Audio.play("ice.wall", 0.8 + i * 0.04)
			FilmKit.shake(0.6)
			task.wait(every)
		end
	end
	walls[#CITADEL + 1] = freeze("Gate", CFrame.new(ground - v3(0, 0.2, GATE)), v3(3.4, 3.1, 3), 6, { from = 20, grows = 0.13, ends = ends, color = PALE })
	task.wait(0.13)
	Audio.play("ice.gate")
	FilmKit.shake(1.5)
	for side = -1, 1, 2 do Effects.burst(ground + v3(side * 4, 0.6, -GATE + 1), "puff", PALE, 3, 0.9, -2) end
	Effects.light(ground + v3(0, 7, 2), stage.color, 2.4, 40, 0.8)
	for _, ally in stage.targets do scene:gleam(ally, PALE) end
	return walls, at
end

function Bram.ultimate(stage)
	local scene, unit = stage.scene, stage.unit
	CameraRig.atCut(function() rime(1) end)
	for shape, color in { Tower = ICE, Rampart = ICE, Gate = PALE } do Strokes.foreshow(shape, "Frost", color, 2.6) end -- or the lights of the first tower are there before its walls
	FilmKit.opening(stage, "portrait", { view = { { v3(3.2, -0.3, -4.7), v3(0.7, -0.15, 0), 44 }, { v3(1.9, 0, -3.9), v3(0.75, -0.1, 0), 36 } } })
	unit.actor:play("fortress", true, true)
	FilmKit.settle()
	scene:solo(nil) -- the others are back with the next cut
	slam(stage, 0)
	task.wait(0.2)
	local walls, at = build(stage, true, 0.08, "stay")
	task.wait(0.3)

	-- Out of the dark flies a bolt, past the lens, and breaks on his shield. What is left of it goes past him on both sides, and the
	-- wall doesn't move. The enemies step back
	local shield, from = front(unit), at(-1, 6.4, -32)
	Audio.play("whoosh.big", 0.9)
	bolt(from, shield, 2, 0.2)
	unit.actor:play("bears", true)
	Audio.play("ice.block", 0.8)
	Audio.play("boom.short")
	shatter(shield, (from - shield).Unit, 2.4, 11)
	Strokes.stand("Flake", "Gem", unit.home.Rotation + at(0, 4.6, 1.6), PALE, 4, 0.6, { turn = 40, thick = 1.4, cut = true })
	for side = -1, 1, 2 do run(at(side * 1.6, 0, -1.6), at(side * 7.5, 0, 1.6), v3(0, 0, -0.6), 2.6, 0.14) end
	FilmKit.shake(2)
	for _, foe in stage.foes do foe.scare = { at = shield, till = os.clock() + 2.6, guard = 0.8 } end
	for _, one in walls do Effects.untilCut(one.Parent) end
	-- The blow throws the view towards him, and there it stays
	scene:look("front", at(3.9, 3, -8.2), at(-0.8, 3.5, 0), 50, 0.44, STYLE.Quint)
	task.wait(0.46)

	-- He hasn't moved. He looks up over the rim, and knocks on it twice, as always: it holds
	unit.actor:play("holds", true)
	scene:look("front", at(2.7, 3.8, -5.6), at(-0.8, 3.9, 0), 45, 1.6, STYLE.Sine, Enum.EasingDirection.InOut)
	snow(at)
	task.delay(0.3, breathe, unit)
	for i, seconds in { 0.53, 0.18 } do
		task.wait(seconds)
		Strokes.glint(unit.actor.model.RightHand.Position, PALE, 1.3 + 0.5 * i, 0.22)
		FilmKit.shake(0.3)
	end
	task.wait(0.78) -- he stands up beside it
end

---- The same with the films off, right after a cut-in

Bram.quick = {}

function Bram.quick.ultimate(stage)
	FilmKit.place(stage, stage.unit.home, "fortress")
	slam(stage, 0.16)
	task.wait(0.16)
	build(stage, false, 0.035, "cut")
	task.wait(0.42)
	FilmKit.home(stage)
end

return Bram
