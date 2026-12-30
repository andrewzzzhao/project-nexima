local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Characters = require(ReplicatedStorage.Shared.Data.Characters)
local Images = require(ReplicatedStorage.Shared.Data.Images)
local Audio = require(script.Audio)
local BattleController = require(script.BattleController)
local CharacterModels = require(script.CharacterModels)
local Hud = require(script.Hud)
local Menus = require(script.Menus)
local PlayerState = require(script.PlayerState)
local RebirthMenu = require(script.RebirthMenu)
local SaveNotice = require(script.SaveNotice)
local SettingsMenu = require(script.SettingsMenu)
local ShopMenu = require(script.ShopMenu)
local ShowcaseMenu = require(script.ShowcaseMenu)
local Strokes = require(script.Strokes)
local TeamMenu = require(script.TeamMenu)
local TitleScreen = require(script.TitleScreen)
local Visits = require(script.Visits)
local Warmup = require(script.Warmup)
local Wipe = require(script.Wipe)
local WishMenu = require(script.WishMenu)
local World = require(script.World)

local player = Players.LocalPlayer
task.spawn(function() -- Roblox's own script gives steps to the body nobody sees. Heroes have their own, see Walker.
	local steps = script.Parent:WaitForChild("RbxCharacterSounds", 10)
	if steps then steps.Enabled = false end
end)
while workspace.CurrentCamera.ViewportSize.X <= 1 do task.wait() end -- the screens are laid out for its size
local title = TitleScreen.show()

Audio.load()
SaveNotice.start()
Audio.scene("hub", 3)
PlayerState.changed:Connect(function()
	Audio.volumes(PlayerState.data.Settings)
	Audio.prepare(false, PlayerState.data.Team) -- whoever leads them may strike an enemy at any moment
end)
PlayerState.start()
BattleController.start()

---- Who has the screen: the title, the island with its HUD, a menu, or a battle

local walking = require("@rbx/PlayerModule").ControlModule -- Roblox's own movement controls
local loading, fighting = true, false

local function refresh()
	local exploring = not loading and not fighting and not Menus.isOpen()
	Hud.setVisible(exploring)
	World.signs(exploring)
	World.awake = not fighting
	walking.Enabled = exploring
	GuiService.TouchControlsEnabled = exploring
	-- Roblox's own windows, like the chat, lie on top of everything else. Its player list would cover the HUD, so it
	-- stays off. The Esc menu shows the players too.
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, exploring)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end

local function opener(name, build, colors)
	return function()
		if PlayerState.data and not fighting then Menus.open(name, build, colors) end
	end
end
local openWishes = opener("Wishes", WishMenu, function() return Wipe.WATER end)
local openTeam = opener("Team", TeamMenu, function() return Wipe.colors(Characters[PlayerState.data.Team[1]]) end)

local stars = function() return Wipe.STARS end
Hud.start({
	Wish = openWishes, Team = openTeam, Settings = opener("Settings", SettingsMenu),
	Shop = opener("Shop", ShopMenu, stars), Rebirth = opener("Rebirth", RebirthMenu, stars), Showcase = opener("Showcase", ShowcaseMenu, stars),
})
Visits.start(function(view)
	opener("Showcase", function(root) return ShowcaseMenu(root, view) end, stars)()
end)
World.start(openWishes, Hud.covers)
Menus.changed:Connect(refresh)
refresh()

function BattleController.onBusy(busy)
	fighting = busy
	Menus.close()
	refresh()
	pcall(StarterGui.SetCore, StarterGui, "ResetButtonCallback", not busy) -- no resetting halfway through a battle
end

---- Loading. Pictures come first, because an effect whose picture isn't loaded yet is invisible.

local pictures = {}
local function addAll(list)
	for _, value in list do
		if type(value) == "table" then addAll(value) elseif type(value) == "string" and value ~= "" then table.insert(pictures, value) end
	end
end
addAll(Images)
local done = 0
ContentProvider:PreloadAsync(pictures, function()
	done += 1
	title.progress(done / #pictures)
end)
Warmup.pictures(pictures)
if not player.Character then player.CharacterAdded:Wait() end
title.close(function()
	Audio.play("ui.title")
	loading = false
	refresh()
end)
CharacterModels.preload()

-- The first blow of a battle comes without a warning, so every weapon and its light are ready for it
local ready = { Strokes.samples() }
for _, hero in ReplicatedStorage.Shared.Models.Heroes:GetChildren() do table.insert(ready, hero.Weapon) end
local INSIDE = CFrame.new(0, -2.6, 30) -- of the island
Warmup.keep(ready, INSIDE, workspace)
Warmup.beams({ Images.glow, Images.stream, Images.streak }, INSIDE, workspace)
