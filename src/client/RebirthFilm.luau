-- The stars begin anew. Night falls over the island, it turns into stars from its edge to its middle, they gather around the one
-- above the fountain, and out of their light everything comes back by day. On the way one reads what every win is worth now.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Rebirth = require(ReplicatedStorage.Shared.Data.Rebirth)
local Client = script.Parent
local Ambience = require(Client.Ambience)
local Audio = require(Client.Audio)
local CameraRig = require(Client.CameraRig)
local Effects = require(Client.Effects)
local Fountain = require(Client.Fountain)
local ScreenFx = require(Client.ScreenFx)
local UIKit = require(Client.UIKit)
local World = require(Client.World)

local label, tween = UIKit.label, Effects.tween
local GOLD, WHITE, INK = UIKit.GOLD, UIKit.WHITE, UIKit.INK
local CENTER, MIDDLE = Vector2.new(0.5, 0.5), Enum.TextXAlignment.Center
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection
local v3, up = Vector3.new, Vector3.yAxis

local STARLIGHT = Color3.fromRGB(190, 225, 255)
local CURTAIN = { GOLD, Color3.fromRGB(120, 84, 220), INK }
local COVER = 0.6 -- seconds for the star that covers the screen, and as many for the one that opens
local LEAVES, RETURNS = 2.6, 1.3 -- seconds that the island takes to go and to come back
local FADE = 0.4 -- and each piece of it
local EDGE = 95 -- studs from the middle: whatever is further out goes first
local STARS, FLIGHT = 34, 1.3 -- how many fly up to the middle, and how long each of them takes

-- Where the camera is, what it looks at, and how wide it sees
local WIDE = { v3(30, 30, 92), v3(0, 9, 0), 52 }
local HIGH = { v3(16, 25, 66), v3(0, 17, 0), 50 }
local CLOSE = { v3(5, 3, 44), v3(0, 12, 0), 46 } -- from below, so that the star is above the words
local HOME = { v3(-20, 24, 82), v3(0, 10, 0), 54 }

local random = Random.new()

local FADES = { "BasePart", "Decal" }
local SWITCHES = { "Beam", "Light", "ParticleEmitter", "BillboardGui", "SurfaceGui", "Highlight" }
local function isOne(thing, classes)
	for _, class in classes do
		if thing:IsA(class) then return true end
	end
	return false
end

-- Everything on the island that can be seen, as { thing, when it goes (0 to 1), how clear it is or nil if it is switched on and
-- off }, and where the larger pieces are. The star above the fountain and its rings stay.
local function find()
	local fountain = workspace.Map.Fountain
	local stays = { fountain.Star, fountain.RingA, fountain.RingB, fountain.RingC }
	local function remains(thing)
		for _, piece in stays do
			if thing == piece or thing:IsDescendantOf(piece) then return true end
		end
		return false
	end
	local list, places = {}, {}
	local from = CollectionService:GetTagged("Encounter")
	for _, name in { "Map", "Paving", "Garlands", "Pennants", "Walkers", "Cranes" } do table.insert(from, workspace:FindFirstChild(name)) end
	for _, holder in from do
		for _, thing in holder:GetDescendants() do
			local fades = isOne(thing, FADES)
			if fades and thing.Transparency >= 1 or not fades and not (isOne(thing, SWITCHES) and thing.Enabled) or remains(thing) then continue end
			local part = thing:IsA("BasePart") and thing or thing:FindFirstAncestorWhichIsA("BasePart")
			local spot = part and part.Position or Vector3.zero
			table.insert(list, { thing = thing, when = 1 - math.min(1, (spot * v3(1, 0, 1)).Magnitude / EDGE), clear = fades and thing.LocalTransparencyModifier or nil })
			if thing == part and part.Size.Magnitude > 5 then table.insert(places, spot) end
		end
	end
	return list, places
end

-- Lets all of it go, or come back.
local function change(list, away, seconds)
	for _, piece in list do
		task.delay((away and piece.when or 1 - piece.when) * seconds, function()
			local thing = piece.thing
			if piece.clear then
				tween(thing, FADE, { LocalTransparencyModifier = away and 1 or piece.clear }, STYLE.Sine)
			else
				thing.Enabled = not away
			end
		end)
	end
end

-- Stars rise from where the pieces were and fly to the one in the middle, at first from far outside.
local function gather(places)
	table.sort(places, function(a, b) return a.Magnitude > b.Magnitude end)
	for i = 1, math.min(STARS, #places) do
		local place = places[math.ceil(i / STARS * #places)]
		task.delay((i - 1) / STARS * LEAVES, function()
			local color = i % 3 == 0 and GOLD or STARLIGHT
			Effects.burst(place + up, "sparkle", color, 5, 0.9)
			Effects.star(place + up * random:NextNumber(1, 5), Fountain.heart, color, random:NextNumber(0.35, 0.6), FLIGHT)
			if i % 4 == 1 then Audio.play("ping", 0.8 + 0.5 * i / STARS, 0.7) end
		end)
	end
end

-- The star in the middle shines brighter and brighter meanwhile. Returns its light.
local function brighten()
	local light = Ambience.glow(workspace.Map.Fountain.Star, Vector3.zero, 80, GOLD, 0.9)
	light.AnchorPoint, light.Position, light.Size = CENTER, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.15, 0.15)
	light.Parent.StudsOffset = v3(0, 0, -5) -- behind the star, which stays clear
	tween(light, LEAVES + FLIGHT, { Size = UDim2.fromScale(0.6, 0.6) }, STYLE.Sine)
	return light
end

local function words(root, before, after)
	local box = UIKit.frame(root, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.74), Size = UDim2.fromOffset(900, 220), BackgroundTransparency = 1 })
	UIKit.image(box, { Image = Images.glow, ImageColor3 = INK, ImageTransparency = 0.25, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1300, 380), ZIndex = 0 })
	local title = UIKit.outlined(label(box, { Text = "The stars begin anew", FontFace = UIKit.TITLE, TextSize = 44, TextXAlignment = MIDDLE, Size = UDim2.new(1, 0, 0, 52) }), 2)
	local worth = UIKit.outlined(label(box, { Text = "×" .. string.format("%g", before), FontFace = UIKit.TITLE, TextSize = 84, TextColor3 = GOLD, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 0, 96) }), 3)
	local line = UIKit.outlined(label(box, { Text = `Coins and XP from every win, and {UIKit.commas(Rebirth.gems)} Gems for you`, FontFace = UIKit.BOLD, TextSize = 20, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(0, 158), Size = UDim2.new(1, 0, 0, 28) }), 1.5)
	for i, text in { title, worth, line } do UIKit.glide(text, 0, 40, (i - 1) * 0.12) end
	task.delay(0.75, function() -- the number changes with the light
		worth.Text = "×" .. string.format("%g", after)
		worth.TextSize = 130
		UIKit.tween(worth, 0.45, { TextSize = 84 })
		Audio.play("grow.great")
	end)
	return box
end

local function look(view, seconds, style, direction) CameraRig.look(view[1], view[2], view[3], seconds, style, direction) end

-- The film. onBegin() and onEnd() run while a star covers the whole screen.
return function(before, after, onBegin, onEnd)
	Audio.play("film.open")
	ScreenFx.close(CURTAIN, COVER)
	onBegin()
	local list, places = find()
	local root, gui = UIKit.screen("RebirthFilm", 48)
	World.showBody(false)
	World.dim(true, 0)
	CameraRig.take()
	look(WIDE)
	ScreenFx.bars(true)
	task.wait(0.15)
	ScreenFx.open(CURTAIN, COVER)
	look(HIGH, LEAVES + 1.2, STYLE.Sine, DIRECTION.InOut)
	task.wait(0.7)

	Audio.play("rumble", 0.8, 0.6)
	Audio.play("gather", 0.7)
	change(list, true, LEAVES)
	gather(places)
	local light = brighten()
	task.wait(LEAVES + 0.5)
	World.awake = false -- the water rests as well
	look(CLOSE, 1.5, STYLE.Quart, DIRECTION.InOut)
	Audio.play("heaven")
	task.wait(0.8)

	-- Only the star is left, and all of their light is in it
	local text = words(root, before, after)
	Effects.gather(Fountain.heart, GOLD, 12, 0.7)
	task.wait(0.75)
	ScreenFx.flash(Color3.fromRGB(255, 240, 205), 0.9, 0.6)
	Audio.play("film.impact", 1.1, 0.7)
	Effects.shockwave(Fountain.heart, GOLD, 60, 1.1)
	Effects.burst(Fountain.heart, "sparkle", STARLIGHT, 40, 2)
	Effects.burst(Fountain.heart, "star", GOLD, 1, 1.6)
	tween(light, 0.25, { Size = UDim2.fromScale(1, 1) }, STYLE.Quad)
	task.wait(1.5)

	tween(light, RETURNS, { Size = UDim2.fromScale(0, 0) }, STYLE.Sine)
	Effects.expire(light:FindFirstAncestorWhichIsA("Attachment"), RETURNS)
	World.awake = true
	World.dim(false, RETURNS)
	Fountain.excite(1.4)
	change(list, false, RETURNS)
	look(HOME, 2.6, STYLE.Sine, DIRECTION.InOut)
	Audio.play("result.level")
	task.wait(RETURNS + FADE + 0.9)

	Audio.play("whoosh.big", 1, 0.7)
	ScreenFx.close(CURTAIN, COVER)
	text:Destroy()
	gui:Destroy()
	ScreenFx.bars(false)
	World.showBody(true)
	CameraRig.release()
	onEnd()
	ScreenFx.open(CURTAIN, COVER)
end
