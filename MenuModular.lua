--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

local AutoSelfRevive = {}

AutoSelfRevive.Enabled = true
AutoSelfRevive.CheckInterval = 0.2
AutoSelfRevive.ReviveCooldown = 1.2
AutoSelfRevive.DebugLog = true

local localPlayer = Players.LocalPlayer
local isRunning = false
local isProcessingRevive = false
local lastReviveAttempt = 0
local updateToggleUi: (() -> ())? = nil
local triggerImmediateRevive: (() -> ())? = nil

local function logInfo(msg: string)
	if AutoSelfRevive.DebugLog then
		warn("[AutoSelfRevive] " .. msg)
	end
end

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
		for _, desc in ipairs(charactersFolder:GetDescendants()) do
			if desc.Name == exactBodyName then
				return desc
			end
		end
	end

	local bodyInWorkspace = Workspace:FindFirstChild(exactBodyName, true)
	if bodyInWorkspace then
		return bodyInWorkspace
	end

	return nil
end

local function isHealingItemName(name: string): boolean
	return name == "Bandage" or name == "MedKit"
end

local function hasHealingItemInInventoryOrCharacter(): boolean
	local containers: { Instance? } = {
		localPlayer:FindFirstChildOfClass("Backpack"),
		localPlayer:FindFirstChild("Inventory"),
		localPlayer.Character,
	}

	for _, container in ipairs(containers) do
		if container then
			for _, item in ipairs(container:GetDescendants()) do
				if isHealingItemName(item.Name) then
					return true
				end
			end
		end
	end

	return false
end

local function findHealingItemOnMap(): Instance?
	local itemsFolder = Workspace:FindFirstChild("Items")
	if itemsFolder then
		local bandage = itemsFolder:FindFirstChild("Bandage", true)
		if bandage then
			return bandage
		end
		local medKit = itemsFolder:FindFirstChild("MedKit", true)
		if medKit then
			return medKit
		end
	end

	local tempStorage = ReplicatedStorage:FindFirstChild("TempStorage")
	if tempStorage then
		local bandageTemp = tempStorage:FindFirstChild("Bandage", true)
		if bandageTemp then
			return bandageTemp
		end
		local medKitTemp = tempStorage:FindFirstChild("MedKit", true)
		if medKitTemp then
			return medKitTemp
		end
	end

	for _, desc in ipairs(Workspace:GetDescendants()) do
		if desc.Name == "Bandage" or desc.Name == "MedKit" then
			return desc
		end
	end

	return nil
end

local function acquireHealingItem(itemTarget: Instance): boolean
	local dragRemote = getRequestStartDraggingItemRemote()
	local hotbarRemote = getRequestHotbarItemRemote()

	if dragRemote then
		local okDrag, errDrag = pcall(function()
			dragRemote:FireServer(itemTarget)
		end)
		logInfo("Drag item (" .. itemTarget.Name .. "): " .. tostring(okDrag) .. (errDrag and (" | " .. tostring(errDrag)) or ""))
		task.wait(0.08)
	else
		logInfo("Không tìm thấy RequestStartDraggingItem")
	end

	if hotbarRemote then
		local okHotbar, resHotbar = pcall(function()
			return hotbarRemote:InvokeServer(itemTarget)
		end)
		logInfo("Hotbar item (" .. itemTarget.Name .. "): " .. tostring(okHotbar) .. " | res=" .. tostring(resHotbar))
		return okHotbar
	else
		logInfo("Không tìm thấy RequestHotbarItem")
	end

	return dragRemote ~= nil
end

local function sendReviveRequest(bodyTarget: Instance?): boolean
	local reviveRemote = getRequestRevivePlayerRemote()
	if not reviveRemote then
		logInfo("Không tìm thấy RequestRevivePlayer")
		return false
	end

	local target = bodyTarget or getPlayerBodyTarget()
	if not target then
		logInfo("Không tìm thấy body mục tiêu (<Tên> Body)")
		return false
	end

	local ok, err = pcall(function()
		reviveRemote:FireServer(target)
	end)
	logInfo("FireServer RequestRevivePlayer (" .. target:GetFullName() .. "): " .. tostring(ok) .. (err and (" | " .. tostring(err)) or ""))
	return ok
end

local function shouldTriggerRevive(): (boolean, Instance?)
	local bodyTarget = getPlayerBodyTarget()
	if bodyTarget then
		return true, bodyTarget
	end

	local character = localPlayer.Character
	if character then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health <= 0 then
			return true, nil
		end
		if character:GetAttribute("Downed") == true or character:GetAttribute("IsDowned") == true or character:GetAttribute("Knocked") == true then
			return true, nil
		end
	end

	return false, nil
end

local function attemptAutoSelfRevive(forceNow: boolean?)
	if isProcessingRevive then
		return
	end

	local now = os.clock()
	if not forceNow and (now - lastReviveAttempt < AutoSelfRevive.ReviveCooldown) then
		return
	end

	isProcessingRevive = true
	lastReviveAttempt = now

	local ok, err = pcall(function()
		local _, bodyTarget = shouldTriggerRevive()
		if not hasHealingItemInInventoryOrCharacter() then
			local item = findHealingItemOnMap()
			if item then
				logInfo("Tìm thấy vật phẩm cứu thương trên map: " .. item:GetFullName())
				acquireHealingItem(item)
				task.wait(0.2)
			else
				logInfo("Không tìm thấy Bandage hoặc MedKit nào trên map")
			end
		else
			logInfo("Đã có vật phẩm cứu thương trong người/túi")
		end

		sendReviveRequest(bodyTarget)
	end)

	if not ok then
		logInfo("Lỗi khi chạy tự cứu: " .. tostring(err))
	end

	task.delay(0.35, function()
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

	local exactBodyName = localPlayer.Name .. " Body"
	local bodyWatchConn: RBXScriptConnection? = nil
	bodyWatchConn = Workspace.DescendantAdded:Connect(function(desc: Instance)
		if AutoSelfRevive.Enabled and desc.Name == exactBodyName then
			logInfo("Phát hiện " .. exactBodyName .. " vừa xuất hiện, kích hoạt ngay")
			task.delay(0.1, function()
				if AutoSelfRevive.Enabled then
					attemptAutoSelfRevive(true)
				end
			end)
		end
	end)

	task.spawn(function()
		while isRunning do
			if AutoSelfRevive.Enabled then
				local shouldRun = shouldTriggerRevive()
				if shouldRun then
					attemptAutoSelfRevive(false)
				end
			end
			task.wait(AutoSelfRevive.CheckInterval)
		end
		if bodyWatchConn then
			bodyWatchConn:Disconnect()
			bodyWatchConn = nil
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
	frame.Size = UDim2.fromOffset(196, 106)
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

	local testBtn = Instance.new("TextButton")
	testBtn.Name = "TestButton"
	testBtn.Size = UDim2.new(1, -20, 0, 26)
	testBtn.Position = UDim2.fromOffset(10, 70)
	testBtn.BackgroundColor3 = Color3.fromRGB(52, 68, 108)
	testBtn.BorderSizePixel = 0
	testBtn.Font = Enum.Font.GothamBold
	testBtn.TextSize = 12
	testBtn.TextColor3 = Color3.fromRGB(235, 240, 255)
	testBtn.Text = "TEST NGAY"
	testBtn.Parent = frame

	local testCorner = Instance.new("UICorner")
	testCorner.CornerRadius = UDim.new(0, 8)
	testCorner.Parent = testBtn

	updateToggleUi = function()
		if AutoSelfRevive.Enabled then
			toggleBtn.Text = "ĐANG BẬT"
			toggleBtn.BackgroundColor3 = Color3.fromRGB(36, 145, 84)
		else
			toggleBtn.Text = "ĐANG TẮT"
			toggleBtn.BackgroundColor3 = Color3.fromRGB(155, 48, 56)
		end
	end

	triggerImmediateRevive = function()
		attemptAutoSelfRevive(true)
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

	testBtn.MouseButton1Click:Connect(function()
		if triggerImmediateRevive then
			triggerImmediateRevive()
		end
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
