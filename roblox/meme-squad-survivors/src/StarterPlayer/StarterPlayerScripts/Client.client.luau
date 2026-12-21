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
local Num = require(Shared.Num)
local UI = script.Parent:WaitForChild("UI")
local Kit = require(UI:WaitForChild("Kit"))
local FX = require(UI:WaitForChild("FX"))
local Sounds = require(UI:WaitForChild("Sounds"))
local Hits = require(UI:WaitForChild("Hits"))
Hits.reduced = function() return FX.reduced end
local C, new = Kit.C, Kit.new

-- Avatar pictures: ask Roblox for the thumbnail (rbxthumb:// sometimes stays blank, e.g. in Studio);
-- for my own card, also show a live 3D bust of my character in a ViewportFrame on top.
local function setAvatar(img, uid, bust)
	uid = tonumber(uid) or 0
	img.Image = ""
	task.spawn(function()
		local ok, url = pcall(Players.GetUserThumbnailAsync, Players, uid,
			bust and Enum.ThumbnailType.AvatarBust or Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size420x420)
		if ok and url and img.Parent then img.Image = url end
		-- my own card: draw my live character on top (thumbnails can come back blank)
		local char = uid == player.UserId and player.Character
		local head = char and char:FindFirstChild("Head")
		if not (bust and head and img.Parent) then return end
		char.Archivable = true
		local copy = char:Clone()
		if not copy then return end
		for _, d in ipairs(copy:GetDescendants()) do
			if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Sound") then d:Destroy() end
			if d:IsA("BasePart") then d.Anchored = true end
		end
		local vp = new("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(200, 200, 210), LightColor = Color3.new(1, 1, 1), ZIndex = img.ZIndex, Parent = img })
		Kit.corner(vp, 999)
		local wm = new("WorldModel", { Parent = vp })
		copy.Parent = wm
		local h = copy:FindFirstChild("Head") or head
		local cam = new("Camera", { FieldOfView = 30, Parent = vp })
		vp.CurrentCamera = cam
		local look = h.CFrame
		local dist = bust and 7 or 4.2
		local target = look.Position - Vector3.new(0, bust and 1 or 0.1, 0)
		cam.CFrame = CFrame.lookAt(target + look.LookVector * dist, target)
	end)
end

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Request = Remotes:WaitForChild("Request")
local Push = Remotes:WaitForChild("Push")
Remotes:WaitForChild("Hits").OnClientEvent:Connect(Hits.onBatch)

local state = { profile = nil, run = nil, me = nil, shop = nil, rooms = {}, screen = nil, leaderboard = nil }
local showHint, firstRunHints -- first-run hints, defined further down
local revealItems, revealPet, renderDaily, showInvite, renderCard, renderSkills, toggleCamera, renderInvites, revealStar, cycleSpeed, renderSpeed, toggleAutoSkill, renderTutorial, toggleFx, renderPioneer -- defined further down

-- phones/tablets: keep the game in landscape (the HUD and the top-down camera are built for it)
pcall(function() player:WaitForChild("PlayerGui").ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor end)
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
for _, name in ipairs({ "Lobby", "Run", "Modal", "Toast", "FX" }) do
	layers[name] = new("Frame", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui })
	new("UIScale", { Parent = layers[name] })
end
FX.layer = layers.FX
rescale()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

---------------------------------------------------------------- toasts
local toastY = 0
local function toast(text, color)
	local t = new("Frame", { Size = UDim2.fromOffset(520, 46), Position = UDim2.new(0.5, 0, 1, -110 - toastY), AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = C.bg, BackgroundTransparency = 0.1, Parent = layers.Toast })
	Kit.corner(t, 14)
	Kit.glowStroke(t, 2, color or C.pink, C.cyan)
	Kit.text(t, { Size = UDim2.new(1, -20, 1, -10), Position = UDim2.fromOffset(10, 5), Text = text, TextColor3 = color or C.text })
	toastY += 52
	task.delay(2.8, function()
		TweenService:Create(t, TweenInfo.new(0.4), { BackgroundTransparency = 1, Position = t.Position + UDim2.fromOffset(0, 20) }):Play()
		task.wait(0.4)
		t:Destroy()
		toastY = math.max(0, toastY - 52)
	end)
end

local function req(kind, arg)
	local ok, msg, data = Request:InvokeServer(kind, arg)
	if msg then toast(msg, ok and C.green or C.red) end
	if not ok then Sounds.play("error") end
	return ok, data
end

local function clear(frame)
	for _, c in ipairs(frame:GetChildren()) do
		if not c:IsA("UIScale") then c:Destroy() end
	end
end

---------------------------------------------------------------- top bar (always visible)
local top = new("Frame", { Size = UDim2.new(1, 0, 0, 64), BackgroundTransparency = 1, Parent = layers.Lobby })
local plaque = new("Frame", { Size = UDim2.fromOffset(340, 116), Position = UDim2.fromOffset(14, 70), BackgroundColor3 = Color3.new(1, 1, 1), Parent = top })
Kit.corner(plaque, 18)
Kit.gradient(plaque, Color3.fromRGB(150, 102, 62), Color3.fromRGB(96, 62, 36), 100)
new("UIStroke", { Color = Color3.fromRGB(58, 36, 20), Thickness = 4, Parent = plaque })
local avatarRing = new("Frame", { Size = UDim2.fromOffset(92, 92), Position = UDim2.fromOffset(12, 12), BackgroundColor3 = Color3.fromRGB(255, 240, 210), Parent = plaque })
Kit.corner(avatarRing, 999)
new("UIStroke", { Color = Color3.fromRGB(58, 36, 20), Thickness = 3, Parent = avatarRing })
local avatarImg = new("ImageLabel", { Size = UDim2.fromOffset(84, 84), Position = UDim2.fromOffset(4, 4), BackgroundTransparency = 1, Parent = avatarRing })
Kit.corner(avatarImg, 999)
task.spawn(setAvatar, avatarImg, player.UserId, true)
for k = 0, 1 do
	local leaf = new("Frame", { Size = UDim2.fromOffset(30 - k * 8, 15 - k * 4), Position = UDim2.new(1, -8 - k * 18, 0, 2 + k * 9), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 28 - k * 40, BackgroundColor3 = k == 0 and Color3.fromRGB(122, 184, 80) or Color3.fromRGB(94, 152, 64), BorderSizePixel = 0, ZIndex = 3, Parent = plaque })
	Kit.corner(leaf, 99)
	new("UIStroke", { Color = Color3.fromRGB(46, 84, 34), Thickness = 1.5, Parent = leaf })
end
local coinBox = new("Frame", { Size = UDim2.fromOffset(220, 40), Position = UDim2.fromOffset(112, 66), BackgroundColor3 = Color3.fromRGB(62, 40, 22), Parent = plaque })
Kit.corner(coinBox, 20)
new("UIStroke", { Color = Color3.fromRGB(232, 178, 104), Thickness = 2, Transparency = 0.3, Parent = coinBox })
Kit.coin(coinBox, 34, UDim2.fromOffset(5, 5))
local coinText = Kit.text(coinBox, { Size = UDim2.new(1, -54, 1, -10), Position = UDim2.fromOffset(46, 5), Text = "0", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.gold })
local profBox = new("Frame", { Size = UDim2.fromOffset(220, 46), Position = UDim2.fromOffset(112, 12), BackgroundTransparency = 1, Parent = plaque })
local profText = Kit.text(profBox, { Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 3), Text = "", TextXAlignment = Enum.TextXAlignment.Left })
local profBtn = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5, Parent = profBox })
profBtn.MouseButton1Click:Connect(function() Sounds.play("click") renderCard() end)
local profXpBg = new("Frame", { Size = UDim2.new(1, -20, 0, 12), Position = UDim2.fromOffset(10, 30), BackgroundColor3 = Color3.fromRGB(58, 36, 20), Parent = profBox })
Kit.corner(profXpBg, 5)
local profXp = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = profXpBg })
Kit.corner(profXp, 5)
Kit.gradient(profXp, Color3.fromRGB(255, 220, 110), Color3.fromRGB(240, 170, 60), 0)

-- mobile-friendly: only 5 round buttons on the right (top, clear of the jump button), the rest live in a "More" drawer
local rightCol = new("Frame", { Name = "RightColumn", Size = UDim2.fromOffset(88, 5 * 96), Position = UDim2.new(1, -14, 0, 70), AnchorPoint = Vector2.new(1, 0), BackgroundTransparency = 1, Parent = layers.Lobby })
new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = rightCol })
local drawer = new("Frame", { Name = "MoreDrawer", Size = UDim2.fromOffset(3 * 96 + 28, 3 * 96 + 28), Position = UDim2.new(1, -116, 0, 70), AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = Color3.new(1, 1, 1), Visible = false, ZIndex = 10, Parent = layers.Lobby })
Kit.corner(drawer, 20)
Kit.gradient(drawer, Color3.fromRGB(132, 90, 56), Color3.fromRGB(86, 56, 34), 100)
new("UIStroke", { Color = Color3.fromRGB(58, 36, 20), Thickness = 4, Parent = drawer })
new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingTop = UDim.new(0, 14), Parent = drawer })
new("UIGridLayout", { CellSize = UDim2.fromOffset(88, 88), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = drawer })
-- one round carved-wood icon button with a small cream label under the icon (in the column, or in the drawer when order >= 10)
local function iconBtn(icon, label, style, order, onClick)
	local holder = order >= 10 and drawer or rightCol
	local b = Kit.button(holder, icon, style or "dark", UDim2.fromOffset(88, 88), nil, function()
		if holder == drawer then drawer.Visible = false end
		onClick()
	end)
	b.ZIndex = holder == drawer and 11 or 1
	b.LayoutOrder = order
	for _, cc in ipairs(b:GetDescendants()) do if cc:IsA("UICorner") then cc.CornerRadius = UDim.new(1, 0) end end
	local l = b:FindFirstChild("Label")
	if l then l.Size = UDim2.new(1, -20, 0.5, 0) l.Position = UDim2.new(0, 10, 0, 10) end
	local cap = Kit.text(b, { Size = UDim2.new(1, 8, 0, 22), Position = UDim2.new(0, -4, 1, -30), Text = label, TextColor3 = C.cream, ZIndex = holder == drawer and 12 or 4 })
	return b
end
iconBtn("➕", "เพิ่มเติม", "dark", 5, function() drawer.Visible = not drawer.Visible end)
local dailyBtn = iconBtn("🎁", "รายวัน", "gold", 3, function()
	local okD, info = req("dailyInfo")
	if okD and info then renderDaily(info) end
end)
FX.bob(dailyBtn, 3)
-- streak counter with a flame next to the gift, and a red dot while today's gift is unclaimed
local streakTag = Kit.text(dailyBtn, { Size = UDim2.fromOffset(60, 22), Position = UDim2.new(0.5, -30, 1, -2), Text = "", TextColor3 = C.gold, ZIndex = 6 })
local dailyDot = new("Frame", { Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, -10, 0, -6), BackgroundColor3 = C.red, Visible = false, ZIndex = 7, Parent = dailyBtn })
Kit.corner(dailyDot, 99)
new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2, Parent = dailyDot })
local function renderStreak(prof)
	local dl = prof and prof.daily
	if not dl then return end
	local claimed = dl.last == dl.today
	local alive = dl.last >= dl.today - 1 or (dl.last == dl.today - 2 and (dl.freezes or 0) > 0)
	local n = alive and dl.streak or 0
	streakTag.Text = n > 0 and ("🔥" .. n) or ""
	dailyDot.Visible = not claimed
end
iconBtn("❓", "วิธีเล่น", "dark", 18, function() renderTutorial(1) end)
-- redeem code popup
local function openRedeem()
	local old = layers.FX:FindFirstChild("RedeemPopup")
	if old then old:Destroy() return end
	local holder = new("Frame", { Name = "RedeemPopup", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 0, 25), BackgroundTransparency = 0.4, ZIndex = 40, Parent = layers.FX })
	local p = Kit.panel(holder, UDim2.fromOffset(520, 260), UDim2.fromScale(0.5, 0.5), "🎟 ใส่โค้ด", { sparkles = 6, close = function() holder:Destroy() end })
	p.ZIndex = 41
	local box = new("TextBox", { Size = UDim2.new(1, -60, 0, 56), Position = UDim2.fromOffset(30, 60), PlaceholderText = "พิมพ์โค้ดที่นี่", Text = "", ClearTextOnFocus = false, Font = Kit.FONT, TextScaled = true, BackgroundColor3 = C.bg, TextColor3 = C.gold, PlaceholderColor3 = C.dim, ZIndex = 42, Parent = p })
	Kit.corner(box, 12)
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), Parent = box })
	Kit.button(p, "รับของ!", "gold", UDim2.fromOffset(220, 54), UDim2.new(0.5, -110, 0, 140), function()
		local ok = req("redeem", box.Text)
		if ok then
			Sounds.play("reveal")
			FX.flash(C.gold, 0.3)
			holder:Destroy()
		end
	end).ZIndex = 42
end
iconBtn("🎟", "ใส่โค้ด", "dark", 17, openRedeem)

---------------------------------------------------------------- lobby: nav + panels
-- nav = everything that only shows in the lobby: the right icon column and the big PLAY sign
local nav = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = layers.Lobby })
rightCol.Parent = nav
drawer.Parent = nav
-- keep the plaque, icon column and drawer just under Roblox's own top bar on every device (the inset is in real
-- screen pixels, our layers are scaled, so convert)
local GuiService = game:GetService("GuiService")
local moveBarRef -- set once the Dash/Dance bar exists
local function placeUnderTopbar()
	local s = layers.Lobby.UIScale.Scale
	local y = math.floor(GuiService:GetGuiInset().Y / math.max(s, 0.01)) + 10
	plaque.Position = UDim2.fromOffset(14, y)
	rightCol.Position = UDim2.new(1, -14, 0, y)
	drawer.Position = UDim2.new(1, -116, 0, y)
	if moveBarRef then moveBarRef.Position = UDim2.fromOffset(14, y + 128) end
end
placeUnderTopbar()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function() task.defer(placeUnderTopbar) end)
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

for i, n in ipairs({ { "Store", "💎", "ร้านค้า", "pink" }, { "Pets", "🐾", "สัตว์เลี้ยง", "cyan" }, { "Ranks", "🏆", "อันดับ", "gold" }, { "HamsterPass", "🐹", "แฮมพาส", "dark" }, { "Collection", "📖", "สมุดสะสม", "dark" }, { "Nursery", "🥚", "อนุบาล", "dark" }, { "Talent", "⭐", "อัปไอดี", "dark" }, { "Maps", "🗺", "แมพ", "dark" }, { "Market", "🏪", "ตลาด", "dark" }, { "Card", "🎴", "การ์ดฉัน", "dark" } }) do
	iconBtn(n[2], n[3], n[4], ({ 1, 2, 4, 10, 11, 12, 13, 14, 15, 16 })[i], function()
		if n[1] == "Pets" then state.resetPets = true end -- open on the overview (auto-fuse buttons), not the last selected pet
		openScreen(n[1])
	end)
end
-- the big wooden PLAY sign, bottom centre, with leaf sprigs either side
local playSign = new("TextButton", { Name = "PlaySign", Size = UDim2.fromOffset(340, 96), Position = UDim2.new(0.5, 0, 1, -24), AnchorPoint = Vector2.new(0.5, 1), Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(1, 1, 1), Parent = nav })
Kit.corner(playSign, 22)
Kit.gradient(playSign, Color3.fromRGB(226, 168, 96), Color3.fromRGB(160, 100, 52), 90)
new("UIStroke", { Color = Color3.fromRGB(58, 36, 20), Thickness = 5, Parent = playSign })
local playInner = new("Frame", { Size = UDim2.new(1, -16, 1, -16), Position = UDim2.fromOffset(8, 8), BackgroundTransparency = 1, Parent = playSign })
Kit.corner(playInner, 16)
new("UIStroke", { Color = Color3.fromRGB(255, 236, 190), Thickness = 2, Transparency = 0.4, Parent = playInner })
Kit.text(playSign, { Size = UDim2.new(1, -40, 1, -24), Position = UDim2.fromOffset(20, 12), Text = "เล่น ▶", TextColor3 = Color3.fromRGB(255, 244, 214) })
for _, side in ipairs({ -1, 1 }) do
	for k = 0, 2 do
		local leaf = new("Frame", { Size = UDim2.fromOffset(42 - k * 8, 20 - k * 3), Position = UDim2.new(side < 0 and 0 or 1, side * (22 + k * 22), 0.5, (k - 1) * 18), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = side * (20 - k * 25), BackgroundColor3 = k % 2 == 0 and Color3.fromRGB(122, 184, 80) or Color3.fromRGB(94, 152, 64), BorderSizePixel = 0, Parent = playSign })
		Kit.corner(leaf, 99)
		new("UIStroke", { Color = Color3.fromRGB(46, 84, 34), Thickness = 2, Parent = leaf })
	end
end
local playScale = new("UIScale", { Parent = playSign })
playSign.MouseEnter:Connect(function() TweenService:Create(playScale, TweenInfo.new(0.12), { Scale = 1.05 }):Play() end)
playSign.MouseLeave:Connect(function() TweenService:Create(playScale, TweenInfo.new(0.12), { Scale = 1 }):Play() end)
playSign.MouseButton1Click:Connect(function() Sounds.play("click") openScreen("Play") end)
FX.bob(playSign, 3)

-- PLAY: one card on the right (title, mode, difficulty, map, team, PLAY); the island stays visible behind it
local lobbySel = { inviteOpen = false, channelOpen = false }
screens.Play = function(holder)
	-- Acorn Hollow Play card: sits left of the icon column so the oak-tree village stays visible.
	-- At most six things: title, mode chips, difficulty, map, team, one big PLAY button.
	local prof = state.profile
	local mine
	for _, r in ipairs(state.rooms) do if r.mine then mine = r end end
	local members = mine and mine.memberIds or { player.UserId }
	local names = mine and mine.members or { player.DisplayName }
	local amHost = not mine or mine.hostId == player.UserId
	local maxTeam = Meta.Modes.Friends.maxPlayers
	lobbySel.mode = lobbySel.mode or (mine and "Friends" or "Solo")
	if mine and lobbySel.mode == "Solo" then lobbySel.mode = "Friends" end
	local mode = lobbySel.mode

	local card = Kit.panel(holder, UDim2.fromOffset(560, 640), UDim2.new(1, -222, 0.5, 30), nil, { close = closeBtn(), anchor = Vector2.new(1, 0.5) })
	-- 1. title + channel chip
	local logo = Kit.text(card, { Size = UDim2.new(1, -150, 0, 50), Position = UDim2.fromOffset(24, 16), Text = "เลือกการผจญภัย", TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Left })
	Kit.text(card, { Size = UDim2.new(1, -200, 0, 22), Position = UDim2.fromOffset(26, 64), Text = "ออกผจญภัยจากโพรงต้นโอ๊ก", TextColor3 = C.dim, Font = Kit.BODY, Stroke = false, TextXAlignment = Enum.TextXAlignment.Left })
	local ch = state.channels
	local cur = ch and ch.current or 0
	Kit.button(card, (cur == 0 and "CH หลัก" or ("CH " .. cur)) .. " · " .. (ch and ch.here or 1) .. " คน", "dark", UDim2.fromOffset(130, 36), UDim2.new(1, -150, 0, 58), function()
		lobbySel.channelOpen = not lobbySel.channelOpen
		refreshScreen()
	end)

	-- 2. mode chips
	local modeIcon = { Solo = "🎮", Friends = "👯", Public = "🌍", Endless = "♾" }
	for i, id in ipairs(Meta.ModeOrder) do
		local m = Meta.Modes[id]
		local on = id == mode
		local short = ({ Solo = "เดี่ยว", Friends = "ทีม", Public = "สุ่มทีม", Endless = "ไม่รู้จบ" })[id] or m.name
		local b = Kit.button(card, modeIcon[id] .. " " .. short, on and "gold" or "dark", UDim2.fromOffset(122, 46), UDim2.fromOffset(24 + (i - 1) * 129, 104), function()
			lobbySel.mode = id
			refreshScreen()
		end)
		if on then FX.punch(b, 0.06) end
	end
	local md = Meta.Modes[mode]
	Kit.text(card, { Size = UDim2.new(1, -48, 0, 22), Position = UDim2.fromOffset(24, 156), Text = md.desc .. "  ·  XP x" .. md.xp, TextColor3 = C.cream, Font = Kit.BODY, Stroke = false, TextXAlignment = Enum.TextXAlignment.Left })

	-- 3. difficulty stepper
	local sel = prof and prof.difficultySelected or 1
	local maxOpen = prof and math.min(10, (prof.maxDiff or 0) + 1) or 1
	if game:GetService("RunService"):IsStudio() then maxOpen = 10 end
	local dsel = Meta.Difficulties[sel]
	local diff = new("Frame", { Size = UDim2.new(1, -48, 0, 92), Position = UDim2.fromOffset(24, 190), BackgroundColor3 = C.bg, BackgroundTransparency = 0.2, Parent = card })
	Kit.corner(diff, 14)
	local function setDiff(lv)
		if lv < 1 or lv > maxOpen then Sounds.play("error") return end
		if req("room", { action = "difficulty", value = lv }) then FX.burst(FX.centreOf(diff), { Meta.Difficulties[lv].color, C.gold }, 10, 90) end
	end
	Kit.button(diff, "◀", "dark", UDim2.fromOffset(56, 56), UDim2.fromOffset(10, 10), function() setDiff(sel - 1) end)
	Kit.button(diff, sel < maxOpen and "▶" or "🔒", "dark", UDim2.fromOffset(56, 56), UDim2.new(1, -66, 0, 10), function() setDiff(sel + 1) end)
	Kit.text(diff, { Size = UDim2.new(1, -150, 0, 34), Position = UDim2.fromOffset(75, 8), Text = "ระดับ " .. sel .. " · " .. dsel.name, TextColor3 = dsel.color:Lerp(C.cream, 0.35) })
	Kit.text(diff, { Size = UDim2.new(1, -150, 0, 20), Position = UDim2.fromOffset(75, 42), Text = string.rep("🔥", math.ceil(sel / 2)), Stroke = false })
	Kit.text(diff, { Size = UDim2.new(1, -150, 0, 22), Position = UDim2.fromOffset(75, 64), Text = string.format("รางวัล x%.2f · ชนะที่ wave %d", dsel.reward, dsel.maxWave), TextColor3 = C.dim, Font = Kit.BODY, Stroke = false })

	-- 4. map card
	local map = prof and Meta.MapById[prof.mapSelected]
	local mapBox = new("Frame", { Size = UDim2.new(1, -48, 0, 84), Position = UDim2.fromOffset(24, 292), BackgroundColor3 = C.bg, BackgroundTransparency = 0.2, Parent = card })
	Kit.corner(mapBox, 14)
	local sw = new("Frame", { Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(10, 10), BackgroundColor3 = Color3.new(1, 1, 1), Parent = mapBox })
	Kit.corner(sw, 12)
	if map then Kit.gradient(sw, map.accent:Lerp(Color3.new(1, 1, 1), 0.15), map.floor:Lerp(map.accent, 0.35), 135) end
	Kit.text(sw, { Size = UDim2.fromScale(0.8, 0.8), Position = UDim2.fromScale(0.1, 0.1), Text = map and map.icon or "🗺", Stroke = false })
	Kit.text(mapBox, { Size = UDim2.new(1, -260, 0, 30), Position = UDim2.fromOffset(86, 10), Text = map and map.name or "-", TextXAlignment = Enum.TextXAlignment.Left })
	local pack = prof and prof.pendingRareItems or 0
	Kit.text(mapBox, { Size = UDim2.new(1, -260, 0, 22), Position = UDim2.fromOffset(86, 44), Text = pack > 0 and ("🎁 ไอเท็มแรร์ " .. pack .. " ชิ้นรอตอนเริ่ม") or (map and map.th or ""), TextColor3 = pack > 0 and C.gold or C.dim, Font = Kit.BODY, Stroke = false, TextXAlignment = Enum.TextXAlignment.Left })
	Kit.button(mapBox, "🗺 เปลี่ยนแมพ", "cyan", UDim2.fromOffset(150, 46), UDim2.new(1, -160, 0, 19), function() openScreen("Maps") end)

	-- 5. team row: avatars, invite, leave
	local team = new("Frame", { Size = UDim2.new(1, -48, 0, 84), Position = UDim2.fromOffset(24, 386), BackgroundColor3 = C.bg, BackgroundTransparency = 0.2, Parent = card })
	Kit.corner(team, 14)
	Kit.text(team, { Size = UDim2.fromOffset(110, 22), Position = UDim2.fromOffset(12, 6), Text = "ทีม " .. #members .. "/" .. maxTeam, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.gold })
	for slot = 1, math.min(6, #members) do
		local ring = new("Frame", { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(12 + (slot - 1) * 52, 30), BackgroundColor3 = Color3.new(1, 1, 1), Parent = team })
		Kit.corner(ring, 99)
		Kit.gradient(ring, slot == 1 and C.gold or C.cyan, C.pink, 45)
		local img = new("ImageLabel", { Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = C.bg, Parent = ring })
		Kit.corner(img, 99)
		setAvatar(img, members[slot], false)
		if amHost and slot > 1 then
			Kit.button(ring, "X", "red", UDim2.fromOffset(20, 20), UDim2.new(1, -14, 0, -6), function() req("room", { action = "kick", value = members[slot] }) end)
		end
	end
	if #members > 6 then Kit.text(team, { Size = UDim2.fromOffset(40, 30), Position = UDim2.fromOffset(12 + 6 * 52, 38), Text = "+" .. (#members - 6) }) end
	local plus = Kit.button(team, "+ ชวน", "pink", UDim2.fromOffset(96, 40), UDim2.new(1, -210, 0, 34), function()
		lobbySel.inviteOpen = not lobbySel.inviteOpen
		refreshScreen()
	end)
	if #members == 1 then FX.bob(plus, 2) end
	if mine then
		Kit.button(team, "ออกทีม", "red", UDim2.fromOffset(96, 40), UDim2.new(1, -106, 0, 34), function() req("room", { action = "leave" }) end)
	else
		Kit.button(team, "📨 นอกเกม", "gold", UDim2.fromOffset(96, 40), UDim2.new(1, -106, 0, 34), function() renderInvites() end)
	end

	-- 6. the big PLAY button (label follows the chosen mode)
	local save = prof and prof.endlessSave
	local label, sub = "▶ เล่นเลย!", "เล่นคนเดียว · " .. (map and map.name or "")
	if mode == "Friends" then
		if mine and amHost then label, sub = "▶ เริ่มกับทีม!", "ไปกัน " .. #members .. " คน"
		elseif mine then label, sub = "รอหัวหน้าทีม…", "หัวหน้าทีมเป็นคนกดเริ่ม"
		else label, sub = "👯 สร้างทีม", "แล้วกด + ชวน เพื่อนใน channel" end
	elseif mode == "Public" then label, sub = "🌍 หาทีมอัตโนมัติ", "จับคู่กับคนใน channel · ศัตรูโหดขึ้น"
	elseif mode == "Endless" then
		label, sub = save and ("▶ ต่อ wave " .. save.wave) or "♾ เริ่ม Endless", "เล่นไปเรื่อย ๆ เซฟแล้วกลับมาเล่นต่อได้"
	end
	local playBox = new("Frame", { Size = UDim2.new(1, -48, 0, 120), Position = UDim2.fromOffset(24, 488), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, Parent = card })
	Kit.corner(playBox, 22)
	Kit.gradient(playBox, Color3.fromRGB(150, 214, 96), Color3.fromRGB(72, 140, 58), 100) -- big leaf-green START like the mockup
	new("UIStroke", { Color = Color3.fromRGB(40, 78, 30), Thickness = 4, Parent = playBox })
	FX.shine(playBox, 2.2)
	Kit.text(playBox, { Size = UDim2.new(1, -30, 0, 62), Position = UDim2.fromOffset(15, 16), Text = label, TextColor3 = C.cream, ZIndex = 3 })
	Kit.text(playBox, { Size = UDim2.new(1, -30, 0, 24), Position = UDim2.fromOffset(15, 80), Text = sub, TextColor3 = Color3.fromRGB(236, 250, 220), Font = Kit.BODY, Stroke = false, ZIndex = 3 })
	local go = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5, Parent = playBox })
	local sc = new("UIScale", { Parent = playBox })
	task.spawn(function()
		while playBox.Parent do
			FX.tween(sc, 0.6, { Scale = 1.03 }, Enum.EasingStyle.Sine)
			task.wait(0.6)
			FX.tween(sc, 0.6, { Scale = 1 }, Enum.EasingStyle.Sine)
			task.wait(0.6)
		end
	end)
	go.MouseButton1Click:Connect(function()
		Sounds.play("click")
		FX.burst(FX.centreOf(playBox), { C.gold, C.cyan, Color3.new(1, 1, 1) }, 24, 200)
		if mode == "Friends" and mine then
			if amHost then req("room", { action = "start" }) end
		else
			req("room", { action = "play", value = mode })
		end
	end)
	if mode == "Endless" and save then
		local x = Kit.button(playBox, "ใหม่", "dark", UDim2.fromOffset(70, 34), UDim2.new(1, -80, 0, 8), function() req("endlessDiscard") end)
		x.ZIndex = 6
	end
	-- brand-new players: a bobbing pointer at PLAY (goal in the first 10 seconds)
	if prof and not prof.tutorialDone and (prof.stats and prof.stats.runs or 0) == 0 then
		local tip = new("Frame", { Size = UDim2.fromOffset(300, 56), Position = UDim2.new(0.5, -150, 0, 424), BackgroundColor3 = C.cream, ZIndex = 8, Parent = card })
		Kit.corner(tip, 16)
		new("UIStroke", { Color = C.gold, Thickness = 3, Parent = tip })
		Kit.text(tip, { Size = UDim2.new(1, -16, 1, -10), Position = UDim2.fromOffset(8, 5), Text = "👇 แตะตรงนี้เพื่อเริ่มสู้เลย!", TextColor3 = C.ink, Stroke = false, ZIndex = 9 })
		FX.bob(tip, 8)
	end

	-- channel list popup (12 channels)
	if lobbySel.channelOpen then
		local pop = new("Frame", { Size = UDim2.fromOffset(520, 220), Position = UDim2.fromOffset(20, 100), BackgroundColor3 = C.bg, ZIndex = 20, Parent = card })
		Kit.corner(pop, 16)
		Kit.glowStroke(pop, 2, C.gold, C.cyan)
		Kit.text(pop, { Size = UDim2.new(1, -60, 0, 28), Position = UDim2.fromOffset(12, 8), Text = "เลือก channel", ZIndex = 21, TextXAlignment = Enum.TextXAlignment.Left })
		Kit.button(pop, "X", "red", UDim2.fromOffset(34, 34), UDim2.new(1, -42, 0, 6), function() lobbySel.channelOpen = false refreshScreen() end).ZIndex = 22
		for i = 1, 12 do
			local c = ch and ch.channels and ch.channels[i] or { count = 0 }
			local full = c.count >= 24
			local b = Kit.button(pop, "CH " .. i .. "  " .. (full and "เต็ม" or (c.count .. "/24")), i == cur and "gold" or (full and "red" or "dark"), UDim2.fromOffset(118, 44), UDim2.fromOffset(12 + ((i - 1) % 4) * 126, 46 + math.floor((i - 1) / 4) * 54), function()
				if i ~= cur then req("channel", i) end
				lobbySel.channelOpen = false
			end)
			b.ZIndex = 22
		end
	end

	-- invite list popup
	if lobbySel.inviteOpen then
		local pop = new("Frame", { Size = UDim2.fromOffset(320, 330), Position = UDim2.new(0, -340, 0, 300), BackgroundColor3 = C.bg, ZIndex = 20, Parent = card })
		Kit.corner(pop, 16)
		Kit.glowStroke(pop, 2, C.gold, C.pink)
		Kit.text(pop, { Size = UDim2.new(1, -60, 0, 30), Position = UDim2.fromOffset(10, 8), Text = "ชวนใครดี?", ZIndex = 21 })
		local x = Kit.button(pop, "X", "red", UDim2.fromOffset(34, 34), UDim2.new(1, -42, 0, 6), function() lobbySel.inviteOpen = false refreshScreen() end)
		x.ZIndex = 22
		local list = new("ScrollingFrame", { Size = UDim2.new(1, -16, 1, -52), Position = UDim2.fromOffset(8, 46), BackgroundTransparency = 1, ScrollBarThickness = 4, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 21, Parent = pop })
		new("UIListLayout", { Padding = UDim.new(0, 6), Parent = list })
		local any = false
		for _, q in ipairs(state.lobbyPlayers or {}) do
			if q.userId ~= player.UserId and not table.find(members, q.userId) then
				any = true
				local row = new("Frame", { Size = UDim2.new(1, -6, 0, 52), BackgroundColor3 = C.panel, ZIndex = 21, Parent = list })
				Kit.corner(row, 12)
				local img = new("ImageLabel", { Size = UDim2.fromOffset(42, 42), Position = UDim2.fromOffset(5, 5), BackgroundColor3 = C.bg, ZIndex = 22, Parent = row })
				setAvatar(img, q.userId, false)
				Kit.corner(img, 99)
				Kit.text(row, { Size = UDim2.new(1, -150, 0, 24), Position = UDim2.fromOffset(54, 4), Text = q.name, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22 })
				Kit.text(row, { Size = UDim2.new(1, -150, 0, 18), Position = UDim2.fromOffset(54, 28), Text = q.inRun and "กำลังเล่น" or (q.party and "อยู่ในทีมอื่น" or "ว่าง"), Font = Kit.BODY, TextColor3 = q.inRun and C.red or C.green, TextXAlignment = Enum.TextXAlignment.Left, Stroke = false, ZIndex = 22 })
				local b = Kit.button(row, "ชวน", "pink", UDim2.fromOffset(80, 38), UDim2.new(1, -86, 0, 7), function() req("room", { action = "invite", value = q.userId }) end)
				b.ZIndex = 23
			end
		end
		if not any then Kit.text(list, { Size = UDim2.new(1, 0, 0, 60), Text = "ยังไม่มีคนอื่นใน channel นี้ ลองย้าย channel ดูสิ", TextWrapped = true, Font = Kit.BODY, TextColor3 = C.dim, Stroke = false, ZIndex = 22 }) end
	end
end

-- NURSERY: breed two pets into an egg, rush/hatch it, and fuse max-level pets into higher stars
local nurSel = { a = nil, b = nil, pick = "a", star = nil }
local function starText(n) return (n and n > 0) and string.rep("★", n) or "" end
screens.Nursery = function(holder)
	local prof = state.profile
	if not prof then return end
	local p = Kit.panel(holder, UDim2.fromOffset(980, 620), UDim2.fromScale(0.55, 0.53), "🏥 โรงพยาบาลอนุบาลสัตว์", { close = closeBtn(), sparkles = 12 })
	local nur = prof.nursery or {}
	local byUid = {}
	for _, pet in ipairs(prof.pets) do byUid[pet.uid] = pet end

	-- left: breeding
	local left = new("Frame", { Size = UDim2.fromOffset(560, 330), Position = UDim2.fromOffset(20, 44), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, Parent = p })
	Kit.corner(left, 18)
	Kit.gradient(left, Color3.fromRGB(255, 150, 210):Lerp(C.bg, 0.45), C.bg, 150)
	Kit.glowStroke(left, 2, C.pink, C.cyan)
	Kit.text(left, { Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(10, 8), Text = "💞 ฝากผสมพันธุ์ (พ่อแม่เลเวล 10+)" })
	if nur.start then
		-- an egg is incubating
		local eggHolder = new("Frame", { Size = UDim2.fromOffset(180, 180), Position = UDim2.new(0.5, 0, 0, 46), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, Parent = left })
		FX.rays(eggHolder, C.gold, 320, 1)
		local egg = Kit.text(eggHolder, { Size = UDim2.fromScale(1, 1), Text = "🥚", Stroke = false, ZIndex = 3 })
		task.spawn(function()
			while egg.Parent do
				FX.tween(egg, 0.12, { Rotation = 10 }) task.wait(0.13)
				FX.tween(egg, 0.12, { Rotation = -10 }) task.wait(0.13)
				FX.tween(egg, 0.2, { Rotation = 0 }) task.wait(1.2)
			end
		end)
		local endAt = os.clock() + (nur.left or 0)
		local barBg = new("Frame", { Size = UDim2.new(1, -60, 0, 22), Position = UDim2.fromOffset(30, 232), BackgroundColor3 = Color3.fromRGB(50, 30, 80), Parent = left })
		Kit.corner(barBg, 11)
		local bar = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = barBg })
		Kit.corner(bar, 11)
		Kit.gradient(bar, C.pink, C.gold, 0)
		local timeL = Kit.text(barBg, { Size = UDim2.new(1, 0, 1, -4), Position = UDim2.fromOffset(0, 2), Text = "", ZIndex = 3 })
		local actionBtn
		local function refreshBtn(done)
			if actionBtn then actionBtn:Destroy() end
			if done then
				actionBtn = Kit.button(left, "🐣 ฟักไข่!", "gold", UDim2.fromOffset(240, 50), UDim2.new(0.5, -120, 1, -62), function()
					local ok, res = req("nursery", { action = "hatch" })
					if ok and res then task.spawn(revealPet, res.tier, res.stars, res.form) end
				end)
				FX.bob(actionBtn)
				FX.shine(actionBtn, 1.5)
			else
				actionBtn = Kit.button(left, "⚡ เร่งฟัก (" .. tostring(nur.rushPrice or 0) .. " เหรียญ)", "cyan", UDim2.fromOffset(280, 46), UDim2.new(0.5, -140, 1, -60), function()
					req("nursery", { action = "rush" })
				end)
			end
		end
		refreshBtn((nur.left or 0) <= 0)
		task.spawn(function()
			local wasDone = (nur.left or 0) <= 0
			while bar.Parent do
				local leftS = math.max(0, endAt - os.clock())
				bar.Size = UDim2.fromScale(1 - leftS / math.max(1, nur.dur or 1), 1)
				timeL.Text = leftS > 0 and string.format("ฟักใน %d:%02d", math.floor(leftS / 60), math.floor(leftS % 60)) or "พร้อมฟักแล้ว!"
				if leftS <= 0 and not wasDone then wasDone = true refreshBtn(true) Sounds.play("levelup") end
				task.wait(0.5)
			end
		end)
	else
		for i, key in ipairs({ "a", "b" }) do
			local x = i == 1 and 40 or 340
			local slot = new("TextButton", { Size = UDim2.fromOffset(180, 200), Position = UDim2.fromOffset(x, 48), Text = "", AutoButtonColor = false, BackgroundColor3 = nurSel.pick == key and C.panel2 or C.panel, Parent = left })
			Kit.corner(slot, 18)
			if nurSel.pick == key then Kit.glowStroke(slot, 3, C.gold, Color3.new(1, 1, 1)) else new("UIStroke", { Color = C.pink, Thickness = 2, Parent = slot }) end
			local pet = byUid[nurSel[key] or ""]
			if pet then
				Kit.viewport(slot, PetBuilder.build(Pets.spec(pet.tier, pet.form), nil), UDim2.new(1, 0, 0, 130), UDim2.fromOffset(0, 6), true)
				Kit.text(slot, { Size = UDim2.new(1, -10, 0, 24), Position = UDim2.fromOffset(5, 138), Text = Pets.nameOf(pet.tier, pet.form) })
				Kit.text(slot, { Size = UDim2.new(1, -10, 0, 22), Position = UDim2.fromOffset(5, 164), Text = "ขั้น " .. pet.tier .. " · Lv." .. pet.level .. " " .. starText(pet.stars), TextColor3 = C.gold, Font = Kit.BODY })
			else
				Kit.text(slot, { Size = UDim2.new(1, -20, 1, -20), Position = UDim2.fromOffset(10, 10), Text = (i == 1 and "พ่อ" or "แม่") .. "\n+ เลือกจากรายการขวา", TextWrapped = true, TextColor3 = C.dim })
			end
			slot.MouseButton1Click:Connect(function() nurSel.pick = key refreshScreen() end)
		end
		Kit.text(left, { Size = UDim2.fromOffset(80, 60), Position = UDim2.fromOffset(240, 110), Text = "💞", Stroke = false })
		local pa, pb = byUid[nurSel.a or ""], byUid[nurSel.b or ""]
		if pa and pb then
			local lo, hi = math.min(pa.tier, pb.tier), math.max(pa.tier, pb.tier)
			Kit.text(left, { Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 252), Text = string.format("ลูกจะได้ขั้น %d-%d (มีโอกาส 6%% กลายพันธุ์เป็นขั้น %d) · ใช้เวลา %d นาที", lo, hi, math.min(Pets.COUNT, hi + 1), math.ceil(Pets.breedTime(pa.tier, pb.tier) / 60)), Font = Kit.BODY, TextColor3 = C.gold, Stroke = false })
			local go = Kit.button(left, "💞 ฝากผสมพันธุ์", "pink", UDim2.fromOffset(260, 46), UDim2.new(0.5, -130, 1, -56), function()
				if req("nursery", { action = "breed", value = { a = nurSel.a, b = nurSel.b } }) then
					Sounds.play("reveal")
					nurSel.a, nurSel.b = nil, nil
				end
			end)
			FX.bob(go)
		else
			Kit.text(left, { Size = UDim2.new(1, -20, 0, 40), Position = UDim2.fromOffset(10, 262), Text = "เลือกพ่อแม่ 2 ตัว ลูกจะสุ่มขั้นระหว่างพ่อแม่ เลเวลตามพ่อแม่ และถ้าพ่อแม่มีดาวทั้งคู่ มีโอกาสได้ดาวด้วย", TextWrapped = true, Font = Kit.BODY, TextColor3 = C.dim, Stroke = false })
		end
	end

	-- bottom-left: star-up
	local starBox = new("Frame", { Size = UDim2.fromOffset(560, 210), Position = UDim2.fromOffset(20, 386), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, Parent = p })
	Kit.corner(starBox, 18)
	Kit.gradient(starBox, C.gold:Lerp(C.bg, 0.55), C.bg, 150)
	Kit.glowStroke(starBox, 2, C.gold, C.pink)
	Kit.text(starBox, { Size = UDim2.new(1, -20, 0, 28), Position = UDim2.fromOffset(10, 8), Text = "⭐ อัปดาว: สัตว์ขั้นเดียวกัน ดาวเท่ากัน เลเวล 50 ทั้งคู่ → ดาว +1 (พลัง +50%/ดาว)" })
	local sp = byUid[nurSel.star or ""]
	if sp then
		Kit.viewport(starBox, PetBuilder.build(Pets.spec(sp.tier, sp.form), nil), UDim2.fromOffset(140, 140), UDim2.fromOffset(14, 44), true)
		Kit.text(starBox, { Size = UDim2.fromOffset(380, 28), Position = UDim2.fromOffset(160, 50), Text = Pets.nameOf(sp.tier, sp.form) .. "  " .. (starText(sp.stars) ~= "" and starText(sp.stars) or "0★") .. " → " .. starText((sp.stars or 0) + 1), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.gold })
		local partners = 0
		for _, o in ipairs(prof.pets) do
			if o.uid ~= sp.uid and o.tier == sp.tier and (o.stars or 0) == (sp.stars or 0) and o.level >= Pets.MAX_LEVEL then partners += 1 end
		end
		Kit.text(starBox, { Size = UDim2.fromOffset(380, 46), Position = UDim2.fromOffset(160, 82), Text = string.format("ตัวนี้ Lv.%d/%d · คู่ที่ใช้ได้ %d ตัว", sp.level, Pets.MAX_LEVEL, partners), TextWrapped = true, Font = Kit.BODY, TextXAlignment = Enum.TextXAlignment.Left, Stroke = false })
		local can = sp.level >= Pets.MAX_LEVEL and partners > 0
		local b = Kit.button(starBox, can and "⭐ อัปดาวเลย!" or "ยังไม่ครบเงื่อนไข", can and "gold" or "dark", UDim2.fromOffset(240, 46), UDim2.fromOffset(160, 140), function()
			local ok, res = req("nursery", { action = "starUp", value = sp.uid })
			if ok and res then task.spawn(revealStar, res.tier, res.stars, res.form) end
		end)
		if can then FX.bob(b) FX.shine(b, 1.5) end
	else
		Kit.text(starBox, { Size = UDim2.new(1, -20, 0, 60), Position = UDim2.fromOffset(10, 60), Text = "กด ⭐ ที่สัตว์ในรายการขวาเพื่อเลือกตัวที่จะอัปดาว", TextWrapped = true, TextColor3 = C.dim, Stroke = false })
	end

	-- right: pet list
	local list = new("ScrollingFrame", { Size = UDim2.fromOffset(360, 552), Position = UDim2.new(1, -380, 0, 44), BackgroundColor3 = C.bg, BackgroundTransparency = 0.3, ScrollBarThickness = 5, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = p })
	Kit.corner(list, 14)
	new("UIListLayout", { Padding = UDim.new(0, 6), Parent = list })
	new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), Parent = list })
	for i, pet in ipairs(prof.pets) do
		if i > 80 then break end
		local spec = Pets.spec(pet.tier, pet.form)
		local chosen = pet.uid == nurSel.a or pet.uid == nurSel.b
		local row = new("Frame", { Size = UDim2.new(1, -14, 0, 56), BackgroundColor3 = chosen and C.panel2 or C.panel, Parent = list })
		Kit.corner(row, 12)
		local tierCol = Rarity.Tiers[math.clamp(math.ceil(pet.tier / 8), 1, 4)].color
		new("UIStroke", { Color = chosen and C.gold or tierCol, Thickness = chosen and 2.5 or 1, Parent = row })
		Kit.viewport(row, PetBuilder.build(spec, nil), UDim2.fromOffset(52, 52), UDim2.fromOffset(2, 2), false)
		Kit.text(row, { Size = UDim2.new(1, -170, 0, 24), Position = UDim2.fromOffset(58, 4), Text = spec.name .. " " .. starText(pet.stars), TextXAlignment = Enum.TextXAlignment.Left })
		Kit.text(row, { Size = UDim2.new(1, -170, 0, 20), Position = UDim2.fromOffset(58, 30), Text = "ขั้น " .. pet.tier .. " · Lv." .. pet.level .. (pet.uid == prof.petEquipped and " · ใส่อยู่" or ""), Font = Kit.BODY, TextColor3 = tierCol, TextXAlignment = Enum.TextXAlignment.Left, Stroke = false })
		Kit.button(row, "💞", "pink", UDim2.fromOffset(46, 40), UDim2.new(1, -100, 0, 8), function()
			if nurSel.pick == "a" then nurSel.a = pet.uid nurSel.pick = "b" else nurSel.b = pet.uid nurSel.pick = "a" end
			if nurSel.a == nurSel.b then nurSel.b = nil end
			refreshScreen()
		end)
		Kit.button(row, "⭐", "gold", UDim2.fromOffset(46, 40), UDim2.new(1, -50, 0, 8), function()
			nurSel.star = pet.uid
			refreshScreen()
		end)
	end
end

-- CARD: opens the holographic player card
screens.Card = function(holder)
	state.screen = nil
	local ok, err = pcall(renderCard)
	if not ok then
		warn("[Client] card failed:", err)
		player:SetAttribute("ClientError", "card: " .. tostring(err))
	end
end

-- RANKS (leaderboard)
screens.Ranks = function(holder)
	local p = Kit.panel(holder, UDim2.fromOffset(900, 560), UDim2.fromScale(0.55, 0.54), "🏆 อันดับทั่วโลก", { close = closeBtn(), sparkles = 10 })
	local lb = state.leaderboard
	if not lb then
		task.spawn(function()
			local ok, data = req("leaderboard")
			if ok and data then state.leaderboard = data if state.screen == "Ranks" then refreshScreen() end end
		end)
	end
	local MEDAL = { C.gold, Color3.fromRGB(210, 220, 240), Color3.fromRGB(230, 150, 90) }
	local cols = {
		{ "🏆 ผ่าน wave รวมมากสุด", lb and lb.total or {}, C.pink, function(v) return v .. " wave" end },
		{ "🔥 ผ่านด่านยากสุด", lb and lb.hardest or {}, C.cyan, function(v)
			local d, w = math.floor(v / 1000), v % 1000
			return "ระดับ " .. d .. " · wave " .. w
		end },
	}
	for ci, col in ipairs(cols) do
		local box = new("Frame", { Size = UDim2.fromOffset(420, 470), Position = UDim2.fromOffset(20 + (ci - 1) * 440, 50), BackgroundColor3 = Color3.new(1, 1, 1), Parent = p })
		Kit.corner(box, 16)
		Kit.gradient(box, col[3]:Lerp(C.bg, 0.55), C.bg, 90)
		Kit.glowStroke(box, 2, col[3], Color3.new(1, 1, 1))
		Kit.text(box, { Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(10, 8), Text = col[1] })
		local list = new("ScrollingFrame", { Size = UDim2.new(1, -16, 1, -56), Position = UDim2.fromOffset(8, 48), BackgroundTransparency = 1, ScrollBarThickness = 4, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = box })
		new("UIListLayout", { Padding = UDim.new(0, 4), Parent = list })
		if #col[2] == 0 then
			Kit.text(list, { Size = UDim2.new(1, 0, 0, 60), Text = (lb and lb.offline) and "เปิด API Services ใน Game Settings เพื่อดูอันดับ" or "ยังไม่มีใครติดอันดับ เป็นคนแรกเลย!", TextWrapped = true, TextColor3 = C.dim, Font = Kit.BODY, Stroke = false })
		end
		for i, r in ipairs(col[2]) do
			local top = i <= 3
			local row = new("Frame", { Size = UDim2.new(1, -6, 0, top and 52 or 38), BackgroundColor3 = top and MEDAL[i]:Lerp(C.bg, 0.55) or C.panel, Parent = list })
			Kit.corner(row, 10)
			if top then Kit.glowStroke(row, 2, MEDAL[i], Color3.new(1, 1, 1)) FX.shine(row, 2 + i) end
			local me = r.userId == player.UserId
			Kit.text(row, { Size = UDim2.fromOffset(50, top and 40 or 28), Position = UDim2.fromOffset(6, 6), Text = top and ({ "🥇", "🥈", "🥉" })[i] or ("#" .. i), Stroke = not top, ZIndex = 4 })
			Kit.text(row, { Size = UDim2.new(0.5, -60, 1, -12), Position = UDim2.fromOffset(62, 6), Text = r.name .. (me and " (คุณ)" or ""), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = me and C.gold or C.text, ZIndex = 4 })
			Kit.text(row, { Size = UDim2.new(0.5, -14, 1, -12), Position = UDim2.new(0.5, 0, 0, 6), Text = col[4](r.value), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = col[3], ZIndex = 4 })
		end
	end
	local st = state.profile and state.profile.stats or {}
	Kit.text(p, { Size = UDim2.new(1, -40, 0, 24), Position = UDim2.new(0, 20, 1, -34), Text = string.format("ของคุณ: ผ่านรวม %d wave · ระดับสูงสุดที่ผ่าน %d · เล่นไป %d รอบ", st.totalWaves or 0, st.maxDiff or 0, st.runs or 0), TextColor3 = C.gold, Font = Kit.BODY })
end

-- PETS
local petSel = { uid = nil, fuse = {} }
screens.Pets = function(holder)
	local prof = state.profile
	if not prof then return end
	if state.resetPets then
		state.resetPets = false
		petSel.uid = nil
		petSel.fuseMode = false
		petSel.fuse = {}
	end
	local p = Kit.panel(holder, UDim2.fromOffset(900, 620), UDim2.fromScale(0.55, 0.53), "สัตว์เลี้ยง", { close = closeBtn() })
	-- eggs
	local eggs = { { "Basic", "cyan" }, { "Shiny", "pink" }, { "Star", "gold" } }
	for i, e in ipairs(eggs) do
		local egg = Pets.Eggs[e[1]]
		local odds = {}
		for _, o in ipairs(egg.odds) do table.insert(odds, "ขั้น " .. o[1] .. " " .. o[2] .. "%") end
		local box = new("Frame", { Size = UDim2.fromOffset(270, 110), Position = UDim2.fromOffset(20 + (i - 1) * 290, 40), BackgroundColor3 = C.bg, BackgroundTransparency = 0.25, Parent = p })
		Kit.corner(box, 12)
		Kit.text(box, { Size = UDim2.new(0.55, -8, 0, 24), Position = UDim2.fromOffset(8, 4), Text = "🥚 " .. egg.name, TextXAlignment = Enum.TextXAlignment.Left })
		if egg.pity then
			local left = egg.pity.hard - ((prof.pity or {})[e[1]] or 0)
			Kit.text(box, { Size = UDim2.new(0.45, -8, 0, 22), Position = UDim2.new(0.55, 0, 0, 5), Text = "การันตีขั้น " .. Pets.jackpotTier(e[1]) .. "+ ใน " .. left .. " ครั้ง", TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.gold, Font = Kit.BODY, Stroke = false })
		end
		Kit.text(box, { Size = UDim2.new(1, -16, 0, 40), Position = UDim2.fromOffset(8, 28), Text = "โอกาส: " .. table.concat(odds, ", "), TextWrapped = true, Font = Kit.BODY, TextColor3 = C.dim, Stroke = false })
		local label = egg.currency == "Coins" and ("เปิด " .. egg.price) or ("เปิด R$" .. Meta.Products.StarEgg.robux)
		if egg.currency == "Coins" then
			-- multi-hatch x10 / x100
			for k, n in ipairs({ 10, 100 }) do
				Kit.button(box, "x" .. n, k == 1 and "cyan" or "gold", UDim2.new(0.26, -6, 0, 34), UDim2.new(0.48 + (k - 1) * 0.26, 0, 1, -40), function()
					local ok, res = req("pet", { action = "hatchMany", value = { egg = e[1], n = n } })
					if ok and res then
						Sounds.play("fuse")
						task.spawn(revealPet, res.tier, nil, res.form)
					end
				end)
			end
		end
		local b = Kit.button(box, label, e[2], egg.currency == "Coins" and UDim2.new(0.48, -8, 0, 34) or UDim2.new(1, -16, 0, 34), UDim2.new(0, 8, 1, -40), function()
			if egg.currency == "Coins" then
				local ok, res = req("pet", { action = "hatch", value = e[1] })
				if ok and res then task.spawn(revealPet, res.tier, nil, res.form) end
			else
				req("buy", "StarEgg")
			end
		end)
		if egg.currency == "Robux" and not prof.paidRandom then b.Visible = false end
	end
	-- toolbar: search, sort, family filter, favourites only
	local bar = new("Frame", { Size = UDim2.new(0, 560, 0, 34), Position = UDim2.fromOffset(20, 160), BackgroundTransparency = 1, Parent = p })
	local search = new("TextBox", { Size = UDim2.fromOffset(150, 34), PlaceholderText = "🔍 ค้นหาชื่อ/ขั้น", Text = petSel.query or "", ClearTextOnFocus = false, Font = Kit.BODY, TextScaled = true, BackgroundColor3 = C.panel, TextColor3 = C.text, PlaceholderColor3 = C.dim, Parent = bar })
	Kit.corner(search, 8)
	new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), Parent = search })
	search.FocusLost:Connect(function()
		if search.Text ~= (petSel.query or "") then petSel.query = search.Text petSel.scroll = Vector2.zero refreshScreen() end
	end)
	local SORTS = { { "rare", "เรียง: แรร์ ▼" }, { "level", "เรียง: เลเวล ▼" }, { "new", "เรียง: ใหม่สุด" } }
	local sortI = 1
	for i, s in ipairs(SORTS) do if s[1] == (petSel.sort or "rare") then sortI = i end end
	Kit.button(bar, SORTS[sortI][2], "cyan", UDim2.fromOffset(140, 34), UDim2.fromOffset(156, 0), function()
		petSel.sort = SORTS[sortI % #SORTS + 1][1]
		refreshScreen()
	end)
	local FAMS = { "all", "ghost", "hamster", "animal" }
	local famI = table.find(FAMS, petSel.family or "all") or 1
	local fi = Pets.FormInfo[FAMS[famI]]
	Kit.button(bar, fi and (fi.icon .. " " .. fi.label) or "ทุกสาย", "pink", UDim2.fromOffset(140, 34), UDim2.fromOffset(302, 0), function()
		petSel.family = FAMS[famI % #FAMS + 1]
		refreshScreen()
	end)
	Kit.button(bar, petSel.favOnly and "🌟 ติดดาว ✓" or "🌟 ติดดาว", petSel.favOnly and "gold" or "dark", UDim2.fromOffset(112, 34), UDim2.fromOffset(448, 0), function()
		petSel.favOnly = not petSel.favOnly
		refreshScreen()
	end)
	-- filter + sort (favourites always first)
	local q = string.lower(petSel.query or "")
	local list = {}
	for _, pet in ipairs(prof.pets) do
		local name = string.lower(Pets.nameOf(pet.tier, pet.form))
		local okQ = q == "" or string.find(name, q, 1, true) or tostring(pet.tier) == q or string.find(string.lower(Pets.FormInfo[pet.form].label), q, 1, true)
		local okF = (petSel.family or "all") == "all" or pet.form == petSel.family
		local okFav = not petSel.favOnly or pet.fav
		if okQ and okF and okFav then table.insert(list, pet) end
	end
	local mode = petSel.sort or "rare"
	table.sort(list, function(a, b)
		if (a.fav and 1 or 0) ~= (b.fav and 1 or 0) then return a.fav == true end
		if mode == "level" then
			if a.level ~= b.level then return a.level > b.level end
			if a.tier ~= b.tier then return a.tier > b.tier end
		elseif mode == "new" then
			if (a.got or 0) ~= (b.got or 0) then return (a.got or 0) > (b.got or 0) end
		end
		if a.tier ~= b.tier then return a.tier > b.tier end
		if (a.stars or 0) ~= (b.stars or 0) then return (a.stars or 0) > (b.stars or 0) end
		if a.level ~= b.level then return a.level > b.level end
		return a.uid < b.uid
	end)
	-- pet grid
	local grid = new("ScrollingFrame", { Size = UDim2.new(0, 560, 1, -220), Position = UDim2.fromOffset(20, 200), BackgroundColor3 = C.bg, BackgroundTransparency = 0.4, ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = p })
	-- keep the scroll position when the screen redraws (selecting a pet used to jump back to the top)
	local keep = petSel.scroll or Vector2.zero
	task.defer(function()
		if grid.Parent then grid.CanvasPosition = keep end
		grid:GetPropertyChangedSignal("CanvasPosition"):Connect(function() petSel.scroll = grid.CanvasPosition end)
	end)
	Kit.corner(grid, 12)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(128, 150), CellPadding = UDim2.fromOffset(8, 8), Parent = grid })
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), Parent = grid })
	if #list == 0 then
		Kit.text(grid, { Size = UDim2.new(1, -20, 0, 40), Text = "ไม่เจอสัตว์เลี้ยงที่ตรงกับตัวกรอง", TextColor3 = C.dim, Font = Kit.BODY })
	end
	for i, pet in ipairs(list) do
		if i > 80 then break end
		local spec = Pets.spec(pet.tier, pet.form)
		local selected = petSel.uid == pet.uid or table.find(petSel.fuse, pet.uid)
		local cell = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = selected and C.panel2 or C.panel, Parent = grid })
		Kit.corner(cell, 12)
		local tierColor = Rarity.Tiers[math.clamp(math.ceil(pet.tier / 8), 1, 4)].color
		new("UIStroke", { Color = prof.petEquipped == pet.uid and C.gold or tierColor, Thickness = prof.petEquipped == pet.uid and 3 or 1.5, Parent = cell })
		local model = PetBuilder.build(spec, nil)
		Kit.viewport(cell, model, UDim2.new(1, 0, 0, 100), UDim2.new(), false)
		Kit.text(cell, { Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(4, 100), Text = Pets.FormInfo[spec.form].icon .. " " .. spec.name })
		if prof.pen and table.find(prof.pen.pets, pet.uid) then
			Kit.text(cell, { Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -30, 0, 2), Text = "🏠", Stroke = false, ZIndex = 3 })
		end
		-- favourite toggle (top-left)
		local favBtn = new("TextButton", { Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(2, 2), BackgroundTransparency = 1, Text = pet.fav and "🌟" or "☆", TextScaled = true, Font = Kit.FONT, TextColor3 = pet.fav and C.gold or C.dim, ZIndex = 4, Parent = cell })
		favBtn.MouseButton1Click:Connect(function()
			req("pet", { action = "fav", value = pet.uid })
		end)
		Kit.text(cell, { Size = UDim2.new(1, -8, 0, 18), Position = UDim2.fromOffset(4, 122), Text = "ขั้น " .. pet.tier .. " · Lv." .. pet.level .. ((pet.stars or 0) > 0 and (" " .. string.rep("★", pet.stars)) or ""), TextColor3 = (pet.stars or 0) > 0 and C.gold or tierColor, Font = Kit.BODY })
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
		Kit.button(det, "รวมร่าง ★", "gold", UDim2.new(1, -16, 0, 44), UDim2.fromOffset(8, 80), function()
			local ok = req("pet", { action = "fuse", value = petSel.fuse })
			if ok then petSel.fuse = {} petSel.fuseMode = false end
		end)
		Kit.button(det, "ยกเลิก", "dark", UDim2.new(1, -16, 0, 40), UDim2.fromOffset(8, 132), function() petSel.fuseMode = false petSel.fuse = {} refreshScreen() end)
		return
	end
	if not sel then
		local penInfo = prof.pen or { pets = {}, slots = 3, max = 6 }
		Kit.text(det, { Size = UDim2.new(1, -16, 0, 60), Position = UDim2.fromOffset(8, 10), Text = "🏠 คอก " .. #penInfo.pets .. "/" .. penInfo.slots .. " ตัว · ได้ XP " .. (penInfo.xpPerMin or 6) .. "/นาที แม้ออฟไลน์ (สูงสุด 8 ชม.)", TextWrapped = true, TextColor3 = C.gold })
		if penInfo.nextPrice then
			Kit.button(det, "ปลดช่องคอก (" .. penInfo.nextPrice .. " เหรียญ)", "cyan", UDim2.new(1, -16, 0, 40), UDim2.new(0, 8, 1, -50), function() req("pen", { action = "buySlot" }) end)
		end
		Kit.button(det, "โหมดรวมร่าง (3→1)", "pink", UDim2.new(1, -16, 0, 44), UDim2.fromOffset(8, 80), function() petSel.fuseMode = true refreshScreen() end)
		local auto = Kit.button(det, "✨ รวมร่างอัตโนมัติ", "gold", UDim2.new(1, -16, 0, 44), UDim2.fromOffset(8, 132), function()
			local ok, res = req("pet", { action = "fuseAll" })
			if ok and res and res.best then
				Sounds.play("fuse")
				task.spawn(revealPet, res.best)
			end
		end)
		FX.shine(auto, 2.5)
		Kit.text(det, { Size = UDim2.new(1, -16, 0, 60), Position = UDim2.fromOffset(8, 182), Text = "รวมทุกชุดที่มีครบ 3 ตัวขั้นเดียวกัน ไล่จนรวมต่อไม่ได้ (ตัวที่ใส่อยู่และตัวติดดาว 🌟 จะไม่ถูกรวม)", TextWrapped = true, Font = Kit.BODY, TextColor3 = C.dim, Stroke = false })
		return
	end
	local spec = Pets.spec(sel.tier, sel.form)
	Kit.viewport(det, PetBuilder.build(spec, nil), UDim2.new(1, 0, 0, 120), UDim2.new(), true)
	Kit.text(det, { Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 118), Text = spec.name .. " (ขั้น " .. sel.tier .. "/" .. Pets.COUNT .. ")" })
	Kit.text(det, { Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(8, 100), Text = Pets.FormInfo[spec.form].icon .. " " .. Pets.FormInfo[spec.form].label, TextColor3 = Pets.FormInfo[spec.form].color, Font = Kit.BODY, ZIndex = 5 })
	Kit.text(det, { Size = UDim2.new(1, -16, 0, 36), Position = UDim2.fromOffset(8, 144), Text = "Lv." .. sel.level .. "  พลัง " .. math.floor(Pets.power(sel.tier, sel.level, sel.stars)) .. ((sel.stars or 0) > 0 and ("  " .. string.rep("★", sel.stars)) or "") .. "\nสกิล: " .. (spec.skill and (spec.skill.name .. " - " .. spec.skill.desc) or "-"), TextWrapped = true, Font = Kit.BODY, TextColor3 = C.dim, Stroke = false })
	local y = 186
	local function row(text, style, cb)
		Kit.button(det, text, style, UDim2.new(1, -16, 0, 34), UDim2.fromOffset(8, y), cb)
		y += 40
	end
	row(prof.petEquipped == sel.uid and "ใส่อยู่ ✓" or "ใส่ตัวนี้", "cyan", function() req("pet", { action = "equip", value = sel.uid }) end)
	row("ให้อาหาร (" .. sel.feedCost .. " เหรียญ)", "green", function() req("pet", { action = "feed", value = sel.uid }) end)
	local penInfo = prof.pen or { pets = {}, slots = 3 }
	local inPen = table.find(penInfo.pets, sel.uid) ~= nil
	row(inPen and "🏠 เอาออกจากคอก" or ("🏠 ปล่อยเข้าคอก (" .. #penInfo.pets .. "/" .. penInfo.slots .. ")"), inPen and "dark" or "gold", function()
		if req("pen", { action = inPen and "remove" or "add", value = sel.uid }) then Sounds.play("buy") end
	end)
	row("✨ รวมร่างอัตโนมัติ", "gold", function()
		local ok, res = req("pet", { action = "fuseAll" })
		if ok and res and res.best then
			Sounds.play("fuse")
			task.spawn(revealPet, res.best)
		end
	end)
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
	local p = Kit.panel(holder, UDim2.fromOffset(860, 660), UDim2.fromScale(0.55, 0.54), "อัปไอดี (ยิ่งเล่นยิ่งเก่ง)", { close = closeBtn() })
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
	-- seed magnet: radius and pull speed upgrade separately with coins; AutoMagnet pass pulls the whole map
	Kit.text(p, { Size = UDim2.new(1, -40, 0, 24), Position = UDim2.fromOffset(20, 488), Text = "🧲 แม่เหล็กดูดเมล็ด (ใช้เหรียญ ใช้ได้ทุกโปรไฟล์)", TextColor3 = C.cyan, TextXAlignment = Enum.TextXAlignment.Left })
	local mg = prof.magnet or { range = 0, speed = 0 }
	for i, which in ipairs({ "range", "speed" }) do
		local cfg = Meta.Magnet[which]
		local lvl = mg[which] or 0
		local box = new("Frame", { Size = UDim2.fromOffset(265, 82), Position = UDim2.fromOffset(20 + (i - 1) * 275, 516), BackgroundColor3 = C.bg, BackgroundTransparency = 0.25, Parent = p })
		Kit.corner(box, 12)
		local now = which == "range" and string.format("%d ช่อง", Meta.magnetRange(lvl)) or string.format("x%.2f", Meta.magnetSpeed(lvl) / Meta.Magnet.speed.base)
		Kit.text(box, { Size = UDim2.new(1, -110, 0, 26), Position = UDim2.fromOffset(10, 6), Text = cfg.icon .. " " .. cfg.name .. " Lv." .. lvl, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.gold })
		Kit.text(box, { Size = UDim2.new(1, -110, 0, 20), Position = UDim2.fromOffset(10, 34), Text = "ตอนนี้ " .. now, TextXAlignment = Enum.TextXAlignment.Left, Font = Kit.BODY, TextColor3 = C.dim, Stroke = false })
		local barBg = new("Frame", { Size = UDim2.new(1, -120, 0, 8), Position = UDim2.fromOffset(10, 62), BackgroundColor3 = Color3.fromRGB(50, 30, 80), Parent = box })
		Kit.corner(barBg, 4)
		local bar = new("Frame", { Size = UDim2.fromScale(lvl / cfg.max, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = barBg })
		Kit.corner(bar, 4)
		Kit.gradient(bar, C.cyan, C.gold, 0)
		local full = lvl >= cfg.max
		Kit.button(box, full and "เต็ม" or ("🪙" .. Meta.magnetCost(lvl)), full and "dark" or "gold", UDim2.fromOffset(98, 52), UDim2.new(1, -104, 0, 15), function()
			if not full then req("magnet", which) end
		end)
	end
	do
		local box = new("Frame", { Size = UDim2.fromOffset(265, 82), Position = UDim2.fromOffset(570, 516), BackgroundColor3 = Color3.new(1, 1, 1), Parent = p })
		Kit.corner(box, 12)
		Kit.gradient(box, Color3.fromRGB(255, 120, 200), Color3.fromRGB(120, 200, 255), 0)
		Kit.text(box, { Size = UDim2.new(1, -110, 0, 26), Position = UDim2.fromOffset(10, 6), Text = "🌈 แม่เหล็กออโต้", TextXAlignment = Enum.TextXAlignment.Left })
		Kit.text(box, { Size = UDim2.new(1, -110, 0, 40), Position = UDim2.fromOffset(10, 34), Text = "ดูดเมล็ดทั้งสนามตลอด ซื้อครั้งเดียวใช้ได้ถาวร", TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Font = Kit.BODY, Stroke = false })
		if prof.autoMagnet then
			Kit.button(box, "มีแล้ว ✓", "dark", UDim2.fromOffset(98, 52), UDim2.new(1, -104, 0, 15), function() end)
		else
			Kit.button(box, "R$" .. Meta.Products.AutoMagnet.robux, "gold", UDim2.fromOffset(98, 52), UDim2.new(1, -104, 0, 15), function() req("buy", "AutoMagnet") end)
		end
	end
	Kit.button(p, "รีเซ็ตแต้ม (500 เหรียญ)", "red", UDim2.fromOffset(240, 36), UDim2.new(1, -260, 1, -50), function() req("resetTalents") end)
end


-- COLLECTION: 32 tiers x 3 families; collected pets show in 3D, missing ones as dark silhouettes
local collSel = { form = "ghost" }
screens.Collection = function(holder)
	local prof = state.profile
	if not prof then return end
	local col = prof.collection or {}
	local total = 0
	for _ in pairs(col) do total += 1 end
	local done = Pets.completedTiers(col)
	local p = Kit.panel(holder, UDim2.fromOffset(960, 640), UDim2.fromScale(0.56, 0.53), "คอลเลกชั่นสัตว์เลี้ยง", { close = closeBtn() })
	Kit.text(p, { Size = UDim2.new(1, -40, 0, 26), Position = UDim2.fromOffset(20, 40), Text = string.format("สะสมแล้ว %d / %d ตัว  ·  ครบ 3 สายแล้ว %d ขั้น → พลังสัตว์เลี้ยง +%d%%", total, Pets.COLLECTION_SIZE, done, done * Pets.COLLECTION_TIER_BONUS), TextColor3 = C.gold })
	local barBg = new("Frame", { Size = UDim2.new(1, -40, 0, 10), Position = UDim2.fromOffset(20, 70), BackgroundColor3 = Color3.fromRGB(50, 30, 80), Parent = p })
	Kit.corner(barBg, 5)
	local bar = new("Frame", { Size = UDim2.fromScale(total / Pets.COLLECTION_SIZE, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = barBg })
	Kit.corner(bar, 5)
	Kit.gradient(bar, C.cyan, C.gold, 0)
	for i, form in ipairs(Pets.FORMS) do
		local fi = Pets.FormInfo[form]
		local n = 0
		for t = 1, Pets.COUNT do if col[Pets.collectKey(t, form)] then n += 1 end end
		Kit.button(p, string.format("%s %s %d/%d", fi.icon, fi.label, n, Pets.COUNT), collSel.form == form and "gold" or "dark", UDim2.fromOffset(290, 40), UDim2.fromOffset(20 + (i - 1) * 306, 88), function()
			collSel.form = form
			refreshScreen()
		end)
	end
	local grid = new("ScrollingFrame", { Size = UDim2.new(1, -40, 1, -150), Position = UDim2.fromOffset(20, 138), BackgroundColor3 = C.bg, BackgroundTransparency = 0.3, BorderSizePixel = 0, ScrollBarThickness = 8, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = p })
	Kit.corner(grid, 12)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(104, 118), CellPadding = UDim2.fromOffset(8, 8), Parent = grid })
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), Parent = grid })
	for t = 1, Pets.COUNT do
		local spec = Pets.spec(t, collSel.form)
		local have = col[Pets.collectKey(t, collSel.form)] ~= nil
		local tierColor = Rarity.Tiers[math.clamp(math.ceil(t / 8), 1, 4)].color
		local cell = new("Frame", { BackgroundColor3 = have and C.panel2 or C.panel, Parent = grid })
		Kit.corner(cell, 12)
		new("UIStroke", { Color = have and tierColor or Color3.fromRGB(70, 50, 100), Thickness = have and 2 or 1, Parent = cell })
		local vp = Kit.viewport(cell, PetBuilder.build(spec, nil), UDim2.new(1, 0, 0, 84), UDim2.new(), false)
		if not have then
			vp.ImageColor3 = Color3.new(0, 0, 0)
			vp.ImageTransparency = 0.25
			Kit.text(cell, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 22), Text = "?", TextColor3 = C.dim })
		end
		Kit.text(cell, { Size = UDim2.new(1, -6, 0, 18), Position = UDim2.fromOffset(3, 84), Text = have and spec.name or "???", Font = Kit.BODY, TextColor3 = have and C.text or C.dim, Stroke = false })
		Kit.text(cell, { Size = UDim2.new(1, -6, 0, 14), Position = UDim2.fromOffset(3, 101), Text = "ขั้น " .. t, Font = Kit.BODY, TextColor3 = tierColor, Stroke = false })
	end
end

-- HAMSTER PASS: season track, free row + premium row
local function hpassRewardView(cell, r)
	if r.pet then
		Kit.viewport(cell, PetBuilder.build(Pets.spec(r.pet.tier, r.pet.form), nil), UDim2.new(1, 0, 0, 80), UDim2.fromOffset(0, 4), false)
		return Pets.nameOf(r.pet.tier, r.pet.form) .. ((r.pet.stars or 0) > 0 and (" " .. string.rep("★", r.pet.stars)) or "")
	end
	local icon, label
	if r.coins then icon, label = "💰", Num.short(r.coins) .. " เหรียญ"
	elseif r.egg then icon, label = "🥚", (Pets.Eggs[r.egg] and Pets.Eggs[r.egg].name or r.egg)
	elseif r.map then icon, label = "🗺", "แมพ " .. ((Meta.MapById[r.map] and Meta.MapById[r.map].th) or r.map) end
	Kit.text(cell, { Size = UDim2.new(1, 0, 0, 64), Position = UDim2.fromOffset(0, 12), Text = icon or "?", Stroke = false })
	return label or ""
end
local hpassScrolled
screens.HamsterPass = function(holder)
	local prof = state.profile
	if not (prof and prof.hpass) then return end
	local hp = prof.hpass
	local cfg = Meta.HamsterPass
	local p = Kit.panel(holder, UDim2.fromOffset(1100, 600), UDim2.fromScale(0.56, 0.53), "🐹 Hamster Pass", { close = closeBtn() })
	Kit.text(p, { Size = UDim2.new(0.6, 0, 0, 30), Position = UDim2.fromOffset(20, 40), Text = string.format("ขั้น %d / %d  ·  ซีซั่น %s  ·  เหลือ %d วัน", hp.level, cfg.TIERS, hp.season, hp.daysLeft), TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Left })
	local into = hp.xp - hp.level * cfg.XP_PER_TIER
	local barBg = new("Frame", { Size = UDim2.new(0.6, 0, 0, 14), Position = UDim2.fromOffset(20, 76), BackgroundColor3 = Color3.fromRGB(50, 30, 80), Parent = p })
	Kit.corner(barBg, 7)
	local bar = new("Frame", { Size = UDim2.fromScale(hp.level >= cfg.TIERS and 1 or into / cfg.XP_PER_TIER, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = barBg })
	Kit.corner(bar, 7)
	Kit.gradient(bar, C.pink, C.gold, 0)
	Kit.text(p, { Size = UDim2.new(0.6, 0, 0, 20), Position = UDim2.fromOffset(20, 94), Text = hp.level >= cfg.TIERS and "ครบทุกขั้นแล้ว! 🎉" or string.format("XP %d / %d  ·  เล่นรอบไหนก็ได้ ยิ่งไปไกลยิ่งได้เยอะ", into, cfg.XP_PER_TIER), Font = Kit.BODY, TextColor3 = C.dim, Stroke = false, TextXAlignment = Enum.TextXAlignment.Left })
	Kit.button(p, "🎁 รับทั้งหมด", "green", UDim2.fromOffset(180, 50), UDim2.new(1, -420, 0, 46), function()
		local ok, msg, res = req("hpass", { action = "all" })
		if ok then Sounds.play("reveal") FX.flash(C.gold, 0.2) end
	end)
	if hp.premium then
		Kit.button(p, "พรีเมียม ✓", "dark", UDim2.fromOffset(210, 50), UDim2.new(1, -230, 0, 46), function() end)
	else
		local b = Kit.button(p, "👑 ปลดพรีเมียม R$" .. Meta.Products.HamsterPass.robux, "gold", UDim2.fromOffset(210, 50), UDim2.new(1, -230, 0, 46), function() req("buy", "HamsterPass") end)
		FX.shine(b, 2.5)
	end
	-- odds for the eggs in the track (premium is bought with Robux, so its random rewards show odds up front)
	local function oddsText(eggId)
		local parts = {}
		for _, o in ipairs(Pets.Eggs[eggId].odds) do table.insert(parts, "ขั้น " .. o[1] .. " " .. o[2] .. "%") end
		return Pets.Eggs[eggId].name .. ": " .. table.concat(parts, ", ")
	end
	Kit.text(p, { Size = UDim2.new(1, -40, 0, 40), Position = UDim2.new(0, 20, 1, -54), Text = "🥚 โอกาสในไข่ (สุ่มสายภูตผี/แฮมสเตอร์/สัตว์ป่า เท่ากัน)  " .. oddsText("Basic") .. "  |  " .. oddsText("Shiny") .. "  |  " .. oddsText("Star"), TextWrapped = true, Font = Kit.BODY, TextColor3 = C.dim, Stroke = false, TextXAlignment = Enum.TextXAlignment.Left })
	-- row labels
	local rows = { { "ฟรี", C.cyan, 160 }, { "พรีเมียม 👑", C.gold, 340 } }
	for _, r in ipairs(rows) do
		local lab = new("Frame", { Size = UDim2.fromOffset(90, 160), Position = UDim2.fromOffset(20, r[3]), BackgroundColor3 = C.bg, BackgroundTransparency = 0.2, Parent = p })
		Kit.corner(lab, 12)
		new("UIStroke", { Color = r[2], Thickness = 2, Parent = lab })
		Kit.text(lab, { Size = UDim2.new(1, -10, 0, 60), Position = UDim2.new(0, 5, 0.5, -30), Text = r[1], TextColor3 = r[2], TextWrapped = true })
	end
	local track = new("ScrollingFrame", { Size = UDim2.new(1, -140, 0, 410), Position = UDim2.fromOffset(120, 124), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = UDim2.fromOffset(cfg.TIERS * 122 + 10, 0), Parent = p })
	for t = 1, cfg.TIERS do
		local x = (t - 1) * 122
		local unlocked = t <= hp.level
		Kit.text(track, { Size = UDim2.fromOffset(112, 26), Position = UDim2.fromOffset(x, 4), Text = (unlocked and "✓ " or "") .. "ขั้น " .. t, TextColor3 = unlocked and C.gold or C.dim })
		for ri, track_ in ipairs({ "free", "prem" }) do
			local r = cfg.rewards[t][track_]
			local claimed = (track_ == "prem" and hp.prem or hp.free)[tostring(t)]
			local canClaim = unlocked and not claimed and (track_ == "free" or hp.premium)
			local cell = new("Frame", { Size = UDim2.fromOffset(112, 160), Position = UDim2.fromOffset(x, 36 + (ri - 1) * 180), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, Parent = track })
			Kit.corner(cell, 12)
			local c1 = track_ == "prem" and Color3.fromRGB(255, 190, 60) or Color3.fromRGB(80, 200, 255)
			Kit.gradient(cell, (canClaim and c1 or c1:Lerp(C.bg, 0.65)), C.bg, 150)
			if canClaim then Kit.glowStroke(cell, 3, c1, Color3.new(1, 1, 1)) else new("UIStroke", { Color = c1:Lerp(C.bg, 0.4), Thickness = 1.5, Parent = cell }) end
			local label = hpassRewardView(cell, r)
			Kit.text(cell, { Size = UDim2.new(1, -8, 0, 34), Position = UDim2.fromOffset(4, 86), Text = label, TextWrapped = true, Font = Kit.BODY, Stroke = false })
			if claimed then
				local cover = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, ZIndex = 5, Parent = cell })
				Kit.text(cover, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.new(0, 0, 0.5, -20), Text = "รับแล้ว ✓", TextColor3 = C.green, ZIndex = 6 })
			elseif canClaim then
				local btn = Kit.button(cell, "รับ!", track_ == "prem" and "gold" or "cyan", UDim2.new(1, -12, 0, 32), UDim2.new(0, 6, 1, -38), function()
					local ok = req("hpass", { tier = t, track = track_ })
					if ok then Sounds.play("reveal") end
				end)
				FX.bob(btn, 2)
			elseif track_ == "prem" and not hp.premium then
				Kit.text(cell, { Size = UDim2.new(1, 0, 0, 28), Position = UDim2.new(0, 0, 1, -34), Text = "🔒 พรีเมียม", TextColor3 = C.gold, Font = Kit.BODY, Stroke = false })
			else
				Kit.text(cell, { Size = UDim2.new(1, 0, 0, 28), Position = UDim2.new(0, 0, 1, -34), Text = "🔒 ขั้น " .. t, TextColor3 = C.dim, Font = Kit.BODY, Stroke = false })
			end
		end
	end
	-- jump to the first unclaimed / current tier
	local focus = math.max(1, math.min(hp.level, cfg.TIERS))
	task.defer(function()
		if track.Parent then track.CanvasPosition = Vector2.new(math.max(0, (focus - 3) * 122), 0) end
	end)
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
		Kit.gradient(prev, m.accent:Lerp(Color3.new(1, 1, 1), 0.2), m.floor:Lerp(m.accent, 0.35), 135)
		Kit.text(prev, { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Text = m.icon or "🗺", Stroke = false, ZIndex = 3 })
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

-- MAP CARD: the Map Gallery popup (walk into a dome's ring in Acorn Hollow). Collectible-card look (Pie's pick B):
-- frame colour by price tier, a Preview viewport (mini map + that map's monsters, press Preview to play it),
-- coin multiplier, monster set + signature boss, skip / buy with coins / Robux, arrows to flip through maps.
local CARD_TIERS = {
	{ max = 0, name = "ฟรี", c1 = Color3.fromRGB(176, 124, 76), c2 = Color3.fromRGB(116, 76, 44) },
	{ max = 3500, name = "ระดับเงิน", c1 = Color3.fromRGB(224, 230, 238), c2 = Color3.fromRGB(140, 150, 166) },
	{ max = 9000, name = "ระดับทอง", c1 = Color3.fromRGB(255, 206, 96), c2 = Color3.fromRGB(196, 124, 42) },
	{ max = math.huge, name = "ระดับรุ้ง", rainbow = true },
}
local function cardTier(price)
	for _, t in ipairs(CARD_TIERS) do if price <= t.max then return t end end
	return CARD_TIERS[#CARD_TIERS]
end
local function placeOnGround(model, cf)
	model:PivotTo(cf)
	local bcf, size = model:GetBoundingBox()
	model:PivotTo(model:GetPivot() + Vector3.new(0, cf.Position.Y - (bcf.Position.Y - size.Y / 2), 0))
end

screens.MapCard = function(holder)
	local prof = state.profile
	local idx = 1
	for i, mm in ipairs(Meta.Maps) do if mm.id == state.mapCardId then idx = i end end
	local m = Meta.Maps[idx]
	if not (prof and m) then return end
	local owned = m.price <= 0 or (prof.maps and prof.maps[m.id])
	local tier = cardTier(m.price)
	local RS = game:GetService("RunService")

	local card = new("Frame", { Size = UDim2.fromOffset(640, 560), Position = UDim2.fromScale(0.5, 0.53), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), Parent = holder })
	Kit.corner(card, 24)
	if tier.rainbow then
		new("UIGradient", { Rotation = 35, Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 170)), ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 214, 96)),
			ColorSequenceKeypoint.new(0.7, Color3.fromRGB(120, 220, 200)), ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 130, 255)) }), Parent = card })
	else
		Kit.gradient(card, tier.c1, tier.c2, 90)
	end
	new("UIStroke", { Color = Color3.fromRGB(58, 36, 20), Thickness = 5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = card })
	local inner = new("Frame", { Size = UDim2.new(1, -16, 1, -16), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = C.cream, Parent = card })
	Kit.corner(inner, 18)
	local close = closeBtn()
	local x = Kit.button(card, "X", "red", UDim2.fromOffset(48, 48), UDim2.new(1, 16, 0, -16), close)
	x.AnchorPoint = Vector2.new(1, 0)
	x.ZIndex = 8

	-- arrows: flip through the other maps without walking
	local function flip(d)
		state.mapCardId = Meta.Maps[(idx - 1 + d) % #Meta.Maps + 1].id
		refreshScreen()
	end
	local prevB = Kit.button(holder, "<", "dark", UDim2.fromOffset(56, 56), UDim2.new(0.5, -380, 0.53, -28), function() flip(-1) end)
	local nextB = Kit.button(holder, ">", "dark", UDim2.fromOffset(56, 56), UDim2.new(0.5, 324, 0.53, -28), function() flip(1) end)

	---------------------------------------------------------------- preview
	local vp = new("ViewportFrame", { Size = UDim2.new(1, -16, 0, 250), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = m.sky, LightColor = Color3.fromRGB(255, 244, 226), LightDirection = Vector3.new(-0.4, -1, -0.3), Ambient = Color3.fromRGB(170, 160, 150), Parent = inner })
	Kit.corner(vp, 14)
	new("UIStroke", { Color = Color3.fromRGB(96, 64, 40), Thickness = 3, Parent = vp })
	local cam = new("Camera", { FieldOfView = 40, Parent = vp })
	vp.CurrentCamera = cam
	local world = new("Model", { Parent = vp })
	local ground = new("Part", { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 46, 46), CFrame = CFrame.new(0, -0.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = m.floor, Anchored = true, Parent = world })
	new("Part", { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 48, 48), CFrame = CFrame.new(0, -0.55, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = m.accent, Anchored = true, Parent = world })
	local minis = ReplicatedStorage:FindFirstChild("GalleryMinis")
	local miniSrc = minis and minis:FindFirstChild(m.id)
	if miniSrc then
		local mini = miniSrc:Clone()
		mini:SetAttribute("Spin", nil)
		local ext = mini:GetExtentsSize()
		mini:ScaleTo(mini:GetScale() * math.min(27 / math.max(ext.X, ext.Z, 0.1), 18 / math.max(ext.Y, 0.1)))
		placeOnGround(mini, CFrame.new(0, 0, 0))
		mini.Parent = world
	end
	local mons = {} -- { model, base CFrame, angle, boss }
	local playing, angle = false, 0.6
	local function placeCam()
		local dist = playing and 40 or 44
		cam.CFrame = CFrame.lookAt(Vector3.new(math.sin(angle) * dist, 17, -math.cos(angle) * dist), Vector3.new(0, 3.5, 0))
	end
	placeCam()
	new("TextLabel", { Size = UDim2.fromOffset(96, 26), Position = UDim2.fromOffset(10, 10), BackgroundColor3 = C.ink, Text = "PREVIEW", Font = Kit.FONT, TextSize = 16, TextColor3 = C.cream, ZIndex = 3, Parent = vp }, { new("UICorner", { CornerRadius = UDim.new(0, 8) }) })
	local tierTag = new("TextLabel", { Size = UDim2.fromOffset(110, 26), Position = UDim2.new(1, -10, 0, 10), AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = tier.c1 or Color3.fromRGB(255, 214, 96), Text = tier.name, Font = Kit.BODY, TextSize = 16, TextColor3 = C.ink, ZIndex = 3, Parent = vp }, { new("UICorner", { CornerRadius = UDim.new(0, 8) }) })
	local playBtn
	playBtn = Kit.button(vp, "▶ Preview", "gold", UDim2.fromOffset(170, 50), UDim2.new(0.5, -85, 1, -62), function()
		if playing then return end
		playing = true
		playBtn.Visible = false
		task.delay(9, function()
			playing = false
			if playBtn.Parent then playBtn.Visible = true end
		end)
		Sounds.play("reveal")
	end)
	playBtn.ZIndex = 4

	-- monsters: built by the server on first request (ReplicatedStorage.GalleryMons.<MapId>)
	local monRow
	task.spawn(function()
		req("galleryMons", m.id)
		local root = ReplicatedStorage:WaitForChild("GalleryMons", 5)
		local f = root and root:WaitForChild(m.id, 5)
		if not (f and vp.Parent) then return end
		local list = f:GetChildren()
		table.sort(list, function(a, b) return a.Name < b.Name end)
		local nMons = 0
		for _, src in ipairs(list) do if not src:GetAttribute("Boss") then nMons += 1 end end
		local k = 0
		for _, src in ipairs(list) do
			local mdl = src:Clone()
			local boss = mdl:GetAttribute("Boss")
			if boss then
				mdl:ScaleTo(1.8)
				placeOnGround(mdl, CFrame.lookAt(Vector3.new(0, 0, -15), Vector3.new(0, 0, -40)))
				table.insert(mons, { model = mdl, base = mdl:GetPivot(), boss = true })
			else
				local a = (k / math.max(1, nMons)) * math.pi * 2 + 0.4
				k += 1
				local pos = Vector3.new(math.sin(a) * 18, 0, -math.cos(a) * 18)
				placeOnGround(mdl, CFrame.lookAt(pos, Vector3.new(pos.X * 2, 0, pos.Z * 2)))
				table.insert(mons, { model = mdl, base = mdl:GetPivot(), a = a })
			end
			mdl.Parent = world
			if monRow then monRow(src) end
		end
	end)
	local conn
	conn = RS.RenderStepped:Connect(function(dt)
		if not vp.Parent then conn:Disconnect() return end
		angle += dt * (playing and 0.7 or 0.12)
		placeCam()
		local t = os.clock()
		for i, e in ipairs(mons) do
			if e.boss then
				local s = playing and math.abs(math.sin(t * 3)) * 1.2 or 0
				e.model:PivotTo(e.base + Vector3.new(0, s, 0))
			elseif playing then
				e.a += dt * 0.6
				local pos = Vector3.new(math.sin(e.a) * 18, e.base.Position.Y + math.abs(math.sin(t * 9 + i)) * 0.9, -math.cos(e.a) * 18)
				e.model:PivotTo(CFrame.lookAt(pos, pos + Vector3.new(math.cos(e.a), 0, math.sin(e.a))))
			end
		end
	end)

	---------------------------------------------------------------- name banner
	local banner = new("Frame", { Size = UDim2.new(1, 0, 0, 54), Position = UDim2.fromOffset(0, 266), BackgroundColor3 = Color3.fromRGB(107, 69, 38), BorderSizePixel = 0, Parent = inner })
	Kit.text(banner, { Size = UDim2.new(0.55, 0, 0, 34), Position = UDim2.fromOffset(16, 4), Text = m.name, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.cream })
	Kit.text(banner, { Size = UDim2.new(0.55, 0, 0, 16), Position = UDim2.fromOffset(16, 36), Text = m.th, Font = Kit.BODY, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.dim, Stroke = false })
	Kit.text(banner, { Size = UDim2.fromOffset(90, 24), Position = UDim2.new(1, -16, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5), Text = idx .. " / " .. #Meta.Maps, TextColor3 = C.dim, Stroke = false })

	---------------------------------------------------------------- coin multiplier + monster set
	local badge = new("Frame", { Size = UDim2.fromOffset(100, 88), Position = UDim2.fromOffset(12, 330), BackgroundColor3 = C.gold, Parent = inner })
	Kit.corner(badge, 14)
	new("UIStroke", { Color = Color3.fromRGB(150, 100, 40), Thickness = 2, Parent = badge })
	Kit.text(badge, { Size = UDim2.new(1, -8, 0, 44), Position = UDim2.fromOffset(4, 10), Text = "x" .. string.format("%.2f", m.coinMult or 1), TextColor3 = C.ink, Stroke = false })
	Kit.text(badge, { Size = UDim2.new(1, -8, 0, 22), Position = UDim2.fromOffset(4, 56), Text = "เหรียญ", Font = Kit.BODY, TextColor3 = C.ink, Stroke = false })
	local info = Kit.text(inner, { Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(12, 426), Text = m.blurb or "", Font = Kit.BODY, TextColor3 = C.ink, TextXAlignment = Enum.TextXAlignment.Left, Stroke = false })
	local nMon = 0
	monRow = function(src)
		local isBoss = src:GetAttribute("Boss")
		local size = isBoss and 88 or 62
		local xPos = isBoss and 524 or (122 + nMon * 66)
		if not isBoss then nMon += 1 end
		local holderF = new("Frame", { Size = UDim2.fromOffset(size, size), Position = UDim2.fromOffset(xPos, isBoss and 330 or 343), BackgroundColor3 = isBoss and Color3.fromRGB(236, 116, 88) or Color3.fromRGB(241, 223, 192), Parent = inner })
		Kit.corner(holderF, isBoss and 16 or 99)
		local pv = Kit.viewport(holderF, src:Clone(), UDim2.fromScale(1, 1), UDim2.new(), false)
		pv.Ambient, pv.LightColor = Color3.fromRGB(205, 192, 172), Color3.fromRGB(255, 248, 236) -- warm, so fur colours read true
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 3, Parent = holderF })
		hit.MouseButton1Click:Connect(function()
			Sounds.play("click")
			local w = src:GetAttribute("Wave") or 0
			info.Text = isBoss and ("บอสประจำแมพ: " .. src:GetAttribute("DisplayName") .. " (โผล่ 30% ของคลื่นบอส)") or (src:GetAttribute("DisplayName") .. " · มาตั้งแต่ wave " .. w .. " ใส่ชุดของแมพนี้")
		end)
	end

	---------------------------------------------------------------- buttons
	local by = 470
	if owned then
		Kit.button(inner, "ข้าม", "dark", UDim2.fromOffset(130, 58), UDim2.fromOffset(12, by), close)
		if prof.mapSelected == m.id then
			Kit.button(inner, "เลือกอยู่ ✓", "cyan", UDim2.new(1, -166, 0, 58), UDim2.fromOffset(154, by), close)
		else
			Kit.button(inner, "เลือกแมพนี้", "cyan", UDim2.new(1, -166, 0, 58), UDim2.fromOffset(154, by), function() req("selectMap", m.id) end)
		end
	else
		Kit.button(inner, "ข้าม", "dark", UDim2.fromOffset(120, 58), UDim2.fromOffset(12, by), close)
		Kit.button(inner, "ซื้อ " .. Num.short(m.price) .. " เหรียญ", "gold", UDim2.new(1, -312, 0, 58), UDim2.fromOffset(144, by), function()
			local ok = req("buyMap", m.id)
			if ok then Sounds.play("cash") end
		end)
		local prod = m.product and Meta.Products[m.product]
		if prod then Kit.button(inner, "R$ " .. prod.robux, "green", UDim2.fromOffset(150, 58), UDim2.new(1, -162, 0, by), function() req("buy", m.product) end) end
	end

	-- walked away from the dome it was opened at -> close by itself
	local fromId = state.mapCardFrom
	task.spawn(function()
		local lobby = workspace:FindFirstChild("Lobby")
		local g = lobby and lobby:FindFirstChild("MapGallery", true)
		local ex = g and fromId and g:FindFirstChild(fromId)
		local trig = ex and ex:FindFirstChild("Trigger")
		if not trig then return end
		while card.Parent and state.screen == "MapCard" do
			local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if hrp and (hrp.Position - trig.Position).Magnitude > 26 then
				close()
				break
			end
			task.wait(0.5)
		end
	end)
	-- pop in
	local sc = new("UIScale", { Scale = 0.85, Parent = card })
	TweenService:Create(sc, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = 1 }):Play()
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
			local spec = Pets.spec(l.tier, l.form)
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

-- STORE (Robux): hero banner + tabs, every card with its own look
local storeTab = "Sub"
screens.Store = function(holder)
	local prof = state.profile
	local p = Kit.panel(holder, UDim2.fromOffset(960, 600), UDim2.fromScale(0.55, 0.53), nil, { close = closeBtn(), sparkles = 12 })
	-- hero banner
	local hero = new("Frame", { Size = UDim2.new(1, -24, 0, 120), Position = UDim2.fromOffset(12, 12), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, Parent = p })
	Kit.corner(hero, 16)
	Kit.gradient(hero, Color3.fromRGB(70, 46, 84), Color3.fromRGB(34, 24, 46), 90)
	Kit.glowStroke(hero, 2, C.neonPink, C.neonCyan)
	Kit.sparkles(hero, 5, C.cream)
	Kit.text(hero, { Size = UDim2.fromOffset(560, 56), Position = UDim2.fromOffset(24, 12), Text = "✨ SPARK SHOP ✨", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 })
	Kit.text(hero, { Size = UDim2.fromOffset(560, 30), Position = UDim2.fromOffset(24, 70), Text = "ของช่วยผจญภัย สำหรับคนที่อยากสนับสนุนเกม 🌻", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(255, 220, 150), ZIndex = 3 })
	local starter = Meta.Products.StarterPack
	local starterOpen = starter and not (prof and prof.oneTime and prof.oneTime.StarterPack) and (starter.id ~= 0 or game:GetService("RunService"):IsStudio())
	if starterOpen then
		-- cheap first purchase, shown first (top of the shop)
		local sb = Kit.button(hero, "🎉 แพ็กเริ่มต้น R$" .. starter.robux .. "\n4,000 เหรียญ + สัตว์ขั้น 8 · ครั้งเดียว", "green", UDim2.fromOffset(300, 92), UDim2.new(1, -316, 0, 14), function()
			if req("buy", "StarterPack") then FX.burst(FX.centreOf(hero), { C.gold, C.green, C.pink }, 30, 260) Sounds.play("reveal") end
		end)
		sb.ZIndex = 5
		FX.shine(sb, 2)
	else
		local mascot = Kit.text(hero, { Size = UDim2.fromOffset(110, 110), Position = UDim2.new(1, -150, 0, 5), Text = "🎁", Stroke = false, ZIndex = 3 })
		FX.bob(mascot, 8)
	end
	FX.shine(hero, 2.5)
	-- tabs
	local tabs = { { "Sub", "🌈 Spark Pass" }, { "Packs", "🎁 แพ็กแรร์" }, { "Coins", "💰 เหรียญ" }, { "Pets", "🥚 ไข่ดาว" }, { "Passes", "👑 พาส" } }
	for i, tb in ipairs(tabs) do
		local b = Kit.button(p, tb[2], storeTab == tb[1] and "gold" or "dark", UDim2.fromOffset(176, 44), UDim2.fromOffset(20 + (i - 1) * 184, 144), function()
			storeTab = tb[1]
			refreshScreen()
		end)
		if storeTab == tb[1] then FX.punch(b, 0.1) end
	end
	local area = new("Frame", { Size = UDim2.new(1, -40, 1, -214), Position = UDim2.fromOffset(20, 200), BackgroundTransparency = 1, Parent = p })

	-- one big product card
	local function productCard(key, x, w, look)
		local prod = Meta.Products[key]
		local card = new("Frame", { Size = UDim2.new(0, w, 1, -10), Position = UDim2.fromOffset(x, 4), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, Parent = area })
		Kit.corner(card, 18)
		Kit.gradient(card, look.c1, look.c2, 150)
		Kit.glowStroke(card, look.best and 4 or 2, look.stroke or C.gold, Color3.new(1, 1, 1))
		FX.rays(card, look.ray or Color3.new(1, 1, 1), w * 1.6, 1).Position = UDim2.fromScale(0.5, 0.33)
		Kit.sparkles(card, look.best and 8 or 4, Color3.new(1, 1, 1))
		-- the big icon, stacked for bigger packs
		local n = look.stack or 1
		for k = 1, n do
			local ic = Kit.text(card, { Size = UDim2.fromOffset(90, 90), Position = UDim2.new(0.5, (k - (n + 1) / 2) * 34, 0, 26 + math.abs(k - (n + 1) / 2) * 10), AnchorPoint = Vector2.new(0.5, 0), Text = look.icon, Stroke = false, Rotation = (k - (n + 1) / 2) * 12, ZIndex = 3 })
			FX.bob(ic, 3 + k)
		end
		Kit.text(card, { Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(10, 130), Text = look.title or prod.name, TextWrapped = true, ZIndex = 4 })
		Kit.text(card, { Size = UDim2.new(1, -20, 0, 48), Position = UDim2.fromOffset(10, 166), Text = look.desc, TextWrapped = true, Font = Kit.BODY, TextColor3 = Color3.fromRGB(255, 235, 250), Stroke = false, ZIndex = 4 })
		if look.ribbon then
			local rib = new("Frame", { Size = UDim2.fromOffset(170, 30), Position = UDim2.new(1, -52, 0, 18), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 35, BackgroundColor3 = look.ribbonColor or C.red, ZIndex = 6, Parent = card })
			Kit.text(rib, { Size = UDim2.new(1, 0, 1, -6), Position = UDim2.fromOffset(0, 3), Text = look.ribbon, ZIndex = 7 })
		end
		if look.bonus then
			local bon = new("Frame", { Size = UDim2.fromOffset(86, 86), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = C.gold, Rotation = -12, ZIndex = 6, Parent = card })
			Kit.corner(bon, 99)
			new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3, Parent = bon })
			Kit.text(bon, { Size = UDim2.fromScale(0.8, 0.6), Position = UDim2.fromScale(0.1, 0.2), Text = look.bonus, TextColor3 = Color3.fromRGB(120, 40, 0), Stroke = false, ZIndex = 7 })
			FX.punch(bon, 0.3)
		end
		local price = Kit.button(card, "R$ " .. prod.robux, look.best and "green" or "gold", UDim2.new(1, -28, 0, 54), UDim2.new(0, 14, 1, -68), function()
			local from = FX.centreOf(card)
			if req("buy", key) then
				FX.burst(from, { look.stroke or C.gold, C.pink, Color3.new(1, 1, 1) }, 30, 260)
				FX.flash(C.gold, 0.3)
				Sounds.play("reveal")
			end
		end)
		price.ZIndex = 5
		if look.best then FX.bob(price, 3) FX.shine(card, 2) end
		return card
	end

	if storeTab == "Sub" then
		local sub = Meta.Subscription
		local isSub = prof and prof.sub
		local card = new("Frame", { Size = UDim2.new(0, 560, 1, -10), Position = UDim2.fromOffset(0, 4), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, Parent = area })
		Kit.corner(card, 22)
		local rg = new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 170)), ColorSequenceKeypoint.new(0.35, Color3.fromRGB(150, 80, 255)), ColorSequenceKeypoint.new(0.7, Color3.fromRGB(60, 180, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 200, 80)) }), Rotation = 25, Parent = card })
		task.spawn(function()
			local t0 = os.clock()
			while card.Parent do
				rg.Offset = Vector2.new(math.sin((os.clock() - t0) * 0.6) * 0.3, 0)
				game:GetService("RunService").RenderStepped:Wait()
			end
		end)
		Kit.glowStroke(card, 5, C.gold, Color3.new(1, 1, 1))
		FX.rays(card, Color3.new(1, 1, 1), 900, 1).Position = UDim2.fromScale(0.8, 0.25)
		Kit.sparkles(card, 16, Color3.new(1, 1, 1))
		FX.shine(card, 2)
		local crown = Kit.text(card, { Size = UDim2.fromOffset(90, 90), Position = UDim2.new(1, -110, 0, 10), Text = "🌈", Stroke = false, ZIndex = 3 })
		FX.bob(crown, 6)
		Kit.text(card, { Size = UDim2.new(1, -140, 0, 46), Position = UDim2.fromOffset(20, 14), Text = sub.name, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 })
		Kit.text(card, { Size = UDim2.new(1, -140, 0, 22), Position = UDim2.fromOffset(20, 60), Text = "สมัครรายเดือน ได้ของทุกวัน ยกเลิกได้ตลอด", TextXAlignment = Enum.TextXAlignment.Left, Font = Kit.BODY, TextColor3 = Color3.fromRGB(255, 245, 255), Stroke = false, ZIndex = 3 })
		for i, perk in ipairs(sub.perks) do
			local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
			local pb = new("Frame", { Size = UDim2.fromOffset(255, 44), Position = UDim2.fromOffset(20 + col * 265, 96 + row * 52), BackgroundColor3 = C.ink, BackgroundTransparency = 0.35, ZIndex = 3, Parent = card })
			Kit.corner(pb, 12)
			Kit.text(pb, { Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(4, 4), Text = perk.icon, Stroke = false, ZIndex = 4 })
			Kit.text(pb, { Size = UDim2.new(1, -50, 1, -10), Position = UDim2.fromOffset(44, 5), Text = perk.text, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, ZIndex = 4 })
		end
		local btn
		if isSub then
			btn = Kit.button(card, prof.subMonthClaimed and "สมาชิกแล้ว ✓ (รับไข่เดือนนี้แล้ว)" or "🥚 รับไข่ดาวประจำเดือน!", prof.subMonthClaimed and "dark" or "gold", UDim2.new(1, -40, 0, 54), UDim2.new(0, 20, 1, -70), function()
				local ok, res = req("subEgg")
				if ok and res then task.spawn(revealPet, res.tier, nil, res.form) end
			end)
		else
			btn = Kit.button(card, "🌈 สมัคร Spark Pass", "green", UDim2.new(1, -40, 0, 54), UDim2.new(0, 20, 1, -70), function()
				if req("subscribe") then FX.burst(FX.centreOf(card), { C.gold, C.pink, C.cyan }, 36, 300) end
			end)
			FX.bob(btn, 3)
		end
		btn.ZIndex = 5
		local side = new("Frame", { Size = UDim2.new(1, -580, 1, -10), Position = UDim2.fromOffset(580, 4), BackgroundColor3 = C.bg, BackgroundTransparency = 0.2, Parent = area })
		Kit.corner(side, 18)
		Kit.text(side, { Size = UDim2.new(1, -20, 0, 28), Position = UDim2.fromOffset(10, 10), Text = "ราคา", TextColor3 = C.gold })
		Kit.text(side, { Size = UDim2.new(1, -20, 0, 60), Position = UDim2.fromOffset(10, 40), Text = sub.priceText, TextWrapped = true, Font = Kit.BODY, Stroke = false })
		Kit.text(side, { Size = UDim2.new(1, -20, 0, 120), Position = UDim2.fromOffset(10, 110), Text = "ป้ายชื่อเหนือหัวและการ์ดของสมาชิกจะเป็นกรอบสีรุ้ง เพื่อนเห็นแล้วรู้เลยว่าโปร 🌈", TextWrapped = true, Font = Kit.BODY, TextColor3 = C.dim, Stroke = false })
	elseif storeTab == "Packs" then
		local pending = prof and prof.pendingRareItems or 0
		if pending > 0 then
			Kit.text(area, { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, -18), Text = "มีไอเท็มแรร์รอสุ่มอยู่ " .. pending .. " ชิ้น (จะสุ่มตอนเริ่มรอบถัดไป)", TextColor3 = C.gold, Font = Kit.BODY })
		end
		if prof and not prof.paidRandom then
			Kit.text(area, { Size = UDim2.new(1, 0, 0, 60), Text = "แพ็กไอเท็มสุ่มแบบเติมเงินไม่เปิดในประเทศของคุณ", TextWrapped = true, TextColor3 = C.dim })
			return
		end
		local packOdds = string.format("โอกาสต่อชิ้น: ตำนาน %d%% · มหากาพย์ %d%%", math.floor(Meta.RARE_PACK_LEGENDARY * 100 + 0.5), 100 - math.floor(Meta.RARE_PACK_LEGENDARY * 100 + 0.5))
		productCard("RarePack5", 0, 286, { icon = "🎁", stack = 1, c1 = Color3.fromRGB(60, 140, 255), c2 = Color3.fromRGB(40, 20, 90), stroke = C.cyan, title = "แพ็กแรร์ x5", desc = "ไอเท็มขั้นมหากาพย์ขึ้นไป 5 ชิ้น ตอนเริ่มรอบ · " .. packOdds })
		productCard("RarePack10", 300, 286, { icon = "🎁", stack = 2, c1 = Color3.fromRGB(200, 60, 255), c2 = Color3.fromRGB(50, 15, 90), stroke = C.pink, title = "แพ็กแรร์ x10", desc = "10 ชิ้น! เริ่มมาก็แรงกว่าเพื่อน · " .. packOdds, ribbon = "ยอดนิยม", ribbonColor = C.pink })
		productCard("RarePack20", 600, 300, { icon = "🎁", stack = 3, c1 = Color3.fromRGB(255, 190, 40), c2 = Color3.fromRGB(120, 30, 120), stroke = C.gold, title = "แพ็กแรร์ x20", desc = "20 ชิ้น เทพตั้งแต่ wave 1 · " .. packOdds, ribbon = "คุ้มสุด!", best = true, bonus = "-19%" })
	elseif storeTab == "Coins" then
		productCard("CoinsS", 0, 286, { icon = "💰", stack = 1, c1 = Color3.fromRGB(255, 200, 80), c2 = Color3.fromRGB(90, 40, 20), desc = "ซื้อไข่ ปลดแมพ เลี้ยงสัตว์" })
		productCard("CoinsM", 300, 286, { icon = "💰", stack = 2, c1 = Color3.fromRGB(255, 170, 60), c2 = Color3.fromRGB(100, 30, 40), desc = "เหรียญต่อ R$ มากกว่า 37%", bonus = "+37%" })
		productCard("CoinsL", 600, 300, { icon = "💰", stack = 3, c1 = Color3.fromRGB(255, 120, 40), c2 = Color3.fromRGB(110, 20, 60), desc = "กองเหรียญยักษ์ เหรียญต่อ R$ มากกว่า 79%", ribbon = "คุ้มสุด!", best = true, bonus = "+79%" })
	elseif storeTab == "Pets" then
		if prof and prof.paidRandom then
			local card = productCard("StarEgg", 0, 420, { icon = "🥚", stack = 1, c1 = Color3.fromRGB(120, 230, 255), c2 = Color3.fromRGB(60, 20, 120), stroke = C.cyan, title = "ไข่ดาว", desc = "สัตว์เลี้ยงขั้น 8-15 สุ่ม 1 ตัว", ribbon = "ใหม่!", best = true })
			local odds = new("Frame", { Size = UDim2.new(0, 470, 1, -10), Position = UDim2.fromOffset(440, 4), BackgroundColor3 = C.bg, BackgroundTransparency = 0.2, Parent = area })
			Kit.corner(odds, 16)
			Kit.text(odds, { Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(10, 8), Text = "โอกาสที่จะได้ (เปิดเผยตามกฎ Roblox)", TextColor3 = C.gold })
			for i, o in ipairs(Pets.Eggs.Star.odds) do
				local spec = Pets.Tiers[o[1]]
				local y = 44 + (i - 1) * 36
				Kit.text(odds, { Size = UDim2.new(0.6, -10, 0, 30), Position = UDim2.fromOffset(14, y), Text = "ขั้น " .. o[1] .. " (สุ่ม 3 สาย)", TextXAlignment = Enum.TextXAlignment.Left, Font = Kit.BODY, Stroke = false })
				local barBg = new("Frame", { Size = UDim2.new(0.3, 0, 0, 14), Position = UDim2.new(0.6, 0, 0, y + 8), BackgroundColor3 = Color3.fromRGB(50, 30, 80), Parent = odds })
				Kit.corner(barBg, 7)
				local bar = new("Frame", { Size = UDim2.fromScale(o[2] / 30, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = barBg })
				Kit.corner(bar, 7)
				Kit.gradient(bar, C.cyan, C.pink, 0)
				Kit.text(odds, { Size = UDim2.new(0.1, -4, 0, 30), Position = UDim2.new(0.9, 0, 0, y), Text = o[2] .. "%", TextColor3 = C.cyan })
			end
			local pity = Pets.Eggs.Star.pity
			local used = (prof.pity or {}).Star or 0
			Kit.text(odds, { Size = UDim2.new(1, -20, 0, 40), Position = UDim2.new(0, 10, 1, -44), Text = string.format("🛡 กันดวงซวย: ถ้าเปิด %d ครั้งยังไม่ได้ขั้น %d+ ครั้งถัดไปโอกาสเพิ่ม +%d%% ต่อครั้ง และครั้งที่ %d ได้แน่นอน (ตอนนี้นับ %d)", pity.soft, Pets.jackpotTier("Star"), Pets.PITY_STEP, pity.hard, used), TextWrapped = true, TextColor3 = C.gold, Font = Kit.BODY, Stroke = false })
		else
			Kit.text(area, { Size = UDim2.new(1, 0, 0, 60), Text = "ไข่ดาวแบบเติมเงินไม่เปิดในประเทศของคุณ เปิดไข่ด้วยเหรียญได้ที่หน้าสัตว์เลี้ยง", TextWrapped = true, TextColor3 = C.dim })
		end
	elseif storeTab == "Passes" then
		productCard("VIP", 0, 296, { icon = "👑", stack = 1, c1 = Color3.fromRGB(255, 210, 80), c2 = Color3.fromRGB(120, 20, 100), title = prof and prof.vip and "VIP (มีแล้ว ✓)" or "VIP ถาวร", desc = "+25% เหรียญทุกรอบ, กด AFK ได้ตั้งแต่ wave 20, มงกุฎข้างชื่อ", ribbon = "ถาวร", best = true })
		productCard("ProfileSlots", 304, 296, { icon = "📁", stack = 2, c1 = Color3.fromRGB(80, 200, 255), c2 = Color3.fromRGB(40, 20, 100), stroke = C.cyan, title = "โปรไฟล์ 5 ช่อง", desc = "ลองบิลด์ talent ได้หลายแบบ ไม่ต้องรีเซ็ต" })
		productCard("AutoMagnet", 608, 296, { icon = "🧲", stack = 3, c1 = Color3.fromRGB(255, 120, 200), c2 = Color3.fromRGB(60, 40, 140), stroke = C.pink, title = prof and prof.autoMagnet and "แม่เหล็กออโต้ (มีแล้ว ✓)" or "แม่เหล็กออโต้", desc = "ดูดเมล็ดทั้งสนามเข้าตัวตลอดเวลา ไม่ต้องเดินเก็บ ซื้อครั้งเดียวถาวร", ribbon = "ถูกสุด!", ribbonColor = C.pink })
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
local bossLag = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.1, Parent = bossBar })
Kit.corner(bossLag, 10)
local bossFill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 1, Parent = bossBar })
Kit.corner(bossFill, 10)
Kit.gradient(bossFill, C.pink, C.red, 0)
local bossName = Kit.text(bossBar, { Size = UDim2.new(1, -10, 1, -6), Position = UDim2.fromOffset(5, 3), Text = "", ZIndex = 2 })

local statusBox = new("Frame", { Size = UDim2.fromOffset(300, 132), Position = UDim2.fromOffset(16, 70), BackgroundColor3 = C.bg, BackgroundTransparency = 0.15, Parent = hud })
Kit.corner(statusBox, 16)
Kit.glowStroke(statusBox, 2, C.pink, C.cyan)
local hpBg = new("Frame", { Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 10), BackgroundColor3 = Color3.fromRGB(70, 20, 40), Parent = statusBox })
Kit.corner(hpBg, 8)
-- white chunk = HP just lost; it lingers a moment, then drains (players read how big the hit was)
local hpLag = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = hpBg })
Kit.corner(hpLag, 8)
local hpFill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(90, 220, 110), Parent = hpBg })
Kit.corner(hpFill, 8)
Kit.gradient(hpFill, Color3.new(1, 1, 1), Color3.fromRGB(185, 185, 185), 90) -- shading only; the colour shows danger
local HP_GREEN, HP_YELLOW, HP_RED = Color3.fromRGB(90, 220, 110), Color3.fromRGB(255, 205, 60), Color3.fromRGB(255, 60, 70)
local function hpColor(f)
	if f > 0.5 then return HP_YELLOW:Lerp(HP_GREEN, (f - 0.5) / 0.5) end
	return HP_RED:Lerp(HP_YELLOW, math.max(0, f - 0.15) / 0.35)
end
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
local afkBtn = Kit.button(hud, "🤖 AFK: ปิด", "dark", UDim2.fromOffset(170, 46), UDim2.new(1, -186, 1, -248), function()
	if state.me then req("afk", not state.me.afk) end
end)
-- leaving is destructive: it lives behind a small top-right menu with a confirm tap,
-- not in the bottom-right corner where mobile thumbs rest (jump button zone)
local leaveArmed = 0
local menuPanel = new("Frame", { Size = UDim2.fromOffset(230, 120), Position = UDim2.new(0.5, 196, 0, 76), BackgroundColor3 = C.bg, BackgroundTransparency = 0.05, Visible = false, ZIndex = 20, Parent = hud })
Kit.corner(menuPanel, 14)
Kit.glowStroke(menuPanel, 2, C.pink, C.cyan)
local leaveBtn
leaveBtn = Kit.button(menuPanel, "ออกจากรอบ", "red", UDim2.fromOffset(210, 48), UDim2.fromOffset(10, 10), function()
	if os.clock() > leaveArmed then
		leaveArmed = os.clock() + 3
		leaveBtn.Label.Text = "แตะอีกครั้งเพื่อออก"
		task.delay(3, function()
			if os.clock() >= leaveArmed and leaveBtn.Parent then leaveBtn.Label.Text = (state.run and state.run.mode == "Endless") and "💾 เซฟ & ออก" or "ออกจากรอบ" end
		end)
		return
	end
	leaveArmed = 0
	menuPanel.Visible = false
	if state.run and state.run.mode == "Endless" then
		req("endlessSave")
	else
		req("leaveRun")
	end
	local down = layers.Modal:FindFirstChild("DownPanel")
	if down then down:Destroy() end
end)
leaveBtn.ZIndex = 21
-- next to the wave banner (the top-right corner belongs to Roblox's player list on PC)
local menuBtn = Kit.button(hud, "⚙", "dark", UDim2.fromOffset(56, 56), UDim2.new(0.5, 196, 0, 14), function()
	menuPanel.Visible = not menuPanel.Visible
end)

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
	seedText.Text = Num.short(me.seeds)
	xpFill.Size = UDim2.fromScale(math.clamp(me.xp / me.xpNeed, 0, 1), 1)
	killText.Text = "กำจัด " .. me.kills .. " ตัว · สติ " .. math.floor(me.stats.Sanity or 0)
	renderTraits(me.traits)
	clear(weaponRow)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = weaponRow })
	for _, w in ipairs(me.weapons) do weaponTile(weaponRow, w, UDim2.fromOffset(66, 66)) end
	afkBtn.Label.Text = me.afk and "🤖 AFK: เปิด" or "🤖 AFK: ปิด"
	if renderSkills then renderSkills(me.skills) end
end

---------------------------------------------------------------- shop + level-up modal
local modal = layers.Modal
local fuseSel = {}

local function renderLevelUp()
	local me = state.me
	if state.firstRun and firstRunHints and not firstRunHints.level then
		firstRunHints.level = true
		showHint("⬆ เลเวลอัป! เลือกการ์ด 1 ใบ · การ์ดสีหายากยิ่งแรง", 6)
	end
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
		card.MouseButton1Click:Connect(function()
			FX.burst(FX.centreOf(card), { tier.color, st.color, Color3.new(1, 1, 1) }, 20, 180)
			Sounds.play("levelup", 1.1)
			req("levelUp", i)
		end)
	end
end

local function renderShop()
	local me, shop = state.me, state.shop
	if not (me and shop) then return end
	if me.pendingLevelUps > 0 and me.levelChoices then return renderLevelUp() end
	clear(modal)
	local p = Kit.panel(modal, UDim2.fromOffset(1120, 650), UDim2.fromScale(0.5, 0.53), "🛒 MEME MARKET · พักระหว่าง wave", { sparkles = 10 })
	local animate = state.shopAnim
	state.shopAnim = false
	local ownedTarget -- set below, used by the buy animation
	for i, o in ipairs(shop.offer) do
		local card
		local opts = { tier = o.tier, price = o.price, sold = o.sold, locked = shop.locked[i], size = UDim2.fromOffset(200, 300), pos = UDim2.fromOffset(20 + (i - 1) * 210, 46),
			onLock = function() req("shop", { action = "lock", value = i }) end }
		opts.onBuy = function()
			local from = FX.centreOf(card)
			local ok = req("shop", { action = "buy", value = i })
			if ok then
				local t = Rarity.Tiers[o.tier]
				Sounds.play("buy")
				FX.burst(from, { t.color, C.gold, Color3.new(1, 1, 1) }, 18 + o.tier * 4, 140 + o.tier * 30)
				FX.flash(t.color, 0.12 + o.tier * 0.05)
				FX.floatText(from, "-" .. o.price, Color3.fromRGB(160, 255, 120))
				if ownedTarget and ownedTarget.Parent then FX.flyTo(from, ownedTarget, opts.icon, t.color) end
			end
		end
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
		card = Kit.itemCard(p, opts)
		if o.tier >= 3 and not o.sold then
			card.ClipsDescendants = true
			local glow = FX.rays(card, Rarity.Tiers[o.tier].color, 260, 0)
			glow.Position = UDim2.fromScale(0.5, 0.25)
		end
		if animate then
			local sc = new("UIScale", { Scale = 0, Parent = card })
			card.Rotation = -12
			task.delay(i * 0.08, function()
				FX.tween(sc, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
				FX.tween(card, 0.4, { Rotation = 0 }, Enum.EasingStyle.Back)
				Sounds.play("hover", 0.9 + i * 0.1)
			end)
		end
	end
	-- right column: stats
	local statBox = new("ScrollingFrame", { Size = UDim2.fromOffset(240, 410), Position = UDim2.new(1, -258, 0, 46), BackgroundColor3 = C.bg, BackgroundTransparency = 0.3, ScrollBarThickness = 4, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = p })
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
	Kit.text(p, { Size = UDim2.fromOffset(500, 24), Position = UDim2.fromOffset(20, 358), Text = "อาวุธ (แตะ 2 ชิ้นเหมือนกันเพื่อรวมร่าง)", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.cyan })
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
		end, sel).Position = UDim2.fromOffset(20 + (i - 1) * 80, 386)
	end
	if #fuseSel == 1 then
		Kit.button(p, "ขายชิ้นที่เลือก", "red", UDim2.fromOffset(160, 36), UDim2.fromOffset(510, 404), function()
			req("shop", { action = "sell", value = fuseSel[1] })
			fuseSel = {}
		end)
	end
	-- owned items strip
	local owned = new("ScrollingFrame", { Size = UDim2.new(0, 820, 0, 70), Position = UDim2.fromOffset(20, 470), BackgroundColor3 = C.bg, BackgroundTransparency = 0.4, ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(), Parent = p })
	ownedTarget = owned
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
	Kit.text(p, { Size = UDim2.fromOffset(240, 24), Position = UDim2.new(1, -258, 0, 466), Text = "ไอเท็มทั้งหมดในเกม: " .. Items.Count .. " ชิ้น", TextColor3 = C.dim, Font = Kit.BODY })
	Kit.button(p, "🎲 สุ่มใหม่ (" .. shop.rerollCost .. ")", "cyan", UDim2.fromOffset(220, 50), UDim2.new(0, 20, 1, -66), function()
		state.shopAnim = true
		if req("shop", { action = "reroll" }) then Sounds.play("reroll") else state.shopAnim = false end
	end)
	Kit.text(p, { Size = UDim2.fromOffset(180, 40), Position = UDim2.new(0, 250, 1, -62), Text = "เมล็ด " .. me.seeds, TextColor3 = Color3.fromRGB(160, 255, 120) })
	local seedBuy
	seedBuy = Kit.button(p, "💎 เมล็ด +60 (R$" .. Meta.Products.SeedPack.robux .. ")", "pink", UDim2.fromOffset(250, 50), UDim2.new(0, 440, 1, -66), function()
		if req("buy", "SeedPack") then Sounds.play("cash") FX.burst(FX.centreOf(seedBuy), { Color3.fromRGB(160, 255, 120), C.gold }, 20, 160) end
	end)
	FX.shine(seedBuy, 2.5)
	Kit.button(p, "พร้อม! ไปต่อ ▶", "green", UDim2.fromOffset(260, 50), UDim2.new(1, -280, 1, -66), function()
		req("shop", { action = "ready" })
		clear(modal)
		Kit.text(modal, { Size = UDim2.fromOffset(500, 40), Position = UDim2.new(0.5, -250, 0.5, 0), Text = "รอเพื่อนกดพร้อม..." })
	end)
end

local function renderDown()
	clear(modal)
	local p = Kit.panel(modal, UDim2.fromOffset(520, 260), UDim2.fromScale(0.5, 0.5), "ทีมหมดแรง!", { sparkles = 6 })
	p.Name = "DownPanel"
	Kit.text(p, { Size = UDim2.new(1, -40, 0, 40), Position = UDim2.fromOffset(20, 50), Text = "ฟื้นทั้งทีมแล้วลุยต่อ wave นี้ไหม? (" .. (state.run and state.run.timeLeft or 0) .. "s)" , TextWrapped = true })
	Kit.button(p, "ฟื้นทั้งทีม R$" .. Meta.Products.Revive.robux, "gold", UDim2.fromOffset(300, 56), UDim2.new(0.5, -150, 0, 120), function() req("buy", "Revive") end)
end

local function renderResults(r)
	clear(modal)
	local p = Kit.panel(modal, UDim2.fromOffset(560, 580), UDim2.fromScale(0.5, 0.5), r.victory and ("🏆 ชนะ! ครบ " .. r.wave .. " wave (รางวัล x1.5)") or (r.early and "สรุปผล (ออกก่อน ได้ 75%)" or "สรุปผล"), { sparkles = 12 })
	local lines = {
		{ "รอดถึง Wave", tostring(r.wave) .. (r.maxWave and (" / " .. r.maxWave) or ""), C.gold },
		{ "กำจัดหนู", tostring(r.kills), C.text },
		{ "ดาเมจรวม", Num.short(r.damage), C.text },
		{ "XP ไอดี (" .. Meta.Modes[r.mode].name .. ")", "+" .. r.xp, C.cyan },
		{ "เหรียญ", "+" .. Num.short(r.coins), C.gold },
		{ "🐹 Hamster Pass XP", "+" .. (r.passXP or 0) .. ((r.passUps or 0) > 0 and ("  (ขั้น +" .. r.passUps .. ")") or ""), C.pink },
	}
	for i, l in ipairs(lines) do
		Kit.text(p, { Size = UDim2.new(0.6, -20, 0, 34), Position = UDim2.fromOffset(30, 40 + i * 42), Text = l[1], TextXAlignment = Enum.TextXAlignment.Left, Font = Kit.BODY })
		Kit.text(p, { Size = UDim2.new(0.4, -30, 0, 34), Position = UDim2.new(0.6, 0, 0, 40 + i * 42), Text = l[2], TextColor3 = l[3], TextXAlignment = Enum.TextXAlignment.Right })
	end
	if r.goal then
		local gbox = new("Frame", { Size = UDim2.new(1, -40, 0, 64), Position = UDim2.fromOffset(20, 336), BackgroundColor3 = C.bg, BackgroundTransparency = 0.2, Parent = p })
		Kit.corner(gbox, 12)
		Kit.text(gbox, { Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 4), Text = "🎯 เป้าหมายถัดไป: " .. r.goal.text, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.gold })
		local bg = new("Frame", { Size = UDim2.new(1, -20, 0, 16), Position = UDim2.fromOffset(10, 38), BackgroundColor3 = Color3.fromRGB(40, 30, 50), Parent = gbox })
		Kit.corner(bg, 8)
		local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.gold, Parent = bg })
		Kit.corner(fill, 8)
		local frac = math.clamp(r.goal.cur / math.max(1, r.goal.max), 0.04, 1)
		task.delay(0.3, function() FX.tween(fill, 0.8, { Size = UDim2.fromScale(frac, 1) }, Enum.EasingStyle.Quart) end)
		Kit.text(bg, { Size = UDim2.fromScale(1, 1), Text = math.floor(r.goal.cur) .. " / " .. math.floor(r.goal.max), ZIndex = 3, Font = Kit.BODY })
	end
	if r.tomorrow then
		Kit.text(p, { Size = UDim2.new(1, -40, 0, 26), Position = UDim2.fromOffset(20, 408), Text = r.tomorrow, TextColor3 = C.cyan, Font = Kit.BODY, Stroke = false })
	end
	if r.levelUps > 0 then
		Kit.text(p, { Size = UDim2.new(1, -40, 0, 30), Position = UDim2.fromOffset(20, 440), Text = "★ เลเวลไอดีขึ้น " .. r.levelUps .. " ระดับ! ไปอัป talent ได้เลย", TextColor3 = C.pink })
	end
	Kit.button(p, "กลับล็อบบี้", "pink", UDim2.fromOffset(220, 48), UDim2.new(0.5, -110, 1, -64), function() clear(modal) end)
end

---------------------------------------------------------------- first-run hints (teach while playing, not before)
local hintBox
function showHint(text, secs)
	if hintBox then hintBox:Destroy() end
	hintBox = new("Frame", { Size = UDim2.fromOffset(560, 58), Position = UDim2.new(0.5, 0, 0, 130), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = C.bg, BackgroundTransparency = 0.05, ZIndex = 30, Parent = layers.Toast })
	Kit.corner(hintBox, 16)
	Kit.glowStroke(hintBox, 3, C.gold, C.pink)
	Kit.text(hintBox, { Size = UDim2.new(1, -24, 1, -12), Position = UDim2.fromOffset(12, 6), Text = text, TextWrapped = true, TextColor3 = C.cream, ZIndex = 31 })
	FX.punch(hintBox, 0.12)
	local box = hintBox
	task.delay(secs or 6, function()
		if box.Parent then FX.tween(box, 0.3, { BackgroundTransparency = 1 }) task.wait(0.3) box:Destroy() end
	end)
end
firstRunHints = { wave = false, shop = false, level = false }

---------------------------------------------------------------- map lighting
local cc = Lighting:FindFirstChild("SparkTint") or new("ColorCorrectionEffect", { Name = "SparkTint", Parent = Lighting })
local lobbyLight -- the lobby's own values, restored when a run ends
local function arenaLighting(on, m)
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	local bloom = Lighting:FindFirstChild("SparkBloom")
	local rays = Lighting:FindFirstChild("ArenaRays") or new("SunRaysEffect", { Name = "ArenaRays", Intensity = 0, Spread = 0.6, Parent = Lighting })
	-- the art tools' preview grade is still in the place; in a run SparkTint already carries the map's grade, so don't apply both
	local preview = Lighting:FindFirstChild("PreviewCC")
	if preview then preview.Enabled = not on end
	if on then
		if not lobbyLight then
			lobbyLight = { clock = Lighting.ClockTime, bright = Lighting.Brightness, shadows = Lighting.GlobalShadows }
			if atm then lobbyLight.atm = { atm.Density, atm.Haze, atm.Color, atm.Decay } end
			if bloom then lobbyLight.bloom = { bloom.Intensity, bloom.Threshold, bloom.Size } end
		end
		Lighting.ClockTime = 16.6
		Lighting.Brightness = 2.2
		if atm then atm.Density, atm.Haze, atm.Color, atm.Decay = 0.26, 1.2, m.sky:Lerp(Color3.new(1, 1, 1), 0.5), m.sky:Lerp(Color3.new(0, 0, 0), 0.4) end
		if bloom then bloom.Intensity, bloom.Threshold, bloom.Size = 0.5, 1.5, 24 end
		rays.Intensity = 0.12
		-- hand-dressed arenas carry their own lighting preset (attributes on Arena_<id>)
		local p = m.preset
		if p then
			local function a(k, d) local v = p:GetAttribute(k) if v == nil then return d end return v end
			Lighting.ClockTime = a("L_Clock", Lighting.ClockTime)
			Lighting.Brightness = a("L_Bright", Lighting.Brightness)
			Lighting.ExposureCompensation = a("L_Exposure", 0)
			Lighting.Ambient = a("L_Ambient", Lighting.Ambient)
			Lighting.OutdoorAmbient = a("L_Outdoor", Lighting.OutdoorAmbient)
			if atm then atm.Density, atm.Haze, atm.Color, atm.Decay = a("A_Density", atm.Density), a("A_Haze", atm.Haze), a("A_Color", atm.Color), a("A_Decay", atm.Decay) end
			if bloom then bloom.Intensity, bloom.Threshold = a("B_Int", bloom.Intensity), a("B_Thr", bloom.Threshold) end
			rays.Intensity = a("R_Int", rays.Intensity)
		end
		-- readability floor: only real light sources (neon, lamps) may bloom. With a threshold under ~1.3 every
		-- pale surface glows, and a crowd of light-coloured enemies turns into white blobs on the map.
		if bloom then bloom.Threshold, bloom.Intensity = math.max(bloom.Threshold, 1.35), math.min(bloom.Intensity, 0.45) end
	elseif lobbyLight then
		Lighting.ClockTime, Lighting.Brightness, Lighting.GlobalShadows = lobbyLight.clock, lobbyLight.bright, lobbyLight.shadows
		if atm and lobbyLight.atm then atm.Density, atm.Haze, atm.Color, atm.Decay = table.unpack(lobbyLight.atm) end
		if bloom and lobbyLight.bloom then bloom.Intensity, bloom.Threshold, bloom.Size = table.unpack(lobbyLight.bloom) end
		rays.Intensity = 0
		lobbyLight = nil
	end
end
local function applyMapLighting(mapId)
	local m = mapId and Meta.MapById[mapId]
	if m then
		-- find this run's arena folder: if it carries a lighting preset, use it
		local run = state.run and workspace:FindFirstChild("Run_" .. tostring(state.run.id))
		local arena = run and run:FindFirstChild("Arena_" .. mapId)
		m = setmetatable({ preset = arena and arena:GetAttribute("L_Clock") and arena or nil }, { __index = m })
	end
	arenaLighting(m ~= nil, m)
	if m then
		cc.TintColor = Color3.new(1, 1, 1):Lerp(m.accent, 0.1)
		cc.Saturation = 0.2
		cc.Contrast = 0.15
		cc.Brightness = 0
		if m.preset then
			cc.TintColor = m.preset:GetAttribute("C_Tint") or cc.TintColor
			cc.Saturation = m.preset:GetAttribute("C_Sat") or cc.Saturation
			cc.Contrast = m.preset:GetAttribute("C_Contrast") or cc.Contrast
			cc.Brightness = m.preset:GetAttribute("C_Bright") or cc.Brightness
		end
		-- hand-dressed scenes set their own ambient in arenaLighting; only the old procedural maps derive it from the sky colour
		-- (overwriting it here lit every scene map almost pure white, so pale enemies bloomed into the background)
		if not (m.preset and m.preset:GetAttribute("L_Ambient")) then
			-- cap the ambient: on pale maps (Frost, Cloud) the full value burned the floor to pure white and pale enemies vanished
			local function cap(c, top)
				local k = math.min(1, top / math.max(c.R, c.G, c.B, 0.01))
				return Color3.new(c.R * k, c.G * k, c.B * k)
			end
			Lighting.Ambient = cap(m.sky:Lerp(Color3.new(1, 1, 1), 0.3), 0.55)
			Lighting.OutdoorAmbient = cap(m.sky:Lerp(Color3.new(1, 1, 1), 0.4), 0.62)
			local f = m.floor
			if f and f.R * 0.299 + f.G * 0.587 + f.B * 0.114 > 0.7 then Lighting.Brightness = 1.4 end
		end
	else
		-- Wheelhouse Island: warm early-morning sun over a sea of clouds
		cc.TintColor = Color3.fromRGB(255, 248, 236)
		cc.Saturation = 0.18
		cc.Brightness = 0.02
		cc.Contrast = 0.08
		Lighting.Ambient = Color3.fromRGB(120, 130, 150)
		Lighting.OutdoorAmbient = Color3.fromRGB(150, 160, 180)
	end
end

---------------------------------------------------------------- team invite popup
function showInvite(data)
	Sounds.play("reveal")
	local box = new("Frame", { Size = UDim2.fromOffset(440, 150), Position = UDim2.new(0.5, 0, 0, 90), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = C.bg, ZIndex = 40, Parent = layers.FX })
	Kit.corner(box, 18)
	Kit.glowStroke(box, 3, C.gold, C.pink)
	local img = new("ImageLabel", { Size = UDim2.fromOffset(70, 70), Position = UDim2.fromOffset(14, 14), BackgroundColor3 = C.panel, ZIndex = 41, Parent = box })
	setAvatar(img, data.fromId, false)
	Kit.corner(img, 99)
	Kit.text(box, { Size = UDim2.new(1, -110, 0, 30), Position = UDim2.fromOffset(96, 16), Text = data.from .. " ชวนเข้าทีม!", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 41 })
	Kit.text(box, { Size = UDim2.new(1, -110, 0, 22), Position = UDim2.fromOffset(96, 50), Text = "ไปลุยด้วยกัน XP x1.5", Font = Kit.BODY, TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Left, Stroke = false, ZIndex = 41 })
	local yes = Kit.button(box, "เข้าทีม!", "green", UDim2.fromOffset(190, 44), UDim2.new(0, 14, 1, -56), function()
		box:Destroy()
		if req("room", { action = "accept", value = data.room }) then
			FX.burst(UDim2.fromScale(0.5, 0.2), { C.green, C.gold }, 20, 200)
			state.screen = nil
			openScreen("Play")
		end
	end)
	yes.ZIndex = 42
	local no = Kit.button(box, "ไม่ล่ะ", "dark", UDim2.fromOffset(190, 44), UDim2.new(1, -204, 1, -56), function() box:Destroy() end)
	no.ZIndex = 42
	FX.punch(box, 0.2)
	task.delay(20, function() if box.Parent then box:Destroy() end end)
end

---------------------------------------------------------------- holographic player card
function renderCard()
	local prof = state.profile
	if not prof then return end
	local cur = prof.profiles[prof.active]
	local tt = Meta.titleFor(cur.level)
	local old = layers.FX:FindFirstChild("PlayerCard")
	if old then old:Destroy() return end
	local holder = new("TextButton", { Name = "PlayerCard", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 0, 25), BackgroundTransparency = 0.35, ZIndex = 30, Parent = layers.FX })
	holder.MouseButton1Click:Connect(function() holder:Destroy() end)
	FX.glow(holder, tt.c1, 30)
	local cardF = new("Frame", { Size = UDim2.fromOffset(380, 560), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, ZIndex = 31, Parent = holder })
	Kit.corner(cardF, 26)
	Kit.gradient(cardF, tt.c1:Lerp(C.bg, 0.25), C.bg, 160)
	Kit.glowStroke(cardF, 6, tt.c1, tt.c2)
	FX.rays(cardF, tt.c1, 700, 31).Position = UDim2.fromScale(0.5, 0.3)
	Kit.sparkles(cardF, 14, Color3.new(1, 1, 1))
	FX.shine(cardF, 1.8)
	-- holographic rainbow sheen that drifts across the card
	local holo = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.82, ZIndex = 32, Parent = cardF })
	local hg = new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 200)), ColorSequenceKeypoint.new(0.33, Color3.fromRGB(120, 220, 255)), ColorSequenceKeypoint.new(0.66, Color3.fromRGB(255, 240, 120)), ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 120, 255)) }), Rotation = 30, Parent = holo })
	task.spawn(function()
		local t0 = os.clock()
		while holo.Parent do
			local k = os.clock() - t0
			hg.Offset = Vector2.new(math.sin(k * 0.8) * 0.5, 0)
			cardF.Rotation = math.sin(k * 1.1) * 2
			game:GetService("RunService").RenderStepped:Wait()
		end
	end)
	-- frame badge
	local badge = new("Frame", { Size = UDim2.fromOffset(140, 34), Position = UDim2.new(0.5, 0, 0, 16), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 34, Parent = cardF })
	Kit.corner(badge, 17)
	Kit.gradient(badge, tt.c1, tt.c2, 0)
	Kit.text(badge, { Size = UDim2.new(1, -10, 1, -6), Position = UDim2.fromOffset(5, 3), Text = "★ " .. tt.frame .. " ★", ZIndex = 35 })
	-- avatar bust in a glowing ring
	local ring = new("Frame", { Size = UDim2.fromOffset(200, 200), Position = UDim2.new(0.5, 0, 0, 62), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 34, Parent = cardF })
	Kit.corner(ring, 999)
	Kit.gradient(ring, tt.c1, tt.c2, 45)
	local img = new("ImageLabel", { Size = UDim2.fromOffset(186, 186), Position = UDim2.fromOffset(7, 7), BackgroundColor3 = C.bg, ZIndex = 35, Parent = ring })
	setAvatar(img, player.UserId, true)
	Kit.corner(img, 999)
	Kit.text(cardF, { Size = UDim2.new(1, -30, 0, 40), Position = UDim2.fromOffset(15, 272), Text = player.DisplayName .. (prof.vip and " 👑" or ""), ZIndex = 34 })
	Kit.text(cardF, { Size = UDim2.new(1, -30, 0, 28), Position = UDim2.fromOffset(15, 312), Text = "「 " .. tt.title .. " 」", TextColor3 = tt.c1, ZIndex = 34 })
	local st = prof.stats or {}
	local rows = {
		{ "เลเวลไอดี", "Lv." .. cur.level },
		{ "wave ไกลสุด", tostring(st.bestWave or 0) },
		{ "ระดับโหดที่ผ่าน", tostring(st.maxDiff or 0) .. " / 10" },
		{ "หนูที่กำจัด", tostring(st.kills or 0) },
		{ "สัตว์เลี้ยง", #prof.pets .. " ตัว" },
	}
	for i, r in ipairs(rows) do
		local y = 350 + (i - 1) * 30
		Kit.text(cardF, { Size = UDim2.new(0.55, -20, 0, 26), Position = UDim2.fromOffset(24, y), Text = r[1], TextXAlignment = Enum.TextXAlignment.Left, Font = Kit.BODY, Stroke = false, ZIndex = 34 })
		Kit.text(cardF, { Size = UDim2.new(0.45, -24, 0, 26), Position = UDim2.new(0.55, 0, 0, y), Text = r[2], TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.gold, ZIndex = 34 })
	end
	-- equipped pet peeking from the corner
	local eq
	for _, pet in ipairs(prof.pets) do if pet.uid == prof.petEquipped then eq = pet end end
	if eq then
		local vp = Kit.viewport(cardF, PetBuilder.build(Pets.spec(eq.tier, eq.form), nil), UDim2.fromOffset(120, 120), UDim2.new(1, -120, 0, 150), true)
		vp.ZIndex = 36
	end
	local sc = new("UIScale", { Scale = 0.2, Parent = cardF })
	FX.tween(sc, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	Sounds.play("reveal")
	Kit.text(holder, { Size = UDim2.fromOffset(400, 24), Position = UDim2.new(0.5, -200, 1, -50), Text = "แตะที่ไหนก็ได้เพื่อปิด", Font = Kit.BODY, TextColor3 = C.dim, Stroke = false, ZIndex = 31 })
end

---------------------------------------------------------------- invite friends from outside the game (rewards)
function renderInvites()
	local okI, info = req("inviteInfo")
	if not (okI and info) then return end
	local old = layers.FX:FindFirstChild("InvitePopup")
	if old then old:Destroy() end
	local holder = new("Frame", { Name = "InvitePopup", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 0, 25), BackgroundTransparency = 0.35, ZIndex = 30, Parent = layers.FX })
	local p = Kit.panel(holder, UDim2.fromOffset(760, 400), UDim2.fromScale(0.5, 0.5), "📨 ชวนเพื่อนมาเล่น รับของฟรี!", { sparkles = 12 })
	p.ZIndex = 31
	Kit.text(p, { Size = UDim2.new(1, -40, 0, 28), Position = UDim2.fromOffset(20, 40), Text = "เพื่อนที่เข้ามาตามคำชวนของคุณ: " .. info.count .. " คน · เพื่อนได้ 500 เหรียญด้วย", TextColor3 = C.gold, ZIndex = 32 })
	for i, r in ipairs(info.rewards) do
		local done = info.count >= r.need
		local box = new("Frame", { Size = UDim2.fromOffset(168, 210), Position = UDim2.fromOffset(20 + (i - 1) * 182, 80), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, ZIndex = 32, Parent = p })
		Kit.corner(box, 16)
		Kit.gradient(box, done and C.pink or C.panel2, C.bg, 150)
		if done and not r.claimed then Kit.glowStroke(box, 3, C.gold, Color3.new(1, 1, 1)) FX.rays(box, C.gold, 260, 32) else new("UIStroke", { Color = C.dim, Thickness = 1, Parent = box }) end
		Kit.text(box, { Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 8), Text = "ชวน " .. r.need .. " คน", ZIndex = 33 })
		Kit.text(box, { Size = UDim2.new(1, 0, 0, 64), Position = UDim2.fromOffset(0, 40), Text = r.icon, Stroke = false, ZIndex = 33 })
		Kit.text(box, { Size = UDim2.new(1, -10, 0, 40), Position = UDim2.fromOffset(5, 110), Text = r.label, TextWrapped = true, TextColor3 = C.gold, ZIndex = 33 })
		local b = Kit.button(box, r.claimed and "รับแล้ว ✓" or (done and "รับเลย!" or (info.count .. "/" .. r.need)), r.claimed and "dark" or (done and "green" or "dark"), UDim2.new(1, -16, 0, 38), UDim2.new(0, 8, 1, -46), function()
			if done and not r.claimed and req("inviteClaim", i) then
				Sounds.play("reveal")
				FX.burst(FX.centreOf(box), { C.gold, C.pink }, 24, 200)
				holder:Destroy()
				renderInvites()
			end
		end)
		b.ZIndex = 34
	end
	local send = Kit.button(p, "📨 ส่งคำชวนเพื่อน Roblox", "pink", UDim2.fromOffset(320, 50), UDim2.new(0.5, -160, 1, -66), function()
		local opts = Instance.new("ExperienceInviteOptions")
		opts.PromptMessage = "มาสู้หนูแฮมสเตอร์กับเรา! เข้ามาได้ 500 เหรียญ"
		opts.LaunchData = tostring(player.UserId)
		local ok, can = pcall(function() return game:GetService("SocialService"):CanSendGameInviteAsync(player) end)
		if ok and can then
			pcall(function() game:GetService("SocialService"):PromptGameInvite(player, opts) end)
		else
			toast("ส่งคำชวนไม่ได้ตอนนี้ (ใน Studio ใช้ไม่ได้)", C.red)
		end
	end)
	send.ZIndex = 34
	FX.bob(send)
	local x = Kit.button(p, "X", "red", UDim2.fromOffset(40, 40), UDim2.new(1, -48, 0, 8), function() holder:Destroy() end)
	x.ZIndex = 34
end

---------------------------------------------------------------- big reveals (rare item pack, egg hatch)
function revealItems(ids)
	local holder = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 0, 25), BackgroundTransparency = 0.25, ZIndex = 30, Parent = layers.FX })
	FX.glow(holder, C.gold, 30)
	local title = Kit.text(holder, { Size = UDim2.fromOffset(700, 60), Position = UDim2.new(0.5, 0, 0, 60), AnchorPoint = Vector2.new(0.5, 0), Text = "✨ แพ็กไอเท็มแรร์ ✨", TextColor3 = C.gold, ZIndex = 31 })
	FX.punch(title, 0.5)
	local grid = new("Frame", { Size = UDim2.fromOffset(1000, 520), Position = UDim2.new(0.5, 0, 0, 140), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, ZIndex = 31, Parent = holder })
	new("UIGridLayout", { CellSize = UDim2.fromOffset(120, 160), CellPadding = UDim2.fromOffset(8, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = grid })
	Sounds.play("reveal")
	for i, id in ipairs(ids) do
		task.delay(0.12 * i, function()
			local it = Items.ById[id]
			local t = Rarity.Tiers[it.tier]
			local cell = new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 32, Parent = grid })
			Kit.corner(cell, 12)
			Kit.gradient(cell, t.glow:Lerp(C.bg, 0.2), C.bg, 150)
			Kit.glowStroke(cell, 3, t.color, Color3.new(1, 1, 1))
			Kit.text(cell, { Size = UDim2.new(1, 0, 0, 70), Position = UDim2.fromOffset(0, 10), Text = it.icon, Stroke = false, ZIndex = 33 })
			Kit.text(cell, { Size = UDim2.new(1, -8, 0, 40), Position = UDim2.fromOffset(4, 86), Text = it.name, TextWrapped = true, ZIndex = 33 })
			Kit.text(cell, { Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(4, 132), Text = t.name, TextColor3 = t.color, ZIndex = 33 })
			FX.punch(cell, 0.6)
			Sounds.play("coin", 1 + i * 0.05)
			if it.tier >= 4 then FX.flash(t.color, 0.25) end
		end)
	end
	task.delay(0.12 * #ids + 0.6, function()
		local b = Kit.button(holder, "เยี่ยม! ไปลุย", "gold", UDim2.fromOffset(260, 56), UDim2.new(0.5, -130, 1, -90), function() holder:Destroy() end)
		b.ZIndex = 35
		FX.bob(b)
		task.delay(4, function() if holder.Parent then FX.tween(holder, 0.3, { BackgroundTransparency = 1 }) task.wait(0.3) holder:Destroy() end end)
	end)
end

function revealPet(tier, stars, form)
	local spec = Pets.spec(tier, form)
	local holder = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 0, 25), BackgroundTransparency = 0.25, ZIndex = 30, Parent = layers.FX })
	local col = Rarity.Tiers[math.clamp(math.ceil(tier / 8), 1, 4)].color
	FX.glow(holder, col, 30)
	Sounds.play("hatch")
	-- egg wobbles, then cracks open
	local egg = Kit.text(holder, { Size = UDim2.fromOffset(200, 200), Position = UDim2.fromScale(0.5, 0.45), AnchorPoint = Vector2.new(0.5, 0.5), Text = "🥚", Stroke = false, ZIndex = 31 })
	for k = 1, 6 do
		FX.tween(egg, 0.12, { Rotation = (k % 2 == 0) and 15 or -15 })
		task.wait(0.13)
	end
	egg:Destroy()
	FX.flash(Color3.new(1, 1, 1), 0.7)
	FX.burst(UDim2.fromScale(0.5, 0.45), { col, C.gold, Color3.new(1, 1, 1) }, 26, 300)
	Sounds.play("reveal")
	local vpHolder = new("Frame", { Size = UDim2.fromOffset(360, 360), Position = UDim2.fromScale(0.5, 0.45), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 31, Parent = holder })
	local vp = Kit.viewport(vpHolder, PetBuilder.build(spec, nil), UDim2.fromScale(1, 1), UDim2.new(), true)
	vp.ZIndex = 32
	FX.punch(vpHolder, 0.8)
	Kit.text(holder, { Size = UDim2.fromOffset(600, 56), Position = UDim2.new(0.5, 0, 0.45, 190), AnchorPoint = Vector2.new(0.5, 0), Text = spec.name, TextColor3 = col, ZIndex = 33 })
	Kit.text(holder, { Size = UDim2.fromOffset(600, 30), Position = UDim2.new(0.5, 0, 0.45, 248), AnchorPoint = Vector2.new(0.5, 0), Text = "ขั้น " .. tier .. " / " .. Pets.COUNT .. ((stars and stars > 0) and ("  " .. string.rep("★", stars)) or ""), TextColor3 = (stars and stars > 0) and C.gold or C.text, ZIndex = 33 })
	local b = Kit.button(holder, "เย้!", "pink", UDim2.fromOffset(200, 52), UDim2.new(0.5, -100, 1, -90), function() holder:Destroy() end)
	b.ZIndex = 35
end

-- star-up: two pets spiral together, flash, then the stars light up one by one
function revealStar(tier, stars, form)
	local spec = Pets.spec(tier, form)
	local holder = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 0, 25), BackgroundTransparency = 0.25, ZIndex = 30, Parent = layers.FX })
	FX.glow(holder, C.gold, 30)
	local left = new("Frame", { Size = UDim2.fromOffset(200, 200), Position = UDim2.fromScale(0.3, 0.45), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 31, Parent = holder })
	local right = left:Clone() right.Position = UDim2.fromScale(0.7, 0.45) right.Parent = holder
	Kit.viewport(left, PetBuilder.build(spec, nil), UDim2.fromScale(1, 1), UDim2.new(), true).ZIndex = 32
	Kit.viewport(right, PetBuilder.build(spec, nil), UDim2.fromScale(1, 1), UDim2.new(), true).ZIndex = 32
	Sounds.play("fuse")
	FX.tween(left, 0.9, { Position = UDim2.fromScale(0.5, 0.45), Rotation = 360 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	FX.tween(right, 0.9, { Position = UDim2.fromScale(0.5, 0.45), Rotation = -360 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.wait(0.9)
	left:Destroy() right:Destroy()
	FX.flash(Color3.new(1, 1, 1), 0.8)
	if FX.shake then FX.shake(1.2, 0.5) end
	FX.burst(UDim2.fromScale(0.5, 0.45), { C.gold, Color3.new(1, 1, 1), C.pink }, 36, 360)
	Sounds.play("reveal")
	local hero = new("Frame", { Size = UDim2.fromOffset(340, 340), Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 31, Parent = holder })
	FX.rays(hero, C.gold, 600, 31)
	Kit.viewport(hero, PetBuilder.build(spec, nil), UDim2.fromScale(1, 1), UDim2.new(), true).ZIndex = 33
	FX.punch(hero, 0.8)
	Kit.text(holder, { Size = UDim2.fromOffset(600, 50), Position = UDim2.new(0.5, 0, 0.42, 180), AnchorPoint = Vector2.new(0.5, 0), Text = spec.name, TextColor3 = C.gold, ZIndex = 33 })
	for s = 1, stars do
		task.delay(0.25 * s, function()
			local st = Kit.star(holder, UDim2.new(0.5, (s - (stars + 1) / 2) * 56, 0.42, 250), 46, C.gold)
			st.ZIndex = 34
			for _, d in ipairs(st:GetDescendants()) do if d:IsA("GuiObject") then d.ZIndex = 34 end end
			FX.punch(st, 1)
			Sounds.play("coin", 1 + s * 0.12)
		end)
	end
	Kit.text(holder, { Size = UDim2.fromOffset(500, 30), Position = UDim2.new(0.5, -250, 1, -60), Text = "พลัง +" .. (stars * 50) .. "% · แตะเพื่อปิด", Font = Kit.BODY, TextColor3 = C.dim, Stroke = false, ZIndex = 33 })
	holder.MouseButton1Click:Connect(function() holder:Destroy() end)
end

---------------------------------------------------------------- push handling
local lastRunState
Push.OnClientEvent:Connect(function(topic, data)
	if topic == "Profile" then
		local oldCoins = state.profile and state.profile.coins
		state.profile = data
		if oldCoins and data.coins > oldCoins then
			-- coins rain into the wallet
			FX.countTo(coinText, oldCoins, data.coins)
			Sounds.play("cash")
			local from = UDim2.new(0.5, 0, 0.5, 0)
			for i = 1, math.clamp(math.floor((data.coins - oldCoins) / 50), 3, 12) do
				task.delay(i * 0.05, function()
					FX.flyTo(from + UDim2.fromOffset(math.random(-120, 120), math.random(-60, 60)), coinBox, "$", C.gold, function() Sounds.play("coin", 1 + i * 0.04) end)
				end)
			end
			FX.floatText(FX.centreOf(coinBox) + UDim2.fromOffset(0, 40), "+" .. Num.short(data.coins - oldCoins), C.gold)
		elseif oldCoins and data.coins < oldCoins then
			FX.countTo(coinText, oldCoins, data.coins)
			FX.punch(coinBox, -0.1)
		else
			coinText.Text = Num.short(data.coins)
		end
		renderStreak(data)
		local cur = data.profiles[data.active]
		profText.Text = string.format("%s · Lv.%d%s", cur.name, cur.level, data.vip and " 👑" or "")
		profXp.Size = UDim2.fromScale(math.clamp(cur.xp / cur.xpNeed, 0, 1), 1)
		if not state.run then refreshScreen() end
	elseif topic == "Rooms" then
		state.rooms = data.rooms or data
		state.lobbyPlayers = data.players or state.lobbyPlayers
		-- only redraw the lobby when something other than a countdown changed (avoids flicker)
		local sig = {}
		for _, r in ipairs(state.rooms) do table.insert(sig, r.id .. ":" .. table.concat(r.members, ",") .. ":" .. tostring(r.difficulty) .. ":" .. tostring(r.mine)) end
		for _, q in ipairs(state.lobbyPlayers or {}) do table.insert(sig, q.userId .. tostring(q.inRun) .. tostring(q.party)) end
		local s = table.concat(sig, "|")
		if s ~= state.roomSig then
			state.roomSig = s
			if state.screen == "Play" then refreshScreen() end
		end
	elseif topic == "Channels" then
		state.channels = data
		if state.screen == "Play" then refreshScreen() end
	elseif topic == "OpenScreen" then
		local galleryId = type(data) == "string" and data:match("^MapCard:(.+)$")
		if galleryId then
			-- walking into a Map Gallery dome; standing in the ring again must not toggle the card shut
			if not state.run and not (state.screen == "MapCard" and state.mapCardId == galleryId) then
				state.mapCardId, state.mapCardFrom = galleryId, galleryId
				state.screen = nil
				openScreen("MapCard")
			end
		elseif data == "Daily" then
			local okD, info = req("dailyInfo")
			if okD and info then renderDaily(info) end
		elseif not state.run then
			state.screen = nil
			openScreen(data)
		end
	elseif topic == "Invite" then
		showInvite(data)
	elseif topic == "Run" then
		-- the revive popup only belongs to the "Down" state: drop it on any other state (incl. back in the lobby)
		if data.state ~= "Down" then
			local down = modal:FindFirstChild("DownPanel")
			if down then down:Destroy() end
		end
		if data.state == "Lobby" then
			-- back from a run: now (after playing, not at launch) is a good moment for today's gift
			if state.run and state.profile and state.profile.daily and state.profile.daily.last ~= state.profile.daily.today and not state.dailyAutoShown then
				state.dailyAutoShown = true
				task.delay(1.5, function()
					-- wait for the run summary (or any other popup) to be closed first, so two panels never stack
					local waited = 0
					local function busy() -- the layer always holds its UIScale
						for _, c in ipairs(modal:GetChildren()) do if c:IsA("GuiObject") then return true end end
						return false
					end
					while busy() and waited < 120 do waited += task.wait(0.5) end
					if state.run or busy() then return end
					task.wait(0.4)
					local okD, info = req("dailyInfo")
					if okD and info and not info.claimed then renderDaily(info) end
				end)
			end
			state.firstRun = false
			state.run, state.me, state.shop = nil, nil, nil
			hud.Visible = false
			nav.Visible, panelHolder.Visible = true, true
			applyMapLighting(nil)
			lastRunState = nil
			state.bossShown = false
			Sounds.music("musicLobby")
			return
		end
		if not state.run and state.profile and not state.profile.tutorialDone then
			-- first run ever: mark onboarding done and teach with short hints during play
			state.firstRun = true
			state.profile.tutorialDone = true
			task.spawn(Request.InvokeServer, Request, "tutorialDone")
		end
		state.run = data
		local daily = layers.FX:FindFirstChild("DailyPopup")
		if daily then daily:Destroy() end
		hud.Visible = true
		nav.Visible, panelHolder.Visible = false, false
		clear(panelHolder)
		state.screen = nil
		if data.map then applyMapLighting(data.map) end
		local capD = Meta.Difficulties[data.difficulty or 1]
		local cap = (data.mode ~= "Endless" and capD) and ("/" .. capD.maxWave) or ""
		local labels = { Starting = "เตรียมตัว!", Wave = "WAVE " .. data.wave .. cap, Shop = "พักซื้อของ", Down = "หมดแรง!", Over = "จบรอบ" }
		waveText.Text = labels[data.state] or data.state
		timeText.Text = data.state == "Wave" and (data.timeLeft .. " วิ") or (data.timeLeft and data.timeLeft .. " วิ" or "")
		afkBtn.Visible = (data.wave or 0) >= (data.afkWave or Meta.AFK_WAVE)
		if renderSpeed then renderSpeed(data) end
		leaveBtn.Label.Text = data.mode == "Endless" and "💾 เซฟ & ออก" or "ออกจากรอบ"
		if data.boss ~= nil then
			if data.boss then
				bossBar.Visible = true
				bossName.Text = (data.boss.rage and "😡 " or "👑 ") .. data.boss.name
				if data.boss.hp >= bossFill.Size.X.Scale then bossLag.Size = UDim2.fromScale(data.boss.hp, 1) end
				bossFill.Size = UDim2.fromScale(data.boss.hp, 1)
				state.bossLagTarget = data.boss.hp
				if not state.bossLagPending then
					state.bossLagPending = true
					task.delay(0.35, function()
						state.bossLagPending = false
						FX.tween(bossLag, 0.4, { Size = UDim2.fromScale(state.bossLagTarget or 0, 1) })
					end)
				end
				if data.boss.rage and not state.bossRage then
					state.bossRage = true
					FX.banner("บอสโกรธแล้ว!", "เฟส 2: ตีแรงขึ้น เร็วขึ้น หลบวงแดงดี ๆ", C.red)
					FX.flash(C.red, 0.35)
					if FX.shake then FX.shake(1.2, 0.6) end
					Sounds.play("boss", 1.15)
				end
			else
				bossBar.Visible = false
			end
		end
		if data.boss and not state.bossShown then
			state.bossShown = true
			FX.banner("BOSS!", "👑 " .. data.boss.name, C.red)
			FX.flash(C.red, 0.4)
			Sounds.play("boss")
			Sounds.music("musicBoss")
			if FX.shake then FX.shake(1.4, 0.8) end
		elseif data.boss == false then
			if state.bossShown and data.state ~= "Over" then Sounds.music("musicBattle") end
			state.bossShown = false
			state.bossRage = false
		end
		if data.state ~= lastRunState then
			if data.state == "Wave" or data.state == "Starting" then clear(modal) bossBar.Visible = data.boss and true or false end
			if state.firstRun and data.state == "Wave" and not firstRunHints.wave then
				firstRunHints.wave = true
				task.delay(1.6, showHint, "🏃 เดินหลบหนูแฮม! อาวุธยิงเองอัตโนมัติ · วงหรือลูกสีแดง = รีบหลบ", 7)
			elseif state.firstRun and data.state == "Shop" and not firstRunHints.shop then
				firstRunHints.shop = true
				task.delay(1.2, showHint, "🛒 ใช้เมล็ดที่เก็บได้ซื้ออาวุธ/ไอเท็ม แล้วกด 'พร้อม! ไปต่อ'", 8)
			end
			if data.state == "Wave" then
				local diff = Meta.Difficulties[data.difficulty or 1]
				FX.banner("WAVE " .. data.wave, "ระดับ " .. diff.level .. " · " .. diff.name, diff.color)
				Sounds.play("waveStart")
				Sounds.music("musicBattle")
			elseif data.state == "Shop" and lastRunState == "Wave" then
				FX.banner("CLEAR!", "รอด wave " .. data.wave .. " แล้ว", C.green)
				Sounds.play("waveClear")
			elseif data.state == "Starting" then
				Sounds.music("musicBattle")
			end
			if data.state == "Down" then renderDown() end
			lastRunState = data.state
		elseif data.state == "Down" then
			renderDown()
		end
	elseif topic == "RunPlayer" then
		local old = state.me
		state.me = data
		renderMe()
		if old then
			if data.seeds > old.seeds then
				FX.countTo(seedText, old.seeds, data.seeds)
				FX.punch(statusBox, 0.06)
				Sounds.play("coin", 1 + math.min(0.5, (data.seeds - old.seeds) * 0.03))
				FX.floatText(FX.centreOf(seedText) + UDim2.fromOffset(0, 30), "+" .. (data.seeds - old.seeds), Color3.fromRGB(160, 255, 120), 26)
			end
			if data.level > old.level then
				FX.banner("LEVEL UP!", "Lv " .. data.level, C.cyan)
				Sounds.play("levelup")
			end
			if data.kills > old.kills then Sounds.play("kill", 0.9 + math.random() * 0.3) end
			if #data.weapons ~= #old.weapons or (function()
				for i, w in ipairs(data.weapons) do
					if old.weapons[i] and old.weapons[i].tier ~= w.tier and old.weapons[i].type == w.type then return true end
				end
				return false
			end)() then
				FX.burst(FX.centreOf(weaponRow), { C.gold, C.pink, C.cyan }, 18, 140)
			end
		end
		if state.run and state.run.state == "Shop" and data.pendingLevelUps > 0 and data.levelChoices then
			renderLevelUp()
		elseif state.run and state.run.state == "Shop" and modal:FindFirstChildWhichIsA("Frame") then
			renderShop()
		end
	elseif topic == "Shop" then
		local wave = state.run and state.run.wave or 0
		if state.shopWave ~= wave then state.shopAnim = true end
		state.shopWave = wave
		state.shop = data
		renderShop()
	elseif topic == "Results" then
		renderResults(data)
	elseif topic == "RarePack" then
		revealItems(data.items)
	elseif topic == "Leaderboard" then
		state.leaderboard = data
		if state.screen == "Ranks" then refreshScreen() end
	elseif topic == "Toast" then
		toast(data.text, data.color)
	elseif topic == "Discover" then
		local fi = Pets.FormInfo[data.form] or Pets.FormInfo.ghost
		-- stagger toasts so a 100-egg hatch doesn't stack dozens on top of each other
		state.discoverN = (os.clock() - (state.discoverAt or 0) > 6) and 0 or (state.discoverN or 0)
		state.discoverAt = os.clock()
		state.discoverN += 1
		if state.discoverN > 4 then return end
		task.delay(2.5 + (state.discoverN - 1) * 0.8, function()
			toast("📖 คอลเลกชั่นใหม่! " .. fi.icon .. " " .. Pets.nameOf(data.tier, data.form) .. "  +" .. data.reward .. " เหรียญ", C.gold)
			Sounds.play("cash")
		end)
	end
end)

-- HP bar from the character
game:GetService("RunService").RenderStepped:Connect(function()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hud.Visible then
		if state.lastHP and hum.Health < state.lastHP - 0.5 and hum.MaxHealth == state.lastMax then
			FX.flash(C.red, math.clamp((state.lastHP - hum.Health) / hum.MaxHealth * 2, 0.08, 0.35))
			FX.punch(hpBg, 0.15)
			Sounds.play("hurt", 0.9 + math.random() * 0.2)
			if FX.shake then FX.shake(0.5, 0.2) end
		end
		local f = math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1)
		if state.lastHP and hum.Health < state.lastHP - 0.5 then
			state.hpLagAt = os.clock() + 0.35 -- hold the white chunk, then drain
		end
		state.lastHP, state.lastMax = hum.Health, hum.MaxHealth
		hpFill.Size = UDim2.fromScale(f, 1)
		hpFill.BackgroundColor3 = hpColor(f)
		local lagF = hpLag.Size.X.Scale
		if f >= lagF then
			hpLag.Size = UDim2.fromScale(f, 1)
		elseif os.clock() > (state.hpLagAt or 0) then
			hpLag.Size = UDim2.fromScale(math.max(f, lagF - 0.025), 1)
		end
		hpText.Text = math.floor(hum.Health) .. " / " .. math.floor(hum.MaxHealth)
	end
end)

---------------------------------------------------------------- dash, emotes, combo, screen shake
local UIS = game:GetService("UserInputService")
local RunServiceC = game:GetService("RunService")
local DASH_CD = 2.2
local lastDash = 0

local moveBar = new("Frame", { Size = UDim2.fromOffset(260, 54), Position = UDim2.fromOffset(14, 198), BackgroundTransparency = 1, Parent = layers.Lobby }) -- under the player plaque: clear of the thumbstick, jump button and icon column
moveBarRef = moveBar
placeUnderTopbar()
local dashBtn = Kit.button(moveBar, "💨 Dash (Q)", "cyan", UDim2.fromOffset(150, 54), UDim2.fromOffset(0, 0))
local dashCover = new("Frame", { Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, ZIndex = 5, Parent = dashBtn })
Kit.corner(dashCover, 12)
local emoteBtn = Kit.button(moveBar, "💃 เต้น (G)", "pink", UDim2.fromOffset(102, 54), UDim2.fromOffset(158, 0))

local function shake(strength, duration)
	local cam = workspace.CurrentCamera
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local t0 = os.clock()
	local conn
	conn = RunServiceC.RenderStepped:Connect(function()
		local k = 1 - (os.clock() - t0) / duration
		if k <= 0 then hum.CameraOffset = Vector3.zero conn:Disconnect() return end
		hum.CameraOffset = Vector3.new((math.random() - 0.5) * strength * k, (math.random() - 0.5) * strength * k, 0)
	end)
end
FX.shake = shake

local function doDash()
	local now = os.clock()
	if now - lastDash < DASH_CD then return end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and hrp) or hum.Health <= 0 then return end
	lastDash = now
	local dir = hum.MoveDirection.Magnitude > 0.1 and hum.MoveDirection or hrp.CFrame.LookVector
	dir = Vector3.new(dir.X, 0, dir.Z).Unit
	-- short burst of speed using a LinearVelocity, plus a glowing trail
	local att = Instance.new("Attachment", hrp)
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.MaxForce = 1e6
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	lv.PrimaryTangentAxis = Vector3.xAxis
	lv.SecondaryTangentAxis = Vector3.zAxis
	lv.PlaneVelocity = Vector2.new(dir.X, dir.Z) * 85
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.Parent = hrp
	local a0 = Instance.new("Attachment", hrp) a0.Position = Vector3.new(0, 1, 0)
	local a1 = Instance.new("Attachment", hrp) a1.Position = Vector3.new(0, -1.5, 0)
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.25
	trail.Color = ColorSequence.new(C.cyan, C.pink)
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.LightEmission = 1
	trail.Parent = hrp
	task.delay(0.16, function() lv:Destroy() att:Destroy() end)
	task.delay(0.6, function() trail:Destroy() a0:Destroy() a1:Destroy() end)
	Sounds.play("hover", 0.6)
	FX.flash(C.cyan, 0.08)
	if state.run then task.spawn(req, "dash") end
	dashCover.Size = UDim2.fromScale(1, 1)
	FX.tween(dashCover, DASH_CD, { Size = UDim2.fromScale(1, 0) }, Enum.EasingStyle.Linear)
end
dashBtn.MouseButton1Click:Connect(doDash)
-- the move buttons only show in a run, or in the lobby when no menu panel is open
RunServiceC.Heartbeat:Connect(function()
	moveBar.Visible = hud.Visible or state.screen == nil
	-- the lobby's coin/profile bar is not needed in a run and would cover the wave banner + menu button
	top.Visible = not hud.Visible
	-- jumping does nothing in the arena; turning it off also hides the mobile jump button there
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		if hud.Visible then
			if hum.JumpHeight > 0 or hum.JumpPower > 0 then hum.JumpHeight, hum.JumpPower = 0, 0 end
		elseif hum.JumpHeight == 0 and hum.JumpPower == 0 then
			hum.JumpHeight, hum.JumpPower = 7.2, 50
		end
	end
end)

-- emotes: the default Roblox Animate script understands these names
local EMOTES = { { "dance", "💃 เต้น 1" }, { "dance2", "🕺 เต้น 2" }, { "dance3", "🪩 เต้น 3" }, { "cheer", "🎉 เชียร์" }, { "laugh", "😂 หัวเราะ" }, { "wave", "👋 โบกมือ" } }
local emoteMenu = new("Frame", { Size = UDim2.fromOffset(200, #EMOTES * 42 + 10), Position = UDim2.new(0, 0, 0, 62), BackgroundColor3 = C.bg, BackgroundTransparency = 0.1, Visible = false, Parent = moveBar })
Kit.corner(emoteMenu, 14)
Kit.glowStroke(emoteMenu, 2)
new("UIListLayout", { Padding = UDim.new(0, 4), Parent = emoteMenu })
new("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingLeft = UDim.new(0, 5), Parent = emoteMenu })
local function playEmote(name)
	local char = player.Character
	local animate = char and char:FindFirstChild("Animate")
	local fn = animate and animate:FindFirstChild("PlayEmote")
	if fn then pcall(function() fn:Invoke(name) end) end
	emoteMenu.Visible = false
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then FX.burst(UDim2.fromScale(0.5, 0.55), { C.pink, C.cyan, C.gold }, 12, 120) end
end
for _, e in ipairs(EMOTES) do
	Kit.button(emoteMenu, e[2], "dark", UDim2.fromOffset(190, 38), nil, function() playEmote(e[1]) end)
end
emoteBtn.MouseButton1Click:Connect(function() emoteMenu.Visible = not emoteMenu.Visible end)

UIS.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonB then
		doDash()
	elseif input.KeyCode == Enum.KeyCode.G then
		emoteMenu.Visible = not emoteMenu.Visible
	end
end)

-- kill combo: chains of kills within 2.5s grow a big counter (great for streams)
local comboLabel = Kit.text(layers.Run, { Size = UDim2.fromOffset(260, 70), Position = UDim2.new(0, 330, 0, 80), Text = "", TextColor3 = C.gold, Visible = false })
local combo, comboAt, lastKills = 0, 0, 0
local COMBO_WORDS = { [10] = "เยี่ยม!", [25] = "มันส์มาก!", [50] = "บ้าคลั่ง!!", [100] = "เทพแฮมสเตอร์!!!", [200] = "ตำนาน!!!!" }
RunServiceC.Heartbeat:Connect(function()
	local me = state.me
	if not me then lastKills = 0 combo = 0 comboLabel.Visible = false return end
	if me.kills > lastKills and lastKills > 0 then
		combo += me.kills - lastKills
		comboAt = os.clock()
		comboLabel.Visible = combo >= 3
		comboLabel.Text = "x" .. combo .. " COMBO"
		comboLabel.TextColor3 = combo >= 50 and C.pink or (combo >= 20 and C.gold or C.cyan)
		FX.punch(comboLabel, 0.15)
		for n, word in pairs(COMBO_WORDS) do
			if combo >= n and combo - (me.kills - lastKills) < n then
				FX.floatText(UDim2.new(0, 460, 0, 160), word, C.pink, 44)
				Sounds.play("levelup", 1.3)
			end
		end
	end
	lastKills = me.kills
	if combo > 0 and os.clock() - comboAt > 2.5 then
		combo = 0
		FX.tween(comboLabel, 0.3, { TextTransparency = 1 })
		task.delay(0.3, function() comboLabel.Visible = false comboLabel.TextTransparency = 0 end)
	end
end)

---------------------------------------------------------------- daily login reward (7-day calendar)

---------------------------------------------------------------- how to play (shown once, reopen with the ❓ button)
local TUTORIAL = {
	{ icon = "🏃", title = "เดินหลบ อาวุธยิงเอง", lines = { "ใช้ WASD (หรือจอยบนมือถือ) เดินหลบแฮมสเตอร์", "อาวุธยิงศัตรูที่ใกล้ที่สุดให้เองอัตโนมัติ", "วงหรือกระสุนสีแดง = อันตราย รีบหลบ!" } },
	{ icon = "🌻", title = "เก็บเมล็ด เก็บ XP", lines = { "ศัตรูตายจะดรอปเมล็ดสีทอง เดินไปใกล้ ๆ จะดูดเข้าตัว", "เมล็ด = เงินในรอบ ไว้ซื้อของในร้าน", "อัปแม่เหล็กที่หน้า ⭐ อัปไอดี ให้ดูดไกลและไวขึ้น" } },
	{ icon = "⬆", title = "เลเวลอัป เลือกการ์ด", lines = { "XP เต็มหลอดจะเลเวลอัป เลือกการ์ดอัปสเตตัส 1 ใบ", "ดูสีการ์ด: ยิ่งหายากยิ่งแรง", "สติ (Sanity) สูง = เจอของหายากบ่อยขึ้น" } },
	{ icon = "🛒", title = "จบ wave = ร้านค้า", lines = { "ซื้ออาวุธใหม่ (สูงสุด 6 ชิ้น) และไอเท็มเสริม", "อาวุธชนิดเดียวกัน 2 ชิ้นรวมเป็นขั้นสูงขึ้น", "กดล็อกของที่ชอบไว้ซื้อรอบหน้าได้ กดพร้อมเมื่อเสร็จ" } },
	{ icon = "🎮", title = "ปุ่มลัดในรอบ", lines = { "Q / Shift = Dash พุ่งหลบ (อมตะแป๊บนึง)", "1 2 3 = สกิล · R = สกิลออโต้ · G = เต้น", "F = เร่งเวลา x1.5 / x2 · V = มุมกล้องสูง" } },
	{ icon = "🐾", title = "นอกรอบ: เก่งขึ้นเรื่อย ๆ", lines = { "🐾 สัตว์เลี้ยงช่วยสู้ รวม 3 ตัวเป็นขั้นต่อไป", "🏥 อนุบาล: ผสมพันธุ์ อัปดาว · 📖 สะสมครบ 96 ตัว", "⭐ อัปไอดี: ใส่แต้มถาวร · 🗺 แมพใหม่ · ▶ เล่นกับเพื่อนได้ถึง 12 คน" } },
}
local tutorialSeen = false
function renderTutorial(page)
	local old = layers.FX:FindFirstChild("TutorialPopup")
	if old then old:Destroy() end
	page = math.clamp(page or 1, 1, #TUTORIAL)
	local t = TUTORIAL[page]
	local holder = new("Frame", { Name = "TutorialPopup", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 0, 25), BackgroundTransparency = 0.35, ZIndex = 40, Parent = layers.FX })
	local p = Kit.panel(holder, UDim2.fromOffset(720, 440), UDim2.fromScale(0.5, 0.5), "วิธีเล่น (" .. page .. "/" .. #TUTORIAL .. ")", { sparkles = 10 })
	p.ZIndex = 41
	local function close()
		holder:Destroy()
		if not tutorialSeen then
			tutorialSeen = true
			task.spawn(req, "tutorialDone")
		end
	end
	local icon = Kit.text(p, { Size = UDim2.fromOffset(120, 120), Position = UDim2.fromOffset(30, 60), Text = t.icon, ZIndex = 42 })
	FX.bob(icon, 5)
	Kit.text(p, { Size = UDim2.new(1, -200, 0, 44), Position = UDim2.fromOffset(170, 60), Text = t.title, TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42 })
	for i, line in ipairs(t.lines) do
		Kit.text(p, { Size = UDim2.new(1, -200, 0, 50), Position = UDim2.fromOffset(170, 116 + (i - 1) * 56), Text = "• " .. line, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, TextScaled = false, TextSize = 28, Font = Kit.BODY, Stroke = false, ZIndex = 42 })
	end
	for i = 1, #TUTORIAL do
		local dot = new("Frame", { Size = UDim2.fromOffset(i == page and 26 or 12, 12), Position = UDim2.new(0.5, (i - (#TUTORIAL + 1) / 2) * 30 - 6, 1, -96), BackgroundColor3 = i == page and C.pink or Color3.fromRGB(90, 70, 130), ZIndex = 42, Parent = p })
		Kit.corner(dot, 6)
	end
	if page > 1 then
		Kit.button(p, "◀ ก่อนหน้า", "dark", UDim2.fromOffset(170, 50), UDim2.new(0, 30, 1, -70), function() renderTutorial(page - 1) end).ZIndex = 42
	end
	Kit.button(p, "ข้าม", "dark", UDim2.fromOffset(110, 50), UDim2.new(0.5, -55, 1, -70), close).ZIndex = 42
	if page < #TUTORIAL then
		Kit.button(p, "ถัดไป ▶", "pink", UDim2.fromOffset(170, 50), UDim2.new(1, -200, 1, -70), function() renderTutorial(page + 1) end).ZIndex = 42
	else
		Kit.button(p, "เริ่มเล่น! ▶", "gold", UDim2.fromOffset(170, 50), UDim2.new(1, -200, 1, -70), close).ZIndex = 42
	end
end

function renderDaily(info)
	local old = layers.FX:FindFirstChild("DailyPopup")
	if old then old:Destroy() end
	local holder = new("Frame", { Name = "DailyPopup", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 0, 25), BackgroundTransparency = 0.35, ZIndex = 30, Parent = layers.FX })
	local p = Kit.panel(holder, UDim2.fromOffset(860, 380), UDim2.fromScale(0.5, 0.5), "🎁 รางวัลล็อกอินรายวัน", { sparkles = 12 })
	p.ZIndex = 31
	Kit.text(p, { Size = UDim2.new(1, -40, 0, 26), Position = UDim2.fromOffset(20, 40), Text = "🔥 ต่อเนื่อง " .. info.streak .. " วัน · 🧊 กันสตรีคหาย " .. (info.freezes or 0) .. " อัน (ขาด 1 วันไม่รีเซ็ต · ครบ 7 วันได้เพิ่ม)" .. (info.usesFreeze and " · ใช้ 🧊 วันนี้" or ""), TextColor3 = C.gold, ZIndex = 32 })
	if info.tomorrow and info.claimed then
		Kit.text(p, { Size = UDim2.new(1, -40, 0, 22), Position = UDim2.new(0, 20, 1, -100), Text = info.tomorrow, TextColor3 = C.cyan, Font = Kit.BODY, Stroke = false, ZIndex = 32 })
	end
	for i, r in ipairs(info.rewards) do
		local got = i < info.day or (i == info.day and info.claimed)
		local today = i == info.day
		local box = new("Frame", { Size = UDim2.fromOffset(110, 190), Position = UDim2.fromOffset(20 + (i - 1) * 118, 80), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 32, ClipsDescendants = true, Parent = p })
		Kit.corner(box, 14)
		Kit.gradient(box, today and C.pink or (got and Color3.fromRGB(60, 50, 90) or C.panel2), C.bg, 150)
		if today then Kit.glowStroke(box, 3, C.gold, Color3.new(1, 1, 1)) FX.rays(box, C.gold, 220, 32) FX.bob(box, 5) else new("UIStroke", { Color = C.dim, Thickness = 1, Parent = box }) end
		Kit.text(box, { Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 8), Text = "วันที่ " .. i, ZIndex = 33 })
		Kit.text(box, { Size = UDim2.new(1, 0, 0, 60), Position = UDim2.fromOffset(0, 40), Text = r.icon, Stroke = false, ZIndex = 33 })
		Kit.text(box, { Size = UDim2.new(1, -10, 0, 44), Position = UDim2.fromOffset(5, 104), Text = r.label, TextWrapped = true, ZIndex = 33, TextColor3 = C.gold })
		if got then Kit.text(box, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.new(0, 0, 1, -44), Text = "✓", TextColor3 = C.green, ZIndex = 33 }) end
	end
	local claim = Kit.button(p, info.claimed and "รับแล้ววันนี้ ✓" or "รับรางวัล!", info.claimed and "dark" or "gold", UDim2.fromOffset(260, 54), UDim2.new(0.5, -130, 1, -70), function()
		if info.claimed then holder:Destroy() return end
		local ok = req("daily")
		if ok then
			if dailyDot then dailyDot.Visible = false end
			Sounds.play("reveal")
			FX.burst(UDim2.fromScale(0.5, 0.5), { C.gold, C.pink, C.cyan }, 30, 300)
			holder:Destroy()
		end
	end)
	claim.ZIndex = 34
	if not info.claimed then FX.bob(claim) end
	local x = Kit.button(p, "X", "red", UDim2.fromOffset(40, 40), UDim2.new(1, -48, 0, 8), function() holder:Destroy() end)
	x.ZIndex = 34
end

---------------------------------------------------------------- first-500-players reward ("You are player #N") + map unbox
-- info from the server: n, limit, eggs, eggName, best {tier, form}, coins, extraCoins, map (id or nil), allMaps, pool (map ids)
function renderPioneer(info)
	local old = layers.FX:FindFirstChild("PioneerPopup")
	if old then old:Destroy() end
	local holder = new("Frame", { Name = "PioneerPopup", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 0, 25), BackgroundTransparency = 0.3, ZIndex = 30, Parent = layers.FX })
	local function finish()
		holder:Destroy()
		task.spawn(function() Request:InvokeServer("pioneerSeen") end)
	end
	local function z(obj, k)
		obj.ZIndex = k
		for _, d in ipairs(obj:GetDescendants()) do if d:IsA("GuiObject") then d.ZIndex = math.max(d.ZIndex, k) end end
		return obj
	end
	local function mapById(id)
		for _, m in ipairs(Meta.Maps) do if m.id == id then return m end end
	end

	---------------------------------------------------------------- page 1: player number + reward list
	local p = Kit.panel(holder, UDim2.fromOffset(780, 500), UDim2.fromScale(0.5, 0.5), "ผู้เล่นรุ่นบุกเบิก", { sparkles = 12 })
	p.ZIndex = 31
	local pop = new("UIScale", { Scale = 0.6, Parent = p })
	FX.tween(pop, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	Sounds.play("reveal")
	z(Kit.text(p, { Size = UDim2.new(1, -60, 0, 34), Position = UDim2.fromOffset(30, 40), Text = "You are player", TextColor3 = C.cream }), 32)
	local num = z(Kit.text(p, { Size = UDim2.new(1, -60, 0, 96), Position = UDim2.fromOffset(30, 74), Text = "#1", TextColor3 = C.gold }), 33)
	local left = math.max(0, info.limit - info.n)
	z(Kit.text(p, { Size = UDim2.new(1, -60, 0, 26), Position = UDim2.fromOffset(30, 172), Text = "คุณคือ 1 ใน " .. info.limit .. " คนแรกของเกมนี้! " .. (left > 0 and ("(เหลืออีก " .. left .. " ที่)") or "(คนสุดท้ายพอดี!)"), Font = Kit.BODY, TextColor3 = C.dim, Stroke = false }), 32)
	-- the number ticks up like a counter, then slams
	task.spawn(function()
		local t0, dur = os.clock(), math.clamp(info.n / 150, 0.6, 1.6)
		local last = 0
		while os.clock() - t0 < dur and num.Parent do
			local k = (os.clock() - t0) / dur
			local v = math.max(1, math.floor(info.n * (1 - (1 - k) ^ 3)))
			if v ~= last then num.Text = "#" .. v last = v end
			RunServiceC.RenderStepped:Wait()
		end
		if not num.Parent then return end
		num.Text = "#" .. info.n
		FX.punch(num, 0.5)
		Sounds.play("cash")
		FX.burst(UDim2.fromScale(0.5, 0.36), { C.gold, C.pink, C.cream }, 24, 260)
	end)

	-- three reward tiles drop in one by one
	local tiles = {}
	local function tile(i, icon, title, sub, iconColor)
		local box = new("Frame", { Size = UDim2.fromOffset(220, 190), Position = UDim2.new(0.5, (i - 2) * 236, 0, 306), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.cream, Parent = p })
		Kit.corner(box, 16)
		new("UIStroke", { Color = Color3.fromRGB(58, 36, 20), Thickness = 3, Parent = box })
		if type(icon) == "string" then
			Kit.text(box, { Size = UDim2.fromOffset(80, 64), Position = UDim2.new(0.5, -40, 0, 10), Text = icon, TextColor3 = iconColor or C.ink, Stroke = false })
		else
			icon(box)
		end
		Kit.text(box, { Size = UDim2.new(1, -16, 0, 34), Position = UDim2.fromOffset(8, 80), Text = title, TextColor3 = C.ink, Stroke = false })
		Kit.text(box, { Size = UDim2.new(1, -16, 0, 66), Position = UDim2.fromOffset(8, 116), Text = sub, TextWrapped = true, TextScaled = false, TextSize = 20, TextYAlignment = Enum.TextYAlignment.Top, Font = Kit.BODY, TextColor3 = Color3.fromRGB(110, 80, 50), Stroke = false })
		z(box, 33)
		box.Visible = false
		tiles[i] = box
	end
	local bestTxt = info.best and ("ตัวที่ดีที่สุด: " .. Pets.nameOf(info.best.tier, info.best.form) .. " (ขั้น " .. info.best.tier .. ")") or "ฟักให้แล้ว ดูในหน้าสัตว์เลี้ยง"
	tile(1, "🥚", (info.eggName or "ไข่") .. " x" .. info.eggs, bestTxt)
	local coinSub = "เข้ากระเป๋าแล้ว"
	if (info.extraCoins or 0) > 0 then coinSub = "+ โบนัส " .. Num.short(info.extraCoins) .. (info.allMaps and " (มีแมพครบแล้ว)" or "") end
	tile(2, function(box) Kit.coin(box, 60, UDim2.new(0.5, -30, 0, 12)) end, Num.short(info.coins) .. " เหรียญ", coinSub)
	if info.allMaps then
		tile(3, "🗺", "แมพครบแล้ว!", "มีครบทุกแมพ เลยได้เหรียญโบนัสแทน")
	else
		tile(3, "🎁", "แมพสุ่ม 1 แมพ", "แมพที่ยังไม่มี กดเปิดกล่องด้านล่าง")
	end
	for i, box in ipairs(tiles) do
		task.delay(0.9 + i * 0.35, function()
			if not box.Parent then return end
			box.Visible = true
			FX.punch(box, 0.4)
			Sounds.play("coin", 1 + i * 0.1)
		end)
	end

	local function unbox()
		p:Destroy()
		local m = mapById(info.map)
		if not m then finish() return end
		local stage = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 31, Parent = holder })
		FX.glow(stage, C.gold, 31)
		z(Kit.text(stage, { Size = UDim2.fromOffset(700, 44), Position = UDim2.new(0.5, 0, 0.16, 0), AnchorPoint = Vector2.new(0.5, 0.5), Text = "กล่องแมพบุกเบิก", TextColor3 = C.gold }), 34)

		-- 1) the gift box shakes harder and harder, then pops
		local box = z(Kit.text(stage, { Size = UDim2.fromOffset(200, 200), Position = UDim2.fromScale(0.5, 0.46), AnchorPoint = Vector2.new(0.5, 0.5), Text = "🎁", Stroke = false }), 33)
		for k = 1, 10 do
			local amp = 6 + k * 2
			FX.tween(box, 0.08, { Rotation = (k % 2 == 0) and amp or -amp, Size = UDim2.fromOffset(200 + k * 6, 200 + k * 6) })
			if k % 3 == 0 then Sounds.play("click", 0.8 + k * 0.05) end
			task.wait(0.09)
		end
		box:Destroy()
		FX.flash(Color3.new(1, 1, 1), 0.7)
		FX.burst(UDim2.fromScale(0.5, 0.46), { C.gold, C.pink, C.cream }, 30, 320)
		Sounds.play("hatch")

		-- 2) roulette strip of map cards that slows down and stops on the prize
		local W, STEP = 700, 168
		local win = new("Frame", { Size = UDim2.fromOffset(W, 210), Position = UDim2.fromScale(0.5, 0.46), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(70, 46, 28), ClipsDescendants = true, ZIndex = 33, Parent = stage })
		Kit.corner(win, 18)
		new("UIStroke", { Color = Color3.fromRGB(58, 36, 20), Thickness = 5, Parent = win })
		local strip = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 34, Parent = win })
		local pool = (info.pool and #info.pool > 0) and info.pool or { m.id }
		local prizeAt = 1
		for i, id in ipairs(pool) do if id == m.id then prizeAt = i end end
		local ROUNDS = 5
		local target = ROUNDS * #pool + prizeAt - 1 -- 0-based card index the strip stops on
		for i = 0, target + 3 do
			local mm = mapById(pool[i % #pool + 1]) or m
			local tier = cardTier(mm.price)
			local card = new("Frame", { Size = UDim2.fromOffset(STEP - 14, 180), Position = UDim2.fromOffset(i * STEP + 7, 15), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 35, Parent = strip })
			Kit.corner(card, 14)
			if tier.rainbow then
				new("UIGradient", { Rotation = 35, Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 170)), ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 214, 96)),
					ColorSequenceKeypoint.new(0.7, Color3.fromRGB(120, 220, 200)), ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 130, 255)) }), Parent = card })
			else
				Kit.gradient(card, tier.c1, tier.c2, 90)
			end
			local inner = new("Frame", { Size = UDim2.new(1, -10, 1, -10), Position = UDim2.fromOffset(5, 5), BackgroundColor3 = C.cream, ZIndex = 36, Parent = card })
			Kit.corner(inner, 11)
			local sky = new("Frame", { Size = UDim2.new(1, -10, 0, 96), Position = UDim2.fromOffset(5, 5), BackgroundColor3 = mm.sky, ZIndex = 37, Parent = inner })
			Kit.corner(sky, 9)
			Kit.text(sky, { Size = UDim2.fromScale(0.7, 0.8), Position = UDim2.fromScale(0.15, 0.1), Text = mm.icon, Stroke = false, ZIndex = 38 })
			Kit.text(inner, { Size = UDim2.new(1, -10, 0, 30), Position = UDim2.fromOffset(5, 106), Text = mm.name, TextColor3 = C.ink, Stroke = false, ZIndex = 37 })
			Kit.text(inner, { Size = UDim2.new(1, -10, 0, 22), Position = UDim2.fromOffset(5, 138), Text = "x" .. string.format("%.2f", mm.coinMult or 1) .. " เหรียญ", Font = Kit.BODY, TextColor3 = Color3.fromRGB(110, 80, 50), Stroke = false, ZIndex = 37 })
		end
		-- centre marker
		local mark = new("Frame", { Size = UDim2.new(0, 6, 1, 0), Position = UDim2.fromScale(0.5, 0), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = C.pink, BorderSizePixel = 0, ZIndex = 40, Parent = win })
		new("UIStroke", { Color = Color3.fromRGB(58, 36, 20), Thickness = 2, Parent = mark })
		for _, top in ipairs({ true, false }) do
			z(Kit.text(win, { Size = UDim2.fromOffset(40, 30), Position = UDim2.new(0.5, 0, top and 0 or 1, top and -4 or 4), AnchorPoint = Vector2.new(0.5, top and 0 or 1), Text = top and "▼" or "▲", TextColor3 = C.pink }), 41)
		end
		local jitter = Random.new():NextInteger(-50, 50)
		local endX = W / 2 - (target * STEP + STEP / 2) + jitter
		strip.Position = UDim2.fromOffset(W / 2 - STEP / 2, 0)
		local spinT = 4
		FX.tween(strip, spinT, { Position = UDim2.fromOffset(endX, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		local lastCard = -1
		local t0 = os.clock()
		while os.clock() - t0 < spinT + 0.05 and strip.Parent do
			local under = math.floor((W / 2 - strip.Position.X.Offset) / STEP)
			if under ~= lastCard then
				lastCard = under
				Sounds.play("click", 1.1)
			end
			RunServiceC.RenderStepped:Wait()
		end
		if not stage.Parent then return end
		task.wait(0.35)
		win:Destroy()

		-- 3) the prize: spinning mini map under light rays
		FX.flash(Color3.new(1, 1, 1), 0.8)
		if FX.shake then FX.shake(1, 0.4) end
		FX.burst(UDim2.fromScale(0.5, 0.44), { C.gold, C.pink, C.cyan, C.cream }, 40, 380)
		Sounds.play("reveal")
		local hero = new("Frame", { Size = UDim2.fromOffset(380, 300), Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 32, Parent = stage })
		FX.rays(hero, C.gold, 640, 32)
		local minis = ReplicatedStorage:FindFirstChild("GalleryMinis")
		local miniSrc = minis and minis:FindFirstChild(m.id)
		if miniSrc then
			local vp = new("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, LightColor = Color3.fromRGB(255, 244, 226), LightDirection = Vector3.new(-0.4, -1, -0.3), Ambient = Color3.fromRGB(170, 160, 150), ZIndex = 34, Parent = hero })
			local cam = new("Camera", { FieldOfView = 40, Parent = vp })
			vp.CurrentCamera = cam
			local world = new("Model", { Parent = vp })
			new("Part", { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 34, 34), CFrame = CFrame.new(0, -0.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = m.floor, Anchored = true, Parent = world })
			new("Part", { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 36, 36), CFrame = CFrame.new(0, -0.55, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = m.accent, Anchored = true, Parent = world })
			local mini = miniSrc:Clone()
			mini:SetAttribute("Spin", nil)
			local ext = mini:GetExtentsSize()
			mini:ScaleTo(mini:GetScale() * math.min(27 / math.max(ext.X, ext.Z, 0.1), 18 / math.max(ext.Y, 0.1)))
			placeOnGround(mini, CFrame.new(0, 0, 0))
			mini.Parent = world
			local a = 0
			local conn
			conn = RunServiceC.RenderStepped:Connect(function(dt)
				if not vp.Parent then conn:Disconnect() return end
				a += dt * 0.5
				cam.CFrame = CFrame.lookAt(Vector3.new(math.sin(a) * 42, 17, -math.cos(a) * 42), Vector3.new(0, 4, 0))
			end)
		else
			z(Kit.text(hero, { Size = UDim2.fromOffset(200, 200), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Text = m.icon, Stroke = false }), 34)
		end
		FX.punch(hero, 0.7)
		z(Kit.text(stage, { Size = UDim2.fromOffset(700, 30), Position = UDim2.new(0.5, 0, 0.42, 160), AnchorPoint = Vector2.new(0.5, 0), Text = "ได้แมพใหม่!", TextColor3 = C.cream }), 34)
		z(Kit.text(stage, { Size = UDim2.fromOffset(700, 58), Position = UDim2.new(0.5, 0, 0.42, 192), AnchorPoint = Vector2.new(0.5, 0), Text = m.icon .. " " .. m.name, TextColor3 = C.gold }), 34)
		z(Kit.text(stage, { Size = UDim2.fromOffset(700, 26), Position = UDim2.new(0.5, 0, 0.42, 252), AnchorPoint = Vector2.new(0.5, 0), Text = m.th .. " · เหรียญ x" .. string.format("%.2f", m.coinMult or 1), Font = Kit.BODY, TextColor3 = C.dim, Stroke = false }), 34)
		local use = Kit.button(stage, "เลือกแมพนี้เลย", "cyan", UDim2.fromOffset(240, 56), UDim2.new(0.5, -250, 1, -96), function()
			task.spawn(req, "selectMap", m.id)
			finish()
		end)
		z(use, 35)
		FX.bob(use, 3)
		z(Kit.button(stage, "เย้!", "gold", UDim2.fromOffset(240, 56), UDim2.new(0.5, 10, 1, -96), finish), 35)
	end

	local go
	if info.allMaps then
		go = Kit.button(p, "เย้! รับรางวัล", "gold", UDim2.fromOffset(300, 58), UDim2.new(0.5, -150, 1, -76), finish)
	else
		go = Kit.button(p, "เปิดกล่องแมพ!", "gold", UDim2.fromOffset(300, 58), UDim2.new(0.5, -150, 1, -76), function() task.spawn(unbox) end)
	end
	go.Name = "PioneerGo"
	z(go, 34)
	go.Visible = false
	task.delay(2.2, function()
		if not go.Parent then return end
		go.Visible = true
		FX.punch(go, 0.4)
		FX.bob(go, 3)
	end)
end

---------------------------------------------------------------- active skill bar (1/2/3) with cast animation
local skillBar = new("Frame", { Size = UDim2.fromOffset(3 * 96, 100), Position = UDim2.new(0.5, 0, 1, -200), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, Parent = hud })
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = skillBar })
local skillState = { slots = {}, readyAt = {}, buttons = {} }
local castBar = new("Frame", { Size = UDim2.fromOffset(260, 22), Position = UDim2.new(0.5, 0, 1, -236), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = C.bg, Visible = false, Parent = hud })
Kit.corner(castBar, 11)
Kit.glowStroke(castBar, 2, C.cyan, C.pink)
local castFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = castBar })
Kit.corner(castFill, 11)
local castLabel = Kit.text(castBar, { Size = UDim2.new(1, -10, 1, -4), Position = UDim2.fromOffset(5, 2), Text = "", ZIndex = 3 })

local function playCastAnim(anim, castTime, color)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	-- magic circle under the feet that spins while casting
	local circle = Instance.new("Part")
	circle.Anchored, circle.CanCollide, circle.CanQuery, circle.CanTouch = true, false, false, false
	circle.Shape = Enum.PartType.Cylinder
	circle.Size = Vector3.new(0.15, 9, 9)
	circle.Material = Enum.Material.Neon
	circle.Color = color
	circle.Transparency = 0.45
	circle.Parent = workspace
	local inner = circle:Clone()
	inner.Size = Vector3.new(0.2, 6, 6)
	inner.Transparency = 0.25
	inner.Parent = workspace
	local t0 = os.clock()
	local life = math.max(castTime, 0.35) + 0.25
	local conn
	conn = RunServiceC.RenderStepped:Connect(function()
		local k = os.clock() - t0
		if k > life or not hrp.Parent then conn:Disconnect() circle:Destroy() inner:Destroy() return end
		local base = hrp.Position - Vector3.new(0, 2.9, 0)
		circle.CFrame = CFrame.new(base) * CFrame.Angles(0, k * 4, math.rad(90))
		inner.CFrame = CFrame.new(base + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, -k * 6, math.rad(90))
	end)
	if anim == "spin" then
		-- whirl the character around quickly
		task.spawn(function()
			local s = os.clock()
			while os.clock() - s < 0.45 and hrp.Parent do
				hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(48), 0)
				RunServiceC.RenderStepped:Wait()
			end
		end)
	else
		local emote = ({ cheer = "cheer", point = "point", dance = "dance2", jump = "cheer" })[anim] or "cheer"
		local animate = char:FindFirstChild("Animate")
		local fn = animate and animate:FindFirstChild("PlayEmote")
		if fn then pcall(function() fn:Invoke(emote) end) end
	end
end

local function useSkill(i)
	local s = skillState.slots[i]
	if not s then return end
	if (skillState.readyAt[s.type] or 0) > os.clock() then Sounds.play("error", 1.3) return end
	local ok, res = req("skill", i)
	if not (ok and res) then return end
	local sk = Weapons.Skills[s.type]
	local col = sk.element and Weapons.Elements[sk.element].color or Weapons.ClassInfo[sk.class].color
	-- fast-forward: the server runs this wave faster, so real-time cast/cooldown shrink too
	local sp = (state.run and state.run.state == "Wave" and state.run.speed) or 1
	res = { cast = res.cast / sp, cd = res.cd / sp }
	skillState.castingUntil = os.clock() + res.cast
	skillState.readyAt[s.type] = os.clock() + res.cast + res.cd
	skillState.cdTotal = skillState.cdTotal or {}
	skillState.cdTotal[s.type] = res.cast + res.cd
	playCastAnim(sk.anim, res.cast, col)
	Sounds.play(sk.class == "heal" and "levelup" or (sk.class == "sword" and "hit" or "reveal"), 1.2)
	if res.cast > 0 then
		castBar.Visible = true
		castLabel.Text = "กำลังร่าย: " .. sk.name
		castFill.Size = UDim2.fromScale(0, 1)
		castFill.BackgroundColor3 = col
		FX.tween(castFill, res.cast, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Linear)
		task.delay(res.cast, function()
			castBar.Visible = false
			FX.flash(col, 0.15)
			if FX.shake then FX.shake(sk.class == "magic" and 0.8 or 0.4, 0.25) end
		end)
	else
		FX.flash(col, 0.1)
	end
	local b = skillState.buttons[i]
	if b then FX.punch(b, 0.25) FX.burst(FX.centreOf(b), { col, Color3.new(1, 1, 1) }, 12, 90) end
end

-- effects off (T): hides skill / weapon / hit effects for this player only. Red danger attacks always stay visible.
local DANGER_COLORS = { Color3.fromRGB(255, 30, 50), Color3.fromRGB(255, 220, 220), Color3.fromRGB(255, 70, 70) }
local function isDanger(part)
	for _, c in ipairs(DANGER_COLORS) do
		if (part.Color.R - c.R) ^ 2 + (part.Color.G - c.G) ^ 2 + (part.Color.B - c.B) ^ 2 < 0.004 then return true end
	end
	return false
end
local function hideFx(inst)
	if not FX.reduced then return end
	if inst:IsA("BasePart") then
		if inst.Name == "Orb" or isDanger(inst) then return end
		inst.LocalTransparencyModifier = 1
	elseif inst:IsA("ParticleEmitter") or inst:IsA("Beam") or inst:IsA("Trail") or inst:IsA("PointLight") then
		inst.Enabled = false
	end
end
local function watchFxFolder(folder)
	folder.DescendantAdded:Connect(function(d)
		-- effects only: skip enemies, the floor/map and pets
		local p = d.Parent
		while p and p ~= folder do
			if p.Name == "Enemies" or p.Name == "Endless" or p.Name:match("^Arena_") or p:IsA("Model") then return end
			p = p.Parent
		end
		task.defer(hideFx, d)
	end)
end
local runFx = workspace:FindFirstChild("RunFx")
if runFx then watchFxFolder(runFx) end
for _, c in ipairs(workspace:GetChildren()) do if c.Name:match("^Run_") then watchFxFolder(c) end end
workspace.ChildAdded:Connect(function(c)
	if c.Name == "RunFx" or c.Name:match("^Run_") then watchFxFolder(c) end
end)
local fxBtn = Kit.button(menuPanel, "✨ เอฟเฟค: เปิด (T)", "dark", UDim2.fromOffset(210, 44), UDim2.fromOffset(10, 66), function() toggleFx() end)
fxBtn.ZIndex = 21
local function applyFxLabel()
	fxBtn.Label.Text = Kit.hint(FX.reduced and "✨ เอฟเฟค: ปิด (T)" or "✨ เอฟเฟค: เปิด (T)")
end
function toggleFx(quiet)
	FX.reduced = not FX.reduced
	applyFxLabel()
	task.spawn(req, "setting", { key = "fxOff", value = FX.reduced })
	if not quiet then toast(FX.reduced and "ปิดเอฟเฟคแล้ว (การโจมตีสีแดงของมอนยังเห็นอยู่ จะได้หลบได้)" or "เปิดเอฟเฟคแล้ว", C.cyan) end
end
task.spawn(function()
	while not state.profile do task.wait(0.5) end
	if state.profile.settings and state.profile.settings.fxOff then
		FX.reduced = true
		applyFxLabel()
	end
end)

-- auto skills (R): cast every skill as soon as it is ready; heals only when HP is under 80%
local autoSkill = false
local offColor
local autoBtn = Kit.button(hud, "🤖 สกิลออโต้: ปิด (R)", "dark", UDim2.fromOffset(170, 46), UDim2.new(1, -186, 1, -404), function() toggleAutoSkill() end)
function toggleAutoSkill()
	autoSkill = not autoSkill
	autoBtn.Label.Text = Kit.hint(autoSkill and "🤖 สกิลออโต้: เปิด (R)" or "🤖 สกิลออโต้: ปิด (R)")
	local g = autoBtn:FindFirstChildOfClass("UIGradient")
	if g then
		offColor = offColor or g.Color
		g.Color = autoSkill and ColorSequence.new(C.green, Color3.fromRGB(30, 160, 120)) or offColor
	end
	toast(autoSkill and "เปิดสกิลออโต้: ร่ายเองเมื่อคูลดาวน์หมด" or "ปิดสกิลออโต้", C.cyan)
end
task.spawn(function()
	while true do
		task.wait(0.25)
		local r = state.run
		if autoSkill and hud.Visible and r and r.state == "Wave" and os.clock() >= (skillState.castingUntil or 0) then
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				for i, sl in ipairs(skillState.slots or {}) do
					local sk = Weapons.Skills[sl.type]
					local wantHeal = sk and sk.class == "heal"
					local hurt = hum.Health < hum.MaxHealth * 0.8
					if sk and (skillState.readyAt[sl.type] or 0) <= os.clock() and (not wantHeal or hurt) then
						useSkill(i)
						break
					end
				end
			end
		end
	end
end)

function renderSkills(slots)
	slots = slots or {}
	local sig = ""
	for _, s in ipairs(slots) do sig = sig .. s.type .. s.tier end
	if sig == skillState.sig then return end
	skillState.sig = sig
	skillState.slots = slots
	for _, b in ipairs(skillState.buttons) do b:Destroy() end
	skillState.buttons = {}
	for i = 1, Weapons.SKILL_SLOTS do
		local s = slots[i]
		local sk = s and Weapons.Skills[s.type]
		local cls = sk and Weapons.ClassInfo[sk.class]
		local el = sk and sk.element and Weapons.Elements[sk.element]
		local b = new("TextButton", { Size = UDim2.fromOffset(86, 86), Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, Parent = skillBar })
		Kit.corner(b, 18)
		if sk then
			Kit.gradient(b, cls.color:Lerp(C.bg, 0.3), C.bg, 140)
			Kit.glowStroke(b, 3, el and el.color or cls.color, Color3.new(1, 1, 1))
			Kit.text(b, { Size = UDim2.fromOffset(52, 52), Position = UDim2.fromOffset(17, 8), Text = Weapons.Types[s.type].icon, Stroke = false, ZIndex = 2 })
			Kit.text(b, { Size = UDim2.fromOffset(26, 26), Position = UDim2.fromOffset(4, 4), Text = tostring(i), ZIndex = 3 })
			Kit.text(b, { Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -30, 0, 4), Text = el and el.icon or cls.icon, Stroke = false, ZIndex = 3 })
			Kit.text(b, { Size = UDim2.new(1, -6, 0, 18), Position = UDim2.new(0, 3, 1, -22), Text = cls.name, TextColor3 = cls.color, ZIndex = 3 })
			local cover = new("Frame", { Name = "Cover", Size = UDim2.fromScale(1, 0), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, ZIndex = 4, Parent = b })
			local cdText = Kit.text(b, { Name = "CD", Size = UDim2.fromScale(1, 0.5), Position = UDim2.fromScale(0, 0.25), Text = "", ZIndex = 5 })
			b.MouseButton1Click:Connect(function() useSkill(i) end)
			b.MouseEnter:Connect(function() castLabel.Text = sk.name end)
		else
			Kit.gradient(b, Color3.fromRGB(50, 40, 70), C.bg, 140)
			new("UIStroke", { Color = Color3.fromRGB(100, 90, 130), Thickness = 2, Parent = b })
			Kit.text(b, { Size = UDim2.new(1, -10, 1, -10), Position = UDim2.fromOffset(5, 5), Text = "🔒\nซื้ออาวุธ\nชนิดใหม่", TextWrapped = true, Font = Kit.BODY, TextColor3 = C.dim, Stroke = false })
		end
		skillState.buttons[i] = b
	end
end

RunServiceC.Heartbeat:Connect(function()
	local now = os.clock()
	for i, b in ipairs(skillState.buttons) do
		local s = skillState.slots[i]
		local cover, cd = b:FindFirstChild("Cover"), b:FindFirstChild("CD")
		if s and cover and cd then
			local left = (skillState.readyAt[s.type] or 0) - now
			local total = (skillState.cdTotal and skillState.cdTotal[s.type]) or 1
			if left > 0 then
				cover.Size = UDim2.fromScale(1, math.clamp(left / total, 0, 1))
				cd.Text = string.format("%.1f", left)
			else
				cover.Size = UDim2.fromScale(1, 0)
				if cd.Text ~= "" then cd.Text = "" FX.punch(b, 0.15) end
			end
		end
	end
end)

UIS.InputBegan:Connect(function(input, processed)
	if processed or not hud.Visible then return end
	if input.KeyCode == Enum.KeyCode.One then useSkill(1)
	elseif input.KeyCode == Enum.KeyCode.Two then useSkill(2)
	elseif input.KeyCode == Enum.KeyCode.Three then useSkill(3)
	elseif input.KeyCode == Enum.KeyCode.V then toggleCamera()
	elseif input.KeyCode == Enum.KeyCode.F then cycleSpeed()
	elseif input.KeyCode == Enum.KeyCode.R then toggleAutoSkill()
	elseif input.KeyCode == Enum.KeyCode.T then toggleFx() end
end)

---------------------------------------------------------------- fast-forward (Solo / team runs): x1 -> x1.5 -> x2 (F)
local speedBtn = Kit.button(hud, "⏩ x1 (F)", "dark", UDim2.fromOffset(170, 46), UDim2.new(1, -186, 1, -300), function() cycleSpeed() end)
speedBtn.Visible = false
local SPEEDS = { 1, 1.5, 2 }
function cycleSpeed()
	local r = state.run
	if not (r and r.canSpeed) then return end
	local i = table.find(SPEEDS, r.speed or 1) or 1
	local nextSpeed = SPEEDS[i % #SPEEDS + 1]
	task.spawn(req, "speed", nextSpeed)
end
function renderSpeed(r)
	speedBtn.Visible = r and r.canSpeed or false
	local sp = r and r.speed or 1
	speedBtn.Label.Text = Kit.hint((sp > 1 and "⏩⏩ x" or "⏩ x") .. sp .. " (F)")
end

-- after a run the character is respawned; make sure the normal camera follows the NEW humanoid
local function resetCamera()
	local cam = workspace.CurrentCamera
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	cam.CameraType = Enum.CameraType.Custom
	if hum then cam.CameraSubject = hum end
end
player.CharacterAdded:Connect(function(char)
	local hum = char:WaitForChild("Humanoid", 10)
	local cam = workspace.CurrentCamera
	if hum and cam.CameraType ~= Enum.CameraType.Scriptable then cam.CameraSubject = hum end
end)

---------------------------------------------------------------- camera (V): locked survivor view (default in runs) -> high bird's-eye -> free third person
local camMode = "normal"
local CAM_LABEL = { lock = "🎥 มุมล็อก (V)", top = "🎥 มุมสูง (V)", normal = "🎥 มุมปกติ Roblox (V)" }
local CAM_TOAST = { lock = "มุมล็อก: กล้องตามตัวแบบเกมเอาตัวรอด เดินง่าย", top = "มุมสูง: เห็นทั้งสนาม หลบง่าย", normal = "มุมปกติ Roblox: หมุน/ซูมกล้องได้อิสระ" }
local CAM_OFFSET = { lock = Vector3.new(0, 34, 22), top = Vector3.new(0, 58, 26) }
local camBtn = Kit.button(hud, "🎥 มุมกล้อง (V)", "dark", UDim2.fromOffset(170, 46), UDim2.new(1, -186, 1, -352), function() toggleCamera() end)
local function setCamMode(mode, quiet)
	camMode = mode
	camBtn.Label.Text = Kit.hint(CAM_LABEL[mode])
	local cam = workspace.CurrentCamera
	if mode == "normal" then
		cam.FieldOfView = 70
		resetCamera()
	else
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = mode == "lock" and 50 or 70
	end
	if not quiet then toast(CAM_TOAST[mode], C.cyan) end
end
function toggleCamera()
	setCamMode(({ lock = "top", top = "normal", normal = "lock" })[camMode])
end
local camWasHud = false
RunServiceC:BindToRenderStep("SparkTopCam", Enum.RenderPriority.Camera.Value + 1, function()
	-- entering a run: start in the locked survivor view
	if hud.Visible and not camWasHud then setCamMode("lock", true) end
	camWasHud = hud.Visible
	if camMode == "normal" then return end
	local cam = workspace.CurrentCamera
	if not hud.Visible then
		-- back in the lobby: return to the normal camera
		setCamMode("normal", true)
		camBtn.Label.Text = Kit.hint("🎥 มุมกล้อง (V)")
		return
	end
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	if cam.CameraType ~= Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Scriptable end
	local focus = hrp.Position
	local want = CFrame.lookAt(focus + CAM_OFFSET[camMode], focus)
	cam.CFrame = cam.CFrame:Lerp(want, 0.25)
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

---------------------------------------------------------------- lobby motion: the server tags parts, this client animates them
-- (wheel + coin spin, eggs and trophies bob, sunflowers sway, clouds orbit) so nothing costs network traffic
local animated = {}
local function track(inst)
	if not (inst:IsA("Model") or inst:IsA("BasePart")) then return end
	if inst:GetAttribute("Spin") or inst:GetAttribute("Bob") or inst:GetAttribute("Sway") or inst:GetAttribute("Orbit") then
		local base = inst:IsA("Model") and inst:GetPivot() or inst.CFrame
		table.insert(animated, { inst = inst, base = base, phase = math.random() * 6 })
	end
end
task.spawn(function()
	local lobby = workspace:WaitForChild("Lobby", 60)
	if not lobby then return end
	for _, d in ipairs(lobby:GetDescendants()) do track(d) end
	lobby.DescendantAdded:Connect(track)
end)
RunServiceC.RenderStepped:Connect(function()
	if hud.Visible then return end -- only animate while in the lobby
	local t = os.clock()
	for i = #animated, 1, -1 do
		local a = animated[i]
		local inst = a.inst
		if not inst.Parent then
			table.remove(animated, i)
		else
			local cf = a.base
			local spin = inst:GetAttribute("Spin")
			if spin then
				local ang = math.rad(spin) * t
				local axis = inst:GetAttribute("SpinAxis")
				cf = cf * (axis == "Z" and CFrame.Angles(0, 0, ang) or axis == "X" and CFrame.Angles(ang, 0, 0) or CFrame.Angles(0, ang, 0))
			end
			local bobAmp = inst:GetAttribute("Bob")
			if bobAmp then cf = cf + Vector3.new(0, math.sin(t * 1.6 + a.phase) * bobAmp, 0) end
			local sway = inst:GetAttribute("Sway")
			if sway then
				-- pivot at the stem's foot
				local foot = a.base * CFrame.new(0, -a.base.Position.Y + 0, 0)
				local pivot = CFrame.new(a.base.Position.X, 0, a.base.Position.Z)
				cf = pivot * CFrame.Angles(math.rad(math.sin(t * 0.9 + a.phase) * sway), 0, math.rad(math.cos(t * 0.7 + a.phase) * sway * 0.6)) * pivot:Inverse() * a.base
			end
			local orbit = inst:GetAttribute("Orbit")
			if orbit then cf = CFrame.Angles(0, math.rad(orbit) * t, 0) * a.base end
			if inst:IsA("Model") then inst:PivotTo(cf) else inst.CFrame = cf end
		end
	end
end)

task.spawn(function()
	local ok, _, snap = Request:InvokeServer("getProfile")
	if ok and snap then
		state.profile = snap
		coinText.Text = Num.short(snap.coins)
	end
	applyMapLighting(nil)
	Sounds.music("musicLobby")
	task.spawn(function()
		local okC, chs = req("channels")
		if okC and chs then state.channels = chs if state.screen == "Play" then refreshScreen() end end
	end)
	-- nothing pops up over the screen at launch: new players get a pointer at the start button,
	-- the daily gift waits on its button (red dot) and opens by itself after the first run
	tutorialSeen = true
	renderStreak(state.profile)
	local okOpen, errOpen = pcall(openScreen, "Play")
	if not okOpen then
		warn("[Client] open Play failed:", errOpen)
		player:SetAttribute("ClientError", tostring(errOpen))
	end
	-- first-500-players reward: the server pays it on the first ask and keeps returning it until the popup is closed
	local function askPioneer()
		for _ = 1, 5 do
			local okP, _, info = Request:InvokeServer("pioneer")
			if okP then
				if info and not state.run then
					local okR, errR = pcall(renderPioneer, info)
					if not okR then warn("[Client] pioneer popup failed:", errR) player:SetAttribute("ClientError", tostring(errR)) end
				end
				return
			end
			task.wait(3) -- data still loading or another request busy
		end
	end
	task.delay(2.5, askPioneer)
	if game:GetService("RunService"):IsStudio() then -- Studio test: re-ask after the debug hook reset the reward
		player:GetAttributeChangedSignal("DebugPioneer"):Connect(function() task.spawn(askPioneer) end)
	end
	-- Studio-only hook so automated playtests can open screens
	if game:GetService("RunService"):IsStudio() then
		player:GetAttributeChangedSignal("DebugScreen"):Connect(function()
			local s = player:GetAttribute("DebugScreen")
			state.screen = nil
			if s and s ~= "" then openScreen(s) end
		end)
	end
end)
