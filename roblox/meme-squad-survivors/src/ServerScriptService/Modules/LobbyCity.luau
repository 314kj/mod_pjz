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
LobbyCity.RADIUS = 430 -- wind wall radius (the stage itself is radius ~65); doubled on 2026-12-18
LobbyCity.DataService = nil -- set by Main
LobbyCity.onReward = nil -- function(player, text)

local NEON = Enum.Material.Neon
local PINK, CYAN, GOLD, PURPLE = Color3.fromRGB(210, 90, 160), Color3.fromRGB(80, 180, 176), Color3.fromRGB(230, 170, 70), Color3.fromRGB(120, 70, 190) -- desaturated so signs do not sting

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
	T:SetMaterialColor(Enum.Material.Pavement, Color3.fromRGB(62, 56, 66))
	T:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(70, 90, 70))
	T:SetMaterialColor(Enum.Material.CrackedLava, Color3.fromRGB(170, 90, 140))
	T.WaterColor = Color3.fromRGB(40, 90, 86)
	T.WaterTransparency = 0.55
	T.WaterReflectance = 0.7
	T.WaterWaveSize = 0.08
	T.WaterWaveSpeed = 6
	-- street floor (top just under y = 0, the stage sits on top)
	T:FillCylinder(CFrame.new(0, -3.3, 0), 6, R + 24, Enum.Material.Pavement)
	-- river trench + water across the south of town
	local rz = 240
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
	for i = 1, 170 do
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
-- display fonts have no Thai glyphs: fall back to Gotham for any non-ASCII text
local function fontFor(text, latin)
	return string.find(text, "[\128-\255]") and Enum.Font.GothamBold or latin
end
local function neonSign(parent, cf, size, text, color, sub)
	local board = P(parent, { Size = Vector3.new(size.X, size.Y, 0.4), CFrame = cf, Color = Color3.fromRGB(20, 12, 30), Material = Enum.Material.SmoothPlastic, CanCollide = false })
	-- glowing frame
	for _, e in ipairs({ { Vector3.new(size.X + 0.4, 0.25, 0.25), CFrame.new(0, size.Y / 2, -0.25) }, { Vector3.new(size.X + 0.4, 0.25, 0.25), CFrame.new(0, -size.Y / 2, -0.25) }, { Vector3.new(0.25, size.Y, 0.25), CFrame.new(size.X / 2, 0, -0.25) }, { Vector3.new(0.25, size.Y, 0.25), CFrame.new(-size.X / 2, 0, -0.25) } }) do
		P(parent, { Size = e[1], CFrame = cf * e[2], Color = color, Material = NEON, CanCollide = false })
	end
	-- text on both faces (signs are seen from either side), Thai text needs a font with Thai glyphs
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.LightInfluence = 0
		sg.Brightness = 1.2
		sg.PixelsPerStud = 40
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.Parent = board
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, sub and 0.68 or 1)
		l.Font = fontFor(text, SIGN_FONT)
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
			s2.Font = fontFor(sub, SIGN_FONT)
			s2.TextColor3 = Color3.new(1, 1, 1)
			s2.Parent = sg
		end
	end
	Build.light(board, color, 12, 0.7)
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
	l.Font = fontFor(text, Enum.Font.Bangers)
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
	-- street lamps actually light the street (warm sodium glow)
	if key == "City_05" or key == "Hero_12" then
		local top = c:GetBoundingBox()
		local bulb = Instance.new("Part")
		bulb.Anchored, bulb.CanCollide, bulb.Transparency, bulb.Size = true, false, 1, Vector3.new(0.5, 0.5, 0.5)
		bulb.Position = pos + Vector3.new(0, height * 0.92, 0)
		bulb.Parent = c
		Build.light(bulb, Color3.fromRGB(255, 170, 95), 22, 0.7)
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

-- one building kit for the whole town: hamster-built "invention" tenements. Every building is a stack of
-- rooms added over time (brick base, then tin, wood or brick rooms that jut out, lean and change width),
-- topped by gables, roof shacks, water tanks or wind vanes, with gears, pipes, lean-tos and fire escapes.
-- Lighting is dim on purpose: most lit windows are a dull lamp glow, only a few are neon.
local BRICKS = { Color3.fromRGB(88, 62, 58), Color3.fromRGB(96, 70, 84), Color3.fromRGB(150, 120, 95), Color3.fromRGB(110, 64, 58) }
local METALS = { Color3.fromRGB(120, 72, 48), Color3.fromRGB(70, 66, 68), Color3.fromRGB(62, 98, 92), Color3.fromRGB(150, 120, 60), Color3.fromRGB(140, 84, 80) }
local WOODS = { Color3.fromRGB(92, 64, 44), Color3.fromRGB(104, 96, 88) }
local ROOFTIN = { Color3.fromRGB(62, 98, 92), Color3.fromRGB(70, 66, 68), Color3.fromRGB(96, 104, 96) }
local DARKWIN = Color3.fromRGB(38, 44, 52)
local IRON = Color3.fromRGB(36, 32, 40)
local CYL = Enum.PartType.Cylinder

local function wedge(parent, props)
	local p = Instance.new("WedgePart")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	p.Parent = parent
	return p
end

-- a cog fixed flat on a wall; cf faces out of the wall (-Z)
local function gear(parent, cf, r, color)
	P(parent, { Shape = CYL, Size = Vector3.new(0.6, r * 2, r * 2), CFrame = cf * CFrame.Angles(0, math.rad(90), 0), Color = color, Material = Enum.Material.Metal, CanCollide = false })
	for k = 1, 6 do
		P(parent, { Size = Vector3.new(r * 0.4, r * 0.45, 0.6), CFrame = cf * CFrame.Angles(0, 0, k / 6 * math.pi * 2) * CFrame.new(0, r + r * 0.15, 0), Color = color, Material = Enum.Material.Metal, CanCollide = false })
	end
	P(parent, { Shape = CYL, Size = Vector3.new(0.9, r * 0.5, r * 0.5), CFrame = cf * CFrame.new(0, 0, -0.3) * CFrame.Angles(0, math.rad(90), 0), Color = IRON, Material = Enum.Material.Metal, CanCollide = false })
end

-- a window: dark metal frame + pane. Lit panes are opaque neon dimmed by colour (no brick showing through);
-- dark panes are blue-grey glass; some are boarded up; ~28% are skipped so the grid breaks up.
local function window(parent, cf, rng, round)
	if not round and rng:NextNumber() < 0.28 then return end
	local r = rng:NextNumber()
	local lit = r < 0.3
	local color, m = DARKWIN, Enum.Material.Glass
	if lit then
		local c = rng:NextNumber()
		if r < 0.06 then color = Color3.fromRGB(235, 160, 80)
		elseif c < 0.15 then color = Color3.fromRGB(200, 180, 130)
		elseif c < 0.2 then color = Color3.fromRGB(90, 150, 150)
		else color = Color3.fromRGB(150, 88, 38) end
		m = NEON
	end
	if round then
		-- porthole: brass ring + thin pane
		P(parent, { Shape = CYL, Size = Vector3.new(0.35, 2.9, 2.9), CFrame = cf * CFrame.new(0, 0, 0.1) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(150, 110, 55), Material = Enum.Material.Metal, CanCollide = false })
		P(parent, { Shape = CYL, Size = Vector3.new(0.2, 2.2, 2.2), CFrame = cf * CFrame.new(0, 0, -0.05) * CFrame.Angles(0, math.rad(90), 0), Color = color, Material = m, Reflectance = lit and 0 or 0.15, CanCollide = false })
		return
	end
	local sc = rng:NextNumber(0.85, 1.15)
	local j = cf * CFrame.new(0, rng:NextNumber(-0.6, 0.6), 0)
	if not lit and rng:NextNumber() < 0.12 then
		P(parent, { Size = Vector3.new(2.8 * sc, 3.8 * sc, 0.3), CFrame = j * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-8, 8))), Color = Color3.fromRGB(104, 84, 62), Material = Enum.Material.WoodPlanks, CanCollide = false })
		return
	end
	P(parent, { Size = Vector3.new(3.2 * sc, 4.2 * sc, 0.25), CFrame = j * CFrame.new(0, 0, 0.08), Color = Color3.fromRGB(28, 22, 20), Material = Enum.Material.Metal, CanCollide = false })
	P(parent, { Size = Vector3.new(2.6 * sc, 3.6 * sc, 0.25), CFrame = j * CFrame.new(0, 0, -0.04), Color = color, Material = m, Reflectance = lit and 0 or 0.15, CanCollide = false })
end

local function tenement(parent, cf, floors, w, d, rng, shop)
	local fh = 9
	local brick = BRICKS[rng:NextInteger(1, #BRICKS)]
	local body, top, topW, topD
	local y, f = 0, 1
	local tiltSign = rng:NextNumber() < 0.5 and 1 or -1
	while f <= floors do
		local span = f == 1 and 1 or math.min(rng:NextInteger(1, 2), floors - f + 1)
		local sh = span * fh
		local mat, col = Enum.Material.Brick, brick
		local ox, oz, tilt, sw, sd = 0, 0, 0, w, d
		if f > 1 then
			local roll = rng:NextNumber()
			if roll < 0.28 then
				mat, col = Enum.Material.CorrodedMetal, METALS[rng:NextInteger(1, #METALS)]
			elseif roll < 0.46 then
				mat, col = Enum.Material.WoodPlanks, WOODS[rng:NextInteger(1, #WOODS)]
			end
			sw = math.clamp(w + rng:NextNumber(-4, 3), 8, w + 3)
			sd = math.clamp(d + rng:NextNumber(-3, 2), 8, d + 2)
			ox = rng:NextNumber(-1.5, 1.5)
			oz = rng:NextNumber() < 0.35 and -rng:NextNumber(1.5, 3) or rng:NextNumber(0, 1.5) -- built-on rooms jut over the street
			if rng:NextNumber() < 0.3 then tiltSign = -tiltSign tilt = math.rad(tiltSign * rng:NextNumber(0.8, 1.8)) end -- wobble, never lean
		end
		local base = cf * CFrame.new(ox, y, oz) * CFrame.Angles(0, 0, tilt)
		local seg = P(parent, { Size = Vector3.new(sw, sh, sd), CFrame = base * CFrame.new(0, sh / 2, 0), Color = col, Material = mat })
		body = body or seg
		local front = -sd / 2
		if oz < -1 then
			-- iron struts holding up the overhang
			for _, sx in ipairs({ -sw / 2 + 1, sw / 2 - 1 }) do
				P(parent, { Size = Vector3.new(0.5, 0.5, 4.2), CFrame = base * CFrame.new(sx, -1.4, front + 1.6) * CFrame.Angles(math.rad(40), 0, 0), Color = IRON, Material = Enum.Material.Metal, CanCollide = false })
			end
		end
		local isTop = f + span > floors
		if isTop then
			P(parent, { Size = Vector3.new(sw + 0.8, 0.35, sd + 0.8), CFrame = base * CFrame.new(0, sh, 0), Color = Color3.fromRGB(58, 52, 50), Material = Enum.Material.Slate, CanCollide = false })
		elseif rng:NextNumber() < 0.5 then
			P(parent, { Size = Vector3.new(sw + 0.4, 0.35, sd + 0.4), CFrame = base * CFrame.new(0, sh, 0), Color = Color3.fromRGB(62, 56, 58), Material = Enum.Material.Concrete, CanCollide = false })
		end
		local round = mat == Enum.Material.CorrodedMetal and rng:NextNumber() < 0.6
		local holes = 0
		for k2 = 0, span - 1 do
			if f + k2 > 1 or not shop then
				local n = math.max(1, math.floor(sw / 6.5))
				for k = 1, n do
					local useRound = round and holes < 2
					if useRound then holes += 1 end
					window(parent, base * CFrame.new(-sw / 2 + (k - 0.5) * (sw / n), k2 * fh + 4.7, front - 0.08), rng, useRound)
				end
			end
		end
		top, topW, topD = base * CFrame.new(0, sh, 0), sw, sd
		y += sh
		f += span
	end
	local h = y

	-- roof
	local roll = rng:NextNumber()
	local tin = ROOFTIN[rng:NextInteger(1, #ROOFTIN)]
	if roll < 0.32 then
		-- tin gable roof
		local rh = rng:NextNumber(3, 5)
		wedge(parent, { Size = Vector3.new(topW + 1, rh, topD / 2 + 0.5), CFrame = top * CFrame.new(0, rh / 2 + 0.25, -topD / 4), Color = tin, Material = Enum.Material.Metal })
		wedge(parent, { Size = Vector3.new(topW + 1, rh, topD / 2 + 0.5), CFrame = top * CFrame.new(0, rh / 2 + 0.25, topD / 4) * CFrame.Angles(0, math.pi, 0), Color = tin, Material = Enum.Material.Metal })
	elseif roll < 0.58 then
		-- a shack somebody built on the roof, with a lean-to roof and a stovepipe
		local sw2, sd2 = topW * 0.5, topD * 0.55
		local sx = rng:NextNumber(-topW / 4, topW / 4)
		local shack = top * CFrame.new(sx, 0, 0)
		P(parent, { Size = Vector3.new(sw2, 5.5, sd2), CFrame = shack * CFrame.new(0, 3, 0), Color = WOODS[rng:NextInteger(1, #WOODS)], Material = Enum.Material.WoodPlanks, CanCollide = false })
		wedge(parent, { Size = Vector3.new(sw2 + 1, 1.8, sd2 + 1), CFrame = shack * CFrame.new(0, 6.65, 0), Color = tin, Material = Enum.Material.CorrodedMetal })
		window(parent, shack * CFrame.new(0, 3, -sd2 / 2 - 0.08), rng, false)
		P(parent, { Shape = CYL, Size = Vector3.new(5, 0.9, 0.9), CFrame = shack * CFrame.new(sw2 / 2 - 0.8, 7.5, sd2 / 4) * CFrame.Angles(0, 0, math.rad(90)), Color = IRON, Material = Enum.Material.Metal, CanCollide = false })
	elseif roll < 0.8 then
		-- upside-down drinking bottle as the water tank (hamster charm)
		local bt = top * CFrame.new(-topW / 4, 0, topD / 6)
		P(parent, { Shape = CYL, Size = Vector3.new(6, 3.6, 3.6), CFrame = bt * CFrame.new(0, 4.6, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(170, 210, 225), Material = Enum.Material.Glass, Transparency = 0.35, CanCollide = false })
		P(parent, { Shape = CYL, Size = Vector3.new(1, 3.8, 3.8), CFrame = bt * CFrame.new(0, 1.3, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(150, 110, 55), Material = Enum.Material.Metal, CanCollide = false })
		P(parent, { Shape = CYL, Size = Vector3.new(2.4, 0.4, 0.4), CFrame = bt * CFrame.new(1.2, 1, 0) * CFrame.Angles(0, 0, math.rad(-30)), Color = Color3.fromRGB(180, 180, 186), Material = Enum.Material.Metal, CanCollide = false })
		P(parent, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), CFrame = bt * CFrame.new(2.2, 0.4, 0), Color = Color3.fromRGB(180, 180, 186), Material = Enum.Material.Metal, CanCollide = false })
	else
		-- a rooftop running wheel (the town's power plant, hamster style)
		local wc = top * CFrame.new(topW / 5, 4.4, 0)
		P(parent, { Shape = CYL, Size = Vector3.new(1.6, 7.6, 7.6), CFrame = wc, Color = Color3.fromRGB(150, 110, 55), Material = Enum.Material.Metal, Transparency = 0, CanCollide = false })
		P(parent, { Shape = CYL, Size = Vector3.new(1.7, 6.6, 6.6), CFrame = wc, Color = Color3.fromRGB(46, 40, 44), Material = Enum.Material.Metal, CanCollide = false })
		for k = 0, 1 do
			P(parent, { Size = Vector3.new(0.3, 6.6, 0.4), CFrame = wc * CFrame.Angles(k * math.pi / 2 + rng:NextNumber(), 0, 0), Color = Color3.fromRGB(150, 110, 55), Material = Enum.Material.Metal, CanCollide = false })
		end
		P(parent, { Size = Vector3.new(0.6, 4.2, 0.6), CFrame = top * CFrame.new(topW / 5, 1.6, 0), Color = IRON, Material = Enum.Material.Metal, CanCollide = false })
	end
	if rng:NextNumber() < 0.15 then
		-- antenna with a dim red tip
		P(parent, { Size = Vector3.new(0.3, 7, 0.3), CFrame = top * CFrame.new(-topW / 3, 3.5, -topD / 4), Color = Color3.fromRGB(120, 120, 130), Material = Enum.Material.Metal, CanCollide = false })
		P(parent, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), CFrame = top * CFrame.new(-topW / 3, 7.2, -topD / 4), Color = Color3.fromRGB(200, 40, 50), Material = NEON, Transparency = 0.3, CanCollide = false })
	end

	-- side add-ons
	local side = rng:NextNumber() < 0.5 and 1 or -1
	if floors >= 2 and rng:NextNumber() < 0.35 then
		-- iron fire escape: a platform and a ladder per floor
		for fl = 2, floors do
			local yy = (fl - 1) * fh
			P(parent, { Size = Vector3.new(3, 0.3, 4), CFrame = cf * CFrame.new(side * (w / 2 + 1.5), yy + 0.2, -d / 2 + 3), Color = IRON, Material = Enum.Material.DiamondPlate })
			P(parent, { Size = Vector3.new(0.3, fh * 1.05, 0.3), CFrame = cf * CFrame.new(side * (w / 2 + 2.4), yy - fh / 2 + 0.3, -d / 2 + 4.6) * CFrame.Angles(math.rad(-22), 0, 0), Color = IRON, Material = Enum.Material.Metal, CanCollide = false })
		end
	elseif floors >= 2 and rng:NextNumber() < 0.5 then
		-- a lean-to room bolted onto the side wall
		local yy = rng:NextInteger(1, floors - 1) * fh
		local lt = cf * CFrame.new(-side * (w / 2 + 2.4), yy, rng:NextNumber(-d / 4, d / 4))
		P(parent, { Size = Vector3.new(4.8, 5.5, 6), CFrame = lt * CFrame.new(0, 2.75, 0), Color = METALS[rng:NextInteger(1, #METALS)], Material = Enum.Material.CorrodedMetal, CanCollide = false })
		wedge(parent, { Size = Vector3.new(6, 1.6, 5.6), CFrame = lt * CFrame.new(0, 6.3, 0) * CFrame.Angles(0, math.rad(90 * side), 0), Color = tin, Material = Enum.Material.CorrodedMetal })
		P(parent, { Size = Vector3.new(4.2, 0.4, 0.4), CFrame = lt * CFrame.new(side * 0.6, -1.2, 0) * CFrame.Angles(0, 0, math.rad(35 * side)), Color = IRON, Material = Enum.Material.Metal, CanCollide = false })
	end
	if h >= 18 and rng:NextNumber() < 0.28 then
		gear(parent, cf * CFrame.new(rng:NextNumber(-w / 4, w / 4), rng:NextNumber(fh + 3, h - 4), -d / 2 - 0.5), rng:NextNumber(1.6, 2.6), Color3.fromRGB(150, 112, 60))
	end
	-- drain pipe with a bend, running down the corner
	P(parent, { Shape = CYL, Size = Vector3.new(h - 1, 0.5, 0.5), CFrame = cf * CFrame.new(side * (w / 2 + 0.3), (h + 1) / 2, -d / 2 - 0.3) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(96, 70, 52), Material = Enum.Material.Metal, CanCollide = false })
	if not shop then
		if rng:NextNumber() < 0.35 then
			-- round hamster door with a brass ring
			local dx = rng:NextNumber(-w / 4, w / 4)
			P(parent, { Shape = CYL, Size = Vector3.new(0.4, 6.2, 6.2), CFrame = cf * CFrame.new(dx, 2.9, -d / 2 - 0.1) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(150, 110, 55), Material = Enum.Material.Metal, CanCollide = false })
			P(parent, { Shape = CYL, Size = Vector3.new(0.5, 5.4, 5.4), CFrame = cf * CFrame.new(dx, 2.9, -d / 2 - 0.15) * CFrame.Angles(0, math.rad(90), 0), Color = WOODS[rng:NextInteger(1, #WOODS)], Material = Enum.Material.WoodPlanks, CanCollide = false })
		end
		if rng:NextNumber() < 0.4 then
			-- street-side clutter by the wall: a crate stack or a barrel
			local px = side * (w / 2 - 2)
			if rng:NextNumber() < 0.5 then
				P(parent, { Size = Vector3.new(2.4, 2.4, 2.4), CFrame = cf * CFrame.new(px, 1.2, -d / 2 - 1.6) * CFrame.Angles(0, rng:NextNumber(), 0), Color = Color3.fromRGB(120, 86, 56), Material = Enum.Material.WoodPlanks })
				P(parent, { Size = Vector3.new(1.8, 1.8, 1.8), CFrame = cf * CFrame.new(px, 3.3, -d / 2 - 1.6) * CFrame.Angles(0, rng:NextNumber(), 0), Color = Color3.fromRGB(140, 104, 66), Material = Enum.Material.WoodPlanks, CanCollide = false })
			else
				P(parent, { Shape = CYL, Size = Vector3.new(2.6, 1.9, 1.9), CFrame = cf * CFrame.new(px, 1.3, -d / 2 - 1.4) * CFrame.Angles(0, 0, math.rad(90)), Color = METALS[rng:NextInteger(1, #METALS)], Material = Enum.Material.CorrodedMetal })
			end
		end
	end

	-- ground-floor shopfront: dim lamp-lit glass, a cloth awning and the shop's neon sign
	if shop then
		P(parent, { Size = Vector3.new(w - 2, 5.6, 0.3), CFrame = cf * CFrame.new(0, 3.2, -d / 2 - 0.08), Color = Color3.fromRGB(150, 98, 52), Material = Enum.Material.SmoothPlastic, CanCollide = false })
		P(parent, { Size = Vector3.new(3, 5.8, 0.4), CFrame = cf * CFrame.new(-w / 4, 3, -d / 2 - 0.15), Color = Color3.fromRGB(60, 40, 34), Material = Enum.Material.WoodPlanks, CanCollide = false })
		wedge(parent, { Size = Vector3.new(w - 1, 1.4, 3), CFrame = cf * CFrame.new(0, 7.4, -d / 2 - 1.5), Color = shop[2]:Lerp(Color3.new(0, 0, 0), 0.55), Material = Enum.Material.Fabric })
		neonSign(parent, cf * CFrame.new(0, 9.2, -d / 2 - 0.5) * CFrame.Angles(0, math.rad(180), 0), Vector2.new(math.min(w - 4, 9), 2.4), shop[1], shop[2], shop[3])
	end
	return body, h
end

-- clutter for a narrow alley from a to b (ground points): crates, barrels, bins, a dim lantern,
-- a washing line and sometimes a plank bridge between the rooftops
local function alley(parent, a, b, rng)
	local dir = b - a
	local len = dir.Magnitude
	dir = dir.Unit
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local look = CFrame.lookAt(a, b)
	for _ = 1, rng:NextInteger(2, 4) do
		local p = a + dir * rng:NextNumber(3, len - 3) + side * (rng:NextNumber() < 0.5 and -1.7 or 1.7)
		local kind = rng:NextInteger(1, 3)
		if kind == 1 then
			local s = rng:NextNumber(1.8, 2.6)
			P(parent, { Size = Vector3.new(s, s, s), CFrame = CFrame.new(p + Vector3.new(0, s / 2, 0)) * CFrame.Angles(0, rng:NextNumber() * 6.28, 0), Color = Color3.fromRGB(120, 86, 56), Material = Enum.Material.WoodPlanks })
		elseif kind == 2 then
			P(parent, { Shape = CYL, Size = Vector3.new(2.6, 1.9, 1.9), CFrame = CFrame.new(p + Vector3.new(0, 1.3, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = ({ Color3.fromRGB(110, 60, 44), Color3.fromRGB(60, 80, 70) })[rng:NextInteger(1, 2)], Material = Enum.Material.CorrodedMetal })
		else
			P(parent, { Size = Vector3.new(2.2, 2.4, 1.6), CFrame = CFrame.new(p + Vector3.new(0, 1.2, 0)) * look.Rotation, Color = Color3.fromRGB(50, 66, 58), Material = Enum.Material.Metal })
		end
	end
	if rng:NextNumber() < 0.55 then
		local lp = a + dir * len * rng:NextNumber(0.3, 0.7) + side * 2 + Vector3.new(0, 8.5, 0)
		local lan = P(parent, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.9, 0.9), Position = lp, Color = Color3.fromRGB(255, 160, 80), Material = NEON, Transparency = 0.25, CanCollide = false })
		Build.light(lan, Color3.fromRGB(255, 150, 70), 16, 0.7)
	end
	if rng:NextNumber() < 0.45 then
		local c = a + dir * len * rng:NextNumber(0.2, 0.8) + Vector3.new(0, rng:NextNumber(12, 20), 0)
		P(parent, { Size = Vector3.new(0.12, 0.12, 6.5), CFrame = CFrame.lookAt(c, c + side), Color = Color3.fromRGB(200, 200, 190), CanCollide = false })
		for k = -1, 1 do
			P(parent, { Size = Vector3.new(1.2, rng:NextNumber(1.2, 2), 0.1), CFrame = CFrame.lookAt(c + side * k * 1.8 - Vector3.new(0, 0.9, 0), c + side * k * 1.8 - Vector3.new(0, 0.9, 0) + dir), Color = ({ Color3.fromRGB(150, 60, 70), Color3.fromRGB(70, 90, 140), Color3.fromRGB(200, 180, 140), Color3.fromRGB(80, 120, 80) })[rng:NextInteger(1, 4)], Material = Enum.Material.Fabric, CanCollide = false })
		end
	end
	if rng:NextNumber() < 0.3 then
		local c = a + dir * len * rng:NextNumber(0.3, 0.7) + Vector3.new(0, 18, 0)
		P(parent, { Size = Vector3.new(7, 0.4, 2.4), CFrame = CFrame.lookAt(c, c + dir) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(110, 80, 56), Material = Enum.Material.WoodPlanks })
	end
	if rng:NextNumber() < 0.35 then
		-- hamster tube bridging the alley between upper floors
		local c = a + dir * len * rng:NextNumber(0.2, 0.8) + Vector3.new(0, rng:NextNumber(10, 22), 0)
		local tcol = ({ Color3.fromRGB(230, 190, 70), Color3.fromRGB(90, 180, 170), Color3.fromRGB(210, 110, 150) })[rng:NextInteger(1, 3)]
		local tc = CFrame.lookAt(c, c + side) * CFrame.Angles(0, math.rad(90), 0)
		P(parent, { Shape = CYL, Size = Vector3.new(7.5, 3, 3), CFrame = tc, Color = tcol, Material = Enum.Material.Glass, Transparency = 0.5, CanCollide = false })
		for _, e in ipairs({ -3.4, 3.4 }) do
			P(parent, { Shape = CYL, Size = Vector3.new(0.5, 3.5, 3.5), CFrame = tc * CFrame.new(e, 0, 0), Color = tcol:Lerp(Color3.new(0, 0, 0), 0.3), Material = Enum.Material.Metal, CanCollide = false })
		end
	elseif rng:NextNumber() < 0.5 then
		-- copper pipe bundle crossing the alley overhead (the town's plumbing runs between buildings)
		local c = a + dir * len * rng:NextNumber(0.15, 0.85) + Vector3.new(0, rng:NextNumber(9, 24), 0)
		for k = 0, rng:NextInteger(1, 2) do
			P(parent, { Shape = CYL, Size = Vector3.new(7.5, 0.9 - k * 0.2, 0.9 - k * 0.2), CFrame = CFrame.lookAt(c + Vector3.new(0, k * 1.1, 0), c + Vector3.new(0, k * 1.1, 0) + side) * CFrame.Angles(0, math.rad(90), 0), Color = ({ Color3.fromRGB(150, 92, 56), Color3.fromRGB(96, 110, 96) })[k % 2 + 1], Material = Enum.Material.CorrodedMetal, CanCollide = false })
		end
	end
	if rng:NextNumber() < 0.25 then
		-- iron catwalk along one wall, higher up
		local c = a + dir * len * 0.5 + side * 1.6 + Vector3.new(0, rng:NextNumber(20, 30), 0)
		P(parent, { Size = Vector3.new(1.8, 0.3, len * 0.7), CFrame = CFrame.lookAt(c, c + dir), Color = IRON, Material = Enum.Material.DiamondPlate })
		P(parent, { Size = Vector3.new(0.2, 0.2, len * 0.7), CFrame = CFrame.lookAt(c, c + dir) * CFrame.new(-0.85, 1.6, 0), Color = IRON, Material = Enum.Material.Metal, CanCollide = false })
	end
	if rng:NextNumber() < 0.3 then puddle(parent, a + dir * len * rng:NextNumber(0.2, 0.8), 2.6, rng:NextNumber(3, 6)) end
end

-- a dense block: four tenements around a narrow alley, with a service lane at the back
local function cluster(parent, center, yaw, rng, signChance)
	local base = CFrame.new(center) * CFrame.Angles(0, yaw, 0)
	local gap = rng:NextNumber(4.5, 6)
	local d, back = 14, 3.5
	local shopDone = false
	for _, zs in ipairs({ -1, 1 }) do
		local zc = zs * (d / 2 + back / 2)
		local rot = zs < 0 and CFrame.new() or CFrame.Angles(0, math.pi, 0)
		for _, xs in ipairs({ -1, 1 }) do
			local w = rng:NextInteger(14, 19)
			local shop = nil
			if not shopDone and zs < 0 and rng:NextNumber() < signChance then
				shop = { ({ "LAUNDRY", "NOODLES", "PAWN", "REPAIR", "24/7", "GEARS" })[rng:NextInteger(1, 6)], ({ PINK, CYAN, GOLD })[rng:NextInteger(1, 3)] }
				shopDone = true
			end
			tenement(parent, base * CFrame.new(xs * (gap / 2 + w / 2), 0, zc) * rot, rng:NextInteger(1, 7), w, d, rng, shop)
		end
	end
	local ext = d + back / 2
	alley(parent, (base * CFrame.new(0, 0, -ext)).Position, (base * CFrame.new(0, 0, ext)).Position, rng)
end

-- a row of tenements along a street; cf = street start, facing the street (+X along the row)
local function street(parent, cf, count, rng, shops)
	local x = 0
	for i = 1, count do
		local w = rng:NextInteger(12, 18)
		local floors = rng:NextInteger(2, 5)
		local shop = shops and shops[i]
		tenement(parent, cf * CFrame.new(x + w / 2, 0, 0), floors, w, 14, rng, shop)
		x += w + 6 -- alley between buildings
	end
	return x
end

function LobbyCity.punk(city)
	local R = LobbyCity.RADIUS
	local punk = Instance.new("Folder")
	punk.Name = "Punk"
	punk.Parent = city
	local rng = Random.new(42)

	-- graffiti on alley-facing walls near the plaza
	local tags = { { "HAMS RULE", { PINK, Color3.new(0, 0, 0) } }, { "NO CATS!!", { CYAN, PINK } }, { "SQUEAK", { GOLD, PURPLE } }, { "ชีส > ทุกอย่าง", { Color3.fromRGB(140, 255, 120), Color3.new(0, 0, 0) } } }
	for i, t in ipairs(tags) do
		local a = i / #tags * math.pi * 2 + 0.785
		local pos = Vector3.new(math.cos(a) * 92, 4, math.sin(a) * 92)
		graffiti(punk, CFrame.lookAt(pos, Vector3.new(0, 4, 0)), Vector2.new(14, 7), t[1], t[2])
	end

	-- overhead cables + lanterns over the plaza ring road
	for i = 1, 12 do
		local a1 = i / 12 * math.pi * 2
		local a2 = a1 + 0.5
		cable(punk, Vector3.new(math.cos(a1) * 86, 22, math.sin(a1) * 86), Vector3.new(math.cos(a2) * 86, 22, math.sin(a2) * 86), ({ PINK, CYAN, GOLD })[i % 3 + 1], 3)
	end

	-- steam vents and wet puddles on the ring road
	for i = 1, 16 do
		local a = i / 16 * math.pi * 2 + 0.2
		local r = i % 2 == 0 and 80 or 84
		local pos = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		if math.abs(pos.Z - 120) > 14 then
			if i % 3 == 0 then steamVent(punk, pos) else puddle(punk, pos, rng:NextNumber(4, 8), rng:NextNumber(3, 6)) end
		end
	end

	-- big pipes running up the cave wall
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2 + 0.35
		local base = Vector3.new(math.cos(a) * (R - 6), 0, math.sin(a) * (R - 6))
		local h = 60 + (i % 3) * 16
		P(punk, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 3.2, 3.2), CFrame = CFrame.new(base + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(130, 90, 70), Material = Enum.Material.CorrodedMetal })
		for y = 8, h - 6, 12 do
			P(punk, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 4, 4), CFrame = CFrame.new(base + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(90, 70, 60), Material = Enum.Material.Metal })
		end
		steamVent(punk, base + Vector3.new(0, h, 0))
	end

	-- street lamps along the ring road and the props that fit the theme
	for i = 1, 16 do
		local a = i / 16 * math.pi * 2
		prop(punk, "City_05", Vector3.new(math.cos(a) * 77, 0, math.sin(a) * 77), 11, -math.deg(a) - 90)
	end
	for _, pl in ipairs({
		{ "City_04", Vector3.new(46, 0, -128), 16, 20 }, { "City_04", Vector3.new(-50, 0, -124), 16, -15 },
		{ "City_11", Vector3.new(-30, 0, -112), 14, 0 }, { "City_10", Vector3.new(34, 0, -108), 6, 10 }, { "City_10", Vector3.new(-14, 0, -110), 6, 0 },
		{ "City_03", Vector3.new(26, 0, -175), 14, 0 }, { "City_03", Vector3.new(-26, 0, -175), 14, 180 },
		{ "City_15", Vector3.new(-104, 0, 40), 5, 0 }, { "City_15", Vector3.new(98, 0, 46), 5, 90 }, { "City_15", Vector3.new(60, 0, 150), 5, 0 },
		{ "City_12", Vector3.new(-150, 0, 80), 6, 0 }, { "City_12", Vector3.new(150, 0, 90), 6, 0 }, { "City_12", Vector3.new(-175, 0, -70), 6, 0 }, { "City_12", Vector3.new(170, 0, -80), 6, 0 }, { "City_12", Vector3.new(-30, 0, 200), 6, 0 },
		{ "City_13", Vector3.new(-190, 0, 30), 18, 0 }, { "City_13", Vector3.new(190, 0, -20), 18, 90 }, { "City_13", Vector3.new(60, 0, -200), 18, 30 }, { "City_13", Vector3.new(-120, 0, -165), 18, 60 },
		{ "City_07", Vector3.new(0, 0, 90), 9, 180 },
	}) do
		local pos = pl[2]
		if pos.Magnitude > 100 then pos *= 2 end -- the map was doubled
		prop(punk, pl[1], pos, pl[3], pl[4])
	end

	-- hamster citizens strolling the ring road and the avenues
	local paths = {}
	for i = 1, 10 do
		local r = 80 + (i % 3) * 3
		local pts = {}
		for k = 0, 11 do
			local a = (i % 2 == 0 and -1 or 1) * k / 12 * math.pi * 2 + i
			table.insert(pts, Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))
		end
		table.insert(paths, pts)
	end
	table.insert(paths, { Vector3.new(-4, 0, 70), Vector3.new(-4, 0, 108), Vector3.new(4, 0, 108), Vector3.new(4, 0, 70) })
	table.insert(paths, { Vector3.new(-70, 0, -4), Vector3.new(-150, 0, -4), Vector3.new(-150, 0, 4), Vector3.new(-70, 0, 4) })
	citizens(punk, paths)
end


---------------------------------------------------------------- UNDERGROUND: the rat gang's sewer lair
local LAIR = Vector3.new(0, -120, 0)
local TOXIC = Color3.fromRGB(110, 255, 90)
local function teleport(player, pos)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if hrp then hrp.CFrame = CFrame.new(pos) end
end

function LobbyCity.ratLair(city, manholePos)
	local T = workspace.Terrain
	local lair = Instance.new("Folder")
	lair.Name = "RatLair"
	lair.Parent = city
	local L = LAIR
	-- the sewer cavern (terrain box: floor, walls, ceiling)
	T:FillBlock(CFrame.new(L + Vector3.new(0, -8, 0)), Vector3.new(320, 12, 220), Enum.Material.Basalt)
	T:FillBlock(CFrame.new(L + Vector3.new(0, 62, 0)), Vector3.new(320, 12, 220), Enum.Material.Rock)
	for _, w in ipairs({ { Vector3.new(0, 27, -114), Vector3.new(332, 76, 12) }, { Vector3.new(0, 27, 114), Vector3.new(332, 76, 12) }, { Vector3.new(-164, 27, 0), Vector3.new(12, 76, 240) }, { Vector3.new(164, 27, 0), Vector3.new(12, 76, 240) } }) do
		T:FillBlock(CFrame.new(L + w[1]), w[2], Enum.Material.Brick)
	end
	local rng = Random.new(66)
	for i = 1, 40 do
		T:FillBall(L + Vector3.new(rng:NextNumber(-150, 150), 56, rng:NextNumber(-100, 100)), rng:NextNumber(3, 7), Enum.Material.Rock)
	end
	-- brick walkway floor + toxic canals
	P(lair, { Size = Vector3.new(300, 1, 200), Position = L + Vector3.new(0, -1.5, 0), Color = Color3.fromRGB(70, 62, 60), Material = Enum.Material.Cobblestone })
	for _, z in ipairs({ -40, 40 }) do
		local canal = P(lair, { Size = Vector3.new(290, 0.6, 14), Position = L + Vector3.new(0, -0.7, z), Color = TOXIC, Material = NEON, Transparency = 0.35, CanCollide = false })
		Build.light(canal, TOXIC, 30, 1.2)
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new(TOXIC)
		pe.Size = NumberSequence.new(0.6, 0)
		pe.Lifetime = NumberRange.new(1, 2)
		pe.Rate = 20
		pe.Speed = NumberRange.new(1, 3)
		pe.EmissionDirection = Enum.NormalId.Top
		pe.Parent = canal
		for _, side in ipairs({ -1, 1 }) do
			P(lair, { Size = Vector3.new(290, 1.4, 1.2), Position = L + Vector3.new(0, -0.3, z + side * 7.6), Color = Color3.fromRGB(80, 70, 66), Material = Enum.Material.Brick })
		end
		-- grate bridges across the canal
		for x = -120, 120, 60 do
			P(lair, { Size = Vector3.new(8, 0.5, 16), Position = L + Vector3.new(x, 0.2, z), Color = Color3.fromRGB(50, 50, 56), Material = Enum.Material.DiamondPlate })
		end
	end
	-- red warning lamps + green work lights
	for i = 1, 14 do
		local x = -150 + (i - 1) * 23
		for _, z in ipairs({ -108, 108 }) do
			local lamp = P(lair, { Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), Position = L + Vector3.new(x, 18, z), Color = i % 2 == 0 and Color3.fromRGB(255, 40, 40) or TOXIC, Material = NEON, CanCollide = false })
			Build.light(lamp, lamp.Color, 24, 1)
		end
	end
	-- rat gang graffiti
	for i, tag in ipairs({ { "RATS RULE", { Color3.fromRGB(255, 60, 60), Color3.new(0, 0, 0) } }, { "หนูครองเมือง", { TOXIC, Color3.new(0, 0, 0) } }, { "SEEDS = OURS", { Color3.fromRGB(255, 200, 40), Color3.new(0, 0, 0) } }, { "NO HAMS", { Color3.fromRGB(255, 60, 60), TOXIC } } }) do
		local x = -120 + (i - 1) * 80
		graffiti(lair, CFrame.new(L + Vector3.new(x, 10, -107.5)), Vector2.new(22, 10), tag[1], tag[2])
	end
	-- props from the concept art
	local function hp(key, pos, h, yaw) return prop(lair, key, L + pos, h, yaw) end
	hp("Hero_05", Vector3.new(0, 0, -92), 16, 0) -- rat king throne at the back
	P(lair, { Size = Vector3.new(30, 2, 18), Position = L + Vector3.new(0, -0.5, -92), Color = Color3.fromRGB(90, 50, 50), Material = Enum.Material.Brick }) -- throne dais
	for i, pos in ipairs({ Vector3.new(-110, 0, -80), Vector3.new(-70, 0, -82), Vector3.new(70, 0, -82), Vector3.new(110, 0, -80), Vector3.new(-120, 0, 80), Vector3.new(120, 0, 80) }) do
		hp("Hero_06", pos, 18, i * 40)
	end
	for _, pos in ipairs({ Vector3.new(-30, 0, -78), Vector3.new(30, 0, -78), Vector3.new(-40, 0, 80), Vector3.new(40, 0, 80) }) do
		hp("Hero_08", pos, 6, 0)
	end
	for _, pos in ipairs({ Vector3.new(-150, 0, -60), Vector3.new(150, 0, -60), Vector3.new(-150, 0, 60), Vector3.new(150, 0, 60) }) do
		hp("Hero_10", pos, 20, pos.X > 0 and -90 or 90)
	end
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		hp("Hero_11", Vector3.new(math.cos(a) * 26, 0, -60 + math.sin(a) * 12), 4.5, math.deg(-a) + 90)
	end
	sign(lair, L + Vector3.new(0, 26, -92), "👑 บัลลังก์ราชาหนู · แก๊งหนูชั่วร้ายขโมยเมล็ดของเรามาไว้ที่นี่!", Color3.fromRGB(255, 80, 80))

	-- way down: a glowing manhole in the city; way up: the rusty elevator
	local entry = L + Vector3.new(0, 3, 90)
	hp("Hero_07", Vector3.new(0, 0, 96), 16, 180)
	local up = P(lair, { Size = Vector3.new(8, 1, 8), Position = L + Vector3.new(0, 0.2, 96), Color = Color3.fromRGB(255, 60, 60), Material = NEON, Transparency = 0.5, CanCollide = false })
	prompt(up, "ขึ้นลิฟต์กลับเมือง", "ลิฟต์สนิม", 0.5).Triggered:Connect(function(player) teleport(player, manholePos + Vector3.new(4, 4, 0)) end)
	local mh = prop(city, "Hero_09", manholePos, 1.2, 0)
	local hole = P(city, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 6, 6), CFrame = CFrame.new(manholePos + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = TOXIC, Material = NEON, Transparency = 0.4, CanCollide = false })
	Build.light(hole, TOXIC, 16, 1.5)
	steamVent(city, manholePos)
	prompt(hole, "ลงท่อ (รังหนูชั่วร้าย)", "ฝาท่อเรืองแสง", 0.5).Triggered:Connect(function(player) teleport(player, entry) end)
	sign(city, manholePos + Vector3.new(0, 7, 0), "⚠ ฝาท่อเรืองแสง… ได้ยินเสียงหนูชั่วร้ายข้างล่าง", TOXIC)
	return lair
end


---------------------------------------------------------------- spawn apartment: players wake up in a tiny flat
LobbyCity.SPAWN = CFrame.new(-104, 3.5, -82) -- set by apartment()
function LobbyCity.apartment(city)
	local a = Instance.new("Folder")
	a.Name = "SpawnApartment"
	a.Parent = city
	-- room centre; door faces the plaza (towards +X/+Z, i.e. the city centre)
	local base = CFrame.lookAt(Vector3.new(-110, 0, -88), Vector3.new(0, 0, 0))
	local W, D, H = 20, 16, 10
	local brick = Color3.fromRGB(96, 58, 60)
	local function at(x, y, z) return base * CFrame.new(x, y, z) end
	-- floor (old wooden planks) + rug
	P(a, { Size = Vector3.new(W, 1, D), CFrame = at(0, -0.4, 0), Color = Color3.fromRGB(96, 66, 46), Material = Enum.Material.WoodPlanks })
	P(a, { Size = Vector3.new(8, 0.08, 6), CFrame = at(0, 0.12, 1), Color = Color3.fromRGB(120, 40, 80), Material = Enum.Material.Fabric, CanCollide = false })
	-- walls: back, sides, and the front wall with a door gap + window
	P(a, { Size = Vector3.new(W, H, 1), CFrame = at(0, H / 2, D / 2), Color = brick, Material = Enum.Material.Brick })
	for _, x in ipairs({ -W / 2, W / 2 }) do
		P(a, { Size = Vector3.new(1, H, D), CFrame = at(x, H / 2, 0), Color = brick, Material = Enum.Material.Brick })
	end
	P(a, { Size = Vector3.new(7, H, 1), CFrame = at(-6.5, H / 2, -D / 2), Color = brick, Material = Enum.Material.Brick })
	P(a, { Size = Vector3.new(7, H, 1), CFrame = at(6.5, H / 2, -D / 2), Color = brick, Material = Enum.Material.Brick })
	P(a, { Size = Vector3.new(6, 2.4, 1), CFrame = at(0, H - 1.2, -D / 2), Color = brick, Material = Enum.Material.Brick }) -- above the door
	-- window in the right part of the front wall (glass + light leaking in)
	P(a, { Size = Vector3.new(4, 3, 1.1), CFrame = at(6.5, 5.5, -D / 2), Color = Color3.fromRGB(150, 200, 230), Material = Enum.Material.Glass, Transparency = 0.55 })
	-- inside paint (peeling dark teal) on the back wall
	P(a, { Size = Vector3.new(W - 1.2, H - 0.6, 0.1), CFrame = at(0, H / 2, D / 2 - 0.55), Color = Color3.fromRGB(40, 70, 76), Material = Enum.Material.Plaster, CanCollide = false })
	-- ceiling with a bare bulb
	P(a, { Size = Vector3.new(W, 1, D), CFrame = at(0, H + 0.5, 0), Color = Color3.fromRGB(70, 60, 66), Material = Enum.Material.Concrete })
	local bulb = P(a, { Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), CFrame = at(0, H - 1.4, 1), Color = Color3.fromRGB(255, 190, 110), Material = NEON, CanCollide = false })
	P(a, { Size = Vector3.new(0.08, 1, 0.08), CFrame = at(0, H - 0.6, 1), Color = Color3.fromRGB(20, 20, 20), CanCollide = false })
	Build.light(bulb, Color3.fromRGB(255, 180, 100), 22, 1.2)
	-- bed (frame, mattress, blanket, pillow)
	P(a, { Size = Vector3.new(5, 1.2, 8), CFrame = at(-6.5, 0.8, 3.5), Color = Color3.fromRGB(60, 40, 30), Material = Enum.Material.Wood })
	P(a, { Size = Vector3.new(4.6, 0.8, 7.6), CFrame = at(-6.5, 1.8, 3.5), Color = Color3.fromRGB(220, 214, 200), Material = Enum.Material.Fabric })
	P(a, { Size = Vector3.new(4.8, 0.3, 4.6), CFrame = at(-6.5, 2.3, 2.2), Color = Color3.fromRGB(60, 90, 150), Material = Enum.Material.Fabric, CanCollide = false })
	P(a, { Size = Vector3.new(3, 0.7, 1.4), CFrame = at(-6.5, 2.4, 6.6), Color = Color3.fromRGB(240, 236, 226), Material = Enum.Material.Fabric, CanCollide = false })
	-- desk + chair + lamp + old monitor
	P(a, { Size = Vector3.new(6, 0.4, 3), CFrame = at(5.5, 3, 5.8), Color = Color3.fromRGB(110, 76, 50), Material = Enum.Material.Wood })
	for _, o in ipairs({ { -2.7, -1.2 }, { 2.7, -1.2 }, { -2.7, 1.2 }, { 2.7, 1.2 } }) do
		P(a, { Size = Vector3.new(0.3, 3, 0.3), CFrame = at(5.5 + o[1], 1.5, 5.8 + o[2]), Color = Color3.fromRGB(60, 44, 30), CanCollide = false })
	end
	P(a, { Size = Vector3.new(2.6, 2, 1.8), CFrame = at(4.6, 4.2, 6.4), Color = Color3.fromRGB(50, 50, 56), Material = Enum.Material.SmoothPlastic, CanCollide = false })
	P(a, { Size = Vector3.new(2.2, 1.5, 0.1), CFrame = at(4.6, 4.25, 5.48), Color = Color3.fromRGB(80, 220, 255), Material = NEON, Transparency = 0.2, CanCollide = false })
	local lamp = P(a, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.9, 0.9), CFrame = at(7.4, 4.3, 6.4), Color = Color3.fromRGB(255, 120, 200), Material = NEON, CanCollide = false })
	Build.light(lamp, Color3.fromRGB(255, 120, 200), 10, 0.8)
	P(a, { Size = Vector3.new(2, 0.3, 2), CFrame = at(5.5, 1.8, 3.6), Color = Color3.fromRGB(80, 56, 40), Material = Enum.Material.Wood })
	-- shelf with books + seed jars, a plant, posters
	P(a, { Size = Vector3.new(5, 0.3, 1.2), CFrame = at(-1, 6.2, 7.4), Color = Color3.fromRGB(90, 62, 42), Material = Enum.Material.Wood, CanCollide = false })
	for k = 0, 5 do
		P(a, { Size = Vector3.new(0.5, 1.2, 0.9), CFrame = at(-3 + k * 0.6, 6.95, 7.4), Color = Color3.fromHSV(k / 6, 0.5, 0.8), CanCollide = false })
	end
	for k = 0, 1 do
		P(a, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 0.9, 0.9), CFrame = at(1 + k * 1.1, 6.95, 7.4) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(240, 200, 90), Material = Enum.Material.Glass, Transparency = 0.3, CanCollide = false })
	end
	P(a, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 1.6, 1.6), CFrame = at(8.4, 0.7, -6.2) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(150, 90, 60), Material = Enum.Material.Slate })
	P(a, { Shape = Enum.PartType.Ball, Size = Vector3.new(2.4, 2.8, 2.4), CFrame = at(8.4, 2.6, -6.2), Color = Color3.fromRGB(70, 140, 80), Material = Enum.Material.Grass, CanCollide = false })
	neonSign(a, at(0, 6, D / 2 - 0.8), Vector2.new(6, 2.4), "SPARK SQUAD", PINK, "ห้องของฉัน")
	graffiti(a, at(-W / 2 + 0.6, 4.5, -2) * CFrame.Angles(0, math.rad(-90), 0), Vector2.new(6, 3), "HOME", { CYAN, Color3.new(0, 0, 0) })
	-- the flat sits in a small 3-storey brick block (upper floors closed)
	P(a, { Size = Vector3.new(W + 2, 18, D + 2), CFrame = at(0, H + 1 + 9, 0), Color = brick, Material = Enum.Material.Brick })
	for f = 0, 1 do
		for k = -1, 1 do
			P(a, { Size = Vector3.new(2.6, 3.4, 0.3), CFrame = at(k * 6, H + 5 + f * 9, -D / 2 - 1.05), Color = (f + k) % 2 == 0 and Color3.fromRGB(255, 176, 90) or Color3.fromRGB(30, 26, 40), Material = (f + k) % 2 == 0 and NEON or Enum.Material.Glass, Transparency = 0.25, CanCollide = false })
		end
	end
	neonSign(a, at(0, H + 1.4, -D / 2 - 1.4) * CFrame.Angles(0, math.rad(180), 0), Vector2.new(10, 2), "ROOM 3B", CYAN, "อพาร์ตเมนต์หนูแฮม")
	-- door frame + a doormat outside
	P(a, { Size = Vector3.new(6.4, 0.5, 1.4), CFrame = at(0, H - 2.5, -D / 2), Color = Color3.fromRGB(60, 44, 34), Material = Enum.Material.Wood, CanCollide = false })
	P(a, { Size = Vector3.new(4, 0.1, 2.4), CFrame = at(0, 0.06, -D / 2 - 2), Color = Color3.fromRGB(150, 120, 70), Material = Enum.Material.Fabric, CanCollide = false })
	LobbyCity.SPAWN = at(0, 3.5, 2) * CFrame.Angles(0, math.rad(180), 0) -- stand on the rug, facing the door
	return a
end

---------------------------------------------------------------- build
-- Layout (top view, stage in the middle):
--   North  : Wheelworks factory district (the landmark)
--   East   : Tower district (parkour scaffold tower between tenements)
--   South  : river + bridge, tenement blocks across the water
--   West   : Seed Street shopping avenue (bubble tea shop)
--   Ring road around the plaza ties everything together.
function LobbyCity.build(f)
	local city = Instance.new("Folder")
	city.Name = "HamsterCity"
	city.Parent = f
	local R = LobbyCity.RADIUS
	local rng = Random.new(7)
	LobbyCity.terrain()

	-- ring road (dark asphalt with lane markings) and four avenues
	P(city, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 180, 180), CFrame = CFrame.new(0, -0.1, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(42, 38, 50), Material = Enum.Material.Asphalt, CanCollide = false })
	P(city, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 141, 141), CFrame = CFrame.new(0, -0.09, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(70, 58, 98), Material = Enum.Material.Pavement, CanCollide = false })
	for i = 1, 36 do
		local a = i / 36 * math.pi * 2
		P(city, { Size = Vector3.new(3, 0.1, 0.4), CFrame = CFrame.new(math.cos(a) * 80, -0.03, math.sin(a) * 80) * CFrame.Angles(0, -a, 0), Color = Color3.fromRGB(150, 130, 70), Material = Enum.Material.SmoothPlastic, Transparency = 0.3, CanCollide = false })
	end
	for _, dir in ipairs({ Vector3.new(0, 0, -1), Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0) }) do
		local mid = dir * 235
		P(city, { Size = Vector3.new(dir.Z ~= 0 and 16 or 300, 0.1, dir.X ~= 0 and 16 or 300), Position = mid + Vector3.new(0, -0.05, 0), Color = Color3.fromRGB(42, 38, 50), Material = Enum.Material.Asphalt, CanCollide = false })
	end

	-- hanging lamps under the cave ceiling
	for i = 1, 18 do
		local a = i * 4
		local r = 40 + (i * 53) % (R - 40)
		local y = 100 - (i % 5) * 6
		local lamp = P(city, { Shape = Enum.PartType.Ball, Size = Vector3.new(2.4, 2.4, 2.4), Position = Vector3.new(math.cos(a) * r, y, math.sin(a) * r), Color = Color3.fromRGB(255, 160, 80), Material = NEON, Transparency = 0.35, CanCollide = false })
		P(city, { Size = Vector3.new(0.2, 126 - y, 0.2), Position = lamp.Position + Vector3.new(0, (126 - y) / 2, 0), Color = Color3.fromRGB(30, 25, 40), CanCollide = false })
		Build.light(lamp, lamp.Color, 40, 0.5)
	end

	---------------------------------------------------------------- avenue blocks: tenement rows lining the four avenues
	local function avenueRows(dir, from, to, shopsList)
		local side = Vector3.new(-dir.Z, 0, dir.X) -- perpendicular
		for _, sgn in ipairs({ -1, 1 }) do
			local d = from
			local k = 0
			while d < to do
				local w = rng:NextInteger(14, 19)
				k += 1
				local center = dir * (d + w / 2) + side * sgn * 18
				local cf = CFrame.lookAt(center, center - side * sgn) -- face the avenue
				local shop = shopsList and shopsList[(k + (sgn > 0 and 1 or 0)) % #shopsList + 1] or nil
				if k % 2 == 1 then shop = nil end
				tenement(city, cf, rng:NextInteger(2, 6), w, 14, rng, shop)
				d += w + 6
			end
		end
	end
	local avenueShops = { { "NIBBLE DINER", GOLD, "ร้านข้าวหนู" }, { "PAW TATTOO", PINK, "สักลายอุ้งเท้า" }, { "RADIO SHACK", CYAN, "ร้านวิทยุ" }, { "CHEESE MART", GOLD, "ชีสมาร์ท" }, { "SEED BANK", Color3.fromRGB(140, 255, 120), "ธนาคารเมล็ด" } }
	avenueRows(Vector3.new(0, 0, -1), 96, 270, avenueShops)
	avenueRows(Vector3.new(1, 0, 0), 96, 262, avenueShops)
	avenueRows(Vector3.new(0, 0, 1), 96, 212, avenueShops)

	---------------------------------------------------------------- NORTH: Wheelworks factory
	local fc = Vector3.new(0, 0, -330)
	local fac = Instance.new("Folder")
	fac.Name = "Wheelworks"
	fac.Parent = city
	-- steel frame hall with a sawtooth roof, open glass front so the wheel is visible
	local W, D, H = 64, 40, 30
	for _, x in ipairs({ -W / 2, -W / 4, 0, W / 4, W / 2 }) do
		for _, z in ipairs({ -D / 2, D / 2 }) do
			P(fac, { Size = Vector3.new(1.6, H, 1.6), Position = fc + Vector3.new(x, H / 2, z), Color = Color3.fromRGB(70, 74, 84), Material = Enum.Material.Metal })
		end
	end
	P(fac, { Size = Vector3.new(W, H, 1), Position = fc + Vector3.new(0, H / 2, -D / 2), Color = Color3.fromRGB(96, 60, 52), Material = Enum.Material.Brick }) -- back wall
	for _, x in ipairs({ -W / 2, W / 2 }) do
		P(fac, { Size = Vector3.new(1, H, D), Position = fc + Vector3.new(x, H / 2, 0), Color = Color3.fromRGB(96, 60, 52), Material = Enum.Material.Brick })
	end
	-- glass front with steel mullions
	P(fac, { Size = Vector3.new(W, H - 8, 0.4), Position = fc + Vector3.new(0, (H - 8) / 2 + 8, D / 2), Color = Color3.fromRGB(150, 200, 220), Material = Enum.Material.Glass, Transparency = 0.6, CanCollide = true })
	for x = -W / 2, W / 2, 8 do
		P(fac, { Size = Vector3.new(0.6, H - 8, 0.6), Position = fc + Vector3.new(x, (H - 8) / 2 + 8, D / 2 + 0.3), Color = Color3.fromRGB(60, 62, 70), Material = Enum.Material.Metal, CanCollide = false })
	end
	-- big roll-up door + entrance light
	P(fac, { Size = Vector3.new(16, 8, 0.5), Position = fc + Vector3.new(0, 4, D / 2 + 0.2), Color = Color3.fromRGB(120, 126, 134), Material = Enum.Material.CorrodedMetal })
	-- sawtooth roof
	for k = 0, 5 do
		local z = -D / 2 + 3.4 + k * 6.6
		P(fac, { Size = Vector3.new(W + 2, 0.5, 7.4), CFrame = CFrame.new(fc + Vector3.new(0, H + 2.4, z)) * CFrame.Angles(math.rad(-34), 0, 0), Color = Color3.fromRGB(80, 86, 96), Material = Enum.Material.CorrodedMetal, CanCollide = false })
		P(fac, { Size = Vector3.new(W + 2, 4.2, 0.3), Position = fc + Vector3.new(0, H + 2.2, z + 3.2), Color = Color3.fromRGB(150, 104, 62), Material = Enum.Material.SmoothPlastic, CanCollide = false })
	end
	-- smokestacks with rings and smoke
	for _, x in ipairs({ -22, 22 }) do
		local stack = P(fac, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(36, 6, 6), CFrame = CFrame.new(fc + Vector3.new(x, H + 18, -D / 2 + 4)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(110, 70, 58), Material = Enum.Material.Brick, CanCollide = false })
		for y = 8, 30, 8 do
			P(fac, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 6.6, 6.6), CFrame = CFrame.new(fc + Vector3.new(x, H + y, -D / 2 + 4)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(60, 60, 68), Material = Enum.Material.Metal, CanCollide = false })
		end
		local smoke = Instance.new("Smoke")
		smoke.Color = Color3.fromRGB(220, 200, 240)
		smoke.Opacity = 0.18
		smoke.RiseVelocity = 7
		smoke.Size = 8
		smoke.Parent = stack
	end
	-- the giant hamster wheel inside, seen through the glass (spins)
	local wheel = Instance.new("Model")
	wheel.Name = "BigWheel"
	local hub = P(wheel, { Name = "Hub", Shape = Enum.PartType.Cylinder, Size = Vector3.new(12, 3, 3), CFrame = CFrame.new(fc + Vector3.new(0, 14.5, 2)), Color = GOLD, Material = Enum.Material.Metal, CanCollide = false })
	wheel.PrimaryPart = hub
	for i = 1, 28 do
		local a = i / 28 * math.pi * 2
		P(wheel, { Size = Vector3.new(11, 0.8, 3.4), CFrame = hub.CFrame * CFrame.Angles(a, 0, 0) * CFrame.new(0, 12.5, 0), Color = Color3.fromRGB(205, 160, 80), Material = Enum.Material.Metal, CanCollide = false })
		if i % 4 == 0 then P(wheel, { Size = Vector3.new(0.6, 25, 0.6), CFrame = hub.CFrame * CFrame.Angles(a, 0, 0), Color = Color3.fromRGB(80, 80, 90), Material = Enum.Material.Metal, CanCollide = false }) end
	end
	for _, x in ipairs({ -5.8, 5.8 }) do
		P(wheel, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 26, 26), CFrame = hub.CFrame * CFrame.new(x, 0, 0), Color = Color3.fromRGB(70, 70, 80), Material = Enum.Material.Metal, Transparency = 0.85, CanCollide = false })
	end
	wheel.Parent = fac
	for _, x in ipairs({ -7.5, 7.5 }) do
		P(fac, { Size = Vector3.new(1.4, 15, 1.4), Position = fc + Vector3.new(x, 7.5, 2), Color = Color3.fromRGB(60, 62, 70), Material = Enum.Material.Metal })
	end
	local runner = Enemies.Types.Chonk
	local hm, hroot = HamsterBuilder.build({ name = "Wheel Worker", fur = runner.fur, belly = runner.belly, outfit = { "helmet" } }, 1.0, fac, false)
	hroot.CFrame = CFrame.new(fc + Vector3.new(0, 4, 2))
	for _, d in ipairs(hm:GetDescendants()) do if d:IsA("BasePart") then d.Anchored = true d.CanCollide = false end end
	local base = hub.CFrame
	local hbase = hm:GetPivot()
	local t = 0
	RunService.Heartbeat:Connect(function(dt)
		t += dt
		wheel:PivotTo(base * CFrame.Angles(-t * 1.2, 0, 0))
		hm:PivotTo(hbase * CFrame.new(0, math.abs(math.sin(t * 9)) * 0.5, 0))
	end)
	-- catwalk across the hall + a gantry crane
	P(fac, { Size = Vector3.new(W - 4, 0.4, 3), Position = fc + Vector3.new(0, 22, -8), Color = Color3.fromRGB(50, 52, 60), Material = Enum.Material.DiamondPlate })
	P(fac, { Size = Vector3.new(W - 2, 2, 2), Position = fc + Vector3.new(0, H - 2, 8), Color = Color3.fromRGB(230, 170, 40), Material = Enum.Material.Metal, CanCollide = false })
	-- conveyor coming out of the door to a loading yard, with seed crates
	P(fac, { Size = Vector3.new(5, 1.4, 34), Position = fc + Vector3.new(14, 0.7, D / 2 + 17), Color = Color3.fromRGB(50, 50, 58), Material = Enum.Material.DiamondPlate })
	for k = 0, 4 do
		P(fac, { Size = Vector3.new(3, 3, 3), Position = fc + Vector3.new(14, 2.9, D / 2 + 4 + k * 7), Color = Color3.fromRGB(170, 120, 70), Material = Enum.Material.WoodPlanks })
	end
	neonSign(fac, CFrame.new(fc + Vector3.new(0, H - 3, D / 2 + 0.8)) * CFrame.Angles(0, math.rad(180), 0), Vector2.new(34, 5), "WHEELWORKS", GOLD, "โรงงานพลังล้อหนู")
	goldenSeed(city, "factory", fc + Vector3.new(-26, 23.6, -8)) -- up on the catwalk
	-- factory-district tenements flanking the yard
	street(city, CFrame.lookAt(Vector3.new(-120, 0, -300), Vector3.new(0, 0, -330)), 3, rng)
	street(city, CFrame.lookAt(Vector3.new(60, 0, -300), Vector3.new(0, 0, -330)), 3, rng)

	---------------------------------------------------------------- EAST: tower district + parkour scaffold
	local pk = Vector3.new(320, 0, 0)
	local steps = 26
	for i = 1, steps do
		local a = i * 0.55
		local r = 14 + math.sin(i * 0.7) * 2
		local y = 2 + i * 2.6
		local plat = P(city, { Size = Vector3.new(6, 0.8, 6), CFrame = CFrame.new(pk + Vector3.new(math.cos(a) * r, y, math.sin(a) * r)) * CFrame.Angles(0, -a, 0), Color = Color3.fromRGB(60, 62, 72), Material = Enum.Material.DiamondPlate })
		P(city, { Size = Vector3.new(6.1, 0.15, 0.4), CFrame = plat.CFrame * CFrame.new(0, 0.5, -2.9), Color = i % 2 == 0 and PINK or CYAN, Material = NEON, CanCollide = false })
		P(city, { Size = Vector3.new(0.5, y, 0.5), CFrame = CFrame.new(plat.Position - Vector3.new(0, y / 2, 0)), Color = Color3.fromRGB(70, 74, 84), Material = Enum.Material.Metal, CanCollide = false })
	end
	local topY = 2 + (steps + 1) * 2.6
	P(city, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(topY, 5, 5), CFrame = CFrame.new(pk + Vector3.new(0, topY / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(90, 80, 100), Material = Enum.Material.CorrodedMetal })
	local top = P(city, { Size = Vector3.new(16, 1.2, 16), Position = pk + Vector3.new(0, topY, 0), Color = Color3.fromRGB(60, 62, 72), Material = Enum.Material.DiamondPlate })
	local chest = P(city, { Size = Vector3.new(4, 3, 3), Position = top.Position + Vector3.new(0, 2.1, 0), Color = Color3.fromRGB(140, 96, 56), Material = Enum.Material.WoodPlanks })
	P(city, { Size = Vector3.new(4.2, 0.5, 3.2), Position = chest.Position + Vector3.new(0, 1.6, 0), Color = GOLD, Material = NEON, CanCollide = false })
	Build.light(chest, GOLD, 20, 2)
	neonSign(city, CFrame.new(pk + Vector3.new(0, 10, -18)) * CFrame.Angles(0, math.rad(180), 0), Vector2.new(16, 4), "THE SCAFFOLD", Color3.fromRGB(140, 255, 120), "ปาร์กัวขึ้นยอด รับรางวัลวันละครั้ง")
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
	goldenSeed(city, "tower", top.Position + Vector3.new(6, 2.6, 0))
	street(city, CFrame.new(282, 0, -24) * CFrame.Angles(0, math.rad(90), 0), 3, rng, { { "SQUEAK BAR", PINK, "บาร์น้ำเมล็ด" } })
	street(city, CFrame.new(282, 0, 96) * CFrame.Angles(0, math.rad(90), 0), 3, rng, { { "GEAR SHOP", CYAN, "ร้านอะไหล่ล้อ" } })

	---------------------------------------------------------------- SOUTH: river, bridge, tenements across the water
	local rz = 240
	for _, side in ipairs({ -1, 1 }) do
		P(city, { Size = Vector3.new(R * 2, 2, 1.6), Position = Vector3.new(0, 0, rz + side * 9), Color = Color3.fromRGB(96, 84, 110), Material = Enum.Material.Cobblestone })
		for x = -R + 10, R - 10, 12 do
			P(city, { Size = Vector3.new(0.4, 2.6, 0.4), Position = Vector3.new(x, 2.3, rz + side * 9), Color = Color3.fromRGB(40, 36, 44), Material = Enum.Material.Metal, CanCollide = false })
		end
		P(city, { Size = Vector3.new(R * 2, 0.3, 0.3), Position = Vector3.new(0, 3.5, rz + side * 9), Color = Color3.fromRGB(40, 36, 44), Material = Enum.Material.Metal, CanCollide = false })
	end
	-- steel truss bridge
	for i = -7, 7 do
		local y = 3.4 * math.cos(i / 7 * math.pi / 2)
		P(city, { Size = Vector3.new(12, 0.8, 2.6), CFrame = CFrame.new(0, y + 0.4, rz + i * 2.5) * CFrame.Angles(math.rad(-i * 3.6), 0, 0), Color = Color3.fromRGB(64, 66, 76), Material = Enum.Material.DiamondPlate })
	end
	for _, x in ipairs({ -6.2, 6.2 }) do
		for i = -6, 6, 2 do
			local y = 3.4 * math.cos(i / 7 * math.pi / 2)
			P(city, { Size = Vector3.new(0.4, 3, 0.4), Position = Vector3.new(x, y + 2.3, rz + i * 2.5), Color = Color3.fromRGB(140, 62, 48), Material = Enum.Material.Metal, CanCollide = false })
		end
		P(city, { Size = Vector3.new(0.4, 0.4, 36), Position = Vector3.new(x, 6.4, rz), Color = Color3.fromRGB(140, 62, 48), Material = Enum.Material.Metal, CanCollide = false })
	end
	neonSign(city, CFrame.new(0, 11, rz - 17) * CFrame.Angles(0, math.rad(180), 0), Vector2.new(16, 3.6), "SEED BRIDGE", GOLD, "สะพานเมล็ดทอง")
	goldenSeed(city, "bridge", Vector3.new(0, 1.2, rz + 1)) -- under the arch
	local wf = Vector3.new(-R + 8, 0, rz)
	P(city, { Size = Vector3.new(2, 70, 16), Position = wf + Vector3.new(0, 35, 0), Color = Color3.fromRGB(150, 220, 255), Material = Enum.Material.Glass, Transparency = 0.45, CanCollide = false })
	goldenSeed(city, "waterfall", wf + Vector3.new(-3, 2, 0))
	-- tenement blocks lining the far bank (two rows facing the river)
	local tallest, tallH
	local x = -320
	for i = 1, 22 do
		local w = rng:NextInteger(14, 20)
		local floors = rng:NextInteger(3, 7)
		local pos = Vector3.new(x + w / 2, 0, 272)
		if pos.Magnitude < R - 20 then
			local b, h = tenement(city, CFrame.new(pos), floors, w, 16, rng, i % 3 == 1 and { ({ "NOODLE DEN", "LAUNDRY", "CHEESE MART" })[(i // 3) % 3 + 1], ({ PINK, CYAN, GOLD })[(i // 3) % 3 + 1] } or nil)
			if not tallH or h > tallH then tallest, tallH = b, h end
		end
		x += w + 5
	end
	if tallest then goldenSeed(city, "rooftop", tallest.Position + Vector3.new(0, tallH / 2 + 3, 0)) end

	---------------------------------------------------------------- WEST: Seed Street shopping avenue
	local shops = {
		{ "BUBBLE TEA", CYAN, "ชานมฟรี!" }, { "SEED STORE", GOLD, "เมล็ดสด" }, { "PET CLINIC", PINK, "หมอสัตว์" },
	}
	-- north side of the avenue (facing south)
	local ax = -90
	for i = 1, 7 do
		local w = 16
		tenement(city, CFrame.new(ax - w / 2, 0, -18) * CFrame.Angles(0, math.rad(180), 0), rng:NextInteger(2, 5), w, 14, rng, shops[i])
		ax -= w + 6
	end
	-- south side of the avenue (facing north)
	ax = -90
	for i = 1, 7 do
		local w = 16
		tenement(city, CFrame.new(ax - w / 2, 0, 18), rng:NextInteger(2, 5), w, 14, rng, i <= 3 and { ({ "SPARK RADIO", "CHEESE CAFE", "WHEEL GYM" })[i], ({ PINK, GOLD, CYAN })[i] } or nil)
		ax -= w + 6
	end
	-- the free bubble tea counter in front of the first shop
	local counter = P(city, { Size = Vector3.new(10, 3.2, 2.4), Position = Vector3.new(-92, 1.6, -9), Color = Color3.fromRGB(150, 100, 70), Material = Enum.Material.WoodPlanks })
	for k = -1, 1 do
		P(city, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 1, 1), CFrame = CFrame.new(counter.Position + Vector3.new(k * 2.6, 2.4, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(220, 180, 140), Material = Enum.Material.Glass, Transparency = 0.2, CanCollide = false })
	end
	local teaPrompt = prompt(counter, "หยิบชานมไข่มุก", "ร้านชานมฟรี")
	teaPrompt.Triggered:Connect(function(player)
		local bp = player:FindFirstChildOfClass("Backpack")
		local char = player.Character
		if not bp then return end
		if bp:FindFirstChild("ชานมไข่มุก") or (char and char:FindFirstChild("ชานมไข่มุก")) then return end
		makeTea().Parent = bp
	end)
	goldenSeed(city, "teashop", Vector3.new(-262, 1.4, 0)) -- at the far end of Seed Street
	neonSign(city, CFrame.new(-72, 12, 0) * CFrame.Angles(0, math.rad(-90), 0), Vector2.new(20, 4), "SEED STREET", PINK, "ถนนเมล็ดทอง")
	cable(city, Vector3.new(-90, 16, -18), Vector3.new(-90, 16, 18), PINK, 3)
	cable(city, Vector3.new(-112, 16, -18), Vector3.new(-112, 16, 18), CYAN, 3)
	cable(city, Vector3.new(-134, 16, -18), Vector3.new(-134, 16, 18), GOLD, 3)
	for xx = -160, -240, -22 do cable(city, Vector3.new(xx, 16, -18), Vector3.new(xx, 16, 18), ({ PINK, CYAN, GOLD })[(math.abs(xx) // 22) % 3 + 1], 3) end

	-- hero models from the approved concept art
	prop(city, "Hero_04", Vector3.new(-101, 0, -12), 10, 180) -- bubble tea shopfront behind the free counter
	prop(city, "Hero_03", Vector3.new(160, 0, 240), 14, 90) -- second footbridge over the canal
	prop(city, "Hero_02", Vector3.new(250, 0, -60), 30, 0) -- extra scaffold in the tower district
	for xx = -110, -290, -36 do
		prop(city, "Hero_12", Vector3.new(xx, 0, -10), 10, 0)
		prop(city, "Hero_12", Vector3.new(xx - 18, 0, 10), 10, 180)
	end
	for xx = -300, 300, 50 do prop(city, "Hero_12", Vector3.new(xx, 0, 250), 10, 0) end
	LobbyCity.apartment(city)
	---------------------------------------------------------------- dense blocks filling the quadrants between the avenues
	local function blocked(x, z)
		local r = math.sqrt(x * x + z * z)
		if r < 118 or r > 395 then return true end
		if math.abs(x) < 48 or math.abs(z) < 48 then return true end -- avenues
		if math.abs(x) < 95 and z < -250 then return true end -- factory yard
		if (Vector3.new(x, 0, z) - Vector3.new(320, 0, 0)).Magnitude < 80 then return true end -- scaffold tower
		if z > 205 and z < 300 then return true end -- river + riverside row
		if x < -80 and math.abs(z) < 58 then return true end -- seed street
		if (Vector3.new(x, 0, z) - Vector3.new(-110, 0, -88)).Magnitude < 46 then return true end -- spawn apartment
		if (Vector3.new(x, 0, z) - Vector3.new(-60, 0, 60)).Magnitude < 30 then return true end -- manhole
		return false
	end
	local brng = Random.new(99)
	for gx = -390, 390, 52 do
		for gz = -390, 390, 52 do
			local x, z = gx + brng:NextNumber(-3, 3), gz + brng:NextNumber(-3, 3)
			if not blocked(x, z) then
				-- four buildings around a narrow alley, turned a little so the town is not a grid
				local yaw = ((brng:NextNumber() < 0.5) and 0 or 90) + brng:NextNumber(-7, 7)
				cluster(city, Vector3.new(x, 0, z), math.rad(yaw), brng, 0.12)
			end
		end
	end
	LobbyCity.punk(city)
	LobbyCity.ratLair(city, Vector3.new(-60, 0, 60)) -- manhole in the alley between Seed Street and the river
	return city
end

return LobbyCity
