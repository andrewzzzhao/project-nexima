-- The stars begin anew. Night falls, the island turns into lights from its edge to its middle, and they gather in the star
-- above the fountain. Then it lets go of them in a ring of light, and with it the morning and the island come back. On the way
-- one reads what every win is worth now.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Characters = require(ReplicatedStorage.Shared.Data.Characters)
local Colors = require(ReplicatedStorage.Shared.Data.Colors)
local Images = require(ReplicatedStorage.Shared.Data.Images)
local Rebirth = require(ReplicatedStorage.Shared.Data.Rebirth)
local Client = script.Parent
local Audio = require(Client.Audio)
local CameraRig = require(Client.CameraRig)
local Comet = require(Client.Comet)
local Effects = require(Client.Effects)
local Fountain = require(Client.Fountain)
local IslandLights = require(Client.IslandLights)
local NightSky = require(Client.NightSky)
local PlayerState = require(Client.PlayerState)
local ScreenFx = require(Client.ScreenFx)
local UIKit = require(Client.UIKit)
local World = require(Client.World)

local label, tween = UIKit.label, Effects.tween
local GOLD, INK = UIKit.GOLD, UIKit.INK
local CENTER, MIDDLE = Vector2.new(0.5, 0.5), Enum.TextXAlignment.Center
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local v3 = Vector3.new

local STARLIGHT, WARM = Color3.fromRGB(190, 225, 255), Color3.fromRGB(255, 226, 168)
local CURTAIN = { GOLD, Color3.fromRGB(120, 84, 220), INK }
local COVER = 0.6 -- seconds for the star that covers the screen, and as many for the one that opens
local FALLS = 1.5 -- seconds in which night falls
local LEAVES, RETURNS = 3.1, 1.5 -- and that the island takes to go and to come back
local DIVES = 2 -- and the camera to the star, while the last lights still fly there

-- Where the camera is, what it looks at, and how wide it sees
local WIDE = { v3(34, 32, 98), v3(0, 10, 0), 54 }
local HIGH = { v3(6, 41, 76), v3(0, 11, 0), 54 } -- from above one sees how the lights circle inwards
local CLOSE = { v3(16, 13, 39), v3(0, 21.2, 0), 46 } -- the star is below the words, and no island is behind it
local HOME = { v3(-24, 27, 88), v3(0, 9, 0), 55 }

-- What shines behind the star and its rings: { picture, its share of the width, colour, how clear, studs behind it }
local SHINE = {
	{ Images.glow, 1, Color3.fromRGB(176, 104, 236), 0.35, 9 },
	{ Images.glow, 0.42, Color3.fromRGB(255, 186, 92), 0.25, 8 },
	{ Images.sparkle, 0.6, Color3.fromRGB(255, 232, 184), 0.25, 7 },
}
-- The day comes out of the star: a hole in what is left of the night, with a bright rim, that is over the whole picture after so
-- many seconds. HOLE: how wide it is at first, as a share of that
local MORNING, OPENS, HOLE = { Color3.fromRGB(22, 17, 66), Color3.fromRGB(255, 214, 128), Color3.fromRGB(255, 240, 232) }, 0.5, 0.11
local WIDEST = 80 -- studs
local GREAT = 1.7 -- how big the star is with all the lights in it

-- The star in the middle gets brighter with every light that comes. Returns a function that sets how wide it shines, in studs,
-- within some seconds or at once, and what holds all of it: an attachment with a lamp.
local function brighten()
	local point = UIKit.new("Attachment", {}, workspace.Map.Fountain.Star)
	UIKit.new("PointLight", { Color = WARM, Brightness = 1.6, Range = 60 }, point)
	local pictures = {}
	for i, layer in SHINE do
		local gui = UIKit.new("BillboardGui", { Size = UDim2.fromScale(WIDEST, WIDEST), StudsOffset = v3(0, 0, -layer[5]), LightInfluence = 0, Brightness = 1.4, MaxDistance = 300 }, point)
		pictures[i] = UIKit.image(gui, { Image = layer[1], ImageColor3 = layer[3], ImageTransparency = layer[4], AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5) })
	end
	pictures[3].Rotation = -45
	tween(pictures[3], 7, { Rotation = 0 }, STYLE.Sine) -- its rays stand upright when everything has arrived
	return function(wide, seconds, style)
		for i, picture in pictures do
			local share = wide / WIDEST * SHINE[i][2]
			local size = UDim2.fromScale(share, share)
			if seconds then tween(picture, seconds, { Size = size }, style) else picture.Size = size end
		end
	end, point
end

-- Whoever is in the team stays: stars in their colours circle around the great one. Returns a function that lets them fly down to
-- the square, where everybody meets again.
local ORBIT, AROUND = CFrame.Angles(0.3, 0, 0.16), 1.5 -- how their way lies, and how fast they are, in radians a second
local function companions()
	local balls, team = {}, PlayerState.data.Team
	for i, id in team do
		local color = Colors(Characters[id]).color
		balls[i] = { part = Comet(Fountain.heart, 1.1, color, 5), color = color }
	end
	local began, circling = os.clock(), true
	task.spawn(function()
		while circling do
			local now = os.clock() - began
			local reach = 11 * (1 - (1 - math.min(1, now / 0.9)) ^ 3)
			for i, ball in balls do
				local angle = now * AROUND + i * 2 * math.pi / #balls
				ball.part.CFrame = CFrame.new(Fountain.heart) * ORBIT * CFrame.new(math.sin(angle) * reach, 0, math.cos(angle) * reach)
			end
			RunService.PreRender:Wait()
		end
	end)
	return function()
		circling = false
		for i, ball in balls do
			Effects.star(ball.part.Position, v3((i - (#balls + 1) / 2) * 7, 1, 26), ball.color, 0.7, 0.7 + 0.08 * i)
			ball.part:Destroy()
		end
	end
end

local function times(number) return "×" .. string.format("%g", number) end

local LARGE = 100 -- pixels: the number

-- What one reads. Returns a function that lets the number change, and one that lets some of the lines go.
local function words(root, before, after)
	local box = UIKit.frame(root, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 68), Size = UDim2.fromOffset(1000, 200), BackgroundTransparency = 1 })
	local function line(text, y, high, size, face, color, edge)
		return UIKit.outlined(label(box, { Text = text, FontFace = face, TextSize = size, TextColor3 = color, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, high) }), edge)
	end
	local lines = {
		line("The stars begin anew", 0, 50, 46, UIKit.TITLE, UIKit.WHITE, 2.5),
		line(times(before), 50, 108, LARGE, UIKit.TITLE, GOLD, 4),
		line(`Coins and XP from every win, and {UIKit.commas(Rebirth.gems)} Gems for you`, 152, 32, 24, UIKit.BOLD, UIKit.WHITE, 2),
	}
	for i, text in lines do UIKit.enter(text, 0, 44, (i - 1) * 0.1) end
	local function change()
		local worth = lines[2]
		worth.Text, worth.TextSize = times(after), 170
		UIKit.tween(worth, 0.4, { TextSize = LARGE }, STYLE.Back)
		local ring = UIKit.image(box, { Image = Images.ring, ImageColor3 = GOLD, AnchorPoint = CENTER, Position = UDim2.fromOffset(500, 104), Size = UDim2.fromOffset(120, 120), ZIndex = 0 })
		UIKit.tween(ring, 0.6, { Size = UDim2.fromOffset(620, 620), ImageTransparency = 1 })
		task.delay(0.6, ring.Destroy, ring)
	end
	local function leave(...)
		for _, i in { ... } do
			local text = lines[i]
			UIKit.tween(text, 0.3, { TextTransparency = 1, Position = text.Position - UDim2.fromOffset(0, 40) }, STYLE.Quad, DIRECTION.In)
			UIKit.tween(text:FindFirstChildWhichIsA("UIStroke"), 0.3, { Transparency = 1 }, STYLE.Quad, DIRECTION.In)
		end
	end
	return change, leave
end

local function look(view, seconds, style, direction) CameraRig.look(view[1], view[2], view[3], seconds, style, direction) end

-- The film. onBegin() and onEnd() run while a star covers the whole screen.
return function(before, after, onBegin, onEnd)
	Audio.play("film.open")
	ScreenFx.close(CURTAIN, COVER)
	onBegin()
	CameraRig.take()
	look(WIDE)
	task.wait() -- whatever was clear in front of the hero is solid again
	local island = IslandLights.new()
	local root, gui = UIKit.screen("RebirthFilm", 48)
	local awake = World.awake
	World.awake = false -- nobody is about at night. Only the fountain goes on
	local fountain = RunService.PreRender:Connect(function(delta) Fountain.update(os.clock(), delta) end)
	World.showBody(false)
	local sky = NightSky.new()
	local shine, light = brighten()
	shine(12)
	ScreenFx.bars(true)
	task.wait(0.15)
	ScreenFx.open(CURTAIN, COVER)
	look(HIGH, FALLS + LEAVES, STYLE.Sine, DIRECTION.InOut)
	task.delay(FALLS + LEAVES, look, CLOSE, DIVES, STYLE.Sine, DIRECTION.InOut)
	task.wait(0.35)
	sky:fall(FALLS)
	task.wait(FALLS - 0.7)

	Audio.play("rumble", 0.8, 0.6)
	Audio.play("gather", 0.7)
	local heard = 0
	island:leave(LEAVES, function(share)
		shine(12 + 30 * share)
		light.PointLight.Brightness = 1.6 + 1.2 * share
		Fountain.swell(1 + (GREAT - 1) * share)
		if share < heard + 0.07 then return end
		if share // 0.25 > heard // 0.25 then Fountain.excite(0.4 + 0.6 * share, true) end -- its rings turn faster and faster
		heard = share
		Audio.play("ping", 0.8 + 0.6 * share, 0.7)
	end)

	-- Only the star is left, and everything is in it
	Audio.play("heaven")
	Fountain.excite(1, true)
	local land = companions()
	task.wait(0.45)
	local change, leave = words(root, before, after)
	Effects.gather(Fountain.heart, WARM, 12, 0.8)
	shine(34, 0.8, STYLE.Sine)
	task.wait(0.75)
	shine(18, 0.2, STYLE.Quad) -- it draws breath
	task.wait(0.2)

	-- It lets go of it
	change()
	land()
	Audio.play("film.impact", 1.1, 0.7)
	Audio.play("grow.great")
	local cover, night = UIKit.screen("RebirthNight", 47) -- below the words
	night.ScreenInsets = Enum.ScreenInsets.None
	task.spawn(ScreenFx.burstOpen, cover, MORNING, Fountain.heart, HOLE, OPENS)
	task.delay(OPENS + 0.05, night.Destroy, night)
	Effects.burst(Fountain.heart, "sparkle", STARLIGHT, 40, 2)
	Effects.burst(Fountain.heart, "star", GOLD, 1, 1.6)
	shine(WIDEST, 0.25, STYLE.Quad)
	task.spawn(Effects.animate, 0.7, function(t) Fountain.swell(1 + (GREAT - 1) * (1 - t) ^ 2) end)
	sky:lift()
	Fountain.excite(1.4)
	look(HOME, 3.4, STYLE.Quad, DIRECTION.InOut)
	task.delay(0.25, shine, 0, RETURNS, STYLE.Sine)
	tween(light.PointLight, RETURNS, { Brightness = 0 })
	Effects.expire(light, RETURNS + 0.3)
	task.delay(0.6, leave, 1, 3)
	task.delay(0.75, leave, 2) -- the number stays longest
	task.delay(0.5, Audio.play, "result.level")
	island:come(RETURNS)
	task.wait(0.7)

	Audio.play("whoosh.big", 1, 0.7)
	ScreenFx.close(CURTAIN, COVER)
	fountain:Disconnect()
	World.awake = awake
	island:destroy()
	sky:destroy()
	gui:Destroy()
	ScreenFx.bars(false)
	World.showBody(true)
	CameraRig.release()
	onEnd()
	ScreenFx.open(CURTAIN, COVER)
end
