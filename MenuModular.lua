local okHttp, WindUI = pcall(function()
	return loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
end)

if not okHttp or not WindUI then
	warn("[Auto Fish] Không tải được WindUI. Kiểm tra lại kết nối hoặc bật HttpGet trong executor.")
	return
end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

local confirmCatchEvent = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("ConfirmCatchItem")

local instantCatchToggle = false
local instantCatchRadius = 50

local function autoCatchFish()
	while instantCatchToggle do
		local character = LocalPlayer.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if hrp then
			local itemsFolder = Workspace:FindFirstChild("Items")
			if itemsFolder then
				for _, fish in ipairs(itemsFolder:GetChildren()) do
					if fish.Name == "Fish" then
						local part = fish:IsA("BasePart") and fish or fish:FindFirstChildWhichIsA("BasePart")
						if part and (part.Position - hrp.Position).Magnitude <= instantCatchRadius then
							pcall(function()
								confirmCatchEvent:FireServer(fish)
							end)
						end
					end
				end
			end
		end
		task.wait(0.3)
	end
end

local okWin, Window = pcall(function()
	return WindUI:CreateWindow({
		Title = "Auto Catch Fish",
		Icon = "fish",
		Folder = "99Nights_AutoFish",
		Size = UDim2.fromOffset(420, 260),
		Theme = "Dark",
		SideBarWidth = 150,
		ScrollBarEnabled = true,
	})
end)

if not okWin or not Window then
	warn("[Auto Fish] Lỗi tạo Window:", Window)
	return
end

pcall(function()
	Window:EditOpenButton({
		Title = "Open Auto Fish",
		Icon = "fish",
		Draggable = true,
	})
end)

local AutoTab = Window:Tab({
	Title = "Auto Fish",
	Icon = "fish",
	Desc = "Instant Catch Fish",
})

Window:SelectTab(1)

AutoTab:Section({ Title = "Instant Catch Fish", Icon = "fish" })

AutoTab:Toggle({
	Title = "Enable Instant Catch",
	Value = false,
	Callback = function(state)
		instantCatchToggle = state
		if state then
			task.spawn(autoCatchFish)
		end
	end,
})

AutoTab:Slider({
	Title = "Catch Radius",
	Value = { Min = 10, Max = 200, Default = instantCatchRadius },
	Callback = function(value)
		instantCatchRadius = math.clamp(value, 10, 200)
	end,
})
