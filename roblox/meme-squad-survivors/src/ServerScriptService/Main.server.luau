-- Hamster Havoc: server entry. Wires remotes to the services.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = script.Parent:WaitForChild("Modules")
local Meta = require(ReplicatedStorage.Shared.Meta)
local Pets = require(ReplicatedStorage.Shared.Pets)
local DataService = require(Modules.DataService)
local RunManager = require(Modules.RunManager)
local LobbyService = require(Modules.LobbyService)
local MapGallery = require(Modules.MapGallery)
local PetService = require(Modules.PetService)
local Monetization = require(Modules.Monetization)
local Leaderboard = require(Modules.Leaderboard)
local ChannelService = require(Modules.ChannelService)
local PenService = require(Modules.PenService)
local Codes = require(Modules.Codes)
local Badges = require(Modules.Badges)
local Analytics = require(Modules.Analytics)
local Pioneer = require(Modules.Pioneer)

Players.CharacterAutoLoads = false

local Remotes = Instance.new("Folder")
Remotes.Name = "Remotes"
local Request = Instance.new("RemoteFunction")
Request.Name = "Request"
Request.Parent = Remotes
local Push = Instance.new("RemoteEvent")
Push.Name = "Push"
Push.Parent = Remotes
local Hits = Instance.new("RemoteEvent") -- batched hit feedback (damage numbers, flashes), drawn by the client
Hits.Name = "Hits"
Hits.Parent = Remotes
Remotes.Parent = ReplicatedStorage
RunManager.setHitsRemote(Hits)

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
		table.insert(pets, { uid = uid, tier = pet.tier, form = Pets.formOf(pet), fav = pet.fav == true, got = pet.got or 0, level = pet.level, xp = pet.xp, stars = pet.stars or 0, feedCost = PetService.feedCost(pet) })
	end
	table.sort(pets, function(a, b)
		if a.tier ~= b.tier then return a.tier > b.tier end
		if a.stars ~= b.stars then return a.stars > b.stars end
		return a.level > b.level
	end)
	local listings = {}
	for id, l in pairs(d.listings) do table.insert(listings, { id = id, tier = l.tier, form = l.form or "ghost", level = l.level, price = l.price }) end
	return {
		coins = d.coins, profiles = profiles, active = d.active, pets = pets, petEquipped = d.petEquipped,
		maps = d.maps, mapSelected = d.mapSelected, pendingRareItems = d.pendingRareItems, stats = d.stats, listings = listings,
		vip = Monetization.ownsPass(player, "VIP"),
		maxProfiles = Monetization.ownsPass(player, "ProfileSlots") and Meta.MAX_PROFILES_PASS or Meta.MAX_PROFILES_FREE,
		paidRandom = Monetization.paidRandomAllowed(player),
		online = DataService.online and not DataService.noSave[player],
		difficultySelected = d.difficultySelected or 1,
		pen = PenService.info(player),
		sub = Monetization.isSubscriber(player),
		subMonthClaimed = (DataService.get(player).subEgg == os.date("!%Y-%m")),
		nursery = PenService.nurseryInfo(player),
		maxDiff = d.stats.maxDiff or 0,
		magnet = d.magnet or { range = 0, speed = 0 },
		collection = d.collection or {},
		tutorialDone = d.tutorialDone == true,
		pity = d.pity or {},
		oneTime = d.oneTime or {},
		daily = { last = d.daily and d.daily.last or -1, streak = d.daily and d.daily.streak or 0, freezes = d.daily and d.daily.freezes or 1, today = math.floor(os.time() / 86400) },
		settings = d.settings or {},
		endlessSave = d.endlessSave and { wave = d.endlessSave.wave, map = d.endlessSave.map, difficulty = d.endlessSave.difficulty } or nil,
		hpass = (function()
			local hp = DataService.hpass(d)
			return { season = hp.season, xp = hp.xp, level = DataService.hpassLevel(hp), premium = hp.premium, free = hp.free, prem = hp.prem, daysLeft = Meta.hpassDaysLeft() }
		end)(),
		autoMagnet = Monetization.ownsPass(player, "AutoMagnet"),
	}
end

local function pushProfile(player)
	local snap = profileSnapshot(player)
	if snap then push(player, "Profile", snap) end
end

-- hamster city (lobby): golden seeds, parkour chest
LobbyService.City.DataService = DataService
LobbyService.City.onReward = function(player, text)
	push(player, "Toast", { text = text, color = Color3.fromRGB(255, 215, 90) })
	pushProfile(player)
end

-- badges
Badges.DataService = DataService
Analytics.DataService = DataService
Pioneer.DataService = DataService
Pioneer.PetService = PetService
Badges.onAwarded = function(player, key, def)
	push(player, "Toast", { text = "🏅 ได้เหรียญตรา: " .. def.th, color = Color3.fromRGB(255, 215, 90) })
end
RunManager.onBadgeCheck = Badges.check

-- new pet-collection entry: tell the player (the coins were already added by DataService)
DataService.onDiscover = function(data, tier, form, reward)
	for player, d in pairs(DataService.cache) do
		if d == data then
			push(player, "Discover", { tier = tier, form = form, reward = reward })
			task.defer(Badges.check, player)
			return
		end
	end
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
-- streak freeze: missing ONE day uses a freeze instead of resetting the streak.
-- Everyone starts with 1; each finished 7-day loop gives another (max 2). Losing a streak hurts more than missing a gift.
local FREEZE_MAX = 2
local function dailyInfo(d)
	local dl = d.daily or { last = -1, streak = 0 }
	local freezes = dl.freezes or 1
	local t = today()
	local claimed = dl.last == t
	local streak, usesFreeze = 1, false
	if claimed then
		streak = dl.streak
	elseif dl.last == t - 1 then
		streak = dl.streak + 1
	elseif dl.last == t - 2 and freezes > 0 and dl.streak > 0 then
		streak, usesFreeze = dl.streak + 1, true
	end
	local rewards = {}
	for _, r in ipairs(DAILY) do table.insert(rewards, { icon = r.icon, label = r.label }) end
	local day = ((streak - 1) % 7) + 1
	local nextR = claimed and DAILY[day % 7 + 1] or DAILY[day]
	local tomorrow = (claimed and "พรุ่งนี้มารับ: " or "🎁 วันนี้ยังไม่ได้รับ: ") .. nextR.icon .. " " .. nextR.label
	return { streak = streak, day = day, claimed = claimed, rewards = rewards, freezes = freezes, usesFreeze = usesFreeze, tomorrow = tomorrow }
end

RunManager.dailyPeek = function(player)
	local d = DataService.get(player)
	return d and dailyInfo(d).tomorrow
end

---------------------------------------------------------------- invite-a-friend rewards
local INVITE_REWARDS = {
	{ need = 1, label = "1,000 เหรียญ", icon = "💰", coins = 1000 },
	{ need = 3, label = "ไข่แวววาว", icon = "🌟", egg = "Shiny" },
	{ need = 5, label = "ไอเท็มแรร์ x5 รอบหน้า", icon = "🎁", rare = 5 },
	{ need = 10, label = "ไข่ดาว + 10,000 เหรียญ", icon = "🥚", egg = "Star", coins = 10000 },
}
local function inviteInfo(d)
	d.invites = d.invites or { count = 0, claimed = {} }
	local list = {}
	for i, r in ipairs(INVITE_REWARDS) do
		table.insert(list, { need = r.need, label = r.label, icon = r.icon, claimed = d.invites.claimed[tostring(i)] == true })
	end
	return { count = d.invites.count, rewards = list }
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

handlers.magnet = function(player, which)
	local d = DataService.get(player)
	local cfg = Meta.Magnet[which]
	if not (d and cfg) then return false end
	d.magnet = d.magnet or { range = 0, speed = 0 }
	local lvl = d.magnet[which] or 0
	if lvl >= cfg.max then return false, "เต็มแล้ว" end
	local cost = Meta.magnetCost(lvl)
	if not DataService.addCoins(player, -cost) then return false, "เหรียญไม่พอ (ต้องใช้ " .. cost .. ")" end
	d.magnet[which] = lvl + 1
	local run = RunManager.byPlayer[player]
	if run and run.players[player] then RunManager.applyMagnet(run.players[player]) end
	return true, cfg.name .. " Lv." .. (lvl + 1) .. " 🧲"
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

-- Map Gallery card: build that map's monster set into ReplicatedStorage.GalleryMons for the Preview
handlers.galleryMons = function(player, id)
	return MapGallery.ensureMons(id)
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

-- Hamster Pass: claim one reward ({ tier, track = "free"/"prem" }) or everything unlocked ("all")
local function giveHpassReward(player, d, r, track)
	if r.coins then
		d.coins += r.coins
		return r.coins .. " เหรียญ"
	elseif r.egg then
		-- premium-track eggs come from a paid pass: where paid random items are restricted, give coins instead
		if track == "prem" and not Monetization.paidRandomAllowed(player) then
			local c = r.egg == "Star" and 1500 or 800
			d.coins += c
			return c .. " เหรียญ (แทนไข่)"
		end
		local ok, msg = PetService.hatch(player, r.egg .. "Free")
		return ok and msg or ("ไข่" .. r.egg)
	elseif r.pet then
		local uid = DataService.newPet(d, r.pet.tier, r.pet.form)
		d.pets[uid].stars = r.pet.stars
		return Pets.nameOf(r.pet.tier, r.pet.form) .. ((r.pet.stars or 0) > 0 and (" " .. string.rep("★", r.pet.stars)) or "")
	elseif r.map then
		if d.maps[r.map] then
			d.coins += 1000
			return "1000 เหรียญ (มีแมพนี้แล้ว)"
		end
		d.maps[r.map] = true
		local m = Meta.MapById[r.map]
		return "แมพ " .. (m and m.th or r.map)
	end
	return "?"
end
handlers.hpass = function(player, arg)
	local d = DataService.get(player)
	if not d or type(arg) ~= "table" then return false end
	local hp = DataService.hpass(d)
	local level = DataService.hpassLevel(hp)
	local got = {}
	local function claim(tier, track)
		local key = tostring(tier)
		if tier < 1 or tier > level then return end
		if track == "prem" and not hp.premium then return end
		local list = track == "prem" and hp.prem or hp.free
		if list[key] then return end
		local r = Meta.HamsterPass.rewards[tier][track]
		if not r then return end
		list[key] = true
		table.insert(got, giveHpassReward(player, d, r, track))
	end
	if arg.action == "all" then
		for t = 1, level do
			claim(t, "free")
			claim(t, "prem")
		end
	else
		claim(math.floor(tonumber(arg.tier) or 0), arg.track == "prem" and "prem" or "free")
	end
	if #got == 0 then return false, "ยังไม่มีของให้รับ" end
	return true, "ได้รับ: " .. table.concat(got, ", "), { got = got }
end

-- redeem code ("ใส่โค้ด")
handlers.redeem = function(player, code)
	local d = DataService.get(player)
	code = string.upper((tostring(code or ""):gsub("%s", "")))
	local def = Codes.LIST[code]
	if not (d and def) then return false, "โค้ดไม่ถูกต้อง" end
	d.codes = d.codes or {}
	if d.codes[code] then return false, "ใช้โค้ดนี้ไปแล้ว" end
	if not Codes.reserve(code, player.UserId) then return false, "โค้ดนี้ถูกใช้ครบแล้ว" end
	d.codes[code] = os.time()
	local r = def.reward
	local got = {}
	if r.coins then d.coins += r.coins table.insert(got, r.coins .. " เหรียญ") end
	if r.allMaps then
		for _, m in ipairs(Meta.Maps) do d.maps[m.id] = true end
		table.insert(got, "แมพทุกแมพ")
	end
	if r.hpass then
		DataService.hpass(d).premium = true
		table.insert(got, "Hamster Pass พรีเมียม (ซีซั่นนี้)")
	end
	if r.eggs then
		local hatched = PetService.hatchMany(player, r.eggs.egg .. "Free", r.eggs.n)
		table.insert(got, "ไข่ " .. hatched .. " ฟอง")
	end
	return true, "🎟 " .. (def.label or "โค้ด") .. ": " .. table.concat(got, ", "), { got = got }
end

-- first-500-players reward: the client asks once after it loads; returns the popup data while unseen
handlers.pioneer = function(player)
	return true, nil, Pioneer.claim(player)
end
handlers.pioneerSeen = function(player)
	Pioneer.seen(player)
	return true
end

handlers.tutorialDone = function(player)
	local d = DataService.get(player)
	if d then d.tutorialDone = true end
	return true
end

handlers.endlessSave = function(player)
	return RunManager.saveEndless(player)
end

handlers.endlessDiscard = function(player)
	local d = DataService.get(player)
	if d then d.endlessSave = nil end
	return true, "ลบเซฟ Endless แล้ว"
end

-- player settings saved with the account (only known keys)
local SETTINGS = { fxOff = "boolean" }
handlers.setting = function(player, arg)
	local d = DataService.get(player)
	if not (d and type(arg) == "table" and SETTINGS[arg.key] and type(arg.value) == SETTINGS[arg.key]) then return false end
	d.settings = d.settings or {}
	d.settings[arg.key] = arg.value
	return true
end

handlers.speed = function(player, value)
	return RunManager.setSpeed(player, value)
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
	local times = Monetization.isSubscriber(player) and 2 or 1
	for _ = 1, times do
		if r.coins then d.coins += r.coins end
		if r.rare then d.pendingRareItems += r.rare end
		if r.egg then PetService.hatch(player, r.egg .. "Free") end
	end
	local freezes = info.freezes - (info.usesFreeze and 1 or 0)
	if info.day == 7 then freezes = math.min(FREEZE_MAX, freezes + 1) end
	d.daily = { last = today(), streak = info.streak, freezes = freezes }
	pushProfile(player)
	return true, "รับ " .. r.label .. " แล้ว! (🔥 ต่อเนื่อง " .. info.streak .. " วัน" .. (info.usesFreeze and " · ใช้ 🧊 กันสตรีคหาย 1 อัน" or "") .. ")"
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

handlers.inviteInfo = function(player)
	return true, nil, inviteInfo(DataService.get(player))
end

handlers.inviteClaim = function(player, i)
	local d = DataService.get(player)
	local info = inviteInfo(d)
	i = tonumber(i)
	local r = INVITE_REWARDS[i or 0]
	if not r then return false end
	if info.count < r.need then return false, "ชวนเพื่อนให้ครบ " .. r.need .. " คนก่อน" end
	if d.invites.claimed[tostring(i)] then return false, "รับไปแล้ว" end
	d.invites.claimed[tostring(i)] = true
	if r.coins then d.coins += r.coins end
	if r.rare then d.pendingRareItems += r.rare end
	if r.egg then PetService.hatch(player, r.egg .. "Free") end
	return true, "รับ " .. r.label .. " แล้ว! ขอบคุณที่ชวนเพื่อน 💖"
end

handlers.nursery = function(player, arg)
	return PenService.nurseryAction(player, arg.action, arg.value)
end

handlers.subscribe = function(player)
	return Monetization.buySubscription(player)
end

handlers.subEgg = function(player)
	local d = DataService.get(player)
	if not Monetization.isSubscriber(player) then return false, "สำหรับสมาชิก Spark Pass" end
	local month = os.date("!%Y-%m")
	if d.subEgg == month then return false, "รับไข่ดาวของเดือนนี้ไปแล้ว" end
	d.subEgg = month
	local ok, msg, res = PetService.hatch(player, "StarFree")
	return ok, msg, res
end

-- Studio-only test helper: max out every pet so stars/breeding can be tested quickly
handlers.debugPassXP = function(player, n)
	if not game:GetService("RunService"):IsStudio() then return false end
	DataService.addPassXP(DataService.get(player), tonumber(n) or 1000)
	return true, "[Studio] +Pass XP"
end

handlers.debugSpawn = function(player, id)
	if not game:GetService("RunService"):IsStudio() then return false end
	return RunManager.debugSpawn(player, id)
end

handlers.debugPets = function(player)
	if not game:GetService("RunService"):IsStudio() then return false end
	local d = DataService.get(player)
	for _, pet in pairs(d.pets) do pet.level = 50 end
	return true, "[Studio] สัตว์ทุกตัวเลเวล 50"
end

handlers.skill = function(player, slot)
	return RunManager.castSkill(player, slot)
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
	if kind ~= "shop" and kind ~= "levelUp" and kind ~= "getProfile" and kind ~= "leaderboard" and kind ~= "dash" and kind ~= "dailyInfo" and kind ~= "channels" and kind ~= "skill" and kind ~= "inviteInfo" and kind ~= "speed" and kind ~= "setting" and kind ~= "galleryMons" then
		pushProfile(player)
		if kind == "pet" then LobbyService.refreshPet(player) end
	end
	return a, b, c
end

---------------------------------------------------------------- join / leave
LobbyService.buildLobby()
Leaderboard.buildBoards()
PenService.buildWorld(workspace:WaitForChild("Lobby"))
PenService.isSub = function(player) return Monetization.isSubscriber(player) end
PenService.open = function(player) push(player, "OpenScreen", "Nursery") end
LobbyService.City.openScreen = function(player, screen) push(player, "OpenScreen", screen) end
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
	if Monetization.isSubscriber(player) then
		local rb = Meta.Titles[#Meta.Titles]
		tt = { title = tt.title .. " 🌈", c1 = rb.c1, c2 = rb.c2 }
	end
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
	Analytics.onboard(player, 1)
	-- joined through a friend's invite? credit the inviter once
	pcall(function()
		local jd = player:GetJoinData()
		local inviter = tonumber(jd and jd.LaunchData)
		local d = DataService.get(player)
		if inviter and inviter ~= player.UserId and d and not d.invitedBy then
			d.invitedBy = inviter
			d.coins += 500
			DataService.sendMail(inviter, { kind = "invite", from = player.DisplayName })
			task.delay(6, function() push(player, "Toast", { text = "🎉 เข้ามาตามคำชวนเพื่อน รับ 500 เหรียญ!", color = Color3.fromRGB(255, 220, 120) }) end)
		end
	end)
	DataService.claimMail(player)
	PetService.reconcileListings(player)
	task.delay(10, Badges.check, player)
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

-- Studio-only debug hook so automated playtests reach the real module instances
-- (a plugin require() gets its own copy of each module, so noSave set there does nothing)
if game:GetService("RunService"):IsStudio() then
	local hook = Instance.new("BindableFunction")
	hook.Name = "StudioDebugHook"
	hook.OnInvoke = function(cmd, a, b)
		local p = Players:GetPlayers()[1]
		local d = p and DataService.get(p)
		if not d then return "no data" end
		if cmd == "status" then return "noSave=" .. tostring(DataService.noSave[p] == true) end
		if cmd == "newPlayer" then -- brand-new account whose 5-day streak missed one day
			d.tutorialDone = false
			d.stats.runs = 0
			d.daily = { last = math.floor(os.time() / 86400) - 2, streak = 5, freezes = 1 }
			pushProfile(p)
			return "ok"
		end
		if cmd == "spawn" then return tostring(RunManager.debugSpawn(p, a)) end
		if cmd == "pioneerReset" then -- forget this session's first-500 reward so the popup can be tested again
			if not DataService.noSave[p] then return "refused: turn on workspace StudioNoSave first" end
			d.pioneer = nil
			if a == "dropMaps" then d.maps = { Stage = true } end -- test the map unbox (memory only, never saved)
			return "ok"
		end
		if cmd == "startMap" then -- Studio test: start a solo run on map a
			if RunManager.byPlayer[p] then return "already in run" end
			task.spawn(RunManager.start, { p }, "Solo", a, 1)
			return "starting " .. tostring(a)
		end
		if cmd == "setWave" then
			local run = RunManager.byPlayer[p]
			if run then run.wave = a end
			return run and "ok" or "no run"
		end
		if cmd == "hurtAll" then -- deal a fraction of max HP to every enemy (boss: to test phase 2)
			local run = RunManager.byPlayer[p]
			if not run then return "no run" end
			local n = 0
			for _, e in pairs(run.enemies) do
				if (b == "boss") == (e.boss == true) then RunManager.damageEnemy(run, e, e.maxHp * a, nil, false, false) n += 1 end
			end
			return "hit " .. n
		end
		if cmd == "eggs" then -- hatch n coin-free eggs and report pity counters
			local best = 0
			for _ = 1, b do local ok, _, r = PetService.hatch(p, a .. "Free") if ok then best = math.max(best, r.tier) end end
			return "best tier " .. best .. " pity=" .. tostring(d.pity and d.pity[a])
		end
		return "?"
	end
	hook.Parent = game:GetService("ServerStorage")
end
