-- Cookie Slicer (client): the "Heavy mods" tab (mod 1.9.0): which mods take the game's time.
--   My PC          mods ranked by share of the game's time, and the moments the picture stuck
--   Server         the same for the server, and commands by player (admins, multiplayer)
--   Before / after the numbers kept earlier next to the numbers now
-- The measuring is shared/00_CookieProfiler.lua; it is off until the player asks for it, and
-- then runs for one game only. This file only shows what was measured: when a mod runs, its
-- share, its longest call. The server's side is server/CookieSlicer_HeavyServer.lua.
-- Copyright (c) AKA / Cookie Cheetah. See workshop.txt for the license.
if isServer() then return end
require "CookieSlicer_UI"

local CS = CookieSlicer
if not CS or not CS.ui or not CookieSlicerWindow then return end

local UI = CS.ui
local C, T, fh, tw, fit, round, clamp = UI.C, UI.T, UI.fh, UI.tw, UI.fit, UI.round, UI.clamp
local W = CookieSlicerWindow

local MODULE = "CookieSlicerHeavy"
local MEASURE_FILE = "CookieSlicer_measure_client.txt"
local BASE_FILE = "CookieSlicer_heavy_base.txt"
local MIN_SEC = 60            -- shares before this jump around too much to judge
local ROWS = 6                -- mods listed, the rest is one line
local ASK_MS, WAIT_MS = 3000, 8000
local FPS_SAME, SHARE_SAME = 2, 1

local H = { seg = "me" }      -- seg: "me" | "server" | "cmp"; sel: the mod clicked
CS.heavy = H

-- ---------------------------------------------------------------- small helpers

local function firstLine(name)
    local ok, l = pcall(function()
        local r = getFileReader(name, false)
        if not r then return "" end
        local s = r:readLine()
        r:close()
        return s
    end)
    return ok and l and string.lower(string.gsub(tostring(l), "%s", "")) or ""
end

-- is the next game going to be measured? (the file is read again once a second)
local function armed()
    local now = getTimestampMs()
    if not H.armAt or now - H.armAt > 1000 or now < H.armAt then
        local l = firstLine(MEASURE_FILE)
        H.armAt, H.armOn = now, l == "once" or l == "on"
    end
    return H.armOn
end

local function sec1(ms) return string.format("%.2f", (tonumber(ms) or 0) / 1000) end

local function pctText(p)
    if p > 0 and p < 1 then return "<1%" end
    return tostring(round(p)) .. "%"
end

local function msText(ms)
    if ms >= 10 then return tostring(round(ms)) end
    return string.format("%.1f", ms)
end

local function ago(sec)
    sec = math.max(0, tonumber(sec) or 0)
    if sec < 60 then return T("Hv_agoS", tostring(round(sec))) end
    if sec < 3600 then return T("Hv_agoM", tostring(math.floor(sec / 60))) end
    if sec < 86400 then return T("Hv_agoH", tostring(math.floor(sec / 3600))) end
    return T("Hv_agoD", tostring(math.floor(sec / 86400)))
end

-- a mod's folder -> the name players know
local names = {}
local function nameOf(folder)
    if folder == "vanilla" then return T("Hv_game") end
    if folder == "?" then return T("Hv_unknown") end
    if names[folder] == nil then
        local ok, n = pcall(function() return getModInfoByID(folder):getName() end)
        names[folder] = ok and n and n ~= "" and tostring(n) or folder
    end
    return names[folder]
end

local function isMod(folder) return folder ~= "vanilla" and folder ~= "?" end

local KIND = { OnTick = "frame", OnTickEvenPaused = "frame", OnPlayerUpdate = "frame", OnRenderTick = "frame", OnZombieUpdate = "frame",
    OnPreUIDraw = "draw", OnPostUIDraw = "draw", OnPostRender = "draw",
    EveryOneMinute = "time", EveryTenMinutes = "time", EveryHours = "time", EveryDays = "time",
    LoadGridsquare = "map", LoadChunk = "map", ReuseGridsquare = "map",
    OnClientCommand = "cmd", OnServerCommand = "cmd" }
local function whenText(ev, server)
    ev = tostring(ev)
    local k = KIND[ev] or (string.sub(ev, 1, 6) == "class " and "draw") or "event"
    if k == "frame" and server then k = "round" end
    return T("Hv_when_" .. k)
end

-- mods that load before Cookie Slicer: what they add is not seen by the measuring
local function before()
    if H.before then return H.before end
    local out = {}
    pcall(function()
        local l = getActivatedMods()
        for i = 0, l:size() - 1 do
            local id = string.gsub(tostring(l:get(i)), "\\", "")
            if id == "CookieSlicer" then
                H.before = out
                return
            end
            out[#out + 1] = id
        end
    end)
    H.before = H.before or {}
    return H.before
end

-- the live numbers of this PC (made again once a second at most); nil: not measuring
local function mine()
    local CP = CookieProfiler
    if not (CP and CP.view and CP.side == "client") or getPlayer() == nil then return nil end
    local now = getTimestampMs()
    if not H.mine or now - H.mineAt > 1000 or now < H.mineAt then
        local ok, v = pcall(CP.view, 60)
        H.mineAt = now
        H.mine = ok and v or nil
        if H.mine then
            for _, m in ipairs(H.mine.mods) do m.v = m.ms * 100 / math.max(1, H.mine.sec * 1000) end
        end
    end
    return H.mine
end

local function fpsOf(v) return v.frames / math.max(1, v.sec) end

-- the server's side: admins in a multiplayer game
local function serverAdmin()
    if not isClient() or getPlayer() == nil then return false end
    local ok, yes = pcall(function() return CookiePace ~= nil and CookiePace.isAdmin() end)
    return ok and yes == true
end

local function ask(command)
    local now = getTimestampMs()
    H.askAt = now
    H.waitFrom = H.waitFrom or now
    sendClientCommand(getPlayer(), MODULE, command, {})
end

Events.OnServerCommand.Add(function(module, command, args)
    if module ~= MODULE or command ~= "status" or type(args) ~= "table" then return end
    H.srv, H.srvAt, H.waitFrom = args, getTimestampMs(), nil
    local v = args.view
    if v then
        for _, m in ipairs(v.mods or {}) do m.v = m.ms / math.max(1, v.frames) end
    end
end)

-- another server, another answer
Events.OnGameStart.Add(function()
    H.srv, H.srvAt, H.waitFrom, H.askAt, H.mine, H.armAt, H.before, H.sel = nil, nil, nil, nil, nil, nil, nil, nil
end)

-- ---------------------------------------------------------------- before / after

local function loadBase()
    if H.baseRead then return H.base end
    H.baseRead = true
    pcall(function()
        local r = getFileReader(BASE_FILE, false)
        if not r then return end
        local b = { mods = {} }
        local line = r:readLine()
        while line do
            local k, v = string.match(tostring(line), "^(%w+)=([%d%.]+)")
            if k == "mod" then
                b.mods[string.match(line, "^mod=[%d%.]+ (.+)$") or "?"] = tonumber(v)
            elseif k then
                b[k] = tonumber(v)
            end
            line = r:readLine()
        end
        r:close()
        if b.fps and b.at then H.base = b end
    end)
    return H.base
end

local function saveBase(v)
    local b = { at = getTimestampMs(), fps = fpsOf(v), mods = {} }
    local ok = pcall(function()
        local w = getFileWriter(BASE_FILE, true, false)
        w:writeln("at=" .. string.format("%.0f", b.at))
        w:writeln("fps=" .. string.format("%.1f", b.fps))
        for _, m in ipairs(v.mods) do
            if isMod(m.n) then
                w:writeln("mod=" .. string.format("%.2f", m.v) .. " " .. m.n)
                b.mods[m.n] = m.v
            end
        end
        w:close()
    end)
    if ok then H.base, H.baseRead = b, true end
end

-- the mods whose share changed most: { { n, a = before or nil, b = now or nil, d } ... }
local function changes(base, v, max)
    local seen, left, out = {}, {}, {}
    local function add(n, a, b)
        local d = (b or 0) - (a or 0)
        left[#left + 1] = { n = n, a = a, b = b, d = d, k = math.abs(d) }
    end
    for _, m in ipairs(v.mods) do
        if isMod(m.n) then
            seen[m.n] = true
            add(m.n, base.mods[m.n], m.v)
        end
    end
    for n, a in pairs(base.mods) do
        if not seen[n] then add(n, a, nil) end
    end
    while #out < max and #left > 0 do
        local best = 1
        for i = 2, #left do
            if left[i].k > left[best].k then best = i end
        end
        out[#out + 1] = left[best]
        table.remove(left, best)
    end
    return out
end

-- ---------------------------------------------------------------- drawing: shared parts

local function shareColor(v, server)
    if server then return v >= 15 and C.bad or (v >= 7 and C.warn or C.mint) end
    return v >= 10 and C.bad or (v >= 5 and C.warn or C.mint)
end

-- the coloured line that says the result
function W:heavyHero(x, y, w, level, title, sub)
    local F, p = self.F, self.pad
    local c = level == "bad" and C.bad or (level == "warn" and C.warn or (level == "info" and C.dim or C.mint))
    local ih = fh(F.title) + 6
    local h = math.max(ih, fh(F.title) + 4 + fh(F.small)) + 2 * (p - 2)
    self:rect(x, y, w, h, C.card)
    self:rect(x, y, w, h, c, 0.08)
    self:rect(x, y, 4, h, c)
    self:icon(level == "info" and "info" or ((level == "bad" or level == "warn") and "warn" or "ok"),
        x + p + 6, y + math.floor((h - ih) / 2), ih, c)
    local tx = x + p + 6 + ih + p
    local ty = y + math.floor((h - fh(F.title) - 4 - fh(F.small)) / 2)
    self:text(fit(title, F.title, x + w - p - tx), tx, ty, C.bright, F.title)
    self:text(fit(sub, F.small, x + w - p - tx), tx, ty + fh(F.title) + 4, C.dim, F.small)
    return y + h + self.gap
end

-- one bar row: number or icon, name, value, bar; returns the y below
function W:heavyRow(x, y, w, r)
    local F = self.F
    local NF = F.head or F.body
    local h = fh(NF) + 18
    local hover = r.fn and self:mouseIn(x, y, w, h)
    if r.sel or hover then self:rect(x, y, w, h, r.sel and C.mint or C.btnHover, r.sel and 0.07 or 0.6) end
    if r.sel then self:rect(x, y, 3, h, C.mint) end
    local nx = x + fh(NF) + 22
    if r.icon then
        self:icon(r.icon, x + 10, y + 5, fh(NF) - 2, C.dim)
    elseif r.no then
        self:text(r.no, x + 12, y + 4, C.dim, NF)
    end
    local right = x + w - 8
    self:text(fit(r.name, NF, right - tw(r.value, NF) - 12 - nx), nx, y + 4, r.dim and C.dim or C.text, NF)
    self:textR(r.value, right, y + 4, r.color == C.mint and C.bright or r.color, NF)
    local bw = right - nx
    self:rect(nx, y + fh(NF) + 7, bw, 5, C.track)
    self:rect(nx, y + fh(NF) + 7, math.max(1, math.floor(bw * clamp(r.frac, 0, 1))), 5, r.color)
    self:rect(x, y + h, w, 1, C.track)
    if r.fn then self:hit(x, y, w, h, r.fn, r.arg) end
    return y + h + 1
end

-- the mod clicked (else the heaviest one)
local function picked(v)
    local first
    for _, m in ipairs(v.mods) do
        if m.n == H.sel then return m end
        if not first and isMod(m.n) then first = m end
    end
    return first
end

-- the ranking; val(m): the text of the value
function W:heavyRank(x, y, w, v, server, val)
    local mods = v.mods
    local pick = picked(v)
    local max = mods[1] and mods[1].v or 1
    local restN, rest = v.restN, 0
    for i, m in ipairs(mods) do
        if i <= ROWS then
            y = self:heavyRow(x, y, w, { no = tostring(i), name = nameOf(m.n), value = val(m.v), color = isMod(m.n) and shareColor(m.v, server) or C.faint,
                frac = m.v / max, dim = not isMod(m.n), sel = m == pick, fn = W.onHeavySel, arg = m.n })
        else
            restN, rest = restN + 1, rest + m.v
        end
    end
    if restN > 0 then
        rest = rest + v.restMs / (server and math.max(1, v.frames) or math.max(1, v.sec * 10))
        y = self:heavyRow(x, y, w, { name = T("Hv_more", tostring(restN)), value = val(rest), color = C.mint, frac = rest / max, dim = true })
    end
    return y
end

-- a title and lines at the bottom of a card; dry height is the same as drawn
function W:heavyNote(x, y, w, title, body, minY)
    local F = self.F
    local lines = UI.wrap(body, F.small, w)
    local NF = F.head or F.body
    local h = 10 + fh(NF) + 4 + #lines * (fh(F.small) + 2)
    y = math.max(y + 8, minY - h)
    self:rect(x, y, w, 1, C.track)
    self:text(fit(title, NF, w), x, y + 10, C.text, NF)
    y = y + 10 + fh(NF) + 4
    for _, l in ipairs(lines) do
        self:text(l, x, y, C.dim, F.small)
        y = y + fh(F.small) + 2
    end
    return y
end

function W:heavyCardHead(x, y, w, left, right)
    local F = self.F
    self:text(left, x, y, C.soft, F.body)
    self:textR(right, x + w, y + fh(F.body) - fh(F.small), C.dim, F.small)
    return y + fh(F.body) + 8
end

-- nothing measured: a big picture, one line, one button
function W:heavyEmpty(x, y0, w, fill, e)
    local F = self.F
    local ih = fh(F.num) + 8
    local bh = fh(F.title) + 20
    local lines = UI.wrap(e.body, F.body, math.min(w, fh(F.body) * 38))
    local total = ih + 16 + fh(F.title) + 10 + #lines * (fh(F.body) + 4) + (e.fn and (16 + bh) or 0)
    local y = math.max(y0, y0 + math.floor((fill - y0 - total) / 2))
    local cx = x + w / 2
    self:icon(e.icon, math.floor(cx - ih / 2), y, ih, e.color or C.mint)
    y = y + ih + 16
    self:textC(e.title, cx, y, C.bright, F.title)
    y = y + fh(F.title) + 10
    for _, l in ipairs(lines) do
        self:textC(l, cx, y, C.dim, F.body)
        y = y + fh(F.body) + 4
    end
    if e.fn then
        local bw = tw(e.button, F.title) + 60
        self:button(math.floor(cx - bw / 2), y + 16, bw, bh, e.button, F.title, e.fn, e.arg, e.style or "primary")
        y = y + 16 + bh
    end
    return math.max(y, fill)
end

-- ---------------------------------------------------------------- my PC

-- not measuring now: the button, or "it will, at the next start"
function W:heavyOff(x, y, w, fill)
    if armed() then
        return self:heavyEmpty(x, y, w, fill, { icon = "ok", title = T("Hv_armedT"), body = T("Hv_armedB"),
            button = T("Hv_cancel"), fn = W.onHeavyArm, arg = false, style = "normal" })
    end
    return self:heavyEmpty(x, y, w, fill, { icon = "search", title = T("Hv_offT"), body = T("Hv_offB"),
        button = T("Hv_arm"), fn = W.onHeavyArm, arg = true })
end

local function heavyVerdict(v)
    if v.sec < MIN_SEC then return "info", T("Hv_early"), T("Hv_earlyD") end
    local top
    for _, m in ipairs(v.mods) do
        if isMod(m.n) then top = m; break end
    end
    if not top or top.v < 5 then
        return "good", T("Hv_noneT"), T(v.slowN > 0 and "Hv_noneSlow" or "Hv_noneD", tostring(v.slowN))
    end
    local worst
    for _, s in ipairs(v.slow) do
        if not worst or s.ms > worst.ms then worst = s end
    end
    local sub = T("Hv_topD", tostring(round(top.v)))
    if worst then
        for _, m in ipairs(worst.mods) do
            if m.n == top.n then sub = T("Hv_topSlow", sec1(worst.ms)) end
        end
    end
    return top.v >= 10 and "bad" or "warn", T("Hv_topT", nameOf(top.n), pctText(top.v)), sub
end
H.verdict = heavyVerdict

local function slowNames(s)
    if #s.mods == 0 then return T("Hv_slowGame") end
    local n = {}
    for _, m in ipairs(s.mods) do n[#n + 1] = nameOf(m.n) end
    return table.concat(n, " + ")
end

function W:heavyStrip(x, y, w, v)
    local h = fh(self.F.body) * 4
    local n = #v.strip
    local step = w / n
    local top = math.max(300, v.slowMs * 3)
    for i = 1, n do
        local ms = v.strip[i]
        local bh = clamp(math.floor(h * math.sqrt(ms / top)), 3, h)
        local c = ms >= 300 and C.bad or (ms >= v.slowMs and C.warn or C.trackOld)
        self:rect(x + math.floor((i - 1) * step), y + h - bh, math.max(1, math.floor(step) - 2), bh, c)
    end
    self:rect(x, y + h, w, 1, C.line)
    local F = self.F
    y = y + h + 4
    self:text(T("Hv_stripL", tostring(round(n * 3 / 60))), x, y, C.dim, F.small)
    self:textC(T("Hv_stripC"), x + w / 2, y, C.dim, F.small)
    self:textR(T("Hv_stripR"), x + w, y, C.dim, F.small)
    return y + fh(F.small) + 8
end

function W:drawHeavyMe(x, y, w, fill)
    local v = mine()
    if not v then return self:heavyOff(x, y, w, fill) end
    local F, gap = self.F, self.gap
    y = self:heavyHero(x, y, w, heavyVerdict(v))
    local early = before()
    local bottom = fill
    if #early > 0 then bottom = fill - fh(F.small) - 8 end
    local half = math.floor((w - gap) / 2)

    local lx, ly, lw = self:cardOpen("hvrank", x, y, half)
    local yl = self:heavyCardHead(lx, ly, lw, T("Hv_rank"), T("Hv_rankU"))
    if #v.mods == 0 then yl = self:para(T("Hv_earlyD"), lx, yl, lw, C.dim, F.small) end
    yl = self:heavyRank(lx, yl, lw, v, false, pctText)

    local rx, ry, rw = self:cardOpen("hvslow", x + half + gap, y, w - half - gap)
    local yr = self:heavyCardHead(rx, ry, rw, T("Hv_slow"), T("Hv_times", tostring(v.slowN)))
    yr = self:heavyStrip(rx, yr, rw, v)
    if #v.slow == 0 then yr = self:para(T("Hv_slowNone"), rx, yr, rw, C.dim, F.small) end
    local agoW = math.max(tw(T("Hv_agoS", "59"), F.small), tw(T("Hv_agoM", "59"), F.small)) + 16
    local secW = tw(T("Hv_sec", "0.00"), F.body) + 16
    for i = 1, math.min(3, #v.slow) do
        local s = v.slow[i]
        local h = fh(F.body) + 12
        self:rect(rx, yr, rw, 1, C.track)
        local ty = yr + 6
        self:text(ago(s.ago), rx, ty + fh(F.body) - fh(F.small), C.dim, F.small)
        self:text(T("Hv_sec", sec1(s.ms)), rx + agoW, ty, s.ms >= 300 and C.bad or C.warn, F.body)
        self:text(fit(slowNames(s), F.body, rw - agoW - secW), rx + agoW + secW, ty, C.text, F.body)
        yr = yr + h
    end
    local m = picked(v)
    local minY = bottom - self.pad
    if m then
        local body = T("Hv_det", whenText(m.ev), sec1(m.mx), tostring(m.sl))
        if v.move >= 30 and v.stand >= 30 then
            body = body .. " " .. T("Hv_detMove", pctText(m.mv / v.move / 10), pctText(m.st / v.stand / 10))
        end
        yr = self:heavyNote(rx, yr, rw, nameOf(m.n), body, minY)
    end

    local b = math.max(yl + self.pad, yr + self.pad, bottom)
    self:cardClose("hvrank", y, yl, b)
    self:cardClose("hvslow", y, yr, b)
    if #early == 0 then return b end
    self:text(fit(T("Hv_before", tostring(#early), table.concat(early, ", ")), F.small, w - 8), x + 4, b + 8, C.dim, F.small)
    return b + 8 + fh(F.small)
end

-- ---------------------------------------------------------------- the server (admins)

function W:drawHeavyServer(x, y, w, fill)
    local F, gap = self.F, self.gap
    local now = getTimestampMs()
    if not H.askAt or now - H.askAt >= ASK_MS or now < H.askAt then ask("get") end
    local s = H.srv
    if H.waitFrom and now - H.waitFrom > WAIT_MS then
        return self:heavyEmpty(x, y, w, fill, { icon = "warn", color = C.warn, title = T("Hv_srvNoT"), body = T("Hv_srvNoB") })
    end
    if not s then return self:heavyEmpty(x, y, w, fill, { icon = "search", title = T("Hv_srvAsk"), body = T("Hv_srvAskB") }) end
    local v = s.view
    if not s.on or not v then
        if s.armed then
            return self:heavyEmpty(x, y, w, fill, { icon = "ok", title = T("Hv_srvArmedT"), body = T("Hv_srvArmedB"),
                button = T("Hv_cancel"), fn = W.onHeavySrv, arg = "disarm", style = "normal" })
        end
        return self:heavyEmpty(x, y, w, fill, { icon = "search", title = T("Hv_srvOffT"), body = T("Hv_srvOffB"),
            button = T("Hv_srvArm"), fn = W.onHeavySrv, arg = "arm" })
    end

    -- four numbers
    local rounds = v.frames / math.max(1, v.sec)
    local perRound = v.ms / math.max(1, v.frames)
    local cells = {
        { T("Hv_rounds", string.format("%.1f", rounds)), T("Hv_roundsD"), rounds < 8 and C.bad or (rounds < 9.3 and C.warn or C.bright) },
        { T("Hv_ms", msText(perRound)), T("Hv_msD"), perRound >= 50 and C.bad or (perRound >= 25 and C.warn or C.bright) },
        { T("Hv_times", tostring(v.slowN)), T("Hv_srvSlow", tostring(math.max(1, math.floor(v.sec / 60)))), v.slowN > 0 and C.warn or C.bright },
        { T("Hv_people", tostring(s.online)), T("Hv_online"), C.bright },
    }
    local cwid = math.floor((w - 3 * gap) / 4)
    local ch = fh(F.title) + fh(F.small) + 24
    for i, c in ipairs(cells) do
        local cx = x + (i - 1) * (cwid + gap)
        self:rect(cx, y, cwid, ch, C.card)
        self:frame(cx, y, cwid, ch, C.line)
        self:text(fit(c[1], F.title, cwid - 24), cx + 12, y + 9, c[3], F.title)
        self:text(fit(c[2], F.small, cwid - 24), cx + 12, y + 13 + fh(F.title), C.dim, F.small)
    end
    y = y + ch + gap

    local half = math.floor((w - gap) / 2)
    local minY = fill - self.pad
    local lx, ly, lw = self:cardOpen("hvsrv", x, y, half)
    local yl = self:heavyCardHead(lx, ly, lw, T("Hv_srvRank"), T("Hv_srvRankU"))
    yl = self:heavyRank(lx, yl, lw, v, true, function(ms) return T("Hv_ms", msText(ms)) end)
    local m = picked(v)
    if m then
        yl = self:heavyNote(lx, yl, lw, nameOf(m.n), T("Hv_det", whenText(m.ev, true), sec1(m.mx), tostring(m.sl)), minY)
    end

    local rx, ry, rw = self:cardOpen("hvcmd", x + half + gap, y, w - half - gap)
    local yr = self:heavyCardHead(rx, ry, rw, T("Hv_cmd"), T("Hv_cmdU"))
    local ps = v.players or {}
    local mins = math.max(1 / 60, v.sec / 60)
    if #ps == 0 then yr = self:para(T("Hv_cmdNone"), rx, yr, rw, C.dim, F.small) end
    local first, second = ps[1], ps[2]
    local loud = first and second and v.sec >= MIN_SEC and first.c / mins > 100 and first.c >= 2 * second.c
    for i = 1, math.min(5, #ps) do
        local p = ps[i]
        yr = self:heavyRow(rx, yr, rw, { icon = "person", name = p.n,
            value = tostring(round(p.c / mins)) .. " | " .. T("Hv_ms", msText(p.ms / mins)),
            color = i == 1 and loud and C.warn or C.mint, frac = p.c / math.max(1, first.c) })
    end
    if loud then
        yr = self:heavyNote(rx, yr, rw, T("Hv_loudT", first.n, tostring(math.floor(first.c / math.max(1, second.c)))),
            T("Hv_loudB", tostring(first.top or "?")), minY)
    end
    local b = math.max(yl + self.pad, yr + self.pad, fill)
    self:cardClose("hvsrv", y, yl, b)
    return self:cardClose("hvcmd", y, yr, b)
end

-- ---------------------------------------------------------------- before / after

function W:drawHeavyCompare(x, y, w, fill)
    local v = mine()
    if not v then return self:heavyOff(x, y, w, fill) end
    local F = self.F
    local base = loadBase()
    if v.sec < MIN_SEC then
        return self:heavyEmpty(x, y, w, fill, { icon = "gauge", title = T("Hv_early"), body = T("Hv_earlyD") })
    end
    if not base then
        return self:heavyEmpty(x, y, w, fill, { icon = "copy", title = T("Hv_cmpNoT"), body = T("Hv_cmpNoB"),
            button = T("Hv_keep"), fn = W.onHeavyKeep })
    end
    local fps = fpsOf(v)
    local d = round(fps) - round(base.fps)
    local level = d >= FPS_SAME and "good" or (d <= -FPS_SAME and "bad" or "info")
    local title = level == "good" and T("Hv_cmpUp", tostring(d)) or (level == "bad" and T("Hv_cmpDown", tostring(-d)) or T("Hv_cmpSame"))
    y = self:heavyHero(x, y, w, level, title, T("Hv_cmpD", ago((getTimestampMs() - base.at) / 1000)))

    local cx, cy, cw = self:cardOpen("hvcmp", x, y, w)
    local NF = F.head or F.body
    local colW = math.max(110, tw(T("Hv_none"), NF) + 24, tw(T("Hv_same"), NF) + 24)
    local c3 = cx + cw - 6
    local c2 = c3 - colW
    local c1 = c2 - colW
    self:text(T("Hv_colWhat"), cx + 6, cy, C.dim, F.small)
    self:textR(T("Hv_colBefore"), c1, cy, C.dim, F.small)
    self:textR(T("Hv_colNow"), c2, cy, C.dim, F.small)
    self:textR(T("Hv_colDiff"), c3, cy, C.dim, F.small)
    local yy = cy + fh(F.small) + 8
    local function row(name, a, b, diff, c)
        self:rect(cx, yy, cw, 1, C.track)
        self:text(fit(name, NF, c1 - cx - colW), cx + 6, yy + 8, C.text, NF)
        self:textR(a, c1, yy + 8, C.soft, NF)
        self:textR(b, c2, yy + 8, C.soft, NF)
        self:textR(diff, c3, yy + 8, c, NF)
        yy = yy + fh(NF) + 16
    end
    local function signed(n) return (n > 0 and "+" or "") .. tostring(n) end
    row(T("Hv_fps"), tostring(round(base.fps)), tostring(round(fps)), d == 0 and T("Hv_same") or signed(d),
        level == "good" and C.mint or (level == "bad" and C.bad or C.soft))
    for _, e in ipairs(changes(base, v, 6)) do
        local same = e.k < SHARE_SAME
        row(nameOf(e.n), e.a and pctText(e.a) or T("Hv_none"), e.b and pctText(e.b) or T("Hv_none"),
            same and T("Hv_same") or (signed(round(e.d)) .. "%"), same and C.soft or (e.d > 0 and C.bad or C.mint))
    end
    local bh = fh(F.body) + 16
    local bl = T(H.kept and "Hv_kept" or "Hv_keepNew")
    yy = math.max(yy + 10, fill - self.pad - bh)
    self:button(cx, yy, tw(bl, F.body) + 40, bh, bl, F.body, W.onHeavyKeep, nil, H.kept and "normal" or "primary")
    return self:cardClose("hvcmp", y, yy + bh, fill)
end

-- ---------------------------------------------------------------- the tab

function W:drawHeavyPage(x, y0, w, fill)
    local F, gap = self.F, self.gap
    local segs = { "me" }
    if serverAdmin() then segs[2] = "server" end
    segs[#segs + 1] = "cmp"
    if H.seg == "server" and #segs == 2 then H.seg = "me" end
    local h = fh(F.body) + 16
    local x1 = x
    for _, id in ipairs(segs) do
        local l = T("Hv_seg_" .. id)
        local bw = tw(l, F.body) + 34
        self:button(x1, y0, bw, h, l, F.body, W.onHeavySeg, id, H.seg == id and "primary" or "normal")
        x1 = x1 + bw - 1
    end

    -- right: how long it has measured, count again, copy
    local v
    if H.seg == "server" then v = H.srv and H.srv.on and H.srv.view or nil else v = mine() end
    if v then
        local function btn(label, icon, fn, rx)
            local is = fh(F.body) - 2
            local bw = tw(label, F.body) + is + 34
            local bx = rx - bw
            local hover = self:mouseIn(bx, y0, bw, h)
            self:rect(bx, y0, bw, h, hover and C.btnHover or C.btn)
            self:frame(bx, y0, bw, h, hover and C.mint or C.line2, 1)
            self:icon(icon, bx + 13, y0 + math.floor((h - is) / 2), is, C.soft)
            self:text(label, bx + is + 21, y0 + math.floor((h - fh(F.body)) / 2), C.text, F.body)
            self:hit(bx, y0, bw, h, fn)
            return bx - gap
        end
        local copied = self.copied ~= nil and self.copied == H.copiedText and H.copiedSeg == H.seg
        local rx = btn(T(copied and "Chk_copied" or "Hv_copy"), "copy", W.onHeavyCopy, x + w)
        rx = btn(T("Hv_reset"), "sweep", W.onHeavyReset, rx)
        local l = v.sec < 60 and T("Hv_runS", tostring(math.floor(v.sec))) or T("Hv_runM", tostring(math.floor(v.sec / 60)))
        if rx - tw(l, F.small) - 14 > x1 then
            local ty = y0 + math.floor((h - fh(F.small)) / 2)
            self:textR(l, rx, ty, C.dim, F.small)
            self:rect(rx - tw(l, F.small) - 14, ty + math.floor(fh(F.small) / 2) - 3, 7, 7, C.bad)
        end
    end

    local y = y0 + h + gap
    if H.seg == "server" then return self:drawHeavyServer(x, y, w, fill) end
    if H.seg == "cmp" then return self:drawHeavyCompare(x, y, w, fill) end
    return self:drawHeavyMe(x, y, w, fill)
end

-- ---------------------------------------------------------------- clicks

function W:onHeavySeg(id)
    H.seg, H.sel, H.kept = id, nil, nil
    if id == "server" then H.askAt, H.waitFrom = nil, nil end
    self.scroll.heavy = 0
end

function W:onHeavySel(name) H.sel = name end

function W:onHeavyArm(on)
    pcall(function()
        local w = getFileWriter(MEASURE_FILE, true, false)
        w:writeln(on and "once" or "off")
        w:close()
    end)
    H.armAt = nil
end

function W:onHeavySrv(command) ask(command) end

function W:onHeavyReset()
    H.sel, H.kept = nil, nil
    if H.seg == "server" then
        ask("reset")
    elseif CookieProfiler and CookieProfiler.reset then
        CookieProfiler.reset()
        H.mine = nil
    end
end

function W:onHeavyKeep()
    local v = mine()
    if not v or v.sec < MIN_SEC then return end
    saveBase(v)
    H.kept = true
end

-- a short plain list to paste in a chat
function W:onHeavyCopy()
    local L = {}
    local server = H.seg == "server"
    local v
    if server then v = H.srv and H.srv.view else v = mine() end
    if not v then return end
    L[1] = T(server and "Hv_cpSrv" or "Hv_cpMe", CS.VERSION, tostring(math.max(1, math.floor(v.sec / 60))),
        string.format(server and "%.1f" or "%.0f", fpsOf(v)))
    for i, m in ipairs(v.mods) do
        if i > 10 then break end
        L[#L + 1] = tostring(i) .. ". " .. nameOf(m.n) .. " " .. (server and T("Hv_ms", msText(m.v)) or pctText(m.v))
    end
    L[#L + 1] = T("Hv_slow") .. ": " .. T("Hv_times", tostring(v.slowN))
    for i, s in ipairs(v.slow or {}) do
        if i > 5 then break end
        L[#L + 1] = "- " .. T("Hv_sec", sec1(s.ms)) .. " " .. slowNames(s)
    end
    H.copiedText, H.copiedSeg = table.concat(L, "\n"), H.seg
    self:onCopy(H.copiedText)
end
