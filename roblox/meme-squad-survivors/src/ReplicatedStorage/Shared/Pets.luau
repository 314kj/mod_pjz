-- 32 pet tiers: candy ghost spirits (ภูต), from a dust puff up to the Rainbow King.
-- Each pet is built from parts by the PetBuilder using these feature specs, so they differ
-- in shape (ears, snout, tail, wings, extras) and not only in colour.
-- ability: shoot = fires at enemies, magnet = pulls pickups, heal = heals owner, buff = owner damage %,
--          zap = chain lightning, nova = periodic area blast. Later tiers get several.
local Pets = {}

Pets.MAX_LEVEL = 50
Pets.FUSE_COUNT = 3 -- 3 pets of the same tier fuse into 1 of the next tier

local P = {}
local function add(name, spec)
	spec.name = name
	spec.tier = #P + 1
	table.insert(P, spec)
end

-- body/belly colours, ears, snout, tail, wings, extras, abilities
add("Chick", { body = Color3.fromRGB(255, 230, 90), belly = Color3.fromRGB(255, 245, 170), ears = "none", snout = "beak", tail = "none", wings = "nub", extras = { "tuft" }, abilities = { "shoot" } })
add("Duckling", { body = Color3.fromRGB(255, 220, 60), belly = Color3.fromRGB(255, 240, 150), ears = "none", snout = "bill", tail = "none", wings = "nub", extras = { "sailor" }, abilities = { "shoot" } })
add("Bunny", { body = Color3.fromRGB(250, 245, 250), belly = Color3.fromRGB(255, 210, 225), ears = "long", snout = "nose", tail = "puff", wings = "none", extras = { "carrot" }, abilities = { "magnet" } })
add("Kitten", { body = Color3.fromRGB(255, 170, 90), belly = Color3.fromRGB(255, 235, 210), ears = "pointy", snout = "nose", tail = "thin", wings = "none", extras = { "whiskers", "bell" }, abilities = { "shoot" } })
add("Puppy", { body = Color3.fromRGB(210, 160, 110), belly = Color3.fromRGB(250, 230, 200), ears = "floppy", snout = "muzzle", tail = "wag", wings = "none", extras = { "collar" }, abilities = { "shoot" } })
add("Piglet", { body = Color3.fromRGB(255, 180, 200), belly = Color3.fromRGB(255, 215, 225), ears = "flap", snout = "pig", tail = "curly", wings = "none", extras = { "mud" }, abilities = { "heal" } })
add("Froggy", { body = Color3.fromRGB(120, 220, 110), belly = Color3.fromRGB(220, 255, 190), ears = "none", snout = "wide", tail = "none", wings = "none", extras = { "eyebumps", "lilycrown" }, abilities = { "shoot" } })
add("Turtle", { body = Color3.fromRGB(140, 210, 130), belly = Color3.fromRGB(230, 220, 150), ears = "none", snout = "nose", tail = "nub", wings = "none", extras = { "shell" }, abilities = { "heal" } })
add("Penguin", { body = Color3.fromRGB(50, 60, 90), belly = Color3.fromRGB(250, 250, 255), ears = "none", snout = "beak", tail = "nub", wings = "flipper", extras = { "scarf" }, abilities = { "shoot" } })
add("Hedgehog", { body = Color3.fromRGB(150, 110, 80), belly = Color3.fromRGB(240, 220, 190), ears = "round", snout = "pointy", tail = "none", wings = "none", extras = { "spikes" }, abilities = { "shoot", "magnet" } })
add("Fox Kit", { body = Color3.fromRGB(255, 130, 50), belly = Color3.fromRGB(255, 245, 235), ears = "pointy", snout = "pointy", tail = "fluffy", wings = "none", extras = { "whiskers" }, abilities = { "shoot", "magnet" } })
add("Panda", { body = Color3.fromRGB(250, 250, 250), belly = Color3.fromRGB(250, 250, 250), ears = "roundblack", snout = "nose", tail = "nub", wings = "none", extras = { "eyepatches", "bamboo" }, abilities = { "heal", "shoot" } })
add("Koala", { body = Color3.fromRGB(170, 175, 185), belly = Color3.fromRGB(230, 230, 235), ears = "bigfluffy", snout = "bignose", tail = "none", wings = "none", extras = { "leaf" }, abilities = { "heal", "magnet" } })
add("Raccoon", { body = Color3.fromRGB(140, 140, 150), belly = Color3.fromRGB(220, 220, 225), ears = "pointy", snout = "pointy", tail = "striped", wings = "none", extras = { "mask" }, abilities = { "shoot", "magnet" } })
add("Otter", { body = Color3.fromRGB(150, 100, 70), belly = Color3.fromRGB(230, 200, 170), ears = "tiny", snout = "muzzle", tail = "flat", wings = "none", extras = { "shellsnack", "whiskers" }, abilities = { "shoot", "heal" } })
add("Owl", { body = Color3.fromRGB(170, 130, 90), belly = Color3.fromRGB(240, 220, 180), ears = "tufts", snout = "beak", tail = "none", wings = "feather", extras = { "glasses" }, abilities = { "zap" } })
add("Red Panda", { body = Color3.fromRGB(210, 90, 50), belly = Color3.fromRGB(60, 40, 40), ears = "pointywhite", snout = "nose", tail = "striped", wings = "none", extras = { "cheekmarks" }, abilities = { "shoot", "buff" } })
add("Seal Pup", { body = Color3.fromRGB(235, 240, 250), belly = Color3.fromRGB(255, 255, 255), ears = "none", snout = "muzzle", tail = "fin", wings = "flipper", extras = { "ball" }, abilities = { "heal", "buff" } })
add("Lamb", { body = Color3.fromRGB(255, 255, 250), belly = Color3.fromRGB(255, 230, 220), ears = "flap", snout = "nose", tail = "puff", wings = "none", extras = { "wool", "bell" }, abilities = { "heal", "magnet" } })
add("Calf", { body = Color3.fromRGB(250, 250, 250), belly = Color3.fromRGB(255, 200, 210), ears = "flap", snout = "bignose", tail = "thin", wings = "none", extras = { "spots", "tinyhorns" }, abilities = { "heal", "buff" } })
add("Fawn", { body = Color3.fromRGB(200, 140, 90), belly = Color3.fromRGB(250, 230, 200), ears = "long", snout = "nose", tail = "puff", wings = "none", extras = { "antlers", "spots" }, abilities = { "magnet", "buff" } })
add("Bear Cub", { body = Color3.fromRGB(150, 100, 60), belly = Color3.fromRGB(220, 180, 130), ears = "round", snout = "muzzle", tail = "nub", wings = "none", extras = { "honeypot" }, abilities = { "shoot", "heal" } })
add("Wolf Pup", { body = Color3.fromRGB(160, 170, 190), belly = Color3.fromRGB(240, 240, 250), ears = "pointy", snout = "pointy", tail = "fluffy", wings = "none", extras = { "moonmark" }, abilities = { "shoot", "zap" } })
add("Tiger Cub", { body = Color3.fromRGB(255, 160, 50), belly = Color3.fromRGB(255, 245, 230), ears = "round", snout = "muzzle", tail = "striped", wings = "none", extras = { "stripes" }, abilities = { "shoot", "buff" } })
add("Lion Cub", { body = Color3.fromRGB(240, 190, 90), belly = Color3.fromRGB(255, 235, 190), ears = "round", snout = "muzzle", tail = "tuft", wings = "none", extras = { "mane", "crown" }, abilities = { "shoot", "buff", "magnet" } })
add("Unicorn", { body = Color3.fromRGB(255, 245, 255), belly = Color3.fromRGB(255, 220, 245), ears = "pointy", snout = "nose", tail = "rainbow", wings = "none", extras = { "horn", "rainbowmane" }, abilities = { "zap", "heal" } })
add("Pegasus", { body = Color3.fromRGB(235, 245, 255), belly = Color3.fromRGB(210, 230, 255), ears = "pointy", snout = "nose", tail = "rainbow", wings = "feather", extras = { "rainbowmane" }, abilities = { "zap", "magnet", "buff" } })
add("Phoenix Chick", { body = Color3.fromRGB(255, 110, 50), belly = Color3.fromRGB(255, 220, 90), ears = "none", snout = "beak", tail = "flame", wings = "fire", extras = { "flamecrest" }, abilities = { "nova", "heal" } })
add("Star Kirin", { body = Color3.fromRGB(120, 230, 210), belly = Color3.fromRGB(255, 250, 220), ears = "pointy", snout = "muzzle", tail = "flame", wings = "none", extras = { "horn", "stars", "clouds" }, abilities = { "zap", "nova", "buff" } })
add("Sky Whale", { body = Color3.fromRGB(110, 160, 255), belly = Color3.fromRGB(220, 240, 255), ears = "none", snout = "none", tail = "whale", wings = "fin", extras = { "stars", "spout" }, abilities = { "nova", "heal", "magnet" } })
add("Cloud Serpent", { body = Color3.fromRGB(200, 180, 255), belly = Color3.fromRGB(255, 240, 255), ears = "horns", snout = "muzzle", tail = "long", wings = "none", extras = { "clouds", "whiskerlong", "pearl" }, abilities = { "zap", "nova", "buff" } })
add("Round Dragon", { body = Color3.fromRGB(255, 140, 200), belly = Color3.fromRGB(255, 235, 190), ears = "horns", snout = "muzzle", tail = "spade", wings = "bat", extras = { "spikes", "crown", "stars", "halo" }, abilities = { "nova", "zap", "heal", "buff", "magnet" } })

-- Candy ghost spirit line-up (ภูตผีลูกกวาด): names + colours override the old animal list.
-- The 3D look comes from ReplicatedStorage.PetModels (generated from the concept sheets).
local SPIRITS = {
	{ "Dust Puff", 170, 170, 175 }, { "Mallow", 245, 245, 250 }, { "Drip Bow", 140, 225, 180 }, { "Chef Flame", 250, 180, 130 },
	{ "Zappy Cap", 250, 230, 100 }, { "Nightcap Moon", 195, 165, 240 }, { "Frost Muff", 130, 195, 245 }, { "Sakura Crown", 250, 175, 205 },
	{ "Pumpkin Boo", 250, 150, 60 }, { "Lantern Boo", 90, 200, 200 }, { "Bubblegum Boo", 250, 150, 200 }, { "Snow Beanie", 235, 245, 255 },
	{ "Mushroom Boo", 160, 170, 100 }, { "Beat Boo", 170, 120, 230 }, { "Honey Drip", 245, 195, 80 }, { "Storm Hood", 70, 80, 150 },
	{ "Heart Boo", 225, 80, 110 }, { "Ring Rider", 120, 220, 240 }, { "Leaf Parasol", 100, 190, 130 }, { "Sunflower Boo", 245, 175, 60 },
	{ "Crystal Boo", 205, 215, 240 }, { "Storm Horn", 95, 85, 185 }, { "Butterfly Boo", 240, 175, 170 }, { "Twig Crown", 85, 145, 90 },
	{ "Aurora Scarf", 160, 205, 240 }, { "Phoenix Boo", 250, 140, 60 }, { "Moon Priestess", 250, 225, 140 }, { "Galaxy Cape", 110, 70, 170 },
	{ "Frost Queen", 140, 220, 240 }, { "Coral Crown", 110, 200, 140 }, { "Thunder King", 70, 80, 170 }, { "Rainbow King", 250, 165, 200 },
}
-- keep the original animal look as its own family
for _, spec in ipairs(P) do
	spec.animal = { name = spec.name, body = spec.body, belly = spec.belly }
end
for i, s in ipairs(SPIRITS) do
	if P[i] then
		P[i].name = s[1]
		P[i].body = Color3.fromRGB(s[2], s[3], s[4])
		P[i].belly = P[i].body:Lerp(Color3.new(1, 1, 1), 0.55)
	end
end

Pets.Tiers = P
Pets.COUNT = #P

---------------------------------------------------------------- families (forms)
-- Every tier comes in 3 families with the same power: candy ghost, spirit hamster and the classic animal.
-- Hatching/fusing rolls a family, so players collect 32 x 3 = 96 pets (see the collection screen).
Pets.FORMS = { "ghost", "hamster", "animal" }
Pets.FormInfo = {
	ghost = { label = "ภูตผี", icon = "👻", prefix = "Pet", color = Color3.fromRGB(190, 150, 255) },
	hamster = { label = "ภูตแฮมสเตอร์", icon = "🐹", prefix = "Ham", color = Color3.fromRGB(255, 190, 120) },
	animal = { label = "สัตว์ป่า", icon = "🐾", prefix = "Ani", color = Color3.fromRGB(130, 220, 150) },
}
local HAMSTERS = {
	{ "Sprout Mochi", 150, 225, 190 }, { "Leafy Peach", 250, 170, 140 }, { "Bell Lilac", 200, 170, 235 }, { "Cloud Puff", 120, 185, 245 },
	{ "Moon Fairy", 250, 230, 120 }, { "Sakura Cape", 250, 160, 200 }, { "Dandelion Hat", 245, 235, 215 }, { "Shell Coral", 240, 120, 110 },
	{ "Tide Crown", 90, 200, 200 }, { "Ember Tail", 250, 150, 70 }, { "Lantern Wisp", 170, 175, 190 }, { "Snow Beanie Ham", 240, 245, 255 },
	{ "Mushroom Ham", 160, 170, 100 }, { "Dream Pillow", 190, 160, 230 }, { "Honey Pack", 240, 190, 80 }, { "Owl Mask", 70, 80, 140 },
	{ "Heart Charm", 220, 70, 100 }, { "Bubble Rider", 120, 220, 240 }, { "Jade Fan", 90, 180, 130 }, { "Sunflower Crown", 240, 170, 60 },
	{ "Crystal Orbit", 200, 205, 225 }, { "Thunder Hood", 90, 80, 180 }, { "Butterfly Wing", 240, 170, 170 }, { "Twig Antler", 80, 140, 80 },
	{ "Aurora Ham", 200, 170, 240 }, { "Phoenix Wing", 250, 120, 50 }, { "Moon Sage Ham", 215, 220, 235 }, { "Star Robe", 60, 80, 180 },
	{ "Spirit Dragon", 90, 170, 110 }, { "Ocean Ham", 120, 220, 210 }, { "Galaxy Ham", 90, 60, 150 }, { "Sun King", 250, 210, 80 },
}
local specCache = {}
-- spec for one tier in one family: same skill/abilities, own name, colours and 3D model
function Pets.spec(tier, form)
	form = Pets.FormInfo[form] and form or "ghost"
	local key = tier .. "_" .. form
	if specCache[key] then return specCache[key] end
	local base = P[tier]
	if not base then return nil end
	local o = { form = form, model = string.format("%s_%02d", Pets.FormInfo[form].prefix, tier) }
	if form == "hamster" then
		local h = HAMSTERS[tier]
		o.name = h[1]
		o.body = Color3.fromRGB(h[2], h[3], h[4])
		o.belly = o.body:Lerp(Color3.new(1, 1, 1), 0.55)
	elseif form == "animal" then
		o.name, o.body, o.belly = base.animal.name, base.animal.body, base.animal.belly
	end
	local spec = setmetatable(o, { __index = base })
	specCache[key] = spec
	return spec
end
function Pets.formOf(pet) return (pet and Pets.FormInfo[pet.form or ""] and pet.form) or "ghost" end
function Pets.nameOf(tier, form) local sp = Pets.spec(tier, form) return sp and sp.name or "?" end
function Pets.rollForm(rng) return Pets.FORMS[(rng or Random.new()):NextInteger(1, #Pets.FORMS)] end
-- collection: one entry per tier+family; every complete tier (all 3 families) gives +1% pet power
Pets.COLLECTION_SIZE = #P * #Pets.FORMS
Pets.COLLECTION_TIER_BONUS = 1 -- PetPower % per completed tier
function Pets.collectKey(tier, form) return tier .. "_" .. form end
function Pets.collectionReward(tier) return 30 + tier * 20 end -- coins for discovering a new entry
function Pets.completedTiers(collection)
	local n = 0
	for t = 1, #P do
		local all = true
		for _, f in ipairs(Pets.FORMS) do if not collection[t .. "_" .. f] then all = false end end
		if all then n += 1 end
	end
	return n
end

-- Every pet has its own signature skill (on top of a small basic attack all pets share).
-- kind is the behaviour in server RunManager; numbers scale with the pet's power.
Pets.Skills = {
	{ name = "ฝุ่นฟู่ Dust Pop", kind = "shot", cd = 1.6, n = 2, desc = "พ่นฝุ่น 2 ทีติด" },
	{ name = "ฟองมาร์ชเมลโล่ Mallow Bubble", kind = "slow", cd = 5, r = 8, t = 1.5, desc = "ฟองสบู่ทำศัตรูช้า" },
	{ name = "หยดน้ำระเบิด Splash Drop", kind = "lob", cd = 3, r = 6, n = 1, desc = "โยนหยดน้ำระเบิดเป็นวง" },
	{ name = "ไฟเชฟ Chef Flambé", kind = "aoe", cd = 2.5, r = 6, desc = "ไฟลุกรอบตัว" },
	{ name = "ใบพัดดูด Propeller Pull", kind = "magnet", cd = 6, r = 35, desc = "ใบพัดดูดเมล็ดทั่วสนามมาให้" },
	{ name = "เพลงกล่อม Moon Lullaby", kind = "slow", cd = 5, r = 10, t = 2, dmg = 0.5, desc = "เพลงกล่อมทำช้า+ดาเมจ" },
	{ name = "ลมหนาวดูด Frost Draw", kind = "pull", cd = 4, r = 18, desc = "ดึงศัตรูเข้ามาตี" },
	{ name = "มงกุฎดอกไม้ Bloom Guard", kind = "shield", cd = 8, amt = 1.2, desc = "ให้โล่เจ้าของ" },
	{ name = "แสงฟักทอง Pumpkin Ray", kind = "beam", cd = 4, freeze = 1.5, desc = "ลำแสงทำศัตรูแข็งนิ่ง" },
	{ name = "ประกายตะเกียง Lantern Sparks", kind = "radial", cd = 3, n = 8, desc = "ยิงประกายรอบตัว 8 ทิศ" },
	{ name = "ฟองร้อน Hot Bubble", kind = "burn", cd = 4, r = 8, desc = "วงฟองร้อนเผาต่อเนื่อง" },
	{ name = "หิมะอุ่น Cozy Snow", kind = "heal", cd = 5, pct = 0.08, desc = "ฮีลเจ้าของ 8%" },
	{ name = "สปอร์ง่วง Sleepy Spores", kind = "slow", cd = 6, r = 12, t = 2.5, stun = true, desc = "ทำศัตรูหลับนิ่ง" },
	{ name = "บีทเรียกเมล็ด Coin Beat", kind = "coin", cd = 6, n = 3, desc = "เรียกเมล็ดมาให้" },
	{ name = "น้ำผึ้งเด้ง Honey Bounce", kind = "chain", cd = 3, n = 4, desc = "น้ำผึ้งเด้งไป 4 ตัว" },
	{ name = "เมฆฟ้าร้อง Storm Rally", kind = "buff", cd = 9, atk = 0.3, t = 4, desc = "เจ้าของยิงเร็วขึ้น 30%" },
	{ name = "หัวใจระเบิด Heart Burst", kind = "aoe", cd = 4, r = 10, knock = 8, desc = "หัวใจดีดศัตรูออก" },
	{ name = "วงน้ำเด้ง Ring Ricochet", kind = "chain", cd = 3, n = 6, desc = "วงน้ำเด้ง 6 ตัว" },
	{ name = "ร่มใบไม้ Leaf Parasol", kind = "shield", cd = 7, amt = 1.6, desc = "โล่ร่มใบไม้หนา" },
	{ name = "แสงทานตะวัน Sunflower Flash", kind = "aoe", cd = 5, r = 10, knock = 12, desc = "แสงดีดกระจาย" },
	{ name = "คริสตัลรักษา Crystal Mend", kind = "heal", cd = 6, pct = 0.12, desc = "ฮีล 12%" },
	{ name = "สนามไฟฟ้า Static Field", kind = "slow", cd = 5, r = 10, t = 3, dmg = 0.8, desc = "สนามไฟฟ้าทำช้า+ดาเมจ" },
	{ name = "ผงผีเสื้อ Butterfly Dust", kind = "buff", cd = 10, dmg = 0.3, t = 5, desc = "เจ้าของแรงขึ้น 30%" },
	{ name = "หอกกิ่งไม้ Twig Lance", kind = "beam", cd = 3, width = 4, desc = "พุ่งกิ่งไม้เป็นแนว" },
	{ name = "คลื่นออโรร่า Aurora Wave", kind = "aoe", cd = 7, r = 14, knock = 10, stun = 1.5, desc = "ดีด+มึนทั้งวง" },
	{ name = "ลำแสงเพลิง Phoenix Ray", kind = "beam", cd = 3.5, width = 5, desc = "ลำแสงเพลิงเส้นใหญ่" },
	{ name = "เสี้ยวจันทร์ Moon Shards", kind = "radial", cd = 3, n = 12, desc = "เสี้ยวจันทร์ 12 ทิศ" },
	{ name = "ดอกเนบิวลา Nebula Bloom", kind = "burn", cd = 6, r = 12, heal = 0.1, desc = "วงเนบิวลาเผา+ฮีล" },
	{ name = "ลูกเห็บตก Hail Fall", kind = "lob", cd = 5, r = 7, n = 5, desc = "ลูกเห็บตก 5 ลูก" },
	{ name = "คลื่นยักษ์ Tidal Splash", kind = "aoe", cd = 6, r = 16, knock = 14, desc = "คลื่นซัดทั้งสนาม" },
	{ name = "พายุขด Storm Coil", kind = "chain", cd = 4, n = 8, desc = "สายฟ้าขด 8 ตัว" },
	{ name = "โนวาสายรุ้ง Rainbow Nova", kind = "aoe", cd = 5, r = 18, burn = true, heal = 0.08, desc = "ระเบิดรุ้ง+ไฟ+ฮีล" },
}
for i, s in ipairs(Pets.Skills) do
	if P[i] then P[i].skill = s end
end

Pets.MAX_STARS = 5
-- power grows with tier (exponential-ish), level, and stars (+50% per star)
function Pets.power(tier, level, stars)
	return (4 + tier * 2.2) * (1.12 ^ (tier - 1)) ^ 0.6 * (1 + (level - 1) * 0.04) * (1 + 0.5 * (stars or 0))
end

-- breeding: how long an egg takes in the nursery (seconds)
function Pets.breedTime(tierA, tierB)
	return math.floor(math.min(7200, 600 * (1 + (tierA + tierB) / 20)))
end

function Pets.xpForLevel(level)
	return math.floor(20 + level * 12 + level * level * 0.8)
end

-- egg odds (coins egg / premium egg). Premium is a paid random item: odds are shown in the UI.
Pets.Eggs = {
	Basic = { name = "ไข่ธรรมดา", price = 250, currency = "Coins", pity = { soft = 40, hard = 70 }, odds = { { 1, 40 }, { 2, 25 }, { 3, 15 }, { 4, 10 }, { 5, 6 }, { 6, 3 }, { 7, 1 } } },
	Shiny = { name = "ไข่แวววาว", price = 1500, currency = "Coins", pity = { soft = 30, hard = 55 }, odds = { { 4, 30 }, { 5, 22 }, { 6, 16 }, { 7, 12 }, { 8, 9 }, { 9, 6 }, { 10, 4 }, { 11, 1 } } },
	Star = { name = "ไข่ดาว (เติม)", price = 0, currency = "Robux", product = "StarEgg", pity = { soft = 20, hard = 40 }, odds = { { 8, 30 }, { 9, 22 }, { 10, 16 }, { 11, 12 }, { 12, 9 }, { 13, 6 }, { 14, 4 }, { 15, 1 } } },
}

-- Pity (bad-luck protection): the base odds never change; only the unlucky tail does.
-- "Jackpot" = the two rarest tiers of an egg. After `soft` hatches in a row without one, each further
-- hatch adds +3 percentage points to the jackpot chance, and hatch number `hard` is a guaranteed jackpot.
Pets.PITY_STEP = 3
function Pets.jackpotTier(eggId)
	local odds = Pets.Eggs[eggId].odds
	return odds[#odds - 1][1]
end
function Pets.isJackpot(eggId, tier) return tier >= Pets.jackpotTier(eggId) end
function Pets.rollEgg(eggId, rng, misses)
	rng = rng or Random.new()
	local egg = Pets.Eggs[eggId]
	misses = misses or 0
	local list, total, jack = {}, 0, 0
	local jt = Pets.jackpotTier(eggId)
	for _, o in ipairs(egg.odds) do
		table.insert(list, { o[1], o[2] })
		total += o[2]
		if o[1] >= jt then jack += o[2] end
	end
	local pity = egg.pity
	if pity and misses + 1 >= pity.hard then
		-- guaranteed: only the jackpot tiers stay in the pool
		for _, o in ipairs(list) do if o[1] < jt then o[2] = 0 end end
	elseif pity and misses >= pity.soft then
		local want = math.min(100, jack / total * 100 + (misses - pity.soft + 1) * Pets.PITY_STEP)
		local k = want / 100 * total / jack -- scale jackpot weights, the rest keep their share of what is left
		local rest = (total - jack * k) / (total - jack)
		for _, o in ipairs(list) do o[2] *= (o[1] >= jt) and k or rest end
	end
	total = 0
	for _, o in ipairs(list) do total += o[2] end
	local r = rng:NextNumber() * total
	for _, o in ipairs(list) do
		r -= o[2]
		if r <= 0 and o[2] > 0 then return o[1] end
	end
	return list[#list][1]
end

return Pets
