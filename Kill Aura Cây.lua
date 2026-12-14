-- =========================================================
-- MODULE HOẠT ĐỘNG ĐỘC LẬP: KILL AURA CÂY (NẠP QUA LOADSTRING)
-- Đồng bộ trạng thái 2 chiều với Toggle Menu Chính & Nút Nổi
-- =========================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local env = (type(getgenv) == "function" and getgenv()) or _G

local DEFAULT_RANGE = 115
local MAX_TARGETS = 5
local LOOP_DELAY = 0.04
local CACHE_INTERVAL = 2.8
local MIN_FORCE_RESCAN = 1.5
local MAX_INFLIGHT = 10
local ID_SUFFIX = "_8982038982"

if env.TreeKillAuraActive == nil then
	env.TreeKillAuraActive = false
end
if env.TreeKillAuraRange == nil then
	env.TreeKillAuraRange = DEFAULT_RANGE
end
if env.__HKM_TreeKillAuraSession == nil then
	env.__HKM_TreeKillAuraSession = 0
end

local TREE_KILL_AURA_KEYWORDS = {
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

local hitCounter = 1
local cachedTargets = {}
local lastCacheTime = 0
local lastEquippedAxe = nil
local lastEquipTime = 0
local inFlightCalls = 0
local activeWorkerToken = 0

local function isSessionValid(token)
	return env.TreeKillAuraActive == true and env.__HKM_TreeKillAuraSession == token
end

local function nextDamageId()
	local id = tostring(hitCounter) .. ID_SUFFIX
	hitCounter += 1
	return id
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

local function fakeEquipAxe(equipRemote, axeObj)
	if not equipRemote or not axeObj then
		return
	end
	local now = os.clock()
	if axeObj == lastEquippedAxe and (now - lastEquipTime) < 2.0 then
		return
	end
	lastEquippedAxe = axeObj
	lastEquipTime = now
	pcall(function()
		if equipRemote:IsA("RemoteEvent") then
			equipRemote:FireServer("FireAllClients", axeObj)
		elseif equipRemote:IsA("RemoteFunction") then
			equipRemote:InvokeServer("FireAllClients", axeObj)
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
	for _, kw in ipairs(TREE_KILL_AURA_KEYWORDS) do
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

local function refreshTreeCache(force, token)
	local now = os.clock()
	if force then
		if (now - lastCacheTime) < MIN_FORCE_RESCAN and #cachedTargets > 0 then
			return cachedTargets
		end
	else
		if (now - lastCacheTime) < CACHE_INTERVAL and #cachedTargets > 0 then
			return cachedTargets
		end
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

	local step = 0
	for _, root in ipairs(roots) do
		for _, desc in ipairs(root:GetDescendants()) do
			if token and not isSessionValid(token) then
				return cachedTargets
			end
			step += 1
			if step >= 120 then
				step = 0
				task.wait()
			end
			if not seen[desc] and isTreeCandidate(desc) then
				seen[desc] = true
				table.insert(list, desc)
			end
		end
	end

	cachedTargets = list
	return cachedTargets
end

local function getNearestTargets(originPos, maxDist, maxCount)
	local pool = cachedTargets
	if #pool == 0 then
		return {}
	end
	local found = {}
	local sqMaxDist = maxDist * maxDist

	for _, model in ipairs(pool) do
		if model and model.Parent then
			local cf = getTreePivotCFrame(model)
			if cf then
				local delta = cf.Position - originPos
				local sqDist = delta.X * delta.X + delta.Y * delta.Y + delta.Z * delta.Z
				if sqDist <= sqMaxDist then
					table.insert(found, { model = model, cf = cf, dist = math.sqrt(sqDist) })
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

env.HKM_SetTreeKillAuraRange = function(val)
	local num = tonumber(val)
	if not num or num ~= num then
		env.TreeKillAuraRange = DEFAULT_RANGE
		return
	end
	env.TreeKillAuraRange = math.clamp(num, 10, 300)
end

env.HKM_ApplyTreeKillAuraRawState = function(state, sessionToken)
	local nextState = (state == true)
	local token = tonumber(sessionToken) or ((tonumber(env.__HKM_TreeKillAuraSession) or 0) + 1)
	env.__HKM_TreeKillAuraSession = token
	env.TreeKillAuraActive = nextState

	if not nextState then
		activeWorkerToken = 0
		inFlightCalls = 0
		if type(env.HKM_OnTreeKillAuraStateChanged) == "function" then
			pcall(function()
				env.HKM_OnTreeKillAuraStateChanged(false)
			end)
		end
		return
	end

	if type(env.HKM_OnTreeKillAuraStateChanged) == "function" then
		pcall(function()
			env.HKM_OnTreeKillAuraStateChanged(true)
		end)
	end

	if activeWorkerToken == token then
		return
	end
	activeWorkerToken = token

	task.spawn(function()
		while isSessionValid(token) do
			pcall(function()
				refreshTreeCache(false, token)
			end)
			local deadline = os.clock() + CACHE_INTERVAL
			while isSessionValid(token) and os.clock() < deadline do
				task.wait(0.2)
			end
		end
	end)

	task.spawn(function()
		pcall(function()
			refreshTreeCache(#cachedTargets == 0, token)
		end)
		while isSessionValid(token) do
			pcall(function()
				if inFlightCalls < MAX_INFLIGHT then
					local char = LocalPlayer.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					local dmgRemote, equipRemote = getRemotes()
					if hrp and hrp:IsA("BasePart") and dmgRemote then
						local axeObj = findAxeObj()
						if axeObj then
							fakeEquipAxe(equipRemote, axeObj)
							local range = tonumber(env.TreeKillAuraRange) or DEFAULT_RANGE
							local targets = getNearestTargets(hrp.Position, range, MAX_TARGETS)
							for _, entry in ipairs(targets) do
								if not isSessionValid(token) then
									break
								end
								if inFlightCalls >= MAX_INFLIGHT then
									break
								end
								if entry.model and entry.model.Parent then
									local dmgId = nextDamageId()
									local hitCf = buildNearHitCFrame(entry.cf, hrp)
									inFlightCalls += 1
									task.spawn(function()
										local okCall = pcall(function()
											if isSessionValid(token) then
												dmgRemote:InvokeServer(
													entry.model,
													axeObj,
													dmgId,
													hitCf,
													false
												)
											end
										end)
										inFlightCalls = math.max(0, inFlightCalls - 1)
										if not okCall then
											task.wait(0.02)
										end
									end)
								end
							end
						end
					end
				end
			end)
			task.wait(LOOP_DELAY)
		end
		if activeWorkerToken == token then
			activeWorkerToken = 0
			inFlightCalls = 0
		end
	end)
end

-- Nếu file này được gọi trực tiếp khi env.TreeKillAuraActive đã bật sẵn từ trước
if env.TreeKillAuraActive == true then
	local currentToken = (tonumber(env.__HKM_TreeKillAuraSession) or 0) + 1
	env.HKM_ApplyTreeKillAuraRawState(true, currentToken)
end