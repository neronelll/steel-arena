--!nonstrict
-- Desktop and gamepad input. Touch uses the HUD buttons.

local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TargetUtil = require(Shared.TargetUtil)
local Scoreboard = require(script.Parent.Scoreboard)
local ShopUI = require(script.Parent.ShopUI)
local SettingsUI = require(script.Parent.SettingsUI)
local HelpUI = require(script.Parent.HelpUI)
local QuestUI = require(script.Parent.QuestUI)
local AchievementsUI = require(script.Parent.AchievementsUI)
local CameraRig = require(script.Parent.CameraRig)
local VfxPreview = require(script.Parent.Vfx.Preview)

local Input = {}

function Input.init(remotes)
	local player = Players.LocalPlayer
	local spectateIndex = 0

	local function faceNearest()
		local character = player.Character
		if not character then
			return
		end
		local target = TargetUtil.findTarget(character, 32)
		if target then
			local root = TargetUtil.root(target)
			if root then
				TargetUtil.facePoint(character, root.Position)
			end
		end
	end

	local function jump()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Jump = true
		end
	end

	local function fire(action: string)
		if VfxPreview.isOpen() then
			return
		end
		if action == "attack" or action == "heavy" or action == "execute" then
			faceNearest()
		elseif action == "jump" then
			jump()
		end
		remotes.Action:FireServer(action)
	end

	local function cycleSpectate(direction: number?)
		local fighters = Workspace:FindFirstChild("Fighters")
		if not fighters then
			return
		end
		local pool = {}
		for _, model in fighters:GetChildren() do
			if model:IsA("Model") and model:GetAttribute("Alive") ~= false and model ~= player.Character then
				table.insert(pool, model)
			end
		end
		if #pool == 0 then
			return
		end
		spectateIndex += (direction or 1)
		if spectateIndex > #pool then
			spectateIndex = 1
		elseif spectateIndex < 1 then
			spectateIndex = #pool
		end
		CameraRig.setSpectate(pool[spectateIndex])
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		if VfxPreview.isOpen() then
			return
		end
		if input.UserInputType == Enum.UserInputType.Keyboard then
			local key = input.KeyCode
			if key == Enum.KeyCode.Tab then
				Scoreboard.toggle()
				return
			end
			if key == Enum.KeyCode.B then
				if not processed then
					ShopUI.toggle()
				end
				return
			end
			if key == Enum.KeyCode.H then
				if not processed then
					HelpUI.toggle()
				end
				return
			end
			if key == Enum.KeyCode.P then
				if not processed then
					SettingsUI.toggle()
				end
				return
			end
			if key == Enum.KeyCode.K then
				if not processed then
					QuestUI.toggle()
				end
				return
			end
			if key == Enum.KeyCode.L then
				if not processed then
					AchievementsUI.toggle()
				end
				return
			end
			if processed then
				return
			end
			if key == Enum.KeyCode.R then
				fire("heavy")
			elseif key == Enum.KeyCode.X then
				fire("execute")
			elseif key == Enum.KeyCode.V then
				cycleSpectate(1)
			elseif key == Enum.KeyCode.C then
				cycleSpectate(-1)
			elseif key == Enum.KeyCode.Q then
				fire("tech")
			elseif key == Enum.KeyCode.E then
				fire("ultimate")
			elseif key == Enum.KeyCode.F then
				fire("jump")
			end
		elseif processed then
			return
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			fire("attack")
		elseif input.UserInputType == Enum.UserInputType.Gamepad1 then
			local key = input.KeyCode
			if key == Enum.KeyCode.ButtonX then
				fire("attack")
			elseif key == Enum.KeyCode.ButtonY then
				fire("ultimate")
			elseif key == Enum.KeyCode.ButtonB then
				fire("dash")
			elseif key == Enum.KeyCode.ButtonA then
				fire("jump")
			elseif key == Enum.KeyCode.ButtonR1 then
				fire("tech")
			elseif key == Enum.KeyCode.ButtonL1 then
				fire("heavy")
			end
		end
	end)

	-- Space is the dash. Sink it so the default jump does not also fire.
	ContextActionService:BindActionAtPriority("SteelArenaDash", function(_, state)
		if state == Enum.UserInputState.Begin then
			fire("dash")
		end
		return Enum.ContextActionResult.Sink
	end, false, 4000, Enum.KeyCode.Space)
end

return Input
