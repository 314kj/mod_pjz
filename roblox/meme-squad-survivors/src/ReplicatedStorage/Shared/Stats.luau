-- Stat definitions shared by items, talents, level-ups, pets.
-- "Sanity" (สติ) replaces the usual Luck stat: higher Sanity = better rarity rolls.
local Stats = {}

Stats.List = {
	{ id = "MaxHP", name = "เลือดสูงสุด", short = "HP", base = 20, fmt = "%+d", color = Color3.fromRGB(255, 90, 120) },
	{ id = "Regen", name = "ฟื้นเลือด/5วิ", short = "Regen", base = 0, fmt = "%+d", color = Color3.fromRGB(120, 255, 160) },
	{ id = "LifeSteal", name = "ดูดเลือด %", short = "Steal", base = 0, fmt = "%+d%%", color = Color3.fromRGB(255, 60, 90) },
	{ id = "Damage", name = "ดาเมจ %", short = "Dmg", base = 0, fmt = "%+d%%", color = Color3.fromRGB(255, 150, 60) },
	{ id = "AttackSpeed", name = "ความเร็วโจมตี %", short = "AtkSpd", base = 0, fmt = "%+d%%", color = Color3.fromRGB(255, 220, 90) },
	{ id = "Crit", name = "คริติคอล %", short = "Crit", base = 5, fmt = "%+d%%", color = Color3.fromRGB(255, 100, 220) },
	{ id = "Range", name = "ระยะโจมตี", short = "Range", base = 0, fmt = "%+d", color = Color3.fromRGB(120, 200, 255) },
	{ id = "Armor", name = "เกราะ", short = "Armor", base = 0, fmt = "%+d", color = Color3.fromRGB(170, 170, 210) },
	{ id = "Dodge", name = "หลบหลีก %", short = "Dodge", base = 0, fmt = "%+d%%", color = Color3.fromRGB(140, 255, 255) },
	{ id = "Speed", name = "ความเร็ววิ่ง %", short = "Speed", base = 0, fmt = "%+d%%", color = Color3.fromRGB(100, 255, 200) },
	{ id = "Sanity", name = "ค่าสติ", short = "สติ", base = 0, fmt = "%+d", color = Color3.fromRGB(190, 140, 255) },
	{ id = "Harvest", name = "เก็บเกี่ยว", short = "Harvest", base = 0, fmt = "%+d", color = Color3.fromRGB(255, 215, 80) },
	{ id = "Pickup", name = "ระยะดูดของ", short = "Pickup", base = 0, fmt = "%+d", color = Color3.fromRGB(255, 240, 160) },
	{ id = "PetPower", name = "พลังสัตว์เลี้ยง %", short = "Pet", base = 0, fmt = "%+d%%", color = Color3.fromRGB(255, 170, 230) },
}

Stats.ById = {}
for i, s in ipairs(Stats.List) do
	s.order = i
	Stats.ById[s.id] = s
end

function Stats.blank()
	local t = {}
	for _, s in ipairs(Stats.List) do
		t[s.id] = 0
	end
	return t
end

function Stats.base()
	local t = {}
	for _, s in ipairs(Stats.List) do
		t[s.id] = s.base
	end
	return t
end

function Stats.add(into, from, mult)
	mult = mult or 1
	for k, v in pairs(from) do
		if into[k] ~= nil then
			into[k] += v * mult
		end
	end
	return into
end

function Stats.describe(stats)
	local parts = {}
	local sorted = {}
	for k, v in pairs(stats) do
		if v ~= 0 and Stats.ById[k] then
			table.insert(sorted, k)
		end
	end
	table.sort(sorted, function(a, b) return Stats.ById[a].order < Stats.ById[b].order end)
	for _, k in ipairs(sorted) do
		local s = Stats.ById[k]
		table.insert(parts, string.format(s.fmt, math.floor(stats[k] + 0.5)) .. " " .. s.name)
	end
	return parts
end

-- real gameplay numbers derived from the stat sheet
function Stats.derive(s)
	return {
		maxHP = math.max(1, 80 + s.MaxHP),
		regenPerSec = math.max(0, s.Regen) / 5,
		lifeSteal = math.clamp(s.LifeSteal, 0, 50) / 100,
		dmgMult = math.max(0.1, 1 + s.Damage / 100),
		atkSpeedMult = math.max(0.2, 1 + s.AttackSpeed / 100),
		crit = math.clamp(s.Crit, 0, 100) / 100,
		rangeAdd = s.Range,
		armorReduce = s.Armor >= 0 and (s.Armor / (s.Armor + 15)) or (s.Armor / 15),
		dodge = math.clamp(s.Dodge, 0, 60) / 100,
		walkSpeed = math.clamp(22 * (1 + s.Speed / 100), 10, 50),
		sanity = s.Sanity,
		harvest = s.Harvest,
		pickup = math.max(4, 10 + s.Pickup),
		petMult = math.max(0, 1 + s.PetPower / 100),
	}
end

return Stats
