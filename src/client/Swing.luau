-- Hair, coats, skirts and scarves on chains of bones: they lag behind the body on springs, sway in the wind and lie on the legs
-- that lift them. The models bring the bones, each with an attribute Tip: from there to the end of what hangs on it. Hair that
-- lies on the trunk also has Back, where that end is at rest, seen from the chest, and pigtails and a fringe have it seen from
-- the head. Data.Swings has the numbers. What a spring does within a step is worked out exactly, so it looks the same at 15 and
-- at 144 pictures a second.
local Swings = require(game:GetService("ReplicatedStorage").Shared.Data.Swings)

local Wind = require(script.Parent.Wind)

local Swing = {}
Swing.__index = Swing

local rad, sin, cos, tan, asin, acos, atan2, sqrt, exp, abs, min, max, clamp = math.rad, math.sin, math.cos, math.tan, math.asin, math.acos, math.atan2, math.sqrt, math.exp, math.abs, math.min, math.max, math.clamp
local v3, ZERO, FLAT = Vector3.new, Vector3.zero, Vector3.new(1, 0, 1)
local WAVE = 2 * math.pi / 2.5 -- it takes 2.5 seconds from one breath of the wind to the next
local PUFF = 1 -- how much further than such a breath a puff takes cloth with it
local SLOW, MORE = 0.7, 7 -- who breathes or shifts their weight moves at less than so many studs a second. Cloth feels that so many times more, or nobody would see it
local LATE = 7 -- how soon it feels that: about 0.15 seconds after the body, so that no small jerk of it is seen in the cloth
local FAST = 28 -- studs a second: nothing streams out further behind a body that is faster
local DROP = 30 -- studs a second: whoever comes down that fast has their coat as wide open as it gets
local JUMP, SPIN = 150, 45 -- studs and radians a second: a body that moves more than that was put somewhere else
local WHIP = 10 -- radians a second: no kick throws anything faster than that
local LIFT, FALL = 12, 5 -- radians a second that a leg lifts cloth at most, and how quickly it falls again: between two strides it stays half open
local ROUND = rad(50) -- where cloth lies on a leg it isn't turned aside by more than this
local AIR = 0.08 -- studs between a leg and the cloth on it
local CLOTH, REACH = 0.12, 1.8 -- studs that it stays behind the middle of a shield, and from how far before that it is brought back

-- Where the balls are that a leg consists of: shares of its middle from the top to the bottom
local BALLS = { Upper = { 0, 0.2, 0.4, 0.6, 0.8, 1 }, Lower = { 0.3, 0.6, 0.9 } }

local function ease(x)
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- How far a strand that points to `now` has to turn to its side until a ball is below it, and how much that counts: less and less
-- towards the edge of the ball and where the strand can't reach it any more, so that nothing changes at once.
local function over(ball, thick, now, side, across, length, wide)
	local beside = thick + wide - abs(ball:Dot(across))
	if beside <= 0 then return 0, 0 end
	local x, y = ball:Dot(side), ball:Dot(now)
	local far = sqrt(x * x + y * y)
	if far >= length + thick or far <= thick * 0.3 then return 0, 0 end
	local share = ease(beside / (thick * 0.7)) * ease((length + thick - far) / (thick * 0.6)) * ease((far / thick - 0.3) / 0.4)
	local touch = far * far - thick * thick
	local half = touch <= length * length and asin(min(1, thick / far)) or acos((length * length + touch) / (2 * length * far)) -- or only its end touches
	return atan2(x, y) + min(half, ROUND), share
end

-- Below the upper bone of a coat a leg can be so far out that the lower one doesn't get over it within the limit of its hem. Then
-- the upper one goes out further, and the lower one hangs down from there. Returns how far that has to be, seen from where the body
-- would carry it, and how much that counts.
local function bent(strand, ball, thick, side, across)
	local y, length = ball:Dot(strand.still), strand.length
	if y < length - thick / 2 then return 0, 0 end
	local beside = thick + strand.wide - abs(ball:Dot(across))
	if beside <= 0 then return 0, 0 end
	local x, once, twice = ball:Dot(side), strand.once, strand.twice -- cosine and sine of the hem's limit, and of twice as much
	-- How far outside of the ball's middle the lower one gets: if it does everything, if both do the same, and if it hangs down
	local none, half, all = (y - length) * twice.Y - x * twice.X, y * once.Y - x * once.X, length * twice.Y - x
	if none >= thick or half < thick and all <= half then return 0, 0 end
	local share = ease(beside / (thick * 0.7)) * ease((y - length) / thick + 0.5)
		* ease((2 * length * once.X - y) / (length * 0.4)) * ease(1 + (all - thick) / 0.3) -- not where even that is no help
	local angle = half >= thick and (thick - none) / (half - none) or 1 + min(1, (thick - half) / (all - half))
	return angle * strand.hem, share * ease(angle * 4)
end

-- Where a part is at rest, seen from the one above it
local function joined(upper, lower, joint)
	return upper[joint].CFrame * lower[joint].CFrame:Inverse()
end

---- What there is to move

local function numbersFor(hero, name)
	local own = hero[name]
	if not own then return nil end
	local numbers = table.clone(Swings.kinds[own.kind])
	for key, value in own do numbers[key] = value end
	return numbers
end

-- Strands that don't hang as the model has them: the outer ones closer to the middle and shorter, and every second one further off the back
local function part(group)
	local close, apart, short, widest = group.numbers.close, group.numbers.apart, group.numbers.short, 0
	for _, root in group.levels[1] do widest = max(widest, abs(root.place.X)) end
	for level, strands in group.levels do
		for _, strand in strands do
			local root = strand
			while root.above do root = root.above end
			strand.fall = (strand.along + v3(-root.place.X / widest * tan(rad(close[level])), 0, strand.number % 2 * tan(rad(apart[level])))).Unit
			if strand.above then strand.start *= 1 - short * abs(root.place.X) / widest end
		end
	end
end

-- Returns nil for a model without such bones.
function Swing.new(model)
	local hero = Swings.heroes[model.Name]
	if not hero then return nil end
	local self = setmetatable({ homes = {}, mixes = {}, groups = {}, legs = {}, balls = {}, hips = model.LowerTorso, chest = model:FindFirstChild("Chest", true) }, Swing)
	local strands, groups, homes = {}, {}, {}
	for _, bone in model:GetDescendants() do -- parents come before their children
		local tip = bone:IsA("Bone") and bone:GetAttribute("Tip")
		if not tip then continue end
		local name, number, letter = string.match(bone.Name, "^(%a-)(%d*)(%u?)$")
		local group = groups[name]
		if not group then
			group = { numbers = numbersFor(hero, name), levels = {} }
			if not group.numbers then continue end
			groups[name] = group
			table.insert(self.groups, group)
		end
		number = tonumber(number) or 0
		local above, numbers = strands[bone.Parent], group.numbers
		local home = above and above.home or homes[bone.Parent]
		if not home then
			home = { item = bone.Parent, bends = bone.Parent:IsA("Bone"), more = ZERO }
			homes[bone.Parent] = home
			table.insert(self.homes, home)
		end
		local level = letter == "" and 1 or string.byte(letter) - 64
		-- What carries it: the part that it grows from, or the chest too
		local carrier, share, back = home, numbers.trunk and numbers.trunk[level], bone:GetAttribute("Back")
		if share then
			home.mixes = home.mixes or {}
			carrier = home.mixes[share] or { home = home, share = share }
			if not home.mixes[share] then table.insert(self.mixes, carrier) end
			home.mixes[share] = carrier
		end
		local away = back and (back * (share and v3(0.5, 0, 1) or numbers.around and FLAT or Vector3.xAxis)).Unit
		local strand = {
			bone = bone, place = bone.CFrame, start = bone.CFrame.Position, above = above, home = home, carrier = carrier, along = tip.Unit, length = tip.Magnitude, number = number,
			away = away, room = back and back:Dot(away) - numbers.gap,
			off = ZERO, rate = ZERO, lift = 0, need = 0, raised = 0, most = tan(rad(numbers.most[level])), sway = rad(numbers.sway[level]),
			least = cos(rad(numbers.within[level])), widest = sin(rad(numbers.within[level])),
			-- Every chain has a wind of its own: strands of hair follow each other by 0.1 seconds, and two neighbours never do the same
			phase = number * (back and 0.25 or 0.45) + level * 0.5, quick = 3.2 + 2.4 * ((number * 0.618 + level * 0.3) % 1),
			late = 0.3 * (number * 0.382 % 1) + 0.06 * (level - 1), turned = 0.5 * (number % 2 * 2 - 1),
		}
		strands[bone] = strand
		group.levels[level] = group.levels[level] or {}
		table.insert(group.levels[level], strand)
	end
	if #self.groups == 0 then return nil end
	self.shield = hero.shield and model:FindFirstChild(hero.shield)
	if hero.legs then self:_measure(model, hero.legs) end
	for _, group in self.groups do
		if group.numbers.panels then self:_sew(group) end
		if group.numbers.close then part(group) end
	end
	return self
end

-- The legs as rows of balls
function Swing:_measure(model, rows)
	for i, side in { "Left", "Right" } do
		local rest, above = CFrame.identity, self.hips
		self.balls[i] = {}
		for k, name in { "Upper", "Lower" } do
			local row, leg = rows[side][k], { part = model[`{side}{name}Leg`], balls = {} }
			rest *= joined(above, leg.part, side .. (k == 1 and "HipRigAttachment" or "KneeRigAttachment"))
			above = leg.part
			local top, bottom = v3(row[1], row[2], row[3]), v3(row[5], row[6], row[7])
			for _, share in BALLS[name] do
				local at = top:Lerp(bottom, share)
				local ball = { at = at, rest = rest * at, thick = row[4] + (row[8] - row[4]) * share + AIR, shin = k == 2 }
				table.insert(leg.balls, ball)
				table.insert(self.balls[i], ball)
			end
			table.insert(self.legs, leg)
		end
	end
end

-- Chains of one cloth know their neighbours, the side that they open to, the legs that can lift them, and how much of each leg
-- was below them from the start.
function Swing:_sew(group)
	local wide, middle = group.numbers.wide or 0.1, ZERO
	for _, root in group.levels[1] do middle += root.place.Position / #group.levels[1] end
	for _, strands in group.levels do
		local numbered = {}
		for _, strand in strands do numbered[strand.number] = strand end
		for _, panel in group.numbers.panels do
			local from, to, side = panel[1], panel[2], panel[3]
			for i = from, to do
				local strand = numbered[i]
				strand.left = numbered[i > from and i - 1 or panel.ring and to or -1]
				strand.right = numbered[i < to and i + 1 or panel.ring and from or -1]
				local root, at = strand, strand.place.Position
				while root.above do
					root = root.above
					at += root.place.Position
				end
				local out = ((root.place.Position - middle) * FLAT).Unit
				strand.out, strand.hem, strand.wide = side and v3(sin(rad(side)), 0, -cos(rad(side))) or out, rad(group.numbers.hem), wide
				strand.once, strand.twice = Vector2.new(cos(strand.hem), sin(strand.hem)), Vector2.new(cos(2 * strand.hem), sin(2 * strand.hem))
				strand.sides = out.X > 0.35 and { 2 } or out.X < -0.35 and { 1 } or { 1, 2 }
				strand.given, strand.bowed = {}, strands ~= group.levels[2] and group.levels[2] and {}
				local along = strand.along
				local aside = (strand.out - along * strand.out:Dot(along)).Unit
				strand.still = along
				for _, leg in strand.sides do
					for _, ball in self.balls[leg] do
						local turned, share = over(ball.rest - at, ball.thick, along, aside, along:Cross(aside), strand.length, wide)
						strand.given[ball] = max(0, turned * share)
						if not strand.bowed then continue end
						turned, share = bent(strand, ball.rest - at, ball.thick, aside, along:Cross(aside))
						strand.bowed[ball] = turned * share
					end
				end
			end
		end
	end
end

---- Where the body is

-- Returns true if it was put somewhere else since the last step.
function Swing:_moveHomes(dt)
	local fresh = self.fresh ~= false or dt > 0.25
	for _, home in self.homes do
		local now, was = home.bends and home.item.TransformedWorldCFrame or home.item.CFrame, home.frame
		if was and not fresh then
			local turned = min(now.LookVector:Dot(was.LookVector), now.UpVector:Dot(was.UpVector))
			fresh = (now.Position - was.Position).Magnitude > max(2, JUMP * dt) or acos(clamp(turned, -1, 1)) > max(0.9, SPIN * dt)
		end
		local speed = was and not fresh and (now.Position - was.Position) / dt or ZERO
		home.more = home.more:Lerp(speed * (MORE / (1 + speed:Dot(speed) / (SLOW * SLOW))), 1 - exp(-LATE * dt))
		home.frame, home.turn = now, now.Rotation
		home.sink = now.UpVector - Vector3.yAxis -- from where its own weight would be drawn to where the ground is
	end
	if #self.mixes > 0 then
		self.trunk = self.chest.TransformedWorldCFrame
		local turn = self.trunk.Rotation
		for _, mix in self.mixes do
			mix.turn = mix.home.turn:Lerp(turn, mix.share)
			mix.sink = mix.turn.UpVector - Vector3.yAxis
		end
	end
	self.fresh = false
	return fresh
end

function Swing:_moveLegs()
	for _, leg in self.legs do
		local frame = leg.part.CFrame
		for _, ball in leg.balls do ball.now = frame * ball.at end
	end
end

---- One step

-- How far a strand has to turn to its side so that the legs are below it, which always come from inside
function Swing:_lifted(strand, now)
	local out, from, still, turned = strand.home.frame:VectorToWorldSpace(strand.out), strand.from, strand.still, 0
	local side = (out - now * out:Dot(now)).Unit
	local across, bowed, swings = now:Cross(side), strand.bowed, 0
	if bowed then
		out = (out - still * out:Dot(still)).Unit
		swings = atan2(now:Dot(out), now:Dot(still))
	end
	for _, i in strand.sides do
		for _, ball in self.balls[i] do
			local to = ball.now - from
			if bowed then
				local angle, share = bent(strand, to, ball.thick, out, across)
				if share > 0 then turned = max(turned, (angle - bowed[ball] - swings) * share) end
			end
			if ball.shin and not strand.above then continue end
			local angle, share = over(to, ball.thick, now, side, across, strand.length, strand.wide)
			turned = max(turned, (angle - strand.given[ball]) * share)
		end
	end
	return min(turned, 2 * strand.hem), side
end

-- Whatever lifts the cloth, its hem doesn't go outwards by more than the numbers say: the lower bone hangs down again by as much
-- as the upper one is raised.
local function held(strand, towards)
	local still, side = strand.still, strand.home.frame:VectorToWorldSpace(strand.out)
	side = (side - still * side:Dot(still)).Unit
	local x, y = towards:Dot(side), towards:Dot(still)
	local turned, most = atan2(x, y), 2 * strand.hem - (strand.above and strand.above.raised or 0)
	strand.raised = min(turned, most)
	if turned <= most then return towards end
	local long = sqrt(x * x + y * y)
	return towards + side * (long * sin(most) - x) + still * (long * cos(most) - y)
end

-- Clothes stay behind a shield: their owner is always there, too. It counts less and less towards its edge and far before it, so that
-- nothing changes at once.
local function behind(strand, towards, shield)
	local half, ends = shield.Size / 2, shield.CFrame:PointToObjectSpace(strand.from + towards * strand.length)
	local short = CLOTH - ends.Z
	if short <= 0 or short >= REACH then return towards end
	local share = ease((half.X - abs(ends.X)) / 0.3) * ease((half.Y - abs(ends.Y)) / 0.3) * ease((REACH - short) / 0.5)
	return (towards * strand.length - shield.CFrame.LookVector * short * share).Unit
end

-- gust: how fast a wind blows that takes hold of this hero, if there is one
function Swing:step(dt, gust)
	local fresh, now, fall = self:_moveHomes(dt), os.clock(), exp(-FALL * dt)
	self:_moveLegs()
	local way, since, lasts, strength, aslant = Wind.puff(self.hips.Position, now)
	local aside = v3(-way.Z, 0, way.X)
	for _, group in self.groups do
		local n = group.numbers
		local k = n.damping * n.speed
		local d = sqrt(n.speed * n.speed - k * k)
		local fade, c, s = exp(-k * dt), cos(d * dt), sin(d * dt) / d
		local blown = gust and gust * n.drag or ZERO
		for level, strands in group.levels do
			for _, strand in strands do
				local carrier, above = strand.carrier, strand.above
				local from = (above and above.frame or strand.home.frame) * strand.start
				local still = carrier.turn * strand.along -- where the body would carry it
				local hanging = (strand.fall and carrier.turn * strand.fall or still) + carrier.sink * n.hang
				if above then hanging += above.swung * n.follow end
				hanging = hanging.Unit
				local goal = from + hanging * strand.length
				local push = Wind.push((since - strand.late) / lasts) * strength * PUFF
				local flutter = 0.5 * (1 + push) * sin(now * strand.quick - strand.phase)
				local rest = way * (strand.sway * (sin(now * WAVE - strand.phase) + push + flutter * 0.7)) + aside * (strand.sway * (flutter + push * (aslant + strand.turned))) + blown
				if fresh then
					strand.off, strand.rate, strand.speed, strand.lift = rest, ZERO, nil, 0
				else
					local speed = (goal - strand.goal) / dt
					if strand.out and n.opens then rest += strand.home.frame:VectorToWorldSpace(strand.out) * (n.opens * clamp(-speed.Y / DROP, 0, 1)) end
					speed = speed * min(1, FAST / max(speed.Magnitude, 0.01)) + strand.home.more
					rest -= speed * n.drag
					local off, rate = strand.off - rest, strand.rate - (speed - (strand.speed or speed)) * n.kick
					rate *= min(1, WHIP / max(rate.Magnitude, 0.01))
					strand.off = rest + (off * (c + k * s) + rate * s) * fade
					strand.rate = (rate * (c - k * s) - off * (n.speed * n.speed * s)) * fade
					strand.speed = speed
				end
				-- Only to the sides, and it doesn't go on for long beyond its limit
				local off, rate = strand.off, strand.rate
				off -= hanging * off:Dot(hanging)
				rate -= hanging * rate:Dot(hanging)
				local far = off.Magnitude
				if far > strand.most * 1.5 then
					local outwards = off / far
					off = outwards * (strand.most * 1.5)
					rate -= outwards * max(0, rate:Dot(outwards))
				end
				strand.goal, strand.off, strand.rate = goal, off, rate
				strand.from, strand.still, strand.hanging = from, still, hanging
			end
			for _, strand in strands do
				local off, left, right = strand.off, strand.left, strand.right
				if left or right then off = off * 0.6 + ((left or right).off + (right or left).off) * 0.2 end -- they are sewn together
				local share = off:Dot(off) / (strand.most * strand.most)
				off *= (1 + share * share) ^ -0.25
				local still, towards = strand.still, (strand.hanging + off).Unit
				local along = towards:Dot(still)
				if along < strand.least then towards = still * strand.least + (towards - still * along).Unit * strand.widest end
				if strand.away then -- it stays outside of the trunk, or of the neck
					local wall = n.trunk and self.trunk or strand.home.frame
					local short = strand.room - wall:PointToObjectSpace(strand.from + towards * strand.length):Dot(strand.away)
					if short > 0 then
						local away = wall:VectorToWorldSpace(strand.away)
						towards = (towards * strand.length + away * short).Unit
						strand.off = towards - strand.hanging
						strand.rate -= away * min(0, strand.rate:Dot(away))
					end
				end
				strand.now, strand.swung = towards, towards - strand.hanging
				if strand.out then strand.need, strand.side = self:_lifted(strand, towards) end
			end
			for _, strand in strands do
				local towards = strand.now
				if strand.out then
					local need = max(strand.need, strand.left and strand.left.need * 0.85 or 0, strand.right and strand.right.need * 0.85 or 0)
					local lift = fresh and need or max(min(need, strand.lift + LIFT * dt), need + (strand.lift - need) * fall)
					strand.lift = lift
					towards = held(strand, towards * cos(lift) + strand.side * sin(lift))
					if self.shield then towards = behind(strand, towards, self.shield) end
				end
				local still, turn, above = strand.still, strand.carrier.turn, strand.above
				local axis = still:Cross(towards)
				local far = axis.Magnitude
				if far > 1e-5 then turn = CFrame.fromAxisAngle(axis / far, atan2(far, still:Dot(towards))) * turn end
				strand.frame = turn + strand.from
				strand.bone.Transform = ((above and above.frame or strand.home.frame) * strand.place):ToObjectSpace(strand.frame)
			end
		end
	end
end

return Swing
