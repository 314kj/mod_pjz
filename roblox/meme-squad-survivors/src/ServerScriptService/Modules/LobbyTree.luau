-- ACORN HOLLOW: the lobby (Pie picked style B, 2026-12-20). A cozy hamster village in the roots of one giant oak.
-- The glowing door in the trunk is the Adventure Gate (walk in = Play menu). Around a round mossy plaza:
-- mushroom Store, acorn Pet house + pen, twig-nest Nursery, stump Ranks podium, seed chest for the daily reward.
-- Props are AI meshes kept in ServerStorage.LobbyProps (made in Studio); parts only for the ground, plaza and trims.
-- Coordinates: X = east, Z = south, ground top at Y = 0, spawn faces -Z (towards the oak).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")

local Build = require(ReplicatedStorage.Shared.Build)
local HamsterBuilder = require(script.Parent.HamsterBuilder)
local MapGallery = require(script.Parent.MapGallery)

local LobbyTree = {}
LobbyTree.RADIUS = 120
LobbyTree.SPAWN = CFrame.lookAt(Vector3.new(0, 3.5, 78), Vector3.new(0, 3.5, 0))
LobbyTree.PEN_CENTER = Vector3.new(66, 0, 14)
LobbyTree.DataService = nil -- set by Main
LobbyTree.onReward = nil -- function(player, text)
LobbyTree.openScreen = nil -- function(player, screenName) set by Main

local C3 = Color3.fromRGB
local MOSS, MOSS_DARK, EARTH = C3(110, 150, 70), C3(84, 122, 56), C3(140, 98, 62)
local CREAM, HONEY, BARK, INK = C3(255, 244, 222), C3(214, 160, 92), C3(96, 64, 40), C3(70, 48, 30)
local LANTERN = C3(255, 196, 120)
local SMOOTH, WOOD, NEON = Enum.Material.SmoothPlastic, Enum.Material.Wood, Enum.Material.Neon

local function P(parent, props)
	local p = Instance.new(props.ClassName or "Part")
	props.ClassName = nil
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = SMOOTH
	p.CanTouch = false
	if props.CanCollide == nil then props.CanCollide = true end
	p.CanQuery = props.CanCollide
	for k, v in pairs(props) do p[k] = v end
	p.Parent = parent
	return p
end
local function disc(parent, pos, h, r, color, mat, extra)
	local props = { Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, r * 2, r * 2), CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = mat or SMOOTH }
	for k, v in pairs(extra or {}) do props[k] = v end
	return P(parent, props)
end
local function light(part, color, range, brightness, shadows)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, brightness, shadows or false
	l.Parent = part
	return l
end
local function prompt(part, action, object, onTrigger)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = action
	pp.ObjectText = object
	pp.MaxActivationDistance = 16
	pp.RequiresLineOfSight = false
	pp.Parent = part
	pp.Triggered:Connect(onTrigger)
	return pp
end
local function open(player, screen)
	if LobbyTree.openScreen then LobbyTree.openScreen(player, screen) end
end
local function bob(inst, amp) inst:SetAttribute("Bob", amp or 0.5) end
local function sign(parent, cf, size, text)
	local board = P(parent, { Size = Vector3.new(size.X, size.Y, 0.6), CFrame = cf, Color = CREAM, Material = WOOD })
	P(parent, { Size = Vector3.new(size.X + 0.8, size.Y + 0.8, 0.4), CFrame = cf * CFrame.new(0, 0, 0.25), Color = BARK, Material = WOOD, CanCollide = false })
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.CanvasSize = Vector2.new(size.X * 40, size.Y * 40)
	sg.LightInfluence = 0.3
	sg.Parent = board
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.Font = string.find(text, "[\128-\255]") and Enum.Font.GothamBold or Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = INK
	t.Parent = sg
	return board
end
local function hamster(parent, def, scale, cf)
	local model, root = HamsterBuilder.build(def, scale, parent, false)
	root.CFrame = cf
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored = true d.CanCollide = false end
	end
	return model
end

-- clone a prop mesh from ServerStorage.LobbyProps, scale it to a height, stand it on the ground facing a point
local function prop(parent, key, height, pos, faceTo, yawExtra)
	local lib = ServerStorage:FindFirstChild("LobbyProps")
	local src = lib and lib:FindFirstChild(key)
	if not src then warn("LobbyTree: missing prop " .. key) return nil end
	local m = src:Clone()
	local ext = m:GetExtentsSize()
	if ext.Y > 0 then m:ScaleTo(m:GetScale() * height / ext.Y) end
	local look = faceTo and CFrame.lookAt(pos, Vector3.new(faceTo.X, pos.Y, faceTo.Z)) or CFrame.new(pos)
	m:PivotTo(look * CFrame.Angles(0, math.rad(yawExtra or 0), 0))
	local cf, size = m:GetBoundingBox()
	m:PivotTo(m:GetPivot() + Vector3.new(0, pos.Y - (cf.Position.Y - size.Y / 2), 0))
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored = true d.CastShadow = true end
	end
	m.Parent = parent
	return m
end

---------------------------------------------------------------- ground: mossy forest floor, a dirt path ring and the round plaza
local function ground(f)
	local rng = Random.new(7)
	disc(f, Vector3.new(0, -6, 0), 12, LobbyTree.RADIUS + 30, MOSS_DARK, Enum.Material.Grass)
	disc(f, Vector3.new(0, 0.05, 0), 0.4, LobbyTree.RADIUS, MOSS, Enum.Material.Grass)
	-- plaza: packed earth with a stone ring and a carved swirl in the middle
	disc(f, Vector3.new(0, 0.2, 0), 0.4, 34, C3(214, 182, 132), SMOOTH)
	disc(f, Vector3.new(0, 0.25, 0), 0.4, 31, C3(226, 196, 148), SMOOTH)
	for i = 0, 23 do
		local a = i / 24 * math.pi * 2
		P(f, { Size = Vector3.new(7.5, 0.7, 3.4), CFrame = CFrame.new(math.cos(a) * 32.5, 0.45, math.sin(a) * 32.5) * CFrame.Angles(0, -a + math.pi / 2, 0), Color = C3(176, 166, 150):Lerp(C3(150, 140, 126), rng:NextNumber()), Material = Enum.Material.Slate })
	end
	-- a soft carved leaf ring in the middle instead of a target
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		local leaf = P(f, { Size = Vector3.new(7, 0.2, 3.2), CFrame = CFrame.new(math.cos(a) * 11, 0.48, math.sin(a) * 11) * CFrame.Angles(0, -a, 0), Color = C3(206, 172, 122), CanCollide = false })
		local m = Instance.new("SpecialMesh") m.MeshType = Enum.MeshType.Sphere m.Parent = leaf
	end
	-- dirt paths from the plaza to each place (and south to the spawn)
	for _, tgt in ipairs({ Vector3.new(0, 0, -62), Vector3.new(-56, 0, -26), Vector3.new(56, 0, -30), Vector3.new(-58, 0, 24), Vector3.new(36, 0, 50), Vector3.new(-34, 0, 54), Vector3.new(0, 0, 84), Vector3.new(-84, 0, 0) }) do
		local dir = Vector3.new(tgt.X, 0, tgt.Z).Unit
		local from = dir * 32
		local len = (tgt - from).Magnitude
		P(f, { Size = Vector3.new(10, 0.3, len), CFrame = CFrame.lookAt(from:Lerp(tgt, 0.5) + Vector3.new(0, 0.18, 0), tgt + Vector3.new(0, 0.18, 0)), Color = C3(190, 150, 104), Material = SMOOTH })
	end
	-- the village edge: a hedge ring you can see plus an invisible wall so nobody walks off and falls
	local R = LobbyTree.RADIUS - 4
	for i = 0, 47 do
		local a = i / 48 * math.pi * 2
		local seg = 2 * math.pi * R / 48 + 1
		P(f, { Name = "EdgeWall", Size = Vector3.new(seg, 60, 2), CFrame = CFrame.new(math.cos(a) * R, 30, math.sin(a) * R) * CFrame.Angles(0, -a + math.pi / 2, 0), Transparency = 1, CanCollide = true, CastShadow = false })
		local hedge = P(f, { Size = Vector3.new(seg * 1.3, 7 + (i % 3), 8), CFrame = CFrame.new(math.cos(a) * (R + 2), 2.5, math.sin(a) * (R + 2)) * CFrame.Angles(0, -a + math.pi / 2, 0), Color = (i % 2 == 0) and MOSS_DARK or C3(96, 136, 62), CanCollide = false })
		local m = Instance.new("SpecialMesh") m.MeshType = Enum.MeshType.Sphere m.Parent = hedge
	end
	-- fallen leaves and pebbles
	local leafCols = { C3(220, 140, 60), C3(200, 100, 50), C3(232, 180, 80), C3(150, 170, 70) }
	for i = 1, 90 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(36, LobbyTree.RADIUS - 6)
		P(f, { Size = Vector3.new(rng:NextNumber(1.4, 2.6), 0.15, rng:NextNumber(0.8, 1.4)), CFrame = CFrame.new(math.cos(a) * r, 0.32, math.sin(a) * r) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), Color = leafCols[i % 4 + 1], CanCollide = false })
	end
end

---------------------------------------------------------------- the great oak and its glowing Adventure Gate
local function oak(f)
	prop(f, "oak", 150, Vector3.new(0, 0, -96), Vector3.new(0, 0, 0))
	-- warm glow spilling out of the door + the walk-in trigger
	local glow = P(f, { Size = Vector3.one, Position = Vector3.new(0, 10, -58), Transparency = 1, CanCollide = false })
	light(glow, LANTERN, 40, 2.5, true)
	local pad = P(f, { Name = "StartPad", Size = Vector3.new(22, 1, 10), Position = Vector3.new(0, 0.9, -60), Color = C3(255, 214, 140), Material = NEON, Transparency = 0.55, CanCollide = false, CastShadow = false })
	pad.CanTouch = true
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(C3(255, 236, 170), C3(255, 190, 110))
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.3, 0.8), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(1.5, 3)
	pe.Rate = 12
	pe.Speed = NumberRange.new(1, 3)
	pe.SpreadAngle = Vector2.new(60, 60)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Parent = pad
	local cooldown = {}
	pad.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if player and os.clock() - (cooldown[player] or 0) > 4 then
			cooldown[player] = os.clock()
			open(player, "Play")
		end
	end)
	sign(f, CFrame.lookAt(Vector3.new(0, 13, -54), Vector3.new(0, 13, 40)), Vector2.new(22, 5), "ประตูผจญภัย  ▶  ACT 1-4") -- front face looks at the plaza
	for _, x in ipairs({ -11.5, 11.5 }) do P(f, { Size = Vector3.new(1.2, 13, 1.2), Position = Vector3.new(x, 6.5, -54.4), Color = BARK, Material = WOOD }) end
end

---------------------------------------------------------------- the shops / stations around the plaza
local function stations(f)
	local centre = Vector3.new(0, 0, 0)
	-- STORE: the red mushroom house
	local shop = prop(f, "shroom", 40, Vector3.new(-60, 0, -30), centre)
	local shopDoor = P(f, { Size = Vector3.new(8, 10, 2), Position = Vector3.new(-50, 5, -24), Transparency = 1, CanCollide = false })
	prompt(shopDoor, "เปิดร้านค้า", "ร้านเห็ด", function(player) open(player, "Store") end)
	sign(f, CFrame.lookAt(Vector3.new(-44, 4, -18), Vector3.new(0, 4, 0)), Vector2.new(9, 3), "ร้านค้า")
	hamster(f, { name = "Shopkeeper", fur = C3(220, 150, 90), belly = C3(255, 230, 200), outfit = { "apron" } }, 0.9, CFrame.lookAt(Vector3.new(-42, 1.8, -26), Vector3.new(0, 1.8, 0)))
	-- PETS: the acorn house, with the pet pen beside it (PenService draws the pen at PEN_CENTER)
	prop(f, "acorn", 42, Vector3.new(58, 0, -34), centre)
	local petDoor = P(f, { Size = Vector3.new(8, 10, 2), Position = Vector3.new(48, 5, -27), Transparency = 1, CanCollide = false })
	prompt(petDoor, "เปิดสัตว์เลี้ยง", "บ้านลูกโอ๊ก", function(player) open(player, "Pets") end)
	sign(f, CFrame.lookAt(Vector3.new(42, 4, -20), Vector3.new(0, 4, 0)), Vector2.new(9, 3), "สัตว์เลี้ยง")
	hamster(f, { name = "Pet Keeper", fur = C3(250, 220, 170), belly = CREAM, outfit = { "bib" } }, 0.9, CFrame.lookAt(Vector3.new(40, 1.8, -30), Vector3.new(0, 1.8, 0)))
	-- NURSERY: a big twig nest with three pastel eggs
	prop(f, "nest", 12, Vector3.new(-60, 0, 24), centre)
	for k, col in ipairs({ C3(200, 235, 255), C3(255, 220, 240), C3(255, 245, 190) }) do
		local egg = P(f, { Size = Vector3.new(4.5, 5.8, 4.5), Position = Vector3.new(-60 + (k - 2) * 5, 8, 24 + (k % 2) * 2), Color = col, CanCollide = false })
		local m = Instance.new("SpecialMesh") m.MeshType = Enum.MeshType.Sphere m.Parent = egg
		bob(egg, 0.3)
	end
	local nestPad = P(f, { Size = Vector3.new(14, 8, 14), Position = Vector3.new(-60, 4, 24), Transparency = 1, CanCollide = false })
	prompt(nestPad, "เปิดอนุบาล", "รังอนุบาล", function(player) open(player, "Nursery") end)
	sign(f, CFrame.lookAt(Vector3.new(-44, 4, 18), Vector3.new(0, 4, 0)), Vector2.new(9, 3), "อนุบาล")
	-- RANKS: a wide stump with a gold / silver / bronze podium
	prop(f, "stump", 9, Vector3.new(-36, 0, 56), centre)
	for k, st in ipairs({ { 0, 4, C3(255, 205, 60) }, { -4.8, 2.6, C3(210, 215, 225) }, { 4.8, 1.6, C3(215, 140, 80) } }) do
		local base = CFrame.lookAt(Vector3.new(-36, 9, 56), Vector3.new(0, 9, 0)) * CFrame.new(st[1], st[2] / 2, 0)
		P(f, { Size = Vector3.new(4.4, st[2], 4.4), CFrame = base, Color = CREAM })
		P(f, { Size = Vector3.new(4.6, 0.4, 4.6), CFrame = base * CFrame.new(0, st[2] / 2, 0), Color = st[3] })
		local statue = hamster(f, { name = "Champion " .. k, fur = st[3], belly = st[3]:Lerp(Color3.new(1, 1, 1), 0.4), outfit = k == 1 and { "crown", "cape" } or { "bib" } }, 0.9, base * CFrame.new(0, st[2] / 2 + 1.8, 0))
		for _, d in ipairs(statue:GetDescendants()) do if d:IsA("BasePart") then d.Material = Enum.Material.Metal end end
	end
	local rankPad = P(f, { Size = Vector3.new(16, 10, 16), Position = Vector3.new(-36, 5, 56), Transparency = 1, CanCollide = false })
	prompt(rankPad, "ดูอันดับ", "ตอไม้อันดับ", function(player) open(player, "Ranks") end)
	-- DAILY: the seed treasure chest
	local chest = prop(f, "chest", 8, Vector3.new(38, 0, 52), centre)
	local chestPad = P(f, { Size = Vector3.new(10, 8, 10), Position = Vector3.new(38, 4, 52), Transparency = 1, CanCollide = false })
	light(chestPad, C3(255, 214, 120), 16, 1.2)
	prompt(chestPad, "รับรางวัลรายวัน", "หีบเมล็ด", function(player) open(player, "Daily") end)
	sign(f, CFrame.lookAt(Vector3.new(30, 4, 44), Vector3.new(0, 4, 0)), Vector2.new(10, 3), "รางวัลรายวัน")
end

---------------------------------------------------------------- dressing: lanterns, glowing mushrooms, bridges, fences
local function dressing(f)
	local rng = Random.new(11)
	local greens = { C3(96, 150, 66), C3(120, 170, 80), C3(78, 130, 58) }
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2 + math.pi / 8
		local pos = Vector3.new(math.cos(a) * 38, 0, math.sin(a) * 38)
		local lan = prop(f, "lantern", 14, pos, Vector3.new(0, 0, 0))
		local g = P(f, { Size = Vector3.one, Position = pos + Vector3.new(0, 11, 0), Transparency = 1, CanCollide = false })
		light(g, LANTERN, 26, 1.4)
	end
	for i = 1, 26 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(66, 108)
		local pos = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		if pos.Z > -60 and pos.Z < 70 and not (pos.X < -74 and math.abs(pos.Z) < 54) then -- keep the map gallery clear
			prop(f, "minishroom", rng:NextNumber(4, 7), pos, nil, rng:NextNumber(0, 360))
			local g = P(f, { Size = Vector3.one, Position = pos + Vector3.new(0, 3, 0), Transparency = 1, CanCollide = false })
			light(g, C3(255, 230, 170), 12, 0.8)
		end
	end
	for _, v in ipairs({ { 0, 100, 0 } }) do
		prop(f, "bridge", 7, Vector3.new(v[1], 0, v[2]), nil, v[3])
	end
	-- bushes hugging the houses so the village feels lived in
	for _, v in ipairs({ { -70, -46 }, { -44, -44 }, { 74, -16 }, { 72, -50 }, { 42, -48 }, { -48, 40 }, { -52, 68 }, { 54, 64 }, { 20, -66 }, { -20, -66 } }) do
		local sz = rng:NextNumber(7, 12)
		local b = P(f, { Size = Vector3.new(sz * 1.3, sz, sz * 1.3), Position = Vector3.new(v[1], sz * 0.35, v[2]), Color = greens[(#tostring(v[1]) % 3) + 1], CanCollide = false })
		local m = Instance.new("SpecialMesh") m.MeshType = Enum.MeshType.Sphere m.Parent = b
	end
	for _, v in ipairs({ { 26, 88, 0 }, { -26, 88, 0 }, { 90, -10, 90 } }) do -- (the west fence went: it stood in front of the Map Gallery)
		prop(f, "fence", 6, Vector3.new(v[1], 0, v[2]), nil, v[3])
	end
	-- round forest trees behind and beside the village (none in front of the spawn view)
	for i = 0, 17 do
		local a = math.pi + i / 17 * math.pi -- the back half only
		local pos = Vector3.new(math.cos(a) * (150 + (i % 3) * 18), 0, math.sin(a) * (130 + (i % 2) * 20))
		if true then
			local h = rng:NextNumber(40, 70)
			disc(f, pos + Vector3.new(0, h / 2, 0), h, 4, BARK, WOOD)
			local crown = P(f, { Size = Vector3.new(44, 34, 44), Position = pos + Vector3.new(0, h + 10, 0), Color = greens[i % 3 + 1], CanCollide = false })
			local m = Instance.new("SpecialMesh") m.MeshType = Enum.MeshType.Sphere m.Parent = crown
		end
	end
end

---------------------------------------------------------------- sky + light: golden late afternoon under the oak
function LobbyTree.lighting()
	local L = game:GetService("Lighting")
	L.ClockTime = 16.8
	L.GeographicLatitude = 35
	L.Brightness = 2.2
	L.Ambient = C3(120, 104, 86)
	L.OutdoorAmbient = C3(150, 132, 108)
	L.ColorShift_Top = C3(255, 226, 180)
	L.ExposureCompensation = 0
	L.EnvironmentDiffuseScale = 1
	L.EnvironmentSpecularScale = 0.5
	local atm = L:FindFirstChild("SparkSky") or Instance.new("Atmosphere")
	atm.Name = "SparkSky"
	atm.Density, atm.Offset, atm.Glare, atm.Haze = 0.35, 0.1, 0.6, 1.6
	atm.Color, atm.Decay = C3(255, 220, 170), C3(220, 150, 90)
	atm.Parent = L
	local bloom = L:FindFirstChild("SparkBloom") or Instance.new("BloomEffect")
	bloom.Name = "SparkBloom"
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.4, 24, 1.3
	bloom.Parent = L
	local rays = L:FindFirstChild("LobbyRays") or Instance.new("SunRaysEffect")
	rays.Name = "LobbyRays"
	rays.Intensity, rays.Spread = 0.08, 0.7
	rays.Parent = L
	workspace.Terrain:Clear()
end

function LobbyTree.build(f)
	local world = Instance.new("Folder")
	world.Name = "AcornHollow"
	world.Parent = f
	ground(world)
	oak(world)
	stations(world)
	dressing(world)
	MapGallery.build(world, function(player, mapId) open(player, "MapCard:" .. mapId) end)
	LobbyTree.lighting()
	return world
end

return LobbyTree
