-- clone ServerStorage.ArenaScenes[ID] into workspace as <ID>Test at O (editable copy; save back with savescene). Expects ID, O
local old = workspace:FindFirstChild(ID .. "Test") if old then old:Destroy() end
local src = game.ServerStorage.ArenaScenes:FindFirstChild(ID)
local m = src:Clone()
m.Parent = workspace
m:PivotTo(CFrame.new(O) * m:GetPivot())
local f = Instance.new("Folder") f.Name = ID .. "Test" f.Parent = workspace
for _, c in ipairs(m:GetChildren()) do c.Parent = f end
for k, v in pairs(m:GetAttributes()) do f:SetAttribute(k, v) end
m:Destroy()
LOADED = #f:GetChildren()
