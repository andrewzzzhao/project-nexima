-- Runs one battle per player. Clients only send requests; every result is decided here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Cards = require(Data.Cards)
local Enemies = require(Data.Enemies)
local Growth = require(Data.Growth)
local Levels = require(Data.Levels)
local Stages = require(Data.Stages)
local BattleEngine = require(script.Parent.BattleEngine)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)
local Rewards = require(script.Parent.Rewards)

local BattleService = {}

-- Seconds to leave for the client's animation after each kind of action. Some moves bring their own time.
local PACE = { basic = 1.95, skill = 2.45, special = 2.3, ultimate = 4.6 }
local QUICK_FILM = 2.4 -- instead of a film, when the player has turned ultimate animations off
local MORE = { phase = 3.4, rescue = 1.5 } -- seconds: a guardian's second phase began, or a team card brought somebody back
local FAREWELL = 1.35 -- seconds in which a form that ends with a move is seen to go
local INTRO_TIME, GUARDIAN_INTRO = 3.2, 5.3 -- the way from the island into the battle

local sessions = {}

local function send(player, kind, session, events)
	Remotes.BattleUpdate:FireClient(player, kind, { events = events or {}, state = session.engine:snapshot() })
end

local function setAnchored(player, anchored)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then root.Anchored = anchored end
end

local function playEvents(player, session, events)
	local engine, action = session.engine, events[1]
	local data = PlayerData.get(player)
	local films = data == nil or data.Settings.UltimateAnimations
	action.quick = action.film and not films
	send(player, "Events", session, events)
	if engine.winner == "ally" then return end -- how it ended is told at once: the screen goes from the last blow into it
	local seconds = (action.quick and QUICK_FILM or action.seconds or PACE[action.slot]) + (MORE[events[#events].type] or 0)
	if films and action.form and not engine:getForm(engine.byId[action.actor]) then seconds += FAREWELL end
	task.wait(seconds)
end

local function runBattle(player, session)
	local engine = session.engine
	local guarded = false
	for _, unit in engine:living("enemy") do guarded = guarded or unit.def.boss end
	task.wait(guarded and GUARDIAN_INTRO or INTRO_TIME)
	while not engine.winner and sessions[player] == session do
		-- Ultimates go first, whoever's turn it is.
		local ultimate = table.remove(session.ultimates, 1)
		if not ultimate and session.auto then
			local id = engine:autoUltimate()
			ultimate = id and { unit = id }
		end
		if ultimate then
			local events = engine:ultimate(ultimate.unit, ultimate.target)
			if events then playEvents(player, session, events) end
			continue
		end

		if not engine.active then
			engine:nextTurn()
			session.request = nil
			send(player, "Turn", session)
			if engine.active.side == "enemy" then task.wait(0.45) end
			continue -- check for ultimates again before the turn is used
		end

		if engine.active.side == "enemy" then
			playEvents(player, session, engine:enemyAct())
			continue
		end

		local slot, target
		if session.request then
			slot, target = session.request.slot, session.request.target
			session.request = nil
		elseif session.auto then
			slot, target = engine:autoChoice()
		end
		if slot then
			local events = engine:act(slot, target)
			if events then
				playEvents(player, session, events)
			else
				send(player, "Turn", session) -- refused, so let the player choose again
			end
		else
			task.wait(0.05)
		end
	end

	if sessions[player] ~= session then return end -- the player left
	local ended = { won = engine.winner == "ally", rewards = {} }
	local data = PlayerData.get(player)
	if ended.won and data then
		ended.rewards, ended.progress = Rewards.win(data, session.stageId, session.depth, math.random)
		PlayerData.changed(player)
	end
	session.finished = true -- the player stays busy until they close the result screen
	Remotes.BattleUpdate:FireClient(player, "End", ended)
end

local function leave(player, session)
	sessions[player] = nil
	setAnchored(player, false)
	if session.onEnd then session.onEnd(session.engine.winner == "ally") end
end

function BattleService.isBusy(player)
	return sessions[player] ~= nil
end

function BattleService.start(player, stageId, onEnd)
	local data = PlayerData.get(player)
	if sessions[player] or not data then return false end
	local stage, number = assert(Stages[stageId], "Unknown stage"), Growth.depth(data, stageId)
	local depth = stage.depths[number]
	local teamIds, enemyIds, deck = table.clone(data.Team), depth.enemies or stage.enemies, Cards.deck(data)
	local team, enemies = {}, {}
	for i, id in teamIds do
		team[i] = Growth.build(data, id)
		Cards.strengthen(team[i], deck)
	end
	for _, id in enemyIds do table.insert(enemies, Levels.enemy(assert(Enemies[id], "Unknown enemy"), depth.level)) end

	local session = {
		engine = BattleEngine.new({ team = team, enemies = enemies, start = Cards.start(deck) }),
		stageId = stageId, depth = number, ultimates = {}, request = nil, auto = false, onEnd = onEnd,
	}
	sessions[player] = session
	setAnchored(player, true)
	Remotes.BattleUpdate:FireClient(player, "Start", {
		stage = `{stage.name} · Depth {number}`, level = depth.level,
		team = teamIds, enemies = enemyIds, cards = deck, state = session.engine:snapshot(),
	})
	task.spawn(runBattle, player, session)
	return true
end

---- What players can ask for during a battle

local function onMove(slot)
	Remotes.onAction(slot, function(player, _, targetId)
		local session = sessions[player]
		local active = session and session.engine.active
		if active and active.side == "ally" then
			session.request = { slot = slot, target = targetId }
		end
	end)
end

-- value is the battle id of the hero whose ultimate to use
local function onUltimate(player, value, targetId)
	local session = sessions[player]
	if not session or type(value) ~= "string" then return end
	for _, queued in session.ultimates do
		if queued.unit == value then return end
	end
	local unit = session.engine.byId[value]
	if unit and unit.side == "ally" then
		table.insert(session.ultimates, { unit = value, target = targetId })
	end
end

function BattleService.init()
	for _, slot in { "basic", "skill", "special" } do onMove(slot) end
	Remotes.onAction("ultimate", onUltimate)
	Remotes.onAction("auto", function(player, value)
		local session = sessions[player]
		if session then session.auto = value == true end
	end)
	Remotes.onAction("leave", function(player) -- the result screen was closed
		local session = sessions[player]
		if session and session.finished then leave(player, session) end
	end)
	Players.PlayerRemoving:Connect(function(player) sessions[player] = nil end)
end

return BattleService
