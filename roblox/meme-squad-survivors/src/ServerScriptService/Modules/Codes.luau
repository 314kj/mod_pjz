-- Redeem codes. Lives on the server only, so players can't read the codes from the client.
-- maxUses = how many players can redeem it in total (tracked in a DataStore; nil = unlimited).
-- Each player can redeem a code once (saved in their data).
local DataStoreService = game:GetService("DataStoreService")

local Codes = {}

Codes.LIST = {
	EEREGG100 = {
		label = "โค้ดไข่ 100 ฟอง",
		reward = { eggs = { egg = "Shiny", n = 100 } },
	},
	CFOASH1MM = {
		label = "โค้ดเงินล้าน",
		reward = { coins = 1000000 },
	},
	SQUISHYKI5632 = {
		maxUses = 5, -- gift for up to 5 friends (once each)
		label = "ของขวัญจาก Pie",
		reward = { hpass = true, allMaps = true, coins = 10000, eggs = { egg = "Shiny", n = 10 } },
	},
}

local store
pcall(function() store = DataStoreService:GetDataStore("MSS_Codes_v1") end)

-- reserve one global use; returns true if allowed
function Codes.reserve(code, userId)
	local def = Codes.LIST[code]
	if not def or not def.maxUses then return true end
	if not store then return true end -- no DataStore (Studio without API access): per-player limit only
	local allowed = false
	local ok = pcall(function()
		store:UpdateAsync("c_" .. code, function(old)
			old = old or { uses = 0, by = {} }
			if old.by[tostring(userId)] then allowed = true return nil end
			if old.uses >= def.maxUses then allowed = false return nil end
			old.uses += 1
			old.by[tostring(userId)] = os.time()
			allowed = true
			return old
		end)
	end)
	if not ok then return true end -- DataStore down / Studio: don't block, per-player limit still applies
	return allowed
end

return Codes
