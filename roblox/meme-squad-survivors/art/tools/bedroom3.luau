ID, O = "Bedroom", Vector3.new(0, 0, 6600)
__KIT__
__PRESET__
local rng = Random.new(11)
-- floorboards: wide planks with dark gaps (no tiny tiled texture, so no moire)
P({ Size = Vector3.new(640, 4, 560), Position = O + Vector3.new(0, -2.2, 120), Color = C(60, 36, 24), Material = Enum.Material.SmoothPlastic })
for i = 0, 39 do
	local x = -320 + i * 16 + 8
	local z = -160 + rng:NextNumber(-60, 0)
	while z < 400 do
		local len = rng:NextNumber(70, 130)
		local t = rng:NextNumber(-1, 1)
		P({ Size = Vector3.new(15.4, 0.4, len - 0.6), Position = O + Vector3.new(x, -0.25, z + len / 2), Color = C(156 + t * 12, 106 + t * 9, 64 + t * 6), Material = Enum.Material.SmoothPlastic })
		z += len
	end
end
-- muted navy rug with three tan border stripes
local RUG, RX, RZ = Vector3.new(250, 0.3, 228), -4, 8
P({ Size = RUG, Position = O + Vector3.new(RX, 0.05, RZ), Color = C(100, 126, 172), Material = Enum.Material.SmoothPlastic })
for _, inset in ipairs({ 7, 14, 21 }) do
	local w, d = RUG.X - inset * 2, RUG.Z - inset * 2
	for _, s in ipairs({ { Vector3.new(w, 0.35, 3), Vector3.new(0, 0, d / 2) }, { Vector3.new(w, 0.35, 3), Vector3.new(0, 0, -d / 2) }, { Vector3.new(3, 0.35, d), Vector3.new(w / 2, 0, 0) }, { Vector3.new(3, 0.35, d), Vector3.new(-w / 2, 0, 0) } }) do
		P({ Size = s[1], Position = O + Vector3.new(RX, 0.08, RZ) + s[2], Color = C(228, 178, 100), Material = Enum.Material.SmoothPlastic })
	end
end
-- walls with tall skirting, dado rail and soft wallpaper stripes
local WALL, WALL2 = C(150, 116, 92), C(160, 126, 100)
P({ Size = Vector3.new(640, 200, 4), Position = O + Vector3.new(0, 100, -160), Color = WALL, Material = Enum.Material.Plaster })
P({ Size = Vector3.new(4, 200, 560), Position = O + Vector3.new(222, 100, 120), Color = WALL, Material = Enum.Material.Plaster })
P({ Size = Vector3.new(4, 200, 560), Position = O + Vector3.new(-222, 100, 120), Color = WALL, Material = Enum.Material.Plaster })
for x = -300, 300, 24 do P({ Size = Vector3.new(10, 200, 0.4), Position = O + Vector3.new(x, 100, -157.8), Color = WALL2, Material = Enum.Material.Plaster }) end
for z = -140, 380, 24 do P({ Size = Vector3.new(0.4, 200, 10), Position = O + Vector3.new(219.8, 100, z), Color = WALL2, Material = Enum.Material.Plaster }) end
P({ Size = Vector3.new(640, 12, 3), Position = O + Vector3.new(0, 6, -157), Color = C(220, 206, 190), Material = Enum.Material.SmoothPlastic })
P({ Size = Vector3.new(3, 12, 560), Position = O + Vector3.new(219, 6, 120), Color = C(220, 206, 190), Material = Enum.Material.SmoothPlastic })
P({ Size = Vector3.new(640, 3, 3), Position = O + Vector3.new(0, 70, -157), Color = C(200, 180, 160), Material = Enum.Material.SmoothPlastic })
P({ Size = Vector3.new(3, 3, 560), Position = O + Vector3.new(219, 70, 120), Color = C(200, 180, 160), Material = Enum.Material.SmoothPlastic })
-- big furniture hugging the rug edge (hamster's-eye scale): bed spills out of the top-left corner
place("BRT2 cozy wooden single bed", 120, Vector3.new(-176, 0, -104), 90, 260)
local ns = place("BRT blue wooden bedside table", 44, Vector3.new(-64, 0, -126), 0)
if ns then for _, d in ipairs(ns:GetDescendants()) do if d:IsA("MeshPart") then d.TextureID = "" d.Color = C(74, 104, 146) d.Material = Enum.Material.Wood end end end
place("BRT small low wooden bookcase", 88, Vector3.new(24, 0, -128), 0)
local teddy = place("BRT2 soft honey tan plush teddy", 150, Vector3.new(124, 0, -116), 190)
if teddy then for _, d in ipairs(teddy:GetDescendants()) do if d:IsA("BasePart") then d.CastShadow = false end end end
local lamp = place("BRT blue metal desk lamp", 140, Vector3.new(172, 0, -40), 210)
place("BRT pile of natural wooden toy blocks", 64, Vector3.new(-140, 0, -40), 20, 70)
if lamp then for _, d in ipairs(lamp:GetDescendants()) do if d:IsA("BasePart") then d.CastShadow = false end end end
-- wooden blocks, crayons, track and train built from parts (geometric, like the reference toys)
local function T(cls, size, cf, color, mat)
	return P({ ClassName = cls, Size = size, CFrame = CFrame.new(O) * cf, Color = color, Material = mat or Enum.Material.Wood })
end
local WOOD, BLUE, RED, GREEN, YEL = C(190, 140, 95), C(60, 80, 120), C(150, 75, 55), C(70, 110, 120), C(196, 160, 84)
local function cube(s, x, y, z, col, yaw) return T("Part", Vector3.new(s, s, s), CFrame.new(x, y + s / 2, z) * CFrame.Angles(0, math.rad(yaw or 0), 0), col) end
local function tri(w, h, x, y, z, col, yaw) return T("WedgePart", Vector3.new(w, h, w), CFrame.new(x, y + h / 2, z) * CFrame.Angles(0, math.rad(yaw or 0), 0), col) end
local function arch(w, h, x, y, z, col, yaw)
	local cf = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw or 0), 0)
	T("Part", Vector3.new(w, h * 0.35, w * 0.5), cf * CFrame.new(0, h * 0.825, 0), col)
	T("Part", Vector3.new(w * 0.28, h * 0.65, w * 0.5), cf * CFrame.new(-w * 0.36, h * 0.325, 0), col)
	T("Part", Vector3.new(w * 0.28, h * 0.65, w * 0.5), cf * CFrame.new(w * 0.36, h * 0.325, 0), col)
end
cube(30, -150, 0, -20, BLUE, 12) cube(26, -146, 0, 14, WOOD, -8) cube(24, -150, 30, -20, WOOD, 30)
tri(24, 20, -150, 54, -20, BLUE, 30) arch(40, 28, -150, 0, 52, RED, 90) cube(22, -146, 0, 92, YEL, 20)
cube(20, -158, 0, 124, WOOD, 5) tri(20, 16, -158, 20, 124, RED, 5) cube(18, -140, 0, 150, GREEN, 40)
local cols = { GREEN, C(214, 116, 58), C(116, 88, 164), C(192, 68, 68), YEL, C(68, 136, 88) }
local spots = { { -116, 96, 40 }, { -110, 116, -10 }, { -124, 134, 15 }, { -100, 150, 70 }, { -118, 166, -25 }, { -96, 176, 10 } }
for i, sp in ipairs(spots) do
	local cf = CFrame.new(sp[1], 2.7, sp[2]) * CFrame.Angles(0, math.rad(sp[3]), 0)
	T("Part", Vector3.new(33, 5.4, 5.4), cf, cols[i]).Shape = Enum.PartType.Cylinder
	T("Part", Vector3.new(3, 5.7, 5.7), cf * CFrame.new(-10.5, 0, 0), C(36, 36, 36)).Shape = Enum.PartType.Cylinder
	T("Part", Vector3.new(6, 3.2, 3.2), cf * CFrame.new(19, 0, 0), cols[i]).Shape = Enum.PartType.Cylinder
end
local c, r = Vector3.new(236, 0, 196), 150
local function onArc(a) return c + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r) end
local N = 28
for i = 0, N - 1 do
	local a0, a1 = math.rad(170 + i * 100 / N), math.rad(170 + (i + 1) * 100 / N)
	local am = (a0 + a1) / 2
	local p, tng = onArc(am), Vector3.new(-math.sin(am), 0, math.cos(am))
	local cf = CFrame.lookAt(p + Vector3.new(0, 1.3, 0), p + Vector3.new(0, 1.3, 0) + tng)
	local len = r * (a1 - a0) + 0.5
	T("Part", Vector3.new(16, 2.6, len), cf, C(214, 172, 122))
	for _, off in ipairs({ -3.8, 3.8 }) do T("Part", Vector3.new(1.4, 0.5, len), cf * CFrame.new(off, 1.2, 0), C(140, 100, 64)) end
end
local function car(a, col, top, engine)
	local p, tng = onArc(math.rad(a)), Vector3.new(-math.sin(math.rad(a)), 0, math.cos(math.rad(a)))
	local cf = CFrame.lookAt(p, p + tng) * CFrame.new(0, 1.2, 0)
	local k = 1.6
	T("Part", Vector3.new(8, 2, 12) * k, cf * CFrame.new(0, 3 * k, 0), C(56, 46, 46))
	for _, wz in ipairs({ -3.5, 3.5 }) do for _, wx in ipairs({ -4.2, 4.2 }) do
		T("Part", Vector3.new(1.2, 4, 4) * k, cf * CFrame.new(wx * k, 3.6 * k, wz * k), C(36, 36, 36)).Shape = Enum.PartType.Cylinder
	end end
	if engine then
		T("Part", Vector3.new(12, 7, 7) * k, cf * CFrame.new(0, 7.5 * k, -2 * k) * CFrame.Angles(0, math.rad(90), 0), col).Shape = Enum.PartType.Cylinder
		T("Part", Vector3.new(8, 9, 5) * k, cf * CFrame.new(0, 8.5 * k, 4 * k), C(186, 56, 48))
		T("Part", Vector3.new(9, 1.4, 6) * k, cf * CFrame.new(0, 13.6 * k, 4 * k), C(36, 36, 46))
		T("Part", Vector3.new(4, 2.6, 2.6) * k, cf * CFrame.new(0, 12.5 * k, -5 * k) * CFrame.Angles(0, 0, math.rad(90)), C(36, 36, 46)).Shape = Enum.PartType.Cylinder
	else
		T("Part", Vector3.new(8, 7, 11) * k, cf * CFrame.new(0, 7.5 * k, 0), col)
		T("Part", Vector3.new(9, 1.2, 12) * k, cf * CFrame.new(0, 11.6 * k, 0), top)
	end
end
car(250, C(52, 92, 168), nil, true) car(240, YEL, C(56, 46, 46)) car(230, C(178, 60, 52), C(56, 46, 46)) car(220, C(178, 60, 52), C(36, 36, 36))
-- LIGHT: night room; the desk lamp is the warm key light, a faint cool fill from the left.
-- Roblox lights reach 60 studs max, so the lamp's pool is a bulb light plus a few warm helpers on the floor below it.
local function L(cls, pos, range, bright, col, shadows, props)
	local a = P({ Size = Vector3.one, Position = O + pos, Transparency = 1, CanCollide = false, CastShadow = false })
	local l = Instance.new(cls) l.Range = range l.Brightness = bright l.Color = col l.Shadows = shadows or false
	for k, v in pairs(props or {}) do l[k] = v end
	l.Parent = a return l
end
local bulbPos = Vector3.new(174, 90, -22)
P({ Shape = Enum.PartType.Ball, Size = Vector3.new(9, 9, 9), Position = O + bulbPos, Material = Enum.Material.Neon, Color = C(255, 210, 140), CanCollide = false, CastShadow = false })
L("PointLight", Vector3.new(160, 80, -6), 60, 3.5, C(255, 170, 90), true)
do local a = P({ Size = Vector3.one, CFrame = CFrame.lookAt(O + Vector3.new(158, 80, -4), O + Vector3.new(70, 0, 10)), Transparency = 1, CanCollide = false, CastShadow = false })
	local sp = Instance.new("SpotLight") sp.Face = Enum.NormalId.Front sp.Angle = 70 sp.Range = 60 sp.Brightness = 4 sp.Color = C(255, 164, 76) sp.Shadows = true sp.Parent = a end
local WARM = C(255, 168, 92)
L("PointLight", Vector3.new(108, 52, 30), 60, 1.2, WARM, true)
L("PointLight", Vector3.new(66, 40, 34), 55, 0.8, WARM, false)
L("PointLight", Vector3.new(150, 40, 64), 55, 0.8, WARM, false)
L("PointLight", Vector3.new(110, 60, -110), 50, 0.6, WARM, false)
L("PointLight", Vector3.new(0, 58, 10), 60, 1.1, C(255, 214, 170), false)
L("PointLight", Vector3.new(-50, 58, 40), 60, 0.6, C(230, 214, 200), false)
L("PointLight", Vector3.new(-60, 50, -80), 60, 0.4, C(255, 214, 170), false)
L("PointLight", Vector3.new(170, 100, -130), 60, 1, WARM, false)
L("PointLight", Vector3.new(196, 80, -40), 60, 0.8, WARM, false)
L("PointLight", Vector3.new(-40, 110, -130), 60, 0.5, C(200, 190, 220), false)
L("PointLight", Vector3.new(-160, 110, -130), 60, 0.4, C(200, 190, 220), false)
for _, gx in ipairs({ -84, -28, 28, 84 }) do for _, gz in ipairs({ -60, 0, 60 }) do L("PointLight", Vector3.new(gx, 60, gz), 60, 0.55, C(255, 222, 186), false) end end
local COOL = C(110, 132, 255)
L("PointLight", Vector3.new(-150, 30, -40), 60, 0.6, COOL)
L("PointLight", Vector3.new(-150, 30, 80), 60, 0.6, COOL)
L("PointLight", Vector3.new(-120, 60, 190), 60, 0.6, COOL)
game.Lighting.LightingStyle = Enum.LightingStyle.Realistic -- local lights render properly (Soft washes them out)
preset({ L_Clock = 21.5, L_Bright = 1, L_Exposure = 0.6, L_Ambient = C(120, 100, 86), L_Outdoor = C(150, 126, 106),
	A_Density = 0.05, A_Haze = 0.2, A_Color = C(70, 70, 100), A_Decay = C(30, 30, 50),
	B_Int = 0.9, B_Thr = 0.9, R_Int = 0,
	C_Tint = C(255, 242, 228), C_Sat = -0.12, C_Contrast = 0.15, C_Bright = 0 })
return "built"
