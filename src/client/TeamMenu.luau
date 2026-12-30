-- Choose who fights, and read what every hero does. The chosen hero stands on a stage behind the menu. Nothing here is built
-- anew when somebody is chosen: cards glide to their places, faces fly into the team, and the panel goes on to the next hero.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Characters = require(Data.Characters)
local Colors = require(Data.Colors)
local Images = require(Data.Images)
local Wishes = require(Data.Wishes)
local Audio = require(script.Parent.Audio)
local CardPage = require(script.Parent.CardPage)
local Flight = require(script.Parent.Flight)
local HeroDetails = require(script.Parent.HeroDetails)
local HeroGrowth = require(script.Parent.HeroGrowth)
local HeroShowcase = require(script.Parent.HeroShowcase)
local Menus = require(script.Parent.Menus)
local PlayerState = require(script.Parent.PlayerState)
local UIKit = require(script.Parent.UIKit)
local Parts = require(script.Parent.HeroGrowth.Parts)

local new, label, image, frame = UIKit.new, UIKit.label, UIKit.image, UIKit.frame
local round, stroke = UIKit.round, UIKit.stroke
local INK, GOLD, WHITE, MUTED = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED
local CENTER = Vector2.new(0.5, 0.5)
local MIDDLE = Enum.TextXAlignment.Center

local MAX_TEAM = 4
local SLOT_WIDTH, SLOT_GAP = 172, 8
local HEROES_PER_ROW, GRID_WIDTH, ROW_HEIGHT = 9, 664, 105
local RISE = 9 -- how far the chosen one of all heroes stands out
local FLY = 0.3 -- seconds that a face needs to its place in the team
local FEET = 84 -- how far the stage reaches down behind the heroes' cards, so that whoever stands there stands behind them
local SHADOW = Color3.fromRGB(38, 40, 104) -- of heroes whom the player hasn't met

-- Everyone in the game: highest rarity first, then by name.
local everyone = {}
for id in Characters do table.insert(everyone, id) end
table.sort(everyone, function(a, b)
	if Characters[a].rarity ~= Characters[b].rarity then return Characters[a].rarity > Characters[b].rarity end
	return a < b
end)

-- Somebody in the team: the cards look like the ones that show the turn order in battle. Returns the card and a function that
-- tells it which one they are, and whether they are chosen.
local function teamCard(parent, id, height, onPressed)
	local def, colors = Characters[id], Colors(Characters[id])
	local card = new("TextButton", { Size = UDim2.fromOffset(SLOT_WIDTH, height), BackgroundColor3 = WHITE, Text = "", ClipsDescendants = true, ZIndex = 2 }, parent)
	round(card, 14)
	local edge = stroke(card, colors.color, 1.5, 0.45)
	UIKit.pressable(card, onPressed)
	new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, INK), ColorSequenceKeypoint.new(0.55, colors.deep), ColorSequenceKeypoint.new(1, colors.color) }) }, card)
	image(card, { Image = Images[def.element], ImageTransparency = 0.82, AnchorPoint = CENTER, Position = UDim2.new(1, -56, 0.5, 0), Size = UDim2.fromOffset(100, 100) })
	image(card, { Image = Images.portraits[id], AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(1, -52, 1, 2), Size = UDim2.fromOffset(height + 12, height + 12), ZIndex = 2 })
	UIKit.outlined(label(card, { Text = def.name, FontFace = UIKit.BOLD, TextSize = 21, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 13, 1, -26), Size = UDim2.fromOffset(110, 24), ZIndex = 3 }))
	UIKit.stars(card, def.rarity, 15, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 11, 1, -10), ZIndex = 3 })
	local rank = label(card, { FontFace = UIKit.BOLD, TextSize = 15, Position = UDim2.fromOffset(13, 8), Size = UDim2.fromOffset(70, 18), ZIndex = 3 })
	return card, function(index, chosen)
		card.Name = "Slot" .. index
		rank.Text, rank.TextColor3 = index == 1 and "Leader" or tostring(index), index == 1 and GOLD or WHITE
		UIKit.tween(edge, 0.18, { Color = chosen and WHITE or colors.color, Thickness = chosen and 3 or 1.5, Transparency = chosen and 0 or 0.45 })
	end
end

-- A place in the team that nobody has taken.
local function emptyPlace(parent, position, height, onPressed)
	local card = new("TextButton", { Name = "Empty", Position = position, Size = UDim2.fromOffset(SLOT_WIDTH, height), BackgroundColor3 = INK, BackgroundTransparency = 0.45, Text = "" }, parent)
	round(card, 14)
	stroke(card, GOLD, 1.5, 0.45)
	label(card, { Text = "+", FontFace = UIKit.BOLD, TextSize = 40, TextColor3 = MUTED, TextXAlignment = MIDDLE, Position = UDim2.fromOffset(20, 0), Size = UDim2.new(0, 40, 1, -6) })
	label(card, { Text = "Empty", FontFace = UIKit.BOLD, TextSize = 18, TextColor3 = MUTED, Position = UDim2.fromOffset(70, 0), Size = UDim2.new(1, -70, 1, 0) })
	return UIKit.pressable(card, onPressed)
end

-- One of all heroes. Those whom the player hasn't met are blue shapes before the light of their element. Returns the card, its
-- place, and a function that tells it which one they are in the team, or nil, and whether they are chosen.
local function heroChip(parent, order, id, owned, onPressed)
	local def, colors = Characters[id], Colors(Characters[id])
	local pitch = (GRID_WIDTH + 7) / HEROES_PER_ROW
	local column, row = (order - 1) % HEROES_PER_ROW, (order - 1) // HEROES_PER_ROW
	local seat = UDim2.fromOffset(column * pitch, row * ROW_HEIGHT)
	local chip = new("TextButton", { Name = id, Position = seat, Size = UDim2.fromOffset(pitch - 7, ROW_HEIGHT - 7), BackgroundColor3 = WHITE, Text = "", ClipsDescendants = true }, parent)
	round(chip, 12)
	local usual = not owned and colors.color or def.rarity == 5 and GOLD or Wishes.colors[4]
	local edge = stroke(chip, usual, 1.5, 0.35)
	new("UIGradient", { Rotation = 90, Color = owned and ColorSequence.new(colors.color, colors.deep) or ColorSequence.new(SHADOW:Lerp(colors.deep, 0.35), INK) }, chip)
	if not owned then image(chip, { Image = Images.glow, ImageColor3 = colors.color, ImageTransparency = 0.45, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(120, 110) }) end
	image(chip, { Image = Images.portraits[id], ImageColor3 = owned and WHITE or SHADOW, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(92, 92) })
	UIKit.nameBar(chip, owned and def.name or string.sub(def.name, 1, 1) .. " · · ·", owned and WHITE or MUTED, 12)
	local badge = label(chip, { FontFace = UIKit.BOLD, TextSize = 14, TextColor3 = INK, TextXAlignment = MIDDLE, BackgroundTransparency = 0, BackgroundColor3 = GOLD, Position = UDim2.fromOffset(5, 5), Size = UDim2.fromOffset(20, 20), Visible = false, ZIndex = 3 })
	round(badge)
	UIKit.pressable(chip, onPressed)
	return chip, function(place, chosen, now)
		local text = place and tostring(place) or ""
		if place and badge.Text ~= text and not now then UIKit.pop(badge) end
		badge.Visible, badge.Text = place ~= nil, text
		local spot = chosen and seat - UDim2.fromOffset(0, RISE) or seat
		if now then chip.Position = spot else UIKit.tween(chip, 0.22, { Position = spot }, Enum.EasingStyle.Back) end
		UIKit.tween(edge, 0.18, { Color = chosen and WHITE or usual, Thickness = chosen and 3 or 1.5, Transparency = chosen and 0 or 0.35 })
	end
end

return function(root)
	local phone = UIKit.onPhone()
	local side, bottom = phone and 24 or 40, phone and 12 or 24 -- space left at the edges of the screen
	local roster = math.ceil(#everyone / HEROES_PER_ROW) * ROW_HEIGHT - 7 -- the height of the cards of all heroes
	Menus.shade(root, 0, 150)
	Menus.shade(root, 1, roster + 70)
	local top, middle = Menus.header(root, "team", "Team", "You walk around as the first one.")
	local height = root.Size.Y.Offset
	local wide = math.clamp(math.round((root.Size.X.Offset - 2 * side - GRID_WIDTH - 20) * 0.85), 400, 476) -- the panel with the details
	local high = phone and 60 or 52 -- how far the stage reaches up behind the title
	local stage = frame(root, { Name = "Stage", Position = UDim2.fromOffset(side + SLOT_WIDTH, top - high), Size = UDim2.new(1, -2 * side - SLOT_WIDTH - wide, 1, high + FEET - top - bottom - roster), BackgroundTransparency = 1, Active = true, ZIndex = 0 })
	local showcase = HeroShowcase.new(stage)
	local team, owned = table.clone(PlayerState.data.Team), PlayerState.data.Characters
	local selected = team[1]
	local content = frame(root, { Name = "Content", Position = UDim2.fromOffset(side, top), Size = UDim2.new(1, -2 * side, 1, -top - bottom), BackgroundTransparency = 1 })
	local panel

	---- The team on the left

	local slotHeight = math.min(110, (height - top - bottom - roster - 40 - (MAX_TEAM - 1) * SLOT_GAP) / MAX_TEAM)
	local function seat(i) return UDim2.fromOffset(0, (i - 1) * (slotHeight + SLOT_GAP)) end
	local cards, chips, choose, toggle = {}, {}, nil, nil
	for i = 1, MAX_TEAM do
		UIKit.enter(emptyPlace(content, seat(i), slotHeight, function() toggle() end), -SLOT_WIDTH - side, 0, i * 0.03)
	end

	-- Everybody goes to their place. Whoever is new flies there out of the row of all heroes.
	local function arrange(first)
		for id, card in cards do
			if table.find(team, id) then continue end
			cards[id] = nil
			UIKit.tween(card.gui, UIKit.GO, { Position = card.gui.Position - UDim2.fromOffset(SLOT_WIDTH + side, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Once(function() card.gui:Destroy() end)
		end
		for i, id in team do
			local card = cards[id]
			if card then
				UIKit.tween(card.gui, UIKit.COME, { Position = seat(i) }, Enum.EasingStyle.Back)
			else
				local gui, tell = teamCard(content, id, slotHeight, function() choose(id) end)
				gui.Position = seat(i)
				card = { gui = gui, tell = tell }
				cards[id] = card
				if first then
					UIKit.glide(gui, -SLOT_WIDTH - side, 0, i * 0.03)
				else
					gui.Visible = false
					local to = Flight.spot(content, root) - content.AbsoluteSize / 2 / root.UIScale.Scale + Vector2.new(SLOT_WIDTH - 52, seat(i).Y.Offset + slotHeight / 2)
					task.spawn(function()
						Flight.go(root, { Image = Images.portraits[id], ZIndex = 20 }, { from = Flight.spot(chips[id].gui, root), to = to, seconds = FLY, small = 92, big = slotHeight + 12, bend = -0.25 })
						if cards[id] ~= card or not gui.Parent then return end
						gui.Visible = true
						Audio.play("grow.wear", 1.2)
						UIKit.pop(gui)
						Parts.shine(gui, 14)
					end)
				end
			end
			card.tell(i, id == selected)
		end
		for id, chip in chips do chip.tell(table.find(team, id), id == selected, first) end
	end

	---- What is pressed

	local function change()
		Audio.play("ui.confirm")
		PlayerState.ask("team", team)
		arrange()
		panel:put(table.find(team, selected))
	end
	function toggle()
		if not owned[selected] then return end
		local place = table.find(team, selected)
		if place and #team == 1 then return panel:deny("One hero has to stay") end
		if not place and #team == MAX_TEAM then return panel:deny("The team is full") end
		if place then
			table.remove(team, place)
		else
			table.insert(team, selected)
			showcase:cheer()
		end
		change()
	end
	local function lead()
		local place = table.find(team, selected)
		if place then table.remove(team, place) end
		if #team == MAX_TEAM then table.remove(team) end
		table.insert(team, 1, selected)
		showcase:cheer()
		change()
	end
	local function show()
		arrange()
		showcase:show(selected, owned[selected] ~= nil)
		panel:show(selected, owned[selected] or 0, table.find(team, selected))
	end
	function choose(id)
		Audio.play("click")
		if selected == id then return end
		selected = id
		show()
	end
	local function grow()
		HeroGrowth.open(root, showcase, selected, function(id)
			selected = id
			show()
		end)
	end

	---- All heroes at the bottom, the details on the right, and the way to the team cards above them

	local count = 0
	for _ in owned do count += 1 end
	UIKit.outlined(label(content, { Text = `Heroes  {count} of {#everyone}`, FontFace = UIKit.BOLD, TextSize = 18, Position = UDim2.new(0, 2, 1, -roster - RISE - 28), Size = UDim2.fromOffset(150, 24) }))
	local grid = frame(content, { Name = "Roster", Position = UDim2.new(0, 0, 1, -roster), Size = UDim2.fromOffset(GRID_WIDTH, roster), BackgroundTransparency = 1 })
	for i, id in everyone do
		local gui, tell = heroChip(grid, i, id, owned[id] ~= nil, function() choose(id) end)
		chips[id] = { gui = gui, tell = tell }
	end
	arrange(true)
	for i, id in everyone do UIKit.glide(chips[id].gui, 0, roster + bottom + RISE, 0.04 + i * 0.02) end

	panel = HeroDetails.new(content, wide, height - top - bottom, { toggle = toggle, lead = lead, grow = grow, move = function(slot) showcase:perform(slot) end })
	panel:show(selected, owned[selected] or 0, table.find(team, selected))
	UIKit.glide(panel.panel, wide + side, 0, 0.04)
	local way
	local function cardsButton()
		if way then way:Destroy() end
		way = CardPage.button(content, UDim2.new(1, -(phone and 78 or 60) + side - 36, 0, middle - top), function() CardPage.open(root, cardsButton) end)
	end
	cardsButton()
	UIKit.glide(way, 0, -90, 0.08)

	showcase:show(selected, owned[selected] ~= nil)
	local others = {}
	for _, id in everyone do
		if owned[id] and not table.find(team, id) then table.insert(others, id) end
	end
	showcase:prepare(table.move(others, 1, #others, #team + 1, table.clone(team)))
	return function() showcase:destroy() end
end
