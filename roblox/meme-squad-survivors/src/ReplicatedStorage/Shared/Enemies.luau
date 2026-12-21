-- Chubby, silly hamsters in outfits. Each type unlocks at a wave and has its own skill.
-- outfit = list of accessory ids built by server HamsterBuilder. fur/belly = colours.
local Enemies = {}

Enemies.Types = {
	Chonk = { name = "Chonk", wave = 1, hp = 10, speed = 9, dmg = 6, size = 1.0, xp = 1, seeds = 1,
		fur = Color3.fromRGB(240, 175, 110), belly = Color3.fromRGB(255, 235, 210), outfit = { "bib" }, skill = nil },
	Nugget = { name = "Speedy Nugget", wave = 2, hp = 6, speed = 15, dmg = 4, size = 0.8, xp = 1, seeds = 1,
		fur = Color3.fromRGB(250, 220, 140), belly = Color3.fromRGB(255, 250, 230), outfit = { "headband", "sneakers" }, skill = "sprint", steal = { stat = "Speed", amount = 2, cap = 12 } },
	Spitter = { name = "Seed Spitter", wave = 4, hp = 12, speed = 7, dmg = 5, size = 1.0, xp = 2, seeds = 2,
		fur = Color3.fromRGB(180, 120, 80), belly = Color3.fromRGB(240, 210, 180), outfit = { "cowboy", "bandana" }, skill = "spit" },
	Knight = { name = "Sir Chonkalot", wave = 6, hp = 40, speed = 6, dmg = 10, size = 1.35, xp = 4, seeds = 3,
		fur = Color3.fromRGB(200, 200, 205), belly = Color3.fromRGB(245, 245, 250), outfit = { "helmet", "armor" }, skill = "shield" },
	Roller = { name = "Ball Roller", wave = 8, hp = 22, speed = 8, dmg = 9, size = 1.0, xp = 3, seeds = 2,
		fur = Color3.fromRGB(255, 200, 150), belly = Color3.fromRGB(255, 240, 220), outfit = { "ball" }, skill = "dash" },
	Puffer = { name = "Chef Puff", wave = 10, hp = 26, speed = 7, dmg = 8, size = 1.2, xp = 3, seeds = 3,
		fur = Color3.fromRGB(255, 255, 255), belly = Color3.fromRGB(255, 220, 230), outfit = { "chefhat", "apron" }, skill = "explode" },
	Nurse = { name = "Nurse Nibbles", wave = 12, hp = 24, speed = 7, dmg = 5, size = 1.0, xp = 4, seeds = 3,
		fur = Color3.fromRGB(255, 190, 200), belly = Color3.fromRGB(255, 240, 245), outfit = { "nursecap", "bag" }, skill = "heal" },
	Twins = { name = "Party Twins", wave = 14, hp = 30, speed = 8, dmg = 7, size = 1.15, xp = 4, seeds = 3,
		fur = Color3.fromRGB(150, 110, 70), belly = Color3.fromRGB(230, 200, 160), outfit = { "partyhat", "bowtie" }, skill = "split" },
	Ninja = { name = "Ninja Squeak", wave = 16, hp = 22, speed = 11, dmg = 11, size = 0.95, xp = 4, seeds = 3,
		fur = Color3.fromRGB(70, 70, 80), belly = Color3.fromRGB(200, 190, 180), outfit = { "ninjamask", "scarf" }, skill = "blink", steal = { stat = "Damage", amount = 2, cap = 14 } },
	Wizard = { name = "Wizard Whiskers", wave = 18, hp = 34, speed = 6, dmg = 8, size = 1.1, xp = 5, seeds = 4,
		fur = Color3.fromRGB(170, 140, 220), belly = Color3.fromRGB(230, 220, 255), outfit = { "wizardhat", "cape" }, skill = "summon", steal = { stat = "Sanity", amount = 3, cap = 15 } },
	Sumo = { name = "Sumo Cheeks", wave = 20, hp = 80, speed = 6, dmg = 16, size = 1.6, xp = 7, seeds = 5,
		fur = Color3.fromRGB(230, 160, 100), belly = Color3.fromRGB(255, 225, 190), outfit = { "topknot", "mawashi" }, skill = "slam" },
	Disco = { name = "Disco Fluff", wave = 24, hp = 40, speed = 9, dmg = 9, size = 1.1, xp = 5, seeds = 4,
		fur = Color3.fromRGB(255, 140, 60), belly = Color3.fromRGB(255, 220, 170), outfit = { "afro", "shades" }, skill = "hype" },
	Frost = { name = "Frosty Puff", wave = 28, hp = 46, speed = 8, dmg = 10, size = 1.15, xp = 6, seeds = 4,
		fur = Color3.fromRGB(210, 235, 255), belly = Color3.fromRGB(255, 255, 255), outfit = { "beanie", "scarf" }, skill = "chill" },
	Zombie = { name = "Zombie Hammy", wave = 5, hp = 18, speed = 6, dmg = 7, size = 1.0, xp = 2, seeds = 2,
		fur = Color3.fromRGB(140, 175, 120), belly = Color3.fromRGB(200, 215, 180), outfit = { "bandana" }, skill = "revive" },
	Bomber = { name = "Boom Hammy", wave = 7, hp = 10, speed = 13, dmg = 14, size = 0.9, xp = 2, seeds = 2,
		fur = Color3.fromRGB(90, 90, 100), belly = Color3.fromRGB(255, 150, 80), outfit = { "headband" }, skill = "kamikaze" },
	Sniper = { name = "Sniper Squeak", wave = 9, hp = 14, speed = 6, dmg = 9, size = 0.95, xp = 3, seeds = 3,
		fur = Color3.fromRGB(120, 130, 90), belly = Color3.fromRGB(220, 215, 180), outfit = { "beanie", "shades" }, skill = "snipe" },
	Fort = { name = "Hamster Fort", wave = 13, hp = 120, speed = 0.4, dmg = 8, size = 1.7, xp = 8, seeds = 6,
		fur = Color3.fromRGB(170, 150, 130), belly = Color3.fromRGB(230, 220, 200), outfit = { "helmet", "armor" }, skill = "volley" },
	Mini = { name = "Mini Hammy", wave = 999, hp = 5, speed = 12, dmg = 3, size = 0.55, xp = 0, seeds = 0,
		fur = Color3.fromRGB(250, 200, 150), belly = Color3.fromRGB(255, 240, 220), outfit = {}, skill = nil },
}

Enemies.Skills = {
	sprint = "วิ่งเร็วขึ้นเป็นพักๆ",
	spit = "ถ่มเมล็ดใส่จากระยะไกล",
	shield = "ยกโล่ ลดดาเมจที่โดน",
	dash = "กลิ้งพุ่งใส่",
	explode = "ตายแล้วระเบิด",
	heal = "ฮีลเพื่อนรอบตัว",
	split = "ตายแล้วแยกร่างเป็นตัวเล็ก",
	blink = "วาร์ปเข้าหาผู้เล่น",
	summon = "เสกหนูจิ๋วออกมา",
	slam = "กระโดดทับเป็นวง",
	hype = "เร่งความเร็วเพื่อนรอบตัว",
	chill = "ตีโดนแล้วผู้เล่นช้าลง",
	revive = "ตายแล้วลุกขึ้นมาใหม่ 1 ครั้ง",
	kamikaze = "วิ่งเข้าหาแล้วระเบิดตัวเอง",
	snipe = "ยิงไกลมาก แรง และถอยหนี",
	volley = "ป้อมยิงกระสุนรอบทิศ",
	raise = "ปลุกซอมบี้แฮม",
	bombs = "ปล่อยแฮมระเบิด",
}

-- bosses every 10 waves (cycles, getting stronger)
Enemies.Bosses = {
	{ id = "KingChonk", name = "King Chonkers", hp = 900, speed = 6, dmg = 22, size = 3.2, xp = 60, seeds = 60,
		fur = Color3.fromRGB(240, 170, 90), belly = Color3.fromRGB(255, 235, 200), outfit = { "crown", "cape", "bib" }, skills = { "slam", "summon" } },
	{ id = "CaptainCheeks", name = "Captain Cheeks", hp = 1300, speed = 7, dmg = 24, size = 3.0, xp = 80, seeds = 80,
		fur = Color3.fromRGB(160, 110, 70), belly = Color3.fromRGB(230, 200, 160), outfit = { "pirate", "eyepatch", "cape" }, skills = { "spitstorm", "dash" } },
	{ id = "MechaHam", name = "Mecha-Ham 3000", hp = 1800, speed = 6, dmg = 28, size = 3.4, xp = 100, seeds = 100,
		fur = Color3.fromRGB(190, 200, 215), belly = Color3.fromRGB(120, 230, 255), outfit = { "robot", "antenna" }, skills = { "laser", "shield", "summon" } },
	{ id = "ZombieKing", name = "Zombie King Nibbles", hp = 2000, speed = 5, dmg = 26, size = 3.2, xp = 110, seeds = 110,
		fur = Color3.fromRGB(130, 170, 110), belly = Color3.fromRGB(200, 215, 180), outfit = { "crown", "cape", "bandana" }, skills = { "raise", "slam" } },
	{ id = "FortressHam", name = "Fortress Hamzilla", hp = 2600, speed = 3, dmg = 24, size = 3.8, xp = 120, seeds = 120,
		fur = Color3.fromRGB(160, 140, 120), belly = Color3.fromRGB(230, 215, 190), outfit = { "helmet", "armor", "cape" }, skills = { "volley", "shield", "spitstorm" } },
	{ id = "ShadowSqueak", name = "Shadow Master Squeak", hp = 2200, speed = 9, dmg = 30, size = 2.8, xp = 120, seeds = 120,
		fur = Color3.fromRGB(60, 60, 75), belly = Color3.fromRGB(190, 180, 170), outfit = { "ninjamask", "scarf", "cape" }, skills = { "blink", "snipe", "dash" } },
	{ id = "BombQueen", name = "Queen Kaboom", hp = 2400, speed = 6, dmg = 28, size = 3.0, xp = 125, seeds = 125,
		fur = Color3.fromRGB(255, 140, 90), belly = Color3.fromRGB(255, 220, 180), outfit = { "tiara", "cape", "headband" }, skills = { "bombs", "spitstorm" } },
	{ id = "DivaSqueaks", name = "Diva Squeaks", hp = 2400, speed = 8, dmg = 30, size = 3.0, xp = 130, seeds = 130,
		fur = Color3.fromRGB(255, 170, 220), belly = Color3.fromRGB(255, 235, 250), outfit = { "tiara", "shades", "cape" }, skills = { "hype", "spitstorm", "blink" } },
	-- 2026-12-18: 12 more bosses so every boss wave rolls a surprise
	{ id = "GrannyFluff", name = "Granny Fluffington", hp = 1100, speed = 5, dmg = 20, size = 3.0, xp = 70, seeds = 70,
		fur = Color3.fromRGB(225, 220, 215), belly = Color3.fromRGB(250, 245, 240), outfit = { "nursecap", "apron", "bag" }, skills = { "heal", "summon", "slam" } },
	{ id = "SumoMochi", name = "Yokozuna Mochi", hp = 1600, speed = 5, dmg = 30, size = 4.0, xp = 90, seeds = 90,
		fur = Color3.fromRGB(250, 225, 190), belly = Color3.fromRGB(255, 245, 225), outfit = { "mawashi", "topknot" }, skills = { "slam", "dash", "shield" } },
	{ id = "SheriffChaw", name = "Sheriff Chaw", hp = 1200, speed = 8, dmg = 26, size = 2.9, xp = 80, seeds = 80,
		fur = Color3.fromRGB(190, 140, 90), belly = Color3.fromRGB(240, 215, 180), outfit = { "cowboy", "bandana", "sneakers" }, skills = { "snipe", "dash", "spit" } },
	{ id = "ChefFlambe", name = "Chef Flambé", hp = 1500, speed = 6, dmg = 26, size = 3.2, xp = 90, seeds = 90,
		fur = Color3.fromRGB(245, 200, 150), belly = Color3.fromRGB(255, 240, 220), outfit = { "chefhat", "apron" }, skills = { "bombs", "spitstorm" } },
	{ id = "ArchmageWhiskers", name = "Archmage Whiskers", hp = 1900, speed = 6, dmg = 28, size = 3.0, xp = 110, seeds = 110,
		fur = Color3.fromRGB(150, 130, 200), belly = Color3.fromRGB(225, 215, 245), outfit = { "wizardhat", "cape" }, skills = { "blink", "laser", "summon" } },
	{ id = "DiscoDuke", name = "Disco Duke", hp = 1700, speed = 9, dmg = 26, size = 3.0, xp = 100, seeds = 100,
		fur = Color3.fromRGB(240, 150, 90), belly = Color3.fromRGB(255, 225, 190), outfit = { "afro", "shades", "bowtie" }, skills = { "hype", "spitstorm", "dash" } },
	{ id = "MitosisMo", name = "Mitosis Mo", hp = 1400, speed = 7, dmg = 22, size = 3.4, xp = 100, seeds = 100,
		fur = Color3.fromRGB(150, 230, 170), belly = Color3.fromRGB(225, 255, 230), outfit = { "partyhat", "bib" }, skills = { "split", "revive", "sprint", "summon" } },
	{ id = "RoninRuffles", name = "Ronin Ruffles", hp = 2100, speed = 10, dmg = 32, size = 2.8, xp = 120, seeds = 120,
		fur = Color3.fromRGB(110, 90, 80), belly = Color3.fromRGB(220, 200, 180), outfit = { "topknot", "scarf", "headband" }, skills = { "dash", "blink", "slam" } },
	{ id = "FrostFluff", name = "Frostbite Fluffball", hp = 2300, speed = 5, dmg = 26, size = 3.4, xp = 120, seeds = 120,
		fur = Color3.fromRGB(190, 225, 250), belly = Color3.fromRGB(240, 250, 255), outfit = { "beanie", "scarf" }, skills = { "volley", "shield", "spitstorm" } },
	{ id = "AdmiralIronwhisk", name = "Admiral Ironwhisk", hp = 2700, speed = 4, dmg = 30, size = 3.6, xp = 135, seeds = 135,
		fur = Color3.fromRGB(140, 140, 150), belly = Color3.fromRGB(215, 215, 225), outfit = { "pirate", "eyepatch", "armor" }, skills = { "volley", "laser", "bombs" } },
	{ id = "MegaNugget", name = "Mega Nugget", hp = 2900, speed = 3, dmg = 34, size = 4.4, xp = 140, seeds = 140,
		fur = Color3.fromRGB(250, 200, 120), belly = Color3.fromRGB(255, 240, 210), outfit = { "crown", "bib" }, skills = { "revive", "summon", "slam" } },
	{ id = "RocketRacer", name = "Rocket Racer Zoom", hp = 1800, speed = 12, dmg = 24, size = 2.7, xp = 110, seeds = 110,
		fur = Color3.fromRGB(230, 90, 80), belly = Color3.fromRGB(255, 220, 200), outfit = { "helmet", "scarf", "sneakers" }, skills = { "sprint", "dash", "bombs" } },
}

Enemies.BossById = {}
for _, b in ipairs(Enemies.Bosses) do Enemies.BossById[b.id] = b end

-- map skins: every enemy on a map wears a themed piece. (They used to be tinted 35% towards the map's
-- colour too, which made them melt into the floor; now the colours are pushed AWAY from the floor instead.)
Enemies.MapSkins = {
	Stage = { hat = "shades", tint = Color3.fromRGB(255, 120, 220), boss = "DivaSqueaks" },
	Candy = { hat = "partyhat", tint = Color3.fromRGB(255, 160, 210), boss = "KingChonk" },
	Arcade = { hat = "antenna", tint = Color3.fromRGB(120, 255, 230), boss = "MechaHam" },
	Bedroom = { hat = "bowtie", tint = Color3.fromRGB(170, 200, 255), boss = "CaptainCheeks" },
	Kitchen = { hat = "chefhat", tint = Color3.fromRGB(255, 220, 120), boss = "FortressHam" },
	Cloud = { hat = "scarf", tint = Color3.fromRGB(220, 240, 255), boss = "ShadowSqueak" },
	Pumpkin = { hat = "wizardhat", tint = Color3.fromRGB(255, 150, 60), boss = "ZombieKing" },
	Frost = { hat = "beanie", tint = Color3.fromRGB(170, 225, 255), boss = "ShadowSqueak" },
	Sushi = { hat = "headband", tint = Color3.fromRGB(255, 110, 70), boss = "BombQueen" },
	Galaxy = { hat = "antenna", tint = Color3.fromRGB(180, 130, 255), boss = "MechaHam" },
}
local skinCache = {}
-- Readable colours: enemies must separate from the floor on every map.
-- Bright floor -> darker, more saturated fur. Dark floor -> light, saturated fur. Greys stay grey.
local function lum(c) return c.R * 0.299 + c.G * 0.587 + c.B * 0.114 end
local function readable(c, bright, belly)
	local h, s, v = c:ToHSV()
	local grey = s < 0.1
	if bright then
		if belly then
			return Color3.fromHSV(h, grey and s or math.max(s, 0.2), math.min(v, 0.84))
		end
		return Color3.fromHSV(h, grey and s or math.clamp(s * 1.2, 0.42, 0.8), math.min(v, grey and 0.6 or 0.7))
	end
	if belly then return Color3.fromHSV(h, s, math.min(v, 0.95)) end
	return Color3.fromHSV(h, grey and s or math.clamp(s * 1.25, 0.4, 0.85), math.clamp(v, 0.7, 0.95))
end
-- a copy of an enemy def wearing the map's themed piece, recoloured to stand out from `floor` (Color3, optional)
function Enemies.skinned(def, mapId, floor)
	local skin = Enemies.MapSkins[mapId]
	local bright = floor ~= nil and lum(floor) > 0.5
	local key = mapId .. "/" .. (def.id or def.name) .. (floor and (bright and "/b" or "/d") or "")
	if skinCache[key] then return skinCache[key] end
	local c = table.clone(def)
	c.fur = readable(def.fur, bright, false)
	c.belly = readable(def.belly, bright, true)
	c.outline = true -- blob shadow under the feet (HamsterBuilder)
	c.outfit = table.clone(def.outfit or {})
	if skin then
		local hasHead = false
		for _, o in ipairs(c.outfit) do
			if o == "crown" or o == "helmet" or o == "cowboy" or o == "wizardhat" or o == "chefhat" or o == "pirate" or o == "partyhat" or o == "beanie" or o == "nursecap" or o == "tiara" or o == "afro" or o == "topknot" or o == "robot" then hasHead = true end
		end
		if not hasHead or skin.hat == "shades" or skin.hat == "scarf" or skin.hat == "bowtie" or skin.hat == "antenna" then table.insert(c.outfit, skin.hat) end
	end
	skinCache[key] = c
	return c
end
-- boss for a boss wave: a random boss every time (never the same one twice in a row).
-- The map's signature boss shows up 30% of the time; the toughest bosses only appear from wave 30.
function Enemies.bossFor(wave, mapId, rng, lastId)
	rng = rng or Random.new()
	local skin = Enemies.MapSkins[mapId]
	if skin and skin.boss ~= lastId and Enemies.BossById[skin.boss] and rng:NextNumber() < 0.3 then
		return Enemies.BossById[skin.boss]
	end
	local list = {}
	for _, b in ipairs(Enemies.Bosses) do
		if b.id ~= lastId and (wave >= 30 or b.hp <= 2000) then table.insert(list, b) end
	end
	return list[rng:NextInteger(1, #list)]
end

-- enemy weight table for a wave
function Enemies.pool(wave)
	local pool = {}
	for id, e in pairs(Enemies.Types) do
		if e.wave <= wave then
			local age = wave - e.wave
			local w = math.max(1, 10 - age * 0.6) -- new types show up a lot, old ones less
			if id == "Chonk" then w = math.max(3, 12 - wave * 0.4) end
			table.insert(pool, { id, w })
		end
	end
	table.sort(pool, function(a, b) return a[1] < b[1] end)
	return pool
end

-- stat multiplier for a wave (before mode / player count)
function Enemies.scale(wave)
	return 1 + (wave - 1) * 0.22 + math.max(0, wave - 20) * 0.12 + math.max(0, wave - 40) * 0.2
end

return Enemies
