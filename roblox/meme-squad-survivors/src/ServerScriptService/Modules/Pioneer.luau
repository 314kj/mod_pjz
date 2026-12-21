-- First-500-players reward ("ผู้เล่นรุ่นบุกเบิก").
-- A global counter in a DataStore hands out numbers 1..LIMIT with UpdateAsync, so two servers can never
-- give out the same number. The counter also remembers which user got which number, so a player whose
-- reward was lost (server crash before their save) gets the same number back instead of a new one.
-- Each player is paid once (data.pioneer); the client shows the popup until it reports "seen".
--
-- Studio safety: playtests use a separate counter key, so testing never uses up real numbers.
-- (Player saves in Studio are protected by workspace attribute StudioNoSave, see DataService.load.)
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Meta = require(ReplicatedStorage.Shared.Meta)
local Pets = require(ReplicatedStorage.Shared.Pets)

local Pioneer = {}
Pioneer.LIMIT = 500
Pioneer.EGG = "Shiny" -- egg type for the 100 free eggs
Pioneer.EGGS = 100
Pioneer.COINS = 100000
Pioneer.ALL_MAPS_COINS = 25000 -- paid instead of a map when the player already owns every map
Pioneer.DataService = nil -- set by Main
Pioneer.PetService = nil -- set by Main

local KEY = RunService:IsStudio() and "pioneers_studio_test" or "pioneers"
local store
pcall(function() store = DataStoreService:GetDataStore("MSS_Pioneer_v1") end)
local full = false -- cached once the counter is past LIMIT, so later joins skip the DataStore call

-- reserve (or look up) this user's number. Returns n, or nil when full / DataStore unavailable.
function Pioneer.reserve(userId)
	if full or not store then return nil end
	local n
	local ok, err = pcall(function()
		store:UpdateAsync(KEY, function(old)
			old = old or { count = 0, by = {} }
			local mine = old.by[tostring(userId)]
			if mine then n = mine return nil end -- already has a number: no write
			if old.count >= Pioneer.LIMIT then n = nil return nil end
			old.count += 1
			old.by[tostring(userId)] = old.count
			n = old.count
			return old
		end)
	end)
	if not ok then
		warn("[Pioneer] counter failed:", err)
		return nil
	end
	if not n then full = true end
	return n
end

-- the popup payload for a player who has been paid
local function payload(p)
	return {
		n = p.n, limit = Pioneer.LIMIT, eggs = p.eggs, egg = Pioneer.EGG, eggName = Pets.Eggs[Pioneer.EGG].name,
		best = p.best, coins = p.coins, map = p.map, extraCoins = p.extraCoins, allMaps = p.map == nil,
		pool = p.pool,
	}
end

-- called by the client once after it loads. Pays the reward the first time; returns the popup payload
-- while the player hasn't closed it yet, otherwise nil.
function Pioneer.claim(player)
	local DS = Pioneer.DataService
	local d = DS.get(player)
	if not d then return nil end
	if d.pioneer then
		return (not d.pioneer.seen) and payload(d.pioneer) or nil
	end
	-- a player whose save failed to load can't keep anything: try again next time they join
	if DS.noSave[player] and not RunService:IsStudio() then return nil end
	local n = Pioneer.reserve(player.UserId)
	if not n then return nil end

	local p = { n = n, at = os.time(), seen = false, coins = Pioneer.COINS, extraCoins = 0 }
	d.pioneer = p -- set before paying so a second call can't pay twice
	d.coins += Pioneer.COINS

	-- random map from the ones the player doesn't own yet
	local pool, choices = {}, {}
	for _, m in ipairs(Meta.Maps) do
		if m.price > 0 then
			table.insert(pool, m.id)
			if not d.maps[m.id] then table.insert(choices, m.id) end
		end
	end
	if #choices > 0 then
		p.map = choices[Random.new():NextInteger(1, #choices)]
		d.maps[p.map] = true
	else
		p.extraCoins += Pioneer.ALL_MAPS_COINS
		d.coins += Pioneer.ALL_MAPS_COINS
	end
	p.pool = pool -- what the reveal wheel spins through

	-- eggs hatch now; if the pet box is full the rest are paid out at the egg's coin price
	local got, best = Pioneer.PetService.hatchMany(player, Pioneer.EGG .. "Free", Pioneer.EGGS)
	p.eggs = got
	if best then p.best = { tier = best.tier, form = best.form } end
	if got < Pioneer.EGGS then
		local refund = (Pioneer.EGGS - got) * Pets.Eggs[Pioneer.EGG].price
		p.extraCoins += refund
		d.coins += refund
	end
	return payload(p)
end

function Pioneer.seen(player)
	local d = Pioneer.DataService.get(player)
	if d and d.pioneer then d.pioneer.seen = true end
end

return Pioneer
