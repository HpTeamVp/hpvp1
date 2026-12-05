--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

-- Đường dẫn thư mục vật phẩm & Remotes
local itemsFolder = workspace:WaitForChild("Items")
local remoteFolder = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage

local requestStartDragging = remoteFolder:FindFirstChild("RequestStartDragging", true) :: RemoteEvent?
local stopDraggingItem = remoteFolder:FindFirstChild("StopDraggingItem", true) :: RemoteEvent?

local isFarming = false
local targetNames: { [string]: boolean } = {
	Log = true,
	Coal = true,
}

local DRAG_COOLDOWN = 0.25
local HOLD_TIME = 0.15
local RETRY_DELAY = 1.0

local lastDragTime = 0
local draggedCache: { [Instance]: number } = {}

-- 1. Nút nổi kéo thả tự do On/Off
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "DragAutoFarmUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

local toggleButton = Instance.new("TextButton")
toggleButton.Name = "DragFarmBtn"
toggleButton.Size = UDim2.new(0, 165, 0, 45)
toggleButton.Position = UDim2.new(0.5, -82, 0.15, 0)
toggleButton.BackgroundColor3 = Color3.fromRGB(220, 53, 69)
toggleButton.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleButton.Font = Enum.Font.GothamBold
toggleButton.TextSize = 14
toggleButton.Text = "Drag Farm: OFF"
toggleButton.Parent = screenGui

local uiCorner = Instance.new("UICorner")
uiCorner.CornerRadius = UDim.new(0, 10)
uiCorner.Parent = toggleButton

-- Kéo thả nút nổi (PC + Mobile)
local isDraggingUI = false
local dragMoved = false
local dragStart: Vector3
local startPos: UDim2

toggleButton.InputBegan:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		isDraggingUI = true
		dragMoved = false
		dragStart = input.Position
		startPos = toggleButton.Position

		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				isDraggingUI = false
			end
		end)
	end
end)

UserInputService.InputChanged:Connect(function(input: InputObject)
	if isDraggingUI and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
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

-- 2. Hàm hỗ trợ vị trí & lọc vật phẩm
local function getPlayerPosition(): Vector3?
	local character = localPlayer.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if rootPart then rootPart.Position else nil
end

local function findCampfirePosition(): Vector3?
	for _, obj in ipairs(workspace:GetDescendants()) do
		if string.find(string.lower(obj.Name), "campfire") and (obj:IsA("Model") or obj:IsA("BasePart")) then
			if obj:IsA("Model") then
				local pivot = obj:GetPivot()
				return pivot.Position + Vector3.new(0, 2, 0)
			else
				return obj.Position + Vector3.new(0, 2, 0)
			end
		end
	end
	return nil
end

local function cleanupCache()
	local now = os.clock()
	for inst, ts in pairs(draggedCache) do
		if (not inst.Parent) or (now - ts > 5) then
			draggedCache[inst] = nil
		end
	end
end

local function findNextItem(): Instance?
	local now = os.clock()
	for _, item in ipairs(itemsFolder:GetChildren()) do
		if targetNames[item.Name] and item.Parent == itemsFolder then
			local lastTry = draggedCache[item]
			if not lastTry or (now - lastTry) >= RETRY_DELAY then
				return item
			end
		end
	end
	return nil
end

-- 3. Thực hiện Start Drag -> Di chuyển/Đặt -> Stop Drag
local function performDragCycle()
	if not requestStartDragging or not stopDraggingItem then
		return
	end

	local now = os.clock()
	if (now - lastDragTime) < DRAG_COOLDOWN then
		return
	end

	local item = findNextItem()
	if not item then
		return
	end

	local targetPos = findCampfirePosition() or getPlayerPosition()
	if not targetPos then
		return
	end

	lastDragTime = now
	draggedCache[item] = now

	-- Bắt đầu kéo vật phẩm
	requestStartDragging:FireServer(item)
	task.wait(HOLD_TIME)

	-- Nếu item là Model hoặc BasePart trên client, thử dịch tới vị trí đích trước khi StopDraggingItem
	if item:IsA("Model") then
		pcall(function()
			item:PivotTo(CFrame.new(targetPos))
		end)
	elseif item:IsA("BasePart") then
		pcall(function()
			item.Position = targetPos
		end)
	end

	-- Kết thúc kéo / thả vật phẩm
	stopDraggingItem:FireServer(item, targetPos)
end

-- Vòng lặp chính
task.spawn(function()
	while true do
		if isFarming then
			cleanupCache()
			performDragCycle()
		end
		task.wait(0.2)
	end
end)

-- Bật / Tắt nút
toggleButton.MouseButton1Click:Connect(function()
	if dragMoved then
		return
	end

	isFarming = not isFarming
	if isFarming then
		toggleButton.Text = "Drag Farm: ON"
		toggleButton.BackgroundColor3 = Color3.fromRGB(40, 167, 69)
	else
		toggleButton.Text = "Drag Farm: OFF"
		toggleButton.BackgroundColor3 = Color3.fromRGB(220, 53, 69)
	end
end)
