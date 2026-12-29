-- Shows one hero big on the star stage, in the part of the screen that a menu leaves free. Dragging there turns them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Acts = require(Data.Acts)
local Colors = require(Data.Colors)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local CharacterModels = require(script.Parent.CharacterModels)
local Effects = require(script.Parent.Effects)
local HeroStage = require(script.Parent.HeroStage)
local UIKit = require(script.Parent.UIKit)
local World = require(script.Parent.World)

local HeroShowcase = {}
HeroShowcase.__index = HeroShowcase

local new, v3 = UIKit.new, Vector3.new
local PLACE = v3(0, 3000, 13000) -- far from everything
local FOV = 44
local LOW, HIGH = -0.5, 7 -- studs above the floor at the lower and upper edge of the free part
local ABOVE = 1.3 -- how far the camera looks down on them
local BACK = v3(0, 1, -2.2) -- where the camera waits while they swing their weapon, seen from its place
local TURN = 14 -- degrees that heroes stand turned towards the middle of the screen
local DEGREES = 0.45 -- they turn for each pixel dragged
local DARK = Color3.fromRGB(18, 14, 52) -- how they look while they come and go
local GREET = 0.6 -- seconds until they are there and show what they can do

-- How some of them stand here: all of their weapon is in the picture, and its broad side is towards the camera. pose is as in
-- Data.Acts, without the seconds. roll: degrees that the weapon is turned in the hand. slide: studs that it is pushed through
-- it, so that a staff stands on the ground. greet: what they show when they have come, if a victory would leave the picture
local STANDS = {
	Kai = {
		fidgets = { "ember" }, greet = "boost", roll = -74,
		pose = { right = { 0.46, -0.36, 0.42, 22 }, blade = { 0.56, 0.82, 0.12 } },
	},
	Astra = {
		fidgets = { "hair" }, roll = -43,
		pose = {
			hips = { 0, 0, 0, 0, -1 }, chest = { 0, -3 }, head = { 0, -2 }, right = { -0.28, -0.3, 0.5, 26 }, left = { -0.28, -0.3, 0.5, 26 },
			blade = { 0, -1, 0.02 }, grab = { 1, -0.34 }, leftFoot = { -0.1, 0, 0.1, -12 }, rightFoot = { 0.1, 0, 0.1, 14 },
		},
	},
	Bram = {
		fidgets = { "knock" },
		pose = { left = { 0.42, -0.84, 0.12, 8 }, guard = { -0.1, 0, 1 }, right = { -0.34, -0.12, 0.3, 36, -50 } },
	},
	Mira = {
		fidgets = { "listen", "stars" }, roll = -75, slide = 1.75,
		pose = { right = { 0.36, -0.34, 0.5, 20 }, blade = { 0.1, 1, 0.04 }, grab = { 0 }, left = { 0.16, -0.78, 0.3, 14 } },
	},
	Juno = { slide = 1.5, pose = {} },
	Orion = { greet = "arrive", pose = {} },
	Sable = {
		fidgets = { "edge" }, roll = 86,
		pose = { right = { 0.42, -0.74, 0.2, 14 }, blade = { 0.56, -0.74, 0.36 } },
	},
}

-- Lets a hero stand as STANDS says, and go back to that after everything they do.
local function pose(hero)
	local stand = STANDS[hero.id]
	if not stand then return end
	local idle, stance = hero.acts.idle, table.clone(hero.acts.idle)
	for channel, row in stand.pose do stance[channel] = { { 0, table.unpack(row) } } end
	stance.fidgets = stand.fidgets or stance.fidgets
	Acts.fill(stance, {})

	local acts = table.clone(hero.acts)
	acts.idle = stance
	for _, name in stance.fidgets do
		local act = table.clone(acts[name])
		for channel in stand.pose do
			if not act[channel] then continue end
			local usual, keys = idle[channel] and idle[channel][1] or Acts.still[channel], {}
			for i, key in act[channel] do
				local same = true
				for n = 2, #usual do same = same and key[n] == usual[n] end
				keys[i] = same and Acts.at(stance[channel][1], key[1]) or key
			end
			act[channel] = keys
		end
		acts[name] = act
	end
	hero.acts, hero.acting.stance = acts, stance

	if not hero.grip then return end
	local weapon = hero.model.Weapon
	local way = hero.grip.C1.Rotation:Inverse() * (weapon.Tip.Position - weapon.Base.Position).Unit
	hero.held *= CFrame.fromAxisAngle(way, math.rad(stand.roll or 0)) * CFrame.new(way * -(stand.slide or 0))
end

-- area is the free part: something see-through behind everything else in the menu.
function HeroShowcase.new(area)
	local self = setmetatable({ area = area, heroes = {}, shown = 0, folder = new("Folder", { Name = "HeroShowcase" }, workspace) }, HeroShowcase)
	self.stage = HeroStage.new(PLACE, self.folder)
	World.dusk(true, 0)
	CameraRig.take()
	self:_aim()
	area:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() self:_aim() end)

	local drag = new("UIDragDetector", { ResponseStyle = Enum.UIDragDetectorResponseStyle.CustomOffset, DragStyle = Enum.UIDragDetectorDragStyle.TranslateLine, Selectable = false }, area)
	local last
	drag.DragStart:Connect(function(position) last = position.X end)
	drag.DragContinue:Connect(function(position)
		self:_turn(self.turned + (position.X - last) * DEGREES)
		last = position.X
	end)
	return self
end

-- Puts the camera where a hero fills the height of the free part and stands in the middle of its width.
function HeroShowcase:_aim()
	local area = self.area
	local screen = area:FindFirstAncestorOfClass("ScreenGui")
	local studs = (HIGH - LOW) / math.max(1, area.AbsoluteSize.Y) -- for each pixel, as far away as the hero is
	local off = area.AbsolutePosition + area.AbsoluteSize / 2 - screen.AbsolutePosition - screen.AbsoluteSize / 2
	local distance = screen.AbsoluteSize.Y * studs / 2 / math.tan(math.rad(FOV / 2))
	-- The camera looks along Z, so what is further left on the screen has a higher X
	self.at = PLACE + v3(off.X * studs, (LOW + HIGH) / 2 + off.Y * studs, 0)
	self.from = self.at + v3(0, ABOVE, -distance)
	self.stage:face(self.from)
	CameraRig.look(self.from, self.at, FOV)
end

function HeroShowcase:_turn(degrees)
	self.turned = degrees
	self.hero:place(CFrame.new(PLACE) * CFrame.Angles(0, math.rad(degrees), 0))
end

-- Brings a hero onto the stage: the one before dissolves, and they step out of the dark and show what they can do. Someone
-- the player hasn't met stays a shadow.
function HeroShowcase:show(id, met)
	local before = self.hero
	if before and before.id == id then return end
	self.shown += 1
	local turn = self.shown
	local hero = self.heroes[id]
	if not hero then
		hero = CharacterModels.create(id)
		hero:soften()
		pose(hero)
		Audio.prepare(false, { id })
	end
	Audio.play("ui.hero")
	if before then
		Effects.afterimage(before.model, DARK, 0.24, v3(0, 0, 1.5))
		before.model.Parent = nil
	end
	self.heroes[id], self.hero = hero, hero
	hero:rest(0)
	self:_turn(TURN)
	hero.model.Parent = self.folder
	hero:start()
	hero:play("turn", true, true)

	local colors, outline, stand = Colors(hero.def), hero.outline, STANDS[id]
	hero.edge = hero.edge or outline.OutlineColor
	outline.FillColor, outline.FillTransparency, outline.OutlineColor = DARK, 0, colors.color
	if met then
		UIKit.tween(outline, 0.3, { FillTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.12)
		UIKit.tween(outline, 0.6, { OutlineColor = hero.edge }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.2)
	end
	task.delay(GREET, function()
		if self.shown ~= turn then return end
		if met then hero:play(stand and stand.greet or "victory") else hero:rest(0.5) end
	end)
	self.stage:light(colors, before and 0.4 or nil)
	Effects.sigil(PLACE + v3(0, 0.12, 0), colors.color, 9, 0.7)
	Effects.burst(PLACE + v3(0, 2.4, 2), "sparkle", colors.color, 12, 0.6, -3)
	CameraRig.pan({ self.from + BACK, self.at + v3(0, 0.4, 0), FOV }, { self.from, self.at, FOV }, before and 1.2 or 1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
end

function HeroShowcase:destroy()
	self.shown += 1
	for _, hero in self.heroes do hero.model:Destroy() end
	self.folder:Destroy()
	World.dusk(false, 0)
	CameraRig.release()
end

return HeroShowcase
