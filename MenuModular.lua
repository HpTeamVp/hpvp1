local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local confirmCatchEvent = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("ConfirmCatchItem")

local instantCatchToggle = false
local instantCatchRadius = 50 -- Bán kính bắt cá (có thể sửa số này từ 10 - 200)

-- Vòng lặp Auto Câu Cá
local function autoCatchFish()
	while instantCatchToggle do
		local character = LocalPlayer.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if hrp then
			local itemsFolder = Workspace:FindFirstChild("Items")
			if itemsFolder then
				for _, fish in ipairs(itemsFolder:GetChildren()) do
					if fish.Name == "Fish" then
						local part = fish:IsA("BasePart") and fish or fish:FindFirstChildWhichIsA("BasePart")
						if part and (part.Position - hrp.Position).Magnitude <= instantCatchRadius then
							pcall(function()
								confirmCatchEvent:FireServer(fish)
							end)
						end
					end
				end
			end
		end
		task.wait(0.3)
	end
end

-- Xóa GUI cũ nếu chạy lại script
local guiParent = (gethui and gethui()) or CoreGui
local oldGui = guiParent:FindFirstChild("AutoFishFloatingUI")
if oldGui then
	oldGui:Destroy()
end

-- Tạo nút nổi ON / OFF
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AutoFishFloatingUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = guiParent

local toggleBtn = Instance.new("TextButton")
toggleBtn.Name = "ToggleBtn"
toggleBtn.Size = UDim2.fromOffset(145, 44)
toggleBtn.Position = UDim2.new(0.5, -72, 0.15, 0)
toggleBtn.BackgroundColor3 = Color3.fromRGB(190, 45, 45)
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 14
toggleBtn.Text = "Auto Cá: OFF"
toggleBtn.AutoButtonColor = false
toggleBtn.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = toggleBtn

local stroke = Instance.new("UIStroke")
stroke.Thickness = 2
stroke.Color = Color3.fromRGB(255, 255, 255)
stroke.Transparency = 0.5
stroke.Parent = toggleBtn

-- Hỗ trợ kéo thả nút trên cả điện thoại và PC
local dragging = false
local dragMoved = false
local dragStart, startPos

toggleBtn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragMoved = false
		dragStart = input.Position
		startPos = toggleBtn.Position

		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
			end
		end)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - dragStart
		if delta.Magnitude > 6 then
			dragMoved = true
		end
		toggleBtn.Position = UDim2.new(
			startPos.X.Scale,
			startPos.X.Offset + delta.X,
			startPos.Y.Scale,
			startPos.Y.Offset + delta.Y
		)
	end
end)

-- Bấm nút để bật / tắt (không kích hoạt nhầm khi đang kéo)
toggleBtn.Activated:Connect(function()
	if dragMoved then
		dragMoved = false
		return
	end

	instantCatchToggle = not instantCatchToggle
	if instantCatchToggle then
		toggleBtn.Text = "Auto Cá: ON"
		toggleBtn.BackgroundColor3 = Color3.fromRGB(40, 175, 85)
		task.spawn(autoCatchFish)
	else
		toggleBtn.Text = "Auto Cá: OFF"
		toggleBtn.BackgroundColor3 = Color3.fromRGB(190, 45, 45)
	end
end)
