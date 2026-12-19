-- Hit feedback drawn on this client (the server only sends batched hits, see RunManager.flushHits):
--  * damage numbers that pop in, float up and fade out, fanned out in an arc so fast hits don't stack
--  * size + colour by type: normal white, crit big gold "!", heal green, damage taken red, miss cyan
--  * a quick white flash on the enemy that got hit
--  * the white "lag" chunk on enemy HP bars that lingers, then drains to the real value
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local Hits = {}
Hits.reduced = function() return false end -- set by the client (effects-off toggle)

local COLORS = {
	[1] = Color3.fromRGB(255, 255, 255),
	[2] = Color3.fromRGB(255, 214, 60),
	[3] = Color3.fromRGB(120, 255, 150),
	[4] = Color3.fromRGB(255, 70, 80),
	[5] = Color3.fromRGB(140, 255, 255),
	[6] = Color3.fromRGB(205, 130, 255),
}
local SIZE = { [1] = 26, [2] = 40, [3] = 28, [4] = 32, [5] = 26, [6] = 26 }

local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function short(n)
	if n >= 1e9 then return string.format("%.1fB", n / 1e9) end
	if n >= 1e6 then return string.format("%.1fM", n / 1e6) end
	if n >= 1e4 then return string.format("%.1fK", n / 1e3) end
	return tostring(math.floor(n))
end

---------------------------------------------------------------- number pool (local parts + billboards, reused)
local anchor = Instance.new("Part")
anchor.Name = "HitAnchor"
anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
anchor.Transparency = 1
anchor.Size = Vector3.one * 0.2
anchor.Position = Vector3.new(0, -500, 0)
anchor.Parent = workspace

local pool, MAX_NUMBERS = {}, 60
local live = 0
local function make()
	local att = Instance.new("Attachment")
	att.Parent = anchor
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(160, 50)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 140
	gui.LightInfluence = 0
	gui.Adornee = att
	gui.Enabled = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = false
	label.TextStrokeTransparency = 0
	label.TextStrokeColor3 = Color3.fromRGB(30, 10, 30)
	label.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = label
	return { att = att, gui = gui, label = label, scale = scale }
end
local function take()
	if live >= MAX_NUMBERS then return nil end
	live += 1
	return table.remove(pool) or make()
end
local function give(it)
	live -= 1
	it.gui.Enabled = false
	table.insert(pool, it)
end

local fan = 0
function Hits.number(pos, text, kind)
	local it = take()
	if not it then return end
	kind = kind or 1
	-- fan the numbers out on an arc around the hit point (no overlapping stacks)
	fan = (fan + 1) % 6
	local a = (fan - 2.5) * 0.45
	it.att.WorldPosition = pos + Vector3.new(math.sin(a) * 1.6, 0, math.cos(a) * 0.4)
	it.gui.StudsOffset = Vector3.zero
	it.label.Text = text
	it.label.TextColor3 = COLORS[kind] or COLORS[1]
	it.label.TextSize = SIZE[kind] or 26
	it.label.TextTransparency = 0
	it.label.TextStrokeTransparency = 0
	it.scale.Scale = 0.3
	it.gui.Enabled = true
	-- pop: overshoot then settle, float up, then fade
	tween(it.scale, 0.09, { Scale = kind == 2 and 1.45 or 1.2 }, Enum.EasingStyle.Back)
	task.delay(0.09, function() tween(it.scale, 0.12, { Scale = 1 }) end)
	tween(it.gui, 0.7, { StudsOffset = Vector3.new(math.sin(a) * 0.8, kind == 2 and 3.2 or 2.4, 0) }, Enum.EasingStyle.Quad)
	task.delay(0.4, function()
		tween(it.label, 0.3, { TextTransparency = 1, TextStrokeTransparency = 1 })
	end)
	task.delay(0.72, function() give(it) end)
end

---------------------------------------------------------------- white hit flash (pooled Highlights; Roblox shows at most 31)
local flashPool, MAX_FLASH = {}, 12
local flashing = {} -- [model] = highlight
for i = 1, MAX_FLASH do
	local h = Instance.new("Highlight")
	h.Name = "HitFlash"
	h.FillColor = Color3.new(1, 1, 1)
	h.OutlineTransparency = 1
	h.FillTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Enabled = false
	h.Parent = anchor
	flashPool[i] = h
end
function Hits.flash(model)
	if not (model and model.Parent) or flashing[model] then return end
	local h = table.remove(flashPool)
	if not h then return end
	flashing[model] = h
	h.Adornee = model
	h.FillTransparency = 0.15
	h.Enabled = true
	tween(h, 0.14, { FillTransparency = 1 })
	task.delay(0.15, function()
		h.Enabled = false
		h.Adornee = nil
		flashing[model] = nil
		table.insert(flashPool, h)
	end)
end

---------------------------------------------------------------- enemy HP bar: lingering white chunk
local lagTarget = {} -- [lag frame] = latest fraction
function Hits.bar(model, frac)
	local root = model and model.PrimaryPart
	local gui = root and root:FindFirstChildOfClass("BillboardGui")
	local bg = gui and gui:FindFirstChild("HpBar")
	local lag = bg and bg:FindFirstChild("Lag")
	if not lag then return end
	local first = lagTarget[lag] == nil
	lagTarget[lag] = frac
	if not first then return end -- a drain is already scheduled, it will pick up the newest value
	task.delay(0.28, function()
		local f = lagTarget[lag]
		lagTarget[lag] = nil
		if lag.Parent then tween(lag, 0.35, { Size = UDim2.fromScale(f or 0, 1) }) end
	end)
end

---------------------------------------------------------------- incoming batches
function Hits.onBatch(list)
	local reduced = Hits.reduced()
	for _, h in ipairs(list) do
		if h.m and h.f then Hits.bar(h.m, h.f) end
		if not reduced then
			if h.m then Hits.flash(h.m) end
			if h.t then
				Hits.number(h.p, h.t, h.k)
			elseif h.v and h.v > 0 then
				Hits.number(h.p, short(h.v) .. (h.k == 2 and "!" or ""), h.k)
			end
		elseif h.k ~= 1 then
			-- effects off: no flashes and no ordinary numbers, but crits, damage taken, misses and
			-- stolen stats still show (they were always visible before this change too)
			Hits.number(h.p, h.t or (short(h.v or 0) .. (h.k == 2 and "!" or "")), h.k)
		end
	end
end

return Hits
