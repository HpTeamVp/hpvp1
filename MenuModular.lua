-- main.lua (99 Nights in the Forest - Bản Việt Hoá Đầy Đủ)
-- Giao diện phong cách Murderers VS Sheriffs DUELS

-- ==================== THƯ VIỆN GIAO DIỆN ====================
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local Library = { Toggled = true, Accent = Color3.fromRGB(160, 60, 255), _blockDrag = false }

local Icons = {
    home = { 16898613509, 48, 48, 820, 147 },
    flame = { 16898613353, 48, 48, 967, 306 },
    settings = { 16898613777, 48, 48, 771, 257 },
    account = { 16898613869, 48, 48, 661, 869 },
    eye = { 16898613353, 48, 48, 771, 563 },
    ["map-pin"] = { 16898613613, 48, 48, 820, 257 },
    ["bar-chart-2"] = { 16898612629, 48, 48, 967, 710 },
    swords = { 16898613777, 48, 48, 967, 759 },
    user = { 16898613869, 48, 48, 661, 869 },
    shield = { 16898613777, 48, 48, 869, 0 },
    zap = { 16898613869, 48, 48, 918, 906 },
    target = { 16898613869, 48, 48, 514, 771 },
    globe = { 16898613509, 48, 48, 771, 563 },
    layout = { 16898613509, 48, 48, 967, 612 },
    search = { 16898613699, 48, 48, 918, 857 },
    save = { 16898613699, 48, 48, 918, 453 },
    sliders = { 16898613777, 48, 48, 404, 771 }
}

local function Create(class, props)
    local obj = Instance.new(class)
    for i, v in next, props do
        if i ~= "Parent" then
            obj[i] = v
        end
    end
    obj.Parent = props.Parent
    return obj
end

local function Tween(obj, time, props)
    TweenService:Create(obj, TweenInfo.new(time, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), props):Play()
end

function Library:MakeDraggable(handle, target)
    target = target or handle
    local THRESHOLD = 4
    local dragging, didDrag = false, false
    local dStart, sPos

    handle.InputBegan:Connect(function(i)
        if (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) and not Library._blockDrag then
            dragging = true
            didDrag = false
            dStart = i.Position
            sPos = target.Position
        end
    end)

    handle.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - dStart
            if not didDrag and (math.abs(d.X) >= THRESHOLD or math.abs(d.Y) >= THRESHOLD) then
                didDrag = true
            end
            if didDrag then
                target.Position = UDim2.new(
                    sPos.X.Scale, sPos.X.Offset + d.X,
                    sPos.Y.Scale, sPos.Y.Offset + d.Y
                )
            end
        end
    end)

    return function()
        local v = didDrag
        didDrag = false
        return v
    end
end

function Library:GetIcon(name)
    return Icons[name] or Icons.home
end

function Library:CreateWindow(title)
    local ScreenGui = Create("ScreenGui", {
        Name = "KurbyLib",
        Parent = (RunService:IsStudio() and LocalPlayer.PlayerGui) or CoreGui,
        ResetOnSpawn = false
    })
    if getgenv then
        if getgenv()._KurbyUI then
            getgenv()._KurbyUI:Destroy()
        end
        getgenv()._KurbyUI = ScreenGui
    end

    local Main = Create("Frame", {
        Parent = ScreenGui,
        BackgroundColor3 = Color3.fromRGB(8, 8, 8),
        Position = UDim2.new(0.5, -300, 0.5, -220),
        Size = UDim2.new(0, 600, 0, 440)
    })
    Create("UICorner", { CornerRadius = UDim.new(0, 10), Parent = Main })
    Create("UIStroke", { Color = Color3.fromRGB(45, 45, 45), Parent = Main })

    local Sidebar = Create("Frame", {
        Parent = Main,
        BackgroundColor3 = Color3.fromRGB(13, 13, 13),
        Size = UDim2.new(0, 50, 1, 0)
    })
    Create("UIStroke", { Color = Color3.fromRGB(35, 35, 35), ApplyStrokeMode = "Border", Parent = Sidebar })

    Create("TextLabel", {
        Parent = Sidebar,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 36),
        Font = "GothamBold",
        Text = "K",
        TextColor3 = Library.Accent,
        TextSize = 22
    })

    local List = Create("Frame", {
        Parent = Sidebar,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 0, 0, 36),
        Size = UDim2.new(1, 0, 1, -36)
    })
    Create("UIListLayout", {
        Parent = List,
        HorizontalAlignment = "Center",
        Padding = UDim.new(0, 4)
    })

    local Container = Create("Frame", {
        Parent = Main,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 50, 0, 0),
        Size = UDim2.new(1, -50, 1, 0)
    })

    local DragBar = Create("Frame", {
        Name = "DragBar",
        Parent = Main,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 48),
        ZIndex = 0
    })
    local DragSide = Create("Frame", {
        Name = "DragSide",
        Parent = Sidebar,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 36),
        ZIndex = 10
    })
    local wasDragging = Library:MakeDraggable(DragBar, Main)
    Library:MakeDraggable(DragSide, Main)

    local Header = Create("Frame", { Parent = Container, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 48) })
    Create("TextLabel", {
        Parent = Header,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 16, 0, 0),
        Size = UDim2.new(0, 180, 1, 0),
        Font = "GothamBold",
        Text = title or "Kurby Hub",
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 18,
        TextXAlignment = "Left"
    })

    local isMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled
    local toggled = true

    local CloseBtn = Create("TextButton", {
        Name = "CloseBtn",
        Parent = Header,
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundColor3 = Color3.fromRGB(200, 55, 55),
        Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.new(0, 22, 0, 22),
        Font = "GothamBold",
        Text = "X",
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 12,
        AutoButtonColor = false,
        ZIndex = 10
    })
    Create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = CloseBtn })
    CloseBtn.MouseEnter:Connect(function()
        Tween(CloseBtn, 0.15, { BackgroundColor3 = Color3.fromRGB(255, 70, 70) })
    end)
    CloseBtn.MouseLeave:Connect(function()
        Tween(CloseBtn, 0.15, { BackgroundColor3 = Color3.fromRGB(200, 55, 55) })
    end)
    CloseBtn.MouseButton1Click:Connect(function()
        if wasDragging() then return end
        toggled = false
        Main.Visible = false
    end)

    local SubTabBar = Create("Frame", {
        Parent = Header,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 200, 0, 0),
        Size = UDim2.new(1, -240, 1, 0)
    })
    Create("UIListLayout", {
        Parent = SubTabBar,
        FillDirection = "Horizontal",
        Padding = UDim.new(0, 16),
        VerticalAlignment = "Center"
    })
    Create("Frame", {
        Parent = Header,
        BackgroundColor3 = Color3.fromRGB(30, 30, 30),
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 1, -1),
        Size = UDim2.new(1, 0, 0, 1)
    })

    local Folder = Create("Frame", {
        Parent = Container,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 0, 0, 48),
        Size = UDim2.new(1, 0, 1, -48)
    })

    local function toggleUI()
        toggled = not toggled
        Main.Visible = toggled
    end

    UIS.InputBegan:Connect(function(input)
        if input.KeyCode == Enum.KeyCode.RightShift then
            toggleUI()
        end
    end)

    if isMobile then
        local ToggleBtn = Create("ImageButton", {
            Name = "MobileToggle",
            Parent = ScreenGui,
            BackgroundColor3 = Color3.fromRGB(20, 20, 20),
            Position = UDim2.new(1, -60, 1, -60),
            Size = UDim2.new(0, 44, 0, 44),
            Image = "",
            AutoButtonColor = false,
            ZIndex = 100
        })
        Create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = ToggleBtn })
        Create("UIStroke", { Color = Library.Accent, Thickness = 2, Parent = ToggleBtn })
        Create("TextLabel", {
            Parent = ToggleBtn,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 1, 0),
            Font = "GothamBold",
            Text = "K",
            TextColor3 = Library.Accent,
            TextSize = 20,
            ZIndex = 101
        })
        local wasDraggingBtn = Library:MakeDraggable(ToggleBtn)
        ToggleBtn.InputEnded:Connect(function(i)
            if (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1) and not wasDraggingBtn() then
                toggleUI()
            end
        end)
    end

    local Window = { Current = nil }

    function Window:CreateTab(name, iconName)
        local Btn = Create("ImageButton", {
            Name = name .. "Tab",
            Parent = List,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 50)
        })

        local Highlight = Create("Frame", {
            Parent = Btn,
            BackgroundColor3 = Color3.fromRGB(30, 30, 30),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0)
        })
        Create("UICorner", { CornerRadius = UDim.new(0, 6), Parent = Highlight })

        local Ind = Create("Frame", {
            Name = "Indicator",
            Parent = Btn,
            BackgroundColor3 = Library.Accent,
            BorderSizePixel = 0,
            Position = UDim2.new(0, 0, 0.5, -12),
            Size = UDim2.new(0, 3, 0, 24),
            BackgroundTransparency = 1,
            ZIndex = 5
        })
        Create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Ind })

        local iconData = Library:GetIcon(iconName or "home")
        local Ico = Create("ImageLabel", {
            Name = "Icon",
            Parent = Btn,
            BackgroundTransparency = 1,
            Position = UDim2.new(0.5, -12, 0.5, -12),
            Size = UDim2.new(0, 24, 0, 24),
            Image = "rbxassetid://" .. iconData[1],
            ImageRectSize = Vector2.new(iconData[2], iconData[3]),
            ImageRectOffset = Vector2.new(iconData[4], iconData[5]),
            ImageColor3 = Color3.fromRGB(140, 140, 140),
            ScaleType = Enum.ScaleType.Fit,
            ZIndex = 6
        })

        local Tab = { SubTabs = {}, CurrentST = nil }

        function Tab:Select()
            for _, v in next, List:GetChildren() do
                if v:IsA("ImageButton") then
                    if v:FindFirstChild("Indicator") then
                        Tween(v.Indicator, 0.25, { BackgroundTransparency = 1 })
                    end
                    if v:FindFirstChild("Icon") then
                        Tween(v.Icon, 0.25, { ImageColor3 = Color3.fromRGB(140, 140, 140) })
                    end
                    for _, f in next, v:GetChildren() do
                        if f:IsA("Frame") and f.Name ~= "Indicator" then
                            Tween(f, 0.25, { BackgroundTransparency = 1 })
                        end
                    end
                end
            end
            if Window.Current then
                for _, st in next, Window.Current.Tab.SubTabs do
                    st.Btn.Visible = false
                    st.Page.Visible = false
                end
            end
            Window.Current = { Tab = Tab }
            Tween(Ico, 0.25, { ImageColor3 = Library.Accent })
            Tween(Ind, 0.25, { BackgroundTransparency = 0 })
            Tween(Highlight, 0.25, { BackgroundTransparency = 0.85 })
            for _, st in next, Tab.SubTabs do
                st.Btn.Visible = true
            end
            if Tab.CurrentST then
                Tab.CurrentST:Select()
            elseif Tab.SubTabs[1] then
                Tab.SubTabs[1]:Select()
            end
        end

        Btn.MouseButton1Click:Connect(function()
            Tab:Select()
        end)
        Btn.MouseEnter:Connect(function()
            if not Window.Current or Window.Current.Tab ~= Tab then
                Tween(Highlight, 0.2, { BackgroundTransparency = 0.92 })
            end
        end)
        Btn.MouseLeave:Connect(function()
            if not Window.Current or Window.Current.Tab ~= Tab then
                Tween(Highlight, 0.2, { BackgroundTransparency = 1 })
            end
        end)

        function Tab:CreateSubTab(stName, stIconName)
            local stIconData = Library:GetIcon(stIconName or "layout")
            local SBtn = Create("Frame", {
                Parent = SubTabBar,
                BackgroundTransparency = 1,
                Size = UDim2.new(0, 0, 1, 0),
                AutomaticSize = "X",
                Visible = false
            })
            local SClick = Create("TextButton", {
                Parent = SBtn,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 1, 0),
                Text = ""
            })
            local SIco = Create("ImageLabel", {
                Name = "Icon",
                Parent = SBtn,
                BackgroundTransparency = 1,
                Position = UDim2.new(0, 0, 0.5, -8),
                Size = UDim2.new(0, 16, 0, 16),
                Image = "rbxassetid://" .. stIconData[1],
                ImageRectSize = Vector2.new(stIconData[2], stIconData[3]),
                ImageRectOffset = Vector2.new(stIconData[4], stIconData[5]),
                ImageColor3 = Color3.fromRGB(160, 160, 160),
                ScaleType = Enum.ScaleType.Fit
            })
            local SText = Create("TextLabel", {
                Name = "Label",
                Parent = SBtn,
                BackgroundTransparency = 1,
                Position = UDim2.new(0, 20, 0, 0),
                Size = UDim2.new(0, 0, 1, 0),
                AutomaticSize = "X",
                Font = "Gotham",
                Text = stName,
                TextColor3 = Color3.fromRGB(160, 160, 160),
                TextSize = 13
            })
            local SLine = Create("Frame", {
                Parent = SBtn,
                BackgroundColor3 = Library.Accent,
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Position = UDim2.new(0, 0, 1, -2),
                Size = UDim2.new(1, 0, 0, 2)
            })
            local SPage = Create("ScrollingFrame", {
                Parent = Folder,
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Size = UDim2.new(1, 0, 1, 0),
                Visible = false,
                ScrollBarThickness = 2,
                ScrollBarImageColor3 = Library.Accent
            })
            Create("UIListLayout", {
                Parent = SPage,
                Padding = UDim.new(0, 10),
                HorizontalAlignment = "Center"
            })
            Create("UIPadding", {
                Parent = SPage,
                PaddingTop = UDim.new(0, 14),
                PaddingLeft = UDim.new(0, 18),
                PaddingRight = UDim.new(0, 18)
            })

            local SubTab = { Page = SPage, Btn = SBtn }

            function SubTab:Select()
                if Tab.CurrentST then
                    Tab.CurrentST.Page.Visible = false
                    Tween(Tab.CurrentST.Btn.Label, 0.2, { TextColor3 = Color3.fromRGB(160, 160, 160) })
                    Tween(Tab.CurrentST.Btn.Icon, 0.2, { ImageColor3 = Color3.fromRGB(160, 160, 160) })
                    local oldLine = Tab.CurrentST.Btn:FindFirstChildOfClass("Frame")
                    if oldLine then
                        Tween(oldLine, 0.2, { BackgroundTransparency = 1 })
                    end
                end
                Tab.CurrentST = SubTab
                SPage.Visible = true
                Tween(SText, 0.2, { TextColor3 = Color3.new(1, 1, 1) })
                Tween(SIco, 0.2, { ImageColor3 = Library.Accent })
                Tween(SLine, 0.2, { BackgroundTransparency = 0 })
            end
            SClick.MouseButton1Click:Connect(function()
                SubTab:Select()
            end)
            table.insert(Tab.SubTabs, SubTab)

            function SubTab:CreateSection(secName)
                local Sec = Create("Frame", {
                    Parent = SPage,
                    BackgroundColor3 = Color3.fromRGB(16, 16, 16),
                    Size = UDim2.new(1, 0, 0, 30)
                })
                Create("UICorner", { CornerRadius = UDim.new(0, 6), Parent = Sec })
                Create("Frame", {
                    Parent = Sec,
                    BackgroundColor3 = Library.Accent,
                    BorderSizePixel = 0,
                    Position = UDim2.new(0, 0, 0, 6),
                    Size = UDim2.new(0, 2, 0, 18)
                })
                Create("TextLabel", {
                    Parent = Sec,
                    BackgroundTransparency = 1,
                    Position = UDim2.new(0, 10, 0, 0),
                    Size = UDim2.new(1, -10, 1, 0),
                    Font = "GothamBold",
                    Text = secName:upper(),
                    TextColor3 = Color3.fromRGB(190, 190, 190),
                    TextSize = 11,
                    TextXAlignment = "Left"
                })
                local Content = Create("Frame", {
                    Parent = SPage,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 0)
                })
                local L = Create("UIListLayout", { Parent = Content, Padding = UDim.new(0, 6) })
                L:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                    Content.Size = UDim2.new(1, 0, 0, L.AbsoluteContentSize.Y)
                    SPage.CanvasSize = UDim2.new(0, 0, 0, SPage.UIListLayout.AbsoluteContentSize.Y + 40)
                end)
                local S = {}

                function S:CreateToggle(n, def, cb)
                    local toggleValue = def or false
                    local toggleObject = nil
                    
                    local F = Create("Frame", {
                        Parent = Content,
                        BackgroundColor3 = Color3.fromRGB(13, 13, 13),
                        Size = UDim2.new(1, 0, 0, 42)
                    })
                    Create("UICorner", { CornerRadius = UDim.new(0, 6), Parent = F })
                    Create("TextLabel", {
                        Parent = F,
                        BackgroundTransparency = 1,
                        Position = UDim2.new(0, 12, 0, 0),
                        Size = UDim2.new(1, -64, 1, 0),
                        Font = "Gotham",
                        Text = n,
                        TextColor3 = Color3.fromRGB(225, 225, 225),
                        TextSize = 14,
                        TextXAlignment = "Left"
                    })
                    local O = Create("Frame", {
                        Parent = F,
                        AnchorPoint = Vector2.new(1, 0.5),
                        BackgroundColor3 = Color3.fromRGB(35, 35, 35),
                        Position = UDim2.new(1, -12, 0.5, 0),
                        Size = UDim2.new(0, 36, 0, 18)
                    })
                    Create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = O })
                    local I = Create("Frame", {
                        Parent = O,
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        Position = UDim2.new(0, 2, 0.5, -7),
                        Size = UDim2.new(0, 14, 0, 14)
                    })
                    Create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = I })
                    
                    local function u()
                        Tween(O, 0.2, { BackgroundColor3 = toggleValue and Library.Accent or Color3.fromRGB(35, 35, 35) })
                        Tween(I, 0.2, { Position = toggleValue and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7) })
                        if cb then
                            cb(toggleValue)
                        end
                    end
                    
                    F.InputBegan:Connect(function(i)
                        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                            toggleValue = not toggleValue
                            u()
                        end
                    end)
                    u()
                    
                    toggleObject = {
                        Set = function(_, v)
                            toggleValue = v
                            u()
                        end,
                        Get = function()
                            return toggleValue
                        end
                    }
                    return toggleObject
                end

                function S:CreateButton(n, cb)
                    local B = Create("TextButton", {
                        Parent = Content,
                        BackgroundColor3 = Color3.fromRGB(13, 13, 13),
                        Size = UDim2.new(1, 0, 0, 42),
                        Text = "",
                        AutoButtonColor = false
                    })
                    Create("UICorner", { CornerRadius = UDim.new(0, 6), Parent = B })
                    Create("TextLabel", {
                        Parent = B,
                        BackgroundTransparency = 1,
                        Size = UDim2.new(1, 0, 1, 0),
                        Font = "Gotham",
                        Text = n,
                        TextColor3 = Color3.fromRGB(225, 225, 225),
                        TextSize = 14
                    })
                    B.MouseEnter:Connect(function()
                        Tween(B, 0.15, { BackgroundColor3 = Color3.fromRGB(20, 20, 20) })
                    end)
                    B.MouseLeave:Connect(function()
                        Tween(B, 0.15, { BackgroundColor3 = Color3.fromRGB(13, 13, 13) })
                    end)
                    B.MouseButton1Click:Connect(function()
                        if cb then
                            cb()
                        end
                    end)
                end

                function S:CreateSlider(n, min, max, def, cb)
                    min = min or 0
                    max = max or 100
                    local currentValue = def or min
                    local isDragging = false
                    
                    cb = cb or function() end
                    
                    local F = Create("Frame", {
                        Parent = Content,
                        BackgroundColor3 = Color3.fromRGB(13, 13, 13),
                        Size = UDim2.new(1, 0, 0, 50)
                    })
                    Create("UICorner", { CornerRadius = UDim.new(0, 6), Parent = F })
                    Create("TextLabel", {
                        Parent = F,
                        BackgroundTransparency = 1,
                        Position = UDim2.new(0, 12, 0, 0),
                        Size = UDim2.new(1, -70, 0, 24),
                        Font = "Gotham",
                        Text = n,
                        TextColor3 = Color3.fromRGB(225, 225, 225),
                        TextSize = 14,
                        TextXAlignment = "Left"
                    })
                    local Val = Create("TextLabel", {
                        Parent = F,
                        BackgroundTransparency = 1,
                        Position = UDim2.new(1, -60, 0, 0),
                        Size = UDim2.new(0, 48, 0, 24),
                        Font = "GothamBold",
                        Text = tostring(currentValue),
                        TextColor3 = Library.Accent,
                        TextSize = 13,
                        TextXAlignment = "Right"
                    })
                    local Bar = Create("Frame", {
                        Parent = F,
                        BackgroundColor3 = Color3.fromRGB(35, 35, 35),
                        Position = UDim2.new(0, 12, 0, 32),
                        Size = UDim2.new(1, -24, 0, 6)
                    })
                    Create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Bar })
                    local Fill = Create("Frame", {
                        Parent = Bar,
                        BackgroundColor3 = Library.Accent,
                        Size = UDim2.new((currentValue - min) / (max - min), 0, 1, 0)
                    })
                    Create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Fill })
                    local Knob = Create("Frame", {
                        Parent = Fill,
                        AnchorPoint = Vector2.new(1, 0.5),
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        Position = UDim2.new(1, 0, 0.5, 0),
                        Size = UDim2.new(0, 12, 0, 12)
                    })
                    Create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Knob })
                    
                    local function updateValue(input)
                        local pos = math.clamp((input.Position.X - Bar.AbsolutePosition.X) / Bar.AbsoluteSize.X, 0, 1)
                        local val = min + (max - min) * pos
                        val = math.floor(val * 100) / 100
                        currentValue = val
                        Fill.Size = UDim2.new(pos, 0, 1, 0)
                        Val.Text = tostring(currentValue)
                        cb(currentValue)
                    end
                    
                    Bar.InputBegan:Connect(function(i)
                        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                            isDragging = true
                            Library._blockDrag = true
                            updateValue(i)
                        end
                    end)
                    
                    UIS.InputEnded:Connect(function(i)
                        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                            isDragging = false
                            Library._blockDrag = false
                        end
                    end)
                    
                    UIS.InputChanged:Connect(function(i)
                        if isDragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
                            updateValue(i)
                        end
                    end)
                    
                    return {
                        SetValue = function(_, v)
                            v = math.clamp(v, min, max)
                            local pos = (v - min) / (max - min)
                            currentValue = v
                            Fill.Size = UDim2.new(pos, 0, 1, 0)
                            Val.Text = tostring(v)
                            cb(v)
                        end,
                        GetValue = function()
                            return currentValue
                        end
                    }
                end

                function S:CreateDropdown(n, items, def, cb)
                    items = items or {}
                    cb = cb or function() end
                    local selected = def or items[1] or "Không"

                    local F = Create("Frame", {
                        Parent = Content,
                        BackgroundColor3 = Color3.fromRGB(13, 13, 13),
                        Size = UDim2.new(1, 0, 0, 42),
                        ClipsDescendants = true
                    })
                    Create("UICorner", { CornerRadius = UDim.new(0, 6), Parent = F })

                    local MainBtn = Create("TextButton", {
                        Parent = F,
                        BackgroundTransparency = 1,
                        Size = UDim2.new(1, 0, 0, 42),
                        Text = "",
                        AutoButtonColor = false
                    })
                    local Lbl = Create("TextLabel", {
                        Parent = F,
                        BackgroundTransparency = 1,
                        Position = UDim2.new(0, 12, 0, 0),
                        Size = UDim2.new(1, -44, 0, 42),
                        Font = "Gotham",
                        Text = n,
                        TextColor3 = Color3.fromRGB(225, 225, 225),
                        TextSize = 14,
                        TextXAlignment = "Left"
                    })
                    local SelLbl = Create("TextLabel", {
                        Parent = F,
                        BackgroundTransparency = 1,
                        Position = UDim2.new(0, 12, 0, 0),
                        Size = UDim2.new(1, -64, 0, 42),
                        Font = "Gotham",
                        Text = tostring(selected),
                        TextColor3 = Library.Accent,
                        TextSize = 13,
                        TextXAlignment = "Right"
                    })
                    local Arrow = Create("TextLabel", {
                        Parent = F,
                        BackgroundTransparency = 1,
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, -12, 0, 21),
                        Size = UDim2.new(0, 20, 0, 20),
                        Font = "GothamBold",
                        Text = "v",
                        TextColor3 = Color3.fromRGB(140, 140, 140),
                        TextSize = 12
                    })

                    local ItemList = Create("Frame", {
                        Parent = F,
                        BackgroundTransparency = 1,
                        Position = UDim2.new(0, 6, 0, 42),
                        Size = UDim2.new(1, -12, 0, 0)
                    })
                    local LList = Create("UIListLayout", { Parent = ItemList, Padding = UDim.new(0, 3) })

                    local opened = false

                    local function uDropdown()
                        local h = opened and (42 + LList.AbsoluteContentSize.Y + 8) or 42
                        Tween(F, 0.25, { Size = UDim2.new(1, 0, 0, h) })
                        Tween(Arrow, 0.25, { Rotation = opened and 180 or 0 })
                    end

                    local function refresh(list)
                        items = list
                        for _, c in next, ItemList:GetChildren() do
                            if c:IsA("TextButton") then
                                c:Destroy()
                            end
                        end
                        for _, item in next, list do
                            local Btn = Create("TextButton", {
                                Parent = ItemList,
                                BackgroundColor3 = Color3.fromRGB(20, 20, 20),
                                Size = UDim2.new(1, 0, 0, 30),
                                Font = "Gotham",
                                Text = tostring(item),
                                TextColor3 = (selected == item) and Library.Accent or Color3.fromRGB(200, 200, 200),
                                TextSize = 13,
                                AutoButtonColor = false
                            })
                            Create("UICorner", { CornerRadius = UDim.new(0, 4), Parent = Btn })

                            Btn.MouseEnter:Connect(function()
                                Tween(Btn, 0.1, { BackgroundColor3 = Color3.fromRGB(26, 26, 26) })
                            end)
                            Btn.MouseLeave:Connect(function()
                                Tween(Btn, 0.1, { BackgroundColor3 = Color3.fromRGB(20, 20, 20) })
                            end)

                            Btn.MouseButton1Click:Connect(function()
                                selected = item
                                SelLbl.Text = tostring(item)
                                opened = false
                                uDropdown()
                                cb(item)
                                refresh(items)
                            end)
                        end
                        if opened then
                            uDropdown()
                        end
                    end

                    refresh(items)
                    MainBtn.MouseButton1Click:Connect(function()
                        opened = not opened
                        uDropdown()
                    end)

                    return {
                        Refresh = refresh,
                        Set = function(_, v)
                            selected = v
                            SelLbl.Text = tostring(v)
                            cb(v)
                            refresh(items)
                        end,
                        Get = function()
                            return selected
                        end
                    }
                end

                function S:CreateKeybind(n, defKey, cb)
                    local currentKey = defKey or Enum.KeyCode.None
                    cb = cb or function() end
                    
                    local F = Create("Frame", {
                        Parent = Content,
                        BackgroundColor3 = Color3.fromRGB(13, 13, 13),
                        Size = UDim2.new(1, 0, 0, 42)
                    })
                    Create("UICorner", { CornerRadius = UDim.new(0, 6), Parent = F })
                    Create("TextLabel", {
                        Parent = F,
                        BackgroundTransparency = 1,
                        Position = UDim2.new(0, 12, 0, 0),
                        Size = UDim2.new(1, -100, 1, 0),
                        Font = "Gotham",
                        Text = n,
                        TextColor3 = Color3.fromRGB(225, 225, 225),
                        TextSize = 14,
                        TextXAlignment = "Left"
                    })
                    local KeyBtn = Create("TextButton", {
                        Parent = F,
                        AnchorPoint = Vector2.new(1, 0.5),
                        BackgroundColor3 = Color3.fromRGB(22, 22, 22),
                        Position = UDim2.new(1, -10, 0.5, 0),
                        Size = UDim2.new(0, 70, 0, 26),
                        Font = "GothamBold",
                        Text = currentKey.Name,
                        TextColor3 = Library.Accent,
                        TextSize = 12,
                        AutoButtonColor = false
                    })
                    Create("UICorner", { CornerRadius = UDim.new(0, 4), Parent = KeyBtn })
                    
                    local waiting = false
                    
                    KeyBtn.MouseButton1Click:Connect(function()
                        waiting = true
                        KeyBtn.Text = "..."
                    end)
                    
                    UIS.InputBegan:Connect(function(input, gameProcessed)
                        if gameProcessed then return end
                        if waiting then
                            if input.UserInputType == Enum.UserInputType.Keyboard then
                                waiting = false
                                currentKey = input.KeyCode
                                KeyBtn.Text = currentKey.Name
                                cb(currentKey)
                            end
                        end
                    end)
                    
                    return {
                        SetKey = function(_, key)
                            currentKey = key
                            KeyBtn.Text = key.Name
                            cb(key)
                        end,
                        GetKey = function()
                            return currentKey
                        end
                    }
                end

                function S:CreateColorPicker(n, defaultColor, cb)
                    local hue = 0
                    local isRainbow = false
                    local rainbowConnection = nil
                    local currentColor = defaultColor

                    local container = Create("Frame", {
                        Parent = Content,
                        BackgroundColor3 = Color3.fromRGB(13, 13, 13),
                        Size = UDim2.new(1, 0, 0, 65),
                        ClipsDescendants = false
                    })
                    Create("UICorner", { CornerRadius = UDim.new(0, 6), Parent = container })

                    local label = Create("TextLabel", {
                        Parent = container,
                        BackgroundTransparency = 1,
                        Position = UDim2.new(0, 10, 0, 5),
                        Size = UDim2.new(1, -20, 0, 20),
                        Font = "Gotham",
                        Text = n,
                        TextColor3 = Color3.fromRGB(225, 225, 225),
                        TextSize = 12,
                        TextXAlignment = "Left"
                    })

                    local colorDisplay = Create("Frame", {
                        Parent = container,
                        BackgroundColor3 = defaultColor,
                        Position = UDim2.new(0, 10, 0, 28),
                        Size = UDim2.new(0, 80, 0, 25)
                    })
                    Create("UICorner", { CornerRadius = UDim.new(0, 4), Parent = colorDisplay })
                    Create("UIStroke", { Color = Color3.fromRGB(255, 255, 255), Thickness = 1, Parent = colorDisplay })

                    local rgbButton = Create("TextButton", {
                        Parent = container,
                        BackgroundColor3 = Color3.fromRGB(30, 30, 30),
                        Position = UDim2.new(0, 100, 0, 28),
                        Size = UDim2.new(0, 60, 0, 25),
                        Font = "GothamBold",
                        Text = "RGB",
                        TextColor3 = Color3.new(1, 1, 1),
                        TextSize = 12,
                        AutoButtonColor = false
                    })
                    Create("UICorner", { CornerRadius = UDim.new(0, 4), Parent = rgbButton })

                    local redBtn = Create("TextButton", {
                        Parent = container,
                        BackgroundColor3 = Color3.fromRGB(255, 50, 50),
                        Position = UDim2.new(0, 170, 0, 28),
                        Size = UDim2.new(0, 25, 0, 25),
                        Text = "",
                        AutoButtonColor = false
                    })
                    Create("UICorner", { CornerRadius = UDim.new(0, 4), Parent = redBtn })

                    local greenBtn = Create("TextButton", {
                        Parent = container,
                        BackgroundColor3 = Color3.fromRGB(50, 255, 50),
                        Position = UDim2.new(0, 200, 0, 28),
                        Size = UDim2.new(0, 25, 0, 25),
                        Text = "",
                        AutoButtonColor = false
                    })
                    Create("UICorner", { CornerRadius = UDim.new(0, 4), Parent = greenBtn })

                    local blueBtn = Create("TextButton", {
                        Parent = container,
                        BackgroundColor3 = Color3.fromRGB(50, 50, 255),
                        Position = UDim2.new(0, 230, 0, 28),
                        Size = UDim2.new(0, 25, 0, 25),
                        Text = "",
                        AutoButtonColor = false
                    })
                    Create("UICorner", { CornerRadius = UDim.new(0, 4), Parent = blueBtn })

                    local whiteBtn = Create("TextButton", {
                        Parent = container,
                        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                        Position = UDim2.new(0, 260, 0, 28),
                        Size = UDim2.new(0, 25, 0, 25),
                        Text = "",
                        AutoButtonColor = false
                    })
                    Create("UICorner", { CornerRadius = UDim.new(0, 4), Parent = whiteBtn })

                    local function updateColor(color)
                        currentColor = color
                        colorDisplay.BackgroundColor3 = color
                        if cb then
                            cb(color)
                        end
                    end

                    local function startRainbow()
                        isRainbow = true
                        rgbButton.TextColor3 = Color3.fromRGB(160, 60, 255)
                        if rainbowConnection then
                            rainbowConnection:Disconnect()
                        end
                        rainbowConnection = RunService.RenderStepped:Connect(function()
                            hue = (hue + 0.01) % 1
                            updateColor(Color3.fromHSV(hue, 1, 1))
                        end)
                    end

                    local function stopRainbow()
                        isRainbow = false
                        rgbButton.TextColor3 = Color3.new(1, 1, 1)
                        if rainbowConnection then
                            rainbowConnection:Disconnect()
                            rainbowConnection = nil
                        end
                    end

                    rgbButton.MouseButton1Click:Connect(function()
                        if isRainbow then
                            stopRainbow()
                        else
                            startRainbow()
                        end
                    end)

                    redBtn.MouseButton1Click:Connect(function()
                        stopRainbow()
                        updateColor(Color3.fromRGB(255, 50, 50))
                    end)

                    greenBtn.MouseButton1Click:Connect(function()
                        stopRainbow()
                        updateColor(Color3.fromRGB(50, 255, 50))
                    end)

                    blueBtn.MouseButton1Click:Connect(function()
                        stopRainbow()
                        updateColor(Color3.fromRGB(50, 50, 255))
                    end)

                    whiteBtn.MouseButton1Click:Connect(function()
                        stopRainbow()
                        updateColor(Color3.fromRGB(255, 255, 255))
                    end)

                    return {
                        SetColor = function(_, color)
                            stopRainbow()
                            updateColor(color)
                        end,
                        SetRainbow = function(_, enabled)
                            if enabled then
                                startRainbow()
                            else
                                stopRainbow()
                            end
                        end,
                        GetColor = function()
                            return currentColor
                        end,
                        IsRainbow = function()
                            return isRainbow
                        end
                    }
                end

                return S
            end
            return SubTab
        end
        if not Window.Current then
            Tab:Select()
        end
        return Tab
    end
    return Window
end

-- ==================== KẾT THÚC THƯ VIỆN GIAO DIỆN ====================

-- ==================== MÃ CHỨC NĂNG ====================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Camera = Workspace.CurrentCamera
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer
local HttpService = game:GetService("HttpService")

-- Cấu hình chức năng
local Cheat = {
    -- Chiến đấu
    Godmode = false,
    KillAura = false,
    KillAuraRange = 30,
    KillAuraDelay = 0.2,
    ExpandHitboxes = false,
    HitboxSize = 10,
    FastFireRate = false,
    FireRateMultiplier = 0.1,
    InstantProjectiles = false,
    ProjectileSpeed = 1000,
    AntiSnareTrap = false,
    AntiPitfallTrap = false,
    
    -- Tài nguyên
    InfSaplings = false,
    AutoFillHunger = false,
    AutoCookMeat = false,
    AutoFeedFire = false,
    AutoFarmWood = false,
    AutoCollectDiamonds = false,
    CollectAllFlowers = false,
    
    -- Di chuyển
    WalkSpeed = 16,
    JumpPower = 50,
    RemoveFog = false,
    WoodToFire = false,
}

-- Biến lưu trữ
local killAuraConnection = nil
local lastKillTime = 0
local espBoxes = {}
local skeletonLines = {}
local espHue = 0

-- Các hàm hỗ trợ
local function GetAllNPCs()
    local npcs = {}
    local characters = Workspace:FindFirstChild("Characters")
    if characters then
        for _, child in pairs(characters:GetChildren()) do
            if child:FindFirstChild("Humanoid") and child:FindFirstChild("HumanoidRootPart") then
                if child:GetAttribute("Tamed") == nil then
                    table.insert(npcs, child)
                end
            end
        end
    end
    return npcs
end

local function GetAllChests()
    local chests = {}
    local map = Workspace:FindFirstChild("Map")
    if map then
        for _, child in pairs(map:GetDescendants()) do
            if child:GetAttribute("Interaction") == "ItemChest" and child.PrimaryPart then
                table.insert(chests, child)
            end
        end
    end
    return chests
end

local function GetAllAnimals()
    local animals = {}
    local characters = Workspace:FindFirstChild("Characters")
    if characters then
        for _, child in pairs(characters:GetChildren()) do
            if child:FindFirstChild("Humanoid") and child:GetAttribute("CanBeTamed") then
                table.insert(animals, child)
            end
        end
    end
    return animals
end

local function GetAllGuns()
    local guns = {}
    local items = Workspace:FindFirstChild("Items")
    if items then
        for _, child in pairs(items:GetChildren()) do
            if child:GetAttribute("ToolName") == "Firearm" then
                table.insert(guns, child)
            end
        end
    end
    return guns
end

local function GetAllLostChildren()
    local children = {}
    local characters = Workspace:FindFirstChild("Characters")
    if characters then
        for _, child in pairs(characters:GetChildren()) do
            if child:GetAttribute("Interaction") == "MissingChild" then
                table.insert(children, child)
            end
        end
    end
    return children
end

-- Bất tử (Godmode)
local function UpdateGodmode()
    local char = LocalPlayer.Character
    if char and Cheat.Godmode then
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid.MaxHealth = math.huge
            humanoid.Health = math.huge
            humanoid.BreakJointsOnDeath = false
        end
        for _, part in pairs(char:GetDescendants()) do
            if part:IsA("BasePart") then
                part.Material = Enum.Material.Neon
                part.Color = Color3.fromRGB(0, 255, 255)
            end
        end
    elseif char and not Cheat.Godmode then
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid.MaxHealth = 100
            if humanoid.Health > 100 then
                humanoid.Health = 100
            end
        end
        for _, part in pairs(char:GetDescendants()) do
            if part:IsA("BasePart") and part.Material == Enum.Material.Neon then
                part.Material = Enum.Material.Plastic
                part.Color = Color3.fromRGB(255, 255, 255)
            end
        end
    end
end

-- Tự đánh quanh người (Kill Aura)
local function KillAura()
    if not Cheat.KillAura then return end
    
    local currentTime = tick()
    if currentTime - lastKillTime < Cheat.KillAuraDelay then return end
    
    local char = LocalPlayer.Character
    if not char or not char.PrimaryPart then return end
    
    local rootPart = char.PrimaryPart
    local npcs = GetAllNPCs()
    
    for _, npc in pairs(npcs) do
        local npcRoot = npc:FindFirstChild("HumanoidRootPart")
        local humanoid = npc:FindFirstChildOfClass("Humanoid")
        if npcRoot and humanoid and humanoid.Health > 0 then
            local distance = (rootPart.Position - npcRoot.Position).Magnitude
            if distance <= Cheat.KillAuraRange then
                humanoid.Health = 0
                lastKillTime = currentTime
                
                local highlight = Instance.new("Highlight")
                highlight.FillColor = Color3.fromRGB(255, 0, 0)
                highlight.FillTransparency = 0.5
                highlight.Parent = npc
                task.delay(0.3, function()
                    if highlight then highlight:Destroy() end
                end)
                break
            end
        end
    end
end

-- Mở rộng vùng đánh (Hitbox)
local function UpdateHitboxes()
    if not Cheat.ExpandHitboxes then return end
    
    local npcs = GetAllNPCs()
    for _, npc in pairs(npcs) do
        local rootPart = npc:FindFirstChild("HumanoidRootPart")
        if rootPart then
            rootPart.Size = Vector3.new(Cheat.HitboxSize, Cheat.HitboxSize, Cheat.HitboxSize)
        end
    end
end

-- Tự động hồi đầy độ đói
local function AutoFillHunger()
    if not Cheat.AutoFillHunger then return end
    
    local char = LocalPlayer.Character
    if char then
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid:SetAttribute("Hunger", 200)
        end
    end
end

-- Tự động chặt gỗ gần người
local function AutoFarmWood()
    if not Cheat.AutoFarmWood then return end
    
    local char = LocalPlayer.Character
    if not char or not char.PrimaryPart then return end
    
    local foliage = Workspace:FindFirstChild("Map"):FindFirstChild("Foliage")
    if foliage then
        for _, tree in pairs(foliage:GetChildren()) do
            if tree:GetAttribute("Resource") == "Wood" and tree.PrimaryPart then
                local distance = (char.PrimaryPart.Position - tree.PrimaryPart.Position).Magnitude
                if distance < 20 then
                    char.Humanoid:MoveTo(tree.PrimaryPart.Position)
                    
                    local axe = LocalPlayer.Inventory:FindFirstChild("Old Axe") or 
                               LocalPlayer.Inventory:FindFirstChild("Good Axe") or
                               LocalPlayer.Inventory:FindFirstChild("Strong Axe")
                    if axe then
                        local remote = ReplicatedStorage.RemoteEvents:FindFirstChild("ToolDamageObject")
                        if remote then
                            remote:FireServer(tree, axe, 100, char.PrimaryPart.CFrame)
                        end
                    end
                    break
                end
            end
        end
    end
end

-- Tự động nhặt kim cương
local function AutoCollectDiamonds()
    if not Cheat.AutoCollectDiamonds then return end
    
    local char = LocalPlayer.Character
    if not char or not char.PrimaryPart then return end
    
    local items = Workspace:FindFirstChild("Items")
    if items then
        for _, item in pairs(items:GetChildren()) do
            if item:GetAttribute("Diamonds") then
                local distance = (char.PrimaryPart.Position - item.PrimaryPart.Position).Magnitude
                if distance < 15 then
                    char:PivotTo(CFrame.new(item.PrimaryPart.Position))
                    task.wait(0.1)
                    
                    local remote = ReplicatedStorage.RemoteEvents:FindFirstChild("RequestTakeDiamonds")
                    if remote then
                        remote:FireServer(item)
                    end
                    break
                end
            end
        end
    end
end

-- Hái toàn bộ hoa
local function CollectAllFlowers()
    local items = Workspace:FindFirstChild("Items")
    if items then
        for _, item in pairs(items:GetChildren()) do
            if item:HasTag("Flower") then
                local remote = ReplicatedStorage.RemoteEvents:FindFirstChild("RequestPickFlower")
                if remote then
                    remote:InvokeServer(item)
                end
                task.wait(0.05)
            end
        end
    end
end

-- Tự động nướng thịt
local function AutoCookMeat()
    if not Cheat.AutoCookMeat then return end
    
    local inventory = LocalPlayer:FindFirstChild("Inventory")
    if inventory then
        for _, item in pairs(inventory:GetChildren()) do
            if item:GetAttribute("Cookable") and not item.Name:find("Cooked") then
                local remote = ReplicatedStorage.RemoteEvents:FindFirstChild("RequestCookItem")
                if remote then
                    remote:FireServer(Workspace.Map.Campground.MainFire, item)
                end
                task.wait(0.1)
            end
        end
    end
end

-- Tự động châm lửa trại
local function AutoFeedFire()
    if not Cheat.AutoFeedFire then return end
    
    local mainFire = Workspace.Map.Campground.MainFire
    if mainFire then
        local inventory = LocalPlayer:FindFirstChild("Inventory")
        if inventory then
            for _, item in pairs(inventory:GetChildren()) do
                if item:GetAttribute("BurnFuel") then
                    local remote = ReplicatedStorage.RemoteEvents:FindFirstChild("RequestBurnItem")
                    if remote then
                        remote:FireServer(mainFire, item)
                    end
                    task.wait(0.1)
                end
            end
        end
    end
end

-- Nạp toàn bộ gỗ vào lửa trại
local function WoodToFire()
    local mainFire = Workspace.Map.Campground.MainFire
    if mainFire then
        local inventory = LocalPlayer:FindFirstChild("Inventory")
        if inventory then
            for _, item in pairs(inventory:GetChildren()) do
                if item.Name == "Log" or item:GetAttribute("Resource") == "Wood" then
                    local remote = ReplicatedStorage.RemoteEvents:FindFirstChild("RequestBurnItem")
                    if remote then
                        remote:FireServer(mainFire, item)
                    end
                    task.wait(0.05)
                end
            end
        end
    end
end

-- Vô hạn cây non
local function InfSaplings()
    if not Cheat.InfSaplings then return end
    
    local inventory = LocalPlayer:FindFirstChild("Inventory")
    if inventory then
        for _, item in pairs(inventory:GetChildren()) do
            if item:GetAttribute("ItemType") == "Sapling" or item.Name:find("Sapling") then
                item:SetAttribute("Quantity", 999)
            end
        end
    end
end

-- Toạ độ dịch chuyển
local TeleportLocations = {
    IceTemple = CFrame.new(-500, 50, 300),
    ToolWorkshop = CFrame.new(200, 50, 400),
    KingsPalace = CFrame.new(800, 100, -200),
    FairyHouse = CFrame.new(-300, 50, -400),
    Stronghold = CFrame.new(600, 80, 600),
    AlienMothership = CFrame.new(1000, 150, -800),
    Campfire = CFrame.new(0, 5, 0),
}

local function TeleportTo(location)
    if LocalPlayer.Character then
        local cf = TeleportLocations[location]
        if cf then
            LocalPlayer.Character:PivotTo(cf)
            local effect = Instance.new("Part")
            effect.Shape = Enum.PartType.Ball
            effect.Size = Vector3.new(2, 2, 2)
            effect.Anchored = true
            effect.CanCollide = false
            effect.Material = Enum.Material.Neon
            effect.Color = Color3.fromRGB(0, 255, 255)
            effect.Position = cf.Position
            effect.Parent = Workspace
            task.delay(1, function()
                if effect then effect:Destroy() end
            end)
        end
    end
end

-- Định vị ESP
local function UpdateESPColors()
    if Cheat.ESPRainbow then
        espHue = (espHue + 0.005) % 1
        Cheat.ESPColor = Color3.fromHSV(espHue, 1, 1)
    end
end

local function UpdateESP()
    for _, obj in pairs(espBoxes) do
        pcall(function()
            if obj then
                obj:Destroy()
            end
        end)
    end
    espBoxes = {}

    if not Cheat.ESP then
        return
    end

    local colors = {
        Animals = Color3.fromRGB(0, 255, 0),
        Chests = Color3.fromRGB(255, 215, 0),
        Guns = Color3.fromRGB(255, 0, 0),
        LostChild = Color3.fromRGB(0, 255, 255),
    }

    if Cheat.ESPAnimals then
        local animals = GetAllAnimals()
        for _, animal in pairs(animals) do
            local hrp = animal:FindFirstChild("HumanoidRootPart")
            if hrp then
                local box = Instance.new("BoxHandleAdornment")
                box.Size = Vector3.new(3, 4.5, 3)
                box.Adornee = hrp
                box.Color3 = colors.Animals
                box.AlwaysOnTop = true
                box.ZIndex = 0
                box.Transparency = 0.5
                pcall(function()
                    box.Parent = hrp
                end)
                table.insert(espBoxes, box)
            end
        end
    end

    if Cheat.ESPChests then
        local chests = GetAllChests()
        for _, chest in pairs(chests) do
            local hrp = chest:FindFirstChild("PrimaryPart") or chest:FindFirstChild("HumanoidRootPart")
            if hrp then
                local box = Instance.new("BoxHandleAdornment")
                box.Size = Vector3.new(3, 3, 3)
                box.Adornee = hrp
                box.Color3 = colors.Chests
                box.AlwaysOnTop = true
                box.ZIndex = 0
                box.Transparency = 0.5
                pcall(function()
                    box.Parent = hrp
                end)
                table.insert(espBoxes, box)
            end
        end
    end

    if Cheat.ESPGuns then
        local guns = GetAllGuns()
        for _, gun in pairs(guns) do
            local hrp = gun:FindFirstChild("PrimaryPart") or gun:FindFirstChild("Handle")
            if hrp then
                local box = Instance.new("BoxHandleAdornment")
                box.Size = Vector3.new(2, 2, 2)
                box.Adornee = hrp
                box.Color3 = colors.Guns
                box.AlwaysOnTop = true
                box.ZIndex = 0
                box.Transparency = 0.5
                pcall(function()
                    box.Parent = hrp
                end)
                table.insert(espBoxes, box)
            end
        end
    end

    if Cheat.ESPLostChild then
        local children = GetAllLostChildren()
        for _, child in pairs(children) do
            local hrp = child:FindFirstChild("HumanoidRootPart")
            if hrp then
                local box = Instance.new("BoxHandleAdornment")
                box.Size = Vector3.new(2, 3, 2)
                box.Adornee = hrp
                box.Color3 = colors.LostChild
                box.AlwaysOnTop = true
                box.ZIndex = 0
                box.Transparency = 0.5
                pcall(function()
                    box.Parent = hrp
                end)
                table.insert(espBoxes, box)
            end
        end
    end
end

-- Kháng bẫy
local function AntiTraps()
    if not Cheat.AntiSnareTrap and not Cheat.AntiPitfallTrap then return end
    
    local char = LocalPlayer.Character
    if not char then return end
    
    local map = Workspace:FindFirstChild("Map")
    if map then
        for _, trap in pairs(map:GetDescendants()) do
            if trap:GetAttribute("TrapType") then
                if Cheat.AntiSnareTrap and trap:GetAttribute("TrapType") == "Snare" then
                    if trap:IsA("BasePart") then
                        trap.CanCollide = false
                        trap.Transparency = 1
                    end
                end
                if Cheat.AntiPitfallTrap and trap:GetAttribute("TrapType") == "Pitfall" then
                    if trap:IsA("BasePart") then
                        trap.CanCollide = true
                        trap.Transparency = 0.5
                        trap.Color = Color3.fromRGB(255, 0, 0)
                    end
                end
            end
        end
    end
end

-- Bắn nhanh
local function FastFireRate()
    if not Cheat.FastFireRate then return end
    
    local char = LocalPlayer.Character
    if char then
        local toolHandle = char:FindFirstChild("ToolHandle")
        if toolHandle then
            for _, firearm in pairs(toolHandle:GetDescendants()) do
                if firearm:IsA("NumberValue") and firearm.Name == "FireRate" then
                    firearm.Value = Cheat.FireRateMultiplier
                end
            end
        end
    end
end

-- Đạn bay tức thì
local function InstantProjectiles()
    if not Cheat.InstantProjectiles then return end
    
    local char = LocalPlayer.Character
    if char then
        local toolHandle = char:FindFirstChild("ToolHandle")
        if toolHandle then
            for _, projectile in pairs(toolHandle:GetDescendants()) do
                if projectile:IsA("NumberValue") and projectile.Name == "ProjectileSpeed" then
                    projectile.Value = Cheat.ProjectileSpeed
                end
            end
        end
    end
end

-- Di chuyển
local function UpdateMovement()
    local char = LocalPlayer.Character
    if char then
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid.WalkSpeed = Cheat.WalkSpeed
            humanoid.JumpPower = Cheat.JumpPower
        end
    end
end

-- Sương mù
local function UpdateFog()
    local lighting = game:GetService("Lighting")
    if Cheat.RemoveFog then
        lighting.FogEnd = 1000
        lighting.FogStart = 0
    else
        lighting.FogEnd = 500
        lighting.FogStart = 0
    end
end

-- Vòng lặp chính
local function OnRenderStep()
    if Cheat.Godmode then UpdateGodmode() end
    if Cheat.KillAura then KillAura() end
    if Cheat.ExpandHitboxes then UpdateHitboxes() end
    if Cheat.FastFireRate then FastFireRate() end
    if Cheat.InstantProjectiles then InstantProjectiles() end
    if Cheat.InfSaplings then InfSaplings() end
    if Cheat.AutoFillHunger then AutoFillHunger() end
    if Cheat.AutoFarmWood then AutoFarmWood() end
    if Cheat.AutoCollectDiamonds then AutoCollectDiamonds() end
    if Cheat.AutoCookMeat then AutoCookMeat() end
    if Cheat.AutoFeedFire then AutoFeedFire() end
    if Cheat.ESP then UpdateESP() end
    UpdateMovement()
    UpdateFog()
    AntiTraps()
end

-- Khi nhân vật hồi sinh
local function OnCharacterAdded(character)
    if Cheat.Godmode then
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid.MaxHealth = math.huge
            humanoid.Health = math.huge
        end
    end
    
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.WalkSpeed = Cheat.WalkSpeed
        humanoid.JumpPower = Cheat.JumpPower
    end
end

-- Kết nối sự kiện
local Connections = {}
Connections.CharacterAdded = LocalPlayer.CharacterAdded:Connect(OnCharacterAdded)
Connections.RenderStepped = RunService.RenderStepped:Connect(OnRenderStep)

-- Tải cấu hình đã lưu (nếu có)
local function LoadConfig()
    if getgenv and getgenv().NightsConfig then
        local cfg = getgenv().NightsConfig
        Cheat.Godmode = cfg.Godmode or false
        Cheat.KillAura = cfg.KillAura or false
        Cheat.KillAuraRange = cfg.KillAuraRange or 30
        Cheat.KillAuraDelay = cfg.KillAuraDelay or 0.2
        Cheat.ExpandHitboxes = cfg.ExpandHitboxes or false
        Cheat.HitboxSize = cfg.HitboxSize or 10
        Cheat.FastFireRate = cfg.FastFireRate or false
        Cheat.FireRateMultiplier = cfg.FireRateMultiplier or 0.1
        Cheat.InstantProjectiles = cfg.InstantProjectiles or false
        Cheat.ProjectileSpeed = cfg.ProjectileSpeed or 1000
        Cheat.AntiSnareTrap = cfg.AntiSnareTrap or false
        Cheat.AntiPitfallTrap = cfg.AntiPitfallTrap or false
        Cheat.InfSaplings = cfg.InfSaplings or false
        Cheat.AutoFillHunger = cfg.AutoFillHunger or false
        Cheat.AutoCookMeat = cfg.AutoCookMeat or false
        Cheat.AutoFeedFire = cfg.AutoFeedFire or false
        Cheat.AutoFarmWood = cfg.AutoFarmWood or false
        Cheat.AutoCollectDiamonds = cfg.AutoCollectDiamonds or false
        Cheat.WalkSpeed = cfg.WalkSpeed or 16
        Cheat.JumpPower = cfg.JumpPower or 50
        Cheat.RemoveFog = cfg.RemoveFog or false
        Cheat.ESP = cfg.ESP or false
        Cheat.ESPAnimals = cfg.ESPAnimals or false
        Cheat.ESPChests = cfg.ESPChests or false
        Cheat.ESPGuns = cfg.ESPGuns or false
        Cheat.ESPLostChild = cfg.ESPLostChild or false
        print("✅ Đã tải cấu hình!")
    end
end

-- Lưu cấu hình
local function SaveConfig()
    local cfg = {
        Godmode = Cheat.Godmode,
        KillAura = Cheat.KillAura,
        KillAuraRange = Cheat.KillAuraRange,
        KillAuraDelay = Cheat.KillAuraDelay,
        ExpandHitboxes = Cheat.ExpandHitboxes,
        HitboxSize = Cheat.HitboxSize,
        FastFireRate = Cheat.FastFireRate,
        FireRateMultiplier = Cheat.FireRateMultiplier,
        InstantProjectiles = Cheat.InstantProjectiles,
        ProjectileSpeed = Cheat.ProjectileSpeed,
        AntiSnareTrap = Cheat.AntiSnareTrap,
        AntiPitfallTrap = Cheat.AntiPitfallTrap,
        InfSaplings = Cheat.InfSaplings,
        AutoFillHunger = Cheat.AutoFillHunger,
        AutoCookMeat = Cheat.AutoCookMeat,
        AutoFeedFire = Cheat.AutoFeedFire,
        AutoFarmWood = Cheat.AutoFarmWood,
        AutoCollectDiamonds = Cheat.AutoCollectDiamonds,
        WalkSpeed = Cheat.WalkSpeed,
        JumpPower = Cheat.JumpPower,
        RemoveFog = Cheat.RemoveFog,
        ESP = Cheat.ESP,
        ESPAnimals = Cheat.ESPAnimals,
        ESPChests = Cheat.ESPChests,
        ESPGuns = Cheat.ESPGuns,
        ESPLostChild = Cheat.ESPLostChild,
    }
    if getgenv then
        getgenv().NightsConfig = cfg
    end
    print("✅ Đã lưu cấu hình!")
end

LoadConfig()

-- ==================== KHỞI TẠO GIAO DIỆN ====================
local Window = Library:CreateWindow("99 Đêm Trong Rừng")

-- Tab Chiến Đấu
local CombatTab = Window:CreateTab("Chiến Đấu", "swords")
local CombatSubTab = CombatTab:CreateSubTab("Chiến Đấu", "target")
local CombatSection = CombatSubTab:CreateSection("Thiết Lập Chiến Đấu")

CombatSection:CreateToggle("Bất Tử (Godmode)", Cheat.Godmode, function(val)
    Cheat.Godmode = val
    UpdateGodmode()
end)

CombatSection:CreateToggle("Tự Đánh Quanh Người (Kill Aura)", Cheat.KillAura, function(val)
    Cheat.KillAura = val
end)

CombatSection:CreateSlider("Phạm Vi Kill Aura", 10, 100, Cheat.KillAuraRange, function(val)
    Cheat.KillAuraRange = val
end)

CombatSection:CreateSlider("Độ Trễ Kill Aura (giây)", 0.05, 1, Cheat.KillAuraDelay, function(val)
    Cheat.KillAuraDelay = val
end)

CombatSection:CreateToggle("Mở Rộng Vùng Đánh (Hitbox)", Cheat.ExpandHitboxes, function(val)
    Cheat.ExpandHitboxes = val
    UpdateHitboxes()
end)

CombatSection:CreateSlider("Kích Thước Hitbox", 5, 30, Cheat.HitboxSize, function(val)
    Cheat.HitboxSize = val
    UpdateHitboxes()
end)

CombatSection:CreateToggle("Tăng Tốc Độ Bắn", Cheat.FastFireRate, function(val)
    Cheat.FastFireRate = val
end)

CombatSection:CreateSlider("Hệ Số Tốc Độ Bắn", 0.01, 1, Cheat.FireRateMultiplier, function(val)
    Cheat.FireRateMultiplier = val
end)

CombatSection:CreateToggle("Đạn Bay Tức Thì", Cheat.InstantProjectiles, function(val)
    Cheat.InstantProjectiles = val
end)

CombatSection:CreateSlider("Tốc Độ Đạn", 500, 5000, Cheat.ProjectileSpeed, function(val)
    Cheat.ProjectileSpeed = val
end)

CombatSection:CreateToggle("Kháng Bẫy Thòng Lọng", Cheat.AntiSnareTrap, function(val)
    Cheat.AntiSnareTrap = val
end)

CombatSection:CreateToggle("Hiện & Chặn Bẫy Hố Sâu", Cheat.AntiPitfallTrap, function(val)
    Cheat.AntiPitfallTrap = val
end)

-- Tab Tài Nguyên
local ResourcesTab = Window:CreateTab("Tài Nguyên", "flame")
local ResourcesSubTab = ResourcesTab:CreateSubTab("Tự Động Farm", "zap")
local ResourcesSection = ResourcesSubTab:CreateSection("Farm Tài Nguyên")

ResourcesSection:CreateToggle("Vô Hạn Cây Non", Cheat.InfSaplings, function(val)
    Cheat.InfSaplings = val
end)

ResourcesSection:CreateToggle("Tự Động Hồi Đầy Độ Đói", Cheat.AutoFillHunger, function(val)
    Cheat.AutoFillHunger = val
end)

ResourcesSection:CreateToggle("Tự Động Nướng Thịt", Cheat.AutoCookMeat, function(val)
    Cheat.AutoCookMeat = val
end)

ResourcesSection:CreateToggle("Tự Động Châm Lửa Trại", Cheat.AutoFeedFire, function(val)
    Cheat.AutoFeedFire = val
end)

ResourcesSection:CreateToggle("Tự Động Chặt Gỗ (Gần Người)", Cheat.AutoFarmWood, function(val)
    Cheat.AutoFarmWood = val
end)

ResourcesSection:CreateToggle("Tự Động Nhặt Kim Cương", Cheat.AutoCollectDiamonds, function(val)
    Cheat.AutoCollectDiamonds = val
end)

ResourcesSection:CreateButton("Hái Toàn Bộ Hoa (1 Lần)", function()
    CollectAllFlowers()
end)

ResourcesSection:CreateButton("Nạp Hết Gỗ Vào Lửa (1 Lần)", function()
    WoodToFire()
end)

-- Tab Dịch Chuyển
local TeleportTab = Window:CreateTab("Dịch Chuyển", "map-pin")
local TeleportSubTab = TeleportTab:CreateSubTab("Địa Điểm", "globe")
local TeleportSection = TeleportSubTab:CreateSection("Dịch Chuyển Nhanh")

TeleportSection:CreateButton("Dịch Chuyển Đến Đền Băng", function()
    TeleportTo("IceTemple")
end)

TeleportSection:CreateButton("Dịch Chuyển Đến Xưởng Chế Tạo", function()
    TeleportTo("ToolWorkshop")
end)

TeleportSection:CreateButton("Dịch Chuyển Đến Cung Điện Vua", function()
    TeleportTo("KingsPalace")
end)

TeleportSection:CreateButton("Dịch Chuyển Đến Nhà Tiên", function()
    TeleportTo("FairyHouse")
end)

TeleportSection:CreateButton("Dịch Chuyển Đến Pháo Đài", function()
    TeleportTo("Stronghold")
end)

TeleportSection:CreateButton("Dịch Chuyển Đến Tàu Mẹ Ngoài Hành Tinh", function()
    TeleportTo("AlienMothership")
end)

TeleportSection:CreateButton("Dịch Chuyển Về Lửa Trại", function()
    TeleportTo("Campfire")
end)

-- Tab Định Vị (ESP)
local ESPTab = Window:CreateTab("Định Vị", "eye")
local ESPSubTab = ESPTab:CreateSubTab("Hiển Thị", "eye")
local ESPection = ESPSubTab:CreateSection("Thiết Lập Định Vị (ESP)")

ESPection:CreateToggle("Bật Định Vị (ESP)", Cheat.ESP, function(val)
    Cheat.ESP = val
    UpdateESP()
end)

ESPection:CreateToggle("Hiện Động Vật", Cheat.ESPAnimals, function(val)
    Cheat.ESPAnimals = val
    UpdateESP()
end)

ESPection:CreateToggle("Hiện Rương Đồ", Cheat.ESPChests, function(val)
    Cheat.ESPChests = val
    UpdateESP()
end)

ESPection:CreateToggle("Hiện Súng", Cheat.ESPGuns, function(val)
    Cheat.ESPGuns = val
    UpdateESP()
end)

ESPection:CreateToggle("Hiện Trẻ Lạc", Cheat.ESPLostChild, function(val)
    Cheat.ESPLostChild = val
    UpdateESP()
end)

-- Tab Di Chuyển
local MovementTab = Window:CreateTab("Di Chuyển", "zap")
local MovementSubTab = MovementTab:CreateSubTab("Chỉ Số", "bar-chart-2")
local MovementSection = MovementSubTab:CreateSection("Thiết Lập Di Chuyển")

MovementSection:CreateSlider("Tốc Độ Chạy", 16, 200, Cheat.WalkSpeed, function(val)
    Cheat.WalkSpeed = val
    UpdateMovement()
end)

MovementSection:CreateSlider("Lực Nhảy", 50, 200, Cheat.JumpPower, function(val)
    Cheat.JumpPower = val
    UpdateMovement()
end)

MovementSection:CreateToggle("Xoá Sương Mù", Cheat.RemoveFog, function(val)
    Cheat.RemoveFog = val
    UpdateFog()
end)

-- Tab Cài Đặt
local SettingsTab = Window:CreateTab("Cài Đặt", "sliders")
local SettingsSubTab = SettingsTab:CreateSubTab("Cấu Hình", "save")
local SettingsSection = SettingsSubTab:CreateSection("Quản Lý Cấu Hình")

SettingsSection:CreateButton("Lưu Cấu Hình", function()
    SaveConfig()
end)

SettingsSection:CreateButton("Tải Cấu Hình", function()
    LoadConfig()
    print("✅ Đã tải và áp dụng cài đặt!")
end)

SettingsSection:CreateButton("Đặt Lại Mặc Định", function()
    Cheat.Godmode = false
    Cheat.KillAura = false
    Cheat.KillAuraRange = 30
    Cheat.KillAuraDelay = 0.2
    Cheat.ExpandHitboxes = false
    Cheat.HitboxSize = 10
    Cheat.FastFireRate = false
    Cheat.FireRateMultiplier = 0.1
    Cheat.InstantProjectiles = false
    Cheat.ProjectileSpeed = 1000
    Cheat.AntiSnareTrap = false
    Cheat.AntiPitfallTrap = false
    Cheat.InfSaplings = false
    Cheat.AutoFillHunger = false
    Cheat.AutoCookMeat = false
    Cheat.AutoFeedFire = false
    Cheat.AutoFarmWood = false
    Cheat.AutoCollectDiamonds = false
    Cheat.WalkSpeed = 16
    Cheat.JumpPower = 50
    Cheat.RemoveFog = false
    Cheat.ESP = false
    Cheat.ESPAnimals = false
    Cheat.ESPChests = false
    Cheat.ESPGuns = false
    Cheat.ESPLostChild = false
    
    UpdateGodmode()
    UpdateHitboxes()
    UpdateMovement()
    UpdateFog()
    UpdateESP()
    
    print("✅ Đã đặt lại về cài đặt mặc định!")
end)

local InfoSection = SettingsSubTab:CreateSection("Thông Tin")
InfoSection:CreateButton("Xem Phím Tắt", function()
    print("=== PHÍM TẮT 99 ĐÊM TRONG RỪNG ===")
    print("Right Shift - Bật / Tắt Menu")
    print("=================================")
end)

-- Khởi chạy
if LocalPlayer.Character then
    OnCharacterAdded(LocalPlayer.Character)
end

print("Đã tải Menu 99 Đêm Trong Rừng! Nhấn Right Shift (hoặc nút K trên điện thoại) để bật/tắt giao diện.")