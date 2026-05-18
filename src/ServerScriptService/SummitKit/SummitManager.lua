--[[
	Summit Kit - Summit Manager
	Mendeteksi ketika pemain mencapai puncak gunung
	Memberikan reward, update stats, dan reset posisi
	Part di puncak harus bernama "SummitPart" (atau sesuai Config)
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local SummitManager = {}

local Config
local Remotes
local DataManager
local CheckpointManager
local SummitPart
local SummitCooldowns = {} -- {userId = tick()}
local PlayerTimers = {} -- {userId = startTick} untuk tracking best time

function SummitManager.Init(config, remotes, dataManager, checkpointManager)
	Config = config
	Remotes = remotes
	DataManager = dataManager
	CheckpointManager = checkpointManager

	-- Cari summit part
	SummitManager.FindSummitPart()

	print("[SummitManager] Initialized")
end

function SummitManager.FindSummitPart()
	SummitPart = Workspace:FindFirstChild(Config.SummitPartName)

	if not SummitPart then
		-- Buat summit part placeholder
		SummitPart = Instance.new("Part")
		SummitPart.Name = Config.SummitPartName
		SummitPart.Size = Vector3.new(10, 1, 10)
		SummitPart.Position = Vector3.new(0, 200, 0) -- Puncak default
		SummitPart.Anchored = true
		SummitPart.CanCollide = false
		SummitPart.Transparency = 0.5
		SummitPart.Color = Color3.fromRGB(255, 215, 0)
		SummitPart.Material = Enum.Material.Neon
		SummitPart.Parent = Workspace
		warn("[SummitManager] SummitPart not found, created placeholder at Y=200")
	end

	-- Setup touch detection
	SummitPart.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if player then
			SummitManager.OnSummitReached(player)
		end
	end)

	-- Visual effect pada summit part
	SummitManager.SetupSummitVisuals()
end

function SummitManager.SetupSummitVisuals()
	if not SummitPart then return end

	-- Particle effect di summit
	local particles = Instance.new("ParticleEmitter")
	particles.Name = "SummitParticles"
	particles.Color = ColorSequence.new{
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 215, 0)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 215, 0)),
	}
	particles.Lifetime = NumberRange.new(1, 2)
	particles.Rate = 20
	particles.Speed = NumberRange.new(2, 5)
	particles.SpreadAngle = Vector2.new(180, 180)
	particles.Transparency = NumberSequence.new{
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(1, 1),
	}
	particles.Size = NumberSequence.new{
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(1, 0),
	}
	particles.LightEmission = 1
	particles.Parent = SummitPart

	-- PointLight
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 215, 0)
	light.Brightness = 2
	light.Range = 20
	light.Parent = SummitPart

	-- Billboard label
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.new(6, 0, 2, 0)
	billboard.StudsOffset = Vector3.new(0, 5, 0)
	billboard.AlwaysOnTop = false
	billboard.Parent = SummitPart

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(255, 215, 0)
	label.Text = "⛰️ SUMMIT ⛰️"
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextStrokeTransparency = 0.3
	label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	label.Parent = billboard
end

function SummitManager.OnSummitReached(player)
	local userId = player.UserId

	-- Check cooldown
	if SummitCooldowns[userId] then
		local elapsed = tick() - SummitCooldowns[userId]
		if elapsed < Config.SummitCooldown then
			return -- Masih cooldown
		end
	end

	-- Set cooldown
	SummitCooldowns[userId] = tick()

	-- Calculate time taken
	local timeTaken = 0
	if PlayerTimers[userId] then
		timeTaken = tick() - PlayerTimers[userId]
	end

	-- Increment summits
	DataManager.IncrementStat(player, "Summits", 1)
	DataManager.IncrementStat(player, "TotalSummits", 1)

	-- Award coins
	DataManager.IncrementStat(player, "Coins", Config.SummitRewardCoins)

	-- Check & update best time
	local data = DataManager.GetPlayerData(player)
	if data then
		if timeTaken > 0 and (data.BestTime == 0 or timeTaken < data.BestTime) then
			DataManager.SetPlayerData(player, "BestTime", math.floor(timeTaken))
		end
	end

	-- Update ordered data store (untuk global leaderboard)
	local updatedData = DataManager.GetPlayerData(player)
	if updatedData then
		DataManager.UpdateOrderedStore(player, "TotalSummits", updatedData.TotalSummits)
	end

	-- Fire summit event ke client
	if Remotes:FindFirstChild("SummitReached") then
		Remotes.SummitReached:FireClient(player, {
			Summits = updatedData and updatedData.Summits or 1,
			TotalSummits = updatedData and updatedData.TotalSummits or 1,
			CoinsEarned = Config.SummitRewardCoins,
			TimeTaken = math.floor(timeTaken),
			BestTime = updatedData and updatedData.BestTime or 0,
		})
	end

	-- Notify player
	if Remotes:FindFirstChild("NotifyPlayer") then
		Remotes.NotifyPlayer:FireClient(player, {
			Title = "🏔️ SUMMIT REACHED!",
			Text = string.format(
				"Summit #%d! +%d Coins | Time: %ds",
				updatedData and updatedData.TotalSummits or 1,
				Config.SummitRewardCoins,
				math.floor(timeTaken)
			),
			Duration = 5,
			Color = Color3.fromRGB(255, 215, 0),
		})
	end

	-- Play celebration effect
	SummitManager.PlayCelebration(player)

	-- Reset checkpoint dan teleport ke start
	if Config.TeleportToStartOnSummit then
		task.wait(3) -- Tunggu 3 detik untuk celebration

		-- Reset stage
		CheckpointManager.ResetPlayerStage(player)

		-- Teleport ke spawn
		local character = player.Character
		if character then
			local hrp = character:FindFirstChild("HumanoidRootPart")
			if hrp then
				hrp.CFrame = CFrame.new(Config.SpawnLocation + Vector3.new(0, 3, 0))
			end
		end

		-- Reset timer
		PlayerTimers[userId] = tick()
	end

	print("[SummitManager]", player.Name, "reached the summit! Total:", updatedData and updatedData.TotalSummits or 1)
end

function SummitManager.PlayCelebration(player)
	local character = player.Character
	if not character then return end

	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	-- Firework-style particles
	task.spawn(function()
		for i = 1, 5 do
			local firework = Instance.new("Part")
			firework.Size = Vector3.new(1, 1, 1)
			firework.Position = hrp.Position + Vector3.new(
				math.random(-5, 5),
				math.random(3, 8),
				math.random(-5, 5)
			)
			firework.Anchored = true
			firework.CanCollide = false
			firework.Transparency = 1
			firework.Parent = Workspace

			local particles = Instance.new("ParticleEmitter")
			particles.Color = ColorSequence.new{
				ColorSequenceKeypoint.new(0, Color3.fromRGB(
					math.random(100, 255),
					math.random(100, 255),
					math.random(100, 255)
				)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255)),
			}
			particles.Lifetime = NumberRange.new(0.5, 1.5)
			particles.Rate = 100
			particles.Speed = NumberRange.new(10, 20)
			particles.SpreadAngle = Vector2.new(360, 360)
			particles.Size = NumberSequence.new{
				NumberSequenceKeypoint.new(0, 0.5),
				NumberSequenceKeypoint.new(1, 0),
			}
			particles.LightEmission = 1
			particles.Parent = firework

			task.delay(0.3, function()
				particles.Enabled = false
			end)

			task.delay(2, function()
				firework:Destroy()
			end)

			task.wait(0.2)
		end
	end)
end

-- Start timer saat player spawn (untuk tracking best time)
function SummitManager.StartTimer(player)
	PlayerTimers[player.UserId] = tick()
end

-- Called from Init when player joins
Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function()
		task.wait(1)
		SummitManager.StartTimer(player)
	end)
end)

return SummitManager
