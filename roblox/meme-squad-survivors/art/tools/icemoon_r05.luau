ID, O = "IceMoon", Vector3.new(0, 0, 10200)
__KIT__
__PRESET__
-- Act 3-2 ice moon base: cracked blue ice rink on a snowy plateau, sci-fi igloos joined by glowing pipes, ice spires, ringed planet behind
local rng = Random.new(32)
P({ ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(30, 440, 440), CFrame = CFrame.new(O + Vector3.new(0, -15.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = C(208, 224, 244), Material = Enum.Material.Snow })
-- ice rink with soft snowy edge
P({ Size = Vector3.new(232, 0.6, 208), Position = O + Vector3.new(0, 0.1, 0), Color = C(220, 234, 250), Material = Enum.Material.Snow })
P({ Size = Vector3.new(224, 0.7, 200), Position = O + Vector3.new(0, 0.15, 0), Color = C(92, 172, 230), Material = Enum.Material.SmoothPlastic, Reflectance = 0.15 })
for i = 1, 14 do -- cracks
	local a = rng:NextNumber(0, math.pi)
	local p = O + Vector3.new(rng:NextNumber(-70, 70), 0.55, rng:NextNumber(-60, 60))
	P({ Size = Vector3.new(0.5, 0.1, rng:NextNumber(14, 34)), CFrame = CFrame.new(p) * CFrame.Angles(0, a, 0), Color = C(160, 206, 240), Material = Enum.Material.SmoothPlastic, Transparency = 0.3 })
end
-- igloos around the rink
for _, v in ipairs({ { -128, -100, 70, 30 }, { 120, -104, 56, -30 }, { -150, 10, 50, 90 }, { 150, 0, 52, -90 }, { -130, 120, 60, 150 }, { 132, 122, 60, -150 } }) do
	place("C32 snowy sci-fi igloo dome base", v[3] * 0.84, Vector3.new(v[1] * 0.9, 0, v[2] * 0.9), v[4])
	local l = P({ Size = Vector3.one, Position = O + Vector3.new(v[1], 8, v[2]) * 0.85 + O * 0.15 - O * 0.15, Transparency = 1, CanCollide = false, CastShadow = false })
	local pl = Instance.new("PointLight") pl.Range = 25 pl.Brightness = 2 pl.Color = C(255, 160, 90) pl.Parent = l
end
-- one glowing pipe loop hugging the rink edge
for _, x in ipairs({ -84, -28, 28, 84 }) do for _, z in ipairs({ -108, 108 }) do place("C32 straight segment of chunky metal pipe", 15, Vector3.new(x, 0, z), 90, 56) end end
for _, z in ipairs({ -60, 0, 60 }) do for _, x in ipairs({ -120, 120 }) do place("C32 straight segment of chunky metal pipe", 15, Vector3.new(x, 0, z), 0, 56) end end
for _, x in ipairs({ -84, -28, 28, 84 }) do for _, z in ipairs({ -108, 108 }) do local l = P({ Size = Vector3.one, Position = O + Vector3.new(x, 5, z), Transparency = 1, CanCollide = false, CastShadow = false }) local pl = Instance.new("PointLight") pl.Range = 16 pl.Brightness = 1 pl.Color = C(80, 200, 255) pl.Parent = l end end
for _, v in ipairs({ { -170, -60, 56 }, { 176, -60, 60 }, { -40, -150, 50 }, { 60, -156, 44 }, { -176, 80, 50 }, { 180, 70, 46 }, { 20, 168, 40 } }) do
	place("C32 tall jagged pale blue ice spire", v[3], Vector3.new(v[1], 0, v[2]), rng:NextNumber(0, 360))
end
for _, v in ipairs({ { 80, -150 }, { -90, -150 }, { -170, 150 }, { 170, 160 } }) do place("C32 snow covered rounded boulder", 18, Vector3.new(v[1], 0, v[2]), rng:NextNumber(0, 360)) end
-- bumpy snow lip around the ice and extra spires on the bare bands
for i = 0, 39 do
	local t = i / 40
	local x, z
	if t < 0.25 then x, z = -112 + t * 4 * 224, -100 elseif t < 0.5 then x, z = 112, -100 + (t - 0.25) * 4 * 200 elseif t < 0.75 then x, z = 112 - (t - 0.5) * 4 * 224, 100 else x, z = -112, 100 - (t - 0.75) * 4 * 200 end
	local s = rng:NextNumber(7, 12)
	P({ ClassName = "Part", Shape = Enum.PartType.Ball, Size = Vector3.new(s * 1.6, s, s * 1.6), Position = O + Vector3.new(x * 1.06, 0, z * 1.08), Color = C(232, 242, 252), Material = Enum.Material.Snow, CanCollide = false })
end
for _, v in ipairs({ { -60, -150, 40 }, { 120, -150, 44 }, { -100, 160, 36 }, { 100, 170, 40 }, { -200, -10, 40 } }) do place("C32 tall jagged pale blue ice spire", v[3], Vector3.new(v[1], 0, v[2]), rng:NextNumber(0, 360)) end
for _, e in ipairs({ { Vector3.new(224, 0.3, 1.2), Vector3.new(0, 0.9, -100) }, { Vector3.new(224, 0.3, 1.2), Vector3.new(0, 0.9, 100) }, { Vector3.new(1.2, 0.3, 200), Vector3.new(-112, 0.9, 0) }, { Vector3.new(1.2, 0.3, 200), Vector3.new(112, 0.9, 0) } }) do P({ Size = e[1], Position = O + e[2], Color = C(120, 220, 255), Material = Enum.Material.Neon, Transparency = 0.3 }) end
for _, v in ipairs({ { -190, 120, 44 }, { 196, 120, 40 }, { -40, 190, 34 }, { 150, -170, 40 } }) do place("C32 tall jagged pale blue ice spire", v[3], Vector3.new(v[1], 0, v[2]), rng:NextNumber(0, 360)) end
-- ringed planet in the sky behind
local pc = O + Vector3.new(150, 30, -300)
P({ ClassName = "Part", Shape = Enum.PartType.Ball, Size = Vector3.new(130, 130, 130), Position = pc, Color = C(226, 196, 150), Material = Enum.Material.SmoothPlastic, CastShadow = false, CanCollide = false })
P({ ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 250, 250), CFrame = CFrame.new(pc) * CFrame.Angles(0, math.rad(15), math.rad(72)), Color = C(200, 180, 150), Material = Enum.Material.SmoothPlastic, Transparency = 0.35, CastShadow = false, CanCollide = false })
-- light: cool moonlight key with bright readable rink, warm-ish accent
local function L(pos, range, b, col, sh) local a = P({ Size = Vector3.one, Position = O + pos, Transparency = 1, CanCollide = false, CastShadow = false }) local l = Instance.new("PointLight") l.Range = range l.Brightness = b l.Color = col l.Shadows = sh or false l.Parent = a end
for _, gx in ipairs({ -50, 0, 50 }) do for _, gz in ipairs({ -45, 45 }) do L(Vector3.new(gx, 50, gz), 60, 0.5, C(220, 236, 255)) end end
do local a = P({ Size = Vector3.one, CFrame = CFrame.lookAt(O + Vector3.new(-110, 60, -90), O), Transparency = 1, CanCollide = false, CastShadow = false }) local sp = Instance.new("SpotLight") sp.Face = Enum.NormalId.Front sp.Angle = 90 sp.Range = 60 sp.Brightness = 5 sp.Color = C(255, 206, 160) sp.Shadows = true sp.Parent = a end
L(Vector3.new(130, 30, 80), 60, 0.8, C(255, 180, 130))
game.Lighting.LightingStyle = Enum.LightingStyle.Realistic
preset({ L_Clock = 0, L_Bright = 1.2, L_Exposure = 0.5, L_Ambient = C(50, 70, 120), L_Outdoor = C(90, 112, 165),
	A_Density = 0, A_Haze = 0, A_Color = C(160, 190, 230), A_Decay = C(80, 100, 160),
	B_Int = 0.9, B_Thr = 0.9, R_Int = 0,
	C_Tint = C(232, 242, 255), C_Sat = 0.1, C_Contrast = 0.12, C_Bright = 0 })
return "built icemoon"
