local Players = game:GetService("Players")
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local function isActuallyVisible(obj: Instance): boolean
	if not obj:IsA("GuiObject") or not obj.Visible then
		return false
	end
	local parent = obj.Parent
	while parent and parent ~= playerGui do
		if parent:IsA("GuiObject") and not parent.Visible then
			return false
		end
		parent = parent.Parent
	end
	return true
end

local count = 0
for _, desc in ipairs(playerGui:GetDescendants()) do
	if isActuallyVisible(desc) then
		local gui = desc :: GuiObject
		local absSize = gui.AbsoluteSize
		-- Lọc các khối có kích thước hợp lý như một thanh/vùng trên giao diện
		if absSize.X > 4 and absSize.Y > 4 then
			count += 1
			local bg = gui.BackgroundColor3
			local extra = ""
			if gui:IsA("ImageLabel") or gui:IsA("ImageButton") then
				local ic = gui.ImageColor3
				extra = string.format(" | ImgCol=(%.2f,%.2f,%.2f)", ic.R, ic.G, ic.B)
			end
			print(string.format(
				"[FishingUI] Name=%s | Class=%s | Size=(%.0f,%.0f) | Bg=(%.2f,%.2f,%.2f)%s | Path=%s",
				gui.Name,
				gui.ClassName,
				absSize.X,
				absSize.Y,
				bg.R,
				bg.G,
				bg.B,
				extra,
				gui:GetFullName()
			))
		end
	end
end

print("[FishingUI] Tổng số phần tử đang hiện được quét:", count)
