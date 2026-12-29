-- Life on the home island, on this player's screen: the fountain, falling stars, petals, signs, heroes and idling enemies.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Elements = require(ReplicatedStorage.Shared.Data.Elements)
local Enemies = require(ReplicatedStorage.Shared.Data.Enemies)
local Images = require(ReplicatedStorage.Shared.Data.Images)
local Wishes = require(ReplicatedStorage.Shared.Data.Wishes)
local Ambience = require(script.Parent.Ambience)
local Audio = require(script.Parent.Audio)
local Cranes = require(script.Parent.Cranes)
local Effects = require(script.Parent.Effects)
local EnemyActors = require(script.Parent.EnemyActors)
local Fountain = require(script.Parent.Fountain)
local Paving = require(script.Parent.Paving)
local Petals = require(script.Parent.Petals)
local Sight = require(script.Parent.Sight)
local Townsfolk = require(script.Parent.Townsfolk)
local UIKit = require(script.Parent.UIKit)
local Walker = require(script.Parent.Walker)

local World = { awake = true } -- awake is false while a battle or menu hides the island

local STARLIGHT = Color3.fromRGB(190, 225, 255)
local random = Random.new()

-- Colours the fountain's water by the best star rating of a wish. With shine, it also lights up everything around it.
function World.setWater(rarity, seconds, shine)
	Fountain.tint(Wishes.colors[rarity], seconds, shine)
end

-- The light of the world. By day it is as in default.project.json. Battles have darker shadows and a stronger sun, so that
-- figures stand out. Ultimates happen at dusk, and at night there is hardly any light.
local LIGHTS = {
	battle = { Ambient = Color3.fromRGB(142, 130, 180), OutdoorAmbient = Color3.fromRGB(150, 139, 200), Brightness = 2.4 },
	dusk = { Ambient = Color3.fromRGB(108, 98, 158), OutdoorAmbient = Color3.fromRGB(106, 98, 172), Brightness = 1.2 },
	night = { Ambient = Color3.fromRGB(92, 86, 165), OutdoorAmbient = Color3.fromRGB(84, 82, 170), Brightness = 1.3 },
}
local FACED = 0.86 -- of the daylight in a battle, while it shines into the faces of the heroes: white clothes would lose their folds
local AIR = { day = 0.3, battle = 0.34 } -- how dense the air is, so that what is far away looks paler than the figures
local base, dark = "day", nil -- dark: "dusk" or "night" as long as it lasts
local faced, ready, change = false, 0, nil -- change: how the light is changing, and ready: when that is over

local function shine(seconds)
	LIGHTS.day = LIGHTS.day or { Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient, Brightness = Lighting.Brightness }
	local light = table.clone(LIGHTS[dark or base])
	if faced and not dark then light.Brightness *= FACED end
	if change then change:Cancel() end
	change, ready = nil, os.clock() + seconds
	if seconds > 0 then
		change = Effects.tween(Lighting, seconds, light)
	else
		for key, value in light do Lighting[key] = value end
	end
end

function World.setBattle(on)
	base, dark = on and "battle" or "day", nil
	faced = false
	shine(0)
	World.clear(false)
end

-- Whether the sun shines into the heroes' faces now, or on their backs.
function World.face(on)
	if faced == on then return end
	faced = on
	shine(math.max(0, ready - os.clock()))
end


-- Takes the haze out of the air for films that have a sky of their own, or brings it back.
function World.clear(on) Lighting.Atmosphere.Density = on and 0 or AIR[base] end

function World.dusk(on, seconds)
	dark = on and "dusk" or nil
	shine(seconds)
end

function World.isDark() return dark ~= nil end

-- Turns the light down for a wish or a film at night and lets the fountain's water glow by itself, or goes back.
function World.dim(on, seconds)
	dark = on and "night" or nil
	shine(seconds)
	Fountain.glow(on)
end

World.showBody = Walker.show

local function sign(part, height, icon, title, subtitle)
	local gui = UIKit.new("BillboardGui", { Name = title, Size = UDim2.fromOffset(260, 50), AlwaysOnTop = true, MaxDistance = 170, LightInfluence = 0 }, UIKit.above(part, part.Position + Vector3.new(0, height, 0)))
	UIKit.image(gui, { Image = Images[icon], ImageColor3 = UIKit.GOLD, Position = UDim2.fromOffset(8, 5), Size = UDim2.fromOffset(40, 40) })
	for i, info in { { title, UIKit.TITLE, 21, UIKit.WHITE }, { subtitle, UIKit.BOLD, 13, UIKit.GOLD } } do
		local text = UIKit.label(gui, { Text = info[1], FontFace = info[2], TextSize = info[3], TextColor3 = info[4], Position = UDim2.fromOffset(56, i == 1 and 3 or 28), Size = UDim2.new(1, -56, 0, i == 1 and 26 or 16) })
		UIKit.new("UIStroke", { Color = UIKit.INK, Thickness = 2, Transparency = 0.25 }, text)
	end
end

-- A star falls out of the sky into the one above the fountain, and the water answers.
local function fallingStar()
	local from = Fountain.heart + Vector3.new(random:NextNumber(-70, 70), 120, random:NextNumber(-90, -20))
	Effects.star(from, Fountain.heart, STARLIGHT, 0.8, 1.2, Enum.EasingStyle.Linear)
	Audio.at("hub.star", Fountain.heart)
	task.wait(1.2)
	Effects.burst(Fountain.heart, "sparkle", STARLIGHT, 14)
	Effects.burst(Fountain.heart, "star", STARLIGHT, 1, 0.4)
	Fountain.excite(1)
end

local ROUND = { Planter = 4.6, Lamp = 1.8, Tree = 2.6 } -- how wide they are, in studs
local NEIGHBORS = 41 -- studs: lamps that are nearer to one another than this stand side by side
local TOWERS = { -- the tips of the castle's roofs, and how long the pennants there are
	{ Vector3.new(-0.9, 33, -1.1), 13 }, { Vector3.new(12, 17.2, -7.1), 8.5 }, { Vector3.new(6.7, 17.2, 12), 8.5 }, { Vector3.new(-7.2, 17.2, -12), 8.5 }, { Vector3.new(-12.3, 17.2, 6.5), 8.5 },
}
local pennants = {}

-- Lets the island and the sky around it move and glow. Pieces may still arrive from the server later on.
local function enliven(map)
	local function each(folder, handle)
		folder.ChildAdded:Connect(handle)
		for _, piece in folder:GetChildren() do handle(piece) end
	end
	local garlands, tops = UIKit.new("Folder", { Name = "Garlands" }, workspace), {}
	each(map:WaitForChild("Garden"), function(piece)
		if piece.Name == "Crystals" then Ambience.crystals(piece) end
		if piece.Name ~= "StarLamp" then return end
		Ambience.lamp(piece)
		-- Lights hang from one lamp to the next, all around the plaza except where the players arrive
		local top = piece.Position + Vector3.new(0, piece.Size.Y * 0.44, 0)
		for _, other in tops do
			if (other - top).Magnitude < NEIGHBORS and math.min(other.Z, top.Z) < 45 then Ambience.garland(garlands, other, top, 1.7) end
		end
		table.insert(tops, top)
	end)
	each(map:WaitForChild("City"), function(piece)
		if piece.Name ~= "Castle" then return end
		local folder = UIKit.new("Folder", { Name = "Pennants" }, workspace)
		for _, tower in TOWERS do table.insert(pennants, Ambience.pennant(folder, piece.Position + tower[1], tower[2])) end
	end)
	each(map:WaitForChild("Walls"), function(wall) -- whoever runs against something round slides around it
		if not ROUND[wall.Name] then return end
		wall.Shape = Enum.PartType.Cylinder
		wall.Size, wall.CFrame = Vector3.new(wall.Size.Y, ROUND[wall.Name], ROUND[wall.Name]), CFrame.new(wall.Position) * CFrame.Angles(0, 0, math.pi / 2)
	end)
	each(map:WaitForChild("Distance"), function(piece)
		if piece.Name == "Cloud" then
			Ambience.sway(piece, Vector3.new(random:NextNumber(-22, 22), 0, random:NextNumber(-22, 22)), random:NextNumber(40, 60))
		elseif piece.Name == "FloatingIsland" then
			Ambience.sway(piece, Vector3.new(0, random:NextNumber(3, 5), 0), random:NextNumber(8, 12))
		end
	end)
end

-- The action button of the fountain. It is at the point of the rim that is next to the player, so it is there all around. Returns
-- a function that moves it there.
local RIM = 14.8 -- studs from the middle
local function makePrompt(water, onUse)
	local spot = UIKit.new("Attachment", { WorldPosition = Fountain.surface }, water)
	local prompt = UIKit.new("ProximityPrompt", {
		Name = "MakeAWish", ActionText = "Make a wish", Style = Enum.ProximityPromptStyle.Custom,
		MaxActivationDistance = 6, RequiresLineOfSight = false, KeyboardKeyCode = Enum.KeyCode.F, GamepadKeyCode = Enum.KeyCode.ButtonX,
	}, spot)
	prompt.Triggered:Connect(onUse)
	return function(place)
		local way = (place - Fountain.surface) * Vector3.new(1, 0, 1)
		if way.Magnitude > 1 then spot.WorldPosition = Fountain.surface + way.Unit * RIM + Vector3.new(0, 1.6, 0) end
	end
end

-- Brings an enemy the server placed to life. After a win it is gone for this player until the server brings it back.
local encounters = {} -- model -> enemy
local function addEncounter(model)
	model:WaitForChild("Trigger")
	local id, cleared, spot = model:GetAttribute("Enemy"), model:GetAttribute("Cleared"), model:GetPivot()
	local enemy = EnemyActors.create(id, model)
	enemy:place(spot)
	encounters[model] = enemy

	local player = Players.LocalPlayer
	local function isHere() return not player:GetAttribute(cleared) end
	Effects.show(model, isHere())
	local connection = player:GetAttributeChangedSignal(cleared):Connect(function()
		Effects.show(model, isHere(), isHere() and 0.7 or nil)
		if isHere() then Effects.burst(spot.Position + Vector3.new(0, 4, 0), "puff", Elements[Enemies[id].element].deep, 9, 0.8) end
	end)
	model.Destroying:Once(function()
		connection:Disconnect()
		encounters[model] = nil
	end)
end

-- The enemy on the island that is next to a place, if one is so many studs or less away.
function World.nearest(place, reach)
	local found
	for _, enemy in encounters do
		local far = (enemy.spot.Position - place).Magnitude
		if far < reach then found, reach = enemy, far end
	end
	return found
end

-- onWish() is called when the player uses the fountain.
function World.start(onWish)
	local map = workspace:WaitForChild("Map")
	local fountain = map:WaitForChild("Fountain")
	Fountain.start(fountain)
	World.clear(false)
	local movePrompt = makePrompt(fountain.Water, onWish)
	sign(fountain.Water, 25.2, "wish", "Wishing Fountain", "Call heroes from lost worlds")
	sign(map:WaitForChild("City"):WaitForChild("StarGate"), 13, "Sword", "Broken Shore", "Enemies ahead")
	enliven(map)
	Paving.lay(UIKit.new("Folder", { Name = "Paving" }, workspace))
	task.spawn(Sight.start, map)
	Petals.fill(UIKit.new("Folder", { Name = "Petals" }, workspace), Vector3.new(110, 30, 110), 60, function() return World.awake and workspace.CurrentCamera.CFrame.Position + Vector3.new(0, 6, 0) end)
	local motePart, motes = Ambience.motes(CFrame.new(), Vector3.new(90, 16, 90), Color3.fromRGB(255, 232, 190), 16)

	Walker.start(map)
	Townsfolk.start()
	Cranes.start()

	CollectionService:GetInstanceAddedSignal("Encounter"):Connect(addEncounter)
	for _, model in CollectionService:GetTagged("Encounter") do task.spawn(addEncounter, model) end

	RunService.PreRender:Connect(function(delta)
		motes.Enabled = World.awake
		Walker.update(World.awake)
		Townsfolk.update(World.awake)
		if not World.awake then return end
		if Walker.mine then movePrompt(Walker.mine.spot.Position) end
		local now = os.clock()
		Fountain.update(now, delta)
		Cranes.update(now, math.max(delta, 1 / 500))
		for _, fly in pennants do fly(now) end
		motePart.Position = workspace.CurrentCamera.CFrame.Position
		for _, enemy in encounters do enemy:update(now) end
	end)
	task.spawn(function()
		while true do
			task.wait(random:NextNumber(4, 8))
			if World.awake then fallingStar() end
		end
	end)
end

return World
