-- What the moves of heroes are made of, and how enemies fight. HeroMoves explains stage. Films have a kit of their own: FilmKit.
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local Effects = require(script.Parent.Effects)
local ScreenFx = require(script.Parent.ScreenFx)
local Strides = require(script.Parent.Strides)

local Moves = {}

local up = Vector3.yAxis
local AIR = 0.8 -- the share of a leap that they are in the air
local DUST = Color3.fromRGB(214, 204, 240)

-- Where the feet of a hero push off, brake or land
local function dust(unit, count)
	if unit.side == "ally" then Effects.burst(unit.spot.Position + up * 0.2, "puff", DUST, count, 0.55) end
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

-- How a skill begins: its name, and the hero from the front while they play an act. The view drifts from one place to another,
-- both { from, at, fov } and seen from the hero. Returns a function that turns such places into those of the world.
function Moves.present(stage, act, from, to, seconds)
	local scene, unit = stage.scene, stage.unit
	scene:arrive(unit)
	scene:setActive(nil)
	ScreenFx.nameplate(unit.def, stage.name, 0.38)
	local spot = unit.spot
	scene:pan("front", { spot * from[1], spot * from[2], from[3] }, { spot * to[1], spot * to[2], to[3] }, seconds, Enum.EasingStyle.Quad)
	unit.actor:play(act, true)
	return function(x, y, z) return spot * Vector3.new(x, y, z) end
end

-- Copies of the hero in their colour that stay behind for a moment, one every few hundredths of a second.
function Moves.echo(stage, count, every)
	for i = 1, count do
		task.delay(i * every, Effects.afterimage, stage.unit.actor.model, stage.color, 0.16 + i * 0.04)
	end
end

-- Runs up to the target, some studs from it, and begins an act there: lead seconds before they are there, so that the run goes
-- into the blow. The view stays for the first steps and then cuts to the target. With chase it follows the hero instead, from
-- behind: { from, at, fov }, seen from where they will stand, with x to the outer side of the target.
function Moves.approach(stage, act, distance, lead, chase)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	scene:arrive(unit)
	scene:setActive(nil)
	local way = main.ground - unit.spot.Position
	local far = way.Magnitude - distance
	local seconds = Strides.seconds(far)
	unit.actor:run(far, seconds, act, lead)
	local spot = CFrame.lookAlong(main.ground - way.Unit * distance, way.Unit)
	if chase then
		local back, outer = unit.spot.Position - spot.Position, Vector3.new(main.ground.X < scene.CENTER.X - 1 and -1 or 1, 1, 1)
		scene:look("behind", spot * (chase[1] * outer) + back, spot * (chase[2] * outer) + back, chase[3])
		CameraRig.follow(unit.actor.model.PrimaryPart)
	else
		task.delay(seconds * 0.52, scene.cameraStrike, scene, unit, main, #stage.targets > 1)
	end
	dust(unit, 8)
	task.delay(seconds, dust, unit, 10)
	task.spawn(scene.move, scene, unit, spot, seconds, 0, Strides.ease)
	task.wait(seconds - lead)
	unit.actor:play(act, true)
end

-- A light blow, before the one that counts.
function Moves.tap(stage, target)
	target = target or stage.main
	Audio.play("hit", 1.35, 0.6)
	Effects.hit(stage.scene:chest(target), stage.element, 0.5, stage)
	stage.scene:react(target, stage.color)
	CameraRig.kick = math.max(CameraRig.kick, 0.4)
end

-- The blow that counts. For a blink nobody moves, which gives it its weight.
function Moves.blow(stage, seconds)
	stage.land()
	task.wait(0.03) -- the enemies flinch first
	stage.unit.actor:stop(seconds)
	stage.scene:freeze({})
	task.wait(seconds)
	stage.scene:freeze(nil)
end

-- How much of a leap is done after a share of the time: as fast at the end as at the start, and the last bit is a slide.
local function leap(x)
	if x < AIR then return x / AIR * 0.93 end
	return 1 - 0.07 * ((1 - x) / (1 - AIR)) ^ 2
end

-- One leap back into line. Comes back when they have landed: what is left is the slide.
local function leapHome(stage)
	dust(stage.unit, 8)
	task.spawn(stage.scene.move, stage.scene, stage.unit, stage.unit.home, 0.56, 3, leap, nil, AIR)
	task.wait(0.56 * AIR)
	dust(stage.unit, 14)
end

-- The same for heroes, who go down first, and the camera goes with them.
function Moves.home(stage)
	local scene, unit = stage.scene, stage.unit
	if unit.fallen then return end
	unit.actor:play("back")
	scene:cameraWide(0.9)
	task.wait(0.07)
	if not unit.fallen then leapHome(stage) end
end

-- Dashes across the field to the target, strikes and goes back.
function Moves.melee(stage, clip, strength)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	scene:arrive(unit)
	local isHero = unit.side == "ally"
	local way, distance = main.ground - unit.spot.Position, isHero and 4.2 or 5.4 -- enemies are bigger
	local direction = way.Unit
	local spot = CFrame.lookAlong(main.ground - direction * distance, direction)
	local height = isHero and 3.2 or 3.4
	local seconds = isHero and Strides.seconds(way.Magnitude - distance) or 0.24 + (way.Magnitude - distance) * 0.013

	scene:setActive(nil)
	unit.actor:run(way.Magnitude - distance, seconds)
	-- The view stays for the first steps and then cuts to the target. After a flourish it cuts at once, because it looks
	-- into the hero's face then.
	local function follow() scene:cameraStrike(unit, main, #stage.targets > 1) end
	if isHero and strength > 1 then follow() else task.delay(seconds * 0.52, follow) end
	if strength > 1 or not isHero then
		for i = 1, 3 do -- an echo of the hero in the second half of the way
			task.delay(seconds * (0.38 + i * 0.14), Effects.afterimage, unit.actor.model, stage.color, 0.16 + i * 0.05)
		end
	end
	scene:move(unit, spot, seconds, 0, Strides.ease)

	local hit, length = unit.actor:play(clip)
	Audio.play(isHero and (strength > 1 and "lunge" or "slash") or "whoosh", isHero and 1 or 0.85)
	task.wait(math.max(0, hit - 0.05))
	for _, target in stage.targets do
		local size = (strength > 1 and 11 or 8) * (target == main and 1 or 0.75)
		local tilt = math.rad(math.random(-20, 20) + (strength > 1 and -35 or 20))
		Effects.slash(CFrame.lookAlong(target.ground + up * height - direction * 1.6, direction) * CFrame.Angles(0, 0, tilt), size, stage.color)
	end
	task.wait(0.05)
	stage.land()
	if strength > 1 then Effects.shockwave(main.ground + up * 0.2, stage.color, 16) end
	task.wait(math.min(0.4, length - hit) + 0.08)
	if unit.fallen then return end
	if isHero then
		Moves.home(stage)
	else
		unit.actor:rest(0.36)
		leapHome(stage)
	end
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
	task.delay(0.1, scene.cameraStrike, scene, unit, main, #stage.targets > 1) -- cuts to the target while the shot is in the air
	Effects.meteor(from, scene:chest(main), stage.color, 1.3, 0.28)
	stage.land()
	task.wait(0.4)
end

-- Helps the team: raises the weapon over a magic circle.
function Moves.support(stage, clip)
	local scene, unit = stage.scene, stage.unit
	scene:setActive(nil)
	if unit.side == "ally" then
		scene:put(unit, unit.home) -- the cut hides the step back into line
		scene:cameraAllies()
	end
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
