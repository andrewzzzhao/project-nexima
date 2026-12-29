-- Plays back what the server decided, and sends the player's choices to it.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Characters = require(Data.Characters)
local Colors = require(Data.Colors)
local Enemies = require(Data.Enemies)
local Ambush = require(script.Parent.Ambush)
local Audio = require(script.Parent.Audio)
local BattleInput = require(script.Parent.BattleInput)
local BattleScene = require(script.Parent.BattleScene)
local BattleUI = require(script.Parent.BattleUI)
local CameraRig = require(script.Parent.CameraRig)
local CardReveal = require(script.Parent.CardReveal)
local CardStrip = require(script.Parent.CardStrip)
local CharacterModels = require(script.Parent.CharacterModels)
local Effects = require(script.Parent.Effects)
local EnemyMoves = require(script.Parent.EnemyMoves)
local FilmKit = require(script.Parent.FilmKit)
local HeroMoves = require(script.Parent.HeroMoves)
local Menus = require(script.Parent.Menus)
local Moves = require(script.Parent.Moves)
local PlayerState = require(script.Parent.PlayerState)
local ScreenFx = require(script.Parent.ScreenFx)
local SettingsMenu = require(script.Parent.SettingsMenu)
local Strokes = require(script.Parent.Strokes)
local UIKit = require(script.Parent.UIKit)
local Warmup = require(script.Parent.Warmup)

local Models = ReplicatedStorage.Shared.Models
local BattleController = { onBusy = nil } -- onBusy(true/false) is called when a battle starts and ends

local WHITE, INK = Color3.new(1, 1, 1), UIKit.INK
local GOLD = Color3.fromRGB(255, 224, 120)
local GREEN = Color3.fromRGB(140, 255, 175)
local BLUE = Color3.fromRGB(150, 215, 255)
local HURT, SHARED = Color3.fromRGB(255, 130, 165), Color3.fromRGB(205, 175, 240) -- debuffs, and damage taken for someone else
local HEAL_LIGHT = Color3.fromRGB(60, 225, 120) -- deeper, since light effects brighten
local PATIENCE, DRAWN = 1.5, 0.15 -- seconds to wait at most until everything has its texture, before a battle can be seen, and at least
local DOWNFALL = 2 -- seconds from the last look at the enemies until all of them are only light
local PHASE_TIME, RESCUE_TIME = 1.7, 1.3 -- a little less than the server waits for them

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
	Audio.play("ui.confirm")
	battle.scene:launch()
	battle.ui:launch(slot)
	setTurn(nil)
	PlayerState.ask(slot, nil, aim)
end

local function act(slot)
	if not battle or not battle.turn then return end
	if slot == battle.slot then
		useMove()
	elseif battle.state.forecast[slot] then
		Audio.play(slot == "basic" and "click" or "battle.aim")
		choose(slot)
	else
		local form = findUnit(battle.turn).form
		Audio.play("ui.deny")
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
	Audio.play("battle.target")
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
		Audio.play("ui.confirm", 1.2)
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
	Audio.play("click", battle.auto and 1.1 or 0.9)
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
local function setForm(id, formId, atOnce)
	local unit = battle.scene.units[id]
	local form = formId and unit.own.def.forms[formId]
	if unit.form == form then return end
	battle.scene:setForm(unit, form, atOnce)
	if not battle.won then Audio.scene(battle.scene:nightfall() and "night" or "battle", 2) end
	if not battle.filming then FilmKit.sky(battle.scene, atOnce and 0 or 0.8) end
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
	-- What isn't a number. If it is the same for all enemies, it is said only once. Over the team everyone has their own, one
	-- after the other
	local words = {}
	local function say(target, text, textColor)
		local side = scene.units[target].side
		local word = words[side .. text] or { text = text, color = textColor, targets = {} }
		words[side .. text] = word
		table.insert(word.targets, target)
	end
	local function flush()
		for _, word in words do
			table.sort(word.targets)
			if #word.targets > 2 then
				task.delay(0.15, ui.proclaim, ui, word.text, word.color)
			else
				for i, target in word.targets do task.delay(0.1 + i * 0.05, ui.popup, ui, target, word.text, word.color, "word") end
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
			sound("hit.soft")
			ui:setHealth(event.target, event.hp, maxHp, event.shield)
			popup(event.target, tostring(event.amount), SHARED, false, "SHARED")
			Effects.burst(scene:chest(unit), "glow", SHARED, 12)
			scene:react(unit, SHARED)
		elseif event.type == "damage" then
			if unit.side == "enemy" and event.amount > (battle.best and battle.best.amount or 0) then
				battle.best = { amount = event.amount, def = scene.units[action.actor].def, name = action.name }
			end
			sound("hit." .. action.element, event.crit and 0.9 or 1.05)
			if event.crit then sound("hit.crit") end
			ui:setHealth(event.target, event.hp, maxHp, event.shield)
			local text = event.amount .. (event.crit and "!" or "")
			popup(event.target, text, event.crit and GOLD or event.weak and color:Lerp(WHITE, 0.45) or WHITE, event.crit or action.slot == "ultimate", event.weak and "WEAK" or nil)
			Effects.hit(scene:chest(unit), action.element, strength, colors, unit.ground, unit.side == "ally", stage.unit.spot.Position + Vector3.new(0, 3, 0))
			scene:react(unit, color, event.crit and math.max(2, power) or power, action.element)
			CameraRig.shake = math.max(CameraRig.shake, event.crit and 1 or 0.35 * strength)
			CameraRig.kick = math.max(CameraRig.kick, math.min(1, event.crit and 1 or 0.45 * strength))
		elseif event.type == "heal" then
			sound("heal")
			ui:setHealth(event.target, event.hp, maxHp)
			if event.amount > 0 then popup(event.target, "+" .. event.amount, GREEN) end
			bless(unit, HEAL_LIGHT)
		elseif event.type == "shield" then
			sound("shield")
			popup(event.target, tostring(event.shield), BLUE, false, "SHIELD")
			bless(unit, color)
		elseif event.type == "energy" then
			sound("energy")
			popup(event.target, "+" .. event.amount, GOLD, false, "ENERGY")
			bless(unit, GOLD)
		elseif event.type == "status" then
			local tint = event.debuff and HURT or GOLD
			sound(event.debuff and "debuff" or "buff")
			if event.name ~= action.name then say(event.target, event.name, tint) end -- or the move's own name already says it
			if event.debuff then
				task.delay(0.28, scene.gleam, scene, unit, tint) -- after the light of the blow
				Effects.burst(unit.ground + Vector3.new(0, 1, 0), "glow", tint, 5, 0.6)
			else
				bless(unit, GOLD)
			end
		elseif event.type == "cleanse" then
			sound("cleanse")
			say(event.target, "Cleansed", WHITE)
			bless(unit, WHITE)
		elseif event.type == "advance" then
			say(event.target, event.atOnce and "Acts again!" or "Next turn sooner", BLUE)
		elseif event.type == "form" then
			setForm(event.target, event.form)
		elseif event.type == "grief" then
			ui:setGrief(event.target, event.grief)
			if unit.form and unit.actor:setGrief(event.grief, event.max) then
				sound("chain.salvation")
				say(event.target, "Salvation State", color)
				Effects.shockwave(unit.ground + Vector3.new(0, 0.2, 0), colors.deep, 30, 0.8)
				CameraRig.shake = math.max(CameraRig.shake, 0.8)
			end
		elseif event.type == "revive" then
			sound("revive")
			scene:revive(event.target)
			ui:setHealth(event.target, event.hp, maxHp)
			say(event.target, "Revived!", GOLD)
			Effects.pillar(unit.ground + Vector3.new(0, 0, 1.6), GOLD, 6, 24, 1) -- behind them
		elseif event.type == "fallen" then
			sound("battle.fall")
			if unit.form then setForm(event.target, nil) end
			scene:fall(event.target)
			ui:setEnergy(event.target, 0, false)
		end
	end

	local later, after = {}, {} -- what happens to whom when it gets there, and once the film is over
	for _, event in events do
		local unit = event.target and scene.units[event.target]
		if not unit then continue end
		local wait = stage.reaches and stage.reaches(unit) or 0
		if action.film and unit.form then -- no words on a giant in her own film
			table.insert(after, event)
		elseif wait <= 0 then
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
	if #after > 0 then
		function stage.after()
			for _, event in after do show(event) end
			flush()
		end
	end
	if not action.film then
		local struck = {}
		for _, event in events do
			if event.type == "damage" then table.insert(struck, scene.units[event.target]) end
		end
		scene:startle(struck, stage.unit)
	end
end

-- The battle is won: behind a star that flies past the lens everyone becomes themselves again. Then they pose, and whoever struck
-- last stands in front.
local function celebrate(winner)
	battle.won = os.clock()
	setTurn(nil)
	battle.ui:setCinematic(true)
	Audio.scene("quiet", 0.4)
	Audio.play("victory")
	local colors = Colors(winner.own.def)
	ScreenFx.sweep({ colors.deep, colors.color, colors.color:Lerp(WHITE, 0.8) }, function()
		local returned = {}
		for id, unit in battle.scene.units do
			if not unit.form then continue end
			setForm(id, nil, true)
			table.insert(returned, unit)
		end
		battle.scene:victory(winner, returned)
	end)
end

-- A guardian's second phase begins: everyone stops and looks at them.
local function showPhase(event)
	local scene, ui = battle.scene, battle.ui
	local unit = scene.units[event.target]
	local color, spot, tall = unit.def.look.glow, unit.spot, unit.height
	ui:setCinematic(true)
	-- In front of the place where a hero with a turn stands, so that nobody is before the camera
	local function view(side, far) return { spot * Vector3.new(tall * side, 1.5, -far), spot * Vector3.new(0, tall * 0.62, 0), 58 } end
	scene:pan("behind", view(0.35, 17), view(0.2, 13.5), PHASE_TIME, Enum.EasingStyle.Quint)
	Audio.play("battle.phase")
	unit.actor:play("taunt")
	Effects.gather(scene:chest(unit), color, 11, 0.45)
	task.wait(0.5)
	ui:setHealth(event.target, event.hp, findUnit(event.target).maxHp, event.shield)
	ui:proclaim(event.name, color:Lerp(WHITE, 0.35))
	CameraRig.shake = math.max(CameraRig.shake, 1)
	scene:gleam(unit, color)
	Effects.shockwave(unit.ground + Vector3.new(0, 0.2, 0), color, 34, 0.9)
	Effects.dustRing(unit.ground, 7, 1.2, 16)
	Effects.pillar(unit.ground - spot.LookVector * 2, color, 7, 30, 1.1)
	Effects.burst(scene:chest(unit), "sparkle", color, 26, 1.4)
	task.wait(PHASE_TIME - 0.5)
	ui:setCinematic(false)
	ui:setAway(false)
end

-- A team card brings back the hero who has just fallen.
local function showRescue(event)
	local scene, ui = battle.scene, battle.ui
	local unit = scene.units[event.target]
	scene:cameraAllies(unit)
	Audio.play("revive")
	scene:revive(event.target)
	ui:setHealth(event.target, event.hp, findUnit(event.target).maxHp)
	ui:proclaim("The Last Lighthouse", GOLD)
	Effects.pillar(unit.ground + Vector3.new(0, 0, 1.6), GOLD, 6, 24, 1)
	bless(unit, GOLD)
	task.wait(RESCUE_TIME)
	ui:setAway(false)
end

-- What comes after a move, by the kind of its last event
local AFTER = { phase = showPhase, rescue = showRescue }

local function playAction(events, won)
	local action = events[1]
	local scene, ui = battle.scene, battle.ui
	local unit, main = scene.units[action.actor], scene.units[action.main]
	local colors = Colors(unit.def)
	local isHero = unit.side == "ally"
	local targets = {}
	for _, id in action.targets do table.insert(targets, scene.units[id]) end

	local after = AFTER[events[#events].type]
	local whole = action.film and not action.quick -- a film that shows its end itself
	local landed -- when
	local stage = {
		scene = scene, screen = ui.gui, unit = unit, main = main, targets = targets, slot = action.slot, name = action.name,
		element = action.element, color = colors.color, deep = colors.deep, salvation = action.salvation,
		foes = scene:standing(isHero and "enemy" or "ally"), allies = scene:standing(unit.side), last = isHero and won, lingers = true,
	}
	function stage.land()
		if landed then return end
		landed = os.clock()
		if stage.last then scene.over = true end
		showResults(events, stage)
		if stage.last then
			if stage.lingers and not whole then task.delay(0.06, Moves.linger, stage) end
		elseif not action.film and not stage.encore and not after then
			task.delay(0.45, stage.close)
		end
	end
	function stage.close() -- the interface comes back, unless the battle is won or the next move has begun
		if battle and battle.stage == stage and not stage.last then ui:setAway(false) end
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
			battle.filming = whole -- its end sets the sky
			if action.slot == "ultimate" then ui:setEnergy(action.actor, 0, true) end
			ui:setCinematic(true)
			if action.quick then
				FilmKit.quick(stage, own.quick[action.slot], own.quick.ready and own.quick.ready[action.slot])
			else
				own[action.slot](stage)
				FilmKit.ending(stage)
			end
			return
		end
		if not isHero then ui:announce(action.name, Color3.fromRGB(255, 175, 175)) end
		own[action.slot](stage)
	end, debug.traceback)
	if not ok then
		warn("Battle animation error: " .. message)
		if action.film then FilmKit.ending(stage) end
	end
	battle.filming = false
	stage.land() -- in case the animation stopped before it connected
	if stage.after and not stage.last then stage.after() end
	if stage.encore and not stage.last then stage.close() end
	CharacterModels.quiet = false
	if stage.last then
		if not whole then task.wait(math.max(0.2, (stage.parted or landed + 0.2) + DOWNFALL - os.clock())) end
		celebrate(unit)
	else
		ui:setCinematic(false)
		if after then after(events[#events]) end
	end
end

local handlers = {}

-- Before a battle can be seen, everything in it needs its picture. What was loaded when the game began only has to be drawn once.
local function awaitPictures(things)
	local loaded, since = CharacterModels.ready, os.clock()
	if not loaded then task.spawn(function()
		ContentProvider:PreloadAsync(things)
		loaded = true
	end) end
	repeat task.wait() until os.clock() > since + (loaded and DRAWN or PATIENCE)
end

function handlers.Start(data)
	local defs, models = {}, { Models.Props, Models.Enemies, Strokes.samples() }
	for i, id in data.team do
		defs["ally" .. i] = Characters[id]
		table.insert(models, Models.Heroes[id])
		for form in Characters[id].forms or {} do table.insert(models, Models[form]) end
		for _, name in Characters[id].props or {} do table.insert(models, Models[name]) end
	end
	for i, id in data.enemies do defs["enemy" .. i] = Enemies[id] end
	if BattleController.onBusy then BattleController.onBusy(true) end
	-- The star that closes the picture comes out of the first blow, and whoever it hit waits behind it. The battle is built in
	-- pieces, so that the screen keeps moving
	local colors = Colors(defs.ally1)
	Audio.prepare(true, data.team, data.enemies)
	local blow = Ambush.play(data.team[1])
	Audio.play("battle.start")
	ScreenFx.close({ colors.color, colors.deep, INK }, 0.32, { at = blow and blow.at, def = blow and Enemies[blow.id] or defs.enemy1 })
	if blow then blow.clear() end
	Audio.scene("battle", 0.8)
	task.wait()
	local scene = BattleScene.new(data.team, data.enemies)
	task.wait()
	Warmup.keep(models, CFrame.new(scene.CENTER - Vector3.yAxis * 3), scene.folder) -- under the ground
	for _, unit in scene.units do
		local doubles = (HeroMoves[unit.def.id] or EnemyMoves[unit.def.id]).doubles
		if doubles then Effects.prepare(unit.actor.model, doubles, scene.BELOW, scene.folder) end
	end
	task.wait()
	battle = { scene = scene, defs = defs, state = data.state, auto = false, turns = 0 } -- turns: how many the heroes had
	battle.ui = BattleUI.new(defs, data.state, scene, {
		act = act, ultimate = ultimate, tapCard = tapCard, target = target, auto = toggleAuto, settings = openSettings,
	})
	battle.input = BattleInput.bind(onKey)
	scene:setActive(nil)
	battle.ui:setCinematic(true)
	awaitPictures({ scene.folder, battle.ui.gui })

	-- The camera passes the enemies, the team comes running, and then both sides are in view
	ScreenFx.bars(true)
	ScreenFx.open({ INK, colors.deep, colors.color }, 0.5)
	battle.ui:showPlace(data.stage)
	CardStrip(battle.ui.root, data.cards)
	for _, id in data.enemies do
		if Enemies[id].look then battle.ui:introduce(Enemies[id], 1.45) end
	end
	task.wait(scene:cameraIntro())
	scene:enter()
	task.wait(1)
	ScreenFx.bars(false)
	scene:faceOff(0.85)
	task.wait(0.2) -- a breath before the interface comes
	battle.ui:setCinematic(false)
	task.wait(0.3)
	keepTargetValid()
end

function handlers.Turn(data)
	showState(data.state)
	keepTargetValid()
	local active = findUnit(data.state.active)
	if active.side == "ally" then
		battle.scene:stepUp(active.id)
		if not battle.auto then
			Audio.play("turn.hero")
			setTurn(active.id)
		end
	else
		battle.scene:setActive(active.id)
		battle.scene:sendHome()
		battle.scene:cameraWide()
	end
end

function handlers.Events(data)
	setTurn(nil)
	local action = data.events[1]
	if battle.scene.units[action.actor].side == "ally" and action.slot ~= "ultimate" then battle.turns += 1 end
	playAction(data.events, data.state.winner == "ally")
	if battle.won then return end
	showState(data.state)
	-- An ultimate can interrupt a hero's turn, so hand the turn back afterwards.
	local active = data.state.active and findUnit(data.state.active)
	if active and active.side == "ally" and not data.state.winner then
		handlers.Turn({ state = data.state })
	end
end

function handlers.End(data)
	local ended = battle
	local scene = ended.scene
	if data.won then
		if not ended.won then celebrate(scene:standing("ally")[1]) end
		task.wait(math.max(0, ended.won + 0.8 - os.clock()))
	else
		task.wait(0.5)
		setTurn(nil)
		for id, unit in scene.units do
			if unit.form then setForm(id, nil) end
		end
		Audio.scene("quiet", 0.8)
		Audio.play("defeat")
		scene:setActive(nil)
		scene:cameraEnemies()
	end
	local function leave()
		Audio.play("battle.leave")
		ScreenFx.close({ data.won and GOLD or HURT, UIKit.PANEL, INK }, 0.32)
		if battle == ended then battle = nil end
		ended.input:Destroy()
		ended.ui:destroy()
		scene:destroy()
		PlayerState.ask("leave")
		if BattleController.onBusy then BattleController.onBusy(false) end
		Audio.scene("hub", 2)
		task.wait(0.1)
		ScreenFx.open({ INK, UIKit.PANEL, data.won and GOLD or HURT }, 0.55)
	end
	local found = data.progress and data.progress.drops[1]
	ended.ui:showResult({ won = data.won, rewards = data.rewards, progress = data.progress, best = ended.best, turns = ended.turns }, function()
		if found and found.kind == "Card" then CardReveal(ended.ui.root, found, leave) else leave() end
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
