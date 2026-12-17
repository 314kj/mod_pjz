-- 630 shop items, built from 30 item families x 21 traits (prefixes).
-- Each family has its own icon, card pattern and stat focus; each prefix adds stats,
-- a drawback or a special effect. Tier comes from the prefix.
local Rarity = require(script.Parent.Rarity)
local Stats = require(script.Parent.Stats)

local Items = {}

-- pattern = the background decoration drawn on the item card (see client ItemCard)
Items.Families = {
	{ key = "Seed", name = "Sunflower Seed", icon = "🌻", pattern = "petals", stats = { Harvest = 3, MaxHP = 3 } },
	{ key = "Cheese", name = "Cheese Wedge", icon = "🧀", pattern = "holes", stats = { MaxHP = 6, Regen = 1 } },
	{ key = "Glow", name = "Glow Wand", icon = "✨", pattern = "sparkles", stats = { AttackSpeed = 4 } },
	{ key = "Mic", name = "Microphone", icon = "🎤", pattern = "notes", stats = { Damage = 4 } },
	{ key = "Phones", name = "Headphones", icon = "🎧", pattern = "waves", stats = { Range = 3, AttackSpeed = 2 } },
	{ key = "Sneaker", name = "Sneakers", icon = "👟", pattern = "stripes", stats = { Speed = 3, Dodge = 1 } },
	{ key = "Teddy", name = "Teddy Bear", icon = "🧸", pattern = "stitches", stats = { Armor = 1, MaxHP = 4 } },
	{ key = "Magnet", name = "Magnet", icon = "🧲", pattern = "rings", stats = { Pickup = 5, Harvest = 1 } },
	{ key = "Crown", name = "Crown", icon = "👑", pattern = "diamonds", stats = { Crit = 3, Sanity = 2 } },
	{ key = "Cupcake", name = "Cupcake", icon = "🧁", pattern = "sprinkles", stats = { Regen = 1, LifeSteal = 1 } },
	{ key = "Pizza", name = "Pizza Slice", icon = "🍕", pattern = "dots", stats = { MaxHP = 4, Damage = 2 } },
	{ key = "Lolli", name = "Lollipop", icon = "🍭", pattern = "swirl", stats = { Sanity = 3, Regen = 1 } },
	{ key = "Bow", name = "Ribbon Bow", icon = "🎀", pattern = "hearts", stats = { Dodge = 2, Sanity = 1 } },
	{ key = "Rocket", name = "Rocket", icon = "🚀", pattern = "stars", stats = { Speed = 2, Range = 3 } },
	{ key = "Gem", name = "Gem", icon = "💎", pattern = "facets", stats = { Crit = 2, Damage = 2 } },
	{ key = "Shield", name = "Shield", icon = "🛡️", pattern = "chevrons", stats = { Armor = 2 } },
	{ key = "Battery", name = "Battery", icon = "🔋", pattern = "bolts", stats = { AttackSpeed = 3, Armor = 1 } },
	{ key = "Orb", name = "Crystal Ball", icon = "🔮", pattern = "rings", stats = { Sanity = 3, Crit = 1 } },
	{ key = "Paw", name = "Paw Charm", icon = "🐾", pattern = "paws", stats = { PetPower = 6, Speed = 1 } },
	{ key = "Bone", name = "Chew Bone", icon = "🦴", pattern = "stitches", stats = { PetPower = 4, Armor = 1 } },
	{ key = "Bolt", name = "Thunder Bolt", icon = "⚡", pattern = "bolts", stats = { AttackSpeed = 2, Damage = 2 } },
	{ key = "Heart", name = "Heart Locket", icon = "💖", pattern = "hearts", stats = { MaxHP = 3, LifeSteal = 1 } },
	{ key = "Star", name = "Lucky Star", icon = "⭐", pattern = "stars", stats = { Sanity = 2, Crit = 2 } },
	{ key = "Pad", name = "Game Pad", icon = "🎮", pattern = "pixels", stats = { Range = 2, Crit = 2 } },
	{ key = "Donut", name = "Donut", icon = "🍩", pattern = "sprinkles", stats = { Regen = 1, Harvest = 2 } },
	{ key = "Camera", name = "Camera", icon = "📸", pattern = "dots", stats = { Range = 3, Damage = 1 } },
	{ key = "Balloon", name = "Balloon", icon = "🎈", pattern = "swirl", stats = { Dodge = 2, Pickup = 3 } },
	{ key = "Moon", name = "Moon Charm", icon = "🌙", pattern = "stars", stats = { Crit = 2, Dodge = 1 } },
	{ key = "Clover", name = "Calm Clover", icon = "🍀", pattern = "petals", stats = { Sanity = 3, Harvest = 1 } },
	{ key = "Hourglass", name = "Hourglass", icon = "⏳", pattern = "waves", stats = { AttackSpeed = 2, Regen = 1 } },
}

-- effect ids are handled in the server Combat module
Items.Effects = {
	explode = "ฆ่าแล้วมีโอกาสระเบิดเป็นวง",
	chain = "ตีแล้วมีโอกาสช็อตไฟฟ้ากระโดด",
	freeze = "ตีแล้วมีโอกาสทำให้ช้าลง",
	heal_kill = "ฆ่าแล้วมีโอกาสฟื้นเลือด",
	burn = "ตีแล้วมีโอกาสติดไฟ",
	coinrain = "ฆ่าแล้วมีโอกาสได้เมล็ดเพิ่ม",
	thorns = "สะท้อนดาเมจกลับใส่ศัตรู",
	shield_wave = "เริ่มทุก wave ด้วยโล่",
	lucky_crit = "คริแล้วฟื้นเลือด",
	lastgasp = "ตายแล้วฟื้นได้ 1 ครั้งต่อรอบ",
}

Items.Prefixes = {
	-- tier 1
	{ key = "Tiny", icon = "🔹", tier = 1, stats = {} },
	{ key = "Sleepy", icon = "😴", tier = 1, stats = { MaxHP = 6, Speed = -3 } },
	{ key = "Sparkly", icon = "💫", tier = 1, stats = { Sanity = 2 } },
	{ key = "Spicy", icon = "🌶️", tier = 1, stats = { Damage = 3, Regen = -1 } },
	{ key = "Comfy", icon = "☁️", tier = 1, stats = { Armor = 1 }, effect = "shield_wave" },
	{ key = "Bouncy", icon = "🏀", tier = 1, stats = { Dodge = 2 } },
	{ key = "Shiny", icon = "🌟", tier = 1, stats = { Crit = 1 }, effect = "lucky_crit" },
	-- tier 2
	{ key = "Explosive", icon = "💥", tier = 2, stats = { Damage = 2 }, effect = "explode" },
	{ key = "Electric", icon = "🔌", tier = 2, stats = { AttackSpeed = 2 }, effect = "chain" },
	{ key = "Frosty", icon = "❄️", tier = 2, stats = { Armor = 1 }, effect = "freeze" },
	{ key = "Hungry", icon = "🍖", tier = 2, stats = { MaxHP = 3 }, effect = "heal_kill" },
	{ key = "Mindful", icon = "🧘", tier = 2, stats = { Sanity = 6 } },
	{ key = "Turbo", icon = "💨", tier = 2, stats = { AttackSpeed = 6, Armor = -1 } },
	-- tier 3
	{ key = "Burning", icon = "🔥", tier = 3, stats = { Damage = 4 }, effect = "burn" },
	{ key = "Golden", icon = "💰", tier = 3, stats = { Harvest = 6 }, effect = "coinrain" },
	{ key = "Vampire", icon = "🦇", tier = 3, stats = { LifeSteal = 3, MaxHP = -4 } },
	{ key = "Prickly", icon = "🌵", tier = 3, stats = { Armor = 2 }, effect = "thorns" },
	{ key = "Superstar", icon = "🎆", tier = 3, stats = { Damage = 6, Crit = 3, Sanity = -3 } },
	-- tier 4
	{ key = "Immortal", icon = "👼", tier = 4, stats = { MaxHP = 10 }, effect = "lastgasp" },
	{ key = "Galaxy", icon = "🌌", tier = 4, stats = { Damage = 5, AttackSpeed = 5, Crit = 3, Sanity = 4 } },
	{ key = "Chaos", icon = "🎲", tier = 4, stats = { Damage = 18, AttackSpeed = 12, Sanity = -10, Armor = -3 } },
}

Items.BONUS_SCALE = 0.65
Items.List = {}
Items.ById = {}
Items.ByTier = { {}, {}, {}, {} }

for fi, fam in ipairs(Items.Families) do
	for pi, pre in ipairs(Items.Prefixes) do
		local mult = Rarity.StatMult[pre.tier]
		local stats = {}
		for k, v in pairs(fam.stats) do
			stats[k] = math.floor(v * mult + 0.5)
		end
		for k, v in pairs(pre.stats) do
			-- drawbacks stay flat, bonuses scale a little with tier
			local add = v > 0 and math.floor(v * (1 + (pre.tier - 1) * 0.25) + 0.5) or v
			stats[k] = (stats[k] or 0) + add
		end
		if pre.key == "Tiny" then
			-- "Tiny" items are cheap but focused: +50% of the family stat
			for k, v in pairs(fam.stats) do
				stats[k] = math.floor(v * 1.5 + 0.5)
			end
		end
		-- shop items were too strong: bonuses are scaled down, drawbacks stay as they are
		for k, v in pairs(stats) do
			if v > 0 then stats[k] = math.max(1, math.floor(v * Items.BONUS_SCALE + 0.5)) end
		end
		local id = pre.key .. fam.key
		local item = {
			id = id,
			index = #Items.List + 1,
			name = pre.key .. " " .. fam.name,
			icon = fam.icon,
			badge = pre.icon,
			pattern = fam.pattern,
			family = fam.key,
			tier = pre.tier,
			stats = stats,
			effect = pre.effect,
			price = math.floor((14 + (fi % 5) * 2 + (pi % 3)) * Rarity.PriceMult[pre.tier]),
		}
		local lines = Stats.describe(stats)
		if item.effect then
			table.insert(lines, "★ " .. Items.Effects[item.effect])
		end
		item.desc = table.concat(lines, "\n")
		table.insert(Items.List, item)
		Items.ById[id] = item
		table.insert(Items.ByTier[pre.tier], item)
	end
end

Items.Count = #Items.List

function Items.random(tier, rng)
	rng = rng or Random.new()
	local list = Items.ByTier[tier]
	return list[rng:NextInteger(1, #list)]
end

return Items
