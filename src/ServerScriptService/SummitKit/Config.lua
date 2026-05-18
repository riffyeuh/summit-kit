--[[
	Summit Kit - Configuration Module
	Konfigurasi utama untuk semua sistem dalam Summit Kit
]]

local Config = {}

-- === DATA STORE ===
Config.DataStoreKey = "SummitKitData_v1"

-- === CHECKPOINT ===
Config.CheckpointFolder = "Checkpoints" -- Nama folder di Workspace
Config.CheckpointColor = Color3.fromRGB(0, 255, 127) -- Warna saat aktif
Config.CheckpointInactiveColor = Color3.fromRGB(150, 150, 150) -- Warna default

-- === SUMMIT ===
Config.SummitPartName = "SummitPart" -- Nama part di puncak gunung
Config.SummitRewardCoins = 100 -- Koin reward per summit
Config.SummitCooldown = 5 -- Cooldown (detik) sebelum bisa summit lagi
Config.TeleportToStartOnSummit = true -- Teleport ke start setelah summit

-- === COIL (Speed Boost) ===
Config.Coils = {
	["SpeedCoil"] = {
		WalkSpeed = 32,
		Name = "Speed Coil",
		Color = Color3.fromRGB(0, 170, 255),
	},
	["SuperSpeedCoil"] = {
		WalkSpeed = 50,
		Name = "Super Speed Coil",
		Color = Color3.fromRGB(255, 85, 0),
	},
	["MegaSpeedCoil"] = {
		WalkSpeed = 75,
		Name = "Mega Speed Coil",
		Color = Color3.fromRGB(255, 0, 200),
	},
	["GravityCoil"] = {
		WalkSpeed = 16,
		JumpPower = 100,
		Name = "Gravity Coil",
		Color = Color3.fromRGB(170, 0, 255),
	},
}

-- === LEADERBOARD ===
Config.LeaderboardRefreshRate = 30 -- Refresh setiap 30 detik
Config.LeaderboardMaxEntries = 100 -- Maksimal entry di leaderboard
Config.LeaderboardTitle = "🏔️ Top Summiteers"

-- === REBIRTH ===
Config.RebirthCost = 10 -- Jumlah summit yang diperlukan untuk rebirth
Config.RebirthSpeedBonus = 2 -- Bonus WalkSpeed per rebirth
Config.MaxRebirths = 50 -- Maksimal rebirth

-- === TRAIL ===
Config.TrailEnabled = true
Config.TrailLifetime = 1
Config.TrailColors = {
	[1] = ColorSequence.new(Color3.fromRGB(255, 255, 255)),
	[5] = ColorSequence.new(Color3.fromRGB(0, 255, 127)),
	[10] = ColorSequence.new(Color3.fromRGB(255, 215, 0)),
	[25] = ColorSequence.new(Color3.fromRGB(255, 0, 100)),
	[50] = ColorSequence.new(Color3.fromRGB(170, 0, 255)),
}

-- === GUI ===
Config.StageDisplayEnabled = true
Config.ShowSummitNotification = true

-- === SPAWN ===
Config.SpawnLocation = Vector3.new(0, 5, 0) -- Posisi spawn default

return Config
