-- What burns, snows, crackles or shines around something that is full of an element: the ultimates that wait to be used. Small pictures
-- come out from behind it, one after the other and each of them in its own time, so that nothing flickers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local UIKit = require(script.Parent.UIKit)

local WHITE = UIKit.WHITE
local CELL = 256 -- pixels of one picture in a film

-- For each element: picture, cells (if it is a film: how many there are in a row), color (how white it is, or nil for the colours that it
-- has itself), count, seconds (that one lives), size (at first, and at the end), from and to (how far from the middle it begins and ends),
-- arc (the degrees around the middle where they come from: 0 is right, 90 is up), rise (how far it floats up), turn (degrees)
local KINDS = {
	Fire = { picture = Images.flames, cells = 4, count = 8, seconds = 0.9, size = { 0.62, 1 }, from = 0.4, to = 0.56, arc = { -20, 200 }, rise = 0.2, turn = 24, clear = 0.05 },
	Ice = { picture = Images.Ice, color = 0.75, count = 11, seconds = 2.4, size = { 0.38, 0.22 }, from = 0.46, to = 0.95, arc = { 0, 360 }, rise = -0.16, turn = 150, clear = 0 },
	Lightning = { picture = Images.bolt, cells = 2, color = 0.65, count = 5, seconds = 0.75, size = { 0.7, 0.85 }, from = 0.56, to = 0.66, arc = { 0, 360 }, rise = 0, turn = 0, clear = 0, still = true },
	Light = { picture = Images.sparkle, color = 0.55, count = 8, seconds = 1.7, size = { 0.3, 0.62 }, from = 0.5, to = 0.86, arc = { 0, 360 }, rise = 0.12, turn = 60, clear = 0 },
	Void = { picture = Images.smoke, cells = 4, color = 0.15, count = 7, seconds = 1.6, size = { 0.6, 1.05 }, from = 0.4, to = 0.62, arc = { 0, 360 }, rise = 0.16, turn = 70, clear = 0.1 },
}

-- A number between 0 and 1 that looks like chance and is always the same for the same i and k
local function chance(i, k) return math.sin(i * 127.1 + k * 311.7) * 43758.5453 % 1 end

-- parent: a square frame, in whose middle the thing is. Returns a function that ends it.
return function(parent, element, color, zindex)
	local kind = KINDS[element]
	local wide = parent.Size.X.Offset
	local pictures = {}
	for i = 1, kind.count do
		pictures[i] = UIKit.image(parent, {
			Name = "Blaze", Image = kind.picture, ImageColor3 = kind.color and color:Lerp(WHITE, kind.color) or WHITE, ImageTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
			ImageRectSize = kind.cells and Vector2.new(CELL, CELL) or Vector2.zero, ZIndex = zindex,
		})
	end
	local began, connection = os.clock(), nil
	local function move()
		if not pictures[1].Parent then connection:Disconnect() return end -- the whole screen is gone
		for i, picture in pictures do
			local time = (os.clock() - began) / kind.seconds + i / kind.count
			local turn, x = math.floor(time), time % 1
			picture.Visible = time >= 1 -- they begin one after the other
			if time < 1 then continue end
			local angle = math.rad(kind.arc[1] + (kind.arc[2] - kind.arc[1]) * ((i * 0.618 + chance(i, turn) * 0.35) % 1))
			local far = kind.from + (kind.to - kind.from) * x
			local size = (kind.size[1] + (kind.size[2] - kind.size[1]) * x) * (0.8 + 0.4 * chance(turn, i))
			picture.Position = UDim2.fromScale(0.5 + math.cos(angle) * far, 0.5 - math.sin(angle) * far - kind.rise * x)
			picture.Size = UDim2.fromOffset(size * wide, size * wide)
			picture.Rotation = kind.still and 90 - math.deg(angle) or kind.turn * (chance(i, turn + 7) * 2 - 1) * (kind.cells and 1 or x)
			picture.ImageTransparency = 1 - (1 - kind.clear) * math.min(1, x * 5, (1 - x) * 3)
			if kind.cells then
				local cell = kind.still and turn % kind.cells ^ 2 or math.min(kind.cells ^ 2 - 1, math.floor(x * kind.cells ^ 2))
				picture.ImageRectOffset = Vector2.new(cell % kind.cells, cell // kind.cells) * CELL
			end
		end
	end
	connection = RunService.PreRender:Connect(move)
	return function()
		connection:Disconnect()
		for _, picture in pictures do picture:Destroy() end
	end
end
