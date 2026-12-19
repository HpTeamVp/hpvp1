-- Script Việt Hoá bởi Hoàng Kim Moder
local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local CoreGui = game:GetService("CoreGui")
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

local strokeConns = {}
task.spawn(function()
    task.wait(0.25)
    for _, guiParent in ipairs({PlayerGui, CoreGui}) do
        pcall(function()
            for _, g in ipairs(guiParent:GetChildren()) do
                local gName = g.Name:lower()
                if gName:find("windui") or gName:find("hoangkim") or g:FindFirstChild("Window", true) then
                    applyBlackBorderRecursively(g)
                    local conn = g.DescendantAdded:Connect(function(desc)
                        if desc:IsA("UIStroke") then
                            pcall(function()
                                desc.Color = Color3.fromRGB(0, 0, 0)
                            end)
                        end
                    end)
                    table.insert(strokeConns, conn)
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
    Main = safeCreateTab("Main", "flame"),
    Other = safeCreateTab("Khác", "gift"),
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

local function clampNum(v, a, b)
    return math.max(a, math.min(b, v))
end

-- =========================================================
-- MODULE: AUTO FARM LỬA (TAB MAIN) - KHÔNG TELE NGƯỜI CHƠI
-- =========================================================
local autoFarmFireEnabled = false
local autoFarmFireRange = 200
local autoFarmFireThread = nil
local AUTO_FARM_ITEMS = {
    "Wooden Pallete",
    "Wooden Plank",
}

local function getObjectCFrame(obj)
    if not obj then return nil end
    if obj:IsA("BasePart") then
        return obj.CFrame
    elseif obj:IsA("Model") then
        if obj.PrimaryPart then
            return obj.PrimaryPart.CFrame
        end
        local ok, cf = pcall(function()
            return obj:GetPivot()
        end)
        if ok and cf then
            return cf
        end
        local part = obj:FindFirstChildWhichIsA("BasePart", true)
        if part then
            return part.CFrame
        end
    end
    return nil
end

local function findNearestCarryable(hrpPos, maxRange)
    local carryables = Workspace:FindFirstChild("_Carryables")
    if not carryables then return nil, nil end

    local nearestItem = nil
    local nearestCF = nil
    local nearestDist = maxRange

    for _, itemName in ipairs(AUTO_FARM_ITEMS) do
        local direct = carryables:FindFirstChild(itemName)
        if direct then
            local cf = getObjectCFrame(direct)
            if cf then
                local dist = (cf.Position - hrpPos).Magnitude
                if dist <= nearestDist then
                    nearestDist = dist
                    nearestItem = direct
                    nearestCF = cf
                end
            end
        end
    end

    -- Quét thêm trong trường hợp có nhiều vật phẩm trùng tên trong _Carryables
    for _, obj in ipairs(carryables:GetChildren()) do
        if obj.Name == "Wooden Pallete" or obj.Name == "Wooden Plank" then
            local cf = getObjectCFrame(obj)
            if cf then
                local dist = (cf.Position - hrpPos).Magnitude
                if dist <= nearestDist then
                    nearestDist = dist
                    nearestItem = obj
                    nearestCF = cf
                end
            end
        end
    end

    return nearestItem, nearestCF
end

local function getRaftCFrame()
    local raft = Workspace:FindFirstChild("_Raft") or Workspace:FindFirstChild("_Raft", true)
    return getObjectCFrame(raft)
end

local function getGameplayEvents()
    local events = ReplicatedStorage:FindFirstChild("Events")
    if not events then return nil, nil end
    local gameplay = events:FindFirstChild("Gameplay")
    if not gameplay then return nil, nil end
    return gameplay:FindFirstChild("PickUpCarryable"), gameplay:FindFirstChild("DropCarryable")
end

local function stopAutoFarmFire()
    autoFarmFireEnabled = false
    if autoFarmFireThread then
        pcall(task.cancel, autoFarmFireThread)
        autoFarmFireThread = nil
    end
end

local function startAutoFarmFire()
    stopAutoFarmFire()
    autoFarmFireEnabled = true

    autoFarmFireThread = task.spawn(function()
        while autoFarmFireEnabled do
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")

            if hrp and hum and hum.Health > 0 then
                local pickUpEvent, dropEvent = getGameplayEvents()
                local targetItem, targetCF = findNearestCarryable(hrp.Position, autoFarmFireRange)
                local raftCF = getRaftCFrame()

                if targetItem and targetCF and raftCF and pickUpEvent and dropEvent then
                    -- Nhặt vật phẩm trực tiếp từ xa (không tele người chơi)
                    local args = { targetItem }
                    pcall(function()
                        pickUpEvent:FireServer(unpack(args))
                    end)
                    task.wait(0.35)

                    if not autoFarmFireEnabled then break end

                    -- Đưa vật phẩm về toạ độ thực tế của _Raft (nếu client có thể thao tác CFrame)
                    local currentRaftCF = getRaftCFrame() or raftCF
                    pcall(function()
                        if targetItem:IsA("BasePart") then
                            targetItem.CFrame = currentRaftCF + Vector3.new(0, 3, 0)
                        elseif targetItem:IsA("Model") then
                            targetItem:PivotTo(currentRaftCF + Vector3.new(0, 3, 0))
                        end
                    end)
                    task.wait(0.25)

                    if not autoFarmFireEnabled then break end

                    -- Thả vật phẩm tại _Raft (không tele người chơi)
                    pcall(function()
                        dropEvent:FireServer()
                    end)
                    task.wait(0.35)
                else
                    task.wait(0.5)
                end
            else
                task.wait(0.5)
            end
        end
    end)
end

local function setAutoFarmFireState(state)
    if state == true then
        startAutoFarmFire()
    else
        stopAutoFarmFire()
    end
end

-- =========================================================
-- MODULE: SPEED MODULE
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

local function setSpeedModState(state)
    speedModEnabled = (state == true)
    speedModApply()
end

-- =========================================================
-- MODULE: FLY AIR
-- =========================================================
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
end

createFlyAirMobileGui()

-- =========================================================
-- MODULE: NOCLIP
-- =========================================================
local Noclip_Mingle = false

local function setNoclipState(state)
    Noclip_Mingle = (state == true)
    if not Noclip_Mingle and LocalPlayer and LocalPlayer.Character then
        for _, part in pairs(LocalPlayer.Character:GetDescendants()) do
            if part:IsA("BasePart") then
                part.CanCollide = true
            end
        end
    end
end

RunService.Stepped:Connect(function()
    if Noclip_Mingle and LocalPlayer and LocalPlayer.Character then
        for _, part in pairs(LocalPlayer.Character:GetDescendants()) do
            if part:IsA("BasePart") then
                part.CanCollide = false
            end
        end
    end
end)

-- =========================================================
-- VÒNG LẶP & SỰ KIỆN HỆ THỐNG
-- =========================================================
RunService.Heartbeat:Connect(speedModApply)

LocalPlayer.CharacterAdded:Connect(function(char)
    speedModSavedWS = nil
    flyAirSavedPlatformStand = nil
    flyAirCleanupPhysics()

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

-- =========================================================
-- TAB MAIN
-- =========================================================
safeCall(Tabs.Main, "Section", { Title = "Auto Farm Lửa" })

safeCall(Tabs.Main, "Toggle", {
    Title = "Bật Auto Farm Lửa",
    Default = false,
    Callback = setAutoFarmFireState
})

-- =========================================================
-- TAB KHÁC
-- =========================================================
safeCall(Tabs.Other, "Section", { Title = "Speed Module (Khoá WalkSpeed)" })

safeCall(Tabs.Other, "Toggle", {
    Title = "Bật Speed Module",
    Default = false,
    Callback = setSpeedModState
})

safeCall(Tabs.Other, "Slider", {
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

safeCall(Tabs.Other, "Section", { Title = "No Clip" })

safeCall(Tabs.Other, "Toggle", {
    Title = "Đi Xuyên Tường (Noclip)",
    Default = false,
    Callback = setNoclipState
})

safeCall(Tabs.Other, "Section", { Title = "Fly Air (Bay Trên Không - E/Q & ▲/▼)" })

safeCall(Tabs.Other, "Toggle", {
    Title = "Bật Fly Air",
    Default = false,
    Callback = setFlyAirState
})

safeCall(Tabs.Other, "Slider", {
    Title = "Tốc Độ Fly Air (FLY_SPEED)",
    Value = {Min = FLY_AIR_MIN_SPEED, Max = FLY_AIR_MAX_SPEED, Default = 50},
    Step = 5,
    Callback = function(val)
        flyAirSpeed = clampNum(tonumber(val) or 50, FLY_AIR_MIN_SPEED, FLY_AIR_MAX_SPEED)
    end
})

-- =========================================================
-- TỰ ĐỘNG TẮT TẤT CẢ CHỨC NĂNG KHI ẤN THOÁT MENU
-- =========================================================
local isShuttingDownMenu = false

local function turnOffAllFeaturesOnExit()
    if isShuttingDownMenu then return end
    isShuttingDownMenu = true

    stopAutoFarmFire()
    setFlyAirState(false)
    setSpeedModState(false)
    setNoclipState(false)

    for _, conn in ipairs(strokeConns) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(strokeConns)

    if flyAirMobileGui then
        pcall(function() flyAirMobileGui:Destroy() end)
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
