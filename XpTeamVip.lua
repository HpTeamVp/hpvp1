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
