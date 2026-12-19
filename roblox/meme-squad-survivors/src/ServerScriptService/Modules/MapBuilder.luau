-- Builds the 10 themed arenas. Each theme has its own floor pattern, border and props
-- (props sit outside the play area so they never block movement).
local Build = require(game:GetService("ReplicatedStorage").Shared.Build)

local MapBuilder = {}
MapBuilder.SIZE = 140
local HALF = MapBuilder.SIZE / 2
local NEON = Enum.Material.Neon

local function P(parent, props)
	props.Parent = parent
	props.Anchored = true
	return Build.part(props)
end

local function ball(parent, pos, size, color, mat, transp)
	local p = P(parent, { Size = size, CFrame = CFrame.new(pos), Color = color, Material = mat or Enum.Material.SmoothPlastic, Transparency = transp or 0 })
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

local function cyl(parent, cf, height, diameter, color, mat, transp)
	return P(parent, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(height, diameter, diameter), CFrame = cf * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = mat or Enum.Material.SmoothPlastic, Transparency = transp or 0 })
end

-- points around the arena, outside the walls
local function ring(n, radius, fn)
	for i = 1, n do
		local a = (i / n) * math.pi * 2
		fn(i, Vector3.new(math.cos(a) * radius, 0, math.sin(a) * radius), a)
	end
end

local function checker(parent, o, size, c1, c2, mat)
	local n = math.floor(MapBuilder.SIZE / size)
	for x = 0, n - 1 do
		for z = 0, n - 1 do
			if (x + z) % 2 == 0 then
				P(parent, { Size = Vector3.new(size, 0.1, size), Position = o + Vector3.new(-HALF + size / 2 + x * size, 0.06, -HALF + size / 2 + z * size), Color = c2, Material = mat or Enum.Material.SmoothPlastic })
			end
		end
	end
end

local Theme = {}

Theme.Stage = function(f, o, m)
	-- concert stage: glowing rings on the floor, speaker towers, light trusses, giant hearts
	for r = 1, 4 do
		cyl(f, CFrame.new(o + Vector3.new(0, 0.2 - r * 0.03, 0)), 0.1, r * 30, r % 2 == 0 and m.accent or Color3.fromRGB(80, 220, 255), NEON, 0.2)
		cyl(f, CFrame.new(o + Vector3.new(0, 0.21 - r * 0.03, 0)), 0.1, r * 30 - 1.2, m.floor, Enum.Material.SmoothPlastic, 0)
	end
	ring(12, HALF + 14, function(i, p, a)
		local base = o + p
		P(f, { Size = Vector3.new(7, 14, 6), CFrame = CFrame.lookAt(base + Vector3.new(0, 7, 0), o + Vector3.new(0, 7, 0)), Color = Color3.fromRGB(25, 20, 35) })
		for k = 0, 1 do
			cyl(f, CFrame.lookAt(base + Vector3.new(0, 4 + k * 6, 0), o) * CFrame.new(0, 0, -3.1) * CFrame.Angles(math.rad(90), 0, 0), 0.3, 4.5, Color3.fromRGB(60, 50, 80))
			cyl(f, CFrame.lookAt(base + Vector3.new(0, 4 + k * 6, 0), o) * CFrame.new(0, 0, -3.3) * CFrame.Angles(math.rad(90), 0, 0), 0.2, 2, m.accent, NEON)
		end
		if i % 3 == 0 then
			local h = ball(f, base + Vector3.new(0, 24, 0), Vector3.new(6, 6, 6), Color3.fromRGB(255, 80, 160), NEON)
			Build.light(h, Color3.fromRGB(255, 80, 200), 30, 2)
		end
	end)
	for _, z in ipairs({ -1, 1 }) do
		P(f, { Size = Vector3.new(MapBuilder.SIZE + 40, 1.5, 1.5), Position = o + Vector3.new(0, 30, z * (HALF + 10)), Color = Color3.fromRGB(180, 180, 200), Material = Enum.Material.DiamondPlate })
		for x = -60, 60, 20 do
			local lamp = cyl(f, CFrame.new(o + Vector3.new(x, 29, z * (HALF + 10))), 2, 2, x % 40 == 0 and m.accent or Color3.fromRGB(80, 220, 255), NEON)
			local s = Instance.new("SpotLight")
			s.Face = Enum.NormalId.Left
			s.Range = 50
			s.Angle = 50
			s.Brightness = 3
			s.Color = lamp.Color
			s.Parent = lamp
		end
	end
end

Theme.Candy = function(f, o, m)
	checker(f, o, 14, m.floor, Color3.fromRGB(255, 240, 250))
	ring(16, HALF + 12, function(i, p)
		local base = o + p
		if i % 2 == 0 then
			-- candy cane: stacked red/white segments + hook
			for k = 0, 7 do
				cyl(f, CFrame.new(base + Vector3.new(0, 1 + k * 2, 0)), 2, 2, k % 2 == 0 and Color3.fromRGB(255, 50, 80) or Color3.new(1, 1, 1))
			end
			ball(f, base + Vector3.new(1.5, 17, 0), Vector3.new(4, 3, 2), Color3.fromRGB(255, 50, 80))
		else
			-- lollipop
			cyl(f, CFrame.new(base + Vector3.new(0, 7, 0)), 14, 0.8, Color3.new(1, 1, 1))
			for r = 0, 3 do
				cyl(f, CFrame.new(base + Vector3.new(0, 16, 0)) * CFrame.Angles(math.rad(90), 0, 0), 1 + r * 0.05, 10 - r * 2.4, r % 2 == 0 and Color3.fromRGB(255, 120, 200) or Color3.fromRGB(120, 220, 255))
			end
		end
	end)
	ring(6, HALF + 30, function(i, p)
		-- giant donuts
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			ball(f, o + p + Vector3.new(math.cos(a) * 6, 3 + math.sin(a) * 6, 0), Vector3.new(5, 5, 5), k % 3 == 0 and Color3.fromRGB(255, 150, 200) or Color3.fromRGB(220, 160, 100))
		end
	end)
end

Theme.Arcade = function(f, o, m)
	for x = -HALF, HALF, 10 do
		P(f, { Size = Vector3.new(0.3, 0.12, MapBuilder.SIZE), Position = o + Vector3.new(x, 0.07, 0), Color = m.accent, Material = NEON, Transparency = 0.3 })
		P(f, { Size = Vector3.new(MapBuilder.SIZE, 0.12, 0.3), Position = o + Vector3.new(0, 0.07, x), Color = Color3.fromRGB(255, 0, 200), Material = NEON, Transparency = 0.3 })
	end
	ring(14, HALF + 10, function(i, p)
		local base = o + p
		local cf = CFrame.lookAt(base + Vector3.new(0, 5, 0), o + Vector3.new(0, 5, 0))
		P(f, { Size = Vector3.new(5, 10, 4), CFrame = cf, Color = i % 2 == 0 and Color3.fromRGB(60, 20, 120) or Color3.fromRGB(20, 40, 120) })
		P(f, { Size = Vector3.new(4, 3, 0.2), CFrame = cf * CFrame.new(0, 2, -2.05), Color = ({ Color3.fromRGB(0, 255, 200), Color3.fromRGB(255, 60, 200), Color3.fromRGB(255, 230, 0) })[i % 3 + 1], Material = NEON })
		P(f, { Size = Vector3.new(4, 0.6, 1.5), CFrame = cf * CFrame.new(0, -0.8, -2.5), Color = Color3.fromRGB(30, 30, 40) })
		ball(f, (cf * CFrame.new(-1, -0.3, -2.8)).Position, Vector3.new(0.6, 0.6, 0.6), Color3.fromRGB(255, 50, 50), NEON)
	end)
	-- floating pixel blocks
	for i = 1, 30 do
		local a = i * 2.4
		P(f, { Size = Vector3.new(3, 3, 3), Position = o + Vector3.new(math.cos(a) * (HALF + 25 + i % 3 * 6), 12 + (i * 7) % 20, math.sin(a) * (HALF + 25)), Color = ({ Color3.fromRGB(0, 255, 200), Color3.fromRGB(255, 60, 200), Color3.fromRGB(255, 230, 0), Color3.fromRGB(80, 120, 255) })[i % 4 + 1], Material = NEON })
	end
end

Theme.Bedroom = function(f, o, m)
	-- rug in the middle, giant toy blocks with letters, bed and teddy outside
	cyl(f, CFrame.new(o + Vector3.new(0, 0.08, 0)), 0.1, 90, Color3.fromRGB(255, 190, 120))
	cyl(f, CFrame.new(o + Vector3.new(0, 0.09, 0)), 0.1, 70, Color3.fromRGB(255, 140, 160))
	local letters = { "A", "B", "C", "★", "1", "2" }
	ring(12, HALF + 10, function(i, p)
		local b = P(f, { Size = Vector3.new(7, 7, 7), CFrame = CFrame.new(o + p + Vector3.new(0, 3.5, 0)) * CFrame.Angles(0, i, 0), Color = ({ Color3.fromRGB(255, 90, 90), Color3.fromRGB(90, 170, 255), Color3.fromRGB(255, 220, 80), Color3.fromRGB(120, 220, 120) })[i % 4 + 1] })
		for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }) do
			local sg = Instance.new("SurfaceGui")
			sg.Face = face
			local t = Instance.new("TextLabel")
			t.Size = UDim2.fromScale(1, 1)
			t.BackgroundTransparency = 1
			t.Text = letters[i % #letters + 1]
			t.TextScaled = true
			t.Font = Enum.Font.FredokaOne
			t.TextColor3 = Color3.new(1, 1, 1)
			t.Parent = sg
			sg.Parent = b
		end
	end)
	-- bed
	P(f, { Size = Vector3.new(60, 8, 30), Position = o + Vector3.new(0, 4, HALF + 40), Color = Color3.fromRGB(160, 110, 70) })
	P(f, { Size = Vector3.new(58, 4, 28), Position = o + Vector3.new(0, 10, HALF + 40), Color = Color3.fromRGB(180, 200, 255) })
	ball(f, o + Vector3.new(-18, 13, HALF + 40), Vector3.new(14, 5, 10), Color3.new(1, 1, 1))
	-- giant teddy
	local t = o + Vector3.new(HALF + 30, 0, -20)
	ball(f, t + Vector3.new(0, 8, 0), Vector3.new(14, 15, 12), Color3.fromRGB(190, 130, 80))
	ball(f, t + Vector3.new(0, 19, 0), Vector3.new(11, 10, 10), Color3.fromRGB(190, 130, 80))
	for _, x in ipairs({ -4, 4 }) do ball(f, t + Vector3.new(x, 24, 0), Vector3.new(4, 4, 3), Color3.fromRGB(190, 130, 80)) end
	ball(f, t + Vector3.new(0, 18, -4.5), Vector3.new(4, 3, 2), Color3.fromRGB(240, 210, 170))
end

Theme.Kitchen = function(f, o, m)
	checker(f, o, 10, m.floor, Color3.fromRGB(220, 60, 60), Enum.Material.SmoothPlastic)
	ring(10, HALF + 14, function(i, p)
		local base = o + p
		if i % 2 == 0 then
			-- giant cheese wedge with holes
			local w = Instance.new("WedgePart")
			w.Anchored = true
			w.Size = Vector3.new(10, 10, 16)
			w.CFrame = CFrame.lookAt(base + Vector3.new(0, 5, 0), o + Vector3.new(0, 5, 0))
			w.Color = Color3.fromRGB(255, 210, 70)
			w.Parent = f
			for k = 1, 4 do ball(f, base + Vector3.new(math.random(-3, 3), 2 + k * 1.5, math.random(-3, 3)), Vector3.new(2, 2, 2), Color3.fromRGB(230, 170, 40)) end
		else
			-- plate stack + fork
			for k = 0, 3 do cyl(f, CFrame.new(base + Vector3.new(0, 0.6 + k * 0.8, 0)), 0.6, 12 - k * 0.3, Color3.new(1, 1, 1)) end
			P(f, { Size = Vector3.new(1, 18, 0.5), Position = base + Vector3.new(7, 9, 0), Color = Color3.fromRGB(200, 200, 210), Material = Enum.Material.Metal })
		end
	end)
	P(f, { Size = Vector3.new(MapBuilder.SIZE + 60, 20, 10), Position = o + Vector3.new(0, 10, -HALF - 30), Color = Color3.fromRGB(240, 240, 245) })
end

Theme.Cloud = function(f, o, m)
	ring(18, HALF + 14, function(i, p)
		for k = 0, 3 do
			ball(f, o + p + Vector3.new(k * 3 - 4, -2 + (k % 2) * 2, 0), Vector3.new(9, 6, 8), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
		end
	end)
	-- rainbow arch
	local cols = { Color3.fromRGB(255, 90, 120), Color3.fromRGB(255, 180, 60), Color3.fromRGB(255, 240, 90), Color3.fromRGB(110, 230, 140), Color3.fromRGB(90, 180, 255), Color3.fromRGB(190, 120, 255) }
	for band, c in ipairs(cols) do
		local r = 70 + band * 3
		for k = 0, 20 do
			local a = math.pi * k / 20
			P(f, { Size = Vector3.new(3, 3, 3), Position = o + Vector3.new(math.cos(a) * r, math.sin(a) * r * 0.6, HALF + 50), Color = c, Material = NEON })
		end
	end
	-- floating islands
	ring(5, HALF + 45, function(i, p)
		ball(f, o + p + Vector3.new(0, 15 + i * 3, 0), Vector3.new(18, 6, 18), Color3.fromRGB(120, 220, 120))
		ball(f, o + p + Vector3.new(0, 11 + i * 3, 0), Vector3.new(12, 8, 12), Color3.fromRGB(150, 110, 80))
	end)
end

Theme.Pumpkin = function(f, o, m)
	ring(16, HALF + 12, function(i, p)
		local base = o + p
		if i % 2 == 0 then
			ball(f, base + Vector3.new(0, 4, 0), Vector3.new(9, 7, 9), Color3.fromRGB(255, 130, 20))
			cyl(f, CFrame.new(base + Vector3.new(0, 8, 0)), 2, 1, Color3.fromRGB(80, 140, 50))
			local face = P(f, { Size = Vector3.new(4, 2, 0.3), CFrame = CFrame.lookAt(base + Vector3.new(0, 4, 0), o) * CFrame.new(0, 0, -4.4), Color = Color3.fromRGB(255, 230, 80), Material = NEON })
			Build.light(face, Color3.fromRGB(255, 150, 40), 16, 2)
		else
			P(f, { Size = Vector3.new(5, 7, 1.5), CFrame = CFrame.lookAt(base + Vector3.new(0, 3.5, 0), o) * CFrame.Angles(0, 0, math.rad(i % 3 * 5 - 5)), Color = Color3.fromRGB(120, 120, 140), Material = Enum.Material.Slate })
		end
	end)
	-- floating ghosts
	ring(6, HALF + 25, function(i, p)
		local g = ball(f, o + p + Vector3.new(0, 14, 0), Vector3.new(5, 7, 5), Color3.new(1, 1, 1), NEON, 0.4)
		Build.sparkles(g, Color3.fromRGB(200, 180, 255))
	end)
end

Theme.Frost = function(f, o, m)
	P(f, { Size = Vector3.new(MapBuilder.SIZE, 0.1, MapBuilder.SIZE), Position = o + Vector3.new(0, 0.06, 0), Color = m.floor, Material = Enum.Material.Ice, Reflectance = 0.3 })
	local disco = ball(f, o + Vector3.new(0, 40, 0), Vector3.new(10, 10, 10), Color3.fromRGB(220, 220, 255), Enum.Material.Foil)
	disco.Reflectance = 0.6
	Build.light(disco, Color3.fromRGB(180, 200, 255), 60, 2)
	Build.sparkles(disco, Color3.fromRGB(200, 230, 255))
	ring(12, HALF + 12, function(i, p)
		local base = o + p
		if i % 2 == 0 then
			ball(f, base + Vector3.new(0, 3, 0), Vector3.new(6, 6, 6), Color3.new(1, 1, 1))
			ball(f, base + Vector3.new(0, 7.5, 0), Vector3.new(4.5, 4.5, 4.5), Color3.new(1, 1, 1))
			ball(f, base + Vector3.new(0, 10.8, 0), Vector3.new(3.2, 3.2, 3.2), Color3.new(1, 1, 1))
			P(f, { Size = Vector3.new(0.5, 0.5, 2), CFrame = CFrame.lookAt(base + Vector3.new(0, 10.8, 0), o) * CFrame.new(0, 0, -1.8), Color = Color3.fromRGB(255, 140, 40) })
		else
			for k = 0, 2 do
				P(f, { Size = Vector3.new(2, 8 + k * 4, 2), CFrame = CFrame.new(base + Vector3.new(k * 2 - 2, 4 + k * 2, 0)) * CFrame.Angles(0, k, math.rad(k * 8 - 8)), Color = Color3.fromRGB(150, 220, 255), Material = Enum.Material.Glass, Transparency = 0.3 })
			end
		end
	end)
end

Theme.Sushi = function(f, o, m)
	-- conveyor belt ring + sushi + lava pools outside
	cyl(f, CFrame.new(o + Vector3.new(0, 0.07, 0)), 0.1, 50, Color3.fromRGB(90, 60, 50))
	ring(16, HALF + 10, function(i, p)
		local base = o + p
		cyl(f, CFrame.new(base + Vector3.new(0, 1, 0)), 2, 7, Color3.new(1, 1, 1))
		P(f, { Size = Vector3.new(6, 1.5, 3), Position = base + Vector3.new(0, 2.8, 0), Color = ({ Color3.fromRGB(255, 120, 90), Color3.fromRGB(255, 200, 80), Color3.fromRGB(60, 60, 60) })[i % 3 + 1] })
		P(f, { Size = Vector3.new(1.2, 2.4, 3.2), Position = base + Vector3.new(0, 2, 0), Color = Color3.fromRGB(30, 50, 30) })
	end)
	ring(6, HALF + 32, function(i, p)
		local lava = cyl(f, CFrame.new(o + p + Vector3.new(0, 0.2, 0)), 0.4, 20, Color3.fromRGB(255, 90, 20), NEON)
		Build.light(lava, Color3.fromRGB(255, 100, 30), 25, 3)
		ball(f, o + p + Vector3.new(0, 6, 0), Vector3.new(8, 12, 8), Color3.fromRGB(70, 50, 45))
	end)
end

Theme.Galaxy = function(f, o, m)
	cyl(f, CFrame.new(o + Vector3.new(0, 0.08, 0)), 0.1, MapBuilder.SIZE - 4, m.accent, NEON, 0.85)
	for i = 1, 60 do
		local a = i * 2.39
		local r = HALF + 20 + (i * 13) % 60
		ball(f, o + Vector3.new(math.cos(a) * r, 5 + (i * 11) % 50, math.sin(a) * r), Vector3.new(1, 1, 1), Color3.new(1, 1, 1), NEON)
	end
	local planets = { { Color3.fromRGB(255, 140, 90), 16 }, { Color3.fromRGB(120, 200, 255), 10 }, { Color3.fromRGB(220, 120, 255), 22 } }
	for i, pl in ipairs(planets) do
		local pos = o + Vector3.new(math.cos(i * 2) * (HALF + 50), 30 + i * 8, math.sin(i * 2) * (HALF + 50))
		ball(f, pos, Vector3.new(pl[2], pl[2], pl[2]), pl[1])
		cyl(f, CFrame.new(pos) * CFrame.Angles(math.rad(20), 0, math.rad(15)), 0.4, pl[2] * 1.8, pl[1]:Lerp(Color3.new(1, 1, 1), 0.5), NEON, 0.4)
	end
	-- giant hamster wheel around the arena
	for k = 0, 47 do
		local a = k / 48 * math.pi * 2
		P(f, { Size = Vector3.new(2, 2, 12), CFrame = CFrame.new(o + Vector3.new(0, 60, HALF + 25)) * CFrame.Angles(0, 0, a) * CFrame.new(0, 60, 0), Color = Color3.fromRGB(200, 200, 230), Material = Enum.Material.Metal })
	end
end

-- New look (concept art style "neon idol + gummy"): glossy floor with glowing rings,
-- translucent jelly border, and generated mesh props (ReplicatedStorage.MapProps.<MapId>) around the edge.
function MapBuilder.decorateWithProps(f, o, m, props)
	-- glossy floor with neon rings
	P(f, { Size = Vector3.new(MapBuilder.SIZE, 0.1, MapBuilder.SIZE), Position = o + Vector3.new(0, 0.05, 0), Color = m.floor, Material = Enum.Material.Glass, Reflectance = 0.15, Transparency = 0.1 })
	for r = 1, 3 do
		cyl(f, CFrame.new(o + Vector3.new(0, 0.2 - r * 0.03, 0)), 0.1, r * 36, r % 2 == 0 and m.accent or Color3.fromRGB(80, 230, 255), NEON, 0.25)
		cyl(f, CFrame.new(o + Vector3.new(0, 0.21 - r * 0.03, 0)), 0.1, r * 36 - 1.4, m.floor, Enum.Material.Glass, 0.1)
	end
	-- jelly border blocks with a neon rail on top
	local seg = 14
	for side = 0, 3 do
		for k = 0, MapBuilder.SIZE / seg - 1 do
			local along = -HALF + seg / 2 + k * seg
			local pos = side == 0 and Vector3.new(along, 2.5, HALF + 3) or side == 1 and Vector3.new(along, 2.5, -HALF - 3) or side == 2 and Vector3.new(HALF + 3, 2.5, along) or Vector3.new(-HALF - 3, 2.5, along)
			local size = (side < 2) and Vector3.new(seg - 0.6, 5, 4) or Vector3.new(4, 5, seg - 0.6)
			local block = P(f, { Size = size, Position = o + pos, Color = (k % 2 == 0) and m.accent or m.accent:Lerp(Color3.fromRGB(120, 60, 255), 0.5), Material = Enum.Material.Glass, Transparency = 0.35 })
			if k % 3 == 0 then Build.light(block, m.accent, 14, 1) end
		end
	end
	for _, w in ipairs({ { Vector3.new(MapBuilder.SIZE + 10, 0.6, 0.6), Vector3.new(0, 5.2, HALF + 3) }, { Vector3.new(MapBuilder.SIZE + 10, 0.6, 0.6), Vector3.new(0, 5.2, -HALF - 3) }, { Vector3.new(0.6, 0.6, MapBuilder.SIZE + 10), Vector3.new(HALF + 3, 5.2, 0) }, { Vector3.new(0.6, 0.6, MapBuilder.SIZE + 10), Vector3.new(-HALF - 3, 5.2, 0) } }) do
		P(f, { Size = w[1], Position = o + w[2], Color = Color3.fromRGB(90, 240, 255), Material = NEON })
	end
	-- props around the arena: inner ring big ones, outer ring scattered
	local list = props:GetChildren()
	local function place(src, pos, height, faceCenter)
		local c = src:Clone()
		local ext = c:GetExtentsSize()
		if ext.Y > 0 then c:ScaleTo(c:GetScale() * height / math.max(ext.Y, ext.X * 0.6, ext.Z * 0.6)) end
		local cf, size = c:GetBoundingBox()
		local look = faceCenter and CFrame.lookAt(pos, Vector3.new(o.X, pos.Y, o.Z)) or CFrame.new(pos) * CFrame.Angles(0, math.random() * 6.28, 0)
		local target = look * CFrame.new(0, size.Y / 2, 0)
		c:PivotTo(target * cf:Inverse() * c:GetPivot())
		for _, d in ipairs(c:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanQuery = false
				d.CastShadow = false
			end
		end
		c.Parent = f
	end
	ring(12, HALF + 13, function(i, p) place(list[(i - 1) % #list + 1], o + p, 12, true) end)
	ring(9, HALF + 34, function(i, p) place(list[(i + 1) % #list + 1], o + p + Vector3.new(0, 0, 0), 18, false) end)
	-- floating sparkle hearts / stars like the concept art
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		local s = P(f, { Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Position = o + Vector3.new(math.cos(a) * (HALF + 8), 14 + (i % 3) * 3, math.sin(a) * (HALF + 8)), Color = i % 2 == 0 and m.accent or Color3.fromRGB(90, 240, 255), Material = NEON })
		Build.sparkles(s, s.Color)
	end
end

-- Hand-dressed arena scenes (AI-generated meshes placed in Studio): ServerStorage.ArenaScenes.<MapId>,
-- a Model authored around (0, 0, 0) = arena centre, floor top at y = 0. When one exists it replaces
-- the procedural theme; the play area stays the same 140 x 140 square with invisible walls.
local function buildScene(folder, origin, scene)
	local c = scene:Clone()
	c:PivotTo(CFrame.new(origin) * scene:GetPivot())
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	c.Parent = folder
	-- per-map lighting preset (attributes on the scene model) travels to the client on the arena folder
	for k, v in pairs(scene:GetAttributes()) do folder:SetAttribute(k, v) end
	local h, t = 12, 2
	for _, w in ipairs({
		{ Vector3.new(MapBuilder.SIZE + t * 2, h, t), Vector3.new(0, h / 2, HALF + t / 2) },
		{ Vector3.new(MapBuilder.SIZE + t * 2, h, t), Vector3.new(0, h / 2, -HALF - t / 2) },
		{ Vector3.new(t, h, MapBuilder.SIZE), Vector3.new(HALF + t / 2, h / 2, 0) },
		{ Vector3.new(t, h, MapBuilder.SIZE), Vector3.new(-HALF - t / 2, h / 2, 0) },
	}) do
		P(folder, { Name = "Wall", Size = w[1], Position = origin + w[2], Transparency = 1, CanCollide = true })
	end
end

function MapBuilder.build(mapDef, origin, parent)
	local folder = Instance.new("Folder")
	folder.Name = "Arena_" .. mapDef.id
	folder.Parent = parent
	local scenes = game:GetService("ServerStorage"):FindFirstChild("ArenaScenes")
	local scene = scenes and scenes:FindFirstChild(mapDef.id)
	if scene then
		P(folder, { Name = "Floor", Size = Vector3.new(MapBuilder.SIZE, 2, MapBuilder.SIZE), Position = origin + Vector3.new(0, -1, 0), Transparency = 1, CanCollide = true, CanQuery = true })
		buildScene(folder, origin, scene)
		return folder
	end
	P(folder, { Name = "Floor", Size = Vector3.new(MapBuilder.SIZE, 2, MapBuilder.SIZE), Position = origin + Vector3.new(0, -1, 0), Color = mapDef.floor, CanCollide = true, CanQuery = true })
	-- glowing border walls (players collide, enemies are kept in by code)
	local h, t = 10, 2
	for _, w in ipairs({
		{ Vector3.new(MapBuilder.SIZE + t * 2, h, t), Vector3.new(0, h / 2, HALF + t / 2) },
		{ Vector3.new(MapBuilder.SIZE + t * 2, h, t), Vector3.new(0, h / 2, -HALF - t / 2) },
		{ Vector3.new(t, h, MapBuilder.SIZE), Vector3.new(HALF + t / 2, h / 2, 0) },
		{ Vector3.new(t, h, MapBuilder.SIZE), Vector3.new(-HALF - t / 2, h / 2, 0) },
	}) do
		P(folder, { Size = w[1], Position = origin + w[2], Color = mapDef.accent, Material = NEON, Transparency = 0.55, CanCollide = true })
	end
	local lib = game:GetService("ReplicatedStorage"):FindFirstChild("MapProps")
	local props = lib and lib:FindFirstChild(mapDef.id)
	if props and #props:GetChildren() > 0 then
		MapBuilder.decorateWithProps(folder, origin, mapDef, props)
	else
		local theme = Theme[mapDef.id]
		if theme then theme(folder, origin, mapDef) end
	end
	-- a big ground plane under everything so props don't float in the void
	P(folder, { Size = Vector3.new(MapBuilder.SIZE + 200, 1, MapBuilder.SIZE + 200), Position = origin + Vector3.new(0, -2.6, 0), Color = mapDef.sky:Lerp(Color3.new(0, 0, 0), 0.4) })
	return folder
end

return MapBuilder
