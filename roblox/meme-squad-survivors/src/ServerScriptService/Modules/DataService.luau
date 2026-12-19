-- Player save data (DataStore), with an in-memory fallback when API access is off (Studio).
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Meta = require(ReplicatedStorage.Shared.Meta)
local Pets = require(ReplicatedStorage.Shared.Pets)

local DataService = {}
DataService.cache = {} -- [player] = data
DataService.onLoaded = Instance.new("BindableEvent")
DataService.noSave = {} -- players whose load failed: never overwrite their real save

local STORE_NAME = "MSS_Player_v1"
local store, mailStore
local ok = pcall(function()
	store = DataStoreService:GetDataStore(STORE_NAME)
	mailStore = DataStoreService:GetDataStore("MSS_Mail_v1")
end)
DataService.online = ok

DataService.onDiscover = nil -- function(data, tier, form, reward): set by Main to tell the player
-- mark a tier+family as collected; first time pays a coin reward
local function collect(data, tier, form)
	data.collection = data.collection or {}
	local key = Pets.collectKey(tier, form)
	if data.collection[key] then return false end
	data.collection[key] = os.time()
	local reward = Pets.collectionReward(tier)
	data.coins = (data.coins or 0) + reward
	if DataService.onDiscover then task.defer(DataService.onDiscover, data, tier, form, reward) end
	return true
end
DataService.collect = collect

-- form: family ("ghost" / "hamster" / "animal"); rolled at random when not given
local function newPet(data, tier, form)
	local uid = HttpService:GenerateGUID(false):sub(1, 8)
	form = Pets.FormInfo[form or ""] and form or Pets.rollForm()
	data.pets[uid] = { tier = tier, level = 1, xp = 0, got = os.time(), form = form }
	collect(data, tier, form)
	return uid
end
DataService.newPet = newPet

local function newProfile(name)
	return { name = name, level = 1, xp = 0, talents = {}, bestWave = 0 }
end
DataService.newProfile = newProfile

local function defaultData()
	local d = {
		v = 1,
		coins = 300,
		profiles = { newProfile("โปรไฟล์ 1") },
		active = 1,
		pets = {},
		petEquipped = nil,
		maps = { Stage = true },
		mapSelected = "Stage",
		pendingRareItems = 0,
		listings = {}, -- market listings I created: [listingId] = pet
		stats = { runs = 0, bestWave = 0, kills = 0 },
		receipts = {},
		magnet = { range = 0, speed = 0 },
	}
	d.collection = { ["1_ghost"] = os.time() }
	d.petEquipped = newPet(d, 1, "ghost") -- everyone starts with a tier-1 pet
	return d
end

local function reconcile(d)
	local def = defaultData()
	for k, v in pairs(def) do
		if d[k] == nil then d[k] = v end
	end
	if #d.profiles == 0 then d.profiles = { newProfile("โปรไฟล์ 1") } end
	d.active = math.clamp(d.active or 1, 1, #d.profiles)
	d.collection = d.collection or {}
	for _, pet in pairs(d.pets) do
		pet.form = Pets.FormInfo[pet.form or ""] and pet.form or "ghost"
		d.collection[Pets.collectKey(pet.tier, pet.form)] = d.collection[Pets.collectKey(pet.tier, pet.form)] or os.time()
	end
	return d
end

function DataService.get(player)
	return DataService.cache[player]
end

function DataService.profile(player)
	local d = DataService.cache[player]
	return d and d.profiles[d.active]
end

function DataService.load(player)
	-- Studio test safety: with workspace attribute StudioNoSave = true, playtests never write the real save
	if game:GetService("RunService"):IsStudio() and workspace:GetAttribute("StudioNoSave") then DataService.noSave[player] = true end
	local data
	if store then
		local success, result = pcall(function()
			return store:GetAsync("u_" .. player.UserId)
		end)
		if success then
			data = result
		else
			warn("[Data] load failed, using temp data (will not save):", result)
			DataService.noSave[player] = true
		end
	end
	data = reconcile(data or defaultData())
	DataService.cache[player] = data
	DataService.onLoaded:Fire(player, data)
	return data
end

function DataService.save(player)
	local data = DataService.cache[player]
	if not (data and store) or DataService.noSave[player] then return end
	local success, err = pcall(function()
		store:UpdateAsync("u_" .. player.UserId, function()
			return data
		end)
	end)
	if not success then warn("[Data] save failed:", err) end
end

---------------------------------------------------------------- currency / progression helpers
function DataService.addCoins(player, n)
	local d = DataService.cache[player]
	if not d then return false end
	if d.coins + n < 0 then return false end
	d.coins += n
	return true
end

function DataService.addAccountXP(player, xp)
	local p = DataService.profile(player)
	if not p then return 0 end
	p.xp += xp
	local ups = 0
	while p.xp >= Meta.accountXpForLevel(p.level) do
		p.xp -= Meta.accountXpForLevel(p.level)
		p.level += 1
		ups += 1
	end
	return ups
end

function DataService.talentPointsFree(profile)
	local spent = 0
	for _, n in pairs(profile.talents) do spent += n end
	return (profile.level - 1) - spent
end

-- Hamster Pass state for the current season (resets when the month changes)
function DataService.hpass(d)
	local season = Meta.hpassSeason()
	if not d.hpass or d.hpass.season ~= season then
		d.hpass = { season = season, xp = 0, premium = false, free = {}, prem = {} }
	end
	return d.hpass
end
function DataService.hpassLevel(hp)
	return math.min(Meta.HamsterPass.TIERS, math.floor(hp.xp / Meta.HamsterPass.XP_PER_TIER))
end
function DataService.addPassXP(d, xp)
	local hp = DataService.hpass(d)
	local before = DataService.hpassLevel(hp)
	hp.xp += math.max(0, math.floor(xp))
	return DataService.hpassLevel(hp) - before
end

function DataService.addPetXP(pet, xp)
	if pet.level >= Pets.MAX_LEVEL then return 0 end
	pet.xp += xp
	local ups = 0
	while pet.level < Pets.MAX_LEVEL and pet.xp >= Pets.xpForLevel(pet.level) do
		pet.xp -= Pets.xpForLevel(pet.level)
		pet.level += 1
		ups += 1
	end
	return ups
end

---------------------------------------------------------------- mailbox (gifts + market payouts, works offline)
function DataService.sendMail(userId, mail)
	if not mailStore then return false, "ระบบส่งของต้องเปิด API Services" end
	local success, err = pcall(function()
		mailStore:UpdateAsync("m_" .. userId, function(list)
			list = list or {}
			if #list >= 100 then return nil end
			table.insert(list, mail)
			return list
		end)
	end)
	return success, err
end

function DataService.claimMail(player)
	if not mailStore then return {} end
	local taken = {}
	pcall(function()
		mailStore:UpdateAsync("m_" .. player.UserId, function(list)
			taken = list or {}
			return {}
		end)
	end)
	local d = DataService.cache[player]
	if not d then return {} end
	for _, mail in ipairs(taken) do
		if mail.kind == "pet" then
			local uid = newPet(d, mail.tier, mail.form or "ghost")
			d.pets[uid].level = mail.level or 1
			d.pets[uid].stars = mail.stars
		elseif mail.kind == "invite" then
			d.invites = d.invites or { count = 0, claimed = {} }
			d.invites.count += 1
		elseif mail.kind == "coins" then
			d.coins += mail.amount
			if mail.listing then d.listings[mail.listing] = nil end
		end
	end
	return taken
end

---------------------------------------------------------------- lifecycle
Players.PlayerRemoving:Connect(function(player)
	DataService.save(player)
	DataService.cache[player] = nil
	DataService.noSave[player] = nil
end)

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(DataService.save, player)
	end
	task.wait(3)
end)

task.spawn(function()
	while true do
		task.wait(120)
		for player in pairs(DataService.cache) do
			task.spawn(DataService.save, player)
		end
	end
end)

return DataService
