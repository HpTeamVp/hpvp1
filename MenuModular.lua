local Players      = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local LP           = Players.LocalPlayer

local godActive   = false
local godNamecall = nil
local godHumConns = {}

local function getParentGui()
    local gui = Instance.new("ScreenGui")
    gui.Name = "NPCGodModeOnly"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Global

    local parented = false
    if gethui then
        pcall(function()
            gui.Parent = gethui()
            parented = gui.Parent ~= nil
        end)
    end
    if not parented then
        pcall(function()
            gui.Parent = game:GetService("CoreGui")
            parented = gui.Parent ~= nil
        end)
    end
    if not parented then
        gui.Parent = LP:WaitForChild("PlayerGui")
    end
    return gui
end

local function notify(title, text)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = title,
            Text = text,
            Duration = 2,
        })
    end)
end

local function hookHum(char)
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        pcall(function()
            hookfunction(hum.TakeDamage, function() end)
        end)
    end
end

local function activateGod()
    local ok = pcall(function()
        godNamecall = hookmetamethod(game, "__namecall", function(self, ...)
            if godActive
                and getnamecallmethod() == "FireServer"
                and typeof(self) == "Instance"
                and self.Name == "ClientTriggerNPCAttack"
            then
                return
            end
            return godNamecall(self, ...)
        end)
    end)
    if not ok then
        notify("God Mode", "hookmetamethod unavailable.")
    end

    if LP.Character then
        hookHum(LP.Character)
    end
    table.insert(godHumConns, LP.CharacterAdded:Connect(hookHum))
end

local function deactivateGod()
    godActive = false
    for _, c in ipairs(godHumConns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(godHumConns)
end

-- Mini UI bật/tắt
local ScreenGui = getParentGui()
local Frame = Instance.new("Frame")
Frame.Size = UDim2.new(0, 220, 0, 76)
Frame.Position = UDim2.new(0.5, -110, 0.2, 0)
Frame.BackgroundColor3 = Color3.fromRGB(26, 26, 32)
Frame.BorderSizePixel = 0
Frame.Active = true
Frame.Draggable = true
Frame.Parent = ScreenGui
Instance.new("UICorner", Frame).CornerRadius = UDim.new(0, 8)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -16, 0, 22)
Title.Position = UDim2.new(0, 8, 0, 6)
Title.BackgroundTransparency = 1
Title.Text = "NPC God Mode"
Title.TextColor3 = Color3.fromRGB(220, 220, 230)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Frame

local Desc = Instance.new("TextLabel")
Desc.Size = UDim2.new(1, -16, 0, 14)
Desc.Position = UDim2.new(0, 8, 0, 24)
Desc.BackgroundTransparency = 1
Desc.Text = "Blocks NPC attacks (hunger still applies)"
Desc.TextColor3 = Color3.fromRGB(140, 140, 160)
Desc.Font = Enum.Font.Gotham
Desc.TextSize = 10
Desc.TextXAlignment = Enum.TextXAlignment.Left
Desc.Parent = Frame

local Btn = Instance.new("TextButton")
Btn.Size = UDim2.new(1, -16, 0, 28)
Btn.Position = UDim2.new(0, 8, 0, 42)
Btn.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
Btn.Text = "Status: OFF"
Btn.TextColor3 = Color3.fromRGB(255, 255, 255)
Btn.Font = Enum.Font.GothamBold
Btn.TextSize = 12
Btn.BorderSizePixel = 0
Btn.Parent = Frame
Instance.new("UICorner", Btn).CornerRadius = UDim.new(0, 6)

Btn.MouseButton1Click:Connect(function()
    godActive = not godActive
    if godActive then
        activateGod()
        Btn.Text = "Status: ON"
        TweenService:Create(Btn, TweenInfo.new(0.15), { BackgroundColor3 = Color3.fromRGB(80, 200, 120) }):Play()
        notify("God Mode", "NPC attacks blocked.")
    else
        deactivateGod()
        Btn.Text = "Status: OFF"
        TweenService:Create(Btn, TweenInfo.new(0.15), { BackgroundColor3 = Color3.fromRGB(60, 60, 75) }):Play()
        notify("God Mode", "Off — respawn to restore.")
    end
end)
