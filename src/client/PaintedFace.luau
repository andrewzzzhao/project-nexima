-- What a painted face can't do by itself, for pictures from close by: lips that move in the rhythm of the words, and eyes that open
-- in steps. The faces of Celeste are pictures on her head, so small shapes lie on them for so long. All of it is in studs, seen from
-- her head.
local RunService = game:GetService("RunService")

local Effects = require(script.Parent.Effects)

local PaintedFace = {}

local v3 = Vector3.new
local MIDDLE = -0.014 -- where the middle of her face is
local MOUTH = CFrame.new(MIDDLE, -0.088, -0.436) * CFrame.Angles(math.rad(-14), 0, 0) -- the upper lip, which is painted
local EYE, TURNED = v3(0.18, 0.139, -0.4), 18 -- how far each of them is from the middle, and how many degrees it looks to the outside
local INSIDE, TONGUE, SKIN, LASHES = Color3.fromRGB(128, 38, 62), Color3.fromRGB(222, 112, 132), Color3.fromRGB(251, 230, 223), Color3.fromRGB(74, 35, 72)
local SHAPES = { a = v3(0.08, 0.066), e = v3(0.094, 0.036), o = v3(0.052, 0.058) } -- how wide and how high a mouth is that says this
local SOUNDS = { a = "a", i = "a", e = "e", y = "e", o = "o", u = "o" }
local STEPS = { { 0.034, -0.012 }, { 0.068, 0.024 } } -- until so many seconds after they have begun to open, the lids hang down to there
local AWAY = CFrame.new(0, 6000, 0)
local LEAST = 0.05 -- a part that is thinner than this is still drawn like that, so the mesh in it has to be smaller

local function fit(part, size)
	part.Size = size:Max(Vector3.one * LEAST)
	part.Mesh.Scale = size / part.Size
end

local function round(color, size)
	local part, mesh = Effects.makePart(AWAY, Vector3.one, 3), Instance.new("SpecialMesh")
	mesh.Name, mesh.MeshType, mesh.Parent = "Mesh", Enum.MeshType.Sphere, part
	part.Material, part.Color, part.Transparency = Enum.Material.SmoothPlastic, color, 0
	fit(part, size)
	return part
end

-- For which vowels somebody opens the mouth who says a text: one for every syllable, and none for an e at the end that one doesn't hear.
local function syllables(text)
	local list = {}
	for word in string.gmatch(string.lower(text), "%a+") do
		local found = {}
		for vowels in string.gmatch(word, "[aeiouy]+") do table.insert(found, string.sub(vowels, 1, 1)) end
		if #found > 1 and string.match(word, "[^aeiouy]e$") then table.remove(found) end
		for _, vowel in found do table.insert(list, SHAPES[SOUNDS[vowel]]) end
	end
	return list
end

-- Says a text within so many seconds.
function PaintedFace.speak(model, text, seconds)
	local head, list, mouth, tongue = model.Head, syllables(text), round(INSIDE, Vector3.zero), round(TONGUE, Vector3.zero)
	task.spawn(function()
		Effects.animate(seconds, function(t)
			local at = t * #list
			local open = math.sin(math.pi * math.min(1, at % 1 / 0.85)) -- between two of them the lips meet
			local shape = list[math.min(#list, at // 1 + 1)]
			local wide, high = shape.X * (0.6 + 0.4 * open), shape.Y * open + 0.002
			fit(mouth, v3(wide, high, 0.036))
			fit(tongue, v3(wide * 0.62, high * 0.46, 0.036))
			mouth.CFrame = head.CFrame * MOUTH * CFrame.new(0, -shape.Y * open / 2, 0)
			tongue.CFrame = head.CFrame * MOUTH * CFrame.new(0, -shape.Y * open * 0.72, -0.004)
		end)
		mouth:Destroy()
		tongue:Destroy()
	end)
end

-- The next time her eyes open they don't jump: at first the lids still hang half over them.
function PaintedFace.wake(model)
	local head, shut, lids, began = model.Head, model.FaceClosed, {}, nil
	for side = -1, 1, 2 do
		local place = CFrame.new(MIDDLE + side * EYE.X, EYE.Y, EYE.Z) * CFrame.Angles(0, -side * math.rad(TURNED), 0)
		table.insert(lids, { place = place * CFrame.new(0, 0.05, 0), part = round(LASHES, v3(0.256, 0.13, 0.034)) })
		table.insert(lids, { place = place * CFrame.new(0, 0.068, -0.002), part = round(SKIN, v3(0.25, 0.13, 0.04)) })
	end
	local loop
	loop = RunService.PreRender:Connect(function()
		local closed = (shut.Position - head.Position).Magnitude < 5
		if not (began or closed) then began = os.clock() end
		local step
		for _, info in STEPS do
			if began and not step and os.clock() - began < info[1] then step = info[2] end
		end
		for _, lid in lids do lid.part.CFrame = step and head.CFrame * lid.place * CFrame.new(0, step, 0) or AWAY end
		if began and not step or not lids[1].part.Parent then loop:Disconnect() end
	end)
end

return PaintedFace
