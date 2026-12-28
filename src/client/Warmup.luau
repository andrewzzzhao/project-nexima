-- Keeps textures loaded. Roblox drops a texture as soon as nothing in the world wears it, and loads it again when something
-- does, which is plain white until then. So whatever will turn up in the middle of a film has a tiny copy that is there all
-- the time, where nobody sees it.
local Warmup = {}

local SIZE = 0.05 -- studs

-- Copies of everything that wears a texture in some models. They lie at a place, for as long as their parent exists.
-- Returns the folder they are in.
function Warmup.keep(models, place, parent)
	local folder = Instance.new("Folder")
	folder.Name = "Warmup"
	for _, model in models do
		for _, part in model:GetDescendants() do
			if not part:IsA("MeshPart") or part.TextureID == "" and not part:FindFirstChildOfClass("SurfaceAppearance") then continue end
			local copy = part:Clone()
			for _, child in copy:GetChildren() do
				if not child:IsA("SurfaceAppearance") then child:Destroy() end
			end
			copy.Anchored, copy.CanCollide, copy.CanTouch, copy.CanQuery, copy.CastShadow = true, false, false, false, false
			copy.Transparency = 0
			copy.Size *= SIZE / math.max(copy.Size.X, copy.Size.Y, copy.Size.Z)
			copy.CFrame = place
			copy.Parent = folder
		end
	end
	folder.Parent = parent
	return folder
end

return Warmup
