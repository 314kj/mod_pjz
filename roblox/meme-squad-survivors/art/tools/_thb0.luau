local L = game.Lighting
if not game.ServerStorage:FindFirstChild("_LightBackup") then
	local b = Instance.new("Configuration") b.Name = "_LightBackup" b.Parent = game.ServerStorage
	for _, k in ipairs({ "ClockTime", "Brightness", "ExposureCompensation", "Ambient", "OutdoorAmbient" }) do b:SetAttribute(k, L[k]) end
	local atm = L:FindFirstChildOfClass("Atmosphere") if atm then for _, k in ipairs({ "Density", "Haze", "Color", "Decay" }) do b:SetAttribute("A_" .. k, atm[k]) end end
	local bl = L:FindFirstChild("SparkBloom") or L:FindFirstChildOfClass("BloomEffect") if bl then b:SetAttribute("B_Int", bl.Intensity) b:SetAttribute("B_Thr", bl.Threshold) end
	b:SetAttribute("HadCC", L:FindFirstChild("PreviewCC") ~= nil)
end
local old = workspace:FindFirstChild("ThumbB") if old then old:Destroy() end
local src = game.ServerStorage.ArenaScenes.Bedroom
local m = Instance.new("Model") m.Name = "ThumbB" m.Parent = workspace
for _, c in ipairs(src:GetChildren()) do c:Clone().Parent = m end
m.WorldPivot = CFrame.new() m:PivotTo(CFrame.new(0, 6, 30000))
local t = src:GetAttributes()
L.ClockTime, L.Brightness, L.ExposureCompensation = t.L_Clock, t.L_Bright, t.L_Exposure or 0
L.Ambient, L.OutdoorAmbient = t.L_Ambient, t.L_Outdoor
local atm = L:FindFirstChildOfClass("Atmosphere") if atm then atm.Density, atm.Haze, atm.Color, atm.Decay = t.A_Density, t.A_Haze, t.A_Color, t.A_Decay end
local bl = L:FindFirstChild("SparkBloom") or L:FindFirstChildOfClass("BloomEffect") if bl then bl.Intensity, bl.Threshold = t.B_Int, t.B_Thr end
local cc = L:FindFirstChild("PreviewCC") or Instance.new("ColorCorrectionEffect") cc.Name = "PreviewCC" cc.TintColor, cc.Saturation, cc.Contrast, cc.Brightness = t.C_Tint, t.C_Sat, t.C_Contrast, t.C_Bright cc.Parent = L
L.LightingStyle = Enum.LightingStyle.Realistic
local out = {}
for _, d in ipairs(m:GetDescendants()) do
	if d:IsA("BasePart") and d.Size.X > 60 and d.Size.Z > 60 and d.Size.Y < 3 then table.insert(out, d.Name .. " " .. tostring(d.Position - Vector3.new(0,0,30000)) .. " " .. tostring(d.Size) .. " " .. tostring(d.Color)) end
end
local cf, sz = m:GetBoundingBox()
return "bbox " .. tostring(cf.Position) .. " " .. tostring(sz) .. "\n" .. table.concat(out, "\n")
