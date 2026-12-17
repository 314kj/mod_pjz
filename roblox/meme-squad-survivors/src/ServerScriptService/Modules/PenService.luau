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

PenService.isSub = function() return false end
local function slotsOf(player, p)
	return p.slots + (PenService.isSub(player) and 2 or 0)
end

function PenService.info(player)
	local d = DataService.get(player)
	local p = pen(d)
	return { slots = slotsOf(player, p), max = PenService.MAX_SLOTS, pets = p.pets, nextPrice = PenService.SLOT_PRICES[p.slots + 1], xpPerMin = PenService.XP_PER_MIN }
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
	local spec = Pets.spec(pet.tier, Pets.formOf(pet))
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
		local post = Build.part({ Size = Vector3.new(0.7, 2.6, 0.7), Position = p, Color = Color3.fromRGB(225, 195, 235), Parent = folder })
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
	local sign = Build.part({ Size = Vector3.new(1, 1, 1), Position = c + Vector3.new(0, 12, 0), Transparency = 1, Parent = folder })
	Build.billboard(sign, "🏥 โรงพยาบาลอนุบาลสัตว์ · ฝากผสมพันธุ์ / อัปดาว / เลี้ยงอัปเลเวล", Color3.fromRGB(255, 230, 250), 0, UDim2.fromOffset(420, 40))
	-- the nursery building: white clinic with a pink heart-cross, glass incubator dome and a reception desk
	local bpos = c + Vector3.new(8, 0, -10)
	Build.part({ Size = Vector3.new(14, 9, 8), Position = bpos + Vector3.new(0, 4.5, 0), Color = Color3.fromRGB(245, 235, 250), Parent = folder }).CanCollide = true
	Build.part({ Size = Vector3.new(15, 1, 9), Position = bpos + Vector3.new(0, 9.5, 0), Color = Color3.fromRGB(255, 140, 200), Parent = folder })
	local crossA = Build.part({ Size = Vector3.new(3.4, 1, 0.3), Position = bpos + Vector3.new(0, 7.2, 4.1), Color = Color3.fromRGB(255, 70, 130), Material = Enum.Material.Neon, Parent = folder })
	Build.part({ Size = Vector3.new(1, 3.4, 0.3), Position = bpos + Vector3.new(0, 7.2, 4.1), Color = Color3.fromRGB(255, 70, 130), Material = Enum.Material.Neon, Parent = folder })
	Build.light(crossA, Color3.fromRGB(255, 120, 180), 14, 0.8)
	local desk = Build.part({ Size = Vector3.new(6, 2.4, 2), Position = bpos + Vector3.new(0, 1.2, 5.6), Color = Color3.fromRGB(180, 120, 230), Parent = folder })
	desk.CanCollide = true
	local dome = Build.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(5, 5, 5), Position = bpos + Vector3.new(-9, 2.6, 2), Color = Color3.fromRGB(190, 230, 255), Material = Enum.Material.Glass, Transparency = 0.45, Parent = folder })
	Build.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 5.6, 5.6), CFrame = CFrame.new(bpos + Vector3.new(-9, 0.5, 2)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 160, 210), Parent = folder })
	local egg = Build.part({ Size = Vector3.new(1.8, 2.4, 1.8), Position = bpos + Vector3.new(-9, 2.3, 2), Color = Color3.fromRGB(255, 245, 220), Parent = folder })
	local em = Instance.new("SpecialMesh") em.MeshType = Enum.MeshType.Sphere em.Parent = egg
	Build.sparkles(dome, Color3.fromRGB(255, 220, 240))
	task.spawn(function()
		local t0 = os.clock()
		while egg.Parent do
			local k = os.clock() - t0
			egg.CFrame = CFrame.new(bpos + Vector3.new(-9, 2.3, 2)) * CFrame.Angles(0, 0, math.sin(k * 6) * 0.15 * (math.sin(k * 0.7) > 0.6 and 1 or 0.2))
			task.wait(1 / 20)
		end
	end)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "เปิดโรงพยาบาลอนุบาล 🏥"
	prompt.ObjectText = "เคาน์เตอร์"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = desk
	prompt.Triggered:Connect(function(who)
		if PenService.open then PenService.open(who) end
	end)
	local glow = Build.part({ Size = Vector3.new(1, 1, 1), Position = c + Vector3.new(0, 12, 0), Transparency = 1, Parent = folder })
	Build.light(glow, Color3.fromRGB(255, 220, 240), 30, 0.5)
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

---------------------------------------------------------------- nursery: breeding + star-up
local function nursery(d)
	d.nursery = d.nursery or {}
	return d.nursery
end

function PenService.nurseryInfo(player)
	local d = DataService.get(player)
	local n = nursery(d)
	local left = n.start and math.max(0, n.start + n.dur - os.time()) or nil
	return { a = n.a, b = n.b, start = n.start, dur = n.dur, left = left, rushPrice = left and math.max(100, math.ceil(left / 60) * 40) or nil }
end

local function rollBaby(pa, pb)
	local lo, hi = math.min(pa.tier, pb.tier), math.max(pa.tier, pb.tier)
	local tier = math.random(lo, hi)
	if math.random() < 0.06 then tier = math.min(Pets.COUNT, hi + 1) end -- lucky mutation
	local sa, sb = pa.stars or 0, pb.stars or 0
	local stars = 0
	if sa > 0 and sb > 0 and math.random() < 0.5 then stars = math.min(sa, sb) end
	local level = math.random(1, math.max(1, math.floor((pa.level + pb.level) / 6)))
	return tier, stars, level
end

function PenService.nurseryAction(player, action, arg)
	local d = DataService.get(player)
	if not d then return false end
	local n = nursery(d)
	if action == "breed" then
		if n.start then return false, "มีไข่กำลังฟักอยู่แล้ว" end
		local a, b = arg and arg.a, arg and arg.b
		local pa, pb = d.pets[a or ""], d.pets[b or ""]
		if not (pa and pb) or a == b then return false, "เลือกพ่อแม่ 2 ตัว" end
		if d.petEquipped == a or d.petEquipped == b then return false, "ตัวที่ใส่อยู่ฝากไม่ได้ เปลี่ยนตัวก่อน" end
		if pa.level < 10 or pb.level < 10 then return false, "พ่อแม่ต้องเลเวล 10 ขึ้นไป" end
		-- parents move into the nursery until the egg hatches
		local pen = d.pen and d.pen.pets or {}
		for _, uid in ipairs({ a, b }) do
			local i = table.find(pen, uid)
			if i then table.remove(pen, i) end
		end
		n.a, n.b = a, b
		n.parents = { [a] = pa, [b] = pb }
		d.pets[a], d.pets[b] = nil, nil
		n.start = os.time()
		n.dur = Pets.breedTime(pa.tier, pb.tier)
		PenService.refreshWorld(player)
		return true, "ฝากพ่อแม่แล้ว ไข่จะฟักใน " .. math.ceil(n.dur / 60) .. " นาที"
	elseif action == "rush" then
		local info = PenService.nurseryInfo(player)
		if not info.left or info.left <= 0 then return false end
		if d.coins < info.rushPrice then return false, "เหรียญไม่พอ (" .. info.rushPrice .. ")" end
		d.coins -= info.rushPrice
		n.dur = os.time() - n.start
		return true, "เร่งฟักแล้ว!"
	elseif action == "hatch" then
		if not n.start then return false end
		if os.time() < n.start + n.dur then return false, "ยังไม่ถึงเวลาฟัก" end
		local pa, pb = n.parents[n.a], n.parents[n.b]
		local tier, stars, level = rollBaby(pa, pb)
		-- parents come back home
		d.pets[n.a], d.pets[n.b] = pa, pb
		-- baby takes a parent's family (small chance of a surprise family)
		local form = math.random() < 0.2 and Pets.rollForm() or Pets.formOf(math.random() < 0.5 and pa or pb)
		local uid = DataService.newPet(d, tier, form)
		d.pets[uid].stars = stars
		d.pets[uid].level = level
		d.nursery = {}
		return true, "ลูกเกิดแล้ว! " .. Pets.nameOf(tier, form) .. (stars > 0 and (" " .. string.rep("★", stars)) or ""), { tier = tier, stars = stars, level = level, uid = uid, form = form }
	elseif action == "starUp" then
		local pet = d.pets[arg or ""]
		if not pet then return false end
		local stars = pet.stars or 0
		if stars >= Pets.MAX_STARS then return false, "ดาวเต็มแล้ว" end
		if pet.level < Pets.MAX_LEVEL then return false, "ต้องเลเวล " .. Pets.MAX_LEVEL .. " ก่อน" end
		local partner
		for uid, o in pairs(d.pets) do
			if uid ~= arg and o.tier == pet.tier and (o.stars or 0) == stars and o.level >= Pets.MAX_LEVEL and uid ~= d.petEquipped then partner = uid break end
		end
		if not partner then return false, "ต้องมีขั้น " .. pet.tier .. " (" .. Pets.nameOf(pet.tier, Pets.formOf(pet)) .. " หรือสายอื่นก็ได้) " .. stars .. "★ เลเวลเต็มอีก 1 ตัว" end
		d.pets[partner] = nil
		if d.pen then local i = table.find(d.pen.pets, partner) if i then table.remove(d.pen.pets, i) end end
		pet.stars = stars + 1
		pet.level = 1
		pet.xp = 0
		PenService.refreshWorld(player)
		return true, Pets.nameOf(pet.tier, Pets.formOf(pet)) .. " ขึ้นเป็น " .. string.rep("★", pet.stars) .. "!", { tier = pet.tier, stars = pet.stars, form = Pets.formOf(pet) }
	end
	return false
end

---------------------------------------------------------------- actions
function PenService.action(player, action, arg)
	local d = DataService.get(player)
	if not d then return false end
	local p = pen(d)
	PenService.accrue(player)
	if action == "add" then
		if not d.pets[arg] then return false end
		if table.find(p.pets, arg) then return false, "อยู่ในคอกแล้ว" end
		if #p.pets >= slotsOf(player, p) then return false, "คอกเต็ม (" .. slotsOf(player, p) .. " ช่อง)" end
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
