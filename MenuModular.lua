-- ====================================================================
--     VAPE REBORN GOD HUB v15.0 — GIAO DIỆN TIẾNG VIỆT
-- ====================================================================
local ScreenGui = Instance.new("ScreenGui")
local MainFrame = Instance.new("Frame")
local Sidebar = Instance.new("Frame")
local Logo = Instance.new("TextLabel")
local ContentFrame = Instance.new("Frame")
local CloseBtn = Instance.new("TextButton")
local MainStroke = Instance.new("UIStroke")

ScreenGui.Parent = game:GetService("CoreGui")
ScreenGui.ResetOnSpawn = false

-- GIAO DIỆN: Phong cách cyber tím neon
MainFrame.Name = "VapeGodHubV15"
MainFrame.Parent = ScreenGui
MainFrame.BackgroundColor3 = Color3.fromRGB(10, 8, 16)
MainFrame.Position = UDim2.new(0.2, 0, 0.15, 0)
MainFrame.Size = UDim2.new(0, 560, 0, 420)
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.BorderSizePixel = 0
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)

MainStroke.Parent = MainFrame
MainStroke.Thickness = 2.5
MainStroke.Color = Color3.fromRGB(180, 0, 255)
MainStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

-- THANH BÊN
Sidebar.Name = "Sidebar"
Sidebar.Parent = MainFrame
Sidebar.BackgroundColor3 = Color3.fromRGB(18, 14, 26)
Sidebar.Size = UDim2.new(0, 140, 1, 0)
Sidebar.BorderSizePixel = 0
Instance.new("UICorner", Sidebar).CornerRadius = UDim.new(0, 10)

Logo.Parent = Sidebar
Logo.BackgroundTransparency = 1
Logo.Position = UDim2.new(0, 12, 0, 15)
Logo.Size = UDim2.new(1, -24, 0, 30)
Logo.Text = "🔮 VAPE GOD V15"
Logo.TextColor3 = Color3.fromRGB(255, 0, 180)
Logo.TextSize = 13
Logo.Font = Enum.Font.SourceSansBold
Logo.TextXAlignment = Enum.TextXAlignment.Left

-- NÚT ĐÓNG
CloseBtn.Parent = MainFrame
CloseBtn.BackgroundTransparency = 1
CloseBtn.Position = UDim2.new(1, -35, 0, 10)
CloseBtn.Size = UDim2.new(0, 25, 0, 25)
CloseBtn.Text = "✕"
CloseBtn.TextColor3 = Color3.fromRGB(255, 50, 100)
CloseBtn.TextSize = 18
CloseBtn.Font = Enum.Font.SourceSansBold
CloseBtn.MouseButton1Click:Connect(function() ScreenGui:Destroy() end)

-- KHUNG CHỨA TAB
ContentFrame.Name = "ContentFrame"
ContentFrame.Parent = MainFrame
ContentFrame.BackgroundTransparency = 1
ContentFrame.Position = UDim2.new(0, 150, 0, 45)
ContentFrame.Size = UDim2.new(0, 390, 0, 355)

local tabs = {}
local tabButtons = {}

local function CreateTab(name, order)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, 0, 1, 0)
	scroll.BackgroundTransparency = 1
	scroll.Visible = (order == 1)
	scroll.CanvasSize = UDim2.new(0, 0, 0, 750)
	scroll.ScrollBarThickness = 3
	scroll.ScrollBarImageColor3 = Color3.fromRGB(180, 0, 255)
	scroll.Parent = ContentFrame

	local layout = Instance.new("UIListLayout")
	layout.Parent = scroll
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)

	tabs[name] = scroll

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 125, 0, 36)
	btn.Position = UDim2.new(0, 7, 0, 60 + (order - 1) * 42)
	btn.BackgroundColor3 = (order == 1) and Color3.fromRGB(45, 15, 70) or Color3.fromRGB(24, 16, 34)
	btn.Text = "  " .. name
	btn.TextColor3 = (order == 1) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(150, 150, 160)
	btn.Font = Enum.Font.SourceSansBold
	btn.TextSize = 10
	btn.BorderSizePixel = 0
	btn.TextXAlignment = Enum.TextXAlignment.Left
	btn.Parent = Sidebar
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

	btn.MouseButton1Click:Connect(function()
		for _, t in pairs(tabs) do t.Visible = false end
		for _, b in pairs(tabButtons) do
			b.BackgroundColor3 = Color3.fromRGB(24, 16, 34)
			b.TextColor3 = Color3.fromRGB(160, 150, 160)
		end
		scroll.Visible = true
		btn.BackgroundColor3 = Color3.fromRGB(45, 15, 70)
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	end)

	table.insert(tabButtons, btn)
	return scroll
end

local function AddPremiumToggle(tab, text, isMain, hexColor, callback)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 375, 0, 42)
	frame.BackgroundColor3 = isMain and Color3.fromRGB(55, 12, 75) or Color3.fromRGB(24, 18, 34)
	frame.BorderSizePixel = 0
	frame.Parent = tab
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 6)

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.new(0, 12, 0, 0)
	label.Size = UDim2.new(0, 250, 1, 0)
	label.Text = text
	label.TextColor3 = isMain and Color3.fromRGB(255, 215, 0) or Color3.fromRGB(225, 225, 225)
	label.TextSize = 12
	label.Font = isMain and Enum.Font.SourceSansBold or Enum.Font.SourceSans
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = frame

	local tgl = Instance.new("TextButton")
	tgl.Position = UDim2.new(1, -65, 0, 9)
	tgl.Size = UDim2.new(0, 52, 0, 24)
	tgl.BackgroundColor3 = Color3.fromRGB(45, 32, 60)
	tgl.Text = "TẮT"
	tgl.TextColor3 = Color3.fromRGB(170, 160, 180)
	tgl.Font = Enum.Font.SourceSansBold
	tgl.TextSize = 11
	tgl.Parent = frame
	Instance.new("UICorner", tgl).CornerRadius = UDim.new(0, 4)

	local active = false
	tgl.MouseButton1Click:Connect(function()
		active = not active
		tgl.Text = active and "BẬT" or "TẮT"
		tgl.TextColor3 = active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(170, 160, 180)
		tgl.BackgroundColor3 = active and hexColor or Color3.fromRGB(45, 32, 60)
		callback(active)
	end)
end

-- Nút nhân bản nhanh vật phẩm
local function AddDupeShopItem(tab, itemName, displayName)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 375, 0, 42)
	frame.BackgroundColor3 = Color3.fromRGB(32, 16, 50)
	frame.BorderSizePixel = 0
	frame.Parent = tab
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 6)

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.new(0, 12, 0, 0)
	label.Size = UDim2.new(0, 240, 1, 0)
	label.Text = "🌀 Nhân bản: " .. displayName
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextSize = 12
	label.Font = Enum.Font.SourceSansBold
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = frame

	local btn = Instance.new("TextButton")
	btn.Position = UDim2.new(1, -78, 0, 9)
	btn.Size = UDim2.new(0, 68, 0, 24)
	btn.BackgroundColor3 = Color3.fromRGB(0, 180, 255)
	btn.Text = "NHÂN BẢN"
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.SourceSansBold
	btn.TextSize = 10
	btn.Parent = frame
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)

	btn.MouseButton1Click:Connect(function()
		pcall(function()
			local lp = game.Players.LocalPlayer
			-- Cách 1: Nếu có sẵn trong túi đồ hoặc nhân vật thì nhân bản
			local hasItem = lp.Backpack:FindFirstChild(itemName) or lp.Character:FindFirstChild(itemName)
			if hasItem then
				hasItem:Clone().Parent = lp.Backpack
			else
				-- Cách 2: Kích hoạt TouchTransmitter khớp tên trên bản đồ
				for _, object in pairs(workspace:GetDescendants()) do
					if object:IsA("TouchTransmitter") and object.Parent and object.Parent.Name:lower():match(itemName:lower()) then
						firetouchinterest(lp.Character.HumanoidRootPart, object.Parent, 0)
						firetouchinterest(lp.Character.HumanoidRootPart, object.Parent, 1)
					end
				end
			end
		end)
	end)
end

-- KHỞI TẠO 4 TAB
local tab1 = CreateTab("🔥 COMBO & TIỆN ÍCH", 1)
local tab2 = CreateTab("⚙️ DI CHUYỂN", 2)
local tab3 = CreateTab("👁️ HÌNH ẢNH MÔI TRƯỜNG", 3)
local tab4 = CreateTab("🌀 NHÂN BẢN ĐỒ", 4)

-- TRẠNG THÁI TOÀN CỤC
_G.PremSpeed = false; _G.PremHeal = false; _G.PremAura = false; _G.PremStamina = false
_G.PremInfJump = false; _G.PremNoClip = false; _G.PremFly = false; _G.PremClickTP = false
_G.PremESP = false; _G.PremBright = false; _G.PremNoFog = false; _G.PremChest = false
_G.PremAntiTrap = false; _G.PremHighJump = false; _G.PremAntiRagdoll = false

-- ĐỒNG BỘ TỐC ĐỘ, HỒI MÁU, BAY VÀ CHỐNG NGÃ
local LP = game.Players.LocalPlayer
task.spawn(function()
	while true do
		task.wait(0.05)
		pcall(function()
			local char = LP.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				if _G.PremSpeed then hum.WalkSpeed = 70 end
				if _G.PremHeal and hum.Health < hum.MaxHealth then hum.Health = hum.MaxHealth end
				if _G.PremHighJump then hum.JumpPower = 110 end

				if _G.PremAntiRagdoll then
					hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
					hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
					if hum:GetState() == Enum.HumanoidStateType.Ragdoll or hum:GetState() == Enum.HumanoidStateType.FallingDown then
						hum:ChangeState(Enum.HumanoidStateType.GettingUp)
					end
				end
			end
			if _G.PremFly and char and char:FindFirstChild("HumanoidRootPart") then
				char.HumanoidRootPart.Velocity = Vector3.new(0, 1, 0)
			end
		end)
	end
end)

-- ==================== TRANG 1: COMBO & TIỆN ÍCH ====================
AddPremiumToggle(tab1, "👑 KÍCH HOẠT CHẾ ĐỘ GHOST COMBO", true, Color3.fromRGB(180, 0, 255), function(s)
	_G.PremSpeed = s; _G.PremHeal = s; _G.PremAura = s; _G.PremStamina = s; _G.PremNoFog = s; _G.PremAntiRagdoll = s
end)

AddPremiumToggle(tab1, "⚔️ Đánh Lan Tự Động (Dọn quái rừng)", false, Color3.fromRGB(240, 40, 40), function(s)
	_G.PremAura = s
	task.spawn(function()
		while _G.PremAura do
			task.wait(0.15)
			pcall(function()
				local myHrp = LP.Character.HumanoidRootPart
				for _, mob in pairs(workspace:GetChildren()) do
					if mob:IsA("Model") and mob:FindFirstChild("Humanoid") and mob.Name ~= LP.Name then
						if mob:FindFirstChild("HumanoidRootPart") and (myHrp.Position - mob.HumanoidRootPart.Position).Magnitude < 25 then
							local weapon = LP.Character:FindFirstChildOfClass("Tool")
							if weapon then weapon:Activate() end
						end
					end
				end
			end)
		end
	end)
end)

AddPremiumToggle(tab1, "🩹 Hồi Máu Siêu Tốc", false, Color3.fromRGB(40, 190, 40), function(s)
	_G.PremHeal = s
end)

AddPremiumToggle(tab1, "🏃 Thể Lực Vô Hạn (Không tụt stamina)", false, Color3.fromRGB(0, 190, 160), function(s)
	_G.PremStamina = s
	task.spawn(function()
		while _G.PremStamina do
			task.wait(0.2)
			pcall(function()
				local stam = LP.Character:FindFirstChild("Stamina") or LP:FindFirstChild("Stamina")
				if stam then stam.Value = 100 end
			end)
		end
	end)
end)

-- ==================== TRANG 2: DI CHUYỂN ====================
AddPremiumToggle(tab2, "⚡ Chạy Siêu Nhanh (Tốc độ di chuyển)", false, Color3.fromRGB(0, 130, 240), function(s)
	_G.PremSpeed = s
	if not s then pcall(function() LP.Character.Humanoid.WalkSpeed = 16 end) end
end)

AddPremiumToggle(tab2, "🦘 Nhảy Siêu Cao (Lực nhảy)", false, Color3.fromRGB(0, 130, 240), function(s)
	_G.PremHighJump = s
	if not s then pcall(function() LP.Character.Humanoid.JumpPower = 50 end) end
end)

AddPremiumToggle(tab2, "🛸 Nhảy Vô Hạn Trên Không", false, Color3.fromRGB(0, 130, 240), function(s)
	_G.PremInfJump = s
end)

game:GetService("UserInputService").JumpRequest:Connect(function()
	if _G.PremInfJump then pcall(function() LP.Character.Humanoid:ChangeState("Jumping") end) end
end)

AddPremiumToggle(tab2, "🤸 Chống Ngã / Ragdoll", false, Color3.fromRGB(150, 0, 220), function(s)
	_G.PremAntiRagdoll = s
end)

AddPremiumToggle(tab2, "👻 Đi Xuyên Vật Thể (NoClip)", false, Color3.fromRGB(240, 120, 0), function(s)
	_G.PremNoClip = s
	task.spawn(function()
		while _G.PremNoClip do
			task.wait(0.1)
			pcall(function()
				for _, part in pairs(LP.Character:GetChildren()) do
					if part:IsA("BasePart") then part.CanCollide = false end
				end
			end)
		end
	end)
end)

AddPremiumToggle(tab2, "🦅 Bật Chế Độ Bay (Fly)", false, Color3.fromRGB(255, 0, 200), function(s)
	_G.PremFly = s
end)

AddPremiumToggle(tab2, "📍 Ctrl + Click Dịch Chuyển Tức Thời", false, Color3.fromRGB(240, 120, 0), function(s)
	_G.PremClickTP = s
end)

game:GetService("UserInputService").InputBegan:Connect(function(inp, proc)
	if _G.PremClickTP and inp.UserInputType == Enum.UserInputType.MouseButton1 and game:GetService("UserInputService"):IsKeyDown(Enum.KeyCode.LeftControl) then
		pcall(function()
			local mouse = LP:GetMouse()
			if mouse and LP.Character and LP.Character:FindFirstChild("HumanoidRootPart") then
				LP.Character.HumanoidRootPart.CFrame = CFrame.new(mouse.Hit.p + Vector3.new(0, 4, 0))
			end
		end)
	end
end)

-- ==================== TRANG 3: HÌNH ẢNH MÔI TRƯỜNG ====================
AddPremiumToggle(tab3, "👁️ Làm Sáng Viền Quái & Vật Phẩm (ESP)", false, Color3.fromRGB(180, 0, 255), function(s)
	_G.PremESP = s
	if s then
		task.spawn(function()
			while _G.PremESP do
				task.wait(2)
				pcall(function()
					for _, obj in pairs(workspace:GetDescendants()) do
						if obj:IsA("Model") and obj.Name ~= LP.Name and (obj:FindFirstChild("Humanoid") or obj:IsA("Tool")) then
							if not obj:FindFirstChildOfClass("Highlight") then
								local hl = Instance.new("Highlight", obj)
								hl.FillColor = obj:FindFirstChild("Humanoid") and Color3.fromRGB(255, 0, 50) or Color3.fromRGB(0, 255, 100)
								hl.FillTransparency = 0.5
							end
						end
					end
				end)
			end
		end)
	else
		pcall(function()
			for _, obj in pairs(workspace:GetDescendants()) do
				if obj:IsA("Highlight") then obj:Destroy() end
			end
		end)
	end
end)

AddPremiumToggle(tab3, "☀️ Xóa Bóng Tối (Ban Ngày Sáng Rõ)", false, Color3.fromRGB(180, 0, 255), function(s)
	pcall(function()
		game:GetService("Lighting").Ambient = s and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(70, 70, 70)
		game:GetService("Lighting").Brightness = s and 3 or 1
	end)
end)

AddPremiumToggle(tab3, "🌫️ Xóa Sương Mù Hoàn Toàn", false, Color3.fromRGB(255, 0, 150), function(s)
	_G.PremNoFog = s
	task.spawn(function()
		while _G.PremNoFog do
			task.wait(1)
			pcall(function() game:GetService("Lighting").FogEnd = 999999 end)
		end
	end)
end)

AddPremiumToggle(tab3, "🔓 Tự Mở Rương / Tương Tác Nhanh", false, Color3.fromRGB(0, 200, 240), function(s)
	_G.PremChest = s
	task.spawn(function()
		while _G.PremChest do
			task.wait(0.4)
			pcall(function()
				for _, prompt in pairs(workspace:GetDescendants()) do
					if prompt:IsA("ProximityPrompt") then fireproximityprompt(prompt) end
				end
			end)
		end
	end)
end)

AddPremiumToggle(tab3, "🪤 Phá Hủy Bẫy Trong Rừng", false, Color3.fromRGB(255, 50, 50), function(s)
	_G.PremAntiTrap = s
	task.spawn(function()
		while _G.PremAntiTrap do
			task.wait(0.5)
			pcall(function()
				for _, v in pairs(workspace:GetDescendants()) do
					if v.Name:lower():match("trap") or v.Name:lower():match("bear") then v:Destroy() end
				end
			end)
		end
	end)
end)

-- ==================== TRANG 4: NHÂN BẢN ĐỒ ====================
-- CÔNG CỤ
AddDupeShopItem(tab4, "Axe", "Rìu đốn gỗ")
AddDupeShopItem(tab4, "Pickaxe", "Cuốc đá")
AddDupeShopItem(tab4, "Sword", "Kiếm chiến đấu")
AddDupeShopItem(tab4, "Flashlight", "Đèn pin")
AddDupeShopItem(tab4, "Compass", "La bàn định hướng")

-- VẬT LIỆU
AddDupeShopItem(tab4, "Wood", "Gỗ")
AddDupeShopItem(tab4, "Stone", "Đá quý")
AddDupeShopItem(tab4, "Iron", "Quặng sắt")
AddDupeShopItem(tab4, "Match", "Diêm thợ săn")
AddDupeShopItem(tab4, "Coal", "Than củi")

-- ĐỒ ĂN & Y TẾ
AddDupeShopItem(tab4, "Apple", "Táo")
AddDupeShopItem(tab4, "Meat", "Thịt")
AddDupeShopItem(tab4, "Water", "Nước")
AddDupeShopItem(tab4, "Bandage", "Băng gạc")
AddDupeShopItem(tab4, "Medkit", "Hộp cứu thương")
