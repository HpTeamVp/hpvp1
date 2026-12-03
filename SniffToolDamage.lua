-- SNIFFER (bản hiện trên màn hình, không cần Output/F9): bắt đúng tham số thật mà game gửi lên
-- ToolDamageObject khi bạn tự tay chém 1 phát.
-- Cách dùng: chạy script này, rồi dùng "Old Axe" chém 1 mob như bình thường (không bật Kill Aura).
-- Kết quả hiện ngay trong khung chữ góc trên màn hình. Chụp màn hình khung đó rồi gửi lại.

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local remote = RS:WaitForChild("RemoteEvents"):WaitForChild("ToolDamageObject")

local gui = Instance.new("ScreenGui")
gui.Name = "DbgSniffer"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 200
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local box = Instance.new("ScrollingFrame")
box.Size = UDim2.fromOffset(360, 260)
box.Position = UDim2.fromOffset(10, 60)
box.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
box.BackgroundTransparency = 0.1
box.BorderSizePixel = 0
box.ScrollBarThickness = 4
box.CanvasSize = UDim2.new()
box.AutomaticCanvasSize = Enum.AutomaticSize.Y
box.Parent = gui
local corner = Instance.new("UICorner", box)
corner.CornerRadius = UDim.new(0, 8)

local layout = Instance.new("UIListLayout", box)
layout.Padding = UDim.new(0, 4)

local title = Instance.new("TextLabel")
title.Text = "Đang chờ bạn chém 1 phát..."
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextColor3 = Color3.fromRGB(255, 220, 120)
title.TextWrapped = true
title.BackgroundTransparency = 1
title.Size = UDim2.new(1, -12, 0, 20)
title.Position = UDim2.fromOffset(6, 4)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = box

local function addLine(text, color)
	local lbl = Instance.new("TextLabel")
	lbl.Text = text
	lbl.Font = Enum.Font.Code
	lbl.TextSize = 13
	lbl.TextColor3 = color or Color3.new(1, 1, 1)
	lbl.TextWrapped = true
	lbl.BackgroundTransparency = 1
	lbl.AutomaticSize = Enum.AutomaticSize.Y
	lbl.Size = UDim2.new(1, -12, 0, 0)
	lbl.Position = UDim2.fromOffset(6, 0)
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = box
end

local callCount = 0
local function dump(args)
	callCount += 1
	title.Text = ("Đã bắt được %d lần gọi - cuộn xuống xem chi tiết"):format(callCount)
	addLine(("— Lần %d —"):format(callCount), Color3.fromRGB(120, 200, 255))
	for i, v in ipairs(args) do
		local t = typeof(v)
		local extra = ""
		if t == "Instance" then
			extra = " (" .. v:GetFullName() .. ")"
		end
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
		local args = { ... }
		dump(args)
	end
	return old(self, ...)
end))
