local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()
local selectedTheme = "Default"

local Window = Rayfield:CreateWindow({
	Name = "99 Nights In The Forest - Buy menk_fanclub ",
	Icon = 0,
	LoadingTitle = "99 Nights In The Forest",
	LoadingSubtitle = "Script By menk_fanclub",
	Theme = selectedTheme,

	DisableRayfieldPrompts = false,
	DisableBuildWarnings = false,

	ConfigurationSaving = {
		Enabled = true,
		FolderName = "SaverNITF",
		FileName = "K"
	},

	Discord = {
		Enabled = false,
		Invite = "noinvitelink",
		RememberJoins = true
	},

	KeySystem = false,
	KeySettings = {
		Title = "Untitled",
		Subtitle = "Key System",
		Note = "No method of obtaining the key is provided",
		FileName = "Key",
		SaveKey = true,
		GrabKeyFromSite = false,
		Key = {
			"Hello"
		}
	}
})

local InfoTab = Window:CreateTab("Info")
local PlayerTab = Window:CreateTab("Player")
local EspTab = Window:CreateTab("Esp")
local GameTab = Window:CreateTab("Game")
local BringItemTab = Window:CreateTab("Bring Item")
local DiscordTab = Window:CreateTab("Discord")
local SettingsTab = Window:CreateTab("Settings")

local ActiveEspItems, ActiveDistanceEsp, ActiveEspEnemy, ActiveEspChildren, ActiveEspPeltTrader, ActivateFly, AlrActivatedFlyPC, ActiveNoCooldownPrompt, ActiveNoFog,
ActiveAutoChopTree, ActiveKillAura, ActivateInfiniteJump, ActiveNoclip, ActiveSpeedBoost = false, false, false, false, false, false, false, false, false, false, false, false, false, false

local ParagraphInfoServer = InfoTab:CreateParagraph({
	Title = "Info",
	Content = "Loading"
})

local DistanceForKillAura = 25
local DistanceForAutoChopTree = 25

Rayfield:Notify({
	Title = "Cheat Version",
	Content = "V.0.17",
	Duration = 2.5,
	Image = "rewind",
})

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

local function getServerInfo()
	local playerCount = #Players:GetPlayers()
	local maxPlayers = Players.MaxPlayers
	local isStudio = RunService:IsStudio()

	return {
		PlaceId = game.PlaceId,
		JobId = game.JobId,
		IsStudio = isStudio,
		CurrentPlayers = playerCount,
		MaxPlayers = maxPlayers
	}
end

local IYMouse = LocalPlayer:GetMouse()
local FLYING = false
local QEfly = true
local iyflyspeed = 1
local vehicleflyspeed = 1
local flyKeyDown, flyKeyUp

local function sFLY(vfly)
	repeat task.wait() until LocalPlayer and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	repeat task.wait() until IYMouse
	if flyKeyDown or flyKeyUp then
		if flyKeyDown then flyKeyDown:Disconnect() end
		if flyKeyUp then flyKeyUp:Disconnect() end
	end

	local T = LocalPlayer.Character:WaitForChild("HumanoidRootPart")
	local CONTROL = { F = 0, B = 0, L = 0, R = 0, Q = 0, E = 0 }
	local lCONTROL = { F = 0, B = 0, L = 0, R = 0, Q = 0, E = 0 }
	local SPEED = 0

	local function FLY()
		FLYING = true
		local BG = Instance.new("BodyGyro")
		local BV = Instance.new("BodyVelocity")
		BG.P = 9e4
		BG.Parent = T
		BV.Parent = T
		BG.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
		BG.CFrame = T.CFrame
		BV.Velocity = Vector3.new(0, 0, 0)
		BV.MaxForce = Vector3.new(9e9, 9e9, 9e9)

		task.spawn(function()
			repeat
				task.wait()
				if not vfly and LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") then
					LocalPlayer.Character:FindFirstChildOfClass("Humanoid").PlatformStand = true
				end
				if CONTROL.L + CONTROL.R ~= 0 or CONTROL.F + CONTROL.B ~= 0 or CONTROL.Q + CONTROL.E ~= 0 then
					SPEED = 50
				elseif SPEED ~= 0 then
					SPEED = 0
				end
				if (CONTROL.L + CONTROL.R) ~= 0 or (CONTROL.F + CONTROL.B) ~= 0 or (CONTROL.Q + CONTROL.E) ~= 0 then
					BV.Velocity = ((workspace.CurrentCamera.CoordinateFrame.lookVector * (CONTROL.F + CONTROL.B)) + ((workspace.CurrentCamera.CoordinateFrame * CFrame.new(CONTROL.L + CONTROL.R, (CONTROL.F + CONTROL.B + CONTROL.Q + CONTROL.E) * 0.2, 0).p) - workspace.CurrentCamera.CoordinateFrame.p)) * SPEED
					lCONTROL = { F = CONTROL.F, B = CONTROL.B, L = CONTROL.L, R = CONTROL.R }
				elseif (CONTROL.L + CONTROL.R) == 0 and (CONTROL.F + CONTROL.B) == 0 and (CONTROL.Q + CONTROL.E) == 0 and SPEED ~= 0 then
					BV.Velocity = ((workspace.CurrentCamera.CoordinateFrame.lookVector * (lCONTROL.F + lCONTROL.B)) + ((workspace.CurrentCamera.CoordinateFrame * CFrame.new(lCONTROL.L + lCONTROL.R, (lCONTROL.F + lCONTROL.B + CONTROL.Q + CONTROL.E) * 0.2, 0).p) - workspace.CurrentCamera.CoordinateFrame.p)) * SPEED
				else
					BV.Velocity = Vector3.new(0, 0, 0)
				end
				BG.CFrame = workspace.CurrentCamera.CoordinateFrame
			until not FLYING

			CONTROL = { F = 0, B = 0, L = 0, R = 0, Q = 0, E = 0 }
			lCONTROL = { F = 0, B = 0, L = 0, R = 0, Q = 0, E = 0 }
			SPEED = 0
			pcall(function() BG:Destroy() end)
			pcall(function() BV:Destroy() end)
			if LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") then
				LocalPlayer.Character:FindFirstChildOfClass("Humanoid").PlatformStand = false
			end
		end)
	end

	flyKeyDown = IYMouse.KeyDown:Connect(function(KEY)
		if KEY:lower() == "w" then
			CONTROL.F = (vfly and vehicleflyspeed or iyflyspeed)
		elseif KEY:lower() == "s" then
			CONTROL.B = -(vfly and vehicleflyspeed or iyflyspeed)
		elseif KEY:lower() == "a" then
			CONTROL.L = -(vfly and vehicleflyspeed or iyflyspeed)
		elseif KEY:lower() == "d" then
			CONTROL.R = (vfly and vehicleflyspeed or iyflyspeed)
		elseif QEfly and KEY:lower() == "e" then
			CONTROL.Q = (vfly and vehicleflyspeed or iyflyspeed) * 2
		elseif QEfly and KEY:lower() == "q" then
			CONTROL.E = -(vfly and vehicleflyspeed or iyflyspeed) * 2
		end
		pcall(function() workspace.CurrentCamera.CameraType = Enum.CameraType.Track end)
	end)

	flyKeyUp = IYMouse.KeyUp:Connect(function(KEY)
		if KEY:lower() == "w" then
			CONTROL.F = 0
		elseif KEY:lower() == "s" then
			CONTROL.B = 0
		elseif KEY:lower() == "a" then
			CONTROL.L = 0
		elseif KEY:lower() == "d" then
			CONTROL.R = 0
		elseif KEY:lower() == "e" then
			CONTROL.Q = 0
		elseif KEY:lower() == "q" then
			CONTROL.E = 0
		end
	end)

	FLY()
end

local function NOFLY()
	FLYING = false
	if flyKeyDown then flyKeyDown:Disconnect() end
	if flyKeyUp then flyKeyUp:Disconnect() end
	if LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") then
		LocalPlayer.Character:FindFirstChildOfClass("Humanoid").PlatformStand = false
	end
	pcall(function() workspace.CurrentCamera.CameraType = Enum.CameraType.Custom end)
end

local velocityHandlerName = "BodyVelocity"
local gyroHandlerName = "BodyGyro"
local mfly1, mfly2

local function UnMobileFly()
	pcall(function()
		FLYING = false
		local root = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if root then
			if root:FindFirstChild(velocityHandlerName) then root:FindFirstChild(velocityHandlerName):Destroy() end
			if root:FindFirstChild(gyroHandlerName) then root:FindFirstChild(gyroHandlerName):Destroy() end
		end
		local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildWhichIsA("Humanoid")
		if hum then hum.PlatformStand = false end
		if mfly1 then mfly1:Disconnect() end
		if mfly2 then mfly2:Disconnect() end
	end)
end

local function MobileFly()
	UnMobileFly()
	FLYING = true

	local root = LocalPlayer.Character:WaitForChild("HumanoidRootPart")
	local camera = workspace.CurrentCamera
	local v3none = Vector3.new()
	local v3zero = Vector3.new(0, 0, 0)
	local v3inf = Vector3.new(9e9, 9e9, 9e9)

	local controlModule = require(LocalPlayer.PlayerScripts:WaitForChild("PlayerModule"):WaitForChild("ControlModule"))
	local bv = Instance.new("BodyVelocity")
	bv.Name = velocityHandlerName
	bv.Parent = root
	bv.MaxForce = v3zero
	bv.Velocity = v3zero

	local bg = Instance.new("BodyGyro")
	bg.Name = gyroHandlerName
	bg.Parent = root
	bg.MaxTorque = v3inf
	bg.P = 1000
	bg.D = 50

	mfly1 = LocalPlayer.CharacterAdded:Connect(function(newChar)
		local newRoot = newChar:WaitForChild("HumanoidRootPart")
		local nbv = Instance.new("BodyVelocity")
		nbv.Name = velocityHandlerName
		nbv.Parent = newRoot
		nbv.MaxForce = v3zero
		nbv.Velocity = v3zero

		local nbg = Instance.new("BodyGyro")
		nbg.Name = gyroHandlerName
		nbg.Parent = newRoot
		nbg.MaxTorque = v3inf
		nbg.P = 1000
		nbg.D = 50
	end)

	mfly2 = RunService.RenderStepped:Connect(function()
		root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		camera = workspace.CurrentCamera
		local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildWhichIsA("Humanoid")
		if humanoid and root and camera and root:FindFirstChild(velocityHandlerName) and root:FindFirstChild(gyroHandlerName) then
			local VelocityHandler = root:FindFirstChild(velocityHandlerName)
			local GyroHandler = root:FindFirstChild(gyroHandlerName)

			VelocityHandler.MaxForce = v3inf
			GyroHandler.MaxTorque = v3inf
			humanoid.PlatformStand = true
			GyroHandler.CFrame = camera.CoordinateFrame
			VelocityHandler.Velocity = v3none

			local direction = controlModule:GetMoveVector()
			if direction.X ~= 0 then
				VelocityHandler.Velocity = VelocityHandler.Velocity + camera.CFrame.RightVector * (direction.X * (iyflyspeed * 50))
			end
			if direction.Z ~= 0 then
				VelocityHandler.Velocity = VelocityHandler.Velocity - camera.CFrame.LookVector * (direction.Z * (iyflyspeed * 50))
			end
		end
	end)
end

local function CreateEsp(Char, Color, Text, Parent, offsetY)
	if not Char or not Parent then return end
	if Char:FindFirstChild("ESP_Highlight") and Parent:FindFirstChild("ESP") then return end

	local highlight = Char:FindFirstChild("ESP_Highlight") or Instance.new("Highlight")
	highlight.Name = "ESP_Highlight"
	highlight.Adornee = Char
	highlight.FillColor = Color
	highlight.FillTransparency = 1
	highlight.OutlineColor = Color
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Enabled = true
	highlight.Parent = Char

	local billboard = Parent:FindFirstChild("ESP") or Instance.new("BillboardGui")
	billboard.Name = "ESP"
	billboard.Size = UDim2.new(0, 120, 0, 25)
	billboard.AlwaysOnTop = true
	billboard.StudsOffset = Vector3.new(0, offsetY or 2, 0)
	billboard.Adornee = Parent
	billboard.Enabled = true
	billboard.Parent = Parent

	local label = billboard:FindFirstChildOfClass("TextLabel") or Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = Text
	label.TextColor3 = Color
	label.TextScaled = true
	label.Parent = billboard

	task.spawn(function()
		while highlight and highlight.Parent and billboard and billboard.Parent and Parent and Parent.Parent do
			local camera = workspace.CurrentCamera
			local cameraPosition = camera and camera.CFrame.Position
			if cameraPosition and Parent:IsA("BasePart") then
				local distance = (cameraPosition - Parent.Position).Magnitude
				if ActiveDistanceEsp then
					label.Text = Text .. " (" .. math.floor(distance + 0.5) .. " m)"
				else
					label.Text = Text
				end
			end
			task.wait(0.1)
		end
	end)
end

local function KeepEsp(Char, Parent)
	if Char and Char:FindFirstChild("ESP_Highlight") then
		Char:FindFirstChild("ESP_Highlight"):Destroy()
	end
	if Parent and Parent:FindFirstChild("ESP") then
		Parent:FindFirstChild("ESP"):Destroy()
	end
end

local function copyToClipboard(text)
	if setclipboard then
		setclipboard(text)
	else
		warn("setclipboard is not supported in this environment.")
	end
end

DiscordTab:CreateButton({
	Name = "Discord Link",
	Callback = function()
		copyToClipboard("https://discord.gg/E2TqYRsRP4")
	end,
})

PlayerTab:CreateToggle({
	Name = "Noclip",
	CurrentValue = false,
	Flag = "ButtonNoclip",
	Callback = function(Value)
		ActiveNoclip = Value
		task.spawn(function()
			while ActiveNoclip do
				local char = LocalPlayer.Character
				if char then
					for _, part in pairs(char:GetDescendants()) do
						if part:IsA("BasePart") and part.CanCollide then
							part.CanCollide = false
						end
					end
				end
				task.wait(0.1)
			end
			local char = LocalPlayer.Character
			if char then
				for _, part in pairs(char:GetDescendants()) do
					if part:IsA("BasePart") and not part.CanCollide then
						part.CanCollide = true
					end
				end
			end
		end)
	end,
})

UserInputService.JumpRequest:Connect(function()
	if ActivateInfiniteJump and LocalPlayer.Character then
		local humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end
end)

PlayerTab:CreateToggle({
	Name = "Infinite Jump",
	CurrentValue = false,
	Flag = "ButtonInfiniteJump",
	Callback = function(Value)
		ActivateInfiniteJump = Value
	end,
})

EspTab:CreateToggle({
	Name = "Items Esp",
	CurrentValue = false,
	Flag = "EspItems",
	Callback = function(Value)
		ActiveEspItems = Value
		task.spawn(function()
			while ActiveEspItems do
				local itemsFolder = workspace:FindFirstChild("Items")
				if itemsFolder then
					for _, Obj in pairs(itemsFolder:GetChildren()) do
						if Obj:IsA("Model") and Obj.PrimaryPart then
							CreateEsp(Obj, Color3.fromRGB(255, 255, 0), Obj.Name, Obj.PrimaryPart, 2)
						end
					end
				end
				task.wait(0.1)
			end
			local itemsFolder = workspace:FindFirstChild("Items")
			if itemsFolder then
				for _, Obj in pairs(itemsFolder:GetChildren()) do
					if Obj:IsA("Model") and Obj.PrimaryPart then
						KeepEsp(Obj, Obj.PrimaryPart)
					end
				end
			end
		end)
	end,
})

local function isSpecialCharacter(name)
	return name == "Lost Child" or name == "Lost Child2" or name == "Lost Child3" or name == "Lost Child4" or name == "Pelt Trader"
end

EspTab:CreateToggle({
	Name = "Enemy Esp",
	CurrentValue = false,
	Flag = "EspEnemy",
	Callback = function(Value)
		ActiveEspEnemy = Value
		task.spawn(function()
			while ActiveEspEnemy do
				local charsFolder = workspace:FindFirstChild("Characters")
				if charsFolder then
					for _, Obj in pairs(charsFolder:GetChildren()) do
						if Obj:IsA("Model") and Obj.PrimaryPart and not isSpecialCharacter(Obj.Name) then
							CreateEsp(Obj, Color3.fromRGB(255, 0, 0), Obj.Name, Obj.PrimaryPart, 2)
						end
					end
				end
				task.wait(0.1)
			end
			local charsFolder = workspace:FindFirstChild("Characters")
			if charsFolder then
				for _, Obj in pairs(charsFolder:GetChildren()) do
					if Obj:IsA("Model") and Obj.PrimaryPart and not isSpecialCharacter(Obj.Name) then
						KeepEsp(Obj, Obj.PrimaryPart)
					end
				end
			end
		end)
	end,
})

EspTab:CreateToggle({
	Name = "Childrens Esp",
	CurrentValue = false,
	Flag = "EspChildrens",
	Callback = function(Value)
		ActiveEspChildren = Value
		task.spawn(function()
			while ActiveEspChildren do
				local charsFolder = workspace:FindFirstChild("Characters")
				if charsFolder then
					for _, Obj in pairs(charsFolder:GetChildren()) do
						if Obj:IsA("Model") and Obj.PrimaryPart and string.find(Obj.Name, "Lost Child", 1, true) then
							CreateEsp(Obj, Color3.fromRGB(0, 255, 0), Obj.Name, Obj.PrimaryPart, 2)
						end
					end
				end
				task.wait(0.1)
			end
			local charsFolder = workspace:FindFirstChild("Characters")
			if charsFolder then
				for _, Obj in pairs(charsFolder:GetChildren()) do
					if Obj:IsA("Model") and Obj.PrimaryPart and string.find(Obj.Name, "Lost Child", 1, true) then
						KeepEsp(Obj, Obj.PrimaryPart)
					end
				end
			end
		end)
	end,
})

EspTab:CreateToggle({
	Name = "Pelt Trader Esp",
	CurrentValue = false,
	Flag = "EspPeltTrader",
	Callback = function(Value)
		ActiveEspPeltTrader = Value
		task.spawn(function()
			while ActiveEspPeltTrader do
				local charsFolder = workspace:FindFirstChild("Characters")
				if charsFolder then
					for _, Obj in pairs(charsFolder:GetChildren()) do
						if Obj:IsA("Model") and Obj.PrimaryPart and Obj.Name == "Pelt Trader" then
							CreateEsp(Obj, Color3.fromRGB(0, 255, 255), Obj.Name, Obj.PrimaryPart, 2)
						end
					end
				end
				task.wait(0.1)
			end
			local charsFolder = workspace:FindFirstChild("Characters")
			if charsFolder then
				for _, Obj in pairs(charsFolder:GetChildren()) do
					if Obj:IsA("Model") and Obj.PrimaryPart and Obj.Name == "Pelt Trader" then
						KeepEsp(Obj, Obj.PrimaryPart)
					end
				end
			end
		end)
	end,
})

local function bringModelsFromFolder(folder, predicate)
	if not folder or not LocalPlayer.Character then return end
	local hrp = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	for _, Obj in pairs(folder:GetChildren()) do
		if Obj:IsA("Model") and Obj.PrimaryPart and predicate(Obj) then
			Obj.PrimaryPart.CFrame = hrp.CFrame
		end
	end
end

local function addBringButton(name, folderGetter, predicate, delayEach)
	BringItemTab:CreateButton({
		Name = name,
		Callback = function()
			task.spawn(function()
				local folder = folderGetter()
				if not folder or not LocalPlayer.Character then return end
				local hrp = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
				if not hrp then return end

				for _, Obj in pairs(folder:GetChildren()) do
					if Obj:IsA("Model") and Obj.PrimaryPart and predicate(Obj) then
						Obj.PrimaryPart.CFrame = hrp.CFrame
						if delayEach then
							task.wait(delayEach)
						end
					end
				end
			end)
		end,
	})
end

addBringButton("Bring All Items", function() return workspace:FindFirstChild("Items") end, function() return true end)
addBringButton("Bring All Logs", function() return workspace:FindFirstChild("Items") end, function(o) return o.Name == "Log" end)
addBringButton("Bring All Coal", function() return workspace:FindFirstChild("Items") end, function(o) return o.Name == "Coal" end, 0.1)
addBringButton("Bring All Fuel Canister", function() return workspace:FindFirstChild("Items") end, function(o) return o.Name == "Fuel Canister" end)
addBringButton("Bring All Carrot", function() return workspace:FindFirstChild("Items") end, function(o) return o.Name == "Carrot" end)
addBringButton("Bring All Fuel", function() return workspace:FindFirstChild("Items") end, function(o)
	return o.Name == "Log" or o.Name == "Fuel Canister" or o.Name == "Coal" or o.Name == "Oil Barrel"
end)
addBringButton("Bring All Scraps", function() return workspace:FindFirstChild("Items") end, function(o)
	return o.Name == "Tyre" or o.Name == "Sheet Metal" or o.Name == "Broken Fan" or o.Name == "Bolt" or o.Name == "Old Radio" or o.Name == "UFO Junk" or o.Name == "UFO Scrap" or o.Name == "Broken Microwave"
end)
addBringButton("Bring All Ammo", function() return workspace:FindFirstChild("Items") end, function(o)
	return o.Name == "Rifle Ammo" or o.Name == "Revolver Ammo"
end)
addBringButton("Bring All Guns", function() return workspace:FindFirstChild("Items") end, function(o)
	return o.Name == "Rifle" or o.Name == "Revolver"
end)
addBringButton("Bring All Children", function() return workspace:FindFirstChild("Characters") end, function(o)
	return string.find(o.Name, "Lost Child", 1, true) ~= nil
end)
addBringButton("Bring All Foods", function() return workspace:FindFirstChild("Items") end, function(o)
	return o.Name == "Cake" or o.Name == "Carrot" or o.Name == "Morsel" or o.Name == "Meat? Sandwich"
end)
addBringButton("Bring All Body", function() return workspace:FindFirstChild("Items") end, function(o)
	return o.Name == "Leather Body" or o.Name == "Iron Body"
end)
addBringButton("Bring All Bandage", function() return workspace:FindFirstChild("Items") end, function(o) return o.Name == "Bandage" end, 0.1)
addBringButton("Bring All Medkit", function() return workspace:FindFirstChild("Items") end, function(o) return o.Name == "MedKit" end)
addBringButton("Bring All Coins", function() return workspace:FindFirstChild("Items") end, function(o) return o.Name == "Coin Stack" end)
addBringButton("Bring All Old Radio", function() return workspace:FindFirstChild("Items") end, function(o) return o.Name == "Old Radio" end)
addBringButton("Bring All Tyre", function() return workspace:FindFirstChild("Items") end, function(o) return o.Name == "Tyre" end)
addBringButton("Bring All Broken Fan", function() return workspace:FindFirstChild("Items") end, function(o) return o.Name == "Broken Fan" end)
addBringButton("Bring All Broken Microwave", function() return workspace:FindFirstChild("Items") end, function(o) return o.Name == "Broken Microwave" end)
addBringButton("Bring All Bolt", function() return workspace:FindFirstChild("Items") end, function(o) return o.Name == "Bolt" end)
addBringButton("Bring All Sheet Metal", function() return workspace:FindFirstChild("Items") end, function(o) return o.Name == "Sheet Metal" end)
addBringButton("Bring All SeedBox", function() return workspace:FindFirstChild("Items") end, function(o) return o.Name == "Seed Box" end)
addBringButton("Bring All Chair", function() return workspace:FindFirstChild("Items") end, function(o) return o.Name == "Chair" end)

local TextBoxText = ""
local Label = BringItemTab:CreateLabel("Item Is In The Map: No (x0)", "rewind")

BringItemTab:CreateInput({
	Name = "TextBox",
	CurrentValue = "",
	PlaceholderText = "Put a name only 1 for bring it on you(use the esp for the name)",
	RemoveTextAfterFocusLost = false,
	Flag = "Textbox1",
	Callback = function(Text)
		TextBoxText = Text
		local isInTheMap = "no"
		local count = 0
		local itemsFolder = workspace:FindFirstChild("Items")
		if itemsFolder then
			for _, Obj in pairs(itemsFolder:GetChildren()) do
				if Obj.Name == TextBoxText and Obj:IsA("Model") and Obj.PrimaryPart then
					count += 1
					isInTheMap = "yes"
				end
			end
		end
		Label:Set("Item Is In The Map: " .. isInTheMap .. " (x" .. count .. ")", "rewind")
	end,
})

BringItemTab:CreateButton({
	Name = "Bring All the item with the name you choosed",
	Callback = function()
		task.spawn(function()
			bringModelsFromFolder(workspace:FindFirstChild("Items"), function(o)
				return o.Name == TextBoxText
			end)
		end)
	end,
})

local ValueSpeed = 16
local OldSpeed = 16

PlayerTab:CreateSlider({
	Name = "Player Speed",
	Range = { 0, 500 },
	Increment = 1,
	Suffix = "Speeds",
	CurrentValue = 16,
	Flag = "Slider1",
	Callback = function(Value)
		ValueSpeed = Value
	end,
})

PlayerTab:CreateToggle({
	Name = "Active Modifying Player Speed",
	CurrentValue = false,
	Flag = "ButtonSpeed",
	Callback = function(Value)
		ActiveSpeedBoost = Value
		task.spawn(function()
			local char = LocalPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum and hum.WalkSpeed > 0 then
				OldSpeed = hum.WalkSpeed
			end
			while ActiveSpeedBoost do
				local curChar = LocalPlayer.Character
				local curHum = curChar and curChar:FindFirstChildOfClass("Humanoid")
				if curHum then
					curHum.WalkSpeed = ValueSpeed
				end
				task.wait(0.1)
			end
			local endChar = LocalPlayer.Character
			local endHum = endChar and endChar:FindFirstChildOfClass("Humanoid")
			if endHum then
				endHum.WalkSpeed = OldSpeed
			end
		end)
	end,
})

PlayerTab:CreateSlider({
	Name = "Fly Speed(Recommended to put 1 or below 5!)",
	Range = { 0, 10 },
	Increment = 0.1,
	Suffix = "Fly Speed",
	CurrentValue = 1,
	Flag = "Slider2",
	Callback = function(Value)
		iyflyspeed = Value
	end,
})

PlayerTab:CreateToggle({
	Name = "Fly",
	CurrentValue = false,
	Flag = "ButtonFly",
	Callback = function(Value)
		ActivateFly = Value
		task.spawn(function()
			if not FLYING and ActivateFly then
				if UserInputService.TouchEnabled then
					MobileFly()
				else
					if not AlrActivatedFlyPC then
						AlrActivatedFlyPC = true
						Rayfield:Notify({
							Title = "Fly",
							Content = "When you enable to fly you can press F to fly/unfly (it won't disable the button!)",
							Duration = 5,
							Image = "rewind",
						})
					end
					NOFLY()
					task.wait()
					sFLY()
				end
			elseif FLYING and not ActivateFly then
				if UserInputService.TouchEnabled then
					UnMobileFly()
				else
					NOFLY()
				end
			end
		end)
	end,
})

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.F and ActivateFly then
		if not FLYING then
			if UserInputService.TouchEnabled then
				MobileFly()
			else
				NOFLY()
				task.wait()
				sFLY()
			end
		else
			if UserInputService.TouchEnabled then
				UnMobileFly()
			else
				NOFLY()
			end
		end
	end
end)

PlayerTab:CreateToggle({
	Name = "Instant Prompt",
	CurrentValue = false,
	Flag = "NoCooldownPrompt1",
	Callback = function(Value)
		ActiveNoCooldownPrompt = Value
		task.spawn(function()
			if ActiveNoCooldownPrompt then
				for _, Assets in pairs(workspace:GetDescendants()) do
					if Assets:IsA("ProximityPrompt") and Assets.HoldDuration ~= 0 then
						Assets:SetAttribute("HoldDurationOld", Assets.HoldDuration)
						Assets.HoldDuration = 0
					end
				end
			else
				for _, Assets in pairs(workspace:GetDescendants()) do
					if Assets:IsA("ProximityPrompt") and Assets:GetAttribute("HoldDurationOld") and Assets:GetAttribute("HoldDurationOld") ~= 0 then
						Assets.HoldDuration = Assets:GetAttribute("HoldDurationOld")
					end
				end
			end
		end)
	end,
})

PlayerTab:CreateToggle({
	Name = "No Fog",
	CurrentValue = false,
	Flag = "NoFog1",
	Callback = function(Value)
		ActiveNoFog = Value
		task.spawn(function()
			while ActiveNoFog do
				local mapFolder = workspace:FindFirstChild("Map")
				local boundaries = mapFolder and mapFolder:FindFirstChild("Boundaries")
				if boundaries then
					for _, part in pairs(boundaries:GetChildren()) do
						if part:IsA("BasePart") then
							part:Destroy()
						end
					end
				end
				task.wait(0.1)
			end
		end)
	end,
})

GameTab:CreateParagraph({
	Title = "Note",
	Content = "For Auto Chop Tree and kill aura work equip any of axe and it will work!"
})

GameTab:CreateSlider({
	Name = "Distance For Kill Aura",
	Range = { 25, 10000 },
	Increment = 0.1,
	Suffix = "Distance",
	CurrentValue = 25,
	Flag = "KillAuraD2",
	Callback = function(Value)
		DistanceForKillAura = Value
	end,
})

local function getEquippedOrInventoryAxe()
	local char = LocalPlayer.Character
	local inv = LocalPlayer:FindFirstChild("Inventory")
	if char then
		for _, tool in pairs(char:GetChildren()) do
			if tool:IsA("Tool") and (string.find(tool.Name, "Axe", 1, true) or tool.Name == "Chainsaw") then
				return tool
			end
		end
	end
	if inv then
		return inv:FindFirstChild("Old Axe") or inv:FindFirstChild("Good Axe") or inv:FindFirstChild("Strong Axe") or inv:FindFirstChild("Chainsaw")
	end
	return nil
end

GameTab:CreateToggle({
	Name = "Kill Aura",
	CurrentValue = false,
	Flag = "KillAura1",
	Callback = function(Value)
		ActiveKillAura = Value
		task.spawn(function()
			while ActiveKillAura do
				local character = LocalPlayer.Character
				local hrp = character and character:FindFirstChild("HumanoidRootPart")
				local weapon = getEquippedOrInventoryAxe()
				local charsFolder = workspace:FindFirstChild("Characters")
				local remote = game:GetService("ReplicatedStorage"):FindFirstChild("RemoteEvents")
				local damageRemote = remote and remote:FindFirstChild("ToolDamageObject")

				if hrp and charsFolder and damageRemote then
					for _, bunny in pairs(charsFolder:GetChildren()) do
						if bunny:IsA("Model") and bunny.PrimaryPart then
							local distance = (bunny.PrimaryPart.Position - hrp.Position).Magnitude
							if distance <= DistanceForKillAura then
								pcall(function()
									damageRemote:InvokeServer(bunny, weapon, 999, hrp.CFrame)
								end)
							end
						end
					end
				end
				task.wait(0.1)
			end
		end)
	end,
})

GameTab:CreateSlider({
	Name = "Distance For Auto Chop Tree(Recommended to put below 250 if you have strong axe or chainsaw)",
	Range = { 0, 1000 },
	Increment = 0.1,
	Suffix = "Distance",
	CurrentValue = 25,
	Flag = "AutoChopTreeDistance2",
	Callback = function(Value)
		DistanceForAutoChopTree = Value
	end,
})

local function isTargetTree(obj)
	return obj:IsA("Model") and (obj.Name == "Small Tree" or obj.Name == "TreeBig1" or obj.Name == "TreeBig2") and obj.PrimaryPart ~= nil
end

GameTab:CreateToggle({
	Name = "Auto Chop Tree",
	CurrentValue = false,
	Flag = "AutoChopTree1",
	Callback = function(Value)
		ActiveAutoChopTree = Value
		task.spawn(function()
			while ActiveAutoChopTree do
				local character = LocalPlayer.Character
				local hrp = character and character:FindFirstChild("HumanoidRootPart")
				local weapon = getEquippedOrInventoryAxe()
				local mapFolder = workspace:FindFirstChild("Map")
				local remote = game:GetService("ReplicatedStorage"):FindFirstChild("RemoteEvents")
				local damageRemote = remote and remote:FindFirstChild("ToolDamageObject")

				if hrp and mapFolder and damageRemote then
					local containers = { mapFolder:FindFirstChild("Foliage"), mapFolder:FindFirstChild("Landmarks") }
					for _, folder in ipairs(containers) do
						if folder then
							for _, tree in pairs(folder:GetChildren()) do
								if isTargetTree(tree) then
									local distance = (tree.PrimaryPart.Position - hrp.Position).Magnitude
									if distance <= DistanceForAutoChopTree then
										pcall(function()
											damageRemote:InvokeServer(tree, weapon, 999, hrp.CFrame)
										end)
									end
								end
							end
						end
					end
				end
				task.wait(0.1)
			end
		end)
	end,
})

PlayerTab:CreateButton({
	Name = "Teleport to campfire",
	Callback = function()
		task.spawn(function()
			local char = LocalPlayer.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local mapFolder = workspace:FindFirstChild("Map")
			local campground = mapFolder and mapFolder:FindFirstChild("Campground")
			local mainFire = campground and campground:FindFirstChild("MainFire")
			if hrp and mainFire and mainFire.PrimaryPart then
				hrp.CFrame = mainFire.PrimaryPart.CFrame
			end
		end)
	end,
})

SettingsTab:CreateButton({
	Name = "Unload Cheat",
	Callback = function()
		Rayfield:Destroy()
	end,
})

SettingsTab:CreateToggle({
	Name = "Active Distance for esp",
	CurrentValue = false,
	Flag = "EspDistance",
	Callback = function(Value)
		ActiveDistanceEsp = Value
	end,
})

local Themes = {
	["Default"] = "Default",
	["Amber Glow"] = "AmberGlow",
	["Amethyst"] = "Amethyst",
	["Bloom"] = "Bloom",
	["Dark Blue"] = "DarkBlue",
	["Green"] = "Green",
	["Light"] = "Light",
	["Ocean"] = "Ocean",
	["Serenity"] = "Serenity"
}

SettingsTab:CreateDropdown({
	Name = "Change Theme",
	Options = {
		"Default", "Amber Glow", "Amethyst", "Bloom", "Dark Blue", "Green", "Light", "Ocean", "Serenity"
	},
	CurrentOption = selectedTheme,
	Flag = "ThemeSelection",
	Callback = function(Selected)
		local ident = Themes[Selected[1]]
		if ident and Window.ModifyTheme then
			Window.ModifyTheme(ident)
		end
	end,
})

Rayfield:LoadConfiguration()

task.spawn(function()
	while true do
		task.wait(1)
		local updatedInfo = getServerInfo()
		local updatedContent = string.format(
			"📌 PlaceId: %s\n🔑 JobId: %s\n🧪 IsStudio: %s\n👥 Players: %d/%d",
			tostring(updatedInfo.PlaceId),
			tostring(updatedInfo.JobId),
			tostring(updatedInfo.IsStudio),
			updatedInfo.CurrentPlayers,
			updatedInfo.MaxPlayers
		)

		ParagraphInfoServer:Set({
			Title = "Info",
			Content = updatedContent
		})
	end
end)
