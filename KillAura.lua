local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()

local env = (type(getgenv) == "function" and getgenv()) or _G
if env.KillAuraActive == nil then
	env.KillAuraActive = false
end
if env.KillAuraRadius == nil then
	env.KillAuraRadius = 100
end

local killAuraSession = tonumber(env.__HKM_KillAuraSession) or 0
local killAuraHitCounter = tonumber(env.__HKM_KillAuraHitCounter) or 0
local LOOP_DELAY = 0.08
local MIN_RADIUS = 10
local MAX_RADIUS = 500
local DEFAULT_RADIUS = 100

local function normalizeRadius(val)
	local num = tonumber(val)
	if not num then
		num = tonumber(env.KillAuraRadius) or DEFAULT_RADIUS
	end
	num = math.floor(num + 0.5)
	if num < MIN_RADIUS then
		return MIN_RADIUS
	end
	if num > MAX_RADIUS then
		return MAX_RADIUS
	end
	return num
end

env.KillAuraRadius = normalizeRadius(env.KillAuraRadius)

local function isActive(sessionId)
	return env.KillAuraActive == true and tonumber(env.__HKM_KillAuraSession) == sessionId
end

local function nextDamageId()
	killAuraHitCounter += 1
	env.__HKM_KillAuraHitCounter = killAuraHitCounter
	local playerPart = tostring(LocalPlayer.UserId or 0)
	return playerPart .. "_" .. tostring(killAuraHitCounter)
end

local function isWeaponTool(tool)
	if not tool or not tool:IsA("Tool") then
		return false
	end
	local lower = tool.Name:lower()
	if lower:find("bandage", 1, true) or lower:find("medkit", 1, true) or lower:find("sack", 1, true) then
		return false
	end
	return true
end

local function findWeaponTool()
	local character = LocalPlayer.Character
	if character then
		for _, child in ipairs(character:GetChildren()) do
			if isWeaponTool(child) then
				return child
			end
		end
	end

	local backpack = LocalPlayer:FindFirstChild("Backpack")
	if backpack then
		for _, child in ipairs(backpack:GetChildren()) do
			if isWeaponTool(child) then
				return child
			end
		end
	end

	return nil
end

local function ensureEquipped(tool, sessionId)
	if not isActive(sessionId) or not tool or not tool.Parent then
		return nil
	end
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return nil
	end
	if tool.Parent ~= character then
		pcall(function()
			humanoid:EquipTool(tool)
		end)
	end
	return tool
end

local function getDamageRemote()
	local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
	if not remoteEvents then
		return nil
	end
	local remote = remoteEvents:FindFirstChild("ToolDamageObject")
	if remote and (remote:IsA("RemoteFunction") or remote:IsA("RemoteEvent")) then
		return remote
	end
	return nil
end

local function getTargetPart(model)
	if not model or not model:IsA("Model") then
		return nil
	end
	local hrp = model:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		return hrp
	end
	local head = model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		return head
	end
	return model:FindFirstChildWhichIsA("BasePart")
end

local function fireDamage(remote, targetModel, tool, part, sessionId)
	if not isActive(sessionId) or not remote or not targetModel or not targetModel.Parent or not tool or not part then
		return
	end
	local dmgId = nextDamageId()
	local cf = CFrame.new(part.Position)

	if remote:IsA("RemoteFunction") then
		task.spawn(function()
			if not isActive(sessionId) then
				return
			end
			pcall(function()
				remote:InvokeServer(targetModel, tool, dmgId, cf)
			end)
		end)
	elseif remote:IsA("RemoteEvent") then
		pcall(function()
			remote:FireServer(targetModel, tool, dmgId, cf)
		end)
	end
end

local function runSession(sessionId)
	local charactersFolder = Workspace:FindFirstChild("Characters") or Workspace:WaitForChild("Characters", 10)

	while isActive(sessionId) do
		pcall(function()
			local folder = charactersFolder or Workspace:FindFirstChild("Characters")
			local character = LocalPlayer.Character
			local hrp = character and character:FindFirstChild("HumanoidRootPart")
			local remote = getDamageRemote()

			if hrp and hrp:IsA("BasePart") and remote and folder then
				local tool = findWeaponTool()
				if tool then
					ensureEquipped(tool, sessionId)
					local radius = normalizeRadius(env.KillAuraRadius)
					env.KillAuraRadius = radius

					for _, target in ipairs(folder:GetChildren()) do
						if not isActive(sessionId) then
							break
						end
						if target:IsA("Model") and target ~= character then
							local humanoid = target:FindFirstChildOfClass("Humanoid")
							if not humanoid or humanoid.Health > 0 then
								local part = getTargetPart(target)
								if part and (part.Position - hrp.Position).Magnitude <= radius then
									fireDamage(remote, target, tool, part, sessionId)
								end
							end
						end
					end
				end
			end
		end)

		if not isActive(sessionId) then
			break
		end
		task.wait(LOOP_DELAY)
	end
end

env.HKM_SetKillAuraRadius = function(val)
	local radius = normalizeRadius(val)
	env.KillAuraRadius = radius
	return radius
end

env.HKM_ApplyKillAuraRawState = function(state, incomingSession)
	local nextState = (state == true)
	env.KillAuraActive = nextState

	if tonumber(incomingSession) then
		killAuraSession = tonumber(incomingSession)
	else
		killAuraSession += 1
	end
	env.__HKM_KillAuraSession = killAuraSession

	if nextState then
		task.spawn(function()
			runSession(killAuraSession)
		end)
	end
end

if not env.__HKM_KillAuraWatcherStarted then
	env.__HKM_KillAuraWatcherStarted = true
	task.spawn(function()
		local lastState = (env.KillAuraActive == true)
		local lastSession = tonumber(env.__HKM_KillAuraSession) or 0
		if lastState then
			env.HKM_ApplyKillAuraRawState(true, lastSession > 0 and lastSession or nil)
			lastSession = tonumber(env.__HKM_KillAuraSession) or 0
		end

		while true do
			local currentState = (env.KillAuraActive == true)
			local currentSession = tonumber(env.__HKM_KillAuraSession) or 0
			if currentState ~= lastState or (currentState and currentSession ~= lastSession) then
				lastState = currentState
				lastSession = currentSession
				env.HKM_ApplyKillAuraRawState(currentState, currentSession > 0 and currentSession or nil)
			end
			task.wait(0.1)
		end
	end)
end
