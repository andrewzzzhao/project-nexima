-- The card of a hero on the battle screen: their portrait, which reaches out of it, their name, their health, what helps or hurts them,
-- and the button of their ultimate. It shows what happens to them: it shakes when they are hit, gleams when they are healed, gets
-- darker once they are in danger, and light runs over it as long as their ultimate waits. While enemies act it sinks to the edge of
-- the screen, and comes up when something happens to them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Data = ReplicatedStorage.Shared.Data
local Colors = require(Data.Colors)
local Images = require(Data.Images)
local LifeBar = require(script.Parent.LifeBar)
local UIKit = require(script.Parent.UIKit)
local UltimateIcon = require(script.Parent.UltimateIcon)

local HeroCard = {}
HeroCard.__index = HeroCard

local new, tween, label, image, frame = UIKit.new, UIKit.tween, UIKit.label, UIKit.image, UIKit.frame
local round, stroke = UIKit.round, UIKit.stroke
local INK, GOLD, WHITE, MUTED, GREEN, RED = UIKit.INK, UIKit.GOLD, UIKit.WHITE, UIKit.MUTED, UIKit.GREEN, UIKit.RED
local BOLD = UIKit.BOLD
local ALIGN = Enum.TextXAlignment

local SIZE = UDim2.fromOffset(164, 184)
local PANEL_PLACE, PANEL = UDim2.fromOffset(0, 46), UDim2.fromOffset(142, 98) -- the coloured part
local LOW_LIFE = 0.3 -- from this share of their life on somebody is in danger
local EMBER, GLOWING = Color3.fromRGB(255, 88, 44), Color3.fromRGB(255, 176, 84) -- the bar then, and how it pulses
local GLOOM, ASHES = Color3.fromRGB(176, 140, 168), Color3.fromRGB(80, 80, 110) -- over the portrait of somebody in danger, and of somebody who has fallen
local DARKER = 0.5 -- how much of the light is gone from the portraits of those whom an enemy doesn't mean
local SHAKE, SHAKEN = 6, 0.22 -- pixels and seconds
local ACTIVE = UDim2.fromOffset(0, -14) -- how far the card of whoever has their turn stands out
local EVERY, PASS = 1.5, 0.6 -- seconds between two lights that run over it, and how long one takes
-- Where its parts are, usually and while it is folded: with a small portrait. Then one only sees the upper edge of the coloured part, so
-- high as seen says, and above that a face and the button of an ultimate that is ready. The others go down with the rest
local SMALL = { UDim2.fromOffset(4, 6), UDim2.fromOffset(96, 96) }
local USUAL = { portrait = { UDim2.fromOffset(-2, 0), UDim2.fromOffset(146, 146) }, name = UDim2.fromOffset(8, 94), hp = UDim2.fromOffset(8, 118), grief = 121, bar = UDim2.fromOffset(2, 149), size = UDim2.fromOffset(138, 11), button = UDim2.fromOffset(136, 52) }
local LOW = { portrait = SMALL, seen = 43, name = UDim2.fromOffset(9, 48), hp = UDim2.fromOffset(9, 118), grief = 121, bar = UDim2.fromOffset(9, 73), size = UDim2.fromOffset(124, 7), button = UDim2.fromOffset(124, 20) }
local HALF = { portrait = SMALL, seen = 66, name = UDim2.fromOffset(9, 45), hp = UDim2.fromOffset(9, 67), grief = 70, bar = UDim2.fromOffset(9, 95), size = UDim2.fromOffset(124, 9), button = UDim2.fromOffset(124, 20) }
local UNREADY, ROUND = UDim2.fromOffset(136, 170), 6 -- where the other buttons go, and how much more one sees on phones, whose corners are round
local SINK, TOLD = 0.24, 0.9 -- seconds that it takes to sink, and how long it stays up after a change of their health
local SIGNS = 13 -- while enemies act it only comes up so far that the signs below its bar fit on the screen, and on phones only half: somebody stands right above it

local function fade(parent, rotation, ...)
	local points = {}
	for _, point in { ... } do table.insert(points, NumberSequenceKeypoint.new(point[1], point[2])) end
	return new("UIGradient", { Rotation = rotation, Transparency = NumberSequence.new(points) }, parent)
end

-- How much Grief a hero carries. Returns a function that shows a new amount, and the pill.
local function griefPill(parent, max)
	local phone = UIKit.onPhone()
	local pill = frame(parent, { Name = "Grief", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(phone and 143 or 139, USUAL.grief), Size = phone and UDim2.fromOffset(62, 22) or UDim2.fromOffset(57, 20), BackgroundColor3 = INK, BackgroundTransparency = 0.2, ZIndex = 4 })
	round(pill)
	local edge = stroke(pill, MUTED, 1.5, 0.3)
	local icon = image(pill, { Image = Images.Tear, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, -1), Size = UDim2.fromOffset(15, 15) })
	local text = label(pill, { FontFace = BOLD, TextSize = phone and 14 or 13, TextXAlignment = ALIGN.Center, Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -21, 1, 0) })
	local size = new("UIScale", {}, pill)
	local shown
	return function(grief)
		if grief == shown then return end
		local full = grief >= max
		text.Text = `{grief}/{max}`
		pill.BackgroundColor3 = full and WHITE or INK
		text.TextColor3 = full and INK or WHITE
		icon.ImageColor3 = full and INK or GOLD
		edge.Color = full and GOLD or MUTED
		if shown and grief > shown then
			size.Scale = 1.3
			tween(size, 0.35, { Scale = 1 })
		end
		shown = grief
	end, pill
end

-- row: where the cards are, unit: what the server says about the hero, def: who they are, below: how far it is from the card to the edge
-- of the screen. onTap(), onUltimate(): when somebody presses on the card, or on the button. Call dress next.
function HeroCard.new(row, unit, def, below, onTap, onUltimate)
	local slot = frame(row, { Name = def.name, LayoutOrder = unit.index, Size = SIZE, BackgroundTransparency = 1 })
	local card = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, slot)
	card.Activated:Connect(onTap)
	local phone = UIKit.onPhone()
	local function folded(places) return UDim2.fromOffset(0, SIZE.Y.Offset + below - PANEL_PLACE.Y.Offset - places.seen - (phone and ROUND or 0)) end
	local self = setmetatable({
		card = card, body = frame(card, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }), scale = new("UIScale", {}, card),
		low = folded(LOW), up = phone and folded(HALF) or UDim2.fromOffset(0, below - SIGNS), half = phone and HALF or nil, upTill = 0, changed = 0, mood = WHITE,
	}, HeroCard)
	local body = self.body

	self.glow = image(body, { Image = Images.glow, ImageTransparency = 1, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(71, 92), Size = UDim2.fromOffset(250, 210), ZIndex = 0 })
	local panel = frame(body, { Position = PANEL_PLACE, Size = PANEL, BackgroundColor3 = WHITE })
	round(panel, 12)
	self.panel = panel
	self.tint = new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.3, 0.08) }, panel)
	self.edge = stroke(panel, WHITE, 1.5, 0.3)
	self.portrait = image(body, { Position = USUAL.portrait[1], Size = USUAL.portrait[2], ZIndex = 2 })
	fade(self.portrait, 90, { 0, 0 }, { 0.8, 0 }, { 0.98, 1 }, { 1, 1 })
	local function cover(properties)
		properties.Position, properties.Size = PANEL_PLACE, PANEL
		local thing = frame(body, properties)
		round(thing, 12)
		return thing
	end
	self.light = fade(cover({ Name = "Shine", BackgroundColor3 = WHITE, ZIndex = 3 }), 22, { 0, 1 }, { 0.38, 1 }, { 0.5, 0.42 }, { 0.56, 1 }, { 1, 1 })
	self.light.Offset = Vector2.new(-1, 0)
	fade(cover({ BackgroundColor3 = INK, ZIndex = 3 }), 90, { 0, 1 }, { 0.3, 1 }, { 0.52, 0.35 }, { 0.75, 0.12 }, { 1, 0.06 }) -- behind the texts

	self.name = label(body, { Position = USUAL.name, Size = UDim2.fromOffset(130, 24), FontFace = BOLD, TextSize = phone and 19 or 22, ZIndex = 4 }) -- the cards are smaller on a big screen
	self.hpText = label(body, { Position = USUAL.hp, Size = UDim2.fromOffset(134, 27), FontFace = BOLD, TextSize = unit.maxGrief and 21 or 23, ZIndex = 4 }) -- the counter needs room beside it
	for _, text in { self.name, self.hpText } do new("UIStroke", { Color = INK, Thickness = 2, Transparency = 0.2 }, text) end
	self.hp = LifeBar.new(body, USUAL.bar, USUAL.size, GREEN)
	self.hp.back.ZIndex = 4 -- on a sunk card it lies over the portrait
	stroke(self.hp.back, INK, 1.5, 0.35)
	self.showEffects = LifeBar.effects(body, UDim2.fromOffset(2, 163), 34)
	if unit.maxGrief then self.showGrief, self.grief = griefPill(body, unit.maxGrief) end
	self.flash = cover({ Name = "Flash", BackgroundTransparency = 1, ZIndex = 5 })
	self.rim = stroke(self.flash, WHITE, 5, 1)

	self.ultimate = UltimateIcon.new(body, USUAL.button, "ultimate" .. unit.index, onUltimate, function(ready) self:_invite(ready) end)
	local count = new("NumberValue", { Value = unit.hp }, self.hpText)
	count:GetPropertyChangedSignal("Value"):Connect(function() self:_count() end)
	self.count = count
	return self
end

-- Gives the card the name, picture and colours of who the hero is now.
function HeroCard:dress(def)
	local colors = Colors(def)
	self.color = colors.color
	self.tint.Color = ColorSequence.new(colors.color, colors.deep)
	self.glow.ImageColor3 = colors.color
	UIKit.face(self.portrait, def)
	self.name.Text = def.name
	self.ultimate:setLook(def)
	self:_stand()
end

-- active: it is their turn. threatened: an enemy is about to hit them.
function HeroCard:stand(active, threatened)
	if self.active == active and self.threatened == threatened then return end
	self.active, self.threatened = active, threatened
	self:_stand()
end

-- on: enemies act. It is low then, unless this enemy goes for them or their health has just changed. waits: a hero comes next, so it
-- doesn't go down any more.
function HeroCard:sink(on, waits)
	if self.sinks == on and self.waits == waits then return end
	self.sinks, self.waits = on, waits
	self:_stand()
end

-- The light on their portrait. It is darker while enemies act and don't mean them.
function HeroCard:_tone()
	return self.down and self.mood:Lerp(INK, DARKER) or self.mood
end

function HeroCard:_stand()
	local active, threatened = self.active, self.threatened
	self.edge.Color = active and WHITE or threatened and RED or self.color
	self.edge.Transparency, self.edge.Thickness = (active or threatened) and 0 or 0.3, (active or threatened) and 3 or 1.5
	tween(self.scale, 0.25, { Scale = active and 1.05 or 1 })
	tween(self.glow, 0.25, { ImageTransparency = active and 0.35 or 1 })

	local down = self.sinks and not threatened and os.clock() >= self.upTill and (self.down or not self.waits)
	self.down, self.fold = down, down and LOW or self.sinks and self.half or nil
	local places, style = self.fold or USUAL, down and Enum.EasingStyle.Quad or nil
	tween(self.card, SINK, { Position = down and self.low or active and ACTIVE or self.sinks and self.up or UDim2.new() }, style)
	tween(self.name, SINK, { Position = places.name }, style)
	tween(self.hpText, SINK, { Position = places.hp }, style)
	if self.grief then tween(self.grief, SINK, { Position = UDim2.fromOffset(self.grief.Position.X.Offset, places.grief) }, style) end
	tween(self.hp.back, SINK, { Position = places.bar, Size = places.size }, style)
	tween(self.portrait, SINK, { Position = places.portrait[1], Size = places.portrait[2] }, style)
	tween(self.portrait, SINK, { ImageColor3 = self:_tone() })
	tween(self.ultimate.holder, SINK, { Position = self.fold and not self.ready and UNREADY or places.button }, style)
end

-- It stays up for a while, also when it is low otherwise.
function HeroCard:_rise(seconds)
	self.upTill = math.max(self.upTill, os.clock() + seconds)
	if not self.sinks then return end
	self:_stand()
	task.delay(seconds + 0.02, function()
		if self.card:IsDescendantOf(game) then self:_stand() end
	end)
end

-- The cards are back on the screen, after since. If their health has changed meanwhile, one sees that first.
function HeroCard:back(since)
	if self.changed > since then self:_rise(UIKit.COME + TOLD) end
end

-- What one sees of it, in pixels of the screen: the upper left corner, and the size.
function HeroCard:room()
	local at, size = self.body.AbsolutePosition, self.body.AbsoluteSize
	local top = (not self.fold and self.body or self.ready and self.ultimate.holder or self.portrait).AbsolutePosition.Y
	return Vector2.new(at.X, top), Vector2.new(size.X, at.Y + size.Y - top)
end

-- Light runs over it as long as the ultimate is ready, and first of all its edge lights up.
function HeroCard:_invite(ready)
	self.ready = ready and {} or nil
	if self.fold then self:_stand() end
	if not ready then return end
	local token = self.ready
	self:_light(WHITE, 0.45)
	task.spawn(function()
		task.wait(0.3)
		while self.ready == token and self.card:IsDescendantOf(game) do
			self.light.Offset = Vector2.new(-1, 0)
			tween(self.light, PASS, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			task.wait(EVERY)
		end
	end)
end

function HeroCard:_light(color, seconds)
	self.rim.Color, self.rim.Transparency = color, 0
	tween(self.rim, seconds, { Transparency = 1 }, Enum.EasingStyle.Quad)
end

function HeroCard:_count()
	self.hpText.Text = self.life > 0 and UIKit.commas(self.count.Value + 0.5) or "Fallen"
end

-- Everything on it is thrown about, less and less. The picture is dark for a blink.
function HeroCard:_shake(hard)
	local token = {}
	self.shaking = token
	self.portrait.ImageColor3 = Color3.new(1, 0.42, 0.42)
	tween(self.portrait, 0.3, { ImageColor3 = self:_tone() }, Enum.EasingStyle.Quad, nil, 0.05)
	local began = os.clock()
	while self.shaking == token and self.card:IsDescendantOf(game) do
		local t = (os.clock() - began) / SHAKEN
		local far = SHAKE * hard * math.max(0, 1 - t)
		self.body.Position, self.body.Rotation = UDim2.fromOffset(math.sin(t * 22) * far, math.cos(t * 17) * far * 0.5 - far * 0.5), math.sin(t * 19) * far * 0.35
		if t >= 1 then break end
		RunService.PreRender:Wait()
	end
end

-- wait: seconds until one can see the card
function HeroCard:setHealth(hp, maxHp, shield, wait)
	local life = hp / maxHp
	local lost = (self.life or life) - life
	local danger = hp > 0 and life < LOW_LIFE
	self.life = life
	LifeBar.set(self.hp, life, shield and shield / maxHp, wait)
	self.mood = hp <= 0 and ASHES or danger and GLOOM or WHITE
	if self.danger ~= danger then
		self.danger = danger
		if self.pulse then self.pulse:Cancel() end
		self.pulse = nil
		self.hp.fill.BackgroundColor3 = danger and EMBER or GREEN
		self.hpText.TextColor3 = danger and Color3.fromRGB(255, 190, 160) or WHITE
		if danger then self.pulse = UIKit.pulse(self.hp.fill, 0.45, { BackgroundColor3 = GLOWING }) end
	end
	tween(self.count, 0.35, { Value = hp }, Enum.EasingStyle.Quad, nil, wait)
	if self.count.Value == hp then self:_count() end
	if math.abs(lost) < 0.005 then
		tween(self.portrait, 0.2, { ImageColor3 = self:_tone() })
		return
	end
	self.changed = os.clock()
	self:_rise((wait or 0) + TOLD)
	task.delay(wait, function()
		if not self.card:IsDescendantOf(game) then return end
		if lost > 0 then
			self:_light(WHITE, 0.3)
			self:_shake(math.clamp(0.8 + lost * 2, 0.8, 1.7))
		else
			tween(self.portrait, 0.2, { ImageColor3 = self:_tone() })
			self.flash.BackgroundColor3, self.flash.BackgroundTransparency = GREEN, 0.55
			tween(self.flash, 0.5, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
			self:_light(GREEN, 0.5)
		end
	end)
end

return HeroCard
