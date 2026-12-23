local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local MAX_LABELS = 5
local UPDATE_INTERVAL = 0.5

local labels = {} -- [item] = BillboardGui

local function getAnchor(item)
    if item:IsA("BasePart") then
        return item
    end
    if item:IsA("Model") then
        return item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart", true)
    end
    return nil
end

local function getHrp()
    local char = LocalPlayer.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function makeLabel(anchor)
    local bb = Instance.new("BillboardGui")
    bb.Name = "ItemNameTag"
    bb.Size = UDim2.fromOffset(160, 30)
    bb.StudsOffset = Vector3.new(0, 2, 0)
    bb.AlwaysOnTop = true
    bb.Adornee = anchor
    bb.Parent = anchor

    local lbl = Instance.new("TextLabel")
    lbl.Name = "Text"
    lbl.BackgroundTransparency = 1
    lbl.Size = UDim2.fromScale(1, 1)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 14
    lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    lbl.TextStrokeTransparency = 0
    lbl.Parent = bb

    return bb
end

local function collectItems()
    local list = {}
    local carryables = Workspace:FindFirstChild("_Carryables")
    if not carryables then return list end
    for _, obj in ipairs(carryables:GetDescendants()) do
        if obj:IsA("Model") or (obj:IsA("BasePart") and obj.Parent == carryables) then
            table.insert(list, obj)
        end
    end
    return list
end

local function update()
    local hrp = getHrp()
    local ranked = {}

    for _, item in ipairs(collectItems()) do
        local anchor = getAnchor(item)
        if anchor then
            local d = hrp and (anchor.Position - hrp.Position).Magnitude or 0
            table.insert(ranked, { item = item, anchor = anchor, d = d })
        end
    end

    table.sort(ranked, function(a, b) return a.d < b.d end)

    local keep = {}
    for i = 1, math.min(MAX_LABELS, #ranked) do
        local r = ranked[i]
        keep[r.item] = true

        local bb = labels[r.item]
        if not (bb and bb.Parent) then
            bb = makeLabel(r.anchor)
            labels[r.item] = bb
        elseif bb.Adornee ~= r.anchor then
            bb.Adornee = r.anchor
            bb.Parent = r.anchor
        end
        bb.Text.Text = r.item.Name
    end

    for item, bb in pairs(labels) do
        if not keep[item] or not item.Parent then
            bb:Destroy()
            labels[item] = nil
        end
    end
end

task.spawn(function()
    while true do
        pcall(update)
        task.wait(UPDATE_INTERVAL)
    end
end)