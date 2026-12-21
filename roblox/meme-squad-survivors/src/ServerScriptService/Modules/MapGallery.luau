-- MAP GALLERY (Pie picked style A "glass domes on stumps" + card popup B, 2026-12-21).
-- Ten mini map models under glass domes on carved stumps, in a gentle arc on the west side of Acorn Hollow.
-- Walk into the glowing ring in front of a dome -> the client opens the MapCard popup for that map.
-- Meshes live in ServerStorage.MeshLibrary (GalPedestal, Mini<MapId>), made in Studio with generate_mesh;
-- without them the gallery falls back to simple parts so the code still runs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")

local Meta = require(ReplicatedStorage.Shared.Meta)
local Enemies = require(ReplicatedStorage.Shared.Enemies)
local HamsterBuilder = require(script.Parent.HamsterBuilder)

local MapGallery = {}
MapGallery.ARC_RADIUS = 96
MapGallery.ARC_FROM, MapGallery.ARC_TO = 208, 152 -- degrees (x = cos, z = sin); 180 = due west of the plaza
MapGallery.PED_HEIGHT = 4.5
MapGallery.DOME = 7.4 -- glass ball diameter; the lower half sits inside the stump
-- the monsters shown on every card: one per stage of a run, all wearing the map's piece
MapGallery.MONS = { "Chonk", "Nugget", "Spitter", "Knight", "Ninja", "Wizard" }

local C3 = Color3.fromRGB
local CREAM, BARK, INK, BRASS = C3(255, 244, 222), C3(96, 64, 40), C3(70, 48, 30), C3(214, 170, 90)
local SMOOTH, WOOD = Enum.Material.SmoothPlastic, Enum.Material.Wood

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
local function disc(parent, cf, h, r, color, mat, extra)
	local props = { Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, r * 2, r * 2), CFrame = cf * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = mat or SMOOTH }
	for k, v in pairs(extra or {}) do props[k] = v end
	return P(parent, props)
end
local function lib(name)
	local l = ServerStorage:FindFirstChild("MeshLibrary")
	return l and l:FindFirstChild(name)
end
-- clone a library mesh, scale so its largest flat side = width (or its height = height), stand it on `base`
local function placeMesh(parent, src, base, opts)
	local m = src:Clone()
	local ext = m:GetExtentsSize()
	local k
	if opts.height then k = opts.height / math.max(ext.Y, 0.01) else k = opts.width / math.max(ext.X, ext.Z, 0.01) end
	if opts.maxHeight then k = math.min(k, opts.maxHeight / math.max(ext.Y, 0.01)) end
	m:ScaleTo(m:GetScale() * k)
	m:PivotTo(base)
	local cf, size = m:GetBoundingBox()
	m:PivotTo(m:GetPivot() + Vector3.new(0, base.Position.Y - (cf.Position.Y - size.Y / 2), 0))
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored = true d.CanCollide = false d.CanTouch = false d.CastShadow = true end
	end
	m.Parent = parent
	return m
end
local function plaque(parent, cf, m)
	local board = P(parent, { Size = Vector3.new(4.6, 1.5, 0.3), CFrame = cf, Color = CREAM, Material = WOOD, CanCollide = false })
	P(parent, { Size = Vector3.new(5, 1.9, 0.2), CFrame = cf * CFrame.new(0, 0, 0.15), Color = BARK, Material = WOOD, CanCollide = false })
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.CanvasSize = Vector2.new(230, 75)
	sg.LightInfluence = 0.4
	sg.Parent = board
	local function label(text, y, h, font)
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(1, -10, 0, h)
		t.Position = UDim2.fromOffset(5, y)
		t.BackgroundTransparency = 1
		t.Text = text
		t.Font = font
		t.TextScaled = true
		t.TextColor3 = INK
		t.Parent = sg
	end
	label(m.name, 4, 38, Enum.Font.FredokaOne)
	label(m.price > 0 and (m.price .. " เหรียญ  ·  x" .. string.format("%.2f", m.coinMult or 1)) or "ฟรี", 44, 26, Enum.Font.GothamBold)
end

-- one exhibit: stump, brass rim, mini map, glass dome, name plaque, glowing ring + trigger
local function exhibit(parent, m, pos, onTouch)
	local f = Instance.new("Model")
	f.Name = m.id
	local face = CFrame.lookAt(pos, Vector3.new(0, pos.Y, 0)) -- front faces the plaza
	local H, R = MapGallery.PED_HEIGHT, 3.6
	local ped = lib("GalPedestal")
	if ped then
		local pm = placeMesh(f, ped, face, { width = 7.6, maxHeight = 5.2 })
		local ext = pm:GetExtentsSize()
		H, R = ext.Y - 0.15, math.min(ext.X, ext.Z) / 2
	else
		disc(f, face * CFrame.new(0, H / 2, 0), H, R, C3(150, 100, 60), WOOD)
	end
	local domeD = math.clamp(R * 2.1, 6, MapGallery.DOME)
	local top = face * CFrame.new(0, H, 0)
	disc(f, top * CFrame.new(0, 0.2, 0), 0.4, domeD / 2 + 0.25, BRASS, Enum.Material.Metal, { CanCollide = false })
	disc(f, top * CFrame.new(0, 0.45, 0), 0.1, domeD / 2 - 0.2, m.floor, SMOOTH, { CanCollide = false })
	local seat = top * CFrame.new(0, 0.5, 0)
	local mini = lib("Mini" .. m.id)
	local miniModel
	if mini then
		miniModel = placeMesh(f, mini, seat, { width = domeD * 0.7, maxHeight = domeD * 0.46 })
	else
		miniModel = Instance.new("Model")
		disc(miniModel, seat * CFrame.new(0, 0.3, 0), 0.6, 2.4, m.floor, SMOOTH, { CanCollide = false })
		local b = P(miniModel, { Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), CFrame = seat * CFrame.new(0, 1.4, 0), Color = m.accent, CanCollide = false })
		miniModel.PrimaryPart = b
		miniModel.Parent = f
	end
	miniModel.Name = "Mini"
	miniModel:SetAttribute("Spin", 14) -- the client turns it slowly (no network cost)
	local dome = P(f, { Name = "Dome", Shape = Enum.PartType.Ball, Size = Vector3.one * domeD, CFrame = top * CFrame.new(0, 0.4, 0), Color = C3(214, 236, 255), Material = Enum.Material.Glass, Transparency = 0.68, Reflectance = 0.05, CanCollide = false, CastShadow = false })
	-- a solid invisible block so players don't walk through the glass
	P(f, { Name = "Block", Size = Vector3.new(7.2, H + 4, 7.2), CFrame = face * CFrame.new(0, (H + 4) / 2, 0), Transparency = 1, CanCollide = true, CastShadow = false })
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness = m.accent:Lerp(Color3.new(1, 1, 1), 0.5), 11, 1.1
	glow.Parent = dome
	plaque(f, face * CFrame.new(0, H * 0.5, -(R + 0.35)) * CFrame.Angles(math.rad(-8), 0, 0), m)
	-- the glowing ring on the ground in front: walk in = open the card
	local ringCf = face * CFrame.new(0, 0, -7.5)
	disc(f, ringCf * CFrame.new(0, 0.42, 0), 0.12, 2.7, C3(255, 206, 96), Enum.Material.Neon, { CanCollide = false, Transparency = 0.15, CastShadow = false })
	disc(f, ringCf * CFrame.new(0, 0.45, 0), 0.12, 2.15, C3(190, 150, 104), SMOOTH, { CanCollide = false, CastShadow = false })
	local trig = P(f, { Name = "Trigger", Size = Vector3.new(5, 6, 5), CFrame = ringCf * CFrame.new(0, 3, 0), Transparency = 1, CanCollide = false, CastShadow = false })
	trig.CanTouch = true
	local cooldown = {}
	trig.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if player and os.clock() - (cooldown[player] or 0) > 5 then
			cooldown[player] = os.clock()
			onTouch(player, m.id)
		end
	end)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText, pp.ObjectText = "ดูแมพ", m.name
	pp.MaxActivationDistance = 12
	pp.RequiresLineOfSight = false
	pp.Parent = trig
	pp.Triggered:Connect(function(player) onTouch(player, m.id) end)
	f.Parent = parent
	return f, miniModel
end

-- copies the client needs for the card's Preview (mini models); monsters are built on demand (ensureMons)
local function clientFolder(name)
	local f = ReplicatedStorage:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = ReplicatedStorage
	end
	return f
end

function MapGallery.build(world, onTouch)
	local g = Instance.new("Folder")
	g.Name = "MapGallery"
	g.Parent = world
	local minis = clientFolder("GalleryMinis")
	minis:ClearAllChildren()
	local n = #Meta.Maps
	for i, m in ipairs(Meta.Maps) do
		local a = math.rad(MapGallery.ARC_FROM + (MapGallery.ARC_TO - MapGallery.ARC_FROM) * (i - 1) / math.max(1, n - 1))
		local pos = Vector3.new(math.cos(a) * MapGallery.ARC_RADIUS, 0, math.sin(a) * MapGallery.ARC_RADIUS)
		local _, mini = exhibit(g, m, pos, onTouch)
		local copy = mini:Clone()
		copy.Name = m.id
		for _, d in ipairs(copy:GetDescendants()) do if d:IsA("BasePart") then d.Anchored = true end end
		copy.Parent = minis
	end
	-- title sign behind the arc
	local cf = CFrame.lookAt(Vector3.new(-107, 10, 0), Vector3.new(0, 10, 0))
	local board = P(g, { Size = Vector3.new(20, 4.5, 0.6), CFrame = cf, Color = CREAM, Material = WOOD })
	P(g, { Size = Vector3.new(21, 5.5, 0.4), CFrame = cf * CFrame.new(0, 0, 0.3), Color = BARK, Material = WOOD, CanCollide = false })
	for _, x in ipairs({ -9, 9 }) do P(g, { Size = Vector3.new(1.2, 10, 1.2), CFrame = cf * CFrame.new(x, -4.5, 0.5), Color = BARK, Material = WOOD }) end
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.CanvasSize = Vector2.new(800, 180)
	sg.LightInfluence = 0.3
	sg.Parent = board
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = "แกลเลอรีแมพ"
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	t.TextColor3 = INK
	t.Parent = sg
	local lamp = P(g, { Size = Vector3.one, Position = Vector3.new(-100, 14, 0), Transparency = 1, CanCollide = false })
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = C3(255, 200, 130), 30, 1.2
	l.Parent = lamp
	return g
end

-- ReplicatedStorage.GalleryMons.<MapId>: the card's monsters wearing that map's piece (+ its signature boss)
function MapGallery.ensureMons(mapId)
	local m = Meta.MapById[mapId]
	if not m then return false end
	local root = clientFolder("GalleryMons")
	if root:FindFirstChild(mapId) then return true end
	local f = Instance.new("Folder")
	f.Name = mapId
	local list = {}
	for _, key in ipairs(MapGallery.MONS) do
		local def = Enemies.Types[key]
		if def then table.insert(list, { key = key, def = def }) end
	end
	local skin = Enemies.MapSkins[mapId]
	local boss = skin and Enemies.BossById[skin.boss]
	if boss then table.insert(list, { key = "Boss", def = boss }) end
	for i, e in ipairs(list) do
		local model = HamsterBuilder.build(Enemies.skinned(e.def, mapId, m.floor), 1, f, false)
		model.Name = string.format("%02d_%s", i, e.key)
		model:SetAttribute("DisplayName", e.def.name)
		model:SetAttribute("Wave", e.def.wave or 0)
		model:SetAttribute("Boss", e.key == "Boss")
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then d.Anchored = true d.CanCollide = false d.CanTouch = false d.CanQuery = false end
		end
	end
	f.Parent = root
	return true
end

return MapGallery
