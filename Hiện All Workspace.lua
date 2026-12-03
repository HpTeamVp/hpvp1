local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Xóa GUI cũ nếu bị trùng
if playerGui:FindFirstChild("WorkspaceInspectorGui") then
	playerGui.WorkspaceInspectorGui:Destroy()
end

-- 1. TẠO SCREEN GUI
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "WorkspaceInspectorGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- 2. KHUNG CHÍNH (MAIN FRAME)
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 420, 0, 350)
mainFrame.Position = UDim2.new(0.02, 0, 0.2, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true -- Cho phép kéo thả menu bằng chuột
mainFrame.Parent = screenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 8)
mainCorner.Parent = mainFrame

-- 3. THANH TIÊU ĐỀ (TOP BAR)
local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.Size = UDim2.new(1, 0, 0, 35)
topBar.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
topBar.BorderSizePixel = 0
topBar.Parent = mainFrame

local topCorner = Instance.new("UICorner")
topCorner.CornerRadius = UDim.new(0, 8)
topCorner.Parent = topBar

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

-- Nút Làm mới (Refresh)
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

-- Nút Thu nhỏ / Phóng to (- / +)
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

-- 4. KHUNG NỘI DUNG (CONTENT FRAME)
local contentFrame = Instance.new("Frame")
contentFrame.Name = "Content"
contentFrame.Size = UDim2.new(1, 0, 1, -35)
contentFrame.Position = UDim2.new(0, 0, 0, 35)
contentFrame.BackgroundTransparency = 1
contentFrame.Parent = mainFrame

-- Ô tìm kiếm (Search Box)
local searchBox = Instance.new("TextBox")
searchBox.Size = UDim2.new(1, -20, 0, 30)
searchBox.Position = UDim2.new(0, 10, 0, 8)
searchBox.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
searchBox.PlaceholderText = "Gõ tên vật phẩm để tìm (vd: Morse)..."
searchBox.Text = ""
searchBox.TextColor3 = Color3.fromRGB(255, 255, 255)
searchBox.Font = Enum.Font.Gotham
searchBox.TextSize = 13
searchBox.ClearTextOnFocus = false
searchBox.Parent = contentFrame
Instance.new("UICorner", searchBox).CornerRadius = UDim.new(0, 6)

-- Ô hiển thị đường dẫn để dễ bôi đen Copy (trong trường hợp chơi trên Studio không hỗ trợ setclipboard)
local copyBox = Instance.new("TextBox")
copyBox.Size = UDim2.new(1, -20, 0, 28)
copyBox.Position = UDim2.new(0, 10, 0, 44)
copyBox.BackgroundColor3 = Color3.fromRGB(40, 60, 45)
copyBox.Text = "Bấm vào vật phẩm bên dưới để hiện đường dẫn..."
copyBox.TextColor3 = Color3.fromRGB(150, 255, 150)
copyBox.Font = Enum.Font.Code
copyBox.TextSize = 12
copyBox.TextEditable = false
copyBox.ClearTextOnFocus = false
copyBox.Parent = contentFrame
Instance.new("UICorner", copyBox).CornerRadius = UDim.new(0, 6)

-- Danh sách cuộn (ScrollingFrame)
local scrollFrame = Instance.new("ScrollingFrame")
scrollFrame.Size = UDim2.new(1, -20, 1, -88)
scrollFrame.Position = UDim2.new(0, 10, 0, 78)
scrollFrame.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
scrollFrame.BorderSizePixel = 0
scrollFrame.ScrollBarThickness = 6
scrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
scrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
scrollFrame.Parent = contentFrame
Instance.new("UICorner", scrollFrame).CornerRadius = UDim.new(0, 6)

local uiList = Instance.new("UIListLayout")
uiList.Padding = UDim.new(0, 4)
uiList.SortOrder = Enum.SortOrder.LayoutOrder
uiList.Parent = scrollFrame

-- 5. LOGIC CHỨC NĂNG

-- Hàm định dạng đường dẫn chuẩn (vd: workspace.items.Morse)
local function getFormattedPath(obj)
	local path = obj:GetFullName()
	-- Đổi "Workspace." ở đầu thành chữ thường "workspace."
	path = string.gsub(path, "^Workspace%.", "workspace.")
	return path
end

-- Hàm tải danh sách vật phẩm
local function loadWorkspaceItems(filterText)
	-- Xóa danh sách cũ
	for _, child in ipairs(scrollFrame:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end

	filterText = string.lower(filterText or "")

	for _, obj in ipairs(workspace:GetDescendants()) do
		-- Bỏ qua Terrain và Camera cho đỡ rối
		if obj ~= workspace.Terrain and not obj:IsA("Camera") then
			-- Lọc chỉ hiện Model, Folder, Part, MeshPart (bạn có thể xóa điều kiện if này nếu muốn hiện tất cả)
			if obj:IsA("Model") or obj:IsA("Folder") or obj:IsA("BasePart") then
				local fullPath = getFormattedPath(obj)
				
				-- Kiểm tra từ khóa tìm kiếm
				if filterText == "" or string.find(string.lower(fullPath), filterText, 1, true) then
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

					-- Sự kiện khi bấm vào 1 dòng
					itemBtn.MouseButton1Click:Connect(function()
						copyBox.Text = fullPath
						copyBox:CaptureFocus()
						copyBox.SelectionStart = 1
						copyBox.CursorPosition = #fullPath + 1
						
						-- Hỗ trợ tự động copy nếu chạy trên môi trường có setclipboard
						if setclipboard then
							pcall(function() setclipboard(fullPath) end)
						end
					end)
				end
			end
		end
	end
end

-- Xử lý nút Thu nhỏ / Phóng to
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

-- Xử lý nút Refresh và Ô tìm kiếm
refreshBtn.MouseButton1Click:Connect(function()
	loadWorkspaceItems(searchBox.Text)
end)

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	loadWorkspaceItems(searchBox.Text)
end)

-- Chạy lần đầu khi mở game
loadWorkspaceItems("")
