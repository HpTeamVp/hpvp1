local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local itemsFolder = Workspace:WaitForChild("Items")

-- Tạo giao diện hiển thị danh sách tên
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ItemNamesGui"
screenGui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 250, 0, 300)
frame.Position = UDim2.new(0, 10, 0, 10)
frame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
frame.BackgroundTransparency = 0.2
frame.Parent = screenGui

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 4)
layout.Parent = frame

local function createLabel(text)
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -10, 0, 25)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Font = Enum.Font.SourceSansBold
    label.TextSize = 18
    label.Text = text
    label.Parent = frame
    return label
end

-- Hiển thị tên các đối tượng hiện có
for _, item in ipairs(itemsFolder:GetChildren()) do
    createLabel(item.Name)
end

-- Cập nhật khi có đối tượng được thêm hoặc xóa
itemsFolder.ChildAdded:Connect(function(item)
    createLabel(item.Name)
end)

itemsFolder.ChildRemoved:Connect(function(item)
    for _, child in ipairs(frame:GetChildren()) do
        if child:IsA("TextLabel") and child.Text == item.Name then
            child:Destroy()
            break
        end
    end
end)