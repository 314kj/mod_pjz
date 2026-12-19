ID, O = "Mushroom", Vector3.new(0, 0, 8400)
__LOAD__
f = workspace.MushroomTest
__PATCH__
__PRESET__
game.Lighting.LightingStyle = Enum.LightingStyle.Realistic
preset({ L_Clock = 17, L_Bright = 1.6, L_Exposure = 0.1, L_Ambient = C(120, 110, 90), L_Outdoor = C(130, 120, 100),
	A_Density = 0.25, A_Haze = 1.2, A_Color = C(255, 214, 160), A_Decay = C(180, 130, 80),
	B_Int = 0.8, B_Thr = 0.9, R_Int = 0.1,
	C_Tint = C(255, 236, 205), C_Sat = 0.05, C_Contrast = 0.12, C_Bright = 0 })
-- R1: bright stone arena on a warm olive-brown floor, trees pushed back off the arena, toadstools 1.6x with warm glow, warm key from upper right
for _, p in ipairs(f:GetChildren()) do if p:IsA("BasePart") then
	if p.BrickColor == BrickColor.new("Earth yellow") then p.Color = C(200, 170, 120) p.Material = Enum.Material.Slate end
	if p.BrickColor == BrickColor.new("Slime green") then p.Color = C(110, 95, 55) p.Material = Enum.Material.Ground end
end end
each("big gnarled fantasy forest tree", function(m) local p = m:GetPivot().Position - O local d = Vector3.new(p.X, 0, p.Z) if d.Magnitude > 1 then move(m, d.Unit * 28) end end)
each("giant red toadstool mushroom", function(m) scale(m, 1.6) local cf, s = m:GetBoundingBox() local a = Instance.new("Part") a.Anchored = true a.Transparency = 1 a.CanCollide = false a.CastShadow = false a.Size = Vector3.one a.Position = cf.Position + Vector3.new(0, s.Y * 0.2, 0) a.Parent = f local l = Instance.new("PointLight") l.Range = 24 l.Brightness = 2 l.Color = C(255, 200, 120) l.Parent = a end)
each("mossy fallen hollow log", function(m) scale(m, 1.5) end)
L("SpotLight", Vector3.new(90, 110, -60), 60, 6, C(255, 190, 110), true, { Face = Enum.NormalId.Front, Angle = 80 }, Vector3.new(0, 0, 10))
L("PointLight", Vector3.new(0, 40, 0), 60, 1, C(255, 200, 130), false)
-- R4 (from r1): sandstone-grey slate arena, dark mossy floor, low golden sun with cool teal ambient for contrast, stronger mushroom glow
for _, p in ipairs(f:GetChildren()) do if p:IsA("BasePart") then
	if p.Material == Enum.Material.Slate then p.Color = C(196, 176, 144) end
	if p.Material == Enum.Material.Ground and p.Color == C(110, 95, 55) then p.Color = C(74, 84, 42) end
end end
for _, c in ipairs(f:GetChildren()) do local l = c:FindFirstChildOfClass("PointLight") if l and l.Range == 24 then l.Brightness = 4 l.Range = 32 end end
game.Lighting.ClockTime = 17.7 f:SetAttribute("L_Clock", 17.7)
game.Lighting.Brightness = 2.4 f:SetAttribute("L_Bright", 2.4)
game.Lighting.Ambient = C(90, 120, 112) f:SetAttribute("L_Ambient", C(90, 120, 112))
game.Lighting.OutdoorAmbient = C(90, 120, 112) f:SetAttribute("L_Outdoor", C(90, 120, 112))
return "mushroom r4"
