-- One "run" = one arena instance with its own players, waves, enemies, shop.
-- Several runs can happen at once in one server (each in its own arena slot).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage.Shared
local Stats = require(Shared.Stats)
local Num = require(Shared.Num)
local Rarity = require(Shared.Rarity)
local Items = require(Shared.Items)
local Weapons = require(Shared.Weapons)
local Enemies = require(Shared.Enemies)
local Pets = require(Shared.Pets)
local Meta = require(Shared.Meta)

local Build = require(game:GetService("ReplicatedStorage").Shared.Build)
local HamsterBuilder = require(script.Parent.HamsterBuilder)
local PetBuilder = require(game:GetService("ReplicatedStorage").Shared.PetBuilder)
local MapBuilder = require(script.Parent.MapBuilder)
local EndlessMap = require(script.Parent.EndlessMap)
local DataService = require(script.Parent.DataService)
local Analytics = require(script.Parent.Analytics)

local RunManager = {}
local petSkill -- defined further down
RunManager.runs = {} -- [id] = run
RunManager.byPlayer = {} -- [player] = run
RunManager.push = nil -- set by Main: function(player, topic, data)
RunManager.onRunEnded = Instance.new("BindableEvent")
RunManager.isVIP = function() return false end -- set by Monetization
RunManager.isSub = function() return false end -- set by Monetization
RunManager.hasAutoMagnet = function() return false end -- set by Monetization
RunManager.onBadgeCheck = nil -- function(player): set by Main

---------------------------------------------------------------- run time (fast-forward)
-- Each run has its own clock so Solo / Friends runs can be sped up (x1.5, x2) without touching other runs.
-- clock() returns the clock of the run currently being processed; every entry point sets CUR first.
RunManager.SPEEDS = { 1, 1.5, 2 }
local CUR = os.clock()
local function clock() return CUR end
local function speedOf(run)
	return (run.state == "Wave" and run.speed) or 1 -- shop / level-up time always runs at normal speed
end
local function sync(run)
	if run then CUR = run.clock or os.clock() end
end
local function runDelay(run, t, fn, ...)
	return task.delay((t or 0) / speedOf(run), function(...)
		sync(run)
		fn(...)
	end, ...)
end
local function runWait(run, t) -- wait in real time, then continue on this run's clock
	task.wait(t)
	sync(run)
end

local NEON = Enum.Material.Neon
-- every enemy attack uses the same danger red so players always know what to dodge
-- (defined up here: killEnemy uses it, and a later `local` made it nil there)
local DANGER = Color3.fromRGB(255, 30, 50)
local DANGER_EDGE = Color3.fromRGB(255, 220, 220)
local HALF = MapBuilder.SIZE / 2
local ARENA_Z = 3000
local SLOT_SPACING = 600
-- keep a point inside the arena (endless runs have no edges)
local function bound(run, p, margin)
	if run.endless then return Vector3.new(p.X, run.origin.Y, p.Z) end
	return Vector3.new(math.clamp(p.X, run.origin.X - HALF + margin, run.origin.X + HALF - margin), run.origin.Y, math.clamp(p.Z, run.origin.Z - HALF + margin, run.origin.Z + HALF - margin))
end
local MAX_ENEMIES = 110
local nextId = 0
local usedSlots = {}

-- level-up card values per rarity (toned down ~45% on 2026-12-17: builds were snowballing too fast)
local LEVEL_UPS = {
	MaxHP = { 2, 4, 6, 8 }, Regen = { 1, 1, 2, 3 }, LifeSteal = { 1, 1, 2, 2 }, Damage = { 3, 5, 7, 9 },
	AttackSpeed = { 3, 5, 8, 10 }, Crit = { 2, 3, 4, 5 }, Range = { 1, 2, 3, 4 }, Armor = { 1, 1, 2, 2 },
	Dodge = { 2, 3, 4, 6 }, Speed = { 2, 3, 5, 6 }, Sanity = { 3, 5, 8, 10 }, Harvest = { 3, 5, 6, 8 },
	Pickup = { 2, 4, 6, 8 }, PetPower = { 3, 5, 8, 10 },
}
-- enemy toughness on top of the wave/mode/difficulty scaling
local ENEMY_HP_MULT = 1.4
local ENEMY_DMG_MULT = 1.35
local LEVEL_UP_KEYS = {}
for k in pairs(LEVEL_UPS) do table.insert(LEVEL_UP_KEYS, k) end
table.sort(LEVEL_UP_KEYS)

local function flat(v) return Vector3.new(v.X, 0, v.Z) end

---------------------------------------------------------------- fx helpers (server-side neon parts, short lived)
local FX = workspace:FindFirstChild("RunFx") or Instance.new("Folder")
FX.Name = "RunFx"
FX.Parent = workspace

local function fxBeam(a, b, color, width, life)
	local d = (b - a).Magnitude
	if d < 0.1 then return end
	local p = Build.part({ Size = Vector3.new(width or 0.4, width or 0.4, d), CFrame = CFrame.lookAt(a, b) * CFrame.new(0, 0, -d / 2), Color = color, Material = NEON, Parent = FX })
	Debris:AddItem(p, life or 0.08)
	return p
end

local function fxRing(pos, radius, color, life, transp)
	local p = Build.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, radius * 2, radius * 2), CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = NEON, Transparency = transp or 0.55, Parent = FX })
	Debris:AddItem(p, life or 0.15)
	return p
end

-- three-layer explosion: one white flash bigger than the blast, a ground shockwave ring,
-- fire that is gone in 0.5s and smoke that hangs for ~3s
local TweenService = game:GetService("TweenService")
local function fxExplosion(pos, radius, color)
	local flash = Build.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * radius * 2.4, Position = pos + Vector3.new(0, 1.5, 0), Color = Color3.new(1, 1, 1), Material = NEON, Transparency = 0.15, Parent = FX })
	TweenService:Create(flash, TweenInfo.new(0.12), { Transparency = 1 }):Play()
	Debris:AddItem(flash, 0.15)
	local ring = Build.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 1, 1), CFrame = CFrame.new(pos.X, pos.Y - 1.6, pos.Z) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = NEON, Transparency = 0.2, Parent = FX })
	TweenService:Create(ring, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.3, radius * 2.6, radius * 2.6), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.4)
	local holder = Build.part({ Size = Vector3.one, Position = pos + Vector3.new(0, 1, 0), Transparency = 1, Parent = FX })
	local fire = Instance.new("ParticleEmitter")
	fire.Texture = "rbxasset://textures/particles/fire_main.dds"
	fire.Color = ColorSequence.new(Color3.fromRGB(255, 230, 140), color)
	fire.LightEmission = 1
	fire.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, radius * 0.4), NumberSequenceKeypoint.new(0.2, radius * 0.9), NumberSequenceKeypoint.new(1, 0) })
	fire.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.15, 0), NumberSequenceKeypoint.new(1, 1) })
	fire.Lifetime = NumberRange.new(0.3, 0.5)
	fire.Speed = NumberRange.new(radius * 2, radius * 4)
	fire.SpreadAngle = Vector2.new(180, 180)
	fire.Rate = 0
	fire.Parent = holder
	fire:Emit(18)
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromRGB(90, 80, 90))
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, radius * 0.5), NumberSequenceKeypoint.new(1, radius * 1.4) })
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.45), NumberSequenceKeypoint.new(1, 1) })
	smoke.Lifetime = NumberRange.new(2.4, 3)
	smoke.Speed = NumberRange.new(1, 3)
	smoke.SpreadAngle = Vector2.new(180, 30)
	smoke.Rate = 0
	smoke.Parent = holder
	smoke:Emit(8)
	Debris:AddItem(holder, 3.2)
end
RunManager.fxExplosion = fxExplosion

local function fxPop(pos, color)
	local p = Build.part({ Size = Vector3.new(1, 1, 1), Position = pos, Transparency = 1, Parent = FX })
	local pe = Build.sparkles(p, color)
	pe.Rate = 0
	pe:Emit(12)
	Debris:AddItem(p, 1.2)
end

-- Hit feedback (numbers that pop / float / fade, white flash, smooth HP bars) is drawn by each client.
-- The server only collects hits and sends them in one message about 10 times a second.
-- kinds: 1 hit, 2 crit, 3 heal, 4 player hurt, 5 miss, 6 text
local HitsRemote -- RemoteEvent, set by Main
function RunManager.setHitsRemote(r) HitsRemote = r end
local HIT_FLUSH = 0.1
local HIT_MAX = 45 -- biggest hits per message
local function queueEnemyHit(run, e, dmg, crit)
	run.hitBuf = run.hitBuf or {}
	local h = run.hitBuf[e]
	if h then
		h.v += dmg
		h.c = h.c or crit
	else
		run.hitBuf[e] = { v = dmg, c = crit }
	end
end
local function damageText(run, pos, text, kind)
	run.hitList = run.hitList or {}
	if #run.hitList < 30 then table.insert(run.hitList, { p = pos, t = text, k = kind }) end
end
local function flushHits(run, now)
	if now - (run.lastHitFlush or 0) < HIT_FLUSH then return end
	run.lastHitFlush = now
	if not HitsRemote then return end
	local out = run.hitList or {}
	run.hitList = nil
	local buf = run.hitBuf
	run.hitBuf = nil
	if buf then
		local list = {}
		for e, h in pairs(buf) do table.insert(list, { e = e, h = h }) end
		table.sort(list, function(a, b) return a.h.v > b.h.v end)
		for i = 1, math.min(#list, HIT_MAX) do
			local e, h = list[i].e, list[i].h
			local alive = run.enemies[e.root] ~= nil
			table.insert(out, {
				m = alive and e.model or nil, p = e.root.Position + Vector3.new(0, e.radius + 1, 0),
				v = math.floor(h.v + 0.5), k = h.c and 2 or 1, f = math.clamp(e.hp / e.maxHp, 0, 1), b = e.boss or nil,
			})
		end
	end
	if #out == 0 then return end
	for p in pairs(run.players) do HitsRemote:FireClient(p, out) end
end

---------------------------------------------------------------- player state + stats
-- account magnet upgrades (coins) + AutoMagnet pass (pulls every seed on the map)
function RunManager.applyMagnet(ps)
	local d = DataService.get(ps.player)
	local m = (d and d.magnet) or {}
	ps.magnetRange = Meta.magnetRange(m.range) - Meta.Magnet.range.base -- extra studs on top of the Pickup stat
	ps.magnetSpeed = Meta.magnetSpeed(m.speed)
	ps.autoMagnet = RunManager.hasAutoMagnet(ps.player)
	if ps.autoMagnet then ps.magnetSpeed = math.max(ps.magnetSpeed, Meta.AUTO_MAGNET_SPEED) end
end

local function talentStats(profile)
	local s = Stats.blank()
	for id, n in pairs(profile.talents) do
		local t = Meta.TalentById[id]
		if t and t.stat then s[t.stat] += t.per * n end
	end
	return s
end

local function recompute(run, ps)
	local s = Stats.base()
	Stats.add(s, ps.talent)
	Stats.add(s, ps.levelStats)
	for id, n in pairs(ps.items) do
		Stats.add(s, Items.ById[id].stats, n)
	end
	local traitBonus, active = Weapons.traitBonuses(ps.weapons)
	Stats.add(s, traitBonus)
	if ps.petBuff then s.Damage += ps.petBuff end
	s.PetPower += ps.collectBonus or 0 -- pet collection: completed tiers
	ps.stats = s
	ps.traits = active
	ps.d = Stats.derive(s)
	-- effect counts
	local fx = {}
	for id, n in pairs(ps.items) do
		local e = Items.ById[id].effect
		if e then fx[e] = (fx[e] or 0) + n end
	end
	ps.fx = fx
	local char = ps.player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		local ratio = hum.MaxHealth > 0 and hum.Health / hum.MaxHealth or 1
		hum.MaxHealth = ps.d.maxHP
		if hum.Health > 0 then hum.Health = math.clamp(ratio * ps.d.maxHP, 1, ps.d.maxHP) end
		hum.WalkSpeed = ps.d.walkSpeed * speedOf(run) * (ps.slowUntil and clock() < ps.slowUntil and 0.6 or 1)
	end
end

local function snapshot(run, ps)
	local items = {}
	for id, n in pairs(ps.items) do table.insert(items, { id = id, n = n }) end
	local weapons = {}
	for _, w in ipairs(ps.weapons) do table.insert(weapons, { type = w.type, tier = w.tier }) end
	return {
		seeds = ps.seeds, xp = ps.xp, level = ps.level, xpNeed = RunManager.xpNeed(ps.level), kills = ps.kills,
		stats = ps.stats, items = items, weapons = weapons, traits = ps.traits, afk = ps.afk,
		pendingLevelUps = #ps.levelQueue, levelChoices = ps.levelChoices, alive = ps.alive,
		skills = Weapons.skillSlots(ps.weapons), reactions = ps.reactions or 0,
	}
end

function RunManager.xpNeed(level)
	return math.floor(8 + level * 6 + level ^ 1.5)
end

local function pushPlayer(run, ps)
	if RunManager.push then RunManager.push(ps.player, "RunPlayer", snapshot(run, ps)) end
end

local function pushRun(run, extra)
	local plist = {}
	for p, ps in pairs(run.players) do
		table.insert(plist, { name = p.DisplayName, alive = ps.alive, level = ps.level, kills = ps.kills })
	end
	local msg = { id = run.id, state = run.state, wave = run.wave, timeLeft = math.ceil(run.timeLeft), mode = run.mode, map = run.map.id, difficulty = run.difficulty, players = plist, origin = run.origin, afkWave = run.afkWave, speed = run.speed or 1, canSpeed = run.mode ~= "Public" }
	if extra then for k, v in pairs(extra) do msg[k] = v end end
	for p in pairs(run.players) do
		if RunManager.push then RunManager.push(p, "Run", msg) end
	end
end

local function toast(run, text, color)
	for p in pairs(run.players) do
		if RunManager.push then RunManager.push(p, "Toast", { text = text, color = color }) end
	end
end

---------------------------------------------------------------- pets in a run
local function spawnPet(run, ps)
	local d = DataService.get(ps.player)
	local pet = d and d.petEquipped and d.pets[d.petEquipped]
	if not pet then return end
	local spec = Pets.spec(pet.tier, Pets.formOf(pet))
	local model, root = PetBuilder.build(spec, run.folder)
	ps.pet = { model = model, root = root, spec = spec, power = Pets.power(pet.tier, pet.level, pet.stars), last = {}, angle = 0 }
	local has = {}
	for _, a in ipairs(spec.abilities) do has[a] = true end
	ps.pet.has = has
	ps.petBuff = has.buff and math.floor(ps.pet.power * 0.6) or 0
end

---------------------------------------------------------------- enemies
local function spawnEnemy(run, typeId, opts)
	opts = opts or {}
	if run.enemyCount >= run.maxEnemies and not opts.force then return end
	local def = opts.boss or Enemies.Types[typeId]
	local elite = opts.elite
	local scale = ((opts.boss and def.size) or def.size * (elite and 1.4 or 1)) * 0.75
	local pos = opts.pos
	if not pos and run.endless then pos = EndlessMap.spawnPoint(run, run.rng) end
	if not pos then
		for _ = 1, 12 do
			pos = run.origin + Vector3.new(math.random(-HALF + 6, HALF - 6), 0, math.random(-HALF + 6, HALF - 6))
			local ok = true
			for _, ps in pairs(run.players) do
				if ps.root and (flat(ps.root.Position) - flat(pos)).Magnitude < 26 then ok = false break end
			end
			if ok then break end
		end
	end
	local model, root = HamsterBuilder.build(Enemies.skinned(def, run.map.id, run.enemyBg or run.map.floor), scale, run.enemyFolder, elite)
	root.CFrame = CFrame.new(pos)
	local sc = Enemies.scale(run.wave) * run.modeDef.enemyHP * run.playerScale * ENEMY_HP_MULT
	local hp = def.hp * sc * (elite and 4 or 1) * (opts.boss and (1 + run.bossCycle * 0.8) or 1)
	if typeId == "Mini" then hp = def.hp * Enemies.scale(run.wave) end
	hp *= opts.hpMult or 1
	local e = {
		model = model, root = root, def = def, typeId = typeId, hp = hp, maxHp = hp,
		speed = def.speed * (1 + math.min(run.wave, 40) * 0.008), dmg = def.dmg * Enemies.scale(run.wave) * run.modeDef.enemyDmg * ENEMY_DMG_MULT * (elite and 1.5 or 1),
		radius = 2 * scale, lastHit = 0, skillAt = clock() + math.random() * 3, elite = elite, boss = opts.boss ~= nil,
		skills = opts.boss and def.skills or { def.skill }, xp = def.xp * (elite and 5 or 1), seeds = def.seeds * (elite and 5 or 1),
		bobSeed = math.random() * 10, slowUntil = 0, burnUntil = 0, burnDps = 0, shieldUntil = 0, dashUntil = 0, dashDir = nil,
		hypeUntil = 0, revived = opts.revived,
	}
	-- skill cooldowns shrink as waves go on ("skills grow with the wave")
	e.cdMult = math.max(0.55, 1 - run.wave * 0.012)
	-- hp bar billboard
	local gui = Build.billboard(root, def.name, elite and Color3.fromRGB(255, 120, 220) or Color3.new(1, 1, 1), 5 * scale, UDim2.fromOffset(opts.boss and 220 or 110, opts.boss and 44 or 30))
	local barBg = Instance.new("Frame")
	barBg.Name = "HpBar"
	barBg.Size = UDim2.new(1, 0, 0.22, 0)
	barBg.Position = UDim2.new(0, 0, 1, 2)
	barBg.BackgroundColor3 = Color3.fromRGB(40, 20, 50)
	barBg.BorderSizePixel = 0
	barBg.Parent = gui
	-- white chunk that lingers behind the red bar, then drains (tweened by the client)
	local lag = Instance.new("Frame")
	lag.Name = "Lag"
	lag.Size = UDim2.fromScale(1, 1)
	lag.BackgroundColor3 = Color3.new(1, 1, 1)
	lag.BorderSizePixel = 0
	lag.Parent = barBg
	local bar = Instance.new("Frame")
	bar.Name = "Fill"
	bar.ZIndex = 2
	bar.Size = UDim2.fromScale(1, 1)
	bar.BackgroundColor3 = opts.boss and Color3.fromRGB(255, 60, 200) or Color3.fromRGB(255, 70, 90)
	bar.BorderSizePixel = 0
	bar.Parent = barBg
	gui.Label.Size = UDim2.fromScale(1, 0.75)
	e.bar = bar
	run.enemies[root] = e
	run.enemyCount += 1
	if opts.boss then
		run.boss = e
		pushRun(run, { boss = { name = def.name, hp = 1 } })
	end
	return e
end

local function dropOrb(run, pos, xp, seeds)
	local orb = Build.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.1, 1.1, 1.1), Name = "Orb", Position = Vector3.new(pos.X, run.origin.Y + 1, pos.Z), Color = Color3.fromRGB(255, 220, 80), Material = NEON, Parent = run.folder })
	run.orbs[orb] = { xp = xp, seeds = seeds }
end

local killEnemy

local function hurtPlayer(run, ps, dmg, source)
	if not ps.alive or not ps.hum then return end
	if ps.invulnUntil and clock() < ps.invulnUntil then return end -- dash i-frames
	if math.random() < ps.d.dodge then
		damageText(run, ps.root.Position + Vector3.new(0, 3, 0), "MISS", 5)
		return
	end
	dmg = dmg * (1 - ps.d.armorReduce)
	if ps.shield > 0 then
		local absorbed = math.min(ps.shield, dmg)
		ps.shield -= absorbed
		dmg -= absorbed
	end
	if dmg <= 0 then return end
	ps.hum:TakeDamage(dmg)
	damageText(run, ps.root.Position + Vector3.new(0, 3, 0), Num.short(dmg), 4)
	-- thief hamsters steal a stat for the rest of this run (capped per stat)
	local steal = source and source.def and source.def.steal
	if steal then
		ps.stolen = ps.stolen or {}
		local already = ps.stolen[steal.stat] or 0
		if already < steal.cap then
			local amt = math.min(steal.amount, steal.cap - already)
			ps.stolen[steal.stat] = already + amt
			ps.levelStats[steal.stat] = (ps.levelStats[steal.stat] or 0) - amt
			recompute(run, ps)
			local st = Stats.ById[steal.stat]
			damageText(run, ps.root.Position + Vector3.new(0, 5, 0), "-" .. amt .. " " .. (st and st.name or steal.stat), 6)
			ps.dirty = true
		end
	end
	if source and ps.fx.thorns and run.enemies[source.root] then
		RunManager.damageEnemy(run, source, dmg * 0.3 * ps.fx.thorns + 3, ps, false, false)
	end
end

local curElement = nil -- element of the attack currently being resolved (set around weapon/skill hits)
local inReaction = false

local function reactionText(pos, text, color)
	local p = Build.part({ Size = Vector3.new(0.2, 0.2, 0.2), Position = pos + Vector3.new(0, 4, 0), Transparency = 1, Parent = FX })
	local g = Build.billboard(p, text, color, 0, UDim2.fromOffset(260, 40))
	g.MaxDistance = 120
	Debris:AddItem(p, 1.1)
end

function RunManager.damageEnemy(run, e, dmg, ps, canCrit, procs, element)
	if not run.enemies[e.root] then return end
	element = element or curElement
	if element and not inReaction then
		local now = clock()
		local mark = e.mark
		local react = mark and now < mark.untilT and Weapons.reaction(mark.el, element)
		if react then
			e.mark = nil
			inReaction = true
			local col = Weapons.Elements[element].color:Lerp(Weapons.Elements[mark.el].color, 0.5)
			reactionText(e.root.Position, react.name, col)
			fxPop(e.root.Position + Vector3.new(0, 2, 0), col)
			if react.kind == "melt" then
				dmg *= 2.5
			elseif react.kind == "overload" then
				local c = e.root.Position
				fxRing(Vector3.new(c.X, run.origin.Y + 0.3, c.Z), 8, col, 0.3, 0.3)
				for _, o in pairs(run.enemies) do
					if o ~= e and (flat(o.root.Position) - flat(c)).Magnitude < 8 + o.radius then RunManager.damageEnemy(run, o, dmg * 1.2, ps, false, false) end
				end
			elseif react.kind == "stun" then
				e.stunUntil = now + 2
			elseif react.kind == "spread" then
				for _, o in pairs(run.enemies) do
					if (o.root.Position - e.root.Position).Magnitude < 9 then o.burnUntil = now + 3 o.burnDps = math.max(o.burnDps, dmg * 0.5) end
				end
			elseif react.kind == "chain" then
				RunManager.chain(run, ps, e.root.Position, 4, dmg * 0.8, col, e)
			elseif react.kind == "heal" and ps and ps.hum then
				ps.hum.Health = math.min(ps.hum.MaxHealth, ps.hum.Health + ps.hum.MaxHealth * 0.04)
			end
			inReaction = false
			if ps then ps.reactions = (ps.reactions or 0) + 1 end
		else
			e.mark = { el = element, untilT = now + 4 }
		end
	end
	local crit = false
	if canCrit and ps and math.random() < ps.d.crit then
		dmg *= 2
		crit = true
		if ps.fx.lucky_crit and ps.hum then ps.hum.Health = math.min(ps.hum.MaxHealth, ps.hum.Health + 2 * ps.fx.lucky_crit) end
	end
	if clock() < e.shieldUntil then dmg *= 0.3 end
	if ps and ps.tempDmgUntil and clock() < ps.tempDmgUntil then dmg *= 1 + ps.tempDmg end
	e.hp -= dmg
	e.bar.Size = UDim2.fromScale(math.clamp(e.hp / e.maxHp, 0, 1), 1)
	queueEnemyHit(run, e, dmg, crit)
	-- boss phase 2 at half HP: faster, angrier, new rhythm (players see a red aura + banner)
	if e.boss and not e.enraged and e.hp > 0 and e.hp <= e.maxHp * 0.5 then
		e.enraged = true
		e.cdMult *= 0.6
		e.speed *= 1.25
		local c = e.root.Position
		fxRing(Vector3.new(c.X, run.origin.Y + 0.3, c.Z), 16, DANGER_EDGE, 0.5, 0.2)
		local aura = Build.light(e.root, DANGER, 16, 1.2)
		if aura then aura.Name = "RageLight" end
		local hl = Instance.new("Highlight")
		hl.Name = "Rage"
		hl.FillColor = DANGER
		hl.FillTransparency = 0.75
		hl.OutlineColor = DANGER_EDGE
		hl.Parent = e.model
		toast(run, "👑 " .. e.def.name .. " โกรธแล้ว! ตีแรงขึ้น เร็วขึ้น", DANGER)
	end
	if ps then
		ps.damageDealt += dmg
		if ps.hum and ps.d.lifeSteal > 0 and math.random() < ps.d.lifeSteal then
			ps.hum.Health = math.min(ps.hum.MaxHealth, ps.hum.Health + 1)
		end
		if procs then
			local fx = ps.fx
			if fx.burn and math.random() < 1 - 0.85 ^ fx.burn then
				e.burnUntil = clock() + 3
				e.burnDps = math.max(e.burnDps, 3 + fx.burn * 2 + run.wave * 0.3)
			end
			if fx.freeze and math.random() < 1 - 0.9 ^ fx.freeze then
				e.slowUntil = clock() + 2
			end
			if fx.chain and math.random() < 1 - 0.88 ^ fx.chain then
				RunManager.chain(run, ps, e.root.Position, 3, dmg * 0.5, Color3.fromRGB(120, 220, 255), e)
			end
		end
	end
	if e.boss and clock() - (e.lastBossPush or 0) > 0.15 then
		e.lastBossPush = clock()
		pushRun(run, { boss = { name = e.def.name, hp = math.max(0, e.hp / e.maxHp), rage = e.enraged or nil } })
	end
	if e.hp <= 0 then killEnemy(run, e, ps) end
end

function RunManager.chain(run, ps, from, bounces, dmg, color, skip)
	local hit = { [skip or 0] = true }
	local pos = from
	for _ = 1, bounces do
		local best, bd = nil, 18
		for _, o in pairs(run.enemies) do
			if not hit[o] then
				local d = (o.root.Position - pos).Magnitude
				if d < bd then best, bd = o, d end
			end
		end
		if not best then break end
		hit[best] = true
		fxBeam(pos + Vector3.new(0, 2, 0), best.root.Position + Vector3.new(0, 2, 0), color, 0.3, 0.12)
		pos = best.root.Position
		RunManager.damageEnemy(run, best, dmg, ps, false, false)
	end
end

local function aoe(run, center, radius, dmg, ps, color)
	fxRing(Vector3.new(center.X, run.origin.Y + 0.3, center.Z), radius, color, 0.18)
	local list = {}
	for _, e in pairs(run.enemies) do
		if (flat(e.root.Position) - flat(center)).Magnitude <= radius + e.radius then table.insert(list, e) end
	end
	for _, e in ipairs(list) do RunManager.damageEnemy(run, e, dmg, ps, true, true) end
end

killEnemy = function(run, e, ps)
	if not run.enemies[e.root] then return end
	run.enemies[e.root] = nil
	run.enemyCount -= 1
	local pos = e.root.Position
	fxPop(pos + Vector3.new(0, 2, 0), e.def.fur)
	dropOrb(run, pos, e.xp, e.seeds)
	if ps then
		ps.kills += 1
		if ps.kills == 1 then Analytics.onboard(ps.player, 3) end
		local fx = ps.fx
		if fx.explode and math.random() < 1 - 0.8 ^ fx.explode then
			task.defer(aoe, run, pos, 8, 8 + fx.explode * 4 + run.wave, ps, Color3.fromRGB(255, 120, 40))
		end
		if fx.heal_kill and ps.hum and math.random() < 1 - 0.85 ^ fx.heal_kill then
			ps.hum.Health = math.min(ps.hum.MaxHealth, ps.hum.Health + 2)
		end
		if fx.coinrain and math.random() < 1 - 0.85 ^ fx.coinrain then
			dropOrb(run, pos + Vector3.new(1, 0, 1), 0, 2)
		end
	end
	-- death skills
	for _, sk in ipairs(e.skills) do
		if sk == "explode" then
			fxExplosion(Vector3.new(pos.X, run.origin.Y + 2, pos.Z), 7, Color3.fromRGB(255, 120, 40))
			for _, p2 in pairs(run.players) do
				if p2.alive and p2.root and (flat(p2.root.Position) - flat(pos)).Magnitude < 7 then hurtPlayer(run, p2, e.dmg * 1.2) end
			end
		elseif sk == "split" then
			for i = 1, 2 do
				task.defer(spawnEnemy, run, "Mini", { pos = pos + Vector3.new(i * 2 - 3, 0, 0), force = true })
			end
		elseif sk == "revive" and not e.revived then
			fxRing(Vector3.new(pos.X, run.origin.Y + 0.3, pos.Z), 4, Color3.fromRGB(140, 255, 120), 0.6)
			task.delay(1.2, function()
				if RunManager.runs[run.id] then spawnEnemy(run, e.typeId, { pos = pos, force = true, revived = true, hpMult = 0.4, boss = e.boss and e.def or nil }) end
			end)
		end
	end
	local bossComesBack = e.boss and not e.revived and table.find(e.skills, "revive")
	if bossComesBack then
		toast(run, "บอส " .. e.def.name .. " ยังไม่ตาย! กำลังลุกขึ้นมาใหม่", Color3.fromRGB(140, 255, 120))
	elseif e.boss then
		run.boss = nil
		toast(run, "บอส " .. e.def.name .. " ล้มแล้ว!", Color3.fromRGB(255, 220, 80))
		for p in pairs(run.players) do
			local dd = DataService.get(p)
			if dd then dd.stats.bosses = (dd.stats.bosses or 0) + 1 end
			if RunManager.onBadgeCheck then RunManager.onBadgeCheck(p) end
		end
		pushRun(run, { boss = false })
	end
	e.model:Destroy()
end

---------------------------------------------------------------- enemy projectiles & telegraphs
RunManager.DANGER = DANGER

local function enemyShot(run, from, dir, dmg, speed, color, size)
	local s = (size or 1) * 1.25
	local p = Build.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(s, s, s), Position = from, Color = DANGER, Material = NEON, Parent = run.folder })
	local trailA0 = Instance.new("Attachment", p) trailA0.Position = Vector3.new(0, s * 0.3, 0)
	local trailA1 = Instance.new("Attachment", p) trailA1.Position = Vector3.new(0, -s * 0.3, 0)
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = trailA0, trailA1
	tr.Color = ColorSequence.new(DANGER)
	tr.Transparency = NumberSequence.new(0.2, 1)
	tr.Lifetime = 0.3
	tr.LightEmission = 1
	tr.Parent = p
	Build.light(p, DANGER, 6, 1.5)
	table.insert(run.hazards, { kind = "shot", part = p, vel = dir.Unit * (speed or 30), dmg = dmg, ttl = 4 })
end

-- danger zone: red filled disc that fills up from the centre until it hits, with a bright edge
local function telegraph(run, pos, radius, delay, dmg, color)
	local ground = Vector3.new(pos.X, run.origin.Y + 0.2, pos.Z)
	local edge = fxRing(ground, radius, DANGER_EDGE, delay + 0.1, 0.35)
	local fill = fxRing(ground + Vector3.new(0, 0.05, 0), radius, DANGER, delay + 0.1, 0.55)
	local grow = fxRing(ground + Vector3.new(0, 0.1, 0), 0.5, DANGER, delay + 0.1, 0.15)
	game:GetService("TweenService"):Create(grow, TweenInfo.new(delay, Enum.EasingStyle.Linear), { Size = Vector3.new(0.25, radius * 2, radius * 2) }):Play()
	table.insert(run.hazards, { kind = "slam", pos = pos, radius = radius, at = clock() + delay, dmg = dmg, part = fill })
end

local function nearestPlayer(run, pos)
	local best, bd = nil, math.huge
	for _, ps in pairs(run.players) do
		if ps.alive and ps.root then
			local d = (flat(ps.root.Position) - flat(pos)).Magnitude
			if d < bd then best, bd = ps, d end
		end
	end
	return best, bd
end

local function useSkill(run, e, sk, target, dist, now)
	local pos = e.root.Position
	if sk == "sprint" then
		e.dashUntil = now + 1.2
		e.dashDir = nil
		return 4
	elseif sk == "spit" and dist < 34 then
		enemyShot(run, pos + Vector3.new(0, 2, 0), flat(target.root.Position - pos), e.dmg * 0.8, 32)
		return 2.6
	elseif sk == "spitstorm" then
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			enemyShot(run, pos + Vector3.new(0, 3, 0), Vector3.new(math.cos(a), 0, math.sin(a)), e.dmg * 0.6, 24, nil, 1.6)
		end
		return 4
	elseif sk == "shield" then
		e.shieldUntil = now + 2
		local s = Build.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1) * e.radius * 3, CFrame = e.root.CFrame + Vector3.new(0, e.radius, 0), Color = Color3.fromRGB(120, 200, 255), Material = Enum.Material.ForceField, Parent = run.folder })
		Debris:AddItem(s, 2)
		return 6
	elseif sk == "dash" and dist < 30 then
		e.dashUntil = now + 0.6
		e.dashDir = flat(target.root.Position - pos).Unit
		return 3.5
	elseif sk == "heal" then
		fxRing(Vector3.new(pos.X, run.origin.Y + 0.3, pos.Z), 12, Color3.fromRGB(120, 255, 160), 0.3)
		for _, o in pairs(run.enemies) do
			if (o.root.Position - pos).Magnitude < 12 then
				o.hp = math.min(o.maxHp, o.hp + o.maxHp * 0.15)
				o.bar.Size = UDim2.fromScale(math.clamp(o.hp / o.maxHp, 0, 1), 1)
			end
		end
		return 3
	elseif sk == "blink" and dist > 12 then
		fxPop(pos + Vector3.new(0, 2, 0), Color3.fromRGB(80, 80, 100))
		local a = math.random() * math.pi * 2
		local np = target.root.Position + Vector3.new(math.cos(a) * 9, 0, math.sin(a) * 9)
		np = bound(run, np, 3)
		e.root.CFrame = CFrame.new(np)
		fxPop(np + Vector3.new(0, 2, 0), Color3.fromRGB(80, 80, 100))
		return 5
	elseif sk == "summon" then
		if run.enemyCount < run.maxEnemies then
			for i = 1, 2 do spawnEnemy(run, "Mini", { pos = pos + Vector3.new(i * 3 - 4.5, 0, 2), force = true }) end
		end
		return 6
	elseif sk == "slam" and dist < 24 then
		telegraph(run, target.root.Position, e.boss and 12 or 7, 1.0, e.dmg * 1.5, Color3.fromRGB(255, 70, 70))
		return 5
	elseif sk == "hype" then
		for _, o in pairs(run.enemies) do
			if o ~= e and (o.root.Position - pos).Magnitude < 14 then o.hypeUntil = now + 3 end
		end
		fxRing(Vector3.new(pos.X, run.origin.Y + 0.3, pos.Z), 14, Color3.fromRGB(255, 140, 60), 0.3)
		return 4
	elseif sk == "snipe" and dist < 55 then
		enemyShot(run, pos + Vector3.new(0, 2, 0), flat(target.root.Position - pos), e.dmg * 1.4, 50, nil, 1.3)
		return 3.4
	elseif sk == "volley" then
		local n = e.boss and 16 or 8
		for i = 0, n - 1 do
			local a = i / n * math.pi * 2 + now
			enemyShot(run, pos + Vector3.new(0, 2.5, 0), Vector3.new(math.cos(a), 0, math.sin(a)), e.dmg * 0.7, 20, nil, 1.2)
		end
		return e.boss and 3 or 3.5
	elseif sk == "kamikaze" and dist < 5 then
		fxExplosion(Vector3.new(pos.X, run.origin.Y + 2, pos.Z), 8, Color3.fromRGB(255, 120, 40))
		for _, p2 in pairs(run.players) do
			if p2.alive and p2.root and (flat(p2.root.Position) - flat(pos)).Magnitude < 8 then hurtPlayer(run, p2, e.dmg * 1.6, e) end
		end
		task.defer(killEnemy, run, e, nil)
		return 99
	elseif sk == "raise" then
		if run.enemyCount < run.maxEnemies then
			for i = 1, 3 do spawnEnemy(run, "Zombie", { pos = pos + Vector3.new(math.cos(i * 2.1) * 6, 0, math.sin(i * 2.1) * 6), force = true }) end
		end
		return 7
	elseif sk == "bombs" then
		if run.enemyCount < run.maxEnemies then
			for i = 1, 3 do spawnEnemy(run, "Bomber", { pos = pos + Vector3.new(math.cos(i * 2.1) * 5, 0, math.sin(i * 2.1) * 5), force = true }) end
		end
		return 6
	elseif sk == "laser" then
		local dir = flat(target.root.Position - pos).Unit
		local a, b = pos + Vector3.new(0, 1, 0), pos + Vector3.new(0, 1, 0) + dir * 80
		fxBeam(a, b, DANGER, 4, 1.0).Transparency = 0.6
		fxBeam(a, b, DANGER_EDGE, 0.4, 1.0)
		table.insert(run.hazards, { kind = "line", a = a, b = b, at = now + 1.0, dmg = e.dmg * 1.8, width = 4 })
		return 5
	end
	return 1
end

---------------------------------------------------------------- weapons
local function enemiesNear(run, pos, range)
	local list = {}
	for _, e in pairs(run.enemies) do
		local d = (flat(e.root.Position) - flat(pos)).Magnitude - e.radius
		if d <= range then table.insert(list, { e = e, d = d }) end
	end
	table.sort(list, function(a, b) return a.d < b.d end)
	return list
end

local function shoot(run, ps, from, dir, def, tier, dmg, opts)
	opts = opts or {}
	local size = def.size or 0.8
	local p = Build.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(size, size, size), Position = from, Color = def.color, Material = NEON, Parent = run.folder })
	table.insert(run.projectiles, {
		part = p, pos = from, vel = dir.Unit * (def.speed or 70), dmg = dmg, ps = ps, pierce = def.pierce or 1,
		hit = {}, ttl = (def.range + ps.d.rangeAdd) / (def.speed or 70) * 1.3, boomerang = opts.boomerang, origin = from, radius = size / 2 + 0.6,
		element = opts.element or curElement,
	})
end

local fireWeaponInner
local function fireWeapon(run, ps, w)
	curElement = Weapons.ElementOf[w.type]
	local ok, res = pcall(fireWeaponInner, run, ps, w)
	curElement = nil
	if not ok then warn("[Run] weapon error:", res) return false end
	return res
end
fireWeaponInner = function(run, ps, w)
	local def = Weapons.Types[w.type]
	local tier = w.tier
	local dmg = def.dmg[tier] * ps.d.dmgMult
	local origin = ps.root.Position
	local range = def.range + ps.d.rangeAdd
	if def.kind == "orbit" then
		return true -- handled every frame in updateOrbits
	end
	local near = enemiesNear(run, origin, range)
	if #near == 0 then return false end
	local target = near[1].e
	if def.kind == "melee" then
		fxRing(origin - Vector3.new(0, 2.6, 0), range, def.color, 0.12, 0.4)
		for _, n in ipairs(near) do
			RunManager.damageEnemy(run, n.e, dmg, ps, true, true)
			if def.healOnKill and not run.enemies[n.e.root] and ps.hum then
				ps.hum.Health = math.min(ps.hum.MaxHealth, ps.hum.Health + def.healOnKill)
			end
		end
	elseif def.kind == "aura" then
		fxRing(origin - Vector3.new(0, 2.6, 0), range, def.color, 0.1, 0.7)
		for _, n in ipairs(near) do RunManager.damageEnemy(run, n.e, dmg, ps, true, true) end
	elseif def.kind == "shot" then
		shoot(run, ps, origin, flat(target.root.Position - origin), def, tier, dmg)
	elseif def.kind == "spread" then
		local base = flat(target.root.Position - origin).Unit
		local n = def.count[tier]
		for i = 1, n do
			local a = math.rad((i - (n + 1) / 2) * 12)
			local dir = CFrame.fromAxisAngle(Vector3.yAxis, a):VectorToWorldSpace(base)
			shoot(run, ps, origin, dir, def, tier, dmg)
		end
	elseif def.kind == "boomerang" then
		shoot(run, ps, origin, flat(target.root.Position - origin), def, tier, dmg, { boomerang = true })
		run.projectiles[#run.projectiles].pierce = 999
		run.projectiles[#run.projectiles].ttl = 3
	elseif def.kind == "bomb" or def.kind == "mortar" then
		local c = target.root.Position
		fxBeam(origin, c + Vector3.new(0, 1, 0), def.color, 0.5, 0.1)
		aoe(run, c, def.radius[tier], dmg, ps, def.color)
		if def.kind == "mortar" then
			table.insert(run.hazards, { kind = "fire", pos = c, radius = def.radius[tier] * 0.8, until_ = clock() + 2.5, dps = dmg * 0.25, ps = ps, part = fxRing(Vector3.new(c.X, run.origin.Y + 0.25, c.Z), def.radius[tier] * 0.8, Color3.fromRGB(255, 120, 60), 2.5, 0.5) })
		end
	elseif def.kind == "chain" then
		fxBeam(origin, target.root.Position + Vector3.new(0, 2, 0), def.color, 0.35, 0.12)
		RunManager.damageEnemy(run, target, dmg, ps, true, true)
		RunManager.chain(run, ps, target.root.Position, def.bounces[tier], dmg * 0.8, def.color, target)
	elseif def.kind == "beam" then
		local dir = flat(target.root.Position - origin).Unit
		local b = origin + dir * range
		fxBeam(origin, b, def.color, 0.7, 0.12)
		for _, e in pairs(run.enemies) do
			local rel = flat(e.root.Position - origin)
			local along = rel:Dot(dir)
			if along > 0 and along < range and (rel - dir * along).Magnitude < 2 + e.radius then
				RunManager.damageEnemy(run, e, dmg, ps, true, true)
			end
		end
	end
	return true
end

---------------------------------------------------------------- active skills (press 1/2/3)
local function skillEffect(run, ps, sk, typeId, tier)
	if not (ps.alive and ps.root) then return end
	local base = Weapons.Types[typeId].dmg[tier] * ps.d.dmgMult
	local dmg = base * (sk.mult or 1)
	local origin = ps.root.Position
	local el = sk.element
	local col = el and Weapons.Elements[el].color or Color3.fromRGB(255, 200, 150)
	local now = clock()
	curElement = el
	if sk.kind == "radial" then
		for i = 1, sk.n do
			local a = i / sk.n * math.pi * 2
			shoot(run, ps, origin, Vector3.new(math.cos(a), 0, math.sin(a)), { speed = 70, range = 34, color = col, size = 1.3, pierce = 3 }, tier, dmg, { element = el })
		end
	elseif sk.kind == "whirl" then
		for h = 1, sk.hits do
			runDelay(run, (h - 1) * 0.22, function()
				if not ps.root then return end
				local c = ps.root.Position
				fxRing(c - Vector3.new(0, 2.6, 0), sk.r, col, 0.15, 0.3)
				for _, n in ipairs(enemiesNear(run, c, sk.r)) do RunManager.damageEnemy(run, n.e, dmg, ps, true, false, el) end
			end)
		end
	elseif sk.kind == "freeze" then
		fxRing(origin - Vector3.new(0, 2.6, 0), sk.r, col, 0.6, 0.3)
		for _, n in ipairs(enemiesNear(run, origin, sk.r)) do
			n.e.stunUntil = now + sk.t
			local ice = Build.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1) * n.e.radius * 2.6, CFrame = n.e.root.CFrame + Vector3.new(0, n.e.radius, 0), Color = col, Material = Enum.Material.Glass, Transparency = 0.5, Parent = run.folder })
			Debris:AddItem(ice, sk.t)
			RunManager.damageEnemy(run, n.e, dmg, ps, false, false, el)
		end
	elseif sk.kind == "song" or sk.kind == "heal" then
		-- heals everyone in the team who is close by
		for _, other in pairs(run.players) do
			if other.alive and other.hum and other.root and (other.root.Position - origin).Magnitude < 30 then
				other.hum.Health = math.min(other.hum.MaxHealth, other.hum.Health + other.hum.MaxHealth * sk.heal)
				fxPop(other.root.Position + Vector3.new(0, 2, 0), Color3.fromRGB(120, 255, 170))
				if sk.atk then other.tempAtk, other.tempAtkUntil = sk.atk, now + sk.t end
				if sk.regen then other.regenBoost, other.regenBoostUntil = sk.regen, now + sk.t end
			end
		end
		fxRing(origin - Vector3.new(0, 2.6, 0), 30, Color3.fromRGB(120, 255, 170), 0.6, 0.6)
	elseif sk.kind == "multibomb" then
		local near = enemiesNear(run, origin, 45)
		for i = 1, sk.n do
			local target = near[math.min(i, #near)]
			local c = target and target.e.root.Position or origin + Vector3.new(math.random(-10, 10), 0, math.random(-10, 10))
			runDelay(run, (i - 1) * 0.2, function()
				curElement = el
				fxBeam(origin + Vector3.new(0, 4, 0), c + Vector3.new(0, 1, 0), col, 0.8, 0.12)
				aoe(run, c, sk.r, dmg, ps, col)
				curElement = nil
			end)
		end
	elseif sk.kind == "firering" then
		table.insert(run.hazards, { kind = "fire", pos = origin, radius = sk.r, until_ = now + sk.t, dps = dmg * 2, ps = ps, part = fxRing(Vector3.new(origin.X, run.origin.Y + 0.25, origin.Z), sk.r, col, sk.t, 0.4) })
	elseif sk.kind == "bigbomb" then
		local near = enemiesNear(run, origin, 50)
		local c = near[1] and near[1].e.root.Position or origin
		local warn = fxRing(Vector3.new(c.X, run.origin.Y + 0.3, c.Z), sk.r, col, 0.4, 0.5)
		runDelay(run, 0.35, function()
			curElement = el
			fxBeam(c + Vector3.new(0, 40, 0), c, col, 3, 0.25)
			aoe(run, c, sk.r, dmg, ps, col)
			fxPop(c + Vector3.new(0, 2, 0), col)
			curElement = nil
		end)
	elseif sk.kind == "chain" then
		RunManager.chain(run, ps, origin, sk.n, dmg, col)
	elseif sk.kind == "sweep" then
		for step = 0, 11 do
			runDelay(run, step * 0.08, function()
				if not ps.root then return end
				curElement = el
				local o = ps.root.Position
				local a = step / 12 * math.pi * 2
				local dir = Vector3.new(math.cos(a), 0, math.sin(a))
				fxBeam(o, o + dir * sk.len, col, 1.2, 0.1)
				for _, e in pairs(run.enemies) do
					local rel = flat(e.root.Position - o)
					local along = rel:Dot(dir)
					if along > 0 and along < sk.len and (rel - dir * along).Magnitude < 2.5 + e.radius then
						RunManager.damageEnemy(run, e, dmg * 0.4, ps, true, false, el)
					end
				end
				curElement = nil
			end)
		end
	elseif sk.kind == "cone" then
		local look = flat(ps.root.CFrame.LookVector).Unit
		local near = enemiesNear(run, origin, sk.r)
		if near[1] then look = flat(near[1].e.root.Position - origin).Unit end
		for i = -2, 2 do
			local d = CFrame.fromAxisAngle(Vector3.yAxis, math.rad(i * 18)):VectorToWorldSpace(look)
			fxBeam(origin, origin + d * sk.r, col, 1, 0.15)
		end
		for _, n in ipairs(near) do
			local d = flat(n.e.root.Position - origin)
			if d.Magnitude < 0.1 or d.Unit:Dot(look) > 0.6 then
				RunManager.damageEnemy(run, n.e, dmg, ps, true, false, el)
				n.e.burnUntil = now + 3
				n.e.burnDps = math.max(n.e.burnDps, dmg * 0.3)
			end
		end
	end
	curElement = nil
end

function RunManager.castSkill(player, slot)
	local run = RunManager.byPlayer[player]
	sync(run)
	if not run or run.state ~= "Wave" then return false, "ใช้สกิลได้ตอนสู้เท่านั้น" end
	local ps = run.players[player]
	if not (ps and ps.alive) then return false end
	local slots = Weapons.skillSlots(ps.weapons)
	local s = slots[tonumber(slot) or 0]
	if not s then return false, "ช่องนี้ยังไม่มีสกิล (ซื้ออาวุธชนิดใหม่เพื่อปลดล็อก)" end
	local sk = Weapons.Skills[s.type]
	ps.skillReady = ps.skillReady or {}
	local now = clock()
	if (ps.skillReady[s.type] or 0) > now + 0.15 then return false end
	local cd = sk.cd * (1 - 0.08 * (s.tier - 1)) / math.sqrt(ps.d.atkSpeedMult)
	ps.skillReady[s.type] = now + cd + (sk.cast or 0)
	runDelay(run, sk.cast or 0, function()
		if RunManager.byPlayer[player] == run then
			local ok, err = pcall(skillEffect, run, ps, sk, s.type, s.tier)
			if not ok then warn("[Skill]", err) end
		end
	end)
	return true, nil, { cast = sk.cast or 0, cd = cd, type = s.type }
end

---------------------------------------------------------------- shop
local function rollOffer(run, ps)
	local offer = {}
	local wave = run.wave
	for i = 1, 4 do
		if ps.locked[i] and ps.offer[i] and not ps.offer[i].sold then
			offer[i] = ps.offer[i]
		else
			local tier = Rarity.roll(wave, ps.stats.Sanity, run.rng)
			if run.rng:NextNumber() < 0.35 then
				local t = Weapons.Order[run.rng:NextInteger(1, #Weapons.Order)]
				local wt = math.min(tier, 3) -- shop weapons up to tier 3; tier 4 comes from fusing
				offer[i] = { kind = "weapon", id = t, tier = wt, price = Weapons.price(t, wt, wave) }
			else
				local it = Items.random(tier, run.rng)
				offer[i] = { kind = "item", id = it.id, tier = tier, price = math.floor(it.price * (1 + wave * 0.07)) }
			end
		end
	end
	ps.offer = offer
end

local function pushShop(run, ps)
	if RunManager.push then
		RunManager.push(ps.player, "Shop", { offer = ps.offer, locked = ps.locked, rerollCost = ps.rerollCost, seeds = ps.seeds })
	end
end

local function canFuse(ps, a, b)
	local wa, wb = ps.weapons[a], ps.weapons[b]
	return wa and wb and a ~= b and wa.type == wb.type and wa.tier == wb.tier and wa.tier < 4
end

local function addWeapon(ps, typeId, tier)
	-- auto-fuse when full and a match exists
	if #ps.weapons >= Weapons.MAX then
		for i, w in ipairs(ps.weapons) do
			if w.type == typeId and w.tier == tier and tier < 4 then
				w.tier += 1
				return true, "รวมร่างเป็น tier " .. w.tier .. "!"
			end
		end
		return false, "ช่องอาวุธเต็ม (6)"
	end
	table.insert(ps.weapons, { type = typeId, tier = tier, last = 0 })
	return true
end

function RunManager.shopAction(player, action, arg)
	local run = RunManager.byPlayer[player]
	sync(run)
	if not run then return false, "ไม่ได้อยู่ในรอบเล่น" end
	local ps = run.players[player]
	if run.state ~= "Shop" then return false, "ร้านเปิดเฉพาะช่วงพัก" end
	if action == "buy" then
		local i = tonumber(arg)
		local o = ps.offer[i or 0]
		if not o or o.sold then return false, "ของหมด" end
		if ps.seeds < o.price then return false, "เมล็ดไม่พอ" end
		if o.kind == "weapon" then
			local ok, msg = addWeapon(ps, o.id, o.tier)
			if not ok then return false, msg end
			ps.seeds -= o.price
			o.sold = true
			ps.locked[i] = false
			recompute(run, ps)
			pushShop(run, ps)
			pushPlayer(run, ps)
			Analytics.onboard(player, 5)
			return true, msg or ("ได้ " .. Weapons.Types[o.id].name)
		else
			ps.seeds -= o.price
			ps.items[o.id] = (ps.items[o.id] or 0) + 1
			o.sold = true
			ps.locked[i] = false
			recompute(run, ps)
			pushShop(run, ps)
			pushPlayer(run, ps)
			Analytics.onboard(player, 5)
			return true, "ได้ " .. Items.ById[o.id].name
		end
	elseif action == "reroll" then
		if ps.seeds < ps.rerollCost then return false, "เมล็ดไม่พอ" end
		ps.seeds -= ps.rerollCost
		ps.rerollCost += math.max(1, math.floor(run.wave * 0.4))
		rollOffer(run, ps)
		pushShop(run, ps)
		pushPlayer(run, ps)
		return true
	elseif action == "lock" then
		local i = tonumber(arg)
		if not i then return false end
		ps.locked[i] = not ps.locked[i]
		pushShop(run, ps)
		return true
	elseif action == "sell" then
		local i = tonumber(arg)
		local w = ps.weapons[i or 0]
		if not w then return false end
		if #ps.weapons <= 1 then return false, "ต้องมีอาวุธอย่างน้อย 1 ชิ้น" end
		local refund = math.floor(Weapons.price(w.type, w.tier, run.wave) * 0.4)
		table.remove(ps.weapons, i)
		ps.seeds += refund
		recompute(run, ps)
		pushShop(run, ps)
		pushPlayer(run, ps)
		return true, "ขายได้ " .. refund .. " เมล็ด"
	elseif action == "fuse" then
		local a, b = tonumber(arg and arg[1]), tonumber(arg and arg[2])
		if not canFuse(ps, a, b) then return false, "ต้องเป็นอาวุธชนิดเดียวกัน tier เดียวกัน" end
		ps.weapons[a].tier += 1
		table.remove(ps.weapons, b)
		recompute(run, ps)
		pushPlayer(run, ps)
		return true, "รวมร่างสำเร็จ!"
	elseif action == "ready" then
		ps.ready = true
		return true
	end
	return false
end

---------------------------------------------------------------- level ups
local function makeChoices(run, ps)
	local keys = table.clone(LEVEL_UP_KEYS)
	local choices = {}
	for _ = 1, 4 do
		local k = table.remove(keys, run.rng:NextInteger(1, #keys))
		local tier = Rarity.roll(run.wave + 2, ps.stats.Sanity, run.rng)
		table.insert(choices, { stat = k, tier = tier, amount = LEVEL_UPS[k][tier] })
	end
	ps.levelChoices = choices
end

function RunManager.pickLevelUp(player, index)
	local run = RunManager.byPlayer[player]
	sync(run)
	if not run then return false end
	local ps = run.players[player]
	local c = ps.levelChoices and ps.levelChoices[tonumber(index) or 0]
	if not c then return false end
	ps.levelStats[c.stat] = (ps.levelStats[c.stat] or 0) + c.amount
	table.remove(ps.levelQueue, 1)
	ps.levelChoices = nil
	if #ps.levelQueue > 0 then makeChoices(run, ps) end
	recompute(run, ps)
	pushPlayer(run, ps)
	return true
end

local function addXP(run, ps, xp)
	ps.xp += xp
	while ps.xp >= RunManager.xpNeed(ps.level) do
		ps.xp -= RunManager.xpNeed(ps.level)
		ps.level += 1
		table.insert(ps.levelQueue, ps.level)
		-- level-ups also heal a bit and give +1 MaxHP like the genre staple
		ps.levelStats.MaxHP = (ps.levelStats.MaxHP or 0) + 1
	end
end

---------------------------------------------------------------- AFK auto-play (wave >= AFK wave)
local function afkMove(run, ps)
	if not (ps.hum and ps.root) then return end
	local pos = ps.root.Position
	local push = Vector3.zero
	for _, e in pairs(run.enemies) do
		local rel = flat(pos - e.root.Position)
		local d = rel.Magnitude
		if d < 22 and d > 0.01 then push += rel.Unit * (22 - d) / 22 * (e.boss and 3 or 1) end
	end
	local bestOrb, bd = nil, 30
	for orb in pairs(run.orbs) do
		local d = (flat(orb.Position) - flat(pos)).Magnitude
		if d < bd then bestOrb, bd = orb, d end
	end
	if bestOrb and push.Magnitude < 1.2 then push += flat(bestOrb.Position - pos).Unit * 0.8 end
	local toCenter = flat(run.origin - pos)
	if not run.endless and toCenter.Magnitude > HALF * 0.55 then push += toCenter.Unit * (toCenter.Magnitude / HALF) end
	if push.Magnitude < 0.05 then
		push = Vector3.new(math.cos(clock() * 0.7), 0, math.sin(clock() * 0.7)) * 0.4
	end
	ps.hum:Move(push.Unit, false)
end

local function afkShop(run, ps)
	while #ps.levelQueue > 0 do
		if not ps.levelChoices then makeChoices(run, ps) end
		RunManager.pickLevelUp(ps.player, run.rng:NextInteger(1, 4))
	end
	for _ = 1, 8 do
		local bought = false
		-- prefer weapons that fuse or fill a slot, then the most expensive affordable item
		local order = { 1, 2, 3, 4 }
		table.sort(order, function(a, b)
			local oa, ob = ps.offer[a], ps.offer[b]
			local sa = oa and not oa.sold and ((oa.kind == "weapon" and 1000 or 0) + oa.price) or -1
			local sb = ob and not ob.sold and ((ob.kind == "weapon" and 1000 or 0) + ob.price) or -1
			return sa > sb
		end)
		for _, i in ipairs(order) do
			local o = ps.offer[i]
			if o and not o.sold and o.price <= ps.seeds then
				local ok = RunManager.shopAction(ps.player, "buy", i)
				if ok then bought = true break end
			end
		end
		if not bought then
			if ps.seeds > ps.rerollCost * 4 then
				RunManager.shopAction(ps.player, "reroll")
			else
				break
			end
		end
	end
	ps.ready = true
end

function RunManager.setAFK(player, on)
	local run = RunManager.byPlayer[player]
	sync(run)
	if not run then return false, "ไม่ได้อยู่ในรอบเล่น" end
	if run.wave < run.afkWave and on then return false, "AFK ปลดล็อกที่ wave " .. run.afkWave end
	local ps = run.players[player]
	ps.afk = on and true or false
	pushPlayer(run, ps)
	if ps.afk and run.state == "Shop" then afkShop(run, ps) end
	return true
end

---------------------------------------------------------------- pet signature skills
local function skillLabel(run, pet, name, color)
	local p = Build.part({ Size = Vector3.new(0.2, 0.2, 0.2), Position = pet.root.Position + Vector3.new(0, 3.2, 0), Transparency = 1, Parent = FX })
	local g = Build.billboard(p, name, color, 0, UDim2.fromOffset(200, 26))
	g.MaxDistance = 90
	Debris:AddItem(p, 1.1)
end

local function knockback(run, center, e, dist)
	local dir = flat(e.root.Position - center)
	if dir.Magnitude < 0.05 then dir = Vector3.new(1, 0, 0) end
	local np = e.root.Position + dir.Unit * dist
	np = bound(run, np, 2)
	e.root.CFrame = CFrame.new(np) * e.root.CFrame.Rotation
end

petSkill = function(run, ps, pet, sk, pw, now)
	local pos = pet.root.Position
	local col = pet.spec.body:Lerp(Color3.new(1, 1, 1), 0.25)
	local near = enemiesNear(run, pos, 40)
	local kind = sk.kind
	local needsTarget = kind == "shot" or kind == "lob" or kind == "beam" or kind == "chain" or kind == "pull"
	if needsTarget and not near[1] then return end
	skillLabel(run, pet, sk.name, col)
	if kind == "shot" then
		for i = 1, sk.n do
			local t = near[math.min(i, #near)].e
			runDelay(run, (i - 1) * 0.12, function()
				if run.enemies[t.root] then
					fxBeam(pet.root.Position, t.root.Position + Vector3.new(0, 1.5, 0), col, 0.4, 0.1)
					RunManager.damageEnemy(run, t, pw, ps, true, false)
				end
			end)
		end
	elseif kind == "radial" then
		for i = 1, sk.n do
			local a = i / sk.n * math.pi * 2
			local fake = { speed = 60, range = 26, color = col, size = 1 }
			shoot(run, ps, pos, Vector3.new(math.cos(a), 0, math.sin(a)), fake, 1, pw * 0.9)
		end
	elseif kind == "aoe" then
		aoe(run, pos, sk.r, pw * 1.4, ps, col)
		for _, n in ipairs(enemiesNear(run, pos, sk.r)) do
			if sk.knock then knockback(run, pos, n.e, sk.knock) end
			if sk.stun then n.e.stunUntil = now + sk.stun end
			if sk.burn then n.e.burnUntil = now + 3 n.e.burnDps = math.max(n.e.burnDps, pw * 0.4) end
		end
		if sk.heal and ps.hum then ps.hum.Health = math.min(ps.hum.MaxHealth, ps.hum.Health + ps.hum.MaxHealth * sk.heal) end
	elseif kind == "lob" then
		for i = 1, sk.n do
			local t = near[run.rng:NextInteger(1, math.min(#near, 6))].e
			local c = t.root.Position
			runDelay(run, (i - 1) * 0.18, function()
				fxBeam(pet.root.Position, c + Vector3.new(0, 1, 0), col, 0.5, 0.1)
				aoe(run, c, sk.r, pw * 1.3, ps, col)
			end)
		end
	elseif kind == "slow" then
		fxRing(Vector3.new(pos.X, run.origin.Y + 0.3, pos.Z), sk.r, col, 0.6, 0.5)
		for _, n in ipairs(enemiesNear(run, pos, sk.r)) do
			n.e.slowUntil = now + sk.t
			if sk.stun then n.e.stunUntil = now + sk.t end
			if sk.dmg then RunManager.damageEnemy(run, n.e, pw * sk.dmg, ps, false, false) end
		end
	elseif kind == "pull" then
		for i = 1, math.min(3, #near) do
			local e = near[i].e
			if near[i].d <= sk.r then
				fxBeam(pos, e.root.Position + Vector3.new(0, 1, 0), Color3.fromRGB(255, 120, 160), 0.35, 0.15)
				local np = pos:Lerp(e.root.Position, 0.35)
				e.root.CFrame = CFrame.new(Vector3.new(np.X, run.origin.Y, np.Z)) * e.root.CFrame.Rotation
				RunManager.damageEnemy(run, e, pw * 1.3, ps, true, false)
			end
		end
	elseif kind == "shield" then
		ps.shield = math.max(ps.shield or 0, pw * sk.amt * 3)
		local s = Build.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(7, 7, 7), CFrame = ps.root.CFrame, Color = col, Material = Enum.Material.ForceField, Parent = run.folder })
		Debris:AddItem(s, 1)
	elseif kind == "beam" then
		local dir = flat(near[1].e.root.Position - pos).Unit
		local len = 40
		fxBeam(pos, pos + dir * len, col, sk.width or 1, 0.18)
		for _, e in pairs(run.enemies) do
			local rel = flat(e.root.Position - pos)
			local along = rel:Dot(dir)
			if along > 0 and along < len and (rel - dir * along).Magnitude < (sk.width or 2) + e.radius then
				RunManager.damageEnemy(run, e, pw * 1.6, ps, true, false)
				if sk.freeze then e.stunUntil = now + sk.freeze end
			end
		end
	elseif kind == "chain" then
		RunManager.chain(run, ps, pos, sk.n, pw * 1.1, col)
	elseif kind == "burn" then
		table.insert(run.hazards, { kind = "fire", pos = pos, radius = sk.r, until_ = now + 3, dps = pw * 0.8, ps = ps, part = fxRing(Vector3.new(pos.X, run.origin.Y + 0.25, pos.Z), sk.r, Color3.fromRGB(255, 130, 60), 3, 0.5) })
		if sk.heal and ps.hum then ps.hum.Health = math.min(ps.hum.MaxHealth, ps.hum.Health + ps.hum.MaxHealth * sk.heal) end
	elseif kind == "heal" then
		if ps.hum then ps.hum.Health = math.min(ps.hum.MaxHealth, ps.hum.Health + ps.hum.MaxHealth * sk.pct + pw * 0.2) end
		fxPop(ps.root.Position + Vector3.new(0, 2, 0), Color3.fromRGB(120, 255, 160))
	elseif kind == "magnet" then
		for orb, o in pairs(run.orbs) do
			if (orb.Position - pos).Magnitude <= sk.r then
				fxBeam(orb.Position, pos, Color3.fromRGB(255, 220, 80), 0.15, 0.1)
				ps.seeds += o.seeds
				addXP(run, ps, o.xp)
				run.orbs[orb] = nil
				orb:Destroy()
			end
		end
		ps.dirty = true
	elseif kind == "coin" then
		ps.seeds += sk.n + math.floor(run.wave / 4)
		fxPop(pos, Color3.fromRGB(255, 220, 80))
		ps.dirty = true
	elseif kind == "buff" then
		if sk.atk then ps.tempAtk, ps.tempAtkUntil = sk.atk, now + sk.t end
		if sk.dmg then ps.tempDmg, ps.tempDmgUntil = sk.dmg, now + sk.t end
		fxRing(Vector3.new(ps.root.Position.X, run.origin.Y + 0.3, ps.root.Position.Z), 5, col, 0.5, 0.3)
	end
end

---------------------------------------------------------------- per-frame update for one run
local function updateRun(run, dt, now)
	-- endless: stream the floor around the players and catch anyone who falls
	if run.endless and now - (run.lastStream or 0) > 0.3 then
		run.lastStream = now
		local list = {}
		for p in pairs(run.players) do
			local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			-- only players that are actually in this run's world (not still in the lobby / respawning)
			if hrp and (Vector3.new(hrp.Position.X, run.origin.Y, hrp.Position.Z) - run.origin).Magnitude < 4000 then
				table.insert(list, hrp.Position)
				if hrp.Position.Y < run.origin.Y - 25 then hrp.CFrame = CFrame.new(Vector3.new(hrp.Position.X, run.origin.Y + 6, hrp.Position.Z)) end
			end
		end
		if #list > 0 then EndlessMap.update(run, list) end
	end
	-- player roots
	local alive = {}
	for p, ps in pairs(run.players) do
		local char = p.Character
		ps.hum = char and char:FindFirstChildOfClass("Humanoid")
		ps.root = char and char:FindFirstChild("HumanoidRootPart")
		if ps.alive and ps.hum and ps.hum.Health <= 0 then
			if ps.fx.lastgasp and not ps.lastgaspUsed then
				ps.lastgaspUsed = true
				ps.hum.Health = ps.hum.MaxHealth * 0.4
				toast(run, p.DisplayName .. " ฟื้นคืนชีพด้วยพลังนางฟ้า!", Color3.fromRGB(255, 240, 160))
			else
				ps.alive = false
				toast(run, p.DisplayName .. " หมดแรง! จะกลับมาตอนจบ wave", Color3.fromRGB(255, 120, 120))
				pushPlayer(run, ps)
			end
		end
		if ps.alive and ps.root then
			table.insert(alive, ps)
			local regen = ps.d.regenPerSec + (((ps.regenBoostUntil or 0) > now) and ps.regenBoost or 0)
			if ps.hum and regen > 0 then
				ps.hum.Health = math.min(ps.hum.MaxHealth, ps.hum.Health + regen * dt)
			end
			if ps.slowUntil and now > ps.slowUntil then
				ps.slowUntil = nil
				ps.hum.WalkSpeed = ps.d.walkSpeed
			end
		end
		-- pet follows owner
		if ps.pet and ps.root then
			-- flies behind the owner's shoulder, gently bobbing, facing where the owner faces
			local back = ps.root.CFrame * CFrame.new(2.2, 1.2 + math.sin(now * 3) * 0.35, 3.2)
			local cur = ps.pet.root.Position
			local np = cur:Lerp(back.Position, math.min(1, dt * 7))
			local look = np + ps.root.CFrame.LookVector
			ps.pet.root.CFrame = CFrame.lookAt(np, Vector3.new(look.X, np.Y, look.Z)) * CFrame.Angles(0, 0, math.sin(now * 2) * 0.08)
		end
	end

	if run.state ~= "Wave" then return end
	if #alive == 0 then return end

	-- enemies
	local roots, cfs = {}, {}
	for root, e in pairs(run.enemies) do
		local pos = root.Position
		local target, dist = nil, math.huge
		for _, ps in ipairs(alive) do
			local d = (flat(ps.root.Position) - flat(pos)).Magnitude
			if d < dist then target, dist = ps, d end
		end
		if target then
			if now >= e.skillAt then
				local cd = 1
				for _, sk in ipairs(e.skills) do
					if sk then cd = math.max(cd, useSkill(run, e, sk, target, dist, now)) end
				end
				e.skillAt = now + cd * e.cdMult
			end
			local speed = e.speed
			if now < e.slowUntil then speed *= 0.5 end
			if e.stunUntil and now < e.stunUntil then speed = 0 end
			if now < e.hypeUntil then speed *= 1.4 end
			local dir
			if now < e.dashUntil then
				speed *= e.dashDir and 3 or 2
				dir = e.dashDir or flat(target.root.Position - pos)
			else
				dir = flat(target.root.Position - pos)
				-- ranged hamsters keep their distance
				if (e.typeId == "Spitter" and dist < 16) or (e.typeId == "Sniper" and dist < 28) then dir = -dir end
			end
			local newPos = pos
			if dir.Magnitude > 0.05 then
				newPos = pos + dir.Unit * math.min(speed * dt, math.max(dist - 1, 0.01))
			end
			newPos = bound(run, newPos, 2)
			if run.endless then newPos = EndlessMap.pushOut(run, newPos, e.radius) end
			local bob = math.abs(math.sin(now * 8 + e.bobSeed)) * 0.4 * e.radius / 2
			local face = flat(target.root.Position) + Vector3.new(0, newPos.Y, 0)
			local cf = CFrame.lookAt(newPos, face) * CFrame.new(0, bob, 0) * CFrame.Angles(0, 0, math.sin(now * 8 + e.bobSeed) * 0.08)
			table.insert(roots, root)
			table.insert(cfs, cf)
			-- contact damage
			if dist <= e.radius + 1.6 and now - e.lastHit >= 0.8 then
				e.lastHit = now
				hurtPlayer(run, target, e.dmg, e)
				if e.typeId == "Frost" then
					target.slowUntil = now + 2
					if target.hum then target.hum.WalkSpeed = target.d.walkSpeed * 0.6 end
				end
			end
			-- burning
			if now < e.burnUntil then
				e.burnTick = (e.burnTick or 0) + dt
				if e.burnTick >= 0.5 then
					e.burnTick = 0
					RunManager.damageEnemy(run, e, e.burnDps * 0.5, nil, false, false)
				end
			end
		end
	end
	if #roots > 0 then workspace:BulkMoveTo(roots, cfs, Enum.BulkMoveMode.FireCFrameChanged) end

	-- weapons
	for _, ps in ipairs(alive) do
		local atk = ps.d.atkSpeedMult * (((ps.tempAtkUntil or 0) > now) and (1 + ps.tempAtk) or 1)
		for _, w in ipairs(ps.weapons) do
			local def = Weapons.Types[w.type]
			if def.kind == "orbit" then
				w.angle = (w.angle or 0) + dt * 3.2
				w.balls = w.balls or {}
				local n = def.count[w.tier]
				for i = 1, n do
					local b = w.balls[i]
					if not b or not b.Parent then
						b = Build.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), Color = def.color, Material = Enum.Material.Foil, Reflectance = 0.5, Parent = run.folder })
						w.balls[i] = b
					end
					local a = w.angle + i / n * math.pi * 2
					local r = def.range + ps.d.rangeAdd * 0.3
					b.CFrame = CFrame.new(ps.root.Position + Vector3.new(math.cos(a) * r, -0.5, math.sin(a) * r))
				end
				if now - w.last >= def.cd / atk then
					w.last = now
					for i = 1, n do
						local b = w.balls[i]
						for _, e in pairs(run.enemies) do
							if (flat(e.root.Position) - flat(b.Position)).Magnitude < e.radius + 1.2 then
								RunManager.damageEnemy(run, e, def.dmg[w.tier] * ps.d.dmgMult, ps, true, true)
							end
						end
					end
				end
			elseif now - w.last >= def.cd / atk then
				if fireWeapon(run, ps, w) then w.last = now end
			end
		end
		-- pet abilities
		local pet = ps.pet
		if pet then
			local pw = pet.power * ps.d.petMult
			local function ready(key, cd)
				if now - (pet.last[key] or 0) >= cd then pet.last[key] = now return true end
				return false
			end
			-- basic attack shared by every pet
			if ready("basic", 1.2) then
				local n = enemiesNear(run, pet.root.Position, 30)
				if n[1] then
					fxBeam(pet.root.Position, n[1].e.root.Position + Vector3.new(0, 1.5, 0), pet.spec.body, 0.3, 0.1)
					RunManager.damageEnemy(run, n[1].e, pw * 0.6, ps, false, false)
				end
			end
			-- signature skill (different for every pet)
			local sk = pet.spec.skill
			if sk and ready("skill", sk.cd) then
				petSkill(run, ps, pet, sk, pw, now)
			end
		end
	end

	-- projectiles
	for i = #run.projectiles, 1, -1 do
		local pr = run.projectiles[i]
		pr.ttl -= dt
		if pr.boomerang and pr.ttl < 1.5 and not pr.back then
			pr.back = true
			pr.hit = {}
		end
		if pr.back and pr.ps.root then
			pr.vel = (pr.ps.root.Position - pr.pos).Unit * pr.vel.Magnitude
		end
		pr.pos += pr.vel * dt
		pr.part.CFrame = CFrame.new(pr.pos)
		for _, e in pairs(run.enemies) do
			if not pr.hit[e] and (flat(e.root.Position) - flat(pr.pos)).Magnitude < e.radius + pr.radius then
				pr.hit[e] = true
				RunManager.damageEnemy(run, e, pr.dmg, pr.ps, true, true, pr.element)
				pr.pierce -= 1
				if pr.pierce <= 0 then break end
			end
		end
		local backHome = pr.back and pr.ps.root and (pr.pos - pr.ps.root.Position).Magnitude < 2
		if pr.ttl <= 0 or pr.pierce <= 0 or backHome then
			pr.part:Destroy()
			table.remove(run.projectiles, i)
		end
	end

	-- hazards (enemy shots, slam rings, laser lines, fire puddles)
	for i = #run.hazards, 1, -1 do
		local h = run.hazards[i]
		local done = false
		if h.kind == "shot" then
			h.ttl -= dt
			h.part.Position += h.vel * dt
			for _, ps in ipairs(alive) do
				if (flat(ps.root.Position) - flat(h.part.Position)).Magnitude < 2 then
					hurtPlayer(run, ps, h.dmg)
					done = true
					break
				end
			end
			if h.ttl <= 0 then done = true end
			if done then h.part:Destroy() end
		elseif h.kind == "slam" then
			if now >= h.at then
				fxRing(Vector3.new(h.pos.X, run.origin.Y + 0.3, h.pos.Z), h.radius, Color3.fromRGB(255, 200, 120), 0.2, 0.3)
				for _, ps in ipairs(alive) do
					if (flat(ps.root.Position) - flat(h.pos)).Magnitude < h.radius then hurtPlayer(run, ps, h.dmg) end
				end
				done = true
			end
		elseif h.kind == "line" then
			if now >= h.at then
				fxBeam(h.a, h.b, Color3.fromRGB(255, 255, 255), h.width, 0.15)
				local dir = flat(h.b - h.a).Unit
				for _, ps in ipairs(alive) do
					local rel = flat(ps.root.Position - h.a)
					local along = rel:Dot(dir)
					if along > 0 and (rel - dir * along).Magnitude < h.width then hurtPlayer(run, ps, h.dmg) end
				end
				done = true
			end
		elseif h.kind == "fire" then
			h.tick = (h.tick or 0) + dt
			if h.tick >= 0.5 then
				h.tick = 0
				for _, e in pairs(run.enemies) do
					if (flat(e.root.Position) - flat(h.pos)).Magnitude < h.radius then RunManager.damageEnemy(run, e, h.dps * 0.5, h.ps, false, false) end
				end
			end
			if now >= h.until_ then done = true end
		end
		if done then table.remove(run.hazards, i) end
	end

	-- orbs
	for orb, o in pairs(run.orbs) do
		for _, ps in ipairs(alive) do
			local range = ps.autoMagnet and math.huge or (ps.d.pickup + ps.magnetRange)
			local d = (flat(ps.root.Position) - flat(orb.Position)).Magnitude
			if d < 2.5 then
				ps.seeds += o.seeds
				addXP(run, ps, o.xp)
				run.orbs[orb] = nil
				orb:Destroy()
				ps.dirty = true
				break
			elseif d < range then
				orb.Position += flat(ps.root.Position - orb.Position).Unit * math.min(ps.magnetSpeed * dt, d)
				break
			end
		end
	end
	for _, ps in ipairs(alive) do
		if ps.dirty and now - (ps.lastPush or 0) > 0.25 then
			ps.dirty = false
			ps.lastPush = now
			pushPlayer(run, ps)
		end
	end
	flushHits(run, os.clock())
end

RunService.Heartbeat:Connect(function(dt)
	for _, run in pairs(RunManager.runs) do
		local sdt = dt * speedOf(run)
		run.clock = (run.clock or os.clock()) + sdt
		sync(run)
		local ok, err = pcall(updateRun, run, sdt, run.clock)
		if not ok then warn("[Run] update error:", err) end
	end
end)

---------------------------------------------------------------- run lifecycle
local function placeCharacter(run, ps, i)
	local p = ps.player
	if not p.Character or not ps.hum or ps.hum.Health <= 0 then
		p:LoadCharacter()
	end
	local char = p.Character or p.CharacterAdded:Wait()
	local hrp = char:WaitForChild("HumanoidRootPart", 5)
	local hum = char:WaitForChild("Humanoid", 5)
	local healthScript = char:FindFirstChild("Health")
	if healthScript then healthScript:Destroy() end
	ps.hum, ps.root = hum, hrp
	if hrp then
		hrp.CFrame = CFrame.new(run.origin + Vector3.new((i - 1) * 4 - 6, 4, 0))
	end
	ps.alive = true
	recompute(run, ps)
	if hum then hum.Health = hum.MaxHealth end
end

local function clearWave(run)
	for _, e in pairs(run.enemies) do
		fxPop(e.root.Position + Vector3.new(0, 2, 0), e.def.fur)
		e.model:Destroy()
	end
	run.enemies = {}
	run.enemyCount = 0
	run.boss = nil
	for _, pr in ipairs(run.projectiles) do pr.part:Destroy() end
	run.projectiles = {}
	for _, h in ipairs(run.hazards) do if h.part and h.part.Parent then h.part:Destroy() end end
	run.hazards = {}
	-- leftover pickups go to everyone alive (co-op friendly)
	local xp, seeds = 0, 0
	for orb, o in pairs(run.orbs) do
		xp += o.xp
		seeds += o.seeds
		orb:Destroy()
	end
	run.orbs = {}
	for _, ps in pairs(run.players) do
		ps.seeds += seeds + math.max(0, math.floor(ps.stats.Harvest))
		addXP(run, ps, xp)
	end
end

local function runWave(run)
	run.state = "Wave"
	for _, ps in pairs(run.players) do recompute(run, ps) end -- fast-forward walk speed applies from the start of the wave
	local wave = run.wave
	local dur = Meta.waveDuration(wave)
	run.timeLeft = dur
	local i = 0
	for _, ps in pairs(run.players) do
		i += 1
		if not ps.alive then placeCharacter(run, ps, i) end
		ps.shield = (ps.fx.shield_wave or 0) * (8 + wave)
		if ps.hum then ps.hum.Health = ps.hum.MaxHealth end
	end
	pushRun(run)
	for _, ps in pairs(run.players) do pushPlayer(run, ps) end
	if wave % 10 == 0 then
		local bossDef = Enemies.bossFor(wave, run.map.id, run.rng, run.lastBossId)
		run.lastBossId = bossDef.id
		run.bossCycle = math.floor((wave / 10 - 1) / 8) -- strength steps every 80 waves (same pace as before the roster grew)
		spawnEnemy(run, bossDef.id, { boss = bossDef, force = true, pos = run.endless and EndlessMap.spawnPoint(run, run.rng) or (run.origin + Vector3.new(0, 0, -HALF + 15)) })
		toast(run, "⚠ บอสมาแล้ว: " .. bossDef.name, Color3.fromRGB(255, 80, 200))
	end
	local pool = Enemies.pool(wave)
	local total = 0
	for _, e in ipairs(pool) do total += e[2] end
	local endAt = clock() + dur
	local nextSpawn = 0
	local spawnRate = (1.2 + wave * 0.18) * run.modeDef.spawn * run.playerScale -- enemies per second
	while clock() < endAt do
		local anyAlive = false
		for _, ps in pairs(run.players) do if ps.alive then anyAlive = true end end
		if not anyAlive then return false end
		if next(run.players) == nil then return false end
		if clock() >= nextSpawn then
			nextSpawn = clock() + 1
			local n = math.floor(spawnRate + run.rng:NextNumber())
			for _ = 1, n do
				local r = run.rng:NextNumber() * total
				for _, e in ipairs(pool) do
					r -= e[2]
					if r <= 0 then
						spawnEnemy(run, e[1], { elite = wave >= 10 and run.rng:NextNumber() < 0.03 })
						break
					end
				end
			end
		end
		run.timeLeft = endAt - clock()
		if math.floor(run.timeLeft * 2) ~= run.lastPushT then
			run.lastPushT = math.floor(run.timeLeft * 2)
			pushRun(run)
		end
		runWait(run, 0.1)
	end
	clearWave(run)
	return true
end

local function runShop(run)
	run.state = "Shop"
	for p in pairs(run.players) do
		if run.wave >= 1 then Analytics.onboard(p, 4) end
		if run.wave >= 5 then Analytics.onboard(p, 6) end
		local step = ({ [3] = Analytics.RUN.w3, [5] = Analytics.RUN.w5, [10] = Analytics.RUN.w10, [20] = Analytics.RUN.w20 })[run.wave]
		if step then Analytics.runStep(p, run.id, step) end
	end
	for _, ps in pairs(run.players) do recompute(run, ps) end -- back to normal walk speed in the shop
	for _, ps in pairs(run.players) do
		ps.ready = false
		ps.rerollCost = math.max(1, math.floor(run.wave * 0.6) + 1)
		rollOffer(run, ps)
		if #ps.levelQueue > 0 then makeChoices(run, ps) end
		pushPlayer(run, ps)
		pushShop(run, ps)
		if ps.afk then task.spawn(afkShop, run, ps) end
	end
	local endAt = clock() + Meta.SHOP_TIME
	while clock() < endAt do
		local allReady = true
		for _, ps in pairs(run.players) do if not ps.ready then allReady = false end end
		if allReady or next(run.players) == nil then break end
		run.timeLeft = endAt - clock()
		pushRun(run)
		runWait(run, 0.25)
	end
	-- unpicked level ups are picked at random
	for _, ps in pairs(run.players) do
		while #ps.levelQueue > 0 do
			if not ps.levelChoices then makeChoices(run, ps) end
			RunManager.pickLevelUp(ps.player, run.rng:NextInteger(1, 4))
		end
	end
end

-- rewards for one player; mult < 1 for leaving early
local function rewardPlayer(run, p, ps, reason, mult)
	mult = mult or 1
	local wave = run.wave
	local xp = math.floor((wave ^ 1.35 * 12 + ps.kills * 0.4) * run.modeDef.xp * mult)
	local count = 0
	for _ in pairs(run.players) do count += 1 end
	local friendBonus = (run.mode == "Friends" and count > 1) and 1.2 or 1
	local coins = math.floor((wave * 18 + ps.kills * 0.5) * run.modeDef.reward * (RunManager.isVIP(p) and 1.25 or 1) * (RunManager.isSub(p) and 1.5 or 1) * friendBonus * (run.map.coinMult or 1) * mult)
	local d = DataService.get(p)
	local ups, petUps, passXP, passUps = 0, 0, 0, 0
	if d then
		ups = DataService.addAccountXP(p, xp)
		d.coins += coins
		passXP = math.floor((wave * 10 + ps.kills * 0.25) * math.max(1, run.modeDef.reward) * mult)
		passUps = DataService.addPassXP(d, passXP)
		d.stats.runs += 1
		d.stats.kills += ps.kills
		d.stats.bestWave = math.max(d.stats.bestWave, wave)
		if run.endless then d.stats.bestEndless = math.max(d.stats.bestEndless or 0, wave) end
		d.stats.totalWaves = (d.stats.totalWaves or 0) + math.max(0, wave - 1)
		if wave > Meta.CLEAR_WAVE then
			d.stats.maxDiff = math.max(d.stats.maxDiff or 0, run.difficulty)
		end
		d.stats.hardest = math.max(d.stats.hardest or 0, run.difficulty * 1000 + wave)
		if RunManager.onStats then RunManager.onStats(p, d.stats) end
		local prof = d.profiles[d.active]
		prof.bestWave = math.max(prof.bestWave or 0, wave)
		local pet = d.petEquipped and d.pets[d.petEquipped]
		if pet then petUps = DataService.addPetXP(pet, math.floor(xp * 0.5)) end
		Analytics.onboard(p, 7)
		if reason == "victory" then Analytics.runStep(p, run.id, Analytics.RUN.victory) end
	end
	-- never end on an empty screen: show the next goal (with progress already made) and tomorrow's login gift
	local goal
	if d then
		local unlocked = d.stats.maxDiff or 0
		if not run.endless and run.difficulty > unlocked then
			goal = { text = "ผ่าน wave " .. Meta.CLEAR_WAVE .. " ที่ระดับ " .. run.difficulty .. " เพื่อปลดระดับ " .. math.min(10, run.difficulty + 1), cur = math.min(wave - 1, Meta.CLEAR_WAVE), max = Meta.CLEAR_WAVE }
		elseif not run.endless and unlocked < 10 then
			goal = { text = "ระดับ " .. (unlocked + 1) .. " ปลดแล้ว! ลองดูไหม (รางวัล x" .. string.format("%.2f", Meta.Difficulties[unlocked + 1].reward) .. ")", cur = unlocked, max = 10 }
		else
			local prof = d.profiles[d.active]
			goal = { text = "เลเวลไอดีถัดไป Lv." .. (prof.level + 1), cur = prof.xp, max = Meta.accountXpForLevel(prof.level) }
		end
	end
	local tomorrow = RunManager.dailyPeek and RunManager.dailyPeek(p) or nil
	return { goal = goal, tomorrow = tomorrow, wave = wave, kills = ps.kills, xp = xp, coins = coins, levelUps = ups, petLevelUps = petUps, damage = math.floor(ps.damageDealt), mode = run.mode, reason = reason, difficulty = run.difficulty, cleared = wave > Meta.CLEAR_WAVE, passXP = passXP, passUps = passUps, early = mult < 1, victory = reason == "victory", mapMult = run.map.coinMult or 1, maxWave = (not run.endless) and Meta.Difficulties[run.difficulty].maxWave or nil }
end
RunManager.LEAVE_REWARD = 0.75 -- leaving a run early still pays 75% of what you earned so far

local function endRun(run, reason)
	run.state = "Over"
	local results = {}
	for p, ps in pairs(run.players) do
		results[p] = rewardPlayer(run, p, ps, reason, reason == "victory" and Meta.VICTORY_BONUS or 1)
	end
	pushRun(run)
	for p, r in pairs(results) do
		if RunManager.push then RunManager.push(p, "Results", r) end
		if RunManager.onBadgeCheck then RunManager.onBadgeCheck(p) end
	end
	runWait(run, 1)
	RunManager.destroy(run)
end

function RunManager.destroy(run)
	for p in pairs(run.players) do
		RunManager.byPlayer[p] = nil
		RunManager.onRunEnded:Fire(p)
	end
	run.players = {}
	RunManager.runs[run.id] = nil
	usedSlots[run.slot] = nil
	if run.folder then run.folder:Destroy() end
end

function RunManager.leave(player, noReward)
	local run = RunManager.byPlayer[player]
	sync(run)
	if not run then return end
	local ps = run.players[player]
	-- leaving early still pays part of the rewards (not for an Endless save, not while still on wave 1)
	if ps and not noReward and not run.endless and run.wave >= 2 and player.Parent then
		local r = rewardPlayer(run, player, ps, "left", RunManager.LEAVE_REWARD)
		if RunManager.push then RunManager.push(player, "Results", r) end
		if RunManager.onBadgeCheck then RunManager.onBadgeCheck(player) end
	end
	if ps and ps.pet then ps.pet.model:Destroy() end
	run.players[player] = nil
	RunManager.byPlayer[player] = nil
	RunManager.onRunEnded:Fire(player)
end

-- players: list of Player; mode: "Solo"/"Friends"/"Public"; mapId
function RunManager.start(playerList, mode, mapId, difficulty)
	difficulty = math.clamp(math.floor(tonumber(difficulty) or 1), 1, #Meta.Difficulties)
	local md, dd = Meta.Modes[mode], Meta.Difficulties[difficulty]
	local modeDef = { enemyHP = md.enemyHP * dd.hp, enemyDmg = md.enemyDmg * dd.dmg, spawn = md.spawn * dd.spawn, xp = md.xp * dd.reward, reward = dd.reward }
	nextId += 1
	local slot = 1
	while usedSlots[slot] do slot += 1 end
	usedSlots[slot] = true
	local mapDef = Meta.MapById[mapId] or Meta.Maps[1]
	local run = {
		id = nextId, slot = slot, mode = mode, modeDef = modeDef, difficulty = difficulty, map = mapDef,
		origin = mode == "Endless" and Vector3.new((slot - 1) * 6000, 0, -12000) or Vector3.new((slot - 1) * SLOT_SPACING, 0, ARENA_Z), players = {}, wave = 1, state = "Starting", timeLeft = 0,
		enemies = {}, enemyCount = 0, projectiles = {}, hazards = {}, orbs = {}, rng = Random.new(), bossCycle = 0,
		maxEnemies = MAX_ENEMIES, afkWave = Meta.AFK_WAVE, clock = os.clock(), speed = 1,
	}
	sync(run)
	run.folder = Instance.new("Folder")
	run.folder.Name = "Run_" .. run.id
	run.folder.Parent = workspace
	if mode == "Endless" then
		EndlessMap.start(run)
	else
		local arena = MapBuilder.build(mapDef, run.origin, run.folder)
		run.enemyBg = arena and arena:GetAttribute("F_Color") -- hand-dressed scenes can state their real floor colour
	end
	run.enemyFolder = Instance.new("Folder")
	run.enemyFolder.Name = "Enemies"
	run.enemyFolder.Parent = run.folder
	-- bigger teams get more/tougher hamsters, with diminishing growth so 12-player teams stay playable
	run.playerScale = 1 + ((#playerList - 1) ^ 0.8) * 0.55
	RunManager.runs[run.id] = run

	for i, p in ipairs(playerList) do
		local d = DataService.get(p)
		local prof = d.profiles[d.active]
		Analytics.onboard(p, (d.stats.runs or 0) >= 1 and 8 or 2)
		Analytics.runStep(p, run.id, Analytics.RUN.started)
		local ps = {
			player = p, talent = talentStats(prof), levelStats = {}, items = {}, weapons = { { type = "Seed", tier = 1, last = 0 } },
			seeds = 0, xp = 0, level = 1, levelQueue = {}, kills = 0, damageDealt = 0, offer = {}, locked = {}, rerollCost = 1,
			ready = false, alive = false, shield = 0, fx = {}, afk = false,
		}
		local pocket = prof.talents.Pocket or 0
		ps.seeds += pocket * 10
		run.players[p] = ps
		RunManager.byPlayer[p] = run
		if RunManager.isVIP(p) then run.afkWave = math.min(run.afkWave, 20) end
		if RunManager.isSub(p) then run.afkWave = math.min(run.afkWave, 15) end
		-- endless: continue a saved run
		if mode == "Endless" and d.endlessSave then
			local sv = d.endlessSave
			ps.weapons = {}
			for _, w in ipairs(sv.weapons or {}) do table.insert(ps.weapons, { type = w.type, tier = w.tier, last = 0 }) end
			if #ps.weapons == 0 then ps.weapons = { { type = "Seed", tier = 1, last = 0 } } end
			ps.items = sv.items or {}
			ps.levelStats = sv.levelStats or {}
			ps.level, ps.xp, ps.seeds, ps.kills = sv.level or 1, sv.xp or 0, sv.seeds or 0, sv.kills or 0
			run.wave = math.max(1, sv.wave or 1)
			run.resumed = true
			d.endlessSave = nil
		end
		RunManager.applyMagnet(ps)
		ps.collectBonus = Pets.completedTiers(d.collection or {}) * Pets.COLLECTION_TIER_BONUS
		spawnPet(run, ps)
		recompute(run, ps)
		-- rare item pack bought before the run
		if d.pendingRareItems > 0 then
			local n = d.pendingRareItems
			d.pendingRareItems = 0
			local got = {}
			for _ = 1, n do
				local tier = run.rng:NextNumber() < Meta.RARE_PACK_LEGENDARY and 4 or Meta.RARE_PACK_MIN_TIER
				local it = Items.random(tier, run.rng)
				ps.items[it.id] = (ps.items[it.id] or 0) + 1
				table.insert(got, it.id)
			end
			if RunManager.push then RunManager.push(p, "RarePack", { items = got }) end
		end
		task.spawn(placeCharacter, run, ps, i)
	end

	task.spawn(function()
		run.state = "Starting"
		for t = 5, 1, -1 do
			run.timeLeft = t
			pushRun(run)
			runWait(run, 1)
		end
		while next(run.players) do
			local survived = runWave(run)
			if not survived then
				if next(run.players) == nil then break end
				-- everyone is down: short window to revive (Robux) before the run ends
				run.state = "Down"
				run.reviveWindow = clock() + 10
				for t = 10, 1, -1 do
					run.timeLeft = t
					pushRun(run)
					runWait(run, 1)
					if run.revived then break end
				end
				if run.revived then
					run.revived = false
					clearWave(run)
					for _, ps in pairs(run.players) do ps.alive = false end
					-- retry the same wave
				else
					endRun(run, "dead")
					return
				end
			elseif not run.endless and run.wave >= (Meta.Difficulties[run.difficulty].maxWave or math.huge) then
				-- survived the last wave of this difficulty: victory!
				endRun(run, "victory")
				return
			else
				runShop(run)
				run.wave += 1
			end
		end
		if RunManager.runs[run.id] then RunManager.destroy(run) end
	end)
	return run
end

-- endless: save the player's build and wave, then leave. The wave restarts from its beginning on resume.
function RunManager.saveEndless(player)
	local run = RunManager.byPlayer[player]
	sync(run)
	if not (run and run.endless) then return false, "เซฟได้เฉพาะโหมด Endless" end
	local ps = run.players[player]
	local d = DataService.get(player)
	if not (ps and d) then return false end
	local weapons = {}
	for _, w in ipairs(ps.weapons) do table.insert(weapons, { type = w.type, tier = w.tier }) end
	d.endlessSave = {
		wave = run.wave, map = run.map.id, difficulty = run.difficulty, weapons = weapons, items = ps.items,
		levelStats = ps.levelStats, level = ps.level, xp = ps.xp, seeds = ps.seeds, kills = ps.kills, t = os.time(),
	}
	RunManager.leave(player, true)
	return true, "เซฟแล้ว! กลับมาเล่นต่อที่ wave " .. run.wave .. " ได้จากหน้าเล่น 💾"
end

-- fast-forward: Solo and Friends (team) runs only; anyone in the run can change it
function RunManager.setSpeed(player, value)
	local run = RunManager.byPlayer[player]
	if not run then return false end
	if run.mode == "Public" then return false, "โหมดสาธารณะเร่งเวลาไม่ได้" end
	value = tonumber(value)
	if not table.find(RunManager.SPEEDS, value) then return false end
	run.speed = value
	for _, ps in pairs(run.players) do recompute(run, ps) end
	pushRun(run)
	toast(run, player.DisplayName .. " ตั้งความเร็วเกม x" .. value .. " ⏩", Color3.fromRGB(120, 220, 255))
	return true
end

-- Studio test hook: spawn an enemy type (or a boss id) next to the player
function RunManager.debugSpawn(player, id)
	local run = RunManager.byPlayer[player]
	sync(run)
	if not run then return false end
	local boss = Enemies.BossById[id]
	if boss then
		spawnEnemy(run, boss.id, { boss = boss, force = true })
		return true
	end
	local elite = type(id) == "string" and id:match("^Elite:(.+)$")
	if elite then id = elite end
	if not Enemies.Types[id] then return false end
	spawnEnemy(run, id, { force = true, elite = elite ~= nil })
	return true
end

RunManager.DASH_CD = 2.2
function RunManager.dash(player)
	local run = RunManager.byPlayer[player]
	sync(run)
	if not run then return false end
	local ps = run.players[player]
	local now = clock()
	if not ps or (ps.lastDash and now - ps.lastDash < RunManager.DASH_CD - 0.2) then return false end
	ps.lastDash = now
	ps.invulnUntil = now + 0.35
	return true
end

function RunManager.addSeeds(player, n)
	local run = RunManager.byPlayer[player]
	sync(run)
	local ps = run and run.players[player]
	if not ps then return false end
	ps.seeds += n
	pushPlayer(run, ps)
	if run.state == "Shop" then pushShop(run, ps) end
	return true
end

function RunManager.revive(player)
	local run = RunManager.byPlayer[player]
	sync(run)
	if run and run.state == "Down" then
		run.revived = true
		toast(run, player.DisplayName .. " ซื้อฟื้นทั้งทีม! ลุยต่อ!", Color3.fromRGB(120, 255, 160))
		return true
	end
	return false
end

RunManager.Items = Items
return RunManager
