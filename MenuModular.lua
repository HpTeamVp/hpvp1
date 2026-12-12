--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

local AutoSelfRevive = {}

AutoSelfRevive.Enabled = true
AutoSelfRevive.CheckInterval = 0.25
AutoSelfRevive.ReviveCooldown = 1.5

local localPlayer = Players.LocalPlayer
local isRunning = false
local isProcessingRevive = false
local lastReviveAttempt = 0
local updateToggleUi: (() -> ())? = nil

local function getRemoteEventsFolder(): Instance?
	return ReplicatedStorage:FindFirstChild("RemoteEvents")
end

local function getRequestStartDraggingItemRemote(): RemoteEvent?
	local remotes = getRemoteEventsFolder()
	if not remotes then
		return nil
	end
	local remote = remotes:FindFirstChild("RequestStartDraggingItem")
	if remote and remote:IsA("RemoteEvent") then
		return remote
	end
	return nil
end

local function getRequestHotbarItemRemote(): RemoteFunction?
	local remotes = getRemoteEventsFolder()
	if not remotes then
		return nil
	end
	local remote = remotes:FindFirstChild("RequestHotbarItem")
	if remote and remote:IsA("RemoteFunction") then
		return remote
	end
	return nil
end

local function getRequestRevivePlayerRemote(): RemoteEvent?
	local remotes = getRemoteEventsFolder()
	if not remotes then
		return nil
	end
	local remote = remotes:FindFirstChild("RequestRevivePlayer")
	if remote and remote:IsA("RemoteEvent") then
		return remote
	end
	return nil
end

local function getPlayerBodyTarget(): Instance?
	local exactBodyName = localPlayer.Name .. " Body"
	local charactersFolder = Workspace:FindFirstChild("Characters")
	if charactersFolder then
		local bodyInChars = charactersFolder:FindFirstChild(exactBodyName)
		if bodyInChars then
			return bodyInChars
		end

		local playerCharInChars = charactersFolder:FindFirstChild(localPlayer.Name)
		if playerCharInChars then
			return playerCharInChars
		end
	end

	local bodyInWorkspace = Workspace:FindFirstChild(exactBodyName, true)
	if bodyInWorkspace then
		return bodyInWorkspace
	end

	if localPlayer.Character then
		return localPlayer.Character
	end

	return nil
end

local function isHealingItemName(name: string): boolean
	return name == "Bandage" or name == "MedKit"
end

local function hasHealingItemInInventoryOrCharacter(): boolean
	local backpack = localPlayer:FindFirstChildOfClass("Backpack")
	if backpack then
		for _, item in ipairs(backpack:GetChildren()) do
			if isHealingItemName(item.Name) then
				return true
			end
		end
	end

	local inventory = localPlayer:FindFirstChild("Inventory")
	if inventory then
		for _, item in ipairs(inventory:GetChildren()) do
			if isHealingItemName(item.Name) then
				return true
			end
		end
	end

	local character = localPlayer.Character
	if character then
		for _, item in ipairs(character:GetChildren()) do
			if isHealingItemName(item.Name) then
				return true
			end
		end
	end

	return false
end

local function findHealingItemOnMap(): Instance?
	local itemsFolder = Workspace:FindFirstChild("Items")
	if itemsFolder then
		local directBandage = itemsFolder:FindFirstChild("Bandage")
		if directBandage then
			return directBandage
		end

		local directMedKit = itemsFolder:FindFirstChild("MedKit")
		if directMedKit then
			return directMedKit
		end

		for _, desc in ipairs(itemsFolder:GetDescendants()) do
			if isHealingItemName(desc.Name) then
				return desc
			end
		end
	end

	local tempStorage = ReplicatedStorage:FindFirstChild("TempStorage")
	if tempStorage then
		for _, desc in ipairs(tempStorage:GetDescendants()) do
			if isHealingItemName(desc.Name) then
				return desc
			end
		end
	end

	for _, desc in ipairs(Workspace:GetDescendants()) do
		if isHealingItemName(desc.Name) then
			return desc
		end
	end

	return nil
end

local function acquireHealingItem(itemTarget: Instance): boolean
	local dragRemote = getRequestStartDraggingItemRemote()
	local hotbarRemote = getRequestHotbarItemRemote()

	if dragRemote then
		pcall(function()
			dragRemote:FireServer(itemTarget)
		end)
		task.wait(0.05)
	end

	if hotbarRemote then
		local ok = pcall(function()
			hotbarRemote:InvokeServer(itemTarget)
		end)
		return ok
	end

	return dragRemote ~= nil
end

local function sendReviveRequest(): boolean
	local reviveRemote = getRequestRevivePlayerRemote()
	local bodyTarget = getPlayerBodyTarget()
	if not reviveRemote or not bodyTarget then
		return false
	end

	local ok = pcall(function()
		reviveRemote:FireServer(bodyTarget)
	end)

	return ok
end

local function isPlayerDownedOrDead(): boolean
	local character = localPlayer.Character
	if not character then
		return false
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health <= 0 then
		return true
	end

	if character:GetAttribute("Downed") == true or character:GetAttribute("IsDowned") == true or character:GetAttribute("Knocked") == true then
		return true
	end

	local exactBodyName = localPlayer.Name .. " Body"
	local charactersFolder = Workspace:FindFirstChild("Characters")
	if charactersFolder and charactersFolder:FindFirstChild(exactBodyName) then
		return true
	end

	return false
end

local function attemptAutoSelfRevive()
	if isProcessingRevive then
		return
	end

	local now = os.clock()
	if now - lastReviveAttempt < AutoSelfRevive.ReviveCooldown then
		return
	end

	isProcessingRevive = true
	lastReviveAttempt = now

	local success, err = pcall(function()
		if not hasHealingItemInInventoryOrCharacter() then
			local foundItem = findHealingItemOnMap()
			if foundItem then
				acquireHealingItem(foundItem)
				task.wait(0.15)
			end
		end

		sendReviveRequest()
	end)

	if not success then
		warn("[AutoSelfRevive] Lỗi khi thực hiện tự cứu:", err)
	end

	task.delay(0.4, function()
		isProcessingRevive = false
	end)
end

local function syncUi()
	if updateToggleUi then
		pcall(updateToggleUi)
	end
end

function AutoSelfRevive.SetEnabled(state: boolean)
	AutoSelfRevive.Enabled = (state == true)
	if AutoSelfRevive.Enabled then
		AutoSelfRevive.Start()
	end
	syncUi()
end

function AutoSelfRevive.Start()
	AutoSelfRevive.Enabled = true
	if isRunning then
		syncUi()
		return
	end

	isRunning = true
	syncUi()
	task.spawn(function()
		while isRunning do
			if AutoSelfRevive.Enabled and isPlayerDownedOrDead() then
				attemptAutoSelfRevive()
			end
			task.wait(AutoSelfRevive.CheckInterval)
		end
	end)
end

function AutoSelfRevive.Stop()
	AutoSelfRevive.Enabled = false
	isRunning = false
	syncUi()
end

local function getGuiParent(): Instance
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui") or localPlayer:WaitForChild("PlayerGui")
	local chosen: Instance = playerGui
	pcall(function()
		local gethuiFn = (getfenv() :: any).gethui
		if type(gethuiFn) == "function" then
			local hui = gethuiFn()
			if typeof(hui) == "Instance" then
				chosen = hui
			end
		end
	end)
	return chosen
end

local function createSimpleToggleUi()
	local parent = getGuiParent()
	local existing = parent:FindFirstChild("AutoSelfReviveSimpleGui")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "AutoSelfReviveSimpleGui"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 260

	local frame = Instance.new("Frame")
	frame.Name = "Card"
	frame.Size = UDim2.fromOffset(186, 74)
	frame.Position = UDim2.fromOffset(24, 120)
	frame.BackgroundColor3 = Color3.fromRGB(24, 26, 34)
	frame.BorderSizePixel = 0
	frame.Active = true
	frame.Parent = screenGui

	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UDim.new(0, 10)
	cardCorner.Parent = frame

	local cardStroke = Instance.new("UIStroke")
	cardStroke.Color = Color3.fromRGB(60, 65, 82)
	cardStroke.Thickness = 1
	cardStroke.Parent = frame

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.new(1, -34, 0, 26)
	titleLabel.Position = UDim2.fromOffset(10, 4)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextSize = 13
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.TextColor3 = Color3.fromRGB(235, 238, 248)
	titleLabel.Text = "Auto Self Revive"
	titleLabel.Parent = frame

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.fromOffset(22, 22)
	closeBtn.Position = UDim2.new(1, -26, 0, 6)
	closeBtn.BackgroundColor3 = Color3.fromRGB(45, 48, 60)
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextSize = 12
	closeBtn.TextColor3 = Color3.fromRGB(220, 225, 235)
	closeBtn.Text = "X"
	closeBtn.Parent = frame

	local closeCorner = Instance.new("UICorner")
	closeCorner.CornerRadius = UDim.new(0, 6)
	closeCorner.Parent = closeBtn

	local toggleBtn = Instance.new("TextButton")
	toggleBtn.Name = "ToggleButton"
	toggleBtn.Size = UDim2.new(1, -20, 0, 30)
	toggleBtn.Position = UDim2.fromOffset(10, 34)
	toggleBtn.BorderSizePixel = 0
	toggleBtn.Font = Enum.Font.GothamBold
	toggleBtn.TextSize = 13
	toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	toggleBtn.Parent = frame

	local toggleCorner = Instance.new("UICorner")
	toggleCorner.CornerRadius = UDim.new(0, 8)
	toggleCorner.Parent = toggleBtn

	updateToggleUi = function()
		if AutoSelfRevive.Enabled then
			toggleBtn.Text = "ĐANG BẬT"
			toggleBtn.BackgroundColor3 = Color3.fromRGB(36, 145, 84)
		else
			toggleBtn.Text = "ĐANG TẮT"
			toggleBtn.BackgroundColor3 = Color3.fromRGB(155, 48, 56)
		end
	end

	local dragging = false
	local dragInput: InputObject? = nil
	local dragStart = Vector2.zero
	local startPos = frame.Position

	frame.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragInput = input
			dragStart = input.Position
			startPos = frame.Position
		end
	end)

	frame.InputChanged:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			if dragging and dragInput == nil then
				dragInput = input
			end
		end
	end)

	UserInputService.InputChanged:Connect(function(input: InputObject)
		if dragging and input == dragInput then
			local delta = input.Position - dragStart
			frame.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input == dragInput then
			dragging = false
			dragInput = nil
		end
	end)

	toggleBtn.MouseButton1Click:Connect(function()
		AutoSelfRevive.SetEnabled(not AutoSelfRevive.Enabled)
	end)

	closeBtn.MouseButton1Click:Connect(function()
		screenGui:Destroy()
	end)

	local mounted = pcall(function()
		screenGui.Parent = parent
	end)
	if not mounted then
		local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
		if playerGui then
			pcall(function()
				screenGui.Parent = playerGui
			end)
		end
	end

	syncUi()
end

createSimpleToggleUi()

if AutoSelfRevive.Enabled then
	AutoSelfRevive.Start()
end

return AutoSelfRevive
