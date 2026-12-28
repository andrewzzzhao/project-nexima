-- Faces: they blink, and they show what somebody feels. The attribute Face of a model names one of the expressions below;
-- without it they look as usual. Most heroes have FaceControls, which move the muscles of a face. Celeste has one part for each
-- of four faces instead, and then the one that comes closest is shown.
local RunService = game:GetService("RunService")

local Faces = {}

local BLINK_TIME = 0.07 -- seconds for the eyes to close, and again to open
local SPEED = 15 -- how fast one expression turns into another

-- How far each muscle moves, from 0 to 1. Those without a side do the same on both. part: the face of heroes who have several.
local EXPRESSIONS = {
	Open = {}, -- as usual
	Closed = { part = "Closed", EyeClosed = 1 },
	Calm = { EyeClosed = 0.45, LipCornerPuller = 0.3 },
	Stern = { part = "Stern", BrowLowerer = 1, EyeClosed = 0.15, LipCornerDown = 0.35 },
	Shout = { part = "Stern", BrowLowerer = 1, JawDrop = 0.9, UpperLipRaiser = 0.6, LowerLipDepressor = 0.5 },
	Pain = { part = "Closed", BrowLowerer = 0.8, EyeClosed = 1, LipStretcher = 0.7 },
	Happy = { part = "Happy", LipCornerPuller = 1, CheekRaiser = 0.5, InnerBrowRaiser = 0.4 },
	Laugh = { part = "Happy", LipCornerPuller = 1, JawDrop = 0.4, EyeClosed = 1, InnerBrowRaiser = 0.6 },
	Smirk = { part = "Happy", RightLipCornerPuller = 1, RightCheekRaiser = 0.4, RightOuterBrowRaiser = 0.7, LeftBrowLowerer = 0.6, EyeClosed = 0.15 },
	Wink = { part = "Happy", LipCornerPuller = 1, LeftEyeClosed = 1, LeftCheekRaiser = 0.7, RightInnerBrowRaiser = 0.5 },
}
local LIMITS = { Tolly = { JawDrop = 0.45 } } -- of heroes who show their teeth anyway

local muscles = {} -- all that any expression uses
for _, face in EXPRESSIONS do
	for name, amount in table.clone(face) do
		if name == "part" then continue end
		if name ~= "JawDrop" and not string.find(name, "^Left") and not string.find(name, "^Right") then
			face["Left" .. name], face["Right" .. name], face[name] = amount, amount, nil
		end
	end
	for name in face do
		if name ~= "part" then muscles[name] = true end
	end
end

-- Until the model is removed. who: the name of the hero, if it isn't that of the model.
function Faces.live(model, who)
	local controls = model.Head:FindFirstChildOfClass("FaceControls")
	local parts, shown = {}, "Open"
	for _, part in model:GetChildren() do
		local name = string.match(part.Name, "^Face(%a+)$")
		if name then
			parts[name] = part
			part.Transparency = name == shown and 0 or 1
		end
	end
	local limits = LIMITS[who or model.Name] or {}
	local now = {} -- how far every muscle has moved
	local left = 0 -- seconds until the eyes are shut
	while (controls or parts.Open) and model.Parent do
		-- In every frame, right after the animations: Roblox's clips for walking characters move the eyes too
		local delta = RunService.PreSimulation:Wait()
		left -= delta
		if left < -BLINK_TIME then left = math.random() * 3 + 1.5 end
		local closed = math.max(0, 1 - math.abs(left) / BLINK_TIME)
		local face = EXPRESSIONS[model:GetAttribute("Face") or "Open"]
		if controls then
			local share = 1 - math.exp(-delta * SPEED)
			for name in muscles do
				local goal, before = math.min(face[name] or 0, limits[name] or 1), now[name] or 0
				local value = math.abs(goal - before) < 0.004 and goal or before + (goal - before) * share
				now[name] = value
				if name == "LeftEyeClosed" or name == "RightEyeClosed" then value = math.max(value, closed) end
				if controls[name] ~= value then controls[name] = value end
			end
		else
			local part = face.part or closed > 0.4 and "Closed" or "Open"
			if part ~= shown then
				parts[shown].Transparency, parts[part].Transparency = 1, 0
				shown = part
			end
		end
	end
end

return Faces
