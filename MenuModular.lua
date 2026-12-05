--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

-- Đường dẫn dữ liệu trong game (điều chỉnh nếu game dùng tên khác)
local itemsFolder = workspace:WaitForChild("Items")
local tempStorage = localPlayer:FindFirstChild("TempStorage")
	or ReplicatedStorage:FindFirstChild("TempStorage")
	or workspace:FindFirstChild("TempStorage")

local remoteFolder = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage
local requestBagStore = remoteFolder:FindFirstChild("RequestBagStoreItems", true) :: RemoteEvent?
local requestBagDrop = remoteFolder:FindFirstChild("RequestBagDropItems", true) :: RemoteEvent?

-- Tìm Remote liên quan đến Campfire (nếu game có)
local campfireRemote: RemoteEvent? = nil
for _, obj in ipairs(remoteFolder:GetDescendants()) do
	if obj:IsA("RemoteEvent") and string.find(string.lower(obj.Name), "campfire") then
		campfireRemote = obj
		break
	end
end

local isFarming = false
local targetFuelNames: { [string]: boolean } = {
	Log = true,
	Coal = true,
}

local STORE_COOLDOWN = 0.25
local FEED_COOLDOWN = 0.35
local ITEM_RETRY_DELAY = 1.0

local lastStoreTime = 0
local lastFeedTime = 0
local attemptedItems: { [Instance]: number } = {}

-- 1. Nút nổi kéo thả tự do On/Off
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CampfireAutoFarmUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

local toggleButton = Instance.new("TextButton")
toggleButton.Name = "CampfireFarmBtn"
toggleButton.Size = UDim2.new(0, 175, 0, 45)
toggleButton.Position = UDim2.new(0.5, -87, 0.15, 0)
toggleButton.BackgroundColor3 = Color3.fromRGB(220, 53, 69)
toggleButton.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleButton.Font = Enum.Font.GothamBold
toggleButton.TextSize = 14
toggleButton.Text = "Campfire Auto: OFF"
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

-- 2. Tìm lửa trại và vị trí nhận nhiên liệu
local function findCampfire(): Instance?
	for _, obj in ipairs(workspace:GetDescendants()) do
		if string.find(string.lower(obj.Name), "campfire") and (obj:IsA("Model") or obj:IsA("BasePart")) then
			return obj
		end
	end
	return nil
end

local function getCampfirePosition(): Vector3?
	local campfire = findCampfire()
	if not campfire then
		return nil
	end
	if campfire:IsA("Model") then
		if campfire.PrimaryPart then
			return campfire.PrimaryPart.Position + Vector3.new(0, 2, 0)
		end
		local pivot = campfire:GetPivot()
		return pivot.Position + Vector3.new(0, 2, 0)
	elseif campfire:IsA("BasePart") then
		return campfire.Position + Vector3.new(0, 2, 0)
	end
	return nil
end

local function triggerCampfirePrompt()
	local campfire = findCampfire()
	if not campfire then
		return
	end
	for _, desc in ipairs(campfire:GetDescendants()) do
		if desc:IsA("ProximityPrompt") and desc.Enabled then
			if typeof(fireproximityprompt) == "function" then
				pcall(fireproximityprompt, desc)
			end
			break
		end
	end
end

-- 3. Lọc và gom Log / Coal
local function isValidFuelItem(inst: Instance): boolean
	if not targetFuelNames[inst.Name] then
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

local function cleanupCache()
	local now = os.clock()
	for inst, ts in pairs(attemptedItems) do
		if (not inst.Parent) or (now - ts > 5) then
			attemptedItems[inst] = nil
		end
	end
end

local function findNextFuel(): Instance?
	for _, child in ipairs(itemsFolder:GetChildren()) do
		if isValidFuelItem(child) then
			return child
		end
	end
	return nil
end

local function tryStoreFuel()
	if not requestBagStore then
		return
	end
	local now = os.clock()
	if (now - lastStoreTime) < STORE_COOLDOWN then
		return
	end

	local fuel = findNextFuel()
	if not fuel then
		return
	end

	lastStoreTime = now
	attemptedItems[fuel] = now
	requestBagStore:FireServer(fuel)
end

-- 4. Đưa Log / Coal vào lửa trại
local function tryFeedCampfire()
	local now = os.clock()
	if (now - lastFeedTime) < FEED_COOLDOWN then
		return
	end

	local firePos = getCampfirePosition()
	if not firePos then
		return
	end

	-- Ưu tiên lấy Log hoặc Coal trong TempStorage nếu có
	local fuelToDrop: Instance? = nil
	if tempStorage then
		fuelToDrop = tempStorage:FindFirstChild("Log") or tempStorage:FindFirstChild("Coal")
	end

	-- Hoặc lấy trực tiếp trên map nếu game cho thả thẳng từ workspace.Items
	if not fuelToDrop then
		fuelToDrop = itemsFolder:FindFirstChild("Log") or itemsFolder:FindFirstChild("Coal")
	end

	if fuelToDrop and requestBagDrop then
		lastFeedTime = now
		requestBagDrop:FireServer(fuelToDrop, firePos)
		task.wait(0.1)
	end

	if campfireRemote then
		lastFeedTime = now
		campfireRemote:FireServer(fuelToDrop)
	end

	triggerCampfirePrompt()
end

-- Vòng lặp Auto Farm lửa trại
task.spawn(function()
	while true do
		if isFarming then
			cleanupCache()
			tryStoreFuel()
			tryFeedCampfire()
		end
		task.wait(0.15)
	end
end)

-- Bật / Tắt nút
toggleButton.MouseButton1Click:Connect(function()
	if dragMoved then
		return
	end

	isFarming = not isFarming
	if isFarming then
		toggleButton.Text = "Campfire Auto: ON"
		toggleButton.BackgroundColor3 = Color3.fromRGB(40, 167, 69)
	else
		toggleButton.Text = "Campfire Auto: OFF"
		toggleButton.BackgroundColor3 = Color3.fromRGB(220, 53, 69)
	end
end)
