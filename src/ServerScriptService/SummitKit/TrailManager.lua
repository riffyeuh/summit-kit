--[[
	Summit Kit - Trail Manager
	Memberikan trail pada pemain berdasarkan total summits
	Trail warna berubah sesuai milestone yang dicapai
]]

local Players = game:GetService("Players")

local TrailManager = {}

local Config
local Remotes
local DataManager
local PlayerTrails = {} -- {userId = trailInstance}

function TrailManager.Init(config, remotes, dataManager)
	Config = config
	Remotes = remotes
	DataManager = dataManager

	if not Config.TrailEnabled then
		print("[TrailManager] Trails disabled in config")
		return
	end

	print("[TrailManager] Initialized")
end

function TrailManager.SetupPlayer(player)
	if not Config.TrailEnabled then return end

	player.CharacterAdded:Connect(function(character)
		task.wait(1) -- Tunggu character load
		TrailManager.CreateTrail(player, character)
	end)

	-- Jika character sudah ada
	if player.Character then
		task.wait(1)
		TrailManager.CreateTrail(player, player.Character)
	end
end

function TrailManager.CreateTrail(player, character)
	if not character then return end

	local data = DataManager.GetPlayerData(player)
	if not data then return end

	local totalSummits = data.TotalSummits or 0

	-- Tentukan warna trail berdasarkan milestone
	local trailColor = TrailManager.GetTrailColor(totalSummits)
	if not trailColor then return end -- Belum unlock trail

	-- Remove existing trail
	TrailManager.RemoveTrail(player)

	-- Buat attachments
	local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
	local head = character:FindFirstChild("Head")
	if not humanoidRootPart or not head then return end

	local attachment0 = Instance.new("Attachment")
	attachment0.Name = "TrailAttach0"
	attachment0.Position = Vector3.new(0, 0.5, 0)
	attachment0.Parent = head

	local attachment1 = Instance.new("Attachment")
	attachment1.Name = "TrailAttach1"
	attachment1.Position = Vector3.new(0, -0.5, 0)
	attachment1.Parent = humanoidRootPart

	-- Buat trail
	local trail = Instance.new("Trail")
	trail.Name = "SummitTrail"
	trail.Attachment0 = attachment0
	trail.Attachment1 = attachment1
	trail.Color = trailColor
	trail.Lifetime = Config.TrailLifetime
	trail.MinLength = 0.1
	trail.MaxLength = 5
	trail.Transparency = NumberSequence.new{
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.5, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	}
	trail.WidthScale = NumberSequence.new{
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0.3),
	}
	trail.LightEmission = 0.5
	trail.FaceCamera = true
	trail.Parent = character

	PlayerTrails[player.UserId] = trail
end

function TrailManager.GetTrailColor(totalSummits)
	-- Cari milestone tertinggi yang sudah dicapai
	local bestColor = nil
	local bestMilestone = 0

	for milestone, color in pairs(Config.TrailColors) do
		if totalSummits >= milestone and milestone > bestMilestone then
			bestColor = color
			bestMilestone = milestone
		end
	end

	return bestColor
end

function TrailManager.RemoveTrail(player)
	local userId = player.UserId
	local character = player.Character

	if PlayerTrails[userId] then
		PlayerTrails[userId]:Destroy()
		PlayerTrails[userId] = nil
	end

	if character then
		-- Cleanup attachments
		local head = character:FindFirstChild("Head")
		if head then
			local attach = head:FindFirstChild("TrailAttach0")
			if attach then attach:Destroy() end
		end

		local hrp = character:FindFirstChild("HumanoidRootPart")
		if hrp then
			local attach = hrp:FindFirstChild("TrailAttach1")
			if attach then attach:Destroy() end
		end

		-- Remove trail
		local trail = character:FindFirstChild("SummitTrail")
		if trail then trail:Destroy() end
	end
end

function TrailManager.UpdateTrail(player)
	-- Dipanggil setelah summit untuk update warna trail
	if not Config.TrailEnabled then return end

	local character = player.Character
	if character then
		TrailManager.CreateTrail(player, character)
	end
end

return TrailManager
