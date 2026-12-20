local old = workspace:FindFirstChild("ThumbScene") if old then old:Destroy() end
local f = Instance.new("Model") f.Name = "ThumbScene" f.Parent = workspace
local tmp = game.ServerScriptService.Modules.LobbyTree:Clone() tmp.Name = "LTThumb" tmp.Parent = game.ServerScriptService.Modules
local LT = require(tmp) tmp:Destroy()
LT.build(f)
local HB = require(game.ServerScriptService.Modules.HamsterBuilder)
local Enemies = require(game.ReplicatedStorage.Shared.Enemies)
local C = Color3.fromRGB
local function ham(def, scale, pos, look)
	local m, root = HB.build(def, scale, f, false)
	root.CFrame = CFrame.lookAt(pos + Vector3.new(0, 0.3, 0), Vector3.new(look.X, pos.Y + 0.3, look.Z))
	for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.Anchored = true end end
	return m
end
local cam = Vector3.new(-6, 9, 46)
-- hero: a big brave hamster with a cape and crown, facing the camera, glowing door behind
ham({ name = "Hero", fur = C(246, 178, 100), belly = C(255, 240, 218), outfit = { "crown", "cape", "bandana" } }, 3.3, Vector3.new(-14, 0, 2), cam)
ham(Enemies.Types.Chonk, 1.6, Vector3.new(-15, 0, -16), cam)
ham(Enemies.Types.Knight or Enemies.Types.Chonk, 1.7, Vector3.new(16, 0, -18), cam)
ham(Enemies.Types.Spitter or Enemies.Types.Chonk, 1.4, Vector3.new(-26, 0, -30), cam)
ham(Enemies.Types.Nugget or Enemies.Types.Chonk, 1.3, Vector3.new(27, 0, -32), cam)
-- glowing seeds floating near the hero
for i = 1, 7 do
	local a = i / 7 * math.pi * 2
	local s = Instance.new("Part") s.Anchored = true s.CanCollide = false s.Shape = Enum.PartType.Ball s.Size = Vector3.new(1.6, 1.1, 2.3) s.Material = Enum.Material.Neon s.Color = C(255, 214, 110)
	s.Position = Vector3.new(-14 + math.cos(a) * 12, 2 + (i % 3) * 2.5, 4 + math.sin(a) * 6) s.Parent = f
	local l = Instance.new("PointLight") l.Range = 8 l.Brightness = 1 l.Color = C(255, 210, 120) l.Parent = s
end
f.WorldPivot = CFrame.new() f:PivotTo(CFrame.new(0, 0, 20000))
return "scene ok"
