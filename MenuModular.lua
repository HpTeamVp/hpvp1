-- Script Việt Hoá bởi Hoàng Kim Moder (Đã thêm bộ chẩn đoán lỗi & ép hiển thị GUI trên Delta VNG)

local function safeLog(msg)
    pcall(function()
        print("[HKM_DEBUG] " .. tostring(msg))
    end)
end

safeLog("Bắt đầu chạy script...")

local function fetchRawUrl(url)
    local reqFn = (type(request) == "function" and request)
        or (type(http_request) == "function" and http_request)
        or (type(syn) == "table" and type(syn.request) == "function" and syn.request)
        or (type(http) == "table" and type(http.request) == "function" and http.request)

    if type(reqFn) == "function" then
        local ok, resp = pcall(function()
            return reqFn({ Url = url, Method = "GET" })
        end)
        if ok and type(resp) == "table" and type(resp.Body) == "string" and #resp.Body > 500 then
            return resp.Body
        end
    end

    if type(game.HttpGet) == "function" then
        local ok, res = pcall(function()
            return game:HttpGet(url, true)
        end)
        if ok and type(res) == "string" and #res > 500 then
            return res
        end
        local ok2, res2 = pcall(function()
            return game:HttpGet(url)
        end)
        if ok2 and type(res2) == "string" and #res2 > 500 then
            return res2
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

    return nil
end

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
                    safeLog("Tải thành công WindUI từ: " .. url)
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
    safeLog("Không tải được WindUI từ mọi URL.")
    return nil
end

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    local elapsed = 0
    while not Players.LocalPlayer and elapsed < 10 do
        task.wait(0.2)
        elapsed += 0.2
    end
    LocalPlayer = Players.LocalPlayer
end

local PlayerGui = LocalPlayer and (LocalPlayer:FindFirstChild("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 10))
local StarterGui = game:GetService("StarterGui")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Camera = Workspace.CurrentCamera

local function getActiveCamera()
    if Camera and Camera.Parent then
        return Camera
    end
    Camera = Workspace.CurrentCamera
    return Camera
end

pcall(function()
    Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
        Camera = Workspace.CurrentCamera
    end)
end)

local function notifyMenuStatus(title, text)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = title,
            Text = text,
            Duration = 4,
        })
    end)
end

local function isGuiParentAccessible(p)
    if not p or typeof(p) ~= "Instance" then
        return false
    end
    if PlayerGui and p == PlayerGui then
        return true
    end
    local ok = pcall(function()
        local testProbe = Instance.new("Folder")
        testProbe.Name = "__HKM_Probe"
        testProbe.Parent = p
        testProbe:Destroy()
    end)
    return ok
end

local function getSafeGuiParents()
    local parents = {}
    local seen = {}
    local function addParent(p)
        if p and not seen[p] and isGuiParentAccessible(p) then
            seen[p] = true
            table.insert(parents, p)
        end
    end

    pcall(function()
        if type(gethui) == "function" then
            addParent(gethui())
        end
    end)

    if PlayerGui then
        addParent(PlayerGui)
    end

    pcall(function()
        if type(gethiddenui) == "function" then
            addParent(gethiddenui())
        end
    end)

    pcall(function()
        addParent(CoreGui)
    end)

    return parents
end

local function resolvePrimaryGuiParent()
    if PlayerGui and isGuiParentAccessible(PlayerGui) then
        return PlayerGui
    end
    local safeParents = getSafeGuiParents()
    for _, p in ipairs(safeParents) do
        if p ~= CoreGui then
            return p
        end
    end
    return safeParents[1] or PlayerGui
end

local Window = nil
local FallbackGui = nil
local FallbackMainFrame = nil
local FallbackTabButtonsFrame = nil
local FallbackContentFrame = nil
local FallbackTabPages = {}
local FallbackActiveTab = nil
local DebugStatusLabel = nil

local function setDebugText(txt)
    safeLog(txt)
    if DebugStatusLabel and DebugStatusLabel.Parent then
        pcall(function()
            DebugStatusLabel.Text = "HKM: " .. tostring(txt)
        end)
    end
end

local function mountEmergencyHud()
    local parent = resolvePrimaryGuiParent()
    if not parent then
        safeLog("CẢNH BÁO: Không tìm thấy parent hợp lệ cho GUI.")
        return
    end
    if parent:FindFirstChild("HoangKimEmergencyHud") then
        return
    end
    pcall(function()
        local hud = Instance.new("ScreenGui")
        hud.Name = "HoangKimEmergencyHud"
        hud.ResetOnSpawn = false
        hud.IgnoreGuiInset = true
        hud.DisplayOrder = 999
        hud.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        hud.Parent = parent

        local badge = Instance.new("TextLabel")
        badge.Name = "DebugBadge"
        badge.Size = UDim2.fromOffset(250, 26)
        badge.Position = UDim2.fromOffset(14, 14)
        badge.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
        badge.BackgroundTransparency = 0.15
        badge.Font = Enum.Font.GothamBold
        badge.TextSize = 11
        badge.TextColor3 = Color3.fromRGB(130, 255, 175)
        badge.TextXAlignment = Enum.TextXAlignment.Left
        badge.Text = "HKM: Đang khởi tạo..."
        badge.Active = true
        badge.Draggable = true
        badge.Parent = hud

        local bc = Instance.new("UICorner")
        bc.CornerRadius = UDim.new(0, 6)
        bc.Parent = badge

        DebugStatusLabel = badge
    end)
end

mountEmergencyHud()

local function forceShowAllMenuGuis()
    pcall(function()
        if Window and type(Window.Open) == "function" then
            Window:Open()
        end
    end)
    pcall(function()
        if Window and type(Window.Show) == "function" then
            Window:Show()
        end
    end)

    for _, guiParent in ipairs(getSafeGuiParents()) do
        pcall(function()
            for _, g in ipairs(guiParent:GetChildren()) do
                if g:IsA("ScreenGui") then
                    local lowerName = g.Name:lower()
                    if lowerName:find("windui") or lowerName:find("hoangkim") or g:FindFirstChild("Window", true) then
                        g.Enabled = true
                        g.DisplayOrder = math.max(g.DisplayOrder or 0, 500)
                        for _, desc in ipairs(g:GetDescendants()) do
                            if desc:IsA("GuiObject") then
                                if desc.Name == "Window" or desc.Name == "Main" or desc.Name == "Container" then
                                    desc.Visible = true
                                end
                            end
                        end
                    end
                end
            end
        end)
    end

    if FallbackGui and FallbackGui:IsA("ScreenGui") then
        FallbackGui.Enabled = true
        FallbackGui.DisplayOrder = math.max(FallbackGui.DisplayOrder or 0, 520)
    end
    if FallbackMainFrame and FallbackMainFrame.Parent then
        FallbackMainFrame.Visible = true
    end
end

local function ensureFallbackMenu()
    if Window and type(Window.Tab) == "function" then
        return false
    end
    if FallbackGui and FallbackGui.Parent then
        FallbackGui.Enabled = true
        if FallbackMainFrame then
            FallbackMainFrame.Visible = true
        end
        return true
    end

    local parent = resolvePrimaryGuiParent()
    if not parent then
        setDebugText("Lỗi: Không có GUI parent")
        return false
    end

    local oldFb = parent:FindFirstChild("HoangKimFallbackMenuGui")
    if oldFb then oldFb:Destroy() end

    local sg = Instance.new("ScreenGui")
    sg.Name = "HoangKimFallbackMenuGui"
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.DisplayOrder = 520
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.Parent = parent

    local frame = Instance.new("Frame")
    frame.Name = "Window"
    frame.Size = UDim2.fromOffset(480, 320)
    frame.Position = UDim2.new(0.5, -240, 0.5, -160)
    frame.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Draggable = true
    frame.Visible = true
    frame.Parent = sg

    local fc = Instance.new("UICorner")
    fc.CornerRadius = UDim.new(0, 10)
    fc.Parent = frame

    local fs = Instance.new("UIStroke")
    fs.Color = Color3.fromRGB(0, 0, 0)
    fs.Thickness = 2
    fs.Parent = frame

    local topBar = Instance.new("Frame")
    topBar.Size = UDim2.new(1, 0, 0, 36)
    topBar.BackgroundColor3 = Color3.fromRGB(30, 33, 46)
    topBar.BorderSizePixel = 0
    topBar.Parent = frame

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Size = UDim2.new(1, -80, 1, 0)
    titleLbl.Position = UDim2.fromOffset(12, 0)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Font = Enum.Font.GothamBold
    titleLbl.TextSize = 13
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    titleLbl.Text = "HOÀNG KIM MODER (MENU DỰ PHÒNG)"
    titleLbl.Parent = topBar

    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.fromOffset(30, 26)
    closeBtn.Position = UDim2.new(1, -36, 0, 5)
    closeBtn.BackgroundColor3 = Color3.fromRGB(165, 45, 55)
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.TextSize = 13
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.Text = "X"
    closeBtn.Parent = topBar

    closeBtn.MouseButton1Click:Connect(function()
        frame.Visible = false
    end)

    local leftBar = Instance.new("ScrollingFrame")
    leftBar.Size = UDim2.new(0, 122, 1, -42)
    leftBar.Position = UDim2.fromOffset(6, 40)
    leftBar.BackgroundColor3 = Color3.fromRGB(27, 30, 42)
    leftBar.ScrollBarThickness = 3
    leftBar.CanvasSize = UDim2.new(0, 0, 0, 0)
    leftBar.AutomaticCanvasSize = Enum.AutomaticSize.Y
    leftBar.Parent = frame

    local leftLayout = Instance.new("UIListLayout")
    leftLayout.Padding = UDim.new(0, 4)
    leftLayout.Parent = leftBar

    local rightArea = Instance.new("Frame")
    rightArea.Size = UDim2.new(1, -138, 1, -42)
    rightArea.Position = UDim2.fromOffset(132, 40)
    rightArea.BackgroundColor3 = Color3.fromRGB(25, 28, 39)
    rightArea.Parent = frame

    FallbackGui = sg
    FallbackMainFrame = frame
    FallbackTabButtonsFrame = leftBar
    FallbackContentFrame = rightArea

    local reopenBtn = Instance.new("TextButton")
    reopenBtn.Name = "HKM_ReopenMenuBtn"
    reopenBtn.Size = UDim2.fromOffset(112, 34)
    reopenBtn.Position = UDim2.fromOffset(16, 52)
    reopenBtn.BackgroundColor3 = Color3.fromRGB(40, 45, 64)
    reopenBtn.Font = Enum.Font.GothamBold
    reopenBtn.TextSize = 11
    reopenBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    reopenBtn.Text = "MỞ MENU HKM"
    reopenBtn.Active = true
    reopenBtn.Draggable = true
    reopenBtn.Parent = sg

    local rc = Instance.new("UICorner")
    rc.CornerRadius = UDim.new(0, 8)
    rc.Parent = reopenBtn

    reopenBtn.MouseButton1Click:Connect(function()
        frame.Visible = not frame.Visible
    end)

    setDebugText("Fallback Menu đã hiển thị")
    return true
end

local function createFallbackPage(title)
    if not ensureFallbackMenu() then return nil end
    local tabBtn = Instance.new("TextButton")
    tabBtn.Size = UDim2.new(1, -6, 0, 30)
    tabBtn.BackgroundColor3 = Color3.fromRGB(36, 40, 56)
    tabBtn.Font = Enum.Font.GothamBold
    tabBtn.TextSize = 11
    tabBtn.TextColor3 = Color3.fromRGB(235, 240, 255)
    tabBtn.Text = title
    tabBtn.Parent = FallbackTabButtonsFrame

    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.new(1, -8, 1, -8)
    page.Position = UDim2.fromOffset(4, 4)
    page.BackgroundTransparency = 1
    page.ScrollBarThickness = 4
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.Visible = false
    page.Parent = FallbackContentFrame

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 5)
    layout.Parent = page

    tabBtn.MouseButton1Click:Connect(function()
        for _, p in pairs(FallbackTabPages) do
            p.page.Visible = false
            p.btn.BackgroundColor3 = Color3.fromRGB(36, 40, 56)
        end
        page.Visible = true
        tabBtn.BackgroundColor3 = Color3.fromRGB(45, 110, 80)
        FallbackActiveTab = title
    end)

    table.insert(FallbackTabPages, { title = title, page = page, btn = tabBtn })
    if #FallbackTabPages == 1 then
        page.Visible = true
        tabBtn.BackgroundColor3 = Color3.fromRGB(45, 110, 80)
        FallbackActiveTab = title
    end

    local api = {}
    function api:Section(opts)
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -6, 0, 22)
        lbl.BackgroundColor3 = Color3.fromRGB(33, 37, 52)
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 11
        lbl.TextColor3 = Color3.fromRGB(160, 210, 255)
        lbl.Text = "  " .. tostring(opts and opts.Title or "")
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Parent = page
    end
    function api:Button(opts)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -6, 0, 28)
        btn.BackgroundColor3 = Color3.fromRGB(44, 50, 70)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.Text = tostring(opts and opts.Title or "Button")
        btn.Parent = page
        btn.MouseButton1Click:Connect(function()
            if opts and type(opts.Callback) == "function" then
                pcall(opts.Callback)
            end
        end)
    end
    function api:Toggle(opts)
        local state = (opts and opts.Default == true)
        local baseTitle = tostring(opts and opts.Title or "Toggle")
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -6, 0, 28)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        local function paint()
            btn.Text = baseTitle .. ": " .. (state and "ON" or "OFF")
            btn.BackgroundColor3 = state and Color3.fromRGB(36, 128, 76) or Color3.fromRGB(42, 46, 62)
        end
        paint()
        btn.Parent = page
        btn.MouseButton1Click:Connect(function()
            state = not state
            paint()
            if opts and type(opts.Callback) == "function" then
                pcall(opts.Callback, state)
            end
        end)
    end
    function api:Slider(opts)
        local val = (opts and opts.Value and opts.Value.Default) or 10
        local maxVal = (opts and opts.Value and opts.Value.Max) or 100
        local minVal = (opts and opts.Value and opts.Value.Min) or 0
        local step = (opts and opts.Step) or 1
        local baseTitle = tostring(opts and opts.Title or "Slider")
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -6, 0, 28)
        btn.BackgroundColor3 = Color3.fromRGB(42, 46, 62)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.Text = baseTitle .. ": " .. tostring(val) .. " (+)"
        btn.Parent = page
        btn.MouseButton1Click:Connect(function()
            val = val + step
            if val > maxVal then val = minVal end
            btn.Text = baseTitle .. ": " .. tostring(val) .. " (+)"
            if opts and type(opts.Callback) == "function" then
                pcall(opts.Callback, val)
            end
        end)
    end
    function api:Dropdown(opts)
        local values = (opts and opts.Values) or {}
        local multi = (opts and opts.Multi == true)
        local selectedSingle = (opts and opts.Value) or values[1]
        local selectedMulti = {}
        local idx = 1
        local baseTitle = tostring(opts and opts.Title or "Dropdown")
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -6, 0, 28)
        btn.BackgroundColor3 = Color3.fromRGB(48, 54, 76)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        local function labelText()
            if multi then
                local cnt = 0
                for _ in pairs(selectedMulti) do cnt += 1 end
                return baseTitle .. " (" .. tostring(cnt) .. " chọn)"
            else
                return baseTitle .. ": " .. tostring(selectedSingle or "")
            end
        end
        btn.Text = labelText()
        btn.Parent = page
        btn.MouseButton1Click:Connect(function()
            if #values == 0 then return end
            local item = values[idx]
            idx = (idx % #values) + 1
            if multi then
                if selectedMulti[item] then
                    selectedMulti[item] = nil
                else
                    selectedMulti[item] = true
                end
                local list = {}
                for k, v in pairs(selectedMulti) do
                    if v then table.insert(list, k) end
                end
                btn.Text = labelText()
                if opts and type(opts.Callback) == "function" then
                    pcall(opts.Callback, list)
                end
            else
                selectedSingle = item
                btn.Text = labelText()
                if opts and type(opts.Callback) == "function" then
                    pcall(opts.Callback, selectedSingle)
                end
            end
        end)
    end
    return api
end

local dummyTab = {}
setmetatable(dummyTab, {
    __index = function(_, k)
        return function() return dummyTab end
    end
})

local function safeCreateTab(title, icon)
    if Window and type(Window.Tab) == "function" then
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
    end
    local fbPage = createFallbackPage(title)
    return fbPage or dummyTab
end

setDebugText("Đang tải WindUI...")
local WindUI = loadWindUI()

if WindUI then
    setDebugText("Đang tạo cửa sổ WindUI...")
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
    if okWin and winRes and type(winRes.Tab) == "function" then
        Window = winRes
        setDebugText("WindUI Window sẵn sàng")
        task.defer(forceShowAllMenuGuis)
    else
        warn("[WindUI] CreateWindow err or invalid window:", tostring(winRes))
        ensureFallbackMenu()
        notifyMenuStatus("HOÀNG KIM MODER", "Đang dùng Menu Dự Phòng (Delta VNG).")
    end
else
    ensureFallbackMenu()
    notifyMenuStatus("HOÀNG KIM MODER", "Không tải được WindUI. Đang bật Menu Dự Phòng.")
end

setDebugText("Đang tạo các Tab...")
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
setDebugText("Hoàn tất tạo Tab")

task.defer(function()
    forceShowAllMenuGuis()
    task.wait(0.35)
    forceShowAllMenuGuis()
end)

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
local primaryGuiParent = resolvePrimaryGuiParent()

local existingFloatGui = primaryGuiParent and (primaryGuiParent:FindFirstChild("HoangKimFloatingButtonsGui") or (PlayerGui and PlayerGui:FindFirstChild("HoangKimFloatingButtonsGui")))
if existingFloatGui then
    existingFloatGui:Destroy()
end

local FloatingGui = Instance.new("ScreenGui")
FloatingGui.Name = "HoangKimFloatingButtonsGui"
FloatingGui.ResetOnSpawn = false
FloatingGui.IgnoreGuiInset = true
FloatingGui.DisplayOrder = 250
FloatingGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
if primaryGuiParent then
    FloatingGui.Parent = primaryGuiParent
end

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
-- HỆ THỐNG CACHE DÙNG CHUNG TOÀN MENU (TĂNG TỐC & GIẢM DELAY)
-- =========================================================
local GlobalMenuCache = {
    remotes = nil,
    remotesTime = 0,
    itemsFolder = nil,
    itemsTime = 0,
    charsFolder = nil,
    charsTime = 0,
    mapFolder = nil,
    mapTime = 0,
    hrp = nil,
    hum = nil,
    charTime = 0,
}

local function getCachedRemotes()
    local now = os.clock()
    if GlobalMenuCache.remotes and GlobalMenuCache.remotes.Parent and (now - GlobalMenuCache.remotesTime) < 1.5 then
        return GlobalMenuCache.remotes
    end
    local r = ReplicatedStorage:FindFirstChild("RemoteEvents")
    if r then
        GlobalMenuCache.remotes = r
        GlobalMenuCache.remotesTime = now
    end
    return GlobalMenuCache.remotes
end

local function getCachedItemsFolder()
    local now = os.clock()
    if GlobalMenuCache.itemsFolder and GlobalMenuCache.itemsFolder.Parent and (now - GlobalMenuCache.itemsTime) < 0.75 then
        return GlobalMenuCache.itemsFolder
    end
    local f = Workspace:FindFirstChild("Items")
    if f then
        GlobalMenuCache.itemsFolder = f
        GlobalMenuCache.itemsTime = now
    end
    return GlobalMenuCache.itemsFolder
end

local function getCachedCharactersFolder()
    local now = os.clock()
    if GlobalMenuCache.charsFolder and GlobalMenuCache.charsFolder.Parent and (now - GlobalMenuCache.charsTime) < 0.75 then
        return GlobalMenuCache.charsFolder
    end
    local f = Workspace:FindFirstChild("Characters")
    if f then
        GlobalMenuCache.charsFolder = f
        GlobalMenuCache.charsTime = now
    end
    return GlobalMenuCache.charsFolder
end

local function getCachedPlayerBody()
    local now = os.clock()
    if GlobalMenuCache.hrp and GlobalMenuCache.hrp.Parent and GlobalMenuCache.hum and GlobalMenuCache.hum.Parent and (now - GlobalMenuCache.charTime) < 0.1 then
        return LocalPlayer and LocalPlayer.Character, GlobalMenuCache.hrp, GlobalMenuCache.hum
    end
    local c = LocalPlayer and LocalPlayer.Character
    if not c then
        return nil, nil, nil
    end
    local hrp = c:FindFirstChild("HumanoidRootPart")
    local hum = c:FindFirstChildOfClass("Humanoid")
    GlobalMenuCache.hrp = hrp
    GlobalMenuCache.hum = hum
    GlobalMenuCache.charTime = now
    return c, hrp, hum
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
    local hum = char and char:FindFirstChildOfClass("Humanoid")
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
        godNotify("God Mode", "Executor không hỗ trợ hookmetamethod.")
        return false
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

        if LocalPlayer and LocalPlayer.Character then
            hookHum(LocalPlayer.Character)
        end
        if LocalPlayer then
            table.insert(godHumConns, LocalPlayer.CharacterAdded:Connect(hookHum))
        end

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

if LocalPlayer then
    LocalPlayer.CharacterAdded:Connect(function(char)
        if godActive then
            hookHum(char)
        end
    end)
end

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
    if not model or not model:IsA("Model") or (LocalPlayer and model == LocalPlayer.Character) then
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

    local charsFolder = getCachedCharactersFolder()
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
    local charsFolder = getCachedCharactersFolder()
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
            if step >= 16 then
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
                    task.wait(0.35)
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
local killAuraRemoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents") or ReplicatedStorage:WaitForChild("RemoteEvents", 10)
local KillAuraToolDamageObject = killAuraRemoteEvents and (killAuraRemoteEvents:FindFirstChild("ToolDamageObject") or killAuraRemoteEvents:WaitForChild("ToolDamageObject", 10))
local KillAuraEquipItemHandle = killAuraRemoteEvents and (killAuraRemoteEvents:FindFirstChild("EquipItemHandle") or killAuraRemoteEvents:WaitForChild("EquipItemHandle", 10))

local KILL_AURA_MIN_RADIUS = 0
local KILL_AURA_MAX_RADIUS = 150
local KILL_AURA_DEFAULT_RADIUS = 100
local KILL_AURA_LOOP_DELAY = 0.04
local KILL_AURA_EQUIP_COOLDOWN = 2.0
local KILL_AURA_NO_ID_SUFFIX = "_8982038982"

getgenv().KillAuraActive = false
getgenv().KillAuraRadius = KILL_AURA_DEFAULT_RADIUS

local killAuraRunning = false
local killAuraHitCounter = 1
local lastKillAuraEquippedTool = nil
local lastKillAuraEquipTime = 0
local cachedKillAuraTool = nil
local lastKillAuraToolScanTime = 0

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
	local now = os.clock()
	if cachedKillAuraTool and cachedKillAuraTool.Parent and (now - lastKillAuraToolScanTime) < 0.75 then
		return cachedKillAuraTool
	end
	lastKillAuraToolScanTime = now
	local containers = {
		LocalPlayer and LocalPlayer:FindFirstChild("Inventory"),
		LocalPlayer and LocalPlayer:FindFirstChild("Backpack"),
		LocalPlayer and LocalPlayer.Character,
	}
	for _, container in ipairs(containers) do
		if container then
			for _, item in ipairs(container:GetChildren()) do
				if isKillAuraCandidateTool(item) then
					cachedKillAuraTool = item
					return item
				end
			end
		end
	end
	cachedKillAuraTool = nil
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
			while getgenv().KillAuraActive do
				pcall(function()
					local folder = getCachedCharactersFolder()
					local character, hrp = getCachedPlayerBody()
					if hrp and hrp:IsA("BasePart") and KillAuraToolDamageObject and folder then
						local tool = getAnyKillAuraToolNoId()
						if tool then
							equipKillAuraTool(tool)
							local radius = normalizeKillAuraRadius(getgenv().KillAuraRadius)
							local sqRadius = radius * radius
							getgenv().KillAuraRadius = radius
							local hrpPos = hrp.Position
							for _, mob in ipairs(folder:GetChildren()) do
								if not getgenv().KillAuraActive then
									break
								end
								if mob:IsA("Model") and mob ~= character then
									local part = mob:FindFirstChild("HumanoidRootPart") or mob:FindFirstChildWhichIsA("BasePart")
									if part then
										local dx = part.Position.X - hrpPos.X
										local dy = part.Position.Y - hrpPos.Y
										local dz = part.Position.Z - hrpPos.Z
										if (dx * dx + dy * dy + dz * dz) <= sqRadius then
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
-- KILL AURA CÂY (TĂNG TỐC TỐI ĐA, CACHE THÔNG MINH, KHÔNG DELAY)
-- =========================================================
local TREE_MAX_RANGE = 150
local TREE_MAX_TARGETS = 10
local TREE_LOOP_DELAY = 0.008
local TREE_CACHE_INTERVAL = 1.6
local TREE_MIN_FORCE_RESCAN = 0.65
local TREE_MAX_INFLIGHT = 40
local TREE_ID_SUFFIX = "_8982038982"

getgenv().TreeKillAuraActive = false
local treeKillAuraRunning = false
local treeScannerRunning = false
local treeHitCounter = 1
local cachedTreeEntries = {}
local cachedTreeLookup = setmetatable({}, { __mode = "k" })
local lastTreeCacheTime = 0
local lastTreeEquippedAxe = nil
local lastTreeEquipTime = 0
local treeInFlightCalls = 0
local treeWatchConns = {}
local cachedTreeAxe = nil
local lastTreeAxeScanTime = 0
local cachedTreeDmgRemote = nil
local cachedTreeEquipRemote = nil
local lastTreeRemoteScanTime = 0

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
	local now = os.clock()
	if cachedTreeDmgRemote and cachedTreeDmgRemote.Parent and (now - lastTreeRemoteScanTime) < 1.5 then
		return cachedTreeDmgRemote, cachedTreeEquipRemote
	end
	lastTreeRemoteScanTime = now
	local remotes = getCachedRemotes()
	if not remotes then
		return nil, nil
	end
	local dmgObj = remotes:FindFirstChild("ToolDamageObject")
	local equipObj = remotes:FindFirstChild("EquipItemHandle")
	if dmgObj and dmgObj:IsA("RemoteFunction") then
		cachedTreeDmgRemote = dmgObj
		cachedTreeEquipRemote = equipObj
		return dmgObj, equipObj
	end
	cachedTreeDmgRemote = nil
	cachedTreeEquipRemote = equipObj
	return nil, equipObj
end

local function isTreeAxeName(name)
	return tostring(name or ""):lower():find("axe", 1, true) ~= nil
end

local function findTreeAxeObj()
	local now = os.clock()
	if cachedTreeAxe and cachedTreeAxe.Parent and (now - lastTreeAxeScanTime) < 0.75 then
		return cachedTreeAxe
	end
	lastTreeAxeScanTime = now
	local containers = {
		LocalPlayer and LocalPlayer:FindFirstChild("Inventory"),
		LocalPlayer and LocalPlayer:FindFirstChild("Backpack"),
		LocalPlayer and LocalPlayer.Character,
	}
	for _, container in ipairs(containers) do
		if container then
			for _, item in ipairs(container:GetChildren()) do
				if isTreeAxeName(item.Name) then
					cachedTreeAxe = item
					return item
				end
			end
		end
	end
	cachedTreeAxe = nil
	return nil
end

local function fakeEquipTreeAxe(equipRemote, axeObj)
	if not equipRemote or not axeObj then
		return
	end
	local now = os.clock()
	if axeObj == lastTreeEquippedAxe and (now - lastTreeEquipTime) < 2.5 then
		return
	end
	lastTreeEquippedAxe = axeObj
	lastTreeEquipTime = now
	task.spawn(function()
		pcall(function()
			if equipRemote:IsA("RemoteEvent") then
				equipRemote:FireServer("FireAllClients", axeObj)
			elseif equipRemote:IsA("RemoteFunction") then
				equipRemote:InvokeServer("FireAllClients", axeObj)
			end
		end)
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

local function resolveTreeAnchorPart(treeModel)
	if not treeModel or not treeModel.Parent then
		return nil
	end
	if treeModel:IsA("Model") then
		local trunk = treeModel:FindFirstChild("Trunk")
		if trunk and trunk:IsA("BasePart") then
			return trunk
		end
		if treeModel.PrimaryPart and treeModel.PrimaryPart:IsA("BasePart") then
			return treeModel.PrimaryPart
		end
		return treeModel:FindFirstChildWhichIsA("BasePart", true)
	elseif treeModel:IsA("BasePart") then
		return treeModel
	end
	return nil
end

local function addTreeEntryToCache(model)
	if not model or not model.Parent or cachedTreeLookup[model] then
		return
	end
	if not isTreeKillAuraCandidate(model) then
		return
	end
	local part = resolveTreeAnchorPart(model)
	cachedTreeLookup[model] = true
	table.insert(cachedTreeEntries, {
		model = model,
		part = part,
	})
end

local function disconnectTreeWatchers()
	for _, conn in ipairs(treeWatchConns) do
		pcall(function() conn:Disconnect() end)
	end
	table.clear(treeWatchConns)
end

local function bindTreeWatchers()
	disconnectTreeWatchers()
	local map = Workspace:FindFirstChild("Map")
	local roots = {}
	if map then
		for _, fName in ipairs({ "Foliage", "Landmarks" }) do
			local f = map:FindFirstChild(fName)
			if f then table.insert(roots, f) end
		end
		if #roots == 0 then table.insert(roots, map) end
	else
		table.insert(roots, Workspace)
	end

	for _, root in ipairs(roots) do
		table.insert(treeWatchConns, root.DescendantAdded:Connect(function(desc)
			if getgenv().TreeKillAuraActive and desc:IsA("Model") then
				addTreeEntryToCache(desc)
			end
		end))
	end
end

local function refreshTreeKillAuraCache(force)
	local now = os.clock()
	if force then
		if (now - lastTreeCacheTime) < TREE_MIN_FORCE_RESCAN and #cachedTreeEntries > 0 then
			return cachedTreeEntries
		end
	else
		if (now - lastTreeCacheTime) < TREE_CACHE_INTERVAL and #cachedTreeEntries > 0 then
			return cachedTreeEntries
		end
	end
	lastTreeCacheTime = now

	local list = {}
	local seen = setmetatable({}, { __mode = "k" })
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
			if not getgenv().TreeKillAuraActive then
				break
			end
			step += 1
			if step >= 450 then
				step = 0
				task.wait()
			end
			if not seen[desc] and isTreeKillAuraCandidate(desc) then
				seen[desc] = true
				table.insert(list, {
					model = desc,
					part = resolveTreeAnchorPart(desc),
				})
			end
		end
	end

	cachedTreeEntries = list
	cachedTreeLookup = seen
	return cachedTreeEntries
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
	local pool = cachedTreeEntries
	if #pool == 0 then
		return {}
	end
	local found = {}
	local sqMaxDist = maxDist * maxDist
	local writeIdx = 0

	for i = 1, #pool do
		local entry = pool[i]
		local model = entry and entry.model
		if model and model.Parent then
			writeIdx += 1
			if writeIdx ~= i then
				pool[writeIdx] = entry
			end
			local part = entry.part
			if not part or not part.Parent then
				part = resolveTreeAnchorPart(model)
				entry.part = part
			end
			local cf = part and part.CFrame or nil
			if not cf then
				local ok, pcf = pcall(function() return model:GetPivot() end)
				if ok then cf = pcf end
			end
			if cf then
				local pos = cf.Position
				local dx = pos.X - originPos.X
				local dy = pos.Y - originPos.Y
				local dz = pos.Z - originPos.Z
				local sqDist = dx * dx + dy * dy + dz * dz
				if sqDist <= sqMaxDist then
					found[#found + 1] = { model = model, cf = cf, sqDist = sqDist }
				end
			end
		elseif model then
			cachedTreeLookup[model] = nil
		end
	end

	for i = writeIdx + 1, #pool do
		pool[i] = nil
	end

	if #found > 1 then
		table.sort(found, function(a, b)
			return a.sqDist < b.sqDist
		end)
	end

	local limit = math.min(#found, maxCount)
	local result = table.create(limit)
	for i = 1, limit do
		result[i] = found[i]
	end
	return result
end

local function buildTreeNearHitCFrame(treeCf, hrp)
	local treePos = treeCf.Position
	local hrpPos = hrp.Position
	local dx = treePos.X - hrpPos.X
	local dz = treePos.Z - hrpPos.Z
	local flatMag = math.sqrt(dx * dx + dz * dz)
	local flatDir
	if flatMag > 0.01 then
		flatDir = Vector3.new(dx / flatMag, 0, dz / flatMag)
	else
		flatDir = hrp.CFrame.LookVector
	end
	local reach = math.min((treePos - hrpPos).Magnitude, 6)
	local hitPos = hrpPos + flatDir * reach
	return CFrame.lookAt(hitPos, treePos)
end

local function setTreeKillAura(state)
	local nextState = (state == true)
	getgenv().TreeKillAuraActive = nextState
	if type(refreshAllFloatingButtons) == "function" then
		refreshAllFloatingButtons()
	end
	if not nextState then
		disconnectTreeWatchers()
		return
	end

	bindTreeWatchers()
	task.spawn(function()
		pcall(function() refreshTreeKillAuraCache(true) end)
	end)

	if not treeKillAuraRunning then
		treeKillAuraRunning = true
		startTreeCacheWorker()
		task.spawn(function()
			while getgenv().TreeKillAuraActive do
				pcall(function()
					if treeInFlightCalls < TREE_MAX_INFLIGHT then
						local _, hrp = getCachedPlayerBody()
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
			disconnectTreeWatchers()
			treeKillAuraRunning = false
		end)
	end
end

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

task.spawn(function()
    while true do
        if getgenv().AutoPlantSaplings then
            pcall(function()
                local itemsFolder = getCachedItemsFolder()
                local remoteEvents = getCachedRemotes()
                local requestPlant = remoteEvents and remoteEvents:FindFirstChild("RequestPlantItem")
                local startDrag = remoteEvents and remoteEvents:FindFirstChild("RequestStartDraggingItem")
                if itemsFolder and requestPlant then
                    for _, item in ipairs(itemsFolder:GetChildren()) do
                        if not getgenv().AutoPlantSaplings then break end
                        if isSaplingItem(item) then
                            local part = item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart")
                            if part then
                                if not item.PrimaryPart then
                                    pcall(function() item.PrimaryPart = part end)
                                end
                                if startDrag then
                                    startDrag:FireServer(item)
                                end
                                task.wait(0.03)
                                requestPlant:InvokeServer(item, part.Position)
                            end
                        end
                    end
                end
            end)
        end
        task.wait(0.35)
    end
end)

local campfireDropPos = Vector3.new(0, 19, 0)
local woodCutterPos = Vector3.new(21.15, 19, -6.12)

local function moveItemToPos(item, position)
    local part = item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart") or item:FindFirstChild("Handle")
    if not part then return end
    if not item.PrimaryPart then pcall(function() item.PrimaryPart = part end) end
    pcall(function()
        local remoteEvents = getCachedRemotes()
        local startDrag = remoteEvents and remoteEvents:FindFirstChild("RequestStartDraggingItem")
        local stopDrag = remoteEvents and remoteEvents:FindFirstChild("StopDraggingItem")
        if startDrag then
            startDrag:FireServer(item)
        end
        task.wait(0.02)
        item:SetPrimaryPartCFrame(CFrame.new(position))
        task.wait(0.02)
        if stopDrag then
            stopDrag:FireServer(item)
        end
    end)
end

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

task.spawn(function()
    while true do
        if getgenv().AutoFuelCampfireOn then
            pcall(function()
                local itemsFolder = getCachedItemsFolder()
                if itemsFolder then
                    for itemName, enabled in pairs(getgenv().AutoFuelCampfireList) do
                        if enabled then
                            for _, item in ipairs(itemsFolder:GetChildren()) do
                                if not getgenv().AutoFuelCampfireOn then break end
                                if item.Name == itemName then
                                    moveItemToPos(item, campfireDropPos)
                                end
                            end
                        end
                    end
                end
            end)
        end
        task.wait(0.6)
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
                if item ~= "Rifle" then
                    getgenv().AutoWoodCompressList[item] = true
                end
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
                local itemsFolder = getCachedItemsFolder()
                if itemsFolder then
                    for itemName, enabled in pairs(getgenv().AutoWoodCompressList) do
                        if enabled then
                            for _, item in ipairs(itemsFolder:GetChildren()) do
                                if not getgenv().AutoWoodCompressOn then break end
                                if item.Name == itemName then
                                    moveItemToPos(item, woodCutterPos)
                                end
                            end
                        end
                    end
                end
            end)
        end
        task.wait(0.6)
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
        local rem = getCachedRemotes()
        local req = rem and rem:FindFirstChild("RequestConsumeItem")
        if req then
            req:InvokeServer(item)
        end
    end)
end

local function findNearestFoodItem()
    local _, rootPart = getCachedPlayerBody()
    local items = getCachedItemsFolder()
    if not rootPart or not items then return nil end
    local rootPos = rootPart.Position
    local maxSq = MAX_ITEM_DISTANCE * MAX_ITEM_DISTANCE
    local closestItem, closestSqDist = nil, math.huge
    for _, item in ipairs(items:GetChildren()) do
        if getgenv().autoConsumeList[item.Name] then
            local part = item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart")
            if part then
                local dx = rootPos.X - part.Position.X
                local dy = rootPos.Y - part.Position.Y
                local dz = rootPos.Z - part.Position.Z
                local sqDist = dx * dx + dy * dy + dz * dz
                if sqDist < closestSqDist and sqDist <= maxSq then
                    closestItem = item
                    closestSqDist = sqDist
                end
            end
        end
    end
    return closestItem
end

local function consumeInventoryFood()
    local inventory = LocalPlayer and LocalPlayer:FindFirstChild("Inventory")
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
        task.wait(0.12)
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

local cachedSack = nil
local lastSackScanTime = 0

local function getSack()
    local now = os.clock()
    if cachedSack and cachedSack.Parent and (now - lastSackScanTime) < 1.0 then
        return cachedSack
    end
    lastSackScanTime = now
    local inv = LocalPlayer and LocalPlayer:FindFirstChild("Inventory")
    if not inv then
        cachedSack = nil
        return nil
    end
    cachedSack = inv:FindFirstChild("Old Sack") or inv:FindFirstChild("Good Sack") or inv:FindFirstChild("Giant Sack")
    return cachedSack
end

local function storeItem(item)
    local sack = getSack()
    if not sack then return end
    pcall(function()
        local rem = getCachedRemotes()
        local req = rem and rem:FindFirstChild("RequestBagStoreItem")
        if req then
            req:InvokeServer(sack, item)
        end
    end)
end

local function findNearestItem()
    local _, rootPart = getCachedPlayerBody()
    local items = getCachedItemsFolder()
    if not rootPart or not items then return nil end
    local rootPos = rootPart.Position
    local maxSq = MAX_ITEM_DISTANCE * MAX_ITEM_DISTANCE
    local closestItem, closestSqDist = nil, math.huge
    for _, item in ipairs(items:GetChildren()) do
        if collectToggles_AutoCollect[item.Name] then
            local part = item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart")
            if part then
                local dx = rootPos.X - part.Position.X
                local dy = rootPos.Y - part.Position.Y
                local dz = rootPos.Z - part.Position.Z
                local sqDist = dx * dx + dy * dy + dz * dz
                if sqDist < closestSqDist and sqDist <= maxSq then
                    closestItem = item
                    closestSqDist = sqDist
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
            task.wait(0.12)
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
-- AUTO CỨU NGƯỜI KHÁC (CACHE ỨNG VIÊN CỨU & LẤY BĂNG GẠT NHANH)
-- =========================================================
getgenv().AutoRevivePlayersActive = false
local autoReviveRunning = false
local autoReviveSignalConn = nil
local autoReviveItemConn = nil
local autoReviveBurstToken = 0
local cachedReviveCandidates = {}
local lastReviveCandidatesScan = 0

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
        LocalPlayer and LocalPlayer:FindFirstChild("Inventory"),
        LocalPlayer and LocalPlayer:FindFirstChild("Backpack"),
        LocalPlayer and LocalPlayer.Character,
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

local function collectFullMapReviveCandidates(force)
    local now = os.clock()
    if not force and #cachedReviveCandidates > 0 and (now - lastReviveCandidatesScan) < 0.65 then
        local validCached = {}
        for _, inst in ipairs(cachedReviveCandidates) do
            if inst and inst.Parent then
                table.insert(validCached, inst)
            end
        end
        if #validCached > 0 then
            return validCached
        end
    end
    lastReviveCandidatesScan = now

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

    local itemsFolder = getCachedItemsFolder()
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

    local charsFolder = getCachedCharactersFolder()
    if charsFolder then
        for _, desc in ipairs(charsFolder:GetDescendants()) do
            if not desc:IsDescendantOf((LocalPlayer and LocalPlayer.Character) or script) then
                tryAdd(desc)
            end
        end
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
    cachedReviveCandidates = ordered
    return ordered
end

local function fastPullItem(remoteEvents, candidate)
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
    local selfBodyName = (LocalPlayer and LocalPlayer.Name or "") .. " Body"

    local function tryBody(obj)
        if obj and obj.Parent and not seen[obj] and obj.Name ~= selfBodyName and obj.Name:sub(-5) == " Body" then
            seen[obj] = true
            table.insert(found, obj)
        end
    end

    local charsFolder = getCachedCharactersFolder()
    if charsFolder then
        for _, child in ipairs(charsFolder:GetChildren()) do
            tryBody(child)
        end
        for _, desc in ipairs(charsFolder:GetDescendants()) do
            tryBody(desc)
        end
    end

    local itemsFolder = getCachedItemsFolder()
    if itemsFolder then
        for _, child in ipairs(itemsFolder:GetChildren()) do
            tryBody(child)
        end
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
        local candidates = collectFullMapReviveCandidates(false)
        local maxTry = math.min(#candidates, 5)
        for i = 1, maxTry do
            local cand = candidates[i]
            if cand and cand.Parent then
                fastPullItem(remoteEvents, cand)
            end
        end

        if maxTry > 0 then
            local deadline = os.clock() + 0.14
            while getgenv().AutoRevivePlayersActive and body.Parent and os.clock() < deadline do
                if hasReviveItemInBag() then
                    break
                end
                task.wait(0.015)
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
    local remoteEvents = getCachedRemotes()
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

    local selfBodyName = (LocalPlayer and LocalPlayer.Name or "") .. " Body"
    local charsFolder = getCachedCharactersFolder()
    local watchTarget = charsFolder or Workspace

    autoReviveSignalConn = watchTarget.DescendantAdded:Connect(function(desc)
        if getgenv().AutoRevivePlayersActive and desc and desc.Name ~= selfBodyName and desc.Name:sub(-5) == " Body" then
            autoReviveBurstToken += 1
            local tok = autoReviveBurstToken
            task.spawn(function()
                task.wait(0.01)
                runAutoReviveBurst(tok)
            end)
        end
    end)

    autoReviveItemConn = Workspace.DescendantAdded:Connect(function(desc)
        if getgenv().AutoRevivePlayersActive and desc and isReviveItemName(desc.Name) then
            lastReviveCandidatesScan = 0
            local bodies = findAllDownedBodies()
            if #bodies > 0 then
                autoReviveBurstToken += 1
                local tok = autoReviveBurstToken
                task.spawn(function()
                    task.wait(0.01)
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
                local remoteEvents = getCachedRemotes()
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
                    task.wait(0.04)
                else
                    task.wait(0.1)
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
-- TAB AUTO TRANG BỊ (CACHE KIM CƯƠNG & VẬT PHẨM TOÀN MAP KHÔNG GIỚI HẠN)
-- =========================================================
local autoEquipBusyMap = {}
getgenv().AutoTakeDiamondsActive = false
local autoTakeDiamondsRunning = false
local cachedDiamondList = {}
local lastDiamondCacheTime = 0

local function getNilDiamondInstances()
    local results = {}
    if type(getnilinstances) ~= "function" then
        return results
    end
    local ok, nilList = pcall(getnilinstances)
    if not ok or type(nilList) ~= "table" then
        return results
    end
    for _, inst in ipairs(nilList) do
        if typeof(inst) == "Instance" and inst.Name == "Diamond" then
            table.insert(results, inst)
        end
    end
    return results
end

local function collectFullMapDiamondCandidates(force)
    local now = os.clock()
    if not force and #cachedDiamondList > 0 and (now - lastDiamondCacheTime) < 0.75 then
        local aliveList = {}
        for _, d in ipairs(cachedDiamondList) do
            if typeof(d) == "Instance" and not d:IsDescendantOf((LocalPlayer and LocalPlayer.Character) or script) then
                table.insert(aliveList, d)
            end
        end
        if #aliveList > 0 then
            return aliveList
        end
    end
    lastDiamondCacheTime = now

    local candidates = {}
    local seen = {}

    local function tryAdd(obj)
        if typeof(obj) == "Instance" and not seen[obj] and tostring(obj.Name) == "Diamond" then
            if obj:IsDescendantOf((LocalPlayer and LocalPlayer.Character) or script) then
                return
            end
            seen[obj] = true
            table.insert(candidates, obj)
        end
    end

    local itemsFolder = getCachedItemsFolder()
    if itemsFolder then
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

    local tempStorage = ReplicatedStorage:FindFirstChild("TempStorage")
    if tempStorage then
        for _, desc in ipairs(tempStorage:GetDescendants()) do
            tryAdd(desc)
        end
    end

    for _, desc in ipairs(Workspace:GetDescendants()) do
        tryAdd(desc)
    end

    for _, desc in ipairs(ReplicatedStorage:GetDescendants()) do
        tryAdd(desc)
    end

    for _, nilInst in ipairs(getNilDiamondInstances()) do
        tryAdd(nilInst)
    end

    cachedDiamondList = candidates
    return candidates
end

local function fireTakeDiamondsBatch(remoteEvents, targets)
    if not remoteEvents then
        return false
    end
    local takeRemote = remoteEvents:FindFirstChild("RequestTakeDiamonds")
    if not takeRemote or not takeRemote:IsA("RemoteEvent") then
        return false
    end

    local firedAny = false
    if type(targets) == "table" and #targets > 0 then
        for _, diamondObj in ipairs(targets) do
            if typeof(diamondObj) == "Instance" then
                pcall(function()
                    takeRemote:FireServer(diamondObj)
                    firedAny = true
                end)
            end
        end
    end

    if not firedAny then
        pcall(function()
            takeRemote:FireServer()
            firedAny = true
        end)
    end

    return firedAny
end

local function pullDiamondsToBagOnce()
    if autoEquipBusyMap["Diamond"] then
        return
    end
    autoEquipBusyMap["Diamond"] = true
    task.spawn(function()
        pcall(function()
            local remoteEvents = getCachedRemotes()
            if not remoteEvents then
                return
            end
            local diamonds = collectFullMapDiamondCandidates(false)
            fireTakeDiamondsBatch(remoteEvents, diamonds)
        end)
        autoEquipBusyMap["Diamond"] = nil
    end)
end

local function setAutoTakeDiamonds(state)
    local nextState = (state == true)
    getgenv().AutoTakeDiamondsActive = nextState
    if type(refreshAllFloatingButtons) == "function" then
        refreshAllFloatingButtons()
    end

    if nextState then
        pullDiamondsToBagOnce()
        if not autoTakeDiamondsRunning then
            autoTakeDiamondsRunning = true
            task.spawn(function()
                while getgenv().AutoTakeDiamondsActive do
                    pcall(function()
                        local remoteEvents = getCachedRemotes()
                        if remoteEvents then
                            local diamonds = collectFullMapDiamondCandidates(false)
                            fireTakeDiamondsBatch(remoteEvents, diamonds)
                        end
                    end)
                    task.wait(0.18)
                end
                autoTakeDiamondsRunning = false
            end)
        end
    end
end

local function isMatchingEquipName(name, exactTarget)
    local lower = tostring(name or ""):lower()
    local targetLower = tostring(exactTarget or ""):lower()
    return lower == targetLower or lower:find(targetLower, 1, true) ~= nil
end

local function isValidEquipInstance(obj, exactTarget)
    if not obj or not obj.Parent then
        return false
    end
    if not isMatchingEquipName(obj.Name, exactTarget) then
        return false
    end
    return obj:IsA("Tool") or obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("Folder") or obj:IsA("Configuration") or obj:IsA("Accessory")
end

local function hasEquipItemInBag(exactTarget)
    local containers = {
        LocalPlayer and LocalPlayer:FindFirstChild("Inventory"),
        LocalPlayer and LocalPlayer:FindFirstChild("Backpack"),
        LocalPlayer and LocalPlayer.Character,
    }
    for _, container in ipairs(containers) do
        if container then
            for _, child in ipairs(container:GetChildren()) do
                if isMatchingEquipName(child.Name, exactTarget) then
                    return true
                end
            end
            for _, desc in ipairs(container:GetDescendants()) do
                if isMatchingEquipName(desc.Name, exactTarget) then
                    return true
                end
            end
        end
    end
    return false
end

local function scoreEquipItem(obj, exactTarget)
    local name = tostring(obj and obj.Name or "")
    local score = (name == exactTarget) and 1 or 5
    if obj and obj.Parent == ReplicatedStorage:FindFirstChild("TempStorage") then
        score -= 1
    end
    return score
end

local function collectFullMapEquipCandidates(exactTarget)
    local candidates = {}
    local seen = {}

    local function tryAdd(obj)
        if obj and obj.Parent and not seen[obj] and isValidEquipInstance(obj, exactTarget) then
            seen[obj] = true
            table.insert(candidates, {
                obj = obj,
                prio = scoreEquipItem(obj, exactTarget),
            })
        end
    end

    local tempStorage = ReplicatedStorage:FindFirstChild("TempStorage")
    if tempStorage then
        tryAdd(tempStorage:FindFirstChild(exactTarget))
        for _, desc in ipairs(tempStorage:GetDescendants()) do
            tryAdd(desc)
        end
    end

    local itemsFolder = getCachedItemsFolder()
    if itemsFolder then
        tryAdd(itemsFolder:FindFirstChild(exactTarget))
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

    local charsFolder = getCachedCharactersFolder()
    if charsFolder then
        for _, desc in ipairs(charsFolder:GetDescendants()) do
            if not desc:IsDescendantOf((LocalPlayer and LocalPlayer.Character) or script) then
                tryAdd(desc)
            end
        end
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

local function pullEquipItemToBagOnce(exactTarget)
    if autoEquipBusyMap[exactTarget] then
        return
    end
    autoEquipBusyMap[exactTarget] = true
    task.spawn(function()
        pcall(function()
            local remoteEvents = getCachedRemotes()
            if not remoteEvents then
                return
            end
            if hasEquipItemInBag(exactTarget) then
                return
            end

            local candidates = collectFullMapEquipCandidates(exactTarget)
            local maxTry = math.min(#candidates, 5)
            for i = 1, maxTry do
                local cand = candidates[i]
                if cand and cand.Parent then
                    fastPullItem(remoteEvents, cand)
                end
            end

            if maxTry > 0 then
                local deadline = os.clock() + 0.18
                while os.clock() < deadline do
                    if hasEquipItemInBag(exactTarget) then
                        break
                    end
                    task.wait(0.015)
                end
            end
        end)
        autoEquipBusyMap[exactTarget] = nil
    end)
end

safeCall(Tabs.AutoEquip, "Section", { Title = "Auto Trang Bị (Toàn Map)" })

safeCall(Tabs.AutoEquip, "Button", {
    Title = "Lấy Kim Cương Về Túi (Toàn Map)",
    Callback = function()
        pullDiamondsToBagOnce()
    end
})

safeCall(Tabs.AutoEquip, "Toggle", {
    Title = "Tự Động Lấy Kim Cương (Toàn Map)",
    Default = false,
    Callback = function(state)
        setAutoTakeDiamonds(state)
    end
})

local AUTO_EQUIP_BUTTONS = {
    { Title = "Lấy Strong Axe Về Túi", Item = "Strong Axe" },
    { Title = "Lấy Túi Khổng Lồ Về Túi", Item = "Giant Sack" },
    { Title = "Lấy Giáo Về Túi", Item = "Spear" },
    { Title = "Lấy Băng Gạt Về Túi", Item = "Bandage" },
    { Title = "Lấy MedKit Về Túi", Item = "MedKit" },
}

for _, entry in ipairs(AUTO_EQUIP_BUTTONS) do
    safeCall(Tabs.AutoEquip, "Button", {
        Title = entry.Title,
        Callback = function()
            pullEquipItemToBagOnce(entry.Item)
        end
    })
end

-- =========================================================
-- TAB DỊCH CHUYỂN
-- =========================================================
safeCall(Tabs.Teleport, "Section", { Title = "Địa Điểm Dịch Chuyển" })

safeCall(Tabs.Teleport, "Button", {
    Title = "Dịch Chuyển Về Lửa Trại",
    Callback = function()
        local _, hrp = getCachedPlayerBody()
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
        local _, hrp = getCachedPlayerBody()
        if hrp then
            hrp.CFrame = CFrame.new(pos)
        end
    end
})

safeCall(Tabs.Teleport, "Button", {
    Title = "Dịch Chuyển Đến Cây Ngẫu Nhiên",
    Callback = function()
        local _, hrp = getCachedPlayerBody()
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
            local _, hrp = getCachedPlayerBody()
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
            local _, hrp = getCachedPlayerBody()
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
local cachedSpecialChests = {}
local lastSpecialChestScanTime = 0

safeCall(Tabs.Bring, "Toggle", {
    Title = "Tự Động Mở Rương",
    Default = false,
    Callback = function(state)
        autoOpenChests = state
        refreshAllFloatingButtons()
    end
})

local SPECIAL_CHEST_NAMES = {
    "Stronghold Diamond Chest",
    "Volcanic Chest1",
}

local function refreshSpecialChestCache(itemsFolder)
    local now = os.clock()
    if #cachedSpecialChests > 0 and (now - lastSpecialChestScanTime) < 1.5 then
        local valid = {}
        for _, ch in ipairs(cachedSpecialChests) do
            if ch and ch.Parent then
                table.insert(valid, ch)
            end
        end
        if #valid > 0 then
            return valid
        end
    end
    lastSpecialChestScanTime = now

    local list = {}
    local seen = {}
    local function tryAdd(obj)
        if obj and obj.Parent and not seen[obj] then
            seen[obj] = true
            table.insert(list, obj)
        end
    end

    for _, chestName in ipairs(SPECIAL_CHEST_NAMES) do
        if itemsFolder then
            for _, child in ipairs(itemsFolder:GetChildren()) do
                if child.Name == chestName then
                    tryAdd(child)
                end
            end
        end
        for _, desc in ipairs(Workspace:GetDescendants()) do
            if desc.Name == chestName then
                tryAdd(desc)
            end
        end
    end
    cachedSpecialChests = list
    return list
end

local function openSpecialItemChests(itemsFolder)
    local remotes = getCachedRemotes()
    local reqOpenChest = remotes and remotes:FindFirstChild("RequestOpenItemChest")
    if not reqOpenChest or not reqOpenChest:IsA("RemoteEvent") then
        return
    end

    local chests = refreshSpecialChestCache(itemsFolder)
    for _, chestObj in ipairs(chests) do
        if chestObj and chestObj.Parent then
            pcall(function()
                reqOpenChest:FireServer(chestObj)
            end)
        end
    end
end

task.spawn(function()
    while true do
        if autoOpenChests then
            pcall(function()
                local itemsFolder = getCachedItemsFolder()
                openSpecialItemChests(itemsFolder)
                if itemsFolder and fireproximityprompt then
                    for _, chest in ipairs(itemsFolder:GetChildren()) do
                        if not autoOpenChests then break end
                        if chest:IsA("Model") and chest.Name:match("^Item Chest%d*$") then
                            local prompt = chest:FindFirstChildWhichIsA("ProximityPrompt", true)
                            if prompt and prompt.Enabled then
                                pcall(function()
                                    fireproximityprompt(prompt, 3)
                                end)
                            end
                        end
                    end
                end
            end)
        end
        task.wait(0.45)
    end
end)

local BRING_OPTIONS = {
    "Kéo Tất Cả Vật Phẩm", "Kéo Cây Non", "Tự Động Nướng Thịt", "Kéo Gỗ", "Kéo Trẻ Lạc", "Súng Lục (Revolver)",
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
    local items = getCachedItemsFolder()
    local _, hrp = getCachedPlayerBody()
    if not items or not hrp then return end
    for _, item in ipairs(items:GetChildren()) do
        local part = item:FindFirstChildWhichIsA("BasePart") or (item:IsA("BasePart") and item)
        if part then
            pcall(function() part.CFrame = hrp.CFrame + Vector3.new(0, 3, 0) end)
        end
    end
end

BRING_CALLBACKS["Kéo Cây Non"] = function()
    local items = getCachedItemsFolder()
    local _, hrp = getCachedPlayerBody()
    if not items or not hrp then return end
    local idx = 0
    for _, item in ipairs(items:GetChildren()) do
        if isSaplingItem(item) then
            local part = item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart") or (item:IsA("BasePart") and item)
            if part then
                idx += 1
                local offset = Vector3.new(((idx % 5) - 2) * 1.5, 2.5, (math.floor(idx / 5) % 5 - 2) * 1.5)
                pcall(function()
                    if item:IsA("Model") and item.PrimaryPart then
                        item:SetPrimaryPartCFrame(hrp.CFrame + offset)
                    else
                        part.CFrame = hrp.CFrame + offset
                    end
                end)
            end
        end
    end
end

BRING_CALLBACKS["Tự Động Nướng Thịt"] = function()
    local items = getCachedItemsFolder()
    if not items then return end
    local campfirePos = Vector3.new(1.87, 4.33, -3.67)
    for _, item in ipairs(items:GetChildren()) do
        if (item:IsA("Model") or item:IsA("BasePart")) and item.Name:lower():find("meat") then
            local part = item:FindFirstChildWhichIsA("BasePart") or item
            if part then
                pcall(function() part.CFrame = CFrame.new(campfirePos + Vector3.new(math.random(-2,2), 0.5, math.random(-2,2))) end)
            end
        end
    end
end

BRING_CALLBACKS["Kéo Gỗ"] = function()
    local items = getCachedItemsFolder()
    local _, root = getCachedPlayerBody()
    if not items or not root then return end
    for _, item in ipairs(items:GetChildren()) do
        if item.Name:lower():find("log") and item:IsA("Model") then
            local main = item:FindFirstChildWhichIsA("BasePart")
            if main then
                pcall(function() main.CFrame = root.CFrame * CFrame.new(math.random(-5,5), 0, math.random(-5,5)) end)
            end
        end
    end
end

local function bringByName(name)
    local items = getCachedItemsFolder()
    local _, hrp = getCachedPlayerBody()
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
    local _, hrp = getCachedPlayerBody()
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
            local chars = getCachedCharactersFolder()
            if chars then
                for _, model in ipairs(chars:GetChildren()) do
                    if model:IsA("Model") then
                        updateHitboxForModel(model)
                    end
                end
            end
        end)
        task.wait(0.8)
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

local function interruptibleWait(seconds)
    local deadline = os.clock() + seconds
    while autoDaysActive and os.clock() < deadline do
        task.wait(0.05)
    end
end

local function runAutoDaysLoop()
    if autoDaysRunning then return end
    autoDaysRunning = true
    task.spawn(function()
        local VirtualInputManager = nil
        pcall(function()
            VirtualInputManager = game:GetService("VirtualInputManager")
        end)
        local center = Vector3.new(0.25, 7.82, -0.65)
        local platformPosition = Vector3.new(-1.88, -40.59, 3.62)
        local maxRadius = 1500
        local radiusStep = 50
        local angleStep = 10
        local delay = 0.02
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
                local cam = getActiveCamera()
                if cam and target then
                    cam.CFrame = CFrame.new(cam.CFrame.Position, target.Position)
                end
            end)
        end

        local function circleMovement(duration)
            local _, root = getCachedPlayerBody()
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
            local _, root = getCachedPlayerBody()
            if not root then return end
            for _ = 1, times do
                if not autoDaysActive then return end
                local items = {}
                local itemsFolder = getCachedItemsFolder()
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
                        local deltaPos = part.Position - root.Position
                        local direction = deltaPos.Magnitude > 0.01 and deltaPos.Unit or Vector3.zAxis
                        local offsetPos = part.Position - direction * 2
                        pcall(function() root.CFrame = CFrame.new(offsetPos + Vector3.new(0, 2, 0)) end)
                        lookAt(part)
                        pcall(function()
                            if VirtualInputManager then
                                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                                task.wait(0.05)
                                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
                            end
                        end)
                        break
                    end
                end
                task.wait(0.1)
            end
        end

        ensurePlatform()
        circleMovement(80)
        if autoDaysActive then
            local _, root = getCachedPlayerBody()
            if root then pcall(function() root.CFrame = CFrame.new(platformPosition) end) end
            interruptibleWait(60)
            while autoDaysActive do
                collectCarrots(carrotIterations)
                if not autoDaysActive then break end
                _, root = getCachedPlayerBody()
                if root then pcall(function() root.CFrame = CFrame.new(platformPosition) end) end
                interruptibleWait(60)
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
        local _, hrp = getCachedPlayerBody()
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
                local folder = getCachedItemsFolder()
                local remotes = getCachedRemotes()
                local startDrag = remotes and remotes:FindFirstChild("RequestStartDraggingItem")
                local stopDrag = remotes and remotes:FindFirstChild("StopDraggingItem")
                if folder then
                    for _, itemName in ipairs(autoCookItems) do
                        for _, item in ipairs(folder:GetChildren()) do
                            if not getgenv().AutoDaysAutoCookEnabled then break end
                            if item.Name == itemName then
                                local part = item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart") or item:FindFirstChild("Handle")
                                if part then
                                    if not item.PrimaryPart then
                                        pcall(function() item.PrimaryPart = part end)
                                    end
                                    if startDrag then
                                        startDrag:FireServer(item)
                                    end
                                    task.wait(0.02)
                                    item:SetPrimaryPartCFrame(CFrame.new(campfireDropPos))
                                    task.wait(0.02)
                                    if stopDrag then
                                        stopDrag:FireServer(item)
                                    end
                                end
                            end
                        end
                    end
                end
            end)
        end
        task.wait(0.75)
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
	return getCachedPlayerBody()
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
				local c = LocalPlayer and LocalPlayer.Character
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
	local fl = { LocalPlayer and LocalPlayer.Character }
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
			local c = getActiveCamera()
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
			physicsSteppingMethod = nil,
			maxParticles = nil,
		}

		local function recordProp(obj, prop, oldVal)
			log[#log + 1] = { obj, prop, oldVal }
		end

		local function applyGraphicsReductionConfig()
			pcall(function()
				if type(settings) == "function" then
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
				end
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
			if type(settings) == "function" then
				q = settings().Rendering.QualityLevel
				settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
			end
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
						while alive and scanIndex <= #scanQueue and stepCount < 400 do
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
					if type(settings) == "function" then
						settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
					end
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
			if q then pcall(function() if type(settings) == "function" then settings().Rendering.QualityLevel = q end end) end
			pcall(function()
				if type(settings) == "function" then
					local r = settings().Rendering
					if snap.meshPartDetailLevel ~= nil then r.MeshPartDetailLevel = snap.meshPartDetailLevel end
					if snap.maxParticles ~= nil then r.MaxParticles = snap.maxParticles end
				end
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
			if acc < 0.2 then return end
			acc = 0
			local near, mobs = {}, {}
			local _, hrp = khacMe()
			local charsFolder = getCachedCharactersFolder()
			if hrp and charsFolder then
				for _, model in ipairs(charsFolder:GetChildren()) do
					if model:IsA("Model") and (not LocalPlayer or model ~= LocalPlayer.Character) then
						local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
						if root and root:IsA("BasePart") then
							local dist = (root.Position - hrp.Position).Magnitude
							if dist <= KhacState.Cfg.BarrierSize + 15 then
								local entry = { model = model, dist = dist }
								near[model] = true
								mobs[#mobs + 1] = entry
								if not touchSnap[model] then
									local sn = {}
									for _, part in ipairs(model:GetDescendants()) do
										if part:IsA("BasePart") then
											sn[part] = part.CanTouch
											part.CanTouch = false
										end
									end
									touchSnap[model] = sn
								end
							end
						end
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
	if LocalPlayer then
		root:Add(LocalPlayer.CharacterAdded:Connect(function(char)
			GlobalMenuCache.hrp = nil
			GlobalMenuCache.hum = nil
			GlobalMenuCache.charTime = 0
			KhacNoClip.snap = {}
			KhacState.Snap.fly_ps_FlyAir = nil
			KhacState.Snap.fly_ps_FlyDron = nil
			KhacState.Snap.fly_ps_FlyDown = nil
			char:WaitForChild("HumanoidRootPart", 10)
			char:WaitForChild("Humanoid", 10)
			task.wait(0.2)
			for _, f in ipairs(khacCharFlags) do
				if KhacState:Get(f) then
					KhacState:Set(f, false)
					KhacState:Set(f, true)
				end
			end
		end))
	end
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
        defaultPos = UDim2.fromOffset(485, 420),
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
    {
        id = "AutoTakeDiamonds",
        label = "Lấy Kim Cương",
        defaultPos = UDim2.fromOffset(485, 470),
        getState = function() return getgenv().AutoTakeDiamondsActive == true end,
        setState = function(state) setAutoTakeDiamonds(state == true) end
    },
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
    {
        id = "AutoOpenChest",
        label = "Mở Rương",
        defaultPos = UDim2.fromOffset(485, 220),
        getState = function() return autoOpenChests end,
        setState = function(state)
            autoOpenChests = (state == true)
            refreshAllFloatingButtons()
        end
    },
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

refreshAllFloatingButtons()
task.defer(forceShowAllMenuGuis)
setDebugText("Sẵn sàng - Menu đã tải")

-- =========================================================
-- TỰ ĐỘNG TẮT TẤT CẢ CHỨC NĂNG KHI ẤN THOÁT MENU (KHÔNG BÁO KHI THU NHỎ -)
-- =========================================================
local isShuttingDownMenu = false

local function turnOffAllFeaturesOnExit()
    if isShuttingDownMenu then return end
    isShuttingDownMenu = true

    setAllModImState(false)
    setNpcGodMode(false, false)
    setAutoTakeDiamonds(false)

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
    disconnectTreeWatchers()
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
    if FallbackGui then
        pcall(function() FallbackGui:Destroy() end)
    end
    if DebugStatusLabel and DebugStatusLabel.Parent then
        pcall(function() DebugStatusLabel.Parent:Destroy() end)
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
local existingAltGui = primaryGuiParent and (primaryGuiParent:FindFirstChild("HoangKimFlyAirButtonsGui") or (PlayerGui and PlayerGui:FindFirstChild("HoangKimFlyAirButtonsGui")))
if existingAltGui then
    existingAltGui:Destroy()
end

local FlyAirButtonsGui = Instance.new("ScreenGui")
FlyAirButtonsGui.Name = "HoangKimFlyAirButtonsGui"
FlyAirButtonsGui.ResetOnSpawn = false
FlyAirButtonsGui.IgnoreGuiInset = true
FlyAirButtonsGui.DisplayOrder = 300
FlyAirButtonsGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
if primaryGuiParent then
    FlyAirButtonsGui.Parent = primaryGuiParent
end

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