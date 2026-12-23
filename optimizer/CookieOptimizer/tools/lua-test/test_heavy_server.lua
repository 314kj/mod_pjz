-- the measuring on a dedicated server and the answers to admins (server/CookieSlicer_HeavyServer.lua)
print("heavy mods: the server")
IS_SERVER = true
local MEASURE = "CookieSlicer_measure_server.txt"
local src = {}
function getFilenameOfClosure(f) return src[f] or "C:/x/media/lua/server/Vanilla.lua" end
function getFirstLineOfClosure() return 1 end
Capability = { ChangeAndReloadServerOptions = "cap" }
local out = {}
function sendServerCommand(p, m, c, a) out[#out + 1] = { p = p, m = m, c = c, a = a } end
function getOnlinePlayers() return { size = function() return 3 end } end
for _, e in ipairs({ "OnTick", "OnServerStarted", "OnClientCommand", "OnGameBoot" }) do local _ = Events[e] end
local function person(name, admin)
    return { getUsername = function() return name end,
             getRole = function() return { hasCapability = function(self, c) return admin and c == "cap" end } end }
end
local boss, ann, bob = person("Boss", true), person("Ann", false), person("Bob", false)
local function cmd(m, c, p) Events.OnClientCommand._fire(m, c, p, {}) end
local file = MOD_LUA .. "/server/CookieSlicer_HeavyServer.lua"

dofile(file)
cmd("CookieSlicerHeavy", "get", ann)
cmd("CookieSlicerHeavy", "arm", ann)
check(#out == 0 and FILES[MEASURE] == nil, "HS1 a player without the right gets no answer and changes nothing")
cmd("CookieSlicerHeavy", "get", boss)
check(#out == 1 and out[1].p == boss and out[1].c == "status" and out[1].a.on == false and out[1].a.armed == false and out[1].a.online == 3, "HS2 an admin gets: not measuring")
cmd("CookieSlicerHeavy", "get", boss)
check(#out == 1, "HS3 at most two answers a second")
cmd("CookieSlicerHeavy", "arm", boss)
check(FILES[MEASURE] == "once\n" and out[2].a.armed == true, "HS4 armed for the next restart")
cmd("CookieSlicerHeavy", "disarm", boss)
check(FILES[MEASURE] == "off\n" and out[3].a.armed == false, "HS5 and cancelled")
cmd("CookieSlicerHeavy", "arm", boss)
cmd("CookieSlicerHeavy", "stop", boss)
check(#out == 4, "HS6 any other command does nothing")

-- the next start
Events = setmetatable({}, getmetatable(Events))
for _, e in ipairs({ "OnTick", "OnServerStarted", "OnClientCommand", "OnGameBoot" }) do local _ = Events[e] end
local running = true
getTimestampMs = function() if running then T_NOW = T_NOW + 1 end return T_NOW end
dofile(MOD_LUA .. "/shared/00_CookieProfiler.lua")
running = false
local cost = 0
local shop = function(module) if module == "Shop" then T_NOW = T_NOW + cost end end
src[shop] = "/srv/108600/5/mods/ShopMod/42/media/lua/server/s.lua"
local npc = function() T_NOW = T_NOW + 20 end
src[npc] = "/srv/108600/6/mods/NpcMod/42/media/lua/server/n.lua"
Events.OnTick.Add(npc)
Events.OnClientCommand.Add(shop)
dofile(file)
Events.OnServerStarted._fire()
check(FILES[MEASURE] == "off\n", "HS7 measuring, and 'once' is used up for the start after this one")
cost = 4
for i = 1, 200 do
    Events.OnTick._fire()
    cmd("Shop", "buy", ann)
    if i % 4 == 0 then cmd("Shop", "buy", bob) end
    T_NOW = T_NOW + 76
end
T_NOW = T_NOW + 400
Events.OnTick._fire()
out = {}
cmd("CookieSlicerHeavy", "get", boss)
local v = out[1].a.view
check(out[1].a.on and v.mods[1].n == "NpcMod" and v.mods[1].ms == 4020 and v.mods[2].n == "ShopMod" and v.mods[2].ms == 1000, "HS8 by mod: NpcMod 4020 ms, ShopMod 1000 ms")
check(v.players[1].n == "Ann" and v.players[1].c == 200 and v.players[1].ms == 800 and v.players[1].top == "Shop" and v.players[2].c == 50, "HS9 by player: Ann 200 commands, 800 ms, most to Shop; Bob 50")
check(v.slowN == 1 and v.slow == nil and v.strip == nil, "HS10 one hitch (over 250 ms); the answer stays small")
check(#v.players == 2, "HS11 the tab's own questions are not counted as a player's commands" )
cmd("CookieSlicerHeavy", "reset", boss)
check(#out == 2 and #out[2].a.view.mods == 0 and #out[2].a.view.players == 0, "HS12 count again")
IS_SERVER = false
