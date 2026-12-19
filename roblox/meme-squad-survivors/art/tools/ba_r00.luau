ID, O = "Bathroom", Vector3.new(0, 0, 7200)
__LOAD__
local f = workspace.BathroomTest
local C = Color3.fromRGB
__PRESET__
game.Lighting.LightingStyle = Enum.LightingStyle.Realistic
preset({ L_Clock = 15.5, L_Bright = 2, L_Exposure = 0.2, L_Ambient = C(140, 120, 100), L_Outdoor = C(150, 130, 110),
	A_Density = 0.05, A_Haze = 0.2, A_Color = C(200, 180, 150), A_Decay = C(120, 100, 80),
	B_Int = 0.7, B_Thr = 0.95, R_Int = 0,
	C_Tint = C(255, 240, 222), C_Sat = -0.05, C_Contrast = 0.1, C_Bright = 0 })
return "bathroom r0"
