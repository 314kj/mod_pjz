ID, O = "Kitchen", Vector3.new(0, 0, 6000)
__LOAD__
f = workspace.KitchenTest
__PATCH__
__PRESET__
game.Lighting.LightingStyle = Enum.LightingStyle.Realistic
-- R1: warm low key from the window, cool ambient, warmer tiles, toaster smaller/left, fridge out of frame, front row smaller
recolorParts("Wheat", C(222, 198, 164))
local t = M("cute rounded retro chrome toaster") scale(t, 0.7) move(t, Vector3.new(-22, 0, -8))
move(M("cute rounded retro refrigerator"), Vector3.new(44, 0, 0))
for _, n in ipairs({ "open cardboard egg carton", "butter dish", "shiny red apple", "pair of cute round salt", "chunky cute coffee mug", "a neat stack of five" }) do scale(M(n), 0.75) end
L("SpotLight", Vector3.new(96, 76, -118), 60, 6, C(255, 176, 96), true, { Face = Enum.NormalId.Front, Angle = 70 }, Vector3.new(-10, 0, 10))
L("PointLight", Vector3.new(96, 70, -110), 50, 2, C(255, 190, 120), false)
L("PointLight", Vector3.new(0, 50, 0), 60, 0.9, C(255, 214, 160), false)
L("PointLight", Vector3.new(-120, 20, -30), 24, 1.2, C(140, 255, 140), false)
preset({ L_Clock = 15.5, L_Bright = 1.2, L_Exposure = 0, L_Ambient = C(110, 116, 132), L_Outdoor = C(120, 126, 142),
	A_Density = 0.05, A_Haze = 0.2, A_Color = C(200, 180, 150), A_Decay = C(120, 100, 80),
	B_Int = 0.8, B_Thr = 0.9, R_Int = 0,
	C_Tint = C(255, 236, 212), C_Sat = 0, C_Contrast = 0.15, C_Bright = 0 })
-- R2: honey counter without moire, clear the foreground clutter to the far front corners, brighter exposure
for _, p in ipairs(f:GetChildren()) do if p:IsA("BasePart") and (p.BrickColor == BrickColor.new("Dark orange") or p.BrickColor == BrickColor.new("Dark Curry")) then p.Color = C(196, 128, 70) p.Material = Enum.Material.SmoothPlastic end end
for _, n in ipairs({ "chunky cute coffee mug", "a neat stack of five", "open cardboard egg carton", "butter dish", "shiny red apple", "pair of cute round salt", "yellow kitchen sponge", "big wooden cooking spoon" }) do move(M(n), Vector3.new(0, 0, 40)) end
game.Lighting.ExposureCompensation = 0.3 f:SetAttribute("L_Exposure", 0.3)
-- R3: dim the flat sun, let the window key + warm overhead pool carry the scene; darker red wood counter; back props 1.25x and tight to the tile edge
game.Lighting.Brightness = 0.35 f:SetAttribute("L_Bright", 0.35)
game.Lighting.Ambient = C(82, 88, 108) f:SetAttribute("L_Ambient", C(82, 88, 108))
game.Lighting.OutdoorAmbient = C(92, 98, 120) f:SetAttribute("L_Outdoor", C(92, 98, 120))
L("PointLight", Vector3.new(-40, 46, 20), 60, 1.2, C(255, 206, 150), true)
L("PointLight", Vector3.new(50, 46, 20), 60, 1.2, C(255, 206, 150), false)
for _, p in ipairs(f:GetChildren()) do if p:IsA("BasePart") and p.Material == Enum.Material.SmoothPlastic and p.Color == C(196, 128, 70) then p.Color = C(160, 92, 46) p.Material = Enum.Material.Wood end end
for _, n in ipairs({ "cartoon cereal box, orange", "cartoon cereal box, purple", "cream ceramic utensil crock" }) do local m = M(n) scale(m, 1.25) move(m, Vector3.new(0, 0, 18)) end
each("a glass pantry storage jar", function(m) scale(m, 1.2) move(m, Vector3.new(0, 0, 18)) end)
move(M("cute rounded retro chrome toaster"), Vector3.new(18, 0, 10))
move(M("bright white glossy ceramic kitche"), Vector3.new(-14, 0, 0))
return "kitchen r3"
