--[[
The wish: a star falls into the fountain, the camera dives after it (WishFall), every hero who answered steps out (WishReveal),
and in the end there are cards with everything (WishSummary). A hero who comes alone needs none: all of it is in their picture.
The server has already saved the results, so nothing that happens here can lose them.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Wishes = require(ReplicatedStorage.Shared.Data.Wishes)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local CharacterModels = require(script.Parent.CharacterModels)
local Fountain = require(script.Parent.Fountain)
local ScreenFx = require(script.Parent.ScreenFx)
local UIKit = require(script.Parent.UIKit)
local WishFall = require(script.Parent.WishFall)
local WishReveal = require(script.Parent.WishReveal)
local WishSummary = require(script.Parent.WishSummary)
local Wipe = require(script.Parent.Wipe)
local World = require(script.Parent.World)

local WishScene = {}

local new = UIKit.new
local WHITE, INK = UIKit.WHITE, UIKit.INK
local PHONE = Vector2.new(1180, 600) -- the size the texts are laid out for on phones

-- Brings in everyone who answered, the best last. They wait behind the underwater backdrop, where their textures load unseen.
-- 5-star heroes come twice: while one sees one of them, the other takes the pose for the next picture.
local function gather(results, cast)
	local heroes, bodies = {}, {}
	local function bring(id)
		local actor = CharacterModels.create(id)
		actor.model.Parent = cast
		actor.outline.Enabled = false -- it would show through the backdrop
		actor:soften()
		actor:start()
		table.insert(bodies, actor)
		return actor
	end
	for _, result in results do
		if result.kind == "Character" then
			table.insert(heroes, { result = result, actor = bring(result.id), twin = result.rarity == 5 and bring(result.id) or nil })
			Audio.prepare(false, { result.id })
		end
	end
	table.sort(heroes, function(a, b) return a.result.rarity < b.result.rarity end)
	for i, actor in bodies do actor:place(CFrame.new(WishFall.DEPTHS + Vector3.new((i - (#bodies + 1) / 2) * 7, 0, -190))) end
	return heroes
end

-- Shows what a wish gave and waits until the player has seen it. The camera must already be taken with CameraRig.take().
-- Returns the function that takes the last picture away.
function WishScene.play(results)
	local best = 2
	for _, result in results do best = math.max(best, result.rarity) end
	local sets, cast = new("Folder", { Name = "WishScenery" }, workspace), new("Folder", { Name = "WishHeroes" }, workspace)
	local root, gui = UIKit.screen("WishScene", 40, PHONE)
	local clicked = false
	local function pressed()
		local was = clicked
		clicked = false
		return was
	end
	local catcher = new("TextButton", { Name = "Next", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, root)
	catcher.Activated:Connect(function() clicked = true end)

	local skipButton, filmThread, leave
	local over = false -- whether the film has come to its end, or was skipped
	-- Takes away what belongs to the film
	local function tidy()
		skipButton:Destroy()
		sets:Destroy()
		cast:Destroy()
		for _, piece in root:GetChildren() do
			if piece:IsA("GuiObject") and piece ~= catcher then piece:Destroy() end
		end
		ScreenFx.bars(false)
		ScreenFx.mood(nil, 0)
		Audio.duck(1, 1)
		WishFall.clear(false)
		Fountain.hush(false)
		World.dim(false, 0)
		World.clear(false)
		CameraRig.key = 0
	end
	local function finish()
		over = true
		tidy()
		leave = WishSummary(root, results, best, pressed)
	end
	local color = Wishes.colors[best]
	local STRIPES = best < 4 and Wipe.WATER or { Wipe.dark({ deep = color }, 0.6), color, color:Lerp(WHITE, 0.7) }
	local function skip()
		if over then return end
		if not skipButton.Visible then -- the last picture says everything already
			clicked = true
			return
		end
		over = true
		task.cancel(filmThread)
		Wipe.play(STRIPES, finish, false, true)
	end

	local film = { root = root, sets = sets, pressed = pressed, single = #results == 1 and results[1].kind == "Character" }
	function film.cut(colors, change, star)
		local there = false
		local function now()
			if not over then change() end
			there = true
		end
		if star then task.spawn(ScreenFx.sweep, colors, now) else Wipe.play(colors, now) end -- not in the thread that may be skipped
		while not there do task.wait() end
	end

	local phone = UIKit.onPhone()
	skipButton = UIKit.textButton(root, { Name = "Skip", Text = "Skip", TextSize = 16, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -36, 0, math.max(UIKit.topbar(root), 62) + (phone and 4 or 14)), Size = phone and UDim2.fromOffset(120, 60) or UDim2.fromOffset(92, 40), BackgroundColor3 = INK, BackgroundTransparency = 0.3, TextColor3 = WHITE, ZIndex = 10 }, skip)
	film.skip = skipButton
	local keys = UIKit.keys({ Next = { Enum.KeyCode.Space, Enum.KeyCode.Return, Enum.KeyCode.ButtonA }, Skip = { Enum.KeyCode.Backspace, Enum.KeyCode.ButtonB } }, 5000, function(name)
		if name == "Next" or over then clicked = true else skip() end
	end)

	ScreenFx.bars(true)
	filmThread = task.spawn(function()
		local ok, problem = xpcall(function()
			local heroes = gather(results, cast)
			WishFall.play(film, best)
			local takeAway = function() end
			for i, entry in heroes do takeAway = WishReveal.show(film, entry, i, takeAway) end
		end, debug.traceback)
		if not ok then warn("Wish animation error: " .. problem) end
		if ok and film.single then
			over, leave = true, tidy
		else
			film.cut(STRIPES, finish)
		end
	end)
	while not leave do task.wait() end
	return function()
		leave()
		keys:Destroy()
		gui:Destroy()
	end
end

return WishScene
