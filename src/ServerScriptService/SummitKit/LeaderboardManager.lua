--[[
	Summit Kit - Leaderboard Manager
	Mengelola leaderboard fisik (SurfaceGui) dan global ranking
	Menampilkan top summiteers di in-game board
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local LeaderboardManager = {}

local Config
local Remotes
local DataManager
local LeaderboardPart -- Part fisik di game

function LeaderboardManager.Init(config, remotes, dataManager)
	Config = config
	Remotes = remotes
	DataManager = dataManager

	-- Cari atau buat leaderboard part
	LeaderboardManager.SetupPhysicalBoard()

	-- Start refresh loop
	task.spawn(function()
		while true do
			LeaderboardManager.RefreshLeaderboard()
			task.wait(Config.LeaderboardRefreshRate)
		end
	end)

	print("[LeaderboardManager] Initialized")
end

function LeaderboardManager.SetupPhysicalBoard()
	-- Cari part bernama "LeaderboardPart" di Workspace
	LeaderboardPart = Workspace:FindFirstChild("LeaderboardPart")

	if not LeaderboardPart then
		-- Buat part leaderboard otomatis
		LeaderboardPart = Instance.new("Part")
		LeaderboardPart.Name = "LeaderboardPart"
		LeaderboardPart.Size = Vector3.new(12, 8, 1)
		LeaderboardPart.Position = Vector3.new(10, 8, -10)
		LeaderboardPart.Anchored = true
		LeaderboardPart.CanCollide = false
		LeaderboardPart.Material = Enum.Material.SmoothPlastic
		LeaderboardPart.Color = Color3.fromRGB(30, 30, 30)
		LeaderboardPart.Parent = Workspace
	end

	-- Buat SurfaceGui
	local existingGui = LeaderboardPart:FindFirstChild("LeaderboardGui")
	if existingGui then existingGui:Destroy() end

	local surfaceGui = Instance.new("SurfaceGui")
	surfaceGui.Name = "LeaderboardGui"
	surfaceGui.Face = Enum.NormalId.Front
	surfaceGui.Parent = LeaderboardPart

	-- Title
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Size = UDim2.new(1, 0, 0.12, 0)
	title.Position = UDim2.new(0, 0, 0, 0)
	title.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	title.TextColor3 = Color3.fromRGB(255, 215, 0)
	title.Text = Config.LeaderboardTitle
	title.TextScaled = true
	title.Font = Enum.Font.GothamBold
	title.Parent = surfaceGui

	-- Container untuk entries
	local container = Instance.new("ScrollingFrame")
	container.Name = "EntriesContainer"
	container.Size = UDim2.new(1, 0, 0.88, 0)
	container.Position = UDim2.new(0, 0, 0.12, 0)
	container.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
	container.BorderSizePixel = 0
	container.ScrollBarThickness = 0
	container.Parent = surfaceGui

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 2)
	layout.Parent = container
end

function LeaderboardManager.RefreshLeaderboard()
	-- Ambil data dari semua pemain online + DataStore
	local entries = {}

	-- Pertama, ambil dari pemain online
	for _, player in ipairs(Players:GetPlayers()) do
		local data = DataManager.GetPlayerData(player)
		if data then
			table.insert(entries, {
				Name = player.Name,
				Summits = data.TotalSummits or data.Summits or 0,
				Rebirths = data.Rebirths or 0,
			})
		end
	end

	-- Juga coba ambil dari OrderedDataStore
	local globalTop = DataManager.GetTopPlayers("TotalSummits", Config.LeaderboardMaxEntries)
	for _, entry in ipairs(globalTop) do
		-- Cek apakah sudah ada di entries (dari online players)
		local found = false
		local playerName = entry.Key

		-- Convert UserId ke nama
		local success, name = pcall(function()
			return Players:GetNameFromUserIdAsync(tonumber(entry.Key))
		end)
		if success then
			playerName = name
		end

		for _, existing in ipairs(entries) do
			if existing.Name == playerName then
				found = true
				-- Update jika data global lebih tinggi
				if entry.Value > existing.Summits then
					existing.Summits = entry.Value
				end
				break
			end
		end

		if not found then
			table.insert(entries, {
				Name = playerName,
				Summits = entry.Value,
				Rebirths = 0,
			})
		end
	end

	-- Sort by summits (descending)
	table.sort(entries, function(a, b)
		return a.Summits > b.Summits
	end)

	-- Update physical board
	LeaderboardManager.UpdateBoard(entries)

	-- Fire ke semua client untuk update GUI leaderboard
	if Remotes:FindFirstChild("LeaderboardUpdate") then
		Remotes:FindFirstChild("LeaderboardUpdate"):FireAllClients(entries)
	end
end

function LeaderboardManager.UpdateBoard(entries)
	if not LeaderboardPart then return end

	local gui = LeaderboardPart:FindFirstChild("LeaderboardGui")
	if not gui then return end

	local container = gui:FindFirstChild("EntriesContainer")
	if not container then return end

	-- Clear existing entries
	for _, child in ipairs(container:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	-- Buat entries (max 10 untuk physical board)
	local maxDisplay = math.min(#entries, 10)
	for i = 1, maxDisplay do
		local entry = entries[i]
		local frame = Instance.new("Frame")
		frame.Name = "Entry_" .. i
		frame.Size = UDim2.new(1, -4, 0, 28)
		frame.LayoutOrder = i
		frame.BackgroundColor3 = i % 2 == 0 and Color3.fromRGB(35, 35, 35) or Color3.fromRGB(40, 40, 40)
		frame.BorderSizePixel = 0
		frame.Parent = container

		-- Rank medal colors
		local rankColor = Color3.fromRGB(200, 200, 200)
		if i == 1 then rankColor = Color3.fromRGB(255, 215, 0)
		elseif i == 2 then rankColor = Color3.fromRGB(192, 192, 192)
		elseif i == 3 then rankColor = Color3.fromRGB(205, 127, 50)
		end

		-- Rank number
		local rank = Instance.new("TextLabel")
		rank.Size = UDim2.new(0.1, 0, 1, 0)
		rank.Position = UDim2.new(0, 0, 0, 0)
		rank.BackgroundTransparency = 1
		rank.TextColor3 = rankColor
		rank.Text = "#" .. i
		rank.TextScaled = true
		rank.Font = Enum.Font.GothamBold
		rank.Parent = frame

		-- Player name
		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.new(0.55, 0, 1, 0)
		nameLabel.Position = UDim2.new(0.12, 0, 0, 0)
		nameLabel.BackgroundTransparency = 1
		nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		nameLabel.Text = entry.Name
		nameLabel.TextScaled = true
		nameLabel.TextXAlignment = Enum.TextXAlignment.Left
		nameLabel.Font = Enum.Font.Gotham
		nameLabel.Parent = frame

		-- Summits count
		local summitsLabel = Instance.new("TextLabel")
		summitsLabel.Size = UDim2.new(0.3, 0, 1, 0)
		summitsLabel.Position = UDim2.new(0.68, 0, 0, 0)
		summitsLabel.BackgroundTransparency = 1
		summitsLabel.TextColor3 = Color3.fromRGB(0, 255, 127)
		summitsLabel.Text = tostring(entry.Summits) .. " 🏔️"
		summitsLabel.TextScaled = true
		summitsLabel.Font = Enum.Font.GothamBold
		summitsLabel.Parent = frame
	end
end

return LeaderboardManager
