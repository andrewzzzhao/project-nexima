--[[
What the big scenes in battle are made of: ultimates and transformations.

stage = { scene, unit, main, targets, foes, allies, name, color, deep, land, ... } (see BattleController)
land() shows the numbers and must be called exactly once, when the move connects.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local Effects = require(script.Parent.Effects)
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

-- The moment everything hits: an impact frame, a flash, waves, light and the numbers.
function FilmKit.impact(stage, position, size)
	ScreenFx.impact()
	task.wait(0.1)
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

-- Walls of stars all around a place, and the daylight turned down. ending() takes it all away.
function FilmKit.night(stage, center, top, bottom)
	World.dim(true, 0.3)
	stage.night = stage.night or UIKit.new("Folder", { Name = "Night" }, stage.scene.folder)
	local far = 240
	for _, side in { v3(0, 0, -1), v3(0, 0, 1), v3(-1, 0, 0), v3(1, 0, 0), v3(0, 1, 0), v3(0, -1, 0) } do
		local place = CFrame.lookAt(center + side * far, center, side.Y == 0 and up or Vector3.zAxis)
		local wall = Effects.makePart(place, v3(far * 2, far * 2, 1))
		wall.Parent = stage.night
		local gui = UIKit.new("SurfaceGui", { Face = Enum.NormalId.Front, LightInfluence = 0, Brightness = 1, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(1024, 1024) }, wall)
		local fill = UIKit.frame(gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE })
		UIKit.new("UIGradient", { Rotation = 90, Color = side.Y == 0 and ColorSequence.new(top, bottom) or ColorSequence.new(side.Y > 0 and top or bottom) }, fill)
		UIKit.image(gui, { Image = Images.galaxy, ImageTransparency = side.Y < 0 and 0.75 or 0.25, ScaleType = Enum.ScaleType.Crop, Size = UDim2.fromScale(1, 1) })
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
