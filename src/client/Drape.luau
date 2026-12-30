-- Cloth and hair that swing. Acts only move a hero's body. Here every strip of the skirt makes room for the legs and
-- then lags behind on a spring, and so do the capelet, the locks and the long hair. It works on models that have bones
-- for it, and leaves the others alone.
local RunService = game:GetService("RunService")

local follow = require(script.Parent.Spring)
local Swing = require(script.Parent.Swing)
local Wind = require(script.Parent.Wind)

local Drape = {}
Drape.__index = Drape

local rad, sin, cos, asin, atan2, sqrt, exp, clamp, v3 = math.rad, math.sin, math.cos, math.asin, math.atan2, math.sqrt, math.exp, math.clamp, Vector3.new
local up, DOWN = Vector3.yAxis, -Vector3.yAxis
local FAR = 160 -- studs from the camera: beyond that nobody sees it swing
local NEAR, ASIDE = 12, 0.35 -- a body that is so near may reach into the picture from anywhere. Others are in it when they are less than 70 degrees aside
local CLOSE, SLOWLY = 60, 0.03 -- beyond so many studs it is enough to move it every 0.03 seconds

-- The skirt at rest: how wide it is at the top, how much wider it gets with every stud, how long the upper half of a
-- strip is, and how far the whole strip and the lower half reach
local STRIPS, WAIST, SLOPE, HALF, REACH, LOWER = 12, 0.3165, 0.3, 0.727, 1.815, 1.118
local TILT = math.atan(SLOPE)
local SASH = { [5] = 1.8, [6] = 2.4, [7] = 1.8 } -- how much wider the strips swing sideways that the ends of her sash hang on
-- How thick a leg is, from a quarter down the thigh in steps of an eighth. The knee is the seventh.
local THICK = { 0.2491, 0.2444, 0.2392, 0.235, 0.2333, 0.2908, 0.3229, 0.3217, 0.2749, 0.2544, 0.2544, 0.2544, 0.2544 }
local KNEE = 7

local function smooth(from, to, x)
	local t = clamp((x - from) / (to - from), 0, 1)
	return t * t * (3 - 2 * t)
end

local function turn(axis, angle) return CFrame.fromAxisAngle(axis, angle) end

---- Wind

local BREEZE, PUFF = 1.2, 1.6 -- studs a second: there is always some, so that nobody's hair ever hangs still, and in a puff so many times more
local WAVE = 2 * math.pi / 2.5 -- it takes 2.5 seconds from one breath of it to the next
local FLUTTER = 0.9 -- studs a second that it differs from one strand of hair to the next, and from one side of the skirt to the other
local gusts = setmetatable({}, { __mode = "k" }) -- by the model that they blow around

-- A gust of wind takes hold of somebody's hair and clothes, and dies down within some seconds. velocity is in studs a second: 10
-- is a lot.
function Drape.gust(model, velocity, seconds) gusts[model] = { velocity = velocity, from = os.clock(), seconds = seconds } end

-- Whether the coat or the skirt of a model hangs on bones of its own. Without them it only goes along with the thighs.
function Drape.hangs(model)
	for _, item in model.LowerTorso:GetChildren() do
		if item:IsA("Bone") and item:GetAttribute("Tip") then return true end
	end
	return false
end

-- How fast that wind is now, or nil without one.
local function gustAround(model)
	local gust = gusts[model]
	if not gust then return nil end
	local time = os.clock() - gust.from
	if time >= gust.seconds then gusts[model] = nil end
	return gust.velocity * math.max(0, 1 - time / gust.seconds) * (1 + 0.3 * sin(time * 17) + 0.2 * sin(time * 29))
end

-- Returns how fast it blows, and by how much single strands and strips feel more or less of it, and more from the side.
local function windAround(model, place, now)
	local way, since, lasts, strength = Wind.puff(place, now)
	local push = PUFF * strength * Wind.push(since / lasts)
	local wind = 1 + 0.4 * sin(now * 1.1 + place.X * 0.2) + 0.7 * sin(now * WAVE + place.Z * 0.2) + push
	return way * (BREEZE * wind) + (gustAround(model) or Vector3.zero), v3(way.X - way.Z, 0, way.X + way.Z) * (FLUTTER * (1 + push / 2))
end

---- What there is to move

-- Returns nil for a model without such bones.
function Drape.new(model)
	local hips, chest = model:FindFirstChild("LowerTorso"), model:FindFirstChild("Chest", true)
	if not hips or not hips:FindFirstChild("Skirt0A") then return nil end
	local self = setmetatable({ model = model, hips = hips, chest = chest, head = model.Head, strips = {}, capes = {}, hair = {}, spin = 0, flare = 0 }, Drape)

	-- Angles go around her: strip 0 is in front, and her right side comes next
	local middle = hips.RootRigAttachment.Position - model.HumanoidRootPart.RootRigAttachment.Position
	self.middle = v3(middle.X, hips.Skirt0A.Position.Y, middle.Z)
	for k = 0, STRIPS - 1 do
		local angle, upper = rad(k * 360 / STRIPS), hips[`Skirt{k}A`]
		local lower = upper[`Skirt{k}B`]
		self.strips[k] = {
			upper = upper, lower = lower, angle = k * 360 / STRIPS, out = v3(sin(angle), 0, -cos(angle)), hinge = v3(-cos(angle), 0, -sin(angle)),
			hem = lower.Position * 1.33, spring = {}, need = 0, rest = 0, low = 0, lag = 0, drag = 0,
		}
	end
	self.legs = {}
	for _, side in { "Left", "Right" } do
		table.insert(self.legs, { model[`{side}UpperLeg`][`{side}HipRigAttachment`], model[`{side}LowerLeg`][`{side}KneeRigAttachment`], model[`{side}Foot`][`{side}AnkleRigAttachment`] })
	end

	for sign, side in { [-1] = "Left", [1] = "Right" } do
		local shoulder, elbow = model[`{side}UpperArm`][`{side}ShoulderRigAttachment`], model[`{side}LowerArm`][`{side}ElbowRigAttachment`]
		local rest = (model[`{side}UpperArm`][`{side}ElbowRigAttachment`].Position - shoulder.Position).Unit
		table.insert(self.capes, { bone = chest[`{side}Cape`], sign = sign, shoulder = shoulder, elbow = elbow, hang = asin(rest.Y), spring = {} })
	end

	-- hang: how much of the way it turns to hang straight down, and at most by how much. most: how far it may lag behind,
	-- inward: how much of that towards her neck
	local neck = self.head.NeckRigAttachment.Position
	local function strand(bone, tip, speed, damping, calm, hang, hangMost, most, inward)
		local parent = bone.Parent
		table.insert(self.hair, {
			bone = bone, tip = tip, speed = speed, damping = damping, calm = calm, hang = hang, hangMost = hangMost, most = most, inward = inward, spring = {},
			above = parent:IsA("Bone") and self.hair[#self.hair] or nil, quick = 2.4 + #self.hair * 0.618 % 1 * 2, phase = #self.hair * 0.9,
		})
	end
	for _, side in { "Left", "Right" } do
		local upper = self.head[`{side}LockA`]
		local lower = upper[`{side}LockB`]
		strand(upper, lower.Position, 12, 0.3, 0.74, 0.75, 0.95, 0.55, 0.1)
		strand(lower, v3(0, -0.48, 0), 11, 0.28, 0.74, 0.6, 0.5, 0.5, 0.14)
	end
	for i = 0, 4 do strand(self.head[`Hair{i}`], v3(0, -0.62, 0), 13, 0.3, 0.76, 0.6, 0.55, 0.45, 0.05) end
	self.nape = v3(neck.X, 0, neck.Z + 0.035) -- the middle of the neck, which hair stays outside of
	return self
end

---- The skirt

-- Points along both legs, seen from the middle of the skirt's upper edge: how far out they reach, how far down they are,
-- and in which direction.
function Drape:_legPoints(hips)
	local points = {}
	for _, leg in self.legs do
		local hip, knee, ankle = hips:PointToObjectSpace(leg[1].WorldPosition) - self.middle, hips:PointToObjectSpace(leg[2].WorldPosition) - self.middle, hips:PointToObjectSpace(leg[3].WorldPosition) - self.middle
		for i, thick in THICK do
			local p = i <= KNEE and hip:Lerp(knee, (i + 1) / 8) or knee:Lerp(ankle, (i - KNEE) / 8)
			table.insert(points, { out = sqrt(p.X * p.X + p.Z * p.Z) + thick, down = -p.Y, angle = math.deg(atan2(p.X, -p.Z)), shin = i > KNEE })
		end
	end
	return points
end

-- How much a leg in one direction concerns a strip.
local function near(strip, angle) return smooth(95, 32, math.abs((strip.angle - angle + 180) % 360 - 180)) end

-- How far every strip has to swing out for the legs, and how it hangs without wind.
function Drape:_makeRoom(hips)
	local strips, points = self.strips, self:_legPoints(hips)
	for _, strip in strips do strip.need = 0 end
	for _, p in points do
		local out = p.out - WAIST
		if p.shin and sqrt(out * out + p.down * p.down) > REACH then continue end -- the hem ends above it
		local missing = math.min(1.45, atan2(out, p.down) - atan2(SLOPE * math.max(0, p.down), math.max(0.02, p.down)))
		if missing <= 0 then continue end
		for _, strip in strips do strip.need = math.max(strip.need, missing * near(strip, p.angle) * 1.17) end
	end
	local gravity = hips:VectorToObjectSpace(DOWN)
	for _, strip in strips do
		-- The lower half hangs down again, unless a leg is there
		local swung = TILT + strip.need
		local out, down = WAIST + sin(swung) * HALF, cos(swung) * HALF
		strip.low = -0.55 * strip.need
		for _, p in points do
			local share = near(strip, p.angle)
			if share < 0.3 then continue end
			local further, lower = p.out - out, p.down - down
			if lower < -0.1 or sqrt(further * further + lower * lower) > LOWER then continue end
			strip.low = math.max(strip.low, math.min(0.35, (atan2(further, math.max(0.04, lower)) - swung) * share))
		end
		strip.rest = math.max(strip.need, strip.need * 0.4 + atan2(gravity:Dot(strip.out), -gravity.Y) * 0.55)
	end
end

function Drape:_skirt(dt)
	local hips, strips, breath = self.hips.CFrame, self.strips, self.now * WAVE
	self:_makeRoom(hips)

	-- Turning on the spot lifts it
	local facing = (hips.LookVector * v3(1, 0, 1)).Unit
	local rate = self.facing and math.min(14, asin(math.min(1, self.facing:Cross(facing).Magnitude)) / dt) or 0
	self.facing = facing
	self.spin += (rate - self.spin) * (1 - exp(-dt * 14))
	self.flare += (math.min(0.2, self.spin * self.spin * 0.0045) - self.flare) * (1 - exp(-dt * 7))

	for _, strip in strips do
		local root = hips * strip.upper.CFrame * turn(strip.hinge, -strip.rest)
		local goal = root * strip.lower.CFrame * turn(strip.hinge, -strip.low) * strip.hem
		local along, out = goal - root.Position, hips:VectorToWorldSpace(strip.out)
		local side = (out - along.Unit * along.Unit:Dot(out)).Unit
		local away = (follow(strip.spring, goal, dt, 11, 0.34, 0.72, self.wind + self.flutter * sin(breath - rad(strip.angle))) - goal) / along.Magnitude
		strip.lag, strip.drag = away:Dot(side), away:Dot(hips:VectorToWorldSpace(strip.hinge)) -- outwards, and around her
	end
	for k, strip in strips do
		local after, before = strips[(k + 1) % STRIPS], strips[(k - 1) % STRIPS] -- they are sewn together
		local lag = strip.lag / 2 + (after.lag + before.lag) / 4
		lag = clamp(lag, -0.16, 0.22) + self.flare -- a heavy cloth, that never flies up
		local drag = clamp((strip.drag / 2 + (after.drag + before.drag) / 4) * (SASH[k] or 1), -0.2, 0.2)
		local low = strip.low
		if lag > 0 then low += lag * 0.55 elseif low <= -0.5 * strip.need + 0.01 then low += lag * 0.35 end
		strip.upper.Transform = turn(strip.hinge, -math.max(strip.need, strip.rest + lag * 0.8)) * turn(strip.out, drag * 0.4)
		strip.lower.Transform = turn(strip.hinge, -low) * turn(strip.out, drag)
	end
end

---- The capelet

-- It lies on the upper arms: it follows them down, up to a little over level, and only partly to the front.
function Drape:_cape(dt)
	local chest = self.chest.TransformedWorldCFrame
	for _, cape in self.capes do
		local sign = cape.sign
		local arm = chest:VectorToObjectSpace((cape.elbow.WorldPosition - cape.shoulder.WorldPosition).Unit)
		local raised, yaw = asin(clamp(arm.Y, -1, 1)) - cape.hang, atan2(-arm.Z, math.max(0.05, arm.X * sign))
		yaw *= smooth(0.15, 0.6, sqrt(arm.X * arm.X + arm.Z * arm.Z))
		local lift = clamp(raised * (raised > 0 and 0.75 * math.max(0.2, cos(yaw)) or 0.62), -0.42, 0.24)
		local place = turn(up, clamp(yaw * 0.5, -0.5, 0.75) * sign) * turn(Vector3.zAxis, lift * sign)
		local goal = chest * cape.bone.CFrame * place * v3(0.52 * sign, -0.2, 0)
		local lag = clamp((follow(cape.spring, goal, dt, 15, 0.4, 0.85, self.wind) - goal):Dot(chest.UpVector) / 0.55, -0.1, 0.2)
		cape.bone.Transform = turn(Vector3.zAxis, lag * sign) * place
	end
end

---- Hair

-- Every strand hangs down, however she holds her head, and then lags behind. It can't go into her neck.
function Drape:_hair(dt)
	local head = self.head.CFrame
	for _, strand in self.hair do
		local above, place = strand.above, strand.bone.CFrame
		local still = (above and above.still or head) * place -- as if nothing moved
		local down = still:VectorToObjectSpace(DOWN)
		local axis, angle = DOWN:Cross(down), math.acos(clamp(down:Dot(DOWN), -1, 1))
		local hang = angle > 0.002 and axis.Magnitude > 1e-6 and turn(axis.Unit, math.min(strand.hangMost, angle * strand.hang)) or CFrame.identity
		strand.still = still * hang

		local rest = (above and above.now or head) * place
		local hanging = rest * hang
		local from, goal = rest.Position, hanging * strand.tip
		local at = follow(strand.spring, goal, dt, strand.speed, strand.damping, strand.calm, self.wind + self.flutter * sin(self.now * strand.quick - strand.phase))
		local straight, now = (goal - from).Unit, (at - from).Unit
		local out = (from - head * v3(self.nape.X, head:PointToObjectSpace(from).Y, self.nape.Z)).Unit
		local inside = -strand.inward - (now - straight):Dot(out)
		if inside > 0 then now = (now + out * inside).Unit end
		local lag = math.acos(clamp(straight:Dot(now), -1, 1))
		strand.now = lag < 1e-4 and hanging or turn(straight:Cross(now).Unit, math.min(strand.most, lag)) * hanging.Rotation + from
		strand.bone.Transform = rest:ToObjectSpace(strand.now)
	end
end

---- All of it

function Drape:step(dt)
	dt = clamp(dt, 0.001, 0.1)
	self.now = os.clock()
	self.wind, self.flutter = windAround(self.model, self.hips.Position, self.now)
	self:_skirt(dt)
	self:_cape(dt)
	self:_hair(dt)
end

-- Whether anybody sees how a place moves: it is near enough, and not behind the camera.
local function seen(place)
	local camera = workspace.CurrentCamera.CFrame
	local to = place - camera.Position
	local far = to.Magnitude
	return far < FAR and (far < NEAR or to:Dot(camera.LookVector) > far * ASIDE), far
end

-- Keeps a model's cloth and hair moving until it leaves the world. Those of the other heroes sleep while nobody sees them.
function Drape.start(model)
	local swing = Swing.new(model)
	local drape = not swing and Drape.new(model)
	if not drape and not swing then return end
	local connection
	local waited = 0
	connection = RunService.PreRender:Connect(function(dt)
		if not model:IsDescendantOf(workspace) then
			connection:Disconnect()
		elseif drape then
			if (drape.hips.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < FAR then drape:step(dt) end
		else
			waited += dt
			local visible, far = seen(swing.hips.Position)
			if visible and (far < CLOSE or waited > SLOWLY) then
				swing:step(waited, gustAround(model))
				waited = 0
			end
		end
	end)
end

return Drape
