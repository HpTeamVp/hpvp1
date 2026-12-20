-- Delta / Luau: Hiện tên trực tiếp trên vật phẩm trong Workspace (BillboardGui)

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local TAG_NAME = "__DeltaNameESP"
local FOLDER_NAME = "__DeltaNameESP_Container"

-- Cấu hình
local CONFIG = {
	OnlyHidden = true,          -- true: chỉ hiện vật phẩm đang ẩn/trong suốt; false: hiện tất cả
	MaxDistance = 400,          -- khoảng cách tối đa (studs) để giảm lag
	MaxLabels = 150,            -- giới hạn số nhãn cùng lúc
	RefreshInterval = 1.5,      -- chu kỳ quét lại workspace (giây)
	ShowDistance = true,        -- hiển thị thêm khoảng cách (m/studs)
	TextColor = Color3.fromRGB(255, 230, 90),
	StrokeColor = Color3.fromRGB(0, 0, 0),
}

-- Tạo thư mục chứa GUI tập trung (dễ dọn dẹp)
local container = Workspace:FindFirstChild(FOLDER_NAME)
if not container then
	container = Instance.new("Folder")
	container.Name = FOLDER_NAME
	container.Parent = Workspace
end

local tracked = {} -- [Instance] = { gui = BillboardGui, adornee = BasePart, label = TextLabel }

local function isPlayerCharacter(inst)
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		if char and (inst == char or inst:IsDescendantOf(char)) then
			return true
		end
	end
	return false
end

local function getPrimaryPart(inst)
	if inst:IsA("BasePart") then
		return inst
	elseif inst:IsA("Model") then
		if inst.PrimaryPart then
			return inst.PrimaryPart
		end
		return inst:FindFirstChildWhichIsA("BasePart", true)
	elseif inst:IsA("Tool") then
		local handle = inst:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") then
			return handle
		end
		return inst:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function isItemHidden(inst)
	if inst:IsA("BasePart") then
		return inst.Transparency >= 0.6 or inst.LocalTransparencyModifier >= 0.6
	end
	local parts = inst:GetDescendants()
	local total, hiddenCount = 0, 0
	for _, p in ipairs(parts) do
		if p:IsA("BasePart") then
			total += 1
			if p.Transparency >= 0.6 then
				hiddenCount += 1
			end
		end
	end
	return total > 0 and hiddenCount == total
end

local function createLabelFor(target, adornee)
	if tracked[target] then
		return
	end

	local gui = Instance.new("BillboardGui")
	gui.Name = TAG_NAME
	gui.Adornee = adornee
	gui.AlwaysOnTop = true
	gui.Size = UDim2.new(0, 180, 0, 36)
	gui.StudsOffset = Vector3.new(0, (adornee.Size.Y * 0.5) + 1.5, 0)
	gui.MaxDistance = CONFIG.MaxDistance
	gui.Parent = container

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, 0, 1, 0)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.TextColor3 = CONFIG.TextColor
	label.TextStrokeColor3 = CONFIG.StrokeColor
	label.TextStrokeTransparency = 0.15
	label.TextWrapped = true
	label.Parent = gui

	tracked[target] = {
		gui = gui,
		adornee = adornee,
		label = label,
	}
end

local function cleanupInvalid()
	for target, data in pairs(tracked) do
		if not target.Parent or not data.adornee or not data.adornee.Parent then
			if data.gui then
				data.gui:Destroy()
			end
			tracked[target] = nil
		end
	end
end

local function scanWorkspace()
	cleanupInvalid()

	local count = 0
	for _, data in pairs(tracked) do
		count += 1
	end

	for _, obj in ipairs(Workspace:GetDescendants()) do
		if count >= CONFIG.MaxLabels then
			break
		end

		if obj == container or obj:IsDescendantOf(container) then
			continue
		end

		if isPlayerCharacter(obj) then
			continue
		end

		local isCandidate = obj:IsA("Tool") or obj:IsA("Model") or obj:IsA("BasePart")
		if not isCandidate then
			continue
		end

		-- Tránh gắn trùng cho cả Model lẫn từng Part bên trong nếu Model đã có nhãn
		if obj:IsA("BasePart") and obj.Parent and tracked[obj.Parent] then
			continue
		end

		if CONFIG.OnlyHidden and not isItemHidden(obj) then
			continue
		end

		local adornee = getPrimaryPart(obj)
		if adornee and not tracked[obj] then
			createLabelFor(obj, adornee)
			count += 1
		end
	end
end

-- Cập nhật nội dung tên + khoảng cách
local accScan = 0
RunService.RenderStepped:Connect(function(dt)
	accScan += dt
	if accScan >= CONFIG.RefreshInterval then
		accScan = 0
		pcall(scanWorkspace)
	end

	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local origin = root and root.Position or Workspace.CurrentCamera.CFrame.Position

	for target, data in pairs(tracked) do
		local adornee = data.adornee
		if adornee and adornee.Parent and data.gui.Parent then
			local dist = (adornee.Position - origin).Magnitude
			if dist <= CONFIG.MaxDistance then
				data.gui.Enabled = true
				if CONFIG.ShowDistance then
					data.label.Text = string.format("%s [%d]", target.Name, math.floor(dist))
				else
					data.label.Text = target.Name
				end
			else
				data.gui.Enabled = false
			end
		end
	end
end)

-- Quét ngay lần đầu
pcall(scanWorkspace)
