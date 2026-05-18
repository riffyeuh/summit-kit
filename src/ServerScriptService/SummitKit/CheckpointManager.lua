--[[
	Summit Kit - Checkpoint Manager
	Mengelola sistem checkpoint di gunung
	Pemain akan respawn di checkpoint terakhir yang dicapai
	Checkpoint harus diberi nama "Checkpoint_1", "Checkpoint_2", dst.
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local CheckpointManager = {}

local Config
local Remotes
local Checkpoints = {} -- {stageNumber = part}
local PlayerCheckpoints = {} -- {userId = stageNumber}

function CheckpointManager.Init(config, remotes)
	Config = config
	Remotes = remotes

	-- Cari folder checkpoints di Workspace
	CheckpointManager.LoadCheckpoints()

	print("[CheckpointManager] Initialized with", #Checkpoints, "checkpoints")
end

function CheckpointManager.LoadCheckpoints()
	local folder = Workspace:FindFirstChild(Config.CheckpointFolder)

	if not folder then
		-- Buat folder jika belum ada
		folder = Instance.new("Folder")
		folder.Name = Config.CheckpointFolder
		folder.Parent = Workspace
		warn("[CheckpointManager] Checkpoint folder not found, created empty folder:", Config.CheckpointFolder)
		return
	end

	-- Load semua checkpoint
	for _, child in ipairs(folder:GetChildren()) do
		if child:IsA("BasePart") then
			-- Extract stage number dari nama (format: "Checkpoint_1", "Checkpoint_2", dll)
			local stageStr = child.Name:match("Checkpoint_(%d+)")
			if stageStr then
				local stageNum = tonumber(stageStr)
				Checkpoints[stageNum] = child
				child.CanCollide = false

				-- Set warna inactive
				child.Color = Config.CheckpointInactiveColor
				child.Material = Enum.Material.SmoothPlastic
				child.Transparency = 0.3

				-- Setup touch detection
				child.Touched:Connect(function(hit)
					local player = Players:GetPlayerFromCharacter(hit.Parent)
					if player then
						CheckpointManager.OnCheckpointTouched(player, stageNum)
					end
				end)
			end
		end
	end

	-- Sort dan log
	local count = 0
	for _ in pairs(Checkpoints) do count = count + 1 end
	Checkpoints._count = count
end

function CheckpointManager.SetupPlayer(player)
	local userId = player.UserId

	-- Load saved stage dari data (via Stage IntValue yang di-set DataManager)
	local stageVal = player:FindFirstChild("Stage")
	local savedStage = stageVal and stageVal.Value or 1

	PlayerCheckpoints[userId] = savedStage

	-- Highlight checkpoint aktif
	CheckpointManager.HighlightCheckpoint(player, savedStage)

	-- Teleport ke checkpoint saat spawn
	player.CharacterAdded:Connect(function(character)
		task.wait(0.5) -- Tunggu character fully load
		CheckpointManager.TeleportToCheckpoint(player, character)
	end)

	-- Teleport karakter yang sudah ada
	if player.Character then
		task.wait(0.5)
		CheckpointManager.TeleportToCheckpoint(player, player.Character)
	end
end

function CheckpointManager.OnCheckpointTouched(player, stageNum)
	local userId = player.UserId
	local currentStage = PlayerCheckpoints[userId] or 1

	-- Hanya bisa maju ke stage berikutnya (atau stage pertama)
	if stageNum == currentStage + 1 or (stageNum == 1 and currentStage == 1) then
		PlayerCheckpoints[userId] = stageNum

		-- Update data
		local DataManager = require(script.Parent:WaitForChild("DataManager"))
		DataManager.SetPlayerData(player, "CurrentStage", stageNum)

		-- Visual feedback
		CheckpointManager.HighlightCheckpoint(player, stageNum)

		-- Notify client
		if Remotes:FindFirstChild("CheckpointReached") then
			Remotes.CheckpointReached:FireClient(player, stageNum)
		end

		-- Update stage GUI
		if Remotes:FindFirstChild("UpdateStageGUI") then
			Remotes.UpdateStageGUI:FireClient(player, stageNum)
		end

		-- Effect pada checkpoint part
		CheckpointManager.PlayCheckpointEffect(stageNum)

		print("[CheckpointManager]", player.Name, "reached stage", stageNum)
	end
end

function CheckpointManager.HighlightCheckpoint(player, stageNum)
	local checkpoint = Checkpoints[stageNum]
	if not checkpoint then return end

	-- Flash effect
	task.spawn(function()
		checkpoint.Color = Config.CheckpointColor
		checkpoint.Transparency = 0
		checkpoint.Material = Enum.Material.Neon
		task.wait(1)
		checkpoint.Material = Enum.Material.SmoothPlastic
		checkpoint.Transparency = 0.1
	end)
end

function CheckpointManager.PlayCheckpointEffect(stageNum)
	local checkpoint = Checkpoints[stageNum]
	if not checkpoint then return end

	-- Particle burst effect
	task.spawn(function()
		local particles = Instance.new("ParticleEmitter")
		particles.Color = ColorSequence.new(Config.CheckpointColor)
		particles.Lifetime = NumberRange.new(0.5, 1)
		particles.Rate = 50
		particles.Speed = NumberRange.new(5, 10)
		particles.SpreadAngle = Vector2.new(360, 360)
		particles.Parent = checkpoint

		task.wait(0.5)
		particles.Enabled = false
		task.wait(2)
		particles:Destroy()
	end)
end

function CheckpointManager.TeleportToCheckpoint(player, character)
	local userId = player.UserId
	local stageNum = PlayerCheckpoints[userId] or 1

	local checkpoint = Checkpoints[stageNum]
	if checkpoint and character then
		local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
		if humanoidRootPart then
			-- Teleport sedikit di atas checkpoint
			humanoidRootPart.CFrame = checkpoint.CFrame + Vector3.new(0, 3, 0)
		end
	end
end

function CheckpointManager.GetPlayerStage(player)
	return PlayerCheckpoints[player.UserId] or 1
end

function CheckpointManager.ResetPlayerStage(player)
	local userId = player.UserId
	PlayerCheckpoints[userId] = 1

	-- Update data
	local DataManager = require(script.Parent:WaitForChild("DataManager"))
	DataManager.SetPlayerData(player, "CurrentStage", 1)

	-- Notify client
	if Remotes:FindFirstChild("UpdateStageGUI") then
		Remotes.UpdateStageGUI:FireClient(player, 1)
	end
end

function CheckpointManager.GetTotalCheckpoints()
	local count = 0
	for k, _ in pairs(Checkpoints) do
		if k ~= "_count" then
			count = count + 1
		end
	end
	return count
end

return CheckpointManager
