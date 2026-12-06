--[[ Menu GUI + Buff Kim Cương + Auto Collect ]]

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
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.DisplayOrder = 999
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
	Size = UDim2.fromOffset(300, 195),
	Position = UDim2.fromOffset(40, 80),
	BackgroundColor3 = BG,
	BorderSizePixel = 0,
	Active = true,
}, sg)
corner(win)

local bar = new("Frame", {
	Size = UDim2.new(1, 0, 0, 32),
	BackgroundColor3 = Color3.fromRGB(35, 35, 45),
	BorderSizePixel = 0,
	Active = true,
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
	Active = true,
}, bar)
corner(collapse)

local body = new("Frame", {
	Size = UDim2.new(1, -12, 1, -40),
	Position = UDim2.fromOffset(6, 36),
	BackgroundTransparency = 1,
}, win)

local fullSize = win.Size
trackConn(collapse.Activated:Connect(function()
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

local function createToggleRow(yPos, labelText)
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, 34),
		Position = UDim2.fromOffset(0, yPos),
		BackgroundColor3 = Color3.fromRGB(36, 36, 46),
		BorderSizePixel = 0,
	}, body)
	corner(row)

	new("TextLabel", {
		Size = UDim2.new(1, -74, 1, 0),
		Position = UDim2.fromOffset(8, 0),
		BackgroundTransparency = 1,
		Text = labelText,
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, row)

	local btn = new("TextButton", {
		Size = UDim2.fromOffset(56, 24),
		Position = UDim2.new(1, -62, 0, 5),
		Text = "OFF",
		BackgroundColor3 = Color3.fromRGB(150, 50, 50),
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		Active = true,
		ZIndex = 5,
	}, row)
	corner(btn)
	return btn
end

local statusLbl = new("TextLabel", {
	Size = UDim2.new(1, 0, 0, 44),
	Position = UDim2.fromOffset(4, 82),
	BackgroundTransparency = 1,
	Text = "Buff Kim Cương: OFF (0)\nAuto Collect: OFF (0)",
	TextColor3 = Color3.fromRGB(200, 200, 210),
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
}, body)

---------------------------------------------------------------- State & Status
local buffEnabled, collectEnabled = false, false
local buffCount, collectCount = 0, 0

local buffBtn = createToggleRow(4, "Buff Kim Cương")
local collectBtn = createToggleRow(42, "Auto Collect")

local function refreshStatus()
	statusLbl.Text = string.format(
		"Buff Kim Cương: %s (%d)\nAuto Collect: %s (%d)",
		buffEnabled and "ON" or "OFF",
		buffCount,
		collectEnabled and "ON" or "OFF",
		collectCount
	)
end

local function setBtnVisual(btn, active)
	btn.Text = active and "ON" or "OFF"
	btn.BackgroundColor3 = active and Color3.fromRGB(50, 150, 70) or Color3.fromRGB(150, 50, 50)
end

local function setBuffEnabled(active)
	buffEnabled = active
	if not active then
		buffCount = 0
	end
	setBtnVisual(buffBtn, buffEnabled)
	refreshStatus()
end

---------------------------------------------------------------- Logic: Buff Kim Cương
local function resolveArcadeReport()
	local arcadeFolder = ReplicatedStorage:FindFirstChild("Arcade")
	return arcadeFolder and arcadeFolder:FindFirstChild("ArcadeReport")
end

local function runBuffLoop()
	while buffEnabled do
		local arcadeReport = resolveArcadeReport()
		if arcadeReport then
			buffCount += 1
			pcall(function()
				arcadeReport:FireServer("kills", buffCount, 0)
			end)
			refreshStatus()
		end
		task.wait(0.05)
	end

	setBuffEnabled(false)
end

---------------------------------------------------------------- Logic: Auto Collect
-- ★ ĐỔI REMOTE NẾU GAME DÙNG TÊN/ĐƯỜNG DẪN KHÁC ★
local function resolvePickupRemote()
	local arcadeFolder = ReplicatedStorage:FindFirstChild("Arcade")
	return (arcadeFolder and arcadeFolder:FindFirstChild("Pickup"))
		or ReplicatedStorage:FindFirstChild("Pickup", true)
end

local function runCollectLoop()
	while collectEnabled do
		local pickupRemote = resolvePickupRemote()
		if pickupRemote then
			collectCount += 1
			pcall(function()
				if pickupRemote:IsA("RemoteEvent") then
					pickupRemote:FireServer("13...-5000000")
				elseif pickupRemote:IsA("RemoteFunction") then
					pickupRemote:InvokeServer("13...-5000000")
				end
			end)
			refreshStatus()
		end
		task.wait(0.05)
	end

	setBtnVisual(collectBtn, false)
	refreshStatus()
end

trackConn(buffBtn.Activated:Connect(function()
	if buffEnabled then
		setBuffEnabled(false)
	else
		buffCount = 0
		setBuffEnabled(true)
		task.spawn(runBuffLoop)
	end
end))

trackConn(collectBtn.Activated:Connect(function()
	collectEnabled = not collectEnabled
	setBtnVisual(collectBtn, collectEnabled)
	refreshStatus()
	if collectEnabled then
		task.spawn(runCollectLoop)
	end
end))

_G.__MenuCleanup = function()
	buffEnabled = false
	collectEnabled = false
	buffCount = 0
	for _, conn in ipairs(connections) do
		pcall(function() conn:Disconnect() end)
	end
	table.clear(connections)
	pcall(function() sg:Destroy() end)
	_G.__MenuCleanup = nil
end
