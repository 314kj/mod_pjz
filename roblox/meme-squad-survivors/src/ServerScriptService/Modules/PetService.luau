-- Pets outside runs: equip, feed (level up), fuse 3 -> next tier, hatch eggs, gift, market.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MemoryStoreService = game:GetService("MemoryStoreService")
local HttpService = game:GetService("HttpService")

local Pets = require(ReplicatedStorage.Shared.Pets)
local DataService = require(script.Parent.DataService)
local RunManager = require(script.Parent.RunManager)

local PetService = {}
PetService.onChanged = nil -- function(player) set by Main

local market
pcall(function() market = MemoryStoreService:GetSortedMap("MSS_PetMarket_v1") end)
local LISTING_TTL = 6 * 24 * 3600
local MAX_LISTINGS = 5

local function inRun(player) return RunManager.byPlayer[player] ~= nil end

function PetService.feedCost(pet)
	return math.floor(20 + pet.tier * 15 + pet.level * 4)
end

PetService.MAX_PETS = 500

-- hatch several eggs in one go; returns how many hatched and the best pet
function PetService.hatchMany(player, eggId, n)
	n = math.clamp(math.floor(tonumber(n) or 1), 1, 100)
	local got, best = 0, nil
	for _ = 1, n do
		local ok, _, res = PetService.hatch(player, eggId)
		if not ok then break end
		got += 1
		if not best or res.tier > best.tier then best = res end
	end
	return got, best
end

function PetService.hatch(player, eggId)
	local d = DataService.get(player)
	local free = false
	if type(eggId) == "string" and eggId:sub(-4) == "Free" then
		eggId = eggId:sub(1, -5)
		free = true
	end
	local egg = Pets.Eggs[eggId]
	if not (d and egg) then return false end
	local count = 0
	for _ in pairs(d.pets) do count += 1 end
	if count >= PetService.MAX_PETS then return false, "สัตว์เลี้ยงเต็ม (" .. PetService.MAX_PETS .. ") รวมร่างหรือขายก่อน" end
	if egg.currency == "Coins" and not free then
		if d.coins < egg.price then return false, "เหรียญไม่พอ" end
		d.coins -= egg.price
	end
	d.pity = d.pity or {}
	local tier = Pets.rollEgg(eggId, nil, d.pity[eggId] or 0)
	d.pity[eggId] = Pets.isJackpot(eggId, tier) and 0 or (d.pity[eggId] or 0) + 1
	local uid = DataService.newPet(d, tier)
	local form = d.pets[uid].form
	return true, "ได้ " .. Pets.nameOf(tier, form) .. "!", { uid = uid, tier = tier, form = form }
end

function PetService.action(player, action, arg)
	local d = DataService.get(player)
	if not d then return false end
	if action == "equip" then
		if inRun(player) then return false, "เปลี่ยนสัตว์เลี้ยงได้ในล็อบบี้" end
		if not d.pets[arg] then return false end
		d.petEquipped = arg
		if d.pen then
			local i = table.find(d.pen.pets, arg)
			if i then table.remove(d.pen.pets, i) end
		end
		return true
	elseif action == "fav" then
		local pet = d.pets[arg]
		if not pet then return false end
		pet.fav = not pet.fav or nil
		return true, pet.fav and "ติดดาวแล้ว 🌟 (จะไม่ถูกรวมร่างอัตโนมัติ)" or "เอาดาวออกแล้ว"
	elseif action == "feed" then
		local pet = d.pets[arg]
		if not pet then return false end
		if pet.level >= Pets.MAX_LEVEL then return false, "เลเวลเต็มแล้ว" end
		local cost = PetService.feedCost(pet)
		if d.coins < cost then return false, "เหรียญไม่พอ (" .. cost .. ")" end
		d.coins -= cost
		local ups = DataService.addPetXP(pet, 25 + pet.level * 3)
		return true, ups > 0 and ("เลเวลอัป! Lv." .. pet.level) or "งั่มๆ อร่อย!"
	elseif action == "fuse" then
		-- arg = { uid1, uid2, uid3 } all same tier
		if type(arg) ~= "table" or #arg ~= Pets.FUSE_COUNT then return false, "เลือก 3 ตัว" end
		local tier
		local seen = {}
		for _, uid in ipairs(arg) do
			local pet = d.pets[uid]
			if not pet or seen[uid] then return false, "เลือกไม่ถูก" end
			seen[uid] = true
			tier = tier or pet.tier
			if pet.tier ~= tier then return false, "ต้องเป็นขั้นเดียวกันทั้ง 3 ตัว" end
		end
		if tier >= Pets.COUNT then return false, "ขั้นสูงสุดแล้ว" end
		local bestLevel = 1
		for _, uid in ipairs(arg) do
			bestLevel = math.max(bestLevel, d.pets[uid].level)
			d.pets[uid] = nil
			if d.petEquipped == uid then d.petEquipped = nil end
		end
		local uid = DataService.newPet(d, tier + 1)
		d.pets[uid].level = math.max(1, math.floor(bestLevel / 2))
		if not d.petEquipped then d.petEquipped = uid end
		return true, "รวมร่างได้ " .. Pets.nameOf(tier + 1, d.pets[uid].form) .. "!", { uid = uid, tier = tier + 1, form = d.pets[uid].form }
	elseif action == "fuseAll" then
		-- fuse every full set of 3 same-tier pets, lowest tiers first, repeating as new pets appear.
		-- The equipped pet is never used as fuel.
		local fused, best = 0, nil
		for tier = 1, Pets.COUNT - 1 do
			while true do
				local group = {}
				for uid, pet in pairs(d.pets) do
					if pet.tier == tier and uid ~= d.petEquipped and not pet.fav then table.insert(group, { uid = uid, pet = pet }) end
				end
				if #group < Pets.FUSE_COUNT then break end
				table.sort(group, function(a, b) return a.pet.level < b.pet.level end)
				local bestLevel = 1
				for i = 1, Pets.FUSE_COUNT do
					bestLevel = math.max(bestLevel, group[i].pet.level)
					d.pets[group[i].uid] = nil
				end
				local uid = DataService.newPet(d, tier + 1)
				d.pets[uid].level = math.max(1, math.floor(bestLevel / 2))
				fused += 1
				best = math.max(best or 0, tier + 1)
			end
		end
		if fused == 0 then return false, "ยังไม่มีชุด 3 ตัวขั้นเดียวกัน" end
		return true, "รวมร่างไป " .. fused .. " ครั้ง! ได้สูงสุดขั้น " .. best, { best = best, fused = fused }
	elseif action == "hatch" then
		if arg == "Star" then return false, "ไข่ดาวซื้อผ่านร้านเติมเงิน" end
		return PetService.hatch(player, arg)
	elseif action == "hatchMany" then
		-- arg = { egg = "Basic"/"Shiny", n = 10/100 }
		if type(arg) ~= "table" or arg.egg == "Star" or not Pets.Eggs[arg.egg or ""] then return false end
		local n = (arg.n == 100) and 100 or 10
		local got, best = PetService.hatchMany(player, arg.egg, n)
		if got == 0 then return false, "เหรียญไม่พอหรือสัตว์เลี้ยงเต็ม" end
		return true, "ฟักไข่ " .. got .. " ฟอง! ตัวเทพสุด: " .. Pets.nameOf(best.tier, best.form) .. " (ขั้น " .. best.tier .. ")", { got = got, tier = best.tier, form = best.form }
	elseif action == "gift" then
		-- arg = { uid = , to = username }
		local pet = d.pets[arg.uid]
		if not pet then return false end
		local targetName = tostring(arg.to or "")
		local target = Players:FindFirstChild(targetName)
		if not target then
			for _, p in ipairs(Players:GetPlayers()) do
				if p.DisplayName:lower() == targetName:lower() then target = p end
			end
		end
		if target == player then return false, "ส่งให้ตัวเองไม่ได้" end
		if target and DataService.get(target) then
			local td = DataService.get(target)
			d.pets[arg.uid] = nil
			if d.petEquipped == arg.uid then d.petEquipped = nil end
			local nu = DataService.newPet(td, pet.tier, Pets.formOf(pet))
			td.pets[nu].level = pet.level
			td.pets[nu].stars = pet.stars
			if PetService.onChanged then PetService.onChanged(target, player.DisplayName .. " ส่ง " .. Pets.nameOf(pet.tier, Pets.formOf(pet)) .. " ให้คุณ! 🎁") end
			return true, "ส่งให้ " .. target.DisplayName .. " แล้ว"
		end
		local ok, userId = pcall(function() return Players:GetUserIdFromNameAsync(targetName) end)
		if not ok or not userId then return false, "ไม่พบผู้เล่นชื่อนี้" end
		d.pets[arg.uid] = nil
		if d.petEquipped == arg.uid then d.petEquipped = nil end
		local sent, err = DataService.sendMail(userId, { kind = "pet", tier = pet.tier, level = pet.level, form = Pets.formOf(pet), stars = pet.stars, from = player.DisplayName })
		if not sent then
			d.pets[arg.uid] = pet -- give it back
			return false, tostring(err)
		end
		return true, "ส่งไปที่กล่องจดหมายของ " .. targetName .. " แล้ว"
	elseif action == "marketList" then
		if not market then return false, "ตลาดต้องเปิด API Services (เผยแพร่เกมก่อน)" end
		local pet = d.pets[arg.uid]
		local price = math.floor(tonumber(arg.price) or 0)
		if not pet then return false end
		if price < 10 or price > 10000000 then return false, "ราคา 10 - 10,000,000" end
		local n = 0
		for _ in pairs(d.listings) do n += 1 end
		if n >= MAX_LISTINGS then return false, "ลงขายได้สูงสุด " .. MAX_LISTINGS .. " ตัว" end
		local id = HttpService:GenerateGUID(false):sub(1, 12)
		local listing = { seller = player.UserId, sellerName = player.DisplayName, tier = pet.tier, level = pet.level, form = Pets.formOf(pet), price = price, t = os.time() }
		local ok, err = pcall(function() market:SetAsync(id, listing, LISTING_TTL, price) end)
		if not ok then return false, "ลงขายไม่สำเร็จ: " .. tostring(err) end
		d.pets[arg.uid] = nil
		if d.petEquipped == arg.uid then d.petEquipped = nil end
		d.listings[id] = { tier = pet.tier, level = pet.level, form = Pets.formOf(pet), price = price, t = os.time() }
		return true, "ลงขายแล้ว"
	elseif action == "marketCancel" then
		local mine = d.listings[arg]
		if not (market and mine) then return false end
		local got
		local ok = pcall(function()
			market:UpdateAsync(arg, function(old)
				if old and not old.sold and old.seller == player.UserId then
					got = old
					old.sold = "cancel"
					return old
				end
				return nil
			end, 60)
		end)
		if ok and got then
			pcall(function() market:RemoveAsync(arg) end)
			d.listings[arg] = nil
			local uid = DataService.newPet(d, got.tier, got.form or "ghost")
			d.pets[uid].level = got.level
			return true, "ยกเลิกการขายแล้ว"
		end
		return false, "ขายไปแล้วหรือหมดอายุ"
	elseif action == "marketBrowse" then
		if not market then return true, nil, { listings = {}, offline = true } end
		local items = {}
		local ok, res = pcall(function() return market:GetRangeAsync(Enum.SortDirection.Ascending, 60) end)
		if ok then
			for _, entry in ipairs(res) do
				local v = entry.value
				if not v.sold then
					table.insert(items, { id = entry.key, tier = v.tier, level = v.level, form = v.form or "ghost", price = v.price, seller = v.sellerName, mine = v.seller == player.UserId })
				end
			end
		end
		return true, nil, { listings = items }
	elseif action == "marketBuy" then
		if not market then return false, "ตลาดปิดอยู่" end
		local listing
		local ok = pcall(function()
			market:UpdateAsync(arg, function(old)
				if old and not old.sold and old.seller ~= player.UserId and d.coins >= old.price then
					listing = old
					old.sold = player.UserId
					return old
				end
				return nil
			end, 300)
		end)
		if not (ok and listing) then return false, "ซื้อไม่ได้ (ขายไปแล้ว หรือเหรียญไม่พอ)" end
		d.coins -= listing.price
		pcall(function() market:RemoveAsync(arg) end)
		local uid = DataService.newPet(d, listing.tier, listing.form or "ghost")
		d.pets[uid].level = listing.level
		-- pay the seller (5% market fee)
		local payout = math.floor(listing.price * 0.95)
		local seller = Players:GetPlayerByUserId(listing.seller)
		if seller and DataService.get(seller) then
			local sd = DataService.get(seller)
			sd.coins += payout
			sd.listings[arg] = nil
			if PetService.onChanged then PetService.onChanged(seller, "ขาย " .. Pets.nameOf(listing.tier, listing.form) .. " ได้ " .. payout .. " เหรียญ!") end
		else
			DataService.sendMail(listing.seller, { kind = "coins", amount = payout, listing = arg })
		end
		return true, "ซื้อ " .. Pets.nameOf(listing.tier, listing.form) .. " แล้ว!"
	end
	return false
end

-- on join: return pets from listings that expired without selling
function PetService.reconcileListings(player)
	local d = DataService.get(player)
	if not (d and market) then return end
	for id, l in pairs(d.listings) do
		local ok, v = pcall(function() return market:GetAsync(id) end)
		if ok and v == nil and os.time() - (l.t or 0) > LISTING_TTL then
			d.listings[id] = nil
			local uid = DataService.newPet(d, l.tier)
			d.pets[uid].level = l.level
		end
	end
end

return PetService
