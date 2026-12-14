-- Raw Module: Auto Cứu Người Khác (Dùng chung nút nổi menu chính)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()

local env = (type(getgenv) == "function" and getgenv()) or _G
if env.AutoRevivePlayersActive == nil then
	env.AutoRevivePlayersActive = false
end

local autoReviveSession = tonumber(env.__HKM_AutoReviveSession) or 0
local autoReviveWatcherConn = nil
local autoReviveBurstScheduled = false
local autoReviveLastBurst = 0
local autoReviveCachedItem = nil
local autoReviveLastCacheTime = 0
local autoReviveItemCooldowns = setmetatable({}, { __mode = "k" })

local CACHE_TTL = 3.0
local BURST_COOLDOWN = 0.25
local ITEM_COOLDOWN = 0.50
local PRIORITY_NAMES = { "Bandage", "MedKit" }

local function isActive(sessionId)
	return env.AutoRevivePlayersActive == true and tonumber(env.__HKM_AutoReviveSession) == sessionId
end

local function isReviveItemName(name)
	local lower = tostring(name or ""):lower()
	return lower:find("bandage", 1, true) ~= nil or lower:find("medkit", 1, true) ~= nil
end

local function isValidReviveItem(obj)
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

local function findBestReviveItem(forceRefresh)
	local now = os.clock()
	if not forceRefresh and autoReviveCachedItem and autoReviveCachedItem.Parent then
		if (now - autoReviveLastCacheTime) < CACHE_TTL then
			return autoReviveCachedItem
		end
	end

	local bestObj = nil
	local bestScore = math.huge

	local function consider(obj)
		if not obj or not obj.Parent or not isValidReviveItem(obj) then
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
		for _, exactName in ipairs(PRIORITY_NAMES) do
			consider(tempStorage:FindFirstChild(exactName))
			if bestScore <= 2 then
				autoReviveCachedItem = bestObj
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
		for _, exactName in ipairs(PRIORITY_NAMES) do
			consider(itemsFolder:FindFirstChild(exactName))
			if bestScore <= 2 then
				autoReviveCachedItem = bestObj
				autoReviveLastCacheTime = now
				return bestObj
			end
		end
		for _, child in ipairs(itemsFolder:GetChildren()) do
			consider(child)
			if bestScore <= 2 then
				autoReviveCachedItem = bestObj
				autoReviveLastCacheTime = now
				return bestObj
			end
		end
	end

	autoReviveCachedItem = bestObj
	autoReviveLastCacheTime = now
	return bestObj
end

local function pullSingleReviveItem(remoteEvents, candidate, sessionId)
	if not isActive(sessionId) or not candidate or not candidate.Parent then
		return
	end
	local now = os.clock()
	local lastPull = autoReviveItemCooldowns[candidate]
	if lastPull and (now - lastPull) < ITEM_COOLDOWN then
		return
	end
	autoReviveItemCooldowns[candidate] = now

	local requestHotbar = remoteEvents and remoteEvents:FindFirstChild("RequestHotbarItem")
	local startDrag = remoteEvents and remoteEvents:FindFirstChild("RequestStartDraggingItem")
	local stopDrag = remoteEvents and remoteEvents:FindFirstChild("StopDraggingItem")

	if requestHotbar then
		if requestHotbar:IsA("RemoteFunction") then
			task.spawn(function()
				if not isActive(sessionId) then
					return
				end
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

local function findDownedBodies()
	local found = {}
	local seen = {}
	local selfBodyName = LocalPlayer.Name .. " Body"
	local charsFolder = Workspace:FindFirstChild("Characters")
	if charsFolder then
		for _, child in ipairs(charsFolder:GetChildren()) do
			if child and child.Parent and not seen[child] and child.Name ~= selfBodyName and child.Name:sub(-5) == " Body" then
				seen[child] = true
				table.insert(found, child)
			end
		end
	end
	return found
end

local function reviveBodyOnce(body, remoteEvents, sessionId)
	if not isActive(sessionId) or not body or not body.Parent or not remoteEvents then
		
