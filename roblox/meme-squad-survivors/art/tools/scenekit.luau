-- shared helpers for arena scene previews (Edit mode). Expects globals: ID, O
local CS = game:GetService("CollectionService")
local old = workspace:FindFirstChild(ID .. "Test") if old then old:Destroy() end
local f = Instance.new("Folder") f.Name = ID .. "Test" f.Parent = workspace
local C = Color3.fromRGB
local function P(props)
	local p = Instance.new(props.ClassName or "Part") props.ClassName = nil
	p.Anchored = true p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	p.Parent = f return p
end
-- place an AI mesh by prompt prefix, scaled to a target height (studs), standing on y
local function place(prefix, height, pos, yaw, maxW)
	-- source meshes live in ServerStorage.MeshLibrary (kept out of workspace so they never show up in the lobby)
	local pool = workspace:GetChildren()
	local lib = game.ServerStorage:FindFirstChild("MeshLibrary")
	if lib then for _, m in ipairs(lib:GetChildren()) do table.insert(pool, m) end end
	for _, m in ipairs(pool) do
		if m:IsA("Model") and m.Name:sub(1, #prefix) == prefix and CS:HasTag(m, "AssistantAIGeneratedAsset") then
			local c = m:Clone()
			local ext = c:GetExtentsSize()
			local k = height / ext.Y
			if maxW then k = math.min(k, maxW / math.max(ext.X, ext.Z)) end
			c:ScaleTo(c:GetScale() * k)
			c:PivotTo(CFrame.new(O + pos) * CFrame.Angles(0, math.rad(yaw or 0), 0))
			local cf, size = c:GetBoundingBox()
			c:PivotTo(c:GetPivot() + Vector3.new(0, (O.Y + pos.Y) - (cf.Position.Y - size.Y / 2), 0))
			for _, d in ipairs(c:GetDescendants()) do if d:IsA("BasePart") then d.Anchored = true d.CastShadow = true end end
			c.Parent = f
			return c
		end
	end
	warn("missing " .. prefix)
end
local function light(pos, range, brightness, color)
	local a = P({ Size = Vector3.one, Position = O + pos, Transparency = 1, CanCollide = false })
	local l = Instance.new("PointLight") l.Range = range l.Brightness = brightness l.Color = color l.Parent = a
end
