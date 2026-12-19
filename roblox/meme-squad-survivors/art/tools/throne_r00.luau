ID, O = "Throne", Vector3.new(0, 0, 12600)
__KIT__
__PRESET__
-- Act 4-3 nightmare throne: cracked lilac stone island ringed by swirly cloud, pillow throne with the shadow king top-right, candy canes, floating teddies
local rng = Random.new(43)
local function disc(d, y, col, mat, h)
	return P({ ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h or 0.6, d, d), CFrame = CFrame.new(O + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = col, Material = mat or Enum.Material.SmoothPlastic })
end
disc(300, -16, C(76, 60, 120), Enum.Material.Slate, 30)
disc(250, 0.05, C(150, 138, 196), Enum.Material.Slate)
disc(170, 0.1, C(160, 148, 206), Enum.Material.Slate)
disc(80, 0.15, C(170, 158, 214), Enum.Material.Slate)
for i = 1, 26 do -- cracks
	local a = rng:NextNumber(0, math.pi * 2)
	local p = O + Vector3.new(rng:NextNumber(-110, 110), 0.5, rng:NextNumber(-100, 100))
	P({ Size = Vector3.new(0.8, 0.1, rng:NextNumber(10, 30)), CFrame = CFrame.new(p) * CFrame.Angles(0, a, 0), Color = C(96, 84, 140) })
end
-- swirly cloud ring hugging the island rim
for i = 0, 29 do
	local a = i / 30 * math.pi * 2
	local s = rng:NextNumber(30, 48)
	P({ ClassName = "Part", Shape = Enum.PartType.Ball, Size = Vector3.new(s, s * 0.6, s), Position = O + Vector3.new(math.cos(a) * 150, rng:NextNumber(-4, 4), math.sin(a) * 140), Color = C(206, 196, 244), Material = Enum.Material.SmoothPlastic, CanCollide = false })
end
place("C43 giant dark purple throne made of pillows", 90, Vector3.new(118, 0, -110), 220)
for _, v in ipairs({ { -150, -70, 64, 20 }, { 160, 30, 60, -30 }, { -40, -160, 56, 0 }, { -170, 90, 52, 40 }, { 90, 150, 54, -20 } }) do
	place("C43 tall pink and white candy cane", v[3], Vector3.new(v[1], 0, v[2]), v[4])
end
for _, v in ipairs({ { -170, -150, 50 }, { 200, 160, 40 }, { -60, -230, 70 }, { 230, -40, 60 } }) do
	place("C43 floating lavender plush teddy bear", 40, Vector3.new(v[1], v[3], v[2]), rng:NextNumber(0, 360))
end
local function L(pos, range, b, col, sh) local a = P({ Size = Vector3.one, Position = O + pos, Transparency = 1, CanCollide = false, CastShadow = false }) local l = Instance.new("PointLight") l.Range = range l.Brightness = b l.Color = col l.Shadows = sh or false l.Parent = a end
for _, gx in ipairs({ -50, 0, 50 }) do for _, gz in ipairs({ -50, 0, 50 }) do L(Vector3.new(gx, 50, gz), 60, 0.5, C(220, 210, 255)) end end
L(Vector3.new(0, 20, 0), 50, 1.5, C(140, 230, 255))
L(Vector3.new(118, 40, -100), 50, 2, C(255, 120, 160))
game.Lighting.LightingStyle = Enum.LightingStyle.Realistic
preset({ L_Clock = 0, L_Bright = 0.8, L_Exposure = 0.6, L_Ambient = C(100, 84, 150), L_Outdoor = C(110, 94, 160),
	A_Density = 0, A_Haze = 0, A_Color = C(80, 60, 140), A_Decay = C(40, 30, 90),
	B_Int = 1, B_Thr = 0.85, R_Int = 0,
	C_Tint = C(240, 232, 255), C_Sat = 0.1, C_Contrast = 0.15, C_Bright = 0 })
return "built throne"
