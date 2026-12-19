-- Global leaderboards (OrderedDataStore):
--   TotalWaves = all waves a player has cleared, across every run
--   Hardest    = highest difficulty cleared, then wave reached (stored as difficulty*1000 + wave)
-- Also builds two glowing boards in the lobby.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Build = require(ReplicatedStorage.Shared.Build)
local Meta = require(ReplicatedStorage.Shared.Meta)

local Leaderboard = {}
Leaderboard.push = nil -- function(player, topic, data)
Leaderboard.data = { total = {}, hardest = {}, offline = false }

local stores = {}
local ok = pcall(function()
	stores.total = DataStoreService:GetOrderedDataStore("MSS_LB_TotalWaves_v1")
	stores.hardest = DataStoreService:GetOrderedDataStore("MSS_LB_Hardest_v1")
end)
if not ok then Leaderboard.data.offline = true end

local nameCache = {}
local function nameOf(userId)
	if nameCache[userId] then return nameCache[userId] end
	local p = Players:GetPlayerByUserId(userId)
	if p then nameCache[userId] = p.DisplayName return p.DisplayName end
	local s, n = pcall(function() return Players:GetNameFromUserIdAsync(userId) end)
	nameCache[userId] = s and n or ("ผู้เล่น " .. userId)
	return nameCache[userId]
end

local pending = {} -- [userId] = stats, written in batches to respect DataStore limits
function Leaderboard.report(player, stats)
	pending[player.UserId] = { total = stats.totalWaves or 0, hardest = stats.hardest or 0 }
end

function Leaderboard.formatHardest(v)
	local diff, wave = math.floor(v / 1000), v % 1000
	return diff, wave
end

---------------------------------------------------------------- lobby boards
local boards = {}
local function makeBoard(title, pos, color)
	-- wooden notice boards next to the RANKS hut on Wheelhouse Island, facing the main path
	local part = Build.part({ Size = Vector3.new(14, 16, 0.8), CFrame = CFrame.lookAt(pos, Vector3.new(0, pos.Y, -22)), Color = Color3.fromRGB(70, 46, 28), Parent = workspace:WaitForChild("Lobby") })
	part.CanCollide = true
	local frame = Build.part({ Size = Vector3.new(15.2, 17.2, 0.6), CFrame = part.CFrame * CFrame.new(0, 0, 0.45), Color = Color3.fromRGB(214, 160, 92), Material = Enum.Material.Wood, Parent = part.Parent })
	for _, x in ipairs({ -6, 6 }) do
		local leg = Build.part({ Size = Vector3.new(1, pos.Y, 1), CFrame = part.CFrame * CFrame.new(x, -pos.Y / 2 - 4, 0.6), Color = Color3.fromRGB(214, 160, 92), Material = Enum.Material.Wood, Parent = part.Parent })
		leg.CanCollide = true
	end
	Build.part({ Size = Vector3.new(15.6, 0.8, 1.6), CFrame = part.CFrame * CFrame.new(0, 8.9, 0.3), Color = color, Parent = part.Parent })
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.LightInfluence = 0
	sg.Brightness = 1.5
	sg.CanvasSize = Vector2.new(440, 520)
	sg.Parent = part
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(20, 44, 60)
	bg.Parent = sg
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(color:Lerp(Color3.fromRGB(20, 44, 60), 0.55), Color3.fromRGB(16, 36, 50))
	grad.Rotation = 90
	grad.Parent = bg
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, -20, 0, 56)
	t.Position = UDim2.fromOffset(10, 8)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Text = title
	t.Parent = bg
	local list = Instance.new("Frame")
	list.Size = UDim2.new(1, -20, 1, -76)
	list.Position = UDim2.fromOffset(10, 70)
	list.BackgroundTransparency = 1
	list.Parent = bg
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 3)
	layout.Parent = list
	return { list = list, color = color }
end

local MEDAL = { Color3.fromRGB(255, 210, 60), Color3.fromRGB(210, 220, 240), Color3.fromRGB(230, 150, 90) }

local function fillBoard(b, rows, fmt)
	for _, c in ipairs(b.list:GetChildren()) do
		if c:IsA("TextLabel") then c:Destroy() end
	end
	if #rows == 0 then
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(1, 0, 0, 40)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamMedium
		l.TextScaled = true
		l.TextColor3 = Color3.fromRGB(200, 180, 230)
		l.Text = Leaderboard.data.offline and "เปิด API Services เพื่อดูอันดับ" or "ยังไม่มีใครติดอันดับ ลุยเลย!"
		l.Parent = b.list
		return
	end
	for i = 1, math.min(10, #rows) do
		local r = rows[i]
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(1, 0, 0, 40)
		l.BackgroundColor3 = i <= 3 and MEDAL[i]:Lerp(Color3.fromRGB(30, 12, 55), 0.6) or Color3.fromRGB(45, 20, 75)
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextColor3 = i <= 3 and MEDAL[i] or Color3.new(1, 1, 1)
		l.Text = string.format("  #%d  %s  -  %s", i, r.name, fmt(r.value))
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 8)
		c.Parent = l
		l.Parent = b.list
	end
end

local function fmtTotal(v) return v .. " wave" end
local function fmtHardest(v)
	local d, w = Leaderboard.formatHardest(v)
	return "ระดับ " .. d .. " (" .. (Meta.Difficulties[d] and Meta.Difficulties[d].name or "?") .. ") wave " .. w
end
Leaderboard.fmtHardest = fmtHardest

function Leaderboard.buildBoards()
	boards.total = makeBoard("🏆 ผ่าน wave รวมมากสุด", Vector3.new(-80, 12, -62), Color3.fromRGB(255, 202, 52))
	boards.hardest = makeBoard("🔥 ผ่านด่านยากสุด", Vector3.new(86, 12, -64), Color3.fromRGB(255, 122, 92))
	fillBoard(boards.total, {}, fmtTotal)
	fillBoard(boards.hardest, {}, fmtHardest)
end

local function readTop(store)
	local rows = {}
	local s, pages = pcall(function() return store:GetSortedAsync(false, 50) end)
	if not s then
		Leaderboard.data.offline = true
		return rows
	end
	Leaderboard.data.offline = false
	for _, e in ipairs(pages:GetCurrentPage()) do
		local uid = tonumber((tostring(e.key):gsub("u_", "")))
		table.insert(rows, { userId = uid, name = uid and nameOf(uid) or tostring(e.key), value = e.value })
	end
	return rows
end

function Leaderboard.refresh()
	if not stores.total then return end
	-- write queued scores
	for uid, s in pairs(pending) do
		pcall(function() stores.total:SetAsync("u_" .. uid, s.total) end)
		pcall(function() stores.hardest:SetAsync("u_" .. uid, s.hardest) end)
		pending[uid] = nil
	end
	Leaderboard.data.total = readTop(stores.total)
	Leaderboard.data.hardest = readTop(stores.hardest)
	if boards.total then
		fillBoard(boards.total, Leaderboard.data.total, fmtTotal)
		fillBoard(boards.hardest, Leaderboard.data.hardest, fmtHardest)
	end
	if Leaderboard.push then
		for _, p in ipairs(Players:GetPlayers()) do Leaderboard.push(p, "Leaderboard", Leaderboard.data) end
	end
end

task.spawn(function()
	task.wait(5)
	while true do
		Leaderboard.refresh()
		task.wait(90)
	end
end)

return Leaderboard
