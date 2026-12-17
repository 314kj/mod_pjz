-- Juicy UI feedback: bursts, flying icons, punchy counters, big banners, screen flashes.
local Num = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Num"))
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Kit = require(script.Parent.Kit)
local C, new = Kit.C, Kit.new

local FX = {}
FX.layer = nil -- set by the client: a full-screen frame on top of everything

local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
FX.tween = tween

-- position of a gui object's centre inside FX.layer coordinates
local function centreOf(obj)
	local layer = FX.layer
	local scale = layer:FindFirstChildOfClass("UIScale")
	local s = scale and scale.Scale or 1
	local p = obj.AbsolutePosition + obj.AbsoluteSize / 2 - layer.AbsolutePosition
	return UDim2.fromOffset(p.X / s, p.Y / s)
end
FX.centreOf = centreOf

-- star/confetti burst at a gui position
function FX.burst(pos, colors, count, power)
	if FX.reduced then return end
	colors = colors or { C.pink, C.cyan, C.gold, Color3.new(1, 1, 1) }
	count = count or 14
	power = power or 120
	for i = 1, count do
		local col = colors[(i % #colors) + 1]
		local piece
		if i % 3 == 0 then
			piece = Kit.star(FX.layer, pos, math.random(14, 24), col)
		else
			piece = new("Frame", { Size = UDim2.fromOffset(math.random(6, 12), math.random(4, 8)), Position = pos, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = col, BorderSizePixel = 0, Rotation = math.random(0, 360), ZIndex = 50, Parent = FX.layer })
			Kit.corner(piece, 3)
		end
		piece.ZIndex = 50
		local a = math.random() * math.pi * 2
		local d = power * (0.5 + math.random() * 0.8)
		local target = pos + UDim2.fromOffset(math.cos(a) * d, math.sin(a) * d)
		tween(piece, 0.55 + math.random() * 0.3, { Position = target, Rotation = piece.Rotation + math.random(-200, 200) }, Enum.EasingStyle.Quart)
		task.delay(0.45, function()
			if piece.Parent then
				tween(piece, 0.35, { Size = UDim2.fromOffset(0, 0) })
				task.delay(0.36, function() piece:Destroy() end)
			end
		end)
	end
	-- expanding glow ring
	local ring = new("Frame", { Size = UDim2.fromOffset(10, 10), Position = pos, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 49, Parent = FX.layer })
	Kit.corner(ring, 999)
	local st = new("UIStroke", { Color = colors[1], Thickness = 6, Parent = ring })
	tween(ring, 0.45, { Size = UDim2.fromOffset(power * 1.6, power * 1.6) })
	tween(st, 0.45, { Transparency = 1, Thickness = 1 })
	task.delay(0.5, function() ring:Destroy() end)
end

-- an icon (emoji text or coin) that flies from one place to a target gui, then pops the target
function FX.flyTo(fromPos, target, icon, color, onArrive)
	local l = Kit.text(FX.layer, { Size = UDim2.fromOffset(36, 36), Position = fromPos, AnchorPoint = Vector2.new(0.5, 0.5), Text = icon or "S", TextColor3 = color or C.gold, ZIndex = 60 })
	local to = centreOf(target)
	local mid = UDim2.new(0, (fromPos.X.Offset + to.X.Offset) / 2 + math.random(-80, 80), 0, math.min(fromPos.Y.Offset, to.Y.Offset) - math.random(40, 120))
	local tw = tween(l, 0.25, { Position = mid, Size = UDim2.fromOffset(48, 48) }, Enum.EasingStyle.Sine)
	tw.Completed:Once(function()
		local tw2 = tween(l, 0.3, { Position = to, Size = UDim2.fromOffset(22, 22) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tw2.Completed:Once(function()
			l:Destroy()
			FX.punch(target)
			if onArrive then onArrive() end
		end)
	end)
end

-- squash-and-stretch pop on any gui object (adds a UIScale if missing)
function FX.punch(obj, amount)
	if not obj or not obj.Parent then return end
	local sc = obj:FindFirstChild("PunchScale") or new("UIScale", { Name = "PunchScale", Parent = obj })
	sc.Scale = 1 + (amount or 0.25)
	tween(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Elastic)
end

-- number that ticks up with a flash
local counting = {}
function FX.countTo(label, from, to, prefix)
	prefix = prefix or ""
	counting[label] = (counting[label] or 0) + 1
	local id = counting[label]
	local start = os.clock()
	local dur = math.clamp(math.abs(to - from) / 200, 0.25, 1.2)
	local baseColor = label.TextColor3
	label.TextColor3 = Color3.new(1, 1, 1)
	task.spawn(function()
		while os.clock() - start < dur do
			if counting[label] ~= id then return end
			local t = (os.clock() - start) / dur
			label.Text = prefix .. Num.short(math.floor(from + (to - from) * (1 - (1 - t) ^ 3)))
			RunService.RenderStepped:Wait()
		end
		if counting[label] == id then
			label.Text = prefix .. Num.short(to)
			tween(label, 0.4, { TextColor3 = baseColor })
		end
	end)
end

-- floating "+12" text that rises and fades
function FX.floatText(pos, text, color, size)
	local l = Kit.text(FX.layer, { Size = UDim2.fromOffset(160, size or 34), Position = pos, AnchorPoint = Vector2.new(0.5, 0.5), Text = text, TextColor3 = color or C.gold, ZIndex = 55 })
	FX.punch(l, 0.6)
	tween(l, 0.9, { Position = pos - UDim2.fromOffset(0, 60), TextTransparency = 1 })
	task.delay(0.95, function() l:Destroy() end)
end

-- full-screen colour flash
FX.reduced = false -- "effects off" setting: skip flashes and bursts
function FX.flash(color, strength)
	if FX.reduced then return end
	local f = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color or Color3.new(1, 1, 1), BackgroundTransparency = 1 - (strength or 0.35), ZIndex = 40, Parent = FX.layer })
	tween(f, 0.4, { BackgroundTransparency = 1 })
	task.delay(0.45, function() f:Destroy() end)
end

-- giant slam-in banner with light rays ("WAVE 5", "LEVEL UP!", "CLEAR!")
local function showBanner(text, sub, color)
	color = color or C.pink
	local holder = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 45, Parent = FX.layer })
	local rays = new("Frame", { Size = UDim2.fromOffset(900, 900), Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 45, Parent = holder })
	for i = 0, 5 do
		local r = new("Frame", { Size = UDim2.new(0, 60, 1, 0), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = i * 30, BackgroundColor3 = color, BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 45, Parent = rays })
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.3), NumberSequenceKeypoint.new(1, 1) }), Rotation = 90, Parent = r })
	end
	tween(rays, 1.6, { Rotation = 60 }, Enum.EasingStyle.Linear)
	local box = new("Frame", { Size = UDim2.fromOffset(720, 150), Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 46, Parent = holder })
	local sc = new("UIScale", { Scale = 3, Parent = box })
	local t = Kit.text(box, { Size = UDim2.new(1, 0, 0.7, 0), Text = text, TextColor3 = Color3.new(1, 1, 1), ZIndex = 47 })
	local stroke = t:FindFirstChildOfClass("UIStroke")
	if stroke then stroke.Color = color stroke.Thickness = 5 end
	Kit.gradient(t, Color3.new(1, 1, 1), color:Lerp(Color3.new(1, 1, 1), 0.4), 90)
	if sub then Kit.text(box, { Size = UDim2.new(1, 0, 0.3, 0), Position = UDim2.fromScale(0, 0.7), Text = sub, TextColor3 = C.gold, ZIndex = 47 }) end
	tween(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	FX.burst(UDim2.new(0.5, 0, 0.42, 0), { color, C.gold, Color3.new(1, 1, 1) }, 22, 260)
	task.delay(1.4, function()
		tween(sc, 0.3, { Scale = 0.2 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		for _, d in ipairs(holder:GetDescendants()) do
			if d:IsA("TextLabel") then tween(d, 0.3, { TextTransparency = 1 }) end
			if d:IsA("Frame") and d.BackgroundTransparency < 1 then tween(d, 0.3, { BackgroundTransparency = 1 }) end
		end
		task.delay(0.35, function() holder:Destroy() end)
	end)
end

-- banners queue up so LEVEL UP / CLEAR / BOSS never draw on top of each other
local bannerQueue, bannerBusy = {}, false
function FX.banner(text, sub, color)
	-- the same banner twice in a row (e.g. two level-ups at once) becomes one with a counter
	local last = bannerQueue[#bannerQueue]
	if last and last[1] == text then
		last.count = (last.count or 1) + 1
		return
	end
	table.insert(bannerQueue, { text, sub, color })
	if bannerBusy then return end
	bannerBusy = true
	task.spawn(function()
		while #bannerQueue > 0 do
			local b = table.remove(bannerQueue, 1)
			showBanner(b.count and (b[1] .. " x" .. b.count) or b[1], b[2], b[3])
			task.wait(1.75)
		end
		bannerBusy = false
	end)
end

-- shimmering light sweep across a frame (store cards, best-value badges)
function FX.shine(frame, period)
	local s = new("Frame", { Size = UDim2.new(0.25, 0, 1.6, 0), Position = UDim2.new(-0.4, 0, -0.3, 0), Rotation = 20, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.7, BorderSizePixel = 0, ZIndex = (frame.ZIndex or 1) + 2, Parent = frame })
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 1) }), Parent = s })
	frame.ClipsDescendants = true
	task.spawn(function()
		while s.Parent do
			s.Position = UDim2.new(-0.4, 0, -0.3, 0)
			tween(s, 0.9, { Position = UDim2.new(1.2, 0, -0.3, 0) }, Enum.EasingStyle.Sine)
			task.wait((period or 3) + math.random())
		end
	end)
end

-- gentle idle bob for important buttons ("buy me!")
function FX.bob(obj, amount)
	local base = obj.Position
	task.spawn(function()
		while obj.Parent do
			tween(obj, 0.7, { Position = base - UDim2.fromOffset(0, amount or 4) }, Enum.EasingStyle.Sine)
			task.wait(0.7)
			tween(obj, 0.7, { Position = base }, Enum.EasingStyle.Sine)
			task.wait(0.7)
		end
	end)
end

-- big soft pulsing glow in the middle of a full-screen frame (reveals)
function FX.glow(parent, color, z)
	local g = new("Frame", { Size = UDim2.fromOffset(700, 700), Position = UDim2.fromScale(0.5, 0.45), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = color, BackgroundTransparency = 0.2, ZIndex = z or 1, Parent = parent })
	Kit.corner(g, 999)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.5, 0.75), NumberSequenceKeypoint.new(1, 1) }), Parent = g }).Rotation = 0
	-- radial look: a second, smaller, brighter core
	local core = new("Frame", { Size = UDim2.fromScale(0.45, 0.45), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.75, ZIndex = z or 1, Parent = g })
	Kit.corner(core, 999)
	g.BackgroundTransparency = 0.7
	task.spawn(function()
		while g.Parent do
			tween(g, 0.9, { Size = UDim2.fromOffset(780, 780) }, Enum.EasingStyle.Sine)
			task.wait(0.9)
			tween(g, 0.9, { Size = UDim2.fromOffset(660, 660) }, Enum.EasingStyle.Sine)
			task.wait(0.9)
		end
	end)
	Kit.sparkles(parent, 14, color)
	return g
end

-- spinning light rays behind a frame (store hero, rare reveals)
function FX.rays(parent, color, size, z)
	local rays = new("Frame", { Size = UDim2.fromOffset(size or 400, size or 400), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = z or 1, Parent = parent })
	for i = 0, 4 do
		local r = new("Frame", { Size = UDim2.new(0, 40, 1, 0), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = i * 36, BackgroundColor3 = color or C.gold, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = z or 1, Parent = rays })
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1) }), Rotation = 90, Parent = r })
	end
	task.spawn(function()
		while rays.Parent do
			rays.Rotation = (rays.Rotation + 0.4) % 360
			RunService.RenderStepped:Wait()
		end
	end)
	return rays
end

return FX
