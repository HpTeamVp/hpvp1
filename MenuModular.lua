--[[
	ROBLOX LOCAL SCRIPT / EXECUTOR SCRIPT
	Gộp đầy đủ:
	1. Tab Tiện Ích ("Tiện Ích"):
	   - All Mod IM (giữ nguyên toàn bộ logic & thông số gốc)
	   - Fly Air (giữ nguyên toàn bộ logic, nút ▲/▼, phím E/Q)
	   - Fly Down (giữ nguyên toàn bộ logic, NoClip, độ sâu DOWN_DEPTH, nút ▲/▼, phím E/Q)
	   - Speed (giữ nguyên toàn bộ logic & thông số WALK_SPEED)
	2. Tab ON/OFF ("ON/OFF"):
	   - Bật/tắt nút nổi (Floating Button) cho BẤT KỲ chức năng nào
	   - Kéo thả tự do (drag) từng nút nổi trên màn hình (chuột & cảm ứng)
	   - Bấm trực tiếp nút nổi để bật/tắt nhanh chức năng tương ứng và đồng bộ trạng thái 2 chiều với tab Tiện Ích.

	Đặt vào StarterPlayer > StarterPlayerScripts hoặc chạy trực tiếp trên executor.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LP = Players.LocalPlayer
local PlayerGui = LP:WaitForChild("PlayerGui")

-- ============================================================================
-- 1. MODULE: HEADLESS ALL MOD IM (GIỮ NGUYÊN TOÀN BỘ LOGIC GỐC)
-- ============================================================================
local ModImModule = {}
do
	local ENABLED = true
	local MOD_RANGE = 150
	local MIN_RANGE = 10
	local MAX_RANGE = 500
	local SCAN_INTERVAL = 0.1
	local STEP_INTERVAL = 0.2

	local function RangedAimDownHook(_entry)
	end

	local candidates = {}
	local targetList = {}
	local records = {}
	local scanAcc = 0
	local stepAcc = 1
	local heartbeatConn = nil
	local addedConn = nil
	local removingConn = nil

	local function clamp(v, a, b)
		return math.max(a, math.min(b, v))
	end

	local function getHRP()
		local char = LP.Character
		if not char then return nil end
		return char:FindFirstChild("HumanoidRootPart")
	end

	local function checkHumanoid(hum)
		if not hum or not hum.Parent then return nil end
		local okHealth, hp = pcall(function() return hum.Health end)
		if not okHealth or type(hp) ~= "number" or hp <= 0 then return nil end

		local model = hum.Parent
		if not model or not model:IsA("Model") then return nil end
		if model == LP.Character or Players:GetPlayerFromCharacter(model) then return nil end

		local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
		if not root or not root:IsA("BasePart") then return nil end

		return model, root
	end

	local function refreshTargets()
		local hrp = getHRP()
		if not hrp then
			table.clear(targetList)
			return
		end

		local range = clamp(tonumber(MOD_RANGE) or MOD_RANGE, MIN_RANGE, MAX_RANGE) + 25
		local pos = hrp.Position
		local list = {}

		for hum in pairs(candidates) do
			local model, root = checkHumanoid(hum)
			if model and root then
				local dist = (root.Position - pos).Magnitude
				if dist <= range then
					list[#list + 1] = {
						model = model,
						hum = hum,
						root = root,
						dist = dist,
						score = dist + math.abs(root.Position.Y - pos.Y) * 0.25,
					}
				end
			elseif not hum.Parent then
				candidates[hum] = nil
			end
		end

		table.sort(list, function(a, b) return a.score < b.score end)
		targetList = list
	end

	local function applyIm(entry)
		local model, hum = entry.model, entry.hum
		local rec = {
			pivot = model:GetPivot(),
			hum = hum,
			ws = hum.WalkSpeed,
			jp = hum.JumpPower,
			jh = hum.JumpHeight,
			ar = hum.AutoRotate,
			anch = {},
			touch = {},
		}

		for _, part in ipairs(model:GetDescendants()) do
			if part:IsA("BasePart") then
				rec.anch[part] = part.Anchored
				rec.touch[part] = part.CanTouch
				part.Anchored = true
				part.CanTouch = false
			end
		end

		records[model] = rec
		return rec
	end

	local function holdIm(entry, rec)
		local hum = entry.hum
		if hum and hum.Parent then
			hum.WalkSpeed = 0
			hum.JumpPower = 0
			hum.JumpHeight = 0
			hum.AutoRotate = false
		end
		if entry.root and entry.root.Parent and entry.root.Anchored == false then
			entry.root.Anchored = true
		end
		pcall(RangedAimDownHook, entry)
	end

	local function restoreModel(model)
		local rec = records[model]
		if not rec then return end
		records[model] = nil

		if rec.pivot and model and model.Parent and rec.hum and rec.hum.Parent and rec.hum.Health > 0 then
			pcall(function() model:PivotTo(rec.pivot) end)
		end

		for part, anchVal in pairs(rec.anch) do
			if part and part.Parent then
				pcall(function()
					part.Anchored = anchVal
					part.CanTouch = rec.touch[part]
				end)
			end
		end

		local hum = rec.hum
		if hum and hum.Parent then
			pcall(function()
				hum.WalkSpeed = rec.ws
				hum.JumpPower = rec.jp
				hum.JumpHeight = rec.jh
				hum.AutoRotate = rec.ar
			end)
		end
	end

	local function restoreAll()
		for model in pairs(records) do
			restoreModel(model)
		end
	end

	local function stepIm()
		local range = clamp(tonumber(MOD_RANGE) or MOD_RANGE, MIN_RANGE, MAX_RANGE)
		local seen = {}

		for _, entry in ipairs(targetList) do
			local rec = records[entry.model]
			if entry.dist <= range or (rec and entry.dist <= range + 20) then
				seen[entry.model] = true
				if not rec then
					rec = applyIm(entry)
				end
				holdIm(entry, rec)
			end
		end

		for model in pairs(records) do
			if not seen[model] then
				restoreModel(model)
			end
		end
	end

	local function stopAllModIm()
		if heartbeatConn then
			heartbeatConn:Disconnect()
			heartbeatConn = nil
		end
		restoreAll()
	end

	local function startAllModIm()
		stopAllModIm()
		if not ENABLED then return end

		scanAcc = SCAN_INTERVAL
		stepAcc = STEP_INTERVAL

		heartbeatConn = RunService.Heartbeat:Connect(function(dt)
			if not ENABLED then return end

			scanAcc += dt
			if scanAcc >= SCAN_INTERVAL then
				scanAcc = 0
				refreshTargets()
			end

			stepAcc += dt
			if stepAcc >= STEP_INTERVAL then
				stepAcc = 0
				stepIm()
			end
		end)
	end

	local function trackDescendant(desc)
		if desc:IsA("Humanoid") then
			candidates[desc] = true
		end
	end

	for _, desc in ipairs(Workspace:GetDescendants()) do
		trackDescendant(desc)
	end

	addedConn = Workspace.DescendantAdded:Connect(trackDescendant)
	removingConn = Workspace.DescendantRemoving:Connect(function(desc)
		candidates[desc] = nil
		if desc:IsA("Model") and records[desc] then
			records[desc] = nil
		end
	end)

	function SetAllModImEnabled(state)
		ENABLED = (state == true)
		if ENABLED then
			startAllModIm()
		else
			stopAllModIm()
		end
		if ModImModule.OnStateChanged then
			ModImModule.OnStateChanged(ENABLED)
		end
	end

	function SetAllModImRange(range)
		MOD_RANGE = clamp(tonumber(range) or MOD_RANGE, MIN_RANGE, MAX_RANGE)
	end

	ModImModule.IsEnabled = function() return ENABLED end
	ModImModule.SetEnabled = SetAllModImEnabled
	ModImModule.GetRange = function() return MOD_RANGE end
	ModImModule.SetRange = SetAllModImRange
	ModImModule.MinRange = MIN_RANGE
	ModImModule.MaxRange = MAX_RANGE

	if ENABLED then
		startAllModIm()
	end
end

-- ============================================================================
-- 2. MODULE: HEADLESS FLY AIR (GIỮ NGUYÊN TOÀN BỘ LOGIC GỐC)
-- ============================================================================
local FlyAirModule = {}
do
	local ENABLED = true
	local FLY_SPEED = 50
	local MIN_SPEED = 5
	local MAX_SPEED = 300
	local SHOW_MOBILE_BUTTONS = true

	local keyUp, keyDown = false, false
	local btnUp, btnDown = false, false
	local savedPlatformStand = nil
	local bodyVelocity = nil
	local bodyGyro = nil
	local heartbeatConn = nil
	local charAddedConn = nil
	local mobileGui = nil

	local function clamp(v, a, b)
		return math.max(a, math.min(b, v))
	end

	local function cam()
		return Workspace.CurrentCamera
	end

	local function me()
		local char = LP.Character
		if not char then return nil, nil, nil end
		return char, char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
	end

	local function getVertInput()
		local v = 0
		if keyUp or btnUp then v += 1 end
		if keyDown or btnDown then v -= 1 end
		return v
	end

	local function cleanupPhysics()
		if bodyVelocity then
			bodyVelocity:Destroy()
			bodyVelocity = nil
		end
		if bodyGyro then
			bodyGyro:Destroy()
			bodyGyro = nil
		end
	end

	local function restoreCharacterState(hum)
		if hum and savedPlatformStand ~= nil then
			pcall(function()
				hum.PlatformStand = savedPlatformStand
			end)
		end
		savedPlatformStand = nil
	end

	local function setMobileButtonsVisible(visible)
		btnUp = false
		btnDown = false
		if mobileGui then
			mobileGui.Enabled = visible and SHOW_MOBILE_BUTTONS
		end
	end

	local function createMobileControls()
		if mobileGui then
			mobileGui:Destroy()
			mobileGui = nil
		end

		local gui = Instance.new("ScreenGui")
		gui.Name = "HeadlessFlyAirGui"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 100
		gui.Enabled = false
		gui.Parent = PlayerGui

		local holder = Instance.new("Frame")
		holder.Size = UDim2.fromOffset(60, 124)
		holder.AnchorPoint = Vector2.new(1, 0.5)
		holder.Position = UDim2.new(1, -20, 0.5, 0)
		holder.BackgroundTransparency = 1
		holder.Parent = gui

		local function makeBtn(txt, yPos, setter)
			local b = Instance.new("TextButton")
			b.Text = txt
			b.Font = Enum.Font.GothamBold
			b.TextSize = 24
			b.TextColor3 = Color3.fromRGB(235, 235, 240)
			b.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
			b.BackgroundTransparency = 0.2
			b.Size = UDim2.fromOffset(60, 58)
			b.Position = UDim2.fromOffset(0, yPos)
			b.Parent = holder

			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, 10)
			corner.Parent = b

			b.InputBegan:Connect(function(inp)
				if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
					setter(true)
				end
			end)

			b.InputEnded:Connect(function(inp)
				if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
					setter(false)
				end
			end)
		end

		makeBtn("▲", 0, function(state) btnUp = state end)
		makeBtn("▼", 66, function(state) btnDown = state end)

		mobileGui = gui
	end

	local function attachFlight(char)
		cleanupPhysics()
		local _, hrp, hum = me()
		if not char or not hrp or not hum or hum.Health <= 0 then return false end

		if savedPlatformStand == nil then
			savedPlatformStand = hum.PlatformStand
		end
		hum.PlatformStand = true

		local bv = Instance.new("BodyVelocity")
		bv.MaxForce = Vector3.one * 1e9
		bv.Velocity = Vector3.zero
		bv.Parent = hrp

		local bg = Instance.new("BodyGyro")
		bg.MaxTorque = Vector3.one * 1e9
		bg.P = 20000
		bg.D = 1000
		bg.CFrame = hrp.CFrame
		bg.Parent = hrp

		bodyVelocity = bv
		bodyGyro = bg
		return true
	end

	local function stopFlyAir()
		if heartbeatConn then
			heartbeatConn:Disconnect()
			heartbeatConn = nil
		end
		cleanupPhysics()
		local _, _, hum = me()
		restoreCharacterState(hum)
		setMobileButtonsVisible(false)
	end

	local function startFlyAir()
		stopFlyAir()
		if not ENABLED then return end

		if LP.Character then
			attachFlight(LP.Character)
		end
		setMobileButtonsVisible(true)

		heartbeatConn = RunService.Heartbeat:Connect(function()
			if not ENABLED then return end
			local char, r, h = me()
			local c = cam()
			if not char or not r or not h or not c or h.Health <= 0 then
				cleanupPhysics()
				return
			end

			if not bodyVelocity or bodyVelocity.Parent ~= r or not bodyGyro or bodyGyro.Parent ~= r then
				attachFlight(char)
			end

			if savedPlatformStand == nil then
				savedPlatformStand = h.PlatformStand
			end
			if not h.PlatformStand then
				h.PlatformStand = true
			end

			local look = c.CFrame.LookVector
			if bodyGyro then
				bodyGyro.CFrame = CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0)
			end

			local sp = clamp(tonumber(FLY_SPEED) or FLY_SPEED, MIN_SPEED, MAX_SPEED)
			local vert = getVertInput()
			local dir = h.MoveDirection
			local vy = vert * sp

			if bodyVelocity then
				bodyVelocity.Velocity = Vector3.new(dir.X * sp, vy, dir.Z * sp)
			end
		end)
	end

	function SetFlyAirEnabled(state)
		ENABLED = (state == true)
		if ENABLED then
			startFlyAir()
		else
			stopFlyAir()
		end
		if FlyAirModule.OnStateChanged then
			FlyAirModule.OnStateChanged(ENABLED)
		end
	end

	function SetFlyAirSpeed(speed)
		FLY_SPEED = clamp(tonumber(speed) or FLY_SPEED, MIN_SPEED, MAX_SPEED)
	end

	UIS.InputBegan:Connect(function(inp, gp)
		if gp then return end
		if inp.KeyCode == Enum.KeyCode.E then
			keyUp = true
		elseif inp.KeyCode == Enum.KeyCode.Q then
			keyDown = true
		end
	end)

	UIS.InputEnded:Connect(function(inp)
		if inp.KeyCode == Enum.KeyCode.E then
			keyUp = false
		elseif inp.KeyCode == Enum.KeyCode.Q then
			keyDown = false
		end
	end)

	charAddedConn = LP.CharacterAdded:Connect(function(char)
		savedPlatformStand = nil
		cleanupPhysics()
		if not ENABLED then return end
		char:WaitForChild("HumanoidRootPart", 10)
		char:WaitForChild("Humanoid", 10)
		task.wait(0.2)
		if ENABLED then
			attachFlight(char)
			setMobileButtonsVisible(true)
		end
	end)

	createMobileControls()
	if ENABLED then
		startFlyAir()
	end

	FlyAirModule.IsEnabled = function() return ENABLED end
	FlyAirModule.SetEnabled = SetFlyAirEnabled
	FlyAirModule.GetSpeed = function() return FLY_SPEED end
	FlyAirModule.SetSpeed = SetFlyAirSpeed
	FlyAirModule.MinSpeed = MIN_SPEED
	FlyAirModule.MaxSpeed = MAX_SPEED
end

-- ============================================================================
-- 3. MODULE: HEADLESS FLY DOWN (GIỮ NGUYÊN TOÀN BỘ LOGIC GỐC)
-- ============================================================================
local FlyDownModule = {}
do
	local ENABLED = true
	local FLY_SPEED = 50
	local MIN_SPEED = 5
	local MAX_SPEED = 300
	local DOWN_DEPTH = 8
	local MIN_DEPTH = 2
	local MAX_DEPTH = 100
	local SHOW_MOBILE_BUTTONS = true

	local keyUp, keyDown = false, false
	local btnUp, btnDown = false, false
	local savedPlatformStand = nil
	local savedCollide = {}
	local bodyVelocity = nil
	local bodyGyro = nil
	local holdY = nil
	local heartbeatConn = nil
	local steppedConn = nil
	local charAddedConn = nil
	local mobileGui = nil

	local function clamp(v, a, b)
		return math.max(a, math.min(b, v))
	end

	local function cam()
		return Workspace.CurrentCamera
	end

	local function me()
		local char = LP.Character
		if not char then return nil, nil, nil end
		return char, char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
	end

	local function getVertInput()
		local v = 0
		if keyUp or btnUp then v += 1 end
		if keyDown or btnDown then v -= 1 end
		return v
	end

	local function groundY(hrp)
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		if LP.Character then
			rp.FilterDescendantsInstances = { LP.Character }
		end
		local res = Workspace:Raycast(hrp.Position, Vector3.new(0, -1000, 0), rp)
		return res and res.Position.Y or nil
	end

	local function setNoClip(enabled)
		if steppedConn then
			steppedConn:Disconnect()
			steppedConn = nil
		end

		if enabled then
			steppedConn = RunService.Stepped:Connect(function()
				local char = LP.Character
				if not char then return end
				for _, part in ipairs(char:GetDescendants()) do
					if part:IsA("BasePart") then
						if savedCollide[part] == nil then
							savedCollide[part] = part.CanCollide
						end
						if part.CanCollide then
							part.CanCollide = false
						end
					end
				end
			end)
		else
			for part, origCollide in pairs(savedCollide) do
				if part and part.Parent then
					pcall(function()
						part.CanCollide = origCollide
					end)
				end
			end
			table.clear(savedCollide)
		end
	end

	local function cleanupPhysics()
		if bodyVelocity then
			bodyVelocity:Destroy()
			bodyVelocity = nil
		end
		if bodyGyro then
			bodyGyro:Destroy()
			bodyGyro = nil
		end
	end

	local function restoreCharacterState(hum)
		if hum and savedPlatformStand ~= nil then
			pcall(function()
				hum.PlatformStand = savedPlatformStand
			end)
		end
		savedPlatformStand = nil
	end

	local function setMobileButtonsVisible(visible)
		btnUp = false
		btnDown = false
		if mobileGui then
			mobileGui.Enabled = visible and SHOW_MOBILE_BUTTONS
		end
	end

	local function createMobileControls()
		if mobileGui then
			mobileGui:Destroy()
			mobileGui = nil
		end

		local gui = Instance.new("ScreenGui")
		gui.Name = "HeadlessFlyDownGui"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 100
		gui.Enabled = false
		gui.Parent = PlayerGui

		local holder = Instance.new("Frame")
		holder.Size = UDim2.fromOffset(60, 124)
		holder.AnchorPoint = Vector2.new(1, 0.5)
		holder.Position = UDim2.new(1, -20, 0.5, 0)
		holder.BackgroundTransparency = 1
		holder.Parent = gui

		local function makeBtn(txt, yPos, setter)
			local b = Instance.new("TextButton")
			b.Text = txt
			b.Font = Enum.Font.GothamBold
			b.TextSize = 24
			b.TextColor3 = Color3.fromRGB(235, 235, 240)
			b.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
			b.BackgroundTransparency = 0.2
			b.Size = UDim2.fromOffset(60, 58)
			b.Position = UDim2.fromOffset(0, yPos)
			b.Parent = holder

			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, 10)
			corner.Parent = b

			b.InputBegan:Connect(function(inp)
				if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
					setter(true)
				end
			end)

			b.InputEnded:Connect(function(inp)
				if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
					setter(false)
				end
			end)
		end

		makeBtn("▲", 0, function(state) btnUp = state end)
		makeBtn("▼", 66, function(state) btnDown = state end)

		mobileGui = gui
	end

	local function attachFlight(char, resetHoldY)
		cleanupPhysics()
		local _, hrp, hum = me()
		if not char or not hrp or not hum or hum.Health <= 0 then return false end

		if savedPlatformStand == nil then
			savedPlatformStand = hum.PlatformStand
		end
		hum.PlatformStand = true
		setNoClip(true)

		local depth = clamp(tonumber(DOWN_DEPTH) or DOWN_DEPTH, MIN_DEPTH, MAX_DEPTH)
		if resetHoldY or holdY == nil then
			holdY = (groundY(hrp) or hrp.Position.Y) - depth
		end

		local bv = Instance.new("BodyVelocity")
		bv.MaxForce = Vector3.one * 1e9
		bv.Velocity = Vector3.zero
		bv.Parent = hrp

		local bg = Instance.new("BodyGyro")
		bg.MaxTorque = Vector3.one * 1e9
		bg.P = 20000
		bg.D = 1000
		bg.CFrame = hrp.CFrame
		bg.Parent = hrp

		bodyVelocity = bv
		bodyGyro = bg
		return true
	end

	local function stopFlyDown()
		if heartbeatConn then
			heartbeatConn:Disconnect()
			heartbeatConn = nil
		end
		cleanupPhysics()
		setNoClip(false)
		local _, _, hum = me()
		restoreCharacterState(hum)
		holdY = nil
		setMobileButtonsVisible(false)
	end

	local function startFlyDown()
		stopFlyDown()
		if not ENABLED then return end

		if LP.Character then
			attachFlight(LP.Character, true)
		end
		setMobileButtonsVisible(true)

		heartbeatConn = RunService.Heartbeat:Connect(function(dt)
			if not ENABLED then return end
			local char, r, h = me()
			local c = cam()
			if not char or not r or not h or not c or h.Health <= 0 then
				cleanupPhysics()
				return
			end

			if not bodyVelocity or bodyVelocity.Parent ~= r or not bodyGyro or bodyGyro.Parent ~= r then
				attachFlight(char, holdY == nil)
			end

			if savedPlatformStand == nil then
				savedPlatformStand = h.PlatformStand
			end
			if not h.PlatformStand then
				h.PlatformStand = true
			end

			local look = c.CFrame.LookVector
			if bodyGyro then
				bodyGyro.CFrame = CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0) * CFrame.Angles(math.pi / 2, 0, 0)
			end

			local sp = clamp(tonumber(FLY_SPEED) or FLY_SPEED, MIN_SPEED, MAX_SPEED)
			local vert = getVertInput()
			local dir = h.MoveDirection

			if holdY == nil then
				local depth = clamp(tonumber(DOWN_DEPTH) or DOWN_DEPTH, MIN_DEPTH, MAX_DEPTH)
				holdY = (groundY(r) or r.Position.Y) - depth
			end

			holdY += vert * math.min(sp, 40) * dt
			local vy = clamp((holdY - r.Position.Y) * 5, -sp, sp)

			if bodyVelocity then
				bodyVelocity.Velocity = Vector3.new(dir.X * sp, vy, dir.Z * sp)
			end
		end)
	end

	function SetFlyDownEnabled(state)
		ENABLED = (state == true)
		if ENABLED then
			startFlyDown()
		else
			stopFlyDown()
		end
		if FlyDownModule.OnStateChanged then
			FlyDownModule.OnStateChanged(ENABLED)
		end
	end

	function SetFlyDownSpeed(speed)
		FLY_SPEED = clamp(tonumber(speed) or FLY_SPEED, MIN_SPEED, MAX_SPEED)
	end

	function SetFlyDownDepth(depth)
		local clampedDepth = clamp(tonumber(depth) or DOWN_DEPTH, MIN_DEPTH, MAX_DEPTH)
		local delta = clampedDepth - DOWN_DEPTH
		DOWN_DEPTH = clampedDepth
		if holdY ~= nil then
			holdY -= delta
		end
	end

	UIS.InputBegan:Connect(function(inp, gp)
		if gp then return end
		if inp.KeyCode == Enum.KeyCode.E then
			keyUp = true
		elseif inp.KeyCode == Enum.KeyCode.Q then
			keyDown = true
		end
	end)

	UIS.InputEnded:Connect(function(inp)
		if inp.KeyCode == Enum.KeyCode.E then
			keyUp = false
		elseif inp.KeyCode == Enum.KeyCode.Q then
			keyDown = false
		end
	end)

	charAddedConn = LP.CharacterAdded:Connect(function(char)
		savedPlatformStand = nil
		table.clear(savedCollide)
		holdY = nil
		cleanupPhysics()
		if not ENABLED then return end
		char:WaitForChild("HumanoidRootPart", 10)
		char:WaitForChild("Humanoid", 10)
		task.wait(0.2)
		if ENABLED then
			attachFlight(char, true)
			setMobileButtonsVisible(true)
		end
	end)

	createMobileControls()
	if ENABLED then
		startFlyDown()
	end

	FlyDownModule.IsEnabled = function() return ENABLED end
	FlyDownModule.SetEnabled = SetFlyDownEnabled
	FlyDownModule.GetSpeed = function() return FLY_SPEED end
	FlyDownModule.SetSpeed = SetFlyDownSpeed
	FlyDownModule.GetDepth = function() return DOWN_DEPTH end
	FlyDownModule.SetDepth = SetFlyDownDepth
	FlyDownModule.MinSpeed = MIN_SPEED
	FlyDownModule.MaxSpeed = MAX_SPEED
	FlyDownModule.MinDepth = MIN_DEPTH
	FlyDownModule.MaxDepth = MAX_DEPTH
end

-- ============================================================================
-- 4. MODULE: HEADLESS SPEED (GIỮ NGUYÊN TOÀN BỘ LOGIC GỐC)
-- ============================================================================
local SpeedModule = {}
do
	local ENABLED = true
	local WALK_SPEED = 32
	local MIN_SPEED = 1
	local MAX_SPEED = 300

	local function clamp(v, a, b)
		return math.max(a, math.min(b, v))
	end

	local savedWalkSpeed = nil
	local lastEnabled = nil

	local function getHumanoid()
		local char = LP.Character
		if not char then return nil end
		return char:FindFirstChildOfClass("Humanoid")
	end

	local function saveOriginal(hum)
		if hum and savedWalkSpeed == nil then
			savedWalkSpeed = hum.WalkSpeed
		end
	end

	local function restoreOriginal(hum)
		if hum and savedWalkSpeed ~= nil then
			pcall(function()
				hum.WalkSpeed = savedWalkSpeed
			end)
		end
		savedWalkSpeed = nil
	end

	local function applySpeed()
		local targetSpeed = clamp(tonumber(WALK_SPEED) or WALK_SPEED, MIN_SPEED, MAX_SPEED)
		local hum = getHumanoid()

		if ENABLED then
			if lastEnabled ~= true then
				saveOriginal(hum)
				lastEnabled = true
			end
			if hum and hum.Health > 0 then
				if savedWalkSpeed == nil then
					saveOriginal(hum)
				end
				if hum.WalkSpeed ~= targetSpeed then
					hum.WalkSpeed = targetSpeed
				end
			end
		else
			if lastEnabled == true then
				restoreOriginal(hum)
			end
			lastEnabled = false
		end
	end

	RunService.Heartbeat:Connect(applySpeed)

	LP.CharacterAdded:Connect(function(char)
		savedWalkSpeed = nil
		if not ENABLED then return end
		local hum = char:WaitForChild("Humanoid", 10)
		task.wait(0.2)
		if ENABLED and hum and hum.Health > 0 then
			saveOriginal(hum)
			hum.WalkSpeed = clamp(tonumber(WALK_SPEED) or WALK_SPEED, MIN_SPEED, MAX_SPEED)
		end
	end)

	function SetSpeedEnabled(state)
		ENABLED = (state == true)
		applySpeed()
		if SpeedModule.OnStateChanged then
			SpeedModule.OnStateChanged(ENABLED)
		end
	end

	function SetWalkSpeedValue(speed)
		WALK_SPEED = clamp(tonumber(speed) or WALK_SPEED, MIN_SPEED, MAX_SPEED)
		if ENABLED then
			applySpeed()
		end
	end

	applySpeed()

	SpeedModule.IsEnabled = function() return ENABLED end
	SpeedModule.SetEnabled = SetSpeedEnabled
	SpeedModule.GetSpeed = function() return WALK_SPEED end
	SpeedModule.SetSpeed = SetWalkSpeedValue
	SpeedModule.MinSpeed = MIN_SPEED
	SpeedModule.MaxSpeed = MAX_SPEED
end

-- ============================================================================
-- 5. GIAO DIỆN: TAB TIỆN ÍCH + TAB ON/OFF + NÚT NỔI KÉO THẢ TỰ DO
-- ============================================================================
local existingGui = PlayerGui:FindFirstChild("UtilityAndFloatingOnOffGui")
if existingGui then
	existingGui:Destroy()
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "UtilityAndFloatingOnOffGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 150
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = PlayerGui

-- Nút mở/thu gọn bảng chính
local ToggleHubBtn = Instance.new("TextButton")
ToggleHubBtn.Name = "ToggleHubBtn"
ToggleHubBtn.Size = UDim2.fromOffset(112, 34)
ToggleHubBtn.Position = UDim2.fromOffset(14, 14)
ToggleHubBtn.BackgroundColor3 = Color3.fromRGB(30, 32, 42)
ToggleHubBtn.Text = "MENU TIỆN ÍCH"
ToggleHubBtn.Font = Enum.Font.GothamBold
ToggleHubBtn.TextSize = 12
ToggleHubBtn.TextColor3 = Color3.fromRGB(240, 242, 250)
ToggleHubBtn.Parent = ScreenGui

local hubBtnCorner = Instance.new("UICorner")
hubBtnCorner.CornerRadius = UDim.new(0, 8)
hubBtnCorner.Parent = ToggleHubBtn

-- Khung menu chính
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.fromOffset(330, 390)
MainFrame.Position = UDim2.fromOffset(14, 56)
MainFrame.BackgroundColor3 = Color3.fromRGB(22, 24, 32)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Parent = ScreenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 12)
mainCorner.Parent = MainFrame

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(60, 65, 85)
mainStroke.Thickness = 1
mainStroke.Parent = MainFrame

-- Thanh tiêu đề kéo khung menu
local TitleBar = Instance.new("Frame")
TitleBar.Name = "TitleBar"
TitleBar.Size = UDim2.new(1, 0, 0, 38)
TitleBar.BackgroundColor3 = Color3.fromRGB(30, 33, 44)
TitleBar.BorderSizePixel = 0
TitleBar.Parent = MainFrame

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 12)
titleCorner.Parent = TitleBar

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -44, 1, 0)
TitleLabel.Position = UDim2.fromOffset(12, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = "HỆ THỐNG TIỆN ÍCH & NÚT NỔI"
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextSize = 13
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.TextColor3 = Color3.fromRGB(240, 242, 252)
TitleLabel.Parent = TitleBar

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.fromOffset(28, 28)
CloseBtn.Position = UDim2.new(1, -34, 0.5, -14)
CloseBtn.BackgroundColor3 = Color3.fromRGB(48, 52, 68)
CloseBtn.Text = "—"
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 14
CloseBtn.TextColor3 = Color3.fromRGB(235, 235, 245)
CloseBtn.Parent = TitleBar

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 6)
closeCorner.Parent = CloseBtn

-- Kéo thả khung menu chính
do
	local dragging = false
	local dragInput = nil
	local dragStart = Vector2.zero
	local startPos = UDim2.new()

	TitleBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = MainFrame.Position

			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)

	TitleBar.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)

	UIS.InputChanged:Connect(function(input)
		if input == dragInput and dragging then
			local delta = input.Position - dragStart
			MainFrame.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)
end

-- Thanh chuyển Tab: "Tiện Ích" và "ON/OFF"
local TabBar = Instance.new("Frame")
TabBar.Name = "TabBar"
TabBar.Size = UDim2.new(1, -16, 0, 32)
TabBar.Position = UDim2.fromOffset(8, 44)
TabBar.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
TabBar.BorderSizePixel = 0
TabBar.Parent = MainFrame

local tabBarCorner = Instance.new("UICorner")
tabBarCorner.CornerRadius = UDim.new(0, 8)
tabBarCorner.Parent = TabBar

local TabUtilityBtn = Instance.new("TextButton")
TabUtilityBtn.Size = UDim2.new(0.5, -4, 1, -6)
TabUtilityBtn.Position = UDim2.fromOffset(3, 3)
TabUtilityBtn.BackgroundColor3 = Color3.fromRGB(52, 92, 220)
TabUtilityBtn.Text = "Tiện Ích"
TabUtilityBtn.Font = Enum.Font.GothamBold
TabUtilityBtn.TextSize = 12
TabUtilityBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
TabUtilityBtn.Parent = TabBar

local tabUtilCorner = Instance.new("UICorner")
tabUtilCorner.CornerRadius = UDim.new(0, 6)
tabUtilCorner.Parent = TabUtilityBtn

local TabOnOffBtn = Instance.new("TextButton")
TabOnOffBtn.Size = UDim2.new(0.5, -4, 1, -6)
TabOnOffBtn.Position = UDim2.new(0.5, 1, 0, 3)
TabOnOffBtn.BackgroundColor3 = Color3.fromRGB(28, 31, 42)
TabOnOffBtn.Text = "ON/OFF"
TabOnOffBtn.Font = Enum.Font.GothamBold
TabOnOffBtn.TextSize = 12
TabOnOffBtn.TextColor3 = Color3.fromRGB(185, 190, 210)
TabOnOffBtn.Parent = TabBar

local tabOnOffCorner = Instance.new("UICorner")
tabOnOffCorner.CornerRadius = UDim.new(0, 6)
tabOnOffCorner.Parent = TabOnOffBtn

-- Container nội dung từng Tab
local UtilityPage = Instance.new("ScrollingFrame")
UtilityPage.Name = "UtilityPage"
UtilityPage.Size = UDim2.new(1, -16, 1, -86)
UtilityPage.Position = UDim2.fromOffset(8, 82)
UtilityPage.BackgroundTransparency = 1
UtilityPage.ScrollBarThickness = 4
UtilityPage.CanvasSize = UDim2.new(0, 0, 0, 0)
UtilityPage.AutomaticCanvasSize = Enum.AutomaticSize.Y
UtilityPage.Visible = true
UtilityPage.Parent = MainFrame

local utilLayout = Instance.new("UIListLayout")
utilLayout.Padding = UDim.new(0, 8)
utilLayout.SortOrder = Enum.SortOrder.LayoutOrder
utilLayout.Parent = UtilityPage

local OnOffPage = Instance.new("ScrollingFrame")
OnOffPage.Name = "OnOffPage"
OnOffPage.Size = UDim2.new(1, -16, 1, -86)
OnOffPage.Position = UDim2.fromOffset(8, 82)
OnOffPage.BackgroundTransparency = 1
OnOffPage.ScrollBarThickness = 4
OnOffPage.CanvasSize = UDim2.new(0, 0, 0, 0)
OnOffPage.AutomaticCanvasSize = Enum.AutomaticSize.Y
OnOffPage.Visible = false
OnOffPage.Parent = MainFrame

local onOffLayout = Instance.new("UIListLayout")
onOffLayout.Padding = UDim.new(0, 8)
onOffLayout.SortOrder = Enum.SortOrder.LayoutOrder
onOffLayout.Parent = OnOffPage

local function switchTab(tabName)
	local isUtil = (tabName == "Utility")
	UtilityPage.Visible = isUtil
	OnOffPage.Visible = not isUtil

	TabUtilityBtn.BackgroundColor3 = isUtil and Color3.fromRGB(52, 92, 220) or Color3.fromRGB(28, 31, 42)
	TabUtilityBtn.TextColor3 = isUtil and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(185, 190, 210)

	TabOnOffBtn.BackgroundColor3 = (not isUtil) and Color3.fromRGB(52, 92, 220) or Color3.fromRGB(28, 31, 42)
	TabOnOffBtn.TextColor3 = (not isUtil) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(185, 190, 210)
end

TabUtilityBtn.MouseButton1Click:Connect(function() switchTab("Utility") end)
TabOnOffBtn.MouseButton1Click:Connect(function() switchTab("OnOff") end)

CloseBtn.MouseButton1Click:Connect(function()
	MainFrame.Visible = false
end)

ToggleHubBtn.MouseButton1Click:Connect(function()
	MainFrame.Visible = not MainFrame.Visible
end)

-- ============================================================================
-- 6. HỆ THỐNG NÚT NỔI KÉO THẢ TỰ DO (FLOATING BUTTONS)
-- ============================================================================
local FloatingContainer = Instance.new("Frame")
FloatingContainer.Name = "FloatingButtonsContainer"
FloatingContainer.Size = UDim2.fromScale(1, 1)
FloatingContainer.BackgroundTransparency = 1
FloatingContainer.Parent = ScreenGui

local featureRegistry = {}

-- Hàm làm bất kỳ GuiObject nào có thể kéo thả tự do bằng chuột hoặc cảm ứng
local function makeDraggable(guiObj, onDragStateChanged)
	local dragging = false
	local moved = false
	local dragInput = nil
	local dragStart = Vector2.zero
	local startPos = UDim2.new()

	guiObj.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			moved = false
			dragStart = input.Position
			startPos = guiObj.Position
			if onDragStateChanged then
				onDragStateChanged(true, false)
			end

			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					local wasMoved = moved
					dragging = false
					moved = false
					if onDragStateChanged then
						onDragStateChanged(false, wasMoved)
					end
				end
			end)
		end
	end)

	guiObj.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)

	UIS.InputChanged:Connect(function(input)
		if input == dragInput and dragging then
			local delta = input.Position - dragStart
			if delta.Magnitude > 5 then
				moved = true
			end
			guiObj.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)
end

local function createFloatingButton(cfg)
	local btn = Instance.new("TextButton")
	btn.Name = "FloatBtn_" .. cfg.id
	btn.Size = UDim2.fromOffset(118, 42)
	btn.Position = cfg.defaultPos
	btn.BackgroundColor3 = Color3.fromRGB(32, 36, 48)
	btn.BackgroundTransparency = 0.1
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 12
	btn.TextColor3 = Color3.fromRGB(245, 247, 255)
	btn.TextWrapped = true
	btn.Visible = false
	btn.Active = true
	btn.Parent = FloatingContainer

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = btn

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1.5
	stroke.Color = Color3.fromRGB(90, 98, 125)
	stroke.Parent = btn

	local function refreshVisual()
		local active = cfg.getEnabled()
		btn.Text = cfg.shortName .. ": " .. (active and "ON" or "OFF")
		btn.BackgroundColor3 = active and Color3.fromRGB(36, 128, 76) or Color3.fromRGB(38, 41, 54)
		stroke.Color = active and Color3.fromRGB(85, 225, 135) or Color3.fromRGB(95, 102, 128)
	end

	local justDragged = false
	makeDraggable(btn, function(isDragging, wasMoved)
		if not isDragging and wasMoved then
			justDragged = true
			task.delay(0.05, function()
				justDragged = false
			end)
		end
	end)

	btn.MouseButton1Click:Connect(function()
		if justDragged then return end
		cfg.setEnabled(not cfg.getEnabled())
		refreshVisual()
	end)

	return {
		button = btn,
		refreshVisual = refreshVisual,
	}
end

-- Hàm thêm chức năng vào cả Tab Tiện Ích và Tab ON/OFF (kích hoạt nút nổi)
local function registerFeature(cfg)
	local floatObj = createFloatingButton(cfg)

	-- Card trong Tab Tiện Ích
	local card = Instance.new("Frame")
	card.Name = "Card_" .. cfg.id
	card.Size = UDim2.new(1, -6, 0, cfg.hasNumberInput and 74 or 44)
	card.BackgroundColor3 = Color3.fromRGB(30, 33, 44)
	card.BorderSizePixel = 0
	card.Parent = UtilityPage

	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UDim.new(0, 8)
	cardCorner.Parent = card

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, -96, 0, 32)
	nameLbl.Position = UDim2.fromOffset(10, 6)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = cfg.label
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextSize = 12
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.TextColor3 = Color3.fromRGB(238, 240, 250)
	nameLbl.Parent = card

	local toggleBtn = Instance.new("TextButton")
	toggleBtn.Size = UDim2.fromOffset(76, 28)
	toggleBtn.Position = UDim2.new(1, -86, 0, 8)
	toggleBtn.Font = Enum.Font.GothamBold
	toggleBtn.TextSize = 11
	toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	toggleBtn.Parent = card

	local tCorner = Instance.new("UICorner")
	tCorner.CornerRadius = UDim.new(0, 6)
	tCorner.Parent = toggleBtn

	local function syncFeatureUI()
		local en = cfg.getEnabled()
		toggleBtn.Text = en and "ON" or "OFF"
		toggleBtn.BackgroundColor3 = en and Color3.fromRGB(42, 148, 88) or Color3.fromRGB(145, 52, 58)
		floatObj.refreshVisual()
	end

	toggleBtn.MouseButton1Click:Connect(function()
		cfg.setEnabled(not cfg.getEnabled())
		syncFeatureUI()
	end)

	if cfg.hasNumberInput then
		local valLbl = Instance.new("TextLabel")
		valLbl.Size = UDim2.new(0.55, 0, 0, 24)
		valLbl.Position = UDim2.fromOffset(10, 42)
		valLbl.BackgroundTransparency = 1
		valLbl.Text = cfg.paramLabel .. ":"
		valLbl.Font = Enum.Font.Gotham
		valLbl.TextSize = 11
		valLbl.TextXAlignment = Enum.TextXAlignment.Left
		valLbl.TextColor3 = Color3.fromRGB(190, 195, 215)
		valLbl.Parent = card

		local box = Instance.new("TextBox")
		box.Size = UDim2.fromOffset(86, 24)
		box.Position = UDim2.new(1, -96, 0, 42)
		box.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
		box.Text = tostring(cfg.getParam())
		box.Font = Enum.Font.GothamBold
		box.TextSize = 11
		box.TextColor3 = Color3.fromRGB(240, 245, 255)
		box.ClearTextOnFocus = false
		box.Parent = card

		local bCorner = Instance.new("UICorner")
		bCorner.CornerRadius = UDim.new(0, 6)
		bCorner.Parent = box

		box.FocusLost:Connect(function()
			local num = tonumber(box.Text)
			if num then
				cfg.setParam(num)
			end
			box.Text = tostring(cfg.getParam())
		end)
	end

	-- Hàng điều khiển Nút Nổi trong Tab ON/OFF
	local onOffRow = Instance.new("Frame")
	onOffRow.Name = "FloatRow_" .. cfg.id
	onOffRow.Size = UDim2.new(1, -6, 0, 46)
	onOffRow.BackgroundColor3 = Color3.fromRGB(30, 33, 44)
	onOffRow.BorderSizePixel = 0
	onOffRow.Parent = OnOffPage

	local rowCorner = Instance.new("UICorner")
	rowCorner.CornerRadius = UDim.new(0, 8)
	rowCorner.Parent = onOffRow

	local rowLbl = Instance.new("TextLabel")
	rowLbl.Size = UDim2.new(1, -138, 1, 0)
	rowLbl.Position = UDim2.fromOffset(10, 0)
	rowLbl.BackgroundTransparency = 1
	rowLbl.Text = "Nút nổi: " .. cfg.shortName
	rowLbl.Font = Enum.Font.GothamBold
	rowLbl.TextSize = 12
	rowLbl.TextXAlignment = Enum.TextXAlignment.Left
	rowLbl.TextColor3 = Color3.fromRGB(238, 240, 250)
	rowLbl.Parent = onOffRow

	local resetPosBtn = Instance.new("TextButton")
	resetPosBtn.Size = UDim2.fromOffset(42, 28)
	resetPosBtn.Position = UDim2.new(1, -130, 0.5, -14)
	resetPosBtn.BackgroundColor3 = Color3.fromRGB(52, 56, 74)
	resetPosBtn.Text = "Reset"
	resetPosBtn.Font = Enum.Font.GothamBold
	resetPosBtn.TextSize = 10
	resetPosBtn.TextColor3 = Color3.fromRGB(220, 225, 245)
	resetPosBtn.Parent = onOffRow

	local rCorner = Instance.new("UICorner")
	rCorner.CornerRadius = UDim.new(0, 6)
	rCorner.Parent = resetPosBtn

	resetPosBtn.MouseButton1Click:Connect(function()
		floatObj.button.Position = cfg.defaultPos
	end)

	local floatSwitch = Instance.new("TextButton")
	floatSwitch.Size = UDim2.fromOffset(76, 28)
	floatSwitch.Position = UDim2.new(1, -82, 0.5, -14)
	floatSwitch.Font = Enum.Font.GothamBold
	floatSwitch.TextSize = 11
	floatSwitch.TextColor3 = Color3.fromRGB(255, 255, 255)
	floatSwitch.Parent = onOffRow

	local fsCorner = Instance.new("UICorner")
	fsCorner.CornerRadius = UDim.new(0, 6)
	fsCorner.Parent = floatSwitch

	local floatEnabled = false
	local function syncFloatSwitch()
		floatObj.button.Visible = floatEnabled
		floatSwitch.Text = floatEnabled and "ON" or "OFF"
		floatSwitch.BackgroundColor3 = floatEnabled and Color3.fromRGB(52, 120, 225) or Color3.fromRGB(68, 72, 90)
		floatObj.refreshVisual()
	end

	floatSwitch.MouseButton1Click:Connect(function()
		floatEnabled = not floatEnabled
		syncFloatSwitch()
	end)

	cfg.onExternalStateChanged = function()
		syncFeatureUI()
	end

	syncFeatureUI()
	syncFloatSwitch()

	featureRegistry[cfg.id] = {
		setFloatEnabled = function(state)
			floatEnabled = (state == true)
			syncFloatSwitch()
		end,
		resetPosition = function()
			floatObj.button.Position = cfg.defaultPos
		end,
	}
end

-- Đăng ký các chức năng vào Tab Tiện Ích + Tab ON/OFF
registerFeature({
	id = "AllModIm",
	label = "All Mod IM",
	shortName = "Mod IM",
	defaultPos = UDim2.fromOffset(360, 80),
	getEnabled = ModImModule.IsEnabled,
	setEnabled = ModImModule.SetEnabled,
	hasNumberInput = true,
	paramLabel = "Phạm vi (MOD_RANGE)",
	getParam = ModImModule.GetRange,
	setParam = ModImModule.SetRange,
})

registerFeature({
	id = "FlyAir",
	label = "Fly Air (E/Q hoặc ▲/▼)",
	shortName = "Fly Air",
	defaultPos = UDim2.fromOffset(360, 132),
	getEnabled = FlyAirModule.IsEnabled,
	setEnabled = FlyAirModule.SetEnabled,
	hasNumberInput = true,
	paramLabel = "Tốc độ bay (FLY_SPEED)",
	getParam = FlyAirModule.GetSpeed,
	setParam = FlyAirModule.SetSpeed,
})

registerFeature({
	id = "FlyDown",
	label = "Fly Down (NoClip + E/Q)",
	shortName = "Fly Down",
	defaultPos = UDim2.fromOffset(360, 184),
	getEnabled = FlyDownModule.IsEnabled,
	setEnabled = FlyDownModule.SetEnabled,
	hasNumberInput = true,
	paramLabel = "Độ sâu (DOWN_DEPTH)",
	getParam = FlyDownModule.GetDepth,
	setParam = FlyDownModule.SetDepth,
})

registerFeature({
	id = "Speed",
	label = "Speed (WalkSpeed)",
	shortName = "Speed",
	defaultPos = UDim2.fromOffset(360, 236),
	getEnabled = SpeedModule.IsEnabled,
	setEnabled = SpeedModule.SetEnabled,
	hasNumberInput = true,
	paramLabel = "Tốc độ chạy (WALK_SPEED)",
	getParam = SpeedModule.GetSpeed,
	setParam = SpeedModule.SetSpeed,
})

-- Nút bật/tắt tất cả nút nổi nhanh ở cuối Tab ON/OFF
do
	local bulkFrame = Instance.new("Frame")
	bulkFrame.Name = "BulkFloatControls"
	bulkFrame.Size = UDim2.new(1, -6, 0, 42)
	bulkFrame.BackgroundColor3 = Color3.fromRGB(26, 29, 38)
	bulkFrame.BorderSizePixel = 0
	bulkFrame.Parent = OnOffPage

	local bCorner = Instance.new("UICorner")
	bCorner.CornerRadius = UDim.new(0, 8)
	bCorner.Parent = bulkFrame

	local allOnBtn = Instance.new("TextButton")
	allOnBtn.Size = UDim2.new(0.5, -8, 1, -10)
	allOnBtn.Position = UDim2.fromOffset(5, 5)
	allOnBtn.BackgroundColor3 = Color3.fromRGB(46, 130, 215)
	allOnBtn.Text = "Hiện All Nút Nổi"
	allOnBtn.Font = Enum.Font.GothamBold
	allOnBtn.TextSize = 11
	allOnBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	allOnBtn.Parent = bulkFrame

	local aCorner = Instance.new("UICorner")
	aCorner.CornerRadius = UDim.new(0, 6)
	aCorner.Parent = allOnBtn

	local allOffBtn = Instance.new("TextButton")
	allOffBtn.Size = UDim2.new(0.5, -8, 1, -10)
	allOffBtn.Position = UDim2.new(0.5, 3, 0, 5)
	allOffBtn.BackgroundColor3 = Color3.fromRGB(75, 80, 100)
	allOffBtn.Text = "Ẩn All Nút Nổi"
	allOffBtn.Font = Enum.Font.GothamBold
	allOffBtn.TextSize = 11
	allOffBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	allOffBtn.Parent = bulkFrame

	local oCorner = Instance.new("UICorner")
	oCorner.CornerRadius = UDim.new(0, 6)
	oCorner.Parent = allOffBtn

	allOnBtn.MouseButton1Click:Connect(function()
		for _, item in pairs(featureRegistry) do
			item.setFloatEnabled(true)
		end
	end)

	allOffBtn.MouseButton1Click:Connect(function()
		for _, item in pairs(featureRegistry) do
			item.setFloatEnabled(false)
		end
	end)
end

-- Đồng bộ callback khi trạng thái chức năng thay đổi từ bên ngoài
ModImModule.OnStateChanged = function()
	-- đồng bộ tự động qua getter
end