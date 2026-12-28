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
local CharacterModels = require(script.Parent.CharacterModels)
local Effects = require(script.Parent.Effects)
local EnemyMoves = require(script.Parent.EnemyMoves)
local FilmKit = require(script.Parent.FilmKit)
local HeroMoves = require(script.Parent.HeroMoves)
local Menus = require(script.Parent.Menus)
local PlayerState = require(script.Parent.PlayerState)
local ScreenFx = require(script.Parent.ScreenFx)
local SettingsMenu = require(script.Parent.SettingsMenu)
local Strokes = require(script.Parent.Strokes)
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


-- What the camera shows while a hero is ready for a move, by its target. All others are for enemies.
local FACING = { self = "self", ally = "allies", allAllies = "allies" }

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

local function keepTargetValid()
	local living = livingEnemies()
	if #living > 0 and not table.find(living, battle.target) then
		battle.target = living[math.ceil(#living / 2)]
	end
end

---- Player choices
-- While it is a hero's turn, one of their moves is chosen: battle.slot. At first that is the basic attack. Pressing the
-- button of another move chooses that one, and shows the hero getting ready and what it would do. Pressing the button of
-- the chosen move uses it.

-- What the chosen move would do, for everyone it can be aimed at. See BattleEngine:forecast.
local function forecast() return battle.state.forecast[battle.slot] end

-- Whether the chosen move needs one of the allies.
local function choosesAlly() return battle.slot ~= nil and battle.defs[battle.turn].abilities[battle.slot].target == "ally" end

-- Who the chosen move is aimed at.
local function getAim()
	local views = forecast().views
	return views[battle.friend] and battle.friend or views[battle.target] and battle.target or forecast().aim
end

-- Whether the one the chosen move is aimed at gets more of it than the others.
local function favoursOne()
	local ability = battle.defs[battle.turn].abilities[battle.slot]
	if ability.target == "enemy" or ability.target == "blast" or ability.target == "ally" then return true end
	for _, effect in ability.effects do
		if effect.splash then return true end
	end
	return false
end

local function showAim()
	local aim = getAim()
	local view = forecast().views[aim]
	local main = favoursOne() and aim or nil
	battle.scene:setAim(main, view, Colors(battle.defs[battle.turn]).color)
	battle.ui:setAim(main, view, choosesAlly())
end

local function choose(slot)
	local unit = battle.scene.units[battle.turn]
	battle.slot, battle.friend = slot, nil
	if slot == "basic" then
		battle.scene:relax()
	else
		battle.scene:ready(unit, slot, FACING[unit.def.abilities[slot].target] or "enemies")
	end
	battle.ui:chooseMove(slot)
	showAim()
end

-- Hands the turn to the player, or takes it from them with nil.
local function setTurn(id)
	battle.turn, battle.slot = id, nil
	battle.ui:setTurn(id)
	battle.scene:setAim(nil)
	if id then choose("basic") end
end

local function useMove()
	local slot, aim = battle.slot, getAim()
	Audio.play("click")
	battle.scene:launch()
	setTurn(nil)
	PlayerState.ask(slot, nil, aim)
end

local function act(slot)
	if not battle or not battle.turn then return end
	if slot == battle.slot then
		useMove()
	elseif battle.state.forecast[slot] then
		Audio.play(slot == "basic" and "click" or "sparkle", 0.8)
		choose(slot)
	else
		local form = findUnit(battle.turn).form
		battle.ui:refuse(slot, slot == "skill" and "No skill points. Use a basic attack to earn one."
			or form and `{battle.defs[battle.turn].name} is already here` or "Already used in this battle")
	end
end

-- Aims at a unit, if the chosen move can be aimed at them. Allies are aimed at first, and helped with the next press.
local function target(id)
	if not battle or findUnit(id).hp <= 0 then return end
	if battle.scene.units[id].side == "enemy" then
		battle.target = id
	elseif choosesAlly() and getAim() == id then
		useMove()
	elseif choosesAlly() then
		battle.friend = id
	end
	if battle.slot then showAim() end
end

-- Aims at the next unit to the right (1) or to the left (-1).
local function targetNext(way)
	local list, current = livingEnemies(), battle.target
	if choosesAlly() then
		list, current, way = {}, getAim(), -way -- they face the camera, so the line runs the other way
		for id in forecast().views do table.insert(list, id) end
		table.sort(list)
	end
	local i = table.find(list, current)
	if i and #list > 1 then target(list[(i - 1 + way) % #list + 1]) end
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
	if choosesAlly() then target(id) else ultimate(id) end
end

local function toggleAuto()
	if not battle then return end
	battle.auto = not battle.auto
	battle.ui:setAuto(battle.auto)
	if battle.auto then
		battle.scene:relax()
		setTurn(nil)
	elseif not playing and battle.state.forecast then -- a hero's turn
		setTurn(battle.state.active)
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
		targetNext(name == "nextTarget" and 1 or -1)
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

-- Light for whoever something good happens to. It comes from the ground around them and leaves the body free: a ring, sparks that
-- rise, and a gleam along their outline.
local function bless(unit, color)
	local ground = (unit.moving and unit.front or unit.spot).Position
	battle.scene:gleam(unit, color:Lerp(WHITE, 0.35))
	Effects.shockwave(ground + Vector3.new(0, 0.2, 0), color, 8, 0.5)
	task.delay(0.45, Effects.rise(ground, color, 4.6))
end

-- Numbers and reactions for everything an action caused. HeroMoves explains reaches and answered, which moves may set in stage.
local function showResults(events, stage)
	local scene, ui = battle.scene, battle.ui
	local action = events[1]
	local colors = Colors(scene.units[action.actor].def)
	local color = colors.color
	local strength = ({ basic = 1, skill = 1.6, special = 1.6, ultimate = 2.4 })[action.slot]
	local power = ({ basic = 1, skill = 2, special = 2, ultimate = 3 })[action.slot]
	local heard, helped = {}, {} -- one of each sound, however many units are hit
	local function sound(name, pitch)
		if heard[name] then return end
		heard[name] = true
		Audio.play(name, pitch)
	end
	local function popup(target, text, textColor, big, tag) ui:popup(target, text, textColor, big and "big", tag) end
	-- What isn't a number. If it is the same for a whole side, it is said only once
	local words = {}
	local function say(target, text, textColor)
		local side = scene.units[target].side
		local word = words[side .. text] or { text = text, color = textColor, targets = {} }
		words[side .. text] = word
		table.insert(word.targets, target)
	end
	local function flush()
		for _, word in words do
			if #word.targets < 3 then
				for _, target in word.targets do ui:popup(target, word.text, word.color, "word") end
			else
				local sum = Vector3.zero
				for _, target in word.targets do sum += scene:headPosition(target) end
				ui:popup(sum / #word.targets + Vector3.new(0, 1.2, 0), word.text, word.color, "all")
			end
		end
		table.clear(words)
	end
	local function show(event)
		local unit = scene.units[event.target]
		local maxHp = findUnit(event.target).maxHp
		local good = event.type == "heal" or event.type == "shield" or event.type == "energy" or event.type == "status" and not event.debuff
		if good and not stage.answered and unit.side == "ally" and event.target ~= action.actor and not helped[event.target] then
			helped[event.target] = true
			scene:cheer(unit)
		end
		if event.type == "damage" and event.guarded then -- the share taken for an ally
			ui:setHealth(event.target, event.hp, maxHp, event.shield)
			popup(event.target, tostring(event.amount), SHARED, false, "SHARED")
			Effects.burst(scene:chest(unit), "glow", SHARED, 12)
			scene:react(unit, SHARED)
		elseif event.type == "damage" then
			sound("hit", event.crit and 0.8 or 1.1)
			ui:setHealth(event.target, event.hp, maxHp, event.shield)
			local text = event.amount .. (event.crit and "!" or "")
			popup(event.target, text, event.crit and GOLD or event.weak and color:Lerp(WHITE, 0.45) or WHITE, event.crit or action.slot == "ultimate", event.weak and "WEAK" or nil)
			Effects.hit(scene:chest(unit), action.element, strength, colors, unit.ground, unit.side == "ally")
			scene:react(unit, color, event.crit and math.max(2, power) or power)
			CameraRig.shake = math.max(CameraRig.shake, event.crit and 1 or 0.35 * strength)
			CameraRig.kick = math.max(CameraRig.kick, math.min(1, event.crit and 1 or 0.45 * strength))
		elseif event.type == "heal" then
			sound("sparkle", 1)
			ui:setHealth(event.target, event.hp, maxHp)
			if event.amount > 0 then popup(event.target, "+" .. event.amount, GREEN) end
			bless(unit, HEAL_LIGHT)
		elseif event.type == "shield" then
			sound("sparkle", 0.7)
			say(event.target, "Shield " .. event.shield, BLUE)
			bless(unit, SHIELD_LIGHT)
		elseif event.type == "energy" then
			sound("sparkle", 1.4)
			say(event.target, "Energy +" .. event.amount, GOLD)
			bless(unit, GOLD)
		elseif event.type == "status" then
			local tint = event.debuff and HURT or GOLD
			if event.name ~= action.name then say(event.target, event.name, tint) end -- or the move's own name already says it
			if event.debuff then
				scene:tint(unit, tint, 0.45, 0.35)
				Effects.burst(unit.ground + Vector3.new(0, 1, 0), "glow", tint, 8)
			else
				bless(unit, GOLD)
			end
		elseif event.type == "cleanse" then
			sound("sparkle", 1.2)
			say(event.target, "Cleansed", WHITE)
			bless(unit, WHITE)
		elseif event.type == "advance" then
			say(event.target, event.atOnce and "Acts again!" or "Next turn sooner", BLUE)
		elseif event.type == "form" then
			setForm(event.target, event.form)
		elseif event.type == "grief" then
			ui:setGrief(event.target, event.grief)
			if unit.form and unit.actor:setGrief(event.grief, event.max) then
				sound("thunder", 0.6)
				say(event.target, "Salvation State", color)
				Effects.shockwave(unit.ground + Vector3.new(0, 0.2, 0), colors.deep, 30, 0.8)
				CameraRig.shake = math.max(CameraRig.shake, 0.8)
			end
		elseif event.type == "revive" then
			sound("chimes", 1)
			scene:revive(event.target)
			ui:setHealth(event.target, event.hp, maxHp)
			say(event.target, "Revived!", GOLD)
			Effects.pillar(unit.ground + Vector3.new(0, 0, 1.6), GOLD, 6, 24, 1) -- behind them
		elseif event.type == "fallen" then
			sound("whoosh", 0.7)
			if unit.form then setForm(event.target, nil) end
			scene:fall(event.target)
			ui:setEnergy(event.target, 0, false)
		end
	end

	local later = {} -- what happens to whom when it gets there
	for _, event in events do
		local unit = event.target and scene.units[event.target]
		if not unit then continue end
		local wait = stage.reaches and stage.reaches(unit) or 0
		if wait <= 0 then
			show(event)
		elseif later[unit] then
			table.insert(later[unit], event)
		else
			later[unit] = { event }
			task.delay(wait, function()
				if not battle or battle.scene ~= scene then return end
				for _, one in later[unit] do show(one) end
				flush()
			end)
		end
	end
	flush()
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
		showResults(events, stage)
		if action.film then return end
		task.delay(0.45, function() -- the interface comes back, unless the next move has begun
			if battle and battle.stage == stage then ui:setAway(false) end
		end)
	end
	battle.stage = stage
	for _, event in events do
		if event.type == "form" then stage.transform = function() setForm(event.target, event.form) end end -- its film chooses when
		if event.type == "revive" then stage.revived = scene.units[event.target] end
	end

	scene:begin(unit)
	CharacterModels.quiet = true
	if not action.film then
		local struck = {} -- only their bars stay
		for _, id in action.targets do struck[id] = true end
		ui:setAway(true, struck)
	end
	local own = HeroMoves[unit.def.id] or EnemyMoves[unit.def.id]
	local ok, message = xpcall(function()
		if action.film then
			if action.slot == "ultimate" then ui:setEnergy(action.actor, 0, true) end
			ui:setCinematic(true)
			if action.quick then
				local short = own and own.quick or {}
				FilmKit.quick(stage, short[action.slot] or Ultimates.quick, short.ready and short.ready[action.slot])
			else
				local film = own and own[action.slot] or Ultimates[unit.def.id]
				film(stage)
				FilmKit.ending(stage)
			end
			return
		end
		if not isHero then ui:announce(action.name, Color3.fromRGB(255, 175, 175)) end
		local move = own and own[action.slot] or Ultimates.quick
		move(stage)
	end, debug.traceback)
	if not ok then
		warn("Battle animation error: " .. message)
		if action.film then FilmKit.ending(stage) end
	end
	stage.land() -- in case the animation stopped before it connected
	ui:setCinematic(false)
	CharacterModels.quiet = false
end

local handlers = {}

function handlers.Start(data)
	local defs, models = {}, { Models.Props, Strokes.samples() }
	for i, id in data.team do
		defs["ally" .. i] = Characters[id]
		table.insert(models, Models.Heroes[id])
		for form in Characters[id].forms or {} do table.insert(models, Models[form]) end
		for _, name in Characters[id].props or {} do table.insert(models, Models[name]) end
	end
	for i, id in data.enemies do defs["enemy" .. i] = Enemies[id] end
	if BattleController.onBusy then BattleController.onBusy(true) end
	Audio.startMusic()
	ScreenFx.flash(WHITE, 0.7, 1, true)
	local scene = BattleScene.new(data.team, data.enemies)
	Warmup.keep(models, CFrame.new(scene.CENTER - Vector3.yAxis * 3), scene.folder) -- under the ground
	battle = { scene = scene, defs = defs, state = data.state, auto = false }
	battle.ui = BattleUI.new(defs, data.state, scene, {
		act = act, ultimate = ultimate, tapCard = tapCard, target = target, auto = toggleAuto, settings = openSettings,
	})
	battle.input = BattleInput.bind(onKey)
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
		battle.scene:stepUp(active.id)
		if not battle.auto then setTurn(active.id) end
	else
		battle.scene:sendHome()
		battle.scene:cameraWide()
	end
end

function handlers.Events(data)
	setTurn(nil)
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
	setTurn(nil)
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
		ScreenFx.flash(WHITE, 0.7, 1, true)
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
