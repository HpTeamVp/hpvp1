local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local GuiService = game:GetService("GuiService")
local LocalPlayer = Players.LocalPlayer

-- Cấu hình
local autoClickEnabled = true -- Đổi thành false để tắt (hoặc nối với Toggle trên UI của bạn)
local clickInterval = 0.12    -- Thời gian nghỉ giữa mỗi lần nhấp (giây)
local onlyWhenRodEquipped = true -- true: chỉ tự nhấp khi đang cầm cần câu ("Rod")

-- Kiểm tra người chơi có đang cầm cần câu không
local function isHoldingFishingRod()
	local char = LocalPlayer.Character
	if not char then
		return false
	end

	local tool = char:FindFirstChildWhichIsA("Tool")
	if tool and tool.Name:lower():find("rod") then
		return true
	end

	-- Trường hợp game lưu item đang cầm dưới dạng Attribute hoặc ObjectValue trên Character/Inventory
	for _, child in ipairs(char:GetChildren()) do
		if child.Name:lower():find("rod") then
			return true
		end
	end

	return false
end

-- Phát hiện dấu hiệu cá cắn câu (UI minigame/thông báo xuất hiện hoặc Prompt/Tool kích hoạt)
local function isFishBiting()
	local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
	if playerGui then
		for _, gui in ipairs(playerGui:GetDescendants()) do
			if gui:IsA("GuiObject") and gui.Visible then
				local n = gui.Name:lower()
				if n:find("reel") or n:find("bite") or n:find("catch") or n:find("minigame") or n:find("fish") then
					-- Bỏ qua icon/nút thường trực nhỏ nếu không liên quan minigame
					if gui.AbsoluteSize.X > 30 and gui.AbsoluteSize.Y > 30 then
						return true
					end
				end
			end
		end
	end
	return false
end

-- Thực hiện 1 cú nhấp (hỗ trợ cả VirtualInputManager và kích hoạt trực tiếp nút/Tool)
local function performClick()
	local char = LocalPlayer.Character
	local tool = char and char:FindFirstChildWhichIsA("Tool")

	-- Cách 1: Kích hoạt Tool trực tiếp nếu có
	if tool and typeof(tool.Activate) == "function" then
		pcall(function()
			tool:Activate()
		end)
	end

	-- Cách 2: Giả lập chạm/nhấp chuột tại giữa màn hình hoặc tâm nút Reel/Catch nếu thấy
	local camera = workspace.CurrentCamera
	local viewportSize = camera and camera.ViewportSize or Vector2.new(800, 600)
	local clickX, clickY = viewportSize.X * 0.5, viewportSize.Y * 0.65

	local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
	if playerGui then
		for _, obj in ipairs(playerGui:GetDescendants()) do
			if (obj:IsA("TextButton") or obj:IsA("ImageButton")) and obj.Visible and obj.Active then
				local n = obj.Name:lower()
				if n:find("reel") or n:find("catch") or n:find("pull") or n:find("tap") then
					local pos = obj.AbsolutePosition
					local size = obj.AbsoluteSize
					clickX = pos.X + size.X * 0.5
					clickY = pos.Y + size.Y * 0.5 + GuiService:GetGuiInset().Y
					break
				end
			end
		end
	end

	if VirtualInputManager then
		pcall(function()
			VirtualInputManager:SendMouseButtonEvent(clickX, clickY, 0, true, game, 1)
			task.wait(0.03)
			VirtualInputManager:SendMouseButtonEvent(clickX, clickY, 0, false, game, 1)
		end)
	end
end

-- Vòng lặp chính
task.spawn(function()
	while autoClickEnabled do
		local canRun = (not onlyWhenRodEquipped) or isHoldingFishingRod()
		if canRun and isFishBiting() then
			performClick()
			task.wait(clickInterval)
		else
			task.wait(0.15)
		end
	end
end)
