-- Hamster Havoc: client. Lobby menus, run HUD, level-up cards, shop, results.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Stats = require(Shared.Stats)
local Rarity = require(Shared.Rarity)
local Items = require(Shared.Items)
local Weapons = require(Shared.Weapons)
local Pets = require(Shared.Pets)
local Meta = require(Shared.Meta)
local PetBuilder = require(Shared.PetBuilder)
local Kit = require(script.Parent:WaitForChild("UI"):WaitForChild("Kit"))
local C, new = Kit.C, Kit.new

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Request = Remotes:WaitForChild("Request")
local Push = Remotes:WaitForChild("Push")

local state = { profile = nil, run = nil, me = nil, shop = nil, rooms = {}, screen = nil }

local gui = new("ScreenGui", { Name = "HamsterHavocUI", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui") })
-- shrink the whole UI on small screens (phones, small Studio windows)
local layers
local function rescale()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local v = cam.ViewportSize
	local s = math.clamp(math.min(v.X / 1280, v.Y / 760), 0.2, 1.2)
	for _, layer in pairs(layers) do
		layer.Size = UDim2.fromScale(1 / s, 1 / s)
		layer.UIScale.Scale = s
	end
end

layers = {}
for _, name in ipairs({ "Lobby", "Run", "Modal", "Toast" }) do
	layers[name] = new("Frame", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui })
	new("UIScale", { Parent = layers[name] })
end
rescale()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

---------------------------------------------------------------- toasts
local toastY = 0
local function toast(text, color)
	local t = new("Frame", { Size = UDim2.fromOffset(520, 46), Position = UDim2.new(0.5, 0, 0, 120 + toastY), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = C.bg, BackgroundTransparency = 0.1, Parent = layers.Toast })
	Kit.corner(t, 14)
	Kit.glowStroke(t, 2, color or C.pink, C.cyan)
	Kit.text(t, { Size = UDim2.new(1, -20, 1, -10), Position = UDim2.fromOffset(10, 5), Text = text, TextColor3 = color or C.text })
	toastY += 52
	task.delay(2.8, function()
		TweenService:Create(t, TweenInfo.new(0.4), { BackgroundTransparency = 1, Position = t.Position - UDim2.fromOffset(0, 20) }):Play()
		task.wait(0.4)
		t:Destroy()
		toastY = math.max(0, toastY - 52)
	end)
end

local function req(kind, arg)
	local ok, msg, data = Request:InvokeServer(kind, arg)
	if msg then toast(msg, ok and C.green or C.red) end
	return ok, data
end

local function clear(frame)
	for _, c in ipairs(frame:GetChildren()) do
		if not c:IsA("UIScale") then c:Destroy() end
	end
end

---------------------------------------------------------------- top bar (always visible)
local top = new("Frame", { Size = UDim2.new(1, 0, 0, 64), BackgroundTransparency = 1, Parent = layers.Lobby })
local coinBox = new("Frame", { Size = UDim2.fromOffset(200, 44), Position = UDim2.new(1, -220, 0, 12), BackgroundColor3 = C.bg, Parent = top })
Kit.corner(coinBox, 22)
Kit.glowStroke(coinBox, 2, C.gold, C.pink)
Kit.coin(coinBox, 34, UDim2.fromOffset(5, 5))
local coinText = Kit.text(coinBox, { Size = UDim2.new(1, -54, 1, -10), Position = UDim2.fromOffset(46, 5), Text = "0", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.gold })
local profBox = new("Frame", { Size = UDim2.fromOffset(300, 44), Position = UDim2.new(1, -530, 0, 12), BackgroundColor3 = C.bg, Parent = top })
Kit.corner(profBox, 22)
Kit.glowStroke(profBox, 2, C.cyan, C.pink)
local profText = Kit.text(profBox, { Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 3), Text = "", TextXAlignment = Enum.TextXAlignment.Left })
local profXpBg = new("Frame", { Size = UDim2.new(1, -20, 0, 10), Position = UDim2.fromOffset(10, 28), BackgroundColor3 = Color3.fromRGB(50, 30, 80), Parent = profBox })
Kit.corner(profXpBg, 5)
local profXp = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = profXpBg })
Kit.corner(profXp, 5)
Kit.gradient(profXp, C.cyan, C.pink, 0)

---------------------------------------------------------------- lobby: nav + panels
local nav = new("Frame", { Size = UDim2.fromOffset(150, 460), Position = UDim2.new(0, 16, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundTransparency = 1, Parent = layers.Lobby })
new("UIListLayout", { Padding = UDim.new(0, 10), Parent = nav })
local panelHolder = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = layers.Lobby })

local screens = {}
local function openScreen(name)
	clear(panelHolder)
	if state.screen == name then state.screen = nil return end
	state.screen = name
	if screens[name] then screens[name](panelHolder) end
end
local function refreshScreen()
	if state.screen and screens[state.screen] then
		clear(panelHolder)
		screens[state.screen](panelHolder)
	end
end
local function closeBtn() return function() clear(panelHolder) state.screen = nil end end

for _, n in ipairs({ { "Play", "▶ เล่น", "pink" }, { "Pets", "🐾 สัตว์เลี้ยง", "cyan" }, { "Talent", "⭐ อัปไอดี", "gold" }, { "Maps", "🗺 แมพ", "green" }, { "Market", "🏪 ตลาด", "cyan" }, { "Store", "💎 ร้านเติม", "pink" } }) do
	Kit.button(nav, n[2], n[3], UDim2.fromOffset(150, 62), nil, function() openScreen(n[1]) end)
end

-- PLAY
screens.Play = function(holder)
	local p = Kit.panel(holder, UDim2.fromOffset(820, 520), UDim2.fromScale(0.55, 0.53), "เลือกโหมด", { close = closeBtn() })
	for i, id in ipairs(Meta.ModeOrder) do
		local m = Meta.Modes[id]
		local card = new("Frame", { Size = UDim2.fromOffset(240, 190), Position = UDim2.fromOffset(25 + (i - 1) * 262, 50), BackgroundColor3 = Color3.new(1, 1, 1), Parent = p })
		Kit.corner(card, 16)
		Kit.gradient(card, m.color:Lerp(C.bg, 0.35), C.bg, 140)
		Kit.glowStroke(card, 2, m.color, Color3.new(1, 1, 1))
		Kit.sparkles(card, 3, m.color)
		Kit.text(card, { Size = UDim2.new(1, -20, 0, 36), Position = UDim2.fromOffset(10, 10), Text = m.name })
		Kit.text(card, { Size = UDim2.new(1, -20, 0, 50), Position = UDim2.fromOffset(10, 50), Text = "XP x" .. m.xp, TextColor3 = m.color })
		Kit.text(card, { Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(10, 102), Text = m.desc, TextColor3 = C.dim, Font = Kit.BODY })
		Kit.button(card, id == "Friends" and "สร้างห้อง" or (id == "Public" and "หาห้อง" or "เริ่มเลย"), "pink", UDim2.new(1, -24, 0, 42), UDim2.new(0, 12, 1, -54), function()
			req("room", { action = "play", value = id })
		end)
	end
	-- rooms list
	local list = new("ScrollingFrame", { Size = UDim2.new(0.62, 0, 0, 200), Position = UDim2.fromOffset(25, 260), BackgroundColor3 = C.bg, BackgroundTransparency = 0.3, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = p })
	Kit.corner(list, 12)
	new("UIListLayout", { Padding = UDim.new(0, 6), Parent = list })
	new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), Parent = list })
	local mine
	for _, r in ipairs(state.rooms) do
		if r.mine then mine = r end
		local row = new("Frame", { Size = UDim2.new(1, -12, 0, 44), BackgroundColor3 = Meta.Modes[r.mode].color:Lerp(C.bg, 0.6), Parent = list })
		Kit.corner(row, 10)
		Kit.text(row, { Size = UDim2.new(0.68, 0, 1, -10), Position = UDim2.fromOffset(10, 5), Text = string.format("%s ห้องของ %s (%d/%d) %s", Meta.Modes[r.mode].name, r.host, #r.members, r.max, r.countdown and ("เริ่มใน " .. r.countdown .. "s") or ""), TextXAlignment = Enum.TextXAlignment.Left })
		if not r.mine then
			Kit.button(row, "เข้าร่วม", "cyan", UDim2.fromOffset(110, 34), UDim2.new(1, -116, 0, 5), function() req("room", { action = "join", value = r.id }) end)
		end
	end
	if #state.rooms == 0 then
		Kit.text(list, { Size = UDim2.new(1, -12, 0, 30), Text = "ยังไม่มีห้อง ลองสร้างห้องเล่นกับเพื่อนดูสิ", TextColor3 = C.dim, Font = Kit.BODY })
	end
	-- right side: my room / map / rare pack
	local side = new("Frame", { Size = UDim2.new(0.3, 0, 0, 200), Position = UDim2.new(0.67, 0, 0, 260), BackgroundColor3 = C.bg, BackgroundTransparency = 0.3, Parent = p })
	Kit.corner(side, 12)
	local prof = state.profile
	local map = prof and Meta.MapById[prof.mapSelected]
	Kit.text(side, { Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 8), Text = "แมพ: " .. (map and map.name or "-"), TextColor3 = C.cyan })
	Kit.text(side, { Size = UDim2.new(1, -16, 0, 40), Position = UDim2.fromOffset(8, 36), Text = (prof and prof.pendingRareItems > 0) and ("✦ ไอเท็มแรร์ " .. prof.pendingRareItems .. " ชิ้น รอสุ่มตอนเริ่ม") or "ซื้อแพ็กไอเท็มแรร์ได้ที่ร้านเติม", TextWrapped = true, Font = Kit.BODY, TextColor3 = C.gold })
	if mine then
		Kit.text(side, { Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 80), Text = "ห้องของฉัน: " .. table.concat(mine.members, ", "), TextWrapped = true, Font = Kit.BODY })
		Kit.button(side, "เริ่ม!", "green", UDim2.new(0.5, -12, 0, 40), UDim2.new(0, 8, 1, -48), function() req("room", { action = "start" }) end)
		Kit.button(side, "ออก", "red", UDim2.new(0.5, -12, 0, 40), UDim2.new(0.5, 4, 1, -48), function() req("room", { action = "leave" }) end)
	end
end

-- PETS
local petSel = { uid = nil, fuse = {} }
screens.Pets = function(holder)
	local prof = state.profile
	if not prof then return end
	local p = Kit.panel(holder, UDim2.fromOffset(900, 560), UDim2.fromScale(0.55, 0.54), "สัตว์เลี้ยง", { close = closeBtn() })
	-- eggs
	local eggs = { { "Basic", "cyan" }, { "Shiny", "pink" }, { "Star", "gold" } }
	for i, e in ipairs(eggs) do
		local egg = Pets.Eggs[e[1]]
		local odds = {}
		for _, o in ipairs(egg.odds) do table.insert(odds, Pets.Tiers[o[1]].name .. " " .. o[2] .. "%") end
		local box = new("Frame", { Size = UDim2.fromOffset(270, 110), Position = UDim2.fromOffset(20 + (i - 1) * 290, 40), BackgroundColor3 = C.bg, BackgroundTransparency = 0.25, Parent = p })
		Kit.corner(box, 12)
		Kit.text(box, { Size = UDim2.new(1, -16, 0, 24), Position = UDim2.fromOffset(8, 4), Text = "🥚 " .. egg.name })
		Kit.text(box, { Size = UDim2.new(1, -16, 0, 40), Position = UDim2.fromOffset(8, 28), Text = "โอกาส: " .. table.concat(odds, ", "), TextWrapped = true, Font = Kit.BODY, TextColor3 = C.dim, Stroke = false })
		local label = egg.currency == "Coins" and ("เปิด " .. egg.price .. " เหรียญ") or ("เปิด R$" .. Meta.Products.StarEgg.robux)
		local b = Kit.button(box, label, e[2], UDim2.new(1, -16, 0, 34), UDim2.new(0, 8, 1, -40), function()
			if egg.currency == "Coins" then req("pet", { action = "hatch", value = e[1] }) else req("buy", "StarEgg") end
		end)
		if egg.currency == "Robux" and not prof.paidRandom then b.Visible = false end
	end
	-- pet grid
	local grid = new("ScrollingFrame", { Size = UDim2.new(0, 560, 1, -180), Position = UDim2.fromOffset(20, 165), BackgroundColor3 = C.bg, BackgroundTransparency = 0.4, ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = p })
	Kit.corner(grid, 12)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(128, 150), CellPadding = UDim2.fromOffset(8, 8), Parent = grid })
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), Parent = grid })
	for i, pet in ipairs(prof.pets) do
		if i > 60 then break end
		local spec = Pets.Tiers[pet.tier]
		local selected = petSel.uid == pet.uid or table.find(petSel.fuse, pet.uid)
		local cell = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = selected and C.panel2 or C.panel, Parent = grid })
		Kit.corner(cell, 12)
		local tierColor = Rarity.Tiers[math.clamp(math.ceil(pet.tier / 8), 1, 4)].color
		new("UIStroke", { Color = prof.petEquipped == pet.uid and C.gold or tierColor, Thickness = prof.petEquipped == pet.uid and 3 or 1.5, Parent = cell })
		local model = PetBuilder.build(spec, nil)
		Kit.viewport(cell, model, UDim2.new(1, 0, 0, 100), UDim2.new(), false)
		Kit.text(cell, { Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(4, 100), Text = spec.name })
		Kit.text(cell, { Size = UDim2.new(1, -8, 0, 18), Position = UDim2.fromOffset(4, 122), Text = "ขั้น " .. pet.tier .. " · Lv." .. pet.level, TextColor3 = tierColor, Font = Kit.BODY })
		cell.MouseButton1Click:Connect(function()
			if petSel.fuseMode then
				local idx = table.find(petSel.fuse, pet.uid)
				if idx then table.remove(petSel.fuse, idx) elseif #petSel.fuse < 3 then table.insert(petSel.fuse, pet.uid) end
			else
				petSel.uid = pet.uid
			end
			refreshScreen()
		end)
	end
	-- detail
	local det = new("Frame", { Size = UDim2.new(0, 290, 1, -180), Position = UDim2.new(1, -310, 0, 165), BackgroundColor3 = C.bg, BackgroundTransparency = 0.25, Parent = p })
	Kit.corner(det, 12)
	local sel
	for _, pet in ipairs(prof.pets) do if pet.uid == petSel.uid then sel = pet end end
	if petSel.fuseMode then
		Kit.text(det, { Size = UDim2.new(1, -16, 0, 60), Position = UDim2.fromOffset(8, 10), Text = "เลือก 3 ตัวขั้นเดียวกัน (" .. #petSel.fuse .. "/3)", TextWrapped = true })
		Kit.button(det, "รวมร่าง ✦", "gold", UDim2.new(1, -16, 0, 44), UDim2.fromOffset(8, 80), function()
			local ok = req("pet", { action = "fuse", value = petSel.fuse })
			if ok then petSel.fuse = {} petSel.fuseMode = false end
		end)
		Kit.button(det, "ยกเลิก", "dark", UDim2.new(1, -16, 0, 40), UDim2.fromOffset(8, 132), function() petSel.fuseMode = false petSel.fuse = {} refreshScreen() end)
		return
	end
	if not sel then
		Kit.text(det, { Size = UDim2.new(1, -16, 0, 60), Position = UDim2.fromOffset(8, 10), Text = "แตะสัตว์เลี้ยงเพื่อดูรายละเอียด", TextWrapped = true, TextColor3 = C.dim })
		Kit.button(det, "โหมดรวมร่าง (3→1)", "pink", UDim2.new(1, -16, 0, 44), UDim2.fromOffset(8, 80), function() petSel.fuseMode = true refreshScreen() end)
		return
	end
	local spec = Pets.Tiers[sel.tier]
	Kit.viewport(det, PetBuilder.build(spec, nil), UDim2.new(1, 0, 0, 120), UDim2.new(), true)
	Kit.text(det, { Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 118), Text = spec.name .. " (ขั้น " .. sel.tier .. "/" .. Pets.COUNT .. ")" })
	Kit.text(det, { Size = UDim2.new(1, -16, 0, 36), Position = UDim2.fromOffset(8, 144), Text = "Lv." .. sel.level .. "  พลัง " .. math.floor(Pets.power(sel.tier, sel.level)) .. "\nสกิล: " .. table.concat(spec.abilities, ", "), TextWrapped = true, Font = Kit.BODY, TextColor3 = C.dim, Stroke = false })
	local y = 186
	local function row(text, style, cb)
		Kit.button(det, text, style, UDim2.new(1, -16, 0, 34), UDim2.fromOffset(8, y), cb)
		y += 40
	end
	row(prof.petEquipped == sel.uid and "ใส่อยู่ ✓" or "ใส่ตัวนี้", "cyan", function() req("pet", { action = "equip", value = sel.uid }) end)
	row("ให้อาหาร (" .. sel.feedCost .. " เหรียญ)", "green", function() req("pet", { action = "feed", value = sel.uid }) end)
	row("โหมดรวมร่าง (3→1)", "pink", function() petSel.fuseMode = true petSel.fuse = { sel.uid } refreshScreen() end)
	local nameBox = new("TextBox", { Size = UDim2.new(0.6, -12, 0, 32), Position = UDim2.fromOffset(8, y), PlaceholderText = "ชื่อผู้เล่น", Text = "", Font = Kit.BODY, TextScaled = true, BackgroundColor3 = C.panel, TextColor3 = C.text, Parent = det })
	Kit.corner(nameBox, 8)
	Kit.button(det, "ส่งให้ 🎁", "gold", UDim2.new(0.4, -8, 0, 32), UDim2.new(0.6, 0, 0, y), function() req("pet", { action = "gift", value = { uid = sel.uid, to = nameBox.Text } }) end)
	y += 38
	local priceBox = new("TextBox", { Size = UDim2.new(0.6, -12, 0, 32), Position = UDim2.fromOffset(8, y), PlaceholderText = "ราคา (เหรียญ)", Text = "", Font = Kit.BODY, TextScaled = true, BackgroundColor3 = C.panel, TextColor3 = C.text, Parent = det })
	Kit.corner(priceBox, 8)
	Kit.button(det, "ขายตลาด", "pink", UDim2.new(0.4, -8, 0, 32), UDim2.new(0.6, 0, 0, y), function() req("pet", { action = "marketList", value = { uid = sel.uid, price = priceBox.Text } }) end)
end

-- TALENTS + PROFILES
screens.Talent = function(holder)
	local prof = state.profile
	if not prof then return end
	local cur = prof.profiles[prof.active]
	local p = Kit.panel(holder, UDim2.fromOffset(860, 540), UDim2.fromScale(0.55, 0.54), "อัปไอดี (ยิ่งเล่นยิ่งเก่ง)", { close = closeBtn() })
	-- profile tabs
	for i, pr in ipairs(prof.profiles) do
		Kit.button(p, pr.name .. " Lv." .. pr.level, i == prof.active and "pink" or "dark", UDim2.fromOffset(170, 38), UDim2.fromOffset(20 + (i - 1) * 178, 40), function() req("switchProfile", i) end)
	end
	if #prof.profiles < prof.maxProfiles then
		Kit.button(p, "+ โปรไฟล์ใหม่", "cyan", UDim2.fromOffset(150, 38), UDim2.fromOffset(20 + #prof.profiles * 178, 40), function() req("newProfile", "") end)
	end
	Kit.text(p, { Size = UDim2.new(1, -40, 0, 26), Position = UDim2.fromOffset(20, 86), Text = string.format("แต้มเหลือ %d  ·  ดีที่สุด wave %d  ·  สร้างหลายโปรไฟล์ได้ถ้าอยากลองบิลด์ใหม่", cur.free, cur.bestWave), TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Left })
	for i, t in ipairs(Meta.Talents) do
		local col, rowi = (i - 1) % 3, math.floor((i - 1) / 3)
		local box = new("Frame", { Size = UDim2.fromOffset(265, 82), Position = UDim2.fromOffset(20 + col * 275, 122 + rowi * 92), BackgroundColor3 = C.bg, BackgroundTransparency = 0.25, Parent = p })
		Kit.corner(box, 12)
		local n = cur.talents[t.id] or 0
		local st = t.stat and Stats.ById[t.stat]
		Kit.text(box, { Size = UDim2.new(1, -70, 0, 26), Position = UDim2.fromOffset(10, 6), Text = t.name, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = st and st.color or C.gold })
		Kit.text(box, { Size = UDim2.new(1, -70, 0, 20), Position = UDim2.fromOffset(10, 34), Text = st and string.format("%s +%d ต่อแต้ม", st.name, t.per) or t.desc, TextXAlignment = Enum.TextXAlignment.Left, Font = Kit.BODY, TextColor3 = C.dim, Stroke = false })
		local barBg = new("Frame", { Size = UDim2.new(1, -80, 0, 8), Position = UDim2.fromOffset(10, 62), BackgroundColor3 = Color3.fromRGB(50, 30, 80), Parent = box })
		Kit.corner(barBg, 4)
		local bar = new("Frame", { Size = UDim2.fromScale(n / t.max, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = barBg })
		Kit.corner(bar, 4)
		Kit.gradient(bar, C.cyan, C.pink, 0)
		Kit.button(box, "+", "gold", UDim2.fromOffset(52, 52), UDim2.new(1, -60, 0, 15), function() req("talent", t.id) end)
	end
	Kit.button(p, "รีเซ็ตแต้ม (500 เหรียญ)", "red", UDim2.fromOffset(240, 36), UDim2.new(1, -260, 1, -50), function() req("resetTalents") end)
end

-- MAPS
screens.Maps = function(holder)
	local prof = state.profile
	if not prof then return end
	local p = Kit.panel(holder, UDim2.fromOffset(900, 540), UDim2.fromScale(0.55, 0.54), "กระดานแมพ", { close = closeBtn() })
	local grid = new("ScrollingFrame", { Size = UDim2.new(1, -40, 1, -70), Position = UDim2.fromOffset(20, 50), BackgroundTransparency = 1, ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = p })
	new("UIGridLayout", { CellSize = UDim2.fromOffset(160, 210), CellPadding = UDim2.fromOffset(10, 10), Parent = grid })
	for _, m in ipairs(Meta.Maps) do
		local owned = prof.maps[m.id]
		local card = new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), Parent = grid })
		Kit.corner(card, 14)
		Kit.gradient(card, m.sky, m.floor, 90)
		if prof.mapSelected == m.id then Kit.glowStroke(card, 3, C.gold, Color3.new(1, 1, 1)) else new("UIStroke", { Color = m.accent, Thickness = 2, Parent = card }) end
		-- little preview: floor tile + accent ring + sparkles
		local prev = new("Frame", { Size = UDim2.new(1, -20, 0, 70), Position = UDim2.fromOffset(10, 10), BackgroundColor3 = m.floor, Parent = card })
		Kit.corner(prev, 10)
		local ring = new("Frame", { Size = UDim2.fromOffset(50, 50), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Parent = prev })
		Kit.corner(ring, 99)
		new("UIStroke", { Color = m.accent, Thickness = 4, Parent = ring })
		Kit.sparkles(prev, 3, m.accent)
		Kit.text(card, { Size = UDim2.new(1, -16, 0, 24), Position = UDim2.fromOffset(8, 84), Text = m.name })
		Kit.text(card, { Size = UDim2.new(1, -16, 0, 20), Position = UDim2.fromOffset(8, 108), Text = m.th, Font = Kit.BODY, TextColor3 = C.text })
		if owned then
			Kit.button(card, prof.mapSelected == m.id and "เลือกอยู่ ✓" or "เลือก", "cyan", UDim2.new(1, -16, 0, 36), UDim2.new(0, 8, 1, -46), function() req("selectMap", m.id) end)
		else
			Kit.button(card, m.price .. " เหรียญ", "gold", UDim2.new(1, -16, 0, 32), UDim2.new(0, 8, 1, -78), function() req("buyMap", m.id) end)
			Kit.button(card, "R$" .. Meta.Products[m.product].robux, "pink", UDim2.new(1, -16, 0, 32), UDim2.new(0, 8, 1, -42), function() req("buy", m.product) end)
		end
	end
end

-- MARKET
screens.Market = function(holder)
	local p = Kit.panel(holder, UDim2.fromOffset(900, 540), UDim2.fromScale(0.55, 0.54), "ตลาดสัตว์เลี้ยง", { close = closeBtn() })
	local grid = new("ScrollingFrame", { Size = UDim2.new(1, -40, 1, -130), Position = UDim2.fromOffset(20, 50), BackgroundTransparency = 1, ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = p })
	new("UIGridLayout", { CellSize = UDim2.fromOffset(160, 200), CellPadding = UDim2.fromOffset(10, 10), Parent = grid })
	local status = Kit.text(p, { Size = UDim2.new(1, -40, 0, 24), Position = UDim2.new(0, 20, 1, -70), Text = "กำลังโหลด...", TextColor3 = C.dim, Font = Kit.BODY })
	task.spawn(function()
		local ok, data = req("pet", { action = "marketBrowse" })
		if not grid.Parent then return end
		if data and data.offline then status.Text = "ตลาดจะเปิดเมื่อเผยแพร่เกม (ต้องใช้ API Services)" return end
		local list = data and data.listings or {}
		status.Text = #list .. " รายการ · ลงขายได้จากหน้าสัตว์เลี้ยง · ค่าธรรมเนียม 5%"
		for _, l in ipairs(list) do
			local spec = Pets.Tiers[l.tier]
			local card = new("Frame", { BackgroundColor3 = C.panel, Parent = grid })
			Kit.corner(card, 12)
			new("UIStroke", { Color = Rarity.Tiers[math.clamp(math.ceil(l.tier / 8), 1, 4)].color, Thickness = 2, Parent = card })
			Kit.viewport(card, PetBuilder.build(spec, nil), UDim2.new(1, 0, 0, 90), UDim2.new(), false)
			Kit.text(card, { Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(4, 90), Text = spec.name .. " Lv." .. l.level })
			Kit.text(card, { Size = UDim2.new(1, -8, 0, 18), Position = UDim2.fromOffset(4, 112), Text = "โดย " .. l.seller, Font = Kit.BODY, TextColor3 = C.dim, Stroke = false })
			if l.mine then
				Kit.button(card, "ยกเลิก", "red", UDim2.new(1, -16, 0, 34), UDim2.new(0, 8, 1, -42), function() req("pet", { action = "marketCancel", value = l.id }) refreshScreen() end)
			else
				Kit.button(card, l.price .. " เหรียญ", "gold", UDim2.new(1, -16, 0, 34), UDim2.new(0, 8, 1, -42), function() req("pet", { action = "marketBuy", value = l.id }) refreshScreen() end)
			end
		end
	end)
	Kit.button(p, "รีเฟรช", "cyan", UDim2.fromOffset(140, 36), UDim2.new(1, -160, 1, -48), refreshScreen)
end

-- STORE (Robux)
screens.Store = function(holder)
	local prof = state.profile
	local p = Kit.panel(holder, UDim2.fromOffset(900, 540), UDim2.fromScale(0.55, 0.54), "ร้านเติม ✦", { close = closeBtn() })
	local items = {
		{ "RarePack5", "🎁", "สุ่มไอเท็มขั้นมหากาพย์ขึ้นไป 5 ชิ้น ตอนเริ่มรอบถัดไป" },
		{ "RarePack10", "🎁", "สุ่มไอเท็มแรร์ 10 ชิ้น ตอนเริ่มรอบ" },
		{ "RarePack20", "🎁", "สุ่มไอเท็มแรร์ 20 ชิ้น เริ่มมาก็เทพเลย" },
		{ "CoinsS", "💰", "เหรียญ 2,500" },
		{ "CoinsM", "💰", "เหรียญ 7,000" },
		{ "CoinsL", "💰", "เหรียญ 20,000" },
		{ "StarEgg", "🥚", "ไข่ดาว: สัตว์เลี้ยงขั้น 8-15 (ดูโอกาสที่หน้าสัตว์เลี้ยง)" },
		{ "VIP", "👑", "+25% เหรียญ, AFK ได้ตั้งแต่ wave 20" },
		{ "ProfileSlots", "📁", "สร้างโปรไฟล์ได้ 5 ช่อง" },
	}
	local grid = new("ScrollingFrame", { Size = UDim2.new(1, -40, 1, -70), Position = UDim2.fromOffset(20, 50), BackgroundTransparency = 1, ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = p })
	new("UIGridLayout", { CellSize = UDim2.fromOffset(270, 140), CellPadding = UDim2.fromOffset(12, 12), Parent = grid })
	for i, it in ipairs(items) do
		local prod = Meta.Products[it[1]]
		if not (it[1] == "StarEgg" and prof and not prof.paidRandom) then
			local tierLook = Rarity.Tiers[(i % 4) + 1]
			local card = new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), Parent = grid })
			Kit.corner(card, 14)
			Kit.gradient(card, tierLook.glow:Lerp(C.bg, 0.4), C.bg, 135)
			Kit.glowStroke(card, 2, tierLook.color, C.pink)
			Kit.sparkles(card, 2, tierLook.color)
			Kit.text(card, { Size = UDim2.fromOffset(60, 60), Position = UDim2.fromOffset(10, 10), Text = it[2], Stroke = false })
			Kit.text(card, { Size = UDim2.new(1, -86, 0, 26), Position = UDim2.fromOffset(78, 10), Text = prod.name, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true })
			Kit.text(card, { Size = UDim2.new(1, -86, 0, 40), Position = UDim2.fromOffset(78, 38), Text = it[3], TextWrapped = true, Font = Kit.BODY, TextColor3 = C.dim, TextXAlignment = Enum.TextXAlignment.Left, Stroke = false })
			Kit.button(card, "R$ " .. prod.robux, "gold", UDim2.new(1, -20, 0, 38), UDim2.new(0, 10, 1, -46), function() req("buy", it[1]) end)
		end
	end
end

---------------------------------------------------------------- run HUD
local hud = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = layers.Run })
local banner = new("Frame", { Size = UDim2.fromOffset(360, 70), Position = UDim2.new(0.5, 0, 0, 14), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = C.bg, BackgroundTransparency = 0.1, Parent = hud })
Kit.corner(banner, 20)
Kit.glowStroke(banner, 3)
Kit.sparkles(banner, 4)
local waveText = Kit.text(banner, { Size = UDim2.new(1, -20, 0, 38), Position = UDim2.fromOffset(10, 4), Text = "WAVE 1" })
local timeText = Kit.text(banner, { Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(10, 42), Text = "", TextColor3 = C.gold })
local bossBar = new("Frame", { Size = UDim2.fromOffset(520, 30), Position = UDim2.new(0.5, 0, 0, 92), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Color3.fromRGB(40, 10, 40), Visible = false, Parent = hud })
Kit.corner(bossBar, 10)
Kit.glowStroke(bossBar, 2, C.pink, C.red)
local bossFill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = bossBar })
Kit.corner(bossFill, 10)
Kit.gradient(bossFill, C.pink, C.red, 0)
local bossName = Kit.text(bossBar, { Size = UDim2.new(1, -10, 1, -6), Position = UDim2.fromOffset(5, 3), Text = "", ZIndex = 2 })

local statusBox = new("Frame", { Size = UDim2.fromOffset(300, 132), Position = UDim2.fromOffset(16, 70), BackgroundColor3 = C.bg, BackgroundTransparency = 0.15, Parent = hud })
Kit.corner(statusBox, 16)
Kit.glowStroke(statusBox, 2, C.pink, C.cyan)
local hpBg = new("Frame", { Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 10), BackgroundColor3 = Color3.fromRGB(70, 20, 40), Parent = statusBox })
Kit.corner(hpBg, 8)
local hpFill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = hpBg })
Kit.corner(hpFill, 8)
Kit.gradient(hpFill, Color3.fromRGB(255, 90, 140), Color3.fromRGB(255, 40, 80), 0)
local hpText = Kit.text(hpBg, { Size = UDim2.new(1, 0, 1, -4), Position = UDim2.fromOffset(0, 2), Text = "", ZIndex = 2 })
local xpBg = new("Frame", { Size = UDim2.new(1, -20, 0, 12), Position = UDim2.fromOffset(10, 42), BackgroundColor3 = Color3.fromRGB(20, 30, 70), Parent = statusBox })
Kit.corner(xpBg, 6)
local xpFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = xpBg })
Kit.corner(xpFill, 6)
Kit.gradient(xpFill, C.cyan, Color3.fromRGB(120, 120, 255), 0)
local lvText = Kit.text(statusBox, { Size = UDim2.new(0.5, -10, 0, 26), Position = UDim2.fromOffset(10, 60), Text = "Lv 1", TextXAlignment = Enum.TextXAlignment.Left })
Kit.coin(statusBox, 24, UDim2.new(0.5, 10, 0, 61), "seed")
local seedText = Kit.text(statusBox, { Size = UDim2.new(0.5, -48, 0, 26), Position = UDim2.new(0.5, 40, 0, 60), Text = "0", TextColor3 = Color3.fromRGB(160, 255, 120), TextXAlignment = Enum.TextXAlignment.Left })
local killText = Kit.text(statusBox, { Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 96), Text = "", TextColor3 = C.dim, Font = Kit.BODY, TextXAlignment = Enum.TextXAlignment.Left })

-- trait badges (right side)
local traitBox = new("Frame", { Size = UDim2.fromOffset(190, 300), Position = UDim2.new(1, -206, 0, 140), BackgroundTransparency = 1, Parent = hud })
new("UIListLayout", { Padding = UDim.new(0, 6), Parent = traitBox })
-- weapons row (bottom)
local weaponRow = new("Frame", { Size = UDim2.fromOffset(6 * 74, 70), Position = UDim2.new(0.5, 0, 1, -86), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, Parent = hud })
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = weaponRow })
local afkBtn = Kit.button(hud, "🤖 AFK: ปิด", "dark", UDim2.fromOffset(170, 46), UDim2.new(1, -186, 1, -150), function()
	if state.me then req("afk", not state.me.afk) end
end)
local leaveBtn = Kit.button(hud, "ออกจากรอบ", "red", UDim2.fromOffset(140, 36), UDim2.new(1, -156, 1, -50), function() req("leaveRun") end)

local function renderTraits(traits)
	clear(traitBox)
	new("UIListLayout", { Padding = UDim.new(0, 6), Parent = traitBox })
	local list = {}
	for id, t in pairs(traits or {}) do table.insert(list, { id = id, t = t }) end
	table.sort(list, function(a, b) return a.t.count > b.t.count end)
	for _, e in ipairs(list) do
		local def = Weapons.Traits[e.id]
		local active = e.t.level > 0
		local row = new("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = active and def.color:Lerp(C.bg, 0.45) or C.bg, BackgroundTransparency = active and 0 or 0.35, Parent = traitBox })
		Kit.corner(row, 10)
		if active then Kit.glowStroke(row, 2, def.color, Color3.new(1, 1, 1)) end
		local hex = new("Frame", { Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(4, 4), Rotation = 45, BackgroundColor3 = active and def.color or Color3.fromRGB(70, 60, 90), Parent = row })
		Kit.corner(hex, 6)
		Kit.text(row, { Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(6, 6), Text = def.icon, Stroke = false, ZIndex = 2 })
		local steps = {}
		for _, s in ipairs(def.steps) do table.insert(steps, (e.t.count >= s[1] and "●" or "○") .. s[1]) end
		Kit.text(row, { Size = UDim2.new(1, -48, 0, 20), Position = UDim2.fromOffset(44, 2), Text = def.name .. " " .. e.t.count, TextXAlignment = Enum.TextXAlignment.Left })
		Kit.text(row, { Size = UDim2.new(1, -48, 0, 14), Position = UDim2.fromOffset(44, 22), Text = table.concat(steps, " "), TextXAlignment = Enum.TextXAlignment.Left, Font = Kit.BODY, TextColor3 = C.dim, Stroke = false })
	end
end

local function weaponTile(parent, w, size, onClick, highlight)
	local def = Weapons.Types[w.type]
	local tier = Rarity.Tiers[w.tier]
	local b = new("TextButton", { Size = size, Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(1, 1, 1), Parent = parent })
	Kit.corner(b, 12)
	Kit.gradient(b, tier.glow:Lerp(C.bg, 0.3), C.bg, 140)
	if highlight then Kit.glowStroke(b, 3, C.gold, Color3.new(1, 1, 1)) else new("UIStroke", { Color = tier.color, Thickness = 2, Parent = b }) end
	Kit.text(b, { Size = UDim2.fromScale(0.62, 0.62), Position = UDim2.fromScale(0.19, 0.06), Text = def.icon, Stroke = false })
	Kit.text(b, { Size = UDim2.new(1, -4, 0.28, 0), Position = UDim2.fromScale(0, 0.7), Text = "T" .. w.tier, TextColor3 = tier.color })
	if onClick then b.MouseButton1Click:Connect(onClick) end
	return b
end

local function renderMe()
	local me = state.me
	if not me then return end
	lvText.Text = "Lv " .. me.level
	seedText.Text = tostring(me.seeds)
	xpFill.Size = UDim2.fromScale(math.clamp(me.xp / me.xpNeed, 0, 1), 1)
	killText.Text = "กำจัด " .. me.kills .. " ตัว · สติ " .. math.floor(me.stats.Sanity or 0)
	renderTraits(me.traits)
	clear(weaponRow)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = weaponRow })
	for _, w in ipairs(me.weapons) do weaponTile(weaponRow, w, UDim2.fromOffset(66, 66)) end
	afkBtn.Label.Text = me.afk and "🤖 AFK: เปิด" or "🤖 AFK: ปิด"
end

---------------------------------------------------------------- shop + level-up modal
local modal = layers.Modal
local fuseSel = {}

local function renderLevelUp()
	local me = state.me
	clear(modal)
	local p = Kit.panel(modal, UDim2.fromOffset(860, 380), UDim2.fromScale(0.5, 0.5), "LEVEL UP! เลือก 1 อย่าง (" .. me.pendingLevelUps .. ")", { sparkles = 10 })
	for i, c in ipairs(me.levelChoices or {}) do
		local st = Stats.ById[c.stat]
		local tier = Rarity.Tiers[c.tier]
		local card = new("TextButton", { Size = UDim2.fromOffset(190, 280), Position = UDim2.fromOffset(25 + (i - 1) * 205, 60), Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(1, 1, 1), Parent = p })
		Kit.corner(card, 16)
		Kit.gradient(card, tier.glow:Lerp(C.bg, 0.3), C.bg, 160)
		Kit.glowStroke(card, 3, tier.color, Color3.new(1, 1, 1))
		Kit.sparkles(card, c.tier + 1, tier.color)
		for s = 1, tier.stars do Kit.star(card, UDim2.new(0.5, (s - (tier.stars + 1) / 2) * 22, 0, 24), 18, tier.color) end
		local orb = new("Frame", { Size = UDim2.fromOffset(90, 90), Position = UDim2.new(0.5, 0, 0, 50), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = st.color, Parent = card })
		Kit.corner(orb, 99)
		Kit.gradient(orb, st.color, st.color:Lerp(C.bg, 0.6), 45)
		new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3, Parent = orb })
		Kit.text(orb, { Size = UDim2.fromScale(0.8, 0.5), Position = UDim2.fromScale(0.1, 0.25), Text = st.short })
		Kit.text(card, { Size = UDim2.new(1, -16, 0, 34), Position = UDim2.fromOffset(8, 152), Text = string.format(st.fmt, c.amount), TextColor3 = st.color })
		Kit.text(card, { Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 188), Text = st.name, Font = Kit.BODY })
		Kit.text(card, { Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 240), Text = tier.name, TextColor3 = tier.color })
		card.MouseButton1Click:Connect(function() req("levelUp", i) end)
	end
end

local function renderShop()
	local me, shop = state.me, state.shop
	if not (me and shop) then return end
	if me.pendingLevelUps > 0 and me.levelChoices then return renderLevelUp() end
	clear(modal)
	local p = Kit.panel(modal, UDim2.fromOffset(1060, 600), UDim2.fromScale(0.5, 0.54), "🛒 MEME MARKET · พักระหว่าง wave", { sparkles = 10 })
	for i, o in ipairs(shop.offer) do
		local opts = { tier = o.tier, price = o.price, sold = o.sold, locked = shop.locked[i], size = UDim2.fromOffset(180, 270), pos = UDim2.fromOffset(20 + (i - 1) * 192, 46),
			onBuy = function() req("shop", { action = "buy", value = i }) end, onLock = function() req("shop", { action = "lock", value = i }) end }
		if o.kind == "weapon" then
			local def = Weapons.Types[o.id]
			opts.icon, opts.name, opts.kindLabel, opts.pattern = def.icon, def.name, "อาวุธ", "rings"
			local traits = {}
			for _, t in ipairs(def.traits) do table.insert(traits, Weapons.Traits[t].icon .. Weapons.Traits[t].name) end
			opts.desc = string.format("%s\nดาเมจ %d · ระยะ %d\n%s", def.desc, def.dmg[o.tier], def.range, table.concat(traits, " "))
		else
			local it = Items.ById[o.id]
			opts.icon, opts.badge, opts.name, opts.kindLabel, opts.pattern, opts.desc = it.icon, it.badge, it.name, "ไอเท็ม", it.pattern, it.desc
		end
		Kit.itemCard(p, opts)
	end
	-- right column: stats
	local statBox = new("ScrollingFrame", { Size = UDim2.fromOffset(250, 380), Position = UDim2.new(1, -270, 0, 46), BackgroundColor3 = C.bg, BackgroundTransparency = 0.3, ScrollBarThickness = 4, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = p })
	Kit.corner(statBox, 12)
	new("UIListLayout", { Padding = UDim.new(0, 2), Parent = statBox })
	new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingTop = UDim.new(0, 6), Parent = statBox })
	for _, s in ipairs(Stats.List) do
		local v = me.stats[s.id] or 0
		local row = new("Frame", { Size = UDim2.new(1, -12, 0, 24), BackgroundTransparency = 1, Parent = statBox })
		Kit.text(row, { Size = UDim2.new(0.7, 0, 1, 0), Text = s.name, TextXAlignment = Enum.TextXAlignment.Left, Font = Kit.BODY, TextColor3 = s.color, Stroke = false })
		Kit.text(row, { Size = UDim2.new(0.3, 0, 1, 0), Position = UDim2.fromScale(0.7, 0), Text = tostring(math.floor(v)), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = v < 0 and C.red or C.text })
	end
	-- weapons: click two of the same to fuse, or one to sell
	Kit.text(p, { Size = UDim2.fromOffset(500, 24), Position = UDim2.fromOffset(20, 330), Text = "อาวุธ (แตะ 2 ชิ้นเหมือนกันเพื่อรวมร่าง)", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.cyan })
	for i, w in ipairs(me.weapons) do
		local sel = table.find(fuseSel, i) ~= nil
		weaponTile(p, w, UDim2.fromOffset(72, 72), function()
			local idx = table.find(fuseSel, i)
			if idx then table.remove(fuseSel, idx) else table.insert(fuseSel, i) end
			if #fuseSel == 2 then
				req("shop", { action = "fuse", value = { fuseSel[1], fuseSel[2] } })
				fuseSel = {}
			end
			renderShop()
		end, sel).Position = UDim2.fromOffset(20 + (i - 1) * 80, 358)
	end
	if #fuseSel == 1 then
		Kit.button(p, "ขายชิ้นที่เลือก", "red", UDim2.fromOffset(160, 36), UDim2.fromOffset(510, 376), function()
			req("shop", { action = "sell", value = fuseSel[1] })
			fuseSel = {}
		end)
	end
	-- owned items strip
	local owned = new("ScrollingFrame", { Size = UDim2.new(0, 760, 0, 70), Position = UDim2.fromOffset(20, 440), BackgroundColor3 = C.bg, BackgroundTransparency = 0.4, ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(), Parent = p })
	Kit.corner(owned, 10)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), Parent = owned })
	for _, e in ipairs(me.items) do
		local it = Items.ById[e.id]
		local t = Rarity.Tiers[it.tier]
		local b = new("Frame", { Size = UDim2.fromOffset(60, 60), BackgroundColor3 = t.glow:Lerp(C.bg, 0.5), Parent = owned })
		Kit.corner(b, 10)
		new("UIStroke", { Color = t.color, Thickness = 1.5, Parent = b })
		Kit.text(b, { Size = UDim2.fromScale(0.7, 0.7), Position = UDim2.fromScale(0.15, 0.05), Text = it.icon, Stroke = false })
		if e.n > 1 then Kit.text(b, { Size = UDim2.fromOffset(26, 18), Position = UDim2.new(1, -28, 1, -20), Text = "x" .. e.n }) end
	end
	Kit.text(p, { Size = UDim2.fromOffset(300, 24), Position = UDim2.new(1, -270, 0, 436), Text = "ไอเท็มทั้งหมดในเกม: " .. Items.Count .. " ชิ้น", TextColor3 = C.dim, Font = Kit.BODY })
	Kit.button(p, "🎲 สุ่มใหม่ (" .. shop.rerollCost .. ")", "cyan", UDim2.fromOffset(220, 50), UDim2.new(0, 20, 1, -66), function() req("shop", { action = "reroll" }) end)
	Kit.text(p, { Size = UDim2.fromOffset(260, 40), Position = UDim2.new(0, 260, 1, -62), Text = "เมล็ด " .. me.seeds, TextColor3 = Color3.fromRGB(160, 255, 120) })
	Kit.button(p, "พร้อม! ไปต่อ ▶", "green", UDim2.fromOffset(260, 50), UDim2.new(1, -280, 1, -66), function()
		req("shop", { action = "ready" })
		clear(modal)
		Kit.text(modal, { Size = UDim2.fromOffset(500, 40), Position = UDim2.new(0.5, -250, 0.5, 0), Text = "รอเพื่อนกดพร้อม..." })
	end)
end

local function renderDown()
	clear(modal)
	local p = Kit.panel(modal, UDim2.fromOffset(520, 260), UDim2.fromScale(0.5, 0.5), "ทีมหมดแรง!", { sparkles = 6 })
	Kit.text(p, { Size = UDim2.new(1, -40, 0, 40), Position = UDim2.fromOffset(20, 50), Text = "ฟื้นทั้งทีมแล้วลุยต่อ wave นี้ไหม? (" .. (state.run and state.run.timeLeft or 0) .. "s)" , TextWrapped = true })
	Kit.button(p, "ฟื้นทั้งทีม R$" .. Meta.Products.Revive.robux, "gold", UDim2.fromOffset(300, 56), UDim2.new(0.5, -150, 0, 120), function() req("buy", "Revive") end)
end

local function renderResults(r)
	clear(modal)
	local p = Kit.panel(modal, UDim2.fromOffset(560, 420), UDim2.fromScale(0.5, 0.5), "สรุปผล", { sparkles = 12 })
	local lines = {
		{ "รอดถึง Wave", tostring(r.wave), C.gold },
		{ "กำจัดหนู", tostring(r.kills), C.text },
		{ "ดาเมจรวม", tostring(r.damage), C.text },
		{ "XP ไอดี (" .. Meta.Modes[r.mode].name .. ")", "+" .. r.xp, C.cyan },
		{ "เหรียญ", "+" .. r.coins, C.gold },
	}
	for i, l in ipairs(lines) do
		Kit.text(p, { Size = UDim2.new(0.6, -20, 0, 34), Position = UDim2.fromOffset(30, 40 + i * 42), Text = l[1], TextXAlignment = Enum.TextXAlignment.Left, Font = Kit.BODY })
		Kit.text(p, { Size = UDim2.new(0.4, -30, 0, 34), Position = UDim2.new(0.6, 0, 0, 40 + i * 42), Text = l[2], TextColor3 = l[3], TextXAlignment = Enum.TextXAlignment.Right })
	end
	if r.levelUps > 0 then
		Kit.text(p, { Size = UDim2.new(1, -40, 0, 30), Position = UDim2.new(0, 20, 1, -110), Text = "✦ เลเวลไอดีขึ้น " .. r.levelUps .. " ระดับ! ไปอัป talent ได้เลย", TextColor3 = C.pink })
	end
	Kit.button(p, "กลับล็อบบี้", "pink", UDim2.fromOffset(220, 48), UDim2.new(0.5, -110, 1, -64), function() clear(modal) end)
end

---------------------------------------------------------------- map lighting
local cc = Lighting:FindFirstChild("SparkTint") or new("ColorCorrectionEffect", { Name = "SparkTint", Parent = Lighting })
local function applyMapLighting(mapId)
	local m = mapId and Meta.MapById[mapId]
	if m then
		cc.TintColor = Color3.new(1, 1, 1):Lerp(m.accent, 0.12)
		cc.Saturation = 0.15
		Lighting.Ambient = m.sky:Lerp(Color3.new(1, 1, 1), 0.3)
		Lighting.OutdoorAmbient = m.sky:Lerp(Color3.new(1, 1, 1), 0.4)
	else
		cc.TintColor = Color3.fromRGB(255, 235, 255)
		cc.Saturation = 0.2
		Lighting.Ambient = Color3.fromRGB(110, 80, 150)
		Lighting.OutdoorAmbient = Color3.fromRGB(140, 110, 180)
	end
end

---------------------------------------------------------------- push handling
local lastRunState
Push.OnClientEvent:Connect(function(topic, data)
	if topic == "Profile" then
		state.profile = data
		coinText.Text = tostring(data.coins)
		local cur = data.profiles[data.active]
		profText.Text = string.format("%s · Lv.%d%s", cur.name, cur.level, data.vip and " 👑" or "")
		profXp.Size = UDim2.fromScale(math.clamp(cur.xp / cur.xpNeed, 0, 1), 1)
		if not state.run then refreshScreen() end
	elseif topic == "Rooms" then
		state.rooms = data
		if state.screen == "Play" then refreshScreen() end
	elseif topic == "Run" then
		if data.state == "Lobby" then
			state.run, state.me, state.shop = nil, nil, nil
			hud.Visible = false
			nav.Visible, panelHolder.Visible = true, true
			applyMapLighting(nil)
			lastRunState = nil
			return
		end
		state.run = data
		hud.Visible = true
		nav.Visible, panelHolder.Visible = false, false
		clear(panelHolder)
		state.screen = nil
		if data.map then applyMapLighting(data.map) end
		local labels = { Starting = "เตรียมตัว!", Wave = "WAVE " .. data.wave, Shop = "พักซื้อของ", Down = "หมดแรง!", Over = "จบรอบ" }
		waveText.Text = labels[data.state] or data.state
		timeText.Text = data.state == "Wave" and (data.timeLeft .. " วิ") or (data.timeLeft and data.timeLeft .. " วิ" or "")
		afkBtn.Visible = (data.wave or 0) >= (data.afkWave or Meta.AFK_WAVE)
		if data.boss ~= nil then
			if data.boss then
				bossBar.Visible = true
				bossName.Text = "👑 " .. data.boss.name
				bossFill.Size = UDim2.fromScale(data.boss.hp, 1)
			else
				bossBar.Visible = false
			end
		end
		if data.state ~= lastRunState then
			if data.state == "Wave" or data.state == "Starting" then clear(modal) bossBar.Visible = data.boss and true or false end
			if data.state == "Down" then renderDown() end
			lastRunState = data.state
		elseif data.state == "Down" then
			renderDown()
		end
	elseif topic == "RunPlayer" then
		state.me = data
		renderMe()
		if state.run and state.run.state == "Shop" and data.pendingLevelUps > 0 and data.levelChoices then
			renderLevelUp()
		elseif state.run and state.run.state == "Shop" and modal:FindFirstChildWhichIsA("Frame") then
			renderShop()
		end
	elseif topic == "Shop" then
		state.shop = data
		renderShop()
	elseif topic == "Results" then
		renderResults(data)
	elseif topic == "RarePack" then
		local names = {}
		for i, id in ipairs(data.items) do
			if i <= 6 then table.insert(names, Items.ById[id].icon) end
		end
		toast("✦ แพ็กแรร์: ได้ไอเท็ม " .. #data.items .. " ชิ้น " .. table.concat(names, ""), C.gold)
	elseif topic == "Toast" then
		toast(data.text, data.color)
	end
end)

-- HP bar from the character
game:GetService("RunService").RenderStepped:Connect(function()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hud.Visible then
		hpFill.Size = UDim2.fromScale(math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1), 1)
		hpText.Text = math.floor(hum.Health) .. " / " .. math.floor(hum.MaxHealth)
	end
end)

---------------------------------------------------------------- AFK auto-move (client owns its character's movement)
local controls
task.spawn(function()
	local pm = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 20)
	if pm then pcall(function() controls = require(pm):GetControls() end) end
end)
local afkOn = false
game:GetService("RunService").Heartbeat:Connect(function()
	local want = state.me and state.me.afk and state.run and state.run.state == "Wave"
	if want ~= afkOn then
		afkOn = want and true or false
		if controls then
			if afkOn then controls:Disable() else controls:Enable() end
		end
	end
	if not afkOn then return end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local runFolder = state.run and workspace:FindFirstChild("Run_" .. state.run.id)
	if not (hum and hrp and runFolder) then return end
	local pos = hrp.Position
	local push = Vector3.zero
	local enemies = runFolder:FindFirstChild("Enemies")
	for _, m in ipairs(enemies and enemies:GetChildren() or {}) do
		local r = m.PrimaryPart
		if r then
			local rel = Vector3.new(pos.X - r.Position.X, 0, pos.Z - r.Position.Z)
			local d = rel.Magnitude
			if d < 22 and d > 0.01 then push += rel.Unit * (22 - d) / 22 * (r.Size.X > 8 and 3 or 1) end
		end
	end
	local best, bd = nil, 30
	for _, o in ipairs(runFolder:GetChildren()) do
		if o.Name == "Orb" then
			local d = (o.Position - pos).Magnitude
			if d < bd then best, bd = o, d end
		end
	end
	if best and push.Magnitude < 1.2 then push += Vector3.new(best.Position.X - pos.X, 0, best.Position.Z - pos.Z).Unit * 0.8 end
	local origin = state.run.origin
	local toC = Vector3.new(origin.X - pos.X, 0, origin.Z - pos.Z)
	if toC.Magnitude > 38 then push += toC.Unit * (toC.Magnitude / 70) end
	if push.Magnitude < 0.05 then push = Vector3.new(math.cos(os.clock() * 0.7), 0, math.sin(os.clock() * 0.7)) end
	hum:Move(push.Unit, false)
end)

task.spawn(function()
	local ok, _, snap = Request:InvokeServer("getProfile")
	if ok and snap then
		state.profile = snap
		coinText.Text = tostring(snap.coins)
	end
	applyMapLighting(nil)
	openScreen("Play")
end)
