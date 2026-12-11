-- Script Việt Hoá bởi Hoàng Kim Moder
local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local StarterGui = game:GetService("StarterGui")
local CoreGui = game:GetService("CoreGui")
local Camera = workspace.CurrentCamera
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")

local Window = WindUI:CreateWindow({
    Folder = "HoangKimModer",
    Title = "HOÀNG KIM MODER",
    Icon = "star",
    Author = "Hoàng Kim Moder",
    Theme = "Dark",
    Size = UDim2.fromOffset(500, 350),
    HasOutline = true,
})

pcall(function()
    Window:EditOpenButton({
        Title = "Moder",
        Icon = "pointer",
        CornerRadius = UDim.new(0, 6),
        StrokeThickness = 2,
        Color = ColorSequence.new(Color3.fromRGB(0, 0, 0), Color3.fromRGB(0, 0, 0)),
        Draggable = true,
    })
end)

local function applyBlackBorderRecursively(rootInstance)
    if not rootInstance then return end
    for _, obj in ipairs(rootInstance:GetDescendants()) do
        if obj:IsA("UIStroke") then
            pcall(function()
                obj.Color = Color3.fromRGB(0, 0, 0)
            end)
        end
    end
end

task.spawn(function()
    task.wait(0.25)
    for _, guiParent in ipairs({PlayerGui, CoreGui}) do
        pcall(function()
            for _, g in ipairs(guiParent:GetChildren()) do
                local gName = g.Name:lower()
                if gName:find("windui") or gName:find("hoangkim") or g:FindFirstChild("Window", true) then
                    applyBlackBorderRecursively(g)
                    g.DescendantAdded:Connect(function(desc)
                        if desc:IsA("UIStroke") then
                            pcall(function()
                                desc.Color = Color3.fromRGB(0, 0, 0)
                            end)
                        end
                    end)
                end
            end
        end)
    end
end)

local function safeCreateTab(title, icon)
    local ok, tab = pcall(function()
        return Window:Tab({ Title = title, Icon = icon })
    end)
    if ok and tab then
        return tab
    end
    return Window:Tab({ Title = title })
end

local Tabs = {
    Main = safeCreateTab("Main", "star"),
    AutoDays = safeCreateTab("Auto Farm", "sun"),
    EspModel = safeCreateTab("Esp Model", "eye"),
    Hitbox = safeCreateTab("Hitbox Model", "target"),
    Bring = safeCreateTab("Kéo Vật Phẩm", "package"),
    Teleport = safeCreateTab("Tele", "rocket"),
    Khac = safeCreateTab("Khác", "sliders"),
    OnOff = safeCreateTab("floating", "toggle-right")
}

local function safeCall(obj, method, opts)
    if not obj then return nil end
    local ok, res = pcall(function()
        return obj[method](obj, opts)
    end)
    if ok then
        return res
    end
    return nil
end

local traderPos = Vector3.new(-37.08, 6.98, -16.33)

-- =========================================================
-- HỆ THỐNG ĐỒNG BỘ TRẠNG THÁI & NÚT NỔI KÉO THẢ TỰ DO
-- =========================================================
local FeatureControllers = {}
local FloatingRegistry = {}

local existingFloatGui = PlayerGui:FindFirstChild("HoangKimFloatingButtonsGui")
if existingFloatGui then
    existingFloatGui:Destroy()
end

local FloatingGui = Instance.new("ScreenGui")
FloatingGui.Name = "HoangKimFloatingButtonsGui"
FloatingGui.ResetOnSpawn = false
FloatingGui.IgnoreGuiInset = true
FloatingGui.DisplayOrder = 250
FloatingGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
FloatingGui.Parent = PlayerGui

local function makeFreeDraggable(guiObject, onFinishDrag)
    local dragging = false
    local moved = false
    local activeInput = nil
    local dragStart = Vector2.zero
    local startPos = UDim2.new()

    guiObject.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = false
            activeInput = input
            dragStart = input.Position
            startPos = guiObject.Position

            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    local wasMoved = moved
                    dragging = false
                    moved = false
                    if activeInput == input then
                        activeInput = nil
                    end
                    if onFinishDrag then
                        onFinishDrag(wasMoved)
                    end
                end
            end)
        end
    end)

    guiObject.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            if dragging and (activeInput == nil or activeInput == input) then
                activeInput = input
            end
        end
    end)

    UIS.InputChanged:Connect(function(input)
        if dragging and input == activeInput then
            local delta = input.Position - dragStart
            if delta.Magnitude > 5 then
                moved = true
            end
            guiObject.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end)
end

local function registerFloatingFeature(opts)
    local id = opts.id
    local label = opts.label or id
    local defaultPos = opts.defaultPos or UDim2.fromOffset(380, 90)
    local getState = opts.getState
    local setState = opts.setState

    local btn = Instance.new("TextButton")
    btn.Name = "HKM_Float_" .. id
    btn.Size = UDim2.fromOffset(124, 42)
    btn.Position = defaultPos
    btn.BackgroundColor3 = Color3.fromRGB(32, 35, 48)
    btn.BackgroundTransparency = 0.08
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.TextColor3 = Color3.fromRGB(245, 247, 255)
    btn.TextWrapped = true
    btn.Visible = false
    btn.Active = true
    btn.Parent = FloatingGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = btn

    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 1.6
    stroke.Color = Color3.fromRGB(0, 0, 0)
    stroke.Parent = btn

    local function refreshBtn()
        local active = false
        if getState then
            local ok, res = pcall(getState)
            if ok then active = (res == true) end
        end
        btn.Text = label .. "\n" .. (active and "[ ON ]" or "[ OFF ]")
        btn.BackgroundColor3 = active and Color3.fromRGB(34, 132, 78) or Color3.fromRGB(36, 39, 52)
        stroke.Color = Color3.fromRGB(0, 0, 0)
    end

    local blockClick = false
    makeFreeDraggable(btn, function(wasMoved)
        if wasMoved then
            blockClick = true
            task.delay(0.06, function()
                blockClick = false
            end)
        end
    end)

    btn.MouseButton1Click:Connect(function()
        if blockClick then return end
        local current = false
        if getState then
            local ok, res = pcall(getState)
            if ok then current = (res == true) end
        end
        if setState then
            pcall(setState, not current)
        end
        refreshBtn()
    end)

    local entry = {
        id = id,
        label = label,
        button = btn,
        defaultPos = defaultPos,
        refreshBtn = refreshBtn,
        setFloatingVisible = function(vis)
            btn.Visible = (vis == true)
            refreshBtn()
        end,
        isFloatingVisible = function()
            return btn.Visible
        end,
        resetPos = function()
            btn.Position = defaultPos
        end,
    }

    FloatingRegistry[id] = entry
    FeatureControllers[id] = {
        getState = getState,
        setState = setState,
        refreshBtn = refreshBtn,
    }

    return entry
end

local function refreshAllFloatingButtons()
    for _, entry in pairs(FloatingRegistry) do
        entry.refreshBtn()
    end
end

-- =========================================================
-- MODULE: NPC GOD MODE (CHẶN TAKEDAMAGE + NPCATTACK + PROJECTILE)
-- =========================================================
local godActive = false
local hookInstalled = false
local godNamecall = nil
local godHumConns = {}

local BLOCKED_NPC_REMOTES = {
    ClientTriggerNPCAttack = true,
    NPCProjectileDamagePlayer = true,
}

local function godNotify(title, text)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = title,
            Text = text,
            Duration = 2,
        })
    end)
end

local function hookHum(char)
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum and hookfunction then
        pcall(function()
            hookfunction(hum.TakeDamage, function() end)
        end)
    end
end

local function ensureHooks()
    if hookInstalled then
        return true
    end

    local ok = pcall(function()
        godNamecall = hookmetamethod(game, "__namecall", function(self, ...)
            if
                godActive
                and getnamecallmethod() == "FireServer"
                and typeof(self) == "Instance"
                and BLOCKED_NPC_REMOTES[self.Name]
            then
                return nil
            end
            if godNamecall then
                return godNamecall(self, ...)
            end
            return nil
        end)
    end)

    if not ok then
        godNotify("God Mode", "hookmetamethod unavailable.")
        return false
    end

    hookInstalled = true
    return true
end

local function disconnectCharListeners()
    for _, conn in ipairs(godHumConns) do
        pcall(function()
            conn:Disconnect()
        end)
    end
    table.clear(godHumConns)
end

local function setNpcGodMode(state, showNotify)
    local targetState = (state == true)
    local shouldNotify = (showNotify ~= false)

    if targetState then
        if not ensureHooks() then
            godActive = false
            refreshAllFloatingButtons()
            return false
        end

        local wasAlreadyOn = godActive
        godActive = true
        disconnectCharListeners()

        if LocalPlayer.Character then
            hookHum(LocalPlayer.Character)
        end
        table.insert(godHumConns, LocalPlayer.CharacterAdded:Connect(hookHum))

        if shouldNotify and not wasAlreadyOn then
            godNotify("God Mode", "NPC + Projectile damage blocked.")
        end
        refreshAllFloatingButtons()
        return true
    else
        godActive = false
        disconnectCharListeners()
        refreshAllFloatingButtons()
        return false
    end
end

local function isNpcGodModeActive()
    return godActive
end

LocalPlayer.CharacterAdded:Connect(function(char)
    if godActive then
        hookHum(char)
    end
end)

-- =========================================================
-- TAB CHÍNH (GODMODE NPC TRÊN FARM CÂY)
-- =========================================================
-- =================================================================
-- KILL AURA (ĐỘC LẬP - TỐI ĐA 150)
-- =================================================================
local killAuraRemoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents") or ReplicatedStorage:WaitForChild("RemoteEvents", 10)
local KillAuraToolDamageObject = killAuraRemoteEvents and (killAuraRemoteEvents:FindFirstChild("ToolDamageObject") or killAuraRemoteEvents:WaitForChild("ToolDamageObject", 10))
local KillAuraEquipItemHandle = killAuraRemoteEvents and (killAuraRemoteEvents:FindFirstChild("EquipItemHandle") or killAuraRemoteEvents:WaitForChild("EquipItemHandle", 10))

local KILL_AURA_MIN_RADIUS = 0
local KILL_AURA_MAX_RADIUS = 150
local KILL_AURA_DEFAULT_RADIUS = 100

getgenv().KillAuraActive = false
getgenv().KillAuraRadius = KILL_AURA_DEFAULT_RADIUS

local killAuraToolsDamageIDs = {
	["Old Axe"] = "1_8982038982",
	["Good Axe"] = "112_8982038982",
	["Strong Axe"] = "116_8982038982",
	["Chainsaw"] = "647_8992824875",
	["Spear"] = "196_8999010016",
}

local function normalizeKillAuraRadius(val)
	local num = tonumber(val)
	if not num or num ~= num then
		return KILL_AURA_DEFAULT_RADIUS
	end
	return math.clamp(num, KILL_AURA_MIN_RADIUS, KILL_AURA_MAX_RADIUS)
end

local function getAnyKillAuraToolWithDamageID()
	local inventory = LocalPlayer:FindFirstChild("Inventory")
	if not inventory then
		return nil, nil
	end
	for toolName, damageID in pairs(killAuraToolsDamageIDs) do
		local tool = inventory:FindFirstChild(toolName)
		if tool then
			return tool, damageID
		end
	end
	return nil, nil
end

local function equipKillAuraTool(tool)
	if tool and KillAuraEquipItemHandle then
		pcall(function()
			KillAuraEquipItemHandle:FireServer("FireAllClients", tool)
		end)
	end
end

local function setKillAura(state)
	getgenv().KillAuraActive = (state == true)
	if type(refreshAllFloatingButtons) == "function" then
		refreshAllFloatingButtons()
	end
end

local function setKillAuraRadius(val)
	getgenv().KillAuraRadius = normalizeKillAuraRadius(val)
end

task.spawn(function()
	local charactersFolder = Workspace:FindFirstChild("Characters") or Workspace:WaitForChild("Characters", 10)
	while true do
		if getgenv().KillAuraActive and KillAuraToolDamageObject and charactersFolder then
			pcall(function()
				local character = LocalPlayer.Character
				local hrp = character and character:FindFirstChild("HumanoidRootPart")
				if hrp and hrp:IsA("BasePart") then
					local tool, damageID = getAnyKillAuraToolWithDamageID()
					if tool and damageID then
						equipKillAuraTool(tool)
						local radius = normalizeKillAuraRadius(getgenv().KillAuraRadius)
						getgenv().KillAuraRadius = radius
						for _, mob in ipairs(charactersFolder:GetChildren()) do
							if mob:IsA("Model") then
								local part = mob:FindFirstChildWhichIsA("BasePart")
								if part and (part.Position - hrp.Position).Magnitude <= radius then
									pcall(function()
										KillAuraToolDamageObject:InvokeServer(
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
			end)
		end
		task.wait(0.1)
	end
end)

safeCall(Tabs.Main, "Section", { Title = "Kill Aura (Tối Đa 150)" })

safeCall(Tabs.Main, "Toggle", {
    Title = "Bật Kill Aura",
    Default = false,
    Callback = function(state)
        setKillAura(state)
    end
})

safeCall(Tabs.Main, "Slider", {
    Title = "Bán Kính Kill Aura",
    Value = { Min = 0, Max = 150, Default = 100 },
    Step = 1,
    Callback = function(val)
        setKillAuraRadius(val)
    end
})


safeCall(Tabs.Main, "Section", { Title = "NPC God Mode" })

safeCall(Tabs.Main, "Toggle", {
    Title = "Bật Godmode NPC",
    Default = false,
    Callback = function(state)
        setNpcGodMode(state, true)
    end
})

safeCall(Tabs.Main, "Section", { Title = "Farm Cây (Cầm Rìu Trên Tay)" })

safeCall(Tabs.Main, "Button", {
    Title = "Tự Động Chặt Cây / Gỗ",
    Callback = function()
        pcall(function()
            loadstring(game:HttpGet("https://raw.githubusercontent.com/ewiuy438/treefarm.github.io/refs/heads/main/ere.lua"))()
        end)
    end,
})

getgenv().AutoPlantSaplings = false

safeCall(Tabs.Main, "Toggle", {
    Title = "Tự Động Trồng Cây Non",
    Default = false,
    Callback = function(state)
        getgenv().AutoPlantSaplings = state
        refreshAllFloatingButtons()
    end
})

task.spawn(function()
    while true do
        if getgenv().AutoPlantSaplings then
            pcall(function()
                local itemsFolder = Workspace:FindFirstChild("Items")
                local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
                local requestPlant = remoteEvents and remoteEvents:FindFirstChild("RequestPlantItem")
                if itemsFolder and requestPlant then
                    for _, item in ipairs(itemsFolder:GetChildren()) do
                        if item.Name == "Sapling" then
                            local part = item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart")
                            if part then
                                if not item.PrimaryPart then
                                    pcall(function() item.PrimaryPart = part end)
                                end
                                if remoteEvents:FindFirstChild("RequestStartDraggingItem") then
                                    remoteEvents.RequestStartDraggingItem:FireServer(item)
                                end
                                task.wait(0.1)
                                requestPlant:InvokeServer(item, part.Position)
                            end
                        end
                    end
                end
            end)
        end
        task.wait(1)
    end
end)

safeCall(Tabs.Main, "Section", { Title = "Tự Động Châm Lửa Trại" })

local CAMPFIRE_FUEL_ITEMS = {"Log", "Coal", "Fuel Canister", "Oil Barrel", "Biofuel"}
getgenv().AutoFuelCampfireList = {}
getgenv().AutoFuelCampfireOn = false

safeCall(Tabs.Main, "Dropdown", {
    Title = "Chọn Nguyên Liệu Châm Lửa Trại",
    Values = CAMPFIRE_FUEL_ITEMS,
    Value = {},
    Multi = true,
    AllowNone = true,
    Callback = function(selected)
        getgenv().AutoFuelCampfireList = {}
        if type(selected) == "table" then
            for _, item in ipairs(selected) do
                getgenv().AutoFuelCampfireList[item] = true
            end
        end
    end
})

safeCall(Tabs.Main, "Toggle", {
    Title = "Bật Tự Động Châm Lửa Trại",
    Default = false,
    Callback = function(state)
        getgenv().AutoFuelCampfireOn = state
        refreshAllFloatingButtons()
    end
})

local campfireDropPos = Vector3.new(0, 19, 0)

local function moveItemToPos(item, position)
    local part = item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart") or item:FindFirstChild("Handle")
    if not part then return end
    if not item.PrimaryPart then pcall(function() item.PrimaryPart = part end) end
    pcall(function()
        local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
        if remoteEvents and remoteEvents:FindFirstChild("RequestStartDraggingItem") then
            remoteEvents.RequestStartDraggingItem:FireServer(item)
        end
        task.wait(0.05)
        item:SetPrimaryPartCFrame(CFrame.new(position))
        task.wait(0.05)
        if remoteEvents and remoteEvents:FindFirstChild("StopDraggingItem") then
            remoteEvents.StopDraggingItem:FireServer(item)
        end
    end)
end

task.spawn(function()
    while true do
        if getgenv().AutoFuelCampfireOn then
            pcall(function()
                local itemsFolder = Workspace:FindFirstChild("Items")
                if itemsFolder then
                    for itemName, enabled in pairs(getgenv().AutoFuelCampfireList) do
                        if enabled then
                            for _, item in ipairs(itemsFolder:GetChildren()) do
                                if item.Name == itemName then
                                    moveItemToPos(item, campfireDropPos)
                                end
                            end
                        end
                    end
                end
            end)
        end
        task.wait(2)
    end
end)

safeCall(Tabs.Main, "Section", { Title = "Máy Nén Vật Phẩm Tự Động" })

local itemsToCompress = {
    "Bolt", "Sheet Metal", "UFO Junk", "UFO Component", "Broken Fan",
    "Log", "Broken Radio", "Broken Microwave", "Tyre", "Metal Chair",
    "Old Car Engine", "Washing Machine", "Cultist Experiment", "Cultist Prototype", "UFO Scrap"
}

getgenv().AutoWoodCompressList = {}
getgenv().AutoWoodCompressOn = false
local woodCutterPos = Vector3.new(21.15, 19, -6.12)

safeCall(Tabs.Main, "Dropdown", {
    Title = "Chọn Vật Phẩm Tự Động Nén",
    Values = itemsToCompress,
    Value = {},
    Multi = true,
    AllowNone = true,
    Callback = function(selected)
        getgenv().AutoWoodCompressList = {}
        if type(selected) == "table" then
            for _, item in ipairs(selected) do
                getgenv().AutoWoodCompressList[item] = true
            end
        end
    end
})

safeCall(Tabs.Main, "Toggle", {
    Title = "Bật Tự Động Nén Vật Phẩm",
    Default = false,
    Callback = function(state)
        getgenv().AutoWoodCompressOn = state
        refreshAllFloatingButtons()
    end
})

task.spawn(function()
    while true do
        if getgenv().AutoWoodCompressOn then
            pcall(function()
                local itemsFolder = Workspace:FindFirstChild("Items")
                if itemsFolder then
                    for itemName, enabled in pairs(getgenv().AutoWoodCompressList) do
                        if enabled then
                            for _, item in ipairs(itemsFolder:GetChildren()) do
                                if item.Name == itemName then
                                    moveItemToPos(item, woodCutterPos)
                                end
                            end
                        end
                    end
                end
            end)
        end
        task.wait(2)
    end
end)

safeCall(Tabs.Main, "Section", { Title = "Tự Động Ăn Uống" })

local ITEM_GROUPS = {
    Food = {"Carrot", "Apple", "Berry", "Corn", "Pumpkin", "Chili", "Stew", "Hearty Stew", "Meat? Sandwich"}
}

getgenv().autoConsumeList = {}
for _, item in ipairs(ITEM_GROUPS.Food) do
    getgenv().autoConsumeList[item] = false
end

local AUTO_CONSUME_ENABLED = false
local MAX_ITEM_DISTANCE = 200

local function consume(item)
    pcall(function()
        local rem = ReplicatedStorage:FindFirstChild("RemoteEvents")
        local req = rem and rem:FindFirstChild("RequestConsumeItem")
        if req then
            req:InvokeServer(item)
        end
    end)
end

local function findNearestFoodItem()
    local character = LocalPlayer.Character
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")
    local items = Workspace:FindFirstChild("Items")
    if not rootPart or not items then return nil end
    local closestItem, closestDistance = nil, math.huge
    for _, item in pairs(items:GetChildren()) do
        if getgenv().autoConsumeList[item.Name] then
            local part = item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart")
            if part then
                local distance = (rootPart.Position - part.Position).Magnitude
                if distance < closestDistance and distance <= MAX_ITEM_DISTANCE then
                    closestItem = item
                    closestDistance = distance
                end
            end
        end
    end
    return closestItem
end

local function consumeInventoryFood()
    local inventory = LocalPlayer:FindFirstChild("Inventory")
    if not inventory then return end
    for foodName, enabled in pairs(getgenv().autoConsumeList) do
        if enabled then
            local item = inventory:FindFirstChild(foodName)
            if item and (item:GetAttribute("RestoreHunger") or item:GetAttribute("RestoreHealth")) then
                consume(item)
            end
        end
    end
end

task.spawn(function()
    while true do
        if AUTO_CONSUME_ENABLED then
            consumeInventoryFood()
            local item = findNearestFoodItem()
            if item and (item:GetAttribute("RestoreHunger") or item:GetAttribute("RestoreHealth")) then
                consume(item)
            end
        end
        task.wait(0.3)
    end
end)

safeCall(Tabs.Main, "Dropdown", {
    Title = "Chọn Thức Ăn Tự Dùng",
    Values = ITEM_GROUPS.Food,
    Value = {},
    Multi = true,
    AllowNone = true,
    Callback = function(selected)
        getgenv().autoConsumeList = {}
        if type(selected) == "table" then
            for _, food in ipairs(selected) do
                getgenv().autoConsumeList[food] = true
            end
        end
    end
})

safeCall(Tabs.Main, "Toggle", {
    Title = "Bật Tự Động Ăn Uống",
    Default = false,
    Callback = function(state)
        AUTO_CONSUME_ENABLED = state
        refreshAllFloatingButtons()
    end
})

safeCall(Tabs.Main, "Section", { Title = "Tự Động Nhặt Đồ Vào Túi" })

local AUTO_COLLECT_ITEM_GROUPS = {
    Food = {"Carrot", "Apple", "Berry", "Cake", "Pumpkin", "Corn", "Ribs", "Meat? Sandwich"},
    Fuel = {"Fuel Canister", "Coal", "Sapling", "Log", "Oil Barrel", "Biofuel"},
    Scrappable = {"Alpha Wolf Corpse", "Wolf Corpse", "UFO Junk", "Sheet Metal", "Bolt", "Broken Fan", "UFO Component", "Broken Radio", "Tyre", "Broken Microwave", "Old Car Engine", "Metal Chair", "Cultist Prototype", "Cultist Experiment", "Washing Machine", "UFO Scrap"},
    Other = {"Bandage", "Revolver Ammo", "Lost Child", "Item Chest", "Rifle Ammo", "Rifle"}
}

local allAutoCollectItems = {}
for _, items in pairs(AUTO_COLLECT_ITEM_GROUPS) do
    for _, item in ipairs(items) do
        table.insert(allAutoCollectItems, item)
    end
end

local collectToggles_AutoCollect = {}
for _, item in ipairs(allAutoCollectItems) do
    collectToggles_AutoCollect[item] = false
end

local function getSack()
    local inv = LocalPlayer:FindFirstChild("Inventory")
    if not inv then return nil end
    return inv:FindFirstChild("Old Sack") or inv:FindFirstChild("Good Sack") or inv:FindFirstChild("Giant Sack")
end

local function storeItem(item)
    local sack = getSack()
    if not sack then return end
    pcall(function()
        local rem = ReplicatedStorage:FindFirstChild("RemoteEvents")
        local req = rem and rem:FindFirstChild("RequestBagStoreItem")
        if req then
            req:InvokeServer(sack, item)
        end
    end)
end

local function findNearestItem()
    local character = LocalPlayer.Character
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")
    local items = Workspace:FindFirstChild("Items")
    if not rootPart or not items then return nil end
    local closestItem, closestDistance = nil, math.huge
    for itemName, enabled in pairs(collectToggles_AutoCollect) do
        if enabled then
            for _, item in pairs(items:GetChildren()) do
                if item.Name == itemName then
                    local part = item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart")
                    if part then
                        local distance = (rootPart.Position - part.Position).Magnitude
                        if distance < closestDistance and distance <= MAX_ITEM_DISTANCE then
                            closestItem = item
                            closestDistance = distance
                        end
                    end
                end
            end
        end
    end
    return closestItem
end

local AUTO_COLLECT_ENABLED = false

function startAutoCollect()
    if AUTO_COLLECT_ENABLED then return end
    AUTO_COLLECT_ENABLED = true
    task.spawn(function()
        while AUTO_COLLECT_ENABLED do
            local item = findNearestItem()
            if item then
                storeItem(item)
            end
            task.wait(0.3)
        end
    end)
end

function stopAutoCollect()
    AUTO_COLLECT_ENABLED = false
end

safeCall(Tabs.Main, "Dropdown", {
    Title = "Chọn Vật Phẩm Tự Nhặt",
    Values = allAutoCollectItems,
    Value = {},
    Multi = true,
    AllowNone = true,
    Callback = function(selected)
        for _, item in ipairs(allAutoCollectItems) do
            collectToggles_AutoCollect[item] = type(selected) == "table" and (table.find(selected, item) ~= nil)
        end
    end
})

safeCall(Tabs.Main, "Toggle", {
    Title = "Bật Tự Động Nhặt Đồ",
    Default = false,
    Callback = function(state)
        if state then
            startAutoCollect()
        else
            stopAutoCollect()
        end
        refreshAllFloatingButtons()
    end
})


-- =========================================================
-- TAB DỊCH CHUYỂN
-- =========================================================
safeCall(Tabs.Teleport, "Section", { Title = "Địa Điểm Dịch Chuyển" })

safeCall(Tabs.Teleport, "Button", {
    Title = "Dịch Chuyển Về Lửa Trại",
    Callback = function()
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            hrp.CFrame = CFrame.new(
                13.287363052368164, 3.999999761581421, 0.36212217807769775,
                0.6022269129753113, -2.275036159460342e-08, 0.7983249425888062,
                6.430457055728311e-09, 1, 2.364672191390582e-08,
                -0.7983249425888062, -9.1070981866892e-09, 0.6022269129753113
            )
        end
    end
})

safeCall(Tabs.Teleport, "Button", {
    Title = "Dịch Chuyển Đến Thương Nhân",
    Callback = function()
        local pos = Vector3.new(-37.08, 3.98, -16.33)
        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            hrp.CFrame = CFrame.new(pos)
        end
    end
})

safeCall(Tabs.Teleport, "Button", {
    Title = "Dịch Chuyển Đến Cây Ngẫu Nhiên",
    Callback = function()
        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        local map = Workspace:FindFirstChild("Map")
        if not hrp or not map then return end
        local foliage = map:FindFirstChild("Foliage") or map:FindFirstChild("Landmarks")
        if not foliage then return end
        local trees = {}
        for _, obj in ipairs(foliage:GetChildren()) do
            if obj.Name == "Small Tree" and obj:IsA("Model") then
                local trunk = obj:FindFirstChild("Trunk") or obj.PrimaryPart
                if trunk then
                    table.insert(trees, trunk)
                end
            end
        end
        if #trees > 0 then
            local trunk = trees[math.random(1, #trees)]
            local targetPosition = trunk.CFrame.Position + trunk.CFrame.RightVector * 3
            hrp.CFrame = CFrame.new(targetPosition)
        end
    end
})

safeCall(Tabs.Teleport, "Button", {
    Title = "Dịch Chuyển Đến Đe Rèn",
    Callback = function()
        pcall(function()
            local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            local target = Workspace.Map.Landmarks.ToolWorkshop.Building:GetChildren()[13]
            if target and target:FindFirstChild("Union") and hrp then
                hrp.CFrame = target.Union.CFrame
            end
        end)
    end
})

safeCall(Tabs.Teleport, "Button", {
    Title = "Dịch Chuyển Đến Pháo Đài",
    Callback = function()
        pcall(function()
            local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            local target = Workspace.Map.Landmarks.Stronghold.Building.Sign.ScaledModel
            if hrp and target then
                hrp.CFrame = target:GetPivot()
            end
        end)
    end
})

-- =========================================================
-- TAB KÉO VẬT PHẨM
-- =========================================================
safeCall(Tabs.Bring, "Section", { Title = "Mở Rương & Kéo Đồ" })

local autoOpenChests = false
local autoOpenChestRunning = false

local function setAutoOpenChestsState(state)
    autoOpenChests = (state == true)
    refreshAllFloatingButtons()
    if autoOpenChests and not autoOpenChestRunning then
        autoOpenChestRunning = true
        task.spawn(function()
            while autoOpenChests do
                pcall(function()
                    local chests = Workspace:FindFirstChild("Items")
                    if chests then
                        for _, chest in ipairs(chests:GetChildren()) do
                            if chest:IsA("Model") and chest.Name:match("^Item Chest%d*$") then
                                local prompt = chest:FindFirstChildWhichIsA("ProximityPrompt", true)
                                if prompt and fireproximityprompt then
                                    fireproximityprompt(prompt, 3)
                                end
                            end
                        end
                    end
                end)
                task.wait(2)
            end
            autoOpenChestRunning = false
        end)
    end
end

safeCall(Tabs.Bring, "Toggle", {
    Title = "Tự Động Mở Rương",
    Default = false,
    Callback = function(state)
        setAutoOpenChestsState(state)
    end
})

local BRING_OPTIONS = {
    "Kéo Tất Cả Vật Phẩm", "Tự Động Nướng Thịt", "Kéo Gỗ", "Kéo Trẻ Lạc", "Súng Lục (Revolver)",
    "Súng Trường (Rifle)", "Đạn Súng Trường", "Đạn Súng Lục", "Kiếm Katana", "Cưa Máy", "Chùy Gai (Morningstar)",
    "Súng ShotGun Chiến Thuật", "Phi Tiêu Kunai", "Khiên Chống Bạo Động", "Giáo (Spear)", "Rìu Tốt", "Rìu Mạnh", "Giáp Da",
    "Giáp Sắt", "Giáp Gai", "Chồng Tiền Xu", "Băng Gạc", "Hộp Cứu Thương", "Túi Tốt", "Túi Khổng Lồ",
    "Động Cơ Xe Hơi", "Quạt Hỏng", "Đài Hỏng", "Tấm Kim Loại", "Lốp Xe", "Than Đá", "Bình Nhiên Liệu",
    "Nhiên Liệu Sinh Học", "Thùng Dầu", "Da Sói", "Da Sói Đầu Đàn", "Da Gấu", "Ngọc Giáo Đồ",
    "Nguyên Mẫu Giáo Đồ", "Thí Nghiệm Giáo Đồ", "Đèn Pin Cũ", "Đèn Pin Mạnh", "Chân Thỏ",
    "Rìu Băng", "Xương Sườn", "Kiếm Băng", "Kiếm Laser", "Phi Tiêu Băng", "Quả Cầu Tuyết", "Súng Tia",
    "Pháo Laser", "Giáp Ngoài Hành Tinh", "Rác UFO", "Linh Kiện UFO", "Phế Liệu UFO", "Ngọc Rừng", "Da Cáo Tuyết"
}

local BRING_CALLBACKS = {}

BRING_CALLBACKS["Kéo Tất Cả Vật Phẩm"] = function()
    local items = Workspace:FindFirstChild("Items")
    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not items or not hrp then return end
    for _, item in ipairs(items:GetChildren()) do
        local part = item:FindFirstChildWhichIsA("BasePart") or (item:IsA("BasePart") and item)
        if part then
            pcall(function() part.CFrame = hrp.CFrame + Vector3.new(0, 3, 0) end)
        end
    end
end

BRING_CALLBACKS["Tự Động Nướng Thịt"] = function()
    local items = Workspace:FindFirstChild("Items")
    if not items then return end
    local campfirePos = Vector3.new(1.87, 4.33, -3.67)
    for _, item in pairs(items:GetChildren()) do
        if (item:IsA("Model") or item:IsA("BasePart")) and item.Name:lower():find("meat") then
            local part = item:FindFirstChildWhichIsA("BasePart") or item
            if part then
                pcall(function() part.CFrame = CFrame.new(campfirePos + Vector3.new(math.random(-2,2), 0.5, math.random(-2,2))) end)
            end
        end
    end
end

BRING_CALLBACKS["Kéo Gỗ"] = function()
    local items = Workspace:FindFirstChild("Items")
    local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not items or not root then return end
    for _, item in pairs(items:GetChildren()) do
        if item.Name:lower():find("log") and item:IsA("Model") then
            local main = item:FindFirstChildWhichIsA("BasePart")
            if main then
                pcall(function() main.CFrame = root.CFrame * CFrame.new(math.random(-5,5), 0, math.random(-5,5)) end)
            end
        end
    end
end

local function bringByName(name)
    local items = Workspace:FindFirstChild("Items")
    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not items or not hrp then return end
    for _, item in ipairs(items:GetChildren()) do
        if item:IsA("Model") and item.Name:lower():find(name) then
            local part = item:FindFirstChildWhichIsA("BasePart")
            if part then
                pcall(function() part.CFrame = hrp.CFrame + Vector3.new(0, 2, 0) end)
            end
        end
    end
end

BRING_CALLBACKS["Kéo Trẻ Lạc"] = function()
    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    for _, model in ipairs(Workspace:GetDescendants()) do
        if model:IsA("Model") and model.Name:lower():find("lost") and model:FindFirstChild("HumanoidRootPart") then
            pcall(function() model:PivotTo(hrp.CFrame + Vector3.new(0, 2, 0)) end)
        end
    end
end

local BY_NAME_LIST = {
    ["Súng Lục (Revolver)"] = "revolver", ["Súng Trường (Rifle)"] = "rifle", ["Đạn Súng Trường"] = "rifle ammo",
    ["Đạn Súng Lục"] = "revolver ammo", ["Kiếm Katana"] = "katana", ["Cưa Máy"] = "chainsaw",
    ["Chùy Gai (Morningstar)"] = "morningstar", ["Súng ShotGun Chiến Thuật"] = "tactical shotgun",
    ["Phi Tiêu Kunai"] = "kunai", ["Khiên Chống Bạo Động"] = "riot shield", ["Giáo (Spear)"] = "spear",
    ["Rìu Tốt"] = "good axe", ["Rìu Mạnh"] = "strong axe", ["Giáp Da"] = "leather armor",
    ["Giáp Sắt"] = "iron armor", ["Giáp Gai"] = "thorn armor", ["Chồng Tiền Xu"] = "coin stack",
    ["Băng Gạc"] = "bandage", ["Hộp Cứu Thương"] = "medkit", ["Túi Tốt"] = "good sack",
    ["Túi Khổng Lồ"] = "giant sack", ["Động Cơ Xe Hơi"] = "car engine", ["Quạt Hỏng"] = "broken fan",
    ["Đài Hỏng"] = "broken radio", ["Tấm Kim Loại"] = "sheet metal", ["Lốp Xe"] = "tyre",
    ["Than Đá"] = "coal", ["Bình Nhiên Liệu"] = "fuel canister", ["Nhiên Liệu Sinh Học"] = "biofuel",
    ["Thùng Dầu"] = "oil barrel", ["Da Sói"] = "wolf pelt", ["Da Sói Đầu Đàn"] = "alpha wolf pelt",
    ["Da Gấu"] = "bear pelt", ["Ngọc Giáo Đồ"] = "cultist gem", ["Nguyên Mẫu Giáo Đồ"] = "cultist prototype",
    ["Thí Nghiệm Giáo Đồ"] = "cultist experiment", ["Đèn Pin Cũ"] = "old flashlight",
    ["Đèn Pin Mạnh"] = "strong flashlight", ["Chân Thỏ"] = "rabbit foot", ["Rìu Băng"] = "ice axe",
    ["Xương Sườn"] = "ribs", ["Kiếm Băng"] = "ice sword", ["Kiếm Laser"] = "laser sword",
    ["Phi Tiêu Băng"] = "frozen shuriken", ["Quả Cầu Tuyết"] = "snowball", ["Súng Tia"] = "ray gun",
    ["Pháo Laser"] = "laser cannon", ["Giáp Ngoài Hành Tinh"] = "alien armor", ["Rác UFO"] = "ufo junk",
    ["Linh Kiện UFO"] = "ufo component", ["Phế Liệu UFO"] = "ufo scrap", ["Ngọc Rừng"] = "forest gem",
    ["Da Cáo Tuyết"] = "arctic fox pelt"
}

for option, name in pairs(BY_NAME_LIST) do
    BRING_CALLBACKS[option] = function()
        bringByName(name)
    end
end

local selectedBring = BRING_OPTIONS[1]

safeCall(Tabs.Bring, "Dropdown", {
    Title = "Chọn Vật Phẩm Muốn Kéo",
    Values = BRING_OPTIONS,
    Value = BRING_OPTIONS[1],
    Multi = false,
    AllowNone = false,
    Callback = function(choice)
        selectedBring = choice
    end
})

safeCall(Tabs.Bring, "Button", {
    Title = "Kéo Vật Phẩm Đã Chọn",
    Callback = function()
        local cb = BRING_CALLBACKS[selectedBring]
        if cb then cb() end
    end
})

-- =========================================================
-- TAB VÙNG ĐÁNH (HITBOX)
-- =========================================================
safeCall(Tabs.Hitbox, "Section", { Title = "Mở Rộng Vùng Đánh Quái" })

local hitboxSettings = {
    Wolf = false, Bunny = false, Cultist = false, Bear = false,
    PolarBear = false, ArcticFox = false, Mammoth = false, Alien = false,
    AlienElite = false, Show = false, Size = 10
}

local function updateHitboxForModel(model)
    local root = model:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local name = model.Name:lower()
    local shouldResize =
        (hitboxSettings.Wolf and (name:find("wolf") or name:find("alpha"))) or
        (hitboxSettings.Bunny and name:find("bunny")) or
        (hitboxSettings.Cultist and (name:find("cultist") or name:find("cross"))) or
        (hitboxSettings.Bear and name:find("bear")) or
        (hitboxSettings.PolarBear and name:find("polar")) or
        (hitboxSettings.ArcticFox and (name:find("arctic") or name:find("fox"))) or
        (hitboxSettings.Mammoth and name:find("mammoth")) or
        (hitboxSettings.Alien and name:find("alien")) or
        (hitboxSettings.AlienElite and name:find("elite"))

    if shouldResize then
        pcall(function()
            root.Size = Vector3.new(hitboxSettings.Size, hitboxSettings.Size, hitboxSettings.Size)
            root.Transparency = hitboxSettings.Show and 0.5 or 1
            root.Color = Color3.fromRGB(255, 255, 255)
            root.Material = Enum.Material.Neon
            root.CanCollide = false
        end)
    end
end

task.spawn(function()
    while true do
        pcall(function()
            for _, model in ipairs(Workspace:GetDescendants()) do
                if model:IsA("Model") and model:FindFirstChild("HumanoidRootPart") then
                    updateHitboxForModel(model)
                end
            end
        end)
        task.wait(2)
    end
end)

safeCall(Tabs.Hitbox, "Toggle", {Title = "Mở Rộng Hitbox Sói", Default = false, Callback = function(val) hitboxSettings.Wolf = val; refreshAllFloatingButtons() end})
safeCall(Tabs.Hitbox, "Toggle", {Title = "Mở Rộng Hitbox Thỏ", Default = false, Callback = function(val) hitboxSettings.Bunny = val; refreshAllFloatingButtons() end})
safeCall(Tabs.Hitbox, "Toggle", {Title = "Mở Rộng Hitbox Giáo Đồ", Default = false, Callback = function(val) hitboxSettings.Cultist = val; refreshAllFloatingButtons() end})
safeCall(Tabs.Hitbox, "Toggle", {Title = "Mở Rộng Hitbox Gấu", Default = false, Callback = function(val) hitboxSettings.Bear = val; refreshAllFloatingButtons() end})
safeCall(Tabs.Hitbox, "Toggle", {Title = "Mở Rộng Hitbox Gấu Bắc Cực", Default = false, Callback = function(val) hitboxSettings.PolarBear = val; refreshAllFloatingButtons() end})
safeCall(Tabs.Hitbox, "Toggle", {Title = "Mở Rộng Hitbox Cáo Tuyết", Default = false, Callback = function(val) hitboxSettings.ArcticFox = val; refreshAllFloatingButtons() end})
safeCall(Tabs.Hitbox, "Toggle", {Title = "Mở Rộng Hitbox Voi Ma Mút", Default = false, Callback = function(val) hitboxSettings.Mammoth = val; refreshAllFloatingButtons() end})
safeCall(Tabs.Hitbox, "Toggle", {Title = "Mở Rộng Hitbox Người Ngoài Hành Tinh", Default = false, Callback = function(val) hitboxSettings.Alien = val; refreshAllFloatingButtons() end})
safeCall(Tabs.Hitbox, "Toggle", {Title = "Mở Rộng Hitbox Tinh Anh Ngoài Hành Tinh", Default = false, Callback = function(val) hitboxSettings.AlienElite = val; refreshAllFloatingButtons() end})
safeCall(Tabs.Hitbox, "Slider", {Title = "Kích Thước Hitbox", Value = {Min = 2, Max = 50, Default = 10}, Step = 1, Callback = function(val) hitboxSettings.Size = tonumber(val) or 10 end})
safeCall(Tabs.Hitbox, "Toggle", {Title = "Hiển Thị Khung Hitbox", Default = false, Callback = function(val) hitboxSettings.Show = val; refreshAllFloatingButtons() end})

-- =========================================================
-- TAB TỰ ĐỘNG FARM NGÀY
-- =========================================================
safeCall(Tabs.AutoDays, "Section", { Title = "Tự Động Cày Ngày" })

local autoDaysActive = false
local autoDaysRunning = false

local function runAutoDaysLoop()
    if autoDaysRunning then return end
    autoDaysRunning = true
    task.spawn(function()
        local VirtualInputManager = game:GetService("VirtualInputManager")
        local center = Vector3.new(0.25, 7.82, -0.65)
        local platformPosition = Vector3.new(-1.88, -40.59, 3.62)
        local maxRadius = 1500
        local radiusStep = 50
        local angleStep = 10
        local delay = 0.05
        local carrotIterations = 15

        local function ensurePlatform()
            if not Workspace:FindFirstChild("SafePlatform") then
                local platform = Instance.new("Part")
                platform.Size = Vector3.new(10, 1, 10)
                platform.Position = platformPosition - Vector3.new(0, 0.5, 0)
                platform.Anchored = true
                platform.Name = "SafePlatform"
                platform.Parent = Workspace
            end
        end

        local function lookAt(target)
            pcall(function()
                if Camera and target then
                    Camera.CFrame = CFrame.new(Camera.CFrame.Position, target.Position)
                end
            end)
        end

        local function circleMovement(duration)
            local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if not root then return end
            local startTime = tick()
            while tick() - startTime < duration and autoDaysActive do
                for radius = 0, maxRadius, radiusStep do
                    for angleDeg = 0, 360, angleStep do
                        if not autoDaysActive then return end
                        local angleRad = math.rad(angleDeg)
                        local x = center.X + radius * math.cos(angleRad)
                        local z = center.Z + radius * math.sin(angleRad)
                        pcall(function() root.CFrame = CFrame.new(x, center.Y, z) end)
                        task.wait(delay)
                        if tick() - startTime >= duration then return end
                    end
                end
            end
        end

        local function collectCarrots(times)
            local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if not root then return end
            for _ = 1, times do
                if not autoDaysActive then return end
                local items = {}
                local itemsFolder = Workspace:FindFirstChild("Items")
                local mapFolder = Workspace:FindFirstChild("Map")
                local foliageFolder = mapFolder and mapFolder:FindFirstChild("Foliage")
                local carrot = itemsFolder and itemsFolder:FindFirstChild("Carrot")
                local patch = foliageFolder and foliageFolder:FindFirstChild("Carrot Patch")
                local berry = itemsFolder and itemsFolder:FindFirstChild("Berry")
                if carrot then table.insert(items, carrot) end
                if patch then table.insert(items, patch) end
                if berry then table.insert(items, berry) end
                for _, target in ipairs(items) do
                    if not autoDaysActive then return end
                    local part = target:IsA("Model") and target.PrimaryPart or target
                    if part then
                        local direction = (part.Position - root.Position).Unit
                        local offsetPos = part.Position - direction * 2
                        pcall(function() root.CFrame = CFrame.new(offsetPos + Vector3.new(0, 2, 0)) end)
                        lookAt(part)
                        pcall(function()
                            if VirtualInputManager then
                                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                                task.wait(0.1)
                                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
                            end
                        end)
                        break
                    end
                end
                task.wait(0.2)
            end
        end

        ensurePlatform()
        circleMovement(80)
        if autoDaysActive then
            local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if root then pcall(function() root.CFrame = CFrame.new(platformPosition) end) end
            task.wait(60)
            while autoDaysActive do
                collectCarrots(carrotIterations)
                if not autoDaysActive then break end
                root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if root then pcall(function() root.CFrame = CFrame.new(platformPosition) end) end
                task.wait(60)
            end
        end

        autoDaysRunning = false
    end)
end

local function setAutoDaysState(state)
    autoDaysActive = (state == true)
    refreshAllFloatingButtons()
    if autoDaysActive then
        runAutoDaysLoop()
    else
        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            pcall(function() hrp.CFrame = CFrame.new(traderPos) end)
        end
    end
end

safeCall(Tabs.AutoDays, "Toggle", {
    Title = "Kích Hoạt Tự Động Cày Ngày",
    Default = false,
    Callback = function(state)
        setAutoDaysState(state)
    end
})

safeCall(Tabs.AutoDays, "Section", { Title = "Tự Động Nướng Thức Ăn" })

local autoCookItems = { "Morsel", "Steak", "Ribs" }
getgenv().AutoDaysAutoCookEnabled = false

safeCall(Tabs.AutoDays, "Toggle", {
    Title = "Bật Tự Động Nướng Thức Ăn",
    Default = false,
    Callback = function(state)
        getgenv().AutoDaysAutoCookEnabled = state
        refreshAllFloatingButtons()
    end
})

task.spawn(function()
    while true do
        if getgenv().AutoDaysAutoCookEnabled then
            pcall(function()
                local folder = Workspace:FindFirstChild("Items")
                local remotes = ReplicatedStorage:FindFirstChild("RemoteEvents")
                if folder then
                    for _, itemName in ipairs(autoCookItems) do
                        for _, item in ipairs(folder:GetChildren()) do
                            if item.Name == itemName then
                                local part = item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart") or item:FindFirstChild("Handle")
                                if part then
                                    if not item.PrimaryPart then
                                        pcall(function() item.PrimaryPart = part end)
                                    end
                                    if remotes and remotes:FindFirstChild("RequestStartDraggingItem") then
                                        remotes.RequestStartDraggingItem:FireServer(item)
                                    end
                                    task.wait(0.05)
                                    item:SetPrimaryPartCFrame(CFrame.new(campfireDropPos))
                                    task.wait(0.05)
                                    if remotes and remotes:FindFirstChild("StopDraggingItem") then
                                        remotes.StopDraggingItem:FireServer(item)
                                    end
                                end
                            end
                        end
                    end
                end
            end)
        end
        task.wait(2.5)
    end
end)

-- =========================================================
-- TAB ESP MODEL (ĐA CHỨC NĂNG ĐỘC LẬP & KẾT NỐI VỚI WINDUI)
-- =========================================================
local function espClamp(v, a, b)
	return math.max(a, math.min(b, v))
end

local function espMe()
	local c = LocalPlayer.Character
	if not c then return end
	return c, c:FindFirstChild("HumanoidRootPart"), c:FindFirstChildOfClass("Humanoid")
end

local function espNew(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local EspMaid = {}
EspMaid.__index = EspMaid
function EspMaid.new() return setmetatable({ _t = {} }, EspMaid) end
function EspMaid:Add(x)
	table.insert(self._t, x)
	return x
end
function EspMaid:Clean()
	for _, x in ipairs(self._t) do
		local ty = typeof(x)
		if ty == "RBXScriptConnection" then
			x:Disconnect()
		elseif ty == "Instance" then
			x:Destroy()
		elseif ty == "function" then
			pcall(x)
		end
	end
	table.clear(self._t)
end

local EspModelState = {
	Flags = {},
	_l = {},
	Cfg = {
		ScanRange = 150,
		ModRange = 150,
		MobRange = 150,
		ItemRange = 200,
		ChestRange = 250,
		PlayerRange = 500,
		MaxTargets = 40,
	},
	Range = {
		ScanRange = { 10, 600, 5 },
		ModRange = { 10, 600, 5 },
		MobRange = { 10, 600, 5 },
		ItemRange = { 20, 800, 10 },
		ChestRange = { 20, 800, 10 },
		PlayerRange = { 50, 1200, 25 },
		MaxTargets = { 5, 100, 1 },
	},
}

function EspModelState:Get(f) return self.Flags[f] == true end
function EspModelState:_fire(key, ...)
	for _, fn in ipairs(self._l[key] or {}) do
		local ok, err = pcall(fn, ...)
		if not ok then warn("[EspModelTab]", key, err) end
	end
end
function EspModelState:Bind(key, fn)
	self._l[key] = self._l[key] or {}
	table.insert(self._l[key], fn)
end
function EspModelState:Set(flag, on)
	on = on == true
	if self:Get(flag) == on then return end
	self.Flags[flag] = on
	self:_fire(flag, on)
	self:_fire("*", flag, on)
end
function EspModelState:SetCfg(k, v)
	if type(v) ~= "number" or v ~= v then return false end
	local r = self.Range[k]
	if r then v = espClamp(v, r[1], r[2]) end
	self.Cfg[k] = v
	self:_fire("cfg", k, v)
	return true
end

local EspModelScanner = { Cand = {}, List = {}, _acc = 0 }

function EspModelScanner:Check(hum)
	if not hum or not hum.Parent then return nil end
	local okHealth, hp = pcall(function() return hum.Health end)
	if not okHealth or type(hp) ~= "number" or hp <= 0 then return nil end
	local m = hum.Parent
	if not m:IsA("Model") then return nil end
	if m == LocalPlayer.Character or Players:GetPlayerFromCharacter(m) then return nil end
	local r = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
	if not r or not r:IsA("BasePart") then return nil end
	return m, r
end

function EspModelScanner:Refresh()
	local _, hrp = espMe()
	if not hrp then
		self.List = {}
		return
	end
	local range = math.max(
		EspModelState.Cfg.ScanRange or 150,
		EspModelState.Cfg.ModRange or 150,
		EspModelState.Cfg.MobRange or 150
	) + 25
	local pos = hrp.Position
	local list = {}
	for hum in pairs(self.Cand) do
		local m, r = self:Check(hum)
		if m then
			local d = (r.Position - pos).Magnitude
			if d <= range then
				list[#list + 1] = { model = m, hum = hum, root = r, dist = d }
			end
		elseif not hum.Parent then
			self.Cand[hum] = nil
		end
	end
	for _, e in ipairs(list) do
		e.score = e.dist + math.abs(e.root.Position.Y - pos.Y) * 0.25
	end
	table.sort(list, function(a, b) return a.score < b.score end)
	self.List = list
end

function EspModelScanner:Init(maid)
	local function add(d)
		if d:IsA("Humanoid") then self.Cand[d] = true end
	end
	for _, d in ipairs(Workspace:GetDescendants()) do add(d) end
	maid:Add(Workspace.DescendantAdded:Connect(add))
	maid:Add(Workspace.DescendantRemoving:Connect(function(d) self.Cand[d] = nil end))
	maid:Add(RunService.Heartbeat:Connect(function(dt)
		self._acc += dt
		if self._acc >= 0.1 then
			self._acc = 0
			self:Refresh()
		end
	end))
end

local function isEspMobAlive(e)
	if not e or not e.model or not e.model.Parent then return false end
	local hum = e.hum
	if not hum or not hum.Parent then
		hum = e.model:FindFirstChildOfClass("Humanoid")
	end
	if not hum or not hum.Parent then return false end
	local okHealth, hp = pcall(function() return hum.Health end)
	if not okHealth or type(hp) ~= "number" or hp <= 0 then return false end
	return true
end

local ESP_COLOR_PRESETS = {
	{ name = "Default", color = nil, hlColor = nil },
	{ name = "Red", color = Color3.fromRGB(255, 70, 70), hlColor = Color3.fromRGB(255, 95, 95) },
	{ name = "Green", color = Color3.fromRGB(70, 235, 115), hlColor = Color3.fromRGB(80, 255, 150) },
	{ name = "Cyan", color = Color3.fromRGB(70, 225, 255), hlColor = Color3.fromRGB(80, 255, 200) },
	{ name = "Blue", color = Color3.fromRGB(80, 160, 255), hlColor = Color3.fromRGB(100, 185, 255) },
	{ name = "Yellow", color = Color3.fromRGB(255, 225, 75), hlColor = Color3.fromRGB(255, 235, 110) },
	{ name = "Purple", color = Color3.fromRGB(185, 105, 255), hlColor = Color3.fromRGB(205, 130, 255) },
	{ name = "White", color = Color3.fromRGB(245, 245, 250), hlColor = Color3.fromRGB(255, 255, 255) },
}

local function mkEspHL(adornee, parent, color)
	return espNew("Highlight", {
		Adornee = adornee, FillColor = color, OutlineColor = color,
		FillTransparency = 0.65, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
	}, parent)
end

local function espMeasure(model, root)
	local inv = root.CFrame:Inverse()
	local mn, mx
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p ~= root and p.Name ~= "HumanoidRootPart" then
			local h = p.Size / 2
			local cf = inv * p.CFrame
			for ix = -1, 1, 2 do
				for iy = -1, 1, 2 do
					for iz = -1, 1, 2 do
						local v = cf * Vector3.new(h.X * ix, h.Y * iy, h.Z * iz)
						if mn then
							mn = Vector3.new(math.min(mn.X, v.X), math.min(mn.Y, v.Y), math.min(mn.Z, v.Z))
							mx = Vector3.new(math.max(mx.X, v.X), math.max(mx.Y, v.Y), math.max(mx.Z, v.Z))
						else
							mn, mx = v, v
						end
					end
				end
			end
		end
	end
	if not mn then
		local s = root.Size
		mn, mx = -s / 2, s / 2
	end
	return (mn + mx) / 2, (mx - mn)
end

local function isAnyPlayerRelatedEspModel(model)
	if not model or typeof(model) ~= "Instance" then
		return false
	end
	if Players:GetPlayerFromCharacter(model) ~= nil then
		return true
	end
	for _, pl in ipairs(Players:GetPlayers()) do
		local ch = pl.Character
		if ch and (ch == model or model:IsDescendantOf(ch) or ch:IsDescendantOf(model)) then
			return true
		end
	end
	local anc = model.Parent
	while anc and anc ~= Workspace do
		if Players:GetPlayerFromCharacter(anc) ~= nil then
			return true
		end
		for _, pl in ipairs(Players:GetPlayers()) do
			if anc == pl or (pl.Character and anc == pl.Character) then
				return true
			end
		end
		anc = anc.Parent
	end
	return false
end

local function isPureMobForEsp(e)
	if not e or not e.model or not e.model.Parent then
		return false
	end
	if not e.model:IsA("Model") then
		return false
	end
	if e.model == LocalPlayer.Character or isAnyPlayerRelatedEspModel(e.model) then
		return false
	end
	if not e.root or not e.root:IsA("BasePart") or not e.root.Parent then
		return false
	end
	return isEspMobAlive(e)
end

local function getEspTargetRoot(obj)
	if not obj or typeof(obj) ~= "Instance" then return nil end
	if obj:IsA("BasePart") then return obj end
	if obj:IsA("Model") then
		return obj.PrimaryPart
			or obj:FindFirstChild("HumanoidRootPart")
			or obj:FindFirstChild("Handle")
			or obj:FindFirstChildWhichIsA("BasePart", true)
	end
	return obj:FindFirstChildWhichIsA("BasePart", true)
end

local function getEspTargetLabel(obj)
	if not obj or typeof(obj) ~= "Instance" then return "Target" end
	if obj:IsA("Model") then
		local hum = obj:FindFirstChildOfClass("Humanoid")
		if hum and hum.DisplayName and hum.DisplayName ~= "" and hum.DisplayName ~= obj.Name then
			return string.format("%s [%s]", obj.Name, hum.DisplayName)
		end
	end
	return obj.Name
end

local EspModelTab = { recs = {}, hlN = 0, hlMax = 30, colorIndex = 1 }

function EspModelTab:GetActiveColor(defaultColor)
	local preset = ESP_COLOR_PRESETS[self.colorIndex]
	if preset and preset.color then
		return preset.color
	end
	return defaultColor
end

function EspModelTab:GetActiveHLColor(defaultHL)
	local preset = ESP_COLOR_PRESETS[self.colorIndex]
	if preset and preset.hlColor then
		return preset.hlColor
	end
	return defaultHL
end

function EspModelTab:GetColorName()
	local preset = ESP_COLOR_PRESETS[self.colorIndex]
	return (preset and preset.name) or "Default"
end

function EspModelTab:CycleColor()
	self.colorIndex += 1
	if self.colorIndex > #ESP_COLOR_PRESETS then
		self.colorIndex = 1
	end
	for _, rec in pairs(self.recs) do
		if rec.hl then
			rec.hl:Destroy()
			rec.hl = nil
			self.hlN -= 1
		end
	end
	return self:GetColorName(), self:GetActiveColor(Color3.fromRGB(255, 235, 110))
end

function EspModelTab:Comp(rec, key, on, make)
	if not on then
		if rec[key] then
			rec[key]:Destroy()
			rec[key] = nil
		end
		return nil
	end
	if not rec[key] then rec[key] = make() end
	return rec[key]
end

function EspModelTab:Kill(rec)
	for _, k in ipairs({ "line", "box", "name", "dist" }) do
		if rec[k] then
			rec[k]:Destroy()
			rec[k] = nil
		end
	end
	if rec.hl then
		rec.hl:Destroy()
		rec.hl = nil
		self.hlN -= 1
	end
end

function EspModelTab:Label()
	return espNew("TextLabel", {
		BackgroundTransparency = 1, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0,
		Font = Enum.Font.GothamBold, TextSize = 13, Size = UDim2.fromOffset(180, 14), Visible = false,
	}, self.gui)
end

function EspModelTab:Draw(rec, e, dist, c, fl, opts)
	opts = opts or {}
	local rp = c:WorldToViewportPoint(e.root.Position)
	local onScreen = rp.Z > 0

	if os.clock() - rec.mt > 0.5 then
		if e.model:IsA("Model") then
			rec.center, rec.size = espMeasure(e.model, e.root)
		else
			rec.center = Vector3.zero
			rec.size = e.root.Size
		end
		rec.mt = os.clock()
	end

	local showLine = opts.line == true
	local showBox = opts.box == true
	local showName = opts.name == true
	local showDist = opts.dist == true
	local showHL = opts.hl == true

	local needBox = showBox or showName or showDist
	local x0, y0, x1, y1
	if needBox and onScreen then
		local mnx, mny, mxx, mxy = math.huge, math.huge, -math.huge, -math.huge
		local validPts = 0
		local cf = e.root.CFrame
		for ix = -1, 1, 2 do
			for iy = -1, 1, 2 do
				for iz = -1, 1, 2 do
					local worldPt = cf * (rec.center + Vector3.new(ix, iy, iz) * rec.size / 2)
					local sp, inFront = c:WorldToViewportPoint(worldPt)
					if inFront and sp.Z > 0 then
						validPts += 1
						mnx, mny = math.min(mnx, sp.X), math.min(mny, sp.Y)
						mxx, mxy = math.max(mxx, sp.X), math.max(mxy, sp.Y)
					end
				end
			end
		end
		if validPts >= 1 then
			if validPts < 8 then
				local halfW = math.clamp(450 / math.max(rp.Z, 1), 16, 140)
				local halfH = math.clamp(750 / math.max(rp.Z, 1), 24, 220)
				mnx = math.min(mnx, rp.X - halfW)
				mxx = math.max(mxx, rp.X + halfW)
				mny = math.min(mny, rp.Y - halfH)
				mxy = math.max(mxy, rp.Y + halfH)
			end
			x0, y0, x1, y1 = mnx, mny, mxx, mxy
		end
	end

	local activeColor = self:GetActiveColor(fl.color)
	local activeHLColor = self:GetActiveHLColor(fl.hlColor)

	local line = self:Comp(rec, "line", showLine, function()
		return espNew("Frame", { BackgroundColor3 = activeColor, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Visible = false }, self.gui)
	end)
	if line then
		line.BackgroundColor3 = activeColor
		if onScreen then
			local vs = c.ViewportSize
			local ax, ay, bx, by = vs.X / 2, 0, rp.X, rp.Y
			local dx, dy = bx - ax, by - ay
			line.Position = UDim2.fromOffset((ax + bx) / 2, (ay + by) / 2)
			line.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), 1.5)
			line.Rotation = math.deg(math.atan2(dy, dx))
			line.Visible = true
		else
			line.Visible = false
		end
	end

	local box = self:Comp(rec, "box", showBox, function()
		local f = espNew("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false }, self.gui)
		espNew("UIStroke", { Color = activeColor, Thickness = 1.5 }, f)
		return f
	end)
	if box then
		local st = box:FindFirstChildOfClass("UIStroke")
		if st then st.Color = activeColor end
		if x0 then
			box.Position = UDim2.fromOffset(x0, y0)
			box.Size = UDim2.fromOffset(x1 - x0, y1 - y0)
			box.Visible = true
		else
			box.Visible = false
		end
	end

	local cx = x0 and (x0 + x1) / 2 or rp.X
	local top = y0 or (rp.Y - 25)
	local bot = y1 or (rp.Y + 25)

	local name = self:Comp(rec, "name", showName, function() return self:Label() end)
	if name then
		name.Text = opts.label or e.model.Name
		name.TextColor3 = opts.nameColor or Color3.new(1, 1, 1)
		name.AnchorPoint = Vector2.new(0.5, 1)
		name.Position = UDim2.fromOffset(cx, top - 2)
		name.Visible = onScreen
	end

	local dl = self:Comp(rec, "dist", showDist, function() return self:Label() end)
	if dl then
		dl.Text = string.format("%.0f studs (%.0fm)", dist, dist * 0.28)
		dl.TextColor3 = opts.distColor or Color3.fromRGB(255, 230, 120)
		dl.AnchorPoint = Vector2.new(0.5, 0)
		dl.Position = UDim2.fromOffset(cx, bot + 2)
		dl.Visible = onScreen
	end

	if showHL then
		local adornee = e.model:IsA("Model") and e.model or e.root
		if not rec.hl and self.hlN < self.hlMax then
			rec.hl = mkEspHL(adornee, self.folder, activeHLColor)
			self.hlN += 1
		elseif rec.hl then
			rec.hl.Adornee = adornee
			rec.hl.FillColor = activeHLColor
			rec.hl.OutlineColor = activeHLColor
		end
	elseif rec.hl then
		rec.hl:Destroy()
		rec.hl = nil
		self.hlN -= 1
	end
end

local ESP_MODES = {
	{
		key = "EspMobFull",
		title = "ESP Quái Đầy Đủ (Khung + Tên + Khoảng Cách)",
		kind = "mob",
		rangeKey = "MobRange",
		opts = { box = true, name = true, dist = true },
		fl = { color = Color3.fromRGB(255, 70, 70), hlColor = Color3.fromRGB(255, 95, 95) },
	},
	{
		key = "EspMobHighlight",
		title = "ESP Highlight Quái (Xuyên Tường)",
		kind = "mob",
		rangeKey = "MobRange",
		opts = { hl = true, name = true },
		fl = { color = Color3.fromRGB(80, 255, 200), hlColor = Color3.fromRGB(80, 255, 200) },
	},
	{
		key = "EspMobTracer",
		title = "ESP Đường Kẻ Quái (Tracer Line)",
		kind = "mob",
		rangeKey = "MobRange",
		opts = { line = true, dist = true },
		fl = { color = Color3.fromRGB(255, 175, 65), hlColor = Color3.fromRGB(255, 175, 65) },
	},
	{
		key = "EspItemRadar",
		title = "ESP Vật Phẩm (Items)",
		kind = "item",
		rangeKey = "ItemRange",
		opts = { name = true, dist = true, box = true },
		fl = { color = Color3.fromRGB(90, 225, 255), hlColor = Color3.fromRGB(90, 225, 255) },
	},
	{
		key = "EspChestRadar",
		title = "ESP Rương / Hộp (Item Chest)",
		kind = "chest",
		rangeKey = "ChestRange",
		opts = { name = true, dist = true, box = true, hl = true },
		fl = { color = Color3.fromRGB(255, 220, 75), hlColor = Color3.fromRGB(255, 220, 75) },
	},
	{
		key = "EspPlayerRadar",
		title = "ESP Người Chơi (Players)",
		kind = "player",
		rangeKey = "PlayerRange",
		opts = { box = true, name = true, dist = true, line = true },
		fl = { color = Color3.fromRGB(165, 115, 255), hlColor = Color3.fromRGB(190, 145, 255) },
	},
}

local function makeTargetKey(kind, obj)
	return kind .. "::" .. tostring(obj:GetDebugId())
end

local function collectCandidatesByKind(kind, hrp, maxRange, maxTargets)
	local out = {}
	local pos = hrp.Position

	if kind == "mob" then
		for _, e in ipairs(EspModelScanner.List) do
			if isPureMobForEsp(e) then
				local d = (e.root.Position - pos).Magnitude
				if d <= maxRange then
					out[#out + 1] = {
						key = makeTargetKey("mob", e.model),
						model = e.model,
						root = e.root,
						dist = d,
						label = getEspTargetLabel(e.model),
					}
				end
			end
		end
	elseif kind == "item" then
		local itemsFolder = Workspace:FindFirstChild("Items")
		if itemsFolder then
			for _, obj in ipairs(itemsFolder:GetChildren()) do
				if not obj.Name:lower():find("chest") then
					local root = getEspTargetRoot(obj)
					if root and root.Parent then
						local d = (root.Position - pos).Magnitude
						if d <= maxRange then
							out[#out + 1] = {
								key = makeTargetKey("item", obj),
								model = obj,
								root = root,
								dist = d,
								label = getEspTargetLabel(obj),
							}
						end
					end
				end
			end
		end
	elseif kind == "chest" then
		local itemsFolder = Workspace:FindFirstChild("Items")
		if itemsFolder then
			for _, obj in ipairs(itemsFolder:GetChildren()) do
				if obj.Name:lower():find("chest") or obj.Name:lower():find("crate") then
					local root = getEspTargetRoot(obj)
					if root and root.Parent then
						local d = (root.Position - pos).Magnitude
						if d <= maxRange then
							out[#out + 1] = {
								key = makeTargetKey("chest", obj),
								model = obj,
								root = root,
								dist = d,
								label = getEspTargetLabel(obj),
							}
						end
					end
				end
			end
		end
	elseif kind == "player" then
		for _, pl in ipairs(Players:GetPlayers()) do
			if pl ~= LocalPlayer and pl.Character then
				local root = pl.Character:FindFirstChild("HumanoidRootPart") or pl.Character.PrimaryPart
				local hum = pl.Character:FindFirstChildOfClass("Humanoid")
				if root and root.Parent and (not hum or hum.Health > 0) then
					local d = (root.Position - pos).Magnitude
					if d <= maxRange then
						out[#out + 1] = {
							key = makeTargetKey("player", pl.Character),
							model = pl.Character,
							root = root,
							dist = d,
							label = pl.DisplayName ~= "" and (pl.DisplayName .. " (@" .. pl.Name .. ")") or pl.Name,
						}
					end
				end
			end
		end
	end

	table.sort(out, function(a, b) return a.dist < b.dist end)
	if #out > maxTargets then
		local trimmed = {}
		for i = 1, maxTargets do
			trimmed[i] = out[i]
		end
		return trimmed
	end
	return out
end

function EspModelTab:AnyModeOn()
	for _, modeDef in ipairs(ESP_MODES) do
		if EspModelState:Get(modeDef.key) then
			return true
		end
	end
	return false
end

function EspModelTab:StepAll()
	local c = Workspace.CurrentCamera
	if not c then return end
	local _, hrp = espMe()
	local activeKeys = {}
	local maxTargets = EspModelState.Cfg.MaxTargets or 40

	if hrp and self:AnyModeOn() then
		for _, modeDef in ipairs(ESP_MODES) do
			if EspModelState:Get(modeDef.key) then
				local maxRange = EspModelState.Cfg[modeDef.rangeKey] or EspModelState.Cfg.ScanRange or 150
				local candidates = collectCandidatesByKind(modeDef.kind, hrp, maxRange, maxTargets)
				for _, entry in ipairs(candidates) do
					local fullKey = modeDef.key .. "|" .. entry.key
					activeKeys[fullKey] = true
					local rec = self.recs[fullKey]
					if not rec then
						rec = {
							mt = 0,
							center = Vector3.zero,
							size = entry.root.Size,
							kind = modeDef.kind,
							modeKey = modeDef.key,
						}
						self.recs[fullKey] = rec
					end
					self:Draw(rec, entry, entry.dist, c, modeDef.fl, {
						line = modeDef.opts.line,
						box = modeDef.opts.box,
						name = modeDef.opts.name,
						dist = modeDef.opts.dist,
						hl = modeDef.opts.hl,
						label = entry.label,
					})
				end
			end
		end
	end

	for fullKey, rec in pairs(self.recs) do
		local stillValid = activeKeys[fullKey] == true
		if stillValid and rec.kind == "mob" and isAnyPlayerRelatedEspModel(rec.model) then
			stillValid = false
		end
		if not stillValid then
			self:Kill(rec)
			self.recs[fullKey] = nil
		end
	end
end

function EspModelTab:Init(root)
	if not self.gui then
		self.gui = PlayerGui:FindFirstChild("DbgEsp")
		if not self.gui and root then
			self.gui = root:Add(espNew("ScreenGui", { Name = "DbgEsp", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 50 }, PlayerGui))
		end
	end
	if not self.folder then
		self.folder = Workspace:FindFirstChild("DbgEspHL")
		if not self.folder and root then
			self.folder = root:Add(espNew("Folder", { Name = "DbgEspHL" }, Workspace))
		end
	end
	EspModelScanner:Init(root)
	if root then
		root:Add(RunService.RenderStepped:Connect(function()
			self:StepAll()
		end))
	end
end

function EspModelTab:Cleanup()
	for key, rec in pairs(self.recs) do
		self:Kill(rec)
		self.recs[key] = nil
	end
end

local espRootMaid = EspMaid.new()
EspModelTab:Init(espRootMaid)

safeCall(Tabs.EspModel, "Section", { Title = "Tùy Chọn Màu ESP" })

local espColorPresetNames = {}
for _, preset in ipairs(ESP_COLOR_PRESETS) do
	table.insert(espColorPresetNames, preset.name)
end

safeCall(Tabs.EspModel, "Dropdown", {
	Title = "Màu ESP",
	Values = espColorPresetNames,
	Value = EspModelTab:GetColorName(),
	Multi = false,
	AllowNone = false,
	Callback = function(selected)
		if type(selected) == "string" then
			for idx, preset in ipairs(ESP_COLOR_PRESETS) do
				if preset.name == selected then
					EspModelTab.colorIndex = idx
					for _, rec in pairs(EspModelTab.recs) do
						if rec.hl then
							rec.hl:Destroy()
							rec.hl = nil
							EspModelTab.hlN -= 1
						end
					end
					break
				end
			end
		end
	end
})

safeCall(Tabs.EspModel, "Button", {
	Title = "Đổi Nhanh Màu ESP",
	Callback = function()
		local name = EspModelTab:CycleColor()
		pcall(function()
			StarterGui:SetCore("SendNotification", {
				Title = "Màu ESP",
				Text = "Đã đổi sang: " .. tostring(name),
				Duration = 1.5,
			})
		end)
	end
})

safeCall(Tabs.EspModel, "Section", { Title = "Các Chức Năng ESP Độc Lập" })

for _, modeDef in ipairs(ESP_MODES) do
	safeCall(Tabs.EspModel, "Toggle", {
		Title = modeDef.title,
		Default = EspModelState:Get(modeDef.key),
		Callback = function(state)
			EspModelState:Set(modeDef.key, state); refreshAllFloatingButtons()
		end
	})
end

safeCall(Tabs.EspModel, "Section", { Title = "Phạm Vi & Giới Hạn Từng Chức Năng" })

local espSliders = {
	{ title = "Phạm Vi ESP Quái (Mob Range)", key = "MobRange" },
	{ title = "Phạm Vi ESP Vật Phẩm (Item Range)", key = "ItemRange" },
	{ title = "Phạm Vi ESP Rương (Chest Range)", key = "ChestRange" },
	{ title = "Phạm Vi ESP Người Chơi (Player Range)", key = "PlayerRange" },
	{ title = "Giới Hạn Mục Tiêu Tối Đa", key = "MaxTargets" },
}

for _, sl in ipairs(espSliders) do
	local rng = EspModelState.Range[sl.key]
	local minVal = rng and rng[1] or 10
	local maxVal = rng and rng[2] or 500
	local stepVal = rng and rng[3] or 1
	local defVal = EspModelState.Cfg[sl.key] or minVal
	safeCall(Tabs.EspModel, "Slider", {
		Title = sl.title,
		Value = { Min = minVal, Max = maxVal, Default = defVal },
		Step = stepVal,
		Callback = function(val)
			EspModelState:SetCfg(sl.key, tonumber(val) or defVal)
		end
	})
end

-- =========================================================
-- TAB KHÁC (ĐỘC LẬP TỪNG FLAG & GIỮ NGUYÊN LOGIC)
-- =========================================================
local KhacRayIgnore = {}

local function khacClamp(v, a, b)
	return math.max(a, math.min(b, v))
end

local function khacMe()
	local c = LocalPlayer.Character
	if not c then return end
	return c, c:FindFirstChild("HumanoidRootPart"), c:FindFirstChildOfClass("Humanoid")
end

local function khacNew(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local KhacMaid = {}
KhacMaid.__index = KhacMaid
function KhacMaid.new() return setmetatable({ _t = {} }, KhacMaid) end
function KhacMaid:Add(x)
	table.insert(self._t, x)
	return x
end
function KhacMaid:Clean()
	for _, x in ipairs(self._t) do
		local ty = typeof(x)
		if ty == "RBXScriptConnection" then
			x:Disconnect()
		elseif ty == "Instance" then
			x:Destroy()
		elseif ty == "function" then
			pcall(x)
		end
	end
	table.clear(self._t)
end

local KhacState = {
	Flags = {},
	Snap = {},
	_l = {},
	Cfg = {
		BarrierSize = 14,
		DownDepth = 8,
		DroneHeight = 6,
		FlySpeed = 50,
		WalkSpeed = 32,
	},
	Range = {
		BarrierSize = { 6, 60, 1 },
		DownDepth = { 2, 100, 1 },
		DroneHeight = { 1, 100, 1 },
		FlySpeed = { 5, 300, 1 },
		WalkSpeed = { 1, 300, 1 },
	},
}

function KhacState:Get(f) return self.Flags[f] == true end
function KhacState:_fire(key, ...)
	for _, fn in ipairs(self._l[key] or {}) do
		local ok, err = pcall(fn, ...)
		if not ok then warn("[KhacTab]", key, err) end
	end
end
function KhacState:Bind(key, fn)
	self._l[key] = self._l[key] or {}
	table.insert(self._l[key], fn)
end
function KhacState:Set(flag, on)
	on = on == true
	if self:Get(flag) == on then return end
	self.Flags[flag] = on
	self:_fire(flag, on)
	self:_fire("*", flag, on)
end
function KhacState:SetCfg(k, v)
	if type(v) ~= "number" or v ~= v then return false end
	local r = self.Range[k]
	if r then v = khacClamp(v, r[1], r[2]) end
	self.Cfg[k] = v
	self:_fire("cfg", k, v)
	return true
end
function KhacState:Save(k, v)
	if self.Snap[k] == nil then self.Snap[k] = { v = v } end
end
function KhacState:Take(k)
	local s = self.Snap[k]
	self.Snap[k] = nil
	if s then return s.v end
end

local KhacFeatures = {}
local function khacFeature(flag, enable)
	KhacState:Bind(flag, function(on)
		local old = KhacFeatures[flag]
		if old then
			old:Clean()
			KhacFeatures[flag] = nil
		end
		if on then
			local m = KhacMaid.new()
			KhacFeatures[flag] = m
			local ok, err = pcall(enable, m)
			if not ok then
				warn("[KhacTab] Lỗi bật " .. flag .. ": " .. tostring(err))
				m:Clean()
				KhacFeatures[flag] = nil
				task.defer(KhacState.Set, KhacState, flag, false)
			end
		end
	end)
end

local KhacMove = { keyUp = false, keyDown = false, btnUp = false, btnDown = false }
function KhacMove:Vert()
	local v = 0
	if self.keyUp or self.btnUp then v += 1 end
	if self.keyDown or self.btnDown then v -= 1 end
	return v
end

local KhacNoClip = { reasons = {}, snap = {}, conn = nil }
function KhacNoClip:Set(reason, on)
	self.reasons[reason] = on or nil
	if next(self.reasons) then
		if not self.conn then
			self.conn = RunService.Stepped:Connect(function()
				local c = LocalPlayer.Character
				if not c then return end
				for _, p in ipairs(c:GetDescendants()) do
					if p:IsA("BasePart") then
						if self.snap[p] == nil then self.snap[p] = p.CanCollide end
						if p.CanCollide then p.CanCollide = false end
					end
				end
			end)
		end
	elseif self.conn then
		self.conn:Disconnect()
		self.conn = nil
		for p, v in pairs(self.snap) do
			if p.Parent then p.CanCollide = v end
		end
		table.clear(self.snap)
	end
end

local function khacGroundY(hrp)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local fl = { LocalPlayer.Character }
	for _, x in ipairs(KhacRayIgnore) do fl[#fl + 1] = x end
	rp.FilterDescendantsInstances = fl
	local r = Workspace:Raycast(hrp.Position, Vector3.new(0, -1000, 0), rp)
	return r and r.Position.Y
end

local function khacFlight(flag, mode)
	khacFeature(flag, function(m)
		local _, hrp, hum = khacMe()
		if not hrp or not hum then error("Chưa có nhân vật") end

		local bv = khacNew("BodyVelocity", { MaxForce = Vector3.one * 1e9, Velocity = Vector3.zero }, hrp)
		local bg = khacNew("BodyGyro", { MaxTorque = Vector3.one * 1e9, P = 20000, D = 1000, CFrame = hrp.CFrame }, hrp)
		m:Add(bv)
		m:Add(bg)

		KhacState:Save("fly_ps_" .. flag, hum.PlatformStand)
		hum.PlatformStand = true
		m:Add(function()
			local _, _, h = khacMe()
			local v = KhacState:Take("fly_ps_" .. flag)
			if h and v ~= nil then h.PlatformStand = v end
		end)

		local holdY = hrp.Position.Y
		if mode == "down" then
			KhacNoClip:Set("FlyDown", true)
			m:Add(function() KhacNoClip:Set("FlyDown", false) end)
			holdY = (khacGroundY(hrp) or holdY) - KhacState.Cfg.DownDepth
		end
		local tilt = (mode == "dron" and -math.pi / 2) or (mode == "down" and math.pi / 2) or 0

		m:Add(RunService.Heartbeat:Connect(function(dt)
			local _, r, h = khacMe()
			local c = Workspace.CurrentCamera
			if not r or not h or not c or h.Health <= 0 then return end
			local look = c.CFrame.LookVector
			bg.CFrame = CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0) * CFrame.Angles(tilt, 0, 0)

			local sp = KhacState.Cfg.FlySpeed
			local inp = KhacMove:Vert()
			local dir = h.MoveDirection
			local vy = 0
			if mode == "air" then
				vy = inp * sp
			elseif mode == "dron" then
				if inp ~= 0 then KhacState:SetCfg("DroneHeight", KhacState.Cfg.DroneHeight + inp * 6 * dt) end
				local g = khacGroundY(r)
				local ty
				if g then
					ty = g + KhacState.Cfg.DroneHeight
					holdY = ty
				else
					holdY += inp * 6 * dt
					ty = holdY
				end
				vy = khacClamp((ty - r.Position.Y) * 5, -sp, sp)
			else
				holdY += inp * math.min(sp, 40) * dt
				vy = khacClamp((holdY - r.Position.Y) * 5, -sp, sp)
			end
			bv.Velocity = Vector3.new(dir.X * sp, vy, dir.Z * sp)
		end))
	end)
end

local KhacCombat = {}
KhacCombat.BlockDamageHook = function(hum, mobs) end

local KHAC_NV_PROPS = { "Brightness", "ClockTime", "FogStart", "FogEnd", "Ambient", "OutdoorAmbient", "GlobalShadows", "ExposureCompensation" }
local Lighting = game:GetService("Lighting")

local KhacTab = {}

function KhacTab:Init(root)
	root:Add(UIS.InputBegan:Connect(function(i, gp)
		if gp then return end
		if i.KeyCode == Enum.KeyCode.E then KhacMove.keyUp = true end
		if i.KeyCode == Enum.KeyCode.Q then KhacMove.keyDown = true end
	end))
	root:Add(UIS.InputEnded:Connect(function(i)
		if i.KeyCode == Enum.KeyCode.E then KhacMove.keyUp = false end
		if i.KeyCode == Enum.KeyCode.Q then KhacMove.keyDown = false end
	end))

	khacFlight("FlyAir", "air")
	khacFlight("FlyDron", "dron")
	khacFlight("FlyDown", "down")

	khacFeature("NoClip", function(m)
		KhacNoClip:Set("User", true)
		m:Add(function() KhacNoClip:Set("User", false) end)
	end)

	khacFeature("Speed", function(m)
		local _, _, hum = khacMe()
		if hum then KhacState:Save("WalkSpeed", hum.WalkSpeed) end
		m:Add(RunService.Heartbeat:Connect(function()
			local _, _, h = khacMe()
			if h and h.WalkSpeed ~= KhacState.Cfg.WalkSpeed then h.WalkSpeed = KhacState.Cfg.WalkSpeed end
		end))
		m:Add(function()
			local _, _, h = khacMe()
			local v = KhacState:Take("WalkSpeed")
			if h and v ~= nil then h.WalkSpeed = v end
		end)
	end)

	khacFeature("JumpingAir", function(m)
		local last = 0
		m:Add(UIS.JumpRequest:Connect(function()
			local _, r, h = khacMe()
			if not h or not r or h.Health <= 0 then return end
			if os.clock() - last < 0.12 then return end
			last = os.clock()
			local st = h:GetState()
			if st == Enum.HumanoidStateType.Freefall or st == Enum.HumanoidStateType.Jumping then
				local power = h.UseJumpPower and h.JumpPower or math.sqrt(2 * Workspace.Gravity * h.JumpHeight)
				h:ChangeState(Enum.HumanoidStateType.Jumping)
				local v = r.AssemblyLinearVelocity
				r.AssemblyLinearVelocity = Vector3.new(v.X, math.max(power, 30), v.Z)
			end
		end))
	end)

	khacFeature("NightVision", function(m)
		local orig, atm = {}, {}
		for _, k in ipairs(KHAC_NV_PROPS) do orig[k] = Lighting[k] end
		local function apply()
			Lighting.Brightness = 2
			Lighting.ClockTime = 14
			Lighting.FogStart = 1e5
			Lighting.FogEnd = 1e6
			Lighting.Ambient = Color3.fromRGB(200, 200, 200)
			Lighting.OutdoorAmbient = Color3.fromRGB(200, 200, 200)
			Lighting.GlobalShadows = false
			Lighting.ExposureCompensation = 0.5
			for _, a in ipairs(Lighting:GetChildren()) do
				if a:IsA("Atmosphere") then
					if not atm[a] then atm[a] = { a.Density, a.Haze } end
					a.Density, a.Haze = 0, 0
				end
			end
		end
		apply()
		local acc = 0
		m:Add(RunService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc >= 0.5 then
				acc = 0
				apply()
			end
		end))
		m:Add(function()
			for k, v in pairs(orig) do Lighting[k] = v end
			for a, v in pairs(atm) do
				if a.Parent then a.Density, a.Haze = v[1], v[2] end
			end
		end)
	end)

	khacFeature("FixLag", function(m)
		local log, alive = {}, true
		local function trim(o)
			if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("Smoke")
				or o:IsA("Fire") or o:IsA("Sparkles") or o:IsA("PostEffect") then
				if o.Enabled then
					log[#log + 1] = { o, "Enabled", true }
					o.Enabled = false
				end
			elseif o:IsA("BasePart") and o.CastShadow then
				log[#log + 1] = { o, "CastShadow", true }
				o.CastShadow = false
			end
		end
		local q
		pcall(function()
			q = settings().Rendering.QualityLevel
			settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
		end)
		task.spawn(function()
			local n = 0
			for _, r in ipairs({ Workspace, Lighting }) do
				for _, o in ipairs(r:GetDescendants()) do
					if not alive then return end
					trim(o)
					n += 1
					if n % 500 == 0 then task.wait() end
				end
			end
		end)
		m:Add(Workspace.DescendantAdded:Connect(trim))
		m:Add(Lighting.DescendantAdded:Connect(trim))
		m:Add(function()
			alive = false
			for _, r in ipairs(log) do
				if r[1].Parent then pcall(function() r[1][r[2]] = r[3] end) end
			end
			if q then pcall(function() settings().Rendering.QualityLevel = q end) end
		end)
	end)

	khacFeature("PlayerBarrier", function(m)
		local folder = m:Add(khacNew("Folder", { Name = "DbgBarrier" }, Workspace))
		local walls = {}
		for i = 1, 6 do
			walls[i] = khacNew("Part", {
				Anchored = true, CanCollide = true, CanQuery = false, CanTouch = false,
				CastShadow = false, Transparency = 1, Size = Vector3.one,
			}, folder)
		end
		local touchSnap = {}
		local function restoreModel(model)
			local sn = touchSnap[model]
			if not sn then return end
			touchSnap[model] = nil
			for part, v in pairs(sn) do
				if part.Parent then part.CanTouch = v end
			end
		end
		local _, _, h0 = khacMe()
		local last = h0 and h0.Health

		m:Add(RunService.Heartbeat:Connect(function()
			local _, hrp, h = khacMe()
			if not hrp then return end
			local sz, t, pos = KhacState.Cfg.BarrierSize, 1, hrp.Position
			local o = sz / 2
			local defs = {
				{ Vector3.new(o, 0, 0), Vector3.new(t, sz, sz) }, { Vector3.new(-o, 0, 0), Vector3.new(t, sz, sz) },
				{ Vector3.new(0, o, 0), Vector3.new(sz, t, sz) }, { Vector3.new(0, -o, 0), Vector3.new(sz, t, sz) },
				{ Vector3.new(0, 0, o), Vector3.new(sz, sz, t) }, { Vector3.new(0, 0, -o), Vector3.new(sz, sz, t) },
			}
			for i, d in ipairs(defs) do
				walls[i].Size = d[2]
				walls[i].CFrame = CFrame.new(pos + d[1])
			end
			if h then
				if last and h.Health < last then h.Health = last else last = h.Health end
			end
		end))

		local acc = 0
		m:Add(RunService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc < 0.3 then return end
			acc = 0
			local near, mobs = {}, {}
			local scanList = (EspModelScanner and EspModelScanner.List) or {}
			for _, e in ipairs(scanList) do
				if e.dist <= KhacState.Cfg.BarrierSize + 15 then
					near[e.model] = true
					mobs[#mobs + 1] = e
					if not touchSnap[e.model] then
						local sn = {}
						for _, part in ipairs(e.model:GetDescendants()) do
							if part:IsA("BasePart") then
								sn[part] = part.CanTouch
								part.CanTouch = false
							end
						end
						touchSnap[e.model] = sn
					end
				end
			end
			for model in pairs(touchSnap) do
				if not near[model] then restoreModel(model) end
			end
			local _, _, h = khacMe()
			pcall(KhacCombat.BlockDamageHook, h, mobs)
		end))
		m:Add(function()
			for model in pairs(touchSnap) do restoreModel(model) end
		end)
	end)

	local khacCharFlags = { "Speed", "FlyAir", "FlyDron", "FlyDown", "NoClip", "JumpingAir", "PlayerBarrier" }
	root:Add(LocalPlayer.CharacterAdded:Connect(function(char)
		KhacNoClip.snap = {}
		KhacState.Snap.fly_ps_FlyAir = nil
		KhacState.Snap.fly_ps_FlyDron = nil
		KhacState.Snap.fly_ps_FlyDown = nil
		char:WaitForChild("HumanoidRootPart", 10)
		char:WaitForChild("Humanoid", 10)
		task.wait(0.3)
		for _, f in ipairs(khacCharFlags) do
			if KhacState:Get(f) then
				KhacState:Set(f, false)
				KhacState:Set(f, true)
			end
		end
	end))
end

KhacTab.PageDef = {
	"Khác",
	{
		{ "t", "Player Barrier", "PlayerBarrier" },
		{ "s", "Barrier - Kích thước", "BarrierSize" },
		{ "t", "Fly Down", "FlyDown" },
		{ "s", "Fly Down - Độ sâu", "DownDepth" },
		{ "t", "Fly Dron", "FlyDron" },
		{ "s", "Fly Dron - Độ cao", "DroneHeight" },
		{ "t", "No Clip", "NoClip" },
		{ "t", "Fly Air", "FlyAir" },
		{ "s", "Fly Speed", "FlySpeed" },
		{ "t", "Speed", "Speed" },
		{ "s", "Speed - WalkSpeed", "WalkSpeed" },
		{ "t", "Jumping Air", "JumpingAir" },
		{ "t", "Night Vision", "NightVision" },
		{ "t", "Fix Lag", "FixLag" },
	},
}

local khacRootMaid = KhacMaid.new()
KhacTab:Init(khacRootMaid)

safeCall(Tabs.Khac, "Section", { Title = "Tiện Ích & Di Chuyển (Độc Lập)" })

for _, item in ipairs(KhacTab.PageDef[2]) do
	local kind = item[1]
	local label = item[2]
	local key = item[3]
	if kind == "t" then
		safeCall(Tabs.Khac, "Toggle", {
			Title = label,
			Default = KhacState:Get(key),
			Callback = function(state)
				KhacState:Set(key, state); refreshAllFloatingButtons()
			end
		})
	elseif kind == "s" then
		local rng = KhacState.Range[key]
		local minVal = rng and rng[1] or 1
		local maxVal = rng and rng[2] or 300
		local stepVal = rng and rng[3] or 1
		local defVal = KhacState.Cfg[key] or minVal
		safeCall(Tabs.Khac, "Slider", {
			Title = label,
			Value = { Min = minVal, Max = maxVal, Default = defVal },
			Step = stepVal,
			Callback = function(val)
				KhacState:SetCfg(key, tonumber(val) or defVal)
			end
		})
	end
end

-- =========================================================
-- ĐĂNG KÝ NÚT NỔI & TAB ON/OFF CHO CÁC CHỨC NĂNG CÒN LẠI
-- =========================================================
local floatDefinitions = {
    -- Main
    {
        id = "KillAura",
        label = "Kill Aura",
        defaultPos = UDim2.fromOffset(215, 20),
        getState = function() return getgenv().KillAuraActive == true end,
        setState = function(state) setKillAura(state == true) end
    },
    {
        id = "NpcGodMode",
        label = "Godmode NPC",
        defaultPos = UDim2.fromOffset(350, 20),
        getState = isNpcGodModeActive,
        setState = function(st) setNpcGodMode(st, true) end
    },
    {
        id = "AutoPlantSaplings",
        label = "Trồng Cây Non",
        defaultPos = UDim2.fromOffset(485, 20),
        getState = function() return getgenv().AutoPlantSaplings == true end,
        setState = function(state) getgenv().AutoPlantSaplings = (state == true); refreshAllFloatingButtons() end
    },
    {
        id = "AutoFuelCampfire",
        label = "Châm Lửa Trại",
        defaultPos = UDim2.fromOffset(215, 70),
        getState = function() return getgenv().AutoFuelCampfireOn == true end,
        setState = function(state) getgenv().AutoFuelCampfireOn = (state == true); refreshAllFloatingButtons() end
    },
    {
        id = "AutoWoodCompress",
        label = "Nén Vật Phẩm",
        defaultPos = UDim2.fromOffset(350, 70),
        getState = function() return getgenv().AutoWoodCompressOn == true end,
        setState = function(state) getgenv().AutoWoodCompressOn = (state == true); refreshAllFloatingButtons() end
    },
    {
        id = "AutoConsume",
        label = "Ăn Uống",
        defaultPos = UDim2.fromOffset(350, 270),
        getState = function() return AUTO_CONSUME_ENABLED end,
        setState = function(state) AUTO_CONSUME_ENABLED = (state == true); refreshAllFloatingButtons() end
    },
    {
        id = "AutoCollect",
        label = "Nhặt Đồ",
        defaultPos = UDim2.fromOffset(485, 270),
        getState = function() return AUTO_COLLECT_ENABLED end,
        setState = function(state) if state then startAutoCollect() else stopAutoCollect() end; refreshAllFloatingButtons() end
    },

    -- Auto Farm
    {
        id = "AutoDays",
        label = "Cày Ngày",
        defaultPos = UDim2.fromOffset(485, 120),
        getState = function() return autoDaysActive end,
        setState = function(state)
            setAutoDaysState(state == true)
        end
    },
    {
        id = "AutoCook",
        label = "Nướng Đồ",
        defaultPos = UDim2.fromOffset(485, 170),
        getState = function() return getgenv().AutoDaysAutoCookEnabled == true end,
        setState = function(state) getgenv().AutoDaysAutoCookEnabled = (state == true); refreshAllFloatingButtons() end
    },

    -- ESP Model
    {
        id = "EspMobFull",
        label = "ESP Quái",
        defaultPos = UDim2.fromOffset(80, 20),
        getState = function() return EspModelState:Get("EspMobFull") end,
        setState = function(state) EspModelState:Set("EspMobFull", state == true); refreshAllFloatingButtons() end
    },
    {
        id = "EspMobHighlight",
        label = "HL Quái",
        defaultPos = UDim2.fromOffset(80, 70),
        getState = function() return EspModelState:Get("EspMobHighlight") end,
        setState = function(state) EspModelState:Set("EspMobHighlight", state == true); refreshAllFloatingButtons() end
    },
    {
        id = "EspMobTracer",
        label = "Line Quái",
        defaultPos = UDim2.fromOffset(80, 120),
        getState = function() return EspModelState:Get("EspMobTracer") end,
        setState = function(state) EspModelState:Set("EspMobTracer", state == true); refreshAllFloatingButtons() end
    },
    {
        id = "EspItemRadar",
        label = "ESP Đồ",
        defaultPos = UDim2.fromOffset(80, 170),
        getState = function() return EspModelState:Get("EspItemRadar") end,
        setState = function(state) EspModelState:Set("EspItemRadar", state == true); refreshAllFloatingButtons() end
    },
    {
        id = "EspChestRadar",
        label = "ESP Rương",
        defaultPos = UDim2.fromOffset(80, 220),
        getState = function() return EspModelState:Get("EspChestRadar") end,
        setState = function(state) EspModelState:Set("EspChestRadar", state == true); refreshAllFloatingButtons() end
    },
    {
        id = "EspPlayerRadar",
        label = "ESP Người",
        defaultPos = UDim2.fromOffset(80, 270),
        getState = function() return EspModelState:Get("EspPlayerRadar") end,
        setState = function(state) EspModelState:Set("EspPlayerRadar", state == true); refreshAllFloatingButtons() end
    },

    -- Hitbox Model
    {
        id = "HitboxWolf",
        label = "Hitbox Sói",
        defaultPos = UDim2.fromOffset(215, 120),
        getState = function() return hitboxSettings.Wolf == true end,
        setState = function(state) hitboxSettings.Wolf = (state == true); refreshAllFloatingButtons() end
    },
    {
        id = "HitboxBunny",
        label = "Hitbox Thỏ",
        defaultPos = UDim2.fromOffset(350, 120),
        getState = function() return hitboxSettings.Bunny == true end,
        setState = function(state) hitboxSettings.Bunny = (state == true); refreshAllFloatingButtons() end
    },
    {
        id = "HitboxCultist",
        label = "Hitbox Giáo Đồ",
        defaultPos = UDim2.fromOffset(215, 170),
        getState = function() return hitboxSettings.Cultist == true end,
        setState = function(state) hitboxSettings.Cultist = (state == true); refreshAllFloatingButtons() end
    },
    {
        id = "HitboxBear",
        label = "Hitbox Gấu",
        defaultPos = UDim2.fromOffset(350, 170),
        getState = function() return hitboxSettings.Bear == true end,
        setState = function(state) hitboxSettings.Bear = (state == true); refreshAllFloatingButtons() end
    },
    {
        id = "HitboxPolarBear",
        label = "Hitbox Gấu Bắc Cực",
        defaultPos = UDim2.fromOffset(215, 220),
        getState = function() return hitboxSettings.PolarBear == true end,
        setState = function(state) hitboxSettings.PolarBear = (state == true); refreshAllFloatingButtons() end
    },
    {
        id = "HitboxArcticFox",
        label = "Hitbox Cáo Tuyết",
        defaultPos = UDim2.fromOffset(350, 220),
        getState = function() return hitboxSettings.ArcticFox == true end,
        setState = function(state) hitboxSettings.ArcticFox = (state == true); refreshAllFloatingButtons() end
    },
    {
        id = "HitboxMammoth",
        label = "Hitbox Ma Mút",
        defaultPos = UDim2.fromOffset(215, 270),
        getState = function() return hitboxSettings.Mammoth == true end,
        setState = function(state) hitboxSettings.Mammoth = (state == true); refreshAllFloatingButtons() end
    },
    {
        id = "HitboxAlien",
        label = "Hitbox Hành Tinh",
        defaultPos = UDim2.fromOffset(215, 320),
        getState = function() return hitboxSettings.Alien == true end,
        setState = function(state) hitboxSettings.Alien = (state == true); refreshAllFloatingButtons() end
    },
    {
        id = "HitboxAlienElite",
        label = "Hitbox Tinh Anh",
        defaultPos = UDim2.fromOffset(350, 320),
        getState = function() return hitboxSettings.AlienElite == true end,
        setState = function(state) hitboxSettings.AlienElite = (state == true); refreshAllFloatingButtons() end
    },
    {
        id = "HitboxShow",
        label = "Khung Hitbox",
        defaultPos = UDim2.fromOffset(485, 320),
        getState = function() return hitboxSettings.Show == true end,
        setState = function(state) hitboxSettings.Show = (state == true); refreshAllFloatingButtons() end
    },

    -- Kéo Vật Phẩm
    {
        id = "AutoOpenChest",
        label = "Mở Rương",
        defaultPos = UDim2.fromOffset(485, 220),
        getState = function() return autoOpenChests end,
        setState = function(state)
            setAutoOpenChestsState(state == true)
        end
    },

    -- Tab Khác
    {
        id = "PlayerBarrier",
        label = "Player Barrier",
        defaultPos = UDim2.fromOffset(620, 20),
        getState = function() return KhacState:Get("PlayerBarrier") end,
        setState = function(state) KhacState:Set("PlayerBarrier", state == true); refreshAllFloatingButtons() end
    },
    {
        id = "FlyDown",
        label = "Fly Down",
        defaultPos = UDim2.fromOffset(620, 70),
        getState = function() return KhacState:Get("FlyDown") end,
        setState = function(state) KhacState:Set("FlyDown", state == true); refreshAllFloatingButtons() end
    },
    {
        id = "FlyDron",
        label = "Fly Dron",
        defaultPos = UDim2.fromOffset(620, 120),
        getState = function() return KhacState:Get("FlyDron") end,
        setState = function(state) KhacState:Set("FlyDron", state == true); refreshAllFloatingButtons() end
    },
    {
        id = "NoClip",
        label = "No Clip",
        defaultPos = UDim2.fromOffset(620, 170),
        getState = function() return KhacState:Get("NoClip") end,
        setState = function(state) KhacState:Set("NoClip", state == true); refreshAllFloatingButtons() end
    },
    {
        id = "FlyAir",
        label = "Fly Air",
        defaultPos = UDim2.fromOffset(620, 220),
        getState = function() return KhacState:Get("FlyAir") end,
        setState = function(state) KhacState:Set("FlyAir", state == true); refreshAllFloatingButtons() end
    },
    {
        id = "Speed",
        label = "Speed",
        defaultPos = UDim2.fromOffset(620, 270),
        getState = function() return KhacState:Get("Speed") end,
        setState = function(state) KhacState:Set("Speed", state == true); refreshAllFloatingButtons() end
    },
    {
        id = "JumpingAir",
        label = "Jumping Air",
        defaultPos = UDim2.fromOffset(620, 320),
        getState = function() return KhacState:Get("JumpingAir") end,
        setState = function(state) KhacState:Set("JumpingAir", state == true); refreshAllFloatingButtons() end
    },
    {
        id = "NightVision",
        label = "Night Vision",
        defaultPos = UDim2.fromOffset(755, 20),
        getState = function() return KhacState:Get("NightVision") end,
        setState = function(state) KhacState:Set("NightVision", state == true); refreshAllFloatingButtons() end
    },
    {
        id = "FixLag",
        label = "Fix Lag",
        defaultPos = UDim2.fromOffset(755, 70),
        getState = function() return KhacState:Get("FixLag") end,
        setState = function(state) KhacState:Set("FixLag", state == true); refreshAllFloatingButtons() end
    },
}

safeCall(Tabs.OnOff, "Section", { Title = "Quản Lý Nút Nổi Kéo Thả Tự Do" })

safeCall(Tabs.OnOff, "Button", {
    Title = "Hiện Tất Cả Nút Nổi",
    Callback = function()
        for _, item in pairs(FloatingRegistry) do
            item.setFloatingVisible(true)
        end
    end
})

safeCall(Tabs.OnOff, "Button", {
    Title = "Ẩn Tất Cả Nút Nổi",
    Callback = function()
        for _, item in pairs(FloatingRegistry) do
            item.setFloatingVisible(false)
        end
    end
})

safeCall(Tabs.OnOff, "Button", {
    Title = "Đặt Lại Vị Trí Mặc Định Tất Cả Nút Nổi",
    Callback = function()
        for _, item in pairs(FloatingRegistry) do
            item.resetPos()
        end
    end
})

safeCall(Tabs.OnOff, "Section", { Title = "Bật / Tắt Nút Nổi Từng Chức Năng" })

for _, def in ipairs(floatDefinitions) do
    registerFloatingFeature(def)
    safeCall(Tabs.OnOff, "Toggle", {
        Title = "Nút Nổi: " .. def.label,
        Default = false,
        Callback = function(vis)
            local entry = FloatingRegistry[def.id]
            if entry then
                entry.setFloatingVisible(vis)
            end
        end
    })
end

-- =========================================================
-- TỰ ĐỘNG TẮT TẤT CẢ CHỨC NĂNG KHI ẤN THOÁT MENU (KHÔNG BÁO KHI THU NHỎ -)
-- =========================================================
local isShuttingDownMenu = false

local function turnOffAllFeaturesOnExit()
    if isShuttingDownMenu then return end
    isShuttingDownMenu = true

    setNpcGodMode(false, false)

    getgenv().AutoPlantSaplings = false
    getgenv().AutoFuelCampfireOn = false
    getgenv().AutoWoodCompressOn = false
    AUTO_CONSUME_ENABLED = false
    stopAutoCollect()
    autoOpenChests = false
    autoDaysActive = false
    getgenv().AutoDaysAutoCookEnabled = false
    getgenv().KillAuraActive = false
    hitboxSettings.Wolf = false
    hitboxSettings.Bunny = false
    hitboxSettings.Cultist = false
    hitboxSettings.Bear = false
    hitboxSettings.PolarBear = false
    hitboxSettings.ArcticFox = false
    hitboxSettings.Mammoth = false
    hitboxSettings.Alien = false
    hitboxSettings.AlienElite = false
    hitboxSettings.Show = false
    for flagName, _ in pairs(EspModelState.Flags) do
        if EspModelState.Flags[flagName] then
            EspModelState:Set(flagName, false)
        end
    end
    EspModelTab:Cleanup()
    espRootMaid:Clean()
    for flagName, _ in pairs(KhacState.Flags) do
        if KhacState.Flags[flagName] then
            KhacState:Set(flagName, false)
        end
    end
    khacRootMaid:Clean()

    if FloatingGui then
        pcall(function() FloatingGui:Destroy() end)
    end
end

local exitHooked = false
local function hookMenuExitSignal()
    if exitHooked then return end
    exitHooked = true

    pcall(function()
        if Window.OnDestroy then
            Window.OnDestroy:Connect(turnOffAllFeaturesOnExit)
        end
    end)

    pcall(function()
        if Window.Destroyed then
            Window.Destroyed:Connect(turnOffAllFeaturesOnExit)
        end
    end)

    pcall(function()
        if Window.Destroy and type(Window.Destroy) == "function" then
            local origDestroy = Window.Destroy
            Window.Destroy = function(self, ...)
                turnOffAllFeaturesOnExit()
                return origDestroy(self, ...)
            end
        end
    end)

    task.spawn(function()
        task.wait(0.35)
        for _, guiParent in ipairs({PlayerGui, CoreGui}) do
            pcall(function()
                for _, g in ipairs(guiParent:GetChildren()) do
                    local gName = g.Name:lower()
                    if gName:find("windui") or gName:find("hoangkim") or g:FindFirstChild("Window", true) then
                        g.Destroying:Connect(turnOffAllFeaturesOnExit)
                    end
                end
            end)
        end
    end)
end

hookMenuExitSignal()
