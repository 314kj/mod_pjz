ID, O = "Castle", Vector3.new(0, 0, 9000)
__LOAD__
f = workspace.CastleTest
__PATCH__
__PRESET__
game.Lighting.LightingStyle = Enum.LightingStyle.Realistic
preset({ L_Clock = 17, L_Bright = 1.6, L_Exposure = 0.1, L_Ambient = C(120, 110, 90), L_Outdoor = C(130, 120, 100),
	A_Density = 0.25, A_Haze = 1.2, A_Color = C(255, 214, 160), A_Decay = C(180, 130, 80),
	B_Int = 0.8, B_Thr = 0.9, R_Int = 0.1,
	C_Tint = C(255, 236, 205), C_Sat = 0.05, C_Contrast = 0.12, C_Bright = 0 })
-- R1: warm sandstone courtyard, tan stone arena, walls/towers pulled in, siege props 1.6x hugging the arena, amber lanterns at the arena corners, low warm sun + cool fill
for _, p in ipairs(f:GetChildren()) do if p:IsA("BasePart") then
	if p.Material == Enum.Material.Cobblestone then p.Color = C(162, 134, 104) end
	if p.Material == Enum.Material.Slate then p.Color = C(198, 172, 132) end
end end
each("section of stone castle wall", function(m) local p = m:GetPivot().Position - O
	if math.abs(p.X) > 160 and p.Z > -155 then move(m, Vector3.new(p.X > 0 and -30 or 30, 0, 0)) else move(m, Vector3.new(0, 0, 24)) end end)
each("round stone castle tower", function(m) local p = m:GetPivot().Position - O move(m, Vector3.new(p.X > 0 and -30 or 30, 0, 24)) end)
each("tall wooden pole with a yellow ban", function(m) move(m, Vector3.new(0, 0, 8)) end)
for _, n in ipairs({ "stack of three wooden barrels", "pile of wooden supply crates", "small wooden siege catapult" }) do
	each(n, function(m) scale(m, 1.6) local p = m:GetPivot().Position - O move(m, Vector3.new((p.X > 0 and 90 or -90) - p.X, 0, 0)) end)
end
for _, v in ipairs({ Vector3.new(-78, 12, -78), Vector3.new(78, 12, -78), Vector3.new(-78, 12, 78), Vector3.new(78, 12, 78) }) do L("PointLight", v, 24, 2.5, C(255, 170, 80), false) end
game.Lighting.ClockTime = 17.6 f:SetAttribute("L_Clock", 17.6)
game.Lighting.Brightness = 2.4 f:SetAttribute("L_Bright", 2.4)
game.Lighting.Ambient = C(100, 110, 132) f:SetAttribute("L_Ambient", C(100, 110, 132))
game.Lighting.OutdoorAmbient = C(104, 114, 136) f:SetAttribute("L_Outdoor", C(104, 114, 136))
-- R2: courtyard floor smooth warm sandstone (cobblestone texture read grey), arena opaque lighter sandstone, brighter lanterns, lower sun, muted crenel tops not possible (texture)
for _, p in ipairs(f:GetChildren()) do if p:IsA("BasePart") then
	if p.Material == Enum.Material.Cobblestone then p.Color = C(176, 146, 112) p.Material = Enum.Material.SmoothPlastic end
	if p.Material == Enum.Material.Slate then p.Color = C(210, 182, 140) p.Transparency = 0 end
end end
for _, c in ipairs(f:GetChildren()) do local l = c:FindFirstChildOfClass("PointLight") if l and l.Range == 24 then l.Brightness = 4 end end
game.Lighting.ClockTime = 17.8 f:SetAttribute("L_Clock", 17.8)
-- R3: olive grass ground so the stone arena stands out, catapults to the arena's front corners, walls/towers 20 studs closer, banner lights, cool blue fill
for _, p in ipairs(f:GetChildren()) do if p:IsA("BasePart") then
	if p.Color == C(176, 146, 112) and p.Material == Enum.Material.SmoothPlastic then p.Color = C(100, 120, 58) end
	if p.Material == Enum.Material.Slate then p.Color = C(212, 182, 138) end
end end
each("small wooden siege catapult", function(m) local p = m:GetPivot().Position - O move(m, Vector3.new((p.X > 0 and 84 or -84) - p.X, 0, 88 - p.Z)) end)
each("section of stone castle wall", function(m) local p = m:GetPivot().Position - O
	if math.abs(p.X) > 130 and p.Z > -130 then move(m, Vector3.new(p.X > 0 and -18 or 18, 0, 0)) else move(m, Vector3.new(0, 0, 14)) end end)
each("round stone castle tower", function(m) local p = m:GetPivot().Position - O move(m, Vector3.new(p.X > 0 and -18 or 18, 0, 14)) end)
each("tall wooden pole with a yellow ban", function(m) local cf = m:GetBoundingBox() local a = Instance.new("Part") a.Anchored = true a.Transparency = 1 a.CanCollide = false a.CastShadow = false a.Size = Vector3.one a.Position = cf.Position + Vector3.new(0, 0, 6) a.Parent = f local l = Instance.new("PointLight") l.Range = 25 l.Brightness = 2 l.Color = C(255, 170, 80) l.Parent = a end)
game.Lighting.Ambient = C(120, 140, 170) f:SetAttribute("L_Ambient", C(120, 140, 170))
game.Lighting.OutdoorAmbient = C(116, 134, 164) f:SetAttribute("L_Outdoor", C(116, 134, 164))
return "castle r3"
