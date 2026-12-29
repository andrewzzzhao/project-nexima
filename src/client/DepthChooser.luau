-- Lets the player choose how deep into a stage they go. It comes in below the goal on the main screen when they get near
-- the enemies.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Growth = require(Data.Growth)
local Images = require(Data.Images)
local Stages = require(Data.Stages)
local Audio = require(script.Parent.Audio)
local PlayerState = require(script.Parent.PlayerState)
local UIKit = require(script.Parent.UIKit)

local NEAR = 130 -- studs: from the star gate on
local MIDDLE = Enum.TextXAlignment.Center
local OUT = UDim2.fromScale(-1.5, 0) -- out of the picture, to the left

-- How a fight would go: green when it's safe, gold when it's close, red when it's too early. Four heroes can beat enemies
-- a little above their own level, and every hero less makes it harder.
local function rate(level)
	local data, sum = PlayerState.data, 0
	for _, id in data.Team do sum += data.Levels[id] or 1 end
	local missing = level * (1 + 0.15 * (4 - #data.Team)) - 3 - sum / #data.Team
	return missing > 6 and UIKit.RED or missing > 0 and UIKit.GOLD or UIKit.GREEN
end

-- parent: where it goes, from its left edge. spot: the part where the enemies stand.
return function(parent, position, stageId, spot)
	local stage = Stages[stageId]
	local size = UIKit.onPhone() and 60 or 40
	local holder = UIKit.frame(parent, { Name = "Depth", Position = position, Size = UDim2.fromOffset(200 + 2 * size, size), BackgroundTransparency = 1, Visible = false })
	local card = UIKit.frame(holder, { Position = OUT, Size = UDim2.fromScale(1, 1), BackgroundColor3 = UIKit.INK, BackgroundTransparency = 0.25 })
	UIKit.round(card)
	UIKit.stroke(card, UIKit.GOLD, 1.5, 0.4)
	local title = UIKit.outlined(UIKit.label(card, { Name = "Title", Text = "", FontFace = UIKit.BOLD, TextSize = 16, TextXAlignment = MIDDLE, Position = UDim2.new(0, size, 0.5, -18), Size = UDim2.new(1, -2 * size, 0, 19) }), 1)
	local enemies = UIKit.label(card, { Name = "Enemies", Text = "", FontFace = UIKit.BOLD, TextSize = 13, TextXAlignment = MIDDLE, Position = UDim2.new(0, size, 0.5, 1), Size = UDim2.new(1, -2 * size, 0, 16) })

	local prize = UIKit.frame(card, { Name = "First", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 6), Size = UDim2.fromOffset(206, 26), BackgroundColor3 = UIKit.INK, BackgroundTransparency = 0.35 })
	UIKit.round(prize)
	UIKit.image(prize, { Image = Images.Gems, ImageColor3 = UIKit.BLUE, Position = UDim2.fromOffset(11, 4), Size = UDim2.fromOffset(18, 18) })
	local first = UIKit.label(prize, { FontFace = UIKit.BOLD, TextSize = 14, Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -44, 1, 0) })

	local depth, opened = 1, 1
	local buttons, keys = {}, nil
	local function show()
		local info = stage.depths[depth]
		title.Text = `Depth {depth}`
		-- Where a guardian waits, there is a team card to win
		enemies.Text, enemies.TextColor3 = `{info.card and "Guardian" or "Enemies"} level {info.level}`, rate(info.level)
		prize.Visible, first.Text = depth > (PlayerState.data.Depths[stageId] or 0), `+{info.first}{info.card and " and a card" or ""} for the first win`
		prize.Size = UDim2.fromOffset(info.card and 300 or 206, 26)
		for step, button in buttons do
			button.TextTransparency = depth + step >= 1 and depth + step <= opened and 0 or 0.75
		end
	end
	local function move(step)
		local wanted = math.clamp(depth + step, 1, opened)
		if wanted == depth then return end
		Audio.play("click", 1 - 0.08 * step) -- deeper is lower
		depth = wanted
		title.Position += UDim2.fromOffset(step * 14, 0) -- the name slides in from the side that was pressed
		UIKit.tween(title, 0.25, { Position = UDim2.new(0, size, 0.5, -18) })
		show()
		PlayerState.ask("depth", depth, stageId)
	end
	for step = -1, 1, 2 do
		local side = step < 0 and 0 or 1
		local button = UIKit.new("TextButton", { Name = step < 0 and "Shallower" or "Deeper", AnchorPoint = Vector2.new(side, 0), Position = UDim2.fromScale(side, 0), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Text = step < 0 and "‹" or "›", FontFace = UIKit.BOLD, TextSize = 34, TextColor3 = UIKit.GOLD }, card)
		UIKit.pressable(button, function() move(step) end)
		UIKit.keyHint(button, step < 0 and Enum.KeyCode.Q or Enum.KeyCode.E, step < 0 and Enum.KeyCode.ButtonL1 or Enum.KeyCode.ButtonR1, { Position = UDim2.new(side, 0, 0, 0) })
		buttons[step] = button
	end

	local function update()
		local data = PlayerState.data
		if not data then return end
		opened, depth = Growth.opened(data, stageId), Growth.depth(data, stageId)
		show()
	end
	PlayerState.changed:Connect(update)
	update()

	local screen, isNear = holder:FindFirstAncestorOfClass("ScreenGui"), false
	while true do
		local distance = Players.LocalPlayer:DistanceFromCharacter(spot.Position)
		local near = distance > 0 and distance < NEAR and PlayerState.data ~= nil and screen.Enabled
		if near ~= isNear then
			isNear = near
			holder.Visible = true
			UIKit.tween(card, 0.4, { Position = near and UDim2.new() or OUT })
			if near then
				keys = UIKit.keys({ Shallower = { Enum.KeyCode.Q, Enum.KeyCode.ButtonL1 }, Deeper = { Enum.KeyCode.E, Enum.KeyCode.ButtonR1 } }, 1900, function(name)
					move(name == "Deeper" and 1 or -1)
				end)
			else
				keys:Destroy() -- battles and menus use the same ones
			end
		end
		task.wait(0.3)
	end
end
