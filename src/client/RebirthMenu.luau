-- The page of the rebirth: what has to be done before, what goes, what stays and what one gets. The button has to be held, and
-- meanwhile what goes leaves line by line, and the light of the new number grows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Data = ReplicatedStorage.Shared.Data
local Images = require(Data.Images)
local Rebirth = require(Data.Rebirth)
local Shop = require(Data.Shop)
local Client = script.Parent
local Ambience = require(Client.Ambience)
local Menus = require(Client.Menus)
local PlayerState = require(Client.PlayerState)
local RebirthFilm = require(Client.RebirthFilm)
local UIKit = require(Client.UIKit)
local Parts = require(Client.HeroGrowth.Parts)

local label, image, frame = UIKit.label, UIKit.image, UIKit.frame
local INK, GOLD, WHITE, MUTED, BLUE, GREEN = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED, UIKit.BLUE, UIKit.GREEN
local CENTER, MIDDLE = Vector2.new(0.5, 0.5), Enum.TextXAlignment.Center

local HOLD = 1.6 -- seconds
-- The rings of the globe above the fountain: { degrees askew, turns a second }
local RINGS = { { 24, 0.07 }, { -38, 0.1 }, { 82, 0.055 } }
local WIDE, GAP, ROW = 340, 20, 42 -- of the three lists

local function counted(list)
	local count = 0
	for _, amount in list do count += type(amount) == "number" and amount or 1 end
	return count
end
local function size(list)
	local count = 0
	for _ in list do count += 1 end
	return count
end
local function times(multiplier) return "×" .. string.format("%g", multiplier) end

local function lists(data)
	local pieces, materials = size(data.Gear), counted(Rebirth.materials(data))
	local goes = {
		{ "star", `Level {data.Level} becomes level 1` },
		{ "team", "The levels of all heroes" },
		{ "Coins", `{UIKit.commas(data.Coins)} Coins` },
		{ "Sword", "All depths of the Broken Shore" },
		{ "Crown", pieces > 0 and `{pieces} {pieces == 1 and "piece" or "pieces"} of equipment` or "All equipment" },
	}
	local stays = {
		{ "team", `{size(data.Characters)} heroes and their awakenings` },
		{ "Gems", `{UIKit.commas(data.Gems)} Gems` },
		{ "wish", "Team cards and their ranks" },
		{ "Crystal", "All materials" },
	}
	if #Shop.robux > 0 then table.insert(stays, { "Charm", "Everything bought with Robux" }) end
	return {
		{ title = "What goes", color = UIKit.RED, rows = goes },
		{ title = "What stays", color = BLUE, rows = stays },
		{ title = "What you get", color = GOLD, rows = {
			{ "power", `{times(data.Multiplier + Rebirth.gain)} Coins and XP, for good` },
			{ "Gems", `{UIKit.commas(Rebirth.gems)} Gems` },
			{ "Dust", pieces > 0 and `{materials} {materials == 1 and "material" or "materials"} from equipment` or "Materials from equipment" },
			{ "star", "First wins pay Gems again" },
			{ "wish", "Cards for first wins again" },
		} },
	}
end

return function(root)
	local phone = UIKit.onPhone()
	local data = PlayerState.data
	local veil = frame(root, { Name = "Veil", Position = UDim2.fromOffset(-200, -60), Size = UDim2.new(1, 400, 1, 120), BackgroundColor3 = WHITE, ZIndex = 0 })
	UIKit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(UIKit.PANEL, INK), Transparency = NumberSequence.new(0.24, 0.06) }, veil)
	local top = Menus.header(root, "star", "Rebirth", "The stars begin anew, and every win is worth more.")
	local page = frame(root, { Name = "Page", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local act, say = Parts.asking(page, UDim2.new(0.5, 0, 1, phone and -96 or -112))

	---- The multiplier, before and after

	local middle = top + (phone and 52 or 62)
	local wheel = image(page, { Image = Images.sigil, ImageColor3 = GOLD, ImageTransparency = 0.72, AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0, middle), Size = UDim2.fromOffset(330, 330) })
	Ambience.spin(wheel, 90)
	local rings, wide, began = {}, 250, os.clock()
	for i in RINGS do
		rings[i] = image(page, { Name = "Ring", Image = Images.ring, ImageColor3 = GOLD, ImageTransparency = 0.25, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0, middle), Rotation = RINGS[i][1] })
	end
	local turning = RunService.PreRender:Connect(function() -- seen from the side a ring gets narrow while it turns
		for i, ring in rings do ring.Size = UDim2.fromOffset(wide * math.max(0.06, math.abs(math.cos(((os.clock() - began) * RINGS[i][2] + i * 0.17) * 2 * math.pi))), wide) end
	end)
	page.Destroying:Once(function() turning:Disconnect() end)
	local light = image(page, { Image = Images.glow, ImageColor3 = GOLD, ImageTransparency = 0.6, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0, middle), Size = UDim2.fromOffset(760, 240) })
	label(page, { Text = times(data.Multiplier), FontFace = UIKit.TITLE, TextSize = 46, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0.5, -44, 0, middle - 8), Size = UDim2.fromOffset(200, 60) })
	label(page, { Text = "›", FontFace = UIKit.TITLE, TextSize = 44, TextXAlignment = MIDDLE, AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0, middle - 10), Size = UDim2.fromOffset(60, 60) })
	local after = UIKit.outlined(label(page, { Name = "After", Text = times(data.Multiplier + Rebirth.gain), FontFace = UIKit.TITLE, TextSize = 66, TextColor3 = GOLD, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5, 40, 0, middle - 8), Size = UDim2.fromOffset(240, 76) }), 3)
	label(page, { Text = "Coins and XP from every win", FontFace = UIKit.BOLD, TextSize = 17, TextXAlignment = MIDDLE, AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0, middle + 42), Size = UDim2.fromOffset(500, 24) })

	---- The three lists

	local leaving = {} -- the lines of what goes: { sign, words, where the sign is, how far it is from there to the globe }
	local tall = 5 * ROW + 56
	local y = middle + 66
	for i, info in lists(data) do
		local card = frame(page, { Name = info.title, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, (i - 2) * (WIDE + GAP), 0, y), Size = UDim2.fromOffset(WIDE, tall), BackgroundColor3 = WHITE })
		UIKit.round(card, 16)
		UIKit.stroke(card, info.color, 1.5, 0.35)
		UIKit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(info.color:Lerp(INK, 0.72), INK), Transparency = NumberSequence.new(0.1, 0.25) }, card)
		label(card, { Text = info.title, FontFace = UIKit.BOLD, TextSize = 20, TextColor3 = info.color, Position = UDim2.fromOffset(20, 11), Size = UDim2.new(1, -40, 0, 26) })
		for k, row in info.rows do
			local at = 46 + (k - 1) * ROW
			local sign = image(card, { Image = Images[row[1]], ImageColor3 = info.color:Lerp(WHITE, 0.35), AnchorPoint = CENTER, Position = UDim2.fromOffset(34, at + ROW / 2), Size = UDim2.fromOffset(25, 25) })
			local words = label(card, { Text = row[2], FontFace = UIKit.BOLD, TextSize = 16, Position = UDim2.fromOffset(60, at), Size = UDim2.new(1, -70, 0, ROW) })
			if i == 1 then
				sign.ZIndex = 5
				table.insert(leaving, { sign, words, at + ROW / 2, Vector2.new(1.5 * WIDE + GAP - 34, middle - y - at - ROW / 2) })
			end
		end
		UIKit.glide(card, 0, 70, i * 0.05)
	end

	---- What is still missing, and the button

	local height = phone and 62 or 54
	local foot = UDim2.new(0.5, 0, 1, phone and -12 or -26)
	local conditions, ready = Rebirth.conditions(data), Rebirth.isReady(data)
	if not ready then
		local list = frame(page, { Name = "Conditions", AnchorPoint = Vector2.new(0.5, 1), Position = foot, Size = UDim2.fromOffset(#conditions * 420, height), BackgroundTransparency = 1 })
		for i, condition in conditions do
			local pill = frame(list, { Position = UDim2.fromOffset((i - 1) * 420 + 8, 0), Size = UDim2.fromOffset(404, height), BackgroundColor3 = INK, BackgroundTransparency = 0.3 })
			UIKit.round(pill)
			UIKit.stroke(pill, condition.done and GREEN or MUTED, 1.5, 0.3)
			image(pill, { Image = Images.star, ImageColor3 = condition.done and GOLD or MUTED, ImageTransparency = condition.done and 0 or 0.6, AnchorPoint = CENTER, Position = UDim2.new(0, 32, 0.5, 0), Size = UDim2.fromOffset(28, 28) })
			label(pill, { Text = condition.text, FontFace = UIKit.BOLD, TextSize = 15, TextColor3 = condition.done and GREEN or WHITE, TextWrapped = true, Position = UDim2.fromOffset(56, 0), Size = UDim2.new(1, -72, 1, 0) })
		end
		return
	end
	local scale = UIKit.new("UIScale", {}, after)
	local function fill(share)
		for k, line in leaving do
			-- The signs fly up into the globe in a bow, one after the other, and back if the button is let go
			local gone = math.clamp((share * (#leaving + 2) - k + 1) / 2, 0, 1)
			local flown, grown = gone * gone, 25 + 40 * gone * (1 - gone)
			line[1].Position = UDim2.fromOffset(34 + line[4].X * flown, line[3] + line[4].Y * flown - 170 * flown * (1 - flown))
			line[1].ImageTransparency, line[1].Size, line[1].Rotation = math.max(0, gone - 0.85) / 0.15, UDim2.fromOffset(grown, grown), 200 * flown
			line[2].TextTransparency, line[2].Position = 0.85 * gone, UDim2.new(0, 60 + 26 * gone, 0, line[2].Position.Y.Offset)
		end
		light.Size, light.ImageTransparency = UDim2.fromOffset(760 + 420 * share, 240 + 130 * share), 0.6 - 0.4 * share
		wheel.Size, wheel.ImageTransparency = UDim2.fromOffset(330 + 150 * share, 330 + 150 * share), 0.72 - 0.4 * share
		scale.Scale, wide = 1 + 0.2 * share, 250 + 110 * share
	end
	Parts.holdButton(page, "Hold to let the stars begin anew", { Name = "Rebirth", AnchorPoint = Vector2.new(0.5, 1), Position = foot, Size = UDim2.fromOffset(460, height) }, HOLD, function()
		if not act("Rebirth", tostring(data.Rebirths)) then return end
		Menus.hold(true) -- the menu stays open behind the film, so that nobody can walk away meanwhile
		RebirthFilm(data.Multiplier, data.Multiplier + Rebirth.gain, function() root.Visible = false end, function()
			Menus.hold(false)
			Menus.close()
		end)
	end, fill)
end
