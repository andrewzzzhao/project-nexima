-- The joints between the slabs of the plaza: fine, darker lines around the fountain and away from it. They don't move and
-- nobody can touch them.
local UIKit = require(script.Parent.UIKit)

local Paving = {}

local WIDTH, HIGH = 0.14, 0.05 -- of a joint, in studs
-- Rows of slabs from the fountain to the curb. from, to: studs from the middle, slabs: in the whole row, top: how high the floor
-- is there. The bright rays of the outer floor are joints already
local INNER, OUTER = Color3.fromRGB(110, 105, 166), Color3.fromRGB(133, 128, 184)
local ROWS = {
	{ from = 17.2, to = 23, slabs = 16, top = 0.04, color = INNER },
	{ from = 23, to = 28.7, slabs = 32, top = 0.04, color = INNER },
	{ from = 28.7, to = 34.1, slabs = 48, top = 0.04, color = INNER },
	{ from = 35.3, to = 41.4, slabs = 32, top = 0, color = OUTER },
	{ from = 41.4, to = 47.5, slabs = 48, top = 0, color = OUTER },
	{ from = 47.5, to = 53.7, slabs = 48, top = 0, color = OUTER },
}
local RAYS, PIECES = 16, 60 -- and into how many straight pieces a whole circle is cut

function Paving.lay(parent)
	local function joint(row, size, cframe)
		UIKit.new("Part", {
			Name = "Joint", Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false,
			Material = Enum.Material.SmoothPlastic, Color = row.color, Size = size, CFrame = cframe + Vector3.yAxis * (row.top + 0.03 - HIGH / 2),
		}, parent)
	end
	for i, row in ROWS do
		local last = ROWS[i + 1]
		for slab = 0, row.slabs - 1 do
			if row.color == OUTER and slab * RAYS % row.slabs == 0 then continue end
			local turn = CFrame.Angles(0, slab / row.slabs * 2 * math.pi, 0)
			joint(row, Vector3.new(WIDTH, HIGH, row.to - row.from), turn * CFrame.new(0, 0, -(row.from + row.to) / 2))
		end
		if not last or last.from ~= row.to then continue end
		for piece = 1, PIECES do
			local turn = CFrame.Angles(0, piece / PIECES * 2 * math.pi, 0)
			joint(row, Vector3.new(2 * row.to * math.tan(math.pi / PIECES) + 0.01, HIGH, WIDTH), turn * CFrame.new(0, 0, -row.to))
		end
	end
end

return Paving
