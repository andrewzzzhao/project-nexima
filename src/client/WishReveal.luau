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

local FIRST = v3(0, 3000, 11000) -- where the first of them steps out
local NEXT = v3(0, 0, 700) -- from there to where the next one does: fire and lightning outlast the picture they were made for
local HALL = v3(900, 0, 0) -- from there to where one sees the eyes of a 5-star hero
local GOLDEN = Wishes.colors[5]
local BACK = { Astra = "rise", Orion = "draws", Celeste = "reach" } -- what they do while one sees them from behind
local BEHIND = { v3(2.6, 3.2, -9.6), v3(-0.6, 4.6, 0), 50, v3(2, 3, -10.6), v3(-0.6, 5, 0) }
local NEAR = { v3(-0.9, 0.2, -9.9), v3(2.45, 0.05, 0), 42, v3(-0.6, 0.25, -9.1), v3(2.25, 0.15, 0) } -- half of them, with their weapon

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
	image(card, { Image = Images.band, ImageColor3 = Wipe.dark(colors, 0.35), ImageTransparency = 0.12, ScaleType = Enum.ScaleType.Stretch, Position = UDim2.fromOffset(-100, 42), Size = UDim2.fromOffset(700, 122) })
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

local function fourStar(film, entry, def, colors, before)
	local hero, result, stage, place = entry.actor, entry.result, entry.stage, nil
	film.cut(Wipe.colors(def), function()
		before()
		film.sets:ClearAllChildren()
		place = WishPlaces.new(def.id, colors, stage, film.sets)
		if not place.plan.water then place:pool(colors.color, 15, 0.8) end
		hero:place(CFrame.new(stage) * turned(place.plan.turn))
		hero:play("turn", true, true)
		hero.outline.Enabled = true
		film3(place.plan.enter, stage, 0.9)
	end)
	Audio.play("wish.step")
	local quick = wait(film, 0.5)
	hero:play("portrait", true)
	quick = wait(film, place.plan.beat or 0.14) or quick

	film3(NEAR, v3(stage.X, hero.model.Head.Position.Y, stage.Z), 1.6)
	Audio.play("wish.hero")
	local card = nameCard(film.root, def, colors, result)
	wait(film, quick and 0.4 or result.copies == 1 and 1.9 or 1.15)
	return card
end

local function fiveStar(film, entry, def, colors, before)
	local hero, twin, stage, hall = entry.actor, entry.twin, entry.stage, entry.stage + HALL
	local place, eyes, plan
	film.cut({ INK, GOLDEN, GOLDEN:Lerp(WHITE, 0.7) }, function()
		before()
		film.sets:ClearAllChildren()
		place = WishPlaces.new(def.id, colors, stage, film.sets)
		eyes = WishPlaces.new("", colors, hall, film.sets)
		plan = place.plan
		eyes:column(plan.column, 6, 0.4)
		twin:place(CFrame.new(hall) * turned(plan.eyes.turn or plan.turn))
		twin.outline.Enabled = true
		CameraRig.pan({ stage + v3(4.4, 2.4, -17), stage + v3(-3, 11, 8), 54 }, { stage + v3(4, 2.4, -15), stage + v3(-0.4, 3.4, 0), 52 }, 0.62, STYLE.Quad, DIRECTION.In)
	end, true)

	-- The star
	Audio.duck(0.3, 0.3)
	Audio.play("wish.meteor")
	Effects.meteor(stage + v3(-44, 50, 40), stage + up, GOLDEN, 2.2, 0.5)
	ScreenFx.impact()
	Audio.play("wish.land")
	hero:place(CFrame.new(stage) * turned(180 + plan.turn * 0.4))
	hero:play(BACK[def.id] or "gaze", true, true)
	hero.outline.Enabled = true
	local pool = place:pool(GOLDEN, 24, 1.3)
	if plan.dark then Effects.pillar(stage + v3(0, 0, 5), GOLDEN, 11, 60, 0.4, 0.4) end
	task.wait(0.13)

	-- From behind, before what is grand
	CameraRig.shake = 1.4
	for i = 0, 1 do Effects.shockwave(stage + up * (0.12 + i * 0.08), GOLDEN, 24 + i * 16, 0.6 + i * 0.25) end
	film3(plan.behind or BEHIND, stage, 0.95)
	local quick = wait(film, 0.62)
	twin:play(twin.acts.near and "near" or "portrait", true, true)
	quick = wait(film, 0.2) or quick

	-- Their eyes
	Audio.play("wish.eyes")
	film3(plan.eyes, v3(hall.X, twin.model.Head.Position.Y, hall.Z), 1.1)
	hero:place(CFrame.new(stage) * turned(plan.turn))
	pool:Destroy()
	place:pool(plan.column:Lerp(WHITE, 0.2), 18, 0.8)
	place:column(plan.column, 7, 0.4)
	wait(film, quick and 0.4 or 0.75)
	hero:play(hero.acts.arrive and "arrive" or "victory", true, true)
	task.wait(0.22)

	-- All of them
	Audio.duck(1, 2)
	hero:cut()
	if plan.last then plan.last(place) end
	Audio.play("wish.grand")
	CameraRig.pan({ stage + v3(1.4, 3.4, -10), stage + v3(2.8, 3.7, 0), 46 }, { stage + v3(1.8, 3.5, -12.2), stage + v3(3.4, 3.6, 0), 46 }, 1.4, STYLE.Quint)
	local card = nameCard(film.root, def, colors, entry.result, true)
	wait(film, 0.5)
	while not film.pressed() do task.wait() end
	Audio.play("ui.confirm")
	return card
end

-- Shows one hero, { actor, twin, result }. before is called as soon as nothing can be seen any more of what was there: it takes
-- away whoever came last. Returns the function that does the same for this hero, who is the i-th.
function WishReveal.show(film, entry, i, before)
	local def = Characters[entry.result.id]
	entry.stage = FIRST + NEXT * (i - 1)
	local card = (entry.twin and fiveStar or fourStar)(film, entry, def, Colors(def), before)
	return function()
		card:Destroy()
		entry.actor.model:Destroy()
		if entry.twin then entry.twin.model:Destroy() end
	end
end

return WishReveal
