-- The stage follows the story: for a big move the floor, the ruins and the sky go dark, so that its effect is the strongest light
-- there is. The figures keep theirs. The lamps around the floor go out, and at the climax they flare up one after another.
local CameraRig = require(script.Parent.CameraRig)
local Effects = require(script.Parent.Effects)
local Haze = require(script.Parent.Haze)
local Ruins = require(script.Parent.Ruins)
local UIKit = require(script.Parent.UIKit)

local StageLight = {}
StageLight.__index = StageLight

local up = Vector3.yAxis
local rgb, WHITE = Color3.fromRGB, Color3.new(1, 1, 1)

-- What one may want to tune (see Haze for ruins, sky and mist)
local DOWN, BACK = 0.15, 0.5 -- seconds until it is dark, and until it is light again
local DAY = 0.25 -- how dark it is between the moves, too: by a tenth, or the pale floor and gate would be as bright as skin and white clothes
local LATEST = 3 -- after the last blow it stays dark until the camera cuts back to the field, but never longer than this
local FLOOR, LINES, POOL = 0.52, 0.75, 0.3 -- how much light the floor, its golden lines and the soft light in its middle keep
StageLight.DEPTHS = { basic = 0.42, skill = 0.73, special = 1, ultimate = 1 } -- how much of that a move takes: 20, 35 and 48 % of the light
local HELD = 0.5 -- the share of it for a small move in front of a guardian, who has made it dark already
local RESTS = { floor = 0.62, lines = 0.85, pool = 0.5 } -- and how much in a night between the moves (see night)
local OUT = Effects.neon(rgb(52, 38, 74)) -- the lamps while they are out

-- The flares
local EACH, FLARE = 0.045, 0.55 -- seconds until the next lamp follows, and how long each of them burns
local COLUMN, THIN, CLOSE = 8, 1.1, 18 -- the light over each of them, in studs, and how near to the camera there is none

-- parts: what Arena.build says about its stage: floor and lines (parts and their colours), lamps (all around, the first one behind the
-- enemies, all of them gold) and pool (a label, and soft is how clear it is)
function StageLight.new(parent, center, parts, arena)
	local self = setmetatable({ parts = parts, haze = Haze.new(parent, center), stones = Ruins.new(arena), level = DAY, from = DAY, goal = DAY, base = DAY, at = 0, seconds = 0, eve = 0, columns = {}, hues = {}, full = 1 }, StageLight)
	for i, lamp in parts.lamps do
		local beam = Effects.tail(lamp, Vector3.zero, up * COLUMN, THIN, WHITE, 0.1)
		beam.Enabled = false
		self.columns[i] = beam
	end
	self:backdrop(nil, 0)
	self:_show()
	self.unwatch = CameraRig.watch(function() self:_update() end)
	return self
end

function StageLight:_go(goal, seconds)
	self.from, self.goal, self.at, self.seconds = self.level, goal, os.clock(), seconds
	if seconds == 0 then
		self.level = goal
		self:_show()
	end
end

-- It gets dark within some seconds. ruins: for a film with a sky of its own, the colour of what stands around the stage. share: how
-- dark, if it isn't all the way.
function StageLight:dark(seconds, ruins, share)
	self.ruins, self.late = ruins, nil
	self:_go(share or 1, seconds or DOWN)
	if seconds ~= 0 then self:_show() end
end

-- For a move that begins. slot: what kind of move it is. guarded: whether a guardian is there.
function StageLight:step(slot, guarded)
	local share = StageLight.DEPTHS[slot] or StageLight.DEPTHS.basic
	if guarded and share < 1 then share *= HELD end
	self.base = guarded and 0 or DAY
	if self.level <= share or self.ruins then return self:dark(nil, nil, share) end
	-- The move before was darker, and its picture is still there
	self:dark(0, nil, self.level)
	local goal, at = self.goal, self.at
	CameraRig.atCut(function()
		if self.goal == goal and self.at == at and not self.late then self:dark(0, nil, share) end
	end)
end

-- With the first picture after a move, the evening on the stage turns into day within some seconds. guarded: as in step
function StageLight:day(seconds, guarded)
	self.base = guarded and 0 or DAY
	self.ruins, self.late = nil, nil
	if self.goal ~= self.base then self:_go(self.base, seconds or BACK) end
	self:_show()
end

-- How much darker it is than between the moves, from 0 to 1.
function StageLight:past() return math.max(0, (self.level - DAY) / (1 - DAY)) end

-- And light again, all of it if a film has a sky of its own. after: the last blow has landed. Its picture stays as it is, and the light comes with the cut to the next one.
function StageLight:lift(seconds, after)
	local goal = self.ruins and 0 or self.base
	if self.goal == goal then return end
	self.late = after and os.clock() + LATEST or nil
	if not after then self:_go(goal, seconds or BACK) end
end

-- The move is over: the light comes back with the next cut, or gently if there is none now.
function StageLight:back()
	if not self.late then return end
	self.late = os.clock() + 0.1
	CameraRig.atCut(function()
		if self.late then self:day(nil, self.base == 0) end
	end)
end

-- For as long as a giant brings the night along: whenever nothing else makes it dark, what stands around the stage lies in a colour,
-- and the floor is darker than by day. Only the lamps burn as always. color: nil ends it.
function StageLight:night(color, seconds)
	local from, goal, turning = self.eve, color and 1 or 0, {}
	self.tone, self.turning = color or self.tone, turning
	if from == goal then return end
	local function set(t)
		if self.turning ~= turning then return end
		self.eve = from + (goal - from) * t
		self:_show()
	end
	if seconds > 0 then task.spawn(Effects.animate, seconds, set) else set(1) end
end

-- The climax: the lamps flare up in a colour, from behind the enemies along both sides, until they meet behind the team.
function StageLight:flare(color)
	self.flared, self.color = os.clock(), color
	for _, beam in self.columns do beam.Color = ColorSequence.new(color:Lerp(WHITE, 0.35)) end
end

-- A guardian has a light of its own (see GuardianSky). Only this module writes what both of them change, or each would undo the other.
-- color: in which one a lamp burns from now on, false: in none, nil: gold as always
function StageLight:hue(lamp, color)
	self.hues[lamp] = color
	if not self.flared then lamp.Color = self:_rest(lamp) end
end

-- share: how much is left of the soft light in the middle
function StageLight:ebb(share)
	self.full = share
	self:_soften()
end

-- What stands around the stage steps back while there is a fight: a veil of one quiet colour takes some of its own colours and of its
-- contrast. look: that of a guardian (see GuardianSky), nil: the usual one, false: none. It comes within some seconds.
local QUIET, GLOOMY = { 0.24, rgb(116, 104, 158) }, { 0.26, rgb(20, 12, 34) }
function StageLight:backdrop(look, seconds)
	local calm = look == false and { 0, self.haze.calmed } or (not look or look.free) and QUIET or { look.back or GLOOMY[1], GLOOMY[2] }
	self.calming = { from = self.haze.calm, tone = self.haze.calmed, goal = calm, at = os.clock(), seconds = seconds }
end

-- Something see-through is wider than the ring in which that veil hangs, and would lie behind its sides: the veil goes away within some
-- seconds. nil: it is there again.
function StageLight:bare(seconds)
	local token = {}
	self.baring = token
	if not seconds then return self.haze:thin(1) end
	task.spawn(Effects.animate, seconds, function(t)
		if self.baring == token then self.haze:thin(1 - t) end
	end)
end

function StageLight:_calm(now)
	local way = self.calming
	local t = way.seconds > 0 and math.min(1, (now - way.at) / way.seconds) or 1
	if t == 1 then self.calming = nil end
	self.haze.calm, self.haze.calmed = way.from + (way.goal[1] - way.from) * t, way.tone:Lerp(way.goal[2], t)
	self.haze:show(self.level, self.ruins, self.eve, self.tone)
end

-- on: whether there is the mist of the day.
function StageLight:mist(on)
	self.haze.day = on
	self.haze:show(self.level, self.ruins, self.eve, self.tone)
end

function StageLight:_soften()
	self.parts.pool.ImageTransparency = 1 - (1 - self.parts.soft) * self.full * self:_kept(POOL, RESTS.pool)
end

-- How much is left of a light that keeps some of it for a big move, and some of it in the night between the moves.
function StageLight:_kept(move, night) return 1 - (1 - move) * self.level - (1 - night) * self.eve * (1 - self.level) end

-- The colour of a lamp while nothing flares up.
function StageLight:_rest(lamp)
	local hue = self.hues[lamp]
	return hue == false and OUT or (hue or self.parts.gold):Lerp(OUT, self:past())
end

-- How dark it is, as self.level says.
function StageLight:_show()
	local parts, level = self.parts, self.level
	for list, share in { [parts.floor] = self:_kept(FLOOR, RESTS.floor), [parts.lines] = self:_kept(LINES, RESTS.lines) } do
		for part, color in list do part.Color = Color3.new(color.R * share, color.G * share, color.B * share) end
	end
	self:_soften()
	self.stones:show(self.ruins, level)
	self.haze:show(level, self.ruins, self.eve, self.tone)
	if not self.flared then
		for _, lamp in parts.lamps do lamp.Color = self:_rest(lamp) end
	end
end

function StageLight:_update()
	local now = os.clock()
	if self.late and now > self.late then self:lift() end
	if self.level ~= self.goal then
		self.level = self.from + (self.goal - self.from) * math.min(1, (now - self.at) / self.seconds)
		self:_show()
	end
	if self.calming then self:_calm(now) end
	self.haze:watch(workspace.CurrentCamera.CFrame.Position)
	if self.flared then self:_burn(now - self.flared) end
end

-- The lamps, so many seconds after the climax.
function StageLight:_burn(time)
	local parts, count, eye = self.parts, #self.columns, workspace.CurrentCamera.CFrame.Position
	local over = time > EACH * count / 2 + FLARE
	for i, beam in self.columns do
		local t = (time - EACH * math.min(i - 1, count + 1 - i)) / FLARE
		local strong = over and 0 or math.clamp(t / 0.12, 0, 1) * math.clamp(1.12 - t, 0, 1)
		beam.Enabled, beam.Width0, beam.Width1 = strong > 0 and (parts.lamps[i].Position - eye).Magnitude > CLOSE, THIN * strong, THIN * strong
		parts.lamps[i].Color = self:_rest(parts.lamps[i]):Lerp(self.color:Lerp(WHITE, 0.25), strong)
	end
	if over then self.flared = nil end
end

function StageLight:destroy() self.unwatch() end

return StageLight
