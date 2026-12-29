local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleService = require(script.BattleService)
local GrowthService = require(script.GrowthService)
local HeroBody = require(script.HeroBody)
local PlayerData = require(script.PlayerData)
local Remotes = require(script.Remotes)
local SaveRules = require(script.SaveRules)
local ShowcaseService = require(script.ShowcaseService)
local TestingGift = require(script.TestingGift)
local WishService = require(script.WishService)
local Characters = require(ReplicatedStorage.Shared.Data.Characters)
local Stages = require(ReplicatedStorage.Shared.Data.Stages)
local EnemyModels = require(ReplicatedStorage.Shared.EnemyModels)

local MAX_TEAM = 4
local RETURN_TIME = 8 -- seconds until a beaten enemy is back
local RETURN_DISTANCE = 18 -- and it waits until the player is this far away
local SAFE_TIME = 4 -- after a battle, so a player isn't pulled straight back in
-- What a player may set: something to switch on or off, or a share from 0 to 1
local SETTINGS = { UltimateAnimations = "boolean", ImpactFrames = "boolean", MusicVolume = "number", SoundVolume = "number" }

BattleService.init()
WishService.init()
GrowthService.init()
ShowcaseService.init()
HeroBody.init()
TestingGift.init()
PlayerData.init()
PlayerData.recovered:Connect(HeroBody.refresh) -- their own save has someone else as the leader

Remotes.onAction("setting", function(player, value, name)
	local data = PlayerData.get(player)
	if not data or type(value) ~= SETTINGS[name] then return end
	if type(value) == "number" and not (value >= 0 and value <= 1) then return end
	data.Settings[name] = value
	PlayerData.changed(player)
end)

Remotes.onAction("team", function(player, value)
	local data = PlayerData.get(player)
	if not data or type(value) ~= "table" or BattleService.isBusy(player) then return end
	local team = {}
	for i = 1, MAX_TEAM do
		local id = value[i]
		if id == nil then break end
		if type(id) ~= "string" or not Characters[id] or not data.Characters[id] or table.find(team, id) then return end
		table.insert(team, id)
	end
	if #team == 0 then return end
	data.Team = team
	PlayerData.changed(player)
	HeroBody.refresh(player)
end)

-- The depth of a stage that the player wants to fight in.
Remotes.onAction("depth", function(player, value, stageId)
	local data = PlayerData.get(player)
	if not data or not stageId or not Stages[stageId] then return end
	data.Chosen[stageId] = SaveRules.choice(data, stageId, value)
	PlayerData.changed(player)
end)

local safeUntil = {}
Players.PlayerRemoving:Connect(function(player) safeUntil[player] = nil end)

-- An enemy in the world. Touching it starts its stage. "spot" is a part in the map that marks where it stands.
-- Everyone shares it, but a win only clears it for the winner: the attribute named here is set on them, and their
-- screen hides the enemy.
local function spawnEncounter(spot, enemyId, stageId)
	local cleared = "Cleared_" .. stageId
	local model = EnemyModels.create(enemyId)
	model.Name = "Encounter_" .. stageId
	model:SetAttribute("Enemy", enemyId)
	model:SetAttribute("Cleared", cleared)
	model:AddTag("Encounter")
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- scripts on the player's side hold on to it
	model:PivotTo(spot.CFrame)

	local trigger = Instance.new("Part")
	trigger.Name = "Trigger"
	trigger.Size = Vector3.new(9, 8, 9)
	trigger.CFrame = spot.CFrame * CFrame.new(0, 4, 0)
	trigger.Transparency = 1
	trigger.Anchored = true
	trigger.CanCollide = false
	trigger.Parent = model
	model.Parent = workspace

	trigger.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if not player or player:GetAttribute(cleared) or BattleService.isBusy(player) then return end
		if os.clock() < (safeUntil[player] or 0) or player.Presence ~= Enum.PlayerPresence.Connected then return end
		BattleService.start(player, stageId, function(won)
			safeUntil[player] = os.clock() + SAFE_TIME
			if not won then return end
			player:SetAttribute(cleared, true)
			task.wait(RETURN_TIME)
			while player.Character and player:DistanceFromCharacter(spot.Position) < RETURN_DISTANCE do task.wait(0.5) end
			player:SetAttribute(cleared, nil)
		end)
	end)
end

spawnEncounter(workspace:WaitForChild("Map"):WaitForChild("EncounterSpot"), "DriftShade", "BrokenShore")
