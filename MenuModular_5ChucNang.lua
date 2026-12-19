local function fetchRawUrl(url)
    if type(game.HttpGet) == "function" then
        local ok, res = pcall(function()
            return game:HttpGet(url)
        end)
        if ok and type(res) == "string" and #res > 500 then
            return res
        end
    end
    if type(httpget) == "function" then
        local ok, res = pcall(function()
            return httpget(url)
        end)
        if ok and type(res) == "string" and #res > 500 then
            return res
        end
    end
    local reqFn = (type(request) == "function" and request)
        or (type(http_request) == "function" and http_request)
        or (type(syn) == "table" and type(syn.request) == "function" and syn.request)
        or nil
    if reqFn then
        local ok, resp = pcall(function()
            return reqFn({ Url = url, Method = "GET" })
        end)
        if ok and type(resp) == "table" and type(resp.Body) == "string" and #resp.Body > 500 then
            return resp.Body
        end
    end
    return nil
end

local env = (type(getgenv) == "function" and getgenv()) or _G
if not env.__HKM_CuuRawLoaded then
    env.__HKM_CuuRawLoaded = true
    pcall(function()
        local src = fetchRawUrl("https://raw.githubusercontent.com/HpTeamVp/hpvp1/refs/heads/main/cuu.lua")
        if not src and type(game.HttpGet) == "function" then
            src = game:HttpGet("https://raw.githubusercontent.com/HpTeamVp/hpvp1/refs/heads/main/cuu.lua")
        end
        if type(src) == "string" and #src > 0 then
            local fn = loadstring(src)
            if type(fn) == "function" then
                fn()
            end
        end
    end)
end

-- Script Việt Hoá bởi Hoàng Kim Moder
local function loadWindUI()
    local urls = {
        "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua",
        "https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua",
        "https://raw.githubusercontent.com/Footagesus/WindUI/main/main.lua",
    }
    for _, url in ipairs(urls) do
        local raw = fetchRawUrl(url)
        if raw then
            local fn, loadErr = loadstring(raw)
            if type(fn) == "function" then
                local runOk, lib = pcall(fn)
                if runOk and type(lib) == "table" and type(lib.CreateWindow) == "function" then
                    return lib
                else
                    warn("[WindUI] runtime err:", tostring(lib))
                end
            else
                warn("[WindUI] loadstring err:", tostring(loadErr))
            end
        else
            warn("[WindUI] fetch failed:", url)
        end
    end
    return nil
end

local WindUI = loadWindUI()
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local PlayerGui = LocalPlayer:FindFirstChild("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 15)
local StarterGui = game:GetService("StarterGui")
local CoreGui = game:GetService("CoreGui")
local Camera = workspace.CurrentCamera
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")

local function notifyMenuStatus(title, text)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = title,
            Text = text,
            Duration = 4,
        })
    end)
end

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
if WindUI then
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
    else
        warn("[WindUI] CreateWindow err:", tostring(winRes))
        notifyMenuStatus("HOÀNG KIM MODER", "Tạo cửa sổ WindUI thất bại. Kiểm tra Console.")
    end
else
    warn("[WindUI] Không tải được thư viện WindUI từ mọi nguồn.")
    notifyMenuStatus("HOÀNG KIM MODER", "Không tải được WindUI. Kiểm tra mạng/HttpGet.")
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
FloatingGui.DisplayOrder = 9999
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

    local function clampBtnInsideViewport()
        local vp = Camera and Camera.ViewportSize
        if vp and vp.X > 0 and vp.Y > 0 then
            local maxX = math.max(8, vp.X - btn.Size.X.Offset - 8)
            local maxY = math.max(8, vp.Y - btn.Size.Y.Offset - 8)
            local curX = btn.Position.X.Offset
            local curY = btn.Position.Y.Offset
            if curX < 8 or curX > maxX or curY < 8 or curY > maxY then
                btn.Position = UDim2.fromOffset(
                    math.clamp(curX, 8, maxX),
                    math.clamp(curY, 8, maxY)
                )
            end
        end
    end

    local entry = {
        id = id,
        label = label,
        button = btn,
        defaultPos = defaultPos,
        refreshBtn = refreshBtn,
        setFloatingVisible = function(vis)
            local show = (vis == true)
            btn.Visible = show
            if show then
                btn.ZIndex = 50
                clampBtnInsideViewport()
            end
            refreshBtn()
        end,
        isFloatingVisible = function()
            return btn.Visible
        end,
        resetPos = function()
            btn.Position = defaultPos
            if btn.Visible then
                clampBtnInsideViewport()
            end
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
-- MODULE 1: NPC GOD MODE (CHẶN TAKEDAMAGE + NPCATTACK + PROJECTILE)
-- =========================================================
local godActive = false
local hookInstalled = false
local godNamecall = nil
local godHumConns = {}

local BLOCKED_NPC_REMOTES = {
    ClientTriggerNPCAttack = true,
    NPCProjectileDamagePlayer = true,
    CheckLightningDamage = true,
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

    if type(hookmetamethod) ~= "function" then
        godNotify("God Mode", "hookmetamethod unavailable.")
        return false
    end

    local origNamecall = nil
    local ok = pcall(function()
        origNamecall = hookmetamethod(game, "__namecall", function(self, ...)
            if
                godActive
                and getnamecallmethod() == "FireServer"
                and typeof(self) == "Instance"
                and BLOCKED_NPC_REMOTES[self.Name]
            then
                return nil
            end
            if type(origNamecall) == "function" then
                return origNamecall(self, ...)
            end
            return nil
        end)
        if type(origNamecall) == "function" then
            godNamecall = origNamecall
        end
    end)

    if not ok or type(godNamecall) ~= "function" then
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
-- MODULE 2: KILL AURA (TỐI ĐA 150)
-- =========================================================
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
	"poison spear",
	"sword",
	"katana",
	"morningstar",
	"kunai",
	"club",
	"machete",
	"knife",
	"hammer",
	"scythe",
	"cultist king mace",
	"infernal sword",
	"ice sword",
	"obsidiron hammer",
	"laser sword",
	"strong axe",
}

local KILL_AURA_PRIORITY_KEYWORDS = {
	"admin axe",
	"cultist king mace",
	"infernal sword",
	"ice sword",
	"poison spear",
	"vampire scythe",
	"scythe",
	"morningstar",
	"obsidiron hammer",
	"laser sword",
	"strong axe",
	"chainsaw",
	"ice axe",
	"katana",
	"trident",
	"spear",
	"good axe",
	"old axe",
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
	local fallbackTool = nil

	for _, priorityKw in ipairs(KILL_AURA_PRIORITY_KEYWORDS) do
		for _, container in ipairs(containers) do
			if container then
				for _, item in ipairs(container:GetChildren()) do
					if isKillAuraCandidateTool(item) then
						local lowerName = tostring(item.Name or ""):lower()
						if lowerName:find(priorityKw, 1, true) then
							return item
						end
						if not fallbackTool then
							fallbackTool = item
						end
					end
				end
			end
		end
	end

	return fallbackTool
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
-- MODULE 3: KILL AURA CÂY (NO-HOLD, LỌC AXE, TỰ TĂNG ID)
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

-- =========================================================
-- MODULE 4: AUTO TRỒNG CÂY NON
-- =========================================================
getgenv().AutoPlantSaplings = false

local SAPLING_KEYWORDS = {
    "Sapling",
    "Snowy Sapling",
}

local function isSaplingItem(item)
    if not item then
        return false
    end
    local name = tostring(item.Name or "")
    local lower = name:lower()
    for _, kw in ipairs(SAPLING_KEYWORDS) do
        if name == kw or lower:find(kw:lower(), 1, true) then
            return true
        end
    end
    return false
end

task.spawn(function()
    while true do
        if getgenv().AutoPlantSaplings then
            pcall(function()
                local itemsFolder = Workspace:FindFirstChild("Items")
                local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
                local requestPlant = remoteEvents and remoteEvents:FindFirstChild("RequestPlantItem")
                if itemsFolder and requestPlant then
                    for _, item in ipairs(itemsFolder:GetChildren()) do
                        if isSaplingItem(item) then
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

-- =========================================================
-- MODULE 5: AUTO CỨU NGƯỜI KHÁC (ĐỒNG BỘ VỚI RAW MODULE cuu.lua)
-- =========================================================
getgenv().AutoRevivePlayersActive = false

local function setAutoRevivePlayers(state)
    local nextState = (state == true)
    env.AutoRevivePlayersActive = nextState
    getgenv().AutoRevivePlayersActive = nextState

    if type(env.HKM_ApplyAutoReviveRawState) == "function" then
        pcall(function()
            env.HKM_ApplyAutoReviveRawState(nextState)
        end)
    end

    if type(refreshAllFloatingButtons) == "function" then
        refreshAllFloatingButtons()
    end
end

-- =========================================================
-- MODULE 6: SPEED (TÙY CHỈNH, MẶC ĐỊNH 50)
-- =========================================================
local SPEED_DEFAULT_VALUE = 50
local SPEED_MIN_VALUE = 16
local SPEED_MAX_VALUE = 200
local SPEED_FALLBACK_WALK = 16

getgenv().SpeedActive = false
getgenv().SpeedValue = SPEED_DEFAULT_VALUE

local speedRunning = false

local function normalizeSpeedValue(val)
    local num = tonumber(val)
    if not num or num ~= num then
        return SPEED_DEFAULT_VALUE
    end
    return math.clamp(num, SPEED_MIN_VALUE, SPEED_MAX_VALUE)
end

local function applyWalkSpeed(speedVal)
    pcall(function()
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.WalkSpeed = speedVal
        end
    end)
end

local function setSpeed(state)
    local nextState = (state == true)
    getgenv().SpeedActive = nextState

    if nextState then
        applyWalkSpeed(normalizeSpeedValue(getgenv().SpeedValue))
        if not speedRunning then
            speedRunning = true
            task.spawn(function()
                while getgenv().SpeedActive do
                    applyWalkSpeed(normalizeSpeedValue(getgenv().SpeedValue))
                    task.wait(0.15)
                end
                speedRunning = false
            end)
        end
    else
        applyWalkSpeed(SPEED_FALLBACK_WALK)
    end

    if type(refreshAllFloatingButtons) == "function" then
        refreshAllFloatingButtons()
    end
end

local function setSpeedValue(val)
    local nextVal = normalizeSpeedValue(val)
    getgenv().SpeedValue = nextVal
    if getgenv().SpeedActive then
        applyWalkSpeed(nextVal)
    end
end

LocalPlayer.CharacterAdded:Connect(function()
    if getgenv().SpeedActive then
        task.wait(0.25)
        applyWalkSpeed(normalizeSpeedValue(getgenv().SpeedValue))
    end
end)

-- =========================================================
-- GIAO DIỆN TAB MAIN (CHỈ 5 CHỨC NĂNG + SPEED)
-- =========================================================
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

safeCall(Tabs.Main, "Toggle", {
    Title = "Tự Động Trồng Cây Non",
    Default = false,
    Callback = function(state)
        getgenv().AutoPlantSaplings = state
        refreshAllFloatingButtons()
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

safeCall(Tabs.Main, "Section", { Title = "Tự Động Cứu Người Khác" })

safeCall(Tabs.Main, "Toggle", {
    Title = "Bật Auto Cứu Người Khác",
    Default = false,
    Callback = function(state)
        setAutoRevivePlayers(state)
    end
})

safeCall(Tabs.Main, "Section", { Title = "Speed" })

safeCall(Tabs.Main, "Toggle", {
    Title = "Bật Speed",
    Default = false,
    Callback = function(state)
        setSpeed(state)
    end
})

safeCall(Tabs.Main, "Slider", {
    Title = "Tốc Độ (Speed)",
    Value = { Min = 16, Max = 200, Default = 50 },
    Step = 1,
    Callback = function(val)
        setSpeedValue(val)
    end
})

-- =========================================================
-- ĐĂNG KÝ NÚT NỔI & TAB ON/OFF CHO CÁC CHỨC NĂNG
-- =========================================================
local floatDefinitions = {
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
        defaultPos = UDim2.fromOffset(215, 70),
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
        id = "AutoPlantSaplings",
        label = "Trồng Cây Non",
        defaultPos = UDim2.fromOffset(350, 70),
        getState = function() return getgenv().AutoPlantSaplings == true end,
        setState = function(state) getgenv().AutoPlantSaplings = (state == true); refreshAllFloatingButtons() end
    },
    {
        id = "AutoRevivePlayers",
        label = "Cứu Người Khác",
        defaultPos = UDim2.fromOffset(215, 120),
        getState = function() return getgenv().AutoRevivePlayersActive == true end,
        setState = function(state) setAutoRevivePlayers(state == true) end
    },
    {
        id = "Speed",
        label = "Speed",
        defaultPos = UDim2.fromOffset(350, 120),
        getState = function() return getgenv().SpeedActive == true end,
        setState = function(state) setSpeed(state == true) end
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
                entry.setFloatingVisible(vis == true)
            end
        end
    })
end

refreshAllFloatingButtons()

-- =========================================================
-- TỰ ĐỘNG TẮT TẤT CẢ CHỨC NĂNG KHI ẤN THOÁT MENU
-- =========================================================
local isShuttingDownMenu = false

local function turnOffAllFeaturesOnExit()
    if isShuttingDownMenu then return end
    isShuttingDownMenu = true

    setNpcGodMode(false, false)
    getgenv().AutoPlantSaplings = false
    setAutoRevivePlayers(false)
    getgenv().KillAuraActive = false
    getgenv().TreeKillAuraActive = false
    setSpeed(false)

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
