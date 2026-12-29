-- A round window of stained glass in golden frames: the halo behind Nocturne, and what opens out of Celeste's dead moon.
-- Two circles of pointed arches and one of crystals turn against each other. Everything on them repeats ten times, once
-- for each Grief she can carry.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Effects = require(script.Parent.Effects)
local Pieces = ReplicatedStorage.Shared.Models.Nocturne

local RoseWindow = {}
RoseWindow.__index = RoseWindow

local rgb, v3, rad = Color3.fromRGB, Vector3.new, math.rad
local SIZE = 17 -- how wide the window is that the pieces were made for, in studs
local SPEEDS = { 6, 4, -3, 3.8 } -- degrees a second: crystals, outer arches, inner arches, the star
local GLOW, DARK = 0.75, 0.1 -- how much the glass shines by itself, lit and unlit
local LIT, UNLIT = Color3.new(1, 1, 1), rgb(142, 120, 172)

-- piece, how often it repeats, which circle it turns with, its size, and whether Grief lights it
local PLAN = {
	{ "RoseTip", 10, 1, 1 }, { "RoseRing", 1, 1, 1.6 },
	{ "RosePane", 10, 2, 1, true }, { "RoseRing", 1, 2, 1 },
	{ "RoseLeaf", 10, 3, 1, true }, { "RoseRing", 1, 3, 0.592 },
	{ "RoseStar", 1, 4, 1, true },
}

-- brightness: how strongly the lit glass shines. A soft light fills its middle. star: so does a star of glass, for a window
-- that nobody stands in front of.
function RoseWindow.new(size, brightness, star)
	local self = setmetatable({ parts = {}, places = {}, list = {}, glass = {}, frames = {}, model = Instance.new("Model"), size = 0, strength = brightness or 1.5, lit = 10 }, RoseWindow)
	self.model.Name = "RoseWindow"
	for _, plan in PLAN do
		local name, count, circle, scale, glass = table.unpack(plan)
		for i = 1, count do
			local part = Pieces[name]:Clone()
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
			local info = { part = part, circle = circle, size = part.Size * scale, middle = part.Hinge.Position * -scale, turn = CFrame.Angles(0, 0, rad(i * -36)) }
			part.Hinge:Destroy()
			if circle == 4 and not star then
				self.spare = info -- for drawings, see copy
				continue
			end
			table.insert(self.list, info)
			local skin = part:FindFirstChildOfClass("SurfaceAppearance")
			if glass then
				table.insert(self.glass, { skin = skin, number = i })
			else
				skin.EmissiveStrength = GLOW * self.strength
				table.insert(self.frames, skin)
			end
			part.Parent = self.model
			table.insert(self.parts, part)
			if circle == 4 then self.star = part end
		end
	end
	self.haze = Effects.makePart(CFrame.new(), Vector3.one)
	self.haze.Name = "Glow"
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face, gui.LightInfluence, gui.Brightness = face, 0, 1.2
		gui.SizingMode, gui.CanvasSize = Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(100, 100)
		local light = Instance.new("ImageLabel")
		light.BackgroundTransparency, light.Size, light.Image, light.ImageColor3, light.ImageTransparency = 1, UDim2.fromScale(1, 1), Images.glow, rgb(255, 150, 205), star and 0.6 or 0.15
		light.Parent = gui
		gui.Parent = self.haze
	end
	self.haze.Parent = self.model
	table.insert(self.parts, self.haze)
	self:resize(size)
	return self
end

-- Lights a share of the glass, from 0 to 1, within some seconds.
function RoseWindow:light(share, seconds)
	self.lit = math.round(share * 10)
	for _, info in self.glass do
		local strength = info.number <= self.lit and GLOW * self.strength or DARK
		if info.strength ~= strength then
			info.strength = strength
			Effects.tween(info.skin, seconds or 0.5, { EmissiveStrength = strength, Color = info.number <= self.lit and LIT or UNLIT })
		end
	end
end

-- How strongly the lit glass and its frames shine by themselves.
function RoseWindow:shine(brightness)
	if brightness == self.strength then return end
	self.strength = brightness
	for _, skin in self.frames do Effects.tween(skin, 0.6, { EmissiveStrength = GLOW * brightness }) end
	self:light(self.lit / 10, 0.6)
end

-- Makes its glass and frames see-through, from 0 to 1, for as long as it hangs behind something that one has to read. Within some
-- seconds, or at once with 0.
function RoseWindow:veil(clear, seconds)
	if clear == self.clear then return end
	self.clear = clear
	for _, info in self.list do
		if seconds > 0 then Effects.tween(info.part, seconds, { Transparency = clear }) else info.part.Transparency = clear end
	end
end

function RoseWindow:resize(size)
	if size == self.size then return end
	self.size = size
	local factor = size / SIZE
	for _, info in self.list do
		info.part.Size = info.size * factor
		info.offset = info.turn * CFrame.new(info.middle * factor)
	end
	self.haze.Size = v3(size * 0.62, size * 0.62, 0.05)
end

-- Lets its circles open one after another, from the middle to the outside. t goes from 0 to 1.
function RoseWindow:unfold(t)
	local factor = self.size / SIZE
	local function grown(late) return math.max(0.02, TweenService:GetValue(math.clamp((t - late) / 0.45, 0, 1), Enum.EasingStyle.Back, Enum.EasingDirection.Out)) end
	for _, info in self.list do
		local share = factor * grown((#SPEEDS - info.circle) * 0.18)
		info.part.Size = info.size * share
		info.offset = info.turn * CFrame.new(info.middle * share)
	end
	self.haze.Size = v3(self.size * 0.62, self.size * 0.62, 0.05) * grown(0.2)
end

-- Its front looks along the CFrame. now turns the circles.
function RoseWindow:place(cframe, now)
	self.cframe = cframe
	local circles = {}
	for i, speed in SPEEDS do circles[i] = cframe * CFrame.new(0, 0, (math.min(i, 3) - 2) * -0.012 * self.size) * CFrame.Angles(0, 0, rad(now * speed % 360)) end
	for i, info in self.list do self.places[i] = circles[info.circle] * info.offset end
	self.places[#self.parts] = cframe * CFrame.new(0, 0, 0.03 * self.size)
	if self.model:IsDescendantOf(workspace) then
		workspace:BulkMoveTo(self.parts, self.places, Enum.BulkMoveMode.FireCFrameChanged)
	else
		for i, part in self.parts do part.CFrame = self.places[i] end
	end
end

function RoseWindow:middle() return self.cframe.Position end

-- A point on its edge. turn goes from 0 to 1 around it.
function RoseWindow:rim(turn) return self.cframe * CFrame.Angles(0, 0, turn * math.pi * 2) * v3(0, self.size / 2, 0) end

-- For a drawing: a copy of its glass and its frames that hangs close to the camera, so small that it seems to be where the window
-- is. eye: the camera's place, near: how far from it the copy hangs. Its parts go into a list. A window without a star gets one
-- there that looks like another leaf: it has no light in its middle then, and a dark hole in a shining ring would be an eye.
function RoseWindow:copy(eye, near, parent, copies)
	local share = near / -eye:PointToObjectSpace(self.cframe.Position).Z
	if share < 0 or share > 1 then return end
	local function add(part, size, place)
		local copy = part:Clone()
		copy.Size = size * share
		copy.CFrame = place.Rotation + eye * (eye:PointToObjectSpace(place.Position) * share)
		copy.Parent = parent
		table.insert(copies, copy)
		return copy
	end
	for _, info in self.list do add(info.part, info.part.Size, info.part.CFrame) end
	local star, factor = self.spare, self.size / SIZE
	if star then add(star.part, star.size * factor, self.cframe * CFrame.new(star.middle * factor)).Name = "RoseLeaf" end
end

-- A window that opens to its full size within some seconds, and goes on turning until its parent is destroyed. rings: true if
-- its circles open one after another.
function RoseWindow.open(cframe, size, seconds, brightness, parent, star, rings)
	local window = RoseWindow.new(rings and size or size * 0.12, brightness, star)
	window:light(1, 0)
	window.model.Parent = parent
	local began, done = os.clock(), false
	local function step()
		local passed = os.clock() - began
		local t = math.min(passed / seconds, 1)
		if not rings then
			window:resize(size * (0.12 + 0.88 * TweenService:GetValue(t, Enum.EasingStyle.Back, Enum.EasingDirection.Out)))
		elseif not done then
			window:unfold(t)
			done = t == 1
		end
		window:place(cframe, 20 * TweenService:GetValue(math.min(passed / 10, 1), Enum.EasingStyle.Quart, Enum.EasingDirection.Out))
	end
	step()
	local moving
	moving = RunService.PreRender:Connect(function()
		if window.model:IsDescendantOf(workspace) then step() else moving:Disconnect() end
	end)
	return window
end

return RoseWindow
