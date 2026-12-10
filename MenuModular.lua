-- Script Việt Hoá bởi Hoàng Kim Moder
local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Window = WindUI:CreateWindow({
    Folder = "HoangKimModer",
    Title = "HOÀNG KIM MODER",
    Icon = "star",
    Author = "Hoàng Kim Moder",
    Theme = "Dark",
    Size = UDim2.fromOffset(500, 350),
    HasOutline = true,
})

Window:EditOpenButton({
    Title = "Mở Hoàng Kim Moder",
    Icon = "pointer",
    CornerRadius = UDim.new(0, 6),
    StrokeThickness = 2,
    Color = ColorSequence.new(Color3.fromRGB(200, 0, 255), Color3.fromRGB(0, 200, 255)),
    Draggable = true,
})

local Tabs = {
    Main = Window:Tab({ Title = "Chính", Icon = "star" }),
    Teleport = Window:Tab({ Title = "Dịch Chuyển", Icon = "rocket" }),
    Bring = Window:Tab({ Title = "Kéo Vật Phẩm", Icon = "package" }),
    Hitbox = Window:Tab({ Title = "Vùng Đánh", Icon = "target" }),
    AutoDays = Window:Tab({ Title = "Tự Động Farm", Icon = "sun" }),
    KillAll = Window:Tab({ Title = "Tiêu Diệt Quái", Icon = "skull" }),
    Misc = Window:Tab({ Title = "Tiện Ích", Icon = "gift" }),
    Esp = Window:Tab({ Title = "Định Vị", Icon = "eye" }),
    Credits = Window:Tab({ Title = "Thông Tin", Icon = "award" })
}

local spawnItemsActive = false
local spawnItemsThread
local traderPos = Vector3.new(-37.08, 6.98, -16.33)


Tabs.Main:Section({ Title = "Farm Cây (Cầm Rìu Trên Tay)" })

Tabs.Main:Button({
    Title = "Tự Động Chặt Cây / Gỗ",
    Callback = function()
        loadstring(game:HttpGet("https://raw.githubusercontent.com/ewiuy438/treefarm.github.io/refs/heads/main/ere.lua"))()
    end,
})

getgenv().AutoPlantSaplings = false

Tabs.Main:Toggle({
    Title = "Tự Động Trồng Cây Non",
    Default = false,
    Callback = function(state)
        getgenv().AutoPlantSaplings = state
    end
})

task.spawn(function()
    local itemsFolder = Workspace:FindFirstChild("Items")
    local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
    local requestPlant = remoteEvents and remoteEvents:FindFirstChild("RequestPlantItem")
    while true do
        if getgenv().AutoPlantSaplings then
            itemsFolder = itemsFolder or Workspace:FindFirstChild("Items")
            remoteEvents = remoteEvents or ReplicatedStorage:FindFirstChild("RemoteEvents")
            requestPlant = requestPlant or (remoteEvents and remoteEvents:FindFirstChild("RequestPlantItem"))
            if itemsFolder and requestPlant then
                for _, item in ipairs(itemsFolder:GetChildren()) do
                    if item.Name == "Sapling" then
                        local part = item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart")
                        if part then
                            if not item.PrimaryPart then
                                pcall(function() item.PrimaryPart = part end)
                            end
                            pcall(function()
                                if remoteEvents:FindFirstChild("RequestStartDraggingItem") then
                                    remoteEvents.RequestStartDraggingItem:FireServer(item)
                                end
                                task.wait(0.1)
                                requestPlant:InvokeServer(item, part.Position)
                            end)
                        end
                    end
                end
            end
        end
        task.wait(1)
    end
end)



Tabs.Main:Divider()
Tabs.Main:Section({ Title = "Tự Động Châm Lửa Trại" })



local CAMPFIRE_FUEL_ITEMS = {"Log", "Coal", "Fuel Canister", "Oil Barrel", "Biofuel"}
getgenv().AutoFuelCampfireList = {}
getgenv().AutoFuelCampfireOn = false

Tabs.Main:Dropdown({
    Title = "Chọn Nguyên Liệu Châm Lửa Trại",
    Values = CAMPFIRE_FUEL_ITEMS,
    Value = {},
    Multi = true,
    AllowNone = true,
    Callback = function(selected)
        getgenv().AutoFuelCampfireList = {}
        for _, item in ipairs(selected) do
            getgenv().AutoFuelCampfireList[item] = true
        end
    end
})

Tabs.Main:Toggle({
    Title = "Bật Tự Động Châm Lửa Trại",
    Default = false,
    Callback = function(state)
        getgenv().AutoFuelCampfireOn = state
    end
})

local itemsFolder = Workspace:FindFirstChild("Items")
local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
local campfireDropPos = Vector3.new(0, 19, 0)

local function moveItemToPos(item, position)
    local part = item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart") or item:FindFirstChild("Handle")
    if not part then return end
    if not item.PrimaryPart then pcall(function() item.PrimaryPart = part end) end
    pcall(function()
        itemsFolder = itemsFolder or Workspace:FindFirstChild("Items")
        remoteEvents = remoteEvents or ReplicatedStorage:FindFirstChild("RemoteEvents")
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
            itemsFolder = itemsFolder or Workspace:FindFirstChild("Items")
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
        end
        task.wait(2)
    end
end)


Tabs.Main:Divider()
Tabs.Main:Section({ Title = "Máy Nén Vật Phẩm Tự Động" })



local itemsToCompress = {
    "Bolt",
    "Sheet Metal",
    "UFO Junk",
    "UFO Component",
    "Broken Fan",
    "Log",
    "Broken Radio",
    "Broken Microwave",
    "Tyre",
    "Metal Chair",
    "Old Car Engine",
    "Washing Machine",
    "Cultist Experiment",
    "Cultist Prototype",
    "UFO Scrap"
}

getgenv().AutoWoodCompressList = {}
getgenv().AutoWoodCompressOn = false

local woodCutterPos = Vector3.new(21.15, 19, -6.12)

Tabs.Main:Dropdown({
    Title = "Chọn Vật Phẩm Tự Động Nén",
    Values = itemsToCompress,
    Value = {},
    Multi = true,
    AllowNone = true,
    Callback = function(selected)
        getgenv().AutoWoodCompressList = {}
        for _, item in ipairs(selected) do
            getgenv().AutoWoodCompressList[item] = true
        end
    end
})

Tabs.Main:Toggle({
    Title = "Bật Tự Động Nén Vật Phẩm",
    Default = false,
    Callback = function(state)
        getgenv().AutoWoodCompressOn = state
    end
})

local function moveItemToWoodCutter(item)
    local part = item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart") or item:FindFirstChild("Handle")
    if not part then return end
    if not item.PrimaryPart then pcall(function() item.PrimaryPart = part end) end
    pcall(function()
        itemsFolder = itemsFolder or Workspace:FindFirstChild("Items")
        remoteEvents = remoteEvents or ReplicatedStorage:FindFirstChild("RemoteEvents")
        if remoteEvents and remoteEvents:FindFirstChild("RequestStartDraggingItem") then
            remoteEvents.RequestStartDraggingItem:FireServer(item)
        end
        task.wait(0.05)
        item:SetPrimaryPartCFrame(CFrame.new(woodCutterPos))
        task.wait(0.05)
        if remoteEvents and remoteEvents:FindFirstChild("StopDraggingItem") then
            remoteEvents.StopDraggingItem:FireServer(item)
        end
    end)
end

task.spawn(function()
    while true do
        if getgenv().AutoWoodCompressOn then
            itemsFolder = itemsFolder or Workspace:FindFirstChild("Items")
            if itemsFolder then
                for itemName, enabled in pairs(getgenv().AutoWoodCompressList) do
                    if enabled then
                        for _, item in ipairs(itemsFolder:GetChildren()) do
                            if item.Name == itemName then
                                moveItemToWoodCutter(item)
                            end
                        end
                    end
                end
            end
        end
        task.wait(2)
    end
end)




Tabs.Main:Divider()
Tabs.Main:Section({ Title = "Tự Động Ăn Uống" })

local ITEM_GROUPS = {
    Food = {"Carrot", "Apple", "Berry", "Corn", "Pumpkin", "Chili", "Stew", "Hearty Stew", "Meat? Sandwich"}
}

getgenv().autoConsumeList = {}
for _, item in ipairs(ITEM_GROUPS.Food) do
    getgenv().autoConsumeList[item] = false
end

local collectToggles_AutoConsume = {}
for _, item in ipairs(ITEM_GROUPS.Food) do
    collectToggles_AutoConsume[item] = false
end

local Services = setmetatable({}, {
    __index = function(self, key)
        local suc, service = pcall(game.GetService, game, key)
        if suc and service then
            return service
        end
        return nil
    end
})

local lplr = Services.Players.LocalPlayer

local function consume(item)
    pcall(function()
        local rem = Services.ReplicatedStorage:FindFirstChild("RemoteEvents")
        local req = rem and rem:FindFirstChild("RequestConsumeItem")
        if req then
            req:InvokeServer(item)
        end
    end)
end

local AUTO_CONSUME_ENABLED = false

local function setAutoConsume(state)
    AUTO_CONSUME_ENABLED = state
end

local function setCollectToggles_AutoConsume(selectedFoods)
    for food, _ in pairs(collectToggles_AutoConsume) do
        collectToggles_AutoConsume[food] = false
    end
    for _, food in ipairs(selectedFoods) do
        collectToggles_AutoConsume[food] = true
    end
end

local MAX_ITEM_DISTANCE = 200
local function findNearestFoodItem()
    local character = lplr.Character
    if not (character and character:FindFirstChild("HumanoidRootPart")) then
        return nil
    end
    local rootPart = character.HumanoidRootPart
    local closestItem, closestDistance = nil, math.huge
    local items = Services.Workspace and Services.Workspace:FindFirstChild("Items")
    if not items then return nil end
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
    local inventory = lplr:FindFirstChild("Inventory")
    if not inventory then return end
    for foodName, _ in pairs(getgenv().autoConsumeList) do
        local item = inventory:FindFirstChild(foodName)
        if item and (item:GetAttribute("RestoreHunger") or item:GetAttribute("RestoreHealth")) and getgenv().autoConsumeList[foodName] then
            consume(item)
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

Tabs.Main:Dropdown({
    Title = "Chọn Thức Ăn Tự Dùng",
    Values = ITEM_GROUPS.Food,
    Value = {},
    Multi = true,
    AllowNone = true,
    Callback = function(selected)
        getgenv().autoConsumeList = {}
        for _, food in ipairs(selected) do
            getgenv().autoConsumeList[food] = true
        end
        setCollectToggles_AutoConsume(selected)
    end
})

Tabs.Main:Toggle({
    Title = "Bật Tự Động Ăn Uống",
    Default = false,
    Callback = function(state)
        setAutoConsume(state)
    end
})

-- ----- PHẦN TỰ ĐỘNG NHẶT ĐỒ -----
local AUTO_COLLECT_ITEM_GROUPS = {
    Food = {"Carrot", "Apple", "Berry", "Cake", "Pumpkin", "Corn", "Ribs", "Meat? Sandwich"},
    Fuel = {"Fuel Canister", "Coal", "Sapling", "Log", "Oil Barrel", "Biofuel"},
    Scrappable = {"Alpha Wolf Corpse", "Wolf Corpse", "UFO Junk", "Sheet Metal", "Bolt", "Broken Fan", "UFO Component", "Broken Radio", "Tyre", "Broken Microwave", "Old Car Engine", "Metal Chair", "Cultist Prototype", "Cultist Experiment", "Washing Machine", "UFO Scrap"},
    Other = {"Bandage", "Revolver Ammo", "Lost Child", "Item Chest", "Rifle Ammo", "Rifle"}
}

local allAutoCollectItems = {}
local groupLookup = {}
for group, items in pairs(AUTO_COLLECT_ITEM_GROUPS) do
    for _, item in ipairs(items) do
        table.insert(allAutoCollectItems, item)
        groupLookup[item] = group
    end
end

local collectToggles_AutoCollect = {}
for _, item in ipairs(allAutoCollectItems) do
    collectToggles_AutoCollect[item] = false
end

local function getSack()
    local inv = lplr:FindFirstChild("Inventory")
    if not inv then return nil end
    return inv:FindFirstChild("Old Sack") or inv:FindFirstChild("Good Sack") or inv:FindFirstChild("Giant Sack")
end

local function storeItem(item)
    local sack = getSack()
    if not sack then return end
    pcall(function()
        local rem = Services.ReplicatedStorage:FindFirstChild("RemoteEvents")
        local req = rem and rem:FindFirstChild("RequestBagStoreItem")
        if req then
            req:InvokeServer(sack, item)
        end
    end)
end

local function findNearestItem()
    local character = lplr.Character
    if not (character and character:FindFirstChild("HumanoidRootPart")) then
        return nil
    end
    local rootPart = character.HumanoidRootPart
    local closestItem, closestDistance = nil, math.huge
    local items = Services.Workspace and Services.Workspace:FindFirstChild("Items")
    if not items then return nil end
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
local autoCollectThread = nil

function startAutoCollect()
    if AUTO_COLLECT_ENABLED then return end
    AUTO_COLLECT_ENABLED = true
    autoCollectThread = task.spawn(function()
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


Tabs.Main:Divider()
Tabs.Main:Section({ Title = "Tự Động Nhặt Đồ Vào Túi" })


Tabs.Main:Dropdown({
    Title = "Chọn Vật Phẩm Tự Nhặt",
    Values = allAutoCollectItems,
    Value = {},
    Multi = true,
    AllowNone = true,
    Callback = function(selected)
        for _, item in ipairs(allAutoCollectItems) do
            collectToggles_AutoCollect[item] = table.find(selected, item) ~= nil
        end
    end
})

Tabs.Main:Toggle({
    Title = "Bật Tự Động Nhặt Đồ",
    Default = false,
    Callback = function(state)
        if state then
            startAutoCollect()
        else
            stopAutoCollect()
        end
    end
})

-----------------------------------------------------------------
-- TAB DỊCH CHUYỂN
-----------------------------------------------------------------
Tabs.Teleport:Section({ Title = "Địa Điểm Dịch Chuyển" })

Tabs.Teleport:Button({
    Title = "Dịch Chuyển Về Lửa Trại",
    Callback = function()
        local char = LocalPlayer.Character
        if char and char:FindFirstChild("HumanoidRootPart") then
            char.HumanoidRootPart.CFrame = CFrame.new(
                13.287363052368164, 3.999999761581421, 0.36212217807769775,
                0.6022269129753113, -2.275036159460342e-08, 0.7983249425888062,
                6.430457055728311e-09, 1, 2.364672191390582e-08,
                -0.7983249425888062, -9.1070981866892e-09, 0.6022269129753113
            )
        end
    end
})

Tabs.Teleport:Button({
    Title = "Dịch Chuyển Đến Thương Nhân",
    Callback = function()
        local pos = Vector3.new(-37.08, 3.98, -16.33)
        local character = LocalPlayer.Character
        local hrp = character and character:FindFirstChild("HumanoidRootPart")
        if hrp then
            hrp.CFrame = CFrame.new(pos)
        end
    end
})

Tabs.Teleport:Button({
    Title = "Dịch Chuyển Đến Cây Ngẫu Nhiên",
    Callback = function()
        local character = LocalPlayer.Character
        local hrp = character and character:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        local map = workspace:FindFirstChild("Map")
        if not map then return end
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
            local treeCFrame = trunk.CFrame
            local rightVector = treeCFrame.RightVector
            local targetPosition = treeCFrame.Position + rightVector * 3
            hrp.CFrame = CFrame.new(targetPosition)
        end
    end
})

Tabs.Teleport:Button({
    Title = "Dịch Chuyển Đến Đe Rèn",
    Callback = function()
        pcall(function()
            local character = LocalPlayer.Character
            local map = workspace:FindFirstChild("Map")
            local landmarks = map and map:FindFirstChild("Landmarks")
            local workshop = landmarks and landmarks:FindFirstChild("ToolWorkshop")
            local building = workshop and workshop:FindFirstChild("Building")
            local target = building and building:GetChildren()[13]
            if target and target:FindFirstChild("Union") and character and character:FindFirstChild("HumanoidRootPart") then
                character.HumanoidRootPart.CFrame = target.Union.CFrame
            end
        end)
    end
})

Tabs.Teleport:Button({
    Title = "Dịch Chuyển Đến Pháo Đài",
    Callback = function()
        pcall(function()
            local character = LocalPlayer.Character
            local map = workspace:FindFirstChild("Map")
            local landmarks = map and map:FindFirstChild("Landmarks")
            local stronghold = landmarks and landmarks:FindFirstChild("Stronghold")
            local building = stronghold and stronghold:FindFirstChild("Building")
            local sign = building and building:FindFirstChild("Sign")
            local target = sign and sign:FindFirstChild("ScaledModel")
            if character and character:FindFirstChild("HumanoidRootPart") and target then
                character.HumanoidRootPart.CFrame = target:GetPivot()
            end
        end)
    end
})

-----------------------------------------------------------------
-- TAB KÉO VẬT PHẨM
-----------------------------------------------------------------
Tabs.Bring:Section({ Title = "Mở Rương & Kéo Đồ" })

Tabs.Bring:Button({Title = "Tự Động Mở Rương", Callback = function()
    local running = true

    task.spawn(function()
        while running do
            local chests = workspace:FindFirstChild("Items")
            if chests then
                for _, chest in ipairs(chests:GetChildren()) do
                    if chest:IsA("Model") and chest.Name:match("^Item Chest%d*$") then
                        local prompt = chest:FindFirstChildWhichIsA("ProximityPrompt", true)
                        if prompt and fireproximityprompt then
                            pcall(function() fireproximityprompt(prompt, 3) end)
                        end
                    end
                end
            end
            task.wait(2)
        end
    end)
end})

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
    local items = workspace:FindFirstChild("Items")
    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not items or not hrp then return end
    for _, item in ipairs(items:GetChildren()) do
        local part = item:FindFirstChildWhichIsA("BasePart") or (item:IsA("BasePart") and item)
        if part then
            part.CFrame = hrp.CFrame + Vector3.new(0, 3, 0)
        end
    end
end

BRING_CALLBACKS["Tự Động Nướng Thịt"] = function()
    local items = workspace:FindFirstChild("Items")
    if not items then return end
    local campfirePos = Vector3.new(1.87, 4.33, -3.67)
    for _, item in pairs(items:GetChildren()) do
        if item:IsA("Model") or item:IsA("BasePart") then
            local name = item.Name:lower()
            if name:find("meat") then
                local part = item:FindFirstChildWhichIsA("BasePart") or item
                if part then
                    part.CFrame = CFrame.new(campfirePos + Vector3.new(math.random(-2,2), 0.5, math.random(-2,2)))
                end
            end
        end
    end
end

BRING_CALLBACKS["Kéo Gỗ"] = function()
    local items = workspace:FindFirstChild("Items")
    local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not items or not root then return end
    for _, item in pairs(items:GetChildren()) do
        if item.Name:lower():find("log") and item:IsA("Model") then
            local main = item:FindFirstChildWhichIsA("BasePart")
            if main then
                main.CFrame = root.CFrame * CFrame.new(math.random(-5,5), 0, math.random(-5,5))
            end
        end
    end
end

local function bringByName(name)
    local items = workspace:FindFirstChild("Items")
    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not items or not hrp then return end
    for _, item in ipairs(items:GetChildren()) do
        if item:IsA("Model") and item.Name:lower():find(name) then
            local part = item:FindFirstChildWhichIsA("BasePart")
            if part then
                part.CFrame = hrp.CFrame + Vector3.new(0, 2, 0)
            end
        end
    end
end

BRING_CALLBACKS["Kéo Trẻ Lạc"] = function()
    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    for _, model in ipairs(workspace:GetDescendants()) do
        if model:IsA("Model") and model.Name:lower():find("lost") and model:FindFirstChild("HumanoidRootPart") then
            model:PivotTo(hrp.CFrame + Vector3.new(0, 2, 0))
        end
    end
end

local BY_NAME_LIST = {
    ["Súng Lục (Revolver)"] = "revolver",
    ["Súng Trường (Rifle)"] = "rifle",
    ["Đạn Súng Trường"] = "rifle ammo",
    ["Đạn Súng Lục"] = "revolver ammo",
    ["Kiếm Katana"] = "katana",
    ["Cưa Máy"] = "chainsaw",
    ["Chùy Gai (Morningstar)"] = "morningstar",
    ["Súng ShotGun Chiến Thuật"] = "tactical shotgun",
    ["Phi Tiêu Kunai"] = "kunai",
    ["Khiên Chống Bạo Động"] = "riot shield",
    ["Giáo (Spear)"] = "spear",
    ["Rìu Tốt"] = "good axe",
    ["Rìu Mạnh"] = "strong axe",
    ["Giáp Da"] = "leather armor",
    ["Giáp Sắt"] = "iron armor",
    ["Giáp Gai"] = "thorn armor",
    ["Chồng Tiền Xu"] = "coin stack",
    ["Băng Gạc"] = "bandage",
    ["Hộp Cứu Thương"] = "medkit",
    ["Túi Tốt"] = "good sack",
    ["Túi Khổng Lồ"] = "giant sack",
    ["Động Cơ Xe Hơi"] = "car engine",
    ["Quạt Hỏng"] = "broken fan",
    ["Đài Hỏng"] = "broken radio",
    ["Tấm Kim Loại"] = "sheet metal",
    ["Lốp Xe"] = "tyre",
    ["Than Đá"] = "coal",
    ["Bình Nhiên Liệu"] = "fuel canister",
    ["Nhiên Liệu Sinh Học"] = "biofuel",
    ["Thùng Dầu"] = "oil barrel",
    ["Da Sói"] = "wolf pelt",
    ["Da Sói Đầu Đàn"] = "alpha wolf pelt",
    ["Da Gấu"] = "bear pelt",
    ["Ngọc Giáo Đồ"] = "cultist gem",
    ["Nguyên Mẫu Giáo Đồ"] = "cultist prototype",
    ["Thí Nghiệm Giáo Đồ"] = "cultist experiment",
    ["Đèn Pin Cũ"] = "old flashlight",
    ["Đèn Pin Mạnh"] = "strong flashlight",
    ["Chân Thỏ"] = "rabbit foot",
    ["Rìu Băng"] = "ice axe",
    ["Xương Sườn"] = "ribs",
    ["Kiếm Băng"] = "ice sword",
    ["Kiếm Laser"] = "laser sword",
    ["Phi Tiêu Băng"] = "frozen shuriken",
    ["Quả Cầu Tuyết"] = "snowball",
    ["Súng Tia"] = "ray gun",
    ["Pháo Laser"] = "laser cannon",
    ["Giáp Ngoài Hành Tinh"] = "alien armor",
    ["Rác UFO"] = "ufo junk",
    ["Linh Kiện UFO"] = "ufo component",
    ["Phế Liệu UFO"] = "ufo scrap",
    ["Ngọc Rừng"] = "forest gem",
    ["Da Cáo Tuyết"] = "arctic fox pelt"
}

for option, name in pairs(BY_NAME_LIST) do
    BRING_CALLBACKS[option] = function()
        bringByName(name)
    end
end

local selectedBring = BRING_OPTIONS[1]

Tabs.Bring:Dropdown({
    Title = "Chọn Vật Phẩm Muốn Kéo",
    Values = BRING_OPTIONS,
    Value = BRING_OPTIONS[1],
    Multi = false,
    AllowNone = false,
    Callback = function(choice)
        selectedBring = choice
    end
})

Tabs.Bring:Button({
    Title = "Kéo Vật Phẩm Đã Chọn",
    Callback = function()
        local cb = BRING_CALLBACKS[selectedBring]
        if cb then
            cb()
        end
    end
})



-----------------------------------------------------------------
-- TAB VÙNG ĐÁNH (HITBOX)
-----------------------------------------------------------------
Tabs.Hitbox:Section({ Title = "Mở Rộng Vùng Đánh Quái" })

local hitboxSettings = {
    Wolf = false,
    Bunny = false,
    Cultist = false,
    Bear = false,
    PolarBear = false,
    ArcticFox = false,
    Mammoth = false,
    Alien = false,
    AlienElite = false,
    Show = false,
    Size = 10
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
        root.Size = Vector3.new(hitboxSettings.Size, hitboxSettings.Size, hitboxSettings.Size)
        root.Transparency = hitboxSettings.Show and 0.5 or 1
        root.Color = Color3.fromRGB(255, 255, 255)
        root.Material = Enum.Material.Neon
        root.CanCollide = false
    end
end

task.spawn(function()
    while true do
        for _, model in ipairs(workspace:GetDescendants()) do
            if model:IsA("Model") and model:FindFirstChild("HumanoidRootPart") then
                updateHitboxForModel(model)
            end
        end
        task.wait(2)
    end
end)

Tabs.Hitbox:Toggle({Title = "Mở Rộng Hitbox Sói", Default = false, Callback = function(val) hitboxSettings.Wolf = val end})
Tabs.Hitbox:Toggle({Title = "Mở Rộng Hitbox Thỏ", Default = false, Callback = function(val) hitboxSettings.Bunny = val end})
Tabs.Hitbox:Toggle({Title = "Mở Rộng Hitbox Giáo Đồ", Default = false, Callback = function(val) hitboxSettings.Cultist = val end})
Tabs.Hitbox:Toggle({Title = "Mở Rộng Hitbox Gấu", Default = false, Callback = function(val) hitboxSettings.Bear = val end})
Tabs.Hitbox:Toggle({Title = "Mở Rộng Hitbox Gấu Bắc Cực", Default = false, Callback = function(val) hitboxSettings.PolarBear = val end})
Tabs.Hitbox:Toggle({Title = "Mở Rộng Hitbox Cáo Tuyết", Default = false, Callback = function(val) hitboxSettings.ArcticFox = val end})
Tabs.Hitbox:Toggle({Title = "Mở Rộng Hitbox Voi Ma Mút", Default = false, Callback = function(val) hitboxSettings.Mammoth = val end})
Tabs.Hitbox:Toggle({Title = "Mở Rộng Hitbox Người Ngoài Hành Tinh", Default = false, Callback = function(val) hitboxSettings.Alien = val end})
Tabs.Hitbox:Toggle({Title = "Mở Rộng Hitbox Tinh Anh Ngoài Hành Tinh", Default = false, Callback = function(val) hitboxSettings.AlienElite = val end})
Tabs.Hitbox:Slider({Title = "Kích Thước Hitbox", Value = {Min = 2, Max = 50, Default = 10}, Step = 1, Callback = function(val) hitboxSettings.Size = val end})
Tabs.Hitbox:Toggle({Title = "Hiển Thị Khung Hitbox", Default = false, Callback = function(val) hitboxSettings.Show = val end})

-----------------------------------------------------------------
-- TAB TỰ ĐỘNG FARM NGÀY
-----------------------------------------------------------------
Tabs.AutoDays:Section({ Title = "Tự Động Cày Ngày" })

local autoDaysActive = false
local autoDaysThread

Tabs.AutoDays:Toggle({
    Title = "Kích Hoạt Tự Động Cày Ngày",
    Default = false,
    Callback = function(state)
        autoDaysActive = state
        if state then
            autoDaysThread = task.spawn(function()
                local VirtualInputManager = game:GetService("VirtualInputManager")
                local camera = Workspace.CurrentCamera
                local player = Players.LocalPlayer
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
                    if camera and target then
                        camera.CFrame = CFrame.new(camera.CFrame.Position, target.Position)
                    end
                end
                local function circleMovement(duration)
                    local char = player.Character
                    local root = char and char:FindFirstChild("HumanoidRootPart")
                    if not root then return end
                    local startTime = tick()
                    while tick() - startTime < duration and autoDaysActive do
                        for radius = 0, maxRadius, radiusStep do
                            for angleDeg = 0, 360, angleStep do
                                if not autoDaysActive then return end
                                local angleRad = math.rad(angleDeg)
                                local x = center.X + radius * math.cos(angleRad)
                                local z = center.Z + radius * math.sin(angleRad)
                                root.CFrame = CFrame.new(x, center.Y, z)
                                task.wait(delay)
                                if tick() - startTime >= duration then return end
                            end
                        end
                    end
                end
                local function collectCarrots(times)
                    local char = player.Character
                    local root = char and char:FindFirstChild("HumanoidRootPart")
                    if not root then return end
                    for i = 1, times do
                        if not autoDaysActive then return end
                        local items = {}
                        local carrot = Workspace:FindFirstChild("Items") and Workspace.Items:FindFirstChild("Carrot")
                        local patch = Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("Foliage") and Workspace.Map.Foliage:FindFirstChild("Carrot Patch")
                        local berry = Workspace:FindFirstChild("Items") and Workspace.Items:FindFirstChild("Berry")
                        if carrot then table.insert(items, carrot) end
                        if patch then table.insert(items, patch) end
                        if berry then table.insert(items, berry) end
                        for _, target in ipairs(items) do
                            if not autoDaysActive then return end
                            local part = target:IsA("Model") and target.PrimaryPart or target
                            if part then
                                local direction = (part.Position - root.Position).Unit
                                local offsetPos = part.Position - direction * 2
                                root.CFrame = CFrame.new(offsetPos + Vector3.new(0, 2, 0))
                                lookAt(part)
                                pcall(function()
                                    VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                                    task.wait(0.1)
                                    VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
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
                local char = player.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                if root then
                    root.CFrame = CFrame.new(platformPosition)
                end
                task.wait(60)
                while autoDaysActive do
                    collectCarrots(carrotIterations)
                    if not autoDaysActive then break end
                    if root then
                        root.CFrame = CFrame.new(platformPosition)
                    end
                    task.wait(60)
                end
            end)
        else
            autoDaysActive = false
            local char = Players.LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp then
                hrp.CFrame = CFrame.new(traderPos)
            end
        end
    end
})


Tabs.AutoDays:Divider()
Tabs.AutoDays:Section({ Title = "Tự Động Nướng Thức Ăn" })

local campfireDropPos = Vector3.new(0, 19, 0)
local autoCookItems = { "Morsel", "Steak", "Ribs" }

getgenv().AutoDaysAutoCookEnabled = false

Tabs.AutoDays:Toggle({
    Title = "Bật Tự Động Nướng Thức Ăn",
    Default = false,
    Callback = function(state)
        getgenv().AutoDaysAutoCookEnabled = state
    end
})

task.spawn(function()
    while true do
        if getgenv().AutoDaysAutoCookEnabled then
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
                                pcall(function()
                                    if remotes and remotes:FindFirstChild("RequestStartDraggingItem") then
                                        remotes.RequestStartDraggingItem:FireServer(item)
                                    end
                                    task.wait(0.05)
                                    item:SetPrimaryPartCFrame(CFrame.new(campfireDropPos))
                                    task.wait(0.05)
                                    if remotes and remotes:FindFirstChild("StopDraggingItem") then
                                        remotes.StopDraggingItem:FireServer(item)
                                    end
                                end)
                            end
                        end
                    end
                end
            end
        end
        task.wait(2.5)
    end
end)




-----------------------------------------------------------------
-- TAB TIÊU DIỆT QUÁI (KILL ALL)
-----------------------------------------------------------------
Tabs.KillAll:Section({ Title = "Tự Động Đánh Quanh Người" })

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
    local remotes = ReplicatedStorage:FindFirstChild("RemoteEvents")
    local equipRem = remotes and remotes:FindFirstChild("EquipItemHandle")
    if tool and equipRem then
        pcall(function() equipRem:FireServer("FireAllClients", tool) end)
    end
end

Tabs.KillAll:Toggle({
    Title = "Tự Động Đánh Quanh Người (Kill Aura)",
    Default = false,
    Callback = function(state)
        getgenv().KillAuraActive = state
    end
})

Tabs.KillAll:Slider({
    Title = "Phạm Vi Kill Aura",
    Step = 1,
    Value = {Min = 10, Max = 150, Default = 100},
    Callback = function(val)
        getgenv().KillAuraRadius = tonumber(val)
    end
})

task.spawn(function()
    while true do
        if getgenv().KillAuraActive then
            local character = LocalPlayer.Character
            local hrp = character and character:FindFirstChild("HumanoidRootPart")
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
                                pcall(function()
                                    dmgRemote:InvokeServer(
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
        task.wait(0.1)
    end
end)






-----------------------------------------------------------------
-- TAB TIỆN ÍCH
-----------------------------------------------------------------
Tabs.Misc:Section({ Title = "Chỉ Số & Hiển Thị" })

getgenv().speedEnabled = false
getgenv().speedValue = 28
Tabs.Misc:Toggle({
    Title = "Tăng Tốc Chạy",
    Default = false,
    Callback = function(v)
        getgenv().speedEnabled = v
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChild("Humanoid")
        if hum then hum.WalkSpeed = v and getgenv().speedValue or 16 end
    end
})
Tabs.Misc:Slider({
    Title = "Tốc Độ Chạy",
    Value = {Min = 16, Max = 600, Default = 28},
    Step = 1,
    Callback = function(val)
        getgenv().speedValue = val
        if getgenv().speedEnabled then
            local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid")
            if hum then hum.WalkSpeed = val end
        end
    end
})

getgenv().jpEnabled = false
getgenv().jpValue = 60

Tabs.Misc:Toggle({
    Title = "Tăng Lực Nhảy",
    Default = false,
    Callback = function(v)
        getgenv().jpEnabled = v
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChild("Humanoid")
        if hum then
            hum.JumpPower = v and getgenv().jpValue or 50
        end
    end
})

Tabs.Misc:Slider({
    Title = "Sức Nhảy",
    Value = {Min = 50, Max = 300, Default = 60},
    Step = 1,
    Callback = function(val)
        getgenv().jpValue = val
        if getgenv().jpEnabled then
            local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid")
            if hum then
                hum.JumpPower = val
            end
        end
    end
})

local fullbrightActive = false
local fullbrightThread

Tabs.Misc:Toggle({
    Title = "Sáng Toàn Bản Đồ (Fullbright)",
    Default = false,
    Callback = function(state)
        fullbrightActive = state

        if state then
            fullbrightThread = task.spawn(function()
                local Lighting = game:GetService("Lighting")
                while fullbrightActive do
                    Lighting.Ambient = Color3.new(1, 1, 1)
                    Lighting.Brightness = 10
                    Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
                    Lighting.ClockTime = 12
                    task.wait(10)
                end
            end)
        else
            fullbrightActive = false
        end
    end
})


local Noclip_Mingle = false

Tabs.Misc:Toggle({
    Title = "Đi Xuyên Tường (Noclip)",
    Default = false,
    Callback = function(state)
        Noclip_Mingle = state
        if not state and LocalPlayer and LocalPlayer.Character then
            for _, part in pairs(LocalPlayer.Character:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = true
                end
            end
        end
    end
})

RunService.Stepped:Connect(function()
    if Noclip_Mingle then
        if LocalPlayer and LocalPlayer.Character then
            for _, part in pairs(LocalPlayer.Character:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = false
                end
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
            16, Vector2.new(Camera.ViewportSize.X-100, 10), Color3.fromRGB(0,255,0), false, true, showFPS
        msText.Size, msText.Position, msText.Color, msText.Center, msText.Outline, msText.Visible =
            16, Vector2.new(Camera.ViewportSize.X-100, 30), Color3.fromRGB(0,255,0), false, true, showPing
    end
end)

local fpsCounter, fpsLastUpdate = 0, tick()

RunService.RenderStepped:Connect(function()
    fpsCounter += 1
    if tick() - fpsLastUpdate >= 1 then
        if fpsText then
            if showFPS then
                fpsText.Text = "FPS: " .. tostring(fpsCounter)
                fpsText.Visible = true
            else
                fpsText.Visible = false
            end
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

Tabs.Misc:Toggle({Title = "Hiện FPS", Default = true, Callback = function(val) showFPS = val; if fpsText then fpsText.Visible = val end end})
Tabs.Misc:Toggle({Title = "Hiện Ping (ms)", Default = true, Callback = function(val) showPing = val; if msText then msText.Visible = val end end})

Tabs.Misc:Button({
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
            local terrain = workspace:FindFirstChildOfClass("Terrain")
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
            for _, part in ipairs(workspace:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CastShadow = false
                end
            end
        end)
        print("✅ Hoàng Kim Moder: Đã bật chế độ Tăng FPS!")
    end
})

-----------------------------------------------------------------
-- TAB ĐỊNH VỊ (ESP)
-----------------------------------------------------------------
Tabs.Esp:Section({ Title = "Hiển Thị Định Vị Vật Thể" })

local function createESPLabel(parent)
    if parent:FindFirstChild("ESP_Label") then return end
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
end

local function createESPHighlight(item)
    if item:FindFirstChild("Highlight") then return end
    local highlight = Instance.new("Highlight")
    highlight.Name = "Highlight"
    highlight.Parent = item
    highlight.Adornee = item
    highlight.FillTransparency = 0.5
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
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
end

local function removeESP(item)
    if item:FindFirstChild("Highlight") then
        item.Highlight:Destroy()
    end
    if item:FindFirstChild("ESP_Label") then
        item.ESP_Label:Destroy()
    end
end

local function ESPisFood(item)
    return item:GetAttribute("RestoreHunger")
end
local function ESPisScrappable(item)
    return item:GetAttribute("Scrappable")
end
local function ESPisFuel(item)
    return item:GetAttribute("BurnFuel")
end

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
    local itemsFolder = workspace:FindFirstChild("Items")
    local charsFolder = workspace:FindFirstChild("Characters")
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

Tabs.Esp:Toggle({
    Title = "Định Vị Hồi Máu",
    Default = false,
    Callback = function(state)
        toggleCategoryESP("Health", state)
    end
})
Tabs.Esp:Toggle({
    Title = "Định Vị Nhiên Liệu",
    Default = false,
    Callback = function(state)
        toggleCategoryESP("Fuel", state, ESPisFuel)
    end
})
Tabs.Esp:Toggle({
    Title = "Định Vị Thức Ăn",
    Default = false,
    Callback = function(state)
        toggleCategoryESP("Food", state, ESPisFood)
    end
})
Tabs.Esp:Toggle({
    Title = "Định Vị Phế Liệu",
    Default = false,
    Callback = function(state)
        toggleCategoryESP("Scrappable", state, ESPisScrappable)
    end
})
Tabs.Esp:Toggle({
    Title = "Định Vị Vật Phẩm Khác",
    Default = false,
    Callback = function(state)
        toggleCategoryESP("Other", state)
    end
})





Tabs.Credits:Section({ Title = "Thông Tin Tác Giả" })

Tabs.Credits:Divider()

Tabs.Credits:Button({
    Title = "SAO CHÉP THÔNG TIN HOÀNG KIM MODER",
    Description = "Nhấn để sao chép tên tác giả Hoàng Kim Moder",
    Callback = function()
        if setclipboard then
            setclipboard("Hoàng Kim Moder")
        end
        WindUI:Notify({
            Title = "Đã Sao Chép!",
            Content = "Đã sao chép thông tin Hoàng Kim Moder vào bộ nhớ tạm.",
            Duration = 3,
        })
    end,
})

Tabs.Credits:Divider()

Tabs.Credits:Paragraph({
    Title = "GIỚI THIỆU HOÀNG KIM MODER",
    Desc = "Bản mod được Việt hoá và phát triển bởi Hoàng Kim Moder. Chúc bạn trải nghiệm game mượt mà và vui vẻ!",
    Color = "Green",
    Locked = false,
})