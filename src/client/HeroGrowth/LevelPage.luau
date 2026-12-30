-- The level of a hero: what the next one costs, and what it does to their stats.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Gear = require(Data.Gear)
local Growth = require(Data.Growth)
local Images = require(Data.Images)
local Levels = require(Data.Levels)
local Client = script.Parent.Parent
local Audio = require(Client.Audio)
local CountUp = require(Client.CountUp)
local PlayerState = require(Client.PlayerState)
local UIKit = require(Client.UIKit)
local Parts = require(script.Parent.Parts)

local label, frame = UIKit.label, UIKit.frame
local INK, GOLD, WHITE, MUTED = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED
local RIGHT, MIDDLE = Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
local STEP = 10 -- levels that the bar holds, and that the second button buys
local TURN = 0.05 -- seconds from one value that turns over to the next one

-- One stat: how much it is, what of it comes from equipment, and what it will be a level later.
local function statBox(parent, i, stat)
	local phone = UIKit.onPhone()
	local height = phone and 56 or 64
	local column, row = (i - 1) % 2, (i - 1) // 2
	local box = frame(parent, { Name = stat, Position = UDim2.new(column / 2, column * 5, 0, row * (height + 8)), Size = UDim2.new(0.5, -5, 0, height), BackgroundColor3 = INK, BackgroundTransparency = 0.4, ZIndex = 5 - i })
	UIKit.round(box, 10)
	label(box, { Text = Gear.stats[stat].name, TextSize = 14, TextColor3 = MUTED, Position = UDim2.fromOffset(14, phone and 5 or 8), Size = UDim2.fromOffset(120, 17) })
	local worn = label(box, { TextSize = 14, TextColor3 = GOLD, TextXAlignment = RIGHT, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, phone and 5 or 8), Size = UDim2.fromOffset(140, 17) })
	local now = label(box, { Name = "Now", FontFace = UIKit.BOLD, TextSize = phone and 21 or 24, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(14, height - (phone and 17 or 22)), Size = UDim2.fromOffset(110, 28) })
	local after = label(box, { Name = "After", FontFace = UIKit.BOLD, TextSize = 17, TextColor3 = UIKit.GREEN, TextXAlignment = RIGHT, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, height - (phone and 30 or 35)), Size = UDim2.fromOffset(110, 28) })
	local share = Gear.stats[stat].share
	local function write(value) return share and `+{Gear.text(stat, value)}` or UIKit.commas(math.round(value)) end
	local scale = UIKit.new("UIScale", {}, now)
	local shown
	return function(value, bare, raised)
		local before = shown
		shown = value
		local function show()
			if shown ~= value or not box.Parent then return end
			worn.Text = value > bare and not share and `+{write(value - bare)} equipment` or ""
			after.Text = raised > value and `› {write(raised)}` or ""
			now.Text = write(value)
		end
		if not before or value <= before then return show() end
		-- They turn over one after another, each of them twice as big for a blink
		task.delay(0.12 + i * TURN, function()
			show()
			Audio.play("ui.run", 1 + 0.08 * i, 0.5)
			scale.Scale, now.TextColor3 = 2, UIKit.GREEN
			UIKit.tween(scale, 0.18, { Scale = 1 }, Enum.EasingStyle.Quad, nil, 0.07)
			UIKit.tween(now, 0.8, { TextColor3 = WHITE }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
	end
end

-- act(itemType, text) asks the server and returns whether it worked. say(text) tells the player something. glow(great)
-- lights up the hero. Returns a function that brings the page up to date.
return function(parent, id, act, say, glow)
	local phone = UIKit.onPhone()
	local level = label(parent, { Name = "Level", FontFace = UIKit.TITLE, TextSize = 34, Size = UDim2.fromOffset(240, 40) })
	local most = label(parent, { FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = MUTED, TextXAlignment = RIGHT, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 14), Size = UDim2.fromOffset(240, 20) })

	-- The bar holds ten levels and starts again after every tenth
	local low = label(parent, { FontFace = UIKit.BOLD, TextSize = 14, TextColor3 = MUTED, Position = UDim2.fromOffset(0, 46), Size = UDim2.fromOffset(26, 18) })
	local high = label(parent, { FontFace = UIKit.BOLD, TextSize = 14, TextColor3 = MUTED, TextXAlignment = RIGHT, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 46), Size = UDim2.fromOffset(26, 18) })
	local bar = frame(parent, { Name = "Bar", Position = UDim2.fromOffset(32, 49), Size = UDim2.new(1, -64, 0, 12), BackgroundColor3 = INK, BackgroundTransparency = 0.3 })
	UIKit.round(bar)
	local fill = frame(bar, { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = GOLD })
	UIKit.round(fill)
	local spark = UIKit.image(fill, { Image = Images.sparkle, ImageColor3 = GOLD, ImageTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(54, 54), ZIndex = 4 }) -- at its tip
	for i = 1, STEP - 1 do
		frame(bar, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(i / STEP, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = INK, BackgroundTransparency = 0.4, ZIndex = 2 })
	end

	local stats = frame(parent, { Name = "Stats", Position = UDim2.fromOffset(0, 78), Size = UDim2.new(1, 0, 0, 180), BackgroundTransparency = 1 })
	local boxes = {}
	for i, stat in Gear.statOrder do boxes[stat] = statBox(stats, i, stat) end

	local current -- the level that is shown
	local function buy(levels)
		local data = PlayerState.data
		local goal = math.min(Levels.heroMax(data.Level), current + levels)
		if data.Coins < Levels.heroCost(current, goal) then
			say("Not enough Coins. Won fights bring more.")
			return false
		end
		if act("HeroLevel", `{id}/{levels}`) then
			Audio.play("grow.level", 1 + 0.03 * (goal % STEP))
			glow(levels > 1 or goal % STEP == 0)
		end
		return true
	end
	local height = phone and 60 or 46
	local one, setOne
	one, setOne = Parts.priceButton(parent, { Name = "LevelUp", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(0.5, -8, 0, height) }, function()
		if not buy(1) then Parts.shake(one) end
	end)
	local ten, setTen
	ten, setTen = Parts.priceButton(parent, { Name = "LevelUpTen", AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.new(0.5, -8, 0, height), BackgroundColor3 = WHITE }, function()
		if not buy(STEP) then Parts.shake(ten) end
	end)
	local why = label(parent, { Name = "Why", FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = GOLD, TextWrapped = true, TextXAlignment = MIDDLE, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, height) })

	-- The bar shoots forward and a little too far. If a tenth level is passed it runs over its end first
	local function run(from, to)
		local base = to == Levels.max and to - STEP or to // STEP * STEP
		if from and base > from // STEP * STEP then
			UIKit.tween(fill, 0.16, { Size = UDim2.fromScale(1, 1) }).Completed:Wait()
			if current ~= to or not bar.Parent then return end -- meanwhile another level, or the page is closed
			task.spawn(Parts.shine, bar)
			UIKit.bump(bar)
			fill.Size = UDim2.fromScale(0, 1)
		end
		low.Text, high.Text = tostring(base), tostring(base + STEP)
		UIKit.tween(fill, from and 0.4 or 0.7, { Size = UDim2.fromScale((to - base) / STEP, 1) }, from and Enum.EasingStyle.Back or nil)
		if not from then return end
		fill.BackgroundColor3, spark.ImageTransparency = WHITE, 0
		UIKit.tween(fill, 0.5, { BackgroundColor3 = GOLD }, Enum.EasingStyle.Quad)
		UIKit.tween(spark, 0.5, { ImageTransparency = 1 }, Enum.EasingStyle.Quad)
	end

	return function()
		local data = PlayerState.data
		local before, now, limit = current, data.Levels[id] or 1, Levels.heroMax(data.Level)
		current = now
		task.spawn(CountUp, level, now, function(value) return `Level {math.round(value)}` end)
		most.Text = now == Levels.max and "Highest level" or `up to level {limit}`
		if before ~= now then task.spawn(run, before, now) end
		if before and before < now then
			level.TextColor3 = GOLD
			UIKit.tween(level, 0.9, { TextColor3 = WHITE })
			UIKit.bump(level)
		end

		local own, bare = Growth.build(data, id), Growth.build(data, id, now, {})
		local raised = now < limit and Growth.build(data, id, now + 1) or own
		for stat, show in boxes do show(Growth.stat(own, stat), Growth.stat(bare, stat), Growth.stat(raised, stat)) end

		local open = now < limit
		one.Visible, ten.Visible, why.Visible = open, open, not open
		why.Text = now == Levels.max and "Nobody can go any higher." or `That's as high as your own level allows.\nWin fights to reach level {data.Level + 1}.`
		if open then
			local goal = math.min(limit, now + STEP)
			local single, all = Levels.heroCost(now, now + 1), Levels.heroCost(now, goal)
			setOne("Level up", single, data.Coins >= single)
			setTen(`+{goal - now}`, all, data.Coins >= all)
		end
	end
end
