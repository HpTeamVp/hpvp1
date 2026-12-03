local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

if playerGui:FindFirstChild("WorkspaceInspectorGui") then
	playerGui.WorkspaceInspectorGui:Destroy()
end

-- Cấu hình tối ưu chống lag/đứng máy
local MAX_ITEMS_PER_LOAD = 300 -- Giới hạn số dòng tạo mỗi lần để tránh đơ GUI
local INCLUDE_PARTS = false    -- Đổi thành true nếu bắt buộc muốn hiện cả Part (có thể gây lag trên map lớn)

-- 1. SCREEN GUI
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "WorkspaceInspectorGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- 2. MAIN FRAME
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 420, 0, 350)
mainFrame.Position = UDim2.new(0.02, 0, 0.2, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Parent = screenGui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 8)

-- 3. TOP BAR
local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.Size = UDim2.new(1, 0, 0, 35)
topBar.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
topBar.BorderSizePixel = 0
topBar.Parent = mainFrame
Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 8)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -120, 1, 0)
titleLabel.Position = UDim2.new(0, 10, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "Workspace Explorer (Click để Copy)"
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 13
titleLabel.Parent = topBar

local refreshBtn = Instance.new("TextButton")
refreshBtn.Size = UDim2.new(0, 55, 0, 25)
refreshBtn.Position = UDim2.new(1, -95, 0.5, -12.5)
refreshBtn.BackgroundColor3 = Color3.fromRGB(0, 140, 220)
refreshBtn.Text = "Refresh"
refreshBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
refreshBtn.Font = Enum.Font.GothamBold
refreshBtn.TextSize = 12
refreshBtn.Parent = topBar
Instance.new("UICorner", refreshBtn).CornerRadius = UDim.new(0, 5)

local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(0, 28, 0, 25)
toggleBtn.Position = UDim2.new(1, -33, 0.5, -12.5)
toggleBtn.BackgroundColor3 = Color3.fromRGB(220, 70, 70)
toggleBtn.Text = "-"
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 16
toggleBtn.Parent = topBar
Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(0, 5)

-- 4. CONTENT FRAME
local contentFrame = Instance.new("Frame")
contentFrame.Name = "Content"
contentFrame.Size = UDim2.new(1, 0, 1, -35)
contentFrame.Position = UDim2.new(0, 0, 0, 35)
contentFrame.BackgroundTransparency = 1
contentFrame.Parent = mainFrame

local searchBox = Instance.new("TextBox")
searchBox.Size = UDim2.new(1, -20, 0, 30)
searchBox.Position = UDim2.new(0, 10, 0, 8)
searchBox.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
searchBox.PlaceholderText = "Gõ tên để lọc (vd: Morse)..."
searchBox.Text = ""
searchBox.TextColor3 = Color3.fromRGB(255, 255, 255)
searchBox.Font = Enum.Font.Gotham
searchBox.TextSize = 13
searchBox.ClearTextOnFocus = false
searchBox.Parent = contentFrame
Instance.new("UICorner", searchBox).CornerRadius = UDim.new(0, 6)

local copyBox = Instance.new("TextBox")
copyBox.Size = UDim2.new(1, -20, 0, 28)
copyBox.Position = UDim2.new(0, 10, 0, 44)
copyBox.BackgroundColor3 = Color3.fromRGB(40, 60, 45)
copyBox.Text = "Bấm vào dòng bên dưới để lấy đường dẫn..."
copyBox.TextColor3 = Color3.fromRGB(150, 255, 150)
copyBox.Font = Enum.Font.Code
copyBox.TextSize = 12
copyBox.TextEditable = false
copyBox.ClearTextOnFocus = false
copyBox.Parent = contentFrame
Instance.new("UICorner", copyBox).CornerRadius = UDim.new(0, 6)

local scrollFrame = Instance.new("ScrollingFrame")
scrollFrame.Size = UDim2.new(1, -20, 1, -88)
scrollFrame.Position = UDim2.new(0, 10, 0, 78)
scrollFrame.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
scrollFrame.BorderSizePixel = 0
scrollFrame.ScrollBarThickness = 6
scrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
scrollFrame.Parent = contentFrame
Instance.new("UICorner", scrollFrame).CornerRadius = UDim.new(0, 6)

local uiList = Instance.new("UIListLayout")
uiList.Padding = UDim.new(0, 4)
uiList.SortOrder = Enum.SortOrder.LayoutOrder
uiList.Parent = scrollFrame

-- Cập nhật CanvasSize thủ công mượt hơn AutomaticCanvasSize trên danh sách lớn
uiList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	scrollFrame.CanvasSize = UDim2.new(0, 0, 0, uiList.AbsoluteContentSize.Y + 8)
end)

-- 5. LOGIC TẢI DANH SÁCH
local loadToken = 0

local function getFormattedPath(obj)
	local path = obj:GetFullName()
	path = string.gsub(path, "^Workspace%.", "workspace.")
	return path
end

local function isValidTarget(obj)
	if obj == workspace.Terrain or obj:IsA("Camera") then
		return false
	end
	if obj:IsA("Model") or obj:IsA("Folder") then
		return true
	end
	if INCLUDE_PARTS and obj:IsA("BasePart") then
		return true
	end
	return false
end

local function clearButtons()
	for _, child in ipairs(scrollFrame:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
end

local function loadWorkspaceItems(filterText)
	loadToken += 1
	local currentToken = loadToken

	clearButtons()
	filterText = string.lower(filterText or "")
	copyBox.Text = "Đang tải danh sách..."

	task.spawn(function()
		local descendants = workspace:GetDescendants()
		local createdCount = 0

		for _, obj in ipairs(descendants) do
			if currentToken ~= loadToken then
				return
			end

			if isValidTarget(obj) then
				local fullPath = getFormattedPath(obj)
				if filterText == "" or string.find(string.lower(fullPath), filterText, 1, true) then
					createdCount += 1
					if createdCount > MAX_ITEMS_PER_LOAD then
						copyBox.Text = "Hiện tối đa " .. MAX_ITEMS_PER_LOAD .. " mục. Hãy gõ tên để lọc chính xác hơn!"
						break
					end

					local itemBtn = Instance.new("TextButton")
					itemBtn.Size = UDim2.new(1, -10, 0, 26)
					itemBtn.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
					itemBtn.Text = "  [" .. obj.ClassName .. "] " .. fullPath
					itemBtn.TextColor3 = obj:IsA("Model") and Color3.fromRGB(255, 220, 100) or Color3.fromRGB(220, 220, 220)
					itemBtn.TextXAlignment = Enum.TextXAlignment.Left
					itemBtn.Font = Enum.Font.Code
					itemBtn.TextSize = 12
					itemBtn.Parent = scrollFrame
					Instance.new("UICorner", itemBtn).CornerRadius = UDim.new(0, 4)

					itemBtn.MouseButton1Click:Connect(function()
						copyBox.Text = fullPath
						copyBox:CaptureFocus()
						copyBox.SelectionStart = 1
						copyBox.CursorPosition = #fullPath + 1
						if setclipboard then
							pcall(function() setclipboard(fullPath) end)
						end
					end)

					-- Nhường khung hình sau mỗi 40 nút để tránh đứng máy
					if createdCount % 40 == 0 then
						task.wait()
					end
				end
			end
		end

		if currentToken == loadToken and createdCount <= MAX_ITEMS_PER_LOAD then
			copyBox.Text = "Đã tải " .. createdCount .. " mục. Bấm dòng bất kỳ để copy."
		end
	end)
end

-- Thu nhỏ / Phóng to
local isMinimized = false
toggleBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	if isMinimized then
		contentFrame.Visible = false
		mainFrame.Size = UDim2.new(0, 420, 0, 35)
		toggleBtn.Text = "+"
		toggleBtn.BackgroundColor3 = Color3.fromRGB(70, 180, 90)
	else
		contentFrame.Visible = true
		mainFrame.Size = UDim2.new(0, 420, 0, 350)
		toggleBtn.Text = "-"
		toggleBtn.BackgroundColor3 = Color3.fromRGB(220, 70, 70)
	end
end)

-- Làm mới và Tìm kiếm (có delay nhẹ khi gõ để không tải liên tục từng ký tự)
refreshBtn.MouseButton1Click:Connect(function()
	loadWorkspaceItems(searchBox.Text)
end)

local searchDebounce = 0
searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	searchDebounce += 1
	local currentDebounce = searchDebounce
	task.delay(0.2, function()
		if currentDebounce == searchDebounce then
			loadWorkspaceItems(searchBox.Text)
		end
	end)
end)

-- Khởi động ở trạng thái thu gọn cho an toàn, bấm "+" để mở danh sách
isMinimized = true
contentFrame.Visible = false
mainFrame.Size = UDim2.new(0, 420, 0, 35)
toggleBtn.Text = "+"
toggleBtn.BackgroundColor3 = Color3.fromRGB(70, 180, 90)
