--[[
	Summit Kit - Data Manager
	Mengelola penyimpanan data pemain menggunakan DataStoreService
	Menyimpan: Summits, Coins, Stage, Rebirths, dll.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local DataManager = {}

local Config
local PlayerData = {} -- Cache data di memory
local DataStore

local DEFAULT_DATA = {
	Summits = 0,
	Coins = 0,
	CurrentStage = 1,
	Rebirths = 0,
	TotalSummits = 0, -- Total sepanjang waktu (tidak reset saat rebirth)
	PlayTime = 0,
	BestTime = 0, -- Waktu tercepat summit (detik)
	CoilOwned = {},
	TrailUnlocked = {},
	JoinDate = 0,
}

function DataManager.Init(config)
	Config = config
	DataStore = DataStoreService:GetDataStore(Config.DataStoreKey)
	print("[DataManager] Initialized with DataStore:", Config.DataStoreKey)
end

function DataManager.LoadPlayerData(player)
	local userId = player.UserId
	local key = "Player_" .. tostring(userId)

	local success, data = pcall(function()
		return DataStore:GetAsync(key)
	end)

	if success and data then
		PlayerData[userId] = data
		print("[DataManager] Loaded data for", player.Name)
	else
		-- New player, use default data
		local newData = {}
		for k, v in pairs(DEFAULT_DATA) do
			if type(v) == "table" then
				newData[k] = {}
			else
				newData[k] = v
			end
		end
		newData.JoinDate = os.time()
		PlayerData[userId] = newData
		print("[DataManager] Created new data for", player.Name)
	end

	-- Setup leaderstats
	DataManager.SetupLeaderstats(player)
end

function DataManager.SetupLeaderstats(player)
	local userId = player.UserId
	local data = PlayerData[userId]
	if not data then return end

	-- Leaderstats folder
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	-- Summits
	local summits = Instance.new("IntValue")
	summits.Name = "Summits"
	summits.Value = data.Summits or 0
	summits.Parent = leaderstats

	-- Coins
	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Value = data.Coins or 0
	coins.Parent = leaderstats

	-- Rebirths
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Value = data.Rebirths or 0
	rebirths.Parent = leaderstats

	-- Stage (tidak di leaderstats, tapi di player)
	local stage = Instance.new("IntValue")
	stage.Name = "Stage"
	stage.Value = data.CurrentStage or 1
	stage.Parent = player
end

function DataManager.GetPlayerData(player)
	return PlayerData[player.UserId]
end

function DataManager.SetPlayerData(player, key, value)
	local userId = player.UserId
	if PlayerData[userId] then
		PlayerData[userId][key] = value

		-- Update leaderstats jika ada
		local leaderstats = player:FindFirstChild("leaderstats")
		if leaderstats then
			local stat = leaderstats:FindFirstChild(key)
			if stat then
				stat.Value = value
			end
		end

		-- Update Stage value
		if key == "CurrentStage" then
			local stageVal = player:FindFirstChild("Stage")
			if stageVal then
				stageVal.Value = value
			end
		end
	end
end

function DataManager.IncrementStat(player, key, amount)
	local userId = player.UserId
	amount = amount or 1
	if PlayerData[userId] then
		local current = PlayerData[userId][key] or 0
		PlayerData[userId][key] = current + amount

		-- Update leaderstats
		local leaderstats = player:FindFirstChild("leaderstats")
		if leaderstats then
			local stat = leaderstats:FindFirstChild(key)
			if stat then
				stat.Value = PlayerData[userId][key]
			end
		end
	end
end

function DataManager.SavePlayerData(player)
	local userId = player.UserId
	local data = PlayerData[userId]
	if not data then return end

	local key = "Player_" .. tostring(userId)

	local success, err = pcall(function()
		DataStore:SetAsync(key, data)
	end)

	if success then
		print("[DataManager] Saved data for", player.Name)
	else
		warn("[DataManager] Failed to save data for", player.Name, ":", err)
	end
end

function DataManager.SaveAllPlayers()
	for _, player in ipairs(Players:GetPlayers()) do
		DataManager.SavePlayerData(player)
	end
end

function DataManager.CleanupPlayer(player)
	local userId = player.UserId
	PlayerData[userId] = nil
end

-- Get sorted data for leaderboard
function DataManager.GetTopPlayers(statName, limit)
	limit = limit or 100
	local sortedData = {}

	-- Try OrderedDataStore for global leaderboard
	local success, store = pcall(function()
		return DataStoreService:GetOrderedDataStore("SummitKit_" .. statName)
	end)

	if success and store then
		local pages = store:GetSortedAsync(false, limit)
		local topPage = pages:GetCurrentPage()

		for rank, entry in ipairs(topPage) do
			table.insert(sortedData, {
				Key = entry.key,
				Value = entry.value,
				Rank = rank,
			})
		end
	end

	return sortedData
end

-- Update ordered data store (untuk leaderboard global)
function DataManager.UpdateOrderedStore(player, statName, value)
	local success, store = pcall(function()
		return DataStoreService:GetOrderedDataStore("SummitKit_" .. statName)
	end)

	if success and store then
		pcall(function()
			store:SetAsync(tostring(player.UserId), value)
		end)
	end
end

return DataManager
