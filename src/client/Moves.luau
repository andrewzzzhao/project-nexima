-- What moves are made of. HeroMoves explains stage. Films have a kit of their own: FilmKit.
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local Effects = require(script.Parent.Effects)
local ScreenFx = require(script.Parent.ScreenFx)
local Strides = require(script.Parent.Strides)
local Strokes = require(script.Parent.Strokes)

local Moves = {}

local up = Vector3.yAxis
local AIR = 0.8 -- the share of a leap that they are in the air
local FLINCH = 0.03 -- seconds
local SLOW, LINGER = 0.28, 0.5 -- after the last blow time passes so much slower, for so many seconds
local DUST = Color3.fromRGB(214, 204, 240)

-- Where the feet of a hero push off, brake or land
local function dust(unit, count) Effects.burst(unit.spot.Position + up * 0.2, "puff", DUST, count, 0.42) end

-- Places around the target, for cameras and for whoever comes to it. Returns place(x, y, z), with z towards the team's side and
-- x to one side: 1 (right) or -1. If none is given, that is the outer one, where nobody stands in the way. Returns it, too.
function Moves.around(stage, side)
	local ground = stage.main.ground
	side = side or ground.X < stage.scene.CENTER.X - 1 and -1 or 1
	return function(x, y, z) return ground + Vector3.new(x * side, y, z) end, side
end

-- The quick flourish before a skill: a glance at the hero, a glint on the weapon and speed lines.
function Moves.flourish(stage)
	local scene, unit = stage.scene, stage.unit
	scene:arrive(unit)
	scene:cameraFace(unit.id)
	Effects.sigil(unit.spot.Position + up * 0.15, stage.color, 9, 0.5)
	Effects.burst(unit.actor.model.Weapon.Tip.WorldPosition, "star", stage.color, 1, 0.3)
	Effects.burst(unit.spot * Vector3.new(0, 1, 2), "sparkle", stage.color, 12)
	ScreenFx.speedLines(stage.color, 0.3)
	Audio.play("sparkle", 1.3)
	task.wait(0.42)
end

-- Back into line, for whatever a hero does for the team. The cut that comes next hides the step.
function Moves.join(stage)
	stage.unit.front = nil
	stage.scene:put(stage.unit, stage.unit.home)
end

-- The hero from the front while they play an act. The view drifts from one place to another, both { from, at, fov } and seen from
-- the hero. Returns a function that turns such places into those of the world.
function Moves.show(stage, act, from, to, seconds)
	local scene, unit = stage.scene, stage.unit
	scene:arrive(unit)
	scene:setActive(nil)
	local spot = unit.spot
	scene:pan("front", { spot * from[1], spot * from[2], from[3] }, { spot * to[1], spot * to[2], to[3] }, seconds, Enum.EasingStyle.Quad)
	unit.actor:play(act, true)
	stage.began = os.clock()
	return function(x, y, z) return spot * Vector3.new(x, y, z) end
end

-- How a skill begins: the same, with its name.
function Moves.present(stage, ...)
	ScreenFx.nameplate(stage.unit.def, stage.name, 0.38)
	return Moves.show(stage, ...)
end

-- The target from below, with room above for whatever falls on them. Returns the side of them that is free: 1 (right) or -1.
function Moves.below(stage)
	local place, outer = Moves.around(stage)
	stage.scene:pan("behind", { place(2.4, 2, 15), place(-2.6, 6.6, 0), 50 }, { place(2, 2.3, 14), place(-2.6, 5.8, 0), 46 }, 1.2, Enum.EasingStyle.Quint)
	return outer
end

-- The hero and somebody else of the team from the front, with nobody closer to the edge than a quarter of the picture.
function Moves.pair(stage, other)
	local a, b = stage.unit.ground, other.ground
	local middle, far = (a + b) / 2, math.max(10, 8 + (a - b).Magnitude * 0.62)
	stage.scene:pan("front", { middle + Vector3.new(1.6, 4.8, -far - 1.2), middle + up * 3.5, 50 }, { middle + Vector3.new(0.4, 4.3, -far), middle + up * 3.4, 47 }, 1.4, Enum.EasingStyle.Quad)
end

-- Copies of the hero in their colour that stay behind for a moment, one every few hundredths of a second.
function Moves.echo(stage, count, every)
	local back = (stage.unit.spot.Position - stage.main.ground).Unit * 1.7 -- a step behind the hero
	for i = 1, count do
		task.delay(i * every, Effects.afterimage, stage.unit.actor.model, stage.color, 0.16 + i * 0.04, nil, back)
	end
end

-- Runs up to the target, some studs from it, and begins an act there: lead seconds before they are there, so that the run goes
-- into the blow. The view stays for the first steps and then cuts to the target. view changes that: a function is what happens
-- instead of this cut. With { from, at, fov } the camera follows the hero from behind, seen from where they will stand, with x
-- to the outer side of the target.
function Moves.approach(stage, act, distance, lead, view)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	scene:arrive(unit)
	scene:setActive(nil)
	local way = main.ground - unit.spot.Position
	local far = way.Magnitude - distance
	local seconds = Strides.seconds(far)
	unit.actor:run(far, seconds, act, lead)
	local spot = CFrame.lookAlong(main.ground - way.Unit * distance, way.Unit)
	if type(view) == "function" then
		task.delay(seconds * 0.52, view)
	elseif view then
		local back, outer = unit.spot.Position - spot.Position, Vector3.new(main.ground.X < scene.CENTER.X - 1 and -1 or 1, 1, 1)
		scene:look("behind", spot * (view[1] * outer) + back, spot * (view[2] * outer) + back, view[3])
		CameraRig.follow(unit.actor.model.PrimaryPart)
	else
		task.delay(seconds * 0.52, scene.cameraStrike, scene, main, #stage.targets > 1)
	end
	dust(unit, 5)
	task.delay(seconds, dust, unit, 6)
	task.spawn(scene.move, scene, unit, spot, seconds, 0, Strides.ease)
	task.wait(seconds - lead)
	unit.actor:play(act, true)
	stage.began = os.clock()
end

-- Waits until the act that Moves.approach or Moves.show has begun is so many seconds old. Several waits in a row would each be
-- some hundredths of a second too long.
function Moves.till(stage, seconds)
	local left = stage.began + seconds - os.clock()
	if left > 0 then task.wait(left) end
end

-- A light blow, before the one that counts.
function Moves.tap(stage, target)
	target = target or stage.main
	Audio.play("hit", 1.35, 0.6)
	Effects.hit(stage.scene:chest(target), stage.element, 0.5, stage, nil, target.side == "ally")
	stage.scene:react(target, stage.color)
	CameraRig.kick = math.max(CameraRig.kick, 0.4)
end

-- The line of light that a blade leaves across the target, some studs in front of its middle. tilt is where it goes to in the
-- picture: 0 to the right, 90 up.
function Moves.mark(stage, tilt, length, width, seconds, color)
	local chest, eye = stage.scene:chest(stage.main), workspace.CurrentCamera.CFrame.Position
	local viewer = (eye - chest).Unit
	local way = CFrame.fromAxisAngle(viewer, math.rad(tilt)) * -viewer:Cross(up).Unit
	local place = CFrame.fromMatrix(chest + viewer * 2, way, viewer:Cross(way), viewer)
	Strokes.slit(function() return place end, color or stage.color, length, width, seconds or 0.3, { hang = 0.3, grow = 0.25 })
end

-- The blow that counts. For a blink nobody moves, which gives it its weight: the weapon stops where it is now, and the enemies
-- as soon as they have flinched. shove: how many studs it throws the target back, and motion: what the target does (see
-- BattleScene:react), if that isn't what it usually is.
function Moves.blow(stage, seconds, shove, motion)
	stage.main.shove, stage.main.motion = shove, motion
	if stage.last then seconds += 0.05 end
	stage.lingers = false
	stage.unit.actor:stop(seconds + FLINCH)
	stage.land()
	task.wait(FLINCH)
	stage.scene:freeze({})
	task.wait(seconds)
	stage.scene:freeze(nil)
	if stage.last then Moves.linger(stage) end
end

-- After the blow that ends a battle, time nearly stands still, and the camera comes closer. Waits until it is over.
function Moves.linger(stage)
	stage.unit.actor:stay()
	stage.scene:slow(SLOW, LINGER)
	CameraRig.push(0.16, 1.6)
	task.wait(LINGER)
end

-- How much of a leap is done after a share of the time: as fast at the end as at the start, and the last bit is a slide.
local function leap(x)
	if x < AIR then return x / AIR * 0.93 end
	return 1 - 0.07 * ((1 - x) / (1 - AIR)) ^ 2
end

-- One leap to a place. Comes back when they have landed: what is left is the slide.
function Moves.leap(stage, goal)
	task.spawn(stage.scene.move, stage.scene, stage.unit, goal, 0.56, 3, leap, nil, AIR)
	task.wait(0.56 * AIR)
end

-- A hero leaps back into line, and the camera goes with them.
function Moves.home(stage)
	local scene, unit = stage.scene, stage.unit
	if unit.fallen then return end
	if stage.last then return unit.actor:stay() end -- no enemy is left: they stay where they are
	unit.actor:play("back")
	scene:cameraWide(0.9)
	task.wait(0.07)
	if unit.fallen then return end
	dust(unit, 5)
	Moves.leap(stage, unit.home)
	dust(unit, 8)
end

---- Simple moves with a recorded clip, for heroes who have none of their own

-- Dashes across the field to the target, strikes and goes back.
function Moves.melee(stage, clip)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	scene:arrive(unit)
	scene:setActive(nil)
	local way = main.ground - unit.spot.Position
	local direction, far = way.Unit, way.Magnitude - 4.2
	local seconds = Strides.seconds(far)
	unit.actor:run(far, seconds)
	scene:cameraStrike(main, #stage.targets > 1)
	task.delay(seconds * 0.38, Moves.echo, stage, 3, seconds * 0.14)
	scene:move(unit, CFrame.lookAlong(main.ground - direction * 4.2, direction), seconds, 0, Strides.ease)

	local hit, length = unit.actor:play(clip)
	Audio.play("lunge")
	task.wait(math.max(0, hit - 0.05))
	for _, target in stage.targets do
		local place = CFrame.lookAlong(target.ground + up * 3.2 - direction * 1.6, direction)
		Effects.slash(place * CFrame.Angles(0, 0, math.rad(math.random(-55, -15))), target == main and 11 or 8, stage.color)
	end
	task.wait(0.05)
	stage.land()
	Effects.shockwave(main.ground + up * 0.2, stage.color, 16)
	task.wait(math.min(0.4, length - hit) + 0.08)
	Moves.home(stage)
end

-- Strikes from where they stand.
function Moves.ranged(stage, clip)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	scene:arrive(unit)
	scene:setActive(nil)
	local hit = unit.actor:play(clip)
	task.wait(math.max(0, hit - 0.05))
	local from = unit.actor.model.Weapon.Tip.WorldPosition
	Effects.burst(from, "star", stage.color, 1, 0.35)
	Audio.play("whoosh", 1.4)
	task.delay(0.1, scene.cameraStrike, scene, main, #stage.targets > 1) -- cuts to the target while the shot is in the air
	Effects.meteor(from, scene:chest(main), stage.color, 1.3, 0.28)
	stage.land()
	task.wait(0.4)
end

-- Helps the team: raises the weapon over a magic circle.
function Moves.support(stage, clip)
	local scene, unit = stage.scene, stage.unit
	scene:setActive(nil)
	scene:put(unit, unit.home) -- the cut hides the step back into line
	scene:cameraAllies()
	Effects.sigil(unit.spot.Position + up * 0.15, stage.color, 11, 1)
	local hit = unit.actor:play(clip)
	task.wait(math.min(0.5, hit))
	Effects.light(scene:chest(unit) + up * 3, stage.color, 1.2, 20, 0.6)
	for _, target in stage.targets do
		if target ~= unit then Effects.sigil(target.ground + up * 0.15, stage.color, 8, 0.6) end
	end
	stage.land()
	task.wait(0.6)
end

return Moves
