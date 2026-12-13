-- Script Việt Hoá bởi Hoàng Kim Moder
local function loadWindUI()
    local urls = {
        "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua",
        "https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua",
        "https://raw.githubusercontent.com/Footagesus/WindUI/main/main.lua",
    }
    for _, url in ipairs(urls) do
        local ok, raw = pcall(function()
            return game:HttpGet(url)
        end)
        if ok and type(raw) == "string" and #raw > 500 then
            local fn, loadErr = loadstring(raw)
            if type(fn) == "function" then
                local runOk, lib = pcall(fn)
                if runOk and lib then
                    return lib
                end
            else
                warn("[WindUI] loadstring err:", loadErr)
            end
        end
    end
    return nil
end

local WindUI = loadWindUI()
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

local function getSafeGuiParents()
    local parents = { PlayerGui }
    pcall(function()
        if type(gethui) == "function" then
            local hui = gethui()
            if hui and hui ~= PlayerGui then
                table.insert(parents, hui)
            end
        end
    end)
    pcall(function()
        if CoreGui and CoreGui ~= PlayerGui then
            table.insert(parents, CoreGui)
        end
    end)
    return parents
end

local Window = nil
if WindUI and type(WindUI.CreateWindow) == "function" then
    local okWin, winRes = pcall(function()
        return WindUI:CreateWindow({
            Folder = "HoangKimModer",
            Title = "HOÀNG KIM MODER",
            Icon = "star",
            Author = "Hoàng Kim Moder",
            Theme = "Dark",
            Size = UDim2.fromOffset(500, 350),
            HasOutline = true,
        })
    end)
    if okWin and winRes then
        Window = winRes
    end
end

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
    for _, guiParent in ipairs(getSafeGuiParents()) do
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

local dummyTab = {}
setmetatable(dummyTab, {
    __index = function(_, k)
        return function() return dummyTab end
    end
})

local function safeCreateTab(title, icon)
    if not Window or type(Window.Tab) ~= "function" then
        return dummyTab
    end
    local ok, tab = pcall(function()
        return Window:Tab({ Title = title, Icon = icon })
    end)
    if ok and tab then
        return tab
    end
    local ok2, tab2 = pcall(function()
        return Window:Tab({ Title = title })
    end)
    if ok2 and tab2 then
        return tab2
    end
    return dummyTab
end

local Tabs = {
    Main = safeCreateTab("Main", "star"),
    AutoDays = safeCreateTab("Auto Farm", "sun"),
    Hitbox = safeCreateTab("Hitbox Model", "target"),
    Bring = safeCreateTab("Kéo Vật Phẩm", "package"),
    Teleport = safeCreateTab("Tele", "rocket"),
    Khac = safeCreateTab("Khác", "sliders"),
    AutoEquip = safeCreateTab("Auto Trang Bị", "shield"),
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
-- MODULE: ALL MOD IM (TẮT HOẠT ĐỘNG MOD + ĐỨNG YÊN + BẤT ĐỘNG - TỐI ƯU CHỐNG LAG)
-- =========================================================
getgenv().AllModImActive = false
local allModImRunning = false
local allModImFrozenParts = setmetatable({}, { __mode = "k" })
local allModImHumanoidSnap = setmetatable({}, { __mode = "k" })
local allModImProcessedModels = setmetatable({}, { __mode = "k" })
local allModImAddedConns = {}

local ALL_MOD_IM_KEYWORDS = {
    "wolf",
    "alpha",
    "bunny",
    "cultist",
    "crossbow",
    "bear",
    "polar",
    "arctic",
    "fox",
    "mammoth",
    "alien",
    "elite",
    "npc",
    "mob",
    "enemy",
}

local function disconnectAllModImListeners()
    for _, conn in ipairs(allModImAddedConns) do
        pcall(function()
            conn:Disconnect()
        end)
    end
    table.clear(allModImAddedConns)
end

local function isMobOrNpcModel(model)
    if not model or not model:IsA("Model") or model == LocalPlayer.Character then
        return false
    end
    if Players:GetPlayerFromCharacter(model) then
        return false
    end
    if model:FindFirstChildOfClass("Humanoid") then
        return true
    end
    local n = tostring(model.Name or ""):lower()
    for _, kw in ipairs(ALL_MOD_IM_KEYWORDS) do
        if n:find(kw, 1, true) then
            return true
        end
    end
    return false
end

local function freezeMobPart(part)
    if not part or not part:IsA("BasePart") or not part.Parent then
        return
    end
    pcall(function()
        if allModImFrozenParts[part] == nil then
            allModImFrozenParts[part] = {
                Anchored = part.Anchored,
                AssemblyLinearVelocity = part.AssemblyLinearVelocity,
                AssemblyAngularVelocity = part.AssemblyAngularVelocity,
            }
        end
        if not part.Anchored then
            part.Anchored = true
        end
        if part.AssemblyLinearVelocity ~= Vector3.zero then
            part.AssemblyLinearVelocity = Vector3.zero
        end
        if part.AssemblyAngularVelocity ~= Vector3.zero then
            part.AssemblyAngularVelocity = Vector3.zero
        end
    end)
end

local function freezeSingleMobModel(model, forceReapply)
    if not getgenv().AllModImActive then
        return
    end
    if not isMobOrNpcModel(model) then
        return
    end

    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum then
        pcall(function()
            if allModImHumanoidSnap[hum] == nil then
                allModImHumanoidSnap[hum] = {
                    WalkSpeed = hum.WalkSpeed,
                    JumpPower = hum.JumpPower,
                    JumpHeight = hum.JumpHeight,
                    AutoRotate = hum.AutoRotate,
                }
            end
            if hum.WalkSpeed ~= 0 then hum.WalkSpeed = 0 end
            if hum.JumpPower ~= 0 then hum.JumpPower = 0 end
            if hum.JumpHeight ~= 0 then hum.JumpHeight = 0 end
            if hum.AutoRotate ~= false then hum.AutoRotate = false end
        end)
    end

    if not allModImProcessedModels[model] or forceReapply then
        allModImProcessedModels[model] = true
        for _, desc in ipairs(model:GetDescendants()) do
            if not getgenv().AllModImActive then
                break
            end
            if desc:IsA("BasePart") then
                freezeMobPart(desc)
            end
        end
    else
        local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
        if root and root:IsA("BasePart") then
            freezeMobPart(root)
        end
    end
end

local function bindAllModImWatchers()
    disconnectAllModImListeners()

    local charsFolder = Workspace:FindFirstChild("Characters")
    if charsFolder then
        table.insert(allModImAddedConns, charsFolder.ChildAdded:Connect(function(child)
            if getgenv().AllModImActive and child:IsA("Model") then
                task.defer(function()
                    if getgenv().AllModImActive and child.Parent then
                        freezeSingleMobModel(child, true)
                    end
                end)
            end
        end))
        table.insert(allModImAddedConns, charsFolder.DescendantAdded:Connect(function(desc)
            if getgenv().AllModImActive and desc:IsA("BasePart") then
                local ancestorModel = desc:FindFirstAncestorOfClass("Model")
                if ancestorModel and isMobOrNpcModel(ancestorModel) then
                    freezeMobPart(desc)
                end
            end
        end))
    end

    table.insert(allModImAddedConns, Workspace.DescendantAdded:Connect(function(desc)
        if not getgenv().AllModImActive then
            return
        end
        if desc:IsA("Model") and isMobOrNpcModel(desc) then
            task.defer(function()
                if getgenv().AllModImActive and desc.Parent then
                    freezeSingleMobModel(desc, true)
                end
            end)
        elseif desc:IsA("BasePart") then
            local ancestorModel = desc:FindFirstAncestorOfClass("Model")
            if ancestorModel and isMobOrNpcModel(ancestorModel) then
                freezeMobPart(desc)
            end
        end
    end))
end

local function restoreAllFrozenMobs()
    for part, snap in pairs(allModImFrozenParts) do
        if part and part.Parent and snap then
            pcall(function()
                part.Anchored = snap.Anchored
                part.AssemblyLinearVelocity = Vector3.zero
                part.AssemblyAngularVelocity = Vector3.zero
            end)
        end
        allModImFrozenParts[part] = nil
    end
    table.clear(allModImFrozenParts)

    for hum, snap in pairs(allModImHumanoidSnap) do
        if hum and hum.Parent and snap then
            pcall(function()
                hum.WalkSpeed = snap.WalkSpeed
                hum.JumpPower = snap.JumpPower
                hum.JumpHeight = snap.JumpHeight
                hum.AutoRotate = snap.AutoRotate
            end)
        end
        allModImHumanoidSnap[hum] = nil
    end
    table.clear(allModImHumanoidSnap)
    table.clear(allModImProcessedModels)
end

local function scanAllModImInChunks()
    local charsFolder = Workspace:FindFirstChild("Characters")
    if charsFolder then
        for _, model in ipairs(charsFolder:GetChildren()) do
            if not getgenv().AllModImActive then
                return
            end
            if model:IsA("Model") then
                freezeSingleMobModel(model, false)
            end
        end
    end

    local allDesc = Workspace:GetDescendants()
    local step = 0
    for i = 1, #allDesc do
        if not getgenv().AllModImActive then
            return
        end
        local desc = allDesc[i]
        if desc and desc.Parent and desc:IsA("Model") and isMobOrNpcModel(desc) then
            freezeSingleMobModel(desc, false)
            step += 1
            if step >= 8 then
                step = 0
                task.wait()
            end
        end
    end
end

local function setAllModImState(state)
    local nextState = (state == true)
    getgenv().AllModImActive = nextState

    if nextState then
        pcall(function()
            if BLOCKED_NPC_REMOTES then
                BLOCKED_NPC_REMOTES.ClientTriggerNPCAttack = true
                BLOCKED_NPC_REMOTES.NPCProjectileDamagePlayer = true
            end
        end)
        pcall(function()
            if type(setNpcGodMode) == "function" then
                setNpcGodMode(true, false)
            end
        end)

        bindAllModImWatchers()

        if not allModImRunning then
            allModImRunning = true
            task.spawn(function()
                while getgenv().AllModImActive do
                    pcall(scanAllModImInChunks)
                    task.wait(0.75)
                end
                disconnectAllModImListeners()
                allModImRunning = false
            end)
        end
    else
        disconnectAllModImListeners()
        restoreAllFrozenMobs()
    end

    if type(refreshAllFloatingButtons) == "function" then
        refreshAllFloatingButtons()
    end
end

-- =========================================================
-- TAB CHÍNH (GODMODE NPC TRÊN FARM CÂY)
-- =========================================================
-- =================================================================
-- =================================================================
-- KILL AURA (ĐỘC LẬP - TỐI ĐA 150 - KHÔNG ID CỐ ĐỊNH - KHÔNG ƯU TIÊN)
-- =================================================================
local killAuraRemoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents") or ReplicatedStorage:WaitForChild("RemoteEvents", 10)
local KillAuraToolDamageObject = killAuraRemoteEvents and (killAuraRemoteEvents:FindFirstChild("ToolDamageObject") or killAuraRemoteEvents:WaitForChild("ToolDamageObject", 10))
local KillAuraEquipItemHandle = killAuraRemoteEvents and (killAuraRemoteEvents:FindFirstChild("EquipItemHandle") or killAuraRemoteEvents:WaitForChild("EquipItemHandle", 10))

local KILL_AURA_MIN_RADIUS = 0
local KILL_AURA_MAX_RADIUS = 150
local KILL_AURA_DEFAULT_RADIUS = 100
local KILL_AURA_LOOP_DELAY = 0.1
local KILL_AURA_EQUIP_COOLDOWN = 1.5
local KILL_AURA_NO_ID_SUFFIX = "_8982038982"

getgenv().KillAuraActive = false
getgenv().KillAuraRadius = KILL_AURA_DEFAULT_RADIUS

local killAuraRunning = false
local killAuraHitCounter = 1
local lastKillAuraEquippedTool = nil
local lastKillAuraEquipTime = 0

local KILL_AURA_WEAPON_KEYWORDS = {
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

local function normalizeKillAuraRadius(val)
	local num = tonumber(val)
	if not num or num ~= num then
		return KILL_AURA_DEFAULT_RADIUS
	end
	return math.clamp(num, KILL_AURA_MIN_RADIUS, KILL_AURA_MAX_RADIUS)
end

local function nextKillAuraDamageId()
	local currentId = tostring(killAuraHitCounter) .. KILL_AURA_NO_ID_SUFFIX
	killAuraHitCounter += 1
	return currentId
end

local function isKillAuraCandidateTool(inst)
	if not inst or not inst:IsA("Instance") then
		return false
	end
	local lowerName = tostring(inst.Name or ""):lower()
	for _, kw in ipairs(KILL_AURA_WEAPON_KEYWORDS) do
		if lowerName:find(kw, 1, true) then
			return true
		end
	end
	if inst:IsA("Tool") then
		return true
	end
	return false
end

local function getAnyKillAuraToolNoId()
	local containers = {
		LocalPlayer:FindFirstChild("Inventory"),
		LocalPlayer:FindFirstChild("Backpack"),
		LocalPlayer.Character,
	}
	for _, container in ipairs(containers) do
		if container then
			for _, item in ipairs(container:GetChildren()) do
				if isKillAuraCandidateTool(item) then
					return item
				end
			end
		end
	end
	return nil
end

local function equipKillAuraTool(tool)
	if not tool or not KillAuraEquipItemHandle then
		return
	end
	local now = os.clock()
	if tool == lastKillAuraEquippedTool and (now - lastKillAuraEquipTime) < KILL_AURA_EQUIP_COOLDOWN then
		return
	end
	lastKillAuraEquippedTool = tool
	lastKillAuraEquipTime = now
	pcall(function()
		if KillAuraEquipItemHandle:IsA("RemoteEvent") then
			KillAuraEquipItemHandle:FireServer("FireAllClients", tool)
		elseif KillAuraEquipItemHandle:IsA("RemoteFunction") then
			KillAuraEquipItemHandle:InvokeServer("FireAllClients", tool)
		end
	end)
end

local function setKillAura(state)
	local nextState = (state == true)
	getgenv().KillAuraActive = nextState
	if type(refreshAllFloatingButtons) == "function" then
		refreshAllFloatingButtons()
	end

	if nextState and not killAuraRunning then
		killAuraRunning = true
		task.spawn(function()
			local charactersFolder = Workspace:FindFirstChild("Characters") or Workspace:WaitForChild("Characters", 10)
			while getgenv().KillAuraActive do
				pcall(function()
					local folder = charactersFolder or Workspace:FindFirstChild("Characters")
					local character = LocalPlayer.Character
					local hrp = character and character:FindFirstChild("HumanoidRootPart")
					if hrp and hrp:IsA("BasePart") and KillAuraToolDamageObject and folder then
						local tool = getAnyKillAuraToolNoId()
						if tool then
							equipKillAuraTool(tool)
							local radius = normalizeKillAuraRadius(getgenv().KillAuraRadius)
							getgenv().KillAuraRadius = radius
							for _, mob in ipairs(folder:GetChildren()) do
								if not getgenv().KillAuraActive then
									break
								end
								if mob:IsA("Model") and mob ~= character then
									local part = mob:FindFirstChild("HumanoidRootPart") or mob:FindFirstChildWhichIsA("BasePart")
									if part and (part.Position - hrp.Position).Magnitude <= radius then
										local dmgId = nextKillAuraDamageId()
										task.spawn(function()
											pcall(function()
												KillAuraToolDamageObject:InvokeServer(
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
				task.wait(KILL_AURA_LOOP_DELAY)
			end
			killAuraRunning = false
		end)
	end
end

local function setKillAuraRadius(val)
	getgenv().KillAuraRadius = normalizeKillAuraRadius(val)
end

-- =========================================================
-- KILL AURA CÂY (NO-HOLD, LỌC AXE, TỰ TĂNG ID, MƯỢT MÀN TỐI ĐA)
-- =========================================================
local TREE_MAX_RANGE = 115
local TREE_MAX_TARGETS = 5
local TREE_LOOP_DELAY = 0.04
local TREE_CACHE_INTERVAL = 2.8
local TREE_MIN_FORCE_RESCAN = 2.0
local TREE_MAX_INFLIGHT = 10
local TREE_ID_SUFFIX = "_8982038982"

getgenv().TreeKillAuraActive = false
local treeKillAuraRunning = false
local treeScannerRunning = false
local treeHitCounter = 1
local cachedTreeTargets = {}
local lastTreeCacheTime = 0
local lastTreeEquippedAxe = nil
local lastTreeEquipTime = 0
local treeInFlightCalls = 0

local TREE_KILL_AURA_KEYWORDS = {
	"tree",
	"sapling",
	"pine",
	"oak",
	"birch",
	"spruce",
	"palm",
	"maple",
	"willow",
	"cedar",
	"fir",
	"bush",
	"shrub",
	"stump",
}

local function nextTreeDamageId()
	local currentId = tostring(treeHitCounter) .. TREE_ID_SUFFIX
	treeHitCounter += 1
	return currentId
end

local function getTreeKillAuraRemotes()
	local remotes = ReplicatedStorage:FindFirstChild("RemoteEvents")
	if not remotes then
		return nil, nil
	end
	local dmgObj = remotes:FindFirstChild("ToolDamageObject")
	local equipObj = remotes:FindFirstChild("EquipItemHandle")
	if dmgObj and dmgObj:IsA("RemoteFunction") then
		return dmgObj, equipObj
	end
	return nil, equipObj
end

local function isTreeAxeName(name)
	return tostring(name or ""):lower():find("axe", 1, true) ~= nil
end

local function findTreeAxeObj()
	local containers = {
		LocalPlayer:FindFirstChild("Inventory"),
		LocalPlayer:FindFirstChild("Backpack"),
		LocalPlayer.Character,
	}
	for _, container in ipairs(containers) do
		if container then
			for _, item in ipairs(container:GetChildren()) do
				if isTreeAxeName(item.Name) then
					return item
				end
			end
		end
	end
	return nil
end

local function fakeEquipTreeAxe(equipRemote, axeObj)
	if not equipRemote or not axeObj then
		return
	end
	local now = os.clock()
	if axeObj == lastTreeEquippedAxe and (now - lastTreeEquipTime) < 2.0 then
		return
	end
	lastTreeEquippedAxe = axeObj
	lastTreeEquipTime = now
	pcall(function()
		if equipRemote:IsA("RemoteEvent") then
			equipRemote:FireServer("FireAllClients", axeObj)
		elseif equipRemote:IsA("RemoteFunction") then
			equipRemote:InvokeServer("FireAllClients", axeObj)
		end
	end)
end

local function isTreeKillAuraCandidate(obj)
	if not obj or not obj:IsA("Model") then
		return false
	end
	if Players:GetPlayerFromCharacter(obj) or obj:FindFirstChildOfClass("Humanoid") then
		return false
	end

	local n = tostring(obj.Name):lower()
	for _, kw in ipairs(TREE_KILL_AURA_KEYWORDS) do
		if n:find(kw, 1, true) then
			return true
		end
	end

	for _, child in ipairs(obj:GetChildren()) do
		if child:IsA("BasePart") then
			local cn = tostring(child.Name):lower()
			if cn == "trunk" or cn:find("trunk", 1, true) or cn:find("wood", 1, true) then
				return true
			end
		end
	end

	return false
end

local function getTreeKillAuraPivotCFrame(treeModel)
	if not treeModel or not treeModel.Parent then
		return nil
	end
	if treeModel:IsA("Model") then
		local trunk = treeModel:FindFirstChild("Trunk")
		if trunk and trunk:IsA("BasePart") then
			return trunk.CFrame
		end
		if treeModel.PrimaryPart and treeModel.PrimaryPart:IsA("BasePart") then
			return treeModel.PrimaryPart.CFrame
		end
		local part = treeModel:FindFirstChildWhichIsA("BasePart", true)
		if part then
			return part.CFrame
		end
		local ok, cf = pcall(function()
			return treeModel:GetPivot()
		end)
		if ok then
			return cf
		end
	elseif treeModel:IsA("BasePart") then
		return treeModel.CFrame
	end
	return nil
end

local function refreshTreeKillAuraCache(force)
	local now = os.clock()
	if force then
		if (now - lastTreeCacheTime) < TREE_MIN_FORCE_RESCAN and #cachedTreeTargets > 0 then
			return cachedTreeTargets
		end
	else
		if (now - lastTreeCacheTime) < TREE_CACHE_INTERVAL and #cachedTreeTargets > 0 then
			return cachedTreeTargets
		end
	end
	lastTreeCacheTime = now

	local list = {}
	local seen = {}
	local map = Workspace:FindFirstChild("Map")
	local roots = {}

	if map then
		for _, fName in ipairs({ "Foliage", "Landmarks" }) do
			local f = map:FindFirstChild(fName)
			if f then
				table.insert(roots, f)
			end
		end
		if #roots == 0 then
			table.insert(roots, map)
		end
	else
		table.insert(roots, Workspace)
	end

	local step = 0
	for _, root in ipairs(roots) do
		for _, desc in ipairs(root:GetDescendants()) do
			step += 1
			if step >= 120 then
				step = 0
				task.wait()
			end
			if not seen[desc] and isTreeKillAuraCandidate(desc) then
				seen[desc] = true
				table.insert(list, desc)
			end
		end
	end

	cachedTreeTargets = list
	return cachedTreeTargets
end

local function startTreeCacheWorker()
	if treeScannerRunning then
		return
	end
	treeScannerRunning = true
	task.spawn(function()
		while getgenv().TreeKillAuraActive do
			pcall(function()
				refreshTreeKillAuraCache(false)
			end)
			task.wait(TREE_CACHE_INTERVAL)
		end
		treeScannerRunning = false
	end)
end

local function getNearestTreeKillAuraTargets(originPos, maxDist, maxCount)
	local pool = cachedTreeTargets
	if #pool == 0 then
		return {}
	end
	local found = {}
	local sqMaxDist = maxDist * maxDist

	for _, model in ipairs(pool) do
		if model and model.Parent then
			local cf = getTreeKillAuraPivotCFrame(model)
			if cf then
				local delta = cf.Position - originPos
				local sqDist = delta.X * delta.X + delta.Y * delta.Y + delta.Z * delta.Z
				if sqDist <= sqMaxDist then
					table.insert(found, { model = model, cf = cf, dist = math.sqrt(sqDist) })
				end
			end
		end
	end

	table.sort(found, function(a, b)
		return a.dist < b.dist
	end)

	local result = {}
	for i = 1, math.min(#found, maxCount) do
		table.insert(result, found[i])
	end
	return result
end

local function buildTreeNearHitCFrame(treeCf, hrp)
	local dir = treeCf.Position - hrp.Position
	local flatDir = Vector3.new(dir.X, 0, dir.Z)
	if flatDir.Magnitude > 0.01 then
		flatDir = flatDir.Unit
	else
		flatDir = hrp.CFrame.LookVector
	end
	local hitPos = hrp.Position + flatDir * math.min(dir.Magnitude, 6)
	return CFrame.lookAt(hitPos, treeCf.Position)
end

local function setTreeKillAura(state)
	getgenv().TreeKillAuraActive = (state == true)
	if type(refreshAllFloatingButtons) == "function" then
		refreshAllFloatingButtons()
	end
	if getgenv().TreeKillAuraActive and not treeKillAuraRunning then
		treeKillAuraRunning = true
		startTreeCacheWorker()
		task.spawn(function()
			while getgenv().TreeKillAuraActive do
				pcall(function()
					if treeInFlightCalls < TREE_MAX_INFLIGHT then
						local char = LocalPlayer.Character
						local hrp = char and char:FindFirstChild("HumanoidRootPart")
						local dmgRemote, equipRemote = getTreeKillAuraRemotes()
						if hrp and hrp:IsA("BasePart") and dmgRemote then
							local axeObj = findTreeAxeObj()
							if axeObj then
								fakeEquipTreeAxe(equipRemote, axeObj)
								local targets = getNearestTreeKillAuraTargets(hrp.Position, TREE_MAX_RANGE, TREE_MAX_TARGETS)
								for _, entry in ipairs(targets) do
									if not getgenv().TreeKillAuraActive then
										break
									end
									if treeInFlightCalls >= TREE_MAX_INFLIGHT then
										break
									end
									if entry.model and entry.model.Parent then
										local dmgId = nextTreeDamageId()
										local hitCf = buildTreeNearHitCFrame(entry.cf, hrp)
										treeInFlightCalls += 1
										task.spawn(function()
											pcall(function()
												dmgRemote:InvokeServer(
													entry.model,
													axeObj,
													dmgId,
													hitCf,
													false
												)
											end)
											treeInFlightCalls = math.max(0, treeInFlightCalls - 1)
										end)
									end
								end
							end
						end
					end
				end)
				task.wait(TREE_LOOP_DELAY)
			end
			treeKillAuraRunning = false
		end)
	end
end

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

safeCall(Tabs.Main, "Toggle", {
    Title = "Bật Kill Aura Cây",
    Default = false,
    Callback = function(state)
        setTreeKillAura(state)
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

safeCall(Tabs.Main, "Toggle", {
    Title = "All Mod Im",
    Default = false,
    Callback = function(state)
        setAllModImState(state)
        refreshAllFloatingButtons()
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

local CAMPFIRE_FUEL_ITEMS = {"Log", "Coal", "Fuel Canister", "Oil Barrel", "Biofuel", "Crossbow Cultist", "Cultist"}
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
-- AUTO CỨU NGƯỜI KHÁC (QUÉT & LẤY BĂNG GẠT TOÀN MAP KHÔNG GIỚI HẠN)
-- =========================================================
getgenv().AutoRevivePlayersActive = false
local autoReviveRunning = false
local autoReviveSignalConn = nil
local autoReviveItemConn = nil
local autoReviveBurstToken = 0

local REVIVE_PRIORITY_NAMES = { "Bandage", "MedKit" }

local function isReviveItemName(name)
    local lower = tostring(name or ""):lower()
    return lower:find("bandage", 1, true) ~= nil or lower:find("medkit", 1, true) ~= nil
end

local function isValidReviveItemInstance(obj)
    if not obj or not obj.Parent then
        return false
    end
    if not isReviveItemName(obj.Name) then
        return false
    end
    return obj:IsA("Tool") or obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("Folder") or obj:IsA("Configuration") or obj:IsA("Accessory")
end

local function hasReviveItemInBag()
    local containers = {
        LocalPlayer:FindFirstChild("Inventory"),
        LocalPlayer:FindFirstChild("Backpack"),
        LocalPlayer.Character,
    }
    for _, container in ipairs(containers) do
        if container then
            for _, child in ipairs(container:GetChildren()) do
                if isReviveItemName(child.Name) then
                    return true
                end
            end
            for _, desc in ipairs(container:GetDescendants()) do
                if isReviveItemName(desc.Name) then
                    return true
                end
            end
        end
    end
    return false
end

local function scoreReviveItem(obj)
    local name = tostring(obj and obj.Name or "")
    local lower = name:lower()
    local score = 100
    if name == "Bandage" then
        score = 1
    elseif name == "MedKit" then
        score = 2
    elseif lower:find("bandage", 1, true) then
        score = 5
    elseif lower:find("medkit", 1, true) then
        score = 6
    end
    if obj and obj.Parent == ReplicatedStorage:FindFirstChild("TempStorage") then
        score -= 1
    end
    return score
end

local function collectFullMapReviveCandidates()
    local candidates = {}
    local seen = {}

    local function tryAdd(obj)
        if obj and obj.Parent and not seen[obj] and isValidReviveItemInstance(obj) then
            seen[obj] = true
            table.insert(candidates, {
                obj = obj,
                prio = scoreReviveItem(obj),
            })
        end
    end

    local tempStorage = ReplicatedStorage:FindFirstChild("TempStorage")
    if tempStorage then
        for _, exactName in ipairs(REVIVE_PRIORITY_NAMES) do
            tryAdd(tempStorage:FindFirstChild(exactName))
        end
        for _, desc in ipairs(tempStorage:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local itemsFolder = Workspace:FindFirstChild("Items")
    if itemsFolder then
        for _, exactName in ipairs(REVIVE_PRIORITY_NAMES) do
            tryAdd(itemsFolder:FindFirstChild(exactName))
        end
        for _, desc in ipairs(itemsFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local mapFolder = Workspace:FindFirstChild("Map")
    if mapFolder then
        for _, desc in ipairs(mapFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local charsFolder = Workspace:FindFirstChild("Characters")
    if charsFolder then
        for _, desc in ipairs(charsFolder:GetDescendants()) do
            if not desc:IsDescendantOf(LocalPlayer.Character or script) then
                tryAdd(desc)
            end
        end
    end

    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsDescendantOf(LocalPlayer.Character or script) then
            continue
        end
        if itemsFolder and desc:IsDescendantOf(itemsFolder) then
            continue
        end
        if mapFolder and desc:IsDescendantOf(mapFolder) then
            continue
        end
        if charsFolder and desc:IsDescendantOf(charsFolder) then
            continue
        end
        tryAdd(desc)
    end

    table.sort(candidates, function(a, b)
        if a.prio ~= b.prio then
            return a.prio < b.prio
        end
        return tostring(a.obj.Name) < tostring(b.obj.Name)
    end)

    local ordered = {}
    for _, entry in ipairs(candidates) do
        table.insert(ordered, entry.obj)
    end
    return ordered
end

local function fastPullReviveItem(remoteEvents, candidate)
    if not candidate or not candidate.Parent then
        return
    end
    local requestHotbar = remoteEvents and remoteEvents:FindFirstChild("RequestHotbarItem")
    local startDrag = remoteEvents and remoteEvents:FindFirstChild("RequestStartDraggingItem")
    local stopDrag = remoteEvents and remoteEvents:FindFirstChild("StopDraggingItem")

    if requestHotbar then
        if requestHotbar:IsA("RemoteFunction") then
            task.spawn(function()
                pcall(function()
                    requestHotbar:InvokeServer(candidate)
                end)
            end)
        elseif requestHotbar:IsA("RemoteEvent") then
            pcall(function()
                requestHotbar:FireServer(candidate)
            end)
        end
    end

    if startDrag and startDrag:IsA("RemoteEvent") then
        pcall(function()
            startDrag:FireServer(candidate)
        end)
    end
    if stopDrag and stopDrag:IsA("RemoteEvent") then
        pcall(function()
            stopDrag:FireServer(candidate)
        end)
    end
end

local function findAllDownedBodies()
    local found = {}
    local seen = {}
    local selfBodyName = LocalPlayer.Name .. " Body"

    local function tryBody(obj)
        if obj and obj.Parent and not seen[obj] and obj.Name ~= selfBodyName and obj.Name:sub(-5) == " Body" then
            seen[obj] = true
            table.insert(found, obj)
        end
    end

    local charsFolder = Workspace:FindFirstChild("Characters")
    if charsFolder then
        for _, child in ipairs(charsFolder:GetChildren()) do
            tryBody(child)
        end
        for _, desc in ipairs(charsFolder:GetDescendants()) do
            tryBody(desc)
        end
    end

    for _, desc in ipairs(Workspace:GetDescendants()) do
        tryBody(desc)
    end

    return found
end

local function reviveSingleBodyFast(body, remoteEvents)
    if not body or not body.Parent or not remoteEvents then
        return
    end
    local requestRevive = remoteEvents:FindFirstChild("RequestRevivePlayer")
    if not requestRevive or not requestRevive:IsA("RemoteEvent") then
        return
    end

    if not hasReviveItemInBag() then
        local candidates = collectFullMapReviveCandidates()
        local maxTry = math.min(#candidates, 5)
        for i = 1, maxTry do
            local cand = candidates[i]
            if cand and cand.Parent then
                fastPullReviveItem(remoteEvents, cand)
            end
        end

        if maxTry > 0 then
            local deadline = os.clock() + 0.25
            while getgenv().AutoRevivePlayersActive and body.Parent and os.clock() < deadline do
                if hasReviveItemInBag() then
                    break
                end
                task.wait(0.02)
            end
        end
    end

    if body.Parent then
        pcall(function()
            requestRevive:FireServer(body)
        end)
    end
end

local function runAutoReviveBurst(token)
    if not getgenv().AutoRevivePlayersActive then
        return
    end
    local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
    if not remoteEvents then
        return
    end
    local bodies = findAllDownedBodies()
    for _, body in ipairs(bodies) do
        if not getgenv().AutoRevivePlayersActive or token ~= autoReviveBurstToken then
            break
        end
        if body and body.Parent then
            reviveSingleBodyFast(body, remoteEvents)
        end
    end
end

local function disconnectAutoReviveWatchers()
    if autoReviveSignalConn then
        pcall(function() autoReviveSignalConn:Disconnect() end)
        autoReviveSignalConn = nil
    end
    if autoReviveItemConn then
        pcall(function() autoReviveItemConn:Disconnect() end)
        autoReviveItemConn = nil
    end
end

local function bindDownedBodyFastWatcher()
    disconnectAutoReviveWatchers()

    local selfBodyName = LocalPlayer.Name .. " Body"
    local charsFolder = Workspace:FindFirstChild("Characters")
    local watchTarget = charsFolder or Workspace

    autoReviveSignalConn = watchTarget.DescendantAdded:Connect(function(desc)
        if getgenv().AutoRevivePlayersActive and desc and desc.Name ~= selfBodyName and desc.Name:sub(-5) == " Body" then
            autoReviveBurstToken += 1
            local tok = autoReviveBurstToken
            task.spawn(function()
                task.wait(0.02)
                runAutoReviveBurst(tok)
            end)
        end
    end)

    autoReviveItemConn = Workspace.DescendantAdded:Connect(function(desc)
        if getgenv().AutoRevivePlayersActive and desc and isReviveItemName(desc.Name) then
            local bodies = findAllDownedBodies()
            if #bodies > 0 then
                autoReviveBurstToken += 1
                local tok = autoReviveBurstToken
                task.spawn(function()
                    task.wait(0.02)
                    runAutoReviveBurst(tok)
                end)
            end
        end
    end)
end

local function setAutoRevivePlayers(state)
    local nextState = (state == true)
    getgenv().AutoRevivePlayersActive = nextState
    autoReviveBurstToken += 1
    if type(refreshAllFloatingButtons) == "function" then
        refreshAllFloatingButtons()
    end

    if not nextState then
        disconnectAutoReviveWatchers()
        return
    end

    bindDownedBodyFastWatcher()

    if not autoReviveRunning then
        autoReviveRunning = true
        task.spawn(function()
            while getgenv().AutoRevivePlayersActive do
                local tok = autoReviveBurstToken
                local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
                local bodies = remoteEvents and findAllDownedBodies() or {}
                if #bodies > 0 then
                    for _, body in ipairs(bodies) do
                        if not getgenv().AutoRevivePlayersActive or tok ~= autoReviveBurstToken then
                            break
                        end
                        if body and body.Parent then
                            reviveSingleBodyFast(body, remoteEvents)
                        end
                    end
                    task.wait(0.08)
                else
                    task.wait(0.18)
                end
            end
            disconnectAutoReviveWatchers()
            autoReviveRunning = false
        end)
    end
end

safeCall(Tabs.Main, "Section", { Title = "Tự Động Cứu Người Khác" })

safeCall(Tabs.Main, "Toggle", {
    Title = "Bật Auto Cứu Người Khác",
    Default = false,
    Callback = function(state)
        setAutoRevivePlayers(state)
    end
})


-- =========================================================
-- TAB AUTO TRANG BỊ (LẤY STRONG AXE TOÀN MAP KHÔNG GIỚI HẠN KHOẢNG CÁCH)
-- =========================================================
local strongAxePullBusy = false

local function isStrongAxeName(name)
    local lower = tostring(name or ""):lower()
    return lower == "strong axe" or lower:find("strong axe", 1, true) ~= nil
end

local function isValidStrongAxeInstance(obj)
    if not obj or not obj.Parent then
        return false
    end
    if not isStrongAxeName(obj.Name) then
        return false
    end
    return obj:IsA("Tool") or obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("Folder") or obj:IsA("Configuration") or obj:IsA("Accessory")
end

local function hasStrongAxeInBag()
    local containers = {
        LocalPlayer:FindFirstChild("Inventory"),
        LocalPlayer:FindFirstChild("Backpack"),
        LocalPlayer.Character,
    }
    for _, container in ipairs(containers) do
        if container then
            for _, child in ipairs(container:GetChildren()) do
                if isStrongAxeName(child.Name) then
                    return true
                end
            end
            for _, desc in ipairs(container:GetDescendants()) do
                if isStrongAxeName(desc.Name) then
                    return true
                end
            end
        end
    end
    return false
end

local function scoreStrongAxeItem(obj)
    local name = tostring(obj and obj.Name or "")
    local score = (name == "Strong Axe") and 1 or 5
    if obj and obj.Parent == ReplicatedStorage:FindFirstChild("TempStorage") then
        score -= 1
    end
    return score
end

local function collectFullMapStrongAxeCandidates()
    local candidates = {}
    local seen = {}

    local function tryAdd(obj)
        if obj and obj.Parent and not seen[obj] and isValidStrongAxeInstance(obj) then
            seen[obj] = true
            table.insert(candidates, {
                obj = obj,
                prio = scoreStrongAxeItem(obj),
            })
        end
    end

    local tempStorage = ReplicatedStorage:FindFirstChild("TempStorage")
    if tempStorage then
        tryAdd(tempStorage:FindFirstChild("Strong Axe"))
        for _, desc in ipairs(tempStorage:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local itemsFolder = Workspace:FindFirstChild("Items")
    if itemsFolder then
        tryAdd(itemsFolder:FindFirstChild("Strong Axe"))
        for _, desc in ipairs(itemsFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local mapFolder = Workspace:FindFirstChild("Map")
    if mapFolder then
        for _, desc in ipairs(mapFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local charsFolder = Workspace:FindFirstChild("Characters")
    if charsFolder then
        for _, desc in ipairs(charsFolder:GetDescendants()) do
            if not desc:IsDescendantOf(LocalPlayer.Character or script) then
                tryAdd(desc)
            end
        end
    end

    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsDescendantOf(LocalPlayer.Character or script) then
            continue
        end
        if itemsFolder and desc:IsDescendantOf(itemsFolder) then
            continue
        end
        if mapFolder and desc:IsDescendantOf(mapFolder) then
            continue
        end
        if charsFolder and desc:IsDescendantOf(charsFolder) then
            continue
        end
        tryAdd(desc)
    end

    table.sort(candidates, function(a, b)
        if a.prio ~= b.prio then
            return a.prio < b.prio
        end
        return tostring(a.obj.Name) < tostring(b.obj.Name)
    end)

    local ordered = {}
    for _, entry in ipairs(candidates) do
        table.insert(ordered, entry.obj)
    end
    return ordered
end

local function pullStrongAxeToBagOnce()
    if strongAxePullBusy then
        return
    end
    strongAxePullBusy = true
    task.spawn(function()
        pcall(function()
            local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
            if not remoteEvents then
                return
            end
            if hasStrongAxeInBag() then
                return
            end

            local candidates = collectFullMapStrongAxeCandidates()
            local maxTry = math.min(#candidates, 5)
            for i = 1, maxTry do
                local cand = candidates[i]
                if cand and cand.Parent then
                    fastPullReviveItem(remoteEvents, cand)
                end
            end

            if maxTry > 0 then
                local deadline = os.clock() + 0.35
                while os.clock() < deadline do
                    if hasStrongAxeInBag() then
                        break
                    end
                    task.wait(0.02)
                end
            end
        end)
        strongAxePullBusy = false
    end)
end

safeCall(Tabs.AutoEquip, "Section", { Title = "Auto Trang Bị (Toàn Map)" })

safeCall(Tabs.AutoEquip, "Button", {
    Title = "Lấy Strong Axe Về Túi",
    Callback = function()
        pullStrongAxeToBagOnce()
    end
})

local giantSackPullBusy = false

local function isGiantSackName(name)
    local lower = tostring(name or ""):lower()
    return lower == "giant sack" or lower:find("giant sack", 1, true) ~= nil
end

local function isValidGiantSackInstance(obj)
    if not obj or not obj.Parent then
        return false
    end
    if not isGiantSackName(obj.Name) then
        return false
    end
    return obj:IsA("Tool") or obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("Folder") or obj:IsA("Configuration") or obj:IsA("Accessory")
end

local function hasGiantSackInBag()
    local containers = {
        LocalPlayer:FindFirstChild("Inventory"),
        LocalPlayer:FindFirstChild("Backpack"),
        LocalPlayer.Character,
    }
    for _, container in ipairs(containers) do
        if container then
            for _, child in ipairs(container:GetChildren()) do
                if isGiantSackName(child.Name) then
                    return true
                end
            end
            for _, desc in ipairs(container:GetDescendants()) do
                if isGiantSackName(desc.Name) then
                    return true
                end
            end
        end
    end
    return false
end

local function scoreGiantSackItem(obj)
    local name = tostring(obj and obj.Name or "")
    local score = (name == "Giant Sack") and 1 or 5
    if obj and obj.Parent == ReplicatedStorage:FindFirstChild("TempStorage") then
        score -= 1
    end
    return score
end

local function collectFullMapGiantSackCandidates()
    local candidates = {}
    local seen = {}

    local function tryAdd(obj)
        if obj and obj.Parent and not seen[obj] and isValidGiantSackInstance(obj) then
            seen[obj] = true
            table.insert(candidates, {
                obj = obj,
                prio = scoreGiantSackItem(obj),
            })
        end
    end

    local tempStorage = ReplicatedStorage:FindFirstChild("TempStorage")
    if tempStorage then
        tryAdd(tempStorage:FindFirstChild("Giant Sack"))
        for _, desc in ipairs(tempStorage:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local itemsFolder = Workspace:FindFirstChild("Items")
    if itemsFolder then
        tryAdd(itemsFolder:FindFirstChild("Giant Sack"))
        for _, desc in ipairs(itemsFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local mapFolder = Workspace:FindFirstChild("Map")
    if mapFolder then
        for _, desc in ipairs(mapFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local charsFolder = Workspace:FindFirstChild("Characters")
    if charsFolder then
        for _, desc in ipairs(charsFolder:GetDescendants()) do
            if not desc:IsDescendantOf(LocalPlayer.Character or script) then
                tryAdd(desc)
            end
        end
    end

    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsDescendantOf(LocalPlayer.Character or script) then
            continue
        end
        if itemsFolder and desc:IsDescendantOf(itemsFolder) then
            continue
        end
        if mapFolder and desc:IsDescendantOf(mapFolder) then
            continue
        end
        if charsFolder and desc:IsDescendantOf(charsFolder) then
            continue
        end
        tryAdd(desc)
    end

    table.sort(candidates, function(a, b)
        if a.prio ~= b.prio then
            return a.prio < b.prio
        end
        return tostring(a.obj.Name) < tostring(b.obj.Name)
    end)

    local ordered = {}
    for _, entry in ipairs(candidates) do
        table.insert(ordered, entry.obj)
    end
    return ordered
end

local function pullGiantSackToBagOnce()
    if giantSackPullBusy then
        return
    end
    giantSackPullBusy = true
    task.spawn(function()
        pcall(function()
            local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
            if not remoteEvents then
                return
            end
            if hasGiantSackInBag() then
                return
            end

            local candidates = collectFullMapGiantSackCandidates()
            local maxTry = math.min(#candidates, 5)
            for i = 1, maxTry do
                local cand = candidates[i]
                if cand and cand.Parent then
                    fastPullReviveItem(remoteEvents, cand)
                end
            end

            if maxTry > 0 then
                local deadline = os.clock() + 0.35
                while os.clock() < deadline do
                    if hasGiantSackInBag() then
                        break
                    end
                    task.wait(0.02)
                end
            end
        end)
        giantSackPullBusy = false
    end)
end

safeCall(Tabs.AutoEquip, "Button", {
    Title = "Lấy Túi Khổng Lồ Về Túi",
    Callback = function()
        pullGiantSackToBagOnce()
    end
})
local autoEquipItem_1Busy = false

local function isautoEquipItem_1Name(name)
    local lower = tostring(name or ""):lower()
    return lower == "spear" or lower:find("spear", 1, true) ~= nil
end

local function isValidautoEquipItem_1Instance(obj)
    if not obj or not obj.Parent then
        return false
    end
    if not isautoEquipItem_1Name(obj.Name) then
        return false
    end
    return obj:IsA("Tool") or obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("Folder") or obj:IsA("Configuration") or obj:IsA("Accessory")
end

local function hasautoEquipItem_1InBag()
    local containers = {
        LocalPlayer:FindFirstChild("Inventory"),
        LocalPlayer:FindFirstChild("Backpack"),
        LocalPlayer.Character,
    }
    for _, container in ipairs(containers) do
        if container then
            for _, child in ipairs(container:GetChildren()) do
                if isautoEquipItem_1Name(child.Name) then
                    return true
                end
            end
            for _, desc in ipairs(container:GetDescendants()) do
                if isautoEquipItem_1Name(desc.Name) then
                    return true
                end
            end
        end
    end
    return false
end

local function scoreautoEquipItem_1Item(obj)
    local name = tostring(obj and obj.Name or "")
    local score = (name == "Spear") and 1 or 5
    if obj and obj.Parent == ReplicatedStorage:FindFirstChild("TempStorage") then
        score -= 1
    end
    return score
end

local function collectFullMapautoEquipItem_1Candidates()
    local candidates = {}
    local seen = {}

    local function tryAdd(obj)
        if obj and obj.Parent and not seen[obj] and isValidautoEquipItem_1Instance(obj) then
            seen[obj] = true
            table.insert(candidates, {
                obj = obj,
                prio = scoreautoEquipItem_1Item(obj),
            })
        end
    end

    local tempStorage = ReplicatedStorage:FindFirstChild("TempStorage")
    if tempStorage then
        tryAdd(tempStorage:FindFirstChild("Spear"))
        for _, desc in ipairs(tempStorage:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local itemsFolder = Workspace:FindFirstChild("Items")
    if itemsFolder then
        tryAdd(itemsFolder:FindFirstChild("Spear"))
        for _, desc in ipairs(itemsFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local mapFolder = Workspace:FindFirstChild("Map")
    if mapFolder then
        for _, desc in ipairs(mapFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local charsFolder = Workspace:FindFirstChild("Characters")
    if charsFolder then
        for _, desc in ipairs(charsFolder:GetDescendants()) do
            if not desc:IsDescendantOf(LocalPlayer.Character or script) then
                tryAdd(desc)
            end
        end
    end

    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsDescendantOf(LocalPlayer.Character or script) then
            continue
        end
        if itemsFolder and desc:IsDescendantOf(itemsFolder) then
            continue
        end
        if mapFolder and desc:IsDescendantOf(mapFolder) then
            continue
        end
        if charsFolder and desc:IsDescendantOf(charsFolder) then
            continue
        end
        tryAdd(desc)
    end

    table.sort(candidates, function(a, b)
        if a.prio ~= b.prio then
            return a.prio < b.prio
        end
        return tostring(a.obj.Name) < tostring(b.obj.Name)
    end)

    local ordered = {}
    for _, entry in ipairs(candidates) do
        table.insert(ordered, entry.obj)
    end
    return ordered
end

local function pullautoEquipItem_1ToBagOnce()
    if autoEquipItem_1Busy then
        return
    end
    autoEquipItem_1Busy = true
    task.spawn(function()
        pcall(function()
            local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
            if not remoteEvents then
                return
            end
            if hasautoEquipItem_1InBag() then
                return
            end

            local candidates = collectFullMapautoEquipItem_1Candidates()
            local maxTry = math.min(#candidates, 5)
            for i = 1, maxTry do
                local cand = candidates[i]
                if cand and cand.Parent then
                    fastPullReviveItem(remoteEvents, cand)
                end
            end

            if maxTry > 0 then
                local deadline = os.clock() + 0.35
                while os.clock() < deadline do
                    if hasautoEquipItem_1InBag() then
                        break
                    end
                    task.wait(0.02)
                end
            end
        end)
        autoEquipItem_1Busy = false
    end)
end

safeCall(Tabs.AutoEquip, "Button", {
    Title = "Lấy Giáo Về Túi",
    Callback = function()
        pullautoEquipItem_1ToBagOnce()
    end
})
local autoEquipItem_2Busy = false

local function isautoEquipItem_2Name(name)
    local lower = tostring(name or ""):lower()
    return lower == "leather armor" or lower:find("leather armor", 1, true) ~= nil
end

local function isValidautoEquipItem_2Instance(obj)
    if not obj or not obj.Parent then
        return false
    end
    if not isautoEquipItem_2Name(obj.Name) then
        return false
    end
    return obj:IsA("Tool") or obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("Folder") or obj:IsA("Configuration") or obj:IsA("Accessory")
end

local function hasautoEquipItem_2InBag()
    local containers = {
        LocalPlayer:FindFirstChild("Inventory"),
        LocalPlayer:FindFirstChild("Backpack"),
        LocalPlayer.Character,
    }
    for _, container in ipairs(containers) do
        if container then
            for _, child in ipairs(container:GetChildren()) do
                if isautoEquipItem_2Name(child.Name) then
                    return true
                end
            end
            for _, desc in ipairs(container:GetDescendants()) do
                if isautoEquipItem_2Name(desc.Name) then
                    return true
                end
            end
        end
    end
    return false
end

local function scoreautoEquipItem_2Item(obj)
    local name = tostring(obj and obj.Name or "")
    local score = (name == "Leather Armor") and 1 or 5
    if obj and obj.Parent == ReplicatedStorage:FindFirstChild("TempStorage") then
        score -= 1
    end
    return score
end

local function collectFullMapautoEquipItem_2Candidates()
    local candidates = {}
    local seen = {}

    local function tryAdd(obj)
        if obj and obj.Parent and not seen[obj] and isValidautoEquipItem_2Instance(obj) then
            seen[obj] = true
            table.insert(candidates, {
                obj = obj,
                prio = scoreautoEquipItem_2Item(obj),
            })
        end
    end

    local tempStorage = ReplicatedStorage:FindFirstChild("TempStorage")
    if tempStorage then
        tryAdd(tempStorage:FindFirstChild("Leather Armor"))
        for _, desc in ipairs(tempStorage:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local itemsFolder = Workspace:FindFirstChild("Items")
    if itemsFolder then
        tryAdd(itemsFolder:FindFirstChild("Leather Armor"))
        for _, desc in ipairs(itemsFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local mapFolder = Workspace:FindFirstChild("Map")
    if mapFolder then
        for _, desc in ipairs(mapFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local charsFolder = Workspace:FindFirstChild("Characters")
    if charsFolder then
        for _, desc in ipairs(charsFolder:GetDescendants()) do
            if not desc:IsDescendantOf(LocalPlayer.Character or script) then
                tryAdd(desc)
            end
        end
    end

    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsDescendantOf(LocalPlayer.Character or script) then
            continue
        end
        if itemsFolder and desc:IsDescendantOf(itemsFolder) then
            continue
        end
        if mapFolder and desc:IsDescendantOf(mapFolder) then
            continue
        end
        if charsFolder and desc:IsDescendantOf(charsFolder) then
            continue
        end
        tryAdd(desc)
    end

    table.sort(candidates, function(a, b)
        if a.prio ~= b.prio then
            return a.prio < b.prio
        end
        return tostring(a.obj.Name) < tostring(b.obj.Name)
    end)

    local ordered = {}
    for _, entry in ipairs(candidates) do
        table.insert(ordered, entry.obj)
    end
    return ordered
end

local function pullautoEquipItem_2ToBagOnce()
    if autoEquipItem_2Busy then
        return
    end
    autoEquipItem_2Busy = true
    task.spawn(function()
        pcall(function()
            local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
            if not remoteEvents then
                return
            end
            if hasautoEquipItem_2InBag() then
                return
            end

            local candidates = collectFullMapautoEquipItem_2Candidates()
            local maxTry = math.min(#candidates, 5)
            for i = 1, maxTry do
                local cand = candidates[i]
                if cand and cand.Parent then
                    fastPullReviveItem(remoteEvents, cand)
                end
            end

            if maxTry > 0 then
                local deadline = os.clock() + 0.35
                while os.clock() < deadline do
                    if hasautoEquipItem_2InBag() then
                        break
                    end
                    task.wait(0.02)
                end
            end
        end)
        autoEquipItem_2Busy = false
    end)
end

safeCall(Tabs.AutoEquip, "Button", {
    Title = "Lấy Giáp Da Về Túi",
    Callback = function()
        pullautoEquipItem_2ToBagOnce()
    end
})
local autoEquipItem_3Busy = false

local function isautoEquipItem_3Name(name)
    local lower = tostring(name or ""):lower()
    return lower == "iron armor" or lower:find("iron armor", 1, true) ~= nil
end

local function isValidautoEquipItem_3Instance(obj)
    if not obj or not obj.Parent then
        return false
    end
    if not isautoEquipItem_3Name(obj.Name) then
        return false
    end
    return obj:IsA("Tool") or obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("Folder") or obj:IsA("Configuration") or obj:IsA("Accessory")
end

local function hasautoEquipItem_3InBag()
    local containers = {
        LocalPlayer:FindFirstChild("Inventory"),
        LocalPlayer:FindFirstChild("Backpack"),
        LocalPlayer.Character,
    }
    for _, container in ipairs(containers) do
        if container then
            for _, child in ipairs(container:GetChildren()) do
                if isautoEquipItem_3Name(child.Name) then
                    return true
                end
            end
            for _, desc in ipairs(container:GetDescendants()) do
                if isautoEquipItem_3Name(desc.Name) then
                    return true
                end
            end
        end
    end
    return false
end

local function scoreautoEquipItem_3Item(obj)
    local name = tostring(obj and obj.Name or "")
    local score = (name == "Iron Armor") and 1 or 5
    if obj and obj.Parent == ReplicatedStorage:FindFirstChild("TempStorage") then
        score -= 1
    end
    return score
end

local function collectFullMapautoEquipItem_3Candidates()
    local candidates = {}
    local seen = {}

    local function tryAdd(obj)
        if obj and obj.Parent and not seen[obj] and isValidautoEquipItem_3Instance(obj) then
            seen[obj] = true
            table.insert(candidates, {
                obj = obj,
                prio = scoreautoEquipItem_3Item(obj),
            })
        end
    end

    local tempStorage = ReplicatedStorage:FindFirstChild("TempStorage")
    if tempStorage then
        tryAdd(tempStorage:FindFirstChild("Iron Armor"))
        for _, desc in ipairs(tempStorage:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local itemsFolder = Workspace:FindFirstChild("Items")
    if itemsFolder then
        tryAdd(itemsFolder:FindFirstChild("Iron Armor"))
        for _, desc in ipairs(itemsFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local mapFolder = Workspace:FindFirstChild("Map")
    if mapFolder then
        for _, desc in ipairs(mapFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local charsFolder = Workspace:FindFirstChild("Characters")
    if charsFolder then
        for _, desc in ipairs(charsFolder:GetDescendants()) do
            if not desc:IsDescendantOf(LocalPlayer.Character or script) then
                tryAdd(desc)
            end
        end
    end

    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsDescendantOf(LocalPlayer.Character or script) then
            continue
        end
        if itemsFolder and desc:IsDescendantOf(itemsFolder) then
            continue
        end
        if mapFolder and desc:IsDescendantOf(mapFolder) then
            continue
        end
        if charsFolder and desc:IsDescendantOf(charsFolder) then
            continue
        end
        tryAdd(desc)
    end

    table.sort(candidates, function(a, b)
        if a.prio ~= b.prio then
            return a.prio < b.prio
        end
        return tostring(a.obj.Name) < tostring(b.obj.Name)
    end)

    local ordered = {}
    for _, entry in ipairs(candidates) do
        table.insert(ordered, entry.obj)
    end
    return ordered
end

local function pullautoEquipItem_3ToBagOnce()
    if autoEquipItem_3Busy then
        return
    end
    autoEquipItem_3Busy = true
    task.spawn(function()
        pcall(function()
            local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
            if not remoteEvents then
                return
            end
            if hasautoEquipItem_3InBag() then
                return
            end

            local candidates = collectFullMapautoEquipItem_3Candidates()
            local maxTry = math.min(#candidates, 5)
            for i = 1, maxTry do
                local cand = candidates[i]
                if cand and cand.Parent then
                    fastPullReviveItem(remoteEvents, cand)
                end
            end

            if maxTry > 0 then
                local deadline = os.clock() + 0.35
                while os.clock() < deadline do
                    if hasautoEquipItem_3InBag() then
                        break
                    end
                    task.wait(0.02)
                end
            end
        end)
        autoEquipItem_3Busy = false
    end)
end

safeCall(Tabs.AutoEquip, "Button", {
    Title = "Lấy Giáp Sắt Về Túi",
    Callback = function()
        pullautoEquipItem_3ToBagOnce()
    end
})
local autoEquipItem_4Busy = false

local function isautoEquipItem_4Name(name)
    local lower = tostring(name or ""):lower()
    return lower == "thorn armor" or lower:find("thorn armor", 1, true) ~= nil
end

local function isValidautoEquipItem_4Instance(obj)
    if not obj or not obj.Parent then
        return false
    end
    if not isautoEquipItem_4Name(obj.Name) then
        return false
    end
    return obj:IsA("Tool") or obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("Folder") or obj:IsA("Configuration") or obj:IsA("Accessory")
end

local function hasautoEquipItem_4InBag()
    local containers = {
        LocalPlayer:FindFirstChild("Inventory"),
        LocalPlayer:FindFirstChild("Backpack"),
        LocalPlayer.Character,
    }
    for _, container in ipairs(containers) do
        if container then
            for _, child in ipairs(container:GetChildren()) do
                if isautoEquipItem_4Name(child.Name) then
                    return true
                end
            end
            for _, desc in ipairs(container:GetDescendants()) do
                if isautoEquipItem_4Name(desc.Name) then
                    return true
                end
            end
        end
    end
    return false
end

local function scoreautoEquipItem_4Item(obj)
    local name = tostring(obj and obj.Name or "")
    local score = (name == "Thorn Armor") and 1 or 5
    if obj and obj.Parent == ReplicatedStorage:FindFirstChild("TempStorage") then
        score -= 1
    end
    return score
end

local function collectFullMapautoEquipItem_4Candidates()
    local candidates = {}
    local seen = {}

    local function tryAdd(obj)
        if obj and obj.Parent and not seen[obj] and isValidautoEquipItem_4Instance(obj) then
            seen[obj] = true
            table.insert(candidates, {
                obj = obj,
                prio = scoreautoEquipItem_4Item(obj),
            })
        end
    end

    local tempStorage = ReplicatedStorage:FindFirstChild("TempStorage")
    if tempStorage then
        tryAdd(tempStorage:FindFirstChild("Thorn Armor"))
        for _, desc in ipairs(tempStorage:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local itemsFolder = Workspace:FindFirstChild("Items")
    if itemsFolder then
        tryAdd(itemsFolder:FindFirstChild("Thorn Armor"))
        for _, desc in ipairs(itemsFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local mapFolder = Workspace:FindFirstChild("Map")
    if mapFolder then
        for _, desc in ipairs(mapFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local charsFolder = Workspace:FindFirstChild("Characters")
    if charsFolder then
        for _, desc in ipairs(charsFolder:GetDescendants()) do
            if not desc:IsDescendantOf(LocalPlayer.Character or script) then
                tryAdd(desc)
            end
        end
    end

    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsDescendantOf(LocalPlayer.Character or script) then
            continue
        end
        if itemsFolder and desc:IsDescendantOf(itemsFolder) then
            continue
        end
        if mapFolder and desc:IsDescendantOf(mapFolder) then
            continue
        end
        if charsFolder and desc:IsDescendantOf(charsFolder) then
            continue
        end
        tryAdd(desc)
    end

    table.sort(candidates, function(a, b)
        if a.prio ~= b.prio then
            return a.prio < b.prio
        end
        return tostring(a.obj.Name) < tostring(b.obj.Name)
    end)

    local ordered = {}
    for _, entry in ipairs(candidates) do
        table.insert(ordered, entry.obj)
    end
    return ordered
end

local function pullautoEquipItem_4ToBagOnce()
    if autoEquipItem_4Busy then
        return
    end
    autoEquipItem_4Busy = true
    task.spawn(function()
        pcall(function()
            local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
            if not remoteEvents then
                return
            end
            if hasautoEquipItem_4InBag() then
                return
            end

            local candidates = collectFullMapautoEquipItem_4Candidates()
            local maxTry = math.min(#candidates, 5)
            for i = 1, maxTry do
                local cand = candidates[i]
                if cand and cand.Parent then
                    fastPullReviveItem(remoteEvents, cand)
                end
            end

            if maxTry > 0 then
                local deadline = os.clock() + 0.35
                while os.clock() < deadline do
                    if hasautoEquipItem_4InBag() then
                        break
                    end
                    task.wait(0.02)
                end
            end
        end)
        autoEquipItem_4Busy = false
    end)
end

safeCall(Tabs.AutoEquip, "Button", {
    Title = "Lấy Giáp Gai Về Túi",
    Callback = function()
        pullautoEquipItem_4ToBagOnce()
    end
})
local autoEquipItem_5Busy = false

local function isautoEquipItem_5Name(name)
    local lower = tostring(name or ""):lower()
    return lower == "good sack" or lower:find("good sack", 1, true) ~= nil
end

local function isValidautoEquipItem_5Instance(obj)
    if not obj or not obj.Parent then
        return false
    end
    if not isautoEquipItem_5Name(obj.Name) then
        return false
    end
    return obj:IsA("Tool") or obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("Folder") or obj:IsA("Configuration") or obj:IsA("Accessory")
end

local function hasautoEquipItem_5InBag()
    local containers = {
        LocalPlayer:FindFirstChild("Inventory"),
        LocalPlayer:FindFirstChild("Backpack"),
        LocalPlayer.Character,
    }
    for _, container in ipairs(containers) do
        if container then
            for _, child in ipairs(container:GetChildren()) do
                if isautoEquipItem_5Name(child.Name) then
                    return true
                end
            end
            for _, desc in ipairs(container:GetDescendants()) do
                if isautoEquipItem_5Name(desc.Name) then
                    return true
                end
            end
        end
    end
    return false
end

local function scoreautoEquipItem_5Item(obj)
    local name = tostring(obj and obj.Name or "")
    local score = (name == "Good Sack") and 1 or 5
    if obj and obj.Parent == ReplicatedStorage:FindFirstChild("TempStorage") then
        score -= 1
    end
    return score
end

local function collectFullMapautoEquipItem_5Candidates()
    local candidates = {}
    local seen = {}

    local function tryAdd(obj)
        if obj and obj.Parent and not seen[obj] and isValidautoEquipItem_5Instance(obj) then
            seen[obj] = true
            table.insert(candidates, {
                obj = obj,
                prio = scoreautoEquipItem_5Item(obj),
            })
        end
    end

    local tempStorage = ReplicatedStorage:FindFirstChild("TempStorage")
    if tempStorage then
        tryAdd(tempStorage:FindFirstChild("Good Sack"))
        for _, desc in ipairs(tempStorage:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local itemsFolder = Workspace:FindFirstChild("Items")
    if itemsFolder then
        tryAdd(itemsFolder:FindFirstChild("Good Sack"))
        for _, desc in ipairs(itemsFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local mapFolder = Workspace:FindFirstChild("Map")
    if mapFolder then
        for _, desc in ipairs(mapFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local charsFolder = Workspace:FindFirstChild("Characters")
    if charsFolder then
        for _, desc in ipairs(charsFolder:GetDescendants()) do
            if not desc:IsDescendantOf(LocalPlayer.Character or script) then
                tryAdd(desc)
            end
        end
    end

    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsDescendantOf(LocalPlayer.Character or script) then
            continue
        end
        if itemsFolder and desc:IsDescendantOf(itemsFolder) then
            continue
        end
        if mapFolder and desc:IsDescendantOf(mapFolder) then
            continue
        end
        if charsFolder and desc:IsDescendantOf(charsFolder) then
            continue
        end
        tryAdd(desc)
    end

    table.sort(candidates, function(a, b)
        if a.prio ~= b.prio then
            return a.prio < b.prio
        end
        return tostring(a.obj.Name) < tostring(b.obj.Name)
    end)

    local ordered = {}
    for _, entry in ipairs(candidates) do
        table.insert(ordered, entry.obj)
    end
    return ordered
end

local function pullautoEquipItem_5ToBagOnce()
    if autoEquipItem_5Busy then
        return
    end
    autoEquipItem_5Busy = true
    task.spawn(function()
        pcall(function()
            local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
            if not remoteEvents then
                return
            end
            if hasautoEquipItem_5InBag() then
                return
            end

            local candidates = collectFullMapautoEquipItem_5Candidates()
            local maxTry = math.min(#candidates, 5)
            for i = 1, maxTry do
                local cand = candidates[i]
                if cand and cand.Parent then
                    fastPullReviveItem(remoteEvents, cand)
                end
            end

            if maxTry > 0 then
                local deadline = os.clock() + 0.35
                while os.clock() < deadline do
                    if hasautoEquipItem_5InBag() then
                        break
                    end
                    task.wait(0.02)
                end
            end
        end)
        autoEquipItem_5Busy = false
    end)
end

safeCall(Tabs.AutoEquip, "Button", {
    Title = "Lấy Túi Tốt Về Túi",
    Callback = function()
        pullautoEquipItem_5ToBagOnce()
    end
})
local autoEquipItem_6Busy = false

local function isautoEquipItem_6Name(name)
    local lower = tostring(name or ""):lower()
    return lower == "ice axe" or lower:find("ice axe", 1, true) ~= nil
end

local function isValidautoEquipItem_6Instance(obj)
    if not obj or not obj.Parent then
        return false
    end
    if not isautoEquipItem_6Name(obj.Name) then
        return false
    end
    return obj:IsA("Tool") or obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("Folder") or obj:IsA("Configuration") or obj:IsA("Accessory")
end

local function hasautoEquipItem_6InBag()
    local containers = {
        LocalPlayer:FindFirstChild("Inventory"),
        LocalPlayer:FindFirstChild("Backpack"),
        LocalPlayer.Character,
    }
    for _, container in ipairs(containers) do
        if container then
            for _, child in ipairs(container:GetChildren()) do
                if isautoEquipItem_6Name(child.Name) then
                    return true
                end
            end
            for _, desc in ipairs(container:GetDescendants()) do
                if isautoEquipItem_6Name(desc.Name) then
                    return true
                end
            end
        end
    end
    return false
end

local function scoreautoEquipItem_6Item(obj)
    local name = tostring(obj and obj.Name or "")
    local score = (name == "Ice Axe") and 1 or 5
    if obj and obj.Parent == ReplicatedStorage:FindFirstChild("TempStorage") then
        score -= 1
    end
    return score
end

local function collectFullMapautoEquipItem_6Candidates()
    local candidates = {}
    local seen = {}

    local function tryAdd(obj)
        if obj and obj.Parent and not seen[obj] and isValidautoEquipItem_6Instance(obj) then
            seen[obj] = true
            table.insert(candidates, {
                obj = obj,
                prio = scoreautoEquipItem_6Item(obj),
            })
        end
    end

    local tempStorage = ReplicatedStorage:FindFirstChild("TempStorage")
    if tempStorage then
        tryAdd(tempStorage:FindFirstChild("Ice Axe"))
        for _, desc in ipairs(tempStorage:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local itemsFolder = Workspace:FindFirstChild("Items")
    if itemsFolder then
        tryAdd(itemsFolder:FindFirstChild("Ice Axe"))
        for _, desc in ipairs(itemsFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local mapFolder = Workspace:FindFirstChild("Map")
    if mapFolder then
        for _, desc in ipairs(mapFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local charsFolder = Workspace:FindFirstChild("Characters")
    if charsFolder then
        for _, desc in ipairs(charsFolder:GetDescendants()) do
            if not desc:IsDescendantOf(LocalPlayer.Character or script) then
                tryAdd(desc)
            end
        end
    end

    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsDescendantOf(LocalPlayer.Character or script) then
            continue
        end
        if itemsFolder and desc:IsDescendantOf(itemsFolder) then
            continue
        end
        if mapFolder and desc:IsDescendantOf(mapFolder) then
            continue
        end
        if charsFolder and desc:IsDescendantOf(charsFolder) then
            continue
        end
        tryAdd(desc)
    end

    table.sort(candidates, function(a, b)
        if a.prio ~= b.prio then
            return a.prio < b.prio
        end
        return tostring(a.obj.Name) < tostring(b.obj.Name)
    end)

    local ordered = {}
    for _, entry in ipairs(candidates) do
        table.insert(ordered, entry.obj)
    end
    return ordered
end

local function pullautoEquipItem_6ToBagOnce()
    if autoEquipItem_6Busy then
        return
    end
    autoEquipItem_6Busy = true
    task.spawn(function()
        pcall(function()
            local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
            if not remoteEvents then
                return
            end
            if hasautoEquipItem_6InBag() then
                return
            end

            local candidates = collectFullMapautoEquipItem_6Candidates()
            local maxTry = math.min(#candidates, 5)
            for i = 1, maxTry do
                local cand = candidates[i]
                if cand and cand.Parent then
                    fastPullReviveItem(remoteEvents, cand)
                end
            end

            if maxTry > 0 then
                local deadline = os.clock() + 0.35
                while os.clock() < deadline do
                    if hasautoEquipItem_6InBag() then
                        break
                    end
                    task.wait(0.02)
                end
            end
        end)
        autoEquipItem_6Busy = false
    end)
end

safeCall(Tabs.AutoEquip, "Button", {
    Title = "Lấy Rìu Băng Về Túi",
    Callback = function()
        pullautoEquipItem_6ToBagOnce()
    end
})
local autoEquipItem_7Busy = false

local function isautoEquipItem_7Name(name)
    local lower = tostring(name or ""):lower()
    return lower == "laser sword" or lower:find("laser sword", 1, true) ~= nil
end

local function isValidautoEquipItem_7Instance(obj)
    if not obj or not obj.Parent then
        return false
    end
    if not isautoEquipItem_7Name(obj.Name) then
        return false
    end
    return obj:IsA("Tool") or obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("Folder") or obj:IsA("Configuration") or obj:IsA("Accessory")
end

local function hasautoEquipItem_7InBag()
    local containers = {
        LocalPlayer:FindFirstChild("Inventory"),
        LocalPlayer:FindFirstChild("Backpack"),
        LocalPlayer.Character,
    }
    for _, container in ipairs(containers) do
        if container then
            for _, child in ipairs(container:GetChildren()) do
                if isautoEquipItem_7Name(child.Name) then
                    return true
                end
            end
            for _, desc in ipairs(container:GetDescendants()) do
                if isautoEquipItem_7Name(desc.Name) then
                    return true
                end
            end
        end
    end
    return false
end

local function scoreautoEquipItem_7Item(obj)
    local name = tostring(obj and obj.Name or "")
    local score = (name == "Laser Sword") and 1 or 5
    if obj and obj.Parent == ReplicatedStorage:FindFirstChild("TempStorage") then
        score -= 1
    end
    return score
end

local function collectFullMapautoEquipItem_7Candidates()
    local candidates = {}
    local seen = {}

    local function tryAdd(obj)
        if obj and obj.Parent and not seen[obj] and isValidautoEquipItem_7Instance(obj) then
            seen[obj] = true
            table.insert(candidates, {
                obj = obj,
                prio = scoreautoEquipItem_7Item(obj),
            })
        end
    end

    local tempStorage = ReplicatedStorage:FindFirstChild("TempStorage")
    if tempStorage then
        tryAdd(tempStorage:FindFirstChild("Laser Sword"))
        for _, desc in ipairs(tempStorage:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local itemsFolder = Workspace:FindFirstChild("Items")
    if itemsFolder then
        tryAdd(itemsFolder:FindFirstChild("Laser Sword"))
        for _, desc in ipairs(itemsFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local mapFolder = Workspace:FindFirstChild("Map")
    if mapFolder then
        for _, desc in ipairs(mapFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local charsFolder = Workspace:FindFirstChild("Characters")
    if charsFolder then
        for _, desc in ipairs(charsFolder:GetDescendants()) do
            if not desc:IsDescendantOf(LocalPlayer.Character or script) then
                tryAdd(desc)
            end
        end
    end

    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsDescendantOf(LocalPlayer.Character or script) then
            continue
        end
        if itemsFolder and desc:IsDescendantOf(itemsFolder) then
            continue
        end
        if mapFolder and desc:IsDescendantOf(mapFolder) then
            continue
        end
        if charsFolder and desc:IsDescendantOf(charsFolder) then
            continue
        end
        tryAdd(desc)
    end

    table.sort(candidates, function(a, b)
        if a.prio ~= b.prio then
            return a.prio < b.prio
        end
        return tostring(a.obj.Name) < tostring(b.obj.Name)
    end)

    local ordered = {}
    for _, entry in ipairs(candidates) do
        table.insert(ordered, entry.obj)
    end
    return ordered
end

local function pullautoEquipItem_7ToBagOnce()
    if autoEquipItem_7Busy then
        return
    end
    autoEquipItem_7Busy = true
    task.spawn(function()
        pcall(function()
            local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
            if not remoteEvents then
                return
            end
            if hasautoEquipItem_7InBag() then
                return
            end

            local candidates = collectFullMapautoEquipItem_7Candidates()
            local maxTry = math.min(#candidates, 5)
            for i = 1, maxTry do
                local cand = candidates[i]
                if cand and cand.Parent then
                    fastPullReviveItem(remoteEvents, cand)
                end
            end

            if maxTry > 0 then
                local deadline = os.clock() + 0.35
                while os.clock() < deadline do
                    if hasautoEquipItem_7InBag() then
                        break
                    end
                    task.wait(0.02)
                end
            end
        end)
        autoEquipItem_7Busy = false
    end)
end

safeCall(Tabs.AutoEquip, "Button", {
    Title = "Lấy Kiếm Laser Về Túi",
    Callback = function()
        pullautoEquipItem_7ToBagOnce()
    end
})
local autoEquipItem_8Busy = false

local function isautoEquipItem_8Name(name)
    local lower = tostring(name or ""):lower()
    return lower == "ice sword" or lower:find("ice sword", 1, true) ~= nil
end

local function isValidautoEquipItem_8Instance(obj)
    if not obj or not obj.Parent then
        return false
    end
    if not isautoEquipItem_8Name(obj.Name) then
        return false
    end
    return obj:IsA("Tool") or obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("Folder") or obj:IsA("Configuration") or obj:IsA("Accessory")
end

local function hasautoEquipItem_8InBag()
    local containers = {
        LocalPlayer:FindFirstChild("Inventory"),
        LocalPlayer:FindFirstChild("Backpack"),
        LocalPlayer.Character,
    }
    for _, container in ipairs(containers) do
        if container then
            for _, child in ipairs(container:GetChildren()) do
                if isautoEquipItem_8Name(child.Name) then
                    return true
                end
            end
            for _, desc in ipairs(container:GetDescendants()) do
                if isautoEquipItem_8Name(desc.Name) then
                    return true
                end
            end
        end
    end
    return false
end

local function scoreautoEquipItem_8Item(obj)
    local name = tostring(obj and obj.Name or "")
    local score = (name == "Ice Sword") and 1 or 5
    if obj and obj.Parent == ReplicatedStorage:FindFirstChild("TempStorage") then
        score -= 1
    end
    return score
end

local function collectFullMapautoEquipItem_8Candidates()
    local candidates = {}
    local seen = {}

    local function tryAdd(obj)
        if obj and obj.Parent and not seen[obj] and isValidautoEquipItem_8Instance(obj) then
            seen[obj] = true
            table.insert(candidates, {
                obj = obj,
                prio = scoreautoEquipItem_8Item(obj),
            })
        end
    end

    local tempStorage = ReplicatedStorage:FindFirstChild("TempStorage")
    if tempStorage then
        tryAdd(tempStorage:FindFirstChild("Ice Sword"))
        for _, desc in ipairs(tempStorage:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local itemsFolder = Workspace:FindFirstChild("Items")
    if itemsFolder then
        tryAdd(itemsFolder:FindFirstChild("Ice Sword"))
        for _, desc in ipairs(itemsFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local mapFolder = Workspace:FindFirstChild("Map")
    if mapFolder then
        for _, desc in ipairs(mapFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local charsFolder = Workspace:FindFirstChild("Characters")
    if charsFolder then
        for _, desc in ipairs(charsFolder:GetDescendants()) do
            if not desc:IsDescendantOf(LocalPlayer.Character or script) then
                tryAdd(desc)
            end
        end
    end

    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsDescendantOf(LocalPlayer.Character or script) then
            continue
        end
        if itemsFolder and desc:IsDescendantOf(itemsFolder) then
            continue
        end
        if mapFolder and desc:IsDescendantOf(mapFolder) then
            continue
        end
        if charsFolder and desc:IsDescendantOf(charsFolder) then
            continue
        end
        tryAdd(desc)
    end

    table.sort(candidates, function(a, b)
        if a.prio ~= b.prio then
            return a.prio < b.prio
        end
        return tostring(a.obj.Name) < tostring(b.obj.Name)
    end)

    local ordered = {}
    for _, entry in ipairs(candidates) do
        table.insert(ordered, entry.obj)
    end
    return ordered
end

local function pullautoEquipItem_8ToBagOnce()
    if autoEquipItem_8Busy then
        return
    end
    autoEquipItem_8Busy = true
    task.spawn(function()
        pcall(function()
            local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
            if not remoteEvents then
                return
            end
            if hasautoEquipItem_8InBag() then
                return
            end

            local candidates = collectFullMapautoEquipItem_8Candidates()
            local maxTry = math.min(#candidates, 5)
            for i = 1, maxTry do
                local cand = candidates[i]
                if cand and cand.Parent then
                    fastPullReviveItem(remoteEvents, cand)
                end
            end

            if maxTry > 0 then
                local deadline = os.clock() + 0.35
                while os.clock() < deadline do
                    if hasautoEquipItem_8InBag() then
                        break
                    end
                    task.wait(0.02)
                end
            end
        end)
        autoEquipItem_8Busy = false
    end)
end

safeCall(Tabs.AutoEquip, "Button", {
    Title = "Lấy Kiếm Băng Về Túi",
    Callback = function()
        pullautoEquipItem_8ToBagOnce()
    end
})
local autoEquipItem_9Busy = false

local function isautoEquipItem_9Name(name)
    local lower = tostring(name or ""):lower()
    return lower == "good axe" or lower:find("good axe", 1, true) ~= nil
end

local function isValidautoEquipItem_9Instance(obj)
    if not obj or not obj.Parent then
        return false
    end
    if not isautoEquipItem_9Name(obj.Name) then
        return false
    end
    return obj:IsA("Tool") or obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("Folder") or obj:IsA("Configuration") or obj:IsA("Accessory")
end

local function hasautoEquipItem_9InBag()
    local containers = {
        LocalPlayer:FindFirstChild("Inventory"),
        LocalPlayer:FindFirstChild("Backpack"),
        LocalPlayer.Character,
    }
    for _, container in ipairs(containers) do
        if container then
            for _, child in ipairs(container:GetChildren()) do
                if isautoEquipItem_9Name(child.Name) then
                    return true
                end
            end
            for _, desc in ipairs(container:GetDescendants()) do
                if isautoEquipItem_9Name(desc.Name) then
                    return true
                end
            end
        end
    end
    return false
end

local function scoreautoEquipItem_9Item(obj)
    local name = tostring(obj and obj.Name or "")
    local score = (name == "Good Axe") and 1 or 5
    if obj and obj.Parent == ReplicatedStorage:FindFirstChild("TempStorage") then
        score -= 1
    end
    return score
end

local function collectFullMapautoEquipItem_9Candidates()
    local candidates = {}
    local seen = {}

    local function tryAdd(obj)
        if obj and obj.Parent and not seen[obj] and isValidautoEquipItem_9Instance(obj) then
            seen[obj] = true
            table.insert(candidates, {
                obj = obj,
                prio = scoreautoEquipItem_9Item(obj),
            })
        end
    end

    local tempStorage = ReplicatedStorage:FindFirstChild("TempStorage")
    if tempStorage then
        tryAdd(tempStorage:FindFirstChild("Good Axe"))
        for _, desc in ipairs(tempStorage:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local itemsFolder = Workspace:FindFirstChild("Items")
    if itemsFolder then
        tryAdd(itemsFolder:FindFirstChild("Good Axe"))
        for _, desc in ipairs(itemsFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local mapFolder = Workspace:FindFirstChild("Map")
    if mapFolder then
        for _, desc in ipairs(mapFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local charsFolder = Workspace:FindFirstChild("Characters")
    if charsFolder then
        for _, desc in ipairs(charsFolder:GetDescendants()) do
            if not desc:IsDescendantOf(LocalPlayer.Character or script) then
                tryAdd(desc)
            end
        end
    end

    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsDescendantOf(LocalPlayer.Character or script) then
            continue
        end
        if itemsFolder and desc:IsDescendantOf(itemsFolder) then
            continue
        end
        if mapFolder and desc:IsDescendantOf(mapFolder) then
            continue
        end
        if charsFolder and desc:IsDescendantOf(charsFolder) then
            continue
        end
        tryAdd(desc)
    end

    table.sort(candidates, function(a, b)
        if a.prio ~= b.prio then
            return a.prio < b.prio
        end
        return tostring(a.obj.Name) < tostring(b.obj.Name)
    end)

    local ordered = {}
    for _, entry in ipairs(candidates) do
        table.insert(ordered, entry.obj)
    end
    return ordered
end

local function pullautoEquipItem_9ToBagOnce()
    if autoEquipItem_9Busy then
        return
    end
    autoEquipItem_9Busy = true
    task.spawn(function()
        pcall(function()
            local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
            if not remoteEvents then
                return
            end
            if hasautoEquipItem_9InBag() then
                return
            end

            local candidates = collectFullMapautoEquipItem_9Candidates()
            local maxTry = math.min(#candidates, 5)
            for i = 1, maxTry do
                local cand = candidates[i]
                if cand and cand.Parent then
                    fastPullReviveItem(remoteEvents, cand)
                end
            end

            if maxTry > 0 then
                local deadline = os.clock() + 0.35
                while os.clock() < deadline do
                    if hasautoEquipItem_9InBag() then
                        break
                    end
                    task.wait(0.02)
                end
            end
        end)
        autoEquipItem_9Busy = false
    end)
end

safeCall(Tabs.AutoEquip, "Button", {
    Title = "Lấy Rìu Tốt Về Túi",
    Callback = function()
        pullautoEquipItem_9ToBagOnce()
    end
})
local autoEquipItem_10Busy = false

local function isautoEquipItem_10Name(name)
    local lower = tostring(name or ""):lower()
    return lower == "giant sack" or lower:find("giant sack", 1, true) ~= nil
end

local function isValidautoEquipItem_10Instance(obj)
    if not obj or not obj.Parent then
        return false
    end
    if not isautoEquipItem_10Name(obj.Name) then
        return false
    end
    return obj:IsA("Tool") or obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("Folder") or obj:IsA("Configuration") or obj:IsA("Accessory")
end

local function hasautoEquipItem_10InBag()
    local containers = {
        LocalPlayer:FindFirstChild("Inventory"),
        LocalPlayer:FindFirstChild("Backpack"),
        LocalPlayer.Character,
    }
    for _, container in ipairs(containers) do
        if container then
            for _, child in ipairs(container:GetChildren()) do
                if isautoEquipItem_10Name(child.Name) then
                    return true
                end
            end
            for _, desc in ipairs(container:GetDescendants()) do
                if isautoEquipItem_10Name(desc.Name) then
                    return true
                end
            end
        end
    end
    return false
end

local function scoreautoEquipItem_10Item(obj)
    local name = tostring(obj and obj.Name or "")
    local score = (name == "Giant Sack") and 1 or 5
    if obj and obj.Parent == ReplicatedStorage:FindFirstChild("TempStorage") then
        score -= 1
    end
    return score
end

local function collectFullMapautoEquipItem_10Candidates()
    local candidates = {}
    local seen = {}

    local function tryAdd(obj)
        if obj and obj.Parent and not seen[obj] and isValidautoEquipItem_10Instance(obj) then
            seen[obj] = true
            table.insert(candidates, {
                obj = obj,
                prio = scoreautoEquipItem_10Item(obj),
            })
        end
    end

    local tempStorage = ReplicatedStorage:FindFirstChild("TempStorage")
    if tempStorage then
        tryAdd(tempStorage:FindFirstChild("Giant Sack"))
        for _, desc in ipairs(tempStorage:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local itemsFolder = Workspace:FindFirstChild("Items")
    if itemsFolder then
        tryAdd(itemsFolder:FindFirstChild("Giant Sack"))
        for _, desc in ipairs(itemsFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local mapFolder = Workspace:FindFirstChild("Map")
    if mapFolder then
        for _, desc in ipairs(mapFolder:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local charsFolder = Workspace:FindFirstChild("Characters")
    if charsFolder then
        for _, desc in ipairs(charsFolder:GetDescendants()) do
            if not desc:IsDescendantOf(LocalPlayer.Character or script) then
                tryAdd(desc)
            end
        end
    end

    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsDescendantOf(LocalPlayer.Character or script) then
            continue
        end
        if itemsFolder and desc:IsDescendantOf(itemsFolder) then
            continue
        end
        if mapFolder and desc:IsDescendantOf(mapFolder) then
            continue
        end
        if charsFolder and desc:IsDescendantOf(charsFolder) then
            continue
        end
        tryAdd(desc)
    end

    table.sort(candidates, function(a, b)
        if a.prio ~= b.prio then
            return a.prio < b.prio
        end
        return tostring(a.obj.Name) < tostring(b.obj.Name)
    end)

    local ordered = {}
    for _, entry in ipairs(candidates) do
        table.insert(ordered, entry.obj)
    end
    return ordered
end

local function pullautoEquipItem_10ToBagOnce()
    if autoEquipItem_10Busy then
        return
    end
    autoEquipItem_10Busy = true
    task.spawn(function()
        pcall(function()
            local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
            if not remoteEvents then
                return
            end
            if hasautoEquipItem_10InBag() then
                return
            end

            local candidates = collectFullMapautoEquipItem_10Candidates()
            local maxTry = math.min(#candidates, 5)
            for i = 1, maxTry do
                local cand = candidates[i]
                if cand and cand.Parent then
                    fastPullReviveItem(remoteEvents, cand)
                end
            end

            if maxTry > 0 then
                local deadline = os.clock() + 0.35
                while os.clock() < deadline do
                    if hasautoEquipItem_10InBag() then
                        break
                    end
                    task.wait(0.02)
                end
            end
        end)
        autoEquipItem_10Busy = false
    end)
end

safeCall(Tabs.AutoEquip, "Button", {
    Title = "Lấy Túi Lớn Về Túi",
    Callback = function()
        pullautoEquipItem_10ToBagOnce()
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
    Wolf = false, Bunny = false, Cultist = false, CrossbowCultist = false, Bear = false,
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
        (hitboxSettings.CrossbowCultist and (name:find("crossbow") or name:find("cross"))) or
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
safeCall(Tabs.Hitbox, "Toggle", {Title = "Mở Rộng Hitbox Giáo Đồ Nỏ", Default = false, Callback = function(val) hitboxSettings.CrossbowCultist = val; refreshAllFloatingButtons() end})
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
		WalkSpeed = 50,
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
		local seenObjs = setmetatable({}, { __mode = "k" })
		local snap = {
			terrainWaterWaveSize = nil,
			terrainWaterWaveSpeed = nil,
			terrainWaterReflectance = nil,
			terrainWaterTransparency = nil,
			terrainDecoration = nil,
			meshPartDetailLevel = nil,
			fogStart = nil,
			fogEnd = nil,
			brightness = nil,
			globalShadows = nil,
			technology = nil,
			streamingEnabled = nil,
			physicsSteppingMethod = nil,
			maxParticles = nil,
		}

		local function recordProp(obj, prop, oldVal)
			log[#log + 1] = { obj, prop, oldVal }
		end

		local function applyGraphicsReductionConfig()
			pcall(function()
				local r = settings().Rendering
				if snap.meshPartDetailLevel == nil and Enum.MeshPartDetailLevel then
					snap.meshPartDetailLevel = r.MeshPartDetailLevel
				end
				if Enum.MeshPartDetailLevel then
					if Enum.MeshPartDetailLevel.Disabled then
						r.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Disabled
					elseif Enum.MeshPartDetailLevel.Level01 then
						r.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01
					end
				end
				pcall(function()
					if snap.maxParticles == nil and r.MaxParticles ~= nil then
						snap.maxParticles = r.MaxParticles
						r.MaxParticles = 0
					end
				end)
			end)

			pcall(function()
				if snap.physicsSteppingMethod == nil and Enum.PhysicsSteppingMethod then
					snap.physicsSteppingMethod = Workspace.PhysicsSteppingMethod
					pcall(function()
						Workspace.PhysicsSteppingMethod = Enum.PhysicsSteppingMethod.Fixed
					end)
				end
			end)

			pcall(function()
				local terrain = Workspace:FindFirstChildOfClass("Terrain")
				if terrain then
					if snap.terrainWaterWaveSize == nil then snap.terrainWaterWaveSize = terrain.WaterWaveSize end
					if snap.terrainWaterWaveSpeed == nil then snap.terrainWaterWaveSpeed = terrain.WaterWaveSpeed end
					if snap.terrainWaterReflectance == nil then snap.terrainWaterReflectance = terrain.WaterReflectance end
					if snap.terrainWaterTransparency == nil then snap.terrainWaterTransparency = terrain.WaterTransparency end
					if snap.terrainDecoration == nil then snap.terrainDecoration = terrain.Decoration end
					terrain.WaterWaveSize = 0
					terrain.WaterWaveSpeed = 0
					terrain.WaterReflectance = 0
					terrain.WaterTransparency = 1
					pcall(function() terrain.Decoration = false end)
				end
			end)

			pcall(function()
				if snap.globalShadows == nil then snap.globalShadows = Lighting.GlobalShadows end
				if snap.fogStart == nil then snap.fogStart = Lighting.FogStart end
				if snap.fogEnd == nil then snap.fogEnd = Lighting.FogEnd end
				if snap.brightness == nil then snap.brightness = Lighting.Brightness end
				if snap.technology == nil then
					pcall(function() snap.technology = Lighting.Technology end)
				end
				Lighting.GlobalShadows = false
				Lighting.FogStart = 1e6
				Lighting.FogEnd = 1e7
				Lighting.Brightness = 1
				pcall(function()
					if Enum.Technology and Enum.Technology.Compatibility then
						Lighting.Technology = Enum.Technology.Compatibility
					end
				end)
				for _, child in ipairs(Lighting:GetChildren()) do
					if child:IsA("PostEffect") or child:IsA("Atmosphere") or child:IsA("Sky") then
						if child:IsA("PostEffect") and child.Enabled then
							recordProp(child, "Enabled", true)
							child.Enabled = false
						elseif child:IsA("Atmosphere") then
							recordProp(child, "Density", child.Density)
							recordProp(child, "Haze", child.Haze)
							child.Density = 0
							child.Haze = 0
						end
					end
				end
				for _, desc in ipairs(Lighting:GetDescendants()) do
					if desc:IsA("PostEffect") and desc.Enabled then
						recordProp(desc, "Enabled", true)
						desc.Enabled = false
					end
				end
			end)
		end

		local function reduceObjectGraphics(o)
			if not alive or not o or not o.Parent then return end
			if seenObjs[o] then return end
			seenObjs[o] = true

			if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("Smoke")
				or o:IsA("Fire") or o:IsA("Sparkles") or o:IsA("PostEffect")
				or o:IsA("Explosion") or o:IsA("Highlight") then
				if o.Enabled then
					recordProp(o, "Enabled", true)
					o.Enabled = false
				end
				pcall(function()
					if o:IsA("ParticleEmitter") then
						if o.Rate > 0 then
							recordProp(o, "Rate", o.Rate)
							o.Rate = 0
						end
						o.Lifetime = NumberRange.new(0.01, 0.01)
					elseif o:IsA("Trail") or o:IsA("Beam") then
						o.Lifetime = NumberRange.new(0.01, 0.01)
					end
				end)
			elseif o:IsA("PointLight") or o:IsA("SpotLight") or o:IsA("SurfaceLight") then
				if o.Enabled then
					recordProp(o, "Enabled", true)
					o.Enabled = false
				end
				pcall(function()
					o.Shadows = false
				end)
			elseif o:IsA("Decal") or o:IsA("Texture") then
				if o.Transparency ~= 1 then
					recordProp(o, "Transparency", o.Transparency)
					o.Transparency = 1
				end
			elseif o:IsA("SurfaceAppearance") then
				pcall(function()
					o:Destroy()
				end)
			elseif o:IsA("BillboardGui") or o:IsA("SurfaceGui") then
				if o.Enabled then
					recordProp(o, "Enabled", true)
					o.Enabled = false
				end
			elseif o:IsA("MeshPart") then
				pcall(function()
					if o.TextureID ~= "" then
						recordProp(o, "TextureID", o.TextureID)
						o.TextureID = ""
					end
				end)
				pcall(function()
					if Enum.RenderFidelity and Enum.RenderFidelity.Performance and o.RenderFidelity ~= Enum.RenderFidelity.Performance then
						recordProp(o, "RenderFidelity", o.RenderFidelity)
						o.RenderFidelity = Enum.RenderFidelity.Performance
					end
				end)
				if o.CastShadow then
					recordProp(o, "CastShadow", true)
					o.CastShadow = false
				end
				pcall(function()
					if o.Material ~= Enum.Material.SmoothPlastic and o.Material ~= Enum.Material.Plastic then
						recordProp(o, "Material", o.Material)
						o.Material = Enum.Material.SmoothPlastic
					end
				end)
			elseif o:IsA("UnionOperation") then
				pcall(function()
					if o.UsePartColor == false then
						recordProp(o, "UsePartColor", false)
						o.UsePartColor = true
					end
				end)
				pcall(function()
					if Enum.RenderFidelity and Enum.RenderFidelity.Performance and o.RenderFidelity ~= Enum.RenderFidelity.Performance then
						recordProp(o, "RenderFidelity", o.RenderFidelity)
						o.RenderFidelity = Enum.RenderFidelity.Performance
					end
				end)
				if o.CastShadow then
					recordProp(o, "CastShadow", true)
					o.CastShadow = false
				end
				pcall(function()
					if o.Material ~= Enum.Material.SmoothPlastic and o.Material ~= Enum.Material.Plastic then
						recordProp(o, "Material", o.Material)
						o.Material = Enum.Material.SmoothPlastic
					end
				end)
			elseif o:IsA("BasePart") then
				if o.CastShadow then
					recordProp(o, "CastShadow", true)
					o.CastShadow = false
				end
				pcall(function()
					if o.Material ~= Enum.Material.SmoothPlastic and o.Material ~= Enum.Material.Plastic then
						recordProp(o, "Material", o.Material)
						o.Material = Enum.Material.SmoothPlastic
					end
				end)
			end
		end

		local q
		pcall(function()
			q = settings().Rendering.QualityLevel
			settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
		end)
		applyGraphicsReductionConfig()

		local scanQueue = {}
		local scanIndex = 1
		local scanningBatch = false

		local function enqueueTreeScan(root)
			if not alive or not root or not root.Parent then return end
			for _, o in ipairs(root:GetDescendants()) do
				if not alive then return end
				if not seenObjs[o] then
					scanQueue[#scanQueue + 1] = o
				end
			end
			if not scanningBatch then
				scanningBatch = true
				task.spawn(function()
					while alive and scanIndex <= #scanQueue do
						local stepCount = 0
						while alive and scanIndex <= #scanQueue and stepCount < 250 do
							local item = scanQueue[scanIndex]
							scanIndex += 1
							stepCount += 1
							reduceObjectGraphics(item)
						end
						if scanIndex > 4000 then
							local rem = {}
							for i = scanIndex, #scanQueue do
								rem[#rem + 1] = scanQueue[i]
							end
							scanQueue = rem
							scanIndex = 1
						end
						task.wait()
					end
					table.clear(scanQueue)
					scanIndex = 1
					scanningBatch = false
				end)
			end
		end

		enqueueTreeScan(Workspace)
		enqueueTreeScan(Lighting)

		local watchFolders = {}
		for _, folderName in ipairs({ "Items", "Characters", "Effects", "Debris", "Map" }) do
			local f = Workspace:FindFirstChild(folderName)
			if f then
				watchFolders[#watchFolders + 1] = f
			end
		end
		if #watchFolders == 0 then
			watchFolders[1] = Workspace
		end

		for _, wf in ipairs(watchFolders) do
			m:Add(wf.DescendantAdded:Connect(function(desc)
				if alive then
					reduceObjectGraphics(desc)
				end
			end))
		end
		m:Add(Lighting.DescendantAdded:Connect(function(desc)
			if alive then
				reduceObjectGraphics(desc)
			end
		end))

		local recheckAcc = 0
		m:Add(RunService.Heartbeat:Connect(function(dt)
			if not alive then return end
			recheckAcc += dt
			if recheckAcc >= 4 then
				recheckAcc = 0
				pcall(function()
					settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
					if Lighting.GlobalShadows then
						Lighting.GlobalShadows = false
					end
				end)
			end
		end))

		m:Add(function()
			alive = false
			table.clear(scanQueue)
			table.clear(seenObjs)
			for i = #log, 1, -1 do
				local r = log[i]
				if r[1] and r[1].Parent then
					pcall(function() r[1][r[2]] = r[3] end)
				end
			end
			table.clear(log)
			if q then pcall(function() settings().Rendering.QualityLevel = q end) end
			pcall(function()
				local r = settings().Rendering
				if snap.meshPartDetailLevel ~= nil then r.MeshPartDetailLevel = snap.meshPartDetailLevel end
				if snap.maxParticles ~= nil then r.MaxParticles = snap.maxParticles end
			end)
			pcall(function()
				if snap.physicsSteppingMethod ~= nil then
					pcall(function() Workspace.PhysicsSteppingMethod = snap.physicsSteppingMethod end)
				end
			end)
			pcall(function()
				if snap.globalShadows ~= nil then Lighting.GlobalShadows = snap.globalShadows end
				if snap.fogStart ~= nil then Lighting.FogStart = snap.fogStart end
				if snap.fogEnd ~= nil then Lighting.FogEnd = snap.fogEnd end
				if snap.brightness ~= nil then Lighting.Brightness = snap.brightness end
				if snap.technology ~= nil then
					pcall(function() Lighting.Technology = snap.technology end)
				end
			end)
			pcall(function()
				local terrain = Workspace:FindFirstChildOfClass("Terrain")
				if terrain then
					if snap.terrainWaterWaveSize ~= nil then terrain.WaterWaveSize = snap.terrainWaterWaveSize end
					if snap.terrainWaterWaveSpeed ~= nil then terrain.WaterWaveSpeed = snap.terrainWaterWaveSpeed end
					if snap.terrainWaterReflectance ~= nil then terrain.WaterReflectance = snap.terrainWaterReflectance end
					if snap.terrainWaterTransparency ~= nil then terrain.WaterTransparency = snap.terrainWaterTransparency end
					if snap.terrainDecoration ~= nil then pcall(function() terrain.Decoration = snap.terrainDecoration end) end
				end
			end)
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
			local scanList = {}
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
        id = "TreeKillAura",
        label = "Kill Aura Cây",
        defaultPos = UDim2.fromOffset(215, 370),
        getState = function() return getgenv().TreeKillAuraActive == true end,
        setState = function(state) setTreeKillAura(state == true) end
    },
    {
        id = "NpcGodMode",
        label = "Godmode NPC",
        defaultPos = UDim2.fromOffset(350, 20),
        getState = isNpcGodModeActive,
        setState = function(st) setNpcGodMode(st, true) end
    },
    {
        id = "AllModIm",
        label = "All Mod Im",
        defaultPos = UDim2.fromOffset(485, 320),
        getState = function() return getgenv().AllModImActive == true end,
        setState = function(state) setAllModImState(state == true) end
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
    {
        id = "AutoRevivePlayers",
        label = "Cứu Người Khác",
        defaultPos = UDim2.fromOffset(350, 370),
        getState = function() return getgenv().AutoRevivePlayersActive == true end,
        setState = function(state) setAutoRevivePlayers(state == true) end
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
        id = "HitboxCrossbowCultist",
        label = "Hitbox Giáo Đồ Nỏ",
        defaultPos = UDim2.fromOffset(485, 370),
        getState = function() return hitboxSettings.CrossbowCultist == true end,
        setState = function(state) hitboxSettings.CrossbowCultist = (state == true); refreshAllFloatingButtons() end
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

-- Đồng bộ giao diện nút nổi theo trạng thái mặc định ban đầu của các chức năng
refreshAllFloatingButtons()

-- =========================================================
-- TỰ ĐỘNG TẮT TẤT CẢ CHỨC NĂNG KHI ẤN THOÁT MENU (KHÔNG BÁO KHI THU NHỎ -)
-- =========================================================
local isShuttingDownMenu = false

local function turnOffAllFeaturesOnExit()
    if isShuttingDownMenu then return end
    isShuttingDownMenu = true

    setAllModImState(false)
    setNpcGodMode(false, false)

    getgenv().AutoPlantSaplings = false
    getgenv().AutoFuelCampfireOn = false
    getgenv().AutoWoodCompressOn = false
    AUTO_CONSUME_ENABLED = false
    stopAutoCollect()
    getgenv().AutoRevivePlayersActive = false
    disconnectAutoReviveWatchers()
    autoOpenChests = false
    autoDaysActive = false
    getgenv().AutoDaysAutoCookEnabled = false
    getgenv().KillAuraActive = false
    getgenv().TreeKillAuraActive = false
    hitboxSettings.Wolf = false
    hitboxSettings.Bunny = false
    hitboxSettings.Cultist = false
    hitboxSettings.CrossbowCultist = false
    hitboxSettings.Bear = false
    hitboxSettings.PolarBear = false
    hitboxSettings.ArcticFox = false
    hitboxSettings.Mammoth = false
    hitboxSettings.Alien = false
    hitboxSettings.AlienElite = false
    hitboxSettings.Show = false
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
    if exitHooked or not Window then return end
    exitHooked = true

    pcall(function()
        if Window.OnDestroy and type(Window.OnDestroy.Connect) == "function" then
            Window.OnDestroy:Connect(turnOffAllFeaturesOnExit)
        end
    end)

    pcall(function()
        if Window.Destroyed and type(Window.Destroyed.Connect) == "function" then
            Window.Destroyed:Connect(turnOffAllFeaturesOnExit)
        end
    end)

    pcall(function()
        if type(Window.Destroy) == "function" then
            local origDestroy = Window.Destroy
            Window.Destroy = function(self, ...)
                turnOffAllFeaturesOnExit()
                return origDestroy(self, ...)
            end
        end
    end)
end

hookMenuExitSignal()

-- =========================================================
-- 2 NÚT MŨI TÊN LÊN/XUỐNG ĐỘC LẬP BÊN PHẢI (CHỈ HIỆN KHI FLY AIR ON)
-- =========================================================
local existingAltGui = PlayerGui:FindFirstChild("HoangKimFlyAirButtonsGui")
if existingAltGui then
    existingAltGui:Destroy()
end

local FlyAirButtonsGui = Instance.new("ScreenGui")
FlyAirButtonsGui.Name = "HoangKimFlyAirButtonsGui"
FlyAirButtonsGui.ResetOnSpawn = false
FlyAirButtonsGui.IgnoreGuiInset = true
FlyAirButtonsGui.DisplayOrder = 300
FlyAirButtonsGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
FlyAirButtonsGui.Parent = PlayerGui

local BtnUpAlt = Instance.new("TextButton")
BtnUpAlt.Name = "HKM_FlyAir_Up"
BtnUpAlt.Size = UDim2.fromOffset(46, 46)
BtnUpAlt.AnchorPoint = Vector2.new(1, 0.5)
BtnUpAlt.Position = UDim2.new(1, -18, 0.5, -26)
BtnUpAlt.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
BtnUpAlt.BackgroundTransparency = 0.05
BtnUpAlt.Font = Enum.Font.GothamBold
BtnUpAlt.TextSize = 16
BtnUpAlt.TextColor3 = Color3.fromRGB(0, 0, 0)
BtnUpAlt.Text = "▲"
BtnUpAlt.Visible = false
BtnUpAlt.Active = true
BtnUpAlt.Parent = FlyAirButtonsGui

local upCorner = Instance.new("UICorner")
upCorner.CornerRadius = UDim.new(0, 10)
upCorner.Parent = BtnUpAlt

local upStroke = Instance.new("UIStroke")
upStroke.Thickness = 1.6
upStroke.Color = Color3.fromRGB(0, 0, 0)
upStroke.Parent = BtnUpAlt

local BtnDownAlt = Instance.new("TextButton")
BtnDownAlt.Name = "HKM_FlyAir_Down"
BtnDownAlt.Size = UDim2.fromOffset(46, 46)
BtnDownAlt.AnchorPoint = Vector2.new(1, 0.5)
BtnDownAlt.Position = UDim2.new(1, -18, 0.5, 26)
BtnDownAlt.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
BtnDownAlt.BackgroundTransparency = 0.05
BtnDownAlt.Font = Enum.Font.GothamBold
BtnDownAlt.TextSize = 16
BtnDownAlt.TextColor3 = Color3.fromRGB(0, 0, 0)
BtnDownAlt.Text = "▼"
BtnDownAlt.Visible = false
BtnDownAlt.Active = true
BtnDownAlt.Parent = FlyAirButtonsGui

local downCorner = Instance.new("UICorner")
downCorner.CornerRadius = UDim.new(0, 10)
downCorner.Parent = BtnDownAlt

local downStroke = Instance.new("UIStroke")
downStroke.Thickness = 1.6
downStroke.Color = Color3.fromRGB(0, 0, 0)
downStroke.Parent = BtnDownAlt

local function refreshFlyAirHud()
    local active = (not isShuttingDownMenu) and (KhacState:Get("FlyAir") == true)
    if not active then
        KhacMove.btnUp = false
        KhacMove.btnDown = false
    end
    BtnUpAlt.Visible = active
    BtnDownAlt.Visible = active
end

local flyStepSpeed = 32
local function applyInstantFlyVertical(dir)
    if not KhacState:Get("FlyAir") then
        KhacMove.btnUp = false
        KhacMove.btnDown = false
        refreshFlyAirHud()
        return
    end
    if dir == 0 then
        KhacMove.btnUp = false
        KhacMove.btnDown = false
        return
    end
    KhacMove.btnUp = (dir > 0)
    KhacMove.btnDown = (dir < 0)
    local _, hrp, hum = khacMe()
    if hrp and hum and hum.Health > 0 then
        local sp = math.min(KhacState.Cfg.FlySpeed or 32, flyStepSpeed)
        local bv = hrp:FindFirstChildOfClass("BodyVelocity")
        if bv then
            bv.Velocity = Vector3.new(bv.Velocity.X, dir * sp, bv.Velocity.Z)
        end
        pcall(function()
            hrp.CFrame = hrp.CFrame + Vector3.new(0, dir * 0.65, 0)
        end)
    end
    refreshFlyAirHud()
end

BtnUpAlt.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        applyInstantFlyVertical(1)
    end
end)
BtnUpAlt.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        KhacMove.btnUp = false
    end
end)
BtnUpAlt.MouseButton1Click:Connect(function()
    if not KhacState:Get("FlyAir") then return end
    local _, hrp = khacMe()
    if hrp then
        pcall(function()
            hrp.CFrame = hrp.CFrame + Vector3.new(0, 1.8, 0)
        end)
    end
    refreshFlyAirHud()
end)

BtnDownAlt.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        applyInstantFlyVertical(-1)
    end
end)
BtnDownAlt.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        KhacMove.btnDown = false
    end
end)
BtnDownAlt.MouseButton1Click:Connect(function()
    if not KhacState:Get("FlyAir") then return end
    local _, hrp = khacMe()
    if hrp then
        pcall(function()
            hrp.CFrame = hrp.CFrame - Vector3.new(0, 1.8, 0)
        end)
    end
    refreshFlyAirHud()
end)

KhacState:Bind("FlyAir", function()
    refreshFlyAirHud()
end)
refreshFlyAirHud()

RunService.Heartbeat:Connect(function(dt)
    if isShuttingDownMenu then return end
    refreshFlyAirHud()
    local v = KhacMove:Vert()
    if v ~= 0 and KhacState:Get("FlyAir") then
        local _, hrp, hum = khacMe()
        if hrp and hum and hum.Health > 0 then
            local sp = math.min(KhacState.Cfg.FlySpeed or 32, flyStepSpeed)
            local bv = hrp:FindFirstChildOfClass("BodyVelocity")
            if bv then
                bv.Velocity = Vector3.new(bv.Velocity.X, v * sp, bv.Velocity.Z)
            end
            pcall(function()
                hrp.CFrame = hrp.CFrame + Vector3.new(0, v * sp * dt * 0.25, 0)
            end)
        end
    end
end)

local oldTurnOff = turnOffAllFeaturesOnExit
turnOffAllFeaturesOnExit = function()
    KhacMove.btnUp = false
    KhacMove.btnDown = false
    if FlyAirButtonsGui then
        pcall(function() FlyAirButtonsGui:Destroy() end)
    end
    oldTurnOff()
end