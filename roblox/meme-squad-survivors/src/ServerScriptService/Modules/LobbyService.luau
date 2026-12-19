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
local LobbyWorld = require(script.Parent.LobbyTree) -- Acorn Hollow (2026-12-20); the old Wheelhouse Island stays in LobbyWorld.luau

local LobbyService = {}
LobbyService.City = LobbyWorld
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
	-- Wheelhouse Island (rebuilt 2026-12-19; the old underground city module is kept but unused)
	LobbyWorld.build(f)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.CFrame = LobbyWorld.SPAWN * CFrame.new(0, -3.2, 0)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Duration = 0
	spawn.Parent = f
	-- the island floats: anyone who falls off (and is not on the secret ledge) is put back on the spawn pad
	task.spawn(function()
		while f.Parent do
			task.wait(0.5)
			for _, p in ipairs(Players:GetPlayers()) do
				local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if hrp and hrp.Position.Y < -45 and Vector3.new(hrp.Position.X, 0, hrp.Position.Z).Magnitude < 400 then
					hrp.CFrame = LobbyWorld.SPAWN
					hrp.AssemblyLinearVelocity = Vector3.zero
				end
			end
		end
	end)
	return f
end

function LobbyService.toLobby(player)
	player:LoadCharacter()
	local char = player.Character
	if char then
		local hrp = char:WaitForChild("HumanoidRootPart", 5)
		if hrp then hrp.CFrame = LobbyWorld.SPAWN * CFrame.new(math.random(-3, 3), 0, math.random(-2, 2)) end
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
