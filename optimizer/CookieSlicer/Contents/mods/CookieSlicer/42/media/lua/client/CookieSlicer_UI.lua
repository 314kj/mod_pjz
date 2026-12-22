-- Cookie Slicer (client): the window (black / mint), the "Cookie Slicer" button on the
-- MAIN MENU and the in-game key (End by default, Options > Mods to change it).
-- Since 1.8.0: one compact size (about 1040 x 640), tabs on top (Overview / Make it smooth /
-- RAM / Look / Check / About, and Admin for admins in game); a tab with more than fits
-- scrolls. Overview: one line on how the game runs and why, with the button that fixes it,
-- FPS and four numbers (point at one to see what it means). Every switch is one row: its
-- name, one plain line, when it takes effect, and the long explanation under the mouse.
-- In game the window is see-through by default (the switch in its header makes it solid)
-- and can shrink to a mini bar; on the main menu it hides while the server list or another
-- menu screen is open (the "before you join" panel is CookieSlicer_Join.lua).
-- Text comes from Translate/<language>/UI.json (Thai and English).
-- Copyright (c) AKA / Cookie Cheetah. See workshop.txt for the license.
if isServer() then return end

require "ISUI/ISPanel"

local CS = CookieSlicer
if not CS then return end

local function T(key, a, b, c, d) return CS.text(key, a, b, c, d) end
local function fh(font) return getTextManager():getFontHeight(font) end
local function tw(text, font) return getTextManager():MeasureStringX(font, text) end
local function round(v) return math.floor(v + 0.5) end
local function round1(v) return math.floor(v * 10 + 0.5) / 10 end
local function gb(mb) return tostring(round1((tonumber(mb) or 0) / 1024)) end
local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end

-- black / mint
local C = {
    bg = { 0.027, 0.039, 0.039 }, head = { 0.039, 0.067, 0.063 }, nav = { 0.020, 0.027, 0.027 },
    card = { 0.047, 0.075, 0.071 }, line = { 0.122, 0.180, 0.169 }, line2 = { 0.184, 0.290, 0.267 },
    track = { 0.102, 0.149, 0.141 }, trackOld = { 0.180, 0.259, 0.243 }, btn = { 0.063, 0.102, 0.094 },
    btnHover = { 0.090, 0.150, 0.138 }, off = { 0.133, 0.188, 0.176 },
    text = { 0.910, 0.953, 0.941 }, bright = { 0.949, 1.0, 0.984 }, soft = { 0.812, 0.890, 0.867 },
    dim = { 0.616, 0.702, 0.678 }, faint = { 0.486, 0.573, 0.549 },
    mint = { 0.310, 0.961, 0.784 }, mintDark = { 0.118, 0.561, 0.455 }, knob = { 0.910, 1.0, 0.973 },
    onText = { 0.012, 0.078, 0.059 }, warn = { 1.0, 0.784, 0.341 }, bad = { 1.0, 0.420, 0.400 },
}

local FONTS_BIG = { title = UIFont.Large, body = UIFont.Medium, small = UIFont.Small, num = UIFont.Massive }
local FONTS_SMALL = { title = UIFont.Medium, body = UIFont.Small, small = UIFont.Small, num = UIFont.Large }
-- the window since 1.8.0: small text, a big FPS number
-- head: the name of a switch or of a tab, one size above the line that explains it
local FONTS_WIN = { title = UIFont.Medium, head = UIFont.Medium, body = UIFont.Small, small = UIFont.Small, num = UIFont.Massive }
local FONTS_WIN_BIG = { title = UIFont.Large, head = UIFont.Large, body = UIFont.Medium, small = UIFont.Small, num = UIFont.Massive }

local function keyName()
    local name = "End"
    pcall(function() name = Keyboard.getKeyName(CS.openKey()) end)
    return name
end

local function verLess(a, b)
    local function parts(v)
        local t = {}
        for n in string.gmatch(tostring(v or ""), "%d+") do t[#t + 1] = tonumber(n) end
        return t
    end
    local x, y = parts(a), parts(b)
    for i = 1, math.max(#x, #y) do
        local p, q = x[i] or 0, y[i] or 0
        if p ~= q then return p < q end
    end
    return false
end

-- ================================================================ window

CookieSlicerWindow = ISPanel:derive("CookieSlicerWindow")

-- 1.8.0: one size on every tab (about 1040 x 640 with the game's normal font size, a third
-- of a 1920 x 1080 screen); a tab with more than fits scrolls with the mouse wheel
function CookieSlicerWindow:new(x, y, fonts, screenW, screenH)
    local b = fh(fonts.body)
    local width = math.min(math.max(1040, b * 58), screenW - 40)
    local height = math.min(math.max(640, b * 36), (screenH or 720) - 40)
    local o = ISPanel:new(x, y, width, height)
    setmetatable(o, self)
    self.__index = self
    o.F = fonts
    o.pad = math.max(12, math.floor(b * 0.7))
    o.gap = math.max(10, math.floor(b * 0.55))
    o.headH = fh(fonts.title) + 18
    o.tabH = fh(fonts.head or fonts.body) + 16
    local page = tostring(CS.settings.page)
    page = CookieSlicerWindow.PAGE_OLD[page] or page
    o.page = "ov"
    for _, id in ipairs(CookieSlicerWindow.PAGES) do
        if id == page then o.page = id end
    end
    o.scroll, o.maxScroll = {}, 0
    o.lastH = {}
    o.hits, o.tips = {}, {}
    o.backgroundColor = { r = C.bg[1], g = C.bg[2], b = C.bg[3], a = 0.97 }
    o.borderColor = { r = C.line[1], g = C.line[2], b = C.line[3], a = 1 }
    o.dragHead = false
    return o
end

-- ---------------------------------------------------------------- drawing helpers
-- (self.clip = { top, bottom }: while the scrolling part is drawn, nothing outside it reacts to the mouse)

-- see-through in game: the window's surfaces let the game show through, text and bars do not
local SURFACE = { [C.bg] = true, [C.head] = true, [C.nav] = true, [C.card] = true, [C.btn] = true,
                  [C.btnHover] = true, [C.track] = true, [C.trackOld] = true, [C.off] = true }
local GLASS_SURFACE, GLASS_BG = 0.42, 0.18

function CookieSlicerWindow:rect(x, y, w, h, c, a)
    if self.dry then return end
    a = a or 1
    if self.glass and SURFACE[c] then a = a * GLASS_SURFACE end
    self:drawRect(x, y, w, h, a, c[1], c[2], c[3])
end

function CookieSlicerWindow:frame(x, y, w, h, c, a, t)
    if self.dry then return end
    t = t or 1
    if t <= 1 then
        self:drawRectBorder(x, y, w, h, a or 1, c[1], c[2], c[3])
        return
    end
    self:rect(x, y, w, t, c, a)
    self:rect(x, y + h - t, w, t, c, a)
    self:rect(x, y, t, h, c, a)
    self:rect(x + w - t, y, t, h, c, a)
end

function CookieSlicerWindow:text(s, x, y, c, font)
    if self.dry then return end
    self:drawText(s, x, y, c[1], c[2], c[3], 1, font)
end

function CookieSlicerWindow:textC(s, cx, y, c, font)
    if self.dry then return end
    self:drawTextCentre(s, cx, y, c[1], c[2], c[3], 1, font)
end

function CookieSlicerWindow:textR(s, rx, y, c, font)
    self:text(s, rx - tw(s, font), y, c, font)
end

-- drop the last character (in byte strings never leave half a UTF-8 character)
local function dropLast(s)
    s = string.sub(s, 1, #s - 1)
    while #s > 0 do
        local c = string.byte(s, #s)
        if c >= 128 and c < 192 then
            s = string.sub(s, 1, #s - 1)
        elseif c >= 192 and c < 256 then
            s = string.sub(s, 1, #s - 1)
            break
        else
            break
        end
    end
    return s
end

-- cut text that does not fit
local function fit(s, font, maxW)
    if tw(s, font) <= maxW then return s end
    local cut = s
    while #cut > 1 and tw(cut .. "...", font) > maxW do cut = dropLast(cut) end
    return cut .. "..."
end

-- break text at spaces into lines that fit (our Thai texts put spaces between phrases)
local function wrap(s, font, maxW)
    local lines, line = {}, ""
    for word in string.gmatch(s, "%S+") do
        local try = line == "" and word or (line .. " " .. word)
        if line ~= "" and tw(try, font) > maxW then
            lines[#lines + 1] = line
            line = word
        else
            line = try
        end
    end
    if line ~= "" then lines[#lines + 1] = line end
    for i, l in ipairs(lines) do lines[i] = fit(l, font, maxW) end
    return lines
end

-- for CookieSlicer_Join.lua (the panel next to the server list)
CS.ui = { C = C, T = T, fh = fh, tw = tw, fit = fit, wrap = wrap, gb = gb, round = round, clamp = clamp,
          keyName = keyName, verLess = verLess, FONTS_BIG = FONTS_BIG, FONTS_SMALL = FONTS_SMALL }

-- a paragraph; returns the y below it
function CookieSlicerWindow:para(s, x, y, w, c, font)
    for _, l in ipairs(wrap(s, font, w)) do
        self:text(l, x, y, c, font)
        y = y + fh(font) + 2
    end
    return y
end

function CookieSlicerWindow:mouseIn(x, y, w, h)
    if self.dry then return false end
    local mx, my = self:getMouseX(), self:getMouseY()
    local c = self.clip
    if c and (my < c[1] or my >= c[2]) then return false end
    return mx >= x and mx < x + w and my >= y and my < y + h
end

-- the part of a row that is inside the scrolling part (nil: none of it)
local function clipped(self, y, h)
    local c = self.clip
    if not c then return y, h end
    local y1, y2 = math.max(y, c[1]), math.min(y + h, c[2])
    if y2 <= y1 then return nil end
    return y1, y2 - y1
end

function CookieSlicerWindow:hit(x, y, w, h, fn, arg)
    y, h = clipped(self, y, h)
    if not y then return end
    table.insert(self.hits, { x = x, y = y, w = w, h = h, fn = fn, arg = arg })
end

-- id: a name ("fps", "ram" ...: TipT_ / TipB_ texts) or { title, body, yours }
function CookieSlicerWindow:tipAt(x, y, w, h, id)
    y, h = clipped(self, y, h)
    if not y then return end
    table.insert(self.tips, { x = x, y = y, w = w, h = h, id = id })
end

-- our own icons: white shapes in media/ui/CookieSlicer/, tinted here (tools/make_icons.py draws them)
local ICONS = {}
local TAB_ICON = { ov = "gauge", smooth = "bolt", ram = "chip", shader = "eye", check = "shield", about = "info", admin = "wrench" }
local TUNE_ICON = { tiered = "people", clothes = "shirt", weapons = "blade", uifps = "window", lighting = "bulb",
                    ragdolls = "fall", texcomp = "grid", texsize = "person", vehtex = "car", corpse = "shadow" }
local GAUGE_ICON = { ram = "chip", pcram = "cpu", cpu = "gauge", main = "gear" }
local LEVEL_ICON = { warn = "warn", ok = "ok", info = "info" }

function CookieSlicerWindow:icon(name, x, y, size, c, a)
    if self.dry or not name then return end
    local tex = ICONS[name]
    if tex == nil then
        tex = getTexture("media/ui/CookieSlicer/" .. name .. ".png") or false
        ICONS[name] = tex
    end
    if tex then self:drawTextureScaled(tex, x, y, size, size, a or 1, c[1], c[2], c[3]) end
end

-- style: "primary" (mint), "normal", "ghost"
function CookieSlicerWindow:button(x, y, w, h, label, font, fn, arg, style)
    local hover = self:mouseIn(x, y, w, h)
    if style == "primary" then
        self:rect(x, y, w, h, C.mint, hover and 0.85 or 1)
        self:textC(label, x + w / 2, y + math.floor((h - fh(font)) / 2), C.onText, font)
    else
        if style ~= "ghost" or hover then self:rect(x, y, w, h, hover and C.btnHover or C.btn) end
        self:frame(x, y, w, h, hover and C.mint or C.line2, 1)
        self:textC(label, x + w / 2, y + math.floor((h - fh(font)) / 2), C.text, font)
    end
    self:hit(x, y, w, h, fn, arg)
end

-- card: background, thin frame, mint corner marks
function CookieSlicerWindow:card(x, y, w, h)
    self:rect(x, y, w, h, C.card)
    self:frame(x, y, w, h, C.line)
    local L, t = 16, 3
    self:rect(x, y, L, t, C.mint); self:rect(x, y, t, L, C.mint)
    self:rect(x + w - L, y, L, t, C.mint); self:rect(x + w - t, y, t, L, C.mint)
    self:rect(x, y + h - t, L, t, C.mint); self:rect(x, y + h - L, t, L, C.mint)
    self:rect(x + w - L, y + h - t, L, t, C.mint); self:rect(x + w - t, y + h - L, t, L, C.mint)
end

-- small "i" box after a label (there is an explanation when you point at it)
function CookieSlicerWindow:info(x, y, font)
    local s = math.max(12, fh(font) - 8)
    local yy = y + math.floor((fh(font) - s) / 2)
    self:frame(x, yy, s, s, C.faint, 1)
    self:textC("i", x + s / 2, yy + math.floor((s - fh(UIFont.Small)) / 2), C.faint, UIFont.Small)
    return s
end

-- title with a small English tag after it
function CookieSlicerWindow:heading(title, tag, x, y)
    local F = self.F
    self:text(title, x, y, C.text, F.title)
    if tag then
        self:text(tag, x + tw(title, F.title) + 12, y + fh(F.title) - fh(F.small) - 2, C.faint, F.small)
    end
    return y + fh(F.title) + self.gap
end

-- ---------------------------------------------------------------- your PC now

local function levelColor(level)
    if level == "good" then return C.mint elseif level == "ok" then return C.warn end
    return C.bad
end

-- the four numbers from the helper ("--" when it is not running)
local function metrics()
    local pc = CS.pc
    local m = {
        { id = "ram", label = T("M_ram") }, { id = "pcram", label = T("M_pcram") },
        { id = "cpu", label = T("M_cpu") }, { id = "main", label = T("M_main") },
    }
    for _, it in ipairs(m) do it.value = "--" end
    if not pc.fresh then return m end
    local used = tonumber(pc.heap_live_mb)
    if not used or used == 0 then used = tonumber(pc.heap_used_mb) end
    local max = tonumber(pc.heap_max_mb)
    if used and max and max > 0 then
        m[1].value = T("V_ram", gb(used), gb(max))
        m[1].frac = used / max
        local held = tonumber(pc.heap_committed_mb)
        if held and held > used then m[1].frac2 = held / max end -- held by Java (what Task Manager counts)
        m[1].color = m[1].frac > 0.85 and C.warn or C.mint
    end
    local free, total = tonumber(pc.ram_free_mb), tonumber(pc.ram_total_mb)
    if free and total and total > 0 then
        m[2].value = T("V_pcram", gb(free), gb(total))
        m[2].frac = (total - free) / total
        m[2].color = free < 1500 and C.warn or C.mint
    end
    local cpu = tonumber(pc.cpu_total)
    if cpu then
        m[3].value = tostring(cpu) .. "%"
        m[3].frac = cpu / 100
        m[3].color = cpu > 90 and C.warn or C.mint
    end
    local main = tonumber(pc.main_thread)
    if main then
        m[4].value = tostring(main) .. "%"
        m[4].frac = main / 100
        m[4].color = main >= 80 and C.warn or C.mint
        if main >= 80 then m[4].vc = C.warn end
    end
    return m
end

-- ---------------------------------------------------------------- shader page

-- a little scene in a look's colours (the look cards)
function CookieSlicerWindow:miniScene(px, py, pw, ph, s, id)
    self:rect(px, py, pw, ph, { s[1] * 1.35, s[2] * 1.35, s[3] * 1.35 })
    local gh = math.floor(ph * 0.38)
    self:rect(px, py + ph - gh, pw, gh, { s[1] * 0.7, s[2] * 0.7, s[3] * 0.7 })
    local hw, hh = math.floor(pw * 0.18), math.floor(ph * 0.36)
    local hx, hy = px + math.floor((pw - hw) / 2), py + ph - gh - hh + math.floor(gh / 3)
    self:rect(hx, hy, hw, hh, { s[1] * 0.45, s[2] * 0.45, s[3] * 0.45 })
    if id == "cinema" then
        self:rect(px, py, pw, 5, { 0, 0, 0 })
        self:rect(px, py + ph - 5, pw, 5, { 0, 0, 0 })
    elseif id == "glow" or id == "dark" or id == "golden" then
        local g = id == "glow" and 10 or 6
        self:rect(hx + math.floor(hw / 2) - g, hy + 4 - math.floor(g / 2), g * 2, g * 2, C.warn, 0.35)
        self:rect(hx + math.floor(hw / 2) - 3, hy + 6, 6, 6, C.warn)
    end
end

local function paramById(id)
    for _, prm in ipairs(CS.SH_PARAMS) do
        if prm.id == id then return prm end
    end
end

local function fmtParam(id, v)
    if id == "exp" or id == "warm" then return string.format("%+.1f", v) end
    if id == "con" or id == "sat" then return string.format("x%.2f", v) end
    return tostring(round(v * 100)) .. "%"
end

-- one slider row: name, -, bar (click or drag), +, value
function CookieSlicerWindow:slider(x, y, w, prm, lookId)
    local F = self.F
    local v = CS.shaderParam(lookId, prm.id)
    local rowH = fh(F.body) + 12
    local labelW = math.floor(w * 0.3)
    local valW = tw("x1.00", F.body) + 12
    local bs = rowH - 6
    self:text(fit(T("SP_" .. prm.id), F.body, labelW - 8), x, y + 6, C.text, F.body)
    local bx = x + labelW
    self:button(bx, y + 3, bs, bs, "-", F.body, CookieSlicerWindow.onParam, { id = prm.id, d = -prm.step }, "normal")
    local barX = bx + bs + 12
    local barW = x + w - valW - bs - 12 - barX
    local by = y + math.floor(rowH / 2) - 3
    self:rect(barX, by, barW, 6, C.track)
    local look = CS.shaderLook(lookId)
    local d0 = clamp(((look.p[prm.id] or 0) - prm.min) / (prm.max - prm.min), 0, 1)
    self:rect(barX + math.floor(barW * d0) - 1, by - 5, 2, 16, C.faint) -- the look's own value
    local t = clamp((v - prm.min) / (prm.max - prm.min), 0, 1)
    self:rect(barX, by, math.floor(barW * t), 6, C.mint)
    self:rect(barX + math.floor(barW * t) - 5, by - 7, 10, 20, C.knob)
    self:hit(barX - 8, y, barW + 16, rowH, CookieSlicerWindow.onParamBar, { id = prm.id, x = barX, w = barW })
    self:button(barX + barW + 12, y + 3, bs, bs, "+", F.body, CookieSlicerWindow.onParam, { id = prm.id, d = prm.step }, "normal")
    self:textR(fmtParam(prm.id, v), x + w, y + 6, C.bright, F.body)
    return y + rowH + 4
end

-- an on / off switch row (the same look as the settings on the Performance page)
function CookieSlicerWindow:switchRow(x, y, w, label, on, fn, arg)
    local F = self.F
    local rowH = fh(F.body) + 18
    local trackW, trackH = math.floor(fh(F.body) * 2.4), fh(F.body) + 4
    if self:mouseIn(x, y, w, rowH) then self:rect(x, y, w, rowH, C.btnHover, 0.6) end
    local ly = y + math.floor((rowH - fh(F.body)) / 2)
    local word = T(on and "On" or "Off")
    local tx = x + w - trackW
    local ty = y + math.floor((rowH - trackH) / 2)
    self:text(fit(label, F.body, w - trackW - tw(word, F.body) - 28), x + 4, ly, C.text, F.body)
    self:textR(word, tx - 10, ly, on and C.mint or C.dim, F.body)
    self:rect(tx, ty, trackW, trackH, on and C.mintDark or C.off)
    local k = trackH - 6
    self:rect(on and (tx + trackW - k - 3) or (tx + 3), ty + 3, k, k, on and C.knob or C.faint)
    self:hit(x, y, w, rowH, fn, arg)
    return y + rowH
end

-- left card: can this PC run it, on / off, quality, recommend, compare
function CookieSlicerWindow:drawShaderReq(x, y0, w)
    local F, p, gap = self.F, self.pad, self.gap
    self:card(x, y0, w, self.lastH.shreq or 300)
    local cx, cw = x + p, w - 2 * p
    local y = self:heading(T("SReq"), "SHADER", cx, y0 + p)
    local rows, worst = CS.shaderCheck()
    local waiting = false
    for _, r in ipairs(rows) do if r.state == "wait" then waiting = true end end
    local vkey = worst == "bad" and "V_bad" or (worst == "warn" and "V_warn" or (waiting and "V_wait" or "V_ok"))
    local vc = worst == "bad" and C.bad or (worst == "warn" and C.warn or C.mint)
    y = self:para(T(vkey), cx, y, cw, vc, F.body) + 8
    local labelW = math.floor(cw * 0.28)
    for _, r in ipairs(rows) do
        local sc = r.state == "ok" and C.mint or (r.state == "warn" and C.warn or (r.state == "bad" and C.bad or C.faint))
        self:rect(cx, y + math.floor((fh(F.body) - 10) / 2), 10, 10, sc)
        self:text(fit(T("Req_" .. r.id), F.body, labelW - 22), cx + 18, y, C.dim, F.body)
        local val = r.b ~= nil and T(r.key, r.a or "", r.b) or (r.a ~= nil and T(r.key, r.a) or T(r.key))
        y = self:para(val, cx + labelW, y, cw - labelW, C.text, F.body) + 6
    end
    local core = getCore()
    local sw, sh = core:getScreenWidth(), core:getScreenHeight()
    local mb = math.floor(sw * sh * 4 * 1.34 / 1048576 + 0.5)
    y = self:para(T("SVram", tostring(mb), tostring(sw) .. "x" .. tostring(sh)), cx, y + 2, cw, C.dim, F.small) + gap
    self:rect(cx, y, cw, 1, C.line)
    y = y + gap

    if not CS.helperCanShade() then
        y = self:para(T("SBasicWhy"), cx, y, cw, C.soft, F.body) + gap
    else
        y = self:switchRow(cx, y, cw, T("SOn"), CS.shaderOn(), CookieSlicerWindow.onShaderOn) + gap
        -- quality
        self:text(T("SQual"), cx, y, C.dim, F.small)
        y = y + fh(F.small) + 6
        local cur = tostring(CS.settings.sh_q or "auto")
        local opts = { "auto", "0", "1", "2" }
        local segW = math.floor(cw / #opts)
        local segH = fh(F.body) + 18
        for i, q in ipairs(opts) do
            local sx = cx + (i - 1) * segW
            local sw2 = (i == #opts) and (cx + cw - sx) or segW
            self:button(sx, y, sw2, segH, T("SQ_" .. q), F.body, CookieSlicerWindow.onShaderQ, q, cur == q and "primary" or "normal")
        end
        y = y + segH + gap
        local rl = T("SRec")
        local rh = fh(F.body) + 18
        self:button(cx, y, cw, rh, rl, F.body, CookieSlicerWindow.onRecommend, nil, "primary")
        y = y + rh + 6
        if self.recMsg then y = self:para(self.recMsg, cx, y, cw, C.mint, F.small) + 4 end
        y = self:para(T("SRecHelp"), cx, y, cw, C.dim, F.small) + gap
        if getPlayer() then
            self:button(cx, y, cw, rh, T("Cmp"), F.body, CookieSlicerWindow.onCompare, nil, "normal")
            y = y + rh + gap
        else
            y = self:para(T("CmpMenu"), cx, y, cw, C.dim, F.small) + gap
        end
    end
    y = y + p - gap
    self.lastH.shreq = y - y0
    return y
end

-- right card with the helper: the looks and their sliders
function CookieSlicerWindow:drawShaderLooks(x, y0, w)
    local F, p, gap = self.F, self.pad, self.gap
    self:card(x, y0, w, self.lastH.shlooks or 300)
    local cx, cw = x + p, w - 2 * p
    local y = self:heading(T("SLooks"), "LOOK", cx, y0 + p)
    local cols = 4
    local cardW = math.floor((cw - (cols - 1) * gap) / cols)
    local prevH = math.floor(cardW * 0.36)
    local cardH = prevH + 8 + fh(F.body) + fh(F.small) + 10
    local cur = CS.shaderLookId()
    for i, look in ipairs(CS.SHADER_LOOKS) do
        local lx = cx + ((i - 1) % cols) * (cardW + gap)
        local ly = y + math.floor((i - 1) / cols) * (cardH + gap)
        local sel = cur == look.id
        local hover = self:mouseIn(lx, ly, cardW, cardH)
        self:rect(lx, ly, cardW, cardH, hover and C.btnHover or C.btn)
        self:miniScene(lx + 4, ly + 4, cardW - 8, prevH, look.swatch, look.id)
        local ny = ly + 4 + prevH + 4
        self:textC(fit(T("SLook_" .. look.id), F.body, cardW - 8), lx + cardW / 2, ny, C.text, F.body)
        self:textC(fit(T("SLookDesc_" .. look.id), F.small, cardW - 8), lx + cardW / 2, ny + fh(F.body), C.dim, F.small)
        if sel then self:frame(lx, ly, cardW, cardH, C.mint, 1, 2) else self:frame(lx, ly, cardW, cardH, C.line2, 1) end
        self:hit(lx, ly, cardW, cardH, CookieSlicerWindow.onShaderLook, look.id)
    end
    y = y + math.ceil(#CS.SHADER_LOOKS / cols) * (cardH + gap) + 4
    self:rect(cx, y, cw, 1, C.line)
    y = y + gap
    local look = CS.shaderLook(cur)
    self:text(T("SParams"), cx, y, C.text, F.body)
    self:text(T("SLook_" .. look.id), cx + tw(T("SParams"), F.body) + 12, y, C.mint, F.body)
    y = y + fh(F.body) + 8
    if look.off then
        y = self:para(T("SNatural"), cx, y, cw, C.dim, F.body) + gap
    else
        for _, prm in ipairs(CS.SH_PARAMS) do y = self:slider(cx, y, cw, prm, cur) end
        y = y + 6
        local rl = T("SResetLook")
        local rh = fh(F.body) + 14
        self:button(cx, y, tw(rl, F.body) + 40, rh, rl, F.body, CookieSlicerWindow.onResetLook, nil, "normal")
        y = y + rh + gap
    end
    y = y + p - gap
    self.lastH.shlooks = y - y0
    return y
end

-- right card without the helper: the simple colour layers (no install needed)
function CookieSlicerWindow:drawBasicLooks(x, y0, w)
    local F, p, gap = self.F, self.pad, self.gap
    self:card(x, y0, w, self.lastH.shbasic or 300)
    local cx, cw = x + p, w - 2 * p
    local y = y0 + p
    self:text(T("SBasic"), cx, y, C.text, F.title)
    y = y + fh(F.title) + 2
    y = self:para(T("NoCost"), cx, y, cw, C.dim, F.small) + gap
    local cols = 2
    local cardW = math.floor((cw - (cols - 1) * gap) / cols)
    local prevH = math.floor(cardW * 0.3)
    local cardH = prevH + 8 + fh(F.body) + fh(F.small) + 10
    for i, look in ipairs(CS.LOOKS) do
        local lx = cx + ((i - 1) % cols) * (cardW + gap)
        local ly = y + math.floor((i - 1) / cols) * (cardH + gap)
        local sel = CS.settings.look == look.id
        local hover = self:mouseIn(lx, ly, cardW, cardH)
        self:rect(lx, ly, cardW, cardH, hover and C.btnHover or C.btn)
        self:miniScene(lx + 4, ly + 4, cardW - 8, prevH, look.swatch, look.id)
        local ny = ly + 4 + prevH + 4
        self:textC(T("Look_" .. look.id), lx + cardW / 2, ny, C.text, F.body)
        self:textC(T("LookDesc_" .. look.id), lx + cardW / 2, ny + fh(F.body), C.dim, F.small)
        if sel then self:frame(lx, ly, cardW, cardH, C.mint, 1, 2) else self:frame(lx, ly, cardW, cardH, C.line2, 1) end
        self:hit(lx, ly, cardW, cardH, CookieSlicerWindow.onLook, look.id)
    end
    y = y + math.ceil(#CS.LOOKS / cols) * (cardH + gap) + 4

    -- brightness: - / + and three check squares as they look in the world now
    self:rect(cx, y, cw, 1, C.line)
    y = y + gap
    local b = tonumber(CS.settings.bright) or 0
    local bs = fh(F.title) + 14
    self:text(T("Bright"), cx, y + math.floor((bs - fh(F.title)) / 2), C.text, F.title)
    local bx = cx + tw(T("Bright"), F.title) + 20
    self:button(bx, y, bs, bs, "-", F.title, CookieSlicerWindow.onBright, -1, "normal")
    self:textC((b > 0 and "+" or "") .. tostring(b), bx + bs + 30, y + math.floor((bs - fh(F.title)) / 2), C.bright, F.title)
    self:button(bx + bs + 60, y, bs, bs, "+", F.title, CookieSlicerWindow.onBright, 1, "normal")
    local qx = bx + 2 * bs + 60 + 20
    local night = CS.nightNow()
    local q = math.min(bs, math.floor((cx + cw - qx - 12) / 3))
    for i, v in ipairs({ 0.0, 0.035, 0.09 }) do
        local r, g, bb = CS.through(v, v, v, night)
        self:rect(qx + (i - 1) * (q + 4), y + math.floor((bs - q) / 2), q, q, { r, g, bb })
        self:frame(qx + (i - 1) * (q + 4), y + math.floor((bs - q) / 2), q, q, C.line2, 1)
    end
    y = y + bs + 6
    y = self:para(T("BrightHelp"), cx, y, cw, C.dim, F.small) + gap
    local rl = T("Reset")
    local rh = fh(F.body) + 14
    self:button(cx, y, tw(rl, F.body) + 40, rh, rl, F.body, CookieSlicerWindow.onReset, nil, "normal")
    y = y + rh + p
    self.lastH.shbasic = y - y0
    return y
end

function CookieSlicerWindow:drawShader(x, y0, w)
    local half = math.floor((w - self.gap) / 2)
    local b1 = self:drawShaderReq(x, y0, half)
    local b2
    if CS.helperCanShade() then
        b2 = self:drawShaderLooks(x + half + self.gap, y0, w - half - self.gap)
    else
        b2 = self:drawBasicLooks(x + half + self.gap, y0, w - half - self.gap)
    end
    return math.max(b1, b2)
end

-- compare: the window sits on the left, the game on the right shows before | after
function CookieSlicerWindow:drawCompare()
    local F, pad, gap, W = self.F, self.pad, self.gap, self.width
    local hh = self.headH
    self:rect(0, 0, W, hh, C.head)
    self:rect(0, hh, W, 2, C.mint)
    local ty = math.floor((hh - fh(F.title)) / 2)
    self:rect(pad, ty + 3, 8, fh(F.title) - 6, C.mint)
    self:text("SHADER", pad + 20, ty, C.mint, F.title)
    local cl = T("CmpExit")
    local bw, bh = tw(cl, F.body) + 30, fh(F.body) + 12
    self:button(W - pad - bw, math.floor((hh - bh) / 2), bw, bh, cl, F.body, CookieSlicerWindow.onCompare, nil, "ghost")
    local cx, cw = pad, W - 2 * pad
    local y = hh + 2 + gap
    -- the looks, two per row
    local cur = CS.shaderLookId()
    local rowH = fh(F.body) + 16
    local colW = math.floor((cw - gap) / 2)
    for i, look in ipairs(CS.SHADER_LOOKS) do
        local lx = cx + ((i - 1) % 2) * (colW + gap)
        local ly = y + math.floor((i - 1) / 2) * (rowH + 6)
        local sel = cur == look.id
        local hover = self:mouseIn(lx, ly, colW, rowH)
        self:rect(lx, ly, colW, rowH, hover and C.btnHover or C.btn)
        self:miniScene(lx + 4, ly + 4, rowH * 2 - 8, rowH - 8, look.swatch, look.id)
        self:text(fit(T("SLook_" .. look.id), F.body, colW - rowH * 2 - 12), lx + rowH * 2 + 4, ly + 8, C.text, F.body)
        if sel then self:frame(lx, ly, colW, rowH, C.mint, 1, 2) else self:frame(lx, ly, colW, rowH, C.line2, 1) end
        self:hit(lx, ly, colW, rowH, CookieSlicerWindow.onShaderLook, look.id)
    end
    y = y + math.ceil(#CS.SHADER_LOOKS / 2) * (rowH + 6) + gap
    local look = CS.shaderLook(cur)
    if look.off then
        y = self:para(T("SNatural"), cx, y, cw, C.dim, F.body) + gap
    else
        for _, prm in ipairs(CS.SH_PARAMS) do y = self:slider(cx, y, cw, prm, cur) end
        y = y + 6
    end
    -- what it costs, measured
    local ms = tonumber(CS.pc.shader_ms)
    if ms and tonumber(CS.pc.shader_active) == 1 then
        local ok = ms <= CS.shaderBudget()
        y = self:para(T(ok and "Req_costOk" or "Req_costHigh", string.format("%.2f", ms), string.format("%.1f", CS.shaderBudget())),
            cx, y, cw, ok and C.mint or C.warn, F.small) + 4
    end
    y = self:para(T("CmpHint"), cx, y, cw, C.dim, F.small)
    -- the labels on the game, at the line
    local sw = getCore():getScreenWidth()
    if CS.shaderSplit and CS.shaderSplit > 0 then
        local lx = math.floor(CS.shaderSplit * sw) - self.x
        local b, a = T("Before"), T("After")
        local bw1, bw2 = tw(b, F.title) + 28, tw(a, F.title) + 28
        local th = fh(F.title) + 10
        self:rect(lx - bw1 - 12, 24, bw1, th, C.nav, 0.85)
        self:text(b, lx - bw1 + 2, 29, C.text, F.title)
        self:rect(lx + 12, 24, bw2, th, C.nav, 0.85)
        self:frame(lx + 12, 24, bw2, th, C.mint, 1)
        self:text(a, lx + 26, 29, C.mint, F.title)
    end
end

-- ---------------------------------------------------------------- version page

-- page: about (versions, the key, where the helper comes from)
function CookieSlicerWindow:drawAbout(x, y0, w)
    local F, p, gap = self.F, self.pad, self.gap
    self:card(x, y0, w, self.lastH.about or 300)
    local cx, cw = x + p, w - 2 * p
    local y = y0 + p - gap
    local firstRow = true
    local labelW = math.floor(cw * 0.3)
    local vx, vw = cx + labelW + gap, cw - labelW - gap
    local function row(label, value, color, note)
        if not firstRow then self:rect(cx, y, cw, 1, C.track) end
        firstRow = false
        y = y + gap
        self:text(fit(label, F.body, labelW), cx, y, C.dim, F.body)
        -- long values break at " | "
        local line = ""
        for part in string.gmatch(value .. " | ", "(.-) | ") do
            local try = line == "" and part or (line .. "  |  " .. part)
            if line ~= "" and tw(try, F.body) > vw then
                self:text(line, vx, y, color or C.text, F.body)
                y = y + fh(F.body) + 2
                line = part
            else
                line = try
            end
        end
        self:text(fit(line, F.body, vw), vx, y, color or C.text, F.body)
        y = y + fh(F.body) + 2
        if note then
            self:text(fit(note, F.small, vw), vx, y, C.dim, F.small)
            y = y + fh(F.small) + 2
        end
        y = y + gap - 2
    end
    local pc = CS.pc
    row(T("Ver_mod"), "v" .. CS.VERSION, C.mint, T("Ver_modNote"))
    if pc.fresh and pc.helper then
        if verLess(pc.helper, CS.HELPER_LATEST) then
            row(T("Ver_helper"), T("Ver_helperOld", tostring(pc.helper), CS.HELPER_LATEST), C.warn)
        else
            row(T("Ver_helper"), T("Ver_helperOn", tostring(pc.helper)), C.mint)
        end
    elseif pc.present then
        row(T("Ver_helper"), T("Ver_helperStopped"), C.warn)
    else
        row(T("Ver_helper"), T("Ver_helperNone"), C.dim)
    end
    row(T("Ver_key"), T("Ver_keyV", keyName()))
    row(T("Ver_setup"), T("Ver_setupV"))
    row(T("Ver_file"), "Zomboid/Lua/CookieSlicer_client.txt")
    y = y + p - gap
    self.lastH.about = y - y0
    return y
end

-- ---------------------------------------------------------------- game RAM chooser (helper 1.2.1+)

CS.HEAP_SIZES = { 3, 4, 6, 8, 10, 12, 16 } -- GB, the sizes offered (the helper suggests one of them)

local function heapLimit()
    local total = tonumber(CS.pc.ram_total_mb) or 16384
    return math.min(32768, math.max(3072, total - 2048)) -- what the helper accepts
end

function CookieSlicerWindow:onHeapSet(v)
    CS.heapPick = v
    CS.requestHeap(v)
end

-- game RAM for the next start: one button per standard size (the ones this PC can take),
-- "suggested" under the suggestion, "too much" / "too little" under sizes above what the
-- PC can spare or below what the game has used; then what the suggestion is based on
function CookieSlicerWindow:drawHeapPick(cx, y, cw, labelW)
    local F, gap = self.F, self.gap
    local pc = CS.pc
    local max = tonumber(pc.heap_max_mb)
    local rec, safe, peak = tonumber(pc.heap_recommend_mb), tonumber(pc.heap_safe_mb), tonumber(pc.heap_peak_mb)
    local pick = CS.heapPick or tonumber(pc.heap_next_mb) or max
    local vx, vw = cx, cw -- labelW 0 (the RAM tab): no label column
    if labelW > 0 then
        self:rect(cx, y, cw, 1, C.track)
        y = y + gap
        self:text(fit(T("Ver_heap"), F.body, labelW), cx, y, C.dim, F.body)
        vx, vw = cx + labelW + gap, cw - labelW - gap
    end
    local bh = fh(F.body) + 10
    local sizes = {}
    for _, g in ipairs(CS.HEAP_SIZES) do
        if g * 1024 <= heapLimit() then sizes[#sizes + 1] = g end
    end
    local function tag(mb)
        if rec and mb == rec then return T("Ver_heapTagRec"), C.mint end
        if safe and mb > safe then return T("Ver_heapTagHigh"), C.warn end
        if peak and mb < peak * 1.2 then return T("Ver_heapTagLow"), C.warn end
        return nil
    end
    local bw = 0
    for _, g in ipairs(sizes) do
        bw = math.max(bw, tw(T("Ver_heapPick", g), F.body) + 20)
        local tg = tag(g * 1024)
        if tg then bw = math.max(bw, tw(tg, F.small) + 8) end
    end
    local rowH = bh + fh(F.small) + 4
    local x, yy = vx, y - 4
    for _, g in ipairs(sizes) do
        if x + bw > vx + vw and x > vx then
            x, yy = vx, yy + rowH + 4
        end
        local mb = g * 1024
        self:button(x, yy, bw, bh, T("Ver_heapPick", g), F.body, CookieSlicerWindow.onHeapSet, mb, mb == pick and "primary" or "normal")
        local tg, tc = tag(mb)
        if tg then self:textC(tg, x + bw / 2, yy + bh + 2, tc, F.small) end
        x = x + bw + 6
    end
    y = yy + 4 + rowH + 4
    local now = pick ~= max and T("Ver_heapNow", gb(max), gb(pick)) or T("Ver_heapNowSame", gb(max))
    y = self:para(now, vx, y, vw, C.text, F.small) + 2
    if rec and safe then
        local adv = peak and T("Ver_heapAdvice", gb(rec), gb(peak), gb(safe)) or T("Ver_heapAdviceNew", gb(rec), gb(safe))
        y = self:para(adv, vx, y, vw, C.dim, F.small) + 2
    end
    if safe and pick > safe then
        y = self:para(T("Ver_heapTooHigh", gb(safe)), vx, y, vw, C.warn, F.small) + 2
    elseif peak and pick < peak * 1.2 then
        y = self:para(T("Ver_heapTooLow", gb(peak)), vx, y, vw, C.warn, F.small) + 2
    end
    return y + gap - 2
end

-- ---------------------------------------------------------------- less RAM (version page)

local function size(bytes)
    local mb = (tonumber(bytes) or 0) / 1048576
    if mb >= 1024 then return tostring(round1(mb / 1024)) .. " GB" end
    return tostring(round(mb)) .. " MB"
end

-- CookieSlicer_heap.txt, read again only when the helper wrote a new one
local function heapData(pc)
    local t = tonumber(pc.heap_report_t)
    if not t then return CS.heapData end
    if not CS.heapData or CS.heapData.t ~= t then
        local d = CS.readKV("CookieSlicer_heap.txt")
        if d then
            d.t = t
            CS.heapData = d
        end
    end
    return CS.heapData
end

-- RAM savers (on / off from the next start), what Windows sees, what uses the RAM
-- ---------------------------------------------------------------- speed-ups + record (version page, helper 1.3.0+)

local function pct(a, b)
    a, b = tonumber(a) or 0, tonumber(b) or 0
    if a + b <= 0 then return nil end
    return round(a * 100 / (a + b))
end

local function count(v)
    local s = tostring(math.floor(tonumber(v) or 0))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    if out:sub(1, 1) == "," then out = out:sub(2) end
    return out
end

local function mmss(s)
    s = math.max(0, math.floor(tonumber(s) or 0))
    return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

-- page "Speed Slicer": the server's Cookie Slicer speed-ups on this PC (on / off at once), what
-- they did since the game started; "record 3 minutes" and where the file is
function CookieSlicerWindow:onGc(on)
    if CS.requestGc then CS.requestGc(on) end
    self.hcache = nil
end

function CookieSlicerWindow:onKeepMine(on)
    if CS.requestKeepMine then CS.requestKeepMine(on) end
    self.hcache = nil
end

function CookieSlicerWindow:onLogo(on)
    if CS.requestLogo then CS.requestLogo(on) end
end

function CookieSlicerWindow:onCopy(text)
    pcall(function() Clipboard.setClipboard(tostring(text)) end)
    self.copied = text
end

-- Cookie Pace (shared/02_CookiePace.lua): admins, in game. The switch is for this game
-- only; while this shows, a test handler counts how often a paced handler runs.
function CookieSlicerWindow:drawPace(cx, y, cw)
    local F, gap = self.F, self.gap
    local P = CookiePace
    P.wantProbe()
    self:rect(cx, y, cw, 1, C.track)
    y = y + gap
    local on = not P.adminOff
    y = self:switchRow(cx, y, cw, T("Pace_switch"), on, CookieSlicerWindow.onPace, not on)
    y = self:para(T("Pace_note"), cx + 4, y + 2, cw - 8, C.dim, F.small) + 2
    if not P.sandboxOn then
        y = self:para(T("Pace_sandboxOff"), cx + 4, y, cw - 8, C.warn, F.small) + 2
    end
    local listed, paced = 0, {}
    for _, e in ipairs(P.LIST) do if not e.quiet then listed = listed + 1 end end
    for _, rec in ipairs(P.paced) do
        if not rec.entry.quiet then
            local n = rec.runs + rec.skips
            paced[#paced + 1] = tostring(rec.entry.mod) .. " " .. tostring(rec.entry.file) .. ":"
                .. tostring(rec.entry.line or "*") .. (n > 0 and (" " .. round(rec.runs * 100 / n) .. "%") or "")
        end
    end
    y = self:para(T("Pace_list", tostring(#paced), tostring(listed)) .. (#paced > 0 and (" | " .. table.concat(paced, " | ")) or ""),
        cx + 4, y, cw - 8, C.soft, F.small) + 2
    y = self:drawMeasure(cx, y, cw)
    if P.on then
        local saved, dead = 0, 0
        for _, rec in ipairs(P.paced) do
            if not rec.entry.quiet then
                saved = saved + (rec.saved or 0)
                if rec.dead then dead = dead + 1 end
            end
        end
        local st = T(P.active and "Pace_active" or "Pace_idle", tostring(round(P.frameMs)))
        if P.active and #paced > 0 then st = st .. " " .. T("Pace_saved", tostring(round(saved))) end
        if dead > 0 then st = st .. " " .. T("Pace_dead", tostring(dead)) end
        y = self:para(st, cx + 4, y, cw - 8, C.soft, F.small) + 2
    end
    local r, last = P.rate, P.probe.last
    local total = r.near + r.seen + r.unseen + r.crowd
    if not P.on then
        y = self:para(T("Pace_off"), cx + 4, y, cw - 8, C.dim, F.small) + 2
    elseif last and total > 0 then
        local expect = (r.near + r.seen / P.EVERY_SEEN + r.unseen / P.EVERY_UNSEEN + r.crowd / P.EVERY_CROWD) * 100 / total
        local n = last.runs + last.skips
        local ran = n > 0 and round(last.runs * 100 / n) or 0
        y = self:para(T("Pace_bands", count(r.near), count(r.seen), count(r.unseen + r.crowd), count(P.zombies))
            .. (P.crowd and T("Pace_crowd") or ""), cx + 4, y, cw - 8, C.soft, F.small) + 2
        y = self:para(T("Pace_probe", ran .. "%", round(expect) .. "%"), cx + 4, y, cw - 8, C.mint, F.small) + 2
    else
        y = self:para(T("Pace_wait"), cx + 4, y, cw - 8, C.dim, F.small) + 2
    end
    return y + gap - 2
end

-- Cookie Profiler (shared/00_CookieProfiler.lua) from the window: one switch writes the
-- file the profiler reads at the next start, the page then lists the heaviest handlers
-- from the report it wrote. Admins only (the Pace block is).
local MEASURE_FILE = "CookieSlicer_measure_client.txt"
local REPORT_FILE = "CookieProfile_client_report.txt"

local function readFirstLine(name)
    if not getFileReader then return nil end
    local ok, r = pcall(getFileReader, name, false)
    if not ok or not r then return nil end
    local okL, line = pcall(function() return r:readLine() end)
    pcall(function() r:close() end)
    return okL and line and tostring(line) or nil
end

-- the first rows of "Top functions" in the report: share of the main thread, mod, file:line
local function heavyRows(n)
    if not getFileReader then return nil end
    local ok, r = pcall(getFileReader, REPORT_FILE, false)
    if not ok or not r then return nil end
    local rows, inTop, skip = {}, false, 0
    for _ = 1, 400 do
        local okL, line = pcall(function() return r:readLine() end)
        if not okL or not line then break end
        line = tostring(line)
        if string.sub(line, 1, 16) == "== Top functions" then
            inTop, skip = true, 1
        elseif inTop and skip > 0 then
            skip = skip - 1
        elseif inTop then
            if line == "" or string.sub(line, 1, 3) == "== " then break end
            line = string.gsub(line, "%s+", " ")
            rows[#rows + 1] = line
            if #rows >= n then break end
        end
    end
    pcall(function() r:close() end)
    return rows
end

function CookieSlicerWindow:drawMeasure(cx, y, cw)
    local F = self.F
    -- the files are read again every 2 s at most (this is drawn every frame)
    local now = getTimestampMs()
    local m = CookieSlicerWindow.measureCache
    if not m or now - m.at > 2000 or now < m.at then
        local want = string.lower(string.gsub(readFirstLine(MEASURE_FILE) or "", "%s", ""))
        m = { at = now, on = want == "once" or want == "on", rows = heavyRows(6) }
        CookieSlicerWindow.measureCache = m
    end
    local on = m.on
    y = self:switchRow(cx, y, cw, T("Measure_switch"), on, CookieSlicerWindow.onMeasure, not on)
    y = self:para(T(on and "Measure_next" or "Measure_note"), cx + 4, y + 2, cw - 8, C.dim, F.small) + 2
    local rows = m.rows
    if rows and #rows > 0 then
        y = self:para(T("Measure_last"), cx + 4, y, cw - 8, C.soft, F.small) + 2
        for _, line in ipairs(rows) do
            y = self:para(line, cx + 8, y, cw - 12, C.soft, F.small) + 1
        end
        y = y + 2
    end
    return y
end

function CookieSlicerWindow:onMeasure(on)
    if not getFileWriter then return end
    local ok, w = pcall(getFileWriter, MEASURE_FILE, true, false)
    if ok and w then
        w:writeln(on and "once" or "off")
        w:close()
    end
    CookieSlicerWindow.measureCache = nil
end

-- smoother driving + zombies in 3D (helper 1.4.0): what the helper says now, or what was just asked
local function smoothValue(pc, key, dflt)
    local asked = CS.smoothAsked and CS.smoothAsked[key]
    if asked and CS.smoothAskedT and getTimestampMs() - CS.smoothAskedT < 6000 then return tonumber(asked) or dflt end
    return tonumber(pc[key]) or dflt
end

CookieSlicerWindow.ZOMBIES_3D = { 510, 300, 200, 150 }

-- ---------------------------------------------------------------- rows and cards (1.8.0)

-- small boxed word at the right of a row: when the switch takes effect
function CookieSlicerWindow:tag(text, rx, y, warn)
    local F = self.F
    local w = tw(text, F.small) + 12
    self:frame(rx - w, y, w, fh(F.small) + 2, warn and C.warn or C.line2, warn and 0.6 or 1)
    self:textC(text, rx - w / 2, y + 1, warn and C.warn or C.dim, F.small)
    return w
end

-- one option: its name, one line on what you get, when it takes effect, an "i" (the long
-- explanation shows under the mouse) and a switch.
-- o = { title, desc, when, whenWarn, tip = { title, body, yours }, on (nil = no switch),
--       na (words instead of the switch), fn, arg, first }
function CookieSlicerWindow:optRow(x, y, w, o)
    local F = self.F
    local H = F.head or F.body
    local trackW, trackH = math.floor(fh(F.body) * 2.4), fh(F.body) + 4
    local infoS = math.max(12, fh(F.body) - 8)
    -- "right away" and "running" say nothing new next to a switch: only "after a restart" is shown
    local when = o.whenWarn and o.when or nil
    local right = 0
    if o.on ~= nil then right = right + trackW + 12 end
    if o.na then right = right + tw(o.na, F.small) + 12 end
    if o.tip then right = right + infoS + 12 end
    if when then right = right + tw(when, F.small) + 24 end
    local is = o.icon and (fh(H) + 4) or 0
    local left = o.icon and (is + 12) or 0
    local textW = w - right - 12 - left
    local lines = o.desc and wrap(o.desc, F.small, textW) or {}
    local padY = 11
    local rowH = padY + fh(H) + (#lines > 0 and 3 or 0) + #lines * (fh(F.small) + 3) + padY
    if not o.first then self:rect(x, y, w, 1, C.track) end
    local can = o.fn ~= nil and o.on ~= nil
    if can and self:mouseIn(x, y, w, rowH) then self:rect(x, y + 1, w, rowH - 1, C.btnHover, 0.6) end
    if o.icon then self:icon(o.icon, x + 6, y + padY - 2, is, (o.on and not o.na) and C.mint or C.faint) end
    self:text(fit(o.title, H, textW), x + 6 + left, y + padY, o.na and C.dim or C.bright, H)
    local ly = y + padY + fh(H) + 3
    for _, l in ipairs(lines) do
        self:text(l, x + 6 + left, ly, C.dim, F.small)
        ly = ly + fh(F.small) + 3
    end
    local rx = x + w - 2
    local my = y + math.floor(rowH / 2)
    if o.on ~= nil then
        local tx, ty = rx - trackW, my - math.floor(trackH / 2)
        self:rect(tx, ty, trackW, trackH, o.on and C.mintDark or C.off)
        local k = trackH - 6
        self:rect(o.on and (tx + trackW - k - 3) or (tx + 3), ty + 3, k, k, o.on and C.knob or C.faint)
        rx = tx - 12
    end
    if o.na then
        self:textR(o.na, rx, my - math.floor(fh(F.small) / 2), C.faint, F.small)
        rx = rx - tw(o.na, F.small) - 12
    end
    if o.tip then
        self:info(rx - infoS, my - math.floor(fh(F.body) / 2), F.body)
        rx = rx - infoS - 12
    end
    if when then self:tag(when, rx, my - math.floor((fh(F.small) + 2) / 2), true) end
    if can then self:hit(x, y, w, rowH, o.fn, o.arg) end
    if o.tip then self:tipAt(x, y, w, rowH, o.tip) end
    return y + rowH
end

-- one line of a check list: a coloured mark, what it is, and below it what it means
-- it = { level = "ok" | "warn" | "info", title, sub = { lines } }; page: a click goes there
function CookieSlicerWindow:statRow(x, y, w, it, first, short, page)
    local F = self.F
    if not first then self:rect(x, y, w, 1, C.track) end
    local c = it.level == "warn" and C.warn or (it.level == "ok" and C.mint or C.faint)
    local y0 = y
    local H = F.head or F.body
    y = y + 11
    local is = fh(H)
    self:icon(LEVEL_ICON[it.level] or "info", x + 2, y, is, c)
    local tx, textW = x + is + 12, w - is - 12
    for _, l in ipairs(wrap(it.title, H, textW)) do
        self:text(l, tx, y, C.bright, H)
        y = y + fh(H) + 3
    end
    for i, s in ipairs(it.sub or {}) do
        if short and i > 1 then break end
        y = self:para(s, tx, y, textW, C.dim, F.small)
    end
    y = y + 9
    if page then
        if self:mouseIn(x, y0, w, y - y0) then self:frame(x, y0 + 1, w, y - y0 - 1, C.line2, 1) end
        self:hit(x, y0, w, y - y0, CookieSlicerWindow.onPage, page)
    end
    return y
end

-- small grey heading inside a card
function CookieSlicerWindow:label(text, x, y)
    local f = self.F.body
    self:rect(x, y + 2, 3, fh(f) - 4, C.mint)
    self:text(text, x + 10, y, C.soft, f)
    return y + fh(f) + 10
end

-- a card whose height is known only after its content is drawn: the frame uses the
-- height of the frame before
function CookieSlicerWindow:cardOpen(key, x, y, w)
    self:card(x, y, w, self.lastH[key] or 120)
    return x + self.pad, y + self.pad, w - 2 * self.pad
end

function CookieSlicerWindow:cardClose(key, y0, y, minBottom)
    local b = y + self.pad
    if minBottom and b < minBottom then b = minBottom end
    self.lastH[key] = b - y0
    return b
end

-- the four levels in one row, and what the chosen one does
function CookieSlicerWindow:presets(cx, y, cw)
    local F = self.F
    local cur = CS.tuneCurrentPreset()
    local n = #CS.PRESETS
    local segW, segH = math.floor(cw / n), fh(F.body) + 16
    for i, id in ipairs(CS.PRESETS) do
        local sx = cx + (i - 1) * segW
        local sw = (i == n) and (cx + cw - sx) or segW
        self:button(sx, y, sw, segH, T("P_" .. id), F.body, CookieSlicerWindow.onPreset, id, cur == id and "primary" or "normal")
    end
    return self:para(T("PD_" .. cur), cx, y + segH + 6, cw, C.soft, F.small)
end

-- "Game health" as a list (CookieSlicer_Health.lua), read again once a second at most
function CookieSlicerWindow:health()
    local now = getTimestampMs()
    local h = self.hcache
    if not h or now - h.at > 1000 or now < h.at then
        h = { at = now, items = {}, warn = 0 }
        if CS.healthItems then
            local ok, items, keep, gc = pcall(CS.healthItems)
            if ok and items then h.items, h.keep, h.gc = items, keep, gc end
        end
        for _, it in ipairs(h.items) do
            if it.level == "warn" then h.warn = h.warn + 1 end
        end
        self.hcache = h
    end
    return h
end

-- the helper as one line of a check list
local function helperItem()
    local pc = CS.pc
    if pc.fresh and pc.helper then
        if verLess(pc.helper, CS.HELPER_LATEST) then
            return { level = "warn", title = T("Hi_helperOld", tostring(pc.helper), CS.HELPER_LATEST), sub = { T("Hi_setup1") } }
        end
        return { level = "ok", title = T("Hi_helperOn", tostring(pc.helper)), sub = {} }
    elseif pc.present then
        return { level = "warn", title = T("Hi_helperStopped"), sub = { T("Hi_setup3") } }
    end
    return { level = "info", title = T("Hi_helperNone"), sub = { T("Hi_helperNoneD") } }
end

-- ---------------------------------------------------------------- tabs (top)

local PAGES = { "ov", "smooth", "ram", "shader", "check", "about" }
local PAGE_OLD = { perf = "ov", speed = "smooth", version = "about" } -- the pages up to 1.7.1
CookieSlicerWindow.PAGES, CookieSlicerWindow.PAGE_OLD = PAGES, PAGE_OLD

local function isAdmin()
    local ok, yes = pcall(function() return CookiePace ~= nil and getPlayer() ~= nil and CookiePace.isAdmin() end)
    return ok and yes == true
end

function CookieSlicerWindow:drawTabs(y, h)
    local F, W, pad = self.F, self.width, self.pad
    self:rect(0, y, W, h, C.nav)
    self:rect(0, y + h, W, 1, C.line)
    local warn = self:health().warn
    local x = pad
    local function tab(id, right)
        local label = T("Tab_" .. id)
        local dot = id == "check" and warn > 0
        local TF = F.head or F.body
        local is = fh(TF) - 2
        local w = is + 8 + tw(label, TF) + 32 + (dot and 14 or 0)
        local tx = right and (W - pad - w) or x
        local sel = self.page == id
        local hover = self:mouseIn(tx, y, w, h)
        local tc = sel and C.mint or (hover and C.bright or C.soft)
        self:icon(TAB_ICON[id], tx + 16, y + math.floor((h - is) / 2), is, sel and C.mint or (hover and C.bright or C.dim))
        self:text(label, tx + 16 + is + 8, y + math.floor((h - fh(TF)) / 2), tc, TF)
        if dot then self:rect(tx + w - 20, y + math.floor(h / 2) - 4, 8, 8, C.warn) end
        if sel then self:rect(tx, y + h - 3, w, 3, C.mint) end
        self:hit(tx, y, w, h, CookieSlicerWindow.onPage, id)
        if not right then x = x + w end
    end
    for _, id in ipairs(PAGES) do tab(id, false) end
    if isAdmin() then
        tab("admin", true)
    elseif self.page == "admin" then
        self.page = "ov"
    end
end

-- ---------------------------------------------------------------- page: overview

-- the short word under a gauge, and whether it is a warning
local function gaugeWord(id, pc)
    if id == "ram" then
        local used = tonumber(pc.heap_live_mb)
        if not used or used == 0 then used = tonumber(pc.heap_used_mb) end
        local max = tonumber(pc.heap_max_mb)
        if not used or not max or max <= 0 then return nil end
        local p = used * 100 / max
        if p > 85 then return T("G_full"), true end
        return T(p < 70 and "Y_q_enough" or "Y_q_tight"), false
    elseif id == "pcram" then
        local free = tonumber(pc.ram_free_mb)
        if not free then return nil end
        if free < 1500 then return T("G_low"), true end
        return T("Y_q_enough"), false
    elseif id == "cpu" then
        local cpu = tonumber(pc.cpu_total)
        if not cpu then return nil end
        if cpu > 90 then return T("G_cpuFull"), true end
        return T("G_cpuOk"), false
    elseif id == "main" then
        local main = tonumber(pc.main_thread)
        if not main then return nil end
        if main >= 90 then return T("G_mainFull"), true end
        return T(main < 70 and "G_mainOk" or "G_mainBusy"), main >= 80
    end
    return nil
end
CookieSlicerWindow.gaugeWord = gaugeWord

-- which sentence the top line says: the verdict's reason, or "not in a game yet"
local OV_GO = { main = true, uifps = true, tune = true, low_fps = true }
local function overviewKey(tip, inGame)
    if not inGame and (tip == "fine" or OV_GO[tip]) then return "menu" end
    return tip
end
CookieSlicerWindow.overviewKey = overviewKey

function CookieSlicerWindow:drawOverview(x, y0, w, fill)
    local F, p, gap = self.F, self.pad, self.gap
    local pc = CS.pc
    local level, tip = CS.verdict()
    self.tip = tip
    local inGame = getPlayer() ~= nil
    local key = overviewKey(tip, inGame)
    local y = y0

    -- 1. what is going on, in one line, and the button that fixes it
    local lc = key == "menu" and C.faint or levelColor(level)
    local vh = fh(F.title) + fh(F.small) + 22
    self:rect(x, y, w, vh, lc, 0.08)
    self:rect(x, y, 5, vh, lc)
    local tx = x + 5 + p
    do
        local is = fh(F.title) + 8
        self:icon(key == "menu" and "info" or (level == "good" and "ok" or "warn"), tx, y + math.floor((vh - is) / 2), is, lc)
        tx = tx + is + p
    end
    if key ~= "menu" then
        local word = T(level == "good" and "Good" or (level == "ok" and "Ok" or "Heavy"))
        local pw, ph = tw(word, F.body) + 28, fh(F.body) + 10
        local py = y + math.floor((vh - ph) / 2)
        self:rect(tx, py, pw, ph, lc, 0.12)
        self:frame(tx, py, pw, ph, lc, 1, 2)
        self:textC(word, tx + pw / 2, py + 5, lc, F.body)
        self:tipAt(tx, py, pw, ph, "state")
        tx = tx + pw + p
    end
    local rec, max = tonumber(pc.heap_recommend_mb), tonumber(pc.heap_max_mb) or 0
    if pc.heap_next_mb and tonumber(pc.heap_next_mb) then self.fixDone = T("RamQueued", gb(pc.heap_next_mb)) end
    local sub = T("Ov_S_" .. key)
    local bl, bfn, barg
    if key == "ram_heap" then
        if self.fixDone then
            sub = self.fixDone
        elseif rec and rec > max then
            bl, bfn, barg = T("FixRam", gb(rec)), CookieSlicerWindow.onFix, rec
        else
            bl, bfn, barg = T("Ov_goRam"), CookieSlicerWindow.onPage, "ram"
        end
    elseif OV_GO[key] then
        bl, bfn, barg = T("Ov_goSmooth"), CookieSlicerWindow.onPage, "smooth"
    end
    local tr = x + w - p
    if bl then
        local bw, bh = tw(bl, F.body) + 32, fh(F.body) + 14
        self:button(tr - bw, y + math.floor((vh - bh) / 2), bw, bh, bl, F.body, bfn, barg, "primary")
        tr = tr - bw - p
    end
    self:text(fit(T("Ov_T_" .. key), F.title, tr - tx), tx, y + 10, C.text, F.title)
    self:text(fit(sub, F.small, tr - tx), tx, y + 12 + fh(F.title), C.dim, F.small)
    y = y + vh + gap

    -- 2. FPS and the four numbers, a card each
    local H = F.head or F.body
    local f = CS.fps
    local playing = inGame and f.n > 0
    local num = playing and tostring(round(f.avg)) or "--"
    local sub1 = playing and T("FpsLine", tostring(round(f.min))) or T("FpsMenu")
    local ch = math.max(fh(F.num), fh(H) + fh(F.small) + 2) + 2 * 10 + 12
    local fpsW = math.max(math.floor(w * 0.2), tw(num, F.num) + 12 + tw("FPS", F.small) + 2 * p)
    self:card(x, y, fpsW, ch)
    self:text(num, x + p, y + math.floor((ch - fh(F.num)) / 2), C.bright, F.num)
    self:text(fit(sub1, F.small, fpsW - 2 * p - tw(num, F.num) - 10), x + p + tw(num, F.num) + 10,
        y + math.floor((ch - fh(F.num)) / 2) + fh(F.num) - fh(F.small) - 6, C.dim, F.small)
    self:tipAt(x, y, fpsW, ch, "fps")
    local ms4 = metrics()
    local gw = math.floor((w - fpsW - 4 * gap) / 4)
    for i, it in ipairs(ms4) do
        local mx = x + fpsW + gap + (i - 1) * (gw + gap)
        local word, bad
        if pc.fresh then word, bad = gaugeWord(it.id, pc) end
        local col = bad and C.warn or C.mint
        self:card(mx, y, gw, ch)
        local is = fh(H) + 6
        self:icon(GAUGE_ICON[it.id], mx + 10, y + 10, is, bad and C.warn or C.dim)
        local vx = mx + 10 + is + 10
        self:text(fit(it.value, H, mx + gw - 10 - vx), vx, y + 8, bad and C.warn or C.bright, H)
        local lab = it.label
        if word and tw(lab .. " - " .. word, F.small) <= mx + gw - 10 - vx then lab = lab .. " - " .. word end
        self:text(fit(lab, F.small, mx + gw - 10 - vx), vx, y + 8 + fh(H) + 2, bad and C.warn or C.dim, F.small)
        local by = y + ch - 14
        self:rect(mx + 10, by, gw - 20, 6, C.track)
        if it.frac2 then self:rect(mx + 10, by, math.floor((gw - 20) * clamp(it.frac2, 0, 1)), 6, it.color or col, 0.3) end
        if it.frac then self:rect(mx + 10, by, math.floor((gw - 20) * clamp(it.frac, 0, 1)), 6, it.color or col) end
        self:tipAt(mx, y, gw, ch, it.id)
    end
    y = y + ch
    if not pc.fresh then
        y = self:para(T(pc.present and "HelperStopped" or "NoHelper"), x, y + 6, w, C.dim, F.small)
    end
    y = y + gap

    -- 3. the levels in one row, and next to them what the last change did
    local segH = fh(F.body) + 16
    local lw = tw(T("Ov_level"), F.small) + 12
    self:text(T("Ov_level"), x, y + math.floor((segH - fh(F.small)) / 2), C.dim, F.small)
    local pw = math.floor(w * 0.46)
    local cur = CS.tuneCurrentPreset()
    local n = #CS.PRESETS
    for i, id in ipairs(CS.PRESETS) do
        local sx = x + lw + math.floor((i - 1) * pw / n)
        local sw = x + lw + math.floor(i * pw / n) - sx
        self:button(sx, y, sw, segH, T("P_" .. id), F.body, CookieSlicerWindow.onPreset, id, cur == id and "primary" or "normal")
    end
    local hx = x + lw + pw + p
    local msr = CS.measure
    local hint, hc = T("Ov_tilesHint"), C.dim
    if self.tuneMsg then
        hint, hc = self.tuneMsg, C.mint
    elseif msr and msr.before and msr.after then
        hint, hc = T("Meas") .. " " .. T("MeasDone", tostring(round(msr.before)), tostring(round(msr.after))), C.soft
    end
    self:text(fit(hint, F.small, x + w - hx), hx, y + math.floor((segH - fh(F.small)) / 2), hc, F.small)
    y = y + segH + gap

    -- 4. every switch as a tile: a picture, a short name, what you get. A click turns it on / off
    local tiles = self:tiles()
    local cols = 7
    local rows = math.max(1, math.ceil(#tiles / cols))
    local tw7 = math.floor((w - (cols - 1) * gap) / cols)
    local minH = 12 + (fh(H) + 8) + 8 + 2 * fh(F.body) + 2 + fh(F.small) + fh(F.small) + 6 + 12
    local th = math.max(minH, math.floor((fill - y - (rows - 1) * gap) / rows))
    for i, t in ipairs(tiles) do
        local c, r = (i - 1) % cols, math.floor((i - 1) / cols)
        local tx0 = x + c * (tw7 + gap)
        local ty0 = y + r * (th + gap)
        local wd = (c == cols - 1) and (x + w - tx0) or tw7
        self:tile(tx0, ty0, wd, th, t)
    end
    return y + rows * th + (rows - 1) * gap
end

-- the switches of the Overview's tiles: { icon, title, gain, on, fn, arg, restart, tip }
function CookieSlicerWindow:tiles()
    local pc = CS.pc
    local out = {}
    if not CS.helperHas(CS.SPEED_HELPER_MIN) then
        out[#out + 1] = { icon = "info", title = T("Tile_helper"), gain = T("Gain_helper"), fn = CookieSlicerWindow.onPage, arg = "about", link = true }
    else
        local setUp = pc.speed_classes ~= nil
        local now = tostring(pc.speed_now) == "1"
        local nextOn = tostring(pc.speed_next) ~= "0"
        if CS.speedAsked ~= nil then
            nextOn = CS.speedAsked == 1
            now = setUp and nextOn
        end
        out[#out + 1] = { icon = "bolt", title = T("Tile_speed"), gain = T("Gain_speed"), on = nextOn, restart = nextOn and not now,
            fn = CookieSlicerWindow.onSpeed, arg = not nextOn, tip = { title = T("Sm_speed"), body = T("Ver_speedNote") } }
        local aside = pc.fresh and pc.aside and string.find("," .. tostring(pc.aside) .. ",", ",smooth,", 1, true)
        if CS.helperHas(CS.SMOOTH_HELPER_MIN) and not aside and not (pc.fresh and pc.smooth_classes == nil) then
            local on = smoothValue(pc, "chunk_ms", 4) > 0
            out[#out + 1] = { icon = "wheel", title = T("Tile_drive"), gain = T("Gain_drive"), on = on,
                fn = CookieSlicerWindow.onSmoothDrive, arg = not on, tip = { title = T("Sm_drive"), body = T("Ver_smoothDriveNote") } }
        end
        if CS.helperHas(CS.GC_HELPER_MIN) and pc.logo_next ~= nil then
            local on = tostring(pc.logo_next) ~= "0"
            if CS.logoAsked ~= nil and CS.logoAskedT and getTimestampMs() - CS.logoAskedT < 6000 then on = CS.logoAsked == 1 end
            out[#out + 1] = { icon = "skip", title = T("Tile_logo"), gain = T("Gain_logo"), on = on, restart = true,
                fn = CookieSlicerWindow.onLogo, arg = not on, tip = { title = T("Sm_logo"), body = T("Sm_logoNote") } }
        end
    end
    for _, item in ipairs(CS.TUNE) do
        local good = CS.tuneIsGood(item)
        if good ~= nil then
            out[#out + 1] = { icon = TUNE_ICON[item.id], title = T("Tile_" .. item.id), gain = T("Gain_" .. item.id), on = good,
                restart = item.restart == true, fn = CookieSlicerWindow.onToggle, arg = item.id,
                tip = { title = T("Tune_" .. item.id), body = T("TuneD_" .. item.id) } }
        end
    end
    if CS.helperHas(CS.JOIN_HELPER_MIN) then
        local now = tostring(pc.ramsave_now) == "1"
        local on = tostring(pc.ramsave_next) ~= "0"
        if CS.ramsaveAsked ~= nil then on = CS.ramsaveAsked == 1 end
        out[#out + 1] = { icon = "leaf", title = T("Tile_ramsave"), gain = T("Gain_ramsave"), on = on, restart = on ~= now,
            fn = CookieSlicerWindow.onRamSave, arg = not on, tip = { title = T("Ver_ramsave"), body = T("Ver_ramsaveNote") } }
    end
    return out
end

function CookieSlicerWindow:tile(x, y, w, h, t)
    local F = self.F
    local H = F.head or F.body
    local hover = self:mouseIn(x, y, w, h)
    self:rect(x, y, w, h, hover and C.btnHover or C.card)
    if t.on then self:rect(x, y, w, h, C.mint, 0.05) end
    self:frame(x, y, w, h, t.on and C.mintDark or (hover and C.line2 or C.line), 1)
    local is = fh(H) + 8
    self:icon(t.icon, x + 12, y + 12, is, t.on and C.mint or (t.link and C.warn or C.faint))
    if t.on ~= nil then -- the small switch, top right
        local sw, sh = math.floor(fh(F.small) * 2), fh(F.small) + 2
        local sx, sy = x + w - 12 - sw, y + 12 + math.floor((is - sh) / 2)
        self:rect(sx, sy, sw, sh, t.on and C.mintDark or C.off)
        local k = sh - 6
        self:rect(t.on and (sx + sw - k - 3) or (sx + 3), sy + 3, k, k, t.on and C.knob or C.faint)
    end
    local ty = y + 12 + is + 8
    local lines = wrap(t.title, F.body, w - 24)
    for i = 1, math.min(2, #lines) do
        local l = lines[i]
        if i == 2 and #lines > 2 then l = fit(l .. " " .. lines[3], F.body, w - 24) end
        self:text(l, x + 12, ty, t.on == false and C.soft or C.bright, F.body)
        ty = ty + fh(F.body) + 1
    end
    self:text(fit(t.gain, F.small, w - 24), x + 12, ty + 1, C.dim, F.small)
    if t.restart then self:text(fit(T("W_restart"), F.small, w - 24), x + 12, y + h - 12 - fh(F.small), C.warn, F.small) end
    if t.fn then self:hit(x, y, w, h, t.fn, t.arg) end
    if t.tip then self:tipAt(x, y, w, h, t.tip) end
end

-- ---------------------------------------------------------------- page: make it smooth

-- the helper's speed-ups: the game looks the same with them
function CookieSlicerWindow:boostRows(x, y, w)
    local F = self.F
    local pc = CS.pc
    -- set up at the game start: switched off at the start = from the next start
    local setUp = pc.speed_classes ~= nil
    local now = tostring(pc.speed_now) == "1"
    local nextOn = tostring(pc.speed_next) ~= "0"
    if CS.speedAsked ~= nil then -- until the helper has read it
        nextOn = CS.speedAsked == 1
        now = setUp and nextOn
    end
    local yours
    if now then
        local parts = {}
        local ev = pct(pc.speed_ev_fast, pc.speed_ev_searched)
        if ev then parts[#parts + 1] = T("Ver_speedEv", tostring(ev)) end
        parts[#parts + 1] = T("Ver_speedErr", count(pc.speed_err_cut))
        if tostring(pc.speed_main) == "1" then parts[#parts + 1] = T("Ver_speedEnt", count(pc.speed_ent_fast)) end
        yours = T("Ver_speedSince") .. " " .. table.concat(parts, " | ")
    end
    y = self:optRow(x, y, w, { icon = "bolt", title = T("Sm_speed"), desc = T("Sm_speedD"), first = true,
        when = nextOn and T(now and "W_running" or "W_restart") or nil, whenWarn = nextOn and not now,
        tip = { title = T("Sm_speed"), body = T("Ver_speedNote"), yours = yours },
        on = nextOn, fn = CookieSlicerWindow.onSpeed, arg = not nextOn })
    if pc.speed_failed then
        y = self:para(T("Ver_speedPart", tostring(pc.speed_failed)), x + 4, y, w - 8, C.warn, F.small) + 4
    end

    -- smoother driving + zombies in 3D (helper 1.4.0)
    if not CS.helperHas(CS.SMOOTH_HELPER_MIN) then
        self:rect(x, y, w, 1, C.track)
        y = self:para(T("Ver_smoothOld", tostring(pc.helper), CS.SMOOTH_HELPER_MIN), x + 4, y + 8, w - 8, C.warn, F.small) + 4
    elseif pc.fresh and pc.aside and string.find("," .. tostring(pc.aside) .. ",", ",smooth,", 1, true) then
        self:rect(x, y, w, 1, C.track) -- another optimizer does these jobs: the Check tab says which
        y = self:para(T("Sm_aside"), x + 4, y + 8, w - 8, C.dim, F.small) + 4
    elseif pc.fresh and pc.smooth_classes == nil then -- the helper could not set it up at this start
        self:rect(x, y, w, 1, C.track)
        y = self:para(T("Ver_smoothPart", "IsoChunkMap, IsoWorld"), x + 4, y + 8, w - 8, C.warn, F.small) + 4
    else
        local on = smoothValue(pc, "chunk_ms", 4) > 0
        local since = on and pc.chunks_done and T("Ver_smoothSince", count(pc.chunks_done), count(pc.chunks_waited)) or nil
        y = self:optRow(x, y, w, { icon = "wheel", title = T("Sm_drive"), desc = T("Sm_driveD"), when = T("W_now"),
            tip = { title = T("Sm_drive"), body = T("Ver_smoothDriveNote"), yours = since },
            on = on, fn = CookieSlicerWindow.onSmoothDrive, arg = not on })
        self:rect(x, y, w, 1, C.track)
        local y3 = y
        local H3 = F.head or F.body
        local is3 = fh(H3) + 4
        self:icon("people", x + 6, y + 9, is3, C.mint)
        self:text(fit(T("Sm_3d"), H3, w - 24 - is3), x + 18 + is3, y + 11, C.bright, H3)
        local yy = self:para(T("Sm_3dD"), x + 18 + is3, y + 14 + fh(H3), w - 24 - is3, C.dim, F.small) + 8
        local now3d = smoothValue(pc, "zombies3d", 510)
        local bh = fh(F.body) + 10
        local bx = x + 18 + is3
        for _, n in ipairs(CookieSlicerWindow.ZOMBIES_3D) do
            local label = n == 510 and T("Ver_smooth3dGame", n) or tostring(n)
            local bw = math.max(tw(label, F.body) + 20, 56)
            self:button(bx, yy, bw, bh, label, F.body, CookieSlicerWindow.onZombies3d, n, n == now3d and "primary" or "normal")
            bx = bx + bw + 6
        end
        self:tipAt(x, y3, w, yy - y3, { title = T("Sm_3d"), body = T("Ver_smooth3dNote") })
        y = yy + bh + 11
        if pc.smooth_failed then
            y = self:para(T("Ver_smoothPart", tostring(pc.smooth_failed)), x + 4, y, w - 8, C.warn, F.small) + 4
        end
    end

    -- skip the logos at the game start (helper 1.7.0)
    if CS.helperHas(CS.GC_HELPER_MIN) and pc.logo_next ~= nil then
        local ls = tostring(pc.logo_skip or "")
        local nextOn2 = tostring(pc.logo_next) ~= "0"
        if CS.logoAsked ~= nil and CS.logoAskedT and getTimestampMs() - CS.logoAskedT < 6000 then nextOn2 = CS.logoAsked == 1 end
        local said
        if ls == "on" and pc.boot_ms then
            said = T("Hl_logo", string.format("%.1f", (tonumber(pc.boot_ms) or 0) / 1000))
        elseif ls ~= "" and ls ~= "on" and ls ~= "wait" then
            said = T("Hl_logoOff", ls)
        end
        y = self:optRow(x, y, w, { icon = "skip", title = T("Sm_logo"), desc = T("Sm_logoD"), when = T("W_restart"), whenWarn = true,
            tip = { title = T("Sm_logo"), body = T("Sm_logoNote"), yours = said },
            on = nextOn2, fn = CookieSlicerWindow.onLogo, arg = not nextOn2 })
    end
    return y
end

function CookieSlicerWindow:drawSmoothPage(x, y0, w, fill)
    local F, p, gap = self.F, self.pad, self.gap
    local pc = CS.pc
    local cx, cy, cw = self:cardOpen("smpre", x, y0, w)
    local y = self:presets(cx, cy, cw)
    if self.tuneMsg then y = self:para(self.tuneMsg, cx, y + 2, cw, C.mint, F.small) end
    y = self:cardClose("smpre", y0, y) + gap
    local half = math.floor((w - gap) / 2)
    local top = y

    local lx, ly, lw = self:cardOpen("smboost", x, top, half)
    local yl = self:label(T("Sm_boost"), lx, ly)
    if not CS.helperHas(CS.SPEED_HELPER_MIN) then
        local need = pc.fresh and pc.helper and T("Ver_speedOld", tostring(pc.helper), CS.SPEED_HELPER_MIN)
            or T(pc.present and "HelperStopped" or "Ver_speedNone", CS.SPEED_HELPER_MIN)
        yl = self:para(need, lx, yl, lw, C.warn, F.small) + 4
        yl = self:para(T("Sm_boostNeed"), lx, yl, lw, C.dim, F.small)
    else
        yl = self:boostRows(lx, yl, lw)
    end

    -- the game's own options: a little less to look at for a smoother game
    local rx, ry, rw = self:cardOpen("smtrade", x + half + gap, top, w - half - gap)
    local yr = self:label(T("Sm_trade"), rx, ry)
    for i, item in ipairs(CS.TUNE) do
        local good = CS.tuneIsGood(item)
        local o = { icon = TUNE_ICON[item.id], title = T("Tune_" .. item.id), first = i == 1 }
        if good == nil then
            o.na = T("NA")
        else
            o.desc = T("TuneD_" .. item.id)
            o.on, o.fn, o.arg = good, CookieSlicerWindow.onToggle, item.id
            o.when, o.whenWarn = T(item.restart and "W_restart" or "W_now"), item.restart == true
        end
        yr = self:optRow(rx, yr, rw, o)
    end
    local b = math.max(yl + p, yr + p, fill)
    self:cardClose("smboost", top, yl, b)
    return self:cardClose("smtrade", top, yr, b)
end

-- ---------------------------------------------------------------- page: RAM

function CookieSlicerWindow:drawRamPage(x, y0, w, fill)
    local F, p, gap = self.F, self.pad, self.gap
    local pc = CS.pc
    local cx, cy, cw = self:cardOpen("rampick", x, y0, w)
    local y = self:label(T("Ram_pick"), cx, cy)
    local max, nxt = tonumber(pc.heap_max_mb), tonumber(pc.heap_next_mb)
    if CS.helperHas(CS.RAM_HELPER_MIN) and max then
        y = self:drawHeapPick(cx, y + 4, cw, 0) - self.gap
    elseif pc.fresh and max then
        y = self:para(nxt and T("Ver_heapNow", gb(max), gb(nxt)) or T("Ver_heapNowSame", gb(max)), cx, y, cw, C.text, F.body)
    else
        y = self:para(T(pc.present and "HelperStopped" or "NoHelper"), cx, y, cw, C.dim, F.small)
    end
    y = self:cardClose("rampick", y0, y) + gap
    local half = math.floor((w - gap) / 2)
    local top = y
    local has = CS.helperHas(CS.JOIN_HELPER_MIN)

    -- left: the two switches
    local lx, ly, lw = self:cardOpen("ramopt", x, top, half)
    local yl = self:label(T("Ram_opts"), lx, ly)
    if not has then
        yl = self:para(T(pc.fresh and "Ver_ramsaveOld" or "Ver_ramsaveNone"), lx, yl, lw, C.dim, F.small)
    else
        -- savers: what this game runs with, and what the next start will use
        local now = tostring(pc.ramsave_now) == "1"
        local nextOn = tostring(pc.ramsave_next) ~= "0"
        if CS.ramsaveAsked ~= nil then nextOn = CS.ramsaveAsked == 1 end
        local when, warn
        if nextOn then
            when, warn = T(now and "W_running" or "W_restart"), not now
        elseif now then
            when, warn = T("W_restart"), true
        end
        -- held for the game's data (Windows counts this) and really in use after the last clean-up
        local held = tonumber(pc.heap_committed_mb)
        local live = tonumber(pc.heap_live_mb)
        if not live or live == 0 then live = tonumber(pc.heap_used_mb) end
        local soft = tonumber(pc.soft_max_mb)
        local ramWin = held and live and (soft and T("Ver_ramWinV2", gb(held), gb(live), gb(soft)) or T("Ver_ramWinV", gb(held), gb(live))) or nil
        yl = self:optRow(lx, yl, lw, { icon = "leaf", title = T("Ver_ramsave"), desc = T("Ram_saveD"), first = true, when = when, whenWarn = warn,
            tip = { title = T("Ver_ramsave"), body = T("Ver_ramsaveNote"), yours = ramWin },
            on = nextOn, fn = CookieSlicerWindow.onRamSave, arg = not nextOn })
        local h = self:health()
        if h.gc ~= nil then
            local nowG1 = tostring(pc.gc) == "G1"
            local gwhen, gwarn
            if h.gc ~= nowG1 then gwhen, gwarn = T("W_restart"), true elseif h.gc then gwhen = T("W_running") end
            yl = self:optRow(lx, yl, lw, { icon = "sweep", title = T("Ram_gc"), desc = T("Ram_gcD"), when = gwhen, whenWarn = gwarn,
                tip = { title = T("Ram_gc"), body = T("Hl_gcNote"),
                        yours = T("Hl_gc", nowG1 and "G1" or T("Hl_gcOwn", tostring(pc.gc or "?")), tostring(pc.gc_ms_per_min or 0)) },
                on = h.gc, fn = CookieSlicerWindow.onGc, arg = not h.gc })
            if tostring(pc.gc_start_note) == "failed" then
                yl = self:para(T("Hl_gcFailed"), lx + 4, yl, lw - 8, C.warn, F.small) + 4
            end
        end
        if ramWin then
            self:rect(lx, yl, lw, 1, C.track)
            yl = self:para(T("Ver_ramWin") .. ": " .. ramWin, lx + 4, yl + 8, lw - 8, C.dim, F.small)
        end
    end

    -- right: what uses the RAM (on request; the game stops for a moment)
    local rx, ry, rw = self:cardOpen("ramwhat", x + half + gap, top, w - half - gap)
    local yr = self:label(T("Ver_heapReport"), rx, ry)
    if not has then
        yr = self:para(T(pc.fresh and "Ver_ramsaveOld" or "Ver_ramsaveNone"), rx, yr, rw, C.dim, F.small)
    else
        yr = self:para(T("Ram_whatD"), rx, yr, rw, C.dim, F.small) + 6
        local st = tostring(pc.heap_report or "idle")
        local asked = CS.heapAskedT and (tonumber(pc.heap_report_t) or 0) < CS.heapAskedT and getTimestampMs() - CS.heapAskedT < 20000
        local running = st == "running" or asked
        local label = T(running and "Ver_heapRunning" or "Ver_heapBtn")
        local bh = fh(F.body) + 12
        self:button(rx, yr, math.min(rw, tw(label, F.body) + 36), bh, label, F.body,
            running and function() end or CookieSlicerWindow.onHeapReport, nil, running and "normal" or "primary")
        yr = yr + bh + 8
        local d = heapData(pc)
        if string.sub(st, 1, 6) == "failed" then
            yr = self:para(T("Ver_heapFailed", string.sub(st, 9)), rx, yr, rw, C.warn, F.small)
        elseif not d then
            yr = self:para(T("Ver_heapNone"), rx, yr, rw, C.dim, F.small)
        else
            local objects = round1((tonumber(d.total_objects) or 0) / 1000000)
            yr = self:para(T("Ver_heapTotal", gb(tonumber(d.total_mb) or 0), tostring(objects)), rx, yr, rw, C.soft, F.small) + 4
            -- the biggest groups, two columns
            local colW = math.floor((rw - gap) / 2)
            local n = math.min(8, tonumber(d.gn) or 0)
            local rows = math.ceil(n / 2)
            for i = 1, n do
                local bytes, name = string.match(tostring(d["g" .. i] or ""), "^(%d+)|(.+)$")
                if bytes then
                    local col, r = math.floor((i - 1) / rows), (i - 1) % rows
                    local gx, gy = rx + col * (colW + gap), yr + r * (fh(F.small) + 2)
                    local v = size(bytes)
                    self:text(fit(name, F.small, colW - tw(v, F.small) - 12), gx, gy, C.text, F.small)
                    self:textR(v, gx + colW, gy, C.mint, F.small)
                end
            end
            yr = yr + rows * (fh(F.small) + 2)
        end
    end
    local b = math.max(yl + p, yr + p, fill)
    self:cardClose("ramopt", top, yl, b)
    return self:cardClose("ramwhat", top, yr, b)
end

-- ---------------------------------------------------------------- page: check

function CookieSlicerWindow:drawCheckPage(x, y0, w, fill)
    local F, p, gap = self.F, self.pad, self.gap
    local pc = CS.pc
    local half = math.floor((w - gap) / 2)
    local h = self:health()

    -- left: what happened since the game started
    local lx, ly, lw = self:cardOpen("chk", x, y0, half)
    local yl = self:label(T("Chk_since"), lx, ly)
    if #h.items == 0 then yl = self:para(T("Chk_none"), lx, yl, lw, C.dim, F.small) end
    for i, it in ipairs(h.items) do
        yl = self:statRow(lx, yl, lw, it, i == 1)
        if it.id == "other" and h.keep ~= nil then
            yl = self:optRow(lx + 22, yl - 4, lw - 22, { title = T("Hl_keep"), first = true,
                tip = { title = T("Hl_keep"), body = T("Hl_keepNote") },
                on = h.keep, fn = CookieSlicerWindow.onKeepMine, arg = not h.keep })
        elseif it.copy then
            local bl = T(self.copied == it.copy and "Chk_copied" or "Chk_copy")
            local bh = fh(F.small) + 10
            self:button(lx + 22, yl - 2, tw(bl, F.small) + 28, bh, bl, F.small, CookieSlicerWindow.onCopy, it.copy, "normal")
            yl = yl + bh + 6
        end
    end

    -- right: things to send to the admins
    local rx, ry, rw = self:cardOpen("chksend", x + half + gap, y0, w - half - gap)
    local yr = self:label(T("Chk_send"), rx, ry)
    self:text(fit(T("Ver_rec"), F.body, rw - 8), rx + 4, yr + 2, C.text, F.body)
    yr = self:para(T("Ver_recNote"), rx + 4, yr + 4 + fh(F.body), rw - 8, C.dim, F.small) + 6
    if not CS.helperHas(CS.SPEED_HELPER_MIN) then
        yr = self:para(T("Chk_recNeed"), rx + 4, yr, rw - 8, C.warn, F.small)
    else
        local st = tostring(pc.rec or "idle")
        local starting = CS.recAskedT and st ~= "running" and getTimestampMs() - CS.recAskedT < 6000
            and (tonumber(pc.rec_t) or 0) < CS.recAskedT
        local running = st == "running" or starting
        local label
        if st == "running" then label = T("Ver_recRunning", mmss(pc.rec_left_s))
        elseif starting then label = T("Ver_recStarting")
        else label = T("Ver_recBtn") end
        local bh = fh(F.body) + 12
        self:button(rx + 4, yr, math.min(rw - 8, tw(label, F.body) + 36), bh, label, F.body,
            running and function() end or CookieSlicerWindow.onRecord, nil, running and "normal" or "primary")
        yr = yr + bh + 8
        if string.sub(st, 1, 6) == "failed" then
            yr = self:para(T("Ver_recFailed", string.sub(st, 9)), rx + 4, yr, rw - 8, C.warn, F.small)
        elseif st == "done" and pc.rec_file and not running then
            yr = self:para(T("Ver_recDone", tostring(pc.rec_file), tostring(pc.rec_mb or 1)), rx + 4, yr, rw - 8, C.mint, F.small)
        end
    end
    yr = yr + 6
    self:rect(rx, yr, rw, 1, C.track)
    yr = self:para(T("Chk_files"), rx + 4, yr + 8, rw - 8, C.soft, F.small) + 2
    for _, name in ipairs({ "console.txt", "Lua/CookieSlicer_errors.txt", "Lua/CookieSlicer_stalls.txt", "Lua/CookieSlicer_heap.txt" }) do
        self:text("Zomboid/" .. name, rx + 16, yr, C.dim, F.small)
        yr = yr + fh(F.small) + 2
    end

    local b = math.max(yl + p, yr + p, fill)
    self:cardClose("chk", y0, yl, b)
    return self:cardClose("chksend", y0, yr, b)
end

-- ---------------------------------------------------------------- page: admins

-- Cookie Pace and the Lua measurement: in game, admins only (players never see the tab)
function CookieSlicerWindow:drawAdminPage(x, y0, w)
    local cx, cy, cw = self:cardOpen("adm", x, y0, w)
    local y = self:label(T("Adm_only"), cx, cy)
    if isAdmin() then y = self:drawPace(cx, y, cw) end
    return self:cardClose("adm", y0, y)
end

function CookieSlicerWindow:drawPage(x, y, w, fill)
    local pg = self.page
    if pg == "smooth" then return self:drawSmoothPage(x, y, w, fill) end
    if pg == "ram" then return self:drawRamPage(x, y, w, fill) end
    if pg == "check" then return self:drawCheckPage(x, y, w, fill) end
    if pg == "about" then return self:drawAbout(x, y, w) end
    if pg == "admin" then return self:drawAdminPage(x, y, w) end
    if pg == "shader" then
        local b = math.max(self:drawShader(x, y, w), fill)
        self.lastH.shreq, self.lastH.shlooks, self.lastH.shbasic = b - y, b - y, b - y
        return b
    end
    return self:drawOverview(x, y, w, fill)
end

-- ---------------------------------------------------------------- explanations

local function levelWord(level)
    return T(level == "good" and "Good" or (level == "ok" and "Ok" or "Heavy"))
end

local function yoursText(self, id)
    local pc, f = CS.pc, CS.fps
    local playing = getPlayer() ~= nil and f.n > 0
    if id == "fps" then
        if not playing then return T("Y_fps_menu") end
        local q = f.avg >= 45 and T("Q_good") or (f.avg >= 25 and T("Q_ok") or T("Q_heavy"))
        local s = T("Y_fps", tostring(round(f.avg)), q)
        if f.min < f.avg * 0.65 then s = s .. T("Y_fps_spiky", tostring(round(f.min))) end
        return s
    elseif id == "state" then
        local key = "Y_state_" .. (self.tip or "fine")
        local s = T(key)
        if s == "UI_CookieSlicer_" .. key then s = T("Y_state_other") end
        return s
    end
    if not pc.fresh then return T("Y_noHelper") end
    if id == "ram" then
        local used = tonumber(pc.heap_live_mb)
        if not used or used == 0 then used = tonumber(pc.heap_used_mb) end
        local max = tonumber(pc.heap_max_mb)
        if not used or not max or max <= 0 then return "--" end
        local pct = round(used * 100 / max)
        return T("Y_ram", tostring(pct), T(pct < 70 and "Y_q_enough" or (pct <= 85 and "Y_q_tight" or "Y_q_full")))
    elseif id == "pcram" then
        local free = tonumber(pc.ram_free_mb)
        if not free then return "--" end
        return T(free >= 1500 and "Y_pcram_ok" or "Y_pcram_low", gb(free))
    elseif id == "cpu" then
        local cpu = tonumber(pc.cpu_total)
        if not cpu then return "--" end
        return T(cpu <= 90 and "Y_cpu_ok" or "Y_cpu_full", tostring(cpu))
    elseif id == "main" then
        local main = tonumber(pc.main_thread)
        if not main then return "--" end
        return T(main < 70 and "Y_main_ok" or (main < 90 and "Y_main_busy" or "Y_main_full"), tostring(main))
    end
    return ""
end

function CookieSlicerWindow:drawTip(t)
    local F = self.F
    self.glass = false -- explanations stay solid (easy to read)
    local title, lines, yl, yours
    if type(t.id) == "table" then -- a row's own explanation (optRow): the long text, wrapped
        title, lines = tostring(t.id.title or ""), {}
        local maxW = math.min(self.width - 80, math.max(420, fh(F.small) * 34))
        for part in string.gmatch(tostring(t.id.body or "") .. "\n", "(.-)\n") do
            for _, l in ipairs(wrap(part, F.small, maxW)) do lines[#lines + 1] = l end
        end
        yl, yours = "", t.id.yours
        if yours then yours = fit(yours, F.small, maxW) end
    else
        title = T("TipT_" .. t.id, levelWord((CS.verdict())))
        lines = {}
        for line in string.gmatch(T("TipB_" .. t.id) .. "\n", "(.-)\n") do lines[#lines + 1] = line end
        yl = T("Yours") .. " "
        yours = yoursText(self, t.id)
    end
    local w = tw(title, F.body)
    for _, l in ipairs(lines) do w = math.max(w, tw(l, F.small)) end
    if yours then w = math.max(w, tw(yl, F.small) + tw(yours, F.small)) end
    w = math.min(w + 32, self.width - 16)
    local lh = fh(F.small) + 2
    local h = 12 + fh(F.body) + 6 + #lines * lh + 12
    if yours then h = h + 8 + 1 + 8 + fh(F.small) end
    local x = t.x
    if x + w > self.width - 8 then x = self.width - 8 - w end
    if x < 8 then x = 8 end
    local y = t.y + t.h + 8
    if y + h > self.height - 8 then y = t.y - h - 8 end
    if y < 4 then y = 4 end
    self:rect(x, y, w, h, C.nav)
    self:frame(x, y, w, h, C.mint, 1)
    local yy = y + 12
    self:text(title, x + 16, yy, C.mint, F.body)
    yy = yy + fh(F.body) + 6
    for _, l in ipairs(lines) do
        self:text(l, x + 16, yy, C.soft, F.small)
        yy = yy + lh
    end
    if not yours then return end
    yy = yy + 8
    self:rect(x + 16, yy, w - 32, 1, C.line)
    yy = yy + 8
    self:text(yl, x + 16, yy, C.mint, F.small)
    self:text(fit(yours, F.small, w - 32 - tw(yl, F.small)), x + 16 + tw(yl, F.small), yy, C.text, F.small)
end

-- ---------------------------------------------------------------- frame

function CookieSlicerWindow:render()
    self.glass = not self.dry and getPlayer() ~= nil and tonumber(CS.settings.glass) == 1 and not self.compare
    self.backgroundColor.a = self.glass and GLASS_BG or 0.97
    ISPanel.render(self)
    self.hits, self.tips = {}, {}
    if self.compare then
        self:drawCompare()
        return
    end
    local F, pad, W, H = self.F, self.pad, self.width, self.height
    local inGame = getPlayer() ~= nil
    -- header: name, then from the right: close, see-through, mini bar (the last two in game only)
    local hh = self.headH
    self:rect(0, 0, W, hh, C.head)
    self:rect(0, hh, W, 2, C.mint)
    local ty = math.floor((hh - fh(F.title)) / 2)
    local mark = fh(F.title) + 4
    self:icon("slice", pad, math.floor((hh - mark) / 2), mark, C.mint)
    local nameX = pad + mark + 10
    self:text("COOKIE SLICER", nameX, ty, C.mint, F.title)
    local sy = ty + fh(F.title) - fh(F.small) - 2
    local subX = nameX + tw("COOKIE SLICER", F.title) + 16
    local bh = fh(F.small) + 10
    local by = math.floor((hh - bh) / 2)
    local vx = W - pad
    local function headButton(label, fn)
        local bw = tw(label, F.small) + 24
        self:button(vx - bw, by, bw, bh, label, F.small, fn, nil, "ghost")
        vx = vx - bw - 8
    end
    headButton(T("Close", keyName()), CookieSlicerWindow.onCloseAll)
    if inGame then
        headButton(T("Glass", T(tonumber(CS.settings.glass) == 1 and "Glass_on" or "Glass_off")), CookieSlicerWindow.onGlass)
        headButton(T("Mini"), CookieSlicerWindow.onMini)
    end
    -- TH | EN: the window's own language (English works in a Thai game; Thai needs a Thai game)
    do
        local shown, thai = CS.langShown(), CS.gameIsThai()
        local sw = math.max(tw("TH", F.small), tw("EN", F.small)) + 16
        local lx = vx - 2 * sw
        self:frame(lx, by, 2 * sw, bh, C.line2, 1)
        for i, id in ipairs({ "TH", "EN" }) do
            local x = lx + (i - 1) * sw
            local sel = shown == id
            local can = id == "EN" or thai
            if sel then self:rect(x + 1, by + 1, sw - 2, bh - 2, C.mint) end
            if can and not sel and self:mouseIn(x, by, sw, bh) then self:rect(x + 1, by + 1, sw - 2, bh - 2, C.btnHover) end
            self:textC(id, x + sw / 2, by + math.floor((bh - fh(F.small)) / 2), sel and C.onText or (can and C.text or C.faint), F.small)
            if can and not sel then self:hit(x, by, sw, bh, CookieSlicerWindow.onLang, id) end
            if not can then self:tipAt(x, by, sw, bh, { T("Lang_thTitle"), T("Lang_thBody") }) end
        end
        vx = lx - 8
    end
    local ver = "v" .. CS.VERSION
    if subX + tw(T("Sub"), F.small) + 16 + tw(ver, F.small) < vx then
        self:text(T("Sub"), subX, sy, C.dim, F.small)
        self:textR(ver, vx - 4, sy, C.faint, F.small)
    end

    -- tabs
    local tabY = hh + 2
    self:drawTabs(tabY, self.tabH)

    -- the tab's content: it scrolls inside this part
    local bodyY = tabY + self.tabH + 1
    local bodyH = H - bodyY - 1
    local sc = self.scroll[self.page] or 0
    local y0 = bodyY + pad - sc
    self.clip = { bodyY, bodyY + bodyH }
    if not self.dry then self:setStencilRect(0, bodyY, W, bodyH) end
    local bottom = self:drawPage(pad, y0, W - 2 * pad, y0 + bodyH - 2 * pad)
    if not self.dry then self:clearStencilRect() end
    self.clip = nil
    local contentH = bottom - y0 + 2 * pad
    self.maxScroll = math.max(0, contentH - bodyH)
    if sc > self.maxScroll then self.scroll[self.page] = self.maxScroll end
    if self.maxScroll > 0 then -- there is more below: a thin bar on the right edge
        local th = math.max(24, math.floor(bodyH * bodyH / contentH))
        local tyy = bodyY + math.floor((bodyH - th) * math.min(sc, self.maxScroll) / self.maxScroll)
        self:rect(W - 5, bodyY, 4, bodyH, C.track)
        self:rect(W - 5, tyy, 4, th, C.mint, 0.8)
    end

    -- the explanation under the mouse
    if not self.dry then
        local mx, my = self:getMouseX(), self:getMouseY()
        for _, t in ipairs(self.tips) do
            if mx >= t.x and mx < t.x + t.w and my >= t.y and my < t.y + t.h then
                self:drawTip(t)
                break
            end
        end
    end
end

function CookieSlicerWindow:onLang(id)
    CS.setLang(id)
    self.hcache = nil -- the check list keeps finished texts for a second
end

function CookieSlicerWindow:onMouseWheel(del)
    if self.compare then return true end
    local sc = (self.scroll[self.page] or 0) + del * math.max(40, fh(self.F.body) * 3)
    self.scroll[self.page] = clamp(sc, 0, self.maxScroll or 0)
    return true
end

-- ---------------------------------------------------------------- clicks

function CookieSlicerWindow:onClose()
    if self.compare then CS.shaderSetSplit(-1) end
    self:setVisible(false)
    self:removeFromUIManager()
    CookieSlicerWindow.instance = nil
    -- in game with the mini bar chosen: it comes back when the window closes
    if CookieSlicerMini and getPlayer() ~= nil and tonumber(CS.settings.mini) == 1 then CookieSlicerMini.show() end
end

-- the Close button: the window and the mini bar both go
function CookieSlicerWindow:onCloseAll()
    CS.settings.mini = 0
    CS.saveSettings()
    self:onClose()
end

-- "Mini bar": the window shrinks to a small strip (FPS, the level, game RAM)
function CookieSlicerWindow:onMini()
    CS.settings.mini = 1
    CS.saveSettings()
    self:onClose()
end

function CookieSlicerWindow:onGlass()
    CS.settings.glass = tonumber(CS.settings.glass) == 1 and 0 or 1
    CS.saveSettings()
end

function CookieSlicerWindow:onRamSave(on)
    CS.requestRamSave(on)
end

function CookieSlicerWindow:onHeapReport()
    CS.requestHeapReport()
end

function CookieSlicerWindow:onSpeed(on)
    CS.requestSpeed(on)
end

function CookieSlicerWindow:onPace(on)
    if CookiePace then CookiePace.setAdminOff(not on) end
end

function CookieSlicerWindow:onSmoothDrive(on)
    CS.requestSmooth({ chunk_ms = on and 4 or 0 })
end

function CookieSlicerWindow:onZombies3d(n)
    CS.requestSmooth({ zombies3d = n })
end

function CookieSlicerWindow:onRecord()
    CS.requestRecord(180)
end

function CookieSlicerWindow:onPage(id)
    self.page = id
    if id == "admin" then return end -- not remembered: players never see it
    CS.settings.page = id
    CS.saveSettings()
end

function CookieSlicerWindow:onPreset(id)
    local n, restart = CS.tunePreset(id)
    self.tuneMsg = restart and T("TuneRestart") or nil
end

function CookieSlicerWindow:onToggle(id)
    local changed, restart = CS.tuneToggle(id)
    if restart then self.tuneMsg = T("TuneRestart") end
end

function CookieSlicerWindow:onLook(id)
    CS.settings.look = id
    CS.saveSettings()
end

function CookieSlicerWindow:onBright(d)
    local b = (tonumber(CS.settings.bright) or 0) + d
    CS.settings.bright = clamp(b, CS.BRIGHT_MIN, CS.BRIGHT_MAX)
    CS.saveSettings()
end

function CookieSlicerWindow:onReset()
    CS.settings.look = "natural"
    CS.settings.bright = 0
    CS.saveSettings()
end

function CookieSlicerWindow:onShaderLook(id)
    CS.shaderSet("look", id)
end

function CookieSlicerWindow:onShaderOn()
    CS.shaderSet("on", CS.shaderOn() and "0" or "1")
end

function CookieSlicerWindow:onShaderQ(q)
    CS.shaderSet("q", q)
    self.recMsg = nil
end

function CookieSlicerWindow:onRecommend()
    local q, why = CS.shaderRecommend()
    self.recMsg = T("SRecDone", T("SQ_" .. tostring(q)), T(why))
end

function CookieSlicerWindow:onParam(a)
    local id = CS.shaderLookId()
    CS.shaderSetParam(id, a.id, CS.shaderParam(id, a.id) + a.d)
end

function CookieSlicerWindow:onParamBar(a, mx)
    local prm = paramById(a.id)
    if not prm then return end
    local t = clamp(((mx or a.x) - a.x) / math.max(1, a.w), 0, 1)
    CS.shaderSetParam(CS.shaderLookId(), a.id, prm.min + t * (prm.max - prm.min))
    self.dragBar = a
    self:setCapture(true)
end

function CookieSlicerWindow:onResetLook()
    CS.shaderResetLook(CS.shaderLookId())
end

function CookieSlicerWindow:onCompare()
    self:setCompare(not self.compare)
end

-- compare: the window moves to the left edge (full height), the game on the right shows
-- the line: left of it as the game draws it, right of it with the look
function CookieSlicerWindow:setCompare(on)
    local core = getCore()
    local sw, sh = core:getScreenWidth(), core:getScreenHeight()
    if on then
        if not getPlayer() or self.compare then return end
        self.normalGeom = { x = self.x, y = self.y, w = self.width, h = self.height }
        self.compare = true
        local w = math.max(480, math.min(math.floor(sw * 0.34), 720))
        self:setX(0)
        self:setY(0)
        self:setWidth(w)
        self:setHeight(sh)
        CS.shaderSetSplit((w + (sw - w) / 2) / sw)
    else
        if not self.compare then return end
        self.compare = false
        local g = self.normalGeom
        if g then
            self:setX(g.x)
            self:setY(g.y)
            self:setWidth(g.w)
            self:setHeight(g.h)
        end
        CS.shaderSetSplit(-1)
    end
end

function CookieSlicerWindow:onFix(mb)
    if mb and mb > 0 then
        CS.requestHeap(mb)
        self.fixDone = T("RamQueued", gb(mb))
    end
end

function CookieSlicerWindow:onMouseDown(x, y)
    self:bringToTop()
    for i = #self.hits, 1, -1 do
        local h = self.hits[i]
        if x >= h.x and x < h.x + h.w and y >= h.y and y < h.y + h.h then
            h.fn(self, h.arg, x, y)
            return true
        end
    end
    if y < self.headH and not self.compare then
        self.dragHead = true
        self:setCapture(true)
    end
    return true
end

function CookieSlicerWindow:onMouseMove(dx, dy)
    if self.dragBar then
        self:onParamBar(self.dragBar, self:getMouseX())
    elseif self.dragHead and not self.compare then
        self:setX(self.x + dx)
        self:setY(self.y + dy)
    end
end

function CookieSlicerWindow:onMouseMoveOutside(dx, dy) self:onMouseMove(dx, dy) end

function CookieSlicerWindow:onMouseUp(x, y)
    self.dragHead = false
    self.dragBar = nil
    self:setCapture(false)
    return true
end

function CookieSlicerWindow:onMouseUpOutside(x, y)
    self.dragHead = false
    self.dragBar = nil
    self:setCapture(false)
end

-- small text; the bigger set on tall screens (1440p and up)
function CookieSlicerWindow.toggle()
    local w = CookieSlicerWindow.instance
    if w then
        w:onClose()
        return
    end
    if CookieSlicerMini then CookieSlicerMini.hide() end
    local core = getCore()
    local sw, sh = core:getScreenWidth(), core:getScreenHeight()
    w = CookieSlicerWindow:new(0, 0, sh >= 1300 and FONTS_WIN_BIG or FONTS_WIN, sw, sh)
    w:initialise()
    w:setX(math.floor((sw - w.width) / 2))
    w:setY(math.max(0, math.floor((sh - w.height) / 2)))
    w:addToUIManager()
    w:bringToTop()
    CookieSlicerWindow.instance = w
end

-- ================================================================ mini bar (in game, 1.8.0)

-- FPS, the level and the game's RAM in one small strip. Drag it anywhere; a click opens
-- the window again.
CookieSlicerMini = ISPanel:derive("CookieSlicerMini")

local MINI_NUM, MINI_FONT = UIFont.Medium, UIFont.Small

-- what the strip says: { fps, word, level, ram } (ram nil without the helper)
function CookieSlicerMini.parts()
    local level = CS.verdict()
    local f, pc = CS.fps, CS.pc
    local out = { fps = (f and f.n and f.n > 0) and tostring(round(f.avg)) or "--", level = level,
                  word = T(level == "good" and "Good" or (level == "ok" and "Ok" or "Heavy")) }
    if pc and pc.fresh then
        local used = tonumber(pc.heap_live_mb)
        if not used or used == 0 then used = tonumber(pc.heap_used_mb) end
        local max = tonumber(pc.heap_max_mb)
        if used and max and max > 0 then out.ram = T("Mini_ram", tostring(round(used * 100 / max))) end
    end
    return out
end

function CookieSlicerMini:new(x, y)
    local o = ISPanel:new(x, y, 200, fh(MINI_NUM) + 10)
    setmetatable(o, self)
    self.__index = self
    o.backgroundColor = { r = C.bg[1], g = C.bg[2], b = C.bg[3], a = 0.88 }
    o.borderColor = { r = C.mint[1], g = C.mint[2], b = C.mint[3], a = 0.9 }
    o.down, o.moved = false, 0
    return o
end

function CookieSlicerMini:render()
    ISPanel.render(self)
    local p = CookieSlicerMini.parts()
    local c = levelColor(p.level)
    local h = self.height
    local sy = math.floor((h - fh(MINI_FONT)) / 2)
    local x = 10
    self:drawText(p.fps, x, math.floor((h - fh(MINI_NUM)) / 2), C.bright[1], C.bright[2], C.bright[3], 1, MINI_NUM)
    x = x + tw(p.fps, MINI_NUM) + 6
    self:drawText("FPS", x, sy, C.dim[1], C.dim[2], C.dim[3], 1, MINI_FONT)
    x = x + tw("FPS", MINI_FONT) + 10
    local pw = tw(p.word, MINI_FONT) + 16
    self:drawRect(x, 4, pw, h - 8, 0.14, c[1], c[2], c[3])
    self:drawRectBorder(x, 4, pw, h - 8, 1, c[1], c[2], c[3])
    self:drawText(p.word, x + 8, sy, c[1], c[2], c[3], 1, MINI_FONT)
    x = x + pw + 10
    if p.ram then
        self:drawText(p.ram, x, sy, C.dim[1], C.dim[2], C.dim[3], 1, MINI_FONT)
        x = x + tw(p.ram, MINI_FONT) + 10
    end
    if math.abs(x - self.width) > 1 then self:setWidth(x) end
end

function CookieSlicerMini:onMouseDown(x, y)
    self.down, self.moved = true, 0
    self:setCapture(true)
    return true
end

function CookieSlicerMini:onMouseMove(dx, dy)
    if not self.down then return end
    self.moved = self.moved + math.abs(dx) + math.abs(dy)
    if self.moved > 4 then
        local core = getCore()
        self:setX(math.max(0, math.min(core:getScreenWidth() - self.width, self.x + dx)))
        self:setY(math.max(0, math.min(core:getScreenHeight() - self.height, self.y + dy)))
    end
end

function CookieSlicerMini:onMouseMoveOutside(dx, dy) self:onMouseMove(dx, dy) end

function CookieSlicerMini:finish()
    if not self.down then return end
    self.down = false
    self:setCapture(false)
    if self.moved > 4 then
        CS.settings.mx, CS.settings.my = math.floor(self.x), math.floor(self.y)
        CS.saveSettings()
    else
        CookieSlicerWindow.toggle()
    end
end

function CookieSlicerMini:onMouseUp(x, y) self:finish(); return true end
function CookieSlicerMini:onMouseUpOutside(x, y) self:finish() end

function CookieSlicerMini.show()
    if CookieSlicerMini.instance or not getPlayer() then return end
    local core = getCore()
    local m = CookieSlicerMini:new(0, 0)
    local mx, my = tonumber(CS.settings.mx) or -1, tonumber(CS.settings.my) or -1
    if mx < 0 or my < 0 or mx > core:getScreenWidth() - 60 or my > core:getScreenHeight() - m.height then
        mx, my = math.floor(core:getScreenWidth() / 2) - 100, 8 -- top middle; drag it anywhere
    end
    m:setX(mx)
    m:setY(my)
    m:initialise()
    m:addToUIManager()
    CookieSlicerMini.instance = m
end

function CookieSlicerMini.hide()
    local m = CookieSlicerMini.instance
    if not m then return end
    m:setVisible(false)
    m:removeFromUIManager()
    CookieSlicerMini.instance = nil
end

-- ================================================================ button

CookieSlicerButton = ISPanel:derive("CookieSlicerButton")

local BUTTON_FONT = UIFont.Medium

function CookieSlicerButton:new(x, y)
    local label = T("Button")
    local o = ISPanel:new(x, y, tw(label, BUTTON_FONT) + 34, fh(BUTTON_FONT) + 14)
    setmetatable(o, self)
    self.__index = self
    o.label = label
    o.backgroundColor = { r = C.head[1], g = C.head[2], b = C.head[3], a = 0.92 }
    o.borderColor = { r = C.mint[1], g = C.mint[2], b = C.mint[3], a = 0.9 }
    o.down, o.moved = false, 0
    return o
end

function CookieSlicerButton:render()
    ISPanel.render(self)
    local level = CS.verdict()
    local c = levelColor(level)
    self:drawRect(10, math.floor(self.height / 2) - 4, 8, 8, 1, c[1], c[2], c[3])
    self:drawText(self.label, 24, 7, C.text[1], C.text[2], C.text[3], 1, BUTTON_FONT)
end

function CookieSlicerButton:onMouseDown(x, y)
    self.down, self.moved = true, 0
    self:setCapture(true)
    return true
end

function CookieSlicerButton:onMouseMove(dx, dy)
    if not self.down then return end
    self.moved = self.moved + math.abs(dx) + math.abs(dy)
    if self.moved > 4 then
        local core = getCore()
        local nx = math.max(0, math.min(core:getScreenWidth() - self.width, self.x + dx))
        local ny = math.max(0, math.min(core:getScreenHeight() - self.height, self.y + dy))
        self:setX(nx)
        self:setY(ny)
    end
end

function CookieSlicerButton:onMouseMoveOutside(dx, dy) self:onMouseMove(dx, dy) end

function CookieSlicerButton:finish()
    if not self.down then return end
    self.down = false
    self:setCapture(false)
    if self.moved > 4 then
        CS.settings.bx, CS.settings.by = math.floor(self.x), math.floor(self.y)
        CS.saveSettings()
    else
        CookieSlicerWindow.toggle()
    end
end

function CookieSlicerButton:onMouseUp(x, y) self:finish(); return true end
function CookieSlicerButton:onMouseUpOutside(x, y) self:finish() end

-- ================================================================ main menu button

-- shown only on the main menu itself (not in its sub-screens, not in game)
local function onMainMenu()
    local core = getCore()
    pcall(CS.moveOldKey)
    CookieSlicerMini.hide()
    if CookieSlicerButton.instance then
        CookieSlicerButton.instance:removeFromUIManager()
        CookieSlicerButton.instance = nil
    end
    local btn = CookieSlicerButton:new(0, 0)
    local bx, by = tonumber(CS.settings.bx) or -1, tonumber(CS.settings.by) or -1
    if bx < 0 or by < 0 or bx > core:getScreenWidth() - btn.width or by > core:getScreenHeight() - btn.height then
        bx, by = core:getScreenWidth() - btn.width - 24, 24 -- top right; drag it anywhere
    end
    btn:setX(bx)
    btn:setY(by)
    btn:initialise()
    btn:addToUIManager()
    CookieSlicerButton.instance = btn
    if (tonumber(CS.settings.seen) or 0) < 1 then
        CS.settings.seen = 1
        CS.saveSettings()
        CookieSlicerWindow.toggle()
    end
end

local function mainMenuShowing()
    local ms = MainScreen and MainScreen.instance
    if not ms or ms.inGame or getPlayer() then return false end
    if not ms:isVisible() then return false end
    return ms.bottomPanel == nil or ms.bottomPanel:isVisible()
end

-- the window and the button stay on the main menu itself: while the server list (or any
-- other menu screen) is open they hide, and come back with the main menu
local function onFETick()
    local menu = mainMenuShowing()
    local w = CookieSlicerWindow.instance
    if w and not getPlayer() then
        if not menu and not w.subHidden then
            w.subHidden = true
            w:setVisible(false)
        elseif menu and w.subHidden then
            w.subHidden = false
            w:setVisible(true)
            w:bringToTop()
        end
    end
    local btn = CookieSlicerButton.instance
    if btn and btn:isVisible() ~= menu then btn:setVisible(menu) end
end

-- ================================================================ in game: key

-- the key itself: CookieSlicer_Key.lua (CS.openKey, CS.moveOldKey)

local function onKeyPressed(key)
    if not getPlayer() or key ~= CS.openKey() or key == 0 then return end
    CookieSlicerWindow.toggle()
end

local function onGameStart()
    pcall(CS.moveOldKey)
    if CookieSlicerWindow.instance then CookieSlicerWindow.instance:onClose() end
    if CookieSlicerButton.instance then
        CookieSlicerButton.instance:removeFromUIManager()
        CookieSlicerButton.instance = nil
    end
    CookieSlicerMini.hide()
    if tonumber(CS.settings.mini) == 1 then CookieSlicerMini.show() end
    -- once: tell the player which key opens it
    if (tonumber(CS.settings.keyhint) or 0) < 1 then
        CS.settings.keyhint = 1
        CS.saveSettings()
        pcall(function() getPlayer():setHaloNote(T("KeyHint", keyName()), 79, 245, 200, 900) end)
    end
end

Events.OnMainMenuEnter.Add(onMainMenu)
Events.OnFETick.Add(onFETick)
Events.OnKeyPressed.Add(onKeyPressed)
Events.OnGameStart.Add(onGameStart)
