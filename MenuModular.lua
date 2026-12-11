--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Config = {
	Enabled = false,
	WidthMultiplier = 1.8, -- Hệ số nới rộng vùng canh nhịp (ví dụ trục X)
	HeightMultiplier = 1.0, -- Hệ số nới rộng trục còn lại nếu cần
	ScanInterval = 0.25,
}

-- Lưu kích thước gốc theo từng GuiObject để trả lại khi tắt
local originalSizes: { [GuiObject]: UDim2 } = {}

-- Hàm tìm vùng xanh (thay logic khớp tên/cấu trúc UI thực tế của game)
local function findGreenZone(): GuiObject?
	for _, gui in ipairs(playerGui:GetDescendants()) do
		if gui:IsA("GuiObject") then
			local lowerName = string.lower(gui.Name)
			if string.find(lowerName, "green") or string.find(lowerName, "zone") or string.find(lowerName, "hit") then
				-- Kiểm tra có đang hiển thị trong nhánh GUI đang mở không
				if gui.Visible then
					return gui
				end
			end
		end
	end
	return nil
end

local function applyZoneScale(zone: GuiObject, multX: number, multY: number)
	if not originalSizes[zone] then
		originalSizes[zone] = zone.Size
	end

	local base = originalSizes[zone]
	local newXScale = math.clamp(base.X.Scale * multX, 0.05, 1.0)
	local newXOffset = math.round(base.X.Offset * multX)
	local newYScale = math.clamp(base.Y.Scale * multY, 0.05, 1.0)
	local newYOffset = math.round(base.Y.Offset * multY)

	zone.Size = UDim2.new(newXScale, newXOffset, newYScale, newYOffset)
end

local function restoreAllZones()
	for zone, baseSize in pairs(originalSizes) do
		if zone and zone.Parent then
			zone.Size = baseSize
		end
	end
end

-- Vòng lặp theo dõi khi bật tính năng
local elapsed = 0
RunService.Heartbeat:Connect(function(dt: number)
	if not Config.Enabled then
		return
	end

	elapsed += dt
	if elapsed < Config.ScanInterval then
		return
	end
	elapsed = 0

	local zone = findGreenZone()
	if zone then
		applyZoneScale(zone, Config.WidthMultiplier, Config.HeightMultiplier)
	end
end)

-- Ví dụ hàm bật / tắt để gắn vào nút bấm trên menu UI của bạn
local function setExpandGreenZone(state: boolean)
	Config.Enabled = state
	if not state then
		restoreAllZones()
	end
end

-- Bật thử: setExpandGreenZone(true)
