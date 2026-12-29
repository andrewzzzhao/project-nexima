-- A card over the island that brings a gift of Gems. They fly from it into the wallet.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Images = require(Data.Images)
local Wishes = require(Data.Wishes)
local Ambience = require(script.Parent.Ambience)
local Audio = require(script.Parent.Audio)
local UIKit = require(script.Parent.UIKit)

local SIZE = Vector2.new(400, 92)
local READ_TIME = 7 -- seconds
local GEMS, GAP = 9, 0.06 -- how many fly, and the seconds between them
local CENTER = Vector2.new(0.5, 0.5)

-- root: of the main screen. pill: the wallet's Gems. onArrive: runs when the first Gem gets there.
return function(root, pill, amount, onArrive)
	local place = UDim2.new(0.5, 0, 0, UIKit.onPhone() and UIKit.topbar(root) + 86 or 104) -- below SaveNotice
	local card = UIKit.frame(root, { Name = "Gift", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -SIZE.Y - 20), Size = UDim2.fromOffset(SIZE.X, SIZE.Y), BackgroundColor3 = UIKit.WHITE })
	UIKit.round(card, 20)
	UIKit.new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(38, 62, 118), UIKit.INK), Transparency = NumberSequence.new(0.08) }, card)
	UIKit.stroke(card, UIKit.BLUE, 1.5, 0.25)
	local shine = UIKit.image(card, { Image = Images.glow, ImageColor3 = UIKit.BLUE, AnchorPoint = CENTER, Position = UDim2.new(0, 52, 0.5, 0), Size = UDim2.fromOffset(130, 130), ImageTransparency = 0.25 })
	Ambience.breathe(shine, 1.2, { ImageTransparency = 0.6 })
	local picture = UIKit.image(card, { Image = Images.Gems, ImageColor3 = UIKit.BLUE, AnchorPoint = CENTER, Position = shine.Position, Size = UDim2.fromOffset(54, 54) })
	UIKit.label(card, { Name = "Title", Text = `{UIKit.commas(amount)} Gems for you`, FontFace = UIKit.TITLE, TextSize = 24, Position = UDim2.fromOffset(100, 11), Size = UDim2.new(1, -112, 0, 30) })
	UIKit.label(card, { Name = "Text", Text = `Thank you for testing the game!\nThat's {amount // Wishes.options.Single.cost} wishes at the fountain.`, TextSize = 14, TextColor3 = UIKit.MUTED, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(100, 43), Size = UDim2.new(1, -112, 0, 40) })

	Audio.play("grow.great")
	UIKit.tween(card, 0.5, { Position = place }, Enum.EasingStyle.Back)
	task.wait(1.1)

	local function spot(thing) -- the middle of something, in the units of root
		local middle = (thing.AbsolutePosition + thing.AbsoluteSize / 2 - root.AbsolutePosition) / root.UIScale.Scale
		return UDim2.fromOffset(middle.X, middle.Y)
	end
	local from, to = spot(picture), spot(pill:FindFirstChildOfClass("ImageLabel"))
	for i = 1, GEMS do
		local gem = UIKit.image(root, { Name = "Gem", Image = Images.Gems, ImageColor3 = UIKit.BLUE, AnchorPoint = CENTER, Position = from, Size = UDim2.fromOffset(30, 30), ZIndex = 5 })
		local angle = i * 2.4 -- round the picture, so that they don't lie on each other
		UIKit.tween(gem, 0.35, { Position = from + UDim2.fromOffset(46 * math.cos(angle), 38 * math.sin(angle)) }, Enum.EasingStyle.Quad)
		task.delay(0.35 + i * GAP, function()
			UIKit.tween(gem, 0.6, { Position = to, Size = UDim2.fromOffset(20, 20) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Wait()
			gem:Destroy()
			if i == 1 then onArrive() end
		end)
	end

	task.wait(READ_TIME)
	UIKit.tween(card, 0.3, { Position = UDim2.new(0.5, 0, 0, -SIZE.Y - 20) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Wait()
	card:Destroy()
end
