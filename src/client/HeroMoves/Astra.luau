-- How Astra fights: like the flagship of her fleet, with starlight on the edge of a long sword.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Outline = require(ReplicatedStorage.Shared.Outline)
local Audio = require(script.Parent.Parent.Audio)
local Effects = require(script.Parent.Parent.Effects)
local FilmKit = require(script.Parent.Parent.FilmKit)
local ImpactFrames = require(script.Parent.Parent.ImpactFrames)
local Moves = require(script.Parent.Parent.Moves)
local Strokes = require(script.Parent.Parent.Strokes)

local Astra = {}

local up, v3 = Vector3.yAxis, Vector3.new
local STYLE = Enum.EasingStyle

---- Starlit Edge

function Astra.basic(stage)
	local main = stage.main
	Moves.approach(stage, "basic", 5.2, 0.1, function()
		stage.scene:cameraClash(main, { v3(13.4, 2.7, 6.6), v3(0, 4.5, 3.2), 52 }, { v3(11.8, 2.6, 4.8), v3(0, 4.1, 2.5), 50 }, 1.2, STYLE.Quint)
	end)
	Audio.play("dawn.cut")
	Moves.till(stage, 0.13)
	Moves.tap(stage)
	Moves.till(stage, 0.42)
	Audio.play("dawn.slash")
	Moves.till(stage, 0.5)
	-- The blade stands in the golem's chest for a blink, and then it goes on through
	Moves.mark(stage, -104, 11, 0.9, 0.34)
	Strokes.wave(main.ground - v3(0, 0, 1.6), "Light", stage.color, 4, { tall = 1.1, seconds = 0.5 })
	FilmKit.shake(0.4)
	Moves.blow(stage, 0.08, 0.6)
	task.wait(0.36)
	Moves.home(stage)
end

---- Meridian Cross

function Astra.skill(stage)
	local scene, unit, main = stage.scene, stage.unit, stage.main
	local at = Moves.present(stage, "rise", { v3(3.2, 2.4, -8.8), v3(0, 4.6, 0), 52 }, { v3(2.2, 2.6, -7.6), v3(0, 5.2, 0), 48 }, 0.55)
	Audio.play("dawn.rise")
	Moves.till(stage, 0.32)
	Audio.play("dawn.gather")
	Effects.gather(at(0.4, 9.6, -0.4), stage.color, 3, 0.25)
	Strokes.ring(CFrame.new(at(0, 1, 0)), "Light", stage.color, 3.6, { spin = 260, tall = 0.6, seconds = 0.5 })
	Moves.till(stage, 0.52)

	-- As the target sees her: she comes running and cuts twice through the air. The first cut stays there until the second
	-- crosses it, and then the cross comes flying. The view gets wider while she comes closer
	local facing, tip = CFrame.lookAlong(main.ground, unit.spot.Position - main.ground), unit.actor.model.Weapon.Tip
	scene:pan("front", { facing * v3(1.8, 2.2, -3.2), facing * v3(-0.3, 3, -12), 31 }, { facing * v3(1.4, 2.4, -3.8), facing * v3(-0.2, 4.5, -12), 55 }, 0.9, STYLE.Quad)
	local scratch = Effects.makePart(CFrame.new(tip.WorldPosition), Vector3.one * 0.2, 1.4) -- what her blade leaves on the ground while she runs
	Strokes.tail(scratch, Vector3.zero, stage.color, 0.8, 0.5)
	local sparks = Effects.emitter("sparkle", stage.color, 0.4)
	sparks.Rate, sparks.Enabled, sparks.Parent = 60, true, scratch
	local running = true
	task.spawn(function()
		while running do
			scratch.Position = tip.WorldPosition * v3(1, 0, 1) + up * (unit.ground.Y + 0.12)
			RunService.PreRender:Wait()
		end
		sparks.Enabled = false
	end)
	Moves.approach(stage, "skill", 12, 0.12, function() end)
	running = false
	local FLIES, SEEN, THERE, STANDS, GONE = 0.54, 0.61, 0.72, 0.1, 1.16 -- seconds of the act; STANDS: how long the cross stands in them before they feel it
	local chest, from = scene:chest(main) - unit.spot.LookVector * 3, unit.spot * v3(0, 5, -2.6) -- it stops right before their chests
	local place = Moves.around(stage)
	local function flown() return math.clamp((os.clock() - stage.began - FLIES) / (THERE - FLIES), 0, 1) end
	local function cut(way, now)
		local viewer = -unit.spot.LookVector -- the cross faces the way that it flies, and gets as wide as their row
		local right = -viewer:Cross(up).Unit
		local x = CFrame.fromMatrix(Vector3.zero, (right * way - up * 0.74).Unit, viewer:Cross((right * way - up * 0.74).Unit), viewer)
		Audio.play("blade.great", way > 0 and 1 or 0.9)
		for i = 0, 4 do Effects.burst(from + x.RightVector * (i - 2) * 1.7, "sparkle", stage.color, 2, 0.4) end
		Strokes.slit(function() return x + from:Lerp(chest, flown()) end, stage.color, 8, 0.62, GONE - now,
			{ hang = (THERE + STANDS + 0.04 - now) / (GONE - now), swell = function() return 1 + 2 * flown() ^ 2 end })
	end
	Moves.till(stage, 0.2)
	cut(-1, 0.2)
	Moves.till(stage, 0.44)
	cut(1, 0.44)
	Moves.till(stage, FLIES)
	Audio.play("dawn.cross")
	Moves.till(stage, SEEN)
	scene:pan("behind", { place(15.6, 3, 15.4), place(0.4, 4, 2.6), 54 }, { place(14.6, 3.4, 14.4), place(0.2, 3.9, 2.2), 51 }, 1.2, STYLE.Quint)
	FilmKit.shake(0.3)
	Moves.till(stage, THERE)
	Audio.play("dawn.strike")
	Moves.till(stage, THERE + STANDS)
	Strokes.wave(main.ground, "Light", stage.color, 6.5, { tall = 1.6, seconds = 0.6 })
	Moves.blow(stage, 0.1)
	task.wait(0.5)
	Moves.home(stage)
end

---- Commander's Oath

function Astra.special(stage)
	local scene, unit = stage.scene, stage.unit
	local side = Moves.join(stage)
	local at = Moves.present(stage, "special", { v3(3 * side, 3.4, -8), v3(0, 4.4, 0), 48 }, { v3(2 * side, 2.6, -7), v3(0, 3.7, 0), 46 }, 0.55)
	Audio.play("dawn.oath")
	Moves.till(stage, 0.6)
	Audio.play("dawn.plant")
	Strokes.wave(at(0, 0, -1.3), "Light", stage.color, 6, { tall = 0.7, seconds = 0.6 })
	Effects.shockwave(at(0, 0.2, -1.3), stage.deep, 26, 0.6)
	FilmKit.shake(0.5)
	Moves.till(stage, 0.72)

	-- Where her sword stands, a fleet stands: its banners roll down behind them, one after another
	scene:cameraAllies(unit)
	stage.answered = true
	local order = table.clone(stage.targets)
	local function far(ally) return math.abs(ally.ground.X - unit.ground.X) end
	table.sort(order, function(a, b) return far(a) < far(b) end)
	for i, ally in order do task.delay((i - 1) * 0.08, Strokes.banner, CFrame.new(ally.ground + v3(0, 8.6, 2.2)), 2.7, 1.5) end

	-- She tears the sword out and holds it up, and that is what they have waited for
	Moves.till(stage, 1.16)
	Audio.play("dawn.call")
	for i, ally in order do
		if ally == unit then continue end
		task.delay((i - 2) * 0.05, function()
			scene:cheer(ally)
			task.wait(0.34)
			if not ally.fallen then Effects.burst(Moves.arm(ally).Position + up, "star", stage.color, 1, 0.26) end
		end)
	end
	stage.land()
	task.wait(0.66)
end

---- Heaven's Dawn

local TALL = 40 -- how tall the sword of heaven is, in studs
local BEFORE, BEHIND = v3(-3.4, 0, 17), v3(0, 0, -4.5) -- where she raises hers, and where that one comes down, seen from the enemies

-- It looks like hers, and hangs above a place with its tip down. Returns a table: sword, and hang(height, seconds, style,
-- direction), which lets it slide to where its tip is so many studs above the ground. go(seconds) lets it fade.
local function heaven(stage, place)
	local sword = stage.unit.actor.model.Weapon:Clone()
	for _, child in sword:GetChildren() do
		if not child:IsA("SurfaceAppearance") then child:Destroy() end
	end
	sword.Anchored, sword.CastShadow, sword.Size = true, false, sword.Size * (TALL / sword.Size.Y)
	local edge = Outline(sword)
	edge.FillColor, edge.FillTransparency = stage.color, 0.7
	sword.CFrame = CFrame.new(place + up * (76 + TALL / 2)) * CFrame.Angles(math.pi, 0, 0)
	sword.Parent = Effects.makePart(CFrame.new(), Vector3.one, 8)
	return {
		sword = sword,
		hang = function(height, ...) Effects.tween(sword, (...), { CFrame = CFrame.new(place + up * (height + TALL / 2)) * CFrame.Angles(math.pi, 0, 0) }, select(2, ...)) end,
		go = function(seconds)
			Effects.tween(sword, seconds, { Transparency = 1 }, STYLE.Sine)
			Effects.tween(edge, seconds, { FillTransparency = 1, OutlineTransparency = 1 }, STYLE.Sine)
		end,
	}
end

-- It falls behind the enemies, and the ground breaks.
local function judge(stage, ground, heavens)
	local foes, place = stage.foes, ground + BEHIND
	Audio.play("dawn.fall")
	for i = 1, 8 do
		local x, z = (i - 4.5) * 2.7, i % 3 - 5
		Strokes.slit(function() return Strokes.along(ground + v3(x, 16, z), -up) end, stage.color, 34, 0.4, 0.2)
	end
	heavens.hang(-4, 0.08, STYLE.Quad, Enum.EasingDirection.In)
	task.wait(0.08)
	local view = { ground + v3(15, 2.6, 20.5), ground + v3(-0.5, 9.6, 0), 62 }
	ImpactFrames.play(stage, place + up, { pattern = "drop", struck = foes, things = { [heavens.sword] = "light" }, view = view })
	stage.scene:pan("behind", view, { ground + v3(16, 2.8, 21.8), ground + v3(-0.5, 9.4, 0), 62 }, 0.8, STYLE.Quint)
	Strokes.crack(place, "Gem", stage.color, 21, 4)
	Strokes.wave(place, "Light", stage.color, 11, { tall = 2.4, seconds = 0.7 })
	Effects.shockwave(ground + up * 0.3, stage.color, 48, 0.8)
	Effects.light(ground + up * 6, stage.color, 4, 40, 0.9)
	for i = 1, 10 do -- pieces of the ground
		local angle = i * 2.4
		local out = v3(math.cos(angle), 0, math.sin(angle) * 0.6)
		Strokes.toss("Bit", "Gem", stage.color, 0.4 + 0.16 * (i % 3), place + out * 3, ground + out * (12 + i % 3 * 3), 0.6 + 0.05 * (i % 4), { arc = 6 + i % 3 * 3, spin = 2, lean = 40 })
	end
	for _, foe in foes do Effects.burst(foe.ground + v3(0, 1, -3), "puff", Color3.fromRGB(196, 178, 226), 3, 1.4, -4) end
	Audio.play("dawn.crash")
	FilmKit.shake(2.4)
	stage.land()
end

function Astra.ultimate(stage)
	local scene, foes = stage.scene, stage.foes
	local ground = FilmKit.middle(foes)
	local place = ground + BEHIND
	FilmKit.opening(stage)

	-- She raises her sword, and another one slides out of the sky, with its tip first
	local heavens = heaven(stage, place)
	local stand = CFrame.new(ground + BEFORE)
	FilmKit.place(stage, stand, "rise")
	scene:pan("behind", { stand * v3(5, 2.6, 9), ground + v3(-0.6, 12, 0), 64 }, { stand * v3(3.9, 2.5, 8.4), ground + v3(-0.4, 17, 0), 70 }, 1, STYLE.Sine)
	Audio.play("dawn.sky")
	task.wait(0.28)
	Audio.play("dawn.sword")
	Effects.sigil(place + up * 46, stage.color, 46, 1.1)
	heavens.hang(13, 0.5, STYLE.Quint)
	Effects.pillar(place, stage.color, 13, 60, 1.1)
	task.delay(0.25, FilmKit.brace, foes)
	task.wait(0.62)

	-- For a breath it hangs above them …
	scene:pan("behind", { ground + v3(10.6, 2.2, 14.4), ground + v3(-1.4, 12.4, -2), 66 }, { ground + v3(10, 2.2, 13.8), ground + v3(-1.4, 11.6, -2), 66 }, 0.4, STYLE.Quad)
	heavens.hang(16, 0.24, STYLE.Sine)
	Effects.gather(place + up * 14, stage.color, 9, 0.24)
	task.wait(0.27)
	-- … and falls
	judge(stage, ground, heavens)
	task.wait(0.66)

	-- Day breaks, and she stands before it
	FilmKit.down(foes)
	FilmKit.place(stage, CFrame.new(ground + v3(3.2, 0, 9)) * CFrame.Angles(0, math.pi, 0), "dawn")
	scene:pan("behind", { ground + v3(-3.2, 2.5, 18.4), ground + v3(0.9, 5, 4), 54 }, { ground + v3(-2, 2.7, 19.4), ground + v3(0.8, 5.6, 4), 48 }, 1.3, STYLE.Quad)
	FilmKit.dawn(stage, 0.9)
	Audio.play("dawn.light")
	task.wait(0.3)
	heavens.go(0.7)
	for i = 0, 4 do -- it goes back to where it came from
		Effects.burst(place + v3(0, 3 + i * 4, 0.6), "sparkle", stage.color, 7, 1.4)
		task.wait(0.19)
	end
end

---- The same with the films off, right after a cut-in. ready: what she does behind it

Astra.quick = { ready = {} }

function Astra.quick.ready.ultimate(stage) stage.unit.actor:play("rise", true) end

function Astra.quick.ultimate(stage)
	local scene, foes = stage.scene, stage.foes
	local ground = FilmKit.middle(foes)
	local place = ground + BEHIND
	local heavens = heaven(stage, place)
	local stand = CFrame.new(ground + BEFORE)
	FilmKit.place(stage, stand, "rise")
	stage.unit.actor:skip(0.3)
	scene:pan("behind", { stand * v3(5, 2.6, 9), ground + v3(-0.6, 14, 0), 66 }, { stand * v3(4.3, 2.5, 8.6), ground + v3(-0.4, 16, 0), 70 }, 0.6, STYLE.Sine)
	Audio.play("dawn.sky")
	Audio.play("dawn.sword")
	Effects.sigil(place + up * 46, stage.color, 46, 0.7)
	Effects.pillar(place, stage.color, 13, 60, 0.7)
	heavens.hang(13, 0.34, STYLE.Quint)
	FilmKit.brace(foes)
	task.wait(0.36)
	heavens.hang(16, 0.14, STYLE.Sine)
	task.wait(0.15)
	judge(stage, ground, heavens)
	if stage.last then return end
	task.wait(0.6)
	heavens.go(0.3)
	FilmKit.home(stage)
end

return Astra
