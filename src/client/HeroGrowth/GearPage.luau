-- The equipment for one of a hero's four places: everything that fits, next to what they wear there now.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Characters = require(Data.Characters)
local Gear = require(Data.Gear)
local Client = script.Parent.Parent
local Audio = require(Client.Audio)
local PlayerState = require(Client.PlayerState)
local UIKit = require(Client.UIKit)
local Missing = require(script.Parent.Missing)
local Parts = require(script.Parent.Parts)

local new, label, frame = UIKit.new, UIKit.label, UIKit.frame
local INK, GOLD, WHITE, MUTED = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED
local RIGHT = Enum.TextXAlignment.Right
local TILE, PHONE_TILE, GAP = 66, 78, 8
local SURE_TIME = 3 -- seconds in which a second press salvages for good

-- The pieces for a place that a player has, best first.
local function fitting(data, slot)
	local list = {}
	for id, piece in data.Gear do
		if piece.Slot == slot then table.insert(list, id) end
	end
	table.sort(list, function(a, b)
		local one, other = data.Gear[a], data.Gear[b]
		if one.Rarity ~= other.Rarity then return one.Rarity > other.Rarity end
		if one.Level ~= other.Level then return one.Level > other.Level end
		return tonumber(a) > tonumber(b)
	end)
	return list
end

local function amounts(piece, level)
	local list = {}
	for _, info in piece and Gear.amounts(piece, level) or {} do list[info[1]] = info[2] end
	return list
end

-- What can be salvaged at once: { stars, count, coins }. First everything up to 2 stars, and once that is gone up to 3.
local function spares(data)
	for stars = 2, 3 do
		local count, coins = 0, 0
		for id, piece in data.Gear do
			if piece.Rarity > stars or piece.Level > 0 or Gear.wearer(data.Worn, id) then continue end
			count += 1
			coins += Gear.worth(piece)
		end
		if count > 0 then return { stars = stars, count = count, coins = coins } end
	end
	return nil
end

-- What the next raise of a piece brings: up to where a random stat grows, or one level if there aren't Coins for that.
-- Returns how many levels and the price.
local function nextRaise(data, piece)
	local levels = math.min(Gear.maxLevel(piece) - piece.Level, Gear.raise - piece.Level % Gear.raise)
	if levels > 1 and data.Coins < Gear.cost(piece, piece.Level, piece.Level + levels) then levels = 1 end
	return levels, Gear.cost(piece, piece.Level, piece.Level + levels)
end

-- act and say are as in LevelPage. wear(button, piece id) puts a piece on that is shown on a button, and choose(slot) opens another place.
return function(parent, id, slot, act, say, wear, choose)
	local phone = UIKit.onPhone()
	local height = phone and 60 or 46 -- of the buttons
	local title = label(parent, { FontFace = UIKit.BOLD, TextSize = 18, Position = UDim2.fromOffset(0, 4), Size = UDim2.fromOffset(200, 24) })
	-- Two rows, or one that is pushed to the side on phones
	local rows, way, size = phone and 1 or 2, phone and "X" or "Y", phone and PHONE_TILE or TILE
	local listHeight = rows * (size + GAP) - GAP + 16
	local list = new("ScrollingFrame", { Name = "Pieces", Position = UDim2.fromOffset(-6, 34), Size = UDim2.new(1, 14, 0, listHeight), BackgroundTransparency = 1, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize[way], ScrollingDirection = Enum.ScrollingDirection[way], ScrollBarThickness = 5, ScrollBarImageColor3 = GOLD, Selectable = false }, parent)
	new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, list)
	new(phone and "UIListLayout" or "UIGridLayout", phone and { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder }
		or { CellSize = UDim2.fromOffset(size, size), CellPadding = UDim2.fromOffset(GAP, GAP), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	local missing -- what is shown as long as there is nothing for this place

	local tiles = {} -- piece id -> { button, update }
	local chosen, sure, sureUntil, update = nil, nil, 0, nil

	-- Some things are asked twice: the first press only changes what the button says.
	local function isSure(what)
		if sure == what and os.clock() < sureUntil then
			sure = nil
			return true
		end
		Audio.play("click", 0.9)
		sure, sureUntil = what, os.clock() + SURE_TIME
		update()
		task.delay(SURE_TIME, function()
			if sure ~= what or os.clock() < sureUntil or not parent.Parent then return end
			sure = nil
			update()
		end)
		return false
	end

	local sweep = UIKit.textButton(parent, { Name = "Sweep", TextSize = 14, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(phone and 290 or 262, phone and 34 or 28), BackgroundColor3 = INK, BackgroundTransparency = 0.35, TextColor3 = GOLD }, function()
		local spare = spares(PlayerState.data)
		if spare and isSure("sweep") and act("Salvage", `stars{spare.stars}`) then
			Audio.play("grow.trade")
			say(`Salvaged {spare.count} {spare.count == 1 and "piece" or "pieces"} for {UIKit.commas(spare.coins)} Coins`, true)
		end
	end)
	UIKit.stroke(sweep, GOLD, 1, 0.6)

	-- The chosen piece: name and stars, whose it is, and its stats in two columns with the difference to the worn one
	local card = frame(parent, { Name = "Card", Position = UDim2.fromOffset(0, 34 + listHeight + 6), Size = UDim2.new(1, 0, 1, -34 - listHeight - 6 - height - 10), BackgroundColor3 = INK, BackgroundTransparency = 0.4 })
	local function describe(data, piece, worn, wearer)
		card:ClearAllChildren()
		UIKit.round(card, 12)
		if not piece then return end
		label(card, { Name = "Name", Text = Gear.name(piece), FontFace = UIKit.BOLD, TextSize = 17, TextColor3 = Gear.colors[piece.Rarity], Position = UDim2.fromOffset(14, 7), Size = UDim2.new(1, -120, 0, 22) })
		UIKit.stars(card, piece.Rarity, 16, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10) })
		local isWorn = wearer == id
		local raised = piece.Level + nextRaise(data, piece)
		local whose = isWorn and `worn by {Characters[id].name}` or wearer and `{Characters[wearer].name} wears it` or worn and "compared to the worn one" or "nothing worn there yet"
		label(card, { Text = `Level {piece.Level}{isWorn and raised > piece.Level and ` › {raised}` or ""} of {Gear.maxLevel(piece)}  ·  {whose}`, TextSize = 14, TextColor3 = MUTED, Position = UDim2.fromOffset(14, 29), Size = UDim2.new(1, -28, 0, 18) })

		-- Next to a piece that is worn stands what raising it brings, next to others what changes with them
		local own, other = amounts(piece), amounts(isWorn and piece or worn, isWorn and raised or nil)
		local count, line = 0, phone and 20 or 25
		local order = { piece.Main }
		for _, stat in Gear.statOrder do
			if stat ~= piece.Main and (own[stat] or other[stat]) then table.insert(order, stat) end
		end
		for _, stat in order do
			local has, had = own[stat] or 0, other[stat] or 0
			local row = frame(card, { Name = stat, Position = UDim2.new(count % 2 / 2, count % 2 == 0 and 14 or 8, 0, 52 + count // 2 * line), Size = UDim2.new(0.5, -22, 0, line), BackgroundTransparency = 1 })
			count += 1
			local main = stat == piece.Main
			label(row, { Text = Gear.stats[stat].name, TextSize = 15, FontFace = main and UIKit.BOLD or nil, TextColor3 = main and WHITE or MUTED, Size = UDim2.fromScale(0.45, 1) })
			label(row, { Text = has > 0 and Gear.text(stat, has) or "–", FontFace = UIKit.BOLD, TextSize = 15, TextXAlignment = RIGHT, Position = UDim2.fromScale(0.36, 0), Size = UDim2.fromScale(0.3, 1) })
			local change = isWorn and had - has or has - had
			if math.abs(change) < 1e-6 then continue end
			label(row, { Name = "Change", Text = isWorn and `› {Gear.text(stat, had)}` or (change > 0 and "+" or "−") .. Gear.text(stat, math.abs(change)), FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = change > 0 and UIKit.GREEN or UIKit.RED, TextXAlignment = RIGHT, Position = UDim2.fromScale(0.66, 0), Size = UDim2.fromScale(0.34, 1) })
		end
	end

	-- What can be done with it
	local function button(name, i, color, onPressed)
		local gui, set
		gui, set = Parts.priceButton(parent, { Name = name, AnchorPoint = Vector2.new((i - 1) / 2, 1), Position = UDim2.fromScale((i - 1) / 2, 1), Size = UDim2.new(1 / 3, -8, 0, height), BackgroundColor3 = color, TextSize = 16 }, function()
			if onPressed(PlayerState.data.Gear[chosen]) == false then Parts.shake(gui) end
		end)
		return gui, set
	end
	local put, setPut = button("Wear", 1, GOLD, function()
		if Gear.wearer(PlayerState.data.Worn, chosen) ~= id then return wear(tiles[chosen].button, chosen) end
		if act("GearOff", chosen) then Audio.play("grow.off") end
	end)
	local raise, setRaise = button("Raise", 2, WHITE, function(piece)
		local levels, price = nextRaise(PlayerState.data, piece)
		if levels == 0 then return false end
		if PlayerState.data.Coins < price then
			say("Not enough Coins. Salvage what nobody needs.")
			return false
		end
		if act("GearLevel", `{chosen}/{levels}`) then
			Audio.play("grow.level", 1.2)
			task.spawn(Parts.shine, tiles[chosen].button, 12)
			task.spawn(Parts.shine, card, 12)
		end
	end)
	local salvage, setSalvage = button("Salvage", 3, MUTED, function(piece)
		if Gear.wearer(PlayerState.data.Worn, chosen) then
			say("Someone wears it. Take it off first.")
			return false
		end
		if (piece.Rarity >= 3 or piece.Level > 0) and not isSure(chosen) then return end
		if act("Salvage", chosen) then Audio.play("grow.trade") end
	end)

	function update()
		local data = PlayerState.data
		local worn = data.Worn[id] and data.Worn[id][slot]
		local pieces = fitting(data, slot)
		title.Text = `{slot}s  {#pieces}`
		card.Visible, list.Visible, title.Visible = #pieces > 0, #pieces > 0, #pieces > 0
		if missing and #pieces > 0 then
			missing:Destroy()
			missing = nil
		elseif not missing and #pieces == 0 then
			local best = {}
			for _, name in Gear.order do best[name] = data.Gear[fitting(data, name)[1]] end
			missing = Missing(parent, 0, parent.AbsoluteSize.Y / parent:FindFirstAncestor("Root").UIScale.Scale, slot, best, choose)
		end
		for _, gui in { put, raise, salvage } do gui.Visible = #pieces > 0 end

		for pieceId, tile in tiles do
			if data.Gear[pieceId] then continue end
			tile.button:Destroy()
			tiles[pieceId] = nil
		end
		if not chosen or not data.Gear[chosen] then chosen = worn or pieces[1] end
		for order, pieceId in pieces do
			local tile = tiles[pieceId]
			if not tile or tile.level ~= data.Gear[pieceId].Level then
				if tile then tile.button:Destroy() end
				local gui, show = Parts.tile(list, size, data.Gear[pieceId], function()
					Audio.play("click")
					chosen, sure = pieceId, nil
					update()
				end)
				tile = { button = gui, show = show, level = data.Gear[pieceId].Level }
				tiles[pieceId] = tile
			end
			tile.button.LayoutOrder = order
			tile.show(Gear.wearer(data.Worn, pieceId), pieceId == chosen)
		end

		local spare = spares(data)
		sweep.Visible = spare ~= nil and #pieces > 0
		if spare then
			sweep.Text = sure == "sweep" and `Really all {spare.count}? +{UIKit.commas(spare.coins)}` or `Salvage {spare.count} spare up to {spare.stars} stars`
			sweep.TextColor3 = sure == "sweep" and UIKit.RED or GOLD
		end
		local piece = data.Gear[chosen]
		if not piece then return end
		local wearer = Gear.wearer(data.Worn, chosen)
		describe(data, piece, data.Gear[worn], wearer)
		setPut(wearer == id and "Take off" or "Put on", nil, true)
		local levels, price = nextRaise(data, piece)
		if levels == 0 then setRaise("Fully raised", nil, false) else setRaise("Raise", price, data.Coins >= price) end
		setSalvage(sure == chosen and "Sure?" or "Salvage", Gear.worth(piece), true, true)
		salvage.BackgroundTransparency = wearer and 0.6 or 0
	end
	return update
end
