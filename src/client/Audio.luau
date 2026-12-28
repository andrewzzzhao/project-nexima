-- Music and sound effects. The store sounds come from Roblox's licensed libraries
-- (Pro Sound Effects and APM Music); the rbxasset ones ship with Roblox.
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Audio = {}

local SOUNDS = {
	slash = { asset = "rbxasset://sounds/swordslash.wav", volume = 0.5 },
	lunge = { asset = "rbxasset://sounds/swordlunge.wav", volume = 0.5 },
	whoosh = { asset = "rbxassetid://9120629501", volume = 0.5 },
	hit = { asset = "rbxassetid://9120271740", volume = 0.8 },
	boom = { asset = "rbxassetid://9113220677", volume = 0.9 },
	sparkle = { asset = "rbxassetid://9126075967", volume = 0.45 },
	chimes = { asset = "rbxassetid://9125635430", volume = 0.5 },
	thunder = { asset = "rbxassetid://9117879477", volume = 0.8 },
	ice = { asset = "rbxassetid://9125610305", volume = 0.7 },
	drop = { asset = "rbxassetid://9117942768", volume = 0.7 },
	splash = { asset = "rbxassetid://9117942473", volume = 0.8 },
	click = { asset = "rbxasset://sounds/clickfast.wav", volume = 0.25 },
	victory = { asset = "rbxassetid://9042409054", volume = 0.5 },
	defeat = { asset = "rbxassetid://125909120236588", volume = 0.5 },
	music = { asset = "rbxassetid://9043602056", volume = 0.22, looping = true },
}

local folder, output, music

local function makePlayer(name)
	local info = SOUNDS[name]
	local player = Instance.new("AudioPlayer")
	player.Name = name
	player.Asset = info.asset
	player.Volume = info.volume
	player.Looping = info.looping or false
	local wire = Instance.new("Wire")
	wire.SourceInstance, wire.TargetInstance = player, output
	wire.Parent = player
	player.Parent = folder
	return player
end

-- Call once at the start. Keeping one of each sound loaded means the first battle isn't silent.
function Audio.load()
	folder = Instance.new("Folder")
	folder.Name = "Audio"
	folder.Parent = SoundService
	output = Instance.new("AudioDeviceOutput")
	output.Parent = folder
	local loaded = {}
	for name in SOUNDS do
		loaded[name] = makePlayer(name)
	end
	music = loaded.music
	task.spawn(ContentProvider.PreloadAsync, ContentProvider, folder:GetChildren())
end

-- pitch 1 is normal; higher is brighter, lower is heavier. volume is a share of the usual one.
function Audio.play(name, pitch, volume)
	local player = makePlayer(name)
	player.PlaybackSpeed = pitch or 1
	player.Volume *= volume or 1
	player.Ended:Once(function() player:Destroy() end)
	task.delay(12, function() player:Destroy() end)
	player:Play()
end

local fade
function Audio.startMusic()
	if fade then fade:Cancel() end
	music.Volume = SOUNDS.music.volume
	music.TimePosition = 0
	music:Play()
end

function Audio.stopMusic()
	fade = TweenService:Create(music, TweenInfo.new(0.6), { Volume = 0 })
	fade.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed then music:Stop() end
	end)
	fade:Play()
end

return Audio
