-- Builds a fat, derpy hamster out of parts, then dresses it up.
-- Front of the model is -Z (CFrame.lookAt faces -Z).
local Build = require(game:GetService("ReplicatedStorage").Shared.Build)

local HamsterBuilder = {}

local PINK = Color3.fromRGB(255, 160, 180)
local BLACK = Color3.fromRGB(25, 20, 30)
local WHITE = Color3.fromRGB(240, 236, 228) -- off-white: pure white clips to a glowing blob under bright map lighting
local EYE = Color3.fromRGB(255, 255, 255)
local GOLD = Color3.fromRGB(255, 200, 60)
-- Accessories used to be Neon. Neon + bloom on 40 enemies at once made them smear into the map, so enemy
-- trim is plain plastic now; glow is reserved for attacks and pickups (things the player must react to).
local NEON = Enum.Material.SmoothPlastic

local function C(x, y, z, rx, ry, rz)
	return CFrame.new(x, y, z) * CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
end

-- accessory builders: (model, s=scale, def) ; head top is around y = 3.4*s
local Outfit = {}

function Outfit.bib(m, s)
	Build.piece(m, "ball", Vector3.new(2.6, 1.6, 0.4) * s, C(0, 1.9 * s, -1.95 * s), WHITE)
	Build.piece(m, "ball", Vector3.new(0.6, 0.6, 0.2) * s, C(0, 1.8 * s, -2.12 * s), PINK)
end
function Outfit.headband(m, s)
	Build.piece(m, "cyl", Vector3.new(3.9, 0.45, 3.9) * s, C(0, 3.0 * s, -0.1 * s), Color3.fromRGB(255, 50, 80))
	Build.piece(m, "block", Vector3.new(0.3, 0.9, 0.2) * s, C(1.0 * s, 3.0 * s, 1.95 * s, 0, 0, 30), Color3.fromRGB(255, 50, 80))
end
function Outfit.sneakers(m, s)
	for _, x in ipairs({ -0.9, 0.9 }) do
		Build.piece(m, "block", Vector3.new(0.9, 0.5, 1.4) * s, C(x * s, 0.25 * s, -1.2 * s), WHITE)
		Build.piece(m, "block", Vector3.new(0.95, 0.15, 1.45) * s, C(x * s, 0.08 * s, -1.2 * s), Color3.fromRGB(255, 60, 100))
	end
end
function Outfit.cowboy(m, s)
	local brown = Color3.fromRGB(150, 90, 40)
	Build.piece(m, "cyl", Vector3.new(4.6, 0.2, 4.6) * s, C(0, 3.5 * s, 0), brown)
	Build.piece(m, "cyl", Vector3.new(2.4, 1.3, 2.4) * s, C(0, 4.15 * s, 0), brown)
	Build.piece(m, "cyl", Vector3.new(2.45, 0.3, 2.45) * s, C(0, 3.7 * s, 0), Color3.fromRGB(60, 30, 10))
end
function Outfit.bandana(m, s)
	Build.piece(m, "wedge", Vector3.new(2.4, 1.2, 0.3) * s, C(0, 1.3 * s, -1.95 * s, 0, 0, 180), Color3.fromRGB(230, 40, 60))
end
function Outfit.helmet(m, s)
	local steel = Color3.fromRGB(190, 195, 210)
	Build.piece(m, "ball", Vector3.new(3.8, 2.6, 3.8) * s, C(0, 3.1 * s, 0), steel, { material = Enum.Material.Metal, reflectance = 0.2 })
	Build.piece(m, "block", Vector3.new(2.6, 0.35, 0.3) * s, C(0, 2.7 * s, -1.8 * s), Color3.fromRGB(60, 60, 70))
	Build.piece(m, "block", Vector3.new(0.3, 1.2, 1.6) * s, C(0, 4.5 * s, 0), Color3.fromRGB(230, 40, 60)) -- plume
end
function Outfit.armor(m, s)
	Build.piece(m, "ball", Vector3.new(3.4, 2.2, 0.8) * s, C(0, 1.6 * s, -1.75 * s), Color3.fromRGB(190, 195, 210), { material = Enum.Material.Metal })
	Build.piece(m, "block", Vector3.new(0.5, 1.2, 0.2) * s, C(0, 1.6 * s, -2.2 * s), GOLD, { material = NEON })
	Build.piece(m, "block", Vector3.new(1.2, 0.4, 0.2) * s, C(0, 1.8 * s, -2.2 * s), GOLD, { material = NEON })
end
function Outfit.ball(m, s)
	Build.piece(m, "ball", Vector3.new(6, 6, 6) * s, C(0, 2.2 * s, 0), Color3.fromRGB(180, 240, 255), { transparency = 0.7, material = Enum.Material.Glass })
	Build.piece(m, "cyl", Vector3.new(6.05, 0.3, 6.05) * s, C(0, 2.2 * s, 0, 90, 0, 0), Color3.fromRGB(80, 200, 255), { transparency = 0.3 })
end
function Outfit.chefhat(m, s)
	Build.piece(m, "cyl", Vector3.new(2.2, 1.2, 2.2) * s, C(0, 3.9 * s, 0), WHITE)
	Build.piece(m, "ball", Vector3.new(3.0, 1.8, 3.0) * s, C(0, 4.8 * s, 0), WHITE)
end
function Outfit.apron(m, s)
	Build.piece(m, "block", Vector3.new(2.2, 2.0, 0.2) * s, C(0, 1.3 * s, -2.0 * s), WHITE)
	Build.piece(m, "block", Vector3.new(0.8, 0.5, 0.25) * s, C(0, 1.0 * s, -2.08 * s), Color3.fromRGB(255, 120, 160))
end
function Outfit.nursecap(m, s)
	Build.piece(m, "block", Vector3.new(2.2, 1.0, 1.4) * s, C(0, 3.9 * s, -0.3 * s), WHITE)
	Build.piece(m, "block", Vector3.new(0.7, 0.2, 0.1) * s, C(0, 3.95 * s, -1.02 * s), Color3.fromRGB(255, 40, 70))
	Build.piece(m, "block", Vector3.new(0.2, 0.7, 0.1) * s, C(0, 3.95 * s, -1.02 * s), Color3.fromRGB(255, 40, 70))
end
function Outfit.bag(m, s)
	Build.piece(m, "block", Vector3.new(1.4, 1.1, 0.8) * s, C(1.9 * s, 1.4 * s, 0), WHITE)
	Build.piece(m, "block", Vector3.new(0.6, 0.15, 0.85) * s, C(1.9 * s, 1.4 * s, 0), Color3.fromRGB(255, 40, 70))
end
function Outfit.partyhat(m, s)
	local cols = { Color3.fromRGB(255, 80, 200), Color3.fromRGB(80, 220, 255), Color3.fromRGB(255, 230, 80) }
	for i = 0, 4 do
		Build.piece(m, "cyl", Vector3.new(1.8 - i * 0.35, 0.45, 1.8 - i * 0.35) * s, C(0.2 * s, (3.6 + i * 0.42) * s, 0, 0, 0, -10), cols[i % 3 + 1])
	end
	Build.piece(m, "ball", Vector3.new(0.6, 0.6, 0.6) * s, C(0.55 * s, 5.8 * s, 0), WHITE)
end
function Outfit.bowtie(m, s)
	local c = Color3.fromRGB(255, 50, 120)
	Build.piece(m, "wedge", Vector3.new(0.3, 0.7, 0.7) * s, C(-0.4 * s, 1.5 * s, -2.05 * s, 0, 90, 90), c)
	Build.piece(m, "wedge", Vector3.new(0.3, 0.7, 0.7) * s, C(0.4 * s, 1.5 * s, -2.05 * s, 0, -90, -90), c)
	Build.piece(m, "ball", Vector3.new(0.35, 0.35, 0.3) * s, C(0, 1.5 * s, -2.1 * s), c)
end
function Outfit.ninjamask(m, s)
	Build.piece(m, "cyl", Vector3.new(3.95, 0.6, 3.95) * s, C(0, 2.55 * s, 0), BLACK)
	Build.piece(m, "block", Vector3.new(0.2, 0.5, 1.6) * s, C(0.4 * s, 2.5 * s, 2.3 * s, 20, 0, 0), BLACK)
end
function Outfit.scarf(m, s, def)
	local c = def and def.fur and Color3.fromRGB(80, 160, 255) or Color3.fromRGB(255, 80, 80)
	Build.piece(m, "cyl", Vector3.new(3.4, 0.5, 3.4) * s, C(0, 1.25 * s, 0), c)
	Build.piece(m, "block", Vector3.new(0.6, 1.2, 0.2) * s, C(0.7 * s, 0.7 * s, -1.7 * s, 0, 0, 10), c)
end
function Outfit.wizardhat(m, s)
	local purple = Color3.fromRGB(110, 60, 200)
	Build.piece(m, "cyl", Vector3.new(4.0, 0.2, 4.0) * s, C(0, 3.5 * s, 0), purple)
	for i = 0, 5 do
		Build.piece(m, "cyl", Vector3.new(2.3 - i * 0.36, 0.5, 2.3 - i * 0.36) * s, C(i * 0.08 * s, (3.8 + i * 0.48) * s, 0, 0, 0, -i * 4), purple)
	end
	Build.piece(m, "ball", Vector3.new(0.5, 0.5, 0.5) * s, C(-0.6 * s, 4.3 * s, -1.0 * s), GOLD, { material = NEON })
	Build.piece(m, "ball", Vector3.new(0.35, 0.35, 0.35) * s, C(0.5 * s, 5.0 * s, -0.7 * s), GOLD, { material = NEON })
end
function Outfit.cape(m, s, def)
	local c = Color3.fromRGB(200, 30, 80)
	Build.piece(m, "block", Vector3.new(3.4, 3.0, 0.2) * s, C(0, 1.6 * s, 2.05 * s, -8, 0, 0), c)
	Build.piece(m, "block", Vector3.new(3.5, 0.3, 0.25) * s, C(0, 3.0 * s, 1.9 * s), GOLD)
end
function Outfit.topknot(m, s)
	Build.piece(m, "ball", Vector3.new(1.0, 1.0, 1.0) * s, C(0, 3.7 * s, 0.4 * s), BLACK)
	Build.piece(m, "cyl", Vector3.new(0.6, 0.3, 0.6) * s, C(0, 3.4 * s, 0.4 * s), Color3.fromRGB(255, 255, 255))
end
function Outfit.mawashi(m, s)
	Build.piece(m, "cyl", Vector3.new(4.3, 0.9, 4.1) * s, C(0, 0.9 * s, 0), Color3.fromRGB(70, 50, 140))
	Build.piece(m, "block", Vector3.new(0.8, 1.0, 0.3) * s, C(0, 0.6 * s, -2.05 * s), Color3.fromRGB(70, 50, 140))
end
function Outfit.afro(m, s)
	Build.piece(m, "ball", Vector3.new(4.6, 3.2, 4.4) * s, C(0, 3.8 * s, 0.3 * s), Color3.fromRGB(60, 30, 20))
	Build.piece(m, "block", Vector3.new(0.3, 1.4, 0.2) * s, C(1.4 * s, 4.2 * s, -1.6 * s, 0, 0, 20), Color3.fromRGB(255, 90, 200)) -- pick comb
end
function Outfit.shades(m, s)
	Build.piece(m, "block", Vector3.new(2.6, 0.55, 0.15) * s, C(0, 2.6 * s, -1.92 * s), BLACK, { reflectance = 0.4 })
	Build.piece(m, "block", Vector3.new(2.65, 0.12, 0.17) * s, C(0, 2.85 * s, -1.93 * s), Color3.fromRGB(255, 80, 200), { material = NEON })
end
function Outfit.beanie(m, s)
	Build.piece(m, "ball", Vector3.new(3.7, 2.2, 3.7) * s, C(0, 3.3 * s, 0), Color3.fromRGB(80, 160, 255))
	Build.piece(m, "cyl", Vector3.new(3.75, 0.5, 3.75) * s, C(0, 2.95 * s, 0), WHITE)
	Build.piece(m, "ball", Vector3.new(0.9, 0.9, 0.9) * s, C(0, 4.45 * s, 0), WHITE)
end
function Outfit.crown(m, s)
	Build.piece(m, "cyl", Vector3.new(2.4, 0.6, 2.4) * s, C(0, 3.65 * s, 0), GOLD, { material = Enum.Material.Metal, reflectance = 0.3 })
	for i = 0, 4 do
		local a = math.rad(i * 72)
		Build.piece(m, "wedge", Vector3.new(0.2, 0.8, 0.5) * s, CFrame.new(math.sin(a) * 1.05 * s, 4.3 * s, math.cos(a) * 1.05 * s) * CFrame.Angles(0, a, 0), GOLD, { material = Enum.Material.Metal })
	end
	Build.piece(m, "ball", Vector3.new(0.45, 0.45, 0.45) * s, C(0, 3.7 * s, -1.2 * s), Color3.fromRGB(255, 50, 120), { material = NEON })
end
function Outfit.pirate(m, s)
	Build.piece(m, "block", Vector3.new(4.6, 1.0, 2.2) * s, C(0, 3.9 * s, 0), BLACK)
	Build.piece(m, "wedge", Vector3.new(4.6, 0.8, 0.8) * s, C(0, 4.7 * s, -0.7 * s, 0, 180, 0), BLACK)
	Build.piece(m, "ball", Vector3.new(0.9, 0.7, 0.2) * s, C(0, 4.0 * s, -1.12 * s), WHITE) -- skull-ish
end
function Outfit.eyepatch(m, s)
	Build.piece(m, "ball", Vector3.new(0.9, 0.9, 0.25) * s, C(-0.75 * s, 2.6 * s, -1.95 * s), BLACK)
	Build.piece(m, "block", Vector3.new(4.0, 0.15, 0.1) * s, C(0, 2.9 * s, -1.85 * s, 0, 0, -12), BLACK)
end
function Outfit.robot(m, s)
	local metal = Color3.fromRGB(150, 160, 180)
	Build.piece(m, "block", Vector3.new(3.8, 2.4, 3.6) * s, C(0, 1.7 * s, 0), metal, { material = Enum.Material.DiamondPlate })
	Build.piece(m, "block", Vector3.new(2.0, 1.0, 0.2) * s, C(0, 1.6 * s, -1.85 * s), Color3.fromRGB(0, 230, 255), { material = NEON })
	for _, x in ipairs({ -2.2, 2.2 }) do
		Build.piece(m, "cyl", Vector3.new(0.8, 1.4, 0.8) * s, C(x * s, 1.7 * s, 0, 0, 0, 90), metal, { material = Enum.Material.Metal })
	end
end
function Outfit.antenna(m, s)
	Build.piece(m, "cyl", Vector3.new(0.15, 1.6, 0.15) * s, C(0, 4.2 * s, 0), Color3.fromRGB(80, 80, 90))
	Build.piece(m, "ball", Vector3.new(0.6, 0.6, 0.6) * s, C(0, 5.1 * s, 0), Color3.fromRGB(255, 50, 50), { material = NEON })
end
function Outfit.tiara(m, s)
	Build.piece(m, "cyl", Vector3.new(2.6, 0.25, 2.6) * s, C(0, 3.5 * s, 0), Color3.fromRGB(230, 230, 255), { material = Enum.Material.Metal })
	Build.piece(m, "wedge", Vector3.new(0.2, 0.9, 0.6) * s, C(0, 4.0 * s, -1.1 * s), Color3.fromRGB(200, 120, 255), { material = NEON })
	Build.piece(m, "ball", Vector3.new(0.5, 0.5, 0.5) * s, C(0, 4.0 * s, -1.25 * s), Color3.fromRGB(255, 120, 220), { material = NEON })
end

function HamsterBuilder.build(def, scale, parent, elite)
	local s = scale
	local model, root = Build.rig(def.name, Vector3.new(4 * s, 4 * s, 4 * s), parent)
	local fur, belly = def.fur, def.belly

	-- body: one big chubby blob (hamsters have no neck)
	Build.piece(model, "ball", Vector3.new(4.4, 3.8, 4.2) * s, C(0, 1.95 * s, 0), fur, { name = "Body" })
	if def.outline then
		-- soft blob shadow so they sit on the floor instead of floating in it
		Build.piece(model, "cyl", Vector3.new(4.9, 0.06, 4.9) * s, C(0, 0.12, 0), Color3.new(0, 0, 0), { name = "Shadow", transparency = 0.62 })
	end
	Build.piece(model, "ball", Vector3.new(3.2, 2.6, 1.4) * s, C(0, 1.5 * s, -1.55 * s), belly)
	-- puffy cheeks (stuffed with seeds)
	for _, x in ipairs({ -1.45, 1.45 }) do
		Build.piece(model, "ball", Vector3.new(1.6, 1.3, 1.5) * s, C(x * s, 2.1 * s, -1.25 * s), belly)
		Build.piece(model, "ball", Vector3.new(0.6, 0.35, 0.2) * s, C(x * 1.05 * s, 2.25 * s, -1.95 * s), PINK, { transparency = 0.3 })
	end
	-- derpy eyes: different sizes, pupils looking different ways
	Build.piece(model, "ball", Vector3.new(0.95, 1.05, 0.5) * s, C(-0.75 * s, 2.75 * s, -1.75 * s), EYE)
	Build.piece(model, "ball", Vector3.new(0.7, 0.75, 0.45) * s, C(0.75 * s, 2.7 * s, -1.75 * s), EYE)
	Build.piece(model, "ball", Vector3.new(0.45, 0.5, 0.3) * s, C(-0.62 * s, 2.7 * s, -1.98 * s), BLACK)
	Build.piece(model, "ball", Vector3.new(0.35, 0.4, 0.3) * s, C(0.88 * s, 2.78 * s, -1.95 * s), BLACK)
	Build.piece(model, "ball", Vector3.new(0.14, 0.14, 0.1) * s, C(-0.55 * s, 2.85 * s, -2.1 * s), EYE)
	-- nose + goofy buck teeth + tongue
	Build.piece(model, "ball", Vector3.new(0.45, 0.35, 0.35) * s, C(0, 2.3 * s, -2.05 * s), PINK)
	Build.piece(model, "block", Vector3.new(0.22, 0.4, 0.12) * s, C(-0.13 * s, 1.95 * s, -2.04 * s), WHITE)
	Build.piece(model, "block", Vector3.new(0.22, 0.45, 0.12) * s, C(0.13 * s, 1.93 * s, -2.04 * s), WHITE)
	Build.piece(model, "ball", Vector3.new(0.35, 0.25, 0.15) * s, C(0.25 * s, 1.7 * s, -2.0 * s), Color3.fromRGB(255, 100, 130))
	-- ears
	for _, x in ipairs({ -1.15, 1.15 }) do
		Build.piece(model, "ball", Vector3.new(1.0, 1.1, 0.4) * s, C(x * s, 3.55 * s, -0.4 * s, 0, 0, x * -10), fur)
		Build.piece(model, "ball", Vector3.new(0.6, 0.7, 0.2) * s, C(x * s, 3.55 * s, -0.55 * s, 0, 0, x * -10), PINK)
	end
	-- tiny feet + paws
	for _, x in ipairs({ -0.9, 0.9 }) do
		Build.piece(model, "ball", Vector3.new(0.9, 0.5, 1.2) * s, C(x * s, 0.25 * s, -1.0 * s), PINK, { name = "Foot" })
		Build.piece(model, "ball", Vector3.new(0.6, 0.5, 0.5) * s, C(x * 1.1 * s, 1.5 * s, -1.95 * s), PINK)
	end
	Build.piece(model, "ball", Vector3.new(0.5, 0.4, 0.4) * s, C(0, 0.9 * s, 2.1 * s), fur) -- tail nub

	for _, id in ipairs(def.outfit or {}) do
		local f = Outfit[id]
		if f then f(model, s, def) end
	end
	if elite then
		Outfit.crown(model, s)
		-- elite marker: a pink ring on the floor + a few sparkles (was a see-through neon bubble that hid the hamster)
		local ring = Build.piece(model, "cyl", Vector3.new(6.4, 0.1, 6.4) * s, C(0, 0.16, 0), Color3.fromRGB(255, 70, 190), { name = "EliteRing", transparency = 0.25 })
		Build.piece(model, "cyl", Vector3.new(5.3, 0.12, 5.3) * s, C(0, 0.17, 0), Color3.fromRGB(60, 20, 70), { name = "EliteRingIn", transparency = 0.45 })
		local sp = Build.sparkles(ring, Color3.fromRGB(255, 150, 230))
		sp.Rate = 4
		sp.LightEmission = 0.4
	end
	return model, root
end

HamsterBuilder.Outfit = Outfit
return HamsterBuilder
