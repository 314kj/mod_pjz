-- the measuring (shared/00_CookieProfiler.lua) and the Heavy mods tab (client/CookieSlicer_Heavy.lua)
print("heavy mods: the measuring in a player's game")
local MEASURE = "CookieSlicer_measure_client.txt"
local src = {}                 -- function -> the file the game says it is from
function getFilenameOfClosure(f) return src[f] or "C:/x/media/lua/client/Vanilla.lua" end
function getFirstLineOfClosure() return 1 end
for _, e in ipairs({ "OnTick", "OnGameStart", "OnGameBoot", "OnServerCommand", "EveryOneMinute", "LoadGridsquare" }) do local _ = Events[e] end
PLAYER = nil
function getPlayer() return PLAYER end
local plainMs = getTimestampMs
local function load()          -- the clock runs while the file measures its step
    getTimestampMs = function() T_NOW = T_NOW + 1; return T_NOW end
    dofile(MOD_LUA .. "/shared/00_CookieProfiler.lua")
    getTimestampMs = plainMs
end

local before = #Events.OnTick._list
load()
check(CookieProfiler == nil and #Events.OnTick._list == before, "H1 not asked for: nothing is loaded, no handler is added")

FILES[MEASURE] = "once\n"
-- the file keeps the clock function it found while loading: give it one that reads T_NOW
local tick0 = true
getTimestampMs = function() if tick0 then T_NOW = T_NOW + 1 end return T_NOW end
dofile(MOD_LUA .. "/shared/00_CookieProfiler.lua")
tick0 = false
local CP = CookieProfiler
check(CP ~= nil and CP.view ~= nil, "H2 'once': the measuring is on")
check(FILES[MEASURE] == "once\n", "H3 the main menu's load does not use 'once' up (joining a server loads the Lua again)")

local cost = {}
local function handler(mod, name)
    local f = function() T_NOW = T_NOW + (cost[name] or 0) end
    src[f] = "D:/steam/workshop/content/108600/123/mods/" .. mod .. "/42/media/lua/client/" .. name .. ".lua"
    return f
end
Events.OnTick.Add(handler("ModA", "a"))
Events.OnTick.Add(handler("ModB", "b"))
Events.LoadGridsquare.Add(handler("ModB", "b2"))
cost.a = 50
Events.OnTick._fire()
PLAYER = { getX = function() return 1 end, getY = function() return 1 end, getVehicle = function() return nil end }
Events.OnGameStart._fire()
check(string.find(FILES[MEASURE], "off", 1, true) ~= nil, "H4 used up when a game has really started")
check(#CP.view().mods == 0, "H5 what ran before the game started is not counted")

cost.a, cost.b, cost.b2 = 2, 1, 0
local function frame(rest) Events.OnTick._fire(); T_NOW = T_NOW + rest end
for _ = 1, 700 do frame(17) end   -- 20 ms a frame: 14 s
local v = CP.view()
check(v.mods[1].n == "ModA" and v.mods[1].ms == 1400 and v.mods[2].n == "ModB" and v.mods[2].ms == 700, "H6 ranking: ModA 1400 ms, ModB 700 ms")
check(math.abs(v.mods[1].ms / v.sec / 10 - 10) < 0.2 and v.frames == 700, "H7 ModA takes 10% of the time (" .. v.mods[1].ms / v.sec / 10 .. ")")
check(v.mods[1].ev == "OnTick" and v.mods[1].mx == 2 and v.slowN == 0, "H8 when it runs, its longest call, no stutter yet")

-- a stutter made by ModB while the map loads
cost.b2 = 200
Events.LoadGridsquare._fire()
cost.b2 = 0
frame(17)
v = CP.view()
check(v.slowN == 1 and v.slow[1].ms >= 200 and #v.slow[1].mods == 1 and v.slow[1].mods[1].n == "ModB", "H9 a " .. tostring(v.slow[1] and v.slow[1].ms) .. " ms picture: ModB was working")
check(v.mods[2].sl == 1 and v.mods[2].mx == 200 and v.mods[1].sl == 0, "H10 counted for ModB only")
-- one the mods had nothing to do with
T_NOW = T_NOW + 300
frame(17)
v = CP.view()
check(v.slowN == 2 and #v.slow[1].mods == 0 and v.slow[1].ms >= 300, "H11 a stutter outside the mods names no mod")
local top = 0
for i = 1, 60 do top = math.max(top, v.strip[i]) end
check(#v.strip == 60 and top == v.slow[1].ms, "H12 the strip has it")
-- the game stood in the background for minutes: not a stutter
T_NOW = T_NOW + 90000
frame(17)
check(CP.view().slowN == 2, "H13 more than a minute away is not a stutter")
-- an error in a mod does not break the counting
local bad = function() T_NOW = T_NOW + 5; error("x") end
src[bad] = "D:/w/108600/9/mods/ModC/42/media/lua/client/c.lua"
Events.OnTick.Add(bad)
for _ = 1, 3 do frame(17) end
Events.OnTick.Remove(bad)
frame(17)
v = CP.view(1)
check(#v.mods == 1 and v.restN == 1 and v.restMs > 0, "H14 a mod that raises errors does not stop the measuring; the rest is one sum")
for _ = 1, 40 do Events.LoadGridsquare._fire(); T_NOW = T_NOW + 150; frame(17) end
check(#CP.view().slow == 30 and CP.view().slowN == 42, "H15 the last 30 stutters are kept, all are counted")
CP.reset()
v = CP.view()
check(#v.mods == 0 and v.slowN == 0 and v.frames == 0 and v.sec < 1, "H16 count again: from zero")
for _ = 1, 3100 do frame(17) end
check(string.find(FILES["CookieProfile_client_report.txt"] or "", "ModA", 1, true) ~= nil, "H17 the report file is still written, since the start")

-- Cookie Minute Spread: work that waited counts for its own mod
dofile(MOD_LUA .. "/shared/03_CookieMinuteSpread.lua")
src[CookieMinuteSpread and CookieMinuteSpread.stats or print] = "D:/w/108600/1/mods/CookieSlicer/42/media/lua/shared/03_CookieMinuteSpread.lua"
for i = 1, 4 do Events.EveryOneMinute.Add(handler("ModM" .. i, "m" .. i)); cost["m" .. i] = 3 end
frame(17)
CP.reset()
Events.EveryOneMinute._fire()
for _ = 1, 8 do frame(17) end
local got = {}
for _, m in ipairs(CP.view().mods) do got[m.n] = m.ms end
check(got.ModM1 == 3 and got.ModM2 == 3 and got.ModM4 == 3 and got.CookieSlicer == nil and got.vanilla == nil,
    "H18 minute work spread by Cookie Slicer counts for the mod it is from")

-- ---------------------------------------------------------------- the tab
print("heavy mods: the tab")
CookieProfiler, getActivatedMods, CookieMinuteSpread = nil, nil, nil
Events = setmetatable({}, getmetatable(Events)) -- without the measuring around them
dofile(TEST_DIR .. "/ui_stubs.lua")
local CS, W = CookieSlicer, CookieSlicerWindow
local H = CS.heavy
local function tx(k, a, b, c) return getText("UI_CookieSlicer_" .. k, a, b, c) end
local function draw(w)
    MOUSE_X, MOUSE_Y = -1000, -1000
    w:render(); DRAWS = {}; w:render()
end
local function open(scene, state, sw, sh)
    SCREEN_W, SCREEN_H = sw or 1920, sh or 1080
    UI_SCENE(scene)
    UI_HEAVY(state)
    W.toggle()
    W.instance.page = "heavy"
    draw(W.instance)
    return W.instance
end
local function hitOf(w, fn, arg)
    for _, h in ipairs(w.hits) do if h.fn == fn and (arg == nil or h.arg == arg) then return h end end
end
local function click(w, fn, arg)
    local h = hitOf(w, fn, arg)
    if not h then return false end
    w:onMouseDown(h.x + 1, h.y + 1); w:onMouseUp(h.x + 1, h.y + 1)
    draw(w)
    return true
end
local function drew(s)
    for _, d in ipairs(DRAWS) do if d.k == "text" and string.find(d.s, s, 1, true) then return true end end
    return false
end

local bad, n, tall = {}, 0, {}
for _, size in ipairs({ { 1920, 1080 }, { 1366, 768 }, { 2560, 1440 } }) do
    for _, st in ipairs({ "off", "armed", "early", "quiet", "me", "cmp", "cmpnone", "server", "srvoff", "srvarmed", "srvnone" }) do
        local ok, w = pcall(open, "admin", st, size[1], size[2])
        n = n + 1
        if not ok then
            bad[#bad + 1] = st .. ": " .. tostring(w)
        else
            for _, d in ipairs(DRAWS) do
                if d.k == "text" and (d.x < 0 or d.x + d.w > w.width + 1) then bad[#bad + 1] = st .. ": past the edge: " .. d.s end
            end
            if w.maxScroll > 0 then tall[#tall + 1] = st .. " " .. size[1] .. " (" .. w.maxScroll .. ")" end
        end
    end
end
check(#bad == 0, "H20 " .. n .. " views draw inside the window" .. (bad[1] and (": " .. bad[1]) or ""))
print("       needs scrolling: " .. (tall[1] and table.concat(tall, ", ") or "none"))
check(#MISSING_TEXT == 0 and #MISSING_TEX == 0, "H21 every text and picture exists" .. ((MISSING_TEXT[1] or MISSING_TEX[1]) and (": " .. tostring(MISSING_TEXT[1] or MISSING_TEX[1])) or ""))

local w = open("fine", "off")
check(drew(tx("Hv_offT")) and hitOf(w, W.onHeavySeg, "server") == nil, "H22 a player: 'not measuring yet', no server part")
check(click(w, W.onHeavyArm, true) and FILES[MEASURE] == "once\n" and drew(tx("Hv_armedT")), "H23 one click: the next game is measured")
check(click(w, W.onHeavyArm, false) and FILES[MEASURE] == "off\n" and drew(tx("Hv_offT")), "H24 cancel")

w = open("fine", "me")
check(drew(tx("Hv_topT", "NPC mod", "14%")) and drew(tx("Hv_topSlow", "0.31")), "H25 the top line: NPC mod 14%, working in the longest stutter")
check(drew(tx("Hv_more", "2")) and drew("ZombieBuddy, IBProfiler") and drew(tx("Hv_slowGame")), "H26 the rest as one line, mods loaded before, a stutter not from mods")
check(click(w, W.onHeavySel, "Map mod") and drew(tx("Hv_when_map")), "H27 a click on a mod says when it runs")
check(click(w, W.onHeavyCopy) and string.find(CLIP or "", "1. NPC mod 14%", 1, true) ~= nil and drew(tx("Chk_copied")), "H28 copy: a plain list")
check(string.find(CLIP, "Hv_", 1, true) == nil, "H29 no raw text name in it")
check(click(w, W.onHeavySeg, "cmp") and drew(tx("Hv_cmpNoT")) and click(w, W.onHeavyKeep), "H30 before / after: keep the numbers")
check(string.find(FILES["CookieSlicer_heavy_base.txt"] or "", "mod=14.00 NPC mod", 1, true) ~= nil and drew(tx("Hv_cmpSame")), "H31 written to a file, same numbers = the same")
H.base, H.baseRead = nil, nil
draw(w)
check(drew(tx("Hv_cmpSame")) and H.base ~= nil and H.base.mods["Animals mod"] == 9, "H32 and read back from the file")
w = open("fine", "cmp")
check(drew(tx("Hv_cmpUp", "8")) and drew("+8") and drew("-8%") and drew("Old mod") and drew(tx("Hv_none")), "H33 FPS +8, NPC mod -8%, a removed mod is listed")
w = open("fine", "me")
click(w, W.onHeavyReset)
check(drew(tx("Hv_early")), "H34 count again")

w = open("admin", "server")
check(drew("9.8 / 10") and drew(tx("Hv_people", "4")) and drew("Player A") and drew(tx("Hv_loudT", "Player A", "2")), "H35 server: rounds, people, the player who sends most")
SENT = {}
check(click(w, W.onHeavyReset) and SENT[1] == "reset", "H36 count again asks the server")
T_NOW = T_NOW + 3500
draw(w)
local asked = #SENT
draw(w)
check(SENT[2] == "get" and #SENT == asked, "H37 the page asks again every 3 seconds, not every picture")
T_NOW = T_NOW + 9000
draw(w)
check(drew(tx("Hv_srvNoT")), "H38 no answer: says so")
w = open("admin", "srvoff")
SENT = {}
check(click(w, W.onHeavySrv, "arm") and SENT[1] == "arm", "H39 'measure after the next restart' asks the server")
UI_SCENE("fine")
H.seg = "server"
W.toggle()
W.instance.page = "heavy"
SENT = {}
draw(W.instance)
check(#SENT == 0 and H.seg == "me", "H40 not an admin: no server page, the server is not asked")
