--[[
Loads, keeps and saves each player's data.

Saves carry a lock that names the server using them, so two servers can't overwrite each other when someone
rejoins quickly. If a save can't be loaded, the player gets temporary data that is never written back,
so a Roblox outage can't wipe anyone's progress.
]]
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Remotes = require(script.Parent.Remotes)

local loadedEvent = Instance.new("BindableEvent")
local PlayerData = { loaded = loadedEvent.Event } -- fires with the player once their data is ready

-- Studio tests use their own store, so they never touch real players' saves.
local STORE_NAME = RunService:IsStudio() and "PlayerData_v1_Studio" or "PlayerData_v1"
local STUDIO_GEMS = 3000 -- so wishes can be tried in Studio without playing 5 battles for each one
local AUTOSAVE_TIME = 180
local LOCK_TIME = 600 -- a lock this old belongs to a server that crashed
local LOCK_ATTEMPTS, LOCK_WAIT = 6, 5

local TEMPLATE = {
	Coins = 0,
	Gems = 0,
	Multiplier = 1,
	Inventory = {}, -- item id -> amount
	Rebirths = 0,
	Characters = { Kai = 1, Mira = 1 }, -- character id -> copies owned
	Team = { "Kai", "Mira" },
	Wishes = { Total = 0, Since5 = 0, Since4 = 0 },
	LimitedWishes = { Total = 0, Since5 = 0, Since4 = 0, Promised = false }, -- see Data.Wishes
	Settings = { UltimateAnimations = true, ImpactFrames = true },
}

local SERVER_ID = HttpService:GenerateGUID(false)
local profiles = {}

local function copy(value)
	if type(value) ~= "table" then return value end
	local result = {}
	for key, item in value do result[key] = copy(item) end
	return result
end

-- Adds anything a save from an older version is missing.
local function fillIn(data, template)
	for key, default in template do
		if data[key] == nil then
			data[key] = copy(default)
		elseif type(default) == "table" and type(data[key]) == "table" and #default == 0 and next(default) ~= nil then
			fillIn(data[key], default)
		end
	end
	return data
end

local function newData()
	local data = copy(TEMPLATE)
	if RunService:IsStudio() then data.Gems = STUDIO_GEMS end
	return data
end

---- Talking to the data store

local store
local function getStore()
	store = store or DataStoreService:GetDataStore(STORE_NAME)
	return store
end

local function keyFor(userId) return "User_" .. userId end

-- Runs a data store request, trying again with longer waits if it fails.
local function request(attempts, call)
	local message
	for attempt = 1, attempts do
		local ok, result = pcall(call)
		if ok then return true, result end
		message = result
		if string.find(message, "^403") then break end -- not allowed (Studio without API access), so retrying won't help
		if attempt < attempts then task.wait(2 ^ attempt) end
	end
	return false, message
end

-- Takes the lock and returns the saved data. Returns nil and "locked" while another server holds it, or nil and an error.
local function claim(userId)
	local locked
	local ok, result = request(4, function()
		return getStore():UpdateAsync(keyFor(userId), function(old, info)
			local metadata = info and info:GetMetadata() or {}
			locked = metadata.server ~= nil and metadata.server ~= SERVER_ID and os.time() - (metadata.time or 0) < LOCK_TIME
			if locked then return nil end -- leaves the save as it is
			return old or newData(), { userId }, { server = SERVER_ID, time = os.time() }
		end)
	end)
	if not ok then return nil, result end
	if locked then return nil, "locked" end
	return result
end

-- Writes the data back. release gives up the lock, for when the player leaves.
local function write(profile, release)
	if not profile.canSave then return end
	while profile.writing do task.wait() end -- one write at a time, so an old one can't land last
	if profile.released then return end
	profile.writing = true
	profile.released = release
	local data, lost = copy(profile.data), false
	local ok, message = request(release and 5 or 3, function()
		return getStore():UpdateAsync(keyFor(profile.userId), function(_, info)
			local metadata = info and info:GetMetadata() or {}
			lost = metadata.server ~= SERVER_ID
			if lost then return nil end
			return data, { profile.userId }, release and {} or { server = SERVER_ID, time = os.time() }
		end)
	end)
	profile.writing = false
	if not ok then
		warn(`Couldn't save {profile.userId}: {message}`)
	elseif lost then
		profile.canSave = false
		warn(`Another server took over the save of {profile.userId}`)
	end
end

---- Using the data

local function send(player, profile)
	Remotes.UpdateClientUI:FireClient(player, profile.data, profile.canSave)
end

-- The player's data, or nil while it is still loading. Call changed() after editing it.
function PlayerData.get(player)
	local profile = profiles[player]
	return profile and profile.data
end

function PlayerData.changed(player)
	local profile = profiles[player]
	if profile then send(player, profile) end
end

-- Saves straight away, for things nobody should lose. Doesn't make the caller wait.
function PlayerData.save(player)
	local profile = profiles[player]
	if profile then task.spawn(write, profile, false) end
end

local function load(player)
	local data, problem
	for _ = 1, LOCK_ATTEMPTS do
		data, problem = claim(player.UserId)
		if problem ~= "locked" or not player.Parent then break end
		task.wait(LOCK_WAIT)
	end
	local profile = { userId = player.UserId, canSave = data ~= nil, data = fillIn(data or newData(), TEMPLATE) }
	if not data then
		warn(`Progress for {player.UserId} won't be saved this session: {problem}`)
	end
	if not player.Parent then -- left while loading
		write(profile, true)
		return
	end
	profiles[player] = profile
	send(player, profile)
	loadedEvent:Fire(player)

	task.wait(math.random() * AUTOSAVE_TIME) -- spreads saves out when many players join together
	while profiles[player] == profile do
		write(profile, false)
		task.wait(AUTOSAVE_TIME)
	end
end

function PlayerData.init()
	Players.PlayerAdded:Connect(load)
	for _, player in Players:GetPlayers() do task.spawn(load, player) end

	Players.PlayerRemoving:Connect(function(player)
		local profile = profiles[player]
		profiles[player] = nil
		if profile then write(profile, true) end
	end)

	-- The server gets 30 seconds to shut down, so everyone is saved at once.
	game:BindToClose(function()
		local waiting = 0
		for player, profile in profiles do
			profiles[player] = nil
			waiting += 1
			task.spawn(function()
				write(profile, true)
				waiting -= 1
			end)
		end
		local started = os.clock()
		while waiting > 0 and os.clock() - started < 25 do task.wait() end
	end)
end

return PlayerData
