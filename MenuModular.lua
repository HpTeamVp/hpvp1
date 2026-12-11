local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

-- Remote Events
local confirmCatchEvent = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("ConfirmCatchItem")

-- States and settings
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
                    if fish.Name == "Fish" then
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

local Window = WindUI:CreateWindow({
    Title = "Rumz Hub - Auto Fish",
    Icon = "fish",
    IconThemed = true,
    Author = "nunz",
    Folder = "99Nights",
    Size = UDim2.fromOffset(420, 260),
    Transparent = true,
    Theme = "Dark",
    SideBarWidth = 150,
    ScrollBarEnabled = true,
})

Window:EditOpenButton({
    Title = "Open Auto Fish",
    Icon = "fish",
    CornerRadius = UDim.new(0, 6),
    StrokeThickness = 2,
    Color = ColorSequence.new(Color3.fromRGB(138, 43, 226), Color3.fromRGB(173, 216, 230)),
    Draggable = true,
})

local AutoTab = Window:Tab({
    Title = "Auto Fish",
    Icon = "fish",
    Desc = "Instant Catch Fish"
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
    end
})

AutoTab:Slider({
    Title = "Catch Radius",
    Value = { Min = 10, Max = 200, Default = instantCatchRadius },
    Callback = function(value)
        instantCatchRadius = math.clamp(value, 10, 200)
    end
})