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
        Title = "Mở Hoàng Kim Moder",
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

local function makeRealTab(def)
    local ok, tab = pcall(function()
        return Window:Tab({ Title = def.title, Icon = def.icon })
    end)
    if ok and tab then
        return tab
    end
    local okFallback, fallbackTab = pcall(function()
        return Window:Tab({ Title = def.title })
    end)
    if okFallback and fallbackTab then
        return fallbackTab
    end
    return nil
end

local tabDefs = {
    { key = "Main", title = "Chính", icon = "star" },
    { key = "Teleport", title = "Dịch Chuyển", icon = "rocket" },
    { key = "Bring", title = "Kéo Vật Phẩm", icon = "package" },
    { key = "Hitbox", title = "Vùng Đánh", icon = "target" },
    { key = "AutoDays", title = "Tự Động Farm", icon = "sun" },
    { key = "KillAll", title = "Tiêu Diệt Quái", icon = "skull" },
    { key = "Misc", title = "Tiện Ích", icon = "gift" },
    { key = "OnOff", title = "ON/OFF", icon = "toggle-right" },
    { key = "Esp", title = "Định Vị", icon = "eye" },
    { key = "Credits", title = "Thông Tin", icon = "award" },
}

local Tabs = {}
for _, def in ipairs(tabDefs) do
    Tabs[def.key] = makeRealTab(def)
end

local activeSectionByTab = {}

local function callElementMethod(target, method, opts)
    if not target then return nil end
    local fn = target[method]
    if type(fn) ~= "function" then return nil end

    local ok, res = pcall(function()
        return fn(target, opts)
    end)
    if ok and res ~= nil then
        return res
    end

    if method == "Section" and type(opts) == "table" and opts.Title then
        local ok2, res2 = pcall(function()
            return fn(target, opts.Title)
        end)
        if ok2 then return res2 end
    end

    return ok and res or nil
end

local function safeCall(tabObj, method, opts)
    if not tabObj then return nil end

    if method == "Section" then
        local sec = callElementMethod(tabObj, "Section", opts)
        if sec and type(sec) == "table" and (sec.Toggle or sec.Button or sec.Slider or sec.Dropdown or sec.Paragraph) then
            activeSectionByTab[tabObj] = sec
        else
            activeSectionByTab[tabObj] = nil
        end
        return sec
    end

    local currentSec = activeSectionByTab[tabObj]
    if currentSec and type(currentSec[method]) == "function" then
        local res = callElementMethod(currentSec, method, opts)
        if res ~= nil then return res end
    end

    return callElementMethod(tabObj, method, opts)
end


task.spawn(function()
    task.wait(0.5)
    for _, def in ipairs(tabDefs) do
        if not Tabs[def.key] then
            local created = makeRealTab(def)
            if created then
                Tabs[def.key] = created
            end
        end
    end
end)

local traderPos = Vector3.new(-37.08, 6.98, -16.33)

local function clampNum(v, a, b)
    return math.max(a, math.min(b, v))
end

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
-- MODULE: AUTO CATCH FISH (TỰ ĐỘNG BẮT CÁ)
-- =========================================================
local instantCatchToggle = false
local instantCatchRadius = 50
local autoCatchFishName = "Fish"

local function getConfirmCatchRemote()
    local remotes = ReplicatedStorage:FindFirstChild("RemoteEvents")
    return remotes and remotes:FindFirstChild("ConfirmCatchItem")
end

local function autoCatchFishLoop()
    while instantCatchToggle do
        local character = LocalPlayer.Character
        local hrp = character and character:FindFirstChild("HumanoidRootPart")
        local itemsFolder = Workspace:FindFirstChild("Items")
        local confirmCatchEvent = getConfirmCatchRemote()

        if hrp and itemsFolder and confirmCatchEvent then
            for _, fish in ipairs(itemsFolder:GetChildren()) do
                if fish.Name == autoCatchFishName then
                    local part = fish:IsA("BasePart") and fish or fish:FindFirstChildWhichIsA("BasePart")
                    if part and (part.Position - hrp.Position).Magnitude <= instantCatchRadius then
                        pcall(function()
                            confirmCatchEvent:FireServer(fish)
                        end)
                    end
                end
            end
        end

        task.wait(0.3)
    end
end

local function setAutoCatchFishState(state)
    local targetState = (state == true)
    if instantCatchToggle == targetState then
        refreshAllFloatingButtons()
        return
    end
    instantCatchToggle = targetState
    if instantCatchToggle then
        task.spawn(autoCatchFishLoop)
    end
    refreshAllFloatingButtons()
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

-- =========================================================
-- TAB CHÍNH (GODMODE NPC TRÊN FARM CÂY)
-- =========================================================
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
safeCall(Tabs.Bring, "Toggle", {
    Title = "Tự Động Mở Rương",
    Default = false,
    Callback = function(state)
        autoOpenChests = state
        refreshAllFloatingButtons()
        if state then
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
            end)
        end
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

safeCall(Tabs.Hitbox, "Toggle", {Title = "Mở Rộng Hitbox Sói", Default = false, Callback = function(val) hitboxSettings.Wolf = val end})
safeCall(Tabs.Hitbox, "Toggle", {Title = "Mở Rộng Hitbox Thỏ", Default = false, Callback = function(val) hitboxSettings.Bunny = val end})
safeCall(Tabs.Hitbox, "Toggle", {Title = "Mở Rộng Hitbox Giáo Đồ", Default = false, Callback = function(val) hitboxSettings.Cultist = val end})
safeCall(Tabs.Hitbox, "Toggle", {Title = "Mở Rộng Hitbox Gấu", Default = false, Callback = function(val) hitboxSettings.Bear = val end})
safeCall(Tabs.Hitbox, "Toggle", {Title = "Mở Rộng Hitbox Gấu Bắc Cực", Default = false, Callback = function(val) hitboxSettings.PolarBear = val end})
safeCall(Tabs.Hitbox, "Toggle", {Title = "Mở Rộng Hitbox Cáo Tuyết", Default = false, Callback = function(val) hitboxSettings.ArcticFox = val end})
safeCall(Tabs.Hitbox, "Toggle", {Title = "Mở Rộng Hitbox Voi Ma Mút", Default = false, Callback = function(val) hitboxSettings.Mammoth = val end})
safeCall(Tabs.Hitbox, "Toggle", {Title = "Mở Rộng Hitbox Người Ngoài Hành Tinh", Default = false, Callback = function(val) hitboxSettings.Alien = val end})
safeCall(Tabs.Hitbox, "Toggle", {Title = "Mở Rộng Hitbox Tinh Anh Ngoài Hành Tinh", Default = false, Callback = function(val) hitboxSettings.AlienElite = val end})
safeCall(Tabs.Hitbox, "Slider", {Title = "Kích Thước Hitbox", Value = {Min = 2, Max = 50, Default = 10}, Step = 1, Callback = function(val) hitboxSettings.Size = tonumber(val) or 10 end})
safeCall(Tabs.Hitbox, "Toggle", {Title = "Hiển Thị Khung Hitbox", Default = false, Callback = function(val) hitboxSettings.Show = val end})

-- =========================================================
-- TAB TỰ ĐỘNG FARM NGÀY
-- =========================================================
safeCall(Tabs.AutoDays, "Section", { Title = "Tự Động Cày Ngày" })

local autoDaysActive = false

safeCall(Tabs.AutoDays, "Toggle", {
    Title = "Kích Hoạt Tự Động Cày Ngày",
    Default = false,
    Callback = function(state)
        autoDaysActive = state
        refreshAllFloatingButtons()
        if state then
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
                if not autoDaysActive then return end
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
            end)
        else
            local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                pcall(function() hrp.CFrame = CFrame.new(traderPos) end)
            end
        end
    end
})

safeCall(Tabs.AutoDays, "Section", { Title = "Tự Động Nướng Thức Ăn" })

local campfireDropPos = Vector3.new(0, 19, 0)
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

safeCall(Tabs.AutoDays, "Section", { Title = "Tự Động Bắt Cá (Auto Catch Fish)" })

safeCall(Tabs.AutoDays, "Toggle", {
    Title = "Bật Tự Động Bắt Cá",
    Default = false,
    Callback = function(state)
        setAutoCatchFishState(state)
    end
})

safeCall(Tabs.AutoDays, "Slider", {
    Title = "Phạm Vi Bắt Cá",
    Value = { Min = 10, Max = 200, Default = instantCatchRadius },
    Step = 5,
    Callback = function(val)
        instantCatchRadius = clampNum(tonumber(val) or instantCatchRadius, 10, 200)
    end
})

-- =========================================================
-- MODULE ALL MOD IM (ĐẶT Ở TAB TIÊU DIỆT QUÁI - DƯỚI PHẠM VI KILL AURA)
-- =========================================================
local modImEnabled = false
local modImRange = 150
local MOD_IM_MIN_RANGE = 10
local MOD_IM_MAX_RANGE = 500
local modImCandidates = {}
local modImTargets = {}
local modImRecords = {}
local modImScanAcc = 0
local modImStepAcc = 1
local modImHeartbeatConn = nil

local function modImGetHRP()
    local char = LocalPlayer.Character
    if not char then return nil end
    return char:FindFirstChild("HumanoidRootPart")
end

local function modImCheckHumanoid(hum)
    if not hum or not hum.Parent then return nil end
    local okHealth, hp = pcall(function() return hum.Health end)
    if not okHealth or type(hp) ~= "number" or hp <= 0 then return nil end

    local model = hum.Parent
    if not model or not model:IsA("Model") then return nil end
    if model == LocalPlayer.Character or Players:GetPlayerFromCharacter(model) then return nil end

    local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
    if not root or not root:IsA("BasePart") then return nil end

    return model, root
end

local function modImRefreshTargets()
    local hrp = modImGetHRP()
    if not hrp then
        table.clear(modImTargets)
        return
    end

    local range = clampNum(tonumber(modImRange) or modImRange, MOD_IM_MIN_RANGE, MOD_IM_MAX_RANGE) + 25
    local pos = hrp.Position
    local list = {}

    for hum in pairs(modImCandidates) do
        local model, root = modImCheckHumanoid(hum)
        if model and root then
            local dist = (root.Position - pos).Magnitude
            if dist <= range then
                list[#list + 1] = {
                    model = model,
                    hum = hum,
                    root = root,
                    dist = dist,
                    score = dist + math.abs(root.Position.Y - pos.Y) * 0.25,
                }
            end
        elseif not hum.Parent then
            modImCandidates[hum] = nil
        end
    end

    table.sort(list, function(a, b) return a.score < b.score end)
    modImTargets = list
end

local function modImApply(entry)
    local model, hum = entry.model, entry.hum
    local rec = {
        pivot = model:GetPivot(),
        hum = hum,
        ws = hum.WalkSpeed,
        jp = hum.JumpPower,
        jh = hum.JumpHeight,
        ar = hum.AutoRotate,
        anch = {},
        touch = {},
    }

    for _, part in ipairs(model:GetDescendants()) do
        if part:IsA("BasePart") then
            rec.anch[part] = part.Anchored
            rec.touch[part] = part.CanTouch
            part.Anchored = true
            part.CanTouch = false
        end
    end

    modImRecords[model] = rec
    return rec
end

local function modImHold(entry, rec)
    local hum = entry.hum
    if hum and hum.Parent then
        hum.WalkSpeed = 0
        hum.JumpPower = 0
        hum.JumpHeight = 0
        hum.AutoRotate = false
    end
    if entry.root and entry.root.Parent and entry.root.Anchored == false then
        entry.root.Anchored = true
    end
end

local function modImRestoreModel(model)
    local rec = modImRecords[model]
    if not rec then return end
    modImRecords[model] = nil

    if rec.pivot and model and model.Parent and rec.hum and rec.hum.Parent and rec.hum.Health > 0 then
        pcall(function() model:PivotTo(rec.pivot) end)
    end

    for part, anchVal in pairs(rec.anch) do
        if part and part.Parent then
            pcall(function()
                part.Anchored = anchVal
                part.CanTouch = rec.touch[part]
            end)
        end
    end

    local hum = rec.hum
    if hum and hum.Parent then
        pcall(function()
            hum.WalkSpeed = rec.ws
            hum.JumpPower = rec.jp
            hum.JumpHeight = rec.jh
            hum.AutoRotate = rec.ar
        end)
    end
end

local function modImRestoreAll()
    for model in pairs(modImRecords) do
        modImRestoreModel(model)
    end
end

local function modImStep()
    local range = clampNum(tonumber(modImRange) or modImRange, MOD_IM_MIN_RANGE, MOD_IM_MAX_RANGE)
    local seen = {}

    for _, entry in ipairs(modImTargets) do
        local rec = modImRecords[entry.model]
        if entry.dist <= range or (rec and entry.dist <= range + 20) then
            seen[entry.model] = true
            if not rec then
                rec = modImApply(entry)
            end
            modImHold(entry, rec)
        end
    end

    for model in pairs(modImRecords) do
        if not seen[model] then
            modImRestoreModel(model)
        end
    end
end

local function stopModIm()
    if modImHeartbeatConn then
        modImHeartbeatConn:Disconnect()
        modImHeartbeatConn = nil
    end
    modImRestoreAll()
end

local function startModIm()
    stopModIm()
    if not modImEnabled then return end
    modImScanAcc = 0.1
    modImStepAcc = 0.2
    modImHeartbeatConn = RunService.Heartbeat:Connect(function(dt)
        if not modImEnabled then return end
        modImScanAcc += dt
        if modImScanAcc >= 0.1 then
            modImScanAcc = 0
            modImRefreshTargets()
        end
        modImStepAcc += dt
        if modImStepAcc >= 0.2 then
            modImStepAcc = 0
            modImStep()
        end
    end)
end

for _, desc in ipairs(Workspace:GetDescendants()) do
    if desc:IsA("Humanoid") then
        modImCandidates[desc] = true
    end
end

Workspace.DescendantAdded:Connect(function(desc)
    if desc:IsA("Humanoid") then
        modImCandidates[desc] = true
    end
end)

Workspace.DescendantRemoving:Connect(function(desc)
    modImCandidates[desc] = nil
    if desc:IsA("Model") and modImRecords[desc] then
        modImRecords[desc] = nil
    end
end)

local function setModImState(state)
    modImEnabled = (state == true)
    if modImEnabled then
        startModIm()
    else
        stopModIm()
    end
    refreshAllFloatingButtons()
end

-- =========================================================
-- TAB TIÊU DIỆT QUÁI (KILL ALL + ALL MOD IM DƯỚI PHẠM VI KILL AURA)
-- =========================================================
safeCall(Tabs.KillAll, "Section", { Title = "Tự Động Đánh Quanh Người" })

getgenv().KillAuraActive = false
getgenv().KillAuraRadius = 100

local toolsDamageIDs = {
    ["Old Axe"] = "1_8982038982",
    ["Good Axe"] = "112_8982038982",
    ["Strong Axe"] = "116_8982038982",
    ["Chainsaw"] = "647_8992824875",
    ["Spear"] = "196_8999010016"
}

local function getAnyToolWithDamageID()
    local inventory = LocalPlayer:FindFirstChild("Inventory")
    if not inventory then return nil, nil end
    for toolName, damageID in pairs(toolsDamageIDs) do
        local tool = inventory:FindFirstChild(toolName)
        if tool then
            return tool, damageID
        end
    end
    return nil, nil
end

local function equipTool(tool)
    pcall(function()
        local remotes = ReplicatedStorage:FindFirstChild("RemoteEvents")
        local equipRem = remotes and remotes:FindFirstChild("EquipItemHandle")
        if tool and equipRem then
            equipRem:FireServer("FireAllClients", tool)
        end
    end)
end

safeCall(Tabs.KillAll, "Toggle", {
    Title = "Tự Động Đánh Quanh Người (Kill Aura)",
    Default = false,
    Callback = function(state)
        getgenv().KillAuraActive = state
        refreshAllFloatingButtons()
    end
})

safeCall(Tabs.KillAll, "Slider", {
    Title = "Phạm Vi Kill Aura",
    Step = 1,
    Value = {Min = 10, Max = 150, Default = 100},
    Callback = function(val)
        getgenv().KillAuraRadius = tonumber(val) or 100
    end
})

safeCall(Tabs.KillAll, "Section", { Title = "All Mod IM (Giữ Mục Tiêu)" })

safeCall(Tabs.KillAll, "Toggle", {
    Title = "Bật All Mod IM",
    Default = false,
    Callback = setModImState
})

safeCall(Tabs.KillAll, "Slider", {
    Title = "Phạm Vi All Mod IM (MOD_RANGE)",
    Value = {Min = MOD_IM_MIN_RANGE, Max = MOD_IM_MAX_RANGE, Default = 150},
    Step = 5,
    Callback = function(val)
        modImRange = clampNum(tonumber(val) or 150, MOD_IM_MIN_RANGE, MOD_IM_MAX_RANGE)
    end
})

task.spawn(function()
    while true do
        if getgenv().KillAuraActive then
            pcall(function()
                local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                local charsFolder = Workspace:FindFirstChild("Characters")
                local remotes = ReplicatedStorage:FindFirstChild("RemoteEvents")
                local dmgRemote = remotes and remotes:FindFirstChild("ToolDamageObject")
                if hrp and charsFolder and dmgRemote then
                    local tool, damageID = getAnyToolWithDamageID()
                    if tool and damageID then
                        equipTool(tool)
                        for _, mob in ipairs(charsFolder:GetChildren()) do
                            if mob:IsA("Model") then
                                local part = mob:FindFirstChildWhichIsA("BasePart")
                                if part and (part.Position - hrp.Position).Magnitude <= tonumber(getgenv().KillAuraRadius) then
                                    dmgRemote:InvokeServer(mob, tool, damageID, CFrame.new(part.Position))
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

-- =========================================================
-- MODULE SPEED MODULE, FLY AIR, FLY DOWN
-- =========================================================
local speedModEnabled = false
local speedModWalkSpeed = 32
local SPEED_MOD_MIN = 1
local SPEED_MOD_MAX = 300
local speedModSavedWS = nil
local speedModLastState = nil

local function speedModApply()
    local target = clampNum(tonumber(speedModWalkSpeed) or speedModWalkSpeed, SPEED_MOD_MIN, SPEED_MOD_MAX)
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")

    if speedModEnabled then
        if speedModLastState ~= true then
            if hum and speedModSavedWS == nil then
                speedModSavedWS = hum.WalkSpeed
            end
            speedModLastState = true
        end
        if hum and hum.Health > 0 then
            if speedModSavedWS == nil then
                speedModSavedWS = hum.WalkSpeed
            end
            if hum.WalkSpeed ~= target then
                hum.WalkSpeed = target
            end
        end
    else
        if speedModLastState == true and hum and speedModSavedWS ~= nil then
            pcall(function() hum.WalkSpeed = speedModSavedWS end)
        end
        speedModSavedWS = nil
        speedModLastState = false
    end
end

local flyAirEnabled = false
local flyAirSpeed = 50
local FLY_AIR_MIN_SPEED = 5
local FLY_AIR_MAX_SPEED = 300
local flyAirKeyUp, flyAirKeyDown = false, false
local flyAirBtnUp, flyAirBtnDown = false, false
local flyAirSavedPlatformStand = nil
local flyAirBV = nil
local flyAirBG = nil
local flyAirConn = nil
local flyAirMobileGui = nil

local function flyAirMe()
    local char = LocalPlayer.Character
    if not char then return nil, nil, nil end
    return char, char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
end

local function flyAirCleanupPhysics()
    if flyAirBV then flyAirBV:Destroy(); flyAirBV = nil end
    if flyAirBG then flyAirBG:Destroy(); flyAirBG = nil end
end

local function flyAirRestoreChar(hum)
    if hum and flyAirSavedPlatformStand ~= nil then
        pcall(function() hum.PlatformStand = flyAirSavedPlatformStand end)
    end
    flyAirSavedPlatformStand = nil
end

local function createFlyAirMobileGui()
    if flyAirMobileGui then flyAirMobileGui:Destroy(); flyAirMobileGui = nil end
    local gui = Instance.new("ScreenGui")
    gui.Name = "HKM_FlyAirMobileGui"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 120
    gui.Enabled = false
    gui.Parent = PlayerGui

    local holder = Instance.new("Frame")
    holder.Size = UDim2.fromOffset(60, 124)
    holder.AnchorPoint = Vector2.new(1, 0.5)
    holder.Position = UDim2.new(1, -20, 0.5, 0)
    holder.BackgroundTransparency = 1
    holder.Parent = gui

    local function makeBtn(txt, yPos, setter)
        local b = Instance.new("TextButton")
        b.Text = txt
        b.Font = Enum.Font.GothamBold
        b.TextSize = 24
        b.TextColor3 = Color3.fromRGB(235, 235, 240)
        b.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
        b.BackgroundTransparency = 0.2
        b.Size = UDim2.fromOffset(60, 58)
        b.Position = UDim2.fromOffset(0, yPos)
        b.Parent = holder
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
        local st = Instance.new("UIStroke", b)
        st.Thickness = 1.4
        st.Color = Color3.fromRGB(0, 0, 0)
        b.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                setter(true)
            end
        end)
        b.InputEnded:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                setter(false)
            end
        end)
    end

    makeBtn("▲", 0, function(st) flyAirBtnUp = st end)
    makeBtn("▼", 66, function(st) flyAirBtnDown = st end)
    flyAirMobileGui = gui
end

local function flyAirAttach(char)
    flyAirCleanupPhysics()
    local _, hrp, hum = flyAirMe()
    if not char or not hrp or not hum or hum.Health <= 0 then return false end
    if flyAirSavedPlatformStand == nil then
        flyAirSavedPlatformStand = hum.PlatformStand
    end
    hum.PlatformStand = true

    local bv = Instance.new("BodyVelocity")
    bv.MaxForce = Vector3.one * 1e9
    bv.Velocity = Vector3.zero
    bv.Parent = hrp

    local bg = Instance.new("BodyGyro")
    bg.MaxTorque = Vector3.one * 1e9
    bg.P = 20000
    bg.D = 1000
    bg.CFrame = hrp.CFrame
    bg.Parent = hrp

    flyAirBV = bv
    flyAirBG = bg
    return true
end

local function stopFlyAir()
    if flyAirConn then flyAirConn:Disconnect(); flyAirConn = nil end
    flyAirCleanupPhysics()
    local _, _, hum = flyAirMe()
    flyAirRestoreChar(hum)
    flyAirBtnUp = false
    flyAirBtnDown = false
    if flyAirMobileGui then flyAirMobileGui.Enabled = false end
end

local function startFlyAir()
    stopFlyAir()
    if not flyAirEnabled then return end
    if LocalPlayer.Character then flyAirAttach(LocalPlayer.Character) end
    if flyAirMobileGui then flyAirMobileGui.Enabled = true end

    flyAirConn = RunService.Heartbeat:Connect(function()
        if not flyAirEnabled then return end
        local char, r, h = flyAirMe()
        local c = Workspace.CurrentCamera
        if not char or not r or not h or not c or h.Health <= 0 then
            flyAirCleanupPhysics()
            return
        end
        if not flyAirBV or flyAirBV.Parent ~= r or not flyAirBG or flyAirBG.Parent ~= r then
            flyAirAttach(char)
        end
        if flyAirSavedPlatformStand == nil then flyAirSavedPlatformStand = h.PlatformStand end
        if not h.PlatformStand then h.PlatformStand = true end

        local look = c.CFrame.LookVector
        if flyAirBG then
            flyAirBG.CFrame = CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0)
        end

        local sp = clampNum(tonumber(flyAirSpeed) or flyAirSpeed, FLY_AIR_MIN_SPEED, FLY_AIR_MAX_SPEED)
        local vert = 0
        if flyAirKeyUp or flyAirBtnUp then vert += 1 end
        if flyAirKeyDown or flyAirBtnDown then vert -= 1 end
        local dir = h.MoveDirection
        if flyAirBV then
            flyAirBV.Velocity = Vector3.new(dir.X * sp, vert * sp, dir.Z * sp)
        end
    end)
end

local function setFlyAirState(state)
    flyAirEnabled = (state == true)
    if flyAirEnabled then startFlyAir() else stopFlyAir() end
    refreshAllFloatingButtons()
end

createFlyAirMobileGui()

local flyDownEnabled = false
local flyDownSpeed = 50
local FLY_DOWN_MIN_SPEED = 5
local FLY_DOWN_MAX_SPEED = 300
local flyDownDepth = 8
local FLY_DOWN_MIN_DEPTH = 2
local FLY_DOWN_MAX_DEPTH = 100
local flyDownSavedPlatformStand = nil
local flyDownSavedCollide = {}
local flyDownBV = nil
local flyDownBG = nil
local flyDownHoldY = nil
local flyDownConn = nil
local flyDownSteppedConn = nil
local flyDownMobileGui = nil

local function flyDownMe()
    local char = LocalPlayer.Character
    if not char then return nil, nil, nil end
    return char, char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
end

local function flyDownGroundY(hrp)
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    if LocalPlayer.Character then
        rp.FilterDescendantsInstances = { LocalPlayer.Character }
    end
    local res = Workspace:Raycast(hrp.Position, Vector3.new(0, -1000, 0), rp)
    return res and res.Position.Y or nil
end

local function flyDownSetNoClip(enabled)
    if flyDownSteppedConn then flyDownSteppedConn:Disconnect(); flyDownSteppedConn = nil end
    if enabled then
        flyDownSteppedConn = RunService.Stepped:Connect(function()
            local char = LocalPlayer.Character
            if not char then return end
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") then
                    if flyDownSavedCollide[part] == nil then
                        flyDownSavedCollide[part] = part.CanCollide
                    end
                    if part.CanCollide then
                        part.CanCollide = false
                    end
                end
            end
        end)
    else
        for part, orig in pairs(flyDownSavedCollide) do
            if part and part.Parent then
                pcall(function() part.CanCollide = orig end)
            end
        end
        table.clear(flyDownSavedCollide)
    end
end

local function flyDownCleanupPhysics()
    if flyDownBV then flyDownBV:Destroy(); flyDownBV = nil end
    if flyDownBG then flyDownBG:Destroy(); flyDownBG = nil end
end

local function flyDownRestoreChar(hum)
    if hum and flyDownSavedPlatformStand ~= nil then
        pcall(function() hum.PlatformStand = flyDownSavedPlatformStand end)
    end
    flyDownSavedPlatformStand = nil
end

local function createFlyDownMobileGui()
    if flyDownMobileGui then flyDownMobileGui:Destroy(); flyDownMobileGui = nil end
    local gui = Instance.new("ScreenGui")
    gui.Name = "HKM_FlyDownMobileGui"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 121
    gui.Enabled = false
    gui.Parent = PlayerGui

    local holder = Instance.new("Frame")
    holder.Size = UDim2.fromOffset(60, 124)
    holder.AnchorPoint = Vector2.new(1, 0.5)
    holder.Position = UDim2.new(1, -90, 0.5, 0)
    holder.BackgroundTransparency = 1
    holder.Parent = gui

    local function makeBtn(txt, yPos, setter)
        local b = Instance.new("TextButton")
        b.Text = txt
        b.Font = Enum.Font.GothamBold
        b.TextSize = 24
        b.TextColor3 = Color3.fromRGB(235, 235, 240)
        b.BackgroundColor3 = Color3.fromRGB(45, 40, 55)
        b.BackgroundTransparency = 0.2
        b.Size = UDim2.fromOffset(60, 58)
        b.Position = UDim2.fromOffset(0, yPos)
        b.Parent = holder
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
        local st = Instance.new("UIStroke", b)
        st.Thickness = 1.4
        st.Color = Color3.fromRGB(0, 0, 0)
        b.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                setter(true)
            end
        end)
        b.InputEnded:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                setter(false)
            end
        end)
    end

    makeBtn("▲", 0, function(st) flyAirBtnUp = st end)
    makeBtn("▼", 66, function(st) flyAirBtnDown = st end)
    flyDownMobileGui = gui
end

local function flyDownAttach(char, resetHoldY)
    flyDownCleanupPhysics()
    local _, hrp, hum = flyDownMe()
    if not char or not hrp or not hum or hum.Health <= 0 then return false end
    if flyDownSavedPlatformStand == nil then
        flyDownSavedPlatformStand = hum.PlatformStand
    end
    hum.PlatformStand = true
    flyDownSetNoClip(true)

    local depth = clampNum(tonumber(flyDownDepth) or flyDownDepth, FLY_DOWN_MIN_DEPTH, FLY_DOWN_MAX_DEPTH)
    if resetHoldY or flyDownHoldY == nil then
        flyDownHoldY = (flyDownGroundY(hrp) or hrp.Position.Y) - depth
    end

    local bv = Instance.new("BodyVelocity")
    bv.MaxForce = Vector3.one * 1e9
    bv.Velocity = Vector3.zero
    bv.Parent = hrp

    local bg = Instance.new("BodyGyro")
    bg.MaxTorque = Vector3.one * 1e9
    bg.P = 20000
    bg.D = 1000
    bg.CFrame = hrp.CFrame
    bg.Parent = hrp

    flyDownBV = bv
    flyDownBG = bg
    return true
end

local function stopFlyDown()
    if flyDownConn then flyDownConn:Disconnect(); flyDownConn = nil end
    flyDownCleanupPhysics()
    flyDownSetNoClip(false)
    local _, _, hum = flyDownMe()
    flyDownRestoreChar(hum)
    flyDownHoldY = nil
    if flyDownMobileGui then flyDownMobileGui.Enabled = false end
end

local function startFlyDown()
    stopFlyDown()
    if not flyDownEnabled then return end
    if LocalPlayer.Character then flyDownAttach(LocalPlayer.Character, true) end
    if flyDownMobileGui then flyDownMobileGui.Enabled = true end

    flyDownConn = RunService.Heartbeat:Connect(function(dt)
        if not flyDownEnabled then return end
        local char, r, h = flyDownMe()
        local c = Workspace.CurrentCamera
        if not char or not r or not h or not c or h.Health <= 0 then
            flyDownCleanupPhysics()
            return
        end
        if not flyDownBV or flyDownBV.Parent ~= r or not flyDownBG or flyDownBG.Parent ~= r then
            flyDownAttach(char, flyDownHoldY == nil)
        end
        if flyDownSavedPlatformStand == nil then flyDownSavedPlatformStand = h.PlatformStand end
        if not h.PlatformStand then h.PlatformStand = true end

        local look = c.CFrame.LookVector
        if flyDownBG then
            flyDownBG.CFrame = CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0) * CFrame.Angles(math.pi / 2, 0, 0)
        end

        local sp = clampNum(tonumber(flyDownSpeed) or flyDownSpeed, FLY_DOWN_MIN_SPEED, FLY_DOWN_MAX_SPEED)
        local vert = 0
        if flyAirKeyUp or flyAirBtnUp then vert += 1 end
        if flyAirKeyDown or flyAirBtnDown then vert -= 1 end
        local dir = h.MoveDirection

        if flyDownHoldY == nil then
            local depth = clampNum(tonumber(flyDownDepth) or flyDownDepth, FLY_DOWN_MIN_DEPTH, FLY_DOWN_MAX_DEPTH)
            flyDownHoldY = (flyDownGroundY(r) or r.Position.Y) - depth
        end

        flyDownHoldY += vert * math.min(sp, 40) * dt
        local vy = clampNum((flyDownHoldY - r.Position.Y) * 5, -sp, sp)
        if flyDownBV then
            flyDownBV.Velocity = Vector3.new(dir.X * sp, vy, dir.Z * sp)
        end
    end)
end

local function setFlyDownState(state)
    flyDownEnabled = (state == true)
    if flyDownEnabled then startFlyDown() else stopFlyDown() end
    refreshAllFloatingButtons()
end

createFlyDownMobileGui()

RunService.Heartbeat:Connect(speedModApply)

LocalPlayer.CharacterAdded:Connect(function(char)
    speedModSavedWS = nil
    flyAirSavedPlatformStand = nil
    flyAirCleanupPhysics()
    flyDownSavedPlatformStand = nil
    table.clear(flyDownSavedCollide)
    flyDownHoldY = nil
    flyDownCleanupPhysics()

    if godActive then
        hookHum(char)
    end

    local hum = char:WaitForChild("Humanoid", 10)
    char:WaitForChild("HumanoidRootPart", 10)
    task.wait(0.2)

    if speedModEnabled and hum and hum.Health > 0 then
        speedModSavedWS = hum.WalkSpeed
        hum.WalkSpeed = clampNum(tonumber(speedModWalkSpeed) or speedModWalkSpeed, SPEED_MOD_MIN, SPEED_MOD_MAX)
    end
    if flyAirEnabled then
        flyAirAttach(char)
        if flyAirMobileGui then flyAirMobileGui.Enabled = true end
    end
    if flyDownEnabled then
        flyDownAttach(char, true)
        if flyDownMobileGui then flyDownMobileGui.Enabled = true end
    end
end)

UIS.InputBegan:Connect(function(inp, gp)
    if gp then return end
    if inp.KeyCode == Enum.KeyCode.E then
        flyAirKeyUp = true
    elseif inp.KeyCode == Enum.KeyCode.Q then
        flyAirKeyDown = true
    end
end)

UIS.InputEnded:Connect(function(inp)
    if inp.KeyCode == Enum.KeyCode.E then
        flyAirKeyUp = false
    elseif inp.KeyCode == Enum.KeyCode.Q then
        flyAirKeyDown = false
    end
end)

local function setSpeedModState(state)
    speedModEnabled = (state == true)
    speedModApply()
    refreshAllFloatingButtons()
end

-- =========================================================
-- TAB TIỆN ÍCH (SPEED MODULE TRÊN ĐẦU + CÁC CHỨC NĂNG CÒN LẠI)
-- =========================================================
safeCall(Tabs.Misc, "Section", { Title = "Speed Module (Khoá WalkSpeed)" })

safeCall(Tabs.Misc, "Toggle", {
    Title = "Bật Speed Module",
    Default = false,
    Callback = setSpeedModState
})

safeCall(Tabs.Misc, "Slider", {
    Title = "Tốc Độ Speed Module (WALK_SPEED)",
    Value = {Min = SPEED_MOD_MIN, Max = SPEED_MOD_MAX, Default = 32},
    Step = 1,
    Callback = function(val)
        speedModWalkSpeed = clampNum(tonumber(val) or 32, SPEED_MOD_MIN, SPEED_MOD_MAX)
        if speedModEnabled then
            speedModApply()
        end
    end
})

safeCall(Tabs.Misc, "Section", { Title = "Chỉ Số & Hiển Thị" })

getgenv().jpEnabled = false
getgenv().jpValue = 60

local function setJumpPowerState(v)
    getgenv().jpEnabled = (v == true)
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid")
    if hum then
        hum.JumpPower = getgenv().jpEnabled and getgenv().jpValue or 50
    end
    refreshAllFloatingButtons()
end

safeCall(Tabs.Misc, "Toggle", {
    Title = "Tăng Lực Nhảy",
    Default = false,
    Callback = setJumpPowerState
})

safeCall(Tabs.Misc, "Slider", {
    Title = "Sức Nhảy",
    Value = {Min = 50, Max = 300, Default = 60},
    Step = 1,
    Callback = function(val)
        getgenv().jpValue = tonumber(val) or 60
        if getgenv().jpEnabled then
            local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid")
            if hum then
                hum.JumpPower = getgenv().jpValue
            end
        end
    end
})

local fullbrightActive = false

local function setFullbrightState(state)
    fullbrightActive = (state == true)
    refreshAllFloatingButtons()
    if fullbrightActive then
        task.spawn(function()
            local Lighting = game:GetService("Lighting")
            while fullbrightActive do
                pcall(function()
                    Lighting.Ambient = Color3.new(1, 1, 1)
                    Lighting.Brightness = 10
                    Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
                    Lighting.ClockTime = 12
                end)
                task.wait(10)
            end
        end)
    end
end

safeCall(Tabs.Misc, "Toggle", {
    Title = "Sáng Toàn Bản Đồ (Fullbright)",
    Default = false,
    Callback = setFullbrightState
})

local Noclip_Mingle = false

local function setNoclipState(state)
    Noclip_Mingle = (state == true)
    refreshAllFloatingButtons()
    if not Noclip_Mingle and LocalPlayer and LocalPlayer.Character then
        for _, part in pairs(LocalPlayer.Character:GetDescendants()) do
            if part:IsA("BasePart") then
                part.CanCollide = true
            end
        end
    end
end

safeCall(Tabs.Misc, "Toggle", {
    Title = "Đi Xuyên Tường (Noclip)",
    Default = false,
    Callback = setNoclipState
})

RunService.Stepped:Connect(function()
    if Noclip_Mingle and LocalPlayer and LocalPlayer.Character then
        for _, part in pairs(LocalPlayer.Character:GetDescendants()) do
            if part:IsA("BasePart") then
                part.CanCollide = false
            end
        end
    end
end)

local showFPS, showPing = true, true
local fpsText, msText = nil, nil
pcall(function()
    if Drawing and Drawing.new then
        fpsText = Drawing.new("Text")
        msText = Drawing.new("Text")
        fpsText.Size, fpsText.Position, fpsText.Color, fpsText.Center, fpsText.Outline, fpsText.Visible =
            16, Vector2.new(Camera.ViewportSize.X - 100, 10), Color3.fromRGB(0, 255, 0), false, true, showFPS
        msText.Size, msText.Position, msText.Color, msText.Center, msText.Outline, msText.Visible =
            16, Vector2.new(Camera.ViewportSize.X - 100, 30), Color3.fromRGB(0, 255, 0), false, true, showPing
    end
end)

local fpsCounter, fpsLastUpdate = 0, tick()

RunService.RenderStepped:Connect(function()
    fpsCounter += 1
    if tick() - fpsLastUpdate >= 1 then
        if fpsText then
            fpsText.Text = "FPS: " .. tostring(fpsCounter)
            fpsText.Visible = showFPS
        end
        if msText then
            if showPing then
                local ping = 0
                pcall(function()
                    local pingStat = game:GetService("Stats").Network.ServerStatsItem["Data Ping"]
                    ping = pingStat and math.floor(pingStat:GetValue()) or 0
                end)
                msText.Text = "Ping: " .. ping .. " ms"
                if ping <= 60 then
                    msText.Color = Color3.fromRGB(0, 255, 0)
                elseif ping <= 120 then
                    msText.Color = Color3.fromRGB(255, 165, 0)
                else
                    msText.Color = Color3.fromRGB(255, 0, 0)
                end
                msText.Visible = true
            else
                msText.Visible = false
            end
        end
        fpsCounter = 0
        fpsLastUpdate = tick()
    end
end)

safeCall(Tabs.Misc, "Toggle", {Title = "Hiện FPS", Default = true, Callback = function(val) showFPS = val; if fpsText then fpsText.Visible = val end end})
safeCall(Tabs.Misc, "Toggle", {Title = "Hiện Ping (ms)", Default = true, Callback = function(val) showPing = val; if msText then msText.Visible = val end end})

safeCall(Tabs.Misc, "Button", {
    Title = "Tối Ưu Giảm Lag (Tăng FPS)",
    Callback = function()
        pcall(function()
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
            local lighting = game:GetService("Lighting")
            lighting.Brightness = 0
            lighting.FogEnd = 100
            lighting.GlobalShadows = false
            lighting.EnvironmentDiffuseScale = 0
            lighting.EnvironmentSpecularScale = 0
            lighting.ClockTime = 14
            lighting.OutdoorAmbient = Color3.new(0, 0, 0)
            local terrain = Workspace:FindFirstChildOfClass("Terrain")
            if terrain then
                terrain.WaterWaveSize = 0
                terrain.WaterWaveSpeed = 0
                terrain.WaterReflectance = 0
                terrain.WaterTransparency = 1
            end
            for _, obj in ipairs(lighting:GetDescendants()) do
                if obj:IsA("PostEffect") or obj:IsA("BloomEffect") or obj:IsA("ColorCorrectionEffect") or obj:IsA("SunRaysEffect") or obj:IsA("BlurEffect") then
                    obj.Enabled = false
                end
            end
            for _, obj in ipairs(game:GetDescendants()) do
                if obj:IsA("ParticleEmitter") or obj:IsA("Trail") then
                    obj.Enabled = false
                elseif obj:IsA("Texture") or obj:IsA("Decal") then
                    obj.Transparency = 1
                end
            end
            for _, part in ipairs(Workspace:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CastShadow = false
                end
            end
        end)
        print("✅ Hoàng Kim Moder: Đã bật chế độ Tăng FPS!")
    end
})

safeCall(Tabs.Misc, "Section", { Title = "Fly Air (Bay Trên Không - E/Q & ▲/▼)" })

safeCall(Tabs.Misc, "Toggle", {
    Title = "Bật Fly Air",
    Default = false,
    Callback = setFlyAirState
})

safeCall(Tabs.Misc, "Slider", {
    Title = "Tốc Độ Fly Air (FLY_SPEED)",
    Value = {Min = FLY_AIR_MIN_SPEED, Max = FLY_AIR_MAX_SPEED, Default = 50},
    Step = 5,
    Callback = function(val)
        flyAirSpeed = clampNum(tonumber(val) or 50, FLY_AIR_MIN_SPEED, FLY_AIR_MAX_SPEED)
    end
})

safeCall(Tabs.Misc, "Section", { Title = "Fly Down (Bay Dưới Mặt Đất - NoClip)" })

safeCall(Tabs.Misc, "Toggle", {
    Title = "Bật Fly Down",
    Default = false,
    Callback = setFlyDownState
})

safeCall(Tabs.Misc, "Slider", {
    Title = "Tốc Độ Fly Down (FLY_SPEED)",
    Value = {Min = FLY_DOWN_MIN_SPEED, Max = FLY_DOWN_MAX_SPEED, Default = 50},
    Step = 5,
    Callback = function(val)
        flyDownSpeed = clampNum(tonumber(val) or 50, FLY_DOWN_MIN_SPEED, FLY_DOWN_MAX_SPEED)
    end
})

safeCall(Tabs.Misc, "Slider", {
    Title = "Độ Sâu Fly Down (DOWN_DEPTH)",
    Value = {Min = FLY_DOWN_MIN_DEPTH, Max = FLY_DOWN_MAX_DEPTH, Default = 8},
    Step = 1,
    Callback = function(val)
        local clamped = clampNum(tonumber(val) or 8, FLY_DOWN_MIN_DEPTH, FLY_DOWN_MAX_DEPTH)
        local delta = clamped - flyDownDepth
        flyDownDepth = clamped
        if flyDownHoldY ~= nil then
            flyDownHoldY -= delta
        end
    end
})

-- =========================================================
-- TAB ĐỊNH VỊ (ESP)
-- =========================================================
safeCall(Tabs.Esp, "Section", { Title = "Hiển Thị Định Vị Vật Thể" })

local function createESPLabel(parent)
    if parent:FindFirstChild("ESP_Label") then return end
    pcall(function()
        local billboard = Instance.new("BillboardGui")
        billboard.Name = "ESP_Label"
        billboard.Adornee = parent
        billboard.Size = UDim2.new(0, 50, 0, 50)
        billboard.StudsOffset = Vector3.new(0, 3, 0)
        billboard.AlwaysOnTop = true
        billboard.Parent = parent

        local textLabel = Instance.new("TextLabel")
        textLabel.Size = UDim2.new(1, 0, 1, 0)
        textLabel.BackgroundTransparency = 1
        textLabel.Text = parent.Name
        textLabel.TextColor3 = Color3.fromRGB(25, 25, 112)
        textLabel.TextStrokeTransparency = 0.5
        textLabel.TextScaled = true
        textLabel.Font = Enum.Font.SourceSansBold
        textLabel.Parent = billboard
    end)
end

local function createESPHighlight(item)
    if item:FindFirstChild("Highlight") then return end
    pcall(function()
        local highlight = Instance.new("Highlight")
        highlight.Name = "Highlight"
        highlight.Parent = item
        highlight.Adornee = item
        highlight.FillTransparency = 0.5
        highlight.OutlineColor = Color3.fromRGB(0, 0, 0)
        if item.Name == "Bandage" then
            highlight.FillColor = Color3.fromRGB(0, 0, 0)
        elseif item.Name == "Log" then
            highlight.FillColor = Color3.fromRGB(139, 69, 19)
        elseif item.Name == "Coal" then
            highlight.FillColor = Color3.fromRGB(50, 50, 50)
        elseif item.Name == "Fuel Canister" then
            highlight.FillColor = Color3.fromRGB(255, 0, 0)
        elseif item.Name == "Revolver Ammo" then
            highlight.FillColor = Color3.fromRGB(255, 215, 0)
        end
    end)
end

local function removeESP(item)
    pcall(function()
        if item:FindFirstChild("Highlight") then item.Highlight:Destroy() end
        if item:FindFirstChild("ESP_Label") then item.ESP_Label:Destroy() end
    end)
end

local function ESPisFood(item) return item:GetAttribute("RestoreHunger") end
local function ESPisScrappable(item) return item:GetAttribute("Scrappable") end
local function ESPisFuel(item) return item:GetAttribute("BurnFuel") end

local ESP_ITEMS = {
    Health = {"Bandage"},
    Fuel = {"Fuel Canister", "Coal", "Sapling", "Log"},
    Food = {"Carrot", "Apple", "Berry"},
    Scrappable = {"Alpha Wolf Corpse", "Wolf Corpse"},
    Other = {
        "Revolver Ammo", "Lost Child", "Lost Child2", "Lost Child3", "Item Chest", "Rifle Ammo",
        "Rifle", "Ammo", "Revolver", "Leather Body", "Iron Body"
    }
}

local function toggleCategoryESP(category, enabled, customCheck)
    local items = ESP_ITEMS[category]
    local itemsFolder = Workspace:FindFirstChild("Items")
    local charsFolder = Workspace:FindFirstChild("Characters")
    if enabled then
        if itemsFolder then
            for _, item in pairs(itemsFolder:GetChildren()) do
                if (table.find(items, item.Name) or (customCheck and customCheck(item))) then
                    createESPHighlight(item)
                    createESPLabel(item)
                end
            end
        end
        if charsFolder then
            for _, item in pairs(charsFolder:GetChildren()) do
                if (table.find(items, item.Name) or (customCheck and customCheck(item))) then
                    createESPHighlight(item)
                    createESPLabel(item)
                end
            end
        end
        if itemsFolder and not _G["esp_"..category.."Added"] then
            _G["esp_"..category.."Added"] = itemsFolder.ChildAdded:Connect(function(item)
                if (table.find(items, item.Name) or (customCheck and customCheck(item))) then
                    createESPHighlight(item)
                    createESPLabel(item)
                end
            end)
        end
        if charsFolder and not _G["esp_"..category.."CharAdded"] then
            _G["esp_"..category.."CharAdded"] = charsFolder.ChildAdded:Connect(function(item)
                if (table.find(items, item.Name) or (customCheck and customCheck(item))) then
                    createESPHighlight(item)
                    createESPLabel(item)
                end
            end)
        end
    else
        if itemsFolder then
            for _, item in pairs(itemsFolder:GetChildren()) do
                if (table.find(items, item.Name) or (customCheck and customCheck(item))) then
                    removeESP(item)
                end
            end
        end
        if charsFolder then
            for _, item in pairs(charsFolder:GetChildren()) do
                if (table.find(items, item.Name) or (customCheck and customCheck(item))) then
                    removeESP(item)
                end
            end
        end
        if _G["esp_"..category.."Added"] then
            _G["esp_"..category.."Added"]:Disconnect()
            _G["esp_"..category.."Added"] = nil
        end
        if _G["esp_"..category.."CharAdded"] then
            _G["esp_"..category.."CharAdded"]:Disconnect()
            _G["esp_"..category.."CharAdded"] = nil
        end
    end
end

local espState = {
    Health = false,
    Fuel = false,
    Food = false,
    Scrappable = false,
    Other = false,
}

safeCall(Tabs.Esp, "Toggle", {Title = "Định Vị Hồi Máu", Default = false, Callback = function(state) espState.Health = state; toggleCategoryESP("Health", state) end})
safeCall(Tabs.Esp, "Toggle", {Title = "Định Vị Nhiên Liệu", Default = false, Callback = function(state) espState.Fuel = state; toggleCategoryESP("Fuel", state, ESPisFuel) end})
safeCall(Tabs.Esp, "Toggle", {Title = "Định Vị Thức Ăn", Default = false, Callback = function(state) espState.Food = state; toggleCategoryESP("Food", state, ESPisFood) end})
safeCall(Tabs.Esp, "Toggle", {Title = "Định Vị Phế Liệu", Default = false, Callback = function(state) espState.Scrappable = state; toggleCategoryESP("Scrappable", state, ESPisScrappable) end})
safeCall(Tabs.Esp, "Toggle", {Title = "Định Vị Vật Phẩm Khác", Default = false, Callback = function(state) espState.Other = state; toggleCategoryESP("Other", state) end})

-- =========================================================
-- TAB THÔNG TIN
-- =========================================================
safeCall(Tabs.Credits, "Section", { Title = "Thông Tin Tác Giả" })

safeCall(Tabs.Credits, "Button", {
    Title = "SAO CHÉP THÔNG TIN HOÀNG KIM MODER",
    Description = "Nhấn để sao chép tên tác giả Hoàng Kim Moder",
    Callback = function()
        pcall(function()
            if setclipboard then
                setclipboard("Hoàng Kim Moder")
            end
            WindUI:Notify({
                Title = "Đã Sao Chép!",
                Content = "Đã sao chép thông tin Hoàng Kim Moder vào bộ nhớ tạm.",
                Duration = 3,
            })
        end)
    end,
})

safeCall(Tabs.Credits, "Paragraph", {
    Title = "GIỚI THIỆU HOÀNG KIM MODER",
    Desc = "Bản mod được Việt hoá và phát triển bởi Hoàng Kim Moder. Chúc bạn trải nghiệm game mượt mà và vui vẻ!",
    Color = "Green",
    Locked = false,
})

-- =========================================================
-- ĐĂNG KÝ NÚT NỔI & TAB ON/OFF CHO MỌI CHỨC NĂNG
-- =========================================================
local floatDefinitions = {
    { id = "NpcGodMode", label = "Godmode NPC", defaultPos = UDim2.fromOffset(350, 20), getState = isNpcGodModeActive, setState = function(st) setNpcGodMode(st, true) end },
    { id = "AllModIm", label = "All Mod IM", defaultPos = UDim2.fromOffset(350, 70), getState = function() return modImEnabled end, setState = setModImState },
    { id = "FlyAir", label = "Fly Air", defaultPos = UDim2.fromOffset(350, 120), getState = function() return flyAirEnabled end, setState = setFlyAirState },
    { id = "FlyDown", label = "Fly Down", defaultPos = UDim2.fromOffset(350, 170), getState = function() return flyDownEnabled end, setState = setFlyDownState },
    { id = "SpeedMod", label = "Speed Module", defaultPos = UDim2.fromOffset(350, 220), getState = function() return speedModEnabled end, setState = setSpeedModState },

    {
        id = "JumpPower",
        label = "Tăng Lực Nhảy",
        defaultPos = UDim2.fromOffset(210, 120),
        getState = function() return getgenv().jpEnabled end,
        setState = setJumpPowerState
    },
    {
        id = "Fullbright",
        label = "Fullbright",
        defaultPos = UDim2.fromOffset(210, 170),
        getState = function() return fullbrightActive end,
        setState = setFullbrightState
    },
    {
        id = "Noclip",
        label = "Noclip",
        defaultPos = UDim2.fromOffset(210, 220),
        getState = function() return Noclip_Mingle end,
        setState = setNoclipState
    },

    {
        id = "KillAura",
        label = "Kill Aura",
        defaultPos = UDim2.fromOffset(485, 70),
        getState = function() return getgenv().KillAuraActive end,
        setState = function(state) getgenv().KillAuraActive = (state == true); refreshAllFloatingButtons() end
    },
    {
        id = "AutoDays",
        label = "Cày Ngày",
        defaultPos = UDim2.fromOffset(485, 120),
        getState = function() return autoDaysActive end,
        setState = function(state) autoDaysActive = (state == true); refreshAllFloatingButtons() end
    },
    {
        id = "AutoCook",
        label = "Nướng Đồ",
        defaultPos = UDim2.fromOffset(485, 170),
        getState = function() return getgenv().AutoDaysAutoCookEnabled end,
        setState = function(state) getgenv().AutoDaysAutoCookEnabled = (state == true); refreshAllFloatingButtons() end
    },
    {
        id = "AutoCatchFish",
        label = "Bắt Cá",
        defaultPos = UDim2.fromOffset(485, 320),
        getState = function() return instantCatchToggle end,
        setState = setAutoCatchFishState
    },
    {
        id = "AutoOpenChest",
        label = "Mở Rương",
        defaultPos = UDim2.fromOffset(485, 220),
        getState = function() return autoOpenChests end,
        setState = function(state) autoOpenChests = (state == true); refreshAllFloatingButtons() end
    },
    {
        id = "AutoCollect",
        label = "Nhặt Đồ",
        defaultPos = UDim2.fromOffset(485, 270),
        getState = function() return AUTO_COLLECT_ENABLED end,
        setState = function(state) if state then startAutoCollect() else stopAutoCollect() end; refreshAllFloatingButtons() end
    },
    {
        id = "AutoConsume",
        label = "Ăn Uống",
        defaultPos = UDim2.fromOffset(350, 270),
        getState = function() return AUTO_CONSUME_ENABLED end,
        setState = function(state) AUTO_CONSUME_ENABLED = (state == true); refreshAllFloatingButtons() end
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
    setModImState(false)
    setFlyAirState(false)
    setFlyDownState(false)
    setSpeedModState(false)
    setJumpPowerState(false)
    setFullbrightState(false)
    setNoclipState(false)
    setAutoCatchFishState(false)

    getgenv().AutoPlantSaplings = false
    getgenv().AutoFuelCampfireOn = false
    getgenv().AutoWoodCompressOn = false
    AUTO_CONSUME_ENABLED = false
    stopAutoCollect()
    autoOpenChests = false
    autoDaysActive = false
    getgenv().AutoDaysAutoCookEnabled = false
    getgenv().KillAuraActive = false

    for cat, isOn in pairs(espState) do
        if isOn then
            espState[cat] = false
            toggleCategoryESP(cat, false)
        end
    end

    if fpsText then pcall(function() fpsText.Visible = false; fpsText:Remove() end); fpsText = nil end
    if msText then pcall(function() msText.Visible = false; msText:Remove() end); msText = nil end

    if FloatingGui then
        pcall(function() FloatingGui:Destroy() end)
    end
    if flyAirMobileGui then
        pcall(function() flyAirMobileGui:Destroy() end)
    end
    if flyDownMobileGui then
        pcall(function() flyDownMobileGui:Destroy() end)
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
