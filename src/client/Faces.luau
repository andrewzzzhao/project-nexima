-- Faces: they blink, and they show what somebody feels. The attribute Face of a model names one of the expressions below;
-- without it they look as usual. Most heroes have FaceControls, which move the muscles of a face. Celeste has one part for each
-- of five faces instead, and then the one that comes closest is shown.
local RunService = game:GetService("RunService")

local Faces = {}

local AWAY = CFrame.new(0, 6000, 0) -- where faces are that don't show: too far to be seen, even their outline
local BLINK_TIME = 0.07 -- seconds for the eyes to close, and again to open
local CALM = 0.8 -- a new expression is to be seen for so many seconds before the next blink
local LETTER, SYLLABLE = 0.045, 0.16 -- seconds that it takes to say one
local SPEED = 15 -- how fast one expression turns into another

-- How far each muscle moves, from 0 to 1. Those without a side do the same on both. part: the face of heroes who have several.
-- They are stronger than those of people: a face is small in the picture, and half an expression looks like none.
local EXPRESSIONS = {
	Open = {}, -- as usual
	Closed = { part = "Closed", EyeClosed = 1 },
	Calm = { EyeClosed = 0.45, LipCornerPuller = 0.4 },
	Smile = { part = "Smile", LipCornerPuller = 0.9, Dimpler = 0.5, CheekRaiser = 0.4, InnerBrowRaiser = 0.4, OuterBrowRaiser = 0.3 }, -- quiet, with open eyes
	Stern = { part = "Stern", BrowLowerer = 1, EyeClosed = 0.15, LipCornerDown = 0.5, NoseWrinkler = 0.3 },
	Teeth = { part = "Stern", BrowLowerer = 1, NoseWrinkler = 0.7, EyeClosed = 0.15, LipStretcher = 1, UpperLipRaiser = 0.9, LowerLipDepressor = 1 }, -- clenched
	Shout = { part = "Stern", BrowLowerer = 1, NoseWrinkler = 0.6, JawDrop = 1, LipStretcher = 1, UpperLipRaiser = 0.8 },
	Pain = { part = "Closed", BrowLowerer = 0.5, InnerBrowRaiser = 0.9, EyeClosed = 0.8, LipStretcher = 1, UpperLipRaiser = 0.6, LowerLipDepressor = 0.8, LipCornerDown = 0.5 },
	Wince = { part = "Closed", BrowLowerer = 1, NoseWrinkler = 0.8, LeftEyeClosed = 1, LeftCheekRaiser = 1, RightEyeClosed = 0.25, LipStretcher = 1, UpperLipRaiser = 0.9, LowerLipDepressor = 1 }, -- a blow: one eye shut, the teeth clenched
	Cheer = { part = "Happy", LipCornerPuller = 1, Dimpler = 0.8, CheekRaiser = 0.5, LipStretcher = 1, JawDrop = 0.85, InnerBrowRaiser = 0.6, OuterBrowRaiser = 1 }, -- a laugh with open eyes
	Shock = { EyeUpperLidRaiser = 1, InnerBrowRaiser = 1, OuterBrowRaiser = 1, JawDrop = 0.8 },
	-- A smile is only seen from afar when the mouth is open. Wide open with the lips drawn apart, the last tooth on one side looks
	-- like a fang: it is part of a whole row when the corners of the mouth are stretched instead.
	Happy = { part = "Happy", LipCornerPuller = 1, Dimpler = 0.7, CheekRaiser = 0.9, LipStretcher = 0.7, JawDrop = 0.6, InnerBrowRaiser = 0.8, OuterBrowRaiser = 0.6, EyeClosed = 0.15 },
	Grin = { part = "Happy", LipCornerPuller = 1, Dimpler = 0.8, CheekRaiser = 0.8, LipStretcher = 1, JawDrop = 0.75, InnerBrowRaiser = 0.5, OuterBrowRaiser = 0.5 },
	Laugh = { part = "Happy", LipCornerPuller = 1, Dimpler = 0.8, CheekRaiser = 1, LipStretcher = 1, JawDrop = 0.85, InnerBrowRaiser = 1, OuterBrowRaiser = 0.2, EyeClosed = 1 },
	Smirk = { part = "Happy", RightLipCornerPuller = 1, RightDimpler = 1, RightLipStretcher = 0.6, JawDrop = 0.25, RightCheekRaiser = 0.7, RightOuterBrowRaiser = 1, LeftBrowLowerer = 0.8, EyeClosed = 0.2 },
	Blow = { Pucker = 1, CheekPuff = 0.5, BrowLowerer = 0.3, EyeClosed = 0.3 }, -- out goes the flame
	Wink = { part = "Happy", LipCornerPuller = 1, Dimpler = 0.6, LipStretcher = 0.7, JawDrop = 0.6, LeftEyeClosed = 1, LeftCheekRaiser = 1, RightInnerBrowRaiser = 0.7, RightOuterBrowRaiser = 0.6 },
}
local LIMITS = { -- of heroes who look wrong when a muscle moves all the way
	Tolly = { Dimpler = 0, LipCornerPuller = 0.9, LowerLipDepressor = 0.1 }, -- his teeth would come out through his lip
	Kai = { InnerBrowRaiser = 0.4 }, -- a bit of his forehead would come out through his hair
}
local SHUT = 0.9 -- of the muscle that brings Tolly's lips together: at rest they are open, and he looks as if he clenched his teeth
local OWN = { -- expressions that don't suit somebody: what they do instead, or which other one they take
	-- Tolly's teeth stand in the corners of his open mouth like fangs, and half open he looks frightened. So he smiles and grins with
	-- closed lips. Open, his mouth is a clean one only while his lips are pushed forward a bit and its corners are raised no more than halfway.
	Tolly = {
		Open = { LipsTogether = SHUT, LipCornerPuller = 0.6 },
		Closed = { LipsTogether = SHUT, LipCornerPuller = 0.6, EyeClosed = 1 },
		Calm = { LipsTogether = SHUT, LipCornerPuller = 0.6, EyeClosed = 0.45 },
		Stern = { LipsTogether = SHUT, BrowLowerer = 1, EyeClosed = 0.15, LipCornerDown = 0.4, NoseWrinkler = 0.3 },
		Teeth = { LipsTogether = SHUT, BrowLowerer = 1, EyeClosed = 0.15, LipCornerPuller = 0.3, NoseWrinkler = 0.6 },
		Pain = { LipsTogether = SHUT, BrowLowerer = 0.5, InnerBrowRaiser = 0.9, EyeClosed = 0.8, LipCornerDown = 0.5 },
		Wince = { LipsTogether = SHUT, BrowLowerer = 1, NoseWrinkler = 0.8, LeftEyeClosed = 1, LeftCheekRaiser = 1, RightEyeClosed = 0.25, LipCornerDown = 0.4 },
		Smirk = { LipsTogether = SHUT, RightLipCornerPuller = 0.9, LeftLipCornerPuller = 0.4, RightCheekRaiser = 0.7, RightOuterBrowRaiser = 1, LeftBrowLowerer = 0.8, EyeClosed = 0.2 },
		Happy = { LipsTogether = 1, LipCornerPuller = 0.9, CheekRaiser = 0.7, InnerBrowRaiser = 0.8, OuterBrowRaiser = 0.6, EyeClosed = 0.15 },
		Wink = { LipsTogether = 1, LipCornerPuller = 0.9, LeftEyeClosed = 1, LeftCheekRaiser = 1, RightInnerBrowRaiser = 0.7, RightOuterBrowRaiser = 0.6 },
		Grin = { LipsTogether = 1, LipCornerPuller = 1, CheekRaiser = 0.9, InnerBrowRaiser = 0.9, OuterBrowRaiser = 0.7, EyeClosed = 0.1 },
		Laugh = { Pucker = 0.7, JawDrop = 0.7, LipCornerPuller = 0.5, CheekRaiser = 0.8, InnerBrowRaiser = 1, OuterBrowRaiser = 0.2, EyeClosed = 1 },
		Cheer = { Pucker = 0.7, JawDrop = 0.6, LipCornerPuller = 0.5, CheekRaiser = 0.5, InnerBrowRaiser = 0.6, OuterBrowRaiser = 1 },
		Shout = { Pucker = 0.7, JawDrop = 1, LipCornerPuller = 0.4, BrowLowerer = 1, NoseWrinkler = 0.4 },
		Shock = { Pucker = 0.7, JawDrop = 1, LipCornerPuller = 0.2, EyeUpperLidRaiser = 1, InnerBrowRaiser = 1, OuterBrowRaiser = 1 },
	},
	Sable = { Grin = "Happy", Laugh = "Smirk" },
	Orion = { Grin = "Happy" },
	Bram = { Grin = "Happy" },
	Astra = { Happy = { LipCornerPuller = 1, Dimpler = 0.7, LipStretcher = 0.7, JawDrop = 0.5, CheekRaiser = 0.4, OuterBrowRaiser = 0.3 } }, -- narrow eyes
}

local MIDDLE = { JawDrop = true, Pucker = true, LipsTogether = true, UpperLipSuck = true, LowerLipSuck = true } -- there is only one of each

local TALK = { Tolly = { LipsTogether = 0, Pucker = 0.7, LipCornerPuller = 0.45 } } -- what lips do while somebody speaks, whatever the expression

local muscles = {} -- all that any expression uses
local function sides(face) -- gives every muscle that there are two of its two names
	for name, amount in table.clone(face) do
		if name == "part" or MIDDLE[name] or string.find(name, "^Left") or string.find(name, "^Right") then continue end
		face["Left" .. name], face["Right" .. name], face[name] = amount, amount, nil
	end
end
for _, list in { LIMITS, TALK } do
	for _, face in list do sides(face) end
end
for _, own in OWN do
	for name, face in own do
		if type(face) == "table" then sides(face) else own[name] = EXPRESSIONS[face] end
	end
end
local function uses(face)
	for name in face do
		if name ~= "part" then muscles[name] = true end
	end
end
for _, face in EXPRESSIONS do
	sides(face)
	uses(face)
end
for _, own in OWN do
	for _, face in own do uses(face) end
end

-- Gives a face the look that another one of the same hero has right now.
function Faces.copy(from, to)
	for name in muscles do to[name] = from[name] end
end

-- Somebody says something: their mouth moves as long as that takes, but not for more seconds than most.
function Faces.speak(model, text, most)
	local seconds = math.min(most or math.huge, #text * LETTER)
	model:SetAttribute("Speaks", os.clock() + math.floor(seconds / SYLLABLE) * SYLLABLE)
end

-- Until the model is removed. who: the name of the hero, if it isn't that of the model.
function Faces.live(model, who)
	local controls = model.Head:FindFirstChildOfClass("FaceControls")
	-- Several faces change places. Made invisible, they would hold up the whole body for as long as a blink takes (see
	-- CharacterModels).
	local parts, seats, shown = {}, {}, "Open"
	local function show(name, on) parts[name].Weld.C0 = on and seats[name] or AWAY * seats[name] end
	for _, part in model:GetChildren() do
		local name = string.match(part.Name, "^Face(%a+)$")
		if not name then continue end
		-- Written down the first time: a hero who comes back to a menu or into the battle still has the faces that didn't show
		-- when they left far away
		local seat = part.Weld:GetAttribute("Seat") or part.Weld.C0
		part.Weld:SetAttribute("Seat", seat)
		parts[name], seats[name] = part, seat
		part.Transparency = 0
		show(name, name == shown)
	end
	local limits, own = LIMITS[who or model.Name] or {}, OWN[who or model.Name] or {}
	local talk = TALK[who or model.Name] or {}
	local now = {} -- how far every muscle has moved
	local left = 0 -- seconds until the eyes are shut
	local last -- the expression of the frame before
	while controls or parts.Open do
		-- In every frame, right after the animations: Roblox's clips for walking characters move the eyes too
		local delta = RunService.PreSimulation:Wait()
		if not model.Parent then return end
		left -= delta
		if left < -BLINK_TIME then left = math.random() * 3 + 1.5 end
		local closed = math.max(0, 1 - math.abs(left) / BLINK_TIME)
		local wanted = model:GetAttribute("Face") or "Open"
		local face = own[wanted] or EXPRESSIONS[wanted]
		if wanted ~= last and left > BLINK_TIME then left = math.max(left, CALM) end
		last = wanted
		if controls then
			local share, speaks = 1 - math.exp(-delta * SPEED), (model:GetAttribute("Speaks") or 0) - os.clock()
			for name in muscles do
				local goal, before = speaks > 0 and talk[name] or math.min(face[name] or 0, limits[name] or 1), now[name] or 0
				local value = math.abs(goal - before) < 0.004 and goal or before + (goal - before) * share
				now[name] = value
				if name == "LeftEyeClosed" or name == "RightEyeClosed" then value = math.max(value, closed) end
				if name == "JawDrop" and speaks > 0 then -- syllable by syllable, and each is a bit different from the last one
					value = 0.12 + 0.6 * math.abs(math.sin(math.pi * speaks / SYLLABLE)) * (0.55 + 0.45 * math.sin(speaks * 11))
				end
				if controls[name] ~= value then controls[name] = value end
			end
		else
			-- She blinks while she smiles, too
			local part = (not face.part or face.part == "Smile") and closed > 0.4 and "Closed" or parts[face.part] and face.part or "Open"
			if part ~= shown then
				show(shown, false)
				show(part, true)
				shown = part
			end
		end
	end
end

return Faces
