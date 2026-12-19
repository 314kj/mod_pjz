ID, O = "Candy", Vector3.new(0, 0, 11400)
__KIT__
__PRESET__
-- Act 4-1 nightmare candyland: swirling purple taffy floor, glowing gummy bears, melting lollipops, licorice arches
local rng = Random.new(41)
local function disc(d, y, col, mat)
	return P({ ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, d, d), CFrame = CFrame.new(O + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = col, Material = mat or Enum.Material.SmoothPlastic })
end
P({ ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(20, 460, 460), CFrame = CFrame.new(O + Vector3.new(0, -10.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = C(66, 40, 110), Material = Enum.Material.SmoothPlastic })
-- concentric swirl bands (alternating plum tones) form the taffy whirlpool; the play area stays the lightest
local cols = { C(196, 170, 240), C(84, 60, 170), C(116, 150, 230), C(92, 66, 180), C(126, 160, 236), C(100, 74, 192), C(134, 168, 240), C(118, 92, 206) }
for i, d in ipairs({ 260, 228, 196, 166, 136, 106, 76, 46 }) do disc(d, 0.05 * i, cols[i]) end
-- melted candy puddles around the rim
for i = 0, 9 do
	local a = i / 10 * math.pi * 2 + 0.3
	local r = 140 + rng:NextNumber(-6, 6)
	P({ ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, rng:NextNumber(30, 46), rng:NextNumber(30, 46)), CFrame = CFrame.new(O + Vector3.new(math.cos(a) * r, 0.5, math.sin(a) * r)) * CFrame.Angles(0, 0, math.rad(90)), Color = ({ C(255, 130, 200), C(140, 220, 255), C(200, 140, 255) })[i % 3 + 1], Material = Enum.Material.Glass, Transparency = 0.45 })
end
local function glow(pos, col, range, b) local a = P({ Size = Vector3.one, Position = O + pos, Transparency = 1, CanCollide = false, CastShadow = false }) local l = Instance.new("PointLight") l.Range = range l.Brightness = b l.Color = col l.Parent = a end
for _, v in ipairs({ { -130, -100, 60, 30, C(95, 214, 160) }, { 120, -110, 64, -30, C(217, 74, 106) }, { 160, -10, 56, -80, C(255, 190, 80) }, { -164, 20, 50, 80, C(217, 74, 106) }, { -120, 130, 48, 150, C(255, 190, 80) }, { 140, 120, 52, -150, C(95, 214, 160) } }) do
	local gb = place("C41 giant translucent glowing gummy bear", v[3] * 1.3, Vector3.new(v[1] * 0.85, 0, v[2] * 0.85), v[4])
	if gb then for _, d in ipairs(gb:GetDescendants()) do if d:IsA("MeshPart") then d.TextureID = "" d.Color = v[5] d.Material = Enum.Material.Glass d.Transparency = 0.25 end end end
	glow(Vector3.new(v[1], v[3] * 0.5, v[2]), v[5], 40, 2)
end
for _, v in ipairs({ { -170, -70, 70 }, { -60, -160, 60 }, { 60, -168, 66 }, { 186, 60, 60 }, { -186, 90, 54 } }) do
	place("C41 tall swirl lollipop with dripping", v[3] * 1.5, Vector3.new(v[1] * 0.85, 0, v[2] * 0.85), rng:NextNumber(0, 360))
end
for _, v in ipairs({ { -96, -140, 20 }, { 100, -142, -20 }, { -150, 100, 60 }, { 150, 104, -60 } }) do
	place("C41 dark licorice rope arch", 100, Vector3.new(v[1], 0, v[2]), v[3])
end
-- light: deep purple dream night, magenta-violet rim, bright readable centre
for _, gx in ipairs({ -50, 0, 50 }) do for _, gz in ipairs({ -50, 0, 50 }) do glow(Vector3.new(gx, 50, gz), C(220, 200, 255), 60, 0.55) end end
glow(Vector3.new(0, 30, 0), C(230, 220, 255), 50, 0.6)
do local a = P({ Size = Vector3.one, CFrame = CFrame.lookAt(O + Vector3.new(-100, 80, -80), O), Transparency = 1, CanCollide = false, CastShadow = false }) local sp = Instance.new("SpotLight") sp.Face = Enum.NormalId.Front sp.Angle = 90 sp.Range = 60 sp.Brightness = 3.5 sp.Color = C(255, 120, 200) sp.Shadows = true sp.Parent = a end
glow(Vector3.new(110, 40, 60), C(120, 220, 255), 60, 1)
for _, v in ipairs({ { -150, -60 }, { -50, -140 }, { 50, -146 }, { 160, 52 } }) do glow(Vector3.new(v[1], 30, v[2]), C(255, 160, 120), 40, 1.5) end
game.Lighting.LightingStyle = Enum.LightingStyle.Realistic
preset({ L_Clock = 0, L_Bright = 1, L_Exposure = 0.6, L_Ambient = C(90, 58, 140), L_Outdoor = C(100, 66, 150),
	A_Density = 0, A_Haze = 0, A_Color = C(40, 22, 70), A_Decay = C(30, 10, 50),
	B_Int = 1, B_Thr = 0.85, R_Int = 0,
	C_Tint = C(240, 226, 255), C_Sat = 0.15, C_Contrast = 0.15, C_Bright = 0 })
return "built candy"
