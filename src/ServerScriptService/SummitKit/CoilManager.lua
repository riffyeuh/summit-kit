--[[
	Summit Kit - Coil Manager
	Mengelola sistem coil (speed boost items)
	Coil di-pickup dari giver parts di map dan memberikan boost kecepatan
	Coil types: Speed, Super Speed, Mega Speed, Gravity
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ServerStorage = game:GetService("ServerStorage")

local CoilManager = {}

local Config
local Remotes
local CoilGivers = {} -- Part yang memberikan coil saat disentuh

function CoilManager.Init(config, remotes)
	Config = config
	Remotes = remotes

	-- Setup coil tools di ServerStorage
	CoilManager.CreateCoilTools()

	-- Cari coil giver parts di Workspace
	CoilManager.SetupCoilGivers()

	-- Listen for equip events
	if Remotes:FindFirstChild("CoilEquipped") then
		Remotes.CoilEquipped.OnServerEvent:Connect(function(player, coilName)
			CoilManager.EquipCoil(player, coilName)
		end)
	end

	print("[CoilManager] Initialized")
end

function CoilManager.CreateCoilTools()
	-- Buat folder untuk coil tools
	local coilFolder = ServerStorage:FindFirstChild("CoilTools")
	if not coilFolder then
		coilFolder = Instance.new("Folder")
		coilFolder.Name = "CoilTools"
		coilFolder.Parent = ServerStorage
	end

	-- Buat tool untuk setiap coil type
	for coilId, coilData in pairs(Config.Coils) do
		if not coilFolder:FindFirstChild(coilId) then
			local tool = Instance.new("Tool")
			tool.Name = coilId
			tool.CanBeDropped = false
			tool.RequiresHandle = true

			-- Handle (visual part dari coil)
			local handle = Instance.new("Part")
			handle.Name = "Handle"
			handle.Size = Vector3.new(1, 1, 3)
			handle.Color = coilData.Color
			handle.Material = Enum.Material.Neon
			handle.Parent = tool

			-- Mesh untuk coil look
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Cylinder
			mesh.Scale = Vector3.new(1, 1, 1)
			mesh.Parent = handle

			-- Script inside tool
			local toolScript = Instance.new("Script")
			toolScript.Name = "CoilScript"
			toolScript.Source = CoilManager.GenerateCoilScript(coilId, coilData)
			toolScript.Parent = tool

			tool.Parent = coilFolder
		end
	end
end

function CoilManager.GenerateCoilScript(coilId, coilData)
	local walkSpeed = coilData.WalkSpeed or 16
	local jumpPower = coilData.JumpPower or 50

	return string.format([[
-- Coil Script: %s
local tool = script.Parent
local DEFAULT_WALK_SPEED = 16
local DEFAULT_JUMP_POWER = 50

tool.Equipped:Connect(function()
	local character = tool.Parent
	if not character then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = %d
		humanoid.JumpPower = %d
	end
end)

tool.Unequipped:Connect(function()
	local character = tool.Parent
	if not character then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = DEFAULT_WALK_SPEED
		humanoid.JumpPower = DEFAULT_JUMP_POWER
	end
end)
]], coilData.Name, walkSpeed, jumpPower)
end

function CoilManager.SetupCoilGivers()
	-- Cari folder "CoilGivers" di Workspace
	local folder = Workspace:FindFirstChild("CoilGivers")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "CoilGivers"
		folder.Parent = Workspace
		warn("[CoilManager] CoilGivers folder not found, created empty folder")
		return
	end

	-- Setup setiap giver part
	-- Naming convention: part harus punya StringValue "CoilType" dengan value = coilId
	for _, part in ipairs(folder:GetChildren()) do
		if part:IsA("BasePart") then
			local coilTypeValue = part:FindFirstChild("CoilType")
			local coilId = coilTypeValue and coilTypeValue.Value or part.Name

			if Config.Coils[coilId] then
				-- Setup visual
				part.Color = Config.Coils[coilId].Color
				part.Material = Enum.Material.Neon
				part.CanCollide = false
				part.Anchored = true

				-- Floating animation
				CoilManager.AnimateGiver(part)

				-- Touch detection
				part.Touched:Connect(function(hit)
					local player = Players:GetPlayerFromCharacter(hit.Parent)
					if player then
						CoilManager.GiveCoil(player, coilId)
					end
				end)

				-- Label
				CoilManager.AddGiverLabel(part, coilId)

				table.insert(CoilGivers, {Part = part, CoilId = coilId})
			end
		end
	end
end

function CoilManager.AnimateGiver(part)
	task.spawn(function()
		local originalY = part.Position.Y
		local time = 0
		while part and part.Parent do
			time = time + 0.03
			part.CFrame = CFrame.new(
				part.Position.X,
				originalY + math.sin(time * 2) * 0.5,
				part.Position.Z
			) * CFrame.Angles(0, time, 0)
			task.wait(0.03)
		end
	end)
end

function CoilManager.AddGiverLabel(part, coilId)
	local coilData = Config.Coils[coilId]
	if not coilData then return end

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.new(4, 0, 1.5, 0)
	billboard.StudsOffset = Vector3.new(0, 3, 0)
	billboard.AlwaysOnTop = false
	billboard.Parent = part

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.TextColor3 = coilData.Color
	label.Text = coilData.Name
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextStrokeTransparency = 0.5
	label.Parent = billboard
end

function CoilManager.GiveCoil(player, coilId)
	local coilData = Config.Coils[coilId]
	if not coilData then return end

	local backpack = player:FindFirstChild("Backpack")
	if not backpack then return end

	-- Cek apakah sudah punya coil ini
	local existingTool = backpack:FindFirstChild(coilId) or
		(player.Character and player.Character:FindFirstChild(coilId))
	if existingTool then return end -- Sudah punya

	-- Remove coil lain (hanya boleh 1 coil aktif)
	CoilManager.RemoveAllCoils(player)

	-- Clone coil dari ServerStorage
	local coilFolder = ServerStorage:FindFirstChild("CoilTools")
	if coilFolder then
		local coilTool = coilFolder:FindFirstChild(coilId)
		if coilTool then
			local clone = coilTool:Clone()
			clone.Parent = backpack
		end
	end

	-- Notify
	if Remotes:FindFirstChild("NotifyPlayer") then
		Remotes.NotifyPlayer:FireClient(player, {
			Title = "Coil Equipped!",
			Text = "Kamu mendapatkan " .. coilData.Name .. "!",
			Duration = 3,
			Color = coilData.Color,
		})
	end

	print("[CoilManager]", player.Name, "received", coilData.Name)
end

function CoilManager.RemoveAllCoils(player)
	local backpack = player:FindFirstChild("Backpack")
	local character = player.Character

	for coilId, _ in pairs(Config.Coils) do
		if backpack then
			local tool = backpack:FindFirstChild(coilId)
			if tool then tool:Destroy() end
		end
		if character then
			local tool = character:FindFirstChild(coilId)
			if tool then tool:Destroy() end
		end
	end
end

function CoilManager.EquipCoil(player, coilId)
	-- Dipanggil dari client via RemoteEvent
	CoilManager.GiveCoil(player, coilId)
end

function CoilManager.SetupPlayer(player)
	-- Restore coil saat respawn
	player.CharacterAdded:Connect(function()
		-- Coil akan otomatis kembali via Backpack system Roblox
	end)
end

return CoilManager
