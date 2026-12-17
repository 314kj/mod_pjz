-- Lobby world, rooms (solo / friends / public) and the pet that follows you around the lobby.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Meta = require(ReplicatedStorage.Shared.Meta)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Build = require(game:GetService("ReplicatedStorage").Shared.Build)
local PetBuilder = require(game:GetService("ReplicatedStorage").Shared.PetBuilder)
local DataService = require(script.Parent.DataService)
local RunManager = require(script.Parent.RunManager)
local LobbyCity = require(script.Parent.LobbyCity)

local LobbyService = {}
LobbyService.City = LobbyCity
LobbyService.rooms = {} -- [id] = room
LobbyService.roomOf = {} -- [player] = room
LobbyService.push = nil
local nextRoom = 0
local NEON = Enum.Material.Neon

---------------------------------------------------------------- lobby world
local LOBBY = Vector3.new(0, 0, 0)

local function P(props)
	props.Anchored = true
	return Build.part(props)
end

function LobbyService.buildLobby()
	local old = workspace:FindFirstChild("Lobby")
	if old then old:Destroy() end
	local f = Instance.new("Folder")
	f.Name = "Lobby"
	f.Parent = workspace
	local PINK, CYAN, PURPLE, GOLD = Color3.fromRGB(255, 70, 200), Color3.fromRGB(80, 220, 255), Color3.fromRGB(70, 30, 120), Color3.fromRGB(255, 210, 80)

	-- round idol stage made of layered discs
	local function disc(y, d, color, mat, transp)
		return P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, d, d), CFrame = CFrame.new(LOBBY + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = mat or Enum.Material.SmoothPlastic, Transparency = transp or 0, CanCollide = true, CanQuery = true, Parent = f })
	end
	disc(-0.5, 130, Color3.fromRGB(60, 35, 100))
	disc(-0.45, 128, PINK, NEON, 0.85)
	disc(-0.4, 124, Color3.fromRGB(85, 55, 135))
	disc(0.0, 40, Color3.fromRGB(110, 65, 160))
	disc(0.05, 38, CYAN, NEON, 0.8)
	disc(0.1, 34, Color3.fromRGB(130, 85, 180))
	-- wind wall: an invisible collision ring around the stage so nobody falls off,
	-- shown as a soft shimmering wind curtain with streaks drifting upward
	-- the hamster city around the stage, then the wind wall at the city edge
	LobbyCity.build(f)
	local WALL_R, WALL_H, SEGS = LobbyCity.RADIUS, 40, 96
	local wind = Instance.new("Folder")
	wind.Name = "WindWall"
	wind.Parent = f
	local segLen = 2 * math.pi * WALL_R / SEGS + 0.6
	for i = 1, SEGS do
		local a = (i - 0.5) / SEGS * math.pi * 2
		local pos = LOBBY + Vector3.new(math.cos(a) * WALL_R, WALL_H / 2, math.sin(a) * WALL_R)
		local cf = CFrame.lookAt(pos, Vector3.new(LOBBY.X, pos.Y, LOBBY.Z))
		P({ Name = "WindBlock", Size = Vector3.new(segLen, WALL_H, 2), CFrame = cf, Transparency = 1, CanCollide = true, CanQuery = false, CanTouch = false, Parent = wind })
		local curtain = P({ Name = "Wind", Size = Vector3.new(segLen, 9, 0.2), CFrame = cf * CFrame.new(0, -WALL_H / 2 + 4.5, 0), Color = Color3.fromRGB(190, 240, 255), Material = Enum.Material.ForceField, Transparency = 0.55, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Parent = wind })
		if i % 3 == 0 then
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
			pe.Color = ColorSequence.new(Color3.fromRGB(220, 250, 255), Color3.fromRGB(255, 200, 250))
			pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.75), NumberSequenceKeypoint.new(1, 1) })
			pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.2) })
			pe.Lifetime = NumberRange.new(2.5, 4)
			pe.Rate = 3
			pe.Speed = NumberRange.new(3, 6)
			pe.SpreadAngle = Vector2.new(10, 40)
			pe.EmissionDirection = Enum.NormalId.Top
			pe.RotSpeed = NumberRange.new(-40, 40)
			pe.LightEmission = 0.4
			pe.Parent = curtain
		end
	end
	-- spawn
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.CFrame = LobbyCity.SPAWN * CFrame.new(0, -3.2, 0) -- inside the spawn apartment
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Duration = 0
	spawn.Parent = f
	-- glowing arcs, star pillars and floating hearts around the edge
	for i = 1, 16 do
		local a = i / 16 * math.pi * 2
		local pos = LOBBY + Vector3.new(math.cos(a) * 58, 0, math.sin(a) * 58)
		P({ Size = Vector3.new(2, 18, 2), Position = pos + Vector3.new(0, 9, 0), Color = Color3.fromRGB(40, 20, 70), Parent = f })
		local orb = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(4, 4, 4), Position = pos + Vector3.new(0, 19.5, 0), Color = i % 2 == 0 and PINK or CYAN, Material = NEON, Parent = f })
		Build.light(orb, orb.Color, 22, 1)
		if i % 4 == 0 then
			local heart = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(5, 5, 5), Position = pos * 0.7 + Vector3.new(0, 26, 0), Color = Color3.fromRGB(255, 90, 160), Material = NEON, Transparency = 0.2, Parent = f })
			Build.sparkles(heart, Color3.fromRGB(255, 180, 230))
		end
	end
	-- big title sign
	local sign = P({ Size = Vector3.new(60, 14, 1), CFrame = CFrame.new(LOBBY + Vector3.new(0, 40, -52)), Color = Color3.fromRGB(30, 10, 50), Parent = f })
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.LightInfluence = 0
	sg.Brightness = 2
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = "HAMSTER SURVIVAL ★ Spark Squad"
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.fromRGB(255, 220, 250)
	local stroke = Instance.new("UIStroke")
	stroke.Color = PINK
	stroke.Thickness = 4
	stroke.Parent = t
	t.Parent = sg
	sg.Parent = sign
	-- centrepiece: a giant golden King Chonkers statue on a glowing pedestal, ringed by spinning neon halos
	local ok, err = pcall(function()
		local HamsterBuilder = require(script.Parent.HamsterBuilder)
		local Enemies = require(ReplicatedStorage.Shared.Enemies)
		local king = table.clone(Enemies.Bosses[1])
		king.name = "King Chonkers"
		king.fur = Color3.fromRGB(255, 200, 90)
		king.belly = Color3.fromRGB(255, 240, 200)
		local model, root = HamsterBuilder.build(king, 4.2, f, false)
		root.CFrame = CFrame.new(LOBBY + Vector3.new(0, 3.2, -22)) * CFrame.Angles(0, math.pi, 0)
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") and d.Name ~= "Root" then d.Reflectance = 0 end
		end
		local ped = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 26, 26), CFrame = CFrame.new(LOBBY + Vector3.new(0, 1.5, -22)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(60, 25, 100), Material = Enum.Material.Marble, CanCollide = true, Parent = f })
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 27, 27), CFrame = CFrame.new(LOBBY + Vector3.new(0, 3.1, -22)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 210, 80), Material = Enum.Material.Neon, Transparency = 0.45, Parent = f })
		local spot = P({ Size = Vector3.new(1, 1, 1), Position = LOBBY + Vector3.new(0, 40, -10), Transparency = 1, Parent = f })
		local sl = Instance.new("SpotLight")
		sl.Face = Enum.NormalId.Bottom
		sl.Angle = 45
		sl.Range = 60
		sl.Brightness = 1.2
		sl.Color = Color3.fromRGB(255, 220, 160)
		sl.Parent = spot
		Build.sparkles(ped, Color3.fromRGB(255, 220, 120))
		-- three tilted rings of glowing beads orbiting the statue
		local beads, ringsDef = {}, { { r = 17, col = Color3.fromRGB(255, 70, 200), tilt = 0.35, spd = 0.5 }, { r = 20, col = Color3.fromRGB(80, 220, 255), tilt = -0.25, spd = -0.4 }, { r = 23, col = Color3.fromRGB(255, 210, 80), tilt = 0.15, spd = 0.3 } }
		for ri, rd in ipairs(ringsDef) do
			for k = 1, 22 do
				local b = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.1, 1.1, 1.1), Position = LOBBY, Color = rd.col, Material = Enum.Material.Neon, Parent = f })
				table.insert(beads, { part = b, ring = ri, k = k })
			end
		end
		-- firework bursts above the stage
		local fw = P({ Size = Vector3.new(1, 1, 1), Position = LOBBY + Vector3.new(0, 45, -22), Transparency = 1, Parent = f })
		local pe = Build.sparkles(fw, Color3.fromRGB(255, 120, 220))
		pe.Rate = 0
		pe.Speed = NumberRange.new(25, 40)
		pe.Lifetime = NumberRange.new(1, 1.8)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0) })
		task.spawn(function()
			local t0 = os.clock()
			while f.Parent do
				local t = os.clock() - t0
				local parts, cfs = {}, {}
				for _, bd in ipairs(beads) do
					local rd = ringsDef[bd.ring]
					local a = bd.k / 22 * math.pi * 2 + t * rd.spd
					local local_ = Vector3.new(math.cos(a) * rd.r, 0, math.sin(a) * rd.r)
					local cf = CFrame.new(LOBBY + Vector3.new(0, 16 + bd.ring * 2 + math.sin(t + bd.ring) * 1.2, -22)) * CFrame.Angles(rd.tilt + math.sin(t * 0.5) * 0.1, 0, rd.tilt * 0.5)
					table.insert(parts, bd.part)
					table.insert(cfs, cf * CFrame.new(local_))
				end
				workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
				if math.floor(t * 20) % 80 == 0 then
					pe.Color = ColorSequence.new(({ Color3.fromRGB(255, 120, 220), Color3.fromRGB(80, 220, 255), Color3.fromRGB(255, 210, 80) })[math.random(3)])
					fw.Position = LOBBY + Vector3.new(math.random(-30, 30), 40 + math.random(0, 12), -22 + math.random(-20, 10))
					pe:Emit(60)
				end
				task.wait(1 / 20)
			end
		end)
	end)
	if not ok then warn("[Lobby] statue failed:", err) end
	-- lighting for the whole place (client tints per map)
	local L = game:GetService("Lighting")
	L.Ambient = Color3.fromRGB(104, 96, 118)
	L.OutdoorAmbient = Color3.fromRGB(116, 108, 132)
	L.ClockTime = 20.5 -- night: the cave is lit by neon and lamps, not the sky
	L.Brightness = 1.4
	L.ExposureCompensation = 0.1
	if not L:FindFirstChild("SparkSky") then
		local atm = Instance.new("Atmosphere")
		atm.Name = "SparkSky"
		atm.Density = 0.24
		atm.Color = Color3.fromRGB(90, 70, 120)
		atm.Decay = Color3.fromRGB(30, 18, 50)
		atm.Glare = 0
		atm.Haze = 1.6
		atm.Parent = L
	end
	local oldBloom = L:FindFirstChild("SparkBloom")
	local sky = L:FindFirstChild("SparkSky")
	if sky then sky.Density = 0.3 sky.Color = Color3.fromRGB(70, 78, 92) sky.Decay = Color3.fromRGB(26, 34, 40) sky.Haze = 1.8 end -- murky smog: lower-town haze, soft on the eyes
	if oldBloom then oldBloom.Intensity = 0.12 oldBloom.Size = 20 oldBloom.Threshold = 1.7 end
	if not L:FindFirstChild("SparkBloom") then
		local bloom = Instance.new("BloomEffect")
		bloom.Name = "SparkBloom"
		bloom.Intensity = 0.12
		bloom.Size = 20
		bloom.Threshold = 1.7
		bloom.Parent = L
	end
	return f
end

function LobbyService.toLobby(player)
	player:LoadCharacter()
	local char = player.Character
	if char then
		local hrp = char:WaitForChild("HumanoidRootPart", 5)
		if hrp then hrp.CFrame = LobbyCity.SPAWN * CFrame.new(math.random(-3, 3), 0, math.random(-2, 2)) end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then hum.WalkSpeed = 24 end
	end
	LobbyService.refreshPet(player)
end

---------------------------------------------------------------- lobby pets
local lobbyPets = {} -- [player] = {model, root, uid}

function LobbyService.refreshPet(player)
	local cur = lobbyPets[player]
	if cur then cur.model:Destroy() lobbyPets[player] = nil end
	if RunManager.byPlayer[player] then return end
	local d = DataService.get(player)
	local pet = d and d.petEquipped and d.pets[d.petEquipped]
	if not pet then return end
	local spec = Pets.spec(pet.tier, Pets.formOf(pet))
	local folder = workspace:FindFirstChild("LobbyPets") or Instance.new("Folder")
	folder.Name = "LobbyPets"
	folder.Parent = workspace
	local model, root = PetBuilder.build(spec, folder)
	Build.billboard(root, spec.name .. " Lv." .. pet.level, Color3.fromRGB(255, 220, 250), 3.4, UDim2.fromOffset(140, 24))
	lobbyPets[player] = { model = model, root = root, t = math.random() * 6 }
end

RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	for player, lp in pairs(lobbyPets) do
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and lp.root.Parent then
			lp.t += dt
			local behind = hrp.CFrame * CFrame.new(3, -1.6 + math.abs(math.sin(now * 5)) * 0.5, 4)
			local np = lp.root.Position:Lerp(behind.Position, math.min(1, dt * 5))
			lp.root.CFrame = CFrame.lookAt(np, Vector3.new(hrp.Position.X, np.Y, hrp.Position.Z))
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	local lp = lobbyPets[player]
	if lp then lp.model:Destroy() end
	lobbyPets[player] = nil
end)

---------------------------------------------------------------- rooms
local function roomInfo(room, viewer)
	local names, ids = {}, {}
	for _, p in ipairs(room.members) do
		table.insert(names, p.DisplayName)
		table.insert(ids, p.UserId)
	end
	return { id = room.id, mode = room.mode, memberIds = ids, host = room.host.DisplayName, hostId = room.host.UserId, members = names, max = Meta.Modes[room.mode].maxPlayers, map = room.map, difficulty = room.difficulty, countdown = room.countdownAt and math.max(0, math.ceil(room.countdownAt - os.clock())) or nil, mine = viewer and LobbyService.roomOf[viewer] == room }
end

function LobbyService.pushRooms()
	if not LobbyService.push then return end
	local everyone = {}
	for _, q in ipairs(Players:GetPlayers()) do
		local room = LobbyService.roomOf[q]
		table.insert(everyone, { name = q.DisplayName, userId = q.UserId, inRun = RunManager.byPlayer[q] ~= nil, party = room and room.id or nil })
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if not RunManager.byPlayer[p] then
			local list = {}
			for _, room in pairs(LobbyService.rooms) do
				local visible = room.mode == "Public" or room.host == p or LobbyService.roomOf[p] == room or (room.invited and room.invited[p.UserId])
				if room.mode == "Friends" and not visible then
					local ok, isFriend = pcall(function() return p:IsFriendsWith(room.host.UserId) end)
					visible = (ok and isFriend) or RunService:IsStudio()
				end
				if visible then table.insert(list, roomInfo(room, p)) end
			end
			LobbyService.push(p, "Rooms", { rooms = list, players = everyone })
		end
	end
end

local function removeFromRoom(player)
	local room = LobbyService.roomOf[player]
	if not room then return end
	LobbyService.roomOf[player] = nil
	local i = table.find(room.members, player)
	if i then table.remove(room.members, i) end
	if #room.members == 0 then
		LobbyService.rooms[room.id] = nil
	elseif room.host == player then
		room.host = room.members[1]
	end
end

local function startRoom(room)
	if room.started then return end
	room.started = true
	LobbyService.rooms[room.id] = nil
	for _, p in ipairs(room.members) do
		LobbyService.roomOf[p] = nil
		local lp = lobbyPets[p]
		if lp then lp.model:Destroy() lobbyPets[p] = nil end
	end
	RunManager.start(room.members, room.mode, room.map, room.difficulty)
	LobbyService.pushRooms()
end

local function newRoom(player, mode)
	nextRoom += 1
	local d = DataService.get(player)
	local room = { id = nextRoom, mode = mode, host = player, members = { player }, map = d and d.mapSelected or "Stage", difficulty = d and d.difficultySelected or 1 }
	LobbyService.rooms[room.id] = room
	LobbyService.roomOf[player] = room
	if mode == "Public" then room.countdownAt = os.clock() + 15 end
	return room
end

function LobbyService.action(player, action, arg)
	if RunManager.byPlayer[player] then return false, "อยู่ในรอบเล่นแล้ว" end
	if action == "play" then
		local mode = arg
		if not Meta.Modes[mode] then return false end
		removeFromRoom(player)
		if mode == "Solo" then
			local room = newRoom(player, "Solo")
			startRoom(room)
			return true
		elseif mode == "Endless" then
			local d = DataService.get(player)
			local room = newRoom(player, "Endless")
			if d and d.endlessSave then
				room.map = d.endlessSave.map or room.map
				room.difficulty = d.endlessSave.difficulty or room.difficulty
			end
			startRoom(room)
			return true
		elseif mode == "Friends" then
			newRoom(player, "Friends")
		elseif mode == "Public" then
			local joined = false
			for _, room in pairs(LobbyService.rooms) do
				local myDiff = (DataService.get(player) or {}).difficultySelected or 1
				if room.mode == "Public" and not room.started and room.difficulty == myDiff and #room.members < Meta.Modes.Public.maxPlayers then
					table.insert(room.members, player)
					LobbyService.roomOf[player] = room
					joined = true
					if #room.members >= Meta.Modes.Public.maxPlayers then startRoom(room) end
					break
				end
			end
			if not joined then newRoom(player, "Public") end
		end
		LobbyService.pushRooms()
		return true
	elseif action == "join" then
		local room = LobbyService.rooms[tonumber(arg) or 0]
		if not room or room.started then return false, "ห้องนี้ไม่มีแล้ว" end
		if #room.members >= Meta.Modes[room.mode].maxPlayers then return false, "ห้องเต็ม" end
		if room.mode == "Friends" and not (room.invited and room.invited[player.UserId]) and not RunService:IsStudio() then
			local ok, isFriend = pcall(function() return player:IsFriendsWith(room.host.UserId) end)
			if not (ok and isFriend) then return false, "ต้องได้รับคำชวนก่อน" end
		end
		removeFromRoom(player)
		table.insert(room.members, player)
		LobbyService.roomOf[player] = room
		LobbyService.pushRooms()
		return true
	elseif action == "leave" then
		removeFromRoom(player)
		LobbyService.pushRooms()
		return true
	elseif action == "invite" then
		local target = Players:GetPlayerByUserId(tonumber(arg) or 0)
		if not target or target == player then return false, "ไม่พบผู้เล่น" end
		if RunManager.byPlayer[target] then return false, target.DisplayName .. " กำลังเล่นอยู่" end
		local room = LobbyService.roomOf[player]
		if not room then
			room = newRoom(player, "Friends")
		end
		if room.host ~= player then return false, "เฉพาะหัวหน้าทีมชวนได้" end
		if #room.members >= Meta.Modes[room.mode].maxPlayers then return false, "ทีมเต็มแล้ว (" .. Meta.Modes[room.mode].maxPlayers .. " คน)" end
		room.invited = room.invited or {}
		room.invited[target.UserId] = true
		if LobbyService.push then LobbyService.push(target, "Invite", { room = room.id, from = player.DisplayName, fromId = player.UserId }) end
		LobbyService.pushRooms()
		return true, "ส่งคำชวนให้ " .. target.DisplayName .. " แล้ว"
	elseif action == "accept" then
		local room = LobbyService.rooms[tonumber(arg) or 0]
		if not room or room.started then return false, "ทีมนี้ไม่มีแล้ว" end
		if not (room.invited and room.invited[player.UserId]) and room.mode == "Friends" then return false, "ไม่ได้รับคำชวน" end
		if #room.members >= Meta.Modes[room.mode].maxPlayers then return false, "ทีมเต็มแล้ว" end
		removeFromRoom(player)
		table.insert(room.members, player)
		LobbyService.roomOf[player] = room
		LobbyService.pushRooms()
		return true, "เข้าทีมของ " .. room.host.DisplayName .. " แล้ว!"
	elseif action == "kick" then
		local room = LobbyService.roomOf[player]
		local target = Players:GetPlayerByUserId(tonumber(arg) or 0)
		if not room or room.host ~= player or not target or target == player then return false end
		if LobbyService.roomOf[target] == room then removeFromRoom(target) end
		LobbyService.pushRooms()
		return true
	elseif action == "difficulty" then
		local d = DataService.get(player)
		local lv = math.floor(tonumber(arg) or 1)
		local maxAllowed = math.min(#Meta.Difficulties, ((d.stats.maxDiff or 0) + 1))
		if RunService:IsStudio() then maxAllowed = #Meta.Difficulties end
		if lv < 1 or lv > maxAllowed then return false, "ปลดล็อกระดับ " .. lv .. " ด้วยการผ่าน wave " .. Meta.CLEAR_WAVE .. " ในระดับ " .. (lv - 1) end
		d.difficultySelected = lv
		local room = LobbyService.roomOf[player]
		if room and room.host == player and room.mode ~= "Public" then room.difficulty = lv end
		LobbyService.pushRooms()
		return true
	elseif action == "start" then
		local room = LobbyService.roomOf[player]
		if not room or room.host ~= player then return false, "เฉพาะหัวห้องกดเริ่มได้" end
		startRoom(room)
		return true
	end
	return false
end

-- public rooms auto-start on countdown
task.spawn(function()
	while true do
		task.wait(1)
		local changed = false
		for _, room in pairs(LobbyService.rooms) do
			if room.countdownAt and os.clock() >= room.countdownAt then
				startRoom(room)
				changed = true
			elseif room.countdownAt then
				changed = true
			end
		end
		if changed then LobbyService.pushRooms() end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	removeFromRoom(player)
	RunManager.leave(player)
	LobbyService.pushRooms()
end)

RunManager.onRunEnded.Event:Connect(function(player)
	if player.Parent then
		task.delay(4, function()
			if player.Parent and not RunManager.byPlayer[player] then
				LobbyService.toLobby(player)
				if LobbyService.push then LobbyService.push(player, "Run", { state = "Lobby" }) end
				LobbyService.pushRooms()
			end
		end)
	end
end)

function LobbyService.partyOf(player)
	local room = LobbyService.roomOf[player]
	if room and room.host == player then return room.members end
	return { player }
end

return LobbyService
