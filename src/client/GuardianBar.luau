-- Guardians have no plate over their head, but a long bar at the top of the screen: their name, what they are weak to, and a mark
-- where their second phase begins. Their name also stands in the picture when they appear.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Elements = require(Data.Elements)
local Images = require(Data.Images)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local LifeBar = require(script.Parent.LifeBar)
local UIKit = require(script.Parent.UIKit)

local GuardianBar = {}
GuardianBar.__index = GuardianBar

local new, tween, label, image, frame = UIKit.new, UIKit.tween, UIKit.label, UIKit.image, UIKit.frame
local INK, GOLD, WHITE = UIKit.INK, UIKit.GOLD, UIKit.WHITE
local CENTER = Vector2.new(0.5, 0.5)
local MIDDLE = Enum.TextXAlignment.Center
local PLACE, AWAY = UDim2.new(0.5, 0, 0, 12), UDim2.new(0.5, 0, 0, -90)

GuardianBar.LOW = 84 -- how far down the screen it reaches

-- onTap() is called when somebody taps it.
function GuardianBar.new(root, def, onTap)
	local glow = def.look.glow
	local wide = UIKit.onPhone() and 470 or 520
	local self = setmetatable({ def = def, shown = false, room = Vector2.new(wide + 160, GuardianBar.LOW) }, GuardianBar) -- room: what no number covers
	local board = new("TextButton", { Name = "Guardian", AnchorPoint = Vector2.new(0.5, 0), Position = AWAY, Size = UDim2.fromOffset(wide, 72), BackgroundTransparency = 1, Text = "", ZIndex = 3 }, root)
	board.Activated:Connect(onTap)
	self.board = board
	local band = image(board, { Image = Images.band, ImageColor3 = INK, ImageTransparency = 0.15, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0, 16), Size = UDim2.fromOffset(wide * 0.8, 40), ZIndex = 0 })
	self.name = UIKit.outlined(label(band, { Text = def.name, FontFace = UIKit.TITLE, TextSize = 23, TextColor3 = glow:Lerp(WHITE, 0.55), TextXAlignment = MIDDLE, Size = UDim2.fromScale(1, 1) }))
	for side = -1, 1, 2 do
		frame(band, { AnchorPoint = CENTER, Position = UDim2.new(0.5, side * (#def.name * 6.6 + 22), 0.5, 0), Size = UDim2.fromOffset(9, 9), Rotation = 45, BackgroundColor3 = glow })
	end

	self.hp = LifeBar.new(board, UDim2.fromOffset(0, 38), UDim2.new(1, 0, 0, 14), glow:Lerp(UIKit.RED, 0.45))
	self.edge = UIKit.stroke(self.hp.back, GOLD, 2, 0.35)
	if def.phase then -- a diamond on the bar
		local mark = frame(board, { AnchorPoint = CENTER, Position = UDim2.new(def.phase.at, 0, 0, 45), Size = UDim2.fromOffset(13, 13), Rotation = 45, BackgroundColor3 = WHITE, ZIndex = 6 })
		UIKit.stroke(mark, INK, 2)
		self.mark = mark
	end
	local weak = frame(board, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromOffset(-10, 45), Size = UDim2.fromOffset(66, 30), BackgroundTransparency = 1 })
	for i, element in def.weaknesses do
		local color = Elements[element].color
		local disc = frame(weak, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -34 * (#def.weaknesses - i), 0.5, 0), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = INK, BackgroundTransparency = 0.1 })
		UIKit.round(disc)
		UIKit.stroke(disc, color, 1.5, 0.35)
		image(disc, { Image = Images[element], ImageColor3 = color, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(22, 22) })
	end
	self.showEffects = LifeBar.effects(board, UDim2.fromOffset(0, 56), 26)
	return self
end

-- Slides in and out, whenever that changes.
function GuardianBar:show(on)
	if self.shown == on then return end
	self.shown = on
	tween(self.board, on and UIKit.COME or UIKit.GO, { Position = on and PLACE or AWAY }, nil, on and Enum.EasingDirection.Out or Enum.EasingDirection.In)
end

-- Its life has gone past the mark.
function GuardianBar:breakMark()
	if not self.mark then return end
	local mark = self.mark
	self.mark = nil
	tween(mark, 0.4, { Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Rotation = 225 }).Completed:Once(function() mark:Destroy() end)
end

-- Its name in letters as large as the picture allows, for its entrance: it comes down like a stamp, with a line that runs out to
-- both sides below it, and who it is under that.
local WIDEST, LETTER = 1090, 0.68 -- how wide the name can be, and how wide a letter is, as a share of its size
function GuardianBar.introduce(root, text, glow, wait, says)
	task.wait(wait)
	if not root.Parent then return end
	local tall = math.min(130, WIDEST / LETTER / #text)
	local holder = new("CanvasGroup", { Name = "Entrance", BackgroundTransparency = 1, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.76), Size = UDim2.fromOffset(1240, 230), ZIndex = 6 }, root)
	local band = image(holder, { Image = Images.band, ImageColor3 = INK, ImageTransparency = 0.35, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 0.9), ZIndex = 0 })
	local title = UIKit.outlined(label(holder, { Text = string.upper(text), FontFace = UIKit.TITLE, TextSize = tall, TextXAlignment = MIDDLE, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(1, 0.7) }), 5)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, glow) }, title)
	local line = frame(holder, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.71), Size = UDim2.fromOffset(0, 3), BackgroundColor3 = glow })
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }, line)
	local who = UIKit.outlined(label(holder, { Text = says, FontFace = UIKit.BOLD, TextSize = 27, TextColor3 = glow:Lerp(WHITE, 0.65), Visible = false, TextXAlignment = MIDDLE, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.83), Size = UDim2.fromScale(1, 0.2) }))
	local size = new("UIScale", { Scale = 1.7 }, title)
	Audio.play("ui.title")
	band.Size = UDim2.fromScale(0.3, 0.9)
	tween(band, 0.2, { Size = UDim2.fromScale(1, 0.9) })
	tween(size, 0.16, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tween(line, 0.5, { Size = UDim2.fromOffset(1000, 3) }, nil, nil, 0.14)
	task.delay(0.22, function() who.Visible = true end)
	tween(holder, UIKit.GO, { GroupTransparency = 1 }, nil, nil, 1.1).Completed:Once(function() holder:Destroy() end)
	CameraRig.atCut(function() holder:Destroy() end) -- it doesn't belong to the next picture
end

return GuardianBar
