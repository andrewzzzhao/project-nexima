-- Shows the way to the shades: the open menu closes, lights run there from where the player stands, one after another, through the
-- star gate, and a column of light stands over the place for a while.
local Players = game:GetService("Players")

local Audio = require(script.Parent.Audio)
local Comet = require(script.Parent.Comet)
local Effects = require(script.Parent.Effects)
local Menus = require(script.Parent.Menus)
local UIKit = require(script.Parent.UIKit)
local Walker = require(script.Parent.Walker)

local SPEED = 130 -- studs a second
local TIMES, GAP = 3, 0.4 -- how often they run there, and how many seconds lie between
local HIGH = 2.4 -- studs above the ground
local BRIDGE = Vector3.new(0, 5, 0) -- from so high the ground is looked for: the bridge behind the gate is six studs high

-- One light runs over some places.
local function run(places)
	local light = Comet(places[1], 1.3, UIKit.GOLD, 8)
	for i = 2, #places do
		local from, way = places[i - 1], places[i] - places[i - 1]
		Effects.animate(way.Magnitude / SPEED, function(t)
			local place = from + way * t
			light.CFrame = CFrame.new(place.X, (Walker.groundAt(place + BRIDGE) or place.Y) + HIGH, place.Z)
		end)
	end
	Effects.burst(light.Position, "sparkle", UIKit.GOLD, 12, 1.2)
	light:Destroy()
end

return function()
	local map = workspace:FindFirstChild("Map")
	if not map then return end
	Menus.leave()
	while Menus.isOpen() do Menus.changed:Wait() end
	task.wait(0.6) -- until the stripes are gone
	local character = Players.LocalPlayer.Character
	if not character or Menus.isOpen() then return end
	local gate, goal = map.City.StarGate:GetPivot().Position, map.EncounterSpot.Position
	gate = Vector3.new(gate.X, goal.Y, gate.Z) -- the pivot of the gate lies deep in the ground
	Audio.play("chimes", 1.1, 0.7)
	Effects.pillar(goal, UIKit.GOLD, 7, 46, 8, 0.3)
	for _ = 1, TIMES do
		run({ character:GetPivot().Position, gate, goal })
		task.wait(GAP)
	end
end
