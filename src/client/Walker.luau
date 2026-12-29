-- Players on the island. What Roblox walks around is a body that nobody sees, with its physics and its controls. A hero goes
-- along with it on their own feet (see Gait): they get up to speed, lean into curves, brake and land with their weight, and
-- while they stand they do what is in Data.Strolls. It is the same for everybody on the island.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Strolls = require(ReplicatedStorage.Shared.Data.Strolls)
local Audio = require(script.Parent.Audio)
local CharacterModels = require(script.Parent.CharacterModels)
local Effects = require(script.Parent.Effects)
local Drape = require(script.Parent.Drape)
local Gait = require(script.Parent.Gait)
local UIKit = require(script.Parent.UIKit)
local Wind = require(script.Parent.Wind)

local Walker = { mine = nil, shown = true } -- mine: that of this player, shown: whether they can be seen
Walker.__index = Walker

local FLAT, up = Vector3.new(1, 0, 1), Vector3.yAxis
local DUST = Color3.fromRGB(214, 204, 240)
-- How they go after the body, which Roblox starts and stops all at once. They brake evenly and come to stand exactly where it does,
-- so out of a run they stay two and a half studs behind it. KEEP: how closely they follow once it is near
local BRAKE, KEEP = 95, 16 -- studs a second, each second
local SET_OFF, GO, TURN_IN = 22, 105, 210 -- the same for getting faster, at first and then, and for another direction
local GATHER = 0.17 -- seconds of a start until the legs give all they can
local HASTY = 1.3 -- how much faster than the body they are at most when they catch up
local STEP = 1 / 120 -- seconds: smaller pieces of the time than this aren't needed
local TURN_STANDING, TURN_MOVING = 9, 14
local TURNED = 14 -- degrees that the body may turn before the feet of somebody who stands go along
local GONE = 9 -- studs: a body that is further away than this has been put somewhere else
local LEAP, DROP = 14, 1.4 -- studs a second upwards, and studs above the ground: from there on they are in the air
local FALL = -4 -- as long as they don't fall that fast, they stand on something that isn't part of the island
local READY = 0.08 -- seconds that they bend their knees before a leap, while the body is on its way up already
local FISTS = { 0.55, 0.55 }
Walker.AWAY = Vector3.new(0, 5000, 0) -- where those are whom nobody should see
local FAR = 90 -- studs from the camera, from where on a few poses a second are enough

local walkers = {} -- character -> walker
local folder

local ground = RaycastParams.new()
ground.FilterType, ground.RespectCanCollide = Enum.RaycastFilterType.Include, true

-- How high the ground is at a place, or nil if there is none.
local function groundAt(place)
	local hit = workspace:Raycast(place + up * 2.6, up * -12, ground)
	return hit and hit.Position.Y
end
Walker.groundAt = groundAt

-- The same for somebody whose body is so high: on the ground there, or on whatever else holds them.
local function standing(place, height)
	local level = groundAt(Vector3.new(place.X, height, place.Z))
	return level and math.abs(level - height) < DROP and level or height
end

local function wrap(angle) return (angle + 180) % 360 - 180 end

-- How many degrees to the right of the north of the world something faces.
local function facing(cframe)
	local look = cframe.LookVector
	return math.deg(math.atan2(look.X, -look.Z))
end

-- One step of a spring that gets to its goal without swinging past it. Returns how far away it is then, and how fast it moves.
local function spring(away, speed, pace, dt)
	local push, fade = (speed + pace * away) * dt, math.exp(-pace * dt)
	return (away + push) * fade, (speed - pace * push) * fade
end

-- How fast somebody moves after a piece of time who wants to be somewhere: away is how far they are from there now, begun how long ago
-- they set off, fastest how fast they can be, and turned how far they still have to turn, in degrees.
local function chase(away, velocity, begun, fastest, turned, dt)
	local far = away.Magnitude
	if far < 1e-4 then return velocity * math.max(0, 1 - KEEP * dt) end
	local near = BRAKE / KEEP ^ 2
	local wanted = -away / far * math.min(fastest, far < near and KEEP * far or math.sqrt(2 * BRAKE * (far - near / 2)))
	local change = wanted - velocity
	local most = TURN_IN
	if wanted.Magnitude > velocity.Magnitude then -- the weight has to get going first, and faces where it goes
		local share = math.clamp(begun / GATHER, 0, 1)
		most = (SET_OFF + (GO - SET_OFF) * share * share) * math.clamp(1.3 - turned / 130, 0.3, 1)
		if velocity.Magnitude > 6 then most = math.max(most, GO) end
		if far > 5 then most = TURN_IN end
	end
	return velocity + change * math.min(1, most * dt / math.max(change.Magnitude, 1e-4))
end

-- The body itself: nobody sees it, and Roblox's animations for it are a waste of time.
local function hide(thing)
	if thing:IsA("BasePart") or thing:IsA("Decal") then
		thing.Transparency = 1
	elseif thing:IsA("LocalScript") and thing.Name == "Animate" then
		thing.Enabled = false
	end
end

---- Moving

function Walker:_appear(real)
	local place = real.Position
	self.at, self.yaw = Vector3.new(place.X, standing(place, place.Y), place.Z), facing(real)
	self.velocity, self.push, self.turning, self.off, self.melts, self.level = Vector3.zero, Vector3.zero, 0, 0, 14, self.at.Y
	self.moving, self.air, self.hung, self.ready, self.begun, self.goal = false, false, 0, 0, 0, nil
	self.spot = CFrame.new(self.at) * CFrame.Angles(0, -math.rad(self.yaw), 0)
	self.hero:place(self.spot)
	self.hero:cut()
	self.hero:rest(0)
end

-- Whether the body is in the air. goal: where it will be, height: how far above the ground that is.
function Walker:_flies(height, rising, dt)
	if not self.air then return (rising > LEAP or self.ready > 0) and height > 0.25 or rising < FALL and height > DROP end
	self.hung = math.abs(rising) < 1 and self.hung + dt or 0
	return not (rising < 1 and height < 0.5 or self.hung > 0.08)
end

-- One frame, right before the physics move the body: the values of all channels while they move, or nil while they stand and
-- an act goes on. See Acting.
function Walker:_go(dt)
	local part, real, velocity = self.part, self.real, self.pace
	if self.fallen or part and not part.Parent then return nil end
	if part then real, velocity = part:GetPivot(), part.AssemblyLinearVelocity end
	dt = math.max(dt, 1 / 500)
	local goal, wish = real.Position + velocity * dt, (velocity * FLAT).Magnitude
	local away, hero, gait = (self.at - goal) * FLAT, self.hero, self.gait
	if away.Magnitude > GONE then self:_appear(real) return nil end
	local last = self.goal or goal
	self.goal = goal

	local lead = wrap(facing(real) - self.yaw)
	if not self.moving then
		if away.Magnitude < 0.12 and wish < 0.5 and math.abs(velocity.Y) < LEAP and math.abs(lead) < TURNED then return nil end
		self.moving, self.begun = true, 0
		hero:rest(0.3)
		if hero.fingers then hero.fingers:close(FISTS) end
		gait:begin({ root = self.spot, ground = standing })
	end

	local before, place = self.velocity, self.at
	local pieces = math.ceil(dt / STEP)
	for i = 1, pieces do
		local piece = dt / pieces
		self.begun = wish > 2 and self.begun + piece or 0
		self.velocity = chase((place - last:Lerp(goal, i / pieces)) * FLAT, self.velocity, self.begun, math.max(wish, before.Magnitude, 6) * HASTY, math.abs(lead), piece)
		place += self.velocity * piece
	end
	away = (place - goal) * FLAT
	self.push += ((self.velocity - before) / dt - self.push) * (1 - math.exp(-24 * dt))

	-- Up and down: on the ground they stand on it, and in the air they are as high as the body. Where that changes all at once,
	-- on stairs and when they come down, the rest of it melts away
	local at = goal + away
	local under = groundAt(Vector3.new(goal.X, math.max(goal.Y, real.Position.Y), goal.Z))
	if under and under > goal.Y and under <= real.Position.Y then goal = Vector3.new(goal.X, under, goal.Z) end -- they land before the next picture
	local air = self:_flies(under and goal.Y - under or 9, velocity.Y, dt)
	local ready = air and not self.air and velocity.Y > LEAP and self.ready + dt / 2 < READY
	self.ready = ready and self.ready + dt or 0
	air = air and not ready
	local level = air and goal.Y or ready and self.level or standing(at, goal.Y)
	if air and not self.air and velocity.Y > LEAP then Audio.at("step.leap", at) end
	if air ~= self.air or not air and math.abs(level - self.level) > 9 * dt + 0.05 then
		self.off, self.melts = self.at.Y - level, air and 11 or self.air and 45 or 14
	end
	self.air, self.level = air, level
	self.off *= math.exp(-self.melts * dt)
	self.at = Vector3.new(at.X, level + self.off, at.Z)

	if math.abs(lead) > 150 and lead * self.turning < 0 then lead -= math.sign(lead) * 360 end -- on around the way they have begun
	local left
	left, self.turning = spring(-lead, self.turning, self.velocity.Magnitude > 2 and TURN_MOVING or TURN_STANDING, dt)
	self.yaw = facing(real) + left

	self.spot = CFrame.new(self.at) * CFrame.Angles(0, -math.rad(self.yaw), 0)
	hero:place(self.spot)
	hero.acting:wake()
	local life = hero.acting.life
	life.effort = math.min(0.8, life.effort + dt * 0.012 * self.velocity.Magnitude) -- out of breath
	local values, alive, still = gait:step(dt, {
		root = self.spot, velocity = self.velocity, push = self.push, wish = velocity * FLAT, lead = -left,
		ready = ready, air = air, height = under and self.at.Y - under or 9, fall = velocity.Y, ground = standing,
	})
	if not still or math.abs(self.off) > 0.03 then return values, alive end
	self.moving = false
	hero:rest(0.42)
	return nil
end

---- The wind

-- Degrees that a thigh turns around itself so that the hem of a coat swings by about half as much, seconds for that, and how far it
-- goes on when they brake
local HEM, SWING, OPEN = 11, 2.5, 20
local GUST = 0.95 -- how hard it blows when loose hair and skirts fly up

-- Lets the wind play with the clothes of a hero who is at a place. after: how far what they wear is open, because it still goes on
-- after a stop or comes down later than they do.
function Walker.blow(hero, place, now, after)
	local strength, time = Wind.at(place, now), now * 2 * math.pi / SWING + hero.acting.phase
	if hero.hangs == nil then hero.hangs = Drape.hangs(hero.model) end
	if not hero.hangs then -- the others swing by themselves
		local hem = HEM * (0.75 + 0.5 * strength)
		local function swing(late) return hem * (math.sin(time - late) + 0.35 * strength * math.sin(3.1 * time - late)) end
		hero.acting.flutter = { leftFoot = swing(0) + OPEN * after, rightFoot = swing(0.5) - OPEN * after }
	end
	if strength > GUST and now > (hero.blown or 0) then
		hero.blown = now + 5
		Drape.gust(hero.model, Wind.way * 9, 2.2)
	end
end

---- Coming and going

local function nameTag(hero, name)
	local tag = UIKit.new("BillboardGui", { Name = "NameTag", Size = UDim2.fromOffset(240, 28), MaxDistance = 70, LightInfluence = 0 }, UIKit.above(hero.model.HumanoidRootPart, hero.model.Head.Position + up * 1.9))
	local label = UIKit.label(tag, {
		Text = name, FontFace = UIKit.BOLD, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Center, BackgroundColor3 = UIKit.INK, BackgroundTransparency = 0.5,
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1),
	})
	UIKit.round(label, 10)
	UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, label)
end

-- A hero who walks. way: which of Strolls.places they stand in, place: where they are at first, part: the body they go after.
local function newWalker(id, way, parent, place, part)
	local hero = CharacterModels.create(id, Strolls.of(id, way))
	for _, thing in hero.model:GetDescendants() do
		if thing:IsA("BasePart") then thing.CanCollide, thing.CanTouch, thing.CanQuery = false, false, false end
	end
	local self = setmetatable({ part = part, real = place, pace = Vector3.zero, hero = hero, gait = Gait.new(hero.acting, Strolls.gait(id)) }, Walker)
	hero.model.Parent = parent
	hero:start()
	self:_appear(place)
	hero.acting.guide = function(dt) return self:_go(dt) end
	self.gait.onStep = function(at, strength, brakes)
		if brakes then
			Effects.burst(at + up * 0.12 + self.spot.LookVector * 0.4, "puff", DUST, 3, 0.17)
			strength = 1
		elseif strength > 0.5 then
			Effects.burst(at + up * 0.12, "puff", DUST, 1, 0.1 + 0.08 * strength)
		end
		Audio.step(at, strength)
	end
	self.gait.onLand = function(at, hard)
		Audio.at("step.land", at, 1.05 - 0.15 * hard, 0.6 + 0.6 * hard)
		Effects.dustRing(at, 1.4 + 1.6 * hard, 0.1 + 0.12 * hard, 11, DUST)
		self.landed = hard -- for the camera
	end
	return self
end

-- Somebody who lives here and walks around. Whoever asks for them says in every frame where they should be on the ground, in real,
-- and how fast that moves, in pace.
function Walker.guest(id, way, parent, place) return newWalker(id, way, parent, place) end

-- Lets a hero go in the place of a character, until that is gone.
local function add(player, character)
	local part, humanoid = character:WaitForChild("HumanoidRootPart"), character:WaitForChild("Humanoid")
	if walkers[character] or not character.Parent then return end
	character.DescendantAdded:Connect(hide)
	for _, thing in character:GetDescendants() do hide(thing) end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- their name is above the one that is seen

	local self = newWalker(character:GetAttribute("Hero"), nil, folder, part:GetPivot(), part)
	local hero = self.hero
	walkers[character] = self
	if player == Players.LocalPlayer then
		Walker.mine = self
		if not Walker.shown then hero:vanish(Walker.AWAY) end
	else
		nameTag(hero, player.DisplayName)
	end

	humanoid.Died:Once(function()
		self.fallen = true
		hero:fall()
	end)
	character.AncestryChanged:Connect(function()
		if character:IsDescendantOf(workspace) or not walkers[character] then return end
		walkers[character] = nil
		if Walker.mine == self then Walker.mine = nil end
		hero.model:Destroy()
	end)
end

-- Hides or shows this player's hero, for views where they would stand in the way. Those who live here go with them.
function Walker.show(visible)
	Walker.shown = visible
	if Walker.mine then Walker.mine.hero:vanish(not visible and Walker.AWAY or nil) end
end

-- Every frame. awake: whether anybody sees the island.
function Walker.update(awake)
	local eye, now = workspace.CurrentCamera.CFrame.Position, os.clock()
	for _, walker in walkers do
		walker.hero.patience = not awake and math.huge or (walker.spot.Position - eye).Magnitude > FAR and 0.1 or 0
		if walker.hero.patience < 1 then Walker.blow(walker.hero, walker.spot.Position, now, walker.moving and walker.gait.coat or 0) end
	end
end

function Walker.start(map)
	ground.FilterDescendantsInstances = { map }
	folder = UIKit.new("Folder", { Name = "Walkers" }, workspace)
	local function onPlayer(player)
		player.CharacterAdded:Connect(function(character) add(player, character) end)
		if player.Character then task.spawn(add, player, player.Character) end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do onPlayer(player) end
end

return Walker
