-- The title that covers the screen while the game loads.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")

local Menus = require(script.Parent.Menus)
local UIKit = require(script.Parent.UIKit)

local TitleScreen = {}

function TitleScreen.show()
	local root, gui = UIKit.screen("Title", 100)
	Menus.backdrop(root)
	local MIDDLE = Enum.TextXAlignment.Center
	UIKit.label(root, { Text = "PROJECT", FontFace = UIKit.BOLD, TextSize = 24, TextColor3 = UIKit.GOLD, TextXAlignment = MIDDLE, Position = UDim2.new(0, 0, 0.5, -92), Size = UDim2.new(1, 0, 0, 30) })
	UIKit.label(root, { Text = "NEXIMA", FontFace = UIKit.TITLE, TextSize = 108, TextXAlignment = MIDDLE, Position = UDim2.new(0, 0, 0.5, -70), Size = UDim2.new(1, 0, 0, 110) })
	local status = UIKit.label(root, { Text = "Crossing the Sea of Stars…", TextSize = 18, TextColor3 = UIKit.MUTED, TextXAlignment = MIDDLE, Position = UDim2.new(0, 0, 0.5, 60), Size = UDim2.new(1, 0, 0, 24) })
	TweenService:Create(status, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { TextTransparency = 0.6 }):Play()
	ReplicatedFirst:RemoveDefaultLoadingScreen()

	-- Fades out through white. onWhite runs while nothing behind the title can be seen yet.
	local title = {}
	function title.close(onWhite)
		local cover = UIKit.frame(root, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = UIKit.WHITE, BackgroundTransparency = 1, ZIndex = 5 })
		UIKit.tween(cover, 0.25, { BackgroundTransparency = 0 }, Enum.EasingStyle.Linear).Completed:Wait()
		for _, thing in root:GetChildren() do
			if thing ~= cover and thing:IsA("GuiObject") then thing:Destroy() end
		end
		onWhite()
		UIKit.tween(cover, 0.6, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad).Completed:Wait()
		gui:Destroy()
	end
	return title
end

return TitleScreen
