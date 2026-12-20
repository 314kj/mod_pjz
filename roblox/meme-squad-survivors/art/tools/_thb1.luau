local m = workspace.ThumbB
local old = m:FindFirstChild("Actors") if old then old:Destroy() end
local f = Instance.new("Model") f.Name = "Actors" f.Parent = m
local O = Vector3.new(0, 6.2, 30000)
local HB = require(game.ServerScriptService.Modules.HamsterBuilder)
local E = require(game.ReplicatedStorage.Shared.Enemies).Types
local C = Color3.fromRGB
local cam = O + Vector3.new(6, 14, 96)
local function ham(def, scale, pos, look)
	local h, root = HB.build(def, scale, f, false)
	root.CFrame = CFrame.lookAt(O + pos + Vector3.new(0, 0.3, 0), Vector3.new(look.X, O.Y + pos.Y + 0.3, look.Z))
	for _, d in ipairs(h:GetDescendants()) do if d:IsA("BasePart") then d.Anchored = true end end
	return h
end
local hero = Vector3.new(-6, 0, 46)
ham({ name = "Hero", fur = C(246, 178, 100), belly = C(255, 240, 218), outfit = { "crown", "cape", "bandana" } }, 3.0, hero, cam)
-- swarm closing in from the back of the rug
local rng = Random.new(7)
local kinds = { "Chonk", "Knight", "Spitter", "Nugget", "Zombie", "Ninja", "Sumo", "Wizard", "Disco", "Bomber", "Roller", "Puffer", "Mini", "Frost" }
for i, k in ipairs(kinds) do
	local a = math.rad(-160 + (i - 1) / (#kinds - 1) * 140) -- arc behind hero
	local r = 20 + (i % 3) * 11 + rng:NextNumber(-3, 3)
	local p = hero + Vector3.new(math.cos(a) * r * 1.3, 0, math.sin(a) * r)
	ham(E[k] or E.Chonk, rng:NextNumber(1.5, 2.1), p, O + hero)
end
-- orbiting glowing seed blades around the hero + loose seeds on the rug
for i = 0, 7 do
	local a = i / 8 * math.pi * 2
	local s = Instance.new("Part") s.Anchored = true s.CanCollide = false s.CastShadow = false s.Shape = Enum.PartType.Ball s.Size = Vector3.new(2.2, 1.5, 4) s.Material = Enum.Material.Glass s.Transparency = 0.1
	s.Color = C(40, 200, 255)
	s.CFrame = CFrame.lookAt(O + hero + Vector3.new(math.cos(a) * 10, 4 + math.sin(a*2), math.sin(a) * 8), O + hero + Vector3.new(math.cos(a + 1.6) * 10, 4, math.sin(a + 1.6) * 8))
	s.Parent = f
	local l = Instance.new("PointLight") l.Range = 9 l.Brightness = 1.4 l.Color = C(120, 220, 255) l.Parent = s
end
for i = 1, 10 do
	local s = Instance.new("Part") s.Anchored = true s.CanCollide = false s.Shape = Enum.PartType.Ball s.Size = Vector3.new(1.3, 0.9, 1.9) s.Material = Enum.Material.Neon s.Color = C(255, 214, 110)
	s.Position = O + hero + Vector3.new(rng:NextNumber(-34, 34), 0.8, rng:NextNumber(-30, 22)) s.Parent = f
	local l = Instance.new("PointLight") l.Range = 7 l.Brightness = 1 l.Color = C(255, 210, 120) l.Parent = s
end

-- two enemies knocked flying
local k1 = ham(E.Nugget or E.Chonk, 1.6, Vector3.new(-26, 9, 38), O + hero) k1:PivotTo(k1:GetPivot() * CFrame.Angles(0.5, 0, 0.8))
local k2 = ham(E.Ninja or E.Chonk, 1.6, Vector3.new(16, 12, 34), O + hero) k2:PivotTo(k2:GetPivot() * CFrame.Angles(-0.4, 0, -0.9))
-- soft key light on the hero so the face reads
local a = Instance.new("Part") a.Anchored = true a.CanCollide = false a.Transparency = 1 a.Size = Vector3.one a.Position = O + hero + Vector3.new(8, 18, 22) a.Parent = f
local pl = Instance.new("PointLight") pl.Range = 34 pl.Brightness = 1.2 pl.Color = C(255, 226, 190) pl.Parent = a
for _, d in ipairs(workspace.ThumbB:GetDescendants()) do if d:IsA("BasePart") then d.Locked = true end end
if workspace:FindFirstChild("ThumbScene") then for _, d in ipairs(workspace.ThumbScene:GetDescendants()) do if d:IsA("BasePart") then d.Locked = true end end end
game.Selection:Set({})
return "actors ok"
