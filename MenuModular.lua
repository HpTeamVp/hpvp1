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

local TREE_MAX_RANGE = 120
local TREE_MAX_TARGETS = 4
local LOOP_DELAY = 0.06
local CACHE_INTERVAL = 0.75

local hitCounter = 1
local idSuffix = "_8982038982"

local cachedTrees = {}
local lastCacheTime = 0
local lastEquippedTool = nil
local lastEquipTime = 0

local TREE_KEYWORDS = {
	"tree",
	"sapling",
	"pine",
	"oak",
	"birch",
	"spruce",
	"palm",
	"maple",
	"willow",
	"cedar",
	"fir",
	"bush",
	"shrub",
	"stump",
}

local function nextDamageId()
	local currentId = tostring(hitCounter) .. idSuffix
	hitCounter += 1
	return currentId
end

local function getRemotes()
	local remotes = ReplicatedStorage:FindFirstChild("RemoteEvents")
	if not remotes then
		return nil, nil
	end
	local dmgObj = remotes:FindFirstChild("ToolDamageObject")
	local equipObj = remotes:FindFirstChild("EquipItemHandle")
	if dmgObj and dmgObj:IsA("RemoteFunction") then
		return dmgObj, equipObj
	end
	return nil, equipObj
end

local function isAxeName(name)
	return tostring(name or ""):lower():find("axe", 1, true) ~= nil
end

local function findAxeObj()
	local containers = {
		LocalPlayer:FindFirstChild("Inventory"),
		LocalPlayer:FindFirstChild("Backpack"),
		LocalPlayer.Character,
	}
	for _, container in ipairs(containers) do
		if container then
			for _, item in ipairs(container:GetChildren()) do
				if isAxeName(item.Name) then
					return item
				end
			end
		end
	end
	return nil
end

local function fakeEquipTool(equipRemote, toolObj)
	if not equipRemote or not toolObj then
		return
	end
	local now = os.clock()
	if toolObj == lastEquippedTool and (now - lastEquipTime) < 1.5 then
		return
	end
	lastEquippedTool = toolObj
	lastEquipTime = now
	pcall(function()
		if equipRemote:IsA("RemoteEvent") then
			equipRemote:FireServer("FireAllClients", toolObj)
		elseif equipRemote:IsA("RemoteFunction") then
			equipRemote:InvokeServer("FireAllClients", toolObj)
		end
	end)
end

local function isTreeCandidate(obj)
	if not obj or not obj:IsA("Model") then
		return false
	end
	if Players:GetPlayerFromCharacter(obj) or obj:FindFirstChildOfClass("Humanoid") then
		return false
	end

	local n = tostring(obj.Name):lower()
	for _, kw in ipairs(TREE_KEYWORDS) do
		if n:find(kw, 1, true) then
			return true
		end
	end

	for _, child in ipairs(obj:GetChildren()) do
		if child:IsA("BasePart") then
			local cn = tostring(child.Name):lower()
			if cn == "trunk" or cn:find("trunk", 1, true) or cn:find("wood", 1, true) then
				return true
			end
		end
	end

	return false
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

local function refreshTreeCache(force)
	local now = os.clock()
	if not force and (now - lastCacheTime) < CACHE_INTERVAL and #cachedTrees > 0 then
		return cachedTrees
	end
	lastCacheTime = now

	local list = {}
	local seen = {}
	local map = Workspace:FindFirstChild("Map")
	local roots = {}

	if map then
		for _, fName in ipairs({ "Foliage", "Landmarks" }) do
			local f = map:FindFirstChild(fName)
			if f then
				table.insert(roots, f)
			end
		end
		if #roots == 0 then
			table.insert(roots, map)
		end
	else
		table.insert(roots, Workspace)
	end

	for _, root in ipairs(roots) do
		for _, desc in ipairs(root:GetDescendants()) do
			if not seen[desc] and isTreeCandidate(desc) then
				seen[desc] = true
				table.insert(list, desc)
			end
		end
	end

	cachedTrees = list
	return cachedTrees
end

local function getNearestTrees(originPos, maxDist, maxCount)
	local pool = refreshTreeCache(false)
	local found = {}

	for _, model in ipairs(pool) do
		if model and model.Parent then
			local cf = getTreePivotCFrame(model)
			if cf then
				local dist = (cf.Position - originPos).Magnitude
				if dist <= maxDist then
					table.insert(found, { model = model, cf = cf, dist = dist })
				end
			end
		end
	end

	if #found == 0 then
		pool = refreshTreeCache(true)
		for _, model in ipairs(pool) do
			if model and model.Parent then
				local cf = getTreePivotCFrame(model)
				if cf then
					local dist = (cf.Position - originPos).Magnitude
					if dist <= maxDist then
						table.insert(found, { model = model, cf = cf, dist = dist })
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

local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Name = "TreeAuraToggleBtn"
ToggleBtn.Size = UDim2.fromOffset(170, 44)
ToggleBtn.Position = UDim2.fromOffset(40, 110)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(45, 49, 62)
ToggleBtn.BorderSizePixel = 0
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextSize = 13
ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleBtn.Active = true
ToggleBtn.Draggable = true
ToggleBtn.Text = "Kill Aura Cây: OFF"
ToggleBtn.Parent = ScreenGui

local ToggleCorner = Instance.new("UICorner")
ToggleCorner.CornerRadius = UDim.new(0, 8)
ToggleCorner.Parent = ToggleBtn

local function setTreeKillAura(state)
	TreeKillAuraEnabled = (state == true)
	if TreeKillAuraEnabled and not TreeKillAuraRunning then
		TreeKillAuraRunning = true
		refreshTreeCache(true)
		task.spawn(function()
			while TreeKillAuraEnabled do
				pcall(function()
					local char = LocalPlayer.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					local dmgRemote, equipRemote = getRemotes()
					if hrp and hrp:IsA("BasePart") and dmgRemote then
						local axeObj = findAxeObj()
						if axeObj then
							fakeEquipTool(equipRemote, axeObj)
							local targets = getNearestTrees(hrp.Position, TREE_MAX_RANGE, TREE_MAX_TARGETS)
							for _, entry in ipairs(targets) do
								if not TreeKillAuraEnabled then
									break
								end
								if entry.model and entry.model.Parent then
									local dmgId = nextDamageId()
									local hitCf = buildNearHitCFrame(entry.cf, hrp)
									pcall(function()
										dmgRemote:InvokeServer(
											entry.model,
											axeObj,
											dmgId,
											hitCf,
											false
										)
									end)
								end
							end
						end
					end
				end)
				task.wait(LOOP_DELAY)
			end
			TreeKillAuraRunning = false
		end)
	end
end

ToggleBtn.MouseButton1Click:Connect(function()
	setTreeKillAura(not TreeKillAuraEnabled)
	if TreeKillAuraEnabled then
		ToggleBtn.Text = "Kill Aura Cây: ON"
		ToggleBtn.BackgroundColor3 = Color3.fromRGB(36, 130, 76)
	else
		ToggleBtn.Text = "Kill Aura Cây: OFF"
		ToggleBtn.BackgroundColor3 = Color3.fromRGB(45, 49, 62)
	end
end)
