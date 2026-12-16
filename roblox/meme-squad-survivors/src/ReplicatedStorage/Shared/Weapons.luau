-- Weapons: 12 types x 4 tiers. Two weapons of the same type and tier fuse into the next tier.
-- Each weapon carries traits; owning several weapons of a trait unlocks a set bonus.
local Weapons = {}

Weapons.MAX = 6

-- kind decides behaviour in server Combat:
-- melee = arc sweep around player, shot = single projectile, spread = several projectiles,
-- aura = damage pulse around player, bomb = AoE at target, orbit = balls circling player,
-- chain = lightning bouncing between enemies, beam = line through everything,
-- boomerang = flies out and back piercing, mortar = lobbed AoE that leaves fire
Weapons.Types = {
	Hammer = { name = "Squeaky Hammer", icon = "🔨", kind = "melee", dmg = { 12, 20, 32, 50 }, cd = 1.0, range = 9, traits = { "Brawler" }, color = Color3.fromRGB(255, 120, 160), desc = "ทุบเป็นวงรอบตัว" },
	Seed = { name = "Seed Blaster", icon = "🌱", kind = "shot", dmg = { 6, 10, 16, 26 }, cd = 0.55, range = 40, speed = 90, traits = { "Party" }, color = Color3.fromRGB(150, 255, 120), desc = "ยิงเมล็ดใส่ตัวใกล้สุด" },
	Bubble = { name = "Bubble Wand", icon = "💧", kind = "shot", dmg = { 8, 13, 20, 32 }, cd = 0.9, range = 38, speed = 35, pierce = 3, size = 2.2, traits = { "Magic" }, color = Color3.fromRGB(160, 230, 255), desc = "ฟองช้าแต่ทะลุ 3 ตัว" },
	Glow = { name = "Glow Stick Ring", icon = "💡", kind = "aura", dmg = { 4, 7, 11, 17 }, cd = 0.6, range = 11, traits = { "Idol" }, color = Color3.fromRGB(255, 240, 120), desc = "แสงรอบตัวทำดาเมจต่อเนื่อง" },
	Confetti = { name = "Confetti Cannon", icon = "🎉", kind = "spread", dmg = { 4, 7, 11, 17 }, cd = 1.1, range = 30, speed = 80, count = { 3, 4, 5, 6 }, traits = { "Party", "Idol" }, color = Color3.fromRGB(255, 120, 220), desc = "ยิงกระจายหลายนัด" },
	Boomerang = { name = "Heart Boomerang", icon = "💘", kind = "boomerang", dmg = { 9, 15, 24, 38 }, cd = 1.4, range = 32, speed = 55, traits = { "Idol" }, color = Color3.fromRGB(255, 80, 140), desc = "ขว้างไปแล้ววนกลับ ทะลุทุกตัว" },
	Disco = { name = "Disco Orbit", icon = "🌐", kind = "orbit", dmg = { 6, 10, 15, 24 }, cd = 0.35, range = 8, count = { 2, 3, 3, 4 }, traits = { "Magic", "Party" }, color = Color3.fromRGB(200, 200, 255), desc = "ลูกบอลดิสโก้หมุนรอบตัว" },
	MicDrop = { name = "Mic Drop", icon = "🎤", kind = "bomb", dmg = { 16, 26, 40, 62 }, cd = 2.2, range = 45, radius = { 8, 9, 10, 12 }, traits = { "Idol", "Brawler" }, color = Color3.fromRGB(255, 70, 70), desc = "ทิ้งไมค์ระเบิดเป็นวง" },
	Guitar = { name = "Thunder Guitar", icon = "🎸", kind = "chain", dmg = { 8, 13, 20, 32 }, cd = 1.2, range = 34, bounces = { 3, 4, 5, 7 }, traits = { "Tech", "Idol" }, color = Color3.fromRGB(120, 200, 255), desc = "สายฟ้ากระโดดหลายตัว" },
	Laser = { name = "Laser Lightstick", icon = "🔦", kind = "beam", dmg = { 10, 16, 25, 40 }, cd = 1.5, range = 48, traits = { "Tech" }, color = Color3.fromRGB(255, 60, 255), desc = "เลเซอร์ทะลุเป็นเส้น" },
	Mortar = { name = "Cupcake Mortar", icon = "🧁", kind = "mortar", dmg = { 12, 20, 30, 46 }, cd = 2.0, range = 42, radius = { 7, 8, 9, 10 }, traits = { "Chef" }, color = Color3.fromRGB(255, 170, 200), desc = "ยิงคัพเค้กโค้ง ระเบิด+ไฟ" },
	Spatula = { name = "Spatula Slap", icon = "🍳", kind = "melee", dmg = { 10, 17, 27, 42 }, cd = 0.8, range = 8, traits = { "Chef", "Brawler" }, color = Color3.fromRGB(255, 200, 120), desc = "ตบเร็ว ฟื้นเลือดเมื่อฆ่า", healOnKill = 1 },
}

Weapons.Order = { "Seed", "Hammer", "Bubble", "Glow", "Confetti", "Boomerang", "Disco", "MicDrop", "Guitar", "Laser", "Mortar", "Spatula" }

Weapons.BasePrice = { 18, 40, 75, 130 }

Weapons.Traits = {
	Idol = { name = "Idol", icon = "🎤", color = Color3.fromRGB(255, 90, 200), steps = { { 2, { AttackSpeed = 10 } }, { 4, { AttackSpeed = 25, Crit = 5 } }, { 6, { AttackSpeed = 45, Crit = 10 } } } },
	Party = { name = "Party", icon = "🎉", color = Color3.fromRGB(255, 200, 60), steps = { { 2, { Harvest = 5, Sanity = 5 } }, { 4, { Harvest = 15, Sanity = 12 } } } },
	Magic = { name = "Magic", icon = "🔮", color = Color3.fromRGB(170, 110, 255), steps = { { 2, { Damage = 10 } }, { 4, { Damage = 25, Range = 5 } } } },
	Tech = { name = "Tech", icon = "🤖", color = Color3.fromRGB(80, 220, 255), steps = { { 2, { Crit = 8 } }, { 4, { Crit = 18, AttackSpeed = 10 } } } },
	Chef = { name = "Chef", icon = "🍳", color = Color3.fromRGB(255, 150, 100), steps = { { 2, { Regen = 3, LifeSteal = 2 } }, { 4, { Regen = 8, LifeSteal = 5 } } } },
	Brawler = { name = "Brawler", icon = "💪", color = Color3.fromRGB(255, 90, 90), steps = { { 2, { MaxHP = 15, Armor = 2 } }, { 4, { MaxHP = 35, Armor = 5 } } } },
}

function Weapons.price(typeId, tier, wave)
	return math.floor(Weapons.BasePrice[tier] * (1 + (wave or 1) * 0.06))
end

-- trait counts and active bonuses for a weapon list { {type=, tier=}, ... }
function Weapons.traitBonuses(list)
	local counts = {}
	for _, w in ipairs(list) do
		for _, t in ipairs(Weapons.Types[w.type].traits) do
			counts[t] = (counts[t] or 0) + 1
		end
	end
	local bonus, active = {}, {}
	for t, n in pairs(counts) do
		local best
		for _, step in ipairs(Weapons.Traits[t].steps) do
			if n >= step[1] then best = step end
		end
		active[t] = { count = n, level = best and best[1] or 0 }
		if best then
			for k, v in pairs(best[2]) do
				bonus[k] = (bonus[k] or 0) + v
			end
		end
	end
	return bonus, active
end

return Weapons
