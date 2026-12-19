-- WHEELHOUSE ISLAND: the lobby. A small floating meadow at sunrise above a sea of clouds.
-- A giant golden hamster wheel stands at the north cliff edge: walk the jetty into it to start a run
-- (every run is another spin of the wheel). Four round huts around the path: Pets, Store, Nursery, Ranks.
-- Built only from primitives. Everything is visible from spawn (spawn -> wheel ~110 studs, ~6 s of walking).
-- Coordinates: X = east, Z = south, island top at Y = 0, spawn faces -Z (towards the wheel).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Build = require(ReplicatedStorage.Shared.Build)
local Meta = require(ReplicatedStorage.Shared.Meta)
local Enemies = require(ReplicatedStorage.Shared.Enemies)
local HamsterBuilder = require(script.Parent.HamsterBuilder)

local LobbyWorld = {}
LobbyWorld.RADIUS = 90
LobbyWorld.SPAWN = CFrame.lookAt(Vector3.new(0, 3.5, 58), Vector3.new(0, 3.5, 0))
LobbyWorld.DataService = nil -- set by Main
LobbyWorld.onReward = nil -- function(player, text)
LobbyWorld.openScreen = nil -- function(player, screenName) set by Main

local C3 = Color3.fromRGB
local GRASS, GRASS_DARK = C3(126, 200, 104), C3(92, 168, 86)
local EARTH, EARTH_DARK = C3(150, 105, 75), C3(112, 76, 56)
local CREAM, HONEY, SUN = C3(255, 244, 222), C3(214, 160, 92), C3(255, 200, 40)
local TEAL, CORAL, PINK = C3(60, 220, 200), C3(255, 120, 90), C3(255, 170, 190)
local SAND, INK = C3(240, 220, 170), C3(70, 48, 30)
local SMOOTH, WOOD, NEON = Enum.Material.SmoothPlastic, Enum.Material.Wood, Enum.Material.Neon

-- parts here cast shadows (Build.part turns them off, which made the old lobby look flat)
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
-- vertical cylinder: centre position, height, radius
local function cyl(parent, pos, h, r, color, mat, extra)
	local props = { Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, r * 2, r * 2), CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = mat or SMOOTH }
	for k, v in pairs(extra or {}) do props[k] = v end
	return P(parent, props)
end
-- a Ball part is always a perfect sphere (it uses the smallest axis), so squashed shapes
-- (eggs, clouds, bushes) are blocks with a sphere mesh instead
local function ball(parent, pos, size, color, mat, extra)
	local v = typeof(size) == "Vector3" and size or Vector3.one * size
	local uniform = math.abs(v.X - v.Y) < 0.01 and math.abs(v.Y - v.Z) < 0.01
	local props = { Shape = uniform and Enum.PartType.Ball or Enum.PartType.Block, Size = v, Position = pos, Color = color, Material = mat or SMOOTH }
	for k, val in pairs(extra or {}) do props[k] = val end
	local p = P(parent, props)
	if not uniform then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	end
	return p
end
local function sign(parent, cf, size, text, sub, bg, fg)
	local board = P(parent, { Size = Vector3.new(size.X, size.Y, 0.6), CFrame = cf, Color = bg or CREAM, Material = WOOD })
	P(parent, { Size = Vector3.new(size.X + 0.6, size.Y + 0.6, 0.4), CFrame = cf * CFrame.new(0, 0, 0.2), Color = HONEY, Material = WOOD, CanCollide = false })
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.CanvasSize = Vector2.new(size.X * 40, size.Y * 40)
	sg.LightInfluence = 0.4
	sg.Parent = board
	local t = Instance.new("TextLabel")
	t.Size = sub and UDim2.fromScale(1, 0.62) or UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.Font = string.find(text, "[\128-\255]") and Enum.Font.GothamBold or Enum.Font.FredokaOne -- display fonts have no Thai glyphs
	t.TextScaled = true
	t.TextColor3 = fg or INK
	t.Parent = sg
	if sub then
		local s = t:Clone()
		s.Size = UDim2.fromScale(1, 0.34)
		s.Position = UDim2.fromScale(0, 0.64)
		s.Text = sub
		s.Font = Enum.Font.GothamBold
		s.TextColor3 = (fg or INK):Lerp(Color3.new(1, 1, 1), 0.25)
		s.Parent = sg
	end
	return board
end
local function prompt(part, action, object, onTrigger)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = action
	pp.ObjectText = object
	pp.MaxActivationDistance = 14
	pp.RequiresLineOfSight = false
	pp.Parent = part
	pp.Triggered:Connect(onTrigger)
	return pp
end
local function open(player, screen)
	if LobbyWorld.openScreen then LobbyWorld.openScreen(player, screen) end
end
-- the client spins / bobs anything with these attributes (no server replication cost)
local function spin(inst, degPerSec, axis) inst:SetAttribute("Spin", degPerSec) inst:SetAttribute("SpinAxis", axis or "Y") end
local function bob(inst, amp) inst:SetAttribute("Bob", amp or 0.5) end
local function hamster(parent, def, scale, cf)
	local model, root = HamsterBuilder.build(def, scale, parent, false)
	root.CFrame = cf
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored = true d.CanCollide = false end
	end
	return model
end

---------------------------------------------------------------- the island itself
local function island(f)
	-- grass top: a darker rim ring, the lighter meadow, and three low mounds so it is not a flat disc
	cyl(f, Vector3.new(0, -2, 0), 4, 90, GRASS_DARK, SMOOTH)
	cyl(f, Vector3.new(0, -1.95, 0), 4, 84, GRASS, SMOOTH)
	local prng = Random.new(5)
	for i = 1, 14 do
		local a, r = prng:NextNumber(0, math.pi * 2), prng:NextNumber(20, 74)
		cyl(f, Vector3.new(math.cos(a) * r, 0.02, math.sin(a) * r), 0.1, prng:NextNumber(4, 9), GRASS:Lerp(GRASS_DARK, prng:NextNumber(0.3, 0.7)), SMOOTH, { CanCollide = false })
	end
	-- rock chunks along the rim
	for i = 1, 16 do
		local a = i / 16 * math.pi * 2 + prng:NextNumber(-0.1, 0.1)
		if math.abs(math.cos(a)) > 0.3 or math.sin(a) > 0 then
			P(f, { Size = Vector3.new(prng:NextNumber(3, 6), prng:NextNumber(2, 4), prng:NextNumber(3, 5)), CFrame = CFrame.new(math.cos(a) * 86, 0.6, math.sin(a) * 86) * CFrame.Angles(prng:NextNumber(-0.3, 0.3), a, prng:NextNumber(-0.3, 0.3)), Color = C3(170, 160, 150), Material = Enum.Material.Slate })
		end
	end
	for _, m in ipairs({ { -40, 52, 13 }, { 46, 58, 11 }, { -66, 10, 9 } }) do
		cyl(f, Vector3.new(m[1], -0.9, m[2]), 3, m[3], GRASS, SMOOTH)
	end
	-- earth underside: three tapering tiers, each pushed off-centre so it does not read as a stack of coins
	cyl(f, Vector3.new(3, -11, 2), 14, 80, EARTH, Enum.Material.Ground, { CanCollide = false })
	cyl(f, Vector3.new(-5, -26, -4), 16, 58, EARTH_DARK, Enum.Material.Ground, { CanCollide = false })
	cyl(f, Vector3.new(4, -44, 3), 22, 32, EARTH, Enum.Material.Ground, { CanCollide = false })
	-- rock teeth hanging down around the rim + dangling roots
	local rng = Random.new(3)
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local r = rng:NextNumber(58, 72)
		local h = rng:NextNumber(14, 24)
		P(f, { ClassName = "WedgePart", Size = Vector3.new(10, h, 8), CFrame = CFrame.new(math.cos(a) * r, -18 - h / 2, math.sin(a) * r) * CFrame.Angles(math.rad(180), a, 0), Color = EARTH_DARK, Material = Enum.Material.Slate, CanCollide = false })
	end
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2 + 0.4
		local len = rng:NextNumber(10, 20)
		P(f, { Size = Vector3.new(0.6, len, 0.6), CFrame = CFrame.new(math.cos(a) * 77, -16 - len / 2, math.sin(a) * 77) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), 0, rng:NextNumber(-0.2, 0.2)), Color = C3(120, 84, 56), Material = WOOD, CanCollide = false })
	end
end

---------------------------------------------------------------- sand paths + lantern posts (one per arena map)
local function paths(f)
	P(f, { Size = Vector3.new(12, 0.26, 113), Position = Vector3.new(0, 0.1, 4), Color = C3(176, 160, 130), Material = Enum.Material.Cobblestone })
	P(f, { Size = Vector3.new(10, 0.3, 112), Position = Vector3.new(0, 0.12, 4), Color = SAND, Material = Enum.Material.Sand })
	for _, b in ipairs({ { -24, 16 }, { 24, 16 }, { -30, -26 }, { 30, -26 } }) do
		local from, to = Vector3.new(0, 0.11, b[2]), Vector3.new(b[1], 0.11, b[2])
		local mid = (from + to) / 2
		P(f, { Size = Vector3.new(7, 0.28, (to - from).Magnitude), CFrame = CFrame.lookAt(mid, to), Color = SAND, Material = Enum.Material.Sand })
	end
	-- little footprints walking to the wheel
	for i = 0, 9 do
		local z = 40 - i * 9
		for _, s in ipairs({ -1, 1 }) do
			cyl(f, Vector3.new(s * 1.1 + (i % 2) * 0.4, 0.3, z + (s > 0 and 2 or 0)), 0.06, 0.45, C3(196, 170, 120), SMOOTH, { CanCollide = false })
		end
	end
	-- ten lantern posts, glowing in the colour of each arena map
	for i, m in ipairs(Meta.Maps) do
		local side = (i % 2 == 0) and 1 or -1
		local z = 44 - math.floor((i - 1) / 2) * 20
		local base = Vector3.new(side * 8.5, 0, z)
		P(f, { Size = Vector3.new(0.8, 7, 0.8), Position = base + Vector3.new(0, 3.5, 0), Color = HONEY, Material = WOOD })
		P(f, { Size = Vector3.new(2.4, 0.4, 0.4), Position = base + Vector3.new(-side * 0.9, 7, 0), Color = HONEY, Material = WOOD, CanCollide = false })
		local lamp = P(f, { Size = Vector3.new(1.2, 1.6, 1.2), Position = base + Vector3.new(-side * 1.8, 6, 0), Color = C3(255, 190, 90), Material = NEON, CanCollide = false, CastShadow = false })
		P(f, { Size = Vector3.new(1.6, 0.3, 1.6), Position = base + Vector3.new(-side * 1.8, 5.1, 0), Color = INK, Material = SMOOTH, CanCollide = false })
		Build.light(lamp, C3(255, 190, 90), 14, 0.9)
		P(f, { Size = Vector3.new(0.1, 1.2, 0.9), Position = base + Vector3.new(0, 5, 0), Color = m.accent, Material = Enum.Material.Fabric, CanCollide = false }) -- a little flag in each arena's colour
		cyl(f, base + Vector3.new(-side * 1.8, 7.1, 0), 0.4, 0.9, CREAM, SMOOTH, { CanCollide = false })
	end
end

---------------------------------------------------------------- THE WHEEL: start a run
local WHEEL_C = Vector3.new(0, 30, -82)
local function wheel(f)
	local W = Instance.new("Model")
	W.Name = "RunWheel"
	local R, segs = 28, 24
	local center = CFrame.new(WHEEL_C)
	local hub = P(W, { Name = "Hub", Size = Vector3.one, CFrame = center, Transparency = 1, CanCollide = false })
	W.PrimaryPart = hub
	local segLen = 2 * math.pi * R / segs + 0.25
	for _, z in ipairs({ 6, -6 }) do
		for i = 1, segs do
			local a = i / segs * math.pi * 2
			P(W, { Size = Vector3.new(segLen, 2.2, 2.2), CFrame = center * CFrame.new(0, 0, z) * CFrame.Angles(0, 0, a) * CFrame.new(0, R, 0), Color = C3(226, 172, 52), Material = Enum.Material.Metal, CanCollide = false })
		end
	end
	for i = 1, segs do
		local a = (i + 0.5) / segs * math.pi * 2
		P(W, { Size = Vector3.new(3, 0.7, 12), CFrame = center * CFrame.Angles(0, 0, a) * CFrame.new(0, R - 0.6, 0), Color = HONEY, Material = WOOD, CanCollide = false })
	end
	-- spokes + hub on the back rim only, so the portal reads clearly from the front
	for i = 1, 6 do
		P(W, { Size = Vector3.new(1.5, R * 2 - 2, 1.5), CFrame = center * CFrame.new(0, 0, -6.6) * CFrame.Angles(0, 0, i / 6 * math.pi), Color = CREAM, Material = SMOOTH, CanCollide = false })
	end
	ball(W, WHEEL_C + Vector3.new(0, 0, -7.4), Vector3.new(8, 8, 3), CORAL, SMOOTH, { CanCollide = false })
	-- the portal: a soft teal disc, a brighter inner ring and seed sparks drifting in
	local portal = P(W, { Name = "Portal", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 46, 46), CFrame = center * CFrame.Angles(0, math.rad(90), 0), Color = TEAL, Material = NEON, Transparency = 0.35, CanCollide = false, CastShadow = false })
	P(W, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 30, 30), CFrame = center * CFrame.new(0, 0, 0.1) * CFrame.Angles(0, math.rad(90), 0), Color = C3(120, 240, 225), Material = NEON, Transparency = 0.7, CanCollide = false, CastShadow = false })
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(C3(255, 240, 160), TEAL)
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.2, 0.9), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(1.5, 2.5)
	pe.Rate = 14
	pe.Speed = NumberRange.new(2, 5)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Parent = portal
	Build.light(portal, TEAL, 40, 1.5)
	spin(W, 8, "Z")
	W.Parent = f
	-- stone plinth under the wheel, and chunky wood A-frame legs with gold caps holding the rim
	cyl(f, Vector3.new(0, 0.8, -80), 1.6, 26, C3(196, 186, 170), Enum.Material.Cobblestone)
	cyl(f, Vector3.new(0, 1.7, -82), 0.4, 20, HONEY, WOOD)
	for _, x in ipairs({ -1, 1 }) do
		for _, dz in ipairs({ -6, 6 }) do
			local foot = Vector3.new(x * 36, 1.6, -82 + dz * 1.6)
			local top = Vector3.new(x * 29.5, 31, -82 + dz * 0.4)
			P(f, { Size = Vector3.new(3.4, (top - foot).Magnitude, 3.4), CFrame = CFrame.lookAt((foot + top) / 2, top) * CFrame.Angles(math.rad(90), 0, 0), Color = HONEY:Lerp(INK, 0.15), Material = WOOD })
		end
		ball(f, Vector3.new(x * 29.5, 31.5, -82), 5.5, SUN, Enum.Material.Metal, { CanCollide = false })
	end
	-- plank jetty from the path into the wheel
	for k = 0, 12 do
		P(f, { Size = Vector3.new(12, 0.6, 1.8), Position = Vector3.new(0, k >= 2 and 1.95 or 0.35 + k * 0.7, -50 - k * 2.05), Orientation = Vector3.new(0, (k % 3 - 1) * 1.2, 0), Color = (k % 2 == 0) and HONEY or HONEY:Lerp(INK, 0.12), Material = WOOD })
	end
	for _, x in ipairs({ -6.4, 6.4 }) do
		for k = 0, 3 do
			P(f, { Size = Vector3.new(0.7, 3, 0.7), Position = Vector3.new(x, 1.5, -51 - k * 8), Color = HONEY, Material = WOOD })
		end
		P(f, { Size = Vector3.new(0.4, 0.4, 25), Position = Vector3.new(x, 3, -63), Color = HONEY, Material = WOOD, CanCollide = false })
	end
	-- walking onto the end of the jetty opens the Play menu
	local pad = P(f, { Name = "StartPad", Size = Vector3.new(12, 0.4, 6), Position = Vector3.new(0, 2.4, -73), Color = TEAL, Material = NEON, Transparency = 0.5, CanCollide = false, CanTouch = true, CastShadow = false })
	local cooldown = {}
	pad.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if player and os.clock() - (cooldown[player] or 0) > 4 then
			cooldown[player] = os.clock()
			open(player, "Play")
		end
	end)
	sign(f, CFrame.new(0, 10, -46) * CFrame.Angles(0, math.rad(180), 0), Vector2.new(26, 7), "PLAY ▶", "เดินเข้าวงล้อเพื่อเริ่มรอบ", SUN, INK)
	for _, x in ipairs({ -11, 11 }) do P(f, { Size = Vector3.new(1.2, 10, 1.2), Position = Vector3.new(x, 5, -46.6), Color = HONEY, Material = WOOD }) end
end

---------------------------------------------------------------- stations: one round hut kit, an oversized rooftop icon each
local function hut(f, name, pos, roofColor, title, sub, screen, vendor)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = f
	local face = CFrame.lookAt(pos, Vector3.new(0, 0, pos.Z)) -- door faces the path
	local tilt = CFrame.Angles(math.rad((#name % 3) - 1) * 1.5, 0, math.rad((#name % 2) * 2 - 1) * 1.2)
	local base = CFrame.new(pos) * (face - face.Position) * tilt
	-- walls, a stepped cap roof, a round door
	P(m, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(9, 18, 18), CFrame = base * CFrame.new(0, 4.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = C3(255, 241, 214), Material = SMOOTH })
	P(m, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 18.8, 18.8), CFrame = base * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = C3(176, 168, 156), Material = Enum.Material.Cobblestone })
	for _, side in ipairs({ -1, 1 }) do
		local wcf = base * CFrame.Angles(0, side * math.rad(48), 0) * CFrame.new(0, 4.6, -8.95)
		P(m, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 4.2, 4.2), CFrame = wcf * CFrame.Angles(0, math.rad(90), 0), Color = HONEY, Material = WOOD, CanCollide = false })
		local pane = P(m, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 3.2, 3.2), CFrame = wcf * CFrame.new(0, 0, -0.05) * CFrame.Angles(0, math.rad(90), 0), Color = C3(255, 196, 110), Material = NEON, Transparency = 0.25, CanCollide = false, CastShadow = false })
	end
	P(m, { Size = Vector3.new(2.2, 6, 2.2), CFrame = base * CFrame.new(5, 13, 4), Color = C3(176, 168, 156), Material = Enum.Material.Cobblestone, CanCollide = false })
	P(m, { Size = Vector3.new(2.8, 0.6, 2.8), CFrame = base * CFrame.new(5, 16.2, 4), Color = INK, Material = SMOOTH, CanCollide = false })
	for k, r in ipairs({ 11, 8, 4.2 }) do
		P(m, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.6, r * 2, r * 2), CFrame = base * CFrame.new(0, 9 + k * 2.4 - 1, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = roofColor:Lerp(INK, (k - 1) * 0.1), Material = SMOOTH, CanCollide = k == 1 })
	end
	local door = P(m, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 6, 6), CFrame = base * CFrame.new(0, 3, -8.8) * CFrame.Angles(0, math.rad(90), 0), Color = INK, Material = WOOD, CanCollide = false })
	P(m, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 6.8, 6.8), CFrame = base * CFrame.new(0, 3, -8.7) * CFrame.Angles(0, math.rad(90), 0), Color = HONEY, Material = WOOD, CanCollide = false })
	sign(m, base * CFrame.new(0, 7.6, -9.7), Vector2.new(10, 2.8), title, nil, roofColor:Lerp(CREAM, 0.55), INK)
	-- the vendor hamster out front + the prompt
	if vendor then hamster(m, vendor, 0.9, base * CFrame.new(7, 1.8, -11) * CFrame.Angles(0, math.rad(-25), 0)) end
	prompt(door, "เปิด " .. sub, title, function(player) open(player, screen) end)
	return m, base
end

local function stations(f)
	local chonk = Enemies.Types.Chonk
	-- PETS: a giant spotted egg on the roof
	local _, pb = hut(f, "PetsHut", Vector3.new(-34, 0, 16), TEAL, "PETS", "สัตว์เลี้ยง", "Pets", { name = "Pet Keeper", fur = C3(250, 220, 170), belly = CREAM, outfit = { "bib" } })
	local egg = ball(f, (pb * CFrame.new(0, 19, 0)).Position, Vector3.new(6, 7.5, 6), CREAM, SMOOTH, { CanCollide = false })
	for k = 1, 3 do ball(f, egg.Position + Vector3.new(math.cos(k * 2.1) * 2.6, k - 1.5, math.sin(k * 2.1) * 2.6), 1.6, TEAL, SMOOTH, { CanCollide = false }) end
	bob(egg, 0.5)
	-- STORE: a fat seed sack with a coin, and a tiny hamster running a mini wheel next to the hut
	local _, sb = hut(f, "StoreHut", Vector3.new(34, 0, 16), CORAL, "STORE", "ร้านค้า", "Store", { name = "Shopkeeper", fur = C3(220, 150, 90), belly = C3(255, 230, 200), outfit = { "apron" } })
	local sackPos = (sb * CFrame.new(0, 18.5, 0)).Position
	cyl(f, sackPos, 5, 3, C3(210, 180, 130), Enum.Material.Fabric, { CanCollide = false })
	ball(f, sackPos + Vector3.new(0, 3, 0), Vector3.new(5, 3, 5), C3(210, 180, 130), Enum.Material.Fabric, { CanCollide = false })
	local coin = P(f, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 4, 4), CFrame = CFrame.new(sackPos + Vector3.new(0, 0.5, -3.2)) * CFrame.Angles(0, math.rad(90), 0), Color = SUN, Material = NEON, CanCollide = false })
	spin(coin, 60, "Y")
	local mini = Instance.new("Model")
	mini.Name = "MiniWheel"
	local mc = (sb * CFrame.new(-11, 4, -5)).Position
	local mhub = P(mini, { Size = Vector3.one, Position = mc, Transparency = 1, CanCollide = false })
	mini.PrimaryPart = mhub
	for i = 1, 14 do
		local a = i / 14 * math.pi * 2
		P(mini, { Size = Vector3.new(1.5, 0.4, 2.4), CFrame = CFrame.new(mc) * CFrame.Angles(a, 0, 0) * CFrame.new(0, 3.2, 0), Color = SUN, Material = SMOOTH, CanCollide = false })
	end
	spin(mini, 120, "X")
	mini.Parent = f
	P(f, { Size = Vector3.new(0.6, 4, 0.6), Position = mc - Vector3.new(0, 2, 0), Color = HONEY, Material = WOOD })
	local runner = hamster(f, { name = "Runner", fur = chonk.fur, belly = chonk.belly, outfit = { "headband" } }, 0.55, CFrame.new(mc + Vector3.new(0, -2.6, 0)))
	bob(runner, 0.25)
	-- NURSERY: a twig nest with three pastel eggs
	local _, nb = hut(f, "NurseryHut", Vector3.new(-40, 0, -26), PINK, "NURSERY", "อนุบาลสัตว์", "Nursery", { name = "Nanny", fur = C3(255, 235, 230), belly = C3(255, 250, 250), outfit = { "nursecap" } })
	local nestPos = (nb * CFrame.new(0, 17, 0)).Position
	for k = 1, 12 do
		local a = k / 12 * math.pi * 2
		P(f, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.4, 0.9, 0.9), CFrame = CFrame.new(nestPos + Vector3.new(math.cos(a) * 3.2, 0, math.sin(a) * 3.2)) * CFrame.Angles(0, -a + math.pi / 2, 0.25), Color = C3(160, 115, 70), Material = WOOD, CanCollide = false })
	end
	for k, col in ipairs({ C3(200, 235, 255), C3(255, 220, 240), C3(255, 245, 190) }) do
		ball(f, nestPos + Vector3.new((k - 2) * 1.9, 1.2, (k % 2) * 0.8), Vector3.new(1.8, 2.3, 1.8), col, SMOOTH, { CanCollide = false })
	end
	-- RANKS: a three-step podium with gold / silver / bronze hamster statues
	local _, rb = hut(f, "RanksHut", Vector3.new(40, 0, -26), SUN, "RANKS", "อันดับ", "Ranks", nil)
	local podium = (rb * CFrame.new(0, 0, -15))
	for k, st in ipairs({ { 0, 4, C3(255, 205, 60) }, { -4.5, 2.6, C3(210, 215, 225) }, { 4.5, 1.6, C3(215, 140, 80) } }) do
		local top = podium * CFrame.new(st[1], st[2] / 2, 0)
		P(f, { Size = Vector3.new(4.4, st[2], 4.4), CFrame = top, Color = CREAM, Material = SMOOTH })
		P(f, { Size = Vector3.new(4.6, 0.4, 4.6), CFrame = top * CFrame.new(0, st[2] / 2, 0), Color = st[3], Material = SMOOTH })
		local statue = hamster(f, { name = "Champion " .. k, fur = st[3], belly = st[3]:Lerp(Color3.new(1, 1, 1), 0.4), outfit = k == 1 and { "crown", "cape" } or { "bib" } }, 0.9, top * CFrame.new(0, st[2] / 2 + 1.8, 0) * CFrame.Angles(0, math.rad(180), 0) * CFrame.Angles(0, math.rad(180), 0))
		for _, d in ipairs(statue:GetDescendants()) do if d:IsA("BasePart") then d.Material = Enum.Material.Metal d.Reflectance = 0.05 end end
	end
	local trophy = cyl(f, (rb * CFrame.new(0, 18, 0)).Position, 3, 1.8, SUN, Enum.Material.Metal, { CanCollide = false })
	ball(f, trophy.Position + Vector3.new(0, 2.6, 0), Vector3.new(4.5, 3.2, 4.5), SUN, Enum.Material.Metal, { CanCollide = false })
	bob(trophy, 0.4)
end

---------------------------------------------------------------- sunflowers around the meadow
local function sunflowers(f)
	local rng = Random.new(11)
	for i = 1, 14 do
		local a = i / 14 * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
		local r = rng:NextNumber(72, 82)
		local x, z = math.cos(a) * r, math.sin(a) * r
		if z > -60 or math.abs(x) > 40 then -- keep the view to the wheel clear
			local h = rng:NextNumber(6, 16)
			local flower = Instance.new("Model")
			flower.Name = "Sunflower"
			local stem = P(flower, { Size = Vector3.new(0.7, h, 0.7), Position = Vector3.new(x, h / 2, z), Color = C3(90, 160, 70), Material = SMOOTH, CanCollide = false })
			flower.PrimaryPart = stem
			local look = CFrame.lookAt(Vector3.new(x, h, z), Vector3.new(0, h, 0))
			P(flower, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, h * 0.45 + 3, h * 0.45 + 3), CFrame = look * CFrame.Angles(0, math.rad(90), 0), Color = SUN, Material = SMOOTH, CanCollide = false })
			P(flower, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.7, h * 0.22 + 1.4, h * 0.22 + 1.4), CFrame = look * CFrame.new(0, 0, -0.2) * CFrame.Angles(0, math.rad(90), 0), Color = C3(120, 70, 40), Material = SMOOTH, CanCollide = false })
			for _, s in ipairs({ -1, 1 }) do
				P(flower, { ClassName = "WedgePart", Size = Vector3.new(0.3, 1.2, 2.6), CFrame = CFrame.new(x, h * 0.4, z) * CFrame.Angles(0, a + s * 1.4, math.rad(30 * s)), Color = C3(100, 175, 80), Material = SMOOTH, CanCollide = false })
			end
			flower:SetAttribute("Sway", 4)
			flower.Parent = f
		end
	end
end

---------------------------------------------------------------- daily bell by the spawn, cloud-hop parkour, secret root ledge
local function extras(f)
	-- spawn pad: a honey-wood ring
	cyl(f, Vector3.new(0, 0.2, 58), 0.4, 7, HONEY, WOOD)
	cyl(f, Vector3.new(0, 0.25, 58), 0.4, 5.5, CREAM, SMOOTH)
	-- daily bell
	local bx = Vector3.new(14, 0, 48)
	for _, x in ipairs({ -2.6, 2.6 }) do P(f, { Size = Vector3.new(0.8, 8, 0.8), Position = bx + Vector3.new(x, 4, 0), Color = HONEY, Material = WOOD }) end
	P(f, { Size = Vector3.new(6.4, 0.8, 0.8), Position = bx + Vector3.new(0, 8, 0), Color = HONEY, Material = WOOD })
	local bell = ball(f, bx + Vector3.new(0, 6.6, 0), Vector3.new(2.4, 2.4, 2.4), SUN, Enum.Material.Metal, { CanCollide = false })
	cyl(f, bx + Vector3.new(0, 5.6, 0), 1.6, 1.5, SUN, Enum.Material.Metal, { CanCollide = false })
	cyl(f, bx + Vector3.new(0, 4.6, 0), 0.6, 2.1, SUN, Enum.Material.Metal, { CanCollide = false })
	ball(f, bx + Vector3.new(0, 4.1, 0), 0.8, INK, Enum.Material.Metal, { CanCollide = false })
	sign(f, CFrame.new(bx + Vector3.new(0, 1.6, 1)) * CFrame.Angles(0, math.rad(180), 0), Vector2.new(5, 1.6), "รางวัลรายวัน", nil, CREAM, INK)
	bob(bell, 0.2)
	prompt(bell, "ตีระฆังรับรางวัล", "รางวัลรายวัน", function(player) open(player, "Daily") end)

	-- cloud hops east of the island up to a cloudlet with a once-a-day chest
	local steps = { { 84, 4, 6 }, { 96, 9, 0 }, { 106, 14, -8 }, { 112, 19, -18 }, { 106, 24, -28 }, { 116, 29, -34 }, { 124, 34, -24 } }
	for i, s in ipairs(steps) do
		local c = Vector3.new(s[1], s[2], s[3])
		P(f, { Size = Vector3.new(7, 1, 7), Position = c, Transparency = 1 }) -- flat landing surface
		for k = 0, 2 do
			ball(f, c + Vector3.new(math.cos(k * 2.1 + i) * 1.8, -0.6, math.sin(k * 2.1 + i) * 1.8), Vector3.new(5, 2.6, 5), Color3.new(1, 1, 1), SMOOTH, { CanCollide = false, CastShadow = false, Transparency = 0.1 })
		end
	end
	local cl = Vector3.new(130, 34, -12)
	P(f, { Size = Vector3.new(14, 1, 14), Position = cl, Transparency = 1 })
	for k = 0, 5 do ball(f, cl + Vector3.new(math.cos(k) * 5, -1.5, math.sin(k) * 5), Vector3.new(8, 3.5, 8), Color3.new(1, 1, 1), SMOOTH, { CanCollide = false, CastShadow = false, Transparency = 0.1 }) end
	local chest = P(f, { Size = Vector3.new(4, 3, 3), Position = cl + Vector3.new(0, 2, 0), Color = HONEY, Material = WOOD })
	P(f, { Size = Vector3.new(4.2, 0.6, 3.2), Position = chest.Position + Vector3.new(0, 1.4, 0), Color = SUN, Material = NEON, CanCollide = false })
	Build.light(chest, SUN, 18, 1.5)
	prompt(chest, "เปิดหีบบนเมฆ", "หีบรายวัน", function(player)
		local d = LobbyWorld.DataService and LobbyWorld.DataService.get(player)
		if not d then return end
		local today = os.date("!%Y-%m-%d")
		if d.parkourDay == today then
			if LobbyWorld.onReward then LobbyWorld.onReward(player, "วันนี้เปิดหีบบนเมฆไปแล้ว พรุ่งนี้มาใหม่นะ!") end
			return
		end
		d.parkourDay = today
		d.coins += 500
		if LobbyWorld.onReward then LobbyWorld.onReward(player, "☁ กระโดดถึงหีบบนเมฆ! รับ 500 เหรียญ (วันละครั้ง)") end
	end)

	-- secret: a root ledge just under the south rim, with a seed stash and a vine back up
	local ledge = Vector3.new(0, -12, 96)
	P(f, { Size = Vector3.new(14, 1.2, 10), Position = ledge, Color = EARTH_DARK, Material = Enum.Material.Ground })
	for k = -2, 2 do P(f, { Size = Vector3.new(0.6, 6, 0.6), Position = ledge + Vector3.new(k * 2.6, -3, 3), Color = C3(120, 84, 56), Material = WOOD, CanCollide = false }) end
	local stash = ball(f, ledge + Vector3.new(0, 1.6, 0), Vector3.new(3, 2.2, 3), C3(210, 180, 130), Enum.Material.Fabric)
	ball(f, ledge + Vector3.new(0.6, 2.4, 0.4), 0.9, SUN, NEON, { CanCollide = false })
	local truss = Instance.new("TrussPart")
	truss.Anchored = true
	truss.Size = Vector3.new(2, 14, 2)
	truss.Position = ledge + Vector3.new(5, 7, -4.2)
	truss.Color = C3(90, 160, 70)
	truss.Parent = f
	prompt(stash, "แอบเปิดถุงเมล็ด", "ที่ซ่อนลับ", function(player)
		local d = LobbyWorld.DataService and LobbyWorld.DataService.get(player)
		if not d then return end
		local today = os.date("!%Y-%m-%d")
		if d.stashDay == today then
			if LobbyWorld.onReward then LobbyWorld.onReward(player, "ถุงนี้ว่างแล้ว พรุ่งนี้ค่อยมาแอบใหม่") end
			return
		end
		d.stashDay = today
		d.coins += 300
		if LobbyWorld.onReward then LobbyWorld.onReward(player, "🤫 เจอที่ซ่อนลับใต้เกาะ! รับ 300 เหรียญ") end
	end)

	-- a few big soft clouds drifting round the island
	for i = 1, 4 do
		local cm = Instance.new("Model")
		cm.Name = "DriftCloud"
		local a = i / 4 * math.pi * 2 + 0.6
		local c = Vector3.new(math.cos(a) * 170, -22 + (i % 2) * 8, math.sin(a) * 170)
		local core = ball(cm, c, Vector3.new(34, 9, 22), Color3.new(1, 1, 1), SMOOTH, { CanCollide = false, CastShadow = false, Transparency = 0.35 })
		ball(cm, c + Vector3.new(13, 2, 3), Vector3.new(22, 8, 16), Color3.new(1, 1, 1), SMOOTH, { CanCollide = false, CastShadow = false, Transparency = 0.35 })
		ball(cm, c + Vector3.new(-14, 1, -2), Vector3.new(18, 6, 14), Color3.new(1, 1, 1), SMOOTH, { CanCollide = false, CastShadow = false, Transparency = 0.35 })
		cm.PrimaryPart = core
		cm:SetAttribute("Orbit", 4) -- degrees per second around the island centre
		cm.Parent = f
	end
	-- petals drifting across the meadow
	local petal = P(f, { Size = Vector3.new(160, 1, 160), Position = Vector3.new(0, 30, 0), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(C3(255, 230, 120), C3(255, 190, 200))
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.5, 0.5), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.2), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(6, 9)
	pe.Rate = 4
	pe.Speed = NumberRange.new(1, 3)
	pe.Acceleration = Vector3.new(1.5, -1.2, 0.5)
	pe.EmissionDirection = Enum.NormalId.Bottom
	pe.Parent = petal
end

---------------------------------------------------------------- sky + light: early morning sun, cloud sea below
function LobbyWorld.lighting()
	local L = game:GetService("Lighting")
	L.ClockTime = 6.5
	L.GeographicLatitude = 35
	L.Brightness = 2.8
	L.Ambient = C3(120, 130, 150)
	L.OutdoorAmbient = C3(150, 160, 180)
	L.ColorShift_Top = C3(255, 235, 200)
	L.ExposureCompensation = 0
	L.EnvironmentDiffuseScale = 1
	L.EnvironmentSpecularScale = 0.6
	pcall(function() L.ShadowSoftness = 0.35 end)
	local atm = L:FindFirstChild("SparkSky") or Instance.new("Atmosphere")
	atm.Name = "SparkSky"
	atm.Density, atm.Offset, atm.Glare, atm.Haze = 0.3, 0.12, 0.4, 1.4
	atm.Color, atm.Decay = C3(255, 226, 196), C3(255, 196, 150)
	atm.Parent = L
	local bloom = L:FindFirstChild("SparkBloom") or Instance.new("BloomEffect")
	bloom.Name = "SparkBloom"
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.35, 24, 1.6
	bloom.Parent = L
	local rays = L:FindFirstChild("LobbyRays") or Instance.new("SunRaysEffect")
	rays.Name = "LobbyRays"
	rays.Intensity, rays.Spread = 0.06, 0.6
	rays.Parent = L
	local T = workspace.Terrain
	T:Clear()
	local clouds = T:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover, clouds.Density, clouds.Color = 0.55, 0.6, Color3.new(1, 1, 1)
	clouds.Parent = T
end

---------------------------------------------------------------- garden: round trees, bushes, mushrooms; and a sea of clouds below
local function garden(f)
	local rng = Random.new(21)
	local greens = { C3(96, 176, 84), C3(120, 196, 96), C3(78, 150, 76) }
	local spots = { { -70, 34 }, { -58, -48 }, { 66, 40 }, { 68, -46 }, { -18, 70 }, { 24, 72 }, { -76, -6 }, { 72, 28 } }
	for i, sp in ipairs(spots) do
		local pos = Vector3.new(sp[1], 0, sp[2])
		local h = rng:NextNumber(7, 11)
		P(f, { Size = Vector3.new(1.4, h, 1.4), Position = pos + Vector3.new(0, h / 2, 0), Color = C3(150, 104, 66), Material = WOOD })
		ball(f, pos + Vector3.new(0, h + 2.5, 0), rng:NextNumber(7, 9), greens[i % 3 + 1], SMOOTH)
		ball(f, pos + Vector3.new(2, h + 0.8, 1), 4.5, greens[(i + 1) % 3 + 1], SMOOTH, { CanCollide = false })
	end
	for i = 1, 22 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(28, 80)
		local pos = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		if math.abs(pos.X) > 9 and not (pos.Z < -50 and math.abs(pos.X) < 40) then
			local sz = rng:NextNumber(3, 6)
			ball(f, pos + Vector3.new(0, sz * 0.3, 0), Vector3.new(sz, sz * 0.75, sz), greens[i % 3 + 1], SMOOTH, { CanCollide = false })
			if i % 4 == 0 then -- a red-capped mushroom by the bush
				P(f, { Size = Vector3.new(0.6, 1.4, 0.6), Position = pos + Vector3.new(sz * 0.6, 0.7, 0), Color = CREAM, Material = SMOOTH, CanCollide = false })
				ball(f, pos + Vector3.new(sz * 0.6, 1.5, 0), Vector3.new(1.8, 0.9, 1.8), C3(230, 80, 70), SMOOTH, { CanCollide = false })
			end
		end
	end
	-- cloud sea: wide flat puffs below the island, warm on top
	for i = 1, 46 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(110, 360)
		local w = rng:NextNumber(40, 90)
		ball(f, Vector3.new(math.cos(a) * r, rng:NextNumber(-42, -30), math.sin(a) * r), Vector3.new(w, rng:NextNumber(9, 14), w * rng:NextNumber(0.6, 1)), C3(255, 240, 230):Lerp(C3(255, 214, 190), rng:NextNumber()), SMOOTH, { CanCollide = false, CastShadow = false, Transparency = 0.1 })
	end
end

function LobbyWorld.build(f)
	local world = Instance.new("Folder")
	world.Name = "WheelhouseIsland"
	world.Parent = f
	island(world)
	paths(world)
	wheel(world)
	stations(world)
	sunflowers(world)
	garden(world)
	extras(world)
	LobbyWorld.lighting()
	return world
end

return LobbyWorld
