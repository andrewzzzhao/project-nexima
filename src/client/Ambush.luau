-- How a battle begins on the island: the hero the player walks around as strikes the enemy they have run into.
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
local NEAR = 16 -- studs: an enemy further away than that isn't the one
local REACH = { basic = 4.7, shot = 9 } -- how far from the enemy they stand when they strike, by the act that they do it with
local LEAD = 0.32 -- seconds until the blow. A bow has to be drawn first, which takes longer
local STOP = 0.1

-- Shows it and returns a function that clears it all away, for as soon as the screen is covered. Returns nil if there is
-- nobody to strike.
function Ambush.play(id)
	local body = Players.LocalPlayer.Character
	local from = body and body:GetPivot().Position
	local enemy = from and World.nearest(from, NEAR)
	if not enemy then return nil end

	local def = Characters[id]
	local colors, ground = Colors(def), enemy.spot.Position
	from = v3(from.X, ground.Y, from.Z) -- whoever came jumping stands on the ground for this
	local way = (ground - from) * FLAT
	way = way.Magnitude > 0.5 and way.Unit or (enemy.spot.LookVector * -FLAT).Unit
	local hero = CharacterModels.create(id)
	local name = hero.acts.basic and "basic" or "shot"
	local act = hero.acts[name]
	local lead = act.aim and act.hit or LEAD
	local start, spot = CFrame.lookAlong(from, way), CFrame.lookAlong(ground - way * REACH[name], way)

	-- The camera stays on the side where it was, and comes down next to them. From behind the enemy it is a cut
	local middle = (ground + spot.Position) / 2 + up * 3.3
	local right = way:Cross(up)
	local view = workspace.CurrentCamera.CFrame.Position - middle
	local side = view:Dot(right) < 0 and -1 or 1
	CameraRig.take()
	CameraRig.look(middle + right * side * 8.6 - way * 6.4 - up * 1.1, middle, 52, view:Dot(way) < 0 and lead * 0.9 or nil, Enum.EasingStyle.Quint)

	hero:place(start)
	hero.model.Parent = workspace
	hero:start()
	hero:play(name, true, true)
	hero:skip(act.hit - lead)
	World.showBody(false)
	Effects.burst(start * v3(0, 0.3, 1), "puff", Color3.fromRGB(214, 204, 240), 5, 0.45)
	Audio.play("lunge", 1.1)
	local began = os.clock()
	local moving = RunService.PreRender:Connect(function()
		local now = os.clock()
		hero:place(start:Lerp(spot, TweenService:GetValue(math.min(1, (now - began) / (lead * 0.85)), Enum.EasingStyle.Quad, Enum.EasingDirection.Out)))
		enemy:update(now)
	end)

	local chest = ground + up * enemy.model:GetExtentsSize().Y * 0.55
	if hero.archer then
		task.wait(lead - 0.1)
		Effects.arrow(hero.archer:release().Position, chest, colors.color, 0.1, 1.2)
		task.wait(0.1)
	else
		task.wait(lead)
	end
	Audio.play("hit", 0.9)
	ScreenFx.impact()
	Effects.hit(chest, def.element, 1.3, colors)
	local viewer = (workspace.CurrentCamera.CFrame.Position - chest).Unit
	local line = CFrame.fromAxisAngle(viewer, math.rad(side * -32)) * -viewer:Cross(up).Unit
	Strokes.slit(function() return CFrame.fromMatrix(chest + viewer * 2, line, viewer:Cross(line), viewer) end, colors.color, 13, 1.2, 0.5, { hang = 0.4, grow = 0.3 })
	enemy.outline.FillColor, enemy.outline.FillTransparency = Color3.new(1, 1, 1), 0.2
	Effects.tween(enemy.outline, 0.25, { FillTransparency = 1 })
	enemy:play("stagger")
	hero:stop(STOP)
	enemy:stop(STOP)
	CameraRig.shake, CameraRig.kick = 0.9, 0.8
	task.wait(STOP)
	return function()
		moving:Disconnect()
		hero.model:Destroy()
		enemy:relax(0.05)
		World.showBody(true)
	end
end

return Ambush
