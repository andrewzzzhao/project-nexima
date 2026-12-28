-- Plays back what the server decided, and sends the player's choices to it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Characters = require(Data.Characters)
local Colors = require(Data.Colors)
local Enemies = require(Data.Enemies)
local Audio = require(script.Parent.Audio)
local BattleInput = require(script.Parent.BattleInput)
local BattleScene = require(script.Parent.BattleScene)
local BattleUI = require(script.Parent.BattleUI)
local CameraRig = require(script.Parent.CameraRig)
local CelesteMoves = require(script.Parent.CelesteMoves)
local Effects = require(script.Parent.Effects)
local FilmKit = require(script.Parent.FilmKit)
local Menus = require(script.Parent.Menus)
local Moves = require(script.Parent.Moves)
local NocturneMoves = require(script.Parent.NocturneMoves)
local PlayerState = require(script.Parent.PlayerState)
local ScreenFx = require(script.Parent.ScreenFx)
local SettingsMenu = require(script.Parent.SettingsMenu)
local Ultimates = require(script.Parent.Ultimates)
local Warmup = require(script.Parent.Warmup)

local Models = ReplicatedStorage.Shared.Models
local BattleController = { onBusy = nil } -- onBusy(true/false) is called when a battle starts and ends

local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 224, 120)
local GREEN = Color3.fromRGB(140, 255, 175)
local BLUE = Color3.fromRGB(150, 215, 255)
local HURT, SHARED = Color3.fromRGB(255, 130, 165), Color3.fromRGB(205, 175, 240) -- debuffs, and damage taken for someone else
local HEAL_LIGHT, SHIELD_LIGHT = Color3.fromRGB(60, 225, 120), Color3.fromRGB(60, 140, 255) -- deeper, since light effects brighten

-- Heroes and forms whose moves don't look like everyone's: { basic, skill, special, ultimate, quick = { ... } }.
-- quick holds what follows the cut-in when the films are off.
local OWN_MOVES = { Celeste = CelesteMoves, Nocturne = NocturneMoves }

local battle -- the running battle, or nil
local queue, playing = {}, false

local function findUnit(id)
	for _, unit in battle.state.units do
		if unit.id == id then return unit end
	end
	return nil
end

local function livingEnemies()
	local list = {}
	for _, unit in battle.state.units do
		if unit.side == "enemy" and unit.hp > 0 then table.insert(list, unit.id) end
	end
	return list
end

local function setTarget(id)
	battle.target = id
	battle.scene:setTarget(id)
	battle.ui:setTarget(id)
end

local function keepTargetValid()
	local living = livingEnemies()
	if #living > 0 and not table.find(living, battle.target) then
		setTarget(living[math.ceil(#living / 2)])
	end
end

---- Player choices

local function sendMove(slot, target)
	Audio.play("click")
	battle.turn = nil
	battle.choosing = nil
	battle.ui:setTurn(nil)
	PlayerState.ask(slot, nil, target)
end

local function act(slot)
	if not battle or not battle.turn then return end
	local unit = findUnit(battle.turn)
	if slot == "skill" and battle.state.skillPoints < 1 then
		battle.ui:setHint("No skill points. Use a basic attack to earn one.")
		return
	end
	if slot == "special" and unit.specialUsed then return end

	if battle.defs[battle.turn].abilities[slot].target == "ally" then
		if battle.choosing == slot then
			sendMove(slot, nil) -- pressed twice: the server picks whoever is hurt most
		else
			battle.choosing = slot
			battle.ui:setHint("Choose an ally's card, or press again to help the most hurt")
		end
		return
	end
	sendMove(slot, battle.target)
end

local function ultimate(id)
	if not battle then return end
	local unit = findUnit(id)
	if unit and unit.hp > 0 and unit.energy >= unit.maxEnergy then
		Audio.play("click")
		PlayerState.ask("ultimate", id, battle.target)
	end
end

-- Tapping a hero's card: choose them for a heal, or else use their ultimate (the round button is small on phones).
local function tapCard(id)
	if not battle then return end
	if not battle.choosing then
		ultimate(id)
	elseif findUnit(id).hp > 0 then
		sendMove(battle.choosing, id)
	end
end

local function toggleAuto()
	if not battle then return end
	battle.auto = not battle.auto
	battle.ui:setAuto(battle.auto)
	if battle.auto then
		battle.turn, battle.choosing = nil, nil
		battle.ui:setTurn(nil)
	elseif not playing and battle.state.active and findUnit(battle.state.active).side == "ally" then
		battle.turn = battle.state.active
		battle.ui:setTurn(battle.turn)
	end
	PlayerState.ask("auto", battle.auto)
end

local function openSettings() Menus.open("Settings", SettingsMenu) end

local function onKey(name)
	if not battle or Menus.isOpen() then return end
	local slot = string.match(name, "^ultimate(%d)$")
	if slot then
		ultimate("ally" .. slot)
	elseif name == "settings" then
		openSettings()
	elseif name == "auto" then
		toggleAuto()
	elseif name == "previousTarget" or name == "nextTarget" then
		local living = livingEnemies()
		if #living > 0 then
			local i = table.find(living, battle.target) or 1
			setTarget(living[(i - 1 + (name == "nextTarget" and 1 or -1)) % #living + 1])
		end
	else
		act(name)
	end
end

---- Playback

-- Turns a hero into one of their forms, or back into themselves with nil: their body, moves, colours and card.
local function setForm(id, formId)
	local unit = battle.scene.units[id]
	local form = formId and unit.own.def.forms[formId]
	if unit.form == form then return end
	battle.scene:setForm(unit, form)
	battle.defs[id] = unit.def
	battle.ui:dress(id)
	if form then
		local state = findUnit(id)
		unit.actor:setGrief(state.grief, state.maxGrief)
	end
end

local function showState(state)
	battle.state = state
	for _, unit in state.units do
		if unit.side == "ally" then setForm(unit.id, unit.form) end
	end
	battle.ui:update(state)
end

-- Numbers and reactions for everything an action caused.
local function showResults(events)
	local scene, ui = battle.scene, battle.ui
	local action = events[1]
	local colors = Colors(scene.units[action.actor].def)
	local color = colors.color
	local strength = ({ basic = 1, skill = 1.6, special = 1.6, ultimate = 2.4 })[action.slot]
	local heard = {} -- one of each sound, however many units are hit
	local function sound(name, pitch)
		if heard[name] then return end
		heard[name] = true
		Audio.play(name, pitch)
	end
	local function popup(target, text, textColor, big) ui:popup(scene:headPosition(target) - Vector3.new(0, 1.8, 0), text, textColor, big) end
	for _, event in events do
		local unit = event.target and scene.units[event.target]
		if not unit then continue end
		local maxHp = findUnit(event.target).maxHp
		if event.type == "damage" and event.guarded then -- the share taken for an ally
			ui:setHealth(event.target, event.hp, maxHp, event.shield)
			popup(event.target, `Shared {event.amount}`, SHARED)
			Effects.burst(scene:chest(unit), "glow", SHARED, 12)
			scene:react(unit, SHARED)
		elseif event.type == "damage" then
			sound("hit", event.crit and 0.8 or 1.1)
			ui:setHealth(event.target, event.hp, maxHp, event.shield)
			local text = event.amount .. (event.crit and "!" or "")
			popup(event.target, event.weak and "WEAK " .. text or text, event.crit and GOLD or event.weak and color:Lerp(WHITE, 0.35) or WHITE, event.crit or action.slot == "ultimate")
			Effects.hit(scene:chest(unit), action.element, strength, colors, unit.ground)
			scene:react(unit, color)
			CameraRig.shake = math.max(CameraRig.shake, event.crit and 1 or 0.35 * strength)
			CameraRig.kick = math.max(CameraRig.kick, math.min(1, event.crit and 1 or 0.45 * strength))
		elseif event.type == "heal" then
			sound("sparkle", 1)
			ui:setHealth(event.target, event.hp, maxHp)
			if event.amount > 0 then popup(event.target, "+" .. event.amount, GREEN) end
			Effects.pillar(unit.ground, HEAL_LIGHT, 4, 12, 0.7)
			Effects.burst(scene:chest(unit), "sparkle", GREEN, 12)
		elseif event.type == "shield" then
			sound("sparkle", 0.7)
			popup(event.target, "Shield " .. event.shield, BLUE)
			Effects.shockwave(unit.ground + Vector3.new(0, 0.2, 0), SHIELD_LIGHT, 9)
			Effects.pillar(unit.ground, SHIELD_LIGHT, 4, 10, 0.6)
		elseif event.type == "energy" then
			sound("sparkle", 1.4)
			popup(event.target, "Energy +" .. event.amount, GOLD)
			Effects.burst(scene:chest(unit), "bolt", GOLD, 5)
		elseif event.type == "status" then
			local tint = event.debuff and HURT or GOLD
			if event.name ~= action.name then -- the move's own name already says it
				popup(event.target, event.name, tint)
			end
			scene:flash(unit, tint)
			Effects.burst(scene:chest(unit), "glow", tint, 12)
		elseif event.type == "cleanse" then
			sound("sparkle", 1.2)
			popup(event.target, "Cleansed", WHITE)
			Effects.burst(scene:chest(unit), "sparkle", WHITE, 12)
		elseif event.type == "advance" then
			popup(event.target, event.atOnce and "Acts again!" or "Next turn sooner", BLUE)
		elseif event.type == "form" then
			setForm(event.target, event.form)
		elseif event.type == "grief" then
			ui:setGrief(event.target, event.grief)
			if unit.form and unit.actor:setGrief(event.grief, event.max) then
				sound("thunder", 0.6)
				popup(event.target, "Salvation State", color, true)
				Effects.shockwave(unit.ground + Vector3.new(0, 0.2, 0), colors.deep, 30, 0.8)
				CameraRig.shake = math.max(CameraRig.shake, 0.8)
			end
		elseif event.type == "revive" then
			sound("chimes", 1)
			scene:revive(event.target)
			ui:setHealth(event.target, event.hp, maxHp)
			popup(event.target, "Revived!", GOLD, true)
			Effects.pillar(unit.ground, GOLD, 6, 24, 1)
		elseif event.type == "fallen" then
			sound("whoosh", 0.7)
			if unit.form then setForm(event.target, nil) end
			scene:fall(event.target)
			ui:setEnergy(event.target, 0, false)
		end
	end
end

local function standing(side)
	local list = {}
	for _, unit in battle.scene.units do
		if unit.side == side and not unit.fallen then table.insert(list, unit) end
	end
	table.sort(list, function(a, b) return a.id < b.id end)
	return list
end

local function playAction(events)
	local action = events[1]
	local scene, ui = battle.scene, battle.ui
	local unit, main = scene.units[action.actor], scene.units[action.main]
	local colors = Colors(unit.def)
	local isHero = unit.side == "ally"
	local targets = {}
	for _, id in action.targets do table.insert(targets, scene.units[id]) end

	local landed = false
	local stage = {
		scene = scene, screen = ui.gui, unit = unit, main = main, targets = targets, slot = action.slot, name = action.name,
		element = action.element, color = colors.color, deep = colors.deep, salvation = action.salvation,
		foes = standing(isHero and "enemy" or "ally"), allies = standing(unit.side),
	}
	function stage.land()
		if landed then return end
		landed = true
		showResults(events)
	end
	for _, event in events do -- a transformation's film chooses when the body changes
		if event.type == "form" then stage.transform = function() setForm(event.target, event.form) end end
	end

	scene:setTarget(nil)
	local own = OWN_MOVES[unit.def.id]
	local ok, message = xpcall(function()
		if action.film then
			if action.slot == "ultimate" then ui:setEnergy(action.actor, 0, true) end
			ui:setCinematic(true)
			if action.quick then
				FilmKit.quick(stage, own and own.quick[action.slot] or Ultimates.quick)
			else
				local film = own and own[action.slot] or Ultimates[unit.def.id]
				film(stage)
				FilmKit.ending(stage)
			end
			return
		end
		if not isHero then ui:announce(action.name, Color3.fromRGB(255, 175, 175)) end
		if own then return own[action.slot](stage) end
		if isHero and action.slot ~= "basic" then
			ScreenFx.nameplate(unit.def, action.name, 0.38)
			Moves.flourish(stage)
		end
		local clip = isHero and unit.def.moves[action.slot] or action.slot
		if main.side == unit.side then
			Moves.support(stage, clip)
		elseif isHero and unit.def.fights == "ranged" then
			Moves.ranged(stage, clip)
		else
			Moves.melee(stage, clip, action.slot == "basic" and 1 or 1.6)
		end
	end, debug.traceback)
	if not ok then
		warn("Battle animation error: " .. message)
		if action.film then FilmKit.ending(stage) end
	end
	stage.land() -- in case the animation stopped before it connected
	ui:setCinematic(false)
end

local handlers = {}

function handlers.Start(data)
	local defs, models = {}, { Models.Props }
	for i, id in data.team do
		defs["ally" .. i] = Characters[id]
		table.insert(models, Models.Heroes[id])
		for form in Characters[id].forms or {} do table.insert(models, Models[form]) end
	end
	for i, id in data.enemies do defs["enemy" .. i] = Enemies[id] end
	if BattleController.onBusy then BattleController.onBusy(true) end
	Audio.startMusic()
	ScreenFx.flash(WHITE, 0.7)
	local scene = BattleScene.new(data.team, data.enemies)
	Warmup.keep(models, CFrame.new(scene.CENTER - Vector3.yAxis * 3), scene.folder) -- under the ground
	battle = { scene = scene, defs = defs, state = data.state, auto = false }
	battle.ui = BattleUI.new(defs, data.state, scene, {
		act = act, ultimate = ultimate, tapCard = tapCard, auto = toggleAuto, settings = openSettings,
		target = function(id) if battle then setTarget(id) end end,
	})
	battle.ui:setTurn(nil)
	battle.input = BattleInput.bind(onKey)
	scene:setTarget(nil)
	scene:setActive(nil)

	-- The camera passes the enemies, then pulls back until both sides are in view
	ScreenFx.bars(true)
	battle.ui:setCinematic(true)
	battle.ui:showPlace(data.stage)
	scene:cameraIntro()
	task.wait(0.95)
	ScreenFx.bars(false)
	battle.ui:setCinematic(false)
	scene:cameraWide(0.9)
	task.wait(0.55)
	keepTargetValid()
end

function handlers.Turn(data)
	showState(data.state)
	keepTargetValid()
	local active = findUnit(data.state.active)
	battle.scene:setActive(active.id)
	if active.side == "ally" then
		battle.scene:setTarget(battle.target)
		battle.scene:stepUp(active.id)
		if not battle.auto then
			battle.turn = active.id
			battle.choosing = nil
			battle.ui:setTurn(active.id)
			battle.ui:setHint("")
		end
	else
		battle.scene:setTarget(nil)
		battle.scene:sendHome()
		battle.scene:cameraWide()
	end
end

function handlers.Events(data)
	battle.ui:setTurn(nil)
	battle.turn = nil
	playAction(data.events)
	showState(data.state)
	-- An ultimate can interrupt a hero's turn, so hand the turn back afterwards.
	local active = data.state.active and findUnit(data.state.active)
	if active and active.side == "ally" and not data.state.winner then
		handlers.Turn({ state = data.state })
	end
end

function handlers.End(data)
	task.wait(0.5)
	local ended = battle
	Audio.stopMusic()
	Audio.play(data.won and "victory" or "defeat")
	ended.turn = nil
	ended.scene:setTarget(nil)
	ended.scene:setActive(nil)
	for id, unit in ended.scene.units do -- everyone poses as themselves, in their own place
		if unit.form then setForm(id, nil) end
		if unit.side == "ally" and not unit.fallen then ended.scene:put(unit, unit.home) end
	end
	if data.won then
		ended.scene:cameraAllies()
		for _, unit in ended.scene.units do
			if unit.side ~= "ally" or unit.fallen then continue end
			unit.actor:play("victory", true)
			local color, spot = Colors(unit.def).color, unit.spot.Position
			Effects.sigil(spot + Vector3.new(0, 0.12, 0), color, 6, 1.8)
			Effects.burst(spot + Vector3.new(0, 3, 0), "sparkle", color, 26, 1.1)
			Effects.burst(spot + Vector3.new(0, 1, 0), "glow", color, 14, 1.3)
		end
	else
		ended.scene:cameraEnemies()
	end
	ended.ui:showResult(data.won, data.rewards, function()
		if battle == ended then battle = nil end
		ScreenFx.flash(WHITE, 0.7)
		ended.input:Destroy()
		ended.ui:destroy()
		ended.scene:destroy()
		PlayerState.ask("leave")
		if BattleController.onBusy then BattleController.onBusy(false) end
	end)
end

-- Updates play one at a time, in the order the server sent them.
local function runQueue()
	if playing then return end
	playing = true
	while #queue > 0 do
		local update = table.remove(queue, 1)
		if battle or update.kind == "Start" then
			local ok, message = xpcall(handlers[update.kind], debug.traceback, update.data)
			if not ok then warn("Battle playback error: " .. message) end
		end
	end
	playing = false
end

function BattleController.start()
	ReplicatedStorage.Remotes:WaitForChild("BattleUpdate").OnClientEvent:Connect(function(kind, data)
		table.insert(queue, { kind = kind, data = data })
		runQueue()
	end)
end

return BattleController
