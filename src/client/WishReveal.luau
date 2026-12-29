--[[
The heroes who answer a wish step out one after another. A 4-star hero comes in two pictures: where they are, and their face
and weapon. After that the next one follows by themselves. A 5-star hero comes with a falling star in four: it lands, one sees
them from behind before something grand, then their eyes, and then all of them for as long as the player likes.

film = { root, sets, pressed, cut }: the screen, the folder for scenery, whether the player has clicked since it was last asked,
and cut(colors, change, star), which waits until change has happened behind stripes or behind a star that flies past.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Awakenings = require(Data.Awakenings)
local Characters = require(Data.Characters)
local Colors = require(Data.Colors)
local Images = require(Data.Images)
local Wishes = require(Data.Wishes)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local Effects = require(script.Parent.Effects)
local ScreenFx = require(script.Parent.ScreenFx)
local UIKit = require(script.Parent.UIKit)
local WishPlaces = require(script.Parent.WishPlaces)
local Wipe = require(script.Parent.Wipe)

local new, label, image, frame, tween = UIKit.new, UIKit.label, UIKit.image, UIKit.frame, UIKit.tween
local v3, up = Vector3.new, Vector3.yAxis
local WHITE, INK, GOLD = UIKit.WHITE, UIKit.INK, UIKit.GOLD
local CENTER, MIDDLE = Vector2.new(0.5, 0.5), Enum.TextXAlignment.Center
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection

local STAGE = v3(0, 3000, 11000) -- where they step out
local HALL = v3(900, 3000, 11000) -- where one sees the eyes of a 5-star hero
local GOLDEN = Wishes.colors[5]
local BACK = { Astra = "rise", Orion = "draws", Celeste = "reach" } -- what they do while one sees them from behind
local NEAR = { v3(-0.9, 0.05, -8.4), v3(2.2, -0.45, 0), 42, v3(-0.6, 0.1, -7.5), v3(2, -0.35, 0) } -- a view of half of them, seen from below their head

local WishReveal = {}

-- Waits some seconds. A click ends that at once.
local function wait(film, seconds)
	local ends = os.clock() + seconds
	while os.clock() < ends do
		if film.pressed() then return true end
		task.wait()
	end
	return false
end

local function turned(degrees) return CFrame.Angles(0, math.rad(degrees), 0) end

-- A view of a place: { from, at, fov, from, at } or as in WishPlaces, seen from a point.
local function film3(view, middle, seconds)
	CameraRig.pan({ middle + view[1], middle + view[2], view[3] }, { middle + view[4], middle + view[5], view[3] }, seconds, STYLE.Sine, DIRECTION.Out)
end

-- Who it is, on the left. grand: for a 5-star hero, with everything that one may want to know.
local function nameCard(root, def, colors, result, grand)
	local card = frame(root, { Name = "Reveal", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.56) + UDim2.fromOffset(70, 0), Size = UDim2.fromOffset(620, 300), BackgroundTransparency = 1 })
	image(card, { Image = Images.band, ImageColor3 = colors.deep:Lerp(INK, 0.35), ImageTransparency = 0.12, ScaleType = Enum.ScaleType.Stretch, Position = UDim2.fromOffset(-100, 42), Size = UDim2.fromOffset(700, 122) })
	image(card, { Image = Images[def.element], ImageColor3 = colors.color:Lerp(WHITE, 0.35), Position = UDim2.fromOffset(0, 58), Size = UDim2.fromOffset(88, 88) })
	UIKit.outlined(label(card, { Text = def.name, FontFace = UIKit.TITLE, TextSize = #def.name > 9 and 70 or 82, Position = UDim2.fromOffset(110, 46), Size = UDim2.fromOffset(500, 84) }), 3)
	UIKit.outlined(label(card, { Text = def.title, FontFace = UIKit.BOLD, TextSize = 22, TextColor3 = GOLD, Position = UDim2.fromOffset(114, 126), Size = UDim2.fromOffset(500, 28) }))
	UIKit.glide(card, -260, 0)

	local level = Awakenings.level(result.copies)
	local awakening = not result.gems and Awakenings.of(result.id)[level]
	local text = result.gems and `Fully awakened · +{result.gems} Gems` or awakening and `Awakening {level}: {awakening.name}` or "New hero!"
	local tag = label(card, { Text = text, FontFace = UIKit.BOLD, TextSize = 17, TextColor3 = INK, TextXAlignment = MIDDLE, BackgroundTransparency = 0, BackgroundColor3 = GOLD, Position = UDim2.fromOffset(2, 218), Size = UDim2.fromOffset(0, 32), AutomaticSize = Enum.AutomaticSize.X })
	new("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, tag)
	UIKit.round(tag)
	UIKit.glide(tag, -520, 0, 0.12)
	if grand then
		if awakening then UIKit.outlined(label(card, { Text = awakening.text, FontFace = UIKit.BOLD, TextSize = 17, TextColor3 = GOLD, Position = UDim2.fromOffset(4, 292), Size = UDim2.fromOffset(640, 26) })) end
		UIKit.outlined(label(card, { Text = `“{def.line}”`, FontFace = UIKit.BOLD, TextSize = 20, Position = UDim2.fromOffset(4, 258), Size = UDim2.fromOffset(600, 28) }))
	end
	for i = 1, def.rarity do
		local star = image(card, { Image = Images.star, ImageColor3 = GOLD, AnchorPoint = CENTER, Position = UDim2.fromOffset(24 + (i - 1) * 42, 188), Size = UDim2.new() })
		tween(star, 0.3, { Size = UDim2.fromOffset(38, 38) }, STYLE.Back, nil, 0.1 + i * 0.07)
		task.delay(0.1 + i * 0.07, Audio.play, "ping", Audio.tone(i), 0.8)
	end
	return card
end

local function fourStar(film, hero, def, colors, result, begins)
	local place
	film.cut(Wipe.colors(def), function()
		begins()
		film.sets:ClearAllChildren()
		place = WishPlaces.new(def.id, colors, STAGE, film.sets)
		place:pool(colors.color, 15, 0.8)
		hero:place(CFrame.new(STAGE) * turned(place.plan.turn))
		hero:play("turn", true, true)
		hero.outline.Enabled = true
		film3(place.plan.enter, STAGE, 0.9)
	end)
	Audio.play("wish.step")
	local quick = wait(film, 0.5)
	hero:play("portrait", true)
	quick = wait(film, 0.14) or quick

	film3(NEAR, v3(STAGE.X, hero.model.Head.Position.Y, STAGE.Z), 1.6)
	Audio.play("wish.hero")
	local card = nameCard(film.root, def, colors, result)
	wait(film, quick and 0.4 or result.copies == 1 and 1.9 or 1.15)
	return card
end

local function fiveStar(film, hero, twin, def, colors, result, begins)
	local place, eyes
	film.cut({ INK, GOLDEN, GOLDEN:Lerp(WHITE, 0.7) }, function()
		begins()
		film.sets:ClearAllChildren()
		place = WishPlaces.new(def.id, colors, STAGE, film.sets)
		eyes = WishPlaces.new("", colors, HALL, film.sets)
		eyes:column(place.plan.column, 6, 0.4)
		twin:place(CFrame.new(HALL) * turned(place.plan.turn))
		twin:play("portrait", true, true)
		twin:stop(9) -- with closed eyes, until it is their turn
		twin.outline.Enabled = true
		CameraRig.pan({ STAGE + v3(4.4, 2.4, -17), STAGE + v3(-3, 14, 8), 58 }, { STAGE + v3(4, 2.4, -15), STAGE + v3(-0.4, 3.4, 0), 52 }, 0.62, STYLE.Quad, DIRECTION.In)
	end, true)

	-- The star
	Audio.duck(0.3, 0.3)
	Audio.play("wish.meteor")
	Effects.meteor(STAGE + v3(-40, 58, 36), STAGE + up, GOLDEN, 2.2, 0.5)
	ScreenFx.impact()
	Audio.play("wish.land")
	hero:place(CFrame.new(STAGE) * turned(180 + place.plan.turn * 0.4))
	hero:play(BACK[def.id] or "gaze", true, true)
	hero.outline.Enabled = true
	place:pool(place.plan.column, 20, 0.9)
	task.wait(0.13)

	-- From behind, before what is grand
	CameraRig.shake = 1.4
	for i = 0, 1 do Effects.shockwave(STAGE + up * (0.12 + i * 0.08), GOLDEN, 24 + i * 16, 0.6 + i * 0.25) end
	CameraRig.pan({ STAGE + v3(2.6, 3.2, -9.6), STAGE + v3(-0.6, 4.6, 0), 50 }, { STAGE + v3(2, 3, -10.6), STAGE + v3(-0.6, 5, 0), 50 }, 0.95, STYLE.Quad)
	local quick = wait(film, 0.62)
	twin:play("portrait", true, true)
	quick = wait(film, 0.2) or quick

	-- Their eyes
	Audio.play("wish.eyes")
	film3(NEAR, v3(HALL.X, twin.model.Head.Position.Y, HALL.Z), 1.1)
	hero:place(CFrame.new(STAGE) * turned(place.plan.turn))
	place:column(place.plan.column, 7, 0.4)
	wait(film, quick and 0.4 or 0.75)
	hero:play("victory", true, true)
	task.wait(0.22)

	-- All of them
	Audio.duck(1, 2)
	Audio.play("wish.grand")
	CameraRig.pan({ STAGE + v3(1.4, 3.4, -10), STAGE + v3(2.8, 3.7, 0), 46 }, { STAGE + v3(1.8, 3.5, -12.2), STAGE + v3(3.4, 3.6, 0), 46 }, 1.4, STYLE.Quint)
	local card = nameCard(film.root, def, colors, result, true)
	wait(film, 0.5)
	while not film.pressed() do task.wait() end
	Audio.play("ui.confirm")
	return card
end

-- Shows one hero, { actor, twin, result }. begins is called when nothing can be seen any more of what was there before. Returns
-- their name on the screen, which has to go when the next picture begins.
function WishReveal.show(film, entry, begins)
	local result = entry.result
	local def = Characters[result.id]
	if entry.twin then return fiveStar(film, entry.actor, entry.twin, def, Colors(def), result, begins) end
	return fourStar(film, entry.actor, def, Colors(def), result, begins)
end

return WishReveal
