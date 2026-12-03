--[[============================================================
    99 NIGHTS IN THE FOREST  ·  AUTO FARM ALL
    Executor : Delta (hoặc bất kỳ executor Luau nào có
               fireproximityprompt)
    Version  : 1.0

    Tính năng:
      • Auto Farm   : tự bấm prompt chặt cây / đào đá / quặng / hái đồ ăn
      • Auto Fire   : tự ném gỗ vào campfire, giữ lửa không tắt
      • Auto Eat    : tự ăn khi balo có đồ ăn
      • Auto Attack : tự đánh sói / gấu / quái gần nhất
      • Teleport Mob: dịch chuyển tới sát con quái đang đánh
      • Auto Revive : tự hồi sinh đồng đội bị down
      • ESP         : tô màu quái (đỏ) và người chơi (xanh)
      • Speed / Jump / Anti-AFK

    Lưu ý: tên ProximityPrompt đổi theo mỗi bản cập nhật game.
    Nếu một mục không chạy -> sửa từ khóa trong CONFIG.Keywords.
============================================================]]

local Players          = game:GetService("Players")
local Workspace        = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

local LP = Players.LocalPlayer

--========================= CONFIG =========================--
local CONFIG = {
	FarmRadius   = 170,   -- bán kính quét prompt (studs)
	AttackRadius = 45,    -- bán kính tìm quái để đánh
	LoopDelay    = 0.12,  -- nhịp vòng lặp
	EatEvery     = 18,    -- giây giữa 2 lần ăn
	SpeedValue   = 60,
	JumpValue    = 90,
	Keywords = {
		Gather   = {"tree", "rock", "stone", "ore", "bush", "log", "crate",
		            "barrel", "stump", "wood", "chop", "mine", "pick", "salvage"},
		Food     = {"berry", "meat", "cook", "food", "fish", "apple",
		            "mushroom", "eat", "ration"},
		Campfire = {"campfire", "camp fire", "fire", "burn", "feed", "fuel"},
		Revive   = {"revive", "rescue", "help", "down", "wake"},
		Mob      = {"wolf", "bear", "boar", "enemy", "mob", "monster",
		            "zombie", "animal", "beast", "creature", "hunter"},
	},
}

local State = {
	running    = true,
	autoFarm   = false,
	autoFire   = false,
	autoEat    = false,
	autoAttack = false,
	tpMob      = false,
	autoRevive = false,
	esp        = false,
	speed      = false,
	jump       = false,
	antiAfk    = true,
}

local gui         = nil
local espTracked  = {}
local promptCache = { list = {}, last = 0 }
local lastEat     = 0
local lastEsp     = 0

--======================== HELPERS =========================--
local function getChar()
	local char = LP.Character
	if not char or not char.Parent then return nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hum and hrp then
		return char, hum, hrp
	end
	return nil
end

local function matchAny(str, list)
	if not str or not list then return false end
	local s = string.lower(str)
	for i = 1, #list do
		if string.find(s, list[i], 1, true) then
			return true
		end
	end
	return false
end

local function firePrompt(prompt)
	if not prompt or not prompt.Parent then return false end
	if typeof(fireproximityprompt) == "function" then
		return (pcall(fireproximityprompt, prompt))
	end
	return false
end

local function collectPrompts()
	local out = {}
	for _, obj in ipairs(Workspace:GetDescendants()) do
		if obj:IsA("ProximityPrompt") and obj.Enabled then
			local part = obj.Parent
			if part and part:IsA("BasePart") then
				out[#out + 1] = {
					prompt = obj,
					part   = part,
					tag    = string.lower(part.Name .. "|" .. tostring(obj.ObjectText)
					                       .. "|" .. tostring(obj.ActionText)),
				}
			end
		end
	end
	return out
end

local function refreshPrompts()
	local now = os.clock()
	if now - promptCache.last > 1 then
		promptCache.last = now
		promptCache.list = collectPrompts()
	end
end

-- bấm mọi prompt có từ khóa khớp, trong bán kính
local function fireTagged(list, radius)
	local _, _, hrp = getChar()
	if not hrp then return 0 end
	local count = 0
	for i = 1, #promptCache.list do
		local entry = promptCache.list[i]
		if entry.prompt.Parent and matchAny(entry.tag, list) then
			if (entry.part.Position - hrp.Position).Magnitude <= radius then
				if firePrompt(entry.prompt) then
					count = count + 1
				end
			end
		end
	end
	return count
end

local function getNearestMob(radius)
	local _, _, hrp = getChar()
	if not hrp then return nil end
	local best, bestDist = nil, radius
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("Humanoid") and d.Health > 0 then
			local model = d.Parent
			if model and model:IsA("Model")
			   and model ~= LP.Character
			   and not Players:GetPlayerFromCharacter(model) then
				local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
				if root then
					local dist = (root.Position - hrp.Position).Magnitude
					if dist < bestDist then
						best, bestDist = model, dist
					end
				end
			end
		end
	end
	return best, bestDist
end

local function getEquippedTool()
	local char = getChar()
	if not char then return nil end
	for _, c in ipairs(char:GetChildren()) do
		if c:IsA("Tool") then
			return c
		end
	end
	return nil
end

local function attackMob(mob)
	local char, hum, hrp = getChar()
	if not char or not mob then return end
	local root = mob:FindFirstChild("HumanoidRootPart") or mob.PrimaryPart
	if not root then return end

	local flat = Vector3.new(root.Position.X - hrp.Position.X, 0,
	                         root.Position.Z - hrp.Position.Z)
	if flat.Magnitude > 0.5 then
		local unit = flat.Unit
		pcall(function()
			hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + unit)
		end)
		if State.tpMob then
			pcall(function()
				hrp.CFrame = CFrame.new(root.Position - unit * 4 + Vector3.new(0, 1, 0))
			end)
		end
	end

	local tool = getEquippedTool()
	if tool then
		pcall(function() tool:Activate() end)
	end
end

local function tryEat()
	if os.clock() - lastEat < CONFIG.EatEvery then return end
	lastEat = os.clock()
	local tool = getEquippedTool()
	if tool and matchAny(tool.Name, CONFIG.Keywords.Food) then
		pcall(function() tool:Activate() end)
	end
end

--=========================== ESP ==========================--
local function clearEsp()
	for model, hl in pairs(espTracked) do
		pcall(function() hl:Destroy() end)
		espTracked[model] = nil
	end
end

local function applyEsp(model, color)
	if not model or not model.Parent or not gui then return end
	local hl = espTracked[model]
	if not hl or not hl.Parent then
		hl = Instance.new("Highlight")
		hl.Name = "ZakaESP"
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.FillTransparency = 0.65
		hl.OutlineTransparency = 0
		hl.Adornee = model
		hl.Parent = gui
		espTracked[model] = hl
	end
	hl.FillColor = color
	hl.OutlineColor = color
end

local function updateEsp()
	if not State.esp then
		if next(espTracked) ~= nil then
			clearEsp()
		end
		return
	end
	local _, _, hrp = getChar()
	if not hrp then return end

	local keep = {}
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("Humanoid") and d.Health > 0 and d.Parent and d.Parent:IsA("Model") then
			local model = d.Parent
			local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
			if root then
				local isPlayer = Players:GetPlayerFromCharacter(model) ~= nil
				local isMob = matchAny(model.Name, CONFIG.Keywords.Mob)
				if (isPlayer or isMob)
				   and (root.Position - hrp.Position).Magnitude <= 420 then
					applyEsp(model, isPlayer and Color3.fromRGB(60, 160, 255)
					                       or Color3.fromRGB(255, 70, 70))
					keep[model] = true
				end
			end
		end
	end

	for model, hl in pairs(espTracked) do
		if not keep[model] or not model.Parent then
			pcall(function() hl:Destroy() end)
			espTracked[model] = nil
		end
	end
end

--===================== SPEED / JUMP =======================--
local function applyMove()
	local _, hum = getChar()
	if not hum then return end
	pcall(function()
		hum.WalkSpeed = State.speed and CONFIG.SpeedValue or 16
		hum.UseJumpPower = true
		hum.JumpPower = State.jump and CONFIG.JumpValue or 50
	end)
end

--========================== GUI ===========================--
local function mk(class, props, parent)
	local obj = Instance.new(class)
	for k, v in pairs(props) do
		if k ~= "Parent" then
			obj[k] = v
		end
	end
	if parent then obj.Parent = parent end
	return obj
end

gui = Instance.new("ScreenGui")
gui.Name = "Zaka99Nights"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local guiOk = pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not guiOk or not gui.Parent then
	gui.Parent = LP:WaitForChild("PlayerGui")
end

local main = mk("Frame", {
	Size = UDim2.fromOffset(300, 440),
	Position = UDim2.new(0, 24, 0.5, -220),
	BackgroundColor3 = Color3.fromRGB(17, 17, 21),
	BorderSizePixel = 0,
	Active = true,
}, gui)
mk("UICorner", { CornerRadius = UDim.new(0, 12) }, main)
mk("UIStroke", { Color = Color3.fromRGB(70, 60, 110), Thickness = 1.5 }, main)

local header = mk("Frame", {
	Size = UDim2.new(1, 0, 0, 44),
	BackgroundColor3 = Color3.fromRGB(24, 22, 32),
	BorderSizePixel = 0,
}, main)
mk("UICorner", { CornerRadius = UDim.new(0, 12) }, header)

mk("TextLabel", {
	Size = UDim2.new(1, -24, 0, 20),
	Position = UDim2.new(0, 12, 0, 6),
	BackgroundTransparency = 1,
	Text = "99 NIGHTS · AUTO FARM",
	TextColor3 = Color3.fromRGB(230, 225, 255),
	TextSize = 14,
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
}, header)

mk("TextLabel", {
	Size = UDim2.new(1, -24, 0, 16),
	Position = UDim2.new(0, 12, 0, 24),
	BackgroundTransparency = 1,
	Text = "Delta Ready · v1.0",
	TextColor3 = Color3.fromRGB(130, 125, 160),
	TextSize = 11,
	Font = Enum.Font.Gotham,
	TextXAlignment = Enum.TextXAlignment.Left,
}, header)

local list = mk("ScrollingFrame", {
	Size = UDim2.new(1, -16, 1, -104),
	Position = UDim2.new(0, 8, 0, 50),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = Color3.fromRGB(90, 80, 140),
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, main)
mk("UIListLayout", {
	Padding = UDim.new(0, 5),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, list)

local status = mk("TextLabel", {
	Size = UDim2.new(1, -16, 0, 18),
	Position = UDim2.new(0, 8, 1, -46),
	BackgroundTransparency = 1,
	Text = "Sẵn sàng",
	TextColor3 = Color3.fromRGB(120, 115, 150),
	TextSize = 11,
	Font = Enum.Font.Gotham,
	TextXAlignment = Enum.TextXAlignment.Left,
}, main)

local function addToggle(label, key)
	local row = mk("TextButton", {
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundColor3 = Color3.fromRGB(30, 30, 38),
		BorderSizePixel = 0,
		Text = "  " .. label,
		TextColor3 = Color3.fromRGB(222, 222, 232),
		TextSize = 13,
		Font = Enum.Font.GothamMedium,
		TextXAlignment = Enum.TextXAlignment.Left,
		AutoButtonColor = false,
	}, list)
	mk("UICorner", { CornerRadius = UDim.new(0, 7) }, row)

	local tag = mk("TextLabel", {
		Size = UDim2.fromOffset(46, 20),
		Position = UDim2.new(1, -54, 0.5, -10),
		BackgroundColor3 = Color3.fromRGB(55, 55, 66),
		BorderSizePixel = 0,
		Text = "OFF",
		TextColor3 = Color3.fromRGB(178, 178, 190),
		TextSize = 11,
		Font = Enum.Font.GothamBold,
	}, row)
	mk("UICorner", { CornerRadius = UDim.new(0, 6) }, tag)

	local function paint()
		local active = State[key] and true or false
		tag.Text = active and "ON" or "OFF"
		tag.BackgroundColor3 = active and Color3.fromRGB(0, 145, 92)
		                            or Color3.fromRGB(55, 55, 66)
		tag.TextColor3 = active and Color3.fromRGB(232, 255, 242)
		                      or Color3.fromRGB(178, 178, 190)
		row.BackgroundColor3 = active and Color3.fromRGB(36, 46, 42)
		                            or Color3.fromRGB(30, 30, 38)
	end

	row.MouseButton1Click:Connect(function()
		State[key] = not State[key]
		paint()
		if key == "speed" or key == "jump" then
			applyMove()
		end
	end)

	paint()
	return row
end

addToggle("Auto Farm (gỗ / đá / ore)", "autoFarm")
addToggle("Auto Campfire (giữ lửa)", "autoFire")
addToggle("Auto Eat", "autoEat")
addToggle("Auto Attack (sói / gấu)", "autoAttack")
addToggle("Teleport tới quái", "tpMob")
addToggle("Auto Revive đồng đội", "autoRevive")
addToggle("ESP (quái đỏ / người xanh)", "esp")
addToggle("Speed 60", "speed")
addToggle("Jump cao", "jump")
addToggle("Anti-AFK", "antiAfk")

local unloadBtn = mk("TextButton", {
	Size = UDim2.new(1, -16, 0, 26),
	Position = UDim2.new(0, 8, 1, -26),
	BackgroundColor3 = Color3.fromRGB(60, 26, 30),
	BorderSizePixel = 0,
	Text = "Unload Script",
	TextColor3 = Color3.fromRGB(240, 170, 170),
	TextSize = 12,
	Font = Enum.Font.GothamBold,
	AutoButtonColor = false,
}, main)
mk("UICorner", { CornerRadius = UDim.new(0, 6) }, unloadBtn)

-- kéo thả panel
local dragging, dragStart, startPos = false, nil, nil

local function toVec2(pos)
	return Vector2.new(pos.X, pos.Y)
end

header.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
	   or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = toVec2(input.Position)
		startPos = main.Position
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not dragging then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement
	   or input.UserInputType == Enum.UserInputType.Touch then
		local delta = toVec2(input.Position) - dragStart
		main.Position = UDim2.new(
			startPos.X.Scale, startPos.X.Offset + delta.X,
			startPos.Y.Scale, startPos.Y.Offset + delta.Y
		)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
	   or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end)

unloadBtn.MouseButton1Click:Connect(function()
	State.running = false
	clearEsp()
	pcall(function() gui:Destroy() end)
end)

-- phím tắt bật/tắt panel: RightShift
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.RightShift and gui then
		gui.Enabled = not gui.Enabled
	end
end)

--========================== LOOPS =========================--
pcall(function()
	LP.Idled:Connect(function()
		if not State.antiAfk then return end
		local vu = game:GetService("VirtualUser")
		pcall(function()
			vu:CaptureController()
			vu:ClickButton2(Vector2.new())
		end)
	end)
end)

LP.CharacterAdded:Connect(function()
	task.wait(1)
	applyMove()
end)

task.spawn(function()
	while State.running do
		pcall(function()
			refreshPrompts()
			local char, hum, hrp = getChar()
			if char and hum and hum.Health > 0 then
				if State.autoFarm then
					fireTagged(CONFIG.Keywords.Gather, CONFIG.FarmRadius)
				end
				if State.autoEat then
					fireTagged(CONFIG.Keywords.Food, CONFIG.FarmRadius)
					tryEat()
				end
				if State.autoFire then
					fireTagged(CONFIG.Keywords.Campfire, CONFIG.FarmRadius)
				end
				if State.autoRevive then
					fireTagged(CONFIG.Keywords.Revive, CONFIG.FarmRadius)
				end
				if State.autoAttack then
					local mob = getNearestMob(CONFIG.AttackRadius)
					if mob then
						attackMob(mob)
					end
				end
			end

			if os.clock() - lastEsp > 0.7 then
				lastEsp = os.clock()
				updateEsp()
			end
		end)
		task.wait(CONFIG.LoopDelay)
	end
end)

task.spawn(function()
	while State.running do
		if status and status.Parent then
			local mob, dist = getNearestMob(CONFIG.AttackRadius)
			status.Text = string.format("Prompt: %d  ·  Quái gần: %s",
				#promptCache.list,
				mob and string.format("%s (%.0f)", mob.Name, dist or 0) or "—")
		end
		task.wait(1)
	end
end)
