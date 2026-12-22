-- Cookie Slicer (client): mods that raise errors all the time.
--
-- A mod that hits an error in something it does every frame raises that error dozens of
-- times a second. Each one costs time (the game builds and writes the whole report), so the
-- picture gets choppy and the log grows by megabytes, and the player has no idea why.
-- This watches the game's own error counter (the red number at the bottom right):
--   * every CHECK_MS it reads the counter; nothing else is done while it stands still
--   * SPAM_PER_MIN or more in the last minute: it reads the game's list of the latest errors
--     (the last 40) and names the mod most of them came from, with file and line
--   * the player gets one note per mod per game, the Slicer window shows the line, and
--     Zomboid/Lua/CookieSlicer_errors.txt keeps it for the admins
-- It changes nothing in the game and nothing of the mod; it only tells.
-- Copyright (c) AKA / Cookie Cheetah. See workshop.txt for the license.
if isServer() then return end

local CS = CookieSlicer
if not CS then return end
if not getLuaDebuggerErrorCount or not getLuaDebuggerErrors or not getTimestampMs then return end

local TAG = "[CookieSlicer] errors"
local FILE = "CookieSlicer_errors.txt"

local E = {
    CHECK_MS = 5000,
    SPAM_PER_MIN = 60,
    SLOTS = 12,          -- CHECK_MS x SLOTS = the last minute
    total = 0,           -- errors since this file loaded
    perMin = 0,          -- in the last minute
    spam = false,
    top = nil,           -- { mod, file, line, n, of } from the game's latest errors
    told = {},           -- mods the player was told about
    notes = 0,
}
CS.errors = E

local slots, slot = {}, 0
local lastCount, lastCheck, lastWrite = nil, nil, 0

-- one error text of the game -> the mod (or "?"), file and line of its innermost mod frame
function E.parse(text)
    text = tostring(text or "")
    local file, line, mod = string.match(text, "file: ([^\n]-) line # (%d+) | MOD: ([^\n\r]+)")
    if mod then
        mod = string.gsub(mod, "%s+$", "")
        return mod, file, tonumber(line)
    end
    file, line = string.match(text, "file: ([^\n]-) line # (%d+)")
    return "?", file, tonumber(line)
end

-- the mod most of the game's latest errors came from
function E.rank(list)
    local by, order, n = {}, {}, 0
    for _, text in ipairs(list) do
        local mod, file, line = E.parse(text)
        n = n + 1
        local r = by[mod]
        if not r then
            r = { mod = mod, file = file, line = line, n = 0 }
            by[mod] = r
            order[#order + 1] = r
        end
        r.n = r.n + 1
    end
    local best = nil
    for _, r in ipairs(order) do
        -- a named mod wins over "?" when it has at least as many
        if not best or r.n > best.n or (r.n == best.n and best.mod == "?" and r.mod ~= "?") then best = r end
    end
    if best then best.of = n end
    return best
end

local function latest()
    local out = {}
    local ok, list = pcall(getLuaDebuggerErrors)
    if not ok or not list then return out end
    local okN, n = pcall(function() return list:size() end)
    if not okN or not n then return out end
    for i = 0, n - 1 do
        local okG, s = pcall(function() return list:get(i) end)
        if okG and s then out[#out + 1] = tostring(s) end
    end
    return out
end

local function write()
    if not getFileWriter then return end
    local ok, w = pcall(getFileWriter, FILE, true, false)
    if not ok or not w then return end
    pcall(function()
        w:write("t=" .. tostring(getTimestampMs()) .. "\n")
        w:write("per_min=" .. tostring(E.perMin) .. "\n")
        w:write("total=" .. tostring(E.total) .. "\n")
        if E.top then
            w:write("mod=" .. tostring(E.top.mod) .. "\n")
            w:write("file=" .. tostring(E.top.file or "?") .. "\n")
            w:write("line=" .. tostring(E.top.line or 0) .. "\n")
            w:write("share=" .. tostring(E.top.n) .. "/" .. tostring(E.top.of) .. "\n")
        end
    end)
    pcall(function() w:close() end)
end

local function tell(top)
    if not top or E.told[top.mod] then return end
    E.told[top.mod] = true
    print(TAG .. ": " .. tostring(top.mod) .. " raises about " .. tostring(E.perMin) .. " errors a minute ("
        .. tostring(top.file or "?") .. ":" .. tostring(top.line or 0) .. "); the game may be choppy because of it")
    if top.mod == "?" or E.notes >= 3 then return end   -- no name = nothing useful to show; never nag
    E.notes = E.notes + 1
    pcall(function()
        local p = getPlayer and getPlayer()
        if p and p.setHaloNote then
            p:setHaloNote(getText("UI_CookieSlicer_Err_halo", tostring(top.mod)), 255, 170, 60, 500)
        end
    end)
end

-- now: ms; count: the game's error counter
function E.check(now, count)
    if lastCount == nil or count < lastCount then
        lastCount = count   -- first look (errors from before are not ours to count) or the counter was reset
        return
    end
    local d = count - lastCount
    lastCount = count
    slot = slot % E.SLOTS + 1
    slots[slot] = d
    local sum = 0
    for i = 1, E.SLOTS do sum = sum + (slots[i] or 0) end
    E.total = E.total + d
    E.perMin = sum
    local was = E.spam
    E.spam = sum >= E.SPAM_PER_MIN
    if E.spam and d > 0 then
        E.top = E.rank(latest())
        tell(E.top)
        if not was or now - lastWrite >= 60000 or now < lastWrite then
            lastWrite = now
            write()
        end
    end
end

local function onTick()
    local now = getTimestampMs()
    if lastCheck and now >= lastCheck and now - lastCheck < E.CHECK_MS then return end
    lastCheck = now
    local ok, n = pcall(getLuaDebuggerErrorCount)
    if ok and type(n) == "number" then E.check(now, n) end
end
Events.OnTick.Add(onTick)
