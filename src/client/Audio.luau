--[[
Everything one hears. The game asks for a sound by what it means, and Data/Sounds says which recordings that is.

the player of a recording -> the fader of its group -> an echo, if it happens in the world -> a limiter -> the speakers
The music has a second fader, with which it steps back while something bigger is heard.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Recordings = require(ReplicatedStorage.Shared.Data.Recordings)
local Sounds = require(ReplicatedStorage.Shared.Data.Sounds)

local SOUNDS, SCENES, KITS = Sounds.sounds, Sounds.scenes, Sounds.kits
local TOGETHER = 0.03 -- the same sound twice within this time is one sound
local LOUD, MOST = 0.2, 10 -- how loud every recording is made before it gets its volume, and the most that a player can do
local SOFT = 0.05 -- seconds in which one fades in that begins in the middle
local NEAR, FAR = 12, 90 -- studs, for sounds that don't say how far one hears them
local OURS = "Nexima" -- our ears hear only our own places, and nobody else hears them
local USUAL = 0.8 -- the setting at which everything is as loud as it was made
local BESIDE = { Interface = 2, Ambience = 1.3, Effects = 0.8 } -- how the groups stand beside each other, measured on the island and in battle
local UNKNOWN = {}

local Audio = {}

local folder, faders, echo
local pools = {} -- name -> for each of its recordings the voices that can speak it
local lately, last = {}, {} -- name -> which recording was heard last, and when
local running, speaking, left = {}, {}, {} -- name -> the thread that keeps it going, its voice, and where some music was left

local function make(class, name, parent)
	local thing = Instance.new(class)
	thing.Name = name
	thing.Parent = parent
	return thing
end

local function connect(from, to)
	local wire = make("Wire", "Wire", from)
	wire.SourceInstance, wire.TargetInstance = from, to
	return wire
end

local function fader(name, to)
	local new = make("AudioFader", name, folder)
	connect(new, to)
	return new
end

---- Voices: players that are loaded before they are needed, because a sound that comes late is worse than none

local function belongs(name, kit)
	for _, word in kit do
		if name == word or string.sub(name, 1, #word + 1) == word .. "." then return true end
	end
	return false
end

local special = {} -- the sounds that only some heroes, enemies or screens need
for name in SOUNDS do
	for _, kit in KITS do
		if belongs(name, kit) then special[name] = true end
	end
end

local function load(name)
	if pools[name] then return pools[name] end
	local sound, pool = SOUNDS[name], {}
	local copies = math.ceil((sound.loops and 2 or sound.most or 4) / #sound)
	for which, id in ipairs(sound) do
		pool[which] = {}
		for copy = 1, copies do
			local player = make("AudioPlayer", name, folder)
			player.Asset = type(id) == "string" and id or "rbxassetid://" .. id
			pool[which][copy] = { player = player, wire = connect(player, faders[sound.group or "Effects"]), about = Recordings[id] or UNKNOWN, began = 0, free = 0 }
		end
	end
	pools[name] = pool
	return pool
end

-- Forgets what was planned for a voice.
local function clear(voice)
	if voice.fade then voice.fade:Cancel() end
	if voice.waiting then task.cancel(voice.waiting) end
	voice.fade, voice.waiting, voice.leaving = nil, nil, false
end

local function unload(name)
	for _, copies in pools[name] or {} do
		for _, voice in copies do
			clear(voice)
			voice.player:Destroy()
			if voice.spot then voice.spot:Destroy() end
		end
	end
	pools[name] = nil
end

-- Plans something for a voice, unless it is needed for something else before that.
local function plan(voice, seconds, action)
	voice.waiting = task.delay(seconds, function()
		voice.waiting = nil
		action()
	end)
end

-- Changes how loud a voice is. At 0 it falls silent. Two voices that take turns stay as loud as one.
local function fade(voice, volume, seconds)
	if voice.fade then voice.fade:Cancel() end
	local way = volume == 0 and Enum.EasingDirection.In or Enum.EasingDirection.Out
	local tween = TweenService:Create(voice.player, TweenInfo.new(seconds, Enum.EasingStyle.Sine, way), { Volume = volume })
	if volume == 0 then
		voice.free = os.clock() + seconds
		tween.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed then voice.player:Stop() end
		end)
	end
	voice.fade = tween
	tween:Play()
end

-- Chooses a voice: with another recording than the last time, and the one that has been silent for the longest.
local function take(name)
	local pool, choice = load(name), {}
	for which, copies in pool do
		if which ~= lately[name] and copies[1].player.IsReady then table.insert(choice, which) end
	end
	local which = #choice > 0 and choice[math.random(#choice)] or lately[name] or 1
	lately[name] = which
	local now, count, best, oldest = os.clock(), 0, nil, nil
	for _, voice in pool[which] do
		if not best or voice.free < best.free then best = voice end
	end
	for _, copies in pool do
		for _, voice in copies do
			if voice.free > now and not voice.leaving then
				count += 1
				if not oldest or voice.began < oldest.began then oldest = voice end
			end
		end
	end
	if count >= (SOUNDS[name].most or 4) and oldest ~= best then
		clear(oldest)
		fade(oldest, 0, 0.06)
		oldest.leaving = true
	end
	return best
end

-- Puts a voice somewhere into the world, or right in front of the player.
local function settle(voice, sound, place)
	if not place then
		voice.wire.TargetInstance = faders[sound.group or "Effects"]
		return
	end
	if not voice.spot then
		voice.spot = make("Attachment", "Sound", workspace.Terrain)
		local emitter = make("AudioEmitter", "Emitter", voice.spot)
		emitter.AudioInteractionGroup = OURS
		emitter:SetDistanceAttenuation({ [sound.near or NEAR] = 1, [sound.far or FAR] = 0 })
	end
	voice.spot.WorldPosition = place
	voice.wire.TargetInstance = voice.spot.Emitter
end

local function begin(voice, from, speed, volume)
	local player = voice.player
	player.PlaybackSpeed, player.Volume, player.TimePosition = speed, volume, from
	player:Play()
	voice.began = os.clock()
	voice.free = voice.began + (player.TimeLength - from) / speed
end

-- How loud a recording has to be played, and from when on one hears something of it
local function measure(voice, sound, volume)
	local start, _, loud = unpack(voice.about, 1, 3)
	return math.min((sound.volume or 1) * (loud and LOUD / loud or 1) * (volume or 1), MOST), start or 0
end

local function speak(name, pitch, volume, place)
	local sound = SOUNDS[name]
	if place and (place - workspace.CurrentCamera.CFrame.Position).Magnitude > (sound.far or FAR) then return end -- or steps far away would silence those close by
	local voice = take(name)
	if not voice.player.IsReady then return end
	local loud, start = measure(voice, sound, volume)
	local range, peak = sound.pitch or 1, voice.about[2]
	local speed = pitch * (type(range) == "table" and range[1] + math.random() * (range[2] - range[1]) or range)
	local from, wait = start, 0
	if sound.at and peak then
		from = peak - sound.at * speed
		if from < 0 then from, wait = 0, -from / speed end
	end
	settle(voice, sound, place or sound.place)
	local function go()
		local inside = from > start + SOFT
		begin(voice, from, speed, inside and 0 or loud)
		if inside then fade(voice, loud, SOFT) end
		if not sound.long then return end
		voice.free = math.min(voice.free, voice.began + sound.long)
		plan(voice, sound.long - 0.3, function() fade(voice, 0, 0.3) end)
	end
	clear(voice)
	if wait > 0.01 then
		voice.free = os.clock() + wait + 0.1
		plan(voice, wait, go)
	else
		go()
	end
end

local function start(name, pitch, volume, place)
	local sound = SOUNDS[name]
	if not sound then return warn(`There is no sound "{name}" in Data/Sounds`) end
	if not folder or os.clock() - (last[name] or -1) < TOGETHER then return end
	last[name] = os.clock()
	if #sound > 0 then speak(name, pitch, volume, place) end
	for _, layer in sound.with or {} do
		local other, later, higher, louder = unpack(layer, 1, 4)
		higher, louder = pitch * (higher or 1), volume * (louder or 1)
		if later and later > 0 then task.delay(later, start, other, higher, louder, place) else start(other, higher, louder, place) end
	end
end

---- What the rest of the game uses

-- The pitch of a tone on a scale on which all of them sound well together: 0 is as recorded, 5 an octave higher.
local SCALE = { 1, 9 / 8, 5 / 4, 3 / 2, 5 / 3 }
function Audio.tone(step) return SCALE[step % 5 + 1] * 2 ^ (step // 5) end

-- pitch 1 is normal; higher is brighter, lower is heavier. volume is a share of the usual one.
function Audio.play(name, pitch, volume)
	start(name, pitch or 1, volume or 1)
end

-- The same, but it comes from a place in the world: from the side, and quieter if that is far away.
function Audio.at(name, place, pitch, volume)
	start(name, pitch or 1, volume or 1, place)
end

-- A footfall on the island. strength goes from 0 for a soft step to 1 for a landing.
local GRASS = { Meadow = true, Patch = true } -- parts of the island
local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include
function Audio.step(place, strength)
	ground.FilterDescendantsInstances = { workspace.Map.Ground }
	local below = workspace:Raycast(place + Vector3.yAxis, Vector3.yAxis * -4, ground)
	start(below and GRASS[below.Instance.Name] and "step.grass" or "step.stone", 1.1 - strength * 0.25, 0.5 + strength * 0.8, place)
end

-- Ends a sound before it is over, like the creaking of a bow when the arrow goes.
function Audio.hush(name, seconds)
	for _, copies in pools[name] or {} do
		for _, voice in copies do
			if voice.free <= os.clock() then continue end
			clear(voice)
			fade(voice, 0, seconds or 0.08)
		end
	end
end

-- Keeps music or water going: before one recording ends, the next one comes in over it.
local function keep(name, seconds)
	local sound, first = SOUNDS[name], left[name]
	left[name] = nil
	while true do
		local voice = take(name)
		if voice.player.IsReady then
			local volume, from = measure(voice, sound)
			local speed = type(sound.pitch) == "number" and sound.pitch or 1
			speaking[name] = voice
			clear(voice)
			settle(voice, sound, sound.place)
			begin(voice, first or from, speed, 0)
			fade(voice, volume, seconds)
			first, seconds = nil, sound.loops
			task.wait((voice.player.TimeLength - voice.player.TimePosition) / speed - sound.loops)
			fade(voice, 0, sound.loops)
		else
			task.wait(0.2)
		end
	end
end

-- What one hears all the time in a place, see Data/Sounds. What is heard in the last place too simply goes on, and any other
-- music ends.
function Audio.scene(name, seconds)
	if not folder then return end
	seconds = seconds or 1.5
	local wanted = SCENES[name]
	for other, thread in running do
		if not table.find(wanted, other) then
			task.cancel(thread)
			running[other] = nil
			if SOUNDS[other].stays then left[other] = speaking[other] and speaking[other].player.TimePosition end
			Audio.hush(other, seconds)
		end
	end
	for other, sound in SOUNDS do
		if sound.group == "Music" and not running[other] then Audio.hush(other, seconds) end
	end
	for _, other in wanted do
		running[other] = running[other] or task.spawn(keep, other, seconds)
	end
	local room = Sounds.echoes[name]
	echo.Bypass = not room
	if room then echo.DecayTime, echo.WetLevel = room.seconds, room.level end
	Audio.duck(1, seconds)
end

-- Lets the music step back to a share of itself while something bigger is heard. 1 brings it back.
function Audio.duck(share, seconds)
	if not folder then return end
	TweenService:Create(faders.Duck, TweenInfo.new(seconds, Enum.EasingStyle.Sine), { Volume = share }):Play()
end

-- Loads what only these heroes, enemies or screens need: lists of their ids. With alone, what only others need is let go.
function Audio.prepare(alone, ...)
	if not folder then return end
	for name in special do
		local wanted = false
		for _, ids in { ... } do
			for _, id in ids do wanted = wanted or belongs(name, KITS[id] or {}) end
		end
		if wanted then load(name) elseif alone then unload(name) end
	end
end

-- How loud the player wants it, as saved in the settings: from 0 to 1
function Audio.volumes(settings)
	if not folder then return end
	local function gain(share) return (share / USUAL) ^ 1.5 end
	faders.Music.Volume, faders.Sound.Volume = gain(settings.MusicVolume), gain(settings.SoundVolume)
end

-- Call once at the start.
function Audio.load()
	folder = make("Folder", "Audio", SoundService)
	local limiter = make("AudioLimiter", "Limiter", folder) -- ten blows at once must not crackle
	connect(limiter, make("AudioDeviceOutput", "Speakers", folder))
	faders = {}
	faders.Duck = fader("Duck", limiter)
	faders.Music = fader("Music", faders.Duck)
	faders.Sound = fader("Sound", limiter)
	echo = make("AudioReverb", "Echo", folder)
	connect(echo, faders.Sound)
	faders.Interface, faders.Ambience = fader("Interface", faders.Sound), fader("Ambience", faders.Sound)
	faders.Effects, faders.World = fader("Effects", echo), fader("World", echo)
	for group, volume in BESIDE do faders[group].Volume = volume end
	local ears = make("AudioListener", "Ears", workspace.CurrentCamera)
	ears.AudioInteractionGroup = OURS
	connect(ears, faders.World)
	-- Bit by bit, so that the pictures of the title aren't kept waiting
	task.spawn(function()
		for name in SOUNDS do
			if not special[name] then load(name) task.wait() end
		end
	end)
end

return Audio
