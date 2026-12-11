local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer

local TreeKillAuraEnabled = false
local TreeKillAuraRunning = false

local TREE_MAX_RANGE = 120
local TREE_MAX_TARGETS = 5
local TREE_TICK_DELAY = 0.25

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

-- Quét vật phẩm có tên chứa "axe" trong Inventory (dự phòng sang Backpack nếu cần)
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
						local axeObj = findAxeInInventory()
						local targets = getNearestTrees(hrp.Position, TREE_MAX_RANGE, TREE_MAX_TARGETS)
						for _, entry in ipairs(targets) do
							if not TreeKillAuraEnabled then
								break
							end
							if entry.model and entry.model.Parent then
								pcall(function()
									-- Tham số [3] để nil (không dùng ID)
									remoteFn:InvokeServer(
										entry.model,
										axeObj,
										nil,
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

-- Bật test:
setTreeKillAura(true)

-- Khi cần tắt test, đổi thành:
-- setTreeKillAura(false)
