-- Short number format for UI: 1234 -> 1.23K, 2500000 -> 2.5M, then B and T.
local Num = {}

local UNITS = { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }

function Num.short(n)
	n = tonumber(n) or 0
	local sign = n < 0 and "-" or ""
	local a = math.abs(n)
	if a < 1000 then return sign .. tostring(math.floor(a)) end
	for _, u in ipairs(UNITS) do
		if a >= u[1] then
			local v = a / u[1]
			local s = v >= 100 and string.format("%d", math.floor(v)) or (v >= 10 and string.format("%.1f", math.floor(v * 10) / 10) or string.format("%.2f", math.floor(v * 100) / 100))
			if s:find("%.") then s = s:gsub("0+$", ""):gsub("%.$", "") end -- 1.50 -> 1.5, but 100 stays 100
			return sign .. s .. u[2]
		end
	end
	return sign .. tostring(math.floor(a))
end

return Num
