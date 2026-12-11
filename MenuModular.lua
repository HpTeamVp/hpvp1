local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local oldGui = PlayerGui:FindFirstChild("TreeKillAuraMenu")
if oldGui then
	oldGui:Destroy()
end

local TreeKillAuraEnabled = false
local TreeKillAuraRunning = false
local isMinimized = false
local maxSpeed = true

local TREE_MAX_RANGE = 120
local TREE_MAX_TARGETS = 5

local baseIdInput = "1_8826274111"
local hitCounter = 1
local idSuffix = "_8826274111"
local activeBillboards = {}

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

local function isAxeName(name)
	return tostring(name or ""):lower():find("axe", 1, true) ~= nil
end

local function getEquippedAxe()
	local char = LocalPlayer.Character
	if not char then
		return nil
	end
	for _, item in ipairs(char:GetChildren()) do
		if isAxeName(item.Name) then
			return item
		end
	end
	return nil
end

local function findAxeInContainers()
	local backpack = LocalPlayer:FindFirstChild("Backpack")
	if backpack then
		for _, item in ipairs(backpack:GetChildren()) do
			if isAxeName(item.Name) then
				return item
			end
		end
	end

	local inventory = LocalPlayer:FindFirstChild("Inventory")
	if inventory then
		for _, item in ipairs(inventory:GetChildren()) do
			if isAxeName(item.Name) then
				return item
			end
		end
	end

	return nil
end

local function forceEquipAxe()
	local equipped = getEquippedAxe()
	if equipped then
		return equipped
	end

	local char = LocalPlayer.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	local axe = findAxeInContainers()
	if not axe then
		return nil
	end

	if char and axe.Parent ~= char and humanoid and axe:IsA("Tool") then
		pcall(function()
			humanoid:EquipTool(axe)
		end)
	end

	return getEquippedAxe() or axe
end

local function getTreeHealthInfo(treeModel)
	if not treeModel or not treeModel.Parent then
		return nil, nil
	end

	local curVal, maxVal = nil, nil
	local curNames = { "health", "hp", "currenthealth", "curhp", "durability" }
	local maxNames = { "maxhealth", "maxhp", "totalhealth", "maxdurability" }

	local function checkNameMatch(nameLower, list)
		for _, k in ipairs(list) do
			if nameLower == k or nameLower:find(k, 1, true) ~= nil then
				return true
			end
		end
		return false
	end

	for attrName, attrVal in pairs(treeModel:GetAttributes()) do
		if typeof(attrVal) == "number" then
			local n = tostring(attrName):lower()
			if checkNameMatch(n, maxNames) and not maxVal then
				maxVal = attrVal
			elseif checkNameMatch(n, curNames) and not curVal then
				curVal = attrVal
			end
		end
	end

	for _, desc in ipairs(treeModel:GetDescendants()) do
		if desc:IsA("NumberValue") or desc:IsA("IntValue") then
			local n = tostring(desc.Name):lower()
			if checkNameMatch(n, maxNames) and not maxVal then
				maxVal = desc.Value
			elseif checkNameMatch(n, curNames) and not curVal then
				curVal = desc.Value
			end
		end
	end

	return curVal, maxVal
end

local function formatHpText(curHp, maxHp)
	if type(curHp) == "number" then
		local curText = string.format("%.0f", curHp)
		if type(maxHp) == "number" and maxHp > 0 then
			return string.format("HP: %s/%s", curText, string.format("%.0f", maxHp))
		end
		return string.format("HP: %s", curText)
	end
	return "HP: N/A"
end

local function clearAllTreeBillboards()
	for treeModel, bb in pairs(activeBillboards) do
		if bb and bb.Parent then
			bb:Destroy()
		end
		activeBillboards[treeModel] = nil
	end
end

local function cleanupInvalidBillboards()
	for treeModel, bb in pairs(activeBillboards) do
		if not treeModel or not treeModel.Parent or not bb or not bb.Parent then
			if bb and bb.Parent then
				bb:Destroy()
			end
			activeBillboards[treeModel] = nil
		end
	end
end

local function updateTrunkHpBillboard(entry)
	if not entry or not entry.model or not entry.model.Parent then
		return
	end
	local adorneePart = entry.trunk or entry.part
	if not adorneePart or not adorneePart:IsA("BasePart") then
		return
	end

	local curHp, maxHp = getTreeHealthInfo(entry.model)
	local hpStr = formatHpText(curHp, maxHp)

	local bb = activeBillboards[entry.model]
	if not bb or not bb.Parent then
		bb = Instance.new("BillboardGui")
		bb.Name = "TreeTrunkHpGui"
		bb.Size = UDim2.fromOffset(110, 28)
		bb.StudsOffset = Vector3.new(0, 2.5, 0)
		bb.AlwaysOnTop = true
		bb.MaxDistance = 140
		bb.Adornee = adorneePart
		bb.Parent = adorneePart

		local lbl = Instance.new("TextLabel")
		lbl.Name = "TrunkHpLabel"
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
		lbl.BackgroundTransparency = 0.25
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 12
		lbl.TextColor3 = Color3.fromRGB(120, 245, 170)
		lbl.Parent = bb

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = lbl

		activeBillboards[entry.model] = bb
	else
		bb.Adornee = adorneePart
	end

	local lbl = bb:FindFirstChild("TrunkHpLabel")
	if lbl and lbl:IsA("TextLabel") then
		lbl.Text = hpStr
	end
end

local function getTreePartsAndCFrame(treeModel)
	if not treeModel or not treeModel.Parent then
		return nil, nil, nil
	end

	local trunk = treeModel:IsA("Model") and treeModel:FindFirstChild("Trunk") or nil
	local trunkPart = (trunk and trunk:IsA("BasePart")) and trunk or nil

	if treeModel:IsA("Model") then
		if trunkPart then
			return trunkPart, trunkPart, trunkPart.CFrame
		end
		if treeModel.PrimaryPart and treeModel.PrimaryPart:IsA("BasePart") then
			return nil, treeModel.PrimaryPart, treeModel.PrimaryPart.CFrame
		end
		local part = treeModel:FindFirstChildWhichIsA("BasePart", true)
		if part then
			return nil, part, part.CFrame
		end
		local ok, cf = pcall(function()
			return treeModel:GetPivot()
		end)
		if ok then
			return nil, nil, cf
		end
	elseif treeModel:IsA("BasePart") then
		return treeModel, treeModel, treeModel.CFrame
	end
	return nil, nil, nil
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
				local trunkPart, part, cf = getTreePartsAndCFrame(desc)
				if cf then
					local dist = (cf.Position - originPos).Magnitude
					if dist <= maxDist then
						seen[desc] = true
						table.insert(found, {
							model = desc,
							trunk = trunkPart,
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

local function buildNearHitCFrame(treeCf, hrp)
	local dir = treeCf.Position - hrp.Position
	local flatDir = Vector3.new(dir.X, 0, dir.Z)
	if flatDir.Magnitude > 0.01 then
		flatDir = flatDir.Unit
	else
		flatDir = hrp.CFrame.LookVector
	end
	local hitPos = hrp.Position + flatDir * math.min(dir.Magnitude, 6)
	return CFrame.lookAt(hitPos, treeCf.Position)
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "TreeKillAuraMenu"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = PlayerGui

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.fromOffset(265, 224)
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
TitleLabel.Text = "TREE KILL AURA"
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

local StatusLabel = Instance.new("TextLabel")
StatusLabel.Name = "StatusLabel"
StatusLabel.Size = UDim2.new(1, 0, 0, 24)
StatusLabel.Position = UDim2.fromOffset(0, 0)
StatusLabel.BackgroundColor3 = Color3.fromRGB(22, 25, 33)
StatusLabel.Font = Enum.Font.GothamBold
StatusLabel.TextSize = 11
StatusLabel.TextColor3 = Color3.fromRGB(130, 235, 175)
StatusLabel.TextTruncate = Enum.TextTruncate.AtEnd
StatusLabel.Text = "Auto-Equip Axe: Ready"
StatusLabel.Parent = BodyFrame

local StatusCorner = Instance.new("UICorner")
StatusCorner.CornerRadius = UDim.new(0, 6)
StatusCorner.Parent = StatusLabel

local IdBox = Instance.new("TextBox")
IdBox.Name = "IdBox"
IdBox.Size = UDim2.new(1, 0, 0, 30)
IdBox.Position = UDim2.fromOffset(0, 30)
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

local SpeedBtn = Instance.new("TextButton")
SpeedBtn.Name = "SpeedBtn"
SpeedBtn.Size = UDim2.new(1, 0, 0, 30)
SpeedBtn.Position = UDim2.fromOffset(0, 66)
SpeedBtn.BackgroundColor3 = Color3.fromRGB(52, 58, 76)
SpeedBtn.Font = Enum.Font.GothamBold
SpeedBtn.TextSize = 11
SpeedBtn.TextColor3 = Color3.fromRGB(230, 235, 245)
SpeedBtn.Text = "Speed: MAX (0.01s)"
SpeedBtn.Parent = BodyFrame

local SpeedCorner = Instance.new("UICorner")
SpeedCorner.CornerRadius = UDim.new(0, 6)
SpeedCorner.Parent = SpeedBtn

SpeedBtn.MouseButton1Click:Connect(function()
	maxSpeed = not maxSpeed
	if maxSpeed then
		SpeedBtn.Text = "Speed: MAX (0.01s)"
	else
		SpeedBtn.Text = "Speed: Nhanh (0.04s)"
	end
end)

local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Name = "TreeAuraToggleBtn"
ToggleBtn.Size = UDim2.new(1, 0, 0, 42)
ToggleBtn.Position = UDim2.fromOffset(0, 102)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(45, 49, 62)
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextSize = 13
ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleBtn.Text = "Kill Aura Cây: OFF"
ToggleBtn.Parent = BodyFrame

local ToggleCorner = Instance.new("UICorner")
ToggleCorner.CornerRadius = UDim.new(0, 8)
ToggleCorner.Parent = ToggleBtn

local function setTreeKillAura(state)
	TreeKillAuraEnabled = (state == true)
	if not TreeKillAuraEnabled then
		clearAllTreeBillboards()
	end
	if TreeKillAuraEnabled and not TreeKillAuraRunning then
		TreeKillAuraRunning = true
		task.spawn(function()
			while TreeKillAuraEnabled do
				local tickDelay = maxSpeed and 0.01 or 0.04
				pcall(function()
					cleanupInvalidBillboards()
					local char = LocalPlayer.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					local remoteFn = getToolDamageObject()
					if hrp and hrp:IsA("BasePart") and remoteFn then
						local axeObj = forceEquipAxe()
						local targets = getNearestTrees(hrp.Position, TREE_MAX_RANGE, TREE_MAX_TARGETS)
						if #targets > 0 then
							StatusLabel.Text = string.format("Axe: %s | %.0fm", tostring(axeObj or "None"), targets[1].dist)
							for _, entry in ipairs(targets) do
								updateTrunkHpBillboard(entry)
							end
						else
							StatusLabel.Text = string.format("Axe: %s | Không có cây", tostring(axeObj or "None"))
						end

						if axeObj then
							for _, entry in ipairs(targets) do
								if not TreeKillAuraEnabled then
									break
								end
								if entry.model and entry.model.Parent then
									local dmgId = nextDamageId()
									local hitCf = buildNearHitCFrame(entry.cf, hrp)
									task.spawn(function()
										pcall(function()
											remoteFn:InvokeServer(
												entry.model,
												axeObj,
												dmgId,
												hitCf,
												false
											)
										end)
										if entry.model and entry.model.Parent then
											updateTrunkHpBillboard(entry)
										end
									end)
								end
							end
						end
					end
				end)
				task.wait(tickDelay)
			end
			clearAllTreeBillboards()
			TreeKillAuraRunning = false
		end)
	end
end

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
		MainFrame.Size = UDim2.fromOffset(265, 32)
		MinMaxBtn.Text = "+"
	else
		MainFrame.Size = UDim2.fromOffset(265, 224)
		BodyFrame.Visible = true
		MinMaxBtn.Text = "-"
	end
end)

CloseBtn.MouseButton1Click:Connect(function()
	setTreeKillAura(false)
	ScreenGui:Destroy()
end)
