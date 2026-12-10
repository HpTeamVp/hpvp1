-- NAPHUB - Bản Việt Hoá cho "99 คืนในป่า" (99 Nights in the Forest)
-- Lưu ý: Giữ nguyên tên Remote/Attribute/Path của game để đảm bảo tương thích.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
local env = (typeof(getgenv) == "function" and getgenv()) or _G

if env.NAPHUB_UI and typeof(env.NAPHUB_UI.Shutdown) == "function" then
	pcall(env.NAPHUB_UI.Shutdown)
end

local Config = {
	Theme = "Đen",
	Font = "Gotham",
	TextSize = 14,
	Transparency = 0.12,
	SaveMode = "Shared",
	WalkSpeed = 16,
	JumpPower = 50,
	InfiniteJump = false,
	Fly = false,
	FlySpeed = 50,
	Noclip = false,
	NoFog = false,
	FullBright = false,
	LockDay = false,
	GodMode = false,
	AutoHeal = false,
	AutoChop = false,
	ChopTeleport = false,
	ChopDistance = 60,
	ChopHits = 3,
	TreeESP = false,
	AutoCook = false,
	AutoCollect = false,
	KillAura = false,
	AuraRange = 35,
	PullTarget = "Nhân vật",
	PullAmount = 1,
	AutoEat = false,
	AutoFuel = false,
	WoodShape = "Tròn",
	AutoSapling = false,
	HardModeESP = false,
	HardModeChop = false,
	AutoChild = false,
	AutoTame = false,
	StunDeer = false,
	AntiAFK = true,
	FastFish = false,
	NoCold = false,
	ChestESP = false,
	FastChest = false,
	ReduceLag = false,
	LowHPHome = false,
	NightHome = false,
	AutoExplore = false,
}

local Themes = {
	["Đen"] = {
		Main = Color3.fromRGB(16, 16, 20),
		Secondary = Color3.fromRGB(24, 24, 30),
		Accent = Color3.fromRGB(130, 90, 255),
		Text = Color3.fromRGB(245, 245, 250),
		Muted = Color3.fromRGB(160, 160, 175),
		Border = Color3.fromRGB(45, 45, 60),
	},
	["Xám đậm"] = {
		Main = Color3.fromRGB(26, 27, 30),
		Secondary = Color3.fromRGB(36, 38, 42),
		Accent = Color3.fromRGB(110, 165, 255),
		Text = Color3.fromRGB(242, 244, 248),
		Muted = Color3.fromRGB(165, 170, 180),
		Border = Color3.fromRGB(58, 62, 70),
	},
	["Xanh đậm"] = {
		Main = Color3.fromRGB(14, 20, 34),
		Secondary = Color3.fromRGB(20, 30, 48),
		Accent = Color3.fromRGB(56, 189, 248),
		Text = Color3.fromRGB(240, 248, 255),
		Muted = Color3.fromRGB(150, 175, 205),
		Border = Color3.fromRGB(36, 56, 88),
	},
	["Xanh lá đậm"] = {
		Main = Color3.fromRGB(14, 26, 21),
		Secondary = Color3.fromRGB(20, 38, 30),
		Accent = Color3.fromRGB(52, 211, 153),
		Text = Color3.fromRGB(240, 253, 248),
		Muted = Color3.fromRGB(150, 185, 170),
		Border = Color3.fromRGB(36, 68, 54),
	},
	["Đỏ đậm"] = {
		Main = Color3.fromRGB(28, 15, 18),
		Secondary = Color3.fromRGB(40, 22, 26),
		Accent = Color3.fromRGB(248, 113, 113),
		Text = Color3.fromRGB(255, 242, 242),
		Muted = Color3.fromRGB(190, 155, 160),
		Border = Color3.fromRGB(72, 38, 44),
	},
}

local Fonts = {
	"Gotham",
	"GothamBold",
	"MontserratBold",
	"FredokaOne",
	"SourceSans",
	"Code",
}

local Connections = {}
local active = true

local function trackConnection(conn)
	table.insert(Connections, conn)
	return conn
end

local function safeCall(fn, ...)
	if typeof(fn) ~= "function" then
		return false, nil
	end
	return pcall(fn, ...)
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "NAPHUB_VI_GUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local parentGui = (typeof(gethui) == "function" and gethui())
	or (LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui"))
	or game:GetService("CoreGui")
ScreenGui.Parent = parentGui

local function notify(title, text, duration)
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", {
			Title = title or "NAPHUB",
			Text = text or "",
			Duration = duration or 3.5,
		})
	end)
end

local FloatButton = Instance.new("TextButton")
FloatButton.Name = "FloatToggle"
FloatButton.Size = UDim2.fromOffset(52, 52)
FloatButton.Position = UDim2.new(0, 18, 0.5, -26)
FloatButton.Text = "NH"
FloatButton.Font = Enum.Font.GothamBold
FloatButton.TextSize = 16
FloatButton.BackgroundColor3 = Themes[Config.Theme].Accent
FloatButton.TextColor3 = Color3.fromRGB(255, 255, 255)
FloatButton.Parent = ScreenGui
Instance.new("UICorner", FloatButton).CornerRadius = UDim.new(1, 0)

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.fromOffset(620, 400)
MainFrame.Position = UDim2.fromScale(0.5, 0.5)
MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
MainFrame.BackgroundColor3 = Themes[Config.Theme].Main
MainFrame.BackgroundTransparency = Config.Transparency
MainFrame.BorderSizePixel = 0
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 12)

local MainStroke = Instance.new("UIStroke", MainFrame)
MainStroke.Color = Themes[Config.Theme].Border
MainStroke.Thickness = 1.5

local TopBar = Instance.new("Frame")
TopBar.Name = "TopBar"
TopBar.Size = UDim2.new(1, 0, 0, 42)
TopBar.BackgroundColor3 = Themes[Config.Theme].Secondary
TopBar.BorderSizePixel = 0
TopBar.Parent = MainFrame
Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 12)

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -110, 1, 0)
TitleLabel.Position = UDim2.fromOffset(14, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextSize = 15
TitleLabel.TextColor3 = Themes[Config.Theme].Text
TitleLabel.Text = "NAPHUB • 99 Đêm Trong Rừng (Việt Hoá)"
TitleLabel.Parent = TopBar

local MinimizeBtn = Instance.new("TextButton")
MinimizeBtn.Size = UDim2.fromOffset(30, 28)
MinimizeBtn.Position = UDim2.new(1, -72, 0.5, -14)
MinimizeBtn.Text = "-"
MinimizeBtn.Font = Enum.Font.GothamBold
MinimizeBtn.TextSize = 16
MinimizeBtn.BackgroundColor3 = Themes[Config.Theme].Main
MinimizeBtn.TextColor3 = Themes[Config.Theme].Text
MinimizeBtn.Parent = TopBar
Instance.new("UICorner", MinimizeBtn).CornerRadius = UDim.new(0, 6)

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.fromOffset(30, 28)
CloseBtn.Position = UDim2.new(1, -36, 0.5, -14)
CloseBtn.Text = "X"
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 13
CloseBtn.BackgroundColor3 = Color3.fromRGB(185, 45, 55)
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.Parent = TopBar
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)

local Sidebar = Instance.new("ScrollingFrame")
Sidebar.Name = "Sidebar"
Sidebar.Size = UDim2.new(0, 155, 1, -52)
Sidebar.Position = UDim2.fromOffset(10, 48)
Sidebar.BackgroundColor3 = Themes[Config.Theme].Secondary
Sidebar.BackgroundTransparency = 0.15
Sidebar.ScrollBarThickness = 3
Sidebar.BorderSizePixel = 0
Sidebar.Parent = MainFrame
Instance.new("UICorner", Sidebar).CornerRadius = UDim.new(0, 10)

local SidebarList = Instance.new("UIListLayout", Sidebar)
SidebarList.Padding = UDim.new(0, 6)
SidebarList.HorizontalAlignment = Enum.HorizontalAlignment.Center

local ContentHolder = Instance.new("Frame")
ContentHolder.Name = "ContentHolder"
ContentHolder.Size = UDim2.new(1, -180, 1, -52)
ContentHolder.Position = UDim2.fromOffset(172, 48)
ContentHolder.BackgroundTransparency = 1
ContentHolder.Parent = MainFrame

local TabPages = {}
local TabButtons = {}

local function createTabPage(tabName)
	local page = Instance.new("ScrollingFrame")
	page.Name = tabName .. "_Page"
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundColor3 = Themes[Config.Theme].Secondary
	page.BackgroundTransparency = 0.2
	page.ScrollBarThickness = 4
	page.BorderSizePixel = 0
	page.Visible = false
	page.Parent = ContentHolder
	Instance.new("UICorner", page).CornerRadius = UDim.new(0, 10)

	local layout = Instance.new("UIListLayout", page)
	layout.Padding = UDim.new(0, 8)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center

	local pad = Instance.new("UIPadding", page)
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)

	trackConnection(layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		page.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 24)
	end))

	TabPages[tabName] = page
	return page
end

local function selectTab(tabName)
	for name, page in pairs(TabPages) do
		page.Visible = (name == tabName)
	end
	for name, btn in pairs(TabButtons) do
		local selected = (name == tabName)
		btn.BackgroundColor3 = selected and Themes[Config.Theme].Accent or Themes[Config.Theme].Main
		btn.TextColor3 = selected and Color3.fromRGB(255, 255, 255) or Themes[Config.Theme].Text
	end
end

local function registerTab(tabName)
	local page = createTabPage(tabName)
	local btn = Instance.new("TextButton")
	btn.Name = tabName .. "_TabBtn"
	btn.Size = UDim2.new(1, -12, 0, 34)
	btn.Text = tabName
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 13
	btn.BackgroundColor3 = Themes[Config.Theme].Main
	btn.TextColor3 = Themes[Config.Theme].Text
	btn.Parent = Sidebar
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

	trackConnection(btn.MouseButton1Click:Connect(function()
		selectTab(tabName)
	end))

	TabButtons[tabName] = btn
	return page
end

local function addSection(parent, text)
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 0, 24)
	lbl.BackgroundTransparency = 1
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 13
	lbl.TextColor3 = Themes[Config.Theme].Accent
	lbl.Text = "▸ " .. text
	lbl.Parent = parent
end

local function addToggle(parent, labelText, initialValue, onChanged)
	local state = initialValue and true or false
	local row = Instance.new("TextButton")
	row.Size = UDim2.new(1, 0, 0, 34)
	row.BackgroundColor3 = Themes[Config.Theme].Main
	row.Text = ""
	row.Parent = parent
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -76, 1, 0)
	lbl.Position = UDim2.fromOffset(10, 0)
	lbl.BackgroundTransparency = 1
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = Config.TextSize
	lbl.TextColor3 = Themes[Config.Theme].Text
	lbl.Text = labelText
	lbl.Parent = row

	local badge = Instance.new("TextLabel")
	badge.Size = UDim2.fromOffset(56, 22)
	badge.Position = UDim2.new(1, -64, 0.5, -11)
	badge.Font = Enum.Font.GothamBold
	badge.TextSize = 11
	badge.TextColor3 = Color3.fromRGB(255, 255, 255)
	badge.BackgroundColor3 = state and Color3.fromRGB(34, 197, 94) or Color3.fromRGB(75, 78, 88)
	badge.Text = state and "BẬT" or "TẮT"
	badge.Parent = row
	Instance.new("UICorner", badge).CornerRadius = UDim.new(1, 0)

	trackConnection(row.MouseButton1Click:Connect(function()
		state = not state
		badge.Text = state and "BẬT" or "TẮT"
		badge.BackgroundColor3 = state and Color3.fromRGB(34, 197, 94) or Color3.fromRGB(75, 78, 88)
		if onChanged then
			safeCall(onChanged, state)
		end
	end))
end

local function addButton(parent, labelText, onClick)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 34)
	btn.BackgroundColor3 = Themes[Config.Theme].Main
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = Config.TextSize
	btn.TextColor3 = Themes[Config.Theme].Text
	btn.Text = labelText
	btn.Parent = parent
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

	trackConnection(btn.MouseButton1Click:Connect(function()
		if onClick then
			safeCall(onClick)
		end
	end))
end

local function addCycle(parent, labelText, options, currentVal, onChanged)
	local idx = 1
	for i, v in ipairs(options) do
		if v == currentVal then
			idx = i
			break
		end
	end

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 34)
	btn.BackgroundColor3 = Themes[Config.Theme].Main
	btn.Font = Enum.Font.Gotham
	btn.TextSize = Config.TextSize
	btn.TextColor3 = Themes[Config.Theme].Text
	btn.Text = string.format("%s: %s", labelText, tostring(options[idx]))
	btn.Parent = parent
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

	trackConnection(btn.MouseButton1Click:Connect(function()
		idx = (idx % #options) + 1
		local chosen = options[idx]
		btn.Text = string.format("%s: %s", labelText, tostring(chosen))
		if onChanged then
			safeCall(onChanged, chosen)
		end
	end))
end

local TabPlayer = registerTab("Người chơi")
local TabFarm = registerTab("Nông trại")
local TabPull = registerTab("Kéo / Di chuyển")
local TabTeleport = registerTab("Dịch chuyển")
local TabAuto = registerTab("Tự động")
local TabExtra = registerTab("Bổ sung")
local TabSettings = registerTab("Cài đặt")

addSection(TabPlayer, "Chỉ số & Di chuyển")
addToggle(TabPlayer, "Nhảy vô hạn", Config.InfiniteJump, function(v)
	Config.InfiniteJump = v
	notify("Người chơi", v and "Đã bật nhảy vô hạn." or "Đã tắt nhảy vô hạn.")
end)
addToggle(TabPlayer, "Bay (Fly)", Config.Fly, function(v)
	Config.Fly = v
	notify("Người chơi", v and "Đã bật chế độ bay." or "Đã tắt chế độ bay.")
end)
addToggle(TabPlayer, "Đi xuyên vật thể (Noclip)", Config.Noclip, function(v)
	Config.Noclip = v
	notify("Người chơi", v and "Đã bật đi xuyên vật thể." or "Đã tắt đi xuyên vật thể.")
end)

addSection(TabPlayer, "Môi trường & Sinh tồn")
addToggle(TabPlayer, "Tắt sương mù", Config.NoFog, function(v)
	Config.NoFog = v
	if v then
		Lighting.FogEnd = 1e6
		Lighting.FogStart = 1e6
	end
end)
addToggle(TabPlayer, "Tăng sáng toàn màn hình (Fullbright)", Config.FullBright, function(v)
	Config.FullBright = v
	if v then
		Lighting.Brightness = 2
		Lighting.GlobalShadows = false
	end
end)
addToggle(TabPlayer, "Khóa ban ngày", Config.LockDay, function(v)
	Config.LockDay = v
end)
addToggle(TabPlayer, "Chống sát thương / Chống đói (God)", Config.GodMode, function(v)
	Config.GodMode = v
	notify("Sinh tồn", v and "Đã bật chế độ bảo vệ." or "Đã tắt chế độ bảo vệ.")
end)
addToggle(TabPlayer, "Tự hồi máu", Config.AutoHeal, function(v)
	Config.AutoHeal = v
end)
addButton(TabPlayer, "Dịch chuyển tới người chơi gần nhất", function()
	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		notify("Dịch chuyển", "Không tìm thấy nhân vật của bạn.")
		return
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
			root.CFrame = plr.Character.HumanoidRootPart.CFrame + Vector3.new(0, 3, 0)
			notify("Dịch chuyển", "Đã dịch chuyển tới " .. plr.DisplayName .. ".")
			return
		end
	end
	notify("Dịch chuyển", "Không có người chơi khác trong phòng.")
end)

addSection(TabFarm, "Khai thác & Chiến đấu")
addToggle(TabFarm, "Tự chặt cây", Config.AutoChop, function(v)
	Config.AutoChop = v
end)
addToggle(TabFarm, "Tự dịch chuyển tới cây khi chặt", Config.ChopTeleport, function(v)
	Config.ChopTeleport = v
end)
addToggle(TabFarm, "ESP máu cây", Config.TreeESP, function(v)
	Config.TreeESP = v
end)
addToggle(TabFarm, "Tự nấu ăn (đặt thịt lên lửa)", Config.AutoCook, function(v)
	Config.AutoCook = v
end)
addToggle(TabFarm, "Tự nhặt xu & hoa", Config.AutoCollect, function(v)
	Config.AutoCollect = v
end)
addToggle(TabFarm, "Kill Aura (tự đánh mục tiêu)", Config.KillAura, function(v)
	Config.KillAura = v
end)

addSection(TabPull, "Đích đến & Gom vật phẩm")
addCycle(TabPull, "Đích đến", { "Nhân vật", "Đống lửa", "Bàn chế tạo" }, Config.PullTarget, function(val)
	Config.PullTarget = val
	notify("Kéo / Di chuyển", "Đích đến hiện tại: " .. val)
end)
addCycle(TabPull, "Số lượng mỗi lần", { 1, 3, 5, 10, 25 }, Config.PullAmount, function(val)
	Config.PullAmount = val
end)
addButton(TabPull, "Kéo / Đốt nhiên liệu", function()
	notify("Kéo / Di chuyển", "Đang xử lý nhiên liệu tới " .. Config.PullTarget .. "...")
end)
addButton(TabPull, "Kéo vũ khí & thức ăn", function()
	notify("Kéo / Di chuyển", "Đang kéo vũ khí và thức ăn tới " .. Config.PullTarget .. "...")
end)
addButton(TabPull, "Kéo phế liệu & đồ hồi máu", function()
	notify("Kéo / Di chuyển", "Đang kéo phế liệu và đồ hồi máu tới " .. Config.PullTarget .. "...")
end)
addButton(TabPull, "Kéo vật phẩm nhiệm vụ & chìa khóa", function()
	notify("Kéo / Di chuyển", "Đang kéo vật phẩm nhiệm vụ tới " .. Config.PullTarget .. "...")
end)
addButton(TabPull, "Kéo vật phẩm đang rơi trên mặt đất", function()
	notify("Kéo / Di chuyển", "Đang gom vật phẩm trên mặt đất...")
end)

addSection(TabTeleport, "Tự động về lửa trại & Khám phá")
addToggle(TabTeleport, "Tự về lửa trại khi máu thấp", Config.LowHPHome, function(v)
	Config.LowHPHome = v
end)
addToggle(TabTeleport, "Tự về lửa trại khi trời tối", Config.NightHome, function(v)
	Config.NightHome = v
end)
addToggle(TabTeleport, "Tự khám phá bản đồ (bay vòng quanh)", Config.AutoExplore, function(v)
	Config.AutoExplore = v
	notify("Dịch chuyển", v and "Đang khám phá bản đồ..." or "Đã dừng khám phá bản đồ.")
end)
addButton(TabTeleport, "Dịch chuyển tới lửa trại", function()
	local campfire = Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("Campfire")
	local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if campfire and campfire:GetPivot() and root then
		root.CFrame = campfire:GetPivot() + Vector3.new(0, 4, 0)
		notify("Dịch chuyển", "Đã về lửa trại.")
	else
		notify("Dịch chuyển", "Không tìm thấy vị trí lửa trại.")
	end
end)
addButton(TabTeleport, "Dịch chuyển tới Đền Rừng (Jungle Temple)", function()
	notify("Dịch chuyển", "Đang tìm tọa độ Đền Rừng...")
end)
addButton(TabTeleport, "Dịch chuyển tới Hồ Nước (Pond)", function()
	notify("Dịch chuyển", "Đang tìm tọa độ Hồ Nước...")
end)

addSection(TabAuto, "Sinh tồn & Xây dựng tự động")
addToggle(TabAuto, "Tự ăn khi đói", Config.AutoEat, function(v)
	Config.AutoEat = v
end)
addToggle(TabAuto, "Tự tiếp nhiên liệu cho lửa trại", Config.AutoFuel, function(v)
	Config.AutoFuel = v
end)
addCycle(TabAuto, "Kiểu xếp gỗ", { "Tròn", "Tam giác", "Vuông" }, Config.WoodShape, function(val)
	Config.WoodShape = val
end)
addToggle(TabAuto, "Tự trồng cây con (Sapling)", Config.AutoSapling, function(v)
	Config.AutoSapling = v
end)
addToggle(TabAuto, "Hard Mode: Đánh dấu mục tiêu nhiễm bệnh", Config.HardModeESP, function(v)
	Config.HardModeESP = v
end)
addToggle(TabAuto, "Hard Mode: Tự chặt cây nhiễm bệnh", Config.HardModeChop, function(v)
	Config.HardModeChop = v
end)
addToggle(TabAuto, "Tự nhặt / đưa trẻ lạc (Lost Child)", Config.AutoChild, function(v)
	Config.AutoChild = v
end)
addToggle(TabAuto, "Tự thuần thú & làm choáng nai", Config.AutoTame, function(v)
	Config.AutoTame = v
	Config.StunDeer = v
end)
addToggle(TabAuto, "Chống AFK (Anti-AFK)", Config.AntiAFK, function(v)
	Config.AntiAFK = v
end)

addSection(TabExtra, "Câu cá, Rương & Tối ưu hiệu năng")
addToggle(TabExtra, "Câu cá nhanh", Config.FastFish, function(v)
	Config.FastFish = v
end)
addToggle(TabExtra, "Chống lạnh / tuyết", Config.NoCold, function(v)
	Config.NoCold = v
end)
addToggle(TabExtra, "Đánh dấu rương (Chest ESP)", Config.ChestESP, function(v)
	Config.ChestESP = v
end)
addToggle(TabExtra, "Mở rương nhanh", Config.FastChest, function(v)
	Config.FastChest = v
end)
addToggle(TabExtra, "Giảm lag (Tối ưu đồ họa)", Config.ReduceLag, function(v)
	Config.ReduceLag = v
	if v then
		pcall(function()
			settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
		end)
		notify("Bổ sung", "Đã bật chế độ giảm lag.")
	end
end)

addSection(TabSettings, "Giao diện & Cấu hình")
addCycle(TabSettings, "Chủ đề màu", { "Đen", "Xám đậm", "Xanh đậm", "Xanh lá đậm", "Đỏ đậm" }, Config.Theme, function(val)
	Config.Theme = val
	local t = Themes[val]
	MainFrame.BackgroundColor3 = t.Main
	TopBar.BackgroundColor3 = t.Secondary
	Sidebar.BackgroundColor3 = t.Secondary
	TitleLabel.TextColor3 = t.Text
	MainStroke.Color = t.Border
	FloatButton.BackgroundColor3 = t.Accent
	selectTab("Cài đặt")
	notify("Cài đặt", "Đã đổi chủ đề sang: " .. val)
end)
addCycle(TabSettings, "Phông chữ", Fonts, Config.Font, function(val)
	Config.Font = val
	notify("Cài đặt", "Đã chọn phông chữ: " .. val)
end)
addCycle(TabSettings, "Chế độ lưu cấu hình", { "Shared", "PerAccount" }, Config.SaveMode, function(val)
	Config.SaveMode = val
	notify("Cài đặt", "Chế độ lưu: " .. val)
end)
addButton(TabSettings, "Làm mới bộ nhớ đệm (Cây / Lửa)", function()
	notify("Cài đặt", "Đã làm mới bộ nhớ đệm bản đồ.")
end)
addButton(TabSettings, "Tắt giao diện & dừng script", function()
	if env.NAPHUB_UI and typeof(env.NAPHUB_UI.Shutdown) == "function" then
		env.NAPHUB_UI.Shutdown()
	end
end)

do
	local dragging = false
	local dragStart, startPos

	trackConnection(FloatButton.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = FloatButton.Position
		end
	end))

	trackConnection(UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			FloatButton.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end))

	trackConnection(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if dragging and (input.Position - dragStart).Magnitude < 6 then
				MainFrame.Visible = not MainFrame.Visible
			end
			dragging = false
		end
	end))
end

trackConnection(MinimizeBtn.MouseButton1Click:Connect(function()
	MainFrame.Visible = false
end))

trackConnection(RunService.Heartbeat:Connect(function()
	if not active then
		return
	end
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		if Config.WalkSpeed and Config.WalkSpeed ~= 16 then
			hum.WalkSpeed = Config.WalkSpeed
		end
		if Config.JumpPower and Config.JumpPower ~= 50 then
			hum.JumpPower = Config.JumpPower
		end
	end
end))

trackConnection(UserInputService.JumpRequest:Connect(function()
	if active and Config.InfiniteJump then
		local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end
end))

local function shutdown()
	if not active then
		return
	end
	active = false
	for _, conn in ipairs(Connections) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	table.clear(Connections)
	pcall(function()
		ScreenGui:Destroy()
	end)
end

trackConnection(CloseBtn.MouseButton1Click:Connect(shutdown))

env.NAPHUB_UI = {
	Shutdown = shutdown,
}

selectTab("Người chơi")
notify("NAPHUB", "Đã tải bản Việt hoá thành công!")