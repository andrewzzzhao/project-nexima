-- Moves the camera for battles, menus and scenes: cuts, glides and shakes. What it looks at is in focus, and what lies far
-- behind that is a little blurred.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

-- Set shake to about 1 for a strong jolt, kick to 1 to jump a little closer, and dip to 1 when something heavy comes down on the
-- ground: the camera gives way with it. All of them settle on their own. cuts counts how often the camera has jumped to another
-- view. key is how bright the lamp is that goes along with the camera, and warmth its colour.
local WARM = Color3.fromRGB(255, 206, 178)
local CameraRig = { shake = 0, kick = 0, dip = 0, cuts = 0, key = 0, warmth = WARM, WARM = WARM }

local camera = workspace.CurrentCamera
-- The strength of the blur is set in default.project.json. Keep it under 0.22: from there on Roblox blurs much more at once.
local lens = Lighting:WaitForChild("DepthOfField")
local shot, view, fov, focus -- focus is how far away the thing is that the camera looks at
local connection, oldView, oldFov
local heldSince -- while the camera is held still
local followed, start -- a part that the camera goes along with, and where it was at first
local pull = 12 -- how closely it does that
local carried = Vector3.zero -- how far the camera has gone with it
local watchers = {} -- see CameraRig.watch
local leaving = {} -- what is called with the next cut, see CameraRig.atCut

-- A soft warm lamp for whoever the camera looks at from close by: where the sun doesn't reach them, the violet light of the sky
-- alone would make their skin grey. It stands to the left of the camera and a little above it, seen from them (so many degrees), and
-- nearer to them (a share of the way): that gives faces a light and a dark side. From NEAR to FAR it fades away, or the ground before
-- the camera would be lit, too.
local SIDE, RISE, AWAY = 35, 18, 0.75
local NEAR, FAR = 13, 26 -- studs
local WIDE = 14 -- from so many studs on it doesn't sway any further
local lamp = Instance.new("Part")
lamp.Name, lamp.Anchored, lamp.CanCollide, lamp.CanTouch, lamp.CanQuery, lamp.Transparency, lamp.Size = "KeyLamp", true, false, false, false, 1, Vector3.one
local light = Instance.new("SpotLight")
light.Face, light.Angle, light.Range, light.Shadows = Enum.NormalId.Front, 90, 40, false
light.Parent = lamp

local function shine()
	local face = camera.CFrame * CFrame.new(0, 0, -focus)
	lamp.CFrame = face * CFrame.Angles(0, -math.rad(SIDE), 0) * CFrame.Angles(-math.rad(RISE), 0, 0) * CFrame.new(0, 0, focus * AWAY)
	light.Brightness, light.Color = CameraRig.key * math.clamp((FAR - focus) / (FAR - NEAR), 0, 1), CameraRig.warmth
end

-- Sharp from the lens to well behind the subject, so nobody who stands close to it is blurred.
local function sharpen()
	lens.FocusDistance, lens.InFocusRadius = focus, math.max(12, focus * 0.6)
end

local function move(dt)
	local now = os.clock()
	local t = shot.seconds > 0 and math.min(1, (now - shot.began) / shot.seconds) or 1
	t = TweenService:GetValue(t, shot.style, shot.direction)
	view = shot.from:Lerp(shot.to, t)
	fov = shot.fromFov + (shot.toFov - shot.fromFov) * t
	focus = shot.fromFocus + (shot.toFocus - shot.fromFocus) * t
	sharpen()

	CameraRig.shake = math.max(0, CameraRig.shake - dt * 2.8)
	CameraRig.kick *= math.exp(-dt * 9)
	CameraRig.dip *= math.exp(-dt * 11)
	local jitter = Vector3.new(math.noise(now * 26, 0), math.noise(0, now * 26), 0) * CameraRig.shake - Vector3.yAxis * 0.35 * CameraRig.dip
	-- It never stands quite still: it goes slowly around what it looks at, so that near and far things move against each other
	local wide = math.min(focus, WIDE)
	local sway = Vector3.new(math.sin(now * 0.7) * 0.03, math.cos(now * 0.53) * 0.012, 0) * wide
	local aim = CFrame.Angles(-math.atan2(sway.Y, focus), math.atan2(sway.X, focus), 0)
	if followed then carried = carried:Lerp(followed.Position - start, 1 - math.exp(-dt * pull)) end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = view * CFrame.new(jitter + sway) * aim + carried
	camera.FieldOfView = fov * (1 - 0.07 * CameraRig.kick)
end

local function update(dt)
	if not heldSince then move(dt) end
	shine()
	for call in watchers do call() end
end

-- Calls something in every frame right after the camera has moved, for labels that hang on things in the world: any earlier,
-- and they would be in the wrong place for one frame after each cut. Returns a function that ends it.
function CameraRig.watch(call)
	watchers[call] = true
	return function() watchers[call] = nil end
end

-- Calls something once, as soon as the camera cuts to its next view: whoever called for the cut finds it done already.
function CameraRig.atCut(call) table.insert(leaving, call) end

-- What the camera has to look at from a place, so that something else (a point) is in a certain spot of the picture. x and y are shares
-- of its width and height, from the upper left corner.
function CameraRig.aim(from, point, toFov, x, y)
	local size, high, way = camera.ViewportSize, math.tan(math.rad(toFov) / 2), (point - from).Unit
	local spot = Vector3.new((2 * x - 1) * high * size.X / size.Y, (1 - 2 * y) * high, -1).Unit -- where it is seen from the camera
	local up = math.atan2(-spot.Z, spot.Y) - math.acos(way.Y / math.sqrt(spot.Y ^ 2 + spot.Z ^ 2))
	local turn = math.atan2(way.X, way.Z) - math.atan2(spot.X, spot.Y * math.sin(up) + spot.Z * math.cos(up))
	return from + CFrame.Angles(0, turn, 0) * CFrame.Angles(up, 0, 0) * Vector3.new(0, 0, -(point - from).Magnitude)
end

-- Points the camera from one place at another. It glides there over some seconds, or jumps if seconds is left out.
function CameraRig.look(from, at, toFov, seconds, style, direction)
	local goal, toFocus = CFrame.lookAt(from, at), (at - from).Magnitude
	if followed then -- a glide begins where it has followed the part to
		view += carried
		followed, carried = nil, Vector3.zero
	end
	shot = {
		from = seconds and view or goal, to = goal,
		fromFov = seconds and fov or toFov, toFov = toFov,
		fromFocus = seconds and focus or toFocus, toFocus = toFocus,
		began = os.clock(), seconds = seconds or 0,
		style = style or Enum.EasingStyle.Quint, direction = direction or Enum.EasingDirection.Out,
	}
	if not seconds then
		CameraRig.cuts += 1
		view, fov, focus = goal, toFov, toFocus
		if connection then -- a cut counts at once, even late in a frame
			camera.CFrame, camera.FieldOfView = goal, toFov
			sharpen()
		end
		local calls = leaving
		leaving = {}
		for _, call in calls do task.spawn(call) end
	end
end

-- A cut to one view that then drifts to another. from and to are { from, at, fov }.
function CameraRig.pan(from, to, seconds, style, direction)
	CameraRig.look(from[1], from[2], from[3])
	CameraRig.look(to[1], to[2], to[3], seconds, style or Enum.EasingStyle.Sine, direction)
end

-- Comes nearer to what it looks at, by a share of the way, over some seconds.
function CameraRig.push(share, seconds)
	local from = view.Position + carried
	local at = from + view.LookVector * focus
	CameraRig.look(from:Lerp(at, share), at, fov, seconds, Enum.EasingStyle.Quad)
end

-- From now on the camera goes along with a part, a little behind it, until it looks at something else. close: how closely, 12
-- if left out. With 60 it is always as far away as at first.
function CameraRig.follow(part, close) followed, start, pull = part, part.Position, close or 12 end

-- Stays where it is if it has gone along with a part of this model, because that is about to be taken away.
function CameraRig.leave(model)
	if followed and followed:IsDescendantOf(model) then pull = 0 end
end

-- Skips the rest of a glide.
function CameraRig.cut() shot.seconds = 0 end

-- Holds the camera still, tilted by some degrees and with zoom times its view (below 1 is closer). It can also be held
-- somewhere else: { from, at, fov }. Call it with nothing to let go: the glide goes on where it stopped.
function CameraRig.hold(degrees, zoom, place)
	if not connection then return end
	if degrees then
		heldSince = heldSince or os.clock()
		local base = place and CFrame.lookAt(place[1], place[2]) or view
		camera.CFrame, camera.FieldOfView = base * CFrame.Angles(0, 0, math.rad(degrees)), (place and place[3] or fov) * zoom
	elseif heldSince then
		shot.began += os.clock() - heldSince
		heldSince = nil
		camera.CFrame, camera.FieldOfView = view, fov
	end
end

-- Takes the camera away from the player. Call look or pan right after.
function CameraRig.take()
	if connection then return end
	view, fov, focus = camera.CFrame, camera.FieldOfView, 60
	oldView, oldFov = view, fov
	shot = { from = view, to = view, fromFov = fov, toFov = fov, fromFocus = focus, toFocus = focus, began = 0, seconds = 0, style = Enum.EasingStyle.Linear, direction = Enum.EasingDirection.Out }
	CameraRig.shake, CameraRig.kick, CameraRig.dip, CameraRig.key, CameraRig.warmth = 0, 0, 0, 0, WARM
	lamp.Parent = camera
	sharpen()
	lens.Enabled = true
	connection = RunService.PreRender:Connect(update)
end

-- Gives the camera back to the player, looking the way it did before.
function CameraRig.release()
	if not connection then return end
	connection:Disconnect()
	connection, heldSince = nil, nil
	lamp.Parent = nil
	lens.Enabled = false
	camera.CFrame, camera.FieldOfView = oldView, oldFov
	camera.CameraType = Enum.CameraType.Custom
	-- The player may have a new body by now, because the leader was changed in the team menu. Roblox only turns the camera to
	-- it if nobody has taken the camera. Otherwise it would stay with the old one, which is gone.
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then camera.CameraSubject = humanoid end
end

return CameraRig
