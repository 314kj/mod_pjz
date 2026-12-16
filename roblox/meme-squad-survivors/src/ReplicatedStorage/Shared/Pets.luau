-- 32 pet tiers, from a weak chick up to a round cute dragon.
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

Pets.Tiers = P
Pets.COUNT = #P

-- power grows with tier (exponential-ish) and level
function Pets.power(tier, level)
	return (4 + tier * 2.2) * (1.12 ^ (tier - 1)) ^ 0.6 * (1 + (level - 1) * 0.04)
end

function Pets.xpForLevel(level)
	return math.floor(20 + level * 12 + level * level * 0.8)
end

-- egg odds (coins egg / premium egg). Premium is a paid random item: odds are shown in the UI.
Pets.Eggs = {
	Basic = { name = "ไข่ธรรมดา", price = 250, currency = "Coins", odds = { { 1, 40 }, { 2, 25 }, { 3, 15 }, { 4, 10 }, { 5, 6 }, { 6, 3 }, { 7, 1 } } },
	Shiny = { name = "ไข่แวววาว", price = 1500, currency = "Coins", odds = { { 4, 30 }, { 5, 22 }, { 6, 16 }, { 7, 12 }, { 8, 9 }, { 9, 6 }, { 10, 4 }, { 11, 1 } } },
	Star = { name = "ไข่ดาว (เติม)", price = 0, currency = "Robux", product = "StarEgg", odds = { { 8, 30 }, { 9, 22 }, { 10, 16 }, { 11, 12 }, { 12, 9 }, { 13, 6 }, { 14, 4 }, { 15, 1 } } },
}

function Pets.rollEgg(eggId, rng)
	rng = rng or Random.new()
	local egg = Pets.Eggs[eggId]
	local total = 0
	for _, o in ipairs(egg.odds) do total += o[2] end
	local r = rng:NextNumber() * total
	for _, o in ipairs(egg.odds) do
		r -= o[2]
		if r <= 0 then return o[1] end
	end
	return egg.odds[1][1]
end

return Pets
