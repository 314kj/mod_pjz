ID, O = "Throne", Vector3.new(0, 0, 12600)
__KIT__
__PRESET__
-- Act 4-3 nightmare throne: cracked lilac stone island ringed by swirly cloud, pillow throne with the shadow king top-right, candy canes, floating teddies
local rng = Random.new(43)
local function disc(d, y, col, mat, h)
	return P({ ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h or 0.6, d, d), CFrame = CFrame.new(O + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = col, Material = mat or Enum.Material.SmoothPlastic })
end
disc(300, -16, C(120, 100, 170), Enum.Material.Slate, 30)
disc(250, 0.05, C(150, 130, 190), Enum.Material.Slate)
disc(170, 0.1, C(162, 142, 202), Enum.Material.Slate)
disc(70, 0.15, C(176, 160, 222), Enum.Material.Slate)
for i = 1, 14 do -- cracks
	local a = rng:NextNumber(0, math.pi * 2)
	local p = O + Vector3.new(rng:NextNumber(-110, 110), 0.5, rng:NextNumber(-100, 100))
	P({ Size = Vector3.new(2.4, 0.1, rng:NextNumber(14, 36)), CFrame = CFrame.new(p) * CFrame.Angles(0, a, 0), Color = C(200, 186, 236) })
end
for i = 0, 23 do local a = i / 24 * math.pi * 2 local s = rng:NextNumber(54, 76) P({ ClassName = "Part", Shape = Enum.PartType.Ball, Size = Vector3.new(s, s * 0.5, s), Position = O + Vector3.new(math.cos(a) * 158, -6, math.sin(a) * 148), Color = ({ C(236, 226, 250), C(246, 220, 236) })[i % 2 + 1], Material = Enum.Material.SmoothPlastic, CanCollide = false }) end
for _, v in ipairs({ Vector3.new(0, 120, -700), Vector3.new(-400, 60, -500), Vector3.new(400, 80, -520) }) do P({ ClassName = "Part", Shape = Enum.PartType.Ball, Size = Vector3.new(500, 260, 40), Position = O + v, Color = C(70, 40, 120), Material = Enum.Material.Neon, Transparency = 0.6, CanCollide = false, CastShadow = false }) end
-- fewer, bigger cloud swirls clustered at the throne, front and left
for _, v in ipairs({ { 150, -60, 80 }, { 100, -140, 70 }, { -150, -40, 70 }, { -120, 100, 64 }, { 0, 160, 74 }, { 130, 110, 60 }, { -40, -160, 60 } }) do
	for k = 0, 2 do local s = v[3] * (1 - k * 0.2) P({ ClassName = "Part", Shape = Enum.PartType.Ball, Size = Vector3.new(s, s * 0.55, s), Position = O + Vector3.new(v[1] + k * 18 - 18, -4 + k * 3, v[2] + rng:NextNumber(-10, 10)), Color = ({ C(214, 204, 248), C(244, 236, 230), C(230, 210, 244) })[k + 1], Material = Enum.Material.SmoothPlastic, CanCollide = false }) end
end
place("C43 giant dark purple throne made of pillows", 140, Vector3.new(140, 12, -104), 230)
for k = 0, 2 do P({ Size = Vector3.new(76 - k * 16, 5, 64 - k * 14), CFrame = CFrame.new(O + Vector3.new(134, 2.5 + k * 5, -100)) * CFrame.Angles(0, math.rad(40), 0), Color = ({ C(250, 196, 220), C(200, 220, 250), C(226, 200, 246) })[k + 1], Material = Enum.Material.Fabric }) end
for k, v in ipairs({ { 96, -130 }, { 170, -50 }, { 110, -60 }, { 150, -150 } }) do P({ ClassName = "Part", Shape = Enum.PartType.Ball, Size = Vector3.new(30, 14, 22), CFrame = CFrame.new(O + Vector3.new(v[1], 6, v[2])) * CFrame.Angles(0, k, 0.2), Color = ({ C(250, 190, 214), C(190, 210, 250), C(250, 236, 214), C(220, 190, 250) })[k], Material = Enum.Material.Fabric }) end
for _, v in ipairs({ { -126, -60, 80, 20 }, { 132, 30, 76, -30 }, { -40, -132, 70, 0 }, { -110, 80, 70, 40 }, { 80, 120, 72, -20 } }) do
	place("C43 tall pink and white candy cane", v[3], Vector3.new(v[1], 0, v[2]), v[4])
end
for _, v in ipairs({ { -170, -150, 50 }, { 200, 160, 40 }, { -60, -230, 70 }, { 230, -40, 60 } }) do
	local t = place("C43 floating lavender plush teddy bear", 90, Vector3.new(v[1] * 0.8, 26, v[2] * 0.72), rng:NextNumber(0, 360))
	if t then for _, d in ipairs(t:GetDescendants()) do if d:IsA("MeshPart") then d.TextureID = "" d.Color = C(236, 196, 240) end end end
end
local function L(pos, range, b, col, sh) local a = P({ Size = Vector3.one, Position = O + pos, Transparency = 1, CanCollide = false, CastShadow = false }) local l = Instance.new("PointLight") l.Range = range l.Brightness = b l.Color = col l.Shadows = sh or false l.Parent = a end
for _, gx in ipairs({ -50, 0, 50 }) do for _, gz in ipairs({ -50, 0, 50 }) do L(Vector3.new(gx, 50, gz), 60, 0.5, C(220, 210, 255)) end end
L(Vector3.new(0, 40, 0), 50, 0.6, C(150, 170, 255))
L(Vector3.new(-120, 40, 80), 60, 1, C(120, 180, 255))
L(Vector3.new(118, 40, -100), 50, 2.5, C(255, 140, 180))
do local a = P({ Size = Vector3.one, CFrame = CFrame.lookAt(O + Vector3.new(110, 80, -90), O), Transparency = 1, CanCollide = false, CastShadow = false }) local sp = Instance.new("SpotLight") sp.Face = Enum.NormalId.Front sp.Angle = 90 sp.Range = 60 sp.Brightness = 3.5 sp.Color = C(255, 200, 170) sp.Shadows = true sp.Parent = a end
game.Lighting.LightingStyle = Enum.LightingStyle.Realistic
preset({ L_Clock = 0, L_Bright = 0.8, L_Exposure = 0.6, L_Ambient = C(110, 84, 160), L_Outdoor = C(120, 94, 170),
	A_Density = 0, A_Haze = 0, A_Color = C(80, 60, 140), A_Decay = C(40, 30, 90),
	B_Int = 1, B_Thr = 0.85, R_Int = 0,
	C_Tint = C(240, 232, 255), C_Sat = 0.1, C_Contrast = 0.15, C_Bright = 0 })
return "built throne"
