-- Hamster City: the big underground town around the lobby stage.
-- Parkour tower, free bubble-tea stand, hamster-wheel factory, river + bridge, skyscrapers,
-- a cave ceiling with lamps, and 6 hidden golden seeds (easter eggs).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Build = require(ReplicatedStorage.Shared.Build)
local HamsterBuilder = require(script.Parent.HamsterBuilder)
local Enemies = require(ReplicatedStorage.Shared.Enemies)

local LobbyCity = {}
LobbyCity.RADIUS = 215 -- wind wall radius (the stage itself is radius ~65)
LobbyCity.DataService = nil -- set by Main
LobbyCity.onReward = nil -- function(player, text)

local NEON = Enum.Material.Neon
local PINK, CYAN, GOLD, PURPLE = Color3.fromRGB(255, 80, 200), Color3.fromRGB(80, 220, 255), Color3.fromRGB(255, 210, 80), Color3.fromRGB(120, 70, 190)

local function P(parent, props)
	props.Parent = parent
	props.Anchored = true
	if props.CanCollide == nil then props.CanCollide = true end
	return Build.part(props)
end

local function sign(parent, pos, text, color)
	local holder = P(parent, { Size = Vector3.new(1, 1, 1), Position = pos, Transparency = 1, CanCollide = false })
	Build.billboard(holder, text, color or GOLD, 0, UDim2.fromOffset(260, 46))
	return holder
end

local function prompt(part, action, object, hold)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = action
	pp.ObjectText = object or ""
	pp.HoldDuration = hold or 0
	pp.MaxActivationDistance = 12
	pp.RequiresLineOfSight = false
	pp.Parent = part
	return pp
end

---------------------------------------------------------------- golden seeds (easter eggs)
local SEED_REWARD = 5000
local seeds = {}
local seedParts = {}
local function goldenSeed(parent, id, pos)
	local s = P(parent, { Name = "GoldenSeed_" .. id, Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 2.2, 1.6), Position = pos, Color = GOLD, Material = NEON, CanCollide = false, CanTouch = true })
	Build.light(s, GOLD, 10, 2)
	Build.sparkles(s, GOLD)
	table.insert(seeds, id)
	seedParts[id] = s
end

-- pick up golden seeds by walking near them (more reliable than Touched for anchored, non-colliding parts)
local function collectSeed(player, id)
	local d = LobbyCity.DataService and LobbyCity.DataService.get(player)
	if not d then return end
	d.goldenSeeds = d.goldenSeeds or {}
	if d.goldenSeeds[id] then return end
	d.goldenSeeds[id] = os.time()
	local n = 0
	for _ in pairs(d.goldenSeeds) do n += 1 end
	if n >= #seeds then
		d.coins += SEED_REWARD
		if LobbyCity.onReward then LobbyCity.onReward(player, "🌻 เจอเมล็ดทองครบ " .. #seeds .. " เม็ด! รับ " .. SEED_REWARD .. " เหรียญ") end
	elseif LobbyCity.onReward then
		LobbyCity.onReward(player, "🌻 เจอเมล็ดทองลับ " .. n .. "/" .. #seeds .. " (ครบได้รางวัลใหญ่!)")
	end
end
task.spawn(function()
	while true do
		task.wait(0.4)
		for _, player in ipairs(Players:GetPlayers()) do
			local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if hrp then
				for id, part in pairs(seedParts) do
					if part.Parent and (hrp.Position - part.Position).Magnitude < 5 then collectSeed(player, id) end
				end
			end
		end
	end
end)

---------------------------------------------------------------- bubble tea (free, drink for a speed boost)
local function makeTea()
	local tool = Instance.new("Tool")
	tool.Name = "ชานมไข่มุก"
	tool.ToolTip = "คลิกเพื่อดื่ม: วิ่งเร็วขึ้น 10 วินาที"
	tool.CanBeDropped = false
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Shape = Enum.PartType.Cylinder
	handle.Size = Vector3.new(1.4, 0.9, 0.9)
	handle.Color = Color3.fromRGB(220, 180, 140)
	handle.Material = Enum.Material.Glass
	handle.Transparency = 0.2
	handle.CanCollide = false
	handle.Parent = tool
	tool.GripForward = Vector3.new(0, 0, -1)
	tool.GripUp = Vector3.new(1, 0, 0)
	local straw = Instance.new("Part")
	straw.Size = Vector3.new(0.15, 0.15, 1.2)
	straw.Color = PINK
	straw.Material = NEON
	straw.CanCollide = false
	straw.CFrame = handle.CFrame * CFrame.new(0.9, 0, 0) * CFrame.Angles(0, math.rad(90), 0)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = handle, straw
	w.Parent = straw
	straw.Parent = tool
	tool.Activated:Connect(function()
		local char = tool.Parent
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum then return end
		tool:Destroy()
		local base = hum.WalkSpeed
		hum.WalkSpeed = base + 14
		task.delay(10, function()
			if hum.Parent and hum.WalkSpeed > base then hum.WalkSpeed = base end
		end)
	end)
	return tool
end


---------------------------------------------------------------- terrain: cave, floor, river (real water)
function LobbyCity.terrain()
	local T = workspace.Terrain
	local R = LobbyCity.RADIUS
	T:Clear()
	T:SetMaterialColor(Enum.Material.Slate, Color3.fromRGB(70, 58, 98))
	T:SetMaterialColor(Enum.Material.Basalt, Color3.fromRGB(48, 38, 70))
	T:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(66, 52, 92))
	T:SetMaterialColor(Enum.Material.Pavement, Color3.fromRGB(78, 64, 108))
	T:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(70, 90, 70))
	T:SetMaterialColor(Enum.Material.CrackedLava, Color3.fromRGB(255, 80, 190))
	T.WaterColor = Color3.fromRGB(40, 190, 230)
	T.WaterTransparency = 0.55
	T.WaterReflectance = 0.7
	T.WaterWaveSize = 0.08
	T.WaterWaveSpeed = 6
	-- street floor (top just under y = 0, the stage sits on top)
	T:FillCylinder(CFrame.new(0, -3.3, 0), 6, R + 24, Enum.Material.Pavement)
	-- river trench + water across the south of town
	local rz = 120
	T:FillBlock(CFrame.new(0, -3, rz), Vector3.new(R * 2 + 60, 8, 20), Enum.Material.Air)
	T:FillBlock(CFrame.new(0, -6, rz), Vector3.new(R * 2 + 60, 4, 20), Enum.Material.Basalt)
	T:FillBlock(CFrame.new(0, -2.6, rz), Vector3.new(R * 2 + 60, 3.6, 16), Enum.Material.Water)
	-- mossy banks
	for x = -R, R, 18 do
		T:FillBall(Vector3.new(x, -1.5, rz - 11), 4, Enum.Material.Ground)
		T:FillBall(Vector3.new(x + 9, -1.5, rz + 11), 4, Enum.Material.Ground)
	end
	-- cave wall ring with lumpy rock
	local rng = Random.new(11)
	for i = 1, 90 do
		local a = i / 90 * math.pi * 2
		local r = R + 26 + rng:NextNumber(-4, 6)
		T:FillBlock(CFrame.new(math.cos(a) * r, 64, math.sin(a) * r) * CFrame.Angles(0, -a, 0), Vector3.new(34, 140, 30), Enum.Material.Basalt)
		T:FillBall(Vector3.new(math.cos(a) * (R + 12), rng:NextNumber(6, 90), math.sin(a) * (R + 12)), rng:NextNumber(8, 16), Enum.Material.Rock)
	end
	-- ceiling dome + stalactites
	T:FillCylinder(CFrame.new(0, 136, 0), 22, R + 70, Enum.Material.Rock)
	for i = 1, 70 do
		local a = rng:NextNumber() * math.pi * 2
		local r = rng:NextNumber(20, R + 10)
		local x, z = math.cos(a) * r, math.sin(a) * r
		local len = rng:NextNumber(8, 26)
		for k = 0, 3 do
			T:FillBall(Vector3.new(x, 124 - k * len / 4, z), math.max(1.5, 6 - k * 1.4), Enum.Material.Rock)
		end
	end
	-- glowing lava cracks in a few spots of the cave wall (punk pink glow)
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2 + 0.2
		T:FillBlock(CFrame.new(math.cos(a) * (R + 10), 30 + (i % 3) * 18, math.sin(a) * (R + 10)) * CFrame.Angles(0, -a, math.rad(70)), Vector3.new(3, 26, 4), Enum.Material.CrackedLava)
	end
end

---------------------------------------------------------------- punk details
local SIGN_FONT = Enum.Font.FredokaOne
local function neonSign(parent, cf, size, text, color, sub)
	local board = P(parent, { Size = Vector3.new(size.X, size.Y, 0.4), CFrame = cf, Color = Color3.fromRGB(20, 12, 30), Material = Enum.Material.SmoothPlastic, CanCollide = false })
	-- glowing frame
	for _, e in ipairs({ { Vector3.new(size.X + 0.4, 0.25, 0.25), CFrame.new(0, size.Y / 2, -0.25) }, { Vector3.new(size.X + 0.4, 0.25, 0.25), CFrame.new(0, -size.Y / 2, -0.25) }, { Vector3.new(0.25, size.Y, 0.25), CFrame.new(size.X / 2, 0, -0.25) }, { Vector3.new(0.25, size.Y, 0.25), CFrame.new(-size.X / 2, 0, -0.25) } }) do
		P(parent, { Size = e[1], CFrame = cf * e[2], Color = color, Material = NEON, CanCollide = false })
	end
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.LightInfluence = 0
	sg.Brightness = 2.5
	sg.PixelsPerStud = 40
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.Parent = board
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, sub and 0.68 or 1)
	l.Font = SIGN_FONT
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = color
	l.TextStrokeColor3 = Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0.6
	l.Parent = sg
	if sub then
		local s2 = l:Clone()
		s2.Position = UDim2.fromScale(0, 0.66)
		s2.Size = UDim2.fromScale(1, 0.32)
		s2.Text = sub
		s2.TextColor3 = Color3.new(1, 1, 1)
		s2.Parent = sg
	end
	Build.light(board, color, 14, 1.2)
	return board
end

local function graffiti(parent, cf, size, text, colors)
	local wall = P(parent, { Size = Vector3.new(size.X, size.Y, 0.3), CFrame = cf, Color = Color3.fromRGB(90, 85, 100), Material = Enum.Material.Concrete })
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.PixelsPerStud = 30
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.Parent = wall
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Rotation = -6
	l.Font = Enum.Font.Bangers
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = colors[1]
	l.TextStrokeColor3 = colors[2]
	l.TextStrokeTransparency = 0
	l.Parent = sg
	return wall
end

local function cable(parent, a, b, color, sag)
	-- a sagging cable made of 6 segments, with a lantern in the middle
	local prev = a
	for k = 1, 6 do
		local t = k / 6
		local p = a:Lerp(b, t) - Vector3.new(0, math.sin(t * math.pi) * (sag or 4), 0)
		local d = (p - prev).Magnitude
		P(parent, { Size = Vector3.new(0.18, 0.18, d), CFrame = CFrame.lookAt(prev, p) * CFrame.new(0, 0, -d / 2), Color = Color3.fromRGB(25, 20, 30), CanCollide = false })
		if k == 3 then
			local lan = P(parent, { Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.6, 1.4), Position = p - Vector3.new(0, 1, 0), Color = color, Material = NEON, CanCollide = false })
			Build.light(lan, color, 12, 0.8)
		end
		prev = p
	end
end

local function steamVent(parent, pos)
	local g = P(parent, { Size = Vector3.new(3, 0.2, 3), Position = pos + Vector3.new(0, 0.05, 0), Color = Color3.fromRGB(40, 40, 50), Material = Enum.Material.DiamondPlate, CanCollide = false })
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
	pe.Color = ColorSequence.new(Color3.fromRGB(230, 220, 255))
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 5) })
	pe.Lifetime = NumberRange.new(2, 3.5)
	pe.Rate = 6
	pe.Speed = NumberRange.new(3, 6)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Parent = g
end

local function puddle(parent, pos, w, l)
	P(parent, { Size = Vector3.new(w, 0.06, l), Position = pos + Vector3.new(0, 0.04, 0), Color = Color3.fromRGB(60, 40, 110), Material = Enum.Material.Glass, Reflectance = 0.6, Transparency = 0.2, CanCollide = false })
end

-- place clones of generated city props (ReplicatedStorage.CityProps.City_NN) when they exist
local function prop(parent, key, pos, height, yaw)
	local lib = ReplicatedStorage:FindFirstChild("CityProps")
	local src = lib and lib:FindFirstChild(key)
	if not src then return nil end
	local c = src:Clone()
	local ext = c:GetExtentsSize()
	if ext.Y > 0 then c:ScaleTo(c:GetScale() * height / ext.Y) end
	local cf, size = c:GetBoundingBox()
	local target = CFrame.new(pos) * CFrame.Angles(0, math.rad(yaw or 0), 0) * CFrame.new(0, size.Y / 2, 0) * cf.Rotation
	c:PivotTo(target * cf:Inverse() * c:GetPivot())
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored = true d.CanCollide = height > 3 end
		if d:IsA("Script") or d:IsA("LocalScript") then d:Destroy() end
	end
	c.Parent = parent
	return c
end

-- simple wandering hamster citizens (anchored, moved along loops)
local function citizens(parent, paths)
	local walkers = {}
	local looks = { Enemies.Types.Chonk, Enemies.Types.Nugget, Enemies.Types.Nurse, Enemies.Types.Disco, Enemies.Types.Twins, Enemies.Types.Frost }
	for i, path in ipairs(paths) do
		local def = looks[(i - 1) % #looks + 1]
		local m, root = HamsterBuilder.build({ name = "Citizen", fur = def.fur, belly = def.belly, outfit = def.outfit }, 0.55, parent, false)
		for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.Anchored = true d.CanCollide = false end end
		local bb = root:FindFirstChildWhichIsA("BillboardGui", true)
		if bb then bb.Enabled = false end
		table.insert(walkers, { m = m, path = path, t = math.random() * #path, speed = 0.08 + math.random() * 0.05 })
	end
	RunService.Heartbeat:Connect(function(dt)
		for _, w in ipairs(walkers) do
			w.t = (w.t + dt * w.speed) % #w.path
			local i = math.floor(w.t) + 1
			local a, b = w.path[i], w.path[i % #w.path + 1]
			local f = w.t - math.floor(w.t)
			local pos = a:Lerp(b, f)
			w.m:PivotTo(CFrame.lookAt(pos, Vector3.new(b.X, pos.Y, b.Z)) * CFrame.new(0, math.abs(math.sin(w.t * 40)) * 0.3, 0))
		end
	end)
end

function LobbyCity.punk(city)
	local R = LobbyCity.RADIUS
	local punk = Instance.new("Folder")
	punk.Name = "Punk"
	punk.Parent = city
	local rng = Random.new(42)

	-- neon street: a market row from the stage down to the bridge
	for i = 0, 5 do
		for _, side in ipairs({ -1, 1 }) do
			local z = 74 + i * 7
			local x = side * 12
			local col = ({ PINK, CYAN, GOLD, Color3.fromRGB(140, 255, 120) })[(i + (side > 0 and 1 or 0)) % 4 + 1]
			P(punk, { Size = Vector3.new(6, 3, 4), Position = Vector3.new(x, 1.5, z), Color = Color3.fromRGB(120, 90, 70), Material = Enum.Material.Wood })
			for k = 0, 3 do
				P(punk, { Size = Vector3.new(1.6, 0.3, 5), CFrame = CFrame.new(x - 2.4 + k * 1.6, 5.6, z) * CFrame.Angles(0, 0, math.rad(side * -14)), Color = k % 2 == 0 and col or Color3.new(1, 1, 1), CanCollide = false })
			end
			for _, dz in ipairs({ -1.8, 1.8 }) do
				P(punk, { Size = Vector3.new(0.3, 5.6, 0.3), Position = Vector3.new(x - side * 2.8, 2.8, z + dz), Color = Color3.fromRGB(60, 45, 40), CanCollide = false })
			end
			local goods = P(punk, { Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), Position = Vector3.new(x, 3.5, z), Color = col, Material = NEON, CanCollide = false })
			Build.light(goods, col, 8, 0.6)
		end
	end
	cable(punk, Vector3.new(-14, 9, 72), Vector3.new(14, 9, 72), PINK, 2)
	cable(punk, Vector3.new(-14, 9, 86), Vector3.new(14, 9, 86), CYAN, 2)
	cable(punk, Vector3.new(-14, 9, 100), Vector3.new(14, 9, 100), GOLD, 2)
	neonSign(punk, CFrame.new(0, 13, 70) * CFrame.Angles(0, math.rad(180), 0), Vector2.new(22, 4.5), "SEED STREET", PINK, "ถนนเมล็ดทอง · ตลาดใต้ดิน")

	-- shop signs on the landmarks
	neonSign(punk, CFrame.new(-130, 13.5, 6.4), Vector2.new(14, 3.5), "BUBBLE TEA", CYAN, "ชานมฟรี!")
	neonSign(punk, CFrame.new(0, 30, -130.6), Vector2.new(30, 6), "HAMSTER WHEEL CO.", GOLD, "โรงงานพลังล้อหนู · ตั้งแต่ปี 1999")
	neonSign(punk, CFrame.new(140, 8, -20) * CFrame.Angles(0, math.rad(180), 0), Vector2.new(16, 4), "PARKOUR", Color3.fromRGB(140, 255, 120), "ขึ้นยอดรับรางวัล")

	-- graffiti walls around town
	local tags = { { "HAMS RULE", { PINK, Color3.new(0, 0, 0) } }, { "NO CATS!!", { CYAN, PINK } }, { "SQUEAK", { GOLD, PURPLE } }, { "ชีส > ทุกอย่าง", { Color3.fromRGB(140, 255, 120), Color3.new(0, 0, 0) } }, { "SPARK SQUAD", { PINK, CYAN } }, { "WHEEL = LIFE", { GOLD, Color3.new(0, 0, 0) } } }
	for i, t in ipairs(tags) do
		local a = i / #tags * math.pi * 2 + 0.6
		local r = 175
		local pos = Vector3.new(math.cos(a) * r, 4, math.sin(a) * r)
		if math.abs(pos.Z - 120) > 16 then
			graffiti(punk, CFrame.lookAt(pos, Vector3.new(0, 4, 0)), Vector2.new(16, 8), t[1], t[2])
		end
	end

	-- overhead cables + lanterns criss-crossing the main square
	for i = 1, 10 do
		local a1 = rng:NextNumber() * math.pi * 2
		local a2 = a1 + math.pi + rng:NextNumber(-0.6, 0.6)
		cable(punk, Vector3.new(math.cos(a1) * 70, 38 + rng:NextNumber(0, 16), math.sin(a1) * 70), Vector3.new(math.cos(a2) * 70, 38 + rng:NextNumber(0, 16), math.sin(a2) * 70), ({ PINK, CYAN, GOLD })[i % 3 + 1], 8)
	end

	-- steam vents and wet puddles reflecting the neon
	for i = 1, 14 do
		local a = rng:NextNumber() * math.pi * 2
		local r = rng:NextNumber(75, R - 15)
		local pos = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		if math.abs(pos.Z - 120) > 14 then
			if i % 2 == 0 then steamVent(punk, pos) else puddle(punk, pos, rng:NextNumber(4, 9), rng:NextNumber(3, 7)) end
		end
	end

	-- big pipes running along the cave wall with steam bursts
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2 + 0.35
		local base = Vector3.new(math.cos(a) * (R - 6), 0, math.sin(a) * (R - 6))
		local h = 46 + (i % 3) * 14
		P(punk, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 3.2, 3.2), CFrame = CFrame.new(base + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(130, 90, 70), Material = Enum.Material.CorrodedMetal })
		for y = 8, h - 6, 12 do
			P(punk, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 4, 4), CFrame = CFrame.new(base + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(90, 70, 60), Material = Enum.Material.Metal })
		end
		steamVent(punk, base + Vector3.new(0, h, 0))
	end

	-- skyscraper detail: rooftop antennas with blinking red lights + AC units
	for _, b in ipairs(city:GetChildren()) do
		if b:IsA("BasePart") and b.Material == Enum.Material.Concrete and b.Size.Y > 18 then
			local top = b.Position + Vector3.new(0, b.Size.Y / 2, 0)
			P(punk, { Size = Vector3.new(0.4, 8, 0.4), Position = top + Vector3.new(b.Size.X * 0.3, 4, 0), Color = Color3.fromRGB(150, 150, 160), Material = Enum.Material.Metal, CanCollide = false })
			local blink = P(punk, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 0.8, 0.8), Position = top + Vector3.new(b.Size.X * 0.3, 8.4, 0), Color = Color3.fromRGB(255, 40, 60), Material = NEON, CanCollide = false })
			Build.light(blink, Color3.fromRGB(255, 40, 60), 10, 1)
			P(punk, { Size = Vector3.new(2.4, 1.6, 2.4), Position = top + Vector3.new(-b.Size.X * 0.25, 0.8, b.Size.Z * 0.2), Color = Color3.fromRGB(170, 170, 180), Material = Enum.Material.Metal })
		end
	end

	-- generated 3D props (when available): placed by zone
	local placements = {
		{ "City_01", Vector3.new(-30, 0, 96), 9, 90 }, { "City_01", Vector3.new(30, 0, 60), 9, -90 },
		{ "City_02", Vector3.new(-60, 0, 150), 10, 0 }, { "City_02", Vector3.new(70, 0, -90), 10, 45 },
		{ "City_03", Vector3.new(-40, 0, -165), 14, 0 }, { "City_03", Vector3.new(45, 0, -170), 14, 30 },
		{ "City_04", Vector3.new(90, 0, -120), 16, 20 }, { "City_04", Vector3.new(-100, 0, -110), 16, -30 },
		{ "City_05", Vector3.new(-20, 0, 70), 12, 0 }, { "City_05", Vector3.new(20, 0, 110), 12, 180 }, { "City_05", Vector3.new(-90, 0, 40), 12, 90 }, { "City_05", Vector3.new(100, 0, 40), 12, -90 },
		{ "City_06", Vector3.new(-118, 0, 8), 7, 90 }, { "City_06", Vector3.new(40, 0, 75), 7, -90 },
		{ "City_07", Vector3.new(0, 0, 95), 10, 180 },
		{ "City_08", Vector3.new(-80, 0, -60), 18, 60 }, { "City_08", Vector3.new(85, 0, 90), 18, -120 },
		{ "City_09", Vector3.new(120, 0, -40), 12, 0 },
		{ "City_10", Vector3.new(30, 0, -122), 6, 0 }, { "City_10", Vector3.new(-60, 0, 30), 6, 40 }, { "City_10", Vector3.new(60, 0, 140), 6, 0 },
		{ "City_11", Vector3.new(-45, 0, -140), 16, 0 },
		{ "City_12", Vector3.new(-150, 0, 80), 6, 0 }, { "City_12", Vector3.new(150, 0, 90), 6, 0 }, { "City_12", Vector3.new(-170, 0, -60), 6, 0 }, { "City_12", Vector3.new(160, 0, -80), 6, 0 },
		{ "City_13", Vector3.new(-185, 0, 30), 18, 0 }, { "City_13", Vector3.new(185, 0, -20), 18, 90 }, { "City_13", Vector3.new(30, 0, -195), 18, 30 },
		{ "City_14", Vector3.new(14, 0, 64), 4, 70 }, { "City_14", Vector3.new(-70, 0, 70), 4, 10 },
		{ "City_15", Vector3.new(-26, 0, 112), 5, 0 }, { "City_15", Vector3.new(75, 0, 10), 5, 90 },
		{ "City_16", Vector3.new(60, 0, 50), 8, -45 }, { "City_16", Vector3.new(64, 0, 44), 8, -45 },
		{ "City_17", Vector3.new(-12, 0, 104), 10, 0 }, { "City_17", Vector3.new(12, 0, 78), 10, 0 },
		{ "City_18", Vector3.new(-8, 0, 140), 4, 0 }, { "City_18", Vector3.new(110, 0, -10), 4, 90 },
	}
	for _, pl in ipairs(placements) do prop(punk, pl[1], pl[2], pl[3], pl[4]) end

	-- hamster citizens strolling around town
	local paths = {}
	for i = 1, 10 do
		local r = 85 + (i % 4) * 22
		local pts = {}
		for k = 0, 7 do
			local a = k / 8 * math.pi * 2 + i
			table.insert(pts, Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))
		end
		if i % 2 == 0 then
			local rev = {}
			for k = #pts, 1, -1 do table.insert(rev, pts[k]) end
			pts = rev
		end
		table.insert(paths, pts)
	end
	table.insert(paths, { Vector3.new(-6, 0, 72), Vector3.new(-6, 0, 108), Vector3.new(6, 0, 108), Vector3.new(6, 0, 72) })
	citizens(punk, paths)
end

---------------------------------------------------------------- build
function LobbyCity.build(f)
	local city = Instance.new("Folder")
	city.Name = "HamsterCity"
	city.Parent = f
	local R = LobbyCity.RADIUS

	-- ground ring around the stage (slightly below it) with neon street rings
	LobbyCity.terrain()
	for _, r in ipairs({ 80, 150 }) do
		P(city, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, r * 2, r * 2), CFrame = CFrame.new(0, -0.08, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = CYAN, Material = NEON, Transparency = 0.7, CanCollide = false })
		P(city, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, r * 2 - 3, r * 2 - 3), CFrame = CFrame.new(0, -0.07, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(45, 30, 70), Material = Enum.Material.Slate, CanCollide = false })
	end

	-- hanging lamps under the (terrain) cave ceiling
	for i = 1, 40 do
		local a = i * 2.4
		local r = 40 + (i * 53) % (R - 40)
		if i % 3 == 0 then
			local y = 108 - (i % 5) * 6
			local lamp = P(city, { Shape = Enum.PartType.Ball, Size = Vector3.new(2.4, 2.4, 2.4), Position = Vector3.new(math.cos(a) * r, y, math.sin(a) * r), Color = ({ PINK, CYAN, GOLD })[i % 3 + 1], Material = NEON, CanCollide = false })
			P(city, { Size = Vector3.new(0.2, 126 - y, 0.2), Position = lamp.Position + Vector3.new(0, (126 - y) / 2, 0), Color = Color3.fromRGB(30, 25, 40), CanCollide = false })
			Build.light(lamp, lamp.Color, 40, 1.4)
		end
	end

	---------------------------------------------------------------- parkour tower (east)
	local pk = Vector3.new(140, 0, 0)
	sign(city, pk + Vector3.new(0, 10, -18), "🏃 ปาร์กัวหอคอย · ขึ้นไปถึงยอดรับรางวัล!", CYAN)
	local steps = 26
	for i = 1, steps do
		local a = i * 0.55
		local r = 16 + math.sin(i * 0.7) * 3
		local y = 2 + i * 2.6
		local col = Color3.fromHSV((i / steps) % 1, 0.6, 1)
		local plat = P(city, { Size = Vector3.new(6, 1, 6), CFrame = CFrame.new(pk + Vector3.new(math.cos(a) * r, y, math.sin(a) * r)) * CFrame.Angles(0, -a, 0), Color = col, Material = Enum.Material.SmoothPlastic })
		P(city, { Size = Vector3.new(6.2, 0.15, 6.2), CFrame = plat.CFrame * CFrame.new(0, 0.58, 0), Color = col, Material = NEON, Transparency = 0.4, CanCollide = false })
	end
	local topY = 2 + (steps + 1) * 2.6
	local top = P(city, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.5, 18, 18), CFrame = CFrame.new(pk + Vector3.new(0, topY, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = GOLD, Material = Enum.Material.Glass })
	P(city, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(topY, 6, 6), CFrame = CFrame.new(pk + Vector3.new(0, topY / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = PURPLE, Material = Enum.Material.Glass, Transparency = 0.3 })
	local chest = P(city, { Size = Vector3.new(4, 3, 3), Position = top.Position + Vector3.new(0, 2.3, 0), Color = Color3.fromRGB(170, 110, 60) })
	P(city, { Size = Vector3.new(4.2, 0.6, 3.2), Position = chest.Position + Vector3.new(0, 1.6, 0), Color = GOLD, Material = NEON, CanCollide = false })
	Build.light(chest, GOLD, 20, 2)
	local pp = prompt(chest, "รับรางวัลปาร์กัว", "หีบยอดหอคอย")
	pp.Triggered:Connect(function(player)
		local d = LobbyCity.DataService and LobbyCity.DataService.get(player)
		if not d then return end
		local today = os.date("!%Y-%m-%d")
		if d.parkourDay == today then
			if LobbyCity.onReward then LobbyCity.onReward(player, "วันนี้รับรางวัลปาร์กัวไปแล้ว พรุ่งนี้มาใหม่นะ!") end
			return
		end
		d.parkourDay = today
		d.coins += 500
		if LobbyCity.onReward then LobbyCity.onReward(player, "🏆 พิชิตหอคอย! รับ 500 เหรียญ (รับได้วันละครั้ง)") end
	end)
	goldenSeed(city, "tower", top.Position + Vector3.new(6, 3, 0))

	---------------------------------------------------------------- hamster wheel factory (north)
	local fc = Vector3.new(0, 0, -150)
	sign(city, fc + Vector3.new(0, 44, 18), "⚙ โรงงานพลังล้อหนู", GOLD)
	P(city, { Size = Vector3.new(60, 26, 34), Position = fc + Vector3.new(0, 13, -14), Color = Color3.fromRGB(110, 80, 150), Material = Enum.Material.Brick })
	for x = -24, 24, 8 do
		P(city, { Size = Vector3.new(4, 4, 0.4), Position = fc + Vector3.new(x, 18, 3.2), Color = GOLD, Material = NEON, Transparency = 0.2, CanCollide = false })
	end
	for _, x in ipairs({ -18, 18 }) do
		local ch = P(city, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(22, 6, 6), CFrame = CFrame.new(fc + Vector3.new(x, 37, -22)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(90, 70, 120), Material = Enum.Material.Brick })
		local smoke = Instance.new("Smoke")
		smoke.Color = Color3.fromRGB(230, 210, 255)
		smoke.Opacity = 0.15
		smoke.RiseVelocity = 6
		smoke.Size = 6
		smoke.Parent = ch
	end
	-- the giant wheel (spins) with a hamster running inside
	local wheel = Instance.new("Model")
	wheel.Name = "BigWheel"
	local hub = P(wheel, { Name = "Hub", Shape = Enum.PartType.Cylinder, Size = Vector3.new(10, 3, 3), CFrame = CFrame.new(fc + Vector3.new(0, 16, 14)), Color = GOLD, Material = Enum.Material.Metal, CanCollide = false })
	wheel.PrimaryPart = hub
	for i = 1, 24 do
		local a = i / 24 * math.pi * 2
		P(wheel, { Size = Vector3.new(10, 1, 4.6), CFrame = hub.CFrame * CFrame.Angles(a, 0, 0) * CFrame.new(0, 14, 0), Color = i % 2 == 0 and PINK or CYAN, Material = NEON, Transparency = 0.15, CanCollide = false })
		if i % 4 == 0 then P(wheel, { Size = Vector3.new(0.6, 28, 0.6), CFrame = hub.CFrame * CFrame.Angles(a, 0, 0), Color = Color3.fromRGB(200, 200, 220), Material = Enum.Material.Metal, CanCollide = false }) end
	end
	wheel.Parent = city
	local runner = Enemies.Types.Chonk
	local hm, hroot = HamsterBuilder.build({ name = "Wheel Worker", fur = runner.fur, belly = runner.belly, outfit = { "headband" } }, 1.1, city, false)
	hroot.CFrame = CFrame.new(fc + Vector3.new(0, 4.4, 14))
	for _, d in ipairs(hm:GetDescendants()) do if d:IsA("BasePart") then d.Anchored = true end end
	Build.billboard(hroot, "แฮมคนงาน (วิ่งตลอดกะ)", CYAN, 6, UDim2.fromOffset(170, 30))
	local base = hub.CFrame
	local hbase = hm:GetPivot()
	local t = 0
	RunService.Heartbeat:Connect(function(dt)
		t += dt
		wheel:PivotTo(base * CFrame.Angles(-t * 1.2, 0, 0))
		hm:PivotTo(hbase * CFrame.new(0, math.abs(math.sin(t * 9)) * 0.6, 0))
	end)
	-- conveyor with crates of seeds
	P(city, { Size = Vector3.new(4, 1.2, 40), Position = fc + Vector3.new(26, 0.6, 30), Color = Color3.fromRGB(60, 60, 70), Material = Enum.Material.DiamondPlate })
	for k = 0, 4 do
		P(city, { Size = Vector3.new(2.6, 2.6, 2.6), Position = fc + Vector3.new(26, 2.5, 14 + k * 8), Color = Color3.fromRGB(190, 140, 80), Material = Enum.Material.Wood })
	end
	goldenSeed(city, "factory", fc + Vector3.new(-28, 3, -34))

	---------------------------------------------------------------- river + bridge (south)
	local rz = 120
	P(city, { Size = Vector3.new(R * 2, 0.2, 16), Position = Vector3.new(0, -0.05, rz), Color = Color3.fromRGB(120, 220, 255), Material = NEON, Transparency = 0.85, CanCollide = false })
	for _, side in ipairs({ -1, 1 }) do
		P(city, { Size = Vector3.new(R * 2, 1.4, 1.2), Position = Vector3.new(0, 0.4, rz + side * 8.6), Color = Color3.fromRGB(110, 90, 140), Material = Enum.Material.Cobblestone })
	end
	-- arched bridge
	for i = -6, 6 do
		local y = 3.2 * math.cos(i / 6 * math.pi / 2)
		P(city, { Size = Vector3.new(10, 1, 3), CFrame = CFrame.new(0, y + 0.2, rz + i * 2.8) * CFrame.Angles(math.rad(-i * 4), 0, 0), Color = Color3.fromRGB(200, 150, 110), Material = Enum.Material.Wood })
		if i % 3 == 0 then
			for _, x in ipairs({ -5, 5 }) do
				local post = P(city, { Size = Vector3.new(0.6, 3, 0.6), Position = Vector3.new(x, y + 1.9, rz + i * 2.8), Color = GOLD, Material = Enum.Material.Metal })
				if i == 0 then Build.light(post, GOLD, 14, 1) end
			end
		end
	end
	sign(city, Vector3.new(0, 9, rz), "🌉 สะพานเมล็ดทอง", GOLD)
	goldenSeed(city, "bridge", Vector3.new(0, 1.2, rz + 1)) -- under the bridge arch
	-- waterfall at the river's west end, with a secret seed behind it
	local wf = Vector3.new(-R + 6, 0, rz)
	P(city, { Size = Vector3.new(2, 60, 16), Position = wf + Vector3.new(0, 30, 0), Color = Color3.fromRGB(150, 220, 255), Material = Enum.Material.Glass, Transparency = 0.45, CanCollide = false })
	goldenSeed(city, "waterfall", wf + Vector3.new(-3, 2, 0))

	---------------------------------------------------------------- skyscrapers (south, beyond the river)
	local rng = Random.new(7)
	local tallest
	for i = 1, 14 do
		local x = -150 + (i - 1) * 22 + rng:NextNumber(-3, 3)
		local z = 160 + rng:NextNumber(-6, 18)
		if (Vector3.new(x, 0, z)).Magnitude < R - 20 then
			local h = rng:NextNumber(20, 70)
			local w = rng:NextNumber(10, 15)
			local b = P(city, { Size = Vector3.new(w, h, w), Position = Vector3.new(x, h / 2, z), Color = Color3.fromRGB(60, 45, 95):Lerp(Color3.fromRGB(90, 60, 140), rng:NextNumber()), Material = Enum.Material.Concrete })
			for y = 6, h - 4, 7 do
				P(city, { Size = Vector3.new(w + 0.2, 1.2, w + 0.2), Position = Vector3.new(x, y, z), Color = ({ PINK, CYAN, GOLD })[(i + y) % 3 + 1], Material = NEON, Transparency = 0.5, CanCollide = false })
			end
			if not tallest or h > tallest.Size.Y then tallest = b end
		end
	end
	if tallest then goldenSeed(city, "rooftop", tallest.Position + Vector3.new(0, tallest.Size.Y / 2 + 2, 0)) end
	sign(city, Vector3.new(0, 30, 175), "🏙 ตัวเมืองแฮมใต้ดิน", PINK)

	---------------------------------------------------------------- bubble tea stand (west, free)
	local st = Vector3.new(-130, 0, -10)
	P(city, { Size = Vector3.new(18, 10, 12), Position = st + Vector3.new(0, 5, 0), Color = Color3.fromRGB(255, 200, 220), Material = Enum.Material.SmoothPlastic })
	for k = 0, 5 do
		P(city, { Size = Vector3.new(3.2, 0.6, 14), Position = st + Vector3.new(-8 + k * 3.2, 10.6, 0), Color = k % 2 == 0 and PINK or Color3.new(1, 1, 1) })
	end
	local counter = P(city, { Size = Vector3.new(16, 3.4, 3), Position = st + Vector3.new(0, 1.7, 7.5), Color = Color3.fromRGB(160, 110, 80), Material = Enum.Material.Wood })
	for k = -2, 2 do
		P(city, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 1, 1), CFrame = CFrame.new(counter.Position + Vector3.new(k * 2.6, 2.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(220, 180, 140), Material = Enum.Material.Glass, Transparency = 0.2, CanCollide = false })
	end
	sign(city, st + Vector3.new(0, 15, 6), "🧋 ชานมฟรี! หยิบแล้วดื่ม วิ่งไวขึ้น", PINK)
	local teaPrompt = prompt(counter, "หยิบชานมไข่มุก", "ร้านชานมฟรี")
	teaPrompt.Triggered:Connect(function(player)
		local bp = player:FindFirstChildOfClass("Backpack")
		local char = player.Character
		if not bp then return end
		if bp:FindFirstChild("ชานมไข่มุก") or (char and char:FindFirstChild("ชานมไข่มุก")) then return end
		makeTea().Parent = bp
	end)
	goldenSeed(city, "teashop", st + Vector3.new(0, 1.4, -4.5)) -- inside, behind the counter

	---------------------------------------------------------------- little houses dotted around
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2 + 0.3
		local r = 100 + (i % 3) * 12
		local pos = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		-- keep clear of the big landmarks
		if (pos - pk).Magnitude > 34 and (pos - fc).Magnitude > 50 and math.abs(pos.Z - rz) > 22 and (pos - st).Magnitude > 26 and pos.Z < 140 then
			local col = Color3.fromHSV(i / 10, 0.35, 1)
			P(city, { Size = Vector3.new(10, 7, 10), Position = pos + Vector3.new(0, 3.5, 0), Color = col })
			P(city, { Size = Vector3.new(11, 1.2, 11), Position = pos + Vector3.new(0, 7.6, 0), Color = col:Lerp(Color3.new(0, 0, 0), 0.25) })
			P(city, { Size = Vector3.new(2.4, 4, 0.3), Position = pos + Vector3.new(0, 2, 0) + (Vector3.new(0, 0, 0) - pos).Unit * 5.1, Color = Color3.fromRGB(150, 100, 60), CanCollide = false })
			P(city, { Size = Vector3.new(2, 2, 0.3), Position = pos + Vector3.new(0, 4.5, 0) + (Vector3.new(0, 0, 0) - pos).Unit * 5.1 + Vector3.new(3, 0, 0), Color = GOLD, Material = NEON, CanCollide = false })
		end
	end

	LobbyCity.punk(city)
	return city
end

return LobbyCity
