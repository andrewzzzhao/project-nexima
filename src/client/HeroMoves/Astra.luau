-- How Astra fights: like the flagship of her fleet, with starlight on the edge of a long sword.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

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

local Astra = {}

local up, v3 = Vector3.yAxis, Vector3.new
local STYLE = Enum.EasingStyle
local HOT, PALE = Color3.fromRGB(255, 246, 220), Color3.fromRGB(255, 225, 140) -- light so strong that hardly any colour is left in it, and the edge of it

-- A beam with soft edges: only the very middle of a round glow, stretched over all of it.
local function newBeam(holder, color, clear, glow, properties)
	local beam = Instance.new("Beam")
	beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = Images.glow, Enum.TextureMode.Stretch, 0.06, 0
	beam:SetTextureOffset(0.47)
	beam.Color, beam.Transparency = ColorSequence.new(color), type(clear) == "number" and NumberSequence.new(clear) or clear
	beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, glow, 1.2
	for key, value in properties do beam[key] = value end
	beam.Parent = holder
	return beam
end

---- Starlit Edge

function Astra.basic(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local ground = main.ground
	local function look(from, at, fov, seconds, ...) scene:look("side", ground + from, ground + at, fov, seconds, ...) end
	stage.encore = true
	Moves.approach(stage, "basic", 6.6, 0.16, function()
		scene:cameraClash(main, { v3(13.4, 2.8, 8), v3(0, 4.1, 3.8), 50 }, { v3(12.8, 2.8, 7.2), v3(0, 4.3, 3.6), 50 }, 0.4)
	end)
	Audio.play("dawn.cut")

	-- Out of the run her sword comes up from the ground. It throws open whoever guards themselves there, and the camera goes up with it
	Moves.till(stage, 0.13)
	Audio.play("hit.soft")
	main.actor:play("lifted")
	Effects.burst(ground + v3(0.4, 4.6, 2.4), "sparkle", stage.color, 12, 0.7)
	look(v3(13, 3.3, 7), v3(0, 5.9, 3.2), 56, 0.26, STYLE.Quad)

	-- All of its weight comes down: through them and into the floor, which breaks
	Moves.till(stage, 0.4)
	Audio.play("dawn.slash")
	look(v3(12.2, 2.6, 7), v3(0, 3.7, 2.8), 52, 0.09, STYLE.Quad, Enum.EasingDirection.In)
	Moves.till(stage, 0.48)
	Moves.mark(stage, -94, 12, 0.45, 0.24) -- so thin that one sees her behind it
	Strokes.crack(ground + v3(0, 0, 2.4), "Gem", stage.color, 12, 1.3)
	Effects.slabs(ground + v3(0, 0, 2), 7, 4.4, 1.3, 0.25)
	Effects.dustRing(ground + v3(0, 0, 2), 7, 0.8, 9)
	Audio.play("boom.short", 0.9)
	FilmKit.shake(0.9)
	Moves.blow(stage, 0.09, 0.4, "crushed")
	if stage.last then return end

	-- She turns her back on them and lifts her sword to a salute. On the way it leaves a constellation in the sky beside her, and the
	-- last star of it is the one at its tip …
	look(v3(7.2, 3.4, 9.8), v3(-0.8, 5.2, 4.3), 45, 0.38, STYLE.Sine)
	local view, before = CFrame.lookAt(ground + v3(7.2, 3.4, 9.8), ground + v3(-0.8, 5.2, 4.3)), nil
	for i, place in { v3(-5.6, -0.8, -9.5), v3(-5.1, 1, -9.5), v3(-4.1, 0.2, -9.5), v3(-3.6, 2.1, -9.5), false } do
		Moves.till(stage, 0.7 + 0.036 * i)
		local star = place and view * place or unit.actor.model.Weapon.Tip.WorldPosition
		Audio.play("star.point", 1.05 + 0.12 * i, 0.5)
		Strokes.glint(star, stage.color, i % 2 == 0 and 1.2 or 0.8, 0.6)
		if before then Strokes.line(before, star, stage.color, 0.05, 0.05, 0.5) end
		before = star
	end

	-- … and only then her star opens in what she has cut, and breaks into needles of light
	Moves.till(stage, 0.9)
	local heart = CFrame.lookAt(scene:chest(main), view.Position) * CFrame.new(0, -0.3, -2.8)
	Audio.play("star.point", 0.8)
	for i, layer in { { PALE, 3.3, 1 }, { HOT, 1.8, 3 } } do -- its edge, and its white heart
		Strokes.stand("Star", "Gem", heart * CFrame.new(0, 0, -0.3 * i), layer[1], layer[2], 0.21, { turn = 16, shine = layer[3], splinters = "sparkle" })
	end
	main.unlit = true -- they were a dark shape a moment ago: here the star is the picture
	Moves.tap(stage)
	Moves.till(stage, 1.08)
	Audio.play("ice.break", 1.4)
	Effects.spikes(heart.Position, heart.LookVector, stage.color, 18, 8)
	Moves.till(stage, 1.13)
	stage.close()
	Moves.home(stage, nil, 0.04, true)
end

---- Meridian Cross

-- What light in the air throws on the ground below it: a soft band across its way. at() is the place on the ground, and wide() how
-- wide the light is there.
local function gleam(at, wide, color, seconds)
	local holder, ends = Effects.makePart(CFrame.new(at()), Vector3.one, seconds + 0.1), {}
	for i = 1, 2 do
		ends[i] = Instance.new("Attachment")
		ends[i].CFrame = CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, Vector3.zAxis)
		ends[i].Parent = holder
	end
	local soft = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.1), NumberSequenceKeypoint.new(0.75, 0.1), NumberSequenceKeypoint.new(1, 1) })
	newBeam(holder, color, soft, 0.5, { Attachment0 = ends[1], Attachment1 = ends[2], Width0 = 6, Width1 = 6, FaceCamera = false, Segments = 1 })
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Brightness, lamp.Range, lamp.Parent = color, 2, 18, holder
	task.spawn(Effects.animate, seconds, function()
		holder.Position = at() + up * 0.14
		ends[1].Position, ends[2].Position = v3(-wide() / 2, 0, 0), v3(wide() / 2, 0, 0)
	end)
end

function Astra.skill(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	stage.encore = true
	local at = Moves.present(stage, "rise", { v3(3, 2.4, -9), v3(0, 5, 0), 54 }, { v3(2.2, 2.4, -8), v3(0, 6, 0), 54 }, 0.55)
	Audio.play("dawn.rise")
	Moves.till(stage, 0.32)
	Audio.play("dawn.gather")
	Effects.gather(at(0.4, 9.6, -0.4), stage.color, 3, 0.25)
	local tip = unit.actor.model.Weapon.Tip
	Strokes.stand("Star", "Gem", function() return CFrame.lookAt(tip.WorldPosition + up * 0.5, workspace.CurrentCamera.CFrame.Position) end, stage.color, 1, 0.4, { turn = 50, cut = true })
	Moves.till(stage, 0.52)

	-- As the target sees her: she comes running, and the view gets wider as fast as she comes closer, so that she is large all the way.
	-- The point of her sword draws a line over the ground, and light runs up the blade
	local way, weapon = unit.spot.Position - main.ground, unit.actor.model.Weapon
	local facing, far = CFrame.lookAlong(main.ground, way), way.Magnitude
	local function wide(away) return math.deg(2 * math.atan(4.2 / away)) end
	scene:pan("front", { facing * v3(1.8, 2.2, -3.2), facing * v3(-1, 3.4, -far), wide(far - 3.2) }, { facing * v3(1.4, 2.3, -3.3), facing * v3(-0.8, 3.5, -12), wide(10) }, 0.42, STYLE.Quad, Enum.EasingDirection.In)
	scene:alone(unit)
	local drawn = Strokes.wake(function() return weapon.Tip.WorldPosition * v3(1, 0, 1) + up * (main.ground.Y + 0.15) end, stage.color, 0.2, 0.5)
	task.delay(0.1, function()
		local function blade() return weapon.Tip.WorldPosition - weapon.Base.WorldPosition end
		Strokes.slit(function()
			local middle = weapon.Base.WorldPosition + blade() / 2
			return Strokes.along(middle + (workspace.CurrentCamera.CFrame.Position - middle).Unit * 0.35, blade()) -- before the steel
		end, stage.color, blade().Magnitude * 1.06, 0.28, 0.42, { shoots = 0.26, hang = 0.7, bare = true })
	end)
	Moves.approach(stage, "skill", 12, 0.12, function() end)
	drawn()
	scene:look("front", facing * v3(1.2, 2.5, -3.4), facing * v3(-0.1, 4.4, -12), 53, 0.24, STYLE.Quad)

	-- Two cuts through the air before her, and they stay there: a cross. She looks at them through it
	local STRUCK, AWAY, THERE, BREAKS = 0.64, 0.75, 0.92, 1.12 -- seconds of the act: when she strikes the cross, when one sees it from behind her, when it is with them, and when it breaks
	local LONG = 6.6 -- studs
	local spot = facing * CFrame.new(0, 0, -12) * CFrame.Angles(0, math.pi, 0) -- where she comes to a stop
	local first, last = math.huge, -math.huge
	for _, target in stage.targets do first, last = math.min(first, target.ground.X), math.max(last, target.ground.X) end
	local from, to = spot * v3(0, 2, -3), v3((first + last) / 2, main.ground.Y + 5 * main.bulk, main.ground.Z - 3)
	local past = facing * v3(7.5, 3.6, -4.4) -- beside the lens, on its right
	local large = (last - first + 9 * main.bulk) / LONG -- so that it is as wide as their whole row
	local seen -- when one began to see it from behind her
	local function flown() return seen and math.min(1, (os.clock() - seen) / (THERE - AWAY)) or 0 end -- how much of its way to them it has done
	local function middle() -- first it flies past the lens, and then one sees all of its way from behind her
		if seen then return from:Lerp(to, flown()) end
		return from:Lerp(past, math.clamp((os.clock() - stage.began - STRUCK) / (AWAY - STRUCK), 0, 1))
	end
	local function cut(way, now) -- it gets flatter on the way, or it would go into the ground
		Audio.play("blade.great", way > 0 and 1 or 0.9)
		Strokes.slit(function()
			local far = flown()
			local angle = math.rad(36 - 13 * far) -- they cross below her face
			return Strokes.along(middle(), spot.RightVector:Lerp(Vector3.xAxis, far) * -math.cos(angle) + up * way * math.sin(angle))
		end, stage.color, LONG, 0.4, BREAKS - now, { hang = 0.94, edge = stage.deep, swell = function() return 1 + (large - 1) * flown() end })
	end
	Moves.till(stage, 0.16)
	scene:cover(from, LONG / 2, AWAY - 0.16) -- the lines around her would be drawn over all of its light
	cut(1, 0.16)
	Moves.till(stage, 0.42)
	cut(-1, 0.42)

	-- She strikes it with the flat of her blade, and from behind her one sees it fly, wider and wider, and its light on the ground
	Moves.till(stage, STRUCK)
	Audio.play("dawn.cross")
	FilmKit.shake(0.5)
	Moves.till(stage, AWAY)
	seen = os.clock()
	scene:pan("behind", { spot * v3(4.4, 3.3, 7.6), spot * v3(0.9, 4.4, -9), 56 }, { spot * v3(4.2, 3.2, 6.8), spot * v3(0.8, 4.5, -9), 54 }, 0.5, STYLE.Quint)
	gleam(function() return (middle() + v3(0, 0, 1.5)) * v3(1, 0, 1) + up * main.ground.Y end, function() return LONG * (1 + (large - 1) * flown()) end, stage.color, THERE - AWAY)
	FilmKit.brace(stage.targets)
	Moves.till(stage, THERE)
	Audio.play("dawn.strike")
	FilmKit.shake(0.9)
	task.delay(BREAKS - THERE, function()
		Audio.play("ice.break", 1.2)
		for i = -2, 2 do Effects.spikes(to + v3(i * large * 1.5, 0.6 * i, 0.5), v3(0, 0, 1), stage.color, 7, 6) end
	end)
	for _, target in stage.targets do target.motion, target.shove = "hurt", 4 end -- they don't spin: one sees their faces while it carries them off
	Moves.blow(stage, 0.1, 4, "shoved")
	if stage.last then return end

	-- The sword has turned her around with it, and she doesn't need to look at what is left of them. She stands to the left of all of
	-- them, so that their numbers stay with them
	Moves.till(stage, 1.08)
	scene:cover(scene:chest(main), 5, 0.4) -- in the dust there would be nothing left of them but their lines
	scene:pan("behind", { spot * v3(10.5, 2.8, 5), spot * v3(1.4, 4.7, -5.8), 57 }, { spot * v3(9.9, 2.8, 4.4), spot * v3(1.3, 4.7, -5.7), 56 }, 0.44, STYLE.Quad)
	Moves.till(stage, 1.36)
	stage.close()
	Moves.home(stage, nil, 0.07, true)
end

---- Commander's Oath

local STRIPS, NOTCH = 8, 0.2 -- of the cloth: how many it has, and how deep the cut at its lower end is, as a share of its length
local CLOTH, FOLD, HEM, POLE = Color3.fromRGB(252, 214, 124), Color3.fromRGB(202, 146, 58), Color3.fromRGB(255, 248, 228), Color3.fromRGB(206, 154, 74)

-- A banner of golden cloth. It unrolls from its pole, swings twice when it has run out, and waves: narrow strips stand at an angle to one
-- another, so that the sun makes folds of light and shade. top is the middle of the pole and looks to where one sees it from. Returns
-- what it hangs on, to remove it earlier.
local function banner(top, wide, long, seconds)
	local holder = Effects.makePart(top, Vector3.one, seconds + 0.1)
	local function piece(class, color)
		local part = Instance.new(class)
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
		part.Material, part.Color, part.Size, part.CFrame = Enum.Material.SmoothPlastic, color, Vector3.one * 0.05, top
		part.Parent = holder
		return part
	end
	local pole, roll, strips = piece("Part", POLE), piece("Part", FOLD), {}
	pole.Shape, roll.Shape = Enum.PartType.Cylinder, Enum.PartType.Cylinder
	for i = 1, STRIPS do
		local color = (i == 1 or i == STRIPS) and HEM or i % 2 == 0 and CLOTH or FOLD
		strips[i] = { piece("Part", color), piece("WedgePart", color) }
	end
	local star, shape = Strokes.new("Star", "Gem", HEM, seconds + 0.1)
	shape.Parent = holder
	local width, slope, phase = wide / STRIPS, 2 * NOTCH * long / STRIPS, math.random() * 6
	task.spawn(Effects.animate, seconds, function(t)
		local time = t * seconds
		local out = math.min(1, (time / 0.13) ^ 1.4)
		local swing = time > 0.11 and 16 * math.exp((0.11 - time) * 4.2) * math.sin((time - 0.11) * 14) or 0
		local hangs = top * CFrame.Angles(math.rad(swing + 1.5 * math.sin(time * 3 + phase)), 0, 0)
		pole.Size, pole.CFrame = v3(wide * 1.24 * math.min(1, time / 0.06), 0.18, 0.18), top
		roll.Size = v3(wide * 1.02, 1, 1) * (out < 1 and v3(1, 0.7 - 0.55 * out, 0.7 - 0.55 * out) or Vector3.one * 0.01)
		roll.CFrame = hangs * CFrame.new(0, -long * out * (1 - NOTCH), 0)
		local x, z = -wide / 2, 0
		for i, strip in strips do
			local angle = math.rad((i % 2 == 0 and 17 or -17) + 14 * math.sin(phase + time * 8 - i * 1.2))
			local along, outer = v3(math.cos(angle), 0, math.sin(angle)) * width, i > STRIPS / 2 and 1 or -1
			local tall = math.max(0.05, out * (long - slope * (math.min(i - 1, STRIPS - i) + 1)))
			local place = hangs * CFrame.new(v3(x, -tall / 2, z) + along / 2) * CFrame.Angles(0, -angle, 0)
			strip[1].Size, strip[1].CFrame = v3(width * 1.03, tall, 0.05), place
			local ends = math.max(0.05, slope * math.clamp(out * 8 - 7, 0, 1))
			strip[2].Size = v3(0.05, ends, width * 1.03) -- the slanted end
			strip[2].CFrame = place * CFrame.fromMatrix(v3(0, -(tall + ends) / 2, 0), v3(0, 0, outer), -up, v3(outer, 0, 0))
			x, z = x + along.X, z + along.Z
		end
		star(hangs * CFrame.new(0, -long * 0.36, -0.3), wide * 0.3 * math.max(0.02, math.clamp(out * 3 - 2, 0, 1)) * v3(1, 1, 0.35), 0, 0.6)
	end)
	return holder
end

function Astra.special(stage)
	local scene, unit = stage.scene, stage.unit
	stage.encore = true
	local side = Moves.join(stage)
	local at = Moves.present(stage, "special", { v3(3 * side, 3.3, -8.4), v3(0, 4.8, 0), 50 }, { v3(2 * side, 2.7, -7.4), v3(0, 3.9, 0), 47 }, 0.55)
	Audio.play("dawn.oath")
	Moves.till(stage, 0.6)
	Audio.play("dawn.plant")
	local foot = at(1.6, 0, -1.5)
	Strokes.crack(foot, "Gem", stage.color, 6, 1.1)
	Effects.dustRing(foot, 3.4, 0.5, 7)
	Effects.shockwave(foot + up * 0.2, stage.deep, 20, 0.5)
	FilmKit.shake(0.7)
	Moves.till(stage, 0.74)

	-- Where her sword stands, a fleet stands: its banners roll down behind them, one after another
	scene:cameraAllies(unit)
	stage.answered = true
	local order, banners = table.clone(stage.targets), {}
	local function far(ally) return math.abs(ally.ground.X - unit.ground.X) end
	table.sort(order, function(a, b) return far(a) < far(b) end)
	for i, ally in order do
		task.delay((i - 1) * 0.07, function()
			Audio.play("cloth", 0.9 + 0.08 * i)
			banners[i] = banner(CFrame.new(ally.ground + v3(0, 9, 2.4)), 2.9, 5.6, 2)
		end)
	end

	-- She tears the sword out and holds it up, and that is what they have waited for. The camera steps back to see its tip
	Moves.till(stage, 1.06)
	local view = workspace.CurrentCamera.CFrame
	scene:look("front", view * v3(0, -1, 2.4), view * v3(0, 2, -12), 54, 0.36, STYLE.Quad)
	Moves.till(stage, 1.16)
	Audio.play("dawn.call")
	for i, ally in order do
		if ally == unit then continue end
		task.delay((i - 2) * 0.05, function()
			scene:cheer(ally)
			task.wait(0.34)
			if not ally.fallen then Effects.burst(Moves.arm(ally).Position + up, "star", stage.color, 1, 0.26) end
		end)
	end
	stage.land()

	-- And then she points to where they will go, and all of them stand under their banners behind her. The camera goes nearer
	Moves.till(stage, 1.46)
	view = workspace.CurrentCamera.CFrame
	scene:look("front", view * v3(0, 0, -1.2), view * v3(-0.5, 0.2, -14), 47, 0.44, STYLE.Quad)
	for _, cloth in banners do Effects.untilCut(cloth) end
	Audio.play("blade.swing", 0.9)
	Moves.till(stage, 1.94)
	scene:cameraBack()
	unit.actor:rest(0.25)
end

---- Heaven's Dawn

local TALL, DEEP = 34, 8 -- how tall the sword of heaven is, and how much of it goes into the ground, in studs
local STEEL, COOL = Color3.fromRGB(222, 255, 235), Color3.fromRGB(206, 226, 255) -- what takes the violet of the night out of its blade, and the light in it
local BEFORE, BEHIND = v3(-3.4, 0, 17), v3(0, 0, -4.5) -- where she raises hers, and where that one comes down, seen from the enemies

-- It looks like hers, and hangs with its tip down. Returns a table: sword; put(place, height, turn, lean), which hangs it up over a place
-- with its tip so many studs above it, turned and leant to its side by some degrees; hang(seconds, style, place, height, turn, lean),
-- which lets it slide on from there; burn(seconds), which fills it with light that fades; and leave(), which lets it go as soon as the
-- camera cuts.
local function heaven(stage)
	local sword = stage.unit.actor.model.Weapon:Clone()
	for _, child in sword:GetChildren() do
		if child:IsA("SurfaceAppearance") then child.Color, child.EmissiveTint, child.EmissiveStrength = STEEL, COOL, 1 else child:Destroy() end
	end
	sword.Size *= TALL / sword.Size.Y
	sword.Anchored, sword.CastShadow = true, false
	local edge = Outline(sword)
	local ink, clear = edge.OutlineColor, edge.OutlineTransparency
	edge.FillColor, edge.FillTransparency = COOL, 0.8
	edge.OutlineColor = HOT -- its edge shines as long as it is night
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Brightness, lamp.Range = stage.color, 0.8, 34
	lamp.Parent = Instance.new("Attachment")
	lamp.Parent.Position = up * (TALL / 2 - DEEP - 4) -- above the ground, once it stands there
	lamp.Parent.Parent = sword
	local sliding
	local function at(place, height, turn, lean)
		return CFrame.new(place + up * height) * CFrame.Angles(0, 0, math.rad(lean or 0)) * CFrame.new(0, TALL / 2, 0) * CFrame.Angles(math.pi, math.rad(turn or 0), 0)
	end
	local heavens = { sword = sword }
	function heavens.put(...)
		if sliding then sliding:Cancel() end
		sword.CFrame = at(...)
		if not sword.Parent then sword.Parent = Effects.makePart(CFrame.new(), Vector3.one, 8) end
	end
	function heavens.hang(seconds, style, ...) sliding = Effects.tween(sword, seconds, { CFrame = at(...) }, style) end
	function heavens.burn(seconds)
		edge.FillColor, edge.FillTransparency = HOT, 0.4
		edge.OutlineColor, edge.OutlineTransparency = ink, 1 -- in all that light it would be nothing but a drawing of a sword
		Effects.tween(edge, seconds, { FillTransparency = 0.7, OutlineTransparency = clear }, STYLE.Sine, Enum.EasingDirection.In)
	end
	function heavens.leave() -- it still stands there when the next turn begins, and then it rises and turns into dust
		CameraRig.atCut(function()
			local function fade(thing, goal) Effects.tween(thing, 0.5, goal, STYLE.Quad, Enum.EasingDirection.In, 0.25) end
			fade(sword, { Transparency = 1, CFrame = sword.CFrame + up * 4 })
			fade(edge, { FillTransparency = 1, OutlineTransparency = 1 })
			fade(lamp, { Brightness = 0 })
			for i = 0, 3 do task.delay(0.3 + 0.08 * i, Effects.burst, sword.Position + up * (i * 6 - 6), "sparkle", stage.color, 9, 0.8) end
			Effects.expire(sword.Parent, 1.2)
		end)
	end
	return heavens
end

-- Light that shoots up from the ground along the sword of heaven, higher than one can see, and gets thin again.
local function column(place, color, wide, seconds)
	local holder = Effects.makePart(CFrame.new(place), Vector3.one, seconds + 0.1)
	local low, top, beams = Instance.new("Attachment"), Instance.new("Attachment"), {}
	low.Parent, top.Parent = holder, holder
	for i, layer in { { 2.8, color, 0.25, 0.5 }, { 1.4, color:Lerp(HOT, 0.6), 0, 0.5 }, { 0.42, HOT, 0.1, 0.3, true } } do
		local beam = newBeam(holder, layer[2], layer[3], layer[4], { Attachment0 = low, Attachment1 = top, FaceCamera = true, ZOffset = i * 0.1 - 1.5 })
		if layer[5] then beam.Texture = "" end -- its heart has a clear edge
		beams[beam] = layer[1]
	end
	local sparks = Effects.emitter("glow", color, 0.7) -- they shoot up in it
	sparks.EmissionDirection, sparks.SpreadAngle, sparks.Drag = Enum.NormalId.Top, Vector2.new(3, 3), 0.4
	sparks.Speed, sparks.Lifetime, sparks.Rate, sparks.Enabled = NumberRange.new(34, 70), NumberRange.new(0.3, 0.7), 60, true
	sparks.Parent = holder
	holder.Size = v3(wide * 0.8, 1, wide * 0.4)
	sparks:Emit(16)
	task.delay(seconds * 0.6, function() sparks.Enabled = false end)
	task.spawn(Effects.animate, seconds, function(t)
		local time = t * seconds
		top.Position = up * (6 + 150 * math.min(1, time / 0.16) ^ 1.5)
		local thick = wide * (1 + 0.6 * math.max(0, 1 - time / 0.16)) * math.min(1, (1 - t) / 0.6) ^ 1.6
		for beam, share in beams do beam.Width0, beam.Width1 = thick * share * 1.3, thick * share end
	end)
end

-- Beams of the sun that fan out far behind a place, as the camera sees it now, and turn slowly against one another. With the next cut
-- they are gone.
local function sunbeams(place, color)
	local away = ((place - workspace.CurrentCamera.CFrame.Position) * v3(1, 0, 1)).Unit
	local base = CFrame.fromMatrix(place + away * 95 - up * 4, away:Cross(up), up)
	for way = -1, 1, 2 do
		local holder = Effects.makePart(base, Vector3.one, 6)
		Effects.untilCut(holder)
		for i = 1, 5 do
			local angle = math.rad((i - 3) * 34 + way * 8 + i * 37 % 11)
			local out = v3(math.sin(angle), math.cos(angle), 0)
			local ends = {}
			for k, far in { 8, 230 } do
				ends[k] = Instance.new("Attachment")
				ends[k].CFrame = CFrame.fromMatrix(out * far, out, v3(out.Y, -out.X, 0))
				ends[k].Parent = holder
			end
			local wide = 0.12 + 0.05 * (i * 2 % 3)
			newBeam(holder, color, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.5, 0.75), NumberSequenceKeypoint.new(1, 1) }), 0.5,
				{ Attachment0 = ends[1], Attachment1 = ends[2], Width0 = 8 * wide, Width1 = 230 * wide, FaceCamera = false, Segments = 4 })
		end
		task.spawn(Effects.animate, 5, function(t) holder.CFrame = base * CFrame.Angles(0, 0, way * math.rad(4 - 22 * t)) end)
	end
end

-- Golden dust that rises from the ground all around a place, until the camera cuts.
local function embers(stage, ground)
	local place = Effects.makePart(CFrame.new(ground + up), v3(44, 1, 26), 6)
	Effects.untilCut(place)
	for kind, rate in { sparkle = 34, glow = 22 } do
		local dust = Effects.emitter(kind, stage.color, 0.3)
		dust.EmissionDirection, dust.SpreadAngle, dust.Speed = Enum.NormalId.Top, Vector2.new(14, 14), NumberRange.new(4, 11)
		dust.Lifetime, dust.Drag, dust.Acceleration = NumberRange.new(0.8, 1.7), 0.6, up * 3
		dust.Rate, dust.Enabled = rate, true
		dust.Parent = place
		dust:Emit(rate // 2)
	end
end

-- How it falls, as those see it who it is meant for: one lies on the floor behind their shoulders, and it comes down out of the sky at
-- them, slanting and larger and larger. All of it stays in the picture, from the grip to the point: nobody would know it for a sword if
-- one looked along its blade.
local FALLS = 0.34 -- seconds
local function fall(stage, heavens, ground, circle)
	stage.scene:hide(stage.unit, true) -- all that follows is about the sword alone, also how the last of them fall
	local from, to = ground + v3(-8.5, 15, 21), ground + v3(-4.7, 1, 6.2) -- the way of its point
	stage.scene:pan("front", { ground + v3(-4, 1.3, -8.5), ground + v3(-3.9, 13.4, 11.5), 70 }, { ground + v3(-4, 1.2, -9.3), ground + v3(-3.9, 13, 10.7), 70 }, FALLS, STYLE.Linear)
	ScreenFx.mood({ TintColor = Color3.fromRGB(232, 240, 255), Brightness = -0.02, Contrast = 0.16, Saturation = 0.1 }, 0) -- nothing but the sword is bright
	Effects.light(ground + v3(-4, 14, -2), COOL, 4, 60, 0.6)
	for _, foe in stage.foes do -- its gold grows on the heads and shoulders that it comes down to
		if foe.fallen then continue end
		local lamp = Instance.new("SpotLight")
		lamp.Color, lamp.Range, lamp.Angle, lamp.Face, lamp.Brightness = stage.color, 16, 70, Enum.NormalId.Front, 0
		local place = stage.scene:chest(foe) + v3(0, 8, -5)
		lamp.Parent = Effects.makePart(CFrame.lookAt(place, stage.scene:chest(foe) + up), Vector3.one, FALLS + 0.1)
		local outline = foe.actor.outline
		local dark = outline:GetAttribute("Dark") or outline.OutlineColor
		outline:SetAttribute("Dark", dark) -- the blow gives it back
		foe.rim, foe.lined = nil, os.clock() + FALLS + 0.1
		Effects.veil(outline, stage.color, 0.8, FALLS)
		task.spawn(Effects.animate, FALLS, function(t)
			local grown = math.clamp((t - 0.15) / 0.7, 0, 1)
			lamp.Brightness, outline.OutlineColor = 9 * grown, dark:Lerp(stage.color, grown)
		end)
	end
	heavens.put(from, 0, 7, 14)
	circle.Position = heavens.sword.CFrame * v3(0, -TALL / 2, 0)
	heavens.hang(FALLS, STYLE.Linear, to, 0, 2, 14) -- the nearer it is, the faster it grows
	local way = CFrame.lookAt(from, to)
	for i = 1, 14 do -- lines of light that it leaves behind itself
		local angle = i * 2.4
		local spot = way * v3(math.cos(angle) * (5 + i % 4 * 2), math.sin(angle) * (5 + i % 4 * 2), -4 - i * 0.382 % 1 * 34)
		task.delay(0.02 + 0.01 * i, Strokes.slit, function() return Strokes.along(spot, way.LookVector) end, stage.color, 16, 0.2, 0.2)
	end
	Audio.play("dawn.fall")
	for side = -1, 1, 2 do -- the air parts before its point
		local out = v3(side, 3, 0).Unit
		Strokes.slit(function() return Strokes.along(heavens.sword.CFrame * v3(0, TALL / 2 + 1, 0) + out * 5, out) end, stage.color, 10, 0.3, FALLS, { hang = 0.9, shoots = 0.2, plain = true })
	end
	task.wait(FALLS)
end

-- It strikes, and the ground breaks. And then light shoots up along it, and the sun comes up behind it.
local function judge(stage, ground, heavens, circle)
	local foes, place = stage.foes, ground + BEHIND
	circle:Destroy()
	heavens.put(place, -DEEP)
	local view = { ground + v3(10.4, 2.3, 19), ground + v3(-0.6, 9.6, 0), 66 }
	ImpactFrames.play(stage, place + up, { pattern = "drop", struck = foes, things = { [heavens.sword] = "light" }, view = view })
	stage.scene:pan("behind", view, { ground + v3(11.6, 2.6, 21.4), ground + v3(-0.5, 10.4, 0), 66 }, 0.9, STYLE.Quint)
	ScreenFx.mood(stage.dusk and { TintColor = HOT, Brightness = 0.03, Contrast = 0.08, Saturation = 0.1 } or nil, 0)
	heavens.burn(0.9)
	column(place, stage.color, 9, 0.75)
	if stage.dusk then task.delay(0.1, FilmKit.sunrise, stage, 0.32) end
	sunbeams(place, stage.color)
	embers(stage, ground)
	Strokes.crack(place, "Gem", stage.color, 23, 4)
	Effects.shockwave(ground + up * 0.3, stage.color, 60, 0.8)
	Effects.dustRing(place, 15, 1.1, 14, Color3.fromRGB(255, 226, 178))
	Effects.light(ground + up * 6, stage.color, 4, 40, 0.9)
	for i = 1, 10 do -- pieces of the ground
		local angle = i * 2.4
		local out = v3(math.cos(angle), 0, math.sin(angle) * 0.6)
		Strokes.toss("Bit", "Gem", stage.color, 0.4 + 0.16 * (i % 3), place + out * 3, ground + out * (12 + i % 3 * 3), 0.6 + 0.05 * (i % 4), { arc = 6 + i % 3 * 3, spin = 2, lean = 40 })
	end
	Audio.play("dawn.crash")
	FilmKit.shake(2.4)
	stage.land()
end

function Astra.ultimate(stage)
	local scene, foes = stage.scene, stage.foes
	local ground = FilmKit.middle(foes)
	local place = ground + BEHIND
	FilmKit.opening(stage, nil, { flash = HOT })

	-- She raises her sword to the sky, and light falls on her
	local heavens = heaven(stage)
	heavens.put(place, 76)
	local stand = CFrame.new(ground + BEFORE)
	FilmKit.sweep(stage, function() -- a star flies past, and behind it she is somewhere else
		FilmKit.place(stage, stand, "rise")
		scene:pan("front", { stand * v3(-2.8, 2.2, -7.2), stand * v3(0.3, 4.4, 0), 48 }, { stand * v3(-2.1, 2.1, -6.4), stand * v3(0.3, 5.7, 0), 55 }, 0.44, STYLE.Quad)
	end)
	Audio.play("dawn.sky")
	Effects.pillar(stand * v3(0, 0, 3), stage.color, 7, 50, 0.5)
	task.wait(0.34)

	-- Another one slides out of the sky, with its tip first
	scene:pan("behind", { stand * v3(4.6, 2.5, 7.6), ground + v3(-0.8, 12, 0), 68 }, { stand * v3(3.7, 2.4, 7), ground + v3(-0.6, 15.5, 0), 73 }, 0.7, STYLE.Sine)
	Audio.play("dawn.sword")
	local circle = Effects.sigil(place + up * 40, stage.color, 40, 0.9)
	heavens.hang(0.4, STYLE.Quint, place, 9)
	Effects.pillar(place, stage.color, 13, 60, 0.5)
	task.delay(0.2, FilmKit.brace, foes)
	task.wait(0.42)
	stage.unit.actor:play("command", true) -- hers falls first, and that one obeys
	task.wait(0.16)

	fall(stage, heavens, ground, circle)
	judge(stage, ground, heavens, circle)
	task.wait(0.7)

	-- She turns her back on them, in the light of the new day. One last star falls from the sword of heaven, right into her hand
	FilmKit.down(foes)
	task.delay(0.4, function() -- they stay down as long as one sees them behind her
		for _, foe in foes do
			if not foe.fallen then foe.actor:stop(0.6) end
		end
	end)
	local spot = CFrame.new(ground + v3(2.8, 0, 15)) * CFrame.Angles(0, math.pi, 0)
	FilmKit.place(stage, spot, "dawn")
	scene:pan("front", { spot * v3(3.2, 2.7, -8.8), spot * v3(1, 4.6, 0), 52 }, { spot * v3(2.3, 3.5, -7), spot * v3(1.1, 4.9, 0), 46 }, 1.2, STYLE.Quad) -- with the sun behind her: from before her it would bleach her face
	heavens.leave()
	sunbeams(place, stage.color)
	embers(stage, ground)
	Audio.play("dawn.light")
	local hand = stage.unit.actor.model.LeftHand
	Strokes.toss("Star", "Light", stage.color, 0.3, place + v3(0.8, 13, 1), function() return hand.Position + up * 0.4 end, 0.5, { spin = 1.5, tail = stage.color, wide = 0.6, wait = 0.42 })
	task.wait(1.2)
end

---- The same with the films off, right after a cut-in. ready: what she does behind it

Astra.quick = { ready = {} }

function Astra.quick.ready.ultimate(stage) stage.unit.actor:play("rise", true) end

function Astra.quick.ultimate(stage)
	local scene, unit, foes = stage.scene, stage.unit, stage.foes
	local ground = FilmKit.middle(foes)
	local place = ground + BEHIND
	local heavens = heaven(stage)
	heavens.put(place, 76)
	local stand = CFrame.new(ground + BEFORE)
	FilmKit.place(stage, stand, "rise")
	unit.actor:skip(0.3)
	scene:pan("behind", { stand * v3(4.6, 2.5, 7.6), ground + v3(-0.8, 13, 0), 70 }, { stand * v3(3.9, 2.4, 7.2), ground + v3(-0.6, 15.5, 0), 73 }, 0.6, STYLE.Sine)
	Audio.play("dawn.sky")
	Audio.play("dawn.sword")
	local circle = Effects.sigil(place + up * 40, stage.color, 40, 0.7)
	Effects.pillar(place, stage.color, 13, 60, 0.4)
	heavens.hang(0.34, STYLE.Quint, place, 9)
	FilmKit.brace(foes)
	task.wait(0.28)
	unit.actor:play("command", true)
	task.wait(0.16)
	fall(stage, heavens, ground, circle)
	judge(stage, ground, heavens, circle)
	heavens.leave()
	if stage.last then return end
	task.wait(0.6)
	scene:outro(function() -- its last picture stays until the next one, and there she is back in line
		scene:hide(unit, false)
		scene:put(unit, unit.home)
		unit.actor:rest(0)
	end, function() end)
end

return Astra
