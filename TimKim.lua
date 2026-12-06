--[[ Menu GUI + Chức năng Buff Kim Cương ]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local LP = Players.LocalPlayer

if _G.__MenuCleanup then pcall(_G.__MenuCleanup) end

local connections = {}
local function trackConn(conn)
	table.insert(connections, conn)
	return conn
end

local parentGui = (gethui and gethui()) or LP:WaitForChild("PlayerGui")
local sg = Instance.new("ScreenGui")
sg.Name = "M" .. math.random(1e5, 9e5)
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.DisplayOrder = 100
sg.Parent = parentGui

local BG, ACC = Color3.fromRGB(24, 24, 30), Color3.fromRGB(60, 120, 255)

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function corner(o, radius)
	new("UICorner", { CornerRadius = UDim.new(0, radius or 6) }, o)
end

local win = new("Frame", {
	Size = UDim2.fromOffset(300, 140),
	Position = UDim2.fromOffset(40, 80),
	BackgroundColor3 = BG,
	BorderSizePixel = 0,
}, sg)
corner(win)

local bar = new("Frame", {
	Size = UDim2.new(1, 0, 0, 32),
	BackgroundColor3 = Color3.fromRGB(35, 35, 45),
	BorderSizePixel = 0,
}, win)
corner(bar)

new("TextLabel", {
	Size = UDim2.new(1, -40, 1, 0),
	Position = UDim2.fromOffset(10, 0),
	BackgroundTransparency = 1,
	Text = "Menu",
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left,
}, bar)

local collapse = new("TextButton", {
	Size = UDim2.fromOffset(28, 24),
	Position = UDim2.new(1, -32, 0, 4),
	Text = "–",
	BackgroundColor3 = ACC,
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamBold,
	TextSize = 16,
}, bar)
corner(collapse)

local body = new("Frame", {
	Size = UDim2.new(1, -12, 1, -40),
	Position = UDim2.fromOffset(6, 36),
	BackgroundTransparency = 1,
}, win)

local fullSize = win.Size
trackConn(collapse.MouseButton1Click:Connect(function()
	body.Visible = not body.Visible
	win.Size = body.Visible and fullSize or UDim2.fromOffset(300, 32)
	collapse.Text = body.Visible and "–" or "+"
end))

-- Kéo thả cửa sổ (chuột + cảm ứng)
local dragging, dStart, sPos
local function isPtr(i)
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end

trackConn(bar.InputBegan:Connect(function(i)
	if isPtr(i) then
		dragging, dStart, sPos = true, i.Position, win.Position
	end
end))

trackConn(UIS.InputChanged:Connect(function(i)
	if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		local d = i.Position - dStart
		win.Position = UDim2.new(sPos.X.Scale, sPos.X.Offset + d.X, sPos.Y.Scale, sPos.Y.Offset + d.Y)
	end
end))

trackConn(UIS.InputEnded:Connect(function(i)
	if isPtr(i) then
		dragging = false
	end
end))

---------------------------------------------------------------- Logic: Buff Kim Cương
local buffEnabled = false
local buffCount = 0

local row = new("Frame", {
	Size = UDim2.new(1, 0, 0, 34),
	Position = UDim2.fromOffset(0, 4),
	BackgroundColor3 = Color3.fromRGB(36, 36, 46),
	BorderSizePixel = 0,
}, body)
corner(row)

new("TextLabel", {
	Size = UDim2.new(1, -110, 1, 0),
	Position = UDim2.fromOffset(8, 0),
	BackgroundTransparency = 1,
	Text = "Buff Kim Cương",
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.Gotham,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
}, row)

local statusLbl = new("TextLabel", {
	Size = UDim2.new(1, 0, 0, 24),
	Position = UDim2.fromOffset(4, 44),
	BackgroundTransparency = 1,
	Text = "Trạng thái: OFF | Đã gửi: 0",
	TextColor3 = Color3.fromRGB(200, 200, 210),
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left,
}, body)

local toggleBtn = new("TextButton", {
	Size = UDim2.fromOffset(56, 24),
	Position = UDim2.new(1, -62, 0, 5),
	Text = "OFF",
	BackgroundColor3 = Color3.fromRGB(150, 50, 50),
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamBold,
	TextSize = 12,
}, row)
corner(toggleBtn)

local function setBuffState(state)
	buffEnabled = state
	toggleBtn.Text = buffEnabled and "ON" or "OFF"
	toggleBtn.BackgroundColor3 = buffEnabled and Color3.fromRGB(50, 150, 70) or Color3.fromRGB(150, 50, 50)
	statusLbl.Text = string.format("Trạng thái: %s | Đã gửi: %d", buffEnabled and "ON" or "OFF", buffCount)
end

local function runBuffLoop()
	local arcadeFolder = ReplicatedStorage:FindFirstChild("Arcade")
	local arcadeReport = arcadeFolder and arcadeFolder:FindFirstChild("ArcadeReport")
	if not arcadeReport then
		warn("[Buff Kim Cương] Không tìm thấy ReplicatedStorage.Arcade.ArcadeReport")
		setBuffState(false)
		return
	end

	while buffEnabled do
		buffCount += 1
		pcall(function()
			arcadeReport:FireServer("kills", buffCount, 0)
		end)
		statusLbl.Text = string.format("Trạng thái: ON | Đã gửi: %d", buffCount)
		task.wait()
	end

	setBuffState(false)
end

trackConn(toggleBtn.MouseButton1Click:Connect(function()
	if buffEnabled then
		setBuffState(false)
	else
		setBuffState(true)
		task.spawn(runBuffLoop)
	end
end))

_G.__MenuCleanup = function()
	buffEnabled = false
	for _, conn in ipairs(connections) do
		pcall(function() conn:Disconnect() end)
	end
	table.clear(connections)
	pcall(function() sg:Destroy() end)
	_G.__MenuCleanup = nil
end
