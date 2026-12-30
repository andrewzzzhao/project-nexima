-- The plates over the enemies: what each of them is weak to and what is wrong with them, over their name and their health. They stand
-- side by side and never touch. Whoever is further back has a smaller and fainter one, and where the enemies stand close together in the
-- picture, only their health is left.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Elements = require(Data.Elements)
local Images = require(Data.Images)
local LifeBar = require(script.Parent.LifeBar)
local UIKit = require(script.Parent.UIKit)

local Plates = {}
Plates.__index = Plates

local new, tween, frame = UIKit.new, UIKit.tween, UIKit.frame
local INK, GOLD, WHITE, RED = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.RED
local CENTER = Vector2.new(0.5, 0.5)

local WIDE, LEAST = 158, 60 -- pixels, how wide one is at most and at least
local NAMED = 116 -- from here on there is room for the name
local TALL, SHORT, ICONS = 70, 50, 28 -- how high it is with the name and without it, and its row of icons
local ROOM = 7.2 -- studs. The enemies stand 8 apart
local GAP = 8 -- pixels between two of them
local BACK, FAINT = 0.8, 0.32 -- the size of those furthest back, and how much clearer they are
local STRAYS = 2.6 -- somebody who is so many studs away from their place has none: it would lie over somebody else
local POP = 0.14 -- seconds in which one comes

-- corner: how large the part of the screen is at the upper right that belongs to buttons
function Plates.new(root, scene, corner) return setmetatable({ root = root, scene = scene, corner = corner, list = {} }, Plates) end

-- onPressed is called when somebody taps on it.
function Plates:add(id, def, onPressed)
	local board = frame(self.root, { Name = "Bar_" .. id, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(WIDE, TALL), BackgroundTransparency = 1, Visible = false })
	local icons = frame(board, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, ICONS), Size = UDim2.new(1, 0, 0, ICONS), BackgroundTransparency = 1 })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, icons)
	local signs, faint = {}, {} -- faint: what gets clearer, and how clear each of them usually is
	for _, element in def.weaknesses do
		local spot = frame(icons, { Size = UDim2.fromOffset(ICONS, ICONS), BackgroundTransparency = 1 })
		local disc = frame(spot, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.1 })
		UIKit.round(disc)
		local edge = UIKit.stroke(disc, Elements[element].color, 1.5, 0.35)
		local sign = UIKit.image(disc, { Image = Images[element], ImageColor3 = Elements[element].color, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.76, 0.76) })
		signs[element] = { size = new("UIScale", {}, disc), edge = edge }
		table.insert(faint, { disc, "BackgroundTransparency", 0.1 })
		table.insert(faint, { sign, "ImageTransparency", 0 })
	end
	local back = frame(board, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, TALL - ICONS - 4), BackgroundColor3 = Color3.fromRGB(38, 22, 74), BackgroundTransparency = 0.22 })
	UIKit.round(back, 9)
	local name = UIKit.label(back, { Position = UDim2.fromOffset(0, 2), Size = UDim2.new(1, 0, 0, 20), Text = def.name, TextSize = 16, FontFace = UIKit.BOLD, TextXAlignment = Enum.TextXAlignment.Center })
	local hp = LifeBar.new(back, UDim2.new(0, 6, 1, -15), UDim2.new(1, -12, 0, 10), RED)
	UIKit.stroke(hp.back, INK, 1.5, 0.1)
	for _, item in { { back, "BackgroundTransparency", 0.22 }, { name, "TextTransparency", 0 }, { hp.back, "BackgroundTransparency", 0.25 }, { hp.fill, "BackgroundTransparency", 0 } } do table.insert(faint, item) end

	local tap = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, board)
	tap.Activated:Connect(onPressed)
	local plate = {
		id = id, holder = board, board = board, back = back, hp = hp, name = name, edge = UIKit.stroke(back, GOLD, 2, 1), signs = signs, faint = faint,
		scale = new("UIScale", {}, board), pack = new("UIScale", {}, icons), load = 0, -- how much room its icons need
		place = self.scene:headPosition(id), size = Vector2.new(WIDE, TALL), at = Vector2.zero, seen = false, named = true, dim = 0, wide = WIDE,
	}
	local showEffects = LifeBar.effects(icons, UDim2.new(), ICONS)
	function plate.showEffects(statuses)
		showEffects(statuses)
		plate.load = 0
		for _, item in icons:GetChildren() do
			if item:IsA("GuiObject") and item.Visible then plate.load += item.Size.X.Offset + 4 end
		end
	end
	table.insert(self.list, plate)
	return plate
end

-- Gold for whoever the player aims at
function Plates.aim(plate, on)
	plate.main = on
	plate.edge.Transparency = on and 0 or 1
	plate.name.TextColor3 = on and GOLD or WHITE
end

-- What they are weak to has hit them: its sign flares up.
function Plates.strike(plate, element)
	local sign = plate.signs[element]
	if not sign then return end
	sign.size.Scale, sign.edge.Color, sign.edge.Transparency = 1.9, WHITE, 0
	tween(sign.size, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	tween(sign.edge, 0.6, { Color = Elements[element].color, Transparency = 0.35 }, Enum.EasingStyle.Quad)
end

local function dim(plate, amount)
	if plate.dim == amount then return end
	plate.dim = amount
	for _, item in plate.faint do item[1][item[2]] = item[3] + (1 - item[3]) * amount end
end

-- The first height from y upwards where a plate covers none of the placed ones.
local function clear(plate, y, placed)
	local i = 1
	while i <= #placed do
		local other = placed[i]
		local room = (plate.size + other.size) / 2
		if math.abs(plate.spot.X - other.at.X) < room.X and math.abs(y - other.at.Y) < room.Y - 0.5 then
			y, i = other.at.Y - room.Y, 1 -- right above it, where another one may be in the way
		else
			i += 1
		end
	end
	return y
end

-- Those that would still cover each other move up at once until they stand apart. When there is room again they sink back slowly, but
-- never through another one. The first ones in the list keep their place.
local function spread(list, cut)
	local placed = {}
	for _, plate in list do
		if not plate.seen then continue end
		local y = clear(plate, plate.spot.Y, placed)
		if plate.lift and not cut then
			local last = plate.spot.Y - plate.lift
			local sinking = last + (y - last) * 0.3
			if sinking < y and clear(plate, sinking, placed) == sinking then y = sinking end
		end
		plate.lift, plate.at = plate.spot.Y - y, Vector2.new(plate.spot.X, y)
		plate.holder.Position = UDim2.fromOffset(plate.at.X, y)
		table.insert(placed, plate)
	end
end

-- Side by side: two that are too close to each other make room, each of them half of it. The last one keeps clear of the corner, on the
-- shorter way: down, where it soon lies on their head, or to the left.
local function part(row, corner)
	local function step(i, share) -- share: how much of the room is made by the left one
		local a, b = row[i - 1], row[i]
		if math.abs(a.spot.Y - b.spot.Y) > (a.size.Y + b.size.Y) / 2 then return end
		local missing = math.max(0, (a.size.X + b.size.X) / 2 + GAP - (b.spot.X - a.spot.X))
		a.spot -= Vector2.new(missing * share, 0)
		b.spot += Vector2.new(missing * (1 - share), 0)
	end
	for _ = 1, 4 do
		for i = 2, #row do step(i, 0.5) end
	end
	local last = row[#row]
	if not last then return end
	local left, down = last.spot.X + last.size.X / 2 - corner.X, corner.Y - (last.spot.Y - last.size.Y)
	if left > 0 and down > 0 then last.spot += left < 2 * down and Vector2.new(-left, 0) or Vector2.new(0, down) end
	for i = #row, 2, -1 do step(i, 1) end
end

-- Call it in every frame. cut: the camera has jumped to another view. shown(id): whether one may see it now, head: a box that they
-- keep clear of, or nil. struck: somebody is being hit, and the camera may be so close that nothing is left over their head
function Plates:update(camera, scale, cut, shown, head, struck)
	local row, nearest, screen = {}, math.huge, camera.ViewportSize / scale
	for _, plate in self.list do
		local unit = self.scene.units[plate.id]
		local away = unit.spot.Position - unit.home.Position -- it goes where they go
		local point = camera:WorldToViewportPoint(plate.place + away + self.scene:slump(unit))
		local seen = point.Z > 0 and shown(plate.id) and not (plate.gone or unit.hidden or unit.unseen or self.scene.unlabeled) and (struck or away.Magnitude < STRAYS)
		if seen and not plate.seen then plate.came = os.clock() end
		-- It gets its place one picture before one sees it: whatever comes and moves in the same picture is drawn where it was
		plate.holder.Visible = seen and plate.seen
		plate.seen = seen
		if not seen then continue end
		plate.spot, plate.far = Vector2.new(point.X, point.Y) / scale, point.Z
		plate.stud = screen.Y / (2 * math.max(1, point.Z) * math.tan(math.rad(camera.FieldOfView / 2)))
		nearest = math.min(nearest, point.Z)
		table.insert(row, plate)
	end
	table.sort(row, function(a, b) return a.spot.X < b.spot.X end)

	for i, plate in row do
		local room = math.huge
		if i > 1 then room = plate.spot.X - row[i - 1].spot.X end
		if i < #row then room = math.min(room, row[i + 1].spot.X - plate.spot.X) end
		local small = math.clamp(nearest / plate.far, BACK, 1)
		plate.wide = math.clamp(math.min(ROOM * plate.stud, (room - GAP) / small), LEAST, WIDE)
		plate.named = plate.wide > (plate.named and NAMED - 4 or NAMED)
		local tall = plate.named and TALL or SHORT
		plate.size = Vector2.new(plate.wide, tall) * small
		plate.holder.Size = UDim2.fromOffset(plate.wide, tall)
		plate.back.Size = UDim2.new(1, 0, 0, tall - ICONS - 4)
		plate.pack.Scale = math.clamp((plate.wide + GAP) / math.max(1, plate.load), 0.6, 1)
		plate.name.Visible = plate.named
		plate.scale.Scale = small * (0.8 + 0.2 * math.min(1, (os.clock() - plate.came) / POP))
		dim(plate, (small < 0.96 and not plate.main) and FAINT or 0)
		-- In a close shot it hangs beside whoever is hit, if there is no room left above their head
		local missing = plate.size.Y + 10 - plate.spot.Y
		if struck and missing > 0 and missing < 320 then
			local reach = (plate.size.X / 2 + 2.6 * plate.stud) * math.min(1, missing / 50) * (plate.spot.X < screen.X / 2 and -1 or 1)
			local half = plate.size.X / 2 + 10
			plate.spot = Vector2.new(math.clamp(plate.spot.X + reach, half, screen.X - half), plate.spot.Y + missing)
		end
	end
	part(row, Vector2.new(screen.X - self.corner.X, self.corner.Y))
	for _, plate in head and row or {} do -- none of them lies on the head of the hero whose turn it is, and so none on their face
		if math.abs(plate.spot.Y - plate.size.Y / 2 - head.at.Y) >= (plate.size.Y + head.size.Y) / 2 then continue end
		local far = plate.spot.X - head.at.X
		local missing = (plate.size.X + head.size.X) / 2 - math.abs(far)
		if missing > 0 then plate.spot += Vector2.new(far < 0 and -missing or missing, 0) end
	end
	table.sort(self.list, function(a, b) return (a.spot or a.at).Y > (b.spot or b.at).Y end) -- tall enemies make room for small ones
	spread(self.list, cut)
end

return Plates
