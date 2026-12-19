-- Small helpers for building models out of primitive parts.
local Build = {}

function Build.part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	local parent = props.Parent
	props.Parent = nil
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = parent
	return p
end

-- a model with an anchored invisible root; everything else is welded to it,
-- so moving the root's CFrame moves the whole model.
function Build.rig(name, rootSize, parent)
	local model = Instance.new("Model")
	model.Name = name
	local root = Build.part({ Name = "Root", Size = rootSize or Vector3.new(1, 1, 1), Transparency = 1, Parent = model })
	model.PrimaryPart = root
	model.Parent = parent
	return model, root
end

local function weld(root, p)
	p.Anchored = false
	p.Massless = true
	local w = Instance.new("WeldConstraint")
	w.Part0 = root
	w.Part1 = p
	w.Parent = p
end

-- shape: "ball" (ellipsoid), "block", "cyl" (cylinder along local Y), "wedge"
function Build.piece(model, shape, size, offset, color, opts)
	opts = opts or {}
	local root = model.PrimaryPart
	local p
	if shape == "wedge" then
		p = Instance.new("WedgePart")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
	else
		p = Build.part({})
	end
	p.Name = opts.name or shape
	p.Color = color
	p.Material = opts.material or Enum.Material.SmoothPlastic
	p.Transparency = opts.transparency or 0
	p.Reflectance = opts.reflectance or 0
	if shape == "ball" then
		p.Size = size
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	elseif shape == "cyl" then
		-- roblox cylinders run along X; rotate so the given size.Y is the height
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(size.Y, size.X, size.Z)
		offset = offset * CFrame.Angles(0, 0, math.rad(90))
	else
		p.Size = size
	end
	p.CFrame = root.CFrame * offset
	p.Parent = model
	weld(root, p)
	return p
end

function Build.light(part, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range or 8
	l.Brightness = brightness or 1
	l.Parent = part
	return l
end

function Build.sparkles(part, color)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(color)
	-- start small, peak early, shrink to zero; fade in/out so particles never pop
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.15, 0.55), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(0.6, 1.2)
	pe.Rate = 6
	pe.Speed = NumberRange.new(1, 3)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.LightEmission = 1
	pe.Parent = part
	return pe
end

function Build.billboard(part, text, color, offsetY, size)
	local gui = Instance.new("BillboardGui")
	gui.Size = size or UDim2.fromOffset(160, 30)
	gui.StudsOffset = Vector3.new(0, offsetY or 3, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 120
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0
	l.TextStrokeColor3 = Color3.fromRGB(40, 0, 60)
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Name = "Label"
	l.Parent = gui
	gui.Parent = part
	return gui
end

return Build
