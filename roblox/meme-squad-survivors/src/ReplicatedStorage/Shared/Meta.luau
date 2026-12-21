-- Account-level data: modes, maps, talents, profiles, monetization products.
local Meta = {}

---------------------------------------------------------------- play modes
Meta.Modes = {
	Solo = { name = "เล่นคนเดียว", xp = 1.0, enemyHP = 1.0, enemyDmg = 1.0, spawn = 1.0, maxPlayers = 1, color = Color3.fromRGB(64, 214, 236), desc = "XP 100% ศัตรูปกติ" },
	Friends = { name = "ตั้งทีม", xp = 1.5, enemyHP = 1.35, enemyDmg = 1.2, spawn = 1.25, maxPlayers = 12, color = Color3.fromRGB(255, 76, 176), desc = "XP 150% ศัตรูโหดขึ้น" },
	Public = { name = "จับคู่สาธารณะ", xp = 2.0, enemyHP = 1.8, enemyDmg = 1.45, spawn = 1.5, maxPlayers = 12, color = Color3.fromRGB(255, 196, 72), desc = "XP 200% ศัตรูโหดสุด" },
}
Meta.Modes.Endless = { name = "Endless ไร้ขอบ", xp = 1.0, enemyHP = 1.0, enemyDmg = 1.0, spawn = 1.1, maxPlayers = 1, color = Color3.fromRGB(110, 230, 140), desc = "แมพไร้ขอบ เซฟออกได้" }
Meta.ModeOrder = { "Solo", "Friends", "Public", "Endless" }

---------------------------------------------------------------- difficulty 1-10 (picked per room)
-- reaching past CLEAR_WAVE on a difficulty "clears" it and unlocks the next one
Meta.CLEAR_WAVE = 20
local DIFF_NAMES = { "ชิลๆ", "อุ่นเครื่อง", "เริ่มมันส์", "เหงื่อตก", "ใจสั่น", "โหด", "โหดมาก", "บ้าคลั่ง", "หายนะ", "นรกแฮมสเตอร์" }
-- surviving this many waves wins the run on that difficulty (Endless has no limit)
Meta.MAX_WAVES = { 50, 70, 90, 120, 150, 200, 250, 320, 400, 500 }
Meta.VICTORY_BONUS = 1.5 -- coins/XP multiplier for a won run
Meta.Difficulties = {}
for d = 1, 10 do
	Meta.Difficulties[d] = {
		level = d, name = DIFF_NAMES[d], maxWave = Meta.MAX_WAVES[d],
		hp = 0.8 + (d - 1) * 0.36, dmg = 0.8 + (d - 1) * 0.2, spawn = 0.9 + (d - 1) * 0.1, reward = 0.9 + (d - 1) * 0.25,
		color = Color3.fromRGB(64, 214, 236):Lerp(Color3.fromRGB(255, 60, 90), (d - 1) / 9),
	}
end

Meta.AFK_WAVE = 30 -- auto-play unlocks from this wave
Meta.SHOP_TIME = 60
Meta.LOBBY_COUNTDOWN = 8

function Meta.waveDuration(wave)
	return math.min(20 + wave * 3, 60)
end

---------------------------------------------------------------- maps (10 themed boards)
-- price: Coins price (0 = free). product: Robux developer product key that also unlocks it.
-- coinMult: end-of-run coins multiplier on that map (2026-12-21; each paid map pays itself back in ~25-42 runs).
Meta.Maps = {
	{ id = "Stage", coinMult = 1.00, blurb = "เวทีไอดอลแสงสี จุดเริ่มต้นของทุกแฮมสเตอร์", icon = "🎤", name = "Spark Stage", th = "เวทีคอนเสิร์ต", price = 0, floor = Color3.fromRGB(60, 30, 90), accent = Color3.fromRGB(255, 80, 200), sky = Color3.fromRGB(40, 10, 70) },
	{ id = "Candy", coinMult = 1.10, blurb = "อาณาจักรขนมหวาน พื้นลื่นเหนียวหนึบ", icon = "🍭", name = "Sugar Rush", th = "อาณาจักรขนม", price = 1500, product = "MapCandy", floor = Color3.fromRGB(255, 190, 220), accent = Color3.fromRGB(255, 90, 150), sky = Color3.fromRGB(255, 200, 230) },
	{ id = "Arcade", coinMult = 1.15, blurb = "ตู้เกมนีออน มอนกระโดดออกจากจอ", icon = "🕹", name = "Pixel Arcade", th = "ตู้เกมนีออน", price = 2500, product = "MapArcade", floor = Color3.fromRGB(15, 15, 40), accent = Color3.fromRGB(0, 255, 230), sky = Color3.fromRGB(10, 0, 40) },
	{ id = "Bedroom", coinMult = 1.20, blurb = "ห้องนอนของเล่นยักษ์ ระวังตัวต่อหล่นใส่", icon = "🧸", name = "Toy Bedroom", th = "ห้องนอนของเล่นยักษ์", price = 3500, product = "MapBedroom", floor = Color3.fromRGB(170, 200, 255), accent = Color3.fromRGB(255, 220, 90), sky = Color3.fromRGB(255, 240, 220) },
	{ id = "Kitchen", coinMult = 1.30, blurb = "ครัวชีสยักษ์ ระวังชีสกลิ้งตอนคลื่นบอส", icon = "🧀", name = "Cheese Kitchen", th = "ครัวชีสยักษ์", price = 5000, product = "MapKitchen", floor = Color3.fromRGB(240, 230, 210), accent = Color3.fromRGB(255, 200, 60), sky = Color3.fromRGB(255, 245, 225) },
	{ id = "Cloud", coinMult = 1.35, blurb = "สวนบนเมฆ เกาะลอยฟ้าเต็มไปหมด", icon = "☁", name = "Cloud Garden", th = "สวนบนเมฆ", price = 7000, product = "MapCloud", floor = Color3.fromRGB(235, 245, 255), accent = Color3.fromRGB(160, 220, 255), sky = Color3.fromRGB(180, 220, 255) },
	{ id = "Pumpkin", coinMult = 1.45, blurb = "ไร่ฟักทองผีหลอกยามค่ำคืน", icon = "🎃", name = "Spooky Patch", th = "ไร่ฟักทองผีหลอก", price = 9000, product = "MapPumpkin", floor = Color3.fromRGB(50, 35, 60), accent = Color3.fromRGB(255, 140, 30), sky = Color3.fromRGB(30, 15, 45) },
	{ id = "Frost", coinMult = 1.55, blurb = "ลานน้ำแข็งดิสโก้ ลื่นแต่มันส์", icon = "❄", name = "Frozen Disco", th = "ลานน้ำแข็งดิสโก้", price = 12000, product = "MapFrost", floor = Color3.fromRGB(200, 235, 255), accent = Color3.fromRGB(120, 200, 255), sky = Color3.fromRGB(150, 190, 240) },
	{ id = "Sushi", coinMult = 1.65, blurb = "ร้านซูชิบนภูเขาไฟ ร้อนทั้งร้าน", icon = "🍣", name = "Lava Sushi Bar", th = "ร้านซูชิลาวา", price = 15000, product = "MapSushi", floor = Color3.fromRGB(60, 30, 25), accent = Color3.fromRGB(255, 90, 30), sky = Color3.fromRGB(60, 15, 10) },
	{ id = "Galaxy", coinMult = 1.80, blurb = "วงล้อแฮมสเตอร์กลางอวกาศ ด่านสุดท้าย", icon = "🌌", name = "Galaxy Wheel", th = "วงล้อกาแล็กซี", price = 20000, product = "MapGalaxy", floor = Color3.fromRGB(20, 10, 45), accent = Color3.fromRGB(180, 120, 255), sky = Color3.fromRGB(5, 0, 20) },
}
Meta.MapById = {}
for i, m in ipairs(Meta.Maps) do
	m.order = i
	Meta.MapById[m.id] = m
end

---------------------------------------------------------------- account level + talents (per profile)
Meta.MAX_PROFILES_FREE = 2
Meta.MAX_PROFILES_PASS = 5

function Meta.accountXpForLevel(level)
	return math.floor(100 + level * 60 + level ^ 1.6 * 10)
end

-- each point gives `per` of the stat, up to `max` points
Meta.Talents = {
	{ id = "Vital", name = "หัวใจแข็งแรง", stat = "MaxHP", per = 5, max = 20 },
	{ id = "Power", name = "หมัดหนัก", stat = "Damage", per = 3, max = 20 },
	{ id = "Haste", name = "มือไว", stat = "AttackSpeed", per = 3, max = 20 },
	{ id = "Guard", name = "ผิวหนา", stat = "Armor", per = 1, max = 15 },
	{ id = "Swift", name = "ขาไว", stat = "Speed", per = 2, max = 15 },
	{ id = "Calm", name = "ใจนิ่ง (สติ)", stat = "Sanity", per = 3, max = 20 },
	{ id = "Greedy", name = "มือเติบ", stat = "Harvest", per = 2, max = 20 },
	{ id = "Reach", name = "แขนยาว", stat = "Range", per = 1, max = 15 },
	{ id = "Sharp", name = "ตาแหลม", stat = "Crit", per = 1, max = 15 },
	{ id = "Heal", name = "ฟื้นตัวไว", stat = "Regen", per = 1, max = 15 },
	{ id = "Bond", name = "ผูกพันสัตว์เลี้ยง", stat = "PetPower", per = 5, max = 20 },
	{ id = "Pocket", name = "กระเป๋าเงิน", special = "startSeeds", per = 10, max = 10, desc = "+10 เมล็ดตอนเริ่มรอบ" },
}
Meta.TalentById = {}
---------------------------------------------------------------- seed magnet (account-wide, bought with coins)
-- range: how far seeds get pulled from; speed: how fast they fly to you. Upgraded separately.
Meta.Magnet = {
	range = { name = "รัศมีดูด", icon = "🧲", base = 10, per = 2, max = 10, unit = "ช่อง" },
	speed = { name = "ความเร็วดูด", icon = "💨", base = 45, per = 0.15, max = 10, unit = "%" },
}
function Meta.magnetCost(level) -- coins for the next level (level = current level)
	return math.floor(250 * (level + 1) ^ 1.7 / 50 + 0.5) * 50
end
function Meta.magnetRange(level) return Meta.Magnet.range.base + Meta.Magnet.range.per * (level or 0) end
function Meta.magnetSpeed(level) return Meta.Magnet.speed.base * (1 + Meta.Magnet.speed.per * (level or 0)) end
Meta.AUTO_MAGNET_SPEED = 90 -- AutoMagnet pass: every seed on the map flies to you at this speed (or faster with upgrades)
for _, t in ipairs(Meta.Talents) do Meta.TalentById[t.id] = t end

---------------------------------------------------------------- player card titles + frames (by account level)
Meta.Titles = {
	{ lv = 1, title = "มือใหม่หัดจับแฮม", frame = "Bronze", c1 = Color3.fromRGB(230, 150, 90), c2 = Color3.fromRGB(120, 60, 30) },
	{ lv = 5, title = "นักล่าแฮมสเตอร์", frame = "Silver", c1 = Color3.fromRGB(230, 235, 255), c2 = Color3.fromRGB(110, 120, 160) },
	{ lv = 10, title = "ไอดอลสายลุย", frame = "Gold", c1 = Color3.fromRGB(255, 220, 90), c2 = Color3.fromRGB(200, 110, 20) },
	{ lv = 20, title = "ราชาแห่งสนาม", frame = "Diamond", c1 = Color3.fromRGB(120, 240, 255), c2 = Color3.fromRGB(60, 90, 255) },
	{ lv = 35, title = "ตำนานสปาร์ค", frame = "Spark", c1 = Color3.fromRGB(255, 90, 220), c2 = Color3.fromRGB(130, 50, 255) },
	{ lv = 50, title = "เทพแฮมสเตอร์", frame = "Rainbow", c1 = Color3.fromRGB(255, 120, 120), c2 = Color3.fromRGB(120, 200, 255) },
}
function Meta.titleFor(level)
	local best = Meta.Titles[1]
	for _, t in ipairs(Meta.Titles) do
		if level >= t.lv then best = t end
	end
	return best
end

---------------------------------------------------------------- monetization
-- Fill these ids from Creator Dashboard > Monetization. 0 = not created yet.
-- In Studio, products with id 0 are granted for free so everything can be tested.
Meta.Products = {
	RarePack5 = { id = 0, kind = "product", name = "แพ็กไอเท็มแรร์ x5", robux = 49, grant = { rareItems = 5 } },
	RarePack10 = { id = 0, kind = "product", name = "แพ็กไอเท็มแรร์ x10", robux = 89, grant = { rareItems = 10 } },
	RarePack20 = { id = 0, kind = "product", name = "แพ็กไอเท็มแรร์ x20", robux = 159, grant = { rareItems = 20 } },
	CoinsS = { id = 0, kind = "product", name = "เหรียญ 2,500", robux = 49, grant = { coins = 2500 } },
	CoinsM = { id = 0, kind = "product", name = "เหรียญ 9,000", robux = 129, grant = { coins = 9000 } },
	CoinsL = { id = 0, kind = "product", name = "เหรียญ 30,000", robux = 329, grant = { coins = 30000 } },
	StarEgg = { id = 0, kind = "product", name = "ไข่ดาว", robux = 99, grant = { egg = "Star" } },
	Revive = { id = 0, kind = "product", name = "ฟื้นทั้งทีม", robux = 25, grant = { revive = true } },
	VIP = { id = 0, kind = "pass", name = "VIP (+25% เหรียญ, AFK ตั้งแต่ wave 20)", robux = 199 },
	ProfileSlots = { id = 0, kind = "pass", name = "โปรไฟล์ 5 ช่อง", robux = 99 },
	AutoMagnet = { id = 0, kind = "pass", name = "แม่เหล็กออโต้ (ดูดเมล็ดทั้งสนามตลอด)", robux = 99 },
	HamsterPass = { id = 0, kind = "product", name = "Hamster Pass พรีเมียม (ซีซั่นนี้)", robux = 299, grant = { hpass = true } },
	SeedPack = { id = 0, kind = "product", name = "เมล็ด +60 (รอบนี้)", robux = 15, grant = { seeds = 60 } },
	-- cheap one-time first purchase (no random items, so it is allowed everywhere). Create it in
	-- Creator Dashboard and put the id in IDS below; until then it only shows in Studio.
	StarterPack = { id = 0, kind = "product", name = "แพ็กเริ่มต้น", robux = 25, oneTime = true, grant = { coins = 4000, pet = { tier = 8, form = "hamster" } } },
}
for _, m in ipairs(Meta.Maps) do
	if m.product then
		Meta.Products[m.product] = { id = 0, kind = "product", name = "ปลดแมพ " .. m.name, robux = math.max(49, math.floor(m.price / 60)), grant = { map = m.id } }
	end
end

---------------------------------------------------------------- Hamster Pass (season pass): free + premium track
-- A season is one calendar month (UTC). Pass XP comes from runs; each tier needs XP_PER_TIER.
-- reward kinds: coins = n, egg = "Basic"/"Shiny"/"Star" (free hatch), pet = { tier, form, stars }, map = id
Meta.HamsterPass = { TIERS = 30, XP_PER_TIER = 250 }
function Meta.hpassSeason() return os.date("!%Y-%m") end
function Meta.hpassDaysLeft()
	local now = os.time()
	local t = os.date("!*t", now)
	local nextMonth = os.time({ year = t.month == 12 and t.year + 1 or t.year, month = t.month % 12 + 1, day = 1, hour = 0 })
	return math.max(0, math.ceil((nextMonth - now) / 86400))
end
local HP = {}
for t = 1, Meta.HamsterPass.TIERS do
	local free, prem = { coins = 150 + t * 30 }, { coins = 400 + t * 60 }
	if t % 5 == 0 then free = { egg = t < 15 and "Basic" or "Shiny" } end
	if t % 3 == 0 then prem = { egg = "Shiny" } end
	if t % 6 == 0 then prem = { egg = "Star" } end
	HP[t] = { free = free, prem = prem }
end
HP[1].prem = { pet = { tier = 6, form = "hamster" } }
HP[10].free = { map = "Candy" }
HP[15].prem = { map = "Arcade" }
HP[20].prem = { pet = { tier = 14, form = "ghost", stars = 1 } }
HP[25].prem = { map = "Cloud" }
HP[28].free = { pet = { tier = 10, form = "animal" } }
HP[30].free = { coins = 3000 }
HP[30].prem = { pet = { tier = 20, form = "hamster", stars = 2 } }
Meta.HamsterPass.rewards = HP

-- real ids from Creator Dashboard (game passes use the pass id, products the developer product id)
local IDS = {
	AutoMagnet = 2123781831, VIP = 2127368465, ProfileSlots = 2124179252,
	SeedPack = 3746988310, Revive = 3746988662, StarEgg = 3746988820,
	RarePack5 = 3746989024, RarePack10 = 3746989203, RarePack20 = 3746989517,
	CoinsS = 3746989671, CoinsM = 3746989766, CoinsL = 3747001809,
	MapCandy = 3747002147, MapArcade = 3747002240, MapBedroom = 3747002311, MapKitchen = 3747002418, MapCloud = 3747002475,
	MapPumpkin = 3747002630, MapFrost = 3747002920, MapSushi = 3747003001, MapGalaxy = 3747003063,
	HamsterPass = 3747008110,
}
for key, id in pairs(IDS) do
	if Meta.Products[key] then Meta.Products[key].id = id end
end

-- monthly subscription (Roblox Experience Subscription). Create it in Creator Dashboard > Monetization >
-- Subscriptions and paste its id (starts with "EXP-"). While empty, Studio grants it for testing.
Meta.Subscription = {
	id = "EXP-7932920424086766126",
	name = "Spark Pass รายเดือน",
	priceText = "$4.99 / เดือน (ราคาในประเทศไทยตามที่ Roblox แสดง)",
	perks = {
		{ icon = "💰", text = "เหรียญจากทุกรอบ +50%" },
		{ icon = "🎁", text = "รางวัลล็อกอินรายวัน x2" },
		{ icon = "🏠", text = "ช่องคอกสัตว์เลี้ยง +2" },
		{ icon = "🤖", text = "AFK ได้ตั้งแต่ wave 15" },
		{ icon = "🥚", text = "ไข่ดาวฟรีทุกเดือน" },
		{ icon = "🌈", text = "กรอบการ์ด + ป้ายชื่อสีรุ้งพิเศษ" },
	},
}

-- rare pack items are at least this tier
Meta.RARE_PACK_MIN_TIER = 3
-- published odds for each rare-pack item (shown in the store before purchase, required for paid random items)
Meta.RARE_PACK_LEGENDARY = 0.18 -- 18% Legendary, otherwise Epic; the item is then picked evenly from that tier

return Meta
