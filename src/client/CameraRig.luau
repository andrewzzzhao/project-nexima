-- Moves the camera for battles, menus and scenes: cuts, glides and shakes.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local CameraRig = { shake = 0 } -- set shake to about 1 for a strong jolt; it settles on its own

local camera = workspace.CurrentCamera
local shot, view, fov
local connection, oldView, oldFov

local function update(dt)
	local now = os.clock()
	local t = shot.seconds > 0 and math.min(1, (now - shot.began) / shot.seconds) or 1
	t = TweenService:GetValue(t, shot.style, shot.direction)
	view = shot.from:Lerp(shot.to, t)
	fov = shot.fromFov + (shot.toFov - shot.fromFov) * t

	CameraRig.shake = math.max(0, CameraRig.shake - dt * 2.8)
	local jitter = Vector3.new(math.noise(now * 26, 0), math.noise(0, now * 26), 0) * CameraRig.shake
	local sway = Vector3.new(math.sin(now * 0.5) * 0.1, math.cos(now * 0.4) * 0.07, 0)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = view * CFrame.new(jitter + sway)
	camera.FieldOfView = fov
end

-- Points the camera from one place at another. It glides there over some seconds, or jumps if seconds is left out.
function CameraRig.look(from, at, toFov, seconds, style, direction)
	local goal = CFrame.lookAt(from, at)
	shot = {
		from = seconds and view or goal, to = goal,
		fromFov = seconds and fov or toFov, toFov = toFov,
		began = os.clock(), seconds = seconds or 0,
		style = style or Enum.EasingStyle.Quint, direction = direction or Enum.EasingDirection.Out,
	}
	if not seconds then
		view, fov = goal, toFov
		if connection then camera.CFrame, camera.FieldOfView = goal, toFov end -- a cut counts at once, even late in a frame
	end
end

-- A cut to one view that then drifts to another. from and to are { from, at, fov }.
function CameraRig.pan(from, to, seconds, style, direction)
	CameraRig.look(from[1], from[2], from[3])
	CameraRig.look(to[1], to[2], to[3], seconds, style or Enum.EasingStyle.Sine, direction)
end

-- Skips the rest of a glide.
function CameraRig.cut() shot.seconds = 0 end

-- Takes the camera away from the player. Call look or pan right after.
function CameraRig.take()
	if connection then return end
	view, fov = camera.CFrame, camera.FieldOfView
	oldView, oldFov = view, fov
	shot = { from = view, to = view, fromFov = fov, toFov = fov, began = 0, seconds = 0, style = Enum.EasingStyle.Linear, direction = Enum.EasingDirection.Out }
	CameraRig.shake = 0
	connection = RunService.PreRender:Connect(update)
end

-- Gives the camera back to the player, looking the way it did before.
function CameraRig.release()
	if not connection then return end
	connection:Disconnect()
	connection = nil
	camera.CFrame, camera.FieldOfView = oldView, oldFov
	camera.CameraType = Enum.CameraType.Custom
end

return CameraRig
