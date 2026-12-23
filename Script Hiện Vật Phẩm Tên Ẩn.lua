-- MENU LOG GỬI LÊN SERVER (thu nhỏ / phóng to)
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local MAX_ENTRIES = 200
local FULL_SIZE = UDim2.fromOffset(400, 280)
local MIN_SIZE = UDim2.fromOffset(400, 30)

local gui = Instance.new("ScreenGui")
gui.Name = "OutboundLogGui"
gui.ResetOnSpawn = false
gui.Parent = PlayerGui

local frame = Instance.new("Frame")
frame.Name = "Window"
frame.Size = FULL_SIZE
frame.Position = UDim2.fromOffset(20, 120)
frame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.ClipsDescendants = true
frame.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = frame

local bar = Instance.new("Frame")
bar.Size = UDim2.new(1, 0, 0, 30)
bar.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
bar.BorderSizePixel = 0
bar.Parent = frame

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(10, 0)
title.Size = UDim2.new(1, -90, 1, 0)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Text = "Log gửi lên server (0)"
title.Parent = bar

local function makeButton(text, xOffset)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(30, 24)
    b.Position = UDim2.new(1, xOffset, 0, 3)
    b.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
    b.BorderSizePixel = 0
    b.Font = Enum.Font.GothamBold
    b.TextSize = 14
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
    b.Text = text
    b.Parent = bar
    return b
end

local clearBtn = makeButton("X", -73)
local toggleBtn = makeButton("-", -36)

local content = Instance.new("ScrollingFrame")
content.Position = UDim2.fromOffset(0, 30)
content.Size = UDim2.new(1, 0, 1, -30)
content.BackgroundTransparency = 1
content.BorderSizePixel = 0
content.ScrollBarThickness = 6
content.CanvasSize = UDim2.new(0, 0, 0, 0)
content.AutomaticCanvasSize = Enum.AutomaticSize.Y
content.Parent = frame

local list = Instance.new("UIListLayout")
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Padding = UDim.new(0, 2)
list.Parent = content

local entries = {}
local counter = 0

local function fmt(v)
    local t = typeof(v)
    local s
    if t == "Instance" then
        s = v:GetFullName()
    elseif t == "string" then
        s = string.format("%q", v)
    elseif t == "table" then
        s = "{table}"
    else
        s = tostring(v)
    end
    if #s > 160 then
        s = string.sub(s, 1, 160) .. "..."
    end
    return t .. ":" .. s
end

local function updateTitle()
    title.Text = "Log gửi lên server (" .. #entries .. ")"
end

local function addEntry(text)
    counter += 1
    local lbl = Instance.new("TextLabel")
    lbl.LayoutOrder = counter
    lbl.BackgroundTransparency = 1
    lbl.Size = UDim2.new(1, -8, 0, 0)
    lbl.AutomaticSize = Enum.AutomaticSize.Y
    lbl.TextWrapped = true
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextYAlignment = Enum.TextYAlignment.Top
    lbl.Font = Enum.Font.Code
    lbl.TextSize = 13
    lbl.TextColor3 = Color3.fromRGB(220, 220, 220)
    lbl.Text = text
    lbl.Parent = content
    table.insert(entries, lbl)

    if #entries > MAX_ENTRIES then
        local old = table.remove(entries, 1)
        if old then old:Destroy() end
    end

    updateTitle()
    task.defer(function()
        content.CanvasPosition = Vector2.new(0, 1e9)
    end)
end

local minimized = false
toggleBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    content.Visible = not minimized
    frame.Size = minimized and MIN_SIZE or FULL_SIZE
    toggleBtn.Text = minimized and "+" or "-"
end)

clearBtn.MouseButton1Click:Connect(function()
    for _, e in ipairs(entries) do
        e:Destroy()
    end
    entries = {}
    updateTitle()
end)

if not hookmetamethod or not newcclosure or not checkcaller or not getnamecallmethod then
    warn("[OutboundLog] Executor thiếu hookmetamethod / newcclosure / checkcaller / getnamecallmethod")
    return
end

local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
    local method = getnamecallmethod()
    if (method == "FireServer" or method == "InvokeServer")
        and typeof(self) == "Instance"
        and (self:IsA("RemoteEvent") or self:IsA("RemoteFunction"))
        and not checkcaller() then

        local args = table.pack(...)
        local parts = {}
        for i = 1, args.n do
            table.insert(parts, fmt(args[i]))
        end

        local ok, path = pcall(function() return self:GetFullName() end)
        local text = string.format("[%s] %s\n%s\n  %s",
            os.date("%H:%M:%S"),
            method,
            ok and path or tostring(self),
            table.concat(parts, " | "))

        task.defer(addEntry, text)
    end
    return oldNamecall(self, ...)
end))

print("[OutboundLog] Menu đã sẵn sàng. Thao tác trong game để xem log.")
