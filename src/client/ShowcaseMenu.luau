-- What players show of themselves: their level, up to six heroes with what they wear, and the team cards. One looks at somebody
-- else like this, and at oneself to choose who is shown. Whoever is taken in flies to their place, and the others make room.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Awakenings = require(Data.Awakenings)
local Cards = require(Data.Cards)
local Characters = require(Data.Characters)
local Colors = require(Data.Colors)
local Elements = require(Data.Elements)
local Gear = require(Data.Gear)
local Growth = require(Data.Growth)
local Images = require(Data.Images)
local Client = script.Parent
local Audio = require(Client.Audio)
local CardFace = require(Client.CardFace)
local Flight = require(Client.Flight)
local HeroShowcase = require(Client.HeroShowcase)
local Menus = require(Client.Menus)
local PlayerState = require(Client.PlayerState)
local UIKit = require(Client.UIKit)
local Wipe = require(Client.Wipe)
local Parts = require(Client.HeroGrowth.Parts)

local new, label, image, frame = UIKit.new, UIKit.label, UIKit.image, UIKit.frame
local INK, GOLD, WHITE, MUTED = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED
local CENTER = Vector2.new(0.5, 0.5)
local MIDDLE, RIGHT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

local WIDE, GAP = 132, 10 -- of the heroes on the left, three rows of two
local PANEL = 440
local CHIP, CHIP_HIGH = 74.5, 98 -- of all own heroes at the bottom
local FEET = 84 -- how far the stage reaches down behind them, so that whoever stands there stands behind them
local FLY = 0.3 -- seconds that a face needs to its place
local STATS = { { "HP", "hp" }, { "Attack", "attack" }, { "Defense", "defense" }, { "Speed", "speed" } }

-- The same about this player as the server tells about others, see ShowcaseService.
local function mine()
	local data = PlayerState.data
	return {
		name = Players.LocalPlayer.DisplayName, level = data.Level, multiplier = data.Multiplier, rebirths = data.Rebirths,
		heroes = Growth.showcase(data), data = data, deck = Cards.deck(data),
	}
end

-- A hero in the colours of their element. Returns the card, and a function that tells it whether they are chosen.
local function heroCard(parent, id, properties, onPressed)
	local def = Characters[id]
	local colors = Colors(def)
	local card = new("TextButton", { Name = id, BackgroundColor3 = WHITE, Text = "", ClipsDescendants = true }, parent)
	for key, value in properties do card[key] = value end
	UIKit.round(card, 12)
	local usual = def.rarity == 5 and GOLD or colors.color
	local edge = UIKit.stroke(card, usual, 1.5, 0.35)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(colors.color, colors.deep) }, card)
	local face = math.min(card.Size.X.Offset * 1.25, card.Size.Y.Offset)
	image(card, { Image = Images.portraits[id], AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(face, face) })
	UIKit.nameBar(card, def.name, WHITE, 12)
	UIKit.pressable(card, onPressed)
	return card, function(chosen) UIKit.tween(edge, 0.18, { Color = chosen and WHITE or usual, Thickness = chosen and 3 or 1.5, Transparency = chosen and 0 or 0.35 }) end
end

-- The hero who stands on the stage: how strong they are, what they wear, and the cards that help the team.
local function details(panel, view, id)
	local def, element = Characters[id], Elements[Characters[id].element]
	local grown, worn = Growth.build(view.data, id), Growth.worn(view.data, id)
	label(panel, { Text = def.name, FontFace = UIKit.TITLE, TextSize = 36, Position = UDim2.fromOffset(24, 12), Size = UDim2.fromOffset(260, 40) })
	label(panel, { Text = def.title, FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = GOLD, Position = UDim2.fromOffset(26, 50), Size = UDim2.fromOffset(260, 20) })
	UIKit.stars(panel, def.rarity, 20, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -22, 0, 24) })
	label(panel, { Text = `{def.element} · {def.role}`, FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = element.color:Lerp(WHITE, 0.4), TextXAlignment = RIGHT, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 50), Size = UDim2.fromOffset(200, 20) })
	label(panel, { Text = `Level {grown.level}  ·  Awakenings {Awakenings.level(view.data.Characters[id])} of {Awakenings.max}`, FontFace = UIKit.BOLD, TextSize = 16, Position = UDim2.fromOffset(26, 78), Size = UDim2.new(1, -50, 0, 22) })

	local row = frame(panel, { Position = UDim2.fromOffset(20, 106), Size = UDim2.new(1, -40, 0, 48), BackgroundColor3 = INK, BackgroundTransparency = 0.4 })
	UIKit.round(row, 12)
	for i, info in STATS do
		local cell = frame(row, { Position = UDim2.fromScale((i - 1) / #STATS, 0), Size = UDim2.fromScale(1 / #STATS, 1), BackgroundTransparency = 1 })
		label(cell, { Text = info[1], TextSize = 14, TextColor3 = MUTED, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 16) })
		label(cell, { Text = UIKit.commas(Growth.stat(grown, info[2])), FontFace = UIKit.BOLD, TextSize = 19, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(0, 20), Size = UDim2.new(1, 0, 0, 24) })
	end

	for i, slot in Gear.order do
		local piece = worn[slot]
		local cell = frame(panel, { Name = slot, Position = UDim2.new((i - 1) % 2 / 2, (i - 1) % 2 == 0 and 20 or 5, 0, 166 + (i - 1) // 2 * 72), Size = UDim2.new(0.5, -25, 0, 64), BackgroundColor3 = INK, BackgroundTransparency = 0.45 })
		UIKit.round(cell, 12)
		local box = frame(cell, { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(52, 52), BackgroundColor3 = INK, BackgroundTransparency = 0.5 })
		UIKit.round(box, 10)
		if piece then Parts.paint(box, piece.Rarity, 90) end
		image(box, { Image = piece and Gear.image(piece) or Images[Gear.slots[slot].icon], ImageTransparency = piece and 0 or 0.8, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.68, 0.68) })
		local main = piece and Gear.amounts(piece)[1]
		label(cell, { Text = piece and `{Gear.stats[main[1]].name} +{Gear.text(main[1], main[2])}` or slot, FontFace = UIKit.BOLD, TextSize = 14, TextColor3 = piece and WHITE or MUTED, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(66, 10), Size = UDim2.new(1, -70, 0, 20) })
		if not piece then
			label(cell, { Text = "Empty", TextSize = 14, TextColor3 = MUTED, Position = UDim2.fromOffset(66, 32), Size = UDim2.new(1, -70, 0, 20) })
			continue
		end
		UIKit.stars(cell, piece.Rarity, 14, { Position = UDim2.fromOffset(65, 34) })
		if piece.Level > 0 then label(cell, { Text = `+{piece.Level}`, FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = GOLD, TextXAlignment = RIGHT, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 32), Size = UDim2.fromOffset(40, 20) }) end
	end

	label(panel, { Text = #view.deck > 0 and "Team cards" or "No team cards yet", FontFace = UIKit.BOLD, TextSize = 16, TextColor3 = #view.deck > 0 and GOLD or MUTED, Position = UDim2.fromOffset(26, 314), Size = UDim2.fromOffset(200, 22) })
	for i, held in view.deck do
		CardFace(panel, 62, held.id, held.rank, { Position = UDim2.fromOffset(22 + (i - 1) * 100, 342) }, true)
	end
end

-- view: as from the server, or nil for the player's own page, where one chooses.
local function build(root, view)
	local own = view == nil
	view = view or mine()
	local phone = UIKit.onPhone()
	local side, bottom = phone and 24 or 40, phone and 12 or 24
	Menus.shade(root, 0, 170)
	if own then Menus.shade(root, 1, 240) end
	local top = Menus.header(root, "team", view.name, own and "This is what others see when they look at you." or "They have come to the Sea of Stars as well.")
	local foot = own and CHIP_HIGH + 40 or 0
	local height = root.Size.Y.Offset - top - bottom - foot
	local left = 2 * WIDE + GAP
	local high = phone and 60 or 52 -- how far the stage reaches up behind the title
	local stage = frame(root, { Name = "Stage", Position = UDim2.fromOffset(side + left, top - high), Size = UDim2.new(1, -2 * side - left - PANEL, 0, height + high + (own and FEET or 0)), BackgroundTransparency = 1, Active = true, ZIndex = 0 })
	local showcase = HeroShowcase.new(stage)
	local content = frame(root, { Name = "Content", Position = UDim2.fromOffset(side, top), Size = UDim2.new(1, -2 * side, 1, -top - bottom), BackgroundTransparency = 1 })
	local selected, cards, chips, choose, hint = view.heroes[1], {}, {}, nil, nil

	---- Those who are shown, on the left

	local fame = `Level {view.level}`
	if view.multiplier > 1 then fame ..= `  ·  ×{string.format("%g", view.multiplier)}  ·  {view.rebirths == 1 and "1 rebirth" or `{view.rebirths} rebirths`}` end
	UIKit.outlined(label(content, { Name = "Fame", Text = fame, FontFace = UIKit.BOLD, TextSize = 18, TextColor3 = GOLD, Position = UDim2.fromOffset(2, 0), Size = UDim2.fromOffset(400, 24) }))
	local tall = math.min(170, (height - 34 - 2 * GAP) / 3)
	local function seat(i) return UDim2.fromOffset((i - 1) % 2 * (WIDE + GAP), 34 + (i - 1) // 2 * (tall + GAP)) end
	for i = 1, own and Growth.mostShown or 0 do
		local place = frame(content, { Position = seat(i), Size = UDim2.fromOffset(WIDE, tall), BackgroundColor3 = INK, BackgroundTransparency = 0.55 })
		UIKit.round(place, 12)
		UIKit.stroke(place, WHITE, 1, 0.8)
		image(place, { Image = Images.star, ImageTransparency = 0.88, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(50, 50) })
		UIKit.glide(place, -left - side, 0, i * 0.03)
	end

	local function newCard(id, i)
		local gui, tell = heroCard(content, id, { Position = seat(i), Size = UDim2.fromOffset(WIDE, tall), ZIndex = 2 }, function() if cards[id] then choose(id) end end) -- not any more on their way out
		UIKit.outlined(label(gui, { Text = `Level {view.data.Levels[id] or 1}`, FontFace = UIKit.BOLD, TextSize = 16, Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -12, 0, 20), ZIndex = 3 }))
		cards[id] = { gui = gui, tell = tell }
		return cards[id]
	end

	-- Whoever is new flies there out of the row of the own heroes.
	local function flyIn(id, i)
		local card = newCard(id, i)
		local gui, spot = card.gui, seat(i)
		gui.Visible = false
		local corner = Flight.spot(content, root) - content.AbsoluteSize / 2 / root.UIScale.Scale
		task.spawn(function()
			Flight.go(root, { Image = Images.portraits[id], ZIndex = 20 }, {
				from = Flight.spot(chips[id].gui, root), to = corner + Vector2.new(spot.X.Offset + WIDE / 2, spot.Y.Offset + tall / 2), seconds = FLY, small = 80, big = math.min(WIDE * 1.25, tall), bend = -0.25,
			})
			if cards[id] ~= card or not gui.Parent then return end
			gui.Visible = true
			UIKit.pop(gui)
			Parts.shine(gui, 12)
		end)
	end

	local function arrange(first)
		for id, card in cards do
			if table.find(view.heroes, id) then continue end
			cards[id] = nil
			card.gui.Interactable, card.gui.ZIndex = false, 1 -- away behind the others, whom one can press meanwhile
			UIKit.tween(card.gui, UIKit.GO, { Position = card.gui.Position - UDim2.fromOffset(left + side, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Once(function() card.gui:Destroy() end)
		end
		for i, id in view.heroes do
			if first then
				UIKit.glide(newCard(id, i).gui, -left - side, 0, i * 0.03)
			elseif cards[id] then
				UIKit.tween(cards[id].gui, UIKit.COME, { Position = seat(i) }, Enum.EasingStyle.Back)
			else
				flyIn(id, i)
			end
			cards[id].tell(id == selected)
		end
		for id, chip in chips do chip.tell(table.find(view.heroes, id)) end
	end

	---- The chosen one, on the right

	local panel = frame(content, { Name = "Panel", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(PANEL, math.min(446, height + foot - (own and 0 or 54))), BackgroundColor3 = WHITE, BackgroundTransparency = 0.12, ClipsDescendants = true })
	UIKit.round(panel, 18)
	local edge, ground = UIKit.stroke(panel, GOLD, 1.5, 0.4), new("UIGradient", { Rotation = 70 }, panel)
	local inside
	local function show(first)
		local colors = Colors(Characters[selected])
		ground.Color = ColorSequence.new(INK, colors.deep:Lerp(INK, 0.66))
		UIKit.tween(edge, 0.3, { Color = colors.color:Lerp(GOLD, 0.35) })
		if inside then inside:Destroy() end
		inside = frame(panel, { Name = "Inside", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
		details(inside, view, selected)
		if not first then
			for i, thing in inside:GetChildren() do UIKit.enter(thing, 34, 0, math.min(i, 14) * 0.014) end
		end
		showcase:show(selected, true)
	end
	function choose(id)
		Audio.play("click")
		if selected == id then return end
		selected = id
		for other, card in cards do card.tell(other == id) end
		show()
	end

	show(true)
	UIKit.glide(panel, PANEL + side, 0, 0.04)
	if not own then
		arrange(true)
		local button = new("TextButton", { Name = "Mine", AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(PANEL, 46), BackgroundColor3 = INK, BackgroundTransparency = 0.25, Text = "What do others see of you?  ›", FontFace = UIKit.BOLD, TextSize = 17, TextColor3 = GOLD }, content)
		UIKit.round(button)
		UIKit.stroke(button, GOLD, 1.5, 0.4)
		UIKit.pressable(button, function() Menus.open("Showcase", build, function() return Wipe.STARS end) end)
		UIKit.glide(button, 0, 46 + bottom, 0.12)
		return function() showcase:destroy() end
	end

	---- All own heroes, at the bottom

	local advice = `Press a hero to show them to others or not. There is room for {Growth.mostShown}.`
	hint = UIKit.outlined(label(content, { Name = "Hint", Text = advice, FontFace = UIKit.BOLD, TextSize = 16, Position = UDim2.new(0, 2, 1, -CHIP_HIGH - 30), Size = UDim2.fromOffset(700, 24) }))

	-- Shows somebody to others, or no longer
	local function toggle(id)
		local list = table.clone(view.heroes)
		local place = table.find(list, id)
		if place and #list == 1 or not place and #list == Growth.mostShown then
			Audio.play("ui.deny")
			hint.Text, hint.TextColor3 = place and "At least one hero has to be there." or `There is only room for {Growth.mostShown}. Take somebody out first.`, UIKit.RED
			UIKit.glide(hint, 14, 0, 0, UDim2.new(0, 2, 1, -CHIP_HIGH - 30))
			return
		end
		hint.Text, hint.TextColor3 = advice, WHITE
		if place then table.remove(list, place) else table.insert(list, id) end
		Audio.play(place and "grow.off" or "ui.confirm")
		local before = selected
		if not place then selected = id elseif selected == id then selected = list[1] end
		view.heroes = list
		PlayerState.ask("showcase", list)
		arrange()
		if selected ~= before then show() end
	end

	local owned = {}
	for id in PlayerState.data.Characters do
		if Characters[id] then table.insert(owned, id) end
	end
	table.sort(owned, function(a, b)
		if Characters[a].rarity ~= Characters[b].rarity then return Characters[a].rarity > Characters[b].rarity end
		return a < b
	end)
	local step = math.min(CHIP, (root.Size.X.Offset - 2 * side - PANEL - GAP) / #owned) -- they end before the panel
	for i, id in owned do
		local gui, tell = heroCard(content, id, { Name = "Own" .. id, Position = UDim2.new(0, (i - 1) * step, 1, -CHIP_HIGH), Size = UDim2.fromOffset(step - 7, CHIP_HIGH) }, function() toggle(id) end)
		local badge
		chips[id] = { gui = gui, tell = function(place)
			tell(place ~= nil)
			if badge and not place then
				badge:Destroy()
				badge = nil
			elseif place and not badge then
				badge = label(gui, { FontFace = UIKit.BOLD, TextSize = 14, TextColor3 = INK, TextXAlignment = MIDDLE, BackgroundTransparency = 0, BackgroundColor3 = GOLD, Position = UDim2.fromOffset(5, 5), Size = UDim2.fromOffset(20, 20), ZIndex = 3 })
				UIKit.round(badge)
				UIKit.pop(badge)
			end
			if badge then badge.Text = tostring(place) end
		end }
		UIKit.glide(gui, 0, foot + bottom, i * 0.02)
	end
	arrange(true)
	return function() showcase:destroy() end
end

return build
