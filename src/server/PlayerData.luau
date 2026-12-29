--[[
Loads, keeps and saves each player's data.

Saves carry a lock that names the server using them, so two servers can't overwrite each other when someone
rejoins quickly. If a save can't be loaded, the player gets temporary data that is never written back,
so a Roblox outage can't wipe anyone's progress. The server keeps trying, and gives them their own as soon as it can.
]]
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Leaderstats = require(script.Parent.Leaderstats)
local Remotes = require(script.Parent.Remotes)
local SaveRules = require(script.Parent.SaveRules)

local loadedEvent, recoveredEvent = Instance.new("BindableEvent"), Instance.new("BindableEvent")
local PlayerData = {
	loaded = loadedEvent.Event, -- fires with the player once their data is ready
	recovered = recoveredEvent.Event, -- fires with them when temporary data has made room for their own
}

-- Studio tests use their own store, so they never touch real players' saves.
local STORE_NAME = RunService:IsStudio() and "PlayerData_v1_Studio" or "PlayerData_v1"
local STUDIO_GEMS, STUDIO_COINS = 3000, 3000 -- so wishes and levels can be tried in Studio without playing for them
local AUTOSAVE_TIME = 180
local SAVE_GAP = 8 -- seconds between two writes of one player, however often something changes
local RETRY_TIME = 30 -- after loading or saving has failed several times in a row
local LONGEST_WAIT = 5 -- between two attempts of one request
local CLOSE_TIME = 25 -- the server gets 30 seconds to shut down
local LOCK_TIME = 600 -- a lock this old belongs to a server that crashed
local LOCK_ATTEMPTS, LOCK_WAIT = 6, 5

local TEMPLATE = {
	Version = SaveRules.VERSION,
	Coins = 0,
	Gems = 0,
	Multiplier = 1, -- of Coins and XP
	Inventory = {}, -- item id -> amount
	Rebirths = 0,
	Characters = { Kai = 1, Mira = 1 }, -- character id -> copies owned
	Team = { "Kai", "Mira" },
	Wishes = { Total = 0, Since5 = 0, Since4 = 0 },
	LimitedWishes = { Total = 0, Since5 = 0, Since4 = 0, Promised = false }, -- see Data.Wishes
	Settings = { UltimateAnimations = true, ImpactFrames = true, MusicVolume = 0.8, SoundVolume = 0.8 },
	Level = 1, -- of the player
	Xp = 0, -- towards the next one
	Levels = {}, -- character id -> level, if it isn't 1
	Gear = {}, -- piece id -> piece, see Data.Gear
	LastGear = 0, -- the id of the newest piece
	Worn = {}, -- character id -> { slot = piece id }
	Depths = {}, -- stage id -> how many of its depths were won
	Chosen = {}, -- stage id -> the depth the player wants, if it isn't the deepest open one
	Cards = {}, -- card id -> rank, see Data.Cards
	Deck = {}, -- "1" to "4" -> the id of the card that lies there
	Gift = { Day = 0, Count = 0 }, -- of the shop: when the last one was taken, in days since 1970, and how many there were
	Showcase = {}, -- character id -> its place among the heroes that others see. Without any it is the team
	Given = {}, -- name of a gift of Data.Testing -> 1, so that nobody gets it twice
}

local SERVER_ID = HttpService:GenerateGUID(false)
local profiles = {} -- player -> what this server knows about them
local closing = {} -- user id -> the profile of someone who has left, until it is written

local function newData()
	local data = SaveRules.copy(TEMPLATE)
	if RunService:IsStudio() then data.Gems, data.Coins = STUDIO_GEMS, STUDIO_COINS end
	return SaveRules.open(data, TEMPLATE)
end

---- Talking to the data store

local store
local function getStore()
	store = store or DataStoreService:GetDataStore(STORE_NAME)
	return store
end

local function keyFor(userId) return "User_" .. userId end

-- Not allowed (Studio without API access), so trying again won't help.
local function isForbidden(message) return string.find(message, "^403") ~= nil end

-- Runs a data store request, trying again with longer waits if it fails.
local function request(attempts, call)
	local message
	for attempt = 1, attempts do
		local ok, result = pcall(call)
		if ok then return true, result end
		message = tostring(result)
		if isForbidden(message) then break end
		if attempt < attempts then task.wait(math.min(LONGEST_WAIT, 2 ^ attempt)) end
	end
	return false, message
end

-- Takes the lock and returns the saved data. Otherwise returns nil and why not: "locked" while another server holds it,
-- "newer" if a newer version of the game wrote it, or an error.
local function claim(userId)
	local refused
	local ok, result = request(4, function()
		return getStore():UpdateAsync(keyFor(userId), function(old, info)
			local metadata = info and info:GetMetadata() or {}
			local locked = metadata.server ~= nil and metadata.server ~= SERVER_ID and os.time() - (metadata.time or 0) < LOCK_TIME
			refused = locked and "locked" or old and not SaveRules.canOpen(old) and "newer" or nil
			if refused then return nil end -- leaves the save as it is
			return old or newData(), { userId }, { server = SERVER_ID, time = os.time() }
		end)
	end)
	if not ok then return nil, result end
	if refused then return nil, refused end
	local opened, data = pcall(SaveRules.open, result, TEMPLATE)
	return opened and data or nil, not opened and data or nil
end

-- trouble says why progress isn't safe right now. The client has the words for it.
local function send(player, profile)
	Leaderstats.show(player, profile.data)
	Remotes.UpdateClientUI:FireClient(player, profile.data, profile.trouble)
end

local function setTrouble(profile, trouble)
	if profile.trouble == trouble then return end
	profile.trouble = trouble
	if profiles[profile.player] == profile then send(profile.player, profile) end
end

-- Writes the data back. release gives up the lock, for when the player leaves. Returns false if it has to be tried again.
local function write(profile, release)
	while profile.writing do task.wait() end -- one write at a time, so an old one can't land last
	if not profile.canSave or profile.released then return true end
	if release and closing[profile.userId] ~= profile then return true end -- they are back, so the lock has to stay
	profile.writing, profile.writtenAt = true, os.clock()
	local lost
	local ok, message = request(release and 5 or 3, function()
		return getStore():UpdateAsync(keyFor(profile.userId), function(_, info)
			local metadata = info and info:GetMetadata() or {}
			-- An attempt that seemed to fail can have worked and given up the lock already. Then nobody has had it since.
			lost = metadata.server ~= SERVER_ID and not (metadata.server == nil and metadata.last == SERVER_ID)
			if lost then return nil end
			return SaveRules.copy(profile.data), { profile.userId }, release and { last = SERVER_ID } or { server = SERVER_ID, time = os.time() }
		end)
	end)
	profile.writing = false
	if not ok then
		warn(`Couldn't save {profile.userId}: {message}`)
		setTrouble(profile, "saving")
		return false
	end
	profile.released = release
	if lost then
		profile.canSave = false
		warn(`Another server took over the save of {profile.userId}`)
	end
	setTrouble(profile, lost and "taken" or nil)
	return true
end

---- Using the data

-- The player's data, or nil while it is still loading. Call changed() after editing it.
function PlayerData.get(player)
	local profile = profiles[player]
	return profile and profile.data
end

-- Whether what changes now will be saved. Tests in Studio without data stores may do everything.
function PlayerData.isSafe(player)
	local profile = profiles[player]
	return profile ~= nil and (profile.trouble == nil or profile.trouble == "studio")
end

-- Tells the player's screen about it and saves it.
function PlayerData.changed(player)
	local profile = profiles[player]
	if not profile then return end
	send(player, profile)
	PlayerData.save(player)
end

local function saveIn(profile, seconds)
	if profile.waiting or not profile.canSave then return end
	profile.waiting = true
	task.delay(seconds, function()
		profile.waiting = false
		if profiles[profile.player] == profile and not write(profile, false) then saveIn(profile, RETRY_TIME) end
	end)
end

-- Saves at once, or as soon as SAVE_GAP allows it. Doesn't make the caller wait.
function PlayerData.save(player)
	local profile = profiles[player]
	if profile then saveIn(profile, math.max(0, profile.writtenAt + SAVE_GAP - os.clock())) end
end

---- Coming and going

-- Someone who comes back while their last visit is still being written waits for that. If it can't be written, they go on
-- with what this server still knows, which is newer than their save.
local function resume(player)
	local profile = closing[player.UserId]
	while profile and profile.writing do task.wait() end
	if not closing[player.UserId] then return nil end
	closing[player.UserId] = nil
	profile.player = player
	task.defer(PlayerData.save, player)
	return profile
end

-- Writes what someone who leaves has done, however long it takes.
local function close(player)
	local profile = profiles[player]
	profiles[player] = nil
	if not profile or not profile.canSave then return end
	closing[profile.userId] = profile
	while closing[profile.userId] == profile and not write(profile, true) do task.wait(RETRY_TIME) end
	if closing[profile.userId] == profile then closing[profile.userId] = nil end
end

-- Keeps trying to load a save that couldn't be reached, and puts it in the place of the temporary data.
local function recover(player, profile)
	while true do
		task.wait(RETRY_TIME)
		if profiles[player] ~= profile then return end
		local data = claim(player.UserId)
		if data then
			profile.data, profile.canSave, profile.trouble = data, true, nil
			break
		end
	end
	profiles[player] = profile
	if not player.Parent then return close(player) end
	send(player, profile)
	recoveredEvent:Fire(player)
end

local function load(player)
	local profile = resume(player)
	local problem
	if not profile then
		profile = { player = player, userId = player.UserId, canSave = true, writtenAt = -SAVE_GAP }
		for attempt = 1, LOCK_ATTEMPTS do
			profile.data, problem = claim(player.UserId)
			if problem ~= "locked" or not player.Parent then break end
			if attempt == 1 then Remotes.UpdateClientUI:FireClient(player, nil, "waiting") end
			task.wait(LOCK_WAIT)
		end
		if not profile.data then
			profile.canSave, profile.data = false, newData()
			profile.trouble = problem == "newer" and "newer" or isForbidden(problem) and "studio" or "loading"
			warn(`Progress for {player.UserId} isn't loaded: {problem}`)
		end
	end
	profiles[player] = profile
	if not player.Parent then return close(player) end -- left while loading
	send(player, profile)
	loadedEvent:Fire(player)
	if profile.trouble == "loading" then recover(player, profile) end

	task.wait(math.random() * AUTOSAVE_TIME) -- spreads saves out when many players join together
	while profiles[player] == profile do
		PlayerData.save(player)
		task.wait(AUTOSAVE_TIME)
	end
end

function PlayerData.init()
	Players.PlayerAdded:Connect(load)
	for _, player in Players:GetPlayers() do task.spawn(load, player) end
	Players.PlayerRemoving:Connect(close)

	-- Everyone is saved at once, and so is whoever has just left.
	game:BindToClose(function()
		for player in table.clone(profiles) do task.spawn(close, player) end
		local started = os.clock()
		while next(closing) and os.clock() - started < CLOSE_TIME do task.wait() end
	end)
end

return PlayerData
