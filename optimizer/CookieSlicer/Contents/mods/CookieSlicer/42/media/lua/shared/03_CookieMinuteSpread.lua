-- Cookie Minute Spread (part of Cookie Slicer), players' games only.
--
-- Many mods do a check "every game minute" (EveryOneMinute), every ten minutes or every
-- hour. The game calls all of them in the same frame, so with a long mod list that one
-- frame gets all the work at once: a small hitch every few seconds, a bigger one on the
-- hour when the three lists fire together.
--
-- This file changes WHEN those handlers of mods run. What they do stays the same:
--   * Each frame has a budget (BUDGET_MS). While the handlers called in this frame have
--     used less than that, every handler runs at once, exactly as before. So a game where
--     this work is light sees no change at all.
--   * When the budget is used up, the handlers still to come wait in a line and run in the
--     next frames, in the same order, again BUDGET_MS per frame (at least one per frame).
--     A minute handler therefore runs a few frames (a fraction of a second) later.
--   * Never dropped, never run twice: every call the game made is made once.
--   * No waiting when the game runs fast-forward (minutes fly by: everything runs at once),
--     when the line is already long, and never on the dedicated server.
--   * A handler that raises an error while it waited is not held back again in this game
--     (the error goes to the game's log as usual).
--   * A handler removed with Events.X.Remove while it waits is not run.
-- Only functions mods add with Events.<name>.Add after this file loaded are handled (keep
-- this mod at the top of the mod list); the game's own handlers are never touched.
-- Nothing here is saved or sent over the network.
--
-- Off for everyone: sandbox Cookie Slicer > Spread per-minute mod work.
-- Another tool that does the same job (Chad Optimizer's Lua part) is loaded: this stays idle.
-- Log: "[CookieSlicer] minute-spread: ...".
-- Copyright (c) AKA / Cookie Cheetah. See workshop.txt for the license.

local TAG = "[CookieSlicer] minute-spread"
if isServer and isServer() then return end
if CookieMinuteSpread ~= nil then return end
if not Events or not getTimestampMs then return end

local NAMES = { "EveryOneMinute", "EveryTenMinutes", "EveryHours" }
local BUDGET_MS = 2      -- mod work of these events per frame before the rest waits
local MAX_LINE = 400     -- more waiting than this: stop holding back (run everything)
local MAX_AGE_MS = 1500  -- nothing waits longer than this

local evTick = Events.OnTick
if not evTick or not rawget(evTick, "Add") then return end

local M = {
    BUDGET_MS = BUDGET_MS,
    on = true,          -- the sandbox switch
    idleWhy = nil,      -- why nothing is held back right now (nil = working)
    wrapped = 0,        -- mod handlers under our care
    calls = 0,          -- calls the game made to them
    waited = 0,         -- of those: run in a later frame
    bursts = 0,         -- frames in which something had to wait
    worstMs = 0,        -- most time these handlers took in one frame before we cut in
    dead = 0,           -- handlers no longer held back (they raised an error)
}
CookieMinuteSpread = M

local line = {}          -- waiting calls: { rec, a, b, at }
local head, tail = 1, 0
local frame = 0          -- counts our OnTick
local usedFrame, usedMs = -1, 0
local draining = false

local function sandboxOn()
    local sv = SandboxVars and SandboxVars.CookieSlicer
    if sv and sv.SpreadMinuteWork == false then return false end
    return true
end

-- another tool spreading the same events: let it do the job alone
local function otherTool()
    local ports = rawget(_G, "ChadOptimizerPorts")
    if type(ports) == "table" then
        local p = ports.MinuteSpread
        if type(p) == "table" and p.state ~= "off" then return true end
    end
    return false
end

local function fastForward()
    if not getGameSpeed then return false end
    local ok, s = pcall(getGameSpeed)
    return ok and type(s) == "number" and s > 1
end

local function profiled(w, fn)
    local CP = CookieProfiler
    if CP and CP.alias then CP.alias[w] = { fn = fn, tag = "minute" } end
end

-- runs waiting calls: all of them (budget nil) or until the budget is used, at least one.
-- An error makes that handler "dead" (never held back again) and goes on to the game; the
-- calls behind it stay in the line for the next frame.
local function drain(budget)
    if draining then return 0 end
    draining = true
    local t0 = getTimestampMs()
    local n = 0
    while head <= tail do
        local item = line[head]
        line[head] = nil
        head = head + 1
        local rec = item[1]
        if not rec.removed then
            n = n + 1
            local ok, err = pcall(rec.run or rec.fn, item[2], item[3])
            if not ok then
                if not rec.dead then
                    rec.dead = true
                    M.dead = M.dead + 1
                    print(TAG .. ": a handler of " .. tostring(rec.ev) .. " raised an error while it waited; it runs at once from now on")
                end
                if head > tail then head, tail = 1, 0 end
                draining = false
                error(err, 0)
            end
            if budget and getTimestampMs() - t0 >= budget then break end
        end
    end
    if head > tail then head, tail = 1, 0 end
    draining = false
    return n
end

local function holdBack()
    if not M.on then M.idleWhy = "sandbox"; return false end
    if otherTool() then M.idleWhy = "other"; return false end
    if fastForward() then M.idleWhy = "speed"; return false end
    if tail - head + 1 >= MAX_LINE then M.idleWhy = "long"; return false end
    M.idleWhy = nil
    return true
end

local function wrap(rec)
    return function(a, b)
        M.calls = M.calls + 1
        if rec.dead then return rec.fn(a, b) end
        if draining then return rec.fn(a, b) end   -- called from inside a waiting handler: at once
        if usedFrame ~= frame then
            usedFrame, usedMs = frame, 0
            M.on = sandboxOn()
        end
        if not holdBack() then
            -- everything at once, in order: what still waits goes first
            if head <= tail then drain(nil) end
            return rec.fn(a, b)
        end
        if head <= tail or usedMs >= BUDGET_MS then
            -- the budget of this frame is used (or earlier calls still wait): keep the order
            if head > tail then M.bursts = M.bursts + 1 end
            tail = tail + 1
            line[tail] = { rec, a, b, getTimestampMs() }
            M.waited = M.waited + 1
            return
        end
        local t0 = getTimestampMs()
        local r = rec.fn(a, b)
        usedMs = usedMs + (getTimestampMs() - t0)
        if usedMs > M.worstMs then M.worstMs = usedMs end
        return r
    end
end

local function patch(evName, ev)
    local innerAdd, innerRemove = rawget(ev, "Add"), rawget(ev, "Remove")
    if not innerAdd or not innerRemove then return end
    local wrapped = {}   -- mod's function -> the one the game got
    rawset(ev, "Add", function(fn, ...)
        if type(fn) ~= "function" then return innerAdd(fn, ...) end
        local w = wrapped[fn]
        if not w then
            local rec = { fn = fn, ev = evName }
            w = wrap(rec)
            wrapped[fn] = w
            rec.w = w
            M.recs[fn] = rec
            M.wrapped = M.wrapped + 1
            profiled(w, fn)
            -- while profiling: a call that waited counts for its own mod, not for this one
            local CP = CookieProfiler
            if CP and CP.wrap then rec.run = CP.wrap(evName, fn) end
        else
            M.recs[fn].removed = false
        end
        return innerAdd(w)
    end)
    rawset(ev, "Remove", function(fn, ...)
        local w = nil
        if type(fn) == "function" then w = wrapped[fn] end
        if w then
            M.recs[fn].removed = true   -- a call of it still waiting is not made
            return innerRemove(w)
        end
        return innerRemove(fn, ...)
    end)
end

M.recs = {}
local patched = {}
for _, name in ipairs(NAMES) do
    local ev = Events[name]
    if ev and rawget(ev, "Add") and rawget(ev, "Remove") then
        patch(name, ev)
        patched[#patched + 1] = name
    end
end

-- every frame: the calls that waited, BUDGET_MS at a time; all of them when they got old
local function onTick()
    frame = frame + 1
    if head > tail then return end
    local first = line[head]
    local old = first and (getTimestampMs() - first[4] >= MAX_AGE_MS)
    if old or fastForward() then
        drain(nil)
    else
        drain(BUDGET_MS)
    end
end
rawget(evTick, "Add")(onTick)

function M.waiting() return tail - head + 1 end

-- for the Slicer window: what it did since the game started
function M.stats()
    return { on = M.on, idleWhy = M.idleWhy, wrapped = M.wrapped, calls = M.calls, waited = M.waited,
        bursts = M.bursts, worstMs = M.worstMs, dead = M.dead, waiting = M.waiting() }
end

-- tests
M._tick = onTick
M._drain = drain

local function onStart()
    M.on = sandboxOn()
    print(TAG .. ": " .. (M.on and "on" or "off (sandbox)") .. " for " .. table.concat(patched, ", ")
        .. ", " .. M.wrapped .. " mod handler(s), " .. BUDGET_MS .. " ms per frame"
        .. (otherTool() and "; idle: another tool spreads these events" or ""))
end
if Events.OnGameStart then Events.OnGameStart.Add(onStart) end
