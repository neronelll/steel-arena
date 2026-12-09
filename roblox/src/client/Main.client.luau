--!nonstrict
-- STEEL ARENA / Roblox. Client bootstrap.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("SteelArenaRemotes")
local state = ReplicatedStorage:WaitForChild("SteelArenaState")
Workspace:WaitForChild("Fighters")

local Hud = require(script.Parent.Hud)
local LoadoutUI = require(script.Parent.LoadoutUI)
local CameraRig = require(script.Parent.CameraRig)
local Effects = require(script.Parent.Effects)
local Animator = require(script.Parent.Animator)
local Input = require(script.Parent.Input)
local KillFeed = require(script.Parent.KillFeed)
local Scoreboard = require(script.Parent.Scoreboard)
local ShopUI = require(script.Parent.ShopUI)
local SettingsUI = require(script.Parent.SettingsUI)
local HelpUI = require(script.Parent.HelpUI)
local SoundKit = require(script.Parent.SoundKit)
local QuestUI = require(script.Parent.QuestUI)
local AchievementsUI = require(script.Parent.AchievementsUI)
local StatsUI = require(script.Parent.StatsUI)
local Notifications = require(script.Parent.Notifications)
local Compass = require(script.Parent.Compass)
local WeatherFX = require(script.Parent.WeatherFX)
local Tutorial = require(script.Parent.Tutorial)
local VfxPreview = require(script.Parent.Vfx.Preview)
local SurfaceTextures = require(script.Parent.Materials.SurfaceTextures)

CameraRig.init()
Hud.init(player, state, remotes)
LoadoutUI.init(remotes)
ShopUI.init(remotes)
KillFeed.init()
Scoreboard.init()
SoundKit.init()
Input.init(remotes)

-- Touch devices use the HUD jump button instead of the default one.
if UserInputService.TouchEnabled then
	task.spawn(function()
		local touchGui = playerGui:WaitForChild("TouchGui", 6)
		if touchGui then
			local jump = touchGui:FindFirstChild("JumpButton", true)
			if jump and jump:IsA("GuiButton") then
				jump.Visible = false
			end
		end
	end)
end
Animator.start()
Effects.start()

Effects.init(remotes.Effect, {
	shake = function(power: number)
		local scale = player:GetAttribute("SettingShake")
		if typeof(scale) ~= "number" then
			scale = 1
		end
		CameraRig.shake(power * scale)
	end,
	flash = Hud.flashHit,
	storm = SoundKit.setStorm,
	hit = Hud.hitMarker,
})

-- Preferences: sound level, camera shake, damage numbers and radar.
local function applyPreferences(values)
	if typeof(values) ~= "table" then
		return
	end
	Effects.setOptions(values)
	SurfaceTextures.setEnabled(values.surfaceTextures ~= false)
	SoundKit.setMasterVolume(tonumber(values.volume) or 0.8)
end

SettingsUI.init(remotes)
HelpUI.init()
SettingsUI.onApply = applyPreferences
SettingsUI.onPreview = function()
	VfxPreview.show(SettingsUI.get().vfxQuality)
end
applyPreferences(SettingsUI.get())
SurfaceTextures.start()
QuestUI.init()
AchievementsUI.init()
StatsUI.init(remotes)
Notifications.init()
Compass.init()
Tutorial.init()
WeatherFX.init(remotes.Effect)

Hud.onOpenSelect = function()
	LoadoutUI.show()
end
Hud.onToggleScoreboard = function()
	Scoreboard.toggle()
end
Hud.onOpenSettings = function()
	SettingsUI.show()
end
Hud.onOpenHelp = function()
	HelpUI.toggle()
end
LoadoutUI.onOpenShop = function()
	ShopUI.show()
end
LoadoutUI.onOpenHelp = function()
	HelpUI.show()
end

local function applyMutator(mutator)
	if typeof(mutator) ~= "table" then
		return
	end
	local color = Lighting:FindFirstChild("SteelColor")
	if color and color:IsA("ColorCorrectionEffect") then
		color.TintColor = mutator.tint or Color3.fromRGB(214, 222, 244)
	end
	local fog = math.clamp(tonumber(mutator.fog) or 1, 0.5, 4)
	Lighting.FogEnd = 340 / fog
	Lighting.FogStart = 120 / fog
end

local boundCharacter: Model?

local function bindCharacter(attempt: number?)
	local character = player.Character
	if not character or not character.Parent then
		if (attempt or 0) < 8 then
			task.delay(0.2, function()
				bindCharacter((attempt or 0) + 1)
			end)
		end
		return
	end
	if character == boundCharacter then
		return
	end
	boundCharacter = character
	Hud.bindCharacter(character)
	CameraRig.follow(character)
	Tutorial.start()
	Effects.setLocalCharacter(character)
	LoadoutUI.hide()

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Died:Connect(function()
			task.delay(1.0, function()
				if player.Character ~= character then
					return
				end
				local killerName = player:GetAttribute("LastKiller")
				local fighters = Workspace:FindFirstChild("Fighters")
				if fighters and killerName then
					for _, model in fighters:GetChildren() do
						if model:IsA("Model") and model:GetAttribute("DisplayName") == killerName then
							CameraRig.setSpectate(model)
							return
						end
					end
				end
				CameraRig.clearSpectate()
			end)
		end)
	end
end

player.CharacterAdded:Connect(function()
	CameraRig.clearSpectate()
	task.wait(0.15)
	bindCharacter()
end)
if player.Character then
	bindCharacter()
end

-- Profile: level, coins, cosmetics and level-up notice.
local function applyProfile(data)
	if typeof(data) ~= "table" then
		return
	end
	ShopUI.setProfile(data)
	Effects.setProfile(data)
	LoadoutUI.setProfile(data)
	SettingsUI.setProfile(data)
	QuestUI.setProfile(data)
	AchievementsUI.setProfile(data)
end

remotes.Profile.OnClientEvent:Connect(function(kind, data)
	if typeof(kind) == "table" then
		applyProfile(kind)
		return
	end
	if kind == "levelUp" and typeof(data) == "table" then
		Hud.notice(string.format("НОВЫЙ УРОВЕНЬ %d · %s", data.level or 1, data.title or ""))
		SoundKit.click()
	elseif kind == "quest" and typeof(data) == "table" then
		if typeof(data.quests) == "table" then
			QuestUI.setQuests(data.quests)
		end
		for _, quest in data.finished or {} do
			Notifications.push(string.format("ЗАДАНИЕ: %s · +%d ОП · +%d ◈",
				tostring(quest.name), tonumber(quest.xp) or 0, tonumber(quest.coins) or 0),
				Color3.fromRGB(190, 236, 190))
		end
		SoundKit.click()
	elseif kind == "quests" and typeof(data) == "table" then
		QuestUI.setQuests(data.quests)
	end
end)

remotes.MatchEvent.OnClientEvent:Connect(function(kind, data)
	if kind == "select" then
		if data and data.difficulty then
			LoadoutUI.setDifficulty(data.difficulty)
		end
		LoadoutUI.show()
	elseif kind == "spawned" then
		task.defer(function()
			task.wait(0.1)
			bindCharacter()
		end)
	elseif kind == "loadoutQueued" then
		if data.afterDeath then
			LoadoutUI.hide()
			Notifications.push("БИЛД СОХРАНЁН · ПРИМЕНИТСЯ ПОСЛЕ ВОЗРОЖДЕНИЯ")
		else
			LoadoutUI.setDeployStatus("Билд сохранён. Ожидай начала раунда")
		end
	elseif kind == "roundStart" then
		Hud.hideResult()
		applyMutator(data and data.mutator)
		SoundKit.setStorm(false)
		if data and data.mutator and data.mutator.note then
			Hud.notice(string.format("%s · %s", data.mutator.name, data.mutator.note))
		end
	elseif kind == "roundEnd" then
		Effects.clearWarnings()
		Hud.showResult(data or {})
		SoundKit.setStorm(false)
		local top = data and data.results and data.results[1]
		SoundKit.round(top ~= nil and top.name == player.DisplayName)
	elseif kind == "notice" then
		Notifications.push((data and data.text) or "", data and data.color)
	elseif kind == "kill" then
		KillFeed.add(data)
	elseif kind == "streak" then
		KillFeed.streak(data)
	elseif kind == "pickup" then
		KillFeed.pickup(data)
	elseif kind == "reward" then
		Hud.setReward(data)
	elseif kind == "suddenDeath" then
		Notifications.push((data and data.note) or "Арена сжимается", Color3.fromRGB(196, 150, 255))
		if data and (data.seconds or 0) <= 0 then
			SoundKit.setStorm(true)
		end
	elseif kind == "shopUpdated" then
		ShopUI.setProfile(nil)
	end
end)

-- Ask for the saved profile in case the first push happened before this script.
remotes.Shop:FireServer({ action = "profile" })

-- Show the selection screen while the server waits for a loadout.
LoadoutUI.show()
