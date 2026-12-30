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
local Island = require(script.Parent.Island)
local Lanternfolk = require(script.Parent.Lanternfolk)
local Lawn = require(script.Parent.Lawn)
local Paving = require(script.Parent.Paving)
local Petals = require(script.Parent.Petals)
local Pigeons = require(script.Parent.Pigeons)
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
	dawn = { Ambient = Color3.fromRGB(126, 110, 160), OutdoorAmbient = Color3.fromRGB(142, 120, 164), Brightness = 2.2 }, -- when the sun comes up during an ultimate
}
local FACED = 0.86 -- of the daylight in a battle, while it shines into the faces of the heroes: white clothes would lose their folds
local AIR = { day = 0.3, battle = 0.16 } -- how dense the air is, so that what is far away looks paler than the figures
local base, dark = "day", nil -- dark: "dusk" or "night" as long as it lasts
local gloom -- what a guardian leaves of the light in a battle, see World.gloom
local spared = 1 -- how much of the daylight is left for somebody pale, see World.spare
local faced, ready, change = false, 0, nil -- change: how the light is changing, and ready: when that is over

local function shine(seconds)
	LIGHTS.day = LIGHTS.day or { Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient, Brightness = Lighting.Brightness }
	local light = table.clone(LIGHTS[dark or base])
	if faced and not dark then light.Brightness *= FACED * spared end
	if gloom and (not dark or gloom.always) then
		light.Brightness *= gloom.sun
		for _, key in { "Ambient", "OutdoorAmbient" } do light[key] = Color3.new(light[key].R * gloom.color.R, light[key].G * gloom.color.G, light[key].B * gloom.color.B) end
	end
	if change then change:Cancel() end
	change, ready = nil, os.clock() + seconds
	if seconds > 0 then
		change = Effects.tween(Lighting, seconds, light)
	else
		for key, value in light do Lighting[key] = value end
	end
end

function World.setBattle(on)
	base, dark, gloom = on and "battle" or "day", nil, nil
	faced, spared = false, 1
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

-- Only this share of the sun shines into the faces from now on, until the next dusk, night or day: pale hair and white clothes would
-- burn out from close by.
function World.spare(share)
	spared = share
	shine(0)
end

function World.dusk(on, seconds)
	dark, spared = on and "dusk" or nil, 1
	shine(seconds)
end

-- The sun comes up over a dusk. World.dusk(false) ends it, too.
function World.dawn(seconds)
	dark = "dawn"
	shine(seconds)
end

function World.isDark() return dark ~= nil end

-- From the next change of the light on a guardian holds some of it back: color is what is left of the light of the sky, sun the
-- share of the sunlight. In films there is the light of their dusk or night as always, unless always is true. nil: nothing is held back.
function World.gloom(color, sun, always) gloom = color and { color = color, sun = sun, always = always } end

-- Turns the light down for a wish or a film at night and lets the fountain's water glow by itself, or goes back.
function World.dim(on, seconds)
	dark, spared = on and "night" or nil, 1
	shine(seconds)
	Fountain.glow(on)
end

-- In the night of a film only so much of the light that comes from everywhere is left (1: all of it), so that a lamp draws whoever is
-- next to it. The sun keeps its own for their edges, and so does what glows by itself. The next change of the light ends it.
function World.fade(share, seconds)
	if dark ~= "night" then return end
	local light = {}
	for _, key in { "Ambient", "OutdoorAmbient" } do light[key] = Color3.new():Lerp(LIGHTS.night[key], share) end
	if change then change:Cancel() end
	change = seconds > 0 and Effects.tween(Lighting, seconds, light) or nil
	for key, value in change and {} or light do Lighting[key] = value end
end

-- Everything gets darker, the sky and what glows as well, by so many stops: one of them leaves half of the light. within: how soon,
-- and lasts: after so many seconds it gets light again by itself, in half a second or what back says, so nobody can forget it.
-- Whoever calls this again before that takes over from the last one.
local eclipse = 0
function World.eclipse(stops, within, lasts, back)
	eclipse += 1
	local mine = eclipse
	Effects.tween(Lighting, within, { ExposureCompensation = -stops })
	task.delay(lasts, function()
		if eclipse == mine then Effects.tween(Lighting, back or 0.5, { ExposureCompensation = 0 }) end
	end)
end

World.showBody = Walker.show

---- Signs above places

local boards = {}
local readable, covers = false, nil

-- What a place is, on a dark plate above it, so that one can read it in front of any sky.
local function sign(part, height, icon, title, subtitle)
	local small = UIKit.onPhone()
	local high, picture = small and 50 or 62, small and 34 or 46
	local gui = UIKit.new("BillboardGui", { Name = title, Size = UDim2.fromOffset(small and 280 or 350, high), AlwaysOnTop = true, MaxDistance = 170, LightInfluence = 0 }, UIKit.above(part, part.Position + Vector3.new(0, height, 0)))
	local plate = UIKit.frame(gui, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, high), BackgroundColor3 = UIKit.INK, BackgroundTransparency = 0.4 })
	UIKit.round(plate, 14)
	UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 16) }, plate)
	UIKit.image(plate, { Image = Images[icon], ImageColor3 = UIKit.GOLD, Position = UDim2.fromOffset(0, (high - picture) / 2), Size = UDim2.fromOffset(picture, picture) })
	for i, info in { { title, UIKit.TITLE, small and 20 or 26, UIKit.WHITE }, { subtitle, UIKit.BOLD, small and 15 or 17, UIKit.GOLD } } do
		UIKit.outlined(UIKit.label(plate, {
			Text = info[1], FontFace = info[2], TextSize = info[3], TextColor3 = info[4], AutomaticSize = Enum.AutomaticSize.X,
			Position = UDim2.fromOffset(picture + 10, i == 1 and (small and 4 or 5) or (small and 27 or 35)), Size = UDim2.fromOffset(0, i == 1 and (small and 24 or 30) or 20),
		}))
	end
	local usual = {} -- how clear each of its pieces is
	for _, piece in gui:GetDescendants() do
		local name = piece == plate and "BackgroundTransparency" or piece:IsA("TextLabel") and "TextTransparency" or piece:IsA("ImageLabel") and "ImageTransparency" or piece:IsA("UIStroke") and "Transparency"
		if name then usual[piece] = { [name] = piece[name] } end
	end
	table.insert(boards, { plate = plate, spot = gui.Parent, usual = usual, on = true })
end

-- on: whether the player walks around there. In front of a menu or a film the signs would only be in the way.
function World.signs(on) readable = on end

-- They also go while something of the main screen lies over them.
local function updateSigns()
	local camera = workspace.CurrentCamera
	for _, board in boards do
		local point, half = camera:WorldToViewportPoint(board.spot.WorldPosition), board.plate.AbsoluteSize / 2
		if not board.on then half += Vector2.new(8, 8) end
		local on = readable and not (covers and covers(Vector2.new(point.X, point.Y) - half, Vector2.new(point.X, point.Y) + half))
		if on ~= board.on then
			board.on = on
			for piece, usual in board.usual do
				local name, clear = next(usual)
				Effects.tween(piece, 0.2, { [name] = on and clear or 1 })
			end
		end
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
local TOWERS = { -- the tips of the castle's roofs, and how long the pennants there are
	{ Vector3.new(-0.9, 33, -1.1), 13 }, { Vector3.new(12, 17.2, -7.1), 8.5 }, { Vector3.new(6.7, 17.2, 12), 8.5 }, { Vector3.new(-7.2, 17.2, -12), 8.5 }, { Vector3.new(-12.3, 17.2, 6.5), 8.5 },
}
local pennants = {}

-- Whether this device should be spared: a phone, or graphics that are set to one of the four lowest levels.
local function isSimple()
	if UIKit.onPhone() then return true end
	local known, level = pcall(function() return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value end)
	return known and level >= 1 and level <= 4 -- 0 is automatic
end

-- Lets the island and the sky around it move and glow. Pieces may still arrive from the server later on.
local function enliven(map)
	local function each(folder, handle)
		folder.ChildAdded:Connect(handle)
		for _, piece in folder:GetChildren() do handle(piece) end
	end
	local cloths = UIKit.new("Folder", { Name = "Pennants" }, workspace)
	Island.arrange(map, UIKit.new("Folder", { Name = "Garlands" }, workspace), cloths)
	each(map:WaitForChild("Garden"), function(piece)
		if piece.Name == "Crystals" then Ambience.crystals(piece) end
	end)
	each(map:WaitForChild("City"), function(piece)
		if piece.Name ~= "Castle" then return end
		for _, tower in TOWERS do table.insert(pennants, Ambience.pennant(cloths, piece.Position + tower[1], tower[2])) end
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

-- onWish() is called when the player uses the fountain. covered(from, to): whether something of the main screen lies in that part
-- of the picture.
function World.start(onWish, covered)
	covers = covered
	local map = workspace:WaitForChild("Map")
	local fountain = map:WaitForChild("Fountain")
	Fountain.start(fountain)
	World.clear(false)
	local movePrompt = makePrompt(fountain.Water, onWish)
	sign(fountain.Water, 25.2, "wish", "Wishing Fountain", "Call heroes from lost worlds")
	sign(map:WaitForChild("City"):WaitForChild("StarGate"), 13, "Sword", "Broken Shore", "Enemies ahead")
	enliven(map)
	local simple, ground = isSimple(), UIKit.new("Folder", { Name = "Paving" }, workspace)
	Paving.lay(map, ground, simple)
	Lawn.lay(map, ground, simple)
	task.spawn(Sight.start, map)
	local petals = UIKit.new("Folder", { Name = "Petals" }, workspace)
	Petals.fill(petals, Vector3.new(110, 30, 110), simple and 30 or 60, function() return World.awake and workspace.CurrentCamera.CFrame.Position + Vector3.new(0, 6, 0) end, true)
	local sweep = Petals.strew(petals, simple and 14 or 40, function()
		if Walker.mine then return Walker.mine.spot.Position, Walker.mine.velocity end
	end)
	local motePart, motes = Ambience.motes(CFrame.new(), Vector3.new(90, 16, 90), Color3.fromRGB(255, 232, 190), 16)

	Walker.start(map)
	Townsfolk.start()
	Cranes.start(simple)
	local small = UIKit.new("Folder", { Name = "Folk" }, workspace.Pennants)
	Lanternfolk.start(small, simple)
	Pigeons.start(small, simple)

	CollectionService:GetInstanceAddedSignal("Encounter"):Connect(addEncounter)
	for _, model in CollectionService:GetTagged("Encounter") do task.spawn(addEncounter, model) end

	RunService.PreRender:Connect(function(delta)
		local now, dt = os.clock(), math.clamp(delta, 1 / 500, 0.1)
		motes.Enabled = World.awake
		Walker.update(World.awake)
		Townsfolk.update(World.awake, dt)
		updateSigns()
		if not World.awake then return end
		if Walker.mine then movePrompt(Walker.mine.spot.Position) end
		Fountain.update(now, delta)
		Cranes.update(now, dt)
		Lanternfolk.update(now, dt, Townsfolk.spots)
		Pigeons.update(now, dt)
		sweep(now, dt)
		Paving.update(now)
		Island.update(now)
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
