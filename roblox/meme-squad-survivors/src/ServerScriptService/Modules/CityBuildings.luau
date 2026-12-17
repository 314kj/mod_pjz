-- Hamster City building archetypes (design spec by the art-direction pass, 2026-12-17).
-- Eight standalone builders, all from primitive Parts. Origin = centre of the footprint at ground,
-- the street face is -Z of the given CFrame. Each builder returns (mainPart, height).
--   A1 Habitat-Stack Tenement   A2 Avenue Arcade Block   A3 Seed Street Shophouse   A4 Bottle Tower
--   A5 Nutshell Dome Burrow     A6 Stilt Wharf House     A7 Wheelworks Shed         A8 Gatehouse Bridge
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Build = require(ReplicatedStorage.Shared.Build)

local CB = {}
CB.neonSign = nil -- set by LobbyCity: function(parent, cf, size, text, color, sub)

local M = Enum.Material
local NEON = M.Neon
local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local FH = 9
local rgb = Color3.fromRGB

local C = {
	soot = rgb(88, 62, 58), plum = rgb(96, 70, 84), sand = rgb(150, 120, 95), red = rgb(110, 64, 58),
	rust = rgb(120, 72, 48), iron = rgb(70, 66, 68), teal = rgb(62, 98, 92), mustard = rgb(150, 120, 60), pink = rgb(140, 84, 80),
	wood = rgb(92, 64, 44), drift = rgb(104, 96, 88), brass = rgb(150, 110, 55), dark = rgb(30, 27, 32),
	dim = rgb(150, 88, 38), bright = rgb(235, 160, 80), cream = rgb(200, 180, 130), tealLit = rgb(90, 150, 150),
	woodDark = rgb(70, 48, 34),
}
local function pick(rng, list) return list[rng:NextInteger(1, #list)] end

local function P(parent, props)
	props.Parent = parent
	props.Anchored = true
	if props.CanCollide == nil then props.CanCollide = false end
	local p = Build.part(props)
	return p
end
local function W(parent, props)
	local p = Instance.new("WedgePart")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	p.Parent = parent
	return p
end
-- solid block / cylinders (vertical, toward the street, along X) / ball
local function blk(par, cf, size, mat, col, coll, extra)
	local t = { Size = size, CFrame = cf, Material = mat, Color = col, CanCollide = coll or false }
	if extra then for k, v in pairs(extra) do t[k] = v end end
	return P(par, t)
end
local function cylV(par, cf, dia, h, mat, col, coll, extra)
	return blk(par, cf * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(h, dia, dia), mat, col, coll, extra and (function() extra.Shape = CYL return extra end)() or { Shape = CYL })
end
local function cylZ(par, cf, dia, len, mat, col, coll, extra)
	extra = extra or {}
	extra.Shape = CYL
	return blk(par, cf * CFrame.Angles(0, math.pi / 2, 0), Vector3.new(len, dia, dia), mat, col, coll, extra)
end
local function cylX(par, cf, dia, len, mat, col, coll, extra)
	extra = extra or {}
	extra.Shape = CYL
	return blk(par, cf, Vector3.new(len, dia, dia), mat, col, coll, extra)
end
local function ball(par, cf, dia, mat, col, extra)
	extra = extra or {}
	extra.Shape = BALL
	return blk(par, cf, Vector3.new(dia, dia, dia), mat, col, false, extra)
end

---------------------------------------------------------------- shared modules
local function litColour(rng, st)
	local r = rng:NextNumber()
	if r < 0.55 then return C.dim end
	if r < 0.75 then return C.cream end
	if r < 0.9 and not st.bright then st.bright = true return C.bright end
	if r >= 0.9 then return C.tealLit end
	return C.dim
end
-- window on a face: cf = centre of the window on the wall surface, facing -Z (out of the wall)
local function win(par, cf, rng, st)
	if rng:NextNumber() < 0.3 then
		blk(par, cf * CFrame.new(0, 0, -0.1), Vector3.new(2.8, 3.8, 0.4), M.Metal, C.dark)
		blk(par, cf * CFrame.new(0, 0, -0.3), Vector3.new(2.2, 3.2, 0.2), NEON, litColour(rng, st))
	elseif rng:NextNumber() < 0.5 then
		blk(par, cf * CFrame.new(0, 0, -0.1), Vector3.new(2.8, 3.8, 0.4), M.Glass, C.dark, false, { Reflectance = 0.15 })
	else
		blk(par, cf * CFrame.new(0, 0, -0.1), Vector3.new(2.8, 3.8, 0.4), M.WoodPlanks, C.drift)
	end
end
local function port(par, cf, rng, st, litChance)
	cylZ(par, cf * CFrame.new(0, 0, -0.15), 3, 0.5, M.Metal, C.dark)
	if rng:NextNumber() < (litChance or 0.35) then cylZ(par, cf * CFrame.new(0, 0, -0.3), 2.3, 0.6, NEON, litColour(rng, st)) end
end
-- window grid on a face of width ww: base = face centre at ground level of the face, facing -Z
local function grid(par, base, ww, floors, rng, st, fromFloor, skipMid)
	local cols = ww < 17 and { -0.25 * ww, 0.25 * ww } or { 0, -0.3 * ww, 0.3 * ww }
	for f = fromFloor or 1, floors do
		for _, x in ipairs(cols) do
			if not (skipMid and x == 0) and rng:NextNumber() > 0.15 then
				win(par, base * CFrame.new(x, (f - 1) * FH + 4.8, 0), rng, st)
			end
		end
	end
end
local function door(par, cf, scale)
	local s = scale or 1
	cylZ(par, cf * CFrame.new(0, 3.2 * s, 0.05), 7.2 * s, 0.3, M.Metal, C.brass)
	cylZ(par, cf * CFrame.new(0, 3.2 * s, -0.1), 6.4 * s, 0.5, M.WoodPlanks, C.wood)
end
local function band(par, cf, ww, dd, rng)
	blk(par, cf, Vector3.new(ww + 0.6, 0.6, dd + 0.6), M.Metal, rng:NextNumber() < 0.3 and C.brass or C.iron)
end
local function chimney(par, cf)
	cylV(par, cf * CFrame.new(0, 2.5, 0), 1.4, 5, M.Metal, C.rust)
	cylV(par, cf * CFrame.new(0, 5.2, 0), 2, 0.6, M.Metal, C.brass)
end
local function sacks(par, cf, n)
	for i = 1, n do
		local c = cf * CFrame.new((i - (n + 1) / 2) * 2.6, 1.3, 0)
		cylV(par, c, 2.4, 2.6, M.Fabric, C.sand, true)
		ball(par, c * CFrame.new(0, 1.6, 0), 1.2, M.Fabric, C.sand:Lerp(C.wood, 0.3))
	end
end
local function lantern(par, cf, light)
	local l = ball(par, cf, 1, NEON, C.dim, { Transparency = 0.1 })
	if light then Build.light(l, rgb(255, 150, 70), 14, 0.6) end
	return l
end
local function sign(par, cf, w, shop)
	if shop and CB.neonSign then
		CB.neonSign(par, cf * CFrame.Angles(0, math.pi, 0), Vector2.new(math.min(w, 9), 2.2), shop[1], shop[2], shop[3])
	else
		blk(par, cf, Vector3.new(math.min(w, 8), 2, 0.4), M.Metal, C.iron)
	end
end
-- roof props (A1)
local function bottleTank(par, cf)
	blk(par, cf * CFrame.new(0, 0.75, 0), Vector3.new(4, 1.5, 4), M.WoodPlanks, C.wood)
	cylV(par, cf * CFrame.new(0, 4.5, 0), 4.5, 6, M.Glass, C.tealLit, false, { Transparency = 0.4 })
	cylV(par, cf * CFrame.new(0, 3.4, 0), 3.9, 3.5, M.SmoothPlastic, C.teal)
	cylV(par, cf * CFrame.new(0, 8.1, 0), 2.4, 1.2, M.Metal, C.brass)
	cylX(par, cf * CFrame.new(2.5, 1.6, 0) * CFrame.Angles(0, 0, math.rad(35)), 0.6, 3, M.Metal, C.iron)
end
local function roofWheel(par, cf)
	cylX(par, cf * CFrame.new(0, 4.2, 0), 7, 1.8, M.Metal, C.mustard)
	cylX(par, cf * CFrame.new(0, 4.2, 0), 5.8, 1.9, M.SmoothPlastic, C.dark)
	cylX(par, cf * CFrame.new(0, 4.2, 0), 0.6, 3.4, M.Metal, C.brass)
	W(par, { Size = Vector3.new(0.6, 4.2, 3), CFrame = cf * CFrame.new(1.4, 2.1, -1.5), Material = M.Metal, Color = C.iron })
	W(par, { Size = Vector3.new(0.6, 4.2, 3), CFrame = cf * CFrame.new(1.4, 2.1, 1.5) * CFrame.Angles(0, math.pi, 0), Material = M.Metal, Color = C.iron })
end
local function gearOn(par, cf)
	cylX(par, cf, 5, 0.6, M.Metal, C.brass)
	blk(par, cf * CFrame.Angles(math.rad(45), 0, 0), Vector3.new(0.6, 6, 1.2), M.Metal, C.brass)
end

---------------------------------------------------------------- A1 Habitat-Stack Tenement
local function A1(par, cf, w, d, F, rng, o)
	local st, hw, hd = {}, w / 2, d / 2
	local s = rng:NextNumber() < 0.5 and 1 or -1
	F = math.clamp(F, 2, 7)
	local plinth = blk(par, cf * CFrame.new(0, 4.5, 0), Vector3.new(w, 9, d), M.Brick, pick(rng, { C.soot, C.plum, C.red }), true)
	band(par, cf * CFrame.new(0, 9, 0), w, d, rng)
	door(par, cf * CFrame.new(-0.25 * w * s, 0, -hd))
	blk(par, cf * CFrame.new(-0.25 * w * s, 0.25, -hd - 1), Vector3.new(7, 0.5, 2), M.Slate, C.iron, true)
	win(par, cf * CFrame.new(0.25 * w * s, 4.8, -hd), rng, st)
	-- pods
	local upper = F - 1
	local n = math.min(upper, F <= 4 and 2 or 3)
	local split = {}
	for i = 1, n do split[i] = 1 end
	for _ = 1, upper - n do local i = rng:NextInteger(1, n) split[i] += 1 end
	local y = 9
	local mats = { { M.Brick, pick(rng, { C.sand, C.red }) }, { M.CorrodedMetal, C.rust }, { M.WoodPlanks, C.drift } }
	local lastMat = 0
	local accent = pick(rng, { C.pink, C.teal, C.mustard })
	local topCF, topW, topD
	for i = 1, n do
		local nf = split[i]
		local pw, pd = w - 2 - (i > 1 and 1 or 0), d - 1 - (i > 1 and 1 or 0)
		local sx = (i % 2 == 1 and 1 or -1) * s * rng:NextNumber(0.8, 2.2)
		local sz = (i % 2 == 1) and -1 or 1
		local yaw = math.rad((i % 2 == 1 and 1 or -1) * rng:NextNumber(0, 1.5))
		local mi
		repeat
			local r = rng:NextNumber()
			mi = r < 0.6 and 1 or (r < 0.85 and 2 or 3)
		until mi ~= lastMat or rng:NextNumber() < 0.2
		lastMat = mi
		local base = cf * CFrame.new(sx, y, sz) * CFrame.Angles(0, yaw, 0)
		blk(par, base * CFrame.new(0, nf * FH / 2, 0), Vector3.new(pw, nf * FH, pd), mats[mi][1], mats[mi][2], true)
		grid(par, base * CFrame.new(0, 0, -pd / 2), pw, nf, rng, st)
		if o.exposed and rng:NextNumber() < 0.6 then
			win(par, base * CFrame.new(s * pw / 2, 4.8, 0) * CFrame.Angles(0, -s * math.pi / 2, 0), rng, st)
		end
		y += nf * FH
		if i < n then
			blk(par, base * CFrame.new(0, nf * FH, 0), Vector3.new(pw + 0.6, 0.6, pd + 0.6), M.Metal, accent)
		end
		topCF, topW, topD = base * CFrame.new(0, nf * FH, 0), pw, pd
		if i == 1 and rng:NextNumber() < 0.6 then
			-- cage bay with a lit window
			local bay = base * CFrame.new(-0.25 * w * s, 4, -pd / 2 - 1.1)
			blk(par, bay, Vector3.new(5, 6, 2.2), M.Metal, C.iron, true)
			W(par, { Size = Vector3.new(5, 1.5, 2.6), CFrame = bay * CFrame.new(0, 3.75, 0), Material = M.Metal, Color = accent })
			blk(par, bay * CFrame.new(0, 0, -1.2), Vector3.new(2.2, 3.2, 0.2), NEON, litColour(rng, st))
		end
	end
	local H = y
	blk(par, topCF * CFrame.new(0, 0.4, 0), Vector3.new(topW - 0.4 + 0.8, 0.8, topD - 0.4 + 0.8), M.Slate, C.iron, true)
	-- stair tube up a front corner
	if F >= 3 then
		local tx = s * (hw - 0.3)
		cylV(par, cf * CFrame.new(tx, (H - 4) / 2, -hd - 0.9), 3, H - 4, M.Glass, C.tealLit, false, { Transparency = 0.45 })
		ball(par, cf * CFrame.new(tx, H - 4, -hd - 0.9), 3.2, M.Metal, C.mustard)
	end
	chimney(par, topCF * CFrame.new(-s * (topW / 2 - 1.5), 0.8, topD / 2 - 1.5))
	local roll = rng:NextNumber()
	local rc = topCF * CFrame.new(s * topW / 6, 0.8, 1)
	if roll < 0.35 then bottleTank(par, rc) elseif roll < 0.7 then roofWheel(par, rc) else sacks(par, rc, 3) end
	if o.exposed and rng:NextNumber() < 0.3 then
		for f = 2, math.min(F, 4) do
			local yy = (f - 1) * FH
			blk(par, cf * CFrame.new(-s * (hw + 0.8), yy, 0), Vector3.new(1.6, 0.3, 5), M.DiamondPlate, C.iron, true)
			blk(par, cf * CFrame.new(-s * (hw + 0.8), yy - 4.5, (f % 2 == 0) and 1.5 or -1.5), Vector3.new(0.3, 9, 1.2), M.Metal, C.rust)
		end
	end
	return plinth, H
end

---------------------------------------------------------------- A2 Avenue Arcade Block
local function A2(par, cf, w, d, F, rng, o)
	local st, hw, hd = {}, w / 2, d / 2
	F = math.clamp(F, 3, 6)
	local H = F * FH
	local s = rng:NextNumber() < 0.5 and 1 or -1
	local ground = blk(par, cf * CFrame.new(0, 4.5, 1.5), Vector3.new(w, 9, d - 3), M.Brick, C.soot, true)
	local nPost = w < 17 and 3 or 4
	for i = 0, nPost - 1 do
		local x = -hw + 1 + i * (w - 2) / (nPost - 1)
		cylV(par, cf * CFrame.new(x, 4, -hd + 0.8), 1.4, 8, M.Metal, C.brass, true)
	end
	blk(par, cf * CFrame.new(0, 8.5, -hd + 0.9), Vector3.new(w, 1, 1.8), M.Metal, C.iron)
	local body = pick(rng, { C.plum, C.sand })
	blk(par, cf * CFrame.new(0, 9 + 4.5 * (F - 2), 0), Vector3.new(w, 9 * (F - 2), d), M.Brick, body, true)
	grid(par, cf * CFrame.new(0, 9, -hd), w, F - 2, rng, st)
	blk(par, cf * CFrame.new(0, 9 * (F - 1), 0), Vector3.new(w + 1.6, 0.8, d + 1.6), M.Metal, C.brass)
	local mm, mc = table.unpack(rng:NextNumber() < 0.5 and { M.Slate, C.iron } or { M.CorrodedMetal, C.teal })
	blk(par, cf * CFrame.new(0, H - 4.5, 0), Vector3.new(w, 9, d - 6), mm, mc, true)
	W(par, { Size = Vector3.new(w, 9, 3), CFrame = cf * CFrame.new(0, H - 4.5, -hd + 1.5), Material = mm, Color = mc })
	W(par, { Size = Vector3.new(w, 9, 3), CFrame = cf * CFrame.new(0, H - 4.5, hd - 1.5) * CFrame.Angles(0, math.pi, 0), Material = mm, Color = mc })
	blk(par, cf * CFrame.new(0, H + 0.25, 0), Vector3.new(w - 1, 0.5, d - 5), M.Metal, C.iron)
	for i = 1, rng:NextInteger(1, 2) do
		local x = (i == 1 and -0.25 or 0.25) * w
		local dc = cf * CFrame.new(x, H - 5, -hd + 1.6)
		blk(par, dc, Vector3.new(3, 4.2, 2.5), M.Brick, body)
		win(par, dc * CFrame.new(0, 0, -1.25) * CFrame.new(0, 0, 0), rng, st)
	end
	if o.corner or rng:NextNumber() < 0.5 then
		local tcf = cf * CFrame.new(s * hw, 9, -hd)
		local th = H - 6
		cylV(par, tcf * CFrame.new(0, th / 2, 0), 6, th, M.CorrodedMetal, pick(rng, { C.rust, C.mustard }), true)
		cylV(par, tcf * CFrame.new(0, th / 2, 0), 6.6, 0.6, M.Metal, C.brass)
		if rng:NextNumber() < 0.7 then
			ball(par, tcf * CFrame.new(0, th, 0), 6.6, M.Metal, C.teal)
			cylV(par, tcf * CFrame.new(0, th + 4.5, 0), 0.5, 3, M.Metal, C.brass)
		else
			cylV(par, tcf * CFrame.new(0, th + 0.6, 0), 7, 1.2, M.Metal, C.brass)
		end
		for f = 0, F - 3, 2 do port(par, tcf * CFrame.new(0, f * FH + 4.8, -3), rng, st) end
	end
	-- shopfront under the arcade
	door(par, cf * CFrame.new(0, 0, -hd + 3))
	for _, x in ipairs({ -0.3 * w, 0.3 * w }) do
		local lit = rng:NextNumber() < 0.5
		blk(par, cf * CFrame.new(x, 3.6, -hd + 2.9), Vector3.new(4, 5, 0.4), lit and NEON or M.Glass, lit and C.cream or C.dark, false, { Transparency = 0 })
	end
	if rng:NextNumber() < 0.5 then
		blk(par, cf * CFrame.new(0, 9.2, -hd - 1), Vector3.new(6, 0.4, 2), M.Metal, C.iron, true)
		blk(par, cf * CFrame.new(0, 10.2, -hd - 1.9), Vector3.new(6, 1.6, 0.3), M.Metal, C.brass)
	end
	sign(par, cf * CFrame.new(0, 7.4, -hd - 0.3), w - 4, o.shop)
	return ground, H
end

---------------------------------------------------------------- A3 Seed Street Shophouse
local function A3(par, cf, w, d, F, rng, o)
	local st, hw, hd = {}, w / 2, d / 2
	F = math.clamp(F, 2, 3)
	local H = F * FH
	local s = rng:NextNumber() < 0.5 and 1 or -1
	local ground = blk(par, cf * CFrame.new(0, 4.5, 0), Vector3.new(w, 9, d), M.Brick, pick(rng, { C.red, C.soot }), true)
	blk(par, cf * CFrame.new(-1.2 * s, 3.6, -hd - 0.05), Vector3.new(w - 5, 6.5, 0.4), M.SmoothPlastic, C.dark)
	blk(par, cf * CFrame.new(-1.2 * s, 3.4, -hd + 0.05), Vector3.new(w - 6, 4, 0.3), NEON, C.dim, false, { Transparency = 0.2 })
	blk(par, cf * CFrame.new(-1.2 * s, 1.3, -hd - 0.8), Vector3.new(w - 6, 2.6, 1.4), M.WoodPlanks, C.wood, true)
	local awn = o.shop and o.shop[2]:Lerp(rgb(40, 30, 30), 0.5) or pick(rng, { C.pink, C.mustard })
	local ad = rng:NextNumber(3, 5)
	W(par, { Size = Vector3.new(w - 1, 1.8, ad), CFrame = cf * CFrame.new(0, 7.6, -hd - ad / 2), Material = M.Fabric, Color = awn })
	for _, sx in ipairs({ -1, 1 }) do cylV(par, cf * CFrame.new(sx * (hw - 1), 3.4, -hd - ad + 0.3), 0.4, 6.8, M.Metal, C.brass) end
	lantern(par, cf * CFrame.new(s * (hw - 2), 6, -hd - 1.5), true)
	local jet = rng:NextNumber(1, 2)
	local umat, ucol = table.unpack(rng:NextNumber() < 0.5 and { M.Brick, C.sand } or { M.WoodPlanks, C.drift })
	blk(par, cf * CFrame.new(0, 9 + 4.5 * (F - 1), -jet / 2), Vector3.new(w, 9 * (F - 1), d + jet), umat, ucol, true)
	for _, sx in ipairs({ -1, 1 }) do
		W(par, { Size = Vector3.new(1, 1.5, 1.5), CFrame = cf * CFrame.new(sx * (hw - 1), 8.2, -hd - jet / 2) * CFrame.Angles(0, 0, math.pi), Material = M.WoodPlanks, Color = C.wood })
	end
	for f = 2, F do
		for _, x in ipairs({ -0.25 * w, 0.25 * w }) do win(par, cf * CFrame.new(x, (f - 1) * FH + 4.8, -hd - jet), rng, st) end
	end
	-- gable roof, ridge along Z
	local rh = w * rng:NextNumber(0.35, 0.55)
	local zc = -jet / 2
	local dl = d + jet
	W(par, { Size = Vector3.new(dl, rh, hw), CFrame = cf * CFrame.new(-hw / 2, H + rh / 2, zc) * CFrame.Angles(0, math.pi / 2, 0), Material = umat, Color = ucol })
	W(par, { Size = Vector3.new(dl, rh, hw), CFrame = cf * CFrame.new(hw / 2, H + rh / 2, zc) * CFrame.Angles(0, -math.pi / 2, 0), Material = umat, Color = ucol })
	local a = math.atan(rh / hw)
	local L = math.sqrt(hw * hw + rh * rh) + 0.9
	for _, sx in ipairs({ -1, 1 }) do
		local sk = cf * CFrame.new(-sx * hw / 2, H + rh / 2 + 0.3, zc) * CFrame.Angles(0, 0, sx * a)
		blk(par, sk, Vector3.new(L, 0.5, dl + 1.6), M.Slate, C.iron)
		for _, tz in ipairs({ -dl / 2 + 2, 1.5 }) do
			blk(par, sk * CFrame.new(0, 0.3, tz), Vector3.new(L - 1, 0.25, 1.2), M.SmoothPlastic, C.cream)
		end
	end
	blk(par, cf * CFrame.new(0, H + rh, zc), Vector3.new(0.7, 0.7, dl + 1.8), M.Metal, C.brass)
	port(par, cf * CFrame.new(0, H + 0.4 * rh, -hd - jet), rng, st, 0.5)
	-- blade sign or plain iron blade
	local bc = cf * CFrame.new(s * (hw - 1.5), 11.5, -hd - jet - 2.2)
	blk(par, bc * CFrame.new(0, 1.7, 0), Vector3.new(0.3, 0.3, 4.5), M.Metal, C.iron)
	if o.shop and CB.neonSign then
		CB.neonSign(par, bc * CFrame.Angles(0, math.pi / 2, 0), Vector2.new(4, 2.6), o.shop[1], o.shop[2], o.shop[3])
	else
		blk(par, bc, Vector3.new(0.4, 3, 4), M.Metal, C.iron)
	end
	door(par, cf * CFrame.new(s * (hw - 3.6), 0, -hd), 0.85)
	sacks(par, cf * CFrame.new(-1.2 * s + s * ((w - 6) / 2 + 1.5), 0, -hd - 1.2), 1)
	return ground, H
end

---------------------------------------------------------------- A4 Bottle Tower
local function A4(par, cf, w, d, F, rng, o)
	local st, hw, hd = {}, w / 2, d / 2
	F = math.clamp(F, 4, 7)
	local H = F * FH
	local s = rng:NextNumber() < 0.5 and 1 or -1
	local D = math.min(w, d) - 2 + rng:NextNumber(-1, 1)
	local x0 = s * (hw - D / 2 - 0.5)
	local t = cf * CFrame.new(x0, 0, 0)
	local base = cylV(par, t * CFrame.new(0, 4.5, 0), D, 9, M.Brick, C.soot, true)
	cylV(par, t * CFrame.new(0, 9, 0), D + 0.8, 0.6, M.Metal, C.brass)
	local smat, scol = table.unpack(pick(rng, { { M.CorrodedMetal, C.teal }, { M.Metal, C.mustard }, { M.Brick, C.sand } }))
	local sh = H - 9 - 0.25 * D
	cylV(par, t * CFrame.new(0, 9 + sh / 2, 0), D - 1.5, sh, smat, scol, true)
	for k = 1, 2 do cylV(par, t * CFrame.new(0, 9 + sh * k / 3, 0), D - 0.9, 0.5, M.Metal, C.iron) end
	if rng:NextNumber() < 0.2 then
		cylV(par, t * CFrame.new(0, 9 + sh - 4, 0), D - 1.3, 8, M.Glass, C.tealLit, false, { Transparency = 0.4 })
	end
	ball(par, t * CFrame.new(0, 9 + sh, 0), D - 1.5, smat, scol)
	cylV(par, t * CFrame.new(0, 9 + sh + (D - 1.5) / 2 + 1.5, 0), 0.4 * D, 4, M.Metal, C.iron)
	cylV(par, t * CFrame.new(0, 9 + sh + (D - 1.5) / 2 + 4.2, 0), 0.4 * D + 1, 1.5, M.Metal, C.brass)
	local top = 9 + sh + (D - 1.5) / 2 + 5
	-- drinker spout off the side
	local sp = t * CFrame.new(-s * (D / 2 + 1.5), 0.6 * H, -1) * CFrame.Angles(0, 0, math.rad(-s * 40))
	cylX(par, sp, 1.2, 6, M.Metal, C.iron)
	ball(par, sp * CFrame.new(-s * 3, 0, 0), 1.5, M.SmoothPlastic, C.cream)
	local a0 = rng:NextNumber() * math.pi * 2
	for k = 1, F - 1 do
		local ang = a0 + k * math.pi / 2
		local rc = t * CFrame.Angles(0, ang, 0) * CFrame.new(0, k * FH + 0.2, -(D / 2 + 0.8))
		blk(par, rc, Vector3.new(4, 0.4, 2.5), M.DiamondPlate, C.iron, true)
	end
	for f = 1, F - 1 do
		port(par, t * CFrame.new(0, f * FH + 4.8, -(D - 1.5) / 2), rng, st)
		local ang = math.rad(s * rng:NextNumber(60, 120))
		port(par, t * CFrame.Angles(0, ang, 0) * CFrame.new(0, f * FH + 4.8, -(D - 1.5) / 2), rng, st)
	end
	door(par, t * CFrame.new(0, 0, -D / 2))
	cylZ(par, t * CFrame.new(0, 3.2, -D / 2 + 0.3), 7.6, 1.5, M.Metal, C.brass)
	-- hut on the rest of the lot
	local hwid = w - D - 1.5
	if hwid >= 3 then
		local hc = cf * CFrame.new(-s * (hw - hwid / 2), 0, -hd + 3)
		blk(par, hc * CFrame.new(0, 3, 0), Vector3.new(hwid, 6, 6), M.WoodPlanks, C.drift, true)
		W(par, { Size = Vector3.new(hwid, 2, 6.6), CFrame = hc * CFrame.new(0, 7, 0), Material = M.CorrodedMetal, Color = C.rust })
		if hwid >= 3.5 then win(par, hc * CFrame.new(0, 3.2, -3), rng, st) end
	end
	return base, top
end

---------------------------------------------------------------- A5 Nutshell Dome Burrow
local function A5(par, cf, w, d, F, rng, o)
	local st, hw, hd = {}, w / 2, d / 2
	F = math.clamp(F, 1, 3)
	local s = rng:NextNumber() < 0.5 and 1 or -1
	local D = math.min(w, d) - 1
	local x0 = (w >= 17) and s * (hw - D / 2) or 0
	local t = cf * CFrame.new(x0, 0, 0)
	local dh = 9 * F - 3
	local drum = cylV(par, t * CFrame.new(0, dh / 2, 0), D, dh, M.Brick, pick(rng, { C.sand, C.plum }), true)
	cylV(par, t * CFrame.new(0, 0.6, 0), D + 1, 1.2, M.Cobblestone, C.soot)
	local shell = pick(rng, { C.wood, rgb(110, 78, 52), rgb(80, 56, 40) })
	ball(par, t * CFrame.new(0, dh - 1, 0), D + 1, M.WoodPlanks, shell, { CanCollide = true })
	blk(par, t * CFrame.new(0, dh - 1, 0) * CFrame.Angles(0, math.rad(pick(rng, { 0, 45, 90 })), 0) * CFrame.Angles(0, math.pi / 2, 0), Vector3.new(0.5, D + 1.5, D + 1.5), M.WoodPlanks, C.woodDark, false, { Shape = CYL })
	cylV(par, t * CFrame.new(0, dh - 0.5, 0), D + 1.6, 0.5, M.Metal, C.brass)
	cylV(par, t * CFrame.new(2, dh - 1 + (D + 1) / 2 + 1, 0), 1.2, 4, M.Metal, C.rust)
	door(par, t * CFrame.new(0, 0, -D / 2 + 0.2))
	cylZ(par, t * CFrame.new(0, 3.2, -D / 2 + 0.4), 8, 2, M.WoodPlanks, shell)
	blk(par, t * CFrame.new(0, 0.25, -D / 2 - 1), Vector3.new(6, 0.5, 2.5), M.Slate, C.iron, true)
	for f = 1, F do
		for _, ang in ipairs({ 40, -40, 180 }) do
			if not (f == 1 and ang == 180 and F > 1) then
				port(par, t * CFrame.Angles(0, math.rad(ang + rng:NextNumber(-10, 10)), 0) * CFrame.new(0, (f - 1) * FH + 4.8, -D / 2), rng, st, 0.4)
			end
		end
	end
	if w >= 17 then
		local bc = cf * CFrame.new(-s * (hw - 4.5), 0, -hd + 4.5)
		cylV(par, bc * CFrame.new(0, 3, 0), 8, 6, M.Brick, C.red, true)
		ball(par, bc * CFrame.new(0, 5.5, 0), 8.8, M.WoodPlanks, C.drift)
		port(par, bc * CFrame.new(0, 3, -4), rng, st, 0.5)
	else
		local wc = cf * CFrame.new(-s * (hw - 2), 3.2, hd - 3)
		cylX(par, wc * CFrame.Angles(0, math.pi / 2, 0), 6, 1.6, M.Metal, C.mustard)
		cylX(par, wc * CFrame.Angles(0, math.pi / 2, 0), 4.8, 1.7, M.SmoothPlastic, C.dark)
	end
	sacks(par, t * CFrame.new(s * 4.5, 0, -D / 2 - 1.5), 2)
	cylV(par, t * CFrame.new(-s * 4.5, 2, -D / 2 - 1.5), 0.3, 4, M.Metal, C.iron)
	lantern(par, t * CFrame.new(-s * 4.5, 4.4, -D / 2 - 1.5), false)
	return drum, dh - 1 + (D + 1) / 2
end

---------------------------------------------------------------- A6 Stilt Wharf House
local function A6(par, cf, w, d, F, rng, o)
	local st, hw, hd = {}, w / 2, d / 2
	F = math.clamp(F, 2, 4)
	local H = 6 + 9 * (F - 1)
	local s = rng:NextNumber() < 0.5 and 1 or -1
	for _, x in ipairs({ -hw + 1, 0, hw - 1 }) do
		for _, z in ipairs({ -hd + 1, hd - 1 }) do
			cylV(par, cf * CFrame.new(x, 3.2, z) * CFrame.Angles(math.rad(rng:NextNumber(-3, 3)), 0, math.rad(rng:NextNumber(-3, 3))), 1.2, 6.6, M.WoodPlanks, C.wood, true)
		end
	end
	for _, z in ipairs({ -hd + 1, hd - 1 }) do
		blk(par, cf * CFrame.new(0, 3, z) * CFrame.Angles(0, 0, math.rad(35)), Vector3.new(8, 0.5, 0.5), M.WoodPlanks, C.drift)
	end
	local deck = blk(par, cf * CFrame.new(0, 6, 0.5), Vector3.new(w + 1, 0.6, d + 2), M.WoodPlanks, C.drift, true)
	W(par, { Size = Vector3.new(4, 6, 8), CFrame = cf * CFrame.new(s * (hw + 2), 3, -hd + 3), Material = M.WoodPlanks, Color = C.wood, CanCollide = true })
	local y = 6.3
	if F > 2 then
		local lh = 9 * (F - 2)
		blk(par, cf * CFrame.new(0, y + lh / 2, 0), Vector3.new(w - 2, lh, d - 2), M.WoodPlanks, C.wood, true)
		for f = 1, F - 2 do
			for _, x in ipairs({ -0.25 * w, 0.25 * w }) do win(par, cf * CFrame.new(x, y + (f - 1) * FH + 4.8, -hd + 1), rng, st) end
		end
		y += lh
		band(par, cf * CFrame.new(0, y, 0), w - 2, d - 2, rng)
	end
	local tb = cf * CFrame.new(0, y, 0) * CFrame.Angles(0, math.rad(rng:NextNumber(-2, 2)), 0)
	local ov = rng:NextNumber(1, 3)
	blk(par, tb * CFrame.new(0, 4.5, 0), Vector3.new(w + ov, 9, d), M.WoodPlanks, C.drift, true)
	for _, sx in ipairs({ -1, 1 }) do
		W(par, { Size = Vector3.new(1, 2, 2), CFrame = tb * CFrame.new(sx * (w + ov) / 2 - sx * 0.5, -1, 0) * CFrame.Angles(0, 0, math.pi), Material = M.WoodPlanks, Color = C.wood })
	end
	for _, x in ipairs({ -0.25 * w, 0.25 * w }) do win(par, tb * CFrame.new(x, 4.8, -hd), rng, st) end
	for _, x in ipairs({ -0.25 * w, 0.25 * w }) do
		local back = tb * CFrame.new(x, 4.8, hd) * CFrame.Angles(0, math.pi, 0)
		if rng:NextNumber() < 0.6 then
			blk(par, back * CFrame.new(0, 0, -0.1), Vector3.new(2.8, 3.8, 0.4), M.Metal, C.dark)
			blk(par, back * CFrame.new(0, 0, -0.3), Vector3.new(2.2, 3.2, 0.2), NEON, litColour(rng, st))
		else
			win(par, back, rng, st)
		end
	end
	H = y + 9
	blk(par, cf * CFrame.new(0, H + 1.2, 0) * CFrame.Angles(math.rad(-rng:NextNumber(8, 16)), 0, 0), Vector3.new(w + ov + 1.6, 0.5, d + 2.5), M.CorrodedMetal, pick(rng, { C.rust, C.teal }))
	for _ = 1, rng:NextInteger(1, 2) do
		blk(par, tb * CFrame.new(rng:NextNumber(-hw + 3, hw - 3), 4.5, -hd - 0.15) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-4, 4))), Vector3.new(rng:NextNumber(4, 6), 5, 0.3), M.CorrodedMetal, pick(rng, { C.mustard, C.pink }))
	end
	local hb = cf * CFrame.new(s * 0.3 * w, H - 1, hd + 2.5)
	blk(par, hb, Vector3.new(0.8, 0.8, 7), M.WoodPlanks, C.wood)
	cylV(par, hb * CFrame.new(0, -3, 3), 0.2, 6, M.Fabric, C.drift)
	blk(par, hb * CFrame.new(0, -7, 3), Vector3.new(2.5, 2.5, 2.5), M.WoodPlanks, C.drift)
	door(par, cf * CFrame.new(0, 6.3, -hd + (F > 2 and 1 or 0)))
	chimney(par, cf * CFrame.new(-s * (hw - 2), H + 1.5, 1))
	cylZ(par, cf * CFrame.new(s * (hw - 1), 4, hd - 0.2), 2.6, 0.6, M.Metal, C.pink)
	lantern(par, cf * CFrame.new(s * (hw - 1), 5.8, hd + 0.4), true).Color = C.tealLit
	return deck, H
end

---------------------------------------------------------------- A7 Wheelworks Shed
local function A7(par, cf, w, d, F, rng, o)
	local st, hw, hd = {}, w / 2, d / 2
	local Hh = 9 * math.clamp(F, 2, 3)
	local s = rng:NextNumber() < 0.5 and 1 or -1
	local hall = blk(par, cf * CFrame.new(0, Hh / 2, 0), Vector3.new(w, Hh, d), M.Brick, pick(rng, { C.soot, C.red }), true)
	blk(par, cf * CFrame.new(0, 1, 0), Vector3.new(w + 0.8, 2, d + 0.8), M.Cobblestone, C.iron)
	blk(par, cf * CFrame.new(0, Hh, 0), Vector3.new(w + 0.6, 0.8, d + 0.6), M.Metal, C.iron)
	local n = math.max(2, math.floor(w / 6))
	local tw = w / n
	for i = 1, n do
		local x = -hw + (i - 0.5) * tw
		W(par, { Size = Vector3.new(d - 1, 4.5, tw), CFrame = cf * CFrame.new(x, Hh + 2.65, 0) * CFrame.Angles(0, s * math.pi / 2, 0), Material = M.CorrodedMetal, Color = C.rust })
		local lit = rng:NextNumber() < 0.5
		blk(par, cf * CFrame.new(x + s * (tw / 2 + 0.1), Hh + 2.4, 0), Vector3.new(0.2, 3, d - 3), lit and NEON or M.Glass, lit and C.cream or C.dark)
	end
	for i = 0, n do
		blk(par, cf * CFrame.new(-hw + i * tw, Hh / 2, -hd - 0.4), Vector3.new(1.2, Hh, 0.8), M.Brick, C.plum)
	end
	local ch = Hh + 18 + rng:NextNumber(-6, 6)
	local cc = cf * CFrame.new(s * (hw - 2.5), 0, hd - 2.5)
	blk(par, cc * CFrame.new(0, 3, 0), Vector3.new(5, 6, 5), M.Brick, C.soot, true)
	cylV(par, cc * CFrame.new(0, 0.6 * ch / 2, 0), 3.6, 0.6 * ch, M.Brick, C.red, true)
	cylV(par, cc * CFrame.new(0, 0.6 * ch + 0.4 * ch / 2, 0), 2.8, 0.4 * ch, M.Brick, C.red)
	cylV(par, cc * CFrame.new(0, ch, 0), 3.6, 1, M.Metal, C.brass)
	if o.beacon then ball(par, cc * CFrame.new(0, ch + 1, 0), 0.8, NEON, rgb(200, 60, 50)) end
	-- the running wheel on the street facade
	local Dw = math.min(Hh - 2, 14)
	local wc = cf * CFrame.new(-s * 0.2 * w, Dw / 2 + 1.5, -hd - 1.2)
	cylZ(par, wc, Dw, 2, M.Metal, C.mustard)
	cylZ(par, wc, Dw - 2, 2.2, M.SmoothPlastic, C.dark)
	cylZ(par, wc, 2, 3, M.Metal, C.brass)
	for _, r in ipairs({ 45, 135 }) do blk(par, wc * CFrame.new(0, 0, -1.1) * CFrame.Angles(0, 0, math.rad(r)), Vector3.new(Dw - 1, 0.5, 0.5), M.Metal, C.iron) end
	blk(par, cf * CFrame.new(s * 0.25 * w, 3.75, -hd - 0.1), Vector3.new(7, 7.5, 0.5), M.DiamondPlate, C.iron)
	blk(par, cf * CFrame.new(s * 0.25 * w, 7.9, -hd - 0.3), Vector3.new(10, 0.5, 0.6), M.Metal, C.brass)
	for i = 1, 3 do win(par, cf * CFrame.new(-hw + i * w / 4, Hh - 4, -hd - 0.4), rng, st) end
	cylX(par, cf * CFrame.new(0, Hh - 1.5, -hd - 0.9), 1, w - 2, M.Metal, C.teal)
	gearOn(par, cf * CFrame.new(-s * (hw + 0.3), 0.6 * Hh, 0))
	sign(par, cf * CFrame.new(s * 0.25 * w, Hh - 1.5, -hd - 1.2), 8, o.shop)
	for k = 1, 2 do blk(par, cf * CFrame.new(s * (0.25 * w + 4.5), 1.5 + (k - 1) * 3, -hd - 2.5), Vector3.new(3, 3, 3), M.WoodPlanks, C.wood, true) end
	return hall, Hh + 4.9
end

---------------------------------------------------------------- A8 Gatehouse Bridge
local function A8(par, cf, w, d, F, rng, o)
	local st, hw, hd = {}, w / 2, d / 2
	F = math.clamp(F, 3, 5)
	local H = F * FH
	local s = rng:NextNumber() < 0.5 and 1 or -1
	local pw = rng:NextNumber(6, 8)
	local wl = (w - pw) / 2
	local pier
	for _, sx in ipairs({ -1, 1 }) do
		pier = blk(par, cf * CFrame.new(sx * (pw / 2 + wl / 2), 4.5, 0), Vector3.new(wl, 9, d), M.Brick, C.soot, true)
		win(par, cf * CFrame.new(sx * (pw / 2 + wl / 2), 4.8, -hd), rng, st)
	end
	blk(par, cf * CFrame.new(0, 8.5, 0), Vector3.new(pw + 0.4, 1, d + 0.4), M.Metal, C.iron, true)
	local bm, bc = table.unpack(pick(rng, { { M.Brick, C.plum }, { M.Brick, C.sand }, { M.WoodPlanks, C.drift } }))
	blk(par, cf * CFrame.new(0, 9 + 4.5 * (F - 1), 0), Vector3.new(w, 9 * (F - 1), d), bm, bc, true)
	band(par, cf * CFrame.new(0, 9, 0), w, d, rng)
	grid(par, cf * CFrame.new(0, 9, -hd), w, F - 1, rng, st, 1, true)
	local of = F >= 4 and 2 or 1
	local oc = cf * CFrame.new(0, 9 + (of - 1) * 9 + 4, -hd - 1)
	local om = pick(rng, { C.teal, C.mustard })
	blk(par, oc, Vector3.new(6, 8, 2), M.CorrodedMetal, om)
	W(par, { Size = Vector3.new(6, 1.6, 2.4), CFrame = oc * CFrame.new(0, 4.8, 0), Material = M.CorrodedMetal, Color = C.rust })
	W(par, { Size = Vector3.new(6, 1.6, 2), CFrame = oc * CFrame.new(0, -4.8, 0) * CFrame.Angles(0, 0, math.pi), Material = M.CorrodedMetal, Color = C.rust })
	for k = -1, 1 do
		local lit = rng:NextNumber() < 0.6
		blk(par, oc * CFrame.new(k * 1.9, 0.5, -1.05), Vector3.new(1.4, 4, 0.2), lit and NEON or M.Glass, lit and litColour(rng, st) or C.dark)
	end
	local rm, rc = table.unpack(rng:NextNumber() < 0.5 and { M.Slate, C.iron } or { M.CorrodedMetal, C.teal })
	W(par, { Size = Vector3.new(w + 1, 4, hd + 0.5), CFrame = cf * CFrame.new(0, H + 2, -(hd + 0.5) / 2), Material = rm, Color = rc })
	W(par, { Size = Vector3.new(w + 1, 4, hd + 0.5), CFrame = cf * CFrame.new(0, H + 2, (hd + 0.5) / 2) * CFrame.Angles(0, math.pi, 0), Material = rm, Color = rc })
	blk(par, cf * CFrame.new(0, H + 4, 0), Vector3.new(w + 1.4, 0.6, 0.6), M.Metal, C.brass)
	chimney(par, cf * CFrame.new(s * (hw - 2), H + 1.5, 2))
	cylV(par, cf * CFrame.new(0, 7, 0), 0.15, 2, M.Metal, C.iron)
	local lan = ball(par, cf * CFrame.new(0, 5.6, 0), 1.4, NEON, rng:NextNumber() < 0.8 and C.dim or C.tealLit)
	Build.light(lan, lan.Color, 14, 0.6)
	if o.shop and CB.neonSign then
		CB.neonSign(par, cf * CFrame.new(0, 10.6, -hd - 0.4) * CFrame.Angles(0, math.pi, 0), Vector2.new(5, 1.4), o.shop[1], o.shop[2], o.shop[3])
	else
		blk(par, cf * CFrame.new(0, 8.6, -hd - 0.3), Vector3.new(5, 1.4, 0.3), M.Metal, C.iron)
	end
	door(par, cf * CFrame.new(-(pw / 2) , 0, 0) * CFrame.Angles(0, -math.pi / 2, 0), 0.75)
	cylV(par, cf * CFrame.new(-s * hw - s * 0.4, H / 2, hd - 0.4), 0.8, H, M.Metal, C.teal)
	return pier, H
end

CB.Builders = { A1 = A1, A2 = A2, A3 = A3, A4 = A4, A5 = A5, A6 = A6, A7 = A7, A8 = A8 }

-- build one archetype; o = { shop = {text, color, sub}?, exposed = bool, corner = bool, beacon = bool }
function CB.build(kind, parent, cf, w, d, floors, rng, o)
	local f = CB.Builders[kind] or A1
	return f(parent, cf, w, d, floors, rng, o or {})
end

-- weighted pick that avoids repeating the previous kind (A1 may repeat)
function CB.pickKind(rng, weights, prev)
	for _ = 1, 6 do
		local total = 0
		for _, wt in pairs(weights) do total += wt end
		local r = rng:NextNumber() * total
		for k, wt in pairs(weights) do
			r -= wt
			if r <= 0 then
				if k ~= prev or k == "A1" then return k end
				break
			end
		end
	end
	return "A1"
end

return CB
