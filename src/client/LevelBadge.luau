-- The player's level and how far the next one is, in the look of the amounts of Coins and Gems beside it. After a rebirth it also
-- tells what their wins are worth. Pressing it shows what others see of them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Images = require(Data.Images)
local Levels = require(Data.Levels)
local PlayerState = require(script.Parent.PlayerState)
local UIKit = require(script.Parent.UIKit)

return function(parent, position, onPressed)
	local pill = UIKit.new("TextButton", { Name = "Level", Position = position, Size = UDim2.fromOffset(130, 34), BackgroundColor3 = UIKit.INK, BackgroundTransparency = 0.25, Text = "" }, parent)
	UIKit.round(pill)
	UIKit.pressable(pill, onPressed)
	local edge = UIKit.stroke(pill, UIKit.WHITE, 1.5, 0.5)
	UIKit.image(pill, { Image = Images.star, ImageColor3 = UIKit.GOLD, Position = UDim2.fromOffset(8, 5), Size = UDim2.fromOffset(23, 23) })
	local text = UIKit.label(pill, { Name = "Text", Text = "", FontFace = UIKit.BOLD, TextSize = 16, Position = UDim2.fromOffset(38, 4), Size = UDim2.new(1, -44, 0, 18) })
	local bar = UIKit.frame(pill, { Position = UDim2.fromOffset(38, 24), Size = UDim2.fromOffset(78, 4), BackgroundColor3 = UIKit.WHITE, BackgroundTransparency = 0.8 })
	UIKit.round(bar)
	local fill = UIKit.frame(bar, { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = UIKit.GOLD })
	UIKit.round(fill)

	-- On the outer side, where nothing else is: to the left on big screens, to the right on phones
	local phone = UIKit.onPhone()
	local worth = UIKit.frame(pill, { Name = "Multiplier", AnchorPoint = Vector2.new(phone and 0 or 1, 0), Position = phone and UDim2.new(1, 8, 0, 0) or UDim2.fromOffset(-8, 0), Size = UDim2.fromOffset(66, 34), BackgroundColor3 = UIKit.INK, BackgroundTransparency = 0.25 })
	UIKit.round(worth)
	UIKit.stroke(worth, UIKit.GOLD, 1.5, 0.3)
	local times = UIKit.label(worth, { Text = "", FontFace = UIKit.BOLD, TextSize = 17, TextColor3 = UIKit.GOLD, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1) })

	local level
	local function update()
		local data = PlayerState.data
		if not data then return end
		local share = data.Level == Levels.max and 1 or data.Xp / Levels.xpFor(data.Level)
		if level and data.Level > level then -- a new level lights the whole pill up for a moment
			fill.Size = UDim2.fromScale(0, 1)
			edge.Color, edge.Transparency, edge.Thickness = UIKit.GOLD, 0, 4
			UIKit.tween(edge, 1.6, { Color = UIKit.WHITE, Transparency = 0.5, Thickness = 1.5 })
		end
		level = data.Level
		text.Text = `Level {level}`
		worth.Visible, times.Text = data.Multiplier > 1, "×" .. string.format("%g", data.Multiplier)
		UIKit.tween(fill, 0.6, { Size = UDim2.fromScale(share, 1) })
	end
	local connection = PlayerState.changed:Connect(update)
	pill.Destroying:Once(function() connection:Disconnect() end)
	update()
end
