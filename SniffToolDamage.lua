-- SNIFFER (hiện trên màn hình, kéo thả - thu nhỏ/phóng to - thoát được): bắt đúng tham số thật mà
-- game gửi lên ToolDamageObject khi bạn tự tay chém 1 phát.
-- Cách dùng: chạy script này, rồi dùng vũ khí chém 1 mob như bình thường (không bật Kill Aura).
-- Kết quả hiện ngay trong khung chữ. Chụp màn hình khung đó rồi gửi lại.

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local remote = RS:WaitForChild("RemoteEvents"):WaitForChild("ToolDamageObject")

-- Dọn bản cũ nếu chạy lại script
local old_gui = Players.LocalPlayer:FindFirstChild("PlayerGui") and Players.LocalPlayer.PlayerGui:FindFirstChild("DbgSniffer")
if old_gui then old_gui:Destroy() end

local function new(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local gui = new("ScreenGui", { Name = "DbgSniffer", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 200 }, Players.LocalPlayer:WaitForChild("PlayerGui"))

local FULL_H = 300
local main = new("Frame", { Size = UDim2.fromOffset(380, FULL_H), Position = UDim2.fromOffset(10, 60), BackgroundColor3 = Color3.fromRGB(20, 20, 24), BorderSizePixel = 0, Active = true }, gui)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, main)

-- Thanh tiêu đề: kéo thả tự do + nút thu nhỏ/phóng to + nút thoát
local bar = new("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Color3.fromRGB(34, 34, 42), BorderSizePixel = 0 }, main)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, bar)
local title = new("TextLabel", {
	Text = "Sniffer: đang chờ bạn chém 1 phát...", Font = Enum.Font.GothamBold, TextSize = 12,
	TextColor3 = Color3.fromRGB(255, 220, 120), BackgroundTransparency = 1, TextWrapped = true,
	Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -92, 1, 0), TextXAlignment = Enum.TextXAlignment.Left,
}, bar)

local function barBtn(txt, x)
	local b = new("TextButton", {
		Text = txt, Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = Color3.new(1, 1, 1),
		BackgroundColor3 = Color3.fromRGB(55, 55, 65), Size = UDim2.fromOffset(26, 22),
		Position = UDim2.new(1, x, 0, 4),
	}, bar)
	new("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
	return b
end
local btnMin = barBtn("—", -62)
local btnClose = barBtn("×", -32)

-- Kéo thả cả khung (chuột + cảm ứng), giới hạn trong màn hình
local dragging, dragStart, startPos
bar.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		dragging, dragStart, startPos = true, i.Position, main.Position
		i.Changed:Connect(function()
			if i.UserInputState == Enum.UserInputState.End then dragging = false end
		end)
	end
end)
UIS.InputChanged:Connect(function(i)
	if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		local d = i.Position - dragStart
		main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	end
end)

-- Thân khung: cuộn được, chứa các dòng kết quả
local body = new("ScrollingFrame", {
	Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 1, -30), BackgroundTransparency = 1,
	BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, main)
new("UIListLayout", { Padding = UDim.new(0, 4) }, body)
new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 4) }, body)

local function addLine(text, color)
	new("TextLabel", {
		Text = text, Font = Enum.Font.Code, TextSize = 13, TextColor3 = color or Color3.new(1, 1, 1),
		TextWrapped = true, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, 0, 0, 0), TextXAlignment = Enum.TextXAlignment.Left,
	}, body)
end

-- Thu nhỏ / phóng to: chỉ ẩn/hiện thân khung, giữ nguyên thanh tiêu đề để còn bấm mở lại
local collapsed = false
btnMin.MouseButton1Click:Connect(function()
	collapsed = not collapsed
	body.Visible = not collapsed
	main.Size = collapsed and UDim2.fromOffset(380, 30) or UDim2.fromOffset(380, FULL_H)
	btnMin.Text = collapsed and "+" or "—"
end)

-- Thoát: đóng hẳn, dọn sạch GUI và gỡ hook
local closed = false
local function closeAll()
	if closed then return end
	closed = true
	gui:Destroy()
end
btnClose.MouseButton1Click:Connect(closeAll)

local callCount = 0
local function dump(args)
	if closed then return end
	callCount += 1
	title.Text = ("Đã bắt %d lần gọi - cuộn xuống xem"):format(callCount)
	addLine(("— Lần %d —"):format(callCount), Color3.fromRGB(120, 200, 255))
	for i, v in ipairs(args) do
		local t = typeof(v)
		local extra = (t == "Instance") and (" (" .. v:GetFullName() .. ")") or ""
		addLine(("[%d] %s = %s%s"):format(i, t, tostring(v), extra))
	end
	if #args == 0 then
		addLine("(không có tham số nào cả)", Color3.fromRGB(255, 120, 120))
	end
end

-- Hook __namecall để bắt đúng lúc game gọi InvokeServer trên remote này.
local old
old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
	local method = getnamecallmethod()
	if self == remote and method == "InvokeServer" then
		dump({ ... })
	end
	return old(self, ...)
end))
