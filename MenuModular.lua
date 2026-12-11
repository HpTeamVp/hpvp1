local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")

local function dumpContainer(root: Instance?, label: string, maxLines: number)
	if not root then
		warn(label .. ": không tìm thấy")
		return
	end

	local totalGui = 0
	local printed = 0

	for _, obj in ipairs(root:GetDescendants()) do
		if obj:IsA("GuiObject") then
			totalGui += 1
			local n = string.lower(obj.Name)
			local isRelevant = obj.Visible
				or string.find(n, "fish")
				or string.find(n, "rod")
				or string.find(n, "reel")
				or string.find(n, "bar")
				or string.find(n, "green")
				or string.find(n, "zone")
				or string.find(n, "minigame")

			if isRelevant and printed < maxLines then
				printed += 1
				print(string.format(
					"[%s] %s (%s) | Visible=%s | Size=(%.0f,%.0f)",
					label,
					obj.Name,
					obj.ClassName,
					tostring(obj.Visible),
					obj.AbsoluteSize.X,
					obj.AbsoluteSize.Y
				))
			end
		end
	end

	print(string.format("[%s] Tổng GuiObject=%d | Đã in=%d", label, totalGui, printed))
end

dumpContainer(playerGui, "PlayerGui", 60)

pcall(function()
	dumpContainer(CoreGui, "CoreGui", 40)
end)

-- Kiểm tra BillboardGui / SurfaceGui gắn trong workspace
local worldGuiCount = 0
for _, obj in ipairs(workspace:GetDescendants()) do
	if obj:IsA("BillboardGui") or obj:IsA("SurfaceGui") then
		worldGuiCount += 1
		if worldGuiCount <= 20 then
			print(string.format("[WorldGui] %s (%s) | Enabled=%s", obj:GetFullName(), obj.ClassName, tostring(obj.Enabled)))
		end
	end
end
print("[WorldGui] Tổng số found:", worldGuiCount)
