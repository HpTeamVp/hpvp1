local Workspace = game:GetService("Workspace")

local function isHidden(obj)
    if obj:IsA("BasePart") then
        return obj.Transparency >= 1
    elseif obj:IsA("GuiObject") then
        return not obj.Visible
    end
    return false
end

print("===== DANH SÁCH TOÀN BỘ ĐỐI TƯỢNG TRONG WORKSPACE =====")

for _, obj in ipairs(Workspace:GetDescendants()) do
    local hiddenTag = isHidden(obj) and " [ẨN]" or ""
    local idText = ""

    -- UniqueId có sẵn trên Roblox mới; dùng pcall để tránh lỗi trên bản cũ
    local ok, uid = pcall(function()
        return obj.UniqueId
    end)
    if ok and uid then
        idText = " | ID: " .. tostring(uid)
    end

    print(string.format("%s | Class: %s%s%s | Path: %s",
        obj.Name,
        obj.ClassName,
        idText,
        hiddenTag,
        obj:GetFullName()
    ))
end

print("===== TỔNG SỐ: " .. #Workspace:GetDescendants() .. " đối tượng =====")