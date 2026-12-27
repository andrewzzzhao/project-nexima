-- A round window of stained glass, made of light: the halo behind Nocturne, and what opens out of Celeste's dead moon.
-- Three discs on one axis turn against each other. Everything on them repeats ten times, once for each Grief she can carry.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Effects = require(script.Parent.Effects)

local RoseWindow = {}
RoseWindow.__index = RoseWindow

local rgb = Color3.fromRGB
local PAGE = 1000 -- pixels across a disc
local PALE, LEAD, ROSE = rgb(255, 226, 222), rgb(84, 26, 86), rgb(255, 128, 196)
local GLASS = { rgb(255, 120, 186), rgb(190, 150, 255), rgb(255, 190, 220), rgb(146, 160, 255), rgb(255, 196, 156) }
local SPEEDS = { 5, -3, 6 } -- degrees a second
local OFF = 0.62 -- how see-through glass is that no Grief lights

---- Drawing

-- Puts something on a disc: degrees clockwise from the top, and the distance from the middle (the edge is 1).
local function put(item, gui, angle, distance, width, height)
	local turn = math.rad(angle)
	item.AnchorPoint = Vector2.new(0.5, 0.5)
	item.Position = UDim2.fromScale(0.5 + math.sin(turn) * distance / 2, 0.5 - math.cos(turn) * distance / 2)
	item.Size = UDim2.fromScale(width / 2, height / 2)
	item.Rotation = angle
	item.Parent = gui
	return item
end

local function round(item, share)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(share, 0)
	corner.Parent = item
end

local function line(item, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Thickness = color, thickness
	stroke.Parent = item
end

-- A ring from one distance to another.
local function ring(gui, from, to, color)
	local item = put(Instance.new("Frame"), gui, 0, 0, from * 2, from * 2)
	item.BackgroundTransparency = 1
	round(item, 0.5)
	line(item, color, (to - from) * PAGE / 2)
end

-- A cut crystal, its long point outwards.
local function crystal(gui, angle, distance, width, height, color, name)
	local item = put(Instance.new("ImageLabel"), gui, angle, distance, width * 2, height)
	item.Name, item.BackgroundTransparency = name or "Crystal", 1
	item.Image, item.ImageColor3 = Images.shard, color
	return item
end

-- corner is how round it is, up to 0.5.
local function pane(gui, angle, distance, width, height, color, corner, name)
	local item = put(Instance.new("Frame"), gui, angle, distance, width, height)
	item.Name, item.BackgroundColor3, item.BorderSizePixel = name or "Pane", color, 0
	round(item, corner)
	local shine = Instance.new("UIGradient")
	shine.Color, shine.Rotation = ColorSequence.new(Color3.new(1, 1, 1), rgb(190, 160, 214)), 55
	shine.Parent = item
	return item
end

local function glow(gui, size, color, clear)
	local item = put(Instance.new("ImageLabel"), gui, 0, 0, size, size)
	item.Name, item.BackgroundTransparency, item.Image, item.ImageColor3, item.ImageTransparency = "Glow", 1, Images.glow, color, clear
end

-- Each disc has its own rings, so that none of them hides another one from behind.
local DISCS = {
	-- Two thin rings with small crystals between them, and a glow over everything
	function(gui)
		glow(gui, 2, ROSE, 0.35)
		ring(gui, 0.895, 0.902, ROSE)
		ring(gui, 0.945, 0.957, PALE)
		for i = 1, 10 do crystal(gui, i * 36 + 18, 0.925, 0.06, 0.14, GLASS[i % 5 + 1]) end
	end,
	-- The wide band: two panes and a spike for each Grief
	function(gui)
		ring(gui, 0.53, 0.76, LEAD)
		ring(gui, 0.52, 0.54, PALE)
		ring(gui, 0.75, 0.77, PALE)
		for i = 1, 10 do
			crystal(gui, i * 36, 0.875, 0.13, 0.25, ROSE)
			crystal(gui, i * 36, 0.865, 0.075, 0.17, PALE, "Glass" .. i)
			crystal(gui, i * 36 + 18, 0.81, 0.05, 0.1, PALE)
			pane(gui, i * 36, 0.645, 0.135, 0.135, GLASS[i % 5 + 1], 0.1, "Glass" .. i).Rotation += 45
			pane(gui, i * 36 + 18, 0.645, 0.165, 0.17, GLASS[(i + 2) % 5 + 1], 0.2, "Glass" .. i)
			pane(gui, i * 36 + 18, 0.645, 0.07, 0.07, GLASS[(i + 3) % 5 + 1], 0.1).Rotation += 45
			for _, side in { -1, 1 } do crystal(gui, i * 36 + side * 7.6, 0.645, 0.03, 0.16, PALE) end
		end
	end,
	-- The heart: arches, and a glow with crystals around her head, or a star where nobody stands in front of it
	function(gui, star)
		if star then
			for i = 1, 4 do crystal(gui, i * 90 + 78, 0.095, 0.075, 0.16, GLASS[2], "Glass1") end
			for i = 1, 4 do crystal(gui, i * 90 + 33, 0.132, 0.1, 0.262, PALE, "Glass1") end
		else
			glow(gui, 0.95, rgb(255, 150, 205), 0)
			for i = 1, 10 do crystal(gui, i * 36, 0.205, 0.05, 0.12, PALE) end
		end
		ring(gui, 0.27, 0.48, LEAD)
		ring(gui, 0.26, 0.275, PALE)
		ring(gui, 0.475, 0.49, PALE)
		for i = 1, 20 do pane(gui, i * 18 + 9, 0.385, 0.092, 0.17, GLASS[i % 5 + 1], 0.45) end
	end,
}

---- The window

-- bothSides: whether it can be seen from behind. star: fills the middle, for a window that nobody stands in front of.
function RoseWindow.new(size, brightness, bothSides, star)
	local self = setmetatable({ discs = {}, glass = {}, model = Instance.new("Folder") }, RoseWindow)
	self.model.Name = "RoseWindow"
	for i, draw in DISCS do
		local disc = Effects.makePart(CFrame.new(), Vector3.new(size, size, 0.05))
		disc.Name, disc.Parent = "Disc", self.model
		local front = Instance.new("SurfaceGui")
		front.LightInfluence, front.Brightness = 0, brightness or 1.5
		front.SizingMode, front.CanvasSize = Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(PAGE, PAGE)
		front.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		draw(front, star)
		if bothSides then
			local back = front:Clone()
			back.Face, back.Parent = Enum.NormalId.Back, disc
		end
		front.Parent = disc
		for _, item in disc:GetDescendants() do
			local number = tonumber(string.match(item.Name, "^Glass(%d+)"))
			if number then table.insert(self.glass, { item = item, number = number, key = item:IsA("ImageLabel") and "ImageTransparency" or "BackgroundTransparency" }) end
		end
		self.discs[i] = disc
	end
	return self
end

-- Lights a share of the glass, from 0 to 1, within some seconds.
function RoseWindow:light(share, seconds)
	local lit = math.round(share * 10)
	for _, info in self.glass do
		local clear = info.number <= lit and 0 or OFF
		if info.clear ~= clear then
			info.clear = clear
			Effects.tween(info.item, seconds or 0.5, { [info.key] = clear })
		end
	end
end

-- How strongly the glass shines by itself.
function RoseWindow:shine(brightness)
	for _, disc in self.discs do
		for _, gui in disc:GetChildren() do Effects.tween(gui, 0.6, { Brightness = brightness }) end
	end
end

function RoseWindow:resize(size)
	for _, disc in self.discs do disc.Size = Vector3.new(size, size, 0.05) end
end

-- Its front looks along the CFrame. now turns the discs.
function RoseWindow:place(cframe, now)
	for i, disc in self.discs do disc.CFrame = cframe * CFrame.new(0, 0, (i - 2) * -0.12) * CFrame.Angles(0, 0, math.rad(now * SPEEDS[i] % 360)) end
end

function RoseWindow:middle() return self.discs[2].Position end

-- A point on its edge. turn goes from 0 to 1 around it.
function RoseWindow:rim(turn)
	return self.discs[2].CFrame * CFrame.Angles(0, 0, turn * math.pi * 2) * Vector3.new(0, self.discs[2].Size.Y / 2, 0)
end

-- Copies of it that hang close to the camera, so small that they seem to be where the window is. eye: the camera's place,
-- near: how far from it they hang. The copies go into a list.
function RoseWindow:copy(eye, near, parent, copies)
	for i, disc in self.discs do
		local spot = eye:PointToObjectSpace(disc.Position)
		local share = (near - i * 0.03) / -spot.Z
		if share < 0 or share > 1 then continue end
		local copy = disc:Clone()
		copy.Size = Vector3.new(disc.Size.X * share, disc.Size.Y * share, 0.05)
		copy.CFrame = disc.CFrame.Rotation + eye * (spot * share)
		copy.Parent = parent
		table.insert(copies, copy)
	end
end

-- A window that opens to its full size within some seconds, and goes on turning until its parent is destroyed. It has
-- nothing on its back.
function RoseWindow.open(cframe, size, seconds, brightness, parent, star)
	local window = RoseWindow.new(size * 0.12, brightness, false, star)
	window:light(1, 0)
	window:place(cframe, 0)
	window.model.Parent = parent
	for i, disc in window.discs do
		Effects.tween(disc, seconds, { Size = Vector3.new(size, size, 0.05) }, Enum.EasingStyle.Back)
		Effects.tween(disc, 10, { CFrame = disc.CFrame * CFrame.Angles(0, 0, math.rad(SPEEDS[i] * 20)) }, Enum.EasingStyle.Quart)
	end
	return window
end

return RoseWindow
