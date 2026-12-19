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
return "mushroom r0"
