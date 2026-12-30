-- Heroes who spend their day on the island: one tends the fountain, one sits on its rim, one leans at a lamp, one keeps watch and
-- walks from the gate to the fountain and back. Who is there and where is different every time. They look at the player who comes
-- near and say hello. Whoever the player walks as isn't among them. Every player sees their own.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Characters = require(ReplicatedStorage.Shared.Data.Characters)
local Images = require(ReplicatedStorage.Shared.Data.Images)
local Strolls = require(ReplicatedStorage.Shared.Data.Strolls)
local Audio = require(script.Parent.Audio)
local CharacterModels = require(script.Parent.CharacterModels)
local Effects = require(script.Parent.Effects)
local Faces = require(script.Parent.Faces)
local Fountain = require(script.Parent.Fountain)
local Lanternfolk = require(script.Parent.Lanternfolk)
local PlayerState = require(script.Parent.PlayerState)
local Paving = require(script.Parent.Paving)
local UIKit = require(script.Parent.UIKit)
local Walker = require(script.Parent.Walker)

local Townsfolk = { spots = {} } -- spots: where somebody is now

local v3, up = Vector3.new, Vector3.yAxis
local MOST = 4
local REACH, NOTICE, AGAIN = 10, 0.35, 30 -- studs from which on they greet the player, seconds until they wave, and until they do so again
local SEES, PASSES = 32, 9 -- studs: friends, and small folk who go by, are worth a look when they are nearer than this
local TALK = 4.5 -- seconds that one can read what they say
local HALF, FAR = 45, 90 -- studs from the camera: from there on they move at a lower rate, and not at all
local FLAT = v3(1, 0, 1)
local STROLL = 4.6 -- studs a second
local STAY, CHAT = { 7, 12 }, 5 -- seconds that somebody on a round stays at each place, and that they stop for the player
local TOSS, FLIES, THROWN = { 6, 8 }, 0.75, 0.56 -- seconds between two coins, seconds in the air, and when in the act one leaves the hand
local HEARD = 45 -- studs from the camera
local GOLD = Color3.fromRGB(255, 206, 110)
local random = Random.new()

-- at: where they stand, seen from the middle of the fountain, and what they face. way: how they spend the time there (see
-- Strolls.places), loop: an act that goes on all the time. round: they walk from place to place, there and back again; each is
-- { where, what they face there }, and without the second they only pass. The player can't walk through them, so nobody stands
-- where the ways across the plaza are. coin: where in the fountain the coins fall that they throw. drum: how far in front of them
-- theirs stands
local PLACES = {
	{ heroes = { "Mira" }, at = v3(9.6, 0, 17.6), towards = v3(13, 0, 40), coin = v3(6, 0, 11) },
	{ heroes = { "Juno", "Kai" }, way = "rim", loop = "dangle", at = v3(-9.5, 0, 13.6), towards = v3(-19, 0, 27.2) },
	{ heroes = { "Celeste", "Astra", "Orion" }, way = "star", at = v3(24, 0, 6.5), towards = v3(0, 0, 0) },
	{ heroes = { "Sable", "Kai" }, way = "lamp", at = v3(40.4, 0, -30.5), towards = v3(0, 0, 0) },
	{
		heroes = { "Bram", "Astra", "Sable" }, way = "gate", at = v3(58, -1.2, -54.2), towards = v3(36, 0, -28),
		round = { { v3(58, 0, -54.2), v3(36, 0, -28) }, { v3(50.5, 0, -51.6) }, { v3(32.5, 0, -30.2) }, { v3(29.7, 0, -12), v3(0, 0, 0) } },
	},
	{ heroes = { "Tolly" }, way = "drum", loop = "tap", drum = 1.6, at = v3(-26, 0, 32), towards = v3(0, 0, 46) },
}

-- What a drum is made of: { how high, how thick, its middle above the ground, color }
local DRUM = {
	{ 2.4, 1.9, 1.3, Color3.fromRGB(196, 52, 62) }, { 0.22, 2.12, 0.2, GOLD }, { 0.16, 2, 1.3, GOLD }, { 0.22, 2.12, 2.4, GOLD }, { 0.1, 1.86, 2.52, Color3.fromRGB(255, 238, 214) },
}

local folder, under -- under: the spot below the player's hero
local people = {} -- place -> who is there
local glance = { on = false, till = 0 } -- whether the player's hero looks at a friend now, and how long
local leader -- the hero the player walks as

local function note()
	table.clear(Townsfolk.spots)
	for _, person in people do
		table.insert(Townsfolk.spots, person.spot.Position)
		person.index = #Townsfolk.spots
	end
end

local function newDrum(parent, foot)
	for i, info in DRUM do
		UIKit.new("Part", {
			Name = "Drum", Shape = Enum.PartType.Cylinder, Size = v3(info[1], info[2], info[2]), CFrame = foot * CFrame.new(0, info[3], 0) * CFrame.Angles(0, 0, math.pi / 2), Color = info[4],
			Material = Enum.Material.SmoothPlastic, Anchored = true, CanCollide = i == 1, CanTouch = false, CanQuery = false, CastShadow = i == 1,
		}, parent)
	end
	Paving.shade(parent, foot.Position, 4.6, 4.6, 0.7)
end

-- A coin flies out of somebody's hand into the water, on the way that thrown things take.
local function throw(hero, goal)
	local hand = hero.model:FindFirstChild("RightHand")
	if not hand then return end
	local from, began = hand.Position + up * 0.3, os.clock()
	goal = v3(goal.X, Fountain.surface.Y, goal.Z)
	local coin = Effects.makePart(CFrame.new(from), v3(0.09, 0.42, 0.42), FLIES + 1)
	coin.Shape, coin.Material, coin.Color, coin.Transparency, coin.Parent = Enum.PartType.Cylinder, Enum.Material.SmoothPlastic, GOLD, 0, folder
	local flight
	flight = RunService.PreRender:Connect(function()
		local share = (os.clock() - began) / FLIES
		if share < 1 then
			coin.CFrame = CFrame.new(from:Lerp(goal, share) + up * 12 * share * (1 - share)) * CFrame.Angles(share * 21, 0, share * 5)
			return
		end
		flight:Disconnect()
		coin:Destroy()
		Effects.burst(goal + up * 0.3, "sparkle", GOLD, 5, 0.35)
		local wave, pictures = Effects.picture(CFrame.new(goal + up * 0.06) * CFrame.Angles(math.pi / 2, 0, 0), 0.6, Images.ring, Color3.new(1, 1, 1), 1, 1.2)
		Effects.tween(wave, 1, { Size = v3(4.2, 4.2, 0.05) })
		for _, picture in pictures do Effects.tween(picture, 1, { ImageTransparency = 1 }) end
		if (goal - workspace.CurrentCamera.CFrame.Position).Magnitude < HEARD then Audio.at("water.touch", goal, 1.2, 0.5) end
	end)
end

-- The dark spot on the ground below somebody's feet, without which they seem to hover. A person's spot goes along with them.
-- It lies above the stones of the floor, which are a bit higher than the ground, and it is there twice, or a dark floor would swallow it
local FEET = 3
local function ground(shade, spot) shade.CFrame = CFrame.new(spot.Position + up * 0.11) end
local function newGround(spot)
	local shade, picture = Paving.shade(folder, spot.Position, FEET, FEET, 0.9)
	picture:Clone().Parent = shade
	ground(shade, spot)
	return shade
end

local function addPerson(place, id)
	local spot = CFrame.lookAt(place.at * v3(1, 0, 1), place.towards * v3(1, 0, 1))
	spot += up * (Walker.groundAt(place.at) or place.at.Y)
	local walker = place.round and Walker.guest(id, place.way, folder, spot)
	local hero = walker and walker.hero or CharacterModels.create(id, Strolls.of(id, place.way))
	if not walker then
		hero.model.Parent = folder
		hero:place(spot)
		hero:start()
	end
	local body = UIKit.new("Part", {
		Name = "Body", Anchored = true, CanQuery = false, CanTouch = false, Transparency = 1, Shape = Enum.PartType.Cylinder,
		Size = v3(6, 2, 2), CFrame = (spot + up * 3 + spot.LookVector * (place.way == "rim" and 0.4 or 0)) * CFrame.Angles(0, 0, math.pi / 2),
	}, folder)
	local drum = place.drum and UIKit.new("Folder", { Name = "Drum" }, folder)
	if drum then newDrum(drum, spot * CFrame.new(0, 0, -place.drum)) end
	people[place] = {
		hero = hero, spot = spot, body = body, again = 0, drum = drum, shade = place.way ~= "rim" and newGround(spot) or nil, toss = os.clock() + random:NextNumber(2, 4),
		walker = walker, round = place.round, next = 1, way = 1, leaves = os.clock() + random:NextNumber(2, 4), faces = spot.LookVector,
	}
	note()
end

-- Goes on with somebody's round. away: to the player's hero, on the ground.
local function stroll(person, away, now, dt)
	local walker, goal = person.walker, person.round[person.next]
	local at, wish = walker.real.Position, Vector3.zero
	local to = (goal[1] - at) * FLAT
	if to.Magnitude < (goal[2] and 0.3 or 1.5) then
		if goal[2] then
			person.leaves = math.max(person.leaves, now + random:NextNumber(STAY[1], STAY[2]))
			person.faces = (goal[2] - goal[1]).Unit
		end
		if not person.round[person.next + person.way] then person.way = -person.way end
		person.next += person.way
	elseif now > person.leaves then
		wish = to.Unit * math.min(STROLL, goal[2] and 5 * to.Magnitude or STROLL)
		if away.Magnitude < 3.5 and away:Dot(wish) > 0 then wish = Vector3.zero end -- after you
	end
	walker.pace = walker.pace:Lerp(wish, 1 - math.exp(-14 * dt))
	at += walker.pace * dt
	at = v3(at.X, Walker.groundAt(at) or at.Y, at.Z)
	walker.real = CFrame.lookAlong(at, wish.Magnitude > 0.5 and wish.Unit or person.chats and now < person.chats and away.Unit or person.faces)
	person.spot = walker.spot
	person.body.CFrame = (walker.spot + up * 3) * CFrame.Angles(0, 0, math.pi / 2)
	Townsfolk.spots[person.index] = walker.spot.Position
end

-- What somebody says, in a bubble above them.
local function say(hero)
	local text = Strolls.hello(hero.id)
	Faces.speak(hero.model, text)
	local spot = UIKit.above(hero.model.HumanoidRootPart, hero.model.Head.Position + up * 2.3)
	local gui = UIKit.new("BillboardGui", { Name = "Bubble", Size = UDim2.fromOffset(430, 68), SizeOffset = Vector2.new(0, 0.5), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 40 }, spot)
	local box = UIKit.frame(gui, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 60), BackgroundColor3 = UIKit.INK, BackgroundTransparency = 0.22 })
	local small = UIKit.onPhone()
	UIKit.round(box, 14)
	UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, box)
	UIKit.label(box, { Text = Characters[hero.id].name, FontFace = UIKit.BOLD, TextSize = small and 15 or 16, TextColor3 = UIKit.GOLD, Position = UDim2.fromOffset(0, 7), Size = UDim2.fromOffset(0, 19), AutomaticSize = Enum.AutomaticSize.X })
	UIKit.label(box, { Text = text, TextSize = small and 16 or 19, Position = UDim2.fromOffset(0, 28), Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X })
	local scale = UIKit.new("UIScale", { Scale = 0.4 }, box)
	UIKit.tween(scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(TALK, function()
		UIKit.tween(scale, 0.15, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(0.15)
		spot:Destroy()
	end)
end

-- Fills the places that nobody is at: first those for heroes that the player has.
local function invite()
	local owned, taken, count = PlayerState.data.Characters, { [leader] = true }, 0
	for _, person in people do
		taken[person.hero.id] = true
		count += 1
	end
	local function candidates(place, own)
		local list = {}
		for _, id in place.heroes do
			if not taken[id] and (not own or owned[id]) then table.insert(list, id) end
		end
		return list
	end
	local places = table.clone(PLACES)
	random:Shuffle(places)
	for _, own in { true, false } do
		for _, place in places do
			local list = not people[place] and candidates(place, own) or {}
			if #list == 0 or count >= MOST then continue end
			local id = list[random:NextInteger(1, #list)]
			taken[id] = true
			count += 1
			addPerson(place, id)
			task.wait() -- one in a frame
		end
	end
end

-- Somebody becomes the player's hero: they are gone from here, and somebody else comes to the island.
local function follow(id)
	leader = id
	for place, person in people do
		if person.hero.id ~= id then continue end
		Effects.burst(person.spot.Position + up * 3, "sparkle", person.hero.color, 12, 0.6)
		person.hero.model:Destroy()
		person.body:Destroy()
		if person.drum then person.drum:Destroy() end
		if person.shade then person.shade:Destroy() end
		people[place] = nil
	end
	note()
	invite()
end

-- Every frame. awake: whether anybody sees the island.
function Townsfolk.update(awake, dt)
	local mine, eye, now = Walker.mine, workspace.CurrentCamera.CFrame.Position, os.clock()
	if awake and mine and PlayerState.data and mine.hero.id ~= leader then task.spawn(follow, mine.hero.id) end
	local nearest, reach
	for place, person in people do
		local hero, spot, walker = person.hero, person.spot, person.walker
		if (hero.gone == nil) ~= Walker.shown then hero:vanish(not Walker.shown and Walker.AWAY or nil) end
		local far = (spot.Position - eye).Magnitude
		hero.patience = (not awake or not Walker.shown or far > FAR) and math.huge or far > HALF and not (walker and walker.moving) and 0.05 or 0
		if hero.patience == math.huge then continue end
		if walker and person.shade then ground(person.shade, person.spot) end
		if walker then stroll(person, mine and (mine.spot.Position - spot.Position) * FLAT or v3(FAR, 0, 0), now, dt) end
		if place.way ~= "rim" then Walker.blow(hero, spot.Position, now, walker and walker.moving and walker.gait.coat or 0) end -- they sit on it
		local away = mine and (mine.spot.Position - spot.Position).Magnitude or math.huge
		-- What is behind the player's hero isn't seen
		local ahead = mine and mine.spot:PointToObjectSpace(spot.Position).Z < 0.3 * away
		if away < SEES and ahead and (not nearest or away < reach) then nearest, reach = hero.model.Head.Position, away end
		if away < REACH then
			hero.acting.watch = spot:PointToObjectSpace(mine.hero.model.Head.Position)
			person.seen = person.seen or now
			if now - person.seen > NOTICE then
				if now > person.again then
					person.waves, person.chats, person.leaves = true, now + CHAT, math.max(person.leaves, now + CHAT)
					say(hero)
					Audio.at("hub.hello", hero.model.Head.Position)
				end
				person.again = now + AGAIN
				if person.waves and not (walker and walker.moving) then
					person.waves = nil
					hero:play("wave")
				end
			end
		else
			local passing = Lanternfolk.near(spot.Position, PASSES)
			hero.acting.watch, person.seen, person.waves = passing and spot:PointToObjectSpace(passing), nil, nil
		end
		if place.coin and now > person.toss and not hero.acting.act then
			person.toss = now + random:NextNumber(TOSS[1], TOSS[2])
			hero:play("toss")
			task.delay(THROWN, throw, hero, place.coin)
		end
		if place.loop and not hero.acting.act then
			hero:play(place.loop)
			if place.drum and far < HEARD then Audio.at("drum.small", spot.Position + up * 2, 1.2, 0.22) end
		end
	end
	if not mine then return end
	if not mine.air then ground(under, Walker.shown and mine.spot or CFrame.new(Walker.AWAY)) end -- while they leap it waits on the ground
	local passing = Lanternfolk.near(mine.spot.Position, reach or SEES)
	if passing and mine.spot:PointToObjectSpace(passing).Z < 0 then nearest, reach = passing, (passing - mine.spot.Position).Magnitude end
	if now > glance.till then -- the player's hero looks at whoever is closest, and somewhere else again
		glance.on = not glance.on
		glance.till = now + (glance.on and random:NextNumber(1.8, 3.4) or random:NextNumber(1.4, 3))
	end
	local acting = mine.hero.acting
	local back = acting.act and acting.act == mine.hero.acts.behind -- they look at the player now
	acting.watch = not back and nearest and (glance.on or reach < REACH / 2) and mine.spot:PointToObjectSpace(nearest) or nil
end

function Townsfolk.start()
	folder = UIKit.new("Folder", { Name = "Townsfolk" }, workspace)
	under = newGround(CFrame.new(Walker.AWAY))
end

return Townsfolk
