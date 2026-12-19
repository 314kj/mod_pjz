-- Robux purchases: developer products (ProcessReceipt) and game passes.
-- Product/pass ids live in Shared/Meta.Products. While an id is 0, Studio grants it for free (testing only).
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Meta = require(ReplicatedStorage.Shared.Meta)
local DataService = require(script.Parent.DataService)
local RunManager = require(script.Parent.RunManager)
local PetService = require(script.Parent.PetService)

local Monetization = {}
Monetization.onGranted = nil -- function(player, text)
local passCache = {} -- [player] = {VIP=bool,...}
local policyCache = {}
local function refreshRunPerks(player)
	local run = RunManager.byPlayer[player]
	local ps = run and run.players[player]
	if ps and RunManager.applyMagnet then RunManager.applyMagnet(ps) end
end

local keyById = {}
for key, p in pairs(Meta.Products) do
	if p.id ~= 0 then keyById[p.id] = key end
end

function Monetization.ownsPass(player, key)
	local p = Meta.Products[key]
	if not p or p.kind ~= "pass" then return false end
	passCache[player] = passCache[player] or {}
	if p.id == 0 then return passCache[player][key] == true end -- only true after a Studio test purchase
	if passCache[player][key] == nil then
		local ok, owns = pcall(function() return MarketplaceService:UserOwnsGamePassAsync(player.UserId, p.id) end)
		passCache[player][key] = ok and owns or false
	end
	return passCache[player][key]
end

function Monetization.paidRandomAllowed(player)
	if policyCache[player] == nil then
		local ok, info = pcall(function() return PolicyService:GetPolicyInfoForPlayerAsync(player) end)
		policyCache[player] = not (ok and info and info.ArePaidRandomItemsRestricted)
	end
	return policyCache[player]
end

RunManager.isVIP = function(player) return Monetization.ownsPass(player, "VIP") end
RunManager.hasAutoMagnet = function(player) return Monetization.ownsPass(player, "AutoMagnet") end

---------------------------------------------------------------- monthly subscription (Spark Pass)
local subCache = {}
function Monetization.isSubscriber(player)
	if subCache[player] ~= nil then return subCache[player] end
	local id = Meta.Subscription.id
	if id == "" then return false end
	local ok, status = pcall(function() return MarketplaceService:GetUserSubscriptionStatusAsync(player, id) end)
	subCache[player] = ok and status and status.IsSubscribed or false
	return subCache[player]
end
RunManager.isSub = function(player) return Monetization.isSubscriber(player) end

function Monetization.buySubscription(player)
	local id = Meta.Subscription.id
	if id == "" then
		if RunService:IsStudio() then
			subCache[player] = true
			if Monetization.onGranted then Monetization.onGranted(player, "[ทดสอบ Studio] สมัคร Spark Pass แล้ว 🌈") end
			return true
		end
		return false, "ยังไม่เปิดสมัคร"
	end
	pcall(function() MarketplaceService:PromptSubscriptionPurchase(player, id) end)
	return true
end

pcall(function()
	Players.UserSubscriptionStatusChanged:Connect(function(player, subId)
		if subId == Meta.Subscription.id then
			subCache[player] = nil
			if Monetization.onGranted then Monetization.onGranted(player, "ขอบคุณที่สมัคร Spark Pass! 🌈") end
		end
	end)
end)

local function grant(player, key)
	local p = Meta.Products[key]
	local d = DataService.get(player)
	if not (p and d) then return false end
	local g = p.grant or {}
	local text = "ได้รับ " .. p.name
	if g.rareItems then
		d.pendingRareItems += g.rareItems
		text = "แพ็กไอเท็มแรร์ x" .. g.rareItems .. " จะสุ่มให้ตอนเริ่มรอบถัดไป!"
	end
	if g.coins then d.coins += g.coins end
	if g.seeds then
		if not RunManager.addSeeds(player, g.seeds) then
			d.coins += 300 -- bought outside a run: refund as coins
			text = "ไม่ได้อยู่ในรอบเล่น เลยได้ 300 เหรียญแทน"
		else
			text = "ได้เมล็ด +" .. g.seeds .. " แล้ว!"
		end
	end
	if g.map then d.maps[g.map] = true end
	if g.pet then
		DataService.newPet(d, g.pet.tier, g.pet.form)
		text = "ได้ " .. p.name .. "! เหรียญ +" .. (g.coins or 0) .. " และสัตว์เลี้ยงขั้น " .. g.pet.tier
	end
	if p.oneTime then
		d.oneTime = d.oneTime or {}
		d.oneTime[key] = os.time()
	end
	if g.hpass then
		DataService.hpass(d).premium = true
		text = "ปลดล็อก Hamster Pass พรีเมียมแล้ว! 🐹✨ รับของรางวัลได้เลย"
	end
	if g.egg then
		local ok, msg = PetService.hatch(player, g.egg)
		if ok then text = msg end
	end
	if g.revive then
		if not RunManager.revive(player) then
			d.coins += 300 -- revive bought too late: refund as coins
			text = "หมดเวลาฟื้น เลยได้ 300 เหรียญแทน"
		end
	end
	if Monetization.onGranted then Monetization.onGranted(player, text) end
	return true
end

MarketplaceService.ProcessReceipt = function(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local key = keyById[info.ProductId]
	if not (player and key) then return Enum.ProductPurchaseDecision.NotProcessedYet end
	local d = DataService.get(player)
	if not d then return Enum.ProductPurchaseDecision.NotProcessedYet end
	if d.receipts[info.PurchaseId] then return Enum.ProductPurchaseDecision.PurchaseGranted end
	if Meta.Products[key].grant and Meta.Products[key].grant.egg and not Monetization.paidRandomAllowed(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	grant(player, key)
	d.receipts[info.PurchaseId] = os.time()
	-- keep the receipt list small
	local n = 0
	for _ in pairs(d.receipts) do n += 1 end
	if n > 200 then
		local oldestK, oldestT
		for k, t in pairs(d.receipts) do if not oldestT or t < oldestT then oldestK, oldestT = k, t end end
		d.receipts[oldestK] = nil
	end
	DataService.save(player)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, bought)
	if bought and passCache[player] then
		for key, p in pairs(Meta.Products) do
			if p.id == passId then passCache[player][key] = true end
		end
		refreshRunPerks(player)
		if Monetization.onGranted then Monetization.onGranted(player, "ขอบคุณที่สนับสนุน! ★") end
	end
end)

function Monetization.buy(player, key)
	local p = Meta.Products[key]
	if not p then return false end
	if p.grant and p.grant.hpass then
		local d = DataService.get(player)
		if d and DataService.hpass(d).premium then return false, "มี Hamster Pass พรีเมียมของซีซั่นนี้แล้ว" end
	end
	if p.grant and (p.grant.egg or p.grant.rareItems) and not Monetization.paidRandomAllowed(player) then
		return false, "ไอเท็มสุ่มแบบเติมเงินไม่เปิดในประเทศของคุณ"
	end
	if p.oneTime then
		local d = DataService.get(player)
		if d and d.oneTime and d.oneTime[key] then return false, "ซื้อไปแล้ว (ซื้อได้ครั้งเดียว)" end
	end
	if p.id == 0 then
		if RunService:IsStudio() then
			if p.kind == "pass" then
				passCache[player] = passCache[player] or {}
				passCache[player][key] = true
				refreshRunPerks(player)
				if Monetization.onGranted then Monetization.onGranted(player, "[ทดสอบ Studio] ได้ " .. p.name) end
				return true
			end
			grant(player, key)
			return true, "[ทดสอบ Studio] ซื้อฟรี"
		end
		return false, "ยังไม่เปิดขาย"
	end
	if p.kind == "pass" then
		MarketplaceService:PromptGamePassPurchase(player, p.id)
	else
		MarketplaceService:PromptProductPurchase(player, p.id)
	end
	return true
end

Players.PlayerRemoving:Connect(function(player)
	subCache[player] = nil
	passCache[player] = nil
	policyCache[player] = nil
end)

return Monetization
