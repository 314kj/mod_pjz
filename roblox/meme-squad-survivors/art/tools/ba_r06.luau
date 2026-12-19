ID, O = "Bathroom", Vector3.new(0, 0, 7200)
__LOAD__
f = workspace.BathroomTest
__PATCH__
__PRESET__
game.Lighting.LightingStyle = Enum.LightingStyle.Realistic
-- R1: warm key from the window, cool dim fill; cream + grey-blue matte tiles; gold play-area border; towels bigger to the right; bottles smaller and back
for _, p in ipairs(f:GetChildren()) do if p:IsA("BasePart") then
	if p.BrickColor == BrickColor.new("Institutional white") then p.Color = C(245, 232, 205) end
	if p.BrickColor == BrickColor.new("Light blue") then p.Color = C(170, 186, 198) end
	if p.BrickColor == BrickColor.new("Turquoise") then p.Color = C(214, 170, 90) p.Material = Enum.Material.SmoothPlastic end
	if p.Material == Enum.Material.Plaster or p.Material == Enum.Material.CeramicTiles then p.Color = C(236, 220, 196) end
end end
local tw = M("neat stack of folded fluffy towels") scale(tw, 1.6) move(tw, Vector3.new(232, 0, 10))
local bt = M("two cute shampoo bottles") scale(bt, 0.6) move(bt, Vector3.new(10, 0, -50))
L("SpotLight", Vector3.new(90, 95, -118), 60, 5, C(255, 210, 150), true, { Face = Enum.NormalId.Front, Angle = 80 }, Vector3.new(0, 0, 10))
L("PointLight", Vector3.new(0, 50, 0), 60, 0.9, C(255, 214, 160), false)
L("PointLight", Vector3.new(90, 60, -70), 50, 1, C(255, 200, 140), false)
preset({ L_Clock = 15.5, L_Bright = 0.6, L_Exposure = 0.1, L_Ambient = C(110, 120, 140), L_Outdoor = C(120, 130, 150),
	A_Density = 0.05, A_Haze = 0.2, A_Color = C(200, 190, 170), A_Decay = C(120, 110, 100),
	B_Int = 0.8, B_Thr = 0.9, R_Int = 0,
	C_Tint = C(255, 238, 216), C_Sat = 0, C_Contrast = 0.12, C_Bright = 0 })
-- R2: muted cream/grey-blue floor (play square a touch lighter), low warm key from upper-left with cool fill from right, ducks smaller
local n = 0
for _, p in ipairs(f:GetChildren()) do if p:IsA("BasePart") and p.Size.Y < 2 and (p.Position.Y - O.Y) < 1.5 and p.Size.X < 40 and p.Size.X > 4 and p.Size.Z > 4 then
	local inside = math.abs(p.Position.X - O.X) < 70 and math.abs(p.Position.Z - O.Z) < 70
	local light = (p.Color.R + p.Color.G + p.Color.B) / 3 > 0.8
	p.Color = light and (inside and C(246, 238, 214) or C(228, 218, 192)) or (inside and C(170, 182, 196) or C(146, 156, 172))
	p.Material = Enum.Material.SmoothPlastic n += 1
end end
L("SpotLight", Vector3.new(-110, 70, -110), 60, 6, C(255, 210, 145), true, { Face = Enum.NormalId.Front, Angle = 75 }, Vector3.new(30, 0, 30))
L("PointLight", Vector3.new(150, 50, 30), 60, 0.7, C(150, 175, 210), false)
each("classic yellow rubber duck", function(m) scale(m, 0.6) end)
game.Lighting.Ambient = C(132, 126, 122) f:SetAttribute("L_Ambient", C(132, 126, 122))
game.Lighting.OutdoorAmbient = C(140, 134, 128) f:SetAttribute("L_Outdoor", C(140, 134, 128))
-- R3: the sky light tints the grey-blue tiles royal blue, so neutralise them and warm the grade; stronger warm key; calmer wall; pastel towels via tint not possible (texture), so warm key on them
for _, p in ipairs(f:GetChildren()) do if p:IsA("BasePart") then
	if p.Color == C(170, 182, 196) then p.Color = C(186, 186, 190) end
	if p.Color == C(146, 156, 172) then p.Color = C(164, 166, 174) end
	if p.Color == C(236, 220, 196) then p.Color = C(222, 204, 182) end
end end
L("SpotLight", Vector3.new(-90, 80, -100), 60, 8, C(255, 204, 136), true, { Face = Enum.NormalId.Front, Angle = 90 }, Vector3.new(10, 0, 20))
local cc = game.Lighting:FindFirstChild("PreviewCC") cc.TintColor = C(255, 230, 202) f:SetAttribute("C_Tint", C(255, 230, 202))
cc.Saturation = -0.1 f:SetAttribute("C_Sat", -0.1)
-- R5 (from r3): muted cream/grey-blue outside floor, arena tiles a step lighter, walls 15% dimmer, long low warm key across the floor
for _, p in ipairs(f:GetChildren()) do if p:IsA("BasePart") and p.Size.Y < 2 and (p.Position.Y - O.Y) < 1.5 and p.Size.X < 40 and p.Size.X > 4 and p.Size.Z > 4 then
	local inside = math.abs(p.Position.X - O.X) < 70 and math.abs(p.Position.Z - O.Z) < 70
	local light = (p.Color.R + p.Color.G + p.Color.B) / 3 > 0.8
	if inside then p.Color = light and C(250, 244, 226) or C(196, 200, 208) else p.Color = light and C(232, 220, 192) or C(169, 176, 188) end
end end
for _, p in ipairs(f:GetChildren()) do if p:IsA("BasePart") and p.Color == C(222, 204, 182) then p.Color = C(196, 180, 160) end end
L("SpotLight", Vector3.new(-150, 30, -60), 60, 6, C(255, 200, 130), true, { Face = Enum.NormalId.Front, Angle = 70 }, Vector3.new(0, 0, 20))
-- R6: a real low warm sun for long shadows (point/spot lights stop at 60 studs): ceiling no longer blocks light (transparent, no shadow), late-afternoon clock
for _, p in ipairs(f:GetChildren()) do if p:IsA("BasePart") and p.Size.X > 300 and p.Size.Z > 200 and (p.Position.Y - O.Y) > 100 then p.Transparency = 1 p.CastShadow = false end end
game.Lighting.ClockTime = 16.9 f:SetAttribute("L_Clock", 16.9)
game.Lighting.Brightness = 2.4 f:SetAttribute("L_Bright", 2.4)
return "bathroom r6"
