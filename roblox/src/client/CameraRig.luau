--!nonstrict
-- Match camera: locked isometric angle that follows the local fighter.

local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

local VfxPreview = require(script.Parent.Vfx.Preview)

local CameraRig = {}

local camera = Workspace.CurrentCamera
local character: Model? = nil
local spectateModel: Model? = nil
local shakeAmount = 0
local zoom = 1
local reducedMotion = false
local offset = Vector3.new(0, 23, 27)

local function currentRoot(): BasePart?
	if character and character.Parent then
		local root = character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			return root
		end
	end
	return nil
end

function CameraRig.shake(power: number)
	if reducedMotion then
		return
	end
	shakeAmount = math.min(2.2, shakeAmount + power)
end

function CameraRig.follow(model: Model)
	character = model
	spectateModel = nil
	zoom = 1
end

-- Death camera: watch another fighter until the next spawn.
function CameraRig.setSpectate(model: Model?)
	if model and model.Parent then
		spectateModel = model
	else
		spectateModel = nil
	end
end

function CameraRig.clearSpectate()
	spectateModel = nil
end

function CameraRig.init()
	camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 62

	pcall(function()
		local guiService = game:GetService("GuiService")
		reducedMotion = guiService.ReducedMotionEnabled
		guiService.ReducedMotionEnabledChanged:Connect(function()
			reducedMotion = guiService.ReducedMotionEnabled
		end)
	end)

	UserInputService.InputChanged:Connect(function(input, processed)
		if processed or VfxPreview.isOpen() then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			zoom = math.clamp(zoom - input.Position.Z * 0.08, 0.7, 1.45)
		end
	end)

	local lastPos = camera.CFrame.Position
	RunService.RenderStepped:Connect(function(dt)
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			camera.CameraType = Enum.CameraType.Scriptable
		end
		local root = currentRoot()
		local watched = spectateModel
		if watched and watched.Parent then
			local watchRoot = watched:FindFirstChild("HumanoidRootPart")
			if watchRoot and watchRoot:IsA("BasePart") then
				root = watchRoot
			end
		end
		local targetPos
		if root then
			targetPos = root.Position + Vector3.new(0, 2, 0)
		else
			targetPos = Vector3.new(0, 4, 0)
		end
		local desired = targetPos + offset * zoom
		local smooth = math.clamp(dt * 6.5, 0, 1)
		lastPos = lastPos:Lerp(desired, smooth)

		local shakeOffset = Vector3.zero
		if shakeAmount > 0.005 then
			shakeOffset = Vector3.new(
				(math.random() - 0.5) * shakeAmount,
				(math.random() - 0.5) * shakeAmount,
				(math.random() - 0.5) * shakeAmount
			)
			shakeAmount = math.max(0, shakeAmount - dt * 7)
		end

		-- Respect reduced motion: no shake, no sudden zoom.
		local focus = targetPos
		camera.CFrame = CFrame.lookAt(lastPos + shakeOffset, focus)
	end)
end

return CameraRig
