local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer

-- Remote Event (dùng FindFirstChild để không bị treo nếu chưa có)
local remoteFolder = ReplicatedStorage:FindFirstChild("RemoteEvents")
local confirmCatchEvent = remoteFolder and remoteFolder:FindFirstChild("ConfirmCatchItem")

-- States & Settings
local instantCatchToggle = false
local instantCatchRadius = 50
local fishNameTarget = "Fish"

-- Vòng lặp tự động bắt cá
local function autoCatchFish()
	while instantCatchToggle do
		local character = LocalPlayer.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		local itemsFolder = Workspace:FindFirstChild("Items")

		if hrp and itemsFolder and confirmCatchEvent then
			for _, fish in ipairs(itemsFolder:GetChildren()) do
				if fish.Name == fishNameTarget then
					local part = fish:IsA("BasePart") and fish or fish:FindFirstChildWhichIsA("BasePart")
					if part and (part.Position - hrp.Position).Magnitude <= instantCatchRadius then
						pcall(function()
							confirmCatchEvent:FireServer(fish)
						end)
					end
				end
			end
		end
		task.wait(0.3)
	end
end

-- Dọn UI cũ nếu chạy lại script
local parentGui = (pcall(function() return CoreGui.Name end) and CoreGui) or LocalPlayer:WaitForChild("PlayerGui")
if parentGui:FindFirstChild("AutoCatchFishGui") then
	parentGui.AutoCatchFishGui:Destroy()
end

-- Tạo giao diện đơn giản
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AutoCatchFishGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = parentGui

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.fromOffset(230, 155)
MainFrame.Position = UDim2.new(0.5, -115, 0.35, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Parent = ScreenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = MainFrame

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(70, 70, 82)
stroke.Thickness = 1
stroke.Parent = MainFrame

-- Kéo thả khung UI (hỗ trợ cả cảm ứng và chuột)
local dragging = false
local dragInput, dragStart, startPos

MainFrame.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = MainFrame.Position

		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
			end
		end)
	end
end)

MainFrame.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		dragInput = input
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if input == dragInput and dragging then
		local delta = input.Position - dragStart
		MainFrame.Position = UDim2.new(
			startPos.X.Scale,
			startPos.X.Offset + delta.X,
			startPos.Y.Scale,
			startPos.Y.Offset + delta.Y
		)
	end
end)

-- Tiêu đề
local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -36, 0, 30)
TitleLabel.Position = UDim2.fromOffset(10, 4)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = "Auto Catch Fish"
TitleLabel.TextColor3 = Color3.fromRGB(245, 245, 250)
TitleLabel.TextSize = 15
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.Parent = MainFrame

-- Nút đóng/mở nhanh (thu gọn thành nút nhỏ)
local ToggleGuiBtn = Instance.new("TextButton")
ToggleGuiBtn.Size = UDim2.fromOffset(26, 26)
ToggleGuiBtn.Position = UDim2.new(1, -32, 0, 6)
ToggleGuiBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
ToggleGuiBtn.Text = "-"
ToggleGuiBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleGuiBtn.TextSize = 16
ToggleGuiBtn.Font = Enum.Font.GothamBold
ToggleGuiBtn.Parent = MainFrame

local toggleGuiCorner = Instance.new("UICorner")
toggleGuiCorner.CornerRadius = UDim.new(0, 6)
toggleGuiCorner.Parent = ToggleGuiBtn

local ContentFrame = Instance.new("Frame")
ContentFrame.Size = UDim2.new(1, -20, 1, -40)
ContentFrame.Position = UDim2.fromOffset(10, 36)
ContentFrame.BackgroundTransparency = 1
ContentFrame.Parent = MainFrame

local minimized = false
ToggleGuiBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	ContentFrame.Visible = not minimized
	ToggleGuiBtn.Text = minimized and "+" or "-"
	MainFrame.Size = minimized and UDim2.fromOffset(230, 38) or UDim2.fromOffset(230, 155)
end)

-- Nút Bật/Tắt Auto Catch
local CatchBtn = Instance.new("TextButton")
CatchBtn.Size = UDim2.new(1, 0, 0, 36)
CatchBtn.Position = UDim2.fromOffset(0, 0)
CatchBtn.BackgroundColor3 = Color3.fromRGB(180, 55, 55)
CatchBtn.Text = "Auto Catch: OFF"
CatchBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CatchBtn.TextSize = 14
CatchBtn.Font = Enum.Font.GothamBold
CatchBtn.Parent = ContentFrame

local catchBtnCorner = Instance.new("UICorner")
catchBtnCorner.CornerRadius = UDim.new(0, 6)
catchBtnCorner.Parent = CatchBtn

CatchBtn.MouseButton1Click:Connect(function()
	instantCatchToggle = not instantCatchToggle
	if instantCatchToggle then
		CatchBtn.BackgroundColor3 = Color3.fromRGB(45, 155, 85)
		CatchBtn.Text = "Auto Catch: ON"
		task.spawn(autoCatchFish)
	else
		CatchBtn.BackgroundColor3 = Color3.fromRGB(180, 55, 55)
		CatchBtn.Text = "Auto Catch: OFF"
	end
end)

-- Chỉnh bán kính bằng nút - / + (dễ bấm trên màn hình điện thoại)
local RadiusLabel = Instance.new("TextLabel")
RadiusLabel.Size = UDim2.new(1, 0, 0, 22)
RadiusLabel.Position = UDim2.fromOffset(0, 44)
RadiusLabel.BackgroundTransparency = 1
RadiusLabel.Text = "Radius: " .. tostring(instantCatchRadius)
RadiusLabel.TextColor3 = Color3.fromRGB(210, 210, 220)
RadiusLabel.TextSize = 13
RadiusLabel.Font = Enum.Font.Gotham
RadiusLabel.Parent = ContentFrame

local MinusBtn = Instance.new("TextButton")
MinusBtn.Size = UDim2.new(0.48, 0, 0, 30)
MinusBtn.Position = UDim2.fromOffset(0, 70)
MinusBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 62)
MinusBtn.Text = "- 10"
MinusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
MinusBtn.TextSize = 13
MinusBtn.Font = Enum.Font.GothamBold
MinusBtn.Parent = ContentFrame

local PlusBtn = Instance.new("TextButton")
PlusBtn.Size = UDim2.new(0.48, 0, 0, 30)
PlusBtn.Position = UDim2.new(0.52, 0, 0, 70)
PlusBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 62)
PlusBtn.Text = "+ 10"
PlusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
PlusBtn.TextSize = 13
PlusBtn.Font = Enum.Font.GothamBold
PlusBtn.Parent = ContentFrame

for _, btn in ipairs({ MinusBtn, PlusBtn }) do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = btn
end

local function updateRadius(delta)
	instantCatchRadius = math.clamp(instantCatchRadius + delta, 10, 200)
	RadiusLabel.Text = "Radius: " .. tostring(instantCatchRadius)
end

MinusBtn.MouseButton1Click:Connect(function()
	updateRadius(-10)
end)

PlusBtn.MouseButton1Click:Connect(function()
	updateRadius(10)
end)
