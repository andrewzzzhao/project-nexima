-- What is in the air behind a hero on the stage, by their element: embers rise, snow falls, sparks jump, light twinkles, and small
-- stars drift over a mist.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Data.Images)
local Effects = require(script.Parent.Effects)
local UIKit = require(script.Parent.UIKit)

local StageAir = {}
StageAir.__index = StageAir

local v2, v3 = Vector2.new, Vector3.new
local TOP, BOTTOM = Enum.NormalId.Top, Enum.NormalId.Bottom
local SPACE, GROUND = { v3(0, 5, 11), v3(36, 14, 11) }, { v3(0, 0.6, 10), v3(36, 0.5, 9) } -- both are behind the hero, never before a face
local GOES = 0.2 -- seconds until what was there before is gone, while the hero is a dark shape

local function range(a, b) return NumberRange.new(a, b) end
-- Each point: { when, how much, and by how much that may differ }
local function curve(...)
	local points = {}
	for i, point in { ... } do points[i] = NumberSequenceKeypoint.new(point[1], point[2], point[3] or 0) end
	return NumberSequence.new(points)
end

-- Each: a kind of particle from Effects, where it is, and what is different here
local STYLES = {
	Fire = {
		{ "glow", SPACE, {
			Rate = 16, Lifetime = range(2, 3.6), Speed = range(2, 4.5), EmissionDirection = TOP, SpreadAngle = v2(18, 18), Drag = 0.2, Acceleration = v3(0.5, 1.6, 0),
			Size = curve({ 0, 0 }, { 0.2, 0.34, 0.12 }, { 1, 0 }), Brightness = 2.2, LightEmission = 0.6,
		} },
	},
	Ice = {
		{ "sparkle", SPACE, {
			Texture = Images.Ice, Rate = 9, Lifetime = range(4, 6), Speed = range(1, 2.2), EmissionDirection = BOTTOM, SpreadAngle = v2(25, 25), Drag = 0, Rotation = range(0, 360), RotSpeed = range(-50, 50),
			Size = curve({ 0, 0.45, 0.18 }, { 1, 0.45, 0.18 }), Transparency = curve({ 0, 1 }, { 0.2, 0.15 }, { 0.75, 0.25 }, { 1, 1 }), Brightness = 1.3, LightEmission = 0.3,
		} },
	},
	Lightning = {
		{ "bolt", SPACE, { Rate = 1.4, Lifetime = range(0.12, 0.22), Speed = range(0, 0), Size = curve({ 0, 2.4, 0.8 }, { 1, 2.8, 0.8 }), Transparency = curve({ 0, 0.2 }, { 1, 0.6 }) } },
		{ "glow", SPACE, { Rate = 13, Lifetime = range(0.4, 0.9), Speed = range(4, 10), Drag = 2.5, Acceleration = v3(0, 2, 0), Size = curve({ 0, 0.3, 0.1 }, { 1, 0 }), Brightness = 2, LightEmission = 0.6 } },
	},
	Light = {
		{ "sparkle", SPACE, {
			Rate = 12, Lifetime = range(1.2, 2.6), Speed = range(0.2, 0.9), EmissionDirection = TOP, SpreadAngle = v2(30, 30), Drag = 0, RotSpeed = range(8, 34),
			Size = curve({ 0, 0 }, { 0.5, 0.8, 0.35 }, { 1, 0 }),
		} },
	},
	Void = {
		{ "starlet", SPACE, {
			Rate = 8, Lifetime = range(3, 5), Speed = range(0.4, 1.3), SpreadAngle = v2(180, 180), Drag = 0, Acceleration = Vector3.zero, RotSpeed = range(-40, 40),
			Size = curve({ 0, 0 }, { 0.25, 0.42, 0.16 }, { 0.75, 0.36, 0.14 }, { 1, 0 }),
		} },
		{ "wisp", GROUND, {
			Rate = 2.5, Lifetime = range(2.4, 3.8), Speed = range(0.3, 1), Acceleration = Vector3.zero, RotSpeed = range(-12, 12),
			Size = curve({ 0, 4.5, 1 }, { 1, 7, 1 }), Transparency = curve({ 0, 1 }, { 0.3, 0.72 }, { 0.65, 0.8 }, { 1, 1 }),
		} },
	},
}

-- position: where the hero stands. The camera looks at them from -Z.
function StageAir.new(parent, position)
	local self = setmetatable({ sets = {}, sources = {} }, StageAir)
	for _, place in { SPACE, GROUND } do
		self.sources[place] = Effects.makePart(CFrame.new(position + place[1]), place[2])
		self.sources[place].Parent = parent
	end
	return self
end

function StageAir:_make(element)
	local set = {}
	for i, info in STYLES[element] do
		set[i] = Effects.emitter(info[1], UIKit.WHITE)
		for key, value in info[3] do set[i][key] = value end
		set[i].Parent = self.sources[info[2]]
	end
	return set
end

-- From now on the air belongs to another element, in this colour. It is full of it at once.
function StageAir:turn(element, color)
	self.sets[element] = self.sets[element] or self:_make(element)
	for _, emitter in self.sets[element] do emitter.Color = ColorSequence.new(color:Lerp(UIKit.WHITE, 0.35), color) end
	local before = self.element
	if before == element then return end
	self.element = element
	for _, emitter in self.sets[element] do
		emitter.Enabled = true
		emitter:Emit(math.floor(emitter.Rate * emitter.Lifetime.Max / 2))
	end
	if not before then return end
	for _, emitter in self.sets[before] do emitter.Enabled = false end
	task.delay(GOES, function()
		if self.element == before then return end
		for _, emitter in self.sets[before] do emitter:Clear() end
	end)
end

return StageAir
