-- apply a lighting preset table to Lighting (for previews) and store it on the scene folder (for the game)
local function preset(t)
	local L = game.Lighting
	L.ClockTime, L.Brightness, L.ExposureCompensation = t.L_Clock, t.L_Bright, t.L_Exposure or 0
	L.Ambient, L.OutdoorAmbient = t.L_Ambient, t.L_Outdoor
	local atm = L:FindFirstChildOfClass("Atmosphere")
	if atm then atm.Density, atm.Haze, atm.Color, atm.Decay = t.A_Density, t.A_Haze, t.A_Color, t.A_Decay end
	local bloom = L:FindFirstChild("SparkBloom") or L:FindFirstChildOfClass("BloomEffect")
	if bloom then bloom.Intensity, bloom.Threshold = t.B_Int, t.B_Thr end
	local cc = L:FindFirstChild("PreviewCC") or Instance.new("ColorCorrectionEffect")
	cc.Name = "PreviewCC" cc.TintColor, cc.Saturation, cc.Contrast, cc.Brightness = t.C_Tint, t.C_Sat, t.C_Contrast, t.C_Bright cc.Parent = L
	for k, v in pairs(t) do f:SetAttribute(k, v) end
end
