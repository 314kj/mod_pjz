-- Meme Squad Survivors: server game loop (arena, waves, enemies, auto weapons, XP/coins, shop)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

Players.CharacterAutoLoads = false

---------------------------------------------------------------- remotes / shared state
local Remotes = Instance.new("Folder")
Remotes.Name = "Remotes"
Remotes.Parent = ReplicatedStorage

local ShopAction = Instance.new("RemoteFunction")
ShopAction.Name = "ShopAction"
ShopAction.Parent = Remotes

local ShopOffer = Instance.new("RemoteEvent")
ShopOffer.Name = "ShopOffer"
ShopOffer.Parent = Remotes

local Notify = Instance.new("RemoteEvent")
Notify.Name = "Notify"
Notify.Parent = Remotes

local GameState = Instance.new("Folder")
GameState.Name = "GameState"
GameState:SetAttribute("State", "Lobby")
GameState:SetAttribute("Wave", 0)
GameState:SetAttribute("TimeLeft", 0)
GameState.Parent = ReplicatedStorage

local function setState(state, wave, timeLeft)
	GameState:SetAttribute("State", state)
	if wave then GameState:SetAttribute("Wave", wave) end
	if timeLeft then GameState:SetAttribute("TimeLeft", math.ceil(timeLeft)) end
end

---------------------------------------------------------------- arena
local HALF = Config.ARENA_SIZE / 2

local function makePart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	return p
end

local function buildArena()
	local old = workspace:FindFirstChild("Arena")
	if old then old:Destroy() end
	local arena = Instance.new("Folder")
	arena.Name = "Arena"
	arena.Parent = workspace

	makePart({ Name = "Floor", Size = Vector3.new(Config.ARENA_SIZE, 2, Config.ARENA_SIZE), Position = Vector3.new(0, -1, 0),
		Color = Color3.fromRGB(45, 40, 70), Material = Enum.Material.SmoothPlastic, Parent = arena })

	-- checker tiles so movement is readable on stream
	local tile = 20
	for x = -HALF + tile / 2, HALF - tile / 2, tile do
		for z = -HALF + tile / 2, HALF - tile / 2, tile do
			if ((x + z) / tile) % 2 == 0 then
				makePart({ Name = "Tile", Size = Vector3.new(tile, 0.1, tile), Position = Vector3.new(x, 0.05, z),
					Color = Color3.fromRGB(60, 52, 95), Material = Enum.Material.SmoothPlastic, CanCollide = false, Parent = arena })
			end
		end
	end

	local wallH, wallT = 12, 2
	local walls = {
		{ Vector3.new(Config.ARENA_SIZE + wallT * 2, wallH, wallT), Vector3.new(0, wallH / 2, HALF + wallT / 2) },
		{ Vector3.new(Config.ARENA_SIZE + wallT * 2, wallH, wallT), Vector3.new(0, wallH / 2, -HALF - wallT / 2) },
		{ Vector3.new(wallT, wallH, Config.ARENA_SIZE), Vector3.new(HALF + wallT / 2, wallH / 2, 0) },
		{ Vector3.new(wallT, wallH, Config.ARENA_SIZE), Vector3.new(-HALF - wallT / 2, wallH / 2, 0) },
	}
	for _, w in ipairs(walls) do
		makePart({ Name = "Wall", Size = w[1], Position = w[2], Color = Color3.fromRGB(255, 70, 160),
			Material = Enum.Material.Neon, Transparency = 0.3, Parent = arena })
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.Position = Vector3.new(0, 0.5, 0)
	spawn.Color = Color3.fromRGB(0, 200, 255)
	spawn.Material = Enum.Material.Neon
	spawn.Duration = 0
	spawn.Parent = arena
end

buildArena()

local EnemyFolder = Instance.new("Folder")
EnemyFolder.Name = "Enemies"
EnemyFolder.Parent = workspace

local FxFolder = Instance.new("Folder")
FxFolder.Name = "Fx"
FxFolder.Parent = workspace

---------------------------------------------------------------- player data
local data = {} -- [player] = {...}

local function weaponsString(d)
	local names = {}
	for _, w in ipairs(d.weapons) do
		table.insert(names, Config.Weapons[w.id].name)
	end
	return table.concat(names, ", ")
end

local function syncPlayer(player)
	local d = data[player]
	if not d then return end
	player:SetAttribute("Coins", d.coins)
	player:SetAttribute("XP", d.xp)
	player:SetAttribute("Level", d.level)
	player:SetAttribute("XPNeed", Config.xpForLevel(d.level))
	player:SetAttribute("Weapons", weaponsString(d))
	player:SetAttribute("Kills", d.kills)
	for stat, value in pairs(d.stats) do
		player:SetAttribute("Stat_" .. stat, value)
	end
end

local function newData()
	local stats = {}
	for k, v in pairs(Config.BaseStats) do
		stats[k] = v
	end
	return {
		stats = stats,
		weapons = { { id = "MicBlaster", last = 0 } },
		coins = 0,
		xp = 0,
		level = 1,
		kills = 0,
		alive = false,
		offer = {},
		rerollCost = Config.REROLL_BASE,
		ready = false,
		regenAcc = 0,
	}
end

local function getRoot(player)
	local char = player.Character
	if not char then return nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then
		return root, hum
	end
	return nil
end

local function applyStats(player)
	local d = data[player]
	local _, hum = getRoot(player)
	if not (d and hum) then return end
	local ratio = hum.Health / math.max(hum.MaxHealth, 1)
	hum.MaxHealth = d.stats.MaxHP
	hum.Health = math.clamp(ratio * d.stats.MaxHP, 1, d.stats.MaxHP)
	hum.WalkSpeed = d.stats.Speed
end

local function spawnPlayer(player)
	local d = data[player]
	if not d then return end
	player:LoadCharacter()
	local char = player.Character or player.CharacterAdded:Wait()
	local hum = char:WaitForChild("Humanoid")
	local defaultRegen = char:FindFirstChild("Health")
	if defaultRegen then defaultRegen:Destroy() end -- we do our own regen
	hum.MaxHealth = d.stats.MaxHP
	hum.Health = d.stats.MaxHP
	hum.WalkSpeed = d.stats.Speed
	d.alive = true
	hum.Died:Connect(function()
		local cur = data[player]
		if not cur or player.Character ~= char then return end -- old body replaced by a respawn
		cur.alive = false
		Notify:FireAllClients(player.DisplayName .. " โดนแบนชั่วคราว! จะกลับมารอบหน้า")
	end)
end

local function grantUpgrade(player, upgradeId)
	local d = data[player]
	local up = Config.Upgrades[upgradeId]
	d.stats[up.stat] += up.amount
	applyStats(player)
end

local function addXP(player, amount)
	local d = data[player]
	if not d then return end
	d.xp += amount
	while d.xp >= Config.xpForLevel(d.level) do
		d.xp -= Config.xpForLevel(d.level)
		d.level += 1
		local keys = {}
		for k in pairs(Config.Upgrades) do table.insert(keys, k) end
		local pick = keys[math.random(#keys)]
		grantUpgrade(player, pick)
		Notify:FireClient(player, "LEVEL UP! เลเวล " .. d.level .. " ได้ " .. Config.Upgrades[pick].name)
	end
end

Players.PlayerAdded:Connect(function(player)
	data[player] = newData()
	syncPlayer(player)
	local state = GameState:GetAttribute("State")
	if state ~= "Wave" then
		task.spawn(spawnPlayer, player)
	end -- joining mid-wave: spawn at next shop
end)

Players.PlayerRemoving:Connect(function(player)
	data[player] = nil
end)

---------------------------------------------------------------- enemies
local enemies = {} -- [part] = info
local enemyCount = 0
local orbs = {} -- [part] = {xp, coins}

local function spawnFx(fromPos, toPos, color, width)
	local dist = (toPos - fromPos).Magnitude
	if dist < 0.1 then return end
	local p = makePart({ Size = Vector3.new(width or 0.4, width or 0.4, dist), CFrame = CFrame.lookAt(fromPos, toPos) * CFrame.new(0, 0, -dist / 2),
		Color = color, Material = Enum.Material.Neon, CanCollide = false, CanQuery = false, CanTouch = false, Parent = FxFolder })
	Debris:AddItem(p, 0.08)
end

local function ringFx(pos, radius, color)
	local p = makePart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, radius * 2, radius * 2),
		CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = Enum.Material.Neon,
		Transparency = 0.6, CanCollide = false, CanQuery = false, CanTouch = false, Parent = FxFolder })
	Debris:AddItem(p, 0.12)
end

local function randomSpawnPos()
	for _ = 1, 15 do
		local pos = Vector3.new(math.random(-HALF + 5, HALF - 5), 0, math.random(-HALF + 5, HALF - 5))
		local ok = true
		for player in pairs(data) do
			local root = getRoot(player)
			if root and (Vector3.new(root.Position.X, 0, root.Position.Z) - pos).Magnitude < 30 then
				ok = false
				break
			end
		end
		if ok then return pos end
	end
	return Vector3.new(HALF - 5, 0, HALF - 5)
end

local function spawnEnemy(kind, wave)
	if enemyCount >= Config.MAX_ENEMIES then return end
	local def = Config.Enemies[kind]
	local scale = Config.enemyScale(wave)
	local pos = randomSpawnPos()
	local part = makePart({ Name = kind, Size = Vector3.new(def.size, def.size, def.size), Position = pos + Vector3.new(0, def.size / 2, 0),
		Color = def.color, Material = Enum.Material.SmoothPlastic, CanCollide = false, CanTouch = false, Parent = EnemyFolder })

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(120, 34)
	gui.StudsOffset = Vector3.new(0, def.size / 2 + 1.5, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 150
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 0.6, 0)
	label.BackgroundTransparency = 1
	label.Text = def.name
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Parent = gui
	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.new(1, 0, 0.25, 0)
	barBg.Position = UDim2.new(0, 0, 0.7, 0)
	barBg.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
	barBg.BorderSizePixel = 0
	barBg.Parent = gui
	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(1, 0, 1, 0)
	bar.BackgroundColor3 = Color3.fromRGB(255, 60, 60)
	bar.BorderSizePixel = 0
	bar.Parent = barBg
	gui.Parent = part

	local hp = def.hp * scale
	enemies[part] = {
		hp = hp, maxHp = hp, speed = def.speed, damage = def.damage * scale, xp = def.xp, coins = def.coins,
		radius = def.size / 2, lastHit = 0, bar = bar,
	}
	enemyCount += 1
end

local function dropOrb(pos, xp, coins)
	local orb = makePart({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.2, 1.2), Position = Vector3.new(pos.X, 1, pos.Z),
		Color = Color3.fromRGB(255, 215, 0), Material = Enum.Material.Neon, CanCollide = false, CanTouch = false, CanQuery = false, Parent = FxFolder })
	orbs[orb] = { xp = xp, coins = coins }
end

local function killEnemy(part, killer)
	local info = enemies[part]
	if not info then return end
	enemies[part] = nil
	enemyCount -= 1
	if killer and data[killer] then
		data[killer].kills += 1
	end
	dropOrb(part.Position, info.xp, info.coins)
	part:Destroy()
end

local function damageEnemy(part, amount, attacker)
	local info = enemies[part]
	if not info then return end
	info.hp -= amount
	info.bar.Size = UDim2.new(math.clamp(info.hp / info.maxHp, 0, 1), 0, 1, 0)
	if info.hp <= 0 then
		killEnemy(part, attacker)
	end
end

local function clearEnemies()
	for part in pairs(enemies) do
		part:Destroy()
	end
	enemies = {}
	enemyCount = 0
end

local function collectAllOrbs()
	-- leftover orbs at wave end are shared with everyone (keeps co-op friendly)
	local xp, coins = 0, 0
	for orb, o in pairs(orbs) do
		xp += o.xp
		coins += o.coins
		orb:Destroy()
	end
	orbs = {}
	for player, d in pairs(data) do
		d.coins += coins
		addXP(player, xp)
		syncPlayer(player)
	end
end

---------------------------------------------------------------- weapons
local function enemiesInRange(pos, range)
	local list = {}
	for part, info in pairs(enemies) do
		local dist = (Vector3.new(part.Position.X, pos.Y, part.Position.Z) - pos).Magnitude - info.radius
		if dist <= range then
			table.insert(list, { part = part, dist = dist })
		end
	end
	table.sort(list, function(a, b) return a.dist < b.dist end)
	return list
end

local function fireWeapon(player, d, root, w)
	local def = Config.Weapons[w.id]
	local dmg = def.damage * d.stats.DamageMult
	local origin = root.Position
	if def.kind == "aura" then
		local hits = enemiesInRange(origin, def.range)
		if #hits == 0 then return false end
		ringFx(origin - Vector3.new(0, 2.5, 0), def.range, def.color)
		for _, h in ipairs(hits) do
			damageEnemy(h.part, dmg, player)
		end
		return true
	end
	local hits = enemiesInRange(origin, def.range)
	if #hits == 0 then return false end
	if def.kind == "shot" then
		spawnFx(origin, hits[1].part.Position, def.color)
		damageEnemy(hits[1].part, dmg, player)
	elseif def.kind == "spread" then
		for i = 1, math.min(def.targets, #hits) do
			spawnFx(origin, hits[i].part.Position, def.color, 0.3)
			damageEnemy(hits[i].part, dmg, player)
		end
	elseif def.kind == "bomb" then
		local center = hits[1].part.Position
		spawnFx(origin, center, def.color, 0.6)
		ringFx(Vector3.new(center.X, 0.3, center.Z), def.radius, def.color)
		for _, h in ipairs(enemiesInRange(Vector3.new(center.X, origin.Y, center.Z), def.radius)) do
			damageEnemy(h.part, dmg, player)
		end
	end
	return true
end

---------------------------------------------------------------- per-frame update
local running = false -- true only during a wave

RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()

	-- regen (any phase while alive)
	for player, d in pairs(data) do
		local _, hum = getRoot(player)
		if hum and d.stats.Regen > 0 then
			hum.Health = math.min(hum.MaxHealth, hum.Health + d.stats.Regen * dt)
		end
	end

	if not running then return end

	-- collect alive roots once
	local roots = {}
	for player, d in pairs(data) do
		local root, hum = getRoot(player)
		if root and d.alive then
			table.insert(roots, { player = player, root = root, hum = hum, d = d })
		end
	end
	if #roots == 0 then return end

	-- enemies chase nearest player, hurt on contact
	local parts, cframes = {}, {}
	for part, info in pairs(enemies) do
		local pos = part.Position
		local best, bestDist = nil, math.huge
		for _, r in ipairs(roots) do
			local dist = (Vector3.new(r.root.Position.X, pos.Y, r.root.Position.Z) - pos).Magnitude
			if dist < bestDist then
				best, bestDist = r, dist
			end
		end
		if best then
			local target = Vector3.new(best.root.Position.X, pos.Y, best.root.Position.Z)
			local dir = target - pos
			if dir.Magnitude > 0.05 then
				local step = math.min(info.speed * dt, dir.Magnitude)
				local newPos = pos + dir.Unit * step
				table.insert(parts, part)
				table.insert(cframes, CFrame.lookAt(newPos, target))
			end
			if bestDist <= info.radius + 2 and now - info.lastHit >= 0.8 then
				info.lastHit = now
				best.hum:TakeDamage(info.damage)
			end
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end

	-- auto weapons
	for _, r in ipairs(roots) do
		for _, w in ipairs(r.d.weapons) do
			local def = Config.Weapons[w.id]
			if now - w.last >= def.cooldown / r.d.stats.AttackSpeedMult then
				if fireWeapon(r.player, r.d, r.root, w) then
					w.last = now
				end
			end
		end
	end

	-- orbs: pulled toward players in pickup range
	for orb, o in pairs(orbs) do
		for _, r in ipairs(roots) do
			local flat = Vector3.new(r.root.Position.X, orb.Position.Y, r.root.Position.Z)
			local dist = (flat - orb.Position).Magnitude
			if dist < 3 then
				r.d.coins += o.coins
				addXP(r.player, o.xp)
				syncPlayer(r.player)
				orbs[orb] = nil
				orb:Destroy()
				break
			elseif dist < r.d.stats.PickupRange then
				orb.Position += (flat - orb.Position).Unit * math.min(40 * dt, dist)
				break
			end
		end
	end
end)

---------------------------------------------------------------- shop
local function buildOffer(player)
	local d = data[player]
	local pool = {}
	if #d.weapons < Config.MAX_WEAPONS then
		for id in pairs(Config.Weapons) do
			if Config.Weapons[id].price > 0 then
				table.insert(pool, { kind = "weapon", id = id })
			end
		end
	end
	for id in pairs(Config.Upgrades) do
		table.insert(pool, { kind = "upgrade", id = id })
	end
	-- slot 1 is always a weapon while there is room, so builds keep growing
	local weaponIdx = {}
	for i, entry in ipairs(pool) do
		if entry.kind == "weapon" then table.insert(weaponIdx, i) end
	end
	local offer = {}
	for i = 1, Config.SHOP_SLOTS do
		if #pool == 0 then break end
		local idx = (i == 1 and #weaponIdx > 0) and weaponIdx[math.random(#weaponIdx)] or math.random(#pool)
		local pick = table.remove(pool, idx)
		local def = pick.kind == "weapon" and Config.Weapons[pick.id] or Config.Upgrades[pick.id]
		local wave = GameState:GetAttribute("Wave")
		offer[i] = {
			kind = pick.kind, id = pick.id, name = def.name, desc = def.desc,
			price = math.floor(def.price * (1 + wave * 0.08)), sold = false,
		}
	end
	d.offer = offer
	ShopOffer:FireClient(player, offer, d.rerollCost)
end

ShopAction.OnServerInvoke = function(player, action, arg)
	local d = data[player]
	if not d or GameState:GetAttribute("State") ~= "Shop" then
		return false, "ร้านปิดอยู่"
	end
	if action == "buy" then
		local item = d.offer[tonumber(arg) or 0]
		if not item or item.sold then return false, "ของหมดแล้ว" end
		if d.coins < item.price then return false, "เหรียญไม่พอ" end
		if item.kind == "weapon" then
			if #d.weapons >= Config.MAX_WEAPONS then return false, "อาวุธเต็มแล้ว (6)" end
			table.insert(d.weapons, { id = item.id, last = 0 })
		else
			grantUpgrade(player, item.id)
		end
		d.coins -= item.price
		item.sold = true
		syncPlayer(player)
		ShopOffer:FireClient(player, d.offer, d.rerollCost)
		return true, "ซื้อ " .. item.name
	elseif action == "reroll" then
		if d.coins < d.rerollCost then return false, "เหรียญไม่พอ" end
		d.coins -= d.rerollCost
		d.rerollCost += 1
		syncPlayer(player)
		buildOffer(player)
		return true, "สุ่มใหม่แล้ว"
	elseif action == "ready" then
		d.ready = true
		return true, "พร้อมแล้ว รอเพื่อน..."
	end
	return false, "?"
end

---------------------------------------------------------------- game loop
local function anyPlayers()
	return next(data) ~= nil
end

local function anyAlive()
	for _, d in pairs(data) do
		if d.alive then return true end
	end
	return false
end

local function allReady()
	for _, d in pairs(data) do
		if not d.ready then return false end
	end
	return true
end

local function respawnAll()
	for player, d in pairs(data) do
		if not d.alive or not getRoot(player) then
			task.spawn(spawnPlayer, player)
		else
			local _, hum = getRoot(player)
			hum.Health = hum.MaxHealth
		end
	end
end

local function resetRun()
	clearEnemies()
	for orb in pairs(orbs) do orb:Destroy() end
	orbs = {}
	for player in pairs(data) do
		data[player] = newData()
		syncPlayer(player)
	end
end

local function runWave(wave)
	setState("Wave", wave, Config.waveDuration(wave))
	respawnAll()
	task.wait(1)
	running = true
	if Config.isBossWave(wave) then
		spawnEnemy("BanHammer", wave)
		Notify:FireAllClients("⚠ BOSS: Ban Hammer มาแล้ว!")
	end
	local endTime = os.clock() + Config.waveDuration(wave)
	local nextSpawn = 0
	local playerCount = 0
	for _ in pairs(data) do playerCount += 1 end
	while os.clock() < endTime do
		if not anyAlive() then
			running = false
			return false
		end
		if os.clock() >= nextSpawn then
			nextSpawn = os.clock() + Config.spawnInterval(wave)
			local pool = Config.enemyPool(wave)
			local total = 0
			for _, e in ipairs(pool) do total += e[2] end
			-- more players = more enemies per tick
			local perTick = (1 + wave * 0.35) * (0.5 + playerCount * 0.5)
			for _ = 1, math.max(1, math.floor(perTick)) do
				local roll = math.random() * total
				for _, e in ipairs(pool) do
					roll -= e[2]
					if roll <= 0 then
						spawnEnemy(e[1], wave)
						break
					end
				end
			end
		end
		setState("Wave", wave, endTime - os.clock())
		task.wait(0.1)
	end
	running = false
	clearEnemies()
	collectAllOrbs()
	return true
end

local function runShop(wave)
	respawnAll()
	for player, d in pairs(data) do
		d.ready = false
		d.rerollCost = Config.REROLL_BASE
		buildOffer(player)
	end
	local endTime = os.clock() + Config.SHOP_TIME
	while os.clock() < endTime and not allReady() do
		setState("Shop", wave, endTime - os.clock())
		task.wait(0.2)
	end
end

task.spawn(function()
	while true do
		while not anyPlayers() do task.wait(1) end
		resetRun()
		respawnAll()
		local lobbyEnd = os.clock() + Config.LOBBY_TIME
		while os.clock() < lobbyEnd do
			setState("Lobby", 0, lobbyEnd - os.clock())
			task.wait(0.2)
		end

		local wave = 1
		while true do
			local survived = runWave(wave)
			if not survived then
				setState("GameOver", wave, 6)
				Notify:FireAllClients("GAME OVER! รอดถึง Wave " .. wave)
				task.wait(6)
				break
			end
			if wave >= 20 then
				setState("Victory", wave, 8)
				Notify:FireAllClients("🎉 ชนะ! รอดครบ 20 Wave")
				task.wait(8)
				break
			end
			runShop(wave)
			wave += 1
		end
	end
end)
