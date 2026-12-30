-- What moves are made of. HeroMoves explains stage. Films have a kit of their own: FilmKit.
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local Effects = require(script.Parent.Effects)
local FilmKit = require(script.Parent.FilmKit)
local ScreenFx = require(script.Parent.ScreenFx)
local Strides = require(script.Parent.Strides)
local Strokes = require(script.Parent.Strokes)

local Moves = {}

local up = Vector3.yAxis
local AIR = 0.8 -- the share of a leap that they are in the air
local FLINCH = 0.03 -- seconds
local LAST = 48 -- the field of view of what one sees after the last blow
local ENEMIES, WINNER = { 16.2, 28 }, 9.4 -- how far the enemies are from the camera in it (at least and at most), and the winner
local DUST = Color3.fromRGB(214, 204, 240)
local GOWN = 7 -- studs from a giant to the front of her gown

-- Where the feet of a hero push off, brake or land
local function dust(unit, count) Effects.burst(unit.spot.Position + up * 0.2, "puff", DUST, count, 0.42) end

-- Places around the target, for cameras and for whoever comes to it. Returns place(x, y, z), with z towards the team's side and
-- x to one side: 1 (right) or -1. If none is given, that is the outer one, where nobody stands in the way. Returns it, too.
function Moves.around(stage, side)
	local ground = stage.main.ground
	side = side or ground.X < stage.scene.CENTER.X - 1 and -1 or 1
	return function(x, y, z) return ground + Vector3.new(x * side, y, z) end, side
end

-- For enemies: the ground on which they find the one they go for. A giant stands behind the others, and they only get to the front
-- of her gown. That is where she is hit then.
function Moves.victim(stage)
	local main = stage.main
	if not main.form then return main.ground end
	local ground = main.ground - Vector3.zAxis * GOWN
	main.wound = ground + up * 4.6
	return ground
end

-- For enemies, too: BattleScene:cameraClash, for giants from further away.
function Moves.clash(stage, from, to, seconds)
	local function far(view) return { view[1] * 1.6 + Vector3.new(0, 1, -GOWN), view[2] + Vector3.new(0, 3.4, -GOWN), view[3] + 5 } end
	if stage.main.form then from, to = far(from), far(to) end
	stage.scene:cameraClash(stage.main, from, to, seconds, Enum.EasingStyle.Quint)
end

-- The quick flourish before a skill: a glance at the hero, a glint on the weapon and speed lines.
function Moves.flourish(stage)
	local scene, unit = stage.scene, stage.unit
	scene:arrive(unit)
	scene:cameraFace(unit.id)
	scene:alone(unit)
	Effects.sigil(unit.spot.Position + up * 0.15, stage.color, 9, 0.5)
	Effects.burst(unit.actor.model.Weapon.Tip.WorldPosition, "star", stage.color, 1, 0.3)
	Effects.burst(unit.spot * Vector3.new(0, 1, 2), "sparkle", stage.color, 12)
	ScreenFx.speedLines(stage.color, 0.3)
	Audio.play("flourish")
	task.wait(0.42)
end

-- Back into line, for whatever a hero does for the team. The cut that comes next hides the step. Returns on which side of them
-- more of the others are: 1 (right) or -1. From there the camera looks past the others at them.
function Moves.join(stage)
	stage.unit.front = nil
	stage.scene:put(stage.unit, stage.unit.home)
	return stage.unit.ground.X < stage.scene.CENTER.X and 1 or -1
end

-- The hero from the front while they play an act. The view drifts from one place to another, both { from, at, fov } and seen from
-- the hero. Returns a function that turns such places into those of the world.
function Moves.show(stage, act, from, to, seconds)
	local scene, unit = stage.scene, stage.unit
	scene:arrive(unit)
	scene:setActive(nil)
	local spot = unit.spot
	scene:pan("front", { spot * from[1], spot * from[2], from[3] }, { spot * to[1], spot * to[2], to[3] }, seconds, Enum.EasingStyle.Quad)
	scene:alone(unit)
	unit.actor:play(act, true)
	stage.began = os.clock()
	return function(x, y, z) return spot * Vector3.new(x, y, z) end
end

-- How a skill begins: the same, with its name.
function Moves.present(stage, ...)
	ScreenFx.nameplate(stage.unit.def, stage.name, 0.38)
	Audio.play("flourish")
	return Moves.show(stage, ...)
end

-- The target from below, for something that falls on them in so many seconds: the camera looks up to it first and comes down with
-- it. Returns the side of them that is free: 1 (right) or -1.
function Moves.below(stage, seconds)
	local place, outer = Moves.around(stage)
	stage.scene:pan("behind", { place(2.4, 2, 15), place(-1.6, 12, 0), 52 }, { place(2, 2.2, 14.2), place(-2.4, 5.9, 0), 48 }, seconds, Enum.EasingStyle.Quad)
	return outer
end

-- What goes from the hero to somebody else of the team: the camera begins at the hero and is with the other one after some
-- seconds. From then on those are the largest, and the hero stands behind them, at the edge. Returns on which side of them the
-- camera is: 1 (right) or -1.
function Moves.gift(stage, other, seconds)
	local scene, a, b = stage.scene, stage.unit.ground, other.ground
	local way = a.X == b.X and (a.X < scene.CENTER.X and 1 or -1) or math.sign(b.X - a.X)
	if a.X ~= b.X then scene:look("front", a + Vector3.new(1.4 * way, 3.6, -10.6), a + Vector3.new(3 * way, 2.7, 0), 50) end
	local from, at, view = Vector3.new(3.4 * way, 3.6, -8.8), Vector3.new(-1.2 * way, 3.3, 0.4), 47
	if other.form then from, at, view = Vector3.new(5 * way, 2.8, -13), Vector3.new(-1.5 * way, 10, 9), 62 end -- a giant is far behind her lantern
	scene:look("front", b + from, b + at, view, a.X ~= b.X and seconds or nil, Enum.EasingStyle.Sine)
	return way
end

-- Their weapon. A giant's lantern stands in her place in the line, and what the others get goes to it.
function Moves.arm(unit) return unit.form and unit.actor.lantern or unit.actor.model.Weapon end

-- What they take something with: the hand without the weapon. Returns on which side of them it is, too: 1 (right) or -1.
function Moves.hand(unit)
	if unit.form then return Moves.arm(unit), 1 end
	local left = unit.actor.acts.catch.left
	return unit.actor.model[left and "LeftHand" or "RightHand"], left and -1 or 1
end

-- Something comes down to them: they look up and hold out that hand.
function Moves.gaze(unit)
	local _, side = Moves.hand(unit)
	if not unit.fallen then unit.actor:play(side < 0 and "gaze" or "gazeRight") end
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
-- instead of this cut. With { from, at, fov } the camera runs behind the hero, seen from where they will stand, with x to the
-- outer side of the target.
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
		CameraRig.follow(unit.actor.model.PrimaryPart, 60)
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

-- A light blow, before the one that counts. shove and motion are those of Moves.blow.
function Moves.tap(stage, target, shove, motion)
	target = target or stage.main
	target.shove, target.motion = shove, motion
	Audio.play("hit.soft")
	Effects.hit(stage.scene:chest(target), stage.element, 0.5, stage, nil, target.side == "ally", stage.unit.spot.Position + up * 3)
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
	stage.scene:freeze({}, { stage.unit, stage.main })
	task.wait(seconds)
	stage.scene:freeze(nil)
	if stage.last then Moves.linger(stage) end
end

-- What still burns, freezes or crackles around those who go down
local REMAINS = {
	Fire = { "flame", 1 }, Ice = { "puff", 1.1 }, Lightning = { "bolt", 0.9 }, Light = { "glow", 1.6 }, Void = { "wisp", 1.2 }, -- and how large
}
local SIZES = { 1.5, 0.35, 1.05, 0.55, 0.8 }

-- The large ones are behind them, and only small ones beside their feet.
local function smoulder(stage, seconds)
	local kind, size = table.unpack(REMAINS[stage.element])
	local color = stage.element == "Ice" and stage.color:Lerp(Color3.new(1, 1, 1), 0.6) or stage.element == "Void" and stage.deep or stage.color
	local began, i = os.clock(), 0
	while os.clock() < began + seconds do
		for _, foe in stage.foes do
			i += 1
			local large = SIZES[i % #SIZES + 1]
			local side = (i * 0.618 % 1 * 2 - 1) * (foe.wide * 0.5 + 1.2 - large * 0.5)
			Effects.burst(foe.spot.Position + Vector3.new(side, 0.4 + large * 0.9, large > 0.6 and -2 or 1.4), kind, color, 1, large * size, large > 0.6 and -3 * large or 0)
		end
		task.wait(0.09)
	end
end

-- After the blow that ends a battle: a black-and-white blink, and time nearly stands still. Then one sees the enemies fall, and at
-- last the hero, who has turned away from them already and stands at the left, large, with a weapon that slowly sinks. In the rest
-- of the picture what is left of the enemies turns into light.
function Moves.linger(stage)
	local scene, unit = stage.scene, stage.unit
	stage.parted = os.clock() + FilmKit.HANGS
	Audio.duck(0.1, 0.3)
	if not stage.drawn then -- or this blow has been great enough already
		ScreenFx.impact()
		Audio.play("battle.last")
	end
	if unit.form then unit.actor:stay() end
	scene:slow(FilmKit.SLOW, FilmKit.HANGS)
	task.wait(FilmKit.HANGS)
	if unit.form then return unit.actor:rest(1.2) end -- a giant lowers what she holds. Her moves show her behind those who fall
	if not (scene.reign and scene.reign.doomed) then -- the end of a guardian is a film of its own (see GuardianScenes)
		task.spawn(smoulder, stage, 2)
		FilmKit.downfall(stage)
	end

	-- half: how much the camera sees to each side, for every stud that something is away from it
	local size, first, last = workspace.CurrentCamera.ViewportSize, math.huge, -math.huge
	local half = math.tan(math.rad(LAST / 2)) * size.X / size.Y
	local bulk = 1 -- a guardian needs more room
	for _, foe in stage.foes do first, last, bulk = math.min(first, foe.ground.X), math.max(last, foe.ground.X), math.max(bulk, foe.bulk) end
	local far = math.clamp((last - first + 4.4 * bulk) / 1.15 / half, ENEMIES[1] * bulk, ENEMIES[2] * bulk)
	local eye = Vector3.new((first + last) / 2 - 0.36 * far * half, scene.CENTER.Y + 2.6, stage.main.ground.Z + far)
	local spot = CFrame.lookAlong(eye + Vector3.new(-0.53 * WINNER * half, -2.6, -WINNER), Vector3.new(0.85, 0, 0.53))
	local at = eye + Vector3.new(0, 1.3, -15)

	unit.front = nil
	FilmKit.place(stage, spot, "finish")
	unit.actor:flash(0.7)
	scene:pan("behind", { eye + Vector3.new(0.4, 0.2, 1.1), at + Vector3.new(0.4, 0, 0), LAST }, { eye, at, LAST }, 1.8, Enum.EasingStyle.Quad)
	scene:alone(unit)
	dust(unit, 5)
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

-- Another way home, for heroes whose face one should see once more: they leap out of the picture, and the next one shows from the
-- front how they come down in their place. act: what they do there, from the air on. from and to are { from, at, fov }, seen from
-- their place, and the view drifts from one to the other. rest: how long one looks at them. air: how long one sees them leave before
-- that. Set stage.encore before the blow.
function Moves.land(stage, act, from, to, rest, air)
	local scene, unit = stage.scene, stage.unit
	if unit.fallen then return end
	if stage.last then return unit.actor:stay() end
	unit.actor:play("back")
	task.wait(0.07)
	if unit.fallen then return end
	dust(unit, 5)
	task.spawn(scene.move, scene, unit, unit.home, 0.56, 3, leap, nil, AIR)
	task.wait(air or 0.14)
	if unit.fallen then return end
	unit.front = nil
	unit.actor:play(act, true, true)
	FilmKit.settle(function() scene:put(unit, unit.home) end)
	local home = unit.home
	scene:pan("front", { home * from[1], home * from[2], from[3] }, { home * to[1], home * to[2], to[3] }, rest, Enum.EasingStyle.Quad)
	task.wait(rest)
end

-- A hero leaps back into line, and the camera goes with them. act: how they do it, if not in the usual way. cut: the camera is there
-- before they pull back, for those who leap off in a pose that isn't the one they stand in. A number: so many seconds after they have
-- left the ground, when they are already high up. near: the picture shows them large on their way instead of the whole field.
function Moves.home(stage, act, cut, near)
	local scene, unit = stage.scene, stage.unit
	if unit.fallen then return end
	if stage.last then return unit.actor:stay() end -- no enemy is left: they stay where they are
	local function wide() scene:cameraWide(0.9, nil, nil, nil, near and unit) end
	unit.actor:play(act or "back", false, cut == true)
	if cut == true then wide() end
	task.wait(0.07) -- one still sees how they pull back
	if unit.fallen then return end
	if not cut then wide() elseif cut ~= true then task.delay(cut, wide) end
	dust(unit, 5)
	Moves.leap(stage, unit.home)
	dust(unit, 8)
end

return Moves
