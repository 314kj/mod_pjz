ID, O = "Mothership", Vector3.new(0, 0, 10800)
__KIT__
__PRESET__
-- Act 3-3 mothership bridge: round metal deck with glowing cyan + orange rings, machines and airlocks around, robot arms at the front, big windows to space behind
local function disc(d, y, col, mat, tr)
	return P({ ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, d, d), CFrame = CFrame.new(O + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = col, Material = mat or Enum.Material.SmoothPlastic, Transparency = tr or 0 })
end
P({ Size = Vector3.new(460, 4, 420), Position = O + Vector3.new(0, -2.2, -20), Color = C(90, 93, 122), Material = Enum.Material.DiamondPlate })
disc(268, 0.02, C(46, 48, 66), Enum.Material.Metal)
disc(256, 0.05, C(168, 172, 202), Enum.Material.SmoothPlastic)
disc(234, 0.1, C(255, 150, 60), Enum.Material.Neon, 0.35)
disc(226, 0.15, C(140, 146, 178), Enum.Material.SmoothPlastic)
disc(148, 0.2, C(90, 220, 255), Enum.Material.Neon)
disc(146, 0.25, C(150, 156, 188), Enum.Material.SmoothPlastic)
disc(64, 0.3, C(255, 150, 60), Enum.Material.Neon)
disc(62, 0.35, C(150, 156, 190), Enum.Material.SmoothPlastic)
for i = 0, 15 do -- deck panel seams
	local a = i / 16 * math.pi * 2
	local p = O + Vector3.new(math.cos(a) * 96, 0.45, math.sin(a) * 96)
	P({ Size = Vector3.new(0.8, 0.1, 50), CFrame = CFrame.lookAt(p, O + Vector3.new(0, 0.45, 0)), Color = C(80, 84, 104) })
end
-- back wall with two big windows to space
P({ Size = Vector3.new(460, 150, 6), Position = O + Vector3.new(0, 75, -190), Color = C(110, 120, 150), Material = Enum.Material.Metal })
for _, x in ipairs({ -205, 205 }) do P({ ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(150, 10, 10), CFrame = CFrame.new(O + Vector3.new(x, 75, -184)) * CFrame.Angles(0, 0, math.rad(90)), Color = C(170, 168, 190), Material = Enum.Material.Metal }) P({ Size = Vector3.new(2, 120, 1), Position = O + Vector3.new(x, 75, -178.5), Color = C(255, 150, 60), Material = Enum.Material.Neon }) end
for _, x in ipairs({ -110, 110 }) do
	P({ Size = Vector3.new(176, 96, 1), Position = O + Vector3.new(x, 70, -186.5), Color = C(24, 18, 52), Material = Enum.Material.Neon })
	P({ Size = Vector3.new(160, 6, 3), Position = O + Vector3.new(x, 118, -186), Color = C(190, 186, 210), Material = Enum.Material.Metal })
	P({ Size = Vector3.new(160, 6, 3), Position = O + Vector3.new(x, 22, -186), Color = C(190, 186, 210), Material = Enum.Material.Metal })
	local r = Random.new(x + 500)
	for i = 1, 40 do P({ ClassName = "Part", Shape = Enum.PartType.Ball, Size = Vector3.one * r:NextNumber(0.6, 1.6), Position = O + Vector3.new(x + r:NextNumber(-84, 84), r:NextNumber(28, 112), -185.8), Color = C(255, 255, 255), Material = Enum.Material.Neon, CastShadow = false }) end
	P({ ClassName = "Part", Shape = Enum.PartType.Ball, Size = Vector3.new(50, 30, 1), Position = O + Vector3.new(x + 20, 80, -186), Color = C(110, 60, 180), Material = Enum.Material.Neon, Transparency = 0.5, CastShadow = false })
end
P({ Size = Vector3.new(6, 150, 420), Position = O + Vector3.new(-228, 75, -20), Color = C(100, 102, 132), Material = Enum.Material.Metal })
P({ Size = Vector3.new(6, 150, 420), Position = O + Vector3.new(228, 75, -20), Color = C(100, 102, 132), Material = Enum.Material.Metal })
-- machines and airlocks around the deck
place("C33 rounded sci-fi airlock door pod", 46, Vector3.new(0, 0, -150), 0)
place("C33 rounded sci-fi airlock door pod", 40, Vector3.new(-112, 0, -112), 40)
place("C33 rounded sci-fi airlock door pod", 40, Vector3.new(112, 0, -112), -40)
local m1 = place("C33 bulky sci-fi spaceship machine console", 96, Vector3.new(-132, 0, -64), 60)
local m2 = place("C33 bulky sci-fi spaceship machine console", 96, Vector3.new(132, 0, -64), -60)
local m3 = place("C33 bulky sci-fi spaceship machine console", 44, Vector3.new(0, 0, 168), 180)
for _, m in ipairs({ m1, m2, m3 }) do if m then for _, d in ipairs(m:GetDescendants()) do if d:IsA("MeshPart") then d.TextureID = "" d.Color = C(178, 176, 200) end end end end
place("C33 big white robotic arm with a three finger", 70, Vector3.new(-128, 0, 84), 130)
place("C33 big white robotic arm with a three finger", 70, Vector3.new(128, 0, 84), -130)
-- lights: cool overhead wash, warm accents on the machines, glow from the rings
local function L(pos, range, b, col, sh) local a = P({ Size = Vector3.one, Position = O + pos, Transparency = 1, CanCollide = false, CastShadow = false }) local l = Instance.new("PointLight") l.Range = range l.Brightness = b l.Color = col l.Shadows = sh or false l.Parent = a end
for _, gx in ipairs({ -60, 0, 60 }) do for _, gz in ipairs({ -55, 0, 55 }) do L(Vector3.new(gx, 55, gz), 60, 0.6, C(220, 226, 255)) end end
for _, v in ipairs({ { -150, -40 }, { 150, -40 }, { 0, 160 }, { 0, -150 } }) do L(Vector3.new(v[1], 30, v[2]), 40, 1.5, C(255, 170, 90)) end
L(Vector3.new(30, 40, 10), 60, 0.4, C(255, 190, 120), true)
L(Vector3.new(0, 60, 80), 60, 1.2, C(255, 190, 130), true)
for i = 0, 5 do local a = i / 6 * math.pi * 2 L(Vector3.new(math.cos(a) * 118, 8, math.sin(a) * 118), 26, 1.2, C(255, 150, 70)) end
L(Vector3.new(0, 40, -120), 60, 0.6, C(120, 200, 255))
for _, v in ipairs({ { -110, -170 }, { 110, -170 } }) do L(Vector3.new(v[1], 50, v[2]), 60, 1.5, C(140, 120, 255)) end
game.Lighting.LightingStyle = Enum.LightingStyle.Realistic
preset({ L_Clock = 0, L_Bright = 1.2, L_Exposure = 0.6, L_Ambient = C(96, 96, 136), L_Outdoor = C(110, 110, 150),
	A_Density = 0, A_Haze = 0, A_Color = C(120, 120, 180), A_Decay = C(60, 60, 120),
	B_Int = 1, B_Thr = 0.85, R_Int = 0,
	C_Tint = C(240, 236, 255), C_Sat = 0.1, C_Contrast = 0.15, C_Bright = 0 })
return "built mothership"
