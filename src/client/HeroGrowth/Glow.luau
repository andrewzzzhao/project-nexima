-- What one sees on the stage when a hero has got stronger: a ring of light climbs from the floor over their head, after a great step
-- their weapon burns, and a new piece lights up where it is worn. Whatever is bright stays behind and beside them, so that one can
-- see their face all the time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Colors = require(Data.Colors)
local Gear = require(Data.Gear)
local Images = require(Data.Images)
local Client = script.Parent.Parent
local Effects = require(Client.Effects)
local UIKit = require(Client.UIKit)

local Glow = {}

local GOLD = UIKit.GOLD
local v3 = Vector3.new
local TILT = CFrame.Angles(math.rad(-104), 0, 0) -- lying, but its front is a little lower: at the height of the camera one would see only a line
local CLIMB, TOP = 0.35, 5.6 -- seconds that a ring needs, and how many studs above the floor it ends
local AGAIN = 0.6 -- seconds until a hero is glad about the next level, for those who are pressed quickly
local BEHIND = -3 -- see Effects.burst
local WORN = { Crown = 5.9, Cloak = 4.7, Charm = 3.8 } -- how many studs above the floor they wear it
local FINE = 4 -- stars from which on they are glad about a piece
-- What a weapon burns with: a kind of Effects.burst, its size, and how much of it there is
local FIRES = { Fire = { "flame", 0.3, 34 }, Ice = { "shard", 0.26, 26 }, Lightning = { "bolt", 0.34, 14 }, Light = { "sparkle", 0.42, 44 }, Void = { "sparkle", 0.42, 44 } }

local function ring(ground, color, wide, wait)
	local part, labels = Effects.picture(CFrame.new(ground + v3(0, 0.2, 0)) * TILT, wide, Images.ring, color, 4, wait + CLIMB + 0.25)
	local lamp = UIKit.new("PointLight", { Color = color, Brightness = 0, Range = 8 }, part)
	Effects.tween(part, CLIMB, { CFrame = CFrame.new(ground + v3(0, TOP, 0)) * TILT, Size = v3(wide * 0.7, wide * 0.7, 0.05) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, wait)
	Effects.tween(lamp, 0.1, { Brightness = 1.2 }, nil, nil, wait) -- more would bleach hands and sleeves
	Effects.tween(lamp, 0.2, { Brightness = 0 }, nil, nil, wait + CLIMB)
	for _, label in labels do
		label.ImageTransparency = 1
		Effects.tween(label, 0.05, { ImageTransparency = 0 }, nil, nil, wait)
		Effects.tween(label, 0.2, { ImageTransparency = 1 }, nil, nil, wait + CLIMB)
	end
	for i = 0, 2 do
		task.delay(wait + CLIMB * (0.2 + 0.3 * i), Effects.burst, ground + v3(0, 0.8 + 1.9 * i, 0), "sparkle", color, 5, 0.4, BEHIND)
	end
end

local ready = 0
local function beGlad(hero)
	if os.clock() < ready then return end
	ready = os.clock() + AGAIN
	hero:play("boost")
end

-- One more level.
function Glow.step(showcase)
	local ground = showcase.stage.position
	ring(ground, GOLD, 4.4, 0)
	Effects.shockwave(ground + v3(0, 0.1, 0), GOLD, 5, 0.4)
	beGlad(showcase.hero)
end

-- They put on a piece.
function Glow.wear(showcase, piece)
	local ground, hero, color = showcase.stage.position, showcase.hero, Gear.colors[piece.Rarity]
	local weapon = piece.Slot == "Blade" and hero.model:FindFirstChild("Weapon")
	local place = weapon and weapon:GetPivot().Position or ground + v3(0, WORN[piece.Slot] or 4, 0)
	Effects.burst(place, "sparkle", color, 8 + 3 * piece.Rarity, 0.5, BEHIND)
	Effects.shockwave(ground + v3(0, 0.1, 0), color, 3 + piece.Rarity, 0.4)
	if piece.Rarity >= FINE then beGlad(hero) end
end

-- Ten at once, or a tenth one: three rings, light behind them, and fire all along their weapon while they hold it up.
function Glow.great(showcase)
	local ground, hero = showcase.stage.position, showcase.hero
	local color = Colors(hero.def).color
	for i, tint in { GOLD, color, GOLD } do ring(ground, tint, 4.1 + 0.4 * i, (i - 1) * 0.13) end
	Effects.sigil(ground + v3(0, 0.12, 0), GOLD, 9, 1)
	Effects.shockwave(ground + v3(0, 0.1, 0), color, 11, 0.7)
	Effects.pillar(ground + v3(0, 0, 4), GOLD, 5.5, 13, 1.2, 0.3)
	showcase.stage:pulse()
	hero:play("victory")
	hero:flash(1.4)
	local weapon, fire = hero.model:FindFirstChild("Weapon"), FIRES[hero.def.element]
	task.delay(0.3, function()
		if showcase.hero ~= hero or not weapon:IsDescendantOf(workspace) then return end
		task.delay(1.1, Effects.burn(weapon, fire[1], color, fire[2], fire[3], 0, -1))
	end)
end

return Glow
