-- The stage follows the story: for a big move the floor, the ruins and the sky go dark, so that its effect is the strongest light
-- there is. The figures keep theirs. The lamps around the floor go out, and at the climax they flare up one after another.
local CameraRig = require(script.Parent.CameraRig)
local Effects = require(script.Parent.Effects)
local Skies = require(script.Parent.Skies)
local UIKit = require(script.Parent.UIKit)

local StageLight = {}
StageLight.__index = StageLight

local up, v3 = Vector3.yAxis, Vector3.new
local rgb, WHITE = Color3.fromRGB, Color3.new(1, 1, 1)

-- What one may want to tune
local DOWN, BACK = 0.15, 0.4 -- seconds until it is dark, and until it is light again
local LATEST = 3 -- after the last blow it stays dark until the camera cuts back to the field, but never longer than this
local FLOOR, LINES, POOL, MIST = 0.52, 0.75, 0.3, 0.28 -- how much light the floor, its golden lines, the soft light in its middle and the mist keep
local NIGHT, VEIL = rgb(17, 10, 54), 0.5 -- the colour before ruins and sky, and how much of them it hides
local RUINS = 0.66 -- the same during a film, which has a sky of its own: there it only lies before the ruins
local OUT = Effects.neon(rgb(52, 38, 74)) -- the lamps while they are out

-- The veil is a ring of walls at the edge of the stage. Whatever is on the stage is before it, and all the rest behind it.
local NEAR = 39.9 -- how far away it is
local BEYOND = 64 -- from this far outside one would see the ring itself, so it isn't there
local HEIGHTS = { 112, 36, 18, 2, -26 } -- from its top to its foot
local WHOLE, FOOT = { 1, 1, 1, 1, 1 }, { 0, 0, 0.4, 1, 1 } -- how much of the veil there is at each of them: all of it, or only what lies before the ruins

-- The flares
local EACH, FLARE = 0.045, 0.55 -- seconds until the next lamp follows, and how long each of them burns
local COLUMN, THIN, CLOSE = 8, 1.1, 18 -- the light over each of them, in studs, and how near to the camera there is none

-- parts: what Arena.build says about its stage: floor and lines (parts and their colours), lamps (all around, the first one behind the
-- enemies, all of them gold), pool (a label, and soft is how clear it is) and mist (surfaces with pictures)
function StageLight.new(parent, center, parts)
	local self = setmetatable({ center = center, parts = parts, level = 0, from = 0, goal = 0, at = 0, seconds = 0, walls = {}, columns = {}, hues = {}, full = 1 }, StageLight)
	local folder = UIKit.new("Folder", { Name = "StageLight" }, parent)
	local function hang(place, width, heights)
		local wall = { place = place, beams = Skies.pile(folder, place, width, heights) }
		for _, beam in wall.beams do beam.Enabled = false end
		table.insert(self.walls, wall)
		return wall.beams
	end
	Skies.surround(center, NEAR, function(place) hang(place, 2 * NEAR * math.tan(math.pi / Skies.SIDES), HEIGHTS) end)
	self.lid = hang(CFrame.lookAt(center + up * HEIGHTS[1], center, Vector3.zAxis), NEAR * 2.1, { NEAR * 1.05, NEAR * -1.05 })[1]
	for i, lamp in parts.lamps do
		local beam = Effects.tail(lamp, Vector3.zero, up * COLUMN, THIN, WHITE, 0.1)
		beam.Enabled = false
		self.columns[i] = beam
	end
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

-- It gets dark within some seconds. ruins: for a film with a sky of its own, the colour of what stands around the stage.
function StageLight:dark(seconds, ruins)
	self.film, self.late = ruins ~= nil, nil
	local color = ColorSequence.new(ruins or NIGHT)
	for _, wall in self.walls do
		for _, beam in wall.beams do beam.Color = color end
	end
	self:_go(1, seconds or DOWN)
	if seconds ~= 0 then self:_show() end
end

-- And light again. after: the last blow has landed. Its picture stays as it is, and the light comes with the cut to the next one.
function StageLight:lift(seconds, after)
	if self.goal == 0 then return end
	self.late = after and os.clock() + LATEST or nil
	if not after then self:_go(0, seconds or BACK) end
end

-- The move is over: the light comes back with the next cut, or gently if there is none now.
function StageLight:back()
	if not self.late then return end
	self.late = os.clock() + 0.1
	CameraRig.atCut(function()
		if self.late then self:lift(0) end
	end)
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

function StageLight:_soften()
	self.parts.pool.ImageTransparency = 1 - (1 - self.parts.soft) * self.full * (1 - (1 - POOL) * self.level)
end

-- The colour of a lamp while nothing flares up.
function StageLight:_rest(lamp)
	local hue = self.hues[lamp]
	return hue == false and OUT or (hue or self.parts.gold):Lerp(OUT, self.level)
end

-- How dark it is, as self.level says.
function StageLight:_show()
	local parts, level = self.parts, self.level
	for list, kept in { [parts.floor] = FLOOR, [parts.lines] = LINES } do
		local share = 1 - (1 - kept) * level
		for part, color in list do part.Color = Color3.new(color.R * share, color.G * share, color.B * share) end
	end
	self:_soften()
	for _, surface in parts.mist do surface.Brightness = 1 - (1 - MIST) * level end
	local shares, strong = self.film and FOOT or WHOLE, (self.film and RUINS or VEIL) * level
	for i = 1, #HEIGHTS - 1 do
		local seen = NumberSequence.new(1 - shares[i] * strong, 1 - shares[i + 1] * strong)
		for _, wall in self.walls do
			if wall.beams[i] then wall.beams[i].Transparency = seen end
		end
	end
	self.lid.Transparency = NumberSequence.new(1 - shares[1] * strong)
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
	if self.level > 0 then -- walls between the camera and the stage aren't there
		self.hung = true
		local eye = workspace.CurrentCamera.CFrame.Position
		local far = ((eye - self.center) * v3(1, 0, 1)).Magnitude > BEYOND
		for _, wall in self.walls do
			local there = not far and (eye - wall.place.Position):Dot(wall.place.LookVector) > 0
			for _, beam in wall.beams do beam.Enabled = there end
		end
	elseif self.hung then
		self.hung = nil
		for _, wall in self.walls do
			for _, beam in wall.beams do beam.Enabled = false end
		end
	end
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
