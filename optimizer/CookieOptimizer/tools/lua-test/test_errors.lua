-- CookieSlicer_Errors.lua + CookieSlicer_Health.lua
print("error watch")
CookieSlicer = { pc = { fresh = false } }
-- the real one is in CookieSlicer_Core.lua (not loaded here): the game's own text
CookieSlicer.text = function(key, ...) return getText("UI_CookieSlicer_" .. key, ...) end
local CS = CookieSlicer
function CS.helperHas(min) return CS.pc.fresh and CS.pc.helper ~= nil and CS.pc.helper >= min end
REQ = {}
function CS.request(kv) for k, v in pairs(kv) do REQ[k] = v end end
ERR_COUNT, ERR_LIST = 7, {}
function getLuaDebuggerErrorCount() return ERR_COUNT end
function getLuaDebuggerErrors()
    return { size = function() return #ERR_LIST end, get = function(self, i) return ERR_LIST[i + 1] end }
end
HALO = {}
function getPlayer() return { setHaloNote = function(self, text, r, g, b, t) HALO[#HALO + 1] = text end } end

dofile(MOD_LUA .. "/client/CookieSlicer_Errors.lua")
local E = CS.errors
check(E ~= nil, "E0 loads")

-- the game's own text for one error (KahluaThread: "function: ... -- file: ... line # N | MOD: name")
local function gameError(mod, file, line)
    return "attempted index: getItems of non-table: null\n-----------------------------------------\nSTACK TRACE\n-----------------------------------------\n"
        .. "function: render -- file: " .. file .. " line # " .. line .. " | MOD: " .. mod .. "\n"
        .. "function: prerender -- file: ISPanel.lua line # 30 | Vanilla\n"
end
local m, f, l = E.parse(gameError("Cookie Health Overhaul", "CHO_Panel.lua", 220))
check(m == "Cookie Health Overhaul" and f == "CHO_Panel.lua" and l == 220, "E1 the game's error text gives mod, file, line: " .. tostring(m) .. " " .. tostring(f) .. ":" .. tostring(l))
m, f, l = E.parse("java.lang.RuntimeException: x\nfunction: a -- file: ISPanel.lua line # 30 | Vanilla\n")
check(m == "?" and f == "ISPanel.lua" and l == 30, "E1 an error with no mod in it is not blamed on a mod")
m = E.parse("function: a -- file: X.lua line # 3 | Vanilla\nfunction: b -- file: Y.lua line # 9 | MOD: Outer Mod\n")
check(m == "Outer Mod", "E1 the game's function called by a mod: that mod is named")

local function tickAt(count)
    ERR_COUNT = count
    T_NOW = T_NOW + 5000
    Events.OnTick._fire()
end
tickAt(7)
check(E.total == 0 and E.perMin == 0, "E2 errors from before the game start are not counted")
tickAt(9)
check(E.total == 2 and E.perMin == 2 and not E.spam and #HALO == 0, "E2 a few errors: counted, nobody is bothered")
-- one tick is ignored inside CHECK_MS
ERR_COUNT = 500
T_NOW = T_NOW + 100
Events.OnTick._fire()
check(E.total == 2, "E2 the counter is read every 5 s, not every frame")
ERR_COUNT = 9

-- a mod raising 20 errors a second
for i = 1, 40 do ERR_LIST[i] = gameError(i % 8 == 0 and "Some Other Mod" or "Cookie Health Overhaul", "CHO_Panel.lua", 220) end
local c = 9
for _ = 1, 3 do c = c + 100; tickAt(c) end
check(E.spam and E.perMin == 302, "E3 300 errors in 15 s: recognised (" .. E.perMin .. " in the last minute)")
check(E.top and E.top.mod == "Cookie Health Overhaul" and E.top.n == 35 and E.top.of == 40, "E3 the mod most of the latest errors come from is named (" .. E.top.n .. " of " .. E.top.of .. ")")
check(#HALO == 1 and string.find(HALO[1], "Cookie Health Overhaul", 1, true) ~= nil, "E3 the player is told once: " .. tostring(HALO[1]))
local file = FILES["CookieSlicer_errors.txt"] or ""
check(string.find(file, "mod=Cookie Health Overhaul", 1, true) and string.find(file, "line=220", 1, true) and string.find(file, "per_min=%d+") and string.find(file, "share=35/40", 1, true), "E3 the file for the admins has mod, line and rate")
for _ = 1, 6 do c = c + 100; tickAt(c) end
check(#HALO == 1, "E4 not told again for the same mod")
for i = 1, 40 do ERR_LIST[i] = gameError("Second Mod", "S.lua", 5) end
c = c + 100; tickAt(c)
check(#HALO == 2, "E4 another mod starting the same: one more note")
-- it stops
for _ = 1, 13 do tickAt(c) end
check(not E.spam and E.perMin == 0, "E5 the errors stop: a minute later the warning is gone")
-- counter reset (new game) does not count negative or huge
tickAt(3)
tickAt(4)
check(E.perMin == 1, "E5 the game's counter starting again is handled")
-- unnamed errors: no note
for i = 1, 40 do ERR_LIST[i] = "java.lang.NullPointerException\nfunction: a -- file: ISPanel.lua line # 30 | Vanilla\n" end
local before = #HALO
c = 4
for _ = 1, 3 do c = c + 100; tickAt(c) end
check(E.spam and E.top.mod == "?" and #HALO == before, "E6 errors that name no mod: counted, no note naming a mod")

print("game health lines")
dofile(MOD_LUA .. "/client/CookieSlicer_Health.lua")
local function text(lines) local t = {} for _, x in ipairs(lines) do t[#t + 1] = x.text end return table.concat(t, "\n") end
for _ = 1, 13 do tickAt(c) end
local lines, keep = CS.healthLines()
check(keep == nil and #lines == 1, "H1 no helper, no errors now: one calm line (" .. #lines .. ")")
CS.pc = { fresh = true, helper = "1.5.0" }
lines = CS.healthLines()
check(string.find(text(lines), "1.6.0", 1, true) ~= nil, "H2 an older helper: says the freeze watch needs 1.6.0")
CS.pc = { fresh = true, helper = "1.6.0", stall_watch = "on", stalls = "0" }
lines = CS.healthLines()
check(#lines == 2 and lines[1].level == "soft", "H3 helper 1.6.0, no freezes: says none")
CS.pc = { fresh = true, helper = "1.6.0", stall_watch = "on", stalls = "6", stall_worst_ms = "2300", stall_total_ms = "7400",
    stall_last_ms = "900", stall_last_mod = "ProjectALifeNPCs", stall_top = "ProjectALifeNPCs:4:5200,java:IsoChunk.loadInMainThread:2:2200" }
lines = CS.healthLines()
local t = text(lines)
check(lines[1].level == "warn" and string.find(t, "2.3", 1, true) and string.find(t, "7.4", 1, true) and string.find(t, "ProjectALifeNPCs (4", 1, true)
    and string.find(t, "IsoChunk.loadInMainThread", 1, true) and string.find(t, "CookieSlicer_stalls.txt", 1, true), "H4 freezes: count, longest, who, the file")
CS.pc.stall_watch = "failed: NoSuchFieldError"
check(string.find(text(CS.healthLines()), "NoSuchFieldError", 1, true) ~= nil, "H5 the watch could not run after a game update: says so")
CS.pc = { fresh = true, helper = "1.6.0", stall_watch = "on", stalls = "0", others = "chad", others_keep = "0", aside = "speed,smooth,loadbox" }
lines, keep = CS.healthLines()
check(keep == false and lines[1].level == "warn" and string.find(lines[1].text, "Chad Optimizer", 1, true) ~= nil, "H6 Chad in the game: named first, switch shows off")
CS.requestKeepMine(true)
lines, keep = CS.healthLines()
check(REQ.keep_mine == 1 and keep == true, "H6 the switch asks the helper (keep_mine=1) and shows on at once")
CookieMinuteSpread = { stats = function() return { wrapped = 31, calls = 900, waited = 40, worstMs = 9 } end }
check(string.find(text(CS.healthLines()), "31", 1, true) ~= nil, "H7 per-minute work line")
CookieMinuteSpread = { stats = function() return { idleWhy = "other", wrapped = 31, calls = 0, waited = 0, worstMs = 0 } end }
CS.healthLines()
-- helper 1.7.0: memory cleaner + logo screens
local gc
CS.pc = { fresh = true, helper = "1.6.0", stall_watch = "on", stalls = "0", gc = "ZGC" }
lines, keep, gc = CS.healthLines()
check(gc == nil and string.find(text(lines), "ZGC", 1, true) == nil, "H9 older helper: no memory-cleaner switch, no line")
CS.pc = { fresh = true, helper = "1.7.0", stall_watch = "on", stalls = "0", gc = "ZGC", gc_next = "default", gc_ms_per_min = "37",
    logo_skip = "on", boot_ms = "8400" }
lines, keep, gc = CS.healthLines()
check(gc == false and string.find(text(lines), "ZGC", 1, true) ~= nil and string.find(text(lines), "37", 1, true) ~= nil
    and string.find(text(lines), "8.4", 1, true) ~= nil, "H10 the game's own cleaner: named with its time, switch off, logo line with the start time")
local nBefore = #lines
CS.requestGc(true)
lines, keep, gc = CS.healthLines()
check(REQ.gc == "g1" and gc == true and #lines == nBefore + 1 and lines[#lines].level == "mint", "H11 the switch asks the helper (gc=g1), shows on at once and says 'next start'")
CS.gcAsked = nil
CS.pc.gc, CS.pc.gc_next = "G1", "g1"
lines, keep, gc = CS.healthLines()
check(gc == true and #lines == nBefore, "H12 running with G1: switch on, nothing pending")
CS.pc.gc, CS.pc.gc_next, CS.pc.gc_start_note, CS.pc.logo_skip = "ZGC", "default", "failed", "aside"
lines, keep, gc = CS.healthLines()
local warned = false
for _, l in ipairs(lines) do if l.level == "warn" then warned = true end end
check(gc == false and warned, "H13 the start with G1 did not work: back to the game's own, and says so")
CS.requestGc(false)
check(REQ.gc == "default", "H14 switching back asks for the game's own")
CS.gcAsked = nil
check(#MISSING_TEXT == 0, "H8 every text used exists in the translation file" .. (#MISSING_TEXT > 0 and (": missing " .. table.concat(MISSING_TEXT, ", ")) or ""))
