-- Cookie Slicer (server): the numbers behind "Server (admin)" on the Heavy mods tab.
-- Answers admins only (role capability ChangeAndReloadServerOptions, checked here):
--   get    what the server's Lua costs by mod, commands by player (CookieProfiler.view)
--   reset  count from now
--   arm / disarm   measure after the server's next restart, for that one run only
--                  (Zomboid/Lua/CookieSlicer_measure_server.txt, read by 00_CookieProfiler.lua)
-- Without an admin asking it does nothing; it never starts or stops the server.
-- Copyright (c) AKA / Cookie Cheetah. See workshop.txt for the license.
if not isServer() then return end

local MODULE = "CookieSlicerHeavy"
local MEASURE = "CookieSlicer_measure_server.txt"
local MAX_MODS = 12
local MIN_GAP_MS = 500        -- per admin

local lastAsk = {}

local function allowed(player)
    local ok, yes = pcall(function()
        local r = player and player:getRole()
        return r ~= nil and r:hasCapability(Capability.ChangeAndReloadServerOptions)
    end)
    return ok and yes == true
end

local function armed()
    local ok, line = pcall(function()
        local r = getFileReader(MEASURE, false)
        if not r then return "" end
        local l = r:readLine()
        r:close()
        return l
    end)
    line = ok and string.lower(string.gsub(tostring(line or ""), "%s", "")) or ""
    return line == "once" or line == "on"
end

local function setArmed(on)
    pcall(function()
        local w = getFileWriter(MEASURE, true, false)
        w:writeln(on and "once" or "off")
        w:close()
    end)
end

local function online()
    local ok, n = pcall(function() return getOnlinePlayers():size() end)
    return ok and tonumber(n) or 0
end

local function status()
    local out = { armed = armed(), on = false, online = online() }
    local CP = CookieProfiler
    if CP and CP.view then
        local ok, v = pcall(CP.view, MAX_MODS, 0)
        if ok and v then
            v.slow, v.strip = nil, nil     -- not shown for the server: keep the answer small
            out.on, out.view = true, v
        end
    end
    return out
end

local function onClientCommand(module, command, player)
    if module ~= MODULE or not allowed(player) then return end
    local name = tostring(player:getUsername())
    local now = getTimestampMs()
    if command == "get" and lastAsk[name] and now - lastAsk[name] >= 0 and now - lastAsk[name] < MIN_GAP_MS then return end
    lastAsk[name] = now
    if command == "reset" then
        if CookieProfiler and CookieProfiler.reset then CookieProfiler.reset() end
    elseif command == "arm" then
        setArmed(true)
    elseif command == "disarm" then
        setArmed(false)
    elseif command ~= "get" then
        return
    end
    sendServerCommand(player, MODULE, "status", status())
end

Events.OnClientCommand.Add(onClientCommand)
