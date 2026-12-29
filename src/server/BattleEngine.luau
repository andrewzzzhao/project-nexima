--[[
Battle rules only: no Instances, waiting or networking, so it can be tested on its own.

Turn order: every unit has a distance of 10000 / speed to its next turn, and the smallest goes first.
Faster units therefore act first and also act more often.

Every action returns a list of events for the client to play back.
]]
local BattleEngine = {}
BattleEngine.__index = BattleEngine

BattleEngine.MAX_TEAM = 4
local MAX_ENERGY = 100
local START_POINTS, MAX_POINTS = 3, 5
local ENERGY_GAIN = { basic = 20, skill = 30, special = 10 }
local ENERGY_WHEN_HIT, ENERGY_WHEN_GUARDING = 10, 5
local WEAKNESS_BONUS = 0.3
local CRIT_CHANCE, CRIT_BONUS = 0.1, 0.5
local TURN_DISTANCE = 10000
-- Weight of Grief (heroes with def.grief, which is the most they can carry)
local GRIEF_PER_HIT = 1 -- when an ally is hit or weakened
local DEBUFF_SORROW = 60 -- a debuff counts as this much absorbed damage
local SKILL_EVERY = 3 -- turns of an enemy

-- config: { team = {characterDef}, enemies = {enemyDef}, random = () -> number in [0, 1), start = what the team cards give }
-- A characterDef that went through Awakenings.apply also has bonus, start and specials.
function BattleEngine.new(config)
	assert(#config.team >= 1 and #config.team <= BattleEngine.MAX_TEAM, "A team needs 1 to 4 characters")
	assert(#config.enemies >= 1, "A battle needs at least one enemy")

	local self = setmetatable({
		units = {},
		byId = {},
		skillPoints = START_POINTS,
		active = nil,
		winner = nil,
		allyCount = #config.team,
		random = config.random or math.random,
	}, BattleEngine)

	local function add(def, side, index)
		local start = def.start or {}
		local hp = math.round(def.stats.hp * (1 + (def.bonus and def.bonus.hp or 0)))
		local unit = {
			id = side .. index,
			side = side,
			index = index,
			def = def,
			hp = hp,
			maxHp = hp,
			shield = 0,
			energy = start.energy or 0,
			specialsLeft = def.specials or 1,
			statuses = {},
			turnsTaken = 0,
			grief = start.grief or 0,
			absorbed = 0, -- damage taken by the team since this hero's last ultimate, for heroes who carry grief
		}
		table.insert(self.units, unit)
		self.byId[unit.id] = unit
		unit.distance = TURN_DISTANCE / self:getStat(unit, "speed")
	end
	for i, def in config.team do add(def, "ally", i) end
	for i, def in config.enemies do add(def, "enemy", i) end

	local gift = config.start or { energy = 0, points = 0, shield = 0, rescue = 0 }
	self.skillPoints = math.min(MAX_POINTS, self.skillPoints + gift.points)
	self.rescue = gift.rescue -- the share of HP with which the first hero who falls gets up again
	for _, unit in self:living("ally") do
		unit.energy = math.min(MAX_ENERGY, unit.energy + gift.energy)
		unit.shield = math.max(unit.shield, math.round(unit.maxHp * gift.shield))
		local start = unit.def.start or {}
		self.skillPoints = math.min(MAX_POINTS, self.skillPoints + (start.points or 0))
		if start.shield then
			local amount = math.round(self:getStat(unit, "attack") * start.shield.atk + start.shield.flat)
			for _, other in start.shield.team and self:living("ally") or { unit } do
				other.shield = math.max(other.shield, amount)
			end
		end
	end
	return self
end

---- Reading state

-- Stat bonuses add together. "damage" and "crit" have no base value, so they return just the bonus.
function BattleEngine:getStat(unit, stat)
	local bonus = unit.def.bonus and unit.def.bonus[stat] or 0
	if stat == "damage" then bonus += unit.grief * (unit.def.griefDamage or 0) end
	for _, status in unit.statuses do
		bonus += (status.stats and status.stats[stat]) or 0
	end
	if stat == "damage" or stat == "crit" then
		return bonus
	end
	return math.max(1, unit.def.stats[stat] * (1 + bonus))
end

-- The name of the form a hero has transformed into, and its status. Nil if they are themselves.
function BattleEngine:getForm(unit)
	for _, status in unit.statuses do
		if status.form then return status.form, status end
	end
	return nil
end

function BattleEngine:getElement(unit)
	local form = self:getForm(unit)
	return form and unit.def.forms[form].element or unit.def.element
end

-- A form's special is the transformation itself, so it can't be used again before the form ends.
function BattleEngine:canUseSpecial(unit)
	return unit.specialsLeft > 0 and not self:getForm(unit)
end

local function firstDebuff(unit)
	for i, status in unit.statuses do
		if status.debuff then return i, status end
	end
	return nil
end

function BattleEngine:getAbility(unit, slot)
	for i = #unit.statuses, 1, -1 do
		local replaced = unit.statuses[i].abilities
		if replaced and replaced[slot] then
			return replaced[slot]
		end
	end
	return unit.def.abilities[slot]
end

function BattleEngine:living(side)
	local list = {}
	for _, unit in self.units do
		if unit.side == side and unit.hp > 0 then
			table.insert(list, unit)
		end
	end
	return list
end

local function goesBefore(distanceA, a, distanceB, b, speedA, speedB)
	if math.abs(distanceA - distanceB) > 1e-6 then return distanceA < distanceB end
	if speedA ~= speedB then return speedA > speedB end
	if a.side ~= b.side then return a.side == "ally" end
	return a.index < b.index
end

function BattleEngine:_pickNext(distances)
	local best
	for _, unit in self.units do
		if unit.hp > 0 and (not best or goesBefore(
			distances[unit], unit, distances[best], best,
			self:getStat(unit, "speed"), self:getStat(best, "speed"))) then
			best = unit
		end
	end
	return best
end

-- How far away a unit's next turn is when one has just ended.
function BattleEngine:_fullDistance(unit) return TURN_DISTANCE / self:getStat(unit, "speed") * (1 - (unit.hurry or 0)) end

-- Ids of the current actor and the ones after it.
function BattleEngine:previewOrder(count)
	local distances, order = {}, {}
	for _, unit in self.units do distances[unit] = unit.distance end
	if self.active and self.active.hp > 0 then
		table.insert(order, self.active.id)
		distances[self.active] = self:_fullDistance(self.active)
	end
	while #order < count do
		local unit = self:_pickNext(distances)
		if not unit then break end
		local passed = distances[unit]
		for other in distances do distances[other] -= passed end
		distances[unit] = TURN_DISTANCE / self:getStat(unit, "speed")
		table.insert(order, unit.id)
	end
	return order
end

-- What a forecast notes down about a unit for each kind of event.
local FORESEEN = {
	damage = function(seen, event) seen.damage, seen.falls = (seen.damage or 0) + event.amount, event.hp == 0 or nil end,
	heal = function(seen, event) seen.heal = (seen.heal or 0) + event.amount end,
	revive = function(seen, event) seen.heal = event.hp end,
	shield = function(seen, event) seen.shield = event.shield end,
	energy = function(seen, event) seen.energy = event.amount end,
	status = function() end, -- only that it is reached
}

-- What every move that the hero whose turn it is can use now would do, for a preview: { [slot] = { aim, views } }. views is
-- { [unit it is aimed at] = { [unit it reaches] = what is noted down } }, and aim is where it goes if nobody is chosen. It
-- is tried out on a copy of the battle, without any critical hits.
function BattleEngine:forecast()
	local source, plans = self.active, {}
	for _, slot in { "basic", "skill", "special" } do
		if (slot == "skill" and self.skillPoints < 1) or (slot == "special" and not self:canUseSpecial(source)) then continue end
		local ability = self:getAbility(source, slot)
		local usual = self:_resolveTargets(source, ability)
		local aims = (usual.side ~= source.side or ability.target == "ally") and self:living(usual.side) or { usual }
		local views = {}
		for _, aim in aims do
			local twin, view = self:_copy(), {}
			for _, event in twin:_perform(twin.active, slot, aim.id) do
				local note = FORESEEN[event.type]
				if event.type == "action" then
					for _, id in event.targets do view[id] = {} end
				elseif note then
					view[event.target] = view[event.target] or {}
					note(view[event.target], event)
				end
			end
			views[aim.id] = view
		end
		plans[slot] = { aim = usual.id, views = views }
	end
	return plans
end

-- The same battle once more, for trying something out in it. Its luck never brings a critical hit.
function BattleEngine:_copy()
	local twin = setmetatable(table.clone(self), BattleEngine)
	twin.units, twin.byId, twin.random = {}, {}, function() return 1 end
	for i, unit in self.units do
		local other = table.clone(unit)
		other.statuses = table.clone(unit.statuses)
		twin.units[i], twin.byId[unit.id] = other, other
		if unit == self.active then twin.active = other end
	end
	return twin
end

function BattleEngine:snapshot()
	local units = {}
	for _, unit in self.units do
		local statuses = {}
		for _, status in unit.statuses do
			if status.turns == math.huge then continue end -- the second phase of a guardian is told apart
			table.insert(statuses, { id = status.id, turns = status.turns, stats = status.stats, guarded = status.redirect ~= nil, form = status.form })
		end
		local form, formStatus = self:getForm(unit)
		table.insert(units, {
			id = unit.id, side = unit.side, index = unit.index,
			hp = unit.hp, maxHp = unit.maxHp, shield = unit.shield,
			energy = unit.energy, maxEnergy = MAX_ENERGY,
			specialUsed = not self:canUseSpecial(unit), specialsLeft = unit.specialsLeft, statuses = statuses,
			form = form, formTurns = formStatus and formStatus.turns,
			grief = unit.def.grief and unit.grief, maxGrief = unit.def.grief,
			phase = unit.phase,
		})
	end
	return {
		units = units,
		skillPoints = self.skillPoints,
		maxSkillPoints = MAX_POINTS,
		active = self.active and self.active.id,
		order = self:previewOrder(7),
		winner = self.winner,
		forecast = self.active and self.active.side == "ally" and not self.winner and self:forecast() or nil,
	}
end

---- Applying effects

function BattleEngine:_checkWinner()
	if self.winner then return end
	if #self:living("enemy") == 0 then
		self.winner = "ally"
	elseif #self:living("ally") == 0 then
		self.winner = "enemy"
	end
end

function BattleEngine:_gainEnergy(unit, amount)
	if unit.side == "ally" and unit.hp > 0 then
		unit.energy = math.min(MAX_ENERGY, unit.energy + amount)
	end
end

-- Weight of Grief: a hero who carries it takes on stacks and remembers how much was suffered.
function BattleEngine:_grieve(events, unit, stacks, sorrow)
	if not unit.def.grief or unit.hp <= 0 then return end
	unit.absorbed += sorrow
	local grief = math.min(unit.def.grief, unit.grief + stacks)
	if grief ~= unit.grief then
		unit.grief = grief
		table.insert(events, { type = "grief", target = unit.id, grief = grief, max = unit.def.grief })
	end
end

-- Something bad happened to someone on this side.
function BattleEngine:_mourn(events, side, sorrow)
	for _, unit in self:living(side) do self:_grieve(events, unit, GRIEF_PER_HIT, sorrow) end
end

-- Takes HP, through the shield first.
function BattleEngine:_hurt(events, target, amount, event)
	local absorbed = math.min(target.shield, amount)
	target.shield -= absorbed
	target.hp = math.max(0, target.hp - (amount - absorbed))
	event.type, event.target, event.amount, event.hp, event.shield = "damage", target.id, amount, target.hp, target.shield
	table.insert(events, event)
	if target.hp == 0 then
		target.statuses = {} -- this also ends a transformation
		target.shield, target.energy, target.grief, target.absorbed = 0, 0, 0, 0
		table.insert(events, { type = "fallen", target = target.id })
	end
end

-- The hero who takes a share of the damage meant for this unit, and how much.
function BattleEngine:_guard(target)
	for _, status in target.statuses do
		local guard = status.redirect and self.byId[status.source]
		if guard and guard ~= target and guard.hp > 0 then return guard, status.redirect end
	end
	return nil, 0
end

-- mult is a multiplier of ATK, flat is added on top. Returns the damage dealt.
function BattleEngine:_damage(events, source, target, mult, flat)
	if target.hp <= 0 then return 0 end
	local isWeak = table.find(target.def.weaknesses or {}, self:getElement(source)) ~= nil
	local isCrit = self.random() < CRIT_CHANCE + self:getStat(source, "crit")

	-- All damage bonuses are added together first, then applied once.
	local bonus = self:getStat(source, "damage")
	if isWeak then bonus += WEAKNESS_BONUS end
	if isCrit then bonus += CRIT_BONUS end

	local reduction = 100 / (100 + self:getStat(target, "defense"))
	local amount = math.max(1, math.round((self:getStat(source, "attack") * mult + (flat or 0)) * (1 + bonus) * reduction))
	local guard, share = self:_guard(target)
	-- The guard never takes the blow that would knock them out.
	local guarded = guard and math.min(math.round(amount * share), guard.hp + guard.shield - 1) or 0
	self:_gainEnergy(target, ENERGY_WHEN_HIT)
	self:_hurt(events, target, math.max(1, amount - guarded), { weak = isWeak, crit = isCrit })
	if guarded > 0 then
		self:_gainEnergy(guard, ENERGY_WHEN_GUARDING)
		self:_hurt(events, guard, guarded, { guarded = true })
	end
	self:_mourn(events, target.side, amount)
	return amount
end

function BattleEngine:_heal(events, target, amount)
	if target.hp <= 0 then return end
	local healed = math.min(math.round(amount), target.maxHp - target.hp)
	target.hp += healed
	table.insert(events, { type = "heal", target = target.id, amount = healed, hp = target.hp })
end

function BattleEngine:_shield(events, target, amount)
	if target.hp <= 0 then return end
	target.shield = math.max(target.shield, math.round(amount)) -- shields don't stack
	table.insert(events, { type = "shield", target = target.id, shield = target.shield })
end

-- Changes a unit's statuses with their way to the next turn kept in proportion, so a new speed counts at once.
function BattleEngine:_changeStatuses(unit, change)
	local before = self:getStat(unit, "speed")
	change(unit.statuses)
	unit.distance *= before / self:getStat(unit, "speed")
end

function BattleEngine:_addStatus(events, source, target, effect)
	if target.hp <= 0 or (effect.redirect and target == source) then return end -- nobody guards themselves
	local debuff = false
	for _, amount in effect.stats or {} do debuff = debuff or amount < 0 end
	self:_changeStatuses(target, function(statuses)
		for i, status in statuses do
			if status.id == effect.id then
				table.remove(statuses, i)
				break
			end
		end
		table.insert(statuses, {
			id = effect.id, name = effect.name, turns = effect.turns, stats = effect.stats, debuff = debuff,
			abilities = effect.abilities, form = effect.form, redirect = effect.redirect, source = source.id,
			fresh = target == self.active, -- the turn it is cast on doesn't use up a turn
		})
	end)
	if effect.form then
		table.insert(events, { type = "form", target = target.id, form = effect.form })
	else
		table.insert(events, { type = "status", target = target.id, name = effect.name, debuff = debuff })
	end
	if debuff then self:_mourn(events, target.side, DEBUFF_SORROW) end
end

-- Effects describe who they hit from the user's side: an enemy's "enemy" is one of the allies.
function BattleEngine:_resolveTargets(source, ability, targetId)
	local foeSide = source.side == "ally" and "enemy" or "ally"
	local foes, friends = self:living(foeSide), self:living(source.side)
	local kind = ability.target
	local chosen = targetId and self.byId[targetId]

	if kind == "self" then return source, { source } end
	if kind == "allEnemies" then return chosen and table.find(foes, chosen) and chosen or foes[1], foes end
	if kind == "allAllies" then return source, friends end
	if kind == "ally" then
		if not (chosen and chosen.side == source.side and chosen.hp > 0) then
			chosen = self:_mostHurt(friends)
		end
		return chosen, { chosen }
	end
	if not (chosen and chosen.side == foeSide and chosen.hp > 0) then
		chosen = foes[1]
	end
	if kind == "blast" then
		local list = {}
		for _, unit in foes do
			if math.abs(unit.index - chosen.index) <= 1 then table.insert(list, unit) end
		end
		return chosen, list
	end
	return chosen, { chosen }
end

function BattleEngine:_mostHurt(units)
	local best
	for _, unit in units do
		if not best or unit.hp / unit.maxHp < best.hp / best.maxHp then best = unit end
	end
	return best
end

-- What each kind of effect does to one target. move is what all effects of a move share: { main, attack, dealt, grief, absorbed, salvation }
local EFFECTS = {}

function EFFECTS.damage(self, events, source, target, effect, move)
	local mult, flat = target == move.main and effect.mult or effect.splash or effect.mult, 0
	local weakened = firstDebuff(target) ~= nil
	if effect.againstDebuff and weakened then mult += effect.againstDebuff end
	if effect.perGrief then
		local strength = move.salvation and 1 + effect.salvation or 1
		mult = (mult + effect.perGrief * move.grief) * strength
		flat = effect.perAbsorbed * math.min(move.absorbed, effect.maxAbsorbed) * strength
	end
	move.dealt += self:_damage(events, source, target, mult, flat)
	if effect.grief and (weakened or not effect.againstDebuff) then self:_grieve(events, source, effect.grief, 0) end
end

function EFFECTS.heal(self, events, _, target, effect, move)
	self:_heal(events, target, move.attack * effect.atk + effect.flat)
end

function EFFECTS.healPercent(self, events, _, target, effect)
	self:_heal(events, target, target.maxHp * effect.percent)
end

function EFFECTS.healFromDamage(self, events, _, target, effect, move)
	self:_heal(events, target, move.dealt * effect.percent)
end

function EFFECTS.shield(self, events, _, target, effect, move)
	self:_shield(events, target, move.attack * effect.atk + effect.flat)
end

function EFFECTS.status(self, events, source, target, effect)
	self:_addStatus(events, source, target, effect)
end

function EFFECTS.energy(self, events, _, target, effect)
	self:_gainEnergy(target, effect.amount)
	table.insert(events, { type = "energy", target = target.id, amount = effect.amount })
end

function EFFECTS.cleanse(self, events, _, target)
	local i, status = firstDebuff(target)
	if not i then return end
	self:_changeStatuses(target, function(statuses) table.remove(statuses, i) end)
	table.insert(events, { type = "cleanse", target = target.id, name = status.name })
end

function EFFECTS.advance(self, events, _, target, effect)
	if target == self.active then
		target.hurry = effect.percent -- the way to its next turn begins when this one ends
	else
		target.distance = math.max(0, target.distance - TURN_DISTANCE / self:getStat(target, "speed") * effect.percent)
	end
	table.insert(events, { type = "advance", target = target.id, atOnce = effect.percent >= 1 })
end

function EFFECTS.transform(self, events, source, target, effect)
	local form = target.def.forms[effect.form]
	self:_addStatus(events, source, target, { id = "form", name = form.name, turns = effect.turns, form = effect.form, abilities = form.abilities })
	self:_gainEnergy(target, effect.energy or 0)
end

-- One fallen ally gets up again. If nobody has fallen, every target gets a shield.
function BattleEngine:_reviveOrShield(events, source, targets, effect, attack)
	for _, unit in self.units do
		if unit.side == source.side and unit.hp <= 0 then
			self:_revive(unit, effect.percent)
			table.insert(events, { type = "revive", target = unit.id, hp = unit.hp })
			return
		end
	end
	for _, target in targets do self:_shield(events, target, attack * effect.atk + effect.flat) end
end

-- Lets somebody who has fallen get up again.
function BattleEngine:_revive(unit, share)
	unit.hp = math.min(unit.maxHp, math.round(unit.maxHp * share))
	unit.distance = TURN_DISTANCE / self:getStat(unit, "speed")
end

-- Once in a battle, a team card brings back the first hero who falls.
function BattleEngine:_rescue(events)
	for i = 1, self.rescue > 0 and #events or 0 do
		local unit = events[i].type == "fallen" and self.byId[events[i].target]
		if not unit or unit.side ~= "ally" or unit.hp > 0 then continue end
		self:_revive(unit, self.rescue)
		self.rescue = 0
		table.insert(events, { type = "rescue", target = unit.id, hp = unit.hp })
		return
	end
end

-- Once in a battle, when a guardian is down to some share of their life, their second phase begins: whatever weakened them is
-- gone, and they get what def.phase says.
function BattleEngine:_changePhases(events)
	for _, unit in self.units do
		local phase = unit.def.phase
		if not phase or unit.phase or unit.hp <= 0 or unit.hp > unit.maxHp * phase.at then continue end
		unit.phase = phase.name
		self:_changeStatuses(unit, function(statuses)
			for i = #statuses, 1, -1 do
				if statuses[i].debuff then table.remove(statuses, i) end
			end
			table.insert(statuses, { id = "phase", name = phase.name, turns = math.huge, stats = phase.stats, abilities = phase.abilities, source = unit.id })
		end)
		unit.shield = math.max(unit.shield, math.round(unit.maxHp * phase.shield))
		table.insert(events, { type = "phase", target = unit.id, name = phase.name, hp = unit.hp, shield = unit.shield })
	end
end

function BattleEngine:_perform(source, slot, targetId)
	local ability = self:getAbility(source, slot)
	local main, targets = self:_resolveTargets(source, ability, targetId)
	local targetIds = {}
	for _, target in targets do table.insert(targetIds, target.id) end
	local events = { {
		type = "action", actor = source.id, slot = slot, name = ability.name, form = self:getForm(source),
		main = main.id, targets = targetIds, element = self:getElement(source),
		seconds = ability.seconds, film = slot == "ultimate" or ability.film,
	} }
	local move = { main = main, attack = self:getStat(source, "attack"), dealt = 0 }

	for _, effect in ability.effects do
		if effect.perGrief then -- this move spends everything the hero has carried
			move.grief, move.absorbed, move.salvation = source.grief, source.absorbed, source.grief >= source.def.grief
			events[1].salvation = move.salvation
			source.grief, source.absorbed = 0, 0
			table.insert(events, { type = "grief", target = source.id, grief = 0, max = source.def.grief })
		end
		local reached = targets
		if effect.target then -- this part of the move goes to someone else
			_, reached = self:_resolveTargets(source, effect)
		end
		if effect.kind == "reviveOrShield" then
			self:_reviveOrShield(events, source, reached, effect, move.attack)
		else
			local apply = EFFECTS[effect.kind] or error("Unknown effect kind: " .. tostring(effect.kind))
			for _, target in reached do apply(self, events, source, target, effect, move) end
		end
	end
	self:_changePhases(events)
	self:_rescue(events)
	self:_checkWinner()
	return events
end

---- Turns

-- Moves to the next unit's turn and returns it.
function BattleEngine:nextTurn()
	assert(not self.winner, "The battle is over")
	assert(not self.active, "The current turn hasn't finished")
	local distances = {}
	for _, unit in self.units do distances[unit] = unit.distance end
	local unit = self:_pickNext(distances)
	local passed = unit.distance
	for _, other in self.units do
		if other.hp > 0 then other.distance -= passed end
	end
	self.active = unit
	return unit
end

function BattleEngine:_endTurn()
	local unit = self.active
	self.active = nil
	unit.turnsTaken += 1
	for i = #unit.statuses, 1, -1 do
		local status = unit.statuses[i]
		if status.fresh then
			status.fresh = false
		else
			status.turns -= 1
			if status.turns <= 0 then table.remove(unit.statuses, i) end
		end
	end
	unit.distance, unit.hurry = self:_fullDistance(unit), nil
end

-- Uses the active ally's turn. Returns events, or nil and a reason.
function BattleEngine:act(slot, targetId)
	local unit = self.active
	if self.winner then return nil, "The battle is over" end
	if not unit or unit.side ~= "ally" then return nil, "It isn't your turn" end
	if slot ~= "basic" and slot ~= "skill" and slot ~= "special" then return nil, "Unknown move" end
	if slot == "skill" and self.skillPoints < 1 then return nil, "Not enough skill points" end
	if slot == "special" and not self:canUseSpecial(unit) then return nil, "Special already used" end

	if slot == "basic" then
		self.skillPoints = math.min(MAX_POINTS, self.skillPoints + 1)
	elseif slot == "skill" then
		self.skillPoints -= 1
	else
		unit.specialsLeft -= 1
	end
	local events = self:_perform(unit, slot, targetId)
	self:_gainEnergy(unit, ENERGY_GAIN[slot])
	self:_endTurn()
	return events
end

-- Ultimates don't use a turn, so any ally with full energy can fire one at any moment.
function BattleEngine:ultimate(unitId, targetId)
	local unit = self.byId[unitId]
	if self.winner then return nil, "The battle is over" end
	if not unit or unit.side ~= "ally" or unit.hp <= 0 then return nil, "That character can't act" end
	if unit.energy < MAX_ENERGY then return nil, "Ultimate isn't ready" end
	unit.energy = 0
	return self:_perform(unit, "ultimate", targetId)
end

function BattleEngine:enemyAct()
	local unit = self.active
	assert(unit and unit.side == "enemy" and not self.winner, "It isn't an enemy's turn")
	local every = unit.phase and unit.def.phase.skillEvery or SKILL_EVERY
	local slot = (unit.turnsTaken + 1) % every == 0 and "skill" or "basic"
	local targets = self:living("ally")
	local target = targets[math.min(#targets, math.floor(self.random() * #targets) + 1)]
	local events = self:_perform(unit, slot, target.id)
	self:_endTurn()
	return events
end

---- Auto-battle

-- An ultimate that spends Grief waits until the hero carries all they can, or until their form is about to end.
function BattleEngine:_isTime(unit)
	local spends = false
	for _, effect in self:getAbility(unit, "ultimate").effects do spends = spends or effect.perGrief ~= nil end
	local _, form = self:getForm(unit)
	return not spends or unit.grief >= unit.def.grief or form.turns <= 1
end

function BattleEngine:autoUltimate()
	if self.winner then return nil end
	for _, unit in self:living("ally") do
		if unit.energy >= MAX_ENERGY and self:_isTime(unit) then return unit.id end
	end
	return nil
end

local HELPS = { heal = true, healPercent = true, shield = true, reviveOrShield = true }
local ALWAYS_USEFUL = { damage = true, energy = true, transform = true, reviveOrShield = true }

-- Whether a move would do anything worthwhile right now, so AUTO doesn't waste it.
function BattleEngine:_isUseful(unit, ability)
	local main, targets = self:_resolveTargets(unit, ability)
	for _, effect in ability.effects do
		if ALWAYS_USEFUL[effect.kind] then return true end
		if effect.kind == "shield" and main.shield == 0 then return true end
		if effect.kind == "heal" or effect.kind == "healPercent" then
			local hurt = self:_mostHurt(targets)
			if hurt.hp / hurt.maxHp < 0.65 then return true end
		elseif effect.kind == "status" and not effect.redirect then
			local active = false
			for _, status in main.statuses do active = active or status.id == effect.id end
			if not active then return true end
		end
	end
	return false
end

function BattleEngine:autoChoice()
	local unit = self.active
	local hurt = self:_mostHurt(self:living("ally"))
	local fallen = #self:living("ally") < self.allyCount
	local target
	for _, foe in self:living("enemy") do -- finish off the weakest enemy
		if not target or foe.hp < target.hp then target = foe end
	end

	if self:canUseSpecial(unit) then
		local special = self:getAbility(unit, "special")
		local use = self:_isUseful(unit, special) -- boosts are best early, but healing waits until it is needed
		for _, effect in special.effects do
			if HELPS[effect.kind] then
				local who = special.target == "self" and unit or hurt
				use = who.hp / who.maxHp < 0.45 or (effect.kind == "reviveOrShield" and fallen)
				break
			end
		end
		if use then return "special", target.id end
	end
	local skill = self:getAbility(unit, "skill")
	if self.skillPoints > 0 and self:_isUseful(unit, skill) then
		return "skill", skill.target == "ally" and hurt.id or target.id
	end
	return "basic", target.id
end

return BattleEngine
