-- =================================================================
-- KILL AURA (CHUYỂN TỪ MOB SANG CÂY - WORKSPACE.MAP.FOLIAGE)
-- =================================================================

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local remoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local ToolDamageObject = remoteEvents:WaitForChild("ToolDamageObject")
local EquipItemHandle = remoteEvents:WaitForChild("EquipItemHandle")

local MIN_RADIUS = 0
local MAX_RADIUS = 150
local DEFAULT_RADIUS = 100

getgenv().KillAuraActive = false
getgenv().KillAuraRadius = DEFAULT_RADIUS
getgenv().KillAuraTargetMode = "Tree" -- "Tree" hoặc "Mob"

local toolsDamageIDs = {
	["Old Axe"] = "1_8982038982",
	["Good Axe"] = "112_8982038982",
	["Strong Axe"] = "116_8982038982",
	["Chainsaw"] = "647_8992824875",
	["Spear"] = "196_8999010016",
}

local function normalizeRadius(val: number | string): number
	local num = tonumber(val)
	if not num or num ~= num then
		return DEFAULT_RADIUS
	end
	return math.clamp(num, MIN_RADIUS, MAX_RADIUS)
end

local function getAnyToolWithDamageID()
	local inventory = LocalPlayer:FindFirstChild("Inventory")
	if not inventory then
		return nil, nil
	end
	for toolName, damageID in pairs(toolsDamageIDs) do
		local tool = inventory:FindFirstChild(toolName)
		if tool then
			return tool, damageID
		end
	end
	return nil, nil
end

local function equipTool(tool)
	if tool then
		EquipItemHandle:FireServer("FireAllClients", tool)
	end
end

local function getTargetPart(target: Instance): BasePart?
	if target:IsA("BasePart") then
		return target
	end
	if target:IsA("Model") then
		return (target:FindFirstChild("Trunk") :: BasePart?)
			or (target:FindFirstChild("HumanoidRootPart") :: BasePart?)
			or target.PrimaryPart
			or target:FindFirstChildWhichIsA("BasePart")
	end
	return nil
end

local function isTreeInstance(inst: Instance): boolean
	local nameLower = string.lower(inst.Name)
	-- Khớp "Small Tree" hoặc bất kỳ cây nào có chứa "tree"
	return inst.Name == "Small Tree" or string.find(nameLower, "tree", 1, true) ~= nil
end

local function collectTreeTargets(foliage: Instance): { { target: Instance, part: BasePart } }
	local results: { { target: Instance, part: BasePart } } = {}
	-- Dùng GetDescendants() để bao quát cả trường hợp cây nằm trực tiếp hoặc trong folder con
	for _, desc in ipairs(foliage:GetDescendants()) do
		if isTreeInstance(desc) then
			-- Tránh thêm trùng nếu cả Model cha lẫn part con đều khớp tên
			local parentIsTree = desc.Parent and desc.Parent ~= foliage and isTreeInstance(desc.Parent)
			if not parentIsTree then
				local part = getTargetPart(desc)
				if part then
					table.insert(results, {
						target = desc,
						part = part,
					})
				end
			end
		end
	end
	return results
end

local function setKillAura(state: boolean)
	getgenv().KillAuraActive = state
end

local function setKillAuraRadius(val: number | string)
	getgenv().KillAuraRadius = normalizeRadius(val)
end

local function setKillAuraTargetMode(mode: string)
	if mode == "Tree" or mode == "Mob" then
		getgenv().KillAuraTargetMode = mode
	end
end

task.spawn(function()
	local charactersFolder = Workspace:WaitForChild("Characters")
	local mapFolder = Workspace:WaitForChild("Map")
	local foliageFolder = mapFolder:WaitForChild("Foliage")

	while true do
		if getgenv().KillAuraActive then
			local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
			local hrp = character and character:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") then
				local tool, damageID = getAnyToolWithDamageID()
				if tool and damageID then
					equipTool(tool)
					local radius = normalizeRadius(getgenv().KillAuraRadius)
					getgenv().KillAuraRadius = radius

					if getgenv().KillAuraTargetMode == "Tree" then
						local trees = collectTreeTargets(foliageFolder)
						for _, entry in ipairs(trees) do
							if entry.part.Parent and (entry.part.Position - hrp.Position).Magnitude <= radius then
								pcall(function()
									ToolDamageObject:InvokeServer(
										entry.target,
										tool,
										damageID,
										CFrame.new(entry.part.Position)
									)
								end)
							end
						end
					else
						for _, mob in ipairs(charactersFolder:GetChildren()) do
							if mob:IsA("Model") then
								local part = getTargetPart(mob)
								if part and (part.Position - hrp.Position).Magnitude <= radius then
									pcall(function()
										ToolDamageObject:InvokeServer(
											mob,
											tool,
											damageID,
											CFrame.new(part.Position)
										)
									end)
								end
							end
						end
					end
				end
			end
		end
		task.wait(0.1)
	end
end)

return {
	setKillAura = setKillAura,
	setKillAuraRadius = setKillAuraRadius,
	setKillAuraTargetMode = setKillAuraTargetMode,
	MAX_KILL_AURA_RADIUS = MAX_RADIUS,
}
