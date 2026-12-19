ID, O = "Mothership", Vector3.new(0, 0, 10800)
__KIT__
__PRESET__
-- Act 3-3 mothership bridge: round metal deck with glowing cyan + orange rings, machines and airlocks around, robot arms at the front, big windows to space behind
local function disc(d, y, col, mat, tr)
	return P({ ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, d, d), CFrame = CFrame.new(O + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = col, Material = mat or Enum.Material.SmoothPlastic, Transparency = tr or 0 })
end
P({ Size = Vector3.new(460, 4, 420), Position = O + Vector3.new(0, -2.2, -20), Color = C(52, 56, 74), Material = Enum.Material.DiamondPlate })
disc(250, 0.05, C(98, 102, 122), Enum.Material.Metal)
disc(236, 0.1, C(255, 150, 60), Enum.Material.Neon)
disc(232, 0.15, C(112, 116, 138), Enum.Material.Metal)
disc(150, 0.2, C(90, 220, 255), Enum.Material.Neon)
disc(146, 0.25, C(120, 124, 146), Enum.Material.Metal)
disc(66, 0.3, C(255, 150, 60), Enum.Material.Neon)
disc(62, 0.35, C(130, 134, 156), Enum.Material.Metal)
for i = 0, 15 do -- deck panel seams
	local a = i / 16 * math.pi * 2
	local p = O + Vector3.new(math.cos(a) * 96, 0.45, math.sin(a) * 96)
	P({ Size = Vector3.new(0.8, 0.1, 50), CFrame = CFrame.lookAt(p, O + Vector3.new(0, 0.45, 0)), Color = C(80, 84, 104) })
end
-- back wall with two big windows to space
P({ Size = Vector3.new(460, 150, 6), Position = O + Vector3.new(0, 75, -190), Color = C(120, 116, 140), Material = Enum.Material.Metal })
place("C33 large curved spaceship window frame", 80, Vector3.new(-110, 30, -184), 0, 150)
place("C33 large curved spaceship window frame", 80, Vector3.new(110, 30, -184), 0, 150)
P({ Size = Vector3.new(6, 150, 420), Position = O + Vector3.new(-228, 75, -20), Color = C(110, 106, 130), Material = Enum.Material.Metal })
P({ Size = Vector3.new(6, 150, 420), Position = O + Vector3.new(228, 75, -20), Color = C(110, 106, 130), Material = Enum.Material.Metal })
-- machines and airlocks around the deck
place("C33 rounded sci-fi airlock door pod", 46, Vector3.new(0, 0, -150), 0)
place("C33 rounded sci-fi airlock door pod", 40, Vector3.new(-112, 0, -112), 40)
place("C33 rounded sci-fi airlock door pod", 40, Vector3.new(112, 0, -112), -40)
place("C33 bulky sci-fi spaceship machine console", 56, Vector3.new(-166, 0, -30), 90)
place("C33 bulky sci-fi spaceship machine console", 56, Vector3.new(166, 0, -30), -90)
place("C33 bulky sci-fi spaceship machine console", 50, Vector3.new(0, 0, 170), 180)
place("C33 big white robotic arm with a three finger", 50, Vector3.new(-150, 0, 100), 130)
place("C33 big white robotic arm with a three finger", 50, Vector3.new(150, 0, 100), -130)
-- lights: cool overhead wash, warm accents on the machines, glow from the rings
local function L(pos, range, b, col, sh) local a = P({ Size = Vector3.one, Position = O + pos, Transparency = 1, CanCollide = false, CastShadow = false }) local l = Instance.new("PointLight") l.Range = range l.Brightness = b l.Color = col l.Shadows = sh or false l.Parent = a end
for _, gx in ipairs({ -60, 0, 60 }) do for _, gz in ipairs({ -55, 0, 55 }) do L(Vector3.new(gx, 55, gz), 60, 0.6, C(220, 226, 255)) end end
for _, v in ipairs({ { -166, -30 }, { 166, -30 }, { 0, 170 }, { 0, -150 } }) do L(Vector3.new(v[1], 30, v[2]), 40, 1.5, C(255, 170, 90)) end
for _, v in ipairs({ { -110, -170 }, { 110, -170 } }) do L(Vector3.new(v[1], 50, v[2]), 60, 1.5, C(140, 120, 255)) end
game.Lighting.LightingStyle = Enum.LightingStyle.Realistic
preset({ L_Clock = 0, L_Bright = 0.8, L_Exposure = 0.4, L_Ambient = C(110, 110, 140), L_Outdoor = C(120, 120, 150),
	A_Density = 0, A_Haze = 0, A_Color = C(120, 120, 180), A_Decay = C(60, 60, 120),
	B_Int = 1, B_Thr = 0.85, R_Int = 0,
	C_Tint = C(240, 236, 255), C_Sat = 0.1, C_Contrast = 0.15, C_Bright = 0 })
return "built mothership"
