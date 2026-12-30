-- The Shore Warden is the last wall of a harbor that the sea has taken. Where he stands there is a storm, the water rises around the
-- stage, and the light of his heart goes over it like that of a lighthouse. See GuardianScenes.
local Audio = require(script.Parent.Parent.Audio)
local Beacon = require(script.Parent.Parent.Beacon)
local CameraRig = require(script.Parent.Parent.CameraRig)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local GuardianSky = require(script.Parent.Parent.GuardianSky)
local Strokes = require(script.Parent.Parent.Strokes)
local Surf = require(script.Parent.Parent.Surf)

local rgb, v3, up, rad = Color3.fromRGB, Vector3.new, Vector3.yAxis, math.rad
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local SPRAY = rgb(214, 236, 255)
local CREST = { 1, 5, 2, 4, 3 } -- the crystals behind his shoulders, from the outside to the middle
local RAYS = { layers = 7, reach = 95, wide = 24, clear = 0.86 } -- of his light when it goes over the sea
local RAIN = { color = rgb(190, 214, 236), way = v3(-10, -62, 5), long = 3.4, wide = 0.1, clear = 0.45 }

local Warden = { named = { 3.35, "The last wall of a drowned harbor" }, after = "The sea has come for the last of its walls" }

local sky = GuardianSky.rows
Warden.looks = {
	-- Clouds before the evening, and one strip of it left above the sea
	storm = {
		sky = sky({ 20, 28, 48, 0.96 }, { 26, 38, 60, 0.95 }, { 38, 56, 80, 0.94 }, { 58, 82, 104, 0.92 }, { 128, 122, 112, 0.92 }, { 206, 154, 98, 0.94 }, { 26, 62, 82, 1 }, { 10, 34, 50, 1 }),
		light = Color3.new(0.74, 0.82, 0.94), sun = 0.5, rim = 0.35, gate = 0.35, pool = 0.8, key = 0.8, warmth = rgb(255, 206, 150), edge = { rgb(255, 184, 96), 1 }, weather = RAIN,
		mood = { TintColor = rgb(240, 248, 255), Brightness = 0, Contrast = 0.07, Saturation = -0.04 },
	},
	-- The tide is in, and it is nearly night
	tide = {
		sky = sky({ 8, 18, 34, 1 }, { 10, 26, 44, 1 }, { 14, 40, 58, 1 }, { 22, 62, 78, 0.98 }, { 42, 92, 100, 0.96 }, { 110, 138, 116, 0.96 }, { 14, 52, 66, 1 }, { 6, 24, 36, 1 }),
		light = Color3.new(0.58, 0.72, 0.84), sun = 0.32, rim = 0.6, gate = 0.25, pool = 1, key = 0.75, warmth = rgb(255, 186, 116), back = 0.42, edge = { rgb(255, 176, 84), 1.4 }, weather = RAIN,
		mood = { TintColor = rgb(228, 246, 255), Brightness = 0, Contrast = 0.08, Saturation = 0 },
	},
	-- Below the surface (see Drowned)
	under = {
		sky = sky({ 214, 255, 246, 1 }, { 150, 240, 232, 1 }, { 92, 212, 214, 1 }, { 52, 170, 184, 1 }, { 30, 132, 154, 1 }, { 20, 104, 128, 1 }, { 14, 82, 106, 1 }, { 10, 62, 86, 1 }),
		light = Color3.new(0.5, 0.92, 0.94), sun = 0.7, rim = 0, gate = 0.1, pool = 0, key = 0.7, warmth = rgb(150, 244, 236), back = 0, edge = { rgb(190, 255, 244), 1.6 },
		mood = { TintColor = rgb(176, 246, 240), Brightness = 0.02, Contrast = 0.04, Saturation = -0.12 },
	},
	-- The storm is over
	free = {
		sky = sky({ 40, 74, 150, 0.7 }, { 56, 96, 176, 0.6 }, { 90, 134, 206, 0.45 }, { 150, 176, 220, 0.3 }, { 255, 214, 170, 0.35 }, { 255, 206, 150, 0.35 }, { 120, 150, 200, 0.2 }, { 40, 70, 130, 0.2 }),
		light = Color3.new(1, 1, 1), sun = 1, rim = 0, gate = 1, pool = 1, key = 1, warmth = CameraRig.WARM, free = true,
	},
}

function Warden:prepare()
	self.sea = Surf.new(self.scene.CENTER, self.sky.folder)
	self.sea:dye(rgb(36, 104, 122), rgb(26, 62, 82))
end

function Warden:_heart() return self.unit.actor.gear:lamp() end

-- Two rays out of a light, opposite each other like those of a lighthouse. They turn away from whoever looks on: from beside it to
-- behind it. where: a function that returns the place of the light
function Warden:beacon(where, seconds, from, to)
	local rays = Beacon.new(self.scene.folder, self.unit.def.look.glow, RAYS.layers, RAYS.reach, RAYS.wide, RAYS.clear)
	local gear = self.unit.actor.gear
	gear.rests = true
	task.spawn(function()
		Effects.animate(seconds, function(t)
			local angle, ways = rad(from + (to - from) * t), {}
			for i = 0, 1 do ways[i + 1] = ((self.unit.spot.Rotation * CFrame.Angles(0, angle + i * math.pi, 0)).LookVector + up * 0.16).Unit end
			rays:draw(where(), ways, math.min(1, t * 6, (1 - t) * 4), 1.5)
		end)
		rays:destroy()
		gear.rests = nil
	end)
end

-- Something heavy comes down in shallow water.
local function plash(folder, ground, tone, size)
	Surf.crack(ground, 6 * size, 1.4)
	Surf.splash(folder, ground, 3.4 * size, 1.1)
	Effects.dustRing(ground, 6.5 * size, 0.6 * size, 12, SPRAY)
	CameraRig.shake, CameraRig.dip = math.max(CameraRig.shake, 0.55 * size), 1
end

function Warden:enter()
	local scene, unit, light, sea = self.scene, self.unit, self.sky, self.sea
	local actor, ground, spot, tone, tall = unit.actor, unit.ground, unit.spot, unit.def.look.glow, unit.height
	local function at(x, y, z) return spot * v3(-x, y, -z) end -- x to the right of the picture, z towards the heroes

	-- A few stones on the floor. Then clouds come before the sun, and the sea is where the sky has been
	actor:greet(1.1)
	actor.fold()
	scene:pan("behind", { at(-10, 1.3, 25), at(-1.5, tall * 0.42, 0), 57 }, { at(-3.6, 1.2, 18), at(-0.6, tall * 0.58, 0), 57 }, 2.5, STYLE.Quad, DIRECTION.InOut)
	task.wait(0.5)
	Audio.play("bolt.far", 0.8)
	Audio.play("water.rise", 0.7)
	light:turn("storm", 0.6)
	light:light(nil, 0.7)
	sea:tide(-1, nil, 1.4)
	task.wait(0.55)
	Audio.play("rumble")

	-- The stones come together, and it is he. The first thing that burns in him is the light
	task.wait(0.76)
	local water = Instance.new("Folder") -- gone before one sees his face: its drops would hang right before the lens
	water.Parent = scene.folder
	Effects.untilCut(water)
	plash(water, ground, tone, 1.5)
	task.wait(0.22)
	self:beacon(function() return self:_heart() end, 1.5, 40, 150)
	light:light(tone, 0.7, true)
	Audio.play("shimmer", 0.7)
	task.wait(0.32)

	-- His face from below, while the crystals behind his shoulders snap open
	FilmKit.settle()
	scene:look("behind", at(-2.2, 2.2, 10.4), at(0.3, tall * 0.74, 0), 52)
	scene:look("behind", at(-1.8, 2.2, 13), at(0.2, tall * 0.8, 0), 54, 0.8, STYLE.Quart)
	scene:unlabel()
	for i, crystal in CREST do
		task.delay(0.1 + (i - 1) * 0.075, function()
			local part = actor.unfold(crystal)
			Audio.play("ice.grow", 0.9 + 0.08 * i, 0.6)
			CameraRig.shake = math.max(CameraRig.shake, i == #CREST and 0.7 or 0.35)
			task.wait(0.06)
			Effects.burst(part.Position + part.CFrame.UpVector * part.Size.Y * 0.4, "shard", tone, 5, 0.6)
		end)
	end
	for side = -1, 1, 2 do -- two waves are on their way
		task.delay(0.42, Surf.breaker, CFrame.lookAlong(at(side * 27, -1.4, -26), v3(-side * 0.25, 0, 1)), CFrame.lookAlong(at(side * 19, -0.6, -7), v3(-side * 0.25, 0, 1)), 22, 13, 0.7, self.sky.folder)
	end
	task.wait(0.86)

	-- They break on both sides of him, and he doesn't move
	FilmKit.settle()
	scene:pan("behind", { at(5.4, 1.8, 20), at(0, tall * 0.58, 0), 57 }, { at(4.4, 2.4, 23), at(0, tall * 0.54, 0), 57 }, 1.1, STYLE.Quint)
	actor:play("rule", false, true)
	task.wait(0.26)
	Audio.play("wish.splash", 0.7)
	Audio.play("boom.deep", 0.9)
	for side = -1, 1, 2 do Effects.dustRing(at(side * 15, 0, -2), 6, 1.1, 8, SPRAY) end
	Effects.shockwave(ground + up * 0.25, tone, 46, 0.8)
	CameraRig.shake = math.max(CameraRig.shake, 1)
	task.wait(0.95)
end

-- Half of him is gone. He strikes the ground with both fists, and the sea answers: a wave as high as he is breaks over his back and stays
function Warden:change(show)
	local scene, unit, light, sea = self.scene, self.unit, self.sky, self.sea
	local actor, ground, spot, tone, tall = unit.actor, unit.ground, unit.home, unit.def.look.glow, unit.height
	local function at(x, y, z) return spot * v3(-x, y, -z) end

	FilmKit.settle()
	scene:put(unit, spot) -- the last blow may have turned him round
	scene:pan("behind", { at(-0.4 * tall, 1.5, 20), at(0, tall * 0.6, 0), 58 }, { at(-0.25 * tall, 1.5, 17.4), at(0, tall * 0.62, 0), 58 }, 1.1, STYLE.Quint)
	actor:play("gather", true)
	Audio.play("stone.gather", 0.8)
	Audio.duck(0.5, 0.7)
	light:light(nil, 0.6)
	sea:tide(-2.4, nil, 0.7) -- it draws back first
	Effects.gather(actor:where("Chest"), tone, 10, 0.6)
	task.wait(0.82)
	actor:play("skill", true)
	task.wait(0.06)
	for side = -1, 1, 2 do plash(scene.folder, ground + v3(6 * side, 0, 2.5), tone, 1.1) end -- at both sides, so that he stays in sight
	CameraRig.shake = math.max(CameraRig.shake, 1)
	Audio.play("stone.smash", 0.8)
	Audio.play("water.rise", 0.6)
	light:turn("tide", 0.9)
	scene.light:bare(0.2) -- the wave is wider than the ring of the veil
	task.delay(1.6, scene.light.bare, scene.light)
	task.spawn(Surf.breaker, CFrame.lookAlong(at(0, -1.6, -44), Vector3.zAxis), CFrame.lookAlong(at(0, -0.4, -9), Vector3.zAxis), 52, 21, 0.95, self.sky.folder)
	task.wait(0.4)

	-- From far away, or one couldn't see how high it is
	FilmKit.settle()
	scene:look("behind", at(6, 2, 24), at(0, tall * 0.62, 0), 60)
	scene:look("behind", at(5, 2.4, 27), at(0, tall * 0.62, 0), 60, 1.8, STYLE.Quad)
	scene:unlabel()
	for _, other in scene.units do
		if other.side == "enemy" then other.bare = os.clock() + 1.25 end -- or lines would be drawn over the foam
	end
	actor:play("rule", true, true)
	task.wait(0.55)
	Audio.play("battle.phase")
	Audio.play("wish.splash", 0.55)
	Audio.play("stone.roar", 0.8)
	sea:dye(rgb(20, 84, 102), rgb(14, 52, 66))
	sea:tide(0.14, 24, 0.9)
	light:light(tone, 0.5, true)
	self:beacon(function() return self:_heart() end, 1.6, 35, 145)
	CameraRig.shake = math.max(CameraRig.shake, 1.2)
	Effects.dustRing(ground, 13, 1.4, 20, SPRAY)
	Effects.shockwave(ground + up * 0.25, tone, 50, 0.9)
	show()
	task.wait(1.45)
end

-- The end of him: his heart beats slower and slower. Then he gives away what he has kept all the time, the light for those who are out
-- at sea, and a wall falls down that has stood for long enough.
function Warden:die()
	local scene, unit, light, sea = self.scene, self.unit, self.sky, self.sea
	local actor, spot, tone, tall = unit.actor, unit.home, unit.def.look.glow, unit.height
	local function at(x, y, z) return spot * v3(-x, y, -z) end

	-- Nothing is to be heard but that. With every beat a crystal falls from his shoulders
	Audio.duck(0.15, 1.3)
	FilmKit.settle()
	scene:put(unit, spot)
	scene:pan("behind", { at(-3.8, 2.2, 22), at(0.1, 7, 0), 50 }, { at(-3.1, 2.3, 20.4), at(0.1, 7.1, 0), 50 }, 1.1, STYLE.Sine)
	scene:alone(unit)
	for i, beat in { 0.08, 0.56 } do
		task.delay(beat, function()
			Audio.play("boom.deep", 1.3 - 0.2 * i, 0.7)
			light.carry(function() return self:_heart() end, tone, 7.5 - i)(0.36)
			task.wait(0.1)
			for _, crystal in i == 1 and { 1, 5 } or { 2, 4 } do actor.shed(crystal, 0.35) end
			Audio.play("ice.knock", 0.9, 0.8)
		end)
	end
	task.wait(0.98)

	-- He lifts his head once more, and it leaves him: up into the sky, over the sea
	actor:play("entrust", true)
	scene:look("behind", at(4.6, 1.7, 18), at(0, tall * 0.62, 0), 56)
	scene:look("behind", at(4, 2.2, 23), at(-0.2, tall * 0.56, 0), 57, 1.3, STYLE.Quad) -- all of him, until the last stone has fallen
	Audio.play("stone.grind", 1.1, 0.7)
	local began, from, high = os.clock(), self:_heart(), at(5.4, 21, -10)
	local function lantern()
		local t = math.clamp((os.clock() - began - 0.3) / 1.5, 0, 1)
		return from:Lerp(high, t * t * (3 - 2 * t)) + v3(-3.4 * math.sin(math.pi * t), 0, 0)
	end
	local out = light.carry(lantern, tone, 8)
	task.delay(1.75, Strokes.wake(lantern, tone, 0.8, 0.7)) -- it has arrived by then
	task.wait(0.36)
	Audio.play("heaven")
	Audio.play("shimmer", 0.8)
	light:turn("free", 1.3)
	light:light(light.GOLD, 1.2, true)
	sea:dye(rgb(66, 146, 168), rgb(206, 172, 150))
	sea:tide(-2.6, nil, 1.6)
	task.wait(0.3)

	-- Then nothing holds the stones any more
	local rest = actor:fall()
	task.wait(0.52)
	Effects.dustRing(spot.Position, 8, 1, 12, SPRAY)
	CameraRig.shake = math.max(CameraRig.shake, 0.8)
	task.wait(0.24)
	scene:look("behind", at(3.8, 2, 24), at(-0.6, tall * 0.94, 0), 57, 1, STYLE.Quad, DIRECTION.InOut)
	task.wait(0.38)

	-- And it burns there, where every ship can see it, until the last of the stones has turned into light too
	Audio.play("star.point", 0.8)
	self:beacon(lantern, 1.6, 50, 170)
	task.wait(0.36)
	actor.haste = 1.8 -- light goes out faster than stones fall
	task.wait((rest - 1.5) / actor.haste)
	unit.hidden = true
	actor:vanish(scene.BELOW.Position)
	task.wait(0.15)
	task.delay(0.8, out, 0.6)
end

return Warden
