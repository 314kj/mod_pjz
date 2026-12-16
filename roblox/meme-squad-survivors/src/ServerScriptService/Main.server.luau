-- Hamster Havoc: server entry. Wires remotes to the services.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = script.Parent:WaitForChild("Modules")
local Meta = require(ReplicatedStorage.Shared.Meta)
local DataService = require(Modules.DataService)
local RunManager = require(Modules.RunManager)
local LobbyService = require(Modules.LobbyService)
local PetService = require(Modules.PetService)
local Monetization = require(Modules.Monetization)
local Leaderboard = require(Modules.Leaderboard)
local ChannelService = require(Modules.ChannelService)
local PenService = require(Modules.PenService)

Players.CharacterAutoLoads = false

local Remotes = Instance.new("Folder")
Remotes.Name = "Remotes"
local Request = Instance.new("RemoteFunction")
Request.Name = "Request"
Request.Parent = Remotes
local Push = Instance.new("RemoteEvent")
Push.Name = "Push"
Push.Parent = Remotes
Remotes.Parent = ReplicatedStorage

local function push(player, topic, data)
	if player.Parent then Push:FireClient(player, topic, data) end
end
RunManager.push = push
LobbyService.push = push
Leaderboard.push = push
ChannelService.push = push
RunManager.onStats = Leaderboard.report

local function profileSnapshot(player)
	local d = DataService.get(player)
	if not d then return nil end
	local profiles = {}
	for i, p in ipairs(d.profiles) do
		table.insert(profiles, { name = p.name, level = p.level, xp = p.xp, xpNeed = Meta.accountXpForLevel(p.level), talents = p.talents, free = DataService.talentPointsFree(p), bestWave = p.bestWave or 0 })
	end
	local pets = {}
	for uid, pet in pairs(d.pets) do
		table.insert(pets, { uid = uid, tier = pet.tier, level = pet.level, xp = pet.xp, feedCost = PetService.feedCost(pet) })
	end
	table.sort(pets, function(a, b)
		if a.tier ~= b.tier then return a.tier > b.tier end
		return a.level > b.level
	end)
	local listings = {}
	for id, l in pairs(d.listings) do table.insert(listings, { id = id, tier = l.tier, level = l.level, price = l.price }) end
	return {
		coins = d.coins, profiles = profiles, active = d.active, pets = pets, petEquipped = d.petEquipped,
		maps = d.maps, mapSelected = d.mapSelected, pendingRareItems = d.pendingRareItems, stats = d.stats, listings = listings,
		vip = Monetization.ownsPass(player, "VIP"),
		maxProfiles = Monetization.ownsPass(player, "ProfileSlots") and Meta.MAX_PROFILES_PASS or Meta.MAX_PROFILES_FREE,
		paidRandom = Monetization.paidRandomAllowed(player),
		online = DataService.online and not DataService.noSave[player],
		difficultySelected = d.difficultySelected or 1,
		pen = PenService.info(player),
		maxDiff = d.stats.maxDiff or 0,
	}
end

local function pushProfile(player)
	local snap = profileSnapshot(player)
	if snap then push(player, "Profile", snap) end
end

PetService.onChanged = function(player, text)
	pushProfile(player)
	if text then push(player, "Toast", { text = text, color = Color3.fromRGB(255, 200, 240) }) end
	LobbyService.refreshPet(player)
end
Monetization.onGranted = function(player, text)
	pushProfile(player)
	push(player, "Toast", { text = text, color = Color3.fromRGB(255, 220, 80) })
end

---------------------------------------------------------------- daily login reward (7-day loop)
local DAILY = {
	{ icon = "💰", label = "200 เหรียญ", coins = 200 },
	{ icon = "💰", label = "400 เหรียญ", coins = 400 },
	{ icon = "🥚", label = "ไข่ธรรมดา", egg = "Basic" },
	{ icon = "💰", label = "800 เหรียญ", coins = 800 },
	{ icon = "🎁", label = "ไอเท็มแรร์ x3 รอบหน้า", rare = 3 },
	{ icon = "💰", label = "1,500 เหรียญ", coins = 1500 },
	{ icon = "🌟", label = "ไข่แวววาว + 2,000", egg = "Shiny", coins = 2000 },
}
local function today() return math.floor(os.time() / 86400) end
local function dailyInfo(d)
	local dl = d.daily or { last = -1, streak = 0 }
	local t = today()
	local claimed = dl.last == t
	local streak = claimed and dl.streak or ((dl.last == t - 1) and dl.streak + 1 or 1)
	local rewards = {}
	for _, r in ipairs(DAILY) do table.insert(rewards, { icon = r.icon, label = r.label }) end
	return { streak = streak, day = ((streak - 1) % 7) + 1, claimed = claimed, rewards = rewards }
end

---------------------------------------------------------------- requests
local handlers = {}

handlers.getProfile = function(player)
	return true, nil, profileSnapshot(player)
end

handlers.talent = function(player, id)
	if RunManager.byPlayer[player] then return false, "อัป talent ได้ในล็อบบี้" end
	local prof = DataService.profile(player)
	local t = Meta.TalentById[id]
	if not (prof and t) then return false end
	if DataService.talentPointsFree(prof) <= 0 then return false, "แต้มไม่พอ เล่นเพิ่มเพื่ออัปเลเวลไอดี" end
	if (prof.talents[id] or 0) >= t.max then return false, "เต็มแล้ว" end
	prof.talents[id] = (prof.talents[id] or 0) + 1
	return true
end

handlers.resetTalents = function(player)
	local d = DataService.get(player)
	local prof = DataService.profile(player)
	if RunManager.byPlayer[player] then return false end
	if d.coins < 500 then return false, "ต้องใช้ 500 เหรียญ" end
	d.coins -= 500
	prof.talents = {}
	return true, "รีเซ็ตแต้มแล้ว"
end

handlers.newProfile = function(player, name)
	local d = DataService.get(player)
	if RunManager.byPlayer[player] then return false end
	local max = Monetization.ownsPass(player, "ProfileSlots") and Meta.MAX_PROFILES_PASS or Meta.MAX_PROFILES_FREE
	if #d.profiles >= max then return false, "โปรไฟล์เต็ม (" .. max .. ")" end
	name = tostring(name or ""):sub(1, 20)
	if name == "" then name = "โปรไฟล์ " .. (#d.profiles + 1) end
	-- names are only shown to the owner, but still filter them
	local ok, filtered = pcall(function()
		return game:GetService("TextService"):FilterStringAsync(name, player.UserId):GetNonChatStringForBroadcastAsync()
	end)
	table.insert(d.profiles, DataService.newProfile(ok and filtered or ("โปรไฟล์ " .. (#d.profiles + 1))))
	d.active = #d.profiles
	return true, "สร้างโปรไฟล์ใหม่แล้ว (เริ่ม Lv.1)"
end

handlers.switchProfile = function(player, i)
	local d = DataService.get(player)
	if RunManager.byPlayer[player] then return false end
	i = tonumber(i)
	if not (i and d.profiles[i]) then return false end
	d.active = i
	return true
end

handlers.buyMap = function(player, id)
	local d = DataService.get(player)
	local m = Meta.MapById[id]
	if not m then return false end
	if d.maps[id] then return false, "มีแล้ว" end
	if d.coins < m.price then return false, "เหรียญไม่พอ" end
	d.coins -= m.price
	d.maps[id] = true
	d.mapSelected = id
	return true, "ปลดล็อก " .. m.name .. " แล้ว!"
end

handlers.selectMap = function(player, id)
	local d = DataService.get(player)
	if not d.maps[id] then return false, "ยังไม่ได้ปลดล็อก" end
	d.mapSelected = id
	local room = LobbyService.roomOf[player]
	if room and room.host == player then room.map = id end
	LobbyService.pushRooms()
	return true
end

handlers.room = function(player, arg)
	return LobbyService.action(player, arg.action, arg.value)
end

handlers.shop = function(player, arg)
	return RunManager.shopAction(player, arg.action, arg.value)
end

handlers.levelUp = function(player, i)
	return RunManager.pickLevelUp(player, i)
end

handlers.afk = function(player, on)
	return RunManager.setAFK(player, on)
end

handlers.leaveRun = function(player)
	if not RunManager.byPlayer[player] then return false end
	RunManager.leave(player)
	return true
end

handlers.pet = function(player, arg)
	return PetService.action(player, arg.action, arg.value)
end

handlers.dailyInfo = function(player)
	return true, nil, dailyInfo(DataService.get(player))
end

handlers.daily = function(player)
	local d = DataService.get(player)
	local info = dailyInfo(d)
	if info.claimed then return false, "รับไปแล้ววันนี้ พรุ่งนี้มาใหม่นะ" end
	local r = DAILY[info.day]
	if r.coins then d.coins += r.coins end
	if r.rare then d.pendingRareItems += r.rare end
	if r.egg then PetService.hatch(player, r.egg .. "Free") end
	d.daily = { last = today(), streak = info.streak }
	return true, "รับ " .. r.label .. " แล้ว! (ต่อเนื่อง " .. info.streak .. " วัน)"
end

handlers.channels = function(player)
	return true, nil, ChannelService.list()
end

handlers.channel = function(player, ch)
	if RunManager.byPlayer[player] then return false, "ออกจากรอบก่อนถึงย้าย channel ได้" end
	return ChannelService.move(LobbyService.partyOf(player), ch)
end

handlers.pen = function(player, arg)
	local ok, msg = PenService.action(player, arg.action, arg.value)
	return ok, msg
end

handlers.dash = function(player)
	return RunManager.dash(player)
end

handlers.leaderboard = function(player)
	return true, nil, Leaderboard.data
end

handlers.buy = function(player, key)
	return Monetization.buy(player, key)
end

local busy = {}
Request.OnServerInvoke = function(player, kind, arg)
	local h = handlers[kind]
	if not h or not DataService.get(player) then return false, "?" end
	if busy[player] then return false, "รอสักครู่..." end
	busy[player] = true
	local ok, a, b, c = pcall(h, player, arg)
	busy[player] = nil
	if not ok then
		warn("[Request]", kind, a)
		return false, "เกิดข้อผิดพลาด"
	end
	if kind ~= "shop" and kind ~= "levelUp" and kind ~= "getProfile" and kind ~= "leaderboard" and kind ~= "dash" and kind ~= "dailyInfo" and kind ~= "channels" then
		pushProfile(player)
		if kind == "pet" then LobbyService.refreshPet(player) end
	end
	return a, b, c
end

---------------------------------------------------------------- join / leave
LobbyService.buildLobby()
Leaderboard.buildBoards()
PenService.buildWorld(workspace:WaitForChild("Lobby"))
PenService.onChanged = function(player, text)
	pushProfile(player)
	if text then push(player, "Toast", { text = text, color = Color3.fromRGB(255, 180, 230) }) end
end

-- name card floating above every player's head: name, level, title, frame colour
local function addTag(player, char)
	local head = char:WaitForChild("Head", 10)
	if not head then return end
	local prof = DataService.profile(player)
	local level = prof and prof.level or 1
	local tt = Meta.titleFor(level)
	local old = head:FindFirstChild("SparkTag")
	if old then old:Destroy() end
	local g = Instance.new("BillboardGui")
	g.Name = "SparkTag"
	g.Size = UDim2.fromOffset(200, 54)
	g.StudsOffset = Vector3.new(0, 2.6, 0)
	g.MaxDistance = 80
	g.AlwaysOnTop = false
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = Color3.fromRGB(30, 12, 55)
	f.BackgroundTransparency = 0.15
	f.Parent = g
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, 12)
	local s = Instance.new("UIStroke")
	s.Thickness = 2.5
	s.Color = Color3.new(1, 1, 1)
	s.Parent = f
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(tt.c1, tt.c2)
	grad.Parent = s
	local n = Instance.new("TextLabel")
	n.Size = UDim2.new(1, -10, 0.55, 0)
	n.Position = UDim2.fromOffset(5, 2)
	n.BackgroundTransparency = 1
	n.Font = Enum.Font.FredokaOne
	n.TextScaled = true
	n.TextColor3 = Color3.new(1, 1, 1)
	n.Text = player.DisplayName .. ((Monetization.ownsPass(player, "VIP")) and " 👑" or "")
	n.Parent = f
	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.new(1, -10, 0.4, 0)
	tl.Position = UDim2.new(0, 5, 0.55, 0)
	tl.BackgroundTransparency = 1
	tl.Font = Enum.Font.GothamMedium
	tl.TextScaled = true
	tl.TextColor3 = tt.c1
	tl.Text = "Lv." .. level .. " · " .. tt.title
	tl.Parent = f
	g.Parent = head
end

local function onJoin(player)
	player.CharacterAdded:Connect(function(char) task.spawn(addTag, player, char) end)
	DataService.load(player)
	DataService.claimMail(player)
	PetService.reconcileListings(player)
	LobbyService.toLobby(player)
	local ups, xp, dt = PenService.accrue(player)
	PenService.refreshWorld(player)
	pushProfile(player)
	if xp and xp > 0 and dt and dt > 300 then
		task.delay(4, function()
			push(player, "Toast", { text = string.format("🏠 ระหว่างที่ไม่อยู่ สัตว์ในคอกได้ XP ตัวละ %d (%d ชม.)", xp, math.floor(dt / 3600)), color = Color3.fromRGB(255, 200, 240) })
		end)
	end
	LobbyService.pushRooms()
end

Players.PlayerAdded:Connect(onJoin)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(onJoin, p) end

-- mailbox check every minute (gifts / market payouts while online)
task.spawn(function()
	while true do
		task.wait(60)
		for _, p in ipairs(Players:GetPlayers()) do
			if DataService.get(p) then
				local got = DataService.claimMail(p)
				if #got > 0 then
					pushProfile(p)
					push(p, "Toast", { text = "📬 มีของมาส่ง " .. #got .. " ชิ้น!", color = Color3.fromRGB(255, 220, 120) })
				end
			end
		end
	end
end)

-- account rewards after each run
RunManager.onRunEnded.Event:Connect(function(player)
	if player.Parent then pushProfile(player) end
end)
