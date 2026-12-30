-- Copies of figures that are there at once. A body that has just been made, or whose look changes, is drawn up to a tenth of a
-- second late. So these are made before one needs them and wait where nobody looks, and nothing about their look ever changes:
-- only their place, their pose and what their face does.
local Apart = require(script.Parent.Apart)
local Faces = require(script.Parent.Faces)

local Doubles = {}
Doubles.__index = Doubles

-- What is left on the copy of a part: the bones that a mesh hangs on, and its skin and its face if they are wanted. bones says
-- what each of them is a copy of, copies which copy something has.
local function strip(copy, original, bones, copies, skin)
	for _, item in copy:GetChildren() do
		local bone = item:IsA("Bone") and original:FindFirstChild(item.Name)
		if bone then
			bones[item], copies[bone] = bone, item
			strip(item, bone, bones, copies)
		elseif not (skin and (item:IsA("SurfaceAppearance") or item:IsA("FaceControls"))) then
			item:Destroy()
		end
	end
end

-- A mesh also hangs on bones in the parts around it, and finds them through the joints: without the one of the neck, which begins
-- at a bone of the chest, there would be holes in long hair. The copies stand still, so theirs only say what belongs together.
local function join(model, copies)
	for _, joint in model:GetDescendants() do
		if not joint:IsA("AnimationConstraint") or not joint.Attachment0 or not joint.Attachment1 then continue end
		local one, other = copies[joint.Attachment0.Parent], copies[joint.Attachment1.Parent]
		if not one or not other then continue end
		local copy = joint:Clone()
		copy:ClearAllChildren()
		copy.Attachment0, copy.Attachment1 = joint.Attachment0:Clone(), joint.Attachment1:Clone()
		copy.Attachment0.Parent, copy.Attachment1.Parent = one, other
		copy.Parent = other
	end
end

-- A copy of all that one sees of a model. It waits at place. With a color it is a flat shape made of light in this color.
function Doubles.new(model, place, parent, color)
	local self = setmetatable({ body = Instance.new("Model"), parts = {}, twins = {}, bones = {}, place = place, there = false }, Doubles)
	local copies = {}
	for _, part in model:GetDescendants() do
		if not part:IsA("BasePart") or part.Transparency == 1 or color and string.find(part.Name, "^Face") then continue end
		local copy = part:Clone()
		strip(copy, part, self.bones, copies, not color)
		copy.Anchored, copy.CanCollide, copy.CanTouch, copy.CanQuery = true, false, false, false
		copy.LocalTransparencyModifier = 0
		if color then
			if copy:IsA("MeshPart") then copy.TextureID = "" end
			copy.Material, copy.Color, copy.CastShadow = Enum.Material.Neon, color, false
		elseif copy:FindFirstChildOfClass("FaceControls") then
			self.face, self.own = copy:FindFirstChildOfClass("FaceControls"), part:FindFirstChildOfClass("FaceControls")
		end
		copy.Parent = self.body
		copies[part] = copy
		table.insert(self.parts, copy)
		table.insert(self.twins, part)
	end
	join(model, copies)
	Apart(self.body)
	self.body.Name, self.body.Parent = "Double", parent
	self:_move(table.create(#self.parts, place))
	return self
end

function Doubles:_move(places)
	if self.body:IsDescendantOf(workspace) then workspace:BulkMoveTo(self.parts, places, Enum.BulkMoveMode.FireCFrameChanged) end
end

-- Remembers how the model stands at this moment, until one sets last to nil: take shows that, whatever the model does meanwhile.
function Doubles:note()
	if self.last then return end
	local places, bones = {}, {}
	for i, twin in self.twins do places[i] = twin.CFrame end
	for copy, bone in self.bones do bones[copy] = bone.Transform end
	self.last = { places = places, bones = bones }
end

-- Stands where the model is, in the same pose, or some studs beside it.
function Doubles:take(off)
	local kept = self.last
	self:note()
	self.there, self.at = true, {}
	for i, place in self.last.places do self.at[i] = place + (off or Vector3.zero) end
	for copy, transform in self.last.bones do copy.Transform = transform end
	if self.face then Faces.copy(self.own, self.face) end
	self:_move(self.at)
	self.last = kept
end

-- So many studs from where it stood at first.
function Doubles:drift(off)
	local places = table.create(#self.at)
	for i, at in self.at do places[i] = at + off end
	self:_move(places)
end

-- How much one sees through a flat one: only the colour over it is left then.
function Doubles:fade(clear)
	local edge = self.body:FindFirstChildOfClass("Highlight")
	edge.FillTransparency, edge.OutlineTransparency = clear, clear > 0 and (1 + clear) / 2 or 0
	for _, part in self.parts do part.LocalTransparencyModifier = clear > 0 and 0.95 or 0 end
end

function Doubles:leave()
	if not self.there then return end
	self.there = false
	self:_move(table.create(#self.parts, self.place))
end

return Doubles
