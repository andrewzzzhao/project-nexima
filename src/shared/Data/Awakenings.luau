--[[
Awakenings: every extra copy of a hero from the fountain switches on their next permanent buff, up to six.
The first copy is the hero, the second is Awakening 1, and the seventh is Awakening 6.

Each one has a name, a text for the player and what it changes:
  stats   = { attack = 0.1 }               permanent bonuses. "crit" is the chance of a critical hit
  start   = { energy, points, grief, shield = { atk, flat, team? } }   what they begin a battle with
  specials = 1                             the special can be used this many more times
  moves   = { { "skill", ... } }           changes to moves. A form's moves are written "Nocturne.skill":
      add    = { mult = 0.3 }              raises numbers in one of the move's effects
      stats  = { speed = 0.15 }            the same for the stats of a status
      effect = 2                           which effect that is (the first one if left out)
      extra  = { kind = ... }              gives the move one more effect
]]
local Awakenings = { max = 6 }

local HEROES = {
	Kai = {
		{ name = "Dry Tinder", text = "Attack is 10% higher.", stats = { attack = 0.1 } },
		{ name = "Wildfire", text = "Blazing Arc hits neighbours 50% harder.", moves = { { "skill", add = { splash = 0.4 } } } },
		{ name = "Head Start", text = "Begins every battle with half of the ultimate charged.", start = { energy = 50 } },
		{ name = "Slow Burn", text = "Last Ember lasts 1 turn longer.", moves = { { "special", effect = 2, add = { turns = 1 } } } },
		{ name = "Comet Heart", text = "Comet Breaker deals 25% more damage.", moves = { { "ultimate", add = { mult = 0.6 } } } },
		{ name = "Never Burns Out", text = "Last Ember can be used twice in a battle.", specials = 1 },
	},
	Mira = {
		{ name = "Deep Well", text = "Max HP is 12% higher.", stats = { hp = 0.12 } },
		{ name = "Overflow", text = "Fountain's Grace also shields the ally it heals.", moves = { { "skill", extra = { kind = "shield", atk = 1, flat = 80 } } } },
		{ name = "Early Tide", text = "Begins every battle with half of the ultimate charged.", start = { energy = 50 } },
		{ name = "Clear Water", text = "Fountain's Grace heals 25% more.", moves = { { "skill", add = { atk = 0.63, flat = 38 } } } },
		{ name = "Lasting Wish", text = "Rain of Wishes raises damage for 1 turn longer.", moves = { { "ultimate", effect = 2, add = { turns = 1 } } } },
		{ name = "Third Wish", text = "Second Wish can be used twice, and revives with full HP.", specials = 1, moves = { { "special", add = { percent = 0.5 } } } },
	},
	Bram = {
		{ name = "Thick Ice", text = "Defense is 15% higher.", stats = { defense = 0.15 } },
		{ name = "Biting Cold", text = "Frost Bash makes its target 15% slower for 1 turn.", moves = { { "basic", extra = { kind = "status", id = "cold", name = "Biting Cold", turns = 1, stats = { speed = -0.15 } } } } },
		{ name = "Old Oath", text = "Begins every battle with a strong shield.", start = { shield = { atk = 2.5, flat = 100 } } },
		{ name = "Glacier Heart", text = "Glacier Guard's shield is 25% stronger.", moves = { { "skill", add = { atk = 0.75, flat = 45 } } } },
		{ name = "Endless Winter", text = "Winter Citadel raises defense for 1 turn longer.", moves = { { "ultimate", effect = 2, add = { turns = 1 } } } },
		{ name = "The Wall Holds", text = "Unbroken also shields the whole team.", moves = { { "special", extra = { kind = "shield", target = "allAllies", atk = 2, flat = 120 } } } },
	},
	Juno = {
		{ name = "Light Luggage", text = "Speed is 8% higher.", stats = { speed = 0.08 } },
		{ name = "Static Charge", text = "Spark Thrust charges the ultimate by 10 more.", moves = { { "basic", extra = { kind = "energy", target = "self", amount = 10 } } } },
		{ name = "Priority Mail", text = "The team begins every battle with 1 more skill point.", start = { points = 1 } },
		{ name = "Storm Front", text = "Tailwind lasts 1 turn longer.", moves = { { "skill", add = { turns = 1 } } } },
		{ name = "Thunderhead", text = "Thunder Express deals 40% more damage.", moves = { { "ultimate", add = { mult = 0.72 } } } },
		{ name = "Same-Day Delivery", text = "Overclock can be used twice in a battle.", specials = 1 },
	},
	Sable = {
		{ name = "Keen Edge", text = "Critical hits are 15% more likely.", stats = { crit = 0.15 } },
		{ name = "Second Cut", text = "Shade Cut deals 40% more damage.", moves = { { "basic", add = { mult = 0.4 } } } },
		{ name = "First Blood", text = "Begins every battle with half of the ultimate charged.", start = { energy = 50 } },
		{ name = "Long Shadow", text = "Vanishing Step lasts 1 turn longer.", moves = { { "special", add = { turns = 1 } } } },
		{ name = "Opened Guard", text = "Umbral Fang lowers its target's defense by 30% for 2 turns.", moves = { { "skill", extra = { kind = "status", id = "openGuard", name = "Opened Guard", turns = 2, stats = { defense = -0.3 } } } } },
		{ name = "Total Eclipse", text = "Eclipse Waltz deals 30% more damage.", moves = { { "ultimate", add = { mult = 1.08, splash = 0.42 } } } },
	},
	Tolly = {
		{ name = "Warm-Up", text = "Max HP and attack are 8% higher.", stats = { hp = 0.08, attack = 0.08 } },
		{ name = "Loud and Clear", text = "Drum Strike lowers its target's attack by 15% for 1 turn.", moves = { { "basic", extra = { kind = "status", id = "loud", name = "Loud and Clear", turns = 1, stats = { attack = -0.15 } } } } },
		{ name = "Opening Act", text = "Begins every battle with half of the ultimate charged.", start = { energy = 50 } },
		{ name = "Backbeat", text = "Rally Beat lasts 1 turn longer.", moves = { { "skill", add = { turns = 1 } } } },
		{ name = "Fireworks", text = "Grand Finale deals 50% more damage.", moves = { { "ultimate", add = { mult = 0.8 } } } },
		{ name = "One More Song", text = "Encore can be used twice, and heals 10% more HP.", specials = 1, moves = { { "special", add = { percent = 0.1 } } } },
	},
	Astra = {
		{ name = "First Light", text = "Critical hits are 12% more likely.", stats = { crit = 0.12 } },
		{ name = "Vanguard", text = "Begins every battle with half of the ultimate charged.", start = { energy = 50 } },
		{ name = "Meridian Line", text = "Meridian Cross deals 25% more damage.", moves = { { "skill", add = { mult = 0.55, splash = 0.28 } } } },
		{ name = "Banner of Dawn", text = "Commander's Oath also makes the team 15% faster.", moves = { { "special", stats = { speed = 0.15 } } } },
		{ name = "Zenith", text = "Heaven's Dawn deals 30% more damage.", moves = { { "ultimate", add = { mult = 0.96 } } } },
		{ name = "Second Sunrise", text = "Heaven's Dawn gives back 30 energy, and Commander's Oath can be used twice.", specials = 1, moves = { { "ultimate", extra = { kind = "energy", target = "self", amount = 30 } } } },
	},
	Orion = {
		{ name = "Crown of Stars", text = "Max HP is 15% higher.", stats = { hp = 0.15 } },
		{ name = "Gravity Well", text = "Falling Star makes its target 15% slower for 1 turn.", moves = { { "basic", extra = { kind = "status", id = "gravity", name = "Gravity Well", turns = 1, stats = { speed = -0.15 } } } } },
		{ name = "Polar Star", text = "The whole team begins every battle with a shield.", start = { shield = { atk = 1.4, flat = 100, team = true } } },
		{ name = "Wide Orbit", text = "Constellation Ward's shield is 25% stronger.", moves = { { "skill", add = { atk = 0.45, flat = 38 } } } },
		{ name = "Long Night", text = "Event Horizon lasts 1 turn longer and also lowers attack by 20%.", moves = { { "special", add = { turns = 1 }, stats = { attack = -0.2 } } } },
		{ name = "King Eternal", text = "Night of Kings is 30% stronger, both its damage and its shield.", moves = { { "ultimate", add = { mult = 0.66 } }, { "ultimate", effect = 2, add = { atk = 0.72, flat = 60 } } } },
	},
	Celeste = {
		{ name = "First Lantern", text = "Begins every battle with 3 Grief.", start = { grief = 3 } },
		{ name = "Brighter Arrows", text = "Starlight Arrow and Arrow Rain deal 30% more damage.", moves = { { "basic", add = { mult = 0.32 } }, { "skill", add = { mult = 0.3 } } } },
		{ name = "Wide Wings", text = "Twisted Sanctuary's shield is 40% stronger.", moves = { { "Nocturne.skill", effect = 2, add = { atk = 0.4, flat = 40 } } } },
		{ name = "Long Dusk", text = "Nightfall lasts 2 turns longer.", moves = { { "special", add = { turns = 2 } } } },
		{ name = "Heavy Heart", text = "Each Grief adds 50% more damage to Mercy of the Comet.", moves = { { "Nocturne.ultimate", add = { perGrief = 0.06 } } } },
		{ name = "Dawn After All", text = "Nightfall can be used twice in a battle.", specials = 1 },
	},
}

function Awakenings.of(heroId) return HEROES[heroId] end

-- How many awakenings a number of copies has switched on.
function Awakenings.level(copies)
	return math.clamp((copies or 1) - 1, 0, Awakenings.max)
end

local function copy(value)
	if type(value) ~= "table" then return value end
	local new = {}
	for key, item in value do new[key] = copy(item) end
	return new
end

local function addAll(target, amounts)
	for key, amount in amounts do target[key] = (target[key] or 0) + amount end
end

local function changeMove(def, change)
	local form, slot = string.match(change[1], "^(%a+)%.(%a+)$")
	local ability = form and def.forms[form].abilities[slot] or def.abilities[change[1]]
	if change.extra then table.insert(ability.effects, copy(change.extra)) end
	local effect = ability.effects[change.effect or 1]
	if change.add then addAll(effect, change.add) end
	if change.stats then
		effect.stats = effect.stats or {}
		addAll(effect.stats, change.stats)
	end
end

-- The hero as they enter a battle: a copy of their entry in Characters with their awakenings built in.
-- bonus holds the permanent stat bonuses, start what they begin with, specials how often the special can be used.
function Awakenings.apply(character, level)
	local def = table.clone(character)
	def.abilities, def.forms = copy(character.abilities), copy(character.forms)
	def.bonus, def.start, def.specials = {}, {}, 1
	for i = 1, math.min(level, Awakenings.max) do
		local awakening = HEROES[character.id][i]
		addAll(def.bonus, awakening.stats or {})
		def.specials += awakening.specials or 0
		for key, value in awakening.start or {} do def.start[key] = value end
		for _, change in awakening.moves or {} do changeMove(def, change) end
	end
	return def
end

return Awakenings
