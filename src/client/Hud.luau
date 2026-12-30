-- The main screen while walking around: Coins and Gems, menu buttons, the team, where to go and the action button.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Characters = require(Data.Characters)
local Colors = require(Data.Colors)
local Images = require(Data.Images)
local Rebirth = require(Data.Rebirth)
local Shop = require(Data.Shop)
local Ambience = require(script.Parent.Ambience)
local DepthChooser = require(script.Parent.DepthChooser)
local GiftCard = require(script.Parent.GiftCard)
local LevelBadge = require(script.Parent.LevelBadge)
local Menus = require(script.Parent.Menus)
local PlayerState = require(script.Parent.PlayerState)
local UIKit = require(script.Parent.UIKit)

local Hud = {}

local new, label, image, frame = UIKit.new, UIKit.label, UIKit.image, UIKit.frame
local INK, GOLD, WHITE, BLUE = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.BLUE
local CENTER = Vector2.new(0.5, 0.5)
local RIGHT, MIDDLE = Enum.TextXAlignment.Right, Enum.TextXAlignment.Center

local BUTTONS = {
	{ name = "Shop", icon = "Coins", key = Enum.KeyCode.B, pad = Enum.KeyCode.DPadDown },
	{ name = "Wish", icon = "wish", key = Enum.KeyCode.G, pad = Enum.KeyCode.DPadUp },
	{ name = "Team", icon = "team", key = Enum.KeyCode.T, pad = Enum.KeyCode.DPadLeft },
	{ name = "Settings", icon = "gear", key = Enum.KeyCode.P, pad = Enum.KeyCode.DPadRight },
	{ name = "Rebirth", icon = "star", key = Enum.KeyCode.R, pad = Enum.KeyCode.ButtonY }, -- once the last guardian is beaten
}
local METER = 3.6 -- studs
local PHONE = Vector2.new(940, 540) -- the size this is laid out for on phones

local root, gui, callbacks
local amounts, corner, party, goal = {}, nil, nil, nil
local places = {} -- piece -> where it belongs, and from where it glides there
local onTheWay = 0 -- Gems of a gift that the wallet doesn't show yet

-- Amounts that have changed behind a menu run to their new value when one can see them again.
local function showAmounts()
	local data = PlayerState.data
	if not data or not gui.Enabled then return end
	for name, text in amounts do UIKit.count(text, name == "Gems" and math.max(0, data.Gems - onTheWay) or data[name]) end
end

function Hud.setVisible(visible)
	local comes = visible and not gui.Enabled
	gui.Enabled = visible
	ProximityPromptService.Enabled = visible
	if not comes then return end
	for piece, info in places do UIKit.glide(piece, info.x, info.y, 0, info.place) end
	showAmounts()
end

-- Whether something of this screen lies in that part of the picture, in pixels from its upper left corner.
function Hud.covers(from, to)
	for holder in places do
		for _, piece in holder:GetChildren() do
			if not piece:IsA("GuiObject") or not piece.Visible then continue end
			local low = piece.AbsolutePosition - gui.AbsolutePosition
			local high = low + piece.AbsoluteSize
			if low.X < to.X and high.X > from.X and low.Y < to.Y and high.Y > from.Y then return true end
		end
	end
	return false
end

---- The corner

-- What a player could do next. far: how long the way to the star gate is
local function nextTask(far)
	local data = PlayerState.data
	if not data or not Rebirth.isNear(data) then return "Beat the shades past the star gate" .. far end
	for _, condition in Rebirth.conditions(data) do
		if not condition.done then return condition.text end
	end
	return "The stars are ready for a rebirth"
end

local function buildCorner()
	local phone = UIKit.onPhone()
	local size = phone and 66 or 56 -- of the buttons
	local side = Vector2.new(phone and 0 or 1, 0)
	local wallet = frame(root, { Name = "Wallet", AnchorPoint = side, Size = UDim2.fromOffset(268, 34), BackgroundTransparency = 1 })
	corner = frame(root, { Name = "Corner", AnchorPoint = side, Size = UDim2.fromOffset(#BUTTONS * (size + 22) - 22, size), BackgroundTransparency = 1 })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = phone and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 22), SortOrder = Enum.SortOrder.LayoutOrder }, corner)
	goal = frame(root, { Name = "Goal", Size = UDim2.fromOffset(440, 66), BackgroundTransparency = 1 })
	-- On big screens Roblox's chat is in the top left corner, so there only the goal goes on the left, below the chat.
	-- Phones keep the chat closed and have a thumb on the jump button, so there everything goes next to and under
	-- Roblox's own buttons.
	local function settle()
		local strip, free = UIKit.topbar(root)
		if phone then
			places[wallet] = { place = UDim2.fromOffset(free + 14, strip / 2 - 17), x = 0, y = -50 }
			places[corner] = { place = UDim2.fromOffset(30, strip + 6), x = -90, y = 0 }
			places[goal] = { place = UDim2.fromOffset(28, strip + size + 46), x = -120, y = 0 }
		else
			places[wallet] = { place = UDim2.new(1, -24, 0, math.max(10, strip / 2 - 17)), x = 90, y = 0 }
			places[corner] = { place = UDim2.new(1, -28, 0, math.max(52, strip) + 8), x = 120, y = 0 }
			places[goal] = { place = UDim2.new(0, 24, 0.4, 0), x = -120, y = 0 }
		end
		for _, piece in { wallet, corner, goal } do piece.Position = places[piece].place end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(settle)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(settle)
	settle()

	for i, info in { { "Gems", BLUE }, { "Coins", GOLD } } do
		local pill = frame(wallet, { Name = info[1], Position = UDim2.fromOffset((i - 1) * 138, 0), Size = UDim2.fromOffset(130, 34), BackgroundColor3 = INK, BackgroundTransparency = 0.25 })
		UIKit.round(pill)
		UIKit.stroke(pill, info[2], 1.5, 0.4)
		image(pill, { Image = Images[info[1]], ImageColor3 = info[2], Position = UDim2.fromOffset(9, 6), Size = UDim2.fromOffset(22, 22) })
		amounts[info[1]] = label(pill, { Text = "", FontFace = UIKit.BOLD, TextSize = 17, Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -46, 1, 0) })
	end
	LevelBadge(wallet, UDim2.fromOffset(phone and 276 or -138, 0), function() callbacks.Showcase() end)

	for i, info in BUTTONS do
		local button = new("TextButton", { Name = info.name, LayoutOrder = i, Size = UDim2.fromOffset(size, size), BackgroundColor3 = INK, BackgroundTransparency = 0.25, Text = "" }, corner)
		UIKit.round(button)
		UIKit.stroke(button, GOLD, 1.5, 0.35)
		image(button, { Image = Images[info.icon], AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.56, 0.56) })
		UIKit.outlined(label(button, { Text = info.name, FontFace = UIKit.BOLD, TextSize = 14, TextXAlignment = MIDDLE, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 5), Size = UDim2.fromOffset(80, 18) }))
		UIKit.keyHint(button, info.key, info.pad, { Position = UDim2.fromScale(0.88, 0.1) })
		UIKit.pressable(button, function() callbacks[info.name]() end)
	end

	local rebirth = corner.Rebirth
	rebirth.LayoutOrder = phone and #BUTTONS or 0 -- the outermost, so that the others stay where they are
	rebirth.Visible = false
	local shine = image(rebirth, { Name = "Shine", Image = Images.glow, ImageColor3 = GOLD, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(2.3, 2.3), ZIndex = 0 })
	Ambience.breathe(shine, 1.1, { ImageTransparency = 0.7 })
	local gift = frame(corner.Shop, { Name = "Gift", AnchorPoint = CENTER, Position = UDim2.fromScale(0.13, 0.13), Size = UDim2.fromOffset(13, 13), Rotation = 45, BackgroundColor3 = GOLD, ZIndex = 3 })
	UIKit.stroke(gift, INK, 2, 0.3)

	-- Where to go next, on a dark strip that ends softly: the island behind it is bright
	local strip = frame(goal, { Name = "Strip", Position = UDim2.fromOffset(-10, 0), Size = UDim2.fromOffset(430, 60), BackgroundColor3 = INK, BackgroundTransparency = 0.38, ZIndex = 0 })
	UIKit.round(strip, 12)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.66, 0.08), NumberSequenceKeypoint.new(1, 1) }) }, strip)
	local mark = frame(goal, { AnchorPoint = CENTER, Position = UDim2.fromOffset(11, 18), Size = UDim2.fromOffset(13, 13), Rotation = 45, BackgroundColor3 = GOLD })
	UIKit.stroke(mark, INK, 2, 0.3)
	UIKit.outlined(label(goal, { Text = "Broken Shore", FontFace = UIKit.BOLD, TextSize = 21, Position = UDim2.fromOffset(30, 5), Size = UDim2.fromOffset(240, 26) }))
	UIKit.outlined(label(goal, { Name = "Text", Text = nextTask(""), TextSize = 18, Position = UDim2.fromOffset(30, 31), Size = UDim2.fromOffset(400, 23) }))
end

---- The team, on the right

local function buildParty()
	party = frame(root, { Name = "Party", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -22, 0.5, -20), Size = UDim2.fromOffset(200, 240), BackgroundTransparency = 1 })
	places[party] = { place = party.Position, x = 150, y = 0 }
	new("UIListLayout", { Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, party)
end

local function updateParty(team)
	for _, row in party:GetChildren() do
		if row:IsA("GuiObject") then row:Destroy() end
	end
	for i, id in team do
		local def = Characters[id]
		local colors = Colors(def)
		local row = new("TextButton", { Name = id, LayoutOrder = i, Size = UDim2.fromOffset(170, 52), BackgroundTransparency = 1, Text = "" }, party)
		row.Activated:Connect(function() callbacks.Team() end)
		local bar = frame(row, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -24, 0.5, 0), Size = UDim2.fromOffset(136, 34), BackgroundColor3 = WHITE })
		new("UIGradient", { Color = ColorSequence.new(colors.deep, INK), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.25), NumberSequenceKeypoint.new(1, 0.15) }) }, bar)
		UIKit.outlined(label(bar, { Text = def.name, FontFace = UIKit.BOLD, TextSize = 16, TextXAlignment = RIGHT, Size = UDim2.new(1, -36, 1, 0) }))
		local face = frame(row, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(50, 50), BackgroundColor3 = colors.deep, ClipsDescendants = true })
		UIKit.round(face)
		UIKit.stroke(face, i == 1 and GOLD or colors.color, i == 1 and 2.5 or 1.5)
		UIKit.round(image(face, { Image = Images.portraits[id], AnchorPoint = Vector2.new(0.5, 0.42), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.45, 1.45) }))
	end
end

---- The action button: a prompt in the world, shown in the game's own style

local function showPrompt(prompt)
	local button = new("TextButton", { Name = "Action", Position = UDim2.new(0.5, 120, 0.58, 0), Size = UDim2.fromOffset(230, UIKit.onPhone() and 64 or 46), BackgroundColor3 = WHITE, Text = "" }, root)
	UIKit.round(button)
	new("UIGradient", { Color = ColorSequence.new(INK, UIKit.PANEL), Transparency = NumberSequence.new(0.1, 0.35) }, button)
	UIKit.stroke(button, GOLD, 2)
	image(button, { Image = Images[prompt:GetAttribute("Icon") or "wish"], ImageColor3 = GOLD, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), Size = UDim2.fromOffset(26, 26) })
	label(button, { Text = prompt.ActionText, FontFace = UIKit.BOLD, TextSize = 18, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -90, 1, 0) })
	UIKit.keyHint(button, prompt.KeyboardKeyCode, prompt.GamepadKeyCode, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(28, 26), BackgroundColor3 = GOLD, TextColor3 = INK, TextSize = 15 })
	UIKit.pressable(button, function()
		prompt:InputHoldBegin()
		prompt:InputHoldEnd()
	end)
	UIKit.tween(button, UIKit.COME, { Position = UDim2.new(0.5, 100, 0.58, 0) })
	prompt.PromptHidden:Wait()
	button:Destroy()
end

---- The gift for testing the game (Data/Testing). The server has added it already, and says on the player how much it was.

local function showGift()
	local player = Players.LocalPlayer
	if not player:GetAttribute("TestingGift") then player:GetAttributeChangedSignal("TestingGift"):Wait() end
	onTheWay = player:GetAttribute("TestingGift")
	while not gui.Enabled do gui:GetPropertyChangedSignal("Enabled"):Wait() end
	task.wait(1) -- the title has just gone, and the screen comes in
	GiftCard(root, amounts.Gems.Parent, onTheWay, function()
		onTheWay = 0
		showAmounts()
	end)
end

----

local function update()
	local data = PlayerState.data
	if not data then return end
	showAmounts()
	updateParty(data.Team)
	corner.Rebirth.Visible = Rebirth.isNear(data)
	corner.Rebirth.Shine.Visible = Rebirth.isReady(data)
	local _, _, there = Shop.gift(data)
	corner.Shop.Gift.Visible = there
end

-- callbacks: what each of the buttons does, by its name, and Showcase() for the player's own level
function Hud.start(functions)
	callbacks = functions
	root, gui = UIKit.screen("Hud", 5, PHONE)
	buildCorner()
	buildParty()
	PlayerState.changed:Connect(update)
	update()
	task.spawn(showGift)

	local keys = {}
	for _, info in BUTTONS do keys[info.name] = { info.key, info.pad } end
	UIKit.keys(keys, 1900, function(name)
		if (gui.Enabled or Menus.isLeaving()) and corner[name].Visible then callbacks[name]() end
	end)

	ProximityPromptService.PromptShown:Connect(function(prompt)
		if prompt.Style == Enum.ProximityPromptStyle.Custom then showPrompt(prompt) end
	end)
	task.spawn(function()
		local spot = workspace:WaitForChild("Map"):WaitForChild("EncounterSpot")
		task.spawn(DepthChooser, goal, UDim2.fromOffset(0, 68), "BrokenShore", spot)
		while true do
			task.wait(0.3)
			local distance = Players.LocalPlayer:DistanceFromCharacter(spot.Position)
			goal.Text.Text = nextTask(distance > 0 and ` · {math.round(distance / METER)} m` or "")
		end
	end)
end

return Hud
