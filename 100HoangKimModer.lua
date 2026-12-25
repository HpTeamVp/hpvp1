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
local RunService = game:GetService("RunService")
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
    TeleFarm = safeCreateTab("Tele Farm", "map-pin"),
    Auto = safeCreateTab("Auto", "repeat"),
    Main = safeCreateTab("Main", "star"),
    Esp = safeCreateTab("Esp", "eye"),
    Khac = safeCreateTab("Khác", "sliders"),
    OnOff = safeCreateTab("floating", "toggle-right"),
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
FloatingGui.DisplayOrder = 9999
FloatingGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
FloatingGui.Parent = PlayerGui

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
        if opts.oneShot then
            btn.Text = label
        else
            btn.Text = label .. "\n" .. (active and "[ ON ]" or "[ OFF ]")
        end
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
        local cam0 = Workspace.CurrentCamera
            local vp = cam0 and cam0.ViewportSize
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
		FlySpeed = 150,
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
				vy = inp * math.min(sp, 30)
			elseif mode == "dron" then
				if inp ~= 0 then KhacState.Cfg.DroneHeight = khacClamp(KhacState.Cfg.DroneHeight + inp * 6 * dt, 1, 100) end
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
				or o:IsA("Explosion") then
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
						recordProp(o, "Lifetime", o.Lifetime)
						o.Lifetime = NumberRange.new(0.01, 0.01)
					elseif o:IsA("Trail") then recordProp(o, "Lifetime", o.Lifetime); o.Lifetime = 0.01 elseif o:IsA("Beam") then
						local _ = o
					end
				end)
			elseif o:IsA("PointLight") or o:IsA("SpotLight") or o:IsA("SurfaceLight") then
				if o.Enabled then
					recordProp(o, "Enabled", true)
					o.Enabled = false
				end
				pcall(function()
					if o.Shadows then recordProp(o, "Shadows", true) end; o.Shadows = false
				end)
			elseif o:IsA("Decal") or o:IsA("Texture") then
				if o.Transparency ~= 1 then
					recordProp(o, "Transparency", o.Transparency)
					o.Transparency = 1
				end
			elseif o:IsA("SurfaceAppearance") then
				pcall(function()
					local _ = o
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

	local khacCharFlags = { "Speed", "FlyAir", "NoClip", "JumpingAir" }
	root:Add(LocalPlayer.CharacterAdded:Connect(function(char)
		KhacNoClip.snap = {}
		KhacState.Snap.fly_ps_FlyAir = nil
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

KhacState:Set("Speed", true) -- bật sẵn khi chạy script
KhacState:Set("NightVision", true) -- bật sẵn khi chạy script

safeCall(Tabs.Khac, "Section", { Title = "Tiện Ích & Di Chuyển (Độc Lập)" })

local function khacSyncToggleOn(tg)
	if tg == nil then return end
	for _, m in ipairs({ "Set", "SetValue", "SetState", "Update" }) do
		local ok, fn = pcall(function() return tg[m] end)
		if ok and type(fn) == "function" then
			pcall(fn, tg, true)
			return
		end
	end
end

for _, item in ipairs(KhacTab.PageDef[2]) do
	local kind = item[1]
	local label = item[2]
	local key = item[3]
	if kind == "t" then
		local tg = safeCall(Tabs.Khac, "Toggle", {
			Title = label,
			Default = KhacState:Get(key),
			Value = KhacState:Get(key),
			Callback = function(state)
				KhacState:Set(key, state); refreshAllFloatingButtons()
			end
		})
		if KhacState:Get(key) then khacSyncToggleOn(tg) end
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
-- TAB MAIN: ALL MOD IM & HITBOX ALL MOD (TRÍCH TỪ MenuModular_1, GIỮ NGUYÊN LOGIC)
-- =========================================================
local ModCfg = {
    ScanRange = 150,
    ScanInterval = 0.15,
    HitboxSize = 25,
}
local ModF = { HitboxAll = false, AllModIm = false }

local ModUtil = {}
function ModUtil.hrp()
    local c = LocalPlayer.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end
function ModUtil.safe(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then warn("[HoangKimModer] " .. tostring(err)) end
end

-- TargetScanner: quét bằng GetPartBoundsInRadius + cache theo ScanInterval
local ModScanner = { cache = {}, last = 0 }
local modOverlap = OverlapParams.new()
modOverlap.FilterType = Enum.RaycastFilterType.Exclude
local modLosParams = RaycastParams.new()
modLosParams.FilterType = Enum.RaycastFilterType.Exclude

-- Trả về humanoid, root nếu Model hợp lệ (NPC/Mob còn sống, không phải người chơi)
function ModScanner.validate(model)
    if not model or not model.Parent or not model:IsA("Model") then return nil end
    if model == LocalPlayer.Character or Players:GetPlayerFromCharacter(model) then return nil end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health <= 0 then return nil end
    local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
    if not root then return nil end
    return hum, root
end

function ModScanner.get(force)
    local now = os.clock()
    if not force and now - ModScanner.last < ModCfg.ScanInterval then return ModScanner.cache end
    ModScanner.last = now
    local myRoot = ModUtil.hrp()
    local list = {}
    if myRoot then
        local debris = Workspace:FindFirstChild("_Debris")
        local npcFolder = debris and debris:FindFirstChild("NPCs")
        modOverlap.FilterDescendantsInstances = { LocalPlayer.Character }
        local seen = {}
        for _, part in Workspace:GetPartBoundsInRadius(myRoot.Position, ModCfg.ScanRange, modOverlap) do
            local m = part
            while m and m ~= Workspace do -- đi lên tới Model có Humanoid hoặc Model con trực tiếp của _Debris.NPCs
                if m:IsA("Model") and (m:FindFirstChildOfClass("Humanoid") or m.Parent == npcFolder) then break end
                m = m.Parent
            end
            if npcFolder and m and m ~= Workspace and m:IsDescendantOf(npcFolder) and not seen[m] then
                seen[m] = true
                local hum, root = ModScanner.validate(m)
                if root then
                    local d = (root.Position - myRoot.Position).Magnitude
                    if d <= ModCfg.ScanRange then
                        -- khả năng tiếp cận: bị che thì cộng phạt khoảng cách để ưu tiên mục tiêu thấy được
                        modLosParams.FilterDescendantsInstances = { LocalPlayer.Character, m }
                        local blocked = Workspace:Raycast(myRoot.Position, root.Position - myRoot.Position, modLosParams)
                        table.insert(list, { model = m, root = root, hum = hum, dist = d, score = d + (blocked and 25 or 0) })
                    end
                end
            end
        end
        table.sort(list, function(a, b) return a.score < b.score end)
    end
    ModScanner.cache = list
    return list
end

-- Hitbox All Mod + All Mod Im: chạy theo nhịp ScanInterval, lưu/khôi phục giá trị gốc
local modHbOrig = setmetatable({}, { __mode = "k" })   -- root -> {Size, CanCollide, Transparency, Massless}
local modImOrig = setmetatable({}, { __mode = "k" })   -- humanoid -> {WalkSpeed, JumpPower, JumpHeight, AutoRotate}

local function modRestoreHitbox(root)
    local o = modHbOrig[root]
    if o and root.Parent then
        root.Size, root.CanCollide, root.Transparency, root.Massless = o.Size, o.CanCollide, o.Transparency, o.Massless
    end
    modHbOrig[root] = nil
end
local function modRestoreMob(hum)
    local o = modImOrig[hum]
    if o and hum.Parent then
        hum.WalkSpeed, hum.JumpPower, hum.JumpHeight, hum.AutoRotate = o.WalkSpeed, o.JumpPower, o.JumpHeight, o.AutoRotate
    end
    modImOrig[hum] = nil
end

local modAcc = 0
local function modStep(dt)
    modAcc += dt
    if modAcc < 0.2 then return end
    modAcc = 0
    local inRange = {}
    for _, t in ModScanner.get() do
        inRange[t.root] = true
        if t.hum then inRange[t.hum] = true end
        if ModF.HitboxAll then
            if not modHbOrig[t.root] then
                modHbOrig[t.root] = { Size = t.root.Size, CanCollide = t.root.CanCollide, Transparency = t.root.Transparency, Massless = t.root.Massless }
            end
            -- phóng to HRP: phủ cả vùng dưới đất / sau tường để đòn đánh vẫn trúng
            t.root.Size = Vector3.one * ModCfg.HitboxSize
            t.root.CanCollide = false
            t.root.Transparency = 0.8
            t.root.Massless = true
        end
        if ModF.AllModIm and t.hum then
            if not modImOrig[t.hum] then
                modImOrig[t.hum] = { WalkSpeed = t.hum.WalkSpeed, JumpPower = t.hum.JumpPower, JumpHeight = t.hum.JumpHeight, AutoRotate = t.hum.AutoRotate }
            end
            -- Giữ mob đứng yên (không di chuyển / không đuổi được người chơi)
            t.hum.WalkSpeed, t.hum.JumpPower, t.hum.JumpHeight, t.hum.AutoRotate = 0, 0, 0, false
        end
    end
    -- trả lại mục tiêu đã ra ngoài tầm / chết / tắt tính năng
    for root in pairs(modHbOrig) do if not ModF.HitboxAll or not inRange[root] then modRestoreHitbox(root) end end
    for hum in pairs(modImOrig) do if not ModF.AllModIm or not inRange[hum] then modRestoreMob(hum) end end
end

local modConn = nil
local function modUpdateConn()
    if ModF.HitboxAll or ModF.AllModIm then
        if not modConn then modConn = RunService.Heartbeat:Connect(modStep) end
    else
        if modConn then modConn:Disconnect() modConn = nil end
        for r in pairs(modHbOrig) do modRestoreHitbox(r) end
        for h in pairs(modImOrig) do modRestoreMob(h) end
    end
end

local function setModFlag(flag, value)
    value = value and true or false
    if ModF[flag] == value then return end
    ModF[flag] = value
    modUpdateConn()
end

-- =========================================================
-- KILL AURA (100 DAYS AT SEA: quét workspace._Debris.NPCs, đánh bằng ReplicatedStorage.AxeHit)
-- =========================================================
local KILL_AURA_LOOP_DELAY = 0.1
local killAuraRadius = 150
local killAuraOn = false
local killAuraRunning = false
local killAuraHitCounter = 1
local killAuraMultiOn = true
local killAuraMaxTargets = 5

local function killAuraHoldingSpear()
    local character = LocalPlayer.Character
    if not character then return false end
    for _, child in ipairs(character:GetChildren()) do
        if child:IsA("Tool") and (string.find(child.Name, "Spear", 1, true) or string.find(child.Name, "Trident", 1, true)) then
            return true
        end
    end
    return false
end

local function killAuraWeaponRemote()
    local character = LocalPlayer.Character
    if character then
        for _, child in ipairs(character:GetChildren()) do
            if child:IsA("Tool") then
                if string.find(child.Name, "Spear", 1, true) then
                    return "SpearHit"
                end
                if string.find(child.Name, "Sword", 1, true) or string.find(child.Name, "Scythe", 1, true) or string.find(child.Name, "Trident", 1, true) or string.find(child.Name, "Cutlass", 1, true) or string.find(child.Name, "Monk Staff", 1, true) then
                    return "SwordHit"
                end
            end
        end
    end
    return "AxeHit"
end

local function killAuraStep()
    local character = LocalPlayer.Character
    local hrp = character and character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local remoteName = killAuraWeaponRemote()
    local remote = ReplicatedStorage:FindFirstChild(remoteName)
    local debris = Workspace:FindFirstChild("_Debris")
    local npcs = debris and debris:FindFirstChild("NPCs")
    if not (remote and remote:IsA("RemoteEvent") and npcs) then return end
    local attackTool = character:FindFirstChild("Ice Sword") or character:FindFirstChild("Ghost Scythe") or character:FindFirstChild("Coral Trident") or character:FindFirstChild("Cutlass") or character:FindFirstChild("Cyber Sword") or character:FindFirstChild("Samurai Long Sword") or character:FindFirstChild("Monk Staff")
    local hasAxe, hasSpear, hasSword = false, false, false
    for _, child in ipairs(character:GetChildren()) do
        if child:IsA("Tool") then
            if string.find(child.Name, "Axe", 1, true) then hasAxe = true end
            if string.find(child.Name, "Spear", 1, true) then hasSpear = true end
            if string.find(child.Name, "Sword", 1, true) or string.find(child.Name, "Cutlass", 1, true) or string.find(child.Name, "Trident", 1, true) then hasSword = true end
        end
    end
    if (remoteName == "SwordHit" or (hasAxe and hasSpear and hasSword)) and attackTool then
        local swordTool = attackTool
        local swordRemote = swordTool and swordTool:FindFirstChild("Remote")
        if swordRemote and swordRemote:IsA("RemoteEvent") then
            pcall(function()
                swordRemote:FireServer("Attack")
            end)
        end
    end
    local remotes = { remote }
    if hasAxe and hasSpear then
        local axeRemote = ReplicatedStorage:FindFirstChild("AxeHit")
        local spearRemote = ReplicatedStorage:FindFirstChild("SpearHit")
        if axeRemote and axeRemote:IsA("RemoteEvent") and spearRemote and spearRemote:IsA("RemoteEvent") then
            remotes = { spearRemote, axeRemote }
            local swordHitRemote = ReplicatedStorage:FindFirstChild("SwordHit")
            if hasSword and swordHitRemote and swordHitRemote:IsA("RemoteEvent") then
                table.insert(remotes, swordHitRemote)
            end
        end
    end
    local maxHits = killAuraMultiOn and killAuraMaxTargets or 1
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
        if not killAuraOn then break end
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

local function setKillAura(state)
    killAuraOn = (state == true)
    if killAuraOn and not killAuraRunning then
        killAuraRunning = true
        task.spawn(function()
            while killAuraOn do
                pcall(killAuraStep)
                task.wait(KILL_AURA_LOOP_DELAY)
            end
            killAuraRunning = false
        end)
    end
end

-- =========================================================
-- TELE FARM LỬA (workspace._Carryables: "Wooden Pallete" / "Wooden Plank" -> tele về _Raft)
-- =========================================================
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

local function teleFarmGetCFrame(inst)
    if not inst then return nil end
    if inst:IsA("Model") then
        local ok, cf = pcall(function() return inst:GetPivot() end)
        if ok then return cf end
    elseif inst:IsA("BasePart") then
        return inst.CFrame
    end
    return nil
end

local function teleFarmGetHrp()
    local character = LocalPlayer.Character
    return character and character:FindFirstChild("HumanoidRootPart")
end

local function teleFarmTo(cf)
    local hrp = teleFarmGetHrp()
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
    local hrp = teleFarmGetHrp()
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
            local itemCF = teleFarmGetCFrame(item)
            if itemCF and (itemCF.Position - (teleFarmGetHrp() or hrp).Position).Magnitude <= TeleFarmCfg.Range then
                teleFarmTo(itemCF)
                task.wait(TeleFarmCfg.Delay)
                local args = { item }
                pcall(function()
                    pickRemote:FireServer(table.unpack(args))
                end)
                task.wait(TeleFarmCfg.Delay)

                teleFarmTo(teleFarmGetCFrame(raft))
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

-- =========================================================
-- TELE FARM NÉN (workspace._Carryables -> tele về _Decal)
-- =========================================================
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
    return teleFarmGetCFrame(nenPartTargetCache)
end

local function teleFarmNenWaitArrive()
    for _ = 1, 30 do
        local cf = teleFarmNenGetTargetCF()
        local hrp = teleFarmGetHrp()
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
    local itemCF = teleFarmGetCFrame(item)
    if not itemCF then return false end
    return (itemCF.Position - targetCF.Position).Magnitude < 20
end

local function teleFarmNenStep()
    local hrp = teleFarmGetHrp()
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
            local itemCF = teleFarmGetCFrame(item)
            if itemCF and (itemCF.Position - (teleFarmGetHrp() or hrp).Position).Magnitude <= TeleFarmNenCfg.Range then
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

local function modFeatureStopAll()
    setModFlag("HitboxAll", false)
    setModFlag("AllModIm", false)
    setKillAura(false)
    setTeleFarm(false)
    setTeleFarmNen(false)
end

safeCall(Tabs.Main, "Section", { Title = "Hitbox & All Mod Im" })
safeCall(Tabs.Main, "Toggle", {
    Title = "Hitbox All Mod",
    Default = false,
    Callback = function(state)
        setModFlag("HitboxAll", state == true)
    end
})
safeCall(Tabs.Main, "Slider", {
    Title = "Cỡ Hitbox",
    Value = { Min = 2, Max = 200, Default = ModCfg.HitboxSize },
    Step = 1,
    Callback = function(val)
        ModCfg.HitboxSize = math.clamp(tonumber(val) or ModCfg.HitboxSize, 2, 200)
    end
})
safeCall(Tabs.Main, "Toggle", {
    Title = "All Mod Im",
    Default = false,
    Callback = function(state)
        setModFlag("AllModIm", state == true)
    end
})

safeCall(Tabs.Main, "Section", { Title = "Kill Aura (100 Days At Sea)" })
safeCall(Tabs.Main, "Toggle", {
    Title = "Kill Aura",
    Default = false,
    Callback = function(state)
        setKillAura(state == true)
    end
})
safeCall(Tabs.Main, "Slider", {
    Title = "Phạm vi Kill Aura",
    Value = { Min = 0, Max = 150, Default = killAuraRadius },
    Step = 1,
    Callback = function(val)
        killAuraRadius = math.clamp(tonumber(val) or killAuraRadius, 0, 150)
    end
})
safeCall(Tabs.Main, "Toggle", {
    Title = "Nhiều mục tiêu",
    Value = killAuraMultiOn,
    Callback = function(state)
        killAuraMultiOn = (state == true)
    end
})
safeCall(Tabs.Main, "Slider", {
    Title = "Số mục tiêu (tối đa 5)",
    Value = { Min = 1, Max = 5, Default = killAuraMaxTargets },
    Step = 1,
    Callback = function(val)
        killAuraMaxTargets = math.clamp(math.floor(tonumber(val) or killAuraMaxTargets), 1, 5)
    end
})

local treeAuraStop = function() end
local treeAuraApi = { get = function() return false end, set = function() end }
local treeHpApi = { get = function() return false end, set = function() end }

do
    local TreeAuraCfg = { Radius = 100, Interval = 0.2 }
    local treeAuraOn = false
    local treeAuraRunning = false
    local treeAuraCounter = 1
    local treeHpOn = false
    local treeHpGui = {}
    local treeHpConn = nil
    local treeHpAcc = 0

    local function treeGetModels()
        local list = {}
        local debris = Workspace:FindFirstChild("_Debris")
        local islands = debris and debris:FindFirstChild("Islands")
        if not islands then return list end
        for _, obj in ipairs(islands:GetDescendants()) do
            if obj:IsA("Model") and obj.Parent and obj.Parent.Name == "Trees" then
                table.insert(list, obj)
            end
        end
        return list
    end

    local function treeGetRootPart(model)
        return model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
    end

    local function treeTrunk(model)
        local t = model:FindFirstChild("Trunk", true)
        if t and t:IsA("BasePart") then return t end
        return treeGetRootPart(model)
    end

    local function treeAuraStep()
        local hrp = ModUtil.hrp()
        local remote = ReplicatedStorage:FindFirstChild("AxeHit")
        if not (hrp and remote and remote:IsA("RemoteEvent")) then return end
        local candidates = {}
        for _, model in ipairs(treeGetModels()) do
            local root = treeGetRootPart(model)
            if root then
                local d = (root.Position - hrp.Position).Magnitude
                if d <= TreeAuraCfg.Radius then
                    table.insert(candidates, { m = model, d = d })
                end
            end
        end
        table.sort(candidates, function(a, b) return a.d < b.d end)
        for _, c in ipairs(candidates) do
            if not treeAuraOn then break end
            local counter = treeAuraCounter
            treeAuraCounter += 1
            pcall(function()
                remote:FireServer(c.m, "tree", counter)
            end)
        end
    end

    local function setTreeAura(state)
        treeAuraOn = state == true
        if treeAuraOn and not treeAuraRunning then
            treeAuraRunning = true
            task.spawn(function()
                while treeAuraOn do
                    pcall(treeAuraStep)
                    task.wait(TreeAuraCfg.Interval)
                end
                treeAuraRunning = false
            end)
        end
    end

    local function treeReadHp(model)
        local hum = model:FindFirstChildOfClass("Humanoid")
        if hum then return hum.Health, hum.MaxHealth end
        local hp = model:GetAttribute("Health") or model:GetAttribute("HP")
        if hp then
            return hp, model:GetAttribute("MaxHealth") or model:GetAttribute("MaxHP")
        end
        local nv = model:FindFirstChild("Health") or model:FindFirstChild("HP")
        if nv and (nv:IsA("NumberValue") or nv:IsA("IntValue")) then
            local mx = model:FindFirstChild("MaxHealth")
            return nv.Value, mx and mx.Value
        end
        return nil, nil
    end

    local function treeGetBillboard(model)
        local bb = treeHpGui[model]
        if bb and bb.Parent then return bb end
        local root = treeTrunk(model)
        if not root then return nil end
        bb = Instance.new("BillboardGui")
        bb.Name = "HKM_TreeHP"
        bb.Size = UDim2.fromOffset(130, 24)
        bb.AlwaysOnTop = true
        bb.Adornee = root
        bb.Parent = root
        local lbl = Instance.new("TextLabel")
        lbl.Name = "Text"
        lbl.BackgroundTransparency = 1
        lbl.Size = UDim2.fromScale(1, 1)
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 14
        lbl.TextColor3 = Color3.fromRGB(255, 230, 90)
        lbl.TextStrokeTransparency = 0
        lbl.Parent = bb
        treeHpGui[model] = bb
        return bb
    end

    local function treeHpStep()
        local seen = {}
        for _, model in ipairs(treeGetModels()) do
            local bb = treeGetBillboard(model)
            if bb then
                seen[model] = true
                local hp, mx = treeReadHp(model)
                local text = "HP: ?"
                if hp then
                    if mx then
                        text = string.format("HP: %.0f/%.0f", hp, mx)
                    else
                        text = string.format("HP: %.0f", hp)
                    end
                end
                bb.Text.Text = text
            end
        end
        for m, bb in pairs(treeHpGui) do
            if not seen[m] then
                pcall(function() bb:Destroy() end)
                treeHpGui[m] = nil
            end
        end
    end

    local function setTreeHp(state)
        treeHpOn = state == true
        if treeHpOn then
            if not treeHpConn then
                treeHpAcc = 0
                treeHpConn = RunService.Heartbeat:Connect(function(dt)
                    treeHpAcc += dt
                    if treeHpAcc < 0.5 then return end
                    treeHpAcc = 0
                    pcall(treeHpStep)
                end)
            end
        else
            if treeHpConn then
                treeHpConn:Disconnect()
                treeHpConn = nil
            end
            for m, bb in pairs(treeHpGui) do
                pcall(function() bb:Destroy() end)
                treeHpGui[m] = nil
            end
        end
    end

    treeAuraStop = function()
        setTreeAura(false)
        setTreeHp(false)
    end

    treeAuraApi.get = function() return treeAuraOn end
    treeAuraApi.set = setTreeAura
    treeHpApi.get = function() return treeHpOn end
    treeHpApi.set = setTreeHp
    safeCall(Tabs.Main, "Section", { Title = "Tree Aura" })
    safeCall(Tabs.Main, "Toggle", {
        Title = "Tree Aura",
        Default = false,
        Callback = function(state)
            setTreeAura(state == true)
            refreshAllFloatingButtons()
        end
    })
    safeCall(Tabs.Main, "Slider", {
        Title = "Phạm vi Tree Aura",
        Value = { Min = 0, Max = 150, Default = TreeAuraCfg.Radius },
        Step = 1,
        Callback = function(val)
            TreeAuraCfg.Radius = math.clamp(tonumber(val) or TreeAuraCfg.Radius, 0, 150)
        end
    })
    safeCall(Tabs.Main, "Toggle", {
        Title = "Hiện HP Tree",
        Default = false,
        Callback = function(state)
            setTreeHp(state == true)
            refreshAllFloatingButtons()
        end
    })
end

safeCall(Tabs.TeleFarm, "Section", { Title = "Tele Farm Lửa" })
safeCall(Tabs.TeleFarm, "Toggle", {
    Title = "Tele Farm Lửa",
    Default = false,
    Callback = function(state)
        setTeleFarm(state == true)
    end
})
safeCall(Tabs.TeleFarm, "Slider", {
    Title = "Tốc độ Tele (ms, càng thấp càng nhanh)",
    Value = { Min = 50, Max = 1000, Default = 140 },
    Step = 10,
    Callback = function(val)
        TeleFarmCfg.Delay = math.clamp(tonumber(val) or 140, 50, 1000) / 1000
    end
})

safeCall(Tabs.TeleFarm, "Section", { Title = "Tele Farm Nén" })
safeCall(Tabs.TeleFarm, "Toggle", {
    Title = "Tele Farm Nén",
    Default = false,
    Callback = function(state)
        setTeleFarmNen(state == true)
    end
})
safeCall(Tabs.TeleFarm, "Slider", {
    Title = "Tốc độ Tele Nén (ms, càng thấp càng nhanh)",
    Value = { Min = 50, Max = 1000, Default = 140 },
    Step = 10,
    Callback = function(val)
        TeleFarmNenCfg.Delay = math.clamp(tonumber(val) or 140, 50, 1000) / 1000
    end
})

local autoShootStop = function() end
local autoGunApi = { get = function() return false end, set = function() end }

do
    local AUTO_SHOOT_WEAPONS = { "Snowball Launcher", "Crossbow", "Flintlock" }
    local autoShootOn = false
    local autoShootRunning = false
    local autoShootCounter = 1
    local autoGunOn = false
    local autoGunRunning = false

    local function autoShootTarget()
        local hrp = teleFarmGetHrp()
        local debris = Workspace:FindFirstChild("_Debris")
        local npcs = debris and debris:FindFirstChild("NPCs")
        if not (hrp and npcs) then return nil end
        local bestRoot, bestDist = nil, math.huge
        local losParams = RaycastParams.new()
        losParams.FilterType = Enum.RaycastFilterType.Exclude
        losParams.FilterDescendantsInstances = { LocalPlayer.Character, npcs }
        losParams.RespectCanCollide = true
        for _, model in ipairs(npcs:GetDescendants()) do
            if model:IsA("Model") and model:FindFirstChildOfClass("Humanoid") then
                local _, root = ModScanner.validate(model)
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

    local function setAutoShoot(state)
        autoShootOn = state == true
        if autoShootOn and not autoShootRunning then
            autoShootRunning = true
            task.spawn(function()
                while autoShootOn do
                    pcall(autoShootStep)
                    task.wait(0.2)
                end
                autoShootRunning = false
            end)
        end
    end

    local function autoGunStep()
        local character = LocalPlayer.Character
        local hum = character and character:FindFirstChildOfClass("Humanoid")
        local backpack = LocalPlayer:FindFirstChild("Backpack")
        if not (hum and hum.Health > 0 and backpack) then return end
        for _, name in ipairs(AUTO_SHOOT_WEAPONS) do
            local tool = backpack:FindFirstChild(name)
            if tool then tool.Parent = character end
        end
    end

    local function setAutoGun(state)
        autoGunOn = state == true
        if autoGunOn and not autoGunRunning then
            autoGunRunning = true
            task.spawn(function()
                while autoGunOn do
                    pcall(autoGunStep)
                    task.wait(0.2)
                end
                autoGunRunning = false
            end)
        end
    end

    autoGunApi.get = function() return autoGunOn end
    autoGunApi.set = setAutoGun

    autoShootStop = function()
        setAutoShoot(false)
        setAutoGun(false)
    end

    setAutoShoot(true)

    safeCall(Tabs.Auto, "Section", { Title = "Auto Bắn" })
    safeCall(Tabs.Auto, "Toggle", {
        Title = "Auto Bắn",
        Value = autoShootOn,
        Callback = function(state)
            setAutoShoot(state == true)
        end
    })
    safeCall(Tabs.Auto, "Toggle", {
        Title = "Cầm Lên Tay All Súng",
        Default = false,
        Callback = function(state)
            setAutoGun(state == true)
            refreshAllFloatingButtons()
        end
    })
end

local autoEquipStop = function() end

do
    local autoEquipOn = { Axe = false, Spear = false, Sword = false }
    local autoEquipRunning = { Axe = false, Spear = false, Sword = false }
    local autoEquipTool = {}

    local function autoEquipStep(kind)
        local character = LocalPlayer.Character
        local hum = character and character:FindFirstChildOfClass("Humanoid")
        local backpack = LocalPlayer:FindFirstChild("Backpack")
        if not (hum and hum.Health > 0 and backpack) then return end
        local tool = autoEquipTool[kind]
        if not tool or (tool.Parent ~= character and tool.Parent ~= backpack) then
            tool = nil
            for _, container in ipairs({ character, backpack }) do
                for _, item in ipairs(container:GetChildren()) do
                    if not tool and item:IsA("Tool") and string.find(item.Name, kind, 1, true) then
                        tool = item
                    end
                end
            end
            autoEquipTool[kind] = tool
        end
        if tool and tool.Parent == backpack then
            tool.Parent = character
        end
    end

    local function setAutoEquip(kind, state)
        autoEquipOn[kind] = state == true
        if not autoEquipOn[kind] then autoEquipTool[kind] = nil end
        if autoEquipOn[kind] and not autoEquipRunning[kind] then
            autoEquipRunning[kind] = true
            task.spawn(function()
                while autoEquipOn[kind] do
                    pcall(autoEquipStep, kind)
                    task.wait(0.2)
                end
                autoEquipRunning[kind] = false
            end)
        end
    end

    autoEquipStop = function()
        setAutoEquip("Axe", false)
        setAutoEquip("Spear", false)
        setAutoEquip("Sword", false)
    end

    safeCall(Tabs.Auto, "Section", { Title = "Cầm 2 Vũ Khí" })
    for _, kind in ipairs({ "Axe", "Spear", "Sword" }) do
        safeCall(Tabs.Auto, "Toggle", {
            Title = "Trang Bị " .. kind,
            Default = false,
            Callback = function(state)
                setAutoEquip(kind, state == true)
            end
        })
    end
end

local autoRowStop = function() end
local autoRowApi = { get = function() return false end, set = function() end }

do
    local autoRowOn = false
    local autoRowRunning = false

    local function setAutoRow(state)
        autoRowOn = state == true
        if autoRowOn and not autoRowRunning then
            autoRowRunning = true
            task.spawn(function()
                while autoRowOn do
                    pcall(function()
                        local character = game:GetService("Players").LocalPlayer.Character
                        local oar = character and character:FindFirstChild("Oar")
                        if oar then
                            game:GetService("ReplicatedStorage").Events.Gameplay.RowBoat:FireServer()
                            oar.RemoteEvent:FireServer()
                        end
                    end)
                    task.wait(0.1)
                end
                autoRowRunning = false
            end)
        end
    end

    autoRowApi.get = function() return autoRowOn end
    autoRowApi.set = setAutoRow

    autoRowStop = function()
        setAutoRow(false)
    end

    safeCall(Tabs.Auto, "Section", { Title = "Auto Chèo" })
    safeCall(Tabs.Auto, "Toggle", {
        Title = "Auto Chèo",
        Default = false,
        Callback = function(state)
            setAutoRow(state == true)
            refreshAllFloatingButtons()
        end
    })
end

-- AUTO KHO QUẢ: nhặt Mushroom / Blueberry / Watermelon trong _Carryables, gửi PickUpCarryable(vật thể, vị trí)
local KhoQuaCfg = { Range = 50, Delay = 0.2 }
local KHO_QUA_ITEMS = {
    ["Mushroom"] = true,
    ["Blueberry"] = true,
    ["Watermelon"] = true,
    ["Meat"] = true,
    ["Chicken Fillet"] = true,
    ["Chicken"] = true,
    ["Fillet"] = true,
    ["Steak"] = true,
    ["Coconut"] = true,
}
local khoQuaOn = false
local khoQuaRunning = false

local function khoQuaStep()
    local hrp = teleFarmGetHrp()
    if not hrp then return end
    local carryables = Workspace:FindFirstChild("_Carryables")
    local pickRemote = teleFarmGetRemote("PickUpCarryable")
    if not (carryables and pickRemote) then return end

    local origin = hrp.Position
    for _, item in ipairs(carryables:GetChildren()) do
        if not khoQuaOn then break end
        if KHO_QUA_ITEMS[item.Name] then
            local cf = teleFarmGetCFrame(item)
            if cf and (cf.Position - origin).Magnitude <= KhoQuaCfg.Range then
                pcall(function()
                    pickRemote:FireServer(item, cf.Position)
                end)
                task.wait(KhoQuaCfg.Delay)
            end
        end
    end
end

local function setKhoQua(state)
    khoQuaOn = state and true or false
    if khoQuaOn and not khoQuaRunning then
        khoQuaRunning = true
        task.spawn(function()
            while khoQuaOn do
                pcall(khoQuaStep)
                task.wait(0.1)
            end
            khoQuaRunning = false
        end)
    end
end

safeCall(Tabs.Auto, "Section", { Title = "Auto Kho Quả - Thịt" })
safeCall(Tabs.Auto, "Toggle", {
    Title = "Auto Kho Quả - Thịt",
    Default = false,
    Callback = function(state)
        setKhoQua(state == true)
    end
})
safeCall(Tabs.Auto, "Slider", {
    Title = "Phạm vi Auto Kho Quả - Thịt",
    Value = { Min = 1, Max = 80, Default = 50 },
    Step = 1,
    Callback = function(val)
        KhoQuaCfg.Range = math.clamp(tonumber(val) or 50, 1, 80)
    end
})

local autoFruitStop = function() end
local autoFruitApi = { get = function() return false end, set = function() end }

do
    local FRUIT_NAMES = { "Mushroom", "Blueberry", "Watermelon" }
    local FRUIT_SET = {}
    for _, n in ipairs(FRUIT_NAMES) do FRUIT_SET[n] = true end
    local autoFruitOn = false
    local autoFruitRunning = false
    local AutoFruitCfg = { Range = 100 }
    local autoFruitFired = false

    local function autoFruitFindItem(carryables)
        local hrp = teleFarmGetHrp()
        if not hrp then return nil end
        for _, obj in ipairs(carryables:GetDescendants()) do
            if FRUIT_SET[obj.Name] and (obj:IsA("Model") or obj:IsA("BasePart")) then
                local cf = teleFarmGetCFrame(obj)
                if cf and (cf.Position - hrp.Position).Magnitude <= AutoFruitCfg.Range then
                    return obj
                end
            end
        end
        return nil
    end

    local function setAutoFruit(state)
        autoFruitOn = state == true
        if autoFruitOn and not autoFruitRunning then
            autoFruitRunning = true
            task.spawn(function()
                while autoFruitOn do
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
                autoFruitRunning = false
            end)
        end
    end

    setAutoFruit(true)
    autoFruitApi.get = function() return autoFruitOn end
    autoFruitApi.set = setAutoFruit

    autoFruitStop = function()
        setAutoFruit(false)
    end

    safeCall(Tabs.Auto, "Section", { Title = "Auto Ăn Quả" })
    safeCall(Tabs.Auto, "Toggle", {
        Title = "Auto Ăn Quả",
        Value = autoFruitOn,
        Callback = function(state)
            setAutoFruit(state == true)
            refreshAllFloatingButtons()
        end
    })
    safeCall(Tabs.Auto, "Slider", {
        Title = "Phạm vi Auto Ăn Quả",
        Value = { Min = 1, Max = 150, Default = 100 },
        Step = 1,
        Callback = function(val)
            AutoFruitCfg.Range = math.clamp(tonumber(val) or 100, 1, 150)
        end
    })
end

local seaShellApi = { run = function() end }

do
    local seaShellRunning = false
    local SEASHELL_RANGE = 300

    local function seaShellRun()
        if seaShellRunning then return end
        local startHrp = teleFarmGetHrp()
        if not startHrp then
            warn("[HoangKimModer] Chưa có nhân vật")
            return
        end
        seaShellRunning = true
        local origin = startHrp.CFrame
        task.spawn(function()
            local visited = {}
            while true do
                local hrp = teleFarmGetHrp()
                if not hrp then break end
                local bestCF, bestD, bestObj = nil, SEASHELL_RANGE, nil
                for _, obj in ipairs(Workspace:GetDescendants()) do
                    if not visited[obj] and (obj:IsA("Model") or obj:IsA("BasePart"))
                        and string.find(string.lower(obj.Name), "seashell", 1, true) then
                        local cf = teleFarmGetCFrame(obj)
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
            local hrpEnd = teleFarmGetHrp()
            if hrpEnd then
                pcall(function()
                    hrpEnd.CFrame = origin
                end)
            end
            seaShellRunning = false
        end)
    end

    seaShellApi.run = seaShellRun

    safeCall(Tabs.TeleFarm, "Section", { Title = "Tele Farm SeaShell" })
    safeCall(Tabs.TeleFarm, "Button", {
        Title = "Tele Farm SeaShell",
        Callback = function()
            seaShellRun()
        end
    })
end

-- ESP MOD: mục tiêu trong workspace._Debris.NPCs (npc_humanoid và npc_attribute)
-- Line/Box/Name/Health/Distance vẽ bằng Frame 2D trong ScreenGui riêng (không cần Drawing API)
-- Hologram: Highlight tím (giữ nguyên)
local EspCfg = { Line = false, Box = false, Name = false, Health = false, Distance = false, Hologram = false }
local ESP_BLUE = Color3.fromRGB(0, 170, 255)
local ESP_PURPLE = Color3.fromRGB(170, 0, 255)
local espObj = {}    -- model -> { line, box, name, hp, dist }
local espHolo = {}   -- model -> Highlight
local espConn = nil
local espGui = nil
local espErrWarned = false

local function espGetRoot(model)
    return model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
end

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

local function espFrame(parent, isBox)
    local f = Instance.new("Frame")
    f.BorderSizePixel = 0
    f.Visible = false
    if isBox then
        f.AnchorPoint = Vector2.new(0, 0)
        f.BackgroundTransparency = 1
        local st = Instance.new("UIStroke")
        st.Color = ESP_BLUE
        st.Thickness = 1.5
        st.Parent = f
    else
        f.AnchorPoint = Vector2.new(0.5, 0.5)
        f.BackgroundColor3 = ESP_BLUE
    end
    f.Parent = parent
    return f
end

local function espLabel(parent)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.TextColor3 = ESP_BLUE
    l.TextStrokeTransparency = 0
    l.Font = Enum.Font.GothamBold
    l.TextSize = 13
    l.Size = UDim2.fromOffset(220, 14)
    l.Visible = false
    l.Parent = parent
    return l
end

local function espGetEntry(model)
    local e = espObj[model]
    if e then return e end
    local gui = espGetGui()
    e = {
        line = espFrame(gui, false),
        box = espFrame(gui, true),
        name = espLabel(gui),
        hp = espLabel(gui),
        dist = espLabel(gui),
    }
    espObj[model] = e
    return e
end

local function espRemoveEntry(model)
    local e = espObj[model]
    if not e then return end
    for _, obj in pairs(e) do
        pcall(function() obj:Destroy() end)
    end
    espObj[model] = nil
end

local function espCleanupObj()
    local keys = {}
    for m in pairs(espObj) do table.insert(keys, m) end
    for _, m in ipairs(keys) do espRemoveEntry(m) end
end

local function espHoloSet(model, on)
    local h = espHolo[model]
    if on then
        if not h then
            h = Instance.new("Highlight")
            h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            h.FillColor = ESP_PURPLE
            h.OutlineColor = ESP_PURPLE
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

local function espCleanupAll()
    espCleanupObj()
    local keys = {}
    for m in pairs(espHolo) do table.insert(keys, m) end
    for _, m in ipairs(keys) do espHoloSet(m, false) end
end

local function espDrawModel(model, root, cam, myRoot)
    local e = espGetEntry(model)
    local hum = model:FindFirstChildOfClass("Humanoid")
    local cf, size = model:GetBoundingBox()
    local rp = cam:WorldToViewportPoint(cf.Position)
    local dist = (cf.Position - myRoot.Position).Magnitude
    local vs = cam.ViewportSize

    -- Khung bao: chiếu 8 góc bounding box lên màn hình
    local mnx, mny, mxx, mxy = math.huge, math.huge, -math.huge, -math.huge
    local valid = 0
    for ix = -1, 1, 2 do
        for iy = -1, 1, 2 do
            for iz = -1, 1, 2 do
                local wp = (cf * CFrame.new(ix * size.X / 2, iy * size.Y / 2, iz * size.Z / 2)).Position
                local sp = cam:WorldToViewportPoint(wp)
                if sp.Z > 0 then
                    valid += 1
                    mnx, mny = math.min(mnx, sp.X), math.min(mny, sp.Y)
                    mxx, mxy = math.max(mxx, sp.X), math.max(mxy, sp.Y)
                end
            end
        end
    end
    local x0, y0, x1, y1
    if valid >= 1 and rp.Z > 0 then
        if valid < 8 then
            local halfW = math.clamp(450 / math.max(rp.Z, 1), 16, 140)
            local halfH = math.clamp(750 / math.max(rp.Z, 1), 24, 220)
            mnx = math.min(mnx, rp.X - halfW)
            mxx = math.max(mxx, rp.X + halfW)
            mny = math.min(mny, rp.Y - halfH)
            mxy = math.max(mxy, rp.Y + halfH)
        end
        x0, y0, x1, y1 = mnx, mny, mxx, mxy
    end

    -- Line: từ giữa trên màn hình xuống tâm mob
    if EspCfg.Line and rp.Z > 0 then
        local ax, ay = vs.X / 2, 0
        local bx, by = rp.X, rp.Y
        local dx, dy = bx - ax, by - ay
        e.line.Position = UDim2.fromOffset((ax + bx) / 2, (ay + by) / 2)
        e.line.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), 1.5)
        e.line.Rotation = math.deg(math.atan2(dy, dx))
        e.line.Visible = true
    else
        e.line.Visible = false
    end

    -- Box
    e.box.Visible = EspCfg.Box and x0 ~= nil
    if x0 then
        e.box.Position = UDim2.fromOffset(x0, y0)
        e.box.Size = UDim2.fromOffset(x1 - x0, y1 - y0)
    end

    -- Name / Health / Distance
    local cx = x0 and (x0 + x1) / 2 or rp.X
    local top = y0 or (rp.Y - 25)
    local bot = y1 or (rp.Y + 25)
    local show = rp.Z > 0

    e.name.Visible = EspCfg.Name and show
    if e.name.Visible then
        e.name.Text = model.Name
        e.name.AnchorPoint = Vector2.new(0.5, 1)
        e.name.Position = UDim2.fromOffset(cx, top - 2)
    end

    e.hp.Visible = EspCfg.Health and show
    if e.hp.Visible then
        e.hp.Text = hum and string.format("HP: %d/%d", math.floor(hum.Health), math.floor(hum.MaxHealth)) or "HP: -"
        e.hp.AnchorPoint = Vector2.new(0.5, 1)
        e.hp.Position = UDim2.fromOffset(cx, top - 16)
    end

    e.dist.Visible = EspCfg.Distance and show
    if e.dist.Visible then
        e.dist.Text = string.format("%.0f studs (%.0fm)", dist, dist * 0.28)
        e.dist.AnchorPoint = Vector2.new(0.5, 0)
        e.dist.Position = UDim2.fromOffset(cx, bot + 2)
    end
end

local function espStep()
    if not (EspCfg.Line or EspCfg.Box or EspCfg.Name or EspCfg.Health or EspCfg.Distance or EspCfg.Hologram) then
        return
    end
    local cam = Workspace.CurrentCamera
    local myRoot = ModUtil.hrp()
    local debris = Workspace:FindFirstChild("_Debris")
    local npcFolder = debris and debris:FindFirstChild("NPCs")
    local anyDraw = EspCfg.Line or EspCfg.Box or EspCfg.Name or EspCfg.Health or EspCfg.Distance
    if not anyDraw then espCleanupObj() end

    local alive = {}
    if cam and myRoot and npcFolder then
        for _, model in ipairs(npcFolder:GetDescendants()) do if not (model:IsA("Model") and (model.Parent == npcFolder or model:FindFirstChildOfClass("Humanoid"))) then continue end
            if model:IsA("Model") then
                local root = espGetRoot(model)
                if root then
                    alive[model] = true
                    espHoloSet(model, EspCfg.Hologram)
                    if anyDraw then
                        espDrawModel(model, root, cam, myRoot)
                    end
                end
            end
        end
    end

    -- dọn mục tiêu đã mất khỏi _Debris.NPCs
    local gone = {}
    for m in pairs(espObj) do if not alive[m] then table.insert(gone, m) end end
    for _, m in ipairs(gone) do espRemoveEntry(m) end
    gone = {}
    for m in pairs(espHolo) do if not alive[m] then table.insert(gone, m) end end
    for _, m in ipairs(gone) do espHoloSet(m, false) end
end

local function espUpdateConn()
    local any = false
    for _, v in pairs(EspCfg) do
        if v then any = true; break end
    end
    if any then
        if not espConn then
            espConn = RunService.RenderStepped:Connect(function()
                local ok, err = pcall(espStep)
                if not ok and not espErrWarned then
                    espErrWarned = true
                    warn("[HoangKimModer] ESP lỗi: " .. tostring(err))
                end
            end)
        end
    else
        if espConn then espConn:Disconnect(); espConn = nil end
        espCleanupAll()
        if espGui then
            pcall(function() espGui:Destroy() end)
            espGui = nil
        end
    end
end

local function setEspFlag(flag, value)
    EspCfg[flag] = value and true or false
    espUpdateConn()
    refreshAllFloatingButtons()
end

setEspFlag("Line", true)
setEspFlag("Hologram", true)

safeCall(Tabs.Esp, "Section", { Title = "ESP Mod" })
safeCall(Tabs.Esp, "Toggle", {
    Title = "Esp Line",
    Value = EspCfg.Line,
    Callback = function(state) setEspFlag("Line", state == true) end
})
safeCall(Tabs.Esp, "Toggle", {
    Title = "Esp Box",
    Default = false,
    Callback = function(state) setEspFlag("Box", state == true) end
})
safeCall(Tabs.Esp, "Toggle", {
    Title = "Esp Name",
    Default = false,
    Callback = function(state) setEspFlag("Name", state == true) end
})
safeCall(Tabs.Esp, "Toggle", {
    Title = "Esp Health",
    Default = false,
    Callback = function(state) setEspFlag("Health", state == true) end
})
safeCall(Tabs.Esp, "Toggle", {
    Title = "Esp Distance",
    Default = false,
    Callback = function(state) setEspFlag("Distance", state == true) end
})
safeCall(Tabs.Esp, "Toggle", {
    Title = "Esp Hologram",
    Value = EspCfg.Hologram,
    Callback = function(state) setEspFlag("Hologram", state == true) end
})

-- =========================================================
-- ĐĂNG KÝ NÚT NỔI & TAB ON/OFF CHO CÁC CHỨC NĂNG CÒN LẠI
-- =========================================================
local floatDefinitions = {
    {
        id = "AutoGun",
        label = "Cầm Lên Tay All Súng",
        defaultPos = UDim2.fromOffset(134, 149),
        getState = function() return autoGunApi.get() end,
        setState = function(state) autoGunApi.set(state == true); refreshAllFloatingButtons() end
    },
    {
        id = "AutoRow",
        label = "Auto Chèo",
        defaultPos = UDim2.fromOffset(755, 120),
        getState = function() return autoRowApi.get() end,
        setState = function(state) autoRowApi.set(state == true); refreshAllFloatingButtons() end
    },
    {
        id = "SeaShellFarm",
        label = "Tele Farm SeaShell",
        oneShot = true,
        defaultPos = UDim2.fromOffset(614, 85),
        getState = function() return false end,
        setState = function(state) if state then seaShellApi.run() end end
    },
    {
        id = "AutoFruit",
        label = "Auto Ăn Quả",
        defaultPos = UDim2.fromOffset(890, 420),
        getState = function() return autoFruitApi.get() end,
        setState = function(state) autoFruitApi.set(state == true); refreshAllFloatingButtons() end
    },
    {
        id = "TreeAura",
        label = "Tree Aura",
        defaultPos = UDim2.fromOffset(614, 39),
        getState = function() return treeAuraApi.get() end,
        setState = function(state) treeAuraApi.set(state == true); refreshAllFloatingButtons() end
    },
    {
        id = "TreeHp",
        label = "Hiện HP Tree",
        defaultPos = UDim2.fromOffset(890, 370),
        getState = function() return treeHpApi.get() end,
        setState = function(state) treeHpApi.set(state == true); refreshAllFloatingButtons() end
    },
    {
        id = "NoClip",
        label = "No Clip",
        defaultPos = UDim2.fromOffset(134, 104),
        getState = function() return KhacState:Get("NoClip") end,
        setState = function(state) KhacState:Set("NoClip", state == true); refreshAllFloatingButtons() end
    },
    {
        id = "FlyAir",
        label = "Fly Air",
        defaultPos = UDim2.fromOffset(8, 154),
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
    {
        id = "TeleFarmLua",
        label = "Tele Farm Lửa",
        defaultPos = UDim2.fromOffset(8, 63),
        getState = function() return teleFarmOn end,
        setState = function(state) setTeleFarm(state == true); refreshAllFloatingButtons() end
    },
    {
        id = "TeleFarmNen",
        label = "Tele Farm Nén",
        defaultPos = UDim2.fromOffset(8, 109),
        getState = function() return teleFarmNenOn end,
        setState = function(state) setTeleFarmNen(state == true); refreshAllFloatingButtons() end
    },
    {
        id = "AutoKhoQua",
        label = "Auto Kho Quả - Thịt",
        defaultPos = UDim2.fromOffset(134, 60),
        getState = function() return khoQuaOn end,
        setState = function(state) setKhoQua(state == true); refreshAllFloatingButtons() end
    },
    {
        id = "HitboxAll",
        label = "Hitbox All Mod",
        defaultPos = UDim2.fromOffset(890, 170),
        getState = function() return ModF.HitboxAll end,
        setState = function(state) setModFlag("HitboxAll", state == true); refreshAllFloatingButtons() end
    },
    {
        id = "AllModIm",
        label = "All Mod Im",
        defaultPos = UDim2.fromOffset(890, 220),
        getState = function() return ModF.AllModIm end,
        setState = function(state) setModFlag("AllModIm", state == true); refreshAllFloatingButtons() end
    },
    {
        id = "KillAura",
        label = "Kill Aura",
        defaultPos = UDim2.fromOffset(486, 8),
        getState = function() return killAuraOn end,
        setState = function(state) setKillAura(state == true); refreshAllFloatingButtons() end
    },
    {
        id = "EspLine",
        label = "Esp Line",
        defaultPos = UDim2.fromOffset(1025, 20),
        getState = function() return EspCfg.Line end,
        setState = function(state) setEspFlag("Line", state == true) end
    },
    {
        id = "EspBox",
        label = "Esp Box",
        defaultPos = UDim2.fromOffset(1025, 70),
        getState = function() return EspCfg.Box end,
        setState = function(state) setEspFlag("Box", state == true) end
    },
    {
        id = "EspName",
        label = "Esp Name",
        defaultPos = UDim2.fromOffset(1025, 120),
        getState = function() return EspCfg.Name end,
        setState = function(state) setEspFlag("Name", state == true) end
    },
    {
        id = "EspHealth",
        label = "Esp Health",
        defaultPos = UDim2.fromOffset(1025, 170),
        getState = function() return EspCfg.Health end,
        setState = function(state) setEspFlag("Health", state == true) end
    },
    {
        id = "EspDistance",
        label = "Esp Distance",
        defaultPos = UDim2.fromOffset(1025, 220),
        getState = function() return EspCfg.Distance end,
        setState = function(state) setEspFlag("Distance", state == true) end
    },
    {
        id = "EspHologram",
        label = "Esp Hologram",
        defaultPos = UDim2.fromOffset(1025, 270),
        getState = function() return EspCfg.Hologram end,
        setState = function(state) setEspFlag("Hologram", state == true) end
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

local floatDefaultVisible = {
    SeaShellFarm = true, TreeAura = true, NoClip = true, FlyAir = true,
    TeleFarmLua = true, TeleFarmNen = true, AutoKhoQua = true, KillAura = true, AutoGun = true,
}

for _, def in ipairs(floatDefinitions) do
    registerFloatingFeature(def)
    if floatDefaultVisible[def.id] and FloatingRegistry[def.id] then
        FloatingRegistry[def.id].setFloatingVisible(true)
    end
    safeCall(Tabs.OnOff, "Toggle", {
        Title = "Nút Nổi: " .. def.label,
        Value = (FloatingRegistry[def.id] and FloatingRegistry[def.id].isFloatingVisible()) == true,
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
-- TỰ ĐỘNG TẮT TẤT CẢ CHỨC NĂNG KHI ẤN THOÁT MENU (KHÔNG BÁO KHI THU NHỎ -)
-- =========================================================
local isShuttingDownMenu = false

local function turnOffAllFeaturesOnExit()
    if isShuttingDownMenu then return end
    isShuttingDownMenu = true

    modFeatureStopAll()
    setKhoQua(false)
    treeAuraStop()
    autoFruitStop()
    autoRowStop()
    autoEquipStop()
    autoShootStop()
    for k in pairs(EspCfg) do EspCfg[k] = false end
    espUpdateConn()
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
            Window.OnDestroy:Connect(function() turnOffAllFeaturesOnExit() end)
        end
    end)

    pcall(function()
        if Window.Destroyed and type(Window.Destroyed.Connect) == "function" then
            Window.Destroyed:Connect(function() turnOffAllFeaturesOnExit() end)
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
BtnUpAlt.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
BtnUpAlt.BackgroundTransparency = 0.05
BtnUpAlt.Font = Enum.Font.GothamBold
BtnUpAlt.TextSize = 16
BtnUpAlt.TextColor3 = Color3.fromRGB(245, 247, 255)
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
BtnDownAlt.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
BtnDownAlt.BackgroundTransparency = 0.05
BtnDownAlt.Font = Enum.Font.GothamBold
BtnDownAlt.TextSize = 16
BtnDownAlt.TextColor3 = Color3.fromRGB(245, 247, 255)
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

local flyStepSpeed = 8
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
            hrp.CFrame = hrp.CFrame + Vector3.new(0, dir * 0.2, 0)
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
            hrp.CFrame = hrp.CFrame + Vector3.new(0, 0.5, 0)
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
            hrp.CFrame = hrp.CFrame - Vector3.new(0, 0.5, 0)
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
    local v = 0 -- E/Q đã xử lý trong khacFlight (FlyAir), tránh di chuyển 2 lần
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