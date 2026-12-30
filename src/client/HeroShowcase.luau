-- Shows one hero big on the star stage, in the part of the screen that a menu leaves free. Dragging there turns them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Data = ReplicatedStorage.Shared.Data
local Acts = require(Data.Acts)
local Colors = require(Data.Colors)
local Stands = require(Data.Stands)
local Strolls = require(Data.Strolls)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local CharacterModels = require(script.Parent.CharacterModels)
local Comet = require(script.Parent.Comet)
local Effects = require(script.Parent.Effects)
local HeroStage = require(script.Parent.HeroStage)
local UIKit = require(script.Parent.UIKit)
local World = require(script.Parent.World)

local HeroShowcase = {}
HeroShowcase.__index = HeroShowcase

local new, v3 = UIKit.new, Vector3.new
local PLACE = v3(0, 3000, 1500) -- far from everything, but not farther: places get coarse out there, and outlines full of holes
local AWAY = PLACE - v3(0, 400, 0) -- where those wait who aren't on the stage
local FOV = 36
-- What one sees: how many studs above the floor the lower and the upper edge of the free part are, how many have to fit into its
-- width, how far the camera looks down, and how many degrees the heroes stand turned towards the middle of the screen. strolls: they
-- are here like on the island, without their weapon (see Data.Strolls), and greet: what they do when they have come. lit: how much of the light in front of them they get
local VIEW = { low = -0.5, high = 7, wide = 6.2, above = 1.1, turn = 14 }
local BACK = 3.4 -- how much farther away it is while they come and swing their weapon
local ROOM = 2.4 -- the same while they show one of their moves
local DEGREES = 0.45 -- they turn for each pixel dragged
local SWAY, SWING = v3(0.32, 0.1, 0), 4.5 -- studs to each side, and seconds: the camera never quite stands still, that gives the stage depth
local DARK = Color3.fromRGB(18, 14, 52) -- how they look while they come and go
-- Whoever leaves turns dark within so many seconds, falls to sparks from head to foot, and then for a blink nobody is there
local DARKENS, FALLS, NOBODY = 0.06, 0.12, 0.03
local TALL = 8 -- studs from the ground to the top of the highest weapon
local SPARKS = 5 -- in each picture of the fall
local GREET = 0.46 -- seconds from then until they show what they can do
local LEAP = 0.6 -- seconds that the camera leaves them room for that, because some of them jump for joy
local KEY = 0.75 -- how bright the lamp beside the camera is, see CameraRig
-- How much of the light in front of them they get, where it isn't 1: in all of it, pale skin and pale hair are nothing but white
local LIT = { Kai = 0.6, Juno = 0.5, Sable = 0.6, Astra = 0.8, Tolly = 0.6, Mira = 0.5, Orion = 0.8, Celeste = 0.45 }
-- Seconds that they stay a dark shape, and the same when one sees them for the first time: until then what is painted on them is a
-- blur, because Roblox only loads it sharply once it is drawn large
local DIM, BLUR = 0.14, 0.55
local EDGE = 0.45 -- how much of their colour is in the line around them
local OFTEN = 0.9 -- seconds from one of the small things they do to the next, so that one comes about every three seconds
-- What they show for a move that has no act of its own name, or one that leaves the picture
local SHOWN = {
	Kai = { ultimate = "whirl" }, Astra = { ultimate = "dawn" }, Bram = { ultimate = "fortress" }, Juno = { ultimate = "skillReady" },
	Mira = { ultimate = "wishes" }, Orion = { skill = "opens", ultimate = "draws" }, Sable = { ultimate = "special" }, Tolly = { ultimate = "finale" },
	Celeste = { basic = "shot", skill = "skillReady", special = "skyDraw", ultimate = "decree" },
}

-- Lets a hero stand and do what Data.Stands says, and go back to that after everything they do.
local function pose(hero)
	local stand = Stands[hero.id]
	local idle, stance = hero.acts.idle, table.clone(hero.acts.idle)
	for channel, row in stand.pose do stance[channel] = { { 0, table.unpack(row) } } end
	stance.fidgets, stance.inOrder, stance.often = stand.fidgets, true, OFTEN
	Acts.fill(stance, {})

	local acts = table.clone(hero.acts)
	acts.idle = stance
	for _, name in stand.fidgets do
		if not acts[name] then continue end
		local act = table.clone(acts[name])
		for channel in stand.pose do
			if not act[channel] then continue end
			local usual, keys = idle[channel] and idle[channel][1] or Acts.still[channel], {}
			for i, key in act[channel] do
				local same = true
				for n = 2, #usual do same = same and key[n] == usual[n] end
				keys[i] = same and Acts.at(stance[channel][1], key[1]) or key
			end
			act[channel] = keys
		end
		acts[name] = act
	end
	for name, own in stand.acts or {} do
		local act = table.clone(acts[own.like or name] or { sway = 1 })
		for key, value in own do
			act[key] = Acts.still[key] and {} or value
			for i, row in Acts.still[key] and value or {} do act[key][i] = table.clone(row) end
		end
		acts[name] = Acts.fill(act, stance)
	end
	hero.acts, hero.acting.stance = acts, stance

	if not hero.grip then return end
	local weapon = hero.model.Weapon
	local way = hero.grip.C1.Rotation:Inverse() * (weapon.Tip.Position - weapon.Base.Position).Unit
	hero.held *= CFrame.fromAxisAngle(way, math.rad(stand.roll or 0)) * CFrame.new(way * -(stand.slide or 0))
end

-- A spark flies along some places, seen from a hero, in a smooth line, and goes out there.
local function fly(hero, places, seconds)
	local color, ball = Colors(hero.def).color, nil
	local function at(i) return places[math.clamp(i, 1, #places)] end
	Effects.animate(seconds, function(t)
		local way = 1 + (#places - 1) * TweenService:GetValue(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		local i = math.min(#places - 1, math.floor(way))
		local s, near = way - i, {}
		for axis = 1, 3 do
			local a, b, c, d = at(i - 1)[axis], at(i)[axis], at(i + 1)[axis], at(i + 2)[axis]
			near[axis] = b + 0.5 * s * (c - a + s * (2 * a - 5 * b + 4 * c - d + s * (3 * (b - c) + d - a)))
		end
		local place = hero.spot * v3(near[1], near[2], -near[3])
		ball = ball or Comet(place, 0.17, color, 1.1)
		ball.Position = place
	end)
	ball:Destroy()
end

-- area is the free part: something see-through behind everything else in the menu. view: another one than VIEW.
function HeroShowcase.new(area, view)
	local self = setmetatable({ area = area, view = view or VIEW, heroes = {}, shown = 0, still = 0, moves = 0, folder = new("Folder", { Name = "HeroShowcase" }, workspace) }, HeroShowcase)
	self.waiting = new("Folder", { Name = "Waiting" }, self.folder)
	self.stage = HeroStage.new(PLACE, self.folder)
	World.dusk(true, 0)
	CameraRig.take()
	self:_aim()
	area:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if os.clock() > self.still then self:_aim() end
	end)

	local drag = new("UIDragDetector", { ResponseStyle = Enum.UIDragDetectorResponseStyle.CustomOffset, DragStyle = Enum.UIDragDetectorDragStyle.TranslateLine, Selectable = false }, area)
	local last
	drag.DragStart:Connect(function(position) last = position.X end)
	drag.DragContinue:Connect(function(position)
		self:_turn(self.turned + (position.X - last) * DEGREES)
		last = position.X
	end)
	return self
end

-- Puts the camera where a hero stands on the lower edge of the free part, in the middle of its width, and is as big as there
-- is room. It glides there within some seconds, or jumps if they are left out.
function HeroShowcase:_aim(seconds)
	local area, view = self.area, self.view
	local screen = area:FindFirstAncestorOfClass("ScreenGui")
	local size, middle = area.AbsoluteSize, screen.AbsolutePosition + screen.AbsoluteSize / 2
	local studs = math.max((view.high - view.low) / math.max(1, size.Y), view.wide / math.max(1, size.X)) -- for each pixel, as far away as the hero is
	local off = area.AbsolutePosition + Vector2.new(size.X / 2, size.Y) - middle
	local distance = screen.AbsoluteSize.Y * studs / 2 / math.tan(math.rad(FOV / 2))
	-- The camera looks along Z, so what is further left on the screen has a higher X
	self.at = PLACE + v3(off.X * studs, view.low + off.Y * studs, 0)
	self.from = self.at + v3(0, view.above, -distance)
	self.stage:face(self.from)
	self:_settle(seconds, Enum.EasingStyle.Quart)
end

-- The camera goes back to its place within some seconds and sways there.
function HeroShowcase:_settle(seconds, style)
	self:_look(self.from, self.at, seconds, style or Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	if self.view.strolls then return end -- the stall has to stay beside the shelves
	local move, side = self.moves, 1
	task.delay(seconds or 0, function()
		while self.moves == move and self.folder.Parent do
			CameraRig.look(self.from + SWAY * side, self.at, FOV, SWING, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			side = -side
			task.wait(SWING)
		end
	end)
end

function HeroShowcase:_look(from, at, seconds, style, direction)
	self.moves += 1
	CameraRig.look(from, at, FOV, seconds, style, direction)
end

-- The camera goes back by some studs and looks higher. It also goes aside, or the hero would move towards the middle of the screen, behind
-- what stands there.
function HeroShowcase:_giveRoom(back, higher, seconds)
	local aside = v3((self.at.X - PLACE.X) * back / (self.at - self.from).Magnitude, 0, 0)
	self:_look(self.from + (self.from - self.at).Unit * back + aside, self.at + v3(0, higher, 0) + aside, seconds, Enum.EasingStyle.Quad)
end

-- The free part has another place from now on: a page needs the room, or gives it back. The hero moves there with it.
function HeroShowcase:move(position, size)
	self.area.Position, self.area.Size = position, size
	self.still = os.clock() + 0.2 -- it has been told already
	self:_aim(0.5)
end

function HeroShowcase:_turn(degrees)
	self.turned = degrees
	if self.here == self.hero then self.hero:place(self:_facing()) end
end

function HeroShowcase:_facing() return CFrame.new(PLACE) * CFrame.Angles(0, math.rad(self.turned), 0) end

-- A hero for this stage. They wait far below it until they are wanted, because a body that has just been made is drawn late.
function HeroShowcase:_call(id)
	local hero = self.heroes[id]
	if hero then return hero end
	hero = CharacterModels.create(id, self.view.strolls and Strolls.of(id))
	hero:soften()
	if not self.view.strolls then
		pose(hero)
		local usual = hero.acting.onCue
		hero.acting.onCue = function(cue)
			if cue.comet then task.spawn(fly, hero, cue.comet, cue.seconds) else usual(cue) end
		end
	end
	Audio.prepare(false, { id })
	hero.edge = hero.outline.OutlineColor:Lerp(Colors(hero.def).color, EDGE)
	self:_send(hero)
	hero:start()
	self.heroes[id] = hero
	return hero
end

function HeroShowcase:_send(hero)
	hero.patience = math.huge -- nobody sees them move
	hero.model.Parent = self.waiting
	hero:vanish(AWAY)
end

-- Gets some heroes ready one after another, while nothing else happens.
function HeroShowcase:prepare(ids)
	task.spawn(function()
		for _, id in ids do
			task.wait(0.25)
			if not self.folder.Parent then return end
			self:_call(id)
		end
	end)
end

-- Brings a hero onto the stage. The one before goes first, and there are never two of them. Whoever chooses faster than that
-- only sees the last one come. Someone the player hasn't met stays a shadow.
function HeroShowcase:show(id, met)
	if self.hero and self.hero.id == id then return end
	self.shown += 1
	self.hero, self.met = self:_call(id), met
	Audio.play("ui.hero")
	if self.changing then return end
	self.changing = true
	task.spawn(function()
		while self.here ~= self.hero and self.folder.Parent do
			local changes = self.here ~= nil
			if changes then self:_leave() end
			if self.folder.Parent then self:_enter(self.hero, self.met, changes) end
		end
		self.changing = false
	end)
end

-- They turn into a dark shape that falls to sparks from head to foot: it sinks through the floor, and the sparks stay behind.
-- Nothing on the body itself changes for that, because Roblox would draw it late.
function HeroShowcase:_leave()
	local hero, spot = self.here, self:_facing()
	local outline, color = hero.outline, Colors(hero.def).color
	self.here = nil
	hero.patience, hero.model.Parent = math.huge, self.waiting
	outline.FillColor, outline.OutlineColor = DARK, color
	Effects.tween(outline, DARKENS, { FillTransparency = 0 })
	task.wait(DARKENS)
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	local edge = Effects.makePart(spot, v3(2.4, 0.5, 1), 1.5)
	local sparks = Effects.emitter("sparkle", color, 0.3)
	sparks.Speed, sparks.Acceleration, sparks.Parent = NumberRange.new(1, 5), v3(0, 5, 0), edge
	Effects.animate(FALLS, function(t)
		local top = v3(0, TALL * t, 0)
		hero:place(spot - top)
		edge.CFrame = spot + v3(0, math.max(0.3, TALL * 0.8 - top.Y), 0)
		sparks:Emit(SPARKS)
	end)
	if not self.folder.Parent then return end
	self:_send(hero)
	task.wait(NOBODY)
end

-- The next one steps out of the dark into the light, with an entrance of their own.
function HeroShowcase:_enter(hero, met, changes)
	self.shown += 1
	local turn, id = self.shown, hero.id
	local colors, stand, outline = Colors(hero.def), Stands[id], hero.outline
	local dark = hero.known and DIM or BLUR
	hero.known = true
	-- With a weapon nothing is in front of them here, and like this what glows on it can't break their outline
	if not self.view.strolls then outline.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop end
	self.here, hero.patience = hero, 0
	hero.model.Parent = self.folder
	hero:rest(0)
	hero:vanish()
	self:_turn(self.view.turn)
	if self.view.strolls then hero:rest(0) else hero:play("turn", true, true) end
	outline.FillColor, outline.FillTransparency, outline.OutlineColor = DARK, 0, colors.color
	if met then
		Effects.tween(outline, 0.3, { FillTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, dark)
		Effects.tween(outline, 0.6, { OutlineColor = hero.edge }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, dark + 0.06)
	end
	task.delay(dark + GREET, function()
		if self.shown ~= turn then return end
		if self.view.strolls then hero:play(self.view.greet) elseif met then hero:play(stand and stand.greet or "victory") else hero:rest(0.5) end
	end)

	local lit = (met and LIT[id] or 1) * (self.view.lit or 1)
	CameraRig.key = KEY * lit
	self.stage:light(colors, changes and 0.3 or nil, lit, self.view.strolls and "Light" or hero.def.element)
	self.stage.things:show(id, colors)
	Effects.sigil(PLACE + v3(0, 0.12, 0), colors.color, 9, 0.7)
	Effects.burst(PLACE + v3(0, 2.4, 2), "sparkle", colors.color, 12, 0.6, -3)
	-- The camera gives way for the entrance and comes close again
	self:_giveRoom(self.view.strolls and 0 or BACK, 0.5, changes and 0.3 or nil)
	task.delay(dark + GREET + LEAP, function()
		if self.shown == turn then self:_settle(1.1) end
	end)
end

-- The hero shows one of their moves, "basic", "skill", "special" or "ultimate", while the camera gives them room.
function HeroShowcase:perform(slot)
	if self.here ~= self.hero then return end
	local hero, shown = self.hero, SHOWN[self.hero.id]
	local act = table.clone(hero.acts[shown and shown[slot] or slot])
	-- Nobody draws the light behind the weapon here, unless the act does it by itself
	act.strokes = nil
	for _, cue in act.cues or {} do act.strokes = act.strokes or cue.stroke ~= nil end
	self.shown += 1
	local turn, color = self.shown, Colors(hero.def).color
	local hit, length = hero:play(act)
	self:_giveRoom(ROOM, 0.45, 0.25)
	task.delay(hit, function()
		if self.shown ~= turn then return end
		if hero.archer and act.aim then Effects.arrow(hero.archer:release().Position, PLACE + hero.spot.LookVector * 30 + v3(0, 4, 0), color, 0.3, 1) end
		if act.hit then
			self.stage:pulse()
			Effects.shockwave(PLACE + v3(0, 0.12, 0), color, 7, 0.5)
		end
	end)
	task.delay(math.max(0.8, length - 0.5), function()
		if self.shown == turn then self:_settle(0.9) end
	end)
end

-- They are glad: somebody has taken them into the team, or lets them lead it.
function HeroShowcase:cheer()
	if self.here ~= self.hero then return end
	local stand = Stands[self.hero.id]
	self.hero:play(stand and stand.greet or "victory")
end

function HeroShowcase:destroy()
	self.shown += 1
	for _, hero in self.heroes do hero.model:Destroy() end
	self.folder:Destroy()
	World.dusk(false, 0)
	CameraRig.key = 0
	CameraRig.release()
end

return HeroShowcase
