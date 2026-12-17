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
}

-- bosses every 10 waves (cycles, getting stronger)
Enemies.Bosses = {
	{ id = "KingChonk", name = "King Chonkers", hp = 900, speed = 6, dmg = 22, size = 3.2, xp = 60, seeds = 60,
		fur = Color3.fromRGB(240, 170, 90), belly = Color3.fromRGB(255, 235, 200), outfit = { "crown", "cape", "bib" }, skills = { "slam", "summon" } },
	{ id = "CaptainCheeks", name = "Captain Cheeks", hp = 1300, speed = 7, dmg = 24, size = 3.0, xp = 80, seeds = 80,
		fur = Color3.fromRGB(160, 110, 70), belly = Color3.fromRGB(230, 200, 160), outfit = { "pirate", "eyepatch", "cape" }, skills = { "spitstorm", "dash" } },
	{ id = "MechaHam", name = "Mecha-Ham 3000", hp = 1800, speed = 6, dmg = 28, size = 3.4, xp = 100, seeds = 100,
		fur = Color3.fromRGB(190, 200, 215), belly = Color3.fromRGB(120, 230, 255), outfit = { "robot", "antenna" }, skills = { "laser", "shield", "summon" } },
	{ id = "DivaSqueaks", name = "Diva Squeaks", hp = 2400, speed = 8, dmg = 30, size = 3.0, xp = 130, seeds = 130,
		fur = Color3.fromRGB(255, 170, 220), belly = Color3.fromRGB(255, 235, 250), outfit = { "tiara", "shades", "cape" }, skills = { "hype", "spitstorm", "blink" } },
}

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
