-- What stands and floats far behind a hero on the stage among the stars: dark shapes out of the place where they answer a wish
-- (see WishPlaces), and all of them move a little. They stay beside the hero in the picture, wherever a menu puts the camera.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local DeadMoon = require(script.Parent.DeadMoon)
local Effects = require(script.Parent.Effects)
local Strokes = require(script.Parent.Strokes)
local UIKit = require(script.Parent.UIKit)

local Models = ReplicatedStorage.Shared.Models
local Props, Pieces = Models.Props, Models.Strokes

local StageThings = {}
StageThings.__index = StageThings

local rgb, v3, sin, rad = Color3.fromRGB, Vector3.new, math.sin, math.rad
local turned = CFrame.Angles
local NIGHT = rgb(26, 18, 66)
local FOOT = -1.6 -- what stands behind the floor has its foot so far below it, where nobody sees it
local COMES, FROM = 0.7, 4 -- seconds that everything needs to glide to its place, and how many studs further outside it starts
local random = Random.new()

---- What there is. right, up: studs from the feet of the hero in the picture, high: how long it looks there from end to end, or
---- where its top is if it stands behind the floor (without up), deep: how far behind the hero it really is. move(time) returns how far it is from its place, right and up, and how it is turned

function StageThings:_add(part, right, up, high, deep, move, stretch)
	local size = part.Size * (stretch or Vector3.one)
	size /= up and math.max(size.X, size.Y, size.Z) or size.Y
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow, part.Parent = true, false, false, false, false, self.folder
	table.insert(self.list, { part = part, right = right, up = up, high = high, deep = deep, move = move, size = size })
	return part
end

-- A piece in one flat color, as it looks against the light.
local function flat(piece, color)
	local part = piece:Clone()
	part.TextureID, part.Material, part.Color, part.Transparency = "", Enum.Material.Neon, Effects.neon(color), 0
	part:ClearAllChildren()
	return part
end

function StageThings:_shape(piece, right, up, high, deep, move, stretch) return self:_add(flat(piece, self.dark), right, up, high, deep, move, stretch) end

-- Something that stands behind the floor, and leans a little to and fro if it has a sway, in degrees.
function StageThings:_stand(piece, right, high, turn, stretch, sway)
	local phase = right
	return self:_shape(piece, right, nil, high, 36, function(time) return 0, 0, turned(0, rad(turn), rad((sway or 0) * sin(time * 0.5 + phase))) end, stretch)
end

-- Something that hangs in the air: it rises and sinks, and turns on the spot. lean, spin: in degrees, and degrees a second
function StageThings:_float(part, right, up, high, deep, lean, spin, stretch)
	local phase = right * 1.7 + up
	return self:_add(part, right, up, high, deep, function(time)
		return 0.14 * sin(time * 0.43 + phase), 0.26 * sin(time * 0.7 + phase), turned(0, 0, rad(lean + 4 * sin(time * 0.5 + phase))) * turned(0, rad(spin * time + phase * 50), 0)
	end, stretch)
end

-- Something that goes through the picture all the time, from side to side or from below, and begins anew.
function StageThings:_pass(part, up, high, deep, seconds, late, rises, tumbles)
	return self:_add(part, 0, 0, high, deep, function(time)
		local share = (time / seconds + late) % 1
		local wave = sin(time * 1.1 + late * 20)
		local turn = tumbles and turned(0.5 * sin(time * 1.9 + late * 9), time * 1.3 + late * 7, 0.6 * wave) or turned(0, late * 6 + time * 0.2, 0.08 * wave)
		if rises then return up + 0.35 * wave, -1.5 + 12.5 * share, turn end
		return -9 + 18 * share, up + 0.4 * wave, turn
	end)
end

function StageThings:_glow(part, color, size)
	local gui = UIKit.new("BillboardGui", { Size = UDim2.fromScale(size, size), LightInfluence = 0, Brightness = 1, MaxDistance = 300 }, part)
	UIKit.image(gui, { Image = Images.glow, ImageColor3 = color, ImageTransparency = 0.35, Size = UDim2.fromScale(1, 1) })
end

---- The heroes

local things = {}

-- What burnt down, and stones of it that never came down
function things.Kai(set)
	set:_stand(Props.RuinedArch, -3.7, 4.6, 14)
	set:_stand(Props.SkyTower, 2.5, 7.4, 30, nil, 0.7)
	for _, info in { { -4.6, 6.6, 0.75 }, { -2.7, 7.6, 0.5 }, { 1.7, 7.9, 0.4 }, { 3.6, 6.2, 0.6 }, { -5.4, 5.4, 0.45 } } do
		set:_float(flat(Pieces.Boulder, set.dark), info[1], info[2], info[3], 26, 20, 9)
	end
end

-- Lanterns for wishes, on their way up
function things.Mira(set)
	for i, right in { -4, 2.3, -2, 2.9, -4.8, 1.7, -3 } do
		local lantern = set:_pass(flat(Props.Lantern, set.dark), right, 0.8 + i % 3 * 0.28, 14 + i % 3 * 6, 17 + i % 4 * 2, i * 0.618, true)
		set:_glow(lantern, rgb(255, 186, 104), 4 + i % 3)
	end
end

-- The far north: ice that stands, and floes that drift by before it
function things.Bram(set)
	set:_stand(Pieces.Tower, 2.7, 6.8, 40)
	set:_stand(Pieces.Needles, -4.1, 4.4, 20, v3(1.3, 1, 1.3))
	set:_stand(Pieces.Needles, -2.2, 3.9, 130, v3(1.3, 1, 1.3))
	for i = 1, 5 do
		local floe = flat(Pieces.Boulder, set.dark:Lerp(set.color, 0.16))
		floe.Size *= v3(3.6, 0.7, 2)
		set:_pass(floe, 5.4 + i * 0.6, 1.5 + i % 2 * 0.7, 24 + i, 46 + i * 5, i * 0.618)
	end
end

-- Letters on the wind of a storm
function things.Juno(set)
	set:_float(flat(Props.Cloud, set.dark), -4.2, 7, 3.6, 34, 0, 0)
	set:_float(flat(Props.Cloud, set.dark), 2.6, 7.7, 3, 36, 0, 0)
	for i = 1, 9 do
		set:_pass(flat(Pieces.Letter, set.dark:Lerp(set.color, 0.14 + i % 3 * 0.1)), 1.8 + i * 0.68, 0.55 + i % 3 * 0.16, 10 + i % 4 * 4, 9 + i % 4 * 1.7, i * 0.618, false, true)
	end
end

-- The swords of those whom he has beaten
function things.Sable(set)
	local swords = { "Sable", "Kai", "Astra" }
	for i, info in { { -4.7, 4.6, 4 }, { -3.2, 6, 3.2 }, { 1.9, 6.3, 3 }, { 3, 4.7, 4.2 }, { -2.2, 7.4, 2 } } do
		local sword = flat(Models.Heroes[swords[i % 3 + 1]].Weapon, set.dark)
		local down = i % 3 == 0 and 0 or 180 -- his own points down as it is
		set:_float(sword, info[1], info[2], info[3], 20 + i * 2, down + 9 * (-1) ^ i, 11)
	end
end

-- The festival: a rope with lanterns, and rockets over it
function things.Tolly(set)
	for i = 0, 6 do
		local right = -5.8 + i * 1.6
		if math.abs(right) > 1.2 then set:_glow(set:_float(flat(Props.Lantern, set.dark), right, 7.7 - 0.9 * sin(math.pi * (i % 3.5) / 3.5), 0.95, 16, 0, 14), rgb(255, 168, 84), 3.4) end
	end
	local alive, colors = set.alive, { rgb(226, 90, 70), rgb(222, 140, 62), rgb(210, 90, 140) }
	task.spawn(function()
		local i = 0
		while true do
			task.wait(i == 0 and 0.9 or random:NextNumber(1.5, 2.4))
			if set.alive ~= alive or not set.folder:IsDescendantOf(workspace) then return end
			i += 1
			local right = (i % 2 == 0 and 1 or -1) * random:NextNumber(2.2, 3.6) - 0.5
			local to = set:_where(right, random:NextNumber(5.6, 7.2), 44)
			Effects.star(set:_where(right - 0.6, 1.6, 44), to, colors[i % 3 + 1], 0.5, 0.55)
			task.wait(0.55)
			if set.alive == alive and set.folder:IsDescendantOf(workspace) then Strokes.bloom(to, colors[i % 3 + 1], 7, 1.4) end
		end
	end)
end

-- The banners of her fleet, as gold as where she answers a wish, and a little darker than herself
local CLOTH = rgb(188, 140, 154)
function things.Astra(set)
	for _, info in { { -4.8, 5.2 }, { -2.9, 6.9 }, { 2.4, 7.2 }, { 3.9, 5.6 } } do
		local right, high = info[1], info[2]
		local pole = Effects.makePart(CFrame.new(), v3(0.022, 1, 0.022))
		pole.Transparency, pole.Material, pole.Color = 0, Enum.Material.Neon, Effects.neon(set.dark)
		set:_add(pole, right, nil, high, 36, function() return 0, 0, CFrame.identity end)
		local cloth, skin = Pieces.Banner:Clone(), Pieces.Skins.Banner:Clone()
		skin.Color, skin.EmissiveStrength, skin.Parent = CLOTH, 0.2, cloth
		set:_add(cloth, right, high * 0.78, high * 0.42, 35.6, function(time)
			return 0, 0, turned(rad(5 * sin(time * 1.7 + right) + 3), 0, rad(3.4 * sin(time * 1.1 + right)))
		end)
	end
end

-- The dark world with its ring, and what circles around it
function things.Orion(set)
	set:_add(flat(Models.Heroes.Orion.Weapon, set.dark), -2.8, 6.4, 3.4, 40, function(time) return 0, 0.12 * sin(time * 0.5), turned(0.3, time * 0.16, 0.35) end)
	for i = 1, 3 do
		set:_add(flat(Pieces.Boulder, set.dark), -2.8, 6.4, 0.3 + 0.12 * i, 40, function(time)
			local angle = time * (0.42 - 0.08 * i) + i * 2.1
			return 2.6 * sin(angle), 0.9 * math.cos(angle) + 0.3 * sin(angle), turned(time * 0.3, i, 0)
		end)
	end
end

-- Her moon, and what is left of the house of glass below it
function things.Celeste(set)
	local high, deep = 2.4, 40
	local moon = DeadMoon.new(Vector3.zero, high * select(2, set:_where(0, 0, deep)), set.color, set.folder, true).model
	moon.WorldPivot = CFrame.identity
	table.insert(set.list, { model = moon, right = 2.25, up = 6.3, high = high, deep = deep, move = function(time) return 0, 0.1 * sin(time * 0.5), turned(0.2, time * 0.05, 0.1) end })
	set:_stand(Props.RuinedArch, -4.3, 4.4, -16)
	set:_stand(Props.RuinedArch, 3.2, 3.4, 40)
	for _, info in { { -2.5, 7.4, 0.42 }, { -4.9, 6.9, 0.6 }, { -3.6, 8, 0.32 } } do set:_float(flat(Pieces.Splinter, set.dark), info[1], info[2], info[3], 26, 30, 12) end
end

---- All of them

function StageThings.new(position, parent)
	local self = setmetatable({ position = position, eye = position + v3(0, 3.6, -12.5), list = {} }, StageThings)
	self.folder = UIKit.new("Folder", { Name = "Things" }, parent)
	local moving
	moving = RunService.PreRender:Connect(function()
		if self.folder:IsDescendantOf(workspace) then self:_step() else moving:Disconnect() end
	end)
	return self
end

-- The place that one sees so many studs beside and above the hero's feet, and how much larger something has to be there.
function StageThings:_where(right, up, deep)
	local place, eye = self.position + v3(-right, up, 0), self.eye
	local farther = 1 + deep / (self.position.Z - eye.Z)
	return eye + (place - eye) * farther, farther
end

function StageThings:_step()
	local time = os.clock() - (self.began or 0)
	local out = FROM * (1 - TweenService:GetValue(math.min(1, time / COMES), Enum.EasingStyle.Quart, Enum.EasingDirection.Out))
	for _, thing in self.list do
		local right, up, turn = thing.move(time)
		right += thing.right + math.sign(thing.right) * out
		local place, larger = self:_where(right, (thing.up or thing.high) + up, thing.deep)
		local high = thing.high * larger
		if not thing.up then
			local foot = self.position.Y + FOOT
			high = place.Y - foot
			place = v3(place.X, foot + high / 2, place.Z)
		end
		if thing.model then
			thing.model:PivotTo(CFrame.new(place) * turn)
			continue
		end
		if thing.now ~= high then
			thing.now, thing.part.Size = high, thing.size * math.max(high, 0.01)
		end
		thing.part.CFrame = CFrame.new(place) * turn
	end
end

-- Takes away what there is and brings what belongs to a hero. colors: theirs.
function StageThings:show(id, colors)
	self.folder:ClearAllChildren()
	self.list, self.began, self.alive = {}, os.clock(), {}
	self.dark, self.color = NIGHT:Lerp(colors.deep, colors.deep.G > colors.deep.B and 0.1 or 0.35), colors.color -- too much gold would make wood of it
	if things[id] then things[id](self) end
	self:_step()
end

return StageThings
