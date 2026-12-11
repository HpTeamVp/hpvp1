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
local useTrunkCFrame = true

local TREE_MAX_RANGE = 120
local TREE_MAX_TARGETS = 5
local TREE_TICK_DELAY = 0.25

local baseIdInput = "1_8826274111"
local hitCounter = 1
local idSuffix = "_8826274111"

local function syncIdPattern(rawId)
	local str = tostring(rawId or "")
	local numStr, rest = str:match("^(%d+)(_.*)$")
	if numStr and rest then
		hitCounter = tonumber(numStr) or 1
		idSuffix = rest
		baseIdInput = tostring(hitCounter) .. idSuffix
	else
		hitCounter = 1
		idSuffix = "_8826274111"
		baseIdInput = "1" .. idSuffix
	end
end

local function nextDamageId()
	local currentId = tostring(hitCounter) .. idSuffix
	hitCounter += 1
	return currentId
end

syncIdPattern(baseIdInput)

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

local function findAxeInInventory()
	local inventory = LocalPlayer:FindFirstChild("Inventory")
	if inventory then
		for _, item in ipairs(inventory:GetChildren()) do
			if tostring(item.Name):lower():find("axe", 1, true) then
				return item
			end
		end
	end

	local backpack = LocalPlayer:FindFirstChild("Backpack")
	if backpack then
		for _, item in ipairs(backpack:GetChildren()) do
			if item:IsA("Tool") and tostring(item.Name):lower():find("axe", 1, true) then
				return item
			end
		end
	end

	return nil
end

local function getTreePartAndCFrame(treeModel)
	if not treeModel or not treeModel.Parent then
		return nil, nil
	end
	if treeModel:IsA("Model") then
		local trunk = treeModel:FindFirstChild("Trunk")
		if trunk and trunk:IsA("BasePart") then
			return trunk, trunk.CFrame
		end
		if treeModel.PrimaryPart and treeModel.PrimaryPart:IsA("BasePart") then
			return treeModel.PrimaryPart, treeModel.PrimaryPart.CFrame
		end
		local part = treeModel:FindFirstChildWhichIsA("BasePart", true)
		if part then
			return part, part.CFrame
		end
		local ok, cf = pcall(function()
			return treeModel:GetPivot()
		end)
		if ok then
			return nil, cf
		end
	elseif treeModel:IsA("BasePart") then
		return treeModel, treeModel.CFrame
	end
	return nil, nil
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
				local part, cf = getTreePartAndCFrame(desc)
				if cf then
					local dist = (cf.Position - originPos).Magnitude
					if dist <= maxDist then
						seen[desc] = true
						table.insert(found, {
							model = desc,
							part = part,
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

local function buildHitCFrame(entry, hrp)
	if useTrunkCFrame then
		return entry.cf
	end
	-- Điểm nằm giữa HRP và cây để mô phỏng vị trí tương tác gần hơn
	local dir = (entry.cf.Position - hrp.Position)
	local flatDir = Vector3.new(dir.X, 0, dir.Z)
	if flatDir.Magnitude > 0.01 then
		flatDir = flatDir.Unit
	else
		flatDir = hrp.CFrame.LookVector
	end
	local hitPos = hrp.Position + flatDir * math.min(dir.Magnitude, 6)
	return CFrame.lookAt(hitPos, entry.cf.Position)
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
						local axeObj = findAxeInInventory()
						local targets = getNearestTrees(hrp.Position, TREE_MAX_RANGE, TREE_MAX_TARGETS)
						for _, entry in ipairs(targets) do
							if not TreeKillAuraEnabled then
								break
							end
							if entry.model and entry.model.Parent then
								local dmgId = nextDamageId()
								local hitCf = buildHitCFrame(entry, hrp)
								pcall(function()
									remoteFn:InvokeServer(
										entry.model,
										axeObj,
										dmgId,
										hitCf,
										false
									)
								end)
								task.wait(0.05)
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

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "TreeKillAuraTestMenu"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = PlayerGui

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.fromOffset(260, 200)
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
TitleLabel.Text = "TREE AURA V2"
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
BodyFrame.Size = UDim2.new(1, -20, 1, -42)
BodyFrame.Position = UDim2.fromOffset(10, 36)
BodyFrame.BackgroundTransparency = 1
BodyFrame.Parent = MainFrame

local IdBox = Instance.new("TextBox")
IdBox.Name = "IdBox"
IdBox.Size = UDim2.new(1, 0, 0, 30)
IdBox.Position = UDim2.fromOffset(0, 2)
IdBox.BackgroundColor3 = Color3.fromRGB(38, 42, 54)
IdBox.Font = Enum.Font.Code
IdBox.TextSize = 12
IdBox.TextColor3 = Color3.fromRGB(255, 255, 255)
IdBox.PlaceholderText = "ID bat dau (vd: 1_8826274111)"
IdBox.Text = baseIdInput
IdBox.ClearTextOnFocus = false
IdBox.Parent = BodyFrame

local IdCorner = Instance.new("UICorner")
IdCorner.CornerRadius = UDim.new(0, 6)
IdCorner.Parent = IdBox

IdBox.FocusLost:Connect(function()
	if IdBox.Text ~= "" then
		syncIdPattern(IdBox.Text)
		IdBox.Text = baseIdInput
	end
end)

local CfModeBtn = Instance.new("TextButton")
CfModeBtn.Name = "CfModeBtn"
CfModeBtn.Size = UDim2.new(1, 0, 0, 30)
CfModeBtn.Position = UDim2.fromOffset(0, 38)
CfModeBtn.BackgroundColor3 = Color3.fromRGB(52, 58, 76)
CfModeBtn.Font = Enum.Font.GothamBold
CfModeBtn.TextSize = 11
CfModeBtn.TextColor3 = Color3.fromRGB(230, 235, 245)
CfModeBtn.Text = "CF Mode: Tree CFrame"
CfModeBtn.Parent = BodyFrame

local CfCorner = Instance.new("UICorner")
CfCorner.CornerRadius = UDim.new(0, 6)
CfCorner.Parent = CfModeBtn

CfModeBtn.MouseButton1Click:Connect(function()
	useTrunkCFrame = not useTrunkCFrame
	if useTrunkCFrame then
		CfModeBtn.Text = "CF Mode: Tree CFrame"
	else
		CfModeBtn.Text = "CF Mode: Near Hit"
	end
end)

local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Name = "TreeAuraToggleBtn"
ToggleBtn.Size = UDim2.new(1, 0, 0, 42)
ToggleBtn.Position = UDim2.fromOffset(0, 76)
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
	if not TreeKillAuraEnabled and IdBox.Text ~= "" then
		syncIdPattern(IdBox.Text)
		IdBox.Text = baseIdInput
	end
	setTreeKillAura(not TreeKillAuraEnabled)
	refreshToggleVisual()
end)

MinMaxBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	if isMinimized then
		BodyFrame.Visible = false
		MainFrame.Size = UDim2.fromOffset(260, 32)
		MinMaxBtn.Text = "+"
	else
		MainFrame.Size = UDim2.fromOffset(260, 200)
		BodyFrame.Visible = true
		MinMaxBtn.Text = "-"
	end
end)

CloseBtn.MouseButton1Click:Connect(function()
	setTreeKillAura(false)
	ScreenGui:Destroy()
end)
