-- SNIFFER: in ra đúng tham số thật mà game gửi lên ToolDamageObject khi bạn tự tay chém 1 phát.
-- Chạy script này TRƯỚC, sau đó dùng rìu "Old Axe" chém 1 con mob như bình thường (không bật
-- Kill Aura), rồi mở Output (F9) để xem dòng [Sniffer] in ra toàn bộ tham số thật.

local RS = game:GetService("ReplicatedStorage")
local remote = RS:WaitForChild("RemoteEvents"):WaitForChild("ToolDamageObject")

local function dump(args)
	print("================= [Sniffer] ToolDamageObject:InvokeServer =================")
	for i, v in ipairs(args) do
		local t = typeof(v)
		local extra = ""
		if t == "Instance" then
			extra = " | FullName: " .. v:GetFullName()
		elseif t == "table" then
			extra = " | (bảng, xem bên dưới nếu cần bung chi tiết)"
		end
		print(("  [%d] %s = %s%s"):format(i, t, tostring(v), extra))
	end
	print("============================================================================")
end

-- Hook __namecall để bắt đúng lúc game gọi InvokeServer trên remote này.
-- Dùng các hàm chuẩn UNC (hookmetamethod/getnamecallmethod/newcclosure) mà Delta hỗ trợ.
local old
old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
	local method = getnamecallmethod()
	if self == remote and method == "InvokeServer" then
		local args = { ... }
		dump(args)
	end
	return old(self, ...)
end))

print("[Sniffer] Đã gắn xong. Giờ hãy tự tay chém 1 mob bằng Old Axe để xem tham số thật.")
