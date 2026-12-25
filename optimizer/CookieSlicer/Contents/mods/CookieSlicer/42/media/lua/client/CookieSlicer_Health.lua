-- Cookie Slicer (client): "Game health" on the Speed Slicer page (mod 1.6.0).
-- What made the game stand still, mods raising errors all the time, what Cookie Minute
-- Spread did, and whether another optimizer runs in this game (then which parts of Cookie
-- Slicer stand aside for it). This file only turns the numbers into lines of text; the
-- window (CookieSlicer_UI.lua) draws them.
--   pc file (helper 1.6.0): stall_watch, stalls, stall_worst_ms, stall_total_ms, stall_last_ms,
--     stall_last_mod, stall_top ("name:count:ms,..."), others, others_keep, aside
--   CookieSlicer.errors (CookieSlicer_Errors.lua), CookieMinuteSpread (shared/03_...)
-- Copyright (c) AKA / Cookie Cheetah. See workshop.txt for the license.
if isServer() then return end

local CS = CookieSlicer
if not CS then return end

CS.HEALTH_HELPER_MIN = "1.6.0" -- first helper with the freeze watch and the other-optimizer check

local function T(key, a, b, c, d) return CS.text(key, a, b, c, d) end

local function secs(ms)
    return string.format("%.1f", (tonumber(ms) or 0) / 1000)
end

local function split(s, sep)
    local out = {}
    for part in string.gmatch(tostring(s or ""), "([^" .. sep .. "]+)") do out[#out + 1] = part end
    return out
end

local OTHER_NAME = { chad = "Hl_otherChad", pz4cpu = "Hl_otherPz4" }
local PART_NAME = { speed = "Hl_partSpeed", smooth = "Hl_partSmooth", loadbox = "Hl_partLoadbox", logo = "Hl_partLogo" }

-- a name from the helper: a mod, or "java:<place>" / "-" / "game" when no mod's Lua was running
local function who(name)
    name = tostring(name or "-")
    if name == "-" or name == "game" then return T("Hl_stallGame") end
    if string.sub(name, 1, 5) == "java:" then
        local place = string.sub(name, 6)
        return T("Hl_stallGame") .. (place ~= "" and place ~= "-" and (" (" .. place .. ")") or "")
    end
    return name
end

-- keep Cookie Slicer's speed-ups on next to another optimizer (helper 1.6.0; others.txt)
function CS.requestKeepMine(on)
    CS.request({ keep_mine = on and 1 or 0 })
    CS.keepAsked = on and 1 or 0
    CS.keepAskedT = getTimestampMs()
end

-- the memory cleaner for the next game start (helper 1.7.0; gc.txt): G1, or the game's own
CS.GC_HELPER_MIN = "1.7.0"
CS.JOIN_HELPER_MIN = "1.8.0"
function CS.requestGc(g1)
    CS.request({ gc = g1 and "g1" or "default" })
    CS.gcAsked = g1 and 1 or 0
    CS.gcAskedT = getTimestampMs()
end

-- { { text = , level = "soft" | "dim" | "warn" | "mint", indent = bool }, ... }, and
-- keep = true / false when the "keep mine" switch should show (its state), else nil, and
-- gc = true / false when the memory-cleaner switch should show (true = G1 at the next start)
function CS.healthLines()
    local pc = CS.pc or {}
    local out, keep, gc = {}, nil, nil
    local function add(level, text, indent) out[#out + 1] = { level = level, text = text, indent = indent or false } end

    -- another optimizer in this game
    if pc.fresh and pc.others and tostring(pc.others) ~= "" then
        local names = {}
        for _, k in ipairs(split(pc.others, ",")) do names[#names + 1] = OTHER_NAME[k] and T(OTHER_NAME[k]) or k end
        keep = tostring(pc.others_keep) == "1"
        if CS.keepAsked ~= nil and CS.keepAskedT and getTimestampMs() - CS.keepAskedT < 6000 then keep = CS.keepAsked == 1 end
        if keep then
            add("warn", T("Hl_otherKept", table.concat(names, " + ")))
        else
            local parts = {}
            for _, k in ipairs(split(pc.aside, ",")) do parts[#parts + 1] = PART_NAME[k] and T(PART_NAME[k]) or k end
            add("warn", T("Hl_other", table.concat(names, " + "), table.concat(parts, ", ")))
        end
    end

    -- who froze the game
    if CS.helperHas(CS.HEALTH_HELPER_MIN) then
        local st = tostring(pc.stall_watch or "off")
        local n = tonumber(pc.stalls) or 0
        if st ~= "on" and st ~= "wait" then
            add("dim", T("Hl_stallOff", st))
        elseif n <= 0 then
            add("soft", T("Hl_stallNone"))
        else
            add(n >= 5 and "warn" or "soft", T("Hl_stall", tostring(n), secs(pc.stall_worst_ms), secs(pc.stall_total_ms)))
            add("soft", T("Hl_stallLast", secs(pc.stall_last_ms), who(pc.stall_last_mod)), true)
            local rows = {}
            for _, item in ipairs(split(pc.stall_top, ",")) do
                local name, c, ms = string.match(item, "^(.-):(%d+):(%d+)$")
                if name then rows[#rows + 1] = T("Hl_stallTopRow", who(name), c, secs(ms)) end
            end
            if #rows > 0 then add("soft", T("Hl_stallTop") .. " " .. table.concat(rows, " | "), true) end
            add("dim", T("Hl_stallFile"), true)
        end
    elseif pc.fresh and pc.helper then
        add("dim", T("Hl_stallOld", CS.HEALTH_HELPER_MIN))
    end

    -- mods raising errors
    local E = CS.errors
    if E then
        if E.spam and E.top then
            add("warn", T("Hl_errSpam", tostring(E.top.mod), tostring(E.perMin), tostring(E.top.file or "?"), tostring(E.top.line or 0)))
        elseif (E.perMin or 0) > 0 then
            add("soft", T("Hl_err", tostring(E.total), tostring(E.perMin)))
        else
            add("soft", T("Hl_errNone", tostring(E.total or 0)))
        end
    end

    -- per-minute work of mods
    local M = CookieMinuteSpread
    if M and M.stats then
        local s = M.stats()
        if s.idleWhy then
            add("dim", T("Hl_minuteIdle", T("Hl_idle_" .. tostring(s.idleWhy))))
        else
            add("soft", T("Hl_minute", tostring(s.wrapped), tostring(s.waited), tostring(s.calls), tostring(s.worstMs)))
        end
    end

    -- start of the game and the memory cleaner (helper 1.7.0)
    if CS.helperHas(CS.GC_HELPER_MIN) then
        local ls = tostring(pc.logo_skip or "")
        if ls == "on" and pc.boot_ms then
            add("dim", T("Hl_logo", secs(pc.boot_ms)))
        elseif ls ~= "" and ls ~= "on" and ls ~= "wait" then
            add("dim", T("Hl_logoOff", ls))
        end
        local now = tostring(pc.gc or "?")
        add("soft", T("Hl_gc", now == "G1" and "G1" or T("Hl_gcOwn", now), tostring(pc.gc_ms_per_min or 0)))
        if tostring(pc.gc_start_note) == "failed" then add("warn", T("Hl_gcFailed"), true) end
        gc = tostring(pc.gc_next) == "g1"
        if CS.gcAsked ~= nil and CS.gcAskedT and getTimestampMs() - CS.gcAskedT < 6000 then gc = CS.gcAsked == 1 end
        if gc ~= (now == "G1") then add("mint", T("Hl_gcNext"), true) end
    end
    -- joining a server (helper 1.8.0): how long the last join took and where the time went
    if CS.helperHas(CS.JOIN_HELPER_MIN) then
        local j = CS.lastJoin()
        if j then
            add("soft", T("Hl_join", CS.minSec(j.total), T("Stage_" .. j.slowest), CS.minSec(j.slowestS)))
            if j.items > 0 then add("dim", T("Hl_joinItems", tostring(j.items), CS.minSec(j.workshop))) end
        end
        if tostring(pc.join_fast) == "0" then add("dim", T("Hl_joinOff")) end
    end
    return out, keep, gc
end

-- "3:42" from seconds
function CS.minSec(s)
    s = math.floor(tonumber(s) or 0)
    return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

-- the last finished join, from the helper's report (Zomboid/Lua/CookieSlicer_join.txt), or nil
function CS.lastJoin()
    local j = CS.readKV("CookieSlicer_join.txt")
    if not j or not tonumber(j.total_s) then return nil end
    local slowest = tostring(j.slowest or "")
    if not tonumber(j[slowest .. "_s"]) then return nil end
    return { total = tonumber(j.total_s), slowest = slowest, slowestS = tonumber(j[slowest .. "_s"]),
        items = tonumber(j.items) or 0, workshop = tonumber(j.workshop_s) or 0, warm = tostring(j.warm or "") }
end

-- faster join on / off (helper 1.8.0; join.txt): Workshop items together now, mod files read ahead from the next start
function CS.requestJoin(on)
    CS.request({ join = on and 1 or 0 })
    CS.joinAsked = on and 1 or 0
    CS.joinAskedT = getTimestampMs()
end

-- skip the logos at the next game start, or show them (helper 1.7.0; logo.txt)
function CS.requestLogo(on)
    CS.request({ logo = on and 1 or 0 })
    CS.logoAsked = on and 1 or 0
    CS.logoAskedT = getTimestampMs()
end

-- The same facts as a check list for the Check tab (mod 1.8.0): one item per subject, a
-- short title that says what is going on and lines below it that say what it means.
--   { { id = , level = "ok" | "warn" | "info", title = , sub = { lines }, copy = text or nil }, ... },
--   keep, gc (as CS.healthLines)
function CS.healthItems()
    local pc = CS.pc or {}
    local out = {}
    local _, keep, gc = CS.healthLines()
    local function add(id, level, title, sub, copy)
        out[#out + 1] = { id = id, level = level, title = title, sub = sub or {}, copy = copy }
    end

    -- mods raising errors all the time (the one thing a player should report)
    local E = CS.errors
    if E then
        if E.spam and E.top then
            local where = tostring(E.top.file or "?") .. ":" .. tostring(E.top.line or 0)
            add("err", "warn", T("Hi_errSpam", tostring(E.top.mod), tostring(E.perMin)), { T("Hi_errSpamD"), where },
                "Cookie Slicer: " .. tostring(E.top.mod) .. " " .. where .. " (" .. tostring(E.perMin) .. "/min)")
        elseif (E.perMin or 0) > 0 then
            add("err", "info", T("Hl_err", tostring(E.total), tostring(E.perMin)))
        else
            add("err", "ok", T("Hi_errNone"), { T("Hl_errNone", tostring(E.total or 0)) })
        end
    end

    -- who froze the game
    if CS.helperHas(CS.HEALTH_HELPER_MIN) then
        local st = tostring(pc.stall_watch or "off")
        local n = tonumber(pc.stalls) or 0
        if st ~= "on" and st ~= "wait" then
            add("stall", "info", T("Hl_stallOff", st))
        elseif n <= 0 then
            add("stall", "ok", T("Hi_stallNone"))
        else
            local sub = { T("Hl_stallLast", secs(pc.stall_last_ms), who(pc.stall_last_mod)) }
            local rows = {}
            for _, item in ipairs(split(pc.stall_top, ",")) do
                local name, c, ms = string.match(item, "^(.-):(%d+):(%d+)$")
                if name then rows[#rows + 1] = T("Hl_stallTopRow", who(name), c, secs(ms)) end
            end
            if #rows > 0 then sub[#sub + 1] = T("Hl_stallTop") .. " " .. table.concat(rows, " | ") end
            add("stall", n >= 5 and "warn" or "info", T("Hi_stall", tostring(n), secs(pc.stall_worst_ms)), sub)
        end
    elseif pc.fresh and pc.helper then
        add("stall", "info", T("Hl_stallOld", CS.HEALTH_HELPER_MIN))
    end

    -- another optimizer in this game
    if pc.fresh and pc.others and tostring(pc.others) ~= "" then
        local names = {}
        for _, k in ipairs(split(pc.others, ",")) do names[#names + 1] = OTHER_NAME[k] and T(OTHER_NAME[k]) or k end
        local sub
        if keep then
            sub = { T("Hi_otherKept") }
        else
            local parts = {}
            for _, k in ipairs(split(pc.aside, ",")) do parts[#parts + 1] = PART_NAME[k] and T(PART_NAME[k]) or k end
            sub = { T("Hi_otherAside", table.concat(parts, ", ")) }
        end
        add("other", "warn", T("Hi_other", table.concat(names, " + ")), sub)
    elseif pc.fresh then
        add("other", "ok", T("Hi_otherNone"))
    end

    -- per-minute work of mods
    local M = CookieMinuteSpread
    if M and M.stats then
        local s = M.stats()
        if s.idleWhy then
            add("minute", "info", T("Hl_minuteIdle", T("Hl_idle_" .. tostring(s.idleWhy))))
        else
            add("minute", "ok", T("Hi_minute"), { T("Hl_minute", tostring(s.wrapped), tostring(s.waited), tostring(s.calls), tostring(s.worstMs)) })
        end
    end

    -- the lighter memory cleaner did not start: the game went back to its own
    if CS.helperHas(CS.GC_HELPER_MIN) and tostring(pc.gc_start_note) == "failed" then
        add("gc", "warn", T("Hl_gcFailed"))
    end
    -- joining a server (helper 1.8.0)
    if CS.helperHas(CS.JOIN_HELPER_MIN) then
        local jn = CS.lastJoin()
        if jn then
            local sub = {}
            if jn.items > 0 then sub[#sub + 1] = T("Hl_joinItems", tostring(jn.items), CS.minSec(jn.workshop)) end
            if tostring(pc.join_fast) == "0" then sub[#sub + 1] = T("Hl_joinOff") end
            add("join", "info", T("Hl_join", CS.minSec(jn.total), T("Stage_" .. jn.slowest), CS.minSec(jn.slowestS)), sub)
        end
    end

    return out, keep, gc
end
