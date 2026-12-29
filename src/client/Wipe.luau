-- Slanted stripes that race across the screen. While they cover it, what is behind them changes: a menu opens or closes, or
-- the next hero steps out. They stay below the black bars of a film.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Colors = require(ReplicatedStorage.Shared.Data.Colors)
local UIKit = require(script.Parent.UIKit)

local Wipe = {}

local COMES, GOES = 0.1, 0.15 -- seconds
local LEAN = 17 -- degrees: their upper ends are ahead
local SPARE = 90 -- how much more than the screen the wide one covers
local EDGE = { { 0, 58, 2 }, { 70, 10, 3 }, { 98, 4, 3 } } -- the stripes at each end: how far out, how wide, and which color
local OUT = 110 -- how far they reach

local DUSK = Color3.fromRGB(84, 52, 176)

Wipe.WATER = { Color3.fromRGB(20, 30, 88), Color3.fromRGB(70, 140, 255), Color3.fromRGB(196, 228, 255) }
Wipe.STARS = { Color3.fromRGB(38, 24, 84), Color3.fromRGB(255, 205, 90), Color3.fromRGB(255, 240, 200) }

local root -- of the screen they are on
local changes -- what happens as soon as they cover everything, while they are still on their way

-- The deep color of a hero, made darker. Gold would turn into brown, so violet takes its place.
function Wipe.dark(colors, share)
	local deep = colors.deep
	if deep.G > deep.B then deep = DUSK end
	return deep:Lerp(UIKit.INK, share)
end

-- The colors for a hero: of the wide one that covers everything, the narrow ones at its ends, and the lines next to those.
function Wipe.colors(def)
	local colors = Colors(def)
	return { Wipe.dark(colors, 0.45), colors.color, colors.color:Lerp(UIKit.WHITE, 0.7) }
end

-- way: -1 when they fly to the left, and 1 to the right. Returns the function that moves them, from -1 (just outside of the
-- screen) to 1 (outside on its other side), and what they are in.
local function build(colors, way)
	if not root then
		local gui
		root, gui = UIKit.screen("Wipe", 49)
		gui.ScreenInsets = Enum.ScreenInsets.None -- all the way to the edges, also next to a phone's camera
	end
	local width, height = root.Size.X.Offset, root.Size.Y.Offset
	local cos, sin = math.cos(math.rad(LEAN)), math.sin(math.rad(LEAN))
	local long, tall = width * cos + height * sin + SPARE, width * sin + height * cos + SPARE
	local holder = UIKit.frame(root, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(long, tall), Rotation = LEAN * way, BackgroundColor3 = UIKit.WHITE, Active = true })
	local light = colors[1]:Lerp(UIKit.WHITE, 0.14)
	UIKit.new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, light), ColorSequenceKeypoint.new(0.3, colors[1]), ColorSequenceKeypoint.new(0.7, colors[1]), ColorSequenceKeypoint.new(1, light) }) }, holder)
	for _, stripe in EDGE do
		for side = 0, 1 do
			UIKit.frame(holder, { AnchorPoint = Vector2.new(1 - side, 0), Position = UDim2.new(side, (side * 2 - 1) * stripe[1], 0, 0), Size = UDim2.new(0, stripe[2], 1, 0), BackgroundColor3 = colors[stripe[3]] })
		end
	end
	local far = (long + OUT) / cos * way
	return function(at) holder.Position = UDim2.new(0.5, at * far, 0.5, 0) end, holder
end

-- change is called behind them. If they are already on their way, it happens together with what they came for, so that nobody
-- has to wait who is quick. back: they fly to the right, for leaving something. now: they are there at once, and so is the change.
function Wipe.play(colors, change, back, now)
	if changes then
		table.insert(changes, change)
		if now then
			local due = changes
			changes = {}
			for _, each in due do task.spawn(each) end
		end
		return
	end
	changes = { change }
	task.spawn(function()
		local put, holder = build(colors, back and 1 or -1)
		local function move(from, to, seconds)
			local began = os.clock()
			repeat
				local t = math.min(1, (os.clock() - began) / seconds)
				put(from + (to - from) * t)
				RunService.PreRender:Wait()
			until t >= 1
		end
		if now then put(0) else move(-1, 0, COMES) end
		local due = changes
		changes = nil
		for _, each in due do task.spawn(each) end
		RunService.PreRender:Wait()
		move(0, 1, GOES)
		holder:Destroy()
	end)
end

return Wipe
