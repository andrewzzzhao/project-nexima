-- How Orion fights: he doesn't. He tells the night what to do.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Outline = require(ReplicatedStorage.Shared.Outline)
local Audio = require(script.Parent.Parent.Audio)
local CameraRig = require(script.Parent.Parent.CameraRig)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local ImpactFrames = require(script.Parent.Parent.ImpactFrames)
local Moves = require(script.Parent.Parent.Moves)
local ScreenFx = require(script.Parent.Parent.ScreenFx)
local Strokes = require(script.Parent.Parent.Strokes)

local Orion = {}

local up, v3 = Vector3.yAxis, Vector3.new
local STYLE = Enum.EasingStyle
local WHITE = Color3.new(1, 1, 1)
local STONE = Color3.fromRGB(96, 90, 142) -- of the floor
local SHADE = Color3.fromRGB(16, 10, 44)

---- Falling Star

-- His star, as large as he wants it: a copy that he can put somewhere for some seconds. Returns a function(place, size), with
-- size in times of the one he carries.
local function planet(stage, seconds)
	local weapon = stage.unit.actor.model.Weapon
	local ball = weapon:Clone()
	for _, thing in ball:GetChildren() do
		if not thing:IsA("SurfaceAppearance") then thing:Destroy() end
	end
	ball.Anchored, ball.LocalTransparencyModifier = true, 0
	ball.Parent = Effects.makePart(CFrame.new(), Vector3.one)
	Outline(ball)
	Effects.expire(ball.Parent, seconds)
	return function(place, size) ball.Size, ball.CFrame = weapon.Size * size, place end
end

function Orion.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	Moves.show(stage, "basic", { v3(1.9, 4.2, -5.6), v3(-0.9, 4.2, 0), 46 }, { v3(2.3, 3.5, -6.2), v3(-0.8, 5.5, 0), 53 }, 0.3)
	Moves.till(stage, 0.47)

	-- His hand sweeps down, and it comes down as large as a house. They see its shadow first, and the camera falls with it
	local place, outer = Moves.around(stage)
	local wide = 2.1 * main.height / 6 -- radius
	local top = main.ground + up * (main.height * 0.86 + wide)
	local from = top + v3(-3.4 * outer, 15, -3)
	local SIZE, FALL, REST, GONE = wide / 0.72, 0.25, 0.42, 0.14
	local down = main.height * 0.42
	local put = planet(stage, FALL + REST + GONE)
	local shade, labels = Effects.picture(CFrame.new(main.ground + up * 0.14) * CFrame.Angles(math.pi / 2, 0, 0), 1, Images.glow, SHADE, 1, FALL)
	if not main.fallen then main.actor:play("brace", true) end
	scene:pan("behind", { place(4.4, 1.8, 16.4), place(-1.4, 14, 0), 58 }, { place(3.2, 1.7, 15), place(-1.1, 6.2, 0), 56 }, FALL + 0.02, STYLE.Linear)
	Audio.play("star.planet")
	task.spawn(Effects.animate, FALL + REST + GONE, function(t)
		local time = t * (FALL + REST + GONE)
		local x, since = math.min(1, time / FALL), time - FALL
		local sunk = since > 0 and 1 - (1 - math.min(1, since / 0.1)) ^ 2 or 0
		local ground = 0.14 * TweenService:GetValue(math.clamp((since - 0.13) / 0.2, 0, 1), STYLE.Sine, Enum.EasingDirection.InOut) -- it turns, and grinds them down
		local out = math.clamp((since - REST) / GONE, 0, 1)
		local spot = from:Lerp(top, 0.35 * x + 0.65 * x * x) - up * down * (sunk + ground) + up * 3 * out * out
		put(CFrame.new(spot) * CFrame.Angles(0.35, 3.4 * time, -0.3 * outer), SIZE * (1 - out ^ 2 * 0.97))
		shade.Size, labels[1].ImageTransparency, labels[2].ImageTransparency = v3(wide * (1.6 + 2.6 * x), wide * (1.6 + 2.6 * x), 0.05), 0.7 - 0.6 * x, 0.7 - 0.6 * x
	end)
	for i = 1, 3 do -- the air it falls through
		local side = v3(math.cos(i * 2.1), 0, math.sin(i * 2.1)) * wide * 1.1
		local began = os.clock()
		Strokes.slit(function() return Strokes.along(from:Lerp(top, math.min(1, (os.clock() - began) / FALL)) + side + up * 4, top - from) end, stage.color, 9, 0.3, 0.3, { hang = 0.7 })
	end
	task.wait(FALL)

	-- Whoever it hits goes down on hands and knees, and stays there
	Audio.play("star.crash")
	Strokes.wave(main.ground, "Void", stage.color, 7, { tall = 0.9, seconds = 0.36 })
	Strokes.crack(main.ground, "Gem", stage.color, 9, 1.5)
	Effects.shockwave(main.ground + up * 0.2, stage.color, 26, 0.5)
	Effects.slabs(main.ground, 6, main.height * 0.62, 2, 0.3)
	Effects.burst(main.ground + up * 0.6, "puff", stage.deep, 6, 0.7, -2)
	FilmKit.shake(1)
	stage.encore = true
	Moves.blow(stage, 0.1, 0.01, "pressed")
	if stage.last then return end
	Audio.play("stone.grind")
	FilmKit.shake(0.5)
	for i = 0, 2 do task.delay(0.06 * i, Effects.burst, main.ground + v3((i - 1) * wide * 0.9, 0.4, 1), "puff", stage.deep, 2, 0.5, -1) end
	task.wait(REST + GONE - 0.14)

	-- It is back over his hand before he has opened his eyes
	local spot, actor = unit.spot, unit.actor
	actor:play("takes", true, true)
	FilmKit.settle()
	scene:look("front", spot * v3(2.4, 4.8, -5.8), spot * v3(-0.8, 4.7, 0), 43)
	scene:look("front", spot * v3(1.8, 4.8, -4.9), spot * v3(-0.8, 4.75, 0), 41, 0.8, STYLE.Quad)
	scene:alone(unit)
	Audio.play("star.pass")
	task.wait(0.72)
	scene:cameraWide(0.9)
	actor:rest(0.05)
end

---- Constellation Ward

-- The ribs of his tent: on which side of the team each of them comes down, in degrees (90 is behind them), and how far down its
-- two stars are, as a share. In front there are only the ends of it, so that nothing hides a face.
local RIBS = { { -14, 0.4, 0.74 }, { 14, 0.3, 0.66 }, { 42, 0.42, 0.72 }, { 72, 0.34, 0.62 }, { 106, 0.4, 0.7 }, { 138, 0.3, 0.64 }, { 166, 0.42, 0.72 }, { 194, 0.34, 0.7 } }
local DEEP = 6.4 -- studs that it reaches behind them

-- It runs from its peak to the ground around the middle of the team, line after line, and stands there for a moment. wide: how far
-- to each side.
local function tent(stage, peak, middle, wide)
	local DRAWS, STAYS = 0.07, 0.78 -- seconds for a line, and how long all of it is seen
	local before
	for i, rib in RIBS do
		local angle = math.rad(rib[1])
		local function at(share) -- of the way from the peak to the ground
			local out, high = math.sin(share * math.pi / 2), math.cos(share * math.pi / 2)
			return v3(peak.X + math.cos(angle) * wide * out, middle.Y + 0.1 + (peak.Y - middle.Y) * high, peak.Z + math.sin(angle) * DEEP * out)
		end
		local joints = { peak, at(rib[2]), at(rib[3]), at(1) }
		for k = 2, 4 do
			local across = before and before[k]
			task.delay((k - 2) * DRAWS + i % 3 * 0.02, function()
				Strokes.line(joints[k - 1], joints[k], stage.color, 0.11, DRAWS, STAYS)
				task.wait(DRAWS)
				Strokes.glint(joints[k], stage.color, k == 4 and 1.8 or 2.6, STAYS - DRAWS)
				if across and (i + k) % 3 ~= 0 then Strokes.line(across, joints[k], stage.color, 0.07, 0.08, STAYS - DRAWS) end
			end)
		end
		before = joints
	end
	task.delay(3 * DRAWS, Strokes.wave, middle, "Void", stage.color, wide * 0.8, { tall = 0.5, seconds = 0.5 })
end

function Orion.skill(stage)
	local scene, unit = stage.scene, stage.unit
	local side = Moves.join(stage)
	Moves.present(stage, side == 1 and "skill" or "skillLeft", { v3(-2.2 * side, 3.8, -6.6), v3(0.5 * side, 4.2, 0), 50 }, { v3(-1.6 * side, 3.4, -6.2), v3(0.5 * side, 5.2, 0), 53 }, 0.5)
	Moves.till(stage, 0.46)

	-- His finger goes from star to star: first the one over him, then one for everybody else, and at last the one that holds them all
	scene:cameraAllies(unit, 1.4)
	stage.answered = true
	local allies = table.clone(stage.targets)
	local function far(ally) return math.abs(ally.ground.X - unit.ground.X) end
	table.sort(allies, function(a, b) return far(a) < far(b) end)
	local EVERY = 0.085
	local WHOLE = #allies * EVERY + 0.9
	local stars = {}
	for i, ally in allies do
		local star = ally.ground + v3(0, 7.7 + i % 2 * 0.9, 0) * ally.height / 6
		local born = 0.06 + (i - 1) * EVERY
		stars[i] = star
		task.delay(born, function()
			Audio.play("star.point", Audio.tone(i))
			Strokes.glint(star, stage.color, 1.9, WHOLE - born)
			if i > 1 then Strokes.line(stars[i - 1], star, stage.color, 0.07, EVERY, WHOLE - born) end
			if ally ~= unit then Moves.gaze(ally) end
		end)
	end
	task.wait(0.06 + #allies * EVERY)
	local middle = FilmKit.middle(allies)
	local peak = middle + v3(0, 11.6, 2.4)
	Strokes.glint(peak, stage.color, 3.4, 0.9)
	for _, star in stars do Strokes.line(star, peak, stage.color, 0.06, 0.1, 0.9) end
	Audio.play("star.figure")
	task.wait(0.12)

	-- He draws the night down, and from that star it runs to the ground around all of them: a tent made of constellations
	Audio.play("star.mantle")
	scene:look("front", middle + v3(-7 * side, 3, -15), middle + v3(-2.8 * side, 5.3, 0), 61, 0.4, STYLE.Quad)
	local wide = 0
	for _, ally in allies do wide = math.max(wide, math.abs(ally.ground.X - middle.X)) end
	tent(stage, peak, middle, wide + 5)
	task.wait(0.2)
	for _, ally in allies do scene:gleam(ally, stage.color) end
	stage.land()
	task.wait(0.78)
	unit.actor:rest(0.4)
end

---- Event Horizon

function Orion.special(stage)
	local scene, unit = stage.scene, stage.unit
	local weapon, spot = unit.actor.model.Weapon, unit.spot
	local whole = weapon.Size
	Moves.present(stage, "special", { v3(2.9, 4.7, -6.4), v3(-0.6, 4.5, 0), 46 }, { v3(1.9, 4.8, -5), v3(-0.6, 4.6, -0.4), 41 }, 0.44)
	Moves.till(stage, 0.28)
	Effects.animate(0.13, function(t) weapon.Size = whole * (1 - 0.98 * t * t) end) -- his hand closes, and nothing of it is left
	Strokes.glint(weapon.Position, stage.color, 1.6, 0.16)
	Moves.till(stage, 0.5)

	-- It is open somewhere else: in the sky over them, and everything falls up. The camera, too
	local OPEN, FALL = 0.96, 0.17
	local middle = FilmKit.middle(stage.targets)
	local hole = middle + v3(11.5, 18, -5)
	ScreenFx.mood({ TintColor = Color3.fromRGB(208, 192, 250), Brightness = -0.02, Contrast = 0.12, Saturation = 0.05 }, 0.12)
	scene:look("behind", middle + v3(-9.6, 1.4, 16.4), middle + v3(1.4, 6.2, 0), 59)
	scene:look("behind", middle + v3(-6.6, 2, 11.8), middle + v3(2.2, 8, 0), 63, OPEN, STYLE.Linear)
	scene:unlabel()
	Audio.play("star.hole")
	Strokes.hole(hole, stage.color, 3.5, OPEN, 5)
	Effects.gather(hole, stage.color, 9, OPEN - 0.1)
	FilmKit.shake(0.6)
	for i = 1, 9 do -- pieces of the floor
		local angle = i * 2.4
		local from = middle + v3(math.cos(angle) * 10, 0.2, math.sin(angle) * 5 - 1)
		local stone = Effects.makePart(CFrame.new(from), Vector3.one)
		local size, spin = v3(1.5, 0.5, 1.1) * (0.7 + 0.2 * (i % 4)), CFrame.Angles(i, i * 2, 0)
		stone.Transparency, stone.Material, stone.Color = 0, Enum.Material.SmoothPlastic, STONE
		task.delay(0.06 + i * 0.05, Effects.animate, 0.5, function(t)
			stone.Size = size * (1 - 0.8 * t ^ 3)
			stone.CFrame = CFrame.new(from:Lerp(hole, 0.25 * t + 0.75 * t ^ 3)) * CFrame.Angles(5 * t, 3 * t, 0) * spin
			if t >= 1 then stone:Destroy() end
		end)
	end
	task.wait(0.06)
	for i, foe in stage.targets do task.delay(i % 3 * 0.05, scene.loft, scene, foe, hole, 5.4 - foe.height * 0.12, OPEN - 0.06 - i % 3 * 0.05) end
	task.wait(OPEN - 0.06)

	-- Then it falls into itself, and what it held is let go
	Audio.play("star.collapse")
	ImpactFrames.play(stage, hole, { pattern = "gather", looks = { "dark" }, struck = stage.targets })
	Strokes.glint(hole, stage.color, 9, 0.24)
	Strokes.ring(CFrame.new(hole) * CFrame.Angles(math.rad(8), 0, math.rad(12)), "Void", stage.color, 12, { tall = 0.1, seconds = 0.45 })
	ScreenFx.mood(nil, 0.4)
	scene:look("behind", middle + v3(-8.6, 1.9, 15), middle + v3(0.6, 4.2, -1), 60, 0.16, STYLE.Quad)
	task.wait(FALL - 0.05)
	Audio.play("star.burst")
	Effects.shockwave(middle + up * 0.25, stage.color, 50, 0.6)
	Strokes.wave(middle, "Void", stage.color, 11, { tall = 0.8, seconds = 0.5 })
	FilmKit.shake(1.3)
	stage.encore = true
	stage.land()
	task.wait(0.34)
	if stage.last then
		weapon.Size = whole
		return
	end

	-- And when he opens his hand, it is there again
	scene:look("front", spot * v3(2, 4.8, -5.6), spot * v3(-0.7, 4.7, 0), 44)
	scene:look("front", spot * v3(1.7, 4.8, -5.2), spot * v3(-0.7, 5, 0), 43, 0.6, STYLE.Quad)
	scene:alone(unit)
	unit.actor:play("opens", true)
	Audio.play("star.pass")
	Effects.animate(0.16, function(t) weapon.Size = whole * (0.02 + 0.98 * TweenService:GetValue(t, STYLE.Back, Enum.EasingDirection.Out)) end)
	Strokes.glint(weapon.Position, stage.color, 1.8, 0.2)
	task.wait(0.28)
	scene:cameraWide(0.9)
	unit.actor:rest(0.05)
end

---- Night of Kings

-- The crown that he draws on the sky, all of it stars: how far it reaches, how high its band is, how many points it has, and how
-- high the big and the small ones are.
local REACH, BAND, POINTS, HIGH, LOW = 12.6, 2.4, 10, 9.6, 6.8

-- Draws it around a place, one star after the other, every so many seconds. Returns a table: height and turn say where it is,
-- flare() lets it light up, out() lets it go out star by star, peak(i) is the place of one of its points, and lines are the places
-- that are joined, as pairs. carrier: for a small one, a function that says where it is instead.
local function crown(stage, place, every, size, carrier)
	local pale, thick = stage.color:Lerp(WHITE, 0.6), size ^ 0.6
	local holder = Effects.makePart(CFrame.new(place), Vector3.one, 9)
	local began, pieces = os.clock(), {}
	local self = { height = 0, turn = 0, lines = {}, flared = -9, dies = math.huge, holder = holder }
	local function now() return os.clock() - began end
	local function corner(i, reach, height)
		local angle = math.rad(90 - 360 * i / POINTS)
		return v3(math.cos(angle) * reach, height, math.sin(angle) * reach) * size
	end
	function self.flare() self.flared = now() end
	function self.out() self.dies = now() end
	function self.peak(i) return holder.CFrame * corner(i + 0.5, REACH * 1.14, i % 2 == 0 and HIGH or LOW) end
	local function point(at)
		local spot = Instance.new("Attachment")
		spot.Position = at
		spot.Parent = holder
		return spot
	end
	local function star(at, size, born)
		local gui, label = Instance.new("BillboardGui"), Instance.new("ImageLabel")
		gui.LightInfluence, gui.Brightness = 0, 2.4
		label.BackgroundTransparency, label.Size, label.Image, label.ImageColor3, label.Parent = 1, UDim2.fromScale(1, 1), Images.sparkle, pale, gui
		gui.Parent = point(at)
		table.insert(pieces, { born = born, draw = function(there, fresh)
			gui.Size = UDim2.fromScale(size * there * (1 + fresh), size * there * (1 + fresh))
		end })
	end
	local function line(from, to, wide, born)
		local start, tip, beams = point(from), point(from), {}
		for k, layer in { { 3.6, stage.color, 0.6, 0.4 }, { 1, pale, 0, 0.3 } } do -- width, color, how clear, light it adds
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1, beam.FaceCamera, beam.Segments = start, tip, true, 1
			beam.LightInfluence, beam.LightEmission, beam.Brightness, beam.ZOffset = 0, layer[4], 1.4, k * 0.1
			beam.Color, beam.Transparency = ColorSequence.new(layer[2]), NumberSequence.new(layer[3])
			beam.Parent = holder
			beams[beam] = layer[1] * wide
		end
		table.insert(self.lines, { place + from, place + to })
		table.insert(pieces, { born = born, draw = function(there, fresh)
			tip.Position = from:Lerp(to, there)
			for beam, width in beams do beam.Width0, beam.Width1 = width * there * (1 + fresh), width * there * (1 + fresh) end
		end })
	end
	for i = 0, POINTS - 1 do
		local born, high = every * i, i % 2 == 0 and HIGH or LOW
		local peak, a, b = corner(i + 0.5, REACH * 1.14, high), corner(i, REACH, BAND), corner(i + 1, REACH, BAND)
		line(corner(i, REACH, 0), corner(i + 1, REACH, 0), 0.15 * thick, born)
		line(a, b, 0.15 * thick, born + 0.03)
		line(a, peak, 0.22 * thick, born + 0.05)
		line(peak, b, 0.22 * thick, born + 0.09)
		star(a, 2.2 * thick, born + 0.03)
		star(peak, (i % 2 == 0 and 5 or 3.4) * thick, born + 0.08)
	end
	task.spawn(Effects.animate, 8.8, function()
		if not holder.Parent then return end
		local time = now()
		holder.CFrame = (carrier and carrier() or CFrame.new(place + up * self.height)) * CFrame.Angles(0, self.turn, 0)
		for _, piece in pieces do
			local dies = self.dies + piece.born * 0.8
			local there = math.clamp((time - piece.born) / 0.1, 0, 1) * (1 - math.clamp((time - dies) / 0.12, 0, 1))
			piece.draw(there, math.max(0, 1 - (time - math.max(self.flared, piece.born)) / 0.3))
		end
	end)
	return self
end

local FINGER = v3(4.2, 0, 27) -- where he stands when he draws it, seen from the enemies
local SKY = 15.5 -- how high it is above them until it comes down

-- He draws with his finger on the sky, and what he draws is a crown. Returns it, and where he stands.
local function begin(stage, ground)
	local figure = crown(stage, ground, 0.055, 1)
	figure.height = SKY
	Effects.sigil(ground + up * 0.15, stage.color, 30, 1.6)
	task.spawn(Effects.animate, 1.05, function(t) figure.turn = 0.5 * t end)
	task.spawn(function()
		for i = 0, 5 do
			Audio.play("star.point", Audio.tone(i))
			task.wait(0.1)
		end
		Audio.play("star.figure")
	end)
	return figure, CFrame.new(ground + FINGER)
end

-- It comes down on them. The enemies of the night have to kneel.
local function crush(stage, ground, figure)
	local scene, foes = stage.scene, stage.foes
	scene:pan("behind", { ground + v3(13.6, 2.2, 21), ground + v3(-1, 13, -4), 74 }, { ground + v3(12.8, 2.2, 20), ground + v3(-1, 9.4, -4), 74 }, 0.42, STYLE.Quad)
	Audio.play("star.descend")
	task.wait(0.2)
	Audio.play("swing.huge", 0.8)
	for i = 0, POINTS - 1 do
		local angle = math.rad(36 * i + 18)
		local spot = ground + v3(math.cos(angle) * REACH * 1.14, 17, math.sin(angle) * REACH * 1.14)
		Strokes.slit(function() return Strokes.along(spot, -up) end, stage.color, 24, 0.5, 0.3)
	end
	Effects.animate(0.17, function(t) figure.height = SKY * (1 - TweenService:GetValue(t, STYLE.Quad, Enum.EasingDirection.In)) end)
	figure.height = 0
	figure.flare()
	local view = { ground + v3(-17, 6.4, 25), ground + v3(0, 4.6, 0), 56 }
	ImpactFrames.play(stage, ground + up, { pattern = "drop", struck = foes, lines = figure.lines, view = view })
	scene:pan("behind", view, { ground + v3(-17.6, 6.8, 26.2), ground + v3(0, 4.6, 0), 56 }, 0.7, STYLE.Quint)
	Strokes.crack(ground, "Gem", stage.color, 20, 4)
	Strokes.wave(ground, "Void", stage.color, 9, { tall = 2, seconds = 0.7 })
	Effects.shockwave(ground + up * 0.3, stage.color, 48, 0.8)
	Effects.light(ground + up * 6, stage.color, 4, 38, 0.9)
	for i = 1, 9 do -- stars that fall off it
		local angle = i * 2.4
		local out = v3(math.cos(angle), 0, math.sin(angle) * 0.7)
		Strokes.toss("Star", "Gem", stage.color, 0.5 + 0.2 * (i % 3), ground + out * 9 + up * 4, ground + out * (15 + i % 3 * 3), 0.6 + 0.05 * (i % 4), { arc = 4 + i % 3 * 2.6, spin = 1.4 })
	end
	Audio.play("star.crush")
	FilmKit.shake(2)
	stage.land()
end

-- His night stays with his team as a shield, which is seen once everything else is over.
local function shelter(stage)
	for _, ally in stage.allies do
		task.delay(0.1, Strokes.shell, ally.ground + up * 3.1, "Shell", stage.color, 3.15, 1)
	end
end

function Orion.ultimate(stage)
	local scene, foes = stage.scene, stage.foes
	local actor, ground = stage.unit.actor, FilmKit.middle(foes)
	FilmKit.opening(stage)
	FilmKit.place(stage, CFrame.new(ground + FINGER), "draws")
	local figure, stand = begin(stage, ground)
	scene:pan("behind", { stand * v3(-4, 2.4, 7.4), ground + v3(0, 13, -4), 66 }, { stand * v3(-3.3, 2.3, 6.9), ground + v3(0, 16.2, -4), 69 }, 0.9, STYLE.Sine)
	task.delay(0.4, FilmKit.brace, foes)
	task.wait(0.86)
	crush(stage, ground, figure)
	task.wait(0.52)

	-- He walks away from it and doesn't look back. He closes his hand, and behind him the crown falls to stars: they fly to him, and
	-- are a small one over his head. There is only one king
	FilmKit.down(foes)
	FilmKit.place(stage, CFrame.lookAlong(ground + v3(-2.4, 0, 18), v3(0.12, 0, 1)), "strides")
	scene:pan("behind", { ground + v3(2.4, 3.4, 28.6), ground + v3(-0.9, 5, 10), 52 }, { ground + v3(0.9, 4.4, 27.8), ground + v3(-1.2, 5.9, 12), 46 }, 1.4, STYLE.Sine)
	task.wait(0.44)
	actor:play("closes", true)
	task.wait(0.14)
	Audio.play("star.out")
	figure.out()
	local head = actor.model.Head
	local function brow() return head.CFrame * CFrame.new(0, 1.05, 0.1) end
	for i = 0, POINTS - 1 do
		local from = figure.peak(i)
		task.delay(i * 0.03, Strokes.toss, "Star", "Gem", stage.color, 0.6 + 0.2 * (i % 3), from, function() return brow().Position end, 0.42, { arc = 2.6, spin = 1.2, tail = stage.color, shrink = 0.7 })
		task.delay(i * 0.03, Effects.burst, from, "sparkle", stage.color, 5, 0.8)
	end
	task.wait(0.4)
	Audio.play("star.figure")
	local small = crown(stage, brow().Position, 0.028, 0.075, brow)
	Effects.untilCut(small.holder)
	task.wait(0.28)
	small.flare()
	task.wait(0.26)
	shelter(stage)
end

---- The same with the films off, right after a cut-in. ready: what he does behind it

Orion.quick = { ready = {} }

function Orion.quick.ready.ultimate(stage)
	stage.unit.actor:play("draws", true)
	stage.crown = begin(stage, FilmKit.middle(stage.foes))
end

function Orion.quick.ultimate(stage)
	local scene, foes, figure = stage.scene, stage.foes, stage.crown
	local ground = FilmKit.middle(foes)
	local stand = CFrame.new(ground + FINGER)
	FilmKit.place(stage, stand, "draws")
	stage.unit.actor:skip(0.6)
	scene:pan("behind", { stand * v3(-4.6, 2.4, 8.6), ground + v3(0, 13.6, -4), 66 }, { stand * v3(-4.1, 2.3, 8.2), ground + v3(0, 15.4, -4), 68 }, 0.4, STYLE.Quad)
	scene:alone(stage.unit)
	FilmKit.brace(foes)
	figure.flare()
	task.wait(0.36)
	crush(stage, ground, figure)
	if stage.last then return figure.out() end
	task.wait(0.5)
	Audio.play("star.out")
	figure.out()
	FilmKit.home(stage)
	shelter(stage)
end

return Orion
