-- Keeps one full-screen menu open at a time, and the pieces every menu shares.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Audio = require(script.Parent.Audio)
local UIKit = require(script.Parent.UIKit)
local Wipe = require(script.Parent.Wipe)

local PHONE = Vector2.new(1180, 600) -- the size menus are laid out for on phones

local event = Instance.new("BindableEvent")
local Menus = { changed = event.Event } -- fires with true when a menu opens and false when none is left

local current
local held = false

function Menus.isOpen() return current ~= nil end

-- Whether the open menu is on its way out. Opening it again now lets it stay.
function Menus.isLeaving() return current ~= nil and current.leaving == true end

-- While something covers the open menu, like the film of a wish, nobody can leave it.
function Menus.hold(on) held = on end

-- A menu that is a card on a dark sheet: both come and go on their own.
local function card(gui, away)
	for _, piece in gui.Root:GetChildren() do
		if piece.Name == "Card" then
			UIKit.pop(piece, away)
		elseif piece:IsA("Frame") then
			local clear = piece.BackgroundTransparency
			if not away then piece.BackgroundTransparency = 1 end
			UIKit.tween(piece, UIKit.GO, { BackgroundTransparency = away and 1 or clear })
		end
	end
end

-- Closes the open menu at once. slowly: its card may still shrink away.
function Menus.close(slowly)
	if not current then return end
	local menu = current
	current = nil
	menu.back:Destroy()
	if menu.gui then
		if slowly then
			card(menu.gui, true)
			task.delay(UIKit.GO, menu.gui.Destroy, menu.gui)
		else
			menu.gui:Destroy()
		end
	end
	if menu.onClose then menu.onClose() end
	event:Fire(false)
end

-- What the player's own "back" does: the menu goes the way it came.
function Menus.leave()
	local menu = current
	if not menu or menu.leaving or held then return end
	menu.leaving = true
	Audio.play("ui.close")
	if menu.colors then
		Wipe.play(menu.colors(), function()
			if current == menu and menu.leaving then Menus.close() end
		end, true)
	else
		Menus.close(true)
	end
end

-- build(root) fills the menu. It may return a function to run when the menu closes. colors() tells the colors of the stripes
-- it opens and closes behind. Without them it is a card over what is there.
function Menus.open(name, build, colors)
	if Menus.isLeaving() and current.name == name then
		current.leaving = false
		return
	end
	Menus.close()
	Audio.play("ui.open")
	local menu = { name = name, colors = colors, back = UIKit.keys({ Close = { Enum.KeyCode.ButtonB, Enum.KeyCode.Backspace } }, 4000, Menus.leave) }
	current = menu
	event:Fire(true)
	local function fill()
		if current ~= menu or menu.leaving then return end -- they were quicker
		local root
		root, menu.gui = UIKit.screen(name, 30, PHONE)
		menu.onClose = build(root)
		UIKit.select(root)
	end
	if colors then
		Wipe.play(colors(), fill)
	else
		fill()
		card(menu.gui)
	end
end

-- A dark edge at the top (0) or bottom (1) of the screen for text to stand on. It goes on outside the screen, because
-- phones keep the area next to their camera out of it.
function Menus.shade(root, edge, height)
	local shade = UIKit.frame(root, { Name = "Shade", AnchorPoint = Vector2.new(0, edge), Position = UDim2.new(0, -200, edge, edge * 120 - 60), Size = UDim2.new(1, 400, 0, height + 60), BackgroundColor3 = UIKit.INK, ZIndex = 0 })
	local point = NumberSequenceKeypoint.new
	UIKit.new("UIGradient", { Rotation = edge * 180 - 90, Transparency = NumberSequence.new({ point(0, 1), point(0.6, 0.35), point(1, 0.15) }) }, shade)
end

-- The icon and title in the top left corner, and the button to close in the top right one. Phones have less height, so
-- there it sits in the strip with Roblox's own buttons, without the subtitle.
-- left: how far from the edge it begins, if something else is there. Returns how far down the header reaches, and the height of
-- its middle.
function Menus.header(root, icon, title, subtitle, left)
	local strip, free = UIKit.topbar(root)
	local phone = UIKit.onPhone()
	local x, middle = math.max(phone and free + 16 or 40, left or 0), phone and strip / 2 or strip + 34
	local box = UIKit.frame(root, { Name = "Header", Position = UDim2.fromOffset(x, middle), Size = UDim2.fromOffset(680, 0), BackgroundTransparency = 1 })
	UIKit.image(box, { Image = Images[icon], ImageColor3 = UIKit.GOLD, AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(44, 44) })
	UIKit.label(box, { Text = title, FontFace = UIKit.TITLE, TextSize = 34, Position = UDim2.fromOffset(58, phone and -18 or -26), Size = UDim2.fromOffset(500, 36) })
	if not phone then
		UIKit.label(box, { Text = subtitle, TextSize = 15, TextColor3 = UIKit.MUTED, Position = UDim2.fromOffset(60, 10), Size = UDim2.fromOffset(620, 18) })
	end
	UIKit.glide(box, 0, -70)
	UIKit.glide(Menus.closeButton(root, UDim2.new(1, -36, 0, middle)), 0, -70)
	return phone and strip + 4 or strip + 84, middle
end

-- position is where the middle of the button's right edge goes.
function Menus.closeButton(parent, position)
	local size = UIKit.onPhone() and 62 or 48
	local button = UIKit.new("TextButton", { Name = "Close", AnchorPoint = Vector2.new(1, 0.5), Position = position, Size = UDim2.fromOffset(size, size), BackgroundColor3 = UIKit.INK, BackgroundTransparency = 0.25, Text = "×", FontFace = UIKit.BOLD, TextSize = 34, TextColor3 = UIKit.WHITE, ZIndex = 10 }, parent)
	UIKit.round(button)
	UIKit.stroke(button, UIKit.GOLD, 1.5, 0.3)
	return UIKit.pressable(button, Menus.leave)
end

return Menus
