-- ========================================= --
-- 1. SETUP UI & VARIABEL GLOBAL             --
-- ========================================= --
local success, WindUI = pcall(function()
	return loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
end)

if not success or not WindUI then
	warn("Gagal memuat WindUI! Pastikan koneksi internet stabil.")
	return
end

local Window = WindUI:CreateWindow({
	Title = "101 Raft Survival",
	Icon = "box",
	Folder = "RaftSurvivalConfig",
	Size = UDim2.fromOffset(500, 380),
	Transparent = true,
	Theme = "Dark",
	ToggleKey = Enum.KeyCode.RightControl
})

local MainTab = Window:Tab({ Title = "Main Farm", Icon = "home" })
local CombatTab = Window:Tab({ Title = "Combat & World", Icon = "user" })
local ServerTab = Window:Tab({ Title = "Server", Icon = "server" })

-- Variabel Status Global
getgenv().MasterAutoFarm = false
getgenv().TargetLootBoxes = false
getgenv().TargetMaterials = false
getgenv().TargetFood = false
getgenv().AutoSeashells = false
getgenv().MaxSackCapacity = 5
getgenv().CurrentSackCount = 0
getgenv().StoreLocation = "Raft"
getgenv().IsStoring = false

getgenv().KillAura = false
getgenv().AutoChopLegit = false
getgenv().NoFog = false
getgenv().AlwaysDay = false
getgenv().NoClip = false
getgenv().Fly = false
getgenv().FlySpeed = 50

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local VirtualUser = game:GetService("VirtualUser")
local UserInputService = game:GetService("UserInputService")

local Events = ReplicatedStorage:WaitForChild("Events")
local Gameplay = Events:WaitForChild("Gameplay")
local PickUpEvent = Gameplay:FindFirstChild("PickUpCarryable")
local DropEvent = Gameplay:FindFirstChild("DropCarryable")
local ClaimLootEvent = ReplicatedStorage:FindFirstChild("ClaimLootEvent")
local TouchButtonEvents = Events:FindFirstChild("TouchButtonEvents")

local CarryablesFolder = Workspace:FindFirstChild("_Carryables") or Workspace:FindFirstChild("Carryables")
local DebrisFolder = Workspace:FindFirstChild("_Debris") or Workspace:FindFirstChild("Debris")

-- ANTI-AFK SYSTEM
LocalPlayer.Idled:Connect(function()
	VirtualUser:CaptureController()
	VirtualUser:ClickButton2(Vector2.new())
end)

-- ========================================= --
-- 2. LIGHTING & MOVEMENT RESTORE            --
-- ========================================= --
local OriginalLighting = {
	Brightness = Lighting.Brightness,
	ClockTime = Lighting.ClockTime,
	FogEnd = Lighting.FogEnd,
	GlobalShadows = Lighting.GlobalShadows,
}

local function ApplyLighting()
	if getgenv().AlwaysDay then
		Lighting.ClockTime = 14
		Lighting.Brightness = math.max(OriginalLighting.Brightness, 2)
		Lighting.GlobalShadows = false
	else
		Lighting.ClockTime = OriginalLighting.ClockTime
		Lighting.Brightness = OriginalLighting.Brightness
		Lighting.GlobalShadows = OriginalLighting.GlobalShadows
	end

	if getgenv().NoFog then
		Lighting.FogEnd = 100000
	else
		Lighting.FogEnd = OriginalLighting.FogEnd
	end
end

local FlyBodyGyro, FlyBodyVelocity, FlyConn
local function stopFly()
	getgenv().Fly = false
	if FlyConn then FlyConn:Disconnect(); FlyConn = nil end
	if FlyBodyGyro then FlyBodyGyro:Destroy(); FlyBodyGyro = nil end
	if FlyBodyVelocity then FlyBodyVelocity:Destroy(); FlyBodyVelocity = nil end
end

local function startFly()
	stopFly()
	getgenv().Fly = true

	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	FlyBodyGyro = Instance.new("BodyGyro")
	FlyBodyGyro.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
	FlyBodyGyro.P = 9e4
	FlyBodyGyro.Parent = hrp

	FlyBodyVelocity = Instance.new("BodyVelocity")
	FlyBodyVelocity.MaxForce = Vector3.new(9e9, 9e9, 9e9)
	FlyBodyVelocity.P = 9e4
	FlyBodyVelocity.Parent = hrp

	FlyConn = RunService.RenderStepped:Connect(function()
		if not getgenv().Fly then return end
		local c = LocalPlayer.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		local cam = Workspace.CurrentCamera
		if not root or not cam then return end

		if FlyBodyGyro.Parent ~= root then FlyBodyGyro.Parent = root end
		if FlyBodyVelocity.Parent ~= root then FlyBodyVelocity.Parent = root end

		local move = Vector3.zero
		if UserInputService:IsKeyDown(Enum.KeyCode.W) then move += cam.CFrame.LookVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.S) then move -= cam.CFrame.LookVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.A) then move -= cam.CFrame.RightVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) then move += cam.CFrame.RightVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then move += Vector3.new(0, 1, 0) end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then move -= Vector3.new(0, 1, 0) end

		FlyBodyVelocity.Velocity = move.Magnitude > 0 and move.Unit * (getgenv().FlySpeed or 50) or Vector3.zero
		FlyBodyGyro.CFrame = cam.CFrame
	end)
end

RunService.Stepped:Connect(function()
	if not getgenv().NoClip then return end
	local char = LocalPlayer.Character
	if not char then return end
	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") and part.CanCollide then
			part.CanCollide = false
		end
	end
end)

LocalPlayer.CharacterAdded:Connect(function()
	task.wait(0.5)
	if getgenv().Fly then
		startFly()
	end
end)

-- ========================================= --
-- 3. FUNGSI LOGIKA (FARM, COMBAT, LOKASI)   --
-- ========================================= --
local function GetPivotCFrame(inst)
	if not inst or not inst.Parent then return nil end
	if inst:IsA("Model") then return inst:GetPivot() end
	if inst:IsA("BasePart") then return inst.CFrame end
	local part = inst:FindFirstChildWhichIsA("BasePart", true)
	return part and part.CFrame
end

local function GetTargetCFrame()
	local raftObject = Workspace:FindFirstChild("_Raft") or Workspace:FindFirstChild("Raft")
	if getgenv().StoreLocation == "CraftingBench" then
		local bench = raftObject and raftObject:FindFirstChild("CraftingBench", true)
		if not bench then
			for _, obj in ipairs(Workspace:GetDescendants()) do
				if obj.Name == "CraftingBench" and obj:IsA("Model") then
					bench = obj
					break
				end
			end
		end
		if bench then return GetPivotCFrame(bench) end
	end
	return GetPivotCFrame(raftObject)
end

local function ForceDropAndStore()
	if getgenv().IsStoring then return end
	getgenv().IsStoring = true

	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		getgenv().IsStoring = false
		return
	end

	local targetCFrame = GetTargetCFrame()
	if targetCFrame then
		local sack
		for _, item in ipairs(LocalPlayer.Backpack:GetChildren()) do
			if string.find(string.lower(item.Name), "sack") then sack = item; break end
		end
		if not sack then
			for _, item in ipairs(char:GetChildren()) do
				if string.find(string.lower(item.Name), "sack") then sack = item; break end
			end
		end
		if sack and char:FindFirstChild("Humanoid") then
			char.Humanoid:EquipTool(sack)
			task.wait(0.5)
		end

		hrp.CFrame = targetCFrame + Vector3.new(0, 5, 0)
		hrp.AssemblyLinearVelocity = Vector3.zero
		task.wait(0.6)

		local StoreBtn = TouchButtonEvents and TouchButtonEvents:FindFirstChild("Store")
		for _ = 1, (getgenv().MaxSackCapacity or 5) + 2 do
			pcall(function()
				if StoreBtn then StoreBtn:Fire({ pressed = true }) end
				if DropEvent then DropEvent:FireServer() end
			end)
			task.wait(0.3)
		end
	end

	getgenv().CurrentSackCount = 0
	getgenv().IsStoring = false
end

local function MatchesFarmFilter(name)
	local n = string.lower(name)
	if getgenv().TargetLootBoxes and (n:find("chest") or n:find("crate") or n:find("loot") or n:find("gift")) then
		return true
	end
	if getgenv().TargetMaterials and (n:find("wood") or n:find("log") or n:find("plank") or n:find("scrap") or n:find("stone") or n:find("metal") or n:find("rope")) then
		return true
	end
	if getgenv().TargetFood and (n:find("food") or n:find("fish") or n:find("apple") or n:find("coconut") or n:find("meat") or n:find("berry") or n:find("water")) then
		return true
	end
	return false
end

local function FindNextCarryable()
	if not CarryablesFolder or not CarryablesFolder.Parent then
		CarryablesFolder = Workspace:FindFirstChild("_Carryables") or Workspace:FindFirstChild("Carryables")
	end
	if not CarryablesFolder then return nil end

	for _, item in ipairs(CarryablesFolder:GetChildren()) do
		if item.Parent and MatchesFarmFilter(item.Name) then
			return item
		end
	end
	return nil
end

local function FindNextSeashell()
	local searchRoot = DebrisFolder or Workspace
	for _, obj in ipairs(searchRoot:GetDescendants()) do
		if obj.Parent and string.find(string.lower(obj.Name), "shell") then
			local cf = GetPivotCFrame(obj)
			if cf then return obj, cf end
		end
	end
	return nil
end

local function FindNextTree()
	local searchRoot = DebrisFolder or Workspace
	for _, obj in ipairs(searchRoot:GetDescendants()) do
		if obj:IsA("Model") and obj.Parent and string.find(string.lower(obj.Name), "tree") then
			local cf = GetPivotCFrame(obj)
			if cf then return obj, cf end
		end
	end
	return nil
end

-- ========================================= --
-- 4. ISI TAB 1: MAIN (AUTO FARM)            --
-- ========================================= --
MainTab:Dropdown({
	Title = "Lokasi Pulang / Simpan",
	Values = { "Raft", "CraftingBench" },
	Value = "Raft",
	Callback = function(Value) getgenv().StoreLocation = Value end
})

MainTab:Toggle({
	Title = "Mulai Master Auto Farm",
	Default = false,
	Callback = function(Value) getgenv().MasterAutoFarm = Value end
})

MainTab:Slider({
	Title = "Kapasitas Tas",
	Step = 1, Min = 1, Max = 30, Default = 5,
	Callback = function(Value) getgenv().MaxSackCapacity = Value end
})

MainTab:Toggle({ Title = "Target: Peti Harta Karun", Default = false, Callback = function(Value) getgenv().TargetLootBoxes = Value end })
MainTab:Toggle({ Title = "Target: Material", Default = false, Callback = function(Value) getgenv().TargetMaterials = Value end })
MainTab:Toggle({ Title = "Target: Makanan/Minuman", Default = false, Callback = function(Value) getgenv().TargetFood = Value end })
MainTab:Toggle({ Title = "Auto Seashells (Stand-Alone)", Default = false, Callback = function(Value) getgenv().AutoSeashells = Value end })

-- ========================================= --
-- 5. ISI TAB 2: COMBAT & WORLD              --
-- ========================================= --
CombatTab:Toggle({
	Title = "God Mode Aura (Kill Aura + Hitbox)",
	Default = false,
	Callback = function(Value) getgenv().KillAura = Value end
})

CombatTab:Toggle({ Title = "Auto Chop Trees (Legit)", Default = false, Callback = function(Value) getgenv().AutoChopLegit = Value end })
CombatTab:Toggle({ Title = "No Clip (Tembus Objek)", Default = false, Callback = function(Value) getgenv().NoClip = Value end })
CombatTab:Toggle({
	Title = "Fly (Terbang)",
	Default = false,
	Callback = function(Value)
		getgenv().Fly = Value
		if Value then startFly() else stopFly() end
	end
})

CombatTab:Slider({
	Title = "Fly Speed",
	Step = 1, Min = 10, Max = 200, Default = 50,
	Callback = function(Value) getgenv().FlySpeed = Value end
})

CombatTab:Toggle({
	Title = "No Fog",
	Default = false,
	Callback = function(Value) getgenv().NoFog = Value; ApplyLighting() end
})

CombatTab:Toggle({
	Title = "Always Day",
	Default = false,
	Callback = function(Value) getgenv().AlwaysDay = Value; ApplyLighting() end
})

-- ========================================= --
-- 6. ISI TAB 3: SERVER (MANAGEMENT)         --
-- ========================================= --
ServerTab:Button({
	Title = "Auto Server Hop",
	Desc = "Pindah ke server yang lebih sepi.",
	Callback = function()
		local HttpService = game:GetService("HttpService")
		local serversApi = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"
		local ok, result = pcall(function() return game:HttpGet(serversApi) end)
		if ok then
			local data = HttpService:JSONDecode(result)
			for _, server in ipairs(data.data or {}) do
				if server.playing < (server.maxPlayers - 2) and server.id ~= game.JobId then
					game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, server.id, LocalPlayer)
					return
				end
			end
		end
	end
})

ServerTab:Button({
	Title = "Rejoin Server",
	Callback = function()
		game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
	end
})

-- ========================================= --
-- 7. LOGIKA BACKGROUND (Dijalankan task)    --
-- ========================================= --
-- Kill Aura + Hitbox
task.spawn(function()
	while task.wait(0.1) do
		if getgenv().KillAura then
			pcall(function()
				local char = LocalPlayer.Character
				local tool = char and char:FindFirstChildWhichIsA("Tool")
				for _, obj in ipairs(Workspace:GetDescendants()) do
					if obj:IsA("Model") and obj ~= char and obj:FindFirstChild("Humanoid") and obj.Humanoid.Health > 0 then
						local enemyHrp = obj:FindFirstChild("HumanoidRootPart")
						if enemyHrp then
							enemyHrp.Size = Vector3.new(150, 150, 150)
							enemyHrp.CanCollide = false
							if tool and (char:GetPivot().Position - enemyHrp.Position).Magnitude <= 160 then
								tool:Activate()
							end
						end
					end
				end
			end)
		end
	end
end)

-- Master Auto Farm
task.spawn(function()
	while task.wait(0.25) do
		if not getgenv().MasterAutoFarm or getgenv().IsStoring then continue end
		pcall(function()
			local char = LocalPlayer.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if not hrp then return end

			local target = FindNextCarryable()
			local cf = GetPivotCFrame(target)
			if target and cf then
				hrp.CFrame = cf + Vector3.new(0, 4, 0)
				if PickUpEvent then PickUpEvent:FireServer(target) end
				getgenv().CurrentSackCount += 1
				task.wait(0.35)

				if getgenv().CurrentSackCount >= (getgenv().MaxSackCapacity or 5) then
					ForceDropAndStore()
				end
			end
		end)
	end
end)

-- Auto Seashells (Stand-Alone)
task.spawn(function()
	while task.wait(0.5) do
		if not getgenv().AutoSeashells or getgenv().IsStoring then continue end
		pcall(function()
			local char = LocalPlayer.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if not hrp then return end

			local shell, cf = FindNextSeashell()
			if shell and cf then
				hrp.CFrame = cf + Vector3.new(0, 3, 0)
				if ClaimLootEvent then
					pcall(function() ClaimLootEvent:FireServer(shell) end)
				elseif PickUpEvent then
					pcall(function() PickUpEvent:FireServer(shell) end)
				end
			end
		end)
	end
end)

-- Auto Chop Trees (Legit)
task.spawn(function()
	while task.wait(0.4) do
		if not getgenv().AutoChopLegit then continue end
		pcall(function()
			local char = LocalPlayer.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not hrp or not hum then return end

			local tree, cf = FindNextTree()
			if tree and cf then
				hum:MoveTo(cf.Position)
				local tool = char:FindFirstChildWhichIsA("Tool")
				if tool and (hrp.Position - cf.Position).Magnitude <= 18 then
					tool:Activate()
				end
			end
		end)
	end
end)

-- ========================================= --
-- 8. UI: SMART SYNC TOGGLE (Silih Berganti) --
-- ========================================= --
local CoreGui = game:GetService("CoreGui")
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "WindUI_FloatingToggle"
ScreenGui.Parent = (gethui and gethui()) or CoreGui
ScreenGui.DisplayOrder = 2147483647

local ToggleBtn = Instance.new("ImageButton")
ToggleBtn.Parent = ScreenGui
ToggleBtn.Size = UDim2.new(0, 55, 0, 55)
ToggleBtn.Position = UDim2.new(0, 20, 0, 20)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
ToggleBtn.Image = "rbxassetid://127995701456737"
ToggleBtn.Draggable = true
ToggleBtn.Active = true
local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0.2, 0)
UICorner.Parent = ToggleBtn

ToggleBtn.MouseButton1Click:Connect(function()
	local VirtualInputManager = game:GetService("VirtualInputManager")
	VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.RightControl, false, game)
	task.wait(0.05)
	VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.RightControl, false, game)
end)

task.spawn(function()
	local core = (gethui and gethui()) or CoreGui
	local uiTitleObj = nil

	while task.wait(0.3) do
		if not uiTitleObj or not uiTitleObj.Parent then
			for _, obj in ipairs(core:GetDescendants()) do
				if obj:IsA("TextLabel") and obj.Text == "101 Raft Survival" then
					uiTitleObj = obj
					break
				end
			end
		end

		local isUIOpen = false
		if uiTitleObj then
			local current = uiTitleObj
			local isVisible = true
			while current and current ~= game do
				if (current:IsA("GuiObject") and not current.Visible) or (current:IsA("ScreenGui") and not current.Enabled) then
					isVisible = false
					break
				end
				current = current.Parent
			end
			isUIOpen = isVisible
		end

		ToggleBtn.Visible = not isUIOpen
	end
end)
