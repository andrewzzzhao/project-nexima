-- The stall of the shop on the stage among the stars, and Juno behind it, who looks after it and waves when something goes over the counter.
local Colors = require(game:GetService("ReplicatedStorage").Shared.Data.Colors)
local Effects = require(script.Parent.Effects)
local Faces = require(script.Parent.Faces)
local HeroShowcase = require(script.Parent.HeroShowcase)
local UIKit = require(script.Parent.UIKit)

local ShopStall = {}
ShopStall.__index = ShopStall

local v3 = Vector3.new
local KEEPER = "Juno"
-- What one sees of her: from her hips up, turned a little towards the shelves. The lanterns light her as well, so she needs less
-- from the lamps in front of her. See HeroShowcase
local VIEW = { low = 1.85, high = 7.6, wide = 3.05, above = 0.9, turn = 16, strolls = true, lit = 1.2 }
local WOOD, DARK, VIOLET, CREAM, GOLD = Color3.fromRGB(150, 96, 74), Color3.fromRGB(96, 56, 62), Color3.fromRGB(104, 70, 204), Color3.fromRGB(252, 238, 216), Color3.fromRGB(214, 152, 62)
local FLAME, GLOW = Color3.fromRGB(255, 206, 128), Color3.fromRGB(255, 164, 78) -- the lanterns, and their light
local TOP, FRONT, POST = 2.6, -1.5, 1.86 -- how high the counter is, how far in front of her it stands, and how far beside her the posts are
local STRIPES, STRIPE = 8, 0.62 -- of the awning
local LONG, SIDE = 7, 1.4 -- how long everything is that runs across, and where its middle is: it ends right behind the post beside the shelves
local CROWD = 0.9 -- seconds until she can wave again

local function piece(parent, size, place, color, material, shape)
	local part = Effects.makePart(place, size)
	part.Transparency, part.Color, part.Material = 0, color, material or Enum.Material.SmoothPlastic
	if shape then part.Shape = shape end
	part.Parent = parent
	return part
end

-- A disc that lies, or stands and is seen from the front.
local function disc(parent, position, across, thick, color, stands)
	return piece(parent, v3(thick, across, across), CFrame.new(position) * (stands and CFrame.Angles(0, math.pi / 2, 0) or CFrame.Angles(0, 0, math.pi / 2)), color, nil, Enum.PartType.Cylinder)
end

local function build(at, parent)
	local function on(x, y, z) return CFrame.new(at + v3(x, y, z)) end
	local wood = Enum.Material.Wood
	-- The counter: a board on a cloth with a golden hem
	piece(parent, v3(LONG, 0.2, 1.5), on(SIDE, TOP - 0.1, FRONT), WOOD, wood)
	piece(parent, v3(LONG, 0.09, 0.08), on(SIDE, TOP - 0.24, FRONT - 0.72), GOLD)
	piece(parent, v3(LONG, 2.4, 0.2), on(SIDE, TOP - 1.4, FRONT - 0.6), VIOLET, Enum.Material.Fabric)
	-- Two posts, a beam, and the awning in stripes with a round end each
	for side = -1, 1, 2 do piece(parent, v3(0.2, 9, 0.2), on(side * POST, 4.5, FRONT + 0.3), DARK, wood) end
	piece(parent, v3(LONG, 0.2, 0.2), on(SIDE, 7.86, FRONT + 0.3), DARK, wood)
	for i = 1, STRIPES do
		local x, color = i * STRIPE - POST - 0.4, i % 2 == 0 and CREAM or VIOLET
		piece(parent, v3(STRIPE, 0.08, 1.7), on(x, 7.74, FRONT - 0.1) * CFrame.Angles(math.rad(-26), 0, 0), color, Enum.Material.Fabric)
		disc(parent, at + v3(x, 7.38, FRONT - 0.86), STRIPE, 0.07, color, true)
	end
	-- Two lanterns. Their light is weak, because it falls on her face from close by
	for side = -1, 1, 2 do
		local x, y, z = side * (POST - 0.34), 6.42, FRONT - 0.3
		piece(parent, v3(0.03, 1, 0.03), on(x, y + 0.7, z), DARK)
		local lamp = piece(parent, v3(0.42, 0.42, 0.42), on(x, y, z), Effects.neon(FLAME), Enum.Material.Neon, Enum.PartType.Ball)
		disc(parent, at + v3(x, y + 0.2, z), 0.32, 0.1, GOLD)
		disc(parent, at + v3(x, y - 0.2, z), 0.26, 0.08, GOLD)
		UIKit.new("PointLight", { Color = GLOW, Brightness = 0.3, Range = 4.5 }, lamp)
	end
	-- Coins in piles, a parcel with a ribbon and some crystals
	for i, pile in { { -1.42, 5 }, { -1.08, 3 }, { -1.26, 2, -0.3 } } do
		for n = 1, pile[2] do disc(parent, at + v3(pile[1] + 0.02 * ((n + i) % 3 - 1), TOP + 0.07 * n - 0.035, FRONT - 0.1 + (pile[3] or 0)), 0.32, 0.066, GOLD) end
	end
	local parcel = on(1.2, TOP + 0.24, FRONT) * CFrame.Angles(0, math.rad(-18), 0)
	piece(parent, v3(0.86, 0.48, 0.6), parcel, Color3.fromRGB(214, 170, 122))
	piece(parent, v3(0.12, 0.5, 0.62), parcel, VIOLET)
	piece(parent, v3(0.88, 0.5, 0.1), parcel, VIOLET)
	Effects.prop(parent, "Crystals", at + v3(0.42, TOP, FRONT + 0.1), 0.66, 40)
end

-- area is the part of the menu that shows her, see HeroShowcase. gift: she shows where today's is, instead of waving.
function ShopStall.new(area, gift)
	local view = table.clone(VIEW)
	view.greet = gift and "offer" or "wave"
	local showcase = HeroShowcase.new(area, view)
	build(showcase.stage.position, UIKit.new("Folder", { Name = "Stall" }, showcase.folder))
	showcase:show(KEEPER, true)
	return setmetatable({ showcase = showcase, busy = os.clock() + 1.5 }, ShopStall)
end

-- Something goes over the counter: light jumps off it, and she waves, or hops because she is glad.
function ShopStall:deal(waves)
	local showcase = self.showcase
	Effects.burst(showcase.stage.position + v3(0, TOP + 0.3, FRONT), "sparkle", Colors(showcase.hero.def).color, 14, 0.4)
	if os.clock() < self.busy then return end
	self.busy = os.clock() + CROWD
	showcase.hero:play(waves and "wave" or "hop")
end

function ShopStall:speak(text) Faces.speak(self.showcase.hero.model, text) end

function ShopStall:destroy() self.showcase:destroy() end

return ShopStall
