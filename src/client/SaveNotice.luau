-- Tells the player on top of everything else when their progress isn't safe, why, and what they can do.
local Audio = require(script.Parent.Audio)
local PlayerState = require(script.Parent.PlayerState)
local UIKit = require(script.Parent.UIKit)

local SaveNotice = {}

local READ_TIME = 9 -- seconds until the notice shrinks to its first line
local WIDTH, TALL, SHORT = 410, 68, 32
local PHONE = Vector2.new(940, 540) -- the size this is laid out for on phones, like the main screen

-- By what PlayerData calls it: a first line, which stays, and the rest
local WORDS = {
	waiting = { "Your last visit is still being saved", "One moment. Your progress is here in a few seconds." },
	loading = { "Your save can't be reached right now", "It is safe, and you get it back as soon as it can be. What you do until then isn't kept." },
	newer = { "This server is older than your save", "Join again to play on a newer one. Your save is safe, but nothing you do here is kept." },
	taken = { "Your save is open on another server", "Join again to go on with it. What you do here isn't kept any more." },
	saving = { "Saving doesn't work right now", "The game keeps trying. Stay for a while, so nothing gets lost." },
	studio = { "Progress isn't saved in this test", "Studio isn't allowed to use data stores. In the published game everything is kept." },
}

local card, title, text, edge, shown

local function build()
	local root = UIKit.screen("SaveNotice", 60, PHONE)
	local strip = UIKit.topbar(root)
	card = UIKit.frame(root, { Name = "Card", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -120), Size = UDim2.fromOffset(WIDTH, TALL), BackgroundColor3 = UIKit.INK, BackgroundTransparency = 0.08, Visible = false, ClipsDescendants = true })
	UIKit.round(card, 16)
	edge = UIKit.stroke(card, UIKit.RED, 1.5, 0.2)
	title = UIKit.label(card, { Name = "Title", FontFace = UIKit.BOLD, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 20) })
	text = UIKit.label(card, { Name = "Text", TextSize = 13, TextColor3 = UIKit.MUTED, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(16, 27), Size = UDim2.new(1, -32, 0, 38) })
	return UDim2.new(0.5, 0, 0, UIKit.onPhone() and strip + 8 or math.max(10, strip - 26)) -- on phones the wallet is above it
end

local function say(words, color, stays, place)
	local token = {}
	shown = token
	title.Text, text.Text, title.TextColor3, edge.Color = words[1], words[2], color, color
	card.Visible, card.Size = true, UDim2.fromOffset(WIDTH, words[2] == "" and SHORT or TALL)
	UIKit.tween(card, 0.35, { Position = place })
	task.wait(READ_TIME)
	if shown ~= token then return end
	if stays then
		UIKit.tween(card, 0.35, { Size = UDim2.fromOffset(title.TextBounds.X / card.Parent.UIScale.Scale + 36, SHORT) })
	else
		UIKit.tween(card, 0.35, { Position = UDim2.new(0.5, 0, 0, -120) })
	end
end

function SaveNotice.start()
	local place = build()
	local trouble
	PlayerState.changed:Connect(function()
		if PlayerState.trouble == trouble then return end
		local before = trouble
		trouble = PlayerState.trouble
		Audio.play(trouble and "ui.deny" or "ui.confirm")
		if trouble then
			say(WORDS[trouble], UIKit.RED, trouble ~= "studio", place)
		else
			say({ before == "saving" and "Everything is saved again" or "Your progress is back", "" }, UIKit.GREEN, false, place)
		end
	end)
end

return SaveNotice
