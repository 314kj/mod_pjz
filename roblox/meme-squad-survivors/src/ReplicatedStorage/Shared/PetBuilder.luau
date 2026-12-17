-- Builds a round chibi pet from its feature spec (Pets.luau). Front is -Z.
local Build = require(script.Parent.Build)

local PetBuilder = {}

local WHITE = Color3.fromRGB(255, 255, 255)
local BLACK = Color3.fromRGB(25, 20, 35)
local PINK = Color3.fromRGB(255, 150, 190)
local ORANGE = Color3.fromRGB(255, 160, 40)
local GOLD = Color3.fromRGB(255, 210, 70)
local NEON = Enum.Material.Neon

local function C(x, y, z, rx, ry, rz)
	return CFrame.new(x, y, z) * CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
end

local RAINBOW = { Color3.fromRGB(255, 90, 120), Color3.fromRGB(255, 180, 60), Color3.fromRGB(255, 240, 90), Color3.fromRGB(110, 230, 140), Color3.fromRGB(90, 180, 255), Color3.fromRGB(190, 120, 255) }

local Ears = {}
function Ears.pointy(m, sp) for _, x in ipairs({ -0.55, 0.55 }) do Build.piece(m, "wedge", Vector3.new(0.25, 0.8, 0.6), C(x, 2.35, 0, 0, 90, x * -25), sp.body) end end
function Ears.pointywhite(m, sp) for _, x in ipairs({ -0.55, 0.55 }) do Build.piece(m, "wedge", Vector3.new(0.25, 0.8, 0.6), C(x, 2.35, 0, 0, 90, x * -25), sp.body); Build.piece(m, "wedge", Vector3.new(0.27, 0.45, 0.3), C(x, 2.3, -0.02, 0, 90, x * -25), WHITE) end end
function Ears.long(m, sp) for _, x in ipairs({ -0.35, 0.35 }) do Build.piece(m, "ball", Vector3.new(0.45, 1.6, 0.3), C(x, 2.7, 0.1, 0, 0, x * -20), sp.body); Build.piece(m, "ball", Vector3.new(0.25, 1.2, 0.1), C(x, 2.7, -0.03, 0, 0, x * -20), PINK) end end
function Ears.floppy(m, sp) for _, x in ipairs({ -0.85, 0.85 }) do Build.piece(m, "ball", Vector3.new(0.45, 1.0, 0.6), C(x, 1.6, 0, 0, 0, x * 25), sp.body:Lerp(BLACK, 0.25)) end end
function Ears.flap(m, sp) for _, x in ipairs({ -0.8, 0.8 }) do Build.piece(m, "ball", Vector3.new(0.7, 0.35, 0.5), C(x, 2.1, 0, 0, 0, x * -30), sp.body) end end
function Ears.round(m, sp) for _, x in ipairs({ -0.6, 0.6 }) do Build.piece(m, "ball", Vector3.new(0.55, 0.55, 0.3), C(x, 2.25, 0), sp.body); Build.piece(m, "ball", Vector3.new(0.3, 0.3, 0.1), C(x, 2.25, -0.13), PINK) end end
function Ears.roundblack(m) for _, x in ipairs({ -0.62, 0.62 }) do Build.piece(m, "ball", Vector3.new(0.6, 0.6, 0.35), C(x, 2.25, 0), BLACK) end end
function Ears.bigfluffy(m, sp) for _, x in ipairs({ -0.85, 0.85 }) do Build.piece(m, "ball", Vector3.new(0.9, 0.9, 0.35), C(x, 2.1, 0), sp.body); Build.piece(m, "ball", Vector3.new(0.6, 0.6, 0.1), C(x, 2.1, -0.15), WHITE) end end
function Ears.tiny(m, sp) for _, x in ipairs({ -0.6, 0.6 }) do Build.piece(m, "ball", Vector3.new(0.3, 0.3, 0.2), C(x, 2.1, 0), sp.body) end end
function Ears.tufts(m, sp) for _, x in ipairs({ -0.5, 0.5 }) do Build.piece(m, "wedge", Vector3.new(0.2, 0.6, 0.4), C(x, 2.3, 0, 0, 90, x * -35), sp.body:Lerp(BLACK, 0.3)) end end
function Ears.horns(m) for _, x in ipairs({ -0.4, 0.4 }) do Build.piece(m, "cyl", Vector3.new(0.25, 0.6, 0.25), C(x, 2.35, 0.1, -20, 0, x * -25), GOLD, { material = NEON }); Build.piece(m, "ball", Vector3.new(0.3, 0.3, 0.3), C(x * 1.25, 2.65, 0.0), GOLD, { material = NEON }) end end
function Ears.none() end

local Snout = {}
function Snout.beak(m) Build.piece(m, "wedge", Vector3.new(0.4, 0.3, 0.35), C(0, 1.25, -1.05, 90, 0, 0), ORANGE) end
function Snout.bill(m) Build.piece(m, "ball", Vector3.new(0.7, 0.25, 0.5), C(0, 1.2, -1.05), ORANGE) end
function Snout.nose(m) Build.piece(m, "ball", Vector3.new(0.22, 0.16, 0.15), C(0, 1.3, -1.05), PINK) end
function Snout.muzzle(m, sp) Build.piece(m, "ball", Vector3.new(0.7, 0.45, 0.4), C(0, 1.15, -0.95), sp.belly); Build.piece(m, "ball", Vector3.new(0.25, 0.18, 0.15), C(0, 1.3, -1.15), BLACK) end
function Snout.pig(m) Build.piece(m, "cyl", Vector3.new(0.5, 0.2, 0.4), C(0, 1.2, -1.05, 90, 0, 0), PINK); Build.piece(m, "ball", Vector3.new(0.08, 0.1, 0.05), C(-0.1, 1.2, -1.16), BLACK); Build.piece(m, "ball", Vector3.new(0.08, 0.1, 0.05), C(0.1, 1.2, -1.16), BLACK) end
function Snout.wide(m) Build.piece(m, "block", Vector3.new(0.9, 0.06, 0.1), C(0, 1.05, -1.02), BLACK) end
function Snout.pointy(m, sp) Build.piece(m, "wedge", Vector3.new(0.5, 0.35, 0.55), C(0, 1.1, -1.1, 0, 180, 0), sp.belly); Build.piece(m, "ball", Vector3.new(0.18, 0.15, 0.15), C(0, 1.25, -1.35), BLACK) end
function Snout.bignose(m) Build.piece(m, "ball", Vector3.new(0.4, 0.45, 0.25), C(0, 1.2, -1.05), BLACK) end
function Snout.none() end

local Tail = {}
function Tail.puff(m) Build.piece(m, "ball", Vector3.new(0.45, 0.45, 0.45), C(0, 0.7, 1.05), WHITE) end
function Tail.thin(m, sp) Build.piece(m, "cyl", Vector3.new(0.15, 1.2, 0.15), C(0, 1.1, 1.2, 40, 0, 0), sp.body) end
function Tail.wag(m, sp) Build.piece(m, "ball", Vector3.new(0.3, 0.8, 0.3), C(0, 1.1, 1.1, 30, 0, 20), sp.body) end
function Tail.curly(m) for i = 0, 3 do local a = i * 1.6; Build.piece(m, "ball", Vector3.new(0.18, 0.18, 0.18), C(math.cos(a) * 0.18, 1.0 + math.sin(a) * 0.18, 1.1 + i * 0.05), PINK) end end
function Tail.fluffy(m, sp) Build.piece(m, "ball", Vector3.new(0.7, 0.7, 1.4), C(0, 0.9, 1.4, -30, 0, 0), sp.body); Build.piece(m, "ball", Vector3.new(0.45, 0.45, 0.5), C(0, 1.35, 1.95), WHITE) end
function Tail.striped(m, sp) for i = 0, 3 do Build.piece(m, "ball", Vector3.new(0.5, 0.5, 0.45), C(0, 0.9 + i * 0.2, 1.15 + i * 0.3), i % 2 == 0 and sp.body or sp.body:Lerp(BLACK, 0.5)) end end
function Tail.nub(m, sp) Build.piece(m, "ball", Vector3.new(0.25, 0.25, 0.25), C(0, 0.7, 1.0), sp.body) end
function Tail.flat(m, sp) Build.piece(m, "ball", Vector3.new(0.5, 0.15, 1.0), C(0, 0.35, 1.3), sp.body:Lerp(BLACK, 0.2)) end
function Tail.fin(m, sp) Build.piece(m, "ball", Vector3.new(0.8, 0.15, 0.4), C(0, 0.4, 1.15), sp.body:Lerp(BLACK, 0.15)) end
function Tail.tuft(m, sp) Build.piece(m, "cyl", Vector3.new(0.12, 1.0, 0.12), C(0, 0.9, 1.2, 50, 0, 0), sp.body); Build.piece(m, "ball", Vector3.new(0.35, 0.35, 0.35), C(0, 1.3, 1.6), Color3.fromRGB(150, 80, 30)) end
function Tail.rainbow(m) for i, c in ipairs(RAINBOW) do Build.piece(m, "ball", Vector3.new(0.3, 0.3, 0.5), C((i - 3.5) * 0.12, 1.0 - i * 0.05, 1.2 + i * 0.05), c) end end
function Tail.flame(m) local f = Build.piece(m, "ball", Vector3.new(0.6, 0.9, 0.6), C(0, 1.2, 1.2, 30, 0, 0), ORANGE, { material = NEON }); Build.piece(m, "ball", Vector3.new(0.35, 0.6, 0.35), C(0, 1.55, 1.35), GOLD, { material = NEON }); Build.light(f, ORANGE, 6, 1) end
function Tail.whale(m, sp) Build.piece(m, "wedge", Vector3.new(1.2, 0.5, 0.4), C(0, 1.1, 1.3, -30, 0, 0), sp.body) end
function Tail.long(m, sp) for i = 1, 6 do Build.piece(m, "ball", Vector3.new(0.5 - i * 0.05, 0.5 - i * 0.05, 0.5), C(math.sin(i) * 0.3, 0.9 + i * 0.08, 0.9 + i * 0.35), sp.body) end end
function Tail.spade(m, sp) Build.piece(m, "cyl", Vector3.new(0.18, 1.0, 0.18), C(0, 0.8, 1.3, 70, 0, 0), sp.body); Build.piece(m, "wedge", Vector3.new(0.12, 0.5, 0.5), C(0, 0.95, 1.85, 0, 90, 45), sp.body:Lerp(GOLD, 0.4)) end
function Tail.none() end

local Wings = {}
function Wings.nub(m, sp) for _, x in ipairs({ -1.0, 1.0 }) do Build.piece(m, "ball", Vector3.new(0.25, 0.6, 0.45), C(x, 0.9, 0.05, 0, 0, x * 25), sp.body) end end
function Wings.flipper(m, sp) for _, x in ipairs({ -1.0, 1.0 }) do Build.piece(m, "ball", Vector3.new(0.2, 0.8, 0.4), C(x, 0.8, 0, 0, 0, x * 30), sp.body) end end
function Wings.feather(m, sp) for _, x in ipairs({ -1, 1 }) do for i = 0, 2 do Build.piece(m, "ball", Vector3.new(0.25, 1.1 - i * 0.2, 0.5), C(x * (1.1 + i * 0.25), 1.4 + i * 0.15, 0.4, 0, 0, x * (40 + i * 15)), i == 0 and WHITE or sp.body:Lerp(WHITE, 0.4)) end end end
function Wings.bat(m, sp) for _, x in ipairs({ -1, 1 }) do Build.piece(m, "wedge", Vector3.new(0.1, 1.2, 1.4), C(x * 1.35, 1.6, 0.5, 0, x * 90, x * -20), sp.body:Lerp(BLACK, 0.2)); Build.piece(m, "cyl", Vector3.new(0.1, 1.4, 0.1), C(x * 1.2, 2.0, 0.5, 0, 0, x * -50), sp.belly) end end
function Wings.fire(m) for _, x in ipairs({ -1, 1 }) do Build.piece(m, "wedge", Vector3.new(0.1, 1.2, 1.2), C(x * 1.3, 1.5, 0.4, 0, x * 90, x * -25), ORANGE, { material = NEON }); Build.piece(m, "wedge", Vector3.new(0.1, 0.7, 0.7), C(x * 1.2, 1.4, 0.3, 0, x * 90, x * -25), GOLD, { material = NEON }) end end
function Wings.fin(m, sp) for _, x in ipairs({ -1, 1 }) do Build.piece(m, "ball", Vector3.new(0.9, 0.12, 0.5), C(x * 1.1, 0.7, 0, 0, 0, x * -15), sp.body:Lerp(BLACK, 0.1)) end end
function Wings.none() end

local Extra = {}
function Extra.tuft(m, sp) Build.piece(m, "ball", Vector3.new(0.2, 0.5, 0.2), C(0, 2.25, 0, 0, 0, 15), sp.body) end
function Extra.sailor(m) Build.piece(m, "cyl", Vector3.new(0.9, 0.35, 0.9), C(0, 2.15, 0), WHITE); Build.piece(m, "cyl", Vector3.new(0.95, 0.1, 0.95), C(0, 2.0, 0), Color3.fromRGB(60, 100, 220)) end
function Extra.carrot(m) Build.piece(m, "cyl", Vector3.new(0.18, 0.7, 0.18), C(0.6, 0.7, -0.9, 0, 0, 60), ORANGE); Build.piece(m, "ball", Vector3.new(0.2, 0.3, 0.2), C(0.95, 0.9, -0.9), Color3.fromRGB(80, 200, 80)) end
function Extra.whiskers(m) for _, x in ipairs({ -1, 1 }) do for i = -1, 1, 2 do Build.piece(m, "block", Vector3.new(0.6, 0.03, 0.03), C(x * 0.55, 1.2 + i * 0.05, -1.0, 0, 0, i * x * 8), BLACK) end end end
function Extra.whiskerlong(m) for _, x in ipairs({ -1, 1 }) do Build.piece(m, "cyl", Vector3.new(0.06, 1.4, 0.06), C(x * 0.8, 1.1, -0.9, 0, 0, x * 70), GOLD) end end
function Extra.bell(m) Build.piece(m, "cyl", Vector3.new(1.6, 0.12, 1.6), C(0, 0.75, 0), Color3.fromRGB(230, 40, 70)); Build.piece(m, "ball", Vector3.new(0.3, 0.3, 0.3), C(0, 0.6, -0.8), GOLD, { material = Enum.Material.Metal }) end
function Extra.collar(m) Build.piece(m, "cyl", Vector3.new(1.65, 0.15, 1.65), C(0, 0.8, 0), Color3.fromRGB(60, 120, 255)); Build.piece(m, "ball", Vector3.new(0.3, 0.3, 0.1), C(0, 0.65, -0.82), GOLD) end
function Extra.mud(m) Build.piece(m, "ball", Vector3.new(0.5, 0.3, 0.1), C(0.5, 0.6, -0.85), Color3.fromRGB(130, 90, 60)) end
function Extra.eyebumps(m, sp) for _, x in ipairs({ -0.45, 0.45 }) do Build.piece(m, "ball", Vector3.new(0.6, 0.6, 0.6), C(x, 2.0, -0.4), sp.body) end end
function Extra.lilycrown(m) Build.piece(m, "cyl", Vector3.new(0.8, 0.05, 0.8), C(0, 2.3, 0.2), Color3.fromRGB(80, 200, 90)); Build.piece(m, "ball", Vector3.new(0.35, 0.3, 0.35), C(0, 2.4, 0.2), PINK) end
function Extra.shell(m) Build.piece(m, "ball", Vector3.new(2.1, 1.4, 2.1), C(0, 1.3, 0.25), Color3.fromRGB(110, 170, 90)); for i = 0, 5 do local a = i * math.pi / 3; Build.piece(m, "ball", Vector3.new(0.45, 0.2, 0.45), C(math.cos(a) * 0.6, 1.95, 0.25 + math.sin(a) * 0.6), Color3.fromRGB(200, 170, 80)) end end
function Extra.scarf(m) Build.piece(m, "cyl", Vector3.new(1.6, 0.25, 1.6), C(0, 0.85, 0), Color3.fromRGB(255, 60, 90)); Build.piece(m, "block", Vector3.new(0.3, 0.6, 0.1), C(0.4, 0.5, -0.8), Color3.fromRGB(255, 60, 90)) end
function Extra.spikes(m, sp) for i = 0, 7 do local a = math.rad(-60 + i * 17); Build.piece(m, "wedge", Vector3.new(0.15, 0.5, 0.3), CFrame.new(0, 1.2 + math.cos(a) * 0.95, 0.2 + math.sin(a) * 0.95) * CFrame.Angles(a, 0, 0), sp.body:Lerp(BLACK, 0.35)) end end
function Extra.eyepatches(m) for _, x in ipairs({ -0.33, 0.33 }) do Build.piece(m, "ball", Vector3.new(0.45, 0.55, 0.2), C(x, 1.55, -0.88, 0, 0, x * 40), BLACK) end end
function Extra.bamboo(m) Build.piece(m, "cyl", Vector3.new(0.15, 1.2, 0.15), C(-0.75, 1.0, -0.6, 0, 0, -20), Color3.fromRGB(110, 200, 80)) end
function Extra.leaf(m) Build.piece(m, "ball", Vector3.new(0.5, 0.15, 0.3), C(0.3, 2.15, 0, 0, 0, 20), Color3.fromRGB(80, 190, 90)) end
function Extra.mask(m) Build.piece(m, "block", Vector3.new(1.3, 0.35, 0.1), C(0, 1.55, -0.92), BLACK) end
function Extra.shellsnack(m) Build.piece(m, "ball", Vector3.new(0.5, 0.2, 0.4), C(0, 0.8, -1.05), Color3.fromRGB(255, 200, 220)) end
function Extra.glasses(m) for _, x in ipairs({ -0.33, 0.33 }) do Build.piece(m, "cyl", Vector3.new(0.4, 0.05, 0.4), C(x, 1.55, -0.95, 90, 0, 0), BLACK) end end
function Extra.cheekmarks(m) for _, x in ipairs({ -0.55, 0.55 }) do Build.piece(m, "ball", Vector3.new(0.3, 0.2, 0.1), C(x, 1.25, -0.9), WHITE) end end
function Extra.ball(m) Build.piece(m, "ball", Vector3.new(0.6, 0.6, 0.6), C(0, 2.4, -0.2), Color3.fromRGB(255, 80, 80)) end
function Extra.wool(m) for i = 0, 7 do local a = i * math.pi / 4; Build.piece(m, "ball", Vector3.new(0.7, 0.7, 0.7), C(math.cos(a) * 0.75, 1.75 + math.sin(i) * 0.1, math.sin(a) * 0.6 + 0.1), WHITE) end end
function Extra.spots(m) for i = 0, 3 do Build.piece(m, "ball", Vector3.new(0.4, 0.35, 0.1), C(-0.6 + i * 0.4, 0.9 + (i % 2) * 0.5, 0.95, 0, 180, 0), BLACK) end end
function Extra.tinyhorns(m) for _, x in ipairs({ -0.35, 0.35 }) do Build.piece(m, "cyl", Vector3.new(0.15, 0.3, 0.15), C(x, 2.2, 0), Color3.fromRGB(250, 240, 220)) end end
function Extra.antlers(m) for _, x in ipairs({ -1, 1 }) do Build.piece(m, "cyl", Vector3.new(0.1, 0.7, 0.1), C(x * 0.35, 2.45, 0, 0, 0, x * -20), Color3.fromRGB(150, 100, 60)); Build.piece(m, "cyl", Vector3.new(0.08, 0.4, 0.08), C(x * 0.6, 2.6, 0, 0, 0, x * -70), Color3.fromRGB(150, 100, 60)) end end
function Extra.honeypot(m) Build.piece(m, "cyl", Vector3.new(0.6, 0.6, 0.6), C(0.8, 0.5, -0.6), Color3.fromRGB(230, 160, 40)); Build.piece(m, "cyl", Vector3.new(0.5, 0.1, 0.5), C(0.8, 0.85, -0.6), Color3.fromRGB(255, 210, 80), { material = NEON }) end
function Extra.moonmark(m) Build.piece(m, "ball", Vector3.new(0.35, 0.35, 0.1), C(0, 1.85, -0.85), GOLD, { material = NEON }) end
function Extra.stripes(m) for i = -1, 1 do Build.piece(m, "block", Vector3.new(0.12, 0.6, 0.1), C(i * 0.3, 1.95, -0.6, -40, 0, 0), BLACK) end end
function Extra.mane(m) for i = 0, 9 do local a = i * math.pi / 5; Build.piece(m, "ball", Vector3.new(0.6, 0.6, 0.4), C(math.cos(a) * 0.95, 1.4 + math.sin(a) * 0.95, -0.2), Color3.fromRGB(190, 100, 40)) end end
function Extra.crown(m) Build.piece(m, "cyl", Vector3.new(0.8, 0.3, 0.8), C(0, 2.35, 0), GOLD, { material = Enum.Material.Metal, reflectance = 0.3 }); for i = 0, 3 do local a = i * math.pi / 2; Build.piece(m, "wedge", Vector3.new(0.1, 0.35, 0.25), CFrame.new(math.sin(a) * 0.35, 2.65, math.cos(a) * 0.35) * CFrame.Angles(0, a, 0), GOLD) end end
function Extra.horn(m) local h = Build.piece(m, "cyl", Vector3.new(0.2, 0.9, 0.2), C(0, 2.5, -0.35, -25, 0, 0), GOLD, { material = NEON }); Build.sparkles(h, GOLD) end
function Extra.rainbowmane(m) for i, c in ipairs(RAINBOW) do Build.piece(m, "ball", Vector3.new(0.35, 0.6, 0.35), C(0, 2.2 - i * 0.12, 0.2 + i * 0.15), c) end end
function Extra.flamecrest(m) for i = -1, 1 do local f = Build.piece(m, "ball", Vector3.new(0.3, 0.7, 0.3), C(i * 0.25, 2.35, 0, 0, 0, i * -15), ORANGE, { material = NEON }) if i == 0 then Build.sparkles(f, ORANGE) end end end
function Extra.stars(m) for i = 0, 2 do local a = i * 2.1; local st = Build.piece(m, "ball", Vector3.new(0.3, 0.3, 0.3), C(math.cos(a) * 1.5, 2.3 + i * 0.2, math.sin(a) * 1.5), Color3.fromRGB(255, 240, 150), { material = NEON }); Build.light(st, Color3.fromRGB(255, 240, 150), 4, 1) end end
function Extra.clouds(m) for _, x in ipairs({ -0.9, 0.9 }) do Build.piece(m, "ball", Vector3.new(0.9, 0.5, 0.7), C(x, 0.15, 0), WHITE, { transparency = 0.2 }) end end
function Extra.spout(m) for i = 0, 2 do Build.piece(m, "ball", Vector3.new(0.3, 0.3, 0.3), C((i - 1) * 0.25, 2.4 + i % 2 * 0.2, 0), Color3.fromRGB(150, 220, 255), { transparency = 0.3 }) end end
function Extra.pearl(m) local p = Build.piece(m, "ball", Vector3.new(0.45, 0.45, 0.45), C(0, 0.7, -1.0), Color3.fromRGB(240, 240, 255), { material = NEON }); Build.light(p, Color3.fromRGB(200, 200, 255), 5, 1) end
function Extra.halo(m) Build.piece(m, "cyl", Vector3.new(1.2, 0.08, 1.2), C(0, 2.9, 0), GOLD, { material = NEON, transparency = 0.2 }) end

-- Mesh pets (generated from the Gemini concept art) live in ReplicatedStorage.PetModels:
-- Pet_NN = candy ghost, Ham_NN = spirit hamster, Ani_NN = classic animal (see Pets.spec).
-- When one exists it is used; otherwise the pet is built from parts below.
local PET_HEIGHT = 2.6

local function buildFromMesh(spec, parent, src)
	local model, root = Build.rig(spec.name, Vector3.new(1, 1, 1), nil)
	local c = src:Clone()
	local height = c:GetExtentsSize().Y
	if height > 0 then c:ScaleTo(c:GetScale() * (PET_HEIGHT * (spec.sizeMult or 1)) / height) end
	local cf, size = c:GetBoundingBox()
	-- sit the model on the ground, centred on the root, facing -Z (+ optional per-pet yaw)
	local yaw = math.rad(src:GetAttribute("Yaw") or 0)
	local target = CFrame.Angles(0, yaw, 0) * CFrame.new(0, size.Y / 2, 0) * cf.Rotation
	c:PivotTo(target * cf:Inverse() * c:GetPivot())
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
			d.CastShadow = false
			local w = Instance.new("WeldConstraint")
			w.Part0 = root
			w.Part1 = d
			w.Parent = d
		end
	end
	c.Name = "Mesh"
	c.Parent = model
	local body = c:FindFirstChildWhichIsA("BasePart", true)
	if body then body.Name = "Body" end
	if spec.tier >= 25 and body then Build.sparkles(body, spec.body:Lerp(WHITE, 0.5)) end
	model.Parent = parent
	return model, root
end

function PetBuilder.build(spec, parent, scale)
	local lib = game:GetService("ReplicatedStorage"):FindFirstChild("PetModels")
	local src = lib and lib:FindFirstChild(spec.model or string.format("Pet_%02d", spec.tier))
	if src then
		return buildFromMesh(spec, parent, src)
	end
	local model, root = Build.rig(spec.name, Vector3.new(1, 1, 1), parent)
	-- round chibi body + belly + big sparkly eyes
	Build.piece(model, "ball", Vector3.new(2.0, 1.9, 1.9), C(0, 1.2, 0), spec.body, { name = "Body" })
	Build.piece(model, "ball", Vector3.new(1.3, 1.1, 0.5), C(0, 0.95, -0.78), spec.belly)
	for _, x in ipairs({ -0.38, 0.38 }) do
		Build.piece(model, "ball", Vector3.new(0.42, 0.52, 0.2), C(x, 1.5, -0.85), BLACK)
		Build.piece(model, "ball", Vector3.new(0.16, 0.18, 0.08), C(x - 0.07, 1.6, -0.95), WHITE, { material = NEON })
		Build.piece(model, "ball", Vector3.new(0.25, 0.14, 0.05), C(x * 1.45, 1.25, -0.88), PINK, { transparency = 0.25 })
	end
	for _, x in ipairs({ -0.45, 0.45 }) do
		Build.piece(model, "ball", Vector3.new(0.5, 0.3, 0.6), C(x, 0.2, -0.2), spec.body:Lerp(spec.belly, 0.5))
	end
	;(Ears[spec.ears] or Ears.none)(model, spec)
	;(Snout[spec.snout] or Snout.none)(model, spec)
	;(Tail[spec.tail] or Tail.none)(model, spec)
	;(Wings[spec.wings] or Wings.none)(model, spec)
	for _, e in ipairs(spec.extras or {}) do
		if Extra[e] then Extra[e](model, spec) end
	end
	if spec.tier >= 25 then
		Build.sparkles(model:FindFirstChild("Body"), spec.body:Lerp(WHITE, 0.5))
	end
	if scale and scale ~= 1 then
		model:ScaleTo(scale)
	end
	return model, root
end

return PetBuilder
