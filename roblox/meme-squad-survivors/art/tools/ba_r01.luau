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
return "bathroom r1"
