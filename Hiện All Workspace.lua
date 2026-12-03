local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- Cấu hình tối ưu chống đứng máy
local MAX_LABELS = 150        -- Số nhãn tối đa tạo ra để tránh nặng máy
local MAX_DISTANCE = 80       -- Chỉ hiện rõ khi nhân vật lại gần trong tầm 80 studs
local INCLUDE_FOLDERS = false -- Đổi thành true nếu muốn hiện cả trên Folder
local INCLUDE_PARTS = false   -- Đổi thành true nếu muốn hiện cả trên BasePart (dễ lag map lớn)
local SHOW_FULL_PATH = true -- true: hiện workspace.items.Morse | false: chỉ hiện Morse

local activeEntries = {}
local createdCount = 0

local function getFormattedPath(obj)
	if not SHOW_FULL_PATH then
		return obj.Name
	end
	local path = obj:GetFullName()
	path = string.gsub(path, "^Workspace%.", "workspace.")
	return path
end

local function getAnchorPart(obj)
	if obj:IsA("BasePart") then
		return obj
	end
	if obj:IsA("Model") then
		if obj.PrimaryPart then
			return obj.PrimaryPart
		end
		return obj:FindFirstChildWhichIsA("BasePart", true)
	end
	if obj:IsA("Folder") then
		return obj:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function isTargetObject(obj)
	if obj == workspace.Terrain or obj:IsA("Camera") then
		return false
	end
	if obj:IsA("Model") then
		return true
	end
	if INCLUDE_FOLDERS and obj:IsA("Folder") then
		return true
	end
	if INCLUDE_PARTS and obj:IsA("BasePart") then
		return true
	end
	return false
end

local function attachTag(obj)
	if createdCount >= MAX_LABELS then
		return
	end
	if not isTargetObject(obj) then
		return
	end

	local anchor = getAnchorPart(obj)
	if not anchor then
		return
	end

	-- Tránh gắn trùng
	if anchor:FindFirstChild("WorkspaceNameTag") then
		return
	end

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "WorkspaceNameTag"
	billboard.Adornee = anchor
	billboard.Size = UDim2.new(0, 220, 0, 28)
	billboard.StudsOffset = Vector3.new(0, 3.5, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = MAX_DISTANCE
	billboard.Enabled = false
	billboard.Parent = anchor

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
	label.BackgroundTransparency = 0.25
	label.BorderSizePixel = 0
	label.Text = getFormattedPath(obj)
	label.TextColor3 = obj:IsA("Model") and Color3.fromRGB(255, 225, 110) or Color3.fromRGB(200, 240, 255)
	label.TextStrokeTransparency = 0.2
	label.Font = Enum.Font.Code
	label.TextSize = 12
	label.TextScaled = false
	label.Parent = billboard

	Instance.new("UICorner", label).CornerRadius = UDim.new(0, 5)

	createdCount += 1
	table.insert(activeEntries, {
		billboard = billboard,
		anchor = anchor
	})
end

-- Quét có chia nhịp (mỗi 60 đối tượng nghỉ 1 khung hình) để không khựng khi vào game
task.spawn(function()
	local descendants = workspace:GetDescendants()
	for i, obj in ipairs(descendants) do
		attachTag(obj)
		if createdCount >= MAX_LABELS then
			break
		end
		if i % 60 == 0 then
			task.wait()
		end
	end
end)

-- Hỗ trợ vật phẩm sinh ra (spawn) thêm sau khi vào game
workspace.DescendantAdded:Connect(function(obj)
	if createdCount < MAX_LABELS and isTargetObject(obj) then
		task.delay(0.1, function()
			if obj.Parent then
				attachTag(obj)
			end
		end)
	end
end)

-- Cập nhật bật/tắt theo khoảng cách mỗi ~0.15s để giữ FPS ổn định
local accum = 0
RunService.Heartbeat:Connect(function(dt)
	accum += dt
	if accum < 0.15 then
		return
	end
	accum = 0

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local originPos = root and root.Position or (camera and camera.CFrame.Position)
	if not originPos then
		return
	end

	for i = #activeEntries, 1, -1 do
		local entry = activeEntries[i]
		local anchor = entry.anchor
		local billboard = entry.billboard

		if not anchor or not anchor.Parent or not billboard or not billboard.Parent then
			table.remove(activeEntries, i)
		else
			local dist = (anchor.Position - originPos).Magnitude
			billboard.Enabled = (dist <= MAX_DISTANCE)
		end
	end
end)
