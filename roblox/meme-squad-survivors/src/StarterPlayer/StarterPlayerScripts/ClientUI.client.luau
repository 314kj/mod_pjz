-- Meme Squad Survivors: HUD + between-wave shop
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local GameState = ReplicatedStorage:WaitForChild("GameState")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ShopAction = Remotes:WaitForChild("ShopAction")
local ShopOffer = Remotes:WaitForChild("ShopOffer")
local Notify = Remotes:WaitForChild("Notify")

local FONT = Enum.Font.FredokaOne
local PINK = Color3.fromRGB(255, 70, 160)
local CYAN = Color3.fromRGB(0, 200, 255)
local GOLD = Color3.fromRGB(255, 215, 0)

local gui = Instance.new("ScreenGui")
gui.Name = "MemeSquadHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local function label(parent, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = FONT
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0.4
	l.TextScaled = true
	for k, v in pairs(props) do l[k] = v end
	l.Parent = parent
	return l
end

local function corner(parent, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 10)
	c.Parent = parent
end

---------------------------------------------------------------- top HUD
local waveLabel = label(gui, { Size = UDim2.fromOffset(360, 50), Position = UDim2.new(0.5, -180, 0, 40), Text = "" })
local timerLabel = label(gui, { Size = UDim2.fromOffset(200, 36), Position = UDim2.new(0.5, -100, 0, 88), Text = "", TextColor3 = GOLD })

local stats = Instance.new("Frame")
stats.Size = UDim2.fromOffset(260, 120)
stats.Position = UDim2.new(0, 16, 0, 60)
stats.BackgroundColor3 = Color3.fromRGB(20, 15, 35)
stats.BackgroundTransparency = 0.3
stats.Parent = gui
corner(stats)

local hpBg = Instance.new("Frame")
hpBg.Size = UDim2.new(1, -20, 0, 22)
hpBg.Position = UDim2.fromOffset(10, 10)
hpBg.BackgroundColor3 = Color3.fromRGB(60, 20, 20)
hpBg.Parent = stats
corner(hpBg, 6)
local hpBar = Instance.new("Frame")
hpBar.Size = UDim2.new(1, 0, 1, 0)
hpBar.BackgroundColor3 = Color3.fromRGB(255, 60, 80)
hpBar.Parent = hpBg
corner(hpBar, 6)
local hpText = label(hpBg, { Size = UDim2.new(1, 0, 1, 0), Text = "", ZIndex = 2 })

local xpBg = Instance.new("Frame")
xpBg.Size = UDim2.new(1, -20, 0, 14)
xpBg.Position = UDim2.fromOffset(10, 38)
xpBg.BackgroundColor3 = Color3.fromRGB(20, 30, 60)
xpBg.Parent = stats
corner(xpBg, 6)
local xpBar = Instance.new("Frame")
xpBar.Size = UDim2.new(0, 0, 1, 0)
xpBar.BackgroundColor3 = CYAN
xpBar.Parent = xpBg
corner(xpBar, 6)

local levelText = label(stats, { Size = UDim2.new(0.5, -10, 0, 24), Position = UDim2.fromOffset(10, 58), Text = "", TextXAlignment = Enum.TextXAlignment.Left })
local coinText = label(stats, { Size = UDim2.new(0.5, -10, 0, 24), Position = UDim2.new(0.5, 0, 0, 58), Text = "", TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right })
local weaponText = label(stats, { Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 86), Text = "", TextScaled = true, TextWrapped = true, TextColor3 = Color3.fromRGB(200, 200, 255) })

---------------------------------------------------------------- toast
local toast = label(gui, { Size = UDim2.fromOffset(600, 44), Position = UDim2.new(0.5, -300, 0.3, 0), Text = "", TextTransparency = 1, TextStrokeTransparency = 1, TextColor3 = PINK })
local toastId = 0
local function showToast(text)
	toastId += 1
	local id = toastId
	toast.Text = text
	toast.TextTransparency = 0
	toast.TextStrokeTransparency = 0.2
	task.delay(2.5, function()
		if id ~= toastId then return end
		TweenService:Create(toast, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end)
end
Notify.OnClientEvent:Connect(showToast)

---------------------------------------------------------------- shop panel
local shop = Instance.new("Frame")
shop.Size = UDim2.fromOffset(720, 330)
shop.Position = UDim2.new(0.5, -360, 0.5, -140)
shop.BackgroundColor3 = Color3.fromRGB(25, 18, 45)
shop.BackgroundTransparency = 0.1
shop.Visible = false
shop.Parent = gui
corner(shop, 16)
local stroke = Instance.new("UIStroke")
stroke.Color = PINK
stroke.Thickness = 3
stroke.Parent = shop

label(shop, { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 8), Text = "🛒 MEME SHOP" })

local cardHolder = Instance.new("Frame")
cardHolder.Size = UDim2.new(1, -30, 0, 200)
cardHolder.Position = UDim2.fromOffset(15, 58)
cardHolder.BackgroundTransparency = 1
cardHolder.Parent = shop
local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.Padding = UDim.new(0, 10)
layout.Parent = cardHolder

local function button(parent, text, color, size, pos)
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos or UDim2.new()
	b.BackgroundColor3 = color
	b.Font = FONT
	b.Text = text
	b.TextScaled = true
	b.TextColor3 = Color3.new(1, 1, 1)
	b.AutoButtonColor = true
	b.Parent = parent
	corner(b, 8)
	return b
end

local rerollBtn = button(shop, "Reroll", Color3.fromRGB(90, 70, 160), UDim2.fromOffset(200, 44), UDim2.new(0, 15, 1, -58))
local readyBtn = button(shop, "พร้อม! ไปต่อ ▶", Color3.fromRGB(40, 170, 90), UDim2.fromOffset(240, 44), UDim2.new(1, -255, 1, -58))

local function act(action, arg)
	local ok, msg = ShopAction:InvokeServer(action, arg)
	if msg then showToast(msg) end
	return ok
end

local function renderOffer(offer, rerollCost)
	for _, c in ipairs(cardHolder:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	for i, item in ipairs(offer) do
		local card = Instance.new("Frame")
		card.Size = UDim2.new(0.25, -8, 1, 0)
		card.BackgroundColor3 = item.kind == "weapon" and Color3.fromRGB(60, 30, 80) or Color3.fromRGB(30, 50, 80)
		card.Parent = cardHolder
		corner(card, 10)
		label(card, { Size = UDim2.new(1, -10, 0, 18), Position = UDim2.fromOffset(5, 6), Text = item.kind == "weapon" and "อาวุธ" or "อัปเกรด", TextColor3 = item.kind == "weapon" and PINK or CYAN })
		label(card, { Size = UDim2.new(1, -10, 0, 44), Position = UDim2.fromOffset(5, 26), Text = item.name, TextWrapped = true })
		label(card, { Size = UDim2.new(1, -10, 0, 50), Position = UDim2.fromOffset(5, 74), Text = item.desc, TextWrapped = true, TextColor3 = Color3.fromRGB(210, 210, 210) })
		local buy = button(card, item.sold and "ขายแล้ว" or ("🪙 " .. item.price), item.sold and Color3.fromRGB(70, 70, 70) or Color3.fromRGB(200, 150, 0), UDim2.new(1, -16, 0, 40), UDim2.new(0, 8, 1, -48))
		buy.Active = not item.sold
		buy.MouseButton1Click:Connect(function()
			if not item.sold then act("buy", i) end
		end)
	end
	rerollBtn.Text = "🎲 Reroll (🪙 " .. rerollCost .. ")"
	readyBtn.Text = "พร้อม! ไปต่อ ▶"
end

ShopOffer.OnClientEvent:Connect(renderOffer)
rerollBtn.MouseButton1Click:Connect(function() act("reroll") end)
readyBtn.MouseButton1Click:Connect(function()
	if act("ready") then readyBtn.Text = "รอเพื่อน..." end
end)

---------------------------------------------------------------- update loop
local stateText = {
	Lobby = "เตรียมตัว...",
	Wave = "WAVE %d",
	Shop = "พักซื้อของ (หลัง Wave %d)",
	GameOver = "GAME OVER (Wave %d)",
	Victory = "ชนะแล้ว! 🎉",
}

local function refreshState()
	local state = GameState:GetAttribute("State")
	local wave = GameState:GetAttribute("Wave") or 0
	waveLabel.Text = string.format(stateText[state] or state, wave)
	timerLabel.Text = tostring(GameState:GetAttribute("TimeLeft") or 0) .. "s"
	shop.Visible = state == "Shop"
end
GameState:GetAttributeChangedSignal("State"):Connect(refreshState)
GameState:GetAttributeChangedSignal("Wave"):Connect(refreshState)
GameState:GetAttributeChangedSignal("TimeLeft"):Connect(refreshState)
refreshState()

local function refreshPlayer()
	local xp = player:GetAttribute("XP") or 0
	local need = player:GetAttribute("XPNeed") or 1
	xpBar.Size = UDim2.new(math.clamp(xp / need, 0, 1), 0, 1, 0)
	levelText.Text = "Lv " .. (player:GetAttribute("Level") or 1)
	coinText.Text = "🪙 " .. (player:GetAttribute("Coins") or 0)
	weaponText.Text = player:GetAttribute("Weapons") or ""
end
player.AttributeChanged:Connect(refreshPlayer)
refreshPlayer()

game:GetService("RunService").RenderStepped:Connect(function()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hpBar.Size = UDim2.new(math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1), 0, 1, 0)
		hpText.Text = math.floor(hum.Health) .. " / " .. math.floor(hum.MaxHealth)
	else
		hpBar.Size = UDim2.new(0, 0, 1, 0)
		hpText.Text = "รอเกิดใหม่..."
	end
end)
