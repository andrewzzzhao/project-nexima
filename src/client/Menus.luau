-- Keeps one full-screen menu open at a time, and the pieces every menu shares.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Audio = require(script.Parent.Audio)
local UIKit = require(script.Parent.UIKit)

local PHONE = Vector2.new(1180, 600) -- the size menus are laid out for on phones

local event = Instance.new("BindableEvent")
local Menus = { changed = event.Event } -- fires with true when a menu opens and false when none is left

local current

function Menus.isOpen() return current ~= nil end

function Menus.close()
	if not current then return end
	local menu = current
	current = nil
	menu.back:Destroy()
	menu.gui:Destroy()
	if menu.onClose then menu.onClose() end
	event:Fire(false)
end

-- build(root) fills the menu. It may return a function to run when the menu closes.
function Menus.open(name, build)
	Menus.close()
	Audio.play("click")
	local root, gui = UIKit.screen(name, 30, PHONE)
	local menu = { gui = gui, back = UIKit.keys({ Close = { Enum.KeyCode.ButtonB, Enum.KeyCode.Backspace } }, 4000, function()
		Audio.play("click")
		Menus.close()
	end) }
	current = menu
	menu.onClose = build(root)
	local place = root.Position
	root.Position += UDim2.fromOffset(0, 18) -- glides up into its place
	UIKit.tween(root, 0.35, { Position = place })
	event:Fire(true)
	UIKit.select(root)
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
-- Returns how far down the header reaches, and the height of its middle.
function Menus.header(root, icon, title, subtitle)
	local strip, free = UIKit.topbar(root)
	local phone = UIKit.onPhone()
	local x, middle = phone and free + 16 or 40, phone and strip / 2 or strip + 34
	UIKit.image(root, { Image = Images[icon], ImageColor3 = UIKit.GOLD, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(x, middle), Size = UDim2.fromOffset(44, 44) })
	UIKit.label(root, { Text = title, FontFace = UIKit.TITLE, TextSize = 34, Position = UDim2.fromOffset(x + 58, middle - (phone and 18 or 26)), Size = UDim2.fromOffset(500, 36) })
	if not phone then
		UIKit.label(root, { Text = subtitle, TextSize = 14, TextColor3 = UIKit.MUTED, Position = UDim2.fromOffset(x + 60, middle + 10), Size = UDim2.fromOffset(620, 18) })
	end
	Menus.closeButton(root, UDim2.new(1, -36, 0, middle))
	return phone and strip + 4 or strip + 84, middle
end

-- position is where the middle of the button's right edge goes.
function Menus.closeButton(parent, position)
	local size = UIKit.onPhone() and 62 or 48
	local button = UIKit.new("TextButton", { Name = "Close", AnchorPoint = Vector2.new(1, 0.5), Position = position, Size = UDim2.fromOffset(size, size), BackgroundColor3 = UIKit.INK, BackgroundTransparency = 0.25, Text = "×", FontFace = UIKit.BOLD, TextSize = 34, TextColor3 = UIKit.WHITE, ZIndex = 10 }, parent)
	UIKit.round(button)
	UIKit.stroke(button, UIKit.GOLD, 1.5, 0.3)
	return UIKit.pressable(button, function()
		Audio.play("click")
		Menus.close()
	end)
end

return Menus
