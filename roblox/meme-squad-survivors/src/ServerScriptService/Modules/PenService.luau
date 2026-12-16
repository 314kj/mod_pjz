-- Pet pen: park pets in the lobby pen to level them up while you're not in a run (even offline, up to 8h).
-- Pets in the pen wander around the shared pen; anyone can walk up and pet them for bonus XP.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Pets = require(ReplicatedStorage.Shared.Pets)
local Build = require(ReplicatedStorage.Shared.Build)
local PetBuilder = require(ReplicatedStorage.Shared.PetBuilder)
local DataService = require(script.Parent.DataService)

local PenService = {}
PenService.onChanged = nil -- function(player, text)
PenService.CENTER = Vector3.new(35, 0, 0)
PenService.RADIUS = 17
PenService.BASE_SLOTS = 3
PenService.MAX_SLOTS = 6
PenService.SLOT_PRICES = { [4] = 2000, [5] = 5000, [6] = 12000 }
PenService.XP_PER_MIN = 6
PenService.OFFLINE_CAP_SEC = 8 * 3600
PenService.PET_XP = 12 -- petting gives this much
PenService.PET_COOLDOWN = 30

local folder
local live = {} -- [model] = { owner = player, uid = uid, target = Vector3, nextMove = t, lastPet = {} }

local function pen(d)
	d.pen = d.pen or { slots = PenService.BASE_SLOTS, pets = {}, last = os.time() }
	return d.pen
end

-- give pen XP for the time since we last counted (capped for offline time)
function PenService.accrue(player)
	local d = DataService.get(player)
	if not d then return 0 end
	local p = pen(d)
	local now = os.time()
	local dt = math.clamp(now - (p.last or now), 0, PenService.OFFLINE_CAP_SEC)
	p.last = now
	if dt < 10 then return 0 end
	local xp = math.floor(dt / 60 * PenService.XP_PER_MIN)
	local ups = 0
	for i = #p.pets, 1, -1 do
		local pet = d.pets[p.pets[i]]
		if pet then
			ups += DataService.addPetXP(pet, xp)
		else
			table.remove(p.pets, i)
		end
	end
	return ups, xp, dt
end

function PenService.info(player)
	local d = DataService.get(player)
	local p = pen(d)
	return { slots = p.slots, max = PenService.MAX_SLOTS, pets = p.pets, nextPrice = PenService.SLOT_PRICES[p.slots + 1], xpPerMin = PenService.XP_PER_MIN }
end

---------------------------------------------------------------- the pen in the world
local function heartFx(pos)
	local p = Build.part({ Size = Vector3.new(1, 1, 1), Position = pos, Transparency = 1, Parent = folder })
	local pe = Build.sparkles(p, Color3.fromRGB(255, 110, 170))
	pe.Rate = 0
	pe.Speed = NumberRange.new(4, 8)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0) })
	pe:Emit(16)
	game:GetService("Debris"):AddItem(p, 1.5)
	local b = Build.billboard(p, "💖 +XP", Color3.fromRGB(255, 160, 210), 1.5, UDim2.fromOffset(90, 28))
	b.Label.TextTransparency = 0
end

local function spawnPenPet(owner, uid)
	local d = DataService.get(owner)
	local pet = d and d.pets[uid]
	if not pet then return end
	local spec = Pets.Tiers[pet.tier]
	local model, root = PetBuilder.build(spec, folder)
	local a = math.random() * math.pi * 2
	local start = PenService.CENTER + Vector3.new(math.cos(a) * 6, 0.3, math.sin(a) * 6)
	root.CFrame = CFrame.new(start)
	Build.billboard(root, spec.name .. " Lv." .. pet.level .. "\nของ " .. owner.DisplayName, Color3.fromRGB(255, 230, 250), 3.6, UDim2.fromOffset(150, 34))
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "ลูบ 💖"
	prompt.ObjectText = spec.name
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
	local info = { owner = owner, uid = uid, target = start, nextMove = 0, lastPet = {}, root = root, jumpUntil = 0 }
	live[model] = info
	prompt.Triggered:Connect(function(who)
		local now = os.clock()
		if info.lastPet[who] and now - info.lastPet[who] < PenService.PET_COOLDOWN then return end
		info.lastPet[who] = now
		local od = DataService.get(owner)
		local p2 = od and od.pets[uid]
		if not p2 then return end
		local bonus = who == owner and PenService.PET_XP or PenService.PET_XP * 2 -- friends petting is worth more
		local ups = DataService.addPetXP(p2, bonus)
		info.jumpUntil = now + 0.6
		heartFx(root.Position + Vector3.new(0, 2.5, 0))
		if who ~= owner then
			local wd = DataService.get(who)
			if wd then wd.coins += 5 end
			if PenService.onChanged then PenService.onChanged(owner, who.DisplayName .. " มาลูบ " .. spec.name .. " ของคุณ! 💖") end
		end
		if ups > 0 and PenService.onChanged then PenService.onChanged(owner, spec.name .. " เลเวลอัป! Lv." .. p2.level) end
		if PenService.onChanged then PenService.onChanged(who, nil) end
	end)
end

function PenService.refreshWorld(player)
	for model, info in pairs(live) do
		if info.owner == player then
			live[model] = nil
			model:Destroy()
		end
	end
	if not player.Parent then return end
	local d = DataService.get(player)
	if not d then return end
	for _, uid in ipairs(pen(d).pets) do spawnPenPet(player, uid) end
end

function PenService.buildWorld(parent)
	folder = Instance.new("Folder")
	folder.Name = "PetPen"
	folder.Parent = parent
	local c = PenService.CENTER
	-- grassy floor, white picket fence, little house and food bowls
	Build.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, PenService.RADIUS * 2, PenService.RADIUS * 2), CFrame = CFrame.new(c + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(140, 230, 150), Material = Enum.Material.Grass, Parent = folder })
	for i = 0, 27 do
		local a = i / 28 * math.pi * 2
		local p = c + Vector3.new(math.cos(a) * PenService.RADIUS, 1.4, math.sin(a) * PenService.RADIUS)
		local post = Build.part({ Size = Vector3.new(0.7, 2.6, 0.7), Position = p, Color = Color3.fromRGB(255, 245, 250), Parent = folder })
		post.CanCollide = true
		Build.part({ Size = Vector3.new(0.75, 0.6, 0.75), CFrame = CFrame.new(p + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, a, math.rad(45)), Color = Color3.fromRGB(255, 150, 200), Parent = folder })
	end
	local house = c + Vector3.new(-9, 0, -9)
	Build.part({ Size = Vector3.new(6, 4, 5), Position = house + Vector3.new(0, 2, 0), Color = Color3.fromRGB(255, 190, 220), Parent = folder })
	local roof = Instance.new("WedgePart")
	roof.Anchored = true
	roof.Size = Vector3.new(6.4, 2.5, 2.8)
	roof.CFrame = CFrame.new(house + Vector3.new(0, 5.2, 1.3))
	roof.Color = Color3.fromRGB(180, 90, 230)
	roof.Parent = folder
	local roof2 = roof:Clone()
	roof2.CFrame = CFrame.new(house + Vector3.new(0, 5.2, -1.3)) * CFrame.Angles(0, math.pi, 0)
	roof2.Parent = folder
	Build.part({ Size = Vector3.new(2, 2.6, 0.2), Position = house + Vector3.new(0, 1.3, 2.55), Color = Color3.fromRGB(90, 40, 70), Parent = folder })
	for i = 1, 3 do
		local bowl = Build.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.7, 2.2, 2.2), CFrame = CFrame.new(c + Vector3.new(6 + i * 2.6, 0.5, 8)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(80, 200, 255), Parent = folder })
		Build.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 1.8, 1.8), CFrame = CFrame.new(c + Vector3.new(6 + i * 2.6, 0.85, 8)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 210, 120), Parent = folder })
	end
	local sign = Build.part({ Size = Vector3.new(1, 1, 1), Position = c + Vector3.new(0, 9, 0), Transparency = 1, Parent = folder })
	Build.billboard(sign, "🏠 คอกสัตว์เลี้ยง · ใส่สัตว์ไว้ อัปเลเวลเองแม้ออฟไลน์!", Color3.fromRGB(255, 230, 250), 0, UDim2.fromOffset(360, 40))
	local glow = Build.part({ Size = Vector3.new(1, 1, 1), Position = c + Vector3.new(0, 12, 0), Transparency = 1, Parent = folder })
	Build.light(glow, Color3.fromRGB(255, 220, 240), 40, 1.5)
end

-- wander + happy jumps
RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	for model, info in pairs(live) do
		local root = info.root
		if not root.Parent then
			live[model] = nil
		else
			if now >= info.nextMove then
				local a = math.random() * math.pi * 2
				local r = math.random() * (PenService.RADIUS - 3)
				info.target = PenService.CENTER + Vector3.new(math.cos(a) * r, 0.3, math.sin(a) * r)
				info.nextMove = now + 3 + math.random() * 4
			end
			local pos = root.Position
			local flatPos = Vector3.new(pos.X, 0.3, pos.Z)
			local dir = info.target - flatPos
			local np = flatPos
			if dir.Magnitude > 0.3 then np = flatPos + dir.Unit * math.min(dir.Magnitude, 5 * dt) end
			local hop = math.abs(math.sin(now * 6 + root.Position.X)) * 0.25
			if now < info.jumpUntil then hop = math.sin((info.jumpUntil - now) / 0.6 * math.pi) * 2.5 end
			local face = dir.Magnitude > 0.3 and (np + dir.Unit) or (np + root.CFrame.LookVector)
			root.CFrame = CFrame.lookAt(np + Vector3.new(0, hop, 0), Vector3.new(face.X, np.Y + hop, face.Z))
		end
	end
end)

---------------------------------------------------------------- actions
function PenService.action(player, action, arg)
	local d = DataService.get(player)
	if not d then return false end
	local p = pen(d)
	PenService.accrue(player)
	if action == "add" then
		if not d.pets[arg] then return false end
		if table.find(p.pets, arg) then return false, "อยู่ในคอกแล้ว" end
		if #p.pets >= p.slots then return false, "คอกเต็ม (" .. p.slots .. " ช่อง)" end
		if d.petEquipped == arg then return false, "ตัวที่ใส่อยู่วางในคอกไม่ได้ เปลี่ยนตัวก่อน" end
		table.insert(p.pets, arg)
		PenService.refreshWorld(player)
		return true, "ปล่อยเข้าคอกแล้ว! จะได้ XP " .. PenService.XP_PER_MIN .. "/นาที"
	elseif action == "remove" then
		local i = table.find(p.pets, arg)
		if not i then return false end
		table.remove(p.pets, i)
		PenService.refreshWorld(player)
		return true, "เอาออกจากคอกแล้ว"
	elseif action == "buySlot" then
		local nextSlot = p.slots + 1
		local price = PenService.SLOT_PRICES[nextSlot]
		if not price then return false, "ช่องเต็มสูงสุดแล้ว" end
		if d.coins < price then return false, "เหรียญไม่พอ (" .. price .. ")" end
		d.coins -= price
		p.slots = nextSlot
		return true, "ปลดช่องที่ " .. nextSlot .. " แล้ว!"
	end
	return false
end

-- keep pens ticking while players are online
task.spawn(function()
	while true do
		task.wait(60)
		for _, pl in ipairs(Players:GetPlayers()) do
			local ups = PenService.accrue(pl)
			if ups and ups > 0 and PenService.onChanged then PenService.onChanged(pl, "สัตว์ในคอกเลเวลอัป " .. ups .. " ครั้ง! 🏠") end
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	PenService.accrue(player)
	for model, info in pairs(live) do
		if info.owner == player then
			live[model] = nil
			model:Destroy()
		end
	end
end)

return PenService
