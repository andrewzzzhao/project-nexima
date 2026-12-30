--[[
The heroes who answer a wish step out one after another. Every 4-star hero has a picture of their own (see WishEntrances), and
after a moment the next one follows without a click. A 5-star hero comes with a falling star: it lands, one sees them from behind
before something grand, then their eyes, and from there the camera draws back, and they fill the whole picture for as long as the
player likes.

film = { root, sets, pressed, cut, single, skip }: the screen, the folder for scenery, whether the player has clicked since it was
last asked, cut(colors, change, star), which waits until change has happened behind stripes or behind a star that flies past,
whether it was a wish for one, and the button that skips. If they come alone, everything one wants to know is in their last
picture, and it stays until the player clicks.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Characters = require(Data.Characters)
local Colors = require(Data.Colors)
local Wishes = require(Data.Wishes)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local Drape = require(script.Parent.Drape)
local Effects = require(script.Parent.Effects)
local ScreenFx = require(script.Parent.ScreenFx)
local UIKit = require(script.Parent.UIKit)
local WishCard = require(script.Parent.WishCard)
local WishEntrances = require(script.Parent.WishEntrances)
local WishPlaces = require(script.Parent.WishPlaces)
local WishPoses = require(script.Parent.WishPoses)
local Wipe = require(script.Parent.Wipe)

local v3, up = Vector3.new, Vector3.yAxis
local WHITE, INK = UIKit.WHITE, UIKit.INK
local STYLE, DIRECTION = Enum.EasingStyle, Enum.EasingDirection

local FIRST = v3(0, 3000, 11000) -- where the first of them steps out
local NEXT = v3(0, 0, 700) -- from there to where the next one does: fire and lightning outlast the picture they were made for
local HALL = v3(900, 0, 0) -- from there to where one sees the eyes of a 5-star hero
local GOLDEN = Wishes.colors[5]
local BACK = { Astra = "rise", Orion = "draws", Celeste = "reach" } -- what they do while one sees them from behind
local BEHIND = { v3(2.6, 3.2, -9.6), v3(-0.6, 4.6, 0), 50, v3(2, 3, -10.6), v3(-0.6, 5, 0) }
-- The eyes of a 5-star hero, seen from their head. Then the camera draws back from there to where they are as tall as the picture,
-- beside their name, and comes a little closer again
local EYES = { v3(0.55, 0.05, -6.9), v3(0.72, -0.32, 0), 27, v3(0.5, 0.05, -6.3), v3(0.66, -0.26, 0) }
local POSTER, CLOSER = { v3(1.75, 3.5, -6.8), v3(1.8, 4.1, 0), 41 }, 0.06
local DRAWS_BACK = 0.5
local ACTS = { { "poster", 3 }, { "again", 4.6 } } -- what they do there, in turns, and how long that takes
local WIND = v3(-7, 1.6, 3) -- that blows through that picture now and then
local KEY = 0.9 -- how bright the lamp beside the camera is for their faces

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

-- A view of a place: { from, at, fov, from, at } or as in WishPlaces, seen from a point. side: -1 turns left and right around.
local function film3(view, middle, seconds, side)
	local function at(i) return middle + view[i] * v3(side or 1, 1, 1) end
	CameraRig.pan({ at(1), at(2), view[3] }, { at(4), at(5), view[3] }, seconds, STYLE.Sine, DIRECTION.Out)
end

-- Stays until the player wants to go on. step is called in every frame.
local function stay(film, step)
	local began, more = os.clock(), nil
	repeat
		step()
		if not more and os.clock() > began + 1.3 then more = WishCard.more(film.root, 26, true) end
		task.wait()
	until film.pressed() and os.clock() > began + 0.5 -- whoever still clicks because of the pictures before shall not miss this one
	if more then more:Destroy() end
	Audio.play("ui.confirm")
end

-- Their name. The black bars open for this picture, and if it is the last one, there is nothing left to skip.
local function introduce(film, entry, def, colors, grand, right)
	ScreenFx.bars(false)
	film.skip.Visible = not film.single
	return WishCard.name(film.root, def, colors, entry.result, grand, right)
end

local function fourStar(film, entry, def, colors, before)
	local hero, plan = entry.actor, nil
	film.cut(Wipe.colors(def), function()
		before()
		film.sets:ClearAllChildren()
		ScreenFx.bars(true)
		local place = WishPlaces.new(def.id, colors, entry.stage, film.sets)
		if not place.plan.water then place:pool(colors.color, 15, 0.8) end
		CameraRig.key = KEY
		plan = WishEntrances.play(hero, place, colors.color)
		hero.outline.Enabled = true
	end)
	Audio.play("wish.step")
	local quick = wait(film, plan.named)
	Audio.play("wish.hero")
	local card = introduce(film, entry, def, colors, film.single, plan.right)
	if film.single then
		local due = os.clock() + 2.6
		stay(film, function()
			if os.clock() < due then return end
			due = os.clock() + (WishPoses.has(def.id, "again") and WishPoses.play(hero, "again") or math.huge)
		end)
	else
		wait(film, quick and 0.5 or entry.result.copies == 1 and 1.9 or 1.2)
	end
	CameraRig.key = 0
	return card
end

-- They take their place in the picture that stays, and go on acting there until the player has seen enough. The camera never
-- stands still.
local function poster(hero, middle, view)
	local from, at, fov = middle + view[1], middle + view[2], view[3]
	CameraRig.look(from, at, fov, DRAWS_BACK, STYLE.Quint)
	local i, due, gust, closer = 0, 0, 0.3, DRAWS_BACK
	local began = os.clock()
	return function()
		local now = os.clock() - began
		if now >= due then
			local act = ACTS[i % #ACTS + 1]
			i += 1
			due = now + act[2]
			WishPoses.play(hero, act[1])
		end
		if now >= gust then
			gust = now + 2.6
			Drape.gust(hero.model, WIND, 1.8)
		end
		if closer and now >= closer then
			closer = nil
			CameraRig.look(from:Lerp(at, CLOSER), at, fov, 9, STYLE.Sine)
		end
	end
end

local function fiveStar(film, entry, def, colors, before)
	local hero, twin, stage, hall = entry.actor, entry.twin, entry.stage, entry.stage + HALL
	local place, home, plan
	film.cut({ INK, GOLDEN, GOLDEN:Lerp(WHITE, 0.7) }, function()
		before()
		film.sets:ClearAllChildren()
		ScreenFx.bars(true)
		place = WishPlaces.new(def.id, colors, stage, film.sets)
		plan = place.plan
		home = WishPlaces.new(plan.close or def.id, colors, hall, film.sets, true)
		twin:place(CFrame.new(hall))
		twin.outline.Enabled = true
		CameraRig.pan({ stage + v3(4.4, 2.4, -17), stage + v3(-3, 11, 8), 54 }, { stage + v3(4, 2.4, -15), stage + v3(-0.4, 3.4, 0), 52 }, 0.62, STYLE.Quad, DIRECTION.In)
	end, true)

	-- The star
	Audio.duck(0.3, 0.3)
	Audio.play("wish.meteor")
	Effects.meteor(stage + v3(-42, 44, 14), stage + up, GOLDEN, 3.2, 0.5)
	ScreenFx.impact()
	Audio.play("wish.land")
	hero:place(CFrame.new(stage) * turned(180 + plan.turn * 0.4))
	hero:play(BACK[def.id] or "gaze", true, true)
	hero.outline.Enabled = true
	place:pool(GOLDEN, 24, 1.3)
	if plan.dark then Effects.pillar(stage + v3(0, 0, 5), GOLDEN, 11, 60, 0.4, 0.4) end
	if plan.land then plan.land(place) end
	task.wait(0.1)

	-- From behind, before what is grand. What the star has pushed away tears at their hair and clothes
	CameraRig.shake = 1.4
	for i = 0, 1 do Effects.shockwave(stage + up * (0.12 + i * 0.08), GOLDEN, 24 + i * 16, 0.6 + i * 0.25) end
	Effects.dustRing(stage, 9, 0.6, 12, plan.column:Lerp(WHITE, 0.3))
	Drape.gust(hero.model, v3(3, 6, -19), 0.9)
	film3(plan.behind or BEHIND, stage, 0.6)
	local quick = wait(film, 0.34)
	WishPoses.play(twin, "near", true)
	quick = wait(film, 0.16) or quick

	-- Their eyes
	Audio.play("wish.eyes")
	CameraRig.key = KEY
	film3(EYES, v3(hall.X, twin.model.Head.Position.Y, hall.Z), 0.9, home.plan.side)
	home:pool(plan.column:Lerp(WHITE, 0.2), 18, 0.8)
	if home.plan.near then home.plan.near(home, twin) end
	wait(film, quick and 0.5 or 0.85)

	-- All of them
	Audio.duck(1, 2)
	Audio.play("wish.grand")
	local act = poster(twin, hall, home.plan.poster or POSTER)
	act()
	if home.plan.last then home.plan.last(home) end
	local card = introduce(film, entry, def, colors, true, home.plan.side == -1)
	stay(film, act)
	CameraRig.key = 0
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
