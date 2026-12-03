local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local MAX_LABELS = 120
local MAX_DISTANCE = 60
local INCLUDE_PARTS = true -- Bật true để bắt được cả củi rời là Part/MeshPart

local taggedObjects = {}
local createdCount = 0

local function getFormattedPath(obj)
	local path = obj:GetFullName()
	path = string.gsub(path, "^Workspace%.", "workspace.")
	return path
end

local function shouldSkip(obj)
	if obj == workspace.Terrain or obj:IsA("Camera") then
		return true
	end
	-- Bỏ qua Foliage để không tốn hết suất nhãn vào đá/cây trang trí
	local fullName = obj:GetFullName()
	if string.find(fullName, "Foliage", 1, true) then
		return true
	end
	return false
end

local function getAnchorPart(obj)
	if obj:IsA("BasePart") then
		return obj
	end
	if obj:IsA("Model") then
		return obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
	end
	if obj:IsA("Folder") then
		return obj:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function isValidTarget(obj)
	if shouldSkip(obj) then
		return false
	end
	if obj:IsA("Model") or obj:IsA("Folder") then
		return true
	end
	if INCLUDE_PARTS and obj:IsA("BasePart") then
		return true
	end
	return false
end

local function createTagFor(obj, anchor)
	if createdCount >= MAX_LABELS or taggedObjects[obj] then
		return
	end
	if anchor:FindFirstChild("WorkspaceNameTag") then
		return
	end

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "WorkspaceNameTag"
	billboard.Adornee = anchor
	billboard.Size = UDim2.new(0, 240, 0, 26)
	billboard.StudsOffset = Vector3.new(0, 3, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = MAX_DISTANCE
	billboard.Parent = anchor

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
	label.BackgroundTransparency = 0.2
	label.BorderSizePixel = 0
	label.Text = getFormattedPath(obj)
	label.TextColor3 = obj:IsA("Model") and Color3.fromRGB(255, 225, 110) or Color3.fromRGB(160, 245, 180)
	label.TextStrokeTransparency = 0.2
	label.Font = Enum.Font.Code
	label.TextSize = 11
	label.Parent = billboard

	Instance.new("UICorner", label).CornerRadius = UDim.new(0, 5)

	taggedObjects[obj] = billboard
	createdCount += 1
end

-- Quét định kỳ các vật thể trong tầm MAX_DISTANCE quanh nhân vật
task.spawn(function()
	while true do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local origin = root and root.Position or (camera and camera.CFrame.Position)

		if origin and createdCount < MAX_LABELS then
			local candidates = {}

			for _, obj in ipairs(workspace:GetDescendants()) do
				if not taggedObjects[obj] and isValidTarget(obj) then
					local anchor = getAnchorPart(obj)
					if anchor then
						local dist = (anchor.Position - origin).Magnitude
						if dist <= MAX_DISTANCE then
							table.insert(candidates, {
								obj = obj,
								anchor = anchor,
								dist = dist
							})
						end
					end
				end
			end

			-- Ưu tiên vật gần nhân vật nhất trước (như đống củi trước mặt)
			table.sort(candidates, function(a, b)
				return a.dist < b.dist
			end)

			for i, item in ipairs(candidates) do
				if createdCount >= MAX_LABELS then
					break
				end
				createTagFor(item.obj, item.anchor)
				if i % 25 == 0 then
					task.wait()
				end
			end
		end

		task.wait(1.5)
	end
end)
