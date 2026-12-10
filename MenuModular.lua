--[[
	DEBUG PANEL + BRINGS ITEMS (LocalScript)
	Đã rà soát chuyên sâu toàn bộ các điểm xung đột UI/Menu, trùng tên,
	xung đột cờ trạng thái (State / ProEngine / Floating Buttons / BindToRenderStep),
	và dọn dẹp an toàn khi chạy lại hoặc tắt menu.
	Đặt vào StarterPlayer > StarterPlayerScripts (hoặc dán vào executor để test).
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualInputManager = game:GetService("VirtualInputManager")

local LP = Players.LocalPlayer or Players:GetPropertyChangedSignal("LocalPlayer"):Wait() and Players.LocalPlayer
local PlayerGui = LP:WaitForChild("PlayerGui")

-- Khóa instance toàn cục để chống chạy chồng 2 bản menu cùng lúc gây xung đột UI/loop
local INSTANCE_TOKEN = tostring(os.clock()) .. "_" .. tostring(math.random(100000, 999999))
_G.DbgPanelActiveToken = INSTANCE_TOKEN

local function isInstanceActive()
	return _G.DbgPanelActiveToken == INSTANCE_TOKEN
end

-- ===================== TIỆN ÍCH =====================
local function getUiParent()
	if type(gethui) == "function" then
		local ok, h = pcall(gethui)
		if ok and typeof(h) == "Instance" then
			return h
		end
	end
	return PlayerGui
end

local function getCamera()
	return Workspace.CurrentCamera
end

local function getViewport()
	local c = getCamera()
	if c and c.ViewportSize and c.ViewportSize.X > 10 and c.ViewportSize.Y > 10 then
		return c.ViewportSize
	end
	return Vector2.new(854, 480)
end

local function clamp(v, a, b)
	return math.max(a, math.min(b, v))
end

local RayIgnore = {} -- folder rào kính vô hình, loại khỏi raycast mặt đất của panel

-- Dọn bản cũ nếu chạy lại script
local function cleanupOldInstances()
	local targets = { PlayerGui }
	local hui = getUiParent()
	if hui and hui ~= PlayerGui then
		table.insert(targets, hui)
	end
	for _, parent in ipairs(targets) do
		if parent then
			for _, n in ipairs({ "DbgPanel", "DbgEsp", "DbgFloat", "DbgAimFov" }) do
				local o = parent:FindFirstChild(n)
				if o then pcall(function() o:Destroy() end) end
			end
			for _, ch in ipairs(parent:GetChildren()) do
				if ch:IsA("ScreenGui") and (ch.Name == "DbgPanel" or ch.Name == "DbgEsp" or ch.Name == "DbgFloat" or ch.Name == "DbgAimFov") then
					pcall(function() ch:Destroy() end)
				end
			end
		end
	end
	for _, n in ipairs({ "DbgEspHL", "DbgNoDame", "DbgBarrier", "SafePlatform" }) do
		local o = Workspace:FindFirstChild(n)
		if o then pcall(function() o:Destroy() end) end
	end
	for _, stepName in ipairs({ "DbgAimbot", "DbgPAimbot", "DbgPAimlock" }) do
		pcall(function() RunService:UnbindFromRenderStep(stepName) end)
	end
end

cleanupOldInstances()

-- ===================== NHẬN DIỆN ĐỘI (dùng chung cho Esp Player và Aim Player) =====================
local TEAM_NAMES = {
	"Team", "team", "TeamName", "TeamID", "TeamId", "TeamColor",
	"Faction", "Side", "Squad", "Clan", "Group", "Alliance", "Role"
}
local TeamAPI = { Hook = function(_) return nil end }
local _teamCache = {}

local function normalizeTeamVal(v)
	if v == nil then return nil end
	local ty = typeof(v)
	if ty == "Instance" then
		return "inst:" .. tostring(v:GetFullName())
	elseif ty == "BrickColor" then
		return "bc:" .. tostring(v.Name)
	elseif ty == "Color3" then
		return "c3:" .. string.format("%.3f,%.3f,%.3f", v.R, v.G, v.B)
	elseif ty == "string" then
		local s = v:match("^%s*(.-)%s*$")
		if s == "" or string.lower(s) == "none" or string.lower(s) == "neutral" then return nil end
		return "str:" .. string.lower(s)
	elseif ty == "number" or ty == "boolean" then
		return "val:" .. tostring(v)
	end
	return "raw:" .. tostring(v)
end

local function findValueObjectTeam(holder)
	if not holder then return nil end
	for _, n in ipairs(TEAM_NAMES) do
		local o = holder:FindFirstChild(n)
		if o and o:IsA("ValueBase") and o.Value ~= nil and o.Value ~= "" then
			local nv = normalizeTeamVal(o.Value)
			if nv then return nv end
		end
	end
	for _, d in ipairs(holder:GetDescendants()) do
		if d:IsA("ValueBase") then
			local low = string.lower(d.Name)
			if low:find("team") or low:find("faction") or low:find("squad") or low:find("clan") or low:find("side") then
				local nv = normalizeTeamVal(d.Value)
				if nv then return nv end
			end
		end
	end
	return nil
end

local function findAttributeTeam(inst)
	if not inst then return nil end
	for _, n in ipairs(TEAM_NAMES) do
		local nv = normalizeTeamVal(inst:GetAttribute(n))
		if nv then return nv end
	end
	for k, v in pairs(inst:GetAttributes()) do
		local low = string.lower(tostring(k))
		if low:find("team") or low:find("faction") or low:find("squad") or low:find("clan") or low:find("side") then
			local nv = normalizeTeamVal(v)
			if nv then return nv end
		end
	end
	return nil
end

local function hasSameParentFolder(pl)
	local chA, chB = LP.Character, pl and pl.Character
	if chA and chB and chA.Parent and chB.Parent then
		local pA, pB = chA.Parent, chB.Parent
		if pA ~= Workspace and pA == pB then
			return "parent:" .. tostring(pA:GetFullName())
		end
	end
	return nil
end

local function findVisualTeamMarker(pl)
	local ch = pl and pl.Character
	if not ch then return nil end
	for _, d in ipairs(ch:GetDescendants()) do
		if d:IsA("Highlight") and d.Enabled then
			return "hl:" .. string.format("%.2f,%.2f,%.2f", d.FillColor.R, d.FillColor.G, d.FillColor.B)
		end
	end
	local head = ch:FindFirstChild("Head")
	if head then
		for _, d in ipairs(head:GetDescendants()) do
			if d:IsA("TextLabel") and d.Text ~= "" then
				local low = string.lower(d.Text)
				if low:find("ally") or low:find("friend") or low:find("team") or low:find("đồng đội") then
					return "tag:ally"
				elseif low:find("enemy") or low:find("foe") or low:find("hostile") or low:find("địch") then
					return "tag:enemy:" .. tostring(pl.Name)
				end
			end
		end
	end
	return nil
end

local function teamKey(pl, fresh)
	if not pl then return nil end
	local c = _teamCache[pl]
	local now = os.clock()
	if c and not fresh and (now - c.t) < 0.15 then
		return c.k
	end
	local k
	local ok, hk = pcall(TeamAPI.Hook, pl)
	if ok and hk ~= nil then
		k = normalizeTeamVal(hk)
	elseif pl.Team then
		k = normalizeTeamVal(pl.Team)
	elseif pl.TeamColor and not pl.Neutral then
		k = normalizeTeamVal(pl.TeamColor)
	end
	if k == nil then
		k = findAttributeTeam(pl) or findAttributeTeam(pl.Character)
	end
	if k == nil then
		k = findValueObjectTeam(pl) or findValueObjectTeam(pl:FindFirstChild("leaderstats")) or findValueObjectTeam(pl.Character)
	end
	if k == nil and pl ~= LP then
		k = hasSameParentFolder(pl)
	end
	if k == nil and pl ~= LP then
		local myMark, theirMark = findVisualTeamMarker(LP), findVisualTeamMarker(pl)
		if myMark and theirMark and myMark == theirMark then
			k = myMark
		elseif theirMark == "tag:ally" then
			k = "ally_shared"
		end
	end
	if k == nil then
		k = "neutral_player:" .. tostring(pl.UserId or pl.Name)
	end
	_teamCache[pl] = { k = k, t = now }
	return k
end

local function isSameTeam(pl)
	if not pl then return false end
	if pl == LP then return true end

	if LP.Team ~= nil and pl.Team ~= nil then
		return LP.Team == pl.Team
	end

	if (LP.Team ~= nil) ~= (pl.Team ~= nil) then
		return false
	end

	if LP.TeamColor and pl.TeamColor and not LP.Neutral and not pl.Neutral then
		if LP.TeamColor == pl.TeamColor then
			return true
		end
	end

	local a, b = teamKey(LP, false), teamKey(pl, false)
	if a ~= nil and b ~= nil then
		if a:sub(1, 15) == "neutral_player:" or b:sub(1, 15) == "neutral_player:" then
			return false
		end
		return a == b
	end

	return false
end

local function sameTeam(pl)
	return isSameTeam(pl)
end

local function dumpTeams()
	print("===== [Panel] DEBUG ĐỘI =====")
	for _, pl in ipairs(Players:GetPlayers()) do
		local parts = { "Team=" .. tostring(pl.Team) .. " Neutral=" .. tostring(pl.Neutral) }
		for k, v in pairs(pl:GetAttributes()) do parts[#parts + 1] = "attr." .. k .. "=" .. tostring(v) end
		if pl.Character then
			for k, v in pairs(pl.Character:GetAttributes()) do parts[#parts + 1] = "char." .. k .. "=" .. tostring(v) end
		end
		for _, o in ipairs(pl:GetChildren()) do
			if o:IsA("ValueBase") then parts[#parts + 1] = "value." .. o.Name .. "=" .. tostring(o.Value) end
		end
		print(pl.Name .. (pl == LP and " (BẠN)" or "") .. " | key=" .. tostring(teamKey(pl, true)) .. " | " .. table.concat(parts, ", "))
	end
end

Players.PlayerRemoving:Connect(function(pl)
	_teamCache[pl] = nil
end)

local function me()
	local c = LP.Character
	if not c or not c.Parent then return nil, nil, nil end
	local hrp = c:FindFirstChild("HumanoidRootPart")
	local hum = c:FindFirstChildOfClass("Humanoid")
	return c, hrp, hum
end

local function new(cls, props, parent)
	local o = Instance.new(cls)
	if props then
		for k, v in pairs(props) do
			o[k] = v
		end
	end
	if parent ~= nil then
		o.Parent = parent
	end
	return o
end

local Maid = {}
Maid.__index = Maid

function Maid.new()
	return setmetatable({ _t = {}, _cleaned = false }, Maid)
end

function Maid:Add(x)
	if self._cleaned then
		local ty = typeof(x)
		if ty == "RBXScriptConnection" then
			pcall(function() x:Disconnect() end)
		elseif ty == "Instance" then
			pcall(function() x:Destroy() end)
		elseif ty == "function" then
			pcall(x)
		end
		return x
	end
	table.insert(self._t, x)
	return x
end

function Maid:IsAlive()
	return self._cleaned == true and false or isInstanceActive()
end

function Maid:Clean()
	if self._cleaned then return end
	self._cleaned = true
	for i = #self._t, 1, -1 do
		local x = self._t[i]
		local ty = typeof(x)
		if ty == "RBXScriptConnection" then
			pcall(function() x:Disconnect() end)
		elseif ty == "Instance" then
			pcall(function() x:Destroy() end)
		elseif ty == "function" then
			pcall(x)
		end
	end
	table.clear(self._t)
end

-- ===================== MODULE: ProEngine =====================
local ProEngine = {}
ProEngine.CampfireFuelItems = { "Log", "Coal", "Fuel Canister", "Oil Barrel", "Biofuel" }
ProEngine.CompressItems = {
	"Bolt", "Sheet Metal", "UFO Junk", "UFO Component", "Broken Fan", "Log",
	"Broken Radio", "Broken Microwave", "Tyre", "Metal Chair", "Old Car Engine",
	"Washing Machine", "Cultist Experiment", "Cultist Prototype", "UFO Scrap"
}
ProEngine.FoodConsumeItems = { "Carrot", "Apple", "Berry", "Corn", "Pumpkin", "Chili", "Stew", "Hearty Stew", "Meat? Sandwich" }
ProEngine.AutoCookItems = { "Morsel", "Steak", "Ribs" }
ProEngine.ToolDamageIDs = {
	["Old Axe"] = "1_8982038982",
	["Good Axe"] = "112_8982038982",
	["Strong Axe"] = "116_8982038982",
	["Chainsaw"] = "647_8992824875",
	["Spear"] = "196_8999010016",
}

ProEngine.CampfireDropPos = Vector3.new(0, 19, 0)
ProEngine.WoodCutterPos = Vector3.new(21.15, 19, -6.12)
ProEngine.TraderPos = Vector3.new(-37.08, 6.98, -16.33)
ProEngine.MaxConsumeDist = 200
ProEngine.KillAuraRadius = 100

ProEngine.CampfireFuelSelection = {}
for _, n in ipairs(ProEngine.CampfireFuelItems) do ProEngine.CampfireFuelSelection[n] = true end

ProEngine.CompressSelection = {}
for _, n in ipairs(ProEngine.CompressItems) do ProEngine.CompressSelection[n] = true end

ProEngine.FoodConsumeSelection = {}
for _, n in ipairs(ProEngine.FoodConsumeItems) do ProEngine.FoodConsumeSelection[n] = true end

ProEngine.Flags = {
	NpcGod = false,
	AutoPlant = false,
	AutoFuel = false,
	AutoCompress = false,
	AutoConsume = false,
	AutoCook = false,
	AutoDays = false,
	ProKillAura = false,
}

local _proListeners = {}

function ProEngine:Bind(key, fn)
	_proListeners[key] = _proListeners[key] or {}
	table.insert(_proListeners[key], fn)
end

function ProEngine:Fire(key, ...)
	for _, fn in ipairs(_proListeners[key] or {}) do
		pcall(fn, ...)
	end
end

function ProEngine:Get(key)
	return self.Flags[key] == true
end

function ProEngine:Set(key, on)
	on = on == true
	if self.Flags[key] == on then return end
	self.Flags[key] = on
	self:Fire(key, on)
	self:Fire("*", key, on)
end

function ProEngine:ResetAll()
	for k in pairs(self.Flags) do
		self.Flags[k] = false
	end
end

local function getRemoteEvents()
	return ReplicatedStorage:FindFirstChild("RemoteEvents")
end

local function getItemsFolder()
	return Workspace:FindFirstChild("Items")
end

local function moveProItemToPos(item, position)
	local re = getRemoteEvents()
	if not re or not item or not item.Parent then return false end
	local part = item:IsA("BasePart") and item or (item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart") or item:FindFirstChild("Handle"))
	if not part or not part:IsA("BasePart") then return false end
	if item:IsA("Model") and not item.PrimaryPart then
		pcall(function() item.PrimaryPart = part end)
	end
	local ok = pcall(function()
		local startDrag = re:FindFirstChild("RequestStartDraggingItem")
		if startDrag and startDrag:IsA("RemoteEvent") then
			startDrag:FireServer(item)
		end
		task.wait(0.05)
		if item:IsA("Model") and item.PrimaryPart then
			item:PivotTo(CFrame.new(position))
		else
			part.CFrame = CFrame.new(position)
		end
		task.wait(0.05)
		local stopDrag = re:FindFirstChild("StopDraggingItem")
		if stopDrag and stopDrag:IsA("RemoteEvent") then
			stopDrag:FireServer(item)
		end
	end)
	return ok
end

function ProEngine:RunAutoFarmTrees()
	local ok, err = pcall(function()
		if type(game.HttpGet) == "function" then
			local src = game:HttpGet("https://raw.githubusercontent.com/ewiuy438/treefarm.github.io/refs/heads/main/ere.lua")
			local fn = loadstring(src)
			if type(fn) == "function" then
				fn()
			end
		end
	end)
	return ok, err
end

function ProEngine:CookAllMeatNow()
	local items = getItemsFolder()
	if not items then return 0 end
	local campfirePos = Vector3.new(1.87, 4.33, -3.67)
	local count = 0
	for _, item in ipairs(items:GetChildren()) do
		if item:IsA("Model") or item:IsA("BasePart") then
			if string.lower(item.Name):find("meat") then
				local targetCF = CFrame.new(campfirePos + Vector3.new(math.random(-2, 2), 0.5, math.random(-2, 2)))
				if item:IsA("Model") then
					pcall(function() item:PivotTo(targetCF) end)
					count += 1
				elseif item:IsA("BasePart") then
					item.CFrame = targetCF
					count += 1
				end
			end
		end
	end
	return count
end

function ProEngine:Init(root)
	local godNamecall = nil
	local godHumConns = {}
	local hookedHums = {}

	local function hookHum(char)
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and not hookedHums[hum] and type(hookfunction) == "function" then
			hookedHums[hum] = true
			pcall(function()
				hookfunction(hum.TakeDamage, function() end)
			end)
		end
	end

	self:Bind("NpcGod", function(on)
		if on then
			if type(hookmetamethod) == "function" and not godNamecall and type(getnamecallmethod) == "function" then
				pcall(function()
					godNamecall = hookmetamethod(game, "__namecall", function(self, ...)
						if isInstanceActive()
							and ProEngine:Get("NpcGod")
							and getnamecallmethod() == "FireServer"
							and typeof(self) == "Instance"
							and self.Name == "ClientTriggerNPCAttack"
						then
							return nil
						end
						return godNamecall(self, ...)
					end)
				end)
			end
			if LP.Character then hookHum(LP.Character) end
			table.insert(godHumConns, LP.CharacterAdded:Connect(hookHum))
		else
			for _, c in ipairs(godHumConns) do
				pcall(function() c:Disconnect() end)
			end
			table.clear(godHumConns)
		end
	end)

	root:Add(function()
		ProEngine:Set("NpcGod", false)
		for _, c in ipairs(godHumConns) do
			pcall(function() c:Disconnect() end)
		end
		table.clear(godHumConns)
	end)

	task.spawn(function()
		while root:IsAlive() do
			if ProEngine:Get("AutoPlant") then
				local items = getItemsFolder()
				local re = getRemoteEvents()
				local reqPlant = re and re:FindFirstChild("RequestPlantItem")
				local startDrag = re and re:FindFirstChild("RequestStartDraggingItem")
				if items and reqPlant then
					for _, item in ipairs(items:GetChildren()) do
						if not ProEngine:Get("AutoPlant") or not root:IsAlive() then break end
						if item.Name == "Sapling" then
							local part = item:IsA("BasePart") and item or (item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart"))
							if part and part:IsA("BasePart") then
								if item:IsA("Model") and not item.PrimaryPart then
									pcall(function() item.PrimaryPart = part end)
								end
								pcall(function()
									if startDrag and startDrag:IsA("RemoteEvent") then
										startDrag:FireServer(item)
									end
									task.wait(0.1)
									if reqPlant:IsA("RemoteFunction") then
										reqPlant:InvokeServer(item, part.Position)
									elseif reqPlant:IsA("RemoteEvent") then
										reqPlant:FireServer(item, part.Position)
									end
								end)
							end
						end
					end
				end
			end
			task.wait(1)
		end
	end)

	task.spawn(function()
		while root:IsAlive() do
			if ProEngine:Get("AutoFuel") then
				local items = getItemsFolder()
				if items then
					for itemName, enabled in pairs(ProEngine.CampfireFuelSelection) do
						if enabled and ProEngine:Get("AutoFuel") then
							for _, item in ipairs(items:GetChildren()) do
								if not ProEngine:Get("AutoFuel") or not root:IsAlive() then break end
								if item.Name == itemName then
									moveProItemToPos(item, ProEngine.CampfireDropPos)
								end
							end
						end
					end
				end
			end
			task.wait(2)
		end
	end)

	task.spawn(function()
		while root:IsAlive() do
			if ProEngine:Get("AutoCompress") then
				local items = getItemsFolder()
				if items then
					for itemName, enabled in pairs(ProEngine.CompressSelection) do
						if enabled and ProEngine:Get("AutoCompress") then
							for _, item in ipairs(items:GetChildren()) do
								if not ProEngine:Get("AutoCompress") or not root:IsAlive() then break end
								if item.Name == itemName then
									moveProItemToPos(item, ProEngine.WoodCutterPos)
								end
							end
						end
					end
				end
			end
			task.wait(2)
		end
	end)

	task.spawn(function()
		while root:IsAlive() do
			if ProEngine:Get("AutoConsume") then
				local re = getRemoteEvents()
				local reqConsume = re and re:FindFirstChild("RequestConsumeItem")
				if reqConsume then
					local inv = LP:FindFirstChild("Inventory")
					if inv then
						for foodName, enabled in pairs(ProEngine.FoodConsumeSelection) do
							if enabled then
								local it = inv:FindFirstChild(foodName)
								if it and (it:GetAttribute("RestoreHunger") or it:GetAttribute("RestoreHealth")) then
									pcall(function()
										if reqConsume:IsA("RemoteFunction") then
											reqConsume:InvokeServer(it)
										elseif reqConsume:IsA("RemoteEvent") then
											reqConsume:FireServer(it)
										end
									end)
								end
							end
						end
					end
					local _, hrp = me()
					local items = getItemsFolder()
					if hrp and items then
						local closestItem, closestDist = nil, math.huge
						for _, it in ipairs(items:GetChildren()) do
							if ProEngine.FoodConsumeSelection[it.Name] then
								local p = it:IsA("BasePart") and it or (it.PrimaryPart or it:FindFirstChildWhichIsA("BasePart"))
								if p and p:IsA("BasePart") then
									local d = (hrp.Position - p.Position).Magnitude
									if d < closestDist and d <= ProEngine.MaxConsumeDist then
										closestItem, closestDist = it, d
									end
								end
							end
						end
						if closestItem and (closestItem:GetAttribute("RestoreHunger") or closestItem:GetAttribute("RestoreHealth")) then
							pcall(function()
								if reqConsume:IsA("RemoteFunction") then
									reqConsume:InvokeServer(closestItem)
								elseif reqConsume:IsA("RemoteEvent") then
									reqConsume:FireServer(closestItem)
								end
							end)
						end
					end
				end
			end
			task.wait(0.3)
		end
	end)

	task.spawn(function()
		while root:IsAlive() do
			if ProEngine:Get("AutoCook") then
				local items = getItemsFolder()
				if items then
					for _, itemName in ipairs(ProEngine.AutoCookItems) do
						for _, item in ipairs(items:GetChildren()) do
							if not ProEngine:Get("AutoCook") or not root:IsAlive() then break end
							if item.Name == itemName then
								moveProItemToPos(item, ProEngine.CampfireDropPos)
							end
						end
					end
				end
			end
			task.wait(2.5)
		end
	end)

	local autoDaysActive = false
	self:Bind("AutoDays", function(on)
		if on then
			autoDaysActive = true
			task.spawn(function()
				local center = Vector3.new(0.25, 7.82, -0.65)
				local platformPosition = Vector3.new(-1.88, -40.59, 3.62)
				local maxRadius = 1500
				local radiusStep = 50
				local angleStep = 10
				local stepDelay = 0.05
				local carrotIterations = 15

				local function ensurePlatform()
					if not Workspace:FindFirstChild("SafePlatform") then
						local platform = Instance.new("Part")
						platform.Size = Vector3.new(10, 1, 10)
						platform.Position = platformPosition - Vector3.new(0, 0.5, 0)
						platform.Anchored = true
						platform.Name = "SafePlatform"
						platform.Parent = Workspace
					end
				end

				local function lookAt(target)
					local curCam = getCamera()
					if curCam and target and target.Position then
						curCam.CFrame = CFrame.lookAt(curCam.CFrame.Position, target.Position)
					end
				end

				local function circleMovement(duration)
					local _, hrp = me()
					if not hrp then return end
					local startTime = os.clock()
					while (os.clock() - startTime) < duration and ProEngine:Get("AutoDays") and root:IsAlive() do
						for radius = 0, maxRadius, radiusStep do
							for angleDeg = 0, 360, angleStep do
								if not ProEngine:Get("AutoDays") or not root:IsAlive() then return end
								local _, curHrp = me()
								if not curHrp then return end
								local angleRad = math.rad(angleDeg)
								local x = center.X + radius * math.cos(angleRad)
								local z = center.Z + radius * math.sin(angleRad)
								curHrp.CFrame = CFrame.new(x, center.Y, z)
								task.wait(stepDelay)
								if (os.clock() - startTime) >= duration then return end
							end
						end
					end
				end

				local function collectCarrots(times)
					for _ = 1, times do
						if not ProEngine:Get("AutoDays") or not root:IsAlive() then return end
						local _, hrp = me()
						if not hrp then return end
						local targets = {}
						local items = getItemsFolder()
						local carrot = items and items:FindFirstChild("Carrot")
						local patch = Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("Foliage") and Workspace.Map.Foliage:FindFirstChild("Carrot Patch")
						local berry = items and items:FindFirstChild("Berry")
						if carrot then table.insert(targets, carrot) end
						if patch then table.insert(targets, patch) end
						if berry then table.insert(targets, berry) end
						for _, target in ipairs(targets) do
							if not ProEngine:Get("AutoDays") or not root:IsAlive() then return end
							local part = target:IsA("Model") and (target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart")) or target
							if part and part:IsA("BasePart") then
								local diff = part.Position - hrp.Position
								local dir = diff.Magnitude > 0.01 and diff.Unit or Vector3.zAxis
								local offsetPos = part.Position - dir * 2
								hrp.CFrame = CFrame.new(offsetPos + Vector3.new(0, 2, 0))
								lookAt(part)
								pcall(function()
									VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
									task.wait(0.1)
									VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
								end)
								break
							end
						end
						task.wait(0.2)
					end
				end

				ensurePlatform()
				circleMovement(80)
				if not ProEngine:Get("AutoDays") or not root:IsAlive() then return end
				local _, hrp = me()
				if hrp then hrp.CFrame = CFrame.new(platformPosition) end
				task.wait(60)
				while ProEngine:Get("AutoDays") and root:IsAlive() do
					collectCarrots(carrotIterations)
					if not ProEngine:Get("AutoDays") or not root:IsAlive() then break end
					local _, r2 = me()
					if r2 then r2.CFrame = CFrame.new(platformPosition) end
					task.wait(60)
				end
			end)
		elseif autoDaysActive then
			autoDaysActive = false
			local _, hrp = me()
			if hrp then
				hrp.CFrame = CFrame.new(ProEngine.TraderPos)
			end
		end
	end)

	task.spawn(function()
		while root:IsAlive() do
			if ProEngine:Get("ProKillAura") then
				local _, hrp = me()
				local re = getRemoteEvents()
				local dmgRemote = re and re:FindFirstChild("ToolDamageObject")
				local equipRemote = re and re:FindFirstChild("EquipItemHandle")
				local inv = LP:FindFirstChild("Inventory")
				local chars = Workspace:FindFirstChild("Characters")
				if hrp and dmgRemote and inv and chars then
					local foundTool, foundDmgId = nil, nil
					for toolName, dmgId in pairs(ProEngine.ToolDamageIDs) do
						local t = inv:FindFirstChild(toolName)
						if t then
							foundTool, foundDmgId = t, dmgId
							break
						end
					end
					if foundTool and foundDmgId then
						if equipRemote and equipRemote:IsA("RemoteEvent") then
							pcall(function() equipRemote:FireServer("FireAllClients", foundTool) end)
						end
						for _, mob in ipairs(chars:GetChildren()) do
							if not ProEngine:Get("ProKillAura") or not root:IsAlive() then break end
							if mob:IsA("Model") then
								local part = mob.PrimaryPart or mob:FindFirstChildWhichIsA("BasePart")
								if part and (part.Position - hrp.Position).Magnitude <= ProEngine.KillAuraRadius then
									pcall(function()
										if dmgRemote:IsA("RemoteFunction") then
											dmgRemote:InvokeServer(mob, foundTool, foundDmgId, CFrame.new(part.Position))
										elseif dmgRemote:IsA("RemoteEvent") then
											dmgRemote:FireServer(mob, foundTool, foundDmgId, CFrame.new(part.Position))
										end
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
end

-- ===================== MODULE: TeleportEngine =====================
local TeleportEngine = {}

function TeleportEngine.ToCamp()
	local _, hrp = me()
	if not hrp then return false end
	hrp.CFrame = CFrame.new(
		13.287363052368164, 3.999999761581421, 0.36212217807769775,
		0.6022269129753113, -2.275036159460342e-08, 0.7983249425888062,
		6.430457055728311e-09, 1, 2.364672191390582e-08,
		-0.7983249425888062, -9.1070981866892e-09, 0.6022269129753113
	)
	return true
end

function TeleportEngine.ToTrader()
	local _, hrp = me()
	if not hrp then return false end
	hrp.CFrame = CFrame.new(-37.08, 3.98, -16.33)
	return true
end

function TeleportEngine.ToRandomTree()
	local _, hrp = me()
	if not hrp then return false end
	local map = Workspace:FindFirstChild("Map")
	if not map then return false end
	local foliage = map:FindFirstChild("Foliage") or map:FindFirstChild("Landmarks")
	if not foliage then return false end

	local trees = {}
	for _, obj in ipairs(foliage:GetChildren()) do
		if obj.Name == "Small Tree" and obj:IsA("Model") then
			local trunk = obj:FindFirstChild("Trunk") or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
			if trunk and trunk:IsA("BasePart") then
				table.insert(trees, trunk)
			end
		end
	end

	if #trees > 0 then
		local trunk = trees[math.random(1, #trees)]
		local treeCFrame = trunk.CFrame
		local targetPosition = treeCFrame.Position + treeCFrame.RightVector * 3
		hrp.CFrame = CFrame.new(targetPosition)
		return true
	end
	return false
end

function TeleportEngine.ToAnvil()
	local _, hrp = me()
	if not hrp then return false end
	local map = Workspace:FindFirstChild("Map")
	local landmarks = map and map:FindFirstChild("Landmarks")
	local workshop = landmarks and landmarks:FindFirstChild("ToolWorkshop")
	local building = workshop and workshop:FindFirstChild("Building")
	local children = building and building:GetChildren()
	local target = children and children[13]

	if target then
		local union = target:FindFirstChild("Union")
		if union and union:IsA("BasePart") then
			hrp.CFrame = union.CFrame
			return true
		elseif target:IsA("BasePart") then
			hrp.CFrame = target.CFrame
			return true
		elseif target:IsA("Model") then
			hrp.CFrame = target:GetPivot()
			return true
		end
	end
	return false
end

function TeleportEngine.ToStronghold()
	local _, hrp = me()
	if not hrp then return false end
	local map = Workspace:FindFirstChild("Map")
	local landmarks = map and map:FindFirstChild("Landmarks")
	local stronghold = landmarks and landmarks:FindFirstChild("Stronghold")
	local building = stronghold and stronghold:FindFirstChild("Building")
	local sign = building and building:FindFirstChild("Sign")
	local target = sign and sign:FindFirstChild("ScaledModel")

	if target and target:IsA("Model") then
		hrp.CFrame = target:GetPivot()
		return true
	elseif target and target:IsA("BasePart") then
		hrp.CFrame = target.CFrame
		return true
	end
	return false
end

local TELE_ACTIONS = {
	{ "Dịch Chuyển Về Lửa Trại (Camp)", TeleportEngine.ToCamp },
	{ "Dịch Chuyển Tới Thương Nhân (Trader)", TeleportEngine.ToTrader },
	{ "Dịch Chuyển Tới Cây Ngẫu Nhiên (Random Tree)", TeleportEngine.ToRandomTree },
	{ "Dịch Chuyển Tới Đe Rèn (Anvil)", TeleportEngine.ToAnvil },
	{ "Dịch Chuyển Tới Pháo Đài (Stronghold)", TeleportEngine.ToStronghold },
}

-- ===================== MODULE: BringsItemsEngine =====================
local BringsItems = {
	CustomItemName = "",
}

function BringsItems:BringFromFolder(folder, predicate, delayEach)
	if not folder then return end
	local _, hrp = me()
	if not hrp then return end

	for _, obj in ipairs(folder:GetChildren()) do
		if not isInstanceActive() then break end
		local _, curHrp = me()
		if not curHrp then break end
		if obj:IsA("Model") and predicate(obj) then
			local pivotTarget = curHrp.CFrame
			if obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart") then
				pcall(function() obj:PivotTo(pivotTarget) end)
			end
			if delayEach then
				task.wait(delayEach)
			end
		elseif obj:IsA("BasePart") and predicate(obj) then
			obj.CFrame = curHrp.CFrame
			if delayEach then
				task.wait(delayEach)
			end
		end
	end
end

function BringsItems:CountItemInMap(itemName)
	local isInTheMap = "No"
	local count = 0
	local itemsFolder = Workspace:FindFirstChild("Items")
	if itemsFolder and itemName and itemName ~= "" then
		for _, obj in ipairs(itemsFolder:GetChildren()) do
			if obj.Name == itemName and (obj:IsA("Model") or obj:IsA("BasePart")) then
				count += 1
				isInTheMap = "Yes"
			end
		end
	end
	return isInTheMap, count
end

local BRING_ACTIONS = {
	{ "Kéo Tất Cả Vật Phẩm", function() return Workspace:FindFirstChild("Items") end, function() return true end, nil },
	{ "Kéo Tất Cả Gỗ Khúc", function() return Workspace:FindFirstChild("Items") end, function(o) return o.Name == "Log" end, nil },
	{ "Kéo Tất Cả Than Đá", function() return Workspace:FindFirstChild("Items") end, function(o) return o.Name == "Coal" end, 0.1 },
	{ "Kéo Tất Cả Can Nhiên Liệu", function() return Workspace:FindFirstChild("Items") end, function(o) return o.Name == "Fuel Canister" end, nil },
	{ "Kéo Tất Cả Cà Rốt", function() return Workspace:FindFirstChild("Items") end, function(o) return o.Name == "Carrot" end, nil },
	{ "Kéo Tất Cả Nhiên Liệu", function() return Workspace:FindFirstChild("Items") end, function(o)
		return o.Name == "Log" or o.Name == "Fuel Canister" or o.Name == "Coal" or o.Name == "Oil Barrel"
	end, nil },
	{ "Kéo Tất Cả Phế Liệu", function() return Workspace:FindFirstChild("Items") end, function(o)
		return o.Name == "Tyre" or o.Name == "Sheet Metal" or o.Name == "Broken Fan" or o.Name == "Bolt"
			or o.Name == "Old Radio" or o.Name == "UFO Junk" or o.Name == "UFO Scrap" or o.Name == "Broken Microwave"
	end, nil },
	{ "Kéo Tất Cả Đạn Dược", function() return Workspace:FindFirstChild("Items") end, function(o)
		return o.Name == "Rifle Ammo" or o.Name == "Revolver Ammo"
	end, nil },
	{ "Kéo Tất Cả Súng", function() return Workspace:FindFirstChild("Items") end, function(o)
		return o.Name == "Rifle" or o.Name == "Revolver"
	end, nil },
	{ "Kéo Tất Cả Trẻ Em", function() return Workspace:FindFirstChild("Characters") end, function(o)
		return string.find(o.Name, "Lost Child", 1, true) ~= nil
	end, nil },
	{ "Kéo Tất Cả Thức Ăn", function() return Workspace:FindFirstChild("Items") end, function(o)
		return o.Name == "Cake" or o.Name == "Carrot" or o.Name == "Morsel" or o.Name == "Meat? Sandwich"
	end, nil },
	{ "Kéo Tất Cả Giáp Thân", function() return Workspace:FindFirstChild("Items") end, function(o)
		return o.Name == "Leather Body" or o.Name == "Iron Body"
	end, nil },
	{ "Kéo Tất Cả Băng Gạc", function() return Workspace:FindFirstChild("Items") end, function(o) return o.Name == "Bandage" end, 0.1 },
	{ "Kéo Tất Cả Hộp Y Tế", function() return Workspace:FindFirstChild("Items") end, function(o) return o.Name == "MedKit" end, nil },
	{ "Kéo Tất Cả Tiền Xu", function() return Workspace:FindFirstChild("Items") end, function(o) return o.Name == "Coin Stack" end, nil },
	{ "Kéo Tất Cả Radio Cũ", function() return Workspace:FindFirstChild("Items") end, function(o) return o.Name == "Old Radio" end, nil },
	{ "Kéo Tất Cả Lốp Xe", function() return Workspace:FindFirstChild("Items") end, function(o) return o.Name == "Tyre" end, nil },
	{ "Kéo Tất Cả Quạt Hỏng", function() return Workspace:FindFirstChild("Items") end, function(o) return o.Name == "Broken Fan" end, nil },
	{ "Kéo Tất Cả Lò Vi Sóng Hỏng", function() return Workspace:FindFirstChild("Items") end, function(o) return o.Name == "Broken Microwave" end, nil },
	{ "Kéo Tất Cả Bu Lông", function() return Workspace:FindFirstChild("Items") end, function(o) return o.Name == "Bolt" end, nil },
	{ "Kéo Tất Cả Tấm Kim Loại", function() return Workspace:FindFirstChild("Items") end, function(o) return o.Name == "Sheet Metal" end, nil },
	{ "Kéo Tất Cả Hộp Hạt Giống", function() return Workspace:FindFirstChild("Items") end, function(o) return o.Name == "Seed Box" end, nil },
	{ "Kéo Tất Cả Ghế", function() return Workspace:FindFirstChild("Items") end, function(o) return o.Name == "Chair" end, nil },
}

-- ===================== MODULE: StateManager =====================
local State = {
	Flags = { PTeam = true, EspTeam = true, EspEnemyOnly = false, FloatBtns = true },
	Snap = {},
	_l = {},
	_setting = {},
	Cfg = {
		ScanRange = 150, ModRange = 150,
		SafeHeight = 15, KillOffset = 4,
		DroneHeight = 6, DownDepth = 8,
		FlySpeed = 50, WalkSpeed = 32,
		HitboxSize = 12, BurrowDepth = 12, HeadBury = 4,
		BarrierSize = 14, LegLength = 20, NeckLength = 15,
		CagePad = 3, FallSpeed = 80, WeakBury = 0.5, WeakReach = 15, AimFov = 150, AimRange = 300,
		AttackInterval = 0.15, AimSmooth = 0.35,
	},
	Range = {
		ScanRange = { 10, 500, 1 }, ModRange = { 10, 500, 1 },
		SafeHeight = { 3, 80, 1 }, KillOffset = { 1, 20, 0.5 },
		DroneHeight = { 1, 100, 1 }, DownDepth = { 2, 100, 1 },
		FlySpeed = { 5, 300, 1 }, WalkSpeed = { 1, 300, 1 },
		HitboxSize = { 2, 60, 1 }, BurrowDepth = { 2, 100, 1 }, HeadBury = { 0.5, 20, 0.5 },
		BarrierSize = { 6, 60, 1 }, LegLength = { 2, 100, 1 }, NeckLength = { 2, 100, 1 },
		CagePad = { 1, 30, 0.5 }, FallSpeed = { 10, 300, 1 }, WeakBury = { 0.2, 0.9, 0.05 }, WeakReach = { 5, 60, 1 },
		AimFov = { 20, 800, 1 }, AimRange = { 20, 2000, 5 }, AttackInterval = { 0.02, 2, 0.01 }, AimSmooth = { 0.02, 1, 0.01 },
	},
}

-- Nhóm loại trừ lẫn nhau để tránh xung đột chuyển động / ngắm / biến dạng model
local GROUPS = {
	{ "TeleDron", "TeleKill", "FlyAir", "FlyDron", "FlyDown" },
	{ "AllModIm", "ModelDonTho", "ModelHeadDown", "ModBack", "ModelBayMau", "ModYeu" },
	{ "Aimbot", "PAimbot", "PAimlock" },
}

function State:Get(f)
	return self.Flags[f] == true
end

function State:_fire(key, ...)
	local list = self._l[key]
	if not list then return end
	local snapshot = table.clone(list)
	for _, fn in ipairs(snapshot) do
		local ok, err = pcall(fn, ...)
		if not ok then warn("[Panel]", key, err) end
	end
end

function State:Bind(key, fn)
	self._l[key] = self._l[key] or {}
	table.insert(self._l[key], fn)
end

function State:Set(flag, on)
	on = on == true
	if self:Get(flag) == on then return end
	if self._setting[flag] then return end
	self._setting[flag] = true

	if on then
		for _, g in ipairs(GROUPS) do
			if table.find(g, flag) then
				for _, o in ipairs(g) do
					if o ~= flag and self:Get(o) then
						self:Set(o, false)
					end
				end
			end
		end
	end

	self.Flags[flag] = on
	self:_fire(flag, on)
	self:_fire("*", flag, on)
	self._setting[flag] = nil
end

function State:SetCfg(k, v)
	if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return false end
	local r = self.Range[k]
	if r then v = clamp(v, r[1], r[2]) end
	if self.Cfg[k] == v then return true end
	self.Cfg[k] = v
	self:_fire("cfg", k, v)
	return true
end

function State:Save(k, v)
	if self.Snap[k] == nil then self.Snap[k] = { v = v } end
end

function State:Take(k)
	local s = self.Snap[k]
	self.Snap[k] = nil
	if s then return s.v end
	return nil
end

local Features = {}

local function feature(flag, enable)
	State:Bind(flag, function(on)
		local old = Features[flag]
		if old then
			old:Clean()
			Features[flag] = nil
		end
		if on then
			local m = Maid.new()
			Features[flag] = m
			local ok, err = pcall(enable, m)
			if not ok then
				warn("[Panel] Lỗi bật " .. flag .. ": " .. tostring(err))
				m:Clean()
				Features[flag] = nil
				task.defer(function()
					State:Set(flag, false)
				end)
			end
		end
	end)
end

-- ===================== MODULE: TargetScanner =====================
local Scanner = { Cand = {}, List = {}, _acc = 0 }

function Scanner:Check(hum)
	if not hum or not hum.Parent then return nil end
	local okHealth, hp = pcall(function() return hum.Health end)
	if not okHealth or type(hp) ~= "number" or hp <= 0 then return nil end
	local m = hum.Parent
	if not m or not m:IsA("Model") then return nil end
	if m == LP.Character or Players:GetPlayerFromCharacter(m) then return nil end
	local r = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
	if not r or not r:IsA("BasePart") then return nil end
	return m, r
end

local function isMobAlive(e)
	if not e or not e.model or not e.model.Parent then return false end
	local hum = e.hum
	if not hum or not hum.Parent then
		hum = e.model:FindFirstChildOfClass("Humanoid")
	end
	if not hum or not hum.Parent then return false end
	local okHealth, hp = pcall(function() return hum.Health end)
	if not okHealth or type(hp) ~= "number" or hp <= 0 then return false end
	return true
end

function Scanner:Refresh()
	local _, hrp = me()
	if not hrp then
		self.List = {}
		return
	end
	local range = math.max(State.Cfg.ScanRange, State.Cfg.ModRange) + 25
	local pos = hrp.Position
	local list = {}
	for hum in pairs(self.Cand) do
		local m, r = self:Check(hum)
		if m and r then
			local d = (r.Position - pos).Magnitude
			if d <= range then
				list[#list + 1] = { model = m, hum = hum, root = r, dist = d }
			end
		elseif not hum or not hum.Parent then
			self.Cand[hum] = nil
		end
	end
	for _, e in ipairs(list) do
		e.score = e.dist + math.abs(e.root.Position.Y - pos.Y) * 0.25
	end
	table.sort(list, function(a, b) return a.score < b.score end)
	self.List = list
end

function Scanner:Init(maid)
	local function add(d)
		if d:IsA("Humanoid") then self.Cand[d] = true end
	end
	for _, d in ipairs(Workspace:GetDescendants()) do add(d) end
	maid:Add(Workspace.DescendantAdded:Connect(add))
	maid:Add(Workspace.DescendantRemoving:Connect(function(d) self.Cand[d] = nil end))
	maid:Add(RunService.Heartbeat:Connect(function(dt)
		self._acc += dt
		if self._acc >= 0.1 then
			self._acc = 0
			self:Refresh()
		end
	end))
end

-- ===================== MODULE: CombatEngine =====================
local Combat = { Locked = nil, _last = 0, _weakT = 0 }

Combat.AttackHook = function(_, _)
	local c = LP.Character
	local tool = c and c:FindFirstChildOfClass("Tool")
	if tool then
		pcall(function() tool:Activate() end)
	end
end

Combat.RangedAimDownHook = function(_) end
Combat.BlockDamageHook = function(_, _) end
Combat.ModBackHook = function(_, _) end
Combat.VoidHook = function(e)
	if e and e.hum and e.hum.Parent and e.hum.Health > 0 then
		pcall(function() e.hum.Health = 0 end)
	end
end
Combat.WeakHook = function(e)
	if not e or not e.model then return end
	local r = ReplicatedStorage:FindFirstChild("PanelKill")
	if r and r:IsA("RemoteEvent") then
		pcall(function() r:FireServer(e.model) end)
	end
	if e.hum and e.hum.Parent and e.hum.Health > 0 then
		pcall(function() e.hum.Health = 0 end)
	end
end

function Combat:Attack(t, mode)
	local now = os.clock()
	if (now - self._last) < State.Cfg.AttackInterval then return end
	self._last = now
	local ok, err = pcall(self.AttackHook, t, mode)
	if not ok then warn("[Panel] AttackHook:", err) end
end

function Combat:Pick(range)
	local _, hrp = me()
	if not hrp then
		self.Locked = nil
		return nil
	end
	local l = self.Locked
	if l and l.hum then
		local m, r = Scanner:Check(l.hum)
		if m and r then
			local d = (r.Position - hrp.Position).Magnitude
			if d <= range + 10 then
				l.model, l.root, l.dist = m, r, d
				return l
			end
		end
		self.Locked = nil
	end
	for _, e in ipairs(Scanner.List) do
		if e.dist <= range and Scanner:Check(e.hum) then
			self.Locked = e
			return e
		end
	end
	return nil
end

function Combat:Hover(on)
	local _, _, hum = me()
	if on then
		if hum then
			if not State.Snap.ps_hover then State:Save("ps_hover", hum.PlatformStand) end
			hum.PlatformStand = true
		end
	else
		local v = State:Take("ps_hover")
		if hum and hum.Parent and v ~= nil then
			pcall(function() hum.PlatformStand = v end)
		end
	end
end

local HLFolder
local HB = { snap = {} }

local function hbExpand(p, size, kind)
	local s = HB.snap[p]
	if not s then
		s = { Size = p.Size, CanCollide = p.CanCollide, Massless = p.Massless, Transparency = p.Transparency, kind = kind }
		HB.snap[p] = s
	end
	p.Size = size
	p.CanCollide = false
	if kind == "root" then
		p.Transparency = math.max(s.Transparency, 0.85)
		if not s.box and HLFolder and HLFolder.Parent then
			s.box = new("BoxHandleAdornment", {
				Adornee = p, Size = size, AlwaysOnTop = true, ZIndex = 1,
				Transparency = 0.7, Color3 = Color3.fromRGB(255, 90, 90),
			}, HLFolder)
		end
		if s.box then s.box.Size = size end
	else
		p.Massless = true
	end
end

local function hbRestore(p, s)
	if s.box then
		pcall(function() s.box:Destroy() end)
		s.box = nil
	end
	if p and p.Parent then
		pcall(function()
			p.Size, p.CanCollide, p.Massless, p.Transparency = s.Size, s.CanCollide, s.Massless, s.Transparency
		end)
	end
end

function HB:RestoreAll()
	for p, s in pairs(self.snap) do hbRestore(p, s) end
	table.clear(self.snap)
end

function HB:Step()
	local size = Vector3.one * State.Cfg.HitboxSize
	local c = LP.Character
	local bp = LP:FindFirstChildOfClass("Backpack")
	for _, holder in ipairs({ c, bp }) do
		if holder then
			for _, t in ipairs(holder:GetChildren()) do
				if t:IsA("Tool") then
					for _, p in ipairs(t:GetDescendants()) do
						if p:IsA("BasePart") then hbExpand(p, size, "tool") end
					end
				end
			end
		end
	end
	local inR = {}
	for _, e in ipairs(Scanner.List) do
		if e.dist <= State.Cfg.ScanRange and e.root and e.root.Parent then
			inR[e.root] = true
			hbExpand(e.root, size, "root")
		end
	end
	for p, s in pairs(self.snap) do
		if not p.Parent then
			hbRestore(p, s)
			self.snap[p] = nil
		elseif s.kind == "root" and not inR[p] then
			hbRestore(p, s)
			self.snap[p] = nil
		end
	end
end

local Mob = { recs = {} }
local MODE = { AllModIm = "im", ModelDonTho = "burrow", ModelHeadDown = "head", ModYeu = "half" }

local function headDownCF(model, bury)
	local pivot = model:GetPivot()
	local bbCF, bbSize = model:GetBoundingBox()
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local fl = { model, LP.Character }
	for _, x in ipairs(RayIgnore) do
		if x and x.Parent then fl[#fl + 1] = x end
	end
	rp.FilterDescendantsInstances = fl
	local from = bbCF.Position + Vector3.new(0, bbSize.Y / 2 + 2, 0)
	local hit = Workspace:Raycast(from, Vector3.new(0, -1000, 0), rp)
	local groundY = hit and hit.Position.Y or (bbCF.Position.Y - bbSize.Y / 2)
	local _, yaw = pivot:ToEulerAnglesYXZ()
	local boxCF = CFrame.new(bbCF.X, groundY - bury + bbSize.Y / 2, bbCF.Z)
		* CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.pi, 0, 0)
	return boxCF * bbCF:ToObjectSpace(pivot)
end

local function halfCF(model, frac)
	local pivot = model:GetPivot()
	local bbCF, bbSize = model:GetBoundingBox()
	local bottom = bbCF.Position.Y - bbSize.Y / 2
	local groundY = bottom
	return pivot + Vector3.new(0, (groundY - frac * bbSize.Y) - bottom, 0)
end

function Mob:Apply(e, mode, param)
	local m, hum = e.model, e.hum
	local rec = {
		mode = mode, param = param, pivot = m:GetPivot(), hum = hum,
		ws = hum.WalkSpeed, jp = hum.JumpPower, jh = hum.JumpHeight, ar = hum.AutoRotate,
		anch = {}, touch = {},
	}
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			rec.anch[p], rec.touch[p] = p.Anchored, p.CanTouch
			p.Anchored = true
			p.CanTouch = false
		end
	end
	if mode == "burrow" then
		rec.target = rec.pivot - Vector3.new(0, param, 0)
	elseif mode == "head" then
		rec.target = headDownCF(m, param)
	elseif mode == "half" then
		rec.target = halfCF(m, param)
	end
	if rec.target then m:PivotTo(rec.target) end
	self.recs[m] = rec
	return rec
end

function Mob:Hold(e, rec)
	local h = e.hum
	if h and h.Parent then
		h.WalkSpeed, h.JumpPower, h.JumpHeight, h.AutoRotate = 0, 0, 0, false
	end
	if e.root and e.root.Parent and e.root.Anchored == false then
		e.root.Anchored = true
	end
	if rec.mode == "im" then
		pcall(Combat.RangedAimDownHook, e)
	end
	if rec.target and e.model and e.model.Parent and (e.model:GetPivot().Position - rec.target.Position).Magnitude > 1 then
		e.model:PivotTo(rec.target)
	end
end

function Mob:Restore(model)
	local rec = self.recs[model]
	if not rec then return end
	self.recs[model] = nil
	if rec.target and model and model.Parent and not (rec.mode == "half" and rec.hum and rec.hum.Parent and rec.hum.Health <= 0) then
		pcall(function() model:PivotTo(rec.pivot) end)
	end
	for p, a in pairs(rec.anch) do
		if p and p.Parent then
			pcall(function()
				p.Anchored = a
				p.CanTouch = rec.touch[p]
			end)
		end
	end
	local h = rec.hum
	if h and h.Parent then
		pcall(function()
			h.WalkSpeed, h.JumpPower, h.JumpHeight, h.AutoRotate = rec.ws, rec.jp, rec.jh, rec.ar
		end)
	end
end

function Mob:RestoreAll()
	for model in pairs(self.recs) do
		self:Restore(model)
	end
end

function Mob:Step(mode)
	local range = State.Cfg.ModRange
	local param = (mode == "burrow" and State.Cfg.BurrowDepth) or (mode == "head" and State.Cfg.HeadBury) or (mode == "half" and State.Cfg.WeakBury) or 0
	local seen = {}
	for _, e in ipairs(Scanner.List) do
		local rec = self.recs[e.model]
		if e.dist <= range or (rec and e.dist <= range + 20) then
			seen[e.model] = true
			if rec and (rec.mode ~= mode or rec.param ~= param) then
				self:Restore(e.model)
				rec = nil
			end
			if not rec then rec = self:Apply(e, mode, param) end
			self:Hold(e, rec)
		end
	end
	for model in pairs(self.recs) do
		if not seen[model] then self:Restore(model) end
	end
end

local Morph = { recs = { legs = {}, head = {} } }

local function setSnap(undo, inst, prop, val)
	undo[#undo + 1] = { inst, prop, inst[prop] }
	inst[prop] = val
end

function Morph:Apply(kind, e, amount)
	local undo, joints, m = {}, {}, e.model
	local legCount = 0
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("JointInstance") then joints[#joints + 1] = d end
		if d:IsA("BasePart") and d.Name:find("Leg") then legCount += 1 end
	end
	if kind == "legs" then
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") and p.Name:find("Leg") and not p.Name:find("Upper") then
				local sz = p.Size
				setSnap(undo, p, "Size", Vector3.new(sz.X, sz.Y + amount, sz.Z))
				for _, j in ipairs(joints) do
					local isKnee = j.Part1 == p
					local isAnkle = j.Part0 == p and j.Part1 and j.Part1.Name:find("Foot")
					if isKnee or isAnkle then
						setSnap(undo, j, "C0", CFrame.new(0, -amount / 2, 0) * j.C0)
					end
				end
			end
		end
	else
		local head = m:FindFirstChild("Head")
		local biped = legCount >= 2 and legCount <= 6
		if head and head:IsA("BasePart") and e.root and e.root.Parent then
			for _, j in ipairs(joints) do
				if j.Part1 == head and j.Part0 then
					local dir = biped and Vector3.yAxis or e.root.CFrame.LookVector
					local localDir = j.Part0.CFrame:VectorToObjectSpace(dir) * amount
					setSnap(undo, j, "C0", CFrame.new(localDir) * j.C0)
				end
			end
		end
	end
	return undo
end

function Morph:Restore(kind, model)
	local r = self.recs[kind][model]
	if not r then return end
	self.recs[kind][model] = nil
	for i = #r.undo, 1, -1 do
		local u = r.undo[i]
		if u[1] and u[1].Parent then
			pcall(function() u[1][u[2]] = u[3] end)
		end
	end
end

function Morph:RestoreAll(kind)
	for model in pairs(self.recs[kind]) do
		self:Restore(kind, model)
	end
end

function Morph:Step(kind)
	local amount = kind == "legs" and State.Cfg.LegLength or State.Cfg.NeckLength
	local recs, range, seen = self.recs[kind], State.Cfg.ModRange, {}
	for _, e in ipairs(Scanner.List) do
		local r = recs[e.model]
		if e.dist <= range or (r and e.dist <= range + 20) then
			seen[e.model] = true
			if r and r.amount ~= amount then
				self:Restore(kind, e.model)
				r = nil
			end
			if not r then
				recs[e.model] = { amount = amount, undo = self:Apply(kind, e, amount) }
			end
		end
	end
	for model in pairs(recs) do
		if not seen[model] then self:Restore(kind, model) end
	end
end

function Combat:WeakStrike()
	local _, hrp = me()
	if not hrp then return end
	local now = os.clock()
	if (now - (self._weakT or 0)) < 0.15 then return end
	self._weakT = now
	local best, bestD, reach = nil, math.huge, State.Cfg.WeakReach
	for model, rec in pairs(Mob.recs) do
		if rec.mode == "half" and model and model.Parent and rec.hum and rec.hum.Parent and rec.hum.Health > 0 then
			local d = (model:GetPivot().Position - hrp.Position).Magnitude
			if d <= reach + 5 and d < bestD then
				best, bestD = model, d
			end
		end
	end
	if best then
		local rec = Mob.recs[best]
		if rec and rec.hum then
			pcall(Combat.WeakHook, { model = best, hum = rec.hum, root = rec.hum.RootPart or best.PrimaryPart })
		end
	end
end

function Combat:InitExtra()
	for flag, kind in pairs({ LongLegs = "legs", LongHead = "head" }) do
		feature(flag, function(m)
			local acc = 1
			m:Add(RunService.Heartbeat:Connect(function(dt)
				acc += dt
				if acc >= 0.3 then
					acc = 0
					Morph:Step(kind)
				end
			end))
			m:Add(function() Morph:RestoreAll(kind) end)
		end)
	end

	feature("ModBack", function(m)
		local snap = {}
		local function restore(model)
			local r = snap[model]
			if not r then return end
			snap[model] = nil
			if r.hum and r.hum.Parent then
				pcall(function() r.hum.AutoRotate = r.ar end)
			end
		end
		local acc = 0
		m:Add(RunService.Heartbeat:Connect(function(dt)
			local _, hrp = me()
			if not hrp then return end
			acc += dt
			local callHook = acc >= 0.2
			if callHook then acc = 0 end
			local seen = {}
			for _, e in ipairs(Scanner.List) do
				local known = snap[e.model]
				if e.dist <= State.Cfg.ModRange or (known and e.dist <= State.Cfg.ModRange + 20) then
					seen[e.model] = true
					if not known and e.hum then
						snap[e.model] = { hum = e.hum, ar = e.hum.AutoRotate }
					end
					if e.hum and e.hum.Parent then
						e.hum.AutoRotate = false
					end
					if e.root and e.root.Parent then
						local pos = e.root.Position
						local away = Vector3.new(pos.X - hrp.Position.X, 0, pos.Z - hrp.Position.Z)
						if away.Magnitude > 0.1 then
							local dir = away.Unit
							e.root.CFrame = CFrame.lookAt(pos, pos + dir)
							if callHook then pcall(Combat.ModBackHook, e, dir) end
						end
					end
				end
			end
			for model in pairs(snap) do
				if not seen[model] then restore(model) end
			end
		end))
		m:Add(function()
			for model in pairs(snap) do restore(model) end
		end)
	end)

	feature("ModelNoDame", function(m)
		local folder = m:Add(new("Folder", { Name = "DbgNoDame" }, Workspace))
		table.insert(RayIgnore, folder)
		m:Add(function()
			local i = table.find(RayIgnore, folder)
			if i then table.remove(RayIgnore, i) end
		end)
		local cages = {}
		local function drop(model)
			local c = cages[model]
			if not c then return end
			cages[model] = nil
			for _, w in ipairs(c.parts) do
				if w and w.Parent then w:Destroy() end
			end
		end
		local function make()
			local parts = {}
			for i = 1, 6 do
				parts[i] = new("Part", {
					Anchored = true, CanCollide = true, CanQuery = true, CanTouch = false,
					CastShadow = false, Transparency = 1, Size = Vector3.one,
				}, folder)
			end
			return parts
		end
		local t = 1
		local function layout(c, withSize)
			local d, W = c.dim, c.parts
			local center = c.root.Position + c.off
			local ox, oy, oz = d.X / 2 + t / 2, d.Y / 2 + t / 2, d.Z / 2 + t / 2
			if withSize then
				local sx, sy, sz = Vector3.new(t, d.Y + 2 * t, d.Z + 2 * t), Vector3.new(d.X + 2 * t, t, d.Z + 2 * t), Vector3.new(d.X + 2 * t, d.Y + 2 * t, t)
				W[1].Size, W[2].Size, W[3].Size, W[4].Size, W[5].Size, W[6].Size = sx, sx, sy, sy, sz, sz
			end
			W[1].CFrame = CFrame.new(center + Vector3.new(ox, 0, 0))
			W[2].CFrame = CFrame.new(center + Vector3.new(-ox, 0, 0))
			W[3].CFrame = CFrame.new(center + Vector3.new(0, oy, 0))
			W[4].CFrame = CFrame.new(center + Vector3.new(0, -oy, 0))
			W[5].CFrame = CFrame.new(center + Vector3.new(0, 0, oz))
			W[6].CFrame = CFrame.new(center + Vector3.new(0, 0, -oz))
		end
		local acc = 1
		m:Add(RunService.Heartbeat:Connect(function(dt)
			acc += dt
			local refresh = acc >= 0.3
			if refresh then
				acc = 0
				local seen, count = {}, 0
				for _, e in ipairs(Scanner.List) do
					local c = cages[e.model]
					if count < 25 and e.model and e.model.Parent and e.root and e.root.Parent and (e.dist <= State.Cfg.ModRange or (c and e.dist <= State.Cfg.ModRange + 20)) then
						count += 1
						seen[e.model] = true
						if not c then
							c = { parts = make() }
							cages[e.model] = c
						end
						local bbCF = e.model:GetBoundingBox()
						c.root = e.root
						c.off = bbCF.Position - e.root.Position
						c.dim = e.model:GetExtentsSize() + Vector3.one * State.Cfg.CagePad * 2
						layout(c, true)
					end
				end
				for model in pairs(cages) do
					if not seen[model] then drop(model) end
				end
			end
			for _, c in pairs(cages) do
				if c.dim and c.root and c.root.Parent then layout(c, false) end
			end
		end))
		m:Add(function()
			for model in pairs(cages) do drop(model) end
		end)
	end)

	feature("ModelBayMau", function(m)
		local recs = {}
		local function restore(model, rec, alive)
			recs[model] = nil
			for part, v in pairs(rec.cc) do
				if part and part.Parent then
					pcall(function()
						part.CanCollide, part.Anchored = v.cc, v.an
					end)
				end
			end
			if rec.hum and rec.hum.Parent then
				pcall(function() rec.hum.PlatformStand = rec.ps end)
			end
			if alive and model and model.Parent then
				for part in pairs(rec.cc) do
					if part and part.Parent then
						pcall(function()
							part.AssemblyLinearVelocity = Vector3.zero
							part.AssemblyAngularVelocity = Vector3.zero
						end)
					end
				end
				pcall(function() model:PivotTo(rec.pivot) end)
			end
		end
		local acc = 1
		m:Add(RunService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc >= 0.2 then
				acc = 0
				for _, e in ipairs(Scanner.List) do
					if e.dist <= State.Cfg.ModRange and not recs[e.model] and e.hum and e.root then
						local rec = { hum = e.hum, root = e.root, ps = e.hum.PlatformStand, pivot = e.model:GetPivot(), cc = {}, vy = 15 }
						for _, part in ipairs(e.model:GetDescendants()) do
							if part:IsA("BasePart") then
								rec.cc[part] = { cc = part.CanCollide, an = part.Anchored }
								part.CanCollide = false
								part.Anchored = true
							end
						end
						e.hum.PlatformStand = true
						recs[e.model] = rec
					end
				end
				for model, rec in pairs(recs) do
					if model and model.Parent then
						for _, part in ipairs(model:GetDescendants()) do
							if part:IsA("BasePart") and not rec.cc[part] then
								rec.cc[part] = { cc = part.CanCollide, an = part.Anchored }
								part.CanCollide = false
								part.Anchored = true
							end
						end
					end
				end
			end
			for model, rec in pairs(recs) do
				local h = rec.hum
				if not model or not model.Parent or not h or not h.Parent then
					recs[model] = nil
				elseif h.Health <= 0 then
					restore(model, rec, false)
				else
					local r = rec.root
					h.PlatformStand = true
					if r and r.Parent then
						rec.vy = math.min(rec.vy + Workspace.Gravity * dt, State.Cfg.FallSpeed)
						model:PivotTo(model:GetPivot() - Vector3.new(0, rec.vy * dt, 0))
						local killY = math.max(Workspace.FallenPartsDestroyHeight + 50, rec.pivot.Position.Y - 600)
						if not rec.killed and r.Position.Y < killY then
							rec.killed = true
							pcall(Combat.VoidHook, { model = model, hum = h, root = r })
						end
					end
				end
			end
		end))
		m:Add(function()
			for model, rec in pairs(recs) do
				local isAlive = rec.hum and rec.hum.Parent and rec.hum.Health > 0
				restore(model, rec, isAlive)
			end
		end)
	end)

	feature("ModYeu", function(m)
		local hooked = {}
		local function hook(tool)
			if hooked[tool] then return end
			hooked[tool] = true
			m:Add(tool.Activated:Connect(function() Combat:WeakStrike() end))
		end
		local function watch(char)
			if not char then return end
			for _, ch in ipairs(char:GetChildren()) do
				if ch:IsA("Tool") then hook(ch) end
			end
			m:Add(char.ChildAdded:Connect(function(ch)
				if ch:IsA("Tool") then hook(ch) end
			end))
		end
		if LP.Character then watch(LP.Character) end
		m:Add(LP.CharacterAdded:Connect(watch))
		m:Add(UIS.InputBegan:Connect(function(i, gp)
			if gp then return end
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				Combat:WeakStrike()
			end
		end))
	end)

	feature("PlayerBarrier", function(m)
		local folder = m:Add(new("Folder", { Name = "DbgBarrier" }, Workspace))
		local walls = {}
		for i = 1, 6 do
			walls[i] = new("Part", {
				Anchored = true, CanCollide = true, CanQuery = false, CanTouch = false,
				CastShadow = false, Transparency = 1, Size = Vector3.one,
			}, folder)
		end
		local touchSnap = {}
		local function restoreModel(model)
			local sn = touchSnap[model]
			if not sn then return end
			touchSnap[model] = nil
			for part, v in pairs(sn) do
				if part and part.Parent then
					pcall(function() part.CanTouch = v end)
				end
			end
		end
		local _, _, h0 = me()
		local last = h0 and h0.Health

		m:Add(RunService.Heartbeat:Connect(function()
			local _, hrp, h = me()
			if not hrp then return end
			local sz, t, pos = State.Cfg.BarrierSize, 1, hrp.Position
			local o = sz / 2
			local defs = {
				{ Vector3.new(o, 0, 0), Vector3.new(t, sz, sz) }, { Vector3.new(-o, 0, 0), Vector3.new(t, sz, sz) },
				{ Vector3.new(0, o, 0), Vector3.new(sz, t, sz) }, { Vector3.new(0, -o, 0), Vector3.new(sz, t, sz) },
				{ Vector3.new(0, 0, o), Vector3.new(sz, sz, t) }, { Vector3.new(0, 0, -o), Vector3.new(sz, sz, t) },
			}
			for i, d in ipairs(defs) do
				walls[i].Size = d[2]
				walls[i].CFrame = CFrame.new(pos + d[1])
			end
			if h then
				if last and h.Health < last then h.Health = last else last = h.Health end
			end
		end))

		local acc = 0
		m:Add(RunService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc < 0.3 then return end
			acc = 0
			local near, mobs = {}, {}
			for _, e in ipairs(Scanner.List) do
				if e.dist <= State.Cfg.BarrierSize + 15 and e.model then
					near[e.model] = true
					mobs[#mobs + 1] = e
					if not touchSnap[e.model] then
						local sn = {}
						for _, part in ipairs(e.model:GetDescendants()) do
							if part:IsA("BasePart") then
								sn[part] = part.CanTouch
								part.CanTouch = false
							end
						end
						touchSnap[e.model] = sn
					end
				end
			end
			for model in pairs(touchSnap) do
				if not near[model] then restoreModel(model) end
			end
			local _, _, h = me()
			pcall(Combat.BlockDamageHook, h, mobs)
		end))
		m:Add(function()
			for model in pairs(touchSnap) do restoreModel(model) end
		end)
	end)
end

function Combat:Init()
	local function tele(flag, place)
		feature(flag, function(m)
			m:Add(RunService.Heartbeat:Connect(function()
				local _, hrp = me()
				if not hrp then return end
				local t = Combat:Pick(State.Cfg.ScanRange)
				if not t or not t.root or not t.root.Parent then
					Combat:Hover(false)
					return
				end
				Combat:Hover(true)
				hrp.CFrame = place(t)
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
				Combat:Attack(t, flag)
			end))
			m:Add(function()
				Combat:Hover(false)
				Combat.Locked = nil
			end)
		end)
	end

	tele("TeleDron", function(t)
		local tp = t.root.Position
		return CFrame.lookAt(tp + Vector3.new(0, State.Cfg.SafeHeight, 0), tp, Vector3.zAxis)
	end)

	tele("TeleKill", function(t)
		local pos = t.root.CFrame * Vector3.new(0, 0, State.Cfg.KillOffset)
		return CFrame.lookAt(pos, t.root.Position)
	end)

	feature("Aimbot", function(m)
		local stepName = "DbgAimbot_" .. INSTANCE_TOKEN
		RunService:BindToRenderStep(stepName, Enum.RenderPriority.Camera.Value + 1, function()
			local c = getCamera()
			if not c then return end
			local t = Combat:Pick(State.Cfg.ScanRange)
			if not t or not t.model or not t.model.Parent then return end
			local head = t.model:FindFirstChild("Head")
			local aim = (head and head:IsA("BasePart") and head.Position) or (t.root and t.root.Position)
			if not aim then return end
			local pos = c.CFrame.Position
			if (aim - pos).Magnitude < 0.5 then return end
			c.CFrame = c.CFrame:Lerp(CFrame.lookAt(pos, aim), State.Cfg.AimSmooth)
		end)
		m:Add(function()
			pcall(function() RunService:UnbindFromRenderStep(stepName) end)
		end)
	end)

	feature("HitboxAllMod", function(m)
		local acc = 1
		m:Add(RunService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc >= 0.25 then
				acc = 0
				HB:Step()
			end
		end))
		m:Add(function() HB:RestoreAll() end)
	end)

	for flag, mode in pairs(MODE) do
		feature(flag, function(m)
			local acc = 1
			m:Add(RunService.Heartbeat:Connect(function(dt)
				acc += dt
				if acc >= 0.2 then
					acc = 0
					Mob:Step(mode)
				end
			end))
			m:Add(function() Mob:RestoreAll() end)
		end)
	end
end

-- ===================== MODULE: EspEngine =====================
local _dmgCache = {}

local function canDamagePlayer(pl, ch, hum)
	if not ch or not ch.Parent or not hum or not hum.Parent then
		return false
	end
	local okHp, hp = pcall(function() return hum.Health end)
	if not okHp or type(hp) ~= "number" or hp <= 0 then
		return false
	end
	local okState, st = pcall(function() return hum:GetState() end)
	if okState and st == Enum.HumanoidStateType.Dead then
		return false
	end
	local okFF, ff = pcall(function() return ch:FindFirstChildOfClass("ForceField") end)
	if okFF and ff ~= nil then
		return false
	end

	local now = os.clock()
	local key = pl or ch
	local cached = _dmgCache[key]
	if cached and cached.ch == ch and (now - cached.t) < 0.25 then
		return cached.ok
	end

	local ok = true
	for _, d in ipairs(ch:GetDescendants()) do
		if d:IsA("ForceField") then
			ok = false
			break
		end
		if d:IsA("BoolValue") then
			local low = string.lower(d.Name)
			if (low:find("god") or low:find("invuln") or low:find("immortal") or low:find("safe")) and d.Value == true then
				ok = false
				break
			end
		end
	end
	if ok then
		local okAttrImm, attrImm = pcall(function()
			return (pl and (pl:GetAttribute("Invulnerable") == true or pl:GetAttribute("GodMode") == true or pl:GetAttribute("Immortal") == true or pl:GetAttribute("SafeZone") == true))
				or ch:GetAttribute("Invulnerable") == true
				or ch:GetAttribute("GodMode") == true
				or ch:GetAttribute("Immortal") == true
				or ch:GetAttribute("SafeZone") == true
		end)
		if okAttrImm and attrImm then
			ok = false
		end
	end

	_dmgCache[key] = { ch = ch, ok = ok, t = now }
	return ok
end

local ESP_COLOR_PRESETS = {
	{ name = "Default", color = nil, hlColor = nil },
	{ name = "Red", color = Color3.fromRGB(255, 70, 70), hlColor = Color3.fromRGB(255, 95, 95) },
	{ name = "Green", color = Color3.fromRGB(70, 235, 115), hlColor = Color3.fromRGB(80, 255, 150) },
	{ name = "Cyan", color = Color3.fromRGB(70, 225, 255), hlColor = Color3.fromRGB(80, 255, 200) },
	{ name = "Blue", color = Color3.fromRGB(80, 160, 255), hlColor = Color3.fromRGB(100, 185, 255) },
	{ name = "Yellow", color = Color3.fromRGB(255, 225, 75), hlColor = Color3.fromRGB(255, 235, 110) },
	{ name = "Purple", color = Color3.fromRGB(185, 105, 255), hlColor = Color3.fromRGB(205, 130, 255) },
	{ name = "White", color = Color3.fromRGB(245, 245, 250), hlColor = Color3.fromRGB(255, 255, 255) },
}

local Esp = { recs = {}, hlN = 0, hlMax = 30, colorIndex = 1 }

function Esp:GetActiveColor(defaultColor)
	local preset = ESP_COLOR_PRESETS[self.colorIndex]
	if preset and preset.color then
		return preset.color
	end
	return defaultColor
end

function Esp:GetActiveHLColor(defaultHL)
	local preset = ESP_COLOR_PRESETS[self.colorIndex]
	if preset and preset.hlColor then
		return preset.hlColor
	end
	return defaultHL
end

function Esp:GetColorName()
	local preset = ESP_COLOR_PRESETS[self.colorIndex]
	return (preset and preset.name) or "Default"
end

function Esp:CycleColor()
	self.colorIndex += 1
	if self.colorIndex > #ESP_COLOR_PRESETS then
		self.colorIndex = 1
	end
	for _, rec in pairs(self.recs) do
		if rec.hl then
			pcall(function() rec.hl:Destroy() end)
			rec.hl = nil
			self.hlN = math.max(0, self.hlN - 1)
		end
	end
	return self:GetColorName(), self:GetActiveColor(Color3.fromRGB(255, 235, 110))
end

local function mkHL(adornee, parent, color)
	return new("Highlight", {
		Adornee = adornee, FillColor = color, OutlineColor = color,
		FillTransparency = 0.65, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
	}, parent)
end

local function measure(model, root)
	local inv = root.CFrame:Inverse()
	local mn, mx
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p ~= root and p.Name ~= "HumanoidRootPart" then
			local h = p.Size / 2
			local cf = inv * p.CFrame
			for ix = -1, 1, 2 do
				for iy = -1, 1, 2 do
					for iz = -1, 1, 2 do
						local v = cf * Vector3.new(h.X * ix, h.Y * iy, h.Z * iz)
						if mn then
							mn = Vector3.new(math.min(mn.X, v.X), math.min(mn.Y, v.Y), math.min(mn.Z, v.Z))
							mx = Vector3.new(math.max(mx.X, v.X), math.max(mx.Y, v.Y), math.max(mx.Z, v.Z))
						else
							mn, mx = v, v
						end
					end
				end
			end
		end
	end
	if not mn then
		local s = root.Size
		mn, mx = -s / 2, s / 2
	end
	return (mn + mx) / 2, (mx - mn)
end

local RED = Color3.fromRGB(255, 70, 70)

function Esp:Init(root)
	self.gui = root:Add(new("ScreenGui", { Name = "DbgEsp", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 50 }, getUiParent()))
	HLFolder = root:Add(new("Folder", { Name = "DbgEspHL" }, Workspace))
	self.folder = HLFolder
	root:Add(RunService.RenderStepped:Connect(function(dt) self:Update(dt) end))
end

function Esp:Comp(rec, key, on, make)
	if not on then
		if rec[key] then
			pcall(function() rec[key]:Destroy() end)
			rec[key] = nil
		end
		return nil
	end
	if not rec[key] then rec[key] = make() end
	return rec[key]
end

function Esp:Kill(rec)
	for _, k in ipairs({ "line", "box", "name", "dist" }) do
		if rec[k] then
			pcall(function() rec[k]:Destroy() end)
			rec[k] = nil
		end
	end
	if rec.hl then
		pcall(function() rec.hl:Destroy() end)
		rec.hl = nil
		self.hlN = math.max(0, self.hlN - 1)
	end
end

function Esp:Label()
	return new("TextLabel", {
		BackgroundTransparency = 1, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0,
		Font = Enum.Font.GothamBold, TextSize = 13, Size = UDim2.fromOffset(180, 14), Visible = false,
	}, self.gui)
end

function Esp:Draw(rec, e, dist, c, fl)
	local S = State
	local function on(k) return fl[k] ~= nil and S:Get(fl[k]) end
	local rp = c:WorldToViewportPoint(e.root.Position)
	local onScreen = rp.Z > 0

	if (os.clock() - rec.mt) > 0.5 then
		rec.center, rec.size = measure(e.model, e.root)
		rec.mt = os.clock()
	end

	local needBox = on("box") or on("name") or on("dist")
	local x0, y0, x1, y1
	if needBox and onScreen then
		local mnx, mny, mxx, mxy = math.huge, math.huge, -math.huge, -math.huge
		local validPts = 0
		local cf = e.root.CFrame
		for ix = -1, 1, 2 do
			for iy = -1, 1, 2 do
				for iz = -1, 1, 2 do
					local worldPt = cf * (rec.center + Vector3.new(ix, iy, iz) * rec.size / 2)
					local sp, inFront = c:WorldToViewportPoint(worldPt)
					if inFront and sp.Z > 0 then
						validPts += 1
						mnx, mny = math.min(mnx, sp.X), math.min(mny, sp.Y)
						mxx, mxy = math.max(mxx, sp.X), math.max(mxy, sp.Y)
					end
				end
			end
		end
		if validPts >= 1 then
			if validPts < 8 then
				local halfW = math.clamp(450 / math.max(rp.Z, 1), 16, 140)
				local halfH = math.clamp(750 / math.max(rp.Z, 1), 24, 220)
				mnx = math.min(mnx, rp.X - halfW)
				mxx = math.max(mxx, rp.X + halfW)
				mny = math.min(mny, rp.Y - halfH)
				mxy = math.max(mxy, rp.Y + halfH)
			end
			x0, y0, x1, y1 = mnx, mny, mxx, mxy
		end
	end

	local activeColor = self:GetActiveColor(fl.color)
	local activeHLColor = self:GetActiveHLColor(fl.hlColor)

	local line = self:Comp(rec, "line", on("line"), function()
		return new("Frame", { BackgroundColor3 = activeColor, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Visible = false }, self.gui)
	end)
	if line then
		line.BackgroundColor3 = activeColor
		if onScreen then
			local vs = c.ViewportSize
			local ax, ay, bx, by = vs.X / 2, 0, rp.X, rp.Y
			local dx, dy = bx - ax, by - ay
			line.Position = UDim2.fromOffset((ax + bx) / 2, (ay + by) / 2)
			line.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), 1.5)
			line.Rotation = math.deg(math.atan2(dy, dx))
			line.Visible = true
		else
			line.Visible = false
		end
	end

	local box = self:Comp(rec, "box", on("box"), function()
		local f = new("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false }, self.gui)
		new("UIStroke", { Color = activeColor, Thickness = 1.5 }, f)
		return f
	end)
	if box then
		local st = box:FindFirstChildOfClass("UIStroke")
		if st then st.Color = activeColor end
		if x0 then
			box.Position = UDim2.fromOffset(x0, y0)
			box.Size = UDim2.fromOffset(x1 - x0, y1 - y0)
			box.Visible = true
		else
			box.Visible = false
		end
	end

	local cx = x0 and (x0 + x1) / 2 or rp.X
	local top = y0 or (rp.Y - 25)
	local bot = y1 or (rp.Y + 25)

	local name = self:Comp(rec, "name", on("name"), function() return self:Label() end)
	if name then
		name.Text = e.model.Name
		name.AnchorPoint = Vector2.new(0.5, 1)
		name.Position = UDim2.fromOffset(cx, top - 2)
		name.Visible = onScreen
	end

	local dl = self:Comp(rec, "dist", on("dist"), function() return self:Label() end)
	if dl then
		dl.Text = string.format("%.0f studs (%.0fm)", dist, dist * 0.28)
		dl.TextColor3 = Color3.fromRGB(255, 230, 120)
		dl.AnchorPoint = Vector2.new(0.5, 0)
		dl.Position = UDim2.fromOffset(cx, bot + 2)
		dl.Visible = onScreen
	end

	if on("hl") then
		if not rec.hl and self.hlN < self.hlMax and self.folder and self.folder.Parent then
			rec.hl = mkHL(e.model, self.folder, activeHLColor)
			self.hlN += 1
		elseif rec.hl then
			rec.hl.FillColor = activeHLColor
			rec.hl.OutlineColor = activeHLColor
		end
	elseif rec.hl then
		pcall(function() rec.hl:Destroy() end)
		rec.hl = nil
		self.hlN = math.max(0, self.hlN - 1)
	end
end

local MOB_FL = { line = "EspLine", box = "EspBox", name = "EspName", dist = "EspDistance", hl = "EspHologram", color = RED, hlColor = Color3.fromRGB(80, 255, 200) }
local PLAYER_FL = { line = "EspLinePlayer", box = "EspBoxPlayer", name = "EspNamePlayer", dist = "EspDistPlayer", hl = "HologramPlayer", color = Color3.fromRGB(255, 95, 95), hlColor = Color3.fromRGB(255, 95, 95) }

function Esp:Update(dt)
	local c = getCamera()
	if not c or not self.gui or not self.gui.Parent then return end
	local S = State
	local _, hrp = me()
	local function anyOn(fl)
		for _, v in pairs(fl) do
			if type(v) == "string" and S:Get(v) then return true end
		end
		return false
	end
	local alive = {}
	local function track(e, dist, fl, kind)
		alive[e.model] = true
		local rec = self.recs[e.model]
		if rec and rec.kind ~= kind then
			self:Kill(rec)
			rec = nil
			self.recs[e.model] = nil
		end
		if not rec then
			rec = { mt = 0, center = Vector3.zero, size = Vector3.new(2, 5, 1), kind = kind }
			self.recs[e.model] = rec
		end
		self:Draw(rec, e, dist, c, fl)
	end
	local function isAnyPlayerRelatedModel(model)
		if not model or typeof(model) ~= "Instance" then
			return false
		end
		if Players:GetPlayerFromCharacter(model) ~= nil then
			return true
		end
		for _, pl in ipairs(Players:GetPlayers()) do
			local ch = pl.Character
			if ch and (ch == model or model:IsDescendantOf(ch) or ch:IsDescendantOf(model)) then
				return true
			end
		end
		local anc = model.Parent
		while anc and anc ~= Workspace do
			if Players:GetPlayerFromCharacter(anc) ~= nil then
				return true
			end
			for _, pl in ipairs(Players:GetPlayers()) do
				if anc == pl or (pl.Character and anc == pl.Character) then
					return true
				end
			end
			anc = anc.Parent
		end
		return false
	end

	local function isPureMobForEsp(e)
		if not e or not e.model or not e.model.Parent then
			return false
		end
		if not e.model:IsA("Model") then
			return false
		end
		if e.model == LP.Character or isAnyPlayerRelatedModel(e.model) then
			return false
		end
		if not e.root or not e.root:IsA("BasePart") or not e.root.Parent then
			return false
		end
		return isMobAlive(e)
	end

	if hrp then
		if anyOn(MOB_FL) then
			for _, e in ipairs(Scanner.List) do
				if isPureMobForEsp(e) then
					local dist = (e.root.Position - hrp.Position).Magnitude
					if dist <= S.Cfg.ScanRange then
						track(e, dist, MOB_FL, "mob")
					end
				end
			end
		end
		if anyOn(PLAYER_FL) then
			self._pAcc = (self._pAcc or 0) + (dt or 0)
			self._pCache = self._pCache or {}
			if self._pAcc >= 0.065 then
				self._pAcc = 0
				local freshList = {}
				for _, pl in ipairs(Players:GetPlayers()) do
					if pl ~= LP and pl.Parent then
						local ch = pl.Character
						local hum = ch and ch.Parent and ch:FindFirstChildOfClass("Humanoid")
						local r = ch and (
							ch:FindFirstChild("HumanoidRootPart")
							or ch:FindFirstChild("UpperTorso")
							or ch:FindFirstChild("Torso")
							or ch:FindFirstChild("Head")
							or ch.PrimaryPart
							or ch:FindFirstChildWhichIsA("BasePart")
						)
						local okHp, hp = pcall(function() return hum and hum.Health end)
						local aliveHp = (hum == nil) or (okHp and type(hp) == "number" and hp > 0)
						if ch and ch.Parent and r and r:IsA("BasePart") and r.Parent and aliveHp then
							freshList[#freshList + 1] = { model = ch, hum = hum, root = r, player = pl, isTeammate = isSameTeam(pl) }
						end
					end
				end
				self._pCache = freshList
			end
			for _, entry in ipairs(self._pCache) do
				local r = entry.root
				local ch = entry.model
				if ch and ch.Parent and r and r:IsA("BasePart") and r.Parent then
					local dist = (r.Position - hrp.Position).Magnitude
					if dist <= S.Cfg.ScanRange then
						track(entry, dist, PLAYER_FL, "player")
					end
				end
			end
		else
			self._pCache = nil
		end
	end
	for model, rec in pairs(self.recs) do
		if not alive[model] or (rec.kind == "mob" and isAnyPlayerRelatedModel(model)) then
			self:Kill(rec)
			self.recs[model] = nil
		end
	end
end

function Esp:Cleanup()
	for model, rec in pairs(self.recs) do
		self:Kill(rec)
		self.recs[model] = nil
	end
	self.hlN = 0
end

-- ===================== MODULE: AimPlayer =====================
local AimP = { cur = nil, lock = nil, sil = nil, _lastScan = 0, _candidates = {} }

local function isValidAimPlayer(pl, hrp)
	if not pl or pl == LP or not pl.Parent then
		return false, nil
	end
	if State:Get("PTeam") and sameTeam(pl) then
		return false, nil
	end
	local ch = pl.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not canDamagePlayer(pl, ch, hum) then
		return false, nil
	end
	local part = ch:FindFirstChild("Head") or ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso")
	if not part or not part:IsA("BasePart") or not part.Parent then
		return false, nil
	end
	if hrp and hrp.Parent then
		local dist = (part.Position - hrp.Position).Magnitude
		if dist > State.Cfg.AimRange then
			return false, nil
		end
	end
	return true, part
end

function AimP:LocatePlayers(hrp)
	local now = os.clock()
	if (now - self._lastScan) < 0.05 and #self._candidates > 0 then
		return self._candidates
	end
	self._lastScan = now
	local out = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl ~= LP and pl.Parent and not (State:Get("PTeam") and sameTeam(pl)) then
			local ok, part = isValidAimPlayer(pl, hrp)
			if ok and part then
				local dist = hrp and (part.Position - hrp.Position).Magnitude or 0
				out[#out + 1] = { player = pl, part = part, dist = dist }
			end
		end
	end
	table.sort(out, function(a, b) return a.dist < b.dist end)
	self._candidates = out
	return out
end

local function aimPart(pl, hrp)
	local ok, part = isValidAimPlayer(pl, hrp)
	if not ok then
		return nil
	end
	return part
end

local function screenScore(c, part, d)
	local sp = c:WorldToViewportPoint(part.Position)
	local fov = State:Get("PFov")
	if sp.Z <= 0 then
		if fov then return nil end
		return 1e5 + d
	end
	local vs = c.ViewportSize
	local sd = (Vector2.new(sp.X, sp.Y) - Vector2.new(vs.X / 2, vs.Y / 2)).Magnitude
	if fov and sd > State.Cfg.AimFov then return nil end
	return sd
end

function AimP:Best(c, hrp)
	local best, bestScore, bestPart
	local located = self:LocatePlayers(hrp)
	for _, item in ipairs(located) do
		local pl, part = item.player, item.part
		if not (State:Get("PTeam") and sameTeam(pl)) and part and part.Parent then
			local sc = screenScore(c, part, item.dist)
			if sc and (not bestScore or sc < bestScore) then
				best, bestScore, bestPart = pl, sc, part
			end
		end
	end
	return best, bestPart
end

function AimP:Target(c, hrp, slot, checkFov)
	local pl = self[slot]
	if pl then
		if State:Get("PTeam") and sameTeam(pl) then
			self[slot] = nil
			pl = nil
		else
			local part = aimPart(pl, hrp)
			if part and (not checkFov or screenScore(c, part, (part.Position - hrp.Position).Magnitude)) then
				return pl, part
			end
			self[slot] = nil
		end
	end
	local best, part = self:Best(c, hrp)
	self[slot] = best
	return best, part
end

local function aimAt(c, pos, alpha)
	local origin = c.CFrame.Position
	if (pos - origin).Magnitude < 0.5 then return end
	local goal = CFrame.lookAt(origin, pos)
	c.CFrame = alpha >= 1 and goal or c.CFrame:Lerp(goal, alpha)
end

function AimP:Init()
	feature("TeamDebug", function(_)
		dumpTeams()
	end)

	feature("PAimbot", function(m)
		local stepName = "DbgPAimbot_" .. INSTANCE_TOKEN
		RunService:BindToRenderStep(stepName, Enum.RenderPriority.Camera.Value + 1, function()
			local c = getCamera()
			local _, hrp = me()
			if not c or not hrp then return end
			local _, part = AimP:Target(c, hrp, "cur", true)
			if part then aimAt(c, part.Position, State.Cfg.AimSmooth) end
		end)
		m:Add(function()
			pcall(function() RunService:UnbindFromRenderStep(stepName) end)
			AimP.cur = nil
		end)
	end)

	feature("PAimlock", function(m)
		local stepName = "DbgPAimlock_" .. INSTANCE_TOKEN
		RunService:BindToRenderStep(stepName, Enum.RenderPriority.Camera.Value + 1, function()
			local c = getCamera()
			local _, hrp = me()
			if not c or not hrp then return end
			local _, part = AimP:Target(c, hrp, "lock", false)
			if part then aimAt(c, part.Position, 1) end
		end)
		m:Add(function()
			pcall(function() RunService:UnbindFromRenderStep(stepName) end)
			AimP.lock = nil
		end)
	end)

	feature("PSilent", function(m)
		_G.DbgSilentAim = function()
			if not isInstanceActive() then return nil end
			local c = getCamera()
			local _, hrp = me()
			if not c or not hrp then return nil end
			local pl, part = AimP:Target(c, hrp, "sil", true)
			if part then return part.Position, pl end
			return nil
		end
		m:Add(function()
			if _G.DbgSilentAim then _G.DbgSilentAim = nil end
			AimP.sil = nil
		end)
	end)

	feature("PFov", function(m)
		local g = m:Add(new("ScreenGui", { Name = "DbgAimFov", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 60 }, getUiParent()))
		local circle = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, BorderSizePixel = 0 }, g)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, circle)
		new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1.5, Transparency = 0.2 }, circle)
		m:Add(RunService.RenderStepped:Connect(function()
			local r = State.Cfg.AimFov
			circle.Size = UDim2.fromOffset(r * 2, r * 2)
		end))
	end)
end

-- ===================== MODULE: MovementAndWorld =====================
local Move = { keyUp = false, keyDown = false, btnUp = false, btnDown = false }

function Move:Vert()
	local v = 0
	if self.keyUp or self.btnUp then v += 1 end
	if self.keyDown or self.btnDown then v -= 1 end
	return v
end

local NoClip = { reasons = {}, snap = {}, conn = nil }

function NoClip:Set(reason, on)
	self.reasons[reason] = on or nil
	if next(self.reasons) then
		if not self.conn then
			self.conn = RunService.Stepped:Connect(function()
				local c = LP.Character
				if not c then return end
				for _, p in ipairs(c:GetDescendants()) do
					if p:IsA("BasePart") then
						if self.snap[p] == nil then self.snap[p] = p.CanCollide end
						if p.CanCollide then p.CanCollide = false end
					end
				end
			end)
		end
	elseif self.conn then
		self.conn:Disconnect()
		self.conn = nil
		for p, v in pairs(self.snap) do
			if p and p.Parent then
				pcall(function() p.CanCollide = v end)
			end
		end
		table.clear(self.snap)
	end
end

local function groundY(hrp)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local fl = { LP.Character }
	for _, x in ipairs(RayIgnore) do
		if x and x.Parent then fl[#fl + 1] = x end
	end
	rp.FilterDescendantsInstances = fl
	local r = Workspace:Raycast(hrp.Position, Vector3.new(0, -1000, 0), rp)
	return r and r.Position.Y
end

local function flight(flag, mode)
	feature(flag, function(m)
		local _, hrp, hum = me()
		if not hrp or not hum then error("Chưa có nhân vật") end

		local bv = new("BodyVelocity", { MaxForce = Vector3.one * 1e9, Velocity = Vector3.zero }, hrp)
		local bg = new("BodyGyro", { MaxTorque = Vector3.one * 1e9, P = 20000, D = 1000, CFrame = hrp.CFrame }, hrp)
		m:Add(bv)
		m:Add(bg)

		State:Save("fly_ps", hum.PlatformStand)
		hum.PlatformStand = true
		m:Add(function()
			local _, _, h = me()
			local v = State:Take("fly_ps")
			if h and h.Parent and v ~= nil then
				pcall(function() h.PlatformStand = v end)
			end
		end)

		local holdY = hrp.Position.Y
		if mode == "down" then
			NoClip:Set("FlyDown", true)
			m:Add(function() NoClip:Set("FlyDown", false) end)
			holdY = (groundY(hrp) or holdY) - State.Cfg.DownDepth
		end
		local tilt = (mode == "dron" and -math.pi / 2) or (mode == "down" and math.pi / 2) or 0

		m:Add(RunService.Heartbeat:Connect(function(dt)
			local _, r, h = me()
			local c = getCamera()
			if not r or not h or not c or h.Health <= 0 then return end
			local look = c.CFrame.LookVector
			bg.CFrame = CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0) * CFrame.Angles(tilt, 0, 0)

			local sp = State.Cfg.FlySpeed
			local inp = Move:Vert()
			local dir = h.MoveDirection
			local vy = 0
			if mode == "air" then
				vy = inp * sp
			elseif mode == "dron" then
				if inp ~= 0 then State:SetCfg("DroneHeight", State.Cfg.DroneHeight + inp * 6 * dt) end
				local g = groundY(r)
				local ty
				if g then
					ty = g + State.Cfg.DroneHeight
					holdY = ty
				else
					holdY += inp * 6 * dt
					ty = holdY
				end
				vy = clamp((ty - r.Position.Y) * 5, -sp, sp)
			else
				holdY += inp * math.min(sp, 40) * dt
				vy = clamp((holdY - r.Position.Y) * 5, -sp, sp)
			end
			bv.Velocity = Vector3.new(dir.X * sp, vy, dir.Z * sp)
		end))
	end)
end

local NV_PROPS = { "Brightness", "ClockTime", "FogStart", "FogEnd", "Ambient", "OutdoorAmbient", "GlobalShadows", "ExposureCompensation" }

local World = {}

function World:Init(root)
	root:Add(UIS.InputBegan:Connect(function(i, gp)
		if gp then return end
		if i.KeyCode == Enum.KeyCode.E then Move.keyUp = true end
		if i.KeyCode == Enum.KeyCode.Q then Move.keyDown = true end
	end))
	root:Add(UIS.InputEnded:Connect(function(i)
		if i.KeyCode == Enum.KeyCode.E then Move.keyUp = false end
		if i.KeyCode == Enum.KeyCode.Q then Move.keyDown = false end
	end))

	flight("FlyAir", "air")
	flight("FlyDron", "dron")
	flight("FlyDown", "down")

	feature("NoClip", function(m)
		NoClip:Set("User", true)
		m:Add(function() NoClip:Set("User", false) end)
	end)

	feature("Speed", function(m)
		local _, _, hum = me()
		if hum then State:Save("WalkSpeed", hum.WalkSpeed) end
		m:Add(RunService.Heartbeat:Connect(function()
			local _, _, h = me()
			if h and h.WalkSpeed ~= State.Cfg.WalkSpeed then h.WalkSpeed = State.Cfg.WalkSpeed end
		end))
		m:Add(function()
			local _, _, h = me()
			local v = State:Take("WalkSpeed")
			if h and h.Parent and v ~= nil then
				pcall(function() h.WalkSpeed = v end)
			end
		end)
	end)

	feature("JumpingAir", function(m)
		local last = 0
		m:Add(UIS.JumpRequest:Connect(function()
			local _, r, h = me()
			if not h or not r or h.Health <= 0 then return end
			if (os.clock() - last) < 0.12 then return end
			last = os.clock()
			local st = h:GetState()
			if st == Enum.HumanoidStateType.Freefall or st == Enum.HumanoidStateType.Jumping then
				local power = h.UseJumpPower and h.JumpPower or math.sqrt(2 * Workspace.Gravity * h.JumpHeight)
				h:ChangeState(Enum.HumanoidStateType.Jumping)
				local v = r.AssemblyLinearVelocity
				r.AssemblyLinearVelocity = Vector3.new(v.X, math.max(power, 30), v.Z)
			end
		end))
	end)

	feature("NightVision", function(m)
		local orig, atm = {}, {}
		for _, k in ipairs(NV_PROPS) do orig[k] = Lighting[k] end
		local function apply()
			Lighting.Brightness = 2
			Lighting.ClockTime = 14
			Lighting.FogStart = 1e5
			Lighting.FogEnd = 1e6
			Lighting.Ambient = Color3.fromRGB(200, 200, 200)
			Lighting.OutdoorAmbient = Color3.fromRGB(200, 200, 200)
			Lighting.GlobalShadows = false
			Lighting.ExposureCompensation = 0.5
			for _, a in ipairs(Lighting:GetChildren()) do
				if a:IsA("Atmosphere") then
					if not atm[a] then atm[a] = { a.Density, a.Haze } end
					a.Density, a.Haze = 0, 0
				end
			end
		end
		apply()
		local acc = 0
		m:Add(RunService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc >= 0.5 then
				acc = 0
				apply()
			end
		end))
		m:Add(function()
			for k, v in pairs(orig) do
				pcall(function() Lighting[k] = v end)
			end
			for a, v in pairs(atm) do
				if a and a.Parent then
					pcall(function() a.Density, a.Haze = v[1], v[2] end)
				end
			end
		end)
	end)

	feature("FixLag", function(m)
		local log, alive = {}, true
		local function trim(o)
			if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("Smoke")
				or o:IsA("Fire") or o:IsA("Sparkles") or o:IsA("PostEffect") then
				if o.Enabled then
					log[#log + 1] = { o, "Enabled", true }
					o.Enabled = false
				end
			elseif o:IsA("BasePart") and o.CastShadow then
				log[#log + 1] = { o, "CastShadow", true }
				o.CastShadow = false
			end
		end
		local q
		pcall(function()
			q = settings().Rendering.QualityLevel
			settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
		end)
		task.spawn(function()
			local n = 0
			for _, r in ipairs({ Workspace, Lighting }) do
				for _, o in ipairs(r:GetDescendants()) do
					if not alive or not root:IsAlive() then return end
					trim(o)
					n += 1
					if n % 500 == 0 then task.wait() end
				end
			end
		end)
		m:Add(Workspace.DescendantAdded:Connect(trim))
		m:Add(Lighting.DescendantAdded:Connect(trim))
		m:Add(function()
			alive = false
			for _, r in ipairs(log) do
				if r[1] and r[1].Parent then
					pcall(function() r[1][r[2]] = r[3] end)
				end
			end
			if q then
				pcall(function() settings().Rendering.QualityLevel = q end)
			end
		end)
	end)

	local CHAR_FLAGS = { "Speed", "FlyAir", "FlyDron", "FlyDown", "NoClip", "TeleDron", "TeleKill", "JumpingAir", "PlayerBarrier" }
	root:Add(LP.CharacterAdded:Connect(function(char)
		NoClip.snap = {}
		State.Snap.fly_ps, State.Snap.ps_hover = nil, nil
		char:WaitForChild("HumanoidRootPart", 10)
		char:WaitForChild("Humanoid", 10)
		task.wait(0.3)
		if not root:IsAlive() then return end
		for _, f in ipairs(CHAR_FLAGS) do
			if State:Get(f) then
				State:Set(f, false)
				State:Set(f, true)
			end
		end
	end))
end

-- ===================== MODULE: UIController =====================
local UI = {}
local C = {
	bg = Color3.fromRGB(28, 28, 34), bar = Color3.fromRGB(40, 40, 50), row = Color3.fromRGB(38, 38, 46),
	on = Color3.fromRGB(46, 160, 80), off = Color3.fromRGB(150, 50, 50), tab = Color3.fromRGB(55, 55, 70),
	tabOn = Color3.fromRGB(80, 110, 220), text = Color3.fromRGB(235, 235, 240),
	action = Color3.fromRGB(52, 74, 125), actionActive = Color3.fromRGB(46, 160, 80),
	inputBg = Color3.fromRGB(46, 48, 60), muted = Color3.fromRGB(165, 170, 185),
	sliderTrack = Color3.fromRGB(58, 60, 76), sliderFill = Color3.fromRGB(80, 140, 235),
}

local function fmt(v)
	return string.format("%g", math.floor(v * 100 + 0.5) / 100)
end

local PAGES = {
	{ "Auto Farm", {} },
	{ "Pro", {} },
	{ "Main", {
		{ "t", "Kích hoạt Nút nổi", "FloatBtns" },
		{ "t", "Tele Dron", "TeleDron" },
		{ "s", "Tele Dron - Khoảng cách an toàn", "SafeHeight" },
		{ "t", "Tele Kill", "TeleKill" },
		{ "s", "Tele Kill - Khoảng cách sau lưng", "KillOffset" },
		{ "t", "Aimbot", "Aimbot" },
		{ "s", "Phạm vi quét (Scan Range)", "ScanRange" },
	} },
	{ "Model", {
		{ "t", "Hitbox All Mod", "HitboxAllMod" },
		{ "s", "Hitbox - Phạm vi", "HitboxSize" },
		{ "t", "All Mod Im", "AllModIm" },
		{ "t", "Model Độn Thổ", "ModelDonTho" },
		{ "s", "Độ sâu độn thổ", "BurrowDepth" },
		{ "t", "Model head down", "ModelHeadDown" },
		{ "s", "Độ chôn đầu-vai", "HeadBury" },
		{ "t", "Mod Back", "ModBack" },
		{ "t", "Mod Yếu", "ModYeu" },
		{ "s", "Mod Yếu - Độ chôn (0.2-0.9)", "WeakBury" },
		{ "s", "Mod Yếu - Tầm đánh", "WeakReach" },
		{ "t", "Model No Dame", "ModelNoDame" },
		{ "s", "No Dame - Khoảng đệm kính", "CagePad" },
		{ "t", "Model Bay Màu", "ModelBayMau" },
		{ "s", "Bay Màu - Tốc độ rơi", "FallSpeed" },
		{ "t", "Long Legs", "LongLegs" },
		{ "s", "Long Legs - Độ dài chân", "LegLength" },
		{ "t", "Long Head", "LongHead" },
		{ "s", "Long Head - Độ dài cổ", "NeckLength" },
		{ "s", "Phạm vi mod (Im/Độn Thổ/Head...)", "ModRange" },
	} },
	{ "Aim Player", {
		{ "t", "Aimbot (ngắm mượt)", "PAimbot" },
		{ "t", "Aimlock (khoá cứng)", "PAimlock" },
		{ "t", "Aim Silence", "PSilent" },
		{ "t", "Aim FOV", "PFov" },
		{ "s", "Aim FOV - Bán kính (px)", "AimFov" },
		{ "t", "Chỉ ghim player khác đội", "PTeam" },
		{ "s", "Aim - Tầm xa (studs)", "AimRange" },
		{ "s", "Aim - Độ mượt (0-1)", "AimSmooth" },
	} },
	{ "Esp Model", {
		{ "t", "Esp Line", "EspLine" },
		{ "t", "Esp Box", "EspBox" },
		{ "t", "Esp Name", "EspName" },
		{ "t", "Esp Distance", "EspDistance" },
		{ "t", "Esp Hologram", "EspHologram" },
		{ "s", "Phạm vi quét (Scan Range)", "ScanRange" },
	} },
	{ "Player", {
		{ "t", "Esp Line Player", "EspLinePlayer" },
		{ "t", "Esp Box Player", "EspBoxPlayer" },
		{ "t", "Esp Name Player", "EspNamePlayer" },
		{ "t", "Esp Distance Player", "EspDistPlayer" },
		{ "t", "Hologram Player", "HologramPlayer" },
		{ "s", "Phạm vi quét (Scan Range)", "ScanRange" },
	} },
	{ "Khác", {
		{ "t", "Player Barrier", "PlayerBarrier" },
		{ "s", "Barrier - Kích thước", "BarrierSize" },
		{ "t", "Fly Down", "FlyDown" },
		{ "s", "Fly Down - Độ sâu", "DownDepth" },
		{ "t", "Fly Dron", "FlyDron" },
		{ "s", "Fly Dron - Độ cao", "DroneHeight" },
		{ "t", "No Clip", "NoClip" },
		{ "t", "Fly Air", "FlyAir" },
		{ "s", "Fly Speed", "FlySpeed" },
		{ "t", "Speed", "Speed" },
		{ "s", "Speed - WalkSpeed", "WalkSpeed" },
		{ "t", "Jumping Air", "JumpingAir" },
		{ "t", "Night Vision", "NightVision" },
		{ "t", "Fix Lag", "FixLag" },
	} },
	{ "Kéo Đồ", {} },
	{ "Tele", {} },
}

local ALL_TOGGLES = {}
do
	local seenFlags = {}
	for _, def in ipairs(PAGES) do
		for _, r in ipairs(def[2]) do
			if r[1] == "t" and r[3] ~= "FloatBtns" and not seenFlags[r[3]] then
				seenFlags[r[3]] = true
				ALL_TOGGLES[#ALL_TOGGLES + 1] = { r[2], r[3] }
			end
		end
	end
end

do
	local rows = {}
	for _, t in ipairs(ALL_TOGGLES) do
		rows[#rows + 1] = { "t", t[1], "FB_" .. t[2] }
	end
	table.insert(PAGES, { "Btn sw", rows })
end

local function populateAutoFarmPage(root, page)
	local infoRow = new("Frame", { Size = UDim2.new(1, -8, 0, 28), BackgroundColor3 = C.row, BorderSizePixel = 0 }, page)
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, infoRow)
	local infoLabel = new("TextLabel", {
		Text = "Auto Farm: Gỗ, Nhiên Liệu, Trồng Cây, Nghiền, Ăn, Nấu, Auto Days",
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = C.text,
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(8, 0),
		Size = UDim2.new(1, -16, 1, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, infoRow)

	local function addFarmAction(labelText, fn)
		local btn = new("TextButton", {
			Text = labelText,
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextColor3 = C.text,
			BackgroundColor3 = C.action,
			Size = UDim2.new(1, -8, 0, 30),
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, page)
		new("UICorner", { CornerRadius = UDim.new(0, 6) }, btn)
		root:Add(btn.MouseButton1Click:Connect(function()
			btn.BackgroundColor3 = C.actionActive
			task.spawn(function()
				local ok, res = pcall(fn)
				if type(res) == "string" then
					infoLabel.Text = res
				else
					infoLabel.Text = ok and ("Đã chạy: " .. labelText) or ("Lỗi chạy: " .. labelText)
				end
				task.wait(0.2)
				if btn and btn.Parent then btn.BackgroundColor3 = C.action end
			end))
		end))
	end

	local function addFarmToggle(labelText, flagKey)
		local row = new("Frame", { Size = UDim2.new(1, -8, 0, 30), BackgroundColor3 = C.row, BorderSizePixel = 0 }, page)
		new("UICorner", { CornerRadius = UDim.new(0, 6) }, row)
		new("TextLabel", {
			Text = labelText,
			Font = Enum.Font.Gotham,
			TextSize = 12,
			TextColor3 = C.text,
			BackgroundTransparency = 1,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(8, 0),
			Size = UDim2.new(1, -76, 1, 0),
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, row)
		local b = new("TextButton", {
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextColor3 = C.text,
			Size = UDim2.fromOffset(56, 22),
			Position = UDim2.new(1, -62, 0, 4),
		}, row)
		new("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
		local function refresh()
			local on = ProEngine:Get(flagKey)
			b.Text = on and "ON" or "OFF"
			b.BackgroundColor3 = on and C.on or C.off
		end
		refresh()
		ProEngine:Bind("*", function(k)
			if k == flagKey then refresh() end
		end)
		root:Add(b.MouseButton1Click:Connect(function()
			ProEngine:Set(flagKey, not ProEngine:Get(flagKey))
			infoLabel.Text = labelText .. ": " .. (ProEngine:Get(flagKey) and "ON" or "OFF")
		end))
	end

	addFarmAction("Chạy Auto Farm Gỗ (Cầm rìu)", function()
		return ProEngine:RunAutoFarmTrees()
	end)
	addFarmToggle("Tự Động Đổ Nhiên Liệu Lửa Trại", "AutoFuel")
	addFarmToggle("Tự Động Trồng Cây Non (Sapling)", "AutoPlant")
	addFarmToggle("Tự Động Nghiền Phế Liệu", "AutoCompress")
	addFarmToggle("Tự Động Ăn Uống", "AutoConsume")
	addFarmToggle("Tự Động Nấu Thức Ăn", "AutoCook")
	addFarmAction("Nấu Tất Cả Thịt Ngay (Cook Meat)", function()
		local n = ProEngine:CookAllMeatNow()
		return "Đã chuyển thịt tới lửa: " .. tostring(n)
	end)
	addFarmToggle("Auto Days (Treo Ngày Tự Động)", "AutoDays")
end

local function populateProPage(root, page)
	local infoRow = new("Frame", { Size = UDim2.new(1, -8, 0, 28), BackgroundColor3 = C.row, BorderSizePixel = 0 }, page)
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, infoRow)
	local infoLabel = new("TextLabel", {
		Text = "Pro: God Mode, Auto Farm, Nấu/Ăn, Auto Days, Kill Aura",
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = C.text,
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(8, 0),
		Size = UDim2.new(1, -16, 1, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, infoRow)

	local function addProToggle(labelText, flagKey)
		local row = new("Frame", { Size = UDim2.new(1, -8, 0, 30), BackgroundColor3 = C.row, BorderSizePixel = 0 }, page)
		new("UICorner", { CornerRadius = UDim.new(0, 6) }, row)
		new("TextLabel", {
			Text = labelText,
			Font = Enum.Font.Gotham,
			TextSize = 12,
			TextColor3 = C.text,
			BackgroundTransparency = 1,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(8, 0),
			Size = UDim2.new(1, -76, 1, 0),
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, row)
		local b = new("TextButton", {
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextColor3 = C.text,
			Size = UDim2.fromOffset(56, 22),
			Position = UDim2.new(1, -62, 0, 4),
		}, row)
		new("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
		local function refresh()
			local on = ProEngine:Get(flagKey)
			b.Text = on and "ON" or "OFF"
			b.BackgroundColor3 = on and C.on or C.off
		end
		refresh()
		ProEngine:Bind("*", function(k)
			if k == flagKey then refresh() end
		end)
		root:Add(b.MouseButton1Click:Connect(function()
			ProEngine:Set(flagKey, not ProEngine:Get(flagKey))
			infoLabel.Text = labelText .. ": " .. (ProEngine:Get(flagKey) and "ON" or "OFF")
		end))
	end

	addProToggle("NPC God Mode (Chặn đòn NPC)", "NpcGod")
	addProToggle("Pro Kill Aura (Bán kính 100)", "ProKillAura")
end

local function populateTeleportPage(root, page)
	local infoRow = new("Frame", { Size = UDim2.new(1, -8, 0, 28), BackgroundColor3 = C.row, BorderSizePixel = 0 }, page)
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, infoRow)
	local infoLabel = new("TextLabel", {
		Text = "Chọn địa điểm để dịch chuyển tức thì",
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = C.text,
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(8, 0),
		Size = UDim2.new(1, -16, 1, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, infoRow)

	for _, act in ipairs(TELE_ACTIONS) do
		local labelText, fn = act[1], act[2]
		local btn = new("TextButton", {
			Text = labelText,
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextColor3 = C.text,
			BackgroundColor3 = C.row,
			Size = UDim2.new(1, -8, 0, 30),
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, page)
		new("UICorner", { CornerRadius = UDim.new(0, 6) }, btn)
		root:Add(btn.MouseButton1Click:Connect(function()
			local ok = false
			pcall(function() ok = fn() end)
			btn.BackgroundColor3 = ok and C.actionActive or C.off
			infoLabel.Text = ok and ("Đã dịch chuyển: " .. labelText) or ("Không tìm thấy mục tiêu: " .. labelText)
			task.spawn(function()
				task.wait(0.2)
				if btn and btn.Parent then btn.BackgroundColor3 = C.row end
			end)
		end))
	end
end

local function populateBringsItemsPage(root, page)
	local statusRow = new("Frame", { Size = UDim2.new(1, -8, 0, 30), BackgroundColor3 = C.row, BorderSizePixel = 0 }, page)
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, statusRow)
	local statusLabel = new("TextLabel", {
		Text = "Vật phẩm trên map: Không (x0)",
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = C.text,
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(8, 0),
		Size = UDim2.new(1, -16, 1, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, statusRow)

	local function refreshCustomItemCount()
		local statusText, count = BringsItems:CountItemInMap(BringsItems.CustomItemName)
		local viStatus = (statusText == "Yes") and "Có" or "Không"
		statusLabel.Text = string.format("Vật phẩm trên map: %s (x%d)", viStatus, count)
	end

	local inputRow = new("Frame", { Size = UDim2.new(1, -8, 0, 32), BackgroundColor3 = C.row, BorderSizePixel = 0 }, page)
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, inputRow)
	local nameBox = new("TextBox", {
		Text = "",
		PlaceholderText = "Nhập đúng 1 tên vật phẩm để kéo về người",
		PlaceholderColor3 = C.muted,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = C.text,
		BackgroundColor3 = C.inputBg,
		ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(6, 4),
		Size = UDim2.new(1, -12, 1, -8),
	}, inputRow)
	new("UICorner", { CornerRadius = UDim.new(0, 5) }, nameBox)

	root:Add(nameBox:GetPropertyChangedSignal("Text"):Connect(function()
		BringsItems.CustomItemName = nameBox.Text
		refreshCustomItemCount()
	end))
	root:Add(nameBox.FocusLost:Connect(function()
		BringsItems.CustomItemName = nameBox.Text
		refreshCustomItemCount()
	end))

	local customBtn = new("TextButton", {
		Text = "Kéo tất cả vật phẩm theo tên đã chọn",
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = C.text,
		BackgroundColor3 = C.action,
		Size = UDim2.new(1, -8, 0, 30),
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, page)
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, customBtn)
	root:Add(customBtn.MouseButton1Click:Connect(function()
		customBtn.BackgroundColor3 = C.actionActive
		task.spawn(function()
			BringsItems:BringFromFolder(Workspace:FindFirstChild("Items"), function(o)
				return o.Name == BringsItems.CustomItemName
			end)
			refreshCustomItemCount()
			task.wait(0.15)
			if customBtn and customBtn.Parent then customBtn.BackgroundColor3 = C.action end
		end)
	end))

	for _, act in ipairs(BRING_ACTIONS) do
		local labelText, folderGetter, predicate, delayEach = act[1], act[2], act[3], act[4]
		local btn = new("TextButton", {
			Text = labelText,
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextColor3 = C.text,
			BackgroundColor3 = C.row,
			Size = UDim2.new(1, -8, 0, 30),
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, page)
		new("UICorner", { CornerRadius = UDim.new(0, 6) }, btn)
		root:Add(btn.MouseButton1Click:Connect(function()
			btn.BackgroundColor3 = C.actionActive
			task.spawn(function()
				BringsItems:BringFromFolder(folderGetter(), predicate, delayEach)
				task.wait(0.15)
				if btn and btn.Parent then btn.BackgroundColor3 = C.row end
			end)
		end))
	end
end

local function createSliderRow(root, page, label, key)
	local bounds = State.Range[key] or { 2, 60, 1 }
	local minVal, maxVal, step = bounds[1], bounds[2], bounds[3] or 1

	local row = new("Frame", { Size = UDim2.new(1, -8, 0, 44), BackgroundColor3 = C.row, BorderSizePixel = 0 }, page)
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, row)

	local title = new("TextLabel", {
		Text = label,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = C.text,
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(8, 2),
		Size = UDim2.new(1, -66, 0, 18),
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, row)

	local valLabel = new("TextLabel", {
		Text = fmt(State.Cfg[key] or minVal),
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = C.text,
		BackgroundColor3 = C.tab,
		Position = UDim2.new(1, -56, 0, 3),
		Size = UDim2.fromOffset(48, 17),
	}, row)
	new("UICorner", { CornerRadius = UDim.new(0, 4) }, valLabel)

	local track = new("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = C.sliderTrack,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 8, 0, 25),
		Size = UDim2.new(1, -16, 0, 12),
	}, row)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, track)

	local fill = new("Frame", {
		BackgroundColor3 = C.sliderFill,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 0, 1, 0),
	}, track)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)

	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = C.text,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(16, 16),
	}, track)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)

	local function syncVisual()
		local cur = State.Cfg[key] or minVal
		local alpha = clamp((cur - minVal) / math.max(maxVal - minVal, 1e-6), 0, 1)
		fill.Size = UDim2.new(alpha, 0, 1, 0)
		knob.Position = UDim2.new(alpha, 0, 0.5, 0)
		valLabel.Text = fmt(cur)
	end

	local function setFromX(absX)
		local width = math.max(track.AbsoluteSize.X, 1)
		local alpha = clamp((absX - track.AbsolutePosition.X) / width, 0, 1)
		local raw = minVal + alpha * (maxVal - minVal)
		local stepped = minVal + math.floor((raw - minVal) / step + 0.5) * step
		stepped = clamp(math.floor(stepped * 1000 + 0.5) / 1000, minVal, maxVal)
		State:SetCfg(key, stepped)
		syncVisual()
	end

	local sliding = false
	root:Add(track.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			sliding = true
			setFromX(inp.Position.X)
			inp.Changed:Connect(function()
				if inp.UserInputState == Enum.UserInputState.End then
					sliding = false
				end
			end)
		end
	end))

	root:Add(UIS.InputChanged:Connect(function(inp)
		if sliding and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
			setFromX(inp.Position.X)
		end
	end))

	State:Bind("cfg", function(k)
		if k == key then
			syncVisual()
		end
	end)

	syncVisual()
	return title
end

local function createToggleRow(root, page, label, key)
	local row = new("Frame", { Size = UDim2.new(1, -8, 0, 30), BackgroundColor3 = C.row, BorderSizePixel = 0 }, page)
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, row)
	new("TextLabel", {
		Text = label,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = C.text,
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(8, 0),
		Size = UDim2.new(1, -76, 1, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, row)

	local b = new("TextButton", {
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = C.text,
		Size = UDim2.fromOffset(56, 22),
		Position = UDim2.new(1, -62, 0, 4),
	}, row)
	new("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
	local function refresh()
		local on = State:Get(key)
		b.Text = on and "ON" or "OFF"
		b.BackgroundColor3 = on and C.on or C.off
	end
	refresh()
	State:Bind("*", function(f)
		if f == key then refresh() end
	end)
	root:Add(b.MouseButton1Click:Connect(function()
		State:Set(key, not State:Get(key))
	end))
end

function UI:Build(root, onClose)
	local vs = getViewport()
	local panelW = math.clamp(vs.X - 24, 280, 440)
	local panelH = math.clamp(vs.Y - 68, 220, 420)
	local startX = math.clamp(16, 4, math.max(4, vs.X - panelW - 4))
	local startY = math.clamp(56, 4, math.max(4, vs.Y - panelH - 4))

	local gui = root:Add(new("ScreenGui", {
		Name = "DbgPanel",
		ResetOnSpawn = false,
		DisplayOrder = 999,
		IgnoreGuiInset = true,
		Enabled = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, getUiParent()))
	local main = new("Frame", {
		Size = UDim2.fromOffset(panelW, panelH),
		Position = UDim2.fromOffset(startX, startY),
		BackgroundColor3 = C.bg,
		BorderSizePixel = 0,
		Active = true,
		Visible = true,
	}, gui)
	new("UICorner", { CornerRadius = UDim.new(0, 8) }, main)

	local bar = new("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = C.bar, BorderSizePixel = 0 }, main)
	new("UICorner", { CornerRadius = UDim.new(0, 8) }, bar)
	new("TextLabel", { Text = "DEBUG PANEL", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = C.text, BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -80, 1, 0), TextXAlignment = Enum.TextXAlignment.Left }, bar)

	local function barBtn(txt, x)
		return new("TextButton", { Text = txt, Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = C.text, BackgroundColor3 = C.tab, Size = UDim2.fromOffset(26, 22), Position = UDim2.new(1, x, 0, 5), AutoButtonColor = true }, bar)
	end
	local btnCollapse, btnClose = barBtn("–", -62), barBtn("×", -32)
	new("UICorner", { CornerRadius = UDim.new(0, 5) }, btnCollapse)
	new("UICorner", { CornerRadius = UDim.new(0, 5) }, btnClose)

	local body = new("Frame", { Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 1, -32), BackgroundTransparency = 1 }, main)
	local TAB_W = 102
	local tabBar = new("ScrollingFrame", {
		Size = UDim2.new(0, TAB_W, 1, -8), Position = UDim2.fromOffset(4, 4), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, body)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 3) }, tabBar)

	local dragging, dragStart, startPos = false, nil, nil
	root:Add(bar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, dragStart, startPos = true, i.Position, main.Position
			i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end))
	root:Add(UIS.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - dragStart
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end))

	local collapsed = false
	root:Add(btnCollapse.MouseButton1Click:Connect(function()
		collapsed = not collapsed
		body.Visible = not collapsed
		main.Size = collapsed and UDim2.fromOffset(panelW, 32) or UDim2.fromOffset(panelW, panelH)
		btnCollapse.Text = collapsed and "+" or "–"
	end))
	root:Add(btnClose.MouseButton1Click:Connect(function()
		if type(onClose) == "function" then
			onClose()
		end
	end))

	local pages, tabs = {}, {}
	local function showTab(name)
		for n, p in pairs(pages) do
			p.Visible = (n == name)
			if tabs[n] then
				tabs[n].BackgroundColor3 = (n == name) and C.tabOn or C.tab
			end
		end
	end

	for _, def in ipairs(PAGES) do
		local name, rows = def[1], def[2]
		local tb = new("TextButton", { Text = name, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = C.text, BackgroundColor3 = C.tab, Size = UDim2.new(1, 0, 0, 26), TextWrapped = true }, tabBar)
		new("UICorner", { CornerRadius = UDim.new(0, 6) }, tb)
		tabs[name] = tb

		local page = new("ScrollingFrame", {
			Position = UDim2.fromOffset(TAB_W + 10, 4), Size = UDim2.new(1, -(TAB_W + 16), 1, -8), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 4, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
		}, body)
		new("UIListLayout", { Padding = UDim.new(0, 4) }, page)
		pages[name] = page
		root:Add(tb.MouseButton1Click:Connect(function() showTab(name) end))

		if name == "Kéo Đồ" then
			populateBringsItemsPage(root, page)
		elseif name == "Tele" then
			populateTeleportPage(root, page)
		elseif name == "Auto Farm" then
			populateAutoFarmPage(root, page)
		elseif name == "Pro" then
			populateProPage(root, page)
		elseif name == "Esp Model" or name == "Player" then
			local colorRow = new("Frame", { Size = UDim2.new(1, -8, 0, 30), BackgroundColor3 = C.row, BorderSizePixel = 0 }, page)
			new("UICorner", { CornerRadius = UDim.new(0, 6) }, colorRow)
			new("TextLabel", {
				Text = "Chỉnh màu all Esp",
				Font = Enum.Font.GothamBold,
				TextSize = 12,
				TextColor3 = C.text,
				BackgroundTransparency = 1,
				TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(8, 0),
				Size = UDim2.new(1, -116, 1, 0),
				TextTruncate = Enum.TextTruncate.AtEnd,
			}, colorRow)

			local swatch = new("TextButton", {
				Text = Esp:GetColorName(),
				Font = Enum.Font.GothamBold,
				TextSize = 11,
				TextColor3 = C.text,
				BackgroundColor3 = C.action,
				Size = UDim2.fromOffset(96, 22),
				Position = UDim2.new(1, -102, 0, 4),
				TextTruncate = Enum.TextTruncate.AtEnd,
			}, colorRow)
			new("UICorner", { CornerRadius = UDim.new(0, 5) }, swatch)

			local function syncColorSwatch()
				local cname = Esp:GetColorName()
				local acol = Esp:GetActiveColor(Color3.fromRGB(80, 140, 235))
				swatch.Text = cname
				swatch.BackgroundColor3 = acol
				local lum = (acol.R * 0.299 + acol.G * 0.587 + acol.B * 0.114)
				swatch.TextColor3 = lum > 0.62 and Color3.fromRGB(20, 20, 25) or Color3.fromRGB(245, 245, 250)
			end
			syncColorSwatch()

			root:Add(swatch.MouseButton1Click:Connect(function()
				Esp:CycleColor()
				for _, fn in ipairs(root._espColorSyncs or {}) do
					pcall(fn)
				end
			end))
			root._espColorSyncs = root._espColorSyncs or {}
			table.insert(root._espColorSyncs, syncColorSwatch)

			for _, r in ipairs(rows) do
				local kind, label, key = r[1], r[2], r[3]
				if kind == "s" then
					createSliderRow(root, page, label, key)
				elseif kind == "t" then
					createToggleRow(root, page, label, key)
				end
			end
		else
			for _, r in ipairs(rows) do
				local kind, label, key = r[1], r[2], r[3]
				if kind == "s" then
					createSliderRow(root, page, label, key)
				elseif kind == "t" then
					createToggleRow(root, page, label, key)
				end
			end
		end
	end
	showTab("Main")

	local fly = new("Frame", { Size = UDim2.fromOffset(60, 124), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -20, 0.5, 0), BackgroundTransparency = 1, Visible = false }, gui)
	local function flyBtn(txt, y, flagName)
		local b = new("TextButton", { Text = txt, Font = Enum.Font.GothamBold, TextSize = 24, TextColor3 = C.text, BackgroundColor3 = C.bar, BackgroundTransparency = 0.2, Size = UDim2.fromOffset(60, 58), Position = UDim2.fromOffset(0, y) }, fly)
		new("UICorner", { CornerRadius = UDim.new(0, 10) }, b)
		root:Add(b.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then Move[flagName] = true end
		end))
		root:Add(b.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then Move[flagName] = false end
		end))
	end
	flyBtn("▲", 0, "btnUp")
	flyBtn("▼", 66, "btnDown")
	State:Bind("*", function()
		fly.Visible = State:Get("FlyAir") or State:Get("FlyDron") or State:Get("FlyDown")
		if not fly.Visible then Move.btnUp, Move.btnDown = false, false end
	end)
end

local FloatPos = {}
local floatOrder = 0
local DEFAULT_FLOAT = { AllModIm = true, FlyAir = true, FlyDown = true, NoClip = true }

function UI:Floating(root)
	floatOrder = 0
	local gui = root:Add(new("ScreenGui", { Name = "DbgFloat", ResetOnSpawn = false, DisplayOrder = 1000, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = State:Get("FloatBtns") }, getUiParent()))
	State:Bind("FloatBtns", function(on)
		if gui and gui.Parent then
			gui.Enabled = on
		end
	end)
	local W, H = 76, 46

	local function makeFloatButton(label, flag)
		local fbFlag = "FB_" .. flag
		feature(fbFlag, function(m)
			local pos = FloatPos[flag]
			if not pos then
				local vs = getViewport()
				local col, row = math.floor(floatOrder / 3), floatOrder % 3
				pos = UDim2.fromOffset(math.max(0, vs.X - W - 16 - col * (W + 8)), 70 + row * (H + 8))
				floatOrder += 1
			end
			local b = m:Add(new("TextButton", {
				Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = C.text, AutoButtonColor = false,
				BackgroundTransparency = 0.12, Size = UDim2.fromOffset(W, H), Position = pos, Active = true,
			}, gui))
			new("UICorner", { CornerRadius = UDim.new(0, 10) }, b)
			new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1, Transparency = 0.6 }, b)

			local last = nil
			local function refresh()
				local on = State:Get(flag)
				if on == last then return end
				last = on
				b.Text = label .. "\n" .. (on and "ON" or "OFF")
				b.BackgroundColor3 = on and C.on or C.off
			end
			refresh()
			m:Add(RunService.Heartbeat:Connect(refresh))

			local dragging, moved, dragStart, startPos = false, false, nil, nil
			m:Add(b.InputBegan:Connect(function(inp)
				if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
					dragging, moved, dragStart, startPos = true, false, inp.Position, b.Position
					inp.Changed:Connect(function()
						if inp.UserInputState == Enum.UserInputState.End then
							dragging = false
							if not moved then State:Set(flag, not State:Get(flag)) end
						end
					end)
				end
			end))
			m:Add(UIS.InputChanged:Connect(function(inp)
				if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
					local delta = inp.Position - dragStart
					if delta.Magnitude > 6 then moved = true end
					if moved then
						local size = gui.AbsoluteSize
						local x = clamp(startPos.X.Offset + delta.X, 0, math.max(0, size.X - W))
						local y = clamp(startPos.Y.Offset + delta.Y, 0, math.max(0, size.Y - H))
						b.Position = UDim2.fromOffset(x, y)
						FloatPos[flag] = b.Position
					end
				end
			end))
			m:Add(function()
				if b and b.Parent then
					FloatPos[flag] = b.Position
				end
			end)
		end)
	end

	for _, t in ipairs(ALL_TOGGLES) do
		makeFloatButton(t[1], t[2])
	end
	for flag in pairs(DEFAULT_FLOAT) do
		State:Set("FB_" .. flag, true)
	end
end

-- ===================== KHỞI TẠO =====================
local root = Maid.new()

local function shutdown()
	if _G.DbgPanelActiveToken == INSTANCE_TOKEN then
		_G.DbgPanelActiveToken = nil
	end
	local names = {}
	for f in pairs(State.Flags) do names[#names + 1] = f end
	for _, f in ipairs(names) do State:Set(f, false) end
	ProEngine:ResetAll()
	for flag, m in pairs(Features) do
		if m then pcall(function() m:Clean() end) end
		Features[flag] = nil
	end
	Esp:Cleanup()
	root:Clean()
end

local function safeRun(name, fn)
	local ok, err = pcall(fn)
	if not ok then
		warn("[DebugPanel] Lỗi ở " .. tostring(name) .. ": " .. tostring(err))
	end
end

safeRun("UI:Build", function() UI:Build(root, shutdown) end)
safeRun("UI:Floating", function() UI:Floating(root) end)
safeRun("ProEngine:Init", function() ProEngine:Init(root) end)
safeRun("Scanner:Init", function() Scanner:Init(root) end)
safeRun("Esp:Init", function() Esp:Init(root) end)
safeRun("Combat:Init", function() Combat:Init() end)
safeRun("Combat:InitExtra", function() Combat:InitExtra() end)
safeRun("AimP:Init", function() AimP:Init() end)
safeRun("World:Init", function() World:Init(root) end)

print("[DebugPanel + Brings Items] Sẵn sàng. Phím E/Q hoặc nút ▲▼ để lên/xuống khi bay.")