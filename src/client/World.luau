-- Life on the home island, on this player's screen: moving water, falling stars, petals, signs and idling enemies.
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
local CharacterModels = require(script.Parent.CharacterModels)
local Effects = require(script.Parent.Effects)
local EnemyActors = require(script.Parent.EnemyActors)
local UIKit = require(script.Parent.UIKit)

local World = { awake = true } -- awake is false while a battle or menu hides the island

local STARLIGHT = Color3.fromRGB(190, 225, 255)
local random = Random.new()
local fountain

-- Colours the fountain's water by the best star rating of a wish. With shine, it also lights up everything around it.
function World.setWater(rarity, seconds, shine)
	local color = Wishes.colors[rarity]
	Effects.tween(fountain.Water, seconds, { Color = color })
	Effects.tween(fountain.Glow.PointLight, seconds, { Color = color, Brightness = shine and 2.5 or 0.5, Range = shine and 45 or 16 })
end

-- The light of the world. By day it is as in default.project.json. Battles have darker shadows and a stronger sun, so that
-- figures stand out. Ultimates happen at dusk, and at night there is hardly any light.
local LIGHTS = {
	battle = { Ambient = Color3.fromRGB(142, 130, 180), OutdoorAmbient = Color3.fromRGB(150, 139, 200), Brightness = 2.4 },
	dusk = { Ambient = Color3.fromRGB(108, 98, 158), OutdoorAmbient = Color3.fromRGB(106, 98, 172), Brightness = 1.2 },
	night = { Ambient = Color3.fromRGB(92, 86, 165), OutdoorAmbient = Color3.fromRGB(84, 82, 170), Brightness = 0.5 },
}
local base, dark = "day", nil -- dark: "dusk" or "night" as long as it lasts
local water -- what the fountain's water is like by day

local function shine(seconds)
	LIGHTS.day = LIGHTS.day or { Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient, Brightness = Lighting.Brightness }
	local light = LIGHTS[dark or base]
	if seconds > 0 then
		Effects.tween(Lighting, seconds, light)
	else
		for key, value in light do Lighting[key] = value end
	end
end

function World.setBattle(on)
	base = on and "battle" or "day"
	shine(0)
end

function World.dusk(on, seconds)
	dark = on and "dusk" or nil
	shine(seconds)
end

-- Turns the light down for a wish or a film at night and lets the fountain's water glow by itself, or goes back. The
-- glowing water is solid: the engine sorts see-through things by distance and could draw it over a splash that stands in it.
function World.dim(on, seconds)
	water = water or { Material = fountain.Water.Material, Transparency = fountain.Water.Transparency }
	dark = on and "night" or nil
	shine(seconds)
	fountain.Water.Material, fountain.Water.Transparency = on and Enum.Material.Neon or water.Material, on and 0 or water.Transparency
end

-- Hides or shows the player's own body, for views where it would stand in the way.
function World.showBody(visible)
	local character = Players.LocalPlayer.Character
	if character then Effects.show(character, visible) end
end

local function sign(part, height, icon, title, subtitle)
	local gui = UIKit.new("BillboardGui", { Name = title, Size = UDim2.fromOffset(260, 50), StudsOffsetWorldSpace = Vector3.new(0, height, 0), AlwaysOnTop = true, MaxDistance = 170, LightInfluence = 0 }, part)
	UIKit.image(gui, { Image = Images[icon], ImageColor3 = UIKit.GOLD, Position = UDim2.fromOffset(8, 5), Size = UDim2.fromOffset(40, 40) })
	for i, info in { { title, UIKit.TITLE, 21, UIKit.WHITE }, { subtitle, UIKit.BOLD, 13, UIKit.GOLD } } do
		local text = UIKit.label(gui, { Text = info[1], FontFace = info[2], TextSize = info[3], TextColor3 = info[4], Position = UDim2.fromOffset(56, i == 1 and 3 or 28), Size = UDim2.new(1, -56, 0, i == 1 and 26 or 16) })
		UIKit.new("UIStroke", { Color = UIKit.INK, Thickness = 2, Transparency = 0.25 }, text)
	end
end

-- A star falls out of the sky into the fountain.
local function fallingStar()
	local top = fountain.Star.Position + Vector3.new(0, 6, 0)
	local from = top + Vector3.new(random:NextNumber(-70, 70), 120, random:NextNumber(-90, -20))
	Effects.star(from, top, STARLIGHT, 0.8, 1.2, Enum.EasingStyle.Linear)
	task.wait(1.2)
	Effects.burst(top, "sparkle", STARLIGHT, 16)
	Effects.burst(top, "star", STARLIGHT, 1, 0.45)
end

-- Lets the island and the sky around it move and glow. Pieces may still arrive from the server later on.
local function enliven(map)
	local function each(folder, handle)
		folder.ChildAdded:Connect(handle)
		for _, piece in folder:GetChildren() do handle(piece) end
	end
	each(map:WaitForChild("Garden"), function(piece)
		if piece.Name == "StarLamp" then Ambience.lamp(piece) elseif piece.Name == "Crystals" then Ambience.crystals(piece) end
	end)
	each(map:WaitForChild("Distance"), function(piece)
		if piece.Name == "Cloud" then
			Ambience.sway(piece, Vector3.new(random:NextNumber(-22, 22), 0, random:NextNumber(-22, 22)), random:NextNumber(40, 60))
		elseif piece.Name == "FloatingIsland" then
			Ambience.sway(piece, Vector3.new(0, random:NextNumber(3, 5), 0), random:NextNumber(8, 12))
		end
	end)
	Ambience.glow(fountain.Star, Vector3.new(0, 5.5, 0), 18, STARLIGHT, 0.45)
end

-- The action button next to the fountain.
local function makePrompt(onUse)
	local prompt = UIKit.new("ProximityPrompt", {
		Name = "MakeAWish", ActionText = "Make a wish", Style = Enum.ProximityPromptStyle.Custom,
		MaxActivationDistance = 25, RequiresLineOfSight = false, KeyboardKeyCode = Enum.KeyCode.F, GamepadKeyCode = Enum.KeyCode.ButtonX,
	}, UIKit.new("Attachment", { WorldPosition = fountain.Water.Position + Vector3.new(0, 2, 0) }, fountain.Water))
	prompt.Triggered:Connect(onUse)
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

-- onWish() is called when the player uses the fountain.
function World.start(onWish)
	local map = workspace:WaitForChild("Map")
	fountain = map:WaitForChild("Fountain")
	fountain:WaitForChild("Water")
	fountain:WaitForChild("Glow"):WaitForChild("PointLight")
	makePrompt(onWish)
	sign(fountain:WaitForChild("Star"), 17, "wish", "Wishing Fountain", "Call heroes from lost worlds")
	sign(map:WaitForChild("City"):WaitForChild("StarGate"), 13, "Sword", "Broken Shore", "Enemies ahead")

	local ripples = {}
	for i = 1, 2 do
		local ripple = fountain:WaitForChild("Ripple" .. i)
		ripples[ripple] = { rest = ripple.CFrame, speed = i == 1 and 0.05 or -0.08 }
	end
	enliven(map)
	local petalPart, petals = Ambience.petals(CFrame.new(), Vector3.new(120, 1, 120), 14)
	local motePart, motes = Ambience.motes(CFrame.new(), Vector3.new(90, 16, 90), Color3.fromRGB(255, 232, 190), 16)

	-- Every player's hero blinks, and their cloth and hair swing
	local alive = setmetatable({}, { __mode = "k" }) -- the first one can be there already and still be announced
	local function onCharacter(character)
		if not character or alive[character] then return end
		alive[character] = true
		character:WaitForChild("Humanoid")
		task.wait(0.3) -- until everything inside its parts has arrived too
		if character.Parent then CharacterModels.enliven(character) end
	end
	local function onPlayer(player)
		player.CharacterAdded:Connect(onCharacter)
		task.spawn(onCharacter, player.Character)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do onPlayer(player) end

	CollectionService:GetInstanceAddedSignal("Encounter"):Connect(addEncounter)
	for _, model in CollectionService:GetTagged("Encounter") do task.spawn(addEncounter, model) end

	RunService.PreRender:Connect(function()
		petals.Enabled, motes.Enabled = World.awake, World.awake
		if not World.awake then return end
		local now = os.clock()
		for ripple, info in ripples do ripple.CFrame = info.rest * CFrame.Angles(now * info.speed, 0, 0) end
		local eye = workspace.CurrentCamera.CFrame.Position
		petalPart.Position, motePart.Position = eye + Vector3.new(0, 24, 0), eye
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
