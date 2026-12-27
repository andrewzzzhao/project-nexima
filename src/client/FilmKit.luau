--[[
What the big scenes in battle are made of: ultimates and transformations.

stage = { scene, unit, main, targets, foes, allies, name, color, deep, land, ... } (see BattleController)
land() shows the numbers and must be called exactly once, when the move connects.
]]
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local Effects = require(script.Parent.Effects)
local ImpactFrames = require(script.Parent.ImpactFrames)
local ScreenFx = require(script.Parent.ScreenFx)
local UIKit = require(script.Parent.UIKit)
local World = require(script.Parent.World)

local FilmKit = {}

local up, v3 = Vector3.yAxis, Vector3.new
local WHITE = Color3.new(1, 1, 1)
local random = Random.new()

---- Places

-- A point relative to where the hero stands: x to their right, y up, z behind them.
function FilmKit.near(stage, x, y, z) return stage.unit.home * v3(x, y, z) end

function FilmKit.middle(units)
	local sum = Vector3.zero
	for _, unit in units do sum += unit.ground end
	return sum / #units
end

function FilmKit.scatter(position, spread)
	return position + v3(random:NextNumber(-spread, spread), 0, random:NextNumber(-spread, spread))
end

---- Moments

function FilmKit.shake(amount) CameraRig.shake = math.max(CameraRig.shake, amount) end

-- The moment everything hits: an impact frame, a flash, waves, light and the numbers. frames: what ImpactFrames.play
-- should show, for heroes who have drawn ones.
function FilmKit.impact(stage, position, size, frames)
	if frames then
		ImpactFrames.play(stage, position + up * 4, frames)
	else
		ScreenFx.impact()
		task.wait(0.1)
	end
	ScreenFx.flash(stage.color:Lerp(WHITE, 0.6), 0.45, 0.6)
	Effects.shockwave(position + up * 0.25, WHITE, size * 2.2, 0.55)
	Effects.shockwave(position + up * 0.35, stage.color, size * 3, 0.8)
	Effects.light(position + up * 5, stage.color, 4, size * 2.5, 0.8)
	Audio.play("boom", 1)
	FilmKit.shake(2)
	stage.land()
end

-- Darkens the world a little, so the effects glow against it.
function FilmKit.dim(tint, darkness)
	ScreenFx.mood({ TintColor = tint, Brightness = -darkness, Contrast = 0.15, Saturation = 0.05 }, 0.4)
end

---- Night

-- The night sky is a ring of walls around the scene, with a lid and a floor. The picture of the stars runs along the walls
-- like one long panorama, twice around, and where it starts again its old end fades out over the new start. Above and
-- below, the stars fade into plain colour, so there is no edge anywhere.
local SIDES, FAR = 12, 300 -- the number of walls, and how far away they are
local WIDE = 2 * FAR * math.tan(math.pi / SIDES) -- one wall
local PICTURE, OVERLAP = Vector2.new(1024, 576), 124 -- in pixels
local SHARE = (PICTURE.X - OVERLAP) * 2 / SIDES -- how many pixels of the picture's width go on one wall
local LOW, HIGH = -FAR, FAR * 2.7 -- where the walls end, and the stars on them
local STARS_LOW = -FAR * 0.5
local STARS_HIGH = STARS_LOW + PICTURE.Y * WIDE / SHARE
-- By height: how much of the lower colour the sky has there, and how much it hides the stars
local SKY = {
	{ HIGH, 0, 1 }, { STARS_HIGH, 0, 1 }, { FAR * 1.1, 0, 0.5 }, { FAR * 0.7, 0.1, 0.1 }, { FAR * 0.17, 0.6, 0.25 },
	{ FAR * -0.12, 1, 0.55 }, { FAR * -0.37, 1, 0.92 }, { STARS_LOW, 1, 1 }, { LOW, 1, 1 },
}

-- Sunbeams have no place in the night, and the haze in the air is as bright as the day.
local haze
local function setDay(stage, on)
	local air = Lighting.Atmosphere
	haze = haze or air.Density
	air.Density = on and haze or 0
	for _, item in stage.scene.folder.Arena.Sunbeams:GetDescendants() do
		if item:IsA("Beam") then item.Enabled = on end
	end
end

-- Stars all around a place, and the daylight turned down. ending() takes it all away.
function FilmKit.night(stage, center, top, bottom)
	World.dim(true, 0.3)
	setDay(stage, false)
	stage.night = stage.night or UIKit.new("Folder", { Name = "Night" }, stage.scene.folder)
	local tall = HIGH - LOW
	local colors, covers = {}, {}
	for i, row in SKY do
		local down = (HIGH - row[1]) / tall
		colors[i] = ColorSequenceKeypoint.new(down, top:Lerp(bottom, row[2]))
		covers[i] = NumberSequenceKeypoint.new(down, 1 - row[3])
	end
	local function stars(gui, from, pixels)
		return UIKit.image(gui, {
			Image = Images.galaxy, ImageRectOffset = Vector2.new(from, 0), ImageRectSize = Vector2.new(pixels, PICTURE.Y), ScaleType = Enum.ScaleType.Stretch,
			Position = UDim2.fromScale(0, (HIGH - STARS_HIGH) / tall), Size = UDim2.fromScale(pixels / SHARE, (STARS_HIGH - STARS_LOW) / tall),
		})
	end
	local middle = center + up * (HIGH + LOW) / 2
	for i = 0, SIDES - 1 do
		local out = CFrame.Angles(0, -2 * math.pi * i / SIDES, 0).LookVector
		local wall, cover = Effects.wall(CFrame.lookAt(middle + out * FAR, middle), WIDE + 2, tall, top, bottom)
		local gui, part = cover.Parent, i % (SIDES / 2)
		gui.CanvasSize = Vector2.new(SHARE, SHARE * tall / WIDE) * 2
		cover.ZIndex, cover.UIGradient.Color, cover.UIGradient.Transparency = 3, ColorSequence.new(colors), NumberSequence.new(covers)
		stars(gui, part * SHARE, SHARE).ZIndex = 1
		if part == 0 then
			local old = stars(gui, PICTURE.X - OVERLAP, OVERLAP)
			old.ZIndex = 2
			UIKit.new("UIGradient", { Transparency = NumberSequence.new(0, 1) }, old)
		end
		for _ = 1, 5 do -- single stars higher up, stretched because the wall is seen from below there
			local height, size = FAR * random:NextNumber(1.2, 2.5), random:NextNumber(4, 11)
			local steep = math.sqrt(1 + (height / FAR) ^ 2)
			UIKit.image(gui, {
				Image = Images.sparkle, ImageTransparency = random:NextNumber(0, 0.5), ScaleType = Enum.ScaleType.Stretch, ZIndex = 4, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(random:NextNumber(0.06, 0.94), (HIGH - height) / tall), Size = UDim2.fromScale(size * steep / WIDE, size * steep ^ 2 / tall),
			})
		end
		wall.Parent = stage.night
	end
	for height, color in { [HIGH] = top, [LOW] = bottom } do
		local spot = center + up * height
		Effects.wall(CFrame.lookAt(spot, center, Vector3.zAxis), FAR * 2.1, FAR * 2.1, color, color).Parent = stage.night
	end
end

-- Lamps for a hero in a dark scene: a soft one beside the face, and one in the hero's colour from behind that draws a
-- bright edge. place: where the hero stands, size: how many times as big as a human they are. They go out together with
-- the night.
function FilmKit.lamps(stage, place, size)
	size = size or 1
	for _, info in { { v3(4.5, 7, -6.5), stage.color:Lerp(WHITE, 0.8), 1.8, 22 }, { v3(-4.5, 7.5, 5), stage.color, 3, 18 } } do
		local part = Effects.makePart(place * CFrame.new(info[1] * size), Vector3.one)
		UIKit.new("PointLight", { Color = info[2], Brightness = info[3], Range = math.min(info[4] * size, 60) }, part)
		part.Parent = stage.night
	end
end

---- Beginnings and endings

-- Every film opens on the hero's face with the name of the move.
function FilmKit.opening(stage, clip)
	local scene, unit = stage.scene, stage.unit
	scene:setTarget(nil)
	scene:setActive(nil)
	scene:solo(unit)
	ScreenFx.bars(true)
	ScreenFx.flash(stage.color, 0.3, 0.6)
	ScreenFx.title(unit.def, stage.name, 0.95)
	ScreenFx.speedLines(stage.color:Lerp(WHITE, 0.5), 0.28)
	local near = FilmKit.near
	scene:pan("front", { near(stage, -3.1, 4.3, -4.6), near(stage, 0.3, 5, 0), 44 }, { near(stage, -1.6, 4.7, -3.7), near(stage, 0.5, 5.1, 0), 34 }, 1.1, Enum.EasingStyle.Quint)
	Effects.sigil(unit.ground + up * 0.15, stage.color, 13, 1)
	Effects.burst(near(stage, 0, 1, 2), "glow", stage.color, 18, 1)
	Effects.light(near(stage, 0, 4, -3), stage.color, 2, 14, 1.1)
	Audio.play("whoosh", 0.5)
	Audio.play("chimes", 0.8)
	if clip then unit.actor:play(clip, true) end
	task.wait(0.55)
	Effects.burst(unit.actor.model.Weapon.Tip.WorldPosition, "star", stage.color, 1, 0.3)
	task.wait(0.5)
end

-- Back to the battle. Call it after every film, also after one that was interrupted by an error.
function FilmKit.ending(stage)
	local scene, unit = stage.scene, stage.unit
	ScreenFx.bars(false)
	ScreenFx.mood(nil, 0.4)
	ScreenFx.cover(nil, 0.2)
	if stage.night then
		stage.night:Destroy()
		stage.night = nil
		World.dim(false, 0)
		setDay(stage, true)
	end
	unit.actor:rest(0)
	scene:solo(nil)
	scene:cameraWide()
	CameraRig.cut()
end

-- The short version, for players who switched the films off: a cut-in and then one strong move.
function FilmKit.quick(stage, move)
	stage.scene:setTarget(nil)
	ScreenFx.cutIn(stage.unit.def, stage.name, 0.5)
	Audio.play("whoosh", 0.6)
	task.wait(0.55)
	move(stage)
end

return FilmKit
