-- preview-only seeds + enemy hamsters on the play area (folder PreviewCast, never saved into the scene). Expects O
local old = workspace:FindFirstChild("PreviewCast") if old then old:Destroy() end
local f = Instance.new("Folder") f.Name = "PreviewCast" f.Parent = workspace
local SS = game:GetService("ServerScriptService")
local Enemies = require(game.ReplicatedStorage.Shared.Enemies)
local HB = require(SS.Modules.HamsterBuilder)
local rng = Random.new(3)
local i = 0
local list = {} for _, d in pairs(Enemies.Types) do table.insert(list, d) end table.sort(list, function(a, b) return (a.wave or 0) < (b.wave or 0) end)
for _, def in ipairs(list) do
	i += 1 if i > 14 then break end
	local a = i / 14 * math.pi * 2
	local ok, model, root = pcall(HB.build, Enemies.skinned(def, MAPID), def.size or 1, f, false)
	if ok and root then
		local p = O + Vector3.new(math.cos(a) * 34 + rng:NextNumber(-6, 6), 0, math.sin(a) * 30 + rng:NextNumber(-6, 6))
		root.CFrame = CFrame.lookAt(p + Vector3.new(0, 2 * (def.size or 1), 0), O + Vector3.new(0, 2 * (def.size or 1), 0))
		for _, d in ipairs(model:GetDescendants()) do if d:IsA("BasePart") then d.Anchored = true end end
	end
end
for k, v in ipairs({ {-56, 20}, {-46, -24}, {50, -34}, {60, 12}, {-20, 56}, {30, 58}, {4, -54}, {-62, 50} }) do
	local p = Instance.new("Part") p.Shape = Enum.PartType.Ball p.Size = Vector3.new(4, 2.4, 6) p.Anchored = true p.CanCollide = false
	p.Material = Enum.Material.Neon p.Color = Color3.fromRGB(255, 214, 120) p.Position = O + Vector3.new(v[1], 1.6, v[2]) p.Orientation = Vector3.new(0, k * 40, 0) p.Parent = f
	local l = Instance.new("PointLight") l.Range = 8 l.Brightness = 0.6 l.Color = Color3.fromRGB(255, 200, 110) l.Parent = p
end
return "cast " .. i
