-- The engine draws all bodies with bones that are near each other as one thing. When one of them comes from far away, leaves or
-- gets another look, it puts that whole thing together again, and the picture stands still for up to a tenth of a second. That
-- was so at every cut of the camera, and now and then a face stopped moving for good. A body with a Humanoid is a thing of its
-- own, and can go wherever it likes. This Humanoid does nothing else: it doesn't walk, fall, die or show a name. One for the
-- fifteen parts our figures have would make their torso solid, without a word, as soon as they enter the world: in town, the
-- hero whom players see then pushed away the unseen body that they steer. One for six parts leaves them alone.
return function(model)
	local humanoid = model:FindFirstChildOfClass("Humanoid") or Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R6
	humanoid.EvaluateStateMachine, humanoid.RequiresNeck, humanoid.BreakJointsOnDeath = false, false, false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.Parent = model
end
