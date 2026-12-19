ID, O = "Crystal", Vector3.new(0, 0, 9600)
__KIT__
__PRESET__
-- Act 3-1 crystal planet: round cracked violet stone plaza on a floating rock island, crystals / alien coral / rock arches around, crashed pod top-right
local rng = Random.new(31)
-- dark rocky island under everything
local base = P({ ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(30, 420, 420), CFrame = CFrame.new(O + Vector3.new(0, -15.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = C(62, 48, 98), Material = Enum.Material.Slate })
-- plaza: lighter violet disc with a darker ring and inner circle line, slabs suggested by thin grooves
P({ ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 236, 236), CFrame = CFrame.new(O + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = C(176, 156, 220), Material = Enum.Material.SmoothPlastic })
P({ ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.7, 210, 210), CFrame = CFrame.new(O + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = C(122, 106, 162), Material = Enum.Material.Slate })
P({ ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.75, 112, 112), CFrame = CFrame.new(O + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = C(104, 84, 150), Material = Enum.Material.SmoothPlastic })
P({ ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 106, 106), CFrame = CFrame.new(O + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = C(130, 114, 172), Material = Enum.Material.Slate })
for i = 0, 11 do
	local a = i / 12 * math.pi * 2
	local p = O + Vector3.new(math.cos(a) * 80, 0.5, math.sin(a) * 80)
	P({ Size = Vector3.new(1.6, 0.2, 50), CFrame = CFrame.lookAt(p, O + Vector3.new(0, 0.5, 0)), Color = C(64, 50, 96), Material = Enum.Material.SmoothPlastic })
end
-- raised rim rocks around the plaza edge
for i = 0, 23 do
	local a = i / 24 * math.pi * 2
	local r = 124 + rng:NextNumber(-4, 4)
	P({ Size = Vector3.new(rng:NextNumber(26, 36), rng:NextNumber(9, 13), rng:NextNumber(12, 18)), CFrame = CFrame.new(O + Vector3.new(math.cos(a) * r, 4.5, math.sin(a) * r)) * CFrame.Angles(0, -a + math.pi / 2, 0), Color = C(112, 90, 154), Material = Enum.Material.Slate })
end
-- props
local pod = place("C31 crashed round grey space escape pod", 76, Vector3.new(138, 0, -100), 220)
if pod then for _, d in ipairs(pod:GetDescendants()) do if d:IsA("MeshPart") then d.TextureID = "" d.Color = C(214, 216, 226) end end end
place("C31 twisted purple alien rock arch", 70, Vector3.new(-128, 0, -104), 30)
place("C31 twisted purple alien rock arch", 54, Vector3.new(-160, 0, -10), 80)
for _, v in ipairs({ { -166, 40, 44 }, { 166, 30, 40 }, { 24, -150, 64 }, { -70, 166, 34 }, { 104, 150, 36 }, { -132, -60, 56 }, { 160, -10, 46 }, { -40, -146, 56 }, { -126, 156, 34 }, { 164, 128, 34 }, { 0, 178, 30 } }) do
	place("C31 cluster of tall glowing violet purple", v[3] * 1.4, Vector3.new(v[1], 0, v[2]), rng:NextNumber(0, 360))
	local l = P({ Size = Vector3.one, Position = O + Vector3.new(v[1], v[3] * 0.5, v[2]), Transparency = 1, CanCollide = false, CastShadow = false })
	local pl = Instance.new("PointLight") pl.Range = 40 pl.Brightness = 3 pl.Color = C(200, 110, 255) pl.Parent = l
end
for _, v in ipairs({ { -96, -128 }, { 118, 98 }, { -116, 112 }, { 70, -136 }, { -150, -40 }, { 138, 30 } }) do
	place("C31 glowing cyan alien coral plant", 26, Vector3.new(v[1], 0, v[2]), rng:NextNumber(0, 360))
	local l = P({ Size = Vector3.one, Position = O + Vector3.new(v[1], 14, v[2]), Transparency = 1, CanCollide = false, CastShadow = false })
	local pl = Instance.new("PointLight") pl.Range = 26 pl.Brightness = 1.4 pl.Color = C(80, 230, 255) pl.Parent = l
end
for _, v in ipairs({ { 100, -60 }, { -84, 100 }, { 40, 120 }, { -100, -84 } }) do
	place("C31 small group of pink purple crystal", 16, Vector3.new(v[1], 0, v[2]), rng:NextNumber(0, 360))
end
for _, v in ipairs({ { 110, -120 }, { -170, 60 }, { 60, 160 } }) do place("C31 rounded dark purple space boulder", 20, Vector3.new(v[1], 0, v[2]), rng:NextNumber(0, 360)) end
L_ = nil
-- cool violet key from above-left + soft magenta fill; bright readable plaza
local function L(pos, range, b, col, sh) local a = P({ Size = Vector3.one, Position = O + pos, Transparency = 1, CanCollide = false, CastShadow = false }) local l = Instance.new("PointLight") l.Range = range l.Brightness = b l.Color = col l.Shadows = sh or false l.Parent = a end
for _, gx in ipairs({ -50, 0, 50 }) do for _, gz in ipairs({ -50, 0, 50 }) do L(Vector3.new(gx, 50, gz), 60, 0.5, C(220, 200, 255)) end end
L(Vector3.new(0, 30, 0), 50, 0.8, C(150, 190, 255), true)
do local a = P({ Size = Vector3.one, CFrame = CFrame.lookAt(O + Vector3.new(-90, 80, -60), O), Transparency = 1, CanCollide = false, CastShadow = false }) local sp = Instance.new("SpotLight") sp.Face = Enum.NormalId.Front sp.Angle = 90 sp.Range = 60 sp.Brightness = 4 sp.Color = C(255, 200, 150) sp.Shadows = true sp.Parent = a end
L(Vector3.new(120, 20, -70), 40, 2.5, C(255, 160, 80))
L(Vector3.new(0, 8, 0), 40, 4, C(170, 150, 255))
do local a = P({ Size = Vector3.one, CFrame = CFrame.lookAt(O + Vector3.new(110, 70, -90), O), Transparency = 1, CanCollide = false, CastShadow = false }) local sp = Instance.new("SpotLight") sp.Face = Enum.NormalId.Front sp.Angle = 80 sp.Range = 60 sp.Brightness = 3 sp.Color = C(255, 150, 60) sp.Shadows = true sp.Parent = a end
for _, v in ipairs({ { -150, 40 }, { 150, 30 }, { 24, -150 }, { 92, 132 }, { -110, 150 } }) do L(Vector3.new(v[1], 4, v[2]), 30, 1.5, C(80, 220, 255)) end
game.Lighting.LightingStyle = Enum.LightingStyle.Realistic
preset({ L_Clock = 0, L_Bright = 1, L_Exposure = 0.5, L_Ambient = C(80, 66, 120), L_Outdoor = C(88, 72, 130),
	A_Density = 0, A_Haze = 0, A_Color = C(120, 90, 200), A_Decay = C(60, 30, 120),
	B_Int = 1, B_Thr = 0.85, R_Int = 0,
	C_Tint = C(236, 226, 255), C_Sat = 0.15, C_Contrast = 0.15, C_Bright = 0 })
return "built crystal"
