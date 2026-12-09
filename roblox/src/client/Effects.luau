--!nonstrict
-- Client visual effects. All geometry is procedural; textures are built in.

local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Builds = require(Shared.Builds)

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
	local anchor = part("Burst", Vector3.new(0.2, 0.2, 0.2), CFrame.new(position), color, 1)
	anchor.CanQuery = false
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = texture or "rbxasset://textures/particles/sparkles_main.dds"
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
	local anchor = part("Smoke", Vector3.new(0.2, 0.2, 0.2), CFrame.new(position), color, 1)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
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

local function slashArc(position: Vector3, dir: Vector3, size: number, color: Color3, ranged: boolean?)
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude < 0.01 then
		flat = Vector3.new(0, 0, -1)
	end
	flat = flat.Unit
	local right = Vector3.new(-flat.Z, 0, flat.X)
	for i = 1, 6 do
		local spread = (i / 6 - 0.5) * (ranged and 1.2 or 2.2)
		local point = position + right * spread * size * 0.5 - flat * math.abs(spread) * size * 0.18
		local seg = part("Slash", Vector3.new(0.12, 0.42, size * 0.55), CFrame.lookAt(point, point + flat) * CFrame.Angles(0, 0, spread * 0.35), color, 0.15)
		local tween = TweenService:Create(seg, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Transparency = 1,
			Size = Vector3.new(0.08, 0.1, size * 0.9),
		})
		tween:Play()
		Debris:AddItem(seg, 0.35)
	end
end

local function projectile(from: Vector3, to: Vector3, color: Color3, kind: string?)
	local p = part("Projectile", Vector3.new(0.34, 0.34, 2.2), CFrame.lookAt(from, to), color, 0.05)
	p.Material = Enum.Material.Neon
	if kind == "fan" then
		p.Size = Vector3.new(0.2, 1.1, 1.8)
	end
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0, 1)
	a0.Parent = p
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, 0, -1)
	a1.Parent = p
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = ColorSequence.new(color)
	trail.Lifetime = 0.16
	trail.LightEmission = 1
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.Parent = p
	local distance = (to - from).Magnitude
	local duration = math.clamp(distance / 140, 0.08, 0.3)
	TweenService:Create(p, TweenInfo.new(duration, Enum.EasingStyle.Linear), { CFrame = CFrame.lookAt(to, to + (to - from).Unit) }):Play()
	Debris:AddItem(p, duration + 0.3)
end

local function beamFx(from: Vector3, to: Vector3, color: Color3)
	local delta = to - from
	local length = math.max(1, delta.Magnitude)
	local mid = from + delta * 0.5
	local p = part("Beam", Vector3.new(0.45, 0.45, length), CFrame.lookAt(mid, to), color, 0.05)
	p.Material = Enum.Material.Neon
	local glow = part("BeamGlow", Vector3.new(1.4, 1.4, length), CFrame.lookAt(mid, to), color, 0.75)
	local tween = TweenService:Create(p, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1 })
	tween:Play()
	TweenService:Create(glow, TweenInfo.new(0.3), { Transparency = 1 }):Play()
	Debris:AddItem(p, 0.45)
	Debris:AddItem(glow, 0.45)
	burst(mid, color, 24, 22, 1.4)
end

local function ghostDash(position: Vector3, color: Color3)
	for i = 1, 3 do
		local p = part("Ghost", Vector3.new(2, 3.4, 1.2), CFrame.new(position + Vector3.new(0, 1.8, 0)), color, 0.7 - i * 0.15)
		p.Material = Enum.Material.Neon
		TweenService:Create(p, TweenInfo.new(0.25 + i * 0.05), { Transparency = 1, Size = Vector3.new(1.2, 2.4, 0.8) }):Play()
		Debris:AddItem(p, 0.45)
	end
end

local function floatText(position: Vector3, text: string, color: Color3, size: number?)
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
	if not asset then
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
	remote.OnClientEvent:Connect(function(kind, data)
		pcall(function()
			Effects.play(kind, data)
		end)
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
			if part:IsA("Trail") then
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
end

function Effects.play(kind: string, data)
	if not data then
		data = {}
	end
	local color = data.color or Color3.fromRGB(232, 201, 138)
	local pos = data.pos or Vector3.new()
	local origin = Vector3.new()
	if localCharacter and localCharacter.Parent then
		local myRoot = localCharacter:FindFirstChild("HumanoidRootPart")
		if myRoot and myRoot:IsA("BasePart") then
			origin = myRoot.Position
		end
	end
	local near = (pos - origin).Magnitude

	if kind == "hit" then
		local heavy = data.heavy == true
		burst(pos, color, heavy and 22 or 12, heavy and 20 or 12, heavy and 0.75 or 0.45)
		if showNumbers and data.amount and data.amount > 0 then
			damageNumber(pos, data.amount, color, heavy)
		elseif showNumbers and data.absorbed and data.absorbed > 0 then
			floatText(pos, "-" .. tostring(data.absorbed), Color3.fromRGB(150, 205, 255), 16)
		end
		if data.attacker ~= nil and data.attacker == localCharacter then
			hooks.hit(heavy)
		end
		if data.victim == localCharacter then
			hooks.flash(1, color)
			hooks.shake(0.45)
		elseif near < 26 then
			hooks.shake(0.16)
		end
		sound("hit", pos, heavy and 0.9 or 1.15)

	elseif kind == "heavySlash" then
		slashArc(pos, data.dir or Vector3.new(0, 0, -1), (data.size or 6) * 1.5, color, data.ranged == true)
		ring(pos, 3.4, color, 0.3)
		burst(pos, color, 18, 18, 0.7)
		if near < 24 then
			hooks.shake(0.5)
		end
		sound("heavy", pos, 0.85)

	elseif kind == "charge" then
		ring(pos, 2.2, color, 0.35)
		burst(pos + Vector3.new(0, 1, 0), color, 10, 6, 0.35)
		if data.model == localCharacter then
			hooks.shake(0.12)
		end

	elseif kind == "execute" then
		local p = data.pos or pos
		for i = -1, 1 do
			slashArc(p + Vector3.new(0, 1.6, 0), Vector3.new(math.cos(i * 0.6), 0, math.sin(i * 0.6)), 13, color, true)
		end
		burst(p + Vector3.new(0, 2, 0), color, 34, 24, 1.0)
		ring(p, 4.2, color, 0.45)
		hooks.flash(0.85, color)
		hooks.shake(1.4)
		sound("execute", p, 0.7)

	elseif kind == "status" then
		local colors = {
			burn = Color3.fromRGB(255, 132, 60),
			slow = Color3.fromRGB(120, 200, 255),
			mark = Color3.fromRGB(190, 130, 255),
		}
		burst(pos or data.pos, colors[data.kind] or color, 8, 7, 0.35)

	elseif kind == "shieldHit" then
		burst(pos, Color3.fromRGB(140, 200, 255), 12, 10, 0.45)
		floatText(pos, "-" .. tostring(data.amount or 0), Color3.fromRGB(160, 210, 255), 18)

	elseif kind == "powerup" then
		local p = data.pos or pos
		ring(p, 3.2, color, 0.35)
		burst(p, color, 20, 14, 0.55)
		floatText(p, (data.kind == "health" and "+HP") or (data.kind == "stamina" and "+ВЫН") or (data.kind == "ult" and "+УЛЬТА") or (data.kind == "haste" and "+СКОР") or "+БАРЬЕР", color, 16)

	elseif kind == "stormWarning" then
		hooks.flash(0.35, Color3.fromRGB(150, 90, 220))
		hooks.shake(0.2)

	elseif kind == "storm" then
		if hooks.storm then
			hooks.storm(data.active == true)
		end

	elseif kind == "slash" then
		if data.ranged then
			projectile(data.from or pos, data.to or pos, color, data.kind)
			slashArc(data.to or pos, data.dir or Vector3.new(0, 0, -1), 6, color, true)
		else
			slashArc(pos, data.dir or Vector3.new(0, 0, -1), data.size or 6, color, false)
			burst(pos, color, 5, 8, 0.35)
		end

	elseif kind == "projectile" then
		projectile(data.from or pos, data.to or pos, color, data.kind)

	elseif kind == "aoe" then
		ring(data.pos or pos, data.radius or 5, color, 0.4)
		burst(data.pos or pos, color, 14, 12, 0.6)
		if near < 20 then
			hooks.shake(0.2)
		end

	elseif kind == "ring" then
		ring(data.pos or pos, data.radius or 6, color, 0.5)
		burst(data.pos or pos, color, 18, 16, 0.7)

	elseif kind == "pillar" then
		local p = part("Pillar", Vector3.new((data.radius or 6) * 1.6, 40, (data.radius or 6) * 1.6), CFrame.new((data.pos or pos) + Vector3.new(0, 20, 0)), color, 0.25)
		p.Shape = Enum.PartType.Cylinder
		p.CFrame = CFrame.new((data.pos or pos) + Vector3.new(0, 20, 0)) * CFrame.Angles(0, 0, math.rad(90))
		TweenService:Create(p, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1, Size = Vector3.new(1, (data.radius or 6) * 2.6, (data.radius or 6) * 2.6) }):Play()
		ring(data.pos or pos, data.radius or 6, color, 0.6)
		burst((data.pos or pos) + Vector3.new(0, 2, 0), color, 30, 24, 1.2)
		smoke(data.pos or pos, Color3.fromRGB(30, 28, 32), 3, 10)
		Debris:AddItem(p, 1)
		if near < 40 then
			hooks.shake(1.1)
			hooks.flash(0.7, color)
		end

	elseif kind == "beam" then
		beamFx(data.from or pos, data.to or pos, color)
		hooks.shake(0.8)
		hooks.flash(0.5, color)
		sound("ult", data.from or pos)

	elseif kind == "dash" then
		ghostDash(data.pos or pos, color)
		burst(data.pos or pos, color, 8, 10, 0.4)
		if data.model == localCharacter and localCharacter and localCharacter.Parent then
			local root = localCharacter:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") and data.dir and (data.power or 0) > 0 then
				local dir = Vector3.new(data.dir.X, 0, data.dir.Z)
				if dir.Magnitude > 0.05 then
					root.AssemblyLinearVelocity = dir.Unit * data.power + Vector3.new(0, 4, 0)
				end
			end
		end

	elseif kind == "blink" then
		burst(data.pos or pos, color, 16, 14, 0.6)
		if data.model == localCharacter and localCharacter and localCharacter.Parent then
			local root = localCharacter:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				root.CFrame = CFrame.new(data.pos or pos) * (root.CFrame - root.Position)
			end
		end

	elseif kind == "parry" then
		ring(data.pos or pos, 3.2, Color3.fromRGB(255, 240, 200), 0.22)
		burst(data.pos or pos, Color3.fromRGB(255, 246, 214), 18, 16, 0.5)
		hooks.flash(0.55, Color3.fromRGB(255, 246, 214))
		sound("parry", data.pos)

	elseif kind == "stagger" then
		burst(data.pos or pos, Color3.fromRGB(255, 214, 120), 16, 12, 0.5)
		damageNumber(data.pos or pos, 0, Color3.fromRGB(255, 214, 120), false)

	elseif kind == "death" then
		burst(data.pos or pos, color, 30, 16, 0.8, "rbxasset://textures/particles/smoke_main.dds")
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
			hooks.shake(1.2)
			hooks.flash(0.6, Color3.fromRGB(255, 150, 60))
		end
		sound("explosion", p)

	elseif kind == "ult" then
		ring(data.pos or pos, 5, color, 0.7)
		burst((data.pos or pos) + Vector3.new(0, 1.5, 0), color, 34, 22, 1.0)
		smoke(data.pos or pos, color:Lerp(Color3.new(0, 0, 0), 0.7), 2, 12)
		if near < 45 then
			hooks.flash(0.55, color)
			hooks.shake(0.7)
		end
		sound("ult", data.pos)

	elseif kind == "cast" then
		ring(data.pos or pos, 2.6, color, 0.3)
		burst((data.pos or pos) + Vector3.new(0, 1, 0), color, 10, 8, 0.45)

	elseif kind == "vent" then
		burst(data.pos or pos, Color3.fromRGB(255, 138, 58), 18, 18, 0.7)

	elseif kind == "sound" then
		sound(data.id, data.pos)

	elseif kind == "ui" then
		if data.kind == "stamina" then
			hooks.flash(0.18, Color3.fromRGB(214, 190, 110))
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
			local a0 = Instance.new("Attachment")
			a0.Name = "TrailTop"
			a0.Position = Vector3.new(0, blade.Size.Y * 0.48, 0)
			a0.Parent = blade
			local a1 = Instance.new("Attachment")
			a1.Name = "TrailBottom"
			a1.Position = Vector3.new(0, -blade.Size.Y * 0.48, 0)
			a1.Parent = blade
			local trail = Instance.new("Trail")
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
