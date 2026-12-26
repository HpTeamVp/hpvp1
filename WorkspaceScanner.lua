local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer
local PAGE_SIZE = 50

local parentGui = (gethui and gethui()) or CoreGui
local old = parentGui:FindFirstChild("WorkspaceScanner")
if old then
    old:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "WorkspaceScanner"
gui.ResetOnSpawn = false
if not pcall(function() gui.Parent = parentGui end) then
    gui.Parent = player:WaitForChild("PlayerGui")
end

local function make(class, props, parent)
    local obj = Instance.new(class)
    for key, value in pairs(props) do
        obj[key] = value
    end
    obj.Parent = parent
    return obj
end

local function button(text, position, size, parent)
    return make("TextButton", {
        Text = text,
        Position = position,
        Size = size,
        BackgroundColor3 = Color3.fromRGB(55, 55, 65),
        TextColor3 = Color3.new(1, 1, 1),
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        BorderSizePixel = 0,
    }, parent)
end

local openButton = button("Mở", UDim2.new(0, 10, 0.3, 0), UDim2.new(0, 50, 0, 30), gui)
openButton.Visible = false

local main = make("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.5, 0),
    Size = UDim2.new(0.8, 0, 0.75, 0),
    BackgroundColor3 = Color3.fromRGB(25, 25, 30),
    BorderSizePixel = 0,
}, gui)

make("TextLabel", {
    Text = "Workspace Scanner",
    Position = UDim2.new(0, 8, 0, 0),
    Size = UDim2.new(1, -48, 0, 30),
    BackgroundTransparency = 1,
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.GothamBold,
    TextSize = 14,
    TextXAlignment = Enum.TextXAlignment.Left,
}, main)

local closeButton = button("X", UDim2.new(1, -34, 0, 3), UDim2.new(0, 30, 0, 24), main)

local searchBox = make("TextBox", {
    PlaceholderText = "Tìm theo tên hoặc đường dẫn...",
    Text = "",
    ClearTextOnFocus = false,
    Position = UDim2.new(0, 5, 0, 32),
    Size = UDim2.new(1, -10, 0, 28),
    BackgroundColor3 = Color3.fromRGB(40, 40, 48),
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.Gotham,
    TextSize = 13,
    BorderSizePixel = 0,
}, main)

local modes = {"Tất cả", "Ẩn", "Module", "Vật phẩm"}
local modeButtons = {}
for i, name in ipairs(modes) do
    modeButtons[name] = button(name, UDim2.new((i - 1) * 0.25, 3, 0, 64), UDim2.new(0.25, -6, 0, 26), main)
end

local list = make("ScrollingFrame", {
    Position = UDim2.new(0, 5, 0, 94),
    Size = UDim2.new(1, -10, 1, -130),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 6,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, main)

make("UIListLayout", {
    SortOrder = Enum.SortOrder.LayoutOrder,
    Padding = UDim.new(0, 3),
}, list)

local prevButton = button("<", UDim2.new(0, 5, 1, -32), UDim2.new(0, 40, 0, 27), main)
local nextButton = button(">", UDim2.new(0, 50, 1, -32), UDim2.new(0, 40, 0, 27), main)
local refreshButton = button("Quét lại", UDim2.new(1, -85, 1, -32), UDim2.new(0, 80, 0, 27), main)

local status = make("TextLabel", {
    Position = UDim2.new(0, 95, 1, -32),
    Size = UDim2.new(1, -185, 0, 27),
    BackgroundTransparency = 1,
    TextColor3 = Color3.fromRGB(200, 200, 200),
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextWrapped = true,
}, main)

local function getPath(obj)
    local path = ""
    local current = obj
    while current and current ~= workspace do
        local name = current.Name
        if string.match(name, "^[%a_][%w_]*$") then
            path = "." .. name .. path
        else
            path = "[" .. string.format("%q", name) .. "]" .. path
        end
        current = current.Parent
    end
    return "workspace" .. path
end

local function isHidden(obj)
    if obj:IsA("BasePart") then
        return obj.Transparency >= 1
    elseif obj:IsA("Decal") then
        return obj.Transparency >= 1
    elseif obj:IsA("BillboardGui") or obj:IsA("SurfaceGui") then
        return not obj.Enabled
    end
    return false
end

local items = {}
local results = {}
local mode = "Tất cả"
local page = 1

local MAX_LABELS = 200
local espEnabled = false
local oldFolder = gui.Parent:FindFirstChild("WorkspaceScannerESP")
if oldFolder then
    oldFolder:Destroy()
end
local espFolder = make("Folder", {Name = "WorkspaceScannerESP"}, gui.Parent)
local espButton = button("Tên: TẮT", UDim2.new(1, -124, 0, 3), UDim2.new(0, 86, 0, 24), main)

local function getAdornee(obj)
    if obj:IsA("BasePart") or obj:IsA("Attachment") then
        return obj
    elseif obj:IsA("Model") or obj:IsA("Tool") then
        return obj:FindFirstChildWhichIsA("BasePart", true)
    elseif obj:IsA("Decal") or obj:IsA("BillboardGui") or obj:IsA("SurfaceGui") then
        local parent = obj.Parent
        if parent and (parent:IsA("BasePart") or parent:IsA("Attachment")) then
            return parent
        end
    end
    return nil
end

local function updateLabels()
    espFolder:ClearAllChildren()
    if not espEnabled then
        return
    end

    local count = 0
    for _, item in ipairs(results) do
        local adornee = getAdornee(item.object)
        if adornee then
            local billboard = make("BillboardGui", {
                Adornee = adornee,
                AlwaysOnTop = true,
                ResetOnSpawn = false,
                Size = UDim2.new(0, 150, 0, 20),
            }, espFolder)
            make("TextLabel", {
                Text = item.name,
                Size = UDim2.new(1, 0, 1, 0),
                BackgroundTransparency = 1,
                TextColor3 = item.hidden and Color3.fromRGB(255, 90, 90) or Color3.new(1, 1, 1),
                TextStrokeTransparency = 0,
                Font = Enum.Font.GothamBold,
                TextSize = 12,
            }, billboard)
            count = count + 1
            if count >= MAX_LABELS then
                break
            end
        end
    end
    status.Text = status.Text .. " | " .. count .. " tên"
end

local function showPage()
    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end

    local totalPages = math.max(1, math.ceil(#results / PAGE_SIZE))
    page = math.clamp(page, 1, totalPages)

    for i = (page - 1) * PAGE_SIZE + 1, math.min(page * PAGE_SIZE, #results) do
        local item = results[i]
        local tag = item.hidden and " [ẨN]" or ""
        local row = button(item.name .. " (" .. item.class .. ")" .. tag .. "\n" .. item.path, UDim2.new(), UDim2.new(1, -8, 0, 44), list)
        row.LayoutOrder = i
        row.Font = Enum.Font.Code
        row.TextSize = 11
        row.TextWrapped = true
        row.TextXAlignment = Enum.TextXAlignment.Left
        row.MouseButton1Click:Connect(function()
            if setclipboard then
                setclipboard(item.path)
                status.Text = "Đã copy đường dẫn"
            else
                status.Text = "Executor không hỗ trợ copy"
            end
        end)
    end

    list.CanvasPosition = Vector2.new()
    status.Text = #results .. " kết quả | Trang " .. page .. "/" .. totalPages
end

local function applyFilter()
    results = {}
    local query = string.lower(searchBox.Text)
    for _, item in ipairs(items) do
        local matchMode = mode == "Tất cả"
            or (mode == "Ẩn" and item.hidden)
            or (mode == "Module" and item.class == "ModuleScript")
            or (mode == "Vật phẩm" and item.isItem)
        if matchMode and (query == "" or string.find(string.lower(item.path), query, 1, true)) then
            table.insert(results, item)
        end
    end
    page = 1
    showPage()
    updateLabels()
end

local function scan()
    items = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        table.insert(items, {
            object = obj,
            name = obj.Name,
            class = obj.ClassName,
            path = getPath(obj),
            hidden = isHidden(obj),
            isItem = obj:IsA("Tool") or obj:IsA("Model"),
        })
    end
    applyFilter()
end

for name, modeButton in pairs(modeButtons) do
    modeButton.MouseButton1Click:Connect(function()
        mode = name
        applyFilter()
    end)
end

searchBox.FocusLost:Connect(applyFilter)

espButton.MouseButton1Click:Connect(function()
    espEnabled = not espEnabled
    espButton.Text = espEnabled and "Tên: BẬT" or "Tên: TẮT"
    showPage()
    updateLabels()
end)
refreshButton.MouseButton1Click:Connect(scan)

prevButton.MouseButton1Click:Connect(function()
    page = page - 1
    showPage()
end)

nextButton.MouseButton1Click:Connect(function()
    page = page + 1
    showPage()
end)

closeButton.MouseButton1Click:Connect(function()
    main.Visible = false
    openButton.Visible = true
end)

openButton.MouseButton1Click:Connect(function()
    main.Visible = true
    openButton.Visible = false
end)

scan()
