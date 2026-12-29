-- Colours, fonts and small helpers shared by every screen.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Audio = require(script.Parent.Audio)

local UIKit = {}

UIKit.INK = Color3.fromRGB(16, 16, 34)
UIKit.PANEL = Color3.fromRGB(34, 34, 66)
UIKit.GOLD = Color3.fromRGB(255, 218, 140)
UIKit.WHITE = Color3.new(1, 1, 1)
UIKit.MUTED = Color3.fromRGB(178, 182, 216)
UIKit.GREEN = Color3.fromRGB(125, 240, 170)
UIKit.BLUE = Color3.fromRGB(130, 210, 255)
UIKit.RED = Color3.fromRGB(255, 105, 115)

local FAMILY = "rbxasset://fonts/families/Montserrat.json"
UIKit.REGULAR = Font.new(FAMILY, Enum.FontWeight.SemiBold)
UIKit.BOLD = Font.new(FAMILY, Enum.FontWeight.Bold)
UIKit.TITLE = Font.new(FAMILY, Enum.FontWeight.Heavy, Enum.FontStyle.Italic)

-- How everything on the screen moves: it comes in this time, and goes twice as fast, so that nobody has to wait for it.
UIKit.COME, UIKit.GO = 0.32, 0.14

local DESKTOP = Vector2.new(1280, 720)
local PHONE_TEXT = 15 -- the smallest text on phones, in layout units

-- Whether this is a phone-sized screen. Things are bigger there, so they can be read and pressed.
function UIKit.onPhone()
	local size = workspace.CurrentCamera.ViewportSize
	return math.min(size.X, size.Y) < 500
end

function UIKit.new(class, properties, parent)
	local instance = Instance.new(class)
	if instance:IsA("GuiObject") then instance.BorderSizePixel = 0 end
	for key, value in properties do instance[key] = value end
	instance.Parent = parent
	return instance
end
local new = UIKit.new

function UIKit.round(parent, pixels) -- without a size it becomes a pill or circle
	return new("UICorner", { CornerRadius = pixels and UDim.new(0, pixels) or UDim.new(1, 0) }, parent)
end

-- A place in the world above a part, for a label. The offsets of a BillboardGui turn along with its part, so a label over
-- something that lies on its side would hang beside it.
function UIKit.above(part, place)
	local spot = Instance.new("Attachment")
	spot.Parent = part
	spot.WorldCFrame = CFrame.new(place)
	return spot
end

function UIKit.stroke(parent, color, thickness, transparency)
	return new("UIStroke", { Color = color, Thickness = thickness or 1, Transparency = transparency or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
end

function UIKit.frame(parent, properties)
	return new("Frame", properties, parent)
end

function UIKit.label(parent, properties)
	local base = { BackgroundTransparency = 1, FontFace = UIKit.REGULAR, TextColor3 = UIKit.WHITE, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left }
	for key, value in properties do base[key] = value end
	if UIKit.onPhone() then base.TextSize = math.max(base.TextSize, PHONE_TEXT) end
	return new("TextLabel", base, parent)
end

function UIKit.image(parent, properties)
	local base = { BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit }
	for key, value in properties do base[key] = value end
	return new("ImageLabel", base, parent)
end

-- Shows who someone is: their portrait, or the icon they fight with in gold as long as there is none. close: only their head, for
-- portraits that show a lot more than that.
function UIKit.face(picture, def, close)
	local portrait, head = Images.portraits[def.id] or def.body and Images.portraits[def.body], close and Images.heads[def.id]
	picture.Image = portrait or Images[def.icon or def.element]
	picture.ImageRectOffset = head and Vector2.new(head[1], head[2]) or Vector2.zero
	picture.ImageRectSize = head and Vector2.new(head[3], head[3]) or Vector2.zero
	picture.ImageColor3, picture.ImageTransparency = portrait and UIKit.WHITE or UIKit.GOLD, portrait and 0 or 0.3
end

-- A dark line around text, so it stays readable on any background.
function UIKit.outlined(label, thickness)
	new("UIStroke", { Color = UIKit.INK, Thickness = thickness or 2, Transparency = 0.25 }, label)
	return label
end

-- Big letters for a title: a thick dark edge, a coloured side below, colours that run down them, and a shine that passes
-- over them every few seconds. info: text, size, colors (a ColorSequence from top to foot) and side (the side's colour).
-- Returns the box they are in.
function UIKit.logo(parent, info, properties)
	local size = info.size
	local box = UIKit.frame(parent, { Name = "Logo", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size * #info.text, size * 1.1) })
	for key, value in properties do box[key] = value end
	local function letters(color, below)
		return UIKit.label(box, { Text = info.text, FontFace = UIKit.TITLE, TextSize = size, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, below), Size = UDim2.fromScale(1, 1) })
	end
	UIKit.outlined(letters(info.side, size * 0.05), size * 0.036)
	UIKit.outlined(letters(UIKit.WHITE, 0), size * 0.022)
	new("UIGradient", { Rotation = 90, Color = info.colors }, letters(UIKit.WHITE, 0))
	local point = NumberSequenceKeypoint.new
	local shine = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1, 0), Transparency = NumberSequence.new({ point(0, 1), point(0.42, 1), point(0.5, 0.1), point(0.58, 1), point(1, 1) }) }, letters(UIKit.WHITE, 0))
	task.spawn(function()
		while box:IsDescendantOf(game) do
			UIKit.tween(shine, 1.2, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut).Completed:Wait()
			shine.Offset = Vector2.new(-1, 0)
			task.wait(1.8)
		end
	end)
	return box
end

-- A diamond and a line that fades out, to the left and right of a place. gap is how far they are from its middle.
-- Without a gap, a star fills the middle.
function UIKit.ornament(parent, position, gap, length)
	if not gap then
		gap = 22
		UIKit.image(parent, { Image = Images.star, ImageColor3 = UIKit.GOLD, AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromOffset(22, 22) })
	end
	for side = -1, 1, 2 do
		UIKit.frame(parent, { AnchorPoint = Vector2.new(0.5, 0.5), Position = position + UDim2.fromOffset(side * gap, 0), Size = UDim2.fromOffset(8, 8), Rotation = 45, BackgroundColor3 = UIKit.GOLD })
		local line = UIKit.frame(parent, { AnchorPoint = Vector2.new(0.5, 0.5), Position = position + UDim2.fromOffset(side * (gap + 12 + length / 2), 0), Size = UDim2.fromOffset(length, 2), BackgroundColor3 = UIKit.GOLD })
		new("UIGradient", { Rotation = side < 0 and 180 or 0, Transparency = NumberSequence.new(0, 1) }, line)
	end
end

-- A row of stars for a rarity.
function UIKit.stars(parent, count, size, properties)
	local base = { Size = UDim2.fromOffset(count * size, size), BackgroundTransparency = 1 }
	for key, value in properties do base[key] = value end
	local row = new("Frame", base, parent)
	for i = 1, count do
		UIKit.image(row, { Image = Images.star, ImageColor3 = UIKit.GOLD, Position = UDim2.fromOffset((i - 1) * size, 0), Size = UDim2.fromOffset(size, size) })
	end
	return row
end

-- A name on a dark bar along the bottom of a small rounded card.
-- The bar is a copy of the whole card that is see-through above the bar, so its corners match the card's.
function UIKit.nameBar(card, name, color, radius)
	local bar = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = UIKit.INK, ZIndex = 2 }, card)
	UIKit.round(bar, radius)
	local top = 1 - 22 / card.Size.Y.Offset
	local point = NumberSequenceKeypoint.new
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ point(0, 1), point(top, 1), point(top + 0.001, 0.15), point(1, 0.15) }) }, bar)
	UIKit.label(bar, { Text = name, TextColor3 = color, FontFace = UIKit.BOLD, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 22) })
end

-- About how many lines a text needs in a width, for boxes that are as high as what is in them.
function UIKit.lines(text, size, width)
	local lines, used = 1, 0
	for word in string.gmatch(text, "%S+") do
		local wide = (#word + 1) * size * 0.57
		if used > 0 and used + wide > width then
			lines += 1
			used = 0
		end
		used += wide
	end
	return lines
end

-- 1234567 becomes "1,234,567".
function UIKit.commas(number)
	local text = tostring(math.floor(number))
	local grouped = string.gsub(string.reverse(text), "(%d%d%d)", "%1,")
	return (string.gsub(string.reverse(grouped), "^,", ""))
end

function UIKit.tween(instance, seconds, goal, style, direction, wait)
	local tween = TweenService:Create(instance, TweenInfo.new(seconds, style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out, 0, false, wait or 0), goal)
	tween:Play()
	return tween
end

-- Goes back and forth between how something is now and a goal, until you cancel what this returns.
function UIKit.pulse(instance, seconds, goal)
	local tween = TweenService:Create(instance, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), goal)
	tween:Play()
	return tween
end

-- Lets something glide in from so many pixels beside its place. place: where that is, if it may still be on its way there.
function UIKit.glide(thing, x, y, wait, place)
	place = place or thing.Position
	thing.Position = place + UDim2.fromOffset(x, y)
	UIKit.tween(thing, UIKit.COME, { Position = place }, nil, nil, wait)
end

-- Lets something slide in from so many pixels beside its place and get clear on the way, with everything in it.
local CLEAR = { TextLabel = "TextTransparency", TextButton = "TextTransparency", ImageLabel = "ImageTransparency", UIStroke = "Transparency" }
function UIKit.enter(thing, x, y, wait, place)
	UIKit.glide(thing, x, y, wait, place)
	local list = thing:GetDescendants()
	table.insert(list, thing)
	for _, item in list do
		for _, key in { CLEAR[item.ClassName] or false, item:IsA("GuiObject") and "BackgroundTransparency" } do
			local clear = key and item[key] or 1
			if clear >= 1 then continue end
			item[key] = 1
			UIKit.tween(item, UIKit.COME * 0.7, { [key] = clear }, Enum.EasingStyle.Quad, nil, wait)
		end
	end
end

-- Lets a card jump up on the screen, or shrink away again. Returns the tween.
function UIKit.pop(card, away)
	local scale = card:FindFirstChildOfClass("UIScale") or new("UIScale", {}, card)
	if away then return UIKit.tween(scale, UIKit.GO, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In) end
	scale.Scale = 0.8
	return UIKit.tween(scale, UIKit.COME, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- Something has arrived in it: it jumps a little.
function UIKit.bump(thing)
	local scale = thing:FindFirstChildOfClass("UIScale") or new("UIScale", {}, thing)
	scale.Scale = 1.12
	UIKit.tween(scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- Shows an amount. When it changes, the number runs there and lights up: gold when it gets less, green when it gets more.
function UIKit.count(text, value)
	local number = text:FindFirstChildOfClass("NumberValue")
	if not number then
		number = new("NumberValue", { Value = value }, text)
		number:GetPropertyChangedSignal("Value"):Connect(function() text.Text = UIKit.commas(number.Value) end)
		text.Text = UIKit.commas(value)
	elseif number.Value ~= value then
		Audio.play("ui.run", value > number.Value and 1 or 0.85)
		text.TextColor3 = value > number.Value and UIKit.GREEN or UIKit.GOLD
		UIKit.tween(text, 1.1, { TextColor3 = UIKit.WHITE }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		UIKit.tween(number, 0.7, { Value = value }, Enum.EasingStyle.Quad)
	end
end

-- Lets a button answer: it grows a little and lights up under the mouse, gives way while it is held, and springs back.
function UIKit.pressable(button, onPressed)
	button.AutoButtonColor = false
	local scale = new("UIScale", {}, button)
	local light, pressed
	button:GetPropertyChangedSignal("GuiState"):Connect(function()
		local held, near = button.GuiState == Enum.GuiState.Press, button.GuiState == Enum.GuiState.Hover
		if near and not pressed and UserInputService.PreferredInput ~= Enum.PreferredInput.Touch then Audio.play("ui.hover") end
		pressed = held
		UIKit.tween(scale, held and 0.06 or 0.22, { Scale = held and 0.92 or near and 1.05 or 1 }, held and Enum.EasingStyle.Quad or Enum.EasingStyle.Back)
		local corner = button:FindFirstChildOfClass("UICorner")
		-- Not beside a layout: that would give the light a place in its row and push the words aside
		if not light and corner and button.BackgroundTransparency < 1 and not button:FindFirstChildWhichIsA("UILayout") then
			light = new("Frame", { Name = "Light", Size = UDim2.fromScale(1, 1), BackgroundColor3 = UIKit.WHITE, BackgroundTransparency = 1, ZIndex = 9 }, button)
			corner:Clone().Parent = light
		end
		if light then UIKit.tween(light, 0.12, { BackgroundTransparency = held and 0.7 or near and 0.86 or 1 }) end
	end)
	button.Activated:Connect(onPressed)
	return button
end

-- A pill-shaped button with text.
function UIKit.textButton(parent, properties, onPressed)
	local base = { BackgroundColor3 = UIKit.GOLD, FontFace = UIKit.BOLD, TextSize = 18, TextColor3 = UIKit.INK }
	for key, value in properties do base[key] = value end
	local button = new("TextButton", base, parent)
	UIKit.round(button)
	return UIKit.pressable(button, onPressed)
end

-- Keyboard and gamepad keys: { name = { key, ... } }. Keys of a higher priority come first and don't reach lower ones.
-- Destroy what this returns to let go of them.
function UIKit.keys(actions, priority, onPressed)
	local context = new("InputContext", { Priority = priority, Sink = true })
	for name, keys in actions do
		local action = new("InputAction", { Name = name }, context)
		for _, key in keys do new("InputBinding", { KeyCode = key }, action) end
		action.Pressed:Connect(function() onPressed(name) end)
	end
	context.Parent = ReplicatedStorage
	return context
end

-- A small chip that shows which key or gamepad button does something. Touch screens don't show it.
function UIKit.keyHint(parent, key, button, properties)
	local base = { FontFace = UIKit.BOLD, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Center, BackgroundColor3 = UIKit.INK, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(24, 19), ZIndex = 3 }
	for name, value in properties do base[name] = value end
	local chip = UIKit.label(parent, base)
	UIKit.round(chip, 5)
	local picture = UIKit.image(chip, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(30, 30) })
	local function show()
		local input = UserInputService.PreferredInput
		local gamepad = input == Enum.PreferredInput.Gamepad
		chip.Visible = input ~= Enum.PreferredInput.Touch
		chip.BackgroundTransparency = gamepad and 1 or 0.1
		chip.Text = gamepad and "" or UserInputService:GetStringForKeyCode(key)
		picture.Image = gamepad and UserInputService:GetImageForKeyCode(button) or ""
	end
	local changed = UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(show)
	chip.Destroying:Once(function() changed:Disconnect() end)
	show()
	return chip
end

-- With a gamepad, moves the selection into a menu: to the button with this name, or else to the first one.
function UIKit.select(parent, name)
	if UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad then return end
	local button = name and parent:FindFirstChild(name, true)
	if button then GuiService.SelectedObject = button else GuiService:Select(parent) end
end

-- A ScreenGui whose contents are laid out for 1280x720 and scaled to fit any screen. On phones they are laid out for
-- phoneSize instead. That is smaller, so everything in them gets bigger.
-- Returns the frame to build in, the gui, and a function that gives the current scale.
function UIKit.screen(name, order, phoneSize)
	local design = phoneSize and UIKit.onPhone() and phoneSize or DESKTOP
	local gui = new("ScreenGui", { Name = name, ResetOnSpawn = false, IgnoreGuiInset = true, ClipToDeviceSafeArea = false, DisplayOrder = order, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local root = new("Frame", { Name = "Root", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, gui)
	local scale = new("UIScale", {}, root)
	local function fit()
		local size = gui.AbsoluteSize
		scale.Scale = math.max(0.35, math.min(size.X / design.X, size.Y / design.Y))
		root.Size = UDim2.fromOffset(size.X / scale.Scale, size.Y / scale.Scale)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	return root, gui, function() return scale.Scale end
end

-- The strip along the top of the screen with Roblox's own buttons, in the layout units of a root from UIKit.screen:
-- how tall it is, and where the free part next to the buttons starts. It can still change while the game starts.
function UIKit.topbar(root)
	local free, scale = GuiService.TopbarInset, root.UIScale.Scale
	return free.Max.Y / scale, free.Min.X / scale
end

return UIKit
