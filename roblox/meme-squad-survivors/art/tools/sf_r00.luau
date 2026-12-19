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
return "sunflower r0"
