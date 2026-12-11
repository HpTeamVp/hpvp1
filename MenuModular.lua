local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local GuiService = game:GetService("GuiService")
local LocalPlayer = Players.LocalPlayer

local autoReelEnabled = true
local isHoldingReel = false

-- Tìm nút có chữ "Cuộn" trên màn hình
local function findCuonButton()
	local pg = LocalPlayer:FindFirstChild("PlayerGui")
	if not pg then return nil end

	for _, obj in ipairs(pg:GetDescendants()) do
		if obj:IsA("TextButton") or obj:IsA("ImageButton") then
			if obj.Visible and obj.AbsoluteSize.X > 10 and obj.AbsoluteSize.Y > 10 then
				if obj.Name:lower():find("cuon") or obj.Name:lower():find("reel") then
					return obj
				end
				if obj:IsA("TextButton") and obj.Text:lower():find("cuộn") then
					return obj
				end
			end
		end
	end
	return nil
end

-- Ép giữ hoặc nhả nút Cuộn
local function setReelHold(hold)
	if isHoldingReel == hold then return end
	isHoldingReel = hold

	local btn = findCuonButton()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(800, 600)

	local x, y = vp.X * 0.56, vp.Y * 0.68
	if btn then
		local inset = GuiService:GetGuiInset()
		x = btn.AbsolutePosition.X + btn.AbsoluteSize.X * 0.5
		y = btn.AbsolutePosition.Y + btn.AbsoluteSize.Y * 0.5 + inset.Y
	end

	if VirtualInputManager then
		pcall(function()
			VirtualInputManager:SendMouseButtonEvent(x, y, 0, hold, game, 1)
		end)
	end
end

-- Dò vùng sáng (vùng kéo) và vạch mục tiêu trên thanh dọc bên trái
local function getBarPositions()
	local pg = LocalPlayer:FindFirstChild("PlayerGui")
	if not pg then return nil, nil end

	local candidates = {}
	for _, gui in ipairs(pg:GetDescendants()) do
		if gui:IsA("GuiObject") and gui.Visible then
			-- Thanh dọc thường cao hơn rộng rõ rệt
			if gui.AbsoluteSize.Y > gui.AbsoluteSize.X * 1.6 and gui.AbsoluteSize.Y > 80 then
				table.insert(candidates, gui)
			end
		end
	end

	-- Sắp xếp từ trái sang phải, lấy thanh dọc đầu tiên (thanh điều khiển vùng sáng)
	table.sort(candidates, function(a, b)
		return a.AbsolutePosition.X < b.AbsolutePosition.X
	end)

	local leftBar = candidates[1]
	if not leftBar then return nil, nil end

	local zoneCenterY = nil
	local targetCenterY = nil

	for _, child in ipairs(leftBar:GetDescendants()) do
		if child:IsA("GuiObject") and child.Visible and child.AbsoluteSize.Y > 4 then
			local cy = child.AbsolutePosition.Y + child.AbsoluteSize.Y * 0.5
			local n = child.Name:lower()
			-- Vùng sáng/vùng bắt thường có kích thước vừa hoặc tên zone/bar/green/safe
			if n:find("zone") or n:find("safe") or n:find("catch") or n:find("bar") then
				zoneCenterY = cy
			elseif n:find("fish") or n:find("target") or n:find("marker") or n:find("icon") then
				targetCenterY = cy
			elseif child.AbsoluteSize.Y >= 20 and not zoneCenterY then
				zoneCenterY = cy
			elseif child.AbsoluteSize.Y < 20 and not targetCenterY then
				targetCenterY = cy
			end
		end
	end

	return zoneCenterY, targetCenterY
end

task.spawn(function()
	while autoReelEnabled do
		local zoneY, targetY = getBarPositions()
		if zoneY and targetY then
			-- Lưu ý: trục Y trên màn hình tính từ trên xuống dưới (Y nhỏ = ở trên, Y lớn = ở dưới)
			if targetY < zoneY - 6 then
				setReelHold(true)  -- Đưa vùng sáng lên trên
			elseif targetY > zoneY + 6 then
				setReelHold(false) -- Thả cho vùng sáng rơi xuống dưới
			end
		else
			setReelHold(false)
		end
		RunService.RenderStepped:Wait()
	end
	setReelHold(false)
end)
