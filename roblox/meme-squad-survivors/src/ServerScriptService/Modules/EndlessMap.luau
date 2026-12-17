-- Endless mode world: an unbounded floor streamed in chunks around the players, themed by the chosen map,
-- with scattered obstacles (map props when the map has them, simple themed shapes otherwise).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Build = require(ReplicatedStorage.Shared.Build)

local EndlessMap = {}

local CHUNK = 72
local VIEW = 2 -- chunks loaded in every direction around each player
local NEON = Enum.Material.Neon

local function P(parent, props)
	props.Parent = parent
	props.Anchored = true
	if props.CanCollide == nil then props.CanCollide = true end -- floor and obstacles are solid
	return Build.part(props)
end

local function key(cx, cz) return cx .. "," .. cz end

function EndlessMap.start(run)
	run.endless = true
	run.chunks = {}
	run.obstacles = {}
	run.chunkSeed = run.rng:NextInteger(1, 1e6)
	run.chunkFolder = Instance.new("Folder")
	run.chunkFolder.Name = "Endless"
	run.chunkFolder.Parent = run.folder
	local lib = ReplicatedStorage:FindFirstChild("MapProps")
	run.propList = lib and lib:FindFirstChild(run.map.id) and lib[run.map.id]:GetChildren() or {}
	-- load the area around the start point right away
	EndlessMap.update(run, { run.origin })
end

local function buildChunk(run, cx, cz)
	local m = run.map
	local o = run.origin + Vector3.new(cx * CHUNK, 0, cz * CHUNK)
	local f = Instance.new("Model")
	f.Name = key(cx, cz)
	local dark = (cx + cz) % 2 == 0
	P(f, { Size = Vector3.new(CHUNK, 1, CHUNK), Position = o + Vector3.new(0, -0.5, 0), Color = dark and m.floor or m.floor:Lerp(Color3.new(1, 1, 1), 0.08), Material = Enum.Material.SmoothPlastic })
	-- neon seams along two edges make a glowing grid as you run
	P(f, { Size = Vector3.new(CHUNK, 0.12, 0.35), Position = o + Vector3.new(0, 0.06, -CHUNK / 2), Color = m.accent, Material = NEON, Transparency = 0.45, CanCollide = false })
	P(f, { Size = Vector3.new(0.35, 0.12, CHUNK), Position = o + Vector3.new(-CHUNK / 2, 0.06, 0), Color = m.accent, Material = NEON, Transparency = 0.45, CanCollide = false })
	-- obstacles (none right at the start point)
	local obs = {}
	local rng = Random.new(run.chunkSeed + cx * 73856 + cz * 19349)
	local n = (math.abs(cx) + math.abs(cz) <= 0) and 0 or rng:NextInteger(0, 3)
	for _ = 1, n do
		local pos = o + Vector3.new(rng:NextNumber(-CHUNK / 2 + 8, CHUNK / 2 - 8), 0, rng:NextNumber(-CHUNK / 2 + 8, CHUNK / 2 - 8))
		local size = rng:NextNumber(4, 9)
		if #run.propList > 0 and rng:NextNumber() < 0.7 then
			local src = run.propList[rng:NextInteger(1, #run.propList)]
			local c = src:Clone()
			local ext = c:GetExtentsSize()
			if ext.Y > 0 then c:ScaleTo(c:GetScale() * size / math.max(ext.Y, ext.X * 0.6, ext.Z * 0.6)) end
			local cf, sz = c:GetBoundingBox()
			c:PivotTo(CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber() * 6.28, 0) * CFrame.new(0, sz.Y / 2, 0) * cf:Inverse() * c:GetPivot())
			for _, d in ipairs(c:GetDescendants()) do
				if d:IsA("BasePart") then d.Anchored = true d.CanCollide = true end
			end
			c.Parent = f
			local _, s2 = c:GetBoundingBox()
			table.insert(obs, { pos = pos, r = math.max(s2.X, s2.Z) * 0.45 })
		else
			local color = rng:NextNumber() < 0.5 and m.accent or m.accent:Lerp(m.floor, 0.5)
			local shape = rng:NextInteger(1, 3)
			if shape == 1 then
				P(f, { Size = Vector3.new(size, size * 0.8, size), CFrame = CFrame.new(pos + Vector3.new(0, size * 0.4, 0)) * CFrame.Angles(0, rng:NextNumber() * 6.28, 0), Color = color, Material = Enum.Material.Glass, Transparency = 0.15 })
			elseif shape == 2 then
				P(f, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(size * 1.2, size * 0.8, size * 0.8), CFrame = CFrame.new(pos + Vector3.new(0, size * 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = Enum.Material.SmoothPlastic })
			else
				P(f, { Shape = Enum.PartType.Ball, Size = Vector3.new(size, size, size), Position = pos + Vector3.new(0, size * 0.45, 0), Color = color, Material = Enum.Material.Glass, Transparency = 0.1 })
			end
			table.insert(obs, { pos = pos, r = size * 0.55 })
		end
	end
	f.Parent = run.chunkFolder
	run.chunks[key(cx, cz)] = f
	run.obstacles[key(cx, cz)] = obs
end

-- stream chunks around the given positions; unload chunks nobody is near
function EndlessMap.update(run, positions)
	local want = {}
	for _, pos in ipairs(positions) do
		local rel = pos - run.origin
		local pcx, pcz = math.floor(rel.X / CHUNK + 0.5), math.floor(rel.Z / CHUNK + 0.5)
		for dx = -VIEW, VIEW do
			for dz = -VIEW, VIEW do
				want[key(pcx + dx, pcz + dz)] = { pcx + dx, pcz + dz }
			end
		end
	end
	for k, c in pairs(want) do
		if not run.chunks[k] then buildChunk(run, c[1], c[2]) end
	end
	for k, model in pairs(run.chunks) do
		if not want[k] then
			model:Destroy()
			run.chunks[k] = nil
			run.obstacles[k] = nil
		end
	end
end

-- keep enemies from walking through obstacles
function EndlessMap.pushOut(run, pos, radius)
	local rel = pos - run.origin
	local cx, cz = math.floor(rel.X / CHUNK + 0.5), math.floor(rel.Z / CHUNK + 0.5)
	for dx = -1, 1 do
		for dz = -1, 1 do
			local list = run.obstacles[key(cx + dx, cz + dz)]
			if list then
				for _, o in ipairs(list) do
					local d = Vector3.new(pos.X - o.pos.X, 0, pos.Z - o.pos.Z)
					local minD = o.r + (radius or 1)
					if d.Magnitude < minD then
						pos = d.Magnitude > 0.01 and (Vector3.new(o.pos.X, pos.Y, o.pos.Z) + d.Unit * minD) or (pos + Vector3.new(minD, 0, 0))
					end
				end
			end
		end
	end
	return pos
end

-- a spawn point on a ring around one of the players
function EndlessMap.spawnPoint(run, rng)
	local alive = {}
	for _, ps in pairs(run.players) do
		if ps.alive and ps.root then table.insert(alive, ps.root.Position) end
	end
	if #alive == 0 then return run.origin end
	local c = alive[rng:NextInteger(1, #alive)]
	local a = rng:NextNumber() * math.pi * 2
	local r = rng:NextNumber(34, 52)
	return EndlessMap.pushOut(run, Vector3.new(c.X + math.cos(a) * r, run.origin.Y, c.Z + math.sin(a) * r), 2)
end

return EndlessMap
