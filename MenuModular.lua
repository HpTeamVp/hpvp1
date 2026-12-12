--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AutoSelfRevive = {}

-- Cấu hình bật/tắt chức năng (có thể nối trực tiếp với Toggle trên Menu/UI)
AutoSelfRevive.Enabled = true
AutoSelfRevive.CheckInterval = 0.25
AutoSelfRevive.ReviveCooldown = 2.0

local localPlayer = Players.LocalPlayer
local isRunning = false
local isProcessingRevive = false
local lastReviveAttempt = 0

local function getRemoteEventsFolder(): Instance?
	return ReplicatedStorage:FindFirstChild("RemoteEvents")
end

local function getRequestHotbarItemRemote(): RemoteFunction?
	local remotes = getRemoteEventsFolder()
	if not remotes then
		return nil
	end
	local remote = remotes:FindFirstChild("RequestHotbarItem")
	if remote and remote:IsA("RemoteFunction") then
		return remote
	end
	return nil
end

local function getRequestRevivePlayerRemote(): RemoteEvent?
	local remotes = getRemoteEventsFolder()
	if not remotes then
		return nil
	end
	local remote = remotes:FindFirstChild("RequestRevivePlayer")
	if remote and remote:IsA("RemoteEvent") then
		return remote
	end
	return nil
end

local function getPlayerBodyTarget(): Instance?
	local charactersFolder = Workspace:FindFirstChild("Characters")
	if charactersFolder then
		local bodyByName = charactersFolder:FindFirstChild(localPlayer.Name .. " Body")
		if bodyByName then
			return bodyByName
		end

		local playerCharModel = charactersFolder:FindFirstChild(localPlayer.Name)
		if playerCharModel then
			return playerCharModel
		end
	end

	if localPlayer.Character then
		return localPlayer.Character
	end

	return nil
end

local function hasHealingItemInInventoryOrCharacter(): boolean
	local backpack = localPlayer:FindFirstChildOfClass("Backpack")
	if backpack then
		for _, item in ipairs(backpack:GetChildren()) do
			if item.Name == "MedKit" or item.Name == "Bandage" then
				return true
			end
		end
	end

	local character = localPlayer.Character
	if character then
		for _, item in ipairs(character:GetChildren()) do
			if item.Name == "MedKit" or item.Name == "Bandage" then
				return true
			end
		end
	end

	return false
end

local function findHealingItemOnMap(): Instance?
	local itemsFolder = Workspace:FindFirstChild("Items")
	if itemsFolder then
		local medKitInItems = itemsFolder:FindFirstChild("MedKit", true)
		if medKitInItems then
			return medKitInItems
		end

		local bandageInItems = itemsFolder:FindFirstChild("Bandage", true)
		if bandageInItems then
			return bandageInItems
		end
	end

	local tempStorage = ReplicatedStorage:FindFirstChild("TempStorage")
	if tempStorage then
		local bandageInTemp = tempStorage:FindFirstChild("Bandage", true)
		if bandageInTemp then
			return bandageInTemp
		end

		local medKitInTemp = tempStorage:FindFirstChild("MedKit", true)
		if medKitInTemp then
			return medKitInTemp
		end
	end

	for _, desc in ipairs(Workspace:GetDescendants()) do
		if desc.Name == "MedKit" or desc.Name == "Bandage" then
			return desc
		end
	end

	return nil
end

local function requestItemToHotbar(itemTarget: Instance): boolean
	local requestHotbar = getRequestHotbarItemRemote()
	if not requestHotbar then
		return false
	end

	local ok = pcall(function()
		requestHotbar:InvokeServer(itemTarget)
	end)

	return ok
end

local function sendReviveRequest(): boolean
	local reviveRemote = getRequestRevivePlayerRemote()
	local bodyTarget = getPlayerBodyTarget()
	if not reviveRemote or not bodyTarget then
		return false
	end

	local ok = pcall(function()
		reviveRemote:FireServer(bodyTarget)
	end)

	return ok
end

local function isPlayerDead(): boolean
	local character = localPlayer.Character
	if not character then
		return false
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return false
	end

	return humanoid.Health <= 0
end

local function attemptAutoSelfRevive()
	if isProcessingRevive then
		return
	end

	local now = os.clock()
	if now - lastReviveAttempt < AutoSelfRevive.ReviveCooldown then
		return
	end

	isProcessingRevive = true
	lastReviveAttempt = now

	local success, err = pcall(function()
		if not hasHealingItemInInventoryOrCharacter() then
			local foundItem = findHealingItemOnMap()
			if foundItem then
				requestItemToHotbar(foundItem)
				task.wait(0.2)
			end
		end

		sendReviveRequest()
	end)

	if not success then
		warn("[AutoSelfRevive] Lỗi khi thực hiện tự cứu:", err)
	end

	task.delay(0.5, function()
		isProcessingRevive = false
	end)
end

function AutoSelfRevive.SetEnabled(state: boolean)
	AutoSelfRevive.Enabled = (state == true)
	if AutoSelfRevive.Enabled then
		AutoSelfRevive.Start()
	end
end

function AutoSelfRevive.Start()
	AutoSelfRevive.Enabled = true
	if isRunning then
		return
	end

	isRunning = true
	task.spawn(function()
		while isRunning do
			if AutoSelfRevive.Enabled and isPlayerDead() then
				attemptAutoSelfRevive()
			end
			task.wait(AutoSelfRevive.CheckInterval)
		end
	end)
end

function AutoSelfRevive.Stop()
	AutoSelfRevive.Enabled = false
	isRunning = false
end

if AutoSelfRevive.Enabled then
	AutoSelfRevive.Start()
end

return AutoSelfRevive