--!nonstrict
-- Target selection and hit geometry shared by server combat and the client HUD.

local Workspace = game:GetService("Workspace")

local TargetUtil = {}

function TargetUtil.folder(): Folder
	local folder = Workspace:FindFirstChild("Fighters")
	if folder then
		return folder
	end
	return Workspace
end

function TargetUtil.root(model: Model): BasePart?
	if not model or not model.Parent then
		return nil
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

function TargetUtil.isAlive(model: Model?): boolean
	if not model or not model.Parent then
		return false
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false
	end
	return model:GetAttribute("Alive") ~= false
end

function TargetUtil.eye(model: Model): Vector3?
	local root = TargetUtil.root(model)
	if not root then
		return nil
	end
	return root.Position + Vector3.new(0, 1.8, 0)
end

local function rayParams(ignore: { Instance }): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.IgnoreWater = true
	return params
end

-- Checks line of sight and range from one fighter to another.
function TargetUtil.canSee(fromModel: Model, toModel: Model, maxRange: number): boolean
	local root = TargetUtil.root(fromModel)
	local eyeTo = TargetUtil.eye(toModel)
	if not root or not eyeTo then
		return false
	end
	local eyeFrom = root.Position + Vector3.new(0, 1.8, 0)
	if (eyeTo - eyeFrom).Magnitude > maxRange then
		return false
	end
	local params = rayParams({ TargetUtil.folder(), Workspace:FindFirstChild("FX") })
	local hit = Workspace:Raycast(eyeFrom, eyeTo - eyeFrom, params)
	if hit == nil then
		return true
	end
	return hit.Instance:IsDescendantOf(toModel)
end

-- Nearest living, visible enemy. Self is always ignored.
function TargetUtil.findTarget(model: Model, maxRange: number): Model?
	local root = TargetUtil.root(model)
	if not root then
		return nil
	end
	local best: Model? = nil
	local bestDist = math.huge
	for _, other in TargetUtil.folder():GetChildren() do
		if other:IsA("Model") and other ~= model and TargetUtil.isAlive(other) then
			local otherRoot = TargetUtil.root(other)
			if otherRoot then
				local dist = (otherRoot.Position - root.Position).Magnitude
				if dist < bestDist and dist <= maxRange and TargetUtil.canSee(model, other, maxRange) then
					best = other
					bestDist = dist
				end
			end
		end
	end
	return best
end

function TargetUtil.alliesOfEnemy(model: Model): { Model }
	local out = {}
	for _, other in TargetUtil.folder():GetChildren() do
		if other:IsA("Model") and other ~= model and TargetUtil.isAlive(other) then
			table.insert(out, other)
		end
	end
	return out
end

-- True when a point is inside a flat cone from origin along look.
function TargetUtil.inArc(origin: Vector3, look: Vector3, point: Vector3, reach: number, arc: number): boolean
	local delta = point - origin
	if math.abs(delta.Y) > 6 then
		return false
	end
	local flat = Vector3.new(delta.X, 0, delta.Z)
	local dist = flat.Magnitude
	if dist > reach then
		return false
	end
	if arc >= math.pi * 2 - 0.01 or dist < 1.2 then
		return true
	end
	local dir = Vector3.new(look.X, 0, look.Z)
	if dir.Magnitude < 0.01 then
		return true
	end
	return dir.Unit:Dot(flat.Unit) >= math.cos(arc * 0.5)
end

-- Turns every fighter toward a point on the flat plane.
function TargetUtil.facePoint(model: Model, point: Vector3)
	local root = TargetUtil.root(model)
	if not root then
		return
	end
	local flat = Vector3.new(point.X, root.Position.Y, point.Z)
	if (flat - root.Position).Magnitude < 0.05 then
		return
	end
	root.CFrame = CFrame.lookAt(root.Position, flat)
end

function TargetUtil.buildColor(model: Model): Color3
	local buildId = model:GetAttribute("BuildId")
	if typeof(buildId) == "string" then
		local builds = require(script.Parent.Builds)
		return builds.get(buildId).color
	end
	return Color3.fromRGB(232, 201, 138)
end

return TargetUtil
