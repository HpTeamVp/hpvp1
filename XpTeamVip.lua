local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local PlayerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui")

local function hrpOfMe()
    local c = LocalPlayer.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function getCFrameOf(inst)
    if not inst then return nil end
    if inst:IsA("Model") then
        local ok, cf = pcall(function() return inst:GetPivot() end)
        if ok then return cf end
    elseif inst:IsA("BasePart") then
        return inst.CFrame
    end
    return nil
end

do
    local titleGui = Instance.new("ScreenGui")
    titleGui.Name = "XpTeamVipTitle"
    titleGui.ResetOnSpawn = false
    titleGui.IgnoreGuiInset = true
    titleGui.DisplayOrder = 100
    titleGui.Parent = PlayerGui

    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.AnchorPoint = Vector2.new(0.5, 0)
    title.Position = UDim2.new(0.5, 0, 0, 6)
    title.Size = UDim2.fromOffset(300, 30)
    title.Font = Enum.Font.GothamBlack
    title.TextSize = 20
    title.TextStrokeTransparency = 0
    title.RichText = true
    title.Parent = titleGui

    local TITLE_TEXT = "ˣᵖ ᵀᵉᵃᵐ ⱽᵖ"
    local COLORS = { "#FF0000", "#FF7F00", "#FFFF00", "#00FF00", "#00FFFF", "#0000FF", "#8B00FF" }
    local lastShift = -1
    RunService.RenderStepped:Connect(function()
        local shift = math.floor(os.clock() * 8)
        if shift == lastShift then return end
        lastShift = shift
        local parts = {}
        local i = 0
        for _, code in utf8.codes(TITLE_TEXT) do
            i += 1
            local color = COLORS[(i - shift) % #COLORS + 1]
            parts[i] = '<font color="' .. color .. '">' .. utf8.char(code) .. '</font>'
        end
        title.Text = table.concat(parts)
    end)
end

do
    local UIS = game:GetService("UserInputService")

    local floatGui = Instance.new("ScreenGui")
    floatGui.Name = "XpTeamVipButtons"
    floatGui.ResetOnSpawn = false
    floatGui.IgnoreGuiInset = true
    floatGui.DisplayOrder = 9999
    floatGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    floatGui.Parent = (type(gethui) == "function" and gethui()) or PlayerGui

    local function makeFreeDraggable(guiObject, onFinishDrag)
        local dragging = false
        local moved = false
        local activeInput = nil
        local dragEndConn = nil
        local dragStart = Vector2.zero
        local startPos = UDim2.new()

        guiObject.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                moved = false
                activeInput = input
                dragStart = input.Position
                startPos = guiObject.Position

                if dragEndConn then dragEndConn:Disconnect() end
                dragEndConn = input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then
                        if dragEndConn then dragEndConn:Disconnect() dragEndConn = nil end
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

    local function addFloatingButton(label, position, getState, setState, oneShot)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.fromOffset(124, 42)
        btn.Position = position
        btn.BackgroundTransparency = 0.08
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11
        btn.TextColor3 = Color3.fromRGB(245, 247, 255)
        btn.TextWrapped = true
        btn.Active = true
        btn.Parent = floatGui

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 10)
        corner.Parent = btn

        local stroke = Instance.new("UIStroke")
        stroke.Thickness = 1.6
        stroke.Color = Color3.fromRGB(0, 0, 0)
        stroke.Parent = btn

        local function refreshBtn()
            local active = getState() == true
            btn.Text = oneShot and label or (label .. "\n" .. (active and "[ ON ]" or "[ OFF ]"))
            btn.BackgroundColor3 = active and Color3.fromRGB(34, 132, 78) or Color3.fromRGB(36, 39, 52)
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
            setState(not getState())
            refreshBtn()
        end)

        refreshBtn()
        return btn
    end

    local TeleFarmCfg = {
        Range = 400,
        Delay = 0.14,
        OffsetY = 3,
    }
    local TELE_FARM_ITEMS = {
        ["Bamboo"] = true,
        ["Chair"] = true,
        ["table"] = true,
        ["Wooden Pallete"] = true,
        ["Wooden Plank"] = true,
        ["Wooden"] = true,
        ["Log"] = true,
        ["Bench"] = true,
    }
    local teleFarmOn = false
    local teleFarmRunning = false

    local function teleFarmTo(cf)
        local hrp = hrpOfMe()
        if hrp and cf then
            pcall(function()
                hrp.CFrame = cf + Vector3.new(0, TeleFarmCfg.OffsetY, 0)
            end)
        end
    end

    local function teleFarmGetRemote(name)
        local events = ReplicatedStorage:FindFirstChild("Events")
        local gameplay = events and events:FindFirstChild("Gameplay")
        return gameplay and gameplay:FindFirstChild(name)
    end

    local function teleFarmStep()
        local hrp = hrpOfMe()
        if not hrp then return end
        local carryables = Workspace:FindFirstChild("_Carryables")
        local raft = Workspace:FindFirstChild("_Raft")
        if not (carryables and raft) then return end
        local pickRemote = teleFarmGetRemote("PickUpCarryable")
        local dropRemote = teleFarmGetRemote("DropCarryable")
        if not (pickRemote and dropRemote) then return end

        local origin = hrp.Position
        for _, item in ipairs(carryables:GetChildren()) do
            if not teleFarmOn then break end
            if TELE_FARM_ITEMS[item.Name] then
                local itemCF = getCFrameOf(item)
                if itemCF and (itemCF.Position - (hrpOfMe() or hrp).Position).Magnitude <= TeleFarmCfg.Range then
                    teleFarmTo(itemCF)
                    task.wait(TeleFarmCfg.Delay)
                    local args = { item }
                    pcall(function()
                        pickRemote:FireServer(table.unpack(args))
                    end)
                    task.wait(TeleFarmCfg.Delay)

                    teleFarmTo(getCFrameOf(raft))
                    task.wait(TeleFarmCfg.Delay)
                    pcall(function()
                        dropRemote:FireServer()
                    end)
                    task.wait(TeleFarmCfg.Delay)
                end
            end
        end
    end

    local function setTeleFarm(state)
        teleFarmOn = (state == true)
        if teleFarmOn and not teleFarmRunning then
            teleFarmRunning = true
            task.spawn(function()
                while teleFarmOn do
                    pcall(teleFarmStep)
                    task.wait(0.1)
                end
                teleFarmRunning = false
            end)
        end
    end

    local TeleFarmNenCfg = {
        Range = 400,
        Delay = 0.14,
    }
    local TELE_FARM_NEN_ITEMS = {
        "Bamboo",
        "Chair",
        "Table",
        "Wooden Pallete",
        "Wooden Plank",
        "Wooden",
        "Log",
        "Metal",
        "Sheet",
        "Barrel",
        "Military",
        "Shell",
        "Rusty",
        "Anchor",
        "Pipe",
        "Bench",
        "Steel",
        "Bar",
    }

    local function teleFarmNenMatch(name)
        if string.find(name, "Spear", 1, true) then return false end
        for _, keyword in ipairs(TELE_FARM_NEN_ITEMS) do
            if string.find(name, keyword, 1, true) then
                return true
            end
        end
        return false
    end
    local teleFarmNenOn = false
    local teleFarmNenRunning = false
    local teleFarmNenDone = setmetatable({}, { __mode = "k" })

    local nenPartTargetCache = nil
    local function teleFarmNenGetTargetCF()
        if not (nenPartTargetCache and nenPartTargetCache.Parent) then
            nenPartTargetCache = Workspace:FindFirstChild("PartTarget", true)
        end
        return getCFrameOf(nenPartTargetCache)
    end

    local function teleFarmNenWaitArrive()
        for _ = 1, 30 do
            local cf = teleFarmNenGetTargetCF()
            local hrp = hrpOfMe()
            if not (cf and hrp) then return end
            if (hrp.Position - cf.Position).Magnitude < 8 then return end
            teleFarmTo(cf)
            task.wait(0.05)
        end
    end

    local function teleFarmNenAtTarget(item)
        local targetCF = teleFarmNenGetTargetCF()
        if not targetCF then
            return teleFarmNenDone[item] == true
        end
        local itemCF = getCFrameOf(item)
        if not itemCF then return false end
        return (itemCF.Position - targetCF.Position).Magnitude < 20
    end

    local function teleFarmNenStep()
        local hrp = hrpOfMe()
        if not hrp then return end
        local carryables = Workspace:FindFirstChild("_Carryables")
        if not carryables then return end
        local pickRemote = teleFarmGetRemote("PickUpCarryable")
        local dropRemote = teleFarmGetRemote("DropCarryable")
        if not (pickRemote and dropRemote) then return end

        local origin = hrp.Position
        for _, item in ipairs(carryables:GetChildren()) do
            if not teleFarmNenOn then break end
            if teleFarmNenMatch(item.Name) and not teleFarmNenAtTarget(item) then
                local itemCF = getCFrameOf(item)
                if itemCF and (itemCF.Position - (hrpOfMe() or hrp).Position).Magnitude <= TeleFarmNenCfg.Range then
                    teleFarmTo(itemCF)
                    task.wait(TeleFarmNenCfg.Delay)
                    local args = { item }
                    pcall(function()
                        pickRemote:FireServer(table.unpack(args))
                    end)
                    task.wait(TeleFarmNenCfg.Delay)

                    local targetCF = teleFarmNenGetTargetCF()
                    if not targetCF then
                        teleFarmNenDone[item] = true
                    end
                    if targetCF then
                        teleFarmTo(targetCF)
                        teleFarmNenWaitArrive()
                    end
                    task.wait(TeleFarmNenCfg.Delay)
                    pcall(function()
                        dropRemote:FireServer()
                    end)
                    task.wait(TeleFarmNenCfg.Delay)
                end
            end
        end
    end

    local function setTeleFarmNen(state)
        teleFarmNenOn = (state == true)
        if teleFarmNenOn then
            for k in pairs(teleFarmNenDone) do
                teleFarmNenDone[k] = nil
            end
        end
        if teleFarmNenOn and not teleFarmNenRunning then
            teleFarmNenRunning = true
            task.spawn(function()
                while teleFarmNenOn do
                    pcall(teleFarmNenStep)
                    task.wait(0.1)
                end
                teleFarmNenRunning = false
            end)
        end
    end

    local FLY_SPEED = 150
    local flyOn = false
    local flyUp, flyDown = false, false
    local flyObjects = {}
    local noClipSnap = {}
    local noClipConn = nil
    local oldPlatformStand = nil

    local function setNoClip(on)
        if on then
            if noClipConn then return end
            noClipConn = RunService.Stepped:Connect(function()
                local c = LocalPlayer.Character
                if not c then return end
                for _, p in ipairs(c:GetDescendants()) do
                    if p:IsA("BasePart") then
                        if noClipSnap[p] == nil then noClipSnap[p] = p.CanCollide end
                        if p.CanCollide then p.CanCollide = false end
                    end
                end
            end)
        elseif noClipConn then
            noClipConn:Disconnect()
            noClipConn = nil
            for p, v in pairs(noClipSnap) do
                if p.Parent then p.CanCollide = v end
            end
            table.clear(noClipSnap)
        end
    end

    local upButton, downButton

    local function makeArrowButton(text, offsetY)
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(46, 46)
        b.AnchorPoint = Vector2.new(1, 0.5)
        b.Position = UDim2.new(1, -18, 0.5, offsetY)
        b.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
        b.BackgroundTransparency = 0.05
        b.Font = Enum.Font.GothamBold
        b.TextSize = 16
        b.TextColor3 = Color3.fromRGB(245, 247, 255)
        b.Text = text
        b.Visible = false
        b.Active = true
        b.Parent = floatGui
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 10)
        corner.Parent = b
        return b
    end

    upButton = makeArrowButton("▲", -26)
    downButton = makeArrowButton("▼", 26)

    local function isPress(input)
        return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
    end

    upButton.InputBegan:Connect(function(input) if isPress(input) then flyUp = true end end)
    upButton.InputEnded:Connect(function(input) if isPress(input) then flyUp = false end end)
    downButton.InputBegan:Connect(function(input) if isPress(input) then flyDown = true end end)
    downButton.InputEnded:Connect(function(input) if isPress(input) then flyDown = false end end)

    UIS.InputBegan:Connect(function(i, gp)
        if gp then return end
        if i.KeyCode == Enum.KeyCode.E then flyUp = true end
        if i.KeyCode == Enum.KeyCode.Q then flyDown = true end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.KeyCode == Enum.KeyCode.E then flyUp = false end
        if i.KeyCode == Enum.KeyCode.Q then flyDown = false end
    end)

    local function stopFlight()
        for _, x in ipairs(flyObjects) do
            if typeof(x) == "RBXScriptConnection" then x:Disconnect() else x:Destroy() end
        end
        table.clear(flyObjects)
        local c = LocalPlayer.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        if h and oldPlatformStand ~= nil then h.PlatformStand = oldPlatformStand end
        oldPlatformStand = nil
    end

    local function startFlight()
        local c = LocalPlayer.Character
        local hrp = c and c:FindFirstChild("HumanoidRootPart")
        local hum = c and c:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum then return false end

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
        table.insert(flyObjects, bv)
        table.insert(flyObjects, bg)

        oldPlatformStand = hum.PlatformStand
        hum.PlatformStand = true

        table.insert(flyObjects, RunService.Heartbeat:Connect(function()
            local cam = Workspace.CurrentCamera
            if not hrp.Parent or not cam or hum.Health <= 0 then return end
            local look = cam.CFrame.LookVector
            bg.CFrame = CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0)
            local inp = (flyUp and 1 or 0) - (flyDown and 1 or 0)
            local dir = hum.MoveDirection
            bv.Velocity = Vector3.new(dir.X * FLY_SPEED, inp * math.min(FLY_SPEED, 30), dir.Z * FLY_SPEED)
        end))
        return true
    end

    local function setFlyNoClip(on)
        stopFlight()
        flyOn = on == true and startFlight()
        setNoClip(flyOn)
        flyUp, flyDown = false, false
        upButton.Visible = flyOn
        downButton.Visible = flyOn
    end

    LocalPlayer.CharacterAdded:Connect(function(char)
        table.clear(noClipSnap)
        oldPlatformStand = nil
        char:WaitForChild("HumanoidRootPart", 10)
        char:WaitForChild("Humanoid", 10)
        task.wait(0.3)
        if flyOn then setFlyNoClip(true) end
    end)

    addFloatingButton("Tele Farm Lửa", UDim2.fromOffset(8, 63), function() return teleFarmOn end, setTeleFarm)
    addFloatingButton("Tele Farm Nén", UDim2.fromOffset(8, 109), function() return teleFarmNenOn end, setTeleFarmNen)
    addFloatingButton("Fly Air + No Clip", UDim2.fromOffset(8, 155), function() return flyOn end, setFlyNoClip)

    local seaShellRunning = false
    local SEASHELL_RANGE = 300

    local function seaShellRun()
        if seaShellRunning then return end
        local startHrp = hrpOfMe()
        if not startHrp then
            warn("[XpTeamVip] Chưa có nhân vật")
            return
        end
        seaShellRunning = true
        local origin = startHrp.CFrame
        task.spawn(function()
            local visited = {}
            while true do
                local hrp = hrpOfMe()
                if not hrp then break end
                local bestCF, bestD, bestObj = nil, SEASHELL_RANGE, nil
                for _, obj in ipairs(Workspace:GetDescendants()) do
                    if not visited[obj] and (obj:IsA("Model") or obj:IsA("BasePart"))
                        and string.find(string.lower(obj.Name), "seashell", 1, true) then
                        local cf = getCFrameOf(obj)
                        if cf then
                            local d = (cf.Position - hrp.Position).Magnitude
                            if d <= bestD then
                                bestD = d
                                bestCF = cf
                                bestObj = obj
                            end
                        end
                    end
                end
                if not bestObj then break end
                visited[bestObj] = true
                teleFarmTo(bestCF)
                task.wait(0.15)
            end
            local hrpEnd = hrpOfMe()
            if hrpEnd then
                pcall(function()
                    hrpEnd.CFrame = origin
                end)
            end
            seaShellRunning = false
        end)
    end

    addFloatingButton("Farm Seashell", UDim2.fromOffset(8, 201), function() return false end, seaShellRun, true)

    local autoChestOn = false
    local autoChestBusy = false
    local autoChestRun = 0
    local visitedChests = setmetatable({}, { __mode = "k" })
    local currentChest = nil
    local chestButton = nil

    local function isChest(obj)
        return (obj:IsA("Model") or obj:IsA("BasePart")) and string.find(string.lower(obj.Name), "chest", 1, true) ~= nil
    end

    local function findNextChest()
        local hrp = hrpOfMe()
        if not hrp then return nil end
        local best, bestDist = nil, math.huge
        local crates = Workspace:FindFirstChild("_Crates")
        if not crates then return nil end
        for _, obj in ipairs(crates:GetChildren()) do
            if not visitedChests[obj] and isChest(obj) then
                local cf = getCFrameOf(obj)
                if cf then
                    local d = (cf.Position - hrp.Position).Magnitude
                    if d < bestDist then
                        best, bestDist = obj, d
                    end
                end
            end
        end
        return best, bestDist
    end

    local function refreshChestButton()
        if autoChestBusy then return end
        local chest, dist = nil, nil
        if autoChestOn then chest, dist = findNextChest() end
        currentChest = chest
        chestButton.Visible = chest ~= nil
        if chest then
            chestButton.Text = "Hiện Chest\n" .. chest.Name .. " (" .. math.floor(dist) .. ")"
        end
    end

    local function openCurrentChest()
        local chest = currentChest
        if not autoChestOn or autoChestBusy or not chest or not chest.Parent then return end
        autoChestBusy = true
        task.spawn(function()
            local ok, err = pcall(function()
                local prompt = chest:FindFirstChild("OpenCrate", true)
                if not (prompt and prompt:IsA("ProximityPrompt")) then
                    visitedChests[chest] = true
                    return
                end
                teleFarmTo(getCFrameOf(prompt.Parent) or getCFrameOf(chest))
                task.wait(0.5)
                if not autoChestOn then return end
                visitedChests[chest] = true
                prompt.HoldDuration = 0
                fireproximityprompt(prompt)
                task.wait(1)
            end)
            if not ok then warn("[XpTeamVip] Mở rương lỗi: " .. tostring(err)) end
            autoChestBusy = false
            refreshChestButton()
        end)
    end

    local function setAutoChest(state)
        state = state == true
        if state == autoChestOn then return end
        autoChestOn = state
        autoChestRun += 1
        local run = autoChestRun
        if state then
            task.spawn(function()
                while autoChestOn and run == autoChestRun do
                    pcall(refreshChestButton)
                    task.wait(1)
                end
            end)
        else
            chestButton.Visible = false
            teleFarmTo(getCFrameOf(Workspace:FindFirstChild("_Raft")))
        end
    end

    addFloatingButton("Auto Mở Rương", UDim2.new(1, -150, 0, 104), function() return autoChestOn end, setAutoChest)
    chestButton = addFloatingButton("Hiện Chest", UDim2.new(1, -211, 0, 26), function() return false end, openCurrentChest, true)
    chestButton.Visible = false
end

do
    local WALK_SPEED = 50
    RunService.Heartbeat:Connect(function()
        local c = LocalPlayer.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        if h and h.WalkSpeed ~= WALK_SPEED then h.WalkSpeed = WALK_SPEED end
    end)
end

do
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
                a.Density, a.Haze = 0, 0
            end
        end
    end
    apply()
    local acc = 0
    RunService.Heartbeat:Connect(function(dt)
        acc += dt
        if acc >= 0.5 then
            acc = 0
            apply()
        end
    end)
end

do
    local AUTO_SHOOT_WEAPONS = { "Snowball Launcher", "Crossbow", "Flintlock", "Ghost Blaster", "Bone Rifle", "Rifle", "Blunderbuss" }
    local autoShootCounter = 1

    local function validate(model)
        if not model or not model.Parent or not model:IsA("Model") then return nil end
        if model == LocalPlayer.Character or Players:GetPlayerFromCharacter(model) then return nil end
        local hum = model:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health <= 0 then return nil end
        local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
        if not root then return nil end
        return hum, root
    end

    local function autoShootTarget()
        local hrp = hrpOfMe()
        local debris = Workspace:FindFirstChild("_Debris")
        local npcs = debris and debris:FindFirstChild("NPCs")
        if not (hrp and npcs) then return nil end
        local bestRoot, bestDist = nil, math.huge
        local losParams = RaycastParams.new()
        losParams.FilterType = Enum.RaycastFilterType.Exclude
        losParams.FilterDescendantsInstances = { LocalPlayer.Character, npcs }
        losParams.RespectCanCollide = true
        for _, model in ipairs(npcs:GetDescendants()) do
            if model:IsA("Model") and (model:FindFirstChildOfClass("Humanoid") or model.Parent == npcs) then
                local _, root = validate(model)
                if root then
                    local dist = (root.Position - hrp.Position).Magnitude
                    if dist < bestDist and not Workspace:Raycast(hrp.Position, root.Position - hrp.Position, losParams) then
                        bestRoot, bestDist = root, dist
                    end
                end
            end
        end
        return bestRoot
    end

    local function autoShootStep()
        local character = LocalPlayer.Character
        local hum = character and character:FindFirstChildOfClass("Humanoid")
        if not (hum and hum.Health > 0) then return end

        local weapons = {}
        for _, name in ipairs(AUTO_SHOOT_WEAPONS) do
            local tool = character:FindFirstChild(name)
            if tool then table.insert(weapons, tool) end
        end

        local target = #weapons > 0 and autoShootTarget()
        if not target then return end
        for _, weapon in ipairs(weapons) do
            local remote = weapon:FindFirstChild("MouseEvent")
            if remote then
                local args = {
                    [1] = target.Position,
                    [2] = autoShootCounter,
                }
                autoShootCounter += 1
                pcall(function()
                    remote:FireServer(table.unpack(args))
                end)
            end
        end
    end

    task.spawn(function()
        while true do
            pcall(autoShootStep)
            task.wait()
        end
    end)
end

do
    local FRUIT_SET = { Mushroom = true, Blueberry = true, Watermelon = true }
    local AutoFruitCfg = { Range = 80 }
    local autoFruitFired = false

    local function autoFruitFindItem(carryables)
        local hrp = hrpOfMe()
        if not hrp then return nil end
        for _, obj in ipairs(carryables:GetDescendants()) do
            if FRUIT_SET[obj.Name] and (obj:IsA("Model") or obj:IsA("BasePart")) then
                local cf = getCFrameOf(obj)
                if cf and (cf.Position - hrp.Position).Magnitude <= AutoFruitCfg.Range then
                    return obj
                end
            end
        end
        return nil
    end

    task.spawn(function()
        while true do
            pcall(function()
                autoFruitFired = false
                local carryables = Workspace:FindFirstChild("_Carryables")
                local events = ReplicatedStorage:FindFirstChild("Events")
                local gameplay = events and events:FindFirstChild("Gameplay")
                local interact = gameplay and gameplay:FindFirstChild("InteractCarryable")
                local fruit = carryables and autoFruitFindItem(carryables)
                if interact and fruit then
                    local args = {
                        [1] = fruit,
                    }
                    interact:FireServer(table.unpack(args))
                    autoFruitFired = true
                end
            end)
            task.wait(autoFruitFired and 0.15 or 0.3)
        end
    end)
end

do
    local ESP_GREEN = Color3.fromRGB(0, 255, 0)
    local espLines = {}
    local espHolo = {}
    local espGui = nil
    local espErrWarned = false

    local function espGetGui()
        if espGui and espGui.Parent then return espGui end
        local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui")
        espGui = Instance.new("ScreenGui")
        espGui.Name = "HKM_ESP"
        espGui.ResetOnSpawn = false
        espGui.IgnoreGuiInset = true
        espGui.DisplayOrder = 50
        espGui.Parent = pg
        return espGui
    end

    local function espGetLine(model)
        local line = espLines[model]
        if line and line.Parent then return line end
        line = Instance.new("Frame")
        line.BorderSizePixel = 0
        line.Visible = false
        line.AnchorPoint = Vector2.new(0.5, 0.5)
        line.BackgroundColor3 = ESP_GREEN
        line.Parent = espGetGui()
        espLines[model] = line
        return line
    end

    local function espHoloSet(model, on)
        local h = espHolo[model]
        if on then
            if not h or h.Parent ~= model then
                h = Instance.new("Highlight")
                h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                h.FillColor = ESP_GREEN
                h.OutlineColor = ESP_GREEN
                h.FillTransparency = 0.6
                h.Adornee = model
                h.Parent = model
                espHolo[model] = h
            end
        elseif h then
            pcall(function() h:Destroy() end)
            espHolo[model] = nil
        end
    end

    local function espDrawLine(model, cam)
        local line = espGetLine(model)
        local cf = model:GetBoundingBox()
        local rp = cam:WorldToViewportPoint(cf.Position)
        local vs = cam.ViewportSize
        if rp.Z > 0 then
            local ax, ay = vs.X / 2, 0
            local bx, by = rp.X, rp.Y
            local dx, dy = bx - ax, by - ay
            line.Position = UDim2.fromOffset((ax + bx) / 2, (ay + by) / 2)
            line.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), 1.5)
            line.Rotation = math.deg(math.atan2(dy, dx))
            line.Visible = true
        else
            line.Visible = false
        end
    end

    local function espStep()
        local cam = Workspace.CurrentCamera
        local myRoot = hrpOfMe()
        local debris = Workspace:FindFirstChild("_Debris")
        local npcFolder = debris and debris:FindFirstChild("NPCs")

        local alive = {}
        if cam and myRoot and npcFolder then
            for _, model in ipairs(npcFolder:GetDescendants()) do
                if model:IsA("Model") and (model.Parent == npcFolder or model:FindFirstChildOfClass("Humanoid")) then
                    local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
                    if root then
                        alive[model] = true
                        espHoloSet(model, true)
                        espDrawLine(model, cam)
                    end
                end
            end
        end

        for model, line in pairs(espLines) do
            if not alive[model] then
                pcall(function() line:Destroy() end)
                espLines[model] = nil
            end
        end
        for model in pairs(espHolo) do
            if not alive[model] then espHoloSet(model, false) end
        end
    end

    RunService.RenderStepped:Connect(function()
        local ok, err = pcall(espStep)
        if not ok and not espErrWarned then
            espErrWarned = true
            warn("[XpTeamVip] ESP lỗi: " .. tostring(err))
        end
    end)
end

do
    local KILL_AURA_LOOP_DELAY = 0.1
    local killAuraRadius = 150
    local killAuraHitCounter = 1
    local killAuraMaxTargets = 5

    local function killAuraWeaponRemote()
        local names, seen = {}, {}
        local character = LocalPlayer.Character
        if character then
            for _, child in ipairs(character:GetChildren()) do
                if child:IsA("Tool") then
                    local name = nil
                    if string.find(child.Name, "Spear", 1, true) then
                        name = "SpearHit"
                    elseif string.find(child.Name, "Sword", 1, true) or string.find(child.Name, "Scythe", 1, true) or string.find(child.Name, "Trident", 1, true) or string.find(child.Name, "Cutlass", 1, true) or string.find(child.Name, "Monk Staff", 1, true) then
                        name = "SwordHit"
                    elseif string.find(child.Name, "Axe", 1, true) then
                        name = "AxeHit"
                    end
                    if name and not seen[name] then
                        seen[name] = true
                        table.insert(names, name)
                    end
                end
            end
        end
        return names
    end

    local function killAuraStep()
        local character = LocalPlayer.Character
        local hrp = character and character:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        local remotes = {}
        local holdingSword = false
        for _, remoteName in ipairs(killAuraWeaponRemote()) do
            local remote = ReplicatedStorage:FindFirstChild(remoteName)
            if remote and remote:IsA("RemoteEvent") then
                table.insert(remotes, remote)
                if remoteName == "SwordHit" then holdingSword = true end
            end
        end
        local debris = Workspace:FindFirstChild("_Debris")
        local npcs = debris and debris:FindFirstChild("NPCs")
        if not (#remotes > 0 and npcs) then return end
        if holdingSword then
            for _, swordTool in ipairs(character:GetChildren()) do
                local swordRemote = swordTool:IsA("Tool") and swordTool:FindFirstChild("Remote")
                if swordRemote and swordRemote:IsA("RemoteEvent") and (string.find(swordTool.Name, "Sword", 1, true) or string.find(swordTool.Name, "Scythe", 1, true) or string.find(swordTool.Name, "Trident", 1, true) or string.find(swordTool.Name, "Cutlass", 1, true) or string.find(swordTool.Name, "Monk Staff", 1, true)) then
                    pcall(function()
                        swordRemote:FireServer("Attack")
                    end)
                end
            end
        end
        local maxHits = killAuraMaxTargets
        local candidates = {}
        for _, mob in ipairs(npcs:GetChildren()) do
            if mob:IsA("Model") then
                local hum = mob:FindFirstChildOfClass("Humanoid")
                local part = mob:FindFirstChild("HumanoidRootPart") or mob:FindFirstChildWhichIsA("BasePart")
                if part and (not hum or hum.Health > 0) then
                    local dist = (part.Position - hrp.Position).Magnitude
                    if dist <= killAuraRadius then
                        table.insert(candidates, { mob = mob, hum = hum, dist = dist })
                    end
                end
            end
        end
        table.sort(candidates, function(a, b) return a.dist < b.dist end)
        local hitCount = 0
        for _, c in ipairs(candidates) do
            if hitCount >= maxHits then break end
            -- Mob có Humanoid dùng "npc_humanoid", mob còn lại dùng "npc_attribute" (quy tắc tạm, cần kiểm tra)
            local attackKind = c.hum and "npc_humanoid" or "npc_attribute"
            for _, hitRemote in ipairs(remotes) do
                local counter = killAuraHitCounter
                killAuraHitCounter += 1
                pcall(function()
                    hitRemote:FireServer(c.mob, attackKind, counter)
                end)
            end
            hitCount += 1
        end
    end

    task.spawn(function()
        while true do
            pcall(killAuraStep)
            task.wait(KILL_AURA_LOOP_DELAY)
        end
    end)
end

do
    local UIS = game:GetService("UserInputService")
    local last = 0
    UIS.JumpRequest:Connect(function()
        local c = LocalPlayer.Character
        local r = c and c:FindFirstChild("HumanoidRootPart")
        local h = c and c:FindFirstChildOfClass("Humanoid")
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
    end)
end

do
    local CHEST_RED = Color3.fromRGB(255, 0, 0)
    local chestHolo = {}

    local function isChest(obj)
        return (obj:IsA("Model") or obj:IsA("BasePart")) and string.find(string.lower(obj.Name), "chest", 1, true) ~= nil
    end

    local function hasChestParent(obj)
        local p = obj.Parent
        while p and p ~= Workspace do
            if isChest(p) or p:FindFirstChildOfClass("Humanoid") then return true end
            p = p.Parent
        end
        return false
    end

    local function chestStep()
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if isChest(obj) and not hasChestParent(obj) then
                local h = chestHolo[obj]
                if not h or h.Parent ~= obj then
                    h = Instance.new("Highlight")
                    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    h.FillColor = CHEST_RED
                    h.OutlineColor = CHEST_RED
                    h.FillTransparency = 0.6
                    h.Adornee = obj
                    h.Parent = obj
                    chestHolo[obj] = h
                end
            end
        end
        for obj in pairs(chestHolo) do
            if not obj:IsDescendantOf(Workspace) then chestHolo[obj] = nil end
        end
    end

    task.spawn(function()
        while true do
            pcall(chestStep)
            task.wait(2)
        end
    end)
end

do
    task.spawn(function()
        while true do
            pcall(function()
                local character = LocalPlayer.Character
                local oar = character and character:FindFirstChild("Oar")
                if oar then
                    ReplicatedStorage.Events.Gameplay.RowBoat:FireServer()
                    oar.RemoteEvent:FireServer()
                end
            end)
            task.wait(0.1)
        end
    end)
end
