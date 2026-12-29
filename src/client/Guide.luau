-- Shows the way to a place on the island: the open menu closes, lights run there from where the player stands, one after another, and
-- a column of light stands over the place for a while.
local Players = game:GetService("Players")

local Audio = require(script.Parent.Audio)
local Effects = require(script.Parent.Effects)
local Menus = require(script.Parent.Menus)
local UIKit = require(script.Parent.UIKit)

local STEP = 5 -- studs from one light to the next
local TIMES, GAP = 3, 1.6 -- how often they run there, and how many seconds lie between
local HIGH = 1.6 -- studs above the ground

return function(spot)
	Menus.leave()
	while Menus.isOpen() do Menus.changed:Wait() end
	task.wait(0.6) -- until the stripes are gone
	local character = Players.LocalPlayer.Character
	if not character or Menus.isOpen() then return end
	Audio.play("chimes", 1.1, 0.7)
	Effects.pillar(spot.Position, UIKit.GOLD, 7, 46, TIMES * GAP + 1, 0.3)
	for _ = 1, TIMES do
		local from = character:GetPivot().Position
		local way = spot.Position - from
		for i = 1, way.Magnitude // STEP do
			local place = from + way.Unit * i * STEP
			local ground = workspace:Raycast(place + Vector3.yAxis * 12, Vector3.yAxis * -40)
			Effects.burst((ground and ground.Position or place) + Vector3.yAxis * HIGH, "sparkle", UIKit.GOLD, 4, 0.7)
			task.wait(GAP / 2 / (way.Magnitude / STEP))
		end
		task.wait(GAP / 2)
	end
end
