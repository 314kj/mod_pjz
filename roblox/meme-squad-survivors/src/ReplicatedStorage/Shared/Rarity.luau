-- Rarity tiers and the roll that uses Sanity (สติ).
local Rarity = {}

Rarity.Tiers = {
	{ id = 1, name = "ธรรมดา", en = "Basic", color = Color3.fromRGB(200, 205, 230), glow = Color3.fromRGB(140, 150, 200), stars = 1 },
	{ id = 2, name = "หายาก", en = "Rare", color = Color3.fromRGB(80, 220, 255), glow = Color3.fromRGB(0, 160, 255), stars = 2 },
	{ id = 3, name = "มหากาพย์", en = "Epic", color = Color3.fromRGB(255, 90, 230), glow = Color3.fromRGB(190, 40, 255), stars = 3 },
	{ id = 4, name = "ตำนาน", en = "Legendary", color = Color3.fromRGB(255, 210, 80), glow = Color3.fromRGB(255, 140, 0), stars = 4 },
}

Rarity.PriceMult = { 1, 2.2, 4, 7 }
Rarity.StatMult = { 1, 1.8, 2.8, 4.2 }

-- chance of each tier on a given wave with a given Sanity
function Rarity.chances(wave, sanity)
	local boost = 1 + math.max(sanity, -50) / 100
	local p4 = math.clamp((wave - 8) * 0.008, 0, 0.12) * boost
	local p3 = math.clamp((wave - 3) * 0.02, 0, 0.30) * boost
	local p2 = math.clamp(wave * 0.06, 0, 0.60) * boost
	return { math.max(0, 1 - p2 - p3 - p4), p2, p3, p4 }
end

function Rarity.roll(wave, sanity, rng, minTier)
	rng = rng or Random.new()
	local c = Rarity.chances(wave, sanity)
	local r = rng:NextNumber()
	local tier = 1
	if r < c[4] then
		tier = 4
	elseif r < c[4] + c[3] then
		tier = 3
	elseif r < c[4] + c[3] + c[2] then
		tier = 2
	end
	return math.max(tier, minTier or 1)
end

return Rarity
