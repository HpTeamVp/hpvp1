-- Standalone / Raw Module: Auto Cứu Người Khác (Đồng bộ Menu chính + Nút nổi)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local PlayerGui = LocalPlayer:FindFirstChild("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 15)

local env = (type(getgenv) == "function" and getgenv()) or _G
if env.AutoRevivePlayersActive == nil then
	env.AutoRevivePlayersActive = false
end

local autoReviveRunning = false
local autoReviveSignalConn = nil
local autoReviveInputChangedConn = nil
local autoReviveInputEndedConn = nil
local autoReviveBurstToken = 0
local autoReviveCachedSingleItem = nil
local autoReviveLastCacheTime = 0
local autoReviveLastBurstTime = 0
local autoReviveBurstScheduled = false
local autoReviveSyncing = false
local autoReviveItemCooldowns = setmetatable({}, { __mode = "k" })

local AUTO_REVIVE_CACHE_TTL = 3.0
local AUTO_REVIVE_BURST_COOLDOWN = 0.25
local AUTO_REVIVE_ITEM_COOLDOWN = 0.50
local REVIVE_PRIORITY_NAMES = { "Bandage", "MedKit" }

local refreshToggleButtonVisual
local applyAutoReviveState

local function isReviveItemName(name)
	local lower = tostring(name or ""):lower()
	return lower:find("bandage", 1, true) ~= nil or lower:find("medkit", 1, true) ~= nil
end

local function isValidReviveItemInstance(obj)
	if not obj or not obj.Parent then
		return false
	end
	if not isReviveItemName(obj.Name) then
		return false
	end
	return obj:IsA("Tool")
		or obj:IsA("Model")
		or obj:IsA("BasePart")
		or obj:IsA("Folder")
		or obj:IsA("Configuration")
		or obj:IsA("Accessory")
end

local function hasReviveItemInBag()
	local containers = {
		LocalPlayer:FindFirstChild("Inventory"),
		LocalPlayer:FindFirstChild("Backpack"),
		LocalPlayer.Character,
	}
	for _, container in ipairs(containers) do
		if container then
			for _, child in ipairs(container:GetChildren()) do
				if isReviveItemName(child.Name) then
					return true
				end
			end
		end
	end
	return false
end

local function scoreReviveItem(obj)
	local name = tostring(obj and obj.Name or "")
	local lower = name:lower()
	local score = 100
	if name == "Bandage" then
		score = 1
	elseif name == "MedKit" then
		score = 2
	elseif lower:find("bandage", 1, true) then
		score = 5
	elseif lower:find("medkit", 1, true) then
		score = 6
	end
	if obj and obj.Parent == ReplicatedStorage:FindFirstChild("TempStorage") then
		score -= 1
	end
	return score
end

local function findSingleBestReviveItem(forceRefresh)
	local now = os.clock()
	if not forceRefresh and autoReviveCachedSingleItem and autoReviveCachedSingleItem.Parent then
		if (now - autoReviveLastCacheTime) < AUTO_REVIVE_CACHE_TTL then
			return autoReviveCachedSingleItem
		end
	end

	local bestObj = nil
	local bestScore = math.huge

	local function consider(obj)
		if not obj or not obj.Parent or not isValidReviveItemInstance(obj) then
			return
		end
		local s = scoreReviveItem(obj)
		if s < bestScore then
			bestScore = s
			bestObj = obj
		end
	end

	local tempStorage = ReplicatedStorage:FindFirstChild("TempStorage")
	if tempStorage then
		for _, exactName in ipairs(REVIVE_PRIORITY_NAMES) do
			consider(tempStorage:FindFirstChild(exactName))
			if bestScore <= 2 then
				autoReviveCachedSingleItem = bestObj
				autoReviveLastCacheTime = now
				return bestObj
			end
		end
		for _, child in ipairs(tempStorage:GetChildren()) do
			consider(child)
		end
	end

	local itemsFolder = Workspace:FindFirstChild("Items")
	if itemsFolder then
		for _, exactName in ipairs(REVIVE_PRIORITY_NAMES) do
			consider(itemsFolder:FindFirstChild(exactName))
			if bestScore <= 2 then
				autoReviveCachedSingleItem = bestObj
				autoReviveLastCacheTime = now
				return bestObj
			end
		end
		for _, child in ipairs(itemsFolder:GetChildren()) do
			consider(child)
			if bestScore <= 2 then
				autoReviveCachedSingleItem = bestObj
				autoReviveLastCacheTime = now
				return bestObj
			end
		end
	end

	autoReviveCachedSingleItem = bestObj
	autoReviveLastCacheTime = now
	return bestObj
end

local function fastPullSingleItem(remoteEvents, candidate)
	if not candidate or not candidate.Parent then
		return
	end
	local now = os.clock()
	local lastPull = autoReviveItemCooldowns[candidate]
	if lastPull and (now - lastPull) < AUTO_REVIVE_ITEM_COOLDOWN then
		return
	end
	autoReviveItemCooldowns[candidate] = now

	local requestHotbar = remoteEvents and remoteEvents:FindFirstChild("RequestHotbarItem")
	local startDrag = remoteEvents and remoteEvents:FindFirstChild("RequestStartDraggingItem")
	local stopDrag = remoteEvents and remoteEvents:FindFirstChild("StopDraggingItem")

	if requestHotbar then
		if requestHotbar:IsA("RemoteFunction") then
			task.spawn(function()
				pcall(function()
					requestHotbar:InvokeServer(candidate)
				end)
			end)
		elseif requestHotbar:IsA("RemoteEvent") then
			pcall(function()
				requestHotbar:FireServer(candidate)
			end)
		end
	end

	if startDrag and startDrag:IsA("RemoteEvent") then
		pcall(function()
			startDrag:FireServer(candidate)
		end)
	end
	if stopDrag and stopDrag:IsA("RemoteEvent") then
		pcall(function()
			stopDrag:FireServer(candidate)
		end)
	end
end

local function findAllDownedBodies()
	local found = {}
	local seen = {}
	local selfBodyName = LocalPlayer.Name .. " Body"

	local function tryBody(obj)
		if obj and obj.Parent and not seen[obj] and obj.Name ~= selfBodyName and obj.Name:sub(-5) == " Body" then
			seen[obj] = true
			table.insert(found, obj)
		end
	end

	local charsFolder = Workspace:FindFirstChild("Characters")
	if charsFolder then
		for _, child in ipairs(charsFolder:GetChildren()) do
			tryBody(child)
		end
	end

	return found
end

local function reviveSingleBodyFast(body, remoteEvents)
	if not body or not body.Parent or not remoteEvents then
		return
	end
	local requestRevive = remoteEvents:FindFirstChild("RequestRevivePlayer")
	if not requestRevive or not requestRevive:IsA("RemoteEvent") then
		return
	end

	if not hasReviveItemInBag() then
		local singleItem = findSingleBestReviveItem(false)
		if singleItem and singleItem.Parent then
			fastPullSingleItem(remoteEvents, singleItem)
			local deadline = os.clock() + 0.12
			while env.AutoRevivePlayersActive and body.Parent and os.clock() < deadline do
				if hasReviveItemInBag() then
					break
				end
				task.wait(0.03)
			end
		end
	end

	if body.Parent then
		pcall(function()
			requestRevive:FireServer(body)
		end)
	end
end

local function runAutoReviveBurst(token)
	if not env.AutoRevivePlayersActive then
		return
	end
	local now = os.clock()
	if (now - autoReviveLastBurstTime) < AUTO_REVIVE_BURST_COOLDOWN then
		return
	end
	autoReviveLastBurstTime = now

	local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
	if not remoteEvents then
		return
	end
	local bodies = findAllDownedBodies()
	for _, body in ipairs(bodies) do
		if not env.AutoRevivePlayersActive or token ~= autoReviveBurstToken then
			break
		end
		if body and body.Parent then
			reviveSingleBodyFast(body, remoteEvents)
		end
	end
end

local function scheduleThrottledReviveBurst()
	if not env.AutoRevivePlayersActive or autoReviveBurstScheduled then
		return
	end
	autoReviveBurstScheduled = true
	autoReviveBurstToken += 1
	local tok = autoReviveBurstToken
	task.delay(0.06, function()
		autoReviveBurstScheduled = false
		if env.AutoRevivePlayersActive and tok == autoReviveBurstToken then
			runAutoReviveBurst(tok)
		end
	end)
end

local function disconnectAutoReviveWatchers()
	autoReviveBurstScheduled = false
	if autoReviveSignalConn then
		pcall(function()
			autoReviveSignalConn:Disconnect()
		end)
		autoReviveSignalConn = nil
	end
end

local function bindDownedBodyFastWatcher()
	disconnectAutoReviveWatchers()

	local selfBodyName = LocalPlayer.Name .. " Body"
	local charsFolder = Workspace:FindFirstChild("Characters")
	local watchTarget = charsFolder or Workspace

	autoReviveSignalConn = watchTarget.DescendantAdded:Connect(function(desc)
		if env.AutoRevivePlayersActive and desc and desc.Name ~= selfBodyName and desc.Name:sub(-5) == " Body" then
			scheduleThrottledReviveBurst()
		end
	end)
end

local function startReviveWorkerIfNeeded()
	if autoReviveRunning then
		return
	end
	autoReviveRunning = true

	task.spawn(function()
		while env.AutoRevivePlayersActive do
			local tok = autoReviveBurstToken
			local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
			local bodies = remoteEvents and findAllDownedBodies() or {}
			if #bodies > 0 then
				for _, body in ipairs(bodies) do
					if not env.AutoRevivePlayersActive or tok ~= autoReviveBurstToken then
						break
					end
					if body and body.Parent then
						reviveSingleBodyFast(body, remoteEvents)
					end
				end
				task.wait(0.28)
			else
				task.wait(0.9)
			end
		end

		disconnectAutoReviveWatchers()
		autoReviveCachedSingleItem = nil
		autoReviveLastCacheTime = 0
		autoReviveRunning = false
	end)
end

applyAutoReviveState = function(state, notifyMenu)
	if autoReviveSyncing then
		return
	end
	autoReviveSyncing = true

	local nextState = (state == true)
	env.AutoRevivePlayersActive = nextState
	autoReviveBurstToken += 1

	if type(refreshToggleButtonVisual) == "function" then
		pcall(refreshToggleButtonVisual)
	end

	if nextState then
		bindDownedBodyFastWatcher()
		startReviveWorkerIfNeeded()
	else
		disconnectAutoReviveWatchers()
		autoReviveCachedSingleItem = nil
		autoReviveLastCacheTime = 0
	end

	if notifyMenu and type(env.HKM_SetAutoReviveState) == "function" then
		pcall(env.HKM_SetAutoReviveState, nextState)
	end

	autoReviveSyncing = false
end

local function setAutoRevivePlayers(state)
	applyAutoReviveState(state, true)
end

-- Cho phép menu chính gọi trực tiếp khi bấm Toggle hoặc nút nổi của menu
env.HKM_OnAutoReviveStateChanged = function(state)
	applyAutoReviveState(state == true, false)
end

-- Nút nổi kéo thả gọn nhẹ để bật/tắt Auto Cứu
local oldGui = PlayerGui and PlayerGui:FindFirstChild("StandaloneAutoReviveGui")
if oldGui then
	oldGui:Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "StandaloneAutoReviveGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = PlayerGui

local btn = Instance.new("TextButton")
btn.Name = "ToggleAutoRevive"
btn.Size = UDim2.fromOffset(146, 40)
btn.Position = UDim2.new(0.5, -73, 0.14, 0)
btn.BackgroundColor3 = Color3.fromRGB(30, 34, 42)
btn.TextColor3 = Color3.fromRGB(255, 255, 255)
btn.Font = Enum.Font.GothamBold
btn.TextSize = 13
btn.Text = "Auto Cứu: TẮT"
btn.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = btn

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(90, 100, 120)
stroke.Thickness = 1.5
stroke.Parent = btn

refreshToggleButtonVisual = function()
	local active = (env.AutoRevivePlayersActive == true)
	btn.Text = active and "Auto Cứu: BẬT" or "Auto Cứu: TẮT"
	btn.BackgroundColor3 = active and Color3.fromRGB(24, 138, 78) or Color3.fromRGB(30, 34, 42)
	stroke.Color = active and Color3.fromRGB(80, 220, 140) or Color3.fromRGB(90, 100, 120)
end

local dragging = false
local moved = false
local dragStart = nil
local startPos = nil

btn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragging = true
		moved = false
		dragStart = input.Position
		startPos = btn.Position
	end
end)

autoReviveInputChangedConn = UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
		local delta = input.Position - dragStart
		if delta.Magnitude > 6 then
			moved = true
		end
		if moved then
			btn.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end
end)

autoReviveInputEndedConn = UserInputService.InputEnded:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
		dragging = false
		if not moved then
			setAutoRevivePlayers(not env.AutoRevivePlayersActive)
		end
	end
end)

screenGui.Destroying:Connect(function()
	if autoReviveInputChangedConn then
		pcall(function()
			autoReviveInputChangedConn:Disconnect()
		end)
		autoReviveInputChangedConn = nil
	end
	if autoReviveInputEndedConn then
		pcall(function()
			autoReviveInputEndedConn:Disconnect()
		end)
		autoReviveInputEndedConn = nil
	end
	disconnectAutoReviveWatchers()
end)

-- Đồng bộ trạng thái ban đầu và theo dõi thay đổi từ bên ngoài
task.spawn(function()
	local lastState = (env.AutoRevivePlayersActive == true)
	applyAutoReviveState(lastState, false)

	while screenGui.Parent do
		local currentState = (env.AutoRevivePlayersActive == true)
		if currentState ~= lastState then
			lastState = currentState
			applyAutoReviveState(currentState, true)
		end
		task.wait(0.1)
	end
end)
