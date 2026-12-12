-- Script Test Độc Lập: Kill Aura Không ID (Không gắn vào Menu chính)
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local KILL_AURA_NO_ID_SUFFIX = "_8982038982"
local DEFAULT_RADIUS = 100
local MIN_RADIUS = 0
local MAX_RADIUS = 150
local LOOP_DELAY = 0.1
local EQUIP_COOLDOWN = 1.5

local WEAPON_KEYWORDS = {
	"axe",
	"chainsaw",
	"spear",
	"sword",
	"katana",
	"morningstar",
	"kunai",
	"club",
	"machete",
	"knife",
	"hammer",
	"scythe",
}

local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents") or ReplicatedStorage:WaitForChild("RemoteEvents", 10)
local toolDamageObject = remoteEvents and (remoteEvents:FindFirstChild("ToolDamageObject") or remoteEvents:WaitForChild("ToolDamageObject", 10))
local equipItemHandle = remoteEvents and (remoteEvents:FindFirstChild("EquipItemHandle") or remoteEvents:WaitForChild("EquipItemHandle", 10))

local active = false
local running = false
local hitCounter = 1
local lastEquippedTool = nil
local lastEquipTime = 0

local function normalizeRadius(val)
	local num = tonumber(val)
	if not num or num ~= num then
		return DEFAULT_RADIUS
	end
	return math.clamp(num, MIN_RADIUS, MAX_RADIUS)
end

local function getRadius()
	if getgenv and getgenv().KillAuraRadius ~= nil then
		return normalizeRadius(getgenv().KillAuraRadius)
	end
	return DEFAULT_RADIUS
end

local function nextDamageId()
	local id = tostring(hitCounter) .. KILL_AURA_NO_ID_SUFFIX
	hitCounter += 1
	return id
end

local function isCandidateTool(inst)
	if not inst or not inst:IsA("Instance") then
		return false
	end
	local lowerName = tostring(inst.Name or ""):lower()
	for _, kw in ipairs(WEAPON_KEYWORDS) do
		if lowerName:find(kw, 1, true) then
			return true
		end
	end
	if inst:IsA("Tool") then
		return true
	end
	return false
end

local function findToolNoId()
	local containers = {
		LocalPlayer:FindFirstChild("Inventory"),
		LocalPlayer:FindFirstChild("Backpack"),
		LocalPlayer.Character,
	}
	for _, container in ipairs(containers) do
		if container then
			for _, item in ipairs(container:GetChildren()) do
				if isCandidateTool(item) then
					return item
				end
			end
		end
	end
	return nil
end

local function equipToolNoId(tool)
	if not tool or not equipItemHandle then
		return
	end
	local now = os.clock()
	if tool == lastEquippedTool and (now - lastEquipTime) < EQUIP_COOLDOWN then
		return
	end
	lastEquippedTool = tool
	lastEquipTime = now
	pcall(function()
		if equipItemHandle:IsA("RemoteEvent") then
			equipItemHandle:FireServer("FireAllClients", tool)
		elseif equipItemHandle:IsA("RemoteFunction") then
			equipItemHandle:InvokeServer("FireAllClients", tool)
		end
	end)
end

local updateButtonVisual = nil

local function setTestActive(state)
	active = (state == true)
	if updateButtonVisual then
		updateButtonVisual(active)
	end

	if active and not running then
		running = true
		task.spawn(function()
			local charactersFolder = Workspace:FindFirstChild("Characters") or Workspace:WaitForChild("Characters", 10)
			while active do
				pcall(function()
					local folder = charactersFolder or Workspace:FindFirstChild("Characters")
					local character = LocalPlayer.Character
					local hrp = character and character:FindFirstChild("HumanoidRootPart")
					if hrp and hrp:IsA("BasePart") and toolDamageObject and folder then
						local tool = findToolNoId()
						if tool then
							equipToolNoId(tool)
							local radius = getRadius()
							for _, mob in ipairs(folder:GetChildren()) do
								if not active then
									break
								end
								if mob:IsA("Model") and mob ~= character then
									local part = mob:FindFirstChild("HumanoidRootPart") or mob:FindFirstChildWhichIsA("BasePart")
									if part and (part.Position - hrp.Position).Magnitude <= radius then
										local dmgId = nextDamageId()
										task.spawn(function()
											pcall(function()
												toolDamageObject:InvokeServer(
													mob,
													tool,
													dmgId,
													CFrame.new(part.Position)
												)
											end)
										end)
									end
								end
							end
						end
					end
				end)
				task.wait(LOOP_DELAY)
			end
			running = false
		end)
	end
end

-- GUI Nút Nổi Độc Lập (Không kèm Menu)
local existingGui = PlayerGui:FindFirstChild("StandaloneKillAuraNoIdGui")
if existingGui then
	existingGui:Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "StandaloneKillAuraNoIdGui"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 350
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = PlayerGui

local btn = Instance.new("TextButton")
btn.Name = "KillAuraNoIdStandaloneButton"
btn.Size = UDim2.fromOffset(132, 46)
btn.Position = UDim2.fromOffset(215, 370)
btn.BackgroundColor3 = Color3.fromRGB(36, 39, 52)
btn.BackgroundTransparency = 0.05
btn.Font = Enum.Font.GothamBold
btn.TextSize = 12
btn.TextColor3 = Color3.fromRGB(245, 247, 255)
btn.TextWrapped = true
btn.Text = "Kill Aura No ID\n[ OFF ]"
btn.Active = true
btn.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = btn

local stroke = Instance.new("UIStroke")
stroke.Thickness = 1.6
stroke.Color = Color3.fromRGB(0, 0, 0)
stroke.Parent = btn

updateButtonVisual = function(isOn)
	btn.Text = "Kill Aura No ID\n" .. (isOn and "[ ON ]" or "[ OFF ]")
	btn.BackgroundColor3 = isOn and Color3.fromRGB(34, 132, 78) or Color3.fromRGB(36, 39, 52)
end

-- Kéo thả tự do trên màn hình (Mobile & PC)
local dragging = false
local moved = false
local activeInput = nil
local dragStart = Vector2.zero
local startPos = UDim2.new()
local blockClick = false

btn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		moved = false
		activeInput = input
		dragStart = input.Position
		startPos = btn.Position

		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				local wasMoved = moved
				dragging = false
				moved = false
				if activeInput == input then
					activeInput = nil
				end
				if wasMoved then
					blockClick = true
					task.delay(0.06, function()
						blockClick = false
					end)
				end
			end
		end)
	end
end)

btn.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		if dragging and (activeInput == nil or activeInput == input) then
			activeInput = input
		end
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if dragging and input == activeInput then
		local delta = input.Position - dragStart
		if delta.Magnitude > 5 then
			moved = true
		end
		btn.Position = UDim2.new(
			startPos.X.Scale,
			startPos.X.Offset + delta.X,
			startPos.Y.Scale,
			startPos.Y.Offset + delta.Y
		)
	end
end)

btn.MouseButton1Click:Connect(function()
	if blockClick then
		return
	end
	setTestActive(not active)
end)

LocalPlayer.AncestryChanged:Connect(function(_, parent)
	if not parent then
		active = false
		pcall(function()
			screenGui:Destroy()
		end)
	end
end)
