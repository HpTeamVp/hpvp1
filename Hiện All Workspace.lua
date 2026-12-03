local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

if playerGui:FindFirstChild("OutWorkspaceFinderGui") then
	playerGui.OutWorkspaceFinderGui:Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "OutWorkspaceFinderGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

local box = Instance.new("TextLabel")
box.Size = UDim2.new(0, 360, 0, 140)
box.Position = UDim2.new(0.02, 0, 0.35, 0)
box.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
box.BackgroundTransparency = 0.15
box.TextColor3 = Color3.fromRGB(160, 255, 170)
box.TextXAlignment = Enum.TextXAlignment.Left
box.TextYAlignment = Enum.TextYAlignment.Top
box.Font = Enum.Font.Code
box.TextSize = 11
box.TextWrapped = true
box.Text = "Đang dò..."
box.Parent = screenGui
Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)

local function getRootPos()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return root and root.Position
end

task.spawn(function()
	while true do
		local rootPos = getRootPos()
		local found = {}

		-- 1. Kiểm tra các BasePart/Model gần nhân vật trong bán kính 15 studs (kể cả trong Camera)
		if rootPos then
			for _, obj in ipairs(workspace:GetDescendants()) do
				if obj:IsA("BasePart") and obj ~= workspace.Terrain then
					local char = player.Character
					if not char or not obj:IsDescendantOf(char) then
						local dist = (obj.Position - rootPos).Magnitude
						if dist <= 15 then
							local parentName = obj.Parent and obj.Parent:GetFullName() or obj:GetFullName()
							table.insert(found, string.format("%.1f stud | %s (%s)", dist, parentName, obj.Name))
						end
					end
				end
			end
		end

		-- 2. Kiểm tra nhanh tên liên quan lửa trại / củi / đá trong ReplicatedStorage
		for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
			local lower = string.lower(obj.Name)
			if string.find(lower, "fire", 1, true)
				or string.find(lower, "camp", 1, true)
				or string.find(lower, "log", 1, true)
				or string.find(lower, "wood", 1, true) then
				table.insert(found, "[RS] " .. obj:GetFullName())
			end
		end

		if #found == 0 then
			box.Text = "Không thấy vật thể nào trong 15 studs hoặc tên khớp ở ReplicatedStorage."
		else
			-- Lấy tối đa 6 dòng dễ đọc nhất
			local lines = {}
			for i = 1, math.min(#found, 6) do
				table.insert(lines, found[i])
			end
			box.Text = table.concat(lines, "\n")
		end

		task.wait(1.5)
	end
end)
