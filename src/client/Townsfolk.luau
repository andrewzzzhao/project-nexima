-- Heroes who spend their day on the island: one tends the fountain, one sits on its rim, one leans at a lamp, one keeps watch at
-- the gate. Who is there and where is different every time. They look at the player who comes near and say hello. Whoever the
-- player walks as isn't among them. Every player sees their own.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Characters = require(ReplicatedStorage.Shared.Data.Characters)
local Strolls = require(ReplicatedStorage.Shared.Data.Strolls)
local Audio = require(script.Parent.Audio)
local CharacterModels = require(script.Parent.CharacterModels)
local Effects = require(script.Parent.Effects)
local PlayerState = require(script.Parent.PlayerState)
local UIKit = require(script.Parent.UIKit)
local Walker = require(script.Parent.Walker)

local Townsfolk = {}

local v3, up = Vector3.new, Vector3.yAxis
local MOST = 4
local REACH, NOTICE, AGAIN = 10, 0.35, 30 -- studs from which on they see the player, seconds until they wave, and until they do so again
local TALK = 4.5 -- seconds that one can read what they say
local HALF, FAR = 45, 90 -- studs from the camera: from there on they move at a lower rate, and not at all
local random = Random.new()

-- at: where they stand, seen from the middle of the fountain, and what they face. way: how they spend the time there (see
-- Strolls.places), loop: an act that goes on all the time. The player can't walk through them, so nobody stands where the
-- ways across the plaza are.
local PLACES = {
	{ heroes = { "Mira" }, at = v3(9.6, 0, 17.6), towards = v3(13, 0, 40) },
	{ heroes = { "Juno", "Kai", "Tolly" }, way = "rim", loop = "dangle", at = v3(-9.5, 0, 13.6), towards = v3(-19, 0, 27.2) },
	{ heroes = { "Celeste", "Astra", "Orion" }, way = "star", at = v3(24, 0, 6.5), towards = v3(0, 0, 0) },
	{ heroes = { "Sable", "Kai" }, way = "lamp", at = v3(40.4, 0, -30.5), towards = v3(0, 0, 0) },
	{ heroes = { "Bram", "Astra", "Sable" }, way = "gate", at = v3(58, -1.2, -54.2), towards = v3(36, 0, -28) },
	{ heroes = { "Tolly" }, loop = "groove", at = v3(-26, 0, 32), towards = v3(0, 0, 46) },
}

local folder
local people = {} -- place -> who is there
local leader -- the hero the player walks as

local function addPerson(place, id)
	local spot = CFrame.lookAt(place.at * v3(1, 0, 1), place.towards * v3(1, 0, 1))
	spot += up * (Walker.groundAt(place.at) or place.at.Y)
	local hero = CharacterModels.create(id, Strolls.of(id, place.way))
	hero.model.Parent = folder
	hero:place(spot)
	hero:start()
	local body = UIKit.new("Part", {
		Name = "Body", Anchored = true, CanQuery = false, CanTouch = false, Transparency = 1, Shape = Enum.PartType.Cylinder,
		Size = v3(6, 2, 2), CFrame = (spot + up * 3 + spot.LookVector * (place.way == "rim" and 0.4 or 0)) * CFrame.Angles(0, 0, math.pi / 2),
	}, folder)
	people[place] = { hero = hero, spot = spot, body = body, again = 0 }
end

-- What somebody says, in a bubble above them.
local function say(hero)
	local spot = UIKit.above(hero.model.HumanoidRootPart, hero.model.Head.Position + up * 2.3)
	local gui = UIKit.new("BillboardGui", { Name = "Bubble", Size = UDim2.fromOffset(330, 58), SizeOffset = Vector2.new(0, 0.5), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 40 }, spot)
	local box = UIKit.frame(gui, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 50), BackgroundColor3 = UIKit.INK, BackgroundTransparency = 0.22 })
	UIKit.round(box, 14)
	UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, box)
	UIKit.label(box, { Text = Characters[hero.id].name, FontFace = UIKit.BOLD, TextSize = 13, TextColor3 = UIKit.GOLD, Position = UDim2.fromOffset(0, 6), Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X })
	UIKit.label(box, { Text = Strolls.hello(hero.id), TextSize = 15, Position = UDim2.fromOffset(0, 23), Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X })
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
		people[place] = nil
	end
	invite()
end

-- Every frame. awake: whether anybody sees the island.
function Townsfolk.update(awake)
	local mine, eye, now = Walker.mine, workspace.CurrentCamera.CFrame.Position, os.clock()
	if awake and mine and PlayerState.data and mine.hero.id ~= leader then task.spawn(follow, mine.hero.id) end
	local nearest, reach
	for place, person in people do
		local hero, spot = person.hero, person.spot
		if (hero.gone == nil) ~= Walker.shown then hero:vanish(not Walker.shown and Walker.AWAY or nil) end
		local far = (spot.Position - eye).Magnitude
		hero.patience = (not awake or not Walker.shown or far > FAR) and math.huge or far > HALF and 0.05 or 0
		if hero.patience == math.huge then continue end
		local away = mine and (mine.spot.Position - spot.Position).Magnitude or math.huge
		if away < REACH then
			if not nearest or away < reach then nearest, reach = hero, away end
			hero.acting.watch = spot:PointToObjectSpace(mine.hero.model.Head.Position)
			person.seen = person.seen or now
			if now - person.seen > NOTICE then
				if now > person.again then
					hero:play("wave")
					say(hero)
					Audio.at("hub.hello", hero.model.Head.Position)
				end
				person.again = now + AGAIN
			end
		else
			hero.acting.watch, person.seen = nil, nil
		end
		if place.loop and not hero.acting.act then hero:play(place.loop) end
	end
	if mine then mine.hero.acting.watch = nearest and mine.spot:PointToObjectSpace(nearest.model.Head.Position) end
end

function Townsfolk.start()
	folder = UIKit.new("Folder", { Name = "Townsfolk" }, workspace)
end

return Townsfolk
