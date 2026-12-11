local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local oldGui = PlayerGui:FindFirstChild("TreeKillAuraTestMenu")
if oldGui then
	oldGui:Destroy()
end

local TreeKillAuraEnabled = false
local TreeKillAuraRunning = false
local isMinimized = false

local TREE_MAX_RANGE = 120
local TREE_MAX_TARGETS = 5
local TREE_TICK_DELAY = 0.25
local DEFAULT_AXE_ID = "1_8826274111"

-- Bảng ID theo rìu (bạn có thể cập nhật thêm nếu bắt được ID mới từ SimpleSpy)
local axeDamageIDs = {
	["Old Axe"] = "1_8826274111",
	["Good Axe"] = "112_8982038982",
	["Strong Axe"] = "116_8982038982",
	["Chainsaw"] = "647_8992824875",
	["Spear"] = "196_8999010016",
}

local function getToolDamageObject()
	local remotes = ReplicatedStorage:FindFirstChild("RemoteEvents")
	if not remotes then
		return nil
	end
	local obj = remotes:FindFirstChild("ToolDamageObject")
	if obj and obj:IsA("RemoteFunction") then
		return obj
	end
	return nil
end

-- Quét vật phẩm có tên chứa "axe" trong Inventory và trả về (tool, damageId)
local function findAxeAndIdInInventory()
	local inventory = LocalPlayer:FindFirstChild("Inventory")
	if inventory then
		for _, item in ipairs(inventory:GetChildren()) do
			local itemName = tostring(item.Name)
			if itemName:lower():find("axe", 1, true) then
				local dmgId = axeDamageIDs[itemName] or DEFAULT_AXE_ID
				return item, dmgId
			end
		end
	end

	local backpack = LocalPlayer:FindFirstChild("Backpack")
	if backpack then
		for _, item in ipairs(backpack:GetChildren()) do
			local itemName = tostring(item.Name)
			if item:IsA("Tool") and itemName:lower():find("axe", 1, true) then
				local dmgId = axeDamageIDs[itemName] or DEFAULT_AXE_ID
				return item, dmgId
			end
		end
	end

	return nil, DEFAULT_AXE_ID
end

local function getTreePivotCFrame(treeModel)
	if not treeModel or not treeModel.Parent then
		return nil
	end
	if treeModel:IsA("Model") then
		local trunk = treeModel:FindFirstChild("Trunk")
		if trunk and trunk:IsA("BasePart") then
			return trunk.CFrame
		end
		if treeModel.PrimaryPart and treeModel.PrimaryPart:IsA("BasePart") then
			return treeModel.PrimaryPart.CFrame
		end
		local part = treeModel:FindFirstChildWhichIsA("BasePart", true)
		if part then
			return part.CFrame
		end
		local ok, cf = pcall(function()
			return treeModel:GetPivot()
		end)
		if ok then
			return cf
		end
	elseif treeModel:IsA("BasePart") then
		return treeModel.CFrame
	end
	return nil
end

local function isTreeCandidate(obj)
	if not obj or not obj:IsA("Model") then
		return false
	end
	local n = tostring(obj.Name):lower()
	return n:find("tree", 1, true) ~= nil or n:find("sapling", 1, true) ~= nil
end

local function collectTreeFolders()
	local folders = {}
	local map = Workspace:FindFirstChild("Map")
	if map then
		local foliage = map:FindFirstChild("Foliage")
		if foliage then
			table.insert(folders, foliage)
		end
		local landmarks = map:FindFirstChild("Landmarks")
		if landmarks then
			table.insert(folders, landmarks)
		end
	end
	return folders
end

local function getNearestTrees(originPos, maxDist, maxCount)
	local found = {}
	local seen = {}
	local folders = collectTreeFolders()

	for _, folder in ipairs(folders) do
		for _, desc in ipairs(folder:GetDescendants()) do
			if not seen[desc] and isTreeCandidate(desc) then
				local cf = getTreePivotCFrame(desc)
				if cf then
					local dist = (cf.Position - originPos).Magnitude
					if dist <= maxDist then
						seen[desc] = true
						table.insert(found, {
							model = desc,
							cf = cf,
							dist = dist,
						})
					end
				end
			end
		end
	end

	table.sort(found, function(a, b)
		return a.dist < b.dist
	end)

	local result = {}
	for i = 1, math.min(#found, maxCount) do
		table.insert(result, found[i])
	end
	return result
end

local function setTreeKillAura(state)
	TreeKillAuraEnabled = (state == true)
	if TreeKillAuraEnabled and not TreeKillAuraRunning then
		TreeKillAuraRunning = true
		task.spawn(function()
			while TreeKillAuraEnabled do
				pcall(function()
					local char = LocalPlayer.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					local remoteFn = getToolDamageObject()
					if hrp and hrp:IsA("BasePart") and remoteFn then
						local axeObj, damageId = findAxeAndIdInInventory()
						local targets = getNearestTrees(hrp.Position, TREE_MAX_RANGE, TREE_MAX_TARGETS)
						for _, entry in ipairs(targets) do
							if not TreeKillAuraEnabled then
								break
							end
							if entry.model and entry.model.Parent then
								pcall(function()
									remoteFn:InvokeServer(
										entry.model,
										axeObj,
										damageId,
										entry.cf,
										false
									)
								end)
								task.wait(0.04)
							end
						end
					end
				end)
				task.wait(TREE_TICK_DELAY)
			end
			TreeKillAuraRunning = false
		end)
	end
end

-- Giao diện menu test thu nhỏ / phóng to
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "TreeKillAuraTestMenu"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = PlayerGui

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.fromOffset(250, 125)
MainFrame.Position = UDim2.fromOffset(40, 90)
MainFrame.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 8)
MainCorner.Parent = MainFrame

local TopBar = Instance.new("Frame")
TopBar.Name = "TopBar"
TopBar.Size = UDim2.new(1, 0, 0, 32)
TopBar.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
TopBar.BorderSizePixel = 0
TopBar.Parent = MainFrame

local TopCorner = Instance.new("UICorner")
TopCorner.CornerRadius = UDim.new(0, 8)
TopCorner.Parent = TopBar

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -70, 1, 0)
TitleLabel.Position = UDim2.fromOffset(10, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextSize = 12
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.TextColor3 = Color3.fromRGB(240, 242, 248)
TitleLabel.Text = "TREE AURA + ID TEST"
TitleLabel.Parent = TopBar

local MinMaxBtn = Instance.new("TextButton")
MinMaxBtn.Name = "MinMaxBtn"
MinMaxBtn.Size = UDim2.fromOffset(26, 24)
MinMaxBtn.Position = UDim2.new(1, -58, 0.5, -12)
MinMaxBtn.BackgroundColor3 = Color3.fromRGB(52, 56, 70)
MinMaxBtn.Font = Enum.Font.GothamBold
MinMaxBtn.TextSize = 14
MinMaxBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
MinMaxBtn.Text = "-"
MinMaxBtn.Parent = TopBar

local MinMaxCorner = Instance.new("UICorner")
MinMaxCorner.CornerRadius = UDim.new(0, 6)
MinMaxCorner.Parent = MinMaxBtn

local CloseBtn = Instance.new("TextButton")
CloseBtn.Name = "CloseBtn"
CloseBtn.Size = UDim2.fromOffset(26, 24)
CloseBtn.Position = UDim2.new(1, -28, 0.5, -12)
CloseBtn.BackgroundColor3 = Color3.fromRGB(150, 45, 45)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 12
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.Text = "X"
CloseBtn.Parent = TopBar

local CloseCorner = Instance.new("UICorner")
CloseCorner.CornerRadius = UDim.new(0, 6)
CloseCorner.Parent = CloseBtn

local BodyFrame = Instance.new("Frame")
BodyFrame.Name = "BodyFrame"
BodyFrame.Size = UDim2.new(1, -20, 1, -44)
BodyFrame.Position = UDim2.fromOffset(10, 38)
BodyFrame.BackgroundTransparency = 1
BodyFrame.Parent = MainFrame

local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Name = "TreeAuraToggleBtn"
ToggleBtn.Size = UDim2.new(1, 0, 0, 44)
ToggleBtn.Position = UDim2.fromOffset(0, 10)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(45, 49, 62)
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextSize = 13
ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleBtn.Text = "Kill Aura Cây: OFF"
ToggleBtn.Parent = BodyFrame

local ToggleCorner = Instance.new("UICorner")
ToggleCorner.CornerRadius = UDim.new(0, 8)
ToggleCorner.Parent = ToggleBtn

local function refreshToggleVisual()
	if TreeKillAuraEnabled then
		ToggleBtn.Text = "Kill Aura Cây: ON"
		ToggleBtn.BackgroundColor3 = Color3.fromRGB(36, 130, 76)
	else
		ToggleBtn.Text = "Kill Aura Cây: OFF"
		ToggleBtn.BackgroundColor3 = Color3.fromRGB(45, 49, 62)
	end
end

ToggleBtn.MouseButton1Click:Connect(function()
	setTreeKillAura(not TreeKillAuraEnabled)
	refreshToggleVisual()
end)

MinMaxBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	if isMinimized then
		BodyFrame.Visible = false
		MainFrame.Size = UDim2.fromOffset(250, 32)
		MinMaxBtn.Text = "+"
	else
		MainFrame.Size = UDim2.fromOffset(250, 125)
		BodyFrame.Visible = true
		MinMaxBtn.Text = "-"
	end
end)

CloseBtn.MouseButton1Click:Connect(function()
	setTreeKillAura(false)
	ScreenGui:Destroy()
end)
