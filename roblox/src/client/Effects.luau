--!nonstrict
-- Client visual effects. Geometry is procedural. Published sprites override built-in textures.

local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Builds = require(Shared.Builds)
local Tuning = require(Shared.VfxTuning)
local TextureAssets = require(Shared.TextureAssets)
local FeedbackBudget = require(script.Parent.Vfx.FeedbackBudget)
local Runtime = require(script.Parent.Vfx.Runtime)
local Styles = require(script.Parent.Vfx.Styles)
local Telegraphs = require(script.Parent.Vfx.Telegraphs)

local Effects = {}

local fxFolder: Folder
local hooks = {
	shake = function(_power: number) end,
	flash = function(_power: number, _color: Color3?) end,
	storm = function(_active: boolean) end,
	hit = function(_heavy: boolean) end,
}
local localCharacter: any = nil
local profile = nil
local soundVolume = 1
local showNumbers = true
local flashScale = 1
local reducedMotion = false
local tier = Tuning.tier(nil)
local runtime
local styles
local warnings
local budget = FeedbackBudget.new()

local function flash(power, color)
	if flashScale > 0 and not reducedMotion and budget:once("flash", 0.075, os.clock()) then
		hooks.flash(power * flashScale, color)
	end
end

local function shake(power)
	if not reducedMotion then
		hooks.shake(power)
	end
end

local SPARK = TextureAssets.sprite("combat_spark", "rbxasset://textures/particles/sparkles_main.dds")
local SMOKE = TextureAssets.sprite("vent_smoke", "rbxasset://textures/particles/smoke_main.dds")

local SOUNDS = {
	swing = "rbxasset://sounds/swordslash.wav",
	hit = "rbxasset://sounds/swordslash.wav",
	parry = "rbxasset://sounds/electronicpingshort.wav",
	dash = "rbxasset://sounds/electronicpingshort.wav",
	ult = "rbxasset://sounds/unsheath.wav",
	death = "rbxasset://sounds/uuhhh.mp3",
	explosion = "rbxasset://sounds/bass.wav",
	tech = "rbxasset://sounds/unsheath.wav",
	stagger = "rbxasset://sounds/electronicpingshort.wav",
	execute = "rbxasset://sounds/unsheath.wav",
	pickup = "rbxasset://sounds/electronicpingshort.wav",
	heavy = "rbxasset://sounds/swordslash.wav",
}

local function part(name: string, size: Vector3, cframe: CFrame, color: Color3, transparency: number?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = Enum.Material.Neon
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	p.Transparency = transparency or 0.2
	p.Parent = fxFolder
	return p
end

local function burst(position: Vector3, color: Color3, count: number, speed: number, size: number, texture: string?)
	if not budget:take("particles", os.clock()) then
		return
	end
	count = math.max(1, math.floor(count * tier.particleScale))
	local anchor = part("Burst", Vector3.new(0.2, 0.2, 0.2), CFrame.new(position), color, 1)
	anchor.CanQuery = false
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = texture or SPARK
	emitter.Color = ColorSequence.new(color, color:Lerp(Color3.new(1, 1, 1), 0.5))
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size),
		NumberSequenceKeypoint.new(0.5, size * 0.7),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Lifetime = NumberRange.new(0.25, 0.55)
	emitter.Speed = NumberRange.new(speed * 0.5, speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rate = 0
	emitter.LightEmission = 0.8
	emitter.LightInfluence = 0
	emitter.Parent = anchor
	emitter:Emit(count)
	Debris:AddItem(anchor, 1.2)
end

local function smoke(position: Vector3, color: Color3, size: number, count: number)
	if not budget:take("particles", os.clock()) then
		return
	end
	count = math.max(1, math.floor(count * tier.particleScale))
	local anchor = part("Smoke", Vector3.new(0.2, 0.2, 0.2), CFrame.new(position), color, 1)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = SMOKE
	emitter.Color = ColorSequence.new(color)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size),
		NumberSequenceKeypoint.new(1, size * 2.6),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Lifetime = NumberRange.new(0.7, 1.3)
	emitter.Speed = NumberRange.new(2, 5)
	emitter.Rate = 0
	emitter.Parent = anchor
	emitter:Emit(count)
	Debris:AddItem(anchor, 1.6)
end

local function ring(position: Vector3, radius: number, color: Color3, duration: number?)
	local disc = part("Ring", Vector3.new(0.16, radius * 2, radius * 2), CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90)), color, 0.15)
	disc.Shape = Enum.PartType.Cylinder
	local tween = TweenService:Create(disc, TweenInfo.new(duration or 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.1, radius * 4.4, radius * 4.4),
		Transparency = 1,
	})
	tween:Play()
	Debris:AddItem(disc, (duration or 0.4) + 0.2)
end

local function floatText(position: Vector3, text: string, color: Color3, size: number?)
	if not budget:take("text", os.clock()) then
		return
	end
	local anchor = part("FloatAnchor", Vector3.new(0.2, 0.2, 0.2), CFrame.new(position), color, 1)
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(120, 34)
	billboard.StudsOffset = Vector3.new(0, 2.6, 0)
	billboard.AlwaysOnTop = true
	billboard.LightInfluence = 0
	billboard.Adornee = anchor
	billboard.Parent = anchor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.Text = text
	label.TextSize = size or 20
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.25
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.Parent = billboard
	TweenService:Create(anchor, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = anchor.CFrame + Vector3.new(0, 4.2, 0),
	}):Play()
	TweenService:Create(label, TweenInfo.new(0.8), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(anchor, 0.95)
end

local function damageNumber(position: Vector3, amount: number, color: Color3, heavy: boolean?)
	if not budget:take("text", os.clock()) then
		return
	end
	local anchor = part("DamageAnchor", Vector3.new(0.2, 0.2, 0.2), CFrame.new(position), color, 1)
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(heavy and 92 or 70, 38)
	billboard.StudsOffset = Vector3.new(0, 2.4, 0)
	billboard.AlwaysOnTop = true
	billboard.LightInfluence = 0
	billboard.Adornee = anchor
	billboard.Parent = anchor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.Text = "-" .. tostring(amount)
	label.TextSize = heavy and 30 or 22
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.2
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.Parent = billboard
	TweenService:Create(anchor, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = anchor.CFrame + Vector3.new(0, 4.5, 0),
	}):Play()
	TweenService:Create(label, TweenInfo.new(0.7), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(anchor, 0.85)
end

local function sound(id: string, position: Vector3?, pitch: number?)
	local asset = SOUNDS[id]
	if not asset or soundVolume <= 0 or not budget:take("audio", os.clock()) then
		return
	end
	local holder = Instance.new("Part")
	holder.Name = "SoundHolder"
	holder.Size = Vector3.new(0.2, 0.2, 0.2)
	holder.Transparency = 1
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CFrame = CFrame.new(position or Vector3.new(0, 3, 0))
	holder.Parent = fxFolder
	local s = Instance.new("Sound")
	s.SoundId = asset
	s.Volume = (id == "hit" and 0.55 or 0.6) * soundVolume
	s.PlaybackSpeed = pitch or (id == "hit" and 1.15 or 1)
	s.RollOffMaxDistance = 90
	s.RollOffMode = Enum.RollOffMode.Inverse
	s.Parent = holder
	s:Play()
	Debris:AddItem(holder, 3)
end

function Effects.init(remote: RemoteEvent, effectHooks: { [string]: any }?)
	if effectHooks then
		hooks.shake = effectHooks.shake or hooks.shake
		hooks.flash = effectHooks.flash or hooks.flash
		hooks.storm = effectHooks.storm or hooks.storm
		hooks.hit = effectHooks.hit or hooks.hit
	end
	local folder = Workspace:FindFirstChild("FX")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "FX"
		folder.Parent = Workspace
	end
	fxFolder = folder
	pcall(function()
		reducedMotion = GuiService.ReducedMotionEnabled
		GuiService.ReducedMotionEnabledChanged:Connect(function()
			reducedMotion = GuiService.ReducedMotionEnabled
		end)
	end)
	runtime = Runtime.new(folder)
	styles = Styles.new(runtime, Telegraphs.projectArena)
	warnings = Telegraphs.new(runtime, function()
		return localCharacter
	end, Telegraphs.projectArena)
	local reported = {}
	remote.OnClientEvent:Connect(function(kind, data)
		local ok, reason = pcall(Effects.play, kind, data)
		if not ok and RunService:IsStudio() and not reported[kind] then
			reported[kind] = true
			warn("STEEL ARENA VFX", kind, reason)
		end
	end)
end

function Effects.setLocalCharacter(model: Model?)
	localCharacter = model
	if model then
		Effects.attachTrail(model)
	end
end

function Effects.setProfile(newProfile)
	if typeof(newProfile) ~= "table" then
		return
	end
	profile = newProfile
	if localCharacter and localCharacter.Parent then
		for _, part in localCharacter:GetDescendants() do
			if part:IsA("Trail") and part.Name == "SteelBladeTrail" then
				part:Destroy()
			end
		end
		localCharacter:SetAttribute("TrailAttached", false)
		Effects.attachTrail(localCharacter)
	end
end

-- Preferences: sound level and floating damage numbers.
function Effects.setOptions(options)
	if typeof(options) ~= "table" then
		return
	end
	if typeof(options.volume) == "number" then
		soundVolume = math.clamp(options.volume, 0, 1)
	end
	if typeof(options.hitNumbers) == "boolean" then
		showNumbers = options.hitNumbers
	end
	if typeof(options.flash) == "number" then
		flashScale = math.clamp(options.flash, Tuning.FlashMin, Tuning.FlashMax)
	end
	if typeof(options.vfxQuality) == "number" then
		tier = Tuning.tier(options.vfxQuality)
		if runtime then
			runtime:setQuality(options.vfxQuality)
		end
	end
end

function Effects.clearWarnings()
	if runtime then
		runtime:clearWarnings()
	end
end

local function focusPoint()
	local root = localCharacter and localCharacter:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position
	end
	local camera = Workspace.CurrentCamera
	return camera and camera.CFrame.Position or Vector3.zero
end

local function distanceToEffect(point, pos, endpoint)
	local offset = if typeof(endpoint) == "Vector3" then endpoint - pos else Vector3.zero
	local squared = offset:Dot(offset)
	if squared > 0.01 then
		local fraction = math.clamp((point - pos):Dot(offset) / squared, 0, 1)
		return (point - pos - offset * fraction).Magnitude
	end
	return (point - pos).Magnitude
end

function Effects.play(kind: string, data)
	if type(kind) ~= "string" or not runtime then
		return
	end
	data = if typeof(data) == "table" then data else {}
	local color = typeof(data.color) == "Color3" and data.color or Color3.fromRGB(232, 201, 138)
	local pos = if typeof(data.pos) == "Vector3" then data.pos elseif typeof(data.from) == "Vector3" then data.from else Vector3.zero
	local activeLocal = localCharacter ~= nil and (data.model == localCharacter or data.attacker == localCharacter or data.victim == localCharacter)
	local near = distanceToEffect(focusPoint(), pos, data.to)
	if kind == "telegraph" then
		if activeLocal or near <= Tuning.WarningDistance then
			warnings:show(data)
		end
		return
	end
	if kind == "ui" and not activeLocal then
		return
	end
	if not activeLocal and near > tier.distance and kind ~= "storm" and kind ~= "stormWarning" then
		return
	end
	data.pos = pos

	if kind == "hit" then
		local heavy = data.heavy == true
		styles:hit(data, color)
		if showNumbers and data.amount and data.amount > 0 then
			damageNumber(pos, data.amount, color, heavy)
		elseif showNumbers and data.absorbed and data.absorbed > 0 then
			floatText(pos, "-" .. tostring(data.absorbed), Color3.fromRGB(150, 205, 255), 16)
		end
		if data.attacker ~= nil and data.attacker == localCharacter then
			hooks.hit(heavy)
		end
		if data.victim == localCharacter then
			flash(1, color)
			shake(0.45)
		elseif near < 26 then
			shake(0.16)
		end
		sound("hit", pos, heavy and 0.9 or 1.15)

	elseif kind == "heavySlash" then
		styles:strike(data, color, true)
		if near < 24 then
			shake(0.5)
		end
		sound("heavy", pos, 0.85)

	elseif kind == "charge" then
		styles:cast(data, color)
		if data.model == localCharacter then
			shake(0.12)
		end

	elseif kind == "execute" then
		local p = data.pos or pos
		styles:execute(data, color)
		if activeLocal then
			flash(0.7, color)
			shake(1.05)
		elseif near < 20 then
			shake(0.28)
		end
		sound("execute", p, 0.7)

	elseif kind == "status" then
		local colors = {
			burn = Color3.fromRGB(255, 132, 60),
			slow = Color3.fromRGB(120, 200, 255),
			mark = Color3.fromRGB(190, 130, 255),
		}
		burst(pos or data.pos, colors[data.kind] or color, 8, 7, 0.35)

	elseif kind == "shieldHit" then
		styles:barrier(data)
		if showNumbers then
			floatText(pos, "-" .. tostring(data.amount or 0), Tuning.Colors.shield, 18)
		end

	elseif kind == "powerup" then
		local p = data.pos or pos
		ring(p, 3.2, color, 0.35)
		burst(p, color, 20, 14, 0.55)
		floatText(p, (data.kind == "health" and "+HP") or (data.kind == "stamina" and "+ВЫН") or (data.kind == "ult" and "+УЛЬТА") or (data.kind == "haste" and "+СКОР") or "+БАРЬЕР", color, 16)

	elseif kind == "stormWarning" then
		flash(0.35, Color3.fromRGB(150, 90, 220))
		shake(0.2)

	elseif kind == "storm" then
		if hooks.storm then
			hooks.storm(data.active == true)
		end

	elseif kind == "slash" then
		styles:strike(data, color, false)

	elseif kind == "projectile" then
		styles:projectile(data, color)

	elseif kind == "aoe" or kind == "ring" then
		styles:pulse(data, color)
		if kind == "aoe" and near < 20 then
			shake(0.18)
		end

	elseif kind == "shadowImpact" then
		styles:shadowImpact(data, color)

	elseif kind == "specterImpact" then
		styles:specterImpact(data, color)

	elseif kind == "pillar" then
		styles:pillar(data, color)
		smoke(styles:ground(pos), Tuning.Colors.ink, 3, 10)
		if activeLocal or near < 19 then
			shake(0.78)
			flash(0.44, color)
		end

	elseif kind == "beam" then
		styles:beam(data, color)
		if activeLocal or near < 12 then
			shake(0.64)
			flash(0.35, color)
		end

	elseif kind == "dash" then
		styles:dash(data, color, false)
		if activeLocal and localCharacter and localCharacter.Parent then
			local root = localCharacter:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") and data.dir and (data.power or 0) > 0 then
				local dir = Vector3.new(data.dir.X, 0, data.dir.Z)
				if dir.Magnitude > 0.05 then
					root.AssemblyLinearVelocity = dir.Unit * data.power + Vector3.new(0, 4, 0)
				end
			end
		end

	elseif kind == "blink" then
		styles:dash(data, color, true)
		if activeLocal and localCharacter and localCharacter.Parent then
			local root = localCharacter:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				root.CFrame = CFrame.new(data.pos or pos) * (root.CFrame - root.Position)
			end
		end

	elseif kind == "parry" then
		styles:parry(data)
		if activeLocal then
			flash(0.44, Tuning.Colors.parry)
		end

	elseif kind == "stagger" then
		burst(data.pos or pos, Color3.fromRGB(255, 214, 120), 16, 12, 0.5)
		if showNumbers then
			damageNumber(data.pos or pos, 0, Color3.fromRGB(255, 214, 120), false)
		end

	elseif kind == "death" then
		burst(data.pos or pos, color, 30, 16, 0.8, SMOKE)
		ring(data.pos or pos, 2.4, color, 0.5)
		smoke(data.pos or pos, Color3.fromRGB(18, 16, 24), 2.4, 8)
		sound("death", data.pos)
		if data.killer == localCharacter and profile then
			local Cosmetics = require(Shared.Cosmetics)
			local killFx = Cosmetics.get(profile.kill)
			if killFx then
				burst(data.pos or pos, killFx.color, 26, 20, 0.8)
				ring(data.pos or pos, 3.6, killFx.color, 0.45)
				floatText(data.pos or pos, "УСТРАНЁН", killFx.color, 18)
			end
		end

	elseif kind == "explosion" then
		local p = data.pos or pos
		burst(p, Color3.fromRGB(255, 150, 60), 40, 30, 1.2)
		ring(p, 5, Color3.fromRGB(255, 120, 48), 0.5)
		local light = part("Blast", Vector3.new(0.2, 0.2, 0.2), CFrame.new(p), Color3.fromRGB(255, 150, 60), 1)
		local point = Instance.new("PointLight")
		point.Color = Color3.fromRGB(255, 140, 60)
		point.Range = 26
		point.Brightness = 4
		point.Parent = light
		TweenService:Create(point, TweenInfo.new(0.4), { Brightness = 0 }):Play()
		Debris:AddItem(light, 0.6)
		if near < 38 then
			shake(1.2)
			flash(0.6, Color3.fromRGB(255, 150, 60))
		end
		sound("explosion", p)

	elseif kind == "ult" then
		data.ultimate = true
		styles:cast(data, color)
		if activeLocal then
			flash(0.24, color)
			shake(0.33)
		end
		sound("ult", pos)

	elseif kind == "cast" then
		styles:cast(data, color)

	elseif kind == "vent" then
		local hot = Color3.fromRGB(255, 138, 58)
		if data.first then
			styles:pulse({ pos = pos, radius = data.radius, kind = "ember" }, hot)
		end
		burst(pos, hot, 16, 16, 0.6)

	elseif kind == "sound" then
		sound(data.id, data.pos)

	elseif kind == "ui" then
		if data.kind == "stamina" then
			flash(0.18, Color3.fromRGB(214, 190, 110))
		end
	end
end

function Effects.attachTrail(model: Model)
	if model:GetAttribute("TrailAttached") then
		return
	end
	model:SetAttribute("TrailAttached", true)
	local buildId = model:GetAttribute("BuildId")
	local color = buildId and Builds.get(buildId).color or Color3.fromRGB(232, 201, 138)
	if model == localCharacter and profile and profile.trail then
		local Cosmetics = require(Shared.Cosmetics)
		local trailItem = Cosmetics.get(profile.trail)
		if trailItem then
			color = trailItem.color
		end
	end
	for _, blade in model:GetDescendants() do
		if blade:IsA("BasePart") and blade:GetAttribute("Blade") then
			local a0 = blade:FindFirstChild("SteelTrailTop") or Instance.new("Attachment")
			a0.Name = "SteelTrailTop"
			a0.Position = Vector3.new(0, blade.Size.Y * 0.48, 0)
			a0.Parent = blade
			local a1 = blade:FindFirstChild("SteelTrailBottom") or Instance.new("Attachment")
			a1.Name = "SteelTrailBottom"
			a1.Position = Vector3.new(0, -blade.Size.Y * 0.48, 0)
			a1.Parent = blade
			local trail = Instance.new("Trail")
			trail.Name = "SteelBladeTrail"
			trail.Attachment0 = a0
			trail.Attachment1 = a1
			trail.Color = ColorSequence.new(color, color:Lerp(Color3.new(1, 1, 1), 0.45))
			trail.Lifetime = 0.18
			trail.MinLength = 0.1
			trail.LightEmission = 0.85
			trail.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.1),
				NumberSequenceKeypoint.new(1, 1),
			})
			trail.Parent = blade
		end
	end
end

function Effects.start()
	local fighters = Workspace:WaitForChild("Fighters")
	local function setup(model)
		if model:IsA("Model") then
			Effects.attachTrail(model)
		end
	end
	for _, model in fighters:GetChildren() do
		setup(model)
	end
	fighters.ChildAdded:Connect(setup)
end

return Effects
