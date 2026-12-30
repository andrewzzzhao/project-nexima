-- How the Starless Regent fights: slowly, from above, and always against several of them. What he strikes stays torn, and what he
-- needs for the great blow he takes out of the sky.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Colors = require(ReplicatedStorage.Shared.Data.Colors)
local Images = require(ReplicatedStorage.Shared.Data.Images)
local Audio = require(script.Parent.Parent.Audio)
local CameraRig = require(script.Parent.Parent.CameraRig)
local Effects = require(script.Parent.Parent.Effects)
local EnemyKit = require(script.Parent.Parent.EnemyKit)
local FilmKit = require(script.Parent.Parent.FilmKit)
local Moves = require(script.Parent.Parent.Moves)
local Strokes = require(script.Parent.Parent.Strokes)
local Body = require(script.Parent.Parent.EnemyActors.StarlessRegent)

local Regent = {}

local up, v3, rad, rgb = Vector3.yAxis, Vector3.new, math.rad, Color3.fromRGB
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local WHITE, INK, NIGHT, EMPTY, STAR, FLOOR = Color3.new(1, 1, 1), rgb(58, 6, 34), rgb(10, 3, 16), rgb(74, 6, 30), rgb(206, 222, 255), rgb(96, 90, 142)
local CLOSES = Body.acts.devour.closes -- seconds until his claw closes around all light
local REACH = 4.7 -- studs between him and somebody whose chest his claw gets to, in the size of a body that isn't enlarged
local BREAST, FLIES = 17, 4.6 -- how high up he strikes a giant, and how far below that he hovers then
local EDGE = rgb(255, 120, 176) -- of the light behind him
local ASLANT = 35 -- degrees that he comes from the far side, so that one sees his mask
local ENDS = 0.2 -- seconds from the last blow until the picture goes on to the face of whoever he has hit
local random = Random.new()

-- What his robe leaves behind when he dives, and from where: see EnemyKit.shroud
local SMOKE, ASH = rgb(250, 84, 132), rgb(118, 20, 62) -- bright enough to be seen before the black sky
local THREADS = { { "Head", 1.1 }, { "Chest", 1.4 }, { "LeftHand", 0.36 }, { "RightHand", 0.36 }, { "Hem1C", 0.75 }, { "Hem5C", 0.85 }, { "Hem8C", 0.75 } }

-- All of him, with his crown. For a blink nobody knows what he will do.
function Regent.ready(scene, unit)
	EnemyKit.present(scene, unit, "stalk", { v3(3.4, 3, 14.6), v3(0.1, 6, 0), 48 }, { v3(2.6, 3.2, 12.8), v3(0, 6, 0), 47 }, 0.4)
end

local function home(stage)
	local scene, unit = stage.scene, stage.unit
	local slow = unit.actor.slow
	unit.actor:play("back")
	Audio.play("ghost.cloth")
	task.wait(0.08 * slow)
	scene:move(unit, unit.home, 0.5 * slow, 0.5, STYLE.Cubic, DIRECTION.Out)
end

-- He is as dark as his night: until the next cut the sky is brighter, and a light behind him draws the edge of his hood and his sleeves.
local function outlined(stage)
	local actor, outline = stage.unit.actor, stage.unit.actor.outline
	stage.scene.reign.sky:glare(1.2)
	local lamp, light = Effects.makePart(stage.unit.spot, Vector3.one), Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Parent = EDGE, 5, 20, lamp
	local off = CameraRig.watch(function()
		local at = actor:where("Chest")
		lamp.Position = at + ((at - workspace.CurrentCamera.CFrame.Position) * v3(1, 0, 1)).Unit * 5 + up * 5
	end)
	local dark = outline:GetAttribute("Dark") or outline.OutlineColor
	local function line(color)
		outline:SetAttribute("Dark", color) -- that is what it goes back to after a blow
		outline.OutlineColor = color
	end
	line(EDGE)
	CameraRig.atCut(function()
		off()
		lamp:Destroy()
		line(dark)
	end)
end

-- The heroes, the floor before them and him behind it with all of his crown, from high behind the row. side: where the camera
-- stands, 1 for the right
local function overlook(stage, side, seconds)
	local center = stage.scene.CENTER
	local x = (stage.main.ground.X - center.X) * 0.7
	stage.scene:pan("behind", { center + v3(x + 8.6 * side, 13, 38), center + v3(x, 7.7, 10.4), 55 }, { center + v3(x + 7.6 * side, 12.6, 37.4), center + v3(x, 7.5, 10.4), 55 }, seconds, STYLE.Quad)
end

---- Night Talon

-- The way of a dive: up into the night and down on somebody like a bird of prey. Smoke stays behind.
local function dive(stage, goal, side, seconds)
	local scene, unit = stage.scene, stage.unit
	local from, began = unit.spot.Position, os.clock()
	local done = EnemyKit.shroud(unit, THREADS, SMOKE, ASH, 0.24)
	scene:ride(unit, function()
		local t = (os.clock() - began) / seconds
		if t >= 1 then return nil end
		local way = t ^ 1.7
		local place = from:Lerp(goal, way) + v3(4.4 * side * math.sin(math.pi * way), 9 * math.sin(math.pi * math.min(1, way * 1.06 + 0.04)) ^ 1.3, 0)

		return CFrame.lookAlong(place, Vector3.zAxis) * CFrame.Angles(0, 0, rad(16 * side) * math.sin(math.pi * way))
	end)
	scene:put(unit, CFrame.lookAlong(goal, Vector3.zAxis))
	done()
end

-- A piece of a furrow in the floor, dark and with light in it that goes out. Returns its middle, looking along it
local function furrow(from, to, wide, color)
	local place, long = CFrame.lookAt(from:Lerp(to, 0.5), to), (to - from).Magnitude
	local groove = Effects.makePart(place, v3(wide, 0.08, long + 0.16), 1.6)
	groove.Transparency, groove.Material, groove.Color = 0, Enum.Material.SmoothPlastic, INK
	Effects.tween(groove, 0.4, { Transparency = 1 }, nil, nil, 1.1)
	local light = Effects.makePart(place * CFrame.new(0, 0.04, 0), v3(wide * 0.5, 0.06, long + 0.1), 1.6)
	light.Transparency, light.Material, light.Color = 0, Enum.Material.Neon, Effects.neon(color:Lerp(WHITE, 0.35))
	Effects.tween(light, 0.7, { Color = Effects.neon(color:Lerp(NIGHT, 0.55)), Size = light.Size * v3(0.36, 1, 1) }, STYLE.Quad, DIRECTION.In, 0.2)
	Effects.tween(light, 0.3, { Transparency = 1 }, nil, nil, 0.95)
	return place
end

-- Three claws go through the floor before the heroes, from one side to the other, so fast that one sees their light and not them, and
-- what lies beside them jumps up. side: 1 from the left of the picture to the right, or -1
local SWEEP, LINKS, WIDE = 0.12, 15, 10.6 -- seconds, pieces of a furrow, and how far it goes to each side in studs
local function rake(stage, side)
	local color, middle = stage.unit.actor.tone, stage.main.ground
	Audio.play("ghost.claw", 0.7)
	Audio.play("stone.crack", 0.9)
	for k = 1, 3 do
		local long = WIDE * (1 - 0.1 * math.abs(k - 2)) -- the middle one is the longest
		local function way(s)
			local x = 2 * s - 1
			return middle + v3(side * (long * x + 0.7 * (k - 2)), 0.05, -1.5 - 1.55 * (k - 1) - 3.4 * x * x + 0.9 * x)
		end
		local began = os.clock() + 0.012 * k
		task.delay(SWEEP + 0.03 + 0.012 * k, Strokes.wake(function() return way(math.clamp((os.clock() - began) / SWEEP, 0, 1)) + up * 0.6 end, color, k == 2 and 0.75 or 0.6, 0.15, 12))
		for i = 1, LINKS do
			local share = i / LINKS
			local from, to = way(share - 1 / LINKS), way(share)
			local wide = (0.4 + 0.95 * math.sin(math.pi * (share - 0.5 / LINKS)) ^ 0.7) * (k == 2 and 1.15 or 1)
			task.delay(SWEEP * share + 0.012 * k, function()
				local place = furrow(from, to, wide, color)
				if (i + k) % 2 == 0 then Effects.burst(to + up * 0.3, "sparkle", color, 3, 0.55) end
				if (i + 2 * k) % 5 == 0 then
					local out = place * v3((k == 1 and -1 or 1) * random:NextNumber(1.6, 3.4), 0, -random:NextNumber(1, 3.6))
					Strokes.toss("Boulder", nil, FLOOR, random:NextNumber(0.24, 0.5), from, out, 0.5, { arc = random:NextNumber(2.4, 4.6), spin = 2, shrink = 0.7, since = 0.7, cut = true })
				end
			end)
		end
	end
	for i = 0, 4 do
		local x = i / 2 - 1
		task.delay(SWEEP * (i + 0.6) / 5, Effects.slabs, middle + v3(side * x * WIDE * 0.86, 0, -2.6 - 3 * x * x), 4, 1.7, 0.95, 0.12, true)
	end
	task.delay(SWEEP, function()
		FilmKit.shake(1.3)
		CameraRig.dip = math.max(CameraRig.dip, 1)
		Effects.burst(middle + v3(side * WIDE, 1, -5), "sparkle", color, 16, 1)
	end)
end

local RAKED = 0.6 -- seconds from the first blow until the claws are in the floor

function Regent.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local actor, giant = unit.actor, main.form ~= nil
	local size, slow, tone = actor.size, actor.slow, actor.tone
	local side = unit.talon == 1 and -1 or 1 -- with the other hand every other time, and from the other side. 1: his right hand, which is on the left of the picture
	unit.talon = side
	EnemyKit.open(stage, Regent.ready)

	-- He leaves the picture upwards
	actor:play("glide", true)
	Audio.play("ghost.rush", 0.8)
	task.wait(0.07 * slow)
	scene:move(unit, unit.home * CFrame.new(2 * side * size, 7 * size, -4 * size), 0.13 * slow, 0, STYLE.Quad, DIRECTION.In)

	-- Whoever he has chosen sees him come down out of the night
	local ground = EnemyKit.mark(stage, BREAST)
	if giant then ground += up * (BREAST - FLIES) end
	local spot = CFrame.lookAlong(ground - Vector3.zAxis * REACH * size, Vector3.zAxis)
	scene:put(unit, unit.home * CFrame.new(-1.6 * side * size, 3 * size, -3 * size))
	if giant then
		scene:pan("behind", { ground + v3(5.4 * side, 7.6, 1.4), ground + v3(0.4, -6, -26), 60 }, { ground + v3(4.6 * side, 6.4, 0.6), ground + v3(0.4, 2, -12), 62 }, 0.5, STYLE.Quad, DIRECTION.In)
		scene:alone(main)
	else
		local place = Moves.around(stage, side)
		scene:pan("behind", { place(-1.2, 3, 11.6), place(0.6, 12, -14), 58 }, { place(-1, 2.8, 9.8), place(0.5, 8.6, -7), 60 }, 0.5 * slow, STYLE.Sine) -- right behind them: whoever stands beside them would be in his way
		task.delay(0.16 * slow, EnemyKit.guard, { main }, true)
	end
	dive(stage, spot * v3(0, 0.4, 3 * size), -side, 0.44 * slow)

	-- His claw hangs beside his crown, and comes down on their chest
	local view = 1
	if giant then
		scene:pan("side", { ground + v3(19.5, 3.4, -14), ground + v3(0, 7, -0.6), 56 }, { ground + v3(18, 3.6, -12.8), ground + v3(0, 7, 0), 54 }, 1.2, STYLE.Quint)
		scene:alone(main)
	else
		view = scene:cameraClash(main, { v3(15.6, 3.4, -5.2), v3(0, 7, -4), 64 }, { v3(14, 3.1, -4), v3(0, 7, -4), 64 }, 1.1, STYLE.Quint)
		spot = EnemyKit.before(ground, REACH * size, ASLANT, view)
		scene:put(unit, spot * CFrame.new(0, 0.4, 3 * size))
	end
	outlined(stage)
	actor:play(side > 0 and "talon" or "talonLeft", true, true)
	task.spawn(scene.move, scene, unit, spot, 0.26 * slow, 0, STYLE.Quad)
	Audio.play("ghost.raise")
	local order = {} -- how many of them his claws get to before each of the others
	for i, target in stage.targets do
		order[target] = 0
		for _, other in stage.targets do
			if (other.ground.X - target.ground.X) * side < 0 then order[target] += 1 end
		end
	end
	if #stage.targets > 1 then stage.reaches = function(target) return target ~= main and order[target] and RAKED + 0.03 + 0.04 * order[target] or 0 end end -- it is also asked for others, like himself
	task.wait(0.32 * slow)
	task.delay(0.04, function()
		local at = scene:chest(main)
		local viewer = (workspace.CurrentCamera.CFrame.Position - at).Unit
		local way = CFrame.fromAxisAngle(viewer, rad(side > 0 and 218 or 142)) * -viewer:Cross(up).Unit
		local place = CFrame.fromMatrix(at + viewer * 1.7, way, viewer:Cross(way), viewer)
		Audio.play("ghost.claw")
		Strokes.claw(function() return place end, tone, giant and 11 or 8, 0.5, 0.3, { hang = 0.2, edge = INK })
	end)
	local struck = os.clock()
	Moves.blow(stage, 0.09, nil, EnemyKit.struck(main, "stagger"))

	-- The other claws were waiting for all of them. He reaches far out, and goes through the floor from one end to the other
	if stage.reaches then
		task.spawn(scene.move, scene, unit, spot * CFrame.new(0, 0, -1.4 * size), 0.3, 0.3, STYLE.Quad)
		task.wait(0.16)
		overlook(stage, side, 1.2)
		if not giant then scene:put(unit, CFrame.lookAlong(ground - Vector3.zAxis * (REACH - 1.4) * size, Vector3.zAxis)) end
		for _, target in stage.targets do
			if target ~= main then EnemyKit.guard({ target }) end
		end
		task.wait(struck + RAKED - os.clock())
		rake(stage, side)
		task.wait(0.04 * (order[main] + 1))
		if not giant then scene:react(main, tone) end
		task.wait(0.04 * math.max(0, #stage.targets - 1 - order[main]) + ENDS)
	else
		task.wait(EnemyKit.CUTS)
	end
	EnemyKit.leave(stage, view, home)
end

---- Put Out the Stars

-- From where the star has burst, the floor tears open as far as each of the others, and its light runs along in it. seconds: how long
-- that takes
local CRACKS = 6
local function spread(stage, color, seconds)
	local from = stage.main.ground + v3(0, 0.05, -1.9)
	for _, target in stage.targets do
		if target ~= stage.main then
			local way, last = target.ground + v3(0, 0.05, -1.3) - from, from
			for i = 1, CRACKS do
				local next = from + way * (i / CRACKS) + v3(0, 0, i < CRACKS and (i % 2 - 0.5) * random:NextNumber(0.7, 1.6) or 0)
				task.delay(seconds * (i - 1) / CRACKS, furrow, last, next, 1.05 - 0.09 * i, color)
				last = next
			end
			task.delay(seconds, Effects.slabs, last, 4, 1.4, 0.85, 0.12)
		end
	end
end

-- What he has taken is one point of light, which goes along with him. where: a function that returns its place. Returns the function that
-- throws it, and comes back when it is at its goal
local FLIGHT = 0.2 -- seconds
local function newStar(stage, where, light)
	local thrown
	local out = stage.scene.reign.sky.carry(function()
		return thrown and thrown.from:Lerp(thrown.goal, math.min(1, (os.clock() - thrown.at) / FLIGHT)) or where()
	end, light, 6)
	Audio.play("star.out")
	Effects.burst(where(), "sparkle", light, 14, 0.8)
	return function(goal)
		thrown = { from = where(), goal = goal, at = os.clock() }
		Audio.play("star.fall", 1.2)
		task.wait(FLIGHT)
		out(0.05)
	end
end

-- He tears the sky open above his crown, and all stars fly into it. It gets darker with every one of them. Then his claws clap together,
-- and what is left of the sky is between them. Returns the function that throws it.
local TORN = 9.5 -- how long the tear in the sky is, in studs
local function snuff(stage)
	local scene, unit = stage.scene, stage.unit
	local actor, sky, at = unit.actor, scene.reign.sky, unit.home
	local size, slow, tone, tall = actor.size, actor.slow, actor.tone, unit.height
	local function seen(x, y, z) return at * v3(-x, y, -z) end
	local tear = seen(0, tall * 1.42, -3)
	actor:play("reave", true)
	scene:look("behind", seen(-6.6, 1.4, 16.6), seen(0.6, tall * 0.94, 0), 64)
	scene:look("behind", seen(-5.4, 1.4, 18.4), seen(0.6, tall * 1.06, 0), 64, 1.3 * slow, STYLE.Quad)
	scene:alone(unit)
	Audio.play("ghost.gather", 0.8)
	Audio.play("star.pull", 0.8)
	local began, shut = os.clock(), nil
	local function open() return math.clamp((os.clock() - began - 0.42 * slow) / 0.3, 0, 1) end
	Strokes.rift(function() return tear end, tone, NIGHT, function() return TORN * (shut and math.max(0.05, 1 - (os.clock() - shut) / 0.08) or open() ^ 0.5) end, function() return shut and 0.1 or 2.3 * open() ^ 2 end, 1.5 * slow, 12)
	task.wait(0.4 * slow)
	Audio.play("ghost.claw", 0.5)
	FilmKit.shake(0.6)
	sky:turn("void", 0.5)
	sky:light(nil, 0.5)
	sky:stream(function() return tear end, 0.72 * slow, { each = 0.34 })
	Effects.gather(tear, STAR, 9, 0.6 * slow)
	for i = 0, 5 do task.delay(0.1 + 0.11 * i, Audio.play, "star.point", 1.25 - 0.1 * i, 0.5) end
	task.wait(0.74 * slow)

	actor:play("snuff", true)
	task.wait(0.07 * slow)
	shut = os.clock()
	Strokes.slit(function() return Strokes.along(tear, v3(0, 1, 0)) end, STAR, TORN * 1.3, 0.7, 0.26, { hang = 0.2, grow = 0.4 })
	FilmKit.shake(0.8)
	local throw = newStar(stage, function()
		local both = (actor:where("LeftHand") + actor:where("RightHand")) / 2
		return both:Lerp(actor:where("RightHand") + up * 0.6 * size, math.clamp((os.clock() - shut - 0.16 * slow) / (0.2 * slow), 0, 1))
	end, STAR)
	task.wait(0.46 * slow)
	return throw
end

-- Light is torn out of something and flies away as a streak. where: a function that returns the place where it ends
local PULLED = 0.34 -- seconds that it needs
local function pull(from, where, color, wide)
	local holder, beams = Effects.makePart(CFrame.new(from), Vector3.one, PULLED + 0.1), {}
	local head, tail = Instance.new("Attachment", holder), Instance.new("Attachment", holder)
	for i, layer in { { 1, color, 0.15 }, { 0.42, color:Lerp(WHITE, 0.75), 0 } } do -- how wide, its colour, how clear
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1, beam.FaceCamera, beam.Segments, beam.ZOffset = head, tail, true, 1, 0.1 * i
		beam.Texture, beam.TextureMode, beam.TextureSpeed = Images.glow, Enum.TextureMode.Stretch, 0
		beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, 0.8, 1.6
		beam.Color, beam.Transparency, beam.Width0, beam.Width1 = ColorSequence.new(layer[2]), NumberSequence.new(layer[3]), wide * layer[1], wide * layer[1] * 0.4
		beam.Parent = holder
		beams[i] = beam
	end
	Effects.burst(from, "sparkle", color, 6, 0.3 + 0.16 * wide)
	task.spawn(Effects.animate, PULLED, function(t)
		local goal = where()
		local function at(share) return from:Lerp(goal, share) + up * 3.4 * math.sin(math.pi * share) end
		head.WorldPosition, tail.WorldPosition = at(math.min(1, t * 1.4) ^ 1.8), at(math.max(0, t * 1.4 - 0.4) ^ 1.5)
	end)
end

-- There are no stars left. So he takes the light of everything that still has some: the gate behind him, the lamps, and at last what the
-- heroes hold in their hands. It flies into his claw, one after the other, and that closes around it. Returns the function that throws it
local GAPE, NEXT = 2.5, 0.08 -- how many times as large the tear is as the other one, and seconds from one light to the next
local BEFORE, ROWS = 22, 3 -- the lamps before the camera, in studs from the middle of the stage, and in how many rows they go out
local function devour(stage)
	local scene, unit = stage.scene, stage.unit
	local actor, sky, center = unit.actor, scene.reign.sky, scene.CENTER
	local size, slow, tone, tall = actor.size, actor.slow, actor.tone, unit.height
	local at, began, shut = unit.home * CFrame.new(0, 1.6, -11), os.clock(), nil
	local function seen(x, y, z) return at * v3(-x, y, -z) end
	local function palm() return actor:where("RightHand") + up * 0.9 * size end
	scene:pan("behind", { center + v3(4.4, 6.6, 35), center + v3(-0.6, 9.4, -8), 48 }, { center + v3(3.4, 6.4, 33), center + v3(-0.6, 10, -8), 47 }, 1.2, STYLE.Quad)
	scene:put(unit, at)
	actor:play("devour", true, true)
	Audio.play("ghost.gather", 0.7)
	Audio.play("star.pull", 0.7)
	local function open() return math.clamp((os.clock() - began - 0.16) / 0.34, 0, 1) end
	local function closes() return shut and math.max(0, 1 - (os.clock() - shut) / 0.12) or 1 end
	local tear = seen(1.5, tall * 1.5, -7)
	Strokes.rift(function() return tear end, tone, EMPTY, function() return math.max(0.05, TORN * GAPE * open() ^ 0.5 * closes()) end, function() return math.max(0.1, 2.1 * GAPE * open() ^ 2 * closes()) end, 1.6, 24, 3)
	task.wait(0.16)
	Audio.play("ghost.claw", 0.45)
	Audio.play("moon.night", 0.8)
	FilmKit.shake(1)
	sky:turn("void", 0.7)
	sky:stream(palm, 0.9, { each = 0.34 })

	local lights, lamps = {}, {} -- what he takes, one after the other: from where, which colour and how wide each streak is, and out: what then goes out
	local gate = scene.arena:FindFirstChild("Gateway")
	if gate then table.insert(lights, { { gate.Position, tone, 2.4 } }) end
	for _, lamp in sky.lamps do
		if lamp.z < BEFORE then table.insert(lamps, lamp) end
	end
	for row = ROWS, 1, -1 do -- the lamps from the back to the front
		local first, last = (row - 1) * #lamps // ROWS + 1, row * #lamps // ROWS
		local light = { out = function() for i = first, last do lamps[i].set(nil) end end }
		for i = first, last, 2 do table.insert(light, { lamps[i].place, sky.GOLD, 1.3 }) end
		table.insert(lights, light)
	end
	for _, ally in scene:standing("ally") do
		if not ally.form then
			local weapon = ally.actor.model:FindFirstChild("Weapon")
			local tip = weapon and weapon:FindFirstChild("Tip")
			table.insert(lights, { { tip and tip.WorldPosition or scene:chest(ally), Colors(ally.def).color, 1.1 } })
		else
			scene:without(ally) -- a giant would be before all of this
		end
	end
	EnemyKit.guard(stage.targets)
	for i, light in lights do
		task.delay((i - 1) * NEXT, function()
			if light.out then light.out() end
			for _, streak in ipairs(light) do pull(streak[1], palm, streak[2], streak[3]) end
			Audio.play("star.point", 1.3 - 0.07 * i, 0.6)
		end)
	end
	task.wait(CLOSES * slow - 0.16)

	-- From near: it closes around all of that
	scene:look("behind", seen(-5.6, tall * 0.62, 10.5), seen(0.4, tall * 0.86, 0), 54)
	scene:look("behind", seen(-4.6, tall * 0.64, 9.6), seen(0, tall * 0.88, 0), 52, 0.5, STYLE.Quad)
	scene:alone(unit)
	task.wait(0.05)
	shut = os.clock()
	Audio.play("ghost.close", 0.8)
	FilmKit.shake(0.8)
	local throw = newStar(stage, function() return actor:where("RightHand") + up * 0.6 * size end, tone)
	task.wait(0.32)
	return throw
end

function Regent.skill(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local actor, giant, sky = unit.actor, main.form ~= nil, scene.reign.sky
	local size, slow, tone = actor.size, actor.slow, actor.tone
	local changed = scene.reign.changed
	local light, before = changed and tone or STAR, changed and "eclipse" or "reign"
	EnemyKit.open(stage, Regent.ready)
	local throw = (changed and devour or snuff)(stage)

	-- He hurls it at them, and it bursts
	local ground, view = EnemyKit.mark(stage, BREAST), 1
	if giant then ground += up * (BREAST - FLIES) end
	local goal = scene:chest(main) - v3(0, 0, 1.2)
	if giant then
		scene:pan("side", { ground + v3(20.5, 3, -17), ground + v3(0, 6, -4), 58 }, { ground + v3(18.8, 3.4, -15.4), ground + v3(0, 6.2, -3), 56 }, 1.4, STYLE.Quint)
		scene:alone(main)
		scene:put(unit, CFrame.lookAlong(ground - Vector3.zAxis * 10 * size, Vector3.zAxis))
	else
		view = scene:cameraClash(main, { v3(16.4, 3.2, -8.6), v3(0, 7, -7), 67 }, { v3(14.8, 3, -7.4), v3(0, 7, -7), 67 }, 1.4, STYLE.Quint)
		scene:put(unit, EnemyKit.before(ground, 8 * size, ASLANT, view))
		EnemyKit.guard({ main })
	end
	outlined(stage)
	actor:play("hurl", true, true)
	task.wait(0.09 * slow)
	throw(goal)
	if #stage.targets > 1 then stage.reaches = function(target) return target == main and 0 or 0.44 + 0.04 * math.abs(target.ground.X - main.ground.X) / 6 end end
	Audio.play("star.burst")
	Audio.play("star.crush", 0.9)
	Effects.shockwave(main.ground + up * 0.2, light, 24 * size, 0.6)
	Effects.dustRing(main.ground, 6 * size, 0.5 * size, 10)
	Strokes.crack(main.ground, "Gem", tone, 9, 1.4)
	Effects.burst(goal, "sparkle", light, 26, 1.1)
	FilmKit.shake(1.6)
	sky:turn(before, 0.6)
	sky:light(tone, 0.5)
	sky:stream(function() return goal end, 1.1, { out = true, share = changed and 0.25 or 0.8, each = 0.42, bend = 0.12 })
	Moves.blow(stage, 0.1, nil, EnemyKit.struck(main, "stagger"))
	if stage.reaches then -- its light runs over the ground to the others
		task.wait(0.16)
		overlook(stage, main.ground.X > scene.CENTER.X + 1 and -1 or 1, 1)
		spread(stage, light:Lerp(tone, 0.5), 0.18)
		Effects.dustRing(main.ground, 9, 0.8, 12)
		FilmKit.shake(0.9)
		task.wait(0.32 + ENDS)
	else
		task.wait(EnemyKit.CUTS)
	end
	EnemyKit.leave(stage, view, home)
end

return Regent
