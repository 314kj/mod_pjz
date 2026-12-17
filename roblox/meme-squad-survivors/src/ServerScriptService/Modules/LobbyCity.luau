-- Hamster City: the big underground town around the lobby stage.
-- Parkour tower, free bubble-tea stand, hamster-wheel factory, river + bridge, skyscrapers,
-- a cave ceiling with lamps, and 6 hidden golden seeds (easter eggs).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Build = require(ReplicatedStorage.Shared.Build)
local HamsterBuilder = require(script.Parent.HamsterBuilder)
local Enemies = require(ReplicatedStorage.Shared.Enemies)

local LobbyCity = {}
LobbyCity.RADIUS = 215 -- wind wall radius (the stage itself is radius ~65)
LobbyCity.DataService = nil -- set by Main
LobbyCity.onReward = nil -- function(player, text)

local NEON = Enum.Material.Neon
local PINK, CYAN, GOLD, PURPLE = Color3.fromRGB(255, 80, 200), Color3.fromRGB(80, 220, 255), Color3.fromRGB(255, 210, 80), Color3.fromRGB(120, 70, 190)

local function P(parent, props)
	props.Parent = parent
	props.Anchored = true
	if props.CanCollide == nil then props.CanCollide = true end
	return Build.part(props)
end

local function sign(parent, pos, text, color)
	local holder = P(parent, { Size = Vector3.new(1, 1, 1), Position = pos, Transparency = 1, CanCollide = false })
	Build.billboard(holder, text, color or GOLD, 0, UDim2.fromOffset(260, 46))
	return holder
end

local function prompt(part, action, object, hold)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = action
	pp.ObjectText = object or ""
	pp.HoldDuration = hold or 0
	pp.MaxActivationDistance = 12
	pp.RequiresLineOfSight = false
	pp.Parent = part
	return pp
end

---------------------------------------------------------------- golden seeds (easter eggs)
local SEED_REWARD = 5000
local seeds = {}
local seedParts = {}
local function goldenSeed(parent, id, pos)
	local s = P(parent, { Name = "GoldenSeed_" .. id, Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 2.2, 1.6), Position = pos, Color = GOLD, Material = NEON, CanCollide = false, CanTouch = true })
	Build.light(s, GOLD, 10, 2)
	Build.sparkles(s, GOLD)
	table.insert(seeds, id)
	seedParts[id] = s
end

-- pick up golden seeds by walking near them (more reliable than Touched for anchored, non-colliding parts)
local function collectSeed(player, id)
	local d = LobbyCity.DataService and LobbyCity.DataService.get(player)
	if not d then return end
	d.goldenSeeds = d.goldenSeeds or {}
	if d.goldenSeeds[id] then return end
	d.goldenSeeds[id] = os.time()
	local n = 0
	for _ in pairs(d.goldenSeeds) do n += 1 end
	if n >= #seeds then
		d.coins += SEED_REWARD
		if LobbyCity.onReward then LobbyCity.onReward(player, "🌻 เจอเมล็ดทองครบ " .. #seeds .. " เม็ด! รับ " .. SEED_REWARD .. " เหรียญ") end
	elseif LobbyCity.onReward then
		LobbyCity.onReward(player, "🌻 เจอเมล็ดทองลับ " .. n .. "/" .. #seeds .. " (ครบได้รางวัลใหญ่!)")
	end
end
task.spawn(function()
	while true do
		task.wait(0.4)
		for _, player in ipairs(Players:GetPlayers()) do
			local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if hrp then
				for id, part in pairs(seedParts) do
					if part.Parent and (hrp.Position - part.Position).Magnitude < 5 then collectSeed(player, id) end
				end
			end
		end
	end
end)

---------------------------------------------------------------- bubble tea (free, drink for a speed boost)
local function makeTea()
	local tool = Instance.new("Tool")
	tool.Name = "ชานมไข่มุก"
	tool.ToolTip = "คลิกเพื่อดื่ม: วิ่งเร็วขึ้น 10 วินาที"
	tool.CanBeDropped = false
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Shape = Enum.PartType.Cylinder
	handle.Size = Vector3.new(1.4, 0.9, 0.9)
	handle.Color = Color3.fromRGB(220, 180, 140)
	handle.Material = Enum.Material.Glass
	handle.Transparency = 0.2
	handle.CanCollide = false
	handle.Parent = tool
	tool.GripForward = Vector3.new(0, 0, -1)
	tool.GripUp = Vector3.new(1, 0, 0)
	local straw = Instance.new("Part")
	straw.Size = Vector3.new(0.15, 0.15, 1.2)
	straw.Color = PINK
	straw.Material = NEON
	straw.CanCollide = false
	straw.CFrame = handle.CFrame * CFrame.new(0.9, 0, 0) * CFrame.Angles(0, math.rad(90), 0)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = handle, straw
	w.Parent = straw
	straw.Parent = tool
	tool.Activated:Connect(function()
		local char = tool.Parent
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum then return end
		tool:Destroy()
		local base = hum.WalkSpeed
		hum.WalkSpeed = base + 14
		task.delay(10, function()
			if hum.Parent and hum.WalkSpeed > base then hum.WalkSpeed = base end
		end)
	end)
	return tool
end

---------------------------------------------------------------- build
function LobbyCity.build(f)
	local city = Instance.new("Folder")
	city.Name = "HamsterCity"
	city.Parent = f
	local R = LobbyCity.RADIUS

	-- ground ring around the stage (slightly below it) with neon street rings
	P(city, { Name = "CityGround", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, R * 2 + 20, R * 2 + 20), CFrame = CFrame.new(0, -0.62, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(80, 60, 120), Material = Enum.Material.Pavement })
	for _, r in ipairs({ 80, 150 }) do
		P(city, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, r * 2, r * 2), CFrame = CFrame.new(0, -0.08, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = CYAN, Material = NEON, Transparency = 0.7, CanCollide = false })
		P(city, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, r * 2 - 3, r * 2 - 3), CFrame = CFrame.new(0, -0.07, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(45, 30, 70), Material = Enum.Material.Slate, CanCollide = false })
	end

	-- cave walls + ceiling (underground town feel)
	for i = 1, 36 do
		local a = i / 36 * math.pi * 2
		local h = 130
		P(city, { Size = Vector3.new(42, h, 22), CFrame = CFrame.new(math.cos(a) * (R + 16), h / 2 - 1, math.sin(a) * (R + 16)) * CFrame.Angles(0, -a + (i % 3) * 0.2, 0), Color = Color3.fromRGB(55, 40, 80):Lerp(Color3.fromRGB(80, 60, 110), (i % 4) / 4), Material = Enum.Material.Rock })
	end
	P(city, { Name = "CaveCeiling", Shape = Enum.PartType.Cylinder, Size = Vector3.new(6, R * 2 + 60, R * 2 + 60), CFrame = CFrame.new(0, 125, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(35, 25, 55), Material = Enum.Material.Rock, CanCollide = false })
	for i = 1, 40 do
		local a = i * 2.4
		local r = 40 + (i * 53) % (R - 40)
		local len = 6 + (i * 7) % 14
		local tip = P(city, { Size = Vector3.new(3, len, 3), CFrame = CFrame.new(math.cos(a) * r, 122 - len / 2, math.sin(a) * r) * CFrame.Angles(0, a, 0), Color = Color3.fromRGB(70, 55, 100), Material = Enum.Material.Rock, CanCollide = false })
		if i % 3 == 0 then
			local lamp = P(city, { Shape = Enum.PartType.Ball, Size = Vector3.new(2.4, 2.4, 2.4), Position = tip.Position - Vector3.new(0, len / 2 + 1.4, 0), Color = ({ PINK, CYAN, GOLD })[i % 3 + 1], Material = NEON, CanCollide = false })
			Build.light(lamp, lamp.Color, 40, 1.4)
		end
	end

	---------------------------------------------------------------- parkour tower (east)
	local pk = Vector3.new(140, 0, 0)
	sign(city, pk + Vector3.new(0, 10, -18), "🏃 ปาร์กัวหอคอย · ขึ้นไปถึงยอดรับรางวัล!", CYAN)
	local steps = 26
	for i = 1, steps do
		local a = i * 0.55
		local r = 16 + math.sin(i * 0.7) * 3
		local y = 2 + i * 2.6
		local col = Color3.fromHSV((i / steps) % 1, 0.6, 1)
		local plat = P(city, { Size = Vector3.new(6, 1, 6), CFrame = CFrame.new(pk + Vector3.new(math.cos(a) * r, y, math.sin(a) * r)) * CFrame.Angles(0, -a, 0), Color = col, Material = Enum.Material.SmoothPlastic })
		P(city, { Size = Vector3.new(6.2, 0.15, 6.2), CFrame = plat.CFrame * CFrame.new(0, 0.58, 0), Color = col, Material = NEON, Transparency = 0.4, CanCollide = false })
	end
	local topY = 2 + (steps + 1) * 2.6
	local top = P(city, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.5, 18, 18), CFrame = CFrame.new(pk + Vector3.new(0, topY, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = GOLD, Material = Enum.Material.Glass })
	P(city, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(topY, 6, 6), CFrame = CFrame.new(pk + Vector3.new(0, topY / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = PURPLE, Material = Enum.Material.Glass, Transparency = 0.3 })
	local chest = P(city, { Size = Vector3.new(4, 3, 3), Position = top.Position + Vector3.new(0, 2.3, 0), Color = Color3.fromRGB(170, 110, 60) })
	P(city, { Size = Vector3.new(4.2, 0.6, 3.2), Position = chest.Position + Vector3.new(0, 1.6, 0), Color = GOLD, Material = NEON, CanCollide = false })
	Build.light(chest, GOLD, 20, 2)
	local pp = prompt(chest, "รับรางวัลปาร์กัว", "หีบยอดหอคอย")
	pp.Triggered:Connect(function(player)
		local d = LobbyCity.DataService and LobbyCity.DataService.get(player)
		if not d then return end
		local today = os.date("!%Y-%m-%d")
		if d.parkourDay == today then
			if LobbyCity.onReward then LobbyCity.onReward(player, "วันนี้รับรางวัลปาร์กัวไปแล้ว พรุ่งนี้มาใหม่นะ!") end
			return
		end
		d.parkourDay = today
		d.coins += 500
		if LobbyCity.onReward then LobbyCity.onReward(player, "🏆 พิชิตหอคอย! รับ 500 เหรียญ (รับได้วันละครั้ง)") end
	end)
	goldenSeed(city, "tower", top.Position + Vector3.new(6, 3, 0))

	---------------------------------------------------------------- hamster wheel factory (north)
	local fc = Vector3.new(0, 0, -150)
	sign(city, fc + Vector3.new(0, 44, 18), "⚙ โรงงานพลังล้อหนู", GOLD)
	P(city, { Size = Vector3.new(60, 26, 34), Position = fc + Vector3.new(0, 13, -14), Color = Color3.fromRGB(110, 80, 150), Material = Enum.Material.Brick })
	for x = -24, 24, 8 do
		P(city, { Size = Vector3.new(4, 4, 0.4), Position = fc + Vector3.new(x, 18, 3.2), Color = GOLD, Material = NEON, Transparency = 0.2, CanCollide = false })
	end
	for _, x in ipairs({ -18, 18 }) do
		local ch = P(city, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(22, 6, 6), CFrame = CFrame.new(fc + Vector3.new(x, 37, -22)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(90, 70, 120), Material = Enum.Material.Brick })
		local smoke = Instance.new("Smoke")
		smoke.Color = Color3.fromRGB(230, 210, 255)
		smoke.Opacity = 0.15
		smoke.RiseVelocity = 6
		smoke.Size = 6
		smoke.Parent = ch
	end
	-- the giant wheel (spins) with a hamster running inside
	local wheel = Instance.new("Model")
	wheel.Name = "BigWheel"
	local hub = P(wheel, { Name = "Hub", Shape = Enum.PartType.Cylinder, Size = Vector3.new(10, 3, 3), CFrame = CFrame.new(fc + Vector3.new(0, 16, 14)), Color = GOLD, Material = Enum.Material.Metal, CanCollide = false })
	wheel.PrimaryPart = hub
	for i = 1, 24 do
		local a = i / 24 * math.pi * 2
		P(wheel, { Size = Vector3.new(10, 1, 4.6), CFrame = hub.CFrame * CFrame.Angles(a, 0, 0) * CFrame.new(0, 14, 0), Color = i % 2 == 0 and PINK or CYAN, Material = NEON, Transparency = 0.15, CanCollide = false })
		if i % 4 == 0 then P(wheel, { Size = Vector3.new(0.6, 28, 0.6), CFrame = hub.CFrame * CFrame.Angles(a, 0, 0), Color = Color3.fromRGB(200, 200, 220), Material = Enum.Material.Metal, CanCollide = false }) end
	end
	wheel.Parent = city
	local runner = Enemies.Types.Chonk
	local hm, hroot = HamsterBuilder.build({ name = "Wheel Worker", fur = runner.fur, belly = runner.belly, outfit = { "headband" } }, 1.1, city, false)
	hroot.CFrame = CFrame.new(fc + Vector3.new(0, 4.4, 14))
	for _, d in ipairs(hm:GetDescendants()) do if d:IsA("BasePart") then d.Anchored = true end end
	Build.billboard(hroot, "แฮมคนงาน (วิ่งตลอดกะ)", CYAN, 6, UDim2.fromOffset(170, 30))
	local base = hub.CFrame
	local hbase = hm:GetPivot()
	local t = 0
	RunService.Heartbeat:Connect(function(dt)
		t += dt
		wheel:PivotTo(base * CFrame.Angles(-t * 1.2, 0, 0))
		hm:PivotTo(hbase * CFrame.new(0, math.abs(math.sin(t * 9)) * 0.6, 0))
	end)
	-- conveyor with crates of seeds
	P(city, { Size = Vector3.new(4, 1.2, 40), Position = fc + Vector3.new(26, 0.6, 30), Color = Color3.fromRGB(60, 60, 70), Material = Enum.Material.DiamondPlate })
	for k = 0, 4 do
		P(city, { Size = Vector3.new(2.6, 2.6, 2.6), Position = fc + Vector3.new(26, 2.5, 14 + k * 8), Color = Color3.fromRGB(190, 140, 80), Material = Enum.Material.Wood })
	end
	goldenSeed(city, "factory", fc + Vector3.new(-28, 3, -34))

	---------------------------------------------------------------- river + bridge (south)
	local rz = 120
	P(city, { Name = "River", Size = Vector3.new(R * 2, 0.4, 16), Position = Vector3.new(0, -0.2, rz), Color = Color3.fromRGB(60, 170, 255), Material = Enum.Material.Glass, Transparency = 0.25, CanCollide = false })
	P(city, { Size = Vector3.new(R * 2, 0.2, 16), Position = Vector3.new(0, -0.05, rz), Color = Color3.fromRGB(120, 220, 255), Material = NEON, Transparency = 0.85, CanCollide = false })
	for _, side in ipairs({ -1, 1 }) do
		P(city, { Size = Vector3.new(R * 2, 1.4, 1.2), Position = Vector3.new(0, 0.4, rz + side * 8.6), Color = Color3.fromRGB(110, 90, 140), Material = Enum.Material.Cobblestone })
	end
	-- arched bridge
	for i = -6, 6 do
		local y = 3.2 * math.cos(i / 6 * math.pi / 2)
		P(city, { Size = Vector3.new(10, 1, 3), CFrame = CFrame.new(0, y + 0.2, rz + i * 2.8) * CFrame.Angles(math.rad(-i * 4), 0, 0), Color = Color3.fromRGB(200, 150, 110), Material = Enum.Material.Wood })
		if i % 3 == 0 then
			for _, x in ipairs({ -5, 5 }) do
				local post = P(city, { Size = Vector3.new(0.6, 3, 0.6), Position = Vector3.new(x, y + 1.9, rz + i * 2.8), Color = GOLD, Material = Enum.Material.Metal })
				if i == 0 then Build.light(post, GOLD, 14, 1) end
			end
		end
	end
	sign(city, Vector3.new(0, 9, rz), "🌉 สะพานเมล็ดทอง", GOLD)
	goldenSeed(city, "bridge", Vector3.new(0, 1.2, rz + 1)) -- under the bridge arch
	-- waterfall at the river's west end, with a secret seed behind it
	local wf = Vector3.new(-R + 6, 0, rz)
	P(city, { Size = Vector3.new(2, 60, 16), Position = wf + Vector3.new(0, 30, 0), Color = Color3.fromRGB(150, 220, 255), Material = Enum.Material.Glass, Transparency = 0.45, CanCollide = false })
	goldenSeed(city, "waterfall", wf + Vector3.new(-3, 2, 0))

	---------------------------------------------------------------- skyscrapers (south, beyond the river)
	local rng = Random.new(7)
	local tallest
	for i = 1, 14 do
		local x = -150 + (i - 1) * 22 + rng:NextNumber(-3, 3)
		local z = 160 + rng:NextNumber(-6, 18)
		if (Vector3.new(x, 0, z)).Magnitude < R - 20 then
			local h = rng:NextNumber(20, 70)
			local w = rng:NextNumber(10, 15)
			local b = P(city, { Size = Vector3.new(w, h, w), Position = Vector3.new(x, h / 2, z), Color = Color3.fromRGB(60, 45, 95):Lerp(Color3.fromRGB(90, 60, 140), rng:NextNumber()), Material = Enum.Material.Concrete })
			for y = 6, h - 4, 7 do
				P(city, { Size = Vector3.new(w + 0.2, 1.2, w + 0.2), Position = Vector3.new(x, y, z), Color = ({ PINK, CYAN, GOLD })[(i + y) % 3 + 1], Material = NEON, Transparency = 0.5, CanCollide = false })
			end
			if not tallest or h > tallest.Size.Y then tallest = b end
		end
	end
	if tallest then goldenSeed(city, "rooftop", tallest.Position + Vector3.new(0, tallest.Size.Y / 2 + 2, 0)) end
	sign(city, Vector3.new(0, 30, 175), "🏙 ตัวเมืองแฮมใต้ดิน", PINK)

	---------------------------------------------------------------- bubble tea stand (west, free)
	local st = Vector3.new(-130, 0, -10)
	P(city, { Size = Vector3.new(18, 10, 12), Position = st + Vector3.new(0, 5, 0), Color = Color3.fromRGB(255, 200, 220), Material = Enum.Material.SmoothPlastic })
	for k = 0, 5 do
		P(city, { Size = Vector3.new(3.2, 0.6, 14), Position = st + Vector3.new(-8 + k * 3.2, 10.6, 0), Color = k % 2 == 0 and PINK or Color3.new(1, 1, 1) })
	end
	local counter = P(city, { Size = Vector3.new(16, 3.4, 3), Position = st + Vector3.new(0, 1.7, 7.5), Color = Color3.fromRGB(160, 110, 80), Material = Enum.Material.Wood })
	for k = -2, 2 do
		P(city, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 1, 1), CFrame = CFrame.new(counter.Position + Vector3.new(k * 2.6, 2.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(220, 180, 140), Material = Enum.Material.Glass, Transparency = 0.2, CanCollide = false })
	end
	sign(city, st + Vector3.new(0, 15, 6), "🧋 ชานมฟรี! หยิบแล้วดื่ม วิ่งไวขึ้น", PINK)
	local teaPrompt = prompt(counter, "หยิบชานมไข่มุก", "ร้านชานมฟรี")
	teaPrompt.Triggered:Connect(function(player)
		local bp = player:FindFirstChildOfClass("Backpack")
		local char = player.Character
		if not bp then return end
		if bp:FindFirstChild("ชานมไข่มุก") or (char and char:FindFirstChild("ชานมไข่มุก")) then return end
		makeTea().Parent = bp
	end)
	goldenSeed(city, "teashop", st + Vector3.new(0, 1.4, -4.5)) -- inside, behind the counter

	---------------------------------------------------------------- little houses dotted around
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2 + 0.3
		local r = 100 + (i % 3) * 12
		local pos = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		-- keep clear of the big landmarks
		if (pos - pk).Magnitude > 34 and (pos - fc).Magnitude > 50 and math.abs(pos.Z - rz) > 22 and (pos - st).Magnitude > 26 and pos.Z < 140 then
			local col = Color3.fromHSV(i / 10, 0.35, 1)
			P(city, { Size = Vector3.new(10, 7, 10), Position = pos + Vector3.new(0, 3.5, 0), Color = col })
			P(city, { Size = Vector3.new(11, 1.2, 11), Position = pos + Vector3.new(0, 7.6, 0), Color = col:Lerp(Color3.new(0, 0, 0), 0.25) })
			P(city, { Size = Vector3.new(2.4, 4, 0.3), Position = pos + Vector3.new(0, 2, 0) + (Vector3.new(0, 0, 0) - pos).Unit * 5.1, Color = Color3.fromRGB(150, 100, 60), CanCollide = false })
			P(city, { Size = Vector3.new(2, 2, 0.3), Position = pos + Vector3.new(0, 4.5, 0) + (Vector3.new(0, 0, 0) - pos).Unit * 5.1 + Vector3.new(3, 0, 0), Color = GOLD, Material = NEON, CanCollide = false })
		end
	end

	return city
end

return LobbyCity
