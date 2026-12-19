-- helpers for editing a loaded <ID>Test folder. Expects f, O
local C = Color3.fromRGB
local function M(prefix) for _, c in ipairs(f:GetChildren()) do if c:IsA("Model") and c.Name:sub(1, #prefix) == prefix then return c end end warn("no " .. prefix) end
local function each(prefix, fn) for _, c in ipairs(f:GetChildren()) do if c:IsA("Model") and c.Name:sub(1, #prefix) == prefix then fn(c) end end end
local function scale(m, k) if not m then return end local cf, s = m:GetBoundingBox() local bottom = cf.Position.Y - s.Y / 2 m:ScaleTo(m:GetScale() * k) local cf2, s2 = m:GetBoundingBox() m:PivotTo(m:GetPivot() + Vector3.new(0, bottom - (cf2.Position.Y - s2.Y / 2), 0)) end
local function move(m, d) if m then m:PivotTo(m:GetPivot() + d) end end
local function L(cls, pos, range, bright, col, shadows, props, aim)
	local a = Instance.new("Part") a.Anchored = true a.Size = Vector3.one a.Transparency = 1 a.CanCollide = false a.CastShadow = false
	a.CFrame = aim and CFrame.lookAt(O + pos, O + aim) or CFrame.new(O + pos) a.Name = "PatchLight" a.Parent = f
	local l = Instance.new(cls) l.Range = range l.Brightness = bright l.Color = col l.Shadows = shadows or false
	for k, v in pairs(props or {}) do l[k] = v end l.Parent = a return l
end
local function recolorParts(from, to) for _, p in ipairs(f:GetChildren()) do if p:IsA("BasePart") and p.BrickColor == BrickColor.new(from) then p.Color = to end end end
