-- The settings card. Opens from the main screen and during battles.
local PlayerState = require(script.Parent.PlayerState)
local Audio = require(script.Parent.Audio)
local Menus = require(script.Parent.Menus)
local UIKit = require(script.Parent.UIKit)

local new, label, frame = UIKit.new, UIKit.label, UIKit.frame

local STEPS = 5 -- of a volume
local HEIGHT = 106 -- of a row, with the gap below it

-- Right away on this screen; the server keeps it.
local function set(id, value)
	PlayerState.data.Settings[id] = value
	PlayerState.ask("setting", value, id)
end

-- Changes something within some seconds, or right away.
local function turn(thing, seconds, goal, style)
	if seconds > 0 then return UIKit.tween(thing, seconds, goal, style) end
	for key, value in goal do thing[key] = value end
end

local function switch(parent, id)
	local on = PlayerState.data.Settings[id]
	local height = UIKit.onPhone() and 56 or 38
	local button = new("TextButton", { Name = id, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -22, 0.5, 0), Size = UDim2.fromOffset(height + 34, height), BackgroundColor3 = UIKit.INK, Text = "" }, parent)
	UIKit.round(button)
	local edge = UIKit.stroke(button, UIKit.GOLD, 1.5)
	local knob = frame(button, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(height - 10, height - 10), BackgroundColor3 = UIKit.WHITE })
	UIKit.round(knob)
	local function show(seconds)
		turn(button, seconds, { BackgroundColor3 = on and UIKit.GOLD or UIKit.INK })
		turn(knob, seconds, { BackgroundColor3 = on and UIKit.WHITE or UIKit.MUTED })
		turn(knob, seconds, { Position = UDim2.new(on and 1 or 0, on and -height / 2 or height / 2, 0.5, 0) }, Enum.EasingStyle.Back)
		turn(edge, seconds, { Color = on and UIKit.GOLD or UIKit.MUTED })
	end
	show(0)
	UIKit.pressable(button, function()
		on = not on
		Audio.play("click", on and 1.1 or 0.9)
		show(0.26)
		set(id, on)
	end)
end

-- Bars that get taller from step to step, between a button for less and one for more.
local function volume(parent, id)
	local level = math.round(PlayerState.data.Settings[id] * STEPS)
	local size = UIKit.onPhone() and 56 or 38
	local holder = frame(parent, { Name = id, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -22, 0.5, 0), Size = UDim2.fromOffset(size * 2 + 134, size), BackgroundTransparency = 1 })
	local bars, buttons = {}, {}
	for i = 1, STEPS do
		bars[i] = frame(holder, { Name = "Step" .. i, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, (i - (STEPS + 1) / 2) * 21, 0.5, 16), Size = UDim2.fromOffset(12, 8 + i * 5), BackgroundColor3 = UIKit.WHITE })
		UIKit.round(bars[i], 4)
	end
	local function show(seconds)
		for i, bar in bars do
			local on = i <= level
			turn(bar, seconds, { BackgroundColor3 = on and UIKit.GOLD or UIKit.MUTED, BackgroundTransparency = on and 0 or 0.7 })
		end
		-- The sign of a button that can't do any more is pale
		for by, button in buttons do turn(button, seconds, { TextTransparency = (level + by < 0 or level + by > STEPS) and 0.65 or 0 }) end
	end
	local function change(by)
		if level + by < 0 or level + by > STEPS then return Audio.play("ui.deny") end
		level += by
		show(0.15)
		UIKit.bump(bars[math.max(level, level - by)]) -- the one that has just gone on or out
		set(id, level / STEPS)
		Audio.volumes(PlayerState.data.Settings)
		Audio.play("ui.chime", 0.9 + 0.1 * level) -- so that they hear how loud that is
	end
	for _, info in { { "Less", "−", 0, -1 }, { "More", "+", 1, 1 } } do
		local name, sign, side, by = table.unpack(info)
		local button = new("TextButton", { Name = name, AnchorPoint = Vector2.new(side, 0.5), Position = UDim2.fromScale(side, 0.5), Size = UDim2.fromOffset(size, size), BackgroundColor3 = UIKit.INK, BackgroundTransparency = 0.25, Text = sign, FontFace = UIKit.BOLD, TextSize = 28, TextColor3 = UIKit.WHITE }, holder)
		UIKit.round(button)
		UIKit.stroke(button, UIKit.GOLD, 1.5, 0.3)
		buttons[by] = UIKit.pressable(button, function() change(by) end)
	end
	show(0)
end

local ROWS = {
	{ id = "MusicVolume", control = volume, room = 290, name = "Music", text = "How loud the music plays." },
	{ id = "SoundVolume", control = volume, room = 290, name = "Sound effects", text = "Everything else: blows, water, footsteps and menus." },
	{ id = "UltimateAnimations", control = switch, room = 140, name = "Ultimate animations", text = "Plays a full scene for each ultimate. Turned off, you get a quick cut-in instead and battles go faster." },
	{ id = "ImpactFrames", control = switch, room = 140, name = "Impact frames", text = "Flickers through a few stark drawings when a big hit lands. Turn this off if quick flashes bother you." },
}

return function(root)
	frame(root, { Position = UDim2.fromOffset(-200, -60), Size = UDim2.new(1, 400, 1, 120), BackgroundColor3 = UIKit.INK, BackgroundTransparency = 0.45, Active = true })
	local card = frame(root, { Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(620, 92 + #ROWS * HEIGHT), BackgroundColor3 = UIKit.WHITE })
	UIKit.round(card, 20)
	UIKit.stroke(card, UIKit.GOLD, 2, 0.2)
	new("UIGradient", { Rotation = 60, Color = ColorSequence.new(UIKit.INK, Color3.fromRGB(62, 50, 112)) }, card)
	label(card, { Text = "Settings", FontFace = UIKit.TITLE, TextSize = 30, Position = UDim2.fromOffset(30, 20), Size = UDim2.fromOffset(300, 40) })
	Menus.closeButton(card, UDim2.new(1, -18, 0, 40))

	for i, info in ROWS do
		local row = frame(card, { Position = UDim2.fromOffset(22, 78 + (i - 1) * HEIGHT), Size = UDim2.new(1, -44, 0, HEIGHT - 10), BackgroundColor3 = UIKit.INK, BackgroundTransparency = 0.4 })
		UIKit.round(row, 14)
		label(row, { Text = info.name, FontFace = UIKit.BOLD, TextSize = 19, Position = UDim2.fromOffset(20, 12), Size = UDim2.new(1, -info.room, 0, 24) })
		label(row, { Text = info.text, TextSize = 14, TextColor3 = UIKit.MUTED, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(20, 40), Size = UDim2.new(1, -info.room, 0, 50) })
		if PlayerState.data then info.control(row, info.id) end
		UIKit.enter(row, 0, 26, 0.05 * i)
	end
end
