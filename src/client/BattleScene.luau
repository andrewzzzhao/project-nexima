-- The 3D side of a battle: arena, units, camera and reactions. Exists only on this player's screen.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Data = ReplicatedStorage.Shared.Data
local Colors = require(Data.Colors)
local Enemies = require(Data.Enemies)
local Images = require(Data.Images)
local Arena = require(script.Parent.Arena)
local CameraRig = require(script.Parent.CameraRig)
local CharacterModels = require(script.Parent.CharacterModels)
local Effects = require(script.Parent.Effects)
local EnemyActors = require(script.Parent.EnemyActors)
local Nocturne = require(script.Parent.Nocturne)

local BattleScene = {}
BattleScene.__index = BattleScene

local CENTER = Vector3.new(0, 1500, 4000) -- far from the island
local ALLY_Z, ENEMY_Z = 11, -10
local FRONT_Z = -2 -- where the hero whose turn it is stands
local SPACING = 6
local BEHIND = 12 -- how far behind the line a giant hovers
local FORMS = { Nocturne = Nocturne } -- the bodies of the forms heroes can turn into. So far they are all giants
local FLAT = CFrame.Angles(math.pi / 2, 0, 0)

BattleScene.CENTER = CENTER

-- { ClockTime, GeographicLatitude }. "behind" lights the enemies and the heroes' backs, "front" lights the heroes' faces.
local SUNS = { behind = { 9.75, 55 }, front = { 14.5, -10 } }

function BattleScene.new(teamIds, enemyIds)
	local self = setmetatable({ units = {} }, BattleScene)
	self.folder = Instance.new("Folder")
	self.folder.Name = "BattleScene"
	Arena.build(CENTER).Parent = self.folder

	local function add(side, index, count, actor, def)
		local x = (index - (count + 1) / 2) * SPACING
		local home = CFrame.new(CENTER + Vector3.new(x, 0, side == "ally" and ALLY_Z or ENEMY_Z))
		if side == "enemy" then home *= CFrame.Angles(0, math.pi, 0) end
		local unit = {
			id = side .. index, side = side, actor = actor, def = def, own = actor, -- actor changes in another form
			home = home, spot = home, ground = home.Position,
			height = side == "ally" and 6 or actor.model:GetExtentsSize().Y,
		}
		actor:place(home)
		actor.model.Parent = self.folder
		self.units[unit.id] = unit
	end
	for i, id in teamIds do
		local hero = CharacterModels.create(id)
		add("ally", i, #teamIds, hero, hero.def)
	end
	for i, id in enemyIds do add("enemy", i, #enemyIds, EnemyActors.create(id), Enemies[id]) end
	self.folder.Parent = workspace
	for _, unit in self.units do unit.actor:start() end

	self.targetRing = self:_marker(7, Images.ring, Color3.fromRGB(255, 80, 90))
	self.turnRing = self:_marker(6.5, Images.sigil, Color3.new(1, 1, 1))

	self.oldSun = { Lighting.ClockTime, Lighting.GeographicLatitude }
	CameraRig.take()
	self:look("behind", CENTER + Vector3.new(26, 16, 34), CENTER + Vector3.new(0, 3, 0), 60)
	self.connection = RunService.PreRender:Connect(function() self:_update() end)
	return self
end

function BattleScene:_marker(size, image, color)
	local part, labels = Effects.picture(CFrame.new(CENTER) * FLAT, size, image, color, 1.6)
	part.Parent = self.folder
	return { part = part, labels = labels }
end

-- Markers follow their unit. Without one they wait below the island.
local function putMarker(marker, unit, color)
	marker.unit = unit
	if color then
		for _, label in marker.labels do label.ImageColor3 = color end
	end
end

function BattleScene:_update()
	if self.frozen then return end
	local now = os.clock()
	for _, unit in self.units do unit.actor:update(now) end
	for _, marker in { self.targetRing, self.turnRing } do
		marker.part.CFrame = CFrame.new(marker.unit and marker.unit.spot.Position + Vector3.new(0, 0.12, 0) or CENTER - Vector3.new(0, 50, 0)) * FLAT
		for _, label in marker.labels do label.Rotation = now * 25 % 360 end
	end
end

---- Camera

-- Like CameraRig.look, with the sun in place first. Changing the sun makes shadows jump, so that always goes with a cut.
function BattleScene:look(sun, from, at, fov, seconds, style)
	if self.sun ~= sun then
		self.sun = sun
		Lighting.ClockTime, Lighting.GeographicLatitude = SUNS[sun][1], SUNS[sun][2]
		seconds = nil
	end
	CameraRig.look(from, at, fov, seconds, style)
end

-- A cut to one view that then drifts to another, for scenes. from and to are { from, at, fov }.
function BattleScene:pan(sun, from, to, seconds, style)
	self:look(sun, from[1], from[2], from[3])
	self:look(sun, to[1], to[2], to[3], seconds, style or Enum.EasingStyle.Sine)
end

-- The hero whose turn it is steps up to the middle, and the camera looks over their shoulder.
function BattleScene:stepUp(unitId)
	local unit = self.units[unitId]
	if unit.form then -- giants stay where they are: the camera comes closer from behind them until the enemies are easy to pick
		local more = unit.actor.grown - 1
		self:sendHome()
		self:pan("behind",
			{ CENTER + Vector3.new(30 + 20 * more, 10, 62 + 26 * more), CENTER + Vector3.new(0, 14 + 14 * more, 14), 54 },
			{ CENTER + Vector3.new(38 + 42 * more, 9.5, 38.5 + 30 * more), CENTER + Vector3.new(-1.1, 16.6 + 7 * more, 10.6), 57 }, 1.3, Enum.EasingStyle.Cubic)
		return
	end
	local front = CFrame.new(CENTER + Vector3.new((unit.ground.X - CENTER.X) * 0.25 - 1.5, 0, FRONT_Z))
	unit.front = front
	self:sendHome(unit)
	if (unit.spot.Position - front.Position).Magnitude > 0.5 then
		task.spawn(function()
			self:put(unit, front * CFrame.new(0, 0, 3)) -- hidden by the cut; from further back they would fill the lens
			unit.actor:run(true)
			self:move(unit, front, 0.42)
			unit.actor:run(false)
		end)
	end
	-- The camera stays in front of the other heroes, so nobody blocks the view
	local at = CENTER + Vector3.new(0.8, 3.2, ENEMY_Z)
	self:pan("behind", { front.Position + Vector3.new(5.4, 5.2, 7.8), at, 62 }, { front.Position + Vector3.new(3.8, 4.8, 7.4), at, 57 }, 0.8, Enum.EasingStyle.Quint)
end

-- Ends the run to the front early, for moves that start before the hero got there.
function BattleScene:arrive(unit)
	if not unit.front then return end
	unit.actor:run(false)
	self:put(unit, unit.front)
	unit.front = nil
end

-- How much bigger than usual the giant on the field is, or nil without one. Cameras step back for it, so that it fits in.
function BattleScene:_giant()
	for _, unit in self.units do
		if unit.form and not unit.fallen then return unit.actor.grown - 1 end
	end
	return nil
end

-- The start of a battle: the camera passes the enemies, who raise their arms one after another.
function BattleScene:cameraIntro()
	self:pan("behind", { CENTER + Vector3.new(-10, 1.8, 1), CENTER + Vector3.new(-3, 5, ENEMY_Z), 54 }, { CENTER + Vector3.new(9, 2.4, 2), CENTER + Vector3.new(1.5, 4.6, ENEMY_Z), 50 }, 1.2)
	for _, unit in self.units do
		if unit.side == "enemy" then task.delay(tonumber(string.match(unit.id, "%d+")) * 0.15, unit.actor.play, unit.actor, "taunt") end
	end
end

-- Both sides, seen from the right.
function BattleScene:cameraWide(seconds)
	local more = self:_giant()
	if more then
		self:look("behind", CENTER + Vector3.new(41 + 50 * more, 25 + 17 * more, 6), CENTER + Vector3.new(0, 14.9 + 12 * more, 5.5), 56, seconds or 1)
	else
		self:look("behind", CENTER + Vector3.new(22, 9, 15), CENTER + Vector3.new(-2, 2.4, -1.5), 54, seconds or 1)
	end
end

-- Close to the unit that is about to be hit. wide leaves room for its neighbours.
-- The camera stands on the outer side of the line, so nobody next to the target blocks the view.
function BattleScene:cameraStrike(unit, main, wide)
	local far = wide and 1.45 or 1
	local ground = main.ground
	local outer = ground.X < CENTER.X - 1 and -1 or 1
	if unit.side == "ally" then -- over the hero's shoulder
		self:pan("behind",
			{ ground + Vector3.new(8.8 * far * outer, 3.2, 9.4 * far), ground + Vector3.new(-0.6 * outer, 3.3, 1), 56 },
			{ ground + Vector3.new(7.4 * far * outer, 3.8, 8.6 * far), ground + Vector3.new(-0.3 * outer, 3.3, 1), 50 }, 1.3, Enum.EasingStyle.Quint)
	else -- from the side, because enemies are big
		self:pan("front",
			{ ground + Vector3.new(12.5 * far * outer, 4.6, -4.5 * far), ground + Vector3.new(0, 3.2, -2.2), 56 },
			{ ground + Vector3.new(11 * far * outer, 4.2, -5.2 * far), ground + Vector3.new(0, 3.2, -2.2), 50 }, 1.3, Enum.EasingStyle.Quint)
	end
end

function BattleScene:cameraAllies()
	local more = self:_giant()
	if more then
		self:pan("front",
			{ CENTER + Vector3.new(12, 3.4, -3.5), CENTER + Vector3.new(-0.5, 10 + 14 * more, 22), 68 },
			{ CENTER + Vector3.new(8, 2.2, -4.5), CENTER + Vector3.new(-0.5, 10.5 + 14 * more, 23), 66 }, 2.5)
		return
	end
	self:pan("front", { CENTER + Vector3.new(6.5, 5, -5), CENTER + Vector3.new(0, 3.2, ALLY_Z), 56 }, { CENTER + Vector3.new(3.5, 4.4, -3.5), CENTER + Vector3.new(0, 3.2, ALLY_Z), 52 }, 2.5)
end

-- The enemies who are left, looking down on the player.
function BattleScene:cameraEnemies()
	self:pan("behind", { CENTER + Vector3.new(7, 1.6, 9), CENTER + Vector3.new(0, 6.2, ENEMY_Z), 58 }, { CENTER + Vector3.new(4.5, 1.3, 5), CENTER + Vector3.new(0, 6.4, ENEMY_Z), 54 }, 6)
end

-- A quick look at the hero's face.
function BattleScene:cameraFace(unitId)
	local spot = self.units[unitId].spot
	local face = spot * Vector3.new(0, 5, 0)
	self:pan("front", { spot * Vector3.new(-3.2, 4.4, -5.4), face, 46 }, { spot * Vector3.new(-2.2, 4.7, -4.2), face, 38 }, 0.5, Enum.EasingStyle.Quint)
end

---- Units

function BattleScene:headPosition(unitId)
	local unit = self.units[unitId]
	return unit.ground + Vector3.new(0, unit.height + 0.7, 0)
end

function BattleScene:chest(unit)
	return unit.spot.Position + Vector3.new(0, unit.height * 0.55, 0)
end

function BattleScene:setTarget(unitId)
	putMarker(self.targetRing, unitId and self.units[unitId])
end

function BattleScene:setActive(unitId)
	local unit = unitId and self.units[unitId]
	putMarker(self.turnRing, unit, unit and Colors(unit.def).color)
end

function BattleScene:_place(unit, spot)
	unit.spot = spot
	unit.actor:place(spot)
end

-- Puts a unit somewhere at once.
function BattleScene:put(unit, spot)
	unit.moving = nil
	self:_place(unit, spot)
	if unit.actor.trail then unit.actor.trail:Clear() end -- or it would stretch from the old place to the new one
end

-- Moves a unit and waits until it arrives, unless another move takes over. arc is how high it jumps on the way.
function BattleScene:move(unit, goal, seconds, arc, style, direction)
	local start, began = unit.spot, os.clock()
	local token = {}
	unit.moving = token
	while unit.moving == token do
		local t = math.min(1, (os.clock() - began) / seconds)
		local eased = TweenService:GetValue(t, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
		self:_place(unit, start:Lerp(goal, eased) + Vector3.new(0, math.sin(math.pi * t) * (arc or 0), 0))
		if t >= 1 or not unit.actor.model.Parent then break end
		RunService.PreRender:Wait()
	end
end

function BattleScene:flash(unit, color)
	local outline = unit.actor.outline
	outline.FillColor, outline.FillTransparency = color, 0.45
	TweenService:Create(outline, TweenInfo.new(0.35), { FillTransparency = 1 }):Play()
end

-- Being hit: a flash, a flinch and a short shove backwards.
function BattleScene:react(unit, color)
	self:flash(unit, color)
	if unit.fallen then return end
	unit.actor:play("hurt")
	task.spawn(function()
		self:move(unit, unit.home * CFrame.new(0, 0, 0.9), 0.08)
		self:move(unit, unit.home, 0.4, 0, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	end)
end

-- Stops everyone in their pose, with the units in a list flinching from a blow. nil lets them go on.
function BattleScene:freeze(struck)
	self.frozen = struck ~= nil
	for _, unit in struck or {} do
		unit.actor:play("hurt")
		unit.actor:update(os.clock() + 0.07) -- bent back the furthest
	end
end

-- Gives a hero the body of a form (an entry in their def.forms), or their own again with nil.
function BattleScene:setForm(unit, form)
	if unit.form == form then return end
	local old = unit.actor
	unit.form, unit.def = form, form or unit.own.def
	if form then
		Effects.show(old.model, false)
		unit.actor = FORMS[form.id].create(CFrame.new(CENTER + Vector3.new((unit.ground.X - CENTER.X) * 0.4, 0, ALLY_Z + BEHIND)))
		unit.actor.model.Parent = self.folder
		unit.actor:start()
	else
		Effects.show(old.model, false, 0.5)
		task.delay(0.5, old.model.Destroy, old.model)
		unit.actor = unit.own
		unit.actor:rest()
		Effects.show(unit.actor.model, true, 0.4)
		Effects.burst(self:chest(unit), "sparkle", Colors(unit.def).color, 24)
	end
	self:put(unit, unit.home)
end

-- Hides a hero's teammates during their ultimate, so nobody stands in the shot.
function BattleScene:solo(unit)
	for _, other in self.units do
		if other.side == "ally" and not other.fallen then
			self:put(other, other.home)
			Effects.show(other.actor.model, unit == nil or other == unit)
		end
	end
end

function BattleScene:fall(unitId)
	local unit = self.units[unitId]
	if unit.fallen then return end
	unit.fallen = true
	local colors = Colors(unit.def)
	local chest = self:chest(unit)
	Effects.burst(chest, "puff", colors.deep, 7, 0.7)
	Effects.burst(chest, "sparkle", colors.color, 40, 1.2)
	Effects.burst(chest, "glow", colors.color, 30)
	Effects.show(unit.actor.model, false, 0.35)
end

function BattleScene:revive(unitId)
	local unit = self.units[unitId]
	unit.fallen = false
	unit.actor:rest()
	self:put(unit, unit.home)
	Effects.show(unit.actor.model, true, 0.5)
end

-- Everyone who left their place walks back to it, except the unit given.
function BattleScene:sendHome(except)
	for _, unit in self.units do
		if unit ~= except and not unit.fallen and (unit.spot.Position - unit.ground).Magnitude > 0.5 then
			task.spawn(self.move, self, unit, unit.home, 0.3)
		end
	end
end

function BattleScene:destroy()
	self.connection:Disconnect()
	Lighting.ClockTime, Lighting.GeographicLatitude = self.oldSun[1], self.oldSun[2]
	self.folder:Destroy()
	CameraRig.release()
end

return BattleScene
