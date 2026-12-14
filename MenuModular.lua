-- Script Việt Hoá bởi Hoàng Kim Moder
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
    return nil
end

-- Đã loại bỏ hoàn toàn lời gọi biên dịch chuỗi động (không biên dịch/thực thi code động)
local function createNativeFallbackWindUI()
    local FallbackUI = {}

    function FallbackUI:CreateWindow(winOpts)
        local parentGui = PlayerGui
        pcall(function()
            if type(gethui) == "function" then
                local h = gethui()
                if typeof(h) == "Instance" then
                    parentGui = h
                end
            end
        end)

        local oldGui = parentGui:FindFirstChild("HoangKimNativeMenuGui")
        if oldGui then
            pcall(function() oldGui:Destroy() end)
        end

        local sg = Instance.new("ScreenGui")
        sg.Name = "HoangKimNativeMenuGui"
        sg.ResetOnSpawn = false
        sg.IgnoreGuiInset = true
        sg.DisplayOrder = 500
        sg.Parent = parentGui

        local mainFrame = Instance.new("Frame")
        mainFrame.Name = "Window"
        mainFrame.Size = UDim2.fromOffset(520, 340)
        mainFrame.Position = UDim2.fromOffset(110, 60)
        mainFrame.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
        mainFrame.BorderSizePixel = 0
        mainFrame.Active = true
        mainFrame.Parent = sg

        local mainCorner = Instance.new("UICorner")
        mainCorner.CornerRadius = UDim.new(0, 10)
        mainCorner.Parent = mainFrame

        local mainStroke = Instance.new("UIStroke")
        mainStroke.Thickness = 1.6
        mainStroke.Color = Color3.fromRGB(0, 0, 0)
        mainStroke.Parent = mainFrame

        local topBar = Instance.new("Frame")
        topBar.Size = UDim2.new(1, 0, 0, 36)
        topBar.BackgroundColor3 = Color3.fromRGB(16, 18, 26)
        topBar.BorderSizePixel = 0
        topBar.Parent = mainFrame

        local topCorner = Instance.new("UICorner")
        topCorner.CornerRadius = UDim.new(0, 10)
        topCorner.Parent = topBar

        local titleLbl = Instance.new("TextLabel")
        titleLbl.Size = UDim2.new(1, -110, 1, 0)
        titleLbl.Position = UDim2.fromOffset(12, 0)
        titleLbl.BackgroundTransparency = 1
        titleLbl.Font = Enum.Font.GothamBold
        titleLbl.TextSize = 13
        titleLbl.TextXAlignment = Enum.TextXAlignment.Left
        titleLbl.TextColor3 = Color3.fromRGB(245, 247, 255)
        titleLbl.Text = tostring((winOpts and winOpts.Title) or "HOÀNG KIM MODER")
        titleLbl.Parent = topBar

        local minBtn = Instance.new("TextButton")
        minBtn.Size = UDim2.fromOffset(32, 24)
        minBtn.Position = UDim2.new(1, -74, 0, 6)
        minBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 68)
        minBtn.Font = Enum.Font.GothamBold
        minBtn.TextSize = 14
        minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        minBtn.Text = "-"
        minBtn.Parent = topBar

        local closeBtn = Instance.new("TextButton")
        closeBtn.Size = UDim2.fromOffset(32, 24)
        closeBtn.Position = UDim2.new(1, -38, 0, 6)
        closeBtn.BackgroundColor3 = Color3.fromRGB(150, 42, 42)
        closeBtn.Font = Enum.Font.GothamBold
        closeBtn.TextSize = 13
        closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        closeBtn.Text = "X"
        closeBtn.Parent = topBar

        -- Kéo thả cửa sổ menu trên điện thoại / chuột
        do
            local dragging = false
            local dragInput = nil
            local dragStart = Vector2.zero
            local startPos = mainFrame.Position

            topBar.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    dragging = true
                    dragInput = input
                    dragStart = input.Position
                    startPos = mainFrame.Position
                end
            end)

            topBar.InputChanged:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                    if dragging and dragInput == nil then
                        dragInput = input
                    end
                end
            end)

            UIS.InputChanged:Connect(function(input)
                if dragging and input == dragInput then
                    local delta = input.Position - dragStart
                    mainFrame.Position = UDim2.new(
                        startPos.X.Scale,
                        startPos.X.Offset + delta.X,
                        startPos.Y.Scale,
                        startPos.Y.Offset + delta.Y
                    )
                end
            end)

            UIS.InputEnded:Connect(function(input)
                if input == dragInput then
                    dragging = false
                    dragInput = nil
                end
            end)
        end

        local reopenBtn = Instance.new("TextButton")
        reopenBtn.Name = "ReopenMenuBtn"
        reopenBtn.Size = UDim2.fromOffset(120, 34)
        reopenBtn.Position = UDim2.fromOffset(16, 120)
        reopenBtn.BackgroundColor3 = Color3.fromRGB(28, 32, 46)
        reopenBtn.Font = Enum.Font.GothamBold
        reopenBtn.TextSize = 11
        reopenBtn.TextColor3 = Color3.fromRGB(245, 247, 255)
        reopenBtn.Text = "Mở Menu HKM"
        reopenBtn.Visible = false
        reopenBtn.Active = true
        reopenBtn.Parent = sg

        local reopenCorner = Instance.new("UICorner")
        reopenCorner.CornerRadius = UDim.new(0, 8)
        reopenCorner.Parent = reopenBtn

        local reopenStroke = Instance.new("UIStroke")
        reopenStroke.Thickness = 1.5
        reopenStroke.Color = Color3.fromRGB(0, 0, 0)
        reopenStroke.Parent = reopenBtn

        minBtn.MouseButton1Click:Connect(function()
            mainFrame.Visible = false
            reopenBtn.Visible = true
        end)

        reopenBtn.MouseButton1Click:Connect(function()
            mainFrame.Visible = true
            reopenBtn.Visible = false
        end)

        local sidebar = Instance.new("ScrollingFrame")
        sidebar.Size = UDim2.new(0, 128, 1, -44)
        sidebar.Position = UDim2.fromOffset(8, 40)
        sidebar.BackgroundColor3 = Color3.fromRGB(18, 20, 30)
        sidebar.BorderSizePixel = 0
        sidebar.ScrollBarThickness = 3
        sidebar.CanvasSize = UDim2.new(0, 0, 0, 0)
        sidebar.AutomaticCanvasSize = Enum.AutomaticSize.Y
        sidebar.Parent = mainFrame

        local sideList = Instance.new("UIListLayout")
        sideList.Padding = UDim.new(0, 4)
        sideList.Parent = sidebar

        local contentArea = Instance.new("Frame")
        contentArea.Size = UDim2.new(1, -148, 1, -44)
        contentArea.Position = UDim2.fromOffset(142, 40)
        contentArea.BackgroundTransparency = 1
        contentArea.Parent = mainFrame

        local winObj = {
            _tabs = {},
            _activePage = nil,
            _activeTabBtn = nil,
        }

        local destroyCallbacks = {}
        function winObj:Destroy()
            for _, cb in ipairs(destroyCallbacks) do
                pcall(cb)
            end
            pcall(function() sg:Destroy() end)
        end

        closeBtn.MouseButton1Click:Connect(function()
            winObj:Destroy()
        end)

        function winObj:Tab(tabOpts)
            local tabTitle = tostring((tabOpts and tabOpts.Title) or "Tab")

            local tabBtn = Instance.new("TextButton")
            tabBtn.Size = UDim2.new(1, -6, 0, 30)
            tabBtn.BackgroundColor3 = Color3.fromRGB(30, 34, 48)
            tabBtn.Font = Enum.Font.GothamBold
            tabBtn.TextSize = 11
            tabBtn.TextColor3 = Color3.fromRGB(220, 226, 242)
            tabBtn.Text = tabTitle
            tabBtn.Parent = sidebar

            local tabCorner = Instance.new("UICorner")
            tabCorner.CornerRadius = UDim.new(0, 6)
            tabCorner.Parent = tabBtn

            local page = Instance.new("ScrollingFrame")
            page.Size = UDim2.new(1, 0, 1, 0)
            page.BackgroundColor3 = Color3.fromRGB(26, 29, 41)
            page.BorderSizePixel = 0
            page.ScrollBarThickness = 4
            page.CanvasSize = UDim2.new(0, 0, 0, 0)
            page.AutomaticCanvasSize = Enum.AutomaticSize.Y
            page.Visible = false
            page.Parent = contentArea

            local pageList = Instance.new("UIListLayout")
            pageList.Padding = UDim.new(0, 6)
            pageList.Parent = page

            local pagePad = Instance.new("UIPadding")
            pagePad.PaddingTop = UDim.new(0, 6)
            pagePad.PaddingBottom = UDim.new(0, 8)
            pagePad.PaddingLeft = UDim.new(0, 6)
            pagePad.PaddingRight = UDim.new(0, 8)
            pagePad.Parent = page

            local function selectTab()
                if winObj._activePage then
                    winObj._activePage.Visible = false
                end
                if winObj._activeTabBtn then
                    winObj._activeTabBtn.BackgroundColor3 = Color3.fromRGB(30, 34, 48)
                end
                page.Visible = true
                tabBtn.BackgroundColor3 = Color3.fromRGB(48, 92, 168)
                winObj._activePage = page
                winObj._activeTabBtn = tabBtn
            end

            tabBtn.MouseButton1Click:Connect(selectTab)
            if not winObj._activePage then
                selectTab()
            end

            local tabApi = {}

            function tabApi:Section(secOpts)
                local lbl = Instance.new("TextLabel")
                lbl.Size = UDim2.new(1, -6, 0, 22)
                lbl.BackgroundColor3 = Color3.fromRGB(34, 38, 54)
                lbl.Font = Enum.Font.GothamBold
                lbl.TextSize = 11
                lbl.TextColor3 = Color3.fromRGB(160, 200, 255)
                lbl.Text = "  " .. tostring((secOpts and secOpts.Title) or "Section")
                lbl.TextXAlignment = Enum.TextXAlignment.Left
                lbl.Parent = page
                local c = Instance.new("UICorner")
                c.CornerRadius = UDim.new(0, 5)
                c.Parent = lbl
                return lbl
            end

            function tabApi:Button(btnOpts)
                local b = Instance.new("TextButton")
                b.Size = UDim2.new(1, -6, 0, 30)
                b.BackgroundColor3 = Color3.fromRGB(42, 48, 68)
                b.Font = Enum.Font.GothamBold
                b.TextSize = 11
                b.TextColor3 = Color3.fromRGB(245, 247, 255)
                b.Text = tostring((btnOpts and btnOpts.Title) or "Button")
                b.Parent = page
                local c = Instance.new("UICorner")
                c.CornerRadius = UDim.new(0, 6)
                c.Parent = b
                b.MouseButton1Click:Connect(function()
                    if btnOpts and type(btnOpts.Callback) == "function" then
                        pcall(btnOpts.Callback)
                    end
                end)
                return b
            end

            function tabApi:Toggle(togOpts)
                local state = (togOpts and togOpts.Default == true) or false
                local titleText = tostring((togOpts and togOpts.Title) or "Toggle")

                local b = Instance.new("TextButton")
                b.Size = UDim2.new(1, -6, 0, 30)
                b.Font = Enum.Font.GothamBold
                b.TextSize = 11
                b.TextColor3 = Color3.fromRGB(245, 247, 255)
                b.Parent = page
                local c = Instance.new("UICorner")
                c.CornerRadius = UDim.new(0, 6)
                c.Parent = b

                local function paint()
                    b.BackgroundColor3 = state and Color3.fromRGB(34, 132, 78) or Color3.fromRGB(40, 44, 60)
                    b.Text = titleText .. " : " .. (state and "ON" or "OFF")
                end
                paint()

                b.MouseButton1Click:Connect(function()
                    state = not state
                    paint()
                    if togOpts and type(togOpts.Callback) == "function" then
                        pcall(togOpts.Callback, state)
                    end
                end)
                return b
            end

            function tabApi:Slider(slOpts)
                local vCfg = (slOpts and slOpts.Value) or {}
                local minV = tonumber(vCfg.Min) or 0
                local maxV = tonumber(vCfg.Max) or 100
                local curV = tonumber(vCfg.Default) or minV
                local stepV = tonumber(slOpts and slOpts.Step) or 1
                local titleText = tostring((slOpts and slOpts.Title) or "Slider")

                local holder = Instance.new("Frame")
                holder.Size = UDim2.new(1, -6, 0, 44)
                holder.BackgroundColor3 = Color3.fromRGB(35, 39, 54)
                holder.Parent = page
                local c = Instance.new("UICorner")
                c.CornerRadius = UDim.new(0, 6)
                c.Parent = holder

                local lbl = Instance.new("TextLabel")
                lbl.Size = UDim2.new(1, -12, 0, 18)
                lbl.Position = UDim2.fromOffset(6, 2)
                lbl.BackgroundTransparency = 1
                lbl.Font = Enum.Font.GothamBold
                lbl.TextSize = 10
                lbl.TextXAlignment = Enum.TextXAlignment.Left
                lbl.TextColor3 = Color3.fromRGB(235, 240, 255)
                holder.Parent = page
                lbl.Parent = holder

                local bar = Instance.new("TextButton")
                bar.Size = UDim2.new(1, -12, 0, 16)
                bar.Position = UDim2.fromOffset(6, 22)
                bar.BackgroundColor3 = Color3.fromRGB(20, 22, 32)
                bar.Text = ""
                bar.Parent = holder

                local fill = Instance.new("Frame")
                fill.Size = UDim2.new(0, 0, 1, 0)
                fill.BackgroundColor3 = Color3.fromRGB(66, 135, 245)
                fill.BorderSizePixel = 0
                fill.Parent = bar

                local function setVal(rawVal)
                    local snapped = math.clamp(rawVal, minV, maxV)
                    if stepV > 0 then
                        snapped = math.floor((snapped - minV) / stepV + 0.5) * stepV + minV
                        snapped = math.clamp(snapped, minV, maxV)
                    end
                    curV = snapped
                    local ratio = (maxV > minV) and ((curV - minV) / (maxV - minV)) or 0
                    fill.Size = UDim2.new(math.clamp(ratio, 0, 1), 0, 1, 0)
                    lbl.Text = titleText .. ": " .. tostring(curV)
                    if slOpts and type(slOpts.Callback) == "function" then
                        pcall(slOpts.Callback, curV)
                    end
                end
                setVal(curV)

                bar.MouseButton1Click:Connect(function()
                    local nextVal = curV + stepV
                    if nextVal > maxV then
                        nextVal = minV
                    end
                    setVal(nextVal)
                end)

                return holder
            end

            function tabApi:Dropdown(ddOpts)
                local values = (ddOpts and ddOpts.Values) or {}
                local isMulti = (ddOpts and ddOpts.Multi == true) or false
                local titleText = tostring((ddOpts and ddOpts.Title) or "Dropdown")
                local selectedList = {}
                local selectedSingle = (ddOpts and ddOpts.Value) or values[1]

                if type(ddOpts and ddOpts.Value) == "table" then
                    for _, v in ipairs(ddOpts.Value) do
                        table.insert(selectedList, v)
                    end
                end

                local b = Instance.new("TextButton")
                b.Size = UDim2.new(1, -6, 0, 30)
                b.BackgroundColor3 = Color3.fromRGB(40, 44, 62)
                b.Font = Enum.Font.GothamBold
                b.TextSize = 10
                b.TextColor3 = Color3.fromRGB(235, 240, 255)
                b.TextTruncate = Enum.TextTruncate.AtEnd
                b.Parent = page
                local c = Instance.new("UICorner")
                c.CornerRadius = UDim.new(0, 6)
                c.Parent = b

                local function syncText()
                    if isMulti then
                        b.Text = titleText .. " (" .. tostring(#selectedList) .. " đã chọn)"
                    else
                        b.Text = titleText .. ": " .. tostring(selectedSingle or "None")
                    end
                end
                syncText()

                local idx = 0
                b.MouseButton1Click:Connect(function()
                    if #values == 0 then return end
                    if isMulti then
                        idx = (idx % #values) + 1
                        local item = values[idx]
                        local pos = table.find(selectedList, item)
                        if pos then
                            table.remove(selectedList, pos)
                        else
                            table.insert(selectedList, item)
                        end
                        syncText()
                        if ddOpts and type(ddOpts.Callback) == "function" then
                            pcall(ddOpts.Callback, selectedList)
                        end
                    else
                        idx = (idx % #values) + 1
                        selectedSingle = values[idx]
                        syncText()
                        if ddOpts and type(ddOpts.Callback) == "function" then
                            pcall(ddOpts.Callback, selectedSingle)
                        end
                    end
                end)

                return b
            end

            return tabApi
        end

        return winObj
    end

    return FallbackUI
end

local function loadWindUI()
    return createNativeFallbackWindUI()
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
-- MODULE: NPC GOD MODE (CHẶN TAKEDAMAGE + NPCATTACK + PROJECTILE)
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
                BLOCKED_NPC_REMOTES.CheckLightningDamage = true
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
        setTreeKillAura(not getgenv().TreeKillAuraActive)
        notifyMenuStatus("HOÀNG KIM MODER", "Kill Aura Cây: " .. (getgenv().TreeKillAuraActive and "ĐANG BẬT" or "ĐÃ TẮT"))
    end,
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

local CAMPFIRE_FUEL_ITEMS = {"Log", "Coal", "Fuel Canister", "Oil Barrel", "Biofuel", "Crossbow Cultist", "Cultist", "Reindeer Poop"}
getgenv().AutoFuelCampfireList = {}
getgenv().AutoFuelCampfireOn = false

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

local itemsToCompress = {
    "Bolt", "Sheet Metal", "UFO Junk", "UFO Component", "Broken Fan",
    "Log", "Broken Radio", "Broken Microwave", "Tyre", "Metal Chair",
    "Old Car Engine", "Washing Machine", "Cultist Experiment", "Cultist Prototype", "UFO Scrap"
}

getgenv().AutoWoodCompressList = {}
getgenv().AutoWoodCompressOn = false
local woodCutterPos = Vector3.new(21.15, 19, -6.12)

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
    Other = {"Bandage", "Revolver Ammo", "Lost Child", "Item Chest", "Jungle Chest1", "Rifle Ammo", "Rifle"}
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
-- AUTO CỨU NGƯỜI KHÁC (QUÉT & LẤY BĂNG GẠT TOÀN MAP KHÔNG GIỚI HẠN - TỐI ƯU CHỐNG LAG & GIẢM DELAY KÍCH HOẠT)
-- =========================================================
getgenv().AutoRevivePlayersActive = false
local autoReviveRunning = false
local autoReviveSignalConn = nil
local autoReviveItemConn = nil
local autoReviveBurstToken = 0

local REVIVE_PRIORITY_NAMES = { "Bandage", "MedKit" }
local REVIVE_CACHE_TTL = 1.65
local cachedReviveCandidates = {}
local lastReviveCacheTime = 0
local reviveCacheDirty = true
local reviveBurstScheduled = false

local function invalidateReviveCache()
    reviveCacheDirty = true
    lastReviveCacheTime = 0
end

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

local function scanRootForReviveCandidates(root, candidates, seen, charInst)
    if not root then return end
    for _, desc in ipairs(root:GetDescendants()) do
        if charInst and desc:IsDescendantOf(charInst) then
            continue
        end
        if desc and desc.Parent and not seen[desc] and isValidReviveItemInstance(desc) then
            seen[desc] = true
            table.insert(candidates, {
                obj = desc,
                prio = scoreReviveItem(desc),
            })
        end
    end
end

local function collectFullMapReviveCandidates(forceRefresh)
    local now = os.clock()
    if not forceRefresh and not reviveCacheDirty and #cachedReviveCandidates > 0 and (now - lastReviveCacheTime) < REVIVE_CACHE_TTL then
        local liveCached = {}
        for _, obj in ipairs(cachedReviveCandidates) do
            if obj and obj.Parent then
                table.insert(liveCached, obj)
            else
                reviveCacheDirty = true
            end
        end
        if not reviveCacheDirty and #liveCached > 0 then
            return liveCached
        end
    end

    local candidates = {}
    local seen = {}
    local charInst = LocalPlayer.Character

    local function tryAdd(obj)
        if obj and obj.Parent and not seen[obj] and isValidReviveItemInstance(obj) then
            if charInst and obj:IsDescendantOf(charInst) then
                return
            end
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
        scanRootForReviveCandidates(tempStorage, candidates, seen, charInst)
    end

    local itemsFolder = Workspace:FindFirstChild("Items")
    if itemsFolder then
        for _, exactName in ipairs(REVIVE_PRIORITY_NAMES) do
            tryAdd(itemsFolder:FindFirstChild(exactName))
        end
        scanRootForReviveCandidates(itemsFolder, candidates, seen, charInst)
    end

    local mapFolder = Workspace:FindFirstChild("Map")
    if mapFolder then
        scanRootForReviveCandidates(mapFolder, candidates, seen, charInst)
    end

    local charsFolder = Workspace:FindFirstChild("Characters")
    if charsFolder then
        scanRootForReviveCandidates(charsFolder, candidates, seen, charInst)
    end

    -- Quét nốt các nhánh còn lại trong Workspace (ngoài Items, Map, Characters) mà không quét lặp lại các nhánh đã quét
    for _, child in ipairs(Workspace:GetChildren()) do
        if child ~= itemsFolder and child ~= mapFolder and child ~= charsFolder and child ~= charInst then
            tryAdd(child)
            scanRootForReviveCandidates(child, candidates, seen, charInst)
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
    lastReviveCacheTime = os.clock()
    reviveCacheDirty = false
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

local function isDownedBodyName(name, selfBodyName)
    local s = tostring(name or "")
    return s ~= selfBodyName and s:sub(-5) == " Body"
end

local function findAllDownedBodies()
    local found = {}
    local seen = {}
    local selfBodyName = LocalPlayer.Name .. " Body"

    local function tryBody(obj)
        if obj and obj.Parent and not seen[obj] and isDownedBodyName(obj.Name, selfBodyName) then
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

    local itemsFolder = Workspace:FindFirstChild("Items")
    local mapFolder = Workspace:FindFirstChild("Map")
    for _, child in ipairs(Workspace:GetChildren()) do
        if child ~= charsFolder and child ~= itemsFolder and child ~= mapFolder then
            tryBody(child)
            for _, desc in ipairs(child:GetDescendants()) do
                tryBody(desc)
            end
        end
    end
    if itemsFolder then
        for _, child in ipairs(itemsFolder:GetChildren()) do
            tryBody(child)
        end
    end
    if mapFolder then
        for _, desc in ipairs(mapFolder:GetDescendants()) do
            tryBody(desc)
        end
    end

    return found
end

local function reviveSingleBodyFast(body, remoteEvents, requestRevive)
    if not body or not body.Parent or not remoteEvents or not requestRevive then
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
    local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
    local requestRevive = remoteEvents and remoteEvents:FindFirstChild("RequestRevivePlayer")
    if not remoteEvents or not requestRevive or not requestRevive:IsA("RemoteEvent") then
        return
    end
    local bodies = findAllDownedBodies()
    for _, body in ipairs(bodies) do
        if not getgenv().AutoRevivePlayersActive or token ~= autoReviveBurstToken then
            break
        end
        if body and body.Parent then
            reviveSingleBodyFast(body, remoteEvents, requestRevive)
        end
    end
end

local function scheduleReviveBurstImmediate()
    if not getgenv().AutoRevivePlayersActive or reviveBurstScheduled then
        return
    end
    reviveBurstScheduled = true
    autoReviveBurstToken += 1
    local tok = autoReviveBurstToken
    task.defer(function()
        reviveBurstScheduled = false
        if getgenv().AutoRevivePlayersActive and tok == autoReviveBurstToken then
            runAutoReviveBurst(tok)
        end
    end)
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
        if getgenv().AutoRevivePlayersActive and desc and isDownedBodyName(desc.Name, selfBodyName) then
            scheduleReviveBurstImmediate()
        end
    end)

    autoReviveItemConn = Workspace.DescendantAdded:Connect(function(desc)
        if not desc then return end
        if isReviveItemName(desc.Name) then
            invalidateReviveCache()
            if getgenv().AutoRevivePlayersActive and #findAllDownedBodies() > 0 then
                scheduleReviveBurstImmediate()
            end
        elseif getgenv().AutoRevivePlayersActive and isDownedBodyName(desc.Name, selfBodyName) then
            scheduleReviveBurstImmediate()
        end
    end)
end

local function setAutoRevivePlayers(state)
    local nextState = (state == true)
    getgenv().AutoRevivePlayersActive = nextState
    autoReviveBurstToken += 1
    reviveBurstScheduled = false
    if type(refreshAllFloatingButtons) == "function" then
        refreshAllFloatingButtons()
    end

    if not nextState then
        disconnectAutoReviveWatchers()
        return
    end

    invalidateReviveCache()
    bindDownedBodyFastWatcher()

    if not autoReviveRunning then
        autoReviveRunning = true
        task.spawn(function()
            -- Chạy nhả khung 1 nhịp ngắn để UI/Menu kịp cập nhật trạng thái ngay lập tức, sau đó quét cứu ngay
            task.wait()
            if getgenv().AutoRevivePlayersActive then
                pcall(function()
                    collectFullMapReviveCandidates(true)
                    runAutoReviveBurst(autoReviveBurstToken)
                end)
            end

            while getgenv().AutoRevivePlayersActive do
                local tok = autoReviveBurstToken
                local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
                local requestRevive = remoteEvents and remoteEvents:FindFirstChild("RequestRevivePlayer")
                local bodies = (remoteEvents and requestRevive and requestRevive:IsA("RemoteEvent")) and findAllDownedBodies() or {}
                if #bodies > 0 then
                    for _, body in ipairs(bodies) do
                        if not getgenv().AutoRevivePlayersActive or tok ~= autoReviveBurstToken then
                            break
                        end
                        if body and body.Parent then
                            reviveSingleBodyFast(body, remoteEvents, requestRevive)
                        end
                    end
                    task.wait(0.08)
                else
                    task.wait(0.22)
                end
            end
            disconnectAutoReviveWatchers()
            autoReviveRunning = false
        end)
    end
end

-- =========================================================
-- AUTO XOÁ SƯƠNG MÙ TOÀN MAP (MapCellsDiscovered)
-- =========================================================
getgenv().AutoClearFogFullMap = false
local autoClearFogRunning = false

local function getMapCellsDiscoveredRemote()
	local remotes = ReplicatedStorage:FindFirstChild("RemoteEvents")
	if not remotes then
		return nil
	end
	local remote = remotes:FindFirstChild("MapCellsDiscovered")
	if remote and remote:IsA("RemoteEvent") then
		return remote
	end
	return nil
end

local function buildFullMapCellBatches(batchSize)
	local chunkSize = math.max(16, tonumber(batchSize) or 64)
	local batches = {}
	local currentBatch = {}
	local seen = {}

	local function pushCell(r, c)
		local rowNum = math.floor(tonumber(r) or 0)
		local colNum = math.floor(tonumber(c) or 0)
		local key = tostring(rowNum) .. ":" .. tostring(colNum)
		if not seen[key] then
			seen[key] = true
			currentBatch[#currentBatch + 1] = {
				Row = rowNum,
				Col = colNum,
			}
			if #currentBatch >= chunkSize then
				batches[#batches + 1] = currentBatch
				currentBatch = {}
			end
		end
	end

	pcall(function()
		local mapFolder = Workspace:FindFirstChild("Map")
		if mapFolder then
			for _, obj in ipairs(mapFolder:GetDescendants()) do
				local rAttr = obj:GetAttribute("Row")
				local cAttr = obj:GetAttribute("Col")
				if type(rAttr) == "number" and type(cAttr) == "number" then
					pushCell(rAttr, cAttr)
				end
			end
		end
	end)

	for r = -65, 65 do
		for c = -65, 65 do
			pushCell(r, c)
		end
	end

	if #currentBatch > 0 then
		batches[#batches + 1] = currentBatch
	end

	return batches
end

local function clearFogFullMapOnce()
	local remote = getMapCellsDiscoveredRemote()
	if not remote then
		return false
	end
	local batches = buildFullMapCellBatches(64)
	for _, batch in ipairs(batches) do
		if not getgenv().AutoClearFogFullMap then
			break
		end
		pcall(function()
			remote:FireServer(batch, {})
		end)
		task.wait(0.05)
	end
	return true
end

local function setAutoClearFogFullMap(state)
	local nextState = (state == true)
	getgenv().AutoClearFogFullMap = nextState
	if type(refreshAllFloatingButtons) == "function" then
		refreshAllFloatingButtons()
	end

	if nextState and not autoClearFogRunning then
		autoClearFogRunning = true
		task.spawn(function()
			while getgenv().AutoClearFogFullMap do
				pcall(clearFogFullMapOnce)
				local waitDeadline = os.clock() + 4
				while getgenv().AutoClearFogFullMap and os.clock() < waitDeadline do
					task.wait(0.2)
				end
			end
			autoClearFogRunning = false
		end)
	end
end

safeCall(Tabs.Main, "Section", { Title = "Auto Xoá Sương Mù Toàn Map" })

safeCall(Tabs.Main, "Toggle", {
    Title = "Auto Xoá Sương Mù Toàn Map",
    Default = false,
    Callback = function(state)
        setAutoClearFogFullMap(state)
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

-- =========================================================
-- TAB AUTO TRANG BỊ (LẤY VẬT PHẨM & KIM CƯƠNG TOÀN MAP KHÔNG GIỚI HẠN KHOẢNG CÁCH)
-- =========================================================
local autoEquipBusyMap = {}
getgenv().AutoEquipMaxQuantity = getgenv().AutoEquipMaxQuantity or 5
local AUTO_EQUIP_MIN_QTY = 1
local AUTO_EQUIP_MAX_QTY = 20

local function normalizeAutoEquipLimit(val)
    local num = tonumber(val)
    if not num or num ~= num then
        return 5
    end
    return math.clamp(math.floor(num + 0.5), AUTO_EQUIP_MIN_QTY, AUTO_EQUIP_MAX_QTY)
end

local function getAutoEquipLimit()
    local lim = normalizeAutoEquipLimit(getgenv().AutoEquipMaxQuantity)
    getgenv().AutoEquipMaxQuantity = lim
    return lim
end
getgenv().AutoTakeDiamondsActive = false
local autoTakeDiamondsRunning = false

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

local function collectFullMapDiamondCandidates()
    local candidates = {}
    local seen = {}

    local function tryAdd(obj)
        if typeof(obj) == "Instance" and not seen[obj] and tostring(obj.Name) == "Diamond" then
            if obj:IsDescendantOf(LocalPlayer.Character or script) then
                return
            end
            seen[obj] = true
            table.insert(candidates, obj)
        end
    end

    local itemsFolder = Workspace:FindFirstChild("Items")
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

local function sliceCandidatesByLimit(list, limit)
    local capped = {}
    if type(list) ~= "table" then
        return capped
    end
    local maxCount = math.min(#list, math.max(1, limit))
    for i = 1, maxCount do
        table.insert(capped, list[i])
    end
    return capped
end

local function pullDiamondsToBagOnce()
    if autoEquipBusyMap["Diamond"] then
        return
    end
    autoEquipBusyMap["Diamond"] = true
    task.spawn(function()
        pcall(function()
            local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
            if not remoteEvents then
                return
            end
            local limit = getAutoEquipLimit()
            local diamonds = sliceCandidatesByLimit(collectFullMapDiamondCandidates(), limit)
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
                        local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
                        if remoteEvents then
                            local limit = getAutoEquipLimit()
                            local diamonds = sliceCandidatesByLimit(collectFullMapDiamondCandidates(), limit)
                            fireTakeDiamondsBatch(remoteEvents, diamonds)
                        end
                    end)
                    task.wait(0.35)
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

local function matchesRequiredEquipClass(obj, requiredClass)
    if not requiredClass or requiredClass == "" then
        return true
    end
    return typeof(obj) == "Instance" and obj:IsA(requiredClass)
end

local function isValidEquipInstance(obj, exactTarget, requiredClass)
    if not obj or not obj.Parent then
        return false
    end
    if not isMatchingEquipName(obj.Name, exactTarget) then
        return false
    end
    if requiredClass and requiredClass ~= "" then
        return obj:IsA(requiredClass)
    end
    return obj:IsA("Tool") or obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("Folder") or obj:IsA("Configuration") or obj:IsA("Accessory")
end

local function hasEquipItemInBag(exactTarget, requiredClass)
    local containers = {
        LocalPlayer:FindFirstChild("Inventory"),
        LocalPlayer:FindFirstChild("Backpack"),
        LocalPlayer.Character,
    }
    for _, container in ipairs(containers) do
        if container then
            for _, child in ipairs(container:GetChildren()) do
                if isMatchingEquipName(child.Name, exactTarget) and matchesRequiredEquipClass(child, requiredClass) then
                    return true
                end
            end
            for _, desc in ipairs(container:GetDescendants()) do
                if isMatchingEquipName(desc.Name, exactTarget) and matchesRequiredEquipClass(desc, requiredClass) then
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

local function collectFullMapEquipCandidates(exactTarget, requiredClass)
    local candidates = {}
    local seen = {}

    local function tryAdd(obj)
        if obj and obj.Parent and not seen[obj] and isValidEquipInstance(obj, exactTarget, requiredClass) then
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

    local itemsFolder = Workspace:FindFirstChild("Items")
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

local function getNilCoinStackModels()
    local results = {}
    local seen = {}
    if type(getnilinstances) ~= "function" then
        return results
    end
    local ok, nilList = pcall(getnilinstances)
    if not ok or type(nilList) ~= "table" then
        return results
    end
    for _, inst in ipairs(nilList) do
        if typeof(inst) == "Instance" and not seen[inst] and inst.ClassName == "Model" and inst.Name == "Coin Stack" then
            seen[inst] = true
            table.insert(results, inst)
        end
    end
    return results
end

local function collectCoinStackCandidates()
    local candidates = {}
    local seen = {}

    local function tryAdd(obj)
        if typeof(obj) == "Instance" and not seen[obj] and obj.ClassName == "Model" and tostring(obj.Name) == "Coin Stack" then
            if obj:IsDescendantOf(LocalPlayer.Character or script) then
                return
            end
            seen[obj] = true
            table.insert(candidates, obj)
        end
    end

    for _, nilModel in ipairs(getNilCoinStackModels()) do
        tryAdd(nilModel)
    end

    local itemsFolder = Workspace:FindFirstChild("Items")
    if itemsFolder then
        for _, child in ipairs(itemsFolder:GetChildren()) do
            tryAdd(child)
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

    local tempStorage = ReplicatedStorage:FindFirstChild("TempStorage")
    if tempStorage then
        for _, desc in ipairs(tempStorage:GetDescendants()) do
            tryAdd(desc)
        end
    end

    for _, desc in ipairs(Workspace:GetDescendants()) do
        tryAdd(desc)
    end

    return candidates
end

local function pullCoinStackToBagOnce()
    if autoEquipBusyMap["Coin Stack::Model"] then
        return
    end
    autoEquipBusyMap["Coin Stack::Model"] = true
    task.spawn(function()
        pcall(function()
            local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
            if not remoteEvents then
                return
            end
            local limit = getAutoEquipLimit()
            local collectRemote = remoteEvents:FindFirstChild("RequestCollectCoints")
            local coinModels = sliceCandidatesByLimit(collectCoinStackCandidates(), limit)
            local collectedCount = 0

            if collectRemote and #coinModels > 0 then
                for _, coinModel in ipairs(coinModels) do
                    if collectedCount >= limit then
                        break
                    end
                    if typeof(coinModel) == "Instance" then
                        pcall(function()
                            if collectRemote:IsA("RemoteFunction") then
                                collectRemote:InvokeServer(coinModel)
                            elseif collectRemote:IsA("RemoteEvent") then
                                collectRemote:FireServer(coinModel)
                            end
                            collectedCount += 1
                        end)
                    end
                end
            end

            if collectedCount == 0 and collectRemote then
                pcall(function()
                    if collectRemote:IsA("RemoteFunction") then
                        collectRemote:InvokeServer(nil)
                    elseif collectRemote:IsA("RemoteEvent") then
                        collectRemote:FireServer(nil)
                    end
                    collectedCount += 1
                end)
            end

            if collectedCount == 0 then
                local candidates = collectFullMapEquipCandidates("Coin Stack", "Model")
                local maxTry = math.min(#candidates, limit)
                for i = 1, maxTry do
                    local cand = candidates[i]
                    if cand and cand.Parent then
                        fastPullItem(remoteEvents, cand)
                    end
                end
            end
        end)
        autoEquipBusyMap["Coin Stack::Model"] = nil
    end)
end

local function pullEquipItemToBagOnce(exactTarget, requiredClass)
    if exactTarget == "Coin Stack" and (not requiredClass or requiredClass == "" or requiredClass == "Model") then
        pullCoinStackToBagOnce()
        return
    end

    local busyKey = tostring(exactTarget or "") .. "::" .. tostring(requiredClass or "")
    if autoEquipBusyMap[busyKey] then
        return
    end
    autoEquipBusyMap[busyKey] = true
    task.spawn(function()
        pcall(function()
            local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
            if not remoteEvents then
                return
            end
            local limit = getAutoEquipLimit()
            local candidates = collectFullMapEquipCandidates(exactTarget, requiredClass)
            local maxTry = math.min(#candidates, limit)
            for i = 1, maxTry do
                local cand = candidates[i]
                if cand and cand.Parent then
                    fastPullItem(remoteEvents, cand)
                end
            end

            if maxTry > 0 then
                local deadline = os.clock() + 0.35
                while os.clock() < deadline do
                    task.wait(0.02)
                end
            end
        end)
        autoEquipBusyMap[busyKey] = nil
    end)
end

safeCall(Tabs.AutoEquip, "Section", { Title = "Auto Trang Bị (Toàn Map)" })

safeCall(Tabs.AutoEquip, "Slider", {
    Title = "Giới Hạn Số Lượng Vật Phẩm",
    Value = { Min = 1, Max = 20, Default = getAutoEquipLimit() },
    Step = 1,
    Callback = function(val)
        getgenv().AutoEquipMaxQuantity = normalizeAutoEquipLimit(val)
    end
})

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
    { Title = "Lấy Giáo Độc Về Túi", Item = "Poison Spear" },
    { Title = "Lấy Bẫy Về Túi", Item = "Defense Blueprint" },
    { Title = "Lấy Xu Về Túi", Item = "Coin Stack", Class = "Model" },
    { Title = "Lấy Băng Gạc Về Túi", Item = "Bandage" },
    { Title = "Lấy MedKit Về Túi", Item = "MedKit" },
}

for _, entry in ipairs(AUTO_EQUIP_BUTTONS) do
    safeCall(Tabs.AutoEquip, "Button", {
        Title = entry.Title,
        Callback = function()
            pullEquipItemToBagOnce(entry.Item, entry.Class)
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

getgenv().AutoOpenChests = false
local OPEN_DELAY = 2
local TRIGGER_HOLD = 3

safeCall(Tabs.Bring, "Toggle", {
	Title = "Tự Động Mở Rương",
	Default = false,
	Callback = function(state)
		getgenv().AutoOpenChests = (state == true)
		if type(refreshAllFloatingButtons) == "function" then
			refreshAllFloatingButtons()
		end
	end
})

task.spawn(function()
	while true do
		if getgenv().AutoOpenChests then
			pcall(function()
				local chestsFolder = Workspace:FindFirstChild("Items")
				if chestsFolder then
					for _, chest in ipairs(chestsFolder:GetChildren()) do
						if not getgenv().AutoOpenChests then
							break
						end
						if chest:IsA("Model") and (chest.Name:match("^Item Chest%d*$") or chest.Name:match("^Jungle Chest%d*$") or chest.Name:match("^Volcanic Chest%d*$")) then
							local prompt = chest:FindFirstChildWhichIsA("ProximityPrompt", true)
							if prompt and fireproximityprompt then
								fireproximityprompt(prompt, TRIGGER_HOLD)
							end
						end
					end
				end
			end)
		end
		task.wait(OPEN_DELAY)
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

BRING_CALLBACKS["Kéo Cây Non"] = function()
    local items = Workspace:FindFirstChild("Items")
    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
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

local function interruptibleWait(seconds)
    local deadline = os.clock() + seconds
    while autoDaysActive and os.clock() < deadline do
        task.wait(0.1)
    end
end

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
                        local deltaPos = part.Position - root.Position
                        local direction = deltaPos.Magnitude > 0.01 and deltaPos.Unit or Vector3.zAxis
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
            interruptibleWait(60)
            while autoDaysActive do
                collectCarrots(carrotIterations)
                if not autoDaysActive then break end
                root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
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

safeCall(Tabs.AutoDays, "Section", { Title = "Tự Động Châm Lửa Trại" })

safeCall(Tabs.AutoDays, "Dropdown", {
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

safeCall(Tabs.AutoDays, "Toggle", {
    Title = "Bật Tự Động Châm Lửa Trại",
    Default = false,
    Callback = function(state)
        getgenv().AutoFuelCampfireOn = state
        refreshAllFloatingButtons()
    end
})

safeCall(Tabs.AutoDays, "Section", { Title = "Máy Nén Vật Phẩm Tự Động" })

safeCall(Tabs.AutoDays, "Dropdown", {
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

safeCall(Tabs.AutoDays, "Toggle", {
    Title = "Bật Tự Động Nén Vật Phẩm",
    Default = false,
    Callback = function(state)
        getgenv().AutoWoodCompressOn = state
        refreshAllFloatingButtons()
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
	if not hrp then return nil end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local fl = { LocalPlayer.Character }
	for _, x in ipairs(KhacRayIgnore) do fl[#fl + 1] = x end
	rp.FilterDescendantsInstances = fl

	local topOrigin = Vector3.new(hrp.Position.X, math.max(hrp.Position.Y + 120, 120), hrp.Position.Z)
	local rDown = Workspace:Raycast(topOrigin, Vector3.new(0, -1500, 0), rp)
	if rDown then
		return rDown.Position.Y
	end

	local rBelow = Workspace:Raycast(hrp.Position, Vector3.new(0, -1000, 0), rp)
	return rBelow and rBelow.Position.Y
end

local function khacLiftPlayerAboveGround(hrp, hum)
	if not hrp then return end
	local groundY = khacGroundY(hrp)
	local targetY = groundY and (groundY + 3.5) or (hrp.Position.Y + 6)
	if targetY < hrp.Position.Y then
		targetY = hrp.Position.Y + 3.5
	end
	pcall(function()
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = CFrame.new(hrp.Position.X, targetY, hrp.Position.Z) * CFrame.Angles(0, hrp.CFrame:ToEulerAnglesYXZ())
		if hum then
			hum.PlatformStand = false
			hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end)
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
			local _, r, h = khacMe()
			bv:Destroy()
			bg:Destroy()
			if mode == "down" then
				khacLiftPlayerAboveGround(r, h)
				KhacNoClip:Set("FlyDown", false)
			else
				local v = KhacState:Take("fly_ps_" .. flag)
				if h and v ~= nil then h.PlatformStand = v end
			end
		end)

		local holdY = hrp.Position.Y
		local lastDepth = KhacState.Cfg.DownDepth
		if mode == "down" then
			KhacNoClip:Set("FlyDown", true)
			local g = khacGroundY(hrp)
			holdY = (g or (hrp.Position.Y + KhacState.Cfg.DownDepth)) - KhacState.Cfg.DownDepth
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
			elseif mode == "down" then
				if KhacState.Cfg.DownDepth ~= lastDepth then
					local diff = KhacState.Cfg.DownDepth - lastDepth
					holdY -= diff
					lastDepth = KhacState.Cfg.DownDepth
				end
				if inp ~= 0 then
					holdY += inp * math.min(sp, 30) * dt
				end
				vy = khacClamp((holdY - r.Position.Y) * 7, -sp, sp)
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
			local _, hrp = khacMe()
			local charsFolder = Workspace:FindFirstChild("Characters")
			if hrp and charsFolder then
				for _, model in ipairs(charsFolder:GetChildren()) do
					if model:IsA("Model") and model ~= LocalPlayer.Character then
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
        id = "AutoOpenChests",
        label = "Mở Rương",
        defaultPos = UDim2.fromOffset(215, 220),
        getState = function() return getgenv().AutoOpenChests == true end,
        setState = function(state)
            getgenv().AutoOpenChests = (state == true)
            refreshAllFloatingButtons()
        end
    },
    {
        id = "AutoClearFog",
        label = "Xoá Sương Mù",
        defaultPos = UDim2.fromOffset(485, 520),
        getState = function() return getgenv().AutoClearFogFullMap == true end,
        setState = function(state) setAutoClearFogFullMap(state == true) end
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

    getgenv().AutoOpenChests = false
    setAllModImState(false)
    setNpcGodMode(false, false)
    getgenv().AutoClearFogFullMap = false
    setAutoTakeDiamonds(false)

    getgenv().AutoPlantSaplings = false
    getgenv().AutoFuelCampfireOn = false
    getgenv().AutoWoodCompressOn = false
    AUTO_CONSUME_ENABLED = false
    stopAutoCollect()
    getgenv().AutoRevivePlayersActive = false
    disconnectAutoReviveWatchers()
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
