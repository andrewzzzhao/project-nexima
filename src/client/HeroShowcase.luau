-- Shows one hero big on the star stage, in the part of the screen that a menu leaves free. Dragging there turns them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = ReplicatedStorage.Shared.Data
local Acts = require(Data.Acts)
local Colors = require(Data.Colors)
local Strolls = require(Data.Strolls)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local CharacterModels = require(script.Parent.CharacterModels)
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
-- are here like on the island, without their weapon (see Data.Strolls). lit: how much of the light in front of them they get
local VIEW = { low = -0.5, high = 7, wide = 6.2, above = 1.1, turn = 14 }
local BACK = 3.4 -- how much farther away it is while they come and swing their weapon
local ROOM = 2.4 -- the same while they show one of their moves
local DEGREES = 0.45 -- they turn for each pixel dragged
local SWAY, SWING = v3(0.32, 0.1, 0), 4.5 -- studs to each side, and seconds: the camera never quite stands still, that gives the stage depth
local DARK = Color3.fromRGB(18, 14, 52) -- how they look while they come and go
local LEAVES = 0.22 -- seconds that the dark shape of the one before stays
local GREET = 0.46 -- seconds from then until they show what they can do
local LEAP = 0.6 -- seconds that the camera leaves them room for that, because some of them jump for joy
local KEY = 0.75 -- how bright the lamp beside the camera is, see CameraRig
-- How much of the light in front of them they get, where it isn't 1: in all of it, pale skin and pale hair are nothing but white
local LIT = { Kai = 0.6, Juno = 0.5, Sable = 0.6, Astra = 0.8, Tolly = 0.6, Mira = 0.5, Orion = 0.8, Celeste = 0.45 }
-- Seconds that they stay a dark shape, and the same when one sees them for the first time: until then what is painted on them is a
-- blur, because Roblox only loads it sharply once it is drawn large
local DIM, BLUR = 0.14, 0.55
local EDGE = 0.45 -- how much of their colour is in the line around them
-- What they show for a move that has no act of its own name, or one that leaves the picture
local SHOWN = {
	Kai = { ultimate = "whirl" }, Astra = { ultimate = "dawn" }, Bram = { ultimate = "fortress" }, Juno = { ultimate = "skillReady" },
	Mira = { ultimate = "wishes" }, Orion = { skill = "opens", ultimate = "draws" }, Sable = { ultimate = "special" }, Tolly = { ultimate = "finale" },
	Celeste = { basic = "shot", skill = "skillReady", special = "skyDraw", ultimate = "decree" },
}

-- How some of them stand here: all of their weapon is in the picture, and its broad side is towards the camera. pose is as in
-- Data.Acts, without the seconds. roll: degrees that the weapon is turned in the hand. slide: studs that it is pushed through
-- it, so that a staff stands on the ground. greet: what they show when they have come, if a victory would leave the picture
local STANDS = {
	Kai = {
		fidgets = { "ember" }, greet = "boost", roll = 45,
		pose = { right = { 0.15, -0.3, 0.62, 30 }, blade = { 0.2, 0.66, -0.72 } },
	},
	Astra = {
		fidgets = { "hair" }, roll = -43,
		pose = {
			hips = { 0, 0, 0, 0, -1 }, chest = { 0, -3 }, head = { 0, -2 }, right = { -0.28, -0.3, 0.5, 26 }, left = { -0.28, -0.3, 0.5, 26 },
			blade = { 0, -1, 0.02 }, grab = { 1, -0.34 }, leftFoot = { -0.1, 0, 0.1, -12 }, rightFoot = { 0.1, 0, 0.1, 14 },
		},
	},
	Bram = {
		fidgets = { "knock" },
		pose = { left = { 0.42, -0.84, 0.12, 8 }, guard = { -0.1, 0, 1 }, right = { -0.34, -0.12, 0.3, 36, -50 } },
	},
	Mira = {
		fidgets = { "listen", "stars" }, roll = -75, slide = 1.75,
		pose = { right = { 0.36, -0.34, 0.5, 20 }, blade = { 0.1, 1, 0.04 }, plant = { 0 }, left = { 0.16, -0.78, 0.3, 14 } },
	},
	Juno = { slide = 1.5, pose = {} },
	Orion = { greet = "arrive", pose = {} },
	Sable = {
		fidgets = { "edge" }, roll = 86,
		pose = { right = { 0.42, -0.74, 0.2, 14 }, blade = { 0.56, -0.74, 0.36 } },
	},
}

-- Lets a hero stand as STANDS says, and go back to that after everything they do.
local function pose(hero)
	local stand = STANDS[hero.id]
	if not stand then return end
	local idle, stance = hero.acts.idle, table.clone(hero.acts.idle)
	for channel, row in stand.pose do stance[channel] = { { 0, table.unpack(row) } } end
	stance.fidgets = stand.fidgets or stance.fidgets
	Acts.fill(stance, {})

	local acts = table.clone(hero.acts)
	acts.idle = stance
	for _, name in stance.fidgets do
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
	hero.acts, hero.acting.stance = acts, stance

	if not hero.grip then return end
	local weapon = hero.model.Weapon
	local way = hero.grip.C1.Rotation:Inverse() * (weapon.Tip.Position - weapon.Base.Position).Unit
	hero.held *= CFrame.fromAxisAngle(way, math.rad(stand.roll or 0)) * CFrame.new(way * -(stand.slide or 0))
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

-- The free part has another place from now on: a page needs the room, or gives it back. The hero moves there with it.
function HeroShowcase:move(position, size)
	self.area.Position, self.area.Size = position, size
	self.still = os.clock() + 0.2 -- it has been told already
	self:_aim(0.5)
end

function HeroShowcase:_turn(degrees)
	self.turned = degrees
	self.hero:place(CFrame.new(PLACE) * CFrame.Angles(0, math.rad(degrees), 0))
end

-- A hero for this stage. They wait far below it until they are wanted, because a body that has just been made is drawn late.
function HeroShowcase:_call(id)
	local hero = self.heroes[id]
	if hero then return hero end
	hero = CharacterModels.create(id, self.view.strolls and Strolls.of(id))
	hero:soften()
	if not self.view.strolls then pose(hero) end
	Audio.prepare(false, { id })
	-- With a weapon nothing is in front of them here, and like this what glows on it can't break their outline
	if not self.view.strolls then hero.outline.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop end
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

-- Brings a hero onto the stage: the one before turns into a dark shape at once, and out of it steps the next one, into the light
-- and with an entrance of their own. Someone the player hasn't met stays a shadow.
function HeroShowcase:show(id, met)
	local before = self.hero
	if before and before.id == id then return end
	self.shown += 1
	local turn, hero = self.shown, self:_call(id)
	local colors, stand, outline = Colors(hero.def), STANDS[id], hero.outline
	local dark = hero.known and DIM or BLUR
	hero.known = true
	Audio.play("ui.hero")
	if before then
		before.patience, before.model.Parent = math.huge, self.waiting
		before.outline.FillColor, before.outline.OutlineColor = DARK, colors.color
		Effects.tween(before.outline, 0.07, { FillTransparency = 0 })
		task.delay(LEAVES, function()
			if self.hero ~= before and self.folder.Parent then self:_send(before) end
		end)
	end

	self.hero, hero.patience = hero, 0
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
		if self.view.strolls then hero:play("wave") elseif met then hero:play(stand and stand.greet or "victory") else hero:rest(0.5) end
	end)

	local lit = (met and LIT[id] or 1) * (self.view.lit or 1)
	CameraRig.key = KEY * lit
	self.stage:light(colors, before and 0.4 or nil, lit, self.view.strolls and "Light" or hero.def.element)
	Effects.sigil(PLACE + v3(0, 0.12, 0), colors.color, 9, 0.7)
	Effects.burst(PLACE + v3(0, 2.4, 2), "sparkle", colors.color, 12, 0.6, -3)
	-- The camera gives way for the entrance and comes close again
	self:_look(self.from + (self.from - self.at).Unit * BACK, self.at + v3(0, 0.5, 0), before and 0.3 or nil, Enum.EasingStyle.Quad)
	task.delay(dark + GREET + LEAP, function()
		if self.shown == turn then self:_settle(1.1) end
	end)
end

-- The hero shows one of their moves, "basic", "skill", "special" or "ultimate", while the camera gives them room.
function HeroShowcase:perform(slot)
	local hero, shown = self.hero, SHOWN[self.hero.id]
	local act = table.clone(hero.acts[shown and shown[slot] or slot])
	-- Nobody draws the light behind the weapon here, unless the act does it by itself
	act.strokes = nil
	for _, cue in act.cues or {} do act.strokes = act.strokes or cue.stroke ~= nil end
	self.shown += 1
	local turn, color = self.shown, Colors(hero.def).color
	local hit, length = hero:play(act)
	local back = (self.from - self.at).Unit * ROOM
	self:_look(self.from + back, self.at + v3(0, 0.45, 0), 0.25, Enum.EasingStyle.Quad)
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
	local stand = STANDS[self.hero.id]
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
