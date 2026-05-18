--[[
	Summit Kit - Rebirth Manager
	Sistem rebirth: reset summits untuk bonus permanent speed
	Setiap rebirth memberikan +2 WalkSpeed bonus (configurable)
]]

local Players = game:GetService("Players")

local RebirthManager = {}

local Config
local Remotes
local DataManager

function RebirthManager.Init(config, remotes, dataManager)
	Config = config
	Remotes = remotes
	DataManager = dataManager

	-- Listen untuk rebirth request dari client
	if Remotes:FindFirstChild("RebirthRequested") then
		Remotes.RebirthRequested.OnServerEvent:Connect(function(player)
			RebirthManager.ProcessRebirth(player)
		end)
	end

	-- Apply rebirth bonus saat character spawn
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function(character)
			task.wait(0.5)
			RebirthManager.ApplyRebirthBonus(player, character)
		end)
	end)

	print("[RebirthManager] Initialized")
end

function RebirthManager.ProcessRebirth(player)
	local data = DataManager.GetPlayerData(player)
	if not data then return end

	-- Check requirements
	local currentSummits = data.Summits or 0
	local currentRebirths = data.Rebirths or 0

	-- Check max rebirths
	if currentRebirths >= Config.MaxRebirths then
		if Remotes:FindFirstChild("NotifyPlayer") then
			Remotes.NotifyPlayer:FireClient(player, {
				Title = "Max Rebirth!",
				Text = "Kamu sudah mencapai rebirth maksimal (" .. Config.MaxRebirths .. ")!",
				Duration = 3,
				Color = Color3.fromRGB(255, 100, 100),
			})
		end
		return
	end

	-- Check summit cost (increases per rebirth)
	local cost = Config.RebirthCost * (currentRebirths + 1)

	if currentSummits < cost then
		if Remotes:FindFirstChild("NotifyPlayer") then
			Remotes.NotifyPlayer:FireClient(player, {
				Title = "Belum Cukup!",
				Text = string.format("Butuh %d summits untuk rebirth. Kamu punya %d.", cost, currentSummits),
				Duration = 4,
				Color = Color3.fromRGB(255, 100, 100),
			})
		end
		return
	end

	-- Process rebirth
	local newRebirths = currentRebirths + 1

	-- Reset summits (tapi TotalSummits tetap)
	DataManager.SetPlayerData(player, "Summits", 0)
	DataManager.SetPlayerData(player, "Rebirths", newRebirths)
	DataManager.SetPlayerData(player, "CurrentStage", 1)
	DataManager.SetPlayerData(player, "Coins", 0) -- Reset coins juga

	-- Update leaderstats
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		local summitsVal = leaderstats:FindFirstChild("Summits")
		if summitsVal then summitsVal.Value = 0 end
		local rebirthsVal = leaderstats:FindFirstChild("Rebirths")
		if rebirthsVal then rebirthsVal.Value = newRebirths end
		local coinsVal = leaderstats:FindFirstChild("Coins")
		if coinsVal then coinsVal.Value = 0 end
	end

	-- Reset stage
	local CheckpointManager = require(script.Parent:WaitForChild("CheckpointManager"))
	CheckpointManager.ResetPlayerStage(player)

	-- Apply speed bonus
	RebirthManager.ApplyRebirthBonus(player, player.Character)

	-- Notify player
	if Remotes:FindFirstChild("NotifyPlayer") then
		local totalBonus = newRebirths * Config.RebirthSpeedBonus
		Remotes.NotifyPlayer:FireClient(player, {
			Title = "🔄 REBIRTH " .. newRebirths .. "!",
			Text = string.format(
				"Rebirth berhasil! Speed Bonus: +%d WalkSpeed\nTotal bonus: +%d",
				Config.RebirthSpeedBonus,
				totalBonus
			),
			Duration = 5,
			Color = Color3.fromRGB(170, 0, 255),
		})
	end

	-- Teleport ke spawn
	local character = player.Character
	if character then
		local hrp = character:FindFirstChild("HumanoidRootPart")
		if hrp then
			hrp.CFrame = CFrame.new(Config.SpawnLocation + Vector3.new(0, 3, 0))
		end
	end

	print("[RebirthManager]", player.Name, "rebirthed! Now at rebirth", newRebirths)
end

function RebirthManager.ApplyRebirthBonus(player, character)
	if not character then return end

	local data = DataManager.GetPlayerData(player)
	if not data then return end

	local rebirths = data.Rebirths or 0
	if rebirths <= 0 then return end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local bonus = rebirths * Config.RebirthSpeedBonus
		humanoid.WalkSpeed = 16 + bonus -- Base speed + bonus
	end
end

function RebirthManager.GetRebirthCost(player)
	local data = DataManager.GetPlayerData(player)
	if not data then return Config.RebirthCost end
	local currentRebirths = data.Rebirths or 0
	return Config.RebirthCost * (currentRebirths + 1)
end

return RebirthManager
