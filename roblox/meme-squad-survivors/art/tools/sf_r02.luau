ID, O = "Sunflower", Vector3.new(0, 0, 7800)
__LOAD__
f = workspace.SunflowerTest
__PATCH__
__PRESET__
game.Lighting.LightingStyle = Enum.LightingStyle.Realistic
preset({ L_Clock = 16.5, L_Bright = 2, L_Exposure = 0.1, L_Ambient = C(140, 120, 90), L_Outdoor = C(150, 130, 100),
	A_Density = 0.2, A_Haze = 1, A_Color = C(255, 220, 160), A_Decay = C(200, 150, 90),
	B_Int = 0.8, B_Thr = 0.9, R_Int = 0.1,
	C_Tint = C(255, 236, 205), C_Sat = 0.05, C_Contrast = 0.12, C_Bright = 0 })
-- R1: sandy arena, warmer olive ground without the grass tiling, bigger bales/fences hugging the arena, low golden sun, olive-teal shadows
for _, p in ipairs(f:GetChildren()) do if p:IsA("BasePart") then
	if p.Material == Enum.Material.Ground then p.Color = C(214, 170, 100) p.Material = Enum.Material.Sand end
	if p.Material == Enum.Material.LeafyGrass then p.Color = C(140, 160, 70) p.Material = Enum.Material.SmoothPlastic end
end end
each("section of rustic wooden picket", function(m) scale(m, 1.4) end)
local bales = {} each("round golden haystack bale", function(m) table.insert(bales, m) end)
local spots = { Vector3.new(96, 0, -92), Vector3.new(104, 0, -60), Vector3.new(-98, 0, 92) }
for i, m in ipairs(bales) do scale(m, 2) local p = m:GetPivot() m:PivotTo(CFrame.new(O.X + spots[i].X, p.Position.Y, O.Z + spots[i].Z) * (p - p.Position)) end
local sc = M("friendly scarecrow") local p = sc:GetPivot() sc:PivotTo(CFrame.new(O.X + 94, p.Position.Y, O.Z + 92) * (p - p.Position))
local cart = M("small wooden farm cart") scale(cart, 1.4) local cp = cart:GetPivot() cart:PivotTo(CFrame.new(O.X - 98, cp.Position.Y, O.Z + 34) * (cp - cp.Position))
game.Lighting.ClockTime = 17.3 f:SetAttribute("L_Clock", 17.3)
game.Lighting.Brightness = 2.6 f:SetAttribute("L_Bright", 2.6)
game.Lighting.Ambient = C(100, 124, 110) f:SetAttribute("L_Ambient", C(100, 124, 110))
game.Lighting.OutdoorAmbient = C(110, 132, 116) f:SetAttribute("L_Outdoor", C(110, 132, 116))
L("PointLight", Vector3.new(0, 40, 0), 60, 0.8, C(255, 210, 150), false)
-- R2: darker warm olive grass/hills (sun was turning it neon), bright gold sand arena with a wide warm pool, cooler blue shadows, lower sun
for _, p in ipairs(f:GetChildren()) do if p:IsA("BasePart") then
	if p.Color == C(140, 160, 70) then p.Color = C(112, 124, 48) end
	if p.Material == Enum.Material.Sand then p.Color = C(235, 186, 112) end
end end
L("PointLight", Vector3.new(-30, 30, 0), 60, 2.5, C(255, 200, 120), false)
L("PointLight", Vector3.new(30, 30, 20), 60, 2.5, C(255, 200, 120), false)
game.Lighting.ClockTime = 17.6 f:SetAttribute("L_Clock", 17.6)
game.Lighting.Ambient = C(110, 130, 170) f:SetAttribute("L_Ambient", C(110, 130, 170))
game.Lighting.OutdoorAmbient = C(110, 130, 170) f:SetAttribute("L_Outdoor", C(110, 130, 170))
return "sunflower r2"
