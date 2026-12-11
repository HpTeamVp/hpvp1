local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

-- Remote Event
local confirmCatchEvent = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("ConfirmCatchItem")

-- States & Settings
local instantCatchToggle = false
local instantCatchRadius = 50

-- Instant Catch Fish loop
local function autoCatchFish()
	while instantCatchToggle do
		local character = LocalPlayer.Character
		if character then
			local hrp = character:FindFirstChild("HumanoidRootPart")
			if hrp then
				for _, fish in ipairs(Workspace.Items:GetChildren()) do
					if fish.Name == "Fish" then -- Điều chỉnh tên nếu game đặt khác
						local part = fish:FindFirstChildWhichIsA("BasePart")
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

-- Standalone UI
local Window = WindUI:CreateWindow({
	Title = "Auto Catch Fish",
	Icon = "fish",
	IconThemed = true,
	Author = "Standalone",
	Folder = "AutoCatchFish",
	Size = UDim2.fromOffset(360, 220),
	Transparent = true,
	Theme = "Dark",
	SideBarWidth = 140,
	ScrollBarEnabled = true,
})

local FishTab = Window:Tab({
	Title = "Fishing",
	Icon = "fish",
	Desc = "Instant Catch Fish",
})

FishTab:Section({ Title = "Instant Catch Fish", Icon = "fish" })

FishTab:Toggle({
	Title = "Enable Instant Catch",
	Value = false,
	Callback = function(state)
		instantCatchToggle = state
		if state then
			task.spawn(autoCatchFish)
		end
	end,
})

FishTab:Slider({
	Title = "Catch Radius",
	Value = { Min = 10, Max = 200, Default = instantCatchRadius },
	Callback = function(value)
		instantCatchRadius = math.clamp(value, 10, 200)
	end,
})
