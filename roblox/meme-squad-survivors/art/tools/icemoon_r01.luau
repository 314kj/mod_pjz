ID, O = "IceMoon", Vector3.new(0, 0, 10200)
__KIT__
__PRESET__
-- Act 3-2 ice moon base: cracked blue ice rink on a snowy plateau, sci-fi igloos joined by glowing pipes, ice spires, ringed planet behind
local rng = Random.new(32)
P({ ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(30, 440, 440), CFrame = CFrame.new(O + Vector3.new(0, -15.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = C(200, 220, 240), Material = Enum.Material.Snow })
-- ice rink with soft snowy edge
P({ Size = Vector3.new(226, 1.4, 206), Position = O + Vector3.new(0, 0.1, 0), Color = C(236, 244, 252), Material = Enum.Material.Snow })
P({ Size = Vector3.new(210, 1.5, 190), Position = O + Vector3.new(0, 0.15, 0), Color = C(44, 132, 210), Material = Enum.Material.SmoothPlastic, Reflectance = 0.3 })
for i = 1, 14 do -- cracks
	local a = rng:NextNumber(0, math.pi)
	local p = O + Vector3.new(rng:NextNumber(-80, 80), 0.95, rng:NextNumber(-70, 70))
	P({ Size = Vector3.new(0.5, 0.1, rng:NextNumber(14, 34)), CFrame = CFrame.new(p) * CFrame.Angles(0, a, 0), Color = C(170, 214, 245), Material = Enum.Material.SmoothPlastic, Transparency = 0.2 })
end
-- igloos around the rink
for _, v in ipairs({ { -128, -100, 70, 30 }, { 120, -104, 56, -30 }, { -150, 10, 50, 90 }, { 150, 0, 52, -90 }, { -130, 120, 60, 150 }, { 132, 122, 60, -150 } }) do
	place("C32 snowy sci-fi igloo dome base", v[3] * 0.85, Vector3.new(v[1], 0, v[2]), v[4])
	local l = P({ Size = Vector3.one, Position = O + Vector3.new(v[1], 8, v[2]) * 0.85 + O * 0.15 - O * 0.15, Transparency = 1, CanCollide = false, CastShadow = false })
	local pl = Instance.new("PointLight") pl.Range = 18 pl.Brightness = 0.8 pl.Color = C(255, 170, 130) pl.Parent = l
end
-- glowing pipes along the rink edges
for _, v in ipairs({ { -40, -104, 90 }, { 40, -104, 90 }, { -40, 110, 90 }, { 40, 110, 90 }, { -112, -50, 0 }, { -112, 54, 0 }, { 112, -50, 0 }, { 112, 54, 0 } }) do
	place("C32 straight segment of chunky metal pipe", 10, Vector3.new(v[1] * 1.12, 0, v[2] * 1.1), v[3], 84)
	local l = P({ Size = Vector3.one, Position = O + Vector3.new(v[1], 6, v[2]), Transparency = 1, CanCollide = false, CastShadow = false })
	local pl = Instance.new("PointLight") pl.Range = 14 pl.Brightness = 0.6 pl.Color = C(80, 200, 255) pl.Parent = l
end
for _, v in ipairs({ { -170, -60, 56 }, { 176, -60, 60 }, { -40, -150, 50 }, { 60, -156, 44 }, { -176, 80, 50 }, { 180, 70, 46 }, { 20, 168, 40 } }) do
	place("C32 tall jagged pale blue ice spire", v[3], Vector3.new(v[1], 0, v[2]), rng:NextNumber(0, 360))
end
for _, v in ipairs({ { 80, -150 }, { -90, -150 }, { -170, 150 }, { 170, 160 } }) do place("C32 snow covered rounded boulder", 18, Vector3.new(v[1], 0, v[2]), rng:NextNumber(0, 360)) end
-- ringed planet in the sky behind
local pc = O + Vector3.new(170, 110, -390)
P({ ClassName = "Part", Shape = Enum.PartType.Ball, Size = Vector3.new(150, 150, 150), Position = pc, Color = C(226, 196, 150), Material = Enum.Material.SmoothPlastic, CastShadow = false, CanCollide = false })
P({ ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 290, 290), CFrame = CFrame.new(pc) * CFrame.Angles(0, math.rad(15), math.rad(72)), Color = C(200, 180, 150), Material = Enum.Material.SmoothPlastic, Transparency = 0.35, CastShadow = false, CanCollide = false })
-- light: cool moonlight key with bright readable rink, warm-ish accent
local function L(pos, range, b, col, sh) local a = P({ Size = Vector3.one, Position = O + pos, Transparency = 1, CanCollide = false, CastShadow = false }) local l = Instance.new("PointLight") l.Range = range l.Brightness = b l.Color = col l.Shadows = sh or false l.Parent = a end
for _, gx in ipairs({ -50, 0, 50 }) do for _, gz in ipairs({ -45, 45 }) do L(Vector3.new(gx, 50, gz), 60, 0.5, C(220, 236, 255)) end end
do local a = P({ Size = Vector3.one, CFrame = CFrame.lookAt(O + Vector3.new(-100, 80, -80), O), Transparency = 1, CanCollide = false, CastShadow = false }) local sp = Instance.new("SpotLight") sp.Face = Enum.NormalId.Front sp.Angle = 90 sp.Range = 60 sp.Brightness = 4 sp.Color = C(210, 230, 255) sp.Shadows = true sp.Parent = a end
game.Lighting.LightingStyle = Enum.LightingStyle.Realistic
preset({ L_Clock = 0, L_Bright = 1.2, L_Exposure = 0.5, L_Ambient = C(120, 140, 180), L_Outdoor = C(136, 156, 196),
	A_Density = 0, A_Haze = 0, A_Color = C(160, 190, 230), A_Decay = C(80, 100, 160),
	B_Int = 0.9, B_Thr = 0.9, R_Int = 0,
	C_Tint = C(232, 242, 255), C_Sat = 0.1, C_Contrast = 0.12, C_Bright = 0 })
return "built icemoon"
