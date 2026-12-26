-- Shows one hero big on the star stage, in the part of the screen that a menu leaves free. Dragging there turns them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Colors = require(ReplicatedStorage.Shared.Data.Colors)
local CameraRig = require(script.Parent.CameraRig)
local CharacterModels = require(script.Parent.CharacterModels)
local Effects = require(script.Parent.Effects)
local HeroStage = require(script.Parent.HeroStage)
local ScreenFx = require(script.Parent.ScreenFx)
local UIKit = require(script.Parent.UIKit)

local HeroShowcase = {}
HeroShowcase.__index = HeroShowcase

local new, v3 = UIKit.new, Vector3.new
local PLACE = v3(0, 3000, 13000) -- far from everything
local FOV = 44
local LOW, HIGH = -0.5, 7 -- studs above the floor at the lower and upper edge of the free part
local ABOVE = 1.3 -- how far the camera looks down on them
local TURN = 14 -- degrees that heroes stand turned towards the middle of the screen
local DEGREES = 0.45 -- they turn for each pixel dragged

-- area is the free part: something see-through behind everything else in the menu.
function HeroShowcase.new(area)
	local self = setmetatable({ area = area, heroes = {}, folder = new("Folder", { Name = "HeroShowcase" }, workspace) }, HeroShowcase)
	self.stage = HeroStage.new(PLACE, self.folder)
	ScreenFx.flash(UIKit.INK, 0.5) -- covers the jump from the island to the stage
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

-- Brings a hero onto the stage. Someone the player hasn't met is only a shadow.
function HeroShowcase:show(id, met)
	if self.hero and self.hero.id == id then return end
	local first = self.hero == nil
	if not first then self.hero.model.Parent = nil end
	local hero = self.heroes[id] or CharacterModels.create(id)
	self.heroes[id], self.hero = hero, hero
	hero:rest(0)
	self:_turn(TURN)
	hero.model.Parent = self.folder
	hero:start()

	local colors = Colors(hero.def)
	self.stage:light(colors, not first and 0.5 or nil)
	if met then
		hero:play("victory")
	else
		hero.outline.FillColor, hero.outline.FillTransparency, hero.outline.OutlineColor = UIKit.INK, 0.05, colors.color
	end
	Effects.sigil(PLACE + v3(0, 0.12, 0), colors.color, 9, 0.7)
	Effects.burst(PLACE + v3(0, 2.6, 0), "sparkle", colors.color, 22, 0.9)
	Effects.burst(PLACE + v3(0, 1, 0), "glow", colors.color, 16, 1.2)
	CameraRig.pan({ self.from:Lerp(self.at, first and 0.3 or 0.1), self.at, FOV }, { self.from, self.at, FOV }, first and 1.3 or 0.8, Enum.EasingStyle.Quint)
end

function HeroShowcase:destroy()
	for _, hero in self.heroes do hero.model:Destroy() end
	self.folder:Destroy()
	ScreenFx.flash(UIKit.INK, 0.4, 0.8)
	CameraRig.release()
end

return HeroShowcase
