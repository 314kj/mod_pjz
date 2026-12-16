-- CookieWatch: server side of the Cookie Slicer chat switch (client/CookieWatch_SlicerChat.lua).
-- !onslice / !offslice write Zomboid/Lua/CookieSlicer_mode.txt ("on" / "off"); the Cookie
-- Slicer agent (v4+) reads it within 5 s. Of this file and cookie\CookieSlicer.mode next to the
-- agent (slicer-on/off.bat) the one changed last counts. !slice reads
-- Zomboid/Lua/CookieSlicer_status.txt, which the agent writes. Admins only (checked here again).
if isClient() then return end

local MODULE = "CookieSlicer"
local MODE_FILE = "CookieSlicer_mode.txt"
local STATUS_FILE = "CookieSlicer_status.txt"
local AFTER_MS = 7000 -- the agent looks every 5 s

local function allowed(player)
    local ok, yes = pcall(function()
        local r = player and player:getRole()
        return r ~= nil and r:hasCapability(Capability.ChangeAndReloadServerOptions)
    end)
    return ok and yes == true
end

local function readStatus()
    local ok, text = pcall(function()
        local r = getFileReader(STATUS_FILE, false)
        if not r then return nil end
        local lines = {}
        local line = r:readLine()
        while line and #lines < 4 do
            line = string.gsub(line, "\r", "")
            if line ~= "" then lines[#lines + 1] = line end
            line = r:readLine()
        end
        r:close()
        return table.concat(lines, "\n")
    end)
    if ok and text and text ~= "" then return text end
    return "Cookie Slicer: no status file yet (agent v4 not running?)"
end

local function reply(player, text, box)
    pcall(function() sendServerCommand(player, MODULE, "reply", { text = text, box = box }) end)
end

local function writeMode(word)
    local ok = pcall(function()
        local w = getFileWriter(MODE_FILE, true, false)
        if not w then error("no writer") end
        w:write(word)
        w:close()
    end)
    return ok
end

-- answer again once the agent has had time to read the file
local pending = {}
local function onTick()
    if #pending == 0 then return end
    local now = getTimestampMs()
    for i = #pending, 1, -1 do
        local p = pending[i]
        if now >= p.due then
            table.remove(pending, i)
            reply(p.player, readStatus(), false)
        end
    end
    if #pending == 0 then Events.OnTick.Remove(onTick) end
end

local function onClientCommand(module, command, player, args)
    if module ~= MODULE then return end
    if not allowed(player) then return end
    local name = player:getUsername() or "?"
    if command == "slice" then
        reply(player, readStatus(), true)
    elseif command == "onslice" or command == "offslice" then
        local word = command == "onslice" and "on" or "off"
        if not writeMode(word) then
            reply(player, "Cookie Slicer: could not write Zomboid/Lua/" .. MODE_FILE, false)
            return
        end
        print("[CookieWatch] Cookie Slicer switch " .. word .. " by " .. name)
        reply(player, "Cookie Slicer: " .. string.upper(word) .. " requested (takes up to 5 s)", false)
        if #pending == 0 then Events.OnTick.Add(onTick) end
        pending[#pending + 1] = { player = player, due = getTimestampMs() + AFTER_MS }
    end
end

Events.OnClientCommand.Add(onClientCommand)

-- Alarm: the agent says "NOT WORKING" in its status file when it could not switch on (the game
-- was updated, or it turned itself off after an error). Tell every admin once when they are
-- online, and leave one loud line in the server log. "OFF" (an admin's own choice) is no alarm.
local ALARM_MS = 60000
local alarmNext = 0
local alarmText = nil -- the status line the admins were told about
local alarmTold = {}  -- username -> true
local alarmSeen = {}  -- username -> true: online at the last check (told one check later, when the game has loaded)

local function alarmLine()
    local text = readStatus()
    local first = string.match(text, "^[^\n]+") or ""
    if string.find(first, "NOT WORKING", 1, true) then return first end
    return nil
end

local function alarmCheck()
    local line = alarmLine()
    if not line then
        if alarmText then print("[CookieWatch] Cookie Slicer works again") end
        alarmText = nil
        alarmTold = {}
        alarmSeen = {}
        return
    end
    if line ~= alarmText then
        alarmText = line
        alarmTold = {}
        print("[CookieWatch] ALERT " .. line)
    end
    local list = getOnlinePlayers()
    if not list then return end
    local seen = {}
    for i = 0, list:size() - 1 do
        local p = list:get(i)
        local u = p and p:getUsername()
        if u and not alarmTold[u] and allowed(p) then
            if alarmSeen[u] then
                alarmTold[u] = true
                reply(p, line .. "\nThe server runs without Cookie Slicer (slower map loading). Tell the server owner.", true)
            else
                seen[u] = true
            end
        end
    end
    alarmSeen = seen
end

local function alarmTick()
    local now = getTimestampMs()
    if now < alarmNext then return end
    alarmNext = now + ALARM_MS
    local ok, err = pcall(alarmCheck)
    if not ok then print("[CookieWatch] slicer alarm error: " .. tostring(err)) end
end

Events.OnTick.Add(alarmTick)
Events.EveryOneMinute.Add(alarmTick) -- backup timer; throttled by the same real-time check
