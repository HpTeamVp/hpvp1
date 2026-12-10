local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualInputManager = game:GetService("VirtualInputManager")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")

local Window = WindUI:CreateWindow({
    Folder = "Speed Scripts VN",
    Title = "SPEED SCRIPTS (Việt Hóa)",
    Icon = "star",
    Author = "SPEED",
    Theme = "Dark",
    Size = UDim2.fromOffset(500, 350),
    HasOutline = true,
})

Window:EditOpenButton({
    Title = "Mở Menu SPEED SCRIPTS",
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
    Hitbox = Window:Tab({ Title = "Hitbox", Icon = "target" }),
    AutoDays = Window:Tab({ Title = "Tự Động Farm", Icon = "sun" }),
    KillAll = Window:Tab({ Title = "Diệt Quái", Icon = "skull" }),
    Misc = Window:Tab({ Title = "Tiện Ích", Icon = "gift" }),
    Esp = Window:Tab({ Title = "Hiển Thị (ESP)", Icon = "eye" }),
    Credits = Window:Tab({ Title = "Thông Tin", Icon = "award" })
}

local traderPos = Vector3.new(-37.08, 6.98, -16.33)
local itemsFolder = Workspace:WaitForChild("Items")
local charactersFolder = Workspace:WaitForChild("Characters")
local remoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")

local function getHRP()
    local char = LocalPlayer.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function getItemPart(item)
    if not item then return nil end
    if item:IsA("BasePart") then return item end
    if item:IsA("Model") then
        local part = item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart") or item:FindFirstChild("Handle")
        if part and not item.PrimaryPart then
            pcall(function() item.PrimaryPart = part end)
        end
        return part
    end
    return item:FindFirstChildWhichIsA("BasePart")
end

local function getItemPosition(item)
    local part = getItemPart(item)
    return part and part.Position or nil
end

local function dragItemToPosition(item, targetPos)
    local part = getItemPart(item)
    if not part then return end
    pcall(function()
        remoteEvents.RequestStartDraggingItem:FireServer(item)
        task.wait(0.05)
        if item:IsA("Model") then
            item:PivotTo(CFrame.new(targetPos))
        else
            part.CFrame = CFrame.new(targetPos)
        end
        task.wait(0.05)
        remoteEvents.StopDraggingItem:FireServer(item)
    end)
end

-- =================================================================
-- TAB CHÍNH (MAIN)
-- =================================================================
Tabs.Main:Section({ Title = "Farm Gỗ (Cầm Rìu Trên Tay)" })

Tabs.Main:Button({
    Title = "Tự Động Chặt Cây / Gỗ",
    Callback = function()
        local ok, err = pcall(function()
            loadstring(game:HttpGet("https://raw.githubusercontent.com/ewiuy438/treefarm.github.io/refs/heads/main/ere.lua"))()
        end)
        if not ok then
            WindUI:Notify({ Title = "Lỗi", Content = "Không tải được script farm gỗ.", Duration = 3 })
        end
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
    local requestPlant = remoteEvents:WaitForChild("RequestPlantItem")
    while true do
        if getgenv().AutoPlantSaplings then
            for _, item in ipairs(itemsFolder:GetChildren()) do
                if not getgenv().AutoPlantSaplings then break end
                if item.Name == "Sapling" then
                    local part = getItemPart(item)
                    if part then
                        pcall(function()
                            remoteEvents.RequestStartDraggingItem:FireServer(item)
                            task.wait(0.1)
                            requestPlant:InvokeServer(item, part.Position)
                        end)
                    end
                end
            end
        end
        task.wait(1)
    end
end)

Tabs.Main:Divider()
Tabs.Main:Section({ Title = "Tự Động Đổ Nhiên Liệu Lửa Trại" })

local CAMPFIRE_FUEL_DISPLAY = {
    ["Gỗ (Log)"] = "Log",
    ["Than (Coal)"] = "Coal",
    ["Can Nhiên Liệu (Fuel Canister)"] = "Fuel Canister",
    ["Thùng Dầu (Oil Barrel)"] = "Oil Barrel",
    ["Nhiên Liệu Sinh Học (Biofuel)"] = "Biofuel"
}
local CAMPFIRE_FUEL_KEYS = {
    "Gỗ (Log)",
    "Than (Coal)",
    "Can Nhiên Liệu (Fuel Canister)",
    "Thùng Dầu (Oil Barrel)",
    "Nhiên Liệu Sinh Học (Biofuel)"
}

getgenv().AutoFuelCampfireList = {}
getgenv().AutoFuelCampfireOn = false

Tabs.Main:Dropdown({
    Title = "Chọn Nhiên Liệu Đổ Vào Lửa Trại",
    Values = CAMPFIRE_FUEL_KEYS,
    Value = {},
    Multi = true,
    AllowNone = true,
    Callback = function(selected)
        getgenv().AutoFuelCampfireList = {}
        for _, label in ipairs(selected) do
            local rawName = CAMPFIRE_FUEL_DISPLAY[label]
            if rawName then
                getgenv().AutoFuelCampfireList[rawName] = true
            end
        end
    end
})

Tabs.Main:Toggle({
    Title = "Bật Tự Động Đổ Nhiên Liệu",
    Default = false,
    Callback = function(state)
        getgenv().AutoFuelCampfireOn = state
    end
})

local campfireDropPos = Vector3.new(0, 19, 0)

task.spawn(function()
    while true do
        if getgenv().AutoFuelCampfireOn then
            for itemName, enabled in pairs(getgenv().AutoFuelCampfireList) do
                if enabled then
                    for _, item in ipairs(itemsFolder:GetChildren()) do
                        if not getgenv().AutoFuelCampfireOn then break end
                        if item.Name == itemName then
                            dragItemToPosition(item, campfireDropPos)
                        end
                    end
                end
            end
        end
        task.wait(2)
    end
end)

Tabs.Main:Divider()
Tabs.Main:Section({ Title = "Tự Động Nghiền Phế Liệu" })

local COMPRESS_DISPLAY = {
    ["Bu Lông (Bolt)"] = "Bolt",
    ["Tấm Kim Loại (Sheet Metal)"] = "Sheet Metal",
    ["Rác UFO (UFO Junk)"] = "UFO Junk",
    ["Linh Kiện UFO (UFO Component)"] = "UFO Component",
    ["Mảnh Vỡ UFO (UFO Scrap)"] = "UFO Scrap",
    ["Quạt Hỏng (Broken Fan)"] = "Broken Fan",
    ["Gỗ (Log)"] = "Log",
    ["Radio Hỏng (Broken Radio)"] = "Broken Radio",
    ["Lò Vi Sóng Hỏng (Broken Microwave)"] = "Broken Microwave",
    ["Lốp Xe (Tyre)"] = "Tyre",
    ["Ghế Kim Loại (Metal Chair)"] = "Metal Chair",
    ["Động Cơ Xe Cũ (Old Car Engine)"] = "Old Car Engine",
    ["Máy Giặt (Washing Machine)"] = "Washing Machine",
    ["Thí Nghiệm Giáo Phái (Cultist Experiment)"] = "Cultist Experiment",
    ["Nguyên Mẫu Giáo Phái (Cultist Prototype)"] = "Cultist Prototype"
}
local COMPRESS_KEYS = {
    "Bu Lông (Bolt)",
    "Tấm Kim Loại (Sheet Metal)",
    "Rác UFO (UFO Junk)",
    "Linh Kiện UFO (UFO Component)",
    "Mảnh Vỡ UFO (UFO Scrap)",
    "Quạt Hỏng (Broken Fan)",
    "Gỗ (Log)",
    "Radio Hỏng (Broken Radio)",
    "Lò Vi Sóng Hỏng (Broken Microwave)",
    "Lốp Xe (Tyre)",
    "Ghế Kim Loại (Metal Chair)",
    "Động Cơ Xe Cũ (Old Car Engine)",
    "Máy Giặt (Washing Machine)",
    "Thí Nghiệm Giáo Phái (Cultist Experiment)",
    "Nguyên Mẫu Giáo Phái (Cultist Prototype)"
}

getgenv().AutoWoodCompressList = {}
getgenv().AutoWoodCompressOn = false
local woodCutterPos = Vector3.new(21.15, 19, -6.12)

Tabs.Main:Dropdown({
    Title = "Chọn Vật Phẩm Đưa Vào Máy Nghiền",
    Values = COMPRESS_KEYS,
    Value = {},
    Multi = true,
    AllowNone = true,
    Callback = function(selected)
        getgenv().AutoWoodCompressList = {}
        for _, label in ipairs(selected) do
            local rawName = COMPRESS_DISPLAY[label]
            if rawName then
                getgenv().AutoWoodCompressList[rawName] = true
            end
        end
    end
})

Tabs.Main:Toggle({
    Title = "Bật Tự Động Nghiền Vật Phẩm",
    Default = false,
    Callback = function(state)
        getgenv().AutoWoodCompressOn = state
    end
})

task.spawn(function()
    while true do
        if getgenv().AutoWoodCompressOn then
            for itemName, enabled in pairs(getgenv().AutoWoodCompressList) do
                if enabled then
                    for _, item in ipairs(itemsFolder:GetChildren()) do
                        if not getgenv().AutoWoodCompressOn then break end
                        if item.Name == itemName then
                            dragItemToPosition(item, woodCutterPos)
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

local FOOD_DISPLAY = {
    ["Cà Rốt (Carrot)"] = "Carrot",
    ["Táo (Apple)"] = "Apple",
    ["Quả Mọng (Berry)"] = "Berry",
    ["Ngô (Corn)"] = "Corn",
    ["Bí Ngô (Pumpkin)"] = "Pumpkin",
    ["Ớt (Chili)"] = "Chili",
    ["Súp Hầm (Stew)"] = "Stew",
    ["Súp Thịnh Soạn (Hearty Stew)"] = "Hearty Stew",
    ["Bánh Mì Kẹp Thịt? (Meat? Sandwich)"] = "Meat? Sandwich"
}
local FOOD_KEYS = {
    "Cà Rốt (Carrot)",
    "Táo (Apple)",
    "Quả Mọng (Berry)",
    "Ngô (Corn)",
    "Bí Ngô (Pumpkin)",
    "Ớt (Chili)",
    "Súp Hầm (Stew)",
    "Súp Thịnh Soạn (Hearty Stew)",
    "Bánh Mì Kẹp Thịt? (Meat? Sandwich)"
}

getgenv().autoConsumeList = {}
local AUTO_CONSUME_ENABLED = false
local MAX_ITEM_DISTANCE = 200
local RequestConsumeItem = remoteEvents:WaitForChild("RequestConsumeItem")

local function consume(item)
    pcall(function()
        RequestConsumeItem:InvokeServer(item)
    end)
end

local function findNearestFoodItem()
    local rootPart = getHRP()
    if not rootPart then return nil end
    local closestItem, closestDistance = nil, math.huge
    for _, item in ipairs(itemsFolder:GetChildren()) do
        if getgenv().autoConsumeList[item.Name] then
            local pos = getItemPosition(item)
            if pos then
                local distance = (rootPart.Position - pos).Magnitude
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

Tabs.Main:Dropdown({
    Title = "Chọn Thức Ăn Tự Động Ăn",
    Values = FOOD_KEYS,
    Value = {},
    Multi = true,
    AllowNone = true,
    Callback = function(selected)
        getgenv().autoConsumeList = {}
        for _, label in ipairs(selected) do
            local rawName = FOOD_DISPLAY[label]
            if rawName then
                getgenv().autoConsumeList[rawName] = true
            end
        end
    end
})

Tabs.Main:Toggle({
    Title = "Bật Tự Động Ăn",
    Default = false,
    Callback = function(state)
        AUTO_CONSUME_ENABLED = state
    end
})

-- ----- TỰ ĐỘNG NHẶT ĐỒ VÀO TÚI (AUTO COLLECT) -----
local COLLECT_DISPLAY = {
    ["Cà Rốt (Carrot)"] = "Carrot",
    ["Táo (Apple)"] = "Apple",
    ["Quả Mọng (Berry)"] = "Berry",
    ["Bánh Ngọt (Cake)"] = "Cake",
    ["Bí Ngô (Pumpkin)"] = "Pumpkin",
    ["Ngô (Corn)"] = "Corn",
    ["Sườn (Ribs)"] = "Ribs",
    ["Bánh Mì Kẹp Thịt? (Meat? Sandwich)"] = "Meat? Sandwich",
    ["Can Nhiên Liệu (Fuel Canister)"] = "Fuel Canister",
    ["Than (Coal)"] = "Coal",
    ["Cây Non (Sapling)"] = "Sapling",
    ["Gỗ (Log)"] = "Log",
    ["Thùng Dầu (Oil Barrel)"] = "Oil Barrel",
    ["Nhiên Liệu Sinh Học (Biofuel)"] = "Biofuel",
    ["Xác Sói Đầu Đàn (Alpha Wolf Corpse)"] = "Alpha Wolf Corpse",
    ["Xác Sói (Wolf Corpse)"] = "Wolf Corpse",
    ["Rác UFO (UFO Junk)"] = "UFO Junk",
    ["Tấm Kim Loại (Sheet Metal)"] = "Sheet Metal",
    ["Bu Lông (Bolt)"] = "Bolt",
    ["Quạt Hỏng (Broken Fan)"] = "Broken Fan",
    ["Linh Kiện UFO (UFO Component)"] = "UFO Component",
    ["Radio Hỏng (Broken Radio)"] = "Broken Radio",
    ["Lốp Xe (Tyre)"] = "Tyre",
    ["Lò Vi Sóng Hỏng (Broken Microwave)"] = "Broken Microwave",
    ["Động Cơ Xe Cũ (Old Car Engine)"] = "Old Car Engine",
    ["Ghế Kim Loại (Metal Chair)"] = "Metal Chair",
    ["Nguyên Mẫu Giáo Phái (Cultist Prototype)"] = "Cultist Prototype",
    ["Thí Nghiệm Giáo Phái (Cultist Experiment)"] = "Cultist Experiment",
    ["Máy Giặt (Washing Machine)"] = "Washing Machine",
    ["Mảnh Vỡ UFO (UFO Scrap)"] = "UFO Scrap",
    ["Băng Gạc (Bandage)"] = "Bandage",
    ["Đạn Súng Lục (Revolver Ammo)"] = "Revolver Ammo",
    ["Đứa Trẻ Lạc (Lost Child)"] = "Lost Child",
    ["Rương Vật Phẩm (Item Chest)"] = "Item Chest",
    ["Đạn Súng Trường (Rifle Ammo)"] = "Rifle Ammo",
    ["Súng Trường (Rifle)"] = "Rifle"
}

local COLLECT_KEYS = {
    "Cà Rốt (Carrot)", "Táo (Apple)", "Quả Mọng (Berry)", "Bánh Ngọt (Cake)", "Bí Ngô (Pumpkin)",
    "Ngô (Corn)", "Sườn (Ribs)", "Bánh Mì Kẹp Thịt? (Meat? Sandwich)", "Can Nhiên Liệu (Fuel Canister)",
    "Than (Coal)", "Cây Non (Sapling)", "Gỗ (Log)", "Thùng Dầu (Oil Barrel)", "Nhiên Liệu Sinh Học (Biofuel)",
    "Xác Sói Đầu Đàn (Alpha Wolf Corpse)", "Xác Sói (Wolf Corpse)", "Rác UFO (UFO Junk)",
    "Tấm Kim Loại (Sheet Metal)", "Bu Lông (Bolt)", "Quạt Hỏng (Broken Fan)", "Linh Kiện UFO (UFO Component)",
    "Radio Hỏng (Broken Radio)", "Lốp Xe (Tyre)", "Lò Vi Sóng Hỏng (Broken Microwave)",
    "Động Cơ Xe Cũ (Old Car Engine)", "Ghế Kim Loại (Metal Chair)", "Nguyên Mẫu Giáo Phái (Cultist Prototype)",
    "Thí Nghiệm Giáo Phái (Cultist Experiment)", "Máy Giặt (Washing Machine)", "Mảnh Vỡ UFO (UFO Scrap)",
    "Băng Gạc (Bandage)", "Đạn Súng Lục (Revolver Ammo)", "Đứa Trẻ Lạc (Lost Child)",
    "Rương Vật Phẩm (Item Chest)", "Đạn Súng Trường (Rifle Ammo)", "Súng Trường (Rifle)"
}

local collectToggles_AutoCollect = {}
local RequestBagStoreItem = remoteEvents:WaitForChild("RequestBagStoreItem")

local function getSack()
    local inv = LocalPlayer:FindFirstChild("Inventory")
    if not inv then return nil end
    return inv:FindFirstChild("Old Sack") or inv:FindFirstChild("Good Sack") or inv:FindFirstChild("Giant Sack")
end

local function storeItem(item)
    local sack = getSack()
    if not sack then return end
    pcall(function()
        RequestBagStoreItem:InvokeServer(sack, item)
    end)
end

local function findNearestItem()
    local rootPart = getHRP()
    if not rootPart then return nil end
    local closestItem, closestDistance = nil, math.huge
    for _, item in ipairs(itemsFolder:GetChildren()) do
        if collectToggles_AutoCollect[item.Name] then
            local pos = getItemPosition(item)
            if pos then
                local distance = (rootPart.Position - pos).Magnitude
                if distance < closestDistance and distance <= MAX_ITEM_DISTANCE then
                    closestItem = item
                    closestDistance = distance
                end
            end
        end
    end
    return closestItem
end

local AUTO_COLLECT_ENABLED = false

task.spawn(function()
    while true do
        if AUTO_COLLECT_ENABLED then
            local item = findNearestItem()
            if item then
                storeItem(item)
            end
        end
        task.wait(0.3)
    end
end)

Tabs.Main:Divider()
Tabs.Main:Section({ Title = "Tự Động Nhặt Vào Túi" })

Tabs.Main:Dropdown({
    Title = "Chọn Vật Phẩm Tự Động Nhặt",
    Values = COLLECT_KEYS,
    Value = {},
    Multi = true,
    AllowNone = true,
    Callback = function(selected)
        collectToggles_AutoCollect = {}
        for _, label in ipairs(selected) do
            local rawName = COLLECT_DISPLAY[label]
            if rawName then
                collectToggles_AutoCollect[rawName] = true
            end
        end
    end
})

Tabs.Main:Toggle({
    Title = "Bật Tự Động Nhặt Vật Phẩm",
    Default = false,
    Callback = function(state)
        AUTO_COLLECT_ENABLED = state
    end
})

-- =================================================================
-- TAB DỊCH CHUYỂN (TELEPORT)
-- =================================================================
Tabs.Teleport:Button({
    Title = "Dịch Chuyển Về Trại (Camp)",
    Callback = function()
        local hrp = getHRP()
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

Tabs.Teleport:Button({
    Title = "Dịch Chuyển Tới Thương Nhân (Trader)",
    Callback = function()
        local hrp = getHRP()
        if hrp then
            hrp.CFrame = CFrame.new(Vector3.new(-37.08, 3.98, -16.33))
        end
    end
})

Tabs.Teleport:Button({
    Title = "Dịch Chuyển Tới Cây Ngẫu Nhiên",
    Callback = function()
        local hrp = getHRP()
        if not hrp then return end
        local map = Workspace:FindFirstChild("Map")
        if not map then return end
        local foliage = map:FindFirstChild("Foliage") or map:FindFirstChild("Landmarks")
        if not foliage then return end
        local trees = {}
        for _, obj in ipairs(foliage:GetChildren()) do
            if obj.Name == "Small Tree" and obj:IsA("Model") then
                local trunk = obj:FindFirstChild("Trunk") or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
                if trunk then
                    table.insert(trees, trunk)
                end
            end
        end
        if #trees > 0 then
            local trunk = trees[math.random(1, #trees)]
            local treeCFrame = trunk.CFrame
            local targetPosition = treeCFrame.Position + treeCFrame.RightVector * 3
            hrp.CFrame = CFrame.new(targetPosition)
        else
            WindUI:Notify({ Title = "Thông Báo", Content = "Không tìm thấy cây phù hợp.", Duration = 2 })
        end
    end
})

Tabs.Teleport:Button({
    Title = "Dịch Chuyển Tới Đe Rèn (Anvil)",
    Callback = function()
        local hrp = getHRP()
        if not hrp then return end
        local map = Workspace:FindFirstChild("Map")
        local landmarks = map and map:FindFirstChild("Landmarks")
        local workshop = landmarks and landmarks:FindFirstChild("ToolWorkshop")
        local building = workshop and workshop:FindFirstChild("Building")
        if not building then
            WindUI:Notify({ Title = "Lỗi", Content = "Chưa tìm thấy xưởng rèn (ToolWorkshop).", Duration = 2 })
            return
        end

        local anvilTarget = building:FindFirstChild("Anvil", true) or building:GetChildren()[13]
        if anvilTarget then
            if anvilTarget:IsA("BasePart") then
                hrp.CFrame = anvilTarget.CFrame + Vector3.new(0, 3, 0)
            elseif anvilTarget:FindFirstChild("Union") then
                hrp.CFrame = anvilTarget.Union.CFrame + Vector3.new(0, 3, 0)
            elseif anvilTarget:IsA("Model") then
                hrp.CFrame = anvilTarget:GetPivot() + Vector3.new(0, 3, 0)
            end
        end
    end
})

Tabs.Teleport:Button({
    Title = "Dịch Chuyển Tới Pháo Đài (Stronghold)",
    Callback = function()
        local hrp = getHRP()
        if not hrp then return end
        local map = Workspace:FindFirstChild("Map")
        local landmarks = map and map:FindFirstChild("Landmarks")
        local stronghold = landmarks and landmarks:FindFirstChild("Stronghold")
        local building = stronghold and stronghold:FindFirstChild("Building")
        local sign = building and building:FindFirstChild("Sign")
        local target = sign and sign:FindFirstChild("ScaledModel") or stronghold
        if target then
            hrp.CFrame = target:GetPivot() + Vector3.new(0, 3, 0)
        else
            WindUI:Notify({ Title = "Lỗi", Content = "Chưa tìm thấy Pháo Đài (Stronghold).", Duration = 2 })
        end
    end
})

-- =================================================================
-- TAB KÉO VẬT PHẨM (BRING ITEMS)
-- =================================================================
local autoOpenChests = false

Tabs.Bring:Toggle({
    Title = "Tự Động Mở Tất Cả Rương",
    Default = false,
    Callback = function(state)
        autoOpenChests = state
    end
})

task.spawn(function()
    while true do
        if autoOpenChests then
            for _, chest in ipairs(itemsFolder:GetChildren()) do
                if not autoOpenChests then break end
                if chest:IsA("Model") and chest.Name:match("^Item Chest%d*$") then
                    local prompt = chest:FindFirstChildWhichIsA("ProximityPrompt", true)
                    if prompt and fireproximityprompt then
                        pcall(function()
                            fireproximityprompt(prompt, 3)
                        end)
                    end
                end
            end
        end
        task.wait(2)
    end
end)

local BRING_OPTIONS = {
    "Kéo Tất Cả Vật Phẩm",
    "Tự Động Nấu Thịt (Đưa Về Lửa)",
    "Kéo Gỗ (Logs)",
    "Kéo Đứa Trẻ Lạc (Lost Child)",
    "Súng Lục (Revolver)",
    "Súng Trường (Rifle)",
    "Đạn Súng Trường (Rifle Ammo)",
    "Đạn Súng Lục (Revolver Ammo)",
    "Kiếm Katana",
    "Cưa Máy (Chainsaw)",
    "Chùy Gai (Morningstar)",
    "Shotgun Chiến Thuật (Tactical Shotgun)",
    "Phi Tiêu Kunai",
    "Khiên Chống Bạo Động (Riot Shield)",
    "Giáo (Spear)",
    "Rìu Tốt (Good Axe)",
    "Rìu Mạnh (Strong Axe)",
    "Giáp Da (Leather Armor)",
    "Giáp Sắt (Iron Armor)",
    "Giáp Gai (Thorn Armor)",
    "Chồng Xu (Coin Stack)",
    "Băng Gạc (Bandage)",
    "Bộ Cứu Thương (Medkit)",
    "Túi Tốt (Good Sack)",
    "Túi Khổng Lồ (Giant Sack)",
    "Động Cơ Xe (Car Engine)",
    "Quạt Hỏng (Broken Fan)",
    "Radio Hỏng (Broken Radio)",
    "Tấm Kim Loại (Sheet Metal)",
    "Lốp Xe (Tyre)",
    "Than (Coal)",
    "Can Nhiên Liệu (Fuel Canister)",
    "Nhiên Liệu Sinh Học (Biofuel)",
    "Thùng Dầu (Oil Barrel)",
    "Da Sói (Wolf Pelt)",
    "Da Sói Đầu Đàn (Alpha Wolf Pelt)",
    "Da Gấu (Bear Pelt)",
    "Ngọc Giáo Phái (Cultist Gem)",
    "Nguyên Mẫu Giáo Phái (Cultist Prototype)",
    "Thí Nghiệm Giáo Phái (Cultist Experiment)",
    "Đèn Pin Cũ (Old Flashlight)",
    "Đèn Pin Mạnh (Strong Flashlight)",
    "Chân Thỏ (Rabbit Foot)",
    "Rìu Băng (Ice Axe)",
    "Sườn (Ribs)",
    "Kiếm Băng (Ice Sword)",
    "Kiếm Laser (Laser Sword)",
    "Phi Tiêu Băng (Frozen Shuriken)",
    "Cầu Tuyết (Snowball)",
    "Súng Tia (Ray Gun)",
    "Pháo Laser (Laser Cannon)",
    "Giáp Người Ngoài Hành Tinh (Alien Armor)",
    "Rác UFO (UFO Junk)",
    "Linh Kiện UFO (UFO Component)",
    "Mảnh Vỡ UFO (UFO Scrap)",
    "Ngọc Rừng (Forest Gem)",
    "Da Cáo Bắc Cực (Arctic Fox Pelt)"
}

local BRING_CALLBACKS = {}

BRING_CALLBACKS["Kéo Tất Cả Vật Phẩm"] = function()
    local root = getHRP()
    if not root then return end
    for _, item in ipairs(itemsFolder:GetChildren()) do
        local part = getItemPart(item)
        if part then
            part.CFrame = root.CFrame + Vector3.new(0, 3, 0)
        end
    end
end

BRING_CALLBACKS["Tự Động Nấu Thịt (Đưa Về Lửa)"] = function()
    local campfirePos = Vector3.new(1.87, 4.33, -3.67)
    for _, item in ipairs(itemsFolder:GetChildren()) do
        if item:IsA("Model") or item:IsA("BasePart") then
            if item.Name:lower():find("meat") then
                local part = getItemPart(item)
                if part then
                    part.CFrame = CFrame.new(campfirePos + Vector3.new(math.random(-2, 2), 0.5, math.random(-2, 2)))
                end
            end
        end
    end
end

BRING_CALLBACKS["Kéo Gỗ (Logs)"] = function()
    local root = getHRP()
    if not root then return end
    for _, item in ipairs(itemsFolder:GetChildren()) do
        if item.Name:lower():find("log") then
            local part = getItemPart(item)
            if part then
                part.CFrame = root.CFrame * CFrame.new(math.random(-5, 5), 0, math.random(-5, 5))
            end
        end
    end
end

BRING_CALLBACKS["Kéo Đứa Trẻ Lạc (Lost Child)"] = function()
    local root = getHRP()
    if not root then return end
    for _, model in ipairs(Workspace:GetDescendants()) do
        if model:IsA("Model") and model.Name:lower():find("lost") and model:FindFirstChild("HumanoidRootPart") then
            model:PivotTo(root.CFrame + Vector3.new(0, 2, 0))
        end
    end
end

local function bringByName(keyword)
    local root = getHRP()
    if not root then return end
    for _, item in ipairs(itemsFolder:GetChildren()) do
        if item.Name:lower():find(keyword, 1, true) then
            local part = getItemPart(item)
            if part then
                part.CFrame = root.CFrame + Vector3.new(0, 2, 0)
            end
        end
    end
end

local BY_NAME_LIST = {
    ["Súng Lục (Revolver)"] = "revolver",
    ["Súng Trường (Rifle)"] = "rifle",
    ["Đạn Súng Trường (Rifle Ammo)"] = "rifle ammo",
    ["Đạn Súng Lục (Revolver Ammo)"] = "revolver ammo",
    ["Kiếm Katana"] = "katana",
    ["Cưa Máy (Chainsaw)"] = "chainsaw",
    ["Chùy Gai (Morningstar)"] = "morningstar",
    ["Shotgun Chiến Thuật (Tactical Shotgun)"] = "tactical shotgun",
    ["Phi Tiêu Kunai"] = "kunai",
    ["Khiên Chống Bạo Động (Riot Shield)"] = "riot shield",
    ["Giáo (Spear)"] = "spear",
    ["Rìu Tốt (Good Axe)"] = "good axe",
    ["Rìu Mạnh (Strong Axe)"] = "strong axe",
    ["Giáp Da (Leather Armor)"] = "leather armor",
    ["Giáp Sắt (Iron Armor)"] = "iron armor",
    ["Giáp Gai (Thorn Armor)"] = "thorn armor",
    ["Chồng Xu (Coin Stack)"] = "coin stack",
    ["Băng Gạc (Bandage)"] = "bandage",
    ["Bộ Cứu Thương (Medkit)"] = "medkit",
    ["Túi Tốt (Good Sack)"] = "good sack",
    ["Túi Khổng Lồ (Giant Sack)"] = "giant sack",
    ["Động Cơ Xe (Car Engine)"] = "car engine",
    ["Quạt Hỏng (Broken Fan)"] = "broken fan",
    ["Radio Hỏng (Broken Radio)"] = "broken radio",
    ["Tấm Kim Loại (Sheet Metal)"] = "sheet metal",
    ["Lốp Xe (Tyre)"] = "tyre",
    ["Than (Coal)"] = "coal",
    ["Can Nhiên Liệu (Fuel Canister)"] = "fuel canister",
    ["Nhiên Liệu Sinh Học (Biofuel)"] = "biofuel",
    ["Thùng Dầu (Oil Barrel)"] = "oil barrel",
    ["Da Sói (Wolf Pelt)"] = "wolf pelt",
    ["Da Sói Đầu Đàn (Alpha Wolf Pelt)"] = "alpha wolf pelt",
    ["Da Gấu (Bear Pelt)"] = "bear pelt",
    ["Ngọc Giáo Phái (Cultist Gem)"] = "cultist gem",
    ["Nguyên Mẫu Giáo Phái (Cultist Prototype)"] = "cultist prototype",
    ["Thí Nghiệm Giáo Phái (Cultist Experiment)"] = "cultist experiment",
    ["Đèn Pin Cũ (Old Flashlight)"] = "old flashlight",
    ["Đèn Pin Mạnh (Strong Flashlight)"] = "strong flashlight",
    ["Chân Thỏ (Rabbit Foot)"] = "rabbit foot",
    ["Rìu Băng (Ice Axe)"] = "ice axe",
    ["Sườn (Ribs)"] = "ribs",
    ["Kiếm Băng (Ice Sword)"] = "ice sword",
    ["Kiếm Laser (Laser Sword)"] = "laser sword",
    ["Phi Tiêu Băng (Frozen Shuriken)"] = "frozen shuriken",
    ["Cầu Tuyết (Snowball)"] = "snowball",
    ["Súng Tia (Ray Gun)"] = "ray gun",
    ["Pháo Laser (Laser Cannon)"] = "laser cannon",
    ["Giáp Người Ngoài Hành Tinh (Alien Armor)"] = "alien armor",
    ["Rác UFO (UFO Junk)"] = "ufo junk",
    ["Linh Kiện UFO (UFO Component)"] = "ufo component",
    ["Mảnh Vỡ UFO (UFO Scrap)"] = "ufo scrap",
    ["Ngọc Rừng (Forest Gem)"] = "forest gem",
    ["Da Cáo Bắc Cực (Arctic Fox Pelt)"] = "arctic fox pelt"
}

for option, keyword in pairs(BY_NAME_LIST) do
    BRING_CALLBACKS[option] = function()
        bringByName(keyword)
    end
end

local selectedBring = BRING_OPTIONS[1]

Tabs.Bring:Dropdown({
    Title = "Chọn Vật Phẩm Cần Kéo",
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
            WindUI:Notify({ Title = "Kéo Vật Phẩm", Content = "Đã thực hiện: " .. selectedBring, Duration = 2 })
        end
    end
})

-- =================================================================
-- TAB HITBOX
-- =================================================================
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
    if model == LocalPlayer.Character then return end
    local root = model:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local name = model.Name:lower()
    local shouldResize =
        (hitboxSettings.Wolf and (name:find("wolf") or name:find("alpha"))) or
        (hitboxSettings.Bunny and name:find("bunny")) or
        (hitboxSettings.Cultist and (name:find("cultist") or name:find("cross"))) or
        (hitboxSettings.Bear and name:find("bear") and not name:find("polar")) or
        (hitboxSettings.PolarBear and name:find("polar")) or
        (hitboxSettings.ArcticFox and (name:find("arctic") or name:find("fox"))) or
        (hitboxSettings.Mammoth and name:find("mammoth")) or
        (hitboxSettings.Alien and name:find("alien") and not name:find("elite")) or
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
        for _, model in ipairs(charactersFolder:GetChildren()) do
            if model:IsA("Model") and model:FindFirstChild("HumanoidRootPart") then
                updateHitboxForModel(model)
            end
        end
        task.wait(2)
    end
end)

Tabs.Hitbox:Toggle({ Title = "Mở Rộng Hitbox Sói (Wolf)", Default = false, Callback = function(val) hitboxSettings.Wolf = val end })
Tabs.Hitbox:Toggle({ Title = "Mở Rộng Hitbox Thỏ (Bunny)", Default = false, Callback = function(val) hitboxSettings.Bunny = val end })
Tabs.Hitbox:Toggle({ Title = "Mở Rộng Hitbox Giáo Phái (Cultist)", Default = false, Callback = function(val) hitboxSettings.Cultist = val end })
Tabs.Hitbox:Toggle({ Title = "Mở Rộng Hitbox Gấu (Bear)", Default = false, Callback = function(val) hitboxSettings.Bear = val end })
Tabs.Hitbox:Toggle({ Title = "Mở Rộng Hitbox Gấu Bắc Cực (Polar Bear)", Default = false, Callback = function(val) hitboxSettings.PolarBear = val end })
Tabs.Hitbox:Toggle({ Title = "Mở Rộng Hitbox Cáo Bắc Cực (Arctic Fox)", Default = false, Callback = function(val) hitboxSettings.ArcticFox = val end })
Tabs.Hitbox:Toggle({ Title = "Mở Rộng Hitbox Voi Ma Mút (Mammoth)", Default = false, Callback = function(val) hitboxSettings.Mammoth = val end })
Tabs.Hitbox:Toggle({ Title = "Mở Rộng Hitbox Người Ngoài Hành Tinh (Alien)", Default = false, Callback = function(val) hitboxSettings.Alien = val end })
Tabs.Hitbox:Toggle({ Title = "Mở Rộng Hitbox Alien Tinh Anh (Alien Elite)", Default = false, Callback = function(val) hitboxSettings.AlienElite = val end })
Tabs.Hitbox:Slider({ Title = "Kích Thước Hitbox", Value = { Min = 2, Max = 50, Default = 10 }, Step = 1, Callback = function(val) hitboxSettings.Size = val end })
Tabs.Hitbox:Toggle({ Title = "Hiển Thị Khung Hitbox", Default = false, Callback = function(val) hitboxSettings.Show = val end })

-- =================================================================
-- TAB TỰ ĐỘNG FARM (AUTO DAYS & AUTO COOK)
-- =================================================================
local autoDaysActive = false

Tabs.AutoDays:Toggle({
    Title = "Bật Tự Động Treo Ngày (Auto Days)",
    Default = false,
    Callback = function(state)
        autoDaysActive = state
        if state then
            task.spawn(function()
                local center = Vector3.new(0.25, 7.82, -0.65)
                local platformPosition = Vector3.new(-1.88, -40.59, 3.62)
                local maxRadius = 1500
                local radiusStep = 50
                local angleStep = 10
                local delayTime = 0.05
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
                    if Camera and target then
                        Camera.CFrame = CFrame.new(Camera.CFrame.Position, target.Position)
                    end
                end

                local function circleMovement(duration)
                    local root = getHRP()
                    if not root then return end
                    local startTime = tick()
                    while tick() - startTime < duration and autoDaysActive do
                        for radius = 0, maxRadius, radiusStep do
                            for angleDeg = 0, 360, angleStep do
                                if not autoDaysActive then return end
                                root = getHRP()
                                if root then
                                    local angleRad = math.rad(angleDeg)
                                    local x = center.X + radius * math.cos(angleRad)
                                    local z = center.Z + radius * math.sin(angleRad)
                                    root.CFrame = CFrame.new(x, center.Y, z)
                                end
                                task.wait(delayTime)
                                if tick() - startTime >= duration then return end
                            end
                        end
                    end
                end

                local function collectCarrots(times)
                    for _ = 1, times do
                        if not autoDaysActive then return end
                        local root = getHRP()
                        if not root then break end
                        local items = {}
                        local carrot = itemsFolder:FindFirstChild("Carrot")
                        local map = Workspace:FindFirstChild("Map")
                        local foliage = map and map:FindFirstChild("Foliage")
                        local patch = foliage and foliage:FindFirstChild("Carrot Patch")
                        local berry = itemsFolder:FindFirstChild("Berry")
                        if carrot then table.insert(items, carrot) end
                        if patch then table.insert(items, patch) end
                        if berry then table.insert(items, berry) end

                        for _, target in ipairs(items) do
                            if not autoDaysActive then return end
                            local part = getItemPart(target)
                            if part then
                                local diff = part.Position - root.Position
                                local offsetPos = diff.Magnitude > 0.01 and (part.Position - diff.Unit * 2) or part.Position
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

                local root = getHRP()
                if root then
                    root.CFrame = CFrame.new(platformPosition)
                end
                task.wait(60)

                while autoDaysActive do
                    collectCarrots(carrotIterations)
                    if not autoDaysActive then break end
                    root = getHRP()
                    if root then
                        root.CFrame = CFrame.new(platformPosition)
                    end
                    task.wait(60)
                end
            end)
        else
            local hrp = getHRP()
            if hrp then
                hrp.CFrame = CFrame.new(traderPos)
            end
        end
    end
})

Tabs.AutoDays:Divider()
Tabs.AutoDays:Section({ Title = "Tự Động Nấu Thức Ăn" })

local autoCookItems = { "Morsel", "Steak", "Ribs" }
getgenv().AutoDaysAutoCookEnabled = false

Tabs.AutoDays:Toggle({
    Title = "Tự Động Nấu Thịt (Morsel / Steak / Ribs)",
    Default = false,
    Callback = function(state)
        getgenv().AutoDaysAutoCookEnabled = state
    end
})

task.spawn(function()
    while true do
        if getgenv().AutoDaysAutoCookEnabled then
            for _, itemName in ipairs(autoCookItems) do
                for _, item in ipairs(itemsFolder:GetChildren()) do
                    if not getgenv().AutoDaysAutoCookEnabled then break end
                    if item.Name == itemName then
                        dragItemToPosition(item, campfireDropPos)
                    end
                end
            end
        end
        task.wait(2.5)
    end
end)

-- =================================================================
-- TAB DIỆT QUÁI (KILL ALL MOBS)
-- =================================================================
getgenv().KillAuraActive = false
getgenv().KillAuraRadius = 100

local toolsDamageIDs = {
    ["Old Axe"] = "1_8982038982",
    ["Good Axe"] = "112_8982038982",
    ["Strong Axe"] = "116_8982038982",
    ["Chainsaw"] = "647_8992824875",
    ["Spear"] = "196_8999010016"
}

local ToolDamageObject = remoteEvents:WaitForChild("ToolDamageObject")
local EquipItemHandle = remoteEvents:WaitForChild("EquipItemHandle")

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
    if tool then
        pcall(function()
            EquipItemHandle:FireServer("FireAllClients", tool)
        end)
    end
end

Tabs.KillAll:Toggle({
    Title = "Bật Vòng Sát Thương (Kill Aura)",
    Default = false,
    Callback = function(state)
        getgenv().KillAuraActive = state
    end
})

Tabs.KillAll:Slider({
    Title = "Phạm Vi Kill Aura",
    Step = 1,
    Value = { Min = 10, Max = 150, Default = 100 },
    Callback = function(val)
        getgenv().KillAuraRadius = tonumber(val) or 100
    end
})

task.spawn(function()
    while true do
        if getgenv().KillAuraActive then
            local hrp = getHRP()
            if hrp then
                local tool, damageID = getAnyToolWithDamageID()
                if tool and damageID then
                    equipTool(tool)
                    for _, mob in ipairs(charactersFolder:GetChildren()) do
                        if not getgenv().KillAuraActive then break end
                        if mob:IsA("Model") and mob ~= LocalPlayer.Character then
                            local hum = mob:FindFirstChildOfClass("Humanoid")
                            if not hum or hum.Health > 0 then
                                local part = mob:FindFirstChild("HumanoidRootPart") or mob:FindFirstChildWhichIsA("BasePart")
                                if part and (part.Position - hrp.Position).Magnitude <= getgenv().KillAuraRadius then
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

-- =================================================================
-- TAB TIỆN ÍCH (MISC)
-- =================================================================
getgenv().speedEnabled = false
getgenv().speedValue = 28

Tabs.Misc:Toggle({
    Title = "Tăng Tốc Chạy (Speed Hack)",
    Default = false,
    Callback = function(v)
        getgenv().speedEnabled = v
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.WalkSpeed = v and getgenv().speedValue or 16
        end
    end
})

Tabs.Misc:Slider({
    Title = "Tốc Độ Chạy",
    Value = { Min = 16, Max = 600, Default = 28 },
    Step = 1,
    Callback = function(val)
        getgenv().speedValue = val
        if getgenv().speedEnabled then
            local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if hum then hum.WalkSpeed = val end
        end
    end
})

getgenv().jpEnabled = false
getgenv().jpValue = 60

Tabs.Misc:Toggle({
    Title = "Nhảy Cao (Jump Boost)",
    Default = false,
    Callback = function(v)
        getgenv().jpEnabled = v
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.UseJumpPower = true
            hum.JumpPower = v and getgenv().jpValue or 50
        end
    end
})

Tabs.Misc:Slider({
    Title = "Lực Nhảy",
    Value = { Min = 50, Max = 300, Default = 60 },
    Step = 1,
    Callback = function(val)
        getgenv().jpValue = val
        if getgenv().jpEnabled then
            local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.UseJumpPower = true
                hum.JumpPower = val
            end
        end
    end
})

local fullbrightActive = false

Tabs.Misc:Toggle({
    Title = "Sáng Toàn Bản Đồ (Fullbright)",
    Default = false,
    Callback = function(state)
        fullbrightActive = state
        if state then
            task.spawn(function()
                while fullbrightActive do
                    Lighting.Ambient = Color3.new(1, 1, 1)
                    Lighting.Brightness = 10
                    Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
                    Lighting.ClockTime = 12
                    task.wait(5)
                end
            end)
        end
    end
})

local Noclip_Mingle = false

Tabs.Misc:Toggle({
    Title = "Đi Xuyên Tường (Noclip)",
    Default = false,
    Callback = function(state)
        Noclip_Mingle = state
        if not state and LocalPlayer.Character then
            for _, part in ipairs(LocalPlayer.Character:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = true
                end
            end
        end
    end
})

RunService.Stepped:Connect(function()
    if Noclip_Mingle and LocalPlayer.Character then
        for _, part in ipairs(LocalPlayer.Character:GetDescendants()) do
            if part:IsA("BasePart") then
                part.CanCollide = false
            end
        end
    end
end)

local showFPS, showPing = true, true
local hasDrawing, fpsText, msText = pcall(function()
    local f = Drawing.new("Text")
    local m = Drawing.new("Text")
    f.Size, f.Position, f.Color, f.Center, f.Outline, f.Visible =
        16, Vector2.new(Camera.ViewportSize.X - 110, 10), Color3.fromRGB(0, 255, 0), false, true, showFPS
    m.Size, m.Position, m.Color, m.Center, m.Outline, m.Visible =
        16, Vector2.new(Camera.ViewportSize.X - 110, 30), Color3.fromRGB(0, 255, 0), false, true, showPing
    return f, m
end)

local fpsCounter, fpsLastUpdate = 0, tick()

RunService.RenderStepped:Connect(function()
    if not hasDrawing then return end
    fpsCounter += 1
    if tick() - fpsLastUpdate >= 1 then
        if showFPS then
            fpsText.Text = "FPS: " .. tostring(fpsCounter)
            fpsText.Visible = true
        else
            fpsText.Visible = false
        end
        if showPing then
            local ok, ping = pcall(function()
                return math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
            end)
            ping = ok and ping or 0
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
        fpsCounter = 0
        fpsLastUpdate = tick()
    end
end)

Tabs.Misc:Toggle({
    Title = "Hiển Thị FPS",
    Default = true,
    Callback = function(val)
        showFPS = val
        if hasDrawing and fpsText then fpsText.Visible = val end
    end
})

Tabs.Misc:Toggle({
    Title = "Hiển Thị Ping (ms)",
    Default = true,
    Callback = function(val)
        showPing = val
        if hasDrawing and msText then msText.Visible = val end
    end
})

Tabs.Misc:Button({
    Title = "Tối Ưu FPS (Giảm Lag)",
    Callback = function()
        pcall(function()
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
            Lighting.Brightness = 0
            Lighting.FogEnd = 100
            Lighting.GlobalShadows = false
            Lighting.EnvironmentDiffuseScale = 0
            Lighting.EnvironmentSpecularScale = 0
            Lighting.ClockTime = 14
            Lighting.OutdoorAmbient = Color3.new(0, 0, 0)
            local terrain = Workspace:FindFirstChildOfClass("Terrain")
            if terrain then
                terrain.WaterWaveSize = 0
                terrain.WaterWaveSpeed = 0
                terrain.WaterReflectance = 0
                terrain.WaterTransparency = 1
            end
            for _, obj in ipairs(Lighting:GetDescendants()) do
                if obj:IsA("PostEffect") or obj:IsA("BloomEffect") or obj:IsA("ColorCorrectionEffect") or obj:IsA("SunRaysEffect") or obj:IsA("BlurEffect") then
                    obj.Enabled = false
                end
            end
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj:IsA("ParticleEmitter") or obj:IsA("Trail") then
                    obj.Enabled = false
                elseif obj:IsA("Texture") or obj:IsA("Decal") then
                    obj.Transparency = 1
                elseif obj:IsA("BasePart") then
                    obj.CastShadow = false
                end
            end
        end)
        WindUI:Notify({ Title = "Tối Ưu FPS", Content = "Đã áp dụng giảm đồ họa thành công!", Duration = 3 })
    end
})

-- =================================================================
-- TAB HIỂN THỊ (ESP)
-- =================================================================
local function createESPLabel(parent)
    if parent:FindFirstChild("ESP_Label") then return end
    local billboard = Instance.new("BillboardGui")
    billboard.Name = "ESP_Label"
    billboard.Adornee = parent
    billboard.Size = UDim2.new(0, 60, 0, 30)
    billboard.StudsOffset = Vector3.new(0, 3, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = parent

    local textLabel = Instance.new("TextLabel")
    textLabel.Size = UDim2.new(1, 0, 1, 0)
    textLabel.BackgroundTransparency = 1
    textLabel.Text = parent.Name
    textLabel.TextColor3 = Color3.fromRGB(135, 206, 250)
    textLabel.TextStrokeTransparency = 0.3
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
        highlight.FillColor = Color3.fromRGB(0, 255, 127)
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
    Health = { "Bandage", "Medkit" },
    Fuel = { "Fuel Canister", "Coal", "Sapling", "Log", "Oil Barrel", "Biofuel" },
    Food = { "Carrot", "Apple", "Berry", "Corn", "Pumpkin", "Ribs" },
    Scrappable = { "Alpha Wolf Corpse", "Wolf Corpse" },
    Other = {
        "Revolver Ammo", "Lost Child", "Lost Child2", "Lost Child3", "Item Chest", "Rifle Ammo",
        "Rifle", "Ammo", "Revolver", "Leather Body", "Iron Body"
    }
}

local function toggleCategoryESP(category, enabled, customCheck)
    local items = ESP_ITEMS[category]
    if enabled then
        for _, item in ipairs(itemsFolder:GetChildren()) do
            if table.find(items, item.Name) or (customCheck and customCheck(item)) then
                createESPHighlight(item)
                createESPLabel(item)
            end
        end
        for _, item in ipairs(charactersFolder:GetChildren()) do
            if table.find(items, item.Name) or (customCheck and customCheck(item)) then
                createESPHighlight(item)
                createESPLabel(item)
            end
        end
        if not _G["esp_" .. category .. "Added"] then
            _G["esp_" .. category .. "Added"] = itemsFolder.ChildAdded:Connect(function(item)
                if table.find(items, item.Name) or (customCheck and customCheck(item)) then
                    createESPHighlight(item)
                    createESPLabel(item)
                end
            end)
        end
        if not _G["esp_" .. category .. "CharAdded"] then
            _G["esp_" .. category .. "CharAdded"] = charactersFolder.ChildAdded:Connect(function(item)
                if table.find(items, item.Name) or (customCheck and customCheck(item)) then
                    createESPHighlight(item)
                    createESPLabel(item)
                end
            end)
        end
    else
        for _, item in ipairs(itemsFolder:GetChildren()) do
            if table.find(items, item.Name) or (customCheck and customCheck(item)) then
                removeESP(item)
            end
        end
        for _, item in ipairs(charactersFolder:GetChildren()) do
            if table.find(items, item.Name) or (customCheck and customCheck(item)) then
                removeESP(item)
            end
        end
        if _G["esp_" .. category .. "Added"] then
            _G["esp_" .. category .. "Added"]:Disconnect()
            _G["esp_" .. category .. "Added"] = nil
        end
        if _G["esp_" .. category .. "CharAdded"] then
            _G["esp_" .. category .. "CharAdded"]:Disconnect()
            _G["esp_" .. category .. "CharAdded"] = nil
        end
    end
end

Tabs.Esp:Toggle({
    Title = "ESP Hồi Máu (Health)",
    Default = false,
    Callback = function(state)
        toggleCategoryESP("Health", state)
    end
})
Tabs.Esp:Toggle({
    Title = "ESP Nhiên Liệu (Fuel)",
    Default = false,
    Callback = function(state)
        toggleCategoryESP("Fuel", state, ESPisFuel)
    end
})
Tabs.Esp:Toggle({
    Title = "ESP Thức Ăn (Food)",
    Default = false,
    Callback = function(state)
        toggleCategoryESP("Food", state, ESPisFood)
    end
})
Tabs.Esp:Toggle({
    Title = "ESP Phế Liệu (Scrappable)",
    Default = false,
    Callback = function(state)
        toggleCategoryESP("Scrappable", state, ESPisScrappable)
    end
})
Tabs.Esp:Toggle({
    Title = "ESP Vật Phẩm Khác (Other)",
    Default = false,
    Callback = function(state)
        toggleCategoryESP("Other", state)
    end
})

-- =================================================================
-- TAB THÔNG TIN (CREDITS)
-- =================================================================
Tabs.Credits:Divider()

Tabs.Credits:Button({
    Title = "Tham Gia Discord RINGTA",
    Description = "Nhấn để sao chép link mời Discord của RINGTA",
    Callback = function()
        if setclipboard then
            setclipboard("discord.gg/ringta")
            WindUI:Notify({
                Title = "Đã Sao Chép!",
                Content = "Đã sao chép link Discord vào bộ nhớ tạm.",
                Duration = 3,
            })
        end
    end,
})

Tabs.Credits:Button({
    Title = "Tham Gia Discord BUBLIK6241",
    Description = "Nhấn để sao chép link mời Discord của BUBLIK6241",
    Callback = function()
        if setclipboard then
            setclipboard("https://discord.gg/GMaZPHpn6g")
            WindUI:Notify({
                Title = "Đã Sao Chép!",
                Content = "Đã sao chép link Discord vào bộ nhớ tạm.",
                Duration = 3,
            })
        end
    end,
})

Tabs.Credits:Divider()

Tabs.Credits:Paragraph({
    Title = "THÔNG TIN SCRIPT",
    Desc = "Script gốc được tạo bởi RINGTA và BUBLIK6241 (không cần Key). Bản này đã được sửa lỗi và Việt hóa giao diện.",
    Color = "Green",
    Locked = false,
})
