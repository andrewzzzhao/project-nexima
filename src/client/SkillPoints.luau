-- The skill points of the team: a row of diamonds over the move buttons, or low in the corner as long as there are none. A new one
-- flies to its place from the hero who has earned it, and a skill that is used gets one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Audio = require(script.Parent.Audio)
local UIKit = require(script.Parent.UIKit)

local SkillPoints = {}
SkillPoints.__index = SkillPoints

local new, tween, image, frame = UIKit.new, UIKit.tween, UIKit.image, UIKit.frame
local INK, GOLD, WHITE = UIKit.INK, UIKit.GOLD, UIKit.WHITE
local CENTER, MIDDLE = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)

local MOST, SIZE = 5, 21 -- how many there are at most, and how large one is, in pixels
local ORANGE = Color3.fromRGB(240, 164, 62)
local SHADE = Color3.fromRGB(22, 16, 50) -- of the soft strip behind them
local LOW = 164 -- how much lower the row is while there are no buttons
local SPENT, FLIGHT = 0.13, 0.42 -- seconds that one flies into the button (the move itself begins right after that), and to its place
local BEFORE = Vector2.new(-330, -40) -- where a new one comes from if nobody has earned it
local SEEN = 0.4 -- seconds that one sees it in its place, before the row may go

local function square(size) return UDim2.fromOffset(size, size) end

-- parent: a frame that fills the root (see UIKit.screen)
function SkillPoints.new(parent)
	local self = setmetatable({ parent = parent, gems = {}, count = 0, busy = 0 }, SkillPoints) -- busy: until when a new one is on its way
	self.row = frame(parent, { Name = "Points", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -30, 1, -200), Size = UDim2.fromOffset(312, 34), BackgroundTransparency = 1 })
	self.strip = frame(self.row, { Position = UDim2.fromOffset(0, LOW), Size = UDim2.fromScale(1, 1), BackgroundColor3 = SHADE })
	UIKit.round(self.strip)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.22, 0.4), NumberSequenceKeypoint.new(1, 0.3) }) }, self.strip)
	UIKit.outlined(UIKit.label(self.strip, { Position = UDim2.fromOffset(20, 0), Size = UDim2.new(0, 104, 1, 0), Text = "Skill points", TextSize = 14, FontFace = UIKit.BOLD, TextXAlignment = Enum.TextXAlignment.Right }))
	for i = 1, MOST do
		local place = frame(self.strip, { AnchorPoint = CENTER, Position = UDim2.new(1, -28 - (MOST - i) * 33, 0.5, 0), Size = square(SIZE), BackgroundTransparency = 1 })
		local socket = frame(place, { Size = UDim2.fromScale(1, 1), Rotation = 45, BackgroundColor3 = INK, BackgroundTransparency = 0.25 })
		UIKit.round(socket, 4)
		UIKit.stroke(socket, INK, 3)
		local rim = frame(place, { Size = UDim2.fromScale(1, 1), Rotation = 45, BackgroundTransparency = 1 })
		UIKit.round(rim, 4)
		UIKit.stroke(rim, GOLD, 1, 0.35)
		local gem = frame(place, { AnchorPoint = CENTER, Position = MIDDLE, Size = UDim2.fromScale(1, 1), Rotation = 45, BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 2 })
		UIKit.round(gem, 4)
		new("UIGradient", { Rotation = 45, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.4, GOLD), ColorSequenceKeypoint.new(1, ORANGE) }) }, gem)
		self.gems[i] = { place = place, gem = gem, scale = new("UIScale", {}, gem) }
	end
	return self
end

-- on: there are buttons, and the row is above them.
function SkillPoints:lift(on)
	if self.lifted == on then return end
	self.lifted = on
	tween(self.strip, UIKit.COME, { Position = UDim2.fromOffset(0, on and 0 or LOW) })
end

-- The middle of something on the screen, in layout units
function SkillPoints:_middle(thing)
	local scale = self.parent.AbsoluteSize.X / self.parent.Parent.Size.X.Offset
	return (thing.AbsolutePosition + thing.AbsoluteSize / 2 - self.parent.AbsolutePosition) / scale
end

-- One flies in a bow from a place to a thing, with a tail of light. arrived() is called when it is there.
function SkillPoints:_fly(from, thing, seconds, arrived)
	local gem = frame(self.parent, { AnchorPoint = CENTER, Size = square(SIZE), Rotation = 45, BackgroundColor3 = GOLD, ZIndex = 8 })
	UIKit.round(gem, 4)
	UIKit.stroke(gem, WHITE, 1.5)
	local tail = image(self.parent, { Image = Images.streak, ImageColor3 = GOLD, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = CENTER, Size = UDim2.new(), ZIndex = 7 })
	task.spawn(function()
		local began, last = os.clock(), from
		while gem:IsDescendantOf(game) do
			local t = math.min(1, (os.clock() - began) / seconds)
			local to = self:_middle(thing)
			local rise = TweenService:GetValue(t, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			local at = Vector2.new(from.X + (to.X - from.X) * t * t * (3 - 2 * t), from.Y + (to.Y - from.Y) * rise)
			local way = at - last
			last = at
			gem.Position, gem.Rotation = UDim2.fromOffset(at.X, at.Y), 45 + 360 * t
			local long = math.min(130, way.Magnitude * 4)
			local behind = way.Magnitude > 0 and at - way.Unit * long / 2 or at
			tail.Position, tail.Rotation = UDim2.fromOffset(behind.X, behind.Y), math.deg(math.atan2(way.Y, way.X))
			tail.Size = UDim2.fromOffset(long, SIZE * 0.9)
			if t >= 1 then break end
			RunService.PreRender:Wait()
		end
		gem:Destroy()
		tail:Destroy()
		arrived()
	end)
end

function SkillPoints:_show(i, full, seconds)
	tween(self.gems[i].gem, seconds or 0.2, { BackgroundTransparency = full and 0 or 1 })
end

-- One of them flies into the button of the skill that is used.
function SkillPoints:spend(button)
	if self.count == 0 then return end
	self:_fly(self:_middle(self.gems[self.count].place), button, SPENT, function() end)
	self:_show(self.count, false, 0.05)
	self.count -= 1 -- the server will say so in a moment
end

-- how: the chosen move would "spend" the last one or "earn" one more, and that one blinks. Nil: none does.
function SkillPoints:blink(how)
	if self.blinking then self.blinking:Cancel() end
	self.blinking, self.how = nil, how
	for i in self.gems do
		if i ~= self.coming then self:_show(i, i <= self.count) end
	end
	local changing = self.gems[how == "spend" and self.count or how == "earn" and self.count + 1 or 0]
	if changing then self.blinking = UIKit.pulse(changing.gem, 0.45, { BackgroundTransparency = how == "spend" and 0.75 or 0.45 }) end
end

-- count: how many the team has. giver: the picture of the hero who may have earned one, wait: seconds until one can see it
function SkillPoints:set(count, giver, wait)
	local won = self.told and count > self.count
	self.count, self.told = count, true
	if won then self.coming = count end
	self:blink(self.how)
	if not won then return end
	self.busy = os.clock() + (wait or 0) + FLIGHT + SEEN
	task.delay(wait or 0, function() -- now the row is where it stays
		local spot = self.gems[count]
		if not spot.place:IsDescendantOf(game) then return end
		local from = giver and self:_middle(giver) or self:_middle(spot.place) + BEFORE
		self:_fly(from, spot.place, FLIGHT, function()
			if self.coming == count then self.coming = nil end
			spot.gem.BackgroundTransparency = 0
			self:blink(self.how)
			spot.scale.Scale = 2
			tween(spot.scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
			for _, light in { { Images.ring, 20, 58 }, { Images.sparkle, 40, 92 } } do
				local flash = image(spot.place, { Image = light[1], ImageColor3 = GOLD:Lerp(WHITE, 0.4), AnchorPoint = CENTER, Position = MIDDLE, Size = square(light[2]), ZIndex = 3 })
				tween(flash, 0.32, { Size = square(light[3]), ImageTransparency = 1 }, Enum.EasingStyle.Quad).Completed:Once(function() flash:Destroy() end)
			end
			Audio.play("ui.count", 1.1)
		end)
	end)
end

return SkillPoints
