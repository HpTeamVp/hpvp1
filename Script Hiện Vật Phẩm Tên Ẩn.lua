local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local MAX_LABELS = 5
local UPDATE_INTERVAL = 2

local labels = {}   -- [obj] = BillboardGui
local printed = {}  -- [obj] = true, để không in lặp lại

local function keyMatches(key)
    local k = string.lower(key)
    return string.find(k, "name", 1, true) ~= nil or string.find(k, "id", 1, true) ~= nil
end

local function getHiddenInfo(obj)
    local parts = {}

    for key, value in pairs(obj:GetAttributes()) do
        if keyMatches(key) then
            table.insert(parts, key .. "=" .. tostring(value))
        end
    end

    for _, child in ipairs(obj:GetChildren()) do
        if (child:IsA("StringValue") or child:IsA("IntValue") or child:IsA("NumberValue")) and keyMatches(child.Name) then
            table.insert(parts, child.Name .. "=" .. tostring(child.Value))
        end
    end

    if #parts == 0 then return nil end
    return table.concat(parts, " | ")
end

local function getAnchor(obj)
    if obj:IsA("BasePart") then return obj end
    if obj:IsA("Model") then
        return obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
    end
    return nil
end

local function isSkipped(obj)
    if obj:IsA("Terrain") then return true end
    local char = LocalPlayer.Character
    if char and (obj == char or obj:IsDescendantOf(char)) then return true end
    if obj:IsDescendantOf(LocalPlayer) then return true end
    return false
end

local function makeLabel(anchor)
    local bb = Instance.new("BillboardGui")
    bb.Name = "HiddenInfoTag"
    bb.Size = UDim2.fromOffset(240, 30)
    bb.StudsOffset = Vector3.new(0, 2, 0)
    bb.AlwaysOnTop = true
    bb.Adornee = anchor
    bb.Parent = anchor

    local lbl = Instance.new("TextLabel")
    lbl.Name = "Text"
    lbl.BackgroundTransparency = 1
    lbl.Size = UDim2.fromScale(1, 1)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 13
    lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    lbl.TextStrokeTransparency = 0
    lbl.Parent = bb

    return bb
end

local function update()
    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    local ranked = {}

    for _, obj in ipairs(game:GetDescendants()) do
        if not isSkipped(obj) then
            local info = getHiddenInfo(obj)
            if info then
                local anchor = getAnchor(obj)
                if anchor and anchor:IsDescendantOf(Workspace) then
                    local d = hrp and (anchor.Position - hrp.Position).Magnitude or math.huge
                    table.insert(ranked, { obj = obj, anchor = anchor, info = info, d = d })
                elseif not anchor and not printed[obj] then
                    printed[obj] = true
                    print("[HiddenInfo] " .. obj:GetFullName() .. " -> " .. info)
                end
            end
        end
    end

    table.sort(ranked, function(a, b) return a.d < b.d end)

    local keep = {}
    for i = 1, math.min(MAX_LABELS, #ranked) do
        local r = ranked[i]
        keep[r.obj] = true

        local bb = labels[r.obj]
        if not (bb and bb.Parent) then
            bb = makeLabel(r.anchor)
            labels[r.obj] = bb
        elseif bb.Adornee ~= r.anchor then
            bb.Adornee = r.anchor
            bb.Parent = r.anchor
        end
        bb.Text.Text = r.info
    end

    for obj, bb in pairs(labels) do
        if not keep[obj] or not obj:IsDescendantOf(game) then
            bb:Destroy()
            labels[obj] = nil
        end
    end
end

task.spawn(function()
    while true do
        pcall(update)
        task.wait(UPDATE_INTERVAL)
    end
end)
