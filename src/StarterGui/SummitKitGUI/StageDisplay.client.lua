--[[
	Summit Kit - Stage Display GUI (Client)
	Menampilkan stage/checkpoint saat ini di layar pemain
	Juga menampilkan notifikasi dan summit celebration
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Tunggu remotes
local remotes = ReplicatedStorage:WaitForChild("SummitKitRemotes")
local updateStageEvent = remotes:WaitForChild("UpdateStageGUI")
local notifyEvent = remotes:WaitForChild("NotifyPlayer")
local summitEvent = remotes:WaitForChild("SummitReached")
local checkpointEvent = remotes:WaitForChild("CheckpointReached")
local rebirthEvent = remotes:WaitForChild("RebirthRequested")

-- ===========================
-- CREATE MAIN GUI
-- ===========================

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "SummitKitDisplay"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- === STAGE DISPLAY (Top Center) ===
local stageFrame = Instance.new("Frame")
stageFrame.Name = "StageFrame"
stageFrame.Size = UDim2.new(0, 200, 0, 50)
stageFrame.Position = UDim2.new(0.5, -100, 0, 10)
stageFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
stageFrame.BackgroundTransparency = 0.3
stageFrame.BorderSizePixel = 0
stageFrame.Parent = screenGui

local stageCorner = Instance.new("UICorner")
stageCorner.CornerRadius = UDim.new(0, 12)
stageCorner.Parent = stageFrame

local stageLabel = Instance.new("TextLabel")
stageLabel.Name = "StageLabel"
stageLabel.Size = UDim2.new(1, 0, 1, 0)
stageLabel.BackgroundTransparency = 1
stageLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
stageLabel.Text = "Stage: 1"
stageLabel.TextScaled = true
stageLabel.Font = Enum.Font.GothamBold
stageLabel.Parent = stageFrame

local stageStroke = Instance.new("UIStroke")
stageStroke.Color = Color3.fromRGB(0, 255, 127)
stageStroke.Thickness = 2
stageStroke.Parent = stageFrame

-- === NOTIFICATION CONTAINER (Right Side) ===
local notifContainer = Instance.new("Frame")
notifContainer.Name = "NotifContainer"
notifContainer.Size = UDim2.new(0, 300, 1, 0)
notifContainer.Position = UDim2.new(1, -310, 0, 0)
notifContainer.BackgroundTransparency = 1
notifContainer.Parent = screenGui

local notifLayout = Instance.new("UIListLayout")
notifLayout.SortOrder = Enum.SortOrder.LayoutOrder
notifLayout.Padding = UDim.new(0, 5)
notifLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
notifLayout.Parent = notifContainer

-- === SUMMIT CELEBRATION OVERLAY ===
local celebrationFrame = Instance.new("Frame")
celebrationFrame.Name = "CelebrationFrame"
celebrationFrame.Size = UDim2.new(1, 0, 1, 0)
celebrationFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
celebrationFrame.BackgroundTransparency = 1
celebrationFrame.Visible = false
celebrationFrame.ZIndex = 10
celebrationFrame.Parent = screenGui

local celebrationTitle = Instance.new("TextLabel")
celebrationTitle.Name = "Title"
celebrationTitle.Size = UDim2.new(1, 0, 0.3, 0)
celebrationTitle.Position = UDim2.new(0, 0, 0.2, 0)
celebrationTitle.BackgroundTransparency = 1
celebrationTitle.TextColor3 = Color3.fromRGB(255, 215, 0)
celebrationTitle.Text = "SUMMIT!"
celebrationTitle.TextScaled = true
celebrationTitle.Font = Enum.Font.GothamBold
celebrationTitle.TextStrokeTransparency = 0
celebrationTitle.ZIndex = 11
celebrationTitle.Parent = celebrationFrame

local celebrationInfo = Instance.new("TextLabel")
celebrationInfo.Name = "Info"
celebrationInfo.Size = UDim2.new(0.8, 0, 0.15, 0)
celebrationInfo.Position = UDim2.new(0.1, 0, 0.55, 0)
celebrationInfo.BackgroundTransparency = 1
celebrationInfo.TextColor3 = Color3.fromRGB(255, 255, 255)
celebrationInfo.Text = ""
celebrationInfo.TextScaled = true
celebrationInfo.Font = Enum.Font.Gotham
celebrationInfo.ZIndex = 11
celebrationInfo.Parent = celebrationFrame

-- === REBIRTH BUTTON (Bottom Left) ===
local rebirthButton = Instance.new("TextButton")
rebirthButton.Name = "RebirthButton"
rebirthButton.Size = UDim2.new(0, 150, 0, 45)
rebirthButton.Position = UDim2.new(0, 15, 1, -60)
rebirthButton.BackgroundColor3 = Color3.fromRGB(170, 0, 255)
rebirthButton.TextColor3 = Color3.fromRGB(255, 255, 255)
rebirthButton.Text = "🔄 REBIRTH"
rebirthButton.TextScaled = true
rebirthButton.Font = Enum.Font.GothamBold
rebirthButton.BorderSizePixel = 0
rebirthButton.Parent = screenGui

local rebirthCorner = Instance.new("UICorner")
rebirthCorner.CornerRadius = UDim.new(0, 10)
rebirthCorner.Parent = rebirthButton

local rebirthStroke = Instance.new("UIStroke")
rebirthStroke.Color = Color3.fromRGB(200, 100, 255)
rebirthStroke.Thickness = 2
rebirthStroke.Parent = rebirthButton

-- ===========================
-- FUNCTIONS
-- ===========================

local function createNotification(data)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 0, 60)
	frame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	frame.BackgroundTransparency = 0.2
	frame.BorderSizePixel = 0
	frame.ClipsDescendants = true

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = data.Color or Color3.fromRGB(0, 255, 127)
	stroke.Thickness = 2
	stroke.Parent = frame

	-- Title
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -10, 0.45, 0)
	title.Position = UDim2.new(0, 5, 0, 2)
	title.BackgroundTransparency = 1
	title.TextColor3 = data.Color or Color3.fromRGB(255, 255, 255)
	title.Text = data.Title or "Notification"
	title.TextScaled = true
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Font = Enum.Font.GothamBold
	title.Parent = frame

	-- Text
	local text = Instance.new("TextLabel")
	text.Size = UDim2.new(1, -10, 0.5, 0)
	text.Position = UDim2.new(0, 5, 0.45, 0)
	text.BackgroundTransparency = 1
	text.TextColor3 = Color3.fromRGB(200, 200, 200)
	text.Text = data.Text or ""
	text.TextScaled = true
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.Font = Enum.Font.Gotham
	text.Parent = frame

	frame.Parent = notifContainer

	-- Animate in
	frame.Position = UDim2.new(1, 0, 0, 0)
	local tweenIn = TweenService:Create(frame, TweenInfo.new(0.3, Enum.EasingStyle.Back), {
		Position = UDim2.new(0, 0, 0, 0)
	})
	tweenIn:Play()

	-- Auto remove
	local duration = data.Duration or 3
	task.delay(duration, function()
		local tweenOut = TweenService:Create(frame, TweenInfo.new(0.3), {
			Position = UDim2.new(1, 50, 0, 0),
			BackgroundTransparency = 1,
		})
		tweenOut:Play()
		tweenOut.Completed:Connect(function()
			frame:Destroy()
		end)
	end)
end

local function showSummitCelebration(data)
	celebrationFrame.Visible = true
	celebrationFrame.BackgroundTransparency = 0.5

	celebrationInfo.Text = string.format(
		"Summit #%d | +%d Coins | Time: %ds | Best: %ds",
		data.TotalSummits or 1,
		data.CoinsEarned or 0,
		data.TimeTaken or 0,
		data.BestTime or 0
	)

	-- Animate title
	celebrationTitle.TextTransparency = 1
	local titleTween = TweenService:Create(celebrationTitle, TweenInfo.new(0.5, Enum.EasingStyle.Back), {
		TextTransparency = 0,
	})
	titleTween:Play()

	-- Fade out after 3 seconds
	task.delay(3, function()
		local fadeOut = TweenService:Create(celebrationFrame, TweenInfo.new(1), {
			BackgroundTransparency = 1,
		})
		local titleFade = TweenService:Create(celebrationTitle, TweenInfo.new(1), {
			TextTransparency = 1,
		})
		local infoFade = TweenService:Create(celebrationInfo, TweenInfo.new(1), {
			TextTransparency = 1,
		})

		fadeOut:Play()
		titleFade:Play()
		infoFade:Play()

		fadeOut.Completed:Connect(function()
			celebrationFrame.Visible = false
			celebrationTitle.TextTransparency = 0
			celebrationInfo.TextTransparency = 0
		end)
	end)
end

local function updateStageDisplay(stage)
	stageLabel.Text = "Stage: " .. tostring(stage)

	-- Flash effect
	local flashTween = TweenService:Create(stageStroke, TweenInfo.new(0.2), {
		Color = Color3.fromRGB(255, 255, 0)
	})
	flashTween:Play()
	flashTween.Completed:Connect(function()
		local revertTween = TweenService:Create(stageStroke, TweenInfo.new(0.5), {
			Color = Color3.fromRGB(0, 255, 127)
		})
		revertTween:Play()
	end)
end

-- ===========================
-- EVENT CONNECTIONS
-- ===========================

updateStageEvent.OnClientEvent:Connect(function(stage)
	updateStageDisplay(stage)
end)

notifyEvent.OnClientEvent:Connect(function(data)
	createNotification(data)
end)

summitEvent.OnClientEvent:Connect(function(data)
	showSummitCelebration(data)
end)

checkpointEvent.OnClientEvent:Connect(function(stage)
	updateStageDisplay(stage)
	createNotification({
		Title = "✅ Checkpoint!",
		Text = "Stage " .. stage .. " reached!",
		Duration = 2,
		Color = Color3.fromRGB(0, 255, 127),
	})
end)

-- Rebirth button
rebirthButton.MouseButton1Click:Connect(function()
	rebirthEvent:FireServer()
end)

-- Hover effect for rebirth button
rebirthButton.MouseEnter:Connect(function()
	TweenService:Create(rebirthButton, TweenInfo.new(0.2), {
		BackgroundColor3 = Color3.fromRGB(200, 50, 255),
		Size = UDim2.new(0, 155, 0, 48),
	}):Play()
end)

rebirthButton.MouseLeave:Connect(function()
	TweenService:Create(rebirthButton, TweenInfo.new(0.2), {
		BackgroundColor3 = Color3.fromRGB(170, 0, 255),
		Size = UDim2.new(0, 150, 0, 45),
	}):Play()
end)

print("[SummitKit GUI] Client GUI loaded!")
