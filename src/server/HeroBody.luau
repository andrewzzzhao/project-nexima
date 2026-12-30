-- Players walk around as the first hero in their team. This is the body that Roblox moves for them: nobody sees it, because on
-- every screen the hero goes along with it on their own feet (see client.Walker).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Shared = ReplicatedStorage.Shared
local PlayerData = require(script.Parent.PlayerData)

local HeroBody = {}

local RESPAWN_TIME = 3
local WALK_SPEED = 22

-- When Rojo puts a new part on a model that Studio already has, the weld of that part comes without the head it holds on to
for _, model in Shared.Models.Heroes:GetChildren() do
	for _, part in model:GetChildren() do
		if part.Name == "Fringe" or string.find(part.Name, "^Face") then part.Weld.Part0 = model.Head end
	end
end

local bodies = {}
local function bodyFor(id)
	if not bodies[id] then
		local body = Shared.Models.Heroes[id]:Clone()
		body.Name = "StarterCharacter"
		body.PrimaryPart = body.HumanoidRootPart
		body.HumanoidRootPart.Anchored = false
		body.Weapon:Destroy() -- weapons only come out in battle
		for _, part in body:GetChildren() do
			if part:IsA("BasePart") then part.CanTouch = true end -- off in the battle models, but enemies start a battle by touch
		end
		body.Humanoid.EvaluateStateMachine = true
		body.Humanoid.WalkSpeed = WALK_SPEED
		body.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
		body:SetAttribute("Hero", id)
		bodies[id] = body
	end
	return bodies[id]
end

-- Roblox builds a character from whichever model is called StarterCharacter, so players are built one at a time.
local building = false
local function build(player)
	while building do task.wait() end
	if not player.Parent then return end
	building = true
	local body = bodyFor(PlayerData.get(player).Team[1])
	body.Parent = StarterPlayer
	local ok, problem = pcall(player.LoadCharacterAsync, player)
	body.Parent = nil
	building = false
	if not ok then warn(`Couldn't load the character of {player.Name}: {problem}`) end
end

-- Call after the team changed. A new leader appears where the old one stood.
local waiting = {}
function HeroBody.refresh(player)
	if waiting[player] then return end
	waiting[player] = true
	task.wait(0.4) -- quick changes in the team menu become one
	waiting[player] = nil
	local character = player.Character
	if not character or character:GetAttribute("Hero") == PlayerData.get(player).Team[1] then return end
	local spot = character:GetPivot()
	build(player)
	if player.Character then player.Character:PivotTo(spot) end
end

local function onCharacter(player, character)
	character:WaitForChild("Humanoid").Died:Once(function()
		task.wait(RESPAWN_TIME)
		if player.Parent then build(player) end
	end)
end

local function onLoaded(player)
	player.CanLoadCharacterAppearance = false -- or their avatar's hats would end up on the hero
	player.CharacterAdded:Connect(function(character) onCharacter(player, character) end)
	while player.Presence ~= Enum.PlayerPresence.Connected do
		if not player.Parent then return end
		task.wait(0.1)
	end
	build(player)
end

function HeroBody.init()
	Players.CharacterAutoLoads = false
	PlayerData.loaded:Connect(onLoaded)
end

return HeroBody
