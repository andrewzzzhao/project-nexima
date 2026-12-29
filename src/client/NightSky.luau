-- A night with stars all around the island, for a film: it comes down from above, and the dawn takes it away from the horizon up.
local Lighting = game:GetService("Lighting")

local Images = require(game:GetService("ReplicatedStorage").Shared.Data.Images)
local Client = script.Parent
local Effects = require(Client.Effects)
local UIKit = require(Client.UIKit)
local World = require(Client.World)

local NightSky = {}
NightSky.__index = NightSky

local rgb, v3 = Color3.fromRGB, Vector3.new
local TOP, HORIZON = rgb(13, 10, 42), rgb(34, 26, 88)
local GLOW = rgb(255, 196, 190) -- the edge of the night when it comes and goes
local SIDES, FAR = 12, 300 -- how many walls it has, and how many studs they are away
local LOW, HIGH = -220, 420 -- where they end
local WIDE = 2 * FAR * math.tan(math.pi / SIDES)
local PICTURE = Vector2.new(1024, 576) -- pixels of the stars, which go around twice
local SEAM = 3 -- walls: so far to the right and to the left of the castle it begins anew, where no camera looks
local DEEP, BAND = 0.72, 0.22 -- shares of a wall's height: where the edge of the night starts, and in how much of it the night gets clear
local STILL = ColorSequence.new({ ColorSequenceKeypoint.new(0, TOP), ColorSequenceKeypoint.new(0.42, TOP), ColorSequenceKeypoint.new(0.68, HORIZON), ColorSequenceKeypoint.new(1, TOP) })
-- With so little other light, whatever shines is the lamp of the whole island
local DARK = { Ambient = rgb(58, 52, 118), OutdoorAmbient = rgb(52, 48, 116), Brightness = 0.35 }

local random = Random.new()

local function point(at, value) return NumberSequenceKeypoint.new(at, value) end

-- Hangs it up, still clear. The haze is gone at once, so do this while nobody sees it.
function NightSky.new()
	local self = setmetatable({ folder = UIKit.new("Folder", { Name = "NightSky" }, workspace), walls = {}, lids = {} }, NightSky)
	World.clear(true)
	local middle = v3(0, (HIGH + LOW) / 2, 0)
	for i = 0, SIDES - 1 do
		local out = CFrame.Angles(0, -2 * math.pi * i / SIDES, 0).LookVector
		local wall, sheet = Effects.wall(CFrame.lookAt(middle + out * FAR, middle), WIDE + 0.3, HIGH - LOW, TOP, HORIZON, true)
		local gui = sheet.Parent
		gui.CanvasSize = Vector2.new(400, 400 * (HIGH - LOW) / WIDE)
		local part = PICTURE.X * 2 / SIDES
		local sky = UIKit.image(gui, {
			Image = Images.galaxy, ImageRectOffset = Vector2.new((i + SEAM) % (SIDES / 2) * part, 0), ImageRectSize = Vector2.new(part, PICTURE.Y),
			ScaleType = Enum.ScaleType.Stretch, Size = UDim2.fromScale(1, 0.66), ImageTransparency = 1, ZIndex = 2,
		})
		UIKit.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ point(0, 0), point(0.7, 0.2), point(1, 1) }) }, sky)
		local stars = { [sky] = 0.35 } -- picture -> how clear it is in the night
		for _ = 1, 7 do
			local size = random:NextNumber(5, 15)
			local star = UIKit.image(gui, {
				Image = Images.sparkle, ImageTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(random:NextNumber(0.05, 0.95), random:NextNumber(0.1, 0.62)), Size = UDim2.fromOffset(size, size), ZIndex = 3,
			})
			stars[star] = random:NextNumber(0, 0.4)
		end
		wall.Transparency, wall.Parent = 1, self.folder
		table.insert(self.walls, { part = wall, gradient = sheet.UIGradient, stars = stars })
	end
	for i, height in { HIGH, LOW + 1 } do -- nothing of the day can be seen above and below it
		local lid = Effects.wall(CFrame.lookAt(v3(0, height, 0), Vector3.zero, Vector3.zAxis), FAR * 2.1, FAR * 2.1, TOP, TOP, true)
		lid.SurfaceGui:Destroy()
		lid.Transparency, lid.Parent = 1, self.folder
		self.lids[i] = lid
	end
	self:_draw(1)
	return self
end

-- light: from 0, night, to 1, day.
function NightSky:_draw(light)
	local edge = DEEP * (1 - light) ^ 1.3 -- how far down the night reaches
	local clear, dark = math.min(0.999, edge + BAND), math.max(0.001, edge)
	local colors = ColorSequence.new({
		ColorSequenceKeypoint.new(0, TOP:Lerp(GLOW, 0.5 * light)), ColorSequenceKeypoint.new(dark, HORIZON:Lerp(GLOW, 0.35 + 0.4 * light)),
		ColorSequenceKeypoint.new(clear, GLOW), ColorSequenceKeypoint.new(1, GLOW),
	})
	local hides = NumberSequence.new({ point(0, math.max(0, 2.4 * light - 1.4)), point(dark, math.max(0.05, 2 * light - 1)), point(clear, 1), point(1, 1) })
	for _, wall in self.walls do wall.gradient.Color, wall.gradient.Transparency = colors, hides end
end

-- Night falls within some seconds, over the sky and the island. Returns at once.
function NightSky:fall(seconds)
	local day = { Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient, Brightness = Lighting.Brightness }
	World.dim(true, 0)
	for key, value in day do Lighting[key] = value end
	Effects.tween(Lighting, seconds, DARK, Enum.EasingStyle.Sine)
	for i, lid in self.lids do Effects.tween(lid, seconds * 0.5, { Transparency = 0 }, nil, nil, (i - 1) * seconds * 0.5) end
	for _, wall in self.walls do
		for star, clear in wall.stars do Effects.tween(star, seconds * 0.6, { ImageTransparency = clear }, nil, nil, seconds * 0.4) end
	end
	task.spawn(function()
		Effects.animate(seconds, function(t) self:_draw(1 - t) end)
		for _, wall in self.walls do -- the edge of the night has passed below the horizon
			wall.gradient.Color, wall.gradient.Transparency = STILL, NumberSequence.new(0)
			wall.part.Transparency = 0
		end
	end)
end

-- The night goes from the horizon up, behind an edge of warm light, and it is day on the island again. Returns at once.
function NightSky:dawn(seconds)
	World.dim(false, seconds)
	World.clear(false)
	local air = Lighting.Atmosphere
	local density = air.Density
	air.Density = 0
	Effects.tween(air, seconds, { Density = density }, Enum.EasingStyle.Sine)
	for _, lid in self.lids do Effects.tween(lid, seconds * 0.8, { Transparency = 1 }) end
	for _, wall in self.walls do
		wall.part.Transparency = 1 -- the picture on it hides it
		for star in wall.stars do Effects.tween(star, seconds * 0.6, { ImageTransparency = 1 }) end
	end
	task.spawn(Effects.animate, seconds, function(t) self:_draw(t) end)
end

-- It is day again.
function NightSky:destroy()
	World.clear(false)
	self.folder:Destroy()
end

return NightSky
