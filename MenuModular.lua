--[[
    MADI HUB V27 | THE GENESIS (ULTIMATE FRAMEWORK)
    PERFECTION LEVEL: 10/10 | VOIDWARE ARCHITECTURE
]]

local startupTime = os.clock()
print([[ 
  ██████╗ ███████╗███╗   ██╗███████╗███████╗██╗███████╗
  ██╔════╝ ██╔════╝████╗  ██║██╔════╝██╔════╝██║██╔════╝
  ██║  ███╗█████╗  ██╔██╗ ██║█████╗  ███████╗██║███████╗
  ██║   ██║██╔══╝  ██║╚██╗██║██╔══╝  ╚════██║██║╚════██║
  ╚██████╔╝███████╗██║ ╚████║███████╗███████║██║███████║
   ╚═════╝ ╚══════╝╚═╝  ╚═══╝╚══════╝╚══════╝╚═╝╚══════╝
    MADI HUB V27 | GENESIS EDITION
    STATUS: ELITE FRAMEWORK 💎
]])

local plr = game:GetService("Players").LocalPlayer
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local HS = game:GetService("HttpService")
local PlayerGui = plr:WaitForChild("PlayerGui")
local Lighting = game:GetService("Lighting")

-- [1. CORE ENGINE & SYNC CONFIG]
local Hub = {
    Config = {
        Theme = Color3.fromRGB(95, 120, 255),
        ToggleKey = Enum.KeyCode.RightControl,
        WalkSpeed = 16,
        RainbowUI = false
    },
    IsOpen = false
}

local fileName = "madi_genesis_v27.json"

local function saveConfig()
    if writefile then
        local data = {
            WS = Hub.Config.WalkSpeed,
            Key = tostring(Hub.Config.ToggleKey):gsub("Enum.KeyCode.", ""),
            Rainbow = Hub.Config.RainbowUI
        }
        writefile(fileName, HS:JSONEncode(data))
    end
end

local function loadConfig()
    if isfile and isfile(fileName) then
        local success, data = pcall(function() return HS:JSONDecode(readfile(fileName)) end)
        if success then
            Hub.Config.WalkSpeed = data.WS or 16
            Hub.Config.RainbowUI = data.Rainbow or false
            Hub.Config.ToggleKey = Enum.KeyCode[data.Key] or Enum.KeyCode.RightControl
        end
    end
end

-- [2. CLEANUP & INIT]
if PlayerGui:FindFirstChild("MadiGenesis_V27") then PlayerGui.MadiGenesis_V27:Destroy() end
for _, v in pairs(Lighting:GetChildren()) do if v.Name == "MadiBlur" then v:Destroy() end end
loadConfig()

local blur = Instance.new("BlurEffect", Lighting); blur.Name = "MadiBlur"; blur.Size = 0; blur.Enabled = false

-- [3. UI CONSTRUCTION]
local gui = Instance.new("ScreenGui", PlayerGui); gui.Name = "MadiGenesis_V27"; gui.ResetOnSpawn = false
local main = Instance.new("Frame", gui)
main.Size = UDim2.new(0, 0, 0, 0); main.Position = UDim2.new(0.5, -200, 0.5, -150)
main.BackgroundColor3 = Color3.fromRGB(11, 11, 14); main.ClipsDescendants = true; main.Active = true; main.Draggable = true
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", main); stroke.Color = Hub.Config.Theme; stroke.Thickness = 2

local sidebar = Instance.new("Frame", main); sidebar.Size = UDim2.new(0, 110, 1, -10); sidebar.Position = UDim2.new(0, 5, 0, 5); sidebar.BackgroundColor3 = Color3.fromRGB(16, 16, 22); Instance.new("UICorner", sidebar)
local container = Instance.new("Frame", main); container.Size = UDim2.new(1, -130, 1, -10); container.Position = UDim2.new(0, 120, 0, 5); container.BackgroundTransparency = 1

-- MOBILE BUTTON (ZINDEX FIX)
local mobBtn = Instance.new("TextButton", gui); mobBtn.Size = UDim2.new(0, 45, 0, 45); mobBtn.Position = UDim2.new(0, 10, 0.5, -22); mobBtn.BackgroundColor3 = Color3.fromRGB(20, 20, 25); mobBtn.Text = "G"; mobBtn.TextColor3 = Color3.new(1, 1, 1); mobBtn.Font = Enum.Font.GothamBold; Instance.new("UICorner", mobBtn); Instance.new("UIStroke", mobBtn).Color = Hub.Config.Theme

-- [4. API: ADVANCED ELEMENTS]
function Hub:CreateTab(name)
    local count = 0
    for _, v in pairs(sidebar:GetChildren()) do if v:IsA("TextButton") then count = count + 1 end end

    local btn = Instance.new("TextButton", sidebar)
    btn.Size = UDim2.new(1, -10, 0, 32); btn.Position = UDim2.new(0, 5, 0, 5 + (count * 37))
    btn.BackgroundColor3 = Color3.fromRGB(25, 25, 30); btn.Text = name; btn.TextColor3 = Color3.new(0.6, 0.6, 0.6); btn.Font = "GothamBold"; Instance.new("UICorner", btn)

    local page = Instance.new("ScrollingFrame", container); page.Size = UDim2.new(1, 0, 1, 0); page.Visible = false; page.BackgroundTransparency = 1; page.ScrollBarThickness = 0
    local list = Instance.new("UIListLayout", page); list.Padding = UDim.new(0, 6)
    list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() page.CanvasSize = UDim2.new(0, 0, 0, list.AbsoluteContentSize.Y + 5) end)

    btn.MouseButton1Click:Connect(function()
        for _, p in pairs(container:GetChildren()) do p.Visible = false end
        for _, b in pairs(sidebar:GetChildren()) do if b:IsA("TextButton") then b.TextColor3 = Color3.new(0.6, 0.6, 0.6) end end
        page.Visible = true; btn.TextColor3 = Color3.new(1, 1, 1)
    end)
    return page
end

function Hub:CreateSlider(parent, text, min, max, configVar, callback)
    local currentVal = Hub.Config[configVar]
    local frame = Instance.new("Frame", parent); frame.Size = UDim2.new(0.95, 0, 0, 50); frame.BackgroundColor3 = Color3.fromRGB(22, 22, 28); Instance.new("UICorner", frame)
    local label = Instance.new("TextLabel", frame); label.Size = UDim2.new(1, 0, 0, 25); label.Text = text .. ": " .. currentVal; label.TextColor3 = Color3.new(1, 1, 1); label.BackgroundTransparency = 1; label.Font = "GothamBold"
    local bar = Instance.new("TextButton", frame); bar.Size = UDim2.new(0.9, 0, 0, 6); bar.Position = UDim2.new(0.05, 0, 0.7, 0); bar.BackgroundColor3 = Color3.fromRGB(40, 40, 45); bar.Text = ""; Instance.new("UICorner", bar)
    local fill = Instance.new("Frame", bar); fill.Size = UDim2.new((currentVal-min)/(max-min), 0, 1, 0); fill.BackgroundColor3 = Hub.Config.Theme; Instance.new("UICorner", fill)

    local function update(input)
        local pos = math.clamp((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        fill.Size = UDim2.new(pos, 0, 1, 0); local val = math.floor(min + (max - min) * pos)
        label.Text = text .. ": " .. val; Hub.Config[configVar] = val; callback(val)
    end

    bar.InputBegan:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then local con; con = UIS.InputChanged:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then update(i) end end) UIS.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then con:Disconnect() end end) end end)
end

-- [5. BUILDING PAGES]
local mainPage = Hub:CreateTab("Main")
local setPage = Hub:CreateTab("Settings")

Hub:CreateSlider(mainPage, "WalkSpeed", 16, 250, "WalkSpeed", function(v) end)

-- [6. LOGIC LOOPS]
task.spawn(function()
    local h = 0
    while task.wait(0.05) do -- Optimized Loop
        if Hub.Config.RainbowUI then 
            h = (h + 0.002) % 1; stroke.Color = Color3.fromHSV(h, 0.8, 1); mobBtn.BackgroundColor3 = stroke.Color 
        end
        pcall(function() plr.Character.Humanoid.WalkSpeed = Hub.Config.WalkSpeed end)
    end
end)

-- [7. TOGGLE ENGINE]
local function toggle()
    Hub.IsOpen = not Hub.IsOpen; blur.Enabled = Hub.IsOpen
    TS:Create(blur, TweenInfo.new(0.3), {Size = Hub.IsOpen and 16 or 0}):Play()
    TS:Create(main, TweenInfo.new(0.4, Enum.EasingStyle.Back), {Size = Hub.IsOpen and UDim2.new(0,400,0,300) or UDim2.new(0,0,0,0)}):Play()
    if not Hub.IsOpen then saveConfig() end
end

UIS.InputBegan:Connect(function(i) if i.KeyCode == Hub.Config.ToggleKey then toggle() end end)
mobBtn.MouseButton1Click:Connect(toggle)

-- [FINALIZE]
task.wait(0.1); toggle()
sidebar:FindFirstChildOfClass("TextButton"):MouseButton1Click:Fire()
print("✅ GENESIS V27 LOADED | 10/10 STATUS")
