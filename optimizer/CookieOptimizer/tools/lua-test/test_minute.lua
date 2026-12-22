-- Cookie Minute Spread (shared/03_CookieMinuteSpread.lua)
print("minute spread")
-- a handler the game itself added before any mod loaded: must stay untouched
local vanillaRuns = 0
local function vanilla() vanillaRuns = vanillaRuns + 1 end
Events.EveryOneMinute.Add(vanilla)

dofile(MOD_LUA .. "/shared/03_CookieMinuteSpread.lua")
local M = CookieMinuteSpread
check(M ~= nil, "M0 loads in a player's game")
check(Events.EveryOneMinute._list[1] == vanilla, "M0 the game's own handler is not wrapped")

local order = {}
local cost = {}          -- ms each handler takes (moves the fake clock)
local function make(name)
    return function(a, b)
        order[#order + 1] = name .. (a and (":" .. tostring(a)) or "")
        T_NOW = T_NOW + (cost[name] or 0)
    end
end
local h = {}
for i = 1, 6 do h[i] = make("h" .. i); Events.EveryOneMinute.Add(h[i]) end
local function tick() Events.OnTick._fire() end
local function frames(n) for _ = 1, n do tick(); T_NOW = T_NOW + 16 end end
local function joined() return table.concat(order, ",") end

-- light work: nothing changes
order = {}
Events.EveryOneMinute._fire()
check(joined() == "h1,h2,h3,h4,h5,h6" and M.waited == 0 and vanillaRuns == 1, "M1 light handlers all run in the same frame, same order: " .. joined())

-- heavy work: 3 ms each
for i = 1, 6 do cost["h" .. i] = 3 end
frames(1)
order = {}
Events.EveryOneMinute._fire()
check(joined() == "h1", "M2 heavy handlers: the first runs, the rest wait (ran now: " .. joined() .. ")")
check(M.waiting() == 5 and M.bursts == 1, "M2 5 calls wait")
local perFrame = {}
for f = 1, 5 do
    local before = #order
    tick(); T_NOW = T_NOW + 16
    perFrame[f] = #order - before
end
check(joined() == "h1,h2,h3,h4,h5,h6" and M.waiting() == 0, "M2 all run once in the next frames, same order: " .. joined())
check(perFrame[1] == 1 and perFrame[5] == 1, "M2 one 3 ms handler per frame (" .. table.concat(perFrame, ",") .. ")")

-- arguments are passed on
order = {}
frames(1)
Events.EveryOneMinute._fire("x")
frames(8)
check(joined() == "h1:x,h2:x,h3:x,h4:x,h5:x,h6:x", "M3 arguments reach waiting handlers too")

-- removed while waiting
order = {}
frames(1)
Events.EveryOneMinute._fire()
Events.EveryOneMinute.Remove(h[4])
frames(8)
check(joined() == "h1,h2,h3,h5,h6", "M4 a handler removed while it waited is not run: " .. joined())
order = {}
Events.EveryOneMinute._fire()
frames(8)
check(joined() == "h1,h2,h3,h5,h6", "M4 and stays removed")
Events.EveryOneMinute.Add(h[4])
order = {}
frames(1)
Events.EveryOneMinute._fire()
frames(8)
check(joined() == "h1,h2,h3,h5,h6,h4", "M4 added again: runs again (at the end, like the game's list)")

-- the hour: three events in one frame share the budget
local t10, th = make("ten"), make("hour")
cost.ten, cost.hour = 3, 3
Events.EveryTenMinutes.Add(t10)
Events.EveryHours.Add(th)
order = {}
frames(1)
Events.EveryOneMinute._fire(); Events.EveryTenMinutes._fire(); Events.EveryHours._fire()
check(joined() == "h1", "M5 on the hour: one budget for all three events (ran now: " .. joined() .. ")")
frames(10)
check(joined() == "h1,h2,h3,h5,h6,h4,ten,hour", "M5 the rest follows in the game's order: " .. joined())

-- a second fire while calls still wait: nothing lost, nothing twice, order kept
order = {}
frames(1)
Events.EveryOneMinute._fire("a")
tick()
Events.EveryOneMinute._fire("b")
frames(20)
local count = {}
for _, o in ipairs(order) do count[o] = (count[o] or 0) + 1 end
local each = true
for _, n in ipairs({ "h1", "h2", "h3", "h4", "h5", "h6" }) do
    if count[n .. ":a"] ~= 1 or count[n .. ":b"] ~= 1 then each = false end
end
local firstB, lastA = nil, nil
for i, o in ipairs(order) do
    if string.sub(o, -2) == ":b" and not firstB then firstB = i end
    if string.sub(o, -2) == ":a" then lastA = i end
end
check(each and #order == 12, "M6 two fires close together: every call made exactly once (" .. #order .. ")")
check(lastA < firstB, "M6 and the first fire's calls all come before the second's")

-- an error while waiting
local bad = function() order[#order + 1] = "bad"; T_NOW = T_NOW + 3; error("boom from a mod") end
Events.EveryOneMinute.Add(bad)
order = {}
frames(1)
Events.EveryOneMinute._fire()
local errs = 0
for _ = 1, 12 do errs = errs + Events.OnTick._fire(); T_NOW = T_NOW + 16 end
check(errs == 1 and string.find(tostring(Events.OnTick._lastError), "boom from a mod", 1, true) ~= nil, "M7 an error of a waiting handler reaches the game once, as the mod's error")
check(joined() == "h1,h2,h3,h5,h6,h4,bad" and M.dead == 1, "M7 the others still ran: " .. joined())
order = {}
frames(1)
local e2 = Events.EveryOneMinute._fire()
check(e2 == 1 and order[#order] == "bad", "M7 from then on that handler runs at once (its error shows in its own event)")
frames(10)
Events.EveryOneMinute.Remove(bad)

-- fast-forward
order = {}
GAME_SPEED = 3
frames(1)
Events.EveryOneMinute._fire()
check(joined() == "h1,h2,h3,h5,h6,h4" and M.waiting() == 0 and M.idleWhy == "speed", "M8 fast-forward: everything at once")
GAME_SPEED = 1

-- sandbox off
order = {}
SandboxVars.CookieSlicer.SpreadMinuteWork = false
frames(1)
Events.EveryOneMinute._fire()
check(joined() == "h1,h2,h3,h5,h6,h4" and M.idleWhy == "sandbox", "M9 sandbox off: everything at once, as the game does")
SandboxVars.CookieSlicer.SpreadMinuteWork = true

-- switched off while calls wait: they run first, order kept
order = {}
frames(1)
Events.EveryOneMinute._fire("p")
SandboxVars.CookieSlicer.SpreadMinuteWork = false
frames(1)
Events.EveryOneMinute._fire("q")
check(#order == 12 and string.sub(order[6], -2) == ":p" and string.sub(order[7], -2) == ":q", "M9 switched off with calls waiting: they run first, then the new ones")
SandboxVars.CookieSlicer.SpreadMinuteWork = true

-- another tool spreading the same events
order = {}
ChadOptimizerPorts = { MinuteSpread = { state = "on" } }
frames(1)
Events.EveryOneMinute._fire()
check(joined() == "h1,h2,h3,h5,h6,h4" and M.idleWhy == "other", "M10 another tool does this job: ours stays idle")
ChadOptimizerPorts = nil

-- nothing waits longer than MAX_AGE
order = {}
for i = 1, 6 do cost["h" .. i] = 40 end
frames(1)
Events.EveryOneMinute._fire()
local t0 = T_NOW
local n = 0
while M.waiting() > 0 and n < 200 do tick(); T_NOW = T_NOW + 16; n = n + 1 end
check(M.waiting() == 0 and T_NOW - t0 <= 1500 + 6 * 40 + 100, "M11 very heavy handlers: all done within about 1.5 s (" .. (T_NOW - t0) .. " ms)")

-- a handler that fires the event's work again from inside (re-entrant call) runs at once
local s = M.stats()
check(s.wrapped == 9 and s.calls > 0 and s.waited > 0, "M12 numbers for the window: " .. s.wrapped .. " handlers, " .. s.waited .. " of " .. s.calls .. " calls moved")
