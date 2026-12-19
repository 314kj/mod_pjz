ID, O = "Candy", Vector3.new(0, 0, 11400)
__KIT__
__PRESET__
-- Act 4-1 nightmare candyland: swirling purple taffy floor, glowing gummy bears, melting lollipops, licorice arches
local rng = Random.new(41)
local function disc(d, y, col, mat)
	return P({ ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, d, d), CFrame = CFrame.new(O + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = col, Material = mat or Enum.Material.SmoothPlastic })
end
P({ ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(20, 460, 460), CFrame = CFrame.new(O + Vector3.new(0, -10.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = C(60, 36, 96), Material = Enum.Material.SmoothPlastic })
-- concentric swirl bands (alternating plum tones) form the taffy whirlpool; the play area stays the lightest
local cols = { C(196, 170, 240), C(70, 44, 150), C(130, 140, 230), C(120, 70, 200), C(80, 52, 160), C(140, 150, 236), C(124, 76, 206), C(150, 120, 226) }
for i, d in ipairs({ 260, 228, 196, 166, 136, 106, 76, 46 }) do disc(d, 0.05 * i, cols[i]).Reflectance = 0.12 end
for i = 0, 11 do local a = i / 12 * math.pi * 2 local g = P({ Size = Vector3.one, Position = O + Vector3.new(math.cos(a) * 122, 4, math.sin(a) * 122), Transparency = 1, CanCollide = false, CastShadow = false }) local l = Instance.new("PointLight") l.Range = 16 l.Brightness = 1 l.Color = C(210, 180, 255) l.Parent = g end
-- melted candy puddles around the rim
for i = 0, 9 do
	local a = i / 10 * math.pi * 2 + 0.3
	local r = 140 + rng:NextNumber(-6, 6)
	P({ ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, rng:NextNumber(30, 46), rng:NextNumber(30, 46)), CFrame = CFrame.new(O + Vector3.new(math.cos(a) * r, 0.5, math.sin(a) * r)) * CFrame.Angles(0, 0, math.rad(90)), Color = ({ C(255, 130, 200), C(140, 220, 255), C(200, 140, 255) })[i % 3 + 1], Material = Enum.Material.Glass, Transparency = 0.45 })
end
local function glow(pos, col, range, b) local a = P({ Size = Vector3.one, Position = O + pos, Transparency = 1, CanCollide = false, CastShadow = false }) local l = Instance.new("PointLight") l.Range = range l.Brightness = b l.Color = col l.Parent = a end
for _, v in ipairs({ { -100, -130, 56, 30, C(90, 220, 150) }, { 100, -130, 60, -30, C(220, 60, 90) }, { 168, 0, 54, -90, C(255, 170, 60) }, { -168, 0, 54, 90, C(220, 60, 90) }, { -110, 130, 48, 150, C(255, 220, 80) }, { 110, 130, 50, -150, C(90, 220, 150) } }) do
	local gb = place("C41 giant translucent glowing gummy bear", v[3] * 1.2, Vector3.new(v[1] * 0.92, 0, v[2] * 0.92), v[4])
	if gb then for _, d in ipairs(gb:GetDescendants()) do if d:IsA("MeshPart") then d.TextureID = "" d.Color = v[5] d.Material = Enum.Material.Glass d.Transparency = 0.25 end end end
	glow(Vector3.new(v[1] * 0.92, v[3] * 0.5, v[2] * 0.92), v[5], 40, 2.5)
	glow(Vector3.new(v[1] * 0.92, v[3] * 0.9, v[2] * 0.92), C(190, 120, 255), 14, 3)
end
for _, v in ipairs({ { -170, -70, 70 }, { -60, -160, 60 }, { 60, -168, 66 }, { 186, 60, 60 }, { -186, 90, 54 } }) do
	place("C41 tall swirl lollipop with dripping", v[3] * 1.5, Vector3.new(v[1] * 0.85, 0, v[2] * 0.85), rng:NextNumber(0, 360))
end
for _, v in ipairs({ { -96, -140, 20 }, { 100, -142, -20 }, { -150, 100, 60 }, { 150, 104, -60 } }) do
	place("C41 dark licorice rope arch", 70, Vector3.new(v[1], 0, v[2]), v[3])
end
-- light: deep purple dream night, magenta-violet rim, bright readable centre
for _, gx in ipairs({ -50, 0, 50 }) do for _, gz in ipairs({ -50, 0, 50 }) do glow(Vector3.new(gx, 50, gz), C(220, 200, 255), 60, 0.55) end end
glow(Vector3.new(0, 30, 0), C(230, 220, 255), 50, 0.6)
do local a = P({ Size = Vector3.one, CFrame = CFrame.lookAt(O + Vector3.new(-100, 80, -80), O), Transparency = 1, CanCollide = false, CastShadow = false }) local sp = Instance.new("SpotLight") sp.Face = Enum.NormalId.Front sp.Angle = 90 sp.Range = 60 sp.Brightness = 5 sp.Color = C(255, 120, 200) sp.Shadows = true sp.Parent = a end
glow(Vector3.new(130, 40, 40), C(100, 230, 230), 60, 1.5)
game.Lighting.LightingStyle = Enum.LightingStyle.Realistic
preset({ L_Clock = 0, L_Bright = 1, L_Exposure = 0.6, L_Ambient = C(70, 40, 110), L_Outdoor = C(80, 50, 120),
	A_Density = 0.12, A_Haze = 0.4, A_Color = C(90, 50, 140), A_Decay = C(50, 24, 90),
	B_Int = 1, B_Thr = 0.85, R_Int = 0,
	C_Tint = C(240, 226, 255), C_Sat = 0.15, C_Contrast = 0.15, C_Bright = 0 })
return "built candy"
