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
	MicDrop = { name = "Mic Drop", icon = "🎤", kind = "bomb", dmg = { 16, 26, 40, 62 }, cd = 2.2, range = 45, radius = { 8, 9, 10, 12 }, traits = { "Idol", "Brawler" }, color = Color3.fromRGB(255, 180, 40), desc = "ทิ้งไมค์ระเบิดเป็นวง" },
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

---------------------------------------------------------------- elements + reactions
-- Every weapon carries an element (auto attacks mark enemies with it). Hitting a marked enemy with a
-- different element triggers a reaction.
Weapons.Elements = {
	Fire = { name = "ไฟ", icon = "🔥", color = Color3.fromRGB(255, 130, 40) },
	Ice = { name = "น้ำแข็ง", icon = "❄️", color = Color3.fromRGB(120, 220, 255) },
	Thunder = { name = "สายฟ้า", icon = "⚡", color = Color3.fromRGB(255, 240, 90) },
	Holy = { name = "ศักดิ์สิทธิ์", icon = "🌟", color = Color3.fromRGB(255, 250, 200) },
	Arcane = { name = "อาร์เคน", icon = "🔮", color = Color3.fromRGB(200, 120, 255) },
}
Weapons.ElementOf = { Seed = "Ice", Hammer = nil, Bubble = "Ice", Glow = "Holy", Confetti = "Fire", Boomerang = "Holy", Disco = "Arcane", MicDrop = "Thunder", Guitar = "Thunder", Laser = "Arcane", Mortar = "Fire", Spatula = "Fire" }
-- reaction for an (old mark, new hit) pair, order-independent
Weapons.Reactions = {
	["Fire+Ice"] = { name = "ละลาย! MELT", kind = "melt", desc = "ดาเมจ x2.5" },
	["Fire+Thunder"] = { name = "โอเวอร์โหลด! OVERLOAD", kind = "overload", desc = "ระเบิดเป็นวง" },
	["Ice+Thunder"] = { name = "ช็อตแช่แข็ง! SUPERCONDUCT", kind = "stun", desc = "มึน 2 วิ" },
	["Arcane+Fire"] = { name = "เปลวอาร์เคน! HEXFIRE", kind = "spread", desc = "ไฟลามไปรอบๆ" },
	["Arcane+Ice"] = { name = "คริสตัล! SHATTER", kind = "melt", desc = "ดาเมจ x2.5" },
	["Arcane+Thunder"] = { name = "พายุอาร์เคน! STORM", kind = "chain", desc = "สายฟ้ากระโดด" },
	["Fire+Holy"] = { name = "ไฟชำระ! PURGE", kind = "heal", desc = "ฮีลผู้เล่น" },
	["Holy+Ice"] = { name = "แสงเยือกแข็ง! GLACIER", kind = "heal", desc = "ฮีลผู้เล่น" },
	["Holy+Thunder"] = { name = "สายฟ้าสวรรค์! SMITE", kind = "overload", desc = "ระเบิดแสง" },
	["Arcane+Holy"] = { name = "พรอาร์เคน! BLESS", kind = "heal", desc = "ฮีลผู้เล่น" },
}
function Weapons.reaction(a, b)
	if not a or not b or a == b then return nil end
	local k = a < b and (a .. "+" .. b) or (b .. "+" .. a)
	return Weapons.Reactions[k]
end

---------------------------------------------------------------- active skills (press 1/2/3)
-- class: "sword" (melee moves), "magic" (cast spells), "heal" (support). cast = seconds of casting before it fires.
-- anim: what the character does: "spin" (whirl), "cheer" (arms up cast), "point", "dance" (song), "jump"
Weapons.Skills = {
	Seed = { name = "พายุเมล็ด Seed Storm", class = "magic", element = "Ice", cast = 0.4, cd = 6, kind = "radial", n = 16, mult = 1.2, anim = "point" },
	Hammer = { name = "ทอร์นาโดค้อน Whirlwind", class = "sword", element = nil, cast = 0, cd = 7, kind = "whirl", r = 11, hits = 4, mult = 1.0, anim = "spin" },
	Bubble = { name = "คุกฟองสบู่ Bubble Prison", class = "magic", element = "Ice", cast = 0.8, cd = 10, kind = "freeze", r = 13, t = 2.5, mult = 0.8, anim = "cheer" },
	Glow = { name = "เพลงปลุกใจ Hype Song", class = "heal", element = "Holy", cast = 1.0, cd = 14, kind = "song", heal = 0.25, atk = 0.4, t = 5, anim = "dance" },
	Confetti = { name = "ระเบิดกระดาษ Confetti Bomb", class = "magic", element = "Fire", cast = 0.5, cd = 7, kind = "multibomb", n = 3, r = 8, mult = 2.0, anim = "point" },
	Boomerang = { name = "ห่าฝนหัวใจ Heart Barrage", class = "sword", element = "Holy", cast = 0.2, cd = 8, kind = "radial", n = 10, mult = 1.5, anim = "spin" },
	Disco = { name = "ดิสโก้ลุกไฟ Disco Inferno", class = "magic", element = "Fire", cast = 0.6, cd = 10, kind = "firering", r = 10, t = 4, mult = 0.6, anim = "dance" },
	MicDrop = { name = "อังกอร์ดรอป Encore Drop", class = "magic", element = "Thunder", cast = 1.0, cd = 9, kind = "bigbomb", r = 15, mult = 4.0, anim = "cheer" },
	Guitar = { name = "พาวเวอร์คอร์ด Power Chord", class = "magic", element = "Thunder", cast = 0.5, cd = 7, kind = "chain", n = 12, mult = 1.6, anim = "cheer" },
	Laser = { name = "สปอตไลต์กวาด Spotlight Sweep", class = "magic", element = "Arcane", cast = 0.7, cd = 10, kind = "sweep", len = 45, mult = 2.2, anim = "point" },
	Mortar = { name = "งานเลี้ยงฟื้นฟู Healing Feast", class = "heal", element = "Holy", cast = 1.2, cd = 15, kind = "heal", heal = 0.35, regen = 4, t = 6, anim = "cheer" },
	Spatula = { name = "แฟลมเบ้ Flambé Slash", class = "sword", element = "Fire", cast = 0, cd = 6, kind = "cone", r = 14, mult = 2.4, anim = "spin" },
}
Weapons.ClassInfo = {
	sword = { name = "ดาบ", icon = "⚔️", color = Color3.fromRGB(255, 160, 90) },
	magic = { name = "เวท", icon = "🔮", color = Color3.fromRGB(190, 120, 255) },
	heal = { name = "ฮีล", icon = "💚", color = Color3.fromRGB(120, 255, 170) },
}
Weapons.SKILL_SLOTS = 3

-- the active skills a weapon list unlocks: first 3 different weapon types, best tier of each
function Weapons.skillSlots(list)
	local slots, seen = {}, {}
	for _, w in ipairs(list) do
		if not seen[w.type] and Weapons.Skills[w.type] then
			seen[w.type] = true
			local best = w.tier
			for _, o in ipairs(list) do if o.type == w.type then best = math.max(best, o.tier) end end
			table.insert(slots, { type = w.type, tier = best })
			if #slots >= Weapons.SKILL_SLOTS then break end
		end
	end
	return slots
end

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
