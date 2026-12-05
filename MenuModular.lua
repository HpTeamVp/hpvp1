--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local itemsFolder = workspace:WaitForChild("Items")
local tempStorage = localPlayer:FindFirstChild("TempStorage")
	or ReplicatedStorage:FindFirstChild("TempStorage")
	or workspace:FindFirstChild("TempStorage")

local remoteFolder = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage
local requestBagStore = remoteFolder:FindFirstChild("RequestBagStoreItems", true) :: RemoteEvent?
local requestBagDrop = remoteFolder:FindFirstChild("RequestBagDropItems", true) :: RemoteEvent?

-- In cảnh báo nếu thiếu Remote hoặc TempStorage
if not requestBagStore then
	warn("[AutoFarm] Khong tim thay RemoteEvent: RequestBagStoreItems")
end
if not requestBagDrop then
	warn("[AutoFarm] Khong tim thay RemoteEvent: RequestBagDropItems")
end
if not tempStorage then
	warn("[AutoFarm] Khong tim thay TempStorage (thu kiem tra trong Player, ReplicatedStorage, hoac Workspace)")
end

local isFarming = false
local targetNames: { [string]: boolean } = {
	Log = true,
	Coal = true,
}

local STORE_COOLDOWN = 0.25
local DROP_COOLDOWN = 0.30
local ITEM_RETRY_DELAY = 1.0

local lastStoreTime = 0
local lastDropTime = 0
local attemptedItems: { [Instance]: number } = {}

-- 1. Nút nổi kéo thả tự do On/Off
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AutoFarmFloatingUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

local toggleButton = Instance.new("TextButton")
toggleButton.Name = "AutoFarmBtn"
toggleButton.Size = UDim2.new(0, 150, 0, 45)
toggleButton.Position = UDim2.new(0.5, -75, 0.15, 0)
toggleButton.BackgroundColor3 = Color3.fromRGB(220, 53, 69)
toggleButton.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleButton.Font = Enum.Font.GothamBold
toggleButton.TextSize = 15
toggleButton.Text = "Auto Farm: OFF"
toggleButton.Parent = screenGui

local uiCorner = Instance.new("UICorner")
uiCorner.CornerRadius = UDim.new(0, 10)
uiCorner.Parent = toggleButton

-- Kéo thả nút (PC + Mobile)
local isDragging = false
local dragMoved = false
local dragStart: Vector3
local startPos: UDim2

toggleButton.InputBegan:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		isDragging = true
		dragMoved = false
		dragStart = input.Position
		startPos = toggleButton.Position

		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				isDragging = false
			end
		end)
	end
end)

UserInputService.InputChanged:Connect(function(input: InputObject)
	if isDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - dragStart
		if delta.Magnitude > 5 then
			dragMoved = true
		end
		toggleButton.Position = UDim2.new(
			startPos.X.Scale,
			startPos.X.Offset + delta.X,
			startPos.Y.Scale,
			startPos.Y.Offset + delta.Y
		)
	end
end)

-- 2. Lọc & kiểm tra
local function isValidTargetItem(inst: Instance): boolean
	if not targetNames[inst.Name] then
		return false
	end
	if not inst.Parent or not inst:IsDescendantOf(itemsFolder) then
		return false
	end
	local lastTry = attemptedItems[inst]
	if lastTry and (os.clock() - lastTry) < ITEM_RETRY_DELAY then
		return false
	end
	return true
end

local function cleanupAttemptedCache()
	local now = os.clock()
	for inst, timestamp in pairs(attemptedItems) do
		if (not inst.Parent) or (now - timestamp > 5) then
			attemptedItems[inst] = nil
		end
	end
end

local function getPlayerPosition(): Vector3?
	local character = localPlayer.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if rootPart then rootPart.Position else nil
end

local function findNextTargetItem(): Instance?
	for _, child in ipairs(itemsFolder:GetChildren()) do
		if isValidTargetItem(child) then
			return child
		end
	end
	return nil
end

-- 3. Store / Drop có log kiểm tra
local function tryStoreTarget()
	if not requestBagStore then
		return
	end
	local now = os.clock()
	if (now - lastStoreTime) < STORE_COOLDOWN then
		return
	end

	local target = findNextTargetItem()
	if not target then
		return
	end

	lastStoreTime = now
	attemptedItems[target] = now
	print("[AutoFarm] Store:", target:GetFullName())
	requestBagStore:FireServer(target)
end

local function tryDropStoredLog()
	if not requestBagDrop or not tempStorage then
		return
	end
	local now = os.clock()
	if (now - lastDropTime) < DROP_COOLDOWN then
		return
	end

	local storedLog = tempStorage:FindFirstChild("Log")
	local playerPos = getPlayerPosition()
	if not storedLog or not playerPos then
		return
	end

	local worldLog = itemsFolder:FindFirstChild("Log")
	local itemToDrop = worldLog or storedLog

	lastDropTime = now
	print("[AutoFarm] Drop:", itemToDrop:GetFullName(), "at", playerPos)
	requestBagDrop:FireServer(itemToDrop, playerPos)
end

task.spawn(function()
	while true do
		if isFarming then
			cleanupAttemptedCache()
			tryStoreTarget()
			tryDropStoredLog()
		end
		task.wait(0.15)
	end
end)

toggleButton.MouseButton1Click:Connect(function()
	if dragMoved then
		return
	end

	isFarming = not isFarming
	if isFarming then
		toggleButton.Text = "Auto Farm: ON"
		toggleButton.BackgroundColor3 = Color3.fromRGB(40, 167, 69)
		print("[AutoFarm] ON")
	else
		toggleButton.Text = "Auto Farm: OFF"
		toggleButton.BackgroundColor3 = Color3.fromRGB(220, 53, 69)
		print("[AutoFarm] OFF")
	end
end)
