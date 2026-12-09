--!nonstrict
-- Procedural animation. Client-side so all fighters stay smooth at 60 fps.

local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local Animator = {}

local tracks = {}
local fighters: Folder

local function clamp01(v: number): number
	return math.clamp(v, 0, 1)
end

local function setup(model: Model)
	local torso = model:FindFirstChild("Torso")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not torso or not root then
		return nil
	end
	local track = {
		model = model,
		root = root,
		phase = math.random() * 6,
		joints = {
			root = model:FindFirstChild("RootJoint", true),
			neck = model:FindFirstChild("Neck", true),
			rs = model:FindFirstChild("Right Shoulder", true),
			ls = model:FindFirstChild("Left Shoulder", true),
			rh = model:FindFirstChild("Right Hip", true),
			lh = model:FindFirstChild("Left Hip", true),
		},
	}
	tracks[model] = track
	return track
end

-- Attack curve helpers. Everything stays in the wind-up, active, follow-through order.
local function swingArm(p: number, style: string): number
	if style == "cleave" then
		if p < 0.5 then
			return -2.9 * (p / 0.5)
		end
		return -2.9 + 4.4 * ((p - 0.5) / 0.5)
	elseif style == "stab" then
		if p < 0.28 then
			return -1.55 * (p / 0.28)
		end
		return -1.55 + 0.9 * ((p - 0.28) / 0.72)
	elseif style == "throw" then
		if p < 0.22 then
			return -1.7 * (p / 0.22)
		end
		return -1.7 + 1.2 * ((p - 0.22) / 0.78)
	elseif style == "kick" then
		return 0
	end
	if p < 0.36 then
		return -2.35 * (p / 0.36)
	end
	return -2.35 + 3.85 * ((p - 0.36) / 0.64)
end

local function animate(track, dt)
	local model = track.model
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	local t = Workspace:GetServerTimeNow()
	local velocity = track.root.AssemblyLinearVelocity
	local moving = humanoid.MoveDirection.Magnitude > 0.1 or Vector3.new(velocity.X, 0, velocity.Z).Magnitude > 2.4
	track.phase += dt * (moving and 9.5 or 2.2)

	local action = model:GetAttribute("ActionKind") or ""
	local actionAt = model:GetAttribute("ActionAt") or 0
	local actionDuration = model:GetAttribute("ActionDuration") or 0
	local style = model:GetAttribute("ActionStyle") or "slash"
	local stunUntil = model:GetAttribute("StunUntil") or 0
	local p = 2
	if actionDuration > 0 then
		p = clamp01((t - actionAt) / actionDuration)
	end
	local stunned = t < stunUntil

	local phase = track.phase
	local walk = math.sin(phase) * (moving and 0.85 or 0.035)
	local bob = moving and math.abs(math.sin(phase * 2)) * 0.09 or math.sin(phase * 0.7) * 0.02

	local targets = {
		root = CFrame.new(0, bob, 0),
		neck = CFrame.Angles(0, math.sin(phase * 0.5) * 0.05, 0),
		rs = CFrame.Angles(walk, 0, 0.04),
		ls = CFrame.Angles(-walk, 0, -0.04),
		rh = CFrame.Angles(-walk * 0.95, 0, 0),
		lh = CFrame.Angles(walk * 0.95, 0, 0),
	}

	if stunned then
		targets.root = CFrame.new(0, -0.12, 0.2) * CFrame.Angles(0.3, 0, 0)
		targets.neck = CFrame.Angles(0.28, 0, 0)
		targets.rs = CFrame.Angles(0.5, 0, 0.2)
		targets.ls = CFrame.Angles(0.5, 0, -0.2)
		targets.rh = CFrame.Angles(-0.2, 0, 0)
		targets.lh = CFrame.Angles(0.25, 0, 0)
	elseif action == "dash" and p < 1 then
		targets.root = CFrame.Angles(-0.42, 0, 0)
		targets.rs = CFrame.Angles(0.95, 0, 0.25)
		targets.ls = CFrame.Angles(0.95, 0, -0.25)
		targets.rh = CFrame.Angles(-0.8, 0, 0)
		targets.lh = CFrame.Angles(0.55, 0, 0)
	elseif action == "execute" and p < 1 then
		local thrust = math.sin(math.clamp(p / 0.45, 0, 1) * math.pi * 0.5)
		targets.root = CFrame.new(0, -0.08, -0.35 * thrust) * CFrame.Angles(0.12, 0, 0)
		targets.rs = CFrame.Angles(-1.5 * thrust, 0, -0.15)
		targets.ls = CFrame.Angles(-1.1 * thrust, 0, 0.25)
		targets.rh = CFrame.Angles(-0.55 * thrust, 0, 0)
		targets.lh = CFrame.Angles(0.4 * thrust, 0, 0)
		targets.neck = CFrame.Angles(0.2, 0, 0)
	elseif action == "heavy" and p < 1 then
		local arm = swingArm(p, style) * 1.5
		targets.rs = CFrame.Angles(arm, 0, -0.28)
		targets.ls = CFrame.Angles(-0.55 * math.sin(p * math.pi), 0, -0.35)
		local twist = math.sin(p * math.pi) * 0.85
		targets.root = CFrame.new(0, -0.05, -0.18 * math.sin(p * math.pi)) * CFrame.Angles(0.08 * math.sin(p * math.pi), twist, 0)
		targets.rh = CFrame.Angles(-0.4, 0, 0)
		targets.lh = CFrame.Angles(0.35, 0, 0)
		targets.neck = CFrame.Angles(-0.12, -0.25 * math.sin(p * math.pi), 0)
	elseif (action == "attack" or action == "tech" or action == "ult") and p < 1 then
		local power = action == "ult" and 1.28 or (action == "tech" and 1.12 or 1)
		if style == "kick" then
			local hip
			if p < 0.3 then
				hip = -1.15 * (p / 0.3)
			else
				hip = -1.15 + 2.55 * ((p - 0.3) / 0.7)
			end
			targets.rh = CFrame.Angles(hip * power, 0, 0)
			targets.lh = CFrame.Angles(-0.3, 0, 0)
			targets.root = CFrame.Angles(0.16 * math.sin(p * math.pi), 0, 0)
			targets.rs = CFrame.Angles(0.9, 0, 0.5)
			targets.ls = CFrame.Angles(-0.6, 0, -0.45)
			targets.neck = CFrame.Angles(-0.1, 0, 0)
		elseif style == "cross" then
			targets.rs = CFrame.Angles(-1.35, 0, -0.45) * CFrame.Angles(0, 0, 0)
			targets.ls = CFrame.Angles(-1.35, 0, 0.45)
			targets.root = CFrame.Angles(-0.12 * math.sin(p * math.pi), 0.5 * math.sin(p * math.pi), 0)
		else
			local arm = swingArm(p, style) * power
			targets.rs = CFrame.Angles(arm, 0, -0.15)
			targets.neck = CFrame.Angles(0, -0.2 * math.sin(p * math.pi), 0)
			local twist = math.sin(p * math.pi) * (style == "cleave" and 0.7 or 0.45)
			targets.root = CFrame.new(0, 0, 0) * CFrame.Angles(0, twist, 0) * CFrame.Angles(0.05 * math.sin(p * math.pi), 0, 0)
			if style == "throw" then
				targets.ls = CFrame.Angles(-1.2 * math.sin(p * math.pi), 0, -0.3)
			elseif style == "stab" then
				targets.ls = CFrame.Angles(-0.9 * math.sin(p * math.pi), 0, -0.55)
			else
				targets.ls = CFrame.Angles(-0.35 * math.sin(p * math.pi), 0, -0.2)
			end
			if style == "cleave" then
				targets.rh = CFrame.Angles(-0.2, 0, 0)
				targets.lh = CFrame.Angles(0.2, 0, 0)
			end
		end
	end

	local smooth = math.clamp(dt * 15, 0, 1)
	for key, joint in track.joints do
		if joint and joint:IsA("Motor6D") then
			local target = targets[key] or CFrame.new()
			joint.Transform = joint.Transform:Lerp(target, smooth)
		end
	end
end

function Animator.start()
	fighters = Workspace:WaitForChild("Fighters")
	fighters.ChildRemoved:Connect(function(model)
		tracks[model] = nil
	end)

	RunService.RenderStepped:Connect(function(dt)
		for _, model in fighters:GetChildren() do
			if model:IsA("Model") then
				local track = tracks[model] or setup(model)
				if track then
					animate(track, math.min(dt, 0.05))
				end
			end
		end
	end)
end

return Animator
