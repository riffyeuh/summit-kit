--[[
	Summit Kit - Main Initialization Script
	Server-side entry point yang menginisialisasi semua sistem
]]

local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Load modules
local SummitKit = ServerScriptService:WaitForChild("SummitKit")
local Config = require(SummitKit:WaitForChild("Config"))
local DataManager = require(SummitKit:WaitForChild("DataManager"))
local CheckpointManager = require(SummitKit:WaitForChild("CheckpointManager"))
local SummitManager = require(SummitKit:WaitForChild("SummitManager"))
local CoilManager = require(SummitKit:WaitForChild("CoilManager"))
local LeaderboardManager = require(SummitKit:WaitForChild("LeaderboardManager"))
local RebirthManager = require(SummitKit:WaitForChild("RebirthManager"))
local TrailManager = require(SummitKit:WaitForChild("TrailManager"))

-- Setup RemoteEvents
local function setupRemotes()
	local remotesFolder = Instance.new("Folder")
	remotesFolder.Name = "SummitKitRemotes"
	remotesFolder.Parent = ReplicatedStorage

	local events = {
		"CheckpointReached",
		"SummitReached",
		"CoilEquipped",
		"RebirthRequested",
		"UpdateStageGUI",
		"NotifyPlayer",
		"LeaderboardUpdate",
	}

	for _, eventName in ipairs(events) do
		local remote = Instance.new("RemoteEvent")
		remote.Name = eventName
		remote.Parent = remotesFolder
	end

	-- RemoteFunctions
	local getDataFunc = Instance.new("RemoteFunction")
	getDataFunc.Name = "GetPlayerData"
	getDataFunc.Parent = remotesFolder

	return remotesFolder
end

-- Initialize
print("[Summit Kit] Initializing...")

local remotes = setupRemotes()

-- Init systems
DataManager.Init(Config)
CheckpointManager.Init(Config, remotes)
SummitManager.Init(Config, remotes, DataManager, CheckpointManager)
CoilManager.Init(Config, remotes)
LeaderboardManager.Init(Config, remotes, DataManager)
RebirthManager.Init(Config, remotes, DataManager)
TrailManager.Init(Config, remotes, DataManager)

-- Player connection
Players.PlayerAdded:Connect(function(player)
	DataManager.LoadPlayerData(player)
	CheckpointManager.SetupPlayer(player)
	CoilManager.SetupPlayer(player)
	TrailManager.SetupPlayer(player)

	-- Update stage GUI
	task.wait(1)
	local data = DataManager.GetPlayerData(player)
	if data then
		remotes:FindFirstChild("UpdateStageGUI"):FireClient(player, data.CurrentStage or 1)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	DataManager.SavePlayerData(player)
	DataManager.CleanupPlayer(player)
end)

-- Auto-save
task.spawn(function()
	while true do
		task.wait(60)
		DataManager.SaveAllPlayers()
	end
end)

-- GetPlayerData RemoteFunction
remotes:FindFirstChild("GetPlayerData").OnServerInvoke = function(player)
	return DataManager.GetPlayerData(player)
end

print("[Summit Kit] All systems initialized! ✅")
