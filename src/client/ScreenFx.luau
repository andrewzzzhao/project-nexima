-- Effects drawn over the whole screen: colour flashes, film bars, speed lines, impact frames and hero cut-ins.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Data = ReplicatedStorage.Shared.Data
local Colors = require(Data.Colors)
local Images = require(Data.Images)
local PlayerState = require(script.Parent.PlayerState)
local UIKit = require(script.Parent.UIKit)

local ScreenFx = {}

local new, tween = UIKit.new, UIKit.tween
local WHITE, INK = UIKit.WHITE, UIKit.INK

local root, shade, glare, bars, grade
local function setUp()
	if root then return end
	local gui
	root, gui = UIKit.screen("ScreenFx", 50)
	gui.ScreenInsets = Enum.ScreenInsets.None -- all the way to the edges, also next to a phone's camera
	bars = {}
	for i = 0, 1 do
		bars[i] = new("Frame", { AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.new(), ZIndex = 5 }, root)
	end
	shade = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 10 }, root)
	local below, belowGui = UIKit.screen("ScreenGlare", 9) -- under every interface but that of the island
	belowGui.ScreenInsets = Enum.ScreenInsets.None
	glare = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, below)
	grade = new("ColorCorrectionEffect", { Name = "ScreenFx", Enabled = false }, Lighting)
end

-- Fills the screen with a colour that fades away. The interface and the black bars of a film stay as they are, unless it is to
-- lie over everything.
function ScreenFx.flash(color, seconds, strength, overAll)
	setUp()
	local sheet = overAll and shade or glare
	if overAll then shade.ZIndex = 10 end
	sheet.BackgroundColor3 = color
	sheet.BackgroundTransparency = 1 - (strength or 1)
	tween(sheet, seconds, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
end

-- Fades the screen to a colour, or back with nil. With 0 seconds it is there in the very next frame.
function ScreenFx.cover(color, seconds)
	setUp()
	local clear = color and 0 or 1
	if color then shade.ZIndex, shade.BackgroundColor3 = 10, color end
	if seconds == 0 then shade.BackgroundTransparency = clear end
	tween(shade, seconds, { BackgroundTransparency = clear }, Enum.EasingStyle.Linear)
end

-- Black bars at the top and bottom, like a film.
function ScreenFx.bars(on)
	setUp()
	for _, bar in bars do tween(bar, 0.35, { Size = UDim2.new(1, 0, 0, on and 62 or 0) }) end
end

---- The star between two scenes

local CENTER = Vector2.new(0.5, 0.5)
local BEND, REACH = 0.62, 0.96 -- the shape of the star in its picture, and the share of half the width that its points reach
local EVERY, RUNS = 0.12, 0.6 -- seconds until the next star runs inwards, and how long each of them runs
local WIRE = 0.94 -- they are only a line: how big the dark star inside each of them is
local FACE, STAR = 640, 1500 -- pixels: whoever waits in the middle, and the star behind them
local LIGHTS, REVEAL = 0.1, 0.2 -- seconds until light falls on them, and until all of them can be seen
local curtain -- what covers the screen between closing and opening

-- How wide the picture of a star around a place (shares of the screen) has to be to cover the whole screen.
local function widest(place)
	local size = root.Size
	local x, y = math.max(place.X, 1 - place.X) * size.X.Offset, math.max(place.Y, 1 - place.Y) * size.Y.Offset
	return 2 / REACH * (x ^ BEND + y ^ BEND) ^ (1 / BEND)
end

-- Where something in the world is on the screen, or its middle if it can't be seen.
local function onScreen(spot)
	local camera = workspace.CurrentCamera
	local point, seen = camera:WorldToViewportPoint(spot)
	return seen and Vector2.new(point.X / camera.ViewportSize.X, point.Y / camera.ViewportSize.Y) or CENTER
end

-- For as long as the screen is covered, stars run inwards over it to its middle, one after the other. If the game is busy for a
-- moment they wait instead of jumping.
local function runInwards(sheet, colors, from)
	local ahead = 2 * EVERY -- the first of them are on their way already, so that it is never empty
	local dark, stars, now, count = colors[#colors], {}, ahead, 0
	while sheet.Parent do
		local t = math.min(1, (now - ahead) / 0.3)
		local place = from:Lerp(CENTER, t * t * (3 - 2 * t))
		while sheet == curtain and now >= count * EVERY do
			count += 1
			local star = UIKit.image(sheet, { Image = Images.fullStar, ImageColor3 = colors[(count - 1) % (#colors - 1) + 1], AnchorPoint = CENTER, ZIndex = 1000 - count })
			UIKit.image(star, { Image = Images.fullStar, ImageColor3 = dark, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(WIRE, WIRE) })
			stars[star] = { since = (count - 1) * EVERY, wide = widest(place) }
		end
		for star, info in stars do
			local age = (now - info.since) / RUNS
			local wide = info.wide * math.exp(-4.6 * age)
			star.Position, star.Size, star.Rotation = UDim2.fromScale(place.X, place.Y), UDim2.fromOffset(wide, wide), 40 * age
			if age >= 1 then
				star:Destroy()
				stars[star] = nil
			end
		end
		now += math.min(RunService.PreRender:Wait(), 1 / 30)
	end
end

-- Whoever waits there: a dark shape before a star in the first two colours, and then light runs down over them from horns to chest.
local function await(sheet, colors, def)
	local function picture(image, color, size, layer)
		return UIKit.image(sheet, { Image = image, ImageColor3 = color, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size), ZIndex = 1000 + layer })
	end
	sheet:SetAttribute("Star", STAR)
	local stars = { picture(Images.fullStar, colors[2], STAR * 0.6, 1), picture(Images.fullStar, colors[1], STAR * 0.45, 2) }
	for i, star in stars do
		local full = STAR * (1.14 - 0.14 * i)
		tween(star, 0.16, { Size = UDim2.fromOffset(full, full) }, Enum.EasingStyle.Back)
	end
	picture(Images.glow, colors[1]:Lerp(WHITE, 0.7), FACE * 1.7, 3)
	local point = NumberSequenceKeypoint.new
	local fades = {}
	for i, color in { colors[#colors], WHITE } do
		local face = picture("", color, FACE * 1.2, 3 + i)
		UIKit.face(face, def)
		fades[i] = new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(i == 1 and { point(0, 0), point(0.6, 0), point(0.94, 1), point(1, 1) } or { point(0, 1), point(1, 1) }) }, face) -- the picture ends at the chest
		tween(face, 0.16, { Size = UDim2.fromOffset(FACE, FACE) }, Enum.EasingStyle.Quint).Completed:Once(function()
			tween(face, 1.4, { Size = UDim2.fromOffset(FACE * 1.1, FACE * 1.1) }, Enum.EasingStyle.Linear)
		end)
	end
	task.wait(LIGHTS)
	local began, share = os.clock(), 0
	while share < 1 and sheet.Parent do
		RunService.PreRender:Wait()
		share = math.min(1, (os.clock() - began) / REVEAL)
		fades[2].Transparency = NumberSequence.new({ point(0, 0), point(0.01 + 0.59 * share, 0), point(0.12 + 0.82 * share, 1), point(1, 1) })
	end
end

-- Stars grow over the picture one after the other, each in its colour, until only the last one can be seen. Waits for that.
-- info: at (the place in the world where they begin, instead of the middle of the screen), def (whoever waits behind them, as a
-- dark shape).
function ScreenFx.close(colors, seconds, info)
	setUp()
	local place = info and info.at and onScreen(info.at) or CENTER
	local size, each, stars = widest(place), seconds * 0.65, {}
	for i, color in colors do
		stars[i] = UIKit.image(root, { Image = Images.fullStar, ImageColor3 = color, AnchorPoint = CENTER, Position = UDim2.fromScale(place.X, place.Y), Size = UDim2.new(), Rotation = -60, ZIndex = 20 + i })
		tween(stars[i], each, { Size = UDim2.fromOffset(size, size), Rotation = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, (seconds - each) * (i - 1) / math.max(1, #colors - 1))
	end
	task.wait(seconds)
	if curtain then curtain:Destroy() end
	curtain = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = colors[#colors], ZIndex = 30 }, root)
	for _, star in stars do star:Destroy() end
	task.spawn(runInwards, curtain, colors, place)
	if info and info.def then task.spawn(await, curtain, colors, info.def) end
end

-- A hole in the shape of the star opens in what covers the screen, with a rim in each of the other colours.
function ScreenFx.open(colors, seconds)
	setUp()
	local size, each = widest(CENTER), seconds * 0.75
	-- If somebody waited before a star, that is the hole, and each colour is a rim inside the one before
	local sheet = curtain
	local star = sheet and sheet:GetAttribute("Star")
	curtain = nil
	for i, color in colors do
		local first = star and star * (1 - 0.2 * (i - 1)) or size * 0.05
		local hole = UIKit.image(root, { Image = Images.starHole, ImageColor3 = color, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(first, first), Rotation = star and 0 or 60, ZIndex = 29 - i })
		for _, side in { { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } } do -- everything around the picture
			local x, y = side[1], side[2]
			new("Frame", { AnchorPoint = Vector2.new(0.5 - x / 2, 0.5 - y / 2), Position = UDim2.new(0.5 + x / 2, -x, 0.5 + y / 2, -y), Size = y == 0 and UDim2.new(0, 2400, 1, 0) or UDim2.new(1, 4800, 0, 2400), BackgroundColor3 = color }, hole)
		end
		tween(hole, each, { Size = UDim2.fromOffset(size * 1.04, size * 1.04), Rotation = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, (seconds - each) * (i - 1) / math.max(1, #colors - 1))
		task.delay(seconds + 0.05, hole.Destroy, hole)
	end
	if sheet then sheet:Destroy() end
end

-- What covers a frame of the size of the screen gets a hole in the shape of the star, which grows out of a place in the world until nothing
-- is left. colors: of what is there, and then of the rims inside it. first: how wide the hole is at the beginning, as a share of
-- what it needs. Waits until it is over.
function ScreenFx.burstOpen(sheet, colors, at, first, seconds)
	setUp()
	local holes, late = {}, 0.045
	for i, color in colors do
		local hole = UIKit.image(sheet, { Image = Images.starHole, ImageColor3 = color, AnchorPoint = CENTER, ZIndex = #colors - i })
		for _, side in { { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } } do
			local x, y = side[1], side[2]
			new("Frame", { AnchorPoint = Vector2.new(0.5 - x / 2, 0.5 - y / 2), Position = UDim2.new(0.5 + x / 2, -x, 0.5 + y / 2, -y), Size = y == 0 and UDim2.new(0, 2400, 1, 2) or UDim2.new(1, 4800, 0, 2400), BackgroundColor3 = color }, hole)
		end
		holes[i] = hole
	end
	local last = late * (#colors - 1)
	local began, t = os.clock(), 0
	while true do
		local place = onScreen(at)
		local size = widest(place) * 1.04
		for i, hole in holes do
			local share = math.clamp((t - late * (i - 1)) / (1 - last), 0, 1)
			local wide = size * (first * (1 - 0.07 * (i - 1)) * (1 - share) + share ^ 1.7)
			hole.Position, hole.Size = UDim2.fromScale(place.X, place.Y), UDim2.fromOffset(wide, wide)
		end
		if t >= 1 or not sheet.Parent then break end
		RunService.PreRender:Wait()
		t = math.min(1, (os.clock() - began) / seconds)
	end
	for _, hole in holes do hole:Destroy() end
end

-- Darkness runs out of a place in the world over the whole picture, in the shape of a star. Waits until there is nothing else, which
-- takes so many seconds. It stays for some more, in which the camera can cut, and thins out by itself over what is there then.
function ScreenFx.swallow(color, at, seconds, stays)
	setUp()
	local place = onScreen(at)
	local size = widest(place)
	local star = UIKit.image(root, { Image = Images.fullStar, ImageColor3 = color, AnchorPoint = CENTER, Position = UDim2.fromScale(place.X, place.Y), Size = UDim2.new(), Rotation = -50, ZIndex = 9 })
	tween(star, seconds, { Size = UDim2.fromOffset(size, size), Rotation = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(seconds + stays, function()
		tween(star, 0.18, { ImageTransparency = 1 }, Enum.EasingStyle.Quad)
		task.wait(0.2)
		star:Destroy()
	end)
	task.wait(seconds)
end

-- A star flies through the picture from the upper right to the lower left, and its tail is so wide that for a moment there is
-- nothing else to see. Then change is called, which may take some frames, for example for a camera that cuts to a new place.
-- colors: from the edge of the tail to its middle. Waits until one sees what is behind it.
local SLANT = 152 -- where it flies to, in degrees
local FULL, FRONT = 0.3, 0.72 -- between these shares of its length the picture of the tail covers everything
local COMES, GOES, LONGEST = 0.06, 0.08, 0.5 -- seconds, and how long the new picture may take
function ScreenFx.sweep(colors, change)
	setUp()
	local width, height = root.Size.X.Offset, root.Size.Y.Offset
	local way = Vector2.new(math.cos(math.rad(SLANT)), math.sin(math.rad(SLANT)))
	local reach = (width * math.abs(way.X) + height * math.abs(way.Y)) / 2 -- from the middle to where it leaves the screen
	local long, wide = reach * 2.2 / (FRONT - FULL), math.sqrt(width ^ 2 + height ^ 2) * 1.1
	local holder = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3 }, root)
	local layers = {}
	for i, color in colors do
		local share = ((#colors - i + 1) / #colors) ^ 2
		layers[i] = UIKit.image(holder, { Image = Images.sweep, ImageColor3 = color, AnchorPoint = CENTER, Size = UDim2.fromOffset(long, wide * share), ScaleType = Enum.ScaleType.Stretch, Rotation = SLANT, ZIndex = i })
	end
	local star = UIKit.image(holder, { Image = Images.fullStar, ImageColor3 = WHITE, AnchorPoint = CENTER, Size = UDim2.fromOffset(height * 0.55, height * 0.55), ZIndex = #colors + 1 })
	local function put(at) -- so far from the middle of the screen
		for _, layer in layers do layer.Position = UDim2.new(0.5, way.X * at, 0.5, way.Y * at) end
		local tip = at + long * 0.44
		star.Position, star.Rotation = UDim2.new(0.5, way.X * tip, 0.5, way.Y * tip), tip * 0.06
	end
	local function fly(from, to, seconds, done)
		local began = os.clock()
		while true do
			local t = (os.clock() - began) / seconds
			local at = from + (to - from) * math.min(1, t)
			put(at)
			if done(t) then return at end
			RunService.PreRender:Wait()
		end
	end
	local first, last = reach - (FRONT - 0.5) * long, (0.5 - FULL) * long - reach -- covers everything from here to there
	fly(-reach - long / 2, first, COMES, function(t) return t >= 1 end)
	local ready
	task.spawn(function()
		change()
		ready = true
	end)
	local at = fly(first, last, 0.12, function(t) return ready or t * 0.12 > LONGEST end)
	task.spawn(function()
		fly(at, reach + long / 2, GOES, function(t) return t >= 1 end)
		holder:Destroy()
	end)
end

-- Lines rushing towards the middle of the screen.
function ScreenFx.speedLines(color, seconds)
	setUp()
	local lines = UIKit.image(root, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.25, 1.25), ScaleType = Enum.ScaleType.Crop, Image = Images.speedLines, ImageColor3 = color, ImageTransparency = 0.25, ZIndex = 2 })
	task.spawn(function()
		local began, turn = os.clock(), 0
		while os.clock() - began < seconds do -- hops between angles, the way drawn speed lines do
			turn += 47
			lines.Rotation = turn % 24 - 12
			local size = 1.2 + (turn % 5) * 0.06
			lines.Size = UDim2.fromScale(size, size)
			task.wait(0.045)
		end
		tween(lines, 0.15, { ImageTransparency = 1 }).Completed:Wait()
		lines:Destroy()
	end)
end

-- Whether the screen may flicker for a moment. Players can switch that off, in this game's settings or in Roblox's with
-- Reduce Motion.
function ScreenFx.mayFlicker()
	local data = PlayerState.data
	return not GuiService.ReducedMotionEnabled and (data == nil or data.Settings.ImpactFrames)
end

-- One stark black-and-white frame at the moment of a big hit, first a bright one and then a dark one. ImpactFrames has drawn ones.
-- once: only the bright one, for a hit with other light close to it.
function ScreenFx.impact(once)
	setUp()
	if grade.Enabled or not ScreenFx.mayFlicker() then return end
	task.spawn(function()
		grade.Enabled = true
		grade.Saturation = -1
		grade.Brightness, grade.Contrast = 0.2, 2.5
		task.wait(once and 0.08 or 0.06)
		if not once then
			grade.Brightness, grade.Contrast = -0.35, 3
			task.wait(0.06)
		end
		grade.Enabled = false
	end)
end

-- Tints and darkens the world, for scenes that need a night sky. Call with nil to go back.
local PLAIN = { TintColor = WHITE, Brightness = 0, Contrast = 0, Saturation = 0 }
local mood, calm = nil, PLAIN
function ScreenFx.mood(properties, seconds)
	setUp()
	if not mood then mood = new("ColorCorrectionEffect", { Name = "Mood" }, Lighting) end
	tween(mood, seconds, properties or calm, Enum.EasingStyle.Quad)
end

-- What it goes back to. nil: the colours as they are.
function ScreenFx.rest(properties) calm = properties or PLAIN end

-- The name of a big move and the hero's line, sweeping in over the close-up. def is the hero or the form they are in. says: another
-- line than their usual one.
function ScreenFx.title(def, text, seconds, says)
	setUp()
	local colors = Colors(def)
	local holder = new("CanvasGroup", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(-0.1, 0, 1, -92), Size = UDim2.fromOffset(760, 170), GroupTransparency = 1, ZIndex = 6 }, root)
	local band = UIKit.image(holder, { Image = Images.band, ImageColor3 = colors.deep, Position = UDim2.fromOffset(-60, 30), Size = UDim2.fromOffset(800, 104), ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.12 })
	new("UIGradient", { Color = ColorSequence.new(colors.color, WHITE) }, band)
	UIKit.image(holder, { Image = Images[def.element], Position = UDim2.fromOffset(56, 40), Size = UDim2.fromOffset(84, 84), ZIndex = 2 })
	local name = UIKit.label(holder, { Text = text, FontFace = UIKit.TITLE, TextSize = 52, Position = UDim2.fromOffset(158, 38), Size = UDim2.fromOffset(600, 56), ZIndex = 2 })
	new("UIStroke", { Color = INK, Thickness = 2, Transparency = 0.35 }, name)
	local line = UIKit.label(holder, { Text = `“{says or def.line}”`, FontFace = UIKit.BOLD, TextSize = 21, Position = UDim2.fromOffset(162, 92), Size = UDim2.fromOffset(580, 30), ZIndex = 2 })
	new("UIStroke", { Color = INK, Thickness = 1.5, Transparency = 0.4 }, line)
	tween(holder, 0.35, { Position = UDim2.new(0, 34, 1, -92), GroupTransparency = 0 })
	task.delay(seconds, function()
		tween(holder, 0.22, { Position = UDim2.new(0.1, 0, 1, -92), GroupTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Wait()
		holder:Destroy()
	end)
end

-- Slanted bands above and below a close-up, with the name of the move on the lower one. Used for skills.
function ScreenFx.nameplate(def, text, seconds)
	setUp()
	local colors = Colors(def)
	local holder = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4 }, root)
	local function band(y, height, side)
		local strip = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + side, y), Size = UDim2.new(1.3, 0, 0, height), Rotation = -4, BackgroundColor3 = WHITE }, holder)
		new("UIGradient", { Color = ColorSequence.new(colors.deep, colors.color) }, strip)
		new("Frame", { Position = side > 0 and UDim2.new(0, 0, 1, 6) or UDim2.fromOffset(0, -11), Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = WHITE }, strip)
		tween(strip, 0.16, { Position = UDim2.fromScale(0.5, y) })
		task.delay(seconds, tween, strip, 0.14, { Position = UDim2.fromScale(0.5 - side, y) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		return strip
	end
	band(0, 120, 1.2)
	local lower = band(0.92, 150, -1.2)
	UIKit.image(lower, { Image = Images[def.element], AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.17, 0.4), Size = UDim2.fromOffset(74, 74) })
	local label = UIKit.label(lower, { Text = text, FontFace = UIKit.TITLE, TextSize = 50, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.17, 92, 0.4, 0), Size = UDim2.fromScale(0.6, 1) })
	new("UIStroke", { Color = INK, Thickness = 2.5, Transparency = 0.3 }, label)
	task.delay(seconds + 0.2, holder.Destroy, holder)
end

-- A slanted strip with the hero's portrait shooting across the screen. Used for ultimates when their films are off.
function ScreenFx.cutIn(def, text, seconds)
	setUp()
	local colors = Colors(def)
	local height = 260
	local strip = new("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.new(1.15, 0, 0, 4), Rotation = -5, BackgroundTransparency = 1, ZIndex = 4 }, root)
	local back = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE }, strip)
	new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, colors.deep), ColorSequenceKeypoint.new(0.55, colors.color), ColorSequenceKeypoint.new(1, colors.deep) }) }, back)
	for _, y in { 0, 1 } do
		new("Frame", { AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = WHITE, ZIndex = 5 }, strip)
	end
	local lines = UIKit.image(strip, { Image = Images.streak, ImageTransparency = 0.55, Size = UDim2.new(1, 0, 1, 0), Position = UDim2.fromScale(0.3, 0), ScaleType = Enum.ScaleType.Stretch })
	tween(lines, seconds, { Position = UDim2.fromScale(-0.3, 0) }, Enum.EasingStyle.Linear)
	local size = height * (Images.portraits[def.id] and 1.9 or 0.85)
	local portrait = UIKit.image(strip, { AnchorPoint = Vector2.new(0.5, 0.34), Position = UDim2.fromScale(0.76, 0.5), Size = UDim2.fromOffset(size, size), Rotation = 5, ZIndex = 3 })
	UIKit.face(portrait, def)
	tween(portrait, seconds + 0.2, { Position = UDim2.fromScale(0.68, 0.5) })
	local label = UIKit.label(strip, { Text = text, FontFace = UIKit.TITLE, TextSize = 62, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.05, 0.5), Size = UDim2.fromScale(0.5, 1), ZIndex = 4 })
	new("UIStroke", { Color = INK, Thickness = 2.5, Transparency = 0.25 }, label)
	tween(label, seconds + 0.2, { Position = UDim2.fromScale(0.16, 0.5) })
	tween(strip, 0.14, { Size = UDim2.new(1.15, 0, 0, height) })
	task.delay(seconds, function()
		tween(strip, 0.12, { Size = UDim2.new(1.15, 0, 0, 0), GroupTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Wait()
		strip:Destroy()
	end)
end

return ScreenFx
