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
local Ambience = require(Client.Ambience)
local Audio = require(Client.Audio)
local CameraRig = require(Client.CameraRig)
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

-- Where the camera is, what it looks at, and how wide it sees
local WIDE = { v3(34, 32, 98), v3(0, 10, 0), 54 }
local HIGH = { v3(8, 29, 76), v3(0, 15, 0), 54 }
local CLOSE = { v3(3, 13, 50), v3(0, 12.5, 0), 46 } -- the star is above the words
local HOME = { v3(-24, 27, 88), v3(0, 9, 0), 55 }

-- The star in the middle gets brighter with every light that comes. Returns the picture around it, and its lamp.
local function brighten()
	local star = workspace.Map.Fountain.Star
	local light = Ambience.glow(star, Vector3.zero, 80, WARM, 0.8)
	light.AnchorPoint, light.Position, light.Size = CENTER, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.16, 0.16)
	light.Parent.StudsOffset = v3(0, 0, -6) -- behind the star, which stays clear
	return light, UIKit.new("PointLight", { Color = WARM, Brightness = 1.6, Range = 60 }, light:FindFirstAncestorWhichIsA("Attachment"))
end

-- Whoever is in the team stays: stars in their colours circle around the great one. Returns a function that lets them fly down to
-- the square, where everybody meets again.
local ORBIT, AROUND = CFrame.Angles(0.3, 0, 0.16), 1.5 -- how their way lies, and how fast they are, in radians a second
local function companions()
	local balls, team = {}, PlayerState.data.Team
	for i, id in team do
		local ball = Effects.makePart(CFrame.new(Fountain.heart), Vector3.one * 1.1)
		local color = Colors(Characters[id]).color
		ball.Shape, ball.Material, ball.Color, ball.Transparency = Enum.PartType.Ball, Enum.Material.Neon, Effects.neon(color:Lerp(UIKit.WHITE, 0.3)), 0
		UIKit.new("Trail", {
			Attachment0 = UIKit.new("Attachment", { Position = v3(0, 0.45, 0) }, ball), Attachment1 = UIKit.new("Attachment", { Position = v3(0, -0.45, 0) }, ball),
			FaceCamera = true, Lifetime = 0.7, MinLength = 0.05, LightEmission = 0.5, LightInfluence = 0, Brightness = 1.4, Color = ColorSequence.new(color),
			Transparency = NumberSequence.new(0.1, 1), WidthScale = NumberSequence.new(1, 0),
		}, ball)
		Ambience.glow(ball, Vector3.zero, 5, color, 0.8)
		balls[i] = { part = ball, color = color }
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

-- What one reads. Returns a function that lets the number change, and one that lets all of it go.
local function words(root, before, after)
	local box = UIKit.frame(root, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -82), Size = UDim2.fromOffset(1000, 262), BackgroundTransparency = 1 })
	local function line(text, y, high, size, face, color, edge)
		return UIKit.outlined(label(box, { Text = text, FontFace = face, TextSize = size, TextColor3 = color, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, high) }), edge)
	end
	local lines = {
		line("The stars begin anew", 0, 60, 54, UIKit.TITLE, UIKit.WHITE, 2.5),
		line(times(before), 64, 134, 124, UIKit.TITLE, GOLD, 4),
		line(`Coins and XP from every win, and {UIKit.commas(Rebirth.gems)} Gems for you`, 212, 34, 25, UIKit.BOLD, UIKit.WHITE, 2),
	}
	for i, text in lines do UIKit.enter(text, 0, 44, (i - 1) * 0.1) end
	local function change()
		local worth = lines[2]
		worth.Text, worth.TextSize = times(after), 210
		UIKit.tween(worth, 0.5, { TextSize = 124 }, STYLE.Back)
		local ring = UIKit.image(box, { Image = Images.ring, ImageColor3 = GOLD, AnchorPoint = CENTER, Position = UDim2.fromOffset(500, 132), Size = UDim2.fromOffset(120, 120), ZIndex = 0 })
		UIKit.tween(ring, 0.6, { Size = UDim2.fromOffset(620, 620), ImageTransparency = 1 })
		task.delay(0.6, ring.Destroy, ring)
	end
	local function leave()
		for i, text in lines do
			local wait = (i - 1) * 0.05
			UIKit.tween(text, 0.3, { TextTransparency = 1, Position = text.Position - UDim2.fromOffset(0, 40) }, STYLE.Quad, DIRECTION.In, wait)
			UIKit.tween(text:FindFirstChildWhichIsA("UIStroke"), 0.3, { Transparency = 1 }, STYLE.Quad, DIRECTION.In, wait)
		end
		task.delay(0.45, box.Destroy, box)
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
	local light, lamp = brighten()
	ScreenFx.bars(true)
	task.wait(0.15)
	ScreenFx.open(CURTAIN, COVER)
	look(HIGH, LEAVES + 2.4, STYLE.Sine, DIRECTION.InOut)
	task.wait(0.35)
	sky:fall(FALLS)
	task.wait(FALLS - 0.7)

	Audio.play("rumble", 0.8, 0.6)
	Audio.play("gather", 0.7)
	local heard = 0
	island:leave(LEAVES, function(share)
		light.Size = UDim2.fromScale(0.16 + 0.34 * share, 0.16 + 0.34 * share)
		lamp.Brightness = 1.6 + 1.2 * share
		if share < heard + 0.07 then return end
		if share // 0.25 > heard // 0.25 then Fountain.excite(0.4 + 0.6 * share) end -- its rings turn faster and faster
		heard = share
		Audio.play("ping", 0.8 + 0.6 * share, 0.7)
	end)

	-- Only the star is left, and everything is in it
	look(CLOSE, 1.3, STYLE.Quart, DIRECTION.InOut)
	Audio.play("heaven")
	local land = companions()
	task.wait(0.45)
	local change, leave = words(root, before, after)
	Effects.gather(Fountain.heart, WARM, 12, 0.8)
	tween(light, 0.8, { Size = UDim2.fromScale(0.3, 0.3) }, STYLE.Sine)
	task.wait(0.95)

	-- It lets go of it
	change()
	land()
	Audio.play("film.impact", 1.1, 0.7)
	Audio.play("grow.great")
	ScreenFx.flash(Color3.fromRGB(255, 240, 205), 0.8, 0.55)
	Effects.burst(Fountain.heart, "sparkle", STARLIGHT, 40, 2)
	Effects.burst(Fountain.heart, "star", GOLD, 1, 1.6)
	tween(light, 0.25, { Size = UDim2.fromScale(0.9, 0.9) }, STYLE.Quad)
	sky:dawn(RETURNS + 0.3)
	Fountain.excite(1.4)
	look(HOME, 3.4, STYLE.Quad, DIRECTION.InOut)
	task.delay(0.25, tween, light, RETURNS, { Size = UDim2.new() }, STYLE.Sine)
	tween(lamp, RETURNS, { Brightness = 0 })
	Effects.expire(light:FindFirstAncestorWhichIsA("Attachment"), RETURNS + 0.3)
	task.delay(1.35, leave)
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
