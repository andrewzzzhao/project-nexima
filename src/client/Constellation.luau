-- Figures made of stars, drawn on the sky or into the air. What shines are the stars, each with four points; the lines between them
-- are as thin as a hair and only show what belongs together. Every piece comes at its own time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Effects = require(script.Parent.Effects)

local Constellation = {}
Constellation.__index = Constellation

local WHITE = Color3.new(1, 1, 1)
local BORN, FLARE, GOES = 0.09, 0.32, 0.14 -- seconds: a star opens, how long everything is brighter after that, and going out
-- A line: its glow and what is inside it. { how wide, how white, how clear, how much light it adds to what is behind it, how bright }
local LAYERS = { { 9, 0, 0.5, 1, 1.3 }, { 1, 0.3, 0, 0.7, 2.2 } }

-- seconds: how long it can be seen at most. place: where it is, a CFrame or a function that returns it; its stars are placed as seen
-- from there. thin: how wide a line is, in studs.
function Constellation.new(color, seconds, place, thin)
	local self = setmetatable({ color = Effects.neon(color), pale = color:Lerp(WHITE, 0.72), place = place, thin = thin or 0.05, light = 1, shine = 1, pieces = {}, flared = -9, dies = math.huge, began = os.clock() }, Constellation)
	self.holder = Effects.makePart(self:_where(), Vector3.one, seconds + 0.1)
	self.holder.Name = "Constellation"
	task.spawn(Effects.animate, seconds, function()
		if self.holder.Parent then self:_draw() end
	end)
	return self
end

function Constellation:_where() return type(self.place) == "function" and self.place() or self.place end

function Constellation:age() return os.clock() - self.began end

-- A place on it, for a lamp for example
function Constellation:point(at)
	local spot = Instance.new("Attachment")
	spot.Position = at
	spot.Parent = self.holder
	return spot
end

-- A star that comes after some seconds (at once without them). size: from point to point, in studs. Returns it: its at can be moved.
function Constellation:star(at, size, born)
	local spot, gui, label = self:point(at), Instance.new("BillboardGui"), Instance.new("ImageLabel")
	gui.LightInfluence, gui.Brightness, gui.Size = 0, 2.6, UDim2.new()
	label.BackgroundTransparency, label.Size, label.Image, label.ImageColor3, label.Parent = 1, UDim2.fromScale(1, 1), Images.sparkle, self.pale, gui
	gui.Parent = spot
	local star = { at = at, spot = spot, gui = gui, label = label, size = size, born = born or self:age(), phase = #self.pieces * 1.9 }
	table.insert(self.pieces, star)
	return star
end

-- A line from one place to another that is drawn within some seconds. Returns it: its from and to can be moved.
function Constellation:line(from, to, born, draws)
	local start, tip, beams = self:point(from), self:point(from), {}
	for i, layer in LAYERS do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1, beam.FaceCamera, beam.Segments, beam.ZOffset = start, tip, true, 1, 0.3 + i * 0.1
		beam.Color, beam.Transparency = ColorSequence.new(self.color:Lerp(WHITE, layer[2])), NumberSequence.new(layer[3])
		beam.LightInfluence, beam.LightEmission = 0, layer[4]
		if i == 1 then -- soft at its sides, but not at its ends: only the middle of a round glow, stretched over all of it
			beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = Images.glow, Enum.TextureMode.Stretch, 0.06, 0
			beam:SetTextureOffset(0.47)
		end
		beam.Parent = self.holder
		beams[beam] = layer
	end
	local line = { from = from, to = to, start = start, tip = tip, beams = beams, born = born or self:age(), draws = draws or 0.06 }
	table.insert(self.pieces, line)
	return line
end

-- For a moment all of it is brighter.
function Constellation:flare() self.flared = self:age() end

-- From now on the lines have so much of their light, within some seconds. The stars keep theirs, if stars doesn't say how much of it.
function Constellation:dim(share, seconds, stars)
	local light, shine = self.light, self.shine
	local function set(t) self.light, self.shine = light + (share - light) * t, shine + ((stars or shine) - shine) * t end
	if seconds > 0 then task.spawn(Effects.animate, seconds, set) else set(1) end
end

-- It goes out, star by star in the order in which they came. lasts: how long that takes, as a share of how long they took.
function Constellation:out(lasts)
	self.dies, self.lasts = self:age(), lasts or 0.6
end

function Constellation:_draw()
	local now = self:age()
	self.holder.CFrame = self:_where()
	for _, piece in self.pieces do
		local since = now - piece.born
		local gone = math.clamp((now - self.dies - piece.born * (self.lasts or 0)) / GOES, 0, 1)
		local fresh = math.max(0, 1 - (now - math.max(self.flared, piece.born)) / FLARE)
		if piece.gui then
			local wide = piece.size * math.clamp(since / BORN, 0, 1) * (1 + 0.9 * fresh * fresh + 0.13 * math.sin(now * 8 + piece.phase)) * (1 - gone)
			piece.spot.Position, piece.label.Rotation = piece.at, 7 * math.sin(now * 1.6 + piece.phase)
			piece.gui.Size = UDim2.fromScale(wide, wide)
			if self.shine < 1 then piece.label.ImageTransparency = 1 - math.min(1, self.shine * (1 + fresh)) end
			continue
		end
		local wide, light = since > 0 and self.thin * (1 + 0.8 * fresh) * (1 - gone) or 0, self.light * (1 + 0.6 * fresh)
		local tip = piece.from:Lerp(piece.to, math.clamp(since / piece.draws, 0, 1))
		if piece.last == tip and piece.first == piece.from and piece.wide == wide and piece.light == light then continue end -- it is still
		piece.first, piece.last, piece.wide, piece.light = piece.from, tip, wide, light
		piece.start.Position, piece.tip.Position = piece.from, tip
		for beam, layer in piece.beams do
			beam.Width0, beam.Width1, beam.Brightness = wide * layer[1], wide * layer[1], layer[5] * light
			if self.shine < 1 then beam.Transparency = NumberSequence.new(1 - (1 - layer[3]) * math.min(1, self.shine * (1 + fresh))) end
		end
	end
end

return Constellation
