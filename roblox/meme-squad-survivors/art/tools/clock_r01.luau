ID, O = "Clock", Vector3.new(0, 0, 12000)
__KIT__
__PRESET__
-- Act 4-2 dream clockwork: round pale-violet cobble plaza in a golden gear rim floating on a purple cloud sea, giant clocks / gears / clock spires around
local rng = Random.new(42)
local function disc(d, y, col, mat, h)
	return P({ ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h or 0.6, d, d), CFrame = CFrame.new(O + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = col, Material = mat or Enum.Material.SmoothPlastic })
end
-- cloud sea: many soft lavender balls below and around
for i = 1, 70 do
	local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(150, 300)
	local s = rng:NextNumber(40, 90)
	P({ ClassName = "Part", Shape = Enum.PartType.Ball, Size = Vector3.new(s, s * 0.6, s), Position = O + Vector3.new(math.cos(a) * r, rng:NextNumber(-30, -8), math.sin(a) * r), Color = ({ C(236, 190, 210), C(250, 206, 180), C(206, 186, 236) })[i % 3 + 1], Material = Enum.Material.SmoothPlastic, CanCollide = false, CastShadow = false })
end
disc(300, -30, C(170, 150, 214), Enum.Material.SmoothPlastic, 4)
-- plaza: thick gold rim, pale cobbles
disc(276, -4.2, C(200, 130, 80), Enum.Material.SmoothPlastic, 8)
for i = 0, 35 do local a = i / 36 * math.pi * 2 P({ Size = Vector3.new(10, 7, 8), CFrame = CFrame.new(O + Vector3.new(math.cos(a) * 140, -3.6, math.sin(a) * 140)) * CFrame.Angles(0, -a, 0), Color = C(190, 122, 74), Material = Enum.Material.SmoothPlastic }) end
disc(250, 0.05, C(206, 196, 238), Enum.Material.SmoothPlastic)
for i = 1, 160 do -- cobbles
	local a, r = rng:NextNumber(0, math.pi * 2), math.sqrt(rng:NextNumber(0, 1)) * 118
	local s = rng:NextNumber(8, 13)
	P({ Size = Vector3.new(s, 0.3, s * rng:NextNumber(0.7, 1)), CFrame = CFrame.new(O + Vector3.new(math.cos(a) * r, 0.3, math.sin(a) * r)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color = C(214 + rng:NextNumber(-5, 5), 204 + rng:NextNumber(-5, 5), 240), Material = Enum.Material.SmoothPlastic })
end
-- gears on the rim and clocks / spires around
for _, v in ipairs({ { -150, -60, 70 }, { 140, 80, 64 }, { -40, 150, 56 }, { 120, -120, 50 } }) do
	place("C42 large brass cog gear", v[3], Vector3.new(v[1], -24, v[2]), rng:NextNumber(0, 360))
end
for _, v in ipairs({ { -150, -110, 210, 70 }, { 160, -110, 150, 64 }, { 196, 40, 100, 56 }, { -190, 60, 260, 60 } }) do
	place("C42 big round antique clock face", v[4] * 2, Vector3.new(v[1] * 1.2, -30, v[2] * 1.3 - 30), v[3])
end
for _, v in ipairs({ { -186, 130, 70 }, { 196, -20, 80 }, { 60, -186, 64 } }) do place("C42 small purple stone clock tower", v[3] * 2, Vector3.new(v[1], -20, v[2]), rng:NextNumber(0, 360)) end
-- light: dreamy dusk, warm gold key + lilac fill, readable plaza
local function L(pos, range, b, col, sh) local a = P({ Size = Vector3.one, Position = O + pos, Transparency = 1, CanCollide = false, CastShadow = false }) local l = Instance.new("PointLight") l.Range = range l.Brightness = b l.Color = col l.Shadows = sh or false l.Parent = a end
for _, gx in ipairs({ -50, 0, 50 }) do for _, gz in ipairs({ -50, 0, 50 }) do L(Vector3.new(gx, 50, gz), 60, 0.5, C(240, 226, 255)) end end
do local a = P({ Size = Vector3.one, CFrame = CFrame.lookAt(O + Vector3.new(-90, 80, -90), O), Transparency = 1, CanCollide = false, CastShadow = false }) local sp = Instance.new("SpotLight") sp.Face = Enum.NormalId.Front sp.Angle = 90 sp.Range = 60 sp.Brightness = 3.5 sp.Color = C(255, 170, 90) sp.Shadows = true sp.Parent = a end
L(Vector3.new(110, 40, 60), 60, 1.2, C(170, 130, 255))
game.Lighting.LightingStyle = Enum.LightingStyle.Realistic
preset({ L_Clock = 18.3, L_Bright = 1.2, L_Exposure = 0.3, L_Ambient = C(120, 100, 160), L_Outdoor = C(130, 110, 170),
	A_Density = 0.2, A_Haze = 1.2, A_Color = C(130, 100, 180), A_Decay = C(255, 170, 130),
	B_Int = 0.9, B_Thr = 0.9, R_Int = 0,
	C_Tint = C(246, 236, 255), C_Sat = 0.1, C_Contrast = 0.1, C_Bright = 0 })
return "built clock"
