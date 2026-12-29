-- What says how somebody is on the battle screen: a bar with their health, and a row of icons for what helps or hurts them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Ambience = require(script.Parent.Ambience)
local UIKit = require(script.Parent.UIKit)

local LifeBar = {}

local new, tween, frame = UIKit.new, UIKit.tween, UIKit.frame
local INK, GOLD, WHITE, RED = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.RED

-- What is lost is white for a moment before it empties, and a shield is a pale part behind the health that is left. A blinking part
-- tells what the chosen move would change.
function LifeBar.new(parent, position, size, color)
	local back = frame(parent, { Position = position, Size = size, BackgroundColor3 = INK, BackgroundTransparency = 0.25 })
	UIKit.round(back)
	local bar = { back = back, color = color }
	for i, info in { { "trail", WHITE }, { "fill", color }, { "shield", Color3.fromRGB(200, 236, 255) }, { "change", WHITE } } do
		bar[info[1]] = frame(back, { Size = UDim2.fromScale(i == 3 and 0 or 1, 1), BackgroundColor3 = info[2], ZIndex = i })
		UIKit.round(bar[info[1]])
	end
	bar.change.Visible = false
	Ambience.breathe(bar.change, 0.4, { BackgroundTransparency = 0.85 })
	return bar
end

function LifeBar.set(bar, ratio, shieldRatio, wait)
	ratio, wait = math.clamp(ratio, 0, 1), wait or 0
	tween(bar.fill, ratio < (bar.ratio or 1) and 0.06 or 0.25, { Size = UDim2.fromScale(ratio, 1) }, nil, nil, wait)
	if ratio ~= bar.ratio then tween(bar.trail, 0.35, { Size = UDim2.fromScale(ratio, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, wait + 0.3) end
	bar.ratio = ratio
	if shieldRatio then
		local wide = math.clamp(shieldRatio, 0, 1)
		tween(bar.shield, 0.25, { Size = UDim2.fromScale(wide, 1), Position = UDim2.fromScale(math.min(ratio, 1 - wide), 0) }, nil, nil, wait)
	end
end

-- Lets the part blink that a unit would lose or gain. seen: what the forecast says about them, if they are reached at all.
function LifeBar.foresee(bar, unit, seen)
	local loss, gain = seen and seen.damage or 0, seen and seen.heal or 0
	local from, to = math.max(unit.hp - loss, 0), math.min(unit.hp + gain, unit.maxHp)
	bar.change.Visible = from < unit.hp or to > unit.hp
	if loss > 0 then to = unit.hp else from = unit.hp end
	bar.change.Position, bar.change.Size = UDim2.fromScale(from / unit.maxHp, 0), UDim2.fromScale((to - from) / unit.maxHp, 1)
	bar.change.BackgroundColor3 = loss > 0 and WHITE or Color3.fromRGB(205, 255, 220)
end

---- Effects

local EFFECT_ICONS = { attack = Images.Sword, damage = Images.power, defense = Images.Shield, speed = Images.speed, form = Images.Scales, guarded = Images.Shield }
local MOST = 4 -- icons in a row. Behind them stands how many more there are

-- The icon for an effect shows what it changes most. Returns it, whether that hurts, and a name for the two together.
function LifeBar.sign(status)
	local main, change = status.form and "form" or (status.guarded or status.redirect) and "guarded" or "damage", 0
	for stat, amount in status.stats or {} do
		if math.abs(amount) > math.abs(change) then main, change = stat, amount end
	end
	return EFFECT_ICONS[main], change < 0, main .. (change < 0 and "-" or "+")
end

-- What helps or hurts in the same way is one thing here, with the longest time that is left: { icon, hurts, turns }.
local function bundle(statuses)
	local list, known = {}, {}
	for _, status in statuses do
		local icon, hurts, key = LifeBar.sign(status)
		if not known[key] then
			known[key] = { key = key, icon = icon, hurts = hurts, turns = 0 }
			table.insert(list, known[key])
		end
		known[key].turns = math.max(known[key].turns, status.turns)
	end
	return list
end

-- A row of small icons for effects that last some turns, each with the turns it has left. Gold ones help; the ones that
-- hurt are red and turned around. New ones jump in. Returns a function that shows a new list of effects.
function LifeBar.effects(parent, position, size)
	local row = frame(parent, { Position = position, BackgroundTransparency = 1, LayoutOrder = 1 })
	local before = {} -- the turns that each icon had left
	return function(statuses)
		row:ClearAllChildren()
		local list, had = bundle(statuses), before
		before = {}
		local count = math.min(#list, MOST)
		row.Size = UDim2.fromOffset(count * (size + 1) + (#list > MOST and size * 0.7 or 0), size)
		row.Visible = count > 0
		for i, effect in list do
			before[effect.key] = effect.turns
			if i > MOST then continue end
			local box = frame(row, { Position = UDim2.fromOffset((i - 1) * (size + 1), 0), Size = UDim2.fromOffset(size, size), BackgroundColor3 = INK, BackgroundTransparency = 0.25 })
			UIKit.round(box, 6)
			UIKit.image(box, { Image = effect.icon, ImageColor3 = effect.hurts and RED or GOLD, Rotation = effect.hurts and 180 or 0, Position = UDim2.fromOffset(2, 1), Size = UDim2.new(1, -7, 1, -7) })
			UIKit.outlined(UIKit.label(box, { Text = tostring(effect.turns), FontFace = UIKit.BOLD, TextSize = math.floor(size * 0.52), TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -1, 1, 1), Size = UDim2.fromOffset(20, size * 0.62), ZIndex = 2 }))
			if effect.turns > (had[effect.key] or 0) then
				UIKit.stroke(box, effect.hurts and RED or GOLD, 1.5, 0.2)
				tween(new("UIScale", { Scale = 1.6 }, box), UIKit.COME, { Scale = 1 }, Enum.EasingStyle.Back)
			end
		end
		if #list > MOST then
			UIKit.outlined(UIKit.label(row, { Text = `+{#list - MOST}`, FontFace = UIKit.BOLD, TextSize = math.floor(size * 0.52), Position = UDim2.fromOffset(MOST * (size + 1) + 1, 0), Size = UDim2.fromOffset(size, size) }))
		end
	end
end

return LifeBar
