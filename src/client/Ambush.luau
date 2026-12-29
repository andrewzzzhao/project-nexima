-- How a battle begins on the island: the enemy that the player has run into comes at them with raised claws, and the hero they walk
-- around as is faster. Nobody carries a weapon there, so theirs is born out of light on the way.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Data = ReplicatedStorage.Shared.Data
local Characters = require(Data.Characters)
local Colors = require(Data.Colors)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local CharacterModels = require(script.Parent.CharacterModels)
local Effects = require(script.Parent.Effects)
local ScreenFx = require(script.Parent.ScreenFx)
local Strokes = require(script.Parent.Strokes)
local World = require(script.Parent.World)

local Ambush = {}

local up, v3 = Vector3.yAxis, Vector3.new
local FLAT = v3(1, 0, 1)
local DUST, FROST = Color3.fromRGB(214, 204, 240), Color3.fromRGB(190, 228, 255)
local NEAR = 16 -- studs: an enemy further away than that isn't the one
local LEAP, HIGH = 3, 0.8 -- studs that they leap forwards, and how high
local RUSH, TURN = 3.4, 0.12 -- studs that the enemy gets towards them, and how many seconds it takes to turn round to them
local LEAD = 0.42 -- seconds until the blow. A bow has to be drawn first, which takes longer
local BORN, WHOLE = 0.3, 0.14 -- so many seconds before the blow their weapon begins to grow out of the fist, and is there
local STOP = 0.07 -- seconds that everything stands still when it lands
local THROWN, FAR = 0.15, 3 -- after that one sees the enemy fly for so many seconds before the star opens, and how many studs they get
local OUT = v3(0, -400, 0) -- where the weapon is until it is born, seen from the hand

-- The arc of a blade that comes from somewhere (0 is the right, 90 above) and goes through the enemy to some studs behind them.
local function arc(roll)
	return function(hero, chest, color)
		local reach = (chest - hero.spot.Position).Magnitude + 1.6
		local function shoulder() return CFrame.lookAt(hero.spot.Position + up * 4.3, chest) end
		Strokes.arc(shoulder, hero.def.element, color, reach, { roll = roll, from = -92, to = 30, dish = 0.3, seconds = 0.18 })
	end
end

-- How they strike. away: how many studs from the enemy they land. strike: the second of their act that is the blow, if that isn't
-- its hit. draw: the light of it, which begins some seconds before the blow (early). cut: how the line that a blade leaves lies.
local BLOWS = {
	Kai = { away = 5.4, draw = arc(82), cut = -62 },
	Astra = { away = 6.6, draw = arc(68), cut = -48 },
	Tolly = { away = 5.8, draw = arc(90) },
	Sable = { away = 5.2, strike = 0.11, draw = arc(172), cut = -8 },
	Juno = { away = 6.4, draw = function(hero, chest, color)
		local way = (chest - hero.spot.Position) * FLAT
		Strokes.lance(function() return CFrame.lookAlong(hero.model.Weapon.Tip.WorldPosition, way) end, "Thrust", color, 6, 0.3)
		task.wait(0.05)
		Effects.lightning(chest, chest + way.Unit * 9 - up * 2, color, 0.35)
	end },
	Bram = { away = 4.4, draw = function(hero, chest)
		local way = hero.spot.LookVector
		Strokes.stand("Flake", "Gem", CFrame.lookAt(chest - way * 1.4, workspace.CurrentCamera.CFrame.Position), FROST, 3.4, 0.5, { turn = 50, thick = 1.6, shine = 0.6 })
	end },
	Mira = { away = 6, early = 0.15, draw = function(hero, chest, color)
		local way = hero.spot.LookVector
		Strokes.plunge("Star", "Gem", color, 2.8, chest - way * 3 + up * 9, chest + up, 0.15, { to = chest + way * 5 + up * 5, high = 1.4, seconds = 0.45 })
	end },
	Orion = { away = 6.6, early = 0.14, draw = function(hero, chest, color) Effects.meteor(chest - hero.spot.LookVector * 3 + up * 10, chest, color, 1.8, 0.14) end },
	Celeste = { away = 6.2, early = 0.1, draw = function(hero, chest, color)
		Audio.play("bow.shoot")
		Effects.arrow(hero.archer:release().Position, chest, color, 0.1, 1.2)
	end },
}

-- Keeps the weapon of a hero out of the picture, because nobody may change how it looks (see CharacterModels), and lets a line of
-- light grow out of the fist instead. Returns hide(), for every frame, and grow(seconds).
local function conjure(hero, color)
	local weapon = hero.model.Weapon
	local weld = weapon:FindFirstChildOfClass("Weld")
	local base, tip, lies = weapon.Base.Position, weapon.Tip.Position, weld.C0
	local function hide(on)
		if weld.C0.Position.Magnitude < OUT.Magnitude / 2 then lies = weld.C0 end -- how it would lie in the hand now
		weld.C0 = on and lies + OUT or lies
	end
	local function blade()
		local place = weld.Part0.CFrame * lies * weld.C1:Inverse()
		return Strokes.along(place * base:Lerp(tip, 0.55), place:VectorToWorldSpace(tip - base))
	end
	return hide, function(seconds)
		Strokes.slit(blade, color, (tip - base).Magnitude * 1.25, 0.8, seconds, { hang = 0.7 })
	end
end

-- Shows it. Returns nil if there is nobody to strike, or else where the enemy is now (at), who they are (id), and a function
-- that clears it all away as soon as the screen is covered (clear).
function Ambush.play(id)
	local body = Players.LocalPlayer.Character
	local from = body and body:GetPivot().Position
	local enemy = from and World.nearest(from, NEAR)
	if not enemy then return nil end

	local def, blow = Characters[id], BLOWS[id] or BLOWS.Kai
	local color, home = Colors(def).color, enemy.spot
	local ground = home.Position
	local way = (ground - from) * FLAT
	way = way.Magnitude > 0.5 and way.Unit or (home.LookVector * -FLAT).Unit
	local hero = CharacterModels.create(id)
	local name = hero.acts.basic and "basic" or "shot"
	local act = hero.acts[name]
	local strike = blow.strike or act.hit
	local lead = act.aim and strike or LEAD
	local meet = ground - way * RUSH -- where the enemy is struck
	local spot = CFrame.lookAlong(meet - way * blow.away, way)
	local start = spot - way * LEAP

	-- The camera stays on the side where it was, and swings down next to them. From behind the enemy it is a cut
	local middle = (meet + spot.Position) / 2 + up * 4
	local right = way:Cross(up)
	local view = workspace.CurrentCamera.CFrame.Position - middle
	local side = view:Dot(right) < 0 and -1 or 1
	CameraRig.take()
	CameraRig.look(middle + right * side * 12 - way * 4.2 - up * 1.2, middle, 54, view:Dot(way) < 0 and lead * 0.8 or nil, Enum.EasingStyle.Quint)

	-- They leap in the pose from which they strike
	hero.silent = true -- the light of their usual blow is made for the battlefield
	hero:place(start)
	hero.model.Parent = workspace
	hero:start()
	hero:play(name, true, true)
	if strike > lead then hero:skip(strike - lead) end
	local early = strike < lead and lead - strike -- a blow that is over so soon waits in its first pose, as soon as they have taken it
	World.showBody(false)
	Effects.burst(start * v3(0, 0.3, 1), "puff", DUST, 6, 0.5)
	Audio.play("battle.leap")
	local hide, grow = conjure(hero, color)
	local armed, thrown = hero.archer ~= nil, nil -- when the enemy began to fly
	if armed then Audio.play("bow.draw") end
	-- Its last claw is up when it is struck
	local acts = enemy.kind.acts
	local rush = acts.glide and "glide" or "charge"
	local run = math.min(lead, acts[rush].to)
	local seen = CFrame.lookAlong(ground, -way)
	task.delay(lead - run, function()
		enemy:play(rush, true)
		enemy:skip(acts[rush].to - run)
	end)
	local began = os.clock()
	local moving = RunService.PreRender:Connect(function()
		local now = os.clock()
		if early and next(hero.acting.pose) then
			hero:stop(early)
			early = nil
		end
		local t = math.min(1, (now - began) / (lead * 0.93))
		hero:place(start:Lerp(spot, t) + up * HIGH * 4 * t * (1 - t))
		if not armed then hide(true) end
		if thrown then
			enemy:place(seen - way * (RUSH - FAR * TweenService:GetValue(math.min(1, (now - thrown) / 0.34), Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)))
		else
			local share = math.clamp((now - began - lead + run) / run, 0, 1)
			enemy:place(home:Lerp(seen, math.min(1, (now - began) / TURN)) - way * RUSH * share * share * (1.5 - 0.5 * share))
		end
		enemy:update(now)
	end)
	if not armed then
		task.delay(lead - BORN, grow, BORN - WHOLE + 0.08)
		task.delay(lead - BORN, Audio.play, "battle.arm")
		task.delay(lead - WHOLE, function()
			armed = true
			hide(false)
			hero:flash(0.5)
			Effects.burst(hero.model.Weapon.Tip.WorldPosition, "star", color, 1, 0.3)
		end)
	end

	local high = up * enemy.model:GetExtentsSize().Y * 0.55
	local function chest() return enemy.spot.Position + high end
	local hit = meet + high
	task.delay(lead - (blow.early or 0.05), blow.draw, hero, hit, color)
	task.wait(lead)
	Audio.play("battle.strike")
	Audio.play("hit." .. def.element)
	ScreenFx.impact()
	Effects.hit(hit, def.element, 1.3, Colors(def), nil, nil, hero.spot.Position + up * 3)
	if blow.cut then
		local viewer = (workspace.CurrentCamera.CFrame.Position - hit).Unit
		local line = CFrame.fromAxisAngle(viewer, math.rad(side > 0 and blow.cut or 180 - blow.cut)) * -viewer:Cross(up).Unit
		Strokes.slit(function() return CFrame.fromMatrix(chest() + viewer * 2, line, viewer:Cross(line), viewer) end, color, 11, 0.9, 0.4, { hang = 0.3, grow = 0.3 })
	end
	Effects.struck(enemy.outline, color)
	enemy:play("reel")
	enemy:skip(0.04)
	hero:stop(STOP)
	enemy:stop(STOP)
	CameraRig.shake, CameraRig.kick = 0.9, 0.8
	task.wait(STOP)
	thrown = os.clock()
	for i = 1, 3 do task.delay(i * 0.05, function() Effects.burst(enemy.spot.Position + up * 0.3, "puff", DUST, 4, 0.55, -2) end) end
	task.wait(THROWN)
	return { at = chest(), id = enemy.id, clear = function()
		moving:Disconnect()
		hero.model:Destroy()
		enemy:place(home)
		enemy:relax(0.05)
		World.showBody(true)
	end }
end

return Ambush
