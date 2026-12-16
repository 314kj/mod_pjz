-- Meme Squad Survivors: all tuning numbers in one place.
local Config = {}

Config.ARENA_SIZE = 160 -- studs, square
Config.LOBBY_TIME = 10 -- seconds before wave 1
Config.SHOP_TIME = 20 -- seconds between waves
Config.MAX_WEAPONS = 6
Config.MAX_ENEMIES = 120
Config.SHOP_SLOTS = 4
Config.REROLL_BASE = 2

function Config.waveDuration(wave)
	return math.min(20 + wave * 5, 60)
end

function Config.spawnInterval(wave)
	return math.max(1.6 - wave * 0.1, 0.35)
end

-- enemy stats scale with the wave
function Config.enemyScale(wave)
	return 1 + (wave - 1) * 0.25
end

Config.Enemies = {
	LagSpike = { name = "Lag Spike", hp = 8, speed = 10, damage = 5, xp = 1, coins = 1, size = 3, color = Color3.fromRGB(255, 80, 80) },
	ToxicChat = { name = "Toxic Chat", hp = 18, speed = 7, damage = 8, xp = 2, coins = 2, size = 4, color = Color3.fromRGB(120, 220, 60) },
	Clickbait = { name = "Clickbait", hp = 6, speed = 16, damage = 4, xp = 1, coins = 1, size = 2.5, color = Color3.fromRGB(255, 200, 0) },
	AdPopup = { name = "Ad Popup", hp = 45, speed = 5, damage = 14, xp = 5, coins = 4, size = 6, color = Color3.fromRGB(160, 90, 255) },
	BanHammer = { name = "Ban Hammer (BOSS)", hp = 600, speed = 6, damage = 25, xp = 50, coins = 40, size = 10, color = Color3.fromRGB(30, 30, 30) },
}

-- which enemies can appear from which wave (weight table)
function Config.enemyPool(wave)
	local pool = { { "LagSpike", 10 } }
	if wave >= 2 then table.insert(pool, { "Clickbait", 6 }) end
	if wave >= 3 then table.insert(pool, { "ToxicChat", 5 }) end
	if wave >= 5 then table.insert(pool, { "AdPopup", 2 }) end
	return pool
end

function Config.isBossWave(wave)
	return wave % 5 == 0
end

-- kind: "shot" = single target, "spread" = several targets, "aura" = hits all in radius, "bomb" = AoE at target
Config.Weapons = {
	MicBlaster = { name = "Mic Blaster", kind = "shot", damage = 6, cooldown = 0.6, range = 45, price = 0, color = Color3.fromRGB(0, 200, 255), desc = "ยิงเป้าที่ใกล้สุด" },
	ConfettiCannon = { name = "Confetti Cannon", kind = "spread", damage = 4, cooldown = 1.0, range = 35, targets = 3, price = 12, color = Color3.fromRGB(255, 120, 200), desc = "ยิงทีละ 3 เป้า" },
	RingLight = { name = "Ring Light", kind = "aura", damage = 3, cooldown = 0.5, range = 12, price = 15, color = Color3.fromRGB(255, 255, 180), desc = "แสงแรงทำดาเมจรอบตัว" },
	LikeBomb = { name = "Like Bomb", kind = "bomb", damage = 14, cooldown = 2.2, range = 50, radius = 10, price = 20, color = Color3.fromRGB(255, 60, 60), desc = "ระเบิดหัวใจเป็นวง" },
	HypeHorn = { name = "Hype Horn", kind = "spread", damage = 9, cooldown = 1.6, range = 25, targets = 5, price = 25, color = Color3.fromRGB(255, 170, 0), desc = "เสียงดังโดน 5 เป้า" },
}

-- stat upgrades sold in the shop
Config.Upgrades = {
	MaxHP = { name = "+20 Max HP", stat = "MaxHP", amount = 20, price = 8, desc = "เลือดเยอะขึ้น" },
	Speed = { name = "+3 Speed", stat = "Speed", amount = 3, price = 8, desc = "วิ่งเร็วขึ้น" },
	Damage = { name = "+15% Damage", stat = "DamageMult", amount = 0.15, price = 10, desc = "ทุกอาวุธแรงขึ้น" },
	AttackSpeed = { name = "+10% Attack Speed", stat = "AttackSpeedMult", amount = 0.10, price = 10, desc = "ยิงถี่ขึ้น" },
	Pickup = { name = "+6 Pickup Range", stat = "PickupRange", amount = 6, price = 6, desc = "ดูดเหรียญไกลขึ้น" },
	Regen = { name = "+1 HP/s Regen", stat = "Regen", amount = 1, price = 12, desc = "ฟื้นเลือดเอง" },
}

Config.BaseStats = {
	MaxHP = 100,
	Speed = 16,
	DamageMult = 1,
	AttackSpeedMult = 1,
	PickupRange = 10,
	Regen = 0,
}

-- level-up gives a free random upgrade; XP needed per level
function Config.xpForLevel(level)
	return 5 + level * 5
end

return Config
