-- How basics, skills and specials look. Ultimates have their own scenes in Ultimates.
--
-- stage = { scene, unit, main, targets, element, slot, color, land }
-- land() shows the numbers and must be called exactly once, at the moment the move connects.
local Audio = require(script.Parent.Audio)
local Effects = require(script.Parent.Effects)
local ScreenFx = require(script.Parent.ScreenFx)

local Moves = {}

local up = Vector3.yAxis
local DUST = Color3.fromRGB(214, 204, 240)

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

-- Dashes across the field to the target, strikes and goes back.
function Moves.melee(stage, clip, strength)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	scene:arrive(unit)
	local isHero = unit.side == "ally"
	local way = main.ground - unit.spot.Position
	local direction = way.Unit
	local spot = CFrame.lookAlong(main.ground - direction * (isHero and 4.2 or 5.4), direction) -- enemies are bigger
	local height = isHero and 3.2 or 3.4
	local seconds = 0.2 + way.Magnitude * 0.005

	scene:setActive(nil)
	unit.actor:run(true)
	Effects.burst(unit.spot * Vector3.new(0, 0.6, 1), "puff", DUST, 5, 0.55)
	-- The view stays for the first steps and then cuts to the target. After a flourish it cuts at once, because it looks
	-- into the hero's face then.
	local function follow() scene:cameraStrike(unit, main, #stage.targets > 1) end
	if isHero and strength > 1 then follow() else task.delay(seconds * 0.42, follow) end
	if strength > 1 or not isHero then
		for i = 1, 3 do -- an echo of the hero in the second half of the way
			task.delay(seconds * (0.38 + i * 0.14), Effects.afterimage, unit.actor.model, stage.color, 0.16 + i * 0.05)
		end
	end
	scene:move(unit, spot, seconds, 0, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	unit.actor:run(false)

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
	if not unit.fallen then
		if isHero then unit.actor:play("back") else unit.actor:rest(0.36) end
		scene:move(unit, unit.home, 0.44, 2.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut) -- one leap back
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
