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

local function getNil(name, class)
    if type(getnilinstances) ~= "function" then return nil end
    for _, v in pairs(getnilinstances()) do
        if v.ClassName == class and v.Name == name then
            return v
        end
    end
end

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
    AutoFarm = safeCreateTab("Auto Farm", "sun"),
    Other = safeCreateTab("Khác", "gift"),
    Floating = safeCreateTab("Floating", "toggle-right"),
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
local MAX_ITEM_DISTANCE = 200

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
-- MODULE: NPC GOD MODE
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
-- MODULE: ALL MOD IM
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
-- MODULE: SPEED MODULE, FLY AIR, FLY DOWN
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
-- TAB MAIN
-- =========================================================
safeCall(Tabs.Main, "Section", { Title = "NPC God Mode" })

safeCall(Tabs.Main, "Toggle", {
    Title = "Bật Godmode NPC",
    Default = false,
    Callback = function(state)
        setNpcGodMode(state, true)
    end
})

safeCall(Tabs.Main, "Section", { Title = "All Mod IM (Giữ Mục Tiêu)" })

safeCall(Tabs.Main, "Toggle", {
    Title = "Bật All Mod IM",
    Default = false,
    Callback = setModImState
})

safeCall(Tabs.Main, "Slider", {
    Title = "Phạm Vi All Mod IM (MOD_RANGE)",
    Value = {Min = MOD_IM_MIN_RANGE, Max = MOD_IM_MAX_RANGE, Default = 150},
    Step = 5,
    Callback = function(val)
        modImRange = clampNum(tonumber(val) or 150, MOD_IM_MIN_RANGE, MOD_IM_MAX_RANGE)
    end
})

safeCall(Tabs.Main, "Section", { Title = "Tự Động Đánh Quanh Người" })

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

safeCall(Tabs.Main, "Toggle", {
    Title = "Tự Động Đánh Quanh Người (Kill Aura)",
    Default = false,
    Callback = function(state)
        getgenv().KillAuraActive = state
        refreshAllFloatingButtons()
    end
})

safeCall(Tabs.Main, "Slider", {
    Title = "Phạm Vi Kill Aura",
    Step = 1,
    Value = {Min = 10, Max = 150, Default = 100},
    Callback = function(val)
        getgenv().KillAuraRadius = tonumber(val) or 100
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

safeCall(Tabs.Main, "Section", { Title = "Tự Động Chặt Cây Quanh Người (Tree Aura)" })

getgenv().TreeAuraActive = false
getgenv().TreeAuraRadius = 100

local function getTreeAnchorPart(treeObj)
    if not treeObj or not treeObj.Parent then return nil end
    if treeObj:IsA("BasePart") then return treeObj end
    if treeObj:IsA("Model") then
        if treeObj.PrimaryPart and treeObj.PrimaryPart:IsA("BasePart") then
            return treeObj.PrimaryPart
        end
        local trunk = treeObj:FindFirstChild("Trunk") or treeObj:FindFirstChild("Wood") or treeObj:FindFirstChild("Handle")
        if trunk and trunk:IsA("BasePart") then
            return trunk
        end
    end
    return treeObj:FindFirstChildWhichIsA("BasePart", true)
end

local function collectNearbyTrees(hrpPos, maxRadius)
    local trees = {}
    local seen = {}

    local function scanContainer(container)
        if not container then return end
        for _, desc in ipairs(container:GetDescendants()) do
            if not seen[desc] then
                local isTreeCandidate = false
                if desc.Name:lower():find("tree") then
                    isTreeCandidate = true
                elseif desc.Parent and desc.Parent.Name == "Trees" then
                    isTreeCandidate = true
                end

                if isTreeCandidate and (desc:IsA("Model") or desc:IsA("BasePart")) then
                    local part = getTreeAnchorPart(desc)
                    if part and part.Parent and (part.Position - hrpPos).Magnitude <= maxRadius then
                        seen[desc] = true
                        table.insert(trees, desc)
                    end
                end
            end
        end
    end

    local debris = Workspace:FindFirstChild("_Debris") or workspace:FindFirstChild("_Debris")
    local islands = debris and debris:FindFirstChild("Islands")
    if islands then
        scanContainer(islands)
    else
        scanContainer(debris)
    end

    return trees
end

safeCall(Tabs.Main, "Toggle", {
    Title = "Tự Động Chặt Cây Quanh Người (Tree Aura)",
    Default = false,
    Callback = function(state)
        getgenv().TreeAuraActive = (state == true)
        refreshAllFloatingButtons()
    end
})

safeCall(Tabs.Main, "Slider", {
    Title = "Phạm Vi Tree Aura",
    Step = 1,
    Value = {Min = 10, Max = 250, Default = 100},
    Callback = function(val)
        getgenv().TreeAuraRadius = tonumber(val) or 100
    end
})

task.spawn(function()
    local hitCount = 5
    while true do
        if getgenv().TreeAuraActive then
            pcall(function()
                local char = LocalPlayer.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local axeRemote = ReplicatedStorage:FindFirstChild("AxeHit")
                if hrp and axeRemote then
                    local radius = clampNum(tonumber(getgenv().TreeAuraRadius) or 100, 10, 250)
                    local nearbyTrees = collectNearbyTrees(hrp.Position, radius)
                    for _, treeObj in ipairs(nearbyTrees) do
                        if not getgenv().TreeAuraActive then break end
                        if treeObj and treeObj.Parent then
                            local args = {
                                [1] = treeObj,
                                [2] = "tree",
                                [3] = 7
                            }
                            axeRemote:FireServer(unpack(args))
                            hitCount += 1
                        end
                    end
                end
            end)
        end
        task.wait(0.12)
    end
end)

-- =========================================================
-- TAB AUTO FARM (TELE FARM LỬA - THÊM TỪ KHOÁ "Log")
-- =========================================================
safeCall(Tabs.AutoFarm, "Section", { Title = "Tele Farm Lửa" })

getgenv().TeleFarmLuaEnabled = false
getgenv().TeleFarmLuaRange = 150
getgenv().TeleFarmLuaSelectedItems = {
    ["Wooden Pallete"] = true,
    ["Wooden Plank"] = true,
    ["Log"] = true,
}
getgenv().TeleFarmLuaDelay = 0.08

local TELE_FARM_ITEMS = {
    "Wooden Pallete",
    "Wooden Plank",
    "Log",
}

local function getSelectedItemsList()
    local selectedMap = getgenv().TeleFarmLuaSelectedItems
    local list = {}
    if type(selectedMap) == "table" then
        for _, name in ipairs(TELE_FARM_ITEMS) do
            if selectedMap[name] == true then
                table.insert(list, name)
            end
        end
    end
    if #list == 0 then
        return { "Wooden Pallete", "Wooden Plank", "Log" }
    end
    return list
end

local function syncSelectedItemsFromDropdown(selected)
    local newMap = {}
    if type(selected) == "table" then
        for k, v in pairs(selected) do
            if type(k) == "string" and v == true then
                newMap[k] = true
            elseif type(v) == "string" and v ~= "" then
                newMap[v] = true
            end
        end
    elseif type(selected) == "string" and selected ~= "" then
        newMap[selected] = true
    end

    local hasAny = false
    for _, v in pairs(newMap) do
        if v == true then
            hasAny = true
            break
        end
    end

    if hasAny then
        getgenv().TeleFarmLuaSelectedItems = newMap
    else
        getgenv().TeleFarmLuaSelectedItems = {
            ["Wooden Pallete"] = true,
            ["Wooden Plank"] = true,
            ["Log"] = true,
        }
    end
end

local function getItemRootPart(obj)
    if not obj or not obj.Parent then return nil end
    if obj:IsA("BasePart") then return obj end
    if obj:IsA("Model") then
        if obj.PrimaryPart and obj.PrimaryPart:IsA("BasePart") then
            return obj.PrimaryPart
        end
        local hrp = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Handle")
        if hrp and hrp:IsA("BasePart") then
            return hrp
        end
    end
    return obj:FindFirstChildWhichIsA("BasePart", true)
end

-- Locate _Raft (lấy vị trí CF và toạ độ)
local function locateRaftDestination()
    local obj = workspace:FindFirstChild("_Raft")
        or Workspace:FindFirstChild("_Raft")
        or workspace:FindFirstChild("_Raft", true)
        or Workspace:FindFirstChild("_Raft", true)
    if obj then
        local part = getItemRootPart(obj)
        if part and part.Parent then
            local pos = part.Position + Vector3.new(0, 3, 0)
            local cf = CFrame.new(pos)
            return obj, part, cf, pos
        end
    end
    return nil, nil, nil, nil
end

-- Locate workspace._Carryables:FindFirstChild theo vật phẩm đã chọn
local function locateNextCarryableItem()
    local carryables = workspace:FindFirstChild("_Carryables") or Workspace:FindFirstChild("_Carryables")
    if not carryables then return nil, nil end

    local selectedList = getSelectedItemsList()
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local maxRange = clampNum(tonumber(getgenv().TeleFarmLuaRange) or 150, 10, 2000)

    for _, itemName in ipairs(selectedList) do
        local found = carryables:FindFirstChild(itemName)
        if found and found.Parent then
            local part = getItemRootPart(found)
            if part and part.Parent then
                local dist = hrp and (part.Position - hrp.Position).Magnitude or 0
                if not hrp or dist <= maxRange then
                    return found, part
                end
            end
        end
    end

    return nil, nil
end

-- Tele Player đến vị trí CF và toạ độ
local function teleportPlayerTo(targetCF, targetPos)
    local char = LocalPlayer.Character
    if not char then return false end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end

    local destCF = targetCF or (targetPos and CFrame.new(targetPos))
    if not destCF then return false end

    pcall(function()
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
        hrp.CFrame = destCF
        char:PivotTo(destCF)
    end)
    return true
end

local function waitFast(seconds)
    if seconds <= 0 then
        return getgenv().TeleFarmLuaEnabled == true
    end
    local elapsed = 0
    local step = 0.02
    while elapsed < seconds do
        if not getgenv().TeleFarmLuaEnabled then
            return false
        end
        local dt = math.min(step, seconds - elapsed)
        task.wait(dt)
        elapsed += dt
    end
    return getgenv().TeleFarmLuaEnabled == true
end

-- Xác nhận PickUpCarryable thành công
local function confirmPickUpCarryableSuccess(itemObj, itemName, carryablesRef)
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local currentCarryables = carryablesRef or workspace:FindFirstChild("_Carryables") or Workspace:FindFirstChild("_Carryables")

    local attachedToChar = false
    if char and itemObj then
        if itemObj:IsDescendantOf(char) then
            attachedToChar = true
        else
            for _, d in ipairs(char:GetDescendants()) do
                if d:IsA("WeldConstraint") or d:IsA("Weld") or d:IsA("Motor6D") then
                    if d.Part0 == itemObj or d.Part1 == itemObj or (itemObj:IsA("Model") and (d.Part0 == itemObj.PrimaryPart or d.Part1 == itemObj.PrimaryPart)) then
                        attachedToChar = true
                        break
                    end
                end
            end
        end
    end

    local inBackpackOrInv = false
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    local inventory = LocalPlayer:FindFirstChild("Inventory")
    if itemObj and ((backpack and itemObj:IsDescendantOf(backpack)) or (inventory and itemObj:IsDescendantOf(inventory))) then
        inBackpackOrInv = true
    end

    local removedOrMoved = false
    if not itemObj or not itemObj.Parent then
        removedOrMoved = true
    elseif currentCarryables and not currentCarryables:FindFirstChild(itemName) then
        removedOrMoved = true
    elseif hrp then
        local p = getItemRootPart(itemObj)
        if p and (p.Position - hrp.Position).Magnitude <= 8 then
            removedOrMoved = true
        end
    end

    return attachedToChar or inBackpackOrInv or removedOrMoved
end

-- Xác nhận DropCarryable thành công
local function confirmDropCarryableSuccess(itemObj, itemName, carryablesRef, raftPos)
    local char = LocalPlayer.Character
    local currentCarryables = carryablesRef or workspace:FindFirstChild("_Carryables") or Workspace:FindFirstChild("_Carryables")

    local stillAttached = false
    if char and itemObj and itemObj:IsDescendantOf(char) then
        stillAttached = true
    end

    local inCarryablesAgain = false
    if currentCarryables and itemName and currentCarryables:FindFirstChild(itemName) then
        inCarryablesAgain = true
    end

    local nearRaft = false
    if itemObj and itemObj.Parent and raftPos then
        local p = getItemRootPart(itemObj)
        if p and (p.Position - raftPos).Magnitude <= 25 then
            nearRaft = true
        end
    end

    return (not stillAttached) or inCarryablesAgain or nearRaft
end

local function runTeleFarmLuaAction()
    local stepDelay = clampNum(tonumber(getgenv().TeleFarmLuaDelay) or 0.08, 0.02, 1.5)

    -- 1. Locate _Raft và locate workspace._Carryables:FindFirstChild theo vật phẩm đã chọn
    local raftObj, raftPart, raftCF, raftPos = locateRaftDestination()
    if not raftObj or not raftCF or not raftPos then return end

    local item, part = locateNextCarryableItem()
    if not item or not part or not part.Parent then return end
    local itemName = item.Name

    local carryables = workspace:FindFirstChild("_Carryables") or Workspace:FindFirstChild("_Carryables")
    local targetItem = (carryables and carryables:FindFirstChild(itemName)) or item
    local targetPart = getItemRootPart(targetItem) or part
    if not targetItem or not targetItem.Parent or not targetPart or not targetPart.Parent then return end

    -- 2. Lấy toạ độ và CF vật phẩm qua đường dẫn workspace._Carryables:FindFirstChild
    local itemPos = targetPart.Position + Vector3.new(0, 3, 0)
    local itemCF = CFrame.new(itemPos)

    -- 3. Tele Player đến vật phẩm và thực hiện PickUpCarryable:FireServer(unpack(args))
    teleportPlayerTo(itemCF, itemPos)
    if not waitFast(stepDelay) then return end

    targetItem = (carryables and carryables:FindFirstChild(itemName)) or targetItem
    if not targetItem or not targetItem.Parent then return end

    local args = {
        [1] = targetItem
    }
    pcall(function()
        game:GetService("ReplicatedStorage").Events.Gameplay.PickUpCarryable:FireServer(unpack(args))
    end)

    -- 4. Xác nhận PickUpCarryable thành công nhanh
    local pickedConfirmed = false
    local pickElapsed = 0
    local maxPickWait = math.max(0.14, stepDelay * 2)
    while pickElapsed < maxPickWait do
        if not getgenv().TeleFarmLuaEnabled then return end
        if confirmPickUpCarryableSuccess(targetItem, itemName, carryables) then
            pickedConfirmed = true
            break
        end
        task.wait(0.02)
        pickElapsed += 0.02
    end
    if not pickedConfirmed then return end

    -- 5. Lấy vị trí CF và toạ độ _Raft, Tele Player đến trong 0.20s
    local latestRaftObj, latestRaftPart, latestRaftCF, latestRaftPos = locateRaftDestination()
    local finalCF = latestRaftCF or raftCF
    local finalPos = latestRaftPos or raftPos

    teleportPlayerTo(finalCF, finalPos)
    if not waitFast(0.20) then return end

    -- 6. Thực hiện DropCarryable:FireServer()
    pcall(function()
        game:GetService("ReplicatedStorage").Events.Gameplay.DropCarryable:FireServer()
    end)

    -- 7. Xác nhận DropCarryable thành công nhanh
    local dropConfirmed = false
    local dropElapsed = 0
    local maxDropWait = math.max(0.14, stepDelay * 2)
    while dropElapsed < maxDropWait do
        if not getgenv().TeleFarmLuaEnabled then return end
        if confirmDropCarryableSuccess(targetItem, itemName, carryables, finalPos) then
            dropConfirmed = true
            break
        end
        task.wait(0.02)
        dropElapsed += 0.02
    end
    if not dropConfirmed then return end

    waitFast(stepDelay)
end

safeCall(Tabs.AutoFarm, "Dropdown", {
    Title = "Chọn Vật Phẩm (Chọn Nhiều)",
    Values = TELE_FARM_ITEMS,
    Value = { "Wooden Pallete", "Wooden Plank", "Log" },
    Multi = true,
    AllowNone = true,
    Callback = function(selected)
        syncSelectedItemsFromDropdown(selected)
    end
})

safeCall(Tabs.AutoFarm, "Slider", {
    Title = "Phạm Vi Quét _Carryables (Studs)",
    Value = {Min = 10, Max = 500, Default = 150},
    Step = 5,
    Callback = function(val)
        getgenv().TeleFarmLuaRange = clampNum(tonumber(val) or 150, 10, 2000)
    end
})

safeCall(Tabs.AutoFarm, "Slider", {
    Title = "Độ Trễ Tele / Nhặt (Giây)",
    Value = {Min = 0.02, Max = 1.5, Default = 0.08},
    Step = 0.02,
    Callback = function(val)
        getgenv().TeleFarmLuaDelay = clampNum(tonumber(val) or 0.08, 0.02, 1.5)
    end
})

safeCall(Tabs.AutoFarm, "Toggle", {
    Title = "Bật Tele Farm Lửa",
    Default = false,
    Callback = function(state)
        getgenv().TeleFarmLuaEnabled = (state == true)
        refreshAllFloatingButtons()
    end
})

task.spawn(function()
    while true do
        if getgenv().TeleFarmLuaEnabled then
            pcall(runTeleFarmLuaAction)
        end
        task.wait(0.06)
    end
end)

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

safeCall(Tabs.Other, "Section", { Title = "Chỉ Số & Hiển Thị" })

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

safeCall(Tabs.Other, "Toggle", {
    Title = "Tăng Lực Nhảy",
    Default = false,
    Callback = setJumpPowerState
})

safeCall(Tabs.Other, "Slider", {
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

safeCall(Tabs.Other, "Toggle", {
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

safeCall(Tabs.Other, "Toggle", {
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

safeCall(Tabs.Other, "Toggle", {Title = "Hiện FPS", Default = true, Callback = function(val) showFPS = val; if fpsText then fpsText.Visible = val end end})
safeCall(Tabs.Other, "Toggle", {Title = "Hiện Ping (ms)", Default = true, Callback = function(val) showPing = val; if msText then msText.Visible = val end end})

safeCall(Tabs.Other, "Button", {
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

safeCall(Tabs.Other, "Section", { Title = "Fly Down (Bay Dưới Mặt Đất - NoClip)" })

safeCall(Tabs.Other, "Toggle", {
    Title = "Bật Fly Down",
    Default = false,
    Callback = setFlyDownState
})

safeCall(Tabs.Other, "Slider", {
    Title = "Tốc Độ Fly Down (FLY_SPEED)",
    Value = {Min = FLY_DOWN_MIN_SPEED, Max = FLY_DOWN_MAX_SPEED, Default = 50},
    Step = 5,
    Callback = function(val)
        flyDownSpeed = clampNum(tonumber(val) or 50, FLY_DOWN_MIN_SPEED, FLY_DOWN_MAX_SPEED)
    end
})

safeCall(Tabs.Other, "Slider", {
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

safeCall(Tabs.Other, "Section", { Title = "Thông Tin Tác Giả" })

safeCall(Tabs.Other, "Button", {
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

safeCall(Tabs.Other, "Paragraph", {
    Title = "GIỚI THIỆU HOÀNG KIM MODER",
    Desc = "Bản mod được Việt hoá và phát triển bởi Hoàng Kim Moder. Chúc bạn trải nghiệm game mượt mà và vui vẻ!",
    Color = "Green",
    Locked = false,
})

-- =========================================================
-- ĐĂNG KÝ NÚT NỔI & TAB FLOATING CHO CÁC CHỨC NĂNG CÒN LẠI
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
        id = "TreeAura",
        label = "Tree Aura",
        defaultPos = UDim2.fromOffset(485, 20),
        getState = function() return getgenv().TreeAuraActive end,
        setState = function(state) getgenv().TreeAuraActive = (state == true); refreshAllFloatingButtons() end
    },
    {
        id = "TeleFarmLua",
        label = "Tele Farm Lửa",
        defaultPos = UDim2.fromOffset(485, 120),
        getState = function() return getgenv().TeleFarmLuaEnabled end,
        setState = function(state) getgenv().TeleFarmLuaEnabled = (state == true); refreshAllFloatingButtons() end
    },
}

safeCall(Tabs.Floating, "Section", { Title = "Quản Lý Nút Nổi Kéo Thả Tự Do" })

safeCall(Tabs.Floating, "Button", {
    Title = "Hiện Tất Cả Nút Nổi",
    Callback = function()
        for _, item in pairs(FloatingRegistry) do
            item.setFloatingVisible(true)
        end
    end
})

safeCall(Tabs.Floating, "Button", {
    Title = "Ẩn Tất Cả Nút Nổi",
    Callback = function()
        for _, item in pairs(FloatingRegistry) do
            item.setFloatingVisible(false)
        end
    end
})

safeCall(Tabs.Floating, "Button", {
    Title = "Đặt Lại Vị Trí Mặc Định Tất Cả Nút Nổi",
    Callback = function()
        for _, item in pairs(FloatingRegistry) do
            item.resetPos()
        end
    end
})

safeCall(Tabs.Floating, "Section", { Title = "Bật / Tắt Nút Nổi Từng Chức Năng" })

for _, def in ipairs(floatDefinitions) do
    registerFloatingFeature(def)
    safeCall(Tabs.Floating, "Toggle", {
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

    getgenv().TeleFarmLuaEnabled = false
    getgenv().KillAuraActive = false
    getgenv().TreeAuraActive = false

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
