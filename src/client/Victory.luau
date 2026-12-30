-- The picture after a battle that is won: whoever struck last in the middle, and the friends close around. First everyone has a pose of
-- their own. Then they look at each other, two of them touch hands while the others cheer, and whoever struck last has the last word
-- (see Cheers). After a guardian all of them raise their weapons, and the camera flies around them.
-- The right part of the picture stays free for what the screen has to say.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Data = ReplicatedStorage.Shared.Data
local Acts = require(Data.Acts)
local Colors = require(Data.Colors)
local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local CharacterModels = require(script.Parent.CharacterModels)
local Cheers = require(script.Parent.Cheers)
local Effects = require(script.Parent.Effects)
local Faces = require(script.Parent.Faces)
local FilmKit = require(script.Parent.FilmKit)
local Horizon = require(script.Parent.Horizon)

local Victory = {}

local up, v3, rad = Vector3.yAxis, Vector3.new, math.rad
local WHITE, GOLD, SOFT = Color3.new(1, 1, 1), Color3.fromRGB(255, 214, 130), Color3.fromRGB(246, 238, 236)

-- Seconds after the cut: the friends turn to whoever struck last, two hands go out to each other, the last word, and all of them look
-- at the camera. After a guardian, all of that is so much later
local GLANCE, MEET, WORD, SMILE = 1, 1.55, 3.05, 4.5
local ASIDE = 0.55 -- when the camera begins to make room for the page with the result
local FLIGHT = 1.5

local FOV = 42
local FREE = 0.43 -- the middle of the free part is so far to the left of the middle of the picture, as a share of half its width
local MIDDLE = v3(3.4, 0, 11.6) -- where whoever struck last stands
-- How many studs the picture shows from top to bottom there: enough for everyone from their boots up, and yet one sees them smile. FAR
-- is how far away the camera is then, and HIGH how far above the middle: like this one sees whoever stands behind the others
local TALL, FAR, HIGH = 8.7, 8.7 / 2 / math.tan(rad(FOV / 2)), 1.9

-- Who takes up the least room comes first
local ROOM = { Sable = 1, Kai = 2, Bram = 3, Celeste = 4, Astra = 5, Juno = 6, Mira = 7, Orion = 8, Tolly = 9 }
-- The free hand of whoever struck last goes to the first of the others. The second one stands on their other side, and the third one
-- a step behind in the gap between these two: behind the two hands one would see no more than a strip of them. { how far beside them in
-- the picture, how far behind them, how many degrees they are turned to them }
local BESIDE = { { 3.15, 0.6, 26 }, { -3.2, 0.9, 16 }, { -1.5, 2.2, 0 } }
-- Whoever stands on the right side with something wide on the outside: so far all of them move to the left, away from the page
local BROAD = { Bram = 0.4, Orion = 0.4 }

local function field(scene, x, y, z) return scene.CENTER + v3(x, y, z) end

-- A view of a place in the field, with so many studs from the top of the picture to its bottom. above: how much higher the camera is.
-- free: how far to the left of the middle that place is, FREE if it isn't said.
local function view(scene, x, y, z, tall, above, free)
	local size = workspace.CurrentCamera.ViewportSize
	local shape = size.X / size.Y
	local to = field(scene, x - (free or FREE) * tall / 2 * math.max(shape, 16 / 9), y, z)
	return { to + v3(0, above, -tall / 2 / math.tan(rad(FOV / 2))), to, math.deg(2 * math.atan(math.tan(rad(FOV / 2)) * math.max(1, 16 / 9 / shape))) }
end

-- Who carries what they fight with on their left side: a shield, a bow, or a star that floats over the hand.
local function freeHand(unit) return Acts.of(unit.def.id).idle.blade and "left" or "right" end

-- Everyone's own pose. They stand close together: no flash is so large that it wipes out a friend's face.
local function pose(unit)
	local act = table.clone(Acts.of(unit.def.id).victory)
	act.cues = table.clone(act.cues or {})
	for i, cue in act.cues do
		if cue.burst ~= "star" then continue end
		act.cues[i] = table.clone(cue)
		act.cues[i].count, act.cues[i].size = 1, cue.size * 0.5
	end
	if unit.def.id == "Kai" then -- his sword stays upright: it would sink before the face of the friend beside him
		for _, channel in { "right", "blade" } do
			local rows = {}
			for _, row in act[channel] do
				if row[1] < 0.8 then table.insert(rows, row) end
			end
			act[channel] = rows
		end
	elseif act.stuck then -- his shield is turned aside from the first moment: so near, it would be larger than he is
		act.stuck = table.clone(act.stuck)
		for i, row in act.stuck do
			if not row[3] then continue end
			row = table.clone(row)
			row[3], row[5], row[6] = -1.25, 0.5, -52
			act.stuck[i] = row
		end
	end
	return act
end

-- The others of the team, in the order of their places. Two free hands that are next to each other are the best. Mira gets the place on
-- the far left: there her staff is on the outside, and in every other place it is before somebody's face.
local function arrange(winner, team)
	local others = {}
	for _, unit in team do
		if unit ~= winner then table.insert(others, unit) end
	end
	local hand = freeHand(winner)
	local function weight(unit) return ROOM[unit.def.id] + (freeHand(unit) == hand and 20 or 0) end
	table.sort(others, function(a, b) return weight(a) < weight(b) end)
	if #others == 3 and ROOM[others[2].def.id] > ROOM[others[3].def.id] then others[2], others[3] = others[3], others[2] end
	-- On the side of the page there is no room for a shield, but behind the others Bram is still seen: he is the tallest of them
	if hand == "right" and #others == 3 and others[2].def.id == "Bram" then others[2], others[3] = others[3], others[2] end
	local left = hand == "right" and 1 or 2
	for i, unit in others do
		if unit.def.id == "Mira" and others[left] then others[i], others[left] = others[left], unit end
	end
	return others, hand
end

-- Degrees to somebody's right where a place is, and no more than most.
local function towards(unit, place, most)
	local way = unit.spot:PointToObjectSpace(place)
	return math.clamp(math.deg(math.atan2(way.X, -way.Z)), -most, most)
end

-- Where somebody looks who looks at another one: a little in front of them, so that one sees both of their faces.
local function face(unit) return unit.spot.Position + v3(0, 5.3, -1.9) end

-- Turns the way to a place towards somebody who watches, so that they still see the face: from behind, it would be nothing but hair.
local AVERTED = rad(52) -- as far as that
local function shown(from, place, eye)
	local way, seen = place - from, eye - from
	local front = math.atan2(seen.X, seen.Z)
	local angle = (math.atan2(way.X, way.Z) - front + math.pi) % (2 * math.pi) - math.pi
	if math.abs(angle) <= AVERTED then return place end
	local turn, far = front + math.sign(angle) * AVERTED, math.sqrt(way.X * way.X + way.Z * way.Z)
	return from + v3(math.sin(turn) * far, way.Y, math.cos(turn) * far)
end

-- Gold falls out of the sky, for as long as its parent is there. share: how much of it, 1 is after a guardian
local function goldRain(scene, parent, share, later)
	local cloud = Effects.makePart(CFrame.new(field(scene, MIDDLE.X, 13, MIDDLE.Z + 1.5)), v3(17, 1, 13))
	cloud.Name, cloud.Parent = "GoldRain", parent
	for _, info in { { "sparkle", 0.36, 22 }, { "glow", 0.2, 16 } } do -- lights: small drawn stars look like paper against a dark sky
		local gold = Effects.emitter(info[1], GOLD, info[2])
		gold.Shape, gold.EmissionDirection, gold.SpreadAngle = Enum.ParticleEmitterShape.Box, Enum.NormalId.Bottom, Vector2.new(14, 14)
		gold.Speed, gold.Lifetime, gold.Acceleration, gold.Drag, gold.Rate = NumberRange.new(2, 3.5), NumberRange.new(3, 4.4), v3(0.3, -1.6, 0), 0.4, info[3] * share
		gold.RotSpeed = NumberRange.new(-30, 30)
		gold.ZOffset = -9 -- behind the heroes, also what falls in front of them: a star before a face would bleach it
		gold.Parent = cloud
		later(0.4, function() gold.Enabled = true end)
	end
end

---- The evening

-- White clothes and pale hair stand out from it as they never would from the sky of the day. The warm light on the faces is the low
-- sun itself (see BattleScene), and from behind the colour of whoever struck last draws an edge around everybody. seats, guardian: see
-- Horizon
local function evening(scene, colors, seats, guardian)
	FilmKit.evening({ scene = scene, color = colors.color, deep = colors.deep })
	Horizon.build(scene, scene.folder, seats, Color3.fromRGB(236, 138, 150), guardian)
	for _, lamp in scene.arena.EdgeLights.front:GetChildren() do
		lamp.SpotLight.Color, lamp.SpotLight.Brightness = colors.color, 1.1
	end
end

---- After a guardian

-- It rains gold, and some stars fall
local function honours(scene, later)
	goldRain(scene, scene.folder, 1, later)
	for i, info in { { 1.3, 70, 118 }, { 2.7, -40, 128 }, { 5.2, 95, 104 } } do
		later(info[1], function()
			local from = field(scene, info[2], info[3], 190)
			Effects.star(from, from + v3(i == 2 and 95 or -95, -46, 0), Color3.fromRGB(225, 238, 255), 2.4, 1, Enum.EasingStyle.Linear).Parent = scene.folder
		end)
	end
end

-- From their side around to the front, until the camera is where the picture is to be seen from: one sees their faces all the way,
-- and the places far away go past behind them. side: where it begins, 1 is on the right. lamp: the light on them, which runs ahead of
-- the camera.
local AROUND = rad(78)
local function flyAround(scene, goal, pivot, side, lamp, alive)
	local home = lamp.CFrame
	local function fly(left)
		local turn, high = CFrame.new(pivot) * CFrame.Angles(0, AROUND * side * left, 0) * CFrame.new(-pivot), math.sin(math.pi * left)
		lamp.CFrame = turn * home
		return turn * goal[1] + up * 1.6 * high, turn * goal[2]:Lerp(pivot + up * (goal[2].Y - pivot.Y), left * left), goal[3] + 6 * left
	end
	scene:look("evening", fly(1))
	Effects.animate(FLIGHT, function(t)
		if not alive() then return end
		local from, to, fov = fly(1 - TweenService:GetValue(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut))
		CameraRig.look(from, to, fov, 0)
	end)
end

----

-- returned: who was a giant until now. Call it while nobody sees it: it waits until everyone is in their pose, and then the camera cuts
-- to them. scene.says is what the last word is, and when one hears it.
function Victory.play(scene, winner, returned)
	local party = {}
	scene.over, scene.party = true, party
	local function alive() return scene.party == party and scene.connection.Connected end
	local function later(seconds, call, ...)
		task.delay(seconds, function(...)
			if alive() then call(...) end
		end, ...)
	end
	local guarded -- the id of the guardian, if there was one
	for _, unit in scene.units do guarded = unit.side == "enemy" and unit.def.look and unit.def.id or guarded end
	local others, hand = arrange(winner, scene:standing("ally"))
	local partner, way = others[1], hand == "left" and -1 or 1
	local team = { winner, table.unpack(others) }
	local crossed = partner and freeHand(partner) == hand
	local kind = partner and Cheers.likes(partner.def.id, crossed)
	local colors = Colors(winner.def)

	-- Everyone gets to their place, which nobody may see, and begins their pose
	local all = view(scene, MIDDLE.X, 3.75, MIDDLE.Z, TALL, HIGH)
	local eye, aside = v3(all[1].X, scene.CENTER.Y, all[1].Z), FREE * TALL / 2 * 16 / 9
	local right = others[way < 0 and 1 or 2]
	local moved = (right and BROAD[right.def.id] or 0) - (way < 0 and 0.35 or 0) -- on the left there are two of them then
	local function placeOf(i)
		local info = BESIDE[i]
		local side = info[1] * way * (i == 1 and (kind == "shoulder" and (partner.def.id == "Bram" and 0.82 or 0.93) or crossed and 0.94 or 1) or 1)
		if way > 0 then side *= i == 1 and 0.92 or (i == 3 or moved > 0) and 0.87 or 1 end -- the page begins on that side
		local x = MIDDLE.X - aside + (aside + side + moved) * (FAR + info[2]) / FAR -- farther away it takes more to look as far beside them
		return CFrame.lookAt(field(scene, x, 0, MIDDLE.Z + info[2]), eye) * CFrame.Angles(0, math.sign(side) * rad(info[3]), 0)
	end
	for i, unit in team do
		unit.front = nil
		scene:hide(unit, false)
		unit.actor.acting.watch, unit.actor.acting.reaches = nil, nil
		if guarded then unit.actor:play(Cheers.raise(unit.def.id), true, true) elseif i == 1 then unit.actor:play(pose(unit), true, true) else unit.actor:rest(0) end
	end
	scene:setActive(nil)
	local floor = scene.light.parts.floor
	for piece, bright in floor do -- the star in it would be the brightest thing in this picture
		floor[piece] = Color3.new():Lerp(bright, (piece:IsA("WedgePart") and 0.4 or 1) * 0.62)
		piece.Color = floor[piece]
	end
	local soft = Instance.new("SpotLight") -- soft light from the front, from so far away that all of them have the same of it. It has no colour: the low sun has enough of it
	soft.Color, soft.Brightness, soft.Range, soft.Angle = SOFT, 0.24, 58, 60
	local lamp = Effects.makePart(CFrame.lookAt(field(scene, 9, 9, -8), field(scene, MIDDLE.X, 3.6, MIDDLE.Z)), Vector3.one)
	lamp.Parent, soft.Parent = scene.folder, lamp
	-- The castle is seen above the two hands, where nobody stands behind them, and the gate beyond the friend on the left
	local function left(x) return math.deg(math.atan((MIDDLE.X - (all[1] - scene.CENTER).X + x) / FAR)) end
	evening(scene, colors, { castle = left(way * 1.6), gate = left(2.9) + 5 }, guarded)
	if guarded then honours(scene, later) end
	CharacterModels.settle(function()
		scene:put(winner, CFrame.lookAt(field(scene, MIDDLE.X + moved, 0, MIDDLE.Z), eye) * CFrame.Angles(0, -way * rad(8), 0))
		for i, unit in others do scene:put(unit, placeOf(i)) end
	end)

	local delay = guarded and FLIGHT + 0.1 or 0
	local spot, color = winner.spot.Position, colors.color
	if guarded then
		local pivot, side = v3(0, 0, 0), 1
		for _, unit in team do
			pivot += unit.spot.Position / #team
			if unit.def.id == "Bram" then side = -1 end -- seen from the right, all of them would be behind his shield
		end
		task.spawn(flyAround, scene, all, pivot, side, lamp, alive)
		later(0.42, function()
			Audio.play("heaven", 1.1, 0.8)
			Effects.shockwave(pivot + up * 0.15, GOLD, 30, 0.9)
			for _, unit in team do task.delay(1.2, Effects.rise(unit.spot.Position, Colors(unit.def).color, 4)) end
		end)
	else -- first the picture is theirs alone, with room for what they hold up. Then the camera comes nearer, and makes room beside them
		local low, wide = view(scene, MIDDLE.X - 0.4, 3.9, MIDDLE.Z, 7.4, -1.4, 0.06), view(scene, MIDDLE.X, 4.3, MIDDLE.Z, 9.2, 0, 0.14)
		scene:pan("evening", low, wide, 0.9, Enum.EasingStyle.Quint)
		later(ASIDE, function() CameraRig.look(all[1], all[2], all[3], 1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut) end)
		for i, unit in others do later(0.06 + i * 0.09, unit.actor.play, unit.actor, pose(unit), true) end
		goldRain(scene, scene.folder, 0.3, later)
		local tones = {}
		for i, unit in team do tones[i] = Colors(unit.def).color end
		task.spawn(Horizon.greet, scene, tones, alive)
		Effects.sigil(spot + up * 0.12, color, 8, 2.4)
		Effects.shockwave(spot + up * 0.15, color, 18, 0.6)
		task.delay(3, Effects.rise(spot, color, 7))
	end
	for _, unit in returned or {} do -- out of her petals
		local light = Colors(unit.def).color
		Effects.tint(unit.actor.outline, light:Lerp(WHITE, 0.6), 0, 0.8)
		Effects.burst(scene:chest(unit), "petal", light, 24, 1.5)
		task.delay(1.6, Effects.rise(unit.spot.Position, light, 5))
	end

	-- They look at each other
	local function watch(unit, place)
		unit.actor.acting.watch = place and unit.spot:PointToObjectSpace(shown(unit.spot.Position + up * 5.3, place, eye)) or nil
	end
	local function smile(unit, wide) unit.actor.model:SetAttribute("Face", (wide and Cheers.laugh or Cheers.smile)(unit.def.id)) end
	for i, unit in others do
		later(delay + GLANCE + (i - 1) * 0.12, function()
			unit.actor:play(Cheers.ease(unit.def.id), true)
			watch(unit, face(winner))
			smile(unit)
		end)
	end
	if partner then later(delay + MEET - 0.22, watch, winner, face(partner)) end
	later(delay + MEET - 0.22, smile, winner)

	local function at(unit, place, of)
		local angle, look = towards(unit, place, 75), towards(unit, of, 55)
		return { hand = freeHand(unit), way = look < 0 and -1 or 1, angle = angle, look = look }
	end
	-- A hand gets to a place by the time it says, however the body moves, and leaves it again. where: a function that returns the place
	local function reach(unit, side, where, hit, stay, shareOf)
		local acting, began, goal = unit.actor.acting, os.clock(), { share = 0 }
		acting.reaches = { [side] = goal }
		task.spawn(function()
			while alive() and acting.reaches and acting.reaches[side] == goal do
				local t = os.clock() - began
				if t > hit + stay + 0.24 then break end
				local share = shareOf and shareOf(t) or math.clamp(t < hit and (t - hit + 0.17) / 0.17 or 1 - (t - hit - stay) / 0.24, 0, 1)
				goal.at, goal.share = where(), share * share * (3 - 2 * share)
				RunService.PreSimulation:Wait()
			end
			if acting.reaches and acting.reaches[side] == goal then acting.reaches = nil end
		end)
	end

	-- The two who touch hands
	local function meet()
		local info = Cheers.meetings[kind]
		local a, b = winner.spot.Position, partner.spot.Position
		local place = a:Lerp(b, crossed and 0.56 or 0.5) + v3(0, info.high, -info.forth)
		watch(winner, nil)
		watch(partner, nil)
		local side = freeHand(partner)
		partner.actor:play(Cheers.meet(partner.def.id, kind, at(partner, kind == "shoulder" and a + up * info.high or place, face(winner))), true)
		if kind == "shoulder" then
			winner.actor:play(Cheers.thank(winner.def.id, at(winner, place, face(partner))), true)
			local shoulder = winner.actor.model[way < 0 and "LeftUpperArm" or "RightUpperArm"]
			local outside = (b - a).Unit * 0.3 + up * 0.46
			reach(partner, side, function() return partner.spot:PointToObjectSpace(shoulder.Position + outside) end, Cheers.HIT, info.stay)
		else
			winner.actor:play(Cheers.meet(winner.def.id, kind, at(winner, place, face(partner))), true)
			local off = (b - a).Unit * 0.24 -- from the middle of a fist to its knuckles
			reach(partner, side, function() return partner.spot:PointToObjectSpace(place + off) end, Cheers.HIT, info.stay)
			reach(winner, hand, function() return winner.spot:PointToObjectSpace(place - off) end, Cheers.HIT, info.stay)
		end
		later(Cheers.HIT, function()
			Audio.play("friends." .. kind)
			if kind ~= "bump" and kind ~= "five" then return end
			for _, unit in { winner, partner } do
				unit.actor:stop(0.05)
				Effects.burst(place, "sparkle", Colors(unit.def).color, 7, 0.32)
			end
			Effects.burst(place, "star", GOLD, 1, 0.24)
			CameraRig.kick = math.max(CameraRig.kick, 0.3)
		end)
	end
	-- And the others
	local function cheer(unit)
		local act, claps = Cheers.cheer(unit.def.id, at(unit, face(winner), face(winner)))
		watch(unit, nil)
		unit.actor:play(act, true)
		if not claps then return end
		local side, acting = freeHand(unit), unit.actor.acting
		local last = Cheers.CLAPS[#Cheers.CLAPS]
		local pace = Cheers.CLAPS[2] - Cheers.CLAPS[1]
		reach(unit, side, function() return acting.arms[side == "left" and "right" or "left"].fistAt end, last, 0.05, function(t)
			local first = Cheers.CLAPS[1]
			if t < first then return math.clamp((t - first + 0.16) / 0.16, 0, 1) end
			return t > last and 1 - math.min(1, (t - last) / 0.2) or 0.55 + 0.45 * math.abs(math.cos(math.pi * (t - first) / pace))
		end)
	end
	if partner then
		later(delay + MEET, meet)
		for i = 2, #others do later(delay + MEET + 0.1 + (i - 2) * 0.35, cheer, others[i]) end
	end

	-- The last word, and then a picture of all of them
	local word = delay + (partner and WORD or GLANCE + 0.6)
	local lines = Cheers.LINES[winner.def.id]
	local text = lines[guarded and #lines or math.random(#lines - 1)]
	scene.says = { at = os.clock() + word + 0.15, text = text, def = winner.def }
	later(word, function()
		watch(winner, nil)
		winner.actor:play(Cheers.word(winner.def.id, at(winner, eye, eye)), true)
		later(0.15, Faces.speak, winner.actor.model, text)
		if partner then watch(partner, face(winner)) end
		for _, unit in others do watch(unit, face(winner)) end
	end)
	later(word + SMILE - WORD, function()
		for i, unit in team do
			later((i - 1) * 0.09, function()
				watch(unit, eye + up * 4.4)
				smile(unit, true)
				later(1.1, smile, unit)
			end)
		end
		CameraRig.look(all[1] + v3(0.4, 0, 0.7), all[2] + v3(0.4, 0.1, 0.7), all[3], 16, Enum.EasingStyle.Sine)
	end)

	-- After that they stand together until the player goes on: now and then two of them look at each other, or one sees what they have won
	local page = field(scene, MIDDLE.X - 8, 4.6, MIDDLE.Z - 5)
	later(word + SMILE - WORD + 1.9, function()
		local last
		while alive() do
			local one, other = team[math.random(#team)], team[math.random(#team)]
			if one == last and #team > 1 then
				task.wait()
				continue
			end
			last = one
			watch(one, one == other and page or face(other))
			task.wait(0.35)
			if one ~= other then watch(other, face(one)) end
			task.wait(1.6 + math.random())
			watch(one, eye + up * 4.4)
			task.wait(0.3)
			watch(other, eye + up * 4.4)
			task.wait(0.8 + math.random())
		end
	end)
end

-- The player has a new level: light comes out of the ground in front of each of them.
function Victory.glow(scene)
	for _, unit in scene:standing("ally") do
		local feet = unit.spot.Position
		Effects.light(feet + unit.spot.LookVector * 1.8 + up * 0.7, GOLD, 5, 8, 0.7)
		Effects.burst(feet + up * 0.8, "starlet", GOLD, 5, 0.3)
		task.delay(0.6, Effects.rise(feet, GOLD, 3.4))
	end
end

return Victory
