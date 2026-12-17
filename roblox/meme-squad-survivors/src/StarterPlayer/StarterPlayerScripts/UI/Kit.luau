-- UI kit: "underground punk city" look (dark brick/steel panels, rivets, tape, neon tubes) to match the lobby city.
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Sounds = require(script.Parent.Sounds)

local Kit = {}

-- names are kept from the old neon kit so every screen re-themes at once:
-- pink = berry red, cyan = leaf teal, gold = honey, bg/panel = parchment shades, text = ink
Kit.C = {
	bg = Color3.fromRGB(34, 26, 42),
	panel = Color3.fromRGB(48, 36, 58),
	panel2 = Color3.fromRGB(66, 48, 80),
	pink = Color3.fromRGB(255, 76, 176),
	cyan = Color3.fromRGB(64, 214, 236),
	gold = Color3.fromRGB(255, 196, 72),
	text = Color3.fromRGB(250, 240, 228),
	dim = Color3.fromRGB(186, 166, 196),
	green = Color3.fromRGB(110, 230, 140),
	red = Color3.fromRGB(255, 84, 96),
	wood = Color3.fromRGB(96, 98, 112), -- now: steel frame
	rust = Color3.fromRGB(150, 84, 52),
	neonPink = Color3.fromRGB(255, 70, 180),
	neonCyan = Color3.fromRGB(60, 220, 240),
	woodDark = Color3.fromRGB(20, 14, 26),
	cream = Color3.fromRGB(255, 246, 232),
	ink = Color3.fromRGB(30, 20, 36),
}
Kit.FONT = Enum.Font.FredokaOne
Kit.BODY = Enum.Font.GothamMedium

function Kit.new(class, props, children)
	local o = Instance.new(class)
	local parent = props and props.Parent
	if props then
		for k, v in pairs(props) do
			if k ~= "Parent" then o[k] = v end
		end
	end
	for _, c in ipairs(children or {}) do c.Parent = o end
	o.Parent = parent
	return o
end
local new = Kit.new

function Kit.corner(parent, r) return new("UICorner", { CornerRadius = UDim.new(0, r or 12), Parent = parent }) end

function Kit.gradient(parent, c1, c2, rot)
	return new("UIGradient", { Color = ColorSequence.new(c1, c2), Rotation = rot or 90, Parent = parent })
end

-- animated two-colour glowing outline
local spinning = {}
function Kit.glowStroke(parent, thickness, c1, c2)
	local s = new("UIStroke", { Thickness = thickness or 3, Color = Color3.new(1, 1, 1), ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = parent })
	local g = new("UIGradient", { Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, c1 or Kit.C.gold), ColorSequenceKeypoint.new(0.5, c2 or Kit.C.wood), ColorSequenceKeypoint.new(1, c1 or Kit.C.gold),
	}), Parent = s })
	table.insert(spinning, g)
	return s
end
RunService.RenderStepped:Connect(function(dt)
	for i = #spinning, 1, -1 do
		local g = spinning[i]
		if g.Parent then g.Rotation = (g.Rotation + dt * 18) % 360 else table.remove(spinning, i) end
	end
end)

-- pick ink or cream text depending on what the label sits on (so old screens stay readable on the new palette)
local function surfaceColor(obj)
	for _ = 1, 4 do
		if not obj or not obj:IsA("GuiObject") then return nil end
		if obj.BackgroundTransparency < 0.6 then
			local g = obj:FindFirstChildOfClass("UIGradient")
			if g then
				local ks = g.Color.Keypoints
				local a, b = ks[1].Value, ks[#ks].Value
				return a:Lerp(b, 0.5)
			end
			return obj.BackgroundColor3
		end
		obj = obj.Parent
	end
	return nil
end
function Kit.autoText(parent)
	local c = surfaceColor(parent)
	if not c then return Kit.C.text end
	local lum = 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
	return lum < 0.58 and Kit.C.cream or Kit.C.text
end

function Kit.text(parent, props)
	local l = new("TextLabel", { BackgroundTransparency = 1, Font = Kit.FONT, TextColor3 = Kit.autoText(parent), TextScaled = true, Parent = parent })
	for k, v in pairs(props or {}) do if k ~= "Stroke" then l[k] = v end end
	if props and props.Stroke ~= false then
		-- light paper halo behind dark ink, dark outline behind light text
		local lightText = (l.TextColor3.R + l.TextColor3.G + l.TextColor3.B) > 1.9
		new("UIStroke", { Color = lightText and Kit.C.woodDark or Kit.C.cream, Thickness = lightText and 1.5 or 1, Transparency = lightText and 0.15 or 0.45, Parent = l })
	end
	return l
end

-- a 4-point twinkle star made of two thin diamonds
function Kit.star(parent, pos, size, color)
	local f = new("Frame", { Size = UDim2.fromOffset(size, size), Position = pos, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Parent = parent, ZIndex = 5 })
	for _, rot in ipairs({ 0, 90 }) do
		local d = new("Frame", { Size = UDim2.new(0.22, 0, 1, 0), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = rot, BackgroundColor3 = color or Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 5, Parent = f })
		Kit.corner(d, 99)
	end
	return f
end

function Kit.sparkles(parent, n, color)
	for i = 1, n do
		local s = Kit.star(parent, UDim2.fromScale(math.random(), math.random()), math.random(6, 12), color or (i % 2 == 0 and Kit.C.gold or Kit.C.cream))
		task.spawn(function()
			while s.Parent do
				local t = math.random(8, 18) / 10
				TweenService:Create(s, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, true), { Rotation = s.Rotation + 90, Size = UDim2.fromOffset(2, 2) }):Play()
				task.wait(t * 2 + math.random())
				s.Position = UDim2.fromScale(math.random(), math.random())
			end
		end)
	end
end

function Kit.panel(parent, size, pos, title, opts)
	opts = opts or {}
	-- wooden frame behind the parchment
	local f = new("Frame", { Size = size, Position = pos, AnchorPoint = opts.anchor or Vector2.new(0.5, 0.5), BackgroundColor3 = Kit.C.panel, Parent = parent })
	Kit.corner(f, 16)
	Kit.gradient(f, Color3.fromRGB(58, 44, 68), Color3.fromRGB(36, 28, 46), 120)
	-- faint brick courses
	for row = 1, 9 do
		new("Frame", { Size = UDim2.new(1, -12, 0, 1), Position = UDim2.new(0, 6, row / 10, 0), BackgroundColor3 = Color3.fromRGB(0, 0, 0), BackgroundTransparency = 0.82, BorderSizePixel = 0, Parent = f })
	end
	new("UIStroke", { Color = Kit.C.wood, Thickness = 6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = f })
	-- thin neon edge just outside the frame
	local edge = new("Frame", { Size = UDim2.new(1, 10, 1, 10), Position = UDim2.fromOffset(-5, -5), BackgroundTransparency = 1, ZIndex = 0, Parent = f })
	Kit.corner(edge, 20)
	Kit.glowStroke(edge, 1.5, Kit.C.neonPink, Kit.C.neonCyan).Transparency = 0.35
	local inner = new("Frame", { Size = UDim2.new(1, -14, 1, -14), Position = UDim2.fromOffset(7, 7), BackgroundTransparency = 1, Parent = f })
	Kit.corner(inner, 12)
	new("UIStroke", { Color = Kit.C.dim, Thickness = 1.5, Transparency = 0.45, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = inner })
	-- paper specks + brass nails in the corners
	for i = 1, 16 do
		new("Frame", { Size = UDim2.fromOffset(3 + i % 3, 3 + i % 2), Position = UDim2.fromScale(((i * 37) % 100) / 100, ((i * 53) % 100) / 100), BackgroundColor3 = i % 2 == 0 and Kit.C.pink or Kit.C.cyan, BackgroundTransparency = 0.85, BorderSizePixel = 0, Parent = f }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	end
	for _, c in ipairs({ UDim2.new(0, 10, 0, 10), UDim2.new(1, -10, 0, 10), UDim2.new(0, 10, 1, -10), UDim2.new(1, -10, 1, -10) }) do
		local nail = new("Frame", { Size = UDim2.fromOffset(10, 10), Position = c, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(150, 150, 160), ZIndex = 3, Parent = f }) -- steel rivet
		Kit.corner(nail, 99)
		new("UIStroke", { Color = Kit.C.woodDark, Thickness = 1, Parent = nail })
	end
	-- underground-punk touches: masking tape on the corners and a sprayed tag, like a flyer stuck on a city wall
	for _, t in ipairs({ { UDim2.new(0, 34, 0, 8), -32 }, { UDim2.new(1, -34, 0, 8), 32 } }) do
		local tape = new("Frame", { Size = UDim2.fromOffset(64, 18), Position = t[1], AnchorPoint = Vector2.new(0.5, 0.5), Rotation = t[2], BackgroundColor3 = Color3.fromRGB(236, 226, 200), BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 4, Parent = f })
		new("UIStroke", { Color = Kit.C.dim, Thickness = 1, Transparency = 0.7, Parent = tape })
	end
	local TAGS = { "SQUEAK!", "HAMS RULE", "NO CATS", "★ SPARK ★", "WHEEL 4 LIFE" }
	local tag = new("TextLabel", { Size = UDim2.fromOffset(150, 34), Position = UDim2.new(1, -24, 1, -22), AnchorPoint = Vector2.new(1, 1), Rotation = -8, BackgroundTransparency = 1, Font = Enum.Font.Bangers, TextScaled = true, Text = TAGS[math.random(1, #TAGS)], TextColor3 = math.random() < 0.5 and Kit.C.neonPink or Kit.C.neonCyan, TextTransparency = 0.55, ZIndex = 1, Parent = f })
	new("UIStroke", { Color = Kit.C.woodDark, Thickness = 1.5, Transparency = 0.7, Parent = tag })
	if (opts.sparkles or 0) > 0 then Kit.sparkles(f, math.min(4, opts.sparkles)) end
	if title then
		-- wooden sign hanging over the top edge
		local rib = new("Frame", { Size = UDim2.new(0.5, 0, 0, 46), Position = UDim2.new(0.5, 0, 0, -20), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Kit.C.wood, Parent = f, ZIndex = 3 })
		Kit.corner(rib, 10)
		Kit.gradient(rib, Color3.fromRGB(84, 86, 100), Color3.fromRGB(44, 44, 56), 90)
		new("UIStroke", { Color = Kit.C.woodDark, Thickness = 3, Parent = rib })
		for k = 1, 2 do
			new("Frame", { Size = UDim2.new(1, -16, 0, 1), Position = UDim2.new(0, 8, k / 3, 0), BackgroundColor3 = Kit.C.woodDark, BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 3, Parent = rib })
		end
		-- neon tube under the sign (the city's punk glow)
		local tube = new("Frame", { Size = UDim2.new(0.8, 0, 0, 4), Position = UDim2.new(0.5, 0, 1, 3), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Kit.C.neonPink, BorderSizePixel = 0, ZIndex = 4, Parent = rib })
		Kit.corner(tube, 2)
		new("UIStroke", { Color = Kit.C.neonPink, Thickness = 2, Transparency = 0.6, Parent = tube })
		Kit.text(rib, { Size = UDim2.new(1, -24, 1, -10), Position = UDim2.fromOffset(12, 5), Text = title, TextColor3 = Kit.C.cream, ZIndex = 4 })
		for _, x in ipairs({ 0, 1 }) do
			local leaf = Kit.text(rib, { Size = UDim2.fromOffset(26, 26), Position = UDim2.new(x, x == 0 and -14 or 14, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5), Text = "⚙", TextColor3 = Kit.C.gold, Stroke = false, ZIndex = 5 })
			leaf.Rotation = x == 0 and -20 or 20
		end
	end
	if opts.close then
		local x = Kit.button(f, "X", "red", UDim2.fromOffset(40, 40), UDim2.new(1, -8, 0, 8), opts.close)
		x.AnchorPoint = Vector2.new(1, 0)
		x.ZIndex = 6
	end
	return f
end

local STYLES = {
	pink = { Color3.fromRGB(255, 96, 190), Color3.fromRGB(190, 40, 140) }, -- neon pink
	cyan = { Color3.fromRGB(80, 224, 244), Color3.fromRGB(30, 140, 190) }, -- neon cyan
	gold = { Color3.fromRGB(255, 206, 90), Color3.fromRGB(214, 130, 30) }, -- sodium lamp
	green = { Color3.fromRGB(130, 236, 150), Color3.fromRGB(40, 160, 100) }, -- toxic green
	red = { Color3.fromRGB(255, 96, 100), Color3.fromRGB(176, 36, 56) }, -- warning red
	dark = { Color3.fromRGB(92, 94, 110), Color3.fromRGB(52, 52, 66) }, -- steel
}

function Kit.button(parent, text, style, size, pos, onClick)
	local st = STYLES[style or "pink"]
	local b = new("TextButton", { Size = size, Position = pos or UDim2.new(), BackgroundColor3 = Color3.new(1, 1, 1), AutoButtonColor = false, Text = "", Parent = parent })
	Kit.corner(b, 12)
	local g = Kit.gradient(b, st[1], st[2], 90)
	new("UIStroke", { Color = Kit.C.woodDark, Thickness = 2.5, Transparency = 0.1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b })
	local shine = new("Frame", { Size = UDim2.new(1, -10, 0.36, 0), Position = UDim2.fromOffset(5, 3), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.8, BorderSizePixel = 0, Parent = b })
	Kit.corner(shine, 10)
	-- stitched edge, like a cloth label
	local stitch = new("Frame", { Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4), BackgroundTransparency = 1, Parent = b })
	Kit.corner(stitch, 9)
	new("UIStroke", { Color = Kit.C.cream, Thickness = 1, Transparency = 0.55, Parent = stitch })
	local l = Kit.text(b, { Size = UDim2.new(1, -12, 1, -10), Position = UDim2.fromOffset(6, 5), Text = text, Name = "Label", TextColor3 = Kit.C.cream })
	local scale = new("UIScale", { Parent = b })
	b.MouseEnter:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 1.06 }):Play()
		Sounds.play("hover", 1 + math.random() * 0.1)
	end)
	b.MouseLeave:Connect(function() TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 1 }):Play() end)
	b.MouseButton1Click:Connect(function()
		scale.Scale = 0.9
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		Sounds.play("click")
		if onClick then onClick() end
	end)
	b:SetAttribute("Style", style)
	return b
end

-- coin / seed icon drawn with frames (emoji coins don't render everywhere)
function Kit.coin(parent, size, pos, kind)
	local c1 = kind == "seed" and Color3.fromRGB(140, 230, 90) or Kit.C.gold
	local c2 = kind == "seed" and Color3.fromRGB(60, 150, 40) or Color3.fromRGB(255, 140, 30)
	local f = new("Frame", { Size = UDim2.fromOffset(size, size), Position = pos, BackgroundColor3 = Color3.new(1, 1, 1), Parent = parent })
	Kit.corner(f, 99)
	Kit.gradient(f, c1, c2, 45)
	new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1.5, Parent = f })
	Kit.text(f, { Size = UDim2.fromScale(0.7, 0.7), Position = UDim2.fromScale(0.15, 0.15), Text = kind == "seed" and "S" or "★", Stroke = false, TextColor3 = Color3.new(1, 1, 1) })
	return f
end

---------------------------------------------------------------- item / weapon cards
-- decorative background per item family; built from frames so each family looks different
local PATTERNS = {}
local function dot(parent, x, y, s, color, transp, round, rot)
	local d = new("Frame", { Size = UDim2.fromOffset(s, s), Position = UDim2.fromScale(x, y), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = color, BackgroundTransparency = transp or 0.7, BorderSizePixel = 0, Rotation = rot or 0, Parent = parent })
	if round ~= false then Kit.corner(d, 99) end
	return d
end
PATTERNS.dots = function(p, c) for i = 0, 11 do dot(p, (i % 4) / 3 * 0.9 + 0.05, math.floor(i / 4) / 2 * 0.9 + 0.05, 10, c) end end
PATTERNS.holes = function(p, c) for i = 1, 7 do dot(p, ((i * 29) % 90) / 100 + 0.05, ((i * 47) % 90) / 100 + 0.05, 8 + i * 3, c, 0.6) end end
PATTERNS.petals = function(p, c) for i = 0, 7 do local a = i / 8 * math.pi * 2; dot(p, 0.5 + math.cos(a) * 0.32, 0.42 + math.sin(a) * 0.28, 26, c, 0.7) end end
PATTERNS.sparkles = function(p, c) for i = 1, 6 do Kit.star(p, UDim2.fromScale(((i * 31) % 90) / 100 + 0.05, ((i * 57) % 80) / 100 + 0.1), 14, c).ZIndex = 1 end end
PATTERNS.notes = function(p, c) for i = 0, 3 do dot(p, 0.15 + i * 0.23, 0.25 + (i % 2) * 0.35, 12, c, 0.5); dot(p, 0.15 + i * 0.23 + 0.04, 0.15 + (i % 2) * 0.35, 3, c, 0.5, false).Size = UDim2.fromOffset(3, 20) end end
PATTERNS.waves = function(p, c) for r = 0, 2 do for i = 0, 5 do dot(p, i / 5, 0.2 + r * 0.3 + (i % 2) * 0.05, 14, c, 0.75) end end end
PATTERNS.stripes = function(p, c) for i = 0, 5 do local s = dot(p, i / 5, 0.5, 10, c, 0.8, false, 30); s.Size = UDim2.new(0, 10, 1.6, 0) end end
PATTERNS.stitches = function(p, c) for i = 0, 9 do local s = dot(p, 0.05 + i * 0.1, 0.1, 4, c, 0.5, false); s.Size = UDim2.fromOffset(8, 3); local s2 = dot(p, 0.05 + i * 0.1, 0.9, 4, c, 0.5, false); s2.Size = UDim2.fromOffset(8, 3) end end
PATTERNS.rings = function(p, c) for i = 1, 3 do local r = dot(p, 0.5, 0.42, 30 * i, c, 1); new("UIStroke", { Color = c, Thickness = 2, Transparency = 0.5, Parent = r }) end end
PATTERNS.diamonds = function(p, c) for i = 0, 8 do dot(p, (i % 3) / 2 * 0.8 + 0.1, math.floor(i / 3) / 2 * 0.8 + 0.1, 14, c, 0.7, false, 45) end end
PATTERNS.sprinkles = function(p, c) for i = 1, 14 do local s = dot(p, ((i * 23) % 95) / 100, ((i * 41) % 95) / 100, 3, ({ Kit.C.pink, Kit.C.cyan, Kit.C.gold })[i % 3 + 1], 0.2, true, i * 40); s.Size = UDim2.fromOffset(10, 3) end end
PATTERNS.swirl = function(p, c) for i = 0, 10 do local a = i * 0.7; dot(p, 0.5 + math.cos(a) * i * 0.035, 0.42 + math.sin(a) * i * 0.03, 6 + i, c, 0.7) end end
PATTERNS.hearts = function(p, c) for i = 0, 3 do local x, y = 0.2 + (i % 2) * 0.6, 0.2 + math.floor(i / 2) * 0.5; dot(p, x - 0.04, y, 14, c, 0.6); dot(p, x + 0.04, y, 14, c, 0.6); dot(p, x, y + 0.06, 14, c, 0.6, false, 45) end end
PATTERNS.stars = function(p, c) for i = 1, 5 do Kit.star(p, UDim2.fromScale(((i * 37) % 90) / 100 + 0.05, ((i * 61) % 80) / 100 + 0.1), 18, c).ZIndex = 1 end end
PATTERNS.facets = function(p, c) for i = 0, 3 do dot(p, 0.25 + (i % 2) * 0.5, 0.25 + math.floor(i / 2) * 0.4, 40, c, 0.85, false, 45) end end
PATTERNS.chevrons = function(p, c) for i = 0, 3 do local a = dot(p, 0.4, 0.15 + i * 0.22, 6, c, 0.6, false, 35); a.Size = UDim2.fromOffset(40, 6); local b = dot(p, 0.6, 0.15 + i * 0.22, 6, c, 0.6, false, -35); b.Size = UDim2.fromOffset(40, 6) end end
PATTERNS.bolts = function(p, c) for i = 0, 2 do for k = 0, 2 do local s = dot(p, 0.2 + i * 0.3 + (k % 2) * 0.05, 0.2 + k * 0.25, 5, c, 0.5, false, 25); s.Size = UDim2.fromOffset(5, 26) end end end
PATTERNS.paws = function(p, c) for i = 0, 2 do local x, y = 0.2 + i * 0.3, 0.3 + (i % 2) * 0.35; dot(p, x, y, 16, c, 0.6); for t = -1, 1 do dot(p, x + t * 0.06, y - 0.12, 7, c, 0.6) end end end
PATTERNS.pixels = function(p, c) for i = 0, 15 do if (i * 7) % 3 ~= 0 then dot(p, (i % 4) / 4 + 0.12, math.floor(i / 4) / 4 + 0.12, 12, c, 0.75, false) end end end

-- colour each description line: bonuses green, drawbacks red, special effects gold
local function richDesc(desc)
	local out = {}
	for line in string.gmatch(desc or "", "[^\n]+") do
		local col = "#E8DDF5"
		if line:sub(1, 1) == "+" then col = "#7CFFB0"
		elseif line:sub(1, 1) == "-" then col = "#FF7A9A"
		elseif line:find("★") then col = "#FFD866" end
		line = line:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
		table.insert(out, string.format('<font color="%s">%s</font>', col, line))
	end
	return table.concat(out, "\n")
end
Kit.richDesc = richDesc

function Kit.itemCard(parent, opts)
	-- opts: tier, icon, badge, pattern, name, desc, size, pos, price, onBuy, sold, locked, onLock, kindLabel
	local tier = Rarity.Tiers[opts.tier or 1]
	local tn = opts.tier or 1
	local card = new("Frame", { Size = opts.size or UDim2.fromOffset(200, 300), Position = opts.pos or UDim2.new(), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, Parent = parent })
	Kit.corner(card, 16)
	Kit.gradient(card, tier.glow:Lerp(Kit.C.panel, 0.45), Kit.C.bg, 160)
	-- frame gets fancier with rarity
	if tn >= 4 then
		Kit.glowStroke(card, 5, tier.color, Color3.fromRGB(255, 120, 220))
	elseif tn == 3 then
		Kit.glowStroke(card, 4, tier.color, Color3.new(1, 1, 1))
	else
		new("UIStroke", { Color = tier.color, Thickness = tn == 2 and 3 or 2, Parent = card })
	end
	-- rarity ribbon across the top
	local rib = new("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 4, Parent = card })
	Kit.gradient(rib, tier.color, tier.glow, 0)
	local ribText = (opts.kindLabel and (opts.kindLabel .. " · ") or "") .. tier.name .. "  " .. string.rep("★", tier.stars)
	Kit.text(rib, { Size = UDim2.new(1, -12, 1, -6), Position = UDim2.fromOffset(6, 3), Text = ribText, ZIndex = 5, TextColor3 = Color3.new(1, 1, 1) })
	-- art box with the family pattern and big icon
	local art = new("Frame", { Size = UDim2.new(1, -16, 0, 108), Position = UDim2.fromOffset(8, 32), BackgroundColor3 = tier.glow:Lerp(Color3.new(0, 0, 0), 0.55), ClipsDescendants = true, Parent = card })
	Kit.corner(art, 12)
	local pat = PATTERNS[opts.pattern or "dots"] or PATTERNS.dots
	pat(art, tier.color)
	if tn >= 3 then
		-- spinning light behind the icon for epic+
		local rays = new("Frame", { Size = UDim2.fromOffset(240, 240), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Parent = art })
		for i = 0, 4 do
			local r = new("Frame", { Size = UDim2.new(0, 26, 1, 0), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = i * 36, BackgroundColor3 = tier.color, BackgroundTransparency = 0.6, BorderSizePixel = 0, Parent = rays })
			new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.3), NumberSequenceKeypoint.new(1, 1) }), Rotation = 90, Parent = r })
		end
		task.spawn(function()
			while rays.Parent do
				rays.Rotation = (rays.Rotation + (tn >= 4 and 1.2 or 0.6)) % 360
				RunService.RenderStepped:Wait()
			end
		end)
	end
	local iconL = Kit.text(art, { Size = UDim2.fromScale(0.62, 0.86), Position = UDim2.fromScale(0.19, 0.07), Text = opts.icon or "?", Stroke = false, ZIndex = 3 })
	if opts.badge then
		local b = new("Frame", { Size = UDim2.fromOffset(36, 36), Position = UDim2.new(1, -8, 0, 34), AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = Kit.C.bg, ZIndex = 6, Parent = card })
		Kit.corner(b, 99)
		new("UIStroke", { Color = tier.color, Thickness = 2, Parent = b })
		Kit.text(b, { Size = UDim2.fromScale(0.8, 0.8), Position = UDim2.fromScale(0.1, 0.1), Text = opts.badge, Stroke = false, ZIndex = 7 })
	end
	if tn >= 2 then Kit.sparkles(card, tn * 2, tier.color) end
	-- name: big and clear
	Kit.text(card, { Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 146), Text = opts.name, TextWrapped = true, TextColor3 = tn >= 3 and tier.color:Lerp(Color3.new(1, 1, 1), 0.35) or Kit.C.text })
	-- stats: fixed readable size, coloured per line
	local d = new("TextLabel", { Size = UDim2.new(1, -16, 1, -230), Position = UDim2.fromOffset(8, 176), BackgroundColor3 = Color3.fromRGB(15, 5, 30), BackgroundTransparency = 0.35, Font = Enum.Font.GothamBold, TextSize = 17, TextWrapped = true, RichText = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = Kit.C.text, Text = richDesc(opts.desc), Parent = card })
	Kit.corner(d, 8)
	new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), Parent = d })
	if opts.price then
		local buy = Kit.button(card, opts.sold and "ขายแล้ว" or ("S " .. opts.price), opts.sold and "dark" or "gold", UDim2.new(1, opts.onLock and -60 or -16, 0, 42), UDim2.new(0, 8, 1, -50), function()
			if not opts.sold and opts.onBuy then opts.onBuy() end
		end)
		buy.ZIndex = 3
		if opts.onLock then
			local lk = Kit.button(card, opts.locked and "🔒" or "🔓", opts.locked and "cyan" or "dark", UDim2.fromOffset(44, 42), UDim2.new(1, -52, 1, -50), opts.onLock)
			lk.ZIndex = 3
		end
	end
	if opts.sold then
		card.BackgroundTransparency = 0.5
		local stamp = Kit.text(card, { Size = UDim2.fromOffset(170, 50), Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = -18, Text = "SOLD", TextColor3 = Kit.C.red, ZIndex = 8 })
		stamp.TextTransparency = 0.1
	end
	return card
end

-- 3D preview of a model inside a frame (used for pets)
function Kit.viewport(parent, model, size, pos, spin)
	local vp = new("ViewportFrame", { Size = size, Position = pos or UDim2.new(), BackgroundTransparency = 1, LightColor = Color3.fromRGB(255, 240, 255), Ambient = Color3.fromRGB(180, 160, 200), Parent = parent })
	local cam = new("Camera", { FieldOfView = 35, Parent = vp })
	vp.CurrentCamera = cam
	model.Parent = vp
	local cf, ext = model:GetBoundingBox()
	local dist = math.max(ext.X, ext.Y, ext.Z) * 1.9
	local angle = 0
	local function place()
		cam.CFrame = CFrame.new(cf.Position + Vector3.new(math.sin(angle) * dist, dist * 0.25, -math.cos(angle) * dist), cf.Position)
	end
	place()
	if spin then
		task.spawn(function()
			while vp.Parent do
				angle += 0.03
				place()
				task.wait(1 / 30)
			end
		end)
	end
	return vp
end

return Kit
