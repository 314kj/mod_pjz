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
-- R3 (from r1): warmer yellow-olive grass, bales framing the front corners, scarecrow/cart against the fence, windmill bigger and closer back-right
for _, p in ipairs(f:GetChildren()) do if p:IsA("BasePart") and p.Color == C(140, 160, 70) then p.Color = C(138, 150, 60) end end
local i = 0 each("round golden haystack bale", function(m) i += 1
	local spots = { Vector3.new(-100, 0, 100), Vector3.new(100, 0, 104), Vector3.new(-96, 0, -96) }
	local p = m:GetPivot() m:PivotTo(CFrame.new(O.X + spots[i].X, p.Position.Y, O.Z + spots[i].Z) * (p - p.Position)) end)
local sc = M("friendly scarecrow") local p = sc:GetPivot() sc:PivotTo(CFrame.new(O.X + 40, p.Position.Y, O.Z + 92) * (p - p.Position))
local cart = M("small wooden farm cart") local cp = cart:GetPivot() cart:PivotTo(CFrame.new(O.X - 92, cp.Position.Y, O.Z + 20) * (cp - cp.Position))
local wm = M("small cute wooden windmill") scale(wm, 1.3) local wp = wm:GetPivot() wm:PivotTo(CFrame.new(O.X + 150, wp.Position.Y, O.Z - 130) * (wp - wp.Position))
-- R4: arena = smooth warm tan (Sand texture read grey), darker sun-gold olive grass so the arena is brightest, even warm fill over the whole square instead of one hot spot
for _, p in ipairs(f:GetChildren()) do if p:IsA("BasePart") then
	if p.Material == Enum.Material.Sand then p.Color = C(218, 172, 98) p.Material = Enum.Material.SmoothPlastic end
	if p.Color == C(138, 150, 60) then p.Color = C(122, 140, 46) end
end end
for _, c in ipairs(f:GetChildren()) do if c.Name == "PatchLight" then c:FindFirstChildOfClass("PointLight").Brightness = 0 end end
for _, gx in ipairs({ -40, 40 }) do for _, gz in ipairs({ -40, 40 }) do L("PointLight", Vector3.new(gx, 45, gz), 60, 0.7, C(255, 214, 150), false) end end
-- R5: haystacks back to ~1.1x and out to the frame edges, right-side sunflowers smaller, cooler blue fill, warmer arena
local i = 0 each("round golden haystack bale", function(m) i += 1 scale(m, 0.55)
	local spots = { Vector3.new(-120, 0, 70), Vector3.new(120, 0, 76), Vector3.new(-100, 0, -100) }
	local p = m:GetPivot() m:PivotTo(CFrame.new(O.X + spots[i].X, p.Position.Y, O.Z + spots[i].Z) * (p - p.Position)) end)
each("giant tall sunflower", function(m) if m:GetPivot().Position.X - O.X > 85 then scale(m, 0.75) end end)
for _, p in ipairs(f:GetChildren()) do if p:IsA("BasePart") and p.Color == C(218, 172, 98) then p.Color = C(226, 176, 96) end end
game.Lighting.Ambient = C(120, 136, 164) f:SetAttribute("L_Ambient", C(120, 136, 164))
game.Lighting.OutdoorAmbient = C(120, 136, 164) f:SetAttribute("L_Outdoor", C(120, 136, 164))
-- R6: saturated golden-tan arena, cooler olive shadow ambient, stronger sun for deeper shadows
for _, p in ipairs(f:GetChildren()) do if p:IsA("BasePart") and p.Color == C(226, 176, 96) then p.Color = C(212, 160, 88) end end
game.Lighting.Ambient = C(104, 124, 108) f:SetAttribute("L_Ambient", C(104, 124, 108))
game.Lighting.OutdoorAmbient = C(104, 124, 108) f:SetAttribute("L_Outdoor", C(104, 124, 108))
game.Lighting.Brightness = 3.2 f:SetAttribute("L_Bright", 3.2)
return "sunflower r6"
