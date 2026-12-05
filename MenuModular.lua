--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

-- Đường dẫn
local itemsFolder = workspace:WaitForChild("Items")
local tempStorage = localPlayer:FindFirstChild("TempStorage")
	or ReplicatedStorage:FindFirstChild("TempStorage")
	or workspace:FindFirstChild("TempStorage")

local remoteFolder = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage
local requestBagStore = remoteFolder:FindFirstChild("RequestBagStoreItems", true) :: RemoteEvent?
local requestBagDrop = remoteFolder:FindFirstChild("RequestBagDropItems", true) :: RemoteEvent?

local isFarming = false
local targetNames = { "Log", "Coal" }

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

-- 2. Lấy vị trí hiện tại của Player
local function getPlayerPosition(): Vector3?
	local character = localPlayer.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if rootPart then rootPart.Position else nil
end

-- 3. Store / Drop All vật phẩm còn trên map (workspace.Items)
local function storeAllMapItems()
	if not requestBagStore then
		return
	end
	for _, item in ipairs(itemsFolder:GetChildren()) do
		if not isFarming then
			break
		end
		requestBagStore:FireServer(item)
		task.wait(0.05)
	end
end

local function dropAllMapItems()
	if not requestBagDrop then
		return
	end
	for _, item in ipairs(itemsFolder:GetChildren()) do
		if not isFarming then
			break
		end
		local playerPos = getPlayerPosition()
		if not playerPos then
			break
		end
		requestBagDrop:FireServer(item, playerPos)
		task.wait(0.05)
	end
end

-- 4. Chu trình Auto Farm chính
local function runAutoFarm()
	-- Locate Log / Coal bằng FindFirstChild
	local foundLog = itemsFolder:FindFirstChild("Log")
	local foundCoal = itemsFolder:FindFirstChild("Coal")
	local targetItem = foundLog or foundCoal

	-- RequestBagStoreItems với vật phẩm tìm được
	if targetItem and requestBagStore then
		requestBagStore:FireServer(targetItem)
		task.wait(0.1)
	end

	-- Nếu có TempStorage.Log -> lấy vị trí player -> RequestBagDropItems với workspace.Items.Log
	local tempLog = tempStorage and tempStorage:FindFirstChild("Log")
	local playerPos = getPlayerPosition()
	local worldLog = itemsFolder:FindFirstChild("Log")

	if tempLog and playerPos and worldLog and requestBagDrop then
		requestBagDrop:FireServer(worldLog, playerPos)
	end

	-- RequestBagStoreItems & RequestBagDropItems toàn bộ vật phẩm còn trên map
	storeAllMapItems()
	task.wait(0.1)
	dropAllMapItems()
end

-- Vòng lặp Auto Farm
task.spawn(function()
	while true do
		if isFarming then
			runAutoFarm()
		end
		task.wait(0.3)
	end
end)

-- Bật / Tắt nút
toggleButton.MouseButton1Click:Connect(function()
	if dragMoved then
		return
	end

	isFarming = not isFarming
	if isFarming then
		toggleButton.Text = "Auto Farm: ON"
		toggleButton.BackgroundColor3 = Color3.fromRGB(40, 167, 69)
	else
		toggleButton.Text = "Auto Farm: OFF"
		toggleButton.BackgroundColor3 = Color3.fromRGB(220, 53, 69)
	end
end)
