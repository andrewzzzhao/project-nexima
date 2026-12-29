--[[
The wishing fountain's screen: who can answer, what a wish costs, how close the guarantees are and all the odds.
Everything shown here is read from Data.Wishes, which the server rolls with too.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Data = Shared.Data
local Awakenings = require(Data.Awakenings)
local Characters = require(Data.Characters)
local Colors = require(Data.Colors)
local Elements = require(Data.Elements)
local Images = require(Data.Images)
local Items = require(Data.Items)
local Wishes = require(Data.Wishes)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local CharacterModels = require(script.Parent.CharacterModels)
local Fountain = require(script.Parent.Fountain)
local Menus = require(script.Parent.Menus)
local PlayerState = require(script.Parent.PlayerState)
local UIKit = require(script.Parent.UIKit)
local Warmup = require(script.Parent.Warmup)
local Wipe = require(script.Parent.Wipe)
local WishPoses = require(script.Parent.WishPoses)
local WishScene = require(script.Parent.WishScene)
local World = require(script.Parent.World)

local new, label, image, frame = UIKit.new, UIKit.label, UIKit.image, UIKit.frame
local round, stroke = UIKit.round, UIKit.stroke
local INK, GOLD, WHITE, MUTED = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED
local CENTER = Vector2.new(0.5, 0.5)
local MIDDLE, RIGHT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

-- The views on the fountain, and where the 5-star heroes stand in them: two at its edge, or a featured hero alone and close
local VIEW = { Vector3.new(-3, 5, 41), Vector3.new(-7.5, 7.4, 0), 46 }
local SPOTS = {
	CFrame.lookAt(Vector3.new(-2.4, 0.1, 19), Vector3.new(-4, 0.1, 41)),
	CFrame.lookAt(Vector3.new(5.9, 0.1, 19), Vector3.new(-3, 0.1, 41)),
}
local LOWER = Vector3.yAxis * 2.4 -- on phones one looks so much further down at the two, because the buttons take more of the height
local FEATURED_VIEW = { Vector3.new(-1, 3, 36.5), Vector3.new(-2.35, 3.22, 20.6), 46 } -- so low that her feet are above the buttons
local FEATURED_SPOT = CFrame.lookAt(Vector3.new(1.9, 0.1, 25), Vector3.new(-1, 0.1, 36.5))
local FEATURED_KEY = 0.5 -- the lamp beside the camera, for a face that has the evening sky behind it
local FIRST, EVERY = 0.6, 5 -- seconds until one of them does something, and from one time to the next

local WIDTH = 456 -- of everything on the left side

-- The paper cranes of the plaza like to sit where this page is in the picture, and would shine through its dark side.
local function showCranes(on)
	for _, piece in workspace.Cranes:GetChildren() do piece.LocalTransparencyModifier = on and 0 or 1 end
end

local function percent(chance)
	return (string.gsub(string.format("%.2f", chance * 100), "%.?0+$", "")) .. "%"
end

-- What a star rating can bring on a banner, with the chance of each.
local function possible(banner, rarity)
	local pool, rate, list = Wishes.pool[rarity], Wishes.rates[rarity], {}
	if rarity == 5 and banner.featured then
		table.insert(list, { id = banner.featured, chance = rate * Wishes.featuredChance })
		rate *= 1 - Wishes.featuredChance
	end
	for _, id in pool do table.insert(list, { id = id, chance = rate / #pool }) end
	return list
end

---- Pieces of the screen

-- A tab for every banner. Returns a function that marks the open one.
local function bannerTabs(parent, onPressed)
	local width = (WIDTH - 12 * (#Wishes.banners - 1)) / #Wishes.banners
	local marks = {}
	for i, banner in Wishes.banners do
		local tab = new("TextButton", { Name = banner.id, Position = UDim2.fromOffset((i - 1) * (width + 12), 0), Size = UDim2.fromOffset(width, 48), Text = "" }, parent)
		round(tab, 12)
		local edge = stroke(tab, GOLD, 1.5)
		local name = label(tab, { Text = banner.name, FontFace = UIKit.BOLD, TextSize = 16, Position = UDim2.fromOffset(14, 5), Size = UDim2.new(1, -18, 0, 20) })
		local note = label(tab, { Text = banner.featured and "Limited · no end date" or "Always open", TextSize = 13, Position = UDim2.fromOffset(14, 26), Size = UDim2.new(1, -18, 0, 16) })
		UIKit.pressable(tab, function() onPressed(banner) end)
		marks[banner] = function(open)
			tab.BackgroundColor3, tab.BackgroundTransparency = open and GOLD or INK, open and 0 or 0.3
			edge.Transparency = open and 0 or 0.55
			name.TextColor3, note.TextColor3 = open and INK or WHITE, open and INK or MUTED
		end
	end
	return function(open)
		for banner, mark in marks do mark(banner == open) end
	end
end

-- The hero of a limited banner. promised: the next 5-star hero is them for sure.
local function featuredCard(parent, id, copies, promised)
	local def = Characters[id]
	local colors = Colors(def)
	local card = frame(parent, { Name = id, Position = UDim2.fromOffset(0, 12), Size = UDim2.fromOffset(WIDTH, 152), BackgroundColor3 = WHITE })
	round(card, 16)
	stroke(card, GOLD, 2, 0.2)
	new("UIGradient", { Rotation = 12, Color = ColorSequence.new(colors.color, colors.deep:Lerp(INK, 0.55)), Transparency = NumberSequence.new(0.05, 0.25) }, card)
	image(card, { Image = Images.portraits[id], AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromOffset(160, 160) })
	UIKit.outlined(label(card, { Text = def.name, FontFace = UIKit.TITLE, TextSize = 32, Position = UDim2.fromOffset(166, 10), Size = UDim2.fromOffset(230, 36) }))
	image(card, { Image = Images[def.element], ImageColor3 = Elements[def.element].color, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 12), Size = UDim2.fromOffset(30, 30) })
	label(card, { Text = def.title, FontFace = UIKit.BOLD, TextSize = 14, TextColor3 = GOLD, Position = UDim2.fromOffset(168, 45), Size = UDim2.fromOffset(274, 18) })
	UIKit.stars(card, def.rarity, 16, { Position = UDim2.fromOffset(166, 67) })
	label(card, { Text = copies and `Awakening {Awakenings.level(copies)}/{Awakenings.max}` or `{def.element} · {def.role}`, FontFace = UIKit.BOLD, TextSize = 13, TextXAlignment = RIGHT, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -15, 0, 66), Size = UDim2.fromOffset(150, 18) })
	label(card, { Text = promised and `Your next 5-star hero is {def.name}` or `{percent(Wishes.featuredChance)} of 5-star heroes are {def.name}`, FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = promised and GOLD or WHITE, Position = UDim2.fromOffset(168, 104), Size = UDim2.fromOffset(276, 22) })
end

local function heroRow(parent, order, id, copies)
	local def = Characters[id]
	local row = frame(parent, { Name = id, Position = UDim2.fromOffset(0, (order - 1) * 79 + 12), Size = UDim2.fromOffset(WIDTH, 66), BackgroundColor3 = WHITE })
	round(row, 14)
	stroke(row, GOLD, 1.5, 0.3)
	new("UIGradient", { Color = ColorSequence.new(Colors(def).deep, INK), Transparency = NumberSequence.new(0.05, 0.45) }, row)
	image(row, { Image = Images.portraits[id], AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, 0), Size = UDim2.fromOffset(78, 78) })
	label(row, { Text = def.name, FontFace = UIKit.TITLE, TextSize = 25, Position = UDim2.fromOffset(98, 7), Size = UDim2.fromOffset(200, 30) })
	label(row, { Text = def.title, FontFace = UIKit.BOLD, TextSize = 14, TextColor3 = GOLD, Position = UDim2.fromOffset(99, 38), Size = UDim2.fromOffset(200, 18) })
	UIKit.stars(row, def.rarity, 16, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -48, 0, 15) })
	image(row, { Image = Images[def.element], ImageColor3 = Elements[def.element].color, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 9), Size = UDim2.fromOffset(27, 27) })
	label(row, { Text = copies and `Awakening {Awakenings.level(copies)}/{Awakenings.max}` or `{def.element} · {def.role}`, FontFace = UIKit.BOLD, TextSize = 13, TextColor3 = MUTED, TextXAlignment = RIGHT, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -15, 0, 39), Size = UDim2.fromOffset(150, 18) })
end

local function alsoAnswering(parent, order, width, id, owned)
	local def = Characters[id]
	local colors = Colors(def)
	local chip = frame(parent, { Name = id, Position = UDim2.fromOffset((order - 1) * (width + 6), 26), Size = UDim2.fromOffset(width, 84), BackgroundColor3 = WHITE, ClipsDescendants = true })
	round(chip, 12)
	stroke(chip, Wishes.colors[def.rarity], 1.5, 0.3)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(colors.color, colors.deep) }, chip)
	image(chip, { Image = Images.portraits[id], AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(82, 82) })
	UIKit.nameBar(chip, def.name, owned and WHITE or GOLD, 12)
end

-- A bar that fills up towards a guaranteed result. Returns a function that updates it.
local function guarantee(parent, y, limit, color)
	local row = frame(parent, { Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(WIDTH, 36), BackgroundTransparency = 1 })
	local title = label(row, { FontFace = UIKit.BOLD, TextSize = 15, Size = UDim2.new(1, 0, 0, 20) })
	local left = label(row, { FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = color:Lerp(WHITE, 0.3), TextXAlignment = RIGHT, Size = UDim2.new(1, 0, 0, 20) })
	local back = frame(row, { Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 0, 7), BackgroundColor3 = INK, BackgroundTransparency = 0.2 })
	round(back)
	local fill = frame(back, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = color })
	round(fill)
	return function(text, since)
		title.Text = text
		local wishes = limit - since
		left.Text = wishes == 1 and "on the next wish" or `within {wishes} wishes`
		UIKit.tween(fill, 0.5, { Size = UDim2.fromScale(since / limit, 1) })
	end
end

local function wishButton(parent, x, optionId, onPressed)
	local option = Wishes.options[optionId]
	local ten = option.count > 1
	local button = new("TextButton", { Name = optionId, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, x, 1, -30), Size = UDim2.fromOffset(212, 70), BackgroundColor3 = WHITE, Text = "" }, parent)
	round(button)
	stroke(button, WHITE, 2, 0.3)
	new("UIGradient", { Rotation = 80, Color = ten and ColorSequence.new(Color3.fromRGB(255, 236, 170), Color3.fromRGB(255, 176, 88)) or ColorSequence.new(WHITE, Color3.fromRGB(206, 214, 255)) }, button)
	label(button, { Text = `Wish ×{option.count}`, FontFace = UIKit.TITLE, TextSize = 24, TextColor3 = INK, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(0, 9), Size = UDim2.new(1, 0, 0, 28) })
	local price = frame(button, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 38), Size = UDim2.fromOffset(120, 22), BackgroundTransparency = 1 })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, price)
	image(price, { Image = Images.Gems, ImageColor3 = Color3.fromRGB(50, 110, 235), Size = UDim2.fromOffset(19, 19) })
	label(price, { LayoutOrder = 1, Text = UIKit.commas(option.cost), FontFace = UIKit.BOLD, TextSize = 17, TextColor3 = INK, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20) })
	return UIKit.pressable(button, onPressed)
end

---- Odds and rules

local function oddsColumn(parent, order, banner, rarity)
	local color = Wishes.colors[rarity]
	local column = frame(parent, { Position = UDim2.new((order - 1) * 0.25, 5, 0, 0), Size = UDim2.new(0.25, -10, 1, 0), BackgroundColor3 = INK, BackgroundTransparency = 0.35 })
	round(column, 12)
	stroke(column, color, 1.5, 0.45)
	UIKit.stars(column, rarity, 18, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12) })
	label(column, { Text = percent(Wishes.rates[rarity]), FontFace = UIKit.TITLE, TextSize = 30, TextColor3 = color, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 36) })
	for i, result in possible(banner, rarity) do
		local y = 76 + (i - 1) * 27
		label(column, { Text = (Characters[result.id] or Items[result.id]).name, FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = result.id == banner.featured and GOLD or WHITE, Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -28, 0, 22) })
		label(column, { Text = percent(result.chance), TextSize = 15, TextColor3 = MUTED, TextXAlignment = RIGHT, Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -28, 0, 22) })
	end
end

local function rulesOf(banner)
	local chance = Wishes.rates[5]
	local withGuarantee = chance / (1 - (1 - chance) ^ Wishes.guarantee5)
	local list = {
		`The {Wishes.guarantee5}th wish without a 5-star hero always brings one, and any 5-star hero starts the count again. With this guarantee, about {string.format("%.1f", withGuarantee * 100)}% of all wishes bring a 5-star hero.`,
	}
	if banner.featured then
		local name = Characters[banner.featured].name
		-- Someone else is always followed by the featured hero, so of every 2 - p heroes one is them
		local share = 1 / (2 - Wishes.featuredChance)
		table.insert(list, `Each 5-star hero here has a {percent(Wishes.featuredChance)} chance to be {name}. If someone else comes, the next 5-star hero on a limited banner is the featured one for sure. Over many wishes, about {math.round(share * 100)}% of the 5-star heroes are {name}.`)
		table.insert(list, `{name} can only be met on this banner. It has no end date. Its counts are separate from those of the banners that are always open.`)
	end
	table.insert(list, `The {Wishes.guarantee4}th wish without a 4-star hero or better always brings at least a 4-star hero.`)
	table.insert(list, `{banner.featured and `Apart from {Characters[banner.featured].name}, everything` or "Everything"} with the same number of stars is equally likely. Single wishes and ten at once have the same odds and share the same counts.`)
	table.insert(list, `Every time you meet a hero again, their next awakening switches on: a permanent buff that you can read in the Team menu. There are {Awakenings.max} for each hero. After that you get Gems back: {Wishes.gemsForExtraCopy[5]} for a 5-star hero and {Wishes.gemsForExtraCopy[4]} for a 4-star hero.`)
	table.insert(list, "A weapon is a piece of equipment that any hero can wear. If your bag is full, it becomes Coins. Materials buy more equipment in the shop, or can be traded there for Coins.")
	return list
end

local function showOdds(root, banner)
	Audio.play("ui.open")
	local cover = new("TextButton", { Name = "Odds", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 1, AutoButtonColor = false, Text = "", ZIndex = 20 }, root)
	UIKit.tween(cover, UIKit.GO, { BackgroundTransparency = 0.35 })
	local card
	local function leave()
		Audio.play("ui.close")
		UIKit.tween(cover, UIKit.GO, { BackgroundTransparency = 1 })
		UIKit.pop(card, true).Completed:Wait()
		cover:Destroy()
	end
	cover.Activated:Connect(leave)
	card = frame(cover, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(980, 536), BackgroundColor3 = WHITE, Active = true })
	if UIKit.onPhone() then -- as tall as fits below Roblox's own buttons
		card.AnchorPoint, card.Position, card.Size = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -12), UDim2.new(0, 1040, 1, -UIKit.topbar(root) - 16)
	end
	round(card, 20)
	stroke(card, GOLD, 2, 0.2)
	new("UIGradient", { Rotation = 60, Color = ColorSequence.new(INK, Color3.fromRGB(62, 50, 112)) }, card)
	label(card, { Text = "Odds and rules", FontFace = UIKit.TITLE, TextSize = 30, Position = UDim2.fromOffset(30, 18), Size = UDim2.fromOffset(250, 40) })
	label(card, { Text = banner.name, FontFace = UIKit.BOLD, TextSize = 17, TextColor3 = GOLD, Position = UDim2.fromOffset(292, 26), Size = UDim2.fromOffset(300, 28) })
	UIKit.textButton(card, { Name = "Done", Text = "Done", TextSize = 16, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -24, 0, 38), Size = UIKit.onPhone() and UDim2.fromOffset(150, 54) or UDim2.fromOffset(96, 40) }, leave)
	UIKit.pop(card)
	-- Scrolls where it doesn't all fit
	local page = new("ScrollingFrame", { Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, -4, 1, -74), BackgroundTransparency = 1, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 6, ScrollBarImageColor3 = GOLD }, card)
	local table4 = frame(page, { Position = UDim2.fromOffset(23, 8), Size = UDim2.new(1, -46, 0, 246), BackgroundTransparency = 1 })
	for order, rarity in { 5, 4, 3, 2 } do oddsColumn(table4, order, banner, rarity) end
	local list = frame(page, { Position = UDim2.fromOffset(30, 270), Size = UDim2.new(1, -60, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	for i, text in rulesOf(banner) do
		label(list, { LayoutOrder = i, Text = "•  " .. text, TextSize = 15, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0) })
	end
	UIKit.select(cover, "Done")
end

----

return function(root)
	local data = PlayerState.data
	local banner = Wishes.banners[1] -- the open one
	local heroes = {} -- banner -> the heroes standing in front of the fountain
	local function view()
		if banner.featured then return table.unpack(FEATURED_VIEW) end
		return VIEW[1], UIKit.onPhone() and VIEW[2] - LOWER or VIEW[2], VIEW[3]
	end
	local function look(seconds)
		local from, at, fov = view()
		CameraRig.look(from, at, fov, seconds)
		CameraRig.key = banner.featured and FEATURED_KEY or 0
	end
	local function comeCloser() -- the last steps towards the fountain
		local from, at, fov = view()
		CameraRig.pan({ from + (from - at).Unit * 5, at, fov }, { from, at, fov }, 1.1, Enum.EasingStyle.Quint)
		CameraRig.key = banner.featured and FEATURED_KEY or 0
	end
	CameraRig.take()
	comeCloser()
	showCranes(false)
	Audio.scene("wish")
	World.showBody(false)
	local rose = Shared.Models.Nocturne
	local ready = Warmup.keep({ Shared.Models.Water, Shared.Models.Moon, rose.RoseTip, rose.RoseRing, rose.RosePane, rose.RoseLeaf, rose.RoseStar }, CFrame.new(Fountain.surface - Vector3.yAxis * 0.5), workspace) -- hidden in the pool
	for _, each in Wishes.banners do
		heroes[each] = {}
		local ids = each.featured and { each.featured } or Wishes.pool[5]
		Audio.prepare(false, { "Wish" }, ids)
		for i, id in ids do
			heroes[each][i] = CharacterModels.create(id)
			heroes[each][i]:place(each.featured and FEATURED_SPOT or SPOTS[i])
		end
	end
	local visit -- of the heroes who can be seen now
	local function hideHeroes()
		visit = nil
		for _, list in heroes do
			for _, hero in list do hero.model.Parent = nil end
		end
	end
	local function showHeroes()
		hideHeroes()
		local mine, list = {}, heroes[banner]
		visit = mine
		for _, hero in list do
			hero.model.Parent = workspace
			hero:start()
			WishPoses.play(hero, "wait", true)
		end
		task.spawn(function() -- one after another they do something, and look at the player again
			task.wait(FIRST)
			local i = 0
			while visit == mine do
				WishPoses.play(list[i % #list + 1], "greet")
				i += 1
				task.wait(EVERY)
			end
		end)
	end
	showHeroes()

	-- A dark side for the text to stand on. It starts outside the screen, because phones keep the area next to their camera out of it.
	local shade = frame(root, { Position = UDim2.fromOffset(-200, -60), Size = UDim2.new(0, 1060, 1, 120), BackgroundColor3 = INK, ZIndex = 0 })
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(0.19, 0.12), NumberSequenceKeypoint.new(0.55, 0.3), NumberSequenceKeypoint.new(1, 1) }) }, shade)
	local top, middle = Menus.header(root, "wish", "Wishing Fountain", "Falling stars bring heroes from lost worlds.")

	local gems = frame(root, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -114, 0, middle), Size = UDim2.fromOffset(138, 36), BackgroundColor3 = INK, BackgroundTransparency = 0.25 })
	UIKit.glide(gems, 0, -70)
	round(gems)
	stroke(gems, UIKit.BLUE, 1.5, 0.4)
	image(gems, { Image = Images.Gems, ImageColor3 = UIKit.BLUE, Position = UDim2.fromOffset(10, 7), Size = UDim2.fromOffset(22, 22) })
	local amount = label(gems, { FontFace = UIKit.BOLD, TextSize = 17, Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -48, 1, 0) })

	local left = frame(root, { Name = "Left", Position = UDim2.fromOffset(40, top - 2), Size = UDim2.fromOffset(WIDTH, 520), BackgroundTransparency = 1 })
	local phone = UIKit.onPhone()
	if phone then new("UIScale", { Scale = 0.96 }, left) end
	local below = phone and 360 or 368 -- where the part under the heroes starts
	local cards, markTab
	local since5 = guarantee(left, below, Wishes.guarantee5, Wishes.colors[5])
	local since4 = guarantee(left, below + 46, Wishes.guarantee4, Wishes.colors[4])
	UIKit.textButton(left, { Name = "Rules", Text = "Odds and rules", TextSize = 16, Position = UDim2.fromOffset(0, below + 102), Size = phone and UDim2.fromOffset(200, 56) or UDim2.fromOffset(168, 42), BackgroundColor3 = INK, BackgroundTransparency = 0.2, TextColor3 = GOLD }, function() showOdds(root, banner) end)
	stroke(left.Rules, GOLD, 1.5, 0.3)

	local function update()
		data = PlayerState.data
		local counts = data[banner.counts]
		local promised = banner.featured and counts.Promised
		UIKit.count(amount, data.Gems)
		markTab(banner)
		since5(`{promised and Characters[banner.featured].name or "5-star hero"} guaranteed`, counts.Since5)
		since4("4-star or better guaranteed", counts.Since4)
		if cards then cards:Destroy() end
		cards = frame(left, { Name = "Cards", Position = UDim2.fromOffset(0, 56), Size = UDim2.fromOffset(WIDTH, 296), BackgroundTransparency = 1 })
		local others = {}
		if banner.featured then
			featuredCard(cards, banner.featured, data.Characters[banner.featured], promised)
			table.move(Wishes.pool[5], 1, #Wishes.pool[5], 1, others)
		else
			for i, id in Wishes.pool[5] do heroRow(cards, i, id, data.Characters[id]) end
		end
		table.move(Wishes.pool[4], 1, #Wishes.pool[4], #others + 1, others)
		local rest = frame(cards, { Position = UDim2.fromOffset(0, 178), Size = UDim2.fromOffset(WIDTH, 112), BackgroundTransparency = 1 })
		label(rest, { Text = "Also answering", FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = MUTED, Size = UDim2.fromOffset(300, 20) })
		local width = (WIDTH + 6) / #others - 6
		for i, id in others do alsoAnswering(rest, i, width, id, data.Characters[id] ~= nil) end
	end

	local hint = label(root, { Name = "Hint", Visible = false, FontFace = UIKit.BOLD, TextSize = 17, TextColor3 = GOLD, BackgroundColor3 = INK, BackgroundTransparency = 0.2, AutomaticSize = Enum.AutomaticSize.X, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -40, 1, -112), Size = UDim2.fromOffset(0, 36) })
	round(hint)
	new("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }, hint)
	local function tell(text)
		hint.Text = text
		hint.Visible = text ~= ""
	end
	local waiting = false
	local function wish(optionId)
		if waiting then return end
		if PlayerState.data.Gems < Wishes.options[optionId].cost then
			Audio.play("ui.deny")
			tell("Not enough Gems. Win battles to earn more.")
			return
		end
		Audio.play("ui.confirm")
		waiting = true
		tell("")
		local answer = PlayerState.buy("Wish", `{banner.id}/{optionId}`)
		if not answer.ok then
			tell(answer.message)
			waiting = false
			return
		end
		Menus.hold(true)
		Wipe.play(Wipe.WATER, function()
			if not root.Parent then return Menus.hold(false) end -- they have left meanwhile
			root.Visible = false
			hideHeroes()
			local leave = WishScene.play(answer.results)
			Wipe.play(Wipe.WATER, function()
				Menus.hold(false)
				leave()
				comeCloser()
				showHeroes()
				World.setWater(3, 2)
				root.Visible = true
				update()
				UIKit.select(root, optionId)
				waiting = false
			end, true)
		end)
	end
	UIKit.glide(left, -190, 0)
	UIKit.glide(wishButton(root, -268, "Single", function() wish("Single") end), 0, 120, 0.04)
	UIKit.glide(wishButton(root, -40, "Ten", function() wish("Ten") end), 0, 120, 0.09)
	markTab = bannerTabs(left, function(pressed)
		if waiting or pressed == banner then return end
		Audio.play("click")
		banner = pressed
		tell("")
		look(0.9)
		showHeroes()
		update()
	end)
	update()

	return function()
		visit = nil
		for _, list in heroes do
			for _, hero in list do hero.model:Destroy() end
		end
		showCranes(true)
		ready:Destroy()
		Audio.scene("hub")
		World.setWater(3, 0.5)
		World.showBody(true)
		CameraRig.release()
	end
end
