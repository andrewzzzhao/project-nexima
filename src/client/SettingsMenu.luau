-- The settings card. Opens from the main screen and during battles.
local PlayerState = require(script.Parent.PlayerState)
local Audio = require(script.Parent.Audio)
local Menus = require(script.Parent.Menus)
local UIKit = require(script.Parent.UIKit)

local new, label, frame = UIKit.new, UIKit.label, UIKit.frame

local ROWS = {
	{ id = "UltimateAnimations", name = "Ultimate animations", text = "Plays a full scene for each ultimate. Turned off, you get a quick cut-in instead and battles go faster." },
	{ id = "ImpactFrames", name = "Impact frames", text = "Flickers through a few stark drawings when a big hit lands. Turn this off if quick flashes bother you." },
}

local function switch(parent, id)
	local on = PlayerState.data.Settings[id]
	local height = UIKit.onPhone() and 56 or 38
	local button = new("TextButton", { Name = id, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -22, 0.5, 0), Size = UDim2.fromOffset(height + 34, height), BackgroundColor3 = UIKit.INK, Text = "" }, parent)
	UIKit.round(button)
	local edge = UIKit.stroke(button, UIKit.GOLD, 1.5)
	local knob = frame(button, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(height - 10, height - 10), BackgroundColor3 = UIKit.WHITE })
	UIKit.round(knob)
	local function show(seconds)
		UIKit.tween(button, seconds, { BackgroundColor3 = on and UIKit.GOLD or UIKit.INK })
		UIKit.tween(knob, seconds, { Position = UDim2.new(on and 1 or 0, on and -height / 2 or height / 2, 0.5, 0), BackgroundColor3 = on and UIKit.WHITE or UIKit.MUTED })
		edge.Color = on and UIKit.GOLD or UIKit.MUTED
	end
	show(0)
	UIKit.pressable(button, function()
		Audio.play("click")
		on = not on
		show(0.2)
		PlayerState.data.Settings[id] = on -- right away on this screen; the server keeps it
		PlayerState.ask("setting", on, id)
	end)
end

return function(root)
	frame(root, { Position = UDim2.fromOffset(-200, -60), Size = UDim2.new(1, 400, 1, 120), BackgroundColor3 = UIKit.INK, BackgroundTransparency = 0.45, Active = true })
	local card = frame(root, { Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(620, 110 + #ROWS * 106), BackgroundColor3 = UIKit.WHITE })
	UIKit.round(card, 20)
	UIKit.stroke(card, UIKit.GOLD, 2, 0.2)
	new("UIGradient", { Rotation = 60, Color = ColorSequence.new(UIKit.INK, Color3.fromRGB(62, 50, 112)) }, card)
	label(card, { Text = "Settings", FontFace = UIKit.TITLE, TextSize = 30, Position = UDim2.fromOffset(30, 20), Size = UDim2.fromOffset(300, 40) })
	Menus.closeButton(card, UDim2.new(1, -18, 0, 40))

	for i, info in ROWS do
		local row = frame(card, { Position = UDim2.fromOffset(22, 78 + (i - 1) * 106), Size = UDim2.new(1, -44, 0, 96), BackgroundColor3 = UIKit.INK, BackgroundTransparency = 0.4 })
		UIKit.round(row, 14)
		label(row, { Text = info.name, FontFace = UIKit.BOLD, TextSize = 19, Position = UDim2.fromOffset(20, 12), Size = UDim2.fromOffset(400, 24) })
		label(row, { Text = info.text, TextSize = 14, TextColor3 = UIKit.MUTED, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(20, 40), Size = UDim2.new(1, -140, 0, 50) })
		if PlayerState.data then switch(row, info.id) end
	end
end
